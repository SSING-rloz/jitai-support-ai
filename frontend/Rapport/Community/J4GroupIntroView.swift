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
    
    let communityId: UUID

    // 가입 완료 알림창 표시 여부
    @State private var showJoinAlert = false
    @State private var joinSucceeded = false
    @State private var alertMessage = ""
    @State private var isJoining = false

    // 저장소에서 현재 선택한 모임 찾기

    private var currentCommunity: Community? {
        boardStore.snapshot.communities.first {
            $0.communityId == communityId
        }
    }


    // 실제 활성 멤버 수
    private var memberCount: Int {
        guard let community = currentCommunity else {
            return 0
        }

        return boardStore.snapshot.members.filter {
            $0.communityId == community.communityId
            && $0.isActive
        }.count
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
                        
                        Text(currentCommunity?.name ?? "모임")                            .font(.system(size: 20, weight: .bold))

                        if let community = currentCommunity {

                            Text("멤버 \(memberCount)명")
                                .font(.system(size: 12))

                            Text(
                                community.visibility == .public
                                ? "공개 모임"
                                : "비공개 모임"
                            )
                            .font(.system(size: 12))

                            if !community.category.isEmpty {
                                Text("관심사 · \(community.category)")
                                    .font(.system(size: 12))
                            }

                            if let memberLimit = community.memberLimit {
                                Text("정원 · \(memberLimit)명")
                                    .font(.system(size: 12))
                            }

                        } else {
                            Text("모임 정보를 불러올 수 없어요.")
                                .font(.system(size: 12))
                        }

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

                    Text(currentCommunity?.description ?? "모임 소개가 없어요.")                        .font(.system(size: 14))
                        .foregroundStyle(AppColors.textSecondary)


                    // 모임 규칙
                    Text("모임 규칙")
                        .font(.system(size: 17, weight: .bold))

                    if let rules = currentCommunity?.rules,
                       !rules.trimmingCharacters(
                           in: .whitespacesAndNewlines
                       ).isEmpty {

                        ruleCard(
                            title: "모임 운영 규칙",
                            description: rules
                        )

                    } else {
                        Text("아직 등록된 모임 규칙이 없어요.")
                            .font(.system(size: 14))
                            .foregroundStyle(AppColors.textSecondary)
                    }


                    
                    if let community = currentCommunity,
                       boardStore.isJoined(community.communityId) {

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
                                    guard let community = currentCommunity else {
                                        throw CommunityError.notFound
                                    }

                                    // UUID로 실제 모임 가입
                                    try await boardStore.joinCommunity(
                                        communityId: community.communityId
                                    )

                                    joinSucceeded = true
                                    alertMessage = "\(community.name) 모임에 가입했어요!"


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
                            || currentCommunity == nil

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
            communityId: CommunitySample.communityId
        )
        .environmentObject(BoardGroupStore.preview())
    }
}
