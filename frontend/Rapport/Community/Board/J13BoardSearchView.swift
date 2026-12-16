//
//  J13BoardSearchView.swift
//  Rapport
//

import SwiftUI

// 게시판 검색
struct BoardSearchView: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let communityId: UUID
    let onBack: () -> Void
    let onNavigate: (BoardRoute) -> Void
    // 검색어 입력 데이터
    @State private var query = ""
    // 검색을 실행한 검색어
    @State private var submittedQuery: String?
    @FocusState private var searchIsFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // 상단 헤더
            CommunityHeader(title: "", onBack: onBack)
            // 검색창
            HStack(spacing: 12) {
                Button { search(query) } label: {
                    Image(systemName: "magnifyingglass").font(.system(size: 23)).frame(width: 32, height: 44)
                }
                .accessibilityLabel("검색")
                TextField("검색어를 입력하세요", text: $query)
                    .font(.system(size: 18)).submitLabel(.search).focused($searchIsFocused)
                    .onSubmit { search(query) }
                    .onChange(of: query) { _, newValue in
                        if newValue != submittedQuery { submittedQuery = nil }
                    }
            }
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(AppColors.surface).clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 28).padding(.top, 24).padding(.bottom, 20)
            // 검색 결과 표시
            if let submittedQuery {
                BoardSearchResultsView(
                    communityId: communityId, query: submittedQuery, onNavigate: onNavigate
                )
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 68) {
                        // 최근 검색어
                        keywordSection("최근 검색어", words: groupStore.recentSearches(in: communityId))
                        // 인기 검색어
                        keywordSection("인기 검색어", words: groupStore.snapshot.local.popularSearches)
                    }
                    .padding(.horizontal, 28).padding(.top, 24)
                }
            }
        }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
    }

    // 검색어 선택 버튼 목록
    private func keywordSection(_ title: String, words: [String]) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Text(title).font(.system(size: 21, weight: .bold))
            if words.isEmpty {
                Text("아직 검색한 내용이 없어요.").font(.system(size: 14)).foregroundStyle(AppColors.textSecondary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 16)], alignment: .leading, spacing: 18) {
                ForEach(words, id: \.self) { word in
                    Button { query = word; search(word) } label: {
                        Text(word).font(.system(size: 15)).lineLimit(1)
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(AppColors.surface).clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // 검색 실행 및 최근 검색어 저장
    private func search(_ value: String) {
        let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { submittedQuery = nil; return }
        query = value
        submittedQuery = value
        searchIsFocused = false
        Task { await groupStore.perform { try await groupStore.rememberSearch(value, communityId: communityId) } }
    }
}

#Preview {
    BoardSearchView(communityId: CommunitySample.communityId, onBack: { }, onNavigate: { _ in })
    .environmentObject(BoardGroupStore.preview())
    .tint(AppColors.textPrimary)
}
