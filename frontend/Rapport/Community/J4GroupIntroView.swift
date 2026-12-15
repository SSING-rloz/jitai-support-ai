//
//  J4_GroupIntroView.swift
//  Rapport
//
//  Created by yena on 11/27/26.
//



import SwiftUI

struct GroupIntroView: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var boardStore: BoardGroupStore
    
    let groupName: String
    let groupDescription: String
    let groupCategory: String

    // 가입 완료 알림창 표시 여부
    @State private var showJoinAlert = false
    @State private var joinSucceeded = false
    @State private var alertMessage = ""
    @State private var isJoining = false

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

                Text("모임 소개")
                    .font(.system(size: 18, weight: .bold))

                Spacer()

                Color.clear
                    .frame(width: 44, height: 44)
            }
            .foregroundStyle(AppColors.textPrimary)
            .padding(.horizontal, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {

                    Text("가입 전에 모임 정보를 확인해 보세요")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textSecondary)

                    // 모임 정보
                    VStack(alignment: .leading, spacing: 8) {
                        Text(groupName)
                            .font(.system(size: 20, weight: .bold))

                        Text("운영 중 · 멤버 12명")
                            .font(.system(size: 12))
                    }
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .padding(16)
                    .background(AppColors.primary)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 14)
                    )

                    // 소개
                    Text("소개")
                        .font(.system(size: 17, weight: .bold))

                    Text(
                        "서로의 작은 변화를 응원하며 건강한 습관을 만들어가는 모임이에요. 함께 일상의 긍정적인 순간을 나눠요."
                    )
                    .font(.system(size: 14))
                    .foregroundStyle(AppColors.textSecondary)

                    // 모임 규칙
                    Text("모임 규칙")
                        .font(.system(size: 17, weight: .bold))

                    ruleCard(
                        title: "서로 존중하기",
                        description: "서로의 생각과 감정을 존중하며 대화해요."
                    )

                    ruleCard(
                        title: "인증은 자유롭게",
                        description: "자신의 속도에 맞춰 활동에 참여해요."
                    )

                    
                    // 실제 저장된 데이터 기준 가입 여부
                    if let community = boardStore.snapshot.communities.first(
                        where: { $0.name == groupName }
                    ), boardStore.isJoined(community.communityId) {

                        Text("이미 가입한 모임이에요")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(AppColors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 14))

                    } else {

                        PrimaryButton(title: "모임 가입하기") {
                            Task { @MainActor in
                                isJoining = true
                                defer { isJoining = false }

                                do {
                                    _ = try await boardStore.joinDiscoveredCommunity(
                                        name: groupName,
                                        description: groupDescription,
                                        category: groupCategory
                                    )

                                    joinSucceeded = true
                                    alertMessage = "\(groupName) 모임에 가입했어요!"

                                } catch {
                                    joinSucceeded = false
                                    alertMessage = error.localizedDescription
                                }

                                showJoinAlert = true
                            }
                        }
                        .disabled(
                            !boardStore.isReady
                            || boardStore.isSaving
                            || isJoining
                        )
                    }

                }
                .padding(20)
            }
        }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
        .alert("모임 가입", isPresented: $showJoinAlert) {
            Button("확인") {
                if joinSucceeded {
                    dismiss()
                }
            }
        } message: {
            Text(alertMessage)
        }

    }

    // 모임 규칙 카드
    private func ruleCard(
        title: String,
        description: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))

            Text(description)
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)
        }
        .padding(16)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(AppColors.background)
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppColors.border, lineWidth: 1)
        }
    }
}


#Preview {
    NavigationStack {
        GroupIntroView(
            groupName: "오늘도 한 걸음",
            groupDescription: "작은 목표를 함께 실천하는 모임",
            groupCategory: "생활 습관"
        )
        .environmentObject(BoardGroupStore.preview())
    }
}
