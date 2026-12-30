//
//  GroupInfoView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI

// MARK: - J27 모임 정보

struct GroupInfoView: View {

    @EnvironmentObject private var boardStore: BoardGroupStore

    @State private var confirmLeave = false
    let communityId: UUID
    let onBack: () -> Void

    @State private var showRules = false
    @State private var showNotice = false
    @State private var noticeMessage = ""
    // J28 공개 범위 화면
    @State private var showVisibilitySettings = false
    // J29 모임 멤버 화면
    @State private var showGroupMembers = false

    // J30 챌린지 알림
    @State private var showChallengeNotification = false

    // 모임별 알림 설정
    @State private var reminderSettings = ChallengeReminderSettings()

    // MARK: - 기존 커뮤니티 데이터 연결

    private var community: Community? {
        boardStore.group(communityId)
    }

    private var memberCount: Int {
        boardStore.snapshot.members.filter {
            $0.communityId == communityId &&
            $0.isActive
        }.count
    }

    private var visibilityText: String {
        guard let community else {
            return "확인 불가"
        }

        return community.visibility == .public
            ? "공개"
            : "비공개"
    }

    private var rulesText: String {
        let rules = community?.rules?
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            ) ?? ""

        return rules.isEmpty
            ? "아직 등록된 모임 규칙이 없어요."
            : rules
    }

    private var hasRules: Bool {
        guard let rules = community?.rules else {
            return false
        }

        return !rules.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
    }

    // MARK: - 화면

    var body: some View {

        VStack(spacing: 0) {

            // 상단 헤더
            CommunityHeader(
                title: "모임 정보",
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

                    // MARK: - 모임 대표 이미지

                    groupBanner
                        .padding(.top, 33)

                    // MARK: - 모임 이름

                    Text(community?.name ?? "모임")
                        .font(.system(
                            size: 24,
                            weight: .semibold
                        ))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .padding(.top, 31)

                    // MARK: - 모임 소개

                    Text(
                        community?.description
                        ?? "모임 소개가 없습니다."
                    )
                    .font(.system(size: 13))
                    .foregroundStyle(
                        AppColors.textSecondary
                    )
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )
                    .padding(.top, 12)

                    // MARK: - 모임 설정

                    Text("모임 설정")
                        .font(.system(
                            size: 16,
                            weight: .semibold
                        ))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .padding(.top, 45)

                    VStack(spacing: 10) {

                        // J28 공개 범위
                        settingsRow(
                            title: "공개 범위",
                            value: visibilityText
                        ) {

                            showVisibilitySettings = true
                        }

                        // 모임 규칙
                        settingsRow(
                            title: "규칙",
                            value: hasRules
                                ? "함께 지키는 약속"
                                : "미설정"
                        ) {
                            showRules = true
                        }

                        // J29 멤버
                        settingsRow(
                            title: "멤버",
                            value: "\(memberCount)명"
                        ) {
                            showGroupMembers = true
                        }

                        // J30 챌린지 알림
                        settingsRow(
                            title: "챌린지 알림",
                            value: reminderSettings.isEnabled ? "켜짐" : "꺼짐"
                        ) {
                            showChallengeNotification = true
                        }
                    }
                    .padding(.top, 20)

                    if boardStore.isOwner(communityId), boardStore.api != nil {
                        CommunityInviteButton(communityId: communityId)
                    }

                    // MARK: - 모임 탈퇴

                    Button {

                        confirmLeave = true

                    } label: {

                        Text("모임 탈퇴하기")
                            .font(.system(
                                size: 13,
                                weight: .medium
                            ))
                            .foregroundStyle(
                                Color(
                                    red: 194 / 255,
                                    green: 76 / 255,
                                    blue: 76 / 255
                                )
                            )
                            .frame(
                                maxWidth: .infinity,
                                alignment: .leading
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(boardStore.isOwner(communityId))
                    .padding(.top, 48)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 45)
            }
        }
        .background(AppColors.background)

        // MARK: - 모임 규칙 보기

        .sheet(isPresented: $showRules) {

            NavigationStack {

                ScrollView {

                    Text(rulesText)
                        .font(.system(size: 15))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                        .padding(24)
                }
                .navigationTitle("모임 규칙")
                .navigationBarTitleDisplayMode(.inline)

                .toolbar {

                    ToolbarItem(
                        placement: .topBarTrailing
                    ) {

                        Button("닫기") {
                            showRules = false
                        }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }

        // MARK: - 준비 중 기능 안내

        .alert(
            "안내",
            isPresented: $showNotice
        ) {

            Button("확인", role: .cancel) {}

        } message: {

            Text(noticeMessage)
        }

        // MARK: - J28 공개 범위 화면 연결

        .fullScreenCover(
            isPresented: $showVisibilitySettings
        ) {

            GroupVisibilityView(
                communityId: communityId,
                onBack: {
                    showVisibilitySettings = false
                }
            )
            .environmentObject(boardStore)
        }

        // MARK: - J29 모임 멤버 화면 연결

        .fullScreenCover(
            isPresented: $showGroupMembers
        ) {

            GroupMembersView(
                communityId: communityId,
                onBack: {
                    showGroupMembers = false
                }
            )
            .environmentObject(boardStore)
        }

        // MARK: - J30 챌린지 알림 연결

        .fullScreenCover(
            isPresented: $showChallengeNotification,
            onDismiss: { Task { await refreshReminder() } }
        ) {

            ChallengeNotificationView(
                communityId: communityId,
                onBack: {
                    showChallengeNotification = false
                }
            )
            .environmentObject(boardStore)
        }

        .task { await refreshReminder() }
        .confirmationDialog("모임에서 탈퇴할까요?", isPresented: $confirmLeave, titleVisibility: .visible) {
            Button("탈퇴하기", role: .destructive) {
                Task {
                    do {
                        try await boardStore.leaveCommunity(communityId)
                        ChallengeReminderSettingsStore.cancel(communityId: communityId, userId: boardStore.currentUserId)
                        onBack()
                    } catch { showMessage(error.localizedDescription) }
                }
            }
            Button("취소", role: .cancel) {}
        }
    }

    private func refreshReminder() async {
        do {
            reminderSettings = try await ChallengeReminderSettingsStore.fetch(
                api: boardStore.api, communityId: communityId, userId: boardStore.currentUserId
            )
        } catch is CancellationError {
            return
        } catch { showMessage(error.localizedDescription) }
    }

    // MARK: - 모임 배너

    private var groupBanner: some View {

        ZStack(alignment: .topLeading) {

            RoundedRectangle(cornerRadius: 17)
                .fill(
                    Color(
                        red: 1,
                        green: 242 / 255,
                        blue: 199 / 255
                    )
                )

            if let reference = community?.image {

                // 기존 커뮤니티 이미지 컴포넌트 활용
                CommunityImage(reference: reference)
                    .frame(maxWidth: .infinity)
                    .frame(height: 178)
                    .clipped()

            } else {

                // 대표 이미지가 없는 경우
                Image(systemName: "photo")
                    .font(.system(
                        size: 76,
                        weight: .ultraLight
                    ))
                    .foregroundStyle(AppColors.primary)
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity
                    )
            }

            Text("RAPPORT · COMMUNITY")
                .font(.system(
                    size: 12,
                    weight: .semibold
                ))
                .foregroundStyle(
                    AppColors.textSecondary
                )
                .padding(17)
        }
        .frame(height: 178)
        .clipShape(
            RoundedRectangle(cornerRadius: 17)
        )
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

                Spacer(minLength: 5)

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
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 안내 메시지

    private func showMessage(
        _ message: String
    ) {

        noticeMessage = message
        showNotice = true
    }
}

// MARK: - Preview

#Preview {

    GroupInfoView(
        communityId: CommunitySample.communityId,
        onBack: {}
    )
    .environmentObject(BoardGroupStore.preview())
}
