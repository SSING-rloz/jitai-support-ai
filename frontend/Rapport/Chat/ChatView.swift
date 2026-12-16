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

// MARK: - C1 AI 대화 화면

struct ChatView: View {

    @Binding var selectedTab: AppTab

    @State private var messageText = ""
    @State private var showVoiceAlert = false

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
                        .frame(width: 60, height: 48, alignment: .leading)
                }

                Spacer()

                Text("래포와 대화")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)

                Spacer()

                Button("대화 종료") {
                    selectedTab = .home
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
                .frame(width: 60, height: 48, alignment: .trailing)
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
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 20)
                }
                .defaultScrollAnchor(.top)
                .onChange(of: messages.count) { _, _ in
                    guard let lastMessage = messages.last else {
                        return
                    }

                    withAnimation {
                        proxy.scrollTo(
                            lastMessage.id,
                            anchor: .bottom
                        )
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
                        .font(.system(size: 12, weight: .semibold))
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
                                red: 1.0,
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
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(AppColors.textPrimary)
                .frame(width: 40, height: 40)
                .background(AppColors.primary)
                .clipShape(Circle())
            }
            .accessibilityLabel(
                canSend ? "메시지 전송" : "음성 입력"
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

    // MARK: - 메시지 전송

    private func sendMessage() {

        let trimmedText = messageText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedText.isEmpty else {
            return
        }

        messages.append(
            ConversationMessage(
                text: trimmedText,
                isFromUser: true
            )
        )

        messageText = ""
    }
}

// MARK: - 미리보기

#Preview {
    @Previewable @State var selectedTab: AppTab = .chat

    ChatView(selectedTab: $selectedTab)
}
