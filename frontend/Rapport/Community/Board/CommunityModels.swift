//
//  CommunityModels.swift
//  Rapport
//

import Foundation

// 모임 공개 범위
enum CommunityVisibility: String, Codable, Sendable {
    case `public`
    case `private`
}

// 모임 멤버 권한
enum MemberRole: String, Codable, Sendable {
    case owner
    case member
}

// 모임 정보
struct Community: Identifiable, Codable, Sendable {
    var id: UUID { communityId }

    let communityId: UUID
    var name: String
    var description: String
    var image: String?
    var rules: String?
    var memberLimit: Int?
    var visibility: CommunityVisibility
    let ownerId: UUID
    var category: String

    // 데이터 명세의 필드명 연결
    enum CodingKeys: String, CodingKey {
        case communityId = "community_id"
        case name, description, image, rules, visibility, category
        case memberLimit = "member_limit"
        case ownerId = "owner_id"
    }
}

// 모임 가입 정보
struct CommunityMember: Identifiable, Codable, Sendable {
    var id: UUID { memberId }

    let memberId: UUID
    let communityId: UUID
    let userId: UUID
    var role: MemberRole
    var joinedAt: Date
    var isActive: Bool

    // 데이터 명세의 필드명 연결
    enum CodingKeys: String, CodingKey {
        case memberId = "member_id"
        case communityId = "community_id"
        case userId = "user_id"
        case role
        case joinedAt = "joined_at"
        case isActive = "is_active"
    }
}

// 게시글 정보
struct CommunityPost: Identifiable, Codable, Sendable {
    var id: UUID { postId }

    let postId: UUID
    let communityId: UUID
    let authorId: UUID
    var title: String
    var content: String
    var imageUrl: String?
    let createdAt: Date
    var updatedAt: Date

    // 데이터 명세의 필드명 연결
    enum CodingKeys: String, CodingKey {
        case postId = "post_id"
        case communityId = "community_id"
        case authorId = "author_id"
        case title, content
        // 첨부 이미지 경로
        case imageUrl = "image_url"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

// 댓글 정보
struct CommunityComment: Identifiable, Codable, Sendable {
    var id: UUID { commentId }

    let commentId: UUID
    let postId: UUID
    let authorId: UUID
    var content: String
    let createdAt: Date
    var updatedAt: Date

    // 데이터 명세의 필드명 연결
    enum CodingKeys: String, CodingKey {
        case commentId = "comment_id"
        case postId = "post_id"
        case authorId = "author_id"
        case content
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}


// 게시판 메뉴 종류
enum BoardSection: String, CaseIterable, Identifiable {
    case all = "전체"
    case free = "자유"
    case challenge = "챌린지"
    case mine = "내 글"
    var id: String { rawValue }
}

// 내 글 메뉴 종류
enum PostTab: String, CaseIterable, Identifiable, Hashable {
    case written = "내가 쓴 글"
    case saved = "저장한 글"
    case liked = "좋아요"
    case commented = "댓글"
    var id: String { rawValue }
    var fullTitle: String {
        switch self {
        case .liked: return "좋아요 누른 글"
        case .commented: return "댓글 단 글"
        default: return rawValue
        }
    }
    var symbol: String {
        switch self {
        case .written: return "pencil.line"
        case .saved: return "bookmark"
        case .liked: return "heart"
        case .commented: return "bubble.left.and.bubble.right"
        }
    }
}

// 새 글, 수정 글, 임시저장 글 구분
enum PostEditorSource: Hashable {
    case new
    case post(UUID)
    case draft(UUID)
}

// 게시판 화면 이동 경로
enum BoardRoute: Hashable {
    case detail(UUID)
    case editor(PostEditorSource)
    case search
    case myPosts(PostTab)
}

// 모임 정보와 챌린지 화면 이동 요청
enum CommunityNavigationRequest {
    case challengeBoard(UUID)
    case challengeDetail(UUID)
    case groupInfo(UUID)
}

// 예시 사용자 프로필
struct LocalUser: Identifiable, Codable, Sendable {
    var id: UUID { userId }
    let userId: UUID
    let name: String
    var imageUrl: String? = nil
}

// 사용자별 좋아요 및 저장 관계
struct LocalSelection: Codable, Hashable, Sendable {
    let userId: UUID
    let targetId: UUID
}

// 임시저장 글 정보
struct LocalPostDraft: Identifiable, Codable, Sendable {
    var id: UUID { draftId }
    let draftId: UUID
    let communityId: UUID
    let authorId: UUID
    let postId: UUID?
    var title: String
    var content: String
    var imageUrl: String?
    var updatedAt: Date
    var isNotice: Bool? = nil
}

// 원댓글과 답글 대상 연결
struct LocalReplyLink: Codable, Sendable {
    let commentId: UUID
    let parentCommentId: UUID
    let mentionedUserId: UUID
}

// 사용자별 최근 검색어
struct LocalSearch: Codable, Sendable {
    let communityId: UUID
    let userId: UUID
    let query: String
    let searchedAt: Date
}

// 신고 대상 종류
enum ReportTarget: String, Codable, Sendable {
    case post
    case comment
}

// 기기에 저장하는 신고 정보
struct LocalReport: Codable, Sendable {
    let reportId: UUID
    let reporterId: UUID
    let targetId: UUID
    let targetType: ReportTarget
    let reason: String
    let createdAt: Date
}

// 챌린지 미리보기 정보
struct LocalChallengeCard: Identifiable, Codable, Sendable {
    var id: UUID { challengeId }
    let challengeId: UUID
    let communityId: UUID
    let title: String
    let period: String
    let participantText: String
    let symbol: String
}

// 데이터 명세에 없는 로컬 화면 정보
struct LocalCommunityState: Codable, Sendable {
    var users: [LocalUser] = []
    var noticePostIds: Set<UUID> = []
    var savedPosts: Set<LocalSelection> = []
    var likedPosts: Set<LocalSelection> = []
    var drafts: [LocalPostDraft] = []
    var replyLinks: [LocalReplyLink] = []
    var searches: [LocalSearch] = []
    var reports: [LocalReport] = []
    var challengeCards: [LocalChallengeCard] = []
    var savedChallenges: Set<LocalSelection> = []
    var popularSearches: [String] = ["스터디", "여행", "자격증", "산책"]
    var images: [String: Data] = [:]
}

// 커뮤니티 전체 저장 데이터
struct CommunitySnapshot: Codable, Sendable {
    var schemaVersion = 2
    var communities: [Community] = []
    var members: [CommunityMember] = []
    var posts: [CommunityPost] = []
    var comments: [CommunityComment] = []
    var local = LocalCommunityState()
}

extension Date {
    // 한국 시간 기준 날짜 표시
    var communityDateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.timeZone = TimeZone(identifier: "Asia/Seoul")
        formatter.dateFormat = "yyyy.MM.dd"
        return formatter.string(from: self)
    }
}
