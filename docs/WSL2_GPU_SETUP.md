# WSL2 GPU Setup Guide
## Agentic mStock Trading Platform - Windows WSL2 GPU Passthrough Configuration

**PURPOSE:** Enable GPU access in Docker containers running on Windows with WSL2 backend.

---

## Prerequisites

1. **Windows 10/11** with WSL2 installed
2. **NVIDIA GPU** with CUDA support
3. **Docker Desktop** with WSL2 backend enabled
4. **Latest NVIDIA drivers** installed on Windows

---

## Step-by-Step Setup

### Step 1: Verify WSL2 is Installed

```powershell
# Check WSL version
wsl --list --verbose

# Should show your distro with VERSION 2
# If not, convert to WSL2:
wsl --set-version Ubuntu 2
```

### Step 2: Update Windows NVIDIA Drivers

1. **Download latest NVIDIA drivers:**
   - Visit: https://www.nvidia.com/Download/index.aspx
   - Select your GPU model
   - Download and install **latest Game Ready or Studio driver**

2. **Verify driver installation:**
   ```powershell
   # In PowerShell (Windows)
   nvidia-smi
   ```
   Should show your GPU information.

### Step 3: Enable WSL2 GPU Support in Docker Desktop

1. **Open Docker Desktop**
2. **Go to Settings** (gear icon)
3. **Resources → WSL Integration**
4. **Enable:**
   - ✅ "Use the WSL 2 based engine"
   - ✅ Enable integration with your WSL2 distro (e.g., Ubuntu)
5. **Click "Apply & Restart"**

### Step 4: Verify GPU Access in WSL2

```powershell
# Open WSL2 terminal
wsl

# Inside WSL2, test GPU access
nvidia-smi
```

**Expected output:**
```
+-----------------------------------------------------------------------------+
| NVIDIA-SMI 5XX.XX       Driver Version: 5XX.XX       CUDA Version: 12.X  |
|-------------------------------+----------------------+----------------------+
| GPU  Name        Persistence-M| Bus-Id        Disp.A | Volatile Uncorr. ECC |
| Fan  Temp  Perf  Pwr:Usage/Cap|         Memory-Usage | GPU-Util  Compute M. |
+===============================================================================+
```

**If `nvidia-smi` works in WSL2 → GPU is ready! ✅**

**If `nvidia-smi` fails → Continue to Step 5**

### Step 5: Install NVIDIA CUDA Toolkit in WSL2 (if needed)

**Only if Step 4 failed:**

```bash
# Inside WSL2 (Ubuntu)
# Add NVIDIA package repositories
wget https://developer.download.nvidia.com/compute/cuda/repos/wsl-ubuntu/x86_64/cuda-keyring_1.1-1_all.deb
sudo dpkg -i cuda-keyring_1.1-1_all.deb
sudo apt-get update
sudo apt-get -y install cuda-toolkit-12-1

# Verify installation
nvcc --version
```

### Step 6: Verify Docker GPU Runtime

```powershell
# In PowerShell
docker info | Select-String -Pattern "nvidia"

# Should show: nvidia
```

**If not showing:**
```powershell
# Check Docker Desktop settings again
# Ensure WSL2 integration is enabled
```

### Step 7: Test GPU in Docker

```powershell
# Test GPU access in Docker
docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi
```

**Expected:** Should show GPU information (same as `nvidia-smi`)

---

## After WSL2 GPU is Configured

### Enable GPU in docker-compose.yml

1. **Uncomment GPU section** in `docker/docker-compose.yml`:

```yaml
deploy:
  resources:
    reservations:
      devices:
        - driver: nvidia
          count: 1
          capabilities: [gpu]
```

2. **Uncomment CUDA environment variables:**

```yaml
NVIDIA_VISIBLE_DEVICES: all
NVIDIA_DRIVER_CAPABILITIES: compute,utility
```

3. **Restart containers:**

```powershell
dcd    # Stop containers
dcu    # Start with GPU enabled
```

4. **Verify GPU in container:**

```powershell
.\scripts\verify_gpu.ps1
```

---

## Troubleshooting

### "nvidia-smi: command not found" in WSL2

**Solution:**
- Update Windows NVIDIA drivers to latest version
- Restart Windows
- Try `nvidia-smi` in WSL2 again

### "WSL environment detected but no adapters were found"

**Solution:**
- Ensure Docker Desktop uses WSL2 backend (Settings → General)
- Enable WSL2 integration for your distro (Settings → Resources → WSL Integration)
- Restart Docker Desktop

### "docker: Error response from daemon: could not select device driver"

**Solution:**
- Verify `nvidia-smi` works in WSL2
- Check Docker Desktop WSL2 integration is enabled
- Restart Docker Desktop

### GPU not showing in container

**Solution:**
1. Verify `nvidia-smi` works in WSL2
2. Verify `docker run --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi` works
3. Check `docker-compose.yml` has GPU deploy section uncommented
4. Restart containers: `dcd && dcu`

---

## Quick Verification Checklist

- [ ] WSL2 is installed and running (VERSION 2)
- [ ] Latest NVIDIA drivers installed on Windows
- [ ] `nvidia-smi` works in Windows PowerShell
- [ ] Docker Desktop uses WSL2 backend
- [ ] WSL2 integration enabled in Docker Desktop
- [ ] `nvidia-smi` works inside WSL2
- [ ] `docker run --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi` works
- [ ] GPU deploy section uncommented in docker-compose.yml
- [ ] Containers restart successfully
- [ ] `.\scripts\verify_gpu.ps1` shows CUDA available: True

---

## References

- [NVIDIA CUDA on WSL User Guide](https://docs.nvidia.com/cuda/wsl-user-guide/index.html)
- [Docker Desktop WSL2 Backend](https://docs.docker.com/desktop/wsl/)
- [WSL2 GPU Support](https://learn.microsoft.com/en-us/windows/wsl/tutorials/gpu-compute)

---

## Last Updated
2025-01-27 - Complete WSL2 GPU setup guide

