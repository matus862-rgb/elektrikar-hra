#!/bin/bash
# opica_spolu.sh kroky od do – dvaja nezbední hráči v jednej hre cez miestny server, s výpadkami internetu a odchodmi; /tmp/testy/opica_spolu.txt
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); L=/tmp/testy; mkdir -p $L; O=$L/opica_spolu.txt; : > $O; cd "$PROJ"
for s in $(seq $2 $3); do X=$((20000 + RANDOM % 20000)); python3 "$D/mp_server.py" $X $(( (s % 4) * 90 + 10 )) > /dev/null 2>&1 & SP=$!; sleep 1; PS=""
  for w in h g; do H=$(mktemp -d); U="$H/godot/app_userdata/Elektrikár"; mkdir -p "$U"; printf '[postup]\n\nodomknute=17\nposledna=3\ndedina_videna=true\n' > "$U/postup.cfg"; printf '[nastavenia]\n\njazyk="sk"\n' > "$U/nastavenia.cfg"
    HOME=$H XDG_DATA_HOME=$H timeout -s KILL 900 "$G" --headless --path . --script "$D/zakony_test.gd" -- --opica=$1 --seed=$((s * 10 + ${#PS})) --opica_spolu=$w --mpserver=127.0.0.1:$X > $L/opica_spolu_$s$w.log 2>&1 & PS="$PS $!"; done; wait $PS; kill $SP
  for w in h g; do echo "$s$w $(grep -oE 'kroky=[0-9]+ hlásení=[0-9]+ zle=[0-9]+' $L/opica_spolu_$s$w.log) skript=$(grep -c 'SCRIPT ERROR' $L/opica_spolu_$s$w.log) zákon=$(grep -c '^ZAKON' $L/opica_spolu_$s$w.log)" >> $O; done; done; echo HOTOVO >> $O
