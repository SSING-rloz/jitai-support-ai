//
//  CommunityRepository.swift
//  Rapport
//

import Foundation

// 커뮤니티 데이터 저장 방식
protocol CommunityPersistence: Sendable {
    func load() async throws -> CommunitySnapshot?
    func save(_ snapshot: CommunitySnapshot) async throws
}

// 파일 입출력을 화면 처리와 분리한 저장소
actor LocalCommunityRepository: CommunityPersistence {
    private let fileUrl: URL

    // 로컬 저장 경로 설정
    init(fileUrl: URL? = nil) {
        let directory = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask
        )[0].appendingPathComponent("RapportCommunity", isDirectory: true)
        self.fileUrl = fileUrl ?? directory.appendingPathComponent("board-v2.json")
    }

    // 저장한 데이터 불러오기
    func load() throws -> CommunitySnapshot? {
        guard FileManager.default.fileExists(atPath: fileUrl.path) else { return nil }
        let data = try Data(contentsOf: fileUrl)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(CommunitySnapshot.self, from: data)
    }

    // 커뮤니티 데이터 저장
    func save(_ snapshot: CommunitySnapshot) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(snapshot)
        try FileManager.default.createDirectory(
            at: fileUrl.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        // 사진과 글 정보가 함께 반영되도록 파일 교체
        try data.write(to: fileUrl, options: .atomic)
    }
}

// 미리보기 및 테스트용 메모리 저장소
actor MemoryCommunityRepository: CommunityPersistence {
    private var snapshot: CommunitySnapshot?
    func load() -> CommunitySnapshot? { snapshot }
    func save(_ snapshot: CommunitySnapshot) { self.snapshot = snapshot }
}
