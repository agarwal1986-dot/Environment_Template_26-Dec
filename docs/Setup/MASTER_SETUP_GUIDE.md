# Master Setup Guide
## Agentic mStock Trading Platform - Complete Windows Installation Guide

<!-- ============================================================================
PURPOSE:
  This is the comprehensive setup guide for installing and configuring
  the Agentic mStock Trading Platform on Windows systems. It provides
  step-by-step instructions for all prerequisites and components.

WHO IS THIS FOR:
  - New developers setting up the project for the first time
  - System administrators deploying the platform
  - Anyone who needs to understand the complete setup process

WHAT IT COVERS:
  This document merges your step list with finalized instructions and covers:
- Git + GitHub Desktop
- Python 3.11 + pipx + Poetry
- VS Code (extensions, Copilot)
- Docker Desktop with WSL2 backend (no Hyper‑V needed)
- Qt 6 (LGPL, desktop‑only)
- CMake + Ninja
- Project initialization (git init, venv)
- Hybrid dependency system (Poetry + pip requirements) with **cryptography**
- One‑click driver script
- Docker Compose services (Qdrant, Postgres, pgAdmin)
- Optional: build and run the backend container
============================================================================ -->

---

## A. PREREQUISITES

- Windows 10/11, admin rights, ~20–30 GB free space
- Internet access (VS Code marketplace enabled)

---

## B. INSTALL & VERIFY TOOLS

### 1) Git

Download from: https://git-scm.com/download/win

**Configuration:**
- Add to PATH
- Use bundled OpenSSH
- Checkout as‑is, commit Unix‑style
- Enable Credential Manager

**Verify:**
```bash
git --version
```

### 2) GitHub Desktop (optional)

Create/sign in to a repo

### 3) Python 3.11

Download from: https://www.python.org/downloads/windows/

**Configuration:**
- Add Python to PATH
- Install for all users

**Verify:**
```bash
python --version
python -m pip install --upgrade pip
python -m pip install pipx
python -m pipx --version
python -m pipx ensurepath
python -m pipx install poetry
```

**Optional tools:**
```bash
pipx install httpie
pipx install mypy
pipx install black
pipx install ruff
```

### 4) VS Code

Download from: https://code.visualstudio.com/

**Install extensions:**
- Python (ms-python.python)
- C/C++ (ms-vscode.cpptools)
- CMake Tools (ms-vscode.cmake-tools)
- GitHub Copilot (GitHub.copilot)
- Docker (ms-azuretools.vscode-docker)
- YAML (redhat.vscode-yaml)

Sign in with GitHub for Copilot.

### 5) Docker Desktop

Download from: https://www.docker.com/products/docker-desktop/

**Configuration:**
- Use **WSL2 backend** (no Hyper‑V required)
- Ensure WSL2 installed: `wsl --install`
- Set default version: `wsl --set-default-version 2`
- Check: `wsl --list --verbose`
- In Docker Desktop → Settings → General: Use WSL 2 based engine
- In Resources → WSL Integration: enable your distro (e.g., Ubuntu)

**Verify:**
```bash
docker context use default
docker info
docker compose version
```

### 6) Qt 6 (Open‑Source, LGPL)

Download from: https://www.qt.io/download-open-source

**Configuration:**
- Select Qt 6.x (e.g., 6.10.x), Components: Widgets, WebSockets, Network
- Choose MinGW 64‑bit or MSVC 64‑bit toolchain

**Example environment (PowerShell):**
```powershell
$env:QTDIR = "C:\Qt\6.10.1\mingw_64"
$env:Path += ";C:\Qt\6.10.1\mingw_64;C:\Qt\6.10.1\mingw_64\bin"
qmake --version
```

### 7) CMake

Download latest from: https://cmake.org/download/

### 8) Ninja

```bash
python -m pip install ninja
```

**Verify:**
```bash
cmake --version
ninja --version
```

---

## C. PROJECT INIT (REPO + VENV)

### 1) Initialize repo (VS Code terminal or PowerShell):

```bash
git init
```

### 2) Create & activate virtual env:

```bash
python -m venv .venv
.\.venv\Scripts\activate
```

---

## D. HYBRID DEPENDENCIES (POETRY + PIP)

We use Poetry for local development and export pip requirement files for Docker/CI.

### 1) Place the provided bundle in your project root (from dependency-setup-hybrid-v2.zip):

- `pyproject.toml`
- `requirements/` (role-based sets)
- `scripts/` (sync scripts + driver)
- `docker/docker-compose.yml`
- guide.txt (and this MASTER guide)

### 2) Install via Poetry (local dev):

```bash
poetry install --with api,db,vector,ml,dev
```

### 3) Export pip files (when needed for Docker/CI):

**PowerShell:**
```powershell
.\scripts\sync_requirements.ps1
```

**Bash:**
```bash
bash scripts/sync_requirements.sh
```

### 4) Edit m.Stock SDK sources (before building images):

Edit `requirements/broker-mstock.txt`, e.g.:
```
mStock-TradingApi-A @ git+https://github.com/MiraeAsset-mStock/pytradingapi-typeA.git@main
mStock-TradingApi-B @ git+https://github.com/MiraeAsset-mStock/pytradingapi-typeB.git@main
```

### 5) (Optional) Install pip set locally:

```bash
pip install -r requirements/all.txt
```

**Note:** `cryptography==43.0.3` is included in base for app-level encryption.

---

## E. ONE‑CLICK DRIVER SCRIPT (Windows)

Run once from PowerShell:
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\driver.ps1
```

**What it does:**
1. Checks Git, Python, pipx, Poetry, Docker
2. `poetry install --with api,db,vector,ml,dev`
3. Exports pip requirements into `requirements/`
4. `docker compose -f docker/docker-compose.yml up -d`
5. Prints status and next steps

---

## F. DOCKER SERVICES (COMPOSE)

**File:** `docker/docker-compose.yml`

**Services:**
- `qdrant` → http://localhost:6333
- `postgres`
- `pgadmin` → http://localhost:8081 (login per compose environment)

### pgAdmin register server:

- **Host:** postgres
- **User:** trade_user
- **Pass:** trade_password
- **Port:** 5432

### Compose commands:

```bash
docker compose up -d
docker compose ps
docker compose down
```

### Networking (inside compose):

- **Postgres DSN:** `postgresql+psycopg://trade_user:trade_password@postgres:5432/trade_db`
- **Qdrant URL:** `http://qdrant:6333`

---

## G. BACKEND HEALTH ENDPOINT (EXAMPLE)

**File:** `backend/api/app.py`

```python
from fastapi import FastAPI
app = FastAPI()

@app.get("/health")
def health():
    return {"status": "ok"}
```

**Run locally (example):**
```bash
poetry run uvicorn backend.api.app:app --host 127.0.0.1 --port 8585
```

**Visit:**
- http://localhost:8585/health
- http://localhost:8585/docs

---

## H. OPTIONAL: BUILD & RUN BACKEND CONTAINER

### 1) Ensure you have a Dockerfile and .dockerignore

### 2) Build image:

```bash
docker build -t trading-platform:latest .
```

### 3) Run container (mapping FastAPI's 8585):

```bash
docker run --rm -it -p 8585:8585 trading-platform:latest
```

### 4) Test:

http://localhost:8585/docs

---

## I. WSL2 / DOCKER QUICK CHECKS

```bash
wsl --status
docker
docker context ls
docker context use default
docker version
```

---

## J. TESTING & VERIFICATION

### Testing Driver Script

After running the driver script, verify that everything is set up correctly:

#### Step 1: Test in Dry-Run Mode (Safe - No Changes)

```powershell
# Navigate to project root
cd C:\Agentic_MSTOCK_QT6

# Run driver.bat in test mode
.\scripts\driver.ps1 -DryRun
```

**What to Check:**
- ✅ Script should show: `poetry install --with api,db,vector,ml,indicators,dev`
- ✅ Should validate all tools (Git, Python, Docker, Poetry)
- ✅ Should check for .env and secrets
- ✅ Should show what Docker operations would run
- ❌ **No actual changes** should be made

#### Step 2: Test Full Setup (Makes Changes)

**⚠️ Warning:** This will install dependencies and start Docker containers.

```powershell
# Run full setup
.\scripts\driver.ps1
```

**What Happens:**
1. ✅ Installs Poetry if needed
2. ✅ Installs all dependency groups including `indicators`
3. ✅ Exports requirements (including `indicators.txt`)
4. ✅ Validates .env and secrets
5. ✅ Builds Docker image (with TA-Lib C library)
6. ✅ Starts all containers
7. ✅ Performs health checks

### Verification Checklist

#### Poetry Installation

```powershell
# Check if indicators group is installed
poetry show --group indicators
```

**Expected Output:**
```
TA-Lib          0.4.28  Technical Analysis Library
pandas-ta       0.4.71b0  Pandas Technical Analysis
```

#### Requirements Export

```powershell
# Check if indicators.txt was created
ls requirements/auto_generated/indicators.txt

# Check if all.txt includes indicators
cat requirements/auto_generated/all.txt
```

**Expected in all.txt:**
```
-r base.txt
-r api.txt
-r db-postgres.txt
-r vector.txt
-r ml-light.txt
-r indicators.txt    ← Should be here
-r dev.txt
-r broker-mstock.txt
```

#### Docker Build

```powershell
# Check Docker build logs for TA-Lib installation
docker compose -f docker/docker-compose.yml logs api | Select-String -Pattern "TA-Lib|ta-lib"
```

**Expected:**
- Should see TA-Lib C library compilation
- Should see TA-Lib Python package installation
- Should see pandas-ta installation

#### Container Verification

```powershell
# Check if containers are running
docker compose -f docker/docker-compose.yml ps

# Test TA-Lib in container
docker exec api python -c "import talib; print('TA-Lib version:', talib.__version__)"

# Test pandas-ta in container
docker exec api python -c "import pandas_ta as ta; print('pandas-ta imported successfully')"
```

### Complete Verification Checklist

**Pre-Test:**
- [ ] Project root directory: `C:\Agentic_MSTOCK_QT6`
- [ ] Docker Desktop running
- [ ] Poetry installed: `poetry --version`

**Dry-Run Test:**
- [ ] `driver.ps1 -DryRun` runs without errors
- [ ] Shows `indicators` in poetry install command
- [ ] Validates all tools correctly
- [ ] No actual changes made

**Full Setup Test:**
- [ ] `driver.ps1` completes successfully
- [ ] Poetry installs `indicators` group
- [ ] `requirements/auto_generated/indicators.txt` created
- [ ] `requirements/auto_generated/all.txt` includes indicators
- [ ] Docker image builds with TA-Lib
- [ ] All containers start successfully
- [ ] TA-Lib works in container
- [ ] pandas-ta works in container

### Dependency Flow Verification

**Important:** The driver script uses `pyproject.toml` as the source of truth, NOT `requirements/requirements.txt`.

**Flow:**
1. **Poetry Install** → Reads from `pyproject.toml` (includes indicators group)
2. **Export Script** → Exports from Poetry to `requirements/auto_generated/indicators.txt`
3. **Docker Build** → Installs from `requirements/auto_generated/all.txt` (includes indicators)

**Verification:**
```powershell
# 1. Check pyproject.toml has indicators
cat pyproject.toml | Select-String "indicators"

# 2. Check Poetry installed indicators
poetry show --group indicators

# 3. Check export created indicators.txt
ls requirements/auto_generated/indicators.txt

# 4. Check all.txt includes indicators
cat requirements/auto_generated/all.txt | Select-String "indicators"

# 5. Verify in Docker
docker exec api python -c "import talib; print('TA-Lib:', talib.__version__)"
docker exec api python -c "import pandas_ta; print('pandas-ta: OK')"
```

**Note:** `requirements/requirements.txt` is documentation only. Changes there won't be automatically installed unless you also update `pyproject.toml`.

---

## K. TIPS & TROUBLESHOOTING

- **VS Code extensions missing** → Settings: enable online services, clear proxy, reload window
- **Docker fails to start** → ensure WSL2 installed and enabled in Docker Desktop
- **Poetry not found** → `pipx install poetry`, then restart terminal
- **On Windows, prefer Poetry** for solving dependency conflicts; export pip sets for Docker

---

## L. WHAT'S NEXT

- Generate project bootstrap (backend scaffold + Qt6 GUI + Dockerfile)
- Implement m.Stock hybrid integration: Type‑A REST (orders) + Type‑B WS (binary market data)
- Implement token refresh daemon + WS subscription batcher
- Add VS Code and Cursor presets for build/run/debug

---

**End of Master Setup Guide**

