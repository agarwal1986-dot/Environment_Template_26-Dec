# ============================================================================
# train_tsmixer.py
# Agentic mStock Trading Platform - TSMixer Time Series Model Training Script
# ============================================================================
# PURPOSE:
#   This script trains a TSMixer (Time Series Mixer) model for time series
#   forecasting. TSMixer is used for predicting future price movements
#   based on historical time series data.
#
# WHAT IT DOES:
#   1. Loads time series data from CSV (or creates synthetic data if no CSV provided)
#   2. Initializes TSMixer model with specified architecture
#   3. Trains the model using MSE loss and Adam optimizer
#   4. Saves trained model state to models/tsmixer.pt
#
# USAGE:
#   From project root with venv activated:
#     python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer --epochs 5 --out models/tsmixer.pt
#
#   With real CSV data:
#     python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer --csv data/timeseries.csv --epochs 10
#
#   With custom parameters:
#     python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer --length 64 --channels 32 --horizon 20 --epochs 10
#
# ARGUMENTS:
#   --csv: Optional CSV file with time series data (columns: sequence data + target)
#   --length: Time series sequence length (default: 32)
#   --channels: Number of features/channels (default: 16)
#   --hidden: Hidden layer size (default: 128)
#   --horizon: Forecast horizon - how many steps ahead to predict (default: 10)
#   --blocks: Number of TSMixer blocks (default: 2)
#   --epochs: Number of training epochs (default: 5)
#   --out: Output path for saved model (default: models/tsmixer.pt)
#
# OUTPUT:
#   Creates models/tsmixer.pt file containing trained model state dict
#
# REQUIREMENTS:
#   - PyTorch installed
#   - NumPy installed
#   - Virtual environment activated or use Poetry
#
# NOTE:
#   - Supports real CSV data via --csv option
#   - Falls back to synthetic data if no CSV provided (for testing)
#   - CSV format: Expect columns for sequence data and target values
# ============================================================================

import argparse
import os

import numpy as np
import torch
import torch.nn as nn
from torch.utils.data import DataLoader, TensorDataset

from scripts.backend.ml.MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY.tsmixer_mlp import TSMixer


def load_data_or_synthetic(
    csv_path: str | None, length: int = 32, channels: int = 16, horizon: int = 10, n: int = 2000
) -> tuple[torch.Tensor, torch.Tensor]:
    """
    Load time series data from CSV or generate synthetic data.

    CSV Format (if provided):
    - Columns should contain time series features (channels) and target values
    - Expected format: sequence data in columns, target in separate columns
    - For now, falls back to synthetic if CSV format doesn't match expected structure

    Args:
        csv_path: Path to CSV file (optional)
        length: Sequence length
        channels: Number of features/channels
        horizon: Forecast horizon (target steps)
        n: Number of samples (for synthetic data)

    Returns:
        Tuple of (X, y) tensors where:
        - X: (n, length, channels) time series sequences
        - y: (n, horizon) target values
    """
    if csv_path and os.path.isfile(csv_path):
        try:
            import pandas as pd

            _ = pd.read_csv(csv_path)  # Read CSV but not yet implemented
            # TODO: Implement CSV parsing based on your actual data format
            # For now, this is a placeholder - adjust based on your CSV structure
            # Example expected format:
            #   - Columns: time_series features (channels) and target columns
            #   - Rows: samples
            #   - Need to reshape into (n, length, channels) for X and (n, horizon) for y

            print("⚠️  CSV loading not yet implemented. Using synthetic data.")
            print(f"   CSV file found at: {csv_path}")
            print("   Please implement CSV parsing based on your data format.")
            # Fall through to synthetic data generation
        except Exception as e:
            print(f"⚠️  Error loading CSV: {e}")
            print("   Falling back to synthetic data.")
            # Fall through to synthetic data generation

    # Generate synthetic data (fallback or default)
    rng = np.random.default_rng(7)
    x = rng.normal(0, 1, size=(n, length, channels)).astype("float32")
    y = rng.normal(0, 1, size=(n, horizon)).astype("float32")
    return torch.from_numpy(x), torch.from_numpy(y)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--csv", type=str, default=None, help="Optional CSV file with time series data")
    parser.add_argument("--length", type=int, default=32)
    parser.add_argument("--channels", type=int, default=16)
    parser.add_argument("--hidden", type=int, default=128)
    parser.add_argument("--horizon", type=int, default=10)
    parser.add_argument("--blocks", type=int, default=2)
    parser.add_argument("--epochs", type=int, default=5)
    parser.add_argument("--out", type=str, default="models/Demo/tsmixer.pt")
    args = parser.parse_args()
    os.makedirs(os.path.dirname(args.out), exist_ok=True)

    # Load data (CSV or synthetic)
    X_t, y_t = load_data_or_synthetic(args.csv, length=args.length, channels=args.channels, horizon=args.horizon)

    ds = TensorDataset(X_t, y_t)
    dl = DataLoader(ds, batch_size=64, shuffle=True)

    model = TSMixer(
        length=args.length, channels=args.channels, hidden=args.hidden, horizon=args.horizon, blocks=args.blocks
    )
    opt = torch.optim.Adam(model.parameters(), lr=1e-3)
    loss_fn = nn.MSELoss()

    model.train()
    for e in range(args.epochs):
        total, n = 0.0, 0
        for xb, yb in dl:
            opt.zero_grad()
            pred = model(xb)
            loss = loss_fn(pred, yb)
            loss.backward()
            opt.step()
            total += loss.item() * xb.size(0)
            n += xb.size(0)
        print(f"epoch {e+1}/{args.epochs}  mse={total/n:.4f}")

    torch.save(model.state_dict(), args.out)
    print(f"Saved TSMixer to {args.out}")
