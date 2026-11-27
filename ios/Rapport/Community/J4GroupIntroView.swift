//
//  J4_GroupIntroView.swift
//  Rapport
//
//  Created by yena on 11/27/26.
//



import SwiftUI

struct GroupIntroView: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var groupStore: GroupStore
    
    let groupName: String

    // 가입 완료 알림창 표시 여부
    @State private var showJoinAlert = false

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

                    // 즉시 가입 버튼
                    if groupStore.isJoined(groupName) {
                        Text("이미 가입한 모임이에요")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(AppColors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    } else {
                        PrimaryButton(title: "모임 가입하기") {
                            groupStore.join(groupName)
                            showJoinAlert = true
                        }
                    }
                }
                .padding(20)
            }
        }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
        .alert(
            "가입 완료!",
            isPresented: $showJoinAlert
        ) {
            Button("확인") {
                dismiss()
            }
        } message: {
            Text("\(groupName) 모임에 가입했어요!")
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
        GroupIntroView(groupName: "오늘도 한 걸음")
            .environmentObject(GroupStore())
    }
}
