#
#  community.py
#  Rapport
#

from datetime import datetime, timezone
from uuid import UUID

from fastapi import HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models import Community, CommunityMember, CommunityPost, User
from app.models.community import as_utc
from app.repositories import community as repo
from app.schemas.community import (
    CommunityInfo,
    CreateCommunity,
    CreatePost,
    JoinResult,
    PostInfo,
    PostList,
)

# 한 페이지에 표시할 게시글 수
PAGE_SIZE = 20


# 모임별 인원과 가입 여부를 포함한 목록 구성
def list_groups(db: Session, user_id: UUID, *, mine=False, query=None, group_id=None):
    rows = repo.summaries(db, user_id, mine=mine, query=query, group_id=group_id)
    return [
        CommunityInfo(
            community_id=g.community_id,
            owner_id=g.owner_id,
            name=g.name,
            description=g.description,
            image=g.image,
            category=g.category,
            member_limit=g.member_limit,
            visibility=g.visibility,
            rules=g.rules,
            member_count=count,
            is_joined=joined,
        )
        for g, count, joined in rows
    ]


# 모임 상세 정보 확인
def detail(db: Session, user_id: UUID, group_id: UUID):
    groups = list_groups(db, user_id, group_id=group_id)
    # 비회원에게 비공개 모임의 존재 여부 숨김
    if not groups:
        raise HTTPException(404, "모임을 찾을 수 없습니다.")
    return groups[0]


# 모임 개설 및 모임장 등록
def create(db: Session, user_id: UUID, data: CreateCommunity):
    # 현재 사용자를 모임장으로 지정
    group = Community(owner_id=user_id, **data.model_dump())
    repo.insert(db, group)
    # 모임 정보와 가입 정보를 한 번에 저장하기 위해 같은 세션 사용
    repo.insert(
        db,
        CommunityMember(community_id=group.community_id, user_id=user_id, role="owner"),
    )
    result = detail(db, user_id, group.community_id)
    db.commit()
    return result


# 공개 모임 가입
def join(db: Session, user_id: UUID, group_id: UUID):
    group = repo.lock_group(db, group_id)
    if group is None or group.visibility != "public":
        raise HTTPException(404, "가입 가능한 공개 모임을 찾을 수 없습니다.")
    result = enroll(db, group, user_id)
    db.commit()
    return result


# 공개 가입과 초대 수락에서 공통으로 사용하는 가입 처리
def enroll(db: Session, group: Community, user_id: UUID):
    group_id = group.community_id
    # 기존 가입 정보 확인
    member = repo.find_member(db, group_id, user_id)
    if member and member.is_active:
        raise HTTPException(409, "이미 가입한 모임입니다.")
    # 모임장을 포함한 현재 인원과 정원 비교
    if group.member_limit is not None:
        count = db.scalar(select(repo.member_count(group_id)))
        if count >= group.member_limit:
            raise HTTPException(409, "정원이 가득 찼습니다.")
    if member is None:
        member = CommunityMember(community_id=group_id, user_id=user_id, role="member")
        repo.insert(db, member)
    else:
        # 재가입 시 기존 가입 정보와 가입 시각 갱신
        member.is_active = True
        member.joined_at = datetime.now(timezone.utc)
        member.role = "member"
    result = JoinResult(community_id=group_id, member_id=member.member_id)
    return result


# 게시글 조회 및 작성 전 가입 상태 확인
def require_member(db: Session, user_id: UUID, group_id: UUID):
    if not detail(db, user_id, group_id).is_joined:
        raise HTTPException(403, "모임 가입 후 이용할 수 있습니다.")


# 게시글에 작성자 닉네임 연결
def post_info(post: CommunityPost, nickname: str):
    return PostInfo(
        post_id=post.post_id,
        community_id=post.community_id,
        author_id=post.author_id,
        author_nickname=nickname,
        title=post.title,
        content=post.content,
        post_type=post.post_type,
        image_url=post.image_url,
        created_at=as_utc(post.created_at),
        updated_at=as_utc(post.updated_at),
    )


# 자유게시판 글 등록
def publish(db: Session, user_id: UUID, group_id: UUID, data: CreatePost):
    require_member(db, user_id, group_id)
    # 요청을 보낸 사용자를 작성자로 지정
    post = CommunityPost(community_id=group_id, author_id=user_id, **data.model_dump())
    repo.insert(db, post)
    result = post_info(post, db.get(User, user_id).nickname)
    db.commit()
    return result


# 게시판 종류별 글 목록 구성
def list_posts(db: Session, user_id: UUID, group_id: UUID, category, page, sort):
    require_member(db, user_id, group_id)
    rows = repo.posts(db, group_id, category, page, sort, PAGE_SIZE)
    # 추가로 읽은 글은 다음 페이지 유무 확인에만 사용
    return PostList(
        items=[post_info(post, nickname) for post, nickname in rows[:PAGE_SIZE]],
        page=page,
        has_more=len(rows) > PAGE_SIZE,
    )
