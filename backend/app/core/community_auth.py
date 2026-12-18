#
#  community_auth.py
#  Rapport
#

from uuid import UUID

from fastapi import HTTPException


# 현재 사용자 ID 확인
def current_user_id() -> UUID:
    # 공통 로그인 연결 전 일반 서버의 커뮤니티 접근 제한
    raise HTTPException(401, "공통 인증 연결이 필요합니다.")
