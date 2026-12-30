//
//  CommunityAPIClient.swift
//  Rapport
//

import Foundation

// 로컬 데모 서버의 모임 및 게시판 API
struct CommunityAPIClient: Sendable {
    private let demoUser: CommunityDemoUser
    private let baseUrl: URL
    private let session: URLSession

    init(
        demoUser: CommunityDemoUser = .a,
        baseUrl: URL = URL(string: "http://127.0.0.1:8000")!,
        session: URLSession = .shared
    ) {
        self.demoUser = demoUser
        self.baseUrl = baseUrl
        self.session = session
    }

    // J7 모임 개설
    func createCommunity(_ input: CreateCommunityRequest) async throws -> CommunityResponse {
        try await send(method: .post, body: JSONEncoder().encode(input))
    }

    // J3 공개 모임 검색
    func searchCommunities(query: String? = nil) async throws -> CommunityListResponse {
        let queryItems = query.map { [URLQueryItem(name: "query", value: $0)] } ?? []
        return try await send(queryItems: queryItems)
    }

    // J1 내 모임 조회
    func myCommunities() async throws -> CommunityListResponse {
        try await send(path: "/me")
    }

    // J4 모임 상세 조회
    func communityDetail(_ communityId: UUID) async throws -> CommunityResponse {
        try await send(path: "/\(communityId.uuidString)")
    }

    // J4 공개 모임 가입
    func joinCommunity(_ communityId: UUID) async throws -> JoinCommunityResponse {
        try await send(method: .post, path: "/\(communityId.uuidString)/join")
    }

    // J12 자유게시판 글 작성
    func createPost(communityId: UUID, input: CreatePostRequest) async throws -> CommunityPostResponse {
        try await send(
            method: .post,
            path: "/\(communityId.uuidString)/posts",
            body: JSONEncoder().encode(input)
        )
    }

    // J9, J10 게시글 목록 조회
    func listPosts(
        communityId: UUID,
        category: CommunityPostCategory = .all,
        page: Int = 1,
        sort: CommunityPostSort = .latest
    ) async throws -> CommunityPostListResponse {
        try await send(
            path: "/\(communityId.uuidString)/posts",
            queryItems: [
                URLQueryItem(name: "category", value: category.rawValue),
                URLQueryItem(name: "page", value: String(page)),
                URLQueryItem(name: "sort", value: sort.rawValue),
            ]
        )
    }

    enum HTTPMethod: String {
        case get = "GET"
        case post = "POST"
        case patch = "PATCH"
        case put = "PUT"
        case delete = "DELETE"
    }

    // 공통 헤더를 붙이고 HTTP 상태 확인 후 응답 변환
    func send<Response: Decodable>(
        method: HTTPMethod = .get,
        resource: String = "communities",
        path: String = "",
        queryItems: [URLQueryItem] = [],
        body: Data? = nil
    ) async throws -> Response {
        let endpoint = baseUrl.appending(path: "api/v1/\(resource)\(path)")
        guard var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) else {
            throw CommunityAPIError.invalidUrl
        }
        if !queryItems.isEmpty {
            components.queryItems = queryItems
            // FastAPI가 검색어의 '+'를 공백으로 해석하지 않도록 인코딩
            components.percentEncodedQuery = components.percentEncodedQuery?
                .replacingOccurrences(of: "+", with: "%2B")
        }
        guard let url = components.url else { throw CommunityAPIError.invalidUrl }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.httpMethod = method.rawValue
        request.setValue(demoUser.rawValue, forHTTPHeaderField: "x-demo-user")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = body
        }

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw CommunityAPIError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let error = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            throw CommunityAPIError.http(statusCode: httpResponse.statusCode, detail: error?.detail)
        }
        if data.isEmpty, let empty = CommunityEmptyResponse() as? Response { return empty }
        return try Self.makeDecoder().decode(Response.self, from: data)
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        // 서버가 보내는 소수 초가 있는 시각과 없는 시각을 모두 처리
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(value) {
                return date
            }
            if let date = try? Date.ISO8601FormatStyle().parse(value) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid ISO 8601 date")
        }
        return decoder
    }

    // FastAPI의 일반 오류와 입력 검증 오류 메시지
    private struct ErrorResponse: Decodable {
        private enum CodingKeys: String, CodingKey {
            case detail
        }

        private struct ValidationIssue: Decodable {
            let msg: String
        }

        let detail: String

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            if let message = try? container.decode(String.self, forKey: .detail) {
                detail = message
            } else {
                let issues = try container.decode([ValidationIssue].self, forKey: .detail)
                detail = issues.map(\.msg).joined(separator: "\n")
            }
        }
    }
}

// URLSession 전송 오류와 JSON 디코딩 오류는 호출자에게 그대로 전달
enum CommunityAPIError: LocalizedError {
    case invalidUrl
    case invalidResponse
    case http(statusCode: Int, detail: String?)

    var errorDescription: String? {
        switch self {
        case .invalidUrl:
            return "커뮤니티 서버 주소가 올바르지 않습니다."
        case .invalidResponse:
            return "커뮤니티 서버의 HTTP 응답을 확인할 수 없습니다."
        case let .http(statusCode, detail):
            if let detail, !detail.isEmpty { return detail }
            return "커뮤니티 요청에 실패했습니다. (HTTP \(statusCode))"
        }
    }
}
