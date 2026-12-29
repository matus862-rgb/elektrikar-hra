extends Control
## Rada priamo na obrazovke zapájania: nájde ďalšiu žilu, povie, kam patrí a prečo, a ukáže to na kresbe.
## Kreslí sa do vlastnej vrstvy nad kresbou, aby sa pri blikaní nemusela prekresľovať celá schéma.

const E := preload("res://skripty/elektrina.gd")
const JZ := preload("res://skripty/jazyk.gd")
const ZLTA := Color(1.0, 0.86, 0.16)
const TRVA := 14.0           # ako dlho značka svieti (s)

var kr                       # obrazovka zapájania (zapojenie_kresba.gd)
var bod: Dictionary = {}     # {"k": žila, "od": bod alebo null, "kam": [[bod, polomer], …], "svorka": id, "wago": dierok}
var _cas := 0.0


func priprav(kresba) -> void:
	kr = kresba
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	kr.zmena.connect(zhasni)


func zhasni() -> void:
	bod = {}
	queue_redraw()


## Po zmene od kamaráta: ak žilu, na ktorú rada ukazuje, zapojil on, alebo jej miesto obsadil, rada zhasne.
func over() -> void:
	if bod.is_empty():
		return
	var p: Dictionary = kr.h.el.tp(kr.id)
	var kk = bod.get("k")
	if kk == null or p.values().has(bod.get("svorka", "")) and _plna(p, str(bod["svorka"]), str(kk)) or str(p.get(kk, "")) == str(bod.get("svorka", "?")):
		zhasni()


func _process(dt: float) -> void:
	if bod.is_empty():
		return
	_cas += dt
	if _cas > TRVA:
		bod = {}
	queue_redraw()


## Čo je práve na rade. Vráti text a rozsvieti značky na kresbe.
func porad() -> String:
	bod = {}
	_cas = 0.0
	queue_redraw()
	var el = kr.h.el
	var id: String = kr.id
	if kr.anim != null:
		return kr.krok_text()
	var cs: Array = kr._cs()
	var p: Dictionary = el.tp(id)
	var ciele := {}
	var zla = null
	var dalsia = null
	var plan := _plan_krabice(cs) if kr.a == "box" else {}
	for c in cs:
		if not el.odizolovany(id, c["w"]):
			continue
		var t := _ciel(c, plan)
		if t.is_empty():
			continue
		ciele[c["k"]] = t
		t["plna"] = _plna(p, str(t.get("svorka", "")), c["k"])
		if not p.has(c["k"]):
			if dalsia == null or ciele[dalsia["k"]]["plna"] and not t["plna"]:
				dalsia = c
		elif not t["ok"] and (zla == null or ciele[zla["k"]]["plna"] and not t["plna"]):
			zla = c
	if kr.kryt_stav() != "off":
		# skrutky, ktorých sa ešte treba dotknúť: pri zlej žile alebo nedokončenej práci von, inak dotiahnuť
		var von: bool = kr.kryt_stav() == "on" and (zla != null or not el.hotove(id))
		var sk: Array = kr._skrutky()
		var s: Array = el.kryt(id)["s"]
		var kde: Array = []
		for i in sk.size():
			if von and int(s[i]) != 0 or kr.kryt_stav() == "loose" and int(s[i]) != 2:
				kde.append([sk[i], 15.0])
		bod = {"od": null, "kam": kde}
		if zla != null and kr.kryt_stav() == "on":
			return JZ.t("Pod krytom je ešte žila na zlom mieste. Odskrutkuj kryt a daj si poradiť znova.")
		return kr.krok_text()
	if id == "panel":
		var pr := pristroj_na_rade()
		if not pr.is_empty():
			bod = {"od": pr.get("od"), "kam": pr["kam"], "tahaj": pr.has("od") and not pr.has("zila")}
			return pr["text"]
	if kr.sel_w != null:
		bod = {"od": null, "kam": [[Vector2(28, 430), 24.0], [Vector2(332, 430), 24.0]]}
		return kr.krok_text()
	var ws: Array = kr._ws(cs)
	for w in ws:
		if not el.odizolovany(id, w):
			bod = {"od": null, "kam": [], "tlacidlo": "odizoluj"}
			for i in ws.size():
				if not el.odizolovany(id, ws[i]):
					bod["kam"].append([Vector2(360.0 * (i + 1) / (ws.size() + 1), 608.0 if id == "panel" else 408.0), 20.0])
			return kr.krok_text()
	var c = zla if zla != null else dalsia
	if c != null:
		var t: Dictionary = ciele[c["k"]]
		if t["plna"] and zla != null:
			# dve žily si navzájom držia miesto: jednu treba najprv len odpojiť
			bod = {"k": c["k"], "od": kr._konce().get(c["k"]), "kam": [[_volny_koniec(c, ws), 14.0]]}
			return JZ.t("Túto žilu treba premiestniť.") + " " + _popis(c) + " " + JZ.t("Jej miesto zatiaľ drží iná žila, preto ju teraz len odpoj.")
		bod = {"k": c["k"], "od": kr._konce().get(c["k"]), "kam": t["kam"], "svorka": t.get("svorka", ""), "wago": t.get("wago", 0)}
		return (JZ.t("Túto žilu treba premiestniť.") + " " if zla != null else "") + str(t["text"])
	if id == "panel":
		for q in cs:
			if not kr._rt().has(q["k"]):
				bod = {"k": q["k"], "zlab": true, "od": kr._konce().get(q["k"]), "kam": [[Vector2(28, 430), 24.0], [Vector2(332, 430), 24.0]]}
				return kr.krok_text()
	bod = {"od": null, "kam": [], "tlacidlo": "kryt"}
	return kr.krok_text()


## Je svorka plná žilami iných káblov?
func _plna(p: Dictionary, svorka: String, k: String) -> bool:
	if svorka == "":
		return false
	return p.keys().filter(func(x): return str(p[x]) == svorka and x != k).size() >= kr.h.el.kapacita(kr.id, svorka, k)


## Kde visí koniec žily, keď nie je na svorke.
func _volny_koniec(c: Dictionary, ws: Array) -> Vector2:
	return Vector2(360.0 * (ws.find(c["w"]) + 1) / (ws.size() + 1) + (int(c["idx"]) - (int(c["n"]) - 1) / 2.0) * 22.0, kr.KONCE_Y if kr.id == "panel" else 392.0)


## „Hnedá žila (od: Krabica) je fáza L.“
func _popis(c: Dictionary) -> String:
	var f: String = JZ.t(str(c["farba"]))
	f = f.left(1).to_upper() + f.substr(1)
	return JZ.t("%s žila (od: %s) je %s.") % [f, c["fs"], JZ.t(E.ROLE[E.zaklad(c["rola"])])]


func _ciel(c: Dictionary, plan: Dictionary) -> Dictionary:
	if kr.id == "panel":
		return _ciel_panel(c)
	if kr.a == "box":
		return _ciel_krabica(c, plan)
	var p: Dictionary = kr.h.el.tp(kr.id)
	var lay: Dictionary = kr._lay()
	var dobre: Array = []
	for izo in [false, true]:
		for t in kr.h.el.svorky_pre(kr.id, c["rola"]):
			if bool(t.get("iso", false)) == izo and (dobre.is_empty() or not izo):
				dobre.append(t)
	if dobre.is_empty():
		return {}
	var tu = p.get(c["k"])
	var ok: bool = dobre.any(func(t): return t["id"] == tu)
	var naj: Dictionary = dobre[0]
	for t in dobre:
		var obs: int = p.keys().filter(func(k): return p[k] == t["id"] and k != c["k"]).size()
		if obs < int(t.get("cap", 1)):
			naj = t
			break
	var P: Dictionary = lay["pos"][naj["id"]]
	var kam := JZ.t("Tu ju netreba, zaizoluj ju.") if naj.get("iso", false) else JZ.t("Patrí na svorku: %s (%s).") % [JZ.t(naj["n"]), JZ.t(naj["d"])]
	return {"ok": ok, "svorka": naj["id"], "kam": [[Vector2(P["x"], P["y"] + 28), 17.0]], "text": _popis(c) + " " + kam}


## Pre každý druh vodiča jedna svorka, do ktorej sa zmestia všetky jeho žily: {rola: {"w": id alebo null, "n": žíl}}
func _plan_krabice(cs: Array) -> Dictionary:
	var p: Dictionary = kr.h.el.tp(kr.id)
	var skup := {}
	var obs := {}
	for c in cs:
		if c["rola"] == "X":
			continue
		skup[c["rola"]] = int(skup.get(c["rola"], 0)) + 1
		var t := str(p.get(c["k"], ""))
		if t.begins_with("w:"):
			var wid: String = t.split(":")[1]
			if not obs.has(wid):
				obs[wid] = {}
			obs[wid][c["rola"]] = int(obs[wid].get(c["rola"], 0)) + 1
	var roly: Array = skup.keys()
	var zapoj := func(r) -> int:
		var s := 0
		for w in obs:
			s = maxi(s, int(obs[w].get(r, 0)))
		return s
	var poradie := {}
	for i in roly.size():
		poradie[roly[i]] = zapoj.call(roly[i]) * 100 - i
	roly.sort_custom(func(m, n): return poradie[m] > poradie[n])
	var plan := {}
	var uz := {}
	for r in roly:
		var naj = null
		var nb := -100000
		for w in kr.h.el.box_wago(kr.id):
			var wid := str(w["id"])
			if int(w["n"]) < int(skup[r]) or uz.has(wid):
				continue
			var moje := int(obs.get(wid, {}).get(r, 0))
			var cudzie := 0
			for x in obs.get(wid, {}):
				if x != r:
					cudzie = maxi(cudzie, int(obs[wid][x]))
			if cudzie > moje:
				continue
			var body := moje * 100 - (int(w["n"]) - int(skup[r]))
			if body > nb:
				nb = body
				naj = wid
		if naj != null:
			uz[naj] = true
		plan[r] = {"w": naj, "n": skup[r]}
	return plan


func _ciel_krabica(c: Dictionary, plan: Dictionary) -> Dictionary:
	var p: Dictionary = kr.h.el.tp(kr.id)
	var tu := str(p.get(c["k"], ""))
	if c["rola"] == "X":
		return {"ok": tu == "X", "svorka": "X", "kam": [[Vector2(311, 58), 22.0]], "text": _popis(c) + " " + JZ.t("Tu ju netreba, zaizoluj ju.")}
	if E.zaklad(c["rola"]) in ["T1", "T2"] and kr.h.el.krizne(kr.id):
		return {"ok": true, "kam": [], "text": _popis(c)}
	var r: Dictionary = plan[c["rola"]]
	var spolu: Array = []
	for q in kr._cs():
		if q["rola"] == c["rola"] and q["k"] != c["k"]:
			spolu.append("%s (%s)" % [JZ.t(q["farba"]), q["fs"]])
	var text := _popis(c) + " " + JZ.t("Patrí do jednej svorky so žilami: %s.") % ", ".join(spolu)
	if r["w"] == null:
		for i in E.WG.size():
			if E.WG[i] >= int(r["n"]):
				return {"ok": false, "wago": E.WG[i], "kam": [[Vector2(24.0 + i * 62 + 28, 61), 24.0]], "text": text + " " + JZ.t("Najprv pridaj svorku: %s.") % kr.wg_lab(E.WG[i])}
		return {}
	if tu.begins_with("w:%s:" % r["w"]):
		return {"ok": true, "kam": [], "text": text}
	var plne: Array = p.values()
	for t in kr.h.el.svorky(kr.id):
		if str(t["id"]).begins_with("w:%s:" % r["w"]) and not plne.has(t["id"]):
			return {"ok": false, "svorka": t["id"], "kam": [[Vector2(t["x"], t["y"]), 11.0]], "text": text}
	# svorka je plná, lebo v nej sedí aj žila, čo tam nepatrí. Keď sú vymenené dve žily, navzájom si držia miesto:
	# rada (porad) vtedy povie, že jednu treba najprv len odpojiť.
	for t in kr.h.el.svorky(kr.id):
		if not str(t["id"]).begins_with("w:%s:" % r["w"]):
			continue
		for q in kr._cs():
			if str(p.get(q["k"], "")) == str(t["id"]) and (q["rola"] == "X" or plan.get(q["rola"], {}).get("w") != r["w"]):
				return {"ok": false, "svorka": t["id"], "kam": [[Vector2(t["x"], t["y"]), 11.0]], "text": text}
	return {}


## Prístroj obvodu: označený (pôvodný) istič, inak nový prístroj potrebného druhu, ktorý ešte nemá iný obvod.
func _pristroj_obvodu(cid: String) -> Variant:
	var el = kr.h.el
	var ob = null
	var potreba := {}
	for x in el.obvody():
		potreba[x["id"]] = "" if x.has("pre") else x.get("need", "")
		if x["id"] == cid:
			ob = x
	if ob == null:
		return null
	if ob.has("pre"):
		for m in kr.h.mods:
			if m.get("pre") == cid:
				return m
	var p: Dictionary = el.tp("panel")
	var volny = null
	for m in kr.h.mods:
		if not m.get("inv", false) or m["t"] != ob.get("need", ""):
			continue
		var ma := {}
		for q in el.zily("panel"):
			# cudzia žila na prístroji, kam nepatrí, miesto neblokuje – tú rada premiestni
			if E.je_faza(q["rola"]) and str(p.get(q["k"], "")).begins_with("o:%s:" % m["id"]) and potreba.get(q["ci"], "") == m["t"]:
				ma[q["ci"]] = true
		if ma.has(cid):
			return m
		if ma.is_empty() and volny == null:
			volny = m
	return volny


func _ciel_panel(c: Dictionary) -> Dictionary:
	var m = _pristroj_obvodu(c["ci"])
	if m == null:
		return {}
	var p: Dictionary = kr.h.el.tp("panel")
	var tu := str(p.get(c["k"], ""))
	var zr := E.zaklad(c["rola"])
	var lab: String = E.MT[m["t"]]["lab"]
	var tid: String
	var kde: String
	var ok: bool
	if E.je_faza(c["rola"]):
		var pol := int(zr.substr(1)) - 1 if zr in ["L1", "L2", "L3"] else 0
		tid = "o:%s:%d" % [m["id"], pol]
		ok = tu.begins_with("o:%s:" % m["id"])
		if not ok:
			for i in E.MT[m["t"]]["ph"]:       # kto už zapojil fázy v inom poradí, dostane voľnú svorku
				if not p.values().has("o:%s:%d" % [m["id"], (pol + i) % int(E.MT[m["t"]]["ph"])]):
					tid = "o:%s:%d" % [m["id"], (pol + i) % int(E.MT[m["t"]]["ph"])]
					break
		kde = JZ.t("spodná svorka prístroja %s na pozícii %d") % [lab, int(m["slot"]) + 1]
	elif zr == "N" and m["t"] in ["rcbo", "rcbo3"]:
		tid = "n:" + str(m["id"])
		ok = tu == tid
		kde = JZ.t("spodná modrá svorka N chrániča %s") % lab
	else:
		tid = zr
		ok = tu == tid
		kde = JZ.t("nulová lišta N") if zr == "N" else JZ.t("ochranná lišta PE")
	var b = kr._bar_pos(tid, c["k"]) if tid in ["N", "PE"] else kr._term_pt(tid)
	if b == null:
		return {}
	return {"ok": ok, "svorka": tid, "kam": [[b, 12.0]], "text": _popis(c) + " " + JZ.t("Patrí sem: %s.") % kde}


## Čo treba spraviť s novými prístrojmi v rozvádzači: osadiť, posunúť k sebe, prepojiť na fázu alebo na nulák.
## {"text", "od": bod (odkiaľ ťahať; chýba, keď stačí kliknúť), "kam": [[bod, polomer]]}; prázdne = všetko hotové.
func pristroj_na_rade() -> Dictionary:
	var el = kr.h.el
	var tacka: Array = kr._tray()
	if not tacka.is_empty() and el.osadene() < el.treba_osadit():
		return _osad(tacka)
	for m in kr.h.mods:
		if m["t"] == "main" or not m.get("inv", false):
			continue
		var f: Array = m["in"].map(func(x): return int(x))
		for i in f.size():
			if f[i] == 0 or f.count(f[i]) > 1:
				var tri := f.size() > 1
				var faza := 0
				if tri:
					faza = i + 1 if not f.has(i + 1) else [1, 2, 3].filter(func(x): return not f.has(x))[0]
				else:
					faza = _volna_faza()
				var od := Vector2(kr._pk._mx(m, i), kr.MY + 8)
				var text := JZ.t("Trojfázový prístroj %s: jeho tri horné svorky prepoj na tri rôzne fázy – prvú na L1, druhú na L2, tretiu na L3.") if tri else JZ.t("Prepoj vstup prístroja %s na fázu: potiahni z jeho hornej svorky na hrebeň L1, L2 alebo L3. Ktorú fázu zvolíš, je na tebe.")
				return {"text": text % E.MT[m["t"]]["lab"], "od": od, "kam": [[Vector2(od.x, kr.BUSY[faza]), 7.0]]}
		if m["t"] in ["rcbo", "rcbo3"] and not m.get("nin", false):
			return {"text": JZ.t("Chránič musí mať pripojený aj nulák: klikni na jeho hornú modrú svorku N – prepojí sa s nulovou lištou."), "kam": [[Vector2(kr._pk._nx(m), kr.MY + 8), 12.0]]}
	if el.osadene() < el.treba_osadit():
		# prístroj nie je v tácke ani na lište: nemám ho, alebo ho má pri sebe kamarát
		var s_kym: bool = kr.h.siet != null and kr.h.siet.zapnute() and kr.h.siet.druhy >= 2
		return {"text": (JZ.t("Ešte treba osadiť: %s. Možno ho má pri sebe kamarát, alebo je ešte niekde v miestnosti.") if s_kym else JZ.t("Ešte treba osadiť: %s. Nájdi ho v miestnosti.")) % el.chyba_osadit(), "kam": []}
	return {}


## Fáza, na ktorej je zatiaľ najmenej prístrojov – záťaž sa tak rozloží.
func _volna_faza() -> int:
	var n := [99, 0, 0, 0]
	for m in kr.h.mods:
		if m["t"] != "main":
			for x in m["in"]:
				if int(x) > 0:
					n[int(x)] += 1
	return n.find(n.min())


## Kam na DIN lištu dať prvý prístroj zo zoznamu, aby sa zmestili aj všetky ostatné. -1 = nezmestia sa.
func _slot(obs: Array, sirky: Array) -> int:
	if sirky.is_empty():
		return 0
	var w: int = sirky[0]
	for s in range(4, 13 - w):
		if range(s, s + w).any(func(x): return obs[x]):
			continue
		var dalej := obs.duplicate()
		for x in range(s, s + w):
			dalej[x] = true
		if sirky.size() == 1 or _slot(dalej, sirky.slice(1)) >= 0:
			return s
	return -1


func _osad(tacka: Array) -> Dictionary:
	var el = kr.h.el
	var obs: Array = el.obsadenie().map(func(x): return x != null)
	var sirky: Array = tacka.map(func(x): return int(E.MT[E.I2M[x]]["w"]))
	var stred := func(s: int, w: int) -> Vector2: return Vector2(kr.RX + (s + w / 2.0) * kr.SW, kr.MY + 40.0)
	var meno: String = "%s (%s)" % [kr.h.IT[tacka[0]]["n"], el.naco(E.I2M[tacka[0]])]
	var s0 := _slot(obs, sirky)
	if s0 >= 0:
		var r: Rect2 = kr._tray_rects()[0][1]
		var volne: int = obs.slice(4).count(false)
		var spolu: int = sirky.reduce(func(m, n): return m + n, 0)
		var text := JZ.t("Potiahni z tácky na DIN lištu: %s.") % meno + " "
		text += JZ.t("Miesta je presne toľko, koľko treba, ukladaj prístroje tesne vedľa seba.") if volne <= spolu else JZ.t("Kam ho dáš, je na tebe.")
		return {"text": text, "od": r.get_center(), "kam": [[stred.call(s0, sirky[0]), maxf(12.0, sirky[0] * kr.SW * 0.42)]]}
	# medzery sú rozdrobené: ktorý osadený prístroj a kam posunúť, aby sa zmestil aj zvyšok
	var text2 := JZ.t("Na lište nie je dosť miesta vedľa seba pre: %s. Posuň osadené prístroje tesne k sebe.") % meno
	var naj = null
	var kam := Vector2.ZERO
	var r2 := 12.0
	for so_zilami in [false, true]:
		for m in kr.h.mods:
			if naj != null or m["t"] == "main" or not m.get("inv", false) or _ma_zily(m) != so_zilami:
				continue
			var w: int = E.MT[m["t"]]["w"]
			var bez: Array = el.obsadenie(m).map(func(x): return x != null)
			for s in range(4, 13 - w):
				if naj != null or s == int(m["slot"]) or range(s, s + w).any(func(x): return bez[x]):
					continue
				var po := bez.duplicate()
				for x in range(s, s + w):
					po[x] = true
				if _slot(po, sirky) >= 0:
					naj = m
					kam = stred.call(s, w)
					r2 = maxf(12.0, w * kr.SW * 0.42)
	if naj == null:
		# jedno posunutie nestačí: vyber prístroj späť do tácky, potom sa dajú poukladať nanovo
		for so_zilami in [false, true]:
			for m in kr.h.mods:
				if naj == null and m["t"] != "main" and m.get("inv", false) and _ma_zily(m) == so_zilami:
					naj = m
		kam = kr._tray_rects()[0][1].get_center()
		r2 = 30.0
		text2 = JZ.t("Na lište nie je dosť miesta vedľa seba pre: %s. Vráť osadený prístroj do tácky a poukladaj ich nanovo tesne vedľa seba.") % meno
	if naj == null:
		return {"text": text2, "kam": []}
	if _ma_zily(naj):
		var p: Dictionary = el.tp("panel")
		var cs: Array = kr._cs()
		for c in cs:
			var v := str(p.get(c["k"], ""))
			if v.begins_with("o:%s:" % naj["id"]) or v == "n:" + str(naj["id"]):
				return {"text": text2 + " " + JZ.t("Najprv z neho odpoj žily."), "od": kr._konce().get(c["k"]), "kam": [[_volny_koniec(c, kr._ws(cs)), 14.0]], "zila": true}
	return {"text": text2, "od": stred.call(int(naj["slot"]), int(E.MT[naj["t"]]["w"])), "kam": [[kam, r2]]}


func _ma_zily(m: Dictionary) -> bool:
	var p: Dictionary = kr.h.el.tp("panel")
	return p.values().any(func(v): return str(v).begins_with("o:%s:" % m["id"]) or str(v) == "n:" + str(m["id"]))


func _draw() -> void:
	if bod.is_empty() or kr == null:
		return
	var ms: float = kr.S * kr.zk
	var na := func(q: Vector2) -> Vector2: return (q - kr.zo) * ms
	var tlak := 0.5 + 0.5 * sin(_cas * 5.0)
	var a := clampf((TRVA - _cas) / 1.5, 0.0, 1.0)
	var od = bod.get("od")
	if kr.tah != null:
		od = null                 # žila je už v ruke, svieti len cieľ
	if od != null:
		od = na.call(od)
		_kruzok(od, 11.0 * ms, tlak, a)
	for x in bod["kam"]:
		var c: Vector2 = na.call(x[0])
		var r: float = float(x[1]) * ms
		if od != null and int(bod.get("wago", 0)) == 0:
			_sipka(od, c, 11.0 * ms, r, a)
		_kruzok(c, r, tlak, a)


func _kruzok(c: Vector2, r: float, tlak: float, a: float) -> void:
	draw_circle(c, r, Color(ZLTA, (0.10 + 0.12 * tlak) * a))
	draw_arc(c, r + 1.5, 0, TAU, 48, Color(0, 0, 0, 0.5 * a), 5.0, true)
	draw_arc(c, r, 0, TAU, 48, Color(ZLTA, a), 3.0, true)
	draw_arc(c, r + 3.0 + 7.0 * tlak, 0, TAU, 48, Color(ZLTA, 0.55 * (1.0 - tlak) * a), 2.0, true)


## Prerušovaný oblúk od konca žily k svorke, čiarky bežia smerom k cieľu.
func _sipka(od: Vector2, kam: Vector2, r0: float, r1: float, a: float) -> void:
	var d := kam - od
	if d.length() < r0 + r1 + 12.0:
		return
	var stred := (od + kam) / 2.0 + Vector2(-d.y, d.x).normalized() * minf(d.length() * 0.18, 60.0) * (1.0 if d.x < 0.0 else -1.0)
	var b := func(t: float) -> Vector2: return od.lerp(stred, t).lerp(stred.lerp(kam, t), t)
	var n := int(d.length() / 9.0) + 2
	var posun := fmod(_cas * 2.2, 1.0)
	for i in n:
		var t0 := (i + posun) / n
		var t1 := minf(t0 + 0.55 / n, 1.0)
		var p0: Vector2 = b.call(t0)
		var p1: Vector2 = b.call(t1)
		if p0.distance_to(od) < r0 + 3.0 or p1.distance_to(kam) < r1 + 11.0:
			continue
		draw_line(p0, p1, Color(0, 0, 0, 0.45 * a), 5.0, true)
		draw_line(p0, p1, Color(ZLTA, a), 2.6, true)
	var sm: Vector2 = (kam - b.call(0.92)).normalized()
	var hrot := kam - sm * (r1 + 3.0)
	var bok := Vector2(-sm.y, sm.x)
	draw_colored_polygon(PackedVector2Array([hrot, hrot - sm * 12.0 + bok * 6.5, hrot - sm * 12.0 - bok * 6.5]), Color(ZLTA, a))
