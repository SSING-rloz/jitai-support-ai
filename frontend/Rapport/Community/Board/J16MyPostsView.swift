//
//  J16MyPostsView.swift
//  Rapport
//

import SwiftUI

// 내 글 목록
struct MyPostsView: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    // 내 글 탭 선택 상태
    @State private var selectedTab: PostTab
    let communityId: UUID
    var onBack: (() -> Void)?
    let onNavigate: (BoardRoute) -> Void
    let onExternalNavigate: (CommunityNavigationRequest) -> Void

    init(
        communityId: UUID, initialTab: PostTab = .written, onBack: (() -> Void)? = nil,
        onNavigate: @escaping (BoardRoute) -> Void,
        onExternalNavigate: @escaping (CommunityNavigationRequest) -> Void
    ) {
        self.communityId = communityId
        self.onBack = onBack
        self.onNavigate = onNavigate
        self.onExternalNavigate = onExternalNavigate
        _selectedTab = State(initialValue: initialTab)
    }

    var body: some View {
        VStack(spacing: 0) {
            // 상단 헤더
            CommunityHeader(title: "내 글", onBack: onBack)
            // 내 글 메뉴
            PostTabs(selectedTab: $selectedTab)
            ScrollView {
                LazyVStack(spacing: 8) {
                    // 선택한 목록 표시
                    switch selectedTab {
                    case .written:
                        // 내가 쓴 글과 임시저장 글
                        WrittenPostList(communityId: communityId, onNavigate: onNavigate)
                    case .saved:
                        // 저장한 게시글과 챌린지
                        SavedPostList(
                            communityId: communityId, onNavigate: onNavigate,
                            onExternalNavigate: onExternalNavigate
                        )
                    case .liked, .commented:
                        // 좋아요 또는 댓글 단 글
                        let posts = groupStore.posts(in: communityId, tab: selectedTab)
                        ForEach(posts) { PostListRow(post: $0, onNavigate: onNavigate) }
                        if posts.isEmpty { EmptyBoardView(title: "해당하는 글이 없어요.") }
                    }
                }
                .padding(.horizontal, 20).padding(.vertical, 28)
            }
        }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
    }
}

#Preview {
    MyPostsView(
        communityId: CommunitySample.communityId, onBack: { },
        onNavigate: { _ in }, onExternalNavigate: { _ in }
    )
    .environmentObject(BoardGroupStore.preview())
    .tint(AppColors.textPrimary)
}
