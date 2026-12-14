
import SwiftUI
import PhotosUI
import UIKit

struct GroupCreateView: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var groupStore: GroupStore
    @EnvironmentObject private var boardStore: BoardGroupStore

    @Binding var path: [CommunityRoute]

    // 입력 데이터
    @State private var groupName = ""
    @State private var groupDescription = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var imageData: Data?
    @State private var selectedInterest = ""
    @State private var maxMembersText = ""
    @State private var groupRules = ""
    @State private var isPublic = true
    @State private var showError = false
    @State private var creationErrorMessage = ""

    private let interests = [
        "건강", "일상", "취미", "운동",
        "독서", "공부", "마음 나눔", "기타"
    ]

    private var canCreate: Bool {
        let validName = !groupName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty

        let validDescription = !groupDescription.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty

        let validLimit = maxMembersText.isEmpty ||
            (Int(maxMembersText) ?? 0) > 0

        return validName && validDescription && validLimit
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

                Text("모임 개설")
                    .font(.system(size: 18, weight: .bold))

                Spacer()

                Color.clear
                    .frame(width: 44, height: 44)
            }
            .foregroundStyle(AppColors.textPrimary)
            .padding(.horizontal, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {

                    Text("함께할 사람들을 위한 공간 만들기")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textSecondary)

                    // 모임 이름
                    inputField(
                        title: "모임 이름 *",
                        placeholder: "모임 이름을 입력하세요",
                        text: $groupName
                    )

                    // 모임 소개
                    inputField(
                        title: "모임 소개 *",
                        placeholder: "어떤 활동을 하는 모임인가요?",
                        text: $groupDescription
                    )

                    // 대표 이미지
                    VStack(alignment: .leading, spacing: 8) {
                        fieldLabel("대표 이미지")

                        PhotosPicker(
                            selection: $selectedPhoto,
                            matching: .images
                        ) {
                            Group {
                                if let imageData,
                                   let image = UIImage(data: imageData) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    HStack(spacing: 6) {
                                        Image(systemName: "plus")
                                        Text("이미지 추가")
                                    }
                                    .font(.system(size: 14))
                                    .foregroundStyle(
                                        AppColors.textSecondary
                                    )
                                    .frame(maxWidth: .infinity)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 100)
                            .background(AppColors.surface)
                            .clipShape(
                                RoundedRectangle(cornerRadius: 12)
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    // 관심사
                    VStack(alignment: .leading, spacing: 8) {
                        fieldLabel("관심사")

                        Menu {
                            ForEach(interests, id: \.self) { interest in
                                Button(interest) {
                                    selectedInterest = interest
                                }
                            }
                        } label: {
                            HStack {
                                Text(
                                    selectedInterest.isEmpty
                                    ? "건강 / 일상 / 취미 등 선택"
                                    : selectedInterest
                                )

                                Spacer()

                                Image(systemName: "chevron.down")
                            }
                            .font(.system(size: 14))
                            .foregroundStyle(
                                selectedInterest.isEmpty
                                ? AppColors.textSecondary
                                : AppColors.textPrimary
                            )
                            .padding(16)
                            .background(AppColors.surface)
                            .clipShape(
                                RoundedRectangle(cornerRadius: 12)
                            )
                        }
                    }

                    // 정원
                    inputField(
                        title: "정원",
                        placeholder: "최대 참여 인원 (선택)",
                        text: $maxMembersText
                    )
                    .keyboardType(.numberPad)

                    // 모임 규칙
                    inputField(
                        title: "모임 규칙",
                        placeholder: "함께 지킬 규칙 (선택)",
                        text: $groupRules
                    )

                    // 공개 여부
                    HStack(spacing: 8) {
                        visibilityButton(
                            title: "공개 모임",
                            selected: isPublic
                        ) {
                            isPublic = true
                        }

                        visibilityButton(
                            title: "비공개 모임",
                            selected: !isPublic
                        ) {
                            isPublic = false
                        }
                    }

                    // 모임 생성 버튼
                    PrimaryButton(title: "모임 만들기") {
                        createGroup()
                    }
                    .disabled(!canCreate || !boardStore.isReady || boardStore.isSaving)
                    .opacity(canCreate ? 1 : 0.5)
                }
                .padding(20)
                .padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: selectedPhoto) { _, newPhoto in
            Task {
                guard let newPhoto else { return }

                if let data = try? await newPhoto.loadTransferable(
                    type: Data.self
                ) {
                    await MainActor.run {
                        imageData = data
                    }
                }
            }
        }
        .alert("모임을 만들 수 없어요", isPresented: $showError) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(creationErrorMessage)
        }
    }

    // 입력 항목 제목
    private func fieldLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(AppColors.textPrimary)
    }

    // 공통 입력창
    private func inputField(
        title: String,
        placeholder: String,
        text: Binding<String>
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            fieldLabel(title)

            TextField(placeholder, text: text)
                .font(.system(size: 14))
                .padding(16)
                .background(AppColors.surface)
                .clipShape(
                    RoundedRectangle(cornerRadius: 12)
                )
        }
    }

    // 공개/비공개 선택 버튼
    private func visibilityButton(
        title: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textPrimary)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    selected
                    ? AppColors.primary
                    : AppColors.surface
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // 모임 만들기
    private func createGroup() {
        guard canCreate else { return }

        let name = groupName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        Task {
            do {
                // JSON 파일에 모임 저장
                _ = try await boardStore.createCommunity(
                    name: name,
                    description: groupDescription,
                    imageData: imageData,
                    interest: selectedInterest,
                    maxMembers: Int(maxMembersText),
                    rules: groupRules,
                    isPublic: isPublic
                )

                // 저장 성공 후 J8 화면으로 이동
                path.append(.created(name))

            } catch {
                creationErrorMessage = error.localizedDescription
                showError = true
            }
        }
    }

}

#Preview {
    NavigationStack {
        GroupCreateView(path: .constant([]))
            .environmentObject(GroupStore())
            .environmentObject(BoardGroupStore.preview())
    }
}
