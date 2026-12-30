//
//  J3_GroupSearchView.swift
//  Rapport
//
//  Created by yena on 11/27/26.
//


import SwiftUI

struct GroupSearchView: View {
    @Binding var selectedTab: AppTab
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var boardStore: BoardGroupStore

    @State private var searchText = ""
    @State private var selectedCategory = "전체"


    // 실제 저장소의 공개 모임 목록
    private var groups: [SearchGroup] {
        (boardStore.api == nil ? boardStore.snapshot.communities : boardStore.discoveredCommunities)
            .filter { community in
                community.visibility == .public
            }
            .map { community in
                SearchGroup(
                    id: community.communityId,
                    name: community.name,
                    description: community.description,
                    category: community.category
                )
            }
    }

    // 저장된 모임의 관심사를 기반으로 카테고리 구성
    private var categories: [String] {
        let interests = groups
            .map(\.category)
            .filter { !$0.isEmpty }

        return ["전체"] + Array(Set(interests)).sorted()
    }

    private var filteredGroups: [SearchGroup] {
        groups.filter { group in
            let matchesCategory =
                selectedCategory == "전체" ||
                group.category == selectedCategory

            let matchesSearch =
                searchText.isEmpty ||
                group.name.localizedCaseInsensitiveContains(searchText) ||
                group.description.localizedCaseInsensitiveContains(searchText) ||
                group.category.localizedCaseInsensitiveContains(searchText)


            return matchesCategory && (boardStore.api != nil || matchesSearch)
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

                Text("모임 찾기")
                    .font(.system(size: 18, weight: .bold))

                Spacer()

                NavigationLink(value: CommunityRoute.create) {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .frame(width: 36, height: 36)
                        .background(AppColors.primary)
                        .clipShape(Circle())
                }
                .frame(width: 44, height: 44)
                .buttonStyle(.plain)

                .frame(width: 44, height: 44)
                .buttonStyle(.plain)

            }
            .foregroundStyle(AppColors.textPrimary)
            .padding(.horizontal, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // 검색창
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(AppColors.textSecondary)

                        TextField(
                            "모임 이름이나 관심사를 검색해보세요",
                            text: $searchText
                        )
                        .font(.system(size: 14))
                        .autocorrectionDisabled()
                    }
                    .padding(14)
                    .background(AppColors.surface)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )

                    // 카테고리
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(categories, id: \.self) { category in
                                Button {
                                    selectedCategory = category
                                } label: {
                                    Text(category)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(AppColors.textPrimary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 9)
                                        .background(
                                            selectedCategory == category
                                                ? AppColors.primary
                                                : AppColors.surface
                                        )
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Text("모임 목록")
                        .font(.system(size: 18, weight: .bold))

                    if filteredGroups.isEmpty {
                        Text("검색 결과가 없어요.")
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                    } else {
                        ForEach(filteredGroups) { group in
                            
                            NavigationLink {
                                GroupIntroView(
                                    communityId: group.id
                                )
                            } label: {
                                SearchGroupCard(group: group)
                            }
                            .buttonStyle(.plain)


                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
        }
        .task {
            if boardStore.api != nil && !boardStore.isReady { await boardStore.load() }
        }
        .task(id: searchText) {
            do {
                if !searchText.isEmpty { try await Task.sleep(for: .milliseconds(250)) }
                await boardStore.searchCommunities(searchText)
            } catch { }
        }
        .refreshable { await boardStore.searchCommunities(searchText) }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomNavigationBar(selectedTab: $selectedTab)
        }
    }
}


private struct SearchGroup: Identifiable {
    let id: UUID
    let name: String
    let description: String
    let category: String
}


private struct SearchGroupCard: View {
    let group: SearchGroup

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(group.name)
                    .font(.system(size: 15, weight: .semibold))

                Spacer()

                Image(systemName: "chevron.right")
            }

            Text(group.description)
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)

            Text(group.category)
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

#Preview {
    @Previewable @State var selectedTab: AppTab = .community

    NavigationStack {
        GroupSearchView(selectedTab: $selectedTab)
            .environmentObject(BoardGroupStore.preview())
    }
}
