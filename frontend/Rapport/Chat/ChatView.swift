//
//  ChatView.swift.swift
//  Rapport
//
//  Created by yena on 12/15/26.
//


import SwiftUI

// MARK: - 대화 메시지 모델

private struct ConversationMessage: Identifiable {
    let id = UUID()
    let text: String
    let isFromUser: Bool
}

// MARK: - 제안하는 목표 종류

private enum ProposedGoal: String, Identifiable {
    case bedtimePhone
    case sleep
    case emotional

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bedtimePhone:
            return "자기 전 10분 동안\n휴대폰 내려놓기"
        case .sleep:
            return "수면 시간을\n조금 더 확보해 보기"
        case .emotional:
            return "하루 10분,\n나를 위한 시간"
        }
    }

    var reply: String {
        switch self {
        case .bedtimePhone, .emotional:
            return "오늘부터 실천 가능한 목표를\n설정해볼까?"
        case .sleep:
            return "이번 주는 수면 시간을 조금 더\n확보하는 목표를 세워볼까?"
        }
    }
}

// MARK: - C1 AI 대화 화면

struct ChatView: View {
    @Binding var selectedTab: AppTab

    @State private var messageText = ""
    @State private var showVoiceAlert = false
    
    // 이번 대화에서 사용자가 실제 입력한 메시지
    @State private var sessionUserMessages: [String] = []

    // 대화 내용 없이 종료한 경우 안내
    @State private var showEmptyConversationAlert = false

    // C2~C4: 호흡 제안 및 호흡 활동
    @State private var showBreathingSuggestion = false
    @State private var showBreathingExercise = false

    // C5~C8: 목표 제안 및 목표 설정 화면
    @State private var showGoalSuggestion = false
    @State private var suggestedGoal: ProposedGoal = .bedtimePhone
    @State private var presentedGoal: ProposedGoal?

    // 피그마 시연용 대화 데이터
    @State private var messages: [ConversationMessage] = [
        ConversationMessage(
            text: "안녕,\n오늘 하루는 어땠어?",
            isFromUser: false
        ),
        ConversationMessage(
            text: "오늘 팀플 때문에 너무 짜증 났어.",
            isFromUser: true
        ),
        ConversationMessage(
            text: """
            혼자 책임지고 있다는 느낌이 들어서
            더 답답했을 것 같아.
            오늘 네가 맡게 된 일이 많았어?
            """,
            isFromUser: false
        )
    ]

    private var canSend: Bool {
        !messageText.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {

            // MARK: 상단 헤더

            HStack {
                Button {
                    selectedTab = .home
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(AppColors.textPrimary)
                        .frame(
                            width: 60,
                            height: 48,
                            alignment: .leading
                        )
                }

                Spacer()

                Text("래포와 대화")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)

                Spacer()

                Button("대화 종료") {
                    finishConversation()
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
                .frame(
                    width: 60,
                    height: 48,
                    alignment: .trailing
                )
            }
            .padding(.horizontal, 24)

            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)

            // MARK: 대화 내용

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {

                        Text("오늘의 대화")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(AppColors.textSecondary)
                            .padding(.bottom, 12)

                        ForEach(messages) { message in
                            messageBubble(message)
                                .id(message.id)
                                .padding(.bottom, 26)
                        }

                        // C2: 호흡 제안 카드
                        if showBreathingSuggestion {
                            breathingSuggestionCard
                                .id("breathing-card")
                                .padding(.top, 6)
                                .padding(.bottom, 20)
                                .transition(.opacity)
                        }

                        // C5: 목표 제안 카드
                        if showGoalSuggestion {
                            goalSuggestionCard
                                .id("goal-card")
                                .padding(.top, 6)
                                .padding(.bottom, 20)
                                .transition(.opacity)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 20)
                }
                .defaultScrollAnchor(.top)

                .onChange(of: messages.count) { _, _ in
                    withAnimation {
                        if showGoalSuggestion {
                            proxy.scrollTo(
                                "goal-card",
                                anchor: .bottom
                            )
                        } else if showBreathingSuggestion {
                            proxy.scrollTo(
                                "breathing-card",
                                anchor: .bottom
                            )
                        } else if let lastMessage = messages.last {
                            proxy.scrollTo(
                                lastMessage.id,
                                anchor: .bottom
                            )
                        }
                    }
                }

                .onChange(of: showBreathingSuggestion) {
                    _, isShowing in

                    if isShowing {
                        withAnimation {
                            proxy.scrollTo(
                                "breathing-card",
                                anchor: .bottom
                            )
                        }
                    }
                }

                .onChange(of: showGoalSuggestion) {
                    _, isShowing in

                    if isShowing {
                        withAnimation {
                            proxy.scrollTo(
                                "goal-card",
                                anchor: .bottom
                            )
                        }
                    }
                }

                // 같은 카드가 표시된 상태에서
                // 다른 목표로 바뀌는 경우
                .onChange(of: suggestedGoal) { _, _ in
                    if showGoalSuggestion {
                        withAnimation {
                            proxy.scrollTo(
                                "goal-card",
                                anchor: .bottom
                            )
                        }
                    }
                }
            }

            // MARK: 메시지 입력창

            messageInput
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
        }
        .background(AppColors.background)

        .alert(
            "음성 입력",
            isPresented: $showVoiceAlert
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text("음성 입력 기능은 추후 연결할 예정이에요.")
        }
        
        .alert(
            "대화 내용이 없어요",
            isPresented: $showEmptyConversationAlert
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(
                "메시지를 입력한 뒤 대화를 종료하면 오늘의 기록 초안을 만들 수 있어요."
            )
        }

        // C3~C4: 호흡 활동 화면
        .fullScreenCover(
            isPresented: $showBreathingExercise
        ) {
            BreathingExerciseView(
                selectedTab: $selectedTab
            )
        }

        // C5~C8: 목표별 설정 화면
        .fullScreenCover(item: $presentedGoal) { goal in
            switch goal {

            case .bedtimePhone:
                EmotionalGoalSetupView(
                    selectedTab: $selectedTab,
                    isBedtimePhoneGoal: true
                )

            case .sleep:
                // 실제 HealthKit 연결 여부는 아직 확인하지 않음
                HealthGoalSetupView(
                    selectedTab: $selectedTab,
                    isHealthKitConnected: false
                )

            case .emotional:
                EmotionalGoalSetupView(
                    selectedTab: $selectedTab,
                    isBedtimePhoneGoal: false
                )
            }
        }
    }

    // MARK: - 메시지 말풍선

    private func messageBubble(
        _ message: ConversationMessage
    ) -> some View {

        HStack(alignment: .top) {
            if message.isFromUser {
                Spacer(minLength: 48)
            }

            VStack(alignment: .leading, spacing: 8) {
                if !message.isFromUser {
                    Text("래포")
                        .font(.system(
                            size: 12,
                            weight: .semibold
                        ))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Text(message.text)
                    .font(.system(size: 15))
                    .foregroundStyle(AppColors.textPrimary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(
                        message.isFromUser
                            ? Color(
                                red: 1,
                                green: 242.0 / 255,
                                blue: 199.0 / 255
                            )
                            : AppColors.surface
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 16)
                    )
            }

            if !message.isFromUser {
                Spacer(minLength: 48)
            }
        }
    }

    // MARK: - C2 호흡 제안 카드

    private var breathingSuggestionCard: some View {

        VStack(alignment: .leading, spacing: 14) {

            Text("잠깐 마음을 쉬게 해볼까요?")
                .font(.system(
                    size: 14,
                    weight: .semibold
                ))
                .foregroundStyle(AppColors.textPrimary)

            Button {
                showBreathingExercise = true
            } label: {
                HStack(spacing: 8) {
                    Text("1분 호흡하기")
                    Image(systemName: "arrow.right")
                }
                .font(.system(
                    size: 15,
                    weight: .semibold
                ))
                .foregroundStyle(AppColors.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(AppColors.primary)
                .clipShape(
                    RoundedRectangle(cornerRadius: 12)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            Color(
                red: 1,
                green: 249.0 / 255,
                blue: 236.0 / 255
            )
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }

    // MARK: - C5 목표 제안 카드

    private var goalSuggestionCard: some View {

        VStack(alignment: .leading, spacing: 0) {

            Text("래포의 목표 제안")
                .font(.system(
                    size: 12,
                    weight: .semibold
                ))
                .foregroundStyle(AppColors.textSecondary)

            Text(suggestedGoal.title)
                .font(.system(
                    size: 19,
                    weight: .semibold
                ))
                .foregroundStyle(AppColors.textPrimary)
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )
                .padding(.top, 16)

            Button {
                presentedGoal = suggestedGoal
            } label: {
                Text("목표로 추가하기")
                    .font(.system(
                        size: 15,
                        weight: .semibold
                    ))
                    .foregroundStyle(AppColors.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(AppColors.primary)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )
            }
            .buttonStyle(.plain)
            .padding(.top, 18)
        }
        .padding(18)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            Color(
                red: 1,
                green: 249.0 / 255,
                blue: 236.0 / 255
            )
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }

    // MARK: - 메시지 입력창

    private var messageInput: some View {

        HStack(spacing: 10) {

            TextField(
                "메시지를 입력하세요...",
                text: $messageText,
                axis: .vertical
            )
            .font(.system(size: 14))
            .lineLimit(1...3)
            .submitLabel(.send)
            .onSubmit(sendMessage)

            Button {
                if canSend {
                    sendMessage()
                } else {
                    showVoiceAlert = true
                }
            } label: {
                Image(
                    systemName: canSend
                        ? "arrow.up"
                        : "mic"
                )
                .font(.system(
                    size: 18,
                    weight: .medium
                ))
                .foregroundStyle(AppColors.textPrimary)
                .frame(width: 40, height: 40)
                .background(AppColors.primary)
                .clipShape(Circle())
            }
            .accessibilityLabel(
                canSend
                    ? "메시지 전송"
                    : "음성 입력"
            )
        }
        .padding(.leading, 18)
        .padding(.trailing, 8)
        .frame(minHeight: 56)
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
    }
    
    
    // MARK: - 대화 종료 및 일기 초안 생성

    private func finishConversation() {

        // 1. 사용자가 실제 입력한 메시지만 사용
        let spokenTexts = sessionUserMessages.filter {
            !$0.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty
        }

        guard !spokenTexts.isEmpty else {
            showEmptyConversationAlert = true
            return
        }

        let fullText = spokenTexts.joined(separator: " ")

        // 2. 대화 내용에 따라 일기 제목 생성
        let title: String

        if fullText.contains("팀플") {
            title = "팀플 이야기를 나눈 하루"

        } else if fullText.contains("휴대폰")
                    || fullText.contains("핸드폰") {
            title = "잠들기 전 습관을 돌아본 하루"

        } else if fullText.contains("잠")
                    || fullText.contains("수면") {
            title = "잠과 휴식을 돌아본 하루"

        } else {
            title = "오늘의 대화를 돌아보며"
        }

        // 3. 대화에서 감정 키워드 추출
        let emotionCandidates: [
            (keyword: String, label: String)
        ] = [
            ("짜증", "짜증"),
            ("답답", "답답함"),
            ("서운", "서운함"),
            ("불안", "불안함"),
            ("스트레스", "스트레스"),
            ("피곤", "피곤함"),
            ("기쁘", "기쁨"),
            ("행복", "행복함")
        ]

        let emotions = emotionCandidates
            .filter { fullText.contains($0.keyword) }
            .map(\.label)
            .joined(separator: " · ")

        // 4. 대화 내용에 따른 작은 실천 제안
        let nextAction: String

        if fullText.contains("휴대폰")
            || fullText.contains("핸드폰") {

            nextAction = "자기 전 10분 동안 휴대폰 내려놓기"

        } else if fullText.contains("잠")
                    || fullText.contains("수면") {

            nextAction = "내일은 잠들기 전 충분히 쉬어 보기"

        } else if fullText.contains("스트레스")
                    || fullText.contains("긴장") {

            nextAction = "잠깐 쉬면서 천천히 호흡하기"

        } else {
            nextAction = ""
        }

        // 5. 일기 초안 생성
        let draft = DiaryDraft(
            title: title,
            emotions: emotions,
            events: spokenTexts.joined(separator: "\n"),
            thoughts: "",
            nextAction: nextAction
        )

        // 6. 임시 일기 저장 후 기록 화면 이동
        do {
            let data = try JSONEncoder().encode(draft)

            UserDefaults.standard.set(
                data,
                forKey: DiaryDraft.pendingKey
            )

            selectedTab = .record

        } catch {
            print(
                "일기 초안 생성 실패: \(error.localizedDescription)"
            )
        }
    }

    // MARK: - 메시지 전송 및 시연용 제안 분류

    private func sendMessage() {

        let text = messageText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !text.isEmpty else {
            return
        }

        // 1. 사용자 메시지 표시
        messages.append(
            ConversationMessage(
                text: text,
                isFromUser: true
            )
        )

        messageText = ""
        sessionUserMessages.append(text)

        // 2. 시연용 키워드
        // 실제 AI 분석은 아직 연결되지 않음

        let phoneKeywords = [
            "휴대폰",
            "핸드폰",
            "스마트폰",
            "휴대전화"
        ]

        let sleepKeywords = [
            "수면",
            "7시간",
            "잠이 부족",
            "잠을 못",
            "잠 부족",
            "잠이 안"
        ]

        let emotionalKeywords = [
            "취미",
            "독서",
            "나를 위한 시간",
            "기분 전환",
            "기분전환"
        ]

        let breathingKeywords = [
            "긴장",
            "스트레스",
            "호흡",
            "불안",
            "답답",
            "짜증"
        ]

        // 3. 목표 종류 판단
        // 목표 관련 키워드를 호흡보다 우선 확인

        let detectedGoal: ProposedGoal?

        if phoneKeywords.contains(
            where: { text.contains($0) }
        ) {
            detectedGoal = .bedtimePhone

        } else if sleepKeywords.contains(
            where: { text.contains($0) }
        ) {
            detectedGoal = .sleep

        } else if emotionalKeywords.contains(
            where: { text.contains($0) }
        ) {
            detectedGoal = .emotional

        } else {
            detectedGoal = nil
        }

        // MARK: C5 - 목표 제안

        if let goal = detectedGoal {

            // 같은 목표가 연속 입력되면
            // AI 제안 메시지를 중복 추가하지 않음
            if !showGoalSuggestion || suggestedGoal != goal {
                messages.append(
                    ConversationMessage(
                        text: goal.reply,
                        isFromUser: false
                    )
                )
            }

            suggestedGoal = goal

            withAnimation {
                showBreathingSuggestion = false
                showGoalSuggestion = true
            }

        // MARK: C2 - 호흡 제안

        } else if breathingKeywords.contains(
            where: { text.contains($0) }
        ) {

            if !showBreathingSuggestion {
                messages.append(
                    ConversationMessage(
                        text: """
                        지금 긴장이 많이 올라온 것 같아.
                        잠깐 호흡을 가다듬어 보는 건 어떨까?
                        """,
                        isFromUser: false
                    )
                )
            }

            withAnimation {
                showGoalSuggestion = false
                showBreathingSuggestion = true
            }
        }
    }
}

// MARK: - 미리보기

#Preview {
    @Previewable @State var selectedTab: AppTab = .chat

    ChatView(selectedTab: $selectedTab)
}
