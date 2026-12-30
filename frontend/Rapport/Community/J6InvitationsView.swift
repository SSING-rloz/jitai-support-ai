//
//  J6_InvitationsView.swift
//  Rapport
//
//  Created by yena on 11/27/26.
//


import SwiftUI

struct InvitationsView: View {
    @Environment(\.dismiss) private var dismiss

    // 공통 커뮤니티 데이터 저장소
    @EnvironmentObject private var boardStore: BoardGroupStore

    // 예시 초대 데이터
    @State private var invitations: [GroupInvitation] = [
            GroupInvitation(
                groupName: "퇴근길 산책 친구들",
                description: "하루 20분 함께 걸으며 건강한 습관을 만들어요.",
                sender: "서연",
                category: "운동"
            ),
            GroupInvitation(
                groupName: "주말 힐링 북클럽",
                description: "좋은 책을 읽고 서로의 생각을 나눠요.",
                sender: "민지",
                category: "독서"
            ),
            GroupInvitation(
                groupName: "작은 습관 만들기",
                description: "작은 목표부터 함께 실천하고 서로 응원해요.",
                sender: "수빈",
                category: "자기계발"
            )
    ]

    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var showAlert = false
    @State private var acceptingInvitationId: UUID?

    // 이미 가입한 모임의 초대는 다시 표시하지 않음
    private var pendingInvitations: [GroupInvitation] {
        invitations.filter { invitation in
            guard let community = boardStore.snapshot.communities.first(
                where: { $0.name == invitation.groupName }
            ) else {
                return true
            }

            return !boardStore.isJoined(community.communityId)
        }
    }

    var body: some View {
        VStack(spacing: 0) {

            // 상단 헤더
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 44, height: 44)
                }

                Spacer()

                Text("받은 초대")
                    .font(.system(size: 18, weight: .bold))

                Spacer()

                Color.clear.frame(width: 44, height: 44)
            }
            .foregroundStyle(AppColors.textPrimary)
            .padding(.horizontal, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    Text("나에게 도착한 모임 초대를 확인해요.")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textSecondary)

                    if !boardStore.isReady {
                        ProgressView("초대 목록 확인 중...")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)

                    } else if pendingInvitations.isEmpty {
                        ContentUnavailableView(
                            "받은 초대가 없어요",
                            systemImage: "envelope.open",
                            description: Text(
                                "새로운 초대가 오면 이곳에 표시돼요."
                            )
                        )

                    } else {
                        ForEach(pendingInvitations) { invitation in
                            invitationCard(invitation)
                        }
                    }
                }
                .padding(20)
            }
        }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
        .alert(alertTitle, isPresented: $showAlert) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    // MARK: - 초대 카드

    private func invitationCard(
        _ invitation: GroupInvitation
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            Text(invitation.groupName)
                .font(.system(size: 16, weight: .semibold))

            Text(invitation.description)
                .font(.system(size: 13))
                .foregroundStyle(AppColors.textSecondary)

            Text("초대한 사람 · \(invitation.sender)")
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)

            HStack(spacing: 10) {

                // 초대 거절
                Button {
                    invitations.removeAll {
                        $0.id == invitation.id
                    }

                    alertTitle = "초대 처리 완료"
                    alertMessage = "초대를 거절했어요."
                    showAlert = true

                } label: {
                    Text("거절")
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(AppColors.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(acceptingInvitationId != nil)

                // 초대 수락
                Button {
                    acceptInvitation(invitation)

                } label: {
                    if acceptingInvitationId == invitation.id {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                    } else {
                        Text("수락")
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                    }
                }
                .background(AppColors.primary)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .disabled(
                    acceptingInvitationId != nil
                    || !boardStore.isReady
                    || boardStore.isSaving
                )
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(AppColors.textPrimary)
            .buttonStyle(.plain)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppColors.border, lineWidth: 1)
        }
    }

    // MARK: - 초대 수락 및 영구 저장

    private func acceptInvitation(
        _ invitation: GroupInvitation
    ) {
        guard acceptingInvitationId == nil else { return }

        acceptingInvitationId = invitation.id

        Task { @MainActor in
            defer {
                acceptingInvitationId = nil
            }

            do {
                // J4와 동일한 영구 저장 함수 사용
                _ = try await boardStore.joinDiscoveredCommunity(
                    name: invitation.groupName,
                    description: invitation.description,
                    category: invitation.category
                )

                // 저장 성공 후 초대 목록에서 제거
                invitations.removeAll {
                    $0.id == invitation.id
                }

                alertTitle = "초대 수락 완료!"
                alertMessage =
                    "\(invitation.groupName) 모임에 가입했어요!"

            } catch {
                // 저장 실패 시 초대는 그대로 유지
                alertTitle = "초대 수락 실패"
                alertMessage = error.localizedDescription
            }

            showAlert = true
        }
    }
}

// MARK: - 예시 초대 모델

private struct GroupInvitation: Identifiable {
    let id = UUID()
    let groupName: String
    let description: String
    let sender: String
    let category: String
}

#Preview {
    NavigationStack {
        InvitationsView()
            .environmentObject(BoardGroupStore.preview())
    }
}
