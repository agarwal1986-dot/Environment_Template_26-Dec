FROM python:3.11-slim

# Install system deps (now includes git for VCS dependencies)
RUN apt-get update && apt-get install -y --no-install-recommends \
    git build-essential curl ca-certificates && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy Poetry-exported requirements (generated via your PS export script)
COPY build_requirements /app/requirements

# Upgrade pip and install from exported bundle  --no-deps avoids pip re-resolving; poetry export already resolved versions
RUN pip install --upgrade pip && \
    pip install --no-deps --no-cache-dir -r /app/requirements/all.txt

# --- Optional Torch (CPU) + compatible NumPy (single, clean install) ---
ARG INSTALL_TORCH=0
# Pin NumPy to 1.26.x (compatible with torch 2.2.x on Python 3.11)
RUN pip install --no-cache-dir --upgrade --force-reinstall "numpy==1.26.4"
RUN if [ "$INSTALL_TORCH" = "1" ]; then \
    pip install --no-cache-dir \
    --index-url https://download.pytorch.org/whl/cpu \
    "torch==2.2.1"; \
    fi
# ----------------------------------------------------------------------

##############

# Copy the rest of the app
COPY . /app

# FastAPI default command (adjust if your entrypoint differs)
CMD ["python", "-m", "uvicorn", "backend.api.app:app", "--host", "0.0.0.0", "--port", "8585"]
