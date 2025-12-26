# ============================================================================
# GPU Verification Script
# Agentic mStock Trading Platform - Verify GPU/CUDA Access in Docker
# ============================================================================
# PURPOSE:
#   Verifies that GPU/CUDA is properly configured and accessible in the
#   Docker container. Runs multiple checks to ensure GPU is working.
#
# USAGE:
#   .\scripts\validation_scripts\verify_gpu.ps1
#
# WHAT IT CHECKS:
#   1. NVIDIA GPU access via nvidia-smi (if available)
#   2. PyTorch CUDA availability
#   3. CUDA version and GPU information
#   4. GPU memory and compute capability
# ============================================================================

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  GPU/CUDA Verification for Trading Platform" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

$containerName = "api"

# Check if container is running
Write-Host "[1/4] Checking if container '$containerName' is running..." -ForegroundColor Yellow
$containerStatus = docker ps --filter "name=$containerName" --format "{{.Status}}" 2>&1
if (-not $containerStatus -or $containerStatus -match "Error") {
    Write-Host "   ❌ Container '$containerName' is not running!" -ForegroundColor Red
    Write-Host "   Please start the container first: .\scripts\driver.bat" -ForegroundColor Yellow
    exit 1
}
Write-Host "   ✅ Container is running: $containerStatus" -ForegroundColor Green
Write-Host ""

# Check nvidia-smi (if available in container)
Write-Host "[2/4] Checking GPU access via nvidia-smi..." -ForegroundColor Yellow
try {
    $nvidiaSmi = docker exec $containerName nvidia-smi 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "   ✅ GPU is accessible!" -ForegroundColor Green
        Write-Host "   GPU Information:" -ForegroundColor Gray
        $nvidiaSmi | Select-String -Pattern "Driver Version|CUDA Version|GPU|Memory" | ForEach-Object {
            Write-Host "   $_" -ForegroundColor Gray
        }
    } else {
        Write-Host "   ⚠️  nvidia-smi not available (may need nvidia-docker runtime)" -ForegroundColor Yellow
        Write-Host "   This is OK if using WSL2 - PyTorch check will confirm GPU access" -ForegroundColor Gray
    }
} catch {
    Write-Host "   ⚠️  Could not run nvidia-smi: $_" -ForegroundColor Yellow
    Write-Host "   Continuing with PyTorch check..." -ForegroundColor Gray
}
Write-Host ""

# Check PyTorch CUDA availability
Write-Host "[3/4] Checking PyTorch CUDA support..." -ForegroundColor Yellow
try {
    $pytorchCheck = docker exec $containerName python -c @"
import torch
import sys

print(f'PyTorch version: {torch.__version__}')
print(f'CUDA available: {torch.cuda.is_available()}')
if torch.cuda.is_available():
    print(f'CUDA version: {torch.version.cuda}')
    print(f'cuDNN version: {torch.backends.cudnn.version()}')
    print(f'GPU count: {torch.cuda.device_count()}')
    for i in range(torch.cuda.device_count()):
        print(f'GPU {i}: {torch.cuda.get_device_name(i)}')
        print(f'  Memory: {torch.cuda.get_device_properties(i).total_memory / 1024**3:.2f} GB')
else:
    print('CUDA is NOT available - running in CPU mode')
    sys.exit(1)
"@ 2>&1

    if ($LASTEXITCODE -eq 0) {
        Write-Host "   ✅ PyTorch CUDA check passed!" -ForegroundColor Green
        Write-Host ""
        Write-Host "   Results:" -ForegroundColor Cyan
        $pytorchCheck | ForEach-Object {
            if ($_ -match "CUDA available: True") {
                Write-Host "   $_" -ForegroundColor Green
            } elseif ($_ -match "CUDA available: False") {
                Write-Host "   $_" -ForegroundColor Red
            } else {
                Write-Host "   $_" -ForegroundColor White
            }
        }
    } else {
        Write-Host "   ❌ PyTorch CUDA check failed!" -ForegroundColor Red
        Write-Host "   Output:" -ForegroundColor Yellow
        $pytorchCheck | ForEach-Object { Write-Host "   $_" -ForegroundColor Red }
        exit 1
    }
} catch {
    Write-Host "   ❌ Error checking PyTorch: $_" -ForegroundColor Red
    exit 1
}
Write-Host ""

# Test GPU computation
Write-Host "[4/4] Testing GPU computation..." -ForegroundColor Yellow
try {
    $gpuTest = docker exec $containerName python -c @"
import torch
if torch.cuda.is_available():
    # Create a tensor on GPU
    x = torch.randn(1000, 1000).cuda()
    y = torch.randn(1000, 1000).cuda()
    z = torch.matmul(x, y)
    print(f'✅ GPU computation successful!')
    print(f'   Tensor device: {z.device}')
    print(f'   Result shape: {z.shape}')
else:
    print('❌ GPU not available for computation')
    exit(1)
"@ 2>&1

    if ($LASTEXITCODE -eq 0) {
        Write-Host "   ✅ GPU computation test passed!" -ForegroundColor Green
        $gpuTest | ForEach-Object { Write-Host "   $_" -ForegroundColor White }
    } else {
        Write-Host "   ❌ GPU computation test failed!" -ForegroundColor Red
        $gpuTest | ForEach-Object { Write-Host "   $_" -ForegroundColor Red }
    }
} catch {
    Write-Host "   ⚠️  Could not test GPU computation: $_" -ForegroundColor Yellow
}
Write-Host ""

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  Verification Complete!" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

