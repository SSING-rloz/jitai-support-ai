//
//  CommunityActivityAPI.swift
//  Rapport
//

import Foundation

extension CommunityAPIClient {
    func notifications() async throws -> [CommunityNotificationResponse] {
        let response: CommunityItems<CommunityNotificationResponse> = try await send(resource: "community-notifications")
        return response.items
    }

    func invitations() async throws -> [CommunityInvitationResponse] {
        let response: CommunityItems<CommunityInvitationResponse> = try await send(
            resource: "community-invitations", path: "/me"
        )
        return response.items
    }

    func invite(communityId: UUID, userId: UUID) async throws -> CommunityInvitationResponse {
        try await send(method: .post, path: "/\(communityId)/invitations", body: encode(InviteBody(inviteeId: userId)))
    }

    func respond(to invitationId: UUID, status: CommunityInvitationResponse.Status) async throws {
        try await acknowledge(.patch, "community-invitations", "/\(invitationId)", body: encode(InvitationBody(status: status)))
    }

    func boardState(_ communityId: UUID) async throws -> CommunityBoardState {
        try await send(path: "/\(communityId)/board")
    }

    func members(_ communityId: UUID) async throws -> [CommunityMemberResponse] {
        let response: CommunityItems<CommunityMemberResponse> = try await send(path: "/\(communityId)/members")
        return response.items
    }

    func updateVisibility(_ visibility: CommunityVisibility, communityId: UUID) async throws -> CommunityResponse {
        try await send(method: .patch, path: "/\(communityId)/visibility", body: encode(VisibilityBody(visibility: visibility)))
    }

    func leaveCommunity(_ communityId: UUID) async throws {
        try await acknowledge(.delete, "communities", "/\(communityId)/members/me")
    }

    func removeMember(_ memberId: UUID, communityId: UUID) async throws {
        try await acknowledge(.delete, "communities", "/\(communityId)/members/\(memberId)")
    }

    func postDetail(_ postId: UUID) async throws -> CommunityBoardPost {
        try await send(resource: "community-posts", path: "/\(postId)")
    }

    func editPost(_ postId: UUID, input: CreatePostRequest) async throws -> CommunityBoardPost {
        try await send(method: .patch, resource: "community-posts", path: "/\(postId)", body: encode(PostEditBody(input: input)))
    }

    func createNotice(communityId: UUID, input: CreatePostRequest) async throws -> CommunityBoardPost {
        try await send(method: .post, path: "/\(communityId)/posts/notices", body: encode(input))
    }

    func deletePost(_ postId: UUID) async throws {
        try await acknowledge(.delete, "community-posts", "/\(postId)")
    }

    func saveDraft(_ input: CommunityDraftRequest) async throws -> CommunityDraftResponse {
        try await send(method: .post, resource: "community-post-drafts", body: encode(input))
    }

    func deleteDraft(_ draftId: UUID) async throws {
        try await acknowledge(.delete, "community-post-drafts", "/\(draftId)")
    }

    func publishDraft(_ draftId: UUID, input: CreatePostRequest) async throws -> CommunityBoardPost {
        try await send(
            method: .post, resource: "community-post-drafts", path: "/\(draftId)/publish", body: encode(input)
        )
    }

    func comments(_ postId: UUID) async throws -> [CommunityBoardComment] {
        let response: CommunityItems<CommunityBoardComment> = try await send(resource: "community-posts", path: "/\(postId)/comments")
        return response.items
    }

    func addComment(postId: UUID, content: String, replyingTo: UUID?) async throws {
        let data = try encode(CommentBody(content: content))
        if let replyingTo {
            try await acknowledge(.post, "community-comments", "/\(replyingTo)/replies", body: data)
        } else {
            try await acknowledge(.post, "community-posts", "/\(postId)/comments", body: data)
        }
    }

    func setPostSelection(_ postId: UUID, bookmarked: Bool, selected: Bool) async throws {
        let resource = bookmarked ? "bookmarks" : "likes"
        try await acknowledge(.post, "community-posts", "/\(postId)/\(resource)", body: encode(SelectionBody(selected: selected)))
    }

    func report(targetId: UUID, type: ReportTarget, reason: String) async throws {
        let body = ReportBody(targetType: type, targetId: targetId, reason: reason)
        try await acknowledge(.post, "community-reports", "", body: encode(body))
    }

    func searchPosts(communityId: UUID, query: String, page: Int) async throws -> CommunityPostSearchPage {
        try await send(path: "/\(communityId)/posts/search", queryItems: [
            URLQueryItem(name: "query", value: query), URLQueryItem(name: "page", value: String(page)),
        ])
    }

    func rememberSearch(_ query: String, communityId: UUID) async throws {
        try await acknowledge(.post, "communities", "/\(communityId)/search-suggestions", body: encode(SearchBody(query: query)))
    }

    func notificationPreference(_ communityId: UUID) async throws -> CommunityNotificationPreference {
        try await send(path: "/\(communityId)/notification-preferences")
    }

    func saveNotificationPreference(_ preference: CommunityNotificationPreference, communityId: UUID) async throws {
        try await acknowledge(.patch, "communities", "/\(communityId)/notification-preferences", body: encode(preference))
    }

    func challenges(in communityId: UUID, activeMineOnly: Bool = false) async throws -> [CommunityChallengeResponse] {
        let query = activeMineOnly ? [
            URLQueryItem(name: "status", value: "active"), URLQueryItem(name: "mine", value: "true"),
        ] : []
        let response: CommunityItems<CommunityChallengeResponse> = try await send(
            path: "/\(communityId)/challenges", queryItems: query
        )
        return response.items
    }

    func challenge(_ challengeId: UUID) async throws -> CommunityChallengeResponse {
        try await send(resource: "challenges", path: "/\(challengeId)")
    }

    func createChallenge(_ input: CommunityChallengeRequest, communityId: UUID) async throws -> CommunityChallengeResponse {
        try await send(method: .post, path: "/\(communityId)/challenges", body: encode(input))
    }

    func joinChallenge(_ challengeId: UUID) async throws {
        try await acknowledge(.post, "challenges", "/\(challengeId)/participants")
    }

    func leaveChallenge(_ participantId: UUID) async throws {
        try await acknowledge(.delete, "challenge-participations", "/\(participantId)")
    }

    func bookmarkChallenge(_ challengeId: UUID, selected: Bool) async throws {
        try await acknowledge(.put, "challenges", "/\(challengeId)/bookmark", body: encode(SelectionBody(selected: selected)))
    }

    func challengeProgress(_ challengeId: UUID, week: Bool = false) async throws -> CommunityChallengeProgress {
        try await send(resource: "challenges", path: "/\(challengeId)/progress",
                       queryItems: [URLQueryItem(name: "period", value: week ? "week" : "all")])
    }

    func challengeRecords(_ challengeId: UUID, mine: Bool = false) async throws -> [CommunityChallengeRecord] {
        let response: CommunityItems<CommunityChallengeRecord> = try await send(
            resource: "challenges", path: "/\(challengeId)/records",
            queryItems: [URLQueryItem(name: "mine", value: String(mine))]
        )
        return response.items
    }

    func saveChallengeRecord(_ participantId: UUID, completed: Bool, comment: String, imageUrl: String?) async throws {
        let body = ChallengeRecordBody(
            recordDate: CommunityDay.text(.now), result: completed ? "completed" : "failed",
            comment: comment, imageUrl: imageUrl
        )
        try await acknowledge(.post, "challenge-participations", "/\(participantId)/records", body: encode(body))
    }

    func events(_ communityId: UUID, status: String? = nil, mine: Bool = false, saved: Bool = false) async throws -> [CommunityEventResponse] {
        var query = [URLQueryItem(name: "mine", value: String(mine)), URLQueryItem(name: "saved", value: String(saved))]
        if let status { query.append(URLQueryItem(name: "status", value: status)) }
        let response: CommunityItems<CommunityEventResponse> = try await send(path: "/\(communityId)/events", queryItems: query)
        return response.items
    }

    func event(_ eventId: UUID) async throws -> CommunityEventResponse {
        try await send(resource: "community-events", path: "/\(eventId)")
    }

    func createEvent(_ input: CommunityEventRequest, communityId: UUID) async throws -> CommunityEventResponse {
        try await send(method: .post, path: "/\(communityId)/events", body: encode(input))
    }

    func setEventAttendance(_ eventId: UUID, selected: Bool) async throws {
        try await acknowledge(.post, "community-events", "/\(eventId)/participants", body: encode(SelectionBody(selected: selected)))
    }

    func setEventBookmark(_ eventId: UUID, selected: Bool) async throws {
        try await acknowledge(.put, "community-events", "/\(eventId)/bookmark", body: encode(SelectionBody(selected: selected)))
    }

    private func acknowledge(_ method: HTTPMethod, _ resource: String, _ path: String, body: Data? = nil) async throws {
        let _: CommunityEmptyResponse = try await send(method: method, resource: resource, path: path, body: body)
    }

    private func encode(_ value: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(value)
    }
}

private struct InviteBody: Encodable {
    let inviteeId: UUID
    enum CodingKeys: String, CodingKey { case inviteeId = "invitee_id" }
}

private struct InvitationBody: Encodable { let status: CommunityInvitationResponse.Status }
private struct VisibilityBody: Encodable { let visibility: CommunityVisibility }
private struct CommentBody: Encodable { let content: String }
private struct SelectionBody: Encodable { let selected: Bool }
private struct SearchBody: Encodable { let query: String }

private struct PostEditBody: Encodable {
    let input: CreatePostRequest
    private enum CodingKeys: String, CodingKey {
        case title, content
        case imageUrl = "image_url"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(input.title, forKey: .title)
        try container.encode(input.content, forKey: .content)
        try container.encode(input.imageUrl, forKey: .imageUrl)
    }
}

private struct ReportBody: Encodable {
    let targetType: ReportTarget
    let targetId: UUID
    let reason: String

    enum CodingKeys: String, CodingKey {
        case targetType = "target_type"
        case targetId = "target_id"
        case reason
    }
}

private struct ChallengeRecordBody: Encodable {
    let recordDate: String
    let result: String
    let comment: String
    let imageUrl: String?

    enum CodingKeys: String, CodingKey {
        case recordDate = "record_date"
        case result, comment
        case imageUrl = "image_url"
    }
}
