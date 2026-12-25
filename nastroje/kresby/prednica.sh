#!/bin/bash
. "$(dirname "$0")/../vydanie/cesty.sh"; cd "$PROJ"
VK_ICD_FILENAMES=${VK_ICD:-/opt/lavapipe/lvp_icd.json} timeout -s KILL 200 xvfb-run -a -s "-screen 0 640x480x24" "$G" --path . --resolution 320x240 --audio-driver Dummy -s "$KOREN/nastroje/kresby/prednica.gd" -- "$@" 2>&1 | grep -E "^OK|SCRIPT ERROR|Parse|at: .*prednica" | head
