#!/usr/bin/env bash
set -Eeuo pipefail

GODOT_VERSION="${GODOT_VERSION:-4.7.2}"
GODOT_TAG="${GODOT_VERSION}-stable"
GODOT_HOME="${GODOT_HOME:-/workspaces/.stickman-arena-tools/godot}"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"

mkdir -p "$GODOT_HOME" "$HOME/.local/bin" "$TEMPLATE_DIR"

cd /tmp

EDITOR_ZIP="Godot_v${GODOT_TAG}_linux.x86_64.zip"
TEMPLATE_TPZ="Godot_v${GODOT_TAG}_export_templates.tpz"

curl -L --fail --retry 3 "https://github.com/godotengine/godot-builds/releases/download/${GODOT_TAG}/${EDITOR_ZIP}" -o "$EDITOR_ZIP"
curl -L --fail --retry 3 "https://github.com/godotengine/godot-builds/releases/download/${GODOT_TAG}/${TEMPLATE_TPZ}" -o "$TEMPLATE_TPZ"

rm -rf /tmp/godot-editor /tmp/godot-templates
mkdir -p /tmp/godot-editor /tmp/godot-templates

unzip -q "$EDITOR_ZIP" -d /tmp/godot-editor
install -m 0755 "/tmp/godot-editor/Godot_v${GODOT_TAG}_linux.x86_64" "$GODOT_HOME/godot"
ln -sfn "$GODOT_HOME/godot" "$HOME/.local/bin/godot"

unzip -q "$TEMPLATE_TPZ" -d /tmp/godot-templates
cp -a /tmp/godot-templates/templates/. "$TEMPLATE_DIR/"

"$GODOT_HOME/godot" --headless --version
test -f "$TEMPLATE_DIR/android_release.apk"
