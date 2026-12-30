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

    @State private var results: [CommunityPost] = []
    @State private var nextPage = 1
    @State private var hasMore = false
    @State private var isLoading = true
    @State private var error: String?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // 검색어가 포함된 글 목록
                let posts = groupStore.api == nil ? groupStore.posts(in: communityId, query: query) : results
                ForEach(posts) { PostListRow(post: $0, onNavigate: onNavigate) }
                if groupStore.api != nil && isLoading { ProgressView() }
                if let error { Text(error) }
                if hasMore { Button("더 보기") { Task { await loadNext() } }.disabled(isLoading) }
                if posts.isEmpty && (groupStore.api == nil || (!isLoading && error == nil)) { EmptyBoardView(title: "‘\(query)’ 검색 결과가 없어요.") }
            }
            .padding(.horizontal, 20).padding(.vertical, 8)
        }
        .task(id: query) {
            results = []
            nextPage = 1
            hasMore = false
            await loadNext()
        }
    }

    private func loadNext() async {
        isLoading = true
        defer { isLoading = false }
        do {
            guard let page = try await groupStore.loadSearchResults(query, communityId: communityId, page: nextPage) else { return }
            try Task.checkCancellation()
            let previous = Set(results.map(\.postId))
            results += page.items.map { $0.post.model }.filter { !previous.contains($0.postId) }
            nextPage += 1
            hasMore = page.hasMore
            error = nil
        } catch is CancellationError {
            return
        } catch {
            self.error = error.localizedDescription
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
