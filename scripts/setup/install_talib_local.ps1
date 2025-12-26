# ============================================================================
# Install TA-Lib Locally (Windows)
# Agentic mStock Trading Platform - TA-Lib Local Installation Helper
# PowerShell Script
# ============================================================================
# PURPOSE:
#   This script helps install TA-Lib locally on Windows after you've
#   compiled the C library using Visual Studio C++ Build Tools.
#
# PREREQUISITES:
#   1. Visual Studio C++ Build Tools installed
#   2. TA-Lib C library compiled to C:\ta-lib\
#   3. Virtual environment activated
#
# USAGE:
#   Run from project root:
#     .\scripts\setup\install_talib_local.ps1
#
# WHAT IT DOES:
#   1. Checks if TA-Lib C library is installed
#   2. Sets environment variables (session-level)
#   3. Installs Python TA-Lib package
#   4. Verifies installation
# ============================================================================

$ErrorActionPreference = 'Continue'

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

Write-Host "`n[TA-LIB] Installing TA-Lib Locally..." -ForegroundColor Cyan
Write-Host ("=" * 60) -ForegroundColor Gray

# Check if TA-Lib C library exists (try multiple possible locations)
$taLibPath = "C:\ta-lib"
$taLibInclude = "$taLibPath\c\include\ta_libc.h"
$taLibLibrary = "$taLibPath\c\lib\ta_libc.lib"

# Also check if extracted to nested folder
$taLibNestedInclude = "$taLibPath\ta-lib\include\ta_libc.h"
$taLibNestedLibrary = "$taLibPath\ta-lib\lib\ta_libc.lib"

# Check if using pre-built wheel (no C library needed)
$usePrebuiltWheel = $false

Write-Host "`n[1/4] Checking TA-Lib installation method..." -ForegroundColor Cyan

# Check if C library is compiled
$cLibraryFound = $false
if (Test-Path $taLibInclude) {
    $cLibraryFound = $true
    $taLibIncludePath = $taLibInclude
    $taLibLibraryPath = $taLibLibrary
} elseif (Test-Path $taLibNestedInclude) {
    $cLibraryFound = $true
    $taLibIncludePath = $taLibNestedInclude
    $taLibLibraryPath = $taLibNestedLibrary
}

if (-not $cLibraryFound) {
    Write-Host "[INFO] TA-Lib C library not found. Using pre-built wheel method (recommended)." -ForegroundColor Yellow
    Write-Host ""

    # Check if wheel exists in docs/additional_packages/ folder first (automatic detection)
    $wheelInDocs = Get-ChildItem -Path (Join-Path $root "docs\additional_packages\ta_lib-*.whl") -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($wheelInDocs) {
        $wheelPath = $wheelInDocs.FullName
        Write-Host "[INFO] Found wheel in docs/additional_packages/: $($wheelInDocs.Name)" -ForegroundColor Green
        $usePrebuiltWheel = $true
    } else {
        Write-Host "Option 1: Use Pre-built Wheel (EASIEST)" -ForegroundColor Cyan
        Write-Host "  1. Check docs/additional_packages/ folder for existing wheel: docs\additional_packages\ta_lib-*.whl" -ForegroundColor White
        Write-Host "  2. Or download from: https://www.lfd.uci.edu/~gohlke/pythonlibs/#ta-lib" -ForegroundColor White
        Write-Host "  3. Get: ta_lib-0.6.8-cp312-cp312-win_amd64.whl (Python 3.12, 64-bit)" -ForegroundColor White
        Write-Host "  4. Place in docs/additional_packages/ folder or provide full path" -ForegroundColor White
        Write-Host ""
        Write-Host "Option 2: Compile from Source" -ForegroundColor Cyan
        Write-Host "  See docs/Setup/LOCAL_INSTALLATION_GUIDE.md for compilation steps" -ForegroundColor White
        Write-Host ""

        $response = Read-Host "Do you have a pre-built wheel file? (Y/N)"
        if ($response -eq "Y" -or $response -eq "y") {
            $wheelInput = Read-Host "Enter full path to .whl file (or just filename if in docs/additional_packages/)"
            # If just filename provided, check docs/additional_packages/ folder first, then docs/
            if (-not (Test-Path $wheelInput)) {
                $wheelPath = Join-Path $root "docs\additional_packages\$wheelInput"
                if (-not (Test-Path $wheelPath)) {
                    $wheelPath = Join-Path $root "docs\$wheelInput"
                }
            } else {
                $wheelPath = $wheelInput
            }
            if (Test-Path $wheelPath) {
                Write-Host "[INFO] Installing from wheel: $wheelPath" -ForegroundColor Green
                $usePrebuiltWheel = $true
            } else {
                Write-Host "[ERROR] Wheel file not found: $wheelPath" -ForegroundColor Red
                exit 1
            }
        } else {
            Write-Host "[INFO] Please download the wheel file or compile the C library first." -ForegroundColor Yellow
            Write-Host "See docs/Setup/LOCAL_INSTALLATION_GUIDE.md for instructions." -ForegroundColor Cyan
            exit 1
        }
    }
} else {
    Write-Host "[OK] TA-Lib C library found" -ForegroundColor Green
    Write-Host "   Include: $taLibIncludePath" -ForegroundColor DarkGray
    Write-Host "   Library: $taLibLibraryPath" -ForegroundColor DarkGray
}

# Set environment variables (session-level) - only if using compiled C library
if (-not $usePrebuiltWheel) {
    Write-Host "`n[2/4] Setting environment variables..." -ForegroundColor Cyan

    if ($cLibraryFound) {
        $env:TA_LIBRARY = $taLibLibraryPath
        $env:TA_INCLUDE = Split-Path -Parent $taLibIncludePath
    } else {
        Write-Host "[SKIP] Not needed for pre-built wheel" -ForegroundColor DarkGray
    }
} else {
    Write-Host "`n[2/4] Skipping environment variables (using pre-built wheel)..." -ForegroundColor DarkGray
}

Write-Host "[OK] Environment variables set (session-level)" -ForegroundColor Green
Write-Host "   TA_LIBRARY = $env:TA_LIBRARY" -ForegroundColor DarkGray
Write-Host "   TA_INCLUDE = $env:TA_INCLUDE" -ForegroundColor DarkGray
Write-Host ""
Write-Host "[NOTE] These are session-level. For permanent setup:" -ForegroundColor Yellow
Write-Host "   Add them as System Environment Variables in Windows Settings" -ForegroundColor DarkYellow

# Check if virtual environment is activated
Write-Host "`n[3/4] Checking virtual environment..." -ForegroundColor Cyan

if (-not $env:VIRTUAL_ENV) {
    $venvPath = Join-Path $root ".venv"
    if (Test-Path $venvPath) {
        Write-Host "[INFO] Activating virtual environment..." -ForegroundColor Yellow
        $activateScript = Join-Path $venvPath "Scripts\Activate.ps1"
        if (Test-Path $activateScript) {
            & $activateScript
        } else {
            Write-Host "[ERROR] Virtual environment activation script not found" -ForegroundColor Red
            exit 1
        }
    } else {
        Write-Host "[ERROR] Virtual environment not found. Run driver.bat first." -ForegroundColor Red
        exit 1
    }
}

Write-Host "[OK] Virtual environment active" -ForegroundColor Green

# Install TA-Lib Python package
Write-Host "`n[4/4] Installing TA-Lib Python package..." -ForegroundColor Cyan

try {
    $ErrorActionPreference = 'Stop'
    if ($usePrebuiltWheel) {
        pip install $wheelPath
    } else {
        pip install TA-Lib==0.6.8
    }
    $ErrorActionPreference = 'Continue'

    if ($LASTEXITCODE -eq 0) {
        Write-Host "[OK] TA-Lib Python package installed" -ForegroundColor Green
    } else {
        Write-Host "[ERROR] Installation failed" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "[ERROR] Installation failed: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Troubleshooting:" -ForegroundColor Yellow
    Write-Host "  1. Verify TA_LIBRARY and TA_INCLUDE are set correctly" -ForegroundColor White
    Write-Host "  2. Restart terminal and try again" -ForegroundColor White
    Write-Host "  3. Check Visual Studio C++ Build Tools are installed" -ForegroundColor White
    exit 1
}

# Verify installation
Write-Host "`n[VERIFY] Verifying installation..." -ForegroundColor Cyan

try {
    $ErrorActionPreference = 'Stop'
    $version = python -c "import talib; print(talib.__version__)" 2>&1
    $ErrorActionPreference = 'Continue'

    if ($LASTEXITCODE -eq 0) {
        Write-Host "[SUCCESS] TA-Lib installed successfully!" -ForegroundColor Green
        Write-Host "   Version: $version" -ForegroundColor DarkGray
        Write-Host ""
        Write-Host "Test it:" -ForegroundColor Cyan
        Write-Host "   python -c `"import talib; print(talib.RSI([1,2,3,4,5]))`"" -ForegroundColor White
    } else {
        Write-Host "[ERROR] Verification failed" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "[ERROR] Verification failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host ("=" * 60) -ForegroundColor Gray
Write-Host "[COMPLETE] TA-Lib is now installed locally!" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Install FAISS: poetry install --with vector" -ForegroundColor White
Write-Host "  2. Verify WebSocket SDK: poetry show | Select-String mstock" -ForegroundColor White
Write-Host "  3. See docs/Setup/LOCAL_INSTALLATION_GUIDE.md for full setup" -ForegroundColor White
Write-Host ""

exit 0

