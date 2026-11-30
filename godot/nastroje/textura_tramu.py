# Textúra tesaného dubového trámu: vlákna pozdĺž šírky (u), letokruhy, hrče, praskliny, stopy po tesle.
# Bezšvová v oboch smeroch. Výstup: <id>_diff.jpg, _nor.jpg, _arm.jpg (ao, drsnosť, kov).
import numpy as np, sys
from PIL import Image
Wd, Ht = 2048, 512
rng = np.random.default_rng(11)
x = np.arange(Wd)[None, :] / Wd
y = np.arange(Ht)[:, None] / Ht

def sum_vln(n, kx_max, ky_max, decay=1.0):
    out = np.zeros((Ht, Wd))
    for _ in range(n):
        kx = rng.integers(0, kx_max + 1); ky = rng.integers(0, ky_max + 1)
        if kx == 0 and ky == 0: continue
        a = 1.0 / (1 + np.hypot(kx, ky)) ** decay
        out += a * np.sin(2 * np.pi * (kx * x + ky * y) + rng.uniform(0, 6.28))
    return out / np.abs(out).max()

def per_d(a, b):  # periodická vzdialenosť
    d = np.abs(a - b); return np.minimum(d, 1 - d)

# deformácia vlákien
war = sum_vln(60, 6, 3) * 0.05 + sum_vln(80, 24, 6, 0.6) * 0.008 + sum_vln(30, 2, 10, 0.4) * 0.05
faza = y + war
# hrče – ťahajú letokruhy okolo seba
hrce = [(0.18, 0.55, 0.06), (0.52, 0.25, 0.04), (0.81, 0.72, 0.07), (0.66, 0.45, 0.03)]
tma_hrc = np.zeros((Ht, Wd))
for cx, cy, r in hrce:
    dx = per_d(x, cx) * 4.0; dy = per_d(y, cy)   # textúra je 4:1
    d2 = (dx ** 2 + dy ** 2) / r ** 2
    faza += 0.12 * r / 0.06 * np.exp(-d2 * 0.12) * np.tanh((y - cy) / (r * 0.6))
    tma_hrc = np.maximum(tma_hrc, np.clip(1.3 - d2 ** 0.5, 0, 1) ** 0.7)
N = 14  # počet letokruhov na výšku textúry
krh = (faza * N) % 1.0
neskore = np.clip((krh - 0.45) / 0.45, 0, 1) ** 1.6 * np.clip((1.0 - krh) / 0.06, 0, 1)  # tmavé neskoré drevo
jemne = sum_vln(120, 200, 40, 0.3)
jemne = (jemne - jemne.min()) / (jemne.max() - jemne.min())
pory = (np.random.default_rng(3).random((Ht, Wd)) > 0.985).astype(float)
pory = np.array(Image.fromarray((pory * 255).astype(np.uint8)).resize((Wd, Ht)).filter(__import__('PIL.ImageFilter', fromlist=['x']).BoxBlur(1))) / 255.0
# praskliny pozdĺž vlákien
prask = np.zeros((Ht, Wd))
for i in range(5):
    cy = rng.uniform(0.1, 0.9); x0 = rng.uniform(0, 1); ln = rng.uniform(0.25, 0.7)
    vlna = cy + sum_vln(20, 5, 0) [0:1, :] * 0.02 + war[0:1, :] * 0.5
    t = ((x - x0) % 1.0) / ln
    hlbka = np.where(t < 1, np.sin(np.clip(t, 0, 1) * np.pi) ** 0.5, 0)
    sir = 0.004 + 0.004 * hlbka
    prask = np.maximum(prask, hlbka * np.clip(1 - np.abs(y - vlna) / sir, 0, 1))
# stopy po tesle – plytké priečne vlny pozdĺž dĺžky
tesla = np.sin(2 * np.pi * (x * 22 + sum_vln(10, 3, 1) * 0.3)) * 0.5 + 0.5
tesla = tesla ** 3
fl = sum_vln(40, 4, 2, 0.5)
pruhy = sum_vln(60, 3, 60, 0.2)
vlakna = sum_vln(200, 10, 180, 0.05)
sedive = np.clip(sum_vln(30, 5, 3, 0.7) * 1.5 - 0.3, 0, 1)
# farba
svetle = np.array([0.50, 0.38, 0.25]); tmave = np.array([0.24, 0.16, 0.10])
t = 0.2 + 0.5 * neskore + 0.15 * (jemne - 0.5) + 0.15 * fl + 0.12 * pruhy + 0.16 * vlakna + 0.6 * tma_hrc
t = np.clip(t, 0, 1)[..., None]
col = svetle * (1 - t) + tmave * t
col *= (1 - 0.5 * pory[..., None])
col *= (1 - 0.75 * prask[..., None])
col *= (0.9 + 0.1 * tesla[..., None])
siva = col.mean(-1, keepdims=True) * np.array([1.0, 0.97, 0.92])
col = col * (1 - 0.45 * sedive[..., None]) + siva * 0.45 * sedive[..., None]
# výška
h = 0.25 * neskore + 0.15 * jemne + 0.12 * vlakna - 1.2 * prask + 0.35 * tesla - 0.25 * pory - 0.3 * tma_hrc
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
s = 3.0
nx, ny, nz = -gx * s, gy * s, np.ones_like(h)
l = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
nor = np.stack([nx / l, ny / l, nz / l], -1) * 0.5 + 0.5
ao = np.clip(1 - 0.8 * prask - 0.2 * pory, 0, 1)
rgh = np.clip(0.72 + 0.12 * neskore + 0.2 * prask - 0.06 * tesla + 0.05 * fl, 0, 1)
arm = np.stack([ao, rgh, np.zeros_like(ao)], -1)
out = sys.argv[1]
def ulož(a, n):
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(f"{out}/tram_dub_{n}.jpg", quality=90)
ulož(col ** (1 / 1.0), "diff"); ulož(nor, "nor"); ulož(arm, "arm")
print("ok")
