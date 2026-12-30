"""J2, J6, J8 and the extended board, settings, challenge and event APIs."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.core.community_auth import current_user_id
from app.database import get_db
from app.schemas.community import CommunityInfo, CreatePost
from app.schemas.community_activity import (
    BoardState, BookmarkResult, ChallengeInfo, ChallengeInput, CommentInfo, CommentInput,
    DraftInfo, DraftInput, EventInfo, EventInput, EventParticipation, InvitationDecision,
    InvitationInfo, InviteRequest, Items, LeftResult, LikeResult, MemberInfo, NotificationInfo,
    ParticipationInfo, PostDetail, Preference, ProgressInfo, RecordInfo, RecordInput,
    ReplyInput, ReportInput, ReportResult, SearchInput, SearchPostResult, SearchSuggestions,
    SearchText, SelectionInput, UpdatePost, VisibilityChange,
)
from app.services import community_board as board, community_challenges as challenges, community_members as members

router = APIRouter(prefix="/api/v1", tags=["J · 커뮤니티 활동"])
Db = Annotated[Session, Depends(get_db)]
UserId = Annotated[UUID, Depends(current_user_id)]
Page = Annotated[int, Query(ge=1, le=2147483647)]
GROUP = "/communities/{communityId}"
POST = "/community-posts/{postId}"
CHALLENGE = "/challenges/{challengeId}"
EVENT = "/community-events/{eventId}"


@router.get("/community-notifications")
def notifications(db: Db, uid: UserId) -> Items[NotificationInfo]:
    return {"items": members.notifications(db, uid)}


@router.post(GROUP + "/invitations", status_code=201)
def invite(communityId: UUID, data: InviteRequest, db: Db, uid: UserId) -> InvitationInfo:
    return members.invite(db, uid, communityId, data.invitee_id)


@router.get("/community-invitations/me")
def invitations(db: Db, uid: UserId) -> Items[InvitationInfo]:
    return {"items": members.invitations(db, uid)}


@router.patch("/community-invitations/{invitationId}")
def respond_to_invitation(invitationId: UUID, data: InvitationDecision, db: Db, uid: UserId) -> InvitationInfo:
    return members.respond(db, uid, invitationId, data.status)


@router.get(GROUP + "/members")
def list_members(communityId: UUID, db: Db, uid: UserId) -> Items[MemberInfo]:
    return {"items": members.members(db, uid, communityId)}


@router.delete(GROUP + "/members/me")
def leave_group(communityId: UUID, db: Db, uid: UserId) -> LeftResult:
    members.leave(db, uid, communityId)
    return LeftResult()


@router.delete(GROUP + "/members/{memberId}", status_code=204)
def remove_member(communityId: UUID, memberId: UUID, db: Db, uid: UserId) -> None:
    members.leave(db, uid, communityId, memberId)


@router.patch(GROUP + "/visibility")
def change_visibility(communityId: UUID, data: VisibilityChange, db: Db, uid: UserId) -> CommunityInfo:
    return members.change_visibility(db, uid, communityId, data.visibility)


@router.get(GROUP + "/notification-preferences")
def notification_preference(communityId: UUID, db: Db, uid: UserId) -> Preference:
    return members.preference(db, uid, communityId)


@router.patch(GROUP + "/notification-preferences")
def change_notification_preference(communityId: UUID, data: Preference, db: Db, uid: UserId) -> Preference:
    return members.preference(db, uid, communityId, data)


@router.get(GROUP + "/board")
def board_state(communityId: UUID, db: Db, uid: UserId) -> BoardState:
    return board.board_state(db, uid, communityId)


@router.post(GROUP + "/posts/notices", status_code=201)
def create_notice(communityId: UUID, data: CreatePost, db: Db, uid: UserId) -> PostDetail:
    return board.publish_notice(db, uid, communityId, data)


@router.get("/community-posts/me")
def my_posts(db: Db, uid: UserId, community_id: UUID | None = None,
             sort: Literal["updated_at"] = "updated_at") -> Items[PostDetail]:
    return {"items": board.posts_for_user(db, uid, "authored", community_id)}


@router.get("/community-posts/me/activity")
def my_post_activity(db: Db, uid: UserId, type: Literal["liked", "commented", "bookmarked"],
                     community_id: UUID | None = None) -> Items[PostDetail]:
    kind = {"liked": "like", "commented": "commented", "bookmarked": "bookmark"}[type]
    return {"items": board.posts_for_user(db, uid, kind, community_id)}


@router.get(POST)
def post_detail(postId: UUID, db: Db, uid: UserId) -> PostDetail:
    return board.detail(db, uid, board.get_post(db, uid, postId))


@router.patch(POST)
def edit_post(postId: UUID, data: UpdatePost, db: Db, uid: UserId) -> PostDetail:
    return board.update_post(db, uid, postId, data)


@router.delete(POST, status_code=204)
def delete_post(postId: UUID, db: Db, uid: UserId) -> None:
    board.delete_post(db, uid, postId)


@router.get(GROUP + "/posts/search")
def search_posts(communityId: UUID, db: Db, uid: UserId, query: SearchText, page: Page = 1) -> SearchPostResult:
    return board.search_posts(db, uid, communityId, query, page)


@router.get(GROUP + "/search-suggestions")
def search_suggestions(communityId: UUID, db: Db, uid: UserId) -> SearchSuggestions:
    return board.suggestions(db, uid, communityId)


@router.post(GROUP + "/search-suggestions", status_code=204)
def remember_search(communityId: UUID, data: SearchInput, db: Db, uid: UserId) -> None:
    board.remember_search(db, uid, communityId, data.query)


@router.get(POST + "/comments")
def list_comments(postId: UUID, db: Db, uid: UserId) -> Items[CommentInfo]:
    return {"items": board.comments(db, uid, postId)}


@router.post(POST + "/comments", status_code=201)
def create_comment(postId: UUID, data: CommentInput, db: Db, uid: UserId) -> CommentInfo:
    return board.add_comment(db, uid, postId, data.content)


@router.post("/community-comments/{commentId}/replies", status_code=201)
def create_reply(commentId: UUID, data: ReplyInput, db: Db, uid: UserId) -> CommentInfo:
    return board.reply(db, uid, commentId, data)


@router.post(POST + "/likes")
def change_like(postId: UUID, db: Db, uid: UserId, data: SelectionInput | None = None) -> LikeResult:
    return board.select_post(db, uid, postId, "like", data.selected if data else None)


@router.post(POST + "/bookmarks")
def change_bookmark(postId: UUID, db: Db, uid: UserId, data: SelectionInput | None = None) -> BookmarkResult:
    return board.select_post(db, uid, postId, "bookmark", data.selected if data else None)


@router.get("/community-post-drafts")
def list_drafts(community_id: UUID, db: Db, uid: UserId) -> Items[DraftInfo]:
    return {"items": board.drafts(db, uid, community_id)}


@router.post("/community-post-drafts", status_code=201)
def save_draft(data: DraftInput, db: Db, uid: UserId) -> DraftInfo:
    return board.save_draft(db, uid, data)


@router.delete("/community-post-drafts/{draftId}", status_code=204)
def remove_draft(draftId: UUID, db: Db, uid: UserId) -> None:
    board.delete_draft(db, uid, draftId)


@router.post("/community-post-drafts/{draftId}/publish", status_code=201)
def publish_draft(draftId: UUID, data: CreatePost, db: Db, uid: UserId) -> PostDetail:
    return board.publish_draft(db, uid, draftId, data)


@router.post("/community-reports", status_code=201)
def report(data: ReportInput, db: Db, uid: UserId) -> ReportResult:
    return ReportResult(report_id=board.report(db, uid, data))


@router.get(GROUP + "/challenges")
def list_challenges(communityId: UUID, db: Db, uid: UserId,
                    status: Literal["active", "upcoming", "finished"] | None = None,
                    mine: bool = False) -> Items[ChallengeInfo]:
    return {"items": challenges.list_challenges(db, uid, communityId, status, mine)}


@router.post(GROUP + "/challenges", status_code=201)
def create_challenge(communityId: UUID, data: ChallengeInput, db: Db, uid: UserId) -> ChallengeInfo:
    return challenges.create_challenge(db, uid, communityId, data)


@router.get(CHALLENGE)
def challenge_detail(challengeId: UUID, db: Db, uid: UserId) -> ChallengeInfo:
    return challenges.challenge_info(db, uid, challenges.challenge(db, uid, challengeId))


@router.post(CHALLENGE + "/participants", status_code=201)
def join_challenge(challengeId: UUID, db: Db, uid: UserId) -> ParticipationInfo:
    return challenges.join(db, uid, challengeId)


@router.delete("/challenge-participations/{participantId}")
def leave_challenge(participantId: UUID, db: Db, uid: UserId) -> ParticipationInfo:
    return challenges.leave(db, uid, participantId)


@router.put(CHALLENGE + "/bookmark")
def bookmark_challenge(challengeId: UUID, data: SelectionInput, db: Db, uid: UserId) -> BookmarkResult:
    return BookmarkResult(bookmarked=challenges.bookmark(db, uid, challengeId, data.selected))


@router.get(CHALLENGE + "/progress")
def challenge_progress(challengeId: UUID, db: Db, uid: UserId,
                       period: Literal["week", "all"] = "all") -> ProgressInfo:
    return challenges.progress(db, uid, challengeId, period)


@router.get(CHALLENGE + "/records")
def challenge_records(challengeId: UUID, db: Db, uid: UserId, mine: bool = False) -> Items[RecordInfo]:
    return {"items": challenges.records(db, uid, challengeId, mine)}


@router.post("/challenge-participations/{participantId}/records", status_code=201)
def save_challenge_record(participantId: UUID, data: RecordInput, db: Db, uid: UserId) -> RecordInfo:
    return challenges.save_record(db, uid, participantId, data)


@router.get(GROUP + "/events")
def list_events(communityId: UUID, db: Db, uid: UserId,
                status: Literal["upcoming", "past"] | None = None, mine: bool = False, saved: bool = False) -> Items[EventInfo]:
    return {"items": challenges.list_events(db, uid, communityId, status, mine, saved)}


@router.post(GROUP + "/events", status_code=201)
def create_event(communityId: UUID, data: EventInput, db: Db, uid: UserId) -> EventInfo:
    return challenges.create_event(db, uid, communityId, data)


@router.get(EVENT)
def event_detail(eventId: UUID, db: Db, uid: UserId) -> EventInfo:
    return challenges.event_info(db, uid, challenges.event(db, uid, eventId))


@router.post(EVENT + "/participants")
def event_attendance(eventId: UUID, db: Db, uid: UserId, data: SelectionInput | None = None) -> EventParticipation:
    return EventParticipation(is_attending=challenges.attend(db, uid, eventId, data.selected if data else True))


@router.put(EVENT + "/bookmark")
def bookmark_event(eventId: UUID, data: SelectionInput, db: Db, uid: UserId) -> BookmarkResult:
    return BookmarkResult(bookmarked=challenges.bookmark_event(db, uid, eventId, data.selected))
