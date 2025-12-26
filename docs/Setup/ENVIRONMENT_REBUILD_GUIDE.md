# Environment Rebuild Guide
## Agentic mStock Trading Platform - Complete Python 3.12 Environment Setup

**Date:** 2025-01-27
**Purpose:** Comprehensive guide for rebuilding the virtual environment with Python 3.12

---

## Table of Contents

1. [Why Rebuild?](#why-rebuild)
2. [Prerequisites Check](#prerequisites-check)
3. [Quick Rebuild (Automated)](#quick-rebuild-automated)
4. [Step-by-Step Manual Rebuild](#step-by-step-manual-rebuild)
5. [Validation & Verification](#validation--verification)
6. [Troubleshooting](#troubleshooting)
7. [Compatibility Status](#compatibility-status)
8. [Summary](#summary)

---

## Why Rebuild?

### Python 3.12 Upgrade Rationale

**Issue:**
- `pandas-ta==0.4.71b0` (latest version) requires Python >=3.12
- Python 3.11 compatible versions of pandas-ta don't exist or are outdated
- Docker build was failing: "Could not find a version that satisfies the requirement pandas-ta"

**Solution:**
- **Upgraded to Python 3.12** to support latest pandas-ta version
- Python 3.12 is stable and widely adopted
- All dependencies are compatible with Python 3.12

### Benefits of Python 3.12

**Performance:**
- **10-60% faster** than Python 3.11
- Improved error messages
- Better type hints support

**Stability:**
- **Released:** October 2023
- **Stable:** Yes, production-ready
- **Widely adopted:** Used by major projects

**Compatibility:**
- **Backward compatible** with Python 3.11 code
- **All libraries support it** (as of 2025)
- **No breaking changes** for our codebase

### What Needs to Be Rebuilt

After upgrading to Python 3.12, you need to:
1. ✅ Recreate virtual environment with Python 3.12
2. ✅ Reinstall all dependencies
3. ✅ Update Poetry lock file
4. ✅ Verify all packages are compatible

---

## Prerequisites Check

### Step 1: Deactivate Virtual Environment

**Run this command:**
```powershell
deactivate
```

**Expected output:**
- Prompt changes from `(.venv) PS` to `PS`
- No error messages

### Step 2: Check System Python Version

**Run this command:**
```powershell
python --version
```

**Possible outcomes:**

#### Option A: Shows Python 3.12.x ✅
- **Good!** System Python is 3.12
- **Next:** Proceed to rebuild steps

#### Option B: Shows Python 3.11.x or lower ❌
- **Action needed:** Install Python 3.12
- **Options:**
  1. Download from: https://www.python.org/downloads/
  2. Or use: `winget install Python.Python.3.12`
  3. Or use: `pyenv install 3.12` (if pyenv installed)
- **After installation:** Restart terminal and check again

#### Option C: Shows "Python not found" ❌
- **Action needed:** Install Python 3.12
- **Download from:** https://www.python.org/downloads/
- **Important:** Check "Add Python to PATH" during installation

### Step 3: Check All Available Python Versions

**If system Python is not 3.12, check what's available:**

```powershell
py --list
```

**This shows all Python versions installed via Python Launcher.**

**Look for:**
- `-3.12` or `-3.12-64` → Python 3.12 is installed!

**If you see Python 3.12:**
- You can use: `py -3.12` to run Python 3.12
- Rebuild script will use it automatically

**If you don't see Python 3.12:**
- Install Python 3.12 first (see Step 2)

---

## Quick Rebuild (Automated)

### Option 1: Use Rebuild Script (Recommended)

```powershell
.\scripts\rebuild_env_python312.ps1
```

**What it does:**
- ✅ Checks for Python 3.12
- ✅ Removes old `.venv` directory
- ✅ Creates new venv with Python 3.12
- ✅ Upgrades pip
- ✅ Updates Poetry lock file
- ✅ Installs all dependencies
- ✅ Exports requirements for Docker

**Expected output:**
- ✅ Virtual environment created
- ✅ pip upgraded
- ✅ Poetry lock file updated
- ✅ All dependencies installed
- ✅ Requirements exported

**⏱️ This may take 5-10 minutes**

**⚠️ Note about TA-Lib on Windows:**
- TA-Lib may fail to install on Windows (requires C library pre-installation)
- This is **OK** - the code automatically uses `pandas-ta` instead
- TA-Lib will work in Docker (Linux) where the C library is pre-installed
- Your local development will use `pandas-ta` for all indicators

---

## Step-by-Step Manual Rebuild

### Step 1: Remove Old Virtual Environment

```powershell
Remove-Item -Recurse -Force .venv
```

### Step 2: Create New Virtual Environment

```powershell
# Use Python 3.12 explicitly
python3.12 -m venv .venv

# Or if python3.12 is not in PATH:
py -3.12 -m venv .venv
```

### Step 3: Activate Virtual Environment

```powershell
.\.venv\Scripts\activate
```

### Step 4: Upgrade pip

```powershell
python -m pip install --upgrade pip
```

### Step 5: Update Poetry Lock File

```powershell
poetry lock
```

**If lock fails:**
```powershell
# Try removing poetry.lock and recreating
Remove-Item poetry.lock
poetry lock
```

### Step 6: Install Dependencies

```powershell
poetry install --with api,db,vector,ml,indicators,dev
```

### Step 7: Export Requirements

```powershell
.\scripts\export_requirements_for_docker.ps1
```

---

## Validation & Verification

### Validate Python 3.12 Compatibility

```powershell
.\scripts\validate_python312_compatibility.ps1
```

**This checks:**
- ✅ All dependencies are compatible with Python 3.12
- ✅ Reports any incompatible packages
- ✅ Provides recommendations

**Expected output:**
- ✅ Python 3.12 detected
- ✅ Compatible: X packages
- ✅ All verified dependencies are compatible with Python 3.12!

### Verify Installation

```powershell
# Check Python version
python --version
# Should show: Python 3.12.x

# Check Poetry environment
poetry env info
# Should show Python 3.12

# List installed packages
poetry show

# Verify pandas-ta version
poetry show pandas-ta
# Should show: pandas-ta 0.4.71b0
```

### Test Imports

```powershell
# Test imports
python -c "import pandas_ta; print('✅ pandas-ta OK')"
python -c "import talib; print('✅ TA-Lib OK')"
python -c "import fastapi; print('✅ FastAPI OK')"
```

**Expected output:**
```
✅ pandas-ta OK
✅ TA-Lib OK (or will use pandas-ta if TA-Lib not available on Windows)
✅ FastAPI OK
```

### Run Full Setup

```powershell
.\scripts\driver.bat
```

**The driver script:**
- ✅ Checks for Python 3.12
- ✅ Validates compatibility automatically
- ✅ Updates Poetry lock file
- ✅ Installs dependencies
- ✅ Exports requirements
- ✅ Validates synchronization
- ✅ Builds Docker (if Docker is running)

---

## Troubleshooting

### Issue: "Python 3.12 not found"

**Solution:**
1. Install Python 3.12 from python.org
2. Add to PATH during installation
3. Restart terminal/PowerShell
4. Verify: `python --version`

**Alternative:**
```powershell
# Check available Python versions
py --list

# Use specific version
py -3.12 -m venv .venv
```

### Issue: "Poetry lock fails"

**Solution:**
```powershell
# Try removing poetry.lock and recreating
Remove-Item poetry.lock
poetry lock
```

### Issue: "Dependencies fail to install"

**Solution:**
1. Check Python version: `python --version`
2. Run compatibility check: `.\scripts\validate_python312_compatibility.ps1`
3. Check Poetry version: `poetry --version`
4. Update Poetry: `pipx upgrade poetry`

### Issue: "pandas-ta still fails"

**Solution:**
1. Verify Python 3.12: `python --version`
2. Check pyproject.toml has: `python = ">=3.12,<3.15"`
3. Run: `poetry lock --no-update`
4. Run: `poetry install --with indicators`

### Issue: "TA-Lib fails on Windows"

**This is expected and OK!**
- TA-Lib requires C library pre-installation on Windows
- The code automatically falls back to `pandas-ta`
- TA-Lib will work in Docker (Linux)
- No action needed - development will use `pandas-ta`

---

## Compatibility Status

### All Dependencies Compatible with Python 3.12:

| Dependency | Python 3.12 Support | Status |
|------------|---------------------|--------|
| **TA-Lib** | ✅ Yes | Compatible |
| **pandas-ta** | ✅ Yes (0.4.71b0) | Now works |
| **FastAPI** | ✅ Yes | Compatible |
| **PyTorch** | ✅ Yes (2.9.1) | Compatible |
| **pandas** | ✅ Yes (2.3.3) | Compatible |
| **NumPy** | ✅ Yes (2.0.0) | Compatible |
| **scikit-learn** | ✅ Yes | Compatible |
| **transformers** | ✅ Yes | Compatible |
| **Qdrant** | ✅ Yes | Compatible |
| **PostgreSQL** | ✅ Yes | Compatible |
| **requests** | ✅ Yes | Compatible |
| **pydantic** | ✅ Yes | Compatible |
| **cryptography** | ✅ Yes | Compatible |
| **psycopg** | ✅ Yes | Compatible |
| **SQLAlchemy** | ✅ Yes | Compatible |
| **qdrant-client** | ✅ Yes | Compatible |
| **faiss-cpu** | ✅ Yes | Compatible |
| **sentence-transformers** | ✅ Yes | Compatible |
| **pytest** | ✅ Yes | Compatible |
| **black** | ✅ Yes | Compatible |
| **ruff** | ✅ Yes | Compatible |
| **mypy** | ✅ Yes | Compatible |

**All dependencies are compatible with Python 3.12!** ✅

---

## Summary

### Quick Rebuild Commands

**Complete rebuild (automated):**
```powershell
.\scripts\rebuild_env_python312.ps1
```

**Validate compatibility:**
```powershell
.\scripts\validate_python312_compatibility.ps1
```

**Full setup:**
```powershell
.\scripts\driver.bat
```

### Success Checklist

After rebuild, verify:
- [ ] Python version is 3.12.x (`python --version`)
- [ ] Virtual environment is active (`.venv` exists)
- [ ] All dependencies installed (`poetry show`)
- [ ] pandas-ta version is 0.4.71b0 (`poetry show pandas-ta`)
- [ ] Poetry lock file updated (`poetry.lock` exists and is recent)
- [ ] Requirements exported successfully (`requirements/` directory has all files)
- [ ] Docker build succeeds (if Docker is running)

### Changes Made

**1. `pyproject.toml`**
```toml
# Before
python = ">=3.11,<3.15"
pandas-ta = "^0.3.14b0"

# After
python = ">=3.12,<3.15"
pandas-ta = "^0.4.71b0"
```

**2. `docker/Dockerfile`**
```dockerfile
# Before
FROM python:3.11-slim

# After
FROM python:3.12-slim
```

**3. Export Scripts**
- Updated fallback version to `pandas-ta==0.4.71b0`
- Updated requirements.txt documentation

---

**Status:** ✅ **Ready to Rebuild - All Tools and Scripts Available**

**Next Steps:**
1. Run: `.\scripts\rebuild_env_python312.ps1`
2. Run: `.\scripts\validate_python312_compatibility.ps1`
3. Run: `.\scripts\driver.bat`

---

**End of Environment Rebuild Guide**

