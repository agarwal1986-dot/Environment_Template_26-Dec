# ============================================================================
# PowerShell Profile Setup Script
# Agentic mStock Trading Platform - Driver Script Shortcuts Installer
# ============================================================================
# PURPOSE:
#   This script automates the setup of convenient PowerShell shortcuts for
#   the driver script, making it easy to run setup commands from anywhere
#   in your PowerShell session.
#
# WHAT IT DOES:
#   1. Creates PowerShell profile if it doesn't exist
#   2. Detects existing project root configuration
#   3. Adds driver script shortcuts (setup, setup-test, setup-nodocker)
#   4. Integrates with existing Docker shortcuts if present
#   5. Adds helper function (_cdroot) if needed
#   6. Preserves existing profile content
#
# SHORTCUTS ADDED:
#   - setup                    : Full setup (runs driver.bat)
#   - setup-test               : Test/dry-run mode
#   - setup-nodocker           : Setup without Docker
#   - Setup-TradingPlatform    : Full command with all options
#
# INTEGRATION:
#   - Detects existing $ProjectRoot variable in profile
#   - Detects existing _cdroot function
#   - Preserves existing Docker shortcuts (dcb, dcu, dcd, etc.)
#   - Avoids duplicate entries
#
# USAGE:
#   Run this script once to add shortcuts to your PowerShell profile:
#     powershell -ExecutionPolicy Bypass -File .\docs\setup_powershell_profile.ps1
#
#   Or with custom project root:
#     powershell -ExecutionPolicy Bypass -File .\docs\setup_powershell_profile.ps1 -ProjectRoot "C:\Your\Path"
#
# AFTER RUNNING:
#   - Reload profile: . $PROFILE
#   - Or restart PowerShell
#   - Then use: setup, setup-test, setup-nodocker
#
# SAFETY:
#   - Checks if shortcuts already exist before adding
#   - Prompts before overwriting existing shortcuts
#   - Preserves all existing profile content
# ============================================================================

param(
    [string]$ProjectRoot = ""
)

Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "  PowerShell Profile Setup - Driver Script Shortcuts" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""

# Check if profile exists
$profilePath = $PROFILE
$profileExists = Test-Path $profilePath

if (-not $profileExists) {
    Write-Host "Creating PowerShell profile..." -ForegroundColor Yellow
    $profileDir = Split-Path -Parent $profilePath
    if (-not (Test-Path $profileDir)) {
        New-Item -Path $profileDir -ItemType Directory -Force | Out-Null
    }
    New-Item -Path $profilePath -Type File -Force | Out-Null
    Write-Host "✅ Profile created: $profilePath" -ForegroundColor Green
} else {
    Write-Host "✅ Profile exists: $profilePath" -ForegroundColor Green
}

Write-Host ""

# Read existing profile content
$profileContent = Get-Content $profilePath -Raw -ErrorAction SilentlyContinue
$profileLines = if ($profileContent) { Get-Content $profilePath } else { @() }

# Detect existing ProjectRoot if present
if (-not $ProjectRoot) {
    if ($profileContent -match '\$ProjectRoot\s*=\s*"([^"]+)"') {
        $ProjectRoot = $matches[1]
        Write-Host "✅ Detected existing ProjectRoot: $ProjectRoot" -ForegroundColor Green
    } else {
        # Try to detect from current location
        $currentPath = (Get-Location).Path
        if ($currentPath -match "Agentic_MSTOCK_QT6") {
            $ProjectRoot = $currentPath
        } else {
            # Default fallback
            $ProjectRoot = "C:\Agentic_MSTOCK_QT6"
        }
        Write-Host "⚠️  Using ProjectRoot: $ProjectRoot" -ForegroundColor Yellow
        Write-Host "   (You can edit your profile to change this)" -ForegroundColor Yellow
    }
}

Write-Host ""

# Check if driver shortcuts already exist
$driverShortcutsExist = $profileContent -match "Setup-TradingPlatform|setup-tradingplatform"

if ($driverShortcutsExist) {
    Write-Host "⚠️  Driver shortcuts already exist in profile." -ForegroundColor Yellow
    $overwrite = Read-Host "Do you want to update them? (y/N)"
    if ($overwrite -ne 'y' -and $overwrite -ne 'Y') {
        Write-Host "Skipping - no changes made." -ForegroundColor Yellow
        exit 0
    }
    # Remove existing driver shortcuts
    $newLines = @()
    $skip = $false
    foreach ($line in $profileLines) {
        if ($line -match "# ==== Agentic mStock Trading Platform|# Agentic mStock Trading Platform") {
            $skip = $true
        }
        if (-not $skip) {
            $newLines += $line
        }
        if ($skip -and ($line -match "^$" -or $line -match "^# ====")) {
            # Stop skipping if we hit an empty line or another section
            if ($line -match "^# ====" -and -not ($line -match "Agentic mStock")) {
                $skip = $false
            }
        }
    }
    $profileLines = $newLines
}

# Check if ProjectRoot is defined in profile
$hasProjectRoot = $profileContent -match '\$ProjectRoot\s*='

# Build the shortcuts to add
$shortcuts = @()

# Add ProjectRoot if not present
if (-not $hasProjectRoot) {
    $shortcuts += "# ==== Project root (adjust if your path differs) ===="
    $shortcuts += "`$ProjectRoot = `"$ProjectRoot`""
    $shortcuts += ""
}

# Add driver shortcuts section
$shortcuts += "# ==== Agentic mStock Trading Platform - Driver Script Shortcuts ===="
$shortcuts += "# Added by setup_powershell_profile.ps1"
$shortcuts += ""
$shortcuts += "function Setup-TradingPlatform {"
$shortcuts += "    param([switch]`$DryRun, [switch]`$Test, [switch]`$SkipDocker, [switch]`$Help)"
$shortcuts += "    _cdroot"
$shortcuts += "    & `"`$ProjectRoot\docs\driver.bat`" @PSBoundParameters"
$shortcuts += "}"
$shortcuts += ""
$shortcuts += "function Setup-TradingPlatform-Test {"
$shortcuts += "    _cdroot"
$shortcuts += "    & `"`$ProjectRoot\docs\driver.bat`" -DryRun"
$shortcuts += "}"
$shortcuts += ""
$shortcuts += "function Setup-TradingPlatform-NoDocker {"
$shortcuts += "    _cdroot"
$shortcuts += "    & `"`$ProjectRoot\docs\driver.bat`" -SkipDocker"
$shortcuts += "}"
$shortcuts += ""
$shortcuts += "# Aliases (shorter names)"
$shortcuts += "Set-Alias -Name setup -Value Setup-TradingPlatform -ErrorAction SilentlyContinue"
$shortcuts += "Set-Alias -Name setup-test -Value Setup-TradingPlatform-Test -ErrorAction SilentlyContinue"
$shortcuts += "Set-Alias -Name setup-nodocker -Value Setup-TradingPlatform-NoDocker -ErrorAction SilentlyContinue"
$shortcuts += ""

# Check if _cdroot function exists (needed for driver shortcuts)
$hasCdroot = $profileContent -match "function _cdroot"

if (-not $hasCdroot) {
    Write-Host "⚠️  _cdroot function not found. Adding it..." -ForegroundColor Yellow
    $cdrootFunction = @()
    $cdrootFunction += "# ==== Helper: ensure you're in project root ===="
    $cdrootFunction += "function _cdroot {"
    $cdrootFunction += "    if (`$PWD.Path -ne `$ProjectRoot) {"
    $cdrootFunction += "        Set-Location `$ProjectRoot"
    $cdrootFunction += "    }"
    $cdrootFunction += "}"
    $cdrootFunction += ""

    # Insert _cdroot before driver shortcuts
    $shortcuts = $cdrootFunction + $shortcuts
}

# Append shortcuts to profile
$shortcutsText = $shortcuts -join "`r`n"
Add-Content -Path $profilePath -Value $shortcutsText

Write-Host "✅ Driver shortcuts added to profile!" -ForegroundColor Green
Write-Host ""
Write-Host "Available commands:" -ForegroundColor Cyan
Write-Host "  setup-test          - Test mode (dry run)" -ForegroundColor White
Write-Host "  setup                - Full setup" -ForegroundColor White
Write-Host "  setup-nodocker       - Setup without Docker" -ForegroundColor White
Write-Host "  Setup-TradingPlatform -Full -Full command with all options" -ForegroundColor White
Write-Host ""
Write-Host "Your existing Docker shortcuts are preserved:" -ForegroundColor Cyan
Write-Host "  dcb, dcu, dcd, dcps, dcl, dclg, dcls, dcprune, dcedit, venv" -ForegroundColor White
Write-Host ""
Write-Host "To use immediately, reload your profile:" -ForegroundColor Yellow
Write-Host "  . `$PROFILE" -ForegroundColor White
Write-Host ""
Write-Host "Or restart PowerShell to use the shortcuts." -ForegroundColor Yellow
Write-Host ""
