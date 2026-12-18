#
#  community.py
#  Rapport
#

from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StringConstraints

# 양쪽 공백을 제외한 필수 입력 내용
RequiredText = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1)]


# 모임 개설 입력 데이터
class CreateCommunity(BaseModel):
    # 개설자 ID 등 지정하지 않은 항목 입력 제한
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    name: RequiredText
    description: RequiredText
    visibility: Literal["public", "private"]
    category: str | None = None
    member_limit: int | None = Field(default=None, ge=1, le=2147483647)
    rules: str | None = None
    image: str | None = None


# 모임 정보와 현재 사용자의 가입 여부
class CommunityInfo(CreateCommunity):
    community_id: UUID
    owner_id: UUID
    member_count: int
    is_joined: bool


# 내 모임 및 모임 찾기 목록
class CommunityList(BaseModel):
    items: list[CommunityInfo]


# 모임 가입 결과
class JoinResult(BaseModel):
    status: Literal["joined"] = "joined"
    community_id: UUID
    member_id: UUID


# 게시글 작성 입력 데이터
class CreatePost(BaseModel):
    model_config = ConfigDict(extra="forbid")
    title: RequiredText
    content: RequiredText
    image_url: str | None = None


# 게시글 내용과 작성자 정보
class PostInfo(CreatePost):
    post_id: UUID
    community_id: UUID
    author_id: UUID
    author_nickname: str
    post_type: Literal["free", "notice"]
    created_at: datetime
    updated_at: datetime


# 게시글 목록 및 다음 페이지 유무
class PostList(BaseModel):
    items: list[PostInfo]
    page: int
    has_more: bool
