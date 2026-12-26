#!/bin/bash
# snimka.sh <prepínače hry…>  – spustí hru 1280×720 so softvérovou grafikou
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"
# LEN=1: programy pre grafickú kartu sa pripravia, až keď sa nimi kreslí (menej pamäte; najprv lenvk/zostav.sh)
[ -n "$LEN" ] && [ -f /tmp/lenvk/libvulkan.so.1 ] && export LD_LIBRARY_PATH=/tmp/lenvk MALLOC_ARENA_MAX=1
VK_ICD_FILENAMES=${VK_ICD:-/opt/lavapipe/lvp_icd.json} timeout -s KILL ${GT_TIMEOUT:-560} xvfb-run -a -s "-screen 0 ${OKNO:-1280x720}x24" "$G" --path . --resolution ${OKNO:-1280x720} --audio-driver Dummy -- "$@" 2>&1
