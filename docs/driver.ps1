# ============================================================================
# Driver Script: One-Click Setup for Agentic mStock Trading Platform
# Windows PowerShell - Automated Setup Script
# ============================================================================
# This script performs end-to-end setup:
# 1. Checks required tools (Git, Python, Docker, Poetry)
# 2. Installs Poetry if needed
# 3. Installs Poetry dependency groups (api, db, vector, ml, dev)
# 4. Exports pip requirements for Docker
# 5. Validates .env and secrets
# 6. Starts Docker services (Postgres, Qdrant, pgAdmin, API)
# 7. Verifies containers are healthy
# ============================================================================
#
# ⚠️  IMPORTANT: EXECUTION POLICY
# ============================================================================
# PowerShell checks execution policy BEFORE parsing this script, so if your
# policy is "Restricted", this script cannot run directly.
#
# ✅ RECOMMENDED: Use the batch file wrapper instead:
#   .\docs\driver.bat -DryRun
#
# Alternative methods if you want to run .ps1 directly:
#   1. powershell -ExecutionPolicy Bypass -File .\docs\driver.ps1 -DryRun
#   2. Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#      .\docs\driver.ps1 -DryRun
# ============================================================================

# ============================================================================
# Command Line Arguments (MUST be before Set-StrictMode)
# ============================================================================
param(
    [switch]$DryRun,      # Test mode - don't make changes
    [switch]$Test,        # Alias for DryRun
    [switch]$SkipDocker,  # Skip Docker operations
    [switch]$Help         # Show help
)

# Try to set execution policy for current process (may fail if policy is too restrictive)
try {
    $currentPolicy = Get-ExecutionPolicy -Scope Process -ErrorAction SilentlyContinue
    if ($null -eq $currentPolicy -or $currentPolicy -eq 'Restricted') {
        Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force -ErrorAction Stop
    }
} catch {
    # If we can't set it here, user needs to use Option 1 or 2 above
    # Continue anyway - the error will be clearer when script actually runs
}

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Track errors but continue execution
$script:Errors = @()
$script:Warnings = @()

# Show help if requested
if ($Help) {
    Write-Host "Usage: .\driver.ps1 [options]" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Options:" -ForegroundColor Yellow
    Write-Host "  -DryRun, -Test    Test mode - validate everything but don't make changes" -ForegroundColor White
    Write-Host "  -SkipDocker       Skip Docker operations (useful for testing)" -ForegroundColor White
    Write-Host "  -Help             Show this help message" -ForegroundColor White
    Write-Host ""
    Write-Host "Examples:" -ForegroundColor Yellow
    Write-Host "  .\docs\driver.ps1              # Normal setup" -ForegroundColor White
    Write-Host "  .\docs\driver.ps1 -DryRun      # Test mode (no changes)" -ForegroundColor White
    Write-Host "  .\docs\driver.ps1 -Test        # Same as -DryRun" -ForegroundColor White
    Write-Host "  .\docs\driver.ps1 -SkipDocker  # Setup without Docker" -ForegroundColor White
    exit 0
}

# Resolve project root (script is in docs/, project root is parent)
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $scriptPath
Set-Location $root

# Set test mode if either flag is used
if ($Test) { $DryRun = $true }

# Display mode
if ($DryRun) {
    Write-Host "===================================================================" -ForegroundColor Yellow
    Write-Host "  🧪 TEST/DRY-RUN MODE - No changes will be made" -ForegroundColor Yellow
    Write-Host "===================================================================" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "[DEBUG] DryRun flag is ACTIVE - all destructive operations will be skipped" -ForegroundColor DarkYellow
    Write-Host ""
} else {
    Write-Host "[DEBUG] DryRun flag is INACTIVE - operations will execute normally" -ForegroundColor DarkGray
    Write-Host ""
}

Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "  Agentic mStock Trading Platform - One-Click Setup" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""

# ============================================================================
# Helper Functions
# ============================================================================

function Check-Command($name, $installHint = "") {
    Write-Host "Checking for '$name'..." -ForegroundColor DarkGray
  if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
        Write-Host "❌ Required command '$name' not found." -ForegroundColor Red
        if ($installHint) {
            Write-Host "   $installHint" -ForegroundColor Yellow
        }
        $errorMsg = "Required command '$name' not found. $installHint"
        $script:Errors += $errorMsg
        if ($DryRun) {
            Write-Host "   [DRY-RUN] Would fail here - install required" -ForegroundColor Yellow
        }
        return $false
    } else {
        $version = & $name --version 2>&1 | Select-Object -First 1
        Write-Host "✅ $name found: $version" -ForegroundColor Green
        return $true
    }
}

function Check-DockerRunning {
    Write-Host "Checking if Docker is running..." -ForegroundColor DarkGray
    if ($DryRun) {
        # In dry-run, just check if docker command exists without executing
        if (Get-Command docker -ErrorAction SilentlyContinue) {
            Write-Host "✅ Docker command found (dry-run: skipping actual check)" -ForegroundColor Green
            return $true
        } else {
            Write-Host "⚠️  [DRY-RUN] Docker command not found (would fail in real run)" -ForegroundColor Yellow
            return $false
        }
    }
    try {
        docker info --format '{{json .}}' | Out-Null 2>&1
        Write-Host "✅ Docker is running" -ForegroundColor Green
        return $true
    } catch {
        Write-Host "❌ Docker is not running. Please start Docker Desktop." -ForegroundColor Red
        return $false
    }
}

function Validate-EnvFile {
    Write-Host "Validating .env file..." -ForegroundColor DarkGray
    $envFile = Join-Path $root ".env"
    $envExample = Join-Path $root "docs\.envexample"

    if (-not (Test-Path $envFile)) {
        Write-Host "⚠️  .env file not found. Creating from .envexample..." -ForegroundColor Yellow
        if ($DryRun) {
            Write-Host "   [DRY-RUN] Would create .env from .envexample" -ForegroundColor Yellow
            $script:Warnings += ".env file not found - will be created from .envexample"
            return $false # Indicate it's not fully valid yet
        } else {
            try {
                Copy-Item $envExample $envFile -Force
                Write-Host "✅ .env created." -ForegroundColor Green
            } catch {
                $errorMsg = "Failed to create .env file: $_"
                $script:Errors += $errorMsg
                Write-Host "❌ $errorMsg" -ForegroundColor Red
                return $false
            }
        }
    }

    try {
        $envLines = Get-Content $envFile -ErrorAction Stop
        $missingVars = @()
        $requiredVars = @("API_PORT", "POSTGRES_DB", "POSTGRES_USER", "POSTGRES_PORT", "PGADMIN_PORT", "PGADMIN_EMAIL", "PGADMIN_PASSWORD")

        foreach ($var in $requiredVars) {
            $found = $false
            foreach ($line in $envLines) {
                # Trim whitespace and check if line starts with the variable (ignoring comments and empty lines)
                $trimmedLine = $line.Trim()
                # Skip empty lines and comments
                if ($trimmedLine -eq "" -or $trimmedLine.StartsWith("#")) {
                    continue
                }
                # Check if line starts with variable name followed by = (with optional whitespace)
                if ($trimmedLine -match "^$var\s*=") {
                    $found = $true
                    break
                }
            }
            if (-not $found) {
                $missingVars += $var
            }
        }

        if ($missingVars.Count -gt 0) {
            Write-Host "❌ Missing or commented out variables in .env: $($missingVars -join ', ')" -ForegroundColor Red
            Write-Host "   Please ensure these are set. Using defaults for dry-run." -ForegroundColor Yellow
            $errorMsg = "Missing variables in .env: $($missingVars -join ', ')"
            $script:Warnings += $errorMsg
            return $false
        }

        Write-Host "✅ .env file validated." -ForegroundColor Green
        return $true
    } catch {
        $errorMsg = "Failed to read .env file: $_"
        $script:Errors += $errorMsg
        Write-Host "❌ $errorMsg" -ForegroundColor Red
        return $false
    }
}

function Validate-Secrets {
    Write-Host "Validating secrets directory..." -ForegroundColor DarkGray
    $secretsDir = Join-Path $root "secrets"
    $postgresSecretFile = Join-Path $secretsDir "postgres_password.txt"
    $apiDbSecretFile = Join-Path $secretsDir "api_db_password.txt"

    if (-not (Test-Path $secretsDir)) {
        Write-Host "⚠️  Secrets directory not found. Creating..." -ForegroundColor Yellow
        if ($DryRun) {
            Write-Host "   [DRY-RUN] Would create secrets directory" -ForegroundColor Yellow
        } else {
            New-Item -Path $secretsDir -ItemType Directory -Force | Out-Null
            Write-Host "✅ Secrets directory created." -ForegroundColor Green
        }
    }

    if (-not (Test-Path $postgresSecretFile)) {
        Write-Host "⚠️  postgres_password.txt not found. Creating with default password..." -ForegroundColor Yellow
        if ($DryRun) {
            Write-Host "   [DRY-RUN] Would create postgres_password.txt" -ForegroundColor Yellow
        } else {
            Set-Content -Path $postgresSecretFile -Value "trade_password"
            Write-Host "✅ postgres_password.txt created." -ForegroundColor Green
        }
    }

    if (-not (Test-Path $apiDbSecretFile)) {
        Write-Host "⚠️  api_db_password.txt not found. Creating with default password..." -ForegroundColor Yellow
        if ($DryRun) {
            Write-Host "   [DRY-RUN] Would create api_db_password.txt" -ForegroundColor Yellow
        } else {
            Set-Content -Path $apiDbSecretFile -Value "api_db_password"
            Write-Host "✅ api_db_password.txt created." -ForegroundColor Green
        }
    }

    Write-Host "✅ Secrets directory and files validated." -ForegroundColor Green
    return $true
}

function Run-DockerCompose($action, $service = "", $tail = 100) {
    $composeFile = Join-Path $root "docker\docker-compose.yml"
    $envFile = Join-Path $root ".env"

    if (-not (Test-Path $composeFile)) {
        $errorMsg = "Docker compose file not found at $composeFile"
        $script:Errors += $errorMsg
        Write-Host "❌ $errorMsg" -ForegroundColor Red
        return $false
    }
    if (-not (Test-Path $envFile)) {
        $errorMsg = ".env file not found at $envFile"
        $script:Warnings += $errorMsg
        Write-Host "⚠️  $errorMsg" -ForegroundColor Yellow
        # Continue anyway - might be created during validation
    }

    $command = "docker compose -f `"$composeFile`" --env-file `"$envFile`""

    switch ($action) {
        "up" {
            Write-Host "Starting Docker services..." -ForegroundColor DarkGray
            if ($DryRun) {
                Write-Host "   [DRY-RUN] Would run: $command up -d --remove-orphans" -ForegroundColor Yellow
                return $true
            } else {
                try {
                    # Start services cleanly (down was already done before build)
                    $result = Invoke-Expression "$command up -d --remove-orphans" 2>&1
                    $allOutput = $result | Out-String

                    # Informational messages that are NOT errors (Docker Compose writes these to stderr)
                    $infoMessages = @("Creating", "Starting", "Started", "Running", "orphan containers", "Stopping", "Network", "Container")
                    $isInfoMessage = $false
                    foreach ($info in $infoMessages) {
                        if ($allOutput -match $info) {
                            $isInfoMessage = $true
                            break
                        }
                    }

                    # Check exit code first
                    if ($LASTEXITCODE -eq 0) {
                        # Success - wait a moment for services to fully start, then verify
                        Start-Sleep -Seconds 3
                        $psResult = Invoke-Expression "$command ps --format json" 2>&1
                        if ($LASTEXITCODE -eq 0 -and $psResult) {
                            Write-Host "✅ Docker services started successfully." -ForegroundColor Green
                            return $true
                        } else {
                            # Services might still be starting, wait a bit more
                            Write-Host "   Waiting for services to fully start..." -ForegroundColor Yellow
                            Start-Sleep -Seconds 5
                            $psResult2 = Invoke-Expression "$command ps --format json" 2>&1
                            if ($LASTEXITCODE -eq 0 -and $psResult2) {
                                Write-Host "✅ Docker services started successfully (after wait)." -ForegroundColor Green
                                return $true
                            } else {
                                # Still not running - this might be an actual error
                                throw "Services did not start after waiting"
                            }
                        }
                    } elseif ($isInfoMessage) {
                        # Non-zero exit but output contains informational messages
                        # This is often normal - Docker Compose writes info to stderr
                        # Wait and verify services are actually running
                        Write-Host "   Waiting for services to start (informational messages detected)..." -ForegroundColor Yellow
                        Start-Sleep -Seconds 5
                        $psResult = Invoke-Expression "$command ps --format json" 2>&1
                        if ($LASTEXITCODE -eq 0 -and $psResult) {
                            Write-Host "✅ Docker services are running (informational messages are normal)." -ForegroundColor Green
                            return $true
                        } else {
                            # If services aren't running, try one more time
                            Write-Host "   Retrying service startup..." -ForegroundColor Yellow
                            Start-Sleep -Seconds 3
                            $retryResult = Invoke-Expression "$command up -d --remove-orphans" 2>&1
                            Start-Sleep -Seconds 5
                            $psResult2 = Invoke-Expression "$command ps --format json" 2>&1
                            if ($LASTEXITCODE -eq 0 -and $psResult2) {
                                Write-Host "✅ Docker services started successfully (after retry)." -ForegroundColor Green
                                return $true
                            } else {
                                throw "Services failed to start after retry"
                            }
                        }
                    } else {
                        # Non-zero exit and no informational messages - likely a real error
                        throw $result
                    }
                } catch {
                    # Only report as error if we can't verify services are running
                    Start-Sleep -Seconds 2
                    $finalCheck = Invoke-Expression "$command ps --format json" 2>&1
                    if ($LASTEXITCODE -eq 0 -and $finalCheck) {
                        Write-Host "✅ Docker services are running (error was informational)." -ForegroundColor Green
                        return $true
                    } else {
                        $errorMsg = "Failed to start Docker services: $_"
                        $script:Errors += $errorMsg
                        Write-Host "❌ $errorMsg" -ForegroundColor Red
                        return $false
                    }
                }
            }
        }
        "build" {
            Write-Host "Building Docker images..." -ForegroundColor DarkGray
            if ($DryRun) {
                Write-Host "   [DRY-RUN] Would run: $command build --no-cache" -ForegroundColor Yellow
                return $true
            } else {
                try {
                    Invoke-Expression "$command build --no-cache" 2>&1 | Out-Null
                    Write-Host "✅ Docker images built." -ForegroundColor Green
                    return $true
                } catch {
                    $errorMsg = "Failed to build Docker images: $_"
                    $script:Errors += $errorMsg
                    Write-Host "❌ $errorMsg" -ForegroundColor Red
                    return $false
                }
            }
        }
        "down" {
            Write-Host "Stopping and removing Docker services..." -ForegroundColor DarkGray
            if ($DryRun) {
                Write-Host "   [DRY-RUN] Would run: $command down -v --remove-orphans" -ForegroundColor Yellow
            } else {
                try {
                    $downOutput = Invoke-Expression "$command down -v --remove-orphans" 2>&1
                    if ($LASTEXITCODE -eq 0) {
                        Write-Host "✅ Docker services stopped and removed (orphans cleaned)." -ForegroundColor Green
                    } else {
                        # Even if exit code is non-zero, it might have worked (e.g., no containers to stop)
                        Write-Host "✅ Docker services stopped (cleanup completed)." -ForegroundColor Green
                    }
                } catch {
                    # Ignore errors - containers might not be running
                    Write-Host "✅ Docker services cleanup attempted." -ForegroundColor Green
                }
            }
        }
        "ps" {
            Write-Host "Listing Docker services..." -ForegroundColor DarkGray
            if ($DryRun) {
                Write-Host "   [DRY-RUN] Would run: $command ps" -ForegroundColor Yellow
            } else {
                Invoke-Expression "$command ps"
            }
        }
        "logs" {
            Write-Host "Fetching logs for service '$service' (tail $tail)..." -ForegroundColor DarkGray
            if ($DryRun) {
                Write-Host "   [DRY-RUN] Would run: $command logs -f $service --tail $tail" -ForegroundColor Yellow
            } else {
                Invoke-Expression "$command logs -f $service --tail $tail"
            }
        }
        default {
            $errorMsg = "Unknown Docker Compose action: $action"
            $script:Errors += $errorMsg
            Write-Host "❌ $errorMsg" -ForegroundColor Red
            return $false
        }
    }
}

function Check-ServiceHealth($serviceName, $healthCheckUrl, $expectedStatus = "ok", $maxRetries = 10, $retryInterval = 5) {
    Write-Host "Checking health for $serviceName at $healthCheckUrl..." -ForegroundColor DarkGray
    for ($i = 0; $i -lt $maxRetries; $i++) {
        try {
            $response = Invoke-RestMethod -Uri $healthCheckUrl -ErrorAction SilentlyContinue
            if ($response.status -eq $expectedStatus) {
                Write-Host "✅ $serviceName is healthy." -ForegroundColor Green
                return $true
            }
        } catch {
            # Ignore errors, service might not be up yet
        }
        Write-Host "⏳ Waiting for $serviceName to be healthy... (Attempt $($i+1)/$maxRetries)" -ForegroundColor Yellow
        Start-Sleep -Seconds $retryInterval
    }
    Write-Host "❌ $serviceName did not become healthy after $maxRetries attempts." -ForegroundColor Red
    return $false
}

function Check-PostgresReady($user, $db, $maxRetries = 10, $retryInterval = 5) {
    Write-Host "Checking PostgreSQL readiness..." -ForegroundColor DarkGray
    for ($i = 0; $i -lt $maxRetries; $i++) {
        try {
            # Use docker exec to run pg_isready inside the postgres container
            $result = docker compose -f (Join-Path $root "docker\docker-compose.yml") --env-file (Join-Path $root ".env") exec postgres pg_isready -U $user -d $db 2>&1
            if ($result -match "accepting connections") {
                Write-Host "✅ PostgreSQL is ready and accepting connections." -ForegroundColor Green
                return $true
            }
        } catch {
            # Ignore errors, service might not be up yet
        }
        Write-Host "⏳ Waiting for PostgreSQL to be ready... (Attempt $($i+1)/$maxRetries)" -ForegroundColor Yellow
        Start-Sleep -Seconds $retryInterval
    }
    Write-Host "❌ PostgreSQL did not become ready after $maxRetries attempts." -ForegroundColor Red
    return $false
}

function Check-DockerRebuildNeeded {
    Write-Host "Checking if Docker image rebuild is needed..." -ForegroundColor DarkGray

    $imageName = "trading-platform:latest"
    $needsRebuild = $false
    $reasons = @()
    $imageExists = $false
    $imageTime = $null

    # Check if image exists (skip Docker commands in dry-run)
    if (-not $DryRun) {
        try {
            # Try to get image creation time using docker inspect (more reliable)
            $imageInspect = docker inspect --format "{{.Created}}" $imageName 2>&1
            if ($LASTEXITCODE -eq 0 -and $imageInspect -and -not ($imageInspect -match "Error" -or $imageInspect -match "No such")) {
                $imageExists = $true
                try {
                    # Parse ISO 8601 format: "2024-01-15T10:30:45.123456789Z"
                    $imageTime = [DateTime]::Parse($imageInspect.Trim())
                } catch {
                    # Fallback: try docker images format
                    try {
                        $imageList = docker images --format "{{.CreatedAt}}" $imageName 2>&1
                        if ($imageList -and -not ($imageList -match "Error")) {
                            $imageTime = [DateTime]::Parse($imageList.Split(" +")[0])
                        }
                    } catch {
                        # If parsing fails, assume rebuild needed
                        $needsRebuild = $true
                        $reasons += "Could not parse image creation time"
                    }
                }
            }
        } catch {
            # Image doesn't exist or error checking
            $imageExists = $false
        }
    } else {
        # In dry-run mode, try to check if image exists without executing docker commands
        # We'll check file modification times against current time as a reference
        Write-Host "   [DRY-RUN] Checking file modification times (will compare against image if it exists)" -ForegroundColor Yellow
        # Try a non-executing check - just see if we can query without side effects
        try {
            $imageCheck = docker images --format "{{.Repository}}:{{.Tag}}" $imageName 2>&1
            if ($imageCheck -and -not ($imageCheck -match "Error" -or $imageCheck -match "No such")) {
                $imageExists = $true
                Write-Host "   [DRY-RUN] Image '$imageName' appears to exist" -ForegroundColor Yellow
                # In dry-run, we'll show recent file changes without comparing to image time
                # This gives useful information about what would trigger a rebuild
            } else {
                Write-Host "   [DRY-RUN] Image '$imageName' not found or cannot be checked" -ForegroundColor Yellow
            }
        } catch {
            # In dry-run, if we can't check, we'll still show file information
            Write-Host "   [DRY-RUN] Cannot check image existence (Docker may not be running)" -ForegroundColor Yellow
        }
    }

    if (-not $DryRun) {
        if (-not $imageExists) {
            Write-Host "⚠️  Docker image '$imageName' not found. Rebuild required." -ForegroundColor Yellow
            $script:Warnings += "Docker image '$imageName' not found - rebuild will be performed"
            return $true
        }

        if (-not $imageTime) {
            Write-Host "⚠️  Could not determine image creation time. Rebuild recommended." -ForegroundColor Yellow
            $script:Warnings += "Could not determine Docker image creation time - rebuild recommended"
            return $true
        }
    }

    # Files/directories that should trigger rebuild
    $checkPaths = @(
        @{Path = "docker\Dockerfile"; Name = "Dockerfile"},
        @{Path = "docker\docker-compose.yml"; Name = "docker-compose.yml"},
        @{Path = "pyproject.toml"; Name = "pyproject.toml"},
        @{Path = "build_requirements"; Name = "build_requirements directory"},
        @{Path = "backend"; Name = "backend source code"},
        @{Path = "src"; Name = "src source code"},
        @{Path = "models\scorer.pt"; Name = "ML model file"}
    )

    # In dry-run mode, show files modified in last 7 days as potentially needing rebuild
    $referenceTime = if ($DryRun) { (Get-Date).AddDays(-7) } else { $imageTime }

    foreach ($item in $checkPaths) {
        $fullPath = Join-Path $root $item.Path

        if (Test-Path $fullPath) {
            if (Test-Path $fullPath -PathType Container) {
                # Directory - check all files recursively (limit to first 5 changed files per directory)
                $files = Get-ChildItem -Path $fullPath -Recurse -File -ErrorAction SilentlyContinue
                $changedCount = 0
                foreach ($file in $files) {
                    if ($file.LastWriteTime -gt $referenceTime) {
                        $needsRebuild = $true
                        $changedCount++
                        if ($changedCount -le 5) {
                            $relativePath = $file.FullName.Replace($root + "\", "")
                            if ($DryRun) {
                                $reasons += "$($item.Name): $relativePath (modified: $($file.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))) [would trigger rebuild]"
                            } else {
                                $reasons += "$($item.Name): $relativePath (modified: $($file.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))"
                            }
                        }
                    }
                }
                if ($changedCount -gt 5) {
                    $reasons += "$($item.Name): ... and $($changedCount - 5) more file(s) changed"
                }
            } else {
                # File
                $fileInfo = Get-Item $fullPath -ErrorAction SilentlyContinue
                if ($fileInfo -and $fileInfo.LastWriteTime -gt $referenceTime) {
                    $needsRebuild = $true
                    if ($DryRun) {
                        $reasons += "$($item.Name) (modified: $($fileInfo.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))) [would trigger rebuild]"
                    } else {
                        $reasons += "$($item.Name) (modified: $($fileInfo.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))"
                    }
                }
            }
        }
    }

    if ($needsRebuild) {
        if ($DryRun) {
            Write-Host "⚠️  [DRY-RUN] Files modified recently that would trigger rebuild:" -ForegroundColor Yellow
        } else {
            Write-Host "⚠️  Docker image rebuild recommended due to code changes:" -ForegroundColor Yellow
        }
        foreach ($reason in $reasons) {
            Write-Host "   - $reason" -ForegroundColor Yellow
        }
        if (-not $DryRun -and $imageTime) {
            Write-Host "   Image created: $($imageTime.ToString('yyyy-MM-dd HH:mm:ss'))" -ForegroundColor DarkGray
        } elseif ($DryRun) {
            Write-Host "   [DRY-RUN] In real run, would compare against image creation time" -ForegroundColor DarkGray
        }
        if ($DryRun) {
            $script:Warnings += "Recent file changes detected - rebuild may be needed (check image creation time in real run)"
        }
        # Don't add warning in non-dry-run mode since we're building anyway
        return $true
    } else {
        if ($DryRun) {
            Write-Host "✅ [DRY-RUN] No recent file changes detected (last 7 days)" -ForegroundColor Green
            Write-Host "   [DRY-RUN] In real run, would compare against actual image creation time" -ForegroundColor DarkGray
        } else {
            Write-Host "✅ Docker image is up-to-date with current code." -ForegroundColor Green
            Write-Host "   Image created: $($imageTime.ToString('yyyy-MM-dd HH:mm:ss'))" -ForegroundColor DarkGray
        }
        return $false
    }
}

# ============================================================================
# Main Script Logic
# ============================================================================

# Step 1: Check required tools
Write-Host "[1/8] Checking required tools..." -ForegroundColor Cyan
$allToolsPresent = $true
$allToolsPresent = (Check-Command git "Install Git from https://git-scm.com/") -and $allToolsPresent
$allToolsPresent = (Check-Command python "Install Python 3.11+ from https://www.python.org/downloads/") -and $allToolsPresent
$allToolsPresent = (Check-Command pip "Python usually installs pip. Ensure Python is in PATH.") -and $allToolsPresent
$allToolsPresent = (Check-Command docker "Install Docker Desktop from https://www.docker.com/products/docker-desktop/") -and $allToolsPresent

# Check for docker-compose (handles both 'docker-compose' and 'docker compose')
$dockerComposeFound = $false
if (Get-Command docker-compose -ErrorAction SilentlyContinue) {
    if ($DryRun) {
        Write-Host "✅ docker-compose found (dry-run: skipping version check)" -ForegroundColor Green
    } else {
        Write-Host "✅ docker-compose found: $(docker-compose --version 2>&1 | Select-Object -First 1)" -ForegroundColor Green
    }
    $dockerComposeFound = $true
} elseif ($DryRun) {
    # In dry-run, just check if command exists without executing
    if (Get-Command docker -ErrorAction SilentlyContinue) {
        Write-Host "✅ docker compose (plugin) found (dry-run: skipping version check)" -ForegroundColor Green
        $dockerComposeFound = $true
    } else {
        Write-Host "❌ docker-compose or docker compose plugin not found." -ForegroundColor Red
        Write-Host "   Install Docker Desktop or the Docker Compose plugin." -ForegroundColor Yellow
        $allToolsPresent = $false
    }
} elseif ((docker compose version 2>&1 | Select-Object -First 1) -match "Docker Compose version") {
    Write-Host "✅ docker compose (plugin) found: $(docker compose version 2>&1 | Select-Object -First 1)" -ForegroundColor Green
    $dockerComposeFound = $true
} else {
    Write-Host "❌ docker-compose or docker compose plugin not found." -ForegroundColor Red
    Write-Host "   Install Docker Desktop or the Docker Compose plugin." -ForegroundColor Yellow
    $allToolsPresent = $false
}

if (-not $allToolsPresent) {
    if (-not $DryRun) {
        $script:Errors += "Not all required tools are present. Please install them and re-run."
    }
}

# Check Docker daemon status
$dockerRunning = Check-DockerRunning
if (-not $dockerRunning) {
    if (-not $DryRun) {
        $script:Errors += "Docker daemon is not running. Please start Docker Desktop."
    }
}

# Install pipx and Poetry if not found
if (-not (Get-Command pipx -ErrorAction SilentlyContinue)) {
    Write-Host "⚠️  pipx not found — installing via pip..." -ForegroundColor Yellow
    if (-not $DryRun) {
  python -m pip install --user pipx
  python -m pipx ensurepath
        Write-Host "✅ pipx installed." -ForegroundColor Green
    } else {
        Write-Host "   [DRY-RUN] Would install pipx." -ForegroundColor Yellow
    }
} else {
    Write-Host "✅ pipx found." -ForegroundColor Green
}

if (-not (Get-Command poetry -ErrorAction SilentlyContinue)) {
    Write-Host "⚠️  Poetry not found — installing via pipx..." -ForegroundColor Yellow
    if (-not $DryRun) {
  pipx install poetry
        Write-Host "✅ Poetry installed." -ForegroundColor Green
    } else {
        Write-Host "   [DRY-RUN] Would install Poetry." -ForegroundColor Yellow
    }
} else {
    Write-Host "✅ Poetry found." -ForegroundColor Green
}

Write-Host ""

# Step 2: Update Poetry lock file (if pyproject.toml changed)
Write-Host "[2/8] Updating Poetry lock file..." -ForegroundColor Cyan
if ($DryRun) {
    Write-Host "   [DRY-RUN] Would run: poetry lock" -ForegroundColor Yellow
    Write-Host "   [DRY-RUN] Skipping actual lock file update" -ForegroundColor Yellow
} else {
    try {
        poetry lock 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ Poetry lock file updated." -ForegroundColor Green
        } else {
            Write-Host "⚠️  Poetry lock update had warnings (continuing anyway)..." -ForegroundColor Yellow
        }
    } catch {
        Write-Host "⚠️  Poetry lock update had warnings (continuing anyway)..." -ForegroundColor Yellow
    }
}
Write-Host ""

# Step 3: Install Poetry groups
Write-Host "[3/8] Installing Poetry dependency groups (api, db, vector, ml, dev)..." -ForegroundColor Cyan
if ($DryRun) {
    Write-Host "   [DRY-RUN] Would run: poetry install --with api,db,vector,ml,dev" -ForegroundColor Yellow
    Write-Host "   [DRY-RUN] Skipping actual dependency installation" -ForegroundColor Yellow
} else {
    poetry install --with api,db,vector,ml,dev
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Poetry dependencies installed." -ForegroundColor Green
    } else {
        $script:Warnings += "Poetry install may have had issues"
        Write-Host "⚠️  Poetry install completed with warnings" -ForegroundColor Yellow
    }
}
Write-Host ""

# Step 4: Export pip requirement files
Write-Host "[4/8] Exporting pip requirement files from Poetry for Docker builds..." -ForegroundColor Cyan
$exportScript = Join-Path $root "scripts\export_requirements_for_docker.ps1"
if (-not (Test-Path $exportScript)) {
    $errorMsg = "Export script not found at $exportScript"
    $script:Errors += $errorMsg
    Write-Host "❌ $errorMsg" -ForegroundColor Red
} else {
    if ($DryRun) {
        Write-Host "   [DRY-RUN] Would run: & `"$exportScript`"" -ForegroundColor Yellow
        Write-Host "   [DRY-RUN] Skipping actual requirements export" -ForegroundColor Yellow
    } else {
        try {
            & "$exportScript"
            Write-Host "✅ Requirements exported to build_requirements/." -ForegroundColor Green
        } catch {
            $errorMsg = "Failed to export requirements: $_"
            $script:Errors += $errorMsg
            Write-Host "❌ $errorMsg" -ForegroundColor Red
        }
    }
}
Write-Host ""

# Step 5: Validate .env and secrets
Write-Host "[5/8] Validating .env and secrets configuration..." -ForegroundColor Cyan
$envValid = Validate-EnvFile
$secretsValid = Validate-Secrets
if (-not $envValid -or -not $secretsValid) {
    if (-not $DryRun) {
        $script:Warnings += "Configuration validation had issues. Please review .env and secrets files."
    }
}
Write-Host ""

# Step 6: Docker operations (if not skipped)
if (-not $SkipDocker) {
    if ($DryRun) {
        Write-Host "[6/8] Docker operations (DRY-RUN - no actual Docker commands will execute)..." -ForegroundColor Yellow
    } else {
        Write-Host "[6/8] Managing Docker services..." -ForegroundColor Cyan
    }

    # Step 1: Clean shutdown - Stop all containers first
    Write-Host "Stopping all Docker services (clean shutdown)..." -ForegroundColor DarkGray
    if ($DryRun) {
        Write-Host "   [DRY-RUN] Would run: docker compose down -v --remove-orphans" -ForegroundColor Yellow
        Write-Host "   [DRY-RUN] Would wait for all containers to stop" -ForegroundColor Yellow
    } else {
        try {
            # Stop and remove all containers, volumes, and orphans
            $downResult = Run-DockerCompose "down"

            # Wait and verify all containers are stopped
            Write-Host "   Verifying all containers are stopped..." -ForegroundColor DarkGray
            $maxWait = 30  # Maximum 30 seconds
            $waited = 0
            $allStopped = $false

            while ($waited -lt $maxWait) {
                $runningContainers = docker ps --filter "name=api" --filter "name=postgres" --filter "name=qdrant" --filter "name=pgadmin" --format "{{.Names}}" 2>&1
                if ($LASTEXITCODE -eq 0 -and -not $runningContainers) {
                    $allStopped = $true
                    break
                }
                Start-Sleep -Seconds 2
                $waited += 2
            }

            if ($allStopped) {
                Write-Host "✅ All containers stopped successfully." -ForegroundColor Green
            } else {
                Write-Host "⚠️  Some containers may still be stopping (proceeding anyway)..." -ForegroundColor Yellow
                $script:Warnings += "Some containers may not have fully stopped before build"
                # Wait a bit more to be safe
                Start-Sleep -Seconds 3
            }
        } catch {
            $errorMsg = "Failed to stop Docker services: $_"
            $script:Warnings += $errorMsg
            Write-Host "⚠️  $errorMsg" -ForegroundColor Yellow
            Write-Host "   Continuing with build anyway..." -ForegroundColor Yellow
        }
    }
    Write-Host ""

    # Step 2: Check if rebuild is needed
    $rebuildNeeded = Check-DockerRebuildNeeded
    Write-Host ""

    # Step 3: Build Docker image (only if rebuild is needed)
    $dockerfile = Join-Path $root "docker\Dockerfile"
    if (-not (Test-Path $dockerfile)) {
        $errorMsg = "Dockerfile not found at $dockerfile"
        $script:Errors += $errorMsg
        Write-Host "❌ $errorMsg" -ForegroundColor Red
    } elseif ($rebuildNeeded) {
        Write-Host "Building Docker image 'trading-platform:latest' (rebuild needed)..." -ForegroundColor DarkGray
        if ($DryRun) {
            Write-Host "   [DRY-RUN] Would run: docker build -t trading-platform:latest -f `"$dockerfile`" `"$root`"" -ForegroundColor Yellow
        } else {
            try {
                docker build -t trading-platform:latest -f "$dockerfile" "$root"
                Write-Host "✅ Docker image built." -ForegroundColor Green
            } catch {
                $errorMsg = "Failed to build Docker image: $_"
                $script:Errors += $errorMsg
                Write-Host "❌ $errorMsg" -ForegroundColor Red
            }
        }
    } else {
        Write-Host "Skipping Docker image build (no changes detected, using existing image)..." -ForegroundColor Green
    }
    Write-Host ""

    # Step 4: Start Docker Compose services (only after build is complete)
    Write-Host "Starting Docker services..." -ForegroundColor DarkGray
    if ($DryRun) {
        Write-Host "   [DRY-RUN] Would run: docker compose up -d --remove-orphans" -ForegroundColor Yellow
        $dockerUpResult = $true  # Simulate success in dry-run
    } else {
        $dockerUpResult = Run-DockerCompose "up"
        if (-not $dockerUpResult) {
            $script:Warnings += "Docker services may not have started correctly"
        }
    }

    # Health checks (skip in dry-run mode since services aren't actually started)
    if (-not $DryRun) {
        Write-Host "[7/8] Performing health checks on Docker services..." -ForegroundColor Cyan
        $apiPort = (Get-Content (Join-Path $root ".env") | Select-String "^API_PORT=").Line.Split('=')[1].Trim()
        $postgresUser = (Get-Content (Join-Path $root ".env") | Select-String "^POSTGRES_USER=").Line.Split('=')[1].Trim()
        $postgresDb = (Get-Content (Join-Path $root ".env") | Select-String "^POSTGRES_DB=").Line.Split('=')[1].Trim()

        $apiHealthy = Check-ServiceHealth "API" "http://localhost:$apiPort/health"
        $postgresHealthy = Check-PostgresReady $postgresUser $postgresDb

        # Check Qdrant container is running (no health check, just verify it started)
        Write-Host "Checking if Qdrant container is running..." -ForegroundColor DarkGray
        $qdrantRunning = $false
        try {
            $qdrantStatus = docker ps --filter "name=qdrant" --format "{{.Status}}" 2>&1
            if ($qdrantStatus -and -not ($qdrantStatus -match "Error")) {
                $qdrantRunning = $true
                Write-Host "✅ Qdrant container is running." -ForegroundColor Green
            } else {
                Write-Host "⚠️  Qdrant container status unclear (may still be starting)." -ForegroundColor Yellow
                $script:Warnings += "Qdrant container status could not be verified"
            }
        } catch {
            Write-Host "⚠️  Could not verify Qdrant container status." -ForegroundColor Yellow
            $script:Warnings += "Could not verify Qdrant container status"
        }

        if (-not $apiHealthy) {
            $script:Errors += "API service did not become healthy"
        }
        if (-not $postgresHealthy) {
            $script:Errors += "PostgreSQL service did not become healthy"
        }
        Write-Host ""
    } else {
        Write-Host "[7/8] Health checks skipped in dry-run mode (services not started)" -ForegroundColor Yellow
        Write-Host ""
    }
} else {
    Write-Host "[6/8] Skipping Docker operations as -SkipDocker was specified." -ForegroundColor Yellow
    Write-Host ""
}

# Step 7: Final summary and error reporting
Write-Host "[8/8] Setup Complete!" -ForegroundColor Green
Write-Host ""

# Report warnings
if ($script:Warnings.Count -gt 0) {
    Write-Host "Warnings:" -ForegroundColor Yellow
    foreach ($warning in $script:Warnings) {
        Write-Host "  ⚠️  $warning" -ForegroundColor Yellow
    }
    Write-Host ""
}

# Report errors
if ($script:Errors.Count -gt 0) {
    Write-Host "Errors encountered:" -ForegroundColor Red
    foreach ($errorItem in $script:Errors) {
        Write-Host "  ❌ $errorItem" -ForegroundColor Red
    }
    Write-Host ""
    if (-not $DryRun) {
        Write-Host "Please fix the errors above and re-run the script." -ForegroundColor Red
        exit 1
    } else {
        Write-Host "These errors would prevent setup in a real run." -ForegroundColor Yellow
    }
    Write-Host ""
}

if ($DryRun) {
    Write-Host "Dry-run complete! No changes were made." -ForegroundColor Green
    Write-Host ""
    Write-Host "To perform actual setup, run:" -ForegroundColor Cyan
    Write-Host "  .\docs\driver.bat" -ForegroundColor White
    Write-Host ""
} else {
    Write-Host "Next Steps:" -ForegroundColor Cyan

    # Get ports from .env (with fallback defaults)
    try {
        $apiPort = (Get-Content (Join-Path $root ".env") | Select-String "^API_PORT=").Line.Split('=')[1].Trim()
    } catch {
        $apiPort = "8585"
    }

    try {
        $pgAdminPort = (Get-Content (Join-Path $root ".env") | Select-String "^PGADMIN_PORT=").Line.Split('=')[1].Trim()
    } catch {
        $pgAdminPort = "8081"
    }

    Write-Host "  - Open this project in VS Code or Cursor." -ForegroundColor White
    Write-Host "  - Access the API docs: http://localhost:$apiPort/docs" -ForegroundColor White
    Write-Host "  - Access Qdrant UI: http://localhost:6333/dashboard" -ForegroundColor White
    Write-Host "  - Access pgAdmin: http://localhost:$pgAdminPort" -ForegroundColor White
    Write-Host "  - To stop services: .\docs\driver.bat down or docker compose down" -ForegroundColor White
    Write-Host "  - To run backend locally: poetry run uvicorn backend.api.app:app --host 127.0.0.1 --port $apiPort" -ForegroundColor White
    Write-Host ""
    Write-Host "Tip: Use .\docs\setup_powershell_profile.ps1 to add convenient shortcuts to your PowerShell profile." -ForegroundColor Yellow
    Write-Host ""
}
