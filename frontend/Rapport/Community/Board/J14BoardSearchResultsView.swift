//
//  J14BoardSearchResultsView.swift
//  Rapport
//

import SwiftUI

// 게시판 검색 결과
struct BoardSearchResultsView: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let communityId: UUID
    let query: String
    let onNavigate: (BoardRoute) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // 검색어가 포함된 글 목록
                let posts = groupStore.posts(in: communityId, query: query)
                ForEach(posts) { PostListRow(post: $0, onNavigate: onNavigate) }
                if posts.isEmpty { EmptyBoardView(title: "‘\(query)’ 검색 결과가 없어요.") }
            }
            .padding(.horizontal, 20).padding(.vertical, 8)
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        CommunityHeader(title: "", onBack: { })
        HStack {
            Image(systemName: "magnifyingglass")
            Text("운동")
            Spacer()
        }
        .padding(16).background(AppColors.surface).padding(28)
        BoardSearchResultsView(communityId: CommunitySample.communityId, query: "운동", onNavigate: { _ in })
    }
    .environmentObject(BoardGroupStore.preview())
    .tint(AppColors.textPrimary)
}
