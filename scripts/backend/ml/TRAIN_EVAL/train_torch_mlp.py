# ============================================================================
# train_torch_mlp.py
# Agentic mStock Trading Platform - PyTorch MLP Model Training Script
# ============================================================================
# PURPOSE:
#   This script trains a ScorerMLP (Multi-Layer Perceptron) model for binary
#   classification of trading signals. The model takes engineered features
#   (e.g., 80 features from OHLCV data) and outputs a probability score
#   indicating the likelihood of a profitable trade.
#
# WHAT IT DOES:
#   1. Loads training data from CSV (or generates synthetic data if no CSV provided)
#   2. Initializes ScorerMLP model with specified architecture
#   3. Trains the model using BCEWithLogitsLoss and Adam optimizer
#   4. Supports GPU training with automatic device detection and mixed precision
#   5. Saves trained model state to models/Demo/scorer.pt
#
# USAGE:
#   From project root with venv activated:
#     python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp --epochs 5 --out models/Demo/scorer.pt
#
#   With real CSV data:
#     python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp --csv data/features.csv --epochs 10
#
#   With custom parameters:
#     python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp --in-dim 80 --hidden 256 --epochs 10
#
# ARGUMENTS:
#   --csv: Optional CSV file with training data (columns: f0..f79, label)
#   --in-dim: Input feature dimension (default: 80)
#   --hidden: Hidden layer size (default: 128)
#   --epochs: Number of training epochs (default: 5)
#   --out: Output path for saved model (default: models/Demo/scorer.pt)
#
# OUTPUT:
#   Creates models/Demo/scorer.pt file containing trained model state dict
#
# REQUIREMENTS:
#   - PyTorch installed (CPU or CUDA version)
#   - NumPy installed
#   - Virtual environment activated or use Poetry
#
# PERFORMANCE:
#   - Automatically detects and uses GPU if available (CUDA)
#   - Falls back to CPU if GPU not available
#   - Uses mixed precision training on GPU for faster training and less memory
#   - Optimized DataLoader with appropriate number of workers
#
# NOTE:
#   - Supports real CSV data via --csv option
#   - Falls back to synthetic data if no CSV provided (for testing)
#   - CSV format: Expect columns f0, f1, ..., f{in_dim-1}, label
#   - Model is saved in CPU mode for compatibility
# ============================================================================

from __future__ import annotations

import argparse
import os

import numpy as np
import torch
import torch.nn as nn
from torch.utils.data import DataLoader, TensorDataset

from scripts.backend.ml.MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY.torch_mlp import ScorerMLP, save_scorer


def load_data_or_synthetic(csv_path: str | None, n: int = 5000, in_dim: int = 80) -> tuple[torch.Tensor, torch.Tensor]:
    if csv_path and os.path.isfile(csv_path):
        import pandas as pd

        df = pd.read_csv(csv_path)
        # Expect columns: f0..f{in_dim-1}, label
        features = df[[f"f{i}" for i in range(in_dim)]].values.astype("float32")
        labels = df["label"].values.astype("float32").reshape(-1, 1)
    else:
        # synthetic data: weighted sum + noise -> label
        rng = np.random.default_rng(42)
        features = rng.normal(0, 1, size=(n, in_dim)).astype("float32")
        weights = rng.normal(0, 1, size=(in_dim,)).astype("float32")
        logits = features @ weights + 0.25 * rng.normal(0, 1, size=(n,)).astype("float32")
        labels = (logits > 0).astype("float32").reshape(-1, 1)
    return torch.from_numpy(features), torch.from_numpy(labels)


def train(
    model: ScorerMLP, x: torch.Tensor, y: torch.Tensor, epochs: int = 5, batch: int = 256, lr: float = 1e-3
) -> None:
    # Auto-detect device (GPU if available, else CPU)
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    if device.type == "cuda":
        print(f"🚀 Using GPU: {torch.cuda.get_device_name(0)}")
    else:
        print("⚠️  Using CPU (GPU not available - training will be slower)")

    # Move model to device (data stays on CPU for DataLoader compatibility)
    model = model.to(device)

    # Optimize DataLoader: use workers for CPU, single worker for GPU (avoids multiprocessing issues)
    num_workers = 0 if device.type == "cuda" else min(4, os.cpu_count() or 1)
    ds = TensorDataset(x, y)
    dl = DataLoader(
        ds, batch_size=batch, shuffle=True, drop_last=False, num_workers=num_workers, pin_memory=(device.type == "cuda")
    )

    opt = torch.optim.Adam(model.parameters(), lr=lr)
    loss_fn = nn.BCEWithLogitsLoss()
    model.train()

    # Use mixed precision training if GPU available (faster + less memory)
    use_amp = device.type == "cuda"
    scaler = torch.cuda.amp.GradScaler() if use_amp else None

    for e in range(epochs):
        total, n = 0.0, 0
        for _batch_idx, (xb, yb) in enumerate(dl):
            # Move batch to device (if not already there)
            xb = xb.to(device, non_blocking=True)
            yb = yb.to(device, non_blocking=True)

            opt.zero_grad()

            if use_amp:
                # Mixed precision forward pass
                with torch.cuda.amp.autocast():
                    logits = model(xb)
                    loss = loss_fn(logits, yb)
                # scaler is guaranteed to be not None when use_amp is True
                assert scaler is not None
                scaler.scale(loss).backward()
                scaler.step(opt)
                scaler.update()
            else:
                # Standard precision
                logits = model(xb)
                loss = loss_fn(logits, yb)
                loss.backward()
                opt.step()

            total += loss.item() * xb.size(0)
            n += xb.size(0)

        avg_loss = total / n
        print(f"📊 epoch {e+1}/{epochs}  loss={avg_loss:.4f}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--csv", type=str, default=None, help="Optional CSV with columns f0..f79,label")
    parser.add_argument("--in-dim", type=int, default=80)
    parser.add_argument("--hidden", type=int, default=128)
    parser.add_argument("--epochs", type=int, default=5)
    parser.add_argument("--out", type=str, default="models/Demo/scorer.pt")
    args = parser.parse_args()

    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    x, y = load_data_or_synthetic(args.csv, in_dim=args.in_dim)
    model = ScorerMLP(in_dim=args.in_dim, hidden=args.hidden)
    print(f"🚀 Starting training with {len(x)} samples, {args.epochs} epochs...")
    print(f"📦 Model: {args.in_dim} → {args.hidden} → 1")
    train(model, x, y, epochs=args.epochs)
    # Move model to CPU for saving (works everywhere, saves space)
    model = model.cpu()
    save_scorer(model, args.out)
    print(f"✅ Model saved successfully to {args.out}")
