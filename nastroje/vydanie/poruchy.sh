#!/bin/bash
# poruchy.sh [n,n,…] – v každom dome vyrobí nočné poruchy s danými poradovými číslami a nechá ich opraviť
# automatického hráča (len podľa rady na obrazovke). Predvolene jedna, dve aj tri chyby naraz.
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"; export N=${1:-0,1,2,5,9}; export L=${L:-/tmp/testy}; mkdir -p $L
f(){ timeout ${GT:-400} "$G" --headless --path . -- --kapitola=$1 --porucha_test=$N --jazyk=${JZK:-sk} > $L/por_$1.txt 2>&1
  echo "$1: $(grep -E 'TEST PORUCHY' $L/por_$1.txt) err=$(grep -c 'SCRIPT ERROR' $L/por_$1.txt)"; grep -E "POR zle|RADA zle|SCRIPT ERROR" -A1 $L/por_$1.txt | cut -c1-260 | head -4; }
export -f f; seq 1 $KAPITOL | xargs -P 2 -I{} bash -c 'f {}'
