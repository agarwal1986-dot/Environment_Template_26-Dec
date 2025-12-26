# Scripts Quick Reference Guide
## Agentic mStock Trading Platform

Quick reference for all scripts with execution commands and use cases.

---

## 🚀 Driver Scripts (Main Setup)

### Windows (PowerShell)
```powershell
# Full setup
.\scripts\driver.bat

# Test mode (dry-run, no changes)
.\scripts\driver.bat -DryRun

# Setup without Docker
.\scripts\driver.bat -SkipDocker
```

### Windows (PowerShell Direct)
```powershell
.\scripts\driver.ps1
.\scripts\driver.ps1 -DryRun
.\scripts\driver.ps1 -SkipDocker
.\scripts\driver.ps1 -Quiet
```

### Linux/macOS (Bash)
```bash
./scripts/driver.sh
./scripts/driver.sh -DryRun
./scripts/driver.sh -SkipDocker
```

**Purpose:** One-click setup - installs dependencies, configures environment, starts Docker services.

---

## 🐍 Python Scripts (Backend)

### API Server
```bash
# Run FastAPI server
poetry run uvicorn scripts.backend.api.app:app --host 127.0.0.1 --port 8585

# Or with venv activated
python -m uvicorn scripts.backend.api.app:app --host 127.0.0.1 --port 8585
```
**File:** `scripts/backend/api/app.py`
**Purpose:** FastAPI backend with ML inference endpoints.

---

### ML Training Scripts

#### Train ScorerMLP (Binary Classification)
```bash
# Basic training (synthetic data)
python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp --epochs 5 --out models/Demo/scorer.pt

# With real CSV data
python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp --csv data/features.csv --epochs 10

# Custom architecture
python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp --in-dim 80 --hidden 256 --epochs 10
```
**File:** `scripts/backend/ml/TRAIN_EVAL/train_torch_mlp.py`
**Purpose:** Trains MLP model for trading signal scoring.

#### Train TSMixer (Time Series Forecasting)
```bash
# Basic training
python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer --epochs 5 --out models/Demo/tsmixer.pt

# With real CSV data
python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer --csv data/timeseries.csv --epochs 10

# Custom parameters
python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer --length 64 --channels 32 --horizon 20 --epochs 10
```
**File:** `scripts/backend/ml/TRAIN_EVAL/train_tsmixer.py`
**Purpose:** Trains TSMixer model for price prediction.

#### Evaluate Models
```bash
# Evaluate both MLP and TSMixer models
python -m scripts.backend.ml.TRAIN_EVAL.eval_tsmixer_torch_mlp
```
**File:** `scripts/backend/ml/TRAIN_EVAL/eval_tsmixer_torch_mlp.py`
**Purpose:** Evaluates trained models with metrics (accuracy, ROC-AUC, MSE, MAE, RMSE).

#### Test ML Training (PowerShell - Automated Workflow)
```powershell
.\scripts\backend\ml\TEST_ML_TRAINING.ps1
```
**File:** `scripts/backend/ml/TEST_ML_TRAINING.ps1`
**Purpose:** Automated test workflow - trains both models with synthetic data and evaluates them.

**Note:** ⚠️ Uses SYNTHETIC/FAKE DATA for testing only. Not for production.

---

### Feature Engineering

#### Feature Pipeline
```python
# Import and use
from scripts.backend.features.feature_pipeline import make_80_features
import numpy as np

ohlcv = np.array([...])  # Shape: (N, 5) - [Open, High, Low, Close, Volume]
features = make_80_features(ohlcv)  # Returns: (80,) feature vector
```
**File:** `scripts/backend/features/feature_pipeline.py`
**Purpose:** Converts OHLCV data to 80-feature vector for ML models.

#### Technical Indicators
```python
# Import and use
from scripts.backend.features.technical_indicators import TechnicalIndicators

# Real-time trading (TA-Lib preferred)
indicators = TechnicalIndicators(mode="realtime", prefer="talib")
rsi = indicators.rsi(close_prices, period=14)

# ML feature engineering (pandas-ta preferred)
indicators = TechnicalIndicators(mode="ml", prefer="pandas-ta")
supertrend = indicators.supertrend(high, low, close)
```
**File:** `scripts/backend/features/technical_indicators.py`
**Purpose:** Hybrid technical indicators (TA-Lib + pandas-ta).

---

## 🔧 PowerShell Setup Scripts

### Virtual Environment Management

#### List All Virtual Environments
```powershell
.\scripts\setup\list_all_envs.ps1
```
**Purpose:** Scans and lists all Python virtual environments on system.

#### Cleanup Virtual Environments
```powershell
.\scripts\setup\cleanup_venvs.ps1
```
**Purpose:** Interactive menu to remove old/unused virtual environments.

#### Recreate Virtual Environment
```powershell
.\scripts\setup\recreate_venv.ps1
```
**Purpose:** Safely removes and recreates .venv (handles locked files).

#### Rebuild Environment for Python 3.12
```powershell
.\scripts\setup\rebuild_env_python312.ps1
```
**Purpose:** Rebuilds venv with Python 3.12 and reinstalls dependencies.

---

### Dependency Management

#### Export Requirements for Docker
```powershell
.\scripts\setup\export_requirements_for_docker.ps1
```
**Purpose:** Exports Poetry groups to pip requirements files for Docker builds.

#### Install TA-Lib Locally (Windows)
```powershell
.\scripts\setup\install_talib_local.ps1
```
**Purpose:** Installs TA-Lib Python package (requires C library or pre-built wheel).

---

### PowerShell Profile Setup
```powershell
# Normal setup (adds missing components)
.\scripts\setup\setup_powershell_profile.ps1

# Rebuild completely (backup + fresh profile)
.\scripts\setup\setup_powershell_profile.ps1 -Rebuild
```
**Purpose:** Sets up PowerShell profile with shortcuts (dcb, dcu, dcd, venva, etc.).

---

## ✅ PowerShell Validation Scripts

### Validate Python 3.12 Compatibility
```powershell
.\scripts\validation_scripts\validate_python312_compatibility.ps1
```
**Purpose:** Checks if all dependencies are compatible with Python 3.12.

### Validate Requirements Sync
```powershell
.\scripts\validation_scripts\validate_requirements_sync.ps1
```
**Purpose:** Verifies Poetry lock file matches pyproject.toml.

### Verify GPU/CUDA
```powershell
.\scripts\validation_scripts\verify_gpu.ps1
```
**Purpose:** Verifies GPU/CUDA is accessible in Docker container.

### Verify Local Components
```powershell
.\scripts\validation_scripts\verify_local_components.ps1
```
**Purpose:** Checks if all local components are installed correctly.

---

## 🐚 Shell Scripts (Linux/macOS)

### Export Requirements for Docker (Bash)
```bash
bash scripts/setup/export_requirements_for_docker.sh
```
**Purpose:** Exports Poetry groups to pip requirements files (Linux/macOS version).

---

## 📦 Module Files (Do Not Execute Directly)

These are imported by other scripts:

- `scripts/backend/ml/MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/torch_mlp.py` - ScorerMLP model definition
- `scripts/backend/ml/MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/tsmixer_mlp.py` - TSMixer model definition

**⚠️ Do not run these directly - they are modules imported by training scripts.**

---

## 🎯 Common Workflows

### Initial Setup
```powershell
# 1. Run driver script
.\scripts\driver.bat

# 2. Setup PowerShell profile (optional but recommended)
.\scripts\setup\setup_powershell_profile.ps1

# 3. Verify setup
.\scripts\validation_scripts\verify_local_components.ps1
```

### Train ML Models
```powershell
# Option 1: Automated test (synthetic data)
.\scripts\backend\ml\TEST_ML_TRAINING.ps1

# Option 2: Manual training with real data
python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp --csv data/features.csv --epochs 10
python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer --csv data/timeseries.csv --epochs 10

# Evaluate models
python -m scripts.backend.ml.TRAIN_EVAL.eval_tsmixer_torch_mlp
```

### Environment Management
```powershell
# List all environments
.\scripts\setup\list_all_envs.ps1

# Cleanup old environments
.\scripts\setup\cleanup_venvs.ps1

# Recreate venv if corrupted
.\scripts\setup\recreate_venv.ps1
```

### Docker Operations (After Profile Setup)
```powershell
# Build images
dcb

# Start services
dcu

# View logs
dcl

# Check health
dchealth

# Stop services
dcd
```

---

## 📝 Notes

- **PowerShell Execution Policy:** If scripts fail, use: `powershell -ExecutionPolicy Bypass -File <script>`
- **Virtual Environment:** Most Python scripts require venv activated or use `poetry run`
- **Docker:** Many scripts require Docker to be running
- **Project Root:** Run scripts from project root (`C:\Agentic_MSTOCK_QT6`)

---

## 🔗 Related Documentation

- **Setup Guide:** `docs/Setup/MASTER_SETUP_GUIDE.md`
- **ML Scripts Sequence:** `docs/Project_Documents/ML_SCRIPTS_SEQUENCE.md`
- **Technical Indicators:** `docs/Project_Documents/TECHNICAL_INDICATORS_HYBRID_GUIDE.md`
- **Git Guide:** `docs/GIT_GUIDE.md`

---

*Last Updated: 2025-01-27*

