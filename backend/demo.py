#
#  demo.py
#  Rapport
#

import argparse
import os
from datetime import datetime, timezone
from pathlib import Path
from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, FastAPI, Header

# 시연에서 함께 사용하는 사용자 정보
ACCOUNTS = {
    "A": (UUID("aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"), "산책하는 하루"),
    "B": (UUID("bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb"), "반가운 이웃"),
}


# 요청마다 A 또는 B 사용자 선택
def demo_user(x_demo_user: Annotated[Literal["A", "B"], Header()] = "A") -> UUID:
    return ACCOUNTS[x_demo_user][0]


# 로컬 시연용 서버 구성
def build_app():
    from app.core.community_auth import current_user_id
    from app.database import SessionLocal
    from app.main import health_check
    from app.models import User
    from app.routers.community import router

    # 처음 실행할 때 시연 계정 등록
    with SessionLocal.begin() as db:
        for key, (uid, nickname) in ACCOUNTS.items():
            login = f"rapport-demo-{key}"
            existing = db.get(User, uid)
            if existing is None:
                db.add(
                    User(
                        user_id=uid,
                        user_self_id=login,
                        nickname=nickname,
                        created_at=datetime.now(timezone.utc),
                        password_hash="!disabled",
                    )
                )
            elif existing.user_self_id != login:
                raise RuntimeError("시연용 ID와 기존 사용자가 겹칩니다.")
    app = FastAPI(title="Rapport · J 로컬 데모")
    app.add_api_route("/health", health_check, methods=["GET"])
    app.include_router(router, dependencies=[Depends(demo_user)])
    # 시연 서버에서만 공통 로그인 대신 선택한 계정 사용
    app.dependency_overrides[current_user_id] = demo_user
    return app


# 시연 환경 설정 및 서버 실행
def main():
    import uvicorn
    from alembic.config import Config

    from alembic import command

    parser = argparse.ArgumentParser()
    database = parser.add_mutually_exclusive_group()
    database.add_argument("--postgres", action="store_true")
    database.add_argument("--sqlite", type=Path, help="시연에 사용할 SQLite 파일")
    parser.add_argument("--port", type=int, default=8000)
    args = parser.parse_args()
    os.chdir(Path(__file__).resolve().parent)
    # PostgreSQL 사용 시 시연 전용 데이터베이스 확인
    if args.postgres:
        url = os.getenv("DEMO_DATABASE_URL", "")
        if not url.startswith("postgresql+psycopg://") or not url.endswith(
            "/rapport_demo"
        ):
            parser.error("DEMO_DATABASE_URL에 전용 rapport_demo DB 주소를 설정하세요.")
        os.environ["DATABASE_URL"] = url
    else:
        # 기본 설정은 프로젝트 폴더의 SQLite 파일 사용
        path = args.sqlite or Path("rapport_demo.sqlite3")
        os.environ["DATABASE_URL"] = "sqlite:///" + path.as_posix()
    # 누락된 테이블 생성 후 서버 시작
    command.upgrade(Config("alembic.ini"), "head")
    app = build_app()
    print(f"Swagger: http://127.0.0.1:{args.port}/docs  |  x-demo-user: A 또는 B")
    uvicorn.run(app, host="127.0.0.1", port=args.port)


if __name__ == "__main__":
    main()
