# pridá alebo aktualizuje položky "packs" v manifest.json: manifest_pack.py balik/modely/x.glb ...
import hashlib, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import zoznam
os.chdir(zoznam.KOREN); m = zoznam.nacitaj()
for f in sys.argv[1:]:
    b = open(f, 'rb').read(); e = {'f': f, 'sha': hashlib.sha256(b).hexdigest(), 'size': len(b)}
    for p in m['packs']:
        if p['f'] == f: p.update(e); break
    else:
        idx = max([i for i, p in enumerate(m['packs']) if p['f'].startswith(os.path.dirname(f) + '/')] or [len(m['packs']) - 1]); m['packs'].insert(idx + 1, e)
    print(e)
zoznam.uloz(m)
