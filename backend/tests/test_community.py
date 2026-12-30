#
#  test_community.py
#  RapportTests
#

import os
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from pathlib import Path

from alembic.config import Config
from fastapi.testclient import TestClient

from alembic import command
from demo import build_app

# 테스트용 주소 및 요청 데이터
ROOT = "/api/v1/communities"
B = {"x-demo-user": "B"}
POST = {"title": "첫 산책", "content": "오늘도 함께 걸어요."}


# 모임과 게시판 기능 테스트
class CommunityTests(unittest.TestCase):
    # 실제 시연 데이터와 분리한 임시 데이터베이스 설정
    @classmethod
    def setUpClass(cls):
        folder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(folder.cleanup)
        url = "sqlite:///" + (Path(folder.name) / "test.db").as_posix()
        previous = os.environ.get("DATABASE_URL")
        os.environ["DATABASE_URL"] = url
        try:
            from app.database import engine

            if str(engine.url) != url:
                raise RuntimeError("별도 프로세스에서 테스트를 실행하세요.")
            cls.addClassCleanup(engine.dispose)
            command.upgrade(Config("alembic.ini"), "head")
            cls.client = TestClient(build_app())
            cls.addClassCleanup(cls.client.close)
        finally:
            if previous is None:
                del os.environ["DATABASE_URL"]
            else:
                os.environ["DATABASE_URL"] = previous

    # 테스트용 모임 개설 및 모임장 자동 가입 확인
    def make(self, **overrides):
        payload = dict(
            name="걸음", description="퇴근 후", visibility="public", category="산책"
        )
        response = self.client.post(ROOT, json=payload | overrides)
        self.assertEqual(response.status_code, 201, response.text)
        data = response.json()
        self.assertTrue(data["is_joined"])
        self.assertEqual(data["member_count"], 1)
        return ROOT + "/" + data["community_id"]

    # 가입 전후 게시판 접근과 두 사용자 간 글 공유 확인
    def test_full_demo(self):
        c = self.client
        group = self.make(member_limit=2)
        posts = group + "/posts"
        created = c.post(posts, json=POST)
        self.assertEqual(created.status_code, 201, created.text)
        detail = c.get(group, headers=B).json()
        self.assertFalse(detail["is_joined"])
        for query in ("걸음", "산책"):
            found = c.get(ROOT, params={"query": query}, headers=B).json()
            self.assertIn(detail, found["items"])
        self.assertEqual(c.get(posts, headers=B).status_code, 403)
        self.assertEqual(c.post(posts, headers=B, json=POST).status_code, 403)
        result = c.post(group + "/join", headers=B)
        self.assertEqual(result.status_code, 200, result.text)
        self.assertEqual(c.post(group + "/join", headers=B).status_code, 409)
        detail = c.get(group, headers=B).json()
        self.assertEqual(detail["member_count"], 2)
        self.assertIn(detail, c.get(ROOT + "/me", headers=B).json()["items"])
        self.assertEqual(c.get(posts, headers=B).json()["items"], [created.json()])
        self.assertEqual(c.post(posts, headers=B, json=POST).status_code, 201)
        self.assertEqual(len(c.get(posts).json()["items"]), 2)

    # 정원 초과 및 비공개 모임 접근 제한 확인
    def test_limits_and_private(self):
        c = self.client
        full = self.make(member_limit=1)
        self.assertEqual(c.post(full + "/join", headers=B).status_code, 409)
        hidden = self.make(visibility="private", name="비밀산책")
        self.assertEqual(c.get(hidden).status_code, 200)
        self.assertEqual(c.get(ROOT + "?query=비밀", headers=B).json()["items"], [])
        self.assertEqual(c.get(hidden, headers=B).status_code, 404)
        self.assertEqual(c.post(hidden + "/join", headers=B).status_code, 404)
        self.assertEqual(c.get(hidden + "/posts", headers=B).status_code, 404)

    # 동일 사용자의 동시 가입 요청 중 한 건만 처리되는지 확인
    def test_double_join(self):
        group = self.make()

        def join(_):
            return self.client.post(group + "/join", headers=B).status_code

        with ThreadPoolExecutor(2) as pool:
            self.assertEqual(sorted(pool.map(join, range(2))), [200, 409])
        self.assertEqual(self.client.get(group).json()["member_count"], 2)

    # 글 입력값 검사 및 페이지별 조회 결과 확인
    def test_validation_and_paging(self):
        c = self.client
        posts = self.make() + "/posts"
        for invalid in (
            {"title": "   "},
            {"author_id": "other"},
            {"post_type": "notice"},
        ):
            self.assertEqual(c.post(posts, json=POST | invalid).status_code, 422)
        self.assertEqual(c.get(posts + "?page=0").status_code, 422)
        for i in range(21):
            result = c.post(posts, json=POST | {"title": str(i)})
            self.assertEqual(result.status_code, 201)
        first = c.get(posts).json()
        self.assertTrue(first["has_more"])
        self.assertEqual(len(first["items"]), 20)
        self.assertEqual(first["items"][0]["title"], "20")
        last = c.get(posts + "?page=2&category=free").json()
        self.assertFalse(last["has_more"])
        self.assertEqual(last["items"][0]["title"], "0")
        self.assertEqual(c.get(posts + "?category=notice").json()["items"], [])

    def api(self, method, path, status=200, headers=None, **kwargs):
        response = self.client.request(method, path, headers=headers, **kwargs)
        self.assertEqual(response.status_code, status, response.text)
        return response.json() if response.content else None

    def test_invitations_permissions_and_preferences(self):
        group = self.make(visibility="private", member_limit=2, name="초대 전용")
        invitees = "/api/v1/community-invitations"
        inbox = "/api/v1/community-notifications"
        b_id = "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb"
        self.api("GET", group + "/members", 404, B)
        created = self.api("POST", group + "/invitations", 201, json={"invitee_id": b_id})
        self.assertEqual(self.api("POST", group + "/invitations", 201, json={"invitee_id": b_id}), created)
        pending = self.api("GET", invitees + "/me", headers=B)["items"]
        self.assertIn(created, pending)
        self.assertNotIn(created, self.api("GET", invitees + "/me")["items"])
        self.assertTrue(any(n["category"] == "invitation" for n in self.api("GET", inbox, headers=B)["items"]))
        invite = invitees + "/" + created["invitation_id"]
        self.api("PATCH", invite, 404, json={"status": "ACCEPTED"})
        self.api("PATCH", invite, headers=B, json={"status": "REJECTED"})
        self.api("PATCH", invite, 409, B, json={"status": "ACCEPTED"})
        self.api("POST", group + "/invitations", 201, json={"invitee_id": b_id})
        accepted = self.api("PATCH", invite, headers=B, json={"status": "ACCEPTED"})
        self.assertTrue(accepted["responsed_at"])
        self.assertEqual(self.api("PATCH", invite, headers=B, json={"status": "ACCEPTED"}), accepted)
        self.assertNotIn(created["invitation_id"], [i["invitation_id"] for i in self.api("GET", invitees + "/me", headers=B)["items"]])
        self.assertEqual(self.api("GET", group, headers=B)["member_count"], 2)

        preference = group + "/notification-preferences"
        self.assertFalse(self.api("GET", preference, headers=B)["enabled"])
        self.api("PATCH", preference, headers=B, json={"enabled": True, "notification_time": "08:15"})
        self.assertEqual(self.api("GET", preference, headers=B), {"enabled": True, "notification_time": "08:15:00"})
        self.assertFalse(self.api("GET", preference)["enabled"])
        self.api("PATCH", group + "/visibility", 403, B, json={"visibility": "public"})
        self.api("PATCH", group + "/visibility", json={"visibility": "public"})
        roster = self.api("GET", group + "/members")["items"]
        member = next(m for m in roster if m["user_id"] == b_id)
        self.api("DELETE", group + "/members/" + member["member_id"], 403, B)
        self.api("DELETE", group + "/members/me", 403)
        self.assertTrue(self.api("DELETE", group + "/members/me", headers=B)["left"])
        self.api("GET", group + "/board", 403, B)
        self.api("POST", group + "/join", headers=B)
        self.api("DELETE", group + "/members/" + member["member_id"], 204)
        self.assertFalse(self.api("GET", group, headers=B)["is_joined"])

    def test_board_activity(self):
        group = self.make()
        group_id = group.split("/")[-1]
        posts = "/api/v1/community-posts"
        drafts = "/api/v1/community-post-drafts"
        self.api("GET", group + "/board", 403, B)
        self.api("POST", group + "/join", headers=B)
        notice = self.api("POST", group + "/posts/notices", 201, json=POST)
        self.assertEqual(notice["post_type"], "notice")
        self.api("POST", group + "/posts/notices", 403, B, json=POST)
        draft = self.api("POST", drafts, 201, json={"community_id": group_id, "title": "C++ & 산책"})
        self.assertEqual(self.api("GET", drafts, headers=B, params={"community_id": group_id})["items"], [])
        self.assertIn(draft, self.api("GET", drafts, params={"community_id": group_id})["items"])
        self.api("DELETE", drafts + "/" + draft["draft_id"], 404, B)
        post = self.api("POST", drafts + "/" + draft["draft_id"] + "/publish", 201,
                        json={"title": "C++ & 산책", "content": "오늘도 함께 걸어요."})
        self.assertEqual(self.api("GET", drafts, params={"community_id": group_id})["items"], [])
        notice_draft = {"community_id": group_id, "title": "다음 공지", "post_type": "notice"}
        self.api("POST", drafts, 403, B, json=notice_draft)
        saved_notice = self.api("POST", drafts, 201, json=notice_draft)
        self.assertEqual(saved_notice["post_type"], "notice")
        published_notice = self.api("POST", drafts + "/" + saved_notice["draft_id"] + "/publish", 201, json=POST)
        self.assertEqual(published_notice["post_type"], "notice")
        uri = posts + "/" + post["post_id"]
        self.api("PATCH", uri, 403, B, json={"title": "변경"})
        self.api("PATCH", uri, json={"image_url": "data:image/jpeg;base64,AA=="})
        self.assertIsNone(self.api("PATCH", uri, json={"image_url": None})["image_url"])
        self.assertEqual(self.api("GET", uri, headers=B)["title"], post["title"])
        self.assertIn(post["post_id"], [item["post_id"] for item in self.api("GET", posts + "/me", params={"community_id": group_id})["items"]])

        result = self.api("GET", group + "/posts/search", headers=B, params={"query": "C++ &"})
        self.assertEqual([p["post_id"] for p in result["items"]], [post["post_id"]])
        for user in (None, B):
            self.api("POST", group + "/search-suggestions", 204, user, json={"query": "C++"})
        self.assertIn("c++", self.api("GET", group + "/search-suggestions", headers=B)["popular"])

        comment = self.api("POST", uri + "/comments", 201, B, json={"content": "반가워요"})
        reply = self.api("POST", "/api/v1/community-comments/" + comment["comment_id"] + "/replies",
                         201, json={"content": "감사합니다"})
        self.assertEqual(reply["parent_comment_id"], comment["comment_id"])
        self.assertEqual(reply["mentioned_user_id"], comment["author_id"])
        self.assertEqual(len(self.api("GET", uri + "/comments")["items"]), 2)
        self.assertEqual(self.api("POST", uri + "/likes", headers=B), {"liked": True, "like_count": 1})
        self.assertEqual(self.api("POST", uri + "/likes", headers=B, json={"selected": True})["like_count"], 1)
        self.assertTrue(self.api("POST", uri + "/bookmarks", headers=B, json={"selected": True})["bookmarked"])
        for tab in ("liked", "bookmarked", "commented"):
            items = self.api("GET", posts + "/me/activity", headers=B, params={"community_id": group_id, "type": tab})["items"]
            self.assertEqual([p["post_id"] for p in items], [post["post_id"]])
        state = self.api("GET", group + "/board", headers=B)
        self.assertEqual(len(state["members"]), 2)
        self.assertEqual(len(state["comments"]), 2)
        self.assertTrue(next(p for p in state["posts"] if p["post_id"] == post["post_id"])["bookmarked"])
        self.assertFalse(self.api("GET", uri)["liked"])
        self.assertEqual(self.api("POST", uri + "/likes", headers=B, json={"selected": False})["like_count"], 0)
        report = "/api/v1/community-reports"
        for target_type, target_id in (("post", post["post_id"]), ("comment", reply["comment_id"])):
            body = {"target_type": target_type, "target_id": target_id, "reason": "신고 사유"}
            self.api("POST", report, 201, B, json=body)
            self.api("POST", report, 409, B, json=body)
        self.api("DELETE", uri, 403, B)

        spare = self.api("POST", drafts, 201, json={"community_id": group_id})
        self.api("DELETE", drafts + "/" + spare["draft_id"], 204)
        self.api("DELETE", uri, 204)
        self.api("GET", uri, 404)

    def test_challenges_and_events(self):
        from app.services.community_challenges import today

        group = self.make()
        day = today()
        data = {"title": "공동 산책", "description": "하루 10분", "verification_type": "사진 또는 메모",
                "start_date": str(day - timedelta(days=1)), "end_date": str(day + timedelta(days=2))}
        challenge = self.api("POST", group + "/challenges", 201, json=data)
        cid = "/api/v1/challenges/" + challenge["challenge_id"]
        participant_a = challenge["participant_id"]
        self.assertTrue(challenge["is_active"])
        self.api("GET", cid, 403, B)
        self.api("POST", group + "/join", headers=B)
        self.assertIsNone(self.api("GET", cid, headers=B)["participant_id"])
        self.assertEqual(self.api("GET", group + "/challenges", headers=B, params={"mine": True})["items"], [])
        self.assertEqual(len(self.api("GET", group + "/challenges", params={"status": "active"})["items"]), 1)
        participant_b = self.api("POST", cid + "/participants", 201, B)["participant_id"]
        self.assertEqual(self.api("POST", cid + "/participants", 201, B)["participant_id"], participant_b)
        self.assertEqual(self.api("GET", cid)["participant_count"], 2)
        self.assertTrue(self.api("PUT", cid + "/bookmark", headers=B, json={"selected": True})["bookmarked"])
        self.assertFalse(self.api("GET", cid)["bookmarked"])
        checkin = "/api/v1/challenge-participations/"
        record = {"record_date": str(day), "result": "completed", "comment": "완료!"}
        self.api("POST", checkin + participant_a + "/records", 404, B, json=record)
        inserted = self.api("POST", checkin + participant_b + "/records", 201, B, json=record)
        updated = self.api("POST", checkin + participant_b + "/records", 201, B, json=record | {"comment": "수정"})
        self.assertEqual(inserted["record_id"], updated["record_id"])
        self.assertEqual(len(self.api("GET", cid + "/records")["items"]), 1)
        self.assertEqual(self.api("GET", cid + "/records", params={"mine": True})["items"], [])
        self.assertEqual(self.api("GET", cid + "/progress", headers=B)["completion_rate"], 0.25)
        self.assertTrue(self.api("GET", cid + "/progress", headers=B, params={"period": "week"})["today_completed"])
        self.api("DELETE", checkin + participant_b, 404)
        self.assertFalse(self.api("DELETE", checkin + participant_b, headers=B)["is_active"])
        self.api("POST", checkin + participant_b + "/records", 403, B, json=record)
        self.api("POST", group + "/challenges", 422, json=data | {"end_date": "2000-01-01"})

        now = datetime.now(timezone.utc)
        event = self.api("POST", group + "/events", 201, json={
            "title": "주말 산책", "description": "공원에서 만나요", "location": "공원",
            "starts_at": (now + timedelta(days=1)).isoformat(), "ends_at": (now + timedelta(days=1, hours=2)).isoformat(),
            "image_url": "data:image/jpeg;base64,AA==",
        })
        url = "/api/v1/community-events/" + event["event_id"]
        self.assertEqual(len(self.api("GET", group + "/events", headers=B, params={"status": "upcoming"})["items"]), 1)
        self.assertEqual(self.api("GET", url, headers=B)["attendees"], event["attendees"])
        self.assertTrue(self.api("POST", url + "/participants", headers=B)["is_attending"])
        self.assertEqual(len(self.api("GET", url)["attendees"]), 2)
        self.assertTrue(self.api("PUT", url + "/bookmark", headers=B, json={"selected": True})["bookmarked"])
        self.assertEqual(len(self.api("GET", group + "/events", headers=B, params={"saved": True})["items"]), 1)
        self.assertEqual(len(self.api("GET", group + "/events", headers=B, params={"mine": True})["items"]), 1)
        self.api("POST", url + "/participants", headers=B, json={"selected": False})
        self.assertEqual(len(self.api("GET", url)["attendees"]), 1)
        self.api("DELETE", group + "/members/me", headers=B)
        self.api("GET", url, 403, B)
        self.api("GET", cid + "/records", 403, B)

    # 일반 서버의 시연 계정 차단 및 API 7개 등록 확인
    def test_demo_isolation(self):
        from app.main import app

        with TestClient(app) as normal:
            self.assertEqual(normal.get(ROOT, headers=B).status_code, 401)
        paths = self.client.get("/openapi.json").json()["paths"]
        for path, methods in (
            (ROOT, ("get", "post")),
            (ROOT + "/me", ("get",)),
            (ROOT + "/{communityId}", ("get",)),
            (ROOT + "/{communityId}/join", ("post",)),
            (ROOT + "/{communityId}/posts", ("get", "post")),
        ):
            self.assertTrue(set(methods).issubset(paths[path]))
        operations = [op for path, methods in paths.items() if path.startswith("/api/v1/") for op in methods.values()]
        for op in operations:
            names = [p["name"] for p in op["parameters"]]
            self.assertEqual(names.count("x-demo-user"), 1)
