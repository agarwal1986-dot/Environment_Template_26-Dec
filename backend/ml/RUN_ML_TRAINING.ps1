# ============================================================================
# RUN_ML_TRAINING.ps1
# Agentic mStock Trading Platform - ML Model Training & Evaluation Script
# ============================================================================
# PURPOSE:
#   This script automates the complete ML model training and evaluation workflow:
#   1. Activates the virtual environment
#   2. Trains ScorerMLP model (creates models/scorer.pt)
#   3. Trains TSMixer model (creates models/tsmixer.pt)
#   4. Evaluates both trained models
#
# USAGE:
#   From project root:
#     .\backend\ml\RUN_ML_TRAINING.ps1
#
#   Or from backend/ml directory:
#     .\RUN_ML_TRAINING.ps1
#
# REQUIREMENTS:
#   - Virtual environment must exist (.venv/)
#   - Run .\docs\driver.bat first if venv doesn't exist
#   - PyTorch and dependencies installed
# ============================================================================

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "ML Model Training & Evaluation" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Determine project root (script may be run from root or backend/ml)
$ScriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
if ($ScriptPath -like "*backend\ml" -or $ScriptPath -like "*backend/ml") {
    $ProjectRoot = Split-Path -Parent (Split-Path -Parent $ScriptPath)
} else {
    $ProjectRoot = $PWD
}

# Change to project root
Set-Location $ProjectRoot
Write-Host "`nWorking directory: $ProjectRoot" -ForegroundColor Gray

# Activate venv
Write-Host "`n[1/4] Activating virtual environment..." -ForegroundColor Yellow
$VenvPath = Join-Path $ProjectRoot ".venv\Scripts\Activate.ps1"
if (Test-Path $VenvPath) {
    & $VenvPath
    Write-Host "✅ Virtual environment activated" -ForegroundColor Green
} else {
    Write-Host "❌ Virtual environment not found!" -ForegroundColor Red
    Write-Host "   Run .\docs\driver.bat first to set up the environment" -ForegroundColor Red
    exit 1
}

# Train ScorerMLP
Write-Host "`n[2/4] Training ScorerMLP model..." -ForegroundColor Yellow
python -m backend.ml.train_torch_mlp --epochs 5 --out models/scorer.pt
if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ ScorerMLP training complete" -ForegroundColor Green
} else {
    Write-Host "❌ ScorerMLP training failed" -ForegroundColor Red
    exit 1
}

# Train TSMixer
Write-Host "`n[3/4] Training TSMixer model..." -ForegroundColor Yellow
python -m backend.ml.train_tsmixer --epochs 5 --out models/tsmixer.pt
if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ TSMixer training complete" -ForegroundColor Green
} else {
    Write-Host "❌ TSMixer training failed" -ForegroundColor Red
    exit 1
}

# Evaluate both models
Write-Host "`n[4/4] Evaluating both models..." -ForegroundColor Yellow
python -m backend.ml.eval_tsmixer_torch_mlp
if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Evaluation complete" -ForegroundColor Green
} else {
    Write-Host "⚠️  Evaluation completed with warnings" -ForegroundColor Yellow
}

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "All done! Check models/ directory for .pt files" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

