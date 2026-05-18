@echo off
REM Helper script to create data.db using sqlite3 CLI if available
REM Usage: double-click or run from project folder in cmd/powershell

if not exist migrate.sql (
  echo migrate.sql not found. Make sure migrate.sql is in the project root.
  pause
  exit /b 1
)

sqlite3 data.db < migrate.sql
if %errorlevel% neq 0 (
  echo Failed to run sqlite3. Ensure sqlite3 is installed and on PATH.
) else (
  echo data.db created successfully.
)
pause
