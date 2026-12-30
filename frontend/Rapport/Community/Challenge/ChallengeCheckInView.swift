//
//  ChallengeCheckInView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI
import PhotosUI
import UIKit

// MARK: - J22 챌린지 인증하기

struct ChallengeCheckInView: View {

    let communityId: UUID
    let title: String
    let onBack: () -> Void
    let onSaved: () -> Void
    var api: CommunityAPIClient? = nil
    var challengeId: UUID? = nil
    var participantId: UUID? = nil

    @State private var savedReference: String?
    @State private var saving = false

    @State private var achieved = true
    @State private var memo = ""

    @State private var pickedPhoto: PhotosPickerItem?
    @State private var newPhotoData: Data?
    @State private var savedPhotoData: Data?
    @State private var removeSavedPhoto = false

    @State private var isLoadingPhoto = false
    @State private var errorMessage: String?

    private let softYellow = Color(
        red: 1,
        green: 242 / 255,
        blue: 199 / 255
    )

    // MARK: - 화면

    var body: some View {

        VStack(spacing: 0) {

            CommunityHeader(
                title: "인증하기",
                onBack: onBack
            )
            .padding(.vertical, 10)

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)

            ScrollView {

                VStack(alignment: .leading, spacing: 0) {

                    Text("오늘의 챌린지 실천")
                        .font(.system(
                            size: 19,
                            weight: .semibold
                        ))
                        .foregroundStyle(AppColors.textPrimary)
                        .padding(.top, 29)

                    Text("오늘의 실천 여부를 선택해 주세요.")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.top, 10)

                    // MARK: - 성공 / 미달성

                    HStack(spacing: 14) {

                        resultButton(
                            "성공",
                            value: true
                        )

                        resultButton(
                            "미달성",
                            value: false
                        )
                    }
                    .padding(.top, 30)

                    // MARK: - 메모

                    Text("메모 (선택)")
                        .font(.system(
                            size: 16,
                            weight: .semibold
                        ))
                        .foregroundStyle(AppColors.textPrimary)
                        .padding(.top, 32)

                    TextEditor(text: $memo)
                        .font(.system(size: 14))
                        .foregroundStyle(AppColors.textPrimary)
                        .scrollContentBackground(.hidden)
                        .padding(10)
                        .frame(height: 161)
                        .background(AppColors.surface)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 14)
                        )
                        .overlay(alignment: .topLeading) {

                            if memo.isEmpty {

                                Text(
                                    "오늘의 기록을 남겨보세요.\n어떤 하루였는지 적어도 좋아요."
                                )
                                .font(.system(size: 14))
                                .foregroundStyle(
                                    AppColors.textSecondary
                                )
                                .padding(.leading, 16)
                                .padding(.top, 18)
                                .allowsHitTesting(false)
                            }
                        }
                        .padding(.top, 16)

                    // MARK: - 이미지 첨부

                    Text("이미지 (선택)")
                        .font(.system(
                            size: 16,
                            weight: .semibold
                        ))
                        .foregroundStyle(AppColors.textPrimary)
                        .padding(.top, 32)

                    PhotosPicker(
                        selection: $pickedPhoto,
                        matching: .images
                    ) {

                        ZStack {

                            AppColors.surface

                            if let data = newPhotoData ?? savedPhotoData,
                               let image = UIImage(data: data) {

                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 135)
                                    .clipped()

                            } else if isLoadingPhoto {

                                ProgressView("사진 불러오는 중...")

                            } else {

                                VStack(spacing: 8) {

                                    Image(systemName: "plus")
                                        .font(.system(
                                            size: 32,
                                            weight: .light
                                        ))

                                    Text("이미지 추가")
                                        .font(.system(
                                            size: 14,
                                            weight: .medium
                                        ))
                                }
                                .foregroundStyle(
                                    AppColors.textSecondary
                                )
                            }
                        }
                        .frame(height: 135)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 14)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 16)
                    .onChange(of: pickedPhoto) { _, newValue in

                        Task {
                            await loadSelectedPhoto(newValue)
                        }
                    }

                    // 첨부한 사진 제거
                    if newPhotoData != nil ||
                       savedPhotoData != nil {

                        Button(
                            "첨부 사진 제거",
                            role: .destructive
                        ) {
                            newPhotoData = nil
                            savedPhotoData = nil
                            removeSavedPhoto = true
                            pickedPhoto = nil
                        }
                        .font(.system(size: 13))
                        .padding(.top, 10)
                    }

                    // MARK: - 완료 버튼

                    PrimaryButton(title: "완료하기") {
                        saveCheckIn()
                    }
                    .opacity(isLoadingPhoto ? 0.5 : 1)
                    .allowsHitTesting(!isLoadingPhoto)
                    .padding(.top, 32)
                    .padding(.bottom, 30)
                }
                .padding(.horizontal, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(AppColors.background)

        .task { await loadTodaysCheckIn() }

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

            Button("확인", role: .cancel) {
                errorMessage = nil
            }

        } message: {

            Text(errorMessage ?? "")
        }
    }

    // MARK: - 성공 / 미달성 버튼

    private func resultButton(
        _ name: String,
        value: Bool
    ) -> some View {

        Button {

            achieved = value

        } label: {

            Text(name)
                .font(.system(
                    size: 17,
                    weight: achieved == value
                        ? .semibold
                        : .medium
                ))
                .foregroundStyle(
                    achieved == value
                        ? AppColors.textPrimary
                        : AppColors.textSecondary
                )
                .frame(maxWidth: .infinity)
                .frame(height: 80)
                .background(
                    achieved == value
                        ? softYellow
                        : AppColors.surface
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 14)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 오늘 저장한 인증 불러오기

    private func loadTodaysCheckIn() async {
        if let api, let challengeId {
            do {
                let records = try await api.challengeRecords(challengeId, mine: true)
                guard let record = records.first(where: { $0.recordDate == CommunityDay.text(.now) }) else { return }
                achieved = record.isCompleted
                memo = record.comment
                savedReference = record.imageUrl
                savedPhotoData = CommunityMedia.data(record.imageUrl)
            } catch is CancellationError {
                return
            } catch { errorMessage = error.localizedDescription }
            return
        }

        guard let existing = ChallengeCheckInStore.today(
            communityId: communityId,
            title: title
        ) else {
            return
        }

        achieved = existing.achieved
        memo = existing.memo

        savedPhotoData = ChallengeCheckInStore.photoData(
            fileName: existing.photoFileName
        )
    }

    // MARK: - 선택한 사진 불러오기

    @MainActor
    private func loadSelectedPhoto(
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

            // 사진 용량 조절
            let originalSize = image.size
            let longest = max(
                originalSize.width,
                originalSize.height
            )

            guard longest > 0 else {
                return
            }

            let scale = min(
                CGFloat(1),
                1500 / longest
            )

            let scaledSize = CGSize(
                width: max(
                    1,
                    originalSize.width * scale
                ),
                height: max(
                    1,
                    originalSize.height * scale
                )
            )

            let renderer = UIGraphicsImageRenderer(
                size: scaledSize
            )

            newPhotoData = renderer.jpegData(
                withCompressionQuality: 0.75
            ) { _ in

                image.draw(
                    in: CGRect(
                        origin: .zero,
                        size: scaledSize
                    )
                )
            }

            savedPhotoData = nil
            removeSavedPhoto = false

        } catch {

            errorMessage =
                "사진을 불러오지 못했어요: \(error.localizedDescription)"
        }
    }

    // MARK: - 인증 저장

    private func saveCheckIn() {
        if let api, let participantId {
            guard !saving, !isLoadingPhoto else { return }
            saving = true
            Task {
                defer { saving = false }
                do {
                    let image = CommunityMedia.reference(newPhotoData, existing: removeSavedPhoto ? nil : savedReference)
                    try await api.saveChallengeRecord(participantId, completed: achieved, comment: memo, imageUrl: image)
                    onSaved()
                } catch { errorMessage = error.localizedDescription }
            }
            return
        }
        guard api == nil else { return }

        do {

            try ChallengeCheckInStore.save(
                communityId: communityId,
                title: title,
                achieved: achieved,
                memo: memo,
                newPhotoData: newPhotoData,
                removePhoto: removeSavedPhoto
            )

            // 저장 성공 후 J21로 돌아가기
            onSaved()

        } catch {

            errorMessage =
                "인증을 저장하지 못했어요: \(error.localizedDescription)"
        }
    }
}

// MARK: - Preview

#Preview {

    ChallengeCheckInView(
        communityId: UUID(),
        title: "하루 10분 나를 돌보기",
        onBack: {},
        onSaved: {}
    )
}
