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
#   1. Creates synthetic time series data (or loads from CSV if provided)
#   2. Initializes TSMixer model with specified architecture
#   3. Trains the model using MSE loss and Adam optimizer
#   4. Saves trained model state to models/tsmixer.pt
#
# USAGE:
#   From project root with venv activated:
#     python -m backend.ml.train_tsmixer --epochs 5 --out models/tsmixer.pt
#
#   With custom parameters:
#     python -m backend.ml.train_tsmixer --length 64 --channels 32 --horizon 20 --epochs 10
#
# ARGUMENTS:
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
#   Currently uses synthetic data for training. Replace with real time series
#   data for actual model training.
# ============================================================================

import argparse
import os

import numpy as np
import torch
import torch.nn as nn
from torch.utils.data import DataLoader, TensorDataset

from backend.ml.tsmixer import TSMixer

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--length", type=int, default=32)
    parser.add_argument("--channels", type=int, default=16)
    parser.add_argument("--hidden", type=int, default=128)
    parser.add_argument("--horizon", type=int, default=10)
    parser.add_argument("--blocks", type=int, default=2)
    parser.add_argument("--epochs", type=int, default=5)
    parser.add_argument("--out", type=str, default="models/tsmixer.pt")
    args = parser.parse_args()
    os.makedirs(os.path.dirname(args.out), exist_ok=True)

    rng = np.random.default_rng(7)
    N = 2000
    X = rng.normal(0, 1, size=(N, args.length, args.channels)).astype("float32")
    y = rng.normal(0, 1, size=(N, args.horizon)).astype("float32")

    X_t = torch.from_numpy(X)
    y_t = torch.from_numpy(y)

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
