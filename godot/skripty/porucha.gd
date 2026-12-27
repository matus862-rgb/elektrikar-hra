extends RefCounted
## Nočné poruchy: do hotového domu prišiel sused Fero „niečo doladiť“ a odvtedy tam niečo nesvieti alebo
## vypadáva istič. Hráč zistí, čo nefunguje, skúšačkou nájde, kam prúd ešte ide, a chybu opraví.
##
## Porucha vzniká z hotového zapojenia domu (data/hotove.json): jedna až tri zmeny, ktoré by sa tak prejavili
## aj v skutočnosti – uvoľnená žila, skrat vo svorke, nulák mimo chrániča, zámena nuláka s ochranným vodičom.

const JZ := preload("res://skripty/jazyk.gd")
const EL := preload("res://skripty/elektrina.gd")
const OD_KAPITOLY := 6          # poruchy sa začnú objavovať po šiestej kapitole príbehu
const DVOJICA := 1000           # čísla porúch pre dvojicu (1000, 1001, …), aby sa nepomiešali s tými, čo každý rieši sám
const FUNKCNE := ["L", "N", "1", "2", "3", "4", "5", "6", "U", "V", "W"]   # svorky, cez ktoré ide spotrebičom prúd
const S_NULAKOM := ["stove", "wbox", "styk"]       # trojfázové, ktoré potrebujú aj nulák (stýkač pre cievku)
const TROJFAZOVE := {"stove": ["1", "2", "3"], "wbox": ["1", "2", "3"], "styk": ["1", "3", "5"], "siren": ["U", "V", "W"], "motor": ["U", "V", "W"]}

static var _hotove: Array = []


## Dom, ktorý ešte nie je postavený v 3D: len údaje, aby sa nad nimi dalo počítať zapojenie.
class Dom:
	var k := {}
	var kable := {}
	var mods := []
	var tp := {}
	var wg := {}
	var kryt := {}
	var rt := {}
	var odiz := {}
	var vyp := {}
	var hlavny := true
	var porucha := {}
	var el
	func nazov(id: String) -> String:
		if id == "panel":
			return JZ.t("Rozvádzač")
		for m in k.get("mounts", []):
			if m["id"] == id:
				return m.get("n", id)
		return id


static func hotovy(i: int) -> Dictionary:
	if _hotove.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/hotove.json"))
		_hotove = d if d is Array else []
	return _hotove[i].duplicate(true) if i >= 0 and i < _hotove.size() else {}


static func dom(kap: Dictionary, st: Dictionary) -> Dom:
	var h := Dom.new()
	h.k = kap.duplicate(true)
	h.k["wires"] = st["allW"].duplicate(true)
	for kl in st["kable"]:
		h.kable[kl] = true
	h.mods = st["mods"]
	h.tp = st["tp"]
	h.wg = st["wg"]
	h.kryt = st["kryt"]
	h.rt = st["rt"]
	h.odiz = st["odiz"]
	h.vyp = st["vyp"]
	h.el = EL.new(h)
	h.porucha = st["porucha"] if st.has("porucha") else {"istice": _istice(h)}
	return h


## Ktorý istič patrí ktorému obvodu – zapamätá sa, kým je dom v poriadku (uvoľnená fáza v rozvádzači by to utajila).
static func _istice(h) -> Dictionary:
	var o := {}
	for c in h.el.obvody():
		var m = h.el.modul_obvodu(c)
		if m:
			o[c["id"]] = m["id"]
	return o


static func istic(h, c: Dictionary) -> Variant:
	var m = h.el.modul_obvodu(c)
	return m if m != null else h.el.modul(str(h.porucha.get("istice", {}).get(c["id"], "")))


## Je istič obvodu zapnutý (aj keď k nemu práve nevedie žiadna žila)?
static func zapnuty(h, c: Dictionary) -> bool:
	var m = istic(h, c)
	return h.hlavny and m != null and m["on"]


# --- kam ide prúd ------------------------------------------------------------------------

static func _uzol(id: String, svorka: String) -> String:
	# všetky dierky jednej WAGO svorky sú spojené
	return id + ":" + (":".join(svorka.split(":").slice(0, 2)) if svorka.begins_with("w:") else svorka)


## Čo je na ktorej svorke: {"lamp:L": {"L1": true}, "lamp:N": {"N": true}, …}. Fáza ide od zapnutého ističa,
## cez zapnuté vypínače a len tam, kde sú žily naozaj zapojené.
static func rozvod(h) -> Dictionary:
	var sused := {}
	var na := {}
	var spoj := func(a: String, b: String) -> void:
		for x in [[a, b], [b, a]]:
			if not sused.has(x[0]):
				sused[x[0]] = []
			sused[x[0]].append(x[1])
	for w in h.k["wires"]:
		if not h.el.ma_kabel(w):
			continue
		for i in EL.CORES[w[2]].size():
			var kl: String = "%s|%s#%d" % [w[0], w[1], i]
			var a = h.el.tp(w[0]).get(kl)
			var b = h.el.tp(w[1]).get(kl)
			if a == null or b == null or str(a) == "X" or str(b) == "X":
				continue
			if w[0] == "panel":
				var zn := _znacka(h, str(a))
				if zn != "":
					var u := _uzol(w[1], str(b))
					if not na.has(u):
						na[u] = {}
					na[u][zn] = true
				if not sused.has(_uzol(w[1], str(b))):
					sused[_uzol(w[1], str(b))] = []
			else:
				spoj.call(_uzol(w[0], str(a)), _uzol(w[1], str(b)))
	# vypínače: jednoduchý spája L a ↑, striedavé prepínajú medzi dvoma vodičmi (druhý je otočený opačne)
	var poradie := 0
	for m in h.k["mounts"]:
		var id: String = m["id"]
		var zap: bool = h.vyp.get(id, false)
		if m["acc"] == "switch" and zap or m["acc"] in ["pir", "tlac"]:
			# snímač a tlačidlo zopnú len na chvíľu: či je zapojenie dobré, sa posudzuje, akoby práve zopli
			spoj.call(id + ":L", id + ":S")
		elif m["acc"] == "sw6":
			var prva := zap if poradie % 2 == 0 else not zap
			spoj.call(id + ":C", id + (":P1" if prva else ":P2"))
			poradie += 1
	var von := _rozlej(sused, na)
	# stýkač: kontakty 1–2, 3–4 a 5–6 pritiahne cievka, a tá potrebuje fázu zo svorky 1 aj nulák
	var pritiahol := false
	for m in h.k["mounts"]:
		if m["acc"] == "styk" and not _fazy(von.get(m["id"] + ":1", {})).is_empty() and von.get(m["id"] + ":N", {}).has("N"):
			for q in [["1", "2"], ["3", "4"], ["5", "6"]]:
				spoj.call(m["id"] + ":" + q[0], m["id"] + ":" + q[1])
			pritiahol = true
	return _rozlej(sused, na) if pritiahol else von


## Rozleje napätie zo svoriek pri rozvádzači (na) po spojených svorkách (sused).
static func _rozlej(sused: Dictionary, na: Dictionary) -> Dictionary:
	var von := {}
	for z in na:
		var rad := [z]
		var bol := {z: true}
		while not rad.is_empty():
			var u: String = rad.pop_back()
			if not von.has(u):
				von[u] = {}
			for zn in na[z]:
				von[u][zn] = true
			for v in sused.get(u, []):
				if not bol.has(v):
					bol[v] = true
					rad.append(v)
	return von


## Čo je na svorke rozvádzača: "L1"–"L3", "N", "PE" alebo "" (bez napätia, odpojené).
static func _znacka(h, svorka: String) -> String:
	if svorka in ["N", "PE"]:
		return svorka
	var c := svorka.split(":")
	var m = h.el.modul(c[1]) if c.size() > 1 else null
	if m == null or not h.hlavny or not m["on"] or not h.el.napajany(m):
		return ""
	return "N" if c[0] == "n" else "L%d" % int(m["in"][int(c[2])])


static func _fazy(s: Dictionary) -> Array:
	return s.keys().filter(func(x): return str(x).begins_with("L"))


## Ide do prístroja všetko, čo potrebuje?
static func funguje(h, id: String, r = null) -> bool:
	var rz: Dictionary = r if r != null else rozvod(h)
	var a: String = h.el.pristroj(id)
	if TROJFAZOVE.has(a):
		var f := {}
		for s in TROJFAZOVE[a]:
			for x in _fazy(rz.get(id + ":" + s, {})):
				f[x] = true
		return f.size() == 3 and (not a in S_NULAKOM or rz.get(id + ":N", {}).has("N"))
	if a in ["box", "switch", "sw6", "tlac"]:
		return true
	return not _fazy(rz.get(id + ":L", {})).is_empty() and rz.get(id + ":N", {}).has("N")


static func spotrebice(h) -> Array:
	return h.k["mounts"].filter(func(m): return m["acc"] not in ["box", "switch", "sw6", "tlac"]).map(func(m): return m["id"])


## Prečo by istič obvodu v skutočnosti vypadol: "skrat", "unik" (chránič) alebo "".
static func vypadne(h, c: Dictionary) -> String:
	var rz := rozvod(h)
	var m = h.el.modul_obvodu(c)
	if m == null:
		return ""
	for u in rz:
		if not str(u).split(":")[0] in c["devs"]:
			continue
		var f := _fazy(rz[u]).size()
		if f > 1 or f == 1 and (rz[u].has("N") or rz[u].has("PE")):
			return "skrat"
	if not m["t"] in ["rcbo", "rcbo3"]:
		return ""
	for z in h.el.zily("panel"):
		if z["ci"] == c["id"] and EL.zaklad(z["rola"]) == "N" and str(h.el.tp("panel").get(z["k"], "")) == "N":
			return "unik"
	for d in c["devs"]:
		var faza := false
		var kostra := false
		for s in FUNKCNE:
			var q: Dictionary = rz.get(d + ":" + s, {})
			faza = faza or not _fazy(q).is_empty()
			kostra = kostra or q.has("PE")
		if faza and kostra:
			return "unik"
	return ""


# --- výroba poruchy ------------------------------------------------------------------------

## Všetky zmeny jedného prístroja, ktoré sa prejavia: [{"druh", "d", "c", "zmeny": {žila: svorka alebo null}}].
static func moznosti(h) -> Array:
	var von: Array = []
	var pred := rozvod(h)
	var islo: Array = spotrebice(h).filter(func(x): return funguje(h, x, pred))
	for d in h.el.zariadenia():
		var p: Dictionary = h.el.tp(d)
		var zl: Array = h.el.zily(d)
		# uvoľnená žila: niečo prestane fungovať
		for z in zl:
			if z["rola"] in ["X", "PE"] or not p.has(z["k"]):
				continue
			var bolo = p[z["k"]]
			p.erase(z["k"])
			var r := rozvod(h)
			if islo.any(func(x): return not funguje(h, x, r)):
				von.append({"druh": "volna", "d": d, "c": z["ci"], "zmeny": {z["k"]: null}})
			p[z["k"]] = bolo
		# žila na zlej svorke (presun na voľné miesto alebo výmena dvoch): vypadne istič
		var kap := {}
		for t in h.el.svorky(d):
			if not t.get("iso", false):
				kap[t["id"]] = int(t.get("cap", 1))
		var skus := func(zmeny: Dictionary, ci: String) -> void:
			var c = null
			for x in h.el.obvody():
				if x["id"] == ci:
					c = x
			var stare := {}
			for q in zmeny:
				stare[q] = p[q]
				p[q] = zmeny[q]
			if vypadne(h, c) != "" and not h.el.chyby(d, ci).is_empty():
				von.append({"druh": "zla", "d": d, "c": ci, "zmeny": zmeny})
			for q in stare:
				p[q] = stare[q]
		for i in zl.size():
			var a: Dictionary = zl[i]
			if a["rola"] == "X" or not p.has(a["k"]):
				continue
			for t in kap:
				if t != p[a["k"]] and p.values().filter(func(x): return x == t).size() < kap[t]:
					skus.call({a["k"]: t}, a["ci"])
			for j in range(i + 1, zl.size()):
				var b: Dictionary = zl[j]
				if b["rola"] != "X" and b["ci"] == a["ci"] and p.has(b["k"]) and p[a["k"]] != p[b["k"]]:
					skus.call({a["k"]: p[b["k"]], b["k"]: p[a["k"]]}, a["ci"])
	return von


## Koľko chýb Fero narobil – pribúdajú s počtom opravených porúch.
static func pocet_chyb(n: int) -> int:
	if n >= DVOJICA:
		return 2 if n - DVOJICA < 4 else 3   # dvaja hľadajú naraz: hneď od začiatku má každý čo robiť
	return 1 if n < 3 else (2 if n < 8 else 3)


## Pokazí hotový dom. Vráti stav na načítanie kapitoly; v ňom je „porucha“ so zoznamom chýb.
## n = koľkú poruchu hráč rieši (určuje náročnosť aj náhodu – tá istá porucha vyjde vždy rovnako).
static func vyrob(kap: Dictionary, i: int, n: int, chyb := 0) -> Dictionary:
	var st := hotovy(i)
	if st.is_empty():
		return {}
	var h := dom(kap, st)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fero|%d|%d" % [i, n])
	var vsetky := moznosti(h)
	var treba := chyb if chyb > 0 else pocet_chyb(n)
	var vybrane: Array = []
	for pokus in treba:
		# každá ďalšia chyba v inom prístroji a podľa možnosti na inom obvode; druhy sa striedajú
		var vhodne: Array = vsetky.filter(func(m): return not vybrane.any(func(v): return v["d"] == m["d"]))
		var ine: Array = vhodne.filter(func(m): return not vybrane.any(func(v): return v["c"] == m["c"]))
		if not ine.is_empty():
			vhodne = ine
		if n == 0:
			vhodne = vhodne.filter(func(m): return m["druh"] == "volna" and not h.el.pristroj(m["d"]) in ["panel", "box"])
		else:
			var druh := "zla" if (n + pokus) % 2 == 1 else "volna"
			var ten: Array = vhodne.filter(func(m): return m["druh"] == druh)
			if not ten.is_empty():
				vhodne = ten
		if vhodne.is_empty():
			break
		# najprv prístroj, až potom zmena – inak by krabica s mnohými žilami vychádzala skoro vždy
		var pristroje: Array = []
		for m in vhodne:
			if not m["d"] in pristroje:
				pristroje.append(m["d"])
		var pr: String = pristroje[rng.randi() % pristroje.size()]
		vhodne = vhodne.filter(func(m): return m["d"] == pr)
		vybrane.append(vhodne[rng.randi() % vhodne.size()])
	var kolka := n % DVOJICA
	var chyby: Array = []
	var povolene: Array = []
	for v in vybrane:
		var p: Dictionary = h.el.tp(v["d"])
		var zily: Array = h.el.zily(v["d"])
		for kl in v["zmeny"]:
			if v["zmeny"][kl] == null:
				p.erase(kl)
			else:
				p[kl] = v["zmeny"][kl]
		var text := ""
		if v["druh"] == "volna":
			var z: Dictionary = zily.filter(func(q): return q["k"] == v["zmeny"].keys()[0])[0]
			text = JZ.t("%s: %s žila (od: %s) bola uvoľnená zo svorky – %s.") % [h.nazov(v["d"]), JZ.t(z["farba"]), z["od"], JZ.t(EL.ROLE[EL.zaklad(z["rola"])])]
		else:
			text = h.el.chyby(v["d"], v["c"])[0]
			for c in h.el.obvody():
				if c["id"] == v["c"]:
					var m = h.el.modul_obvodu(c)
					if m:
						m["on"] = false   # vypadol a nikto ho odvtedy nenahodil
		chyby.append({"d": v["d"], "c": v["c"], "druh": v["druh"], "text": text})
		# Fero nerád doťahuje skrutky: prvé poruchy prezradí povolený kryt, neskôr už len občas
		if v["d"] != "panel" and (kolka < 3 or rng.randf() < 0.25):
			povolene.append(v["d"])
			h.el.kryt(v["d"])["st"] = "loose"
			h.el.kryt(v["d"])["s"] = [3, 3] if kolka < 2 else [2, 3]
	st["v"] = 1
	st["inv"] = {"tester": 1, "wago": 1}
	st["metre"] = {}
	st["ziskane"] = {}
	st["sel"] = null
	st["hot"] = ["tester", "wago", null, null, null]
	st["batoh"] = []
	st["zobrate"] = range(kap.get("items", []).size())
	st["otvorene"] = []
	st["hlavny"] = true
	for x in ["tv", "okP", "mpN", "mpPE"]:
		st[x] = false
	st["mz"] = {}
	st["svieti"] = true
	st["zivoty"] = 3
	st["stat"] = {"kabel": 0.0, "zasahy": 0, "chyby": 0}
	st["zem"] = {}
	st["zdv"] = []
	st["poz"] = [0, 1.8, 0]
	st["porucha"] = {"n": n, "chyby": chyby, "cas": 0.0, "rady": 0, "stupen": 0, "meral": 0, "nova": true, "povolene": povolene, "istice": h.porucha["istice"]}
	return st


## Opis chýb v práve zvolenom jazyku (uložená porucha alebo porucha od kamaráta, ktorý hrá v inom jazyku).
static func preloz(p: Dictionary, kap: Dictionary, i: int) -> void:
	var st := vyrob(kap, i, int(p["n"]), p["chyby"].size())
	for c in p["chyby"]:
		for q in (st["porucha"]["chyby"] if not st.is_empty() else []):
			if q["d"] == c["d"] and q["c"] == c["c"] and q["druh"] == c["druh"]:
				c["text"] = q["text"]


## Koľko porúch hráč opravil spolu – sám aj s kamarátom.
static func opravene(p: Dictionary) -> int:
	return int(p.get("n", 0)) + int(p.get("dv", 0))


## Je porucha v uloženom stave v poriadku? (Poškodený súbor nesmie zhodiť hru.)
static func platna(p) -> bool:
	if not p is Dictionary or not p.get("chyby") is Array:
		return false
	for x in ["n", "cas", "rady", "stupen", "meral"]:
		if not (p.get(x) is int or p.get(x) is float):
			return false
	if not p.get("istice") is Dictionary:
		return false
	return p["chyby"].all(func(c): return c is Dictionary and c.get("d") is String and c.get("c") is String and c.get("druh") is String and c.get("text") is String)


# --- hranie --------------------------------------------------------------------------------

## Prístroje, v ktorých ešte niečo nesedí (chýba žila alebo je na zlom mieste).
static func zle(h) -> Array:
	return h.el.zariadenia().filter(func(d):
		var p: Dictionary = h.el.tp(d)
		return not h.el.chyby(d).is_empty() or h.el.zily(d).any(func(z): return not p.has(z["k"])))


## [obvody, ktorým vypadáva istič, spotrebiče, ktoré nefungujú, hoci ich istič drží]
static func priznaky(h) -> Array:
	var rz := rozvod(h)
	var vyp: Array = []
	var nejde: Array = []
	for c in h.el.obvody():
		if not zapnuty(h, c):
			vyp.append(c)
			continue
		for d in c["devs"]:
			if d in spotrebice(h) and not funguje(h, d, rz):
				nejde.append(d)
	return [vyp, nejde]


## Čo ukáže skúšačka priložená k prístroju (kryt netreba otvárať, istič musí byť zapnutý).
static func skusacka(h, id: String) -> String:
	var c = h.el.obvod_zariadenia(id)
	if c == null:
		return ""
	if not h.hlavny:
		return JZ.t("0 V. Hlavný vypínač je vypnutý, takto skúšačka nič nenájde.")
	if not zapnuty(h, c):
		return JZ.t("0 V. Istič obvodu „%s“ je vypnutý.") % c["n"]
	var rz := rozvod(h)
	var a: String = h.el.pristroj(id)
	if TROJFAZOVE.has(a):
		var su := {}
		for s in TROJFAZOVE[a]:
			for x in _fazy(rz.get(id + ":" + s, {})):
				su[x] = true
		if su.size() == 3:
			return JZ.t("%s: všetky tri fázy sú tu, nulák tiež.") % h.nazov(id) if a in S_NULAKOM and funguje(h, id, rz) else (JZ.t("%s: všetky tri fázy sú tu, ale chýba nulák.") if a in S_NULAKOM else JZ.t("%s: všetky tri fázy sú tu.")) % h.nazov(id)
		var chyba: Array = ["L1", "L2", "L3"].filter(func(x): return not su.has(x))
		return JZ.t("%s: fázu tu skúšačka nenašla. Chýba: %s.") % [h.nazov(id), ", ".join(chyba)]
	if a == "box":
		var je := false
		for u in rz:
			if str(u).begins_with(id + ":") and not _fazy(rz[u]).is_empty():
				je = true
		return (JZ.t("%s: fáza až sem ide.") if je else JZ.t("%s: fáza sa sem nedostane.")) % h.nazov(id)
	if a in ["switch", "sw6", "tlac"]:
		var dnu := false
		var pocet := 0
		for s in ["L", "S", "C", "P1", "P2"]:
			if not _fazy(rz.get(id + ":" + s, {})).is_empty():
				pocet += 1
				dnu = true
		if not dnu:
			return JZ.t("%s: fáza sa sem nedostane.") % h.nazov(id)
		if a == "tlac":
			return JZ.t("%s: fáza sem prichádza a po stlačení ide aj ďalej.") % h.nazov(id)
		return (JZ.t("%s: fáza sem prichádza a ide aj ďalej.") if pocet > 1 else JZ.t("%s: fáza sem prichádza, ale ďalej nejde – vypínač je v polohe vypnuté.")) % h.nazov(id)
	var faza := not _fazy(rz.get(id + ":L", {})).is_empty()
	var nulak: bool = rz.get(id + ":N", {}).has("N")
	if faza and nulak:
		match a:
			"pir":
				return JZ.t("%s: na prívode je 230 V a pri pohybe ide fáza aj na výstup L'.") % h.nazov(id)
			"gong":
				return JZ.t("%s: keď niekto drží tlačidlo, je tu 230 V.") % h.nazov(id)
		return JZ.t("%s: 230 V, prúd sem prichádza v poriadku.") % h.nazov(id)      # o ďalšom vedení odtiaľto to nehovorí nič
	if faza:
		return JZ.t("%s: fáza tu je, ale oproti nuláku nič. Chýba nulák.") % h.nazov(id)
	return JZ.t("%s: 0 V, fáza sa sem nedostane.") % h.nazov(id)


static func bez_fazy(h, id: String) -> bool:
	var rz := rozvod(h)
	return not rz.keys().any(func(u): return str(u).begins_with(id + ":") and not _fazy(rz[u]).is_empty())


## Čo povie domáci, keď sa mu hráč prihovorí uprostred opravy.
static func veta(h) -> String:
	if h.hotovo:
		return JZ.t("Už zase všetko ide. Ďakujem!")
	if not h.hlavny:
		return JZ.t("Teraz nejde nič, máš vypnutý hlavný vypínač. To je asi správne, však?")
	var pz := priznaky(h)
	if not pz[0].is_empty():
		return JZ.t("Istič „%s“ je dole. Keď ho zapneš, uvidíš, či drží.") % pz[0][0]["n"]
	if not pz[1].is_empty():
		return JZ.t("Stále nefunguje: %s.") % _mena(h, pz[1])
	return JZ.t("Zdá sa, že už to ide. Vyskúšaš to ešte?") if ma_ine(h) else JZ.t("Zdá sa, že už to ide. Vyskúšaš ešte vypínače?")


static func _mena(h, ds: Array) -> String:
	return ", ".join(ds.map(func(d): return h.nazov(d)))


## Úvodné vety: domáci povie, čo nejde (a pri prvých poruchách aj to, kde Fera videl).
static func uvod(h, p: Dictionary, kto: String) -> Array:
	var n := int(p["n"])
	var r: Array = []
	if n == 0:
		r.append(["o", JZ.t("{N}, volal mi Fero. Vraj ide po domoch a dolaďuje, čo si {urobila|urobil}. Radšej sa tam ponáhľaj.")])
	elif n == DVOJICA:
		r.append(["o", JZ.t("Dvaja na jednu poruchu? Dobre. Jeden nech prikladá skúšačku a druhý stojí pri rozvádzači. A dohovárajte sa nahlas!")])
	var ucen: bool = p.get("ucen", false) is bool and p.get("ucen", false)   # Fero sa už učí u majstra Ondreja
	var doma: bool = kto in ["f", "F"]        # porucha u Fera doma: priznáva sa sám
	r.append([kto, [
		JZ.t("Pst! Chcel som si zvonček len trochu doladiť. A teraz to nejde."),
		JZ.t("Mal som voľnú chvíľu a skrutkovač. To je zlá kombinácia."),
		JZ.t("Neprezraď to majstrovi Ondrejovi. Len som skúšal, či skrutky držia."),
		JZ.t("Bol tu ten sused Fero… Teda ja. Veď ja tu bývam."),
	][n % 4] if doma else _rod([
		JZ.t("Fero tu včera menil zásuvku ako učeň. Skoro to mal dobre."),
		JZ.t("Ondrej sem poslal Fera na skúšku. Vraj to máš po ňom skontrolovať."),
		JZ.t("Fero sa ospravedlňuje. Vraj meral, len zabudol, čo nameral."),
		JZ.t("Fero ti nechal odkaz: „Vypol som istič, zmeral som, a aj tak to nejde.“"),
	][n % 4] if ucen else [
		JZ.t("Ešteže si tu! Bol tu sused Fero, že mi zapojenie doladí. Odvtedy to nefunguje."),
		JZ.t("Fero sa len pozrel, ako to máš pekne spravené. No a potom vytiahol skrutkovač."),
		JZ.t("Ja som Ferovi hovoril<a|>, nech na to nesiaha. Vraj tomu rozumie."),
		JZ.t("Zase Fero! Päť minút sa v tom hrabal, povedal „hotovo“ a rýchlo odišiel."),
	][n % 4], kto)])
	var pz := priznaky(h)
	var v: Array = []
	if pz[0].size() == 1:
		v.append(JZ.t("Vypadol istič „%s“ a nedrží, ani keď ho zapnem.") % pz[0][0]["n"])
	elif pz[0].size() > 1:
		v.append(JZ.t("Vypadli ističe: %s. Nedržia, ani keď ich zapnem.") % ", ".join(pz[0].map(func(c): return c["n"])))
	if not pz[1].is_empty():
		v.append(JZ.t("Nefunguje: %s.") % _mena(h, pz[1]))
	r.append([kto, " ".join(v)])
	if n % DVOJICA < 3:
		r.append([kto, (JZ.t("Naposledy som sa hrabal tu: %s.") if doma else JZ.t("Naposledy sa hrabal tu: %s.")) % h.nazov(p["chyby"][0]["d"])])
	if doma:
		r.append(["e", [
			JZ.t("Pozriem sa na to. A ten skrutkovač polož na stôl, Fero."),
			JZ.t("Najprv premeriam, kam až prúd ide. Potom sa uvidí."),
			JZ.t("Žiadny strach. Čo si doladil, to ja odladím."),
		][n % 3]])
		return r
	r.append(["e", [
		JZ.t("Pozriem sa na to. A Ferovi zatiaľ schovajte skrutkovač."),
		JZ.t("Najprv premeriam, kam až prúd ide. Potom sa uvidí."),
		JZ.t("Žiadny strach, čo Fero doladil, to ja odladím."),
	][n % 3] if not ucen or n % 3 > 0 else JZ.t("Pozriem sa na to. A Ferovi potom ukážem, kde spravil chybu.")])
	return r


## Skúša sa tu aj inak než vypínačmi: snímačom, zvončekom alebo nabíjačkou.
static func ma_ine(h) -> bool:
	return h.k.get("mounts", []).any(func(m): return m["acc"] in ["pir", "tlac", "wbox", "styk"])


## Rod toho, kto hovorí (nie hráča): „vzal<a|>“ = ženský|mužský tvar.
static func _rod(veta: String, kto: String) -> String:
	const KL := preload("res://skripty/klient.gd")
	var zena: bool = KL.VZHLADY.get(kto, {}).get("zena", true)
	var r := RegEx.create_from_string("<([^|<>]*)\\|([^<>]*)>")
	return r.sub(veta, "$1" if zena else "$2", true)


static func zaver(p: Dictionary, kto: String) -> Array:
	var n := int(p["n"])
	if kto in ["f", "F"]:
		return [
			[kto, [
				JZ.t("Už to ide! Sľubujem, že sa toho nedotknem. Do zajtra určite nie."),
				JZ.t("Ty si {zlatá|zlatý}! Skrutkovač zamknem do skrinky. Kľúč mám len ja."),
				JZ.t("A ja som už chcel kúpiť nový dom."),
				JZ.t("To bolo rýchle! Mne trvalo celý večer, kým som to pokazil."),
			][n % 4]],
			["e", [
				JZ.t("Keby niečo, zavolaj rovno mne. A na nič nesiahaj."),
				JZ.t("Hotovo, premerané, všetko drží. Dobrú noc!"),
			][n % 2]],
		]
	if p.get("ucen", false) is bool and p.get("ucen", false):
		return [
			[kto, _rod([
				JZ.t("Poviem Ferovi, čo mal zle. Nech sa učí."),
				JZ.t("Vidíš, aj chyba je na niečo dobrá. Fero ju už druhý raz nespraví."),
				JZ.t("Fero si to príde odfotiť. Vraj si na to vedie zošit."),
				JZ.t("Pochválil<a|> som Fera, že to skoro mal. Skoro sa rozplakal."),
			][n % 4], kto)],
			["e", [
				JZ.t("Pošlite ho za mnou, ukážem mu to."),
				JZ.t("Hotovo, premerané, všetko drží. Dobrú noc!"),
			][n % 2]],
		]
	return [
		[kto, _rod([
			JZ.t("No vidíš, už to ide. Ferovi poviem, že nabudúce nech radšej doladí svoj bicykel."),
			JZ.t("Ďakujem ti! Skrutkovač som Ferovi vzal<a|> a schoval<a|> do komory."),
			JZ.t("Klobúk dole. Fero tvrdil, že je to vyhorené a treba nový dom."),
			JZ.t("To bolo rýchle! Zober si aspoň koláč na cestu."),
		][n % 4], kto)],
		["e", [
			JZ.t("Keby niečo, volajte rovno mne. A nie Ferovi."),
			JZ.t("Hotovo, premerané, všetko drží. Dobrú noc!"),
		][n % 2]],
	]


## Rada (H). Najprv povie, ako hľadať; až ďalšie stlačenie prezradí prístroj (a stojí hviezdičku).
## Vráti [text, [prístroje alebo "panel"]].
static func rada(h, p: Dictionary, dalej: bool) -> Array:
	var z := zle(h)
	if z.is_empty():
		var kr: Array = h.el.zariadenia().filter(func(d): return h.el.kryt(d)["st"] != "on")
		if not kr.is_empty():
			return [JZ.t("Zapojenie je v poriadku. Ešte priskrutkuj kryt: %s.") % h.nazov(kr[0]), [kr[0]]]
		if not h.hlavny or h.mods.any(func(m): return not m["on"]):
			return [JZ.t("Zapojenie je v poriadku. Zapni hlavný vypínač a všetky ističe."), ["panel"]]
		if ma_ine(h):
			for x in h.svietidla():
				if not h.samo.vyskusane(x):
					for q in h.samo.ovladace(x):
						return [h.samo.rada(q), [q]]
		return [JZ.t("Zapojenie je v poriadku. Vyskúšaj vypínačmi, či svieti každé svetlo."), h.el.zariadenia().filter(func(d): return h.el.je_vypinac(d))]
	var st := int(p["stupen"])
	var d: String = z[0]
	var c = null
	# najprv to, čo zhadzuje istič: kým nedrží, uvoľnenú žilu skúšačkou nenájdeš
	for ch in p["chyby"].filter(func(x): return x["druh"] == "zla") + p["chyby"].filter(func(x): return x["druh"] != "zla"):
		if ch["d"] in z:
			d = ch["d"]
			for x in h.el.obvody():
				if x["id"] == ch["c"]:
					c = x
			break
	if c == null:
		c = h.el.obvody()[0] if d == "panel" else h.el.obvod_zariadenia(d)
	if dalej:
		p["stupen"] = st + 1
	if st == 0:
		if not h.el.chyby(d).is_empty():
			return [JZ.t("Istič „%s“ vypadáva, lebo na jeho obvode je skrat alebo zámena žíl. Patrí tam: %s. Hľadaj aj v rozvádzači.") % [c["n"], _mena(h, c["devs"])], ["panel"]]
		return [JZ.t("Na obvode „%s“ je niekde uvoľnená žila. Vezmi skúšačku, prikladaj ju postupne k prístrojom od rozvádzača ďalej (%s) a nájdi, odkiaľ prúd nejde.") % [c["n"], _mena(h, c["devs"])], []]
	if dalej:
		p["rady"] = int(p["rady"]) + 1
	var bezp := ""
	if d == "panel" and (h.hlavny or not h.okP):
		bezp = JZ.t("Najprv vypni hlavný vypínač a zmeraj, že za ním nie je napätie.")
	elif d != "panel" and h.el.zivy(c):
		bezp = JZ.t("Najprv vypni jeho istič a over skúšačkou, že je bez napätia.")
	return [(JZ.t("Pozri sa sem: %s.") % h.nazov(d)) + (" " + bezp if bezp != "" else ""), [d]]


## Prezývka podľa počtu opravených porúch.
static func hodnost(n: int) -> String:
	if n >= 15:
		return JZ.t("Postrach suseda Fera")
	if n >= 8:
		return JZ.t("Majster pohotovosti")
	if n >= 3:
		return JZ.t("Technik pohotovosti")
	return JZ.t("Nováčik pohotovosti")
