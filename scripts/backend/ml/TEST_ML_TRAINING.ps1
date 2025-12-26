# ============================================================================
# TEST_ML_TRAINING.ps1
# Agentic mStock Trading Platform - ML Model Training & Evaluation TEST Script
# ============================================================================
# ⚠️  THIS IS A TEST/DEMO SCRIPT ONLY ⚠️
#
# PURPOSE:
#   This script automates the complete ML model training and evaluation workflow
#   using SYNTHETIC/FAKE DATA for testing purposes only.
#
#   This script is intended for:
#   - Testing the ML pipeline setup
#   - Verifying model training/evaluation scripts work
#   - Demonstrating the workflow
#   - Development and debugging
#
#   ⚠️  NOT FOR PRODUCTION USE ⚠️
#   - Uses synthetic data (not real trading data)
#   - Uses fake validation data (not real market data)
#   - Metrics will be poor/worse than random (expected for demo)
#   - For production, use real datasets and proper validation sets
#
# WORKFLOW:
#   1. Activates the virtual environment
#   2. Trains ScorerMLP model with synthetic data (creates models/scorer.pt)
#   3. Trains TSMixer model with synthetic data (creates models/tsmixer.pt)
#   4. Evaluates both trained models with fake validation data
#
# USAGE:
#   From project root:
#     .\scripts\backend\ml\TEST_ML_TRAINING.ps1
#
#   Or from scripts/backend/ml directory:
#     .\TEST_ML_TRAINING.ps1
#
# REQUIREMENTS:
#   - Virtual environment must exist (.venv/)
#   - Run .\scripts\driver.bat first if venv doesn't exist
#   - PyTorch and dependencies installed
#
# NOTE:
#   For production training with real data, run the training scripts manually
#   with your actual datasets instead of using this test script.
# ============================================================================

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "ML Model Training & Evaluation (TEST)" -ForegroundColor Cyan
Write-Host "⚠️  Using SYNTHETIC/FAKE DATA for testing" -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan

# Determine project root (script may be run from root or scripts/backend/ml)
$ScriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
if ($ScriptPath -like "*scripts\backend\ml" -or $ScriptPath -like "*scripts/backend/ml") {
    $ProjectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $ScriptPath))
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
    Write-Host "   Run .\scripts\driver.bat first to set up the environment" -ForegroundColor Red
    exit 1
}

# Train ScorerMLP
Write-Host "`n[2/4] Training ScorerMLP model..." -ForegroundColor Yellow
python -m scripts.backend.ml.TRAIN_EVAL.train_torch_mlp --epochs 5 --out models/Demo/scorer.pt
if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ ScorerMLP training complete" -ForegroundColor Green
} else {
    Write-Host "❌ ScorerMLP training failed" -ForegroundColor Red
    exit 1
}

# Train TSMixer
Write-Host "`n[3/4] Training TSMixer model..." -ForegroundColor Yellow
python -m scripts.backend.ml.TRAIN_EVAL.train_tsmixer --epochs 5 --out models/Demo/tsmixer.pt
if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ TSMixer training complete" -ForegroundColor Green
} else {
    Write-Host "❌ TSMixer training failed" -ForegroundColor Red
    exit 1
}

# Evaluate both models
Write-Host "`n[4/4] Evaluating both models..." -ForegroundColor Yellow
python -m scripts.backend.ml.TRAIN_EVAL.eval_tsmixer_torch_mlp
if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Evaluation complete" -ForegroundColor Green
} else {
    Write-Host "⚠️  Evaluation completed with warnings" -ForegroundColor Yellow
}

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "All done! Check models/Demo/ directory for .pt files" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

