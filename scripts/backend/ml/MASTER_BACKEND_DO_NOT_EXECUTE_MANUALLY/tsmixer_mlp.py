# ============================================================================
# tsmixer_mlp.py
# Agentic mStock Trading Platform - TSMixer Time Series Model Definition
# ============================================================================
# ⚠️  DO NOT EXECUTE THIS FILE DIRECTLY
# This is a module imported by training and evaluation scripts.
# ============================================================================
# PURPOSE:
#   This module defines the TSMixer (Time Series Mixer) model architecture
#   for time series forecasting. TSMixer is used for predicting future price
#   movements based on historical time series data.
#
# MODEL ARCHITECTURE:
#   TSMixer consists of:
#     - TimeMixMLP: Mixes information across time steps
#     - FeatureMixMLP: Mixes information across features/channels
#     - Multiple TSMixer blocks (default: 2) with residual connections
#     - Final projection layer: channels -> horizon (forecast length)
#
#   Architecture Flow:
#     Input: (batch, length, channels) time series sequences
#     -> TimeMixMLP: Mixes across time dimension
#     -> FeatureMixMLP: Mixes across feature dimension
#     -> Residual connection: x = x + time_mix + feature_mix
#     -> Repeat for N blocks
#     -> Mean pooling across time dimension
#     -> Linear projection: channels -> horizon
#     Output: (batch, horizon) forecast values
#
# USAGE:
#   # Training (imported by train_tsmixer.py):
#   from scripts.backend.ml.MASTER_BACKEND_DO_NOT_EXECUTE_MANUALLY.tsmixer_mlp import TSMixer
#
#   model = TSMixer(length=32, channels=16, hidden=128, horizon=10, blocks=2)
#   # ... train model ...
#   torch.save(model.state_dict(), "models/tsmixer.pt")
#
#   # Inference (imported by eval scripts):
#   model = TSMixer(length=32, channels=16, hidden=128, horizon=10, blocks=2)
#   model.load_state_dict(torch.load("models/tsmixer.pt"))
#   model.eval()
#   with torch.no_grad():
#       forecast = model(time_series_sequence)
#
# PARAMETERS:
#   - length: Time series sequence length (input time steps)
#   - channels: Number of features/channels in time series
#   - hidden: Hidden layer size for MLP blocks (default: 128)
#   - horizon: Forecast horizon - number of future steps to predict (default: 10)
#   - blocks: Number of TSMixer blocks (default: 2)
#
# DEPENDENCIES:
#   - torch: PyTorch library
#   - torch.nn: Neural network modules
#
# NOTE:
#   - Model uses residual connections for better gradient flow
#   - TimeMixMLP processes entire sequence at once (efficient for short sequences)
#   - FeatureMixMLP uses mean pooling across time before mixing features
#   - Default configuration: 32 time steps, 16 channels, 10-step forecast
#   - Model is saved as state dict (not full model) for flexibility
# ============================================================================

import torch
import torch.nn as nn


class TimeMixMLP(nn.Module):
    def __init__(self, length: int, channels: int, hidden: int) -> None:
        super().__init__()
        self.fc = nn.Sequential(nn.Linear(length * channels, hidden), nn.ReLU(), nn.Linear(hidden, channels))
        self.length = length
        self.channels = channels
    def forward(self, x: torch.Tensor) -> torch.Tensor:
        b, seq_len, c = x.shape
        assert seq_len == self.length and c == self.channels
        y = self.fc(x.reshape(b, seq_len * c))
        return y

class FeatureMixMLP(nn.Module):
    def __init__(self, channels: int, hidden: int) -> None:
        super().__init__()
        self.fc = nn.Sequential(nn.Linear(channels, hidden), nn.ReLU(), nn.Linear(hidden, channels))
    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.fc(x.mean(dim=1))

class TSMixer(nn.Module):
    def __init__(self, length: int, channels: int, hidden: int = 128, horizon: int = 10, blocks: int = 2) -> None:
        super().__init__()
        self.blocks = nn.ModuleList([
            nn.Sequential(TimeMixMLP(length, channels, hidden), nn.ReLU(), FeatureMixMLP(channels, hidden), nn.ReLU())
            for _ in range(blocks)
        ])
        self.proj = nn.Linear(channels, horizon)
        self.length = length
        self.channels = channels
    def forward(self, x: torch.Tensor) -> torch.Tensor:
        for blk in self.blocks:
            y_time = blk[0](x)
            y_feat = blk[2](x)
            x = x + y_time.unsqueeze(1) + y_feat.unsqueeze(1)
        y = x.mean(dim=1)
        return self.proj(y)
