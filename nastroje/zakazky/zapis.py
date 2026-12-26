"""Zapíše vedľajšie úlohy z tohto priečinka do údajov hry: python3 zapis.py zastavka [zvoncek nabijacka]"""
import json, sys, os, importlib
D = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', 'godot', 'data'))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
PORADIE = ['zastavka', 'zvoncek', 'nabijacka']      # kapitoly 14, 15, 16
k = json.load(open(D + '/kapitoly.json', encoding='utf-8'))[:13]
for n in PORADIE:
    if n in sys.argv[1:]:
        k.append(importlib.import_module(n).K)
open(D + '/kapitoly.json', 'w', encoding='utf-8').write(json.dumps(k, ensure_ascii=False, indent=1))
print('kapitol', len(k), [x['short'] for x in k[13:]])
IT = {
 'pir': {'n': 'Pohybový snímač', 's': 'Snímač', 'd': 'Zapne svetlo, keď sa niekto pohne. Von aj do vlhka (IP44).'},
 'tlac': {'n': 'Tlačidlo zvončeka', 's': 'Tlačidlo', 'd': 'Pustí prúd, len kým ho držíš. Patrí vedľa dverí.'},
 'gong': {'n': 'Gong 230 V', 's': 'Gong', 'd': 'Dvojtónový zvonček na stenu.'},
 'wbox': {'n': 'Nabíjačka na elektromobil', 's': 'Nabíjačka', 'd': 'Nástenná nabíjačka 11 kW na tri fázy.'},
}
t = json.load(open(D + '/texty.json', encoding='utf-8'))
treba = {i['t'] for x in k for i in x['items']}
for x in IT:
    t['IT'].pop(x, None)
    if x in treba:
        t['IT'][x] = IT[x]
open(D + '/texty.json', 'w', encoding='utf-8').write(json.dumps(t, ensure_ascii=False, indent=1) + ('\n' if open(D + '/texty.json').read().endswith('\n') else ''))
