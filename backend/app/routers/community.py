#
#  community.py
#  Rapport
#

from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, Body, Depends, Path, Query
from sqlalchemy.orm import Session

from app.core.community_auth import current_user_id
from app.database import get_db
from app.schemas.community import (
    CommunityInfo,
    CommunityList,
    CreateCommunity,
    CreatePost,
    JoinResult,
    PostInfo,
    PostList,
)
from app.services import community as service
from app.routers.community_activity import router as activity_router

# 모임 및 게시판 공통 주소
groups = APIRouter(prefix="/api/v1/communities", tags=["J · 모임과 게시판"])
# 각 요청에서 사용하는 세션과 현재 사용자
Db = Annotated[Session, Depends(get_db)]
UserId = Annotated[UUID, Depends(current_user_id)]
# API 명세의 communityId와 함수의 group_id 연결
GroupId = Annotated[UUID, Path(alias="communityId")]
# 모임 개설 입력 예시
GroupBody = Annotated[
    CreateCommunity,
    Body(
        examples=[
            {
                "name": "하루 한 걸음",
                "description": "퇴근 후 함께 산책해요.",
                "category": "산책",
                "member_limit": 2,
                "visibility": "public",
            }
        ]
    ),
]
# 게시글 작성 입력 예시
PostBody = Annotated[
    CreatePost,
    Body(
        examples=[{"title": "첫 산책", "content": "오늘 저녁 7시에 공원에서 만나요."}]
    ),
]


# J7 모임 개설
@groups.post("", status_code=201, summary="J7 모임 개설")
def create_community(data: GroupBody, db: Db, user_id: UserId) -> CommunityInfo:
    return service.create(db, user_id, data)


# J3 이름 또는 관심사로 모임 찾기
@groups.get("", summary="J3 공개 모임 검색")
def search_communities(
    db: Db, user_id: UserId, query: str | None = None
) -> CommunityList:
    return CommunityList(items=service.list_groups(db, user_id, query=query))


# J1 내 모임 목록
@groups.get("/me", summary="J1 내 모임 목록")
def my_communities(db: Db, user_id: UserId) -> CommunityList:
    return CommunityList(items=service.list_groups(db, user_id, mine=True))


# J4 모임 소개 및 가입 상태
@groups.get("/{communityId}", summary="J4 모임 상세")
def read_community(group_id: GroupId, db: Db, user_id: UserId) -> CommunityInfo:
    return service.detail(db, user_id, group_id)


# J4 공개 모임 즉시 가입
@groups.post("/{communityId}/join", summary="J4 공개 모임 즉시 가입")
def join_community(group_id: GroupId, db: Db, user_id: UserId) -> JoinResult:
    return service.join(db, user_id, group_id)


# J12 자유게시판 글 등록
@groups.post("/{communityId}/posts", status_code=201, summary="J12 자유 글 작성")
def create_post(group_id: GroupId, data: PostBody, db: Db, user_id: UserId) -> PostInfo:
    return service.publish(db, user_id, group_id, data)


# J9, J10 전체, 자유 및 공지 게시글 목록
@groups.get("/{communityId}/posts", summary="J9·J10 게시글 목록")
def list_posts(
    group_id: GroupId,
    db: Db,
    user_id: UserId,
    category: Literal["all", "free", "notice"] = "all",
    page: Annotated[int, Query(ge=1, le=2147483647)] = 1,
    sort: Literal["latest", "oldest"] = "latest",
) -> PostList:
    return service.list_posts(db, user_id, group_id, category, page, sort)


router = APIRouter()
router.include_router(groups)
router.include_router(activity_router)
