//
//  J8_GroupCreatedView.swift
//  Rapport
//
//  Created by yena on 11/27/26.
//

import SwiftUI

struct GroupCreatedView: View {

    @State private var showBoard = false

    let communityId: UUID
    let groupName: String

    @Binding var path: [CommunityRoute]

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(AppColors.primary)

            Text("모임 개설 완료!")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)

            Text("새로운 모임이 만들어졌어요.")
                .font(.system(size: 14))
                .foregroundStyle(AppColors.textSecondary)

            Text(groupName)
                .font(.system(size: 18, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(20)
                .background(AppColors.surface)
                .clipShape(
                    RoundedRectangle(cornerRadius: 14)
                )

            Spacer()

            PrimaryButton(title: "내 모임으로 돌아가기") {
                path.removeAll()
            }
            CommunityInviteButton(communityId: communityId)
            Button("게시판으로 이동") { showBoard = true }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showBoard) { BoardEntryView(communityId: communityId) }
    }
}

struct CommunityInviteButton: View {
    @EnvironmentObject private var boardStore: BoardGroupStore
    let communityId: UUID

    @State private var invitationLink: URL?
    @State private var isSending = false
    @State private var error: String?

    var body: some View {
        Group {
            if let invitationLink {
                ShareLink(item: invitationLink) { shareLabel("초대 링크 공유하기") }
            } else {
                Button(action: prepareInvitation) {
                    shareLabel(isSending ? "초대 보내는 중…" : "친구 초대하기")
                }
                .disabled(isSending)
            }
        }
        .buttonStyle(.plain)
        .alert("모임 초대", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) { Button("확인", role: .cancel) {} } message: { Text(error ?? "") }
    }

    private func shareLabel(_ title: String) -> some View {
        Label(title, systemImage: "square.and.arrow.up")
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(AppColors.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(AppColors.primary)
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func prepareInvitation() {
        guard let api = boardStore.api, let user = boardStore.demoUser else { return }
        isSending = true
        Task {
            defer { isSending = false }
            do {
                let invitation = try await api.invite(communityId: communityId, userId: user.other.id)
                invitationLink = URL(string: "rapport-community://invitation/\(invitation.id)")
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}

#Preview {
    GroupCreatedView(
        communityId: CommunitySample.communityId,
        groupName: "오늘도 함께 걷기",
        path: .constant([])
    ).environmentObject(BoardGroupStore.preview())
}
