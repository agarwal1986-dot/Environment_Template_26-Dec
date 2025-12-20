#!/usr/bin/env bash
set -euo pipefail

# ensure poetry is available
if ! command -v poetry >/dev/null 2>&1; then
    echo "Poetry not found. Install with: pipx install poetry" >&2
    exit 1
fi

export_dir="build_requirements"
mkdir -p "$export_dir"

# core + groups
poetry export -f requirements.txt --without-hashes -o "$export_dir/base.txt"
poetry export -f requirements.txt --without-hashes --with api -o "$export_dir/api.txt"
poetry export -f requirements.txt --without-hashes --with db -o "$export_dir/db-postgres.txt"
poetry export -f requirements.txt --without-hashes --with vector -o "$export_dir/vector.txt"
poetry export -f requirements.txt --without-hashes --with ml -o "$export_dir/ml-light.txt"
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
-r dev.txt
-r broker-mstock.txt
EOF