#!/bin/bash
# hotove_domy.sh – nechá hru dokončiť každý dom a uloží hotové zapojenie do godot/data/hotove.json.
# Z neho sa vyrábajú nočné poruchy. Spustiť znova, keď sa zmenia prístroje, káble alebo ističe v kapitolách.
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"; D=$(mktemp -d)
for n in $(seq 1 $KAPITOL); do timeout 120 "$G" --headless --path . -- --kapitola=$n --vsetko --vyries --uloz_stav=$D/$n.json --jazyk=sk 2>&1 | grep -q "TEST hotovo=true" || echo "CHYBA: dom $n sa nedokončil"; done
python3 -I - "$D" "$PROJ" <<'P'
import json,sys
D,P=sys.argv[1:3]; kap=json.load(open(P+'/data/kapitoly.json')); out=[]
cele=lambda x: int(x) if isinstance(x,float) and x==int(x) else ([cele(y) for y in x] if isinstance(x,list) else ({k:cele(v) for k,v in x.items()} if isinstance(x,dict) else x))
for i,k in enumerate(kap):
    s=json.load(open(f'{D}/{i+1}.json')); assert s['i']==i
    for j,m in enumerate([m for m in k['mounts'] if m['acc']=='sw6']): s['vyp'][m['id']]=j==0   # striedavé: svieti, keď je prepnutý jeden
    for m in k['mounts']:
        if m['acc'] in ('pir','wbox'): s['vyp'][m['id']]=True   # snímač svieti, auto sa nabíja
        if m['acc'] in ('tlac','styk'): s['vyp'][m['id']]=False
    out.append(cele({x:s[x] for x in ['allW','bh','i','kable','kryt','mods','namontovane','odiz','rt','tp','vyp','wg','wgid']}))
t='[\n'+',\n'.join(json.dumps(x,ensure_ascii=False,separators=(',',':'),sort_keys=True) for x in out)+'\n]\n'
open(P+'/data/hotove.json','w',encoding='utf-8').write(t); print('hotove.json',len(t),'B',[x['vyp'] for x in out])
P
rm -rf $D
