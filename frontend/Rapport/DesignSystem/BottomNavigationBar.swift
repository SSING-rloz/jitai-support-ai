//
//  BottomNavigationBar.swift
//  Rapport
//
//  Created by yena on 11/26/26.
//


import SwiftUI

// 하단 메뉴 종류
enum AppTab: Int, CaseIterable {
    case home
    case chat
    case community
    case record
    case myPage

    var title: String {
        switch self {
        case .home: return "홈"
        case .chat: return "AI 대화"
        case .community: return "커뮤니티"
        case .record: return "기록"
        case .myPage: return "마이"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .chat: return "bubble.left"
        case .community: return "person.2"
        case .record: return "book.closed"
        case .myPage: return "person.crop.circle"
        }
    }
}

// 공통 하단 내비게이션
struct BottomNavigationBar: View {

    @Binding var selectedTab: AppTab
    
    // 홈에서 기록 버튼을 눌렀을 때 실행할 동작
    var onRecordTap: (() -> Void)? = nil
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                tabButton(tab)
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
        .background {
            AppColors.background
                .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) {
            AppColors.border
                .frame(height: 1)
        }
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let isSelected = selectedTab == tab

        return Button {
            
            if tab == .record, let onRecordTap {
                // 홈 화면에서 기록 버튼 클릭 시
                onRecordTap()
            } else {
                // 기존 탭 이동 기능
                selectedTab = tab
            }
            
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.icon)
                    .font(.system(size: 20))
                    .foregroundStyle(
                        isSelected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary
                    )
                    .frame(width: 44, height: 34)
                    .background(
                        isSelected
                            ? AppColors.primary.opacity(0.25)
                            : Color.clear
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )

                Text(tab.title)
                    .font(.system(size: 10))
                    .foregroundStyle(
                        isSelected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary
                    )
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(
            isSelected ? .isSelected : []
        )
    }
}

#Preview {
    @Previewable @State var selectedTab: AppTab = .community

    BottomNavigationBar(selectedTab: $selectedTab)
}
