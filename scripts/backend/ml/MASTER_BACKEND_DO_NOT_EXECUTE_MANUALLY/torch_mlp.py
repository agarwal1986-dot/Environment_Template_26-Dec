# ============================================================================
# torch_mlp.py
# Agentic mStock Trading Platform - PyTorch MLP Model Definition
# ============================================================================
# ⚠️  DO NOT EXECUTE THIS FILE DIRECTLY
# This is a module imported by training and evaluation scripts.
# ============================================================================
# PURPOSE:
#   This module defines the ScorerMLP (Multi-Layer Perceptron) model architecture
#   and provides utility functions for saving and loading trained models.
#   The model is used for binary classification of trading signals.
#
# MODEL ARCHITECTURE:
#   ScorerMLP:
#     - Input: Feature vector of size in_dim (default: 80)
#     - Hidden Layer: Linear(in_dim -> hidden) + ReLU activation
#     - Output: Linear(hidden -> 1) (single logit)
#     - Output interpretation: Apply sigmoid to get probability (0.0 to 1.0)
#
# USAGE:
#   # Training (imported by train_torch_mlp.py):
#   from scripts.backend.ml.MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY.torch_mlp import ScorerMLP, save_scorer
#
#   model = ScorerMLP(in_dim=80, hidden=128)
#   # ... train model ...
#   save_scorer(model, "models/scorer.pt")
#
#   # Inference (imported by app.py and eval scripts):
#   from scripts.backend.ml.MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY.torch_mlp import load_scorer
#
#   model = load_scorer("models/scorer.pt", in_dim=80, hidden=128)
#   model.eval()
#   with torch.no_grad():
#       logit = model(features)
#       prob = torch.sigmoid(logit).item()
#
# FUNCTIONS:
#   - ScorerMLP: Model class (inherits from nn.Module)
#   - save_scorer(model, path): Save model state dict to file
#   - load_scorer(path, in_dim, hidden, map_location): Load model from file
#
# DEPENDENCIES:
#   - torch: PyTorch library
#   - torch.nn: Neural network modules
#
# NOTE:
#   - Model is saved as state dict (not full model) for flexibility
#   - Model is loaded in eval mode by default
#   - map_location parameter allows loading on CPU even if trained on GPU
#   - Default architecture: 80 -> 128 -> 1 (configurable via parameters)
# ============================================================================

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
