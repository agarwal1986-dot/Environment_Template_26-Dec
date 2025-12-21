# backend/ml/torch_mlp.py
from __future__ import annotations

import torch
import torch.nn as nn


class ScorerMLP(nn.Module):
    """
    Tiny MLP for scoring.
    Input: feature vector of size in_dim (e.g., 80 engineered features)
    Output: single logit (we'll sigmoid at inference to get probability)
    """

    def __init__(self, in_dim: int = 80, hidden: int = 128) -> None:
        super().__init__()
        self.net = nn.Sequential(nn.Linear(in_dim, hidden), nn.ReLU(), nn.Linear(hidden, 1))

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.net(x)


def save_scorer(model: ScorerMLP, path: str) -> None:
    torch.save(model.state_dict(), path)


def load_scorer(path: str, in_dim: int = 80, hidden: int = 128, map_location: str | None = "cpu") -> ScorerMLP:
    model = ScorerMLP(in_dim=in_dim, hidden=hidden)
    state = torch.load(path, map_location=map_location)
    model.load_state_dict(state)
    model.eval()  # <-- fixed indentation
    return model  # <-- also return the model
