#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/smoke
adb wait-for-device
adb shell input keyevent 82 || true
for MODE in staff desk; do
  if [ "$MODE" = staff ]; then ID=com.selfservice.os.android; else ID=com.selfservice.desk.android; fi
  APK="app/build/outputs/apk/$MODE/debug/app-$MODE-debug.apk"
  adb install -r "$APK"
  adb shell am force-stop "$ID"
  adb shell am start -W -n "$ID/com.selfservice.nativeapp.MainActivity"
  sleep 2
  adb exec-out screencap -p > "build/smoke/$MODE-splash.png"
  sleep 10
  adb shell pidof "$ID"
  adb exec-out screencap -p > "build/smoke/$MODE-workspace.png"
  adb shell run-as "$ID" id > "build/smoke/$MODE-uid.txt"
  adb shell run-as "$ID" pwd > "build/smoke/$MODE-container.txt"
  adb shell am force-stop "$ID"
done
test "$(cat build/smoke/staff-uid.txt)" != "$(cat build/smoke/desk-uid.txt)"
test "$(cat build/smoke/staff-container.txt)" != "$(cat build/smoke/desk-container.txt)"
adb logcat -d -s AndroidRuntime:E > build/smoke/runtime-errors.txt
printf 'Both apps installed and launched; separate Android UIDs and app data directories verified.\n' > build/smoke/result.txt
