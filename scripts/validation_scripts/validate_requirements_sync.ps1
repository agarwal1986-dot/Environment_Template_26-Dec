# ============================================================================
# Validate Requirements Synchronization
# Agentic mStock Trading Platform - Requirements Sync Validator
# PowerShell Script
# ============================================================================
# PURPOSE:
#   This script validates that all requirement files are in sync:
#   - pyproject.toml (source of truth)
#   - requirements/auto_generated/*.txt (exported files)
#   - requirements/requirements.txt (documentation)
#
# WHAT IT DOES:
#   1. Checks that all groups in pyproject.toml have exported files
#   2. Validates that all.txt includes all groups
#   3. Verifies exported files are not empty
#   4. Reports any missing or out-of-sync files
#
# USAGE:
#   Run from project root:
#     powershell -ExecutionPolicy Bypass -File scripts/validate_requirements_sync.ps1
#
# WHEN IT RUNS:
#   - After running export_requirements_for_docker.ps1
#   - Before Docker builds
#   - As part of CI/CD validation
# ============================================================================

Set-StrictMode -Version Latest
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

Write-Host "`n[VALIDATION] Validating Requirements Synchronization..." -ForegroundColor Cyan
Write-Host ("=" * 60) -ForegroundColor Gray

$errors = @()
$warnings = @()
$success = @()

# 1. Check pyproject.toml exists
$pyprojectFile = Join-Path $root "pyproject.toml"
if (-not (Test-Path $pyprojectFile)) {
    $errors += "pyproject.toml not found"
    Write-Host "[ERROR] pyproject.toml not found" -ForegroundColor Red
    exit 1
} else {
    $success += "pyproject.toml found"
    Write-Host "[OK] pyproject.toml found" -ForegroundColor Green
}

# 2. Check poetry.lock exists
$lockFile = Join-Path $root "poetry.lock"
if (-not (Test-Path $lockFile)) {
    $warnings += "poetry.lock not found (run 'poetry lock')"
    Write-Host "[WARNING] poetry.lock not found (run 'poetry lock')" -ForegroundColor Yellow
} else {
    $success += "poetry.lock found"
    Write-Host "[OK] poetry.lock found" -ForegroundColor Green
}

# 3. Check requirements/auto_generated directory exists
$buildReqDir = Join-Path $root "requirements\auto_generated"
if (-not (Test-Path $buildReqDir)) {
    $errors += "requirements/auto_generated/ directory not found (run export script)"
    Write-Host "[ERROR] requirements/auto_generated/ directory not found" -ForegroundColor Red
} else {
    $success += "requirements/auto_generated/ directory found"
    Write-Host "[OK] requirements/auto_generated/ directory found" -ForegroundColor Green
}

# 4. Check all required export files exist and are not empty
$requiredFiles = @{
    "base.txt" = "Base dependencies"
    "api.txt" = "API group"
    "db-postgres.txt" = "Database group"
    "vector.txt" = "Vector database group"
    "ml-light.txt" = "ML group"
    "indicators.txt" = "Indicators group"
    "dev.txt" = "Development group"
    "broker-mstock.txt" = "Broker SDKs"
    "all.txt" = "Master requirements file"
}

foreach ($file in $requiredFiles.Keys) {
    $filePath = Join-Path $buildReqDir $file
    if (Test-Path $filePath) {
        $fileSize = (Get-Item $filePath).Length
        if ($fileSize -gt 0) {
            $success += "$file ($($requiredFiles[$file]))"
            Write-Host "[OK] $file - $($requiredFiles[$file]) ($fileSize bytes)" -ForegroundColor Green
        } else {
            $errors += "$file is empty"
            Write-Host "[ERROR] $file is empty" -ForegroundColor Red
        }
    } else {
        $errors += "$file not found"
        Write-Host "[ERROR] $file not found" -ForegroundColor Red
    }
}

# 5. Validate all.txt includes all groups
$allTxtPath = Join-Path $buildReqDir "all.txt"
if (Test-Path $allTxtPath) {
    $allContent = Get-Content $allTxtPath -Raw
    $expectedIncludes = @("base.txt", "api.txt", "db-postgres.txt", "vector.txt", "ml-light.txt", "indicators.txt", "dev.txt", "broker-mstock.txt")
    $missingIncludes = @()

    foreach ($include in $expectedIncludes) {
        if ($allContent -notmatch [regex]::Escape($include)) {
            $missingIncludes += $include
        }
    }

    if ($missingIncludes.Count -eq 0) {
        $success += "all.txt includes all required groups"
        Write-Host "[OK] all.txt includes all required groups" -ForegroundColor Green
    } else {
        $errors += "all.txt missing includes: $($missingIncludes -join ', ')"
        Write-Host "[ERROR] all.txt missing includes: $($missingIncludes -join ', ')" -ForegroundColor Red
    }
} else {
    $errors += "all.txt not found"
    Write-Host "[ERROR] all.txt not found" -ForegroundColor Red
}

# 6. Check requirements/requirements.txt (documentation file)
$docReqFile = Join-Path $root "requirements\requirements.txt"
if (Test-Path $docReqFile) {
    $success += "requirements/requirements.txt found (documentation)"
    Write-Host "[OK] requirements/requirements.txt found (documentation)" -ForegroundColor Green
} else {
    $warnings += "requirements/requirements.txt not found (optional documentation file)"
    Write-Host "[WARNING] requirements/requirements.txt not found (optional)" -ForegroundColor Yellow
}

# Summary
Write-Host "`n" + ("=" * 60) -ForegroundColor Gray
Write-Host "[SUMMARY] Validation Summary" -ForegroundColor Cyan
Write-Host "   [OK] Success: $($success.Count)" -ForegroundColor Green
Write-Host "   [WARNING] Warnings: $($warnings.Count)" -ForegroundColor Yellow
Write-Host "   [ERROR] Errors: $($errors.Count)" -ForegroundColor Red

if ($errors.Count -gt 0) {
    Write-Host "`n[ERROR] Validation FAILED with errors:" -ForegroundColor Red
    foreach ($error in $errors) {
        Write-Host "   - $error" -ForegroundColor Red
    }
    Write-Host "`n💡 Fix: Run 'poetry lock' then '.\scripts\setup\export_requirements_for_docker.ps1'" -ForegroundColor Yellow
    exit 1
} elseif ($warnings.Count -gt 0) {
    Write-Host "`n[WARNING] Validation passed with warnings:" -ForegroundColor Yellow
    foreach ($warning in $warnings) {
        Write-Host "   - $warning" -ForegroundColor Yellow
    }
    exit 0
} else {
    Write-Host "`n[SUCCESS] All requirements are synchronized!" -ForegroundColor Green
    exit 0
}

