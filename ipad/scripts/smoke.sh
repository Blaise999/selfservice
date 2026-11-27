#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/smoke
UDID="$(xcrun simctl list devices available -j | python3 -c 'import sys,json; d=json.load(sys.stdin)["devices"]; a=[v for rt in sorted(d,reverse=True) for v in d[rt] if v.get("isAvailable") and v["name"].startswith("iPad")]; print(a[0]["udid"] if a else "")')"
test -n "$UDID" || { echo 'No iPad simulator found'; exit 1; }
xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b
if ! xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 --batteryState discharging --batteryLevel 100; then
  echo "::warning::Cosmetic status bar override unavailable; continuing with actual runtime checks"
fi
for NAME in SelfService SelfServiceDesk; do
  APP="build/simulator/$NAME/Build/Products/Debug-iphonesimulator/$NAME.app"
  ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")"
  xcrun simctl install "$UDID" "$APP"
  xcrun simctl launch --terminate-running-process "$UDID" "$ID"
  sleep 2
  xcrun simctl io "$UDID" screenshot "build/smoke/$NAME-splash.png"
  sleep 6
  xcrun simctl io "$UDID" screenshot "build/smoke/$NAME-workspace.png"
  xcrun simctl get_app_container "$UDID" "$ID" data > "build/smoke/$NAME-container.txt"
  xcrun simctl terminate "$UDID" "$ID"
done
STAFF="$(cat build/smoke/SelfService-container.txt)"
DESK="$(cat build/smoke/SelfServiceDesk-container.txt)"
test "$STAFF" != "$DESK"
printf 'Both targets installed and launched; separate iOS app data containers confirmed.\n' > build/smoke/result.txt
xcrun simctl shutdown "$UDID"
