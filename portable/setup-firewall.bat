@echo off
setlocal

set "ROOT=%~dp0"
set "EXE=%ROOT%build\uxplay.exe"

if not exist "%EXE%" (
  echo uxplay.exe not found at "%EXE%"
  exit /b 1
)

net session >nul 2>&1
if not "%errorlevel%"=="0" (
  echo Run this file as Administrator.
  exit /b 1
)

netsh advfirewall firewall delete rule name="UxPlay MultiLang Portable TCP" >nul 2>&1
netsh advfirewall firewall delete rule name="UxPlay MultiLang Portable UDP" >nul 2>&1

netsh advfirewall firewall add rule name="UxPlay MultiLang Portable TCP" dir=in action=allow program="%EXE%" enable=yes profile=any protocol=TCP
netsh advfirewall firewall add rule name="UxPlay MultiLang Portable UDP" dir=in action=allow program="%EXE%" enable=yes profile=any protocol=UDP

echo Firewall rules added for:
echo %EXE%
