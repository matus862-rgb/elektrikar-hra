#!/bin/bash
# vydanie: vydaj.sh "poznámka pre hráčov" "správa commitu"
. "$(dirname "$0")/cesty.sh"; set -e; D=$(dirname "$(readlink -f "$0")")
[ -f /tmp/export/ElektrikarHra.exe ] || (cd /tmp/export && unzip -qo "$KOREN/godot/hra.zip" ElektrikarHra.exe)
cp /tmp/export/ElektrikarHra.pck /tmp/export/predosly.pck 2>/dev/null || true
VER=$(python3 -c "import sys; sys.path.insert(0,'$D'); import zoznam; print(zoznam.dalsia_verzia())"); echo "verzia $VER"
grep -q "\"$VER\"" "$KOREN/godot/skripty/novinky.gd" || echo "POZOR: v skripty/novinky.gd chýba zoznam noviniek pre $VER"
cd "$KOREN/godot"; timeout 300 "$G" --headless --path . --export-pack "Windows" /tmp/export/ElektrikarHra.pck >/dev/null 2>&1
cd /tmp/export && rm -f hra.zip && zip -q -9 hra.zip ElektrikarHra.exe ElektrikarHra.pck && cp hra.zip "$KOREN/godot/hra.zip"
cd "$KOREN"
NOTE="Verzia $VER: $1" VER="$VER" D="$D" python3 - <<'P'
import hashlib,os,sys
sys.path.insert(0,os.environ['D'])
import zoznam
m=zoznam.nacitaj(); b=open('godot/hra.zip','rb').read()
p=[x for x in m['packs'] if x['f']=='godot/hra.zip']; assert len(p)==1
p[0]['sha']=hashlib.sha256(b).hexdigest(); p[0]['size']=len(b)
m['hver']=os.environ['VER']
m['gnotes']=os.environ['NOTE']+'\n'+m.get('gnotes','')
h=open(zoznam.HIST,encoding='utf8').read(); open(zoznam.HIST,'w',encoding='utf8').write(os.environ['NOTE']+'\n'+h)
zoznam.uloz(m)
for x in m['packs']:
    assert hashlib.sha256(open(x['f'],'rb').read()).hexdigest()==x['sha'], x['f']
P
git add -A; git commit -qm "$2

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
git push -q; git log --oneline -1; bash "$D/over_server.sh"
