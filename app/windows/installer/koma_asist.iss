; Inno Setup script: packs the Release folder into one KomaAsist-Setup.exe.
; Build:  iscc app\windows\installer\koma_asist.iss   (after scripts\build_windows.ps1)
#define AppName "Koma Asist"
#define AppExe "yordamchi.exe"
#define Release "..\..\build\windows\x64\runner\Release"

[Setup]
AppId={{6B2A4C52-6E0B-4F0B-9A55-7A3E0D9B1C11}
AppName={#AppName}
AppVersion=0.1.2
DefaultDirName={localappdata}\KomaAsist
DefaultGroupName={#AppName}
PrivilegesRequired=lowest
OutputDir=..\..\build\windows
OutputBaseFilename=KomaAsist-Setup
Compression=lzma2
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\{#AppExe}

[Tasks]
Name: autostart; Description: "Kompyuter yoqilganda o'zi ishga tushsin (orqa fonda «Hey Jimi» ni tinglaydi)"
Name: desktopicon; Description: "Ish stolida yorliq"; Flags: unchecked

[Files]
Source: "{#Release}\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{userdesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "KomaAsist"; ValueData: """{app}\{#AppExe}"" --background"; Tasks: autostart; Flags: uninsdeletevalue

[Run]
Filename: "{app}\{#AppExe}"; Description: "Koma Asist ni ishga tushirish"; Flags: nowait postinstall skipifsilent
