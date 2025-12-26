# ============================================================================
# Recreate Virtual Environment Script
# Agentic mStock Trading Platform - Safe Virtual Environment Recreation
# ============================================================================
# PURPOSE:
#   Safely removes and recreates the Python virtual environment (.venv)
#   when it becomes corrupted or needs to be reset. This script handles
#   locked files (like ruff.exe) by stopping processes that use them.
#
# USAGE:
#   .\scripts\setup\recreate_venv.ps1
#
# WHAT IT DOES:
#   1. Stops any processes using files in .venv (especially ruff.exe)
#   2. Removes the .venv directory completely
#   3. Creates a new virtual environment
#   4. Activates it and installs Poetry dependencies
#
# SAFETY:
#   - Only removes .venv directory (safe - it's in .gitignore)
#   - No project files are affected
#   - Backs up nothing (venv is regenerated from pyproject.toml)
# ============================================================================

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "Recreating Virtual Environment..." -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan

# Get the project root
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

# Step 1: Stop processes using .venv files
Write-Host ""
Write-Host "Step 1: Stopping processes using .venv files..." -ForegroundColor Yellow

$venvPath = Join-Path $root ".venv"
if (Test-Path $venvPath) {
    # Find processes using files in .venv
    $processes = Get-Process | Where-Object {
        $_.Path -like "*\.venv\*" -or
        $_.Modules.FileName -like "*\.venv\*"
    } -ErrorAction SilentlyContinue

    if ($processes) {
        Write-Host "   Found processes using .venv:" -ForegroundColor Gray
        foreach ($proc in $processes) {
            Write-Host "   - $($proc.Name) (PID: $($proc.Id))" -ForegroundColor Gray
            try {
                Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
                Write-Host "     Stopped" -ForegroundColor Green
            } catch {
                Write-Host "     Could not stop (may need manual closure)" -ForegroundColor Yellow
            }
        }
        Start-Sleep -Seconds 2
    } else {
        Write-Host "   No processes found using .venv" -ForegroundColor Green
    }
} else {
    Write-Host "   .venv directory doesn't exist (will create new)" -ForegroundColor Gray
}

# Step 2: Remove .venv directory
Write-Host ""
Write-Host "Step 2: Removing .venv directory..." -ForegroundColor Yellow

if (Test-Path $venvPath) {
    try {
        # Try normal removal first
        Remove-Item -Path $venvPath -Recurse -Force -ErrorAction Stop
        Write-Host "   .venv removed successfully" -ForegroundColor Green
    } catch {
        Write-Host "   Normal removal failed, trying alternative method..." -ForegroundColor Yellow

        # Alternative: Remove files individually, then directory
        try {
            Get-ChildItem -Path $venvPath -Recurse -Force | Remove-Item -Force -Recurse -ErrorAction SilentlyContinue
            Remove-Item -Path $venvPath -Force -ErrorAction SilentlyContinue
            Write-Host "   .venv removed (with alternative method)" -ForegroundColor Green
        } catch {
            Write-Host "   ERROR: Could not remove .venv completely" -ForegroundColor Red
            Write-Host "   Please close VS Code and any Python processes, then run:" -ForegroundColor Yellow
            Write-Host "   Remove-Item -Recurse -Force .venv" -ForegroundColor Gray
            exit 1
        }
    }
} else {
    Write-Host "   .venv doesn't exist (nothing to remove)" -ForegroundColor Gray
}

# Step 3: Create new virtual environment
Write-Host ""
Write-Host "Step 3: Creating new virtual environment..." -ForegroundColor Yellow

try {
    python -m venv .venv
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to create virtual environment"
    }
    Write-Host "   Virtual environment created" -ForegroundColor Green
} catch {
    Write-Host "   ERROR: Failed to create virtual environment: $_" -ForegroundColor Red
    Write-Host "   Make sure Python 3.11+ is installed and in PATH" -ForegroundColor Yellow
    exit 1
}

# Step 4: Activate and install dependencies
Write-Host ""
Write-Host "Step 4: Installing dependencies..." -ForegroundColor Yellow

try {
    # Activate venv
    $activateScript = Join-Path $venvPath "Scripts\Activate.ps1"
    if (-not (Test-Path $activateScript)) {
        throw "Activation script not found"
    }

    & $activateScript

    # Upgrade pip
    Write-Host "   Upgrading pip..." -ForegroundColor Gray
    python -m pip install --upgrade pip --quiet
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to upgrade pip"
    }

    # Install Poetry dependencies
    Write-Host "   Installing Poetry dependencies (this may take a few minutes)..." -ForegroundColor Gray
    poetry install --with api,db,vector,ml,dev
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to install Poetry dependencies"
    }

    Write-Host "   Dependencies installed successfully" -ForegroundColor Green
} catch {
    Write-Host "   ERROR: Failed to install dependencies: $_" -ForegroundColor Red
    Write-Host "   You can manually run:" -ForegroundColor Yellow
    Write-Host "   .\.venv\Scripts\Activate.ps1" -ForegroundColor Gray
    Write-Host "   poetry install --with api,db,vector,ml,dev" -ForegroundColor Gray
    exit 1
}

Write-Host ""
Write-Host "Virtual environment recreated successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "   1. Activate: .\.venv\Scripts\Activate.ps1" -ForegroundColor White
Write-Host "   2. Verify: python -c `"import numpy; print(numpy.__version__)`"" -ForegroundColor White
Write-Host "   3. Run ML scripts: .\backend\ml\RUN_ML_TRAINING.ps1" -ForegroundColor White
Write-Host ""
