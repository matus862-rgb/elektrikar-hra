#!/bin/bash
# kontrola.sh [čísla kapitol] – doplnkové skúšky, ktoré nie sú v regres.sh: údaje kapitoly, texty v obrázkoch v šiestich
# jazykoch, voľne ležiace veci, zameriavanie krížikom, vyhadzovanie vecí, menu v každom jazyku. Výsledok /tmp/testy/kontrola.txt
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"; L=/tmp/testy; mkdir -p $L; O=$L/kontrola.txt; : > $O; export L
k(){ n=$1; m=$2; shift 2; timeout -s KILL 400 "$G" --headless --path . -- --kapitola=$n --jazyk=${JZK:-sk} "$@" > $L/k_${m}_$n.log 2>&1; }
jedna(){ n=$1
  k $n audit --vsetko --audit;              echo "$n audit: $(grep -E 'TEST AUDIT kapitola' $L/k_audit_$n.log | cut -c1-300)"
  k $n fit --vsetko --text_fit;    echo "$n texty v obrázkoch: $(grep -E 'TEST FIT hotovo' $L/k_fit_$n.log)"; grep -E "TEST FIT (sk|cs|de|en|pl|hu)" $L/k_fit_$n.log | sort -u | head -12 | cut -c1-220
  k $n vzn --vznasanie;            grep -E "<<<" $L/k_vzn_$n.log | sed "s/^/$n vznáša sa: /" | cut -c1-200
  k $n zam --zamer_test;           echo "$n zameranie: $(grep -E 'TEST ZAMER (spolu|\[)' $L/k_zam_$n.log | tr '\n' ' ' | cut -c1-500)"
  k $n vyh --vyhod_test;           echo "$n vyhodenie: $(grep -E 'TEST VYH' $L/k_vyh_$n.log | tail -1 | cut -c1-300)"
  k $n jaz --vsetko --vyries --jazyk_test --kabel_popis; echo "$n popisy káblov: $(grep -E 'netrafené' $L/k_jaz_$n.log)"
  e=$(cat $L/k_*_$n.log | grep -c 'SCRIPT ERROR'); [ $e = 0 ] || { echo "$n CHYBY SKRIPTU: $e"; grep -h -A2 'SCRIPT ERROR' $L/k_*_$n.log | sort | uniq -c | sort -rn | head -6; }; }
export -f k jedna
echo ${@:-$(seq 1 $KAPITOL)} | tr ' ' '\n' | xargs -P ${VLAKIEN:-1} -I{} bash -c 'jedna {}' >> $O
echo HOTOVO >> $O
