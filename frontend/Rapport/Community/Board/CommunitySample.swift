//
//  CommunitySample.swift
//  Rapport
//

import Foundation

// 커뮤니티 예시 데이터
enum CommunitySample {
    // 앱 재실행 후에도 동일하게 사용하는 사용자와 모임 ID
    static let currentUserId = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1))
    static let communityId = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2))
    static let ownerId = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3))

    // 예시 데이터 생성
    static func make(now: Date = Date()) -> CommunitySnapshot {
        var snapshot = CommunitySnapshot()
        let friendId = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 4))
        // 모임 정보
        snapshot.communities = [Community(
            communityId: communityId, name: "하루 한 걸음", description: "일상을 나누고 함께 걷는 모임",
            image: nil, rules: nil, memberLimit: 30, visibility: .public, ownerId: ownerId, category: "일상"
        )]
        // 사용자 프로필
        snapshot.local.users = [
            LocalUser(userId: currentUserId, name: "나"),
            LocalUser(userId: ownerId, name: "모임장"),
            LocalUser(userId: friendId, name: "산책하는 하루")
        ]
        // 모임 가입 정보
        snapshot.members = [currentUserId, ownerId, friendId].map { userId in
            CommunityMember(
                memberId: UUID(), communityId: communityId, userId: userId,
                role: userId == ownerId ? .owner : .member, joinedAt: now, isActive: true
            )
        }
        // 게시글 예시
        let entries = [
            ("함께 지키는 모임 안내", "서로의 하루를 존중하며 편하게 이야기해 주세요.\n자유게시판에서 일상을 나눠요.", ownerId),
            ("오늘 운동은 가벼운 산책으로", "퇴근 후 공원을 걸었어요. 여러분은 오늘 어떤 하루를 보내셨나요?", friendId),
            ("주말에 같이 걸어요", "토요일 오후에 근처 산책길을 걸어보려고 해요. 편하게 이야기 나눠요.", currentUserId),
            ("헬스장 운동 루틴 공유해요", "처음 시작하는 분들과 서로 응원하면서 꾸준히 운동하고 싶어요.", friendId),
            ("책에서 만난 좋은 문장", "잠깐 멈춰 쉬어도 괜찮다는 문장이 오늘은 오래 남네요.", currentUserId),
            ("스터디와 자격증 준비 이야기", "공부하다 지칠 때 어떤 방법으로 쉬시나요?", friendId)
        ]
        snapshot.posts = entries.enumerated().map { index, entry in
            CommunityPost(
                postId: UUID(), communityId: communityId, authorId: entry.2, title: entry.0,
                content: entry.1, imageUrl: index == 1 ? "symbol://photo" : nil,
                createdAt: now.addingTimeInterval(-Double(index) * 3600),
                updatedAt: now.addingTimeInterval(-Double(index) * 3600)
            )
        }
        // 공지글 지정
        snapshot.local.noticePostIds.insert(snapshot.posts[0].postId)
        let postId = snapshot.posts[1].postId
        // 댓글 예시
        let parent = CommunityComment(
            commentId: UUID(), postId: postId, authorId: friendId, content: "오늘은 날씨가 좋아서 걷기 좋았어요!",
            createdAt: now.addingTimeInterval(-1000), updatedAt: now.addingTimeInterval(-1000)
        )
        // 답글 예시
        let reply = CommunityComment(
            commentId: UUID(), postId: postId, authorId: currentUserId,
            content: "@산책하는 하루 저도 저녁에 잠깐 나가보려고요.", createdAt: now, updatedAt: now
        )
        snapshot.comments = [parent, reply]
        snapshot.local.replyLinks = [LocalReplyLink(
            commentId: reply.commentId, parentCommentId: parent.commentId, mentionedUserId: friendId
        )]
        // 저장 및 좋아요 예시
        snapshot.local.savedPosts.insert(LocalSelection(userId: currentUserId, targetId: postId))
        snapshot.local.likedPosts.insert(LocalSelection(userId: currentUserId, targetId: postId))
        snapshot.local.likedPosts.insert(LocalSelection(userId: ownerId, targetId: postId))
        // 임시저장 글 예시
        snapshot.local.drafts = [LocalPostDraft(
            draftId: UUID(), communityId: communityId, authorId: currentUserId, postId: nil,
            title: "내일 가고 싶은 산책길", content: "새로운 길을 찾아보고 있어요.", imageUrl: nil, updatedAt: now
        )]
        // 최근 검색어 예시
        snapshot.local.searches = ["운동", "헬스장", "PT"].enumerated().map { index, query in
            LocalSearch(
                communityId: communityId, userId: currentUserId, query: query,
                searchedAt: now.addingTimeInterval(-Double(index))
            )
        }
        // 챌린지 카드 예시
        snapshot.local.challengeCards = [
            LocalChallengeCard(
                challengeId: UUID(), communityId: communityId, title: "하루 10분 산책",
                period: "2026.11.23 ~ 2026.12.06", participantText: "12명 참여 중", symbol: "figure.walk"
            ),
            LocalChallengeCard(
                challengeId: UUID(), communityId: communityId, title: "책 한 페이지 읽기",
                period: "2026.12.01 ~ 2026.12.14", participantText: "8명 준비 중", symbol: "book"
            )
        ]
        // 저장한 챌린지 예시
        snapshot.local.savedChallenges = Set(snapshot.local.challengeCards.map {
            LocalSelection(userId: currentUserId, targetId: $0.challengeId)
        })
        return snapshot
    }
}
