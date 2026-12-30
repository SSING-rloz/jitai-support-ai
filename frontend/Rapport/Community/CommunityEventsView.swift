//
//  CommunityEventsView.swift
//  Rapport
//

import SwiftUI

struct CommunityEventsView: View {
    private enum Tab: String, CaseIterable {
        case upcoming = "다가오는 일정"
        case past = "지난 일정"
        case mine = "내 일정"
    }

    @EnvironmentObject private var store: BoardGroupStore
    let communityId: UUID
    let onBack: () -> Void

    @State private var tab: Tab = .upcoming
    @State private var events: [CommunityEventResponse] = []
    @State private var selectedEvent: CommunityEventResponse?
    @State private var showEditor = false
    @State private var isLoading = false
    @State private var savedOnly = false
    @State private var error: String?

    var body: some View {
        VStack(spacing: 12) {
            CommunityHeader(title: "일정", onBack: onBack)
            Picker("일정", selection: $tab) {
                ForEach(Tab.allCases, id: \.self) { value in Text(value.rawValue).tag(value) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 20)

            if tab == .mine {
                Toggle("저장한 일정", isOn: $savedOnly).padding(.horizontal, 20)
            }

            if isLoading {
                ProgressView()
            } else if let error {
                Text(error).padding()
                Button("다시 불러오기") { Task { await load() } }
            } else if events.isEmpty {
                ContentUnavailableView("모임 일정이 없어요", systemImage: "calendar")
            }

            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(events) { event in
                        Button { selectedEvent = event } label: { eventRow(event) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
            }
            .refreshable { await load() }
        }
        .background(AppColors.background)
        .safeAreaInset(edge: .bottom) {
            HStack {
                Spacer()
                Button { showEditor = true } label: {
                    Image(systemName: "plus").font(.title2.weight(.semibold)).frame(width: 52, height: 52)
                        .background(AppColors.primary, in: Circle())
                }
                .accessibilityLabel("일정 등록")
                .padding(.trailing, 20)
            }
        }
        .task(id: tab.rawValue + String(savedOnly)) { await load() }
        .sheet(item: $selectedEvent, onDismiss: { Task { await load() } }) { event in
            CommunityEventDetailView(initial: event)
        }
        .sheet(isPresented: $showEditor, onDismiss: { Task { await load() } }) {
            CommunityEventEditor(communityId: communityId, onSaved: {
                tab = .upcoming
                showEditor = false
            })
        }
    }

    private func eventRow(_ event: CommunityEventResponse) -> some View {
        HStack(spacing: 18) {
            Text(event.startsAt.formatted(.dateTime.month().day()))
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 68, height: 65)
                .background(AppColors.primary, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 6) {
                Text(event.title).font(.headline)
                Text(event.startsAt.formatted(date: .abbreviated, time: .shortened))
                if let location = event.location { Text(location) }
            }
            .foregroundStyle(AppColors.textPrimary)
            .font(.subheadline)
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(AppColors.textSecondary)
        }
        .padding(14)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 14))
    }

    private func load() async {
        guard let api = store.api else { return }
        let status = tab == .upcoming ? "upcoming" : (tab == .past ? "past" : nil)
        isLoading = true
        defer { if !Task.isCancelled { isLoading = false } }
        do {
            let items = try await api.events(communityId, status: status, mine: tab == .mine && !savedOnly,
                                             saved: tab == .mine && savedOnly)
            try Task.checkCancellation()
            events = items
            error = nil
        } catch is CancellationError {
            return
        } catch {
            if !Task.isCancelled { self.error = error.localizedDescription }
        }
    }
}

private struct CommunityEventDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: BoardGroupStore
    @State private var event: CommunityEventResponse
    @State private var isSaving = false
    @State private var error: String?

    init(initial: CommunityEventResponse) {
        _event = State(initialValue: initial)
    }

    var body: some View {
        VStack(spacing: 0) {
            CommunityHeader(title: "일정 상세", onBack: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(event.title).font(.title2.bold())
                    Text(event.startsAt.formatted(date: .abbreviated, time: .shortened))
                    if let location = event.location { Text(location) }
                    if let data = CommunityMedia.data(event.imageUrl), let image = UIImage(data: data) {
                        Image(uiImage: image).resizable().scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    Text(event.description)
                    Button(event.bookmarked ? "저장 취소" : "저장") {
                        update { try await $0.setEventBookmark(event.id, selected: !event.bookmarked) }
                    }
                    .disabled(isSaving)
                    Divider()
                    Text("참석자 \(event.attendees.count)명").font(.headline)
                    ForEach(event.attendees) { attendee in
                        Label(attendee.nickname, systemImage: "person.crop.circle")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            PrimaryButton(title: event.isAttending ? "참여 취소" : "참여하기") {
                update { try await $0.setEventAttendance(event.id, selected: !event.isAttending) }
            }
            .disabled(isSaving || (!event.isAttending && event.endsAt < .now))
            .padding(20)
        }
        .background(AppColors.background)
        .task { await reload() }
        .alert("모임 일정", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) { Button("확인", role: .cancel) {} } message: { Text(error ?? "") }
    }

    private func reload() async {
        guard let api = store.api else { return }
        do { event = try await api.event(event.id) }
        catch is CancellationError { return }
        catch { self.error = error.localizedDescription }
    }

    private func update(_ action: @escaping (CommunityAPIClient) async throws -> Void) {
        guard let api = store.api, !isSaving else { return }
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                try await action(api)
                await reload()
            } catch { self.error = error.localizedDescription }
        }
    }
}

private struct CommunityEventEditor: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: BoardGroupStore
    let communityId: UUID
    let onSaved: () -> Void
    @State private var title = ""
    @State private var description = ""
    @State private var location = ""
    @State private var start = Date.now.addingTimeInterval(3600)
    @State private var end = Date.now.addingTimeInterval(7200)
    @State private var image: Data?
    @State private var existing: String?
    @State private var isLoadingPhoto = false
    @State private var error: String?
    @State private var isSaving = false

    var body: some View {
        VStack(spacing: 0) {
            CommunityHeader(title: "일정 등록", onBack: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TextField("제목을 입력하세요", text: $title)
                    DatePicker("시작", selection: $start)
                    DatePicker("종료", selection: $end, in: start...)
                    TextField("장소를 입력하세요", text: $location)
                    TextField("설명을 입력하세요", text: $description, axis: .vertical)
                        .lineLimit(3...7)
                    PhotoAttachmentField(imageData: $image, existingReference: $existing,
                                         isLoading: $isLoadingPhoto, errorMessage: $error)
                }
                .textFieldStyle(.roundedBorder)
                .padding(20)
            }
            PrimaryButton(title: "등록하기", action: save)
                .disabled(isSaving || isLoadingPhoto || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                          || description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || end < start)
                .padding(20)
        }
        .background(AppColors.background)
        .onChange(of: start) { _, value in if end < value { end = value } }
        .alert("일정 등록", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) { Button("확인", role: .cancel) {} } message: { Text(error ?? "") }
    }

    private func save() {
        guard let api = store.api, !isSaving else { return }
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                let input = CommunityEventRequest(
                    title: title, description: description, location: location.isEmpty ? nil : location,
                    imageUrl: CommunityMedia.reference(image), startsAt: start, endsAt: end
                )
                _ = try await api.createEvent(input, communityId: communityId)
                onSaved()
            } catch { self.error = error.localizedDescription }
        }
    }
}
