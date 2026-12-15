//
//  HomeView.swift
//  Rapport
//
//  Created by yena on 12/15/26.
//


import SwiftUI

// MARK: - B1 홈 화면

struct HomeView: View {

    @Binding var selectedTab: AppTab

    @State private var showPatternAlert = false
    
    // 임시 시연용 상태 (추후 실제 챌린지 데이터로 교체)
    @State private var isChallengeActive = false
    @State private var selectedChallengeDay = 2
    @State private var showChallengeAlert = false

    // MARK: - B3 기록 추가 메뉴 상태

    @State private var showRecordMenu = false
    @State private var showRecordAlert = false
    @State private var selectedRecordTitle = ""
    
    // TODO: 추후 HealthKit 데이터로 교체
    // 현재는 피그마 화면 시연용 데이터
    private let sleepDuration = "6시간 52분"
    private let stepCount = "8,421걸음"

    private var todayText: String {
        Date.now.formatted(
            .dateTime
                .locale(Locale(identifier: "ko_KR"))
                .month(.wide)
                .day()
        )
    }

    var body: some View {

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {

                // 1. 날짜
                Text(todayText)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.top, 36)

                // 2. 인사말
                Text("안녕,\n오늘 하루는 어땠어?")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                    .padding(.top, 26)

                // 3. AI 대화 시작 버튼
                Button {
                    selectedTab = .chat
                } label: {
                    Circle()
                        .fill(AppColors.primary)
                        .frame(width: 246, height: 246)
                        .overlay {
                            Text("대화 시작하기")
                                .font(
                                    .system(
                                        size: 20,
                                        weight: .semibold
                                    )
                                )
                                .foregroundStyle(.white)
                        }
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .padding(.top, 36)
                .padding(.bottom, 32)

                Rectangle()
                    .fill(AppColors.border)
                    .frame(height: 1)

                // 4. 오늘의 컨디션
                sectionTitle("오늘의 컨디션")
                    .padding(.top, 26)

                HStack(spacing: 14) {
                    metricCard(
                        title: "수면",
                        value: sleepDuration
                    )

                    metricCard(
                        title: "활동",
                        value: stepCount
                    )
                }
                .padding(.top, 14)

                // 5. 챌린지 참여 여부에 따라 다른 화면 표시
                if isChallengeActive {

                    // B2: 챌린지 진행 중
                    challengeCard
                        .padding(.top, 26)

                } else {

                    // B1: 기본 홈
                    patternCard
                        .padding(.top, 26)

                    sectionTitle("오늘의 몸과 생활")
                        .padding(.top, 40)

                    sleepDetailCard
                        .padding(.top, 20)

                    activityDetailCard
                        .padding(.top, 10)
                }


            }
            .padding(.horizontal, 24)
            .padding(.bottom, 30)
        }
        .background(AppColors.background)

        // MARK: - B3 기록 추가 메뉴 오버레이

        .overlay(alignment: .bottomTrailing) {

            if showRecordMenu {

                ZStack(alignment: .bottomTrailing) {

                    // 메뉴 바깥을 누르면 닫기
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation {
                                showRecordMenu = false
                            }
                        }

                    // 기록 추가 메뉴
                    recordMenu
                        .padding(.trailing, 24)
                        .padding(.bottom, 12)
                        .transition(
                            .move(edge: .bottom)
                                .combined(with: .opacity)
                        )
                }
            }
        }

        // 하단 공통 내비게이션
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomNavigationBar(
                selectedTab: $selectedTab,
                onRecordTap: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showRecordMenu.toggle()
                    }
                }
            )
        }

        // 패턴 분석 임시 알림
        .alert(
            "내 패턴 알아보기",
            isPresented: $showPatternAlert
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text("패턴 분석 화면은 추후 연결할 예정이에요.")
        }
        .alert(
            "오늘의 시도",
            isPresented: $showChallengeAlert
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text("챌린지 상세 기록 화면은 추후 연결할 예정이에요.")
        }
        .alert(
            selectedRecordTitle,
            isPresented: $showRecordAlert
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text("해당 기록 화면은 추후 연결할 예정이에요.")
        }
    }

    // MARK: - 공통 섹션 제목

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 19, weight: .semibold))
            .foregroundStyle(AppColors.textPrimary)
    }

    // MARK: - 수면 / 활동 카드

    private func metricCard(
        title: String,
        value: String
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textSecondary)

            Text(value)
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .frame(height: 100)
        .padding(.horizontal, 16)
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
    }

    // MARK: - 기록 기반 패턴 카드

    private var patternCard: some View {

        VStack(alignment: .leading, spacing: 14) {

            Text("내 기록에서 발견한 단서")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(AppColors.textSecondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(.white)
                .clipShape(
                    RoundedRectangle(cornerRadius: 8)
                )

            Text(
                "오래 잔 다음 날,\n에너지가 높은 경향이 있어요."
            )
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(AppColors.textPrimary)

            Text(
                "어떤 기록에서 보였는지 함께 살펴볼까요?"
            )
            .font(.system(size: 13))
            .foregroundStyle(AppColors.textSecondary)

            PrimaryButton(
                title: "내 패턴 알아보기"
            ) {
                showPatternAlert = true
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

    // MARK: - 수면 상세 정보

    private var sleepDetailCard: some View {

        VStack(alignment: .leading, spacing: 12) {

            Text("지난밤 수면")
                .font(.system(size: 13, weight: .semibold))

            Text("수면량  \(sleepDuration)")
                .font(.system(size: 15, weight: .medium))

            Text(
                "수면 시작  00:18       기상  07:10"
            )
            .font(.system(size: 12))
            .foregroundStyle(AppColors.textSecondary)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(18)
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
    }

    // MARK: - 활동 상세 정보

    private var activityDetailCard: some View {

        VStack(alignment: .leading, spacing: 12) {

            Text("오늘의 활동")
                .font(.system(size: 13, weight: .semibold))

            Text(
                "걸음 수  \(stepCount)       활동 시간  42분"
            )
            .font(.system(size: 13, weight: .medium))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(18)
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
    }
    
    // MARK: - B2 챌린지 카드

    private var challengeCard: some View {

        VStack(alignment: .leading, spacing: 18) {

            // 챌린지 상태
            Text("이어가는 개인 챌린지 · 3일째")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    AppColors.primary.opacity(0.18)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 9)
                )

            // 챌린지 제목
            Text("수면 시간을\n조금 더 확보해 보기")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)

            // 안내 문구
            Text(
                "오늘의 에너지 정보도 남겨주셨네요.\n목표를 채우지 못한 날도 소중한 기록이에요."
            )
            .font(.system(size: 12))
            .foregroundStyle(AppColors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)

            // 일주일 진행 상황
            HStack(spacing: 0) {

                ForEach(0..<7, id: \.self) { index in

                    let weekdays = [
                        "월", "화", "수", "목", "금", "토", "일"
                    ]

                    Button {
                        selectedChallengeDay = index
                    } label: {

                        VStack(spacing: 8) {

                            Circle()
                                .fill(
                                    index < 3
                                    ? AppColors.primary
                                    : Color.clear
                                )
                                .frame(width: 15, height: 15)
                                .overlay {
                                    Circle()
                                        .stroke(
                                            AppColors.primary,
                                            lineWidth: 1.5
                                        )
                                }

                            Text(weekdays[index])
                                .font(
                                    .system(
                                        size: 11,
                                        weight: selectedChallengeDay == index
                                            ? .bold : .regular
                                    )
                                )
                                .foregroundStyle(
                                    AppColors.textSecondary
                                )
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 8)

            // 오늘의 시도 보기 버튼
            PrimaryButton(title: "오늘의 시도 보기") {
                showChallengeAlert = true
            }
        }
        .padding(18)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(AppColors.surface)
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }
    
    
    // MARK: - B3 기록 추가 팝업

    private var recordMenu: some View {

        VStack(alignment: .leading, spacing: 6) {

            Text("기록 추가하기")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
                .padding(.horizontal, 7)
                .padding(.bottom, 4)

            // 감정 기록
            recordMenuRow(
                title: "감정 기록",
                icon: "heart",
                isHighlighted: true
            )

            // 건강 기록
            recordMenuRow(
                title: "건강 기록",
                icon: "heart.text.square"
            )

            // 순간 기록
            recordMenuRow(
                title: "순간 기록",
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
                .stroke(AppColors.border, lineWidth: 1)
        }
        .shadow(
            color: .black.opacity(0.10),
            radius: 12,
            x: 0,
            y: 4
        )
    }

    // MARK: - 기록 메뉴 공통 버튼

    private func recordMenuRow(
        title: String,
        icon: String,
        isHighlighted: Bool = false
    ) -> some View {

        Button {

            // 메뉴 닫기
            showRecordMenu = false

            // 선택한 기록 종류 저장
            selectedRecordTitle = title

            // 실제 기록 화면 구현 전 임시 안내
            showRecordAlert = true

        } label: {

            HStack(spacing: 10) {

                Image(systemName: icon)
                    .font(.system(size: 14))
                    .frame(width: 18)

                Text(title)
                    .font(
                        .system(
                            size: 12,
                            weight: isHighlighted
                                ? .semibold
                                : .medium
                        )
                    )

                Spacer()
            }
            .foregroundStyle(AppColors.textPrimary)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(
                isHighlighted
                    ? Color(
                        red: 1,
                        green: 244 / 255,
                        blue: 207 / 255
                    )
                    : AppColors.surface
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 9)
            )
        }
        .buttonStyle(.plain)
    }


}

// MARK: - 미리보기

#Preview {
    @Previewable @State var selectedTab: AppTab = .home

    HomeView(selectedTab: $selectedTab)
}
