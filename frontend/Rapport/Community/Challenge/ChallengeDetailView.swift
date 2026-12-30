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
    var api: CommunityAPIClient? = nil
    var challengeId: UUID? = nil

    @State private var remote: CommunityChallengeResponse?
    @State private var isUpdating = false

    @State private var isJoined = false
    @State private var showJoinConfirmation = false
    @State private var showNotice = false
    @State private var noticeMessage = ""

    // J21 진행 현황 화면 표시
    @State private var showProgress = false

    // 챌린지별 시연용 소개
    private var introduction: String {
        if let remote { return remote.description }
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

                    if let data = CommunityMedia.data(remote?.imageUrl), let image = UIImage(data: data) {
                        Image(uiImage: image).resizable().scaledToFill().frame(height: 150)
                            .frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 20))
                    }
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

                        if let method = remote?.verificationType ?? customMethod, !method.isEmpty {
                            Text(method).font(.system(size: 14))
                        } else {
                            processStep(number: 1, title: "인증하기", description: "사진 또는 짧은 글로 인증해요.")
                        }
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
                    .disabled(isUpdating || (api != nil && remote == nil)
                        || (!isJoined && remote.map { $0.endDate < CommunityDay.text(.now) } == true))
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 32)
            }
        }
        .background(AppColors.background)

        // MARK: - 참여 여부 불러오기
        .task { await load() }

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
            onDismiss: { Task { await load() } }
        ) {

            ChallengeProgressView(
                communityId: communityId,
                title: title,
                period: period,
                participantText: participantText,
                onBack: {
                    showProgress = false
                },
                api: api, challengeId: challengeId
            )
        }
    }

    // MARK: - J20 참여 확정

    private func load() async {
        if let api, let challengeId {
            do {
                let value = try await api.challenge(challengeId)
                remote = value
                isJoined = value.isActive
            } catch is CancellationError {
                return
            } catch {
                showMessage(error.localizedDescription)
            }
        } else {
            isJoined = ChallengeParticipationStore.isJoined(communityId: communityId, title: title)
        }
    }

    private func confirmJoin() {
        guard !isJoined, !isUpdating else { return }
        isUpdating = true
        showJoinConfirmation = false
        Task {
            defer { isUpdating = false }
            do {
                if let api, let challengeId {
                    try await api.joinChallenge(challengeId)
                    await load()
                } else {
                    ChallengeParticipationStore.join(communityId: communityId, title: title)
                    isJoined = true
                }
                showMessage("챌린지 참여 신청이 완료됐어요!")
            } catch {
                showMessage(error.localizedDescription)
            }
        }
    }

    private func changeBookmark() {
        guard let api, let remote, !isUpdating else { return }
        isUpdating = true
        Task {
            defer { isUpdating = false }
            do {
                try await api.bookmarkChallenge(remote.id, selected: !remote.bookmarked)
                await load()
            } catch { showMessage(error.localizedDescription) }
        }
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

                Menu {
                    Button(remote?.bookmarked == true ? "저장 취소" : "저장하기") { changeBookmark() }
                        .disabled(remote == nil || isUpdating)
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

            Text(remote.map { "\($0.participantCount)명 참여" } ?? participantText)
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
