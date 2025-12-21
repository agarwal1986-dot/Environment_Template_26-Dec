# backend/api/app.py
import os

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

app = FastAPI()


# ---- Health & Root ---------------------------------------------------
@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/")
def root() -> dict[str, str]:
    return {"message": "Agentic mStock Trading Platform API"}


# ---------------------------------------------------------------------


# ---- Optional Torch-based scorer ------------------------------------
SCORER = None
SCORER_IN_DIM = 80
TORCH_AVAILABLE = False

try:
    # Import Torch only if present (do NOT crash the API if missing)
    import torch  # type: ignore

    from backend.ml.torch_mlp import load_scorer

    TORCH_AVAILABLE = True
    print("[startup] Torch import OK")
except Exception as ex:
    print(f"[startup] Torch not available or failed to load: {ex}")

MODEL_PATH = os.environ.get("SCORER_MODEL_PATH", "/app/models/scorer.pt")
if TORCH_AVAILABLE and os.path.isfile(MODEL_PATH):
    try:
        SCORER = load_scorer(MODEL_PATH, in_dim=SCORER_IN_DIM, hidden=128)
        print(f"[startup] Loaded Torch scorer from {MODEL_PATH}")
    except Exception as ex:
        print(f"[startup] Failed to load model: {ex}")
else:
    print(f"[startup] Torch or model missing; scorer path={MODEL_PATH}")
# ---------------------------------------------------------------------


# ---- ML endpoint (safe gating) --------------------------------------
class ScoreRequest(BaseModel):
    # length must be SCORER_IN_DIM (default 80)
    features: list[float]


class ScoreResponse(BaseModel):
    # probability 0..1
    score: float


@app.post("/ml/score", response_model=ScoreResponse)
def ml_score(req: ScoreRequest) -> ScoreResponse:
    if SCORER is None or not TORCH_AVAILABLE:
        raise HTTPException(
            status_code=503,
            detail="ML scorer raise HTTPException(status_code=503, ML scorer not available (no model or torch not installed)",
        )

    if len(req.features) != SCORER_IN_DIM:
        raise HTTPException(status_code=400, detail=f"features must be length {SCORER_IN_DIM}")

    # Torch inference
    with torch.no_grad():
        x = torch.tensor([req.features], dtype=torch.float32)  # [1, 80]
        logit = SCORER(x)  # [1, 1]
        prob = torch.sigmoid(logit).item()
    return ScoreResponse(score=prob)


# ---------------------------------------------------------------------


# ---- Secrets & DB config --------------------------------------------
def read_secret(path: str | None, default: str | None = None) -> str | None:
    """Read secret from a file (Docker secrets), fallback to default if not found."""
    if not path:
        return default
    try:
        with open(path, encoding="utf-8") as f:
            return f.read().strip()
    except Exception:
        return default


DB_HOST = os.getenv("DB_HOST", "postgres")
DB_PORT = int(os.getenv("DB_PORT", "5432"))  # fixed typo
DB_NAME = os.getenv("DB_NAME", "trade_db")
DB_USER = os.getenv("DB_USER", "trade_user")
DB_PASSWORD = os.getenv("DB_PASSWORD") or read_secret(os.getenv("DB_PASSWORD_FILE"), None)

# (Optionally initialize your DB client here with retries)
