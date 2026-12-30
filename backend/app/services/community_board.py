"""Authorization and persistence for community board actions."""

from sqlalchemy import delete, func, or_, select
from fastapi import HTTPException

from app.models import CommunityMember, CommunityPost, User
from app.models.community import utc_now
from app.models.community_activity import (
    CommunityComment, CommunityNotification, CommunityPostDraft, CommunityPostSelection, CommunityReport, CommunitySearch,
)
from app.repositories import community as repo
from app.schemas.community_activity import CommentInfo, DraftInfo, PostDetail, SearchSuggestions
from app.services import community, community_members


def get_post(db, user_id, post_id, *, write=False):
    group_id = db.scalar(select(CommunityPost.community_id).where(CommunityPost.post_id == post_id))
    if group_id is None:
        raise HTTPException(404, "게시글을 찾을 수 없습니다.")
    if write:
        community_members.lock_group(db, group_id)
    community.require_member(db, user_id, group_id)
    post = db.get(CommunityPost, post_id)
    if post is None:
        raise HTTPException(404, "게시글을 찾을 수 없습니다.")
    return post


def like_count(db, post_id):
    return db.scalar(select(func.count()).select_from(CommunityPostSelection).filter_by(post_id=post_id, kind="like"))


def detail(db, user_id, post):
    info = community.post_info(post, db.get(User, post.author_id).nickname)
    kinds = set(db.scalars(select(CommunityPostSelection.kind).filter_by(post_id=post.post_id, user_id=user_id)))
    return PostDetail(**info.model_dump(), liked="like" in kinds, bookmarked="bookmark" in kinds,
                      like_count=like_count(db, post.post_id))


def publish_notice(db, user_id, group_id, data):
    group = community_members.lock_group(db, group_id)
    community_members.require_owner(db, user_id, group)
    row = CommunityPost(community_id=group_id, author_id=user_id, post_type="notice", **data.model_dump())
    repo.insert(db, row)
    result = detail(db, user_id, row)
    db.commit()
    return result


def update_post(db, user_id, post_id, data):
    row = get_post(db, user_id, post_id, write=True)
    if row.author_id != user_id:
        raise HTTPException(403, "작성자만 게시글을 수정할 수 있습니다.")
    values = data.model_dump(exclude_unset=True)
    if any(key in values and values[key] is None for key in ("title", "content")):
        raise HTTPException(422, "제목과 내용을 입력해 주세요.")
    for key, value in values.items():
        setattr(row, key, value)
    row.updated_at = utc_now()
    result = detail(db, user_id, row)
    db.commit()
    return result


def delete_post(db, user_id, post_id):
    row = get_post(db, user_id, post_id, write=True)
    if row.author_id != user_id:
        raise HTTPException(403, "작성자만 게시글을 삭제할 수 있습니다.")
    db.execute(delete(CommunityPostSelection).where(CommunityPostSelection.post_id == post_id))
    for replies in (True, False):
        predicate = CommunityComment.parent_comment_id.is_not(None) if replies else CommunityComment.parent_comment_id.is_(None)
        db.execute(delete(CommunityComment).where(CommunityComment.post_id == post_id, predicate))
    db.execute(delete(CommunityPostDraft).where(CommunityPostDraft.post_id == post_id))
    db.delete(row)
    db.commit()


def posts_for_user(db, user_id, kind, group_id=None):
    member = select(CommunityMember.community_id).where(
        CommunityMember.user_id == user_id, CommunityMember.is_active.is_(True)
    )
    stmt = select(CommunityPost).where(CommunityPost.community_id.in_(member))
    if group_id is not None:
        community.require_member(db, user_id, group_id)
        stmt = stmt.where(CommunityPost.community_id == group_id)
    if kind == "authored":
        stmt = stmt.where(CommunityPost.author_id == user_id)
    elif kind == "commented":
        stmt = stmt.where(CommunityPost.post_id.in_(
            select(CommunityComment.post_id).filter_by(author_id=user_id)
        ))
    else:
        stmt = stmt.where(CommunityPost.post_id.in_(
            select(CommunityPostSelection.post_id).filter_by(user_id=user_id, kind=kind)
        ))
    return [detail(db, user_id, post) for post in db.scalars(
        stmt.order_by(CommunityPost.updated_at.desc(), CommunityPost.post_id)
    )]


def search_posts(db, user_id, group_id, query, page):
    community.require_member(db, user_id, group_id)
    stmt = select(CommunityPost).where(
        CommunityPost.community_id == group_id,
        or_(CommunityPost.title.icontains(query, autoescape=True),
            CommunityPost.content.icontains(query, autoescape=True)),
    ).order_by(CommunityPost.created_at.desc(), CommunityPost.post_id)
    size = community.PAGE_SIZE
    rows = db.scalars(stmt.offset((page - 1) * size).limit(size + 1)).all()
    return {"items": [detail(db, user_id, post) for post in rows[:size]], "page": page, "has_more": len(rows) > size}


def comment_info(row, nickname):
    return CommentInfo(
        comment_id=row.comment_id, post_id=row.post_id, author_id=row.author_id, author_nickname=nickname,
        content=row.content, parent_comment_id=row.parent_comment_id, mentioned_user_id=row.mentioned_user_id,
        created_at=row.created_at, updated_at=row.updated_at,
    )


def comments(db, user_id, post_id):
    get_post(db, user_id, post_id)
    rows = db.execute(
        select(CommunityComment, User.nickname)
        .join(User, User.user_id == CommunityComment.author_id)
        .where(CommunityComment.post_id == post_id)
        .order_by(CommunityComment.created_at, CommunityComment.comment_id)
    )
    return [comment_info(*row) for row in rows]


def add_comment(db, user_id, post_id, content, target_id=None, mention=None):
    post = get_post(db, user_id, post_id, write=True)
    parent_id = None
    if target_id is not None:
        target = db.get(CommunityComment, target_id)
        if target is None or target.post_id != post_id:
            raise HTTPException(404, "답글을 달 댓글을 찾을 수 없습니다.")
        parent_id = target.parent_comment_id or target.comment_id
        if mention is not None and mention != target.author_id:
            member = repo.find_member(db, post.community_id, mention)
            if member is None or not member.is_active:
                raise HTTPException(422, "멘션할 모임 멤버를 찾을 수 없습니다.")
        mention = mention or target.author_id
    row = CommunityComment(
        post_id=post_id, author_id=user_id, content=content, parent_comment_id=parent_id, mentioned_user_id=mention
    )
    repo.insert(db, row)
    result = comment_info(row, db.get(User, user_id).nickname)
    for recipient in {post.author_id, mention} - {None, user_id}:
        db.add(CommunityNotification(
            user_id=recipient, community_id=post.community_id, category="community",
            title="게시글에 댓글이 달렸어요", body=post.title,
        ))
    db.commit()
    return result


def reply(db, user_id, comment_id, data):
    post_id = db.scalar(select(CommunityComment.post_id).where(CommunityComment.comment_id == comment_id))
    if post_id is None:
        raise HTTPException(404, "댓글을 찾을 수 없습니다.")
    mention = next(iter(data.mentioned_user_ids), None)
    return add_comment(db, user_id, post_id, data.content, target_id=comment_id, mention=mention)


def select_post(db, user_id, post_id, kind, desired=None):
    get_post(db, user_id, post_id, write=True)
    row = db.get(CommunityPostSelection, (post_id, user_id, kind))
    selected = (row is None) if desired is None else desired
    if selected and row is None:
        db.add(CommunityPostSelection(post_id=post_id, user_id=user_id, kind=kind))
    elif not selected and row is not None:
        db.delete(row)
    result = {"liked": selected, "like_count": like_count(db, post_id)} if kind == "like" else {"bookmarked": selected}
    db.commit()
    return result


def drafts(db, user_id, group_id):
    community.require_member(db, user_id, group_id)
    return db.scalars(select(CommunityPostDraft).filter_by(community_id=group_id, author_id=user_id)
                      .order_by(CommunityPostDraft.saved_at.desc())).all()


def draft_for_user(db, user_id, draft_id):
    row = db.get(CommunityPostDraft, draft_id)
    if row is None or row.author_id != user_id:
        raise HTTPException(404, "임시저장 글을 찾을 수 없습니다.")
    return row


def save_draft(db, user_id, data):
    group = community_members.lock_group(db, data.community_id)
    community.require_member(db, user_id, data.community_id)
    post_type = data.post_type
    if data.post_id is not None:
        post = get_post(db, user_id, data.post_id)
        if post.author_id != user_id or post.community_id != data.community_id:
            raise HTTPException(403, "작성자만 글의 수정 내용을 저장할 수 있습니다.")
        post_type = post.post_type
    if post_type == "notice":
        community_members.require_owner(db, user_id, group)
    if data.draft_id is None:
        row = CommunityPostDraft(community_id=data.community_id, author_id=user_id)
        db.add(row)
    else:
        row = draft_for_user(db, user_id, data.draft_id)
        if row.community_id != data.community_id:
            raise HTTPException(404, "임시저장 글을 찾을 수 없습니다.")
    row.post_id, row.title, row.content = data.post_id, data.title, data.content
    row.image_url, row.post_type, row.saved_at = data.image_url, post_type, utc_now()
    db.flush()
    result = DraftInfo.model_validate(row)
    db.commit()
    return result


def delete_draft(db, user_id, draft_id):
    row = draft_for_user(db, user_id, draft_id)
    community.require_member(db, user_id, row.community_id)
    db.delete(row)
    db.commit()


def report(db, user_id, data):
    post_id = data.target_id
    if data.target_type == "comment":
        post_id = db.scalar(select(CommunityComment.post_id).where(CommunityComment.comment_id == data.target_id))
        if post_id is None:
            raise HTTPException(404, "댓글을 찾을 수 없습니다.")
    post = get_post(db, user_id, post_id, write=True)
    if db.scalar(select(CommunityReport.report_id).filter_by(
        reporter_id=user_id, target_type=data.target_type, target_id=data.target_id
    )):
        raise HTTPException(409, "이미 신고한 내용입니다.")
    row = CommunityReport(community_id=post.community_id, reporter_id=user_id, **data.model_dump())
    repo.insert(db, row)
    result = row.report_id
    db.commit()
    return result


def remember_search(db, user_id, group_id, query):
    community_members.lock_group(db, group_id)
    community.require_member(db, user_id, group_id)
    key = query.casefold()
    db.merge(CommunitySearch(community_id=group_id, user_id=user_id, query=key, searched_at=utc_now()))
    db.commit()


def suggestions(db, user_id, group_id):
    community.require_member(db, user_id, group_id)
    recent = db.scalars(select(CommunitySearch).filter_by(community_id=group_id, user_id=user_id)
                        .order_by(CommunitySearch.searched_at.desc()).limit(10)).all()
    # 다른 사람의 단독 검색어를 공개 목록에 포함하지 않음
    count = func.count()
    popular = db.scalars(select(CommunitySearch.query).filter_by(community_id=group_id)
                         .group_by(CommunitySearch.query).having(count >= 2)
                         .order_by(count.desc(), CommunitySearch.query).limit(5)).all()
    return SearchSuggestions(recent=recent, popular=popular)


def board_state(db, user_id, group_id):
    members = community_members.members(db, user_id, group_id)
    posts = db.execute(select(CommunityPost, User.nickname)
                       .join(User, User.user_id == CommunityPost.author_id)
                       .where(CommunityPost.community_id == group_id)).all()
    selections = db.execute(select(CommunityPostSelection.post_id, CommunityPostSelection.user_id, CommunityPostSelection.kind)
                            .join(CommunityPost, CommunityPost.post_id == CommunityPostSelection.post_id)
                            .where(CommunityPost.community_id == group_id))
    liked, bookmarked, totals = set(), set(), {}
    for post_id, by_user, kind in selections:
        if kind == "like":
            totals[post_id] = totals.get(post_id, 0) + 1
            if by_user == user_id:
                liked.add(post_id)
        elif by_user == user_id:
            bookmarked.add(post_id)
    comment_rows = db.execute(
        select(CommunityComment, User.nickname).join(User, User.user_id == CommunityComment.author_id)
        .join(CommunityPost, CommunityPost.post_id == CommunityComment.post_id)
        .where(CommunityPost.community_id == group_id)
    )
    return {
        "members": members,
        "posts": [PostDetail(**community.post_info(post, nickname).model_dump(),
                             liked=post.post_id in liked, bookmarked=post.post_id in bookmarked,
                             like_count=totals.get(post.post_id, 0)) for post, nickname in posts],
        "comments": [comment_info(*row) for row in comment_rows],
        "drafts": drafts(db, user_id, group_id),
        "searches": suggestions(db, user_id, group_id),
    }


def publish_draft(db, user_id, draft_id, data):
    group_id = db.scalar(select(CommunityPostDraft.community_id).filter_by(draft_id=draft_id, author_id=user_id))
    if group_id is None:
        raise HTTPException(404, "임시저장 글을 찾을 수 없습니다.")
    group = community_members.lock_group(db, group_id)
    community.require_member(db, user_id, group_id)
    draft = draft_for_user(db, user_id, draft_id)
    if draft.post_type == "notice":
        community_members.require_owner(db, user_id, group)
    if draft.post_id is None:
        row = CommunityPost(community_id=group_id, author_id=user_id, post_type=draft.post_type)
        db.add(row)
    else:
        row = get_post(db, user_id, draft.post_id)
        if row.author_id != user_id:
            raise HTTPException(403, "작성자만 게시글을 수정할 수 있습니다.")
    row.title, row.content, row.image_url = data.title, data.content, data.image_url
    row.updated_at = utc_now()
    db.flush()
    result = detail(db, user_id, row)
    db.delete(draft)
    db.commit()
    return result
