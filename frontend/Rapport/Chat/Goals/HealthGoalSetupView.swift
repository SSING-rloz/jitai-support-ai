//
//  HealthGoalSetupView.swift
//  Rapport
//
//  Created by yena on 12/16/26.
//


import SwiftUI

// MARK: - C6 건강 목표 설정

struct HealthGoalSetupView: View {

    @Binding var selectedTab: AppTab
    @Environment(\.dismiss) private var dismiss
    
    // HealthKit 연결 상태 (현재는 시연용)
    var isHealthKitConnected: Bool = true

    @State private var startDate =
        Calendar.current.date(
            byAdding: .day,
            value: 1,
            to: Date()
        ) ?? Date()

    @State private var showDemoAlert = false

    var body: some View {

        VStack(spacing: 0) {

            // 상단 헤더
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

            ScrollView {

                VStack(alignment: .leading, spacing: 0) {

                    // 1. 목표 설명
                    Text("목표 설정하기")
                        .font(.system(
                            size: 24,
                            weight: .semibold
                        ))
                        .padding(.top, 36)

                    Text(
                        "이번 주는 7시간 이상 수면해볼까요?\n다음 날 훨씬 개운할 거예요."
                    )
                    .font(.system(size: 16))
                    .foregroundStyle(
                        AppColors.textPrimary
                    )
                    .padding(.top, 22)

                    // 2. 목표 카드
                    goalCard
                        .padding(.top, 42)

                    // 3. 추가 설명
                    Text(
                        "수면과 다음 날 에너지를 함께 살펴봐요.\n나에게 맞는 수면 리듬을 찾아가 봐요."
                    )
                    .font(.system(size: 13))
                    .foregroundStyle(
                        AppColors.textSecondary
                    )
                    .padding(.top, 20)

                    // 4. 시작 날짜 선택
                    Text("언제 시작할까요?")
                        .font(.system(
                            size: 14,
                            weight: .semibold
                        ))
                        .padding(.top, 38)

                    HStack {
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
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 53)
                    .background(AppColors.surface)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )
                    .padding(.top, 16)

                   
                    // MARK: - 5. HealthKit 연결 상태 안내

                    HStack(alignment: .top, spacing: 10) {

                        Image(
                            systemName: isHealthKitConnected
                                ? "checkmark.circle.fill"
                                : "info.circle.fill"
                        )
                        .font(.system(size: 15))
                        .foregroundStyle(AppColors.textPrimary)

                        VStack(alignment: .leading, spacing: 6) {

                            if isHealthKitConnected {

                                // C6: HealthKit 연결 상태
                                Text("건강 기록은 자동으로 가져와요.")
                                    .font(.system(
                                        size: 13,
                                        weight: .medium
                                    ))

                                Text("따로 기록할 필요 없어요.")
                                    .font(.system(size: 13))

                            } else {

                                // C7: HealthKit 미연결 상태
                                Text("HealthKit을 연동하면 건강 기록을")
                                    .font(.system(
                                        size: 13,
                                        weight: .medium
                                    ))

                                Text("자동으로 가져올 수 있어요.")
                                    .font(.system(size: 13))
                            }
                        }
                        .foregroundStyle(AppColors.textPrimary)

                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .frame(minHeight: 67)
                    .background(
                        isHealthKitConnected
                            ? Color(
                                red: 1,
                                green: 249.0 / 255,
                                blue: 236.0 / 255
                            )
                            : Color(
                                red: 1,
                                green: 242.0 / 255,
                                blue: 199.0 / 255
                            )
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 14)
                    )
                    .padding(.top, 16)

                    .background(
                        Color(
                            red: 1,
                            green: 249.0 / 255,
                            blue: 236.0 / 255
                        )
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 14)
                    )
                    .padding(.top, 16)

                    // 6. 챌린지 시작
                    PrimaryButton(
                        title: "이 목표로 챌린지 시작하기"
                    ) {
                        showDemoAlert = true
                    }
                    .padding(.top, 20)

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
        .alert(
            "시연용 목표 설정",
            isPresented: $showDemoAlert
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(
                "화면 테스트가 완료되었어요. 실제 목표 저장과 HealthKit 연동은 추후 구현할 예정이에요."
            )
        }
    }

    // MARK: - 건강 목표 카드

    private var goalCard: some View {

        VStack(alignment: .leading, spacing: 18) {

            Text("건강 챌린지")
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

            Text("수면 시간을 조금 더 확보해 보기")
                .font(.system(
                    size: 18,
                    weight: .semibold
                ))

            HStack(spacing: 10) {
                goalChip("7시간 수면")
                goalChip("7일 챌린지")
            }

            Text(
                "특정 목표가 더 좋다는 분석 결과는 아니에요.\n내 일정과 몸 상태에 맞춰서 시도해봐요."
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

    private func goalChip(_ text: String) -> some View {
        Text(text)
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


// MARK: - C6 미리보기 (HealthKit 연결)

#Preview("C6 - HealthKit 연결") {

    @Previewable @State
    var selectedTab: AppTab = .chat

    HealthGoalSetupView(
        selectedTab: $selectedTab,
        isHealthKitConnected: true
    )
}

// MARK: - C7 미리보기 (HealthKit 미연결)

#Preview("C7 - HealthKit 미연결") {

    @Previewable @State
    var selectedTab: AppTab = .chat

    HealthGoalSetupView(
        selectedTab: $selectedTab,
        isHealthKitConnected: false
    )
}
