//
//  CreatedChallengeStore.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import Foundation

// MARK: - J26에서 만든 챌린지

struct CreatedChallenge: Identifiable, Codable {

    let id: UUID
    let communityId: UUID
    let title: String
    let startDate: Date
    let endDate: Date
    let introduction: String
    let method: String
    let representativeImageName: String?
    let createdAt: Date

    var periodText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy.M.d"

        return "\(formatter.string(from: startDate)) ~ \(formatter.string(from: endDate))"
    }
}

// MARK: - 챌린지 생성 및 로컬 저장

enum CreatedChallengeStore {

    private static let storageKey =
        "rapport.challenge.created.v1"

    enum CreationError: LocalizedError {
        case duplicate
        case invalidPeriod

        var errorDescription: String? {
            switch self {
            case .duplicate:
                return "같은 제목의 챌린지가 이미 있어요."
            case .invalidPeriod:
                return "종료일은 시작일보다 빠를 수 없어요."
            }
        }
    }

    private static func loadAll() throws -> [CreatedChallenge] {

        guard let data = UserDefaults.standard.data(
            forKey: storageKey
        ) else {
            return []
        }

        return try JSONDecoder().decode(
            [CreatedChallenge].self,
            from: data
        )
    }

    // 해당 모임에서 생성된 챌린지 조회
    static func load(
        communityId: UUID
    ) -> [CreatedChallenge] {

        ((try? loadAll()) ?? [])
            .filter {
                $0.communityId == communityId
            }
            .sorted {
                $0.createdAt > $1.createdAt
            }
    }

    // MARK: - 새 챌린지 생성

    @discardableResult
    static func create(
        communityId: UUID,
        title: String,
        startDate: Date,
        endDate: Date,
        introduction: String,
        method: String,
        imageData: Data?
    ) throws -> CreatedChallenge {

        let calendar = Calendar.current

        let start = calendar.startOfDay(
            for: startDate
        )

        let end = calendar.startOfDay(
            for: endDate
        )

        guard start <= end else {
            throw CreationError.invalidPeriod
        }

        var all = try loadAll()

        let cleanedTitle = title.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !all.contains(where: {
            $0.communityId == communityId &&
            $0.title.caseInsensitiveCompare(
                cleanedTitle
            ) == .orderedSame
        }) else {
            throw CreationError.duplicate
        }

        // 선택한 대표 이미지는 별도 파일로 저장
        var imageName: String?

        if let imageData {

            let name = UUID().uuidString + ".jpg"

            let url = try imageDirectory()
                .appendingPathComponent(name)

            try imageData.write(
                to: url,
                options: .atomic
            )

            imageName = name
        }

        let challenge = CreatedChallenge(
            id: UUID(),
            communityId: communityId,
            title: cleanedTitle,
            startDate: start,
            endDate: end,
            introduction: introduction.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            method: method.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            representativeImageName: imageName,
            createdAt: Date()
        )

        all.append(challenge)

        do {

            let data = try JSONEncoder().encode(all)

            UserDefaults.standard.set(
                data,
                forKey: storageKey
            )

        } catch {

            // 저장 실패 시 새 이미지 파일 정리
            if let imageName,
               let directory = try? imageDirectory() {

                try? FileManager.default.removeItem(
                    at: directory.appendingPathComponent(
                        imageName
                    )
                )
            }

            throw error
        }

        return challenge
    }

    // MARK: - 이미지 저장 폴더

    private static func imageDirectory() throws -> URL {

        let root = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )

        let directory = root.appendingPathComponent(
            "CreatedChallengeImages",
            isDirectory: true
        )

        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )

        return directory
    }
}
