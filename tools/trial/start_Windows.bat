@echo off
rem CamtrapDP Studio trial: start the local server and open the browser.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server.ps1"
