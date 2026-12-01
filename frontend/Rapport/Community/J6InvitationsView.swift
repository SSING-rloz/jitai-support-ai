//
//  J6_InvitationsView.swift
//  Rapport
//
//  Created by yena on 11/27/26.
//

import SwiftUI

struct InvitationsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var groupStore: GroupStore

    @State private var invitations: [GroupInvitation] = [
        GroupInvitation(
            groupName: "주말 독서 모임",
            description: "함께 책을 읽고 생각을 나누는 모임이에요.",
            sender: "민지"
        ),
        GroupInvitation(
            groupName: "오늘의 작은 행복",
            description: "매일 행복했던 순간을 함께 공유해요.",
            sender: "서연"
        )
    ]

    @State private var alertMessage = ""
    @State private var showAlert = false

    var body: some View {
        VStack(spacing: 0) {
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

                    if invitations.isEmpty {
                        ContentUnavailableView(
                            "받은 초대가 없어요",
                            systemImage: "envelope.open",
                            description: Text("새로운 초대가 오면 이곳에 표시돼요.")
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
        .alert("초대 처리 완료", isPresented: $showAlert) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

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
                Button {
                    invitations.removeAll { $0.id == invitation.id }
                    alertMessage = "초대를 거절했어요."
                    showAlert = true
                } label: {
                    Text("거절")
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(AppColors.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Button {
                    if !groupStore.isJoined(invitation.groupName) {
                        groupStore.join(invitation.groupName)
                    }

                    invitations.removeAll { $0.id == invitation.id }
                    alertMessage = "\(invitation.groupName) 모임에 가입했어요!"
                    showAlert = true
                } label: {
                    Text("수락")
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(AppColors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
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
}

private struct GroupInvitation: Identifiable {
    let id = UUID()
    let groupName: String
    let description: String
    let sender: String
}

#Preview {
    NavigationStack {
        InvitationsView()
            .environmentObject(GroupStore())
    }
}
