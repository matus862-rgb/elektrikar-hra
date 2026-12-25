# Jediné miesto, ktoré zapisuje manifest.json. Spúšťače (aj tie, čo už ľudia majú) z neho čítajú
# najviac 65 536 bajtov – väčší zoznam sa odreže a aktualizácia skončí chybou „nedá sa spojiť so serverom“.
import json, os
KOREN = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
P = KOREN + '/manifest.json'
HIST = KOREN + '/nastroje/novinky-historia.txt'
STROP = 63000
def nacitaj(): return json.load(open(P, encoding='utf8'))
def uloz(m):
    r = m.get('gnotes', '').split('\n')
    # v zozname ostáva len pár posledných noviniek, celá história je v nastroje/novinky-historia.txt
    while len('\n'.join(r).encode()) > 2600 and len(r) > 1: r.pop()
    m['gnotes'] = '\n'.join(r)
    hl = {k: v for k, v in m.items() if k != 'packs'}
    s = json.dumps(hl, ensure_ascii=False, separators=(',', ':'))[:-1] + ',"packs":[\n' + ',\n'.join(json.dumps(p, ensure_ascii=False, separators=(',', ':')) for p in m['packs']) + '\n]}\n'
    assert json.loads(s) == m
    n = len(s.encode())
    if n > STROP: raise SystemExit('STOP: manifest má %d B, spúšťač prečíta len 65536 B' % n)
    open(P, 'w', encoding='utf8').write(s)
    print('manifest %d B zo %d' % (n, STROP))
def dalsia_verzia():
    # číslo verzie hry: každé vydanie +1 (1.130 → 1.131 …), ukazuje ho menu vpravo dole a zoznam noviniek
    import re
    f = KOREN + '/godot/project.godot'; t = open(f, encoding='utf8').read()
    a, b = re.search(r'config/version="(\d+)\.(\d+)"', t).groups()
    n = int(a) * 1000 + int(b) + 1
    v = '%d.%03d' % (n // 1000, n % 1000)
    open(f, 'w', encoding='utf8').write(re.sub(r'config/version="[^"]*"', 'config/version="%s"' % v, t, count=1))
    return v
