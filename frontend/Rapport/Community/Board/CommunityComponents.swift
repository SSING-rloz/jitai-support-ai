//
//  CommunityComponents.swift
//  Rapport
//

import SwiftUI
import UIKit

// 공통 상단 헤더
struct CommunityHeader: View {
    let title: String
    var onBack: (() -> Void)?

    var body: some View {
        HStack {
            if let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .medium))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("뒤로")
            } else {
                // 제목을 중앙에 배치하기 위한 공간
                Color.clear.frame(width: 44, height: 44)
            }
            Spacer()
            Text(title).font(.system(size: 20, weight: .bold))
            Spacer()
            // 제목을 중앙에 배치하기 위한 공간
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 8)
        .foregroundStyle(AppColors.textPrimary)
    }
}

// 로컬 이미지 및 URL 이미지 표시
struct CommunityImage: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let reference: String?
    var symbol = "photo"

    var body: some View {
        Group {
            if let data = groupStore.imageData(reference), let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else if let reference, let url = URL(string: reference),
                    url.scheme == "https" || url.scheme == "http" {
                AsyncImage(url: url) { phase in
                    if let image = phase.image { image.resizable().scaledToFill() } else { placeholder }
                }
            } else {
                placeholder
            }
        }
    }

    // 이미지가 없을 때 표시할 기본 영역
    private var placeholder: some View {
        ZStack {
            AppColors.surface
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(AppColors.textSecondary)
        }
    }
}

// 작성자 프로필 이미지
struct CommunityAvatar: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let userId: UUID
    var size: CGFloat = 52

    var body: some View {
        CommunityImage(reference: groupStore.profileImage(userId), symbol: "person.fill")
            .frame(width: size, height: size)
            .clipShape(Circle())
            .accessibilityLabel(groupStore.displayName(userId))
    }
}

// 게시글 목록 컴포넌트
struct PostListRow: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let post: CommunityPost
    var managesOwnPost = false
    var savedList = false
    let onNavigate: (BoardRoute) -> Void
    // 삭제 확인창 표시 여부
    @State private var asksDelete = false
    // 신고창 표시 여부
    @State private var asksReport = false

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Button { onNavigate(.detail(post.postId)) } label: {
                HStack(alignment: .top, spacing: 14) {
                    CommunityAvatar(userId: post.authorId)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(post.title).font(.system(size: 16, weight: .semibold)).lineLimit(1)
                        Text(post.content).font(.system(size: 14))
                            .foregroundStyle(AppColors.textSecondary).lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Menu {
                // 내가 쓴 글 수정 및 삭제
                if managesOwnPost && post.authorId == groupStore.currentUserId {
                    Button("삭제하기", role: .destructive) { asksDelete = true }
                    Button("수정하기") { onNavigate(.editor(.post(post.postId))) }
                // 저장한 글에서는 원문 대신 저장 관계만 제거
                } else if savedList {
                    Button("삭제하기", role: .destructive) { toggleSaved() }
                } else {
                    Button("신고하기", role: .destructive) { asksReport = true }
                    Button(groupStore.isPostSaved(post.postId) ? "저장 취소" : "저장하기") { toggleSaved() }
                }
            } label: {
                Image(systemName: "ellipsis").rotationEffect(.degrees(90))
                    .font(.system(size: 20, weight: .semibold)).frame(width: 32, height: 44)
            }
            .accessibilityLabel("\(post.title) 더보기")
        }
        .padding(.vertical, 20)
        .foregroundStyle(AppColors.textPrimary)
        .confirmationDialog("이 글을 삭제할까요?", isPresented: $asksDelete, titleVisibility: .visible) {
            Button("삭제하기", role: .destructive) {
                Task { await groupStore.perform { try await groupStore.deletePost(post.postId) } }
            }
        }
        .modifier(ReportDialog(targetId: post.postId, type: .post, isPresented: $asksReport))
    }

    // 게시글 저장 또는 저장 해제
    private func toggleSaved() {
        Task { await groupStore.perform { try await groupStore.togglePostSaved(post.postId) } }
    }
}

// 신고 사유 선택 및 저장 안내
struct ReportDialog: ViewModifier {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let targetId: UUID
    let type: ReportTarget
    @Binding var isPresented: Bool
    @State private var showsReceipt = false

    func body(content: Content) -> some View {
        content
            .confirmationDialog("신고 사유를 선택해 주세요", isPresented: $isPresented, titleVisibility: .visible) {
                ForEach(["욕설·비방", "광고·스팸", "부적절한 내용"], id: \.self) { reason in
                    Button(reason) {
                        Task {
                            await groupStore.perform {
                                try await groupStore.report(targetId: targetId, type: type, reason: reason)
                                showsReceipt = true
                            }
                        }
                    }
                }
            }
            .alert("신고 내용 저장", isPresented: $showsReceipt) {
                Button("확인", role: .cancel) { }
            } message: {
                Text("현재 시연에서는 기기에만 저장되며 운영자에게 전송되지 않습니다.")
            }
    }
}

// 챌린지 미리보기 카드
struct ChallengePreviewCard: View {
    let card: LocalChallengeCard
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 14) {
                CommunityImage(reference: nil, symbol: card.symbol)
                    .frame(width: 76, height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 8) {
                    Text(card.title).font(.system(size: 17, weight: .bold))
                    Text(card.period).font(.system(size: 13))
                    Text(card.participantText).font(.system(size: 14))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .background(AppColors.background)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).stroke(AppColors.border, lineWidth: 1) }
        }
        .buttonStyle(.plain)
    }
}

// 목록이 비어 있을 때 안내
struct EmptyBoardView: View {
    let title: String
    var body: some View {
        Text(title).font(.system(size: 15)).foregroundStyle(AppColors.textSecondary)
            .frame(maxWidth: .infinity).padding(.vertical, 60)
    }
}

// 내 글 탭 메뉴
struct PostTabs: View {
    @Binding var selectedTab: PostTab
    var body: some View {
        HStack(spacing: 0) {
            ForEach(PostTab.allCases) { tab in
                Button { selectedTab = tab } label: {
                    VStack(spacing: 14) {
                        Text(tab.rawValue)
                            .font(.system(size: 14, weight: selectedTab == tab ? .bold : .regular))
                            .lineLimit(1).minimumScaleFactor(0.8)
                        Rectangle().fill(selectedTab == tab ? AppColors.primary : .clear).frame(height: 3)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selectedTab == tab ? .isSelected : [])
            }
        }
        .padding(.top, 18)
        .overlay(alignment: .bottom) { AppColors.border.frame(height: 1) }
    }
}

// 내가 쓴 글과 임시저장 글 목록
struct WrittenPostList: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let communityId: UUID
    let onNavigate: (BoardRoute) -> Void
    // 삭제할 임시저장 글
    @State private var pendingDraftDeletion: UUID?

    // 최근 수정한 순서로 글과 초안 정렬
    private var items: [WrittenPostItem] {
        let posts = groupStore.posts(in: communityId, tab: .written).map { WrittenPostItem.post($0) }
        let drafts = groupStore.drafts(in: communityId).map { WrittenPostItem.draft($0) }
        return (posts + drafts).sorted { $0.updatedAt > $1.updatedAt }
    }

    var body: some View {
        LazyVStack(spacing: 8) {
            if items.isEmpty { EmptyBoardView(title: "아직 작성한 글이 없어요.") }
            ForEach(items) { item in
                switch item {
                case .post(let post):
                    PostListRow(post: post, managesOwnPost: true, onNavigate: onNavigate)
                case .draft(let draft):
                    draftRow(draft)
                }
            }
        }
        .confirmationDialog("임시저장한 글을 삭제할까요?", isPresented: Binding(
            get: { pendingDraftDeletion != nil },
            set: { if !$0 { pendingDraftDeletion = nil } }
        ), titleVisibility: .visible) {
            if let draftId = pendingDraftDeletion {
                Button("삭제하기", role: .destructive) {
                    Task { await groupStore.perform { try await groupStore.deleteDraft(draftId) } }
                }
            }
        }
    }

    // 임시저장 글 컴포넌트
    private func draftRow(_ draft: LocalPostDraft) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Button { onNavigate(.editor(.draft(draft.draftId))) } label: {
                HStack(alignment: .top, spacing: 14) {
                    CommunityAvatar(userId: draft.authorId)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("임시저장").font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 7).padding(.vertical, 3)
                            .background(AppColors.primary.opacity(0.25)).clipShape(Capsule())
                        Text(draft.title.isEmpty ? "제목 없는 글" : draft.title)
                            .font(.system(size: 16, weight: .semibold)).lineLimit(1)
                        Text(draft.content).font(.system(size: 14))
                            .foregroundStyle(AppColors.textSecondary).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .buttonStyle(.plain)
            Menu {
                Button("삭제하기", role: .destructive) { pendingDraftDeletion = draft.draftId }
                Button("수정하기") { onNavigate(.editor(.draft(draft.draftId))) }
            } label: {
                Image(systemName: "ellipsis").rotationEffect(.degrees(90)).frame(width: 32, height: 44)
            }
            .accessibilityLabel("임시저장 글 더보기")
        }
        .padding(.vertical, 20)
    }
}

// 게시글과 초안을 한 목록에서 사용하기 위한 구분
private enum WrittenPostItem: Identifiable {
    case post(CommunityPost)
    case draft(LocalPostDraft)
    var id: UUID {
        switch self {
        case .post(let value): return value.postId
        case .draft(let value): return value.draftId
        }
    }
    var updatedAt: Date {
        switch self {
        case .post(let value): return value.updatedAt
        case .draft(let value): return value.updatedAt
        }
    }
}
