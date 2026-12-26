#!/bin/bash
# menu_kontrola.sh [kroky] – náhodné klikanie v menu a v hre s dohratým príbehom v každom jazyku;
# hlási chyby skriptu, nepreložené nápisy a texty, ktoré sa nezmestia. Výsledok /tmp/testy/menu.txt
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"; L=/tmp/testy; mkdir -p $L; export L KROKY=${1:-150}; : > $L/menu.txt
j(){ s=$1; D=$(mktemp -d); U="$D/godot/app_userdata/Elektrikár"; mkdir -p "$U"
  printf '[nastavenia]\n\njazyk="%s"\n' $s > "$U/nastavenia.cfg"
  python3 -I -c "
import sys,json; K=int(sys.argv[2]); hv={str(i):[3,2,3,1][i%4] for i in range(K)}
open(sys.argv[1]+'/postup.cfg','w').write('[postup]\n\nodomknute=12\nposledna=11\ndedina_videna=true\nhviezdy='+json.dumps(hv)+'\n')" "$U" $KAPITOL
  for sem in ${SEMENA:-1 2}; do HOME=$D XDG_DATA_HOME=$D XDG_CONFIG_HOME=$D XDG_CACHE_HOME=$D timeout -s KILL 500 "$G" --headless --path . -- --menu_chaos=$KROKY --seed=$sem --texty --pretec --jazyk=$s > $L/menu_${s}_$sem.log 2>&1
  echo "$s/$sem $(grep -c '^TEST MC [0-9]' $L/menu_${s}_$sem.log) krokov, hotové=$(grep -c 'TEST MC hotové' $L/menu_${s}_$sem.log), chyby skriptu=$(grep -c 'SCRIPT ERROR' $L/menu_${s}_$sem.log)"
  grep -hE "TEST PRETEK|TEST TEXT" $L/menu_${s}_$sem.log | sort -u | cut -c1-220; grep -h -A2 "SCRIPT ERROR" $L/menu_${s}_$sem.log | sort | uniq -c | head -8; done; rm -rf "$D"; }
export -f j
echo "${JAZYKY:-sk cs de en pl hu}" | tr ' ' '\n' | xargs -P ${VLAKIEN:-1} -I{} bash -c 'j {}' >> $L/menu.txt
echo HOTOVO >> $L/menu.txt
