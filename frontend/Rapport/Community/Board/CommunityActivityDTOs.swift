//
//  CommunityActivityDTOs.swift
//  Rapport
//

import Foundation

struct CommunityItems<Item: Decodable & Sendable>: Decodable, Sendable {
    let items: [Item]
}

struct CommunityEmptyResponse: Decodable, Sendable {}

extension CommunityDemoUser {
    var id: UUID {
        switch self {
        case .a: UUID(uuidString: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa")!
        case .b: UUID(uuidString: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb")!
        }
    }

    var other: Self { self == .a ? .b : .a }

    static var selected: Self {
        ProcessInfo.processInfo.environment["RAPPORT_DEMO_USER"].flatMap(Self.init(rawValue:)) ?? .a
    }
}

extension CommunityResponse {
    var model: Community {
        Community(
            communityId: communityId, name: name, description: description, image: image,
            rules: rules, memberLimit: memberLimit, visibility: visibility, ownerId: ownerId,
            category: category ?? ""
        )
    }
}

extension CommunityPostResponse {
    var model: CommunityPost {
        CommunityPost(
            postId: postId, communityId: communityId, authorId: authorId, title: title,
            content: content, imageUrl: imageUrl, createdAt: createdAt, updatedAt: updatedAt
        )
    }
}

struct CommunityInvitationResponse: Decodable, Identifiable, Sendable {
    enum Status: String, Codable, Sendable {
        case pending = "PENDING"
        case accepted = "ACCEPTED"
        case rejected = "REJECTED"
    }

    var id: UUID { invitationId }
    let invitationId: UUID
    let communityId: UUID
    let communityName: String
    let communityDescription: String
    let inviterNickname: String
    let status: Status

    enum CodingKeys: String, CodingKey {
        case invitationId = "invitation_id"
        case communityId = "community_id"
        case communityName = "community_name"
        case communityDescription = "community_description"
        case inviterNickname = "inviter_nickname"
        case status
    }
}

struct CommunityNotificationResponse: Decodable, Identifiable, Sendable {
    enum Category: String, Decodable, Sendable {
        case invitation, challenge, event, community
    }

    var id: UUID { notificationId }
    let notificationId: UUID
    let communityId: UUID
    let category: Category
    let title: String
    let body: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case notificationId = "notification_id"
        case communityId = "community_id"
        case category, title, body
        case createdAt = "created_at"
    }
}

struct CommunityMemberResponse: Decodable, Sendable {
    let member: CommunityMember
    let nickname: String

    init(from decoder: Decoder) throws {
        member = try CommunityMember(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        nickname = try container.decode(String.self, forKey: .nickname)
    }

    private enum CodingKeys: String, CodingKey { case nickname }
}

struct CommunityBoardPost: Decodable, Sendable {
    let post: CommunityPostResponse
    let liked: Bool
    let bookmarked: Bool
    let likeCount: Int

    init(from decoder: Decoder) throws {
        post = try CommunityPostResponse(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        liked = try container.decode(Bool.self, forKey: .liked)
        bookmarked = try container.decode(Bool.self, forKey: .bookmarked)
        likeCount = try container.decode(Int.self, forKey: .likeCount)
    }

    private enum CodingKeys: String, CodingKey {
        case liked, bookmarked
        case likeCount = "like_count"
    }
}

struct CommunityBoardComment: Decodable, Sendable {
    let comment: CommunityComment
    let nickname: String
    let parentCommentId: UUID?
    let mentionedUserId: UUID?

    init(from decoder: Decoder) throws {
        comment = try CommunityComment(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        nickname = try container.decode(String.self, forKey: .nickname)
        parentCommentId = try container.decodeIfPresent(UUID.self, forKey: .parentCommentId)
        mentionedUserId = try container.decodeIfPresent(UUID.self, forKey: .mentionedUserId)
    }

    private enum CodingKeys: String, CodingKey {
        case nickname = "author_nickname"
        case parentCommentId = "parent_comment_id"
        case mentionedUserId = "mentioned_user_id"
    }
}

struct CommunityDraftRequest: Encodable {
    let communityId: UUID
    let draftId: UUID?
    let postId: UUID?
    let title: String
    let content: String
    let imageUrl: String?
    let postType: CommunityPostResponse.PostType

    enum CodingKeys: String, CodingKey {
        case communityId = "community_id"
        case draftId = "draft_id"
        case postId = "post_id"
        case title, content
        case imageUrl = "image_url"
        case postType = "post_type"
    }
}

struct CommunityDraftResponse: Decodable, Sendable {
    let draftId: UUID
    let communityId: UUID
    let authorId: UUID
    let postId: UUID?
    let title: String
    let content: String
    let imageUrl: String?
    let postType: CommunityPostResponse.PostType
    let savedAt: Date

    var model: LocalPostDraft {
        LocalPostDraft(draftId: draftId, communityId: communityId, authorId: authorId, postId: postId,
                       title: title, content: content, imageUrl: imageUrl, updatedAt: savedAt, isNotice: postType == .notice)
    }

    enum CodingKeys: String, CodingKey {
        case draftId = "draft_id"
        case communityId = "community_id"
        case authorId = "author_id"
        case postId = "post_id"
        case title, content
        case imageUrl = "image_url"
        case postType = "post_type"
        case savedAt = "saved_at"
    }
}

struct CommunitySearchSuggestions: Decodable, Sendable {
    struct Entry: Decodable, Sendable {
        let query: String
        let searchedAt: Date

        enum CodingKeys: String, CodingKey {
            case query
            case searchedAt = "searched_at"
        }
    }
    let recent: [Entry]
    let popular: [String]
}

struct CommunityBoardState: Decodable, Sendable {
    let members: [CommunityMemberResponse]
    let posts: [CommunityBoardPost]
    let comments: [CommunityBoardComment]
    let drafts: [CommunityDraftResponse]
    let searches: CommunitySearchSuggestions
}

struct CommunityPostSearchPage: Decodable, Sendable {
    let items: [CommunityBoardPost]
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case items
        case hasMore = "has_more"
    }
}

struct CommunityNotificationPreference: Codable, Sendable {
    let enabled: Bool
    let notificationTime: String

    enum CodingKeys: String, CodingKey {
        case enabled
        case notificationTime = "notification_time"
    }
}

struct CommunityChallengeRequest: Encodable {
    let title: String
    let description: String
    let startDate: String
    let endDate: String
    let verificationType: String
    let imageUrl: String?

    enum CodingKeys: String, CodingKey {
        case title, description
        case startDate = "start_date"
        case endDate = "end_date"
        case verificationType = "verification_type"
        case imageUrl = "image_url"
    }
}

struct CommunityChallengeResponse: Decodable, Identifiable, Sendable {
    var id: UUID { challengeId }
    let challengeId: UUID
    let communityId: UUID
    let title: String
    let description: String
    let startDate: String
    let endDate: String
    let verificationType: String
    let imageUrl: String?
    let participantCount: Int
    let participantId: UUID?
    let isActive: Bool
    let hasParticipated: Bool
    let bookmarked: Bool

    enum CodingKeys: String, CodingKey {
        case challengeId = "challenge_id"
        case communityId = "community_id"
        case title, description
        case startDate = "start_date"
        case endDate = "end_date"
        case verificationType = "verification_type"
        case imageUrl = "image_url"
        case participantCount = "participant_count"
        case participantId = "participant_id"
        case isActive = "is_active"
        case hasParticipated = "has_participated"
        case bookmarked
    }
}

struct CommunityChallengeProgress: Decodable, Sendable {
    let completedCount: Int
    let totalCount: Int
    let completionRate: Double
    let todayCompleted: Bool

    enum CodingKeys: String, CodingKey {
        case completedCount = "completed_count"
        case totalCount = "total_count"
        case completionRate = "completion_rate"
        case todayCompleted = "today_completed"
    }
}

struct CommunityChallengeRecord: Decodable, Identifiable, Sendable {
    var id: UUID { recordId }
    let recordId: UUID
    let userId: UUID
    let nickname: String
    let recordDate: String
    let isCompleted: Bool
    let comment: String
    let imageUrl: String?

    enum CodingKeys: String, CodingKey {
        case recordId = "record_id"
        case userId = "user_id"
        case nickname, comment
        case recordDate = "record_date"
        case isCompleted = "is_completed"
        case imageUrl = "image_url"
    }
}

struct CommunityEventRequest: Encodable {
    let title: String
    let description: String
    let location: String?
    let imageUrl: String?
    let startsAt: Date
    let endsAt: Date

    enum CodingKeys: String, CodingKey {
        case title, description, location
        case imageUrl = "image_url"
        case startsAt = "starts_at"
        case endsAt = "ends_at"
    }
}

struct CommunityEventResponse: Decodable, Identifiable, Sendable {
    struct Attendee: Decodable, Identifiable, Sendable {
        var id: UUID { userId }
        let userId: UUID
        let nickname: String

        enum CodingKeys: String, CodingKey {
            case userId = "user_id"
            case nickname
        }
    }

    var id: UUID { eventId }
    let eventId: UUID
    let title: String
    let description: String
    let location: String?
    let imageUrl: String?
    let startsAt: Date
    let endsAt: Date
    let isAttending: Bool
    let bookmarked: Bool
    let attendees: [Attendee]

    enum CodingKeys: String, CodingKey {
        case eventId = "event_id"
        case title, description, location, attendees, bookmarked
        case imageUrl = "image_url"
        case startsAt = "starts_at"
        case endsAt = "ends_at"
        case isAttending = "is_attending"
    }
}

enum CommunityMedia {
    static func reference(_ data: Data?, existing: String? = nil) -> String? {
        data.map { "data:image/jpeg;base64," + $0.base64EncodedString() } ?? existing
    }

    static func data(_ reference: String?) -> Data? {
        let prefix = "data:image/jpeg;base64,"
        guard let reference, reference.hasPrefix(prefix) else { return nil }
        return Data(base64Encoded: String(reference.dropFirst(prefix.count)))
    }
}

enum CommunityDay {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return calendar
    }

    static func text(_ date: Date) -> String {
        let fields = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", fields.year ?? 0, fields.month ?? 0, fields.day ?? 0)
    }

    static func date(_ value: String) -> Date? {
        let fields = value.split(separator: "-").compactMap { Int($0) }
        guard fields.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: fields[0], month: fields[1], day: fields[2]))
    }
}
