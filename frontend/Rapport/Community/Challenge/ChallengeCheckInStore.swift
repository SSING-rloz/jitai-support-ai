//
//  ChallengeCheckInStore.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import Foundation

// MARK: - 날짜별 챌린지 인증 모델

struct ChallengeCheckIn: Identifiable, Codable {
    let id: UUID
    let communityId: UUID
    let challengeTitle: String
    let date: Date
    let achieved: Bool
    let memo: String
    let photoFileName: String?
    var authorName: String? = nil
}

// MARK: - 시연용 기기 내 인증 저장소

enum ChallengeCheckInStore {

    private static let key = "rapport.challenge.checkins.v1"

    private static func loadAll() throws -> [ChallengeCheckIn] {
        guard let data = UserDefaults.standard.data(forKey: key) else {
            return []
        }

        return try JSONDecoder().decode(
            [ChallengeCheckIn].self,
            from: data
        )
    }

    // 챌린지별 인증 내역
    static func records(
        communityId: UUID,
        title: String
    ) -> [ChallengeCheckIn] {

        let all = (try? loadAll()) ?? []

        return all.filter {
            $0.communityId == communityId &&
            $0.challengeTitle == title
        }
        .sorted { $0.date > $1.date }
    }

    // 오늘 저장한 인증 조회
    static func today(
        communityId: UUID,
        title: String
    ) -> ChallengeCheckIn? {

        records(
            communityId: communityId,
            title: title
        ).first {
            Calendar.current.isDateInToday($0.date)
        }
    }

    // MARK: - 인증 저장

    // 같은 날 재인증하면 기존 기록 수정
    static func save(
        communityId: UUID,
        title: String,
        achieved: Bool,
        memo: String,
        newPhotoData: Data?,
        removePhoto: Bool
    ) throws {

        var all = try loadAll()
        let now = Date()

        let index = all.firstIndex {
            $0.communityId == communityId &&
            $0.challengeTitle == title &&
            Calendar.current.isDate(
                $0.date,
                inSameDayAs: now
            )
        }

        let old = index.map { all[$0] }

        var photoName = removePhoto
            ? nil
            : old?.photoFileName

        var createdPhotoName: String?

        // 새 사진이 있으면 앱 내부 파일로 저장
        if let newPhotoData {

            let fileName = UUID().uuidString + ".jpg"

            let url = try photoDirectory()
                .appendingPathComponent(fileName)

            try newPhotoData.write(
                to: url,
                options: .atomic
            )

            photoName = fileName
            createdPhotoName = fileName
        }

        let record = ChallengeCheckIn(
            id: old?.id ?? UUID(),
            communityId: communityId,
            challengeTitle: title,
            date: now,
            achieved: achieved,
            memo: memo.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            photoFileName: photoName
        )

        if let index {
            all[index] = record
        } else {
            all.append(record)
        }

        do {
            let encoded = try JSONEncoder().encode(all)

            UserDefaults.standard.set(
                encoded,
                forKey: key
            )
        } catch {

            // 기록 저장이 실패하면 새 사진 정리
            if let createdPhotoName {
                try? FileManager.default.removeItem(
                    at: photoDirectory()
                        .appendingPathComponent(createdPhotoName)
                )
            }

            throw error
        }

        // 사진 교체 또는 삭제 시 이전 사진 정리
        if let oldName = old?.photoFileName,
           oldName != photoName,
           let directory = try? photoDirectory() {

            try? FileManager.default.removeItem(
                at: directory.appendingPathComponent(oldName)
            )
        }
    }

    // MARK: - 사진 파일 불러오기

    static func photoData(fileName: String?) -> Data? {

        guard let fileName,
              let directory = try? photoDirectory() else {
            return nil
        }

        return try? Data(
            contentsOf: directory.appendingPathComponent(fileName)
        )
    }

    // MARK: - 챌린지 전체 기간 계산

    static func totalDays(period: String) -> Int {

        let parts = period
            .replacingOccurrences(of: "–", with: "~")
            .components(separatedBy: "~")
            .map {
                $0.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
            }

        guard parts.count == 2 else {
            return 14
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(
            identifier: "Asia/Seoul"
        )
        formatter.dateFormat = "yyyy.M.d"
        formatter.isLenient = false

        guard let start = formatter.date(from: parts[0]),
              let end = formatter.date(from: parts[1]),
              let days = Calendar.current.dateComponents(
                [.day],
                from: start,
                to: end
              ).day,
              days >= 0 else {
            return 14
        }

        return days + 1
    }

    // MARK: - 사진 저장 폴더

    private static func photoDirectory() throws -> URL {

        let root = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )

        let directory = root.appendingPathComponent(
            "ChallengeCheckInPhotos",
            isDirectory: true
        )

        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )

        return directory
    }
}
