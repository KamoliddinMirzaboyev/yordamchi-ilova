# Builds Koma Asist for Windows (run in PowerShell on a Windows 10/11 x64 machine).
# Needs: Flutter (stable), Visual Studio 2022 with "Desktop development with C++", and Rust
# (rustup, the x86_64-pc-windows-msvc toolchain). The models must already be in app/assets
# (scripts/fetch_models.sh and scripts/fetch_tts.sh, run once from Git Bash or WSL).
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

# 1. TinyASR (speech recognition) as a DLL next to yordamchi.exe.
Push-Location "$root\native\third_party\tinyasr"
cargo rustc --release --features c-api --crate-type cdylib
Pop-Location
New-Item -ItemType Directory -Force "$root\native\build\windows" | Out-Null
Copy-Item "$root\native\third_party\tinyasr\target\release\tinyasr.dll" "$root\native\build\windows\" -Force

# 2. The app.
Push-Location "$root\app"
flutter pub get
flutter build windows --release
Pop-Location
Write-Host "Done: app\build\windows\x64\runner\Release\yordamchi.exe"
