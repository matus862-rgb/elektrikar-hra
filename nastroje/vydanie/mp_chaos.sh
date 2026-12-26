#!/bin/bash
# mp_chaos.sh "semená" [kapitoly] – dvaja hráči naraz náhodne vyčíňajú a potom kapitolu spolu dokončia; /tmp/testy/mp_chaos.txt
. "$(dirname "$0")/cesty.sh"; L=/tmp/testy; mkdir -p $L; S=${1:-1}; shift; : > $L/mp_chaos.txt
for s in $S; do for n in ${@:-$(seq 1 $KAPITOL)}; do
  T=${T:-420} "$KOREN/nastroje/vydanie/dvojica.sh" $n --mp_chaos=${KROKY:-120} --seed=$s > $L/mpch_${n}_$s.log 2>&1
  echo "$n/$s $(grep -oE 'TEST MPCH .* kapitola=.*' $L/mpch_${n}_$s.log | cut -c11-420 | sed 's/ kapitola=[0-9]*//' | tr '\n' '|') err=$(grep -c 'SCRIPT ERROR' $L/mpch_${n}_$s.log)" >> $L/mp_chaos.txt; done; done
echo HOTOVO >> $L/mp_chaos.txt
