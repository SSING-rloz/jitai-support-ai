//
//  GroupStore.swift
//  Rapport
//  커뮤니티 정보 저장 -> j1, j4에서 동시에 사용 가능하도록
//  Created by yena on 11/27/26.
//

import SwiftUI
import Combine

// 모임 정보
struct JoinedGroup: Identifiable {
    var id: String { name }

    let name: String
    let description: String
    let members: String

    // 추가 정보
    var imageData: Data? = nil
    var interest: String = ""
    var maxMembers: Int? = nil
    var rules: String = ""
    var isPublic: Bool = true
}

// 모임 데이터 저장소
@MainActor
final class GroupStore: ObservableObject {

    @Published private(set) var joinedGroups: [JoinedGroup] = [
        JoinedGroup(
            name: "아침을 여는 사람들",
            description: "매일 작은 습관을 함께 만드는 모임",
            members: "멤버 12명"
        ),
        JoinedGroup(
            name: "마음 산책 모임",
            description: "오늘의 기분을 나누며 따뜻한 공감",
            members: "멤버 8명"
        ),
        JoinedGroup(
            name: "하루 한 줄 기록",
            description: "소중한 순간을 기록으로 남겨요",
            members: "멤버 6명"
        )
    ]

    // 가입 여부 확인
    func isJoined(_ groupName: String) -> Bool {
        joinedGroups.contains { $0.name == groupName }
    }

    
    // 모임 정보 가져오기
    func group(named name: String) -> JoinedGroup? {
        joinedGroups.first { $0.name == name }
    }

    // 모임 가입
    func join(_ groupName: String) {
        guard !isJoined(groupName) else { return }

        joinedGroups.append(
            JoinedGroup(
                name: groupName,
                description: "새롭게 가입한 모임이에요.",
                members: "멤버 12명"
            )
        )
    }

    // 모임 개설
    @discardableResult
    func createGroup(
        name: String,
        description: String,
        imageData: Data? = nil,
        interest: String = "",
        maxMembers: Int? = nil,
        rules: String = "",
        isPublic: Bool = true
    ) -> Bool {

        let trimmedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let trimmedDescription = description.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedName.isEmpty,
              !trimmedDescription.isEmpty,
              !isJoined(trimmedName) else {
            return false
        }

        let newGroup = JoinedGroup(
            name: trimmedName,
            description: trimmedDescription,
            members: "멤버 1명",
            imageData: imageData,
            interest: interest,
            maxMembers: maxMembers,
            rules: rules,
            isPublic: isPublic
        )

        joinedGroups.append(newGroup)
        return true
    }
}
