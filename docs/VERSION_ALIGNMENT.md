# Version Alignment Documentation
## Agentic mStock Trading Platform - Dependency Version Consistency

This document ensures all dependency versions are aligned across:
- `pyproject.toml` (Poetry source of truth)
- `build_requirements/` (Exported for Docker)
- `docker/Dockerfile` (Docker build configuration)
- Virtual environment installations

---

## Critical Dependencies

### NumPy
- **Version**: `2.0.0`
- **Location**:
  - `pyproject.toml` line 101: `numpy = "2.0.0"`
  - `docker/Dockerfile` line 92: Pinned before package installation
  - `build_requirements/ml-light.txt`: Exported from Poetry
- **Why**: Fixes Windows compatibility issue (secrets module shadowing), compatible with PyTorch 2.9.1
- **Installation Order**: MUST be installed BEFORE PyTorch in Dockerfile

### PyTorch
- **Version**: `2.9.1` (or `2.9.1+cpu` for CPU-only)
- **Location**:
  - `pyproject.toml`: Not explicitly listed (installed via sentence-transformers dependency)
  - `docker/Dockerfile`: Optional install via `INSTALL_TORCH=1` arg
  - `build_requirements/ml-light.txt`: `torch==2.9.1` (for Python 3.11)
- **Note**: Dockerfile can override with CPU-only build if `INSTALL_TORCH=1`

---

## Version Control Strategy

### Source of Truth
**`pyproject.toml`** is the single source of truth for all dependency versions.

### Export Process
1. Poetry exports dependencies to `build_requirements/` via:
   ```powershell
   scripts/export_requirements_for_docker.ps1
   ```
2. This happens automatically during `driver.bat` setup
3. `build_requirements/` is **NOT** committed to Git (in `.gitignore`)

### Docker Build Process
1. NumPy 2.0.0 is pinned FIRST (before any other packages)
2. All requirements installed from `build_requirements/all.txt`
3. Optional PyTorch CPU-only override if `INSTALL_TORCH=1`

---

## Verification Checklist

When updating dependencies, ensure:

- [ ] Version in `pyproject.toml` matches intended version
- [ ] Run `poetry lock` to update `poetry.lock`
- [ ] Run export script to regenerate `build_requirements/`
- [ ] Verify `build_requirements/ml-light.txt` has correct NumPy version
- [ ] Verify `docker/Dockerfile` pins NumPy before package installation
- [ ] Test Docker build: `docker build -t trading-platform:latest -f docker/Dockerfile .`
- [ ] Test local venv: `poetry install --with ml`

---

## Common Issues

### NumPy Import Error: "cannot import name randbits"
**Cause**: NumPy binary incompatibility, corrupted installation, or local `secrets/` directory shadowing Python's built-in `secrets` module
**Fix**:
1. Remove `secrets/__init__.py` if it exists (it shadows Python's built-in secrets module)
2. Reinstall NumPy: `pip uninstall numpy -y && pip install numpy==2.0.0`
3. Or recreate venv: Remove `.venv` and run `driver.bat`

### PyTorch Version Mismatch
**Cause**: Dockerfile using old version (2.2.1) vs exported requirements (2.9.1)
**Fix**: Updated Dockerfile to use 2.9.1 (or let exported requirements handle it)

### Version Drift Between Files
**Cause**: Manual edits without running export script
**Fix**: Always update `pyproject.toml`, then run export script

---

## Files to Check for Version Alignment

1. `pyproject.toml` - Source of truth
2. `poetry.lock` - Locked versions (auto-generated)
3. `build_requirements/*.txt` - Exported requirements (auto-generated)
4. `docker/Dockerfile` - Docker build configuration
5. `.venv/` - Local virtual environment (recreated via driver.bat)

---

## Last Updated
2025-01-27 - Updated NumPy to 2.0.0 (fixes Windows compatibility), aligned with PyTorch 2.9.1 across all files

