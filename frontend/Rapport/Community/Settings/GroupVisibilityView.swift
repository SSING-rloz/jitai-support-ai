//
//  GroupVisibilityView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI

// MARK: - J28 모임 공개 범위 설정

struct GroupVisibilityView: View {

    @EnvironmentObject private var boardStore: BoardGroupStore

    let communityId: UUID
    let onBack: () -> Void

    @State private var selectedVisibility: CommunityVisibility = .public
    @State private var isSaving = false

    @State private var showNotice = false
    @State private var noticeMessage = ""

    private let selectedColor = Color(
        red: 1,
        green: 242.0 / 255,
        blue: 199.0 / 255
    )

    // MARK: - 화면

    var body: some View {

        VStack(spacing: 0) {

            CommunityHeader(
                title: "공개 범위",
                onBack: onBack
            )
            .padding(.vertical, 12)

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)

            ScrollView {

                VStack(alignment: .leading, spacing: 0) {

                    Text("어떤 모임으로 운영할까요?")
                        .font(.system(
                            size: 21,
                            weight: .semibold
                        ))
                        .foregroundStyle(AppColors.textPrimary)
                        .padding(.top, 40)

                    Text("공개 범위를 선택하면 모임을 찾는 방식이 달라져요.")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.top, 12)

                    // MARK: - 공개 모임

                    visibilityOption(
                        title: "공개 모임",
                        description: "누구나 검색하고 참여할 수 있어요.",
                        value: .public
                    )
                    .padding(.top, 38)

                    // MARK: - 비공개 모임

                    visibilityOption(
                        title: "비공개 모임",
                        description: "초대를 받은 사람만 참여할 수 있어요.",
                        value: .private
                    )
                    .padding(.top, 13)

                    // 운영자 권한 안내
                    if !boardStore.isOwner(communityId) {

                        Text("공개 범위는 모임 운영자만 변경할 수 있어요.")
                            .font(.system(size: 12))
                            .foregroundStyle(AppColors.textSecondary)
                            .padding(.top, 18)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }

            // MARK: - 변경사항 저장

            PrimaryButton(
                title: isSaving
                    ? "저장 중..."
                    : "변경사항 저장하기"
            ) {

                Task {
                    await saveVisibility()
                }
            }
            .disabled(isSaving)
            .opacity(isSaving ? 0.6 : 1)
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background(AppColors.background)

        // 현재 모임 설정 불러오기
        .onAppear(perform: loadVisibility)

        // 저장 실패 및 권한 안내
        .alert(
            "안내",
            isPresented: $showNotice
        ) {

            Button("확인", role: .cancel) {}

        } message: {

            Text(noticeMessage)
        }
    }

    // MARK: - 공개 / 비공개 선택 카드

    private func visibilityOption(
        title: String,
        description: String,
        value: CommunityVisibility
    ) -> some View {

        let isSelected = selectedVisibility == value

        return Button {

            withAnimation(.easeInOut(duration: 0.2)) {
                selectedVisibility = value
            }

        } label: {

            HStack(spacing: 12) {

                VStack(
                    alignment: .leading,
                    spacing: 12
                ) {

                    Text(title)
                        .font(.system(
                            size: 16,
                            weight: .semibold
                        ))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )

                    Text(description)
                        .font(.system(size: 13))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .fixedSize(
                            horizontal: false,
                            vertical: true
                        )
                }

                Spacer(minLength: 8)

                // 선택 여부 표시
                Image(
                    systemName: isSelected
                        ? "checkmark.circle.fill"
                        : "circle"
                )
                .font(.system(size: 21))
                .foregroundStyle(
                    isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary
                )
            }
            .padding(.horizontal, 18)
            .frame(
                maxWidth: .infinity,
                minHeight: 111
            )
            .background(
                isSelected
                    ? selectedColor
                    : AppColors.surface
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 16)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(
            isSelected ? .isSelected : []
        )
    }

    // MARK: - 현재 공개 범위 불러오기

    private func loadVisibility() {

        guard let community = boardStore.group(
            communityId
        ) else {
            return
        }

        selectedVisibility = community.visibility
    }

    // MARK: - 변경사항 저장

    @MainActor
    private func saveVisibility() async {

        guard boardStore.isOwner(communityId) else {

            noticeMessage =
                "모임 공개 범위는 운영자만 변경할 수 있어요."

            showNotice = true
            return
        }

        isSaving = true

        defer {
            isSaving = false
        }

        do {

            try await boardStore.updateCommunityVisibility(
                communityId: communityId,
                visibility: selectedVisibility
            )

            // 저장 성공 후 J27으로 복귀
            onBack()

        } catch {

            noticeMessage =
                "변경사항을 저장하지 못했어요.\n\(error.localizedDescription)"

            showNotice = true
        }
    }
}

// MARK: - Preview

#Preview {

    GroupVisibilityView(
        communityId: CommunitySample.communityId,
        onBack: {}
    )
    .environmentObject(BoardGroupStore.preview())
}
