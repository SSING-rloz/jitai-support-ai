//
//  CommunityAPISmoke.swift
//  Rapport
//

import Foundation

@main
struct CommunityAPISmoke {
    static func main() async throws {
        let baseUrl = CommandLine.arguments.dropFirst().first.flatMap(URL.init(string:))
            ?? URL(string: "http://127.0.0.1:8000")!
        let a = CommunityAPIClient(demoUser: .a, baseUrl: baseUrl)
        let b = CommunityAPIClient(demoUser: .b, baseUrl: baseUrl)

        let publicGroup = try await a.createCommunity(.init(
            name: UUID().uuidString, description: "공개 가입 확인", visibility: .public
        ))
        let directJoin = try await b.joinCommunity(publicGroup.communityId)
        let publicPosts = try await b.listPosts(communityId: publicGroup.communityId, category: .free, sort: .oldest)
        precondition(directJoin.status == .joined && publicPosts.items.isEmpty)

        let name = "C++ & 산책 " + UUID().uuidString
        let group = try await a.createCommunity(.init(
            name: name, description: "A/B 확인용 모임", visibility: .public, memberLimit: 2
        ))
        precondition(group.isJoined && group.memberCount == 1 && group.category == nil)
        let found = try await b.searchCommunities(query: name)
        precondition(found.items.map(\.communityId) == [group.communityId])
        let initial = try await b.communityDetail(group.communityId)
        precondition(!initial.isJoined)

        do {
            _ = try await b.listPosts(communityId: group.communityId)
            preconditionFailure("가입 전에는 게시판을 열 수 없어야 합니다.")
        } catch CommunityAPIError.http(statusCode: 403, detail: let detail) {
            precondition(detail == "모임 가입 후 이용할 수 있습니다.")
        }

        _ = try await a.updateVisibility(.private, communityId: group.communityId)
        let invitation = try await a.invite(communityId: group.communityId, userId: CommunityDemoUser.b.id)
        let pending = try await b.invitations()
        precondition(pending.contains { $0.id == invitation.id && $0.status == .pending })
        try await b.respond(to: invitation.id, status: .accepted)
        let groups = try await b.myCommunities()
        precondition(groups.items.contains { $0.communityId == group.communityId && $0.isJoined })

        let draft = try await a.saveDraft(.init(
            communityId: group.communityId, draftId: nil, postId: nil, title: "공지 초안",
            content: "", imageUrl: nil, postType: .notice
        ))
        precondition(draft.model.isNotice == true)
        try await a.deleteDraft(draft.draftId)

        let post = try await a.createPost(
            communityId: group.communityId, input: .init(title: "C++ & 산책", content: "첫 글")
        )
        let results = try await b.searchPosts(communityId: group.communityId, query: "C++ &", page: 1)
        precondition(results.items.map(\.post.postId) == [post.postId])
        try await b.addComment(postId: post.postId, content: "반가워요", replyingTo: nil)
        try await b.setPostSelection(post.postId, bookmarked: false, selected: true)
        try await b.setPostSelection(post.postId, bookmarked: true, selected: true)
        let state = try await a.boardState(group.communityId)
        precondition(state.members.count == 2 && state.comments.count == 1)
        precondition(state.posts.first?.likeCount == 1 && state.posts.first?.bookmarked == false)

        let day = CommunityDay.text(.now)
        let challenge = try await a.createChallenge(.init(
            title: "같이 산책", description: "하루 10분", startDate: day,
            endDate: day, verificationType: "메모", imageUrl: nil
        ), communityId: group.communityId)
        try await b.joinChallenge(challenge.id)
        let joined = try await b.challenge(challenge.id)
        guard let participantId = joined.participantId, joined.isActive else {
            preconditionFailure("참여 정보를 받지 못했습니다.")
        }
        try await b.saveChallengeRecord(participantId, completed: true, comment: "완료", imageUrl: nil)
        let progress = try await b.challengeProgress(challenge.id)
        let history = try await a.challengeRecords(challenge.id)
        precondition(progress.todayCompleted && progress.completedCount == 1 && history.first?.userId == CommunityDemoUser.b.id)

        let future = Date.now.addingTimeInterval(3600)
        let event = try await a.createEvent(.init(
            title: "산책 일정", description: "공원에서 만나요", location: "공원", imageUrl: nil,
            startsAt: future, endsAt: future.addingTimeInterval(3600)
        ), communityId: group.communityId)
        try await b.setEventAttendance(event.id, selected: true)
        try await b.setEventBookmark(event.id, selected: true)
        let attendees = try await a.event(event.id).attendees
        let saved = try await b.events(group.communityId, saved: true)
        precondition(attendees.count == 2 && saved.map(\.id) == [event.id])

        try await b.saveNotificationPreference(.init(enabled: true, notificationTime: "08:30"), communityId: group.communityId)
        let preference = try await b.notificationPreference(group.communityId)
        let notices = try await b.notifications()
        precondition(preference.enabled && preference.notificationTime == "08:30:00")
        precondition(notices.contains { $0.communityId == group.communityId && $0.category == .invitation })

        try await b.leaveCommunity(group.communityId)
        do {
            _ = try await b.boardState(group.communityId)
            preconditionFailure("탈퇴 후 비공개 게시판을 열 수 없어야 합니다.")
        } catch CommunityAPIError.http(statusCode: 404, detail: _) {}

        print("Community Swift HTTP smoke passed: invitations, board, challenges, events, notifications, and permissions")
    }
}
