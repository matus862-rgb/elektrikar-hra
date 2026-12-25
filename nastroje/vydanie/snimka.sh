#!/bin/bash
# snimka.sh <prepínače hry…>  – spustí hru 1280×720 so softvérovou grafikou
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"
VK_ICD_FILENAMES=${VK_ICD:-/opt/lavapipe/lvp_icd.json} timeout -s KILL ${GT_TIMEOUT:-560} xvfb-run -a -s "-screen 0 ${OKNO:-1280x720}x24" "$G" --path . --resolution ${OKNO:-1280x720} --audio-driver Dummy -- "$@" 2>&1
