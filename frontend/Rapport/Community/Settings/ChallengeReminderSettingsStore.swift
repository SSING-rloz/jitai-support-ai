//
//  ChallengeReminderSettingsStoreㅊ.swift
//  Rapport
//
//  Created by yena on 12/17/26.
//


import Foundation
import UserNotifications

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

    static func fetch(
        api: CommunityAPIClient?, communityId: UUID, userId: UUID
    ) async throws -> ChallengeReminderSettings {
        guard let api else { return load(communityId: communityId, userId: userId) }
        let value = try await api.notificationPreference(communityId)
        let time = value.notificationTime.split(separator: ":").compactMap { Int($0) }
        guard time.count >= 2 else { throw CommunityError.unsupportedData }
        return ChallengeReminderSettings(isEnabled: value.enabled, hour: time[0], minute: time[1])
    }

    static func update(
        _ settings: ChallengeReminderSettings, api: CommunityAPIClient?, communityId: UUID, userId: UUID
    ) async throws {
        guard let api else {
            try save(settings, communityId: communityId, userId: userId)
            return
        }
        let center = UNUserNotificationCenter.current()
        if settings.isEnabled {
            guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                throw ReminderError.permissionDenied
            }
        }
        let value = CommunityNotificationPreference(
            enabled: settings.isEnabled,
            notificationTime: String(format: "%02d:%02d:00", settings.hour, settings.minute)
        )
        try await api.saveNotificationPreference(value, communityId: communityId)
        if settings.isEnabled {
            let content = UNMutableNotificationContent()
            content.title = "챌린지 인증"
            content.body = "오늘의 챌린지 기록을 남겨 보세요."
            content.sound = .default
            var date = DateComponents(hour: settings.hour, minute: settings.minute)
            date.timeZone = CommunityDay.calendar.timeZone
            let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
            try await center.add(UNNotificationRequest(
                identifier: storageKey(communityId: communityId, userId: userId), content: content, trigger: trigger
            ))
        } else {
            cancel(communityId: communityId, userId: userId)
        }
    }

    static func cancel(communityId: UUID, userId: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [storageKey(communityId: communityId, userId: userId)]
        )
    }

    private enum ReminderError: LocalizedError {
        case permissionDenied

        var errorDescription: String? { "기기 설정에서 Rapport의 알림을 허용해 주세요." }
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
