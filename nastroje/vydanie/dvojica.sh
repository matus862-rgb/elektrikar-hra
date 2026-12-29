#!/bin/bash
# dve hry naraz cez miestny server: dvojica.sh kapitola [prepínače…]   (oneskorenie siete ONESK v ms, predvolene 120)
#   --mp_spolu            každý zapája polovicu prístrojov, --mp_spolu=vsetci obaja to isté, =vypadok(_h) výpadok internetu u hosťa (hostiteľa), =zamok prúd
#   GRAFIKA=1             s načítavaním na pozadí ako v skutočnej hre (softvérová grafika, 3D sa nekreslí)
#   JH=hu JG=en            jazyk hostiteľa a hosťa
#   NESKORO=s             hostiteľ sa pripojí o s sekúnd neskôr ako hosť
#   --mp_poruchy=N        N nočných porúch za sebou vo dvojici
#   STARY_H=hra.pck / STARY_G=hra.pck   hostiteľ / hosť hrá zverejnenú (staršiu) verziu
#   --mp_pribeh=N         N kapitol za sebou až po koniec, aj s ďalšou kapitolou od hostiteľa
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); n=$1; shift; X=$((20000 + RANDOM % 20000))
python3 "$D/mp_server.py" $X ${ONESK:-120} > /dev/null 2>&1 & SP=$!
cd "$PROJ"; A=$(mktemp -d); B=$(mktemp -d); sleep 1
if [ -n "$GRAFIKA" ]; then export VK_ICD_FILENAMES=${VK_ICD:-/opt/lavapipe/lvp_icd.json}; H="xvfb-run -a $G --resolution 640x360 --audio-driver Dummy"; set -- --bez_3d "$@"; else H="$G --headless"; fi
(sleep ${NESKORO:-0}; HOME=$A XDG_DATA_HOME=$A timeout ${T:-400} $H ${STARY_H:+--main-pack $STARY_H} $([ -z "$STARY_H" ] && echo "--path .") -- $([ -n "$STARY_H" ] && echo "--balik=$KOREN/balik") --mpserver=127.0.0.1:$X --mphost=$n --jazyk=${JH:-sk} "$@" > $A/log 2>&1) & HP=$!
HOME=$B XDG_DATA_HOME=$B timeout ${T:-400} $H ${STARY_G:+--main-pack $STARY_G} $([ -z "$STARY_G" ] && echo "--path .") -- $([ -n "$STARY_G" ] && echo "--balik=$KOREN/balik") --mpserver=127.0.0.1:$X --mpguest=5 --od_kapitoly=$n --jazyk=${JG:-sk} "$@" > $B/log 2>&1
wait $HP; kill $SP
grep -h -E "TEST MP|SCRIPT ERROR|RADA zle" -A1 $A/log $B/log | grep -v "^--\|^WARNING" | cut -c1-330; rm -rf $A $B /tmp/mpp_${X}_*
