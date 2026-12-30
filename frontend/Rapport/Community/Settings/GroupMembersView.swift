//
//  GroupMembersView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI

// MARK: - J29 멤버 목록 탭

private enum GroupMemberTab: String, CaseIterable {
    case all = "전체 멤버"
    case staff = "운영진"
}

// MARK: - J29 모임 멤버

struct GroupMembersView: View {

    @EnvironmentObject private var boardStore: BoardGroupStore

    let communityId: UUID
    let onBack: () -> Void

    @State private var selectedTab: GroupMemberTab = .all
    @State private var memberToRemove: CommunityMember?

    @State private var isRemoving = false
    @State private var showNotice = false
    @State private var noticeMessage = ""

    // MARK: - 해당 모임의 활성 멤버

    private var activeMembers: [CommunityMember] {

        boardStore.snapshot.members
            .filter {
                $0.communityId == communityId &&
                $0.isActive
            }
            .sorted { first, second in

                // 운영진을 가장 위에 표시
                if first.role != second.role {
                    return first.role == .owner
                }

                return first.joinedAt < second.joinedAt
            }
    }

    // MARK: - 선택된 탭에 표시할 멤버

    private var visibleMembers: [CommunityMember] {

        switch selectedTab {

        case .all:
            return activeMembers

        case .staff:
            return activeMembers.filter {
                $0.role == .owner
            }
        }
    }

    // MARK: - 화면

    var body: some View {

        VStack(spacing: 0) {

            CommunityHeader(
                title: "멤버",
                onBack: onBack
            )
            .padding(.vertical, 12)

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)

            // 전체 멤버 / 운영진 탭
            tabBar
                .padding(.horizontal, 24)
                .padding(.top, 20)

            ScrollView {

                VStack(
                    alignment: .leading,
                    spacing: 0
                ) {

                    Text(
                        selectedTab == .all
                            ? "총 \(activeMembers.count)명의 멤버가 함께해요"
                            : "총 \(visibleMembers.count)명의 운영진이 있어요"
                    )
                    .font(.system(size: 13))
                    .foregroundStyle(
                        AppColors.textSecondary
                    )
                    .padding(.top, 21)
                    .padding(.bottom, 24)

                    if visibleMembers.isEmpty {

                        Text("표시할 멤버가 없어요.")
                            .font(.system(size: 14))
                            .foregroundStyle(
                                AppColors.textSecondary
                            )
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 60)

                    } else {

                        LazyVStack(spacing: 18) {

                            ForEach(visibleMembers) { member in

                                memberRow(member)
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .background(AppColors.background)

        // MARK: - 내보내기 확인창

        .confirmationDialog(
            "멤버를 내보낼까요?",
            isPresented: Binding(
                get: {
                    memberToRemove != nil
                },
                set: { isPresented in
                    if !isPresented {
                        memberToRemove = nil
                    }
                }
            ),
            titleVisibility: .visible
        ) {

            if let member = memberToRemove {

                Button(
                    "내보내기",
                    role: .destructive
                ) {

                    removeMember(member)
                }
            }

            Button("취소", role: .cancel) {}

        } message: {

            Text(
                "모임에서 내보낸 멤버는 더 이상 이 모임에 참여할 수 없어요. 다시 가입하는 것은 모임의 공개 범위에 따라 달라져요."
            )
        }

        // MARK: - 처리 오류 안내

        .alert(
            "안내",
            isPresented: $showNotice
        ) {

            Button("확인", role: .cancel) {}

        } message: {

            Text(noticeMessage)
        }
    }

    // MARK: - 전체 멤버 / 운영진 탭

    private var tabBar: some View {

        HStack(spacing: 12) {

            ForEach(GroupMemberTab.allCases, id: \.self) { tab in

                Button {

                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }

                } label: {

                    Text(tab.rawValue)
                        .font(.system(
                            size: 13,
                            weight: selectedTab == tab
                                ? .semibold
                                : .medium
                        ))
                        .foregroundStyle(
                            selectedTab == tab
                                ? AppColors.textPrimary
                                : AppColors.textSecondary
                        )
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(
                            selectedTab == tab
                                ? AppColors.primary
                                : AppColors.surface
                        )
                        .clipShape(
                            RoundedRectangle(cornerRadius: 12)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(
                    selectedTab == tab ? .isSelected : []
                )
            }
        }
    }

    // MARK: - 멤버 카드

    private func memberRow(
        _ member: CommunityMember
    ) -> some View {

        HStack(spacing: 12) {

            // 기존 프로젝트의 프로필 컴포넌트 재사용
            CommunityAvatar(
                userId: member.userId,
                size: 42
            )

            VStack(
                alignment: .leading,
                spacing: 5
            ) {

                Text(
                    boardStore.displayName(member.userId)
                )
                .font(.system(
                    size: 14,
                    weight: .semibold
                ))
                .foregroundStyle(
                    AppColors.textPrimary
                )
                .lineLimit(1)

                Text(
                    member.role == .owner
                        ? "운영진 · 모임을 관리해요"
                        : "멤버 · 함께하고 있어요"
                )
                .font(.system(size: 12))
                .foregroundStyle(
                    AppColors.textSecondary
                )
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            // 운영자는 일반 멤버를 내보낼 수 있음
            if canRemove(member) {

                Menu {

                    Button(
                        "내보내기",
                        role: .destructive
                    ) {

                        memberToRemove = member
                    }

                } label: {

                    Image(systemName: "ellipsis")
                        .font(.system(
                            size: 19,
                            weight: .medium
                        ))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .frame(
                            width: 32,
                            height: 44
                        )
                        .contentShape(Rectangle())
                }
                .disabled(isRemoving)
                .accessibilityLabel("멤버 관리")

            } else {

                // 일반 멤버와 본인에게는
                // 내보내기 메뉴를 표시하지 않음
                Color.clear
                    .frame(width: 32, height: 44)
            }
        }
        .padding(.horizontal, 12)
        .frame(
            maxWidth: .infinity,
            minHeight: 73
        )
        .background(AppColors.background)
        .clipShape(
            RoundedRectangle(cornerRadius: 13)
        )
        .overlay {

            RoundedRectangle(cornerRadius: 13)
                .stroke(
                    AppColors.border,
                    lineWidth: 1
                )
        }
    }

    // MARK: - 내보내기 가능 여부

    private func canRemove(
        _ member: CommunityMember
    ) -> Bool {

        boardStore.isOwner(communityId) &&
        member.role == .member &&
        member.userId != boardStore.currentUserId
    }

    // MARK: - 멤버 내보내기

    private func removeMember(
        _ member: CommunityMember
    ) {

        guard !isRemoving else {
            return
        }

        isRemoving = true

        Task {

            do {

                try await boardStore.removeCommunityMember(
                    communityId: communityId,
                    memberId: member.memberId
                )

            } catch {

                noticeMessage =
                    "멤버를 내보내지 못했어요.\n\(error.localizedDescription)"

                showNotice = true
            }

            isRemoving = false
        }
    }
}

// MARK: - Preview

#Preview {

    GroupMembersView(
        communityId: CommunitySample.communityId,
        onBack: {}
    )
    .environmentObject(BoardGroupStore.preview())
}
