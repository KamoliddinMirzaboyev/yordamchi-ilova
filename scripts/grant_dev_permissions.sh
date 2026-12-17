#!/usr/bin/env bash
# Development only: grants the runtime permissions over adb so the app can be tried without tapping dialogs.
# Real users get the same permissions through the in-app prompts (Android never allows granting them silently).
set -euo pipefail
PKG=uz.yordamchi.yordamchi
for p in RECORD_AUDIO READ_CONTACTS CALL_PHONE POST_NOTIFICATIONS; do
  adb shell pm grant "$PKG" "android.permission.$p" 2>/dev/null || echo "skipped $p"
done
adb shell appops set "$PKG" SYSTEM_ALERT_WINDOW allow 2>/dev/null || echo "skipped overlay"
adb shell dumpsys deviceidle whitelist +"$PKG" >/dev/null 2>&1 || true
echo "granted"
adb shell cmd notification allow_listener uz.yordamchi.yordamchi/uz.yordamchi.yordamchi.MessageListenerService
