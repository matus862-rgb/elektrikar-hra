#!/bin/bash
# nový počítač: stiahne Godot, overí odtlačok, naimportuje projekt a vytiahne exe zo zverejneného balíka
. "$(dirname "$0")/cesty.sh"; set -e; mkdir -p "$GDIR" /tmp/export
U=https://github.com/godotengine/godot/releases/download/4.7.2-stable
if [ ! -x "$G" ]; then curl -sSLo "$GDIR/g.zip" $U/Godot_v4.7.2-stable_linux.x86_64.zip; (cd "$GDIR"; H=$(curl -sSL $U/SHA512-SUMS.txt | grep "stable_linux.x86_64.zip" | cut -d' ' -f1); echo "$H  g.zip" | sha512sum -c; unzip -qo g.zip); fi
cd "$PROJ"; timeout 580 "$G" --headless --path . --import >/dev/null 2>&1 || true
cd /tmp/export; unzip -qo "$KOREN/godot/hra.zip"; ls -la /tmp/export
