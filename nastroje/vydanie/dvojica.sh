#!/bin/bash
# dve hry naraz cez miestny server: dvojica.sh kapitola [prepínače…]   (oneskorenie siete ONESK v ms, predvolene 120)
#   --mp_spolu            každý zapája polovicu prístrojov, --mp_spolu=vsetci obaja to isté, =vypadok výpadok internetu, =zamok prúd
#   GRAFIKA=1             s načítavaním na pozadí ako v skutočnej hre (softvérová grafika, 3D sa nekreslí)
#   --mp_pribeh=N         N kapitol za sebou až po koniec, aj s ďalšou kapitolou od hostiteľa
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); n=$1; shift; X=$((20000 + RANDOM % 20000))
python3 "$D/mp_server.py" $X ${ONESK:-120} > /dev/null 2>&1 & SP=$!
cd "$PROJ"; A=$(mktemp -d); B=$(mktemp -d); sleep 1
if [ -n "$GRAFIKA" ]; then export VK_ICD_FILENAMES=${VK_ICD:-/opt/lavapipe/lvp_icd.json}; H="xvfb-run -a $G --resolution 640x360 --audio-driver Dummy"; set -- --bez_3d "$@"; else H="$G --headless"; fi
HOME=$A XDG_DATA_HOME=$A timeout ${T:-400} $H --path . -- --mpserver=127.0.0.1:$X --mphost=$n --jazyk=sk "$@" > $A/log 2>&1 & HP=$!
HOME=$B XDG_DATA_HOME=$B timeout ${T:-400} $H --path . -- --mpserver=127.0.0.1:$X --mpguest=5 --od_kapitoly=$n --jazyk=sk "$@" > $B/log 2>&1
wait $HP; kill $SP
grep -h -E "TEST MP|SCRIPT ERROR|RADA zle" -A1 $A/log $B/log | grep -v "^--\|^WARNING" | cut -c1-330; rm -rf $A $B
