#!/bin/bash
# ostal_sam.sh prazdne | vlastne | porucha – kamarát odíde a hostiteľ dorába dom sám (ostal_sam_test.gd)
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); X=$((20000 + RANDOM % 20000)); W=$(mktemp -d)
python3 "$D/mp_server.py" $X 60 > /dev/null 2>&1 & SP=$!; sleep 1; cd "$PROJ"; PS=""
for w in h g; do U="$W/$w/godot/app_userdata/Elektrikár"; mkdir -p "$U"; printf '[postup]\n\nodomknute=17\nposledna=3\ndedina_videna=true\nhviezdy={\n"0": 3,\n"1": 3,\n"2": 3,\n"3": 3,\n"4": 3,\n"5": 3,\n"6": 3\n}\n' > "$U/postup.cfg"; printf '[nastavenia]\n\njazyk="sk"\n' > "$U/nastavenia.cfg"
  HOME=$W/$w XDG_DATA_HOME=$W/$w timeout -s KILL 300 "$G" --headless --max-fps 60 --path . --script "$D/ostal_sam_test.gd" -- $w x$1 --mpserver=127.0.0.1:$X > $W/$w.log 2>&1 & PS="$PS $!"; done
wait $PS; kill $SP; [ -n "$VSETKO" ] && grep -h "^OSS\|TEST PCH" $W/h.log $W/g.log
grep -h "OSS ZLE" $W/h.log $W/g.log; echo "ostal sám ($1): $(grep -h 'OSS HOTOVO' $W/h.log $W/g.log | tr '\n' ' ') skript=$(cat $W/h.log $W/g.log | grep -c 'SCRIPT ERROR')"; grep -h -A2 "SCRIPT ERROR" $W/h.log $W/g.log | head -6; rm -rf $W
