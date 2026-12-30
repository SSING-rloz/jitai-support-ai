from app.models.community import Community, CommunityMember, CommunityPost
from app.models.user import User

# 다른 파일에서 함께 사용하는 모델 목록
__all__ = ["Community", "CommunityMember", "CommunityPost", "User"]

# Alembic의 커뮤니티 활동 테이블 등록
from app.models import community_activity
