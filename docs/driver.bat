@echo off
REM ============================================================================
REM Wrapper script for driver.ps1 - Bypasses PowerShell execution policy
REM ============================================================================
REM This batch file runs the PowerShell script with execution policy bypass
REM Usage: driver.bat [options]
REM Options: -DryRun, -Test, -SkipDocker, -Help
REM ============================================================================

setlocal

REM Get the directory where this batch file is located
set "SCRIPT_DIR=%~dp0"
set "ROOT_DIR=%SCRIPT_DIR%.."

REM Change to project root
cd /d "%ROOT_DIR%"

REM Run PowerShell script with execution policy bypass
REM %* passes all arguments to PowerShell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%driver.ps1" %*

endlocal
