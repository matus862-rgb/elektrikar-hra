extends RefCounted
## Zhoda rozohranej kapitoly medzi dvoma hráčmi. Stav sa rozloží na malé kúsky (kľúč → hodnota) a kamarátovi idú
## len tie, ktoré zmenil sám hráč. Obaja tak môžu robiť naraz a nikto druhému neprepíše čerstvo zapojenú žilu.
## Kľúč: skupina, prístroj, vec – oddelené tabulátorom (napr. „tp\tbox\tpanel|box#0“).

const O := "\t"
const JEDNA := ["bh", "odiz", "mz", "vyp"]                       # slovníky s jednou úrovňou
const DVE := ["tp", "rt"]                                        # prístroj → žila → hodnota
const MNOZINY := ["zobrate", "otvorene", "namontovane", "kable", "zdv"]   # len pribúdajú
const HODNOTY := ["hlavny", "tv", "okP", "mpN", "mpPE", "svieti", "wgid"]
const MOD_Z := ["t", "slot", "inv", "pre"]                       # základ prístroja na lište (vždy spolu)
const MOD_V := ["on", "in", "nin"]                               # to, čo sa na ňom mení


## Celé čísla sa po ceste internetom zmenia na desatinné (1 → 1.0) – pre porovnanie ich zjednotí.
static func cisla(v):
	if v is float and is_finite(v) and v == floorf(v) and absf(v) < 1e15:
		return int(v)
	if v is Array:
		return v.map(func(x): return cisla(x))
	if v is Dictionary:
		var d := {}
		for kk in v:
			d[kk] = cisla(v[kk])
		return d
	return v


static func plocho(st: Dictionary) -> Dictionary:
	var o := {}
	for g in JEDNA:
		for a in st.get(g, {}):
			o[g + O + str(a)] = cisla(st[g][a])
	for g in DVE:
		for a in st.get(g, {}):
			for b in st[g][a]:
				o[g + O + str(a) + O + str(b)] = cisla(st[g][a][b])
	for g in MNOZINY:
		for x in st.get(g, []):
			o[g + O + str(cisla(x))] = 1
	for id in st.get("zem", {}):
		o["zem" + O + str(id)] = cisla(st["zem"][id])
	for a in st.get("kryt", {}):
		var c: Dictionary = st["kryt"][a]
		o["kryt" + O + str(a) + O + "st"] = c["st"]
		for i in c["s"].size():
			var s := int(c["s"][i])
			# 1 = skrutka sa práve krúti: pre kamaráta je ešte v pôvodnej polohe
			o["kryt" + O + str(a) + O + str(i)] = s if s != 1 else (2 if c["st"] == "on" else 3)
	for a in st.get("wg", {}):
		for w in st["wg"][a]:
			o["wg" + O + str(a) + O + str(w["id"])] = cisla([w["n"], w.get("x"), w.get("y")])
	for m in st.get("mods", []):
		var z := {}
		for f in MOD_Z:
			if m.get(f) != null:
				z[f] = cisla(m[f])
		var kl := "mods" + O + str(m["id"])
		o[kl] = z
		for f in MOD_V:
			if m.has(f):
				o[kl + O + f] = cisla(m[f])
	var ws: Array = st.get("allW", [])
	for i in ws.size():
		o["allW" + O + str(i)] = cisla(ws[i])
	for g in HODNOTY:
		if st.has(g):
			o[g] = cisla(st[g])
	return o


static func _txt(v) -> String:
	return JSON.stringify(v, "", true)


## Čo sa zmenilo: [[kľúč, nová hodnota alebo null (zmizlo)], …], v poradí, v akom sa má použiť.
static func rozdiel(stare: Dictionary, nove: Dictionary) -> Array:
	var o: Array = []
	for kk in nove:
		if not stare.has(kk) or _txt(stare[kk]) != _txt(nove[kk]):
			o.append([kk, nove[kk]])
	for kk in stare:
		if not nove.has(kk):
			o.append([kk, null])
	o.sort_custom(func(a, b): return a[0] < b[0])
	return o


## Použije zmeny na rozložený stav (záznam o tom, čo kamarát vie).
static func pouzi_plocho(pl: Dictionary, zmeny: Array) -> void:
	for z in zmeny:
		if z[1] == null:
			pl.erase(z[0])
		else:
			pl[z[0]] = cisla(z[1])      # inak by sa kamarátova zmena vrátila späť ako moja


## Sú zmeny od kamaráta v poriadku (poškodená správa, iná verzia hry)?
static func platne(zmeny) -> bool:
	if not (zmeny is Array):
		return false
	for z in zmeny:
		if not (z is Array and z.size() == 2 and z[0] is String):
			return false
		var p: PackedStringArray = str(z[0]).split(O)
		var g := p[0]
		var v = z[1]
		if g in HODNOTY:
			if p.size() != 1 or v == null:
				return false
		elif g == "bh":
			if p.size() != 2 or not (v == null or ((v is int or v is float) and is_finite(float(v)))):
				return false
		elif g in JEDNA or g in MNOZINY or g == "zem" or g == "allW":
			if p.size() != 2 or (g == "allW" and not (p[1].is_valid_int() and v is Array)) or (g == "zem" and v != null and not (v is Dictionary)):
				return false
			if g == "zobrate" and not p[1].is_valid_int():
				return false
		elif g in DVE:
			if p.size() != 3:
				return false
		elif g == "kryt":
			if p.size() != 3 or v == null or not (p[2] == "st" or (p[2].is_valid_int() and (v is int or v is float) and int(p[2]) >= 0 and int(p[2]) < 8)):
				return false
		elif g == "wg":
			if p.size() != 3 or not (v == null or (v is Array and v.size() == 3 and v.all(func(x): return x == null or ((x is int or x is float) and is_finite(float(x)))) and v[0] != null)):
				return false
		elif g == "mods":
			if not (p.size() == 2 and (v == null or v is Dictionary) or p.size() == 3 and p[2] in MOD_V):
				return false
		else:
			return false
	return true


## Použije zmeny priamo na stav hry. Mení sa na mieste, aby rozrobené veci (ťahaná žila, krútiaca sa skrutka)
## nestratili svoj prístroj.
static func pouzi(st: Dictionary, zmeny: Array) -> void:
	for z in zmeny:
		var p: PackedStringArray = str(z[0]).split(O)
		var g := p[0]
		var v = cisla(z[1])
		if g in HODNOTY:
			st[g] = v
		elif g in JEDNA or g == "zem":
			if v == null:
				st[g].erase(p[1])
			else:
				st[g][p[1]] = v
		elif g in MNOZINY:
			var x = int(p[1]) if g == "zobrate" else p[1]
			if v != null and not st[g].has(x):
				st[g].append(x)
		elif g in DVE:
			if v == null:
				if st[g].has(p[1]):
					st[g][p[1]].erase(p[2])
			else:
				if not st[g].has(p[1]):
					st[g][p[1]] = {}
				st[g][p[1]][p[2]] = v
		elif g == "kryt":
			if not st[g].has(p[1]):
				st[g][p[1]] = {"st": "on", "s": [2, 2, 2, 2] if p[1] == "panel" else [2, 2]}
			var c: Dictionary = st[g][p[1]]
			if p[2] == "st":
				c["st"] = v
			else:
				while c["s"].size() <= int(p[2]):
					c["s"].append(2)
				c["s"][int(p[2])] = v
		elif g == "allW":
			if int(p[1]) < st[g].size():
				st[g][int(p[1])] = v
		elif g == "wg":
			if not st[g].has(p[1]):
				st[g][p[1]] = []
			var naj = null
			for w in st[g][p[1]]:
				if str(w["id"]) == p[2]:
					naj = w
			if v == null:
				if naj != null:
					st[g][p[1]].erase(naj)
				continue
			if naj == null:
				naj = {"id": p[2], "n": v[0]}
				st[g][p[1]].append(naj)
			naj["n"] = v[0]
			for i in 2:
				if v[i + 1] == null:
					naj.erase(["x", "y"][i])
				else:
					naj[["x", "y"][i]] = v[i + 1]
			# rovnaké poradie u oboch hráčov, aby svorky stáli na rovnakých miestach
			st[g][p[1]].sort_custom(func(a, b): return [str(a["id"]).substr(1).to_int(), str(a["id"])] < [str(b["id"]).substr(1).to_int(), str(b["id"])])
		elif g == "mods":
			var m = null
			for q in st[g]:
				if str(q["id"]) == p[1]:
					m = q
			if p.size() == 2:
				if v == null:
					if m != null:
						st[g].erase(m)
					continue
				if m == null:
					m = {"id": p[1], "in": [], "on": false}
					st[g].append(m)
				for f in v:
					if f in MOD_Z:
						m[f] = v[f]
			elif m != null and v != null:
				m[p[2]] = v


## Skrátený otlačok stavu – či ho majú obaja rovnaký. Poradie dierok na lište a číslo ďalšej svorky nie sú podstatné.
static func otlacok(pl: Dictionary) -> String:
	var kl: Array = pl.keys().filter(func(x): return not (str(x).begins_with("bh" + O) or x == "wgid"))
	kl.sort()
	return "\n".join(kl.map(func(x): return str(x) + "=" + _txt(pl[x]))).md5_text().left(12)
