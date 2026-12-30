//
//  MyGroupsView.swift
//  Rapport
//
//  Created by yena on 11/26/26.
//


import SwiftUI

struct MyGroupsView: View {
    @Binding var selectedTab: AppTab
    @EnvironmentObject private var boardStore: BoardGroupStore
    @State private var activeChallenges: [ActiveChallenge] = []
    @State private var selectedChallenge: ActiveChallenge?
    @State private var showBoard = false
    @State private var selectedCommunityId: UUID?
    
    

    private var savedCommunities: [Community] {
        boardStore.snapshot.communities.filter {
            boardStore.isJoined($0.communityId)
        }
    }


    private struct ActiveChallenge: Identifiable {
        let challenge: CommunityChallengeResponse
        let groupName: String
        let progress: CommunityChallengeProgress
        var id: UUID { challenge.id }
    }

    private func reload() async {
        await boardStore.load()
        guard let api = boardStore.api else { return }
        do {
            var next: [ActiveChallenge] = []
            for group in savedCommunities {
                for challenge in try await api.challenges(in: group.id, activeMineOnly: true) {
                    let progress = try await api.challengeProgress(challenge.id)
                    next.append(ActiveChallenge(challenge: challenge, groupName: group.name, progress: progress))
                }
            }
            try Task.checkCancellation()
            activeChallenges = next
        } catch is CancellationError {
            return
        } catch {
            boardStore.errorMessage = error.localizedDescription
        }
    }

    var body: some View {
        VStack(spacing: 0) {

            // 상단 헤더
            HStack {
                Color.clear
                    .frame(width: 44, height: 44)
                Spacer()

                Text("내 모임")
                    .font(.system(size: 18, weight: .bold))

                Spacer()

                NavigationLink {
                    NotificationsView()
                } label: {
                    Image(systemName: "bell")
                        .foregroundStyle(AppColors.textPrimary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .frame(height: 48)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    Text("내가 속한 모임과 활동을 확인해요")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textSecondary)
                    
                    NavigationLink {
                        InvitationsView()
                    } label: {
                        HStack {
                            Image(systemName: "envelope")
                            Text("받은 초대")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppColors.textPrimary)
                        .padding(14)
                        .background(AppColors.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)

                    // 가입한 모임 제목
                    HStack {
                        Text("가입한 모임")
                            .font(.system(size: 18, weight: .bold))

                        Spacer()

                        Text("\(savedCommunities.count)")                         .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(AppColors.primary)
                            .clipShape(Capsule())
                    }



                    // 실제 저장된 모임 목록
                    ForEach(savedCommunities) { community in
                        Button {
                            selectedCommunityId = community.communityId
                            showBoard = true
                        } label: {
                            GroupCard(
                                title: community.name,
                                description: community.description,
                                members: "멤버 \(boardStore.memberCount(community.communityId))명"
                            )
                        }
                        .buttonStyle(.plain)
                    }




                    // 참여 중인 챌린지
                    Text("참여 중인 챌린지")
                        .font(.system(size: 18, weight: .bold))
                        .padding(.top, 8)

                    if activeChallenges.isEmpty {
                        Text("참여 중인 챌린지가 없어요.").foregroundStyle(AppColors.textSecondary)
                    }
                    ForEach(activeChallenges) { item in
                        Button { selectedChallenge = item } label: {
                            ChallengeProgressCard(title: item.challenge.title, groupName: item.groupName,
                                                  progress: item.progress)
                        }
                        .buttonStyle(.plain)
                    }

                    // 모임 찾기 버튼
                    
                    NavigationLink(value: CommunityRoute.search){
                        Text("새 모임 찾아보기")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(AppColors.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)

                }
                .padding(20)
            }
        }
        .background(AppColors.background)
        .task { await reload() }
        .refreshable { await reload() }
        .alert("커뮤니티", isPresented: Binding(
            get: { boardStore.errorMessage != nil && !showBoard },
            set: { if !$0 { boardStore.errorMessage = nil } }
        )) { Button("확인", role: .cancel) {} } message: { Text(boardStore.errorMessage ?? "") }
        .fullScreenCover(item: $selectedChallenge, onDismiss: { Task { await reload() } }) { item in
            ChallengeProgressView(
                communityId: item.challenge.communityId, title: item.challenge.title,
                period: "\(item.challenge.startDate) ~ \(item.challenge.endDate)",
                participantText: "\(item.challenge.participantCount)명 참여",
                onBack: { selectedChallenge = nil }, api: boardStore.api, challengeId: item.id
            )
        }
        .safeAreaInset(edge: .bottom, spacing: 0){
            BottomNavigationBar(selectedTab: $selectedTab)
        }
        .sheet(isPresented: $showBoard, onDismiss: { Task { await reload() } }) {
            if let selectedCommunityId {
                BoardEntryView(communityId: selectedCommunityId)
            }        }
    }
}

// 모임 카드 컴포넌트
private struct GroupCard: View {
    let title: String
    let description: String
    let members: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 14))
            }

            Text(description)
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)

            Text(members)
                .font(.system(size: 11))
                .foregroundStyle(AppColors.textSecondary)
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

// 챌린지 진행률 카드
private struct ChallengeProgressCard: View {
    let title: String
    let groupName: String
    let progress: CommunityChallengeProgress

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))

                Spacer()

                Text(progress.todayCompleted ? "오늘 완료" : "오늘 미완료")
                    .font(.system(size: 11, weight: .medium))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppColors.primary)
                    .clipShape(Capsule())
            }

            Text("\(groupName) · \(progress.completedCount)/\(progress.totalCount)일 달성")
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(AppColors.border)

                    Capsule()
                        .fill(AppColors.primary)
                        .frame(width: geometry.size.width * progress.completionRate)
                }
            }
            .frame(height: 6)
        }
        .padding(16)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    @Previewable @State var selectedTab: AppTab = .community

    NavigationStack {
        MyGroupsView(selectedTab: $selectedTab)
            .environmentObject(BoardGroupStore.preview())
    }
}
