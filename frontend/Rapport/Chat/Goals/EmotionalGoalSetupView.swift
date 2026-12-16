//
//  EmotionalGoalSetupView.swift
//  Rapport
//
//  Created by yena on 12/16/26.
//


import SwiftUI

// MARK: - C8 정서 목표 설정

struct EmotionalGoalSetupView: View {

    @Binding var selectedTab: AppTab
    @Environment(\.dismiss) private var dismiss
    
    // C8 기본 정서 목표 / 취침 전 휴대폰 줄이기 구분
    var isBedtimePhoneGoal: Bool = false

    // 챌린지 시작 날짜: 기본값 내일
    @State private var startDate =
        Calendar.current.date(
            byAdding: .day,
            value: 1,
            to: Date()
        ) ?? Date()

    // 미리 알림 설정 (시연용)
    @State private var isReminderEnabled = true

    @State private var reminderTime =
        Calendar.current.date(
            bySettingHour: 23,
            minute: 30,
            second: 0,
            of: Date()
        ) ?? Date()

    @State private var showDemoAlert = false

    var body: some View {

        VStack(spacing: 0) {

            // MARK: - 상단 헤더
            HStack {

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .frame(
                            width: 70,
                            height: 48,
                            alignment: .leading
                        )
                }

                Spacer()

                Text("목표 설정하기")
                    .font(.system(
                        size: 18,
                        weight: .semibold
                    ))

                Spacer()

                Button("대화 종료") {
                    dismiss()
                    selectedTab = .home
                }
                .font(.system(size: 12))
                .foregroundStyle(
                    AppColors.textSecondary
                )
                .frame(
                    width: 70,
                    height: 48,
                    alignment: .trailing
                )
            }
            .padding(.horizontal, 24)

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)

            // MARK: - 목표 내용

            ScrollView {

                VStack(alignment: .leading, spacing: 0) {

                    Text("목표 설정하기")
                        .font(.system(
                            size: 24,
                            weight: .semibold
                        ))
                        .padding(.top, 36)

                    Text(
                        isBedtimePhoneGoal
                            ? "자기 전 10분 동안 휴대폰을 내려놓아 볼까요?\n잠들기 전 잠깐 쉬는 시간을 만들어봐요."
                            : "하루 10분, 나를 위한 시간을 써 볼까요?\n좋아하는 활동으로 작은 즐거움을 더해봐요."
                    )                    .font(.system(size: 15))
                    .foregroundStyle(
                        AppColors.textPrimary
                    )
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )
                    .padding(.top, 22)

                    // 1. 정서 목표 카드
                    goalCard
                        .padding(.top, 42)

                    Text(
                        isBedtimePhoneGoal
                            ? "잠자기 전에는 휴대폰 대신\n가벼운 스트레칭이나 독서를 해봐요."
                            : "음악 듣기, 독서, 그림 그리기 등\n내가 좋아하는 활동을 선택해 보세요."                    )
                    .font(.system(size: 13))
                    .foregroundStyle(
                        AppColors.textSecondary
                    )
                    .padding(.top, 20)

                    // 2. 시작 날짜
                    Text("언제 시작할까요?")
                        .font(.system(
                            size: 14,
                            weight: .semibold
                        ))
                        .padding(.top, 38)

                    DatePicker(
                        "시작 날짜",
                        selection: $startDate,
                        in: Date()...,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                    .environment(
                        \.locale,
                        Locale(identifier: "ko_KR")
                    )
                    .padding(.horizontal, 16)
                    .frame(height: 53)
                    .background(AppColors.surface)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )
                    .padding(.top, 16)

                    // 3. 미리 알림
                    HStack {

                        Text("미리 알림")
                            .font(.system(
                                size: 15,
                                weight: .semibold
                            ))

                        Spacer()

                        Toggle(
                            "미리 알림",
                            isOn: $isReminderEnabled
                        )
                        .labelsHidden()
                        .tint(AppColors.primary)
                    }
                    .padding(.top, 24)

                    // 4. 알림 시간
                    if isReminderEnabled {

                        HStack {

                            VStack(
                                alignment: .leading,
                                spacing: 8
                            ) {
                                Label(
                                    "목표 시간에 알림",
                                    systemImage: "clock"
                                )
                                .font(.system(
                                    size: 13,
                                    weight: .semibold
                                ))

                                Text("알림 받을 시간을 선택하세요.")
                                    .font(.system(size: 12))
                                    .foregroundStyle(
                                        AppColors.textSecondary
                                    )
                            }

                            Spacer()

                            DatePicker(
                                "알림 시간",
                                selection: $reminderTime,
                                displayedComponents:
                                    .hourAndMinute
                            )
                            .labelsHidden()
                            .datePickerStyle(.compact)
                            .environment(
                                \.locale,
                                Locale(identifier: "ko_KR")
                            )
                        }
                        .padding(16)
                        .background(AppColors.surface)
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 14
                            )
                        )
                        .padding(.top, 16)
                    }

                    // 5. 챌린지 기록 안내
                    Text(
                        "래포에게 와서 오늘의 챌린지 결과를 기록해 주세요!"
                    )
                    .font(.system(
                        size: 12,
                        weight: .medium
                    ))
                    .foregroundStyle(
                        AppColors.textPrimary
                    )
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .padding(16)
                    .background(
                        Color(
                            red: 1,
                            green: 249.0 / 255,
                            blue: 236.0 / 255
                        )
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )
                    .padding(.top, 24)

                    // 6. 챌린지 시작
                    PrimaryButton(
                        title: "이 목표로 챌린지 시작하기"
                    ) {
                        showDemoAlert = true
                    }
                    .padding(.top, 22)

                    // 7. 나중에 하기
                    Button {
                        dismiss()
                    } label: {
                        Text("지금은 알아두기만 할게요")
                            .font(.system(size: 12))
                            .foregroundStyle(
                                AppColors.textSecondary
                            )
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
        }
        .background(AppColors.background)

        // 시연용 알림
        .alert(
            "정서 챌린지 설정",
            isPresented: $showDemoAlert
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(
                "화면 테스트가 완료되었어요. 목표 저장과 실제 알림 예약은 추후 구현할 예정이에요."
            )
        }
    }

    // MARK: - 정서 목표 카드

    private var goalCard: some View {

        VStack(alignment: .leading, spacing: 18) {

            Text("정서 챌린지")
                .font(.system(
                    size: 11,
                    weight: .semibold
                ))
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    Color(
                        red: 1,
                        green: 242.0 / 255,
                        blue: 199.0 / 255
                    )
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 10)
                )

            Text("하루 10분, 나를 위한 시간")
                .font(.system(
                    size: 18,
                    weight: .semibold
                ))

            HStack(spacing: 10) {
                goalChip("독서 · 취미")
                goalChip("3일 챌린지")
            }

            Text(
                "거창한 목표가 아니어도 괜찮아요.\n작은 즐거움이 기분에 주는 변화를 살펴봐요."
            )
            .font(.system(size: 12))
            .foregroundStyle(
                AppColors.textSecondary
            )
            .fixedSize(
                horizontal: false,
                vertical: true
            )
        }
        .padding(18)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - 목표 정보 칩

    private func goalChip(_ title: String) -> some View {
        Text(title)
            .font(.system(
                size: 12,
                weight: .medium
            ))
            .foregroundStyle(AppColors.textPrimary)
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(AppColors.background)
            .clipShape(
                RoundedRectangle(cornerRadius: 9)
            )
    }
}

// MARK: - Preview


#Preview("C8 - 정서 목표") {
    @Previewable @State var selectedTab: AppTab = .chat

    EmotionalGoalSetupView(
        selectedTab: $selectedTab,
        isBedtimePhoneGoal: false
    )
}

#Preview("휴대폰 줄이기 목표") {
    @Previewable @State var selectedTab: AppTab = .chat

    EmotionalGoalSetupView(
        selectedTab: $selectedTab,
        isBedtimePhoneGoal: true
    )
}
