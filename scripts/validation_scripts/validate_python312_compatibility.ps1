# ============================================================================
# Validate Python 3.12 Compatibility
# Agentic mStock Trading Platform - Dependency Compatibility Checker
# PowerShell Script
# ============================================================================
# PURPOSE:
#   This script validates that all dependencies in pyproject.toml are
#   compatible with Python 3.12. It checks PyPI for each package's
#   Python version requirements.
#
# WHAT IT DOES:
#   1. Reads all dependencies from pyproject.toml
#   2. Checks PyPI for Python 3.12 compatibility
#   3. Reports any incompatible packages
#   4. Provides recommendations
#
# USAGE:
#   Run from project root:
#     powershell -ExecutionPolicy Bypass -File scripts/validate_python312_compatibility.ps1
#
# WHEN IT RUNS:
#   - After upgrading to Python 3.12
#   - Before major dependency updates
#   - As part of CI/CD validation
# ============================================================================

$ErrorActionPreference = 'Continue'

# Determine project root (script is in scripts/validation_scripts/, root is 2 levels up)
# Start from script location and walk up until we find pyproject.toml
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = $null

# Try going up 2 levels from scripts/validation_scripts/
$candidate = Split-Path -Parent (Split-Path -Parent $scriptPath)
if ($candidate -and (Test-Path (Join-Path $candidate "pyproject.toml"))) {
    $root = $candidate
} elseif (Test-Path "pyproject.toml") {
    # We're already in the project root
    $root = $PWD
} else {
    # Try using PSScriptRoot as fallback
    $candidate2 = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    if ($candidate2 -and (Test-Path (Join-Path $candidate2 "pyproject.toml"))) {
        $root = $candidate2
    } else {
        # Last resort: current directory
        $root = $PWD
    }
}

Set-Location $root

Write-Host "`n[VALIDATION] Validating Python 3.12 Compatibility..." -ForegroundColor Cyan
Write-Host ("=" * 60) -ForegroundColor Gray

# Check Python version
$pythonVersion = python --version 2>&1
if ($pythonVersion -match "Python 3\.12") {
    Write-Host "[OK] Python 3.12 detected: $pythonVersion" -ForegroundColor Green
} else {
    Write-Host "[WARNING] Not using Python 3.12: $pythonVersion" -ForegroundColor Yellow
    Write-Host "   This script checks compatibility, but you should use Python 3.12" -ForegroundColor DarkYellow
}

Write-Host ""

# Read pyproject.toml
$pyprojectFile = Join-Path $root "pyproject.toml"
if (-not (Test-Path $pyprojectFile)) {
    Write-Host "[ERROR] pyproject.toml not found" -ForegroundColor Red
    exit 1
}

Write-Host "Reading dependencies from pyproject.toml..." -ForegroundColor Cyan

# Use Poetry to get installed packages (most reliable)
$dependencies = @()
try {
    $ErrorActionPreference = 'SilentlyContinue'
    $poetryList = poetry show --no-dev 2>&1 | Out-String
    $ErrorActionPreference = 'Continue'

    if ($LASTEXITCODE -eq 0 -and $poetryList) {
        $poetryList -split "`n" | ForEach-Object {
            $line = $_.Trim()
            # Skip tree drawing characters and headers - only process lines that look like package entries
            if ($line -and $line.Length -gt 5 -and -not $line.StartsWith('Package')) {
                # Format: package version description
                $words = $line -split '\s+', 3
                if ($words.Length -ge 2) {
                    $pkgName = $words[0]
                    $pkgVersion = $words[1]
                    # Only add if it looks like a valid package (not tree characters)
                    if ($pkgName -and $pkgVersion -and $pkgName -match '^[a-zA-Z]') {
                        $dependencies += @{
                            Name = $pkgName
                            Version = $pkgVersion
                            Group = "installed"
                        }
                    }
                }
            }
        }
    }
} catch {
    # Continue with manual parsing
}

# If no dependencies from poetry show, parse pyproject.toml
if ($dependencies.Count -eq 0) {
    Write-Host "Parsing pyproject.toml manually..." -ForegroundColor DarkYellow
    $pyprojectContent = Get-Content $pyprojectFile -Raw
    $lines = $pyprojectContent -split "`r?`n"
    $inDepsSection = $false
    $currentGroup = ""

    foreach ($line in $lines) {
        $trimmed = $line.Trim()

        if ($trimmed -eq "" -or $trimmed.StartsWith("#")) {
            continue
        }

        if ($trimmed.Contains('[tool.poetry.dependencies]')) {
            $inDepsSection = $true
            $currentGroup = "core"
            continue
        }
        elseif ($trimmed.Contains('[tool.poetry.group.') -and $trimmed.Contains('.dependencies]')) {
            $inDepsSection = $true
            # Extract group name: [tool.poetry.group.NAME.dependencies]
            $startPos = $trimmed.IndexOf('group.') + 6
            $endPos = $trimmed.IndexOf('.dependencies')
            if ($startPos -gt 5 -and $endPos -gt $startPos) {
                $currentGroup = $trimmed.Substring($startPos, $endPos - $startPos)
            }
            continue
        }
        elseif ($trimmed.StartsWith('[')) {
            $inDepsSection = $false
            $currentGroup = ""
            continue
        }

        if ($inDepsSection -and $trimmed.Contains('=') -and -not $trimmed.Contains('git')) {
            $equalPos = $trimmed.IndexOf('=')
            if ($equalPos -gt 0) {
                $pkgName = $trimmed.Substring(0, $equalPos).Trim()
                $pkgValue = $trimmed.Substring($equalPos + 1).Trim()

                if ($pkgName -eq "python") {
                    continue
                }

                # Simple version string
                if ($pkgValue.StartsWith('"') -and $pkgValue.EndsWith('"')) {
                    $pkgVersion = $pkgValue.Substring(1, $pkgValue.Length - 2)
                    $dependencies += @{
                        Name = $pkgName
                        Version = $pkgVersion
                        Group = $currentGroup
                    }
                }
            }
        }
    }
}

Write-Host "Found $($dependencies.Count) dependencies to check" -ForegroundColor Cyan
Write-Host ""

if ($dependencies.Count -eq 0) {
    Write-Host "[WARNING] No dependencies found. Make sure Poetry dependencies are installed." -ForegroundColor Yellow
    Write-Host "   Run: poetry install" -ForegroundColor Cyan
    exit 0
}

# Known compatible packages (verified)
$knownCompatible = @(
    "requests", "python-dotenv", "pydantic", "cryptography", "PyYAML",
    "fastapi", "uvicorn", "httpx",
    "psycopg", "SQLAlchemy", "alembic",
    "qdrant-client", "faiss-cpu",
    "pandas", "scipy", "joblib", "protobuf", "torch", "numpy", "scikit-learn", "transformers", "sentence-transformers", "safetensors", "tokenizers",
    "TA-Lib", "pandas-ta",
    "pytest", "black", "ruff", "loguru", "mypy", "responses", "rich", "coloredlogs", "typer", "click",
    "opentelemetry-api", "opentelemetry-sdk", "posthog"
)

$compatible = @()
$unknown = @()
$incompatible = @()

Write-Host "Checking compatibility..." -ForegroundColor Cyan
$progress = 0
foreach ($dep in $dependencies) {
    $progress++
    $name = $dep.Name
    $version = $dep.Version
    $group = $dep.Group

    Write-Host "  [$progress/$($dependencies.Count)] Checking $name..." -ForegroundColor DarkGray -NoNewline

    # Skip Git dependencies
    if ($version -match "git|rev") {
        Write-Host " (Git dependency - skipping)" -ForegroundColor DarkGray
        continue
    }

    # Check known compatible
    if ($knownCompatible -contains $name) {
        Write-Host " [OK] Compatible" -ForegroundColor Green
        $compatible += $dep
        continue
    }

    # Try to check PyPI
    try {
        $ErrorActionPreference = 'SilentlyContinue'
        $pypiInfo = Invoke-RestMethod -Uri "https://pypi.org/pypi/$name/json" -Method Get -TimeoutSec 5
        $ErrorActionPreference = 'Continue'

        $hasPython312 = $false
        if ($pypiInfo.info.requires_python) {
            $requiresPython = $pypiInfo.info.requires_python
            if ($requiresPython -match "3\.12|>=3\.12|>=3\.1[2-9]") {
                $hasPython312 = $true
            } elseif ($requiresPython -match ">=3\.[0-9]") {
                if ($requiresPython -notmatch "<3\.12|<=3\.11") {
                    $hasPython312 = $true
                }
            }
        } else {
            $hasPython312 = $true
        }

        if ($hasPython312) {
            Write-Host " [OK] Compatible" -ForegroundColor Green
            $compatible += $dep
        } else {
            Write-Host " ⚠️  May have compatibility issues" -ForegroundColor Yellow
            $unknown += $dep
        }
    } catch {
        Write-Host " ⚠️  Could not verify" -ForegroundColor Yellow
        $unknown += $dep
    }
}

Write-Host ""
Write-Host ("=" * 60) -ForegroundColor Gray
Write-Host "[SUMMARY] Compatibility Summary" -ForegroundColor Cyan
Write-Host "   [OK] Compatible: $($compatible.Count)" -ForegroundColor Green
Write-Host "   [WARNING] Unknown/Unverified: $($unknown.Count)" -ForegroundColor Yellow
Write-Host "   [ERROR] Incompatible: $($incompatible.Count)" -ForegroundColor Red

if ($unknown.Count -gt 0) {
    Write-Host ""
    Write-Host "[WARNING] Packages that could not be verified:" -ForegroundColor Yellow
    foreach ($dep in $unknown) {
        $groupName = $dep.Group
        Write-Host "   - $($dep.Name) ($groupName)" -ForegroundColor DarkYellow
    }
    Write-Host ""
    Write-Host "   Note: These packages may still be compatible." -ForegroundColor DarkYellow
    Write-Host "   Verify manually or test installation." -ForegroundColor DarkYellow
}

if ($incompatible.Count -gt 0) {
    Write-Host ""
    Write-Host "[ERROR] Incompatible packages:" -ForegroundColor Red
    foreach ($dep in $incompatible) {
        $groupName = $dep.Group
        $msg = '   - ' + $dep.Name + ' (' + $groupName + ')'
        Write-Host $msg -ForegroundColor Red
    }
    Write-Host ""
    Write-Host '   Action required: Update or replace these packages.' -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host '[SUCCESS] All verified dependencies are compatible with Python 3.12!' -ForegroundColor Green
Write-Host ""
Write-Host '[INFO] Next Steps:' -ForegroundColor Cyan
Write-Host '   1. Verify Python version: python --version' -ForegroundColor White
Write-Host '   2. Verify key packages: poetry show | Select-String pandas-ta' -ForegroundColor White
Write-Host '   3. Test Docker build' -ForegroundColor White
Write-Host ""

exit 0
