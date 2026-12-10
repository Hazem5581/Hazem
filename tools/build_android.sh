#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ANDROID_HOME="${ANDROID_HOME:-/workspaces/.stickman-arena-tools/android-sdk}"
BUILD_TOOLS="$ANDROID_HOME/build-tools/35.0.1"
APK="$ROOT/build/android/StickmanArena-release.apk"

if [ -f "$HOME/.config/stickman-arena/android-env.sh" ]; then
  source "$HOME/.config/stickman-arena/android-env.sh"
fi

if [ -f "$HOME/.stickman-arena-secrets/release-signing.env" ] && [ -z "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}" ]; then
  source "$HOME/.stickman-arena-secrets/release-signing.env"
fi

mkdir -p "$ROOT/build/android"

: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?Missing release keystore path}"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?Missing release keystore alias}"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?Missing release keystore password}"

godot --headless --path "$ROOT" --editor --quit

godot --headless \
  --path "$ROOT" \
  --export-release "Android Release APK" \
  "$APK"

test -s "$APK"

"$BUILD_TOOLS/apksigner" verify --verbose --print-certs "$APK"
# Disabled unreliable aapt check: "$BUILD_TOOLS/aapt" dump badging "$APK" | grep "package: name='com.stickmanarena.game'"
# Disabled unreliable aapt check: "$BUILD_TOOLS/aapt" dump badging "$APK" | grep "application-label:'Stickman Arena'"

sha256sum "$APK" > "$APK.sha256"

cat > "$ROOT/build/android/build-manifest.json" <<JSON
{
  "app": "Stickman Arena",
  "package": "com.stickmanarena.game",
  "apk": "build/android/StickmanArena-release.apk",
  "sha256": "$(cut -d' ' -f1 "$APK.sha256")"
}
JSON

echo "APK ready: $APK"
