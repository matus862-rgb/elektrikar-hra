#!/bin/bash
# vyber_domu.sh – dve hry naraz: hostiteľ vyberá ďalší dom všetkými spôsobmi a kamarát ide vždy s ním (vyber_domu_test.gd)
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); X=$((20000 + RANDOM % 20000)); W=$(mktemp -d); export Z=$W/z
python3 "$D/mp_server.py" $X 60 > /dev/null 2>&1 & SP=$!; sleep 1; cd "$PROJ"; PS=""
for w in h g; do U="$W/$w/godot/app_userdata/Elektrikár"; mkdir -p "$U"; printf '[postup]\n\nodomknute=17\nposledna=3\ndedina_videna=true\nhviezdy={\n"0": 3,\n"1": 3,\n"2": 3,\n"3": 3,\n"4": 3,\n"5": 3,\n"6": 3\n}\n' > "$U/postup.cfg"; printf '[nastavenia]\n\njazyk="sk"\n' > "$U/nastavenia.cfg"
  HOME=$W/$w XDG_DATA_HOME=$W/$w timeout -s KILL 400 "$G" --headless --max-fps 60 --path . --script "$D/vyber_domu_test.gd" -- $w --mpserver=127.0.0.1:$X > $W/$w.log 2>&1 & PS="$PS $!"; done
wait $PS; kill $SP; [ -n "$VSETKO" ] && grep -h "^CES" $W/h.log $W/g.log
grep -h "CES ZLE" $W/h.log $W/g.log; echo "výber domu vo dvojici: $(grep -h 'CES HOTOVO' $W/h.log $W/g.log | tr '\n' ' ') skript=$(cat $W/h.log $W/g.log | grep -c 'SCRIPT ERROR')"; rm -rf $W
