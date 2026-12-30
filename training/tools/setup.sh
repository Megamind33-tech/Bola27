#!/bin/bash
# Makes a new machine ready: Godot 4.8 in $WORK, project imported. The app is built with `tools/apk.sh` once the Android parts named there are installed.
export WORK=${WORK:-/tmp/bola27}; mkdir -p "$WORK"; cd "$(dirname "$0")/.."
if [ ! -x "$WORK/godot" ]; then
  curl -fsSL -o "$WORK/g.zip" https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip && python3 -I -m zipfile -e "$WORK/g.zip" "$WORK" && mv "$WORK"/Godot_v4.8* "$WORK/godot" && chmod +x "$WORK/godot"
fi
timeout 280 "$WORK/godot" --headless --path . --import 2>&1 | grep -E "SCRIPT|^ERROR" | head -5
"$WORK/godot" --version
