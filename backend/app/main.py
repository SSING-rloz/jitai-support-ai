from fastapi import FastAPI

from app.routers.community import router as community_router

app = FastAPI(title="Rapport API")

# 모임 및 게시판 API 연결
app.include_router(community_router)


@app.get("/health")
def health_check():
    return {"status": "ok"}
