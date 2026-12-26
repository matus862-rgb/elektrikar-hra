#!/bin/bash
# po_chaose.sh "semená" [kapitoly] – náhodné vyčíňanie a potom dokončenie kapitoly podľa rady; /tmp/testy/po_chaose.txt
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"; L=/tmp/testy; mkdir -p $L; export L KROKY=${KROKY:-250}; S=${1:-1}; shift; : > $L/po_chaose.txt
j(){ n=${1%%:*}; s=${1##*:}; timeout -s KILL 400 "$G" --headless --path . -- --kapitola=$n --chaos=$KROKY --seed=$s --po_chaose --jazyk=sk > $L/pch_${n}_$s.log 2>&1
  echo "$n/$s $(grep 'TEST PCH' $L/pch_${n}_$s.log | cut -c10-500) err=$(grep -c 'SCRIPT ERROR' $L/pch_${n}_$s.log)"; }
export -f j
for s in $S; do for n in ${@:-$(seq 1 $KAPITOL)}; do echo $n:$s; done; done | xargs -P ${VLAKIEN:-1} -I{} bash -c 'j {}' >> $L/po_chaose.txt
echo HOTOVO >> $L/po_chaose.txt
