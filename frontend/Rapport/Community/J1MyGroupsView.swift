//
//  MyGroupsView.swift
//  Rapport
//
//  Created by yena on 11/26/26.
//


import SwiftUI

struct MyGroupsView: View {
    @Binding var selectedTab: AppTab
    @EnvironmentObject var groupStore: GroupStore
    @EnvironmentObject private var boardStore: BoardGroupStore
    @State private var showBoard = false
    @State private var selectedCommunityId: UUID?
    
    

    private var savedCommunities: [Community] {
        boardStore.snapshot.communities.filter {
            boardStore.isJoined($0.communityId)
        }
    }

    private var exampleGroups: [JoinedGroup] {
        groupStore.joinedGroups.filter { group in
            !savedCommunities.contains {
                $0.name == group.name
            }
        }
    }

    private func memberCount(for communityId: UUID) -> Int {
        boardStore.snapshot.members.filter {
            $0.communityId == communityId && $0.isActive
        }.count
    }



    var body: some View {
        VStack(spacing: 0) {

            // 상단 헤더
            HStack {
                Image(systemName: "chevron.left")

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

                        Text("\(exampleGroups.count + savedCommunities.count)")                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(AppColors.primary)
                            .clipShape(Capsule())
                    }


                    // 기존 예시 모임 목록
                    ForEach(exampleGroups) { group in
                        GroupCard(
                            title: group.name,
                            description: group.description,
                            members: group.members
                        )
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
                                members: "멤버 \(memberCount(for: community.communityId))명"
                            )
                        }
                        .buttonStyle(.plain)
                    }


                    
                    Button {
                        selectedCommunityId = CommunitySample.communityId
                        showBoard = true                    } label: {
                        HStack {
                            Image(systemName: "text.bubble")
                            Text("게시판 보기")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppColors.textPrimary)
                        .padding(16)
                        .background(AppColors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)

                    // 참여 중인 챌린지
                    Text("참여 중인 챌린지")
                        .font(.system(size: 18, weight: .bold))
                        .padding(.top, 8)

                    ChallengeProgressCard()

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
        .safeAreaInset(edge: .bottom, spacing: 0){
            BottomNavigationBar(selectedTab: $selectedTab)
        }
        .sheet(isPresented: $showBoard) {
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
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("7일 감사일기")
                    .font(.system(size: 15, weight: .semibold))

                Spacer()

                Text("오늘 완료")
                    .font(.system(size: 11, weight: .medium))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppColors.primary)
                    .clipShape(Capsule())
            }

            Text("아침을 여는 사람들 · 5/7일 달성")
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(AppColors.border)

                    Capsule()
                        .fill(AppColors.primary)
                        .frame(width: geometry.size.width * 5 / 7)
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
            .environmentObject(GroupStore())
            .environmentObject(BoardGroupStore.preview())
    }
}
