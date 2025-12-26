# Documentation Index
## Agentic mStock Trading Platform - Guide to All Documentation

This document explains what each documentation file is for and when to use it.

---

## 📚 Main Documentation Files

### 1. `README.md` (Project Root)
**Purpose:** Main project documentation - START HERE
**When to use:**
- First-time setup
- Understanding project overview
- Quick start guide
- Architecture overview
- Daily reference

**Contains:**
- Project overview and features
- Quick start (one-click setup)
- Installation instructions
- Architecture diagrams
- Usage examples
- File structure

---

### 2. `docs/Planning_Documents/Day_By_Day_Development_Plan.md`
**Purpose:** Detailed development roadmap with daily tasks
**When to use:**
- Planning development sprints
- Tracking progress
- Understanding project timeline
- Daily task management

**Contains:**
- Weekly breakdown of development phases
- Daily tasks with acceptance criteria
- Status tracking (✅ ⏳ ⬜ 🔄)
- Dependencies and sequencing
- Integration checkpoints

**Who uses it:** Project managers, developers, stakeholders

---

### 3. `docs/Planning_Documents/Detailed_Solution_Doc_V01.md`
**Purpose:** Comprehensive technical architecture and design document
**When to use:**
- Understanding system architecture
- Making technical decisions
- Onboarding new developers
- Reference for implementation details

**Contains:**
- Executive summary
- Complete system architecture
- Component design details
- Data flow and processing
- Technology stack
- Security and compliance
- Deployment architecture

**Who uses it:** Architects, developers, technical leads, DevOps

---

## 🔧 Setup & Configuration Guides

### 4. `docs/Setup/MASTER_SETUP_GUIDE.md`
**Purpose:** Complete Windows installation guide
**When to use:**
- First-time Windows setup
- Installing all prerequisites
- Step-by-step installation walkthrough

**Contains:**
- Git + GitHub Desktop setup
- Python 3.11 + pipx + Poetry
- VS Code configuration
- Docker Desktop setup
- Qt6 installation
- Project initialization

**Note:** Converted from `.txt` to `.md` format for consistency with other documentation.

**Who uses it:** New developers, system administrators

---

### 5. `docs/Setup/REQUIREMENTS_SYNC_GUIDE.md` (includes Version Alignment & Dependency Flow)
**Purpose:** Complete guide for requirements synchronization, dependency flow, and version alignment
**When to use:**
- Adding or updating dependencies
- Understanding how dependencies flow from source to installation
- Troubleshooting version conflicts
- Verifying consistency across files
- Understanding Poetry vs requirements.txt

**Contains:**
- Dependency flow diagrams
- File roles (pyproject.toml, requirements.txt, build_requirements/)
- Version alignment (NumPy, PyTorch)
- Synchronization flow
- Adding new dependencies
- Validation checklist
- Common issues and fixes

**Who uses it:** Developers managing dependencies, troubleshooting version issues

---

### 6. `docs/Setup/CUDA_SETUP.md` (includes WSL2 GPU Setup & CPU vs GPU Trade-offs)
**Purpose:** Complete guide for CUDA/GPU setup, WSL2 GPU passthrough, and CPU vs GPU performance analysis
**When to use:**
- Setting up CUDA/GPU support
- Configuring GPU access in WSL2 (Windows)
- Troubleshooting GPU passthrough issues
- Enabling NVIDIA GPU in Docker containers
- Verifying GPU availability
- Deciding between CPU and GPU for deployment
- Understanding performance trade-offs
- Evaluating real-time signal generation performance
- Planning hardware requirements
- Analyzing latency and throughput

**Contains:**
- **Table of Contents** - Complete index for easy navigation
- CUDA installation steps
- WSL2 GPU setup (Windows-specific)
- NVIDIA driver installation
- Docker Desktop configuration
- Verification steps
- **CPU vs GPU Performance Analysis** (comprehensive):
  - Executive summary and decision matrix
  - Real-time signal generation performance
  - Throughput analysis and latency percentiles
  - Hot/Cold architecture impact
  - Training performance comparison
  - Cost-benefit analysis
  - Recommendations by use case
  - Performance benchmarks
  - Migration path
- Troubleshooting guide

**Who uses it:** Developers setting up GPU, architects, DevOps, developers making hardware decisions

---

### 7. `docs/Project_Documents/ML_SCRIPTS_SEQUENCE.md`
**Purpose:** Guide for training and evaluating ML models
**When to use:**
- Training ScorerMLP or TSMixer models
- Evaluating trained models
- Understanding ML script workflow
- First-time ML model setup

**Contains:**
- Step-by-step training instructions
- Evaluation workflow
- Test script usage (`scripts/backend/ml/TEST_ML_TRAINING.ps1` - uses synthetic data for testing only)
- Module files vs executable scripts explanation
- Troubleshooting guide

**Who uses it:** ML engineers, developers working with models

**Key Files:**
- `scripts/backend/ml/TEST_ML_TRAINING.ps1` - Test script (automates full workflow with synthetic data - for testing only)
- `scripts/backend/ml/TRAIN_EVAL/train_torch_mlp.py` - Train ScorerMLP (supports CSV data)
- `scripts/backend/ml/TRAIN_EVAL/train_tsmixer.py` - Train TSMixer (supports CSV data)
- `scripts/backend/ml/TRAIN_EVAL/eval_tsmixer_torch_mlp.py` - Evaluate both models (supports real validation data)
- `scripts/backend/ml/MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/torch_mlp.py` - ScorerMLP model definition (module, do not execute)
- `scripts/backend/ml/MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/tsmixer_mlp.py` - TSMixer model definition (module, do not execute)

---

### 8. `docs/Project_Documents/TECHNICAL_INDICATORS_HYBRID_GUIDE.md`
**Purpose:** Complete guide for hybrid technical indicators (TA-Lib + pandas-ta)
**When to use:**
- Understanding technical indicators architecture
- Implementing real-time indicator calculations
- ML feature engineering with indicators
- EOD batch processing
- Choosing between TA-Lib and pandas-ta

**Contains:**
- Hybrid strategy explanation
- Library comparison and performance benchmarks
- Implementation architecture
- Code examples for real-time, ML, and batch modes
- Best practices and migration guide
- Changelog section

**Who uses it:** Developers implementing technical analysis, ML engineers, system architects

**Related Files:**
- `backend/features/technical_indicators.py` - Implementation module
- `docs/maintainance/EOD_BATCH_PROCESSING.md` - EOD processing details

---

### 9. `docs/maintainance/EOD_BATCH_PROCESSING.md`
**Purpose:** End-of-day batch processing architecture for daily candles
**When to use:**
- Understanding EOD processing workflow
- Implementing daily candle processing
- Storing indicators in vector DB and hot DB
- Batch processing optimization

**Contains:**
- EOD processing flow diagrams
- Why TA-Lib for batch processing
- Data storage structure
- Performance metrics
- Code examples

**Who uses it:** Developers implementing EOD workflows, system architects

**Related Files:**
- `docs/Project_Documents/TECHNICAL_INDICATORS_HYBRID_GUIDE.md` - Technical indicators guide

---

### 10. `docs/Setup/LOCAL_INSTALLATION_GUIDE.md`
**Purpose:** Guide for installing TA-Lib, FAISS, and WebSocket client locally for low-latency trading
**When to use:**
- Setting up local components for <1ms latency
- Installing TA-Lib with Visual Studio C++ Build Tools
- Moving FAISS from Docker to local
- Configuring WebSocket client for direct connection
**Contains:**
- Step-by-step TA-Lib installation (C library + Python bindings)
- FAISS local installation and verification
- WebSocket client setup for Qt6 integration
- Performance comparison (Docker vs Local)
- Code examples for local usage
- Troubleshooting guide
**Who uses it:** Developers setting up low-latency trading environment
**Related Files:**
- `scripts/setup/install_talib_local.ps1` - TA-Lib installation helper
- `scripts/validation_scripts/verify_local_components.ps1` - Component verification script
- `docs/Project_Documents/TECHNICAL_INDICATORS_HYBRID_GUIDE.md` - TA-Lib usage guide

---
- `pyproject.toml` is source of truth (used by Poetry)
- `requirements/requirements.txt` is documentation only
- `build_requirements/` is generated from Poetry for Docker

---

**Purpose:** Comprehensive guide for keeping all requirement files synchronized
**When to use:**
- Adding new dependencies or groups
- Ensuring exported files are up-to-date
- Troubleshooting sync issues
- Understanding the complete sync workflow

**Contains:**
- Synchronization flow diagrams
- Step-by-step guide for adding dependencies
- Robust error handling explanation
- Validation checklist
- Common issues and fixes
- Best practices

**Who uses it:** Developers adding dependencies, maintaining the project, troubleshooting sync issues

**Key Features:**
- ✅ Automatic fallback handling
- ✅ Dynamic group detection
- ✅ Comprehensive validation
- ✅ Future-proof architecture

**Related Files:**
- `scripts/setup/export_requirements_for_docker.ps1` - Export script
- `scripts/validation_scripts/validate_requirements_sync.ps1` - Validation script
- `docs/Setup/REQUIREMENTS_SYNC_GUIDE.md` - Dependency flow, version alignment, and sync details

---

### 11. `docs/Project_Documents/QT6_GUI_ARCHITECTURE.md`
**Purpose:** Qt6 desktop GUI architecture and deployment clarification
**When to use:**
- Understanding where Qt6 GUI runs
- Clarifying Qt6 vs Docker containers
- Understanding connection flow
- Planning Qt6 GUI development

**Contains:**
- Architecture diagrams
- Qt6 GUI deployment (native Windows app)
- Connection flow to backend
- Component comparison
- Common questions answered

**Who uses it:** Qt6 developers, system architects, developers understanding the full stack

**Key Clarification:**
- Qt6 GUI runs as **native desktop application** (NOT in Docker)
- pgAdmin is **web-based database tool** (separate from Qt6)
- Qt6 connects to API container via HTTP/WebSocket

---

## 🛠️ Utility & Reference Guides

### 12. `docs/git_guide.md`
**Purpose:** Comprehensive Git command reference
**When to use:**
- Learning Git commands
- Quick command reference
- Understanding Git workflows
- Troubleshooting Git issues

**Contains:**
- Git basics and configuration
- Staging and committing
- Branching and merging
- Remote operations
- Advanced topics

**Who uses it:** All developers (especially Git beginners)

---

### 13. `docs/maintainance/MAINTENANCE_ACTIVITIES.md`
**Purpose:** Regular maintenance checklist
**When to use:**
- Weekly/monthly maintenance reviews
- Security updates
- Infrastructure maintenance
- Keeping system up-to-date

**Contains:**
- Security updates (password rotation, encryption keys)
- Infrastructure updates (Docker, database schema)
- Data management (Vector DB, EOD processing)
- Development workflow maintenance
- Maintenance schedule (daily, weekly, monthly)

**Who uses it:** System administrators, DevOps

**Note:** A summary is also available in `README.md` → Maintenance section

---

### 14. Emoji Usage Guide (in README.md)
**Purpose:** Emoji usage guidelines for scripts
**When to use:**
- Understanding emoji conventions in scripts
- Troubleshooting emoji display issues
- Adding emojis to new scripts

**Contains:**
- Emoji usage guide (PowerShell and Python)
- UTF-8 encoding setup
- Common emojis used
- Examples and troubleshooting
- Best practices

**Location:** `README.md` → Emoji Usage Guide section

**Who uses it:** Developers working on scripts

---

## 📝 Script Documentation

### 12. `docs/driver.ps1`, `docs/driver.sh`, `docs/driver.bat`
**Purpose:** One-click setup scripts (see README.md for details)
**When to use:**
- Initial project setup
- Rebuilding environment
- Validating configuration
- Daily setup verification

**Documentation:** See README.md "Driver Scripts Overview" section

---

## 🗂️ Archive Files

**Note:** Archive folder has been removed. All historical documents were fully covered in active markdown documentation and have been deleted to reduce maintenance burden. Historical context is preserved in active documentation files.

---

## 🎯 Quick Reference: Which Doc to Use?

| I want to... | Use this file |
|--------------|---------------|
| Set up the project for the first time | `README.md` → Quick Start section |
| Understand the architecture | `docs/Planning_Documents/Detailed_Solution_Doc_V01.md` |
| Plan development tasks | `docs/Planning_Documents/Day_By_Day_Development_Plan.md` |
| Add new dependencies | `docs/REQUIREMENTS_SYNC_GUIDE.md` |
| Validate requirements sync | `scripts/validation_scripts/validate_requirements_sync.ps1` |
| Install on Windows | `docs/Setup/MASTER_SETUP_GUIDE.md` |
| Set up GPU/CUDA | `docs/Setup/CUDA_SETUP.md` |
| Set up GPU/CUDA (including WSL2) | `docs/Setup/CUDA_SETUP.md` |
| Decide CPU vs GPU | `docs/Setup/CUDA_SETUP.md` |
| Add/update dependencies | `docs/Setup/REQUIREMENTS_SYNC_GUIDE.md` |
| Train/evaluate ML models | `docs/Project_Documents/ML_SCRIPTS_SEQUENCE.md` |
| Use technical indicators | `docs/Project_Documents/TECHNICAL_INDICATORS_HYBRID_GUIDE.md` |
| Implement EOD processing | `docs/maintainance/EOD_BATCH_PROCESSING.md` |
| Understand dependency flow | `docs/Setup/REQUIREMENTS_SYNC_GUIDE.md` |
| Understand Qt6 GUI architecture | `docs/Project_Documents/QT6_GUI_ARCHITECTURE.md` |
| Learn Git commands | `docs/GIT_GUIDE.md` |
| Do maintenance tasks | `docs/maintainance/MAINTENANCE_ACTIVITIES.md` (or `README.md` → Maintenance section) |
| Understand emoji usage | `README.md` → Emoji Usage Guide section |
| Run setup script | `README.md` → Driver Scripts section |

---

## 📋 Documentation Maintenance

### When to Update Documentation

1. **README.md**: Update when adding features, changing setup, or architecture changes
2. **Planning_Documents/Day_By_Day_Development_Plan.md**: Update weekly as tasks are completed
3. **Planning_Documents/Detailed_Solution_Doc_V01.md**: Update when architecture changes
4. **Setup/CUDA_SETUP.md**: Update when CUDA configuration changes
5. **Setup/REQUIREMENTS_SYNC_GUIDE.md**: Update when dependency versions or flow changes

### Documentation Standards

- Keep documentation up-to-date with code changes
- Add examples and troubleshooting sections
- Include "When to use" sections
- Link related documents
- Keep README.md as the main entry point

---

## 🔄 Consolidation Opportunities

**Potential Consolidations:**
- `CUDA_SETUP.md` and `CUDA_DEFAULT_SETUP.md` → Merged into single `CUDA_SETUP.md` (already done)

---

## 📝 Documentation Standards

### Changelog Sections

**Going Forward:** Each documentation file should include a **Changelog** section at the end to track:
- Version history
- What changed in each version
- Migration steps
- Files modified/added
- Verification checklists

**Example Structure:**
```markdown
## 📝 Changelog

### Version X.X - YYYY-MM-DD
**Branch:** branch-name

#### ✅ What Changed
- Feature additions
- Updates to existing features
- Documentation improvements

#### ❌ What Did NOT Change
- Clarifications about what wasn't modified

#### 🔄 Migration Steps
- Step-by-step upgrade instructions

#### 📝 Files Changed Summary
- List of modified and new files
```

**Benefits:**
- Easy to track changes per document
- Clear migration paths
- Historical context preserved
- Better version control

---

## Last Updated
2025-01-27 - Added technical indicators guides, EOD processing guide, and documentation standards

