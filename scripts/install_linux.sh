#!/usr/bin/env bash
# Installs the built Linux app for the current user: a menu entry "Koma Asist" and (optional)
# autostart at login, so "Hey Jimi" works without starting it by hand.
#   scripts/install_linux.sh            menu entry + autostart
#   scripts/install_linux.sh --no-autostart
#   scripts/install_linux.sh --uninstall
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
bundle="$root/app/build/linux/x64/full/release/bundle"
dest="$HOME/.local/opt/koma-asist"
menu="$HOME/.local/share/applications/koma-asist.desktop"
auto="$HOME/.config/autostart/koma-asist.desktop"

if [ "${1:-}" = "--uninstall" ]; then
  rm -rf "$dest" "$menu" "$auto"
  echo "Removed."
  exit 0
fi
[ -x "$bundle/yordamchi" ] || { echo "Build first: cd app && flutter build linux --release"; exit 1; }

rm -rf "$dest"
mkdir -p "$dest" "$(dirname "$menu")"
cp -r "$bundle/." "$dest/"
cp "$root/app/assets/desktop/tray.png" "$dest/icon.png"
cat > "$menu" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Koma Asist
Comment=Offline Uzbek voice assistant (Hey Jimi)
Exec=$dest/yordamchi
Icon=$dest/icon.png
Terminal=false
Categories=Utility;
DESKTOP
if [ "${1:-}" != "--no-autostart" ]; then
  mkdir -p "$(dirname "$auto")"
  cp "$menu" "$auto"
  echo "Autostart on login: on (remove with --uninstall)."
fi
echo "Installed: $dest. Find \"Koma Asist\" in the application menu."
