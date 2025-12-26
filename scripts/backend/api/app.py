# ============================================================================
# app.py
# Agentic mStock Trading Platform - FastAPI Backend Application
# ============================================================================
# PURPOSE:
#   This is the main FastAPI application for the Agentic mStock Trading Platform.
#   It provides REST API endpoints for health checks, ML model inference,
#   and serves as the backend service for the trading platform.
#
# WHAT IT DOES:
#   1. Provides health check endpoint (/health) for container monitoring
#   2. Provides root endpoint (/) with platform information
#   3. Loads and serves ML model (ScorerMLP) for trading signal scoring
#   4. Provides ML inference endpoint (/ml/score) for feature scoring
#   5. Configures database connection settings (PostgreSQL)
#
# ENDPOINTS:
#   GET /health: Health check endpoint (returns {"status": "ok"})
#   GET /: Root endpoint (returns platform information)
#   POST /ml/score: ML model inference endpoint
#     - Request: {"features": [float, ...]} (must be 80 features)
#     - Response: {"score": float} (probability 0.0 to 1.0)
#
# USAGE:
#   Run locally with uvicorn:
#     poetry run uvicorn scripts.backend.api.app:app --host 127.0.0.1 --port 8585
#
#   Or via Docker (automatically started by docker-compose):
#     docker compose up api
#
#   Access API documentation:
#     http://localhost:8585/docs (Swagger UI)
#     http://localhost:8585/redoc (ReDoc)
#
# CONFIGURATION:
#   Environment variables:
#     - SCORER_MODEL_PATH: Path to ML model file (default: /app/models/scorer.pt)
#     - DB_HOST: PostgreSQL host (default: postgres)
#     - DB_PORT: PostgreSQL port (default: 5432)
#     - DB_NAME: Database name (default: trade_db)
#     - DB_USER: Database user (default: trade_user)
#     - DB_PASSWORD: Database password (from env or DB_PASSWORD_FILE)
#     - DB_PASSWORD_FILE: Path to file containing database password (Docker secrets)
#
# DEPENDENCIES:
#   - fastapi: Web framework
#   - pydantic: Data validation
#   - torch: PyTorch (optional, for ML model)
#
# NOTE:
#   - ML model loading is optional - API will work without it (returns 503 for /ml/score)
#   - Model is loaded at startup if available
#   - Database connection is configured but not initialized (add client as needed)
#   - Supports Docker secrets via DB_PASSWORD_FILE for secure password handling
# ============================================================================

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
    import torch

    from scripts.backend.ml.MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY.torch_mlp import load_scorer

    TORCH_AVAILABLE = True
    print("✅ [startup] Torch import OK")
except Exception as ex:
    print(f"⚠️  [startup] Torch not available or failed to load: {ex}")

MODEL_PATH = os.environ.get("SCORER_MODEL_PATH", "/app/models/scorer.pt")
if TORCH_AVAILABLE and os.path.isfile(MODEL_PATH):
    try:
        SCORER = load_scorer(MODEL_PATH, in_dim=SCORER_IN_DIM, hidden=128)
        print(f"✅ [startup] Loaded Torch scorer from {MODEL_PATH}")
    except Exception as ex:
        print(f"❌ [startup] Failed to load model: {ex}")
else:
    print(f"⚠️  [startup] Torch or model missing; scorer path={MODEL_PATH}")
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
