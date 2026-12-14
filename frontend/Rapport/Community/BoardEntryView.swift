//
//  BoardEntryView.swift
//  Rapport
//
//  Created by yena on 12/14/26.
//

import Foundation

import SwiftUI

struct BoardEntryView: View {
    @Environment(\.dismiss) private var dismiss

    // 게시판 전용 데이터 저장소
    @EnvironmentObject private var boardStore: BoardGroupStore

    // 게시판 상태 관리
    @State private var boardSection: BoardSection = .all
    @State private var path: [BoardRoute] = []
    @State private var noticeMessage: String?

    private let communityId = CommunitySample.communityId

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if boardStore.isReady {
                    BoardHomeView(
                        communityId: communityId,
                        section: $boardSection,
                        onNavigate: navigate,
                        onExternalNavigate: handleExternalNavigation
                    )
                } else if boardStore.isLoading {
                    ProgressView("게시판 불러오는 중...")
                } else {
                    VStack(spacing: 16) {
                        Text(
                            boardStore.errorMessage
                            ?? "게시판을 불러오지 못했어요."
                        )

                        Button("다시 불러오기") {
                            Task { await boardStore.load() }
                        }
                    }
                    .padding()
                }
            }
            .safeAreaInset(edge: .top) {
                HStack {
                    Spacer()

                    Button("닫기") {
                        dismiss()
                    }
                    .padding(.horizontal, 20)
                }
                .frame(height: 44)
                .background(AppColors.background)
            }
            .navigationDestination(for: BoardRoute.self) { route in
                destination(route)
            }
        }
        .environmentObject(boardStore)
        .task {
            await boardStore.load()
        }
        .alert(
            "안내",
            isPresented: Binding(
                get: { noticeMessage != nil },
                set: {
                    if !$0 { noticeMessage = nil }
                }
            )
        ) {
            Button("확인", role: .cancel) {
                noticeMessage = nil
            }
        } message: {
            Text(noticeMessage ?? "")
        }
    }

    // MARK: - 화면 이동

    @ViewBuilder
    private func destination(_ route: BoardRoute) -> some View {
        switch route {

        // J11 게시글 상세
        case .detail(let postId):
            PostDetailView(
                postId: postId,
                onBack: returnToFreeBoard
            )

        // J12 게시글 작성 및 수정
        case .editor(let source):
            PostEditorView(
                communityId: communityId,
                source: source,
                onBack: { finishEditing(source) },
                onSaved: { finishEditing(source) }
            )

        // J13~J14 게시판 검색
        case .search:
            BoardSearchView(
                communityId: communityId,
                onBack: pop,
                onNavigate: navigate
            )

        // J15~J17 내 글 및 저장한 글
        case .myPosts(let tab):
            if tab == .saved {
                SavedPostsView(
                    communityId: communityId,
                    onBack: pop,
                    onNavigate: navigate,
                    onExternalNavigate: handleExternalNavigation
                )
            } else {
                MyPostsView(
                    communityId: communityId,
                    initialTab: tab,
                    onBack: pop,
                    onNavigate: navigate,
                    onExternalNavigate: handleExternalNavigation
                )
            }
        }
    }

    // 다음 화면으로 이동
    private func navigate(_ route: BoardRoute) {
        path.append(route)
    }

    // 이전 화면으로 이동
    private func pop() {
        if !path.isEmpty {
            path.removeLast()
        }
    }

    // 자유게시판으로 돌아가기
    private func returnToFreeBoard() {
        boardSection = .free
        path.removeAll()
    }

    // 글 작성 또는 수정 완료
    private func finishEditing(_ source: PostEditorSource) {
        if source == .new {
            returnToFreeBoard()
        } else {
            pop()
        }
    }

    // 아직 구현하지 않은 모임·챌린지 화면
    private func handleExternalNavigation(
        _ request: CommunityNavigationRequest
    ) {
        switch request {
        case .groupInfo:
            noticeMessage = "모임 정보 화면은 준비 중이에요."

        case .challengeBoard, .challengeDetail:
            noticeMessage = "챌린지 화면은 준비 중이에요."
        }
    }
}
