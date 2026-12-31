#!/bin/bash
# cakaren.sh – čo povie čakáreň pri zlom kóde, plnej hre a bez internetu (cakaren_test.gd)
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); X=$((20000 + RANDOM % 20000)); cd "$PROJ"
python3 "$D/mp_server.py" $X 30 > /dev/null 2>&1 & SP=$!; sleep 1
for net in "" 1; do H=$(mktemp -d); U="$H/godot/app_userdata/Elektrikár"; mkdir -p "$U"; printf '[postup]\n\nodomknute=17\nposledna=3\ndedina_videna=true\n' > "$U/postup.cfg"; printf '[nastavenia]\n\njazyk="sk"\n' > "$U/nastavenia.cfg"
  [ -n "$net" ] && export BEZ_NETU=1; echo "$([ -n "$net" ] && echo bez internetu || echo s internetom): $(HOME=$H XDG_DATA_HOME=$H timeout -s KILL 120 "$G" --headless --max-fps 60 --path . --script "$D/cakaren_test.gd" -- --mpserver=127.0.0.1:$([ -n "$net" ] && echo 9 || echo $X) 2>&1 | grep "ok=false\|CAK HOTOVO\|SCRIPT ERROR" | tr '\n' ' ')"; rm -rf $H; done; kill $SP
