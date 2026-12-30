//
//  ChallengeCreateView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI
import PhotosUI
import UIKit

// MARK: - J26 챌린지 만들기

struct ChallengeCreateView: View {

    let communityId: UUID
    let existingTitles: [String]
    let onBack: () -> Void
    let onCreated: () -> Void
    var api: CommunityAPIClient? = nil
    @State private var isSaving = false

    @State private var title = ""
    @State private var introduction = ""
    @State private var method = ""

    @State private var startDate =
        Calendar.current.startOfDay(for: Date())

    @State private var endDate =
        Calendar.current.date(
            byAdding: .day,
            value: 13,
            to: Calendar.current.startOfDay(for: Date())
        ) ?? Date()

    @State private var editingStartDate =
        Calendar.current.startOfDay(for: Date())

    @State private var editingEndDate =
        Calendar.current.date(
            byAdding: .day,
            value: 13,
            to: Calendar.current.startOfDay(for: Date())
        ) ?? Date()

    @State private var hasChosenPeriod = false
    @State private var showDatePicker = false

    @State private var photoSelection: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var isLoadingPhoto = false

    @State private var errorMessage: String?

    var body: some View {

        VStack(spacing: 0) {

            CommunityHeader(
                title: "챌린지 만들기",
                onBack: onBack
            )
            .padding(.vertical, 10)

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)

            ScrollView {

                VStack(alignment: .leading, spacing: 0) {

                    Text("함께 도전할 챌린지를 만들어 보세요.")
                        .font(.system(size: 13))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .padding(.top, 18)

                    // MARK: - 챌린지 제목

                    fieldLabel("챌린지 제목 *")
                        .padding(.top, 35)

                    TextField(
                        "제목을 입력하세요",
                        text: $title
                    )
                    .font(.system(size: 14))
                    .padding(.horizontal, 18)
                    .frame(height: 54)
                    .background(AppColors.surface)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 13)
                    )
                    .padding(.top, 14)

                    // MARK: - 진행 기간

                    fieldLabel("진행 기간 *")
                        .padding(.top, 24)

                    Button {

                        editingStartDate = startDate
                        editingEndDate = endDate
                        showDatePicker = true

                    } label: {

                        HStack {

                            Text(
                                hasChosenPeriod
                                    ? periodText
                                    : "시작일 – 종료일 선택"
                            )
                            .font(.system(size: 14))
                            .foregroundStyle(
                                hasChosenPeriod
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary
                            )

                            Spacer()

                            Image(systemName: "calendar")
                                .foregroundStyle(
                                    AppColors.textSecondary
                                )
                        }
                        .padding(.horizontal, 18)
                        .frame(height: 54)
                        .background(AppColors.surface)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 13)
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 14)

                    // MARK: - 챌린지 소개

                    fieldLabel("챌린지 소개 *")
                        .padding(.top, 21)

                    multiLineInput(
                        text: $introduction,
                        placeholder: "어떤 챌린지인지 소개해 주세요.",
                        height: 109
                    )
                    .padding(.top, 14)

                    // MARK: - 진행 방식

                    fieldLabel("진행 방식 *")
                        .padding(.top, 20)

                    multiLineInput(
                        text: $method,
                        placeholder: "어떻게 참여하고 인증하는지 적어 주세요.",
                        height: 106
                    )
                    .padding(.top, 14)

                    // MARK: - 대표 이미지

                    fieldLabel("대표 이미지")
                        .padding(.top, 14)

                    PhotosPicker(
                        selection: $photoSelection,
                        matching: .images
                    ) {

                        HStack(spacing: 10) {

                            if let data = photoData,
                               let image = UIImage(data: data) {

                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 39, height: 39)
                                    .clipShape(
                                        RoundedRectangle(cornerRadius: 7)
                                    )

                                Text("이미지 변경")

                            } else if isLoadingPhoto {

                                ProgressView()

                                Text("이미지 불러오는 중...")

                            } else {

                                Image(systemName: "plus")

                                Text("이미지 추가")
                            }

                            Spacer()
                        }
                        .font(.system(
                            size: 14,
                            weight: .medium
                        ))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .padding(.horizontal, 18)
                        .frame(height: 56)
                        .background(AppColors.surface)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 13)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(isLoadingPhoto)
                    .padding(.top, 14)

                    .onChange(of: photoSelection) { _, item in

                        Task {
                            await loadPhoto(item)
                        }
                    }

                    // 선택한 사진 제거

                    if photoData != nil {

                        Button(
                            "이미지 제거",
                            role: .destructive
                        ) {
                            photoData = nil
                            photoSelection = nil
                        }
                        .font(.system(size: 13))
                        .padding(.top, 8)
                    }

                    // MARK: - 등록하기

                    PrimaryButton(
                        title: "챌린지 등록하기"
                    ) {
                        createChallenge()
                    }
                    .opacity(isLoadingPhoto ? 0.5 : 1)
                    .allowsHitTesting(!isLoadingPhoto)
                    .padding(.top, 27)
                    .padding(.bottom, 30)
                }
                .padding(.horizontal, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(AppColors.background)

        // MARK: - 날짜 선택

        .sheet(isPresented: $showDatePicker) {

            NavigationStack {

                Form {

                    DatePicker(
                        "시작일",
                        selection: $editingStartDate,
                        displayedComponents: .date
                    )
                    .onChange(of: editingStartDate) { _, newStart in

                        if editingEndDate < newStart {
                            editingEndDate = newStart
                        }
                    }

                    DatePicker(
                        "종료일",
                        selection: $editingEndDate,
                        in: editingStartDate...,
                        displayedComponents: .date
                    )
                }
                .navigationTitle("진행 기간")
                .navigationBarTitleDisplayMode(.inline)

                .toolbar {

                    ToolbarItem(
                        placement: .cancellationAction
                    ) {
                        Button("취소") {
                            showDatePicker = false
                        }
                    }

                    ToolbarItem(
                        placement: .confirmationAction
                    ) {
                        Button("확인") {

                            startDate = editingStartDate
                            endDate = editingEndDate
                            hasChosenPeriod = true
                            showDatePicker = false
                        }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }

        // MARK: - 입력 오류 안내

        .alert(
            "안내",
            isPresented: Binding(
                get: {
                    errorMessage != nil
                },
                set: {
                    if !$0 {
                        errorMessage = nil
                    }
                }
            )
        ) {

            Button("확인", role: .cancel) {}

        } message: {

            Text(errorMessage ?? "")
        }
    }

    // MARK: - 입력 항목 제목

    private func fieldLabel(
        _ text: String
    ) -> some View {

        Text(text)
            .font(.system(
                size: 14,
                weight: .semibold
            ))
            .foregroundStyle(AppColors.textPrimary)
    }

    // MARK: - 여러 줄 입력창

    private func multiLineInput(
        text: Binding<String>,
        placeholder: String,
        height: CGFloat
    ) -> some View {

        TextEditor(text: text)
            .font(.system(size: 14))
            .foregroundStyle(AppColors.textPrimary)
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(height: height)
            .background(AppColors.surface)
            .clipShape(
                RoundedRectangle(cornerRadius: 13)
            )

            .overlay(alignment: .topLeading) {

                if text.wrappedValue.isEmpty {

                    Text(placeholder)
                        .font(.system(size: 14))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )
                        .padding(.leading, 18)
                        .padding(.top, 19)
                        .allowsHitTesting(false)
                }
            }
    }

    // MARK: - 선택한 날짜 표시

    private var periodText: String {

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateStyle = .medium

        return "\(formatter.string(from: startDate)) – \(formatter.string(from: endDate))"
    }

    // MARK: - 사진 불러오기

    @MainActor
    private func loadPhoto(
        _ item: PhotosPickerItem?
    ) async {

        guard let item else {
            return
        }

        isLoadingPhoto = true

        defer {
            isLoadingPhoto = false
        }

        do {

            guard let data = try await item.loadTransferable(
                type: Data.self
            ),
            let image = UIImage(data: data) else {

                errorMessage = "선택한 사진을 불러오지 못했어요."
                return
            }

            let longest = max(
                image.size.width,
                image.size.height
            )

            guard longest > 0 else {
                return
            }

            let scale = min(
                CGFloat(1),
                1200 / longest
            )

            let size = CGSize(
                width: max(
                    1,
                    image.size.width * scale
                ),
                height: max(
                    1,
                    image.size.height * scale
                )
            )

            let renderer = UIGraphicsImageRenderer(
                size: size
            )

            photoData = renderer.jpegData(
                withCompressionQuality: 0.78
            ) { _ in

                image.draw(
                    in: CGRect(
                        origin: .zero,
                        size: size
                    )
                )
            }

        } catch {

            errorMessage =
                "사진을 불러오지 못했어요: \(error.localizedDescription)"
        }
    }

    // MARK: - 챌린지 등록

    private func createChallenge() {

        let name = title.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let intro = introduction.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let steps = method.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        // 필수 항목 확인

        guard !name.isEmpty,
              !intro.isEmpty,
              !steps.isEmpty,
              hasChosenPeriod else {

            errorMessage =
                "제목, 진행 기간, 챌린지 소개, 진행 방식을 모두 입력해 주세요."
            return
        }

        // 제목 길이 제한

        guard name.count <= 40 else {
            errorMessage =
                "챌린지 제목은 40자 이하로 입력해 주세요."
            return
        }

        // 중복 제목 방지

        guard !existingTitles.contains(where: {
            $0.caseInsensitiveCompare(name) == .orderedSame
        }) else {

            errorMessage =
                "같은 제목의 챌린지가 이미 있어요."
            return
        }

        if let api {
            guard !isSaving else { return }
            isSaving = true
            Task {
                defer { isSaving = false }
                do {
                    let input = CommunityChallengeRequest(
                        title: name, description: intro, startDate: CommunityDay.text(startDate),
                        endDate: CommunityDay.text(endDate), verificationType: steps,
                        imageUrl: CommunityMedia.reference(photoData)
                    )
                    _ = try await api.createChallenge(input, communityId: communityId)
                    onCreated()
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
            return
        }

        do {

            // 기기에 챌린지 저장

            try CreatedChallengeStore.create(
                communityId: communityId,
                title: name,
                startDate: startDate,
                endDate: endDate,
                introduction: intro,
                method: steps,
                imageData: photoData
            )

            // 챌린지 생성자는 자동 참여 처리

            ChallengeParticipationStore.join(
                communityId: communityId,
                title: name
            )

            // 등록 완료 후 목록으로 이동

            onCreated()

        } catch {

            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Preview

#Preview {

    ChallengeCreateView(
        communityId: UUID(),
        existingTitles: [],
        onBack: {},
        onCreated: {}
    )
}
