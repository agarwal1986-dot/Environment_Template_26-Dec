@echo off
REM ============================================================================
REM Driver Script Wrapper: One-Click Setup for Agentic mStock Trading Platform
REM Windows Batch File - PowerShell Execution Policy Bypass Wrapper
REM ============================================================================
REM PURPOSE:
REM   This batch file acts as a wrapper for driver.ps1 to bypass PowerShell's
REM   execution policy restrictions. It allows users to run the setup script
REM   without manually changing PowerShell security settings.
REM
REM USAGE:
REM   driver.bat [options]
REM
REM OPTIONS:
REM   -DryRun, -Test      Run in test/dry-run mode (validates but makes no changes)
REM   -SkipDocker          Skip Docker operations (useful for testing)
REM   -Help               Display help information
REM
REM HOW IT WORKS:
REM   1. Changes to project root directory
REM   2. Executes driver.ps1 with -ExecutionPolicy Bypass flag
REM   3. Passes all command-line arguments to the PowerShell script
REM
REM WHY THIS EXISTS:
REM   PowerShell's execution policy may prevent running unsigned scripts.
REM   This wrapper uses -ExecutionPolicy Bypass to allow script execution
REM   without requiring users to modify system-wide PowerShell settings.
REM
REM RECOMMENDED USAGE:
REM   Use this file instead of running driver.ps1 directly for the easiest
REM   setup experience on Windows.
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

REM Exit with the same exit code as PowerShell
set EXIT_CODE=%ERRORLEVEL%
endlocal
exit /b %EXIT_CODE%
