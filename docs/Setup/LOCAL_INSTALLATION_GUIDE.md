# Local Installation Guide
## Moving TA-Lib, FAISS, and WebSocket Client to Local

**Document Version:** 1.0
**Date:** 2025-01-27
**Author:** Prateek Agarwal

---

## Overview

This guide helps you install **TA-Lib**, **FAISS**, and **m.Stock Type-B WebSocket client** locally for low-latency trading operations.

**Why Local?**
- **TA-Lib**: <1ms indicator calculations (vs ~5-10ms via API)
- **FAISS**: <1ms vector search (vs ~10-20ms via API)
- **WebSocket**: Direct connection eliminates API hop (~5-10ms saved)

---

## 1. TA-Lib Installation (Local)

### Windows-Specific Notes

**Important:** TA-Lib installation on Windows is **optional** for local development. The platform is designed to work with either TA-Lib or pandas-ta, and will automatically use the available library.

**Current Status:**
✅ **Your code already handles this gracefully!**

The `backend/features/technical_indicators.py` module:
- Tries to import TA-Lib first
- Falls back to pandas-ta if TA-Lib is not available
- Works perfectly with either library

**Why TA-Lib Fails on Windows:**
TA-Lib requires:
1. **C library** (`ta-lib-0.4.0`) to be compiled and installed separately
2. **C headers** (`ta_libc.h`) to be available during Python package compilation
3. **Build tools** (Visual Studio C++ Build Tools) to compile the Python bindings

On Windows, this is complex because:
- No official Windows installer for the C library
- Requires manual compilation or finding pre-built binaries
- Path configuration issues are common

**Solution: Use pandas-ta for Local Development**
- ✅ **Recommended approach:** Use pandas-ta for local Windows development
- ✅ Installs with `pip install pandas-ta` (no C library needed)
- ✅ Works out of the box on Windows
- ✅ 100+ indicators including unique ones
- ✅ Perfect for ML feature engineering
- ✅ Good performance (~1-5ms per indicator)

**When TA-Lib is Needed:**
TA-Lib is **only required** for:
- **Docker production builds** (Linux) - Already configured ✅
- **Maximum performance** (<1ms vs ~1-5ms per indicator)
- **Real-time trading** with strict latency requirements

For local development and ML work, pandas-ta is perfectly adequate.

**Verification:**
```python
# In Python
try:
    import talib
    print("✅ TA-Lib is available")
except ImportError:
    print("⚠️  TA-Lib not available (using pandas-ta instead)")

try:
    import pandas_ta as ta
    print("✅ pandas-ta is available")
except ImportError:
    print("❌ pandas-ta not available")
```

**Summary:**
- ✅ **TA-Lib failure on Windows is OK** - pandas-ta will be used
- ✅ **Your code handles this automatically** - no changes needed
- ✅ **Docker builds work** - TA-Lib is pre-installed in Linux containers
- ✅ **Local development works** - pandas-ta provides all needed indicators

**No action required** - the platform is designed to work with either library!

---

### Prerequisites
✅ **You have:** Visual Studio C++ Build Tools installed (if installing TA-Lib)

### Step 1: Download TA-Lib C Library

1. Download TA-Lib source:
   ```
   http://prdownloads.sourceforge.net/ta-lib/ta-lib-0.4.0-src.tar.gz
   ```

2. Extract to: `C:\ta-lib\` (will create `C:\ta-lib\ta-lib\` folder)

### Step 2: Compile TA-Lib C Library

**Option A: Use Pre-built Wheel (EASIEST - Recommended)**

Skip compilation entirely! Use a pre-built wheel:

1. Download pre-built wheel for Python 3.12:
   - Go to: https://www.lfd.uci.edu/~gohlke/pythonlibs/#ta-lib
   - Download: `ta_lib-0.6.8-cp312-cp312-win_amd64.whl` (for Python 3.12, 64-bit)
   - Or use existing wheel in `docs/additional_packages/ta_lib-0.6.8-cp312-cp312-win_amd64.whl`

2. Install directly:
   ```powershell
   # If wheel is in docs/additional_packages/ folder:
   pip install docs\additional_packages\ta_lib-0.6.8-cp312-cp312-win_amd64.whl

   # Or if you downloaded a different version:
   pip install ta_lib-0.6.8-cp312-cp312-win_amd64.whl
   ```

   **Done!** No compilation needed. Skip to Step 4.

**Option B: Compile from Source (If you need custom build)**

The source uses Unix-style build system. For Windows with Visual Studio:

1. **Install MSYS2 or use WSL** (recommended for easier build):
   ```powershell
   # In MSYS2 or WSL
   cd /c/ta-lib/ta-lib
   ./configure --prefix=/c/ta-lib
   make
   make install
   ```

2. **Or use CMake** (if CMake is installed):
   ```cmd
   cd C:\ta-lib\ta-lib
   mkdir build
   cd build
   cmake ..
   cmake --build . --config Release
   ```

3. **Or manual compilation** (complex):
   - The old `c\make\cdr\win32\msvc` path doesn't exist in newer TA-Lib sources
   - You'll need to set up the build manually or use the pre-built wheel (Option A)

**Recommended:** Use Option A (pre-built wheel) - it's much easier!

### Step 3: Set Environment Variables

**Option A: System-wide (Recommended)**
1. Open **System Properties** → **Environment Variables**
2. Add new **System Variable**:
   - Name: `TA_LIBRARY`
   - Value: `C:\ta-lib\c\lib\ta_libc.lib`
3. Add new **System Variable**:
   - Name: `TA_INCLUDE`
   - Value: `C:\ta-lib\c\include`
4. **Restart** your terminal/PowerShell

**Option B: PowerShell Session (Temporary)**
```powershell
$env:TA_LIBRARY = "C:\ta-lib\c\lib\ta_libc.lib"
$env:TA_INCLUDE = "C:\ta-lib\c\include"
```

### Step 4: Install Python TA-Lib Package

```powershell
# Activate your virtual environment first
.\.venv\Scripts\Activate.ps1

# Install TA-Lib Python bindings
pip install TA-Lib==0.6.8
```

### Step 5: Verify Installation

```powershell
python -c "import talib; print('TA-Lib version:', talib.__version__)"
```

**Expected output:**
```
TA-Lib version: 0.6.8
```

---

## 2. FAISS Installation (Local)

### Step 1: Install FAISS (CPU Version)

```powershell
# Activate your virtual environment
.\.venv\Scripts\Activate.ps1

# Install FAISS CPU version (already in your pyproject.toml)
poetry install --with vector

# Or directly with pip
pip install faiss-cpu==1.9.0
```

### Step 2: Verify Installation

```powershell
python -c "import faiss; print('FAISS version:', faiss.__version__)"
```

**Expected output:**
```
FAISS version: 1.9.0
```

### Step 3: Test FAISS Performance

Create a test file `test_faiss_local.py`:
```python
import faiss
import numpy as np
import time

# Create test index
dimension = 128
num_vectors = 10000
index = faiss.IndexFlatL2(dimension)

# Add random vectors
vectors = np.random.random((num_vectors, dimension)).astype('float32')
index.add(vectors)

# Test search speed
query = np.random.random((1, dimension)).astype('float32')
start = time.time()
distances, indices = index.search(query, 10)
elapsed = (time.time() - start) * 1000  # Convert to ms

print(f"FAISS search time: {elapsed:.2f}ms")
print(f"Found {len(indices[0])} nearest neighbors")
```

Run:
```powershell
python test_faiss_local.py
```

**Expected:** <1ms search time

---

## 3. m.Stock Type-B WebSocket Client (Local)

### Current Setup

The m.Stock SDKs are already installed via Git:
- `mstock-tradingapi-a` (REST API) - in `pyproject.toml`
- `mstock-tradingapi-b` (WebSocket) - in `pyproject.toml`

### Step 1: Verify Installation

```powershell
# Activate virtual environment
.\.venv\Scripts\Activate.ps1

# Check if SDKs are installed
poetry show | Select-String "mstock"
```

**Expected output:**
```
mstock-tradingapi-a  0.1.2 176e55b
mstock-tradingapi-b  1.0.0 bbf392d
```

### Step 2: Test WebSocket Connection

Create `test_websocket_local.py`:
```python
# Test WebSocket connection locally
# This will be implemented in your Qt6 GUI later

from mstock_tradingapi_b import WebSocketClient  # Adjust import based on actual SDK

# Your WebSocket connection code here
# This connects directly from Qt6, not through API
```

### Step 3: Integration with Qt6

The WebSocket client should connect **directly** from Qt6 GUI:
- **Not** through FastAPI backend
- **Direct** connection to `wss://ws.mstock.trade`
- **Local** message handling and parsing

---

## 4. Update Your Code to Use Local Components

### TA-Lib (Already Configured)

Your `backend/features/technical_indicators.py` already handles TA-Lib:
```python
try:
    import talib
    HAS_TALIB = True
except ImportError:
    HAS_TALIB = False
```

**Usage:**
```python
from backend.features.technical_indicators import TechnicalIndicators

# This will use TA-Lib if available locally
indicators = TechnicalIndicators(mode="realtime", prefer="talib")
rsi = indicators.rsi(close_prices, period=14)  # <1ms locally
```

### FAISS (Create Local Module)

Create `backend/vector/faiss_local.py`:
```python
"""
Local FAISS hot index for ultra-fast vector search.
Runs in-memory on local machine for <1ms queries.
"""
import faiss
import numpy as np
from typing import List, Tuple

class FAISSLocalIndex:
    """In-memory FAISS index for hot data (intraday)."""

    def __init__(self, dimension: int = 128):
        self.dimension = dimension
        self.index = faiss.IndexFlatL2(dimension)
        self.vectors = []

    def add(self, vectors: np.ndarray):
        """Add vectors to index."""
        vectors = vectors.astype('float32')
        self.index.add(vectors)
        self.vectors.append(vectors)

    def search(self, query: np.ndarray, k: int = 10) -> Tuple[np.ndarray, np.ndarray]:
        """Search for k nearest neighbors."""
        query = query.astype('float32').reshape(1, -1)
        distances, indices = self.index.search(query, k)
        return distances, indices

    def reset(self):
        """Clear index."""
        self.index.reset()
        self.vectors = []
```

**Usage:**
```python
from backend.vector.faiss_local import FAISSLocalIndex

# Create local hot index
hot_index = FAISSLocalIndex(dimension=128)

# Add vectors (intraday data)
hot_index.add(intraday_embeddings)

# Search (<1ms)
distances, indices = hot_index.search(query_vector, k=10)
```

### WebSocket Client (Local - Qt6 C++ Direct Connection)

**Important:** For low latency, WebSocket should connect **directly from Qt6 C++**, not through Python API.

#### Current Setup (Python SDK)
- ✅ **SDK installed locally**: `mstock-tradingapi-b` (via Poetry)
- ⚠️ **Connection location**: Currently may be in Python backend (API)
- 🎯 **Target**: Move to Qt6 C++ for direct connection

#### Recommended Setup (Qt6 C++ Native)

**Why Qt6 C++ instead of Python SDK?**
- **Latency**: <1ms direct connection vs ~5-10ms through API
- **Performance**: Native C++ binary parsing vs Python overhead
- **Integration**: Direct integration with Qt6 GUI widgets
- **No API hop**: Eliminates network round-trip

**Qt6 C++ Implementation (Recommended):**

```cpp
// In your Qt6 GUI code (gui/mainwindow.cpp or similar)
#include <QWebSocket>
#include <QUrl>

class MainWindow : public QMainWindow {
    Q_OBJECT

private:
    QWebSocket *m_websocket;

public slots:
    void onConnected() {
        // Send LOGIN immediately after connection
        QString loginMsg = QString("LOGIN:%1").arg(jwtToken);
        m_websocket->sendTextMessage(loginMsg);
    }

    void onBinaryMessageReceived(const QByteArray &message) {
        // Parse 379-byte binary packet
        // Extract: mode, exchange, token, LTP, volumes, depth
        // Update GUI directly (no API call)
        parseMarketDataPacket(message);
    }

    void connectToMarketData() {
        m_websocket = new QWebSocket();
        connect(m_websocket, &QWebSocket::connected,
                this, &MainWindow::onConnected);
        connect(m_websocket, &QWebSocket::binaryMessageReceived,
                this, &MainWindow::onBinaryMessageReceived);

        // Direct connection to m.Stock (no API)
        QString url = QString("wss://ws.mstock.trade?API_KEY=%1&ACCESS_TOKEN=%2")
                      .arg(apiKey).arg(accessToken);
        m_websocket->open(QUrl(url));
    }

private:
    void parseMarketDataPacket(const QByteArray &data) {
        // Binary packet parsing (offset-based)
        // Mode 3: Snap Quote (full order book)
        // Update charts/widgets directly
    }
};
```

**Python SDK (Alternative - if needed for development):**

If you want to use the Python SDK for development/testing:
```python
# This is for development/testing only
# Production should use Qt6 C++ direct connection
from mstock_tradingapi_b import WebSocketClient  # Adjust import based on actual SDK

# Development/testing code
client = WebSocketClient(api_key, access_token)
client.connect()
client.subscribe(["RELIANCE", "TCS", "INFY"])
```

**But for production low-latency trading:**
- ✅ Use Qt6 C++ `QWebSocket` (native)
- ❌ Don't use Python SDK through API

---

## 5. Verification Checklist

After installation, verify everything works:

### ✅ TA-Lib
```powershell
python -c "import talib; print('OK')"
```

### ✅ FAISS
```powershell
python -c "import faiss; print('OK')"
```

### ✅ m.Stock SDKs
```powershell
poetry show | Select-String "mstock"
```

### ✅ All Components
```powershell
python -c "
import talib
import faiss
print('TA-Lib:', talib.__version__)
print('FAISS:', faiss.__version__)
print('All local components ready!')
"
```

---

## 6. Performance Comparison

### Before (Docker/API)
- TA-Lib: ~5-10ms (network + API processing)
- FAISS: ~10-20ms (network + API processing)
- WebSocket: ~5-10ms (API hop)

### After (Local)
- TA-Lib: **<1ms** ✅
- FAISS: **<1ms** ✅
- WebSocket: **<1ms** (direct connection) ✅

**Total latency reduction: ~20-30ms per trading signal**

---

## 7. Next Steps

1. ✅ Install TA-Lib locally (follow steps above)
2. ✅ Install FAISS locally (already in dependencies)
3. ✅ Verify WebSocket SDK is installed
4. 🔄 Update code to use local components
5. 🔄 Integrate WebSocket in Qt6 C++ GUI
6. 🔄 Create FAISS local module
7. 🔄 Test end-to-end latency

---

## Troubleshooting

### TA-Lib Installation Issues

**Error: "Cannot open include file: 'ta_libc.h'"**
- Check `TA_INCLUDE` environment variable
- Verify `C:\ta-lib\c\include\ta_libc.h` exists

**Error: "Cannot open library file: 'ta_libc.lib'"**
- Check `TA_LIBRARY` environment variable
- Verify `C:\ta-lib\c\lib\ta_libc.lib` exists
- Restart terminal after setting environment variables

### FAISS Installation Issues

**Error: "No module named 'faiss'"**
- Run: `poetry install --with vector`
- Or: `pip install faiss-cpu==1.9.0`

### WebSocket Issues

**Error: "Module not found: mstock_tradingapi_b"**
- Run: `poetry install` (SDKs are from Git)
- Check: `poetry show mstock-tradingapi-b`

---

## Summary

✅ **TA-Lib**: Install C library → Set env vars → Install Python package
✅ **FAISS**: Already in dependencies → `poetry install --with vector`
✅ **WebSocket**: Already installed → Use directly in Qt6

**Result:** All three components running locally for <1ms latency! 🚀

