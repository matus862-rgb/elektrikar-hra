#!/bin/bash
# prejde kapitoly ako hráč: materiál, montáž, meranie, rozvádzač aj zapájanie cez obrazovky; ui_vsetky.sh [čísla kapitol]
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"; L=/tmp/testy; mkdir -p $L; : > $L/ui_vsetky.txt
for n in ${@:-1 2 3 4 5 6 7 8 9 10 11 12 13}; do
  timeout -s KILL 420 "$G" --headless --path . -- --kapitola=$n --hrac_test --cely --ui_meranie --ui_panel --ui_zapoj=vsetko --kroky_log > $L/ui$n.log 2>&1
  echo "$n $(grep -oE 'HT problémy=[0-9]+' $L/ui$n.log | head -1) | $(grep -E 'TEST CELY svetlá' $L/ui$n.log | tail -1 | grep -oE 'hotovo=.*') | chyby=$(grep -cE 'TEST UP chyba|nedá zamerať' $L/ui$n.log) err=$(grep -c 'SCRIPT ERROR' $L/ui$n.log)" >> $L/ui_vsetky.txt
done
echo HOTOVO >> $L/ui_vsetky.txt
