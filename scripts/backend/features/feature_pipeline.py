# ============================================================================
# feature_pipeline.py
# Agentic mStock Trading Platform - Feature Engineering Pipeline
# ============================================================================
# PURPOSE:
#   This module provides feature engineering functions for converting raw
#   OHLCV (Open, High, Low, Close, Volume) data into engineered features
#   suitable for machine learning models. The main function creates a fixed-size
#   feature vector (80 features) from OHLCV data.
#
# WHAT IT DOES:
#   1. Extracts statistical features from price returns (mean, std, max, min, median)
#   2. Extracts statistical features from price spreads (high-low normalized by close)
#   3. Calculates rolling window statistics for multiple time windows (5, 10, 20)
#   4. Extracts volume statistics
#   5. Pads or truncates to exactly 80 features for model compatibility
#
# USAGE:
#   from scripts.backend.features.feature_pipeline import make_80_features
#
#   # OHLCV data: shape (N, 5) where columns are [Open, High, Low, Close, Volume]
#   ohlcv = np.array([...])  # Shape: (N, 5)
#   features = make_80_features(ohlcv)  # Returns: (80,) feature vector
#
# FEATURE BREAKDOWN (80 features):
#   - Returns statistics (5): mean, std, max, min, median of price returns
#   - Spread statistics (5): mean, std, max, min, median of (high-low)/close
#   - Rolling returns stats for window 5 (5): mean, std, max, min, median
#   - Rolling spread stats for window 5 (5): mean, std, max, min, median
#   - Rolling returns stats for window 10 (5): mean, std, max, min, median
#   - Rolling spread stats for window 10 (5): mean, std, max, min, median
#   - Rolling returns stats for window 20 (5): mean, std, max, min, median
#   - Rolling spread stats for window 20 (5): mean, std, max, min, median
#   - Volume statistics (5): mean, std, max, min, median of volume
#   - Total: 5 + 5 + (5*3) + (5*3) + 5 = 45 features (padded/truncated to 80)
#
# DEPENDENCIES:
#   - numpy: For array operations and statistical calculations
#
# NOTE:
#   - Input must be at least 2D array with shape (N, 5) where N >= 1
#   - Features are normalized to float32 for model compatibility
#   - If calculated features < 80, array is padded with zeros
#   - If calculated features > 80, array is truncated to first 80
# ============================================================================

import numpy as np


def make_80_features(ohlcv: np.ndarray) -> np.ndarray:
    assert ohlcv.ndim == 2 and ohlcv.shape[1] >= 5
    _, h, low, c, v = (ohlcv[:, 0], ohlcv[:, 1], ohlcv[:, 2], ohlcv[:, 3], ohlcv[:, 4])
    ret = np.diff(c, prepend=c[0]) / (c + 1e-8)
    spread = (h - low) / (c + 1e-8)
    feats = []
    feats += [
        np.mean(ret),
        np.std(ret),
        np.max(ret),
        np.min(ret),
        np.median(ret),
        np.mean(spread),
        np.std(spread),
        np.max(spread),
        np.min(spread),
        np.median(spread),
    ]
    for w in [5, 10, 20]:
        rr = rolling_stats(ret, w)
        ss = rolling_stats(spread, w)
        feats += rr + ss
    feats += [np.mean(v), np.std(v), np.max(v), np.min(v), np.median(v)]
    f = np.array(feats, dtype=np.float32)
    f = np.pad(f, (0, 80 - f.size)) if f.size < 80 else f[:80]
    return f


def rolling_stats(x: np.ndarray, w: int) -> list:
    if x.size < w:
        return [0.0] * 5
    win = x[-w:]
    return [float(np.mean(win)), float(np.std(win)), float(np.max(win)), float(np.min(win)), float(np.median(win))]
