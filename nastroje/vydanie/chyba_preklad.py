#!/usr/bin/env python3
"""Vypíše texty, ktoré nemajú preklad: z údajov kapitol, textov a zo všetkých JZ.t("…") v skriptoch.
   chyba_preklad.py [--nepouzite]  – s prepínačom aj preklady, ktoré už nikto nepoužíva"""
import json, re, os, sys, glob
D = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', 'godot'))
pre = {j: json.load(open(f'{D}/data/preklady/{j}.json', encoding='utf-8')) for j in ['cs', 'de', 'en', 'pl', 'hu']}
VYNECH = {'id', 'acc', 'wall', 't', 'k', 'in', 'pre', 'need', 'c', 'env', 'floor', 'wtex', 'ctex', 'scena', 'dedina', 'i', 'col', 'tag', 'sw', 'joins', 'panelMounts', 'devs', 'furn', 'wires', 'pterms'}
texty = {}
def chod(o, kde, kluc=''):
    if isinstance(o, str):
        if re.search('[A-Za-zľščťžýáíéúäôňĺŕ]{2}', o): texty.setdefault(o, kde)
    elif isinstance(o, list):
        if kluc in ('intro', 'outro', 'PROLOG') and o and isinstance(o[0], str) and len(o) >= 2:
            chod(o[1], kde); return
        for x in o: chod(x, kde, kluc)
    elif isinstance(o, dict):
        for k, v in o.items():
            if k not in VYNECH: chod(v, kde + '.' + k, k)
for i, k in enumerate(json.load(open(D + '/data/kapitoly.json', encoding='utf-8'))): chod(k, f'kap{i+1}')
t = json.load(open(D + '/data/texty.json', encoding='utf-8'))
for x in t:
    if x == 'PROLOG':
        for r in t[x]: chod(r[1], 'PROLOG')
    else: chod(t[x], x)
def odkoduj(s): return s.replace('\\n', '\n').replace('\\"', '"').replace('\\t', '\t').replace('\\\\', '\\')
vsetko = ''
for f in glob.glob(D + '/skripty/*.gd'):
    src = open(f, encoding='utf-8').read(); vsetko += src
    if os.path.basename(f) in ('trailer.gd',): continue
    for m in re.finditer(r'JZ\.t\(\s*"((?:[^"\\]|\\.)*)"', src): texty.setdefault(odkoduj(m.group(1)), os.path.basename(f))
    # polia viet, ktoré sa prekladajú až pri zobrazení
    if os.path.basename(f) in ('fero.gd', 'klient.gd', 'schema_kresba.gd', 'novinky.gd'):
        for m in re.finditer(r'"((?:[^"\\\n]|\\.){12,})"', src):
            s = odkoduj(m.group(1))
            if ' ' in s and re.search('[ľščťžýáíéúäôňĺŕ]', s) and s[0] not in ':,)]}\'' and not s.startswith('res:'): texty.setdefault(s, os.path.basename(f))
MENA = {'Lipovec', 'Ela', 'Lucia', 'Elektrikár'}      # rovnaké vo všetkých jazykoch
SKUSKY = ['miesto ', 'svorka ', 'chýba materiál', 'montáž sa nepodarila', 'svorka nie je', 'hlavny vyp', 'nič neleží', 'nezdvihlo sa']   # len v testoch
n = 0
for s, kde in texty.items():
    ch = [j for j in pre if s not in pre[j]]
    if ch and s not in MENA and not any(s.startswith(x) for x in SKUSKY) and re.search('[A-Za-zľščťžýáíéúäôňĺŕĽŠČŤŽÝÁÍÉÚ]{2}', s): n += 1; print(f'{kde:22} {",".join(ch):16} {s!r}'[:400])
print('bez prekladu', n, 'z', len(texty))
if '--nepouzite' in sys.argv:
    q = [s for s in pre['en'] if s not in texty and s.replace('\n', '\\n').replace('"', '\\"') not in vsetko]
    print('nepoužité', len(q)); [print('  ', repr(x)[:160]) for x in q]
