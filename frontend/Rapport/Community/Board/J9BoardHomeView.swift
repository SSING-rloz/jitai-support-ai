//
//  J9BoardHomeView.swift
//  Rapport
//

import SwiftUI

// 게시판 홈
struct BoardHomeView: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let communityId: UUID
    // 게시판 탭 선택 상태
    @Binding var section: BoardSection
    let onNavigate: (BoardRoute) -> Void
    let onExternalNavigate: (CommunityNavigationRequest) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // 상단 헤더
            header
            // 게시판 메뉴
            sectionTabs
            // 선택한 게시판 표시
            switch section {
            case .all:
                allPosts
            case .free:
                FreeBoardView(communityId: communityId, onNavigate: onNavigate)
            case .mine:
                MyBoardView(communityId: communityId, onNavigate: onNavigate)
            case .challenge:
                EmptyBoardView(title: "챌린지 게시판을 연결할 예정이에요.")
                Spacer()
            }
        }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
    }

    // 모임 이름과 정보 버튼
    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            Text(groupStore.group(communityId)?.name ?? "모임")
                .font(.system(size: 30, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
            Button { onExternalNavigate(.groupInfo(communityId)) } label: {
                Image(systemName: "info.circle").font(.system(size: 20)).frame(width: 44, height: 44)
            }
            .accessibilityLabel("모임 정보")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 20)
    }

    // 전체, 자유, 챌린지, 내 글 탭
    private var sectionTabs: some View {
        HStack(spacing: 0) {
            ForEach(BoardSection.allCases) { item in
                Button {
                    if item == .challenge { onExternalNavigate(.challengeBoard(communityId)) } else { section = item }
                } label: {
                    VStack(spacing: 14) {
                        Text(item.rawValue).font(.system(size: 16, weight: section == item ? .bold : .regular))
                        Rectangle().fill(section == item ? AppColors.primary : .clear).frame(height: 3)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(section == item ? .isSelected : [])
            }
            Button { onNavigate(.search) } label: {
                Image(systemName: "magnifyingglass").font(.system(size: 23)).frame(width: 48, height: 44)
            }
            .accessibilityLabel("게시판 검색")
        }
        .padding(.horizontal, 16)
        .overlay(alignment: .bottom) { AppColors.border.frame(height: 1) }
    }

    // 전체 글 목록
    private var allPosts: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                // 공지글
                NoticeBanner(communityId: communityId, onNavigate: onNavigate)
                let posts = groupStore.posts(in: communityId).filter { !groupStore.isNotice($0.postId) }
                // 게시글 목록
                ForEach(Array(posts.prefix(2))) { post in
                    PostListRow(post: post, onNavigate: onNavigate)
                }
                // 챌린지 미리보기
                ForEach(groupStore.challengeCards(in: communityId).prefix(1)) { card in
                    ChallengePreviewCard(card: card) { onExternalNavigate(.challengeDetail(card.challengeId)) }
                }
                ForEach(Array(posts.dropFirst(2))) { post in
                    PostListRow(post: post, onNavigate: onNavigate)
                }
                if posts.isEmpty { EmptyBoardView(title: "아직 등록된 글이 없어요.") }
            }
            .padding(20)
        }
    }
}

// 공지 배너 컴포넌트
struct NoticeBanner: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let communityId: UUID
    let onNavigate: (BoardRoute) -> Void

    var body: some View {
        if let notice = groupStore.notice(in: communityId) {
            Button { onNavigate(.detail(notice.postId)) } label: {
                HStack(spacing: 12) {
                    Image(systemName: "megaphone.fill").font(.system(size: 21))
                    Text("공지 | \(notice.title)").font(.system(size: 15, weight: .semibold)).lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 18).frame(height: 60)
                .background(AppColors.surface).clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .buttonStyle(.plain)
        }
    }
}

#Preview {
    BoardHomeView(
        communityId: CommunitySample.communityId, section: .constant(.all),
        onNavigate: { _ in }, onExternalNavigate: { _ in }
    )
    .environmentObject(BoardGroupStore.preview())
    .tint(AppColors.textPrimary)
}
