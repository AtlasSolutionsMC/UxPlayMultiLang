!define APP_NAME "UxPlay"
!define APP_ID "UxPlay-MultiLang"
!ifndef APP_VERSION
  !define APP_VERSION "1.74.1"
!endif
!ifndef RELEASE_REPO
  !define RELEASE_REPO "AtlasSolutionsMC/UxPlayMultiLang"
!endif
!define APP_PUBLISHER "AtlasSolutionsMC"
!define APP_EXE "run-uxplay-portable.bat"
!define APP_DIR "..\portable"
!define APP_ICON "..\portable\uxplay-icon.ico"
!define APP_SHORTCUT "UxPlay (Rust mDNS)"
!define FIREWALL_PREFIX "UxPlay MultiLang Portable"
!define OUT_FILE "..\dist\UxPlay-${APP_VERSION}-Rust-mDNS-Setup.exe"

!include "MUI2.nsh"

Unicode True
SetCompressor /SOLID lzma
Name "${APP_NAME} ${APP_VERSION}"
OutFile "${OUT_FILE}"
Icon "${APP_ICON}"
UninstallIcon "${APP_ICON}"
InstallDir "$PROGRAMFILES64\UxPlay-MultiLang"
InstallDirRegKey HKCU "Software\${APP_ID}" "InstallDir"
RequestExecutionLevel admin

!ifndef APP_FILE_VERSION
  !define APP_FILE_VERSION "1.74.1.0"
!endif
VIProductVersion "${APP_FILE_VERSION}"
VIAddVersionKey "ProductName" "${APP_NAME}"
VIAddVersionKey "ProductVersion" "${APP_VERSION}"
VIAddVersionKey "CompanyName" "${APP_PUBLISHER}"
VIAddVersionKey "FileDescription" "${APP_NAME} ${APP_VERSION} Installer"
VIAddVersionKey "FileVersion" "${APP_VERSION}"
VIAddVersionKey "LegalCopyright" "See LICENSE for copyright and license notices"

!define MUI_ICON "${APP_ICON}"
!define MUI_UNICON "${APP_ICON}"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Install ${APP_NAME} ${APP_VERSION}"
!define MUI_WELCOMEPAGE_TEXT "${APP_NAME} turns this Windows PC into an AirPlay receiver.$\r$\n$\r$\nSetup will install ${APP_NAME}, create shortcuts, and configure Windows Firewall for AirPlay traffic."
!define MUI_DIRECTORYPAGE_TEXT_TOP "Choose where ${APP_NAME} should be installed."
!define MUI_INSTFILESPAGE_FINISHHEADER_TEXT "${APP_NAME} is being installed"
!define MUI_INSTFILESPAGE_FINISHHEADER_SUBTEXT "Copying files, creating shortcuts, and updating firewall rules."
!define MUI_FINISHPAGE_TITLE "${APP_NAME} is ready"
!define MUI_FINISHPAGE_TEXT "${APP_NAME} has been installed successfully.$\r$\n$\r$\nUse the desktop or Start Menu shortcut to launch it."
!define MUI_FINISHPAGE_RUN "$INSTDIR\${APP_EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Launch ${APP_NAME}"
!define MUI_FINISHPAGE_LINK "Open install folder"
!define MUI_FINISHPAGE_LINK_LOCATION "$INSTDIR"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "English"

Section "Install"
  SetOutPath "$INSTDIR"
  File /r /x registry.bin /x config.txt /x installed-version.txt /x release-repo.txt "${APP_DIR}\*"
  SetOverwrite off
  File "${APP_DIR}\config.txt"
  SetOverwrite on
  FileOpen $0 "$INSTDIR\installed-version.txt" w
  FileWrite $0 "${APP_VERSION}"
  FileClose $0
  !ifdef RELEASE_REPO
    FileOpen $0 "$INSTDIR\release-repo.txt" w
    FileWrite $0 "${RELEASE_REPO}"
    FileClose $0
  !endif

  WriteRegStr HKCU "Software\${APP_ID}" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APP_ID}" "DisplayName" "${APP_NAME} ${APP_VERSION}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APP_ID}" "Publisher" "${APP_PUBLISHER}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APP_ID}" "UninstallString" "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APP_ID}" "InstallLocation" "$INSTDIR"
  WriteUninstaller "$INSTDIR\Uninstall.exe"

  CreateDirectory "$SMPROGRAMS\${APP_SHORTCUT}"
  CreateShortcut "$SMPROGRAMS\${APP_SHORTCUT}\${APP_SHORTCUT}.lnk" "$INSTDIR\run-uxplay-portable.bat" "" "$INSTDIR\uxplay-icon.ico"
  CreateShortcut "$SMPROGRAMS\${APP_SHORTCUT}\Setup Firewall.lnk" "$INSTDIR\setup-firewall.bat" "" "$INSTDIR\uxplay-icon.ico"
  CreateShortcut "$DESKTOP\${APP_SHORTCUT}.lnk" "$INSTDIR\run-uxplay-portable.bat" "" "$INSTDIR\uxplay-icon.ico"

  nsExec::ExecToLog '"$SYSDIR\netsh.exe" advfirewall firewall delete rule name="${FIREWALL_PREFIX} TCP"'
  nsExec::ExecToLog '"$SYSDIR\netsh.exe" advfirewall firewall delete rule name="${FIREWALL_PREFIX} UDP"'
  nsExec::ExecToLog '"$SYSDIR\netsh.exe" advfirewall firewall add rule name="${FIREWALL_PREFIX} TCP" dir=in action=allow program="$INSTDIR\build\uxplay.exe" enable=yes profile=any protocol=TCP'
  nsExec::ExecToLog '"$SYSDIR\netsh.exe" advfirewall firewall add rule name="${FIREWALL_PREFIX} UDP" dir=in action=allow program="$INSTDIR\build\uxplay.exe" enable=yes profile=any protocol=UDP'

SectionEnd

Section "Uninstall"
  Delete "$DESKTOP\${APP_SHORTCUT}.lnk"
  Delete "$SMPROGRAMS\${APP_SHORTCUT}\${APP_SHORTCUT}.lnk"
  Delete "$SMPROGRAMS\${APP_SHORTCUT}\Setup Firewall.lnk"
  RMDir "$SMPROGRAMS\${APP_SHORTCUT}"

  nsExec::ExecToLog '"$SYSDIR\netsh.exe" advfirewall firewall delete rule name="${FIREWALL_PREFIX} TCP"'
  nsExec::ExecToLog '"$SYSDIR\netsh.exe" advfirewall firewall delete rule name="${FIREWALL_PREFIX} UDP"'

  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APP_ID}"
  DeleteRegKey HKCU "Software\${APP_ID}"
  RMDir /r "$INSTDIR"
SectionEnd
