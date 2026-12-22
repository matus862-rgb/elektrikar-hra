# Postava hráča (a spoluhráča) ako skladačka: základ (telo + odev) pre pohlavie × stavbu × odev,
# kúsky (vlasy, brady, okuliare) pre pohlavie; textúry zdieľané, farby dodá hra.
import json, sys, os, copy
sys.path.insert(0, '/home/claude/mh')
import numpy as np
from PIL import Image
import mh_postava as M
import vsetky as V

OUT = '/home/claude/mh/hrac_out'
M.Glb.zdielane = OUT + '/tex'
M.Glb.zdielane_rel = 'modely/hrac/tex/'
NEUTR = [0.85, 0.85, 0.85]
STAVBY = [(0.36, 0.42), (0.5, 0.5), (0.72, 0.62)]    # (váha, svaly)

def telo(zena, stavba):
    v_, s_ = STAVBY[stavba]
    sp = V.zaklad(not zena, 32, v_, s_, 0.5, 5, 7 if zena else 9, 0.5, 0.55)
    sp['koza'] = V.hx(V.PLET[5], 0.92)      # základ na prefarbenie, odtieň dodá hra
    sp['tint_koza'] = 'plet'
    sp['kluc_koza'] = 'koza_' + ('z' if zena else 'm')
    sp['koza_raz'] = True
    return sp

def oci_obocie(zena):
    o = V.oci(0); o['kluc'] = 'oci_0'
    ob = V.obocie(NEUTR, 'eyebrow001' if zena else 'eyebrow006'); ob['kluc'] = 'obocie_' + ('z' if zena else 'm'); ob['tint'] = 'vlasy'
    return [o, ob]

TOPANKY = {'mhclo': 'shoes/toigo_ankle_boots_male', 'meno': 'Topanky', 'farba': V.hx(0x3a2a20), 'kluc': 'topanky', 'max_tex': 512}

def odev(i, zena):
    if i == 0:   # montérková bunda + nohavice
        return [{'mhclo': 'outfit/male_casualsuit05', 'meno': 'Odev', 'oblasti': 'bunda', 'kluc': 'odev0', 'pas': 0.3}, dict(TOPANKY)], []
    if i == 1:   # laclové nohavice + tričko
        return [{'mhclo': 'outfit/male_worksuit01', 'meno': 'Odev', 'oblasti': 'lacle', 'kluc': 'odev1'}, dict(TOPANKY)], []
    # reflexná vesta cez tričko, pracovné nohavice
    tr = 'top/crude_female_tshirt' if zena else 'top/male_crude_tshirt'
    return [{'mhclo': tr, 'meno': 'Tricko', 'farba': NEUTR, 'bez_vzoru': True, 'tint': 'tricko', 'kluc': 'tricko_' + ('z' if zena else 'm'), 'vrstva': 2.2 if zena else 1, 'bez_mazania': True},
            {'mhclo': 'bottom/cortu_cargo_pants', 'meno': 'Nohavice', 'farba': NEUTR, 'bez_vzoru': True, 'tint': 'nohavice', 'kluc': 'nohavice'},
            dict(TOPANKY)], [{'typ': 'vesta', 'na': 'Tricko', 'kluc': 'vesta', 'farba': [0.8, 0.9, 0.24]}]

VLASY = {0: 'short02', 1: 'cortu_short_messy_hair', 2: 'bob02', 3: 'long01', 4: 'braid01', 5: 'ponytail01',
         7: 'afro01', 8: 'ponytail01', 9: 'short03'}
BRADY = {2: 'moustache_viking', 3: 'beard_viking', 4: 'beard_viking'}
OKUL = {1: 'toigo_round_glasses_leopard', 2: 'spamrakuen_tbm_glasses_frames_01', 3: 'crude_lab_glasses'}

def kusy(zena):
    out = []
    g = 'z' if zena else 'm'
    for u, h in VLASY.items():
        for cap in (False, True):
            if cap and u in (0, 1, 7, 9):
                h = 'short02'   # krátke účesy pod čiapkou: čistý krátky zostrih, nie rozstrapkané zvyšky
            it = {'mhclo': 'hair/' + h, 'meno': 'Vlasy', 'farba': NEUTR, 'tint': 'vlasy', 'kluc': 'vlasy_%s' % h, 'max_tex': 1024}
            if u == 8:   # drdol: z chvosta len časť na hlave, uzol pridá hra
                it['orez'] = {'ref': 'head', 'y_min': 0.0}
            if cap:
                o = dict(it.get('orez', {}))
                o.update({'ref': 'l-eye', 'y_max': 0.42})
                if u == 8:
                    o = {'ref': 'l-eye', 'y_max': 0.42}
                it['orez'] = o
            out.append(('vlasy_%s_%d%s' % (g, u, '_c' if cap else ''), [it], []))
    if not zena:
        for b, h in BRADY.items():
            it = {'mhclo': 'facial_hair/' + h, 'meno': 'Brada', 'farba': NEUTR, 'tint': 'vlasy', 'kluc': 'brada_' + h, 'max_tex': 512}
            if b == 4:
                it['orez'] = {'ref': 'mouth', 'x_max': 0.3, 'y_min': -0.95}   # bradka: len na brade, nie visiaci koniec
            out.append(('brada_%s_%d' % (g, b), [it], []))
        out.append(('brada_%s_1' % g, [], [{'typ': 'strnisko', 'kluc': 'strnisko', 'tint': 'vlasy'}]))
    for o, h in OKUL.items():
        it = {'mhclo': 'glasses/' + h, 'meno': 'Okuliare', 'kluc': 'okul_%d' % o, 'max_tex': 512}
        if o == 1:
            it['farba'] = V.hx(0x2a2420)
        out.append(('okuliare_%s_%d' % (g, o), [it], []))
    return out

def oci_textury():
    for i, c in V.OCI.items():
        it = V.oci(i)
        im = Image.open(it['textura']).convert('RGBA')
        a = np.asarray(im, np.float32) / 255.0
        rgb = a[..., :3]
        mx_ = rgb.max(-1); mn_ = rgb.min(-1)
        sat = (mx_ - mn_) / np.maximum(mx_, 1e-3)
        iris = np.clip((sat - 0.25) / 0.2, 0, 1) * np.clip((0.85 - mx_) / 0.15, 0, 1)
        lum = rgb @ np.array([0.3, 0.59, 0.11], np.float32)
        ref = (lum * iris).sum() / max(iris.sum(), 1)
        nove = np.clip(np.array(c, np.float32)[None, None, :] * (lum / max(ref, 0.03))[..., None], 0, 1)
        a[..., :3] = rgb * (1 - iris[..., None]) + nove * iris[..., None]
        Image.fromarray((a * 255).astype(np.uint8), 'RGBA').resize((512, 512), Image.LANCZOS).quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(OUT + '/tex/oci_%d.png' % i)

if __name__ == '__main__':
    co = sys.argv[1:] or ['oci', 'zaklad', 'kusy']
    if 'oci' in co:
        oci_textury()
    if 'zaklad' in co:
        for zena in (False, True):
            for st in range(3):
                for od in range(3):
                    sp = telo(zena, st)
                    ob, dop = odev(od, zena)
                    sp['oblecenie'] = oci_obocie(zena) + ob
                    if od == 2:
                        sp['krk_rezerva'] = 1.25   # koža pri výstrihu trička ostáva (inak by v ňom bola diera)
                        sp['erozia'] = 4
                        sp['zatlac'] = 0.11
                    # montérske rukavice ako z vlastného pohľadu (pod rukávom bundy kratšia manžeta)
                    sp['doplnky'] = list(dop) + [{'typ': 'rukavica', 'strana': x, 'kluc': 'rukavica', 'hrubka': 0.024,
                                                  'manzeta': 0.35 if od == 0 else 0.55} for x in ('_r', '_l')]
                    M.postav(sp, OUT + '/zaklad_%s%d_%d.glb' % ('z' if zena else 'm', st, od))
    if 'ruky' in co:
        # ruky z vlastného pohľadu: predlaktie + ruka v rukavici, s rukávom bundy alebo holé (tričko)
        for zena in (False, True):
            g = 'z' if zena else 'm'
            for rukav in (0, 1):
                for x, st in (('_r', 'p'), ('_l', 'l')):
                    sp = telo(zena, 1)
                    sp['riasy'] = False
                    sp['viecka'] = False
                    sp['oblecenie'] = []
                    if rukav == 0:
                        # rukáv montérkovej bundy s manžetou
                        ruk = {'typ': 'rukav', 'strana': x, 'od': 0.40, 'do': 6.2, 'manzeta': 0.5, 'tint': 'bunda',
                               'volno_s': [0.4, 0.9, 1.3, 2.4, 3.2, 6.2], 'volno': [0.075, 0.08, 0.14, 0.15, 0.17, 0.24], 'min_r': 0.36}
                    else:
                        # krátky rukáv trička nad lakťom
                        ruk = {'typ': 'rukav', 'strana': x, 'od': 3.55, 'do': 6.2, 'manzeta': 0.0, 'tint': 'tricko', 'prstence': 40,
                               'volno_s': [3.5, 6.2], 'volno': [0.10, 0.22], 'presah': 0.5, 'merat_do': 4.4}
                    sp['doplnky'] = [{'typ': 'rukavica', 'strana': x, 'kluc': 'rukavica_%s%s' % (g, st)}, ruk]
                    sp['len_kosti'] = {'kosti': ['upperarm' + x, 'lowerarm' + x] + [n + x for n in M.RUKA_KOSTI], 'min': 0.6,
                                       'ref': 'hand' + x, 'max_vzd': 4.6}
                    M.postav(sp, OUT + '/ruky_%s_%d_%s.glb' % (g, rukav, st))
    if 'kusy' in co:
        for zena in (False, True):
            for meno, ob, dop in kusy(zena):
                sp = telo(zena, 1)
                sp['bez_tela'] = True
                sp['oblecenie'] = ob
                sp['doplnky'] = dop
                M.postav(sp, OUT + '/%s.glb' % meno)
