# ============================================================================
# TRAIN_EVAL
# ============================================================================
# This folder contains production-ready training and evaluation scripts.
#
# Files in this folder:
#   - train_torch_mlp.py: Train ScorerMLP model (supports CSV data)
#   - train_tsmixer.py: Train TSMixer model (supports CSV data)
#   - eval_tsmixer_torch_mlp.py: Evaluate both models (supports real validation data)
#
# These scripts can be used with:
#   - Real CSV datasets (via --csv option)
#   - Real validation datasets (replace fake data in eval script)
#   - Production training workflows
#
# For testing with synthetic data, use TEST_ML_TRAINING.ps1 in parent directory.
# ============================================================================

