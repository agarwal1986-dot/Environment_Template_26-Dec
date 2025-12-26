# ============================================================================
# list_all_envs.ps1
# Agentic mStock Trading Platform - Virtual Environment Inventory Script
# PowerShell Script
# ============================================================================
# PURPOSE:
#   This script scans and lists all virtual environments found on the system,
#   categorizing them into project environments and other environments.
#   Useful for understanding what Python environments exist and managing them.
#
# WHAT IT DOES:
#   1. Lists Poetry project environment (.venv in project root)
#   2. Lists Poetry cache environments (from %LOCALAPPDATA%\pypoetry\Cache\virtualenvs)
#   3. Lists other project environments (other venvs in project root)
#   4. Scans C drive for additional virtual environments (common locations)
#   5. Displays summary with counts and sizes
#
# USAGE:
#   Run from project root:
#     .\scripts\setup\list_all_envs.ps1
#
#   Or from anywhere:
#     powershell -ExecutionPolicy Bypass -File scripts\setup\list_all_envs.ps1
#
# OUTPUT:
#   - Project Environments:
#     * Poetry Project (.venv): In-project virtual environment
#     * Poetry Cache: Virtual environments in Poetry cache
#     * Other Project Envs: Other venvs found in project root
#   - Other Environments: Virtual environments found elsewhere on C drive
#   - Summary: Total count and breakdown by category
#
# NOTE:
#   - Scans common locations on C drive (Users, Projects, Dev, Code, Work)
#   - Limits scan depth to 3 levels to avoid very long scans
#   - Identifies venvs by checking for pyvenv.cfg or activation scripts
#   - Shows size, creation date, and path for each environment
#   - Poetry cache environments can be cleaned up if not needed
#   - Automatically excludes pipx environments (system-level tool environments)
# ============================================================================

Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "  Virtual Environment Inventory" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""

# Helper function to check if a directory is a virtual environment
function Test-IsVirtualEnv {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return $false }
    # Check for common venv indicators
    $pyvenvCfg = Join-Path $Path "pyvenv.cfg"
    $activateScript = Join-Path $Path "Scripts\Activate.ps1"
    $binActivate = Join-Path $Path "bin\activate"
    return (Test-Path $pyvenvCfg) -or (Test-Path $activateScript) -or (Test-Path $binActivate)
}

# Get project root
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$setupPath = Split-Path -Parent $scriptPath
$projectRoot = Split-Path -Parent $setupPath

# ============================================================================
# SECTION 1: Project Environments
# ============================================================================
Write-Host "=== PROJECT ENVIRONMENTS ===" -ForegroundColor Cyan
Write-Host ""

# 1.1 Poetry Project Environment (.venv in project root)
Write-Host "  1. Poetry Project Environment (.venv)" -ForegroundColor Yellow
$poetryProjectVenv = Join-Path $projectRoot ".venv"
$poetryProjectExists = $false
if (Test-Path $poetryProjectVenv) {
    if (Test-IsVirtualEnv $poetryProjectVenv) {
        $poetryProjectExists = $true
        $size = (Get-ChildItem $poetryProjectVenv -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB
        Write-Host "     .venv" -ForegroundColor Green
        Write-Host "       Path: $poetryProjectVenv" -ForegroundColor Gray
        Write-Host "       Created: $((Get-Item $poetryProjectVenv).CreationTime)" -ForegroundColor Gray
        Write-Host "       Size: $([math]::Round($size, 2)) MB" -ForegroundColor Gray
    }
}
if (-not $poetryProjectExists) {
    Write-Host "     None found" -ForegroundColor Gray
}
Write-Host ""

# 1.2 Poetry Cache Virtual Environments
Write-Host "  2. Poetry Cache Environments" -ForegroundColor Yellow
$cachePath = Join-Path $env:LOCALAPPDATA "pypoetry\Cache\virtualenvs"
$poetryCacheEnvs = @()
if (Test-Path $cachePath) {
    $allCacheEnvs = Get-ChildItem -Path $cachePath -Directory -ErrorAction SilentlyContinue
    foreach ($env in $allCacheEnvs) {
        if (Test-IsVirtualEnv $env.FullName) {
            $poetryCacheEnvs += $env
        }
    }
}

if ($poetryCacheEnvs.Count -gt 0) {
    foreach ($env in $poetryCacheEnvs) {
        $size = (Get-ChildItem $env.FullName -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB
        $color = if ($env.Name -like "trading-platform-*") { "Yellow" } else { "Cyan" }
        Write-Host "     $($env.Name)" -ForegroundColor $color
        Write-Host "       Path: $($env.FullName)" -ForegroundColor Gray
        Write-Host "       Created: $($env.CreationTime)" -ForegroundColor Gray
        Write-Host "       Size: $([math]::Round($size, 2)) MB" -ForegroundColor Gray
    }
} else {
    Write-Host "     None found" -ForegroundColor Gray
}
Write-Host ""

# 1.3 Other Project Environments (other venvs in project root, excluding .venv)
Write-Host "  3. Other Project Environments" -ForegroundColor Yellow
$otherProjectEnvs = @()
if (Test-Path $projectRoot) {
    $projectDirs = Get-ChildItem -Path $projectRoot -Directory -ErrorAction SilentlyContinue
    foreach ($dir in $projectDirs) {
        # Skip .venv (already counted) and common non-venv directories
        if ($dir.Name -eq ".venv" -or
            $dir.Name -eq ".git" -or
            $dir.Name -eq "node_modules" -or
            $dir.Name -like "__pycache__" -or
            $dir.Name -like "*.egg-info") {
            continue
        }

        # Check if it's a virtual environment
        if (Test-IsVirtualEnv $dir.FullName) {
            $otherProjectEnvs += $dir
        }
    }
}

if ($otherProjectEnvs.Count -gt 0) {
    foreach ($env in $otherProjectEnvs) {
        $size = (Get-ChildItem $env.FullName -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB
        Write-Host "     $($env.Name)" -ForegroundColor Cyan
        Write-Host "       Path: $($env.FullName)" -ForegroundColor Gray
        Write-Host "       Created: $($env.CreationTime)" -ForegroundColor Gray
        Write-Host "       Size: $([math]::Round($size, 2)) MB" -ForegroundColor Gray
    }
} else {
    Write-Host "     None found" -ForegroundColor Gray
}
Write-Host ""

# ============================================================================
# SECTION 2: All Other Environments on C Drive
# ============================================================================
Write-Host "=== ALL OTHER ENVIRONMENTS ON C DRIVE ===" -ForegroundColor Cyan
Write-Host "  Scanning C drive for virtual environments (this may take a while)..." -ForegroundColor DarkGray

$otherEnvs = @()
$commonVenvNames = @("venv", ".venv", "env", ".env", "virtualenv", ".virtualenv", "venv-*", ".venv-*")

# Scan common locations and patterns
$scanPaths = @(
    "C:\Users\$env:USERNAME\*",
    "C:\Projects\*",
    "C:\Dev\*",
    "C:\Code\*",
    "C:\Work\*"
)

$maxDepth = 3  # Limit depth to avoid very long scans
$scannedCount = 0

foreach ($basePath in $scanPaths) {
    $baseDir = Split-Path $basePath -Parent
    if (Test-Path $baseDir) {
        Get-ChildItem -Path $basePath -Directory -Recurse -Depth $maxDepth -ErrorAction SilentlyContinue | ForEach-Object {
            $scannedCount++
            if ($scannedCount % 100 -eq 0) {
                Write-Host "    Scanned $scannedCount directories..." -ForegroundColor DarkGray
            }

            $dirName = $_.Name
            # Check if name matches common venv patterns
            $isVenvName = $commonVenvNames | Where-Object { $dirName -like $_ }

            if ($isVenvName -or (Test-IsVirtualEnv $_.FullName)) {
                # Skip if it's a Poetry environment
                $isPoetryCache = $_.FullName -like "*pypoetry\Cache\virtualenvs*"
                $isPoetryProject = $_.FullName -eq $poetryProjectVenv
                # Skip if it's a pipx environment (pipx uses shared venvs for installed tools)
                $isPipxEnv = $_.FullName -like "*pipx\*"
                $isOtherProject = $otherProjectEnvs | Where-Object { $_.FullName -eq $_.FullName }

                # Only include if it's not a project environment, Poetry environment, or pipx environment
                if (-not $isPoetryCache -and -not $isPoetryProject -and -not $isPipxEnv -and -not $isOtherProject) {
                    # Check if already added (avoid duplicates)
                    $exists = $otherEnvs | Where-Object { $_.FullName -eq $_.FullName }
                    if (-not $exists) {
                        $otherEnvs += $_
                    }
                }
            }
        }
    }
}

if ($otherEnvs.Count -gt 0) {
    Write-Host "  Found $($otherEnvs.Count) other virtual environment(s):" -ForegroundColor White
    Write-Host ""
    foreach ($env in $otherEnvs) {
        $size = (Get-ChildItem $env.FullName -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB
        Write-Host "  $($env.Name)" -ForegroundColor Cyan
        Write-Host "    Path: $($env.FullName)" -ForegroundColor Gray
        Write-Host "    Created: $($env.CreationTime)" -ForegroundColor Gray
        Write-Host "    Size: $([math]::Round($size, 2)) MB" -ForegroundColor Gray
        Write-Host ""
    }
} else {
    Write-Host "  None found" -ForegroundColor Gray
    Write-Host ""
}

# ============================================================================
# SUMMARY
# ============================================================================
Write-Host "=== Summary ===" -ForegroundColor Cyan
$poetryProjectCount = if ($poetryProjectExists) { 1 } else { 0 }
$poetryCacheCount = $poetryCacheEnvs.Count
$otherProjectCount = $otherProjectEnvs.Count
$otherCount = $otherEnvs.Count
$totalCount = $poetryProjectCount + $poetryCacheCount + $otherProjectCount + $otherCount

Write-Host "  Project Environments:" -ForegroundColor Yellow
Write-Host "    - Poetry Project (.venv): $poetryProjectCount" -ForegroundColor $(if ($poetryProjectCount -gt 0) { "Green" } else { "Gray" })
Write-Host "    - Poetry Cache: $poetryCacheCount" -ForegroundColor $(if ($poetryCacheCount -gt 0) { "Yellow" } else { "Gray" })
Write-Host "    - Other Project Envs: $otherProjectCount" -ForegroundColor $(if ($otherProjectCount -gt 0) { "Cyan" } else { "Gray" })
Write-Host "  Other Environments (C drive): $otherCount" -ForegroundColor $(if ($otherCount -gt 0) { "Cyan" } else { "Gray" })
Write-Host "  Total: $totalCount" -ForegroundColor White
Write-Host ""

if ($poetryCacheCount -gt 0) {
    Write-Host "⚠️  Note: Poetry cache venvs can be cleaned up if not needed." -ForegroundColor Yellow
    Write-Host "   Run: .\scripts\setup\cleanup_venvs.ps1" -ForegroundColor Cyan
    Write-Host ""
}

