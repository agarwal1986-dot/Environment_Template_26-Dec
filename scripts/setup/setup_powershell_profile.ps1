# ============================================================================
# PowerShell Profile Setup Script
# Agentic mStock Trading Platform - Complete Profile Setup
# ============================================================================
# PURPOSE:
#   This script sets up your PowerShell profile with all shortcuts and
#   functions needed for the Agentic mStock Trading Platform.
#
# MODES:
#   1. Incremental (default): Adds missing components to existing profile
#   2. Rebuild (-Rebuild): Backs up and recreates profile from scratch
#
# COMPONENTS ADDED:
#   - ProjectRoot variable and helper functions
#   - Docker Compose shortcuts (dcb, dcu, dcd, dcps, dcl, dclg, etc.)
#   - Driver script shortcuts (setup, setup-test, setup-nodocker)
#   - Virtual environment functions (venva, venvd, env_info)
#
# USAGE:
#   Normal setup (adds missing components):
#     .\scripts\setup\setup_powershell_profile.ps1
#
#   Rebuild completely (backup + fresh profile):
#     .\scripts\setup\setup_powershell_profile.ps1 -Rebuild
#
#   With custom project root:
#     .\scripts\setup\setup_powershell_profile.ps1 -ProjectRoot "C:\Your\Path"
#
# AFTER RUNNING:
#   Reload profile: . $PROFILE
#   Or restart PowerShell
# ============================================================================

param(
    [string]$ProjectRoot = "",
    [switch]$Rebuild,
    [switch]$Force
)

# Helper function to find PowerShell profile path
function Get-ProfilePath {
$possiblePaths = @(
    "$env:USERPROFILE\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1",
    "$env:USERPROFILE\Documents\PowerShell\Microsoft.PowerShell_profile.ps1",
    "$env:USERPROFILE\OneDrive\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1",
    "$env:USERPROFILE\OneDrive\Documents\PowerShell\Microsoft.PowerShell_profile.ps1"
)

foreach ($path in $possiblePaths) {
    if (Test-Path $path) {
            return $path
    }
}

    # Default path if none found
    $defaultPath = "$env:USERPROFILE\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1"
    $defaultDir = Split-Path -Parent $defaultPath
    if (-not (Test-Path $defaultDir)) {
        New-Item -Path $defaultDir -ItemType Directory -Force | Out-Null
    }
    return $defaultPath
}

# Helper function to remove existing Agentic mStock sections from profile
function Remove-ExistingSections {
    param([string[]]$Lines)

    $newLines = @()
    $inSection = $false
    $sectionEndPattern = '^# ====|^$'

    foreach ($line in $Lines) {
        # Detect start of our sections
        if ($line -match '# ==== (Agentic mStock|Project root|Helper:|Compose shortcuts|Virtual Environment|Environment Information)') {
            $inSection = $true
            continue
        }

        # Detect end of our sections (empty line or new section header)
        if ($inSection) {
            if ($line -match '^$' -or ($line -match '^# ====' -and $line -notmatch '(Agentic mStock|Project root|Helper|Compose shortcuts|Virtual Environment|Environment Information)')) {
                $inSection = $false
            } elseif ($line -match '^}$' -and $inSection) {
                # Check if next non-empty line is not part of our functions
                $lineIdx = [array]::IndexOf($Lines, $line)
                if ($lineIdx -lt $Lines.Count - 1) {
                    $nextLine = $Lines[$lineIdx + 1]
                    if ($nextLine.Trim() -eq "" -or $nextLine -notmatch '(function (venva|venvd|env_info|Setup-TradingPlatform|dcb|dcu|dcd|dcl|dclg|dchealth))') {
                        $inSection = $false
                    }
                } else {
                    $inSection = $false
                }
            }
            if ($inSection) {
                continue
            }
        }

        $newLines += $line
    }

    return $newLines
}

Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "  PowerShell Profile Setup - Agentic mStock Trading Platform" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""

# Get profile path
$profilePath = Get-ProfilePath
Write-Host "Profile path: $profilePath" -ForegroundColor Cyan
Write-Host ""

# REBUILD MODE: Backup and recreate
if ($Rebuild) {
    if (Test-Path $profilePath) {
        $backupPath = $profilePath + ".backup." + (Get-Date -Format "yyyyMMdd_HHmmss")
        Write-Host "Backing up existing profile to: $backupPath" -ForegroundColor Yellow
        Copy-Item -Path $profilePath -Destination $backupPath -Force
        Write-Host "✅ Backup created" -ForegroundColor Green
        Write-Host ""

        if (-not $Force) {
            Write-Host "⚠️  WARNING: This will DELETE your current profile and create a fresh one!" -ForegroundColor Red
            Write-Host "   Your backup is saved at: $backupPath" -ForegroundColor Yellow
            $confirm = Read-Host "Continue? (y/N)"
            if ($confirm -ne 'y' -and $confirm -ne 'Y') {
                Write-Host "Cancelled." -ForegroundColor Yellow
                exit 0
            }
        }

        Write-Host ""
        Write-Host "Deleting existing profile..." -ForegroundColor Yellow
        Remove-Item -Path $profilePath -Force
        Write-Host "✅ Profile deleted" -ForegroundColor Green
    } else {
        Write-Host "No existing profile found - will create new one" -ForegroundColor Gray
    }
    Write-Host ""
}

# Detect or set ProjectRoot
if (-not $ProjectRoot) {
        $currentPath = (Get-Location).Path
        if ($currentPath -match "Agentic_MSTOCK_QT6") {
            $ProjectRoot = $currentPath
        } else {
            $ProjectRoot = "C:\Agentic_MSTOCK_QT6"
    }
}

Write-Host "Using ProjectRoot: $ProjectRoot" -ForegroundColor Cyan
Write-Host ""

# Read existing profile (if not rebuilding)
$profileContent = ""
$profileLines = @()
if (Test-Path $profilePath) {
    $profileContent = Get-Content $profilePath -Raw -ErrorAction SilentlyContinue
    $profileLines = if ($profileContent) { Get-Content $profilePath } else { @() }
}

# Check what components exist
$hasProjectRoot = $profileContent -match '\$ProjectRoot\s*='
$hasCdroot = $profileContent -match "function _cdroot"
$hasDockerShortcuts = $profileContent -match "function dcb|function dcu|function dcd"
$hasSetupShortcuts = $profileContent -match "Setup-TradingPlatform|setup-tradingplatform"
$hasVenvFunctions = $profileContent -match "function venva|function venvd"
$hasEnvInfo = $profileContent -match "function env_info"

# If rebuilding, add all components
if ($Rebuild) {
    Write-Host "Creating fresh profile with all components..." -ForegroundColor Cyan
    $componentsToAdd = @()
} else {
    Write-Host "Checking existing components..." -ForegroundColor Cyan
    Write-Host "  ProjectRoot: $(if ($hasProjectRoot) { '✅' } else { '❌' })" -ForegroundColor $(if ($hasProjectRoot) { 'Green' } else { 'Yellow' })
    Write-Host "  _cdroot: $(if ($hasCdroot) { '✅' } else { '❌' })" -ForegroundColor $(if ($hasCdroot) { 'Green' } else { 'Yellow' })
    Write-Host "  Docker shortcuts: $(if ($hasDockerShortcuts) { '✅' } else { '❌' })" -ForegroundColor $(if ($hasDockerShortcuts) { 'Green' } else { 'Yellow' })
    Write-Host "  Setup shortcuts: $(if ($hasSetupShortcuts) { '✅' } else { '❌' })" -ForegroundColor $(if ($hasSetupShortcuts) { 'Green' } else { 'Yellow' })
    Write-Host "  venva/venvd: $(if ($hasVenvFunctions) { '✅' } else { '❌' })" -ForegroundColor $(if ($hasVenvFunctions) { 'Green' } else { 'Yellow' })
    Write-Host "  env_info: $(if ($hasEnvInfo) { '✅' } else { '❌' })" -ForegroundColor $(if ($hasEnvInfo) { 'Green' } else { 'Yellow' })
    Write-Host ""

    # Check if we need to update existing components
    if ($hasSetupShortcuts -or $hasDockerShortcuts -or $hasVenvFunctions -or $hasEnvInfo) {
        if (-not $Force) {
            Write-Host "⚠️  Some components already exist in profile." -ForegroundColor Yellow
            $overwrite = Read-Host "Update existing components? (y/N)"
    if ($overwrite -ne 'y' -and $overwrite -ne 'Y') {
        Write-Host "Skipping - no changes made." -ForegroundColor Yellow
        exit 0
    }
}

        # Remove existing Agentic mStock sections
        $profileLines = Remove-ExistingSections -Lines $profileLines
    }

    $componentsToAdd = @()
}

# Build components to add
if ($Rebuild -or -not $hasProjectRoot) {
    $componentsToAdd += "# ==== Project root (adjust if your path differs) ===="
    $componentsToAdd += "`$ProjectRoot = `"$ProjectRoot`""
    $componentsToAdd += "`$ComposeFile = Join-Path `$ProjectRoot `"docker\docker-compose.yml`""
    $componentsToAdd += "`$EnvFile = Join-Path `$ProjectRoot `".env`""
    $componentsToAdd += ""
}

if ($Rebuild -or -not $hasCdroot) {
    $componentsToAdd += "# ==== Helper: ensure you're in project root ===="
    $componentsToAdd += "function _cdroot {"
    $componentsToAdd += "    if (`$PWD.Path -ne `$ProjectRoot) {"
    $componentsToAdd += "        Set-Location `$ProjectRoot"
    $componentsToAdd += "    }"
    $componentsToAdd += "}"
    $componentsToAdd += ""
}

if ($Rebuild -or -not $hasDockerShortcuts) {
    $componentsToAdd += "# ==== Compose shortcuts (functions with parameters allowed) ===="
    $componentsToAdd += ""
    $componentsToAdd += "function dcb {"
    $componentsToAdd += "    # build (uses Docker cache by default - only rebuilds changed layers)"
    $componentsToAdd += "    # Docker automatically uses cached layers when requirements/auto_generated/*.txt files haven't changed"
    $componentsToAdd += "    param("
    $componentsToAdd += "        [switch]`$NoCache,  # Force rebuild without cache"
    $componentsToAdd += "        [switch]`$Pull      # Pull base images before building"
    $componentsToAdd += "    )"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    `$buildArgs = @()"
    $componentsToAdd += "    if (`$NoCache) { `$buildArgs += '--no-cache' }"
    $componentsToAdd += "    if (`$Pull) { `$buildArgs += '--pull' }"
    $componentsToAdd += "    Write-Host `"Building Docker image (using cache when possible)...`" -ForegroundColor Cyan"
    $componentsToAdd += "    docker compose -f `$ComposeFile --env-file `$EnvFile build @buildArgs"
    $componentsToAdd += "    if (`$LASTEXITCODE -eq 0) {"
    $componentsToAdd += "        Write-Host `"✅ Build complete!`" -ForegroundColor Green"
    $componentsToAdd += "        Write-Host `"💡 Tip: If requirements changed, run export script first to preserve timestamps`" -ForegroundColor Yellow"
    $componentsToAdd += "    }"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "function dcu {"
    $componentsToAdd += "    # up -d (start services in detached mode)"
    $componentsToAdd += "    param("
    $componentsToAdd += "        [switch]`$Build  # Build images before starting"
    $componentsToAdd += "    )"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    `$upArgs = @('-d')"
    $componentsToAdd += "    if (`$Build) { `$upArgs += '--build' }"
    $componentsToAdd += "    docker compose -f `$ComposeFile --env-file `$EnvFile up @upArgs"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "function dcd {"
    $componentsToAdd += "    # down (stop and remove containers)"
    $componentsToAdd += "    param("
    $componentsToAdd += "        [switch]`$Volumes  # Remove volumes as well (--volumes)"
    $componentsToAdd += "    )"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    `$downArgs = @()"
    $componentsToAdd += "    if (`$Volumes) { `$downArgs += '--volumes' }"
    $componentsToAdd += "    docker compose -f `$ComposeFile --env-file `$EnvFile down @downArgs"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "function dcps {"
    $componentsToAdd += "    # ps - compact summary followed by detailed info"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    `$output = docker compose -f `$ComposeFile --env-file `$EnvFile ps --format json"
    $componentsToAdd += "    if (`$output) {"
    $componentsToAdd += "        `$containers = `$output | ConvertFrom-Json"
    $componentsToAdd += ""
    $componentsToAdd += "        # First: Show compact summary"
    $componentsToAdd += "        Write-Host `"`""
    $componentsToAdd += "        Write-Host `"Container Status:`" -ForegroundColor Cyan"
    $componentsToAdd += "        Write-Host `"=================`" -ForegroundColor Cyan"
    $componentsToAdd += "        foreach (`$c in `$containers) {"
    $componentsToAdd += "            `$name = `$c.Name.PadRight(12)"
    $componentsToAdd += "            `$service = `$c.Service.PadRight(10)"
    $componentsToAdd += "            `$status = `$c.State"
    $componentsToAdd += "            `$health = if (`$c.Health) { `" (`$(`$c.Health))`" } else { `"`" }"
    $componentsToAdd += ""
    $componentsToAdd += "            if (`$status -eq `"running`") {"
    $componentsToAdd += "                if (`$c.Health -eq `"healthy`") {"
    $componentsToAdd += "                    Write-Host `"  `$name `$service Running`$health`" -ForegroundColor Green"
    $componentsToAdd += "                } else {"
    $componentsToAdd += "                    Write-Host `"  `$name `$service Running`$health`" -ForegroundColor Yellow"
    $componentsToAdd += "                }"
    $componentsToAdd += "            } else {"
    $componentsToAdd += "                Write-Host `"  `$name `$service `$status`" -ForegroundColor Red"
    $componentsToAdd += "            }"
    $componentsToAdd += "        }"
    $componentsToAdd += "        Write-Host `"`""
    $componentsToAdd += ""
    $componentsToAdd += "        # Then: Show detailed information"
    $componentsToAdd += "        Write-Host `"Container Details:`" -ForegroundColor Cyan"
    $componentsToAdd += "        Write-Host `"==================`" -ForegroundColor Cyan"
    $componentsToAdd += "        Write-Host `"`""
    $componentsToAdd += ""
    $componentsToAdd += "        foreach (`$c in `$containers) {"
    $componentsToAdd += "            # Format each container with all details"
    $componentsToAdd += '            Write-Host "NAME:     " -NoNewline -ForegroundColor Yellow'
    $componentsToAdd += '            Write-Host $c.Name -ForegroundColor White'
    $componentsToAdd += ""
    $componentsToAdd += '            Write-Host "SERVICE:  " -NoNewline -ForegroundColor Yellow'
    $componentsToAdd += '            Write-Host $c.Service -ForegroundColor White'
    $componentsToAdd += ""
    $componentsToAdd += '            Write-Host "IMAGE:    " -NoNewline -ForegroundColor Yellow'
    $componentsToAdd += '            Write-Host $c.Image -ForegroundColor White'
    $componentsToAdd += ""
    $componentsToAdd += '            Write-Host "COMMAND:  " -NoNewline -ForegroundColor Yellow'
    $componentsToAdd += '            $cmd = if ($c.Command) { $c.Command } else { "N/A" }'
    $componentsToAdd += '            if ($cmd.Length -gt 60) {'
    $componentsToAdd += '                Write-Host $cmd.Substring(0, 57) + "..." -ForegroundColor White'
    $componentsToAdd += '            } else {'
    $componentsToAdd += '                Write-Host $cmd -ForegroundColor White'
    $componentsToAdd += '            }'
    $componentsToAdd += ""
    $componentsToAdd += '            Write-Host "CREATED:  " -NoNewline -ForegroundColor Yellow'
    $componentsToAdd += '            Write-Host $c.CreatedAt -ForegroundColor White'
    $componentsToAdd += ""
    $componentsToAdd += '            Write-Host "STATUS:   " -NoNewline -ForegroundColor Yellow'
    $componentsToAdd += '            $status = $c.State'
    $componentsToAdd += '            $health = if ($c.Health) { " ($($c.Health))" } else { "" }'
    $componentsToAdd += '            if ($status -eq "running") {'
    $componentsToAdd += '                if ($c.Health -eq "healthy") {'
    $componentsToAdd += '                    Write-Host "$status$health" -ForegroundColor Green'
    $componentsToAdd += '                } else {'
    $componentsToAdd += '                    Write-Host "$status$health" -ForegroundColor Yellow'
    $componentsToAdd += '                }'
    $componentsToAdd += '            } else {'
    $componentsToAdd += '                Write-Host "$status$health" -ForegroundColor Red'
    $componentsToAdd += '            }'
    $componentsToAdd += ""
    $componentsToAdd += '            Write-Host "PORTS:    " -NoNewline -ForegroundColor Yellow'
    $componentsToAdd += '            $ports = if ($c.Publishers) {'
    $componentsToAdd += '                ($c.Publishers | ForEach-Object { "$($_.PublishedPort)->$($_.TargetPort)/$($_.Protocol)" }) -join ", "'
    $componentsToAdd += '            } else {'
    $componentsToAdd += '                "N/A"'
    $componentsToAdd += '            }'
    $componentsToAdd += '            Write-Host $ports -ForegroundColor White'
    $componentsToAdd += ""
    $componentsToAdd += "            Write-Host `"`""
    $componentsToAdd += "        }"
    $componentsToAdd += "    } else {"
    $componentsToAdd += "        docker compose -f `$ComposeFile --env-file `$EnvFile ps"
    $componentsToAdd += "    }"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "function dcl {"
    $componentsToAdd += "    # logs api (default)"
    $componentsToAdd += "    param("
    $componentsToAdd += "        [int]`$Tail = 100"
    $componentsToAdd += "    )"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    docker compose -f `$ComposeFile --env-file `$EnvFile logs api --tail `$Tail"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "function dclg {"
    $componentsToAdd += "    # logs for any service"
    $componentsToAdd += "    param("
    $componentsToAdd += "        [Parameter(Mandatory = `$true)][string]`$Service,"
    $componentsToAdd += "        [int]`$Tail = 200"
    $componentsToAdd += "    )"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    docker compose -f `$ComposeFile --env-file `$EnvFile logs `$Service --tail `$Tail"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "# Optional: images, prune"
    $componentsToAdd += "function dcls { docker images }"
    $componentsToAdd += "function dcprune { docker system prune -f }"
    $componentsToAdd += ""
    $componentsToAdd += "# Optional: helper to open compose in Notepad"
    $componentsToAdd += "function dcedit { notepad `$ComposeFile }"
    $componentsToAdd += ""
    $componentsToAdd += "# ==== Health check for all containers ===="
    $componentsToAdd += "function dchealth {"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    Write-Host `"=== Checking container health ===`" -ForegroundColor Cyan"
    $componentsToAdd += "    `$containers = docker compose -f `$ComposeFile --env-file `$EnvFile ps --format json | ConvertFrom-Json"
    $componentsToAdd += "    foreach (`$c in `$containers) {"
    $componentsToAdd += "        `$name = `$c.Name"
    $componentsToAdd += "        `$state = `$c.State"
    $componentsToAdd += "        `$health = `$c.Health"
    $componentsToAdd += "        if (`$health -eq `"healthy`") {"
    $componentsToAdd += "            Write-Host `"`$name : Healthy [OK] (State: `$state)`" -ForegroundColor Green"
    $componentsToAdd += "        } elseif (`$health -eq `"starting`") {"
    $componentsToAdd += "            Write-Host `"`$name : Starting [WAIT] (State: `$state)`" -ForegroundColor Yellow"
    $componentsToAdd += "        } elseif (`$health -eq `"unhealthy`") {"
    $componentsToAdd += "            Write-Host `"`$name : Unhealthy [ERROR] (State: `$state)`" -ForegroundColor Red"
    $componentsToAdd += "        } else {"
    $componentsToAdd += "            Write-Host `"`$name : `$state`" -ForegroundColor Magenta"
    $componentsToAdd += "        }"
    $componentsToAdd += "    }"
    $componentsToAdd += "}"
    $componentsToAdd += ""
}

if ($Rebuild -or -not $hasSetupShortcuts) {
    $componentsToAdd += "# ==== Agentic mStock Trading Platform - Driver Script Shortcuts ===="
    $componentsToAdd += "function Setup-TradingPlatform {"
    $componentsToAdd += "    param([switch]`$DryRun, [switch]`$Test, [switch]`$SkipDocker, [switch]`$Help)"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    & `"`$ProjectRoot\scripts\driver.bat`" @PSBoundParameters"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "function Setup-TradingPlatform-Test {"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    & `"`$ProjectRoot\scripts\driver.bat`" -DryRun"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "function Setup-TradingPlatform-NoDocker {"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    & `"`$ProjectRoot\scripts\driver.bat`" -SkipDocker"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "# Aliases (shorter names)"
    $componentsToAdd += "Set-Alias -Name setup -Value Setup-TradingPlatform -ErrorAction SilentlyContinue"
    $componentsToAdd += "Set-Alias -Name setup-test -Value Setup-TradingPlatform-Test -ErrorAction SilentlyContinue"
    $componentsToAdd += "Set-Alias -Name setup-nodocker -Value Setup-TradingPlatform-NoDocker -ErrorAction SilentlyContinue"
    $componentsToAdd += ""
}

if ($Rebuild -or -not $hasVenvFunctions -or -not $hasEnvInfo) {
    $componentsToAdd += "# ==== Virtual Environment Activation/Deactivation ===="
    $componentsToAdd += "function venva {"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    # Activate .venv (Poetry in-project venv)"
    $componentsToAdd += "    `$venvPath = Join-Path `$ProjectRoot `".venv`""
    $componentsToAdd += "    `$activateScript = Join-Path `$venvPath `"Scripts\Activate.ps1`""
    $componentsToAdd += "    if (Test-Path `$activateScript) {"
    $componentsToAdd += "        & `$activateScript"
    $componentsToAdd += "        Write-Host `"[OK] Activated: .venv`" -ForegroundColor Green"
    $componentsToAdd += "    } else {"
    $componentsToAdd += "        Write-Host `"[ERROR] Virtual environment (.venv) not found in `$ProjectRoot`" -ForegroundColor Red"
    $componentsToAdd += "        Write-Host `"[INFO] Run: .\scripts\driver.bat or poetry install to create it`" -ForegroundColor Yellow"
    $componentsToAdd += "    }"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "function venvd {"
    $componentsToAdd += "    # Deactivate current virtual environment"
    $componentsToAdd += "    if (`$env:VIRTUAL_ENV) {"
    $componentsToAdd += "        deactivate"
    $componentsToAdd += "        Write-Host `"[OK] Deactivated virtual environment`" -ForegroundColor Green"
    $componentsToAdd += "    } else {"
    $componentsToAdd += "        Write-Host `"[INFO] No virtual environment is currently activated`" -ForegroundColor Yellow"
    $componentsToAdd += "    }"
    $componentsToAdd += "}"
    $componentsToAdd += ""
    $componentsToAdd += "function env_info {"
    $componentsToAdd += "    # Display comprehensive environment and project information"
    $componentsToAdd += "    _cdroot"
    $componentsToAdd += "    `$separator = `"`""
    $componentsToAdd += "    for (`$i = 0; `$i -lt 70; `$i++) { `$separator += `"=`" }"
    $componentsToAdd += "    Write-Host `"`""
    $componentsToAdd += "    Write-Host `$separator -ForegroundColor Cyan`r`n"
    $componentsToAdd += "    Write-Host `"  Agentic mStock Trading Platform - Environment Information`" -ForegroundColor Cyan"
    $componentsToAdd += "    Write-Host `"  Created by: Prateek Agarwal`" -ForegroundColor DarkGray"
    $componentsToAdd += "    Write-Host `"  Contact: +91-9873198047 | agarwal1986@gmail.com`" -ForegroundColor DarkGray"
    $componentsToAdd += "    Write-Host `$separator -ForegroundColor Cyan`r`n"
    $componentsToAdd += "    Write-Host `"`""
    $componentsToAdd += ""
    $componentsToAdd += "    # ==== Virtual Environment Information ===="
    $componentsToAdd += "    Write-Host `"Virtual Environment`" -ForegroundColor Yellow -NoNewline`r`n"
    $componentsToAdd += "    Write-Host `" ------------------------------------------------------------------------------`" -ForegroundColor DarkGray`r`n"
    $componentsToAdd += "    `$venvPath = Join-Path `$ProjectRoot `".venv`""
    $componentsToAdd += "    `$poetryCachePath = Join-Path `$env:LOCALAPPDATA `"pypoetry\Cache\virtualenvs`""
    $componentsToAdd += "    `$poetryEnvPath = `$null"
    $componentsToAdd += "    try {"
    $componentsToAdd += "        `$poetryEnvPath = poetry env info --path 2>&1 | Where-Object { `$_ -notmatch `"Error`" } | Select-Object -First 1"
    $componentsToAdd += "        if (`$poetryEnvPath) { `$poetryEnvPath = `$poetryEnvPath.Trim() }"
    $componentsToAdd += "    } catch { }"
    $componentsToAdd += ""
    $componentsToAdd += "    if (Test-Path `$venvPath) {"
    $componentsToAdd += "        `$envName = `".venv`""
    $componentsToAdd += "        `$envLocation = `"Project Root (Poetry in-project)`""
    $componentsToAdd += "        `$envFullPath = `$venvPath"
    $componentsToAdd += "        `$created = (Get-Item `$venvPath).CreationTime"
    $componentsToAdd += "        `$size = (Get-ChildItem `$venvPath -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB"
    $componentsToAdd += "        Write-Host `"  Name: `$envName`" -ForegroundColor White"
    $componentsToAdd += "        Write-Host `"  Location: `$envLocation`" -ForegroundColor White"
    $componentsToAdd += "        Write-Host `"  Path: `$envFullPath`" -ForegroundColor DarkGray"
    $componentsToAdd += "        Write-Host `"  Created: `$created`" -ForegroundColor White"
    $componentsToAdd += "        Write-Host `"  Size: `$([math]::Round(`$size, 2)) MB`" -ForegroundColor White"
    $componentsToAdd += "    } elseif (`$poetryEnvPath -and (Test-Path `$poetryEnvPath)) {"
    $componentsToAdd += "        `$envName = Split-Path `$poetryEnvPath -Leaf"
    $componentsToAdd += "        if (`$poetryEnvPath -like `"*`$poetryCachePath*`") {"
    $componentsToAdd += "            `$envLocation = `"Poetry Cache`""
    $componentsToAdd += "        } else {"
    $componentsToAdd += "            `$envLocation = `"Poetry Managed`""
    $componentsToAdd += "        }"
    $componentsToAdd += "        `$envFullPath = `$poetryEnvPath"
    $componentsToAdd += "        `$created = (Get-Item `$poetryEnvPath).CreationTime"
    $componentsToAdd += "        `$size = (Get-ChildItem `$poetryEnvPath -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB"
    $componentsToAdd += "        Write-Host `"  Name: `$envName`" -ForegroundColor White"
    $componentsToAdd += "        Write-Host `"  Location: `$envLocation`" -ForegroundColor White"
    $componentsToAdd += "        Write-Host `"  Path: `$envFullPath`" -ForegroundColor DarkGray"
    $componentsToAdd += "        Write-Host `"  Created: `$created`" -ForegroundColor White"
    $componentsToAdd += "        Write-Host `"  Size: `$([math]::Round(`$size, 2)) MB`" -ForegroundColor White"
    $componentsToAdd += "    } else {"
    $componentsToAdd += "        Write-Host `"  Status: Not found`" -ForegroundColor Red"
    $componentsToAdd += "        Write-Host `"  [INFO] Run: .\scripts\driver.bat or poetry install to create it`" -ForegroundColor Yellow"
    $componentsToAdd += "    }"
    $componentsToAdd += "    Write-Host `"`""
    $componentsToAdd += ""
    $componentsToAdd += "    # ==== Service URLs ===="
    $componentsToAdd += "    `$envFile = Join-Path `$ProjectRoot `".env`""
    $componentsToAdd += "    `$apiPort = `"8585`""
    $componentsToAdd += "    `$pgAdminPort = `"8081`""
    $componentsToAdd += "    if (Test-Path `$envFile) {"
    $componentsToAdd += "        `$envContent = Get-Content `$envFile"
    $componentsToAdd += "        `$apiPortLine = (`$envContent | Select-String `"^API_PORT=`" | ForEach-Object { `$_.Line.Split(`"=`")[1].Trim() })"
    $componentsToAdd += "        `$pgAdminPortLine = (`$envContent | Select-String `"^PGADMIN_PORT=`" | ForEach-Object { `$_.Line.Split(`"=`")[1].Trim() })"
    $componentsToAdd += "        if (`$apiPortLine) { `$apiPort = `$apiPortLine }"
    $componentsToAdd += "        if (`$pgAdminPortLine) { `$pgAdminPort = `$pgAdminPortLine }"
    $componentsToAdd += "    }"
    $componentsToAdd += "    Write-Host `"Service URLs`" -ForegroundColor Yellow -NoNewline`r`n"
    $componentsToAdd += "    Write-Host `" ------------------------------------------------------------------------------`" -ForegroundColor DarkGray`r`n"
    $componentsToAdd += "    Write-Host `"  API Docs:    `" -NoNewline -ForegroundColor Cyan`r`n"
    $componentsToAdd += "    Write-Host `"http://localhost:`$apiPort/docs`" -ForegroundColor White`r`n"
    $componentsToAdd += "    Write-Host `"  Qdrant UI:   `" -NoNewline -ForegroundColor Cyan`r`n"
    $componentsToAdd += "    Write-Host `"http://localhost:6333/dashboard`" -ForegroundColor White`r`n"
    $componentsToAdd += "    Write-Host `"  pgAdmin:     `" -NoNewline -ForegroundColor Cyan`r`n"
    $componentsToAdd += "    Write-Host `"http://localhost:`$pgAdminPort`" -ForegroundColor White`r`n"
    $componentsToAdd += "    Write-Host `"`""
    $componentsToAdd += ""
    $componentsToAdd += "    # ==== Docker Image & Database Information ===="
    $componentsToAdd += "    Write-Host `"Docker Image & Database`" -ForegroundColor Yellow -NoNewline`r`n"
    $componentsToAdd += "    Write-Host `" ------------------------------------------------------------------------------`" -ForegroundColor DarkGray`r`n"
    $componentsToAdd += "    try {"
    $componentsToAdd += "        `$imageInfo = docker images trading-platform:latest --format `"{{.Repository}}:{{.Tag}}|{{.CreatedAt}}|{{.Size}}`" 2>&1"
    $componentsToAdd += "        if (`$imageInfo -and `$imageInfo -notmatch `"Error`") {"
    $componentsToAdd += "            `$parts = `$imageInfo -split `"\|`""
    $componentsToAdd += "            if (`$parts.Count -ge 3) {"
    $componentsToAdd += "                Write-Host `"  Docker Image:`" -ForegroundColor Cyan`r`n"
    $componentsToAdd += "                Write-Host `"    Name:       `" -NoNewline -ForegroundColor DarkGray`r`n"
    $componentsToAdd += "                Write-Host '$($parts[0])' -ForegroundColor White"
    $componentsToAdd += "                Write-Host `"    Last Built: `" -NoNewline -ForegroundColor DarkGray`r`n"
    $componentsToAdd += "                Write-Host '$($parts[1])' -ForegroundColor White"
    $componentsToAdd += "                Write-Host `"    Size:       `" -NoNewline -ForegroundColor DarkGray`r`n"
    $componentsToAdd += "                Write-Host '$($parts[2])' -ForegroundColor White"
    $componentsToAdd += "            }"
    $componentsToAdd += "        } else {"
    $componentsToAdd += '            Write-Host "  Docker Image: " -NoNewline -ForegroundColor Cyan'
    $componentsToAdd += '            Write-Host "Not found" -ForegroundColor Yellow'
    $componentsToAdd += '            Write-Host "    [INFO] Run: dcb or docker compose build to create it" -ForegroundColor DarkGray'
    $componentsToAdd += "        }"
    $componentsToAdd += "    } catch {"
    $componentsToAdd += '        Write-Host "  Docker Image: " -NoNewline -ForegroundColor Cyan'
    $componentsToAdd += '        Write-Host "Could not check" -ForegroundColor Yellow'
    $componentsToAdd += "    }"
    $componentsToAdd += '    Write-Host ""'
    $componentsToAdd += '    if (Test-Path $envFile) {'
    $componentsToAdd += '        $envContent = Get-Content $envFile'
    $componentsToAdd += '        $dbUser = ($envContent | Select-String "^POSTGRES_USER=" | ForEach-Object { $_.Line.Split("=")[1].Trim() })'
    $componentsToAdd += '        $dbPassword = ($envContent | Select-String "^POSTGRES_PASSWORD=" | ForEach-Object { $_.Line.Split("=")[1].Trim() })'
    $componentsToAdd += '        $dbName = ($envContent | Select-String "^POSTGRES_DB=" | ForEach-Object { $_.Line.Split("=")[1].Trim() })'
    $componentsToAdd += '        $pgAdminUser = ($envContent | Select-String "^PGADMIN_DEFAULT_EMAIL=" | ForEach-Object { $_.Line.Split("=")[1].Trim() })'
    $componentsToAdd += '        $pgAdminPassword = ($envContent | Select-String "^PGADMIN_DEFAULT_PASSWORD=" | ForEach-Object { $_.Line.Split("=")[1].Trim() })'
    $componentsToAdd += '        Write-Host "  PostgreSQL:" -ForegroundColor Cyan'
    $componentsToAdd += '        Write-Host "    Database:  " -NoNewline -ForegroundColor DarkGray'
    $componentsToAdd += '        Write-Host $dbName -ForegroundColor White'
    $componentsToAdd += '        Write-Host "    Username:  " -NoNewline -ForegroundColor DarkGray'
    $componentsToAdd += '        Write-Host $dbUser -ForegroundColor White'
    $componentsToAdd += '        Write-Host "    Password:  " -NoNewline -ForegroundColor DarkGray'
    $componentsToAdd += '        Write-Host $dbPassword -ForegroundColor White'
    $componentsToAdd += '        Write-Host "  pgAdmin:" -ForegroundColor Cyan'
    $componentsToAdd += '        Write-Host "    Email:     " -NoNewline -ForegroundColor DarkGray'
    $componentsToAdd += '        Write-Host $pgAdminUser -ForegroundColor White'
    $componentsToAdd += '        Write-Host "    Password:  " -NoNewline -ForegroundColor DarkGray'
    $componentsToAdd += '        Write-Host $pgAdminPassword -ForegroundColor White'
    $componentsToAdd += '    } else {'
    $componentsToAdd += '        Write-Host "  Database:   " -NoNewline -ForegroundColor Cyan'
    $componentsToAdd += '        Write-Host ".env file not found" -ForegroundColor Yellow'
    $componentsToAdd += "    }"
    $componentsToAdd += "    Write-Host `"`""
    $componentsToAdd += ""
    $componentsToAdd += '    # ==== Quick Commands ===='
    $componentsToAdd += '    Write-Host "Quick Commands" -ForegroundColor Yellow -NoNewline'
    $componentsToAdd += '    Write-Host " ------------------------------------------------------------------------------" -ForegroundColor DarkGray'
    $componentsToAdd += '    Write-Host "  Stop services:     " -NoNewline -ForegroundColor Cyan'
    $componentsToAdd += '    Write-Host ".\scripts\driver.bat down" -ForegroundColor White'
    $componentsToAdd += '    Write-Host "  Run backend:       " -NoNewline -ForegroundColor Cyan'
    $componentsToAdd += '    Write-Host "poetry run uvicorn scripts.backend.api.app:app --host 127.0.0.1 --port $apiPort" -ForegroundColor White'
    $componentsToAdd += '    Write-Host ""'
    $componentsToAdd += ""
    $componentsToAdd += '    # ==== Available Shortcuts ===='
    $componentsToAdd += '    Write-Host "Available Shortcuts" -ForegroundColor Yellow -NoNewline'
    $componentsToAdd += '    Write-Host " ------------------------------------------------------------------------------" -ForegroundColor DarkGray'
    $componentsToAdd += '    $shortcutList = @('
    $componentsToAdd += '        @{Name="env_info"; Desc="Show this environment information"},'
    $componentsToAdd += '        @{Name="setup"; Desc="Full setup (runs driver.bat)"},'
    $componentsToAdd += '        @{Name="setup-test"; Desc="Test/dry-run mode"},'
    $componentsToAdd += '        @{Name="setup-nodocker"; Desc="Setup without Docker"},'
    $componentsToAdd += '        @{Name="venva"; Desc="Activate .venv"},'
    $componentsToAdd += '        @{Name="venvd"; Desc="Deactivate virtual environment"}'
    $componentsToAdd += '    )'
    $componentsToAdd += '    foreach ($sc in $shortcutList) {'
    $componentsToAdd += '        $cmd = Get-Command $sc.Name -ErrorAction SilentlyContinue'
    $componentsToAdd += '        if ($cmd) {'
    $componentsToAdd += '            Write-Host "  $($sc.Name.PadRight(15))" -NoNewline -ForegroundColor Green'
    $componentsToAdd += '            Write-Host "- $($sc.Desc)" -ForegroundColor DarkGray'
    $componentsToAdd += '        }'
    $componentsToAdd += '    }'
    $componentsToAdd += '    Write-Host ""'
    $componentsToAdd += '    $dockerShortcuts = @('
    $componentsToAdd += '        @{Name="dcb"; Desc="Build Docker images (uses cache by default). Options: -NoCache (force rebuild), -Pull (pull base images)"},'
    $componentsToAdd += '        @{Name="dcu"; Desc="Start services in detached mode (up -d). Options: -Build (build images before starting)"},'
    $componentsToAdd += '        @{Name="dcd"; Desc="Stop and remove containers (down). Options: -Volumes (remove volumes as well)"},'
    $componentsToAdd += '        @{Name="dcps"; Desc="List containers with detailed info (shows status, health, ports, etc.)"},'
    $componentsToAdd += '        @{Name="dcl"; Desc="View API logs (default: --tail 100). Usage: dcl -Tail 200"},'
    $componentsToAdd += '        @{Name="dclg"; Desc="View logs for any service. Usage: dclg -Service <name> -Tail 200"},'
    $componentsToAdd += '        @{Name="dchealth"; Desc="Check health status of all containers"},'
    $componentsToAdd += '        @{Name="dcprune"; Desc="Clean up Docker system (removes unused images, containers, networks)"},'
    $componentsToAdd += '        @{Name="dcls"; Desc="List all Docker images with details"},'
    $componentsToAdd += '        @{Name="dcedit"; Desc="Open docker-compose.yml in Notepad for editing"}'
    $componentsToAdd += '    )'
    $componentsToAdd += '    Write-Host "Docker shortcuts:" -ForegroundColor Yellow'
    $componentsToAdd += '    foreach ($sc in $dockerShortcuts) {'
    $componentsToAdd += '        $paddedName = $sc.Name.PadRight(10)'
    $componentsToAdd += '        Write-Host "  $paddedName : $($sc.Desc)" -ForegroundColor White'
    $componentsToAdd += '    }'
    $componentsToAdd += '    Write-Host ""'
    $componentsToAdd += '    Write-Host $separator -ForegroundColor Cyan'
    $componentsToAdd += '    Write-Host ""'
    $componentsToAdd += "}"
    $componentsToAdd += ""
}

# Write to profile
if ($Rebuild) {
    # Write complete profile
    $fullProfile = $componentsToAdd -join "`r`n"
    [System.IO.File]::WriteAllText($profilePath, $fullProfile, [System.Text.Encoding]::UTF8)
    Write-Host "✅ Fresh profile created with all components!" -ForegroundColor Green
} else {
    # Append to existing profile
if ($componentsToAdd.Count -gt 0) {
    $componentsText = $componentsToAdd -join "`r`n"
    Add-Content -Path $profilePath -Value $componentsText
        Write-Host "✅ Added missing components to profile!" -ForegroundColor Green
} else {
        Write-Host "✅ All components already present - no changes needed!" -ForegroundColor Green
    }
}

Write-Host ""

# Verify syntax
Write-Host "Verifying profile syntax..." -ForegroundColor Cyan
try {
    $content = [System.IO.File]::ReadAllText($profilePath)
    $errors = $null
    [System.Management.Automation.PSParser]::Tokenize($content, [ref]$errors) | Out-Null

    if ($errors -and $errors.Count -gt 0) {
        Write-Host "⚠️  Profile has $($errors.Count) syntax errors:" -ForegroundColor Yellow
        foreach ($err in $errors) {
            Write-Host "  Line $($err.Token.StartLine): $($err.Message)" -ForegroundColor Red
        }
    } else {
        Write-Host "✅ Profile syntax is valid!" -ForegroundColor Green
    }
} catch {
    Write-Host "❌ Could not verify syntax: $_" -ForegroundColor Red
}

Write-Host ""
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "  Summary" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Available commands:" -ForegroundColor Yellow
Write-Host "  env_info             - Show comprehensive environment information" -ForegroundColor White
Write-Host "  setup                - Full setup (runs driver.bat)" -ForegroundColor White
Write-Host "  setup-test            - Test mode (dry run)" -ForegroundColor White
Write-Host "  setup-nodocker        - Setup without Docker" -ForegroundColor White
Write-Host ""
Write-Host "Docker shortcuts:" -ForegroundColor Yellow
Write-Host "  dcb        : Build Docker images" -ForegroundColor White
Write-Host "  dcu        : Start services (up -d)" -ForegroundColor White
Write-Host "  dcd        : Stop services (down)" -ForegroundColor White
Write-Host "  dcps       : List containers (ps)" -ForegroundColor White
Write-Host "  dcl        : View API logs" -ForegroundColor White
Write-Host "  dclg       : View logs for any service" -ForegroundColor White
Write-Host "  dchealth   : Check container health" -ForegroundColor White
Write-Host "  dcprune    : Clean up Docker system" -ForegroundColor White
Write-Host "  dcls       : List Details of All Docker Images" -ForegroundColor White
Write-Host "  dcedit     : Open docker-compose.yml in Notepad" -ForegroundColor White
Write-Host ""
Write-Host "Virtual environment:" -ForegroundColor Yellow
Write-Host "  venva                - Activate .venv" -ForegroundColor White
Write-Host "  venvd                - Deactivate virtual environment" -ForegroundColor White
Write-Host ""
Write-Host "To use immediately, reload your profile:" -ForegroundColor Yellow
Write-Host "  . `$PROFILE" -ForegroundColor White
Write-Host ""
Write-Host "Or restart PowerShell to use the shortcuts." -ForegroundColor Yellow
Write-Host ""
