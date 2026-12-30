//
//  CommunityAPIDTOs.swift
//  Rapport
//

import Foundation

// 로컬 데모 서버의 사용자 선택
enum CommunityDemoUser: String, Sendable {
    case a = "A"
    case b = "B"
}

// 모임 개설 요청
struct CreateCommunityRequest: Encodable, Sendable {
    let name: String
    let description: String
    let visibility: CommunityVisibility
    var category: String? = nil
    var memberLimit: Int? = nil
    var rules: String? = nil
    var image: String? = nil

    enum CodingKeys: String, CodingKey {
        case name, description, visibility, category, rules, image
        case memberLimit = "member_limit"
    }
}

// 모임 정보와 요청한 사용자의 가입 상태
struct CommunityResponse: Decodable, Sendable {
    let communityId: UUID
    let ownerId: UUID
    let name: String
    let description: String
    let visibility: CommunityVisibility
    let category: String?
    let memberLimit: Int?
    let rules: String?
    let image: String?
    let memberCount: Int
    let isJoined: Bool

    enum CodingKeys: String, CodingKey {
        case communityId = "community_id"
        case ownerId = "owner_id"
        case name, description, visibility, category, rules, image
        case memberLimit = "member_limit"
        case memberCount = "member_count"
        case isJoined = "is_joined"
    }
}

// 공개 모임 검색 및 내 모임 목록 응답
struct CommunityListResponse: Decodable, Sendable {
    let items: [CommunityResponse]
}

// 공개 모임 가입 응답
struct JoinCommunityResponse: Decodable, Sendable {
    enum Status: String, Decodable, Sendable {
        case joined
    }

    let status: Status
    let communityId: UUID
    let memberId: UUID

    enum CodingKeys: String, CodingKey {
        case status
        case communityId = "community_id"
        case memberId = "member_id"
    }
}

// 자유게시판 글 작성 요청
struct CreatePostRequest: Encodable, Sendable {
    let title: String
    let content: String
    var imageUrl: String? = nil

    enum CodingKeys: String, CodingKey {
        case title, content
        case imageUrl = "image_url"
    }
}

// 게시글 정보와 작성자 닉네임
struct CommunityPostResponse: Decodable, Sendable {
    enum PostType: String, Codable, Sendable {
        case free
        case notice
    }

    let postId: UUID
    let communityId: UUID
    let authorId: UUID
    let authorNickname: String
    let title: String
    let content: String
    let imageUrl: String?
    let postType: PostType
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case postId = "post_id"
        case communityId = "community_id"
        case authorId = "author_id"
        case authorNickname = "author_nickname"
        case title, content
        case imageUrl = "image_url"
        case postType = "post_type"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

// 게시글 목록 조회 조건
enum CommunityPostCategory: String, Sendable {
    case all
    case free
    case notice
}

enum CommunityPostSort: String, Sendable {
    case latest
    case oldest
}

// 게시글 목록 및 페이지 정보
struct CommunityPostListResponse: Decodable, Sendable {
    let items: [CommunityPostResponse]
    let page: Int
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case items, page
        case hasMore = "has_more"
    }
}
