//
//  J2_NotificationsView.swift
//  Rapport
//
//  Created by yena on 11/27/26.
//


import SwiftUI

struct NotificationsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedFilter = "전체"

    private let filters = ["전체", "모임", "챌린지"]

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
                    notificationCard(
                        title: "새로운 초대가 도착했어요",
                        detail: "마음 산책 모임 · 2시간 전",
                        category: "모임"
                    )

                    notificationCard(
                        title: "게시글이 등록되었어요",
                        detail: "아침을 여는 사람들 · 어제",
                        category: "모임"
                    )

                    notificationCard(
                        title: "오늘 챌린지 인증을 잊지 마세요",
                        detail: "7일 감사일기 · 오늘",
                        category: "챌린지"
                    )
                }
                .padding(20)
            }

            Spacer(minLength: 0)
        }
        .background(AppColors.background)
    }

    private func notificationCard(
        title: String,
        detail: String,
        category: String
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
    NotificationsView()
}
