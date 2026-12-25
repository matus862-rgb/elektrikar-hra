# pridaj({"slovensky text": [cs, de, en, pl, hu]}) – doplní preklady do data/preklady
import json, os
D = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', 'godot', 'data', 'preklady'))
def pridaj(T):
    for i, j in enumerate(['cs', 'de', 'en', 'pl', 'hu']):
        p = '%s/%s.json' % (D, j); raw = open(p, encoding='utf8').read(); d = json.loads(raw)
        assert json.dumps(d, ensure_ascii=False, indent=0, separators=(',', ': ')) == raw
        for k, v in T.items():
            if k not in d: d[k] = v[i]
            elif i == 0: print('už je:', k, '->', d[k])
        open(p, 'w', encoding='utf8').write(json.dumps(d, ensure_ascii=False, indent=0, separators=(',', ': ')))
