# Requirements Synchronization Guide
## Agentic mStock Trading Platform - Ensuring Requirements Stay in Sync

**Last Updated:** 2025-01-27
**Purpose:** Guide for maintaining consistency between `pyproject.toml`, exported requirements, and documentation files.

---

## 📋 Overview

This project uses a **multi-file requirements system**:

1. **`pyproject.toml`** - Source of truth (Poetry configuration)
2. **`build_requirements/*.txt`** - Generated files for Docker builds
3. **`requirements/requirements.txt`** - Documentation/reference file

**Key Principle:** Always edit `pyproject.toml` first, then regenerate exported files.

---

## 🔄 Dependency Flow & Synchronization

### Complete Dependency Flow

This diagram shows how dependencies flow from source to installation:

```
┌─────────────────────────────────────────────────────────────┐
│                    SOURCE OF TRUTH                           │
│                                                               │
│  pyproject.toml (Poetry Configuration)                       │
│  - Contains ALL dependencies                                 │
│  - Organized by groups: api, db, vector, ml, indicators, dev │
│  - This is the PRIMARY source                                │
└─────────────────────────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────┐
│              LOCAL DEVELOPMENT (Poetry)                      │
│                                                               │
│  poetry install --with api,db,vector,ml,indicators,dev       │
│  ↓                                                            │
│  Installs directly from pyproject.toml                       │
│  - TA-Lib (if C library available)                          │
│  - pandas-ta                                                 │
│  - All other dependencies                                    │
└─────────────────────────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────┐
│              EXPORT FOR DOCKER (Export Scripts)              │
│                                                               │
│  scripts/export_requirements_for_docker.ps1                  │
│  ↓                                                            │
│  poetry export --with indicators                             │
│  ↓                                                            │
│  Creates: build_requirements/indicators.txt                  │
│  - Contains TA-Lib and pandas-ta                            │
│  - Included in build_requirements/all.txt                    │
└─────────────────────────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────┐
│              DOCKER BUILD (Dockerfile)                      │
│                                                               │
│  1. Install TA-Lib C library (from source)                 │
│  2. pip install -r build_requirements/all.txt              │
│     ↓                                                         │
│     - Installs TA-Lib Python bindings                       │
│     - Installs pandas-ta                                     │
│     - Installs all other dependencies                        │
└─────────────────────────────────────────────────────────────┘
```

### Synchronization Flow

```
┌─────────────────┐
│ pyproject.toml  │ ← Edit here (source of truth)
└────────┬────────┘
         │
         │ poetry lock
         ▼
┌─────────────────┐
│  poetry.lock    │ ← Auto-generated lock file
└────────┬────────┘
         │
         │ export_requirements_for_docker.ps1
         ▼
┌─────────────────────────────┐
│ build_requirements/         │
│   ├── base.txt              │
│   ├── api.txt               │
│   ├── db-postgres.txt       │
│   ├── vector.txt            │
│   ├── ml-light.txt          │
│   ├── indicators.txt        │
│   ├── dev.txt               │
│   ├── broker-mstock.txt     │
│   └── all.txt               │ ← Master file for Docker
└─────────────────────────────┘
         │
         │ (optional) Manual sync
         ▼
┌─────────────────────────────┐
│ requirements/requirements.txt│ ← Documentation only
└─────────────────────────────┘
```

### File Roles

#### 1. `pyproject.toml` (Source of Truth)
- **Role:** Primary dependency definition
- **Used By:** Poetry, export scripts
- **Contains:** All dependencies organized by groups
- **Installation:** `poetry install --with indicators`

#### 2. `requirements/requirements.txt` (Legacy/Documentation)
- **Role:** Human-readable documentation, legacy backup
- **Used By:** Manual reference, documentation
- **Note:** This file is **NOT automatically used** for installation
- **If you edit this file:** You must also update `pyproject.toml` for changes to take effect

#### 3. `build_requirements/*.txt` (Generated for Docker)
- **Role:** Docker build requirements
- **Used By:** Dockerfile
- **Generated By:** Export scripts from Poetry
- **Files:** `indicators.txt`, `all.txt`, etc.

---

## ✅ Adding New Dependencies

### Step 1: Add to pyproject.toml

**Option A: Add to existing group**
```powershell
poetry add package-name --group api
```

**Option B: Add to new group**
```powershell
# 1. Add to pyproject.toml manually:
[tool.poetry.group.newgroup.dependencies]
new-package = "1.0.0"

# 2. Update export script to include new group
# 3. Run poetry lock
```

### Step 2: Update Lock File

```powershell
poetry lock
```

**Why:** Syncs `poetry.lock` with `pyproject.toml` changes.

### Step 3: Export for Docker

```powershell
.\scripts\export_requirements_for_docker.ps1
```

**What it does:**
- ✅ Exports all groups to `build_requirements/`
- ✅ Creates fallback files if Poetry export fails
- ✅ Updates `all.txt` to include all groups
- ✅ Validates file creation

### Step 4: Validate Sync

```powershell
.\scripts\validate_requirements_sync.ps1
```

**What it checks:**
- ✅ All required files exist
- ✅ Files are not empty
- ✅ `all.txt` includes all groups
- ✅ No missing dependencies

### Step 5: (Optional) Update Documentation

If you maintain `requirements/requirements.txt` for documentation:
- Manually update it to reflect `pyproject.toml` changes
- This file is **NOT** used for installation (Poetry is source of truth)

---

## 🛡️ Robust Error Handling

### Automatic Fallback

The export script includes **robust error handling**:

1. **Poetry Export Fails:**
   - Script detects failure
   - Creates fallback file with direct package specs from `pyproject.toml`
   - Ensures Docker build doesn't fail

2. **Lock File Out of Sync:**
   - Driver script runs `poetry lock` first
   - Then exports requirements
   - Validates all files created

3. **Missing Groups:**
   - Script validates all expected groups
   - Reports missing files clearly
   - Provides fix instructions

### Example: Adding New Group

**1. Add to pyproject.toml:**
```toml
[tool.poetry.group.monitoring.dependencies]
prometheus-client = "0.20.0"
grafana-api = "1.0.3"
```

**2. Update export script:**
```powershell
# In scripts/export_requirements_for_docker.ps1
# Add to $GroupConfig:
"monitoring" = @{
    File = "monitoring.txt"
    Fallback = @("prometheus-client==0.20.0", "grafana-api==1.0.3")
}
```

**3. Update group order in all.txt generation:**
```powershell
$groupOrder = @("api", "db", "vector", "ml", "indicators", "monitoring", "dev")
```

**4. Run sync:**
```powershell
poetry lock
.\scripts\export_requirements_for_docker.ps1
.\scripts\validate_requirements_sync.ps1
```

---

## 🔍 Validation Checklist

After adding/updating dependencies, verify:

- [ ] `pyproject.toml` updated
- [ ] `poetry lock` run successfully
- [ ] Export script completed without errors
- [ ] All files in `build_requirements/` exist and are not empty
- [ ] `all.txt` includes all groups
- [ ] Validation script passes
- [ ] Docker build succeeds

---

## 🚨 Common Issues & Fixes

### Issue: "indicators.txt not created"

**Cause:** Poetry lock file out of sync

**Fix:**
```powershell
poetry lock
.\scripts\export_requirements_for_docker.ps1
```

### Issue: "all.txt missing includes"

**Cause:** Export script didn't update `all.txt`

**Fix:**
```powershell
# Re-run export (it will regenerate all.txt)
.\scripts\export_requirements_for_docker.ps1
```

### Issue: "Docker build fails: package not found"

**Cause:** Package not in exported requirements

**Fix:**
1. Check `pyproject.toml` has the package
2. Run `poetry lock`
3. Re-export requirements
4. Rebuild Docker

### Issue: "Export script fails for new group"

**Cause:** New group not in `$GroupConfig`

**Fix:**
1. Add group to `$GroupConfig` in export script
2. Add fallback packages
3. Update `$groupOrder` array
4. Re-run export

---

## 📊 File Roles Summary

| File | Role | Updated By | Used For |
|------|------|------------|----------|
| `pyproject.toml` | Source of truth | Manual/`poetry add` | Poetry installation |
| `poetry.lock` | Lock file | `poetry lock` | Dependency resolution |
| `build_requirements/*.txt` | Docker requirements | Export script | Docker builds |
| `requirements/requirements.txt` | Documentation | Manual | Reference only |

---

## 🔧 Automated Sync (Driver Script)

The driver script (`driver.bat` / `driver.ps1`) handles everything automatically:

```powershell
.\docs\driver.bat
```

**What it does:**
1. ✅ Runs `poetry lock` (syncs lock file)
2. ✅ Installs dependencies from `pyproject.toml`
3. ✅ Exports to `build_requirements/`
4. ✅ Validates all files created
5. ✅ Reports any issues

**Use this for:**
- Initial setup
- After dependency changes
- Before Docker builds
- Regular maintenance

---

## 📝 Best Practices

1. **Always edit `pyproject.toml` first** - Never edit exported files directly
2. **Run validation after changes** - Use `validate_requirements_sync.ps1`
3. **Use driver script** - It handles everything automatically
4. **Check Docker builds** - Final validation that everything works
5. **Document new groups** - Update README and guides when adding groups

---

## 🎯 Quick Reference

```powershell
# Add dependency to existing group
poetry add package-name --group api
poetry lock
.\scripts\export_requirements_for_docker.ps1

# Validate everything is synced
.\scripts\validate_requirements_sync.ps1

# Full sync (recommended)
.\docs\driver.bat
```

---

## 📊 Implementation Summary

### What Was Implemented

#### 1. Dynamic Group Detection & Export
- ✅ Export script now dynamically handles all groups from `pyproject.toml`
- ✅ Automatic fallback for each group if Poetry export fails
- ✅ Graceful error handling with clear messages
- ✅ Validates file creation and content

#### 2. Comprehensive Validation
- ✅ New validation script (`validate_requirements_sync.ps1`)
- ✅ Checks all required files exist and are not empty
- ✅ Validates `all.txt` includes all groups
- ✅ Reports missing or out-of-sync files

#### 3. Enhanced Driver Script
- ✅ Validates all exported files after export
- ✅ Checks `all.txt` includes all groups
- ✅ Reports issues clearly with fix instructions
- ✅ Handles Poetry lock file sync automatically

#### 4. Future-Proof Architecture
- ✅ Easy to add new groups (just update `$GroupConfig`)
- ✅ Automatic fallback ensures Docker builds never fail
- ✅ Clear documentation for adding dependencies
- ✅ Validation ensures everything stays in sync

### Current Groups

| Group | File | Fallback Packages |
|-------|------|-------------------|
| `api` | `api.txt` | fastapi, uvicorn, httpx |
| `db` | `db-postgres.txt` | psycopg, SQLAlchemy, alembic |
| `vector` | `vector.txt` | qdrant-client, faiss-cpu |
| `ml` | `ml-light.txt` | pandas, scipy, torch, numpy, etc. |
| `indicators` | `indicators.txt` | TA-Lib, pandas-ta |
| `dev` | `dev.txt` | pytest, black, ruff, mypy, etc. |

**All groups are:**
- ✅ Exported automatically
- ✅ Have fallback packages
- ✅ Included in `all.txt`
- ✅ Validated after export

### Benefits

**For Developers:**
- ✅ No manual file editing
- ✅ Automatic error handling
- ✅ Clear error messages
- ✅ Easy to add dependencies

**For CI/CD:**
- ✅ Reliable builds
- ✅ Automatic validation
- ✅ Clear failure messages
- ✅ Easy troubleshooting

**For Maintenance:**
- ✅ Future-proof architecture
- ✅ Easy to extend
- ✅ Comprehensive validation
- ✅ Clear documentation

---

## 🔢 Version Alignment

### Critical Dependencies

#### NumPy
- **Version**: `2.0.0`
- **Location**:
  - `pyproject.toml` line 101: `numpy = "2.0.0"`
  - `docker/Dockerfile` line 92: Pinned before package installation
  - `build_requirements/ml-light.txt`: Exported from Poetry
- **Why**: Fixes Windows compatibility issue (secrets module shadowing), compatible with PyTorch 2.9.1
- **Installation Order**: MUST be installed BEFORE PyTorch in Dockerfile

#### PyTorch
- **Version**: `2.9.1` (or `2.9.1+cpu` for CPU-only)
- **Location**:
  - `pyproject.toml`: Not explicitly listed (installed via sentence-transformers dependency)
  - `docker/Dockerfile`: Optional install via `INSTALL_TORCH=1` arg
  - `build_requirements/ml-light.txt`: `torch==2.9.1`
- **Note**: Dockerfile can override with CPU-only build if `INSTALL_TORCH=1`

### Version Control Strategy

**Source of Truth:** `pyproject.toml` is the single source of truth for all dependency versions.

**Export Process:**
1. Poetry exports dependencies to `build_requirements/` via export script
2. This happens automatically during `driver.bat` setup
3. `build_requirements/` is **NOT** committed to Git (in `.gitignore`)

**Docker Build Process:**
1. NumPy 2.0.0 is pinned FIRST (before any other packages)
2. All requirements installed from `build_requirements/all.txt`
3. Optional PyTorch CPU-only override if `INSTALL_TORCH=1`

### Version Alignment Checklist

When updating dependencies, ensure:

- [ ] Version in `pyproject.toml` matches intended version
- [ ] Run `poetry lock` to update `poetry.lock`
- [ ] Run export script to regenerate `build_requirements/`
- [ ] Verify `build_requirements/ml-light.txt` has correct NumPy version
- [ ] Verify `docker/Dockerfile` pins NumPy before package installation
- [ ] Test Docker build: `docker build -t trading-platform:latest -f docker/Dockerfile .`
- [ ] Test local venv: `poetry install --with ml`

### Version Alignment Issues

#### NumPy Import Error: "cannot import name randbits"
**Cause**: NumPy binary incompatibility, corrupted installation, or local `secrets/` directory shadowing Python's built-in `secrets` module

**Fix**:
1. Remove `secrets/__init__.py` if it exists (it shadows Python's built-in secrets module)
2. Reinstall NumPy: `pip uninstall numpy -y && pip install numpy==2.0.0`
3. Or recreate venv: Remove `.venv` and run `driver.bat`

#### PyTorch Version Mismatch
**Cause**: Dockerfile using old version vs exported requirements

**Fix**: Updated Dockerfile to use 2.9.1 (or let exported requirements handle it)

#### Version Drift Between Files
**Cause**: Manual edits without running export script

**Fix**: Always update `pyproject.toml`, then run export script

### Files to Check for Version Alignment

1. `pyproject.toml` - Source of truth
2. `poetry.lock` - Locked versions (auto-generated)
3. `build_requirements/*.txt` - Exported requirements (auto-generated)
4. `docker/Dockerfile` - Docker build configuration
5. `.venv/` - Local virtual environment (recreated via driver.bat)

---

## ✅ Verification & Installation

### Ensuring Requirements Are Installed

**The driver script ensures everything is installed:**

1. **Poetry Install** (from pyproject.toml):
   ```powershell
   poetry install --with api,db,vector,ml,indicators,dev
   ```
   - Installs TA-Lib and pandas-ta directly
   - Uses pyproject.toml as source

2. **Export for Docker**:
   ```powershell
   .\scripts\export_requirements_for_docker.ps1
   ```
   - Exports indicators group to `build_requirements/indicators.txt`
   - Includes in `build_requirements/all.txt`

3. **Docker Build**:
   - Installs TA-Lib C library
   - Installs from `build_requirements/all.txt`
   - Includes TA-Lib and pandas-ta

### Verification Commands

**After running driver.bat, verify:**

```powershell
# 1. Check Poetry installed indicators
poetry show --group indicators

# 2. Check export created indicators.txt
ls build_requirements/indicators.txt

# 3. Check all.txt includes indicators
cat build_requirements/all.txt | Select-String "indicators"

# 4. Check Docker has both libraries
docker exec api python -c "import talib; print('TA-Lib OK')"
docker exec api python -c "import pandas_ta; print('pandas-ta OK')"
```

### Manual Installation (If Needed)

**Note:** This is NOT recommended. Use Poetry instead.

```powershell
# Activate virtual environment
.\.venv\Scripts\activate

# Install from requirements.txt (if you really need to)
pip install -r requirements/requirements.txt
```

**However:** This may fail for TA-Lib on Windows (requires C library compilation).

**Better approach:** Use Poetry (handles TA-Lib better):
```powershell
poetry install --with indicators
```

### How Requirements Are Installed

| Method | Source File | Installs Indicators? |
|--------|-------------|---------------------|
| **Driver Script** | `pyproject.toml` | ✅ Yes (automatic) |
| **Poetry Install** | `pyproject.toml` | ✅ Yes |
| **Docker Build** | `build_requirements/all.txt` | ✅ Yes (from Poetry export) |
| **Manual pip** | `requirements/requirements.txt` | ⚠️ May fail (TA-Lib needs C lib) |

### What Gets Installed

**Local Development (Poetry):**
- TA-Lib (if C library available on Windows)
- pandas-ta (always works)

**Docker Container:**
- TA-Lib C library (compiled in Dockerfile)
- TA-Lib Python bindings
- pandas-ta

---

**Status:** ✅ All requirements handling is now robust and future-proof

**Last Updated:** 2025-01-27

