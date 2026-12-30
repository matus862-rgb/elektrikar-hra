#!/bin/bash
# opica.sh kroky od do – nezbední hráči (náhodné klikanie a klávesy od menu cez izby a dedinu; párni aj dokončujú kapitoly); /tmp/testy/opica.txt
#   NERV=1  dvojkliky a prerušenia  ZLE=1   každý má náhodne pokazené uloženie a nastavenia (kaz_ulozenie.py)       FPS=n   rýchlosť hry (predvolene 60)   POR=1  v domoch s nočnou poruchou
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); L=/tmp/testy; mkdir -p $L; O=$L/opica${POR:+_por}${ZLE:+_zle}${NERV:+_nerv}${FPS:-}.txt; : > $O; W=$(mktemp -d); mkdir -p "$W/vzor/rozohrane"
printf '[postup]\n\nodomknute=17\nposledna=10\ndedina_videna=true\nhviezdy={\n"0": 3,\n"1": 2,\n"4": 3\n}\nhrdina={\n"meno": "Ela",\n"zena": true\n}\nporuchy={\n"n": 2,\n"posl": 4,\n"hv": 5\n}\n' > "$W/vzor/postup.cfg"; cp "$W/vzor/postup.cfg" "$W/vzor/postup_zaloha.cfg"
printf '[nastavenia]\n\njazyk="sk"\nhlasitost=80.0\nkvalita=2\ncela=false\nfov=60.0\nklavesy={\n"beh": 4194325\n}\n' > "$W/vzor/nastavenia.cfg"
jeden(){ s=$1; H=$W/$s; U="$H/godot/app_userdata/Elektrikár"; mkdir -p "$H/godot/app_userdata"; if [ -n "$ZLE" ]; then python3 -I "$D/kaz_ulozenie.py" "$W/vzor" "$U" $s > $L/opica_kaz_$s.txt; else cp -r "$W/vzor" "$U"; fi
  cd "$PROJ"; HOME=$H XDG_DATA_HOME=$H timeout -s KILL 900 "$G" --headless --path . --script "$D/zakony_test.gd" --fixed-fps ${FPS:-60} -- --opica=$2 --seed=$s $([ $((s % 2)) = 0 ] && echo --opica_dorob) ${NERV:+--opica_nervozna} ${POR:+--opica_od=$((s % 17)) --opica_porucha=$s} --mpserver=127.0.0.1:9 > $L/opica_$s.log 2>&1; k=$?
  echo "$s koniec=$k $(grep -oE 'kroky=[0-9]+ hlásení=[0-9]+ zle=[0-9]+' $L/opica_$s.log) skript=$(grep -c 'SCRIPT ERROR' $L/opica_$s.log) zákon=$(grep -c '^ZAKON' $L/opica_$s.log)" >> $O; rm -rf "$H"; }
export -f jeden; export W L O D ZLE FPS NERV POR; seq $2 $3 | xargs -P ${PAR:-2} -I{} bash -c "jeden {} $1"; rm -rf "$W"; echo HOTOVO >> $O
