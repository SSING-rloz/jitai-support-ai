//
//  ChallengeReminderSettingsStoreㅊ.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import Foundation

// MARK: - 챌린지 알림 설정 데이터

struct ChallengeReminderSettings: Codable, Equatable {

    // 기본값: 알림 ON, 오후 11:30
    var isEnabled: Bool = true
    var hour: Int = 23
    var minute: Int = 30

    // 화면에서 보여줄 시간
    var timeText: String {

        let period = hour < 12 ? "오전" : "오후"

        let displayHour = hour % 12 == 0
            ? 12
            : hour % 12

        let displayMinute = String(
            format: "%02d",
            minute
        )

        return "\(period) \(displayHour):\(displayMinute)"
    }
}

// MARK: - 모임별, 사용자별 알림 설정 저장소

enum ChallengeReminderSettingsStore {

    private static func storageKey(
        communityId: UUID,
        userId: UUID
    ) -> String {

        "rapport.challenge.reminder.\(communityId.uuidString).\(userId.uuidString)"
    }

    // MARK: - 설정 불러오기

    static func load(
        communityId: UUID,
        userId: UUID
    ) -> ChallengeReminderSettings {

        let key = storageKey(
            communityId: communityId,
            userId: userId
        )

        guard let data = UserDefaults.standard.data(
            forKey: key
        ),
        let settings = try? JSONDecoder().decode(
            ChallengeReminderSettings.self,
            from: data
        ) else {

            return ChallengeReminderSettings()
        }

        return settings
    }

    // MARK: - 설정 저장하기
    // J31에서 사용 예정

    static func save(
        _ settings: ChallengeReminderSettings,
        communityId: UUID,
        userId: UUID
    ) throws {

        let key = storageKey(
            communityId: communityId,
            userId: userId
        )

        let data = try JSONEncoder().encode(
            settings
        )

        UserDefaults.standard.set(
            data,
            forKey: key
        )
    }
}
