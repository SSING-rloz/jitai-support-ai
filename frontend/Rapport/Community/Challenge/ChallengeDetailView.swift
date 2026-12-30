//
//  ChallengeDetailView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//

import SwiftUI

// MARK: - J19 챌린지 상세 + J20 신청 팝업 연결

struct ChallengeDetailView: View {

    // J18에서 전달받는 정보
    let communityId: UUID
    let title: String
    let period: String
    let participantText: String
    let onBack: () -> Void

    // J26에서 생성한 챌린지의 내용
    var customIntroduction: String? = nil
    var customMethod: String? = nil

    @State private var isJoined = false
    @State private var showJoinConfirmation = false
    @State private var showNotice = false
    @State private var noticeMessage = ""

    // J21 진행 현황 화면 표시
    @State private var showProgress = false

    // 챌린지별 시연용 소개
    private var introduction: String {
        if let customIntroduction,
           !customIntroduction.isEmpty {
            return customIntroduction
        }

        switch title {
        case "하루 10분 나를 돌보기":
            return "하루 10분 동안 나를 위한 시간을 내며 마음을 돌보는 챌린지입니다."

        case "7일 감사일기":
            return "하루의 감사했던 순간을 한 줄씩 기록하는 챌린지입니다."

        case "매일 20분 산책하기":
            return "매일 20분 가볍게 걸으며 몸과 마음을 돌보는 챌린지입니다."

        case "나를 위한 따뜻한 한마디":
            return "하루에 한 번 나 자신에게 따뜻한 말을 건네는 챌린지입니다."

        default:
            return "함께 작은 목표를 실천하며 하루의 변화를 기록하는 챌린지입니다."
        }
    }

    var body: some View {
        VStack(spacing: 0) {

            header

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {

                    challengeBanner

                    VStack(alignment: .leading, spacing: 12) {

                        Text("챌린지 소개")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)

                        Text(introduction)
                            .font(.system(size: 14))
                            .foregroundStyle(AppColors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text("진행 방식")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)
                            .padding(.top, 10)

                        processStep(
                            number: 1,
                            title: "챌린지 참여 신청",
                            description: "참여하기 버튼으로 시작해요."
                        )

                        processStep(
                            number: 2,
                            title: "하루 목표 실천",
                            description: "작은 실천을 기록해요."
                        )

                        processStep(
                            number: 3,
                            title: "인증하기",
                            description: "사진 또는 짧은 글로 인증해요."
                        )
                    }

                    // MARK: - J20 참여 버튼 연결

                    PrimaryButton(
                        title: isJoined ? "참여 중" : "참여하기"
                    ) {

                        if isJoined {

                            // J21 진행 현황으로 이동
                            showProgress = true

                        } else {

                            // J20 신청 팝업 열기
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showJoinConfirmation = true
                            }
                        }
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 32)
            }
        }
        .background(AppColors.background)

        // MARK: - 참여 여부 불러오기
        .onAppear {
            isJoined = ChallengeParticipationStore.isJoined(
                communityId: communityId,
                title: title
            )
        }

        // MARK: - J20 참여 확인 팝업
        .overlay {

            if showJoinConfirmation {

                ChallengeJoinConfirmationView(
                    onConfirm: confirmJoin,
                    onCancel: {

                        withAnimation {
                            showJoinConfirmation = false
                        }
                    }
                )
                .transition(.opacity)
            }
        }

        // MARK: - 안내 메시지
        .alert(
            "안내",
            isPresented: $showNotice
        ) {

            Button("확인", role: .cancel) {}

        } message: {

            Text(noticeMessage)
        }
        // MARK: - J21 진행 현황 연결

        .fullScreenCover(
            isPresented: $showProgress,
            onDismiss: {

                // 참여 중단 후 돌아왔을 때 상태 새로 확인
                isJoined = ChallengeParticipationStore.isJoined(
                    communityId: communityId,
                    title: title
                )
            }
        ) {

            ChallengeProgressView(
                communityId: communityId,
                title: title,
                period: period,
                participantText: participantText,
                onBack: {
                    showProgress = false
                }
            )
        }
    }

    // MARK: - J20 참여 확정

    private func confirmJoin() {

        // 중복 참여 방지
        guard !isJoined else {
            showJoinConfirmation = false
            return
        }

        // 기기에 참여 정보 저장
        ChallengeParticipationStore.join(
            communityId: communityId,
            title: title
        )

        // 버튼 상태 변경
        isJoined = true

        // 팝업 닫기
        showJoinConfirmation = false

        // 완료 안내
        showMessage(
            "챌린지 참여 신청이 완료됐어요! 다음 J25 구현 단계에서 내 챌린지 목록에도 연결할게요."
        )
    }

    // MARK: - 상단 헤더

    private var header: some View {

        VStack(alignment: .leading, spacing: 10) {

            HStack(spacing: 0) {

                Button(action: onBack) {

                    Image(systemName: "chevron.left")
                        .font(.system(
                            size: 19,
                            weight: .medium
                        ))
                        .frame(
                            width: 44,
                            height: 44,
                            alignment: .leading
                        )
                }
                .accessibilityLabel("뒤로가기")

                Spacer()

                Text("챌린지 상세")
                    .font(.system(
                        size: 22,
                        weight: .semibold
                    ))

                Spacer()

                Button {

                    showMessage(
                        "챌린지 추가 메뉴는 추후 연결할 예정이에요."
                    )

                } label: {

                    Image(systemName: "ellipsis")
                        .font(.system(size: 20))
                        .frame(
                            width: 44,
                            height: 44,
                            alignment: .trailing
                        )
                }
                .accessibilityLabel("더보기")
            }

            Text("참여 전 정보를 확인해요")
                .font(.system(size: 13))
                .foregroundStyle(
                    AppColors.textSecondary
                )
        }
        .foregroundStyle(AppColors.textPrimary)
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    // MARK: - 챌린지 정보 배너

    private var challengeBanner: some View {

        VStack(alignment: .leading, spacing: 13) {

            Text(title)
                .font(.system(
                    size: 22,
                    weight: .semibold
                ))
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(2)

            Text(period)
                .font(.system(size: 13))
                .foregroundStyle(
                    AppColors.textSecondary
                )

            Text(participantText)
                .font(.system(
                    size: 12,
                    weight: .semibold
                ))
                .foregroundStyle(AppColors.primary)
        }
        .frame(
            maxWidth: .infinity,
            minHeight: 150,
            alignment: .topLeading
        )
        .padding(.horizontal, 19)
        .padding(.top, 20)
        .padding(.bottom, 16)
        .background(AppColors.primary.opacity(0.20))
        .clipShape(
            RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - 진행 방식 카드

    private func processStep(
        number: Int,
        title: String,
        description: String
    ) -> some View {

        VStack(alignment: .leading, spacing: 8) {

            Text("\(number). \(title)")
                .font(.system(
                    size: 15,
                    weight: .semibold
                ))
                .foregroundStyle(AppColors.textPrimary)

            Text(description)
                .font(.system(size: 13))
                .foregroundStyle(
                    AppColors.textSecondary
                )
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }

    // MARK: - 안내 메시지 표시

    private func showMessage(
        _ message: String
    ) {

        noticeMessage = message
        showNotice = true
    }
}

// MARK: - 미리보기

#Preview {

    ChallengeDetailView(
        communityId: UUID(),
        title: "하루 10분 나를 돌보기",
        period: "2026.10.1 ~ 2026.10.14",
        participantText: "24명 참여 중",
        onBack: {}
    )
}
