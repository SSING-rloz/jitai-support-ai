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
    @State private var selectedChallenge: LocalChallengeCard?
    @State private var showEvents = false
    @State private var loadedBoard = false

    // J18 챌린지 목록 표시 여부
    @State private var showChallengeList = false
    // J27 모임 정보 화면
    @State private var showGroupInfo = false

    let communityId: UUID

    var body: some View {

        NavigationStack(path: $path) {

            Group {

                if loadedBoard && boardStore.isJoined(communityId) {

                    BoardHomeView(
                        communityId: communityId,
                        section: $boardSection,
                        onNavigate: navigate,
                        onExternalNavigate: handleExternalNavigation
                    )
                    .refreshable { await loadBoard() }

                } else if !loadedBoard {

                    ProgressView("게시판 불러오는 중...")

                } else {

                    VStack(spacing: 16) {

                        Text(
                            boardStore.errorMessage
                            ?? "게시판을 불러오지 못했어요."
                        )

                        Button("다시 불러오기") {
                            Task {
                                await loadBoard()
                            }
                        }
                    }
                    .padding()
                }
            }

            // 상단 닫기 버튼
            .safeAreaInset(edge: .top) {

                HStack {

                    if boardStore.isJoined(communityId) {
                        Button { showEvents = true } label: { Label("일정", systemImage: "calendar") }
                            .padding(.leading, 20)
                    }
                    Spacer()

                    Button("닫기") {
                        dismiss()
                    }
                    .padding(.horizontal, 20)
                }
                .frame(height: 44)
                .background(AppColors.background)
            }

            // 게시판 내부 화면 이동
            .navigationDestination(
                for: BoardRoute.self
            ) { route in

                destination(route)
            }
        }

        // 기존 커뮤니티 데이터 연결
        .environmentObject(boardStore)

        .task {
            await loadBoard()
        }

        // MARK: - 기존 안내 알림

        .alert(
            "안내",
            isPresented: Binding(
                get: {
                    boardStore.errorMessage != nil && loadedBoard && boardStore.isJoined(communityId)
                },
                set: { newValue in
                    if !newValue {
                        boardStore.errorMessage = nil
                    }
                }
            )
        ) {

            Button("확인", role: .cancel) {
                boardStore.errorMessage = nil
            }

        } message: {

            Text(boardStore.errorMessage ?? "")
        }

        // MARK: - J18 챌린지 목록 연결

        .fullScreenCover(
            isPresented: $showChallengeList, onDismiss: { Task { await boardStore.refreshChallenges(communityId) } }
        ) {

            ChallengeListView(
                communityId: communityId,
                api: boardStore.api,
                onBack: {
                    showChallengeList = false
                }
            )
        }
        // MARK: - J27 모임 정보 화면 연결

        .fullScreenCover(
            isPresented: $showGroupInfo, onDismiss: { if !boardStore.isJoined(communityId) { dismiss() } }
        ) {

            GroupInfoView(
                communityId: communityId,
                onBack: {
                    showGroupInfo = false
                }
            )
            .environmentObject(boardStore)
        }
        .fullScreenCover(isPresented: $showEvents) {
            CommunityEventsView(communityId: communityId, onBack: { showEvents = false })
        }
        .fullScreenCover(item: $selectedChallenge, onDismiss: { Task { await boardStore.refreshChallenges(communityId) } }) { card in
            ChallengeDetailView(
                communityId: communityId, title: card.title, period: card.period, participantText: card.participantText,
                onBack: { selectedChallenge = nil }, api: boardStore.api, challengeId: card.challengeId
            )
        }
    }

    private func loadBoard() async {
        if boardStore.api != nil {
            await boardStore.refreshBoard(communityId)
        } else {
            await boardStore.load()
        }
        loadedBoard = true
    }

    // MARK: - 기존 게시판 화면 이동

    @ViewBuilder
    private func destination(
        _ route: BoardRoute
    ) -> some View {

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
                onBack: {
                    finishEditing(source)
                },
                onSaved: {
                    finishEditing(source)
                }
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

    // MARK: - 다음 화면으로 이동

    private func navigate(
        _ route: BoardRoute
    ) {

        path.append(route)
    }

    // MARK: - 이전 화면으로 이동

    private func pop() {

        if !path.isEmpty {
            path.removeLast()
        }
    }

    // MARK: - 자유게시판으로 돌아가기

    private func returnToFreeBoard() {

        boardSection = .free
        path.removeAll()
    }

    // MARK: - 글 작성 또는 수정 완료

    private func finishEditing(
        _ source: PostEditorSource
    ) {

        if source == .new {
            returnToFreeBoard()
        } else {
            pop()
        }
    }

    // MARK: - 외부 화면 이동

    private func handleExternalNavigation(
        _ request: CommunityNavigationRequest
    ) {

        switch request {

        // J27 모임 정보 연결
        case .groupInfo:
            showGroupInfo = true

        // J9 → J18 챌린지 목록
        case .challengeBoard:
            showChallengeList = true

        case .challengeDetail(let challengeId):
            selectedChallenge = boardStore.challengeCards(in: communityId).first { $0.challengeId == challengeId }
        }
    }
}
