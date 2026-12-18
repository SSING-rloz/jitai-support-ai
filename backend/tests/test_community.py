#
#  test_community.py
#  RapportTests
#

import os
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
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

    # 일반 서버의 시연 계정 차단 및 API 7개 등록 확인
    def test_demo_isolation(self):
        from app.main import app

        with TestClient(app) as normal:
            self.assertEqual(normal.get(ROOT, headers=B).status_code, 401)
        paths = self.client.get("/openapi.json").json()["paths"]
        operations = [
            op
            for path, methods in paths.items()
            if path.startswith(ROOT)
            for op in methods.values()
        ]
        self.assertEqual(len(operations), 7)
        for op in operations:
            names = [p["name"] for p in op["parameters"]]
            self.assertEqual(names.count("x-demo-user"), 1)
