<!-- ============================================================================
     Detailed Solution Design Document
     Agentic mStock Trading Platform - Comprehensive Technical Architecture
     ============================================================================
     PURPOSE:
       This document provides a detailed technical solution design for the
       Agentic mStock Trading Platform. It covers architecture, components,
       data flow, integrations, and implementation details.

     WHO IS THIS FOR:
       - Architects designing system components
       - Developers implementing features
       - DevOps engineers planning deployment
       - Technical leads making design decisions
       - New team members understanding the system

     WHAT IT COVERS:
       - Executive summary and problem statement
       - Complete system architecture and component design
       - Data flow and processing pipelines
       - Technology stack and integration details
       - Security, compliance, and deployment architecture
       - Implementation flow and design rationale
       - Environment setup and maintenance procedures

     HOW TO USE:
       - Reference for architectural decisions
       - Guide for implementing new features
       - Documentation for system understanding
       - Basis for technical discussions and reviews
       - Onboarding material for new developers

     DOCUMENT STRUCTURE:
       The document is organized into 15 major sections covering all aspects
       of the system from high-level overview to detailed implementation.
     ============================================================================ -->

# Detailed Solution Design Document
## Agentic mStock Trading Platform - Version 1.0

**Document Version:** 1.1
**Date:** 2025-01-27
**Last Updated:** 2025-01-27
**Author:** Prateek Agarwal
**Status:** Updated with comprehensive architecture details

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Problem Statement](#2-problem-statement)
3. [Solution Overview](#3-solution-overview)
4. [System Architecture](#4-system-architecture)
5. [Component Design](#5-component-design)
6. [Data Flow & Processing](#6-data-flow--processing)
7. [Integrations](#7-integrations)
8. [Technology Stack](#8-technology-stack)
9. [Implementation Flow](#9-implementation-flow)
10. [Design Decisions & Rationale](#10-design-decisions--rationale)
11. [Security & Compliance](#11-security--compliance)
12. [Deployment Architecture](#12-deployment-architecture)
13. [Environment Setup & Configuration](#13-environment-setup--configuration)
14. [Maintenance & Operations](#14-maintenance--operations)
15. [Future Enhancements](#15-future-enhancements)

---

## 1. Executive Summary

The **Agentic mStock Trading Platform** is a comprehensive desktop trading solution that combines real-time market data processing, machine learning-powered trade scoring, and intelligent decision-making capabilities. The platform integrates with m.Stock broker APIs to provide seamless order execution and market data streaming, while leveraging advanced ML models and vector search for context-aware trading decisions.

### Key Highlights

- **Real-time Processing**: WebSocket-based market data streaming with sub-second latency
- **ML-Powered Intelligence**: PyTorch-based models for trade scoring and time series forecasting
- **Hybrid Vector Search**: Qdrant (persistent) + FAISS (in-memory) for ultra-fast context retrieval
- **Desktop Native**: Qt6-based GUI for responsive, native user experience
- **Agentic Capabilities**: Context-aware decision making using historical data and embeddings

---

## 2. Problem Statement

### 2.1 Business Challenges

1. **Manual Trading Limitations**
   - Traders struggle to process vast amounts of real-time market data
   - Human decision-making is slow and prone to emotional bias
   - Lack of historical context in trading decisions
   - Difficulty in identifying patterns across multiple instruments

2. **Technical Challenges**
   - Need for low-latency market data processing
   - Requirement for real-time ML inference
   - Efficient storage and retrieval of historical trading patterns
   - Integration with broker APIs (m.Stock Type-A REST and Type-B WebSocket)
   - Secure credential and secret management

3. **Data Management Issues**
   - Large volumes of market data requiring efficient storage
   - Need for fast similarity search across historical patterns
   - Requirement for both transactional (PostgreSQL) and vector (Qdrant/FAISS) databases
   - Real-time feature engineering from OHLCV data

### 2.2 Requirements

1. **Functional Requirements**
   - Real-time market data streaming via WebSocket
   - Order placement and management via REST API
   - ML-powered trade scoring (probability-based)
   - Time series forecasting for price prediction
   - Historical pattern matching using vector search
   - Desktop GUI for user interaction
   - Secure authentication and credential management

2. **Non-Functional Requirements**
   - **Performance**: Sub-second latency for ML inference
   - **Scalability**: Handle multiple instruments simultaneously
   - **Reliability**: 99.9% uptime for critical components
   - **Security**: Encrypted credential storage, secure API communication
   - **Maintainability**: Modular architecture, comprehensive documentation
   - **Portability**: Cross-platform desktop application (Windows primary)

---

## 3. Solution Overview

### 3.1 Solution Architecture

The solution is built as a **hybrid desktop application** with the following key characteristics:

- **Frontend**: Qt6-based native C++ desktop application for responsive UI
- **Backend**: FastAPI-based Python service for business logic and ML processing
- **Data Layer**: Multi-database approach (PostgreSQL for transactional, Qdrant for vectors, FAISS for hot cache)
- **Integration Layer**: m.Stock Type-A (REST) for orders, Type-B (WebSocket) for market data
- **ML Layer**: PyTorch models for scoring and forecasting

### 3.2 Core Solution Components

```
┌─────────────────────────────────────────────────────────────────┐
│                    SOLUTION COMPONENTS                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  1. Desktop GUI (Qt6/C++)                                       │
│     - Real-time market visualization                           │
│     - Order entry and management                               │
│     - Portfolio dashboard                                       │
│     - WebSocket client for live updates                        │
│                                                                 │
│  2. Backend API (FastAPI/Python)                               │
│     - RESTful endpoints                                         │
│     - ML inference service                                      │
│     - Feature engineering pipeline                              │
│     - Async request handling                                    │
│                                                                 │
│  3. ML Pipeline (PyTorch)                                       │
│     - ScorerMLP: Trade probability scoring                      │
│     - TSMixer: Time series forecasting                          │
│     - Feature extraction: OHLCV → 80 features                  │
│                                                                 │
│  4. Data Storage Layer                                          │
│     - PostgreSQL: Transactional data                           │
│     - Qdrant: Persistent vector embeddings                      │
│     - FAISS: In-memory hot index                                │
│                                                                 │
│  5. Broker Integration                                          │
│     - Type-A REST: Order execution                              │
│     - Type-B WebSocket: Market data streaming                  │
│                                                                 │
│  6. Security & Secrets                                          │
│     - Docker secrets management                                 │
│     - Application-level encryption (cryptography)              │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## 4. System Architecture

### 4.1 High-Level Architecture

**Desktop-Only Architecture (V1)**:

```
┌─────────────────────────────────────────────────────────────┐
│                    Desktop (Your Machine)                     │
│                                                               │
│  [C++ Qt6 GUI]  <──WS/ZeroMQ──>  [Python Backend Services]   │
│     │                         ┌───────────────┐              │
│     │                         │  Tick Ingest  │──┐           │
│     │                         └───────────────┘  │           │
│     │                         ┌───────────────┐  │           │
│     │  Blotter/DOM/Charts <── │  Signal/Agent │──┼──> OMS/   │
│     │                         └───────────────┘  │   Risk    │
│     │                         ┌───────────────┐  │           │
│     │  Controls/Alerts  <───> │  FAISS Hot    │──┘           │
│     │                         └───────────────┘              │
│     │                        /  ┌───────────────┐             │
│     │                       /   │  Qdrant (vec) │             │
│     │                      /    └───────────────┘             │
│     │                     /     ┌───────────────┐             │
│     └──── REST/WS ──────┼─────>│  m.Stock APIs │ (REST+WS)  │
│                          \     └───────────────┘             │
│                           \    ┌───────────────┐             │
│                            \   │ Postgres SQL  │             │
│                             \  └───────────────┘             │
│                              \ ┌───────────────┐             │
│                               \│ Parquet Lake  │             │
│                                └───────────────┘             │
└─────────────────────────────────────────────────────────────┘
```

**Key Characteristics**:
- **Desktop-only**: All components run on your machine
- **Ultra-low latency**: Hot path isolated, no blocking calls
- **Hybrid vector layer**: FAISS (HOT) + Qdrant (WARM/COLD)
- **Compliance-ready**: SEBI 2025 requirements built-in
- **Data retention**: 5-10 years history (Parquet lake + SQL metadata)

### 4.2 System Architecture (Detailed)

```
┌──────────────────────────────────────────────────────────────────────┐
│                         USER LAYER                                   │
│                    Qt6 Desktop GUI (C++)                             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐              │
│  │ Market View  │  │ Order Entry  │  │  Portfolio   │              │
│  │  Dashboard    │  │   Interface  │  │  Dashboard   │              │
│  └──────────────┘  └──────────────┘  └──────────────┘              │
└────────────────────────────┬─────────────────────────────────────────┘
                             │ HTTP/WebSocket
┌────────────────────────────▼─────────────────────────────────────────┐
│                      APPLICATION LAYER                                │
│                   FastAPI Backend (Python)                            │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │                    API Gateway                                │   │
│  │  /health  /ml/score  /orders  /market-data  /portfolio       │   │
│  └──────────────────────────────────────────────────────────────┘   │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │              Feature Engineering Pipeline                      │   │
│  │  OHLCV Data → Statistical Features → 80-Dimensional Vector   │   │
│  └──────────────────────────────────────────────────────────────┘   │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │                    ML Inference Engine                         │   │
│  │  ScorerMLP (80 features → probability)                        │   │
│  │  TSMixer (time series → price forecast)                       │   │
│  └──────────────────────────────────────────────────────────────┘   │
└────────────┬──────────────┬──────────────┬──────────────┬──────────┘
             │              │              │              │
┌────────────▼──────┐ ┌─────▼──────┐ ┌────▼──────┐ ┌────▼──────┐
│   DATA LAYER      │ │  VECTOR    │ │  CACHE    │ │ EXTERNAL  │
│   PostgreSQL 17  │ │  Qdrant     │ │  FAISS    │ │  m.Stock  │
│                   │ │            │ │           │ │  APIs     │
│ - Orders          │ │ - Embeddings│ │ - Hot Index│ │ - Type-A │
│ - Transactions    │ │ - Historical│ │ - Fast ANN │ │ - Type-B │
│ - User Accounts   │ │ - Context  │ │ - Intraday │ │          │
│ - Portfolio       │ │            │ │           │ │          │
└───────────────────┘ └────────────┘ └───────────┘ └──────────┘
```

### 4.3 Component Interaction Flow

```
┌──────────┐         ┌──────────┐         ┌──────────┐
│   Qt6    │◄───────►│ FastAPI  │◄───────►│  m.Stock │
│   GUI    │ HTTP/WS │ Backend  │ REST/WS │   APIs  │
└──────────┘         └────┬────┘         └──────────┘
                           │
              ┌────────────┼────────────┐
              │            │            │
         ┌────▼───┐   ┌────▼───┐  ┌────▼───┐
         │Postgres│   │ Qdrant │  │ FAISS  │
         │   DB   │   │ Vector │  │  Hot   │
         └────────┘   └────────┘  └────────┘
```

---

## 5. Component Design

### 5.1 Desktop GUI (Qt6/C++)

**Purpose**: Native desktop interface for traders

**Key Features**:
- Real-time market data visualization (charts, order book, trades)
- Order entry interface (buy/sell, limit/market orders)
- Portfolio dashboard (positions, P&L, risk metrics)
- WebSocket client for live backend updates
- Native widgets for responsive UI

**Technology**: Qt6 with Widgets, WebSockets, and Network modules

**Status**: Placeholder (to be implemented in Phase 4)

**Technical Analysis Features** (Planned):

**Core Philosophy**: Chart reading and trendline analysis use **mathematical/geometric algorithms** directly on OHLCV data, NOT image-based deep learning.

1. **Price-Action Geometry (Primary Method)**
   - **Swing High/Low Detection**: Mathematical pivot identification
     ```python
     if high[i] > high[i-1] and high[i] > high[i+1]:
         swing_high = high[i]
     ```
   - **Trendline Construction**: Connect swing points using linear regression
   - **Break of Structure (BoS)**: Detect when price closes beyond last swing high/low
   - **Change of Character (ChoCH)**: Identify trend reversals
   - **Support/Resistance Zones**: Fractal-based zone identification
   - **Consolidation Zones**: Range-bound market detection
   - **Volatility Compression**: ATR-based compression detection
   - **Liquidity Sweeps**: Equal highs/lows, wick clusters

2. **Trendline Detection Algorithms**
   - **Linear Regression Channels**: Using `scipy.stats.linregress`
   - **Pivot-Based Trendlines**: Connect validated pivots
   - **Monotonic Segment Detection**: Identify trending periods
   - **Fractal Pivots**: High[n] > High[n-1] and High[n] > High[n+1]
   - **Break & Retest Detection**: Core trading logic

3. **Technical Indicators** (Hybrid Approach: TA-Lib + pandas-ta)

   **TA-Lib (C-Based, High Performance):**
   - **Purpose**: Real-time low-latency indicator calculations for production trading
   - **Performance**: <1ms per indicator (C implementation)
   - **Use Case**: Backend real-time signal generation, performance-critical paths
   - **Indicators**: 150+ standard indicators (RSI, MACD, ADX, ATR, Bollinger Bands, etc.)
   - **Integration**: Native C library, ideal for Qt6 C++ backend integration
   - **When Used**:
     - Real-time trading signals requiring <100ms end-to-end latency
     - High-frequency indicator calculations
     - Production systems requiring maximum performance
     - Backend calculations that need C-level speed

   **pandas-ta (Python-Based, Flexible):**
   - **Purpose**: Unique indicators, ML feature engineering, batch processing
   - **Performance**: ~1-5ms per indicator (NumPy-based, sufficient for most use cases)
   - **Use Case**: Development, ML feature engineering, indicators not in TA-Lib
   - **Indicators**: 100+ indicators including modern/unique ones
   - **Integration**: Pandas DataFrame native, easy Python development
   - **When Used**:
     - ML feature engineering and neural network training
     - Unique indicators not available in TA-Lib
     - Batch processing and historical analysis
     - Development and prototyping
     - Indicators that support neural network training pipelines

   **Hybrid Strategy:**
   - **Real-Time Trading**: Use TA-Lib for all backend indicator calculations (lowest latency)
   - **ML & Feature Engineering**: Use pandas-ta for flexible indicator combinations and ML workflows
   - **Custom Algorithms**: Price-action structure, liquidity sweeps, volatility compression (custom implementation)

4. **Market Regime Detection**
   - **Input Features**: Volatility, ATR, ADX, MA slope, range compression
   - **Classification**: Optional MLP or TSMixer to classify regimes
   - **Regimes**: Trending, Range-bound, Volatile, Compressed

5. **Chart Visualization**
   - **Backend**: Matplotlib (Python) for plot generation
   - **Frontend**: Qt6 GUI (C++ or PySide) for real-time charts
   - **Features**: Trendlines, support/resistance zones, signals, patterns
   - **All mathematically computed**, not via ML

6. **Why NOT Use Deep Learning for Charts**:
   - ❌ CNNs on chart images perform poorly
   - ❌ Require large datasets
   - ❌ Slow inference
   - ❌ Low generalization
   - ❌ Not used in serious quant/trading firms
   - ✅ **Numeric algorithms are**: Accurate, fast, deterministic, interpretable, easy to debug

**Where Neural Networks DO Help** (Optional):
- ✅ Scoring signals found by FAISS/Qdrant
- ✅ Predicting probability of continuation/reversal
- ✅ Classifying market regime
- ✅ Filtering false breakouts
- ✅ Volatility forecasting

**Summary Table**:

| Task | Method | Technology |
|------|--------|------------|
| Trendlines | Geometry + pivots (math) | NumPy/Pandas |
| Support/Resistance | Fractals + zone clustering | Custom algorithms |
| Patterns | Algorithmic rules (HH/HL/LH/LL) | Rule-based |
| BOS / ChoCH | Structure break rules | Mathematical |
| Chart reading | Numeric, not image DL | OHLCV data |
| **Real-Time Indicators** | **TA-Lib (C-based)** | **<1ms latency, production** |
| **ML Indicators** | **pandas-ta (Python)** | **Flexible, ML-friendly** |
| Embeddings | sentence-transformers | Python library |
| Similarity search | FAISS (HOT), Qdrant (WARM/COLD) | Vector DBs |
| Scoring | Lightweight PyTorch MLP | Optional |
| Forecasting | Optional TSMixer/LSTM | Optional |
| Visuals | Matplotlib / Qt6 | Rendering |

### 5.2 Backend API (FastAPI/Python)

**Purpose**: Core business logic and ML inference service

**Key Components**:

#### 5.2.1 API Endpoints

```python
# Current Implementation
GET  /health              # Health check
GET  /                    # Root endpoint
POST /ml/score            # ML trade scoring

# Planned Endpoints (Phase 2+)
POST /orders              # Place order
GET  /orders/{id}         # Get order status
GET  /portfolio           # Portfolio summary
GET  /market-data/{symbol} # Market data
POST /market-data/subscribe # Subscribe to symbols
```

#### 5.2.2 ML Scoring Service

**Endpoint**: `POST /ml/score`

**Input**:
```json
{
  "features": [0.0, 0.1, ..., 0.79]  // 80-dimensional feature vector
}
```

**Output**:
```json
{
  "score": 0.75  // Probability (0.0 to 1.0)
}
```

**Process**:
1. Receive 80-dimensional feature vector
2. Load pre-trained ScorerMLP model
3. Forward pass through neural network
4. Apply sigmoid activation for probability
5. Return score

**Model Architecture**:
- Input: 80 features
- Hidden Layer: 128 neurons (ReLU activation)
- Output: 1 logit (sigmoid → probability)

### 5.3 Feature Engineering Pipeline

**Purpose**: Transform raw OHLCV data into ML-ready features

**Location**: `backend/features/feature_pipeline.py`

**Process**:

```
Raw OHLCV Data
    ↓
1. Calculate Returns: (Close[t] - Close[t-1]) / Close[t-1]
2. Calculate Spread: (High - Low) / Close
3. Statistical Features:
   - Mean, Std, Max, Min, Median (returns)
   - Mean, Std, Max, Min, Median (spread)
4. Rolling Window Features (5, 10, 20 periods):
   - Rolling mean, std, max, min, median (returns)
   - Rolling mean, std, max, min, median (spread)
5. Volume Statistics:
   - Mean, Std, Max, Min, Median (volume)
    ↓
80-Dimensional Feature Vector
```

**Implementation**:
```python
def make_80_features(ohlcv: np.ndarray) -> np.ndarray:
    # Extract OHLCV columns
    o, h, l, c, v = ohlcv[:, 0], ohlcv[:, 1], ohlcv[:, 2], ohlcv[:, 3], ohlcv[:, 4]

    # Calculate returns and spread
    ret = np.diff(c, prepend=c[0]) / (c + 1e-8)
    spread = (h - l) / (c + 1e-8)

    # Aggregate features
    features = [
        # Returns statistics
        np.mean(ret), np.std(ret), np.max(ret), np.min(ret), np.median(ret),
        # Spread statistics
        np.mean(spread), np.std(spread), np.max(spread), np.min(spread), np.median(spread),
        # Rolling window features (5, 10, 20)
        # ... (rolling stats for returns and spread)
        # Volume statistics
        np.mean(v), np.std(v), np.max(v), np.min(v), np.median(v)
    ]

    # Pad or truncate to exactly 80 features
    return np.array(features[:80], dtype=np.float32)
```

### 5.4 ML Models

#### 5.4.1 ScorerMLP (Trade Scoring)

**Purpose**: Score trading opportunities based on 80 engineered features

**Architecture**:
```
Input Layer:  80 features
    ↓
Hidden Layer: 128 neurons (ReLU)
    ↓
Output Layer: 1 logit
    ↓
Sigmoid Activation → Probability (0.0 to 1.0)
```

**Training**:
- Loss Function: BCEWithLogitsLoss (binary classification)
- Optimizer: Adam
- Learning Rate: 1e-3
- Batch Size: 256
- Epochs: Configurable (default: 5)

**Usage**:
- Real-time inference during trading
- Input: 80 features from feature pipeline
- Output: Probability score for trade opportunity

#### 5.4.2 TSMixer (Time Series Forecasting)

**Purpose**: Forecast future price movements

**Architecture**:
```
Input: Time series tensor [batch, length, channels]
    ↓
TimeMixMLP: Mixes across time dimension
    ↓
FeatureMixMLP: Mixes across feature dimension
    ↓
Residual Connection
    ↓
(Repeat for N blocks)
    ↓
Projection Layer → Forecast horizon
```

**Components**:
- **TimeMixMLP**: Processes temporal patterns
- **FeatureMixMLP**: Processes feature relationships
- **Blocks**: Configurable (default: 2)
- **Horizon**: Forecast steps ahead (default: 10)

**Usage**:
- Price prediction for next N periods
- Input: Historical OHLCV sequences
- Output: Forecasted prices

#### 5.4.3 Neural Network Architecture Strategy

**Core Philosophy**: Use lightweight, fast neural networks for scoring and forecasting. Avoid heavy, slow models that don't generalize well on financial data.

**✅ Models We WILL Use**:

1. **Lightweight MLP Scorer (Primary Predictor)**
   - **Architecture**: Small 2-layer MLP (80 → 128 → 1)
   - **Why**: Fast inference (<1ms), good accuracy, simple training
   - **Use Case**: Main trading signal scoring
   - **Integration**: Works perfectly with FAISS/Qdrant results
   - **Research Backing**: Small MLPs often outperform LSTMs, CNNs, and Transformers on market microstructure data

2. **TSMixer (Time Series Forecasting)**
   - **Purpose**: Multi-step ahead price/volatility forecasting
   - **Use Cases**:
     - Trend continuation prediction (next 5-10 minutes)
     - Volatility expansion/compression forecasting
     - Consolidation breakout prediction
   - **Why**: Excellent for multivariate time series, faster than Transformers

3. **Optional: GRU/LSTM (Sequence Modeling)**
   - **Purpose**: Short-term sequential dependencies
   - **Use Cases**: Intra-window temporal patterns, regime detection
   - **When**: Only if sequential logic is needed beyond TSMixer

4. **Sentence-Transformers (Embeddings)**
   - **Purpose**: Convert numeric features to high-quality vector embeddings
   - **Use Cases**: Regime identification, pattern similarity search
   - **Integration**: Feeds into FAISS/Qdrant for similarity search

**❌ Models We WILL NOT Use**:

1. **CNNs on Chart Images**
   - **Why**: Low accuracy, requires large datasets, slow inference, poor generalization
   - **Alternative**: Use numeric OHLCV data directly with mathematical algorithms

2. **Heavy Transformer Models (for Prediction)**
   - **Why**: Slow, difficult to tune, often underperform simple models, require huge datasets
   - **Research**: Many Transformer models underperform linear models in forecasting tasks

3. **Large Autoregressive Models**
   - **Why**: High latency, overfitting, not suitable for real-time trading

4. **Diffusion Models**
   - **Why**: Too slow for real-time inference

**LLMs Usage (Clarification)**:
- **NOT for prediction**: LLMs do not forecast markets
- **YES for agent reasoning**:
  - Summarizing market conditions
  - Explaining trades
  - Decision-tree reasoning
  - Scenario planning
  - Natural language interface
  - Querying vector memory (Qdrant)

**Final Neural Stack Recommendation**:

```
Feature Extraction (OHLCV → 80 features)
    ↓
Sentence-Transformers (Embeddings for FAISS/Qdrant)
    ↓
FAISS (HOT) + Qdrant (WARM/COLD) → Similar Patterns
    ↓
Tiny MLP Scorer (Main Predictor) ← Primary Signal
    ↓
Optional: TSMixer (Forecasting Head)
    ↓
Agent Reasoner (LLM for explanation, not prediction)
```

**Why This Architecture Works**:
- ✅ Uses similarity search (FAISS/Qdrant) - extremely powerful
- ✅ Uses feature engineering - robust under regime shifts
- ✅ Uses tiny MLP scorer - stable, fast, interpretable
- ✅ Adds TSMixer forecasting - cutting-edge multivariate DL
- ✅ Uses LLM only for reasoning - not prediction
- ✅ Avoids heavy, unreliable models (CNN/Transformers)
- ✅ Perfect for retail trading environment
- ✅ Portable to any machine via Docker

### 5.5 Data Storage Layer

#### 5.5.1 PostgreSQL 17

**Purpose**: Transactional data storage

**Schema** (Planned):
```sql
-- Instruments & Metadata
CREATE TABLE instruments (
  symbol TEXT PRIMARY KEY,
  exch   TEXT NOT NULL,
  lot    INT,
  sector TEXT,
  active BOOLEAN DEFAULT TRUE
);

-- Orders
CREATE TABLE orders (
  id BIGSERIAL PRIMARY KEY,
  algo_id TEXT NOT NULL,  -- SEBI compliance
  symbol TEXT NOT NULL REFERENCES instruments(symbol),
  side   TEXT CHECK (side IN ('BUY','SELL')),
  qty    INT NOT NULL,
  type   TEXT,
  price  NUMERIC,
  status TEXT,
  ts_created TIMESTAMPTZ DEFAULT now(),
  ts_updated TIMESTAMPTZ
);

-- Trades
CREATE TABLE trades (
  id BIGSERIAL PRIMARY KEY,
  order_id BIGINT REFERENCES orders(id),
  symbol TEXT NOT NULL,
  fill_qty INT,
  fill_price NUMERIC,
  ts TIMESTAMPTZ DEFAULT now()
);

-- Audit Trail (SEBI Compliance)
CREATE TABLE audit_logs (
  id BIGSERIAL PRIMARY KEY,
  algo_id TEXT,
  actor   TEXT,  -- 'GUI' | 'OMS' | 'AGENT'
  action  TEXT,
  payload JSONB,
  ts TIMESTAMPTZ DEFAULT now()
);

-- Users and Authentication
CREATE TABLE users (
  id BIGSERIAL PRIMARY KEY,
  username TEXT UNIQUE,
  email TEXT,
  encrypted_password TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Portfolio
CREATE TABLE positions (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT REFERENCES users(id),
  symbol TEXT NOT NULL,
  quantity INT,
  avg_price NUMERIC,
  current_value NUMERIC
);

-- Market Data Cache
CREATE TABLE market_data (
  id BIGSERIAL PRIMARY KEY,
  symbol TEXT NOT NULL,
  timestamp TIMESTAMPTZ,
  open NUMERIC,
  high NUMERIC,
  low NUMERIC,
  close NUMERIC,
  volume BIGINT
);
```

**Connection**:
- Host: `postgres` (Docker network) or `localhost` (host)
- Port: `5432`
- Database: `trade_db`
- User: `trade_user`
- Password: From Docker secrets

**Why PostgreSQL 17 (Not 16)**:

PostgreSQL 17 (released September 26, 2024) offers significant improvements over PostgreSQL 16:

1. **Vacuum Overhaul**: New vacuum memory structure, using 20x less memory, meaning faster table cleanup
2. **Improved Write Throughput**: WAL writer improvements allow up to 2x higher write throughput under high concurrency
3. **Streaming I/O**: Sequential scans and ANALYZE are faster
4. **JSON Enhancements**: Adds SQL/JSON JSON_TABLE, JSON_EXISTS, JSON_VALUE, JSON_QUERY for advanced JSON processing
5. **Indexing Improvements**: "IN (...)" clause performance improved for B-Tree indexes; BRIN indexes can be built in parallel
6. **Longer Support Lifecycle**: 5 years from 2024 → 2029 (vs PG16: 2023 → 2028)

**Stability**: Both PG16 and PG17 are stable. Starting a new system in 2025 → PG17 is the strategic choice for maximum lifespan.

#### 5.5.2 Qdrant (Vector Database)

**Purpose**: Persistent storage of vector embeddings for historical pattern matching

**Collections** (Planned):
- **market_patterns**: Historical market patterns as embeddings
- **trade_contexts**: Contextual information about past trades
- **feature_embeddings**: Embeddings of feature vectors

**Usage**:
- Store embeddings of historical market conditions
- Similarity search for pattern matching
- Context retrieval for agentic decision-making

**Integration**:
- URL: `http://qdrant:6333` (Docker network)
- Client: `qdrant-client` Python library

#### 5.5.3 FAISS (In-Memory Hot Index)

**Purpose**: Ultra-fast approximate nearest neighbor search for intraday queries

**Usage**:
- Hot cache for frequently accessed patterns
- Sub-millisecond similarity search
- Synced periodically with Qdrant (warm/cold tier)

**Architecture**:
- **Hot Tier**: FAISS (in-memory, <1ms latency)
- **Warm Tier**: Qdrant (persistent, <10ms latency)
- **Cold Tier**: PostgreSQL (archived patterns, <100ms latency)

**Sizing Guidance**:
- **Embeddings per day**: ~80-90 per symbol per trading day (5-minute windows)
- **10-year total**: 100 symbols × 80 windows/day × 250 days/year × 10 years ≈ 20 million windows
- **FAISS HOT capacity**: Last 1-3 days = 100 symbols × 80 windows/day × 3 days ≈ 24,000 vectors (trivial for FAISS)
- **Qdrant capacity**: Can handle tens of millions of points on single node with HNSW + payload filters
- **At scale**: If growth reaches hundreds of millions → multi-node Qdrant, shard by time/symbol, add quantization

### 5.6 Vector Architecture (Hot/Warm/Cold Tiers)

**Purpose**: Multi-tier vector storage architecture for optimal performance and cost

**Tier Architecture**:

```
┌─────────────────────────────────────────────────────────┐
│                    HOT TIER (FAISS)                      │
│  - In-memory index                                       │
│  - Latency: <1ms                                         │
│  - Capacity: Current trading session data               │
│  - Use Case: Real-time intraday pattern matching        │
│  - Sync: Every 5 minutes to Warm tier                   │
└─────────────────────────────────────────────────────────┘
                        ↓ (Periodic sync)
┌─────────────────────────────────────────────────────────┐
│                   WARM TIER (Qdrant)                     │
│  - Persistent vector database                           │
│  - Latency: <10ms                                        │
│  - Capacity: Last 30-90 days of patterns                │
│  - Use Case: Recent historical pattern matching         │
│  - Sync: Daily to Cold tier                             │
└─────────────────────────────────────────────────────────┘
                        ↓ (Daily archive)
┌─────────────────────────────────────────────────────────┐
│                   COLD TIER (PostgreSQL)                  │
│  - Relational storage with JSONB vectors                 │
│  - Latency: <100ms                                       │
│  - Capacity: All historical data                         │
│  - Use Case: Long-term pattern analysis                 │
│  - Backup: Automated daily backups                     │
└─────────────────────────────────────────────────────────┘
```

**Data Flow Between Tiers**:

1. **Real-time Ingestion**:
   - Tick stream → Feature windows (rolling 1m/5m/15m)
   - Embed windows → Push to FAISS HOT and Qdrant WARM simultaneously
   - Archive payload metadata into PostgreSQL (for analysis/audit)

2. **Daily EOD Process**:
   - Consolidate day's windows
   - Compact Qdrant segments
   - Snapshot the collection
   - Roll FAISS window forward (drop oldest day, add newest)

3. **Tier Synchronization**:
   - **Hot → Warm**: Real-time patterns from current session synced every 5 minutes
   - **Warm → Cold**: Daily archival of patterns older than 90 days
   - **Cold → Warm**: On-demand retrieval for backtesting and analysis
   - **Warm → Hot**: Pre-load frequently accessed patterns at session start

**Retention & Lifecycle**:
- **HOT FAISS**: Keep last N days (configurable, default 1-3 days)
- **WARM Qdrant**: Keep last 30-90 days of patterns
- **COLD Qdrant**: Keep all years, partition by year/quarter collections if needed
- **Optional**: Quantization (int8) on Qdrant for older years to reduce RAM/SSD usage

**Performance Tactics**:
- **Metadata pre-filters**: Always filter by symbol, date range, regime to reduce search set before ANN
- **Batch inserts**: Accumulate embeddings and batch into Qdrant (better segment layout)
- **Quantization**: Use scalar quantization in Qdrant for older years (cold data)
- **Compaction**: Regular Qdrant segment compaction after bulk EOD ingestion
- **Snapshots**: Periodic snapshots for restore/failover
- **Sharding**: If single collection grows huge, shard by year or symbol group

**Vector Dimensions**:
- **Market Pattern Embeddings**: 384 dimensions (sentence-transformers)
- **Feature Vector Embeddings**: 80 dimensions (direct feature vectors)
- **Trade Context Embeddings**: 512 dimensions (comprehensive context)

**Collections in Qdrant**:
- `regime_windows`: Feature window vectors (256-512 dims, dot/cosine distance)
- `news_docs`: News/document embeddings (768 dims, cosine distance, optional quantization)
- `signal_outcomes`: Trade outcome labels (optional, for backtesting)

**Qdrant Collection Configuration Example**:
```json
{
  "vectors": { "size": 256, "distance": "Dot" },
  "hnsw_config": { "m": 32, "ef_construct": 128 },
  "optimizers_config": { "default_segment_number": 4 },
  "quantization_config": {
    "scalar": { "type": "int8", "always_ram": false }
  }
}
```

**Payload Schema (Qdrant)**:
```json
{
  "symbol": "NSE:RELIANCE",
  "date": "2022-05-12",
  "window": "5m",
  "regime": "range-bound",
  "volatility": 0.018,
  "features": { "imbalance": 0.12, "spread": 0.03 },
  "source": "tick_features_v3",
  "ttw": 300,
  "label": "win"
}
```

**Query Pattern (Qdrant)**:
- Filter: `symbol == 'NSE:TCS' AND date BETWEEN '2024-01-01' AND '2024-12-31' AND regime IN ['trending', 'volatile']`
- Vector: Nearest neighbors over filtered subset
- Limit: Top-k 100-500, then rerank locally if needed

**FAISS Index Types**:
- **Hot Tier**: IndexIVFPQ or IndexHNSW depending on embedding dimension
- **Configuration**:
  - IVFPQ: nlist=1024 (coarse cells), m=16 (PQ sub-vectors)
  - HNSW: m=32, ef_construct=128, ef_search=64
- **Refresh**: Hourly or when universe changes
- **Capacity**: Handles millions of vectors efficiently

### 5.7 Broker Integration

#### 5.7.1 m.Stock Type-A (REST API)

**Purpose**: Order placement and account management

**Base URL**: `https://api.mstock.trade` (versioned, JSON)

**Authentication**:
- **Format**: `Authorization: token API_KEY:ACCESS_TOKEN`
- **Headers**: `X-Mirae-Version: 1`
- **Token Validity**: ACCESS_TOKEN valid until midnight (daily rotation)
- **API Key**: Longer validity, store securely
- **Unified Auth**: One daily ACCESS_TOKEN used for both REST and WebSocket
- **TOTP vs SMS**: Account-wide setting (once enabled TOTP, no SMS)

**Rate Limits**:
- **Orders**: ~30 req/sec, 250/min, 1000/hour
- **Data/Quote APIs**: Separate ceilings
- **Implementation**: Client-side throttles + exponential backoff

**Key Endpoints**:
```
POST   /auth/token          # Get access token
POST   /orders              # Place order
GET    /orders/{id}         # Get order status
DELETE /orders/{id}         # Cancel order
GET    /account             # Account details
GET    /positions           # Current positions
GET    /history             # Order history
```

**SEBI Compliance**:
- **Algo ID**: Tagged on every order (required)
- **Static IP**: Broker-side configuration required
- **Audit Trail**: Full event chain logging

**SDK**: `mstock-tradingapi-a` (from GitHub)

**Token Lifecycle**:
- Daily token refresh daemon (pre-midnight renew)
- Smooth WS/REST rotation
- Respect BOD/EOD windows in scheduling
- Re-login WS + resubscribe batches
- Update REST header token
- Target: Token rotation with ≤3s WS gap

#### 5.7.2 m.Stock Type-B (WebSocket)

**Purpose**: Real-time market data streaming

**WebSocket URL**: `wss://ws.mstock.trade?API_KEY=...&ACCESS_TOKEN=...`

**Connection Flow**:
1. Connect with API_KEY + ACCESS_TOKEN in URL
2. Send `LOGIN:<jwt>` immediately after connection
3. Wait for LOGIN acknowledgment
4. Subscribe to symbols using documented JSON actions

**Protocol**: Binary (efficient for high-frequency data)

**Packet Structure**:
- **Header**: packet_count, packet_size
- **Quote Packet**: 379-byte fixed-size binary frame
- **Fields**: mode, exchange, token, seq, ts_exchange, LTP, volumes, depth

**Subscription Modes**:
- **LTP**: Last traded price only
- **Quote**: Bid/ask with depth
- **Snap Quote (Mode 3)**: Full snapshot with depth (recommended)

**Message Types**:
- Market data ticks
- Order book updates
- Trade executions
- Subscription confirmations
- Order status updates (via WS order channel)

**Features**:
- Binary protocol for efficiency
- Subscription to multiple symbols
- Real-time price updates (tick-by-tick)
- Order book updates
- Trade execution notifications

**Implementation Requirements**:
- WebSocket client in backend
- Binary message parser (offset-based parsing)
- Subscription batcher for multiple symbols (respect quote/data ceilings)
- Automatic reconnection on disconnect
- Heartbeat mechanism
- Rate-limit-aware batching

**SDK**: `mstock-tradingapi-b` (from GitHub)

**Testing**:
- Unit tests for offsets/endian
- Regression tests with canned frames
- Verify no WS disconnects on batch subscriptions

---

## 6. Data Flow & Processing

### 6.1 Real-Time Ingestion Pipeline

**Tick Stream Processing**:

```
m.Stock Type-B WebSocket
    ↓
Binary Packet (379 bytes)
    ↓
Parser (offset-based)
    ↓
Normalized Tick Event
    ↓
    ├─────────────────┐
    │                 │
    ▼                 ▼
Feature Windows    PostgreSQL
(1m/5m/15m)       (Cache)
    ↓
Embeddings
(sentence-transformers)
    ↓
    ├─────────────────┐
    │                 │
    ▼                 ▼
FAISS HOT         Qdrant WARM
(in-memory)       (persistent)
```

**Feature Window Generation**:
- Rolling windows: 1-minute, 5-minute, 15-minute
- Compute features: imbalance, spread, volatility, microstructure
- Embed each window → vector
- Push simultaneously to FAISS (HOT) and Qdrant (WARM)

**Daily EOD Process**:
- Consolidate day's windows
- Compact Qdrant segments
- Snapshot collections
- Roll FAISS window forward (drop oldest day, add newest)

### 6.2 Market Data Flow

**Event Frame (Tick) → Internal Bus**:

```json
{
  "ts_exchange": 1734335400000,
  "symbol": "NSE:TCS",
  "mode": "SNAP_QUOTE",
  "ltp": 4215.75,
  "bid": 4215.60,
  "ask": 4215.90,
  "bid_qty": 600,
  "ask_qty": 450,
  "volume": 128940,
  "depth": [
    {"bid": 4215.6, "qty": 300},
    {"bid": 4215.5, "qty": 200}
  ]
}
```

**Signal Output (Intraday)**:

```json
{
  "ts": 1734335400500,
  "symbol": "NSE:TCS",
  "horizon": "intraday",
  "dir": "BUY",
  "confidence": 0.78,
  "price": 4215.80,
  "ttl_ms": 15000,
  "explain": {
    "features": {"imbalance": 0.35, "spd": 0.30, "volBurst": true},
    "neighbors": [{"id":"regime_2024_10_21", "sim":0.92}]
  }
}
```

**Order Request (to OMS)**:

```json
{
  "algo_id": "ALGO-PRT-001",
  "symbol": "NSE:TCS",
  "side": "BUY",
  "qty": 10,
  "type": "MARKET",
  "product": "MIS",
  "ts_client": 1734335400600
}
```

**Order Update (WS message to GUI)**:

```json
{
  "type": "order_update",
  "data": {
    "order_id": 987654321,
    "symbol": "NSE:TCS",
    "status": "FILLED",
    "filled_qty": 10,
    "avg_price": 4215.85,
    "ts": 1734335412000
  }
}
```

```
┌─────────────┐
│  m.Stock    │
│  Type-B WS  │
└──────┬──────┘
       │ Binary WebSocket Stream
       │ (Real-time ticks)
       ▼
┌─────────────────────┐
│  WebSocket Parser   │
│  (Backend Service)   │
└──────┬──────────────┘
       │
       ├─────────────────┐
       │                 │
       ▼                 ▼
┌──────────────┐  ┌──────────────┐
│  Feature     │  │  PostgreSQL  │
│  Engineering │  │  (Cache)     │
│  Pipeline    │  └──────────────┘
└──────┬───────┘
       │ 80 Features
       ▼
┌──────────────┐
│  ML Scorer   │
│  (ScorerMLP) │
└──────┬───────┘
       │ Probability Score
       ▼
┌──────────────┐
│  Decision    │
│  Engine      │
│  (Planned)   │
└──────┬───────┘
       │
       ├─────────────────┐
       │                 │
       ▼                 ▼
┌──────────────┐  ┌──────────────┐
│  Qt6 GUI     │  │  Order       │
│  (Display)   │  │  Execution   │
└──────────────┘  └──────────────┘
```

### 6.3 Order Execution Flow

```
┌─────────────┐
│  Qt6 GUI    │
│  (User)     │
└──────┬──────┘
       │ Order Request
       │ (symbol, side, quantity, price)
       ▼
┌─────────────────────┐
│  FastAPI Backend     │
│  /orders endpoint    │
└──────┬──────────────┘
       │
       ├─────────────────┐
       │                 │
       ▼                 ▼
┌──────────────┐  ┌──────────────┐
│  Risk        │  │  ML Score     │
│  Check       │  │  Validation   │
│  (Planned)   │  └──────────────┘
└──────┬───────┘
       │ Approved
       ▼
┌──────────────┐
│  m.Stock      │
│  Type-A REST  │
│  /orders      │
└──────┬───────┘
       │ Order Placed
       ▼
┌──────────────┐
│  PostgreSQL  │
│  (Log Order) │
└──────┬───────┘
       │
       ▼
┌──────────────┐
│  Status      │
│  Update      │
│  (WebSocket) │
└──────────────┘
```

### 6.4 ML Inference Flow

```
┌─────────────┐
│  Market Data │
│  (OHLCV)     │
└──────┬───────┘
       │
       ▼
┌─────────────────────┐
│  Feature Pipeline   │
│  make_80_features() │
└──────┬──────────────┘
       │ 80-Dimensional Vector
       ▼
┌─────────────────────┐
│  ScorerMLP Model    │
│  (PyTorch)          │
│  - Load from disk   │
│  - Forward pass     │
│  - Sigmoid          │
└──────┬──────────────┘
       │ Probability (0.0-1.0)
       ▼
┌─────────────────────┐
│  Decision Logic     │
│  (Planned)          │
│  - Threshold check  │
│  - Risk assessment  │
│  - Context retrieval│
└──────┬──────────────┘
       │
       ▼
┌─────────────┐
│  Action     │
│  (Order/No) │
└─────────────┘
```

### 6.5 Agentic Prediction Workflow (No LangChain)

**Router → Worker → Evaluator Pattern**:

```
┌─────────────┐
│   Router     │
│ - Decides    │
│   horizon    │
│   (intraday/ │
│   swing)     │
│ - Picks      │
│   feature    │
│   sets       │
│ - Filter     │
│   template   │
└──────┬───────┘
       │
       ▼
┌─────────────┐
│   Worker     │
│ - Query      │
│   FAISS      │
│   (intraday) │
│ - Query      │
│   Qdrant     │
│   (historical│
│   with       │
│   filters)   │
│ - Fuse       │
│   results    │
│ - Compute    │
│   consensus  │
│   similarity │
│ - Optionally │
│   call LLM   │
│   (direct    │
│   API) for   │
│   context    │
└──────┬───────┘
       │
       ▼
┌─────────────┐
│  Evaluator  │
│ - Validate  │
│   thresholds│
│   (similarity│
│   volatility│
│   spread)   │
│ - Risk      │
│   checks    │
│   (exposure │
│   cooldown) │
│ - Emit      │
│   signal +  │
│   confidence│
└─────────────┘
```

**Intraday Loops**: Shallow (limited steps) to keep latency low (<100ms p95)
**Off-Session Scans**: Deeper loops for comprehensive analysis

### 6.6 Vector Search Flow (Planned)

```
┌─────────────┐
│  Current    │
│  Market     │
│  Condition  │
└──────┬──────┘
       │
       ▼
┌─────────────────────┐
│  Generate Embedding │
│  (sentence-         │
│   transformers)     │
└──────┬──────────────┘
       │ Vector Embedding
       │
       ├─────────────────┐
       │                 │
       ▼                 ▼
┌──────────────┐  ┌──────────────┐
│  FAISS       │  │  Qdrant      │
│  (Hot)       │  │  (Warm)      │
│  <1ms        │  │  <10ms       │
└──────┬───────┘  └──────┬───────┘
       │                 │
       └────────┬────────┘
                │ Similar Patterns
                ▼
┌─────────────────────┐
│  Context Retrieval  │
│  - Historical trades │
│  - Outcomes          │
│  - Patterns          │
└──────┬──────────────┘
       │
       ▼
┌─────────────┐
│  Agentic    │
│  Decision   │
└─────────────┘
```

---

## 7. Integrations

### 7.1 m.Stock Broker APIs

#### 7.1.1 Type-A REST API

**Base URL**: `https://api.mstock.com/v1` (example)

**Authentication**:
- OAuth 2.0 Client Credentials flow
- Access token with expiration
- Refresh token mechanism
- Token stored securely (Docker secrets)

**Key Endpoints**:
```
POST   /auth/token          # Get access token
POST   /orders              # Place order
GET    /orders/{id}         # Get order status
DELETE /orders/{id}         # Cancel order
GET    /account             # Account details
GET    /positions           # Current positions
GET    /history             # Order history
```

**Integration Points**:
- Order placement service
- Account management
- Position tracking
- Order status monitoring

#### 7.1.2 Type-B WebSocket API

**WebSocket URL**: `wss://stream.mstock.com/v1` (example)

**Protocol**: Binary (efficient for high-frequency data)

**Message Types**:
- Market data ticks
- Order book updates
- Trade executions
- Subscription confirmations

**Subscription Model**:
- Subscribe to multiple symbols
- Batched subscription requests
- Automatic reconnection
- Heartbeat mechanism

**Integration Points**:
- Real-time market data feed
- Live price updates
- Order execution notifications

### 7.2 Database Integrations

#### 7.2.1 PostgreSQL Integration

**Driver**: `psycopg` (binary, async-capable)

**ORM**: SQLAlchemy 2.0

**Migrations**: Alembic

**Connection Pooling**: Built-in SQLAlchemy pool

**Usage**:
- Order persistence
- Transaction logging
- User account management
- Portfolio tracking

#### 7.2.2 Qdrant Integration

**Client**: `qdrant-client` Python library

**Connection**: HTTP API (`http://qdrant:6333`)

**Operations**:
- Create collections
- Insert vectors
- Search similar vectors
- Update/delete vectors

**Usage**:
- Store historical pattern embeddings
- Similarity search for context
- Warm/cold tier storage

#### 7.2.3 FAISS Integration

**Library**: `faiss-cpu` (CPU-optimized)

**Operations**:
- Build index from vectors
- Add vectors to index
- Search nearest neighbors
- Save/load index to disk

**Usage**:
- Hot tier for intraday queries
- Sub-millisecond similarity search
- In-memory caching

### 7.3 ML Model Integration

#### 7.3.1 PyTorch Models

**Framework**: PyTorch 2.2.1 (CPU)

**Model Loading**:
- Load from `.pt` files
- State dict loading
- Model evaluation mode
- CPU inference (GPU optional)

**Inference**:
- Batch processing support
- No gradient computation (inference mode)
- Tensor operations optimized

**Model Storage**:
- `models/scorer.pt` - Pre-trained MLP scorer
- Versioned model files
- Model metadata tracking

---

## 8. Technology Stack

### 8.1 Frontend

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| GUI Framework | Qt6 | 6.10+ | Native desktop UI |
| Language | C++ | C++17+ | GUI implementation |
| Build System | CMake | Latest | Build configuration |
| Build Tool | Ninja | Latest | Fast builds |

### 8.2 Backend

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| Web Framework | FastAPI | 0.115.0 | REST API server |
| ASGI Server | Uvicorn | 0.32.0 | Async server |
| Language | Python | 3.11+ | Backend logic |
| HTTP Client | httpx | 0.27.2 | Async HTTP requests |
| Data Validation | Pydantic | 2.9.2 | Request/response models |

### 8.3 Machine Learning

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| ML Framework | PyTorch | 2.2.1 | Neural networks (optional) |
| Data Processing | NumPy | 2.0.0 | Numerical operations |
| Data Analysis | Pandas | 2.3.3 | Data manipulation |
| ML Utilities | scikit-learn | 1.8.0 | ML tools |
| Embeddings | sentence-transformers | 3.0.1 | Vector embeddings |
| GPU Support | Nvidia GPUs | Optional | Tensor operations (same architecture as MRI imaging) |

**Note on GPU Usage**:
- Same Nvidia GPU architectures used in MRI imaging/medical deep learning are ideal for trading ML workloads
- GPUs excel at tensor math operations (embedding generation, FAISS similarity, vector search)
- **However**: We do NOT train models on raw chart images
- Instead: Extract numeric features (OHLCV, microstructure) → feed into FAISS/Qdrant/optional neural networks
- This approach is faster, more stable, and more interpretable than image-based chart CNNs

### 8.4 Data Storage

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| Relational DB | PostgreSQL | 17 | Transactional data |
| Vector DB | Qdrant | Latest | Vector storage |
| Vector Search | FAISS | 1.9.0 | Fast ANN search |
| DB Driver | psycopg | 3.2.3 | PostgreSQL client |
| ORM | SQLAlchemy | 2.0.45 | Database ORM |
| Migrations | Alembic | 1.14.0 | Schema migrations |

### 8.5 Infrastructure

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| Containerization | Docker | Latest | Application containers |
| Orchestration | Docker Compose | Latest | Multi-container setup |
| Dependency Mgmt | Poetry | Latest | Python dependencies |
| Secrets | Docker Secrets | - | Secure credential storage |

### 8.6 Security

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| Encryption | cryptography | 43.0.3 | Application-level encryption |
| Secrets | Docker Secrets | - | Password management |
| Environment | python-dotenv | 1.2.1 | Environment variables |

### 8.7 Development Tools

| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| Testing | pytest | 8.3.5 | Unit/integration tests |
| Linting | ruff | 0.6.9 | Code linting/formatting |
| Type Checking | mypy | 1.11.2 | Static type checking |
| Logging | loguru | 0.7.2 | Structured logging |
| Observability | OpenTelemetry | 1.27.0 | Tracing/monitoring |

---

## 9. Implementation Flow

### 9.1 Phase 1: Core Infrastructure ✅

**Status**: Completed

**Components**:
- [x] Project structure and dependency management
- [x] Docker Compose stack (Postgres, Qdrant, pgAdmin)
- [x] FastAPI backend with health endpoints
- [x] ML pipeline foundation (MLP scorer, TSMixer)
- [x] Feature engineering pipeline (80 features)

**Deliverables**:
- Working FastAPI server
- ML scoring endpoint (`/ml/score`)
- Docker services running
- Feature extraction from OHLCV

**Code Deliverables**:
- Qt6 GUI (C++ binary)
- Python backend (FastAPI)
- WS/REST clients (m.Stock Type-A/Type-B)
- OMS/Risk modules
- Features/signals pipeline
- Qdrant/FAISS utilities
- Health checks

**Infrastructure Deliverables**:
- Docker Compose (Postgres/Qdrant/pgAdmin)
- `.env` & secrets management
- Backup scripts

**Documentation Deliverables**:
- Unified authentication guide
- SEBI compliance checklist
- Operator runbook
- Module READMEs

**Test Deliverables**:
- Parser offset tests
- Rate budget verification
- Features/signals accuracy tests
- Health/fail-safe tests

**Release Artifacts**:
- v1.0.0 tag
- Database dumps
- Qdrant exports
- Parquet snapshots

### 9.1.1 Detailed 28-Day Development Timeline

> **📋 For detailed day-by-day tasks with checkboxes and progress tracking, see:** [`docs/Day_By_Day_Development_Plan.md`](../docs/Day_By_Day_Development_Plan.md)

**Week 1 — Foundation & Connectivity (Days 1–7)**

**Day 1 — Environment & Bootstrap**
- Install Qt6 (Widgets/WebSockets), CMake, Python 3.11+, Docker
- Extract starter repo; `docker compose up -d` → Postgres/Qdrant/pgAdmin
- Create `.env` (API_KEY, ACCESS_TOKEN, ALGO_ID, rate limits)
- **Acceptance**: Containers healthy, pgAdmin connects; `.env` validated

**Day 2 — Backend WS (Type-B)**
- Connect `wss://ws.mstock.trade?API_KEY=...&ACCESS_TOKEN=...`
- Send `LOGIN:<jwt>`
- Subscribe Snap Quote (mode = 3)
- Implement binary parser → Tick dicts (LTP, depth)
- **Acceptance**: WS connected → LOGIN ack → parsed ticks for chosen tokens

**Day 3 — Backend → GUI Bridge**
- Expose `/ws/gui` from backend
- Build Qt6 client to consume ticks
- Render LTP
- **Acceptance**: Live LTP updates in Qt window for ≥30 minutes without crash

**Day 4 — REST Orders + Rate-gate**
- Implement Type-A REST client with headers and rate gates (~30 req/sec, 250/min, 1000/hour)
- Place paper order via sim route
- Persist audit log
- **Acceptance**: Order placed successfully, audit log created

**Day 5 — DB Schemas & Migrations**
- Finalize PostgreSQL schemas: instruments, orders, trades, audit_logs
- Write Alembic migrations
- Load instrument master (CSV → Postgres)
- **Acceptance**: Migrations clean; data visible in pgAdmin

**Day 6 — GUI Widgets**
- Add DOM ladder (Top-5 depth), Blotter (orders/trades), Status bar (WS status, token TTL)
- Implement delta rendering at 30–60 fps
- Repaint only changed rows
- **Acceptance**: GUI responsive, no UI stalls at 2k ticks/sec

**Day 7 — Token Lifecycle**
- Build daily token refresh daemon (pre-midnight renew, smooth WS/REST rotation)
- Respect BOD/EOD windows in scheduling
- **Acceptance**: Token rotates with ≤3s WS gap; audit trace recorded

**Week 2 — Risk & Execution (Days 8–14)**

**Day 8–9 — OMS & Risk**
- Pre-trade checks: exposure caps, per-symbol limits, cool-downs
- Freeze-qty slicing
- ALGO_ID enforced on every order
- **Acceptance**: Limits/slicing verified; audit shows ALGO_ID

**Day 10 — Order Updates Stream**
- Subscribe m.Stock WS order status
- Normalize statuses
- Update Blotter in realtime
- **Acceptance**: Order status updates appear in GUI in real-time

**Day 11–12 — Feature Engineering**
- Compute microstructure features (imbalance, spread, volatility bursts, liquidity buckets)
- Add in-proc ring buffer or Redis for feature cache
- **Acceptance**: Features computed in <10ms per tick

**Day 13–14 — Signals v1**
- Intraday models (LightGBM/XGBoost) + thresholds, TTL, confidence
- Route signals to OMS when risk permits
- Kill-switch triggers on low confidence or health degradation
- **Acceptance**: Signal→risk→order chain visible in audit; kill-switch toggles correctly

**Week 3 — Vectors & Agentic Workflow (Days 15–21)**

**Day 15–16 — Qdrant**
- Create collections: `news_docs` (size=768, cosine, quantization), `regime_windows` (size=256, dot)
- Ingest embeddings
- Use payload filters (symbol/date/source)
- **Acceptance**: Vector queries <100ms; filters correct; export/import works

**Day 17–18 — FAISS Hot Index**
- Build FAISS in-memory index (IVFPQ/HNSW) for active universe
- Schedule refresh (hourly or on universe change)
- **Acceptance**: Top-k <5ms; refresh <3s; metrics show strong hit ratio

**Day 19–20 — Agentic Chain**
- Implement router → worker → evaluator workflow (shallow loops for intraday)
- Use Qdrant for historical context, FAISS for ultra-fast local similarity
- Compute consensus score with external recommendations
- **Acceptance**: End-to-end latency p95 <100ms; consensus improves precision on backtests

**Day 21 — Compliance Guard**
- Complete SEBI guard: ALGO_ID enforced, static IP documented/configured at broker
- Audit exports (CSV/JSON)
- Build Compliance Dashboard (last 100 orders + trace)
- **Acceptance**: All SEBI requirements met, dashboard functional

**Week 4 — Hardening, Horizons & Docs (Days 22–28)**

**Day 22–23 — Horizons**
- Add short/medium/long horizon modules
- Nightly batch recomputes regimes & embeddings (22:00 IST)
- **Acceptance**: Schedulers run; intraday flows unaffected

**Day 24–25 — Stress & Rate Limits**
- WS subscription batcher (batch tokens to respect quote/data ceilings)
- REST bursts: client-side throttles/backoff
- Test idempotency
- **Acceptance**: No WS disconnects on batch; REST budgets never exceeded

**Day 26 — Fail-safes**
- Health checks (WS, REST, DB, Qdrant, FAISS)
- State machine for LIVE↔PAPER transitions
- Alerts in GUI
- **Acceptance**: Health checks functional, transitions smooth

**Day 27 — Docs & Runbooks**
- Write Unified Authentication doc (one ACCESS_TOKEN for REST & WS; TOTP vs SMS is account-wide)
- SEBI checklist (Algo ID, static IP, audit, rate-limits)
- Operator Runbook (start/stop, rotate tokens, handle BOD/EOD windows)
- **Acceptance**: Documentation complete and tested

**Day 28 — Release**
- End-to-end demo (ticks→signals→orders→blotter→compliance export)
- Tag v1.0.0
- Backup artifacts (Postgres dumps, Qdrant exports, Parquet snapshots)
- **Acceptance**: Full system demo successful, artifacts backed up

### 9.2 Phase 2: Broker Integration (In Progress)

**Status**: Planned

**Components**:
- [ ] m.Stock Type-A REST client implementation
- [ ] m.Stock Type-B WebSocket parser
- [ ] Token refresh daemon
- [ ] WebSocket subscription batcher
- [ ] Order management endpoints

**Implementation Steps**:

1. **Type-A REST Client**
   ```
   a. Install mstock-tradingapi-a SDK
   b. Implement authentication service
   c. Create order placement service
   d. Add order status tracking
   e. Implement account/position endpoints
   ```

2. **Type-B WebSocket Client**
   ```
   a. Install mstock-tradingapi-b SDK
   b. Implement WebSocket connection manager
   c. Create binary message parser
   d. Add subscription management
   e. Implement reconnection logic
   ```

3. **Token Management**
   ```
   a. OAuth 2.0 token acquisition
   b. Token refresh daemon (background task)
   c. Secure token storage
   d. Token expiration handling
   ```

### 9.3 Phase 3: Vector Search & Context

**Status**: Planned

**Components**:
- [ ] Qdrant collection setup and indexing
- [ ] FAISS hot index implementation
- [ ] Vector embedding pipeline (sentence-transformers)
- [ ] Hybrid search (hot/warm/cold tiers)
- [ ] Context retrieval for agentic decisions

**Implementation Steps**:

1. **Qdrant Setup**
   ```
   a. Create collections (market_patterns, trade_contexts)
   b. Define vector dimensions
   c. Implement embedding storage
   d. Add similarity search endpoints
   ```

2. **FAISS Hot Index**
   ```
   a. Initialize FAISS index
   b. Implement vector insertion
   c. Add similarity search
   d. Create sync mechanism with Qdrant
   ```

3. **Embedding Pipeline**
   ```
   a. Integrate sentence-transformers
   b. Create embedding service
   c. Generate embeddings from market data
   d. Store in Qdrant/FAISS
   ```

### 9.4 Phase 4: Qt6 GUI Development

**Status**: Planned

**Components**:
- [ ] Qt6 project structure (CMake/QMake)
- [ ] Main window and navigation
- [ ] Real-time market data visualization
- [ ] Order entry interface
- [ ] Portfolio dashboard
- [ ] WebSocket client integration

**Implementation Steps**:

1. **Project Setup**
   ```
   a. Create CMakeLists.txt
   b. Configure Qt6 modules
   c. Set up build system
   ```

2. **UI Components**
   ```
   a. Main window layout
   b. Market data widgets (charts, tables)
   c. Order entry form
   d. Portfolio view
   ```

3. **Backend Integration**
   ```
   a. HTTP client for REST API
   b. WebSocket client for live updates
   c. Data models and serialization
   ```

### 9.5 Phase 5: ML & Agentic Features

**Status**: Planned

**Components**:
- [ ] Enhanced feature engineering (80+ features)
- [ ] Model training pipeline automation
- [ ] Real-time scoring integration
- [ ] Agentic decision engine
- [ ] Risk management module
- [ ] Backtesting framework

### 9.6 Phase 6: Production Readiness

**Status**: Planned

**Components**:
- [ ] Database schema migrations (Alembic)
- [ ] Authentication & authorization
- [ ] Logging & observability (OpenTelemetry)
- [ ] Error handling & retry logic
- [ ] Performance optimization
- [ ] Security hardening
- [ ] CI/CD pipeline

### 9.7 Phase 7: Advanced Features

**Status**: Planned

**Components**:
- [ ] Multi-strategy support
- [ ] Paper trading mode
- [ ] Historical data backfill
- [ ] Technical indicators library
- [ ] Alert system
- [ ] Reporting & analytics

---

## 10. Design Decisions & Rationale

### 10.1 LangChain Exclusion

**Decision**: The platform does NOT use LangChain framework.

**Rationale**:

1. **Lightweight Architecture**
   - LangChain adds significant overhead for our use case
   - We need direct control over LLM interactions
   - Minimal dependencies reduce complexity

2. **Custom Agentic Logic**
   - Our agentic decisions are trading-specific, not general-purpose
   - Direct integration with sentence-transformers for embeddings
   - Custom context retrieval logic tailored to trading patterns

3. **Performance Requirements**
   - Sub-second latency requirements
   - LangChain's abstraction layer adds latency
   - Direct API calls are more efficient

4. **Dependency Management**
   - Fewer dependencies = easier maintenance
   - Reduced security surface area
   - Faster Docker builds

5. **Flexibility**
   - Custom implementation allows fine-tuning
   - Easy to swap embedding models
   - Direct control over vector search logic

**Alternative Approach**:
- Direct use of `sentence-transformers` for embeddings
- Custom vector search implementation
- Native integration with Qdrant and FAISS
- Lightweight agentic decision engine

### 10.2 No LangChain Architecture

```
┌─────────────────────────────────────────┐
│     Agentic Decision Engine             │
│  (Custom Implementation)                │
└──────────────┬──────────────────────────┘
               │
    ┌──────────┼──────────┐
    │          │          │
    ▼          ▼          ▼
┌─────────┐ ┌─────────┐ ┌─────────┐
│Embedding│ │ Vector  │ │ Context │
│Service  │ │ Search  │ │Retrieval│
│(sentence│ │(Qdrant/ │ │ Engine  │
│transform│ │ FAISS)  │ │         │
│ers)     │ │         │ │         │
└─────────┘ └─────────┘ └─────────┘
```

---

## 11. Security & Compliance

### 11.1 Authentication & Authorization

**Current**: Basic (to be implemented)

**Planned**:
- OAuth 2.0 for m.Stock API
- JWT tokens for user sessions
- Role-based access control (RBAC)
- API key management

### 11.2 Secret Management

**Implementation**: Docker Secrets

**Secrets Stored**:
- PostgreSQL passwords
- API database passwords
- m.Stock API credentials
- Encryption keys

**Storage**:
- Files in `secrets/` directory
- Excluded from version control (`.gitignore`)
- Mounted as Docker secrets in containers

### 11.3 Data Encryption

**Application-Level**:
- `cryptography` library for encryption
- Key generation and rotation
- Encrypted storage of sensitive data

**Transport-Level**:
- HTTPS for REST API
- WSS (WebSocket Secure) for streaming
- TLS/SSL certificates

### 11.4 SEBI 2025 Compliance

**Requirements**:

1. **Algo ID Tagging**
   - Every order must include unique Algo ID
   - Enforced at OMS level
   - Logged in audit trail

2. **Static IP Routing**
   - Broker-side configuration required
   - OMS uses whitelisted IP config
   - Documented in compliance checklist

3. **Full Audit Trail**
   - Log every decision (signal→risk→order)
   - Include payload, timestamps, actor (GUI/OMS/AGENT)
   - Export capability (CSV/JSON)

4. **Rate Limits**
   - Respect broker API limits
   - Client-side throttles
   - Exponential backoff on errors

5. **Broker Accountability**
   - Avoid open, uncontrolled APIs
   - Follow broker guidelines
   - Maintain compliance dashboard

**Compliance Dashboard**:
- Last 100 orders with full trace
- Algo ID verification
- Audit log export
- Static IP status

### 11.5 Security Best Practices

1. **Secrets Management**
   - Never commit secrets to Git
   - Use Docker secrets for production
   - Rotate credentials regularly

2. **API Security**
   - Rate limiting (planned)
   - Input validation (Pydantic)
   - SQL injection prevention (SQLAlchemy ORM)

3. **Network Security**
   - Firewall rules
   - VPN for production (if needed)
   - Network isolation in Docker

---

## 12. Deployment Architecture

### 12.1 Docker Compose Stack

**Services**:

1. **API Service**
   - Image: `trading-platform:latest`
   - Port: `8585`
   - Dependencies: Postgres, Qdrant
   - Health Check: `/health` endpoint

2. **PostgreSQL**
   - Image: `postgres:17`
   - Port: `5432`
   - Volume: `pg_data` (persistent)
   - Health Check: `pg_isready`

3. **Qdrant**
   - Image: `qdrant/qdrant:latest`
   - Port: `6333`
   - Volume: `qdrant_data` (persistent)

4. **pgAdmin**
   - Image: `dpage/pgadmin4:latest`
   - Port: `8081`
   - Purpose: Database administration UI

### 12.2 Deployment Flow

```
┌─────────────────────────────────────────┐
│         Development Environment          │
│  - Local Docker Compose                 │
│  - Poetry for dependencies              │
│  - Hot reload for development           │
└─────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│         Staging Environment             │
│  - Docker Compose on server             │
│  - Integration testing                  │
│  - Performance testing                  │
└─────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│         Production Environment          │
│  - Docker Compose (or Kubernetes)      │
│  - Monitoring & logging                 │
│  - Backup & recovery                    │
└─────────────────────────────────────────┘
```

### 12.3 Environment Configuration

**Development**:
- `.env` file for local configuration
- Docker Compose for services
- Poetry for Python dependencies

**Production**:
- Environment variables from secrets manager
- Docker secrets for passwords
- Health checks and monitoring
- Automated backups

---

## 13. Environment Setup & Configuration

### 13.1 Prerequisites Installation

**Windows 10/11 Requirements**:
- Admin rights
- ~20-30 GB free disk space
- Internet access (for downloads and VS Code marketplace)

**Step-by-Step Setup**:

1. **Git Installation**
   - Download: https://git-scm.com/download/win
   - During install: Add to PATH, bundled OpenSSH, checkout as-is (Unix style), enable Credential Manager
   - Verify: `git --version`

2. **Python 3.11+ Installation**
   - Download: https://www.python.org/downloads/windows/
   - Add Python to PATH
   - Install for all users
   - Verify: `python --version`

3. **Poetry Installation (via pipx)**
   ```powershell
   python -m pip install --upgrade pip
   python -m pip install pipx
   python -m pipx ensurepath
   python -m pipx install poetry
   poetry --version
   ```

4. **Docker Desktop with WSL2**
   - Download: https://www.docker.com/products/docker-desktop/
   - Install WSL2: `wsl --install` → reboot
   - Set default: `wsl --set-default-version 2`
   - Enable WSL integration in Docker Desktop settings
   - Verify: `docker info`, `docker compose version`

5. **Qt6 Installation**
   - Download: https://www.qt.io/download-open-source
   - Select Qt 6.x with Widgets/WebSockets/Network
   - Choose MinGW 64-bit or MSVC toolchain
   - Set environment:
     ```powershell
     $env:QTDIR = "C:\Qt\6.10.1\mingw_64"
     $env:Path += ";C:\Qt\6.10.1\mingw_64;C:\Qt\6.10.1\mingw_64\bin"
     qmake --version
     ```

6. **CMake & Ninja**
   - CMake: https://cmake.org/download/
   - Ninja: `python -m pip install ninja`
   - Verify: `cmake --version`, `ninja --version`

7. **VS Code with Extensions**
   - Download: https://code.visualstudio.com/
   - Required Extensions:
     - Python (ms-python.python)
     - C/C++ (ms-vscode.cpptools)
     - CMake Tools (ms-vscode.cmake-tools)
     - GitHub Copilot (GitHub.copilot)
     - Docker (ms-azuretools.vscode-docker)
     - YAML (redhat.vscode-yaml)

### 13.2 Project Initialization

**Create Project Skeleton**:
```powershell
mkdir trading-platform
cd trading-platform
mkdir docker backend gui scripts requirements docs secrets models
```

**Initialize Git Repository**:
```powershell
git init
git remote add origin https://github.com/agarwal1986-dot/Agentic_MSTOCK_QT6.git
```

**Steps**:

1. **Clone Repository**
   ```powershell
   git clone https://github.com/agarwal1986-dot/Agentic_MSTOCK_QT6.git
   cd Agentic_MSTOCK_QT6
   ```

2. **Create Virtual Environment**
   ```powershell
   python -m venv .venv
   .\.venv\Scripts\activate
   ```

3. **Install Dependencies**
   ```powershell
   poetry install --with api,db,vector,ml,dev
   ```

4. **Configure Environment Variables**
   - Copy `docs/Examples/.env.example.md` to `.env` in project root
   - Update values:
     ```env
     API_PORT=8585
     POSTGRES_DB=trade_db
     POSTGRES_USER=trade_user
     POSTGRES_PORT=5432
     PGADMIN_PORT=8081
     PGADMIN_EMAIL=your-email@example.com
     PGADMIN_PASSWORD=your-password
     ```

5. **Set Up Docker Secrets**
   ```powershell
   # Create secrets directory
   New-Item -ItemType Directory -Force -Path secrets

   # Set PostgreSQL password
   "your-secure-postgres-password" | Out-File -FilePath secrets\postgres_password.txt -Encoding ASCII -NoNewline

   # Set API DB password
   "your-secure-api-password" | Out-File -FilePath secrets\api_db_password.txt -Encoding ASCII -NoNewline
   ```

6. **Export Requirements for Docker**
   ```powershell
   .\scripts\export_requirements_for_docker.ps1
   ```

7. **Start Docker Services**
   ```powershell
   docker compose -f docker/docker-compose.yml up -d
   ```

### 13.3 One-Click Setup (Alternative)

**Driver Script**: `docs/driver.ps1`

**Usage**:
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\docs\driver.ps1
```

**What it does**:
1. Checks Git, Python, pipx, Poetry, Docker
2. Installs Poetry groups (api, db, vector, ml, dev)
3. Exports pip requirements
4. Starts Docker Compose services
5. Displays status and next steps

### 13.4 Docker & PostgreSQL Setup

**Docker Compose Services**:
- **PostgreSQL 17**: Port 5432, persistent volume `pg_data`
- **Qdrant**: Port 6333, persistent volume `qdrant_data`
- **pgAdmin**: Port 8081, web UI for database management
- **API**: Port 8585, FastAPI backend

**PostgreSQL Connection**:
- **Inside Docker**: `postgresql+psycopg://trade_user:password@postgres:5432/trade_db`
- **From Host**: `postgresql+psycopg://trade_user:password@localhost:5432/trade_db`

**pgAdmin Setup**:
1. Open http://localhost:8081
2. Login with credentials from `.env`
3. Add server:
   - Host: `postgres`
   - Port: `5432`
   - Username: `trade_user`
   - Password: (from `secrets/postgres_password.txt`)

**Health Checks**:
```powershell
# API
Invoke-WebRequest -Uri http://localhost:8585/health

# PostgreSQL
docker exec postgres pg_isready -U trade_user

# Qdrant
Invoke-WebRequest -Uri http://localhost:6333/health
```

### 13.5 Environment Check Script

**Create**: `scripts/check_env.ps1`

```powershell
Write-Host "=== ENVIRONMENT CHECK START ==="

# Git
if (git --version) { Write-Host "[OK] Git installed" } else { Write-Host "[FAIL] Git missing" }

# Python
if (python --version) { Write-Host "[OK] Python installed" } else { Write-Host "[FAIL] Python missing" }

# Poetry
if (poetry --version) { Write-Host "[OK] Poetry installed" } else { Write-Host "[FAIL] Poetry missing" }

# Docker
if (docker info --format '{{json .}}' >$null 2>&1) { Write-Host "[OK] Docker running" } else { Write-Host "[FAIL] Docker not running" }

# Containers
$containers = docker ps --format "{{.Names}}"
$expected = "qdrant","postgres","pgadmin"
foreach ($name in $expected) {
  if ($containers -contains $name) { Write-Host "[OK] $name container is running" }
  else { Write-Host "[FAIL] $name container is NOT running" }
}

Write-Host "=== ENVIRONMENT CHECK COMPLETE ==="
```

**Run**: `./scripts/check_env.ps1`

---

## 14. Maintenance & Operations

### 14.1 Regular Maintenance Activities

**Daily**:
- Monitor Docker container health
- Check API health endpoints
- Review error logs
- Verify database connections

**Weekly**:
- Review and rotate encryption keys (if applicable)
- Check disk space usage (Docker volumes)
- Review and clean up old logs
- Verify backup integrity

**Monthly**:
- Update dependencies (Poetry packages)
- Review and update Docker images
- Database schema updates (if needed)
- Security patches and updates

**As Needed**:
- Database password changes
- Encryption key generation and rotation
- Docker updates
- Vector DB updates (HOT/WARM/COLD tier management)
- Database schema definition updates

### 14.2 Maintenance Scripts

**Cleanup Script** (Planned):
- Remove temporary files (NBPS/WS artifacts)
- Clean build artifacts
- Remove old Docker images
- Clean up log files

**Usage**: Run before new builds, releases, or EOD before committing to Git

**Database Maintenance**:
- Regular VACUUM operations (PostgreSQL)
- Index optimization
- Query performance analysis
- Connection pool monitoring

### 14.3 Troubleshooting

**Common Issues**:

1. **Docker Services Not Starting**
   - Check WSL2 is running: `wsl --status`
   - Verify Docker Desktop is using WSL2 backend
   - Check Docker logs: `docker compose logs`

2. **Poetry Not Found**
   - Install via pipx: `pipx install poetry`
   - Restart terminal
   - Verify PATH includes pipx binaries

3. **Database Connection Failures**
   - Verify PostgreSQL container is running: `docker compose ps`
   - Check password in `secrets/postgres_password.txt`
   - Verify connection string in environment variables

4. **ML Model Loading Failures**
   - Check model file exists: `models/scorer.pt`
   - Verify PyTorch is installed
   - Check model path in environment: `SCORER_MODEL_PATH`

5. **Port Conflicts**
   - Check if ports 8585, 5432, 6333, 8081 are in use
   - Change ports in `.env` if needed
   - Update docker-compose.yml accordingly

---

## 15. Future Enhancements

### 15.1 Short-Term (3-6 months)

1. **Complete Broker Integration**
   - Full Type-A REST implementation
   - Type-B WebSocket streaming
   - Order management UI

2. **Vector Search Implementation**
   - Qdrant collections
   - FAISS hot index
   - Context retrieval

3. **Basic Qt6 GUI**
   - Market data visualization
   - Order entry
   - Portfolio view

### 15.2 Medium-Term (6-12 months)

1. **Agentic Decision Engine**
   - Context-aware trading
   - Multi-factor decision making
   - Risk-adjusted scoring

2. **Advanced ML Features**
   - Model retraining pipeline
   - Ensemble models
   - Real-time model updates

3. **Production Hardening**
   - Authentication/authorization
   - Monitoring & alerting
   - Performance optimization

### 15.3 Long-Term (12+ months)

1. **Multi-Strategy Support**
   - Strategy framework
   - Strategy backtesting
   - Strategy performance tracking

2. **Advanced Analytics**
   - Portfolio analytics
   - Risk metrics
   - Performance attribution

3. **Scalability**
   - Horizontal scaling
   - Load balancing
   - Distributed processing

---

## Appendix

### A. Glossary

- **OHLCV**: Open, High, Low, Close, Volume (market data)
- **MLP**: Multi-Layer Perceptron (neural network)
- **ANN**: Approximate Nearest Neighbor (vector search)
- **FAISS**: Facebook AI Similarity Search
- **Qdrant**: Vector database for similarity search
- **Type-A/Type-B**: m.Stock API types (REST vs WebSocket)

### B. References

- **Project Repository**: https://github.com/agarwal1986-dot/Agentic_MSTOCK_QT6
- **m.Stock APIs**: https://github.com/MiraeAsset-mStock/
- **FastAPI Documentation**: https://fastapi.tiangolo.com/
- **Qt6 Documentation**: https://doc.qt.io/qt-6/
- **PyTorch Documentation**: https://pytorch.org/docs/

### C. Document History

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2025-01-27 | Prateek Agarwal | Initial comprehensive solution design document |
| 1.1 | 2025-01-27 | Prateek Agarwal | Added: Vector architecture details (Hot/Warm/Cold tiers), Neural network strategy (MLP/TSMixer, no CNNs), Chart reading approach (mathematical, not image DL), 28-day development timeline, m.Stock integration specifics, SEBI compliance details, PostgreSQL 17 rationale, Agentic workflow patterns, Data contracts/schemas, Environment check scripts |

---

**End of Document**

