# ML Scripts Usage Sequence

## Overview
This guide explains the correct sequence for using ML training and evaluation scripts in the Agentic mStock Trading Platform.

## Scripts Overview

### Executable Scripts (Run These):
1. **`RUN_ML_TRAINING.ps1`** - **Helper script** that automates the complete workflow (recommended for first-time setup)
2. **`train_torch_mlp.py`** - Trains ScorerMLP (binary classification model)
3. **`train_tsmixer.py`** - Trains TSMixer (time series forecasting model)
4. **`eval_tsmixer_torch_mlp.py`** - Evaluates both trained models

### Module Files (Never Execute Directly - Auto-Imported):
- **`torch_mlp.py`** - Defines `ScorerMLP` class and helper functions (imported by training/eval scripts)
- **`tsmixer.py`** - Defines `TSMixer` class (imported by training/eval scripts)

**Note:** `torch_mlp.py` and `tsmixer.py` are Python modules that define the model architectures. They are automatically imported when you run the training/evaluation scripts. You never execute them directly - they must just exist in the codebase.

## Recommended Sequence

### Quick Method: Use Helper Script
The easiest way to train and evaluate all models is to use the helper script:

```powershell
# From project root
.\backend\ml\RUN_ML_TRAINING.ps1
```

This will automatically:
1. Activate the virtual environment
2. Train ScorerMLP model
3. Train TSMixer model
4. Evaluate both models

### Manual Method: Step-by-Step

### Step 1: Activate Virtual Environment
```powershell
# From project root
.\.venv\Scripts\Activate.ps1
```

Or using Poetry:
```powershell
poetry shell
```

### Step 2: Train ScorerMLP Model
**Purpose:** Creates `models/scorer.pt` for binary classification of trading signals.

**Command:**
```powershell
python -m backend.ml.train_torch_mlp --epochs 5 --out models/scorer.pt
```

**Options:**
- `--epochs`: Number of training epochs (default: 5)
- `--csv`: Optional CSV file with columns `f0..f79,label` (default: uses synthetic data)
- `--in-dim`: Input dimension (default: 80)
- `--hidden`: Hidden layer size (default: 128)
- `--out`: Output path (default: `models/scorer.pt`)

**Output:** Creates `models/scorer.pt`

### Step 3: Train TSMixer Model
**Purpose:** Creates `models/tsmixer.pt` for time series price forecasting.

**Command:**
```powershell
python -m backend.ml.train_tsmixer --epochs 5 --out models/tsmixer.pt
```

**Options:**
- `--epochs`: Number of training epochs (default: 5)
- `--length`: Time series sequence length (default: 32)
- `--channels`: Number of features/channels (default: 16)
- `--hidden`: Hidden layer size (default: 128)
- `--horizon`: Forecast horizon - steps ahead to predict (default: 10)
- `--blocks`: Number of TSMixer blocks (default: 2)
- `--out`: Output path (default: `models/tsmixer.pt`)

**Output:** Creates `models/tsmixer.pt`

**Note:** Steps 2 and 3 are **independent** - you can run them in any order or in parallel.

### Step 4: Evaluate Both Models
**Purpose:** Evaluates both trained models and reports metrics.

**Command:**
```powershell
python -m backend.ml.eval_tsmixer_torch_mlp
```

**Or:**
```powershell
python backend\ml\eval_tsmixer_torch_mlp.py
```

**Requirements:**
- `models/scorer.pt` (from Step 2)
- `models/tsmixer.pt` (from Step 3) - optional, script will skip if missing

**Output:**
- ScorerMLP metrics: Accuracy, ROC-AUC
- TSMixer metrics: MSE, MAE, RMSE (overall and per-horizon)

## Complete Example Workflow

### Using Helper Script (Recommended)
```powershell
# From project root - one command does everything
.\backend\ml\RUN_ML_TRAINING.ps1
```

### Manual Workflow
```powershell
# 1. Activate venv
.\.venv\Scripts\Activate.ps1

# 2. Train ScorerMLP
python -m backend.ml.train_torch_mlp --epochs 5 --out models/scorer.pt

# 3. Train TSMixer
python -m backend.ml.train_tsmixer --epochs 5 --out models/tsmixer.pt

# 4. Evaluate both models
python -m backend.ml.eval_tsmixer_torch_mlp
```

## Quick Start (First Time)

### Option 1: Use Helper Script (Easiest)
```powershell
# From project root - runs everything automatically
.\backend\ml\RUN_ML_TRAINING.ps1
```

This script will:
- Activate the virtual environment
- Train ScorerMLP model
- Train TSMixer model
- Evaluate both models

### Option 2: Manual Commands
If you're starting fresh and want to train both models with default settings:

```powershell
# Activate venv
.\.venv\Scripts\Activate.ps1

# Train both models (can run in parallel in separate terminals)
python -m backend.ml.train_torch_mlp --epochs 5
python -m backend.ml.train_tsmixer --epochs 5

# Evaluate
python -m backend.ml.eval_tsmixer_torch_mlp
```

## Running in Docker

If you prefer to run training/evaluation inside Docker:

```powershell
# Train ScorerMLP
docker exec -it api python -m backend.ml.train_torch_mlp --epochs 5

# Train TSMixer
docker exec -it api python -m backend.ml.train_tsmixer --epochs 5

# Evaluate
docker exec -it api python -m backend.ml.eval_tsmixer_torch_mlp
```

**Note:** Model files will be saved inside the container. To persist them, ensure the `models/` directory is mounted as a volume in `docker-compose.yml`.

## Model Dependencies

- **ScorerMLP** (`scorer.pt`): Used by the API for scoring trading signals
- **TSMixer** (`tsmixer.pt`): Used for time series price forecasting

Both models are independent and can be trained separately. The evaluation script will gracefully skip any missing models.

## Understanding Module Files vs Scripts

### Module Files (Do NOT Execute):
- **`torch_mlp.py`**: Defines the `ScorerMLP` neural network class
  - Contains: `ScorerMLP` class, `save_scorer()`, `load_scorer()` functions
  - **When used**: Automatically imported by `train_torch_mlp.py`, `eval_tsmixer_torch_mlp.py`, and `backend/api/app.py`
  - **You never run this file directly** - it's a library module

- **`tsmixer.py`**: Defines the `TSMixer` neural network class
  - Contains: `TSMixer` class, `TimeMixMLP`, `FeatureMixMLP` helper classes
  - **When used**: Automatically imported by `train_tsmixer.py` and `eval_tsmixer_torch_mlp.py`
  - **You never run this file directly** - it's a library module

### Executable Scripts (Run These):
- **`RUN_ML_TRAINING.ps1`**: Helper PowerShell script that automates the complete training and evaluation workflow. Located in `backend/ml/` directory.
- **`train_torch_mlp.py`**: Imports `ScorerMLP` from `torch_mlp.py`, trains it, saves to `scorer.pt`
- **`train_tsmixer.py`**: Imports `TSMixer` from `tsmixer.py`, trains it, saves to `tsmixer.pt`
- **`eval_tsmixer_torch_mlp.py`**: Imports both modules, loads trained models, evaluates them

**Summary**: Module files (`torch_mlp.py`, `tsmixer.py`) define the model architectures. Training scripts use these modules to create and train models. You only execute the training/evaluation scripts, not the module files themselves. The helper script (`RUN_ML_TRAINING.ps1`) automates the entire process.

## Troubleshooting

### Missing Model Files
If evaluation script reports missing models:
- Check that training completed successfully
- Verify model files exist in `models/` directory
- Re-run training scripts if needed

### Import Errors
If you get `ImportError: cannot import name randbits`:
1. **First, check for `secrets/__init__.py`** - Remove it if it exists (it shadows Python's built-in `secrets` module)
2. Then reinstall NumPy:
```powershell
pip uninstall numpy -y
pip install numpy==2.0.0
```

### Module Not Found
If you get `ModuleNotFoundError: No module named 'backend'`:
- Make sure you're in project root (`C:\Agentic_MSTOCK_QT6`)
- Activate virtual environment first
- Or use: `poetry run python -m backend.ml.train_torch_mlp`

## Notes

- Both training scripts currently use **synthetic data** for demonstration
- Replace with real datasets for production training
- Evaluation script uses **fake validation data** - replace with real validation sets
- Model files (`.pt`) are PyTorch state dictionaries and can be safely deleted/recreated

