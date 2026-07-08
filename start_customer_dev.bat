@echo off
setlocal

set "ROOT=%~dp0"
set "FRONTEND=%ROOT%Frontend\Turf\turf-website"
set "BACKEND=%ROOT%Backend\customer_service"

start "React Dev Server" /b cmd /c "cd /d "%FRONTEND%" & npm start"

set "USE_REACT_DEV_SERVER=true"
set "REACT_DEV_SERVER_URL=http://localhost:3000"

cd /d "%BACKEND%"
python customer_app.py
