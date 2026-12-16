//
//  BreathingCompletionView.swift
//  Rapport
//
//  Created by yena on 12/16/26.
//


import SwiftUI

// MARK: - C4 호흡 완료 화면

struct BreathingCompletionView: View {

    // C3에서 전달받는 화면 이동 동작
    let onReturnToChat: () -> Void
    let onEndConversation: () -> Void

    var body: some View {

        VStack(spacing: 0) {

            // MARK: - 상단 헤더
            HStack {

                Button(action: onReturnToChat) {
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
                    .foregroundStyle(
                        AppColors.textPrimary
                    )

                Spacer()

                Button(
                    "대화 종료",
                    action: onEndConversation
                )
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

            // MARK: - 완료 내용

            ScrollView {

                VStack(spacing: 0) {

                    completionCard
                        .padding(.top, 90)

                    // 대화로 돌아가기
                    PrimaryButton(
                        title: "대화로 돌아가기",
                        action: onReturnToChat
                    )
                    .padding(.top, 106)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
                .frame(maxWidth: .infinity)
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .background(AppColors.background)
    }

    // MARK: - 완료 카드

    private var completionCard: some View {

        VStack(spacing: 0) {

            // 노란색 완료 아이콘
            ZStack {

                Circle()
                    .fill(AppColors.primary)
                    .frame(width: 100, height: 100)

                Text("✓")
                    .font(.system(
                        size: 42,
                        weight: .semibold
                    ))
                    .foregroundStyle(
                        AppColors.textPrimary
                    )
            }

            // 완료 제목
            Text("완료했어요!")
                .font(.system(
                    size: 27,
                    weight: .semibold
                ))
                .foregroundStyle(
                    AppColors.textPrimary
                )
                .padding(.top, 34)

            // 완료 설명
            Text("1분 동안 나에게 집중했어요.")
                .font(.system(size: 15))
                .foregroundStyle(
                    AppColors.textSecondary
                )
                .padding(.top, 12)

            // 격려 문구
            Text(
                "잠깐의 호흡으로 쉬어가는 시간,\n오늘도 잘 해냈어요."
            )
            .font(.system(size: 14))
            .foregroundStyle(
                AppColors.textSecondary
            )
            .multilineTextAlignment(.center)
            .lineSpacing(5)
            .padding(.top, 38)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 392)
        .background(
            Color(
                red: 1,
                green: 249.0 / 255,
                blue: 236.0 / 255
            )
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }
}

// MARK: - 미리보기

#Preview {
    BreathingCompletionView(
        onReturnToChat: {},
        onEndConversation: {}
    )
}
