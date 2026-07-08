@echo off
REM PlayIndia - Build & Deploy Script for Windows
REM This script builds the React app and prepares for production

setlocal enabledelayedexpansion

echo.
echo ====================================
echo PlayIndia - Production Build Script
echo ====================================
echo.

REM Set paths
set "BACKEND_DIR=%CD%\Backend"
set "FRONTEND_DIR=%CD%\Frontend\Turf\turf-website"

echo [1] Checking directories...
if not exist "%FRONTEND_DIR%" (
    echo ERROR: Frontend directory not found: %FRONTEND_DIR%
    pause
    exit /b 1
)

if not exist "%BACKEND_DIR%" (
    echo ERROR: Backend directory not found: %BACKEND_DIR%
    pause
    exit /b 1
)

echo [OK] Directories found

echo.
echo [2] Checking Node.js installation...
where /q node
if errorlevel 1 (
    echo ERROR: Node.js is not installed
    echo Please install Node.js from https://nodejs.org/
    pause
    exit /b 1
)
echo [OK] Node.js found: 
node --version

echo.
echo [3] Navigate to Frontend...
cd /d "%FRONTEND_DIR%"

echo.
echo [4] Installing dependencies (this may take a few minutes)...
call npm install
if errorlevel 1 (
    echo ERROR: npm install failed
    pause
    exit /b 1
)
echo [OK] Dependencies installed

echo.
echo [5] Building React app for production...
call npm run build
if errorlevel 1 (
    echo ERROR: Build failed
    pause
    exit /b 1
)
echo [OK] Build completed

echo.
echo [6] Verifying build output...
if not exist "%FRONTEND_DIR%\build\index.html" (
    echo ERROR: Build output not found
    pause
    exit /b 1
)
echo [OK] Build verified

echo.
echo ====================================
echo Build Successful!
echo ====================================
echo.
echo Next Steps:
echo 1. Update .env files in Backend/customer_service and Backend/superadmin_service if needed
echo 2. Start the servers:
echo    cd Backend\customer_service
echo    python customer_app.py
echo    cd ..\superadmin_service
echo    python superadmin_app.py
echo.
echo 3. Access the app:
echo    Customer:  http://localhost:5001
echo    Admin:     http://localhost:5002/admin/
echo.
pause
