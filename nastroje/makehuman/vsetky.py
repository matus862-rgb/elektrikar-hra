# Špecifikácie všetkých obyvateľov Lipovca pre mh_postava.py (podľa klient.gd VZHLADY)
import json, sys, os
sys.path.insert(0, '/home/claude/mh')
EYE = '/home/claude/makehumancommunity/makehuman/makehuman/data/eyes/materials/brown_eye.png'
def hx(c, k=1.0):
    return [round(((c >> 16) & 255) / 255 * k, 3), round(((c >> 8) & 255) / 255 * k, 3), round((c & 255) / 255 * k, 3)]
PLET = [0xf3d3bf, 0xe2b598, 0xc98f6b, 0x9b6646, 0x65412c, 0xf8e3d6, 0xd9a77e]
# obyvatelia: teplejšia a o kúsok tmavšia pleť (svetlé odtiene na svetle vybledli do biela), ako PLET_MH v hre
PLET_MH = [0xdaab8f, 0xca9472, 0xb27a56, 0x8a583c, 0x593826, 0xe2b8a1, 0xc08d64]
def vek(r):
    return round((r - 1) / 48 if r < 25 else (r - 25) / 130 + 0.5, 4)
def zaklad(muz, roky, vaha, svaly, vyska, plet, seed, cup=0.5, pevnost=0.5):
    return {'mh': {'gender': 1.0 if muz else 0.0, 'age': vek(roky), 'weight': vaha, 'muscle': svaly, 'height': vyska,
                   'proportions': 0.5, 'cup': cup, 'firmness': pevnost},
            'koza': hx(PLET_MH[plet], 0.98), 'seed': seed, 'pery': 0.35 if muz else 0.5}
OCI = {0: [0.33, 0.22, 0.13], 1: [0.36, 0.5, 0.62], 2: [0.36, 0.42, 0.3], 3: [0.42, 0.47, 0.52], 4: [0.25, 0.17, 0.1]}
def oci(c=0):
    return {'mhclo': 'eyes/high-poly/high-poly.mhclo', 'meno': 'Oci', 'textura': EYE, 'alfa': 'MASK', 'drsnost': 0.15, 'max_tex': 512, 'duhovka': OCI[c]}
def obocie(c, typ='eyebrow001'):
    return {'mhclo': 'eyebrows/%s/%s.mhclo' % (typ, typ), 'meno': 'Obocie', 'farba': c, 'max_tex': 256}
def vlasy(cesta, c):
    return {'mhclo': 'hair/' + cesta, 'meno': 'Vlasy', 'farba': c, 'max_tex': 1024}
def kus(cesta, meno, c=None, vrstva=0, bez_vzoru=False, mx=1024, **kw):
    d = {'mhclo': cesta, 'meno': meno, 'max_tex': mx}
    if c: d['farba'] = c
    if vrstva: d['vrstva'] = vrstva
    if bez_vzoru: d['bez_vzoru'] = True
    d.update(kw)
    return d
SIVE = [0.66, 0.65, 0.63]; BIELE = [0.84, 0.82, 0.78]
ZLTA = [0.93, 0.84, 0.12]; STRIEBRO = [0.82, 0.83, 0.82]
P = {}
# pani Hrušová – vdova, kardigan, dlhá sukňa, drdol, okuliare
P['h'] = zaklad(False, 72, 0.62, 0.35, 0.42, 0, 3, 0.55, 0.2)
P['h']['doplnky'] = [{'typ': 'satka', 'farba': hx(0x7d2b2b, 1.1), 'bodky': [0.9, 0.88, 0.82]},
                     {'typ': 'zastera', 'na': 'Sukna', 'farba': hx(0x34528a, 0.9)}]
P['h']['oblecenie'] = [oci(3), obocie(SIVE),
    kus('top/toigo_fisherman_sweater/toigo_fisherman_sweater.mhclo', 'Sveter', hx(0x6b5873, 1.15), 1),
    kus('bottom/toigo_long_full_skirt/toigo_long_full_skirt.mhclo', 'Sukna', hx(0x3a3431, 1.1), bez_vzoru=True, struktura=0.35, vzor_r=24),
    kus('shoes/shoes02/shoes02.mhclo', 'Topanky', hx(0x2b2421)),
    kus('glasses/spamrakuen_tbm_glasses_frames_01', 'Okuliare', mx=256)]
# pán Kováč – sveter s golierom košele, nohavice, fúzy
P['k'] = zaklad(True, 68, 0.6, 0.45, 0.5, 1, 11)
P['k']['oblecenie'] = [oci(0), obocie(SIVE, 'eyebrow006'), vlasy('short02/short02.mhclo', SIVE),
    kus('facial_hair/moustache_viking', 'Fuzy', SIVE, mx=512),
    kus('outfit/male_casualsuit03', 'Kosela', None, 0, prefarbi=[{'nad': 0.4, 'farba': hx(0xd8d2c2)}, {'pod': 0.4, 'farba': hx(0x3b404b, 1.15)}]),
    kus('top/toigo_fisherman_sweater', 'Sveter', hx(0x55653f, 1.1), 1),
    kus('shoes/shoes01', 'Topanky', hx(0x4a3324))]
# veliteľ Peter – zásahová kombinéza DHZ, čižmy
P['p'] = zaklad(True, 42, 0.6, 0.65, 0.5, 2, 17)
P['p']['oblecenie'] = [oci(2), obocie(hx(0x3b2a20), 'eyebrow007'), vlasy('short01/short01.mhclo', hx(0x4a3020)),
    kus('outfit/male_worksuit01', 'Kombineza', hx(0x1f2b40, 1.15), bez_vzoru=True, struktura=0.6, vzor_r=16,
        pasy=[{'od': 2.9, 'do': 3.35, 'farba': ZLTA}, {'od': 3.02, 'do': 3.2, 'farba': STRIEBRO},
              {'od': -6.3, 'do': -5.85, 'farba': ZLTA}, {'od': -6.18, 'do': -6.0, 'farba': STRIEBRO}]),
    kus('shoes/toigo_ankle_boots_male', 'Cizmy', hx(0x141414))]
# pani Gregušová – trvalá, sveter, sukňa, gumáky
P['g'] = zaklad(False, 70, 0.7, 0.3, 0.35, 0, 23, 0.6, 0.2)
P['g']['oblecenie'] = [oci(1), obocie(SIVE), vlasy('toigo_curled_under_bob/toigo_curled_under_bob.mhclo', BIELE),
    kus('top/toigo_fisherman_sweater', 'Sveter', hx(0x5e3f34), 1),
    kus('bottom/toigo_long_full_skirt', 'Sukna', hx(0x463d3b, 1.2), bez_vzoru=True, struktura=0.35, vzor_r=24),
    kus('shoes/culturalibre_hero_boots_1', 'Gumaky', hx(0x2c4a36, 1.3), bez_vzoru=True)]
# starostka Mária – kostým, mikádo
P['m'] = zaklad(False, 48, 0.5, 0.45, 0.5, 1, 29)
P['m']['oblecenie'] = [oci(4), obocie(hx(0x4a3020), 'eyebrow001'), vlasy('toigo_inverted_bob/toigo_inverted_bob.mhclo', hx(0x7a5530)),
    kus('outfit/toigo_female_suit', 'Kostym', hx(0x7a2c43, 1.2)),
    kus('shoes/toigo_ballet_flats', 'Topanky', hx(0x161616))]
# farár Anton – čierny oblek, okuliare
P['a'] = zaklad(True, 66, 0.45, 0.35, 0.45, 0, 31)
P['a']['oblecenie'] = [oci(3), obocie(SIVE, 'eyebrow006'), vlasy('short04/short04.mhclo', SIVE),
    kus('outfit/male_elegantsuit01', 'Oblek', [0.1, 0.1, 0.11], bez_vzoru=True, struktura=0.6, vzor_r=16),
    kus('dress/crude_gown', 'Reverenda', [0.075, 0.075, 0.085], 1, bez_vzoru=True),
    kus('shoes/shoes01', 'Topanky', [0.07, 0.07, 0.07]),
    kus('glasses/spamrakuen_tbm_glasses_frames_01', 'Okuliare', mx=256)]
# riaditeľka Zuzana – šaty, kardigan (sveter), drdol, okuliare
P['z'] = zaklad(False, 40, 0.4, 0.45, 0.5, 5, 37)
P['z']['oblecenie'] = [oci(2), obocie(hx(0x2a1d16), 'eyebrow001'), vlasy('toigo_blunt_bob', hx(0x3a2418)),
    kus('dress/shift_dress', 'Saty', hx(0x34343e, 1.2), bez_vzoru=True, vzor_r=16),
    kus('top/toigo_fisherman_sweater', 'Sveter', hx(0x2d5c68, 1.2), 1),
    kus('shoes/toigo_ballet_flats', 'Topanky', hx(0x231c1a)),
    kus('glasses/spamrakuen_tbm_glasses_frames_01', 'Okuliare', mx=256)]
# Lucia – tričko, rifle, tenisky, chvost
P['l'] = zaklad(False, 25, 0.4, 0.5, 0.5, 1, 41, 0.5, 0.6)
P['l']['oblecenie'] = [oci(1), obocie(hx(0x8c6a40), 'eyebrow001'), vlasy('ponytail01/ponytail01.mhclo', hx(0xcfa75c)),
    kus('outfit/female_casualsuit01', 'Suprava', None, prefarbi=[{'nad': 0.4, 'farba': hx(0xc79aa2), 'bez_vzoru': True}]),
    kus('shoes/shoes03', 'Tenisky', hx(0xeeeeea), pod_odev=True)]
# gazda Jano – poľovnícka bunda, košeľa, rifle, baretka, gumáky, fúzy
P['j'] = zaklad(True, 62, 0.65, 0.6, 0.5, 2, 43)
P['j']['oblecenie'] = [oci(0), obocie(SIVE, 'eyebrow006'), vlasy('short04/short04.mhclo', SIVE),
    kus('facial_hair/moustache_viking', 'Fuzy', SIVE, mx=512),
    kus('hat/fedora01', 'Klobuk', hx(0x4c4641, 0.8), mx=512),
    kus('outfit/male_casualsuit05', 'Odev', None, prefarbi=[{'pod': 0.4, 'farba': hx(0x4a4136, 1.1)}]),
    kus('shoes/toigo_ankle_boots_male', 'Cizmy', hx(0x2b2520, 1.2))]
# majster Ondrej – montérky
P['O'] = zaklad(True, 70, 0.6, 0.45, 0.5, 1, 47)
P['O']['oblecenie'] = [oci(0), obocie(SIVE, 'eyebrow006'), vlasy('short02/short02.mhclo', SIVE),
    kus('facial_hair/moustache_viking', 'Fuzy', SIVE, mx=512),
    kus('outfit/male_worksuit01', 'Monterky', bez_nohy='r'),
    kus('shoes/toigo_ankle_boots_male', 'Topanky', hx(0x2a211c), bez_nohy='r')]
# deti zo škôlky
for k_, muz, roky, plet, seed, c_h, c_v, vl in [('d1', False, 7, 0, 53, 0xd94b5a, 0xcfa75c, 'ponytail01/ponytail01.mhclo'),
                                              ('d2', True, 7, 1, 59, 0x2f7fd6, 0x5b3b22, 'short02/short02.mhclo'),
                                              ('d3', True, 6, 2, 61, 0xf0c330, 0x2a1d16, 'short02/short02.mhclo')]:
    P[k_] = zaklad(muz, roky, 0.5, 0.5, 0.65, plet, seed)
    P[k_]['oblecenie'] = [oci(1 if k_ == 'd1' else 0), obocie(hx(c_v, 0.8), 'eyebrow001'), vlasy(vl, hx(c_v)),
        kus('outfit/male_casualsuit04' if muz else 'outfit/female_casualsuit01', 'Odev', None, prefarbi=[{'nad': 0.4, 'farba': hx(c_h), 'bez_vzoru': True}]),
        kus('shoes/shoes03', 'Tenisky', hx(0xeeeeea))]
if __name__ == '__main__':
    import mh_postava as M
    kto = sys.argv[1:] or list(P)
    for k_ in kto:
        json.dump(P[k_], open('/home/claude/mh/spec/%s.json' % k_, 'w'), indent=1, ensure_ascii=False)
        print('==', k_)
        M.postav(P[k_], '/home/claude/mh/out/clovek_%s.glb' % k_)
