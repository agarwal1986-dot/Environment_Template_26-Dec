# Agentic mStock Trading Platform

A desktop trading platform built with **Qt6 (C++)** for GUI and **Python (FastAPI + asyncio)** for backend, integrating **m.Stock Type‑B WebSocket** for real-time market data and **Type‑A REST** for order execution. The platform features persistent vector search via **Qdrant** and an in‑memory **FAISS** hot index for ultra‑fast nearest‑neighbor operations, with ML-powered scoring capabilities.

---

## 📋 Table of Contents

- [Project Overview](#-project-overview)
- [Quick Start (One-Click Setup)](#-quick-start-one-click-setup) ⚡
- [Prerequisites](#-prerequisites)
- [Installation Guide](#-installation-guide)
- [Configuration](#-configuration)
- [Usage](#-usage)
- [Architecture](#-architecture)
  - [System Architecture](#system-architecture)
  - [m.Stock Broker Integration](#-mstock-broker-integration)
  - [Vector Architecture (Hot/Warm/Cold Tiers)](#-vector-architecture-hotwarmcold-tiers)
  - [Neural Network Architecture](#-neural-network-architecture)
  - [Chart Reading & Technical Analysis](#-chart-reading--technical-analysis)
  - [Real-Time Ingestion Pipeline](#-real-time-ingestion-pipeline)
  - [Agentic Workflow](#-agentic-workflow)
- [File Structure](#-file-structure)
- [Docker Services](#-docker-services)
- [Development](#-development)
- [Future Roadmap](#-future-roadmap)
- [Documentation](#-documentation)
- [Contributing](#-contributing)
- [Notes](#-notes)
- [Contact](#-contact)
- [License](#-license)

---

## 🎯 Project Overview

This is an **agentic trading platform** that combines:

- **Desktop GUI**: Qt6-based native application (C++)
- **Backend API**: FastAPI with async Python
- **Broker Integration**: m.Stock Type-A (REST) for orders, Type-B (WebSocket) for market data
- **Vector Search**: Qdrant for persistent storage, FAISS for in-memory hot indexing
- **ML Pipeline**: PyTorch-based models (MLP scorer, TSMixer for time series)
- **Database**: PostgreSQL 17 for transactional data
- **Security**: Application-level encryption using `cryptography`

**Key Features:**
- Real-time market data streaming via WebSocket
- ML-powered trade scoring and time series forecasting
- Hybrid vector search (hot/warm/cold tiers)
- Secure credential management with Docker secrets
- Comprehensive feature engineering pipeline

---

## ⚡ Quick Start (One-Click Setup)

**Fastest way to get started!** Use the automated setup script:

### Windows (PowerShell)

**✅ RECOMMENDED - Use the batch file wrapper (No execution policy issues!):**
```powershell
# Test mode (no changes - safe to run)
.\docs\driver.bat -DryRun

# Full setup (installs everything)
.\docs\driver.bat

# Setup without Docker
.\docs\driver.bat -SkipDocker

# Show help
.\docs\driver.bat -Help
```

**Why use `.bat` instead of `.ps1` directly?**
- PowerShell checks execution policy **before** parsing the script
- The `.ps1` file cannot bypass its own execution policy check
- The `.bat` wrapper uses `-ExecutionPolicy Bypass` flag, which works perfectly
- **Result**: `.bat` always works, `.ps1` may fail with "cannot be loaded" error

**Alternative: Direct PowerShell (if you prefer)**

**Method 1: Run with bypass flag (works like .bat)**
```powershell
# Test mode
powershell -ExecutionPolicy Bypass -File .\docs\driver.ps1 -DryRun

# Full setup
powershell -ExecutionPolicy Bypass -File .\docs\driver.ps1
```

**Method 2: Set policy for current session first**
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\docs\driver.ps1 -DryRun
.\docs\driver.ps1
```

**Method 3: Normal run (only works if policy already allows)**
```powershell
.\docs\driver.ps1 -DryRun
.\docs\driver.ps1
```

**💡 Tip**: Just use `.\docs\driver.bat` - it's the simplest and always works!

### PowerShell Profile Setup (Optional - For Convenience)

**What it does**: Adds convenient shortcuts to your PowerShell profile so you can run `setup` instead of `.\docs\driver.bat` from anywhere.

**When to run**: **One time only** - when you first set up the project, or whenever you want to add/update shortcuts.

#### Step-by-Step Setup Instructions

**Step 1: Navigate to project root**
```powershell
cd C:\Agentic_MSTOCK_QT6
```

**Step 2: Run the setup script**
```powershell
# Recommended: Use execution policy bypass
powershell -ExecutionPolicy Bypass -File .\docs\setup_powershell_profile.ps1
```

**Step 3: What you'll see**
The script will:
- Check if your PowerShell profile exists (creates it if missing)
- Detect your existing `$ProjectRoot` variable (if you already have Docker shortcuts)
- Check for existing `_cdroot` function
- Ask if you want to overwrite existing shortcuts (if found)
- Add the new shortcuts to your profile

**Example output:**
```
===================================================================
  PowerShell Profile Setup - Driver Script Shortcuts
===================================================================

✅ Profile exists: C:\Users\YourName\Documents\PowerShell\Microsoft.PowerShell_profile.ps1
✅ Detected existing ProjectRoot: C:\Agentic_MSTOCK_QT6
✅ Shortcuts added to profile!

Available commands:
  setup-test          - Test mode (dry run)
  setup                - Full setup
  setup-nodocker       - Setup without Docker
  Setup-TradingPlatform -Full -Full command with all options

Your existing Docker shortcuts are preserved:
  dcb, dcu, dcd, dcps, dcl, dclg, dcls, dcprune, dcedit, venv

To use immediately, reload your profile:
  . $PROFILE
```

**Step 4: Activate shortcuts in current session**
```powershell
# Reload your profile
. $PROFILE

# Verify shortcuts are available
Get-Command setup*
```

**Step 5: Test the shortcuts**
```powershell
# Test mode (safe - no changes)
setup-test

# Or from any directory
cd C:\SomeOtherFolder
setup-test  # ✅ Works! (uses _cdroot to navigate to project)
```

#### Usage Examples

**Basic Usage:**
```powershell
# Test mode (validates everything, no changes)
setup-test

# Full setup (installs everything)
setup

# Setup without Docker (if Docker already running)
setup-nodocker
```

**Advanced Usage:**
```powershell
# Full function with all options
Setup-TradingPlatform -DryRun -SkipDocker

# Show help
Setup-TradingPlatform -Help

# Combine with other options
Setup-TradingPlatform -DryRun
```

**Working with Docker Shortcuts:**
```powershell
# Your existing Docker shortcuts still work
dcu          # Docker compose up
dcps         # Docker compose ps
dcl          # Docker compose logs
dchealth     # Check container health

# New setup shortcuts work alongside them
setup-test   # Test setup
setup        # Run setup
```

#### Troubleshooting

**Problem: Script says "execution policy" error**
```powershell
# Solution: Use execution policy bypass
powershell -ExecutionPolicy Bypass -File .\docs\setup_powershell_profile.ps1
```

**Problem: Shortcuts not working after setup**
```powershell
# Solution 1: Reload profile
. $PROFILE

# Solution 2: Restart PowerShell (shortcuts load automatically)

# Solution 3: Check if profile was modified
notepad $PROFILE
# Look for "Agentic mStock Trading Platform" section
```

**Problem: Script can't find ProjectRoot**
```powershell
# The script will ask you or auto-detect
# If it fails, manually edit your profile:
notepad $PROFILE

# Add at the top:
$ProjectRoot = "C:\Agentic_MSTOCK_QT6"
```

**Problem: Shortcuts conflict with existing commands**
```powershell
# The script uses ErrorAction SilentlyContinue
# If conflicts occur, you can remove aliases:
Remove-Alias setup -ErrorAction SilentlyContinue
Remove-Alias setup-test -ErrorAction SilentlyContinue
```

**Problem: Want to remove shortcuts**
```powershell
# Edit your profile
notepad $PROFILE

# Find and delete the section:
# ==== Agentic mStock Trading Platform - Driver Script Shortcuts ====
# (Delete everything from this line until the next section)

# Reload profile
. $PROFILE
```

#### What Gets Added to Your Profile

The script adds these functions and aliases:

**Functions:**
- `Setup-TradingPlatform` - Main function with all options
- `Setup-TradingPlatform-Test` - Quick test mode
- `Setup-TradingPlatform-NoDocker` - Setup without Docker

**Aliases:**
- `setup` → `Setup-TradingPlatform`
- `setup-test` → `Setup-TradingPlatform-Test`
- `setup-nodocker` → `Setup-TradingPlatform-NoDocker`

**Integration:**
- ✅ Uses your existing `$ProjectRoot` variable (if present)
- ✅ Uses your existing `_cdroot` function (if present)
- ✅ Works alongside your Docker shortcuts (dcb, dcu, dcd, etc.)
- ✅ No conflicts or duplicates
- ✅ Preserves all existing profile content

#### Benefits

**Before (without shortcuts):**
```powershell
cd C:\Agentic_MSTOCK_QT6
.\docs\driver.bat -DryRun
```

**After (with shortcuts):**
```powershell
# From anywhere!
setup-test
```

**Key advantages:**
- ⚡ **Faster** - Type `setup-test` instead of full path
- 🎯 **Works from anywhere** - Uses `_cdroot` to navigate automatically
- 🔄 **Consistent** - Uses same `$ProjectRoot` as Docker shortcuts
- 🛡️ **Safe** - Preserves all existing profile content

### Driver Scripts Overview

The project includes three driver scripts for automated setup:

| Script | Platform | Purpose |
|--------|----------|---------|
| `driver.bat` | Windows | Batch wrapper that bypasses PowerShell execution policy |
| `driver.ps1` | Windows | Full PowerShell setup script with all features |
| `driver.sh` | Linux/macOS | Bash script with same functionality as PowerShell version |

**All scripts support the same command-line options:**
- `-DryRun` or `-Test` - Test mode (validates everything, makes no changes)
- `-SkipDocker` - Skip Docker operations (useful for testing without Docker)
- `-Help` - Show usage information and examples

### Driver Script Features

All three driver scripts (`driver.bat`, `driver.ps1`, `driver.sh`) include:

#### 1. Enhanced Tool Validation
- Checks for Git, Python, pip, Docker, docker-compose
- Provides install hints if tools are missing
- Verifies Docker daemon is running
- Installs pipx and Poetry automatically if missing

#### 2. Configuration Validation
- **`.env` file validation**: Checks for required variables (API_PORT, POSTGRES_DB, etc.)
- **Auto-creation**: Creates `.env` from `.envexample` if missing
- **Secrets validation**: Validates `secrets/` directory and password files
- **Auto-creation**: Creates default password files if missing

#### 3. Dependency Management
- Installs Poetry via pipx if not found
- Installs all Poetry dependency groups: `api`, `db`, `vector`, `ml`, `dev`
- Exports pip requirements for Docker builds
- Validates export script exists

#### 4. Docker Service Management
- Builds Docker image (`trading-platform:latest`)
- Starts all Docker Compose services (Postgres, Qdrant, pgAdmin, API)
- Uses `.env` file for configuration
- Handles service dependencies

#### 5. Health Checks
- **API Health**: Checks `http://localhost:API_PORT/health` endpoint
- **PostgreSQL**: Verifies database is ready with `pg_isready`
- **Qdrant**: Checks `http://localhost:6333/health` endpoint
- **Retry Logic**: Waits up to 10 attempts with 5-second intervals
- **Clear Status**: Shows ✅ or ❌ for each service

#### 6. Dry-Run Mode
- Validates all tools and configuration
- Shows what would be done without making changes
- Safe to run anytime to check setup status
- Perfect for troubleshooting

#### 7. Progress Indicators
- Step-by-step progress: `[1/7]`, `[2/7]`, etc.
- Color-coded output (✅ green, ⚠️ yellow, ❌ red)
- Clear section headers
- Final summary with next steps

#### 8. Error Handling & Reporting
- **Continues on errors**: Script runs through all checks even if one fails
- **Error collection**: All errors and warnings are collected during execution
- **Final report**: Complete error/warning summary shown at the end
- **Exit behavior**: Only exits with error code if critical errors occur (in non-dry-run mode)
- **Dry-run safe**: Errors in dry-run mode are reported but don't stop execution
- **Comprehensive diagnostics**: See all issues at once instead of stopping at the first error

### Driver Script Usage

#### Windows (Recommended: `driver.bat`)

```powershell
# Test mode (safe - no changes)
.\docs\driver.bat -DryRun

# Full setup
.\docs\driver.bat

# Setup without Docker
.\docs\driver.bat -SkipDocker

# Show help
.\docs\driver.bat -Help
```

#### Windows (Direct PowerShell: `driver.ps1`)

```powershell
# Test mode
powershell -ExecutionPolicy Bypass -File .\docs\driver.ps1 -DryRun

# Full setup
powershell -ExecutionPolicy Bypass -File .\docs\driver.ps1 -SkipDocker

# Show help
powershell -ExecutionPolicy Bypass -File .\docs\driver.ps1 -Help
```

#### Linux/macOS (`driver.sh`)

```bash
# Make executable (first time only)
chmod +x docs/driver.sh

# Test mode (safe - no changes)
./docs/driver.sh -DryRun

# Full setup
./docs/driver.sh

# Setup without Docker
./docs/driver.sh -SkipDocker

# Show help
./docs/driver.sh -Help
```

### What the One-Click Setup Does

The driver scripts automate the entire setup process in 7 steps:

1. ✅ **Tool Validation** - Checks Git, Python, Docker, Poetry with install hints
2. ✅ **Poetry Installation** - Installs Poetry via pipx if needed
3. ✅ **Dependency Installation** - Installs all Poetry groups (api, db, vector, ml, dev)
4. ✅ **Requirements Export** - Exports pip requirements for Docker builds
5. ✅ **Configuration Validation** - Checks/creates `.env` and `secrets/` files
6. ✅ **Docker Services** - Builds image and starts Postgres, Qdrant, pgAdmin, API containers
7. ✅ **Health Checks** - Verifies all services are running and healthy

**Script Output Example:**
```
===================================================================
  Agentic mStock Trading Platform - One-Click Setup
===================================================================

⚙️ [1/7] Checking required tools...
✅ git found: git version 2.40.0
✅ python found: Python 3.11.5
✅ pip found: pip 23.2.1
✅ docker found: Docker version 24.0.0
✅ docker compose (plugin) found: Docker Compose version v2.20.0
✅ Docker is running

📦 [2/7] Installing Poetry dependency groups...
✅ Poetry dependencies installed.

📝 [3/7] Exporting pip requirement files...
✅ Requirements exported to build_requirements/.

🔒 [4/7] Validating .env and secrets configuration...
✅ .env file validated.
✅ Secrets directory and files validated.

🐳 [5/7] Managing Docker services...
✅ Docker image built.
✅ Docker services started in detached mode.

🩺 [6/7] Performing health checks on Docker services...
✅ API is healthy.
✅ PostgreSQL is ready and accepting connections.
✅ Qdrant is healthy.

🎉 [7/7] Setup Complete!
```

### Test Before Running

**Recommended**: Test the script first without making changes:

```powershell
.\docs\driver.bat -DryRun
```

This will:
- ✅ Check all tools are installed
- ✅ Validate configuration files
- ✅ Show what would be done
- ❌ **No actual changes** - completely safe!

### After Setup

Once setup is complete, access:
- **API**: http://localhost:8585/health
- **API Docs**: http://localhost:8585/docs
- **Qdrant**: http://localhost:6333
- **pgAdmin**: http://localhost:8081

For detailed manual installation, see [Installation Guide](#-installation-guide) below.

---

## 🔧 Prerequisites

### Required Software (Windows)

1. **Git** (v2.40+)
   - Download: https://git-scm.com/download/win
   - During install: Add to PATH, bundled OpenSSH, checkout as-is (Unix style), enable Credential Manager
   - Verify: `git --version`

2. **Python 3.11+**
   - Download: https://www.python.org/downloads/windows/
   - Add to PATH, Install for all users
   - Verify:
   ```powershell
   python --version
   python -m pip install --upgrade pip
     ```

3. **Poetry** (via pipx)
   ```powershell
   python -m pip install pipx
   python -m pipx ensurepath
   python -m pipx install poetry
   poetry --version
   ```

4. **Docker Desktop** (WSL2 backend)
   - Download: https://www.docker.com/products/docker-desktop/
   - Install WSL2: `wsl --install` → reboot → `wsl --set-default-version 2`
   - Enable WSL integration in Docker Desktop settings
   - Verify: `docker info`, `docker compose version`

5. **Qt 6** (LGPL, open-source)
   - Download: https://www.qt.io/download-open-source
   - Select Qt 6.x with Widgets/WebSockets/Network + MinGW or MSVC toolchain
   - Set environment (PowerShell):
   ```powershell
   $env:QTDIR = "C:\Qt\6.10.1\mingw_64"
   $env:Path += ";C:\Qt\6.10.1\mingw_64;C:\Qt\6.10.1\mingw_64\bin"
   qmake --version
   ```

6. **CMake & Ninja**
   - CMake: https://cmake.org/download/
   - Ninja: `python -m pip install ninja`
   - Verify: `cmake --version`, `ninja --version`

7. **VS Code** (Recommended)
   - Download: https://code.visualstudio.com/
   - Required Extensions:
     - **Python** (ms-python.python) - Python language support
     - **C/C++** (ms-vscode.cpptools) - C++ development for Qt6 GUI
     - **CMake Tools** (ms-vscode.cmake-tools) - CMake build system support
     - **GitHub Copilot** (GitHub.copilot) - AI pair programming assistant
     - **Docker** (ms-azuretools.vscode-docker) - Docker container management
     - **YAML** (redhat.vscode-yaml) - YAML file editing (docker-compose.yml, etc.)
   - Sign in with GitHub account to enable Copilot

### Optional Tools

- **GitHub Desktop** for GUI Git operations

---

## 📦 Installation Guide

### Step 1: Clone Repository

```powershell
git clone https://github.com/agarwal1986-dot/Agentic_MSTOCK_QT6.git
cd Agentic_MSTOCK_QT6
```

### Step 2: Create Virtual Environment

```powershell
python -m venv .venv
.\.venv\Scripts\activate
```

### Step 3: Install Dependencies with Poetry

```powershell
poetry install --with api,db,vector,ml,dev
```

This installs:
- **Base**: `requests`, `pydantic`, `cryptography`, `python-dotenv`, `PyYAML`
- **API**: `fastapi`, `uvicorn`, `httpx`
- **DB**: `psycopg`, `SQLAlchemy`, `alembic`
- **Vector**: `qdrant-client`, `faiss-cpu`
- **ML**: `pandas`, `numpy`, `scikit-learn`, `transformers`, `sentence-transformers`, `torch` (optional)
- **Dev**: `pytest`, `black`, `ruff`, `mypy`, `loguru`, etc.

### Step 4: Configure Environment Variables

Create `.env` file in project root (copy from `docs/.envexample`):

```env
# API
API_PORT=8585

# Postgres
POSTGRES_DB=trade_db
POSTGRES_USER=trade_user
POSTGRES_PORT=5432

# pgAdmin (optional)
PGADMIN_PORT=8081
PGADMIN_EMAIL=your-email@example.com
PGADMIN_PASSWORD=your-password
```

### Step 5: Set Up Docker Secrets

Create password files (these are used by Docker Compose):

```powershell
# Create secrets directory if not exists
New-Item -ItemType Directory -Force -Path secrets

# Set PostgreSQL password
"your-secure-postgres-password" | Out-File -FilePath secrets\postgres_password.txt -Encoding ASCII -NoNewline

# Set API DB password (can be same or different)
"your-secure-api-password" | Out-File -FilePath secrets\api_db_password.txt -Encoding ASCII -NoNewline
```

**Important**: Add `secrets/` to `.gitignore` (never commit passwords).

### Step 6: Export Requirements for Docker

```powershell
.\scripts\export_requirements_for_docker.ps1
```

This script exports Poetry dependencies into pip-compatible requirement files in `build_requirements/` directory. These files are used by Docker to install dependencies in containers. The script generates separate files for each dependency group (base, api, db, vector, ml, dev) and combines them into `all.txt` for Docker builds.

### Step 7: Configure m.Stock SDKs

Edit `build_requirements/broker-mstock.txt` (or `requirements/broker-mstock.txt` if using legacy):

```text
mStock-TradingApi-A @ git+https://github.com/MiraeAsset-mStock/pytradingapi-typeA.git@main
mStock-TradingApi-B @ git+https://github.com/MiraeAsset-mStock/pytradingapi-typeB.git@main
```

Re-run export script after editing.

### Step 8: Start Docker Services

```powershell
docker compose -f docker/docker-compose.yml up -d
```

This starts all services in detached mode. See [Docker Services](#-docker-services) section for service details, URLs, and access information.

### Step 9: Verify Installation

```powershell
# Check Docker services status
docker compose -f docker/docker-compose.yml ps

# Test API health endpoint
Invoke-WebRequest -Uri http://localhost:8585/health
```

For detailed service information, health checks, and access URLs, see the [Docker Services](#-docker-services) section.

### One-Click Setup (Alternative)

For automated setup, use the driver scripts. See the [Driver Scripts Overview](#driver-scripts-overview) section in the Quick Start guide for complete details.

**Quick Start:**
```powershell
# Windows (recommended)
.\docs\driver.bat -DryRun  # Test first
.\docs\driver.bat           # Full setup

# Linux/macOS
./docs/driver.sh -DryRun    # Test first
./docs/driver.sh            # Full setup
```

**Key Features:**
- ✅ Automatic tool detection and installation (pipx, Poetry)
- ✅ Configuration validation (.env and secrets)
- ✅ Health checks for all services
- ✅ Dry-run mode for safe testing
- ✅ Cross-platform support (Windows, Linux, macOS)

**What the driver scripts do:**

The driver scripts (`driver.bat`, `driver.ps1`, `driver.sh`) automate the entire setup process in 7 steps:

1. **Tool Validation** - Checks Git, Python, Docker, Poetry with install hints. Installs pipx and Poetry automatically if missing.

2. **Dependency Installation** - Runs `poetry install --with api,db,vector,ml,dev` to install all required Python packages from `pyproject.toml`.

3. **Requirements Export** - Calls `./scripts/export_requirements_for_docker.ps1` (or `.sh`) to generate pip-compatible requirement files in `build_requirements/` directory for Docker builds.

4. **Configuration Validation** - Validates `.env` file (creates from `.envexample` if missing) and `secrets/` directory (creates default password files if missing).

5. **Docker Image Build** - Builds `trading-platform:latest` Docker image.

6. **Docker Services** - Starts all Docker Compose services (PostgreSQL, Qdrant, pgAdmin, API) using `docker compose -f docker/docker-compose.yml up -d`.

7. **Health Checks** - Verifies all services are running and healthy (API, PostgreSQL, Qdrant) with retry logic.

For detailed information about command-line options, usage examples, and troubleshooting, see the [Driver Scripts Overview](#driver-scripts-overview) section.

---

## ⚙️ Configuration

### Environment Variables

#### Application Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `API_PORT` | FastAPI server port | `8585` |
| `LOG_LEVEL` | Logging level | `info` |
| `SCORER_MODEL_PATH` | Path to MLP scorer model (inside container) | `/app/models/scorer.pt` |
| `QDRANT_URL` | Qdrant server URL | `http://qdrant:6333` |
| `PYTHONPATH` | Python path for imports | `/app` |

#### Database Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `POSTGRES_DB` | Database name | `trade_db` |
| `POSTGRES_USER` | Database user | `trade_user` |
| `POSTGRES_PORT` | PostgreSQL port | `5432` |
| `DB_HOST` | Database host (inside Docker network) | `postgres` |
| `DB_PORT` | Database port | `5432` |
| `DB_NAME` | Database name (same as POSTGRES_DB) | `trade_db` |
| `DB_USER` | Database user (same as POSTGRES_USER) | `trade_user` |
| `DB_PASSWORD` | Database password (optional, prefer DB_PASSWORD_FILE) | - |
| `DB_PASSWORD_FILE` | Path to password file (Docker secrets) | `/run/secrets/api_db_password` |

#### pgAdmin Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `PGADMIN_PORT` | pgAdmin web UI port | `8081` |
| `PGADMIN_EMAIL` | pgAdmin login email | - |
| `PGADMIN_PASSWORD` | pgAdmin login password | - |

### Database Connection Strings

**Inside Docker network:**
```
postgresql+psycopg://trade_user:password@postgres:5432/trade_db
```

**From host machine:**
```
postgresql+psycopg://trade_user:password@localhost:5432/trade_db
```

> **Note**: Replace `password` with the actual password from `secrets/postgres_password.txt`. For service URLs, access information, and detailed setup instructions, see the [Docker Services](#-docker-services) section.

---

## 🚀 Usage

### Running the API Locally

**Without Docker (Development):**
```powershell
# Activate virtual environment
.\.venv\Scripts\activate

# Run API server
poetry run uvicorn backend.api.app:app --host 127.0.0.1 --port 8585 --reload
```

**With Docker (Production-like):**
```powershell
# Start all services
make up

# Or manually:
docker compose -f docker/docker-compose.yml up -d
```

The API will be available at http://localhost:8585

**Access Points:**
- **Health Check**: http://localhost:8585/health
- **API Documentation**: http://localhost:8585/docs (Swagger UI - interactive)
- **ReDoc**: http://localhost:8585/redoc (Alternative API docs)
- **Root**: http://localhost:8585/ (API welcome message)

> **Note**: For complete service URLs and access information, see [Docker Services](#-docker-services) section.

### PyTorch Support (Optional)

The API can run with or without PyTorch:

**Without PyTorch:**
- Lighter Docker image
- Health endpoint works
- ML scoring endpoint returns 503 (service unavailable)

**With PyTorch:**
- Full ML model support
- ML scoring endpoint works
- Requires `models/scorer.pt` to be present

**Build with PyTorch:**
```powershell
make build-torch  # Builds Docker image with PyTorch
```

**Model Reloading:**
If you update the model file, you can reload it without restarting the container:
```powershell
make reload-model  # Sends POST request to /ml/reload endpoint
```

### API Endpoints

#### Health Check
```powershell
# GET /health
Invoke-RestMethod -Uri http://localhost:8585/health
# Returns: {"status": "ok"}
```

#### Root Endpoint
```powershell
# GET /
Invoke-RestMethod -Uri http://localhost:8585/
# Returns: {"message": "Agentic mStock Trading Platform API"}
```

#### ML Scoring Endpoint

**POST `/ml/score`** - Score a trade using the MLP model

**Request:**
```powershell
# Example: Score a trade with 80 features
$body = @{
    features = @(0.0) * 80  # Replace with actual feature values
} | ConvertTo-Json

Invoke-RestMethod -Uri http://localhost:8585/ml/score -Method POST -Body $body -ContentType "application/json"
```

**Response:**
```json
{
  "score": 0.75  // Probability between 0 and 1
}
```

**Requirements:**
- The `features` array must contain exactly **80 float values**
- The model must be loaded (requires PyTorch and `models/scorer.pt`)
- If model is not available, returns HTTP 503

**Error Responses:**
- `400 Bad Request`: Features array length is not 80
- `503 Service Unavailable`: ML scorer not available (model missing or PyTorch not installed)

**Using Feature Pipeline:**

To generate 80 features from OHLCV data:
```python
from backend.features.feature_pipeline import make_80_features
import numpy as np

# OHLCV data: shape (N, 5) where columns are [Open, High, Low, Close, Volume]
ohlcv = np.array([[100, 105, 99, 104, 1000], ...])  # Your market data
features = make_80_features(ohlcv)  # Returns 80 features as numpy array
```

### Using Makefile Commands

```bash
# Setup & Installation
make venv             # Create virtual environment
make install          # Install dependencies with Poetry
make export           # Export Poetry requirements for Docker

# Docker Operations
make build            # Build Docker images (without PyTorch)
make build-torch      # Build Docker images with PyTorch support
make up               # Start all Docker services
make down             # Stop all Docker services
make ps               # List running services
make logs             # View API logs (follow mode, last 120 lines)

# ML Model Operations
make reload-model     # Reload ML model via API (POST /ml/reload)
make export-request   # Export example ML scoring request to JSON

# Development
make test             # Run pytest tests
make lint             # Lint code with ruff
make format           # Format code with ruff
```

> **Note**: The `build-torch` target builds Docker images with PyTorch support. Use this if you need ML model inference. The regular `build` target creates a lighter image without PyTorch.

### Docker Compose Commands

Common commands for managing Docker services:

```powershell
# Start all services in detached mode (runs in background)
docker compose -f docker/docker-compose.yml up -d

# List all running services and their status
# Shows container names, status (running/stopped), ports, and health
docker compose -f docker/docker-compose.yml ps

# View logs (follow mode - shows real-time updates)
docker compose -f docker/docker-compose.yml logs -f api        # API logs
docker compose -f docker/docker-compose.yml logs -f postgres   # PostgreSQL logs
docker compose -f docker/docker-compose.yml logs -f qdrant     # Qdrant logs

# Stop all services and remove containers
# Use this when you're done working to free up resources
# Note: This stops containers but preserves data volumes (PostgreSQL data, Qdrant storage)
docker compose -f docker/docker-compose.yml down

# Stop services and remove volumes (WARNING: deletes all data)
# Use with caution - this will delete PostgreSQL and Qdrant data
docker compose -f docker/docker-compose.yml down -v

# Rebuild images and restart services
# Use when Dockerfile or dependencies change
docker compose -f docker/docker-compose.yml up -d --build
```

> **Tip**: You can also use Makefile commands (`make up`, `make down`, `make ps`, `make logs`) as shortcuts. See [Using Makefile Commands](#using-makefile-commands) above.

---

## 🏗️ Architecture

### System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Qt6 Desktop GUI (C++)                     │
│              (Native widgets, WebSockets, Network)           │
└──────────────────────┬──────────────────────────────────────┘
                       │ HTTP/WebSocket
┌──────────────────────▼──────────────────────────────────────┐
│              FastAPI Backend (Python)                        │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │   API Layer  │  │  ML Pipeline │  │  Feature Eng. │     │
│  │  (app.py)    │  │  (torch_mlp) │  │  (pipeline)   │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
└──────┬──────────────┬──────────────┬──────────────┬─────────┘
       │              │              │              │
┌──────▼──────┐ ┌─────▼──────┐ ┌────▼──────┐ ┌────▼──────┐
│  PostgreSQL │ │   Qdrant   │ │   FAISS   │ │  m.Stock  │
│   (v17)     │ │  (Vector)  │ │  (Hot)    │ │  API A/B  │
│  (Relational│ │  (Warm/Cold)│ │  (In-Mem) │ │  (REST/WS)│
│   Data)     │ │            │ │           │ │           │
└─────────────┘ └────────────┘ └───────────┘ └───────────┘
```

### Component Details

1. **Frontend (Qt6)**
   - Native C++ desktop application
   - Real-time data visualization
   - Order management interface
   - WebSocket client for live updates

2. **Backend API (FastAPI)**
   - RESTful API endpoints
   - ML scoring service (`/ml/score`)
   - Health monitoring (`/health`)
   - Async request handling

3. **ML Pipeline**
   - **ScorerMLP**: Multi-layer perceptron for trade scoring (80 features → probability)
   - **TSMixer**: Time series forecasting model for price prediction
   - **Feature Pipeline**: OHLCV data → 80 engineered features

4. **Data Storage**
   - **PostgreSQL**: Transactional data, user accounts, order history
   - **Qdrant**: Persistent vector embeddings (historical context)
   - **FAISS**: In-memory approximate nearest neighbor (ultra-fast intraday queries)

5. **Broker Integration**
   - **Type-A (REST)**: Order placement, account management
   - **Type-B (WebSocket)**: Binary market data streaming

---

## 🔌 m.Stock Broker Integration

### Type-A REST API

**Base URL**: `https://api.mstock.trade`

**Authentication:**
- Header: `Authorization: token API_KEY:ACCESS_TOKEN`
- Header: `X-Mirae-Version: 1`
- Token validity: ACCESS_TOKEN valid until midnight (refresh daily)

**Rate Limits:**
- Orders: ~30 req/sec, 250/min, 1000/hour
- Data/Quote APIs: Separate ceilings (see m.Stock documentation)
- Client-side throttling: Built-in exponential backoff

**Endpoints:**
- Order placement/modify/cancel
- Account management
- Position queries

**SEBI Compliance:**
- Algo ID tagging on all orders (required)
- Static IP routing (broker-side configuration)
- Full audit trail for all operations

### Type-B WebSocket

**Connection:**
- URL: `wss://ws.mstock.trade?API_KEY=...&ACCESS_TOKEN=...`
- Handshake: Send `LOGIN:<jwt>` immediately after connection
- Reconnection: Automatic with exponential backoff

**Subscription Modes:**
- **Snap Quote** (mode=3): Full order book snapshot
- **LTP** (mode=1): Last traded price updates
- **Quote** (mode=2): Best bid/ask updates

**Packet Format:**
- Binary protocol: Header + 379-byte quote packet
- Fields: mode, exchange, token, seq, ts_exchange, LTP, volumes, depth
- Parser: Binary decoder with offset-based field extraction

**Rate Limits:**
- Subscription batching required
- Respect quote/data API ceilings
- Monitor reconnection frequency

### Token Lifecycle Management

**Daily Refresh:**
- Pre-midnight token renewal (recommended: 23:45 IST)
- Smooth rotation between REST and WebSocket
- BOD/EOD window handling (avoid refresh during market hours)

**Implementation:**
- Token refresh daemon runs as background service
- Updates both REST client and WebSocket connection
- Audit trail for all token operations
- Automatic retry on refresh failure

**Best Practices:**
- Store API_KEY securely (longer validity)
- Refresh ACCESS_TOKEN daily before midnight
- Handle token expiry gracefully (reconnect WS, update REST headers)
- Log all token operations for debugging

---

## 🔍 Vector Architecture (Hot/Warm/Cold Tiers)

The platform uses a **hybrid multi-tier vector storage architecture** for optimal performance and scalability:

### Tier Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    HOT TIER (FAISS)                      │
│  - In-memory index (RAM)                                │
│  - Latency: <1ms                                         │
│  - Capacity: Last 1-3 trading days                      │
│  - Use Case: Real-time intraday pattern matching         │
│  - Index Type: IndexIVFPQ or IndexHNSW                   │
│  - Refresh: Hourly or on universe change                 │
└─────────────────────────────────────────────────────────┘
                        ↓ (Periodic sync)
┌─────────────────────────────────────────────────────────┐
│                   WARM TIER (Qdrant)                     │
│  - Persistent vector database (SSD)                     │
│  - Latency: <10ms                                        │
│  - Capacity: Last 30-90 days of patterns                │
│  - Use Case: Recent historical pattern matching         │
│  - Collections: regime_windows, news_docs               │
│  - Filters: symbol, date, regime, volatility             │
└─────────────────────────────────────────────────────────┘
                        ↓ (Daily sync)
┌─────────────────────────────────────────────────────────┐
│                   COLD TIER (Qdrant)                     │
│  - Persistent vector database (SSD/Archive)             │
│  - Latency: <100ms                                       │
│  - Capacity: 5-10 years of historical patterns          │
│  - Use Case: Deep historical context retrieval          │
│  - Partitioning: By year/quarter collections            │
│  - Quantization: int8 scalar for older data             │
└─────────────────────────────────────────────────────────┘
```

### Sizing Guidance

**Embeddings per day**: ~80-90 per symbol per trading day (5-minute windows)

**10-year total**:
- 100 symbols × 80 windows/day × 250 days/year × 10 years ≈ **20 million windows**
- Qdrant can handle tens of millions of points on a single node with HNSW + payload filters

**FAISS HOT capacity**:
- Last 1-3 days = 100 symbols × 80 windows/day × 3 days ≈ **24,000 vectors**
- Trivial for FAISS (handles millions easily)

**At scale**:
- If growth reaches hundreds of millions → multi-node Qdrant, shard by time/symbol, add quantization
- FAISS HOT remains small and fast

### Qdrant Collections

**Collection: `regime_windows`**
- **Vector size**: 256-512 dimensions
- **Distance**: Dot or Cosine
- **Purpose**: Feature window vectors for pattern matching
- **Payload**: `{symbol, date, window, regime, volatility, features, source, ttw, label}`

**Collection: `news_docs`** (Optional)
- **Vector size**: 768 dimensions
- **Distance**: Cosine
- **Purpose**: News/document embeddings
- **Quantization**: int8 scalar for memory efficiency

**Collection: `signal_outcomes`** (Optional)
- **Purpose**: Trade outcome labels for backtesting
- **Use Case**: Learn from past signal performance

### FAISS Index Configuration

**Hot Tier Index Types:**
- **IndexIVFPQ**: Product quantization for large datasets
  - Coarse quantizer: nlist=1024
  - PQ sub-vectors: m=16
- **IndexHNSW**: Hierarchical navigable small world graphs
  - Fast approximate search
  - Good for medium-sized datasets

**Performance Targets:**
- Top-k search: <5ms
- Index refresh: <3s
- Hit ratio: >90% for intraday queries

### Query Pattern

**Typical Qdrant Query:**
```python
# Filter by metadata first (reduces search space)
filter = {
    "must": [
        {"key": "symbol", "match": {"value": "NSE:TCS"}},
        {"key": "date", "range": {"gte": "2024-01-01", "lte": "2024-12-31"}},
        {"key": "regime", "match": {"any": ["trending", "volatile"]}}
    ]
}

# Vector search over filtered subset
results = qdrant_client.search(
    collection_name="regime_windows",
    query_vector=current_features,
    query_filter=filter,
    limit=100
)
```

**Performance Tactics:**
- ✅ **Metadata pre-filters**: Always filter by symbol, date range, regime before ANN
- ✅ **Batch inserts**: Accumulate embeddings and batch into Qdrant (better segment layout)
- ✅ **Quantization**: Use scalar quantization (int8) in Qdrant for older years
- ✅ **Compaction**: Regular Qdrant segment compaction after bulk EOD ingestion
- ✅ **Snapshots**: Periodic snapshots for restore/failover
- ✅ **Sharding**: If single collection grows huge, shard by year or symbol group

---

## 🧠 Neural Network Architecture

### What We Use ✅

**1. Lightweight MLP (Multi-Layer Perceptron)**
- **Purpose**: Primary signal scoring
- **Architecture**: 80 features → 128 hidden → 1 output
- **Speed**: <1ms inference
- **Why**: Simple models generalize better on noisy financial data
- **Integration**: Combines FAISS/Qdrant nearest neighbors into probability score

**2. Sentence-Transformers**
- **Purpose**: Converting numeric features into high-quality vector embeddings
- **Use Case**: Regime identification, finding similar past patterns
- **Models**: `sentence-transformers` library (384-768 dim embeddings)

**3. TSMixer (Time Series Mixer)**
- **Purpose**: Multi-step ahead forecasting
- **Use Case**: Volatility forecasting, trend continuation prediction
- **When**: Optional, for enhanced forecasting intelligence

**4. GRU/LSTM** (Optional)
- **Purpose**: Short-term sequential modeling
- **Use Case**: Intra-window temporal dependencies
- **When**: Only if sequential logic is needed

### What We DON'T Use ❌

**1. CNNs on Chart Images**
- ❌ **Why not**: Low accuracy, requires large datasets, slow inference, poor generalization
- ✅ **Instead**: Mathematical/geometric algorithms on OHLCV data (much better)

**2. Heavy Transformers for Prediction**
- ❌ **Why not**: Add latency, difficult to tune, often worse than simpler models
- ✅ **Instead**: Light MLP + similarity search (proven better for trading)

**3. Large Autoregressive Models**
- ❌ **Why not**: Too slow, overfitted, low real-world alpha
- ✅ **Instead**: Feature engineering + FAISS/Qdrant + MLP scoring

**4. Diffusion Models**
- ❌ **Why not**: Not suitable for real-time trading
- ✅ **Instead**: Deterministic algorithms + ML scoring

### LLM Usage (Agent Reasoning Only)

**LLMs are NOT for prediction** — they are for:
- ✅ Summarizing market conditions
- ✅ Explaining trades
- ✅ Decision-tree reasoning
- ✅ Scenario planning
- ✅ Natural language interface
- ✅ Interpreting logs/errors/instructions
- ✅ Querying vector memory (Qdrant)

**LLMs do NOT forecast markets** — they help the agent interpret signals and execute workflows.

### Architecture Flow

```
Feature Engineering (OHLCV → 80 features)
         ↓
Sentence-Transformer Embeddings
         ↓
    ┌────┴────┐
    ↓         ↓
FAISS HOT   Qdrant WARM/COLD
(Intraday)  (Historical)
    ↓         ↓
    └────┬────┘
         ↓
   Tiny MLP Scorer  ← Main predictor
         ↓
Optional: TSMixer/GRU (Forecasting)
         ↓
   Agent Reasoner (LLM)
         ↓
   Order Execution
```

---

## 📊 Chart Reading & Technical Analysis

### Approach: Mathematical/Geometric (NOT Image-Based DL)

We use **price-action geometry algorithms** directly on OHLCV data, not deep learning on chart images.

**Why?**
- ✅ **Faster**: Direct numeric computation
- ✅ **More reliable**: Deterministic algorithms
- ✅ **More accurate**: Better than CNN chart-image ML
- ✅ **Industry standard**: How real prop desks do it

### Implemented Algorithms

**1. Swing Point Detection**
- Swing highs: `high[i] > high[i-1] AND high[i] > high[i+1]`
- Swing lows: `low[i] < low[i-1] AND low[i] < low[i+1]`
- Fractal pivots for structure identification

**2. Trendline Construction**
- Connect last 2-3 swing highs → downtrend line
- Connect last 2-3 swing lows → uptrend line
- Validate by testing touches and slope stability
- Linear regression channels using `scipy.stats.linregress`

**3. Break of Structure (BoS)**
- Detect when price closes beyond:
  - Last swing high → bullish BoS
  - Last swing low → bearish BoS

**4. Change of Character (ChoCH)**
- Identify trend reversals
- Market structure shifts

**5. Support/Resistance Zones**
- Equal highs/lows clustering
- Wick clusters
- Low-volume zones
- Imbalance zones

**6. Market Regime Detection**
- Input features: volatility, ATR, ADX, MA slope, range compression
- Optional MLP/TSMixer classification

### Visualization

- **Backend**: Matplotlib for plots and analysis
- **GUI**: Qt6 (C++ or PySide) for real-time charts
- **Output**: Trendlines, support/resistance zones, signals, patterns

### Technical Indicators

- **TA-Lib** (if needed): RSI, MACD, ADX, ATR, etc.
- **Custom algorithms**: Price-action structure, liquidity sweeps, volatility compression

---

## 🔄 Real-Time Ingestion Pipeline

### Intraday Flow

```
Real-Time Tick Stream (m.Stock Type-B WebSocket)
         ↓
Binary Packet Parser (379-byte packets)
         ↓
Normalized Tick Events
         ↓
Feature Window Generation (1m/5m/15m rolling windows)
         ↓
Feature Engineering (80 features per window)
         ↓
    ┌────┴────┐
    ↓         ↓
Embedding   Direct Features
(sentence-  (for MLP scoring)
transformers)
    ↓         ↓
    ┌────┴────┐
    ↓         ↓
FAISS HOT   Qdrant WARM
(in-memory) (persistent)
```

### Daily EOD Process

1. **Consolidate day's windows**: Aggregate all feature windows from the trading day
2. **Compact Qdrant segments**: Optimize storage after bulk ingestion
3. **Snapshot collections**: Create backups for restore/failover
4. **Roll FAISS window**: Drop oldest day, add newest day
5. **Archive to Cold tier**: Move older data to partitioned collections

### Retention & Lifecycle

- **HOT FAISS**: Keep last N days (configurable, default 1-3 days)
- **WARM Qdrant**: Keep last 30-90 days
- **COLD Qdrant**: Keep all years (5-10 years), partition by year/quarter if needed
- **Optional**: Quantization (int8) on Qdrant for older years to reduce RAM/SSD usage

---

## 🤖 Agentic Workflow

### Router → Worker → Evaluator Pattern

**1. Router**
- Decides horizon (intraday vs swing)
- Picks feature sets and filter template (symbol, regime)
- Routes to appropriate worker

**2. Worker**
- Query FAISS for intraday neighbors (fast, <5ms)
- Query Qdrant for deep historical neighbors with filters (<100ms)
- Fuse results, compute consensus similarity
- Optionally call LLM (direct API) to explain context (no LangChain)

**3. Evaluator**
- Validate thresholds (similarity, volatility, spread)
- Risk checks (exposure, cooldown)
- Emit signal + confidence

### Latency Targets

- **Intraday loops**: Shallow (limited steps) to keep latency low
- **Off-session scans**: Deeper loops for comprehensive analysis
- **End-to-end latency**: p95 <100ms for intraday signals
- **FAISS queries**: <5ms
- **Qdrant queries**: <100ms (with filters)

### Consensus Scoring

- Combine FAISS (recent patterns) + Qdrant (historical patterns)
- Weight by recency and similarity
- Apply MLP scorer for final probability
- Optional TSMixer for future path prediction

---

## 📁 File Structure

```
Agentic_MSTOCK_QT6/
│
├── backend/                          # Python backend modules
│   ├── __init__.py
│   ├── api/                          # FastAPI application
│   │   ├── __init__.py
│   │   └── app.py                    # Main API server with ML endpoints
│   ├── features/                     # Feature engineering
│   │   ├── __init__.py
│   │   └── feature_pipeline.py      # OHLCV → 80 features transformation
│   └── ml/                           # Machine learning models
│       ├── __init__.py
│       ├── torch_mlp.py              # MLP scorer model definition
│       ├── train_torch_mlp.py        # Training script for MLP
│       ├── eval_tsmixer_torch_mlp.py # Combined evaluation script (MLP + TSMixer)
│       ├── tsmixer.py                # Time series mixer model
│       └── train_tsmixer.py          # TSMixer training script
│
├── gui/                              # Qt6 GUI (C++) - placeholder
│   └── __init__.py
│
├── docker/                           # Docker configuration
│   ├── __init__.py
│   ├── Dockerfile                    # Backend container definition
│   ├── docker-compose.yml            # Full stack (API, Postgres, Qdrant, pgAdmin)
│   ├── docker-compose.dev.yml        # Development override
│   └── docker-shortcuts.ps1          # PowerShell helper scripts
│
├── build_requirements/               # Generated pip requirements (Docker builds)
│   ├── __init__.py
│   ├── base.txt                      # Core dependencies
│   ├── api.txt                       # FastAPI stack
│   ├── db-postgres.txt               # PostgreSQL drivers
│   ├── vector.txt                    # Qdrant + FAISS
│   ├── ml-light.txt                  # ML libraries (pandas, scikit-learn, etc.)
│   ├── dev.txt                       # Development tools
│   ├── extras-streamlit.txt          # Optional Streamlit
│   ├── broker-mstock.txt             # m.Stock SDKs (Git-based)
│   └── all.txt                       # Combined requirements
│
├── requirements/                      # Source requirements (legacy)
│   └── requirements.txt
│
├── scripts/                          # Automation scripts
│   ├── __init__.py
│   ├── export_requirements_for_docker.ps1  # Export Poetry → pip files
│   └── export_requirements_for_docker.sh   # Bash version
│
├── docs/                             # Documentation
│   ├── MASTER_SETUP_GUIDE.txt        # Detailed Windows setup guide
│   ├── MASTER_SETUP_GUIDE.pdf        # PDF version
│   ├── Architecture.docx             # Architecture diagrams
│   ├── new final architecture.docx   # Updated architecture
│   ├── Vector Architecture.docx      # Vector DB design
│   ├── Trading Platform Development Plan.docx
│   ├── environment-setup-plan-detailed.pdf
│   ├── detailed_docker_postgres_setup.pdf
│   ├── Lang Chain Exclusion.docx     # Design decisions
│   ├── newural network_Ideation.docx # ML model ideas
│   ├── trend lines & All.docx        # Technical analysis features
│   ├── Maintanance Activies.txt      # Maintenance checklist
│   ├── git_guide.txt                 # Git workflow
│   ├── driver.ps1                    # One-click setup (Windows)
│   ├── driver.bat                    # Windows batch wrapper (bypasses execution policy)
│   ├── driver.sh                     # One-click setup (Linux/Mac)
│   ├── setup_powershell_profile.ps1  # PowerShell profile setup (adds shortcuts)
│   ├── .envexample                   # Environment variable template
│   └── Perosnal.txt                  # Personal notes
│
├── secrets/                          # Docker secrets (not versioned)
│   ├── __init__.py
│   ├── postgres_password.txt         # PostgreSQL password
│   └── api_db_password.txt           # API DB password
│
├── models/                           # Trained ML models
│   └── scorer.pt                     # Pre-trained MLP scorer
│
├── src/                              # Additional source code
│   └── __init__.py
│
├── .env                              # Environment variables (create from docs/.envexample)
├── .gitignore                        # Git ignore rules
├── Makefile                          # Common commands (make install, make up, etc.)
├── pyproject.toml                    # Poetry project configuration
├── poetry.lock                       # Locked dependencies
├── pytest.ini                        # Pytest configuration
├── mypy.ini                          # MyPy type checking config
├── ruff.toml                         # Ruff linter/formatter config
└── README.md                         # This file
```

---

## 🐳 Docker Services

This section provides comprehensive information about all Docker services, their access URLs, connection details, and management commands.

### Service Overview

| Service | Image | Port | Purpose |
|---------|-------|------|---------|
| **api** | `trading-platform:latest` | `8585` | FastAPI backend |
| **postgres** | `postgres:17` | `5432` | PostgreSQL database |
| **qdrant** | `qdrant/qdrant:latest` | `6333` | Vector database |
| **pgadmin** | `dpage/pgadmin4:latest` | `8081` | Database admin UI |

### Service URLs & Access

#### FastAPI Backend (API)
- **Health Check**: http://localhost:8585/health
- **API Documentation**: http://localhost:8585/docs (Swagger UI)
- **ReDoc**: http://localhost:8585/redoc
- **Base URL**: http://localhost:8585

#### Qdrant Vector Database
- **Web UI**: http://localhost:6333/
- **API Endpoint**: http://localhost:6333
- **Health Check**: http://localhost:6333/health
- **Documentation**: See `docs/Vector Architecture.docx` for vector database design and usage

#### pgAdmin Database Management
- **Web UI**: http://localhost:8081/
- **Login**: Use `PGADMIN_EMAIL` and `PGADMIN_PASSWORD` from `.env` file
- **Setup Instructions**:
  1. Open http://localhost:8081
  2. Login with credentials from `.env`
  3. Add new server:
     - **Name**: Trading Platform DB (any name)
     - **Host**: `postgres` (service name in Docker network)
     - **Port**: `5432`
     - **Username**: `trade_user`
     - **Password**: (from `secrets/postgres_password.txt`)
- **Documentation**: See `docs/detailed_docker_postgres_setup.pdf` for detailed PostgreSQL setup

#### PostgreSQL Database
- **Port**: `5432` (exposed to host)
- **Connection String (Inside Docker network)**:
  ```
  postgresql+psycopg://trade_user:password@postgres:5432/trade_db
  ```
- **Connection String (From host machine)**:
  ```
  postgresql+psycopg://trade_user:password@localhost:5432/trade_db
  ```
- **Note**: Replace `password` with the actual password from `secrets/postgres_password.txt`
- **Documentation**: Connection details are also documented in `docker/docker-compose.yml` and `docs/MASTER_SETUP_GUIDE.txt`

### Health Checks

Verify services are running:

```powershell
# API health check
Invoke-WebRequest -Uri http://localhost:8585/health

# PostgreSQL health check
docker exec postgres pg_isready -U trade_user

# Qdrant health check
Invoke-WebRequest -Uri http://localhost:6333/health
```

### Data Persistence (Volumes)

- **`pg_data`**: PostgreSQL data persistence (survives container restarts)
- **`qdrant_data`**: Qdrant vector storage (survives container restarts)

> **Warning**: Data volumes persist even after `docker compose down`. Use `docker compose down -v` to remove volumes (this deletes all data).

### Secrets Management

Passwords are managed via Docker secrets (files in `secrets/` directory):
- **`secrets/postgres_password.txt`** → PostgreSQL root password
- **`secrets/api_db_password.txt`** → API database password

> **Security**: Never commit `secrets/` directory to version control. These files are excluded via `.gitignore`.

---

## 💻 Development

### Code Quality

**Linting:**
```powershell
ruff check .              # Check for linting errors
ruff check . --fix        # Auto-fix fixable issues
```

**Formatting:**
```powershell
ruff format .             # Format code
ruff format . && ruff check . --fix  # Format and fix (same as `make format`)
```

**Type Checking:**
```powershell
mypy .                    # Run type checking
```

**Testing:**
```powershell
pytest                    # Run all tests
pytest backend/           # Run tests in specific directory
pytest -v                 # Verbose output
pytest --cov=backend      # With coverage report
```

**Configuration Files:**
- `ruff.toml` - Ruff linter and formatter configuration
- `mypy.ini` - MyPy type checker configuration
- `pytest.ini` - Pytest test runner configuration

### Project Structure Guidelines

- **Backend API**: Add endpoints in `backend/api/app.py`
- **ML Models**: Define models in `backend/ml/`, training scripts in same directory
- **Features**: Add feature engineering functions in `backend/features/feature_pipeline.py`
- **GUI**: Qt6 C++ code goes in `gui/` (to be implemented)

### Adding Dependencies

```powershell
# Add to a group
poetry add package-name --group api
poetry add package-name --group ml

# Add dev dependency
poetry add --group dev package-name

# Export after adding
.\scripts\export_requirements_for_docker.ps1
```

### Training ML Models

#### MLP Scorer Model

The MLP scorer takes 80 engineered features and outputs a probability score for trade decisions.

**Train the model:**
```powershell
poetry run python backend/ml/train_torch_mlp.py
```

This script:
- Loads training data (you'll need to provide your dataset)
- Trains a multi-layer perceptron (80 → 128 → 1)
- Saves the model to `models/scorer.pt`

**Evaluate the model:**
```powershell
poetry run python backend/ml/eval_tsmixer_torch_mlp.py
```

**Model Architecture:**
- Input: 80 features (from `make_80_features()`)
- Hidden layer: 128 neurons with ReLU activation
- Output: Single logit (sigmoid applied at inference for probability)

#### TSMixer Model

TSMixer is a time series forecasting model for price prediction.

**Train the model:**
```powershell
poetry run python backend/ml/train_tsmixer.py
```

**Model Details:**
- Designed for time series forecasting
- Can predict future price movements based on historical OHLCV data
- See `backend/ml/tsmixer.py` for architecture details

#### Model Evaluation

After training both models, evaluate them using the combined evaluation script:

```powershell
poetry run python backend/ml/eval_tsmixer_torch_mlp.py
```

**Evaluation Metrics Explained:**

**ScorerMLP (Binary Classification) Metrics:**

- **Accuracy**: Percentage of correct predictions (0.0 to 1.0)
  - `>0.60 (60%+)` = Acceptable performance
  - `>0.70 (70%+)` = Good performance
  - `>0.80 (80%+)` = Excellent performance
  - `0.50` = Random guessing baseline (worse than this means model is broken)

- **ROC-AUC**: Area Under ROC Curve - measures how well model separates positive/negative classes (0.0 to 1.0)
  - `0.50` = Random guessing (no class separation)
  - `>0.70` = Good class separation
  - `>0.80` = Excellent class separation
  - `1.00` = Perfect separation

**TSMixer (Time Series Forecasting) Metrics:**

- **MSE (Mean Squared Error)**: Average of squared differences between predictions and actual values
  - Formula: `mean((predicted - actual)²)`
  - Lower is better (0 = perfect predictions)
  - Penalizes large errors more than small ones
  - Units: squared units of target variable

- **MAE (Mean Absolute Error)**: Average of absolute differences
  - Formula: `mean(|predicted - actual|)`
  - Lower is better (0 = perfect predictions)
  - Easier to interpret than MSE (same units as target variable)
  - Less sensitive to outliers than MSE

- **RMSE (Root Mean Squared Error)**: Square root of MSE
  - Formula: `√MSE`
  - Lower is better (0 = perfect predictions)
  - Same units as target variable (easier to interpret than MSE)
  - More sensitive to outliers than MAE

**Important Note on Evaluation Results:**

The evaluation script uses **synthetic/random validation data** for demonstration purposes. This means:

- Metrics will appear poor (worse than random) because:
  - Model wasn't trained on this random data
  - Random data has no patterns to learn
  - This is **expected behavior** for demonstration

- For real evaluation:
  - Replace validation data with real trading datasets
  - Train models on real historical data first
  - Then metrics will reflect actual model performance

**Example Output Interpretation:**

```
[OK] ScorerMLP: Accuracy=0.4700, ROC-AUC=0.4847
[OK] TSMixer: MSE=1.3286, MAE=0.9128, RMSE=1.1527
```

With random data:
- ScorerMLP accuracy <50% = Worse than random (expected with random data)
- ROC-AUC <0.50 = Worse than random (expected with random data)
- TSMixer metrics are just error magnitudes (no baseline comparison)

With real data:
- ScorerMLP should achieve >60% accuracy and >0.70 ROC-AUC for useful predictions
- TSMixer metrics should be compared to baseline (e.g., naive forecast or historical average)

#### Feature Engineering

Before training or scoring, you need to convert raw OHLCV data to 80 features:

```python
from backend.features.feature_pipeline import make_80_features
import numpy as np

# Your OHLCV data: shape (N, 5)
# Columns: [Open, High, Low, Close, Volume]
ohlcv_data = np.array([
    [100.0, 105.0, 99.0, 104.0, 1000],
    [104.0, 108.0, 103.0, 107.0, 1200],
    # ... more rows
])

# Generate 80 features
features = make_80_features(ohlcv_data)
# Returns: numpy array of shape (80,)

# The features include:
# - Returns statistics (mean, std, max, min, median)
# - Spread statistics (high-low normalized by close)
# - Rolling window statistics (5, 10, 20 periods)
# - Volume statistics
```

**Feature Components:**
1. **Returns**: Price change statistics (10 features)
2. **Spread**: High-Low spread statistics (10 features)
3. **Rolling Returns**: Rolling window stats for 5, 10, 20 periods (30 features)
4. **Rolling Spread**: Rolling window stats for 5, 10, 20 periods (30 features)
5. **Volume**: Volume statistics (5 features)

**Total: 80 features** (padded/truncated to exactly 80)

---

## 🗺️ Future Roadmap

### Phase 1: Core Infrastructure ✅
- [x] Project structure and dependency management
- [x] Docker Compose stack (Postgres, Qdrant, pgAdmin)
- [x] FastAPI backend with health endpoints
- [x] ML pipeline foundation (MLP scorer, TSMixer)
- [x] Feature engineering pipeline

### Phase 2: Broker Integration (In Progress)
- [ ] m.Stock Type-A REST client implementation
- [ ] m.Stock Type-B WebSocket parser
- [ ] Token refresh daemon
- [ ] WebSocket subscription batcher
- [ ] Order management endpoints

### Phase 3: Vector Search & Context
- [ ] Qdrant collection setup and indexing
  - [ ] `regime_windows` collection (256-512 dims)
  - [ ] `news_docs` collection (768 dims, optional)
  - [ ] Payload filters (symbol, date, regime, volatility)
  - [ ] HNSW configuration (m=32, ef_construct=128)
  - [ ] Quantization (int8 scalar for cold data)
- [ ] FAISS hot index implementation
  - [ ] IndexIVFPQ or IndexHNSW configuration
  - [ ] Hourly refresh mechanism
  - [ ] Top-k search (<5ms target)
  - [ ] Sync with Qdrant warm tier
- [ ] Vector embedding pipeline (sentence-transformers)
  - [ ] Feature window → embedding conversion
  - [ ] Batch insertion to Qdrant
  - [ ] Real-time FAISS updates
- [ ] Hybrid search (hot/warm/cold tiers)
  - [ ] Query routing logic
  - [ ] Result fusion and consensus
  - [ ] Metadata filtering
- [ ] Context retrieval for agentic decisions
  - [ ] Historical pattern matching
  - [ ] Regime similarity search
  - [ ] Multi-horizon context aggregation

### Phase 4: Qt6 GUI Development
- [ ] Qt6 project structure (CMake/QMake)
- [ ] Main window and navigation
- [ ] Real-time market data visualization
- [ ] Order entry interface
- [ ] Portfolio dashboard
- [ ] WebSocket client integration

### Phase 5: ML & Agentic Features
- [ ] Enhanced feature engineering (80+ features)
- [ ] Model training pipeline automation
- [ ] Real-time scoring integration
- [ ] Agentic decision engine
- [ ] Risk management module
- [ ] Backtesting framework

### Phase 6: Production Readiness
- [ ] Database schema migrations (Alembic)
- [ ] Authentication & authorization
- [ ] Logging & observability (OpenTelemetry)
- [ ] Error handling & retry logic
- [ ] Performance optimization
- [ ] Security hardening
- [ ] CI/CD pipeline

### Phase 7: Advanced Features
- [ ] Multi-strategy support
- [ ] Paper trading mode
- [ ] Historical data backfill
- [ ] Technical indicators library
- [ ] Alert system
- [ ] Reporting & analytics

---

## 📚 Documentation

**📖 Start here:** See `docs/DOCUMENTATION_INDEX.md` for a complete guide to all documentation files.

### Key Markdown Documents

- **📋 Documentation Index**: `docs/DOCUMENTATION_INDEX.md` - Guide to all documentation
- **🏗️ Architecture**: `docs/Detailed_Solution_Doc_V01.md` - Complete technical architecture
- **📅 Development Plan**: `docs/Day_By_Day_Development_Plan.md` - Daily development roadmap
- **⚙️ CUDA Setup**: `docs/CUDA_SETUP.md` - GPU acceleration configuration (CUDA is default)
- **🔢 Version Alignment**: `docs/VERSION_ALIGNMENT.md` - Dependency version consistency

### Setup & Configuration Guides

- **🪟 Windows Setup**: `docs/MASTER_SETUP_GUIDE.txt` - Comprehensive Windows installation
- **🔧 Git Reference**: `docs/git_guide.txt` - Complete Git command reference
- **🔐 Maintenance**: `docs/Maintanance Activies.txt` - Regular maintenance checklist

### Additional Resources

- **📦 Docker Setup**: `docs/detailed_docker_postgres_setup.pdf` (in Archive)
- **📐 Architecture Docs**: `docs/Archieve/` - Historical architecture documents

### API Documentation

- **Interactive Docs**: http://localhost:8585/docs (Swagger UI)
- **ReDoc**: http://localhost:8585/redoc

---

## 🤝 Contributing

### Development Workflow

1. Create a feature branch: `git checkout -b feature/your-feature`
2. Make changes and test
3. Run linting: `make lint`
4. Format code: `make format`
5. Commit: `git commit -m "Add feature: description"`
6. Push: `git push origin feature/your-feature`
7. Create pull request

### Code Standards

- **Python**: Follow PEP 8, use type hints, docstrings
- **C++**: Follow Qt coding conventions
- **Commits**: Use conventional commit messages
- **Tests**: Write tests for new features

---

## 📝 Notes

- **Qt 6 License**: Free under LGPL v3 for desktop apps (use dynamic linking)
- **WSL2**: Preferred backend on Windows (Hyper-V is optional/legacy)
- **Poetry**: Primary dependency manager for local development
- **Docker**: Pip requirements exported for containerized builds
- **Secrets**: Never commit `secrets/` directory to version control
- **Models**: Pre-trained models stored in `models/` (may be large files)

---

## 📧 Contact

**Author**: Prateek Agarwal
**Email**: agarwal1986@gmail.com
**Repository**: https://github.com/agarwal1986-dot/Agentic_MSTOCK_QT6

---

## 📄 License

This project uses Qt6 under LGPL v3. See individual component licenses for details.

---

*(Last updated: 2025-01-27)*
