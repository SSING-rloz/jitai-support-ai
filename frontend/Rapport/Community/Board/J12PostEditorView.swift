//
//  J12PostEditorView.swift
//  Rapport
//

import SwiftUI

// 게시글 작성 및 수정
struct PostEditorView: View {
    @EnvironmentObject private var groupStore: BoardGroupStore
    let communityId: UUID
    let source: PostEditorSource
    let onBack: () -> Void
    let onSaved: () -> Void
    // 입력 데이터
    @State private var title = ""
    @State private var isNotice = false
    @State private var content = ""
    @State private var imageData: Data?
    @State private var existingImage: String?
    // 수정 중인 글과 임시저장 글
    @State private var postId: UUID?
    @State private var draftId: UUID?
    // 입력 데이터 로딩 상태
    @State private var didLoad = false
    // 사진 로딩 상태
    @State private var isLoadingImage = false
    @State private var imageError: String?
    // 작성 취소 알림창 표시 여부
    @State private var showsDiscard = false
    // 변경 여부 확인용 기존 내용
    @State private var originalTitle = ""
    @State private var originalContent = ""
    @State private var originalImage: String?

    // 작성 내용 변경 여부
    private var isDirty: Bool {
        title != originalTitle || content != originalContent || imageData != nil || existingImage != originalImage
    }

    var body: some View {
        VStack(spacing: 0) {
            // 상단 헤더
            CommunityHeader(title: postId == nil ? "게시글 작성" : "게시글 수정") {
                if isDirty { showsDiscard = true } else { onBack() }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    // 제목 입력창
                    TextField("제목을 입력하세요", text: $title)
                        .font(.system(size: 18)).padding(16).frame(height: 54)
                        .background(AppColors.surface).clipShape(RoundedRectangle(cornerRadius: 14))
                    if case .new = source, groupStore.isOwner(communityId), groupStore.api != nil {
                        Toggle("공지로 등록", isOn: $isNotice).tint(AppColors.primary)
                    }
                    // 본문 입력창
                    ZStack(alignment: .topLeading) {
                        if content.isEmpty {
                            Text("내용을 입력하세요").font(.system(size: 17))
                                .foregroundStyle(AppColors.textSecondary).padding(.horizontal, 16).padding(.top, 18)
                        }
                        TextEditor(text: $content).font(.system(size: 17))
                            .scrollContentBackground(.hidden).padding(10).frame(minHeight: 210)
                            .accessibilityLabel("게시글 내용")
                    }
                    .background(AppColors.surface).clipShape(RoundedRectangle(cornerRadius: 14))
                    // 이미지 추가
                    PhotoAttachmentField(
                        imageData: $imageData, existingReference: $existingImage,
                        isLoading: $isLoadingImage, errorMessage: $imageError
                    )
                    VStack(spacing: 8) {
                        // 임시저장 버튼
                        Button("임시저장하기") { save(publish: false) }
                            .font(.system(size: 16, weight: .semibold)).frame(maxWidth: .infinity, minHeight: 44)
                        // 등록 및 수정 완료 버튼
                        PrimaryButton(title: postId == nil ? "등록하기" : "수정 완료") { save(publish: true) }
                            .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                || content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.top, 28)
                    .disabled(isLoadingImage || groupStore.isSaving || !didLoad)
                }
                .padding(.horizontal, 28).padding(.vertical, 30)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(AppColors.background)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear(perform: loadEditor)
        // 작성 취소 확인
        .confirmationDialog("작성 중인 내용을 닫을까요?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("임시저장하고 나가기") { save(publish: false) }
            Button("저장하지 않고 나가기", role: .destructive, action: onBack)
        }
        .alert("사진을 불러오지 못했어요", isPresented: Binding(
            get: { imageError != nil }, set: { if !$0 { imageError = nil } }
        )) {
            Button("확인", role: .cancel) { imageError = nil }
        } message: { Text(imageError ?? "") }
    }

    // 기존 글 또는 임시저장 내용 불러오기
    private func loadEditor() {
        guard !didLoad else { return }
        switch source {
        case .new: break
        case .post(let identifier):
            guard let post = groupStore.post(identifier), post.authorId == groupStore.currentUserId else {
                groupStore.errorMessage = CommunityError.permissionDenied.localizedDescription
                return
            }
            postId = post.postId
            title = post.title
            content = post.content
            existingImage = post.imageUrl
        case .draft(let identifier):
            guard let draft = groupStore.draft(identifier) else {
                groupStore.errorMessage = CommunityError.notFound.localizedDescription
                return
            }
            draftId = draft.draftId
            isNotice = draft.isNotice == true
            postId = draft.postId
            title = draft.title
            content = draft.content
            existingImage = draft.imageUrl
        }
        originalTitle = title
        originalContent = content
        originalImage = existingImage
        didLoad = true
    }

    // 게시글 등록 또는 임시저장
    private func save(publish: Bool) {
        guard didLoad, !isLoadingImage else { return }
        Task {
            await groupStore.perform {
                if publish {
                    _ = try await groupStore.publishPost(
                        postId: postId, draftId: draftId, communityId: communityId,
                        title: title, content: content, imageData: imageData, existingImage: existingImage, notice: isNotice
                    )
                } else {
                    draftId = try await groupStore.saveDraft(
                        draftId: draftId, postId: postId, communityId: communityId,
                        title: title, content: content, imageData: imageData, existingImage: existingImage, notice: isNotice
                    )
                }
                onSaved()
            }
        }
    }
}

#Preview {
    PostEditorView(
        communityId: CommunitySample.communityId, source: .new, onBack: { }, onSaved: { }
    )
    .environmentObject(BoardGroupStore.preview())
    .tint(AppColors.textPrimary)
}
