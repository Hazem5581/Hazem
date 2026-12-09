#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

SECRETS_DIR="$HOME/.stickman-arena-secrets"
KEYSTORE="$SECRETS_DIR/stickman-arena-release.jks"
ALIAS="stickman_arena_release"

mkdir -p "$SECRETS_DIR"
chmod 700 "$SECRETS_DIR"

if [ -f "$KEYSTORE" ]; then
  echo "Keystore already exists: $KEYSTORE"
  exit 0
fi

PASSWORD="$(openssl rand -hex 24)"

keytool -genkeypair -v \
  -keystore "$KEYSTORE" \
  -storetype JKS \
  -alias "$ALIAS" \
  -keyalg RSA \
  -keysize 4096 \
  -sigalg SHA256withRSA \
  -validity 10000 \
  -storepass "$PASSWORD" \
  -keypass "$PASSWORD" \
  -dname "CN=Stickman Arena, OU=Android Release, O=Stickman Arena"

cat > "$SECRETS_DIR/release-signing.env" <<ENV
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYSTORE"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$ALIAS"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$PASSWORD"
ENV

base64 --wrap=0 "$KEYSTORE" > "$SECRETS_DIR/keystore.base64"

mkdir -p private-signing-backup
cp "$KEYSTORE" private-signing-backup/stickman-arena-release.jks
cat > private-signing-backup/signing-credentials.txt <<TXT
Package: com.stickmanarena.game
Keystore: stickman-arena-release.jks
Alias: $ALIAS
Password: $PASSWORD
TXT

if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  gh secret set ANDROID_KEYSTORE_BASE64 < "$SECRETS_DIR/keystore.base64"
  gh secret set ANDROID_KEYSTORE_ALIAS --body "$ALIAS"
  gh secret set ANDROID_KEYSTORE_PASSWORD --body "$PASSWORD"
  echo "GitHub Actions secrets uploaded."
else
  echo "GitHub CLI is not authenticated. Run: gh auth login"
  echo "Then run this script again."
fi

echo "Download and protect private-signing-backup/stickman-arena-release.jks and signing-credentials.txt"
