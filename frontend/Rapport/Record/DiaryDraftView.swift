//
//  DiaryDraftView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI

// MARK: - 일기 데이터 모델

struct DiaryDraft: Codable {

    static let pendingKey =
        "rapport.diary.pendingDraft"

    var title: String
    var emotions: String
    var events: String
    var thoughts: String
    var nextAction: String
}

// MARK: - 일기 알림 종류

private enum DiaryScreenAlert: String, Identifiable {
    case saved
    case deleteConfirmation
    case saveFailed

    var id: String { rawValue }
}

// MARK: - C9 첫 기록 안내 / C10 기록 수정

struct DiaryDraftView: View {

    @Binding var selectedTab: AppTab

    // 목록에서 선택한 일기의 ID
    var entryID: UUID? = nil

    // 직접 감정 기록을 작성하는 경우
    var isManualEntry: Bool = false

    // 기록 목록으로 돌아가는 동작
    var onClose: (() -> Void)? = nil

    @AppStorage("rapport.diary.hasCompletedFirstDraft")
    private var hasCompletedFirstDraft = false

    @State private var editingEntryID: UUID?

    // MARK: - 입력 상태

    @State private var title = ""
    @State private var emotions = ""
    @State private var events = ""
    @State private var thoughts = ""
    @State private var nextAction = ""

    @State private var activeAlert: DiaryScreenAlert?

    var body: some View {

        VStack(spacing: 0) {

            header

            ScrollView {

                VStack(alignment: .leading, spacing: 0) {

                    Text(
                        isManualEntry
                            ? "오늘의 감정과 있었던 일을 직접 기록해 보세요."
                            : "AI가 대화를 바탕으로 정리한 초안이에요."
                    )
                    .font(.system(size: 13))
                    .foregroundStyle(
                        AppColors.textSecondary
                    )
                    .padding(.top, 19)

                    // MARK: - 안내 영역

                    if isManualEntry {

                        noteBanner("나의 감정 기록")
                            .padding(.top, 26)

                    } else if hasCompletedFirstDraft {

                        // C10 일반 기록
                        noteBanner("내 마음을 정리하는 공간")
                            .padding(.top, 26)

                    } else {

                        // C9 첫 기록
                        VStack(
                            alignment: .leading,
                            spacing: 12
                        ) {

                            Text("처음 사용하는 오늘의 기록")
                                .font(.system(
                                    size: 14,
                                    weight: .semibold
                                ))
                                .foregroundStyle(
                                    AppColors.textPrimary
                                )

                            Text(
                                "래포가 대화를 바탕으로 초안을 작성했어요.\n제목과 감정, 내용은 자유롭게 수정할 수 있어요."
                            )
                            .font(.system(size: 12))
                            .foregroundStyle(
                                AppColors.textSecondary
                            )
                            .fixedSize(
                                horizontal: false,
                                vertical: true
                            )
                        }
                        .padding(17)
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                        .background(
                            Color(
                                red: 1,
                                green: 242.0 / 255,
                                blue: 199.0 / 255
                            )
                        )
                        .clipShape(
                            RoundedRectangle(cornerRadius: 15)
                        )
                        .padding(.top, 30)
                    }

                    // MARK: - 일기 입력 필드

                    diaryField(
                        "제목",
                        text: $title,
                        placeholder: "일기 제목을 입력하세요"
                    )
                    .padding(.top, 20)

                    diaryField(
                        "감정",
                        text: $emotions,
                        placeholder: "오늘 느낀 감정을 입력하세요"
                    )
                    .padding(.top, 16)

                    diaryField(
                        "오늘 있었던 일",
                        text: $events,
                        placeholder: "오늘 있었던 일..."
                    )
                    .padding(.top, 16)

                    diaryField(
                        "정리된 생각",
                        text: $thoughts,
                        placeholder: "대화를 통해 느낀 점을 적어보세요."
                    )
                    .padding(.top, 16)

                    diaryField(
                        "더 나은 내일을 위한 행동",
                        text: $nextAction,
                        placeholder: "내일 시도해 볼 작은 행동"
                    )
                    .padding(.top, 16)

                    // MARK: - 저장

                    PrimaryButton(
                        title: "수정 내용 저장하기"
                    ) {
                        saveDraft()
                    }
                    .padding(.top, 22)

                    // MARK: - 삭제

                    secondaryButton("일기 삭제하기") {
                        activeAlert = .deleteConfirmation
                    }
                    .padding(.top, 10)

                    // MARK: - 기록 목록으로 이동

                    secondaryButton("기록 모음으로 가기") {
                        closeEditor()
                    }
                    .padding(.top, 10)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 36)
            }

            // 기록 목록 위에 열린 경우에는
            // 중복 하단 탭바를 표시하지 않음
            if onClose == nil {

                BottomNavigationBar(
                    selectedTab: $selectedTab
                )
            }
        }
        .background(AppColors.background)

        .onAppear(perform: loadDraft)

        // MARK: - 알림

        .alert(item: $activeAlert) { selectedAlert in

            switch selectedAlert {

            case .saved:

                return Alert(
                    title: Text("저장했어요!"),
                    message: Text(
                        "수정한 일기를 이 기기에 저장했어요."
                    ),
                    dismissButton: .default(Text("확인"))
                )

            case .deleteConfirmation:

                return Alert(
                    title: Text("일기를 삭제할까요?"),
                    message: Text(
                        "저장한 내용은 삭제되며 되돌릴 수 없어요."
                    ),
                    primaryButton: .destructive(
                        Text("삭제하기"),
                        action: deleteDraft
                    ),
                    secondaryButton: .cancel(
                        Text("취소")
                    )
                )

            case .saveFailed:

                return Alert(
                    title: Text("저장하지 못했어요"),
                    message: Text("다시 시도해 주세요."),
                    dismissButton: .default(Text("확인"))
                )
            }
        }
    }

    // MARK: - 상단 헤더

    private var header: some View {

        VStack(spacing: 0) {

            HStack {

                Button(action: closeEditor) {

                    Image(systemName: "chevron.left")
                        .font(.system(
                            size: 18,
                            weight: .medium
                        ))
                        .foregroundStyle(
                            AppColors.textPrimary
                        )
                        .frame(
                            width: 50,
                            height: 54,
                            alignment: .leading
                        )
                }

                Spacer()

                Text("오늘의 기록")
                    .font(.system(
                        size: 21,
                        weight: .semibold
                    ))

                Spacer()

                Color.clear
                    .frame(width: 50, height: 54)
            }
            .padding(.horizontal, 24)

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)
        }
    }

    // MARK: - 안내 배너

    private func noteBanner(
        _ text: String
    ) -> some View {

        Text(text)
            .font(.system(
                size: 12,
                weight: .semibold
            ))
            .foregroundStyle(
                AppColors.textSecondary
            )
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .padding(.horizontal, 15)
            .frame(height: 38)
            .background(
                Color(
                    red: 1,
                    green: 249.0 / 255,
                    blue: 236.0 / 255
                )
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 10)
            )
    }

    // MARK: - 공통 입력 필드

    private func diaryField(
        _ label: String,
        text: Binding<String>,
        placeholder: String
    ) -> some View {

        VStack(
            alignment: .leading,
            spacing: 12
        ) {

            Text(label)
                .font(.system(
                    size: 13,
                    weight: .semibold
                ))
                .foregroundStyle(
                    AppColors.textPrimary
                )

            TextField(
                placeholder,
                text: text,
                axis: .vertical
            )
            .font(.system(size: 14))
            .foregroundStyle(
                AppColors.textPrimary
            )
            .lineLimit(1...4)
            .tint(AppColors.textPrimary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .frame(
            maxWidth: .infinity,
            minHeight: 89,
            alignment: .topLeading
        )
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
    }

    // MARK: - 회색 버튼

    private func secondaryButton(
        _ title: String,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.system(
                    size: 14,
                    weight: .semibold
                ))
                .foregroundStyle(
                    AppColors.textPrimary
                )
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(AppColors.surface)
                .clipShape(
                    RoundedRectangle(cornerRadius: 12)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 기록 목록으로 돌아가기

    private func closeEditor() {

        if let onClose {
            onClose()
        } else {
            selectedTab = .record
        }
    }

    // MARK: - 일기 저장

    private func saveDraft() {

        let draft = DiaryDraft(
            title: title,
            emotions: emotions,
            events: events,
            thoughts: thoughts,
            nextAction: nextAction
        )

        do {

            editingEntryID = try DiaryArchive.save(
                draft,
                editing: editingEntryID
            )

            hasCompletedFirstDraft = true
            activeAlert = .saved

        } catch {

            print(
                "일기 저장 실패: \(error.localizedDescription)"
            )

            activeAlert = .saveFailed
        }
    }

    // MARK: - 저장된 일기 불러오기

    private func loadDraft() {

        editingEntryID = entryID

        // 1. 기존 일기를 선택해서 열었을 때
        if let id = entryID,
           let entry = DiaryArchive.load().first(
                where: { $0.id == id }
           ) {

            apply(entry.draft)
            return
        }

        // 2. AI 대화 종료 직후 생성된 초안
        if !isManualEntry,
           let data = UserDefaults.standard.data(
                forKey: DiaryDraft.pendingKey
           ),
           let draft = try? JSONDecoder().decode(
                DiaryDraft.self,
                from: data
           ) {

            apply(draft)
            return
        }

        // 3. 새로운 감정 기록 작성
        title = ""
        emotions = ""
        events = ""
        thoughts = ""
        nextAction = ""
    }

    // MARK: - 초안 내용을 입력창에 반영

    private func apply(
        _ draft: DiaryDraft
    ) {

        title = draft.title
        emotions = draft.emotions
        events = draft.events
        thoughts = draft.thoughts
        nextAction = draft.nextAction
    }

    // MARK: - 일기 삭제

    private func deleteDraft() {

        if let id = editingEntryID {
            DiaryArchive.delete(id: id)
        }

        UserDefaults.standard.removeObject(
            forKey: DiaryDraft.pendingKey
        )

        editingEntryID = nil

        title = ""
        emotions = ""
        events = ""
        thoughts = ""
        nextAction = ""

        closeEditor()
    }
}

// MARK: - Preview

#Preview {

    @Previewable @State
    var selectedTab: AppTab = .record

    DiaryDraftView(
        selectedTab: $selectedTab
    )
}
