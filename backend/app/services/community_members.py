"""Community membership, invitations and notification preferences."""

from sqlalchemy import delete, select, update
from fastapi import HTTPException

from app.models import Community, CommunityMember, User
from app.models.community import utc_now
from app.models.community_activity import (
    ChallengeParticipant, CommunityChallenge, CommunityEvent, CommunityEventParticipant,
    CommunityInvitation, CommunityNotification, CommunityNotificationPreference,
)
from app.repositories import community as repo
from app.schemas.community_activity import InvitationInfo, MemberInfo, Preference
from app.services import community


def lock_group(db, group_id):
    group = repo.lock_group(db, group_id)
    if group is None:
        raise HTTPException(404, "모임을 찾을 수 없습니다.")
    return group


def require_owner(db, user_id, group):
    community.require_member(db, user_id, group.community_id)
    if group.owner_id != user_id:
        raise HTTPException(403, "모임장만 이용할 수 있습니다.")


def members(db, user_id, group_id):
    community.require_member(db, user_id, group_id)
    rows = db.execute(
        select(CommunityMember, User.nickname)
        .join(User, User.user_id == CommunityMember.user_id)
        .where(CommunityMember.community_id == group_id, CommunityMember.is_active.is_(True))
        .order_by(CommunityMember.joined_at, CommunityMember.member_id)
    ).all()
    return [
        MemberInfo(
            member_id=m.member_id, community_id=m.community_id, user_id=m.user_id,
            role=m.role, nickname=nickname, joined_at=m.joined_at, is_active=m.is_active,
        )
        for m, nickname in rows
    ]


def change_visibility(db, user_id, group_id, visibility):
    group = lock_group(db, group_id)
    require_owner(db, user_id, group)
    group.visibility = visibility
    result = community.detail(db, user_id, group_id)
    db.commit()
    return result


def leave(db, user_id, group_id, member_id=None):
    group = lock_group(db, group_id)
    community.require_member(db, user_id, group_id)
    if member_id is None:
        member = repo.find_member(db, group_id, user_id)
    else:
        require_owner(db, user_id, group)
        member = db.get(CommunityMember, member_id)
        if member is None or member.community_id != group_id or not member.is_active:
            raise HTTPException(404, "모임 멤버를 찾을 수 없습니다.")
    if member.role == "owner":
        raise HTTPException(403, "모임장의 가입 상태는 변경할 수 없습니다.")
    member.is_active = False
    db.execute(
        update(ChallengeParticipant)
        .where(
            ChallengeParticipant.user_id == member.user_id,
            ChallengeParticipant.challenge_id.in_(
                select(CommunityChallenge.challenge_id).where(CommunityChallenge.community_id == group_id)
            ),
        )
        .values(is_active=False)
    )
    db.execute(delete(CommunityEventParticipant).where(
        CommunityEventParticipant.user_id == member.user_id,
        CommunityEventParticipant.event_id.in_(
            select(CommunityEvent.event_id).where(CommunityEvent.community_id == group_id)
        ),
    ))
    db.commit()


def invitation_info(row, group, nickname):
    return InvitationInfo(
        invitation_id=row.invitation_id, community_id=row.community_id,
        community_name=group.name, community_description=group.description,
        inviter_id=row.inviter_id, inviter_nickname=nickname, invitee_id=row.invitee_id,
        status=row.status, invited_at=row.invited_at, responsed_at=row.responsed_at,
    )


def invite(db, user_id, group_id, invitee_id):
    group = lock_group(db, group_id)
    require_owner(db, user_id, group)
    if db.get(User, invitee_id) is None:
        raise HTTPException(404, "초대할 사용자를 찾을 수 없습니다.")
    member = repo.find_member(db, group_id, invitee_id)
    if member and member.is_active:
        raise HTTPException(409, "이미 가입한 멤버입니다.")

    row = db.scalar(select(CommunityInvitation).filter_by(community_id=group_id, invitee_id=invitee_id))
    if row and row.status == "PENDING":
        return invitation_info(row, group, db.get(User, row.inviter_id).nickname)
    if row is None:
        row = CommunityInvitation(community_id=group_id, invitee_id=invitee_id)
        db.add(row)
    row.inviter_id = user_id
    row.status = "PENDING"
    row.invited_at = utc_now()
    row.responsed_at = None
    db.add(CommunityNotification(
        user_id=invitee_id, community_id=group_id, category="invitation",
        title="새로운 초대가 도착했어요", body=f"{group.name} 모임에 초대받았어요.",
    ))
    db.flush()
    result = invitation_info(row, group, db.get(User, user_id).nickname)
    db.commit()
    return result


def invitations(db, user_id):
    rows = db.execute(
        select(CommunityInvitation, Community, User.nickname)
        .join(Community, Community.community_id == CommunityInvitation.community_id)
        .join(User, User.user_id == CommunityInvitation.inviter_id)
        .where(CommunityInvitation.invitee_id == user_id, CommunityInvitation.status == "PENDING")
        .order_by(CommunityInvitation.invited_at.desc())
    )
    return [invitation_info(*row) for row in rows]


def respond(db, user_id, invitation_id, status):
    group_id = db.scalar(
        select(CommunityInvitation.community_id)
        .where(CommunityInvitation.invitation_id == invitation_id, CommunityInvitation.invitee_id == user_id)
    )
    if group_id is None:
        raise HTTPException(404, "받은 초대를 찾을 수 없습니다.")
    group = lock_group(db, group_id)
    row = db.get(CommunityInvitation, invitation_id)
    if row.status == status:
        return invitation_info(row, group, db.get(User, row.inviter_id).nickname)
    if row.status != "PENDING":
        raise HTTPException(409, "이미 처리된 초대입니다.")
    if status == "ACCEPTED":
        member = repo.find_member(db, group_id, user_id)
        if not member or not member.is_active:
            community.enroll(db, group, user_id)
    row.status = status
    row.responsed_at = utc_now()
    result = invitation_info(row, group, db.get(User, row.inviter_id).nickname)
    db.commit()
    return result


def notifications(db, user_id):
    return db.scalars(
        select(CommunityNotification).where(CommunityNotification.user_id == user_id)
        .order_by(CommunityNotification.created_at.desc(), CommunityNotification.notification_id)
    ).all()


def notify_members(db, group_id, actor_id, category, title, body):
    user_ids = db.scalars(
        select(CommunityMember.user_id).where(
            CommunityMember.community_id == group_id, CommunityMember.user_id != actor_id,
            CommunityMember.is_active.is_(True),
        )
    )
    db.add_all(CommunityNotification(
        user_id=user_id, community_id=group_id, category=category, title=title, body=body,
    ) for user_id in user_ids)


def preference(db, user_id, group_id, value=None):
    if value is not None:
        lock_group(db, group_id)
    community.require_member(db, user_id, group_id)
    row = db.get(CommunityNotificationPreference, (group_id, user_id))
    if value is None:
        return Preference(enabled=row.enabled, notification_time=row.notification_time) if row else Preference()
    db.merge(CommunityNotificationPreference(community_id=group_id, user_id=user_id, **value.model_dump()))
    db.commit()
    return value
