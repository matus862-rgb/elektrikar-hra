#!/bin/bash
# overí server tak, ako ho vidí spúšťač: číta zo zoznamu len prvých 65 536 bajtov a stiahne balík hry
. "$(dirname "$0")/cesty.sh"; H=$(git -C "$KOREN" rev-parse HEAD); U=https://raw.githubusercontent.com/matus862-rgb/elektrikar-hra
for i in $(seq 1 40); do n=0; for j in 1 2 3; do curl -s $U/main/manifest.json | cmp -s - "$KOREN/manifest.json" && n=$((n+1)); done; [ $n = 3 ] && break; sleep 12; done
curl -s $U/main/manifest.json | head -c 65536 > /tmp/m.json; curl -s $U/$H/godot/hra.zip -o /tmp/over.zip
python3 - <<'P'
import json,hashlib
m=json.load(open('/tmp/m.json',encoding='utf8')); p=[x for x in m['packs'] if x['f']=='godot/hra.zip'][0]
print('zoznam sa dá prečítať, súborov',len(m['packs'])); print('balík hry', 'SEDÍ' if hashlib.sha256(open('/tmp/over.zip','rb').read()).hexdigest()==p['sha'] else 'NESEDÍ')
P
