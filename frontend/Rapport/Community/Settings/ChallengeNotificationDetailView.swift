//
//  ChallengeNotificationDetailView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI

// MARK: - J31 알림 수신 여부 및 시간 설정

struct ChallengeNotificationDetailView: View {

    @EnvironmentObject private var boardStore: BoardGroupStore

    @State private var isSaving = false
    let communityId: UUID
    let onBack: () -> Void

    // 알림 설정 상태
    @State private var settings = ChallengeReminderSettings()

    // 시간 선택 상태
    @State private var selectedTime = Date()
    @State private var showTimePicker = false

    // 저장 오류 안내
    @State private var errorMessage = ""
    @State private var showError = false

    private let softYellow = Color(
        red: 1,
        green: 242.0 / 255,
        blue: 199.0 / 255
    )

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

                    // MARK: - 알림 수신 여부

                    Text("알림 수신 여부")
                        .font(.system(
                            size: 18,
                            weight: .semibold
                        ))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .padding(.top, 42)

                    Text("원하는 알림 상태를 선택해 주세요.")
                        .font(.system(size: 13))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .padding(.top, 12)

                    // ON / OFF 버튼
                    HStack(spacing: 14) {

                        notificationOption(
                            title: "ON",
                            isEnabled: true
                        )

                        notificationOption(
                            title: "OFF",
                            isEnabled: false
                        )
                    }
                    .padding(.top, 46)

                    // 알림이 ON일 때만 아래 내용 표시
                    if settings.isEnabled {

                        // MARK: - 리마인드 시간

                        Text("챌린지 리마인드 시간")
                            .font(.system(
                                size: 16,
                                weight: .semibold
                            ))
                            .foregroundStyle(
                                AppColors.textPrimary
                            )
                            .padding(.top, 44)

                        Button {

                            prepareTimePicker()
                            showTimePicker = true

                        } label: {

                            HStack {

                                Text(settings.timeText)
                                    .font(.system(
                                        size: 15,
                                        weight: .medium
                                    ))
                                    .foregroundStyle(
                                        AppColors.textPrimary
                                    )

                                Spacer()

                                Image(
                                    systemName: "chevron.down"
                                )
                                .font(.system(size: 15))
                                .foregroundStyle(
                                    AppColors.textSecondary
                                )
                            }
                            .padding(.horizontal, 18)
                            .frame(height: 66)
                            .background(AppColors.surface)
                            .clipShape(
                                RoundedRectangle(
                                    cornerRadius: 14
                                )
                            )
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 18)

                        // MARK: - 안내 배너

                        Text(
                            "내가 설정한 시간에 챌린지 알림을 받을 수 있어요.\n필요할 때 언제든 변경할 수 있어요."
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .frame(
                            maxWidth: .infinity,
                            minHeight: 93,
                            alignment: .leading
                        )
                        .padding(.horizontal, 18)
                        .background(softYellow)
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 15
                            )
                        )
                        .padding(.top, 25)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }

            // MARK: - 저장 버튼

            PrimaryButton(title: "저장하기") {
                Task { await saveSettings() }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background(AppColors.background)

        // MARK: - 저장된 설정 불러오기

        .task { await loadSettings() }

        // MARK: - 시간 선택 시트

        .sheet(isPresented: $showTimePicker) {

            NavigationStack {

                VStack(spacing: 20) {

                    DatePicker(
                        "알림 시간",
                        selection: $selectedTime,
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .environment(
                        \.locale,
                        Locale(identifier: "ko_KR")
                    )
                    .padding(.horizontal, 24)

                    Spacer()
                }
                .padding(.top, 12)
                .navigationTitle("리마인드 시간")
                .navigationBarTitleDisplayMode(.inline)

                .toolbar {

                    ToolbarItem(
                        placement: .cancellationAction
                    ) {

                        Button("취소") {
                            showTimePicker = false
                        }
                    }

                    ToolbarItem(
                        placement: .confirmationAction
                    ) {

                        Button("확인") {

                            let components = Calendar.current
                                .dateComponents(
                                    [.hour, .minute],
                                    from: selectedTime
                                )

                            settings.hour =
                                components.hour ?? 23

                            settings.minute =
                                components.minute ?? 30

                            showTimePicker = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }

        // MARK: - 저장 오류 알림

        .alert(
            "저장하지 못했어요",
            isPresented: $showError
        ) {

            Button("확인", role: .cancel) {}

        } message: {

            Text(errorMessage)
        }
    }

    // MARK: - ON / OFF 버튼

    private func notificationOption(
        title: String,
        isEnabled: Bool
    ) -> some View {

        let isSelected = settings.isEnabled == isEnabled

        return Button {

            withAnimation(
                .easeInOut(duration: 0.2)
            ) {
                settings.isEnabled = isEnabled
            }

        } label: {

            Text(title)
                .font(.system(
                    size: 17,
                    weight: isSelected
                        ? .semibold
                        : .medium
                ))
                .foregroundStyle(
                    isSelected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary
                )
                .frame(maxWidth: .infinity)
                .frame(height: 73)
                .background(
                    isSelected
                        ? AppColors.primary
                        : AppColors.surface
                )
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 15
                    )
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(
            isSelected ? .isSelected : []
        )
    }

    // MARK: - 기존 설정 불러오기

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

    // MARK: - 시간 선택기 준비

    private func prepareTimePicker() {

        let now = Date()

        selectedTime = Calendar.current.date(
            bySettingHour: settings.hour,
            minute: settings.minute,
            second: 0,
            of: now
        ) ?? now
    }

    // MARK: - 설정 저장

    private func saveSettings() async {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }

        do {

            try await ChallengeReminderSettingsStore.update(
                settings, api: boardStore.api,
                communityId: communityId,
                userId: boardStore.currentUserId
            )

            // 저장 성공 후 J30으로 돌아가기
            onBack()

        } catch {

            errorMessage =
                "알림 설정을 저장하지 못했어요.\n\(error.localizedDescription)"

            showError = true
        }
    }
}

// MARK: - Preview

#Preview {

    ChallengeNotificationDetailView(
        communityId: CommunitySample.communityId,
        onBack: {}
    )
    .environmentObject(BoardGroupStore.preview())
}
