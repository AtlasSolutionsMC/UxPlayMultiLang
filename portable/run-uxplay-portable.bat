@echo off
setlocal

set "ROOT=%~dp0"
set "BUILD=%ROOT%build"
set "PATH=%BUILD%;%PATH%"
set "GST_PLUGIN_PATH_1_0=%BUILD%\lib\gstreamer-1.0"
set "GST_PLUGIN_SYSTEM_PATH_1_0=%BUILD%\lib\gstreamer-1.0"
if exist "%BUILD%\libexec\gstreamer-1.0\gst-plugin-scanner.exe" set "GST_PLUGIN_SCANNER=%BUILD%\libexec\gstreamer-1.0\gst-plugin-scanner.exe"
if not defined UXPLAYRC set "UXPLAYRC=%ROOT%config.txt"

if not exist "%BUILD%\uxplay.exe" (
  echo uxplay.exe not found at "%BUILD%\uxplay.exe"
  exit /b 1
)

if /i "%~1"=="--check-update" (
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%check-update.ps1" -Manual
  exit /b
)

if "%~1"=="" if exist "%ROOT%installed-version.txt" (
  echo [Startup] Checking update schedule...
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%check-update.ps1"
  if errorlevel 20 if not errorlevel 21 exit /b 0
)

echo [Startup] Loading UxPlay and bundled libraries...
"%BUILD%\uxplay.exe" %*
