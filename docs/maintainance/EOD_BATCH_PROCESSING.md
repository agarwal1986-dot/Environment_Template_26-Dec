# End-of-Day (EOD) Batch Processing Architecture
## Agentic mStock Trading Platform - Daily Candle Processing

**Document Version:** 1.0
**Date:** 2025-01-27
**Author:** Prateek Agarwal

---

## 📋 Overview

This document explains how the platform processes daily 3-5 minute candles at End of Day (EOD) and stores them in both Vector DB (Qdrant) and Hot DB (FAISS).

---

## 🎯 Key Concepts

### What Gets Processed?

**Input Data:**
- **3-5 minute candles** (aggregated from real-time ticks)
- **All symbols** in the trading universe
- **OHLCV format**: [Open, High, Low, Close, Volume]

**Not Raw Ticks:**
- We don't store individual ticks
- Ticks are aggregated into 3-5 minute candles first
- Candles are then processed for indicators

### When Does Processing Happen?

- **Timing**: End of Day (EOD), after market close
- **Frequency**: Once per day
- **Duration**: Typically 5-15 minutes depending on universe size

### Where Does Data Go?

**Both storage systems receive the same data:**

1. **Vector DB (Qdrant) - WARM Tier**
   - Persistent storage
   - Last 30-90 days of data
   - Used for historical pattern matching

2. **Hot DB (FAISS) - HOT Tier**
   - In-memory storage
   - Last 1-3 days of data
   - Used for real-time pattern matching

---

## 🔄 EOD Processing Flow

```
┌─────────────────────────────────────────────────────────────┐
│         Real-Time Trading Day                               │
│         (Ticks → 3-5 min Candles)                           │
└─────────────────────────────────────────────────────────────┘
                          │
                          ▼
        ┌─────────────────────────────────┐
        │   Market Close (15:30 IST)      │
        │   EOD Batch Processing Triggered │
        └─────────────────────────────────┘
                          │
                          ▼
        ┌─────────────────────────────────┐
        │   Load All Daily Candles         │
        │   - 3-5 minute intervals        │
        │   - All symbols                 │
        │   - OHLCV format                │
        └─────────────────────────────────┘
                          │
                          ▼
        ┌─────────────────────────────────┐
        │   Calculate Technical Indicators │
        │   Using TA-Lib (Batch Mode)      │
        │   - RSI, MACD, ATR, ADX, etc.    │
        │   - ~5-10ms per symbol           │
        └─────────────────────────────────┘
                          │
            ┌─────────────┴─────────────┐
            ▼                           ▼
┌───────────────────────┐    ┌───────────────────────┐
│   Vector DB (Qdrant)  │    │   Hot DB (FAISS)      │
│   WARM Tier           │    │   HOT Tier            │
│   - Persistent        │    │   - In-Memory         │
│   - 30-90 days        │    │   - 1-3 days          │
│   - All indicators    │    │   - All indicators    │
│   - Embeddings        │    │   - Embeddings        │
└───────────────────────┘    └───────────────────────┘
```

---

## 💻 Implementation

### Code Example

```python
# backend/features/eod_processing.py

from backend.features.technical_indicators import TechnicalIndicators
import numpy as np
from datetime import datetime

def process_eod_candles(
    date: str,
    candles: dict[str, np.ndarray],
    interval: str = "5m"
) -> dict[str, dict[str, np.ndarray]]:
    """
    Process end-of-day candles for all symbols.

    This function:
    1. Calculates technical indicators using TA-Lib (fastest for batch)
    2. Stores results in Qdrant (WARM tier)
    3. Stores results in FAISS (HOT tier)

    Args:
        date: Trading date (YYYY-MM-DD)
        candles: Dictionary mapping symbols to OHLCV arrays
                 Example: {'NSE:RELIANCE': ohlcv_array, ...}
        interval: Candle interval ("3m" or "5m")

    Returns:
        Dictionary mapping symbols to their indicator data
    """
    # Initialize indicators for batch processing
    # Uses TA-Lib for fastest bulk calculations
    indicators = TechnicalIndicators(mode="batch", prefer="talib")

    # Calculate indicators for all symbols
    all_indicators = indicators.calculate_indicators_for_candles(candles)

    # Store in Vector DB (Qdrant - WARM tier)
    for symbol, indicator_data in all_indicators.items():
        store_to_qdrant(
            symbol=symbol,
            date=date,
            interval=interval,
            indicators=indicator_data,
            ohlcv=candles[symbol]
        )

    # Store in Hot DB (FAISS - HOT tier)
    for symbol, indicator_data in all_indicators.items():
        store_to_faiss(
            symbol=symbol,
            date=date,
            interval=interval,
            indicators=indicator_data,
            ohlcv=candles[symbol]
        )

    return all_indicators
```

---

## ❓ Why TA-Lib for EOD Processing?

### Answer: Yes, use TA-Lib only for EOD batch processing

**Reasons:**

1. **Performance**
   - TA-Lib: ~5-10ms per symbol for all indicators
   - pandas-ta: ~20-40ms per symbol for all indicators
   - **3-4x faster** for bulk calculations

2. **Scalability**
   - Processing 100 symbols: TA-Lib ~40-80 seconds, pandas-ta ~120-320 seconds
   - Processing 500 symbols: TA-Lib ~200-400 seconds, pandas-ta ~600-1600 seconds
   - As universe grows, TA-Lib advantage increases

3. **Consistency**
   - Same library used for real-time and batch ensures consistent calculations
   - No discrepancies between real-time signals and historical data

4. **Efficiency**
   - EOD processing must complete before next trading day
   - Faster processing = more time for other EOD tasks (backups, reports, etc.)

---

## 📊 Data Structure

### Stored in Both Qdrant and FAISS

```python
{
    "id": "NSE:RELIANCE_2025-01-27_5m_001",
    "vector": [0.12, 0.45, 0.78, ...],  # 256-dim embedding from features
    "payload": {
        "symbol": "NSE:RELIANCE",
        "date": "2025-01-27",
        "interval": "5m",
        "timestamp": "2025-01-27T09:15:00",

        # Technical Indicators (calculated with TA-Lib)
        "indicators": {
            "rsi": 45.2,
            "macd": 0.15,
            "macd_signal": 0.12,
            "macd_hist": 0.03,
            "atr": 2.3,
            "adx": 28.5,
            "bb_upper": 2450.0,
            "bb_middle": 2430.0,
            "bb_lower": 2410.0
        },

        # Original OHLCV data
        "ohlcv": {
            "open": 2430.0,
            "high": 2445.0,
            "low": 2420.0,
            "close": 2435.0,
            "volume": 100000
        },

        # Additional metadata
        "regime": "trending",  # Market regime classification
        "volatility": 0.018,   # Volatility measure
        "source": "eod_batch_v1"
    }
}
```

---

## 🔄 Daily Processing Schedule

### Typical EOD Workflow

```
15:30 IST - Market Close
    ↓
15:35 IST - Start EOD Processing
    ↓
    ├─ Load all daily candles (3-5 min intervals)
    ├─ Calculate indicators (TA-Lib batch mode)
    ├─ Generate embeddings (sentence-transformers)
    ├─ Store in Qdrant (WARM tier)
    ├─ Store in FAISS (HOT tier)
    ├─ Update FAISS index (drop oldest day, add newest)
    └─ Compact Qdrant segments
    ↓
15:50 IST - EOD Processing Complete
    ↓
16:00 IST - System ready for next trading day
```

---

## 📈 Performance Metrics

### Processing Times (Example: 100 symbols, 80 candles each)

| Operation | TA-Lib | pandas-ta | Speedup |
|-----------|--------|-----------|---------|
| Calculate all indicators | 40-80s | 120-320s | **3-4x faster** |
| Per symbol | 0.4-0.8s | 1.2-3.2s | **3-4x faster** |
| Per candle | 5-10ms | 15-40ms | **3-4x faster** |

### Storage Times

| Operation | Time |
|-----------|------|
| Store to Qdrant (WARM) | 30-60s |
| Store to FAISS (HOT) | 5-10s |
| Update FAISS index | 2-5s |
| Compact Qdrant | 10-20s |
| **Total EOD Processing** | **5-15 minutes** |

---

## ✅ Summary

### Key Points

1. **Input**: 3-5 minute candles (not raw ticks)
2. **Processing**: End of Day (EOD) batch processing
3. **Library**: **TA-Lib only** (fastest for bulk calculations)
4. **Storage**: Both Qdrant (WARM) and FAISS (HOT) receive same data
5. **Frequency**: Once per day, after market close
6. **Purpose**: Historical pattern storage, ML training data, vector search

### Why TA-Lib for EOD?

- ✅ **Fastest** for bulk calculations (3-4x faster than pandas-ta)
- ✅ **Consistent** with real-time calculations
- ✅ **Scalable** as universe grows
- ✅ **Efficient** EOD processing time

### When to Use pandas-ta?

- ✅ ML feature engineering (unique indicators)
- ✅ Development and prototyping
- ✅ Custom indicator combinations
- ❌ **NOT for EOD batch processing** (use TA-Lib)

---

**Last Updated:** 2025-01-27
**Next Review:** When EOD processing requirements change

