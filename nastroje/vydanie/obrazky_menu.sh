#!/bin/bash
# obrazky_menu.sh – pozadie hlavného menu (ui/lipovec_*.jpg) a kartičky kapitol (ui/kap/*.jpg) priamo z hry.
# Trvá asi 50 minút; bežia po jednom, nič iné vtedy nespúšťať (pamäť). Výsledok zapíše do $PROJ/ui.
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); T=${T:-/tmp/obrazky_menu}; mkdir -p $T; export LEN=1 GT_TIMEOUT=1700
Z="--jazyk=sk --kvalita=2 --dedina=0 --bez_ui --bez_kreslenia --bez_tabul --bez_poruch"; L="37.05,5.13,3.05,0.919,0.117,56.9"
beh(){ n=$1; o=$2; shift 2; OKNO=$o "$D/snimka.sh" $Z "$@" --snimka=$T/$n.png | grep -E "SCRIPT|KAMERA"; }
beh ks 1024x576 --dedina_stav=17 "--kamery=$(python3 "$D/obrazky_menu.py")"
beh kt0 1024x576 --dedina_stav=17 --dedina_hotove=1,3,5,7,9,11,13,15 "--kamery=$(python3 "$D/obrazky_menu.py" 0,2,4,6,8,10,12,14,16)"
beh kt1 1024x576 --dedina_stav=17 --dedina_hotove=0,2,4,6,8,10,12,14,16 "--kamery=$(python3 "$D/obrazky_menu.py" 1,3,5,7,9,11,13,15)"
beh m3 1920x1080 --dedina_stav=17 "--kamery=$L"; beh m2 1920x1080 --dedina_stav=17 --dedina_hotove=0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15 "--kamery=$L"; beh m1 1920x1080 --dedina_stav=6 "--kamery=$L"
beh m0 1920x1080 --dedina_stav=0 "--kamery=$L"; beh mt 1920x1080 --dedina_stav=0 --bez_prudu "--kamery=$L"
python3 "$D/obrazky_menu.py" uloz $T "$PROJ/ui"
