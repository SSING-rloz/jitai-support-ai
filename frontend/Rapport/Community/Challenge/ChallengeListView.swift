//
//  ChallengeListView.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import SwiftUI

// MARK: - J18 / J23 / J24 / J25 챌린지 목록 탭

private enum ChallengeListTab: String, CaseIterable, Identifiable {
    case ongoing = "진행 중"
    case upcoming = "시작 예정"
    case finished = "종료"
    case mine = "내 챌린지"

    var id: String { rawValue }
}

// MARK: - 챌린지 목록 데이터

private struct J18ChallengeItem: Identifiable {
    var id: String { remoteId?.uuidString ?? title }
    var remoteId: UUID? = nil

    let title: String
    let period: String
    let participantText: String
    let category: ChallengeListTab

    // J26에서 작성한 정보
    var introduction: String? = nil
    var method: String? = nil
}

// MARK: - 이동할 화면

private enum ChallengeListDestination: Identifiable {
    case detail(J18ChallengeItem)
    case progress(J18ChallengeItem)

    var id: String {
        switch self {
        case .detail(let item):
            return "detail-\(item.id)"

        case .progress(let item):
            return "progress-\(item.id)"
        }
    }
}

// MARK: - 챌린지 목록 화면

struct ChallengeListView: View {

    let communityId: UUID
    var api: CommunityAPIClient? = nil
    let onBack: () -> Void

    @State private var remoteChallenges: [CommunityChallengeResponse] = []
    @State private var loadError: String?
    @State private var selectedTab: ChallengeListTab = .ongoing
    @State private var finishedJoinedOnly = false

    @State private var destination: ChallengeListDestination?
    @State private var showCreate = false

    // J26에서 생성한 챌린지
    @State private var createdChallenges: [CreatedChallenge] = []
    // J20 참여 상태
    @State private var activeTitles: Set<String> = []
    @State private var participatedTitles: Set<String> = []

    // J22 달성 일수
    @State private var achievedDays: [String: Int] = [:]

    // MARK: - J18 진행 중 챌린지 (기존 데이터 유지)

    private let ongoing: [J18ChallengeItem] = [
        .init(
            title: "하루 10분 나를 돌보기",
            period: "2026.10.1 ~ 2026.10.14",
            participantText: "24명 참여 중",
            category: .ongoing
        ),
        .init(
            title: "7일 감사일기",
            period: "2026.10.5 ~ 2026.10.19",
            participantText: "18명 참여 중",
            category: .ongoing
        ),
        .init(
            title: "매일 20분 산책하기",
            period: "2026.10.8 ~ 2026.10.22",
            participantText: "32명 참여 중",
            category: .ongoing
        ),
        .init(
            title: "나를 위한 따뜻한 한마디",
            period: "2026.10.10 ~ 2026.10.24",
            participantText: "15명 참여 중",
            category: .ongoing
        )
    ]

    // MARK: - J23 시작 예정 챌린지

    private let upcoming: [J18ChallengeItem] = [
        .init(
            title: "수면 습관 함께 만들기",
            period: "2026.10.15 ~ 2026.10.28",
            participantText: "12명 준비 중",
            category: .upcoming
        ),
        .init(
            title: "매일 20분 걷기",
            period: "2026.10.18 ~ 2026.10.31",
            participantText: "8명 준비 중",
            category: .upcoming
        ),
        .init(
            title: "하루 한 줄 기록하기",
            period: "2026.10.20 ~ 2026.11.2",
            participantText: "15명 준비 중",
            category: .upcoming
        ),
        .init(
            title: "아침 루틴 만들기",
            period: "2026.10.25 ~ 2026.11.7",
            participantText: "6명 준비 중",
            category: .upcoming
        )
    ]

    // MARK: - J24 종료 챌린지

    private let finished: [J18ChallengeItem] = [
        .init(
            title: "하루 10분 독서",
            period: "2026.9.1 ~ 2026.9.14",
            participantText: "18명 참여",
            category: .finished
        ),
        .init(
            title: "마음 산책 챌린지",
            period: "2026.9.15 ~ 2026.9.28",
            participantText: "12명 참여",
            category: .finished
        ),
        .init(
            title: "물 마시는 습관",
            period: "2026.8.10 ~ 2026.8.23",
            participantText: "23명 참여",
            category: .finished
        ),
        .init(
            title: "매일 감사 한 줄",
            period: "2026.8.1 ~ 2026.8.14",
            participantText: "11명 참여",
            category: .finished
        )
    ]



    // MARK: - J26 생성 챌린지의 날짜별 상태

    private var createdItems: [J18ChallengeItem] {

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        return createdChallenges.map { entry in

            let start = calendar.startOfDay(
                for: entry.startDate
            )

            let end = calendar.startOfDay(
                for: entry.endDate
            )

            let category: ChallengeListTab

            if end < today {
                category = .finished
            } else if start > today {
                category = .upcoming
            } else {
                category = .ongoing
            }

            let participantText: String

            switch category {

            case .ongoing:
                participantText = "1명 참여 중"

            case .upcoming:
                participantText = "1명 준비 중"

            case .finished:
                participantText = "1명 참여"

            case .mine:
                participantText = "1명 참여 중"
            }

            return J18ChallengeItem(
                title: entry.title,
                period: entry.periodText,
                participantText: participantText,
                category: category,
                introduction: entry.introduction,
                method: entry.method
            )
        }
    }

    // 기존 피그마 챌린지 + 직접 생성한 챌린지

    private var allChallenges: [J18ChallengeItem] {
        guard api != nil else { return ongoing + upcoming + finished + createdItems }
        let today = CommunityDay.text(.now)
        return remoteChallenges.map { item in
            let tab: ChallengeListTab = item.endDate < today ? .finished : (item.startDate > today ? .upcoming : .ongoing)
            return J18ChallengeItem(
                remoteId: item.id, title: item.title,
                period: "\(item.startDate) ~ \(item.endDate)", participantText: "\(item.participantCount)명 참여",
                category: tab, introduction: item.description, method: item.verificationType
            )
        }
    }


    // MARK: - 선택한 탭에 따른 목록

    private var visibleChallenges: [J18ChallengeItem] {

        if api != nil, selectedTab != .mine {
            return allChallenges.filter {
                $0.category == selectedTab && (!finishedJoinedOnly || selectedTab != .finished || participatedTitles.contains($0.title))
            }
        }

        switch selectedTab {

        case .ongoing:
            return ongoing + createdItems.filter {
                $0.category == .ongoing
            }

        case .upcoming:
            return upcoming + createdItems.filter {
                $0.category == .upcoming
            }

        case .finished:

            let items = finished + createdItems.filter {
                $0.category == .finished
            }

            if finishedJoinedOnly {
                return items.filter {
                    participatedTitles.contains($0.title)
                }
            }

            return items

        case .mine:
            return allChallenges.filter { item in

                activeTitles.contains(item.title)

                || (
                    item.category == .finished
                    && participatedTitles.contains(item.title)
                )
            }
        }
    }

    // MARK: - 화면

    var body: some View {

        VStack(spacing: 0) {

            header

            // J18 / J23 / J24 / J25 공통 탭
            tabBar
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 12)

            // J24: 종료 챌린지 필터
            if selectedTab == .finished {

                finishedFilter
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)

            } else if selectedTab == .upcoming
                        || selectedTab == .mine {

                Text(
                    selectedTab == .upcoming
                        ? "곧 시작하는 챌린지"
                        : "내가 참여한 챌린지"
                )
                .font(.system(
                    size: 13,
                    weight: .medium
                ))
                .foregroundStyle(AppColors.textSecondary)
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }

            // MARK: - 챌린지 카드 목록

            ScrollView {

                LazyVStack(
                    spacing: selectedTab == .ongoing ? 11 : 16
                ) {

                    if visibleChallenges.isEmpty {

                        emptyState

                    } else {

                        ForEach(visibleChallenges) { item in
                            challengeCard(item)
                        }
                    }
                }
                .padding(
                    .horizontal,
                    selectedTab == .ongoing ? 20 : 24
                )
                .padding(.top, selectedTab == .ongoing ? 0 : 4)
                .padding(.bottom, 95)
            }


            // MARK: - J26 챌린지 만들기 버튼
            // 모든 탭에서 노란색 + 버튼 표시

            .overlay(alignment: .bottomTrailing) {

                Button {

                    // J26 챌린지 만들기 화면 열기
                    showCreate = true

                } label: {

                    Image(systemName: "plus")
                        .font(.system(
                            size: 28,
                            weight: .medium
                        ))
                        .foregroundStyle(AppColors.textPrimary)
                        .frame(width: 62, height: 62)
                        .background(AppColors.primary)
                        .clipShape(Circle())
                        .shadow(
                            color: .black.opacity(0.08),
                            radius: 6,
                            y: 3
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("챌린지 만들기")
                .padding(.trailing, 25)
                .padding(.bottom, 28)
            }

        }
        .background(AppColors.background)

        // 참여 상태 및 달성 현황 다시 불러오기
        .onAppear(perform: reloadParticipation)
        .alert("챌린지", isPresented: Binding(
            get: { loadError != nil }, set: { if !$0 { loadError = nil } }
        )) { Button("확인", role: .cancel) {} } message: { Text(loadError ?? "") }


        // MARK: - J19 / J21 화면 이동

        .fullScreenCover(
            item: $destination,
            onDismiss: reloadParticipation
        ) { route in

            switch route {

            case .detail(let item):

                ChallengeDetailView(
                    communityId: communityId,
                    title: item.title,
                    period: item.period,
                    participantText: item.participantText,
                    onBack: {
                        destination = nil
                    },
                    customIntroduction: item.introduction,
                    customMethod: item.method,
                    api: api, challengeId: item.remoteId
                )

            case .progress(let item):

                ChallengeProgressView(
                    communityId: communityId,
                    title: item.title,
                    period: item.period,
                    participantText: item.participantText,
                    onBack: {
                        destination = nil
                    },
                    api: api, challengeId: item.remoteId
                )
            }
        }

        // MARK: - J26 챌린지 만들기 연결

        .fullScreenCover(
            isPresented: $showCreate,
            onDismiss: reloadParticipation
        ) {

            ChallengeCreateView(
                communityId: communityId,
                existingTitles: allChallenges.map(\.title),
                onBack: {
                    showCreate = false
                },
                onCreated: {

                    // 생성 후 내 챌린지 탭으로 이동
                    reloadParticipation()
                    selectedTab = .mine
                    showCreate = false
                },
                api: api
            )
        }
    }

    // MARK: - 상단 헤더

    private var header: some View {

        VStack(spacing: 0) {

            HStack(spacing: 0) {

                Button(action: onBack) {

                    Image(systemName: "chevron.left")
                        .font(.system(
                            size: 19,
                            weight: .medium
                        ))
                        .frame(
                            width: 44,
                            height: 44,
                            alignment: .leading
                        )
                }
                .accessibilityLabel("뒤로가기")

                Spacer()

                Text("챌린지")
                    .font(.system(
                        size: 22,
                        weight: .semibold
                    ))

                Spacer()

                // 상단 제목의 중앙 정렬을 위한 빈 공간
                Color.clear
                    .frame(width: 44, height: 44)
            }
            .foregroundStyle(AppColors.textPrimary)
            .padding(.horizontal, 20)
            .padding(.top, 12)

            if selectedTab == .ongoing {

                // 기존 J18 안내 문구 유지
                Text("함께하는 작은 변화를 시작해요")
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 6)

            } else {

                Rectangle()
                    .fill(AppColors.border)
                    .frame(height: 1)
                    .padding(.top, 12)
            }
        }
    }

    // MARK: - 네 개 탭

    private var tabBar: some View {

        HStack(spacing: 6) {

            ForEach(ChallengeListTab.allCases) { tab in

                Button {

                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }

                } label: {

                    Text(tab.rawValue)
                        .font(.system(
                            size: 12,
                            weight: selectedTab == tab
                                ? .semibold
                                : .medium
                        ))
                        .foregroundStyle(
                            selectedTab == tab
                                ? AppColors.textPrimary
                                : AppColors.textSecondary
                        )
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .frame(height: 37)
                        .background(
                            selectedTab == tab
                                ? AppColors.primary
                                : AppColors.surface
                        )
                        .clipShape(
                            RoundedRectangle(cornerRadius: 10)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - J24 종료 챌린지 필터

    private var finishedFilter: some View {

        HStack(spacing: 8) {

            filterButton(
                "전체",
                selected: !finishedJoinedOnly
            ) {
                finishedJoinedOnly = false
            }

            filterButton(
                "내가 참여했던 챌린지",
                selected: finishedJoinedOnly
            ) {
                finishedJoinedOnly = true
            }
        }
    }

    private func filterButton(
        _ title: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text(title)
                .font(.system(
                    size: 12,
                    weight: selected
                        ? .semibold
                        : .medium
                ))
                .foregroundStyle(
                    selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary
                )
                .frame(maxWidth: .infinity)
                .frame(height: 37)
                .background(
                    selected
                        ? AppColors.primary
                        : AppColors.surface
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 10)
                )
        }
        .buttonStyle(.plain)
    }


    // MARK: - 챌린지 공통 카드
    // J18, J23, J24, J25 동일한 디자인 사용

    private func challengeCard(
        _ item: J18ChallengeItem
    ) -> some View {

        Button {

            // 내 챌린지에서 참여 중인 항목 선택
            if selectedTab == .mine
                && activeTitles.contains(item.title) {

                // J21 진행 현황으로 이동
                destination = .progress(item)

            } else {

                // J19 챌린지 상세로 이동
                destination = .detail(item)
            }

        } label: {

            VStack(
                alignment: .leading,
                spacing: 9
            ) {

                // 챌린지 제목
                Text(item.title)
                    .font(.system(
                        size: 16,
                        weight: .semibold
                    ))
                    .foregroundStyle(
                        AppColors.textPrimary
                    )

                // 챌린지 기간
                Text(
                    selectedTab == .ongoing
                        ? item.period
                        : shortPeriod(item.period)
                )
                .font(.system(size: 13))
                .foregroundStyle(
                    AppColors.textSecondary
                )

                // 참여 인원 또는 내 달성 현황
                Text(
                    selectedTab == .mine
                        ? cardStatus(item)
                        : item.participantText
                )
                .font(.system(size: 12))
                .foregroundStyle(
                    AppColors.textSecondary
                )
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .padding(16)
            .background(AppColors.background)
            .clipShape(
                RoundedRectangle(cornerRadius: 16)
            )
            .overlay {

                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        AppColors.border,
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
    }


    // MARK: - J25 참여 상태와 실제 달성 일수

    private func cardStatus(
        _ item: J18ChallengeItem
    ) -> String {

        guard selectedTab == .mine else {
            return item.participantText
        }

        let result = achievedDays[item.title, default: 0]

        let label: String

        switch item.category {

        case .ongoing:
            label = "참여 중"

        case .upcoming:
            label = "시작 예정"

        case .finished:
            label = "완료"

        case .mine:
            label = "참여 중"
        }

        return "\(label) · \(result)일 달성"
    }

    // MARK: - 날짜 표시 변환

    // 2026.10.15 → 10월 15일

    private func shortPeriod(
        _ period: String
    ) -> String {

        let parts = period.components(
            separatedBy: " ~ "
        )

        let converted = parts.map { component -> String in

            let date = component.split(separator: ".")

            guard date.count == 3,
                  let month = Int(date[1]),
                  let day = Int(date[2]) else {

                return component
            }

            return "\(month)월 \(day)일"
        }

        return converted.joined(separator: " ~ ")
    }

    // MARK: - 기록이 없을 때 안내

    private var emptyState: some View {

        VStack(spacing: 12) {

            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 34))
                .foregroundStyle(
                    AppColors.textSecondary
                )

            Text(
                selectedTab == .mine
                    ? "아직 참여한 챌린지가 없어요"
                    : "참여했던 종료 챌린지가 없어요"
            )
            .font(.system(
                size: 15,
                weight: .semibold
            ))

            if selectedTab == .mine {

                Button("진행 중 챌린지 둘러보기") {
                    selectedTab = .ongoing
                }
                .font(.system(
                    size: 13,
                    weight: .medium
                ))
                .foregroundStyle(
                    AppColors.textPrimary
                )
                .padding(12)
                .background(AppColors.primary)
                .clipShape(
                    RoundedRectangle(cornerRadius: 10)
                )
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 65)
    }

    // MARK: - J20, J22 데이터 연결

    private func reloadRemote() async {
        guard let api else { return }
        do {
            let items = try await api.challenges(in: communityId)
            try Task.checkCancellation()
            remoteChallenges = items
            activeTitles = Set(items.filter(\.isActive).map(\.title))
            participatedTitles = Set(items.filter(\.hasParticipated).map(\.title))
            var progress: [String: Int] = [:]
            for item in items where item.isActive || item.hasParticipated {
                progress[item.title] = try await api.challengeProgress(item.id).completedCount
            }
            achievedDays = progress
        } catch is CancellationError {
            return
        } catch {
            loadError = error.localizedDescription
        }
    }

    private func reloadParticipation() {
        if api != nil {
            Task { await reloadRemote() }
            return
        }

        createdChallenges = CreatedChallengeStore.load(
            communityId: communityId
        )

        // 현재 참여 중인 챌린지 목록
        activeTitles = Set(
            allChallenges.filter {

                ChallengeParticipationStore.isJoined(
                    communityId: communityId,
                    title: $0.title
                )

            }.map(\.title)
        )

        // 과거 참여했던 챌린지 목록
        participatedTitles = Set(
            allChallenges.filter {

                ChallengeParticipationStore.hasParticipated(
                    communityId: communityId,
                    title: $0.title
                )

            }.map(\.title)
        )

        // 챌린지별 J22 성공 인증 횟수
        achievedDays = Dictionary(
            uniqueKeysWithValues: allChallenges.map { item in

                let count = ChallengeCheckInStore.records(
                    communityId: communityId,
                    title: item.title
                )
                .filter(\.achieved)
                .count

                return (item.title, count)
            }
        )
    }
}

// MARK: - Preview

#Preview {

    ChallengeListView(
        communityId: UUID(),
        onBack: {}
    )
}
