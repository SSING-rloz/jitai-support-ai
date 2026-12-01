//
//  J8_GroupCreatedView.swift
//  Rapport
//
//  Created by yena on 11/27/26.
//

import SwiftUI

struct GroupCreatedView: View {

    let groupName: String

    @Binding var path: [CommunityRoute]

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(AppColors.primary)

            Text("모임 개설 완료!")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)

            Text("새로운 모임이 만들어졌어요.")
                .font(.system(size: 14))
                .foregroundStyle(AppColors.textSecondary)

            Text(groupName)
                .font(.system(size: 18, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(20)
                .background(AppColors.surface)
                .clipShape(
                    RoundedRectangle(cornerRadius: 14)
                )

            Spacer()

            PrimaryButton(title: "내 모임으로 돌아가기") {
                path.removeAll()
            }
            ShareLink(
                item: "\(groupName) 모임에 초대할게! Rapport에서 함께 활동해 보자 💛"
            ) {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up")

                    Text("친구 초대하기")
                }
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
    }
}

#Preview {
    GroupCreatedView(
        groupName: "오늘도 함께 걷기",
        path: .constant([])
    )
}
