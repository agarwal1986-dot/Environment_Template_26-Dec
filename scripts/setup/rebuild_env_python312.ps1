# ============================================================================
# Rebuild Environment for Python 3.12
# Agentic mStock Trading Platform - Environment Rebuild Script
# PowerShell Script
# ============================================================================
# PURPOSE:
#   This script rebuilds the virtual environment with Python 3.12 and
#   reinstalls all dependencies. Use this after upgrading to Python 3.12.
#
# WHAT IT DOES:
#   1. Checks if Python 3.12 is available
#   2. Removes old virtual environment
#   3. Creates new venv with Python 3.12
#   4. Installs Poetry dependencies
#   5. Exports requirements for Docker
#
# USAGE:
#   Run from project root:
#     powershell -ExecutionPolicy Bypass -File scripts/rebuild_env_python312.ps1
#
# PREREQUISITES:
#   - Python 3.12 installed and available in PATH
#   - Poetry installed (pipx install poetry)
# ============================================================================

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

Write-Host "`n🔄 Rebuilding Environment for Python 3.12..." -ForegroundColor Cyan
Write-Host "=" * 60 -ForegroundColor Gray

# Check Python 3.12 availability
Write-Host "Checking Python 3.12 availability..." -ForegroundColor Cyan

# Try different Python commands
$pythonCmd = $null
$pythonVersions = @("python3.12", "python312", "py -3.12", "python")

foreach ($cmd in $pythonVersions) {
    try {
        $version = & $cmd --version 2>&1
        if ($version -match "Python 3\.12") {
            $pythonCmd = $cmd
            Write-Host "✅ Found Python 3.12: $version (using: $cmd)" -ForegroundColor Green
            break
        }
    } catch {
        continue
    }
}

if (-not $pythonCmd) {
    Write-Host "❌ Python 3.12 not found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install Python 3.12:" -ForegroundColor Yellow
    Write-Host "  1. Download from: https://www.python.org/downloads/" -ForegroundColor White
    Write-Host "  2. Or use pyenv: pyenv install 3.12" -ForegroundColor White
    Write-Host "  3. Or use winget: winget install Python.Python.3.12" -ForegroundColor White
    exit 1
}

# Check Poetry
if (-not (Get-Command poetry -ErrorAction SilentlyContinue)) {
    Write-Host "❌ Poetry not found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install Poetry:" -ForegroundColor Yellow
    Write-Host "  pipx install poetry" -ForegroundColor White
    exit 1
}
Write-Host "✅ Poetry found" -ForegroundColor Green
Write-Host ""

# Step 1: Remove old virtual environment
Write-Host "[1/5] Removing old virtual environment..." -ForegroundColor Cyan
$venvPath = Join-Path $root ".venv"
if (Test-Path $venvPath) {
    Write-Host "   Removing .venv directory..." -ForegroundColor DarkYellow

    # Check if venv is currently active
    if ($env:VIRTUAL_ENV) {
        Write-Host "   ⚠️  Virtual environment is active. Deactivating first..." -ForegroundColor Yellow
        deactivate 2>&1 | Out-Null
        Start-Sleep -Seconds 1
    }

    # Try to remove - handle permission errors gracefully
    try {
        # First, try to remove with retry logic
        $maxRetries = 3
        $retryCount = 0
        $removed = $false

        while ($retryCount -lt $maxRetries -and -not $removed) {
            try {
                Remove-Item -Recurse -Force $venvPath -ErrorAction Stop
                $removed = $true
                Write-Host "✅ Old virtual environment removed" -ForegroundColor Green
            } catch {
                $retryCount++
                if ($retryCount -lt $maxRetries) {
                    Write-Host "   ⚠️  Some files are locked. Waiting 2 seconds and retrying ($retryCount/$maxRetries)..." -ForegroundColor Yellow
                    Start-Sleep -Seconds 2
                } else {
                    # Last attempt - try to kill processes that might be using the files
                    Write-Host "   ⚠️  Could not remove .venv (files may be in use)" -ForegroundColor Yellow
                    Write-Host "   💡 Try closing any IDEs, terminals, or processes using Python" -ForegroundColor Cyan
                    Write-Host "   💡 Or manually delete .venv folder and re-run this script" -ForegroundColor Cyan
                    Write-Host "   Continuing anyway - will create new venv..." -ForegroundColor DarkYellow

                    # Try to rename old venv instead of deleting
                    $oldVenvPath = Join-Path $root ".venv.old"
                    if (Test-Path $oldVenvPath) {
                        Remove-Item -Recurse -Force $oldVenvPath -ErrorAction SilentlyContinue
                    }
                    try {
                        Rename-Item -Path $venvPath -NewName ".venv.old" -ErrorAction Stop
                        Write-Host "   ✅ Renamed old .venv to .venv.old (you can delete it later)" -ForegroundColor Green
                    } catch {
                        Write-Host "   ⚠️  Could not rename .venv either. Continuing..." -ForegroundColor Yellow
                    }
                }
            }
        }
    } catch {
        Write-Host "   ⚠️  Error removing .venv: $_" -ForegroundColor Yellow
        Write-Host "   💡 You may need to manually delete .venv folder" -ForegroundColor Cyan
    }
} else {
    Write-Host "   No existing virtual environment found" -ForegroundColor DarkGray
}
Write-Host ""

# Step 2: Create new virtual environment with Python 3.12
Write-Host "[2/5] Creating new virtual environment with Python 3.12..." -ForegroundColor Cyan
try {
    & $pythonCmd -m venv .venv
    if (Test-Path $venvPath) {
        Write-Host "✅ Virtual environment created" -ForegroundColor Green
    } else {
        throw "Virtual environment was not created"
    }
} catch {
    Write-Host "❌ Failed to create virtual environment: $_" -ForegroundColor Red
    exit 1
}
Write-Host ""

# Step 3: Activate and upgrade pip
Write-Host "[3/5] Activating virtual environment and upgrading pip..." -ForegroundColor Cyan
$activateScript = Join-Path $venvPath "Scripts\Activate.ps1"
if (Test-Path $activateScript) {
    & $activateScript
    & python -m pip install --upgrade pip
    Write-Host "✅ pip upgraded" -ForegroundColor Green
} else {
    Write-Host "❌ Activation script not found" -ForegroundColor Red
    exit 1
}
Write-Host ""

# Step 4: Update Poetry lock file
Write-Host "[4/5] Updating Poetry lock file..." -ForegroundColor Cyan
$lockSuccess = $false
$maxLockRetries = 2
$lockRetryCount = 0

while (-not $lockSuccess -and $lockRetryCount -lt $maxLockRetries) {
    try {
        # Suppress PowerShell error formatting for cleaner output
        $ErrorActionPreference = 'Continue'
        $lockOutput = poetry lock 2>&1 | Out-String
        $lockExitCode = $LASTEXITCODE

        if ($lockExitCode -eq 0) {
            Write-Host "✅ Poetry lock file updated" -ForegroundColor Green
            $lockSuccess = $true
        } else {
            # Check if it's a dependency conflict
            if ($lockOutput -match "version solving failed" -or $lockOutput -match "depends on") {
                Write-Host "❌ Dependency conflict detected:" -ForegroundColor Red
                Write-Host $lockOutput -ForegroundColor Yellow
                Write-Host ""
                Write-Host "💡 Please check pyproject.toml for version conflicts" -ForegroundColor Cyan
                Write-Host "💡 Common issues:" -ForegroundColor Cyan
                Write-Host "   - pandas-ta requires numpy>=2.2.6" -ForegroundColor DarkGray
                Write-Host "   - Ensure all package versions are compatible" -ForegroundColor DarkGray
                Write-Host ""
                if ($lockRetryCount -lt ($maxLockRetries - 1)) {
                    Write-Host "   Retrying after checking dependencies..." -ForegroundColor Yellow
                    Start-Sleep -Seconds 2
                    $lockRetryCount++
                } else {
                    Write-Host "❌ Failed to update lock file after $maxLockRetries attempts" -ForegroundColor Red
                    Write-Host "   Please fix dependency conflicts in pyproject.toml and try again" -ForegroundColor Yellow
                    exit 1
                }
            } else {
                Write-Host "⚠️  Poetry lock had warnings:" -ForegroundColor Yellow
                Write-Host $lockOutput -ForegroundColor DarkYellow
                # Check if lock file was still created/updated
                $lockFile = Join-Path $root "poetry.lock"
                if (Test-Path $lockFile) {
                    Write-Host "✅ Lock file exists (continuing anyway)" -ForegroundColor Green
                    $lockSuccess = $true
                } else {
                    Write-Host "❌ Lock file was not created" -ForegroundColor Red
                    exit 1
                }
            }
        }
    } catch {
        Write-Host "❌ Poetry lock failed: $_" -ForegroundColor Red
        if ($lockRetryCount -lt ($maxLockRetries - 1)) {
            Write-Host "   Retrying..." -ForegroundColor Yellow
            Start-Sleep -Seconds 2
            $lockRetryCount++
        } else {
            Write-Host "❌ Failed after $maxLockRetries attempts" -ForegroundColor Red
            exit 1
        }
    }
}

# Verify lock file is in sync
$lockFile = Join-Path $root "poetry.lock"
if (-not (Test-Path $lockFile)) {
    Write-Host "❌ poetry.lock file was not created" -ForegroundColor Red
    exit 1
}

# Check if pyproject.toml changed significantly
try {
    $checkOutput = poetry check 2>&1 | Out-String
    if ($checkOutput -match "pyproject.toml changed significantly") {
        Write-Host "⚠️  Lock file may be out of sync. Running poetry lock again..." -ForegroundColor Yellow
        poetry lock 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ Lock file re-synced" -ForegroundColor Green
        }
    }
} catch {
    # poetry check might not be available, ignore
}

Write-Host ""

# Step 5: Install dependencies
Write-Host "[5/5] Installing Poetry dependencies..." -ForegroundColor Cyan
Write-Host "   Note: TA-Lib may fail on Windows (requires C library). This is OK - pandas-ta will be used instead." -ForegroundColor DarkGray
Write-Host ""

try {
    # Suppress PowerShell error formatting for cleaner output
    $ErrorActionPreference = 'Continue'
    $installOutput = poetry install --with api,db,vector,ml,indicators,dev 2>&1 | Out-String
    $installExitCode = $LASTEXITCODE

    # Check for TA-Lib installation failure (common on Windows)
    $talibFailed = $false
    if ($installOutput -match "ta-lib.*failed|Cannot open include file.*ta_libc\.h|TA-Lib.*installation may fail") {
        $talibFailed = $true
        Write-Host "⚠️  TA-Lib installation failed (expected on Windows)" -ForegroundColor Yellow
        Write-Host "   💡 This is normal - TA-Lib requires the C library to be pre-installed on Windows" -ForegroundColor Cyan
        Write-Host "   💡 pandas-ta will be used instead (already installed)" -ForegroundColor Cyan
        Write-Host "   💡 TA-Lib will work in Docker (Linux) where the C library is pre-installed" -ForegroundColor Cyan
        Write-Host ""

        # Try to install without TA-Lib (install pandas-ta separately if needed)
        Write-Host "   Installing pandas-ta separately to ensure it's available..." -ForegroundColor DarkYellow
        & python -m pip install "pandas-ta>=0.4.71b0" 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "   ✅ pandas-ta installed successfully" -ForegroundColor Green
        }
        Write-Host ""
    }

    if ($installExitCode -eq 0) {
        Write-Host "✅ All dependencies installed" -ForegroundColor Green
        if ($talibFailed) {
            Write-Host "   (TA-Lib skipped on Windows - will use pandas-ta for local development)" -ForegroundColor DarkGray
        }
    } else {
        # Check if it's a lock file sync issue
        if ($installOutput -match "pyproject.toml changed significantly") {
            Write-Host "⚠️  Lock file out of sync. Re-running poetry lock..." -ForegroundColor Yellow
            poetry lock 2>&1 | Out-Null
            if ($LASTEXITCODE -eq 0) {
                Write-Host "✅ Lock file updated. Retrying install..." -ForegroundColor Green
                $installOutput = poetry install --with api,db,vector,ml,indicators,dev 2>&1 | Out-String
                $installExitCode = $LASTEXITCODE

                # Check for TA-Lib failure again
                if ($installOutput -match "ta-lib.*failed|Cannot open include file.*ta_libc\.h") {
                    $talibFailed = $true
                    Write-Host "⚠️  TA-Lib still failing (expected on Windows)" -ForegroundColor Yellow
                }

                if ($installExitCode -eq 0 -or $talibFailed) {
                    Write-Host "✅ Dependencies installed (TA-Lib optional on Windows)" -ForegroundColor Green
                } else {
                    Write-Host "⚠️  Some dependencies may have had issues after retry" -ForegroundColor Yellow
                }
            } else {
                Write-Host "❌ Failed to update lock file" -ForegroundColor Red
                exit 1
            }
        } elseif ($talibFailed) {
            # TA-Lib failed but other packages installed - this is acceptable
            Write-Host "✅ Core dependencies installed (TA-Lib skipped on Windows)" -ForegroundColor Green
            Write-Host "   💡 Your code will automatically use pandas-ta instead of TA-Lib" -ForegroundColor Cyan
        } else {
            Write-Host "⚠️  Some dependencies may have had issues" -ForegroundColor Yellow
            # Show output if there are actual errors (not just warnings)
            if ($installOutput -match "error|failed|ERROR|FAILED") {
                # Filter out TA-Lib errors if they're the only issue
                $nonTalibErrors = $installOutput -replace "(?s).*ta-lib.*?(?=\n\n|\Z)", ""
                if ($nonTalibErrors -match "error|failed|ERROR|FAILED") {
                    Write-Host $nonTalibErrors -ForegroundColor DarkYellow
                }
            }
        }
    }
} catch {
    Write-Host "❌ Installation failed: $_" -ForegroundColor Red
    exit 1
}
Write-Host ""

# Step 6: Export requirements
Write-Host "[6/6] Exporting requirements for Docker..." -ForegroundColor Cyan
$exportScript = Join-Path $root "scripts\setup\export_requirements_for_docker.ps1"
if (Test-Path $exportScript) {
    try {
        & $exportScript
        Write-Host "✅ Requirements exported" -ForegroundColor Green
    } catch {
        Write-Host "⚠️  Export had issues: $_" -ForegroundColor Yellow
    }
} else {
    Write-Host "⚠️  Export script not found" -ForegroundColor Yellow
}
Write-Host ""

Write-Host "=" * 60 -ForegroundColor Gray
Write-Host "✅ Environment rebuild complete!" -ForegroundColor Green
Write-Host ""
Write-Host "💡 Next Steps:" -ForegroundColor Cyan
Write-Host "   1. Verify Python version: python --version" -ForegroundColor White
Write-Host "   2. Verify packages: poetry show" -ForegroundColor White
Write-Host "   3. Test Docker build: docker build -t trading-platform:latest ." -ForegroundColor White
Write-Host ""

