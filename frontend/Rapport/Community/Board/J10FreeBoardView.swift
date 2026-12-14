//
//  J10FreeBoardView.swift
//  Rapport
//

import SwiftUI

// 자유 및 공지 게시판
struct FreeBoardView: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let communityId: UUID
    let onNavigate: (BoardRoute) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                // 공지글
                NoticeBanner(communityId: communityId, onNavigate: onNavigate)
                // 자유게시판 글 목록
                let posts = groupStore.posts(in: communityId).filter { !groupStore.isNotice($0.postId) }
                ForEach(posts) { post in PostListRow(post: post, onNavigate: onNavigate) }
                if posts.isEmpty { EmptyBoardView(title: "첫 번째 이야기를 남겨보세요.") }
            }
            .padding(20)
            .padding(.bottom, 80)
        }
        .overlay(alignment: .bottomTrailing) {
            // 게시글 작성 버튼
            Button { onNavigate(.editor(.new)) } label: {
                Image(systemName: "plus").font(.system(size: 28, weight: .bold))
                    .frame(width: 54, height: 54).background(AppColors.primary).clipShape(Circle())
            }
            .accessibilityLabel("게시글 작성")
            .padding(22)
        }
    }
}

#Preview {
    BoardHomeView(
        communityId: CommunitySample.communityId, section: .constant(.free),
        onNavigate: { _ in }, onExternalNavigate: { _ in }
    )
    .environmentObject(BoardGroupStore.preview())
    .tint(AppColors.textPrimary)
}
