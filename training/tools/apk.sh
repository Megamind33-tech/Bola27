#!/bin/bash
# tools/apk.sh name.apk : builds, signs and checks the app. Needs Godot's export templates, an Android SDK with build-tools 36.1.0, Java 21 and a keystore (never in this repository).
# The phone only updates an app signed with the same key: with a new keystore the old app has to be removed first.
export WORK=${WORK:-/tmp/bola27}; cd "$(dirname "$0")/.."; KS=${KS:-/root/.local/share/godot/keystores/debug.keystore}; SDK=${SDK:-/root/.local/share/godot/android-sdk}
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$KS GODOT_ANDROID_KEYSTORE_RELEASE_USER=${KS_USER:-androiddebugkey} GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=${KS_PASS:-android}
V=$(sed -n 's/^version\/name="\(.*\)"/\1/p' export_presets.cfg); grep -q "const VERSION := \"$V\"" scripts/main.gd || { echo "main.gd shows another version than $V"; exit 1; }
O=$(realpath ..)/build/$1; mkdir -p ../build; timeout 280 "$WORK/godot" --headless --path . --export-release Android "$O" 2>&1 | grep -E "SCRIPT|Export|export" | head; ls -la "$O"
"$SDK"/build-tools/36.1.0/apksigner verify "$O" 2>/dev/null && echo signed || { echo "NOT SIGNED: it would not install. Is the disk full?"; mv "$O" "$O.bad"; exit 1; }; "$SDK"/build-tools/36.1.0/zipalign -c -P 16 4 "$O" && echo aligned; python3 -I -m zipfile -l "$O" | grep -cE "master/|tools/|/art/" | sed 's/$/ files that should not be in it/'
