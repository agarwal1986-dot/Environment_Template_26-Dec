# Qt6 GUI Architecture
## Agentic mStock Trading Platform - Desktop Application Architecture

**Document Version:** 1.0
**Date:** 2025-01-27
**Author:** Prateek Agarwal

---

## 📋 Overview

This document clarifies where Qt6 GUI runs and how it connects to the backend services.

**Key Point:** Qt6 GUI is a **native desktop application** that runs on your computer, **NOT in Docker containers**.

---

## 🏗️ Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    YOUR COMPUTER (Windows)                    │
│                                                               │
│  ┌─────────────────────────────────────────────────────┐    │
│  │         Qt6 Desktop GUI (C++)                        │    │
│  │         Native Desktop Application                   │    │
│  │         - Runs directly on Windows                   │    │
│  │         - NOT in Docker                              │    │
│  │         - Connects to backend via HTTP/WebSocket     │    │
│  └─────────────────────────────────────────────────────┘    │
│                          │                                   │
│                          │ HTTP/WebSocket                    │
│                          │ (localhost:8585)                 │
└──────────────────────────┼───────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────┐
│              Docker Containers (Running on your PC)          │
│                                                               │
│  ┌─────────────────────────────────────────────────────┐    │
│  │         API Container (FastAPI Backend)              │    │
│  │         - Port: 8585                                 │    │
│  │         - TA-Lib, pandas-ta, PyTorch                  │    │
│  │         - Receives requests from Qt6 GUI             │    │
│  └─────────────────────────────────────────────────────┘    │
│                          │                                   │
│        ┌─────────────────┼─────────────────┐                │
│        ▼                 ▼                 ▼                 │
│  ┌──────────┐      ┌──────────┐      ┌──────────┐            │
│  │PostgreSQL│      │  Qdrant │      │ pgAdmin  │            │
│  │  :5432   │      │  :6333  │      │  :8081   │            │
│  └──────────┘      └──────────┘      └──────────┘            │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

---

## 🖥️ Qt6 GUI - Native Desktop Application

### Where It Runs

**Qt6 GUI runs on your Windows desktop:**
- ✅ **Native application** (like any Windows app)
- ✅ **Installed on your PC** (not in Docker)
- ✅ **Runs directly** on Windows OS
- ✅ **Connects to backend** via HTTP/WebSocket

### How It Connects

```
Qt6 GUI (Your PC)
    │
    │ HTTP/WebSocket
    │ localhost:8585
    ▼
Backend API (Docker Container)
    │
    │ Internal Docker Network
    ▼
PostgreSQL, Qdrant, etc.
```

### Technology Stack

- **Language**: C++ (native performance)
- **Framework**: Qt6 (Widgets, WebSockets, Network modules)
- **Build System**: CMake or QMake
- **Platform**: Windows Desktop (native .exe)

---

## 🐳 Docker Containers - Backend Services

### What Runs in Docker

**4 Docker Containers:**

1. **API Container** (`api`)
   - FastAPI backend
   - TA-Lib, pandas-ta, PyTorch
   - Port: 8585
   - **Receives requests from Qt6 GUI**

2. **PostgreSQL Container** (`postgres`)
   - Database server
   - Port: 5432
   - **Used by API, NOT directly by Qt6**

3. **Qdrant Container** (`qdrant`)
   - Vector database
   - Port: 6333
   - **Used by API, NOT directly by Qt6**

4. **pgAdmin Container** (`pgadmin`)
   - **Web-based database administration tool**
   - Port: 8081
   - **Accessed via web browser** (http://localhost:8081)
   - **NOT related to Qt6 GUI**
   - Used for managing PostgreSQL database

---

## 🔌 Connection Flow

### Qt6 GUI → Backend API

```
1. Qt6 GUI starts on your desktop
   ↓
2. Connects to http://localhost:8585 (API container)
   ↓
3. API container processes requests
   ↓
4. API container queries PostgreSQL/Qdrant (internal Docker network)
   ↓
5. API container returns results to Qt6 GUI
```

### pgAdmin → PostgreSQL

```
1. Open web browser: http://localhost:8081
   ↓
2. Login to pgAdmin (web interface)
   ↓
3. pgAdmin container connects to PostgreSQL container
   ↓
4. Manage database (tables, queries, etc.)
```

**Note:** pgAdmin is **separate** from Qt6 GUI. It's a web tool for database management.

---

## 📊 Component Comparison

| Component | Where It Runs | Purpose | Access Method |
|-----------|---------------|---------|---------------|
| **Qt6 GUI** | Your Windows PC (native) | Trading interface | Desktop application (.exe) |
| **API Container** | Docker | Backend services | HTTP/WebSocket (localhost:8585) |
| **PostgreSQL** | Docker | Database | Internal (API connects) |
| **Qdrant** | Docker | Vector DB | Internal (API connects) |
| **pgAdmin** | Docker | DB Admin Tool | Web browser (localhost:8081) |

---

## 🚀 Development Workflow

### Building Qt6 GUI

```powershell
# Qt6 GUI is built separately (not in Docker)
cd gui/
mkdir build
cd build
cmake ..
make  # or ninja, or Visual Studio
```

### Running the System

```powershell
# 1. Start Docker containers (backend services)
docker compose -f docker/docker-compose.yml up -d

# 2. Run Qt6 GUI (native Windows application)
.\gui\build\trading-platform.exe  # or however you build it
```

### Accessing Services

- **Qt6 GUI**: Desktop application window
- **API**: http://localhost:8585 (used by Qt6 GUI)
- **pgAdmin**: http://localhost:8081 (web browser)
- **Qdrant**: http://localhost:6333 (used by API)

---

## ❓ Common Questions

### Q: Is Qt6 GUI in Docker?
**A:** No. Qt6 GUI is a native Windows desktop application that runs on your PC.

### Q: Where is Qt6 GUI hosted?
**A:** On your Windows computer, as a native .exe application (not in pgAdmin or any container).

### Q: How does Qt6 connect to backend?
**A:** Via HTTP/WebSocket to `localhost:8585` (the API container).

### Q: What is pgAdmin for?
**A:** pgAdmin is a web-based tool for managing PostgreSQL database. It's separate from Qt6 GUI.

### Q: Can I access pgAdmin from Qt6?
**A:** No. pgAdmin is accessed via web browser. Qt6 GUI connects to the API, not directly to databases.

---

## 📝 Summary

### Qt6 GUI
- ✅ **Native desktop application** (Windows .exe)
- ✅ **Runs on your PC** (not in Docker)
- ✅ **Connects to API** at localhost:8585
- ✅ **Trading interface** for users

### pgAdmin
- ✅ **Web-based database tool** (runs in Docker)
- ✅ **Accessed via browser** at localhost:8081
- ✅ **Database management** (separate from Qt6)
- ✅ **NOT related to Qt6 GUI**

### Backend API
- ✅ **Runs in Docker container**
- ✅ **Receives requests from Qt6 GUI**
- ✅ **Connects to databases** (PostgreSQL, Qdrant)
- ✅ **Provides services** to Qt6 GUI

---

**Last Updated:** 2025-01-27
**Next Review:** When Qt6 GUI implementation begins

