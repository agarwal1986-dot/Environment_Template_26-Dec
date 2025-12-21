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
- **Version**: `1.26.4`
- **Location**:
  - `pyproject.toml` line 100: `numpy = "1.26.4"`
  - `docker/Dockerfile` line 75: Pinned before package installation
  - `build_requirements/ml-light.txt`: Exported from Poetry
- **Why**: Compatible with PyTorch 2.9.1 and Python 3.11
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
1. NumPy 1.26.4 is pinned FIRST (before any other packages)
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
**Cause**: NumPy binary incompatibility or corrupted installation
**Fix**:
1. Reinstall NumPy: `pip uninstall numpy -y && pip install numpy==1.26.4`
2. Or recreate venv: Remove `.venv` and run `driver.bat`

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
2025-01-27 - Aligned NumPy 1.26.4 and PyTorch 2.9.1 across all files

