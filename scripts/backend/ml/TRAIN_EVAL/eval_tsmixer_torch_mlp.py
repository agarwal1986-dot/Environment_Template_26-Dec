# ============================================================================
# eval_tsmixer_torch_mlp.py
# Agentic mStock Trading Platform - Combined ML Model Evaluation Script
# ============================================================================
# PURPOSE:
#   This script evaluates both trained PyTorch models:
#   1. ScorerMLP - Binary classification model for scoring trading signals
#   2. TSMixer - Time series forecasting model for price prediction
#
# WHAT IT DOES:
#   1. Loads ScorerMLP from models/scorer.pt and evaluates on classification task
#   2. Loads TSMixer from models/tsmixer.pt and evaluates on forecasting task
#   3. Computes appropriate metrics for each model type
#   4. Prints comprehensive evaluation results for both models
#
# USAGE:
#   IMPORTANT: Run from project root with virtual environment activated:
#
#   PowerShell:
#     .\.venv\Scripts\Activate.ps1
#     python scripts\backend\ml\eval_tsmixer_torch_mlp.py
#
#   Or using Poetry:
#     poetry run python scripts/backend/ml/eval_tsmixer_torch_mlp.py
#
#   Or as a module:
#     poetry run python -m scripts.backend.ml.eval_tsmixer_torch_mlp
#
#   Or in Docker:
#     docker exec -it api python scripts/backend/ml/eval_tsmixer_torch_mlp.py
#
# REQUIREMENTS:
#   - Virtual environment activated (or use Poetry)
#   - PyTorch installed (torch)
#   - NumPy installed (numpy==2.0.0)
#   - scikit-learn installed (for metrics)
#   - Model files:
#     * models/scorer.pt (MLP model)
#     * models/tsmixer.pt (TSMixer model - optional)
#
# TROUBLESHOOTING:
#   If you get "ImportError: cannot import name randbits" from NumPy:
#     1. Reinstall NumPy: pip uninstall numpy -y && pip install numpy==2.0.0
#     2. Or reinstall all ML dependencies: poetry install --with ml
#     3. Or recreate venv: Remove .venv and run driver.bat again
#
#   If you get "ModuleNotFoundError: No module named 'scripts'":
#     - Make sure you're running from project root (C:\Agentic_MSTOCK_QT6)
#     - Activate virtual environment first
#     - Or use: poetry run python -m scripts.backend.ml.TRAIN_EVAL.eval_tsmixer_torch_mlp
#
#   If TSMixer model file not found:
#     - Script will skip TSMixer evaluation and only evaluate MLP
#     - Train TSMixer first: python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer
#
# EVALUATION METRICS EXPLANATION:
#
# ScorerMLP (Binary Classification) Metrics:
#   - Accuracy: Percentage of correct predictions (0.0 to 1.0)
#     * >0.60 (60%+) = Acceptable
#     * >0.70 (70%+) = Good
#     * >0.80 (80%+) = Excellent
#     * 0.50 = Random guessing baseline
#
#   - ROC-AUC: Area Under ROC Curve - measures class separation (0.0 to 1.0)
#     * 0.50 = Random guessing (no separation)
#     * >0.70 = Good separation
#     * >0.80 = Excellent separation
#     * 1.00 = Perfect separation
#
# TSMixer (Time Series Forecasting) Metrics:
#   - MSE (Mean Squared Error): Average of squared differences
#     * Formula: mean((predicted - actual)²)
#     * Lower is better (0 = perfect)
#     * Penalizes large errors more than small ones
#
#   - MAE (Mean Absolute Error): Average of absolute differences
#     * Formula: mean(|predicted - actual|)
#     * Lower is better (0 = perfect)
#     * Easier to interpret than MSE (same units as target)
#
#   - RMSE (Root Mean Squared Error): Square root of MSE
#     * Formula: √MSE
#     * Lower is better (0 = perfect)
#     * Same units as target variable
#     * More sensitive to outliers than MAE
#
# IMPORTANT NOTE:
#   This script uses fake/random validation data for demonstration.
#   Metrics will be poor (worse than random) because:
#   - Model wasn't trained on this random data
#   - Random data has no patterns to learn
#   - This is expected behavior for demonstration purposes
#
#   For real evaluation:
#   - Replace validation data with real trading datasets
#   - Train models on real historical data first
#   - Then metrics will reflect actual model performance
# ============================================================================

import os

import numpy as np
import torch
from sklearn.metrics import accuracy_score, mean_absolute_error, mean_squared_error, roc_auc_score

from scripts.backend.ml.MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY.torch_mlp import load_scorer
from scripts.backend.ml.MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY.tsmixer_mlp import TSMixer


def load_tsmixer(
    path: str,
    length: int = 32,
    channels: int = 16,
    hidden: int = 128,
    horizon: int = 10,
    blocks: int = 2,
    map_location: str | None = "cpu",
) -> TSMixer:
    """
    Load a trained TSMixer model from file.

    Args:
        path: Path to saved model state dict
        length: Time series length (sequence length)
        channels: Number of features/channels
        hidden: Hidden layer size
        horizon: Forecast horizon (output length)
        blocks: Number of TSMixer blocks
        map_location: Device to load model on ("cpu" or "cuda")

    Returns:
        Loaded TSMixer model in eval mode
    """
    model = TSMixer(length=length, channels=channels, hidden=hidden, horizon=horizon, blocks=blocks)
    state = torch.load(path, map_location=map_location)
    model.load_state_dict(state)
    model.eval()
    return model


def evaluate_mlp(model_path: str, x_val: torch.Tensor, y_val: torch.Tensor) -> dict:
    """
    Evaluate ScorerMLP model for binary classification.

    Args:
        model_path: Path to saved MLP model
        x_val: Validation features (N, 80)
        y_val: Validation labels (N,) - binary

    Returns:
        Dictionary with evaluation metrics
    """
    print("\n" + "=" * 60)
    print("🔬 Evaluating ScorerMLP (Binary Classification)")
    print("=" * 60)

    # Load trained model
    model = load_scorer(model_path)
    model.eval()

    # Forward pass
    with torch.no_grad():
        logits = model(x_val).squeeze()
        probs = torch.sigmoid(logits)

    # Convert to numpy for metrics
    y_true = y_val.numpy()
    y_pred = (probs.numpy() > 0.5).astype(int)
    probs_np = probs.numpy()

    # Metrics
    acc = accuracy_score(y_true, y_pred)
    auc = roc_auc_score(y_true, probs_np)

    print(f"📦 Model: {model_path}")
    print(f"📊 Samples: {len(x_val)}")
    print(f"🔢 Features: {x_val.shape[1]}")
    print("\n📈 Metrics:")
    print(f"  ✅ Accuracy: {acc:.4f}")
    print(f"  📉 ROC-AUC : {auc:.4f}")
    print(f"  📊 Positive Rate: {y_pred.mean():.4f}")

    return {"model": "ScorerMLP", "accuracy": acc, "roc_auc": auc, "positive_rate": y_pred.mean()}


def evaluate_tsmixer(
    model_path: str,
    x_val: torch.Tensor,
    y_val: torch.Tensor,
    length: int = 32,
    channels: int = 16,
    hidden: int = 128,
    horizon: int = 10,
    blocks: int = 2,
) -> dict:
    """
    Evaluate TSMixer model for time series forecasting.

    Args:
        model_path: Path to saved TSMixer model
        x_val: Validation sequences (N, length, channels)
        y_val: Validation targets (N, horizon)
        length: Time series length
        channels: Number of features
        hidden: Hidden layer size
        horizon: Forecast horizon
        blocks: Number of TSMixer blocks

    Returns:
        Dictionary with evaluation metrics
    """
    print("\n" + "=" * 60)
    print("🔬 Evaluating TSMixer (Time Series Forecasting)")
    print("=" * 60)

    # Load trained model
    model = load_tsmixer(model_path, length=length, channels=channels, hidden=hidden, horizon=horizon, blocks=blocks)
    model.eval()

    # Forward pass
    with torch.no_grad():
        predictions = model(x_val)

    # Convert to numpy for metrics
    y_true = y_val.numpy()
    y_pred = predictions.numpy()

    # Flatten for metrics (treat all predictions as independent)
    y_true_flat = y_true.flatten()
    y_pred_flat = y_pred.flatten()

    # Regression metrics
    mse = mean_squared_error(y_true_flat, y_pred_flat)
    mae = mean_absolute_error(y_true_flat, y_pred_flat)
    rmse = np.sqrt(mse)

    # Per-horizon metrics (if multiple horizons)
    if horizon > 1:
        mse_per_horizon = [mean_squared_error(y_true[:, i], y_pred[:, i]) for i in range(horizon)]
        mae_per_horizon = [mean_absolute_error(y_true[:, i], y_pred[:, i]) for i in range(horizon)]
    else:
        mse_per_horizon = [mse]
        mae_per_horizon = [mae]

    print(f"📦 Model: {model_path}")
    print(f"📊 Samples: {len(x_val)}")
    print(f"🔢 Sequence Length: {length}")
    print(f"📈 Channels: {channels}")
    print(f"⏱️  Forecast Horizon: {horizon}")
    print("\n📈 Overall Metrics:")
    print(f"  📊 MSE  : {mse:.4f}")
    print(f"  📉 MAE  : {mae:.4f}")
    print(f"  📈 RMSE : {rmse:.4f}")

    if horizon > 1:
        print("\n📊 Per-Horizon MSE:")
        for i, mse_h in enumerate(mse_per_horizon):
            print(f"  Step {i+1}: {mse_h:.4f}")
        print("\nPer-Horizon MAE:")
        for i, mae_h in enumerate(mae_per_horizon):
            print(f"  Step {i+1}: {mae_h:.4f}")

    return {
        "model": "TSMixer",
        "mse": mse,
        "mae": mae,
        "rmse": rmse,
        "mse_per_horizon": mse_per_horizon,
        "mae_per_horizon": mae_per_horizon,
    }


if __name__ == "__main__":
    print("=" * 60)
    print("Agentic mStock Trading Platform - Model Evaluation")
    print("=" * 60)

    # ========================================================================
    # MLP Evaluation (Binary Classification)
    # ========================================================================
    mlp_model_path = "models/Demo/scorer.pt"

    mlp_results: dict[str, float] | None
    if os.path.exists(mlp_model_path):
        # Generate fake validation data for MLP
        # Replace with real validation dataset
        x_val_mlp = torch.randn(100, 80)  # 100 samples, 80 features
        y_val_mlp = torch.randint(0, 2, (100,)).float()  # binary labels

        mlp_results = evaluate_mlp(mlp_model_path, x_val_mlp, y_val_mlp)
    else:
        print(f"\n[WARNING] MLP model not found at {mlp_model_path}")
        print("   Skipping MLP evaluation.")
        print("   Train MLP first: python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp")
        mlp_results = None

    # ========================================================================
    # TSMixer Evaluation (Time Series Forecasting)
    # ========================================================================
    tsmixer_model_path = "models/Demo/tsmixer.pt"
    tsmixer_config = {"length": 32, "channels": 16, "hidden": 128, "horizon": 10, "blocks": 2}

    tsmixer_results: dict[str, float] | None
    if os.path.exists(tsmixer_model_path):
        # Generate fake validation data for TSMixer
        # Replace with real validation dataset
        rng = np.random.default_rng(42)
        n_val = 200
        x_val_tsmixer = torch.from_numpy(
            rng.normal(0, 1, size=(n_val, tsmixer_config["length"], tsmixer_config["channels"])).astype("float32")
        )
        y_val_tsmixer = torch.from_numpy(rng.normal(0, 1, size=(n_val, tsmixer_config["horizon"])).astype("float32"))

        tsmixer_results = evaluate_tsmixer(tsmixer_model_path, x_val_tsmixer, y_val_tsmixer, **tsmixer_config)
    else:
        print(f"\n[WARNING] TSMixer model not found at {tsmixer_model_path}")
        print("   Skipping TSMixer evaluation.")
        print("   Train TSMixer first: python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer")
        tsmixer_results = None

    # ========================================================================
    # Summary
    # ========================================================================
    print("\n" + "=" * 60)
    print("Evaluation Summary")
    print("=" * 60)

    if mlp_results:
        print(f"\n[OK] ScorerMLP: Accuracy={mlp_results['accuracy']:.4f}, ROC-AUC={mlp_results['roc_auc']:.4f}")
    else:
        print("\n[ERROR] ScorerMLP: Not evaluated (model not found)")

    if tsmixer_results:
        print(
            f"\n[OK] TSMixer: MSE={tsmixer_results['mse']:.4f}, MAE={tsmixer_results['mae']:.4f}, RMSE={tsmixer_results['rmse']:.4f}"
        )
    else:
        print("\n[ERROR] TSMixer: Not evaluated (model not found)")

    print("\n" + "=" * 60)
    print("Evaluation Complete!")
    print("=" * 60)
    print("\nNote: This script uses fake/random validation data.")
    print("Replace with real validation datasets for actual evaluation.")
