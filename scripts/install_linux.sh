#!/usr/bin/env bash
# Installs the built Linux app for the current user: a menu entry "Koma Asist" and (optional)
# autostart at login (only with --autostart; also a switch in the app Settings).
#   scripts/install_linux.sh            menu entry only
#   scripts/install_linux.sh --autostart
#   scripts/install_linux.sh --uninstall
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
bundle="$root/app/build/linux/x64/full/release/bundle"
dest="$HOME/.local/opt/koma-asist"
id=uz.yordamchi.yordamchi
menu="$HOME/.local/share/applications/$id.desktop"
icon="$HOME/.local/share/icons/hicolor/192x192/apps/$id.png"
auto="$HOME/.config/autostart/koma-asist.desktop"

if [ "${1:-}" = "--uninstall" ]; then
  rm -rf "$dest" "$menu" "$auto" "$icon" "$HOME/.local/share/applications/koma-asist.desktop"
  echo "Removed."
  exit 0
fi
[ -x "$bundle/yordamchi" ] || { echo "Build first: cd app && flutter build linux --release"; exit 1; }

rm -rf "$dest"
mkdir -p "$dest" "$(dirname "$menu")"
cp -r "$bundle/." "$dest/"
rm -f "$HOME/.local/share/applications/koma-asist.desktop"
mkdir -p "$(dirname "$icon")"
cp "$root/app/assets/desktop/app_icon.png" "$dest/icon.png"
cp "$root/app/assets/desktop/app_icon.png" "$icon"
cat > "$menu" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Koma Asist
Comment=Offline Uzbek voice assistant (Hey Jimi)
Exec=$dest/yordamchi
Icon=$id
StartupWMClass=Uz.yordamchi.yordamchi
Terminal=false
Categories=Utility;
DESKTOP
if [ "${1:-}" = "--autostart" ]; then
  mkdir -p "$(dirname "$auto")"
  sed 's|^Exec=.*|Exec="'"$dest"'/yordamchi" --background|' "$menu" > "$auto"
  echo "Autostart on login: on (remove with --uninstall)."
fi
echo "Installed: $dest. Find \"Koma Asist\" in the application menu."
