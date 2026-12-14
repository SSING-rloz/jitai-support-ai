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

    // 용직 오빠 게시판 전용 데이터 저장소
    @StateObject private var boardStore = BoardGroupStore()

    // 게시판 탭 상태
    @State private var boardSection: BoardSection = .all

    var body: some View {
        NavigationStack {
            Group {
                if boardStore.isReady {
                    BoardHomeView(
                        communityId: CommunitySample.communityId,
                        section: $boardSection,
                        onNavigate: { _ in
                            // 다음 단계에서 화면 이동 연결
                        },
                        onExternalNavigate: { _ in
                            // 다음 단계에서 모임/챌린지 연결
                        }
                    )
                } else if boardStore.isLoading {
                    ProgressView("게시판 불러오는 중...")
                } else {
                    VStack(spacing: 16) {
                        Text(boardStore.errorMessage ?? "게시판을 준비하고 있어요.")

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
        }
        .environmentObject(boardStore)
        .task {
            await boardStore.load()
        }
    }
}
