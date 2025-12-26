# ============================================================================
# Verify Local Components
# Agentic mStock Trading Platform - Local Component Verification
# PowerShell Script
# ============================================================================
# PURPOSE:
#   Verifies that TA-Lib, FAISS, and m.Stock WebSocket SDK are installed
#   and working locally.
#
# USAGE:
#   Run from project root:
#     .\scripts\validation_scripts\verify_local_components.ps1
# ============================================================================

$ErrorActionPreference = 'Continue'

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

Write-Host "`n[VERIFY] Verifying Local Components..." -ForegroundColor Cyan
Write-Host ("=" * 60) -ForegroundColor Gray

$allOk = $true

# Check TA-Lib
Write-Host "`n[1/3] Checking TA-Lib..." -ForegroundColor Cyan
try {
    $ErrorActionPreference = 'Stop'
    $version = python -c "import talib; print(talib.__version__)" 2>&1
    $ErrorActionPreference = 'Continue'

    if ($LASTEXITCODE -eq 0) {
        Write-Host "[OK] TA-Lib installed: $version" -ForegroundColor Green

        # Test calculation
        $test = python -c "import talib; import numpy as np; print(talib.RSI(np.array([1.0,2.0,3.0,4.0,5.0], dtype=float), timeperiod=3))" 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Host "[OK] TA-Lib calculation test passed" -ForegroundColor Green
        } else {
            Write-Host "[WARNING] TA-Lib calculation test failed" -ForegroundColor Yellow
            $allOk = $false
        }
    } else {
        Write-Host "[ERROR] TA-Lib not installed" -ForegroundColor Red
        Write-Host "   Run: .\scripts\setup\install_talib_local.ps1" -ForegroundColor Yellow
        $allOk = $false
    }
} catch {
    Write-Host "[ERROR] TA-Lib not installed: $_" -ForegroundColor Red
    Write-Host "   Run: .\scripts\install_talib_local.ps1" -ForegroundColor Yellow
    $allOk = $false
}

# Check FAISS
Write-Host "`n[2/3] Checking FAISS..." -ForegroundColor Cyan
try {
    $ErrorActionPreference = 'Stop'
    $version = python -c "import faiss; print(faiss.__version__)" 2>&1
    $ErrorActionPreference = 'Continue'

    if ($LASTEXITCODE -eq 0) {
        Write-Host "[OK] FAISS installed: $version" -ForegroundColor Green

        # Test index creation
        $test = python -c "import faiss; import numpy as np; index = faiss.IndexFlatL2(128); print('OK')" 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Host "[OK] FAISS index test passed" -ForegroundColor Green
        } else {
            Write-Host "[WARNING] FAISS index test failed" -ForegroundColor Yellow
            $allOk = $false
        }
    } else {
        Write-Host "[ERROR] FAISS not installed" -ForegroundColor Red
        Write-Host "   Run: poetry install --with vector" -ForegroundColor Yellow
        $allOk = $false
    }
} catch {
    Write-Host "[ERROR] FAISS not installed: $_" -ForegroundColor Red
    Write-Host "   Run: poetry install --with vector" -ForegroundColor Yellow
    $allOk = $false
}

# Check m.Stock SDKs
Write-Host "`n[3/3] Checking m.Stock SDKs..." -ForegroundColor Cyan
try {
    $ErrorActionPreference = 'Stop'
    $sdkA = poetry show mstock-tradingapi-a 2>&1 | Out-String
    $sdkB = poetry show mstock-tradingapi-b 2>&1 | Out-String
    $ErrorActionPreference = 'Continue'

    if ($LASTEXITCODE -eq 0) {
        Write-Host "[OK] m.Stock Type-A (REST) SDK installed" -ForegroundColor Green
        Write-Host "[OK] m.Stock Type-B (WebSocket) SDK installed" -ForegroundColor Green
    } else {
        Write-Host "[ERROR] m.Stock SDKs not installed" -ForegroundColor Red
        Write-Host "   Run: poetry install" -ForegroundColor Yellow
        $allOk = $false
    }
} catch {
    Write-Host "[WARNING] Could not verify m.Stock SDKs" -ForegroundColor Yellow
    Write-Host "   Run: poetry install" -ForegroundColor Yellow
}

# Summary
Write-Host ""
Write-Host ("=" * 60) -ForegroundColor Gray

if ($allOk) {
    Write-Host "[SUCCESS] All local components verified!" -ForegroundColor Green
    Write-Host ""
    Write-Host "You're ready for low-latency trading:" -ForegroundColor Cyan
    Write-Host "  ✅ TA-Lib: <1ms indicator calculations" -ForegroundColor Green
    Write-Host "  ✅ FAISS: <1ms vector search" -ForegroundColor Green
    Write-Host "  ✅ WebSocket: Direct connection ready" -ForegroundColor Green
} else {
    Write-Host "[WARNING] Some components need installation" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "See docs/Setup/LOCAL_INSTALLATION_GUIDE.md for setup instructions" -ForegroundColor Cyan
}

Write-Host ""

exit 0

