# CUDA/GPU Setup Guide
## Agentic mStock Trading Platform - GPU Acceleration Configuration

**WHEN TO USE THIS:** When you want to enable CUDA/GPU support for ML model inference.

**STATUS:** CUDA is now the DEFAULT for desktop builds. This guide explains how to:
- Verify your GPU setup
- Switch between CPU and CUDA modes
- Troubleshoot CUDA issues

This guide explains how to configure the trading platform to use CUDA/GPU acceleration for ML model inference.

---

## Prerequisites

### Hardware Requirements
- NVIDIA GPU with CUDA support (Compute Capability 3.5+)
- Minimum 4GB GPU memory (8GB+ recommended)
- CUDA-compatible GPU driver installed

### Software Requirements
- NVIDIA GPU Driver (latest version)
- CUDA Toolkit (11.8 or 12.1)
- nvidia-docker2 installed
- Docker with GPU runtime support

---

## Installation Steps

### 1. Install NVIDIA Docker Runtime

**Ubuntu/Debian:**
```bash
# Add NVIDIA Docker repository
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | sudo tee /etc/apt/sources.list.d/nvidia-docker.list

# Install nvidia-docker2
sudo apt-get update
sudo apt-get install -y nvidia-docker2

# Restart Docker
sudo systemctl restart docker
```

**Windows:**
- Install WSL2 with Ubuntu
- Follow Ubuntu instructions above
- Or use Docker Desktop with WSL2 backend (GPU support in preview)

**macOS:**
- CUDA is not supported on macOS (Apple Silicon uses Metal, not CUDA)
- Use CPU version or cloud GPU instances

### 2. Verify GPU Access

```bash
# Test NVIDIA Docker runtime
docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi
```

You should see your GPU information. If not, check your NVIDIA driver installation.

---

## Configuration Options

### Option 1: Modify docker-compose.yml

Edit `docker/docker-compose.yml`:

```yaml
services:
  api:
    build:
      args:
        INSTALL_TORCH: "cuda12.1"  # Change from "1" to "cuda12.1"
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: 1
              capabilities: [gpu]
    environment:
      NVIDIA_VISIBLE_DEVICES: all
      NVIDIA_DRIVER_CAPABILITIES: compute,utility
```

### Option 2: Use CUDA Override File

Use the provided `docker/docker-compose.cuda.yml`:

```bash
docker compose -f docker/docker-compose.yml -f docker/docker-compose.cuda.yml up --build
```

### Option 3: Build with CUDA Directly

```bash
# Build with CUDA 12.1
docker build --build-arg INSTALL_TORCH=cuda12.1 -t trading-platform:latest -f docker/Dockerfile .

# Build with CUDA 11.8
docker build --build-arg INSTALL_TORCH=cuda11.8 -t trading-platform:latest -f docker/Dockerfile .
```

---

## INSTALL_TORCH Options

| Value | Description | Use Case |
|-------|-------------|----------|
| `"0"` | Skip PyTorch | No ML inference needed |
| `"1"` | CPU-only (default) | Development, small deployments |
| `"cuda12.1"` | CUDA 12.1 | Modern GPUs (RTX 30/40 series, A100, etc.) |
| `"cuda11.8"` | CUDA 11.8 | Older GPUs or compatibility requirements |
| `"cuda"` | Alias for cuda12.1 | Same as cuda12.1 |

---

## Verification

### Check PyTorch CUDA Support

```bash
# Inside container
docker exec -it api python -c "import torch; print(f'CUDA available: {torch.cuda.is_available()}'); print(f'CUDA version: {torch.version.cuda}'); print(f'GPU count: {torch.cuda.device_count()}')"
```

Expected output:
```
CUDA available: True
CUDA version: 12.1
GPU count: 1
```

### Test Model Inference

```bash
# Run evaluation script
docker exec -it api python backend/ml/eval_tsmixer_torch_mlp.py
```

---

## Performance Comparison

| Configuration | Inference Speed | Memory Usage | Image Size |
|--------------|----------------|--------------|------------|
| CPU-only | Baseline (1x) | ~2GB | ~2GB |
| CUDA 12.1 | 10-50x faster | ~4GB + GPU | ~5GB |

---

## Troubleshooting

### "CUDA not available" Error

1. **Check GPU access:**
   ```bash
   docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi
   ```

2. **Verify nvidia-docker2:**
   ```bash
   docker info | grep -i runtime
   # Should show: nvidia
   ```

3. **Check container GPU access:**
   ```bash
   docker exec -it api nvidia-smi
   ```

### "No CUDA-capable device is detected"

- Verify GPU is visible: `nvidia-smi`
- Check Docker GPU runtime: `docker info | grep nvidia`
- Ensure `deploy.resources.reservations.devices` is set in docker-compose.yml

### Build Fails with CUDA

- Ensure CUDA version matches your GPU driver
- Check PyTorch CUDA compatibility: https://pytorch.org/get-started/locally/
- Try different CUDA version (11.8 vs 12.1)

---

## Notes

- **Image Size**: CUDA builds are larger (~5GB vs ~2GB for CPU)
- **Startup Time**: CUDA containers take longer to start (GPU initialization)
- **Memory**: CUDA requires additional GPU memory
- **Compatibility**: Ensure CUDA version matches your GPU driver version

---

## References

- [NVIDIA Docker Documentation](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/)
- [PyTorch CUDA Installation](https://pytorch.org/get-started/locally/)
- [Docker GPU Support](https://docs.docker.com/config/containers/resource_constraints/#gpu)

---

## Last Updated
2025-01-27 - Added CUDA 12.1 and 11.8 support options

