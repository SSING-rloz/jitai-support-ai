#
#  community.py
#  Rapport
#

from datetime import datetime, timezone
from uuid import UUID, uuid4

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    String,
    Text,
    UniqueConstraint,
    func,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


# 모임 개설, 가입 및 게시글 작성 시각
def utc_now():
    return datetime.now(timezone.utc)


def as_utc(value: datetime) -> datetime:
    # SQLite에서 조회한 시각에 누락된 UTC 정보 추가
    if value.tzinfo is None:
        return value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc)


# 모임 정보
class Community(Base):
    __tablename__ = "community"
    __table_args__ = (
        CheckConstraint("member_limit IS NULL OR member_limit >= 1"),
        CheckConstraint("visibility IN ('public', 'private')"),
    )

    community_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    # 모임을 개설한 사용자
    owner_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"))
    name: Mapped[str]
    description: Mapped[str] = mapped_column(Text)
    image: Mapped[str | None]
    rules: Mapped[str | None] = mapped_column(Text)
    category: Mapped[str | None]
    # 정원을 설정하지 않은 모임은 인원 제한 없음
    member_limit: Mapped[int | None]
    visibility: Mapped[str] = mapped_column(String(10))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, server_default=func.now()
    )


# 모임 가입 정보
class CommunityMember(Base):
    __tablename__ = "community_member"
    __table_args__ = (
        # 같은 사용자의 모임 중복 가입 방지
        UniqueConstraint("community_id", "user_id", name="uq_member_community_user"),
        CheckConstraint("role IN ('owner', 'member')"),
    )

    member_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    community_id: Mapped[UUID] = mapped_column(ForeignKey("community.community_id"))
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"))
    role: Mapped[str]
    # 현재 가입 상태
    is_active: Mapped[bool] = mapped_column(default=True)
    joined_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, server_default=func.now()
    )


# 게시글 정보
class CommunityPost(Base):
    __tablename__ = "community_post"
    __table_args__ = (CheckConstraint("post_type IN ('free', 'notice')"),)

    post_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    community_id: Mapped[UUID] = mapped_column(
        ForeignKey("community.community_id"), index=True
    )
    author_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"))
    title: Mapped[str]
    content: Mapped[str] = mapped_column(Text)
    # 첨부 이미지 경로
    image_url: Mapped[str | None]
    # 자유 글과 공지글 구분
    post_type: Mapped[str] = mapped_column(default="free")
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        onupdate=func.now(),
    )
