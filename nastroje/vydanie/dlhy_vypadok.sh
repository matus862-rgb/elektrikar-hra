#!/bin/bash
# dlhy_vypadok.sh cisto | pouzil | obaja | hostitel – hosťovi na 50 s zmizne internet (obaja: chvíľu po ňom aj hostiteľovi), dlhy_vypadok_test.gd
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); X=$((20000 + RANDOM % 9000 * 3)); L=$(mktemp -d); export Z=$L/z_; echo ok > $L/r_h; echo ok > $L/r_g
if [ -n "$WORKER" ]; then (cd $MF; exec node server.mjs $X $WORKER) > $L/server.log 2>&1 & else python3 "$D/mp_server.py" $X 40 > $L/server.log 2>&1 & fi; SP=$!
python3 "$D/wifi/brana.py" $((X+1)) $X $L/r_h > $L/b_h.log 2>&1 & A=$!; python3 "$D/wifi/brana.py" $((X+2)) $X $L/r_g > $L/b_g.log 2>&1 & B=$!; sleep 4; cd "$PROJ"
PS=""; i=0; for w in h g; do i=$((i+1)); U="$L/$w/godot/app_userdata/Elektrikár"; mkdir -p "$U"; printf '[postup]\n\nodomknute=17\nposledna=3\ndedina_videna=true\n' > "$U/postup.cfg"; printf '[nastavenia]\n\njazyk="sk"\n' > "$U/nastavenia.cfg"
 HOME=$L/$w XDG_DATA_HOME=$L/$w timeout -s KILL 260 "$G" --headless --max-fps 60 --path . --script "$D/dlhy_vypadok_test.gd" -- $w x$1 --mpserver=127.0.0.1:$((X+i)) > $L/$w.log 2>&1 & PS="$PS $!"; done
for n in $(seq 200); do [ -f ${Z}priprav_g ] && break; sleep 0.5; done
R=$L/r_g; [ $1 = hostitel ] && R=$L/r_h; echo "mraz vie hned" > $R; touch ${Z}vypadok; sleep 2
if [ $1 = obaja ]; then sleep 3; echo "mraz vie" > $L/r_h; sleep 25; echo "nova 0" > $L/r_g; sleep 20; echo "nova 0" > $L/r_h; else sleep 48; echo "nova 0" > $R; fi; touch ${Z}navrat
wait $PS; kill $SP $A $B; [ -n "$VSETKO" ] && grep -h "^DLH" $L/h.log $L/g.log
sh=$(grep -h "DLH STAV" $L/h.log); sg=$(grep -h "DLH STAV" $L/g.log); grep -h "DLH ZLE" $L/h.log $L/g.log
echo "dlhý výpadok ($1): $(grep -h 'DLH HOTOVO' $L/h.log $L/g.log | tr '\n' ' ') $([ -n "$sh" ] && [ "$sh" = "$sg" ] && echo rovnaké || echo "NEROVNAKÉ zle=1") skript=$(cat $L/h.log $L/g.log | grep -c 'SCRIPT ERROR')"; grep -h -A3 "SCRIPT ERROR" $L/h.log $L/g.log | head -8; rm -rf $L
