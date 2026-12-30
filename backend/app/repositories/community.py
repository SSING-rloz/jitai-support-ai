#
#  community.py
#  Rapport
#

from uuid import UUID

from sqlalchemy import func, or_, select, text
from sqlalchemy.orm import Session

from app.models import Community, CommunityMember, CommunityPost, User


# 현재 활동 중인 모임 멤버 수 집계
def member_count(community_id):
    return (
        select(func.count(CommunityMember.member_id))
        .where(
            CommunityMember.community_id == community_id,
            CommunityMember.is_active.is_(True),
        )
        .scalar_subquery()
    )


# 모임 목록 및 상세 정보 조회
def summaries(db: Session, user_id: UUID, *, mine=False, query=None, group_id=None):
    # 현재 사용자의 모임별 가입 여부 확인
    joined = (
        select(CommunityMember.member_id)
        .where(
            CommunityMember.community_id == Community.community_id,
            CommunityMember.user_id == user_id,
            CommunityMember.is_active.is_(True),
        )
        .exists()
    )
    stmt = select(Community, member_count(Community.community_id), joined)
    # 공개 모임 또는 이미 가입한 모임만 상세 조회
    if group_id is not None:
        stmt = stmt.where(
            Community.community_id == group_id,
            or_(Community.visibility == "public", joined),
        )
    # 내 모임 목록에는 가입한 비공개 모임도 표시
    elif mine:
        stmt = stmt.where(joined)
    else:
        stmt = stmt.where(Community.visibility == "public")
    # 모임 이름과 관심사에서 검색어 찾기
    if query and query.strip():
        keyword = query.strip()
        stmt = stmt.where(
            or_(
                Community.name.icontains(keyword, autoescape=True),
                Community.category.icontains(keyword, autoescape=True),
            )
        )
    return db.execute(
        stmt.order_by(Community.created_at.desc(), Community.community_id)
    ).all()


# 재가입 확인을 위해 비활성 가입 정보도 조회
def find_member(db: Session, group_id: UUID, user_id: UUID):
    return db.scalar(
        select(CommunityMember).where(
            CommunityMember.community_id == group_id, CommunityMember.user_id == user_id
        )
    )


# 동시 가입 시 정원 초과 방지
def lock_group(db: Session, group_id: UUID):
    stmt = select(Community).where(Community.community_id == group_id)
    if db.get_bind().dialect.name == "sqlite":
        # SQLite에서 인원 조회 전 쓰기 권한 확보
        db.execute(text("BEGIN IMMEDIATE"))
    else:
        # PostgreSQL에서 가입 처리 중 해당 모임 행 잠금
        stmt = stmt.with_for_update()
    return db.scalar(stmt)


# 모임별 게시글과 작성자 닉네임 조회
def posts(db: Session, group_id: UUID, category: str, page: int, sort: str, size: int):
    stmt = (
        select(CommunityPost, User.nickname)
        .join(User, User.user_id == CommunityPost.author_id)
        .where(CommunityPost.community_id == group_id)
    )
    # 전체, 자유 및 공지 게시글 구분
    if category != "all":
        stmt = stmt.where(CommunityPost.post_type == category)
    # 최신순 및 오래된순 정렬
    order = CommunityPost.created_at
    if sort == "latest":
        order = order.desc()
    return db.execute(
        # 작성 시각이 같은 글은 게시글 ID로 순서 고정
        stmt.order_by(order, CommunityPost.post_id)
        .offset((page - 1) * size)
        # 다음 페이지 확인용 게시글 한 건 추가 조회
        .limit(size + 1)
    ).all()


# 저장 확정 전에 새 항목의 ID 발급
def insert(db: Session, row):
    db.add(row)
    db.flush()
