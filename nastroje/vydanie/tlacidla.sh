#!/bin/bash
# tlacidla.sh – každé tlačidlo v menu, v dome, v dedine a v nočnej poruche musí po stlačení viditeľne niečo urobiť (tlacidla_test.gd)
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); cd "$PROJ"
for s in menu dom dedina porucha; do H=$(mktemp -d); U="$H/godot/app_userdata/Elektrikár"; mkdir -p "$U"; printf '[postup]\n\nodomknute=6\nposledna=3\ndedina_videna=true\nhviezdy={\n"0": 3,\n"1": 3,\n"2": 3,\n"3": 2,\n"4": 3,\n"5": 1\n}\n' > "$U/postup.cfg"; printf '[nastavenia]\n\njazyk="sk"\n' > "$U/nastavenia.cfg"
  echo "tlačidlá $s: $(HOME=$H XDG_DATA_HOME=$H timeout -s KILL 900 "$G" --headless --fixed-fps 60 --path . --script "$D/tlacidla_test.gd" -- --mpserver=127.0.0.1:9 --stavy=$s 2>&1 | grep -a "MŔTVE\|TLAC HOTOVO\|SCRIPT ERROR" | sort | uniq -c | tr '\n' ' ')"; rm -rf "$H"; done
