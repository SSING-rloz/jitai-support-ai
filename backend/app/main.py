from fastapi import FastAPI

app = FastAPI(title="Rapport API")


@app.get("/health")
def health_check():
    return {"status": "ok"}
