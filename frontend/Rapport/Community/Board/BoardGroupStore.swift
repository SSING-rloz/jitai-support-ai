//
//  BoardGroupStore.swift
//  Rapport
//

import Foundation
import Combine

// 커뮤니티 데이터 저장소
@MainActor
final class BoardGroupStore: ObservableObject {
    // 화면에서 함께 사용하는 커뮤니티 데이터
    @Published private(set) var snapshot: CommunitySnapshot
    // 데이터 로딩 및 저장 상태
    @Published private(set) var isReady: Bool
    @Published private(set) var isLoading = false
    @Published private(set) var isSaving = false
    // 오류 알림 내용
    @Published var errorMessage: String?

    @Published private(set) var discoveredCommunities: [Community] = []
    @Published private(set) var challengesByGroup: [UUID: [CommunityChallengeResponse]] = [:]

    private var summaries: [UUID: CommunityResponse] = [:]
    private var joinedIds: Set<UUID> = []
    private var postLikeCounts: [UUID: Int] = [:]
    private var popularSearchesByGroup: [UUID: [String]] = [:]
    private var boardRequests: [UUID: UUID] = [:]

    // 현재 사용자와 저장소
    let currentUserId: UUID
    private let persistence: any CommunityPersistence
    let api: CommunityAPIClient?
    let demoUser: CommunityDemoUser?

    init(
        currentUserId: UUID = CommunitySample.currentUserId,
        initialSnapshot: CommunitySnapshot? = nil,
        persistence: any CommunityPersistence = LocalCommunityRepository(),
        demoUser: CommunityDemoUser? = nil
    ) {
        self.currentUserId = demoUser?.id ?? currentUserId
        self.demoUser = demoUser
        api = demoUser.map { CommunityAPIClient(demoUser: $0) }
        self.persistence = persistence
        snapshot = initialSnapshot ?? CommunitySnapshot()
        isReady = initialSnapshot != nil
    }

    // 미리보기용 데이터 생성
    static func preview() -> BoardGroupStore {
        BoardGroupStore(initialSnapshot: CommunitySample.make(), persistence: MemoryCommunityRepository())
    }

    // 커뮤니티 데이터 불러오기
    func load() async {
        if api != nil {
            await refreshMyCommunities()
            return
        }
        guard !isReady, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let stored = try await persistence.load()
            let next = stored ?? CommunitySample.make()
            guard next.schemaVersion == 2 else { throw CommunityError.unsupportedData }
            if stored == nil { try await persistence.save(next) }
            snapshot = next
            isReady = true
            errorMessage = nil
        } catch {
            // 읽기 실패 시 원본 데이터를 유지하고 오류 표시
            errorMessage = "데이터를 불러오지 못했습니다. 원본은 유지됩니다. \(error.localizedDescription)"
        }
    }

    // 네트워크 데이터는 화면 모델에 반영하고 서버의 개별 API로 변경한다.
    func refreshMyCommunities() async {
        guard let api, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let items = try await api.myCommunities().items
            try Task.checkCancellation()
            let ids = Set(items.map(\.communityId))
            for id in joinedIds.subtracting(ids) {
                clearBoard(id)
                ChallengeReminderSettingsStore.cancel(communityId: id, userId: currentUserId)
            }
            joinedIds = ids
            for item in items { applySummary(item) }
            isReady = true
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func searchCommunities(_ query: String) async {
        guard let api else { return }
        do {
            let items = try await api.searchCommunities(query: query.isEmpty ? nil : query).items
            try Task.checkCancellation()
            discoveredCommunities = items.map(\.model)
            for item in items { applySummary(item) }
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshCommunityDetail(_ id: UUID) async {
        guard let api else { return }
        await perform { applySummary(try await api.communityDetail(id)) }
    }

    func refreshBoard(_ id: UUID) async {
        guard let api else { return }
        let request = UUID()
        boardRequests[id] = request
        do {
            async let summary = api.communityDetail(id)
            async let data = api.boardState(id)
            async let challenges = api.challenges(in: id)
            let result = try await (summary, data, challenges)
            guard boardRequests[id] == request else { return }
            try Task.checkCancellation()
            applySummary(result.0)
            applyBoard(result.1, id: id)
            applyChallenges(result.2, id: id)
        } catch is CancellationError {
            return
        } catch {
            guard boardRequests[id] == request else { return }
            if case let CommunityAPIError.http(status, _) = error, status == 403 || status == 404 {
                joinedIds.remove(id)
                clearBoard(id)
            }
            errorMessage = error.localizedDescription
        }
    }

    private func applySummary(_ item: CommunityResponse) {
        summaries[item.communityId] = item
        if item.isJoined { joinedIds.insert(item.communityId) } else { joinedIds.remove(item.communityId) }
        snapshot.communities.removeAll { $0.communityId == item.communityId }
        snapshot.communities.append(item.model)
    }

    private func clearBoard(_ id: UUID) {
        let posts = Set(snapshot.posts.filter { $0.communityId == id }.map(\.postId))
        let comments = Set(snapshot.comments.filter { posts.contains($0.postId) }.map(\.commentId))
        snapshot.members.removeAll { $0.communityId == id }
        snapshot.posts.removeAll { posts.contains($0.postId) }
        snapshot.comments.removeAll { comments.contains($0.commentId) }
        snapshot.local.replyLinks.removeAll { comments.contains($0.commentId) }
        snapshot.local.noticePostIds.subtract(posts)
        snapshot.local.likedPosts = snapshot.local.likedPosts.filter { !posts.contains($0.targetId) }
        snapshot.local.savedPosts = snapshot.local.savedPosts.filter { !posts.contains($0.targetId) }
        snapshot.local.drafts.removeAll { $0.communityId == id }
        snapshot.local.searches.removeAll { $0.communityId == id }
        popularSearchesByGroup[id] = nil
        applyChallenges([], id: id)
        for post in posts { postLikeCounts[post] = nil }
    }

    private func applyBoard(_ board: CommunityBoardState, id: UUID) {
        clearBoard(id)
        var next = snapshot
        var users = Dictionary(uniqueKeysWithValues: next.local.users.map { ($0.userId, $0) })
        for member in board.members {
            next.members.append(member.member)
            users[member.member.userId] = LocalUser(userId: member.member.userId, name: member.nickname)
        }
        for value in board.posts {
            let post = value.post
            next.posts.append(post.model)
            users[post.authorId] = LocalUser(userId: post.authorId, name: post.authorNickname)
            if post.postType == .notice { next.local.noticePostIds.insert(post.postId) }
            if value.liked { next.local.likedPosts.insert(LocalSelection(userId: currentUserId, targetId: post.postId)) }
            if value.bookmarked { next.local.savedPosts.insert(LocalSelection(userId: currentUserId, targetId: post.postId)) }
            postLikeCounts[post.postId] = value.likeCount
        }
        for value in board.comments {
            let comment = value.comment
            next.comments.append(comment)
            users[comment.authorId] = LocalUser(userId: comment.authorId, name: value.nickname)
            if let parent = value.parentCommentId, let mention = value.mentionedUserId {
                next.local.replyLinks.append(LocalReplyLink(
                    commentId: comment.commentId, parentCommentId: parent, mentionedUserId: mention
                ))
            }
        }
        next.local.users = Array(users.values)
        next.local.drafts.append(contentsOf: board.drafts.map(\.model))
        next.local.searches.append(contentsOf: board.searches.recent.map {
            LocalSearch(communityId: id, userId: currentUserId, query: $0.query, searchedAt: $0.searchedAt)
        })
        popularSearchesByGroup[id] = board.searches.popular
        snapshot = next
    }

    private func applyChallenges(_ items: [CommunityChallengeResponse], id: UUID) {
        challengesByGroup[id] = items
        let oldIds = Set(snapshot.local.challengeCards.filter { $0.communityId == id }.map(\.challengeId))
        snapshot.local.savedChallenges = snapshot.local.savedChallenges.filter { !oldIds.contains($0.targetId) }
        snapshot.local.challengeCards.removeAll { $0.communityId == id }
        for item in items {
            snapshot.local.challengeCards.append(LocalChallengeCard(
                challengeId: item.id, communityId: id, title: item.title,
                period: "\(item.startDate) ~ \(item.endDate)",
                participantText: "\(item.participantCount)명 참여", symbol: "flag"
            ))
            if item.bookmarked {
                snapshot.local.savedChallenges.insert(LocalSelection(userId: currentUserId, targetId: item.id))
            }
        }
    }

    func memberCount(_ id: UUID) -> Int {
        summaries[id]?.memberCount ?? snapshot.members.filter { $0.communityId == id && $0.isActive }.count
    }

    func popularSearches(_ id: UUID) -> [String] {
        api == nil ? snapshot.local.popularSearches : popularSearchesByGroup[id, default: []]
    }

    func loadSearchResults(_ query: String, communityId: UUID, page: Int) async throws -> CommunityPostSearchPage? {
        guard let api else { return nil }
        let result = try await api.searchPosts(communityId: communityId, query: query, page: page)
        try Task.checkCancellation()
        for value in result.items { applySearchPost(value) }
        return result
    }

    private func applySearchPost(_ value: CommunityBoardPost) {
        let post = value.post
        snapshot.posts.removeAll { $0.postId == post.postId }
        snapshot.posts.append(post.model)
        if !snapshot.local.users.contains(where: { $0.userId == post.authorId }) {
            snapshot.local.users.append(LocalUser(userId: post.authorId, name: post.authorNickname))
        }
        if post.postType == .notice { snapshot.local.noticePostIds.insert(post.postId) }
        let selection = LocalSelection(userId: currentUserId, targetId: post.postId)
        if value.liked { snapshot.local.likedPosts.insert(selection) } else { snapshot.local.likedPosts.remove(selection) }
        if value.bookmarked { snapshot.local.savedPosts.insert(selection) } else { snapshot.local.savedPosts.remove(selection) }
        postLikeCounts[post.postId] = value.likeCount
    }

    func refreshPost(_ postId: UUID) async {
        guard let api else { return }
        do {
            let post = try await api.postDetail(postId)
            await refreshBoard(post.post.communityId)
        } catch is CancellationError {
            return
        } catch {
            if case let CommunityAPIError.http(status, _) = error, status == 403 || status == 404 {
                snapshot.posts.removeAll { $0.postId == postId }
            }
            errorMessage = error.localizedDescription
        }
    }

    func leaveCommunity(_ id: UUID) async throws {
        guard let api else { throw CommunityError.permissionDenied }
        try await api.leaveCommunity(id)
        joinedIds.remove(id)
        clearBoard(id)
    }

    func refreshChallenges(_ id: UUID) async {
        guard let api else { return }
        await perform { applyChallenges(try await api.challenges(in: id), id: id) }
    }

    private func mutate<Result>(_ operation: () async throws -> Result) async throws -> Result {
        guard !isSaving else { throw CommunityError.busy }
        isSaving = true
        defer { isSaving = false }
        return try await operation()
    }

    // 변경 내용 저장 후 화면 데이터 갱신
    private func transaction(_ change: (inout CommunitySnapshot) throws -> Void) async throws {
        guard isReady else { throw CommunityError.notReady }
        guard !isSaving else { throw CommunityError.busy }
        isSaving = true
        defer { isSaving = false }
        var next = snapshot
        try change(&next)
        // 사용 중인 이미지 경로 수집
        let references = Set(
            next.posts.compactMap(\.imageUrl) + next.local.drafts.compactMap(\.imageUrl)
                + next.communities.compactMap(\.image) + next.local.users.compactMap(\.imageUrl)
        )
        next.local.images = next.local.images.filter { references.contains($0.key) }
        // 파일 저장 성공 후 화면에 반영
        try await persistence.save(next)
        snapshot = next
    }

    // 작업 실행 및 오류 처리
    func perform(_ action: @MainActor () async throws -> Void) async {
        do { try await action() } catch { errorMessage = error.localizedDescription }
    }


    // 모임 생성 및 영구 저장
    func createCommunity(
        name: String,
        description: String,
        imageData: Data? = nil,
        interest: String = "",
        maxMembers: Int? = nil,
        rules: String = "",
        isPublic: Bool = true
    ) async throws -> UUID {

        let name = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let description = description.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !name.isEmpty, !description.isEmpty else {
            throw GroupCreationError.invalidInput
        }

        guard !snapshot.communities.contains(where: {
            $0.name == name
        }) else {
            throw GroupCreationError.duplicateName
        }

        if let api {
            let input = CreateCommunityRequest(
                name: name, description: description, visibility: isPublic ? .public : .private,
                category: interest.isEmpty ? nil : interest, memberLimit: maxMembers,
                rules: rules.isEmpty ? nil : rules, image: CommunityMedia.reference(imageData)
            )
            return try await mutate {
                let result = try await api.createCommunity(input)
                applySummary(result)
                return result.communityId
            }
        }
        let communityId = UUID()

        try await transaction { next in
            var imageReference: String?

            if let imageData {
                let reference =
                    "local://images/\(UUID().uuidString)"

                next.local.images[reference] = imageData
                imageReference = reference
            }

            let community = Community(
                communityId: communityId,
                name: name,
                description: description,
                image: imageReference,
                rules: rules.isEmpty ? nil : rules,
                memberLimit: maxMembers,
                visibility: isPublic ? .public : .private,
                ownerId: currentUserId,
                category: interest
            )

            let owner = CommunityMember(
                memberId: UUID(),
                communityId: communityId,
                userId: currentUserId,
                role: .owner,
                joinedAt: Date(),
                isActive: true
            )

            next.communities.append(community)
            next.members.append(owner)
        }

        return communityId
    }


    // 모임 가입 및 영구 저장
    func joinDiscoveredCommunity(
        name: String,
        description: String,
        category: String
    ) async throws -> UUID {

        if api != nil {
            guard let item = discoveredCommunities.first(where: { $0.name == name }) else {
                throw CommunityError.notFound
            }
            try await joinCommunity(communityId: item.communityId)
            return item.communityId
        }
        let name = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !name.isEmpty else {
            throw CommunityError.notFound
        }

        // 이미 저장소에 존재하는 모임인 경우
        if let existing = snapshot.communities.first(
            where: { $0.name == name }
        ) {
            // 이미 가입했다면 중복 가입하지 않음
            if isJoined(existing.communityId) {
                return existing.communityId
            }

            // 비공개 모임에는 일반 검색·가입으로 참여할 수 없음
            guard existing.visibility == .public else {
                throw CommunityError.permissionDenied
            }

            try await transaction { next in
                // 이전에 탈퇴한 회원이면 다시 활성화
                if let index = next.members.firstIndex(where: {
                    $0.communityId == existing.communityId
                    && $0.userId == currentUserId
                }) {
                    next.members[index].isActive = true
                    next.members[index].joinedAt = Date()

                } else {
                    next.members.append(
                        CommunityMember(
                            memberId: UUID(),
                            communityId: existing.communityId,
                            userId: currentUserId,
                            role: .member,
                            joinedAt: Date(),
                            isActive: true
                        )
                    )
                }
            }

            return existing.communityId
        }

        // 예시 목록에만 존재하는 모임을 로컬에 등록
        let communityId = UUID()
        let ownerId = UUID()

        try await transaction { next in
            let community = Community(
                communityId: communityId,
                name: name,
                description: description,
                image: nil,
                rules: nil,
                memberLimit: nil,
                visibility: .public,
                ownerId: ownerId,
                category: category
            )

            next.communities.append(community)

            // 예시 운영자
            next.members.append(
                CommunityMember(
                    memberId: UUID(),
                    communityId: communityId,
                    userId: ownerId,
                    role: .owner,
                    joinedAt: Date(),
                    isActive: true
                )
            )

            // 현재 사용자 가입
            next.members.append(
                CommunityMember(
                    memberId: UUID(),
                    communityId: communityId,
                    userId: currentUserId,
                    role: .member,
                    joinedAt: Date(),
                    isActive: true
                )
            )
        }

        return communityId
    }

    // UUID를 기준으로 기존 모임에 가입
    func joinCommunity(communityId: UUID) async throws {

        if let api {
            if isJoined(communityId) { return }
            try await mutate {
                _ = try await api.joinCommunity(communityId)
                joinedIds.insert(communityId)
                await refreshCommunityDetail(communityId)
            }
            return
        }
        // 실제 존재하는 모임인지 확인
        guard let community = snapshot.communities.first(
            where: { $0.communityId == communityId }
        ) else {
            throw CommunityError.notFound
        }

        // 이미 가입한 경우 중복 처리하지 않음
        if isJoined(communityId) {
            return
        }

        // 공개 모임만 일반 가입 허용
        guard community.visibility == .public else {
            throw CommunityError.permissionDenied
        }

        try await transaction { next in

            // 이전에 탈퇴한 회원이면 다시 활성화
            if let index = next.members.firstIndex(where: {
                $0.communityId == communityId
                && $0.userId == currentUserId
            }) {
                next.members[index].isActive = true
                next.members[index].joinedAt = Date()

            } else {
                // 처음 가입하는 회원
                next.members.append(
                    CommunityMember(
                        memberId: UUID(),
                        communityId: communityId,
                        userId: currentUserId,
                        role: .member,
                        joinedAt: Date(),
                        isActive: true
                    )
                )
            }
        }
    }


    // MARK: - J28 모임 공개 범위 변경

    func updateCommunityVisibility(
        communityId: UUID,
        visibility: CommunityVisibility
    ) async throws {

        if let api {
            try await mutate { applySummary(try await api.updateVisibility(visibility, communityId: communityId)) }
            return
        }
        // 실제 존재하는 모임인지 확인
        guard group(communityId) != nil else {
            throw CommunityError.notFound
        }

        // 모임 운영자만 수정 가능
        guard isOwner(communityId) else {
            throw CommunityError.permissionDenied
        }

        // 기존 커뮤니티 저장소를 통해 영구 저장
        try await transaction { next in

            guard let index = next.communities.firstIndex(
                where: {
                    $0.communityId == communityId
                }
            ) else {
                throw CommunityError.notFound
            }

            next.communities[index].visibility = visibility
        }
    }


    // MARK: - J29 모임 멤버 내보내기

    func removeCommunityMember(
        communityId: UUID,
        memberId: UUID
    ) async throws {

        if let api {
            try await mutate {
                try await api.removeMember(memberId, communityId: communityId)
                await refreshBoard(communityId)
            }
            return
        }
        // 1. 모임 존재 및 가입 여부 확인
        guard group(communityId) != nil else {
            throw CommunityError.notFound
        }

        // 2. 모임 운영자만 내보내기 가능
        guard isOwner(communityId) else {
            throw CommunityError.permissionDenied
        }

        // 3. 내보낼 멤버 확인
        guard let member = snapshot.members.first(
            where: {
                $0.memberId == memberId &&
                $0.communityId == communityId &&
                $0.isActive
            }
        ) else {
            throw CommunityError.notFound
        }

        // 4. 운영진 및 자기 자신은 내보낼 수 없음
        guard member.role == .member,
              member.userId != currentUserId else {

            throw CommunityError.permissionDenied
        }

        // 5. 기존 커뮤니티 저장소를 통한 영구 저장
        try await transaction { next in

            guard let index = next.members.firstIndex(
                where: {
                    $0.memberId == memberId &&
                    $0.communityId == communityId &&
                    $0.isActive
                }
            ) else {
                throw CommunityError.notFound
            }

            // 저장 직전에도 권한 대상 재확인
            guard next.members[index].role == .member,
                  next.members[index].userId != currentUserId else {
                throw CommunityError.permissionDenied
            }

            // 과거 참여 기록은 유지하고 활성 상태만 해제
            next.members[index].isActive = false
        }
    }



    // 모임 정보 가져오기
    func group(_ communityId: UUID) -> Community? {
        snapshot.communities.first { $0.communityId == communityId && isJoined(communityId) }
    }

    // 가입 여부 확인
    func isJoined(_ communityId: UUID) -> Bool {
        if api != nil { return joinedIds.contains(communityId) }
        return snapshot.members.contains {
            $0.communityId == communityId && $0.userId == currentUserId && $0.isActive
        }
    }

    // 운영자 여부 확인
    func isOwner(_ communityId: UUID) -> Bool {
        if api != nil { return isJoined(communityId) && summaries[communityId]?.ownerId == currentUserId }
        return snapshot.members.contains {
            $0.communityId == communityId && $0.userId == currentUserId && $0.isActive && $0.role == .owner
        }
    }

    // 작성자 이름 가져오기
    func displayName(_ userId: UUID) -> String {
        snapshot.local.users.first { $0.userId == userId }?.name ?? "모임 멤버"
    }

    // 작성자 프로필 이미지 가져오기
    func profileImage(_ userId: UUID) -> String? {
        snapshot.local.users.first { $0.userId == userId }?.imageUrl
    }

    // 저장한 이미지 가져오기
    func imageData(_ reference: String?) -> Data? {
        guard let reference else { return nil }
        return CommunityMedia.data(reference) ?? snapshot.local.images[reference]
    }

    // 게시글 정보 가져오기
    func post(_ postId: UUID) -> CommunityPost? {
        snapshot.posts.first { $0.postId == postId && isJoined($0.communityId) }
    }

    // 공지글 여부 확인
    func isNotice(_ postId: UUID) -> Bool { snapshot.local.noticePostIds.contains(postId) }

    // 모임, 내 글 메뉴, 검색어에 따른 글 목록
    func posts(in communityId: UUID, tab: PostTab? = nil, query: String? = nil) -> [CommunityPost] {
        guard isJoined(communityId) else { return [] }
        return snapshot.posts.filter { post in
            guard post.communityId == communityId else { return false }
            if let query {
                let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !keyword.isEmpty else { return false }
                guard post.title.localizedCaseInsensitiveContains(keyword)
                    || post.content.localizedCaseInsensitiveContains(keyword) else { return false }
            }
            switch tab {
            case .written: return post.authorId == currentUserId
            case .saved: return isPostSaved(post.postId)
            case .liked: return isPostLiked(post.postId)
            case .commented:
                return snapshot.comments.contains { $0.postId == post.postId && $0.authorId == currentUserId }
            case nil: return true
            }
        }.sorted { tab == .written ? $0.updatedAt > $1.updatedAt : $0.createdAt > $1.createdAt }
    }

    // 최근 공지글 가져오기
    func notice(in communityId: UUID) -> CommunityPost? {
        posts(in: communityId).first { isNotice($0.postId) }
    }

    // 내가 임시저장한 글 목록
    func drafts(in communityId: UUID) -> [LocalPostDraft] {
        guard isJoined(communityId) else { return [] }
        return snapshot.local.drafts.filter {
            $0.communityId == communityId && $0.authorId == currentUserId
        }.sorted { $0.updatedAt > $1.updatedAt }
    }

    // 임시저장 글 가져오기
    func draft(_ draftId: UUID) -> LocalPostDraft? {
        snapshot.local.drafts.first {
            $0.draftId == draftId && $0.authorId == currentUserId && isJoined($0.communityId)
        }
    }

    // 게시글 댓글 목록
    func comments(for postId: UUID) -> [CommunityComment] {
        guard post(postId) != nil else { return [] }
        return snapshot.comments.filter { $0.postId == postId }.sorted { $0.createdAt < $1.createdAt }
    }

    // 답글의 원댓글과 대상 정보 가져오기
    func replyLink(_ commentId: UUID) -> LocalReplyLink? {
        snapshot.local.replyLinks.first { $0.commentId == commentId }
    }

    // 게시글 저장 여부 확인
    func isPostSaved(_ postId: UUID) -> Bool {
        snapshot.local.savedPosts.contains(LocalSelection(userId: currentUserId, targetId: postId))
    }

    // 좋아요 여부 확인
    func isPostLiked(_ postId: UUID) -> Bool {
        snapshot.local.likedPosts.contains(LocalSelection(userId: currentUserId, targetId: postId))
    }

    // 게시글 좋아요 수
    func likeCount(_ postId: UUID) -> Int {
        postLikeCounts[postId] ?? snapshot.local.likedPosts.filter { $0.targetId == postId }.count
    }

    // 챌린지 미리보기 목록
    func challengeCards(in communityId: UUID, savedOnly: Bool = false) -> [LocalChallengeCard] {
        guard isJoined(communityId) else { return [] }
        return snapshot.local.challengeCards.filter {
            $0.communityId == communityId && (!savedOnly || snapshot.local.savedChallenges.contains(
                LocalSelection(userId: currentUserId, targetId: $0.challengeId)
            ))
        }
    }

    // 최근 검색어 목록
    func recentSearches(in communityId: UUID) -> [String] {
        guard isJoined(communityId) else { return [] }
        return snapshot.local.searches.filter {
            $0.communityId == communityId && $0.userId == currentUserId
        }.sorted { $0.searchedAt > $1.searchedAt }.map(\.query)
    }
}

extension BoardGroupStore {
    // 게시글 저장 또는 저장 해제
    func togglePostSaved(_ postId: UUID) async throws {
        if let api, let post = post(postId) {
            try await mutate {
                try await api.setPostSelection(postId, bookmarked: true, selected: !isPostSaved(postId))
                await refreshBoard(post.communityId)
            }
            return
        }
        guard post(postId) != nil else { throw CommunityError.notFound }
        try await transaction { next in
            Self.toggle(LocalSelection(userId: currentUserId, targetId: postId), in: &next.local.savedPosts)
        }
    }

    // 좋아요 추가 또는 취소
    func togglePostLike(_ postId: UUID) async throws {
        if let api, let post = post(postId) {
            try await mutate {
                try await api.setPostSelection(postId, bookmarked: false, selected: !isPostLiked(postId))
                await refreshBoard(post.communityId)
            }
            return
        }
        guard post(postId) != nil else { throw CommunityError.notFound }
        try await transaction { next in
            Self.toggle(LocalSelection(userId: currentUserId, targetId: postId), in: &next.local.likedPosts)
        }
    }

    // 챌린지 저장 해제
    func removeSavedChallenge(_ challengeId: UUID) async throws {
        if let api, let card = snapshot.local.challengeCards.first(where: { $0.challengeId == challengeId }) {
            try await mutate {
                try await api.bookmarkChallenge(challengeId, selected: false)
                await refreshChallenges(card.communityId)
            }
            return
        }
        guard let card = snapshot.local.challengeCards.first(where: { $0.challengeId == challengeId }),
                isJoined(card.communityId) else { throw CommunityError.membershipRequired }
        try await transaction { next in
            next.local.savedChallenges.remove(LocalSelection(userId: currentUserId, targetId: challengeId))
        }
    }

    // 게시글 임시저장
    func saveDraft(
        draftId: UUID?, postId: UUID?, communityId: UUID,
        title: String, content: String, imageData: Data?, existingImage: String?, notice: Bool = false
    ) async throws -> UUID {
        try validateWrite(communityId: communityId, postId: postId)
        if let draftId {
            guard let draft = draft(draftId), draft.communityId == communityId, draft.postId == postId else {
                throw CommunityError.permissionDenied
            }
        }
        if let api {
            return try await mutate {
                let saved = try await api.saveDraft(CommunityDraftRequest(
                    communityId: communityId, draftId: draftId, postId: postId, title: title, content: content,
                    imageUrl: CommunityMedia.reference(imageData, existing: existingImage), postType: notice ? .notice : .free
                ))
                await refreshBoard(communityId)
                return saved.draftId
            }
        }
        let identifier = draftId ?? UUID()
        try await transaction { next in
            let reference = Self.attachImage(imageData, existing: existingImage, to: &next)
            let value = LocalPostDraft(
                draftId: identifier, communityId: communityId, authorId: currentUserId, postId: postId,
                title: title, content: content, imageUrl: reference, updatedAt: Date(), isNotice: notice
            )
            next.local.drafts.removeAll { $0.draftId == identifier }
            next.local.drafts.append(value)
        }
        return identifier
    }

    // 게시글 등록 또는 수정
    func publishPost(
        postId: UUID?, draftId: UUID?, communityId: UUID,
        title: String, content: String, imageData: Data?, existingImage: String?, notice: Bool = false
    ) async throws -> UUID {
        try validateWrite(communityId: communityId, postId: postId)
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let content = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, !content.isEmpty else { throw CommunityError.emptyPost }
        if let draftId {
            guard let draft = draft(draftId), draft.communityId == communityId, draft.postId == postId else {
                throw CommunityError.permissionDenied
            }
        }
        if let api {
            return try await mutate {
                let input = CreatePostRequest(title: title, content: content, imageUrl: CommunityMedia.reference(imageData, existing: existingImage))
                let id: UUID
                if let draftId {
                    id = try await api.publishDraft(draftId, input: input).post.postId
                } else if let postId {
                    id = try await api.editPost(postId, input: input).post.postId
                } else if notice {
                    id = try await api.createNotice(communityId: communityId, input: input).post.postId
                } else {
                    id = try await api.createPost(communityId: communityId, input: input).postId
                }
                await refreshBoard(communityId)
                return id
            }
        }
        let identifier = postId ?? UUID()
        try await transaction { next in
            let reference = Self.attachImage(imageData, existing: existingImage, to: &next)
            if let index = next.posts.firstIndex(where: { $0.postId == identifier }) {
                // 글 ID와 최초 작성 시각을 유지하고 내용 수정
                next.posts[index].title = title
                next.posts[index].content = content
                next.posts[index].imageUrl = reference
                next.posts[index].updatedAt = Date()
            } else {
                next.posts.append(CommunityPost(
                    postId: identifier, communityId: communityId, authorId: currentUserId,
                    title: title, content: content, imageUrl: reference, createdAt: Date(), updatedAt: Date()
                ))
            }
            // 등록한 글에 연결된 이전 수정 초안 정리
            next.local.drafts.removeAll { $0.draftId == draftId || $0.postId == identifier }
        }
        return identifier
    }

    // 작성자와 모임 권한 확인
    private func validateWrite(communityId: UUID, postId: UUID?) throws {
        guard isJoined(communityId) else { throw CommunityError.membershipRequired }
        if let postId {
            guard let post = post(postId), post.communityId == communityId else { throw CommunityError.notFound }
            guard post.authorId == currentUserId else { throw CommunityError.permissionDenied }
            if isNotice(postId), !isOwner(communityId) { throw CommunityError.permissionDenied }
        }
    }

    // 내가 작성한 글 삭제
    func deletePost(_ postId: UUID) async throws {
        guard let post = post(postId) else { throw CommunityError.notFound }
        try validateWrite(communityId: post.communityId, postId: postId)
        if let api {
            try await mutate {
                try await api.deletePost(postId)
                await refreshBoard(post.communityId)
            }
            return
        }
        try await transaction { next in
            // 원문에 연결된 댓글, 저장, 좋아요 정보 정리
            let commentIds = Set(next.comments.filter { $0.postId == postId }.map(\.commentId))
            next.posts.removeAll { $0.postId == postId }
            next.comments.removeAll { $0.postId == postId }
            next.local.replyLinks.removeAll { commentIds.contains($0.commentId) }
            next.local.drafts.removeAll { $0.postId == postId }
            next.local.noticePostIds.remove(postId)
            next.local.savedPosts = next.local.savedPosts.filter { $0.targetId != postId }
            next.local.likedPosts = next.local.likedPosts.filter { $0.targetId != postId }
        }
    }

    // 임시저장 글 삭제
    func deleteDraft(_ draftId: UUID) async throws {
        if let api, let draft = draft(draftId) {
            try await mutate {
                try await api.deleteDraft(draftId)
                await refreshBoard(draft.communityId)
            }
            return
        }
        guard draft(draftId) != nil else { throw CommunityError.permissionDenied }
        try await transaction { next in next.local.drafts.removeAll { $0.draftId == draftId } }
    }

    // 댓글 또는 답글 등록
    func addComment(postId: UUID, content: String, replyingTo: UUID? = nil) async throws {
        guard post(postId) != nil else { throw CommunityError.membershipRequired }
        let content = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { throw CommunityError.emptyComment }
        if let api, let post = post(postId) {
            try await mutate {
                try await api.addComment(postId: postId, content: content, replyingTo: replyingTo)
                await refreshBoard(post.communityId)
            }
            return
        }
        var link: LocalReplyLink?
        let identifier = UUID()
        if let replyingTo {
            guard let target = comments(for: postId).first(where: { $0.commentId == replyingTo }) else {
                throw CommunityError.notFound
            }
            // 답글의 답글도 원댓글 아래에 표시
            let parentId = replyLink(replyingTo)?.parentCommentId ?? replyingTo
            link = LocalReplyLink(
                commentId: identifier, parentCommentId: parentId, mentionedUserId: target.authorId
            )
        }
        try await transaction { next in
            next.comments.append(CommunityComment(
                commentId: identifier, postId: postId, authorId: currentUserId,
                content: content, createdAt: Date(), updatedAt: Date()
            ))
            if let link { next.local.replyLinks.append(link) }
        }
    }

    // 최근 검색어 저장
    func rememberSearch(_ query: String, communityId: UUID) async throws {
        guard isJoined(communityId) else { throw CommunityError.membershipRequired }
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        if let api {
            try await api.rememberSearch(query, communityId: communityId)
            await refreshBoard(communityId)
            return
        }
        try await transaction { next in
            // 같은 검색어를 제거하고 최근 검색 순으로 정렬
            var entries = next.local.searches.filter {
                $0.communityId == communityId && $0.userId == currentUserId
                    && $0.query.caseInsensitiveCompare(query) != .orderedSame
            }.sorted { $0.searchedAt > $1.searchedAt }
            entries.insert(LocalSearch(
                communityId: communityId, userId: currentUserId, query: query, searchedAt: Date()
            ), at: 0)
            next.local.searches.removeAll { $0.communityId == communityId && $0.userId == currentUserId }
            next.local.searches.append(contentsOf: entries.prefix(10))
        }
    }

    // 신고 내용을 기기에 저장
    func report(targetId: UUID, type: ReportTarget, reason: String) async throws {
        if let api {
            try await api.report(targetId: targetId, type: type, reason: reason)
            return
        }
        switch type {
        case .post:
            guard post(targetId) != nil else { throw CommunityError.notFound }
        case .comment:
            guard let comment = snapshot.comments.first(where: { $0.commentId == targetId }),
                    post(comment.postId) != nil else { throw CommunityError.notFound }
        }
        guard !snapshot.local.reports.contains(where: {
            $0.reporterId == currentUserId && $0.targetId == targetId && $0.targetType == type
        }) else { throw CommunityError.alreadyReported }
        try await transaction { next in
            next.local.reports.append(LocalReport(
                reportId: UUID(), reporterId: currentUserId, targetId: targetId,
                targetType: type, reason: reason, createdAt: Date()
            ))
        }
    }

    // 이미지 저장 후 경로 반환
    private static func attachImage(
        _ data: Data?, existing: String?, to snapshot: inout CommunitySnapshot
    ) -> String? {
        guard let data else { return existing }
        let reference = "local://images/\(UUID().uuidString)"
        snapshot.local.images[reference] = data
        return reference
    }

    // 사용자별 선택 추가 또는 해제
    private static func toggle(_ selection: LocalSelection, in selections: inout Set<LocalSelection>) {
        if selections.contains(selection) { selections.remove(selection) } else { selections.insert(selection) }
    }
}

// 커뮤니티 작업 오류 종류
enum CommunityError: LocalizedError {
    case notReady, busy, notFound, membershipRequired, permissionDenied
    case emptyPost, emptyComment, unsupportedData, alreadyReported

    var errorDescription: String? {
        switch self {
        case .notReady: return "데이터를 먼저 불러와 주세요."
        case .busy: return "저장 중입니다. 잠시 후 다시 시도해 주세요."
        case .notFound: return "대상을 찾을 수 없습니다. 목록에서 다시 선택해 주세요."
        case .membershipRequired: return "가입한 모임에서만 이용할 수 있습니다."
        case .permissionDenied: return "이 작업을 수행할 권한이 없습니다."
        case .emptyPost: return "제목과 내용을 입력해 주세요."
        case .emptyComment: return "댓글 내용을 입력해 주세요."
        case .unsupportedData: return "지원하지 않는 저장 형식입니다."
        case .alreadyReported: return "이미 신고한 내용입니다."
        }
    }
}


private enum GroupCreationError: LocalizedError {
    case invalidInput
    case duplicateName

    var errorDescription: String? {
        switch self {
        case .invalidInput:
            return "모임 이름과 소개를 입력해 주세요."
        case .duplicateName:
            return "이미 같은 이름의 모임이 있어요."
        }
    }
}
