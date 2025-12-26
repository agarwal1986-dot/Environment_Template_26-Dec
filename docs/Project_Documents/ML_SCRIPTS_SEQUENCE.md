# ML Scripts Usage Sequence

## Overview
This guide explains the correct sequence for using ML training and evaluation scripts in the Agentic mStock Trading Platform.

## Scripts Overview

### Executable Scripts (Run These):
1. **`scripts/backend/ml/TEST_ML_TRAINING.ps1`** - **TEST/DEMO script** that automates the complete workflow using synthetic/fake data (for testing only, not production)
2. **`scripts/backend/ml/TRAIN_EVAL/train_torch_mlp.py`** - Trains ScorerMLP (binary classification model)
3. **`scripts/backend/ml/TRAIN_EVAL/train_tsmixer.py`** - Trains TSMixer (time series forecasting model)
4. **`scripts/backend/ml/TRAIN_EVAL/eval_tsmixer_torch_mlp.py`** - Evaluates both trained models

### Module Files (Never Execute Directly - Auto-Imported):
- **`scripts/backend/ml/MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/torch_mlp.py`** - Defines `ScorerMLP` class and helper functions (imported by training/eval scripts)
- **`scripts/backend/ml/MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/tsmixer_mlp.py`** - Defines `TSMixer` class (imported by training/eval scripts)

**⚠️  IMPORTANT:** These files are in a folder named `MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY` to prevent accidental execution. They are Python modules that define the model architectures. They are automatically imported when you run the training/evaluation scripts. **You never execute them directly** - they must just exist in the codebase.

**Location:**
- Training/Evaluation scripts: `scripts/backend/ml/TRAIN_EVAL/` directory
- Test script: `scripts/backend/ml/TEST_ML_TRAINING.ps1` (uses synthetic data)
- Module files (DO NOT EXECUTE): `scripts/backend/ml/MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/` directory

## Recommended Sequence

### Quick Method: Use Test Script (For Testing Only)
⚠️ **NOTE: This script uses SYNTHETIC/FAKE DATA for testing purposes only. Not for production use.**

The easiest way to test the ML pipeline is to use the test script:

```powershell
# From project root
.\scripts\backend\ml\TEST_ML_TRAINING.ps1
```

This will automatically:
1. Activate the virtual environment
2. Train ScorerMLP model with synthetic data
3. Train TSMixer model with synthetic data
4. Evaluate both models with fake validation data

**Important:** This script is for testing the pipeline only. For production training, use the manual method below with real datasets.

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
**Purpose:** Creates `models/Demo/scorer.pt` for binary classification of trading signals (default path for demo/test models).

**Command:**
```powershell
python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp --epochs 5 --out models/Demo/scorer.pt
```

**Options:**
- `--epochs`: Number of training epochs (default: 5)
- `--csv`: Optional CSV file with columns `f0..f79,label` (default: uses synthetic data)
- `--in-dim`: Input dimension (default: 80)
- `--hidden`: Hidden layer size (default: 128)
- `--out`: Output path (default: `models/Demo/scorer.pt`)

**Output:** Creates `models/Demo/scorer.pt` (or custom path if specified)

**Note:** Default saves to `models/Demo/` to keep test/demo models separate from production. For production models, specify `--out models/scorer.pt` explicitly.

### Step 3: Train TSMixer Model
**Purpose:** Creates `models/Demo/tsmixer.pt` for time series price forecasting (default path for demo/test models).

**Command:**
```powershell
python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer --epochs 5 --out models/Demo/tsmixer.pt
```

**Options:**
- `--epochs`: Number of training epochs (default: 5)
- `--length`: Time series sequence length (default: 32)
- `--channels`: Number of features/channels (default: 16)
- `--hidden`: Hidden layer size (default: 128)
- `--horizon`: Forecast horizon - steps ahead to predict (default: 10)
- `--blocks`: Number of TSMixer blocks (default: 2)
- `--out`: Output path (default: `models/Demo/tsmixer.pt`)

**Output:** Creates `models/Demo/tsmixer.pt` (or custom path if specified)

**Note:** Default saves to `models/Demo/` to keep test/demo models separate from production. For production models, specify `--out models/tsmixer.pt` explicitly.

**Note:** Steps 2 and 3 are **independent** - you can run them in any order or in parallel.

### Step 4: Evaluate Both Models
**Purpose:** Evaluates both trained models and reports metrics.

**Command:**
```powershell
python -m scripts.backend.ml.TRAIN_EVAL.eval_tsmixer_torch_mlp
```

**Or:**
```powershell
python scripts\backend\ml\eval_tsmixer_torch_mlp.py
```

**Requirements:**
- `models/Demo/scorer.pt` (from Step 2, or custom path if specified)
- `models/Demo/tsmixer.pt` (from Step 3, or custom path if specified) - optional, script will skip if missing

**Output:**
- ScorerMLP metrics: Accuracy, ROC-AUC
- TSMixer metrics: MSE, MAE, RMSE (overall and per-horizon)

## Complete Example Workflow

### Using Test Script (For Testing Only)
⚠️ **Uses synthetic/fake data - for testing only, not production**

```powershell
# From project root - one command does everything (TEST ONLY)
.\scripts\backend\ml\TEST_ML_TRAINING.ps1
```

### Manual Workflow
```powershell
# 1. Activate venv
.\.venv\Scripts\Activate.ps1

# 2. Train ScorerMLP
python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp --epochs 5 --out models/Demo/scorer.pt

# 3. Train TSMixer
python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer --epochs 5 --out models/Demo/tsmixer.pt

# 4. Evaluate both models
python -m scripts.backend.ml.TRAIN_EVAL.eval_tsmixer_torch_mlp
```

## Quick Start (First Time)

### Option 1: Use Test Script (For Testing Only)
⚠️ **Uses synthetic/fake data - for testing only, not production**

```powershell
# From project root - runs everything automatically (TEST ONLY)
.\scripts\backend\ml\TEST_ML_TRAINING.ps1
```

This script will:
- Activate the virtual environment
- Train ScorerMLP model with synthetic data
- Train TSMixer model with synthetic data
- Evaluate both models with fake validation data

**Note:** For production training, use Option 2 (Manual Commands) with real datasets.

### Option 2: Manual Commands
If you're starting fresh and want to train both models with default settings:

```powershell
# Activate venv
.\.venv\Scripts\Activate.ps1

# Train both models (can run in parallel in separate terminals)
python -m scripts.backend.ml.train_torch_mlp --epochs 5
python -m scripts.backend.ml.train_tsmixer --epochs 5

# Evaluate
python -m scripts.backend.ml.TRAIN_EVAL.eval_tsmixer_torch_mlp
```

## Running in Docker

If you prefer to run training/evaluation inside Docker:

```powershell
# Train ScorerMLP
docker exec -it api python -m scripts.backend.ml.train_torch_mlp --epochs 5

# Train TSMixer
docker exec -it api python -m scripts.backend.ml.train_tsmixer --epochs 5

# Evaluate
docker exec -it api python -m scripts.backend.ml.TRAIN_EVAL.eval_tsmixer_torch_mlp
```

**Note:** Model files will be saved inside the container. To persist them, ensure the `models/` directory is mounted as a volume in `docker-compose.yml`.

## Model Dependencies

- **ScorerMLP** (`scorer.pt`): Used by the API for scoring trading signals
- **TSMixer** (`tsmixer.pt`): Used for time series price forecasting

Both models are independent and can be trained separately. The evaluation script will gracefully skip any missing models.

## Understanding Module Files vs Scripts

### Module Files (Do NOT Execute):
- **`scripts/backend/ml/MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/torch_mlp.py`**: Defines the `ScorerMLP` neural network class
  - Contains: `ScorerMLP` class, `save_scorer()`, `load_scorer()` functions
  - **When used**: Automatically imported by `train_torch_mlp.py`, `eval_tsmixer_torch_mlp.py`, and API code
  - **You never run this file directly** - it's a library module
  - **Location**: In `MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY` folder to prevent accidental execution

- **`scripts/backend/ml/MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/tsmixer_mlp.py`**: Defines the `TSMixer` neural network class
  - Contains: `TSMixer` class, `TimeMixMLP`, `FeatureMixMLP` helper classes
  - **When used**: Automatically imported by `train_tsmixer.py` and `eval_tsmixer_torch_mlp.py`
  - **You never run this file directly** - it's a library module
  - **Location**: In `MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY` folder to prevent accidental execution
  - **Note**: Renamed from `tsmixer.py` to `tsmixer_mlp.py` for consistency

### Executable Scripts (Run These):
- **`scripts/backend/ml/TEST_ML_TRAINING.ps1`**: **TEST/DEMO PowerShell script** that automates the complete training and evaluation workflow using synthetic/fake data. Located in `scripts/backend/ml/` directory. ⚠️ **For testing only, not production use.**
- **`scripts/backend/ml/TRAIN_EVAL/train_torch_mlp.py`**: Imports `ScorerMLP` from `MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/torch_mlp.py`, trains it, saves to `scorer.pt`. Supports CSV data via `--csv` option.
- **`scripts/backend/ml/TRAIN_EVAL/train_tsmixer.py`**: Imports `TSMixer` from `MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/tsmixer_mlp.py`, trains it, saves to `tsmixer.pt`. Supports CSV data via `--csv` option.
- **`scripts/backend/ml/TRAIN_EVAL/eval_tsmixer_torch_mlp.py`**: Imports both modules, loads trained models, evaluates them. Can use real validation data (replace fake data sections).

**Summary**: Module files (`torch_mlp.py`, `tsmixer_mlp.py`) are in `MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY` folder and define the model architectures. Training scripts use these modules to create and train models. You only execute the training/evaluation scripts, not the module files themselves. The test script (`TEST_ML_TRAINING.ps1`) automates the entire process using synthetic data for testing purposes only.

**Important:** The test script uses synthetic/fake data. For production training, run the training scripts manually with real datasets.

**Important:**
- Training/Evaluation scripts are in `scripts/backend/ml/TRAIN_EVAL/` directory
- Test script is in `scripts/backend/ml/TEST_ML_TRAINING.ps1` (uses synthetic data only)
- Module files (DO NOT EXECUTE) are in `scripts/backend/ml/MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY/` directory
- Module path: `scripts.backend.ml.TRAIN_EVAL` for training/eval scripts
- Module path: `scripts.backend.ml.MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY` for model definitions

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
If you get `ModuleNotFoundError: No module named 'scripts'` or `No module named 'scripts.backend'`:
- Make sure you're in project root (`C:\Agentic_MSTOCK_QT6`)
- Activate virtual environment first
- Use the correct module path: `python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp`
- Or use: `poetry run python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp`

## Notes

### Test Script vs Production Training

- **`TEST_ML_TRAINING.ps1`**: Uses **synthetic/fake data** for testing only. Use this to verify the ML pipeline works.
- **Manual Training**: For production, run training scripts manually with real datasets:
  - Use `--csv` option to provide real training data
  - Replace validation data in evaluation script with real validation sets
  - Model files (`.pt`) are PyTorch state dictionaries and can be safely deleted/recreated

### Data Sources

- **Test Script**: Uses synthetic data (generated randomly) and fake validation data
- **Production**: Requires real trading datasets with proper train/validation/test splits
- **Current Default**: Training scripts use synthetic data if no CSV file is provided

