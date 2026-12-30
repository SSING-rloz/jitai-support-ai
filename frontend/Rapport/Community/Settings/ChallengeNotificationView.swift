//
//  ChallengeNotificationView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI

// MARK: - J30 챌린지 알림 화면

struct ChallengeNotificationView: View {

    @EnvironmentObject private var boardStore: BoardGroupStore

    let communityId: UUID
    let onBack: () -> Void

    // 저장된 알림 설정
    @State private var settings = ChallengeReminderSettings()

    // J31 설정 화면 열기
    @State private var showNotificationSettings = false

    var body: some View {

        VStack(spacing: 0) {

            // MARK: - 상단 헤더

            CommunityHeader(
                title: "챌린지 알림",
                onBack: onBack
            )
            .padding(.vertical, 12)

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)

            ScrollView {

                VStack(
                    alignment: .leading,
                    spacing: 0
                ) {

                    // MARK: - 소개 문구

                    Text("모임 챌린지 소식을 받아보세요.")
                        .font(.system(size: 14))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .padding(.top, 42)

                    // MARK: - 알림 설정 제목

                    Text("알림 설정")
                        .font(.system(
                            size: 17,
                            weight: .semibold
                        ))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .padding(.top, 43)

                    // MARK: - 수신 여부

                    settingsRow(
                        title: "수신여부",
                        value: settings.isEnabled ? "ON" : "OFF"
                    ) {

                        showNotificationSettings = true

                    }
                    .padding(.top, 22)

                    // MARK: - 리마인드 시간

                    settingsRow(
                        title: "챌린지 리마인드 시간",
                        value: settings.timeText
                    ) {

                        showNotificationSettings = true

                    }
                    .padding(.top, 16)

                    // MARK: - 안내 배너

                    VStack(
                        alignment: .leading,
                        spacing: 8
                    ) {

                        Text(
                            "알림을 켜두면 챌린지를 잊지 않고\n꾸준히 이어가는 데 도움이 돼요."
                        )
                        .font(.system(size: 13))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .fixedSize(
                            horizontal: false,
                            vertical: true
                        )
                    }
                    .frame(
                        maxWidth: .infinity,
                        minHeight: 95,
                        alignment: .leading
                    )
                    .padding(.horizontal, 18)
                    .background(
                        Color(
                            red: 1,
                            green: 242.0 / 255,
                            blue: 199.0 / 255
                        )
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 16)
                    )
                    .padding(.top, 34)

                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .background(AppColors.background)

        // MARK: - 저장된 알림 설정 불러오기

        .task { await loadSettings() }

        // MARK: - J31 알림 상세 설정 연결

        .fullScreenCover(
            isPresented: $showNotificationSettings,
            onDismiss: { Task { await loadSettings() } }
        ) {

            ChallengeNotificationDetailView(
                communityId: communityId,
                onBack: {
                    showNotificationSettings = false
                }
            )
            .environmentObject(boardStore)
        }
    }

    // MARK: - 공통 설정 행

    private func settingsRow(
        title: String,
        value: String,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            HStack(spacing: 10) {

                Text(title)
                    .font(.system(
                        size: 14,
                        weight: .medium
                    ))
                    .foregroundStyle(
                        AppColors.textPrimary
                    )

                Spacer(minLength: 8)

                Text(value)
                    .font(.system(size: 12))
                    .foregroundStyle(
                        AppColors.textSecondary
                    )
                    .lineLimit(1)

                Image(systemName: "chevron.right")
                    .font(.system(
                        size: 13,
                        weight: .medium
                    ))
                    .foregroundStyle(
                        AppColors.textSecondary
                    )
            }
            .padding(.horizontal, 16)
            .frame(height: 61)
            .background(AppColors.surface)
            .clipShape(
                RoundedRectangle(cornerRadius: 12)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 알림 설정 불러오기

    private func loadSettings() async {
        do {
            settings = try await ChallengeReminderSettingsStore.fetch(
                api: boardStore.api, communityId: communityId, userId: boardStore.currentUserId
            )
        } catch is CancellationError {
            return
        } catch {
            boardStore.errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Preview

#Preview {

    ChallengeNotificationView(
        communityId: CommunitySample.communityId,
        onBack: {}
    )
    .environmentObject(BoardGroupStore.preview())
}
