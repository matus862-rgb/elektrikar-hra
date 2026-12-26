"""pokaz_ulozene.py zdroj cieľ počet semeno – z dobrých uložených hier vyrobí poškodené (na skúšku --nacitaj_fuzz=cieľ)"""
import json, random, sys, os, copy
Z, C, N, S = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]); r = random.Random(S)
ZLE = [None, -1, 0, 99, 1e9, 0.5, "", "x", "panel", [], {}, [1, 2], {"a": 1}, True, False, "o:main:0", [None], "Infinity"]
def cesty(o, c=()):
    if isinstance(o, dict):
        for k in o: yield c + (k,); yield from cesty(o[k], c + (k,))
    elif isinstance(o, list):
        for i in range(len(o)): yield c + (i,); yield from cesty(o[i], c + (i,))
subory = sorted(os.listdir(Z))
for n in range(N):
    f = r.choice(subory); d = json.load(open(os.path.join(Z, f)))
    for _ in range(r.choice([1, 1, 2, 4])):
        v = list(cesty(d))
        if not v: break
        c = r.choice([x for x in v if len(x) <= r.choice([1, 2, 3, 5])] or v); o = d
        for k in c[:-1]: o = o[k]
        a = r.random()
        if a < 0.25: del o[c[-1]]
        elif a < 0.35 and isinstance(o, list): o.append(copy.deepcopy(o[c[-1]]))
        elif a < 0.45 and isinstance(o, dict): o["cudzie_%d" % r.randint(0, 9)] = copy.deepcopy(o[c[-1]])
        else: o[c[-1]] = copy.deepcopy(r.choice(ZLE))
    json.dump(d, open(os.path.join(C, "%04d_%s" % (n, f)), "w"))
