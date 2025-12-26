# ============================================================================
# Virtual Environment Cleanup Script
# Agentic mStock Trading Platform
# ============================================================================
# PURPOSE:
#   Comprehensive cleanup of virtual environments with options:
#   - Poetry virtual environments (project and cache)
#   - Old format date-based venvs (.venv-py3.12-*)
#   - New format date-based venvs (.venv-py312-*)
#
# USAGE:
#   .\scripts\setup\cleanup_venvs.ps1
#
# WHAT IT DOES:
#   1. Shows all virtual environments found
#   2. Presents menu with cleanup options (loops until 0 is selected)
#   3. Prompts for confirmation before deletion
#   4. Removes selected virtual environments
#   5. Shows summary and rescans environments
#   6. Shows menu again for additional operations
# ============================================================================

$ErrorActionPreference = 'Continue'

Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "  Virtual Environment Cleanup" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""

# Save original location and change to project root
$originalLocation = Get-Location
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
# Script is in scripts/setup/, so go up 2 levels to get project root
$setupPath = Split-Path -Parent $scriptPath  # scripts/
$projectRoot = Split-Path -Parent $setupPath  # project root
Set-Location $projectRoot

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

# Function to scan for all virtual environments
function Scan-Environments {
    param([string]$projectRoot)

    $poetryProjectEnvs = @()
    $poetryCacheEnvs = @()
    $otherEnvs = @()

    # Check Poetry project environment (.venv in project root)
    $poetryProjectVenv = Join-Path $projectRoot ".venv"
    if ((Test-Path $poetryProjectVenv) -and (Test-IsVirtualEnv $poetryProjectVenv)) {
        $poetryProjectEnvs += Get-Item $poetryProjectVenv
    }

    # Check Poetry cache (all environments, not just trading-platform)
    $cachePath = Join-Path $env:LOCALAPPDATA "pypoetry\Cache\virtualenvs"
    if (Test-Path $cachePath) {
        $allCacheEnvs = Get-ChildItem -Path $cachePath -Directory -ErrorAction SilentlyContinue
        foreach ($env in $allCacheEnvs) {
            if (Test-IsVirtualEnv $env.FullName) {
                $poetryCacheEnvs += $env
            }
        }
    }

    # Scan C drive for other virtual environments (excluding Poetry ones)
    Write-Host "  Scanning C drive for other virtual environments..." -ForegroundColor DarkGray
    $commonVenvNames = @("venv", ".venv", "env", ".env", "virtualenv", ".virtualenv")
    $scanPaths = @(
        "C:\Users\$env:USERNAME\*",
        "C:\Projects\*",
        "C:\Dev\*",
        "C:\Code\*",
        "C:\Work\*"
    )
    $maxDepth = 3
    $scannedCount = 0

    foreach ($basePath in $scanPaths) {
        $baseDir = Split-Path $basePath -Parent
        if (Test-Path $baseDir) {
            Get-ChildItem -Path $basePath -Directory -Recurse -Depth $maxDepth -ErrorAction SilentlyContinue | ForEach-Object {
                $scannedCount++
                if ($scannedCount % 200 -eq 0) {
                    Write-Host "    Scanned $scannedCount directories..." -ForegroundColor DarkGray
                }

                $dirName = $_.Name
                $isVenvName = $commonVenvNames | Where-Object { $dirName -like $_ }

                if ($isVenvName -or (Test-IsVirtualEnv $_.FullName)) {
                    # Skip if it's a Poetry environment
                    $isPoetryCache = $_.FullName -like "*pypoetry\Cache\virtualenvs*"
                    $isPoetryProject = $_.FullName -eq $poetryProjectVenv
                    # Skip if it's a pipx environment (pipx uses shared venvs for installed tools)
                    $isPipxEnv = $_.FullName -like "*pipx\*"

                    if (-not $isPoetryCache -and -not $isPoetryProject -and -not $isPipxEnv) {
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

    return @{
        PoetryProject = $poetryProjectEnvs
        PoetryCache = $poetryCacheEnvs
        OtherEnvs = $otherEnvs
    }
}

# Function to display environment summary
function Show-EnvironmentSummary {
    param($envData)

    $poetryProjectEnvs = $envData.PoetryProject
    $poetryCacheEnvs = $envData.PoetryCache
    $otherEnvs = $envData.OtherEnvs
    $totalFound = $poetryProjectEnvs.Count + $poetryCacheEnvs.Count + $otherEnvs.Count

    Write-Host "Found virtual environments:" -ForegroundColor Yellow
    Write-Host ""

    if ($poetryProjectEnvs.Count -gt 0) {
        Write-Host "  Poetry Project Environment (.venv): $($poetryProjectEnvs.Count)" -ForegroundColor White
        foreach ($env in $poetryProjectEnvs) {
            Write-Host "    - $($env.Name) (Path: $($env.FullName))" -ForegroundColor Gray
        }
    } else {
        Write-Host "  Poetry Project Environment (.venv): 0" -ForegroundColor Gray
    }

    if ($poetryCacheEnvs.Count -gt 0) {
        Write-Host "  Poetry Cache Environments: $($poetryCacheEnvs.Count)" -ForegroundColor White
        foreach ($env in $poetryCacheEnvs) {
            $color = if ($env.Name -like "trading-platform-*") { "Yellow" } else { "Cyan" }
            Write-Host "    - $($env.Name) (Path: $($env.FullName))" -ForegroundColor $color
        }
    } else {
        Write-Host "  Poetry Cache Environments: 0" -ForegroundColor Gray
    }

    if ($otherEnvs.Count -gt 0) {
        Write-Host "  Other Virtual Environments (C drive): $($otherEnvs.Count)" -ForegroundColor White
        foreach ($env in $otherEnvs) {
            Write-Host "    - $($env.Name) (Path: $($env.FullName))" -ForegroundColor Cyan
        }
    } else {
        Write-Host "  Other Virtual Environments (C drive): 0" -ForegroundColor Gray
    }

    if ($totalFound -eq 0) {
        Write-Host ""
        Write-Host "[INFO] No virtual environments found." -ForegroundColor Gray
        Write-Host ""
    }

    Write-Host ""
}

# Main loop - keep showing menu until user selects 0
$continueLoop = $true
while ($continueLoop) {
    # Rescan and show current environment list at the start of each loop iteration
    Write-Host "Scanning for virtual environments..." -ForegroundColor Yellow
    Write-Host ""
    $envData = Scan-Environments -projectRoot $projectRoot
    Show-EnvironmentSummary -envData $envData

    # Show menu options
    Write-Host "Cleanup Options:" -ForegroundColor Cyan
    Write-Host "  1. Delete Poetry environments only (project .venv + cache)" -ForegroundColor White
    Write-Host "  2. Delete Poetry cache environments only" -ForegroundColor White
    Write-Host "  3. Delete other virtual environments (C drive, non-Poetry)" -ForegroundColor White
    Write-Host "  4. Delete ALL environments (Poetry + Other)" -ForegroundColor White
    Write-Host "  5. Delete specific environment by name" -ForegroundColor White
    Write-Host "  0. Exit" -ForegroundColor White
    Write-Host ""

    $choice = Read-Host "Select option (0-5)"

    # Determine what to delete based on choice
    $deletePoetryProject = $false
    $deletePoetryCache = $false
    $deleteOtherEnvs = $false
    $deleteSpecificEnv = $null

    switch ($choice) {
        "0" {
            Write-Host ""
            Write-Host "Exiting cleanup script." -ForegroundColor Yellow
            Write-Host ""
            $continueLoop = $false
            continue
        }
        "1" {
            $deletePoetryProject = $true
            $deletePoetryCache = $true
            Write-Host ""
            Write-Host "Selected: Delete Poetry environments only (project .venv + cache)" -ForegroundColor Cyan
        }
        "2" {
            $deletePoetryCache = $true
            Write-Host ""
            Write-Host "Selected: Delete Poetry cache environments only" -ForegroundColor Cyan
        }
        "3" {
            $deleteOtherEnvs = $true
            Write-Host ""
            Write-Host "Selected: Delete other virtual environments (C drive, non-Poetry)" -ForegroundColor Cyan
        }
        "4" {
            $deletePoetryProject = $true
            $deletePoetryCache = $true
            $deleteOtherEnvs = $true
            Write-Host ""
            Write-Host "Selected: Delete ALL environments (Poetry + Other)" -ForegroundColor Cyan
        }
        "5" {
            Write-Host ""
            Write-Host "Selected: Delete specific environment by name" -ForegroundColor Cyan
            Write-Host ""
            $envName = Read-Host "Enter the environment name"

            if ([string]::IsNullOrWhiteSpace($envName)) {
                Write-Host "[ERROR] Environment name cannot be empty." -ForegroundColor Red
                Write-Host ""
                continue
            }

            # Search for the specific environment in multiple locations
            $specificEnvPath = $null
            $specificEnv = $null
            $envType = ""

            # 1. Check Poetry project environment (.venv)
            if ($envName -eq ".venv" -or $envName -like "*\.venv*") {
                $poetryProjectVenv = Join-Path $projectRoot ".venv"
                if (Test-Path $poetryProjectVenv -PathType Container) {
                    $specificEnv = Get-Item $poetryProjectVenv
                    $specificEnvPath = $poetryProjectVenv
                    $envType = "Poetry project venv"
                }
            }

            # 2. Check Poetry cache environments
            if (-not $specificEnv) {
                $cachePath = Join-Path $env:LOCALAPPDATA "pypoetry\Cache\virtualenvs"
                if (Test-Path $cachePath) {
                    # First try exact match
                    $cacheEnvPath = Join-Path $cachePath $envName
                    if (Test-Path $cacheEnvPath -PathType Container) {
                        $specificEnv = Get-Item $cacheEnvPath
                        $specificEnvPath = $cacheEnvPath
                        $envType = "Poetry cache venv"
                    } else {
                        # Search for partial matches in cache (e.g., "trading-platform" matches "trading-platform-YIe-h-_o-py3.12")
                        $allCacheEnvs = Get-ChildItem -Path $cachePath -Directory -ErrorAction SilentlyContinue
                        $matchingEnvs = @()
                        foreach ($cacheEnv in $allCacheEnvs) {
                            # Check if envName is contained in cache env name or vice versa
                            if ($cacheEnv.Name -like "*$envName*" -or $envName -like "*$($cacheEnv.Name)*") {
                                $matchingEnvs += $cacheEnv
                            }
                        }

                        if ($matchingEnvs.Count -eq 1) {
                            $specificEnv = $matchingEnvs[0]
                            $specificEnvPath = $specificEnv.FullName
                            $envType = "Poetry cache venv"
                        } elseif ($matchingEnvs.Count -gt 1) {
                            Write-Host "[ERROR] Multiple Poetry cache environments found matching '$envName':" -ForegroundColor Red
                            foreach ($env in $matchingEnvs) {
                                Write-Host "  - $($env.Name)" -ForegroundColor Gray
                            }
                            Write-Host ""
                            Write-Host "Please enter the exact environment name." -ForegroundColor Yellow
                            Write-Host ""
                            continue
                        }
                    }
                }
            }

            # 3. Check other environments (C drive scan)
            if (-not $specificEnv) {
                # Search in other environments found during scan (use envData from current scan)
                $otherEnvsList = $envData.OtherEnvs
                $matchingOtherEnvs = @()
                foreach ($otherEnv in $otherEnvsList) {
                    if ($otherEnv.Name -eq $envName -or $otherEnv.Name -like "*$envName*" -or $envName -like "*$($otherEnv.Name)*") {
                        $matchingOtherEnvs += $otherEnv
                    }
                }

                if ($matchingOtherEnvs.Count -eq 1) {
                    $specificEnv = $matchingOtherEnvs[0]
                    $specificEnvPath = $specificEnv.FullName
                    $envType = "Other venv"
                } elseif ($matchingOtherEnvs.Count -gt 1) {
                    Write-Host "[ERROR] Multiple other environments found matching '$envName':" -ForegroundColor Red
                    foreach ($env in $matchingOtherEnvs) {
                        Write-Host "  - $($env.Name) (Path: $($env.FullName))" -ForegroundColor Gray
                    }
                    Write-Host ""
                    Write-Host "Please enter the exact environment name or path." -ForegroundColor Yellow
                    Write-Host ""
                    continue
                }
            }

            if ($specificEnv -and $specificEnvPath) {
                $deleteSpecificEnv = $specificEnv
                Write-Host "[OK] Found $envType : $envName" -ForegroundColor Green
                Write-Host "  Path: $($deleteSpecificEnv.FullName)" -ForegroundColor Gray
                Write-Host "  Created: $($deleteSpecificEnv.CreationTime)" -ForegroundColor Gray
            } else {
                Write-Host "[ERROR] Environment not found: $envName" -ForegroundColor Red
                Write-Host "  Searched in:" -ForegroundColor Gray
                Write-Host "    - Poetry project: $projectRoot\.venv" -ForegroundColor Gray
                Write-Host "    - Poetry cache: $cachePath" -ForegroundColor Gray
                Write-Host "    - Other environments (C drive)" -ForegroundColor Gray
                Write-Host ""
                Write-Host "Available environments (from scan above):" -ForegroundColor Yellow
                Write-Host "  Check the environment list shown at the start of this menu." -ForegroundColor Gray
                Write-Host ""
                continue
            }
        }
        default {
            Write-Host ""
            Write-Host "[ERROR] Invalid option. Please select 0-5." -ForegroundColor Red
            Write-Host ""
            continue
        }
    }

    # Get current environment data
    $poetryProjectEnvs = $envData.PoetryProject
    $poetryCacheEnvs = $envData.PoetryCache
    $otherEnvs = $envData.OtherEnvs

    # Show what will be deleted
    $itemsToDelete = @()
    if ($deleteSpecificEnv) {
        # Option 5: Delete specific environment
        # Determine environment type
        $isPoetryProject = $deleteSpecificEnv.FullName -eq (Join-Path $projectRoot ".venv")
        $isPoetryCache = $deleteSpecificEnv.FullName -like "*pypoetry\Cache\virtualenvs\*"
        if ($isPoetryProject) {
            $itemsToDelete += "Poetry project: .venv"
        } elseif ($isPoetryCache) {
            $itemsToDelete += "Poetry cache: $($deleteSpecificEnv.Name)"
        } else {
            $itemsToDelete += "Other venv: $($deleteSpecificEnv.Name)"
        }
    } else {
        # Options 1-4: Delete by category
        if ($deletePoetryProject) {
            if ($poetryProjectEnvs.Count -gt 0) {
                $itemsToDelete += "Poetry project environment (.venv)"
            }
        }
        if ($deletePoetryCache) {
            foreach ($env in $poetryCacheEnvs) {
                $itemsToDelete += "Poetry cache: $($env.Name)"
            }
        }
        if ($deleteOtherEnvs) {
            foreach ($env in $otherEnvs) {
                $itemsToDelete += "Other venv: $($env.Name)"
            }
        }
    }

    # Check if there are items to delete (only skip if no items and not option 5 with specific env)
    if ($itemsToDelete.Count -eq 0) {
        Write-Host "[INFO] No items match the selected option." -ForegroundColor Gray
        Write-Host ""
        continue
    }

    Write-Host ""
    Write-Host "The following will be DELETED:" -ForegroundColor Yellow
    foreach ($item in $itemsToDelete) {
        Write-Host "  - $item" -ForegroundColor Red
    }
    Write-Host ""

    # Final confirmation
    $confirm = Read-Host "Are you sure you want to proceed? (yes/NO)"
    if ($confirm -ne "yes" -and $confirm -ne "y" -and $confirm -ne "YES" -and $confirm -ne "Y") {
        Write-Host ""
        Write-Host "Cleanup cancelled. No virtual environments were deleted." -ForegroundColor Yellow
        Write-Host ""
        continue
    }

    Write-Host ""
    Write-Host "Proceeding with cleanup..." -ForegroundColor Cyan
    Write-Host ""

    $deletedCount = 0
    $deletedItems = @()

    # 0. Remove specific environment (Option 5)
    if ($deleteSpecificEnv) {
        # Check if it's a Poetry cache venv or date-based venv
        $isPoetryCache = $deleteSpecificEnv.FullName -like "*pypoetry\Cache\virtualenvs\*"

        if ($isPoetryCache) {
            Write-Host "=== Removing Poetry cache environment ===" -ForegroundColor Yellow
        } else {
            Write-Host "=== Removing date-based environment ===" -ForegroundColor Yellow
        }
        Write-Host ""
        Write-Host "Deleting: $($deleteSpecificEnv.Name)" -ForegroundColor Gray
        Write-Host "  Path: $($deleteSpecificEnv.FullName)" -ForegroundColor DarkGray

        try {
            Remove-Item -Path $deleteSpecificEnv.FullName -Recurse -Force -ErrorAction Stop
            Write-Host "  [OK] Deleted: $($deleteSpecificEnv.Name)" -ForegroundColor Green
            $deletedCount++
            if ($isPoetryCache) {
                $deletedItems += "Poetry cache: $($deleteSpecificEnv.Name)"
            } else {
                $deletedItems += "Date-based venv: $($deleteSpecificEnv.Name)"
            }

            # If it was a Poetry cache venv, also clean up Poetry associations
            if ($isPoetryCache) {
                Write-Host "  [INFO] Cleaning up Poetry environment associations..." -ForegroundColor DarkGray
                try {
                    poetry env remove --all 2>&1 | Out-Null
                } catch {
                    # Ignore errors - Poetry might not have associations
                }
            }
        } catch {
            Write-Host "  [ERROR] Failed to delete: $($deleteSpecificEnv.Name) - $_" -ForegroundColor Red
        }
        Write-Host ""
    }

    # 2. Remove Poetry cache environments
    if ($deletePoetryCache) {
        Write-Host "=== Removing Poetry cache virtual environments ===" -ForegroundColor Yellow
        Write-Host ""

        if ($poetryCacheEnvs.Count -gt 0) {
            Write-Host "Found $($poetryCacheEnvs.Count) Poetry cache venv(s):" -ForegroundColor Gray
            foreach ($env in $poetryCacheEnvs) {
                Write-Host "  Deleting: $($env.Name)" -ForegroundColor Gray
                Write-Host "    Path: $($env.FullName)" -ForegroundColor DarkGray
                try {
                    Remove-Item -Path $env.FullName -Recurse -Force -ErrorAction Stop
                    Write-Host "    [OK] Deleted: $($env.Name)" -ForegroundColor Green
                    $deletedCount++
                    $deletedItems += "Poetry cache: $($env.Name)"
                } catch {
                    Write-Host "    [ERROR] Failed to delete: $($env.Name) - $_" -ForegroundColor Red
                }
            }
            Write-Host ""
            # Clean up Poetry associations
            Write-Host "  [INFO] Cleaning up Poetry environment associations..." -ForegroundColor DarkGray
            try {
                poetry env remove --all 2>&1 | Out-Null
            } catch {
                # Ignore errors
            }
        } else {
            Write-Host "  No Poetry cache venvs found" -ForegroundColor Gray
        }
        Write-Host ""
    }

    # 3. Remove other virtual environments (C drive, non-Poetry)
    if ($deleteOtherEnvs) {
        Write-Host "=== Removing other virtual environments (C drive, non-Poetry) ===" -ForegroundColor Yellow
        Write-Host ""

        if ($otherEnvs.Count -gt 0) {
            Write-Host "Found $($otherEnvs.Count) other virtual environment(s):" -ForegroundColor Gray
            foreach ($env in $otherEnvs) {
                Write-Host "  Deleting: $($env.Name)" -ForegroundColor Gray
                Write-Host "    Path: $($env.FullName)" -ForegroundColor DarkGray
                try {
                    Remove-Item -Path $env.FullName -Recurse -Force -ErrorAction Stop
                    Write-Host "    [OK] Deleted: $($env.Name)" -ForegroundColor Green
                    $deletedCount++
                    $deletedItems += "Other venv: $($env.Name)"
                } catch {
                    Write-Host "    [ERROR] Failed to delete: $($env.Name) - $_" -ForegroundColor Red
                }
            }
        } else {
            Write-Host "  No other virtual environments found" -ForegroundColor Gray
        }
        Write-Host ""
    }

    # 4. Final verification
    Write-Host "=== Final Poetry environment list ===" -ForegroundColor Yellow
    try {
        $finalList = poetry env list 2>&1
        if ($finalList) {
            Write-Host $finalList
        } else {
            Write-Host "  (none found - all deleted)" -ForegroundColor Green
        }
    } catch {
        Write-Host "  Could not list environments: $_" -ForegroundColor Yellow
    }
    Write-Host ""

    # Summary
    Write-Host "===================================================================" -ForegroundColor Cyan
    Write-Host "  Cleanup Summary" -ForegroundColor Cyan
    Write-Host "===================================================================" -ForegroundColor Cyan
    Write-Host ""
    if ($deletedCount -gt 0) {
        Write-Host "[OK] Deleted $deletedCount item(s):" -ForegroundColor Green
        foreach ($item in $deletedItems) {
            Write-Host "   - $item" -ForegroundColor Gray
        }
    } else {
        Write-Host "[INFO] No virtual environments were deleted." -ForegroundColor Gray
    }
    Write-Host ""

    # Rescan environments after deletion (will be displayed at start of next loop iteration)
    Write-Host "Rescanning environments..." -ForegroundColor DarkGray
    Write-Host ""
    $envData = Scan-Environments -projectRoot $projectRoot

    if (($envData.PoetryProject.Count + $envData.PoetryCache.Count + $envData.OtherEnvs.Count) -eq 0) {
        Write-Host "[INFO] All virtual environments have been deleted." -ForegroundColor Green
        Write-Host ""
    }

    # Show separator before next menu iteration
    Write-Host "===================================================================" -ForegroundColor Cyan
    Write-Host ""
}

# Restore original location
Set-Location $originalLocation
