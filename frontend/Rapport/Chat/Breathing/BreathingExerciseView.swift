//
//  BreathingExerciseView.swift
//  Rapport
//
//  Created by yena on 12/16/26.
//


import SwiftUI
import Combine

// MARK: - C3 호흡 활동 화면

struct BreathingExerciseView: View {

    @Binding var selectedTab: AppTab

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    // 1분 호흡 타이머
    private let totalSeconds = 60

    @State private var remainingSeconds = 60
    @State private var isPaused = false
    @State private var isCompleted = false
    
    // 1초마다 실행되는 타이머
    private let timer = Timer.publish(
        every: 1,
        on: .main,
        in: .common
    ).autoconnect()

    // MARK: - 계산 속성

    private var elapsedSeconds: Int {
        totalSeconds - remainingSeconds
    }

    private var progress: CGFloat {
        CGFloat(elapsedSeconds) / CGFloat(totalSeconds)
    }

    // 4초 들이마시기 + 4초 내쉬기
    private var isInhaling: Bool {
        (elapsedSeconds / 4) % 2 == 0
    }

    private var breathingSeconds: Int {
        4 - (elapsedSeconds % 4)
    }

    private var breathingText: String {
        isInhaling ? "들이마셔요" : "내쉬어요"
    }

    private var remainingTimeText: String {
        String(
            format: "%02d:%02d",
            remainingSeconds / 60,
            remainingSeconds % 60
        )
    }

    // 원의 크기를 조금씩 변화시킴
    private var breathingScale: CGFloat {
        let phaseProgress =
            CGFloat(elapsedSeconds % 4) / 4.0

        if isInhaling {
            return 0.92 + phaseProgress * 0.08
        } else {
            return 1.0 - phaseProgress * 0.08
        }
    }

    // MARK: - 화면

    var body: some View {

        VStack(spacing: 0) {

            // 1. 상단 헤더
            HStack {

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(
                            size: 17,
                            weight: .medium
                        ))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .frame(
                            width: 60,
                            height: 48,
                            alignment: .leading
                        )
                }

                Spacer()

                Text("호흡하기")
                    .font(.system(
                        size: 19,
                        weight: .semibold
                    ))

                Spacer()

                Button("대화 종료") {
                    dismiss()
                    selectedTab = .home
                }
                .font(.system(
                    size: 12,
                    weight: .medium
                ))
                .foregroundStyle(
                    AppColors.textSecondary
                )
                .frame(
                    width: 60,
                    height: 48,
                    alignment: .trailing
                )
            }
            .padding(.horizontal, 24)

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)

            // 2. 호흡 활동 내용
            ScrollView {

                VStack(alignment: .leading, spacing: 0) {

                    Text("잠깐 쉬어가요.")
                        .font(.system(
                            size: 23,
                            weight: .semibold
                        ))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .padding(.top, 36)

                    Text("천천히 호흡에 집중해 보세요.")
                        .font(.system(size: 14))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .padding(.top, 10)

                    // 3. 호흡 원
                    breathingCircle
                        .frame(maxWidth: .infinity)
                        .padding(.top, 54)

                    // 4. 남은 시간
                    VStack(spacing: 5) {

                        Text(remainingTimeText)
                            .font(.system(
                                size: 34,
                                weight: .semibold
                            ))
                            .monospacedDigit()
                            .foregroundStyle(
                                AppColors.textPrimary
                            )

                        Text("1분 중 남은 시간")
                            .font(.system(size: 12))
                            .foregroundStyle(
                                AppColors.textSecondary
                            )
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 22)

                    // 5. 진행률 바
                    progressBar
                        .padding(.top, 44)

                    // 6. 일시정지 / 계속하기
                    PrimaryButton(
                        title: isPaused
                            ? "계속하기"
                            : "일시정지"
                    ) {
                        isPaused.toggle()
                    }
                    .padding(.top, 32)

                    // 7. 그만하기
                    Button {
                        dismiss()
                    } label: {
                        Text("그만하기")
                            .font(.system(
                                size: 14,
                                weight: .semibold
                            ))
                            .foregroundStyle(
                                AppColors.textPrimary
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(AppColors.surface)
                            .clipShape(
                                RoundedRectangle(
                                    cornerRadius: 12
                                )
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 16)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
        }
        .background(AppColors.background)

        // MARK: - 매초 카운트다운

        .onReceive(timer) { _ in

            // 일시정지 또는 완료 상태라면 시간 감소 중단
            guard !isPaused,
                  !isCompleted,
                  remainingSeconds > 0
            else {
                return
            }

            remainingSeconds -= 1

            // 60초 완료 시 C4 표시
            if remainingSeconds == 0 {
                isCompleted = true
            }
        }
        
        // MARK: - C4 완료 화면 표시

        .overlay {

            if isCompleted {

                BreathingCompletionView(

                    // C2 대화 화면으로 돌아가기
                    onReturnToChat: {
                        dismiss()
                    },

                    // 대화 종료 후 홈 화면으로 이동
                    onEndConversation: {
                        dismiss()
                        selectedTab = .home
                    }
                )
                .transition(.opacity)
            }
        }

    }

    // MARK: - 호흡 원

    private var breathingCircle: some View {

        ZStack {

            // 가장 바깥 원 - 연한 크림색
            Circle()
                .fill(
                    Color(
                        red: 1,
                        green: 249.0 / 255,
                        blue: 236.0 / 255
                    )
                )
                .frame(width: 260, height: 260)

            // 중간 원 - 연노란색
            Circle()
                .fill(
                    Color(
                        red: 1,
                        green: 242.0 / 255,
                        blue: 199.0 / 255
                    )
                )
                .frame(width: 196, height: 196)
                .scaleEffect(
                    reduceMotion ? 1 : breathingScale
                )

            // 중앙 원 - 메인 노란색
            Circle()
                .fill(AppColors.primary)
                .frame(width: 124, height: 124)
                .scaleEffect(
                    reduceMotion ? 1 : breathingScale
                )

            // 호흡 안내 문구
            VStack(spacing: 6) {

                Text(breathingText)
                    .font(.system(
                        size: 16,
                        weight: .semibold
                    ))

                Text("\(breathingSeconds)초")
                    .font(.system(
                        size: 14,
                        weight: .medium
                    ))
            }
            .foregroundStyle(AppColors.textPrimary)
        }
        .frame(width: 260, height: 260)
        .animation(
            reduceMotion
                ? nil
                : .easeInOut(duration: 0.9),
            value: remainingSeconds
        )
    }

    // MARK: - 진행률 바

    private var progressBar: some View {

        GeometryReader { geometry in

            ZStack(alignment: .leading) {

                Capsule()
                    .fill(AppColors.border)

                Capsule()
                    .fill(AppColors.primary)
                    .frame(
                        width: geometry.size.width * progress
                    )
            }
        }
        .frame(height: 7)
        .animation(
            .linear(duration: 1.0),
            value: progress
        )
    }
}

// MARK: - Preview

#Preview {
    @Previewable @State var selectedTab: AppTab = .chat

    BreathingExerciseView(selectedTab: $selectedTab)
}
