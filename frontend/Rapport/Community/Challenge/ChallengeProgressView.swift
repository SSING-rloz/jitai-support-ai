//
//  ChallengeProgressView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI
import UIKit

// MARK: - J21 챌린지 진행 현황
// J22 실제 인증 데이터 연결

struct ChallengeProgressView: View {

    let communityId: UUID
    let title: String
    let period: String
    let participantText: String
    let onBack: () -> Void

    @State private var checkIns: [ChallengeCheckIn] = []

    @State private var showCheckIn = false
    @State private var showHistory = false
    @State private var showLeaveConfirmation = false

    // 실제 성공 인증 일수
    private var completedDays: Int {
        checkIns.filter(\.achieved).count
    }

    // 챌린지 기간으로 전체 일수 계산
    private var totalDays: Int {
        ChallengeCheckInStore.totalDays(period: period)
    }

    var body: some View {

        VStack(spacing: 0) {

            CommunityHeader(
                title: "챌린지 진행 현황",
                onBack: onBack
            )
            .padding(.vertical, 10)

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)

            ScrollView {

                VStack(alignment: .leading, spacing: 0) {

                    // MARK: - 챌린지 정보

                    HStack(
                        alignment: .top,
                        spacing: 12
                    ) {

                        Text(title)
                            .font(.system(
                                size: 24,
                                weight: .semibold
                            ))
                            .foregroundStyle(
                                AppColors.textPrimary
                            )
                            .fixedSize(
                                horizontal: false,
                                vertical: true
                            )

                        Spacer(minLength: 8)

                        Menu {

                            Button(
                                "챌린지 참여 중단",
                                role: .destructive
                            ) {
                                showLeaveConfirmation = true
                            }

                        } label: {

                            Image(systemName: "ellipsis")
                                .font(.system(
                                    size: 22,
                                    weight: .semibold
                                ))
                                .foregroundStyle(
                                    AppColors.textSecondary
                                )
                                .frame(width: 36, height: 36)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("챌린지 관리")
                    }
                    .padding(.top, 30)

                    Text(period)
                        .font(.system(size: 13))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .padding(.top, 9)

                    Text(participantText)
                        .font(.system(
                            size: 11,
                            weight: .medium
                        ))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(AppColors.surface)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 10)
                        )
                        .padding(.top, 24)

                    // MARK: - 달성 현황

                    progressCard
                        .padding(.top, 26)

                    // MARK: - J22 인증 화면 이동

                    PrimaryButton(
                        title: "오늘 인증하기"
                    ) {
                        showCheckIn = true
                    }
                    .padding(.top, 33)

                    // MARK: - 최근 인증 헤더

                    HStack {

                        Text("최근 인증")
                            .font(.system(
                                size: 18,
                                weight: .semibold
                            ))
                            .foregroundStyle(
                                AppColors.textPrimary
                            )

                        Spacer()

                        Button {

                            showHistory = true

                        } label: {

                            HStack(spacing: 4) {

                                Text("내 인증 보기")

                                Image(
                                    systemName: "chevron.right"
                                )
                                .font(.system(
                                    size: 10,
                                    weight: .semibold
                                ))
                            }
                            .font(.system(
                                size: 13,
                                weight: .medium
                            ))
                            .foregroundStyle(
                                AppColors.textSecondary
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 45)
                    .padding(.bottom, 25)

                    // MARK: - 실제 인증 내역

                    if checkIns.isEmpty {

                        Text(
                            "아직 인증한 기록이 없어요.\n오늘의 실천을 인증해 보세요!"
                        )
                        .font(.system(size: 14))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 36)
                        .background(AppColors.surface)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 13)
                        )

                    } else {

                        ForEach(checkIns.prefix(4)) { entry in

                            certificationCard(entry)
                                .padding(.bottom, 14)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .background(AppColors.background)

        // J21 재진입 시 인증 갱신
        .onAppear(perform: reloadCheckIns)

        // MARK: - J22 인증 화면 연결

        .fullScreenCover(
            isPresented: $showCheckIn,
            onDismiss: reloadCheckIns
        ) {

            ChallengeCheckInView(
                communityId: communityId,
                title: title,
                onBack: {
                    showCheckIn = false
                },
                onSaved: {
                    reloadCheckIns()
                    showCheckIn = false
                }
            )
        }

        // MARK: - 내 인증 전체 보기

        .sheet(isPresented: $showHistory) {

            NavigationStack {

                Group {

                    if checkIns.isEmpty {

                        ContentUnavailableView(
                            "인증 내역이 없어요",
                            systemImage: "checkmark.circle"
                        )

                    } else {

                        ScrollView {

                            LazyVStack(spacing: 12) {

                                ForEach(checkIns) { entry in
                                    certificationCard(entry)
                                }
                            }
                            .padding(20)
                        }
                    }
                }
                .navigationTitle("내 인증 보기")
                .navigationBarTitleDisplayMode(.inline)

                .toolbar {

                    ToolbarItem(
                        placement: .topBarTrailing
                    ) {

                        Button("닫기") {
                            showHistory = false
                        }
                    }
                }
            }
        }

        // MARK: - 참여 중단

        .confirmationDialog(
            "챌린지 참여를 중단할까요?",
            isPresented: $showLeaveConfirmation,
            titleVisibility: .visible
        ) {

            Button(
                "참여 중단",
                role: .destructive
            ) {

                ChallengeParticipationStore.leave(
                    communityId: communityId,
                    title: title
                )

                onBack()
            }

            Button("취소", role: .cancel) {}

        } message: {

            Text(
                "참여 중단 후에는 다시 참여 신청할 수 있어요."
            )
        }
    }

    // MARK: - 실제 달성 현황 카드

    private var progressCard: some View {

        VStack(
            alignment: .leading,
            spacing: 0
        ) {

            Text("나의 달성 현황")
                .font(.system(
                    size: 14,
                    weight: .semibold
                ))
                .foregroundStyle(
                    AppColors.textPrimary
                )

            Text(
                "\(completedDays) / \(totalDays)일"
            )
            .font(.system(
                size: 29,
                weight: .semibold
            ))
            .foregroundStyle(
                AppColors.textPrimary
            )
            .padding(.top, 10)

            Text("꾸준히 한 걸음씩 나아가고 있어요.")
                .font(.system(size: 12))
                .foregroundStyle(
                    AppColors.textSecondary
                )
                .padding(.top, 8)

            // MARK: - 달성률 막대

            GeometryReader { geometry in

                ZStack(alignment: .leading) {

                    Capsule()
                        .fill(AppColors.border)

                    Capsule()
                        .fill(AppColors.primary)
                        .frame(
                            width: geometry.size.width * min(
                                CGFloat(completedDays)
                                    / CGFloat(max(totalDays, 1)),
                                1
                            )
                        )
                }
            }
            .frame(height: 8)
            .padding(.top, 24)
        }
        .padding(18)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }

    // MARK: - 인증 내역 카드

    private func certificationCard(
        _ entry: ChallengeCheckIn
    ) -> some View {

        HStack(spacing: 15) {

            ZStack {

                RoundedRectangle(cornerRadius: 11)
                    .fill(
                        Color(
                            red: 1,
                            green: 242 / 255,
                            blue: 199 / 255
                        )
                    )
                    .frame(
                        width: 43,
                        height: 43
                    )

                Image(
                    systemName: entry.achieved
                        ? "checkmark"
                        : "minus"
                )
                .font(.system(
                    size: 21,
                    weight: .semibold
                ))
                .foregroundStyle(
                    AppColors.textPrimary
                )
            }

            VStack(
                alignment: .leading,
                spacing: 8
            ) {

                Text(
                    entry.achieved
                        ? "실천 성공"
                        : "미달성 기록"
                )
                .font(.system(
                    size: 15,
                    weight: .semibold
                ))
                .foregroundStyle(
                    AppColors.textPrimary
                )

                Text(
                    entry.memo.isEmpty
                        ? (
                            entry.achieved
                                ? "작은 실천을 해냈어요."
                                : "오늘의 실천을 기록했어요."
                        )
                        : entry.memo
                )
                .font(.system(size: 12))
                .foregroundStyle(
                    AppColors.textSecondary
                )
                .lineLimit(2)

                Text(
                    entry.date.formatted(
                        .dateTime
                            .year()
                            .month()
                            .day()
                            .locale(
                                Locale(identifier: "ko_KR")
                            )
                    )
                )
                .font(.system(size: 11))
                .foregroundStyle(
                    AppColors.textSecondary
                )
            }

            Spacer(minLength: 0)

            // 첨부한 사진이 있으면 표시
            if let data = ChallengeCheckInStore.photoData(
                fileName: entry.photoFileName
            ),
            let image = UIImage(data: data) {

                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(
                        width: 50,
                        height: 50
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 9)
                    )
            }
        }
        .padding(14)
        .frame(
            maxWidth: .infinity,
            minHeight: 93,
            alignment: .leading
        )
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 13)
        )
    }

    // MARK: - 저장된 인증 불러오기

    private func reloadCheckIns() {

        checkIns = ChallengeCheckInStore.records(
            communityId: communityId,
            title: title
        )
    }
}

// MARK: - Preview

#Preview {

    ChallengeProgressView(
        communityId: UUID(),
        title: "하루 10분 나를 돌보기",
        period: "2026.10.1 ~ 2026.10.14",
        participantText: "24명 참여 중",
        onBack: {}
    )
}
