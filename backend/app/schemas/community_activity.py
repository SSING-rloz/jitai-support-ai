"""Requests and responses for invitations, boards, challenges and events."""

from datetime import date, datetime, time
from typing import Annotated, Generic, Literal, TypeVar
from uuid import UUID

from pydantic import AfterValidator, AwareDatetime, BaseModel, ConfigDict, Field, StringConstraints, model_validator

from app.schemas.community import PostInfo, RequiredText
from app.models.community import as_utc

T = TypeVar("T")
UtcDateTime = Annotated[datetime, AfterValidator(as_utc)]
ImageReference = Annotated[str, StringConstraints(max_length=2800000)]


class Items(BaseModel, Generic[T]):
    items: list[T]


class Input(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


class Stored(BaseModel):
    model_config = ConfigDict(from_attributes=True)


class InviteRequest(Input):
    invitee_id: UUID


class InvitationDecision(Input):
    status: Literal["ACCEPTED", "REJECTED"]


class InvitationInfo(Stored):
    invitation_id: UUID
    community_id: UUID
    community_name: str
    community_description: str
    inviter_id: UUID
    inviter_nickname: str
    invitee_id: UUID
    status: Literal["PENDING", "ACCEPTED", "REJECTED"]
    invited_at: UtcDateTime
    responsed_at: UtcDateTime | None


class NotificationInfo(Stored):
    notification_id: UUID
    community_id: UUID
    category: Literal["invitation", "challenge", "event", "community"]
    title: str
    body: str
    created_at: UtcDateTime


class VisibilityChange(Input):
    visibility: Literal["public", "private"]


class MemberInfo(Stored):
    member_id: UUID
    community_id: UUID
    user_id: UUID
    role: Literal["owner", "member"]
    nickname: str
    joined_at: UtcDateTime
    is_active: bool


class Preference(Input):
    enabled: bool = False
    notification_time: time = time(23, 30)


class LeftResult(BaseModel):
    left: bool = True


class PostDetail(PostInfo):
    liked: bool
    bookmarked: bool
    like_count: int


class UpdatePost(Input):
    title: RequiredText | None = None
    content: RequiredText | None = None
    image_url: ImageReference | None = None


class CommentInput(Input):
    content: RequiredText


class ReplyInput(CommentInput):
    mentioned_user_ids: list[UUID] = Field(default_factory=list, max_length=1)


class CommentInfo(Stored):
    comment_id: UUID
    post_id: UUID
    author_id: UUID
    author_nickname: str
    content: str
    parent_comment_id: UUID | None
    mentioned_user_id: UUID | None
    created_at: UtcDateTime
    updated_at: UtcDateTime


class SelectionInput(Input):
    selected: bool


class LikeResult(BaseModel):
    liked: bool
    like_count: int


class BookmarkResult(BaseModel):
    bookmarked: bool


class DraftInput(Input):
    community_id: UUID
    draft_id: UUID | None = None
    post_id: UUID | None = None
    title: str = ""
    content: str = ""
    image_url: ImageReference | None = None
    post_type: Literal["free", "notice"] = "free"


class DraftInfo(Stored):
    draft_id: UUID
    community_id: UUID
    author_id: UUID
    post_id: UUID | None
    title: str
    content: str
    image_url: str | None
    saved_at: UtcDateTime
    post_type: Literal["free", "notice"]


class ReportInput(Input):
    target_type: Literal["post", "comment"]
    target_id: UUID
    reason: RequiredText


class ReportResult(BaseModel):
    report_id: UUID
    status: Literal["received"] = "received"


SearchText = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=120)]


class SearchInput(Input):
    query: SearchText


class SearchInfo(Stored):
    query: str
    searched_at: UtcDateTime


class SearchSuggestions(BaseModel):
    recent: list[SearchInfo]
    popular: list[str]


class ChallengeInput(Input):
    title: RequiredText
    description: RequiredText
    start_date: date
    end_date: date
    verification_type: RequiredText
    image_url: ImageReference | None = None

    @model_validator(mode="after")
    def validate_period(self):
        if self.end_date < self.start_date:
            raise ValueError("종료일은 시작일보다 빠를 수 없어요.")
        return self


class ChallengeInfo(Stored):
    challenge_id: UUID
    community_id: UUID
    creator_id: UUID
    title: str
    description: str
    start_date: date
    end_date: date
    verification_type: str
    image_url: str | None
    created_at: UtcDateTime
    participant_count: int
    participant_id: UUID | None
    is_active: bool
    has_participated: bool
    bookmarked: bool


class ParticipationInfo(Stored):
    participant_id: UUID
    is_active: bool


class RecordInput(Input):
    record_date: date
    result: Literal["completed", "failed"]
    comment: str = ""
    image_url: ImageReference | None = None


class RecordInfo(Stored):
    record_id: UUID
    participant_id: UUID
    user_id: UUID
    nickname: str
    record_date: date
    comment: str
    image_url: str | None
    is_completed: bool
    created_at: UtcDateTime


class ProgressInfo(BaseModel):
    completed_count: int
    total_count: int
    completion_rate: float
    today_completed: bool


class EventInput(Input):
    title: RequiredText
    description: RequiredText
    location: str | None = None
    image_url: ImageReference | None = None
    starts_at: AwareDatetime
    ends_at: AwareDatetime

    @model_validator(mode="after")
    def validate_period(self):
        if self.ends_at < self.starts_at:
            raise ValueError("종료 시각은 시작 시각보다 빠를 수 없어요.")
        return self


class EventAttendee(BaseModel):
    user_id: UUID
    nickname: str


class EventInfo(Stored):
    event_id: UUID
    community_id: UUID
    creator_id: UUID
    title: str
    description: str
    location: str | None
    image_url: str | None
    bookmarked: bool
    starts_at: UtcDateTime
    ends_at: UtcDateTime
    is_attending: bool
    attendees: list[EventAttendee]


class EventParticipation(BaseModel):
    is_attending: bool


class SearchPostResult(Items[PostDetail]):
    page: int
    has_more: bool


class BoardState(BaseModel):
    members: list[MemberInfo]
    posts: list[PostDetail]
    comments: list[CommentInfo]
    drafts: list[DraftInfo]
    searches: SearchSuggestions
