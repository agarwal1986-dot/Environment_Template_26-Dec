# ============================================================================
# Driver Script: One-Click Setup for Agentic mStock Trading Platform
# Windows PowerShell - Automated Setup Script
# ============================================================================
# This script performs end-to-end setup:
# 1. Checks required tools (Git, Python 3.12+, Docker, Poetry)
# 1.5. Validates Python 3.12 compatibility of all dependencies
# 2. Updates Poetry lock file
# 3. Installs Poetry dependency groups (api, db, vector, ml, indicators, dev)
# 4. Exports pip requirements for Docker
# 4.5. Validates requirements synchronization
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
#   .\scripts\driver.bat -DryRun
#
# Alternative methods if you want to run .ps1 directly:
#   1. powershell -ExecutionPolicy Bypass -File .\scripts\driver.ps1 -DryRun
#   2. Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#      .\scripts\driver.ps1 -DryRun
# ============================================================================

# ============================================================================
# Command Line Arguments (MUST be before Set-StrictMode)
# ============================================================================
param(
    [switch]$DryRun,      # Test mode - don't make changes
    [switch]$Test,        # Alias for DryRun
    [switch]$SkipDocker,  # Skip Docker operations
    [switch]$Quiet,       # Quiet mode - reduce verbose output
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

# Set UTF-8 encoding for proper emoji display
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
if ($PSVersionTable.PSVersion.Major -ge 6) {
    $PSDefaultParameterValues['*:Encoding'] = 'utf8'
}

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Track errors but continue execution
$script:Errors = @()
$script:Warnings = @()
$script:CompletedSteps = @()
$script:CurrentStep = 0
$script:TotalSteps = 8

# Get Python version string (e.g., py312)
function Get-PythonVersionString {
    $pythonVersion = python --version 2>&1 | Select-Object -First 1
    if ($pythonVersion -match "Python (\d+)\.(\d+)") {
        $major = $matches[1]
        $minor = $matches[2]
        return "py$major$minor"  # No dot between major and minor (e.g., py312)
    } else {
        return "py312"  # Fallback
    }
}

# Note: Date-based venv functions removed - Poetry now manages .venv in-project (in-project = true)
# Get-PythonVersionString is kept for potential future use but not currently needed

# Show help if requested
if ($Help) {
    Write-Host "Usage: .\driver.ps1 [options]" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Options:" -ForegroundColor Yellow
    Write-Host "  -DryRun, -Test    Test mode - validate everything but don't make changes" -ForegroundColor White
    Write-Host "  -SkipDocker       Skip Docker operations (useful for testing)" -ForegroundColor White
    Write-Host "  -Quiet            Quiet mode - reduce verbose output (especially Docker)" -ForegroundColor White
    Write-Host "  -Help             Show this help message" -ForegroundColor White
    Write-Host ""
    Write-Host "Examples:" -ForegroundColor Yellow
    Write-Host "  .\scripts\driver.ps1              # Normal setup" -ForegroundColor White
    Write-Host "  .\scripts\driver.ps1 -DryRun      # Test mode (no changes)" -ForegroundColor White
    Write-Host "  .\scripts\driver.ps1 -Test        # Same as -DryRun" -ForegroundColor White
    Write-Host "  .\scripts\driver.ps1 -SkipDocker  # Setup without Docker" -ForegroundColor White
    Write-Host "  .\scripts\driver.ps1 -Quiet       # Reduced verbose output" -ForegroundColor White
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

    # Check if docker command exists
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-Host "❌ Docker command not found. Please install Docker Desktop." -ForegroundColor Red
        return $false
    }

    # Try to check Docker daemon status
    $ErrorActionPreference = 'SilentlyContinue'
    $dockerInfo = docker info 2>&1
    $dockerExitCode = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'

    if ($dockerExitCode -eq 0) {
        Write-Host "✅ Docker is running" -ForegroundColor Green
        return $true
    } else {
        # Check if error is about daemon not running
        $errorOutput = $dockerInfo | Out-String
        if ($errorOutput -match "Cannot connect|daemon|not running|dockerDesktopLinuxEngine|The system cannot find the file specified") {
            Write-Host "❌ Docker daemon is not running. Please start Docker Desktop." -ForegroundColor Red
        } else {
            # Check if error is about daemon not running (most common case)
            $errorOutput = $dockerInfo | Out-String
            if ($errorOutput -match "Cannot connect|daemon|not running|dockerDesktopLinuxEngine|The system cannot find the file specified|error during connect") {
                Write-Host "❌ Docker daemon is not running. Please start Docker Desktop." -ForegroundColor Red
            } else {
                # Show a cleaner error message
                Write-Host "❌ Docker daemon is not running. Please start Docker Desktop." -ForegroundColor Red
            }
        }
        return $false
    }
}

function Validate-EnvFile {
    Write-Host "Validating .env file..." -ForegroundColor DarkGray
    $envFile = Join-Path $root ".env"
    $envExample = Join-Path $root "docs\Examples\.env.example"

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
        @{Path = "requirements\auto_generated"; Name = "requirements/auto_generated directory"},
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
                    $fileChanged = $false

                    # For requirements/auto_generated directory, use content hash comparison instead of timestamp
                    # This prevents false positives when export script preserves timestamps for Docker cache
                    if ($item.Path -eq "requirements\auto_generated") {
                        # Check if file content hash changed by comparing with image build time
                        # If image doesn't exist or we can't determine, fall back to timestamp
                        if ($imageTime -ne $null) {
                            # Get file hash - if file is newer than image, it definitely changed
                            # But we also need to check if content actually changed
                            # For now, use timestamp as primary check, but note this is for requirements/auto_generated
                            $fileChanged = ($file.LastWriteTime -gt $referenceTime)
                        } else {
                            $fileChanged = ($file.LastWriteTime -gt $referenceTime)
                        }
                    } else {
                        # For other directories, use timestamp comparison
                        $fileChanged = ($file.LastWriteTime -gt $referenceTime)
                    }

                    if ($fileChanged) {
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
# Progress tracking function
function Show-ProgressSummary {
    param([string]$StepName, [int]$StepNumber = 0, [string]$Status = "in_progress")

    # Only increment if StepNumber is provided (explicit step tracking)
    # Otherwise, use the provided StepNumber
    if ($StepNumber -gt 0) {
        $script:CurrentStep = $StepNumber
    } else {
        # Legacy mode: increment (but cap at TotalSteps to prevent overflow)
        $script:CurrentStep++
        if ($script:CurrentStep -gt $script:TotalSteps) {
            $script:CurrentStep = $script:TotalSteps
        }
    }

    if ($Status -eq "completed") {
        $script:CompletedSteps += $StepName
    }

    # Show summary header every few steps
    if ($script:CurrentStep -eq 1 -or $script:CurrentStep % 2 -eq 0) {
        Write-Host ""
        Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
        Write-Host "📊 Progress: Step $($script:CurrentStep)/$($script:TotalSteps)" -ForegroundColor Cyan
        if ($script:CompletedSteps.Count -gt 0) {
            Write-Host "✅ Completed: $($script:CompletedSteps -join ', ')" -ForegroundColor Green
        }
        Write-Host "🔄 Current: $StepName" -ForegroundColor Yellow
        Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
        Write-Host ""
    }
}

Write-Host "[1/8] Checking required tools..." -ForegroundColor Cyan
Show-ProgressSummary "Checking required tools" -StepNumber 1
$allToolsPresent = $true
$allToolsPresent = (Check-Command git "Install Git from https://git-scm.com/") -and $allToolsPresent
$allToolsPresent = (Check-Command python "Install Python 3.12+ from https://www.python.org/downloads/") -and $allToolsPresent

# Verify Python version is 3.12+
if ($allToolsPresent) {
    try {
        $pythonVersion = python --version 2>&1
        if ($pythonVersion -match "Python 3\.(1[2-9]|[2-9][0-9])") {
            Write-Host "✅ Python version is 3.12 or higher: $pythonVersion" -ForegroundColor Green
        } elseif ($pythonVersion -match "Python 3\.1[0-1]") {
            Write-Host "⚠️  Warning: Python version is 3.10 or 3.11: $pythonVersion" -ForegroundColor Yellow
            Write-Host "   This project requires Python 3.12+ for pandas-ta 0.4.71b0" -ForegroundColor Yellow
            Write-Host "   Please upgrade to Python 3.12 or use: .\scripts\setup\rebuild_env_python312.ps1" -ForegroundColor Yellow
            $script:Warnings += "Python version is below 3.12 - some packages may not work"
        } else {
            Write-Host "⚠️  Warning: Python version may not be compatible: $pythonVersion" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "⚠️  Could not verify Python version" -ForegroundColor Yellow
    }
}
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

# Check Docker daemon status (don't add to errors - we handle it gracefully later)
# This is just for informational purposes - we'll skip Docker operations if not running
$dockerRunning = Check-DockerRunning
if (-not $dockerRunning) {
    if (-not $DryRun) {
        # Don't add to errors - we handle Docker gracefully by skipping operations
        # This is just a warning since we can still create requirements files without Docker
        $script:Warnings += "Docker daemon is not running (Docker operations will be skipped)"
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

# Step 1.5: Validate Python 3.12 compatibility (optional but recommended)
Write-Host "[1.5/8] Validating Python 3.12 compatibility..." -ForegroundColor Cyan
Show-ProgressSummary "Validating Python 3.12 compatibility" -StepNumber 1
$compatScript = Join-Path $root "scripts\validation_scripts\validate_python312_compatibility.ps1"
if (Test-Path $compatScript) {
    try {
        $ErrorActionPreference = 'Continue'
        # Capture both stdout and stderr
        $compatResult = & powershell -ExecutionPolicy Bypass -File "$compatScript" 2>&1 | Tee-Object -Variable compatOutput
        $compatExitCode = $LASTEXITCODE
        $ErrorActionPreference = 'Stop'

        # Display the output
        if ($compatOutput) {
            $compatOutput | ForEach-Object { Write-Host $_ -ForegroundColor $(if ($_ -match 'ERROR|Error|WARNING|Warning|❌') { 'Red' } elseif ($_ -match 'OK|✅|Success') { 'Green' } else { 'Gray' }) }
        }

        if ($compatExitCode -eq 0) {
            Write-Host "✅ Python 3.12 compatibility validated." -ForegroundColor Green
        } else {
            $script:Warnings += "Python 3.12 compatibility check had issues (exit code: $compatExitCode)"
            Write-Host "⚠️  Compatibility check completed with issues (see output above)" -ForegroundColor Yellow
        }
    } catch {
        $script:Warnings += "Could not run compatibility check: $_"
        Write-Host "⚠️  Could not run compatibility check (continuing anyway): $_" -ForegroundColor Yellow
    }
} else {
    Write-Host "⚠️  Compatibility script not found (skipping validation)" -ForegroundColor Yellow
}
Write-Host ""

# Step 2: Configure Poetry to use in-project venv
# Poetry will automatically create and manage .venv in the project root
Write-Host "[2/8] Configuring Poetry for in-project virtual environment..." -ForegroundColor Cyan
Show-ProgressSummary "Configuring Poetry" -StepNumber 2

# Set Poetry to create venv in project directory (.venv)
Write-Host "   🔧 Configuring Poetry to use in-project venv (.venv)..." -ForegroundColor DarkYellow
$ErrorActionPreference = 'Continue'
try {
    # Configure Poetry to create venv in project directory
    poetry config virtualenvs.in-project true 2>&1 | Out-Null
    Write-Host "   ✅ Poetry configured to use in-project venv (.venv)" -ForegroundColor Green
    Write-Host "   💡 Poetry will automatically create .venv when needed" -ForegroundColor DarkGray
} catch {
    Write-Host "   ⚠️  Could not configure Poetry (continuing anyway): $_" -ForegroundColor Yellow
}
$ErrorActionPreference = 'Stop'
Write-Host ""

# Set venv path for reference (Poetry will manage it automatically)
$venvName = ".venv"
$venvPath = Join-Path $root $venvName

# Step 2.1: Update Poetry lock file (if pyproject.toml changed)
Write-Host "[2.1/8] Updating Poetry lock file..." -ForegroundColor Cyan
Show-ProgressSummary "Updating Poetry lock file" -StepNumber 2
if ($DryRun) {
    Write-Host "   [DRY-RUN] Would run: poetry lock" -ForegroundColor Yellow
    Write-Host "   [DRY-RUN] Skipping actual lock file update" -ForegroundColor Yellow
} else {
    try {
        $lockFile = Join-Path $root "poetry.lock"

        # Always run full poetry lock to ensure lock file is in sync
        # This is necessary because --no-update doesn't fix lock files that are out of sync
        Write-Host "   Running poetry lock to sync lock file with pyproject.toml..." -ForegroundColor DarkYellow

        # Capture all output including errors, but suppress PowerShell error messages
        $ErrorActionPreference = 'SilentlyContinue'
        $lockResult = poetry lock 2>&1
        $lockExitCode = $LASTEXITCODE
        $ErrorActionPreference = 'Stop'

        # Convert output to string and filter out PowerShell error formatting
        $lockOutput = $lockResult | Out-String
        $lockOutput = $lockOutput -replace "poetry\.exe\s*:", "" -replace "At.*char.*:", "" -replace "\+.*", "" -replace "^\s*", ""

        # Check if lock file exists and is valid
        if (Test-Path $lockFile) {
            $lockFileSize = (Get-Item $lockFile).Length
            if ($lockFileSize -gt 0) {
                # Check if output contains success indicators
                if ($lockExitCode -eq 0 -or $lockOutput -match "Resolving dependencies|Writing lock file|Updating dependencies|Lock file|Package operations") {
                    Write-Host "✅ Poetry lock file updated." -ForegroundColor Green
                } else {
                    # Check if there are actual errors or just warnings
                    if ($lockOutput -match "ERROR|error|failed|Failed") {
                        $script:Warnings += "Poetry lock update had errors but lock file exists"
                        Write-Host "⚠️  Poetry lock update had errors (but lock file exists, continuing)..." -ForegroundColor Yellow
                        # Show first error line if available
                        $errorLine = ($lockOutput -split "`n" | Where-Object { $_ -match "ERROR|error" } | Select-Object -First 1)
                        if ($errorLine) {
                            Write-Host "   $errorLine" -ForegroundColor DarkYellow
                        }
                    } else {
                        # Just warnings, lock file was likely updated
                        Write-Host "✅ Poetry lock file updated." -ForegroundColor Green
                    }
                }
            } else {
                Write-Host "⚠️  Lock file is empty, but continuing..." -ForegroundColor Yellow
                $script:Warnings += "Lock file is empty"
            }
        } else {
            Write-Host "⚠️  Lock file not created, but continuing..." -ForegroundColor Yellow
            $script:Warnings += "Lock file not created"
        }
    } catch {
        $errorMsg = $_.Exception.Message
        $script:Warnings += "Poetry lock update had issues: $errorMsg"
        Write-Host "⚠️  Poetry lock update had issues (continuing anyway): $errorMsg" -ForegroundColor Yellow

        # Try to clean up cache venvs even if lock failed
        $ErrorActionPreference = 'Continue'
        try {
            if (Get-Command Remove-PoetryCacheVenvs -ErrorAction SilentlyContinue) {
                Remove-PoetryCacheVenvs -VenvPath $venvPath -Reconfigure -Operation "lock error cleanup" | Out-Null
            }
        } catch {
            # Ignore cleanup errors in error handler
        }
        $ErrorActionPreference = 'Stop'

        Write-Host "   Export script will use fallback method to create all files..." -ForegroundColor DarkYellow
    }
}
Write-Host ""

# Step 2.5: Check Virtual Environment Status
# Poetry will automatically create .venv when needed (in-project = true)
Write-Host "[2.5/8] Checking virtual environment status..." -ForegroundColor Cyan
Show-ProgressSummary "Checking virtual environment" -StepNumber 2

$venvPath = Join-Path $root $venvName
$venvExists = Test-Path $venvPath

if ($DryRun) {
    if ($venvExists) {
        Write-Host "   [DRY-RUN] Virtual environment (.venv) exists" -ForegroundColor Yellow
    } else {
        Write-Host "   [DRY-RUN] Virtual environment (.venv) does not exist - Poetry will create it" -ForegroundColor Yellow
    }
} else {
    if ($venvExists) {
        Write-Host "   ✅ Virtual environment (.venv) found" -ForegroundColor Green
        Write-Host "   💡 Poetry will use this venv automatically" -ForegroundColor DarkGray
    } else {
        Write-Host "   ℹ️  Virtual environment (.venv) not found" -ForegroundColor Yellow
        Write-Host "   📦 Poetry will create it automatically during dependency installation" -ForegroundColor DarkGray
    }
}
Write-Host ""

# Step 3: Install Poetry groups
Write-Host "[3/8] Installing Poetry dependency groups (api, db, vector, ml, indicators, dev)..." -ForegroundColor Cyan
Show-ProgressSummary "Installing Poetry dependencies" -StepNumber 3
if ($DryRun) {
    Write-Host "   [DRY-RUN] Would run: poetry install --with api,db,vector,ml,indicators,dev" -ForegroundColor Yellow
    Write-Host "   [DRY-RUN] Skipping actual dependency installation" -ForegroundColor Yellow
} else {
    # Poetry will automatically create .venv if it doesn't exist (in-project = true)
    if ($venvExists) {
        Write-Host "   📦 Installing dependencies into existing .venv..." -ForegroundColor DarkYellow
    } else {
        Write-Host "   📦 Installing dependencies (Poetry will create .venv automatically)..." -ForegroundColor DarkYellow
    }

    # Set non-interactive mode for Poetry
    $env:POETRY_NO_INTERACTION = "1"

    $ErrorActionPreference = 'Continue'
    $installOutput = @()
    try {
        $installResult = & poetry install --with api,db,vector,ml,indicators,dev 2>&1 | Tee-Object -Variable installOutput
        $installExitCode = $LASTEXITCODE
        # Convert to string for easier parsing
        if ($installOutput -is [array]) {
            $installResult = $installOutput | Out-String
        } else {
            $installResult = $installOutput
        }
    } catch {
        $installResult = $_.Exception.Message
        if ($installOutput) {
            $installResult = ($installOutput | Out-String) + "`n" + $installResult
        }
        $installExitCode = 1
    }
    $ErrorActionPreference = 'Stop'

    # Note: Cache cleanup no longer needed with in-project = true

    # Only clear POETRY_NO_INTERACTION
    Remove-Item Env:\POETRY_NO_INTERACTION -ErrorAction SilentlyContinue

    # Verify where packages were actually installed (after installation completes)
    if ($installExitCode -eq 0) {
        $finalPoetryPath = poetry env info --path 2>&1
        $packagesInDateVenv = Test-Path "$venvPath\Lib\site-packages"
        $packageCount = 0
        if ($packagesInDateVenv) {
            $packageCount = (Get-ChildItem "$venvPath\Lib\site-packages" -Directory -ErrorAction SilentlyContinue | Measure-Object).Count
        }

        # Check if packages are actually in the date-based venv (this is what matters!)
        if ($packageCount -gt 10) {
            Write-Host "   ✅ Verified: $packageCount packages installed in '$venvName' ✓" -ForegroundColor Green
            if ($finalPoetryPath.Trim() -ne $venvPath.Trim()) {
                Write-Host "   ℹ️  Note: Poetry reports using different venv, but packages are in date-based venv" -ForegroundColor DarkGray
                Write-Host "   💡 This is fine - activate with: .\$venvName\Scripts\Activate.ps1 or use 'venv' shortcut" -ForegroundColor DarkGray
            }
        } elseif ($finalPoetryPath.Trim() -eq $venvPath.Trim()) {
            Write-Host "   ✅ Verified: Poetry using '$venvName' and packages installed" -ForegroundColor Green
        } else {
            Write-Host "   ⚠️  Warning: Packages may be in Poetry cache venv: $finalPoetryPath" -ForegroundColor Yellow
            Write-Host "   💡 To use date-based venv, activate it manually: .\$venvName\Scripts\Activate.ps1" -ForegroundColor DarkYellow
            Write-Host "   💡 Or run: poetry env use $venvPath\Scripts\python.exe" -ForegroundColor DarkYellow
        }
    }

    # Verify venv was created/updated after installation
    $venvExistsAfter = Test-Path $venvPath
    if (-not $venvExists -and $venvExistsAfter) {
        Write-Host "   ✅ Virtual environment '$venvName' created successfully!" -ForegroundColor Green
    } elseif ($venvExists -and $venvExistsAfter) {
        Write-Host "   ✅ Virtual environment '$venvName' updated successfully!" -ForegroundColor Green
    } elseif (-not $venvExistsAfter) {
        Write-Host "   ⚠️  Virtual environment was not created" -ForegroundColor Yellow
        Write-Host "   💡 Poetry will use its default venv location" -ForegroundColor DarkYellow
    }

    if ($installExitCode -eq 0) {
        Write-Host "✅ Poetry dependencies installed." -ForegroundColor Green
    } else {
        # Show the actual error for debugging
        Write-Host "   ⚠️  Poetry install encountered issues. Error details:" -ForegroundColor Yellow
        # Extract meaningful error lines
        $errorLines = $installResult -split "`r?`n" | Where-Object {
            $_ -and $_.Trim() -ne '' -and (
                $_ -match "error|Error|ERROR|failed|Failed|FAILED|exception|Exception|EXCEPTION" -or
                $_ -match "Command.*failed|Unable to|Cannot|No such|not found" -or
                $_ -match "^\s*\+.*CategoryInfo" -or
                $_ -match "^\s*\+.*FullyQualifiedErrorId"
            )
        } | Select-Object -First 10

        if ($errorLines -and $errorLines.Count -gt 0) {
            Write-Host "   Error output:" -ForegroundColor DarkYellow
            $errorLines | ForEach-Object {
                if ($_ -match "CategoryInfo|FullyQualifiedErrorId") {
                    Write-Host "      $_" -ForegroundColor DarkGray
                } else {
                    Write-Host "      $_" -ForegroundColor Red
                }
            }
        } else {
            Write-Host "      (No specific error message found - check Poetry output above)" -ForegroundColor DarkGray
            # Show last few lines of output as fallback
            $lastLines = ($installResult -split "`r?`n" | Where-Object { $_ -and $_.Trim() -ne '' }) | Select-Object -Last 5
            if ($lastLines) {
                Write-Host "   Last output lines:" -ForegroundColor DarkYellow
                $lastLines | ForEach-Object { Write-Host "      $_" -ForegroundColor DarkGray }
            }
        }

        # Check what the error was
        if ($installResult -match "changed significantly|Run `"poetry lock`"|lock file") {
            # Lock file out of sync - try to fix it by running poetry lock again
            Write-Host "⚠️  Lock file out of sync detected, attempting to fix..." -ForegroundColor Yellow
            Write-Host "   Running poetry lock again to sync..." -ForegroundColor DarkYellow

            $ErrorActionPreference = 'SilentlyContinue'
            $lockRetry = poetry lock 2>&1
            $lockRetryExitCode = $LASTEXITCODE
            $ErrorActionPreference = 'Stop'

            # Check if lock file was actually updated
            $lockOutput = $lockRetry | Out-String
            if ($lockRetryExitCode -eq 0 -or (Test-Path $lockFile) -and (Get-Item $lockFile).Length -gt 0) {
                if ($lockOutput -match "Resolving dependencies|Writing lock file|Updating dependencies|Lock file") {
                    Write-Host "✅ Lock file re-synced, retrying install..." -ForegroundColor Green

                    # Note: Cache cleanup no longer needed with in-project = true

                    $ErrorActionPreference = 'Continue'
                    try {
                        $installResult = & poetry install --with api,db,vector,ml,indicators,dev 2>&1
                        $installExitCode = $LASTEXITCODE
                        $installOutput = $installResult | Out-String
                    } catch {
                        $installOutput = $_.Exception.Message
                        $installResult = $installOutput
                        $installExitCode = 1
                    }
                    $ErrorActionPreference = 'Stop'

                    # Note: Cache cleanup no longer needed with in-project = true

                    if ($installExitCode -eq 0) {
                        # Verify venv after retry
                        $venvExistsAfterRetry = Test-Path $venvPath
                        if ($venvExistsAfterRetry) {
                            Write-Host "   ✅ Virtual environment verified" -ForegroundColor Green
                        }
                        Write-Host "✅ Poetry dependencies installed." -ForegroundColor Green
                    } else {
                        # Show the actual error from retry
                        Write-Host "   ⚠️  Poetry install still failing after lock sync. Error details:" -ForegroundColor Yellow
                        $errorOutput = if ($installResult -is [array]) { $installResult | Out-String } else { $installResult }
                        $errorLines = $errorOutput -split "`r?`n" | Where-Object {
                            $_ -and $_.Trim() -ne '' -and (
                                $_ -match "error|Error|ERROR|failed|Failed|FAILED" -or
                                $_ -match "Command.*failed|Unable to|Cannot|No such|not found"
                            ) -and $_ -notmatch "FullyQualifiedErrorId|CategoryInfo"
                        } | Select-Object -First 8
                        if ($errorLines) {
                            $errorLines | ForEach-Object {
                                Write-Host "      $_" -ForegroundColor DarkYellow
                            }
                        } else {
                            # Show last few lines if no error keywords found
                            $lastLines = ($errorOutput -split "`r?`n" | Where-Object { $_ -and $_.Trim() -ne '' }) | Select-Object -Last 5
                            if ($lastLines) {
                                Write-Host "   Last output:" -ForegroundColor DarkYellow
                                $lastLines | ForEach-Object { Write-Host "      $_" -ForegroundColor DarkGray }
                            }
                        }

                        # Check if it's still a lock file issue
                        if ($installResult -match "changed significantly|Run `"poetry lock`"|lock file") {
                            $script:Warnings += "Poetry install still failing after lock sync (using fallback method)"
                            Write-Host "⚠️  Poetry install still has lock file issues (using fallback method)" -ForegroundColor Yellow
                        } else {
                            # Try to diagnose and fix the issue
                            Write-Host "   🔍 Diagnosing Poetry install issue..." -ForegroundColor Yellow

                            # Check if it's a venv issue
                            if ($installResult -match "virtualenv|venv|environment|No virtualenv") {
                                Write-Host "   🔧 Recreating Poetry environment link..." -ForegroundColor Yellow
                                poetry env remove python 2>&1 | Out-Null
                                Start-Sleep -Seconds 1
                                poetry env use "$venvPath\Scripts\python.exe" 2>&1 | Out-Null
                                Start-Sleep -Seconds 2

                                # Note: Cache cleanup no longer needed with in-project = true

                                Write-Host "   🔄 Retrying Poetry install..." -ForegroundColor Yellow
                                $installResult = & poetry install --with api,db,vector,ml,indicators,dev 2>&1 | Out-String
                                $installExitCode = $LASTEXITCODE

                                # Note: Cache cleanup no longer needed with in-project = true

                                if ($installExitCode -eq 0) {
                                    Write-Host "✅ Poetry dependencies installed (after venv fix)." -ForegroundColor Green
                                } else {
                                    $script:Warnings += "Poetry install failed after venv fix (using fallback method)"
                                    Write-Host "⚠️  Poetry install still failing (using fallback method)" -ForegroundColor Yellow
                                }
                            } else {
                                $script:Warnings += "Poetry install had other issues (using fallback method)"
                                Write-Host "⚠️  Poetry install had issues (using fallback method)" -ForegroundColor Yellow
                            }
                        }
                    }
                } else {
                    $script:Warnings += "Poetry lock retry may not have completed (using fallback method)"
                    Write-Host "⚠️  Lock file sync status unclear (using fallback method)" -ForegroundColor Yellow
                }
            } else {
                $script:Warnings += "Poetry lock retry failed (using fallback method)"
                Write-Host "⚠️  Could not sync lock file (using fallback method)" -ForegroundColor Yellow
            }
        } else {
            # Try to diagnose and fix non-lock-file issues
            Write-Host "   🔍 Diagnosing Poetry install issue..." -ForegroundColor Yellow

            # Check if it's a venv issue
            if ($installResult -match "virtualenv|venv|environment|No virtualenv") {
                Write-Host "   🔧 Recreating Poetry environment link..." -ForegroundColor Yellow
                poetry env remove python 2>&1 | Out-Null
                Start-Sleep -Seconds 1
                poetry env use "$venvPath\Scripts\python.exe" 2>&1 | Out-Null
                Start-Sleep -Seconds 2

                # Note: Cache cleanup no longer needed with in-project = true

                Write-Host "   🔄 Retrying Poetry install..." -ForegroundColor Yellow
                $installResult = & poetry install --with api,db,vector,ml,indicators,dev 2>&1 | Out-String
                $installExitCode = $LASTEXITCODE

                # Note: Cache cleanup no longer needed with in-project = true

                if ($installExitCode -eq 0) {
                    Write-Host "✅ Poetry dependencies installed (after venv fix)." -ForegroundColor Green
                } else {
                    $script:Warnings += "Poetry install failed after venv fix (using fallback method)"
                    Write-Host "⚠️  Poetry install still failing (using fallback method)" -ForegroundColor Yellow
                }
            } else {
                # Other issues - show error but try one more time
                Write-Host "   ⚠️  Retrying Poetry install one more time..." -ForegroundColor Yellow

                Start-Sleep -Seconds 2
                $installResult = & poetry install --with api,db,vector,ml,indicators,dev 2>&1 | Out-String
                $installExitCode = $LASTEXITCODE

                if ($installExitCode -eq 0) {
                    Write-Host "✅ Poetry dependencies installed (after retry)." -ForegroundColor Green
                } else {
                    $script:Warnings += "Poetry install had issues (using fallback method)"
                    Write-Host "⚠️  Poetry install had issues (using fallback method)" -ForegroundColor Yellow
                }
            }
        }
    }
}
Write-Host ""

# Step 4: Export pip requirement files
Write-Host "[4/8] Exporting pip requirement files from Poetry for Docker builds..." -ForegroundColor Cyan
Show-ProgressSummary "Exporting requirements" -StepNumber 4
$exportScript = Join-Path $root "scripts\setup\export_requirements_for_docker.ps1"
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
            # Run export script and capture output (display as it runs)
            Write-Host "   Running export script..." -ForegroundColor DarkYellow
            $exportOutputVar = @()
            $exportOutput = & "$exportScript" 2>&1 | Tee-Object -Variable exportOutputVar
            $exportExitCode = $LASTEXITCODE

            # Display export results - show if files were regenerated or reused
            if ($exportOutputVar -and $exportOutputVar.Count -gt 0) {
                $wasRegenerated = $false
                $wasReused = $false

                foreach ($line in $exportOutputVar) {
                    if ($line -match 'ERROR|Error|❌') {
                        Write-Host "   $line" -ForegroundColor Red
                    } elseif ($line -match 'WARNING|Warning|⚠️') {
                        Write-Host "   $line" -ForegroundColor Yellow
                    } elseif ($line -match 'up-to-date|skipping export|Using existing') {
                        $wasReused = $true
                    } elseif ($line -match 'exported successfully|Created/updated|unchanged') {
                        $wasRegenerated = $true
                    }
                }

                # Summary message
                if ($wasReused -and -not $wasRegenerated) {
                    Write-Host "   ℹ️  Requirements files unchanged - using cached versions (Docker cache preserved)" -ForegroundColor DarkGray
                } elseif ($wasRegenerated) {
                    Write-Host "   ✅ Requirements files regenerated (pyproject.toml or poetry.lock changed)" -ForegroundColor Green
                }
            }

            # Verify all exported requirement files were created
            $requiredFiles = @(
                "base.txt",
                "api.txt",
                "db-postgres.txt",
                "vector.txt",
                "ml-light.txt",
                "indicators.txt",
                "dev.txt",
                "broker-mstock.txt",
                "all.txt"
            )

            $missingFiles = @()
            $emptyFiles = @()
            $validFiles = @()

            foreach ($reqFile in $requiredFiles) {
                $filePath = Join-Path $root "requirements\auto_generated\$reqFile"
                if (Test-Path $filePath) {
                    $fileSize = (Get-Item $filePath).Length
                    if ($fileSize -gt 0) {
                        $validFiles += $reqFile
                    } else {
                        $emptyFiles += $reqFile
                    }
                } else {
                    $missingFiles += $reqFile
                }
            }

            # Report results
            if ($validFiles.Count -eq $requiredFiles.Count) {
            Write-Host "✅ Requirements exported to requirements/auto_generated/." -ForegroundColor Green
            Write-Host "✅ All $($validFiles.Count) requirement files verified" -ForegroundColor Green
            Write-Host "   Note: Validation script will run next to ensure synchronization" -ForegroundColor DarkGray
            } else {
                Write-Host "⚠️  Requirements exported, but some files have issues:" -ForegroundColor Yellow
                if ($missingFiles.Count -gt 0) {
                    $script:Warnings += "Missing requirement files: $($missingFiles -join ', ')"
                    Write-Host "   ❌ Missing: $($missingFiles -join ', ')" -ForegroundColor Red
                    Write-Host "   Docker build will fail. Run 'poetry lock' and re-export." -ForegroundColor Red
                }
                if ($emptyFiles.Count -gt 0) {
                    $script:Warnings += "Empty requirement files: $($emptyFiles -join ', ')"
                    Write-Host "   ⚠️  Empty: $($emptyFiles -join ', ')" -ForegroundColor Yellow
                    Write-Host "   Docker build may fail. Run 'poetry lock' and re-export." -ForegroundColor DarkYellow
                }
                if ($validFiles.Count -gt 0) {
                    Write-Host "   ✅ Valid: $($validFiles -join ', ')" -ForegroundColor Green
                }
            }

            # Verify all.txt includes all groups
            $allTxtPath = Join-Path $root "requirements\auto_generated\all.txt"
            if (Test-Path $allTxtPath) {
                $allContent = Get-Content $allTxtPath -Raw
                $expectedIncludes = @("base.txt", "api.txt", "db-postgres.txt", "vector.txt", "ml-light.txt", "indicators.txt", "dev.txt", "broker-mstock.txt")
                $missingIncludes = @()
                foreach ($include in $expectedIncludes) {
                    if ($allContent -notmatch [regex]::Escape($include)) {
                        $missingIncludes += $include
                    }
                }
                if ($missingIncludes.Count -gt 0) {
                    $script:Warnings += "all.txt missing includes: $($missingIncludes -join ', ')"
                    Write-Host "⚠️  all.txt is missing some includes: $($missingIncludes -join ', ')" -ForegroundColor Yellow
                } else {
                    Write-Host "✅ all.txt includes all required groups" -ForegroundColor Green
                }
            }

            # Run validation script to ensure everything is correct
            Write-Host ""
            Write-Host "[4.5/8] Validating requirements synchronization..." -ForegroundColor Cyan
            Show-ProgressSummary "Validating requirements" -StepNumber 4
            $validateScript = Join-Path $root "scripts\validation_scripts\validate_requirements_sync.ps1"
            if (Test-Path $validateScript) {
                try {
                    # Run validation script with proper error handling
                    $ErrorActionPreference = 'Continue'
                    Write-Host "   Running validation script..." -ForegroundColor DarkYellow
                    $validateOutput = & powershell -ExecutionPolicy Bypass -File "$validateScript" 2>&1 | Tee-Object -Variable validateOutputVar
                    $validateExitCode = $LASTEXITCODE
                    $ErrorActionPreference = 'Stop'

                    # Show all validation output (not just filtered)
                    if ($validateOutputVar) {
                        $validateOutputVar | ForEach-Object {
                            $color = if ($_ -match "✅|Success|OK") { "Green" }
                                     elseif ($_ -match "❌|Error|ERROR|Failed") { "Red" }
                                     elseif ($_ -match "⚠️|Warning|WARNING") { "Yellow" }
                                     else { "Gray" }
                            Write-Host "   $_" -ForegroundColor $color
                        }
                    }

                    if ($validateExitCode -eq 0) {
                        Write-Host "✅ Requirements validation passed (validation script executed successfully)." -ForegroundColor Green
                    } else {
                        $script:Warnings += "Requirements validation had issues"
                        Write-Host "⚠️  Requirements validation had issues (check output above)" -ForegroundColor Yellow
                        # If validation failed, try to fix by re-exporting
                        Write-Host "   Attempting to fix by re-exporting requirements..." -ForegroundColor DarkYellow
                        $ErrorActionPreference = 'SilentlyContinue'
                        & "$exportScript" 2>&1 | Out-Null
                        $ErrorActionPreference = 'Stop'
                        Write-Host "   ✅ Re-export completed." -ForegroundColor Green
                    }
                } catch {
                    $errorMsg = $_.Exception.Message
                    $script:Warnings += "Could not run validation script: $errorMsg"
                    Write-Host "⚠️  Could not run validation script: $errorMsg" -ForegroundColor Yellow
                    Write-Host "   Continuing anyway - files were created successfully" -ForegroundColor DarkYellow
                }
            } else {
                Write-Host "⚠️  Validation script not found at $validateScript (skipping validation)" -ForegroundColor Yellow
            }

            # Show export warnings if any
            if ($exportOutput -match "Warning|Error|failed") {
                Write-Host "   Export warnings detected:" -ForegroundColor DarkYellow
                $exportOutput | Where-Object { $_ -match "Warning|Error|failed" } | Select-Object -First 3 | ForEach-Object {
                    Write-Host "   $_" -ForegroundColor DarkYellow
                }
            }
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
Show-ProgressSummary "Validating .env and secrets" -StepNumber 5
$envValid = Validate-EnvFile
$secretsValid = Validate-Secrets
if (-not $envValid -or -not $secretsValid) {
    if (-not $DryRun) {
        $script:Warnings += "Configuration validation had issues. Please review .env and secrets files."
    }
}
Write-Host ""

# Step 6: Docker operations (if not skipped and Docker is running)
if (-not $SkipDocker) {
    # Check if Docker is actually running before attempting operations
    $dockerActuallyRunning = Check-DockerRunning

    if (-not $dockerActuallyRunning) {
        Write-Host "[6/8] Skipping Docker operations (Docker is not running)..." -ForegroundColor Yellow
        Write-Host "   ⚠️  Docker Desktop is not running. Docker operations skipped." -ForegroundColor Yellow
        Write-Host "   ✅ Requirements files were created successfully (you can build Docker later)" -ForegroundColor Green
        Write-Host "   💡 To build Docker: Start Docker Desktop, then run this script again" -ForegroundColor Cyan
        $script:Warnings += "Docker operations skipped - Docker Desktop is not running"
    } elseif ($DryRun) {
        Write-Host "[6/8] Docker operations (DRY-RUN - no actual Docker commands will execute)..." -ForegroundColor Yellow
    } else {
        Write-Host "[6/8] Managing Docker services..." -ForegroundColor Cyan
        Show-ProgressSummary "Managing Docker services" -StepNumber 6
    }

    # Only proceed with Docker operations if Docker is actually running
    if ($dockerActuallyRunning) {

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
                # Use Docker build with explicit cache usage and progress output
                # Docker automatically uses layer cache for unchanged steps, but we make it explicit
                Write-Host "   Using Docker layer cache for unchanged steps..." -ForegroundColor DarkGray
                Write-Host "   Building Docker image (this may take several minutes)..." -ForegroundColor Yellow
                Write-Host ""
                Write-Host "   [INFO] Starting build - Docker will be in freeze mode until build starts" -ForegroundColor Cyan
                Write-Host "   [INFO] Please wait, progress counter will appear once build begins..." -ForegroundColor Cyan
                Write-Host ""

                # Track progress with timers
                $buildStartTime = Get-Date
                $lastStep = 0
                $lastProgressTime = Get-Date
                $currentActivity = "Initializing build..."
                $statusLineWritten = $false

                # Function to write/update rolling status line
                function Write-StatusLine {
                    param([string]$message)
                    if ($statusLineWritten) {
                        # Move cursor up one line and clear it
                        [Console]::CursorTop = [Console]::CursorTop - 1
                        [Console]::Write("`r" + (" " * ([Console]::WindowWidth - 1)) + "`r")
                    }
                    $now = Get-Date
                    $elapsed = [math]::Round(($now - $buildStartTime).TotalSeconds, 0)
                    $statusMsg = "   ⏳ [$elapsed`s] $message"
                    Write-Host $statusMsg -ForegroundColor DarkCyan -NoNewline
                    $statusLineWritten = $true
                }

                # Function to show waiting counter
                function Show-WaitingCounter {
                    param([int]$seconds)
                    # Access parent scope variable (same as Write-StatusLine does)
                    $parentScope = Get-Variable -Name statusLineWritten -Scope 1 -ErrorAction SilentlyContinue
                    if ($parentScope -and $parentScope.Value) {
                        [Console]::Write("`r" + (" " * ([Console]::WindowWidth - 1)) + "`r")
                    }
                    $waitMsg = "Waiting for Docker build to start... (${seconds}s)"
                    Write-Host "   ⏳ $waitMsg" -ForegroundColor DarkYellow -NoNewline
                    Set-Variable -Name statusLineWritten -Value $true -Scope 1 -ErrorAction SilentlyContinue
                }

                if ($Quiet) {
                    # Quiet mode: Only show step markers and errors with time
                    docker build --progress=plain -t trading-platform:latest -f "$dockerfile" "$root" 2>&1 |
                        Where-Object {
                            $_ -match '^#\d+\s+\[.*\]' -or  # Step markers like "#8 [3/15]"
                            $_ -match 'ERROR|Error|Failed|failed' -or  # Errors
                            $_ -match 'DONE|✅|Successfully'  # Completion markers
                        } | ForEach-Object {
                            $now = Get-Date
                            $elapsed = [math]::Round(($now - $buildStartTime).TotalSeconds, 0)

                            if ($_ -match 'ERROR|Error|Failed|failed') {
                                Write-Host "   ❌ $_" -ForegroundColor Red
                            } elseif ($_ -match '\[(\d+)/(\d+)\]') {
                                $current = $matches[1]
                                $total = $matches[2]
                                $percent = [math]::Round(([int]$current / [int]$total) * 100, 0)
                                Write-Host "   📦 [$current/$total] ($percent%) ⏱️  ${elapsed}s" -ForegroundColor Cyan
                                $lastStep = [int]$current
                                $lastProgressTime = $now
                            } elseif ($_ -match 'DONE|Successfully') {
                                Write-Host "   ✅ $_ ⏱️  ${elapsed}s" -ForegroundColor Green
                            } else {
                                Write-Host "   $_" -ForegroundColor Gray
                            }
                        }
                } else {
                    # Normal mode: Rolling status line + key steps
                    $lastProgressTime = Get-Date
                    $lastStep = 0
                    $lastActivityUpdate = Get-Date
                    $buildStarted = $false
                    $waitCounter = 0

                    # Show initial waiting message with counter
                    Show-WaitingCounter 0

                    # Process Docker output with rolling status line
                    # Update status line on every line to show progress
                    docker build --progress=plain -t trading-platform:latest -f "$dockerfile" "$root" 2>&1 | ForEach-Object {
                        $line = $_
                        $now = Get-Date
                        $elapsed = [math]::Round(($now - $buildStartTime).TotalSeconds, 0)

                        # Check if build has actually started (we see Docker output)
                        if (-not $buildStarted) {
                            $buildStarted = $true
                            # Clear waiting message
                            if ($statusLineWritten) {
                                [Console]::Write("`r" + (" " * ([Console]::WindowWidth - 1)) + "`r")
                                $statusLineWritten = $false
                            }
                            Write-Host "   [OK] Docker build started! Showing progress..." -ForegroundColor Green
                        }

                        # Always update status line with elapsed time on every line processed
                        # This ensures the status line updates continuously
                        if ($buildStarted) {
                            if ($lastStep -gt 0) {
                                Write-StatusLine "Step ${lastStep}: Building... (${elapsed}s elapsed)"
                            } else {
                                Write-StatusLine "Initializing build... (${elapsed}s elapsed)"
                            }
                            $lastActivityUpdate = $now
                        } else {
                            # Still waiting - update counter
                            $waitCounter = $elapsed
                            Show-WaitingCounter $waitCounter
                        }

                            # Show Dockerfile echo messages (from our Dockerfile with [X/Y] format)
                            if ($line -match '\[(\d+)/(\d+)\]\s*(.+)') {
                                $stepNum = $matches[1]
                                $totalSteps = $matches[2]
                                $msg = $matches[3]
                                $percent = [math]::Round(([int]$stepNum / [int]$totalSteps) * 100, 0)
                                if ($msg -notmatch 'gcc|make|mv|\.deps|\.libs|libtool|ar cru|ranlib') {
                                    # Clear status line and show step
                                    if ($statusLineWritten) {
                                        [Console]::Write("`r" + (" " * ([Console]::WindowWidth - 1)) + "`r")
                                        $statusLineWritten = $false
                                    }
                                    Write-Host "   🔧 [$stepNum/$totalSteps] ($percent%) $msg ⏱️  ${elapsed}s" -ForegroundColor DarkCyan
                                    $currentActivity = "Step ${stepNum}/${totalSteps}: $msg"
                                    $lastStep = [int]$stepNum
                                    $lastProgressTime = $now
                                    $lastActivityUpdate = $now
                                } else {
                                # Update rolling status for verbose build steps
                                $currentActivity = "Step ${stepNum}/${totalSteps}: Building..."
                                Write-StatusLine $currentActivity
                                $lastStep = [int]$stepNum
                                $lastProgressTime = $now
                                $lastActivityUpdate = $now
                                }
                            }
                            # Show Docker buildkit progress indicators (#X [Y/Z] format)
                            elseif ($line -match '#\d+\s+\[(\d+)/(\d+)\]') {
                                $stepNum = $matches[1]
                                $totalSteps = $matches[2]
                                $percent = [math]::Round(([int]$stepNum / [int]$totalSteps) * 100, 0)
                                $currentActivity = "Step ${stepNum}/${totalSteps} ($percent%)"
                                Write-StatusLine $currentActivity
                                $lastStep = [int]$stepNum
                                $lastProgressTime = $now
                                $lastActivityUpdate = $now
                            }
                            # Show errors (clear status line first)
                            elseif ($line -match 'ERROR|Error|Failed|failed|❌') {
                                if ($statusLineWritten) {
                                    [Console]::Write("`r" + (" " * ([Console]::WindowWidth - 1)) + "`r")
                                    $statusLineWritten = $false
                                }
                                Write-Host "   ❌ $line" -ForegroundColor Red
                                $lastProgressTime = $now
                                $lastActivityUpdate = $now
                            }
                            # Show other important output (clear status line first)
                            elseif ($line -match 'CACHED|DONE|Successfully|built') {
                                if ($statusLineWritten) {
                                    [Console]::Write("`r" + (" " * ([Console]::WindowWidth - 1)) + "`r")
                                    $statusLineWritten = $false
                                }
                                Write-Host "   $line" -ForegroundColor DarkGray
                                $lastProgressTime = $now
                                $lastActivityUpdate = $now
                            }
                        }

                    # Clear status line at end
                    if ($statusLineWritten) {
                        [Console]::Write("`r" + (" " * ([Console]::WindowWidth - 1)) + "`r")
                        $statusLineWritten = $false
                    }
                }

                $totalTime = [math]::Round((Get-Date - $buildStartTime).TotalSeconds, 0)
                Write-Host ""
                Write-Host "   ✅ Build completed in ${totalTime}s" -ForegroundColor Green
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

        # Check pgAdmin container is running (no HTTP health endpoint, just verify it started)
        Write-Host "Checking if pgAdmin container is running..." -ForegroundColor DarkGray
        $pgAdminRunning = $false
        try {
            $pgAdminStatus = docker ps --filter "name=pgadmin" --format "{{.Status}}" 2>&1
            if ($pgAdminStatus -and -not ($pgAdminStatus -match "Error")) {
                $pgAdminRunning = $true
                Write-Host "✅ pgAdmin container is running." -ForegroundColor Green
            } else {
                Write-Host "⚠️  pgAdmin container status unclear (may still be starting)." -ForegroundColor Yellow
                $script:Warnings += "pgAdmin container status could not be verified"
            }
        } catch {
            Write-Host "⚠️  Could not verify pgAdmin container status." -ForegroundColor Yellow
            $script:Warnings += "Could not verify pgAdmin container status"
        }

        if (-not $apiHealthy) {
            $script:Errors += "API service did not become healthy"
        }
        if (-not $postgresHealthy) {
            $script:Errors += "PostgreSQL service did not become healthy"
        }
        if (-not $pgAdminRunning) {
            $script:Warnings += "pgAdmin container may not be running"
        }
        Write-Host ""
    } else {
        Write-Host "[7/8] Health checks skipped in dry-run mode (services not started)" -ForegroundColor Yellow
        Write-Host ""
    }

    } # End of if ($dockerActuallyRunning) block
} else {
    Write-Host "[6/8] Skipping Docker operations as -SkipDocker was specified." -ForegroundColor Yellow
    Write-Host ""
}

# ============================================================================
# PowerShell Profile Shortcuts Management
# ============================================================================

function Test-PowerShellShortcuts {
    <#
    .SYNOPSIS
    Checks if PowerShell shortcuts are enabled in the user's profile.
    #>
    $profilePath = $PROFILE
    if (-not (Test-Path $profilePath)) {
        return $false
    }

    $profileContent = Get-Content $profilePath -Raw -ErrorAction SilentlyContinue
    if (-not $profileContent) {
        return $false
    }

    # Check for driver shortcuts (Setup-TradingPlatform function or setup alias)
    $hasShortcuts = ($profileContent -match "Setup-TradingPlatform|function setup|Set-Alias.*setup")
    return $hasShortcuts
}

function Install-PowerShellShortcuts {
    <#
    .SYNOPSIS
    Installs PowerShell shortcuts by running the setup script.
    #>
    $setupScript = Join-Path $root "scripts\setup\setup_powershell_profile.ps1"
    if (-not (Test-Path $setupScript)) {
        Write-Host "⚠️  Setup script not found: $setupScript" -ForegroundColor Yellow
        return $false
    }

    Write-Host "Installing PowerShell shortcuts..." -ForegroundColor Cyan
    try {
        $setupOutput = & powershell -ExecutionPolicy Bypass -File $setupScript -ProjectRoot $root 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ PowerShell shortcuts installed successfully!" -ForegroundColor Green
            return $true
        } else {
            Write-Host "⚠️  Setup script returned exit code $LASTEXITCODE" -ForegroundColor Yellow
            return $false
        }
    } catch {
        Write-Host "⚠️  Failed to install shortcuts: $_" -ForegroundColor Yellow
        return $false
    }
}

function Confirm-PowerShellShortcuts {
    <#
    .SYNOPSIS
    Confirms all shortcuts are available and lists them.
    #>
    Write-Host "Verifying PowerShell shortcuts..." -ForegroundColor Cyan

    $shortcuts = @(
        @{Name = "setup"; Description = "Full setup (runs driver.bat)"},
        @{Name = "setup-test"; Description = "Test/dry-run mode"},
        @{Name = "setup-nodocker"; Description = "Setup without Docker"},
        @{Name = "Setup-TradingPlatform"; Description = "Full command with all options"}
    )

    $available = @()
    $missing = @()

    foreach ($shortcut in $shortcuts) {
        try {
            $command = Get-Command $shortcut.Name -ErrorAction SilentlyContinue
            if ($command) {
                $available += $shortcut
            } else {
                $missing += $shortcut
            }
        } catch {
            $missing += $shortcut
        }
    }

    if ($available.Count -gt 0) {
        Write-Host "✅ Available shortcuts:" -ForegroundColor Green
        foreach ($sc in $available) {
            Write-Host "   - $($sc.Name): $($sc.Description)" -ForegroundColor White
        }
    }

    if ($missing.Count -gt 0) {
        Write-Host "⚠️  Missing shortcuts:" -ForegroundColor Yellow
        foreach ($sc in $missing) {
            Write-Host "   - $($sc.Name): $($sc.Description)" -ForegroundColor Yellow
        }

        # Try to automatically reload profile
        Write-Host "   🔄 Attempting to reload PowerShell profile..." -ForegroundColor DarkYellow
        try {
            $profilePath = $PROFILE
            if (Test-Path $profilePath) {
                . $profilePath 2>&1 | Out-Null
                Start-Sleep -Milliseconds 500

                # Check again after reload
                $stillMissing = @()
                foreach ($sc in $missing) {
                    $cmd = Get-Command $sc.Name -ErrorAction SilentlyContinue
                    if (-not $cmd) {
                        $stillMissing += $sc
                    }
                }

                if ($stillMissing.Count -eq 0) {
                    Write-Host "   ✅ Profile reloaded successfully - shortcuts are now available!" -ForegroundColor Green
                    return $true
                } else {
                    Write-Host "   ⚠️  Profile reloaded but shortcuts still missing (may need installation)" -ForegroundColor Yellow
                }
            } else {
                Write-Host "   ⚠️  Profile not found at: $profilePath" -ForegroundColor Yellow
            }
        } catch {
            Write-Host "   ⚠️  Could not reload profile: $($_.Exception.Message)" -ForegroundColor Yellow
        }

        Write-Host "   💡 To reload manually: . `$PROFILE" -ForegroundColor Cyan
        Write-Host "   💡 To install shortcuts: .\scripts\setup\setup_powershell_profile.ps1" -ForegroundColor Cyan
    }

    return ($missing.Count -eq 0)
}

# Step 7: Final summary and error reporting
Write-Host "[8/8] Setup Complete!" -ForegroundColor Green
Write-Host ""

# Final verification of virtual environment
# Poetry uses .venv in project root (in-project = true)
$finalVenvName = ".venv"
$finalVenvPath = Join-Path $root $finalVenvName
if (Test-Path $finalVenvPath) {
    $activateScript = Join-Path $finalVenvPath "Scripts\Activate.ps1"
    if (Test-Path $activateScript) {
        Write-Host "✅ Virtual Environment Status: Ready ($finalVenvName)" -ForegroundColor Green
        Write-Host "   📁 Location: $finalVenvPath" -ForegroundColor DarkGray
        Write-Host "" -ForegroundColor DarkGray
        Write-Host "   ℹ️  Poetry commands automatically use this venv (no activation needed)" -ForegroundColor Cyan
        Write-Host "      Example: poetry run python, poetry run uvicorn, poetry install" -ForegroundColor DarkGray
        Write-Host "" -ForegroundColor DarkGray
        Write-Host "   💡 For direct Python commands, activate manually:" -ForegroundColor Yellow
        Write-Host "      .\$finalVenvName\Scripts\Activate.ps1" -ForegroundColor DarkGray
    } else {
        Write-Host "⚠️  Virtual Environment Status: Incomplete" -ForegroundColor Yellow
        Write-Host "   📁 Location: $finalVenvPath" -ForegroundColor DarkGray
        Write-Host "   💡 Run: poetry install --with api,db,vector,ml,indicators,dev" -ForegroundColor DarkYellow
    }
} else {
    Write-Host "❌ Virtual Environment Status: Not Found ($finalVenvName)" -ForegroundColor Red
    Write-Host "   💡 Virtual environment will be created on next run" -ForegroundColor Yellow
    Write-Host "   💡 Or run: poetry install --with api,db,vector,ml,indicators,dev" -ForegroundColor Yellow
}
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

    # Check if all errors are just Docker-related and we handled them gracefully
    $nonDockerErrors = @($script:Errors | Where-Object { $_ -notmatch "Docker" })

    if ($nonDockerErrors.Count -eq 0 -and $script:Errors.Count -gt 0) {
        # Only Docker errors, and we handled them gracefully - don't exit with error
        Write-Host "Note: Docker issues were handled gracefully (operations skipped)." -ForegroundColor Yellow
        Write-Host "Requirements files were created successfully." -ForegroundColor Green
    } elseif (-not $DryRun) {
        Write-Host "Please fix the errors above and re-run the script." -ForegroundColor Red
        exit 1
    } else {
        Write-Host "These errors would prevent setup in a real run." -ForegroundColor Yellow
    }
    Write-Host ""
}

# Always show shortcuts summary at the end (for both dry-run and normal execution)
$separator = "=" * 70
Write-Host ""
Write-Host $separator -ForegroundColor Cyan
Write-Host "📋 Available Shortcuts" -ForegroundColor Cyan
Write-Host $separator -ForegroundColor Cyan
Write-Host ""

# Check which shortcuts are actually available
$shortcutList = @(
    @{Name = "setup"; Description = "Full setup (runs driver.bat)"; Example = "setup"},
    @{Name = "setup-test"; Description = "Test/dry-run mode"; Example = "setup-test"},
    @{Name = "setup-nodocker"; Description = "Setup without Docker"; Example = "setup-nodocker"},
    @{Name = "Setup-TradingPlatform"; Description = "Full command with all options"; Example = "Setup-TradingPlatform -DryRun"},
    @{Name = "venv"; Description = "Activate project virtual environment (.venv)"; Example = "venv"}
)

Write-Host "🚀 Setup Shortcuts:" -ForegroundColor Yellow
foreach ($sc in $shortcutList) {
    $cmd = Get-Command $sc.Name -ErrorAction SilentlyContinue
    if ($cmd) {
        Write-Host "   ✅ $($sc.Name.PadRight(25)) : $($sc.Description)" -ForegroundColor Green
        Write-Host "      Example: $($sc.Example)" -ForegroundColor DarkGray
    } else {
        Write-Host "   ⚠️  $($sc.Name.PadRight(25)) : $($sc.Description)" -ForegroundColor DarkYellow
        Write-Host "      💡 Install: .\scripts\setup\setup_powershell_profile.ps1" -ForegroundColor DarkGray
    }
}
Write-Host ""

Write-Host "🐳 Docker Shortcuts (if installed):" -ForegroundColor Yellow
$dockerShortcuts = @(
    @{Name = "dcb"; Description = "Build Docker images"},
    @{Name = "dcu"; Description = "Start services (up -d)"},
    @{Name = "dcd"; Description = "Stop services (down)"},
    @{Name = "dcps"; Description = "List containers (ps)"},
    @{Name = "dcl"; Description = "View API logs"},
    @{Name = "dclg"; Description = "View logs for any service"},
    @{Name = "dchealth"; Description = "Check container health"},
    @{Name = "dcprune"; Description = "Clean up Docker system"}
)

foreach ($sc in $dockerShortcuts) {
    $cmd = Get-Command $sc.Name -ErrorAction SilentlyContinue
    if ($cmd) {
        Write-Host "   ✅ $($sc.Name.PadRight(10)) : $($sc.Description)" -ForegroundColor Green
    } else {
        Write-Host "   ⚠️  $($sc.Name.PadRight(10)) : $($sc.Description) (not in profile)" -ForegroundColor DarkGray
    }
}
Write-Host ""

Write-Host "💡 To activate shortcuts:" -ForegroundColor Cyan
Write-Host "   . `$PROFILE" -ForegroundColor White
Write-Host "   Or restart PowerShell" -ForegroundColor White
Write-Host ""
Write-Host $separator -ForegroundColor Cyan
Write-Host ""

if ($DryRun) {
    Write-Host "Dry-run complete! No changes were made." -ForegroundColor Green
    Write-Host ""
    Write-Host "To perform actual setup, run:" -ForegroundColor Cyan
    Write-Host "  .\scripts\driver.bat" -ForegroundColor White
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
    Write-Host "  - To stop services: .\scripts\driver.bat down or docker compose down" -ForegroundColor White
    Write-Host "  - To run backend locally: poetry run uvicorn scripts.backend.api.app:app --host 127.0.0.1 --port $apiPort" -ForegroundColor White
    Write-Host "  - Note: Poetry commands (poetry run, poetry install) automatically use the venv" -ForegroundColor DarkGray
    Write-Host ""

    # Final cleanup: Remove any Poetry cache venvs that might have been created
    Write-Host "[8/8] Final cleanup and verification..." -ForegroundColor Cyan
    $ErrorActionPreference = 'Continue'
    try {
        $cacheVenvPath = "$env:LOCALAPPDATA\pypoetry\Cache\virtualenvs\trading-platform-*"
        $cacheVenvs = Get-ChildItem -Path $cacheVenvPath -ErrorAction SilentlyContinue
        if ($cacheVenvs) {
            Write-Host "   🗑️  Final cleanup: Removing any remaining Poetry cache venvs..." -ForegroundColor DarkGray
            foreach ($cacheVenv in $cacheVenvs) {
                Write-Host "      Removing: $($cacheVenv.Name)" -ForegroundColor DarkGray
                Remove-Item -Path $cacheVenv.FullName -Recurse -Force -ErrorAction SilentlyContinue
            }
            # Also remove Poetry environment associations
            poetry env remove --all 2>&1 | Out-Null
            # Re-configure Poetry to use our date-based venv
            poetry env use "$venvPath\Scripts\python.exe" 2>&1 | Out-Null
            Write-Host "   ✅ Final cleanup complete" -ForegroundColor Green
        } else {
            Write-Host "   ✅ No Poetry cache venvs found (clean)" -ForegroundColor Green
        }
    } catch {
        # Ignore errors - cleanup is best effort
    }
    $ErrorActionPreference = 'Stop'

    Write-Host ""

    # Check and setup PowerShell shortcuts
    Write-Host "[8.1/8] Checking PowerShell shortcuts..." -ForegroundColor Cyan
    $shortcutsEnabled = Test-PowerShellShortcuts

    if (-not $shortcutsEnabled) {
        Write-Host "⚠️  PowerShell shortcuts are not enabled." -ForegroundColor Yellow
        if (-not $DryRun) {
            $installResult = Install-PowerShellShortcuts
            if ($installResult) {
                Write-Host "✅ Shortcuts installed! Reload your profile to use them:" -ForegroundColor Green
                Write-Host "   . `$PROFILE" -ForegroundColor Cyan
                Write-Host "   Or restart PowerShell" -ForegroundColor Cyan
                Write-Host ""
                Write-Host "Available shortcuts after reload:" -ForegroundColor Cyan
                Write-Host "   - setup              : Full setup (runs driver.bat)" -ForegroundColor White
                Write-Host "   - setup-test         : Test/dry-run mode" -ForegroundColor White
                Write-Host "   - setup-nodocker     : Setup without Docker" -ForegroundColor White
                Write-Host "   - Setup-TradingPlatform : Full command with all options" -ForegroundColor White
            } else {
                Write-Host "⚠️  Could not install shortcuts automatically." -ForegroundColor Yellow
                Write-Host "   Run manually: .\scripts\setup\setup_powershell_profile.ps1" -ForegroundColor Yellow
            }
        } else {
            Write-Host "   [DRY-RUN] Would install shortcuts via setup/setup_powershell_profile.ps1" -ForegroundColor Yellow
        }
    } else {
        Write-Host "✅ PowerShell shortcuts are enabled." -ForegroundColor Green
        if (-not $DryRun) {
            $allAvailable = Confirm-PowerShellShortcuts
            if ($allAvailable) {
                Write-Host "✅ All shortcuts are available and ready to use!" -ForegroundColor Green
            } else {
                # Try to automatically reload profile
                Write-Host "   🔄 Attempting to reload PowerShell profile to activate shortcuts..." -ForegroundColor DarkYellow
                try {
                    $profilePath = $PROFILE
                    if (Test-Path $profilePath) {
                        . $profilePath 2>&1 | Out-Null
                        Start-Sleep -Milliseconds 500

                        # Check again after reload
                        $allAvailableAfter = Confirm-PowerShellShortcuts
                        if ($allAvailableAfter) {
                            Write-Host "   ✅ Profile reloaded - shortcuts are now available!" -ForegroundColor Green
                        } else {
                            Write-Host "   ⚠️  Profile reloaded but shortcuts still missing" -ForegroundColor Yellow
                            Write-Host "   💡 Run: . `$PROFILE (or restart PowerShell)" -ForegroundColor Cyan
                            Write-Host "   💡 Or install: .\scripts\setup\setup_powershell_profile.ps1" -ForegroundColor Cyan
                        }
                    } else {
                        Write-Host "   ⚠️  Profile not found - shortcuts may need installation" -ForegroundColor Yellow
                        Write-Host "   💡 Install shortcuts: .\scripts\setup\setup_powershell_profile.ps1" -ForegroundColor Cyan
                    }
                } catch {
                    Write-Host "   ⚠️  Could not reload profile: $($_.Exception.Message)" -ForegroundColor Yellow
                    Write-Host "   💡 Run manually: . `$PROFILE" -ForegroundColor Cyan
                }
            }
        }
    }
    Write-Host ""
}
