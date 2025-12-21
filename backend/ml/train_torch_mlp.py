# Train model
# venv                     # if you added the helper, otherwise: .\.venv\Scripts\activate
# pip install --index-url https://download.pytorch.org/whl/cpu torch
# python -m backend.ml.train_torch_mlp --epochs 3 --out models/scorer.pt

from __future__ import annotations

import argparse
import os

import numpy as np
import torch
import torch.nn as nn
from torch.utils.data import DataLoader, TensorDataset

from .torch_mlp import ScorerMLP, save_scorer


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


def train(model: ScorerMLP, x: torch.Tensor, y: torch.Tensor, epochs: int = 5, batch: int = 256, lr: float = 1e-3) -> None:
    ds = TensorDataset(x, y)
    dl = DataLoader(ds, batch_size=batch, shuffle=True, drop_last=False)
    opt = torch.optim.Adam(model.parameters(), lr=lr)
    loss_fn = nn.BCEWithLogitsLoss()
    model.train()
    for e in range(epochs):
        total, n = 0.0, 0
        for xb, yb in dl:
            opt.zero_grad()
            logits = model(xb)
            loss = loss_fn(logits, yb)
            loss.backward()
            opt.step()
            total += loss.item() * xb.size(0)
            n += xb.size(0)
        print(f"epoch {e+1}/{epochs}  loss={total/n:.4f}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--csv", type=str, default=None, help="Optional CSV with columns f0..f79,label")
    parser.add_argument("--in-dim", type=int, default=80)
    parser.add_argument("--hidden", type=int, default=128)
    parser.add_argument("--epochs", type=int, default=5)
    parser.add_argument("--out", type=str, default="models/scorer.pt")
    args = parser.parse_args()

    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    x, y = load_data_or_synthetic(args.csv, in_dim=args.in_dim)
    model = ScorerMLP(in_dim=args.in_dim, hidden=args.hidden)
    train(model, x, y, epochs=args.epochs)
    save_scorer(model, args.out)
