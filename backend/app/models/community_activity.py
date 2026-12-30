"""Persistent activity belonging to the community module."""

from datetime import date, datetime, time
from uuid import UUID, uuid4

from sqlalchemy import CheckConstraint, DateTime, ForeignKey, Text, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base
from app.models.community import utc_now


class CommunityInvitation(Base):
    __tablename__ = "community_invitation"
    __table_args__ = (
        UniqueConstraint("community_id", "invitee_id"),
        CheckConstraint("status IN ('PENDING','ACCEPTED','REJECTED')"),
    )
    invitation_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    community_id: Mapped[UUID] = mapped_column(ForeignKey("community.community_id"))
    inviter_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"))
    invitee_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"), index=True)
    status: Mapped[str] = mapped_column(default="PENDING")
    invited_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    responsed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class CommunityNotification(Base):
    __tablename__ = "community_notification"
    notification_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"), index=True)
    community_id: Mapped[UUID] = mapped_column(ForeignKey("community.community_id"))
    category: Mapped[str]
    title: Mapped[str]
    body: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class CommunityNotificationPreference(Base):
    __tablename__ = "community_notification_preference"
    community_id: Mapped[UUID] = mapped_column(ForeignKey("community.community_id"), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"), primary_key=True)
    enabled: Mapped[bool]
    notification_time: Mapped[time]


class CommunityComment(Base):
    __tablename__ = "community_comment"
    comment_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    post_id: Mapped[UUID] = mapped_column(ForeignKey("community_post.post_id"), index=True)
    author_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"))
    parent_comment_id: Mapped[UUID | None] = mapped_column(ForeignKey("community_comment.comment_id"))
    mentioned_user_id: Mapped[UUID | None] = mapped_column(ForeignKey("user.user_id"))
    content: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class CommunityPostSelection(Base):
    __tablename__ = "community_post_selection"
    __table_args__ = (CheckConstraint("kind IN ('like','bookmark')"),)
    post_id: Mapped[UUID] = mapped_column(ForeignKey("community_post.post_id"), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"), primary_key=True)
    kind: Mapped[str] = mapped_column(primary_key=True)


class CommunityPostDraft(Base):
    __tablename__ = "community_post_draft"
    __table_args__ = (CheckConstraint("post_type IN ('free','notice')"),)
    draft_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    community_id: Mapped[UUID] = mapped_column(ForeignKey("community.community_id"))
    author_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"), index=True)
    post_id: Mapped[UUID | None] = mapped_column(ForeignKey("community_post.post_id"))
    title: Mapped[str]
    content: Mapped[str] = mapped_column(Text)
    image_url: Mapped[str | None] = mapped_column(Text)
    post_type: Mapped[str] = mapped_column(default="free")
    saved_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class CommunityReport(Base):
    __tablename__ = "community_report"
    __table_args__ = (
        UniqueConstraint("reporter_id", "target_type", "target_id"),
        CheckConstraint("target_type IN ('post','comment')"),
    )
    report_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    community_id: Mapped[UUID] = mapped_column(ForeignKey("community.community_id"))
    reporter_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"))
    target_type: Mapped[str]
    target_id: Mapped[UUID]
    reason: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class CommunitySearch(Base):
    __tablename__ = "community_search"
    community_id: Mapped[UUID] = mapped_column(ForeignKey("community.community_id"), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"), primary_key=True)
    query: Mapped[str] = mapped_column(primary_key=True)
    searched_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class CommunityChallenge(Base):
    __tablename__ = "challenges_community"
    __table_args__ = (CheckConstraint("end_date >= start_date"),)
    challenge_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    community_id: Mapped[UUID] = mapped_column(ForeignKey("community.community_id"), index=True)
    creator_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"))
    title: Mapped[str]
    description: Mapped[str] = mapped_column(Text)
    start_date: Mapped[date]
    end_date: Mapped[date]
    verification_type: Mapped[str] = mapped_column(Text)
    image_url: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class ChallengeParticipant(Base):
    __tablename__ = "challenge_participant"
    __table_args__ = (UniqueConstraint("challenge_id", "user_id"),)
    participant_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    challenge_id: Mapped[UUID] = mapped_column(ForeignKey("challenges_community.challenge_id"))
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"))
    is_active: Mapped[bool] = mapped_column(default=True)


class ChallengeRecord(Base):
    __tablename__ = "challenge_record"
    __table_args__ = (UniqueConstraint("participant_id", "record_date"),)
    record_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    participant_id: Mapped[UUID] = mapped_column(ForeignKey("challenge_participant.participant_id"))
    record_date: Mapped[date]
    comment: Mapped[str] = mapped_column(Text)
    image_url: Mapped[str | None] = mapped_column(Text)
    is_completed: Mapped[bool]
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)


class ChallengeBookmark(Base):
    __tablename__ = "community_challenge_bookmark"
    challenge_id: Mapped[UUID] = mapped_column(ForeignKey("challenges_community.challenge_id"), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"), primary_key=True)


class CommunityEvent(Base):
    __tablename__ = "community_event"
    __table_args__ = (CheckConstraint("ends_at >= starts_at"),)
    event_id: Mapped[UUID] = mapped_column(primary_key=True, default=uuid4)
    community_id: Mapped[UUID] = mapped_column(ForeignKey("community.community_id"), index=True)
    creator_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"))
    title: Mapped[str]
    description: Mapped[str] = mapped_column(Text)
    location: Mapped[str | None]
    image_url: Mapped[str | None] = mapped_column(Text)
    starts_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    ends_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))


class CommunityEventParticipant(Base):
    __tablename__ = "community_event_participant"
    event_id: Mapped[UUID] = mapped_column(ForeignKey("community_event.event_id"), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"), primary_key=True)


class CommunityEventBookmark(Base):
    __tablename__ = "community_event_bookmark"
    event_id: Mapped[UUID] = mapped_column(ForeignKey("community_event.event_id"), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.user_id"), primary_key=True)
