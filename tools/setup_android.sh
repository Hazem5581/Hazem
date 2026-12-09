#!/usr/bin/env bash
set -Eeuo pipefail

ANDROID_HOME="${ANDROID_HOME:-/workspaces/.stickman-arena-tools/android-sdk}"
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$ANDROID_HOME}"

export ANDROID_HOME ANDROID_SDK_ROOT
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"

mkdir -p "$ANDROID_HOME/cmdline-tools"
cd /tmp

ZIP="commandlinetools-linux-11076708_latest.zip"
curl -L --fail --retry 3 "https://dl.google.com/android/repository/$ZIP" -o "$ZIP"

rm -rf /tmp/cmdline-tools "$ANDROID_HOME/cmdline-tools/latest"
unzip -q "$ZIP" -d /tmp
mv /tmp/cmdline-tools "$ANDROID_HOME/cmdline-tools/latest"

set +e
set +o pipefail
yes | sdkmanager --sdk_root="$ANDROID_HOME" --licenses >/dev/null
LICENSE_STATUS="${PIPESTATUS[1]}"
set -o pipefail
set -e

if [ "$LICENSE_STATUS" -ne 0 ]; then
  echo "Android SDK licence acceptance failed with status $LICENSE_STATUS"
  exit "$LICENSE_STATUS"
fi

sdkmanager --sdk_root="$ANDROID_HOME" \
  "platform-tools" \
  "build-tools;35.0.1" \
  "platforms;android-35" \
  "cmdline-tools;latest" \
  "cmake;3.10.2.4988404" \
  "ndk;28.1.13356709"

mkdir -p "$HOME/.config/stickman-arena"
cat > "$HOME/.config/stickman-arena/android-env.sh" <<ENV
export ANDROID_HOME="$ANDROID_HOME"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/build-tools/35.0.1:\$PATH"
ENV

chmod 600 "$HOME/.config/stickman-arena/android-env.sh"

test -x "$ANDROID_HOME/platform-tools/adb"
test -x "$ANDROID_HOME/build-tools/35.0.1/apksigner"
test -x "$ANDROID_HOME/build-tools/35.0.1/zipalign"
