Target amd64-unicode
Unicode true
!include MUI2.nsh
!include FileFunc.nsh
Name "Afterglow"
OutFile "..\build\Afterglow-Setup.exe"
InstallDir "$LOCALAPPDATA\Programs\Afterglow"
InstallDirRegKey HKCU "Software\Afterglow" "Folder"
RequestExecutionLevel user
SetCompressor /SOLID lzma
SetCompressorDictSize 64
ManifestDPIAware true
VIProductVersion 1.0.2.0
VIAddVersionKey ProductName "Afterglow"
VIAddVersionKey FileDescription "Afterglow setup"
VIAddVersionKey FileVersion "1.0.2"
VIAddVersionKey LegalCopyright ""
!define MUI_ICON "..\build\app.ico"
!define MUI_UNICON "..\build\app.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "..\build\side.bmp"
!define MUI_WELCOMEPAGE_TITLE "Install Afterglow"
!define MUI_WELCOMEPAGE_TEXT "A video and music player that takes its light from the film you are watching.$\r$\n$\r$\nIt installs for you only and does not need administrator rights."
!define MUI_FINISHPAGE_TITLE "Afterglow is ready"
!define MUI_FINISHPAGE_TEXT "To open films in Afterglow by default, right-click a video, choose Open with, pick Afterglow and select Always."
!define MUI_FINISHPAGE_RUN "$INSTDIR\Afterglow.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Open Afterglow"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!define UN "Software\Microsoft\Windows\CurrentVersion\Uninstall\Afterglow"
!macro Ext e
  WriteRegStr HKCU "Software\Afterglow\Capabilities\FileAssociations" ".${e}" "Afterglow.Media"
  WriteRegStr HKCU "Software\Classes\.${e}\OpenWithProgids" "Afterglow.Media" ""
  WriteRegStr HKCU "Software\Classes\Applications\Afterglow.exe\SupportedTypes" ".${e}" ""
!macroend
!macro UnExt e
  DeleteRegValue HKCU "Software\Classes\.${e}\OpenWithProgids" "Afterglow.Media"
!macroend
!macro All m
  !insertmacro ${m} mkv
  !insertmacro ${m} mp4
  !insertmacro ${m} m4v
  !insertmacro ${m} mov
  !insertmacro ${m} avi
  !insertmacro ${m} webm
  !insertmacro ${m} wmv
  !insertmacro ${m} flv
  !insertmacro ${m} ts
  !insertmacro ${m} m2ts
  !insertmacro ${m} mts
  !insertmacro ${m} mpg
  !insertmacro ${m} mpeg
  !insertmacro ${m} vob
  !insertmacro ${m} ogv
  !insertmacro ${m} 3gp
  !insertmacro ${m} mp3
  !insertmacro ${m} flac
  !insertmacro ${m} wav
  !insertmacro ${m} m4a
  !insertmacro ${m} aac
  !insertmacro ${m} ogg
  !insertmacro ${m} opus
  !insertmacro ${m} wma
  !insertmacro ${m} mka
!macroend
!macro Free un
Function ${un}Free
  again:
  IfFileExists "$INSTDIR\Afterglow.exe" 0 ok
  ClearErrors
  Delete "$INSTDIR\Afterglow.exe"
  IfErrors 0 ok
  MessageBox MB_RETRYCANCEL|MB_ICONINFORMATION "Afterglow is open. Close it, then choose Retry." /SD IDCANCEL IDRETRY again
  Abort
  ok:
FunctionEnd
!macroend
!insertmacro Free ""
!insertmacro Free "un."
Section
  Call Free
  RMDir /r "$INSTDIR\app"
  RMDir /r "$INSTDIR\runtime"
  SetOutPath "$INSTDIR"
  File /r "..\build\Afterglow\*.*"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\Afterglow.lnk" "$INSTDIR\Afterglow.exe"
  CreateShortcut "$DESKTOP\Afterglow.lnk" "$INSTDIR\Afterglow.exe"
  WriteRegStr HKCU "Software\Afterglow" "Folder" "$INSTDIR"
  WriteRegStr HKCU "Software\Classes\Afterglow.Media" "" "Media file"
  WriteRegStr HKCU "Software\Classes\Afterglow.Media\DefaultIcon" "" "$INSTDIR\Afterglow.exe,0"
  WriteRegStr HKCU "Software\Classes\Afterglow.Media\shell\open\command" "" '"$INSTDIR\Afterglow.exe" "%1"'
  WriteRegStr HKCU "Software\Classes\Applications\Afterglow.exe" "FriendlyAppName" "Afterglow"
  WriteRegStr HKCU "Software\Classes\Applications\Afterglow.exe\shell\open\command" "" '"$INSTDIR\Afterglow.exe" "%1"'
  WriteRegStr HKCU "Software\Afterglow\Capabilities" "ApplicationName" "Afterglow"
  WriteRegStr HKCU "Software\Afterglow\Capabilities" "ApplicationDescription" "Video and music player"
  WriteRegStr HKCU "Software\RegisteredApplications" "Afterglow" "Software\Afterglow\Capabilities"
  !insertmacro All Ext
  WriteRegStr HKCU "${UN}" "DisplayName" "Afterglow"
  WriteRegStr HKCU "${UN}" "DisplayIcon" "$INSTDIR\Afterglow.exe"
  WriteRegStr HKCU "${UN}" "DisplayVersion" "1.0.2"
  WriteRegStr HKCU "${UN}" "Publisher" "Afterglow"
  WriteRegStr HKCU "${UN}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  WriteRegDWORD HKCU "${UN}" "EstimatedSize" $0
  System::Call 'shell32::SHChangeNotify(i 0x08000000, i 0, p 0, p 0)'
SectionEnd
Section Uninstall
  Call un.Free
  RMDir /r "$INSTDIR\app"
  RMDir /r "$INSTDIR\runtime"
  Delete "$INSTDIR\LICENSES.txt"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  RMDir /r "$LOCALAPPDATA\Afterglow"
  Delete "$SMPROGRAMS\Afterglow.lnk"
  Delete "$DESKTOP\Afterglow.lnk"
  !insertmacro All UnExt
  DeleteRegKey HKCU "Software\Classes\Afterglow.Media"
  DeleteRegKey HKCU "Software\Classes\Applications\Afterglow.exe"
  DeleteRegValue HKCU "Software\RegisteredApplications" "Afterglow"
  DeleteRegKey HKCU "Software\Afterglow"
  DeleteRegKey HKCU "${UN}"
  System::Call 'shell32::SHChangeNotify(i 0x08000000, i 0, p 0, p 0)'
SectionEnd
