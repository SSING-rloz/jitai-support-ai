//
//  ChallengeJoinConfirmationView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI

// MARK: - J20 챌린지 참여 확인 팝업

struct ChallengeJoinConfirmationView: View {

    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        ZStack {
            // 기존 J19 화면 어둡게 표시
            Color.black.opacity(0.20)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Capsule()
                    .fill(AppColors.primary)
                    .frame(width: 60, height: 5)
                    .padding(.top, 19)

                Text("챌린지에 신청하시겠습니까?")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 38)

                Text("참여하면 내 챌린지 목록에 추가돼요.")
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 17)

                HStack(spacing: 12) {
                    Button(action: onConfirm) {
                        Text("예, 참여할게요")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(AppColors.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button(action: onCancel) {
                        Text("아니오")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(AppColors.textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(AppColors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 19)
                .padding(.top, 49)
                .padding(.bottom, 39)
            }
            .frame(maxWidth: 334)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 19))
            .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 시연용 로컬 챌린지 참여 기록
// 추후 백엔드 참여 API 연결 시 교체 가능

enum ChallengeParticipationStore {

    private static let storageKey = "rapport.challenge.joined.v1"
    private static let historyKey = "rapport.challenge.history.v1"

    static func isJoined(
        communityId: UUID,
        title: String
    ) -> Bool {

        storedIDs().contains(
            identifier(
                communityId: communityId,
                title: title
            )
        )
    }

    // 챌린지 참여 신청
    static func join(
        communityId: UUID,
        title: String
    ) {
        let target = identifier(
            communityId: communityId,
            title: title
        )

        // 현재 참여 중인 챌린지
        var ids = storedIDs()
        ids.insert(target)

        UserDefaults.standard.set(
            ids.sorted(),
            forKey: storageKey
        )

        // 과거 참여 이력도 따로 보관
        var history = Set(
            UserDefaults.standard.stringArray(
                forKey: historyKey
            ) ?? []
        )

        history.insert(target)

        UserDefaults.standard.set(
            history.sorted(),
            forKey: historyKey
        )
    }

    // MARK: - 챌린지 참여 중단

    static func leave(
        communityId: UUID,
        title: String
    ) {

        var ids = storedIDs()

        ids.remove(
            identifier(
                communityId: communityId,
                title: title
            )
        )

        UserDefaults.standard.set(
            ids.sorted(),
            forKey: storageKey
        )
    }

    // 과거에 한 번이라도 참여했는지 확인
    static func hasParticipated(
        communityId: UUID,
        title: String
    ) -> Bool {

        let target = identifier(
            communityId: communityId,
            title: title
        )

        // 이전 버전에서 신청한 기록도 인식
        if storedIDs().contains(target) {
            return true
        }

        let history = UserDefaults.standard.stringArray(
            forKey: historyKey
        ) ?? []

        return history.contains(target)
    }

    private static func storedIDs() -> Set<String> {

        Set(
            UserDefaults.standard.stringArray(
                forKey: storageKey
            ) ?? []
        )
    }

    private static func identifier(
        communityId: UUID,
        title: String
    ) -> String {

        "\(communityId.uuidString)|\(title)"
    }
}
