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

    var focusedInvitationId: UUID? = nil
    @State private var invitations: [CommunityInvitationResponse] = []
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var showAlert = false
    @State private var isLoading = false
    @State private var acceptingInvitationId: UUID?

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

                    if isLoading {
                        ProgressView("초대 목록 확인 중...")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)

                    } else if invitations.isEmpty {
                        ContentUnavailableView(
                            "받은 초대가 없어요",
                            systemImage: "envelope.open",
                            description: Text(
                                "새로운 초대가 오면 이곳에 표시돼요."
                            )
                        )

                    } else {
                        ForEach(invitations) { invitation in
                            invitationCard(invitation)
                        }
                    }
                }
                .padding(20)
            }
        }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
        .task { await load() }
        .refreshable { await load() }
        .alert(alertTitle, isPresented: $showAlert) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    // MARK: - 초대 카드

    private func invitationCard(
        _ invitation: CommunityInvitationResponse
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            Text(invitation.communityName)
                .font(.system(size: 16, weight: .semibold))

            Text(invitation.communityDescription)
                .font(.system(size: 13))
                .foregroundStyle(AppColors.textSecondary)

            Text("초대한 사람 · \(invitation.inviterNickname)")
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)

            HStack(spacing: 10) {

                // 초대 거절
                Button {
                    decide(invitation, status: .rejected)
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
                    decide(invitation, status: .accepted)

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

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let items = try await boardStore.api?.invitations() ?? []
            if let focusedInvitationId, let item = items.first(where: { $0.id == focusedInvitationId }) {
                invitations = [item] + items.filter { $0.id != focusedInvitationId }
            } else {
                invitations = items
            }
        } catch is CancellationError {
            return
        } catch {
            alertTitle = "초대 목록"
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }

    private func decide(_ invitation: CommunityInvitationResponse, status: CommunityInvitationResponse.Status) {
        guard acceptingInvitationId == nil, let api = boardStore.api else { return }
        acceptingInvitationId = invitation.id
        Task {
            defer { acceptingInvitationId = nil }
            do {
                try await api.respond(to: invitation.id, status: status)
                invitations.removeAll { $0.id == invitation.id }
                if status == .accepted { await boardStore.refreshMyCommunities() }
                alertTitle = "초대 처리 완료"
                alertMessage = status == .accepted ? "\(invitation.communityName) 모임에 가입했어요!" : "초대를 거절했어요."
            } catch {
                alertTitle = "초대 처리 실패"
                alertMessage = error.localizedDescription
            }
            showAlert = true
        }
    }
}

#Preview {
    NavigationStack {
        InvitationsView()
            .environmentObject(BoardGroupStore.preview())
    }
}
