extends RefCounted
const JZ := preload("res://skripty/jazyk.gd")
## Elektrická logika kapitoly – rovnaké pravidlá ako v pôvodnej hre:
## žily káblov, svorky zariadení, krabica s WAGO, rozvádzač, ističe, meranie a chyby.

const CORES := {
	"c15": [["hnedá", "L"], ["modrá", "N"], ["zelenožltá", "PE"]],
	"c25": [["hnedá", "L"], ["modrá", "N"], ["zelenožltá", "PE"]],
	"c525": [["hnedá", "L1"], ["čierna", "L2"], ["sivá", "L3"], ["modrá", "N"], ["zelenožltá", "PE"]],
	"c15o": [["hnedá", "L"], ["čierna", "Lsw"], ["sivá", "X"]],
}
const FARBA_ZILY := {"hnedá": "#7a4a24", "modrá": "#2f6fd6", "čierna": "#1c1c1c", "sivá": "#9b9b9b", "zelenožltá": "#9bc53d"}
const FARBY_3D := {"hnedá": 0x7a4a24, "modrá": 0x2f6fd6, "čierna": 0x1b1c1e, "sivá": 0x868d93, "zelenožltá": 0x2fa84a}
const ROLE := {"L": "fáza L", "Lsw": "spínaná fáza", "N": "nulák N", "PE": "ochranný PE", "L1": "fáza L1", "L2": "fáza L2", "L3": "fáza L3", "X": "rezerva", "T1": "prepínací vodič 1", "T2": "prepínací vodič 2", "U": "spínaná fáza U", "V": "spínaná fáza V", "W": "spínaná fáza W"}
const MT := {
	"main": {"n": "Hlavný vypínač", "w": 3, "ph": 3, "lab": "0/1"},
	"b10": {"n": "Istič B10", "w": 1, "ph": 1, "lab": "B10"},
	"b16": {"n": "Istič B16", "w": 1, "ph": 1, "lab": "B16"},
	"rcbo": {"n": "Chránič s ističom B16 / 30 mA", "w": 2, "ph": 1, "lab": "FI B16"},
	"rcbo3": {"n": "Chránič s ističom 3f C16 / 30 mA", "w": 4, "ph": 3, "lab": "FI 3f"},
}
const WG := [2, 3, 5, 10]   # WAGO svorky: koľko dierok (ako v pôvodnej hre)
const I2M := {"mcb10": "b10", "mcb16": "b16", "rcd": "rcbo", "rcd3": "rcbo3"}

var h  # hra


func _init(hra) -> void:
	h = hra


static func zaklad(r: String) -> String:
	return r.split("@")[0]


static func je_faza(r: String) -> bool:
	return zaklad(r) in ["L", "Lsw", "L1", "L2", "L3", "U", "V", "W"]


func pristroj(id: String) -> String:
	if id == "panel":
		return "panel"
	for m in h.k["mounts"]:
		if m["id"] == id:
			return m["acc"]
	return ""


func je_vypinac(id: String) -> bool:
	return pristroj(id) in ["switch", "sw6", "tlac", "wbox", "styk"]     # aj tlačidlo zvončeka, pripojenie auta a štart zvona


func obvody() -> Array:
	return h.k.get("circ", [])


func obvod_zariadenia(id: String) -> Variant:
	for c in obvody():
		if id in c["devs"]:
			return c
	return null


func obvod_kabla(w: Array) -> Variant:
	return obvod_zariadenia(w[1] if w[0] == "panel" else w[0])


static func kluc(w: Array) -> String:
	return w[0] + "|" + w[1]


func ma_kabel(w: Array) -> bool:
	return h.kable.has(kluc(w))


## Svorky zariadenia: [{id, n, d, acc, cap, iso, wago}]
func svorky(id: String) -> Array:
	var a := pristroj(id)
	var t3 := func(cap: int, lab: String) -> Array:
		return [{"id": "L", "n": "L", "d": lab, "acc": ["L", "Lsw"], "cap": cap}, {"id": "N", "n": "N", "d": JZ.t("nulák"), "acc": ["N"], "cap": cap}, {"id": "PE", "n": "PE", "d": JZ.t("ochranný"), "acc": ["PE"], "cap": cap}]
	match a:
		"panel":
			return panel_svorky()
		"switch":
			return [{"id": "L", "n": "L", "d": JZ.t("prívod"), "acc": ["L"], "cap": 1}, {"id": "S", "n": "↑", "d": JZ.t("vývod"), "acc": ["Lsw"], "cap": 1}, {"id": "X", "n": "izol.", "d": JZ.t("nevyužitá"), "acc": ["X"], "cap": 2, "iso": true}]
		"tlac":
			return [{"id": "L", "n": "L", "d": JZ.t("prívod"), "acc": ["L"], "cap": 1}, {"id": "S", "n": "↑", "d": JZ.t("vývod"), "acc": ["Lsw"], "cap": 1}, {"id": "X", "n": "izol.", "d": JZ.t("nevyužitá"), "acc": ["X"], "cap": 2, "iso": true}]
		"pir":
			return [{"id": "L", "n": "L", "d": JZ.t("prívod"), "acc": ["L"], "cap": 1}, {"id": "S", "n": "L'", "d": JZ.t("vývod"), "acc": ["Lsw"], "cap": 2}, {"id": "N", "n": "N", "d": JZ.t("nulák"), "acc": ["N"], "cap": 3}, {"id": "PE", "n": "PE", "d": JZ.t("ochranný"), "acc": ["PE"], "cap": 3}]
		"gong":
			return [{"id": "L", "n": "L", "d": JZ.t("fáza"), "acc": ["Lsw"], "cap": 1}, {"id": "N", "n": "N", "d": JZ.t("nulák"), "acc": ["N"], "cap": 1}, {"id": "X", "n": "izol.", "d": JZ.t("nevyužitá"), "acc": ["X", "PE"], "cap": 2, "iso": true}]
		"socket", "ip44", "lamp", "flood", "ledp", "fan":
			return t3.call(2, JZ.t("fáza"))
		"boiler":
			return t3.call(1, JZ.t("fáza"))
		"sw6":
			return [{"id": "C", "n": "L", "d": JZ.t("spoločná"), "acc": ["L", "Lsw"], "cap": 1}, {"id": "P1", "n": "1", "d": JZ.t("prepínací"), "acc": ["T1"], "cap": 1}, {"id": "P2", "n": "2", "d": JZ.t("prepínací"), "acc": ["T2"], "cap": 1}, {"id": "X", "n": "izol.", "d": JZ.t("nevyužitá"), "acc": ["X"], "cap": 2, "iso": true}]
		"stove", "wbox":
			return [{"id": "1", "n": "L1", "d": JZ.t("fáza"), "acc": ["L1"], "cap": 1}, {"id": "2", "n": "L2", "d": JZ.t("fáza"), "acc": ["L2"], "cap": 1}, {"id": "3", "n": "L3", "d": JZ.t("fáza"), "acc": ["L3"], "cap": 1}, {"id": "N", "n": "N", "d": JZ.t("nulák"), "acc": ["N"], "cap": 1}, {"id": "PE", "n": "PE", "d": JZ.t("kostra"), "acc": ["PE"], "cap": 1}]
		"styk":
			# hore prívod a cievka, dole vývody do motora
			return [{"id": "1", "n": "1", "d": JZ.t("prívod L1"), "acc": ["L1"], "cap": 1}, {"id": "3", "n": "3", "d": JZ.t("prívod L2"), "acc": ["L2"], "cap": 1}, {"id": "5", "n": "5", "d": JZ.t("prívod L3"), "acc": ["L3"], "cap": 1}, {"id": "N", "n": "N", "d": JZ.t("cievka"), "acc": ["N"], "cap": 1}, {"id": "PE", "n": "PE", "d": JZ.t("ochranný"), "acc": ["PE"], "cap": 2},
				{"id": "2", "n": "2", "d": JZ.t("do motora U"), "acc": ["U"], "cap": 1}, {"id": "4", "n": "4", "d": JZ.t("do motora V"), "acc": ["V"], "cap": 1}, {"id": "6", "n": "6", "d": JZ.t("do motora W"), "acc": ["W"], "cap": 1}, {"id": "X", "n": "izol.", "d": JZ.t("nevyužitá"), "acc": ["X"], "cap": 2, "iso": true}]
		"siren", "motor":
			return [{"id": "U", "n": "U1", "d": JZ.t("fáza"), "acc": ["L1", "U"], "cap": 1}, {"id": "V", "n": "V1", "d": JZ.t("fáza"), "acc": ["L2", "V"], "cap": 1}, {"id": "W", "n": "W1", "d": JZ.t("fáza"), "acc": ["L3", "W"], "cap": 1}, {"id": "PE", "n": "PE", "d": JZ.t("kostra"), "acc": ["PE"], "cap": 1}, {"id": "X", "n": "izol.", "d": JZ.t("nevyužitá"), "acc": ["X", "N"], "cap": 2, "iso": true}]
		"box":
			var o: Array = []
			for l in box_layout(id):
				for k in int(l["w"]["n"]):
					o.append({"id": "w:%s:%d" % [l["w"]["id"], k], "n": "WAGO", "d": "spojka", "wago": true, "cap": 1, "x": l["x"] + 8 + (k + 0.5) * 14, "y": l["y"] + 38})
			o.append({"id": "X", "n": "izol.", "d": JZ.t("nevyužitá"), "acc": ["X"], "cap": 2, "iso": true, "x0": 282.0, "x1": 340.0, "y": 58.0})
			return o
	return []


## WAGO svorky v krabici: [{id, n (dierky), x, y}] – x/y len keď ich hráč posunul.
func box_wago(id: String) -> Array:
	if not h.wg.has(id):
		if not _patri(id):
			return []
		h.wg[id] = []
	return h.wg[id]


## Rozloženie WAGO svoriek v krabici (pôvodné súradnice 360×560).
func box_layout(id: String) -> Array:
	var out: Array = []
	var fixed: Array = []
	for w in box_wago(id):
		if w.get("x") != null:
			fixed.append({"x": float(w["x"]), "y": float(w["y"]), "wd": 16.0 + int(w["n"]) * 14})
	# svorky stoja vedľa seba v jednom rade, medzery sa zmenšia podľa toho, koľko ich je – žily potom nemusia
	# obchádzať spodný rad
	var sirka := 0.0
	for w in box_wago(id):
		sirka += 16.0 + int(w["n"]) * 14
	var medz := 4.0 if not fixed.is_empty() else clampf(floorf((340.0 - sirka) / maxf(box_wago(id).size() - 1, 1.0)), 2.0, 6.0)
	var okraj := 10.0 if sirka + medz * (box_wago(id).size() - 1) <= 330.0 else 4.0
	var hit := func(x: float, y: float, wd: float) -> bool:
		for o in fixed + out:
			if x < o["x"] + o["wd"] + medz and x + wd + medz > o["x"] and y < o["y"] + 60 and y + 60 > o["y"]:
				return true
		return false
	for w in box_wago(id):
		var wd := 16.0 + int(w["n"]) * 14
		if w.get("x") != null:
			out.append({"w": w, "x": float(w["x"]), "y": float(w["y"]), "wd": wd})
			continue
		var ok := false
		var x := okraj
		var y := 88.0
		while y <= 228 and not ok:
			x = okraj
			while x + wd <= 344:
				if not hit.call(x, y, wd):
					ok = true
					break
				x += 1
			if not ok:
				y += 70
		if not ok:
			x = okraj
			y = 228.0
		out.append({"w": w, "x": x, "y": y, "wd": wd})
	return out


func panel_svorky() -> Array:
	var o: Array = []
	for m in h.mods:
		if m["t"] == "main":
			continue
		for p in MT[m["t"]]["ph"]:
			o.append({"id": "o:%s:%d" % [m["id"], p], "n": JZ.t("%s poz. %d%s") % [znacka(m["t"]), m["slot"] + 1, (" L%d" % (p + 1)) if MT[m["t"]]["ph"] > 1 else ""], "d": JZ.t("výstup ističa"), "cap": 1})
		if m["t"] in ["rcbo", "rcbo3"]:
			o.append({"id": "n:" + m["id"], "n": JZ.t("N %s poz. %d") % [znacka(m["t"]), m["slot"] + 1], "d": JZ.t("nulák chrániča"), "cap": 1})
	o.append({"id": "N", "n": JZ.t("Lišta N"), "d": JZ.t("nulová lišta"), "cap": 6})
	o.append({"id": "PE", "n": JZ.t("Lišta PE"), "d": JZ.t("ochranná lišta"), "cap": 6})
	return o


## Žily, ktoré prichádzajú do zariadenia natiahnutými káblami.
func zily(id: String) -> Array:
	var out: Array = []
	for w in h.k["wires"]:
		if not ma_kabel(w) or not (id in [w[0], w[1]]):
			continue
		var cc: Array = CORES[w[2]]
		var roly: Array = w[3] if w.size() > 3 else cc.map(func(c): return c[1])
		var druhy: String = w[1] if w[0] == id else w[0]
		var ob = obvod_kabla(w)
		for i in cc.size():
			out.append({"k": kluc(w) + "#" + str(i), "ci": ob["id"] if ob else "", "kabel": w[2], "farba": cc[i][0], "rola": roly[i], "od": h.nazov(druhy)})
	return out


## Žily zapojené v rozvádzači: {svorka: [farba žily, …]} – podľa nich sa kreslia vodiče v skrini.
func panel_droty() -> Dictionary:
	var o := {}
	var p := tp("panel")
	for z in zily("panel"):
		if p.has(z["k"]):
			var sv := str(p[z["k"]])
			if not o.has(sv):
				o[sv] = []
			o[sv].append(FARBY_3D.get(str(z["farba"]), 0x1b1c1e))
	return o


## Patrí prístroj do rozohranej kapitoly? Dopyt na iný (napr. zatvorená obrazovka z predošlej kapitoly) sa nesmie zapísať
## do stavu – uložená hra ani stav pre kamaráta by potom neprešli kontrolou.
func _patri(id: String) -> bool:
	return id == "panel" or h.k.get("mounts", []).any(func(m): return m["id"] == id)


## Koľko žíl smie byť na svorke, keď na ňu hráč dáva žilu k. Pod výstup ističa idú dve žily, ak patria tomu istému obvodu:
## od rozvádzača môžu viesť dva káble (ku každej zásuvke jeden) a oba istí ten istý istič.
func kapacita(id: String, svorka: String, k: String) -> int:
	var cap := 1
	for s in svorky(id):
		if s["id"] == svorka:
			cap = int(s.get("cap", 1))
	if id == "panel" and (svorka.begins_with("o:") or svorka.begins_with("n:")):
		var p := tp(id)
		var tu := zily(id).filter(func(z): return z["k"] == k or str(p.get(z["k"], "")) == svorka)
		if tu.all(func(z): return z["ci"] == tu[0]["ci"] and z["rola"] == tu[0]["rola"]):
			return 2
	return cap


func tp(id: String) -> Dictionary:
	if not h.tp.has(id):
		if not _patri(id):
			return {}
		h.tp[id] = {}
	return h.tp[id]


func vsetko_zapojene(id: String) -> bool:
	var cs := zily(id)
	if cs.is_empty():
		return false
	var p := tp(id)
	var r: Dictionary = h.rt.get(id, {})
	for c in cs:
		if not p.has(c["k"]):
			return false
		if id == "panel" and not r.has(c["k"]):
			return false
	return true


func hotove(id: String) -> bool:
	for w in h.k["wires"]:
		if id in [w[0], w[1]] and not ma_kabel(w):
			return false
	return vsetko_zapojene(id) and kryt(id)["st"] == "on"


## Kryt prístroja: st = "on" (priskrutkovaný), "loose" (nasadený, skrutky voľné), "off" (dole).
## Skrutky: 2 = dotiahnutá, 3 = vložená voľne, 0 = vyskrutkovaná.
func kryt(id: String) -> Dictionary:
	if not h.kryt.has(id):
		var n := 4 if id == "panel" else 2
		var sk: Array = []
		for i in n:
			sk.append(2)
		if not _patri(id):
			return {"st": "on", "s": sk}
		h.kryt[id] = {"st": "on", "s": sk}
	return h.kryt[id]


func odizolovany(id: String, kabel: String) -> bool:
	return h.odiz.has(id + "@" + kabel)


func zariadenia() -> Array:
	var s := {}
	for w in h.k.get("wires", []):
		s[w[0]] = 1
		s[w[1]] = 1
	return s.keys()


## Čo je napísané na prístroji, v jazyku hry. Rovnako ho musia volať aj hlásenia a rady (po anglicky „RCBO 3ph“, nie „FI 3f“).
static func znacka(t: String) -> String:
	return JZ.t(str(MT[t]["lab"]))


func treba_osadit() -> int:
	return h.k.get("panelMounts", []).size()


## Na čo je nový prístroj: názvy obvodov kapitoly, ktoré potrebujú tento druh a ešte ho nemajú.
func naco(t: String) -> String:
	var n: Array = []
	for c in h.k.get("circ", []):
		if c.get("need") == t and not c.has("pre"):
			n.append(JZ.t(c["n"]))
	return ", ".join(n) if not n.is_empty() else str(znacka(t))


## Prístroje, ktoré ešte treba osadiť: „Chránič s ističom B16 / 30 mA (Čerpadlo), …“
func chyba_osadit(len_druh := "") -> String:
	var osad: Array = h.mods.filter(func(m): return m.get("inv", false)).map(func(m): return m["t"])
	var n: Array = []
	for x in h.k.get("panelMounts", []):
		var i := osad.find(I2M[x])
		if i >= 0:
			osad.remove_at(i)
		elif len_druh == "" or I2M[x] == len_druh:
			n.append("%s (%s)" % [h.IT[x]["n"], naco(I2M[x])])
	return ", ".join(n)


func osadene() -> int:
	return h.mods.filter(func(m): return m.get("inv", false)).size()


func obsadenie(okrem = null) -> Array:
	var o: Array = []
	o.resize(12)
	for m in h.mods:
		if m == okrem:
			continue
		for x in range(m["slot"], m["slot"] + MT[m["t"]]["w"]):
			if x < 12:
				o[x] = m
	return o


func volne_sloty(typ: String) -> Array:
	var o := obsadenie()
	var w: int = MT[typ]["w"]
	var r: Array = []
	for s in range(4, 13 - w):  # ako v pôvodnej hre: pozície 1–4 patria hlavnému vypínaču
		var ok := true
		for x in range(s, s + w):
			if o[x] != null:
				ok = false
		if ok:
			r.append(s)
	return r


func osad(predmet: String, slot: int) -> Dictionary:
	var t: String = I2M[predmet]
	var ph: int = MT[t]["ph"]
	var ins: Array = []
	for i in ph:
		ins.append(0)
	var n := 0
	# hosť v hre s kamarátom má vlastné označenie, aby sa dva naraz osadené ističe nepomiešali
	var kto := "g" if h.siet and h.siet.zapnute() and not h.siet.som_hostitel else ""
	while h.mods.any(func(x): return x["id"] == "n%d%s" % [n, kto]):
		n += 1
	var m := {"id": "n%d%s" % [n, kto], "t": t, "slot": slot, "in": ins, "on": false, "inv": true, "nin": t not in ["rcbo", "rcbo3"]}
	h.mods.append(m)
	h.inv[predmet] -= 1
	if h.inv[predmet] <= 0:
		h.inv.erase(predmet)
		if h.sel == predmet:
			h.sel = null
	return m


## Vyberie nový prístroj z DIN lišty späť do inventára.
func vyber(m: Dictionary) -> void:
	h.mods.erase(m)
	# žily, ktoré na ňom medzitým zapojil kamarát, ostanú voľné – inak by viseli na prístroji, ktorý už na lište nie je
	var p := tp("panel")
	for kk in p.keys():
		if str(p[kk]).begins_with("o:%s:" % m["id"]) or str(p[kk]) == "n:" + str(m["id"]):
			p.erase(kk)
			if h.rt.has("panel"):
				h.rt["panel"].erase(kk)
	for kk in h.mz.keys():
		if str(kk).begins_with(str(m["id"]) + "|"):
			h.mz.erase(kk)
	for k in I2M:
		if I2M[k] == m["t"]:
			h.inv[k] = h.inv.get(k, 0) + 1


func komplet() -> bool:
	if h.namontovane.size() < h.k["mounts"].size():
		return false
	if osadene() < treba_osadit():
		return false
	for w in h.k["wires"]:
		if not ma_kabel(w):
			return false
	for d in zariadenia():
		if not hotove(d):
			return false
	return true


# --- chyby zapojenia ------------------------------------------------------------

func _sedi(t: Dictionary, r: String) -> bool:
	return r in t.get("acc", []) or zaklad(r) in t.get("acc", [])


## Svorky, na ktoré žila smie, najvhodnejšia prvá. Na schodiskovom vypínači je jedno, ktorý prepínací vodič je na 1 a ktorý na 2.
func svorky_pre(id: String, r: String) -> Array:
	var T := svorky(id)
	var o := T.filter(func(t): return _sedi(t, r))
	if zaklad(r) in ["T1", "T2"] and pristroj(id) == "sw6":
		o += T.filter(func(t): return t["id"] in ["P1", "P2"] and not t in o)
	return o


## Prepínacie vodiče dvoch schodiskových vypínačov spojené v krabici do kríža (jednotka s dvojkou): svetlo sa dá prepínať
## z oboch miest rovnako, chyba to nie je. Platí to, len keď sú spojené oba páry a v každom je po jednej žile z každého kábla.
func krizne(id: String) -> bool:
	if pristroj(id) != "box":
		return false
	var p := tp(id)
	var pary := {}
	for c in zily(id):
		var sv := str(p.get(c["k"], ""))
		if not sv.begins_with("w:"):
			if zaklad(c["rola"]) in ["T1", "T2"]:
				return false
			continue
		var wid := sv.split(":")[1]
		if not pary.has(wid):
			pary[wid] = []
		pary[wid].append(c)
	var s_prepinacimi := pary.values().filter(func(x): return x.any(func(c): return zaklad(c["rola"]) in ["T1", "T2"]))
	return s_prepinacimi.size() == 2 and s_prepinacimi.all(func(x):
		return x.size() == 2 and x.all(func(c): return zaklad(c["rola"]) in ["T1", "T2"]) and str(x[0]["k"]).split("#")[0] != str(x[1]["k"]).split("#")[0])


func chyby(id: String, cid := "") -> Array:
	if id == "panel":
		return chyby_panel(cid)
	var T := svorky(id)
	var p := tp(id)
	var er: Array = []
	var nm: String = h.nazov(id)
	var cs := zily(id).filter(func(c): return cid == "" or c["ci"] == cid)
	if pristroj(id) == "box":
		var podla := {}
		for c in cs:
			var t = p.get(c["k"])
			if t == null:
				continue
			if t == "X":
				if c["rola"] != "X":
					er.append(JZ.t("%s: %s žila (od: %s) je zaizolovaná, ale patrí do WAGO svorky.") % [nm, JZ.t(c["farba"]), c["od"]])
				continue
			if c["rola"] == "X":
				er.append(JZ.t("%s: nevyužitá sivá žila nepatrí do WAGO, zaizoluj ju.") % nm)
				continue
			var wid: String = str(t).split(":")[1] if str(t).begins_with("w:") else str(t)
			if not podla.has(wid):
				podla[wid] = []
			podla[wid].append(c)
		var videl := {}
		var do_kriza := krizne(id)
		for t in podla:
			var rs := {}
			for c in podla[t]:
				if not (do_kriza and zaklad(c["rola"]) in ["T1", "T2"]):
					rs[c["rola"]] = 1
			if rs.size() > 1:
				er.append(JZ.t("%s: v jednej WAGO svorke sú spojené rôzne vodiče (%s). To je skrat!") % [nm, " + ".join(rs.keys().map(func(r): return JZ.t(ROLE[zaklad(r)])))])
			for r in rs:
				if videl.has(r) and videl[r] != t:
					er.append(JZ.t("%s: %s je %s do dvoch WAGO svoriek, obvod nebude fungovať.") % [nm, JZ.t(ROLE[zaklad(r)]), JZ.t("rozdelený") if zaklad(r) in ["N", "PE", "T1", "T2"] else JZ.t("rozdelená")])
				videl[r] = t
		return er
	for c in cs:
		var tid = p.get(c["k"])
		if tid == null:
			continue
		for t in T:
			if t["id"] == tid and not t in svorky_pre(id, c["rola"]):
				var kam := ""
				for t2 in T:
					if _sedi(t2, c["rola"]) and not t2.get("iso"):
						kam = JZ.t(" Patrí na svorku %s.") % (JZ.t("↑ (vývod)") if t2["n"] == "↑" else t2["n"])
						break
				if t.get("iso"):
					er.append(JZ.t("%s: %s žila (od: %s, %s) je zaizolovaná, ale musí byť zapojená.%s") % [nm, JZ.t(c["farba"]), c["od"], JZ.t(ROLE[zaklad(c["rola"])]), kam])
				else:
					er.append(JZ.t("%s: %s žila (od: %s, %s) je na svorke %s – %s.%s") % [nm, JZ.t(c["farba"]), c["od"], JZ.t(ROLE[zaklad(c["rola"])]), JZ.t(t["n"]), JZ.t(t["d"]), kam])
	return er


func modul(id: String) -> Variant:
	for m in h.mods:
		if m["id"] == id:
			return m
	return null


func modul_obvodu(c: Dictionary) -> Variant:
	var P := tp("panel")
	for q in zily("panel"):
		if q["ci"] == c["id"] and je_faza(q["rola"]) and str(P.get(q["k"], "")).begins_with("o:"):
			var m = modul(P[q["k"]].split(":")[1])
			if m:
				return m
	if c.has("pre"):
		for m in h.mods:
			if m.get("pre") == c["id"]:
				return m
	return null


func chyby_panel(cid := "") -> Array:
	var er: Array = []
	var P := tp("panel")
	for c in obvody():
		if cid != "" and c["id"] != cid:
			continue
		var cs := zily("panel").filter(func(q): return q["ci"] == c["id"])
		if cs.is_empty():
			continue
		var ms := {}
		var nT = null
		for q in cs:
			var t = P.get(q["k"])
			if t == null:
				continue
			var b := zaklad(q["rola"])
			if je_faza(q["rola"]):
				if t == "N" or t == "PE":
					er.append(JZ.t("Rozvádzač: %s žila (%s) obvodu „%s“ je na lište %s. To je skrat!") % [JZ.t(q["farba"]), JZ.t(ROLE[b]), c["n"], t])
					continue
				if t.begins_with("n:"):
					er.append(JZ.t("Rozvádzač: %s žila (%s) obvodu „%s“ je na svorke N chrániča. Fáza tam nepatrí!") % [JZ.t(q["farba"]), JZ.t(ROLE[b]), c["n"]])
					continue
				ms[t.split(":")[1]] = 1
			elif b == "N":
				if t != "N" and not t.begins_with("n:"):
					er.append(JZ.t("Rozvádzač: modrý nulák obvodu „%s“ nie je na nulovej lište N.") % c["n"])
				else:
					nT = t
			elif b == "PE" and t != "PE":
				er.append(JZ.t("Rozvádzač: zelenožltý ochranný vodič obvodu „%s“ nie je na lište PE.") % c["n"])
		if ms.size() > 1:
			er.append(JZ.t("Rozvádzač: fázy obvodu „%s“ sú na rôznych prístrojoch.") % c["n"])
			continue
		var m = modul(ms.keys()[0]) if ms.size() else null
		if m == null:
			continue
		var t: String = m["t"]
		var rcd: bool = t in ["rcbo", "rcbo3"]
		if nT != null:
			if rcd and nT != "n:" + m["id"]:
				er.append(JZ.t("Rozvádzač: obvod „%s“ ide cez chránič %s – modrý nulák musí ísť na jeho spodnú svorku N.") % [c["n"], znacka(t)])
			elif not rcd and nT != "N":
				er.append(JZ.t("Rozvádzač: modrý nulák obvodu „%s“ patrí na nulovú lištu N.") % c["n"])
		if t in ["rcbo", "rcbo3"] and not m.get("nin", true):
			er.append(JZ.t("Rozvádzač: %s na pozícii %d nemá prepojený vstup N s nulovou lištou.") % [znacka(t), m["slot"] + 1])
		var fd: Array = m["in"].filter(func(v): return v)
		if fd.size() < MT[t]["ph"]:
			er.append(JZ.t("Rozvádzač: %s na pozícii %d nemá vstup prepojený na fázový hrebeň.") % [znacka(t), m["slot"] + 1])
		elif MT[t]["ph"] == 3:
			var u := {}
			for v in fd:
				u[int(v)] = 1
			if u.size() < 3:
				er.append(JZ.t("Rozvádzač: na %s musia ísť tri rôzne fázy L1, L2 a L3.") % znacka(t))
		var need: String = c.get("need", "")
		if need == "b10" and t != "b10":
			er.append(JZ.t("Rozvádzač: „%s“ má kábel 1,5 mm² – patrí na istič B10, nie na %s.") % [c["n"], znacka(t)])
		if need == "b16" and t != "b16" and t != "rcbo":
			er.append(JZ.t("Rozvádzač: „%s“ patrí na istič B16 (kábel 2,5 mm²), %s by pri záťaži vypadával.") % [c["n"], znacka(t)])
		if need == "rcbo" and t != "rcbo":
			er.append(JZ.t("Rozvádzač: „%s“ je vo vlhku alebo vonku – musí ísť cez chránič 30 mA s ističom.") % c["n"])
		if need == "rcbo3" and t != "rcbo3":
			er.append(JZ.t("Rozvádzač: „%s“ je trojfázový spotrebič – patrí na trojfázový chránič s ističom.") % c["n"])
	return er


# --- napätie, istenie, meranie ----------------------------------------------------------

func napajany(m: Dictionary) -> bool:
	for v in m["in"]:
		if not v:
			return false
	return m.get("nin", true)


func zivy(c: Dictionary) -> bool:
	var m = modul_obvodu(c)
	return h.hlavny and m != null and m["on"] and napajany(m)


func overeny(c: Dictionary) -> bool:
	var m = modul_obvodu(c)
	if m == null:
		return true
	if not h.tv:
		return false
	# za vypnutým a overeným hlavným vypínačom sú bez napätia všetky obvody
	if not h.hlavny and h.okP:
		return true
	var n := false
	for p in MT[m["t"]]["ph"]:
		if not h.mz.has("%s|%d|PE" % [m["id"], p]):
			return false
		if h.mz.has("%s|%d|N" % [m["id"], p]):
			n = true
	return n


func pripojeny(c: Dictionary) -> bool:
	var P := tp("panel")
	for q in zily("panel"):
		if q["ci"] == c["id"] and je_faza(q["rola"]) and str(P.get(q["k"], "")).begins_with("o:"):
			return true
	return false


## Smie sa na obvode pracovať? (inak zásah prúdom alebo upozornenie)
func bezpecny(c) -> bool:
	if c == null or not pripojeny(c):
		return true
	if zivy(c):
		h.zasah()
		return false
	if not overeny(c):
		var m = modul_obvodu(c)
		h.ui.oznam(JZ.t("Najprv skúšačkou over, že obvod „%s“ je bez napätia: zmeraj výstup ističa %s proti N aj proti PE.") % [c["n"], (JZ.t("%s na pozícii %d") % [znacka(m["t"]), m["slot"] + 1]) if m else ""], 4.6)
		return false
	return true


func bezpecny_panel() -> bool:
	if h.hlavny:
		h.ui.oznam(JZ.t("Do rozvádzača siahni až po vypnutí hlavného vypínača."), 3.4)
		return false
	if not h.okP:
		h.ui.oznam(JZ.t("Za vypnutým hlavným vypínačom zmeraj skúšačkou výstup hlavného vypínača (alebo ističa) proti N aj proti PE."), 4.4)
		return false
	return true


func obvod_pripraveny(c: Dictionary) -> bool:
	for w in h.k["wires"]:
		if obvod_kabla(w) == c and not ma_kabel(w):
			return false
	for d in c["devs"]:
		if not hotove(d):
			return false
	var P := tp("panel")
	var pc := zily("panel").filter(func(q): return q["ci"] == c["id"])
	if pc.is_empty():
		return false
	for q in pc:
		if not P.has(q["k"]):
			return false
	return true


## Po prepnutí ističa: "trip" (vypadol), "fin" (všetko hotové) alebo "".
func vyhodnot() -> String:
	for c in obvody():
		# pri nočnej poruche vypadne istič aj vtedy, keď je kryt povolený alebo inde visí žila
		if zivy(c) and (obvod_pripraveny(c) or not h.porucha.is_empty()):
			var er: Array = []
			for d in c["devs"]:
				er += chyby(d)
			er += chyby_panel(c["id"])
			if not er.is_empty():
				h.vypadok(c, er)
				return "trip"
	if not h.hlavny:
		return ""
	for c in obvody():
		if not zivy(c):
			return ""
	if not komplet():
		return ""
	for d in zariadenia():
		if not chyby(d).is_empty():
			return ""
	return "fin"


## Meracie body skúšačky: prívod, výstup hlavného vypínača, výstupy ističov, lišty N a PE.
func meracie_body() -> Array:
	var P: Array = []
	for ph in [1, 2, 3]:
		P.append({"id": "IN%d" % ph, "n": JZ.t("L%d prívod") % ph, "inn": ph})
	var hl = modul("main")
	for p in 3:
		P.append({"id": "o:main:%d" % p, "m": hl, "p": p, "n": JZ.t("hlavný vypínač L%d výstup") % (p + 1)})
	for m in h.mods:
		if m["t"] == "main":
			continue
		for p in MT[m["t"]]["ph"]:
			P.append({"id": "o:%s:%d" % [m["id"], p], "m": m, "p": p, "n": JZ.t("%s poz. %d%s") % [znacka(m["t"]), m["slot"] + 1, (" L%d" % (p + 1)) if MT[m["t"]]["ph"] > 1 else ""]})
	P.append({"id": "N", "z": true, "n": JZ.t("lišta N")})
	P.append({"id": "PE", "z": true, "pe": true, "n": JZ.t("lišta PE")})
	return P


func potencial(p: Dictionary) -> int:
	if p.get("z"):
		return 0
	if p.has("inn"):
		return p["inn"]
	var m: Dictionary = p["m"]
	if m["t"] == "main":
		return p["p"] + 1 if h.hlavny else 0
	return int(m["in"][p["p"]]) if (h.hlavny and m["on"] and m["in"][p["p"]]) else 0


func napatie(a: Dictionary, b: Dictionary) -> int:
	var x := potencial(a)
	var y := potencial(b)
	if x == 0 and y == 0:
		return 0
	if x != 0 and y != 0:
		return 0 if x == y else 400
	return 230


## Meranie medzi dvoma bodmi; vráti napätie a zapíše overenie.
func zmeraj(a: Dictionary, b: Dictionary) -> int:
	var v := napatie(a, b)
	if h.zv:
		h.zv.hraj("pip", -8.0, 1.25 if v > 0 else 0.8)
	if v > 0:
		if a.has("inn") or b.has("inn"):
			if not h.tv:
				h.tv = true
				h.ui.oznam(JZ.t("Skúšačka ukazuje %d V. Funguje, môžeš ňou overovať.") % v, 3.6)
			else:
				h.ui.oznam(JZ.t("%d V na prívode.") % v)
		else:
			h.ui.oznam(JZ.t("Pozor: %d V! Tu je napätie.") % v, 3.2)
		return v
	var lp = a if a.has("m") else (b if b.has("m") else null)
	var zp = a if a.get("z") else (b if b.get("z") else null)
	if lp == null or zp == null:
		h.ui.oznam(JZ.t("0 V. Toto meranie o obvode nič nehovorí – meraj výstup ističa proti N alebo PE."), 3.6)
		return 0
	if not h.tv:
		h.ui.oznam(JZ.t("0 V… ale nevieš, či skúšačka vôbec funguje. Najprv ju over na prívode: L1 prívod proti N."), 4.4)
		return 0
	var pred := obvody().map(func(c): return overeny(c))
	h.mz["%s|%d|%s" % [lp["m"]["id"], lp["p"], "PE" if zp.get("pe") else "N"]] = 1
	if not h.hlavny:
		if zp.get("pe"):
			h.mpPE = true
		else:
			h.mpN = true
	h.ui.oznam(JZ.t("0 V medzi %s a %s.") % [lp["n"], zp["n"]], 2.4)
	var obv := obvody()
	for i in obv.size():
		if not pred[i] and overeny(obv[i]) and modul_obvodu(obv[i]) != null:
			h.ui.oznam(JZ.t("Obvod „%s“ je bez napätia. Môžeš na ňom pracovať.") % obv[i]["n"], 3.8)
	if not h.hlavny and not h.okP and h.mpN and h.mpPE:
		h.okP = true
		h.ui.oznam(JZ.t("Za hlavným vypínačom je bez napätia. Do rozvádzača môžeš siahnuť."), 3.8)
	return 0
