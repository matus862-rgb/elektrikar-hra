#!/bin/bash
# akt_test.sh – aktualizácia hry z menu na zlom internete (pomalý, trhaný, zamrznutý, server bez pokračovania, pokazený súbor, chýbajúci súbor)
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); W=$(mktemp -d); mkdir -p $W/srv/godot $W/srv/m
head -c 4000000 /dev/urandom > $W/ElektrikarHra.pck; head -c 300000 /dev/urandom > $W/ElektrikarHra.exe; (cd $W; python3 -I -c "
import zipfile; z=zipfile.ZipFile('srv/godot/hra.zip','w'); [z.write(x) for x in ('ElektrikarHra.pck','ElektrikarHra.exe')]; z.close()"); head -c 900000 /dev/urandom > $W/srv/m/a.jpg
python3 -I - $W/srv <<'P'
import sys,json,hashlib,os
r=sys.argv[1]; json.dump({"hver":"9.9","gnotes":"skúška","packs":[{"f":f,"sha":hashlib.sha256(open(r+'/'+f,'rb').read()).hexdigest(),"size":os.path.getsize(r+'/'+f)} for f in ("m/a.jpg","godot/hra.zip")]},open(r+'/manifest.json','w'))
P
for a in ${@:-pomaly trha mlci bez_casti zly nic}; do I=$W/i_$a; mkdir -p $I/godot; echo '{}' > $I/balik-index.json; P=$((21000 + RANDOM % 9000))
  python3 -I "$D/akt_server.py" $W/srv $P $a > $W/$a.log 2>&1 & SP=$!; sleep 1; echo "== $a"
  timeout 200 "$G" --headless --path "$PROJ" --script "$D/akt_test.gd" -- $I $P 2>&1 | grep -E "AKT|SCRIPT|at:.*gd"; kill $SP; tr '\n' ';' < $W/$a.log; echo
  cmp $I/godot/ElektrikarHra.pck.new $W/ElektrikarHra.pck 2>&1 | cut -c1-90 && ls $I/godot $I/m | tr '\n' ' '; echo; done; rm -rf "$W"
