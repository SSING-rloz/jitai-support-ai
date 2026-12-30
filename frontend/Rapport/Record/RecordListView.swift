//
//  RecordListView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI

// MARK: - 저장된 일기 한 건

struct DiaryEntry: Identifiable, Codable {
    var id: UUID
    var savedAt: Date
    var draft: DiaryDraft
}

// MARK: - 일기 목록 저장소

enum DiaryArchive {

    private static let entriesKey =
        "rapport.diary.entries.v1"

    private static let previousKey =
        "rapport.diary.savedDraft"

    static func load() -> [DiaryEntry] {

        let defaults = UserDefaults.standard

        // 여러 일기를 저장한 목록 불러오기
        if let data = defaults.data(forKey: entriesKey),
           let entries = try? JSONDecoder().decode(
                [DiaryEntry].self,
                from: data
           ) {
            return entries.sorted {
                $0.savedAt > $1.savedAt
            }
        }

        // 기존 버전에서 저장한 일기 1개를 목록으로 이전
        if let data = defaults.data(forKey: previousKey),
           let oldDraft = try? JSONDecoder().decode(
                DiaryDraft.self,
                from: data
           ) {

            let entry = DiaryEntry(
                id: UUID(),
                savedAt: Date(),
                draft: oldDraft
            )

            if let encoded = try? JSONEncoder().encode(
                [entry]
            ) {
                defaults.set(
                    encoded,
                    forKey: entriesKey
                )

                defaults.removeObject(
                    forKey: previousKey
                )
            }

            return [entry]
        }

        return []
    }

    // 일기 새로 저장하거나 기존 일기 수정
    @discardableResult
    static func save(
        _ draft: DiaryDraft,
        editing id: UUID?
    ) throws -> UUID {

        var entries = load()
        let resultID: UUID

        if let id,
           let index = entries.firstIndex(
                where: { $0.id == id }
           ) {

            // 기존 일기 수정
            entries[index].draft = draft
            resultID = id

        } else {

            // 새 일기 추가
            resultID = UUID()

            entries.append(
                DiaryEntry(
                    id: resultID,
                    savedAt: Date(),
                    draft: draft
                )
            )
        }

        let data = try JSONEncoder().encode(entries)

        UserDefaults.standard.set(
            data,
            forKey: entriesKey
        )

        // 대화 종료 후 생성했던 임시 초안 삭제
        UserDefaults.standard.removeObject(
            forKey: DiaryDraft.pendingKey
        )

        return resultID
    }

    // 저장된 일기 삭제
    static func delete(id: UUID) {

        var entries = load()

        entries.removeAll {
            $0.id == id
        }

        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(
                data,
                forKey: entriesKey
            )
        }
    }
}

// MARK: - 기록 모음 화면

struct RecordListView: View {

    @Binding var selectedTab: AppTab

    @State private var entries: [DiaryEntry] = []

    @State private var showRecordMenu = false
    @State private var showDiaryEditor = false

    @State private var editingEntryID: UUID?
    @State private var isManualEntry = false

    @State private var showComingSoon = false
    @State private var selectedRecordKind = ""

    @State private var hasAutoOpenedPending = false

    var body: some View {

        VStack(spacing: 0) {

            header

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)

            ScrollView {

                VStack(
                    alignment: .leading,
                    spacing: 18
                ) {

                    Text("나의 기록")
                        .font(.system(
                            size: 24,
                            weight: .semibold
                        ))

                    Text("하루하루의 마음을 모아 볼 수 있어요.")
                        .font(.system(size: 13))
                        .foregroundStyle(
                            AppColors.textSecondary
                        )

                    if entries.isEmpty {

                        emptyState
                            .padding(.top, 42)

                    } else {

                        ForEach(entries) { entry in

                            Button {

                                editingEntryID = entry.id
                                isManualEntry = false
                                showDiaryEditor = true

                            } label: {

                                entryCard(entry)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 30)
                .padding(.bottom, 36)
            }

            BottomNavigationBar(
                selectedTab: $selectedTab
            )
        }
        .background(AppColors.background)

        // B3 기록 추가 메뉴
        .overlay(alignment: .bottomTrailing) {

            if showRecordMenu {

                ZStack(alignment: .bottomTrailing) {

                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            showRecordMenu = false
                        }

                    recordMenu
                        .padding(.trailing, 24)
                        .padding(.bottom, 76)
                }
            }
        }

        // 기록 목록 새로고침
        .onAppear {

            reloadEntries()

            // 대화 종료 직후라면 일기 초안 자동 표시
            if !hasAutoOpenedPending,
               UserDefaults.standard.data(
                    forKey: DiaryDraft.pendingKey
               ) != nil {

                hasAutoOpenedPending = true
                editingEntryID = nil
                isManualEntry = false
                showDiaryEditor = true
            }
        }

        // C9/C10 일기 화면 열기
        .fullScreenCover(
            isPresented: $showDiaryEditor,
            onDismiss: reloadEntries
        ) {

            DiaryDraftView(
                selectedTab: $selectedTab,
                entryID: editingEntryID,
                isManualEntry: isManualEntry,
                onClose: {
                    showDiaryEditor = false
                }
            )
        }

        .alert(
            "준비 중인 기능이에요",
            isPresented: $showComingSoon
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(
                "\(selectedRecordKind) 화면은 다음 단계에서 연결할 예정이에요."
            )
        }
    }

    // MARK: - 상단 헤더

    private var header: some View {

        HStack {

            Button {
                selectedTab = .home
            } label: {

                Image(systemName: "chevron.left")
                    .font(.system(size: 18))
                    .foregroundStyle(
                        AppColors.textPrimary
                    )
                    .frame(
                        width: 48,
                        height: 54,
                        alignment: .leading
                    )
            }

            Spacer()

            Text("기록 모음")
                .font(.system(
                    size: 20,
                    weight: .semibold
                ))

            Spacer()

            // B3 기록 추가 메뉴 버튼
            Button {

                withAnimation {
                    showRecordMenu.toggle()
                }

            } label: {

                Image(systemName: "plus")
                    .font(.system(
                        size: 22,
                        weight: .medium
                    ))
                    .foregroundStyle(
                        AppColors.textPrimary
                    )
                    .frame(
                        width: 48,
                        height: 54,
                        alignment: .trailing
                    )
            }
            .accessibilityLabel("기록 추가하기")
        }
        .padding(.horizontal, 24)
    }

    // MARK: - 기록이 없을 때

    private var emptyState: some View {

        VStack(spacing: 14) {

            Image(systemName: "book.closed")
                .font(.system(size: 36))
                .foregroundStyle(
                    AppColors.textSecondary
                )

            Text("아직 저장된 기록이 없어요")
                .font(.system(
                    size: 17,
                    weight: .semibold
                ))

            Text(
                "래포와 대화를 마치거나\n오른쪽 위 + 버튼으로 기록을 추가해 보세요."
            )
            .font(.system(size: 13))
            .multilineTextAlignment(.center)
            .foregroundStyle(
                AppColors.textSecondary
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 45)
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }

    // MARK: - 저장된 일기 카드

    private func entryCard(
        _ entry: DiaryEntry
    ) -> some View {

        VStack(
            alignment: .leading,
            spacing: 12
        ) {

            Text(
                entry.savedAt.formatted(
                    .dateTime
                        .year()
                        .month()
                        .day()
                        .locale(
                            Locale(identifier: "ko_KR")
                        )
                )
            )
            .font(.system(size: 12))
            .foregroundStyle(
                AppColors.textSecondary
            )

            HStack {

                Text(
                    entry.draft.title.isEmpty
                        ? "제목 없는 일기"
                        : entry.draft.title
                )
                .font(.system(
                    size: 17,
                    weight: .semibold
                ))
                .foregroundStyle(
                    AppColors.textPrimary
                )
                .lineLimit(2)

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .foregroundStyle(
                        AppColors.textSecondary
                    )
            }

            if !entry.draft.emotions.isEmpty {

                Text(entry.draft.emotions)
                    .font(.system(size: 13))
                    .foregroundStyle(
                        AppColors.textSecondary
                    )
                    .lineLimit(1)
            }

            if !entry.draft.events.isEmpty {

                Text(entry.draft.events)
                    .font(.system(size: 13))
                    .foregroundStyle(
                        AppColors.textSecondary
                    )
                    .lineLimit(2)
            }
        }
        .padding(18)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }

    // MARK: - B3 기록 추가하기 메뉴

    private var recordMenu: some View {

        VStack(
            alignment: .leading,
            spacing: 6
        ) {

            Text("기록 추가하기")
                .font(.system(
                    size: 13,
                    weight: .semibold
                ))
                .padding(.horizontal, 7)
                .padding(.bottom, 4)

            recordMenuRow(
                "감정 기록",
                icon: "heart",
                highlighted: true
            )

            recordMenuRow(
                "건강 기록",
                icon: "heart.text.square"
            )

            recordMenuRow(
                "순간 기록",
                icon: "plus"
            )
        }
        .padding(12)
        .frame(width: 223)
        .background(Color.white)
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(
                    AppColors.border,
                    lineWidth: 1
                )
        }
        .shadow(
            color: .black.opacity(0.10),
            radius: 12,
            x: 0,
            y: 4
        )
    }

    // MARK: - 기록 메뉴 항목

    private func recordMenuRow(
        _ title: String,
        icon: String,
        highlighted: Bool = false
    ) -> some View {

        Button {

            showRecordMenu = false

            if title == "감정 기록" {

                editingEntryID = nil
                isManualEntry = true
                showDiaryEditor = true

            } else {

                selectedRecordKind = title
                showComingSoon = true
            }

        } label: {

            HStack(spacing: 10) {

                Image(systemName: icon)
                    .font(.system(size: 14))
                    .frame(width: 18)

                Text(title)
                    .font(.system(
                        size: 12,
                        weight: highlighted
                            ? .semibold
                            : .medium
                    ))

                Spacer()
            }
            .foregroundStyle(AppColors.textPrimary)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(
                highlighted
                    ? Color(
                        red: 1,
                        green: 244.0 / 255,
                        blue: 207.0 / 255
                    )
                    : AppColors.surface
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 9)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 저장 목록 다시 불러오기

    private func reloadEntries() {
        entries = DiaryArchive.load()
    }
}

#Preview {
    @Previewable @State
    var selectedTab: AppTab = .record

    RecordListView(
        selectedTab: $selectedTab
    )
}
