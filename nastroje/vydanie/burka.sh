#!/bin/bash
# burka.sh semienko kroky [ďalšie argumenty] – dvaja náhodní hráči vo dvojici, ktorým brána stále berie internet (3 až 70 s, spolu aj
# zvlášť; wifi/vietor.py). Na konci musia mať obaja rovnaký dom a hostiteľ ho musí vedieť dokončiť, keď hosť odíde.
#   WORKER=mp/worker.js MF=priečinok   naozajstný server cez miniflare (inak mp_server.py)
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); s=$1; N=$2; shift 2; L=${VYS:-/tmp/testy/burka}/$s; rm -rf $L; mkdir -p $L; X=$((20000 + RANDOM % 9000 * 3)); echo ok > $L/r_h; echo ok > $L/r_g
if [ -n "$WORKER" ]; then (cd $MF; exec node server.mjs $X $WORKER) > $L/server.log 2>&1 & else python3 "$D/mp_server.py" $X 40 > $L/server.log 2>&1 & fi; SP=$!
python3 "$D/wifi/brana.py" $((X+1)) $X $L/r_h > $L/b_h.log 2>&1 & A=$!; python3 "$D/wifi/brana.py" $((X+2)) $X $L/r_g > $L/b_g.log 2>&1 & B=$!; sleep 4; cd "$PROJ"
PS=""; i=0; for w in h g; do i=$((i+1)); U="$L/$w/godot/app_userdata/Elektrikár"; mkdir -p "$U"; printf '[postup]\n\nodomknute=17\nposledna=3\ndedina_videna=true\nhviezdy={\n"0": 3,\n"1": 3,\n"2": 3,\n"3": 3,\n"4": 3,\n"5": 3,\n"6": 3,\n"7": 3,\n"8": 3\n}\n' > "$U/postup.cfg"; printf '[nastavenia]\n\njazyk="sk"\n' > "$U/nastavenia.cfg"
 HOME=$L/$w XDG_DATA_HOME=$L/$w timeout -s KILL 1500 "$G" --headless --max-fps 90 --path . --script "$D/zakony_test.gd" -- --opica=$N --seed=$((s*10+i)) --opica_spolu=$w --zakony_stopa --opica_zhoda=$L/z --mpserver=127.0.0.1:$((X+i)) "$@" > $L/$w.log 2>&1 & PS="$PS $!"; done
python3 "$D/wifi/vietor.py" $s $L/r_h $L/r_g $L/z > $L/vietor.log & V=$!
wait $PS; kill $SP $A $B $V 2>/dev/null; rm -rf $L/h $L/g
sh=$(grep -h "^ZHODA h" $L/h.log | grep -o "stav=[0-9a-f]*"); sg=$(grep -h "^ZHODA g" $L/g.log | grep -o "stav=[0-9a-f]*"); zle=$(cat $L/h.log $L/g.log | grep -c "OPICA ZLE\|OPICA HLÁSENIE\|SCRIPT ERROR\|^ZAKON")
echo "búrka $s: výpadkov=$(grep -c mraz $L/vietor.log) $([ -n "$sh" ] && [ "$sh" = "$sg" ] && echo "rovnaký dom" || echo "NEROVNAKÝ DOM $sh $sg") $(grep -ho 'dokončené=[a-z]*' $L/h.log) zle=$zle"
