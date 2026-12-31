#!/bin/bash
# cakaren_spolu.sh – ďalší dom vybraný v čakárni vezme aj kamaráta (cakaren_spolu_test.gd)
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); X=$((20000 + RANDOM % 20000)); cd "$PROJ"; export Z=$(mktemp -d)/
python3 "$D/mp_server.py" $X 300 > /dev/null 2>&1 & SP=$!; sleep 1; P=()
for k in h g; do H=$(mktemp -d); U="$H/godot/app_userdata/Elektrikár"; mkdir -p "$U"; printf '[postup]\n\nodomknute=17\nposledna=3\ndedina_videna=true\nhviezdy={\n"0": 3,\n"1": 3,\n"2": 3,\n"3": 3,\n"4": 3,\n"5": 3\n}\n' > "$U/postup.cfg"; printf '[nastavenia]\n\njazyk="sk"\n' > "$U/nastavenia.cfg"
  (HOME=$H XDG_DATA_HOME=$H timeout -s KILL 280 "$G" --headless --max-fps 60 --path . --script "$D/cakaren_spolu_test.gd" -- $k --mpserver=127.0.0.1:$X 2>&1 | grep "LOB ZLE\|LOB niet\|LOB HOTOVO\|SCRIPT ERROR"; rm -rf "$H") & P+=($!); done
wait ${P[@]}; kill $SP; rm -rf "$Z"
