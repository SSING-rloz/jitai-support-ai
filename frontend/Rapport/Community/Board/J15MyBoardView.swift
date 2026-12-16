//
//  J15MyBoardView.swift
//  Rapport
//

import SwiftUI

// 내 글 홈
struct MyBoardView: View {
    let communityId: UUID
    let onNavigate: (BoardRoute) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                // 내 글 바로가기 메뉴
                HStack(alignment: .top, spacing: 10) {
                    ForEach(PostTab.allCases) { tab in
                        Button { onNavigate(.myPosts(tab)) } label: {
                            VStack(spacing: 12) {
                                Image(systemName: tab.symbol).font(.system(size: 29, weight: .regular))
                                    .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                                    .background(AppColors.surface).clipShape(Circle())
                                Text(tab.fullTitle).font(.system(size: 12, weight: .semibold))
                                    .lineLimit(1).minimumScaleFactor(0.75)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    // 최근 수정한 내 글 목록
                    Text("내가 쓴 글").font(.system(size: 19, weight: .bold))
                    WrittenPostList(communityId: communityId, onNavigate: onNavigate)
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 28)
        }
    }
}

#Preview {
    BoardHomeView(
        communityId: CommunitySample.communityId, section: .constant(.mine),
        onNavigate: { _ in }, onExternalNavigate: { _ in }
    )
    .environmentObject(BoardGroupStore.preview())
    .tint(AppColors.textPrimary)
}
