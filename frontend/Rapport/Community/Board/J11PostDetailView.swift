//
//  J11PostDetailView.swift
//  Rapport
//

import SwiftUI

// 게시글 상세
struct PostDetailView: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let postId: UUID
    let onBack: () -> Void
    // 댓글 입력 데이터
    @State private var commentText = ""
    // 답글 작성 대상
    @State private var replyTarget: CommunityComment?
    @FocusState private var commentIsFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // 상단 헤더
            CommunityHeader(title: "", onBack: onBack)
            if let post = groupStore.post(postId) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        // 게시글 내용
                        postContent(post)
                        // 좋아요와 저장
                        reactions
                        // 댓글 영역
                        commentsSection
                    }
                    .padding(.horizontal, 28).padding(.top, 12).padding(.bottom, 32)
                }
            } else {
                EmptyBoardView(title: "이 글을 찾을 수 없어요.")
                Spacer()
            }
        }
        .task(id: postId) { await groupStore.refreshPost(postId) }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
    }

    // 게시글 제목, 작성자, 본문
    private func postContent(_ post: CommunityPost) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Text(post.title).font(.system(size: 28, weight: .bold))
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 16) {
                Text(groupStore.displayName(post.authorId))
                Text(post.createdAt.communityDateText)
            }
            .font(.system(size: 14)).foregroundStyle(AppColors.textSecondary)
            Text(post.content).font(.system(size: 16)).lineSpacing(5)
                .frame(maxWidth: .infinity, alignment: .leading)
            // 첨부 이미지
            if post.imageUrl != nil {
                CommunityImage(reference: post.imageUrl)
                    .frame(height: 220).frame(maxWidth: .infinity)
                    .clipped().clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    // 좋아요, 댓글 수, 저장 버튼
    private var reactions: some View {
        HStack(spacing: 24) {
            Button {
                Task { await groupStore.perform { try await groupStore.togglePostLike(postId) } }
            } label: {
                Label(
                    "\(groupStore.likeCount(postId))",
                    systemImage: groupStore.isPostLiked(postId) ? "heart.fill" : "heart"
                )
                    .foregroundStyle(groupStore.isPostLiked(postId) ? AppColors.primary : AppColors.textPrimary)
            }
            .accessibilityLabel(groupStore.isPostLiked(postId) ? "좋아요 취소" : "좋아요")
            Label("\(groupStore.comments(for: postId).count)", systemImage: "bubble.left")
            Spacer()
            Button {
                Task { await groupStore.perform { try await groupStore.togglePostSaved(postId) } }
            } label: {
                Label(
                    groupStore.isPostSaved(postId) ? "저장됨" : "저장",
                    systemImage: groupStore.isPostSaved(postId) ? "bookmark.fill" : "bookmark"
                )
            }
        }
        .font(.system(size: 16)).buttonStyle(.plain).frame(minHeight: 44)
    }

    // 댓글 입력창과 댓글 목록
    private var commentsSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("댓글 \(groupStore.comments(for: postId).count)").font(.system(size: 21, weight: .bold))
            // 답글 작성 대상 표시
            if let replyTarget {
                HStack {
                    Text("\(groupStore.displayName(replyTarget.authorId))님에게 답글")
                        .font(.system(size: 13)).foregroundStyle(AppColors.textSecondary)
                    Spacer()
                    Button("취소") { self.replyTarget = nil; commentText = "" }
                        .font(.system(size: 13)).frame(minHeight: 44)
                }
            }
            HStack(alignment: .center, spacing: 8) {
                Image(systemName: "bubble.left.and.bubble.right").font(.system(size: 21))
                // 댓글 입력창
                TextField("댓글을 입력하세요", text: $commentText, axis: .vertical)
                    .font(.system(size: 16)).lineLimit(1...5).focused($commentIsFocused)
                Button(action: submitComment) {
                    Image(systemName: "arrow.up.circle.fill").font(.system(size: 28))
                        .foregroundStyle(AppColors.textPrimary).frame(width: 44, height: 44)
                }
                .accessibilityLabel("댓글 등록")
                .disabled(commentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || groupStore.isSaving)
            }
            .padding(10).background(AppColors.surface).clipShape(RoundedRectangle(cornerRadius: 12))
            // 댓글 목록
            ForEach(groupStore.comments(for: postId).filter { groupStore.replyLink($0.commentId) == nil }) { comment in
                CommentThreadRow(comment: comment, isReply: false) { beginReply(comment) }
                // 답글 목록
                ForEach(groupStore.comments(for: postId).filter {
                    groupStore.replyLink($0.commentId)?.parentCommentId == comment.commentId
                }) { reply in
                    CommentThreadRow(comment: reply, isReply: true) { beginReply(reply) }
                        .padding(.leading, 30)
                }
            }
        }
    }

    // 닉네임을 포함한 답글 작성
    private func beginReply(_ comment: CommunityComment) {
        replyTarget = comment
        commentText = "@\(groupStore.displayName(comment.authorId)) "
        commentIsFocused = true
    }

    // 댓글 또는 답글 등록
    private func submitComment() {
        let text = commentText
        let targetId = replyTarget?.commentId
        Task {
            await groupStore.perform {
                try await groupStore.addComment(postId: postId, content: text, replyingTo: targetId)
                commentText = ""
                replyTarget = nil
                commentIsFocused = false
            }
        }
    }
}

// 댓글 및 답글 컴포넌트
private struct CommentThreadRow: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let comment: CommunityComment
    let isReply: Bool
    let onReply: () -> Void
    // 신고창 표시 여부
    @State private var asksReport = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if isReply {
                Image(systemName: "arrow.turn.down.right").font(.system(size: 17)).padding(.top, 4)
            } else {
                CommunityAvatar(userId: comment.authorId, size: 46)
            }
            VStack(alignment: .leading, spacing: 8) {
                Button(action: onReply) {
                    Text(groupStore.displayName(comment.authorId)).font(.system(size: 15, weight: .bold))
                }
                .buttonStyle(.plain)
                Text(comment.content).font(.system(size: 14)).lineSpacing(3)
                Button("답글", action: onReply)
                    .font(.system(size: 12)).foregroundStyle(AppColors.textSecondary).frame(minHeight: 32)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Menu {
                Button("신고하기", role: .destructive) { asksReport = true }
            } label: {
                Image(systemName: "ellipsis").rotationEffect(.degrees(90)).frame(width: 24, height: 44)
            }
            .accessibilityLabel("댓글 더보기")
        }
        .modifier(ReportDialog(targetId: comment.commentId, type: .comment, isPresented: $asksReport))
    }
}

#Preview {
    let store = BoardGroupStore.preview()
    if let post = store.snapshot.posts.first(where: { $0.imageUrl != nil }) {
        PostDetailView(postId: post.postId, onBack: { })
            .environmentObject(store)
    }
}
