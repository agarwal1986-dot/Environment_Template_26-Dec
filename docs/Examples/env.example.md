# Environment Variables Configuration Example
## Agentic mStock Trading Platform - Complete Environment Setup Guide

<!-- ============================================================================
PURPOSE:
  This file contains a complete example of the .env configuration file
  for the Agentic mStock Trading Platform. It includes all environment
  variables needed for API, database, and service configuration.

WHO IS THIS FOR:
  - Developers setting up the project for the first time
  - Users who need to configure environment variables manually
  - System administrators deploying the platform

WHAT IT CONTAINS:
  - API configuration (port, host)
  - PostgreSQL database configuration
  - pgAdmin configuration (optional database administration UI)
  - Technical indicators configuration notes

HOW TO USE THIS FILE:
  ============================================================================
  OPTION 1: Automated Setup (Recommended)
  ============================================================================
  The driver script (driver.bat/driver.ps1) will automatically create a .env
  file from docs/Examples/.env.example during initial setup:

  ```powershell
  cd C:\Agentic_MSTOCK_QT6
  .\scripts\driver.bat
  ```

  ============================================================================
  OPTION 2: Manual Setup
  ============================================================================
  If you prefer to set up manually, follow these steps:

  1. Copy the .env.example file to your project root:
     ```powershell
     # Windows PowerShell
     Copy-Item "docs\Examples\.env.example" ".env"
     ```

  2. Update the values in the .env file:
     - Change API_PORT if you want a different port (default: 8585)
     - Update POSTGRES_DB, POSTGRES_USER if needed
     - Set POSTGRES_PASSWORD (or use Docker secrets - see below)
     - Update PGADMIN_EMAIL and PGADMIN_PASSWORD for pgAdmin access
     - Adjust PGADMIN_PORT if needed (default: 8081)

  3. For production, use Docker secrets instead of plain text passwords:
     - Create secrets/postgres_password.txt with your password
     - Comment out POSTGRES_PASSWORD in .env (as shown in example)
     - Docker Compose will automatically use the secret file

  4. Verify the .env file is in the project root:
     ```powershell
     Test-Path .env
     Get-Content .env
     ```

  ============================================================================
  SECURITY NOTES:
  ============================================================================
  - Never commit .env file to version control (it's in .gitignore)
  - Use Docker secrets for sensitive passwords in production
  - Keep .env.example as a template (safe to commit)
  - Rotate passwords regularly
  - Use strong passwords for production environments

  ============================================================================
  DOCKER SECRETS (Recommended for Production):
  ============================================================================
  Instead of storing passwords in .env, use Docker secrets:

  1. Create secrets directory:
     ```powershell
     New-Item -ItemType Directory -Path "secrets" -Force
     ```

  2. Create password file:
     ```powershell
     "your_secure_password" | Out-File -FilePath "secrets\postgres_password.txt" -NoNewline -Encoding utf8
     ```

  3. Update docker-compose.yml to use secrets:
     ```yaml
     services:
       postgres:
         secrets:
           - postgres_password
     secrets:
       postgres_password:
         file: ./secrets/postgres_password.txt
     ```

  4. Comment out POSTGRES_PASSWORD in .env (as shown in example)

  ============================================================================
  TROUBLESHOOTING:
  ============================================================================
  - If services fail to start, check .env file syntax (no spaces around =)
  - Verify all required variables are set
  - Check Docker Compose logs: docker compose logs
  - Ensure .env file is in project root (same directory as docker-compose.yml)
  - For port conflicts, change API_PORT or PGADMIN_PORT to available ports
============================================================================ -->

---

## ENVIRONMENT VARIABLES CONTENT

Copy everything below this line to your `.env` file in the project root:

```bash
# ============================================================================
# Environment Variables Configuration
# Agentic mStock Trading Platform
# ============================================================================
# Copy this file to .env in the project root and update values as needed
# cp docs/Examples/.env.example .env
# ============================================================================

# API Configuration
API_PORT=8585

# PostgreSQL Database Configuration
POSTGRES_DB=trade_db
POSTGRES_USER=trade_user
#POSTGRES_PASSWORD=trade_password  # Use Docker secrets instead (secrets/postgres_password.txt)
POSTGRES_PORT=5432

# pgAdmin Configuration (optional database administration UI)
PGADMIN_PORT=8081
PGADMIN_EMAIL=agarwal1986@gmail.com
PGADMIN_PASSWORD=admin123

# ============================================================================
# Technical Indicators Configuration (Optional)
# ============================================================================
# Note: Technical indicators (TA-Lib, pandas-ta) are installed in the API container
# No additional environment variables needed - libraries are available automatically
#
# Usage in code:
#   from backend.features.technical_indicators import TechnicalIndicators
#   indicators = TechnicalIndicators(mode="realtime", prefer="talib")
#
# Modes:
#   - "realtime": Real-time trading signals (uses TA-Lib for <1ms performance)
#   - "ml": ML feature engineering (uses pandas-ta for flexibility)
#   - "batch": EOD batch processing (uses TA-Lib for fastest bulk calculations)
# ============================================================================
```

---

## VARIABLE DESCRIPTIONS

### API Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `API_PORT` | `8585` | Port for the FastAPI backend service |

### PostgreSQL Database Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `POSTGRES_DB` | `trade_db` | Database name |
| `POSTGRES_USER` | `trade_user` | Database username |
| `POSTGRES_PASSWORD` | (commented) | Database password (use Docker secrets instead) |
| `POSTGRES_PORT` | `5432` | Database port (internal to Docker network) |

### pgAdmin Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `PGADMIN_PORT` | `8081` | Port for pgAdmin web UI |
| `PGADMIN_EMAIL` | `agarwal1986@gmail.com` | Email for pgAdmin login |
| `PGADMIN_PASSWORD` | `admin123` | Password for pgAdmin login |

**Note:** Change pgAdmin credentials for security!

---

## SERVICE URLS

After starting services, access them at:

- **API Documentation (Swagger)**: http://localhost:8585/docs
- **API Documentation (ReDoc)**: http://localhost:8585/redoc
- **API Health Check**: http://localhost:8585/health
- **Qdrant Vector DB UI**: http://localhost:6333/dashboard
- **pgAdmin**: http://localhost:8081

---

## DATABASE CONNECTION STRINGS

### From Host Machine (outside Docker)
```
postgresql://trade_user:password@localhost:5432/trade_db
```

### From Docker Container (inside Docker network)
```
postgresql://trade_user:password@postgres:5432/trade_db
```

### Python SQLAlchemy Connection String
```python
DATABASE_URL = "postgresql+psycopg://trade_user:password@postgres:5432/trade_db"
```

---

## QUICK REFERENCE

### Create .env from example:
```powershell
Copy-Item "docs\Examples\.env.example" ".env"
# Then edit .env and update values
```

### Verify .env file:
```powershell
Test-Path .env
Get-Content .env
```

### Check if variables are loaded:
```powershell
docker compose config
```

---

**End of Environment Variables Example**

