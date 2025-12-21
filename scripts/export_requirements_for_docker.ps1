# ============================================================================
# Export Requirements for Docker
# Agentic mStock Trading Platform - Poetry to pip Requirements Converter
# PowerShell Script
# ============================================================================
# PURPOSE:
#   This script exports Poetry dependency groups into pip-compatible
#   requirements.txt files for use in Docker builds and CI/CD pipelines.
#   It creates role-based requirement files organized by feature groups.
#
# WHAT IT DOES:
#   1. Exports Poetry groups (api, db, vector, ml, dev) to separate files
#   2. Creates broker SDK placeholder file (user-controlled)
#   3. Combines all requirements into all.txt for Docker builds
#   4. Organizes files in build_requirements/ directory
#
# OUTPUT FILES:
#   - base.txt: Core dependencies (no groups)
#   - api.txt: API-related dependencies
#   - db-postgres.txt: PostgreSQL database dependencies
#   - vector.txt: Vector database (Qdrant) dependencies
#   - ml-light.txt: Machine learning dependencies
#   - dev.txt: Development tools and dependencies
#   - broker-mstock.txt: Broker SDK placeholders (commented out)
#   - all.txt: Master file that includes all above files
#
# USAGE:
#   Run from project root:
#     powershell -ExecutionPolicy Bypass -File scripts/export_requirements_for_docker.ps1
#
#   Or via driver script (automatically called during setup):
#     .\docs\driver.bat
#
# WHEN IT RUNS:
#   - Automatically during driver.bat setup process
#   - Before Docker image builds
#   - When dependencies change in pyproject.toml
#
# IMPORTANT NOTES:
#   - build_requirements/ directory is generated and should NOT be committed to Git
#   - Files are recreated each time this script runs
#   - Broker SDKs are commented out by default (uncomment when ready)
#   - Uses --without-hashes for compatibility with pip
#
# DEPENDENCIES:
#   - Requires Poetry to be installed (pipx install poetry)
#   - Reads pyproject.toml for dependency groups
#   - Creates build_requirements/ directory if it doesn't exist
# ============================================================================

# PowerShell: Export role-based requirements for Docker/CI
# Reads Poetry groups and exports multiple requirements files into build_requirements/
# IMPORTANT: These files are generated only for builds; do NOT commit build_requirements/ to your repo.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# --- Config ---
$ExportDir = "build_requirements"
$RequirementsNote = @'
# Uncomment to use Git-based SDKs
# mStock-TradingApi-A @ git+https://github.com/MiraeAsset-mStock/pytradingapi-typeA.git@main
# mStock-TradingApi-B @ git+https://github.com/MiraeAsset-mStock/pytradingapi-typeB.git@main
'@

# 1) Ensure Poetry exists
if (-not (Get-Command poetry -ErrorAction SilentlyContinue)) {
    Write-Error "Poetry not installed. Install via:  pipx install poetry"
}

# 2) Create export folder (temporary, not versioned)
New-Item -ItemType Directory -Force -Path $ExportDir | Out-Null

# 3) Export each group (mirrors your single requirements file + pyproject groups)
poetry export -f requirements.txt --without-hashes                      -o (Join-Path $ExportDir "base.txt")
poetry export -f requirements.txt --without-hashes --with api           -o (Join-Path $ExportDir "api.txt")
poetry export -f requirements.txt --without-hashes --with db            -o (Join-Path $ExportDir "db-postgres.txt")
poetry export -f requirements.txt --without-hashes --with vector        -o (Join-Path $ExportDir "vector.txt")
poetry export -f requirements.txt --without-hashes --with ml            -o (Join-Path $ExportDir "ml-light.txt")
poetry export -f requirements.txt --without-hashes --with dev           -o (Join-Path $ExportDir "dev.txt")

# 4) Optional extras (Streamlit)
try {
    poetry export -f requirements.txt --without-hashes --extras extras-streamlit -o (Join-Path $ExportDir "extras-streamlit.txt")
} catch {
    Write-Host "No extras exported (streamlit is optional)."
}

# 5) Broker SDKs file (user-controlled; uncomment lines when ready)
$BrokerFile = Join-Path $ExportDir "broker-mstock.txt"
Set-Content -Path $BrokerFile -Value $RequirementsNote -Encoding UTF8

# 6) Combine into one 'all.txt' used by Docker
$AllContent = @"
-r base.txt
-r api.txt
-r db-postgres.txt
-r vector.txt
-r ml-light.txt
-r dev.txt
-r broker-mstock.txt
"@
Set-Content -Path (Join-Path $ExportDir "all.txt") -Value $AllContent -Encoding ASCII

Write-Host "✅ Export complete → $ExportDir"
Write-Host "   Files:"
Get-ChildItem $ExportDir | ForEach-Object { Write-Host "   - $($_.Name)" }
Write-Host "`nUse in Dockerfile:"
Write-Host "  COPY build_requirements /app/requirements"
Write-Host "  RUN pip install -r /app"
