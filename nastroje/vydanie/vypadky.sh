#!/bin/bash
# vypadky.sh od do – dvaja v jednej hre, internet im striedavo vypadáva: batohy musia ostať, ako boli; /tmp/testy/vypadky.txt
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); L=/tmp/testy; mkdir -p $L; O=$L/vypadky.txt; : > $O; cd "$PROJ"
for s in $(seq $1 $2); do X=$((20000 + RANDOM % 20000)); python3 "$D/mp_server.py" $X 20 > /dev/null 2>&1 & SP=$!; sleep 1; PS=""
  for w in h g; do H=$(mktemp -d); U="$H/godot/app_userdata/Elektrikár"; mkdir -p "$U"; printf '[postup]\n\nodomknute=17\nposledna=3\ndedina_videna=true\n' > "$U/postup.cfg"; printf '[nastavenia]\n\njazyk="sk"\n' > "$U/nastavenia.cfg"
    HOME=$H XDG_DATA_HOME=$H timeout -s KILL 120 "$G" --headless --path . --script "$D/vypadky_test.gd" -- $w $s ${MS:-3000} --mpserver=127.0.0.1:$X > $L/vypadky_$s$w.log 2>&1 & PS="$PS $!"; done; wait $PS; kill $SP
  for w in h g; do echo "$s$w $(grep -oE 'HOTOVO zle=[0-9]+' $L/vypadky_$s$w.log) skript=$(grep -c 'SCRIPT ERROR' $L/vypadky_$s$w.log)" >> $O; done; done
