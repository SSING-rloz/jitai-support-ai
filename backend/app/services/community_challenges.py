"""Shared community challenges and event attendance."""

from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

from fastapi import HTTPException
from sqlalchemy import func, or_, select

from app.models import User
from app.models.community import as_utc, utc_now
from app.models.community_activity import (
    ChallengeBookmark, ChallengeParticipant, ChallengeRecord, CommunityChallenge,
    CommunityEvent, CommunityEventBookmark, CommunityEventParticipant,
)
from app.repositories import community as repo
from app.schemas.community_activity import ChallengeInfo, EventInfo, ParticipationInfo, RecordInfo
from app.services import community, community_members

SEOUL = ZoneInfo("Asia/Seoul")


def today():
    return datetime.now(SEOUL).date()


def challenge(db, user_id, challenge_id, *, write=False):
    row = db.get(CommunityChallenge, challenge_id)
    if row is None:
        raise HTTPException(404, "챌린지를 찾을 수 없습니다.")
    if write:
        community_members.lock_group(db, row.community_id)
    community.require_member(db, user_id, row.community_id)
    return row


def participant(db, user_id, challenge_id):
    return db.scalar(select(ChallengeParticipant).filter_by(challenge_id=challenge_id, user_id=user_id))


def challenge_info(db, user_id, row):
    entry = participant(db, user_id, row.challenge_id)
    count = db.scalar(select(func.count()).select_from(ChallengeParticipant)
                      .filter_by(challenge_id=row.challenge_id, is_active=True))
    return ChallengeInfo(
        challenge_id=row.challenge_id, community_id=row.community_id, creator_id=row.creator_id, title=row.title,
        description=row.description, start_date=row.start_date, end_date=row.end_date,
        verification_type=row.verification_type, image_url=row.image_url, created_at=row.created_at,
        participant_count=count, participant_id=entry.participant_id if entry else None,
        is_active=entry is not None and entry.is_active, has_participated=entry is not None,
        bookmarked=db.get(ChallengeBookmark, (row.challenge_id, user_id)) is not None,
    )


def list_challenges(db, user_id, group_id, status=None, mine=False):
    community.require_member(db, user_id, group_id)
    day = today()
    stmt = select(CommunityChallenge).where(CommunityChallenge.community_id == group_id)
    if status == "active":
        stmt = stmt.where(CommunityChallenge.start_date <= day, CommunityChallenge.end_date >= day)
    elif status == "upcoming":
        stmt = stmt.where(CommunityChallenge.start_date > day)
    elif status == "finished":
        stmt = stmt.where(CommunityChallenge.end_date < day)
    if mine:
        participates = select(ChallengeParticipant.challenge_id).where(ChallengeParticipant.user_id == user_id)
        active = participates.where(ChallengeParticipant.is_active.is_(True))
        stmt = stmt.where(or_(
            CommunityChallenge.challenge_id.in_(active),
            (CommunityChallenge.end_date < day) & CommunityChallenge.challenge_id.in_(participates),
        ))
    return [challenge_info(db, user_id, row) for row in db.scalars(
        stmt.order_by(CommunityChallenge.start_date, CommunityChallenge.challenge_id)
    )]


def create_challenge(db, user_id, group_id, data):
    community_members.lock_group(db, group_id)
    community.require_member(db, user_id, group_id)
    existing = db.scalar(select(CommunityChallenge.challenge_id).where(
        CommunityChallenge.community_id == group_id,
        func.lower(CommunityChallenge.title) == data.title.lower(),
    ))
    if existing:
        raise HTTPException(409, "같은 제목의 챌린지가 이미 있어요.")
    row = CommunityChallenge(community_id=group_id, creator_id=user_id, **data.model_dump())
    repo.insert(db, row)
    repo.insert(db, ChallengeParticipant(challenge_id=row.challenge_id, user_id=user_id, is_active=True))
    community_members.notify_members(db, group_id, user_id, "challenge", "새 챌린지가 등록됐어요", row.title)
    result = challenge_info(db, user_id, row)
    db.commit()
    return result


def join(db, user_id, challenge_id):
    row = challenge(db, user_id, challenge_id, write=True)
    if row.end_date < today():
        raise HTTPException(409, "종료된 챌린지입니다.")
    entry = participant(db, user_id, challenge_id)
    if entry is None:
        entry = ChallengeParticipant(challenge_id=challenge_id, user_id=user_id, is_active=True)
        db.add(entry)
    entry.is_active = True
    db.flush()
    result = ParticipationInfo.model_validate(entry)
    db.commit()
    return result


def own_participation(db, user_id, participant_id):
    challenge_id = db.scalar(select(ChallengeParticipant.challenge_id).filter_by(
        participant_id=participant_id, user_id=user_id
    ))
    if challenge_id is None:
        raise HTTPException(404, "챌린지 참여 정보를 찾을 수 없습니다.")
    row = challenge(db, user_id, challenge_id, write=True)
    return row, db.get(ChallengeParticipant, participant_id)


def leave(db, user_id, participant_id):
    _, entry = own_participation(db, user_id, participant_id)
    entry.is_active = False
    result = ParticipationInfo.model_validate(entry)
    db.commit()
    return result


def bookmark(db, user_id, challenge_id, selected):
    challenge(db, user_id, challenge_id, write=True)
    row = db.get(ChallengeBookmark, (challenge_id, user_id))
    if selected and row is None:
        db.add(ChallengeBookmark(challenge_id=challenge_id, user_id=user_id))
    elif not selected and row is not None:
        db.delete(row)
    db.commit()
    return selected


def record_info(row, user_id, nickname):
    return RecordInfo(
        record_id=row.record_id, participant_id=row.participant_id, user_id=user_id, nickname=nickname,
        record_date=row.record_date, comment=row.comment, image_url=row.image_url,
        is_completed=row.is_completed, created_at=row.created_at,
    )


def records(db, user_id, challenge_id, mine):
    challenge(db, user_id, challenge_id)
    stmt = (
        select(ChallengeRecord, ChallengeParticipant.user_id, User.nickname)
        .join(ChallengeParticipant, ChallengeParticipant.participant_id == ChallengeRecord.participant_id)
        .join(User, User.user_id == ChallengeParticipant.user_id)
        .where(ChallengeParticipant.challenge_id == challenge_id)
        .order_by(ChallengeRecord.record_date.desc(), ChallengeRecord.created_at.desc(), ChallengeRecord.record_id)
    )
    if mine:
        stmt = stmt.where(ChallengeParticipant.user_id == user_id)
    return [record_info(*result) for result in db.execute(stmt)]


def save_record(db, user_id, participant_id, data):
    row, entry = own_participation(db, user_id, participant_id)
    if not entry.is_active:
        raise HTTPException(403, "참여 중인 챌린지만 인증할 수 있습니다.")
    if not row.start_date <= data.record_date <= min(row.end_date, today()):
        raise HTTPException(422, "인증 일자가 챌린지 기간에 포함되어야 합니다.")
    record = db.scalar(select(ChallengeRecord).filter_by(participant_id=participant_id, record_date=data.record_date))
    if record is None:
        record = ChallengeRecord(participant_id=participant_id, record_date=data.record_date)
        db.add(record)
    record.comment, record.image_url = data.comment, data.image_url
    record.is_completed = data.result == "completed"
    db.flush()
    result = record_info(record, user_id, db.get(User, user_id).nickname)
    db.commit()
    return result


def progress(db, user_id, challenge_id, period):
    row = challenge(db, user_id, challenge_id)
    day = today()
    start = row.start_date
    end = row.end_date
    if period == "week":
        monday = day - timedelta(days=day.weekday())
        start, end = max(start, monday), min(end, monday + timedelta(days=6))
    total = max(0, (end - start).days + 1)
    dates = set(db.scalars(
        select(ChallengeRecord.record_date)
        .join(ChallengeParticipant, ChallengeParticipant.participant_id == ChallengeRecord.participant_id)
        .where(ChallengeParticipant.challenge_id == challenge_id, ChallengeParticipant.user_id == user_id,
               ChallengeRecord.is_completed.is_(True))
    ))
    completed = sum(start <= date <= end for date in dates)
    return {"completed_count": completed, "total_count": total,
            "completion_rate": completed / total if total else 0, "today_completed": day in dates}


def event(db, user_id, event_id, *, write=False):
    row = db.get(CommunityEvent, event_id)
    if row is None:
        raise HTTPException(404, "일정을 찾을 수 없습니다.")
    if write:
        community_members.lock_group(db, row.community_id)
    community.require_member(db, user_id, row.community_id)
    return row


def event_info(db, user_id, row):
    attendees = db.execute(select(User.user_id, User.nickname)
                           .join(CommunityEventParticipant, CommunityEventParticipant.user_id == User.user_id)
                           .where(CommunityEventParticipant.event_id == row.event_id)
                           .order_by(User.nickname, User.user_id)).all()
    return EventInfo(
        event_id=row.event_id, community_id=row.community_id, creator_id=row.creator_id,
        title=row.title, description=row.description, location=row.location, image_url=row.image_url,
        bookmarked=db.get(CommunityEventBookmark, (row.event_id, user_id)) is not None, starts_at=row.starts_at,
        ends_at=row.ends_at, is_attending=any(uid == user_id for uid, _ in attendees),
        attendees=[{"user_id": uid, "nickname": nickname} for uid, nickname in attendees],
    )


def list_events(db, user_id, group_id, status, mine, saved=False):
    community.require_member(db, user_id, group_id)
    stmt = select(CommunityEvent).where(CommunityEvent.community_id == group_id)
    if status == "upcoming":
        stmt = stmt.where(CommunityEvent.ends_at >= utc_now())
    elif status == "past":
        stmt = stmt.where(CommunityEvent.ends_at < utc_now())
    if mine:
        stmt = stmt.where(CommunityEvent.event_id.in_(
            select(CommunityEventParticipant.event_id).filter_by(user_id=user_id)
        ))
    if saved:
        stmt = stmt.where(CommunityEvent.event_id.in_(
            select(CommunityEventBookmark.event_id).filter_by(user_id=user_id)
        ))
    return [event_info(db, user_id, row) for row in db.scalars(stmt.order_by(
        CommunityEvent.starts_at.desc() if status == "past" else CommunityEvent.starts_at, CommunityEvent.event_id
    ))]


def create_event(db, user_id, group_id, data):
    community_members.lock_group(db, group_id)
    community.require_member(db, user_id, group_id)
    values = data.model_dump()
    values.update(starts_at=as_utc(data.starts_at), ends_at=as_utc(data.ends_at))
    row = CommunityEvent(community_id=group_id, creator_id=user_id, **values)
    repo.insert(db, row)
    repo.insert(db, CommunityEventParticipant(event_id=row.event_id, user_id=user_id))
    community_members.notify_members(db, group_id, user_id, "event", "새 모임 일정이 등록됐어요", row.title)
    result = event_info(db, user_id, row)
    db.commit()
    return result


def attend(db, user_id, event_id, attending):
    row = event(db, user_id, event_id, write=True)
    entry = db.get(CommunityEventParticipant, (event_id, user_id))
    if attending and entry is None:
        if as_utc(row.ends_at) < utc_now():
            raise HTTPException(409, "종료된 일정입니다.")
        db.add(CommunityEventParticipant(event_id=event_id, user_id=user_id))
    elif not attending and entry:
        db.delete(entry)
    db.commit()
    return attending


def bookmark_event(db, user_id, event_id, selected):
    event(db, user_id, event_id, write=True)
    row = db.get(CommunityEventBookmark, (event_id, user_id))
    if selected and row is None:
        db.add(CommunityEventBookmark(event_id=event_id, user_id=user_id))
    elif not selected and row is not None:
        db.delete(row)
    db.commit()
    return selected
