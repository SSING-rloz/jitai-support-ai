//
//  J17SavedPostsView.swift
//  Rapport
//

import SwiftUI

// 저장한 글 화면
struct SavedPostsView: View {
    let communityId: UUID
    let onBack: () -> Void
    let onNavigate: (BoardRoute) -> Void
    let onExternalNavigate: (CommunityNavigationRequest) -> Void

    var body: some View {
        MyPostsView(
            communityId: communityId, initialTab: .saved, onBack: onBack,
            onNavigate: onNavigate, onExternalNavigate: onExternalNavigate
        )
    }
}

// 저장한 글 목록 컴포넌트
struct SavedPostList: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let communityId: UUID
    let onNavigate: (BoardRoute) -> Void
    let onExternalNavigate: (CommunityNavigationRequest) -> Void

    var body: some View {
        // 저장한 게시글
        let posts = groupStore.posts(in: communityId, tab: .saved)
        // 저장한 챌린지
        let cards = groupStore.challengeCards(in: communityId, savedOnly: true)
        ForEach(posts) { PostListRow(post: $0, savedList: true, onNavigate: onNavigate) }
        ForEach(cards) { card in
            ChallengePreviewCard(card: card) { onExternalNavigate(.challengeDetail(card.challengeId)) }
                .padding(.vertical, 14)
                .contextMenu {
                    // 챌린지 저장 해제
                    Button("저장 취소", role: .destructive) {
                        Task {
                            await groupStore.perform { try await groupStore.removeSavedChallenge(card.challengeId) }
                        }
                    }
                }
        }
        if posts.isEmpty && cards.isEmpty { EmptyBoardView(title: "저장한 글이 없어요.") }
    }
}

#Preview {
    SavedPostsView(
        communityId: CommunitySample.communityId, onBack: { },
        onNavigate: { _ in }, onExternalNavigate: { _ in }
    )
    .environmentObject(BoardGroupStore.preview())
    .tint(AppColors.textPrimary)
}
