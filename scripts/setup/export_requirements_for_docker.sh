#!/usr/bin/env bash
# ============================================================================
# Export Requirements for Docker
# Agentic mStock Trading Platform - Poetry to pip Requirements Converter
# Bash Script (Linux/macOS)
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
#   4. Organizes files in requirements/auto_generated/ directory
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
#     bash scripts/export_requirements_for_docker.sh
#
#   Or via driver script (automatically called during setup):
#     ./scripts/driver.sh
#
# WHEN IT RUNS:
#   - Automatically during driver.sh setup process
#   - Before Docker image builds
#   - When dependencies change in pyproject.toml
#
# IMPORTANT NOTES:
#   - requirements/auto_generated/ directory is generated and should NOT be committed to Git
#   - Files are recreated each time this script runs
#   - Broker SDKs are commented out by default (uncomment when ready)
#   - Uses --without-hashes for compatibility with pip
#
# DEPENDENCIES:
#   - Requires Poetry to be installed (pipx install poetry)
#   - Reads pyproject.toml for dependency groups
#   - Creates requirements/auto_generated/ directory if it doesn't exist
# ============================================================================

set -euo pipefail

# ensure poetry is available
if ! command -v poetry >/dev/null 2>&1; then
    echo "Poetry not found. Install with: pipx install poetry" >&2
    exit 1
fi

export_dir="requirements/auto_generated"
mkdir -p "$export_dir"

# core + groups
poetry export -f requirements.txt --without-hashes -o "$export_dir/base.txt"
poetry export -f requirements.txt --without-hashes --with api -o "$export_dir/api.txt"
poetry export -f requirements.txt --without-hashes --with db -o "$export_dir/db-postgres.txt"
poetry export -f requirements.txt --without-hashes --with vector -o "$export_dir/vector.txt"
poetry export -f requirements.txt --without-hashes --with ml -o "$export_dir/ml-light.txt"
poetry export -f requirements.txt --without-hashes --with indicators -o "$export_dir/indicators.txt"
poetry export -f requirements.txt --without-hashes --with dev -o "$export_dir/dev.txt"

# optional extras
poetry export -f requirements.txt --without-hashes --extras extras-streamlit -o "$export_dir/extras-streamlit.txt" || true

# broker SDK placeholders
cat > "$export_dir/broker-mstock.txt" << 'EOF'
# Uncomment to use Git-based SDKs
# mStock-TradingApi-A @ git+https://github.com/MiraeAsset-mStock/pytradingapi-typeA.git@main
# mStock-TradingApi-B @ git+https://github.com/MiraeAsset-mStock/pytradingapi-typeB.git@main
EOF

# aggregate all includes
cat > "$export_dir/all.txt" << 'EOF'
-r base.txt
-r api.txt
-r db-postgres.txt
-r vector.txt
-r ml-light.txt
-r indicators.txt
-r dev.txt
-r broker-mstock.txt
EOF
