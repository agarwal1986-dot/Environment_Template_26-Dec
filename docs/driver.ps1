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
    try {
        docker info --format '{{json .}}' | Out-Null 2>&1
        Write-Host "✅ Docker is running" -ForegroundColor Green
        return $true
    } catch {
        if ($DryRun) {
            Write-Host "⚠️  [DRY-RUN] Docker is not running (would fail in real run)" -ForegroundColor Yellow
            return $false
        } else {
            Write-Host "❌ Docker is not running. Please start Docker Desktop." -ForegroundColor Red
            return $false
        }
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
        $envContent = Get-Content $envFile -Raw
        $missingVars = @()
        $requiredVars = @("API_PORT", "POSTGRES_DB", "POSTGRES_USER", "POSTGRES_PORT", "PGADMIN_PORT", "PGADMIN_EMAIL", "PGADMIN_PASSWORD")

        foreach ($var in $requiredVars) {
            if (-not ($envContent -match "^$var=")) {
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
                Write-Host "   [DRY-RUN] Would run: $command up -d" -ForegroundColor Yellow
                return $true
            } else {
                try {
                    Invoke-Expression "$command up -d" 2>&1 | Out-Null
                    Write-Host "✅ Docker services started in detached mode." -ForegroundColor Green
                    return $true
                } catch {
                    $errorMsg = "Failed to start Docker services: $_"
                    $script:Errors += $errorMsg
                    Write-Host "❌ $errorMsg" -ForegroundColor Red
                    return $false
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
                Write-Host "   [DRY-RUN] Would run: $command down -v" -ForegroundColor Yellow
            } else {
                Invoke-Expression "$command down -v"
                Write-Host "✅ Docker services stopped and removed." -ForegroundColor Green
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

# ============================================================================
# Main Script Logic
# ============================================================================

# Step 1: Check required tools
Write-Host "[1/7] Checking required tools..." -ForegroundColor Cyan
$allToolsPresent = $true
$allToolsPresent = (Check-Command git "Install Git from https://git-scm.com/") -and $allToolsPresent
$allToolsPresent = (Check-Command python "Install Python 3.11+ from https://www.python.org/downloads/") -and $allToolsPresent
$allToolsPresent = (Check-Command pip "Python usually installs pip. Ensure Python is in PATH.") -and $allToolsPresent
$allToolsPresent = (Check-Command docker "Install Docker Desktop from https://www.docker.com/products/docker-desktop/") -and $allToolsPresent

# Check for docker-compose (handles both 'docker-compose' and 'docker compose')
$dockerComposeFound = $false
if (Get-Command docker-compose -ErrorAction SilentlyContinue) {
    Write-Host "✅ docker-compose found: $(docker-compose --version 2>&1 | Select-Object -First 1)" -ForegroundColor Green
    $dockerComposeFound = $true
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

# Step 2: Install Poetry groups
Write-Host "[2/7] Installing Poetry dependency groups (api, db, vector, ml, dev)..." -ForegroundColor Cyan
if ($DryRun) {
    Write-Host "   [DRY-RUN] Would run: poetry install --with api,db,vector,ml,dev" -ForegroundColor Yellow
} else {
    poetry install --with api,db,vector,ml,dev
    Write-Host "✅ Poetry dependencies installed." -ForegroundColor Green
}
Write-Host ""

# Step 3: Export pip requirement files
Write-Host "[3/7] Exporting pip requirement files from Poetry for Docker builds..." -ForegroundColor Cyan
$exportScript = Join-Path $root "scripts\export_requirements_for_docker.ps1"
if (-not (Test-Path $exportScript)) {
    $errorMsg = "Export script not found at $exportScript"
    $script:Errors += $errorMsg
    Write-Host "❌ $errorMsg" -ForegroundColor Red
} else {
    if ($DryRun) {
        Write-Host "   [DRY-RUN] Would run: & `"$exportScript`"" -ForegroundColor Yellow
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

# Step 4: Validate .env and secrets
Write-Host "[4/7] Validating .env and secrets configuration..." -ForegroundColor Cyan
$envValid = Validate-EnvFile
$secretsValid = Validate-Secrets
if (-not $envValid -or -not $secretsValid) {
    if (-not $DryRun) {
        $script:Warnings += "Configuration validation had issues. Please review .env and secrets files."
    }
}
Write-Host ""

# Step 5: Docker operations (if not skipped)
if (-not $SkipDocker) {
    Write-Host "[5/7] Managing Docker services..." -ForegroundColor Cyan

    # Build Docker image
    Write-Host "Building Docker image 'trading-platform:latest'..." -ForegroundColor DarkGray
    $dockerfile = Join-Path $root "docker\Dockerfile"
    if (-not (Test-Path $dockerfile)) {
        $errorMsg = "Dockerfile not found at $dockerfile"
        $script:Errors += $errorMsg
        Write-Host "❌ $errorMsg" -ForegroundColor Red
    } else {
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
    }

    # Start Docker Compose services
    $dockerUpResult = Run-DockerCompose "up"
    if (-not $dockerUpResult) {
        $script:Warnings += "Docker services may not have started correctly"
    }

    # Health checks (skip in dry-run mode since services aren't actually started)
    if (-not $DryRun) {
        Write-Host "[6/7] Performing health checks on Docker services..." -ForegroundColor Cyan
        $apiPort = (Get-Content (Join-Path $root ".env") | Select-String "^API_PORT=").Line.Split('=')[1].Trim()
        $postgresUser = (Get-Content (Join-Path $root ".env") | Select-String "^POSTGRES_USER=").Line.Split('=')[1].Trim()
        $postgresDb = (Get-Content (Join-Path $root ".env") | Select-String "^POSTGRES_DB=").Line.Split('=')[1].Trim()

        $apiHealthy = Check-ServiceHealth "API" "http://localhost:$apiPort/health"
        $postgresHealthy = Check-PostgresReady $postgresUser $postgresDb
        $qdrantHealthy = Check-ServiceHealth "Qdrant" "http://localhost:6333/health" "green" # Qdrant returns "status": "green"

        if (-not $apiHealthy) {
            $script:Errors += "API service did not become healthy"
        }
        if (-not $postgresHealthy) {
            $script:Errors += "PostgreSQL service did not become healthy"
        }
        if (-not $qdrantHealthy) {
            $script:Errors += "Qdrant service did not become healthy"
        }
        Write-Host ""
    } else {
        Write-Host "[6/7] Health checks skipped in dry-run mode (services not started)" -ForegroundColor Yellow
        Write-Host ""
    }
} else {
    Write-Host "[5/7] Skipping Docker operations as -SkipDocker was specified." -ForegroundColor Yellow
    Write-Host ""
}

# Step 7: Final summary and error reporting
Write-Host "[7/7] Setup Complete!" -ForegroundColor Green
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
    foreach ($error in $script:Errors) {
        Write-Host "  ❌ $error" -ForegroundColor Red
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
