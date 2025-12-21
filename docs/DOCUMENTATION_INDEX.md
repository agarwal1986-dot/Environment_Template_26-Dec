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

### 2. `docs/Day_By_Day_Development_Plan.md`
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

### 3. `docs/Detailed_Solution_Doc_V01.md`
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

### 4. `docs/MASTER_SETUP_GUIDE.txt`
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

**Who uses it:** New developers, system administrators

---

### 5. `docs/CUDA_SETUP.md`
**Purpose:** CUDA/GPU configuration guide
**When to use:**
- Setting up GPU acceleration
- Troubleshooting CUDA issues
- Switching between CPU and CUDA modes
- Verifying GPU access

**Contains:**
- Prerequisites (hardware/software)
- nvidia-docker2 installation
- Configuration options
- Verification steps
- Troubleshooting guide
- Performance comparison

**Who uses it:** Developers using GPU for ML inference

**Note:** CUDA is now DEFAULT for desktop builds. See this guide to verify setup.

---

### 6. `docs/VERSION_ALIGNMENT.md`
**Purpose:** Dependency version consistency documentation
**When to use:**
- Updating dependencies
- Troubleshooting version conflicts
- Understanding version alignment strategy
- Verifying consistency across files

**Contains:**
- Critical dependency versions (NumPy, PyTorch)
- Version control strategy
- Verification checklist
- Common issues and fixes

**Who uses it:** Developers updating dependencies, troubleshooting version issues

---

### 7. `docs/WSL2_GPU_SETUP.md`
**Purpose:** Complete guide for setting up WSL2 GPU passthrough on Windows
**When to use:**
- Configuring GPU access in WSL2
- Troubleshooting GPU passthrough issues
- Enabling NVIDIA GPU in Docker containers
- Verifying GPU availability

**Contains:**
- Step-by-step WSL2 GPU setup
- NVIDIA driver installation
- Docker Desktop configuration
- Verification steps
- Troubleshooting guide

**Who uses it:** Developers setting up GPU on Windows with WSL2

---

### 8. `docs/CPU_VS_GPU_TRADEOFFS.md`
**Purpose:** Comprehensive CPU vs GPU performance analysis and decision guide
**When to use:**
- Deciding between CPU and GPU for deployment
- Understanding performance trade-offs
- Evaluating real-time signal generation performance
- Planning hardware requirements
- Analyzing latency and throughput

**Contains:**
- Real-time signal generation performance breakdown
- Orders per second capability analysis
- Hot/Cold architecture impact
- Training performance comparison
- Cost-benefit analysis
- Decision matrix and recommendations
- Performance benchmarks

**Who uses it:** Architects, DevOps, developers making hardware decisions

---

### 9. `docs/ML_SCRIPTS_SEQUENCE.md`
**Purpose:** Guide for training and evaluating ML models
**When to use:**
- Training ScorerMLP or TSMixer models
- Evaluating trained models
- Understanding ML script workflow
- First-time ML model setup

**Contains:**
- Step-by-step training instructions
- Evaluation workflow
- Helper script usage (`backend/ml/RUN_ML_TRAINING.ps1`)
- Module files vs executable scripts explanation
- Troubleshooting guide

**Who uses it:** ML engineers, developers working with models

**Key Files:**
- `backend/ml/RUN_ML_TRAINING.ps1` - Helper script (automates full workflow)
- `backend/ml/train_torch_mlp.py` - Train ScorerMLP
- `backend/ml/train_tsmixer.py` - Train TSMixer
- `backend/ml/eval_tsmixer_torch_mlp.py` - Evaluate both models

---

## 🛠️ Utility & Reference Guides

### 10. `docs/git_guide.txt`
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

### 11. `docs/Maintanance Activies.txt`
**Purpose:** Regular maintenance checklist
**When to use:**
- Weekly/monthly maintenance reviews
- Security updates
- Infrastructure maintenance
- Keeping system up-to-date

**Contains:**
- Password rotation
- Encryption key updates
- Docker updates
- Vector DB maintenance
- Driver script updates

**Who uses it:** System administrators, DevOps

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

### `docs/Archieve/` (Note: typo in folder name)
**Purpose:** Historical/archived documents
**When to use:**
- Reference for old architecture decisions
- Historical context
- Legacy documentation

**Contains:**
- Old architecture documents (.docx, .pdf)
- Previous design iterations
- Historical planning documents

**Who uses it:** Reference only, not for active development

---

## 🎯 Quick Reference: Which Doc to Use?

| I want to... | Use this file |
|--------------|---------------|
| Set up the project for the first time | `README.md` → Quick Start section |
| Understand the architecture | `docs/Detailed_Solution_Doc_V01.md` |
| Plan development tasks | `docs/Day_By_Day_Development_Plan.md` |
| Install on Windows | `docs/MASTER_SETUP_GUIDE.txt` |
| Set up GPU/CUDA | `docs/CUDA_SETUP.md` |
| Set up WSL2 GPU | `docs/WSL2_GPU_SETUP.md` |
| Decide CPU vs GPU | `docs/CPU_VS_GPU_TRADEOFFS.md` |
| Update dependencies | `docs/VERSION_ALIGNMENT.md` |
| Train/evaluate ML models | `docs/ML_SCRIPTS_SEQUENCE.md` |
| Learn Git commands | `docs/git_guide.txt` |
| Do maintenance tasks | `docs/Maintanance Activies.txt` |
| Run setup script | `README.md` → Driver Scripts section |

---

## 📋 Documentation Maintenance

### When to Update Documentation

1. **README.md**: Update when adding features, changing setup, or architecture changes
2. **Day_By_Day_Development_Plan.md**: Update weekly as tasks are completed
3. **Detailed_Solution_Doc_V01.md**: Update when architecture changes
4. **CUDA_SETUP.md**: Update when CUDA configuration changes
5. **VERSION_ALIGNMENT.md**: Update when dependency versions change

### Documentation Standards

- Keep documentation up-to-date with code changes
- Add examples and troubleshooting sections
- Include "When to use" sections
- Link related documents
- Keep README.md as the main entry point

---

## 🔄 Consolidation Opportunities

**Potential Consolidations:**
- `CUDA_SETUP.md` and `CUDA_DEFAULT_SETUP.md` → Merged into single `CUDA_SETUP.md`
- Consider moving archive files to a separate `archive/` folder

---

## Last Updated
2025-01-27 - Added CPU vs GPU trade-offs guide and WSL2 GPU setup guide

