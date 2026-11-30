//
//  ContentView.swift
//  Rapport
//

import SwiftUI

struct ContentView: View {
    // 하단 메뉴 선택 상태
    @State private var selectedTab: AppTab = .community
    // 커뮤니티 공통 데이터
    @StateObject private var groupStore = GroupStore()
    // 화면 이동 기록
    @State private var path: [BoardRoute] = []
    // 게시판 탭 선택 상태
    @State private var boardSection: BoardSection = .all
    // 안내 알림창 표시 내용
    @State private var noticeMessage: String?
    private let communityId = CommunitySample.communityId

    var body: some View {
        // 게시판 화면 이동
        NavigationStack(path: $path) {
            rootContent
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    // 하단 내비게이션
                    BottomNavigationBar(selectedTab: $selectedTab)
                }
                .navigationDestination(for: BoardRoute.self, destination: destination)
        }
        .environmentObject(groupStore)
        .environment(\.locale, Locale(identifier: "ko_KR"))
        .background(AppColors.background)
        .tint(AppColors.textPrimary)
        .preferredColorScheme(.light)
        .disabled(!groupStore.isReady || groupStore.isSaving)
        .overlay { if !groupStore.isReady { loadingOverlay } }
        .alert(groupStore.errorMessage == nil ? "안내" : "처리하지 못했어요", isPresented: noticeIsPresented) {
            Button("확인", role: .cancel) { clearNotice() }
        } message: { Text(groupStore.errorMessage ?? noticeMessage ?? "") }
        .task { await groupStore.load() }
        .onChange(of: selectedTab) { _, _ in path.removeAll() }
    }

    // 하단 메뉴별 첫 화면
    @ViewBuilder
    private var rootContent: some View {
        switch selectedTab {
        case .community:
            BoardHomeView(
                communityId: communityId, section: $boardSection,
                onNavigate: navigate, onExternalNavigate: handleExternalNavigation
            )
        case .myPage:
            MyPostsView(
                communityId: communityId, onNavigate: navigate,
                onExternalNavigate: handleExternalNavigation
            )
        case .home: placeholderView("홈")
        case .chat: placeholderView("AI 대화")
        case .record: placeholderView("기록")
        }
    }

    // 게시판 화면 연결
    @ViewBuilder
    private func destination(_ route: BoardRoute) -> some View {
        switch route {
        case .detail(let postId):
            PostDetailView(postId: postId, onBack: returnToFreeBoard)
        case .editor(let source):
            PostEditorView(
                communityId: communityId, source: source,
                onBack: { finishEditing(source) }, onSaved: { finishEditing(source) }
            )
        case .search:
            BoardSearchView(communityId: communityId, onBack: pop, onNavigate: navigate)
        case .myPosts(let tab):
            if tab == .saved {
                SavedPostsView(
                    communityId: communityId, onBack: pop, onNavigate: navigate,
                    onExternalNavigate: handleExternalNavigation
                )
            } else {
                MyPostsView(
                    communityId: communityId, initialTab: tab, onBack: pop,
                    onNavigate: navigate, onExternalNavigate: handleExternalNavigation
                )
            }
        }
    }

    // 다음 화면으로 이동
    private func navigate(_ route: BoardRoute) { path.append(route) }

    // 이전 화면으로 이동
    private func pop() {
        if !path.isEmpty { path.removeLast() }
    }

    // 자유게시판으로 이동
    private func returnToFreeBoard() {
        selectedTab = .community
        boardSection = .free
        path.removeAll()
    }

    // 작성 또는 수정 후 목록으로 이동
    private func finishEditing(_ source: PostEditorSource) {
        if source == .new { returnToFreeBoard() } else { pop() }
    }

    // 데이터 로딩 및 재시도 화면
    private var loadingOverlay: some View {
        ZStack {
            AppColors.background.opacity(0.9)
            if groupStore.isLoading {
                ProgressView()
            } else {
                VStack(spacing: 16) {
                    Text("데이터를 불러오지 못했어요.").font(.system(size: 15, weight: .semibold))
                    PrimaryButton(title: "다시 불러오기") { Task { await groupStore.load() } }
                }
                .padding(32)
            }
        }
    }

    // 아직 연결하지 않은 화면 안내
    private func placeholderView(_ title: String) -> some View {
        VStack(spacing: 12) {
            Text(title).font(.system(size: 24, weight: .bold))
            Text("추후 구현할 화면입니다.").foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
    }

    // 안내 알림창 표시 여부
    private var noticeIsPresented: Binding<Bool> {
        Binding(
            get: { groupStore.errorMessage != nil || noticeMessage != nil },
            set: { if !$0 { clearNotice() } }
        )
    }

    // 안내 내용 초기화
    private func clearNotice() {
        groupStore.errorMessage = nil
        noticeMessage = nil
    }

    // 모임 정보와 챌린지 화면 연결
    private func handleExternalNavigation(_ request: CommunityNavigationRequest) {
        switch request {
        case .groupInfo: noticeMessage = "모임 정보 화면은 준비 중이에요."
        case .challengeBoard, .challengeDetail: noticeMessage = "챌린지 화면은 준비 중이에요."
        }
    }
}

#Preview {
    ContentView()
}
