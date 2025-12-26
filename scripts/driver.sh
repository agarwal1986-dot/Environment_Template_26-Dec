#!/usr/bin/env bash
# ============================================================================
# Driver Script: One-Click Setup for Agentic mStock Trading Platform
# Linux/macOS Bash - Automated Setup Script
# ============================================================================
# This script performs end-to-end setup:
# 1. Checks required tools (Git, Python 3.12+, Docker, Poetry)
# 1.5. Validates Python 3.12 compatibility of all dependencies
# 2. Pre-configures Poetry and checks/creates date-based venv
# 2.1. Updates Poetry lock file
# 2.5. Creates/Configures virtual environment
# 3. Installs Poetry dependency groups (api, db, vector, ml, indicators, dev)
# 4. Exports pip requirements for Docker
# 4.5. Validates requirements synchronization
# 5. Validates .env and secrets
# 6. Starts Docker services (Postgres, Qdrant, pgAdmin, API)
# 7. Verifies containers are healthy
# ============================================================================

set -uo pipefail  # Remove -e so script continues on errors

# ============================================================================
# Command Line Arguments
# ============================================================================
DRY_RUN=false
SKIP_DOCKER=false
HELP=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -DryRun|--dry-run|-Test|--test)
            DRY_RUN=true
            shift
            ;;
        -SkipDocker|--skip-docker)
            SKIP_DOCKER=true
            shift
            ;;
        -Help|--help|-h)
            HELP=true
            shift
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use -Help for usage information"
            exit 1
            ;;
    esac
done

# Show help if requested
if [ "$HELP" = true ]; then
    echo "Usage: ./driver.sh [options]"
    echo ""
    echo "Options:"
    echo "  -DryRun, -Test, --dry-run, --test    Test mode - validate everything but don't make changes"
    echo "  -SkipDocker, --skip-docker            Skip Docker operations (useful for testing)"
    echo "  -Help, --help, -h                     Show this help message"
    echo ""
    echo "Examples:"
    echo "  ./scripts/driver.sh              # Normal setup"
    echo "  ./scripts/driver.sh -DryRun      # Test mode (no changes)"
    echo "  ./scripts/driver.sh -Test        # Same as -DryRun"
    echo "  ./scripts/driver.sh -SkipDocker  # Setup without Docker"
    exit 0
fi

# Resolve project root (script is in scripts/, project root is parent)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT"

# Track errors and warnings but continue execution
ERRORS=()
WARNINGS=()

# Display mode
if [ "$DRY_RUN" = true ]; then
    echo "==================================================================="
    echo "  🧪 TEST/DRY-RUN MODE - No changes will be made"
    echo "==================================================================="
    echo ""
fi

echo "==================================================================="
echo "  Agentic mStock Trading Platform - One-Click Setup"
echo "==================================================================="
echo ""

# ============================================================================
# Helper Functions
# ============================================================================

# Get Python version string (e.g., py312)
get_python_version_string() {
    local python_version
    python_version=$(python --version 2>&1 | head -n 1)
    if [[ $python_version =~ Python[[:space:]]+([0-9]+)\.([0-9]+) ]]; then
        local major="${BASH_REMATCH[1]}"
        local minor="${BASH_REMATCH[2]}"
        echo "py${major}${minor}"  # No dot between major and minor (e.g., py312)
    else
        echo "py312"  # Fallback
    fi
}

# Find existing venv with new format (ignores date, just checks for .venv-py312-* pattern)
find_existing_venv() {
    local project_root=$1
    local py_version
    py_version=$(get_python_version_string)
    local pattern=".venv-${py_version}-*"

    # Find all matching venvs and get the most recent one
    local latest_venv
    latest_venv=$(find "$project_root" -maxdepth 1 -type d -name "$pattern" -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -n 1 | cut -d' ' -f2-)

    if [ -n "$latest_venv" ]; then
        basename "$latest_venv"
    else
        # Fallback for macOS (BSD find doesn't support -printf)
        latest_venv=$(find "$project_root" -maxdepth 1 -type d -name "$pattern" 2>/dev/null | while read -r venv; do
            echo "$(stat -f "%m %N" "$venv" 2>/dev/null || stat -c "%Y %n" "$venv" 2>/dev/null)"
        done | sort -rn | head -n 1 | cut -d' ' -f2-)

        if [ -n "$latest_venv" ]; then
            basename "$latest_venv"
        fi
    fi
}

# Generate virtual environment name with date
# Format: .venv-py312-24-Dec-26 (no dots in Python version, dashes in date)
get_venv_name() {
    local py_version
    py_version=$(get_python_version_string)

    # Get today's date in format: DD-MON-YY (e.g., 24-Dec-26)
    local day month year date_str
    day=$(date +%d)
    month=$(date +%b)
    year=$(date +%y)
    date_str="${day}-${month}-${year}"

    # Start with dot to keep it hidden (Unix convention)
    echo ".venv-${py_version}-${date_str}"
}

check_command() {
    local name=$1
    local install_hint=${2:-""}
    echo "Checking for '$name'..." >&2

    if ! command -v "$name" >/dev/null 2>&1; then
        echo "❌ Required command '$name' not found." >&2
        if [ -n "$install_hint" ]; then
            echo "   $install_hint" >&2
        fi
        local error_msg="Required command '$name' not found. $install_hint"
        ERRORS+=("$error_msg")
        if [ "$DRY_RUN" = true ]; then
            echo "   [DRY-RUN] Would fail here - install required" >&2
        fi
        return 1
    else
        local version
        version=$($name --version 2>&1 | head -n 1)
        echo "✅ $name found: $version" >&2
        return 0
    fi
}

check_docker_running() {
    echo "Checking if Docker is running..." >&2
    if docker info >/dev/null 2>&1; then
        echo "✅ Docker is running" >&2
        return 0
    else
        if [ "$DRY_RUN" = true ]; then
            echo "⚠️  [DRY-RUN] Docker is not running (would fail in real run)" >&2
            return 1
        else
            echo "❌ Docker is not running. Please start Docker." >&2
            return 1
        fi
    fi
}

validate_env_file() {
    echo "Validating .env file..." >&2
    local env_file="$ROOT/.env"
    local env_example="$ROOT/docs/Examples/.env.example"

    if [ ! -f "$env_file" ]; then
        echo "⚠️  .env file not found. Creating from .envexample..." >&2
        WARNINGS+=(".env file not found - will be created from .envexample")
        if [ "$DRY_RUN" = true ]; then
            echo "   [DRY-RUN] Would create .env from .envexample" >&2
            return 1
        else
            if cp "$env_example" "$env_file" 2>/dev/null; then
                echo "✅ .env created." >&2
            else
                local error_msg="Failed to create .env file from .envexample"
                ERRORS+=("$error_msg")
                echo "❌ $error_msg" >&2
                return 1
            fi
        fi
    fi

    # Check for required variables
    local missing_vars=()
    local required_vars=("API_PORT" "POSTGRES_DB" "POSTGRES_USER" "POSTGRES_PORT" "PGADMIN_PORT" "PGADMIN_EMAIL" "PGADMIN_PASSWORD")

    for var in "${required_vars[@]}"; do
        if ! grep -q "^${var}=" "$env_file" 2>/dev/null; then
            missing_vars+=("$var")
        fi
    done

    if [ ${#missing_vars[@]} -gt 0 ]; then
        echo "❌ Missing or commented out variables in .env: ${missing_vars[*]}" >&2
        echo "   Please ensure these are set. Using defaults for dry-run." >&2
        local warning_msg="Missing variables in .env: ${missing_vars[*]}"
        WARNINGS+=("$warning_msg")
        return 1
    fi

    echo "✅ .env file validated." >&2
    return 0
}

validate_secrets() {
    echo "Validating secrets directory..." >&2
    local secrets_dir="$ROOT/secrets"
    local postgres_secret="$secrets_dir/postgres_password.txt"
    local api_db_secret="$secrets_dir/api_db_password.txt"

    if [ ! -d "$secrets_dir" ]; then
        echo "⚠️  Secrets directory not found. Creating..." >&2
        if [ "$DRY_RUN" = true ]; then
            echo "   [DRY-RUN] Would create secrets directory" >&2
        else
            mkdir -p "$secrets_dir"
            echo "✅ Secrets directory created." >&2
        fi
    fi

    if [ ! -f "$postgres_secret" ]; then
        echo "⚠️  postgres_password.txt not found. Creating with default password..." >&2
        if [ "$DRY_RUN" = true ]; then
            echo "   [DRY-RUN] Would create postgres_password.txt" >&2
        else
            echo -n "trade_password" > "$postgres_secret"
            echo "✅ postgres_password.txt created." >&2
        fi
    fi

    if [ ! -f "$api_db_secret" ]; then
        echo "⚠️  api_db_password.txt not found. Creating with default password..." >&2
        if [ "$DRY_RUN" = true ]; then
            echo "   [DRY-RUN] Would create api_db_password.txt" >&2
        else
            echo -n "api_db_password" > "$api_db_secret"
            echo "✅ api_db_password.txt created." >&2
        fi
    fi

    echo "✅ Secrets directory and files validated." >&2
    return 0
}

run_docker_compose() {
    local action=$1
    local compose_file="$ROOT/docker/docker-compose.yml"
    local env_file="$ROOT/.env"

    if [ ! -f "$compose_file" ]; then
        local error_msg="Docker compose file not found at $compose_file"
        ERRORS+=("$error_msg")
        echo "❌ $error_msg" >&2
        return 1
    fi
    if [ ! -f "$env_file" ]; then
        local warning_msg=".env file not found at $env_file"
        WARNINGS+=("$warning_msg")
        echo "⚠️  $warning_msg" >&2
        # Continue anyway - might be created during validation
    fi

    case $action in
        up)
            echo "Starting Docker services..." >&2
            if [ "$DRY_RUN" = true ]; then
                echo "   [DRY-RUN] Would run: docker compose -f \"$compose_file\" --env-file \"$env_file\" up -d" >&2
                return 0
            else
                if docker compose -f "$compose_file" --env-file "$env_file" up -d >/dev/null 2>&1; then
                    echo "✅ Docker services started in detached mode." >&2
                    return 0
                else
                    local error_msg="Failed to start Docker services"
                    ERRORS+=("$error_msg")
                    echo "❌ $error_msg" >&2
                    return 1
                fi
            fi
            ;;
        build)
            echo "Building Docker images..." >&2
            if [ "$DRY_RUN" = true ]; then
                echo "   [DRY-RUN] Would run: docker compose -f \"$compose_file\" --env-file \"$env_file\" build --no-cache" >&2
                return 0
            else
                if docker compose -f "$compose_file" --env-file "$env_file" build --no-cache >/dev/null 2>&1; then
                    echo "✅ Docker images built." >&2
                    return 0
                else
                    local error_msg="Failed to build Docker images"
                    ERRORS+=("$error_msg")
                    echo "❌ $error_msg" >&2
                    return 1
                fi
            fi
            ;;
        *)
            local error_msg="Unknown Docker Compose action: $action"
            ERRORS+=("$error_msg")
            echo "❌ $error_msg" >&2
            return 1
            ;;
    esac
}

check_service_health() {
    local service_name=$1
    local health_url=$2
    local expected_status=${3:-"ok"}
    local max_retries=10
    local retry_interval=5

    echo "Checking health for $service_name at $health_url..." >&2
    for ((i=0; i<max_retries; i++)); do
        if response=$(curl -s "$health_url" 2>/dev/null); then
            if echo "$response" | grep -q "\"status\":\"$expected_status\"" || echo "$response" | grep -q "\"status\":\"ok\""; then
                echo "✅ $service_name is healthy." >&2
                return 0
            fi
        fi
        echo "⏳ Waiting for $service_name to be healthy... (Attempt $((i+1))/$max_retries)" >&2
        sleep $retry_interval
    done
    local error_msg="$service_name did not become healthy after $max_retries attempts"
    ERRORS+=("$error_msg")
    echo "❌ $error_msg" >&2
    return 1
}

check_postgres_ready() {
    local user=$1
    local db=$2
    local max_retries=10
    local retry_interval=5

    echo "Checking PostgreSQL readiness..." >&2
    for ((i=0; i<max_retries; i++)); do
        if docker compose -f "$ROOT/docker/docker-compose.yml" --env-file "$ROOT/.env" exec -T postgres pg_isready -U "$user" -d "$db" >/dev/null 2>&1; then
            echo "✅ PostgreSQL is ready and accepting connections." >&2
            return 0
        fi
        echo "⏳ Waiting for PostgreSQL to be ready... (Attempt $((i+1))/$max_retries)" >&2
        sleep $retry_interval
    done
    local error_msg="PostgreSQL did not become ready after $max_retries attempts"
    ERRORS+=("$error_msg")
    echo "❌ $error_msg" >&2
    return 1
}

# ============================================================================
# Main Script Logic
# ============================================================================

# Step 1: Check required tools
echo "⚙️ [1/8] Checking required tools..." >&2
check_command git "Install Git from https://git-scm.com/"
check_command python "Install Python 3.12+ from https://www.python.org/downloads/"
check_command pip "Python usually installs pip. Ensure Python is in PATH."
check_command docker "Install Docker from https://www.docker.com/"

# Check for docker-compose (handles both 'docker-compose' and 'docker compose')
if command -v docker-compose >/dev/null 2>&1; then
    echo "✅ docker-compose found: $(docker-compose --version 2>&1 | head -n 1)" >&2
elif docker compose version >/dev/null 2>&1; then
    echo "✅ docker compose (plugin) found: $(docker compose version 2>&1 | head -n 1)" >&2
else
    echo "❌ docker-compose or docker compose plugin not found." >&2
    echo "   Install Docker or the Docker Compose plugin." >&2
    ERRORS+=("docker-compose or docker compose plugin not found")
fi

# Check Docker daemon status
if ! check_docker_running; then
    if [ "$DRY_RUN" != true ]; then
        ERRORS+=("Docker daemon is not running. Please start Docker.")
    fi
fi

# Install pipx and Poetry if not found
if ! command -v pipx >/dev/null 2>&1; then
    echo "⚠️  pipx not found — installing via pip..." >&2
    if [ "$DRY_RUN" != true ]; then
        python -m pip install --user pipx
        python -m pipx ensurepath
        echo "✅ pipx installed." >&2
    else
        echo "   [DRY-RUN] Would install pipx." >&2
    fi
else
    echo "✅ pipx found." >&2
fi

if ! command -v poetry >/dev/null 2>&1; then
    echo "⚠️  Poetry not found — installing via pipx..." >&2
    if [ "$DRY_RUN" != true ]; then
        pipx install poetry
        echo "✅ Poetry installed." >&2
    else
        echo "   [DRY-RUN] Would install Poetry." >&2
    fi
else
    echo "✅ Poetry found." >&2
fi

echo ""

# Step 1.5: Validate Python 3.12 compatibility (optional, skip if script not found)
echo "🔍 [1.5/8] Validating Python 3.12 compatibility..." >&2
validation_script="$ROOT/scripts/validation_scripts/validate_python312_compatibility.sh"
if [ -f "$validation_script" ]; then
    if [ "$DRY_RUN" = true ]; then
        echo "   [DRY-RUN] Would run: bash \"$validation_script\"" >&2
    else
        if bash "$validation_script" >/dev/null 2>&1; then
            echo "✅ Python 3.12 compatibility validated." >&2
        else
            WARNINGS+=("Python 3.12 compatibility validation had issues")
            echo "⚠️  Python 3.12 compatibility validation had issues (continuing anyway)..." >&2
        fi
    fi
else
    echo "⚠️  Compatibility script not found (skipping validation)" >&2
fi
echo ""

# Step 2: Pre-configure Poetry and check/create venv BEFORE running poetry lock
# This prevents Poetry from creating its own venv in cache during poetry lock
echo "🔧 [2/8] Pre-configuring Poetry and checking virtual environment..." >&2

# Configure Poetry to use in-project venv (.venv in project root)
# Poetry will automatically create .venv when needed (in-project = true)
echo "   🔧 Configuring Poetry to use in-project venv..." >&2

if [ "$DRY_RUN" != true ]; then
    # Set Poetry to create venvs in-project (in-project = true)
    poetry config virtualenvs.in-project true >/dev/null 2>&1 || true
    echo "   ✅ Poetry configured to use in-project .venv" >&2
else
    echo "   [DRY-RUN] Would configure Poetry: virtualenvs.in-project = true" >&2
fi
echo ""

# Step 2.1: Update Poetry lock file (if pyproject.toml changed)
echo "📝 [2.1/8] Updating Poetry lock file..." >&2
if [ "$DRY_RUN" = true ]; then
    echo "   [DRY-RUN] Would run: poetry lock" >&2
    echo "   [DRY-RUN] Skipping actual lock file update" >&2
else
    lock_file="$ROOT/poetry.lock"

    # Always run full poetry lock to ensure lock file is in sync
    echo "   Running poetry lock to sync lock file with pyproject.toml..." >&2
    if poetry lock >/dev/null 2>&1; then
        echo "✅ Poetry lock file updated." >&2
    else
        WARNINGS+=("Poetry lock update had issues")
        echo "⚠️  Poetry lock update had issues (continuing anyway)..." >&2
    fi

    # Note: Cache cleanup no longer needed with in-project = true
fi
echo ""

# Step 2.5: Check Virtual Environment Status
# Poetry will automatically create .venv when needed (in-project = true)
echo "📦 [2.5/8] Checking virtual environment status..." >&2
venv_path="$ROOT/.venv"
venv_exists=false

if [ -d "$venv_path" ]; then
    venv_exists=true
    echo "   ✅ Virtual environment (.venv) found" >&2
    echo "   💡 Poetry will use this venv automatically" >&2
else
    echo "   ℹ️  Virtual environment (.venv) not found" >&2
    echo "   📦 Poetry will create it automatically during dependency installation..." >&2
fi

if [ "$DRY_RUN" = true ]; then
    if [ "$venv_exists" = true ]; then
        echo "   [DRY-RUN] Virtual environment (.venv) exists" >&2
    else
        echo "   [DRY-RUN] Virtual environment (.venv) does not exist - Poetry will create it" >&2
    fi
fi
echo ""

# Step 3: Install Poetry groups
echo "📦 [3/8] Installing Poetry dependency groups (api, db, vector, ml, indicators, dev)..." >&2
if [ "$DRY_RUN" = true ]; then
    echo "   [DRY-RUN] Would run: poetry install --with api,db,vector,ml,indicators,dev" >&2
else
    if poetry install --with api,db,vector,ml,indicators,dev >/dev/null 2>&1; then
        echo "✅ Poetry dependencies installed." >&2

        # Verify venv was created/updated after installation
        if [ -d "$venv_path" ]; then
            if [ "$venv_exists" = false ]; then
                echo "   ✅ Virtual environment '.venv' created successfully!" >&2
            else
                echo "   ✅ Virtual environment '.venv' updated successfully!" >&2
            fi
        else
            echo "   ⚠️  Virtual environment '.venv' was not created" >&2
            echo "   💡 Poetry may have encountered an issue or used a different location" >&2
        fi
    else
        ERRORS+=("Poetry install failed")
        echo "❌ Poetry install failed." >&2
    fi
fi
echo ""

# Step 4: Export pip requirement files
echo "📝 [4/8] Exporting pip requirement files from Poetry for Docker builds..." >&2
export_script="$ROOT/scripts/setup/export_requirements_for_docker.sh"
if [ ! -f "$export_script" ]; then
    error_msg="Export script not found at $export_script"
    ERRORS+=("$error_msg")
    echo "❌ $error_msg" >&2
else
    if [ "$DRY_RUN" = true ]; then
        echo "   [DRY-RUN] Would run: bash \"$export_script\"" >&2
    else
        if bash "$export_script" >/dev/null 2>&1; then
            echo "✅ Requirements exported to requirements/auto_generated/." >&2
        else
            error_msg="Failed to export requirements"
            ERRORS+=("$error_msg")
            echo "❌ $error_msg" >&2
        fi
    fi
fi
echo ""

# Step 4.5: Validate requirements synchronization (optional)
echo "🔍 [4.5/8] Validating requirements synchronization..." >&2
validation_script="$ROOT/scripts/validation_scripts/validate_requirements_sync.sh"
if [ -f "$validation_script" ]; then
    if [ "$DRY_RUN" = true ]; then
        echo "   [DRY-RUN] Would run: bash \"$validation_script\"" >&2
    else
        if bash "$validation_script" >/dev/null 2>&1; then
            echo "✅ Requirements synchronization validated." >&2
        else
            WARNINGS+=("Requirements synchronization validation had issues")
            echo "⚠️  Requirements synchronization validation had issues (continuing anyway)..." >&2
        fi
    fi
else
    echo "⚠️  Requirements sync validation script not found (skipping validation)" >&2
fi
echo ""

# Step 5: Validate .env and secrets
echo "🔒 [5/8] Validating .env and secrets configuration..." >&2
validate_env_file || true  # Continue even if validation fails
validate_secrets || true   # Continue even if validation fails
echo ""

# Step 6: Docker operations (if not skipped)
if [ "$SKIP_DOCKER" != true ]; then
    echo "🐳 [6/8] Managing Docker services..." >&2

    # Build Docker image
    echo "Building Docker image 'trading-platform:latest'..." >&2
    dockerfile="$ROOT/docker/Dockerfile"
    if [ ! -f "$dockerfile" ]; then
        local error_msg="Dockerfile not found at $dockerfile"
        ERRORS+=("$error_msg")
        echo "❌ $error_msg" >&2
    else
        if [ "$DRY_RUN" = true ]; then
            echo "   [DRY-RUN] Would run: docker build -t trading-platform:latest -f \"$dockerfile\" \"$ROOT\"" >&2
        else
            if docker build -t trading-platform:latest -f "$dockerfile" "$ROOT" >/dev/null 2>&1; then
                echo "✅ Docker image built." >&2
            else
                local error_msg="Failed to build Docker image"
                ERRORS+=("$error_msg")
                echo "❌ $error_msg" >&2
            fi
        fi
    fi

    # Start Docker Compose services
    run_docker_compose "up" || true  # Continue even if docker compose fails

    # Health checks (skip in dry-run mode since services aren't actually started)
    if [ "$DRY_RUN" != true ]; then
        echo "🩺 [7/8] Performing health checks on Docker services..." >&2
        api_port=$(grep "^API_PORT=" "$ROOT/.env" 2>/dev/null | cut -d'=' -f2 | tr -d ' ' || echo "8585")
        postgres_user=$(grep "^POSTGRES_USER=" "$ROOT/.env" 2>/dev/null | cut -d'=' -f2 | tr -d ' ' || echo "trade_user")
        postgres_db=$(grep "^POSTGRES_DB=" "$ROOT/.env" 2>/dev/null | cut -d'=' -f2 | tr -d ' ' || echo "trade_db")

        check_service_health "API" "http://localhost:$api_port/health" || true
        check_postgres_ready "$postgres_user" "$postgres_db" || true
        check_service_health "Qdrant" "http://localhost:6333/health" "green" || true

        echo ""
    else
        echo "[7/8] Health checks skipped in dry-run mode (services not started)" >&2
        echo ""
    fi
else
    echo "⏩ [6/8] Skipping Docker operations as -SkipDocker was specified." >&2
    echo ""
fi

# Step 8: Final summary and error reporting
echo "[8/8] Setup Complete!" >&2
echo "" >&2

# Report warnings
if [ ${#WARNINGS[@]} -gt 0 ]; then
    echo "Warnings:" >&2
    for warning in "${WARNINGS[@]}"; do
        echo "  ⚠️  $warning" >&2
    done
    echo "" >&2
fi

# Report errors
if [ ${#ERRORS[@]} -gt 0 ]; then
    echo "Errors encountered:" >&2
    for error in "${ERRORS[@]}"; do
        echo "  ❌ $error" >&2
    done
    echo "" >&2
    if [ "$DRY_RUN" != true ]; then
        echo "Please fix the errors above and re-run the script." >&2
        exit 1
    else
        echo "These errors would prevent setup in a real run." >&2
    fi
    echo "" >&2
fi

if [ "$DRY_RUN" = true ]; then
    echo "Dry-run complete! No changes were made." >&2
    echo "" >&2
    echo "To perform actual setup, run:" >&2
    echo "  ./scripts/driver.sh" >&2
    echo "" >&2
else
    echo "Next Steps:" >&2
    api_port=$(grep "^API_PORT=" "$ROOT/.env" 2>/dev/null | cut -d'=' -f2 | tr -d ' ' || echo "8585")
    pgadmin_port=$(grep "^PGADMIN_PORT=" "$ROOT/.env" 2>/dev/null | cut -d'=' -f2 | tr -d ' ' || echo "8081")
    echo "  - Open this project in VS Code or Cursor." >&2
    echo "  - Access the API docs: http://localhost:$api_port/docs" >&2
    echo "  - Access Qdrant UI: http://localhost:6333/dashboard" >&2
    echo "  - Access pgAdmin: http://localhost:$pgadmin_port" >&2
    echo "  - To stop services: ./scripts/driver.sh down or docker compose down" >&2
    echo "  - To activate venv: source $venv_name/bin/activate" >&2
    echo "  - To run backend locally: poetry run uvicorn scripts.backend.api.app:app --host 127.0.0.1 --port $api_port" >&2
    echo "" >&2
fi
