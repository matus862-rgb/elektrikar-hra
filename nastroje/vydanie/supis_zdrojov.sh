#!/bin/bash
# supis_zdrojov.sh – zistí, čo ktorá scéna načítava z balíka, a zapíše godot/skripty/zdroje_scen.gd
# (hra podľa toho načítava vopred na pozadí). Spustiť, keď do izieb alebo dediny pribudnú nové veci.
# S prepínačom --over iba porovná, či je súpis aktuálny.
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"
D=$(mktemp -d)
[ "$1" = "--over" ] || rm -rf povrchy   # druhy povrchov sa uložia nanovo
for q in 1 2; do
  for n in $(seq 1 $KAPITOL); do timeout 120 "$G" --headless --path . -- --kapitola=$n --kvalita=$q --supis_zdrojov 2>&1 | grep '^ZDROJ ' | cut -c7- | sort -u > $D/k_${q}_$n; done
  timeout 120 "$G" --headless --path . -- --dedina=0 --dedina_stav=$KAPITOL --kvalita=$q --supis_zdrojov 2>&1 | grep '^ZDROJ ' | cut -c7- | sort -u > $D/d_$q
done
for q in 0 3; do for a in "--dedina=0 --dedina_stav=$KAPITOL" --kapitola=1 --kapitola=2; do timeout 120 "$G" --headless --path . -- $a --kvalita=$q --supis_zdrojov >/dev/null 2>&1; done; done
echo "druhov povrchov: $(ls povrchy | wc -l)"
python3 -I - "$D" "$PROJ/skripty/zdroje_scen.gd" "$1" <<'PY'
import sys,json,os
K=int(os.environ["KAPITOL"])
D,kam,over=sys.argv[1],sys.argv[2],(sys.argv[3] if len(sys.argv)>3 else '')
c=lambda n:[l.rstrip('\n') for l in open(os.path.join(D,n))]
ded={q:c(f'd_{q}') for q in (1,2)}
kap={q:{n-1:c(f'k_{q}_{n}') for n in range(1,K+1)} for q in (1,2)}
assert all(ded.values()) and all(v for q in kap for v in kap[q].values()), 'niektorá scéna nič nevypísala'
# čo používajú všetky scény (ruky, náradie), je v spoločnom zozname
sp={q:sorted(set(ded[q]).intersection(*map(set,kap[q].values()))) for q in (1,2)}
o=['extends RefCounted','## Čo ktorá scéna načítava z balíka – aby sa to dalo načítať vopred na pozadí.','## Vygenerované skriptom nastroje/vydanie/supis_zdrojov.sh – neupravovať ručne.','## Prvý index: 0 = nízka a stredná kvalita, 1 = vysoká a ultra.','']
pole=lambda z:'['+', '.join(json.dumps(x) for x in z)+']'
o.append('const SPOLOCNE := [\n\t'+',\n\t'.join(pole(sp[q]) for q in (1,2))+',\n]')
o.append('const DEDINA := [\n\t'+',\n\t'.join(pole([x for x in ded[q] if x not in sp[q]]) for q in (1,2))+',\n]')
o.append('const KAPITOLY := [')
for q in (1,2):
    o.append('\t[\n\t\t'+',\n\t\t'.join(pole([x for x in kap[q][i] if x not in sp[q]]) for i in range(K))+',\n\t],')
o.append(']')
o.append('''

static func dedina(kvalita: int) -> Array:
	var q := 0 if kvalita <= 1 else 1
	return SPOLOCNE[q] + DEDINA[q]


static func kapitola(i: int, kvalita: int) -> Array:
	var q := 0 if kvalita <= 1 else 1
	return SPOLOCNE[q] + (KAPITOLY[q][i] if i >= 0 and i < KAPITOLY[q].size() else [])


## Všetko, čo hra pri tejto kvalite použije (každá vec raz, v poradí príbehu).
static func vsetko(kvalita: int) -> Array:
	var q := 0 if kvalita <= 1 else 1
	var von := {}
	for z in [SPOLOCNE[q], DEDINA[q]] + KAPITOLY[q]:
		for x in z:
			von[x] = true
	return von.keys()''')
t='\n'.join(o)+'\n'
for q in (1,2): print('kvalita',q,'spoločné',len(sp[q]),'dedina',len(ded[q]),'kapitoly',[len(v) for v in kap[q].values()])
if over=='--over':
    akt=open(kam,encoding='utf-8').read()
    print('SUPIS ZDROJOV','je aktuálny' if akt==t else 'CHYBA: nie je aktuálny – spusti supis_zdrojov.sh')
else:
    open(kam,'w',encoding='utf-8').write(t); print('zapísané',kam,len(t),'B')
PY
rm -rf "$D"
