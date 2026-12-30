//
//  J2_NotificationsView.swift
//  Rapport
//
//  Created by yena on 11/27/26.
//


import SwiftUI

struct NotificationsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var boardStore: BoardGroupStore
    @State private var notifications: [CommunityNotificationResponse] = []
    @State private var error: String?
    @State private var selectedFilter = "전체"

    private let filters = ["전체", "모임", "챌린지"]

    private var visibleNotifications: [CommunityNotificationResponse] {
        notifications.filter {
            selectedFilter == "전체" || ($0.category == .challenge ? selectedFilter == "챌린지" : selectedFilter == "모임")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundStyle(AppColors.textPrimary)
                }

                Spacer()

                Text("알림함")
                    .font(.system(size: 18, weight: .bold))

                Spacer()

                // 제목을 중앙에 배치하기 위한 공간
                Color.clear.frame(width: 16, height: 16)
            }
            .padding(.horizontal, 20)
            .frame(height: 48)

            Text("모임 활동 소식을 모아서 확인해요")
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

            HStack(spacing: 8) {
                ForEach(filters, id: \.self) { filter in
                    Button {
                        selectedFilter = filter
                    } label: {
                        Text(filter)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(AppColors.textPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                selectedFilter == filter
                                    ? AppColors.primary
                                    : AppColors.surface
                            )
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)

            ScrollView {
                VStack(spacing: 12) {
                    if let error { Text(error).foregroundStyle(AppColors.textSecondary) }
                    if visibleNotifications.isEmpty && error == nil {
                        ContentUnavailableView("알림이 없어요", systemImage: "bell")
                    }
                    ForEach(visibleNotifications) { notification in
                        if notification.category == .invitation {
                            NavigationLink { InvitationsView() } label: { card(notification) }
                                .buttonStyle(.plain)
                        } else {
                            card(notification)
                        }
                    }
                }
                .padding(20)
            }

            Spacer(minLength: 0)
        }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        do {
            notifications = try await boardStore.api?.notifications() ?? []
            error = nil
        } catch is CancellationError {
            return
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func card(_ notification: CommunityNotificationResponse) -> some View {
        notificationCard(
            title: notification.title, detail: "\(notification.body) · \(notification.createdAt.communityDateText)"
        )
    }

    private func notificationCard(
        title: String,
        detail: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)

            Text(detail)
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppColors.border, lineWidth: 1)
        }
    }
}

#Preview {
    NotificationsView().environmentObject(BoardGroupStore.preview())
}
