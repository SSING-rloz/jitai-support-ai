// xcode: set sdk=iOS

//
//  ContentView.swift
//  Rapport
//
//  Created by yena on 11/26/26.
//



import SwiftUI

// 커뮤니티 화면 이동 경로
enum CommunityRoute: Hashable {
    case search
    case create
    case created(String)
}

struct ContentView: View {

    @State private var selectedTab: AppTab = .home
    @StateObject private var boardStore = BoardGroupStore()

    // 화면 이동 기록
    @State private var communityPath: [CommunityRoute] = []

    var body: some View {
        Group {
            switch selectedTab {
            case .community:
                NavigationStack(path: $communityPath) {
                    MyGroupsView(selectedTab: $selectedTab)
                        .toolbar(.hidden, for: .navigationBar)
                        .navigationDestination(
                            for: CommunityRoute.self
                        ) { route in

                            switch route {
                            case .search:
                                GroupSearchView(selectedTab: $selectedTab)

                            case .create:
                                GroupCreateView(
                                    path: $communityPath
                                )

                            case .created(let groupName):
                                GroupCreatedView(
                                    groupName: groupName,
                                    path: $communityPath
                                )
                            }
                        }
                }

            case .home:
                HomeView(selectedTab: $selectedTab)

            case .chat:
                ChatView(selectedTab: $selectedTab)

                
            case .record:
                RecordListView(selectedTab: $selectedTab)
                
            case .myPage:
                placeholderView("마이페이지")
            }
        }
        .environmentObject(boardStore)
        .task {
            await boardStore.load()
        }
    }

    private func placeholderView(_ title: String) -> some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.system(size: 24, weight: .bold))

            Text("추후 구현할 화면입니다.")
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
    }
}

#Preview {
    ContentView()
}
