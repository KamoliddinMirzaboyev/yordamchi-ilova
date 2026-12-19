# Koma Asist

Offline Uzbek voice assistant for drivers (Flutter, Android).

Layout: `app/` (UI), `packages/{nlu,asr,llm,voice,actions}` (pub workspace), `native/` (Rust FFI, step 3).

```bash
flutter pub get
flutter analyze
for p in packages/*; do (cd $p && dart test); done
```

Licensing note: TinyASR is GPL-3.0, so the distributed app must be GPL-compatible unless the ASR engine is swapped.

## Desktop (Linux, Windows)

The same app runs on laptops. Works there: "Hey Jimi" + offline Uzbek ASR (TinyASR) and voice
(Piper via sherpa-onnx), opening installed apps by name, YouTube search in the browser, time and
date, screen lock, Wi-Fi / Bluetooth / hotspot switching. Calls, SMS, contacts, reading
notifications, flashlight, alarm and mobile data answer "faqat telefonda ishlaydi".
Also on laptops: "kun.uz ni och" / "Google'da ob-havo qidir" (Chrome with the profile used last, else the
default browser), "Desktop papkasini och" / "Loyihalar papkasini och" (file manager), a small Siri-style card in the
top right corner while you talk to it over other windows, a tray icon (closing the window keeps "Hey Jimi" running)
and an on/off switch for listening (in the window and in the tray menu).
Desktop code: `app/lib/core/desktop/` (chosen by `hostPlatformProvider` in `main.dart`).
On Wayland the app runs through XWayland (set `KOMA_ASIST_WAYLAND=1` to keep native Wayland; the card then
cannot place itself). GNOME shows the tray icon only with the AppIndicator extension; without it closing the window minimizes it.

### Ubuntu / Linux

```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev network-manager rfkill bluez pipewire-bin
scripts/fetch_models.sh && scripts/fetch_tts.sh   # once
scripts/build_host.sh                               # native/build/host/libtinyasr.so
cd app && flutter build linux --release
build/linux/x64/full/release/bundle/yordamchi
```

`scripts/install_linux.sh` puts it in the application menu (add `--autostart`, or use the switch in Settings, to start it hidden at login) (`--uninstall` removes it).
Microphone: `pw-cat` (PipeWire), else `parec`, else `arecord`. Wi-Fi/hotspot: `nmcli`;
Bluetooth: `rfkill` + `bluetoothctl`; lock: `loginctl lock-session`; apps: `.desktop` files + `gtk-launch`.
Testing without speaking: `KOMA_ASIST_AUDIO_FILE=/path/16k-mono-s16.raw` feeds a file as the microphone.

### Windows 10/11 (x64)

Needs Flutter, Visual Studio 2022 ("Desktop development with C++") and Rust (`rustup`, MSVC toolchain).
Copy `app/assets/models` and `app/assets/tts` from a machine where the fetch scripts ran (or run them in Git Bash), then in PowerShell:

```powershell
scripts\build_windows.ps1
```

Without a Windows machine: GitHub → Actions → "Windows build" → Run workflow builds the app and
`KomaAsist-Setup.exe` (an installer with a "start at login" option, `app/windows/installer/koma_asist.iss`) for download.
On a Windows machine, the same installer: `iscc app\windows\installer\koma_asist.iss` (Inno Setup 6) after the build.

It builds `native\build\windows\tinyasr.dll` (copied next to the exe by `windows/CMakeLists.txt`) and
`app\build\windows\x64\runner\Release\yordamchi.exe`; ship the whole `Release` folder.
Wi-Fi/Bluetooth use the WinRT Radio API through Windows PowerShell 5.1 (`netsh` fallback for Wi-Fi),
the hotspot uses `NetworkOperatorTetheringManager`, lock is `rundll32 user32.dll,LockWorkStation`,
apps come from `Get-StartApps` (Start Menu shortcuts as fallback). The Windows code is not built
or run on Windows yet: only reviewed and unit-tested with fakes on Linux.
