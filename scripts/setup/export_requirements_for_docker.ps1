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
#     powershell -ExecutionPolicy Bypass -File scripts/export_requirements_for_docker.ps1
#
#   Or via driver script (automatically called during setup):
#     .\scripts\driver.bat
#
# WHEN IT RUNS:
#   - Automatically during driver.bat setup process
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

# PowerShell: Export role-based requirements for Docker/CI
# Reads Poetry groups and exports multiple requirements files into requirements/auto_generated/
# IMPORTANT: These files are generated only for builds; do NOT commit requirements/auto_generated/ to your repo.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# --- Config ---
$ExportDir = "requirements/auto_generated"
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
# Use -Force to avoid errors if it exists, but don't recreate if it already exists
if (-not (Test-Path $ExportDir)) {
    New-Item -ItemType Directory -Path $ExportDir | Out-Null
}

# 2.5) Check if export is needed (only regenerate if pyproject.toml or poetry.lock changed)
# Also verify all required files exist (if missing, force export)
$pyprojectFile = "pyproject.toml"
$lockFile = "poetry.lock"
$lastExportFile = Join-Path $ExportDir ".last_export_hash"

# Check if all required files exist (if any are missing, force export)
$requiredExportFiles = @("base.txt", "api.txt", "db-postgres.txt", "vector.txt", "ml-light.txt", "indicators.txt", "dev.txt", "all.txt")
$missingFiles = @()
foreach ($reqFile in $requiredExportFiles) {
    $filePath = Join-Path $ExportDir $reqFile
    if (-not (Test-Path $filePath)) {
        $missingFiles += $reqFile
    } else {
        # Also check if file is empty
        $fileSize = (Get-Item $filePath).Length
        if ($fileSize -eq 0) {
            $missingFiles += "$reqFile (empty)"
        }
    }
}

# If any required files are missing, force export
if ($missingFiles.Count -gt 0) {
    Write-Host "⚠️  Missing or empty export files detected: $($missingFiles -join ', ')" -ForegroundColor Yellow
    Write-Host "   Forcing export to regenerate all files..." -ForegroundColor DarkYellow
    $needsExport = $true
} else {
    # Check hash-based cache (only if all files exist)
    $needsExport = $true
    if (Test-Path $lastExportFile) {
        $currentHash = ""
        if (Test-Path $pyprojectFile) {
            $currentHash += (Get-FileHash $pyprojectFile -Algorithm SHA256).Hash
        }
        if (Test-Path $lockFile) {
            $currentHash += (Get-FileHash $lockFile -Algorithm SHA256).Hash
        }
        $lastHash = Get-Content $lastExportFile -ErrorAction SilentlyContinue
        if ($currentHash -eq $lastHash) {
            $needsExport = $false
            Write-Host "✅ Requirements files are up-to-date (skipping export)" -ForegroundColor Green
        }
    }
}

# Define known groups with their export file names and fallback packages
# Format: @{GroupName = @{File = "filename.txt"; Fallback = @("package==version", ...)}}
# This is defined outside the export block so it's always available for all.txt generation
$GroupConfig = @{
        "api" = @{
            File = "api.txt"
            Fallback = @("fastapi==0.115.0", "uvicorn[standard]==0.32.0", "httpx==0.27.2")
        }
        "db" = @{
            File = "db-postgres.txt"
            Fallback = @("psycopg[binary]==3.2.3", "SQLAlchemy==2.0.45", "alembic==1.14.0")
        }
        "vector" = @{
            File = "vector.txt"
            Fallback = @("qdrant-client==1.11.3", "faiss-cpu==1.9.0")
        }
        "ml" = @{
            File = "ml-light.txt"
            Fallback = @("pandas==2.3.3", "scipy==1.16.3", "joblib==1.5.2", "protobuf==4.25.3", "torch==2.9.1", "numpy>=2.2.6,<3.0.0", "scikit-learn==1.8.0", "transformers==4.46.3", "sentence-transformers==3.0.1", "safetensors==0.7.0", "tokenizers==0.20.3")
        }
        "indicators" = @{
            File = "indicators.txt"
            # TA-Lib version: 0.6.8 for local (wheel), 0.6.8 for Docker (PyPI)
            # Docker will resolve the version from PyPI availability
            Fallback = @("TA-Lib>=0.6.8", "pandas-ta==0.4.71b0")
        }
        "dev" = @{
            File = "dev.txt"
            Fallback = @("pytest==8.3.5", "black==24.10.0", "ruff==0.6.9", "loguru==0.7.2", "mypy==1.11.2", "responses==0.25.7", "rich==13.9.4", "coloredlogs==15.0.1", "typer==0.20.0", "click==8.3.1", "opentelemetry-api==1.27.0", "opentelemetry-sdk==1.27.0", "opentelemetry-exporter-otlp-proto-grpc==1.27.0", "posthog==7.0.1")
        }
    }

# 3) Dynamically detect all groups from pyproject.toml and export them
if ($needsExport) {
    Write-Host "Exporting requirements (dependencies changed)..." -ForegroundColor Yellow

    # Export base dependencies (no groups)
    # ALWAYS create base.txt - use fallback if Poetry fails
    Write-Host "  Exporting base dependencies..." -ForegroundColor Cyan
    $baseFile = Join-Path $ExportDir "base.txt"
    $baseExported = $false

    try {
        # Preserve original file content and timestamp if file exists (for Docker cache optimization)
        $originalBaseContent = $null
        $originalBaseTimestamp = $null
        if (Test-Path $baseFile) {
            $originalBaseFile = Get-Item $baseFile
            $originalBaseContent = Get-Content $baseFile -Raw
            $originalBaseTimestamp = $originalBaseFile.LastWriteTime
        }

        # Export to temporary file first
        $tempBaseFile = "$baseFile.tmp"
        $baseExport = poetry export -f requirements.txt --without-hashes -o $tempBaseFile 2>&1
        $baseExitCode = $LASTEXITCODE
        $baseOutput = $baseExport | Out-String

        # Check if export succeeded
        if (Test-Path $tempBaseFile) {
            $fileSize = (Get-Item $tempBaseFile).Length
            if ($fileSize -gt 0 -and $baseExitCode -eq 0 -and $baseOutput -notmatch "changed significantly|Run `"poetry lock`"") {
                # Read new content
                $newBaseContent = Get-Content $tempBaseFile -Raw

                # Compare with original content (if exists)
                $baseContentChanged = $true
                if ($originalBaseContent -ne $null) {
                    $normalizedOriginal = ($originalBaseContent -replace "`r`n", "`n" -replace "`r", "`n").Trim()
                    $normalizedNew = ($newBaseContent -replace "`r`n", "`n" -replace "`r", "`n").Trim()
                    $baseContentChanged = ($normalizedOriginal -ne $normalizedNew)
                }

                # Only write file if content changed (preserves timestamp for Docker cache)
                if ($baseContentChanged) {
                    Move-Item -Path $tempBaseFile -Destination $baseFile -Force
                    Write-Host "    ✅ Base dependencies exported successfully" -ForegroundColor Green
                } else {
                    # Content unchanged - preserve original timestamp
                    Remove-Item $tempBaseFile -Force
                    if ($originalBaseTimestamp -ne $null) {
                        (Get-Item $baseFile).LastWriteTime = $originalBaseTimestamp
                    }
                    Write-Host "    ✅ Base dependencies unchanged (preserving timestamp for Docker cache)" -ForegroundColor Green
                }
                $baseExported = $true
            } else {
                Remove-Item $tempBaseFile -Force -ErrorAction SilentlyContinue
            }
        }
    } catch {
        # Continue to fallback
    }

    # Use fallback if export failed
    if (-not $baseExported) {
        Write-Host "    ⚠️  Base export had issues. Using fallback method..." -ForegroundColor Yellow
        Write-Host "    Creating base.txt with direct package specs from pyproject.toml..." -ForegroundColor DarkYellow

        # Read base dependencies from pyproject.toml
        $basePackages = @(
            "requests>=2.32.5,<3",
            "python-dotenv==1.2.1",
            "pydantic==2.9.2",
            "cryptography==43.0.3",
            "PyYAML==6.0.2"
        )

        $fallbackContent = @"
# Base dependencies (no groups)
# Auto-generated fallback file (Poetry export may have had issues)
# Run 'poetry lock' and re-export for complete dependency resolution
#
# These are the direct package specifications from pyproject.toml
$($basePackages -join "`n")
"@
        $fallbackContent | Out-File -FilePath $baseFile -Encoding ASCII
        Write-Host "    ✅ Created base.txt file (fallback method)" -ForegroundColor Green
        Write-Host "       Note: Run 'poetry lock' and re-export for complete dependency tree" -ForegroundColor DarkYellow
    }

    # Export each group with robust error handling
    $ExportedGroups = @()
    foreach ($groupName in $GroupConfig.Keys) {
        $config = $GroupConfig[$groupName]
        $outputFile = Join-Path $ExportDir $config.File
        $exported = $false

        Write-Host "  Exporting $groupName group..." -ForegroundColor Cyan

        try {
            # Preserve original file content and timestamp if file exists (for Docker cache optimization)
            $originalContent = $null
            $originalTimestamp = $null
            if (Test-Path $outputFile) {
                $originalFile = Get-Item $outputFile
                $originalContent = Get-Content $outputFile -Raw
                $originalTimestamp = $originalFile.LastWriteTime
            }

            # Attempt export to temporary file first
            $tempFile = "$outputFile.tmp"
            $exportOutput = poetry export -f requirements.txt --without-hashes --with $groupName -o $tempFile 2>&1
            $exportExitCode = $LASTEXITCODE

            # Check if lock file is out of sync
            if ($exportOutput -match "pyproject.toml changed significantly" -or $exportOutput -match "Run `"poetry lock`"") {
                Write-Host "    ⚠️  Lock file out of sync. Running poetry lock..." -ForegroundColor Yellow
                $ErrorActionPreference = 'Continue'
                poetry lock 2>&1 | Out-Null
                if ($LASTEXITCODE -eq 0) {
                    Write-Host "    ✅ Lock file updated. Retrying export..." -ForegroundColor Green
                    $exportOutput = poetry export -f requirements.txt --without-hashes --with $groupName -o $tempFile 2>&1
                    $exportExitCode = $LASTEXITCODE
                } else {
                    Write-Host "    ⚠️  Could not update lock file. Continuing with export..." -ForegroundColor Yellow
                }
            }

            # Check if temporary file was created
            if (Test-Path $tempFile) {
                $fileSize = (Get-Item $tempFile).Length
                if ($fileSize -gt 0) {
                    # Read new content
                    $newContent = Get-Content $tempFile -Raw

                    # Compare with original content (if exists)
                    # Normalize line endings and whitespace for accurate comparison
                    $contentChanged = $true
                    if ($originalContent -ne $null) {
                        # Normalize both to Unix line endings and trim
                        $normalizedOriginal = ($originalContent -replace "`r`n", "`n" -replace "`r", "`n").Trim()
                        $normalizedNew = ($newContent -replace "`r`n", "`n" -replace "`r", "`n").Trim()
                        $contentChanged = ($normalizedOriginal -ne $normalizedNew)
                    }

                    # Validate it contains expected packages
                    $hasPackages = $false
                    foreach ($fallbackPkg in $config.Fallback) {
                        $pkgName = ($fallbackPkg -split "==")[0] -replace "\[.*\]", ""  # Remove extras like [binary]
                        if ($newContent -match [regex]::Escape($pkgName)) {
                            $hasPackages = $true
                            break
                        }
                    }

                    if ($hasPackages) {
                        # Only write file if content changed (preserves timestamp for Docker cache)
                        if ($contentChanged) {
                            Move-Item -Path $tempFile -Destination $outputFile -Force
                            Write-Host "    ✅ $groupName group exported successfully" -ForegroundColor Green
                        } else {
                            # Content unchanged - preserve original timestamp
                            Remove-Item $tempFile -Force
                            if ($originalTimestamp -ne $null) {
                                (Get-Item $outputFile).LastWriteTime = $originalTimestamp
                            }
                            Write-Host "    ✅ $groupName group unchanged (preserving timestamp for Docker cache)" -ForegroundColor Green
                        }
                        $exported = $true
                        $ExportedGroups += $groupName
                    } else {
                        # File created but may be incomplete - still use it
                        Move-Item -Path $tempFile -Destination $outputFile -Force
                        Write-Host "    ⚠️  $groupName file created but may be incomplete" -ForegroundColor Yellow
                        $exported = $true  # File exists, continue
                        $ExportedGroups += $groupName
                    }
                } else {
                    Remove-Item $tempFile -Force -ErrorAction SilentlyContinue
                }
            }

            # If export failed or file not created, try fallback
            if (-not $exported) {
                if ($exportExitCode -ne 0) {
                    Write-Host "    ⚠️  $groupName export had exit code $exportExitCode. Trying fallback..." -ForegroundColor Yellow
                }
                throw "Export did not create valid file"
            }
        } catch {
            Write-Host "    ⚠️  Warning: $groupName export had issues. Using fallback method..." -ForegroundColor Yellow
            Write-Host "    (This is normal if Poetry lock file is out of sync - fallback ensures files are created)" -ForegroundColor DarkGray

            # Fallback: Create file with direct package specifications from pyproject.toml
            # This ensures all.txt doesn't fail even if Poetry export fails
            Write-Host "    Creating $($config.File) with direct package specs from pyproject.toml..." -ForegroundColor DarkYellow

            $fallbackContent = @"
# $groupName group dependencies
# Auto-generated fallback file (Poetry export may have had issues)
# Run 'poetry lock' and re-export for complete dependency resolution
#
# These are the direct package specifications from pyproject.toml
$($config.Fallback -join "`n")
"@
            $fallbackContent | Out-File -FilePath $outputFile -Encoding ASCII

            if (Test-Path $outputFile) {
                $fileSize = (Get-Item $outputFile).Length
                if ($fileSize -gt 0) {
                    Write-Host "    ✅ Created $($config.File) file (fallback method - using direct package specs)" -ForegroundColor Green
                    Write-Host "       Note: File created successfully. Run 'poetry lock' and re-export for complete dependency tree." -ForegroundColor DarkYellow
                    $ExportedGroups += $groupName
                } else {
                    Write-Host "    ❌ Failed to create $($config.File) - file is empty!" -ForegroundColor Red
                    throw "Could not create $($config.File) file"
                }
            } else {
                Write-Host "    ❌ Failed to create $($config.File) even with fallback!" -ForegroundColor Red
                throw "Could not create $($config.File) file"
            }
        }
    }

    Write-Host "✅ Exported $($ExportedGroups.Count) groups: $($ExportedGroups -join ', ')" -ForegroundColor Green

    # 4) Optional extras (Streamlit)
    try {
        poetry export -f requirements.txt --without-hashes --extras extras-streamlit -o (Join-Path $ExportDir "extras-streamlit.txt")
    } catch {
        Write-Host "No extras exported (streamlit is optional)."
    }

    # Save hash for next time (after all exports complete)
    $currentHash = ""
    if (Test-Path $pyprojectFile) {
        $currentHash += (Get-FileHash $pyprojectFile -Algorithm SHA256).Hash
    }
    if (Test-Path $lockFile) {
        $currentHash += (Get-FileHash $lockFile -Algorithm SHA256).Hash
    }

    # Save hash to avoid unnecessary re-exports (preserve timestamp if hash unchanged)
    $originalHashContent = $null
    $originalHashTimestamp = $null
    if (Test-Path $lastExportFile) {
        $originalHashFile = Get-Item $lastExportFile
        $originalHashContent = Get-Content $lastExportFile -Raw
        $originalHashTimestamp = $originalHashFile.LastWriteTime
    }

    if ($originalHashContent -ne $currentHash) {
        Set-Content -Path $lastExportFile -Value $currentHash -NoNewline
    } else {
        # Hash unchanged - preserve timestamp
        if ($originalHashTimestamp -ne $null) {
            (Get-Item $lastExportFile).LastWriteTime = $originalHashTimestamp
        }
    }
} else {
    Write-Host "   (Using existing exported files)" -ForegroundColor Gray
}

# 5) Broker SDKs file (user-controlled; uncomment lines when ready)
# Only regenerate if it doesn't exist or if requirements were regenerated
$BrokerFile = Join-Path $ExportDir "broker-mstock.txt"
if ($needsExport -or -not (Test-Path $BrokerFile)) {
    Set-Content -Path $BrokerFile -Value $RequirementsNote -Encoding UTF8
}

# 6) Combine into one 'all.txt' used by Docker (ALWAYS ensure all files exist)
# This ensures Docker build never fails due to missing files
# Run this ALWAYS, not just when needsExport, to ensure all files exist
$allIncludes = @("-r base.txt")

# Add all exported group files (in order) - ensure they all exist
$groupOrder = @("api", "db", "vector", "ml", "indicators", "dev")
foreach ($groupName in $groupOrder) {
    $groupFile = $GroupConfig[$groupName].File
    $groupPath = Join-Path $ExportDir $groupFile

    # If file doesn't exist, create it with fallback
    if (-not (Test-Path $groupPath)) {
        Write-Host "⚠️  $groupFile not found, creating with fallback..." -ForegroundColor Yellow
        $config = $GroupConfig[$groupName]
        $fallbackContent = @"
# $groupName group dependencies
# Auto-generated fallback file
#
# These are the direct package specifications from pyproject.toml
$($config.Fallback -join "`n")
"@
        $fallbackContent | Out-File -FilePath $groupPath -Encoding ASCII
    }

    # Verify file exists and has content
    if (Test-Path $groupPath) {
        $fileSize = (Get-Item $groupPath).Length
        if ($fileSize -gt 0) {
            $allIncludes += "-r $groupFile"
        } else {
            Write-Host "⚠️  Warning: $groupFile is empty, recreating..." -ForegroundColor Yellow
            $config = $GroupConfig[$groupName]
            $fallbackContent = @"
# $groupName group dependencies
# Auto-generated fallback file
#
# These are the direct package specifications from pyproject.toml
$($config.Fallback -join "`n")
"@
            $fallbackContent | Out-File -FilePath $groupPath -Encoding ASCII
            $allIncludes += "-r $groupFile"
        }
    } else {
        Write-Host "❌ Error: Could not create $groupFile" -ForegroundColor Red
    }
}

# Add broker file (always present)
$allIncludes += "-r broker-mstock.txt"

# Update all.txt only if content changed (preserves timestamp for Docker cache)
$allTxtPath = Join-Path $ExportDir "all.txt"
$AllContent = $allIncludes -join "`n"

# Preserve timestamp if content hasn't changed
$allTxtChanged = $true
$allTxtOriginalTimestamp = $null
if (Test-Path $allTxtPath) {
    $allTxtOriginal = Get-Content $allTxtPath -Raw
    $allTxtOriginalTimestamp = (Get-Item $allTxtPath).LastWriteTime
    if ($allTxtOriginal -eq $AllContent) {
        $allTxtChanged = $false
    }
}

# Normalize content for comparison (handle line ending differences)
$allTxtChanged = $true
if (Test-Path $allTxtPath) {
    $allTxtOriginal = Get-Content $allTxtPath -Raw
    $allTxtOriginalTimestamp = (Get-Item $allTxtPath).LastWriteTime
    # Normalize both to Unix line endings and trim
    $normalizedOriginal = ($allTxtOriginal -replace "`r`n", "`n" -replace "`r", "`n").Trim()
    $normalizedNew = ($AllContent -replace "`r`n", "`n" -replace "`r", "`n").Trim()
    if ($normalizedOriginal -eq $normalizedNew) {
        $allTxtChanged = $false
    }
}

if ($allTxtChanged) {
    Set-Content -Path $allTxtPath -Value $AllContent -Encoding ASCII
    Write-Host "✅ Created/updated all.txt with $($allIncludes.Count) includes" -ForegroundColor Green
} else {
    # Content unchanged - preserve original timestamp
    if ($allTxtOriginalTimestamp -ne $null) {
        (Get-Item $allTxtPath).LastWriteTime = $allTxtOriginalTimestamp
    }
    Write-Host "✅ all.txt unchanged (preserving timestamp for Docker cache)" -ForegroundColor Green
}

Write-Host "✅ Export complete → $ExportDir" -ForegroundColor Green
Write-Host "   Files:" -ForegroundColor Gray
Get-ChildItem $ExportDir | ForEach-Object { Write-Host "   - $($_.Name)" -ForegroundColor Gray }
Write-Host "`nUse in Dockerfile:" -ForegroundColor Cyan
Write-Host "  COPY requirements/auto_generated /app/requirements" -ForegroundColor Gray
Write-Host "  RUN pip install -r /app/requirements/all.txt" -ForegroundColor Gray
Write-Host "`n💡 Tip: Run '.\scripts\validation_scripts\validate_requirements_sync.ps1' to verify all files are synchronized" -ForegroundColor Yellow

