import os
# Postava z MakeHuman (CC0): základná sieť hm08 + makro ciele (pohlavie, vek, váha, svaly,
# výška, proporcie, prsia) + oblečenie/vlasy/obočie/oči (.mhclo) + kostra game_engine
# -> jeden .glb so skinom. Použitie: mh_postava.py spec.json vystup.glb
import json, gzip, struct, io, sys, os, math
import numpy as np
from PIL import Image, ImageFilter

MPFB = '/home/claude/makehumancommunity/mpfb2/src/mpfb/data'
MHD = '/home/claude/makehumancommunity/makehuman/makehuman/data'
WARD = '/home/claude/lohanidamodar/makehuman-threejs/data/wardrobe'
CACHE = '/home/claude/mh/cache'
os.makedirs(CACHE, exist_ok=True)


def load_obj(path):
    v = []; vt = []; faces = []; g = None
    for line in open(path, encoding='utf8', errors='ignore'):
        if line.startswith('v '):
            v.append([float(x) for x in line.split()[1:4]])
        elif line.startswith('vt '):
            vt.append([float(x) for x in line.split()[1:3]])
        elif line.startswith('g '):
            g = line.split()[1] if len(line.split()) > 1 else None
        elif line.startswith('f '):
            fv = []; ft = []
            for p in line.split()[1:]:
                s = p.split('/')
                fv.append(int(s[0]) - 1)
                ft.append(int(s[1]) - 1 if len(s) > 1 and s[1] else -1)
            faces.append((fv, ft, g))
    return np.array(v, float), (np.array(vt, float) if vt else np.zeros((0, 2))), faces


_base = None
def base():
    global _base
    if _base is None:
        p = CACHE + '/base.npz'
        v, vt, faces = load_obj(MPFB + '/3dobjs/base.obj')
        groups = {}
        for fv, ft, g in faces:
            groups.setdefault(g, set()).update(fv)
        _base = {'v': v, 'vt': vt, 'faces': faces, 'groups': {k: np.array(sorted(s)) for k, s in groups.items()}}
    return _base


def load_target(rel):
    p = MPFB + '/targets/' + rel + '.target.gz'
    idx = []; d = []
    with gzip.open(p, 'rt') as f:
        for line in f:
            w = line.split()
            if len(w) == 4 and not line.startswith('#'):
                idx.append(int(w[0])); d.append([float(w[1]), float(w[2]), float(w[3])])
    return np.array(idx, int), np.array(d, float).reshape(-1, 3)


def macro_hodnoty(p):
    h = {}
    g = p.get('gender', 0.0)
    h['male'] = g; h['female'] = 1 - g
    a = p.get('age', 0.5)
    if a < 0.5:
        young = max(0.0, (a - 0.1875) * 3.2)
        h.update(old=0.0, baby=max(0.0, 1 - a * 5.333), young=young, child=max(0.0, min(1.0, 5.333 * a) - young))
    else:
        old = max(0.0, a * 2 - 1)
        h.update(child=0.0, baby=0.0, old=old, young=1 - old)
    def tri(x, lo, mid, hi):
        h[hi] = max(0.0, x * 2 - 1); h[lo] = max(0.0, 1 - x * 2)
        if mid: h[mid] = 1 - h[hi] - h[lo]
    tri(p.get('weight', 0.5), 'minweight', 'averageweight', 'maxweight')
    tri(p.get('muscle', 0.5), 'minmuscle', 'averagemuscle', 'maxmuscle')
    tri(p.get('height', 0.5), 'minheight', None, 'maxheight')
    tri(p.get('proportions', 0.5), 'uncommonproportions', None, 'idealproportions')
    tri(p.get('cup', 0.5), 'mincup', 'averagecup', 'maxcup')
    tri(p.get('firmness', 0.5), 'minfirmness', 'averagefirmness', 'maxfirmness')
    h['caucasian'] = 1.0; h['african'] = 0.0; h['asian'] = 0.0
    h['universal'] = 1.0
    return h


def zoznam_cielov():
    out = []
    for sub in ['macrodetails', 'macrodetails/height', 'macrodetails/proportions', 'breast']:
        d = MPFB + '/targets/' + sub
        for f in sorted(os.listdir(d)):
            if f.endswith('.target.gz'):
                out.append(sub + '/' + f[:-10])
    return out


def aplikuj_makro(p):
    b = base()
    v = b['v'].copy()
    h = macro_hodnoty(p)
    pouzite = []
    for rel in zoznam_cielov():
        meno = rel.split('/')[-1]
        tok = meno.split('-')
        if not all(t in h for t in tok):
            continue   # jednotlivé ciele pŕs (breast-dist-…) atď. riadi spec osobitne
        w = 1.0
        for t in tok:
            w *= h[t]
        if w < 1e-4:
            continue
        idx, d = load_target(rel)
        if len(idx):
            v[idx] += d * w
        pouzite.append((rel, round(w, 3)))
    for rel, w in p.get('ciele', {}).items():
        idx, d = load_target(rel)
        if len(idx):
            v[idx] += d * w
    return v, pouzite


def klby(v):
    b = base()
    return {g[6:]: v[ix].mean(0) for g, ix in b['groups'].items() if g and g.startswith('joint-')}


def nacitaj_mhclo(path):
    d = {'refs': [], 'w': [], 'off': [], 'scale': {}, 'delete': set(), 'obj': None, 'mat': None, 'z_depth': 50}
    status = None
    for line in open(path, encoding='utf8', errors='ignore'):
        w = line.split()
        if not w or w[0].startswith('#'):
            continue
        c = w[0][0]
        if c.isdigit() or (c == '-' and len(w[0]) > 1):
            if status == 'v':
                if len(w) == 1:
                    d['refs'].append([int(w[0])] * 3); d['w'].append([1.0, 0, 0]); d['off'].append([0, 0, 0])
                else:
                    d['refs'].append([int(w[0]), int(w[1]), int(w[2])])
                    d['w'].append([float(w[3]), float(w[4]), float(w[5])])
                    d['off'].append([float(w[6]), float(w[7]), float(w[8])])
            elif status == 'd':
                toks = w; i = 0
                while i < len(toks):
                    if i + 2 < len(toks) and toks[i + 1] == '-':
                        d['delete'].update(range(int(toks[i]), int(toks[i + 2]) + 1)); i += 3
                    else:
                        d['delete'].add(int(toks[i])); i += 1
            continue
        if w[0] == '-' and status == 'd':
            continue
        k = w[0]
        if k in ('weights', 'offsets', 'verts', 'delete_verts'):
            status = None
        if k == 'verts':
            status = 'v'
        elif k == 'delete_verts':
            status = 'd'
        elif k in ('x_scale', 'y_scale', 'z_scale'):
            d['scale']['xyz'.index(k[0])] = (int(w[1]), int(w[2]), float(w[3]))
        elif k == 'obj_file':
            d['obj'] = w[1]
        elif k == 'material':
            d['mat'] = w[1]
        elif k == 'z_depth':
            d['z_depth'] = int(w[1])
    d['refs'] = np.array(d['refs'], int); d['w'] = np.array(d['w'], float); d['off'] = np.array(d['off'], float)
    return d


def napasuj(d, v):
    m = np.identity(3)
    for n, (a, b_, den) in d['scale'].items():
        m[n, n] = abs(v[a][n] - v[b_][n]) / den
    r = d['refs']; w = d['w']
    return v[r[:, 0]] * w[:, 0, None] + v[r[:, 1]] * w[:, 1, None] + v[r[:, 2]] * w[:, 2, None] + (m @ d['off'].T).T


def nacitaj_mhmat(path):
    m = {}
    if not path or not os.path.exists(path):
        return m
    for line in open(path, encoding='utf8', errors='ignore'):
        w = line.split()
        if len(w) >= 2 and not w[0].startswith('/') and not w[0].startswith('#'):
            m[w[0]] = w[1:]
    return m


def najdi_obrazok(priecinok, meno):
    if not meno:
        return None
    stem = os.path.splitext(os.path.basename(meno))[0]
    for ext in ['.webp', '.png', '.jpg', '.jpeg']:
        p = os.path.join(priecinok, stem + ext)
        if os.path.exists(p):
            return p
    # tolerancia veľkosti písmen
    for f in os.listdir(priecinok):
        if os.path.splitext(f)[0].lower() == stem.lower() and f.lower().endswith(('.webp', '.png', '.jpg')):
            return os.path.join(priecinok, f)
    return None


# ---------------------------------------------------------------- koža (textúra)

def _sum(shape, oktavy, seed):
    rng = np.random.default_rng(seed)
    out = np.zeros(shape, np.float32)
    amp = 1.0; tot = 0
    for o in range(oktavy):
        s = 2 ** (o + 3)
        n = rng.random((s, s)).astype(np.float32)
        im = Image.fromarray((n * 255).astype(np.uint8)).resize((shape[1], shape[0]), Image.BICUBIC)
        out += np.asarray(im, np.float32) / 255.0 * amp
        tot += amp; amp *= 0.55
    return out / tot


def body_tvare(v):
    """Nos, líca, brada na základnej sieti hm08 (pery majú pevné súradnice z profilu tváre)."""
    from scipy.spatial import cKDTree
    b = base()
    k = klby(v)
    hl = v[b['groups']['body']]
    hl = hl[hl[:, 1] > k['neck'][1] + 0.3]
    nos = hl[np.argmax(hl[:, 2])]
    tree = cKDTree(hl[:, :2])
    def povrch(x, y):
        ix = tree.query_ball_point([x, y], 0.12)
        if not ix:
            return np.array([x, y, 1.0])
        q = hl[ix]
        return q[np.argmax(q[:, 2])]
    return {'nos': nos, 'lice_l': povrch(0.45, k['l-eye'][1] - 0.5), 'lice_r': povrch(-0.45, k['l-eye'][1] - 0.5),
            'brada': povrch(0.0, k['jaw'][1] + 0.05)}


def textura_koze(spec, v, velkost=2048):
    """Rasterizuje telo v UV priestore a farbí podľa polohy na tele (pery, líca, uši, ruky)."""
    b = base(); vt = b['vt']
    k = klby(v)
    W = velkost
    pos = np.zeros((W, W, 3), np.float32); maska = np.zeros((W, W), bool)
    for fv, ft, g in b['faces']:
        if g != 'body' or min(ft) < 0:
            continue
        for tri in ([0, 1, 2], [0, 2, 3]) if len(fv) == 4 else ([0, 1, 2],):
            uv = vt[[ft[i] for i in tri]] * (W - 1)
            uv[:, 1] = (W - 1) - uv[:, 1]
            P = v[[fv[i] for i in tri]]
            x0, y0 = np.floor(uv.min(0)).astype(int); x1, y1 = np.ceil(uv.max(0)).astype(int)
            x0 = max(x0, 0); y0 = max(y0, 0); x1 = min(x1, W - 1); y1 = min(y1, W - 1)
            if x1 < x0 or y1 < y0:
                continue
            xs, ys = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
            (ax, ay), (bx, by), (cx, cy) = uv
            den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
            if abs(den) < 1e-9:
                continue
            l1 = ((by - cy) * (xs - cx) + (cx - bx) * (ys - cy)) / den
            l2 = ((cy - ay) * (xs - cx) + (ax - cx) * (ys - cy)) / den
            l3 = 1 - l1 - l2
            ins = (l1 >= -0.02) & (l2 >= -0.02) & (l3 >= -0.02)
            if not ins.any():
                continue
            pp = l1[..., None] * P[0] + l2[..., None] * P[1] + l3[..., None] * P[2]
            sy = slice(y0, y1 + 1); sx = slice(x0, x1 + 1)
            pos[sy, sx][ins] = pp[ins]
            maska[sy, sx] |= ins
    x, y, z = pos[..., 0], pos[..., 1], pos[..., 2]
    zakl = np.array(spec.get('koza', [0.86, 0.66, 0.55]), np.float32)
    farba = np.ones((W, W, 3), np.float32) * zakl
    def gauss(c, r, sx=1.0, sy=1.0, sz=1.0):
        d2 = ((x - c[0]) / sx) ** 2 + ((y - c[1]) / sy) ** 2 + ((z - c[2]) / sz) ** 2
        return np.exp(-d2 / (r * r))
    from scipy.spatial import cKDTree
    hl = k['head']
    bt = body_tvare(b['v'])   # na základnej (nepretvorenej) sieti – pos je tiež z nej
    oko_l = k['l-eye']; oko_r = k['r-eye']
    cervena = np.array([0.74, 0.36, 0.36], np.float32)
    # pery (hm08: stred úst y≈6.615, dolná pera po 6.48, horná po 6.73, šírka ±0.25 dm)
    ys = 6.615
    hv = np.where(y < ys, 0.135, 0.115)
    tvar = 1.0 - ((y - ys) / hv) ** 2
    sir = 0.25 * np.sqrt(np.clip(tvar, 0, 1)) + 0.02
    pery = np.clip((sir - np.abs(x)) / 0.05, 0, 1) * np.clip(tvar * 3.0, 0, 1) * np.clip((z - 1.15) / 0.12, 0, 1)
    pery = np.asarray(Image.fromarray((pery * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5)), np.float32) / 255
    ps = spec.get('pery', 0.5)
    farba = farba * (1 - pery[..., None] * ps) + cervena * 0.9 * pery[..., None] * ps
    # líca, špička nosa a brada – prekrvenie
    for c, r, sila in [(bt['lice_l'], 0.32, 0.16), (bt['lice_r'], 0.32, 0.16), (bt['nos'], 0.14, 0.08), (bt['brada'], 0.2, 0.06)]:
        gg = gauss(c, r) * sila
        farba = farba * (1 - gg[..., None]) + (zakl * np.array([1.0, 0.74, 0.74])) * gg[..., None]
    usi = ((np.abs(x) > 0.62) & (y > oko_l[1] - 0.6) & (y < oko_l[1] + 0.3) & (z < hl[2] + 0.4) & (z > hl[2] - 0.6)).astype(np.float32)
    usi = np.asarray(Image.fromarray((usi * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4)), np.float32) / 255
    farba = farba * (1 - usi[..., None] * 0.2) + (zakl * np.array([1.0, 0.75, 0.74])) * usi[..., None] * 0.2
    # očné viečka a kruhy pod očami (staroba ich prehĺbi)
    vek = spec.get('mh', {}).get('age', 0.5)
    for o in (oko_l, oko_r):
        g1 = gauss((o[0], o[1] - 0.16, o[2] + 0.12), 0.13, 1.4, 0.7, 1.0) * (0.06 + 0.16 * max(0, vek - 0.5))
        farba = farba * (1 - g1[..., None]) + (zakl * np.array([0.78, 0.66, 0.7])) * g1[..., None]
    # dlane a chodidlá svetlejšie, kĺby prstov a lakte ružovšie
    for meno in ['l-hand', 'r-hand']:
        if meno in k:
            g2 = gauss(k[meno], 0.55) * 0.08
            farba = farba * (1 - g2[..., None]) + (zakl * np.array([1.0, 0.82, 0.8])) * g2[..., None]
    # jemné fľaky a póry
    n1 = _sum((W, W), 6, spec.get('seed', 1))
    n2 = _sum((W, W), 3, spec.get('seed', 1) + 7)
    farba *= (0.95 + 0.1 * n1)[..., None]
    farba = farba * (1 - 0.06 * (n2 - 0.5)[..., None] * np.array([0.0, 1.0, 1.0]))
    farba = np.clip(farba, 0, 1)
    img = (farba * 255).astype(np.uint8)
    # rozliatie za okraje UV ostrovov
    out = img.copy(); m = maska.copy()
    for r in [2, 4, 8, 16, 32]:
        bl = np.asarray(Image.fromarray(np.where(m[..., None], out, 0).astype(np.uint8)).filter(ImageFilter.BoxBlur(r)), np.float32)
        bw = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(r)), np.float32)[..., None] / 255
        nov = (~m) & (bw[..., 0] > 0.01)
        out[nov] = np.clip(bl[nov] / bw[nov], 0, 255).astype(np.uint8)
        m |= nov
    out[~m] = (zakl * 255).astype(np.uint8)
    return Image.fromarray(out)


def pramene(lum, alfa, tvare, uv):
    """Jas vlasov na prefarbenie (priemer okolo 0,8): jemné pramene ostanú, veľké tmavé a svetlé
    fľaky sa vyrovnajú. Počíta sa len z miest, ktoré model naozaj používa (nie z okolia textúry)."""
    from PIL import ImageDraw
    from scipy.ndimage import gaussian_filter
    H, W = lum.shape
    mi = Image.new('L', (W, H), 0)
    dr = ImageDraw.Draw(mi)
    uv = np.asarray(uv, float)
    for t in tvare:
        ft = t[1]
        if min(ft) < 0:
            continue
        dr.polygon([(float(uv[i][0] % 1.0001) * W, float(1 - uv[i][1] % 1.0001) * H) for i in ft], fill=255)
    m = (np.asarray(mi) > 0) & (alfa > 0.25)
    if m.sum() < 500:
        m = alfa > 0.25
    mf = m.astype(np.float32)
    # mimo použitej plochy rozleje priemer, aby na okrajoch neboli tmavé lemy
    l = np.maximum(lum, 0.04)
    sig = max(H, W) / 40.0
    vaha = gaussian_filter(mf, sig) + 1e-4
    blur = gaussian_filter(l * mf, sig) / vaha
    pr = float((l * mf).sum() / max(mf.sum(), 1))
    det = np.clip(l / np.maximum(blur, 0.02), 0.35, 1.7) ** 0.8
    velke = np.clip((blur / max(pr, 0.02)) ** 0.22, 0.84, 1.12)
    out = 0.8 * det * velke
    # strop kontrastu: účesy s nakreslenými tmavými korienkami (vrkoč, chvost) by inak boli fľakaté
    lg = np.log(np.maximum(out, 0.05))
    pl = float((lg * mf).sum() / max(mf.sum(), 1))
    od_ = float(np.sqrt((((lg - pl) ** 2) * mf).sum() / max(mf.sum(), 1)))
    # stredne veľké fľaky (oproti jemným prameňom) stlačiť viac
    hr = gaussian_filter((lg - pl) * mf, sig / 5) / (gaussian_filter(mf, sig / 5) + 1e-3)
    jem = (lg - pl) - hr
    out = np.exp(pl + jem * min(1.0, 0.2 / max(od_, 0.05)) ** 0.5 + hr * min(1.0, 0.12 / max(od_, 0.05)))
    # rovnaký priemer pri každom účese
    out *= 0.8 / max(float((out * mf).sum() / max(mf.sum(), 1)), 0.05)
    return np.clip(np.where(m, out, 0.72), 0.16, 1.0)


def latka_zrno(shape, seed=1):
    """Jemná štruktúra látky (zrno + väzba) okolo 1.0."""
    rng = np.random.default_rng(seed)
    H, W = shape
    n = rng.random((H, W)).astype(np.float32)
    n = np.asarray(Image.fromarray((n * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255.0
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    vazba = np.sin(xx * 2.1) * np.sin(yy * 2.1)
    hrube = _sum((H, W), 4, seed + 3)
    return 1.0 + (n - 0.5) * 0.14 + vazba * 0.025 + (hrube - 0.5) * 0.08


def uv_polohy(faces, vt, coords, W, H, okraj=4):
    """Pre každý bod textúry výška a vodorovná poloha na modeli (NaN mimo použitej plochy)."""
    Y = np.full((H, W), np.nan, np.float32); X = np.full((H, W), np.nan, np.float32)
    vt = np.asarray(vt, float)
    for t_ in faces:
        fv, ft = t_[0], t_[1]
        if min(ft) < 0:
            continue
        for q in range(1, len(fv) - 1):
            iv = [fv[0], fv[q], fv[q + 1]]; it = [ft[0], ft[q], ft[q + 1]]
            px = vt[it][:, 0] * W - 0.5; py = (1 - vt[it][:, 1]) * H - 0.5
            x0, x1 = int(np.floor(px.min())), int(np.ceil(px.max())); y0, y1 = int(np.floor(py.min())), int(np.ceil(py.max()))
            x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, W - 1), min(y1, H - 1)
            if x1 < x0 or y1 < y0:
                continue
            den = (py[1] - py[2]) * (px[0] - px[2]) + (px[2] - px[1]) * (py[0] - py[2])
            if abs(den) < 1e-9:
                continue
            gy, gx = np.mgrid[y0:y1 + 1, x0:x1 + 1]
            a = ((py[1] - py[2]) * (gx - px[2]) + (px[2] - px[1]) * (gy - py[2])) / den
            b = ((py[2] - py[0]) * (gx - px[2]) + (px[0] - px[2]) * (gy - py[2])) / den
            c = 1 - a - b
            e = -0.6 / max(abs(den) ** 0.5, 1.0)
            m = (a >= e) & (b >= e) & (c >= e)
            if not m.any():
                continue
            co = coords[iv]
            Y[gy[m], gx[m]] = a[m] * co[0][1] + b[m] * co[1][1] + c[m] * co[2][1]
            X[gy[m], gx[m]] = a[m] * co[0][0] + b[m] * co[1][0] + c[m] * co[2][0]
    if okraj and np.isnan(Y).any() and not np.isnan(Y).all():
        # presah za okraj ostrovčekov (mipmapy), hodnoty z najbližšieho bodu
        from scipy.ndimage import distance_transform_edt
        dd, (iy, ix) = distance_transform_edt(np.isnan(Y), return_indices=True)
        bl = dd <= okraj
        Y = np.where(bl, Y[iy, ix], Y); X = np.where(bl, X[iy, ix], X)
    return Y, X


def suvisle_casti(faces, n_v):
    """Číslo súvislého kusa siete pre každú tvár (napr. tričko a nohavice v jednom odeve)."""
    ro = np.arange(n_v)
    def koren(i):
        while ro[i] != i:
            ro[i] = ro[ro[i]]; i = ro[i]
        return i
    for t_ in faces:
        fv = t_[0]
        a = koren(fv[0])
        for j in fv[1:]:
            b = koren(j)
            if a != b:
                ro[b] = a
    return np.array([koren(t_[0][0]) for t_ in faces])


def nakresli_pasy(im, pasy, faces, vt, coords, kl):
    """Vodorovné pásy (reflexné) na odeve: tváre s ťažiskom vo výške od–do (dm od panvy)."""
    from PIL import ImageDraw
    im = im.convert('RGBA')
    W, H = im.size
    a = np.asarray(im, np.float32).copy()
    lum = a[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32) / 255.0
    y0 = kl['pelvis'][1]
    Yb, Xb = uv_polohy(faces, vt, coords, W, H)
    ram = abs(kl['l-shoulder'][0])
    for pas in pasy:
        with np.errstate(invalid='ignore'):
            hr = 0.02      # mäkký okraj (dm)
            m = np.clip((Yb - y0 - pas['od']) / hr + 0.5, 0, 1) * np.clip((pas['do'] - Yb + y0) / hr + 0.5, 0, 1)
            if pas['od'] > 1.0:
                m = m * (np.abs(Xb) < ram - 0.02)      # hrudný pás nejde cez rukávy
        m = np.nan_to_num(m, nan=0.0)[..., None].astype(np.float32)
        f = np.array(pas['farba'], np.float32) * 255
        sv = np.clip(0.88 + 0.25 * (lum - lum.mean()), 0.7, 1.1)[..., None]
        a[..., :3] = a[..., :3] * (1 - m) + f * sv * m
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')


def prefarbi_casti(im, pravidla, faces, vt, coords, kl):
    """Prefarbí len časť textúry: tváre odevu nad/pod danou výškou (dm od kĺbu panvy)."""
    a = np.asarray(im.convert('RGBA'), np.float32).copy()
    H, W = a.shape[:2]
    lum = a[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32) / 255.0
    y0 = kl['pelvis'][1]
    Yb, _x = uv_polohy(faces, vt, coords, W, H)
    kus_ = suvisle_casti(faces, len(coords))
    # výška kusa: ak sú tričko a nohavice samostatné kusy, farbí sa celý kus aj s lemom
    stred = {k_: np.mean([coords[t_[0]].mean(0)[1] for t_, q_ in zip(faces, kus_) if q_ == k_]) - y0 for k_ in set(kus_.tolist())}
    rozs = {k_: np.ptp([coords[t_[0]].mean(0)[1] for t_, q_ in zip(faces, kus_) if q_ == k_]) for k_ in set(kus_.tolist())}
    from PIL import ImageDraw
    for pr in pravidla:
        cele = Image.new('L', (W, H), 0); zvysok = Image.new('L', (W, H), 0)
        dc_ = ImageDraw.Draw(cele); dz = ImageDraw.Draw(zvysok)
        for t_, q_ in zip(faces, kus_):
            ft = t_[1]
            if min(ft) < 0:
                continue
            pol = [(vt[t][0] * W, (1 - vt[t][1]) * H) for t in ft]
            if rozs[q_] < 7.5:
                if ('nad' in pr and stred[q_] < pr['nad']) or ('pod' in pr and stred[q_] > pr['pod']):
                    continue
                dc_.polygon(pol, fill=255)
            else:
                dz.polygon(pol, fill=255)
        mz = np.asarray(zvysok.filter(ImageFilter.MaxFilter(5)), np.float32) / 255.0
        with np.errstate(invalid='ignore'):
            if 'nad' in pr:
                mz = mz * (Yb - y0 >= pr['nad'])
            if 'pod' in pr:
                mz = mz * (Yb - y0 <= pr['pod'])
        m = np.maximum(np.asarray(cele.filter(ImageFilter.MaxFilter(5)), np.float32) / 255.0, mz)[..., None]
        if m.max() == 0:
            continue
        if pr.get('bez_vzoru'):
            plocha = (lum * m[..., 0]).sum() / max(m.sum(), 1)
            lum = np.where(m[..., 0] > 0, plocha * latka_zrno(lum.shape, 7), lum)
        ref = (lum * m[..., 0]).sum() / max(m.sum(), 1)
        f = np.array(pr['farba'], np.float32)
        rgb = np.clip(f[None, None, :] * (lum / max(ref, 0.05))[..., None] * 255, 0, 255)
        a[..., :3] = a[..., :3] * (1 - m) + rgb * m
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def vzor_bodky(farba, bodka, n=512, hustota=14, r=0.22, seed=5):
    """Látka s bodkami (šatka, zástera)."""
    z_ = latka_zrno((n, n), seed)
    a = np.ones((n, n, 3), np.float32) * np.array(farba, np.float32)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n * hustota
    # posunuté riadky
    xx2 = xx + 0.5 * (np.floor(yy) % 2)
    d = np.sqrt((xx2 - np.floor(xx2) - 0.5) ** 2 + (yy - np.floor(yy) - 0.5) ** 2)
    m = np.clip((r - d) / 0.04, 0, 1)[..., None]
    a = a * (1 - m) + np.array(bodka, np.float32) * m
    return Image.fromarray(np.clip(a * z_[..., None] * 255, 0, 255).astype(np.uint8))


def _okolie(faces):
    sus = {}
    for f in faces:
        for i in range(len(f)):
            a_, c_ = f[i], f[(i + 1) % len(f)]
            sus.setdefault(a_, set()).add(c_); sus.setdefault(c_, set()).add(a_)
    return sus


def satka_maska():
    """Vrcholy hlavy pod šatkou: všetko okrem oválu tváre vpredu, pod bradou uviazaná."""
    bv0 = base()['v']
    y, z = bv0[:, 1], bv0[:, 2]
    tvar_ov = ((bv0[:, 0] / 0.6) ** 2 + ((y - 7.0) / 0.8) ** 2 < 1.0) & (z > 0.35)
    kryt = (y > 5.98) & ~tvar_ov
    kryt &= ~((z < -0.25) & (y < 6.6))      # zátylok a krk vzadu voľný
    kryt &= ~((z > 0.35) & (y < 6.0))        # hrdlo
    return kryt


def satka(dop, v, glb, pridaj_siet, vaha_vrch, kl):  # kl: kĺby (stred hlavy)
    """Šatka na hlavu: z vrcholov hlavy (nad čelom, za lícami, pod bradou) posunutých von."""
    b = base()
    bv0 = b['v']
    kryt = satka_maska()
    telo = set(b['groups']['body'].tolist())
    tvare = [f for f, ft, g in b['faces'] if g == 'body' and all(kryt[i] for i in f)]
    if not tvare:
        return
    pouz = sorted(set(i for f in tvare for i in f))
    mapa = {o: n for n, o in enumerate(pouz)}
    tris = []
    for f in tvare:
        ids = [mapa[i] for i in f]
        for q in range(1, len(ids) - 1):
            tris.append([ids[0], ids[q], ids[q + 1]])
    tris = np.array(tris)
    P = v[pouz].copy()
    sus0 = _okolie([[mapa[i] for i in f] for f in tvare])
    # vyhladenie: uši a lícne kosti pod šatkou zmiznú, látka je hladká
    q0 = b['v'][pouz]
    ucho0 = (np.abs(q0[:, 0]) > 0.55) & (q0[:, 1] > 6.45) & (q0[:, 1] < 7.55) & (np.abs(q0[:, 2]) < 0.5)
    # tvar šatky: polomer od stredu hlavy vyhladený dolným percentilom okolia – uši (výčnelky) zmiznú
    from scipy.spatial import cKDTree
    stred = kl['head'] + np.array([0.0, 0.25, -0.1])
    smer = P - stred
    r = np.linalg.norm(smer, axis=1)
    smer = smer / r[:, None]
    t_ = cKDTree(P)
    okol = t_.query_ball_point(P, dop.get('okolie', 0.55))
    r2 = np.array([np.percentile(r[nn], 35) if len(nn) > 3 else r[i] for i, nn in enumerate(okol)])
    r2 = np.minimum(r, r2 + 0.02)
    P = stred + smer * r2[:, None]
    P0 = P.copy()
    # Taubinovo vyhladenie (nezmenšuje tvar): uši a lícne kosti pod šatkou zmiznú
    for it in range(dop.get('vyhladenie', 30)):
        lam = 0.5 if it % 2 == 0 else -0.53
        L = np.array([np.mean([P[n] for n in sus0.get(i, (i,))], 0) for i in range(len(P))]) - P
        P = P + lam * L
    N = normaly(P, tris, len(P))
    # látka musí byť nad lebkou (okrem uší, tie sa schovajú pod ňu)
    q = bv0[pouz]
    ucho = (np.abs(q[:, 0]) > 0.6) & (q[:, 1] > 6.5) & (q[:, 1] < 7.5) & (np.abs(q[:, 2]) < 0.45)
    von = np.maximum(0.0, np.einsum('ij,ij->i', P0 - P, N))
    von[ucho] = 0.0
    P = P + N * von[:, None]
    # okraj šatky tenší, stred hrubší (vlasy pod ňou)
    sus = _okolie([[mapa[i] for i in f] for f in tvare])
    hrana = np.array([len(sus.get(i, ())) < 4 for i in range(len(P))])
    hlbka = np.ones(len(P))
    hlbka[hrana] = 0.0
    for _ in range(3):
        hlbka = np.array([min(1.0, np.mean([hlbka[n] for n in sus.get(i, (i,))]) + 0.0) if not hrana[i] else 0.0 for i in range(len(P))])
    # objem: hore a vzadu najviac (vlasy pod šatkou), na okraji pri tvári tenko
    objem = dop.get('hrubka', 0.22) * (0.3 + 0.7 * hlbka) * (0.6 + 0.4 * np.clip((P[:, 1] - 6.6) / 1.4, 0, 1))
    P = P + N * objem[:, None]
    # šev textúry vpredu (otvor pre tvár), nie vzadu na hlave
    uv = np.stack([np.arctan2(P[:, 0], -P[:, 2]) / (2 * np.pi) * 3.0 + 0.5, (P[:, 1] - 6.0) / 2.4], 1)
    tex = glb.obrazok(vzor_bodky(dop.get('farba', [0.62, 0.1, 0.1]), dop.get('bodky', [0.92, 0.9, 0.85]), 512, 10, 0.2), False, 88, True)
    mat = glb.material('Satka', tex, (1, 1, 1, 1), None, 0.9, None, True)
    pridaj_siet('Satka', P, uv.tolist(), tris, [vaha_vrch.get(int(o), []) for o in pouz], mat)


def zastera(dop, kus, glb, pridaj_siet, kl, zatlac=None):
    """Zástera: samostatný kus látky prevesený cez záhyby sukne (výškové pole spredu, vyhladené
    ako napnutá látka), rovné boky, zaoblené rohy a tmavší lem."""
    from scipy.ndimage import maximum_filter, gaussian_filter, distance_transform_edt
    from scipy.spatial import cKDTree
    coords, pf, vahy_p = kus
    y0 = kl['pelvis'][1]
    od, do = y0 + dop.get('od', -4.6), y0 + dop.get('do', 0.3)
    sirka = dop.get('sirka', 1.6)
    kr = 0.05
    W, H = int(2 * (sirka + 0.5) / kr), int((do - od + 0.6) / kr)
    Z = np.full((H, W), -9.0)
    for fv, ft, g in pf:
        for q in range(1, len(fv) - 1):
            c = coords[[fv[0], fv[q], fv[q + 1]]]
            if c[:, 2].max() < 0:
                continue
            px = (c[:, 0] + sirka + 0.5) / kr; py = (c[:, 1] - od + 0.3) / kr
            x0, x1 = max(int(np.floor(px.min())), 0), min(int(np.ceil(px.max())), W - 1)
            y0_, y1 = max(int(np.floor(py.min())), 0), min(int(np.ceil(py.max())), H - 1)
            if x1 < x0 or y1 < y0_:
                continue
            den = (py[1] - py[2]) * (px[0] - px[2]) + (px[2] - px[1]) * (py[0] - py[2])
            if abs(den) < 1e-9:
                continue
            gy, gx = np.mgrid[y0_:y1 + 1, x0:x1 + 1]
            u = ((py[1] - py[2]) * (gx - px[2]) + (px[2] - px[1]) * (gy - py[2])) / den
            w = ((py[2] - py[0]) * (gx - px[2]) + (px[0] - px[2]) * (gy - py[2])) / den
            t = 1 - u - w
            m = (u >= -0.01) & (w >= -0.01) & (t >= -0.01)
            z = u * c[0, 2] + w * c[1, 2] + t * c[2, 2]
            Z[gy[m], gx[m]] = np.maximum(Z[gy[m], gx[m]], z[m])
    diery = Z < -8
    if diery.all():
        return
    if diery.any():
        _, (iy, ix) = distance_transform_edt(diery, return_indices=True)
        Z = Z[iy, ix]
    obal = gaussian_filter(maximum_filter(Z, size=(3, 11)), (3.0, 4.0))
    Z = np.maximum(obal, gaussian_filter(Z, 0.8)) + 0.05
    # jemné vlastné zvlnenie smerom k spodku
    nx, ny = 34, 44
    P, uv, fr, tris = [], [], [], []
    for j in range(ny):
        ty = j / (ny - 1.0)
        for i in range(nx):
            tx = i / (nx - 1.0) * 2 - 1
            # dolu sa mierne rozširuje, rohy sú zaoblené
            r_ = max(0.0, 1 - ty / 0.09)
            sir = sirka * (0.80 + 0.20 * (1 - ty)) * (1 - 0.16 * r_ * r_)
            x = tx * sir
            y = od + (do - od) * ty + 0.05 * (abs(tx) ** 4) * (1 - ty) + 0.03 * np.sin(tx * 7) * (1 - ty) ** 2
            fx = (x + sirka + 0.5) / kr; fy = (y - od + 0.3) / kr
            ix0, iy0 = int(np.clip(fx, 0, W - 2)), int(np.clip(fy, 0, H - 2))
            ax, ay = np.clip(fx - ix0, 0, 1), np.clip(fy - iy0, 0, 1)
            z = (Z[iy0, ix0] * (1 - ax) + Z[iy0, ix0 + 1] * ax) * (1 - ay) + (Z[iy0 + 1, ix0] * (1 - ax) + Z[iy0 + 1, ix0 + 1] * ax) * ay
            z += 0.035 * np.sin(tx * 9.0 + 0.6) * (1 - ty)
            P.append((x, y, z)); uv.append((x / 2.0 + 0.5, (y - y0) / 3.0))
            lem = abs(tx) > 0.95 or ty < 0.028
            fr.append([0.55, 0.55, 0.6, 1.0] if lem else [1.0, 1.0, 1.0, 1.0])
    for j in range(ny - 1):
        for i in range(nx - 1):
            q = j * nx + i
            tris += [[q, q + 1, q + nx], [q + 1, q + nx + 1, q + nx]]
    P = np.array(P); tris = np.array(tris)
    if zatlac is not None:
        P = zatlac(P)      # pás zástery je schovaný pod svetrom
        uv = [(q[0] / 2.0 + 0.5, (q[1] - y0) / 3.0) for q in P]
    fn = np.cross(P[tris[:, 1]] - P[tris[:, 0]], P[tris[:, 2]] - P[tris[:, 0]])
    if fn[:, 2].mean() < 0:
        tris = tris[:, ::-1]
    _, bl = cKDTree(coords).query(P, k=3)
    vahy = []
    for tr in bl:
        acc = {}
        for i in tr:
            for k_, w_ in vahy_p[i]:
                acc[k_] = acc.get(k_, 0) + w_ / 3.0
        vahy.append(list(acc.items()))
    tex = glb.obrazok(vzor_bodky(dop.get('farba', [0.22, 0.32, 0.55]), dop.get('bodky', [0.9, 0.9, 0.88]), 512, 9, 0.12, 9), False, 88, True)
    mat = glb.material('Zastera', tex, (1, 1, 1, 1), None, 0.9, None, True)
    pridaj_siet('Zastera', P, [list(q) for q in uv], tris, vahy, mat, fr)


def oblasti_tvari(polozka, im, pf, vt, coords, kl):
    """Rozdelí odev na časti podľa farby/výšky (napr. tričko vs. laclové nohavice) a textúru
    zneutralizuje (šedá s priemerom 0,85 v každej časti) – farbu dodá hra podľa výberu hráča."""
    from PIL import ImageDraw
    rgba = np.asarray(im.convert('RGBA'), np.float32)
    H, W = rgba.shape[:2]
    lum = (rgba[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32)) / 255.0
    lum_b = np.asarray(Image.fromarray((lum * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)), np.float32) / 255.0
    y0 = kl['pelvis'][1]
    hodn = []
    for fv, ft, g in pf:
        u = np.mean([vt[t][0] for t in ft]); w = np.mean([vt[t][1] for t in ft])
        hodn.append(lum_b[int(np.clip((1 - w) * H, 0, H - 1)), int(np.clip(u * W, 0, W - 1))])
    hodn = np.array(hodn)
    # Otsuov prah medzi svetlou a tmavou časťou
    best = (0, 0.5)
    for t in np.linspace(0.1, 0.9, 81):
        a_ = hodn[hodn < t]; b_ = hodn[hodn >= t]
        if len(a_) < 5 or len(b_) < 5:
            continue
        sc = len(a_) * len(b_) * (a_.mean() - b_.mean()) ** 2
        if sc > best[0]:
            best = (sc, t)
    prah = best[1]
    metoda = polozka['oblasti']
    stitky = []
    for fi, (fv, ft, g) in enumerate(pf):
        cy = coords[fv].mean(0)[1] - y0
        svetle = hodn[fi] >= prah
        if metoda == 'lacle':
            stitky.append('tricko' if (svetle and cy > -0.5) else 'bunda')
        elif metoda == 'bunda':
            stitky.append('nohavice' if cy < polozka.get('pas', 0.2) else ('tricko' if svetle else 'bunda'))
        elif metoda == 'nohavice':
            stitky.append('nohavice')
        else:
            stitky.append(metoda)
    # neutrálna textúra po častiach
    out = rgba.copy()
    for obl in set(stitky):
        maska = Image.new('L', (W, H), 0)
        dr = ImageDraw.Draw(maska)
        for fi, (fv, ft, g) in enumerate(pf):
            if stitky[fi] == obl and min(ft) >= 0:
                dr.polygon([(vt[t][0] * W, (1 - vt[t][1]) * H) for t in ft], fill=255)
        m = np.asarray(maska.filter(ImageFilter.MaxFilter(5)), np.float32) / 255.0
        if m.sum() < 1:
            continue
        ref = (lum * m).sum() / m.sum()
        sed = np.clip(lum / max(ref, 0.05) * 0.85, 0, 1) * 255
        out[..., :3] = out[..., :3] * (1 - m[..., None]) + sed[..., None] * m[..., None]
    return stitky, Image.fromarray(out.astype(np.uint8), 'RGBA')


def vesta(dop, kus, glb, pridaj_siet, kl, ruky=None):
    """Reflexná vesta: trup trička bez rukávov, posunutý von, žltozelená s dvoma pásmi.
    Rukávy sa spoznajú podľa váh kostí ramien (ruky = indexy kostí), nie podľa šírky – inak by
    u žien so širšími bokmi vesta vynechala boky a spod nej by trčalo tričko v zúbkoch."""
    coords, pf, vahy_p = kus
    y0 = kl['pelvis'][1]
    ram = abs(kl['l-shoulder'][0]) - 0.05
    tri_all = []
    for fv, ft, g in pf:
        for q in range(1, len(fv) - 1):
            tri_all.append([fv[0], fv[q], fv[q + 1]])
    Nn = normaly(coords, np.array(tri_all), len(coords))
    # hladký strih: pole „vnútri vesty“ vo vrcholoch (kladné = látka, približne v dm od okraja) a
    # presné rozrezanie trojuholníkov po jeho nulovej čiare – nie výber celých plôšok (boli by zúbky)
    nv_ = len(coords)
    if ruky is None:
        wr = np.clip((np.abs(coords[:, 0]) - ram) + 0.35, 0, 1)
    else:
        wr = np.array([sum(w for k_, w in vahy_p[i] if k_ in ruky) for i in range(nv_)])
    hr = np.array([[f[i], f[(i + 1) % len(f)]] for f, ft, g in pf for i in range(len(f))])
    st_ = np.zeros(nv_); np.add.at(st_, hr[:, 0], 1); np.add.at(st_, hr[:, 1], 1); st_[st_ == 0] = 1
    for _ in range(3):
        so = np.zeros(nv_); np.add.at(so, hr[:, 0], wr[hr[:, 1]]); np.add.at(so, hr[:, 1], wr[hr[:, 0]])
        wr = 0.45 * wr + 0.55 * so / st_
    kr = kl['neck']
    x_, y_, z__ = coords[:, 0], coords[:, 1], coords[:, 2]
    f_ruk = (dop.get('prah_ruky', 0.52) - wr) * 1.7
    # na pleci ostane ramienko aspoň po polovicu pleca, aj keď tam už váhy patria ruke
    f_ruk = np.where(y_ > kr[1] - 1.1, np.maximum(f_ruk, (1.32 * ram / 1.5 - np.abs(x_)) ), f_ruk)
    # lem rukáva niektorých tričiek má zmiešané váhy – ďaleko od trupu vesta nikdy nie je
    f_ruk = np.where(y_ > y0 + 1.2, np.minimum(f_ruk, 1.25 * ram + 0.3 - np.abs(x_)), f_ruk)
    f_dol = y_ - (y0 + dop.get('od', -0.6))
    f_krk = (np.sqrt((x_ / 0.8) ** 2 + ((z__ - kr[2]) / 0.85) ** 2) - 1.0) * 0.8 + np.clip((kr[1] - 0.95 - y_) * 1.2, 0, 9)
    vyst = np.sqrt(x_ ** 2 + 0.05) - 0.22                                     # výstrih do V (vpredu), mierne zaoblený
    f_v = (kr[1] - 2.35 + 3.2 * vyst - y_) / 3.3 + np.clip((kr[2] + 0.25 - z__) * 2.0, 0, 9)
    pole = np.minimum(np.minimum(f_ruk, f_dol), np.minimum(f_krk, f_v))
    Pv = coords + Nn * dop.get('odsun', 0.1)
    vaz = [dict(v_l) for v_l in vahy_p]
    tr = [list(t) for t in tri_all]
    Pv = [q for q in Pv]; pole = list(pole)
    for iso in (0.0, dop.get('lem', 0.13)):
        hrany = {}
        def rez(i, j):
            k_ = (min(i, j), max(i, j))
            if k_ not in hrany:
                t = (iso - pole[i]) / (pole[j] - pole[i])
                hrany[k_] = len(Pv)
                Pv.append(Pv[i] * (1 - t) + Pv[j] * t); pole.append(iso)
                d_ = {}
                for zd, w0 in ((vaz[i], 1 - t), (vaz[j], t)):
                    for kk, ww in zd.items():
                        d_[kk] = d_.get(kk, 0.0) + ww * w0
                vaz.append(d_)
            return hrany[k_]
        nt = []
        for t3 in tr:
            sg = [pole[i] >= iso for i in t3]
            if all(sg) or not any(sg):
                if iso > 0 or all(sg):
                    nt.append(t3)
                continue
            # otočiť tak, aby prvý vrchol bol na opačnej strane ako ostatné dva
            q0 = sg.index(True) if sum(sg) == 1 else sg.index(False)
            A, B_, C_ = t3[q0], t3[(q0 + 1) % 3], t3[(q0 + 2) % 3]
            if abs(pole[A] - iso) < 1e-6:
                if iso > 0 or sum(sg) == 2:
                    nt.append(t3)
                continue
            m1, m2 = rez(A, B_), rez(A, C_)
            sam = [[A, m1, m2]]; dva = [[m1, B_, C_], [m1, C_, m2]]
            if iso > 0:
                nt += sam + dva
            else:
                nt += sam if sg[q0] else dva
        tr = nt
    if not tr:
        return
    tr = np.array(tr); pole = np.array(pole)
    # lem je samostatná plocha vrcholov (ostrá hranica farby)
    je_lem = pole[tr].max(1) <= dop.get('lem', 0.13) + 1e-6
    P0 = np.array(Pv); P = []; vz = []; fr = []; tris = []
    mapa = {}
    for t3, lm in zip(tr, je_lem):
        ids = []
        for i in t3:
            k_ = (int(i), bool(lm))
            if k_ not in mapa:
                mapa[k_] = len(P); P.append(P0[i]); vz.append(list(vaz[i].items()))
                fr.append([0.10, 0.11, 0.12, 1.0] if lm else [1.0, 1.0, 1.0, 1.0])
            ids.append(mapa[k_])
        tris.append(ids)
    P = np.array(P); tris = np.array(tris)
    v_ = (P[:, 1] - y0) / 6.0
    uv = np.stack([P[:, 0] / 4.0 + 0.5, v_], 1)
    # textúra: farba vesty, dva vodorovné reflexné pásy (v = výška od panvy / 6 dm)
    n = 512
    z_ = latka_zrno((n, n), 21)
    img = np.ones((n, n, 3), np.float32) * np.array(dop.get('farba', [0.8, 0.9, 0.24]), np.float32)
    vv = (np.arange(n) / n)[:, None]
    for c_, h_ in dop.get('pasy', [(0.5, 0.06), (0.25, 0.06)]):
        m = ((vv > c_ - h_ / 2) & (vv < c_ + h_ / 2)).astype(np.float32)[..., None]
        img = img * (1 - m) + np.array([0.82, 0.83, 0.82], np.float32) * m
    tex = glb.obrazok(Image.fromarray(np.clip(img * z_[..., None] * 255, 0, 255).astype(np.uint8)), False, 88, False, dop.get('kluc'))
    mat = glb.material('Vesta', tex, (1, 1, 1, 1), None, 0.75, None, True)
    pridaj_siet('Vesta', P, uv.tolist(), tris, vz, mat, fr)


def strnisko(dop, v, glb, pridaj_siet, vaha_vrch, kl):
    """Strnisko: dolná časť tváre (bez pier) ako tenká vrstva s priehľadnými bodkami chlpov."""
    b = base()
    bv0 = b['v']
    x, y, z = bv0[:, 0], bv0[:, 1], bv0[:, 2]
    pery = ((x / 0.3) ** 2 + ((y - 6.615) / 0.15) ** 2 < 1.0) & (z > 1.1)
    oblast = (y > 5.95) & (y < 6.86) & (z > 0.2) & ~pery & ~((np.abs(x) < 0.17) & (y > 6.72))
    oblast &= ~((z > 0.35) & (y < 6.02))
    oblast &= ~((np.abs(x) > 0.45) & (y > 6.62))
    tvare = [f for f, ft, g in b['faces'] if g == 'body' and all(oblast[i] for i in f)]
    if not tvare:
        return
    pouz = sorted(set(i for f in tvare for i in f))
    mapa = {o: n for n, o in enumerate(pouz)}
    tris = []
    for f in tvare:
        ids = [mapa[i] for i in f]
        for q in range(1, len(ids) - 1):
            tris.append([ids[0], ids[q], ids[q + 1]])
    tris = np.array(tris)
    P = v[pouz]
    N = normaly(P, tris, len(P))
    P = P + N * 0.006
    uv = np.stack([P[:, 0] * 1.2 + 0.5, (P[:, 1] - 6.0) * 1.2], 1)
    n = 512
    rng = np.random.default_rng(3)
    a = np.zeros((n, n), np.float32)
    k = rng.integers(0, n, (9000, 2))
    a[k[:, 0], k[:, 1]] = 1.0
    a = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(0.6)), np.float32) / 255
    a = np.clip(a * 1.6, 0, 1) * dop.get('hustota', 0.75)
    img = np.zeros((n, n, 4), np.float32)
    img[..., :3] = 0.85
    img[..., 3] = a
    tex = glb.obrazok(Image.fromarray((img * 255).astype(np.uint8), 'RGBA'), True, 88, True, dop.get('kluc'))
    mat = glb.material('Strnisko', tex, (1, 1, 1, 1), 'BLEND', 0.9, None, False, dop.get('tint', 'vlasy'))
    pridaj_siet('Strnisko', P, uv.tolist(), tris, [vaha_vrch.get(int(o), []) for o in pouz], mat)


RUKA_KOSTI = ['hand', 'index_01', 'index_02', 'index_03', 'middle_01', 'middle_02', 'middle_03', 'ring_01', 'ring_02',
              'ring_03', 'pinky_01', 'pinky_02', 'pinky_03', 'thumb_01', 'thumb_02', 'thumb_03']


def rukavica_vrcholy(dop, v, vaha_vrch, ix_kosti, hlava_kosti):
    """Vrcholy tela pod pracovnou rukavicou: ruka a prsty a kúsok zápästia (manžeta)."""
    x = dop.get('strana', '_r')
    hk = {ix_kosti[n + x] for n in RUKA_KOSTI if n + x in ix_kosti}
    wh = np.zeros(len(v))
    for vi, z in vaha_vrch.items():
        wh[vi] = sum(w for k_, w in z if k_ in hk)
    W = np.array(hlava_kosti['hand' + x])
    E = np.array(hlava_kosti['lowerarm' + x])
    os_ = (W - E) / np.linalg.norm(W - E)
    t = (v - W) @ os_            # kladné = smerom k prstom, záporné = k lakťu
    blizko = np.linalg.norm(v - W, axis=1) < 1.2
    return ((wh >= 0.3) | (blizko & (t > -dop.get('manzeta', 0.55)))) & blizko | (wh >= 0.5)


def rukavica(dop, v, glb, pridaj_siet, vaha_vrch, ix_kosti, hlava_kosti):
    """Pracovná rukavica: tvar skutočnej ruky odsunutý o pár milimetrov von, gumená dlaň,
    tkaný chrbát so žltým pásom a manžeta na zápästí. Textúra v UV priestore kože (výrez)."""
    b = base()
    x = dop.get('strana', '_r')
    vnut = rukavica_vrcholy(dop, v, vaha_vrch, ix_kosti, hlava_kosti)
    tv = [(fv, ft) for fv, ft, g in b['faces'] if g == 'body' and all(vnut[i] for i in fv)]
    if not tv:
        return
    # normály celého tela (súvislé aj na okrajoch výberu)
    tri_all = []
    for fv, ft, g in b['faces']:
        if g == 'body':
            for q in range(1, len(fv) - 1):
                tri_all.append([fv[0], fv[q], fv[q + 1]])
    Nv = normaly(v, np.array(tri_all), len(v))
    J = lambda n: np.array(hlava_kosti[n + x])
    W = J('hand')
    F = J('middle_01') - W; F /= np.linalg.norm(F)
    L = J('index_01') - J('pinky_01'); L /= np.linalg.norm(L)
    D = np.cross(L, F) if x == '_r' else np.cross(F, L)   # dlaň hľadí týmto smerom
    D /= np.linalg.norm(D)
    hk = {ix_kosti[n + x] for n in RUKA_KOSTI if n + x in ix_kosti}
    wh = np.zeros(len(v))
    for vi, z in vaha_vrch.items():
        wh[vi] = sum(w for k_, w in z if k_ in hk)
    E = J('lowerarm')
    os_ = (W - E) / np.linalg.norm(W - E)
    # vrcholy podľa (v, vt) kvôli švom UV
    mapa = {}; src = []; uvs = []; tris = []
    for fv, ft in tv:
        ids = []
        for a, t_ in zip(fv, ft):
            k = (a, t_)
            if k not in mapa:
                mapa[k] = len(src); src.append(a); uvs.append(b['vt'][t_] if t_ >= 0 else (0, 0))
            ids.append(mapa[k])
        for q in range(1, len(ids) - 1):
            tris.append([ids[0], ids[q], ids[q + 1]])
    src = np.array(src); uvs = np.array(uvs, float); tris = np.array(tris)
    t = (v[src] - W) @ os_
    manz = np.clip((-t - 0.05) / 0.12, 0, 1)            # 0 = ruka, 1 = manžeta za zápästím
    # okraj rukavice prilieha ku koži (inak by bola medzi rukavicou a kožou viditeľná škára)
    sus = {}
    for fv, ft, g in b['faces']:
        if g == 'body':
            for i in range(len(fv)):
                a_, c_ = fv[i], fv[(i + 1) % len(fv)]
                sus.setdefault(a_, set()).add(c_); sus.setdefault(c_, set()).add(a_)
    kruh = {}
    okraj = [i for i in set(src.tolist()) if any(not vnut[n_] for n_ in sus.get(i, ()))]
    for i in okraj:
        kruh[i] = 0
    fronta = list(okraj)
    while fronta:
        nf_ = []
        for i in fronta:
            for n_ in sus.get(i, ()):
                if vnut[n_] and n_ not in kruh and kruh[i] < 3:
                    kruh[n_] = kruh[i] + 1; nf_.append(n_)
        fronta = nf_
    k_ = np.array([[0.12, 0.5, 0.85, 1.0][min(kruh.get(int(i), 3), 3)] for i in src])
    P = v[src] + Nv[src] * ((dop.get('hrubka', 0.028) + 0.022 * manz) * k_)[:, None]
    # farby vo vrcholoch (lineárne): pletený šedý chrbát, máčaná čierna dlaň a končeky prstov,
    # tmavá manžeta so žltým lemom – ako bežné montérske rukavice
    lin = lambda c: ((np.array(c, float) / 255.0 + 0.055) / 1.055) ** 2.4
    dl = np.clip((Nv[src] @ D + 0.05) / 0.3, 0, 1)
    kon = np.clip((((v[src] - J('middle_01')) @ F) - 0.42) / 0.12, 0, 1)
    dl = np.maximum(dl, kon)
    dl = dl * dl * (3 - 2 * dl)
    col = lin((96, 98, 104))[None, :] * (1 - dl[:, None]) + lin((28, 28, 31))[None, :] * dl[:, None]
    col = col * (1 - manz[:, None]) + lin((52, 54, 58))[None, :] * manz[:, None]
    lem = np.array([1.0 if kruh.get(int(i), 3) <= 1 else 0.0 for i in src]) * (manz > 0.5)
    col = col * (1 - lem[:, None]) + lin((222, 182, 30))[None, :] * lem[:, None]
    farby = np.concatenate([col, np.ones((len(col), 1))], 1)
    mat = glb.material('Rukavica', None, (1, 1, 1, 1), None, 0.88)
    uv_out = [[float(u[0]), float(1 - u[1])] for u in uvs]
    pridaj_siet('Rukavica', P, uv_out, tris, [vaha_vrch.get(int(o), []) for o in src], mat, farby)


def _os_ruky(x, hlava_kosti):
    """Vystretá ruka: lakeť E, smer od ramena k zápästiu u, dĺžka predlaktia a otočenie predlaktia R."""
    S = np.array(hlava_kosti['upperarm' + x]); E = np.array(hlava_kosti['lowerarm' + x]); W = np.array(hlava_kosti['hand' + x])
    u = (E - S) / np.linalg.norm(E - S)
    lf = np.linalg.norm(W - E)
    a = (W - E) / lf
    k = np.cross(a, u); c = float(a @ u)
    K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    R = np.eye(3) + K + K @ K / (1 + c)          # najkratšie otočenie a -> u (ako v hre pri vyrovnaní lakťa)
    return S, E, u, lf, R


def _vystri(v, x, vaha_vrch, ix_kosti, hlava_kosti):
    """Vrcholy tela s vystretou rukou, vzdialenosť od zápästia po osi (kladná k ramenu) a váha ruky."""
    S, E, u, lf, R = _os_ruky(x, hlava_kosti)
    dolne = {ix_kosti[n + x] for n in ['lowerarm'] + RUKA_KOSTI if n + x in ix_kosti}
    cela = dolne | {ix_kosti['upperarm' + x]}
    wl = np.zeros(len(v)); wc = np.zeros(len(v))
    for vi, z in vaha_vrch.items():
        wl[vi] = sum(w for k_, w in z if k_ in dolne)
        wc[vi] = sum(w for k_, w in z if k_ in cela)
    q = v - E
    vs = E + wl[:, None] * (q @ R.T) + (1 - wl[:, None]) * q
    s = lf - (vs - E) @ u
    return vs, s, wc


def rukav_vrcholy(dop, v, vaha_vrch, ix_kosti, hlava_kosti):
    """Koža schovaná hlboko v rukáve (kúsok pri okraji ostáva, aby do rukáva nebolo vidieť dieru)."""
    vs, s, wc = _vystri(v, dop['strana'], vaha_vrch, ix_kosti, hlava_kosti)
    return (wc > 0.3) & (s > dop['od'] + dop.get('presah', 0.9))


def rukav(dop, v, glb, pridaj_siet, vaha_vrch, ix_kosti, hlava_kosti):
    """Rukáv ušitý na mieru ruky (pohľad z vlastných očí): hladká rúrka okolo vystretej ruky so
    záhybmi, manžetou, lemom a tmavým vnútrom. od/do = vzdialenosť od zápästia k ramenu."""
    x = dop['strana']
    S, E, u, lf, R = _os_ruky(x, hlava_kosti)
    vs, sv, wc = _vystri(v, x, vaha_vrch, ix_kosti, hlava_kosti)
    b = base()
    tri = []
    for fv, ft, g in b['faces']:
        if g == 'body' and wc[fv].min() > 0.5:
            for q in range(1, len(fv) - 1):
                tri.append([fv[0], fv[q], fv[q + 1]])
    T = vs[np.array(tri)]
    # priečne osi: e1 smerom k palcu, e2 kolmo
    Lp = np.array(hlava_kosti['index_01' + x]) - np.array(hlava_kosti['pinky_01' + x])
    Lp = R @ Lp
    e1 = Lp - u * (Lp @ u); e1 /= np.linalg.norm(e1)
    e2 = np.cross(u, e1)
    od, do = dop['od'], dop['do']
    mer = dop.get('merat_do', lf + 1.7)            # ďalej je už podpazušie – tam drží posledný prierez
    nu = 48
    th = np.arange(nu) / nu * 2 * np.pi
    sm = np.linspace(od - 0.1, mer, 40)
    # polomer kože po lúčoch zo stredu prierezu
    st = np.zeros((len(sm), 3)); rk = np.zeros((len(sm), nu))
    for i, s0 in enumerate(sm):
        c0 = E + u * (lf - s0)
        m = np.abs(sv - s0) < 0.12
        m &= wc > 0.5
        if m.any():
            d = vs[m] - c0
            c0 = c0 + e1 * (d @ e1).mean() + e2 * (d @ e2).mean()
        st[i] = c0
        dirs = np.cos(th)[:, None] * e1 + np.sin(th)[:, None] * e2
        A = T[:, 0]; e_a = T[:, 1] - A; e_b = T[:, 2] - A
        for j, dd in enumerate(dirs):
            h = np.cross(dd, e_b); a_ = (e_a * h).sum(1)
            with np.errstate(divide='ignore', invalid='ignore'):
                f_ = 1 / a_
                sv_ = c0 - A
                uu = f_ * (sv_ * h).sum(1)
                q_ = np.cross(sv_, e_a)
                vv = f_ * (q_ @ dd)
                tt = f_ * (e_b * q_).sum(1)
            ok = (np.abs(a_) > 1e-9) & (uu >= -1e-4) & (vv >= -1e-4) & (uu + vv <= 1.0001) & (tt > 0.02)
            rk[i, j] = tt[ok].max() if ok.any() else np.nan
    med = np.nanmedian(rk, 1, keepdims=True)
    rk = np.where(np.isnan(rk), med, np.minimum(rk, med * 1.5))
    from scipy.ndimage import gaussian_filter
    rk = gaussian_filter(rk, (2.0, 2.0), mode=('nearest', 'wrap'))
    st = gaussian_filter(st, (3.0, 0), mode='nearest')
    # prstence rukáva: hustejšie pri manžete a lakti
    ns = dop.get('prstence', 76)
    t_ = np.linspace(0, 1, ns)
    s_ = od + (do - od) * t_ ** 1.15
    if dop.get('manzeta', 0.0) > 0:
        # husté prstence na švoch manžety, inak by sa prešitie medzi riadkami siete stratilo
        kon = od + dop['manzeta']
        s_ = np.concatenate([s_[s_ > kon + 0.09], [od, od + 0.025, od + 0.04, od + 0.05, od + 0.06, od + 0.075, od + 0.2, od + 0.33],
                             kon + np.array([-0.075, -0.06, -0.047, -0.034, -0.02, -0.008, 0.004, 0.018, 0.04, 0.07])])
    else:
        s_ = np.concatenate([s_[s_ > od + 0.2], [od, od + 0.05, od + 0.09, od + 0.105, od + 0.12, od + 0.135, od + 0.15]])
    s_ = np.sort(s_)
    ns = len(s_)
    ix = np.interp(s_, sm, np.arange(len(sm)))
    i0 = np.floor(ix).astype(int); i1 = np.minimum(i0 + 1, len(sm) - 1); fr = (ix - i0)[:, None]
    koza = rk[i0] * (1 - fr) + rk[i1] * fr
    stred = st[i0] * (1 - fr) + st[i1] * fr
    stred = stred - u * ((stred - E) @ u)[:, None] + u * (lf - s_)[:, None]
    okr = koza.mean(1, keepdims=True)
    volno = np.interp(s_, dop['volno_s'], dop['volno'])[:, None]
    r = np.maximum(koza * 0.45 + okr * 0.55, koza + 0.02) + volno
    r = np.maximum(r, dop.get('min_r', 0.0))
    # záhyby látky: šikmé hrebene, najviac pri lakti a nad manžetou
    rng = np.random.default_rng(dop.get('seed', 5) + (0 if x == '_r' else 50))
    rel = np.zeros_like(r)
    man = dop.get('manzeta', 0.0)
    skup = [(lf + 0.05, 0.75, 13, 0.050), (od + man + 0.45, 0.4, 7, 0.030), (lf - 1.2, 0.6, 5, 0.022), (lf + 1.6, 0.7, 6, 0.035)]
    for s0, roz, n_z, amp in skup:
        if s0 < od + man or s0 > do:
            continue
        for _ in range(n_z):
            sc = s0 + rng.normal() * roz * 0.55; tc = rng.uniform(0, 2 * np.pi)
            naklon = rng.uniform(-0.38, 0.38); sir = rng.uniform(0.055, 0.12); dlz = rng.uniform(0.7, 1.5)
            dt = (th[None, :] - tc + np.pi) % (2 * np.pi) - np.pi
            ds = s_[:, None] - sc - naklon * dt - 0.10 * dt * dt * rng.choice([-1, 1])
            okno = np.clip(1 - np.abs(dt) / dlz, 0, 1); okno = okno * okno * (3 - 2 * okno)
            prof = np.exp(-(ds / sir) ** 2) - 0.55 * np.exp(-((ds - 1.7 * sir) / (1.2 * sir)) ** 2)
            rel += amp * rng.uniform(0.6, 1.2) * prof * okno
    tlm = np.clip((s_ - od - man) / 0.12, 0, 1)[:, None]           # manžeta a lem bez záhybov
    rel *= tlm
    # manžeta: pás látky navrch, na konci zošitý
    if man > 0:
        pas = np.clip((od + man - s_) / 0.03, 0, 1)[:, None]
        r = r + 0.026 * pas
        nab = np.exp(-((s_ - od - man - 0.05) / 0.07) ** 2)[:, None]
        rel += 0.012 * nab * (0.5 + 0.5 * np.cos(9 * th[None, :] + 1.0))   # drobné naberanie nad manžetou
    r = r + rel
    # farba vo vrcholoch: tieň v záhyboch, tmavšie švy, vnútro
    tien = np.clip(1.0 + 3.2 * np.minimum(rel, 0) + 1.0 * np.maximum(rel, 0), 0.72, 1.06)
    for sx in ([od + 0.05, od + man - 0.045, od + man - 0.012] if man > 0 else [od + 0.12]):
        tien = tien * (1 - 0.42 * np.exp(-((s_ - sx) / 0.012) ** 2))[:, None]
        r = r - 0.006 * np.exp(-((s_ - sx) / 0.014) ** 2)[:, None]      # prešitie sa zarezáva do látky
    # vonkajšia plocha + zahnutý lem + vnútro
    def prst(sr, rr, stred_r):
        dirs = np.cos(th)[:, None] * e1 + np.sin(th)[:, None] * e2
        return stred_r + dirs * rr[:, None]
    P = []; C = []; Sr = []
    vnutro = [(od + 0.5, -0.075, 0.30), (od + 0.2, -0.065, 0.42), (od + 0.03, -0.05, 0.6), (od - 0.012, -0.03, 0.85), (od - 0.018, -0.012, 0.97)]
    for sx, dr, ti in vnutro:
        P.append(prst(sx, r[0] + dr, stred[0] + u * (s_[0] - sx))); C.append(np.full(nu, ti)); Sr.append(sx if sx > od else od - 0.02)
    for i in range(ns):
        P.append(prst(s_[i], r[i], stred[i])); C.append(tien[i]); Sr.append(s_[i])
    P = np.array(P); C = np.array(C); Sr = np.array(Sr)
    nr = len(P)
    # normály z mriežky (spojito cez šev)
    dth = np.roll(P, -1, 1) - np.roll(P, 1, 1)
    dsr = np.gradient(P, axis=0)
    N = np.cross(dsr, dth); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-12
    # orientácia von na vonkajšej ploche
    von = (N[len(vnutro) + 10] * (P[len(vnutro) + 10] - stred[10])).sum(1).mean()
    if von < 0:
        N = -N
    Tg = dth / (np.linalg.norm(dth, axis=2, keepdims=True) + 1e-12)
    # vystretá -> pokojová póza MakeHuman (inverzia váženia v lakti)
    osd = lf - Sr
    w = np.clip(0.5 + osd / 0.9, 0, 1); w = w * w * (3 - 2 * w)
    pos = np.zeros_like(P)
    for i in range(nr):
        M_ = w[i] * R + (1 - w[i]) * np.eye(3)
        Mi = np.linalg.inv(M_)
        pos[i] = E + (P[i] - E) @ Mi.T
        N[i] = N[i] @ np.linalg.inv(Mi).T.T if False else N[i] @ M_
        Tg[i] = Tg[i] @ Mi.T
    N /= np.linalg.norm(N, axis=2, keepdims=True); Tg /= np.linalg.norm(Tg, axis=2, keepdims=True)
    # sieť so zdvojeným švom UV
    k_ = np.arange(nu + 1) % nu
    pv = pos[:, k_].reshape(-1, 3); nv = N[:, k_].reshape(-1, 3); tv_ = Tg[:, k_].reshape(-1, 3)
    cv = C[:, k_].reshape(-1)
    uv = np.stack(np.meshgrid(np.arange(nu + 1) / nu * dop.get('opak', 2), Sr / dop.get('dlazdica', 1.6)), 2).reshape(-1, 2)
    m1 = nu + 1
    a = (np.arange(nr - 1)[:, None] * m1 + np.arange(nu)[None, :]).reshape(-1)
    tr = np.concatenate([np.stack([a, a + 1, a + m1], 1), np.stack([a + 1, a + m1 + 1, a + m1], 1)])
    # poradie trojuholníkov podľa normál
    fn = np.cross(pv[tr[:, 1]] - pv[tr[:, 0]], pv[tr[:, 2]] - pv[tr[:, 0]])
    if (fn * nv[tr[:, 0]]).sum(1).mean() < 0:
        tr = tr[:, ::-1]
    il, iu = ix_kosti['lowerarm' + x], ix_kosti['upperarm' + x]
    wv = np.repeat(w, m1)
    vahy = [[(il, float(q)), (iu, float(1 - q))] if 0 < q < 1 else [(il if q >= 1 else iu, 1.0)] for q in wv]
    farby = np.stack([cv, cv, cv, np.ones_like(cv)], 1)
    mat = glb.material('Rukav', None, (1, 1, 1, 1), None, 0.9, tint=dop.get('tint', 'bunda'))
    print('rukav %s: dĺžka %.2f–%.2f, predlaktie %.2f, polomer pri zápästí %.3f, lakeť %.3f' % (x, od, do, lf, r[0].mean(), r[np.argmin(np.abs(s_ - lf))].mean()))
    pridaj_siet('Rukav', pv, uv.tolist(), tr, vahy, mat, farby, nv, np.concatenate([tv_, np.ones((len(tv_), 1))], 1))


# ---------------------------------------------------------------- GLB

class Glb:
    def __init__(self):
        self.j = {'asset': {'version': '2.0', 'generator': 'mh_postava.py'}, 'scenes': [{'nodes': [0]}], 'scene': 0,
                  'nodes': [{'name': 'Postava', 'children': []}], 'meshes': [], 'materials': [], 'accessors': [],
                  'bufferViews': [], 'buffers': [{'byteLength': 0}], 'images': [], 'textures': [],
                  'samplers': [{'magFilter': 9729, 'minFilter': 9987, 'wrapS': 33071, 'wrapT': 33071},
                               {'magFilter': 9729, 'minFilter': 9987, 'wrapS': 10497, 'wrapT': 10497}], 'skins': []}
        self.b = bytearray()

    def view(self, data, target=None):
        while len(self.b) % 4:
            self.b.append(0)
        bv = {'buffer': 0, 'byteOffset': len(self.b), 'byteLength': len(data)}
        if target:
            bv['target'] = target
        self.j['bufferViews'].append(bv); self.b.extend(data)
        return len(self.j['bufferViews']) - 1

    def acc(self, arr, typ, comp, target=None, minmax=False):
        arr = np.ascontiguousarray(arr)
        bv = self.view(arr.tobytes(), target)
        a = {'bufferView': bv, 'componentType': comp, 'count': int(arr.shape[0]), 'type': typ}
        if minmax:
            a['min'] = arr.min(0).tolist(); a['max'] = arr.max(0).tolist()
        self.j['accessors'].append(a)
        return len(self.j['accessors']) - 1

    zdielane = None        # priečinok na zdieľané textúry (postava hráča: textúry mimo .glb)
    zdielane_rel = ''      # cesta v balíku, ktorú hra použije

    def obrazok(self, img, alfa=False, kvalita=90, opakuj=False, kluc=None):
        if self.zdielane and kluc:
            ext = '.png' if alfa else '.jpg'
            cesta = os.path.join(self.zdielane, kluc + ext)
            if alfa:
                img.convert('RGBA').quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(cesta, 'PNG')
            else:
                img.convert('RGB').save(cesta, 'JPEG', quality=kvalita)
            return ('Z', self.zdielane_rel + kluc + ext, opakuj)
        bio = io.BytesIO()
        if alfa:
            # paletový PNG s priehľadnosťou – vlasy a obočie sú takmer jednofarebné, ušetrí 2/3 miesta
            img.convert('RGBA').quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(bio, 'PNG', optimize=False); mime = 'image/png'
        else:
            img.convert('RGB').save(bio, 'JPEG', quality=kvalita); mime = 'image/jpeg'
        bv = self.view(bio.getvalue())
        self.j['images'].append({'bufferView': bv, 'mimeType': mime})
        self.j['textures'].append({'sampler': 1 if opakuj else 0, 'source': len(self.j['images']) - 1})
        return len(self.j['textures']) - 1

    def material(self, meno, tex=None, farba=(1, 1, 1, 1), alfa=None, drsnost=0.8, normal=None, obojstranny=False, tint=None):
        m = {'name': meno, 'pbrMetallicRoughness': {'baseColorFactor': list(farba), 'metallicFactor': 0.0, 'roughnessFactor': drsnost}}
        if isinstance(tex, tuple):
            # textúru doplní hra (meno materiálu nesie kľúč, prefarbenie a priehľadnosť)
            m['name'] = meno + ';tex=' + tex[1] + (';opakuj' if tex[2] else '')
            tex = None
        if tint:
            m['name'] += ';tint=' + tint
        if alfa:
            m['name'] += ';alfa=' + alfa
        if obojstranny:
            m['name'] += ';obojstranny'
        m['name'] += ';drs=%.2f' % drsnost
        if tex is not None:
            m['pbrMetallicRoughness']['baseColorTexture'] = {'index': tex}
        if normal is not None:
            m['normalTexture'] = {'index': normal}
        if alfa == 'MASK':
            m['alphaMode'] = 'MASK'; m['alphaCutoff'] = 0.45
        elif alfa == 'BLEND':
            m['alphaMode'] = 'BLEND'
        if obojstranny:
            m['doubleSided'] = True
        self.j['materials'].append(m)
        return len(self.j['materials']) - 1

    def zapis(self, path):
        self.j['buffers'][0]['byteLength'] = len(self.b)
        while len(self.b) % 4:
            self.b.append(0)
        js = json.dumps(self.j, separators=(',', ':')).encode()
        while len(js) % 4:
            js += b' '
        out = struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(js) + 8 + len(self.b)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(self.b), b'BIN\x00') + bytes(self.b)
        open(path, 'wb').write(out)
        return len(out)


def normaly(pos, tris, n_v):
    n = np.zeros((n_v, 3))
    a = pos[tris[:, 0]]; b = pos[tris[:, 1]]; c = pos[tris[:, 2]]
    fn = np.cross(b - a, c - a)
    for i in range(3):
        np.add.at(n, tris[:, i], fn)
    l = np.linalg.norm(n, axis=1, keepdims=True); l[l == 0] = 1
    return n / l


def vahy_top4(zoz, n_kosti):
    """zoz: list zoznamov (kost, váha) -> JOINTS (n,4) a WEIGHTS (n,4)."""
    J = np.zeros((len(zoz), 4), np.uint16); Wt = np.zeros((len(zoz), 4), np.float32)
    for i, l in enumerate(zoz):
        l = sorted(l, key=lambda t: -t[1])[:4]
        s = sum(w for _, w in l)
        if s <= 0:
            l = [(0, 1.0)]; s = 1.0
        for j, (k, w) in enumerate(l):
            J[i, j] = k; Wt[i, j] = w / s
    return J, Wt


def postav(spec, vystup):
    b = base()
    v, pouzite = aplikuj_makro(spec.get('mh', {}))
    kl = klby(v)
    # --- kostra
    rig = json.load(open(MPFB + '/rigs/standard/rig.game_engine.json'))
    vahy = json.load(open(MPFB + '/rigs/standard/weights.game_engine.json'))['weights']
    mena = list(rig.keys())
    # poradie: rodič pred dieťaťom
    poradie = []; hotove = set()
    while len(poradie) < len(mena):
        for n in mena:
            if n in hotove:
                continue
            p = rig[n].get('parent') or ''
            if not p or p in hotove:
                poradie.append(n); hotove.add(n)
    def do_godot(p):
        return np.array([-p[0], p[1], -p[2]]) * 0.1
    hlava_kosti = {n: kl[rig[n]['head']['cube_name'][6:]] for n in poradie}
    # posun: chodidlá na zem
    telo_ix = b['groups']['body']
    dno = v[telo_ix][:, 1].min()
    posun = np.array([0, -dno, 0])
    G = lambda p: do_godot(p + posun)
    ix_kosti = {n: i for i, n in enumerate(poradie)}
    # vrcholové váhy tela
    vaha_vrch = {}
    for kost, zoz in vahy.items():
        if kost not in ix_kosti:
            continue
        for vi, w in zoz:
            vaha_vrch.setdefault(vi, []).append((ix_kosti[kost], w))
    # sánka: vlastná kosť pod hlavou, váhy dolnej časti tváre z polohy na základnej sieti
    if spec.get('sanka', True):
        bv0 = b['v']
        def ss(a, c, x):
            t = np.clip((x - a) / (c - a), 0, 1)
            return t * t * (3 - 2 * t)
        y_, z_, ax = bv0[:, 1], bv0[:, 2], np.abs(bv0[:, 0])
        wj = ss(6.63, 6.5, y_) * ss(5.92, 6.18, y_) * ss(-0.15, 0.45, z_) * ss(0.9, 0.62, ax)
        # spodná strana brady k hrdlu len čiastočne
        wj *= np.where(z_ < 0.9, ss(5.95, 6.25, y_), 1.0)
        poradie.append('jaw')
        hs = kl['head-2'][1] - kl['jaw'][1]
        rig['jaw'] = {'parent': 'head', 'head': {'cube_name': 'joint-head'}}
        hlava_kosti['jaw'] = kl['head'] + np.array([0, -0.07 * hs, 0.06 * hs])
        ix_kosti['jaw'] = len(poradie) - 1
        for vi in np.nonzero(wj > 0.01)[0]:
            w = float(wj[vi])
            stare = vaha_vrch.get(int(vi), [])
            vaha_vrch[int(vi)] = [(k_, x * (1 - w)) for k_, x in stare] + [(ix_kosti['jaw'], w)]
    # viečka: horné viečko sa pri žmurknutí pretočí okolo stredu oka
    if spec.get('viecka', True):
        bv0 = b['v']
        k0 = klby(bv0)
        def ss2(a, c, x):
            t = np.clip((x - a) / (c - a), 0, 1)
            return t * t * (3 - 2 * t)
        for x_, meno in [('l', 'viecko_l'), ('r', 'viecko_r')]:
            o = k0[x_ + '-eye']
            d = bv0 - o
            r = np.linalg.norm(d * np.array([1.0, 1.25, 1.0]), axis=1)
            w = ss2(0.3, 0.17, r) * ss2(-0.035, 0.03, d[:, 1]) * ss2(-0.02, 0.1, d[:, 2]) * ss2(0.2, 0.1, d[:, 1])
            povol = np.zeros(len(bv0), bool)
            for gname, gix in b['groups'].items():
                if gname == 'body' or (gname and 'eyelashes' in gname):
                    povol[gix] = True
            w = w * povol
            poradie.append(meno)
            rig[meno] = {'parent': 'head', 'head': {'cube_name': 'joint-head'}}
            hlava_kosti[meno] = kl[x_ + '-eye']
            ix_kosti[meno] = len(poradie) - 1
            for vi in np.nonzero(w > 0.01)[0]:
                ww = float(w[vi])
                stare = vaha_vrch.get(int(vi), [])
                vaha_vrch[int(vi)] = [(k_, q * (1 - ww)) for k_, q in stare] + [(ix_kosti[meno], ww)]
    glb = Glb()
    # uzly kostí
    uzol_kosti = {}
    for n in poradie:
        p = rig[n].get('parent') or ''
        hg = G(hlava_kosti[n])
        loc = hg - (G(hlava_kosti[p]) if p else np.zeros(3))
        glb.j['nodes'].append({'name': n, 'translation': loc.tolist()})
        uzol_kosti[n] = len(glb.j['nodes']) - 1
    for n in poradie:
        p = rig[n].get('parent') or ''
        if p:
            glb.j['nodes'][uzol_kosti[p]].setdefault('children', []).append(uzol_kosti[n])
        else:
            glb.j['nodes'][0]['children'].append(uzol_kosti[n])
    ibm = []
    for n in poradie:
        hg = G(hlava_kosti[n])
        m = np.identity(4); m[:3, 3] = -hg
        ibm.append(m.T.flatten())   # stĺpcovo
    ibm_acc = glb.acc(np.array(ibm, np.float32), 'MAT4', 5126)
    glb.j['skins'].append({'joints': [uzol_kosti[n] for n in poradie], 'inverseBindMatrices': ibm_acc, 'skeleton': uzol_kosti[poradie[0]]})

    lk = spec.get('len_kosti')
    if lk:
        lk_ix = {ix_kosti[n_] for n_ in lk['kosti'] if n_ in ix_kosti}
        lk_ref = np.array(hlava_kosti[lk['ref']]) if lk.get('ref') else None

    def pridaj_siet(meno, pos_v, uv_v, tris, zoz_vah, mat, farby=None, normy=None, tang=None):
        n_v = len(pos_v)
        if lk and normy is None:
            # len časť tela, ktorá sa hýbe s vybranými kosťami (napr. predlaktie a ruka)
            pos_v = np.asarray(pos_v, float)
            tris = np.asarray(tris, int)
            ws = np.array([sum(w for k_, w in z if k_ in lk_ix) for z in zoz_vah])
            okv = ws >= lk.get('min', 0.5)
            if lk_ref is not None:
                okv &= np.linalg.norm(pos_v - lk_ref, axis=1) <= lk['max_vzd']
            if len(tris) == 0:
                return
            tk = okv[tris].all(1)
            if lk.get('rukav_od') is not None and meno not in ('Telo', 'Rukavica'):
                # rukáv odevu kúsok nad zápästím skončí (z vlastného pohľadu by inak zakryl ruku)
                x_ = lk['ref'][4:]
                W_ = np.array(hlava_kosti['hand' + x_]); E_ = np.array(hlava_kosti['lowerarm' + x_])
                o_ = (W_ - E_) / np.linalg.norm(W_ - E_)
                tt = (pos_v - W_) @ o_
                tk &= (tt[tris].max(1) < -lk['rukav_od'])
            if not tk.any():
                return
            tris = tris[tk]
            pouz = np.unique(tris)
            mp_ = -np.ones(n_v, int); mp_[pouz] = np.arange(len(pouz))
            tris = mp_[tris]
            pos_v = pos_v[pouz]; uv_v = [uv_v[i] for i in pouz]; zoz_vah = [zoz_vah[i] for i in pouz]
            if farby is not None:
                farby = np.asarray(farby)[pouz]
            n_v = len(pouz)
        P = np.array([G(p) for p in pos_v], np.float32) if len(pos_v) < 0 else ((pos_v + posun) * 0.1 * np.array([-1, 1, -1])).astype(np.float32)
        tris_g = tris.astype(np.uint32)   # (-x, y, -z) je otočenie o 180°, poradie ostáva
        if normy is not None:
            N = (np.asarray(normy) * np.array([-1, 1, -1])).astype(np.float32)
        else:
            N = normaly(P.astype(float), tris_g, n_v).astype(np.float32)
        J, Wt = vahy_top4(zoz_vah, len(poradie))
        attrs = {'POSITION': glb.acc(P, 'VEC3', 5126, 34962, True), 'NORMAL': glb.acc(N, 'VEC3', 5126, 34962),
                 'TEXCOORD_0': glb.acc(np.array(uv_v, np.float32), 'VEC2', 5126, 34962),
                 'JOINTS_0': glb.acc(J, 'VEC4', 5123, 34962), 'WEIGHTS_0': glb.acc(Wt, 'VEC4', 5126, 34962)}
        if farby is not None:
            attrs['COLOR_0'] = glb.acc(np.asarray(farby, np.float32), 'VEC4', 5126, 34962)
        if tang is not None:
            T4 = np.concatenate([np.asarray(tang)[:, :3] * np.array([-1, 1, -1]), np.asarray(tang)[:, 3:]], 1)
            attrs['TANGENT'] = glb.acc(T4.astype(np.float32), 'VEC4', 5126, 34962)
        ind = glb.acc(tris_g.flatten(), 'SCALAR', 5125, 34963)
        glb.j['meshes'].append({'name': meno, 'primitives': [{'attributes': attrs, 'indices': ind, 'material': mat}]})
        glb.j['nodes'].append({'name': meno, 'mesh': len(glb.j['meshes']) - 1, 'skin': 0})
        glb.j['nodes'][0]['children'].append(len(glb.j['nodes']) - 1)

    def rozdel_uv(faces, pos_all, vt, maska_tvari=None):
        """Vrcholy podľa dvojice (v, vt) – švy UV sa rozdelia."""
        mapa = {}; pos_v = []; uv_v = []; src = []; tris = []
        for fi, (fv, ft, g) in enumerate(faces):
            if maska_tvari is not None and not maska_tvari[fi]:
                continue
            ids = []
            for a, t in zip(fv, ft):
                key = (a, t)
                if key not in mapa:
                    mapa[key] = len(pos_v); pos_v.append(pos_all[a]); src.append(a)
                    uv_v.append([vt[t][0], 1.0 - vt[t][1]] if t >= 0 and len(vt) else [0.0, 0.0])
                ids.append(mapa[key])
            for k in range(1, len(ids) - 1):
                tris.append([ids[0], ids[k], ids[k + 1]])
        return np.array(pos_v), uv_v, np.array(tris, int), np.array(src, int)

    # --- oblečenie a ďalšie proxy
    vymaz = set()
    hotove_kusy = {}
    kryte_zoznam = []
    proxy = []
    for polozka in spec.get('oblecenie', []):
        cesta = polozka['mhclo'] if os.path.isabs(polozka['mhclo']) else WARD + '/' + polozka['mhclo']
        if not os.path.isfile(cesta):
            pr_ = cesta if os.path.isdir(cesta) else os.path.dirname(cesta)
            cesta = os.path.join(pr_, [f for f in os.listdir(pr_) if f.endswith('.mhclo')][0])
        d = nacitaj_mhclo(cesta)
        if not polozka.get('bez_mazania'):
            vymaz |= d['delete']
        kat = polozka['mhclo'].split('/')[0]
        if polozka.get('skryva_telo', kat in ('top', 'bottom', 'dress', 'outfit', 'shoes', 'socks')):
            kryte_zoznam.append((napasuj(d, v), polozka.get('kryt_dosah', 0.35)))
        proxy.append((polozka, d, os.path.dirname(cesta)))
    # --- telo
    tvare = [f for f in b['faces'] if f[2] == 'body']
    vym = np.zeros(len(v), bool)
    if vymaz:
        vym[list(vymaz)] = True
    kry = np.zeros(len(v), bool)
    pod_latkou = np.zeros(len(v))
    if kryte_zoznam:
        from scipy.spatial import cKDTree
        tv = [f for f in b['faces'] if f[2] == 'body']
        tri = []
        for fv, ft, g in tv:
            for q in range(1, len(fv) - 1):
                tri.append([fv[0], fv[q], fv[q + 1]])
        nb = normaly(v, np.array(tri), len(v))
        for cpos, dosah in kryte_zoznam:
            t = cKDTree(cpos)
            ix = b['groups']['body']
            zoz = t.query_ball_point(v[ix], dosah)
            for i, nn in zip(ix, zoz):
                if not nn:
                    continue
                d_ = cpos[nn] - v[i]
                l = np.linalg.norm(d_, axis=1) + 1e-9
                # látka leží von od kože (v smere normály), alebo koža trčí cez látku tesne pod ňou
                if ((d_ @ nb[i]) / l > 0.35).sum() >= 2 or l.min() < 0.22:
                    kry[i] = True
                    if ((d_ @ nb[i]) / l > 0.35).sum() >= 2 or l.min() < 0.1:
                        pod_latkou[i] = 1.0
    # okraj zakrytej oblasti necháme viditeľný (výstrih, rukávy): erózia o niekoľko krúžkov
    if kry.any():
        sus = {}
        for fv, ft, g in tvare:
            for i in range(len(fv)):
                a_, c_ = fv[i], fv[(i + 1) % len(fv)]
                sus.setdefault(a_, set()).add(c_); sus.setdefault(c_, set()).add(a_)
        # uzavretie: diery v zakrytej ploche (bradavky, lopatky) zaplátať – rozšíriť a potom zúžiť
        uz = spec.get('uzavretie', 3)
        for krok in ['+'] * uz + ['-'] * uz:
            nk = kry.copy()
            if krok == '+':
                for vi in np.nonzero(~kry)[0]:
                    if any(kry[n] for n in sus.get(vi, ())):
                        nk[vi] = True
            else:
                for vi in np.nonzero(kry)[0]:
                    if not all(kry[n] for n in sus.get(vi, ())):
                        nk[vi] = False
            kry = nk
        for _ in range(spec.get('erozia', 2)):
            nk = kry.copy()
            for vi in np.nonzero(kry)[0]:
                if not all(kry[n] for n in sus.get(vi, ())):
                    nk[vi] = False
            kry = nk
    if kry.any():
        krk_y = kl['neck'][1] - spec.get('krk_rezerva', 0.35)
        kry[v[:, 1] > krk_y] = False
    if any(dp['typ'] == 'satka' for dp in spec.get('doplnky', [])):
        sm = satka_maska()
        sus2 = {}
        for fv, ft, g in tvare:
            for i in range(len(fv)):
                a_, c_ = fv[i], fv[(i + 1) % len(fv)]
                sus2.setdefault(a_, set()).add(c_); sus2.setdefault(c_, set()).add(a_)
        for _ in range(3):
            nk = sm.copy()
            for vi in np.nonzero(sm)[0]:
                if not all(sm[n] for n in sus2.get(vi, ())):
                    nk[vi] = False
            sm = nk
        kry |= sm
    ruk_dop = [dp for dp in spec.get('doplnky', []) if dp['typ'] == 'rukavica']
    for dp in ruk_dop:
        kry |= rukavica_vrcholy(dp, v, vaha_vrch, ix_kosti, hlava_kosti)
    for dp in spec.get('doplnky', []):
        if dp['typ'] == 'rukav':
            kry |= rukav_vrcholy(dp, v, vaha_vrch, ix_kosti, hlava_kosti)
    maska = [not vym[fv].any() and not kry[fv].all() for fv, ft, g in tvare]
    print('telo: skrytých tvárí', sum(1 for m_ in maska if not m_), 'z', len(maska))
    v_tela = v
    if spec.get('zatlac') and pod_latkou.any():
        # koža tesne pod okrajom odevu sa jemne zatlačí dovnútra, aby pri výstrihu nepresvitala cez látku
        hr_ = np.array([[fv[i], fv[(i + 1) % len(fv)]] for fv, ft, g in tvare for i in range(len(fv))])
        poc = np.zeros(len(v)); np.add.at(poc, hr_[:, 0], 1); np.add.at(poc, hr_[:, 1], 1); poc[poc == 0] = 1
        so = np.zeros(len(v)); np.add.at(so, hr_[:, 0], pod_latkou[hr_[:, 1]]); np.add.at(so, hr_[:, 1], pod_latkou[hr_[:, 0]])
        miera = np.minimum(pod_latkou, so / poc) ** 1.5
        v_tela = v - nb * (spec['zatlac'] * miera)[:, None]
    pos_v, uv_v, tris, src = rozdel_uv(tvare, v_tela, b['vt'], maska)
    if not spec.get('bez_tela'):
        kk_ = spec.get('kluc_koza')
        if kk_ and Glb.zdielane and os.path.exists(os.path.join(Glb.zdielane, kk_ + '.jpg')) and spec.get('koza_raz'):
            koza_tex = ('Z', Glb.zdielane_rel + kk_ + '.jpg', False)
        else:
            koza_img = textura_koze(spec, b['v'], spec.get('koza_rozlisenie', 2048))
            koza_tex = glb.obrazok(koza_img, False, 88, False, kk_)
        mat_koza = glb.material('koza', koza_tex, drsnost=0.62, tint=spec.get('tint_koza'))
        pridaj_siet('Telo', pos_v, uv_v, tris, [vaha_vrch.get(int(a), []) for a in src], mat_koza)
    if spec.get('riasy', True) and not spec.get('bez_tela'):
        tv_r = [f for f in b['faces'] if f[2] and 'eyelashes' in f[2]]
        if tv_r:
            rp, ruv, rt, rs = rozdel_uv(tv_r, v, b['vt'])
            fr = spec.get('riasy_farba', [0.12, 0.09, 0.08])
            mat_r = glb.material('riasy', None, (fr[0], fr[1], fr[2], 0.75), 'BLEND', 0.9, None, True)
            pridaj_siet('Riasy', rp, ruv, rt, [vaha_vrch.get(int(a), []) or [(ix_kosti['head'], 1.0)] for a in rs], mat_r)
    # --- proxy siete
    vrstvy = sorted([pd[1]['z_depth'] for pd in proxy if pd[0]['mhclo'].split('/')[0] in ('top', 'bottom', 'dress', 'outfit', 'socks', 'shoes')])
    vonkajsie = []
    vonkajsie_vsetky = []
    for polozka, d, prie in proxy:
        if polozka['mhclo'].split('/')[0] in ('top', 'bottom', 'dress', 'outfit'):
            vonkajsie_vsetky.append((polozka.get('vrstva', 0), napasuj(d, v)))
            if polozka.get('vrstva', 0) > 0:
                vonkajsie.append((polozka['vrstva'], vonkajsie_vsetky[-1][1]))
    konecne = {}
    ODEV = ('top', 'bottom', 'dress', 'outfit')
    je_odev = lambda po: po['mhclo'].split('/')[0] in ODEV or po.get('vrstva', 0) > 0

    def zatlac_pod(coords, vrstva):
        """Vrcholy vnútorného kusa, ktoré by trčali cez vonkajší kus, idú tesne pod neho."""
        from scipy.spatial import cKDTree
        for (vr, co, no) in konecne.values():
            if vr <= vrstva:
                continue
            dd, ii = cKDTree(co).query(coords, k=6, distance_upper_bound=1.1)
            for i in np.nonzero(np.isfinite(dd[:, 0]))[0]:
                nn = ii[i][np.isfinite(dd[i])]
                r_ = coords[i] - co[nn]
                sd = (r_ * no[nn]).sum(1)
                tg = np.linalg.norm(r_ - sd[:, None] * no[nn], axis=1)
                bl = tg < 0.16
                if not bl.any():
                    continue
                vah = 1.0 / (tg[bl] + 0.02)
                sm = (sd[bl] * vah).sum() / vah.sum()
                if sm > -0.05:
                    n_ = (no[nn][bl] * vah[:, None]).sum(0); n_ /= np.linalg.norm(n_) + 1e-9
                    coords[i] -= n_ * (sm + 0.06)
        return coords

    # vonkajšie kusy sa stavajú prvé
    poradie_pr = sorted(range(len(proxy)), key=lambda i: -proxy[i][0].get('vrstva', 0))
    for polozka, d, prie in [proxy[i] for i in poradie_pr]:
        pv, pvt, pf = load_obj(os.path.join(prie, d['obj']))
        if len(pv) != len(d['refs']):
            print('POZOR: počet vrcholov nesedí', polozka['mhclo'], len(pv), len(d['refs']))
            continue
        coords = napasuj(d, v)
        kat0 = polozka['mhclo'].split('/')[0]
        vnut = [c_ for (vr, c_) in vonkajsie_vsetky if vr < polozka.get('vrstva', 0)] if kat0 in ('top', 'bottom', 'dress', 'outfit') else []
        if vnut and not polozka.get('bez_odsunu'):
            from scipy.spatial import cKDTree
            ptri = []
            for fv, ft, g in pf:
                for q in range(1, len(fv) - 1):
                    ptri.append([fv[0], fv[q], fv[q + 1]])
            pn = normaly(coords, np.array(ptri), len(coords))
            odsun = np.zeros(len(coords))
            for c_ in vnut:
                t = cKDTree(c_)
                for i, nn in enumerate(t.query_ball_point(coords, 0.4)):
                    if nn:
                        sd = (c_[nn] - coords[i]) @ pn[i]
                        odsun[i] = max(odsun[i], sd.max() + 0.025)
            # vyhladiť odsun po susedoch, nech látka nie je hrboľatá
            sus = {}
            for fv, ft, g in pf:
                for i in range(len(fv)):
                    a_, c2 = fv[i], fv[(i + 1) % len(fv)]
                    sus.setdefault(a_, set()).add(c2); sus.setdefault(c2, set()).add(a_)
            for _ in range(3):
                odsun = np.array([max(odsun[i], np.mean([odsun[n] for n in sus.get(i, (i,))]) * 0.9) for i in range(len(odsun))])
            coords = coords + pn * np.clip(odsun, 0, 0.5)[:, None]
        if kat0 in ('top', 'bottom', 'dress', 'outfit') and vrstvy:
            vrstva = polozka.get('vrstva', vrstvy.index(d['z_depth']) if d['z_depth'] in vrstvy else 0)
            if vrstva > 0:
                ptri = []
                for fv, ft, g in pf:
                    for q in range(1, len(fv) - 1):
                        ptri.append([fv[0], fv[q], fv[q + 1]])
                pn = normaly(coords, np.array(ptri), len(coords))
                coords = coords + pn * 0.04 * vrstva
        if je_odev(polozka):
            coords = zatlac_pod(np.array(coords, float), polozka.get('vrstva', 0))
            ptri = np.array([[fv[0], fv[q], fv[q + 1]] for fv, ft, g in pf for q in range(1, len(fv) - 1)])
            no_ = normaly(coords, ptri, len(coords))
            # povrch zahustiť o stredy hrán a trojuholníkov (riedka sieť by nechala vnútorný kus prerážať)
            pb, nbod = [coords], [no_]
            for a_, b_, c_ in ((0.5, 0.5, 0), (0, 0.5, 0.5), (0.5, 0, 0.5), (1 / 3, 1 / 3, 1 / 3), (0.67, 0.17, 0.16), (0.17, 0.67, 0.16), (0.16, 0.17, 0.67)):
                pb.append(coords[ptri[:, 0]] * a_ + coords[ptri[:, 1]] * b_ + coords[ptri[:, 2]] * c_)
                nn_ = no_[ptri[:, 0]] * a_ + no_[ptri[:, 1]] * b_ + no_[ptri[:, 2]] * c_
                nbod.append(nn_ / (np.linalg.norm(nn_, axis=1, keepdims=True) + 1e-9))
            konecne[id(polozka)] = (polozka.get('vrstva', 0), np.concatenate(pb), np.concatenate(nbod))
        if polozka.get('pod_odev'):
            coords = zatlac_pod(np.array(coords, float), -1)      # ponožka topánky nesmie trčať cez nohavice
        mm = nacitaj_mhmat(os.path.join(prie, d['mat'])) if d['mat'] else {}
        pvt_cache = pvt; coords_cache = coords
        stitky = None
        tex_meno = (mm.get('diffuseTexture') or [None])[0]
        obr = polozka.get('textura') or najdi_obrazok(prie, tex_meno)
        alfa = polozka.get('alfa')
        d_vlasy = polozka['mhclo'].startswith(('hair/', 'facial_hair/'))   # vlasy a brady: zachovať pramene
        tex = None
        if obr:
            im = Image.open(obr)
            if 'duhovka' in polozka:
                a = np.asarray(im.convert('RGBA'), np.float32) / 255.0
                rgb = a[..., :3]
                mx_ = rgb.max(-1); mn_ = rgb.min(-1)
                sat = (mx_ - mn_) / np.maximum(mx_, 1e-3)
                iris = np.clip((sat - 0.25) / 0.2, 0, 1) * np.clip((0.85 - mx_) / 0.15, 0, 1)
                f = np.array(polozka['duhovka'], np.float32)
                lum = rgb @ np.array([0.3, 0.59, 0.11], np.float32)
                ref = (lum * iris).sum() / max(iris.sum(), 1)
                nove = np.clip(f[None, None, :] * (lum / max(ref, 0.03))[..., None], 0, 1)
                a[..., :3] = rgb * (1 - iris[..., None]) + nove * iris[..., None]
                im = Image.fromarray((a * 255).astype(np.uint8), 'RGBA')
            if polozka.get('bez_vzoru'):
                # jednofarebná látka: vzor (kvety, maskáč, logo) preč, ostane jemné zrno a väzba
                a = np.asarray(im.convert('RGBA'), np.float32)
                z_ = latka_zrno(a.shape[:2], 11)
                a[..., :3] = np.clip(z_[..., None] * 0.5 * 255, 0, 255)
                im = Image.fromarray(a.astype(np.uint8), 'RGBA')
            if 'prefarbi' in polozka:
                im = prefarbi_casti(im, polozka['prefarbi'], pf, pvt_cache, coords_cache, kl)
            if 'farba' in polozka:   # prefarbenie (vlasy, látka)
                f = np.array(polozka['farba'], np.float32)
                a = np.array(im.convert('RGBA'), np.float32)
                lum = (a[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32)) / 255.0
                if polozka.get('pramene', d_vlasy):
                    a[..., :3] = pramene(lum, a[..., 3] / 255.0, pf, pvt_cache)[..., None] * f[None, None, :] / f.max() * min(1.0, f.max() * 1.18) * 255
                    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
                    lum = None
                if lum is not None:
                    ref = lum.mean() if lum.size else 0.5
                    rgb = np.clip(f[None, None, :] * (lum / max(ref, 0.05))[..., None] * 255, 0, 255)
                    a[..., :3] = rgb
                    im = Image.fromarray(a.astype(np.uint8), 'RGBA')
            if 'pasy' in polozka:
                im = nakresli_pasy(im, polozka['pasy'], pf, pvt, coords, kl)
            mx = polozka.get('max_tex', 1024)
            if max(im.size) > mx:
                im = im.resize((mx, mx * im.size[1] // im.size[0]), Image.LANCZOS)
            if alfa is None:
                al = np.asarray(im.convert('RGBA'))[..., 3]
                alfa = 'MASK' if (al < 250).mean() > 0.02 else None
                if alfa and kat0 in ODEV:
                    # odev býva nepriehľadný, priehľadné je len okolie textúry – drobné dierky zaplátať
                    Yp, _x = uv_polohy(pf, pvt, coords, im.size[0], im.size[1], 0)
                    pouz_ = ~np.isnan(Yp)
                    if pouz_.any() and (al[pouz_] < 128).mean() < 0.04:
                        alfa = None
                        from scipy.ndimage import distance_transform_edt
                        ar_ = np.array(im.convert('RGBA'))
                        _d, (iy_, ix_) = distance_transform_edt(ar_[..., 3] < 200, return_indices=True)
                        ar_ = ar_[iy_, ix_]; ar_[..., 3] = 255
                        im = Image.fromarray(ar_, 'RGBA')
            if 'oblasti' in polozka:
                stitky, im = oblasti_tvari(polozka, im, pf, pvt, coords, kl)
            tex = glb.obrazok(im, alfa is not None, 88, False, polozka.get('kluc'))
        if tex is None and 'farba' in polozka and len(pvt):
            z_ = latka_zrno((512, 512), 13)
            f = np.array(polozka['farba'], np.float32)
            tex = glb.obrazok(Image.fromarray(np.clip(f[None, None, :] * z_[..., None] * 255, 0, 255).astype(np.uint8)), False, 85)
        dc = [float(x) for x in mm.get('diffuseColor', ['1', '1', '1'])]
        farba = (1, 1, 1, 1) if tex is not None else ((*polozka['farba'], 1) if 'farba' in polozka else (dc[0], dc[1], dc[2], 1))
        kat = polozka['mhclo'].split('/')[0]
        obojs = polozka.get('obojstranny', alfa is not None or kat in ('top', 'bottom', 'dress', 'outfit', 'hat'))
        mat = glb.material(polozka.get('meno', d['obj']), tex, farba, alfa, polozka.get('drsnost', 0.85), None, obojs, polozka.get('tint'))
        maska_p = None
        vonk = [co for (vr, co, no) in konecne.values() if vr > polozka.get('vrstva', 0)] if kat0 in ('top', 'bottom', 'dress', 'outfit') else []
        if vonk:
            from scipy.spatial import cKDTree
            ptri = []
            for fv, ft, g in pf:
                for q in range(1, len(fv) - 1):
                    ptri.append([fv[0], fv[q], fv[q + 1]])
            pn = normaly(coords, np.array(ptri), len(coords))
            kr = np.zeros(len(coords), bool)
            for c_ in vonk:
                t = cKDTree(c_)
                for i, nn in enumerate(t.query_ball_point(coords, 0.3)):
                    if nn:
                        d_ = c_[nn] - coords[i]
                        l = np.linalg.norm(d_, axis=1) + 1e-9
                        if ((d_ @ pn[i]) / l > 0.3).sum() >= 2 or l.min() < 0.12:
                            kr[i] = True
            sus = {}
            for fv, ft, g in pf:
                for i in range(len(fv)):
                    a_, c2 = fv[i], fv[(i + 1) % len(fv)]
                    sus.setdefault(a_, set()).add(c2); sus.setdefault(c2, set()).add(a_)
            for _ in range(2):
                nk = kr.copy()
                for vi in np.nonzero(kr)[0]:
                    if not all(kr[n] for n in sus.get(vi, ())):
                        nk[vi] = False
                kr = nk
            maska_p = [not kr[fv].all() for fv, ft, g in pf]
        if 'orez' in polozka:
            o_ = polozka['orez']
            ry = kl[o_.get('ref', 'head')][1]
            nm_ = []
            for fi, (fv, ft, g) in enumerate(pf):
                c_ = coords[fv].mean(0)
                ok = True
                if 'y_max' in o_ and c_[1] - ry > o_['y_max']: ok = False
                if 'y_min' in o_ and c_[1] - ry < o_['y_min']: ok = False
                if 'x_max' in o_ and abs(c_[0]) > o_['x_max']: ok = False
                if 'z_min' in o_ and c_[2] - kl[o_.get('ref', 'head')][2] < o_['z_min']: ok = False
                nm_.append(ok and (maska_p is None or maska_p[fi]))
            maska_p = nm_
            if os.environ.get('OREZ_DBG'):
                ys = np.array([coords[fv].mean(0)[1] - ry for fv, ft, g in pf]); xs = np.array([abs(coords[fv].mean(0)[0]) for fv, ft, g in pf])
                print('OREZ', polozka.get('kluc'), 'y-ry rozsah', ys.min(), ys.max(), 'pri x<0.3:', ys[xs < 0.3].min() if (xs < 0.3).any() else None, ys[xs < 0.3].max() if (xs < 0.3).any() else None)
        if polozka.get('bez_nohy'):
            # nohavica a topánka pod sadrou preč (sadru dorobí hra)
            kn = kl[polozka['bez_nohy'] + '-knee']
            sg = np.sign(kn[0])
            nm_ = []
            for fi, (fv, ft, g) in enumerate(pf):
                c_ = coords[fv].mean(0)
                nm_.append((c_[0] * sg < 0 or c_[1] > kn[1] - 0.2) and (maska_p is None or maska_p[fi]))
            maska_p = nm_
        def _vahy(psrc_):
            zz = []
            for a in psrc_:
                acc = {}
                for r, w in zip(d['refs'][a], d['w'][a]):
                    if w <= 0:
                        continue
                    for k_, wk in vaha_vrch.get(int(r), []):
                        acc[k_] = acc.get(k_, 0) + w * wk
                zz.append(list(acc.items()))
            return zz
        if 'oblasti' in polozka and stitky is not None:
            for obl in sorted(set(stitky)):
                mr = [(maska_p is None or maska_p[i]) and stitky[i] == obl for i in range(len(pf))]
                if not any(mr):
                    continue
                ppos, puv, ptris, psrc = rozdel_uv(pf, coords, pvt, mr)
                mat_r = glb.material(polozka.get('meno', d['obj']) + '_' + obl, tex, farba, alfa, polozka.get('drsnost', 0.85), None, obojs, None if obl == 'povodne' else obl)
                pridaj_siet(polozka.get('meno', d['obj']) + '_' + obl, ppos, puv, ptris, _vahy(psrc), mat_r)
        else:
            ppos, puv, ptris, psrc = rozdel_uv(pf, coords, pvt, maska_p)
            pridaj_siet(polozka.get('meno', d['obj']), ppos, puv, ptris, _vahy(psrc), mat)
        vahy_p = []
        for a in range(len(coords)):
            acc = {}
            for r, w in zip(d['refs'][a], d['w'][a]):
                if w > 0:
                    for k_, wk in vaha_vrch.get(int(r), []):
                        acc[k_] = acc.get(k_, 0) + w * wk
            vahy_p.append(list(acc.items()))
        hotove_kusy[polozka.get('meno', d['obj'])] = (coords, pf, vahy_p)
    for dop in spec.get('doplnky', []):
        if dop['typ'] == 'satka':
            satka(dop, v, glb, pridaj_siet, vaha_vrch, kl)
        elif dop['typ'] == 'zastera' and dop.get('na') in hotove_kusy:
            zastera(dop, hotove_kusy[dop['na']], glb, pridaj_siet, kl, lambda P_: zatlac_pod(P_, 0))
        elif dop['typ'] == 'vesta' and dop.get('na') in hotove_kusy:
            vesta(dop, hotove_kusy[dop['na']], glb, pridaj_siet, kl, {ix_kosti[n_] for n_ in ix_kosti if 'upperarm' in n_ or 'lowerarm' in n_})
        elif dop['typ'] == 'strnisko':
            strnisko(dop, v, glb, pridaj_siet, vaha_vrch, kl)
        elif dop['typ'] == 'rukavica':
            rukavica(dop, v, glb, pridaj_siet, vaha_vrch, ix_kosti, hlava_kosti)
        elif dop['typ'] == 'rukav':
            rukav(dop, v, glb, pridaj_siet, vaha_vrch, ix_kosti, hlava_kosti)
    n = glb.zapis(vystup)
    vyska = (v[telo_ix][:, 1].max() - dno) * 0.1
    print('ULOZENE', vystup, n // 1024, 'kB, výška %.2f m' % vyska, 'kostí', len(poradie))
    return pouzite


if __name__ == '__main__':
    spec = json.load(open(sys.argv[1]))
    postav(spec, sys.argv[2])
