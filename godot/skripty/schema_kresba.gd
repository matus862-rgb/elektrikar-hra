extends Control
const JZ := preload("res://skripty/jazyk.gd")
## „📘 Schéma zapojenia“ z pôvodnej hry: kam patrí ktorá žila (obrázok) a prečo (text).

const E := preload("res://skripty/elektrina.gd")
const F8 := preload("res://pisma/Barlow-ExtraBold.ttf")
const F7 := preload("res://pisma/Barlow-SemiBold.ttf")
const F4 := preload("res://pisma/Barlow-Regular.ttf")

const SCOL := {"hnedá": "#7a4a24", "modrá": "#2f6fd6", "čierna": "#1c1c1c", "sivá": "#9b9b9b"}
const ROLE_TXT := {
	"L": ["Fáza L", "Fáza je „živý“ vodič, ktorým prichádza napätie 230 V z ističa v rozvádzači."],
	"Lsw": ["Spínaná fáza", "Fáza, ktorá prešla cez vypínač. Napätie na nej je, len keď je vypínač zapnutý – preto ide do svietidla."],
	"N": ["Nulový vodič N", "Modrý vodič, ktorým sa prúd vracia späť do rozvádzača. Nikdy sa nevedie cez vypínač."],
	"PE": ["Ochranný vodič PE", "Zelenožltý vodič spája kovové časti so zemou. Keď sa niečo pokazí, prúd ide ním a istič vypne. Nesmie sa nikdy prerušiť."],
	"T1": ["Prepínací vodič 1", "Pri schodiskovom zapojení spájajú dva vypínače dva prepínacie vodiče – svetlo sa dá zapnúť z oboch miest."],
	"T2": ["Prepínací vodič 2", "Druhý prepínací vodič medzi schodiskovými vypínačmi."],
	"L1": ["Fáza L1", "Prvá fáza trojfázového prívodu (400 V medzi fázami)."],
	"L2": ["Fáza L2", "Druhá fáza trojfázového prívodu."],
	"L3": ["Fáza L3", "Tretia fáza trojfázového prívodu."],
	"U": ["Spínaná fáza U", "Fáza za kontaktom stýkača. Napätie na nej je, len keď cievka drží kontakty pritiahnuté – preto ide do motora."],
	"V": ["Spínaná fáza V", "Druhá fáza za kontaktom stýkača, ide do motora."],
	"W": ["Spínaná fáza W", "Tretia fáza za kontaktom stýkača, ide do motora."],
	"X": ["Nevyužitá žila", "Táto žila sa tu nepoužije. Koniec zaizoluj, aby sa ničoho nedotkla."],
}
const INTRO := {
	"box": "V krabici sa iba spájajú vodiče z viacerých káblov. Pravidlo je jednoduché: do jednej WAGO svorky dávaš vždy vodiče s rovnakou úlohou – fázu k fáze, nulák k nuláku, ochranný k ochrannému.",
	"panel": "Rozvádzač je začiatok obvodu. Na ističi sú svorky očíslované: hore nepárne 1, 3, 5 (prívod z fázovej lišty), dole párne 2, 4, 6 (výstup do obvodu). Fáza obvodu ide zo svorky 2 ističa, ktorý obvod chráni pred preťažením a skratom. Nulák bežného obvodu ide na nulovú lištu N. [b]Pozor:[/b] ak obvod chráni chránič (FI), nulák nejde na lištu, ale na spodnú svorku N toho chrániča – fáza aj nulák musia ísť cez ten istý chránič. Ochranný vodič ide vždy na ochrannú lištu PE.",
	"socket": "Zásuvka má tri svorky. Fáza (hnedá) patrí na svorku L – pri pohľade spredu je to ľavá dierka. Modrý nulák na N a zelenožltý na ochranný kolík PE.",
	"ip44": "Vonkajšia zásuvka sa zapája rovnako ako bežná: L, N a PE na kolík.",
	"switch": "Vypínač preruší len fázu. Prívodnú fázu (hnedá z krabice) daj na svorku L, vývod ↑ (čierna) ide späť do krabice a odtiaľ do svietidla. Nulák ani PE sa vo vypínači nezapájajú.",
	"sw6": "Schodiskový vypínač má spoločnú svorku L a dve prepínacie 1 a 2. Pri prvom vypínači ide na L prívodná fáza, pri druhom spínaná fáza do svetla. Prepínacie vodiče spájajú svorky 1 a 2 oboch vypínačov.",
	"lamp": "Svietidlo dostáva spínanú fázu z vypínača na svorku L, modrý nulák na N a ochranný vodič na PE (kostra svietidla).",
	"flood": "Reflektor sa zapája ako svietidlo: L, N a PE.",
	"ledp": "LED panel: L, N a PE.",
	"fan": "Ventilátor: fáza na L, nulák na N, ochranný na PE.",
	"boiler": "Bojler má vlastný istič. Fáza na L, nulák na N a ochranný vodič na kostru PE – pri vode je to obzvlášť dôležité.",
	"stove": "Sporák je trojfázový: tri fázy patria na svorky L1, L2 a L3, nulák na N a ochranný vodič na PE.",
	"motor": "Motor (čerpadlo) je trojfázový: fázy L1, L2, L3 na svorky U1, V1, W1 a ochranný vodič na PE. Nulák motor nepotrebuje – zaizoluj ho.",
	"pir": "Snímač má vlastnú elektroniku, preto potrebuje fázu na L aj nulák na N. Keď zbadá pohyb, pustí fázu na svorku L' a z nej ide do svietidiel. Nulák a ochranný vodič cez neho len prechádzajú ďalej.",
	"tlac": "Tlačidlo je vypínač, ktorý drží, len kým ho stláčaš. Prívodnú fázu daj na L, vývod ↑ ide cez krabicu do gongu.",
	"gong": "Gong dostáva spínanú fázu z tlačidla na svorku L a nulák na N. Je celý z plastu, ochranný vodič preto nepotrebuje – ten zaizoluj.",
	"wbox": "Nabíjačka je trojfázová ako sporák: tri fázy na L1, L2 a L3, nulák na N a ochranný vodič na PE. Auto stojí vonku na daždi, preto musí mať vlastný chránič.",
	"styk": "V skrinke je stýkač – vypínač, ktorý zapína cievka. Prívod z rozvádzača patrí hore na svorky 1, 3 a 5, motor dolu na 2, 4 a 6. Modrý nulák z prívodu potrebuje cievka. Do motora nulák nejde, modrú žilu motorového kábla zaizoluj.",
	"siren": "Siréna sa zapája ako trojfázový motor: U1, V1, W1 a PE.",
}

var h
var id := ""
var a := ""
var S := 1.0
var _texty: Array = []
var _tex: Texture2D
var _kod := ""        # poskladaná kresba
var _ss := 1.0        # v akom zväčšení plátna je obrázok vyrobený
var _vyska := 430.0


func nastav(hra, zariadenie: String, sirka: float) -> void:
	h = hra
	id = zariadenie
	a = h.el.pristroj(id)
	S = sirka / 820.0
	_kod = _svg()
	_nakresli(1.0)
	custom_minimum_size = Vector2(820, _vyska) * S


func _nakresli(ss: float) -> void:
	_ss = ss
	var img := Image.new()
	if img.load_svg_from_string(_kod, S * ss) == OK:
		# test: --svg_dump_schema=cesta uloží kresbu (bez textov) do PNG
		for x in OS.get_cmdline_user_args():
			if x.begins_with("--svg_dump_schema="):
				img.save_png(x.substr(18))
		_tex = ImageTexture.create_from_image(img)


func _draw() -> void:
	# v skutočnom rozlíšení obrazovky, inak by sa na veľkej obrazovke zväčšený obrázok rozmazal
	var ss := clampf(get_viewport().get_final_transform().get_scale().x, 1.0, 3.0) if get_viewport() else 1.0
	if not is_equal_approx(ss, _ss):
		_nakresli(ss)
	if _tex:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, Vector2(_tex.get_size()) / _ss), false)
	for t in _texty:
		var f: Font = t[4]
		var vel := preload("res://skripty/panel_kresba.gd").vel_pre(t, S)
		var w := f.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel).x
		var p: Vector2 = t[0] * S
		if t[5] == "middle":
			p.x -= w / 2
		draw_string(f, p, t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel, t[3])


# --- údaje ---------------------------------------------------------------------------

static func _zaklad(r: String) -> String:
	return r.split("@")[0]


static func _cls(r: String) -> String:
	var b := _zaklad(r)
	return "n" if b == "N" else ("pe" if b == "PE" else ("x" if b == "X" else ""))


func _kratky(d: String) -> String:
	if d == "panel":
		return JZ.t("Rozvádzač")
	for m in h.k.get("mounts", []):
		if m["id"] == d:
			return str(m.get("sn", m.get("n", d)))
	return h.nazov(d)


func _cs() -> Array:
	var out: Array = h.el.zily(id)
	var n := {}
	for c in out:
		var w: String = c["k"].split("#")[0]
		n[w] = n.get(w, 0) + 1
	for c in out:
		var w2: String = c["k"].split("#")[0]
		c["w"] = w2
		c["n"] = n[w2]
		c["idx"] = int(c["k"].split("#")[1])
		var cast: Array = w2.split("|")
		c["fs"] = _kratky(cast[1] if cast[0] == id else cast[0])
	return out


func _info(ci: String) -> Dictionary:
	var cc = null
	for c in h.el.obvody():
		if c["id"] == ci:
			cc = c
	var md = h.el.modul_obvodu(cc) if cc != null else null
	var t: String = md["t"] if md != null else (str(cc.get("need", "")) if cc != null else "")
	var lab: String = E.znacka(t) if E.MT.has(t) else ""
	return {"md": md, "lab": lab, "rcd": t.begins_with("rcbo"), "pos": (JZ.t(" (pozícia %d)") % (int(md["slot"]) + 1)) if md != null else "", "nm": str(cc["n"]) if cc != null else ""}


func _vyries() -> Dictionary:
	var cs := _cs()
	var mapa := {}
	if a == "box":
		for c in cs:
			mapa[c["k"]] = "X" if c["rola"] == "X" else "G:" + c["rola"]
		return {"cs": cs, "map": mapa, "box": true}
	if id == "panel":
		for c in cs:
			var b := _zaklad(c["rola"])
			if b in ["L", "L1", "L2", "L3"]:
				mapa[c["k"]] = "I:" + b + "|" + c["ci"]
			elif b == "N" and _info(c["ci"])["rcd"]:
				mapa[c["k"]] = "F:" + c["ci"]
			else:
				mapa[c["k"]] = b
		return {"cs": cs, "map": mapa, "panel": true}
	var T: Array = h.el.svorky(id)
	var cnt := {}
	for c in cs:
		var tt = null
		for t in T:
			if not t.get("iso", false) and h.el._sedi(t, c["rola"]) and cnt.get(t["id"], 0) < int(t.get("cap", 1)):
				tt = t
				break
		if tt == null:
			for t in T:
				if t.get("iso", false) and _zaklad(c["rola"]) in t.get("acc", []):
					tt = t
					break
		if tt != null:
			cnt[tt["id"]] = cnt.get(tt["id"], 0) + 1
			mapa[c["k"]] = tt["id"]
	return {"cs": cs, "map": mapa, "T": T}


# --- obrázok -------------------------------------------------------------------------

## „chránič FI 3f“; kde už značka prístroja hovorí, čo to je („RCBO 3ph“, „FI/LS 3ph“), stačí sama.
func _chranic(znacka: String) -> String:
	return JZ.t("chránič ") + znacka if znacka.begins_with("FI ") else znacka


func _t(x: float, y: float, txt: String, vel: float, farba: String, f: Font = F8, zarov := "middle") -> void:
	_texty.append([Vector2(x, y), JZ.t(txt), vel, Color.html(farba), f, zarov])


func _f(v: float) -> String:
	return str(snappedf(v, 0.01))


func _fit(t: String, fs: float, mw: float, mn: float) -> Array:
	var f := fs
	while f > mn and t.length() * f * 0.56 > mw:
		f -= 0.5
	if t.length() * f * 0.56 > mw:
		var n: int = max(3, int(mw / (f * 0.56)) - 1)
		t = t.substr(0, n) + "…"
	return [t, f]


func _svg() -> String:
	_texty = []
	var V := _vyries()
	var cs: Array = V["cs"]
	var cabs: Array = []
	for c in cs:
		if not c["w"] in cabs:
			cabs.append(c["w"])
	var W := 820.0
	var targets: Array = []
	if V.has("box"):
		var g: Array = []
		for c in cs:
			if not V["map"][c["k"]] in g:
				g.append(V["map"][c["k"]])
		var SH := {"L": JZ.t("fáza L"), "N": JZ.t("nulák N"), "PE": JZ.t("ochranný PE"), "Lsw": JZ.t("spínaná L↑"), "T1": JZ.t("prepínací 1"), "T2": JZ.t("prepínací 2"), "L1": JZ.t("fáza L1"), "L2": JZ.t("fáza L2"), "L3": JZ.t("fáza L3")}
		for k in g:
			targets.append({"k": k, "lab": JZ.t("izolácia") if k == "X" else str(SH.get(_zaklad(k.substr(2)), k.substr(2))) + _cislo_vetvy(k.substr(2)), "cls": "x" if k == "X" else _cls(k.substr(2))})
	elif V.has("panel"):
		var g2: Array = []
		for c in cs:
			if not V["map"][c["k"]] in g2:
				g2.append(V["map"][c["k"]])
		for k in g2:
			if k.begins_with("I:"):
				var cast: Array = k.substr(2).split("|")
				var I := _info(cast[1])
				targets.append({"k": k, "l1": _chranic(I["lab"]) if I["rcd"] else JZ.t("istič ") + I["lab"], "l2": JZ.t("svorka %d") % {"L": 2, "L1": 2, "L2": 4, "L3": 6}.get(cast[0], 2), "sub": I["nm"] + ((JZ.t(" · poz. %d") % (int(I["md"]["slot"]) + 1)) if I["md"] != null else ""), "cls": ""})
			elif k.begins_with("F:"):
				var I2 := _info(k.substr(2))
				targets.append({"k": k, "l1": _chranic(I2["lab"]), "l2": JZ.t("spodná svorka N"), "sub": I2["nm"], "cls": "n"})
			else:
				targets.append({"k": k, "l1": JZ.t("nulová lišta") if k == "N" else (JZ.t("ochranná lišta") if k == "PE" else k), "l2": k if k in ["N", "PE"] else "", "cls": _cls(k)})
	else:
		for t in V["T"]:
			if cs.any(func(c): return V["map"].get(c["k"]) == t["id"]):
				targets.append({"k": t["id"], "lab": JZ.t(str(t["n"])) + ((" · " + str(t["d"])) if str(t.get("d", "")) != "" else ""), "cls": _cls(str(t.get("acc", [""])[0]) if t.get("acc", []).size() else "")})
	if V.has("box") or V.has("panel"):
		var mean := func(k: String) -> float:
			var q: Array = cs.filter(func(c): return V["map"][c["k"]] == k)
			if q.is_empty():
				return 99.0
			var s := 0.0
			for c in q:
				s += cabs.find(c["w"]) + c["idx"] * 0.01
			return s / q.size()
		targets.sort_custom(func(x, y):
			var xa := 1 if x["k"] == "X" else 0
			var ya := 1 if y["k"] == "X" else 0
			if xa != ya:
				return xa < ya
			return mean.call(x["k"]) < mean.call(y["k"]))
	var nT := targets.size()
	var stag := nT > 6
	var tw: float = (W - 40) / max(1, nT)
	var RH := 62.0 if stag else 0.0
	var TY := 66.0
	_vyska = 430.0 + RH
	var o := '<svg xmlns="http://www.w3.org/2000/svg" width="820" height="%s" viewBox="0 0 820 %s">' % [_f(_vyska), _f(_vyska)]
	o += '<rect x="0" y="0" width="820" height="%s" rx="12" fill="#ffffff" stroke="#ddd6c8"/>' % _f(_vyska)
	o += '<rect x="14" y="20" width="%s" height="%s" rx="14" fill="#eef1f4" stroke="#c9d0d8"/>' % [_f(W - 28), _f(112 + RH)]
	_t(26, 40, JZ.t("Krabica – svorky WAGO") if V.has("box") else (JZ.t("Rozvádzač") if V.has("panel") else h.nazov(id) + JZ.t(" – svorky prístroja")), 14, "#3a4048", F8, "start")
	var pos := {}
	var oT := ""
	for i in nT:
		var t: Dictionary = targets[i]
		var x0c := 20 + tw * i + tw / 2
		var ty := TY + (RH if (stag and i % 2 == 1) else 0.0)
		var fc := "#dfe9fb" if t["cls"] == "n" else ("#e2f3e2" if t["cls"] == "pe" else ("#eeeeee" if t["cls"] == "x" else "#fbe7d0"))
		# (krajné rámčeky sa posúvajú dovnútra: ani potom sa nesmú dotknúť susedných)
		var bw: float = min(178.0, min(2 * tw - 26, (2.5 * tw - 6) / 1.5) if stag else (tw - 14))
		var x: float = clamp(x0c, 18 + bw / 2, W - 18 - bw / 2)
		var mw := bw - 10
		var l1: String = str(t.get("l1", t.get("lab", "")))
		pos[t["k"]] = Vector2(x, ty + 38)
		oT += '<rect x="%s" y="%s" width="%s" height="52" rx="9" fill="%s" stroke="#8a8f96"/>' % [_f(x - bw / 2), _f(ty - 14), _f(bw), fc]
		if V.has("box") and t["k"] != "X":
			_t(x, ty + 1, "WAGO", 10, "#6a6f76", F4)
			var r1 := _fit(l1, 13, mw, 9)
			_t(x, ty + 19, r1[0], r1[1], "#15171a")
		elif t.has("l2"):
			var r2 := _fit(l1, 12.5, mw, 8.5)
			var r3 := _fit(str(t["l2"]), 12, mw, 8.5)
			_t(x, ty + 2, r2[0], r2[1], "#15171a")
			_t(x, ty + 17, r3[0], r3[1], "#7a3d12")
			if str(t.get("sub", "")) != "":
				var r4 := _fit(str(t["sub"]), 9.5, mw, 8)
				_t(x, ty + 31, r4[0], r4[1], "#4a5058", F4)
		else:
			var r5 := _fit(l1, 13, mw, 9)
			_t(x, ty + 16, r5[0], r5[1], "#15171a")
	# káble a žily
	for ci in cabs.size():
		var w: String = cabs[ci]
		var cc: Array = cs.filter(func(c): return c["w"] == w)
		var cx: float = 20 + ((W - 40) / cabs.size()) * (ci + 0.5)
		var by := 360 + RH
		o += '<rect x="%s" y="%s" width="48" height="40" rx="8" fill="#e9e6df" stroke="#9a968c"/>' % [_f(cx - 24), _f(by)]
		_t(cx, by + 64, cc[0]["fs"], 13, "#1d7a4a")
		var kab: String = cc[0]["kabel"]
		var lab := (JZ.t("%d žily") if cc.size() >= 2 and cc.size() <= 4 else JZ.t("%d žíl")) % cc.size()
		if kab.length() >= 3 and kab.substr(0, 1) == "c":
			# c15 = 1,5 mm², c25 = 2,5 mm², c525 = päť žíl 2,5 mm²: prierez sú posledné dve číslice
			var cis := kab.trim_prefix("c").trim_suffix("o")
			lab = "%d×%s,%s%s" % [cc.size(), cis.substr(cis.length() - 2, 1), cis.right(1), "-O" if kab.ends_with("o") else ""]
		_t(cx, by + 25, lab, 11, "#444444")
		for j in cc.size():
			var c: Dictionary = cc[j]
			var x0: float = cx + (j - (cc.size() - 1) / 2.0) * 14
			var tk = V["map"].get(c["k"])
			var P0 = pos.get(tk)
			var tx: float = (P0.x + (j - (cc.size() - 1) / 2.0) * 6) if P0 != null else x0
			var ty2: float = P0.y if P0 != null else TY + 38
			var d := "M%s %s C %s %s, %s %s, %s %s" % [_f(x0), _f(by), _f(x0), _f(by - 110), _f(tx), _f(ty2 + 120), _f(tx), _f(ty2)]
			o += '<path d="%s" fill="none" stroke="#333333" stroke-width="7.5" stroke-linecap="round" opacity="0.25"/>' % d
			if c["farba"] == "zelenožltá":
				o += '<path d="%s" fill="none" stroke="#2fa84a" stroke-width="5.5" stroke-linecap="round"/><path d="%s" fill="none" stroke="#f1d220" stroke-width="5.5" stroke-dasharray="7 7"/>' % [d, d]
			else:
				o += '<path d="%s" fill="none" stroke="%s" stroke-width="5.5" stroke-linecap="round"/>' % [d, SCOL.get(c["farba"], "#888888")]
			o += '<circle cx="%s" cy="%s" r="4" fill="#c58a3a"/>' % [_f(tx), _f(ty2)]
	return o + oT + "</svg>"


# --- text ----------------------------------------------------------------------------

func text_bb() -> String:
	var V := _vyries()
	var cs: Array = V["cs"]
	var out: Array = []
	out.append(_ram(JZ.t(INTRO["box"] if V.has("box") else (INTRO["panel"] if V.has("panel") else str(INTRO.get(a, ""))))) + "\n")
	var videl := {}
	for c in cs:
		var key: String = (V["map"].get(c["k"], "") if V.has("box") else c["rola"]) + "|" + ("" if V.has("box") else c["fs"])
		if videl.has(key):
			continue
		videl[key] = true
		var b := _zaklad(c["rola"])
		var R0: Array = ROLE_TXT.get(b, [b, ""]).map(func(x): return JZ.t(x))
		var grp: Array = cs.filter(func(q): return V["map"].get(q["k"]) == V["map"].get(c["k"])) if V.has("box") else [c]
		var who := ", ".join(grp.map(func(q): return JZ.t("[b]%s[/b] z kábla „%s“") % [JZ.t(q["farba"]), q["fs"]]))
		var kam := ""
		var m: String = str(V["map"].get(c["k"], ""))
		if V.has("box"):
			kam = JZ.t("zaizoluj") if b == "X" else JZ.t("spoj do jednej WAGO svorky")
		elif V.has("panel"):
			if m.begins_with("I:"):
				var cast: Array = m.substr(2).split("|")
				var I := _info(cast[1])
				kam = JZ.t("na svorku %d%s[b]%s[/b]%s pre obvod „%s“ (spodná, výstup)") % [{"L": 2, "L1": 2, "L2": 4, "L3": 6}.get(cast[0], 2), JZ.t(" chrániča s ističom ") if I["rcd"] else JZ.t(" ističa "), I["lab"], I["pos"], I["nm"]]
			elif m.begins_with("F:"):
				var I2 := _info(m.substr(2))
				kam = JZ.t("na [b]spodnú svorku N chrániča %s[/b]%s – nie na nulovú lištu! Chránič porovnáva prúd, ktorý odchádza fázou, s prúdom, ktorý sa vracia nulákom. Keby nulák šiel priamo na lištu, chránič by nefungoval. Horná svorka N chrániča sa prepojí s nulovou lištou") % [I2["lab"], I2["pos"]]
			elif m == "N":
				kam = JZ.t("na nulovú lištu N") + ((JZ.t(" (obvod „%s“ nejde cez chránič)") % _info(c["ci"])["nm"]) if c["ci"] != "" else "")
			else:
				kam = JZ.t("na ochrannú lištu PE")
		else:
			if b == "X":
				kam = JZ.t("zaizoluj (nikam ju nepripájaj)")
			else:
				var nm := "?"
				for t in V["T"]:
					if t["id"] == m:
						nm = str(t["n"])
						if t.get("iso", false):
							nm = ""
				kam = JZ.t("na svorku ") + nm
				if nm == "":
					# siréna a motor: nulák je v kábli, ale prístroj ho nepotrebuje
					kam = JZ.t("zaizoluj (nikam ju nepripájaj)")
					R0 = [R0[0], JZ.t("Tento prístroj nulák nepotrebuje, prúd sa vracia medzi troma fázami.")]
		var farba: String = {"n": "#2f6fd6", "pe": "#2fa84a", "x": "#999999"}.get(_cls(c["rola"]), "#e0a83a")
		out.append("[color=%s]▌[/color] [b]%s%s:[/b] %s → %s. %s\n" % [farba, R0[0], _cislo_vetvy(c["rola"]), who, kam, R0[1]])
	var bs: Array = cs.map(func(c): return _zaklad(c["rola"]))
	var druhy: Array = h.k["mounts"].map(func(m): return m["acc"])
	if "Lsw" in bs and "pir" in druhy:
		out.append("\n" + _ram(JZ.t("[b]Ako to celé funguje:[/b] prívodná fáza z ističa ide na svorku L snímača a je tam stále. Keď sa niekto pohne, relé v snímači ju na chvíľu prepojí na svorku L' a svietidlá sa rozsvietia. Nulák ide do svietidiel priamo, nespína sa. Keby si do svietidiel zapojil{a|} prívodnú fázu, svietili by stále.")))
	elif "Lsw" in bs and a in ["tlac", "gong"]:
		out.append("\n" + _ram(JZ.t("[b]Ako to celé funguje:[/b] fáza čaká na svorke L tlačidla. Kým ho držíš, pustí ju čiernou žilou späť do krabice a odtiaľ do gongu. Keď ho pustíš, obvod sa preruší a gong zahrá druhý tón.")))
	elif "Lsw" in bs:
		out.append("\n" + _ram(JZ.t("[b]Ako to celé funguje:[/b] fáza ide z ističa v rozvádzači do krabice, z krabice hnedou žilou do vypínača (svorka L). Keď vypínač zapneš, pustí ju ďalej na vývod ↑ – čierna žila ju vráti do krabice a tam ju spojíš s hnedou, ktorá ide do svietidla. Nulák a ochranný vodič idú zo svietidla priamo cez krabicu do rozvádzača, cez vypínač vôbec nejdú. Preto keď vypínač vypneš, svetlo nemá fázu a zhasne.")))
	elif "T1" in bs or "T2" in bs:
		out.append("\n" + _ram(JZ.t("[b]Ako funguje schodiskové zapojenie:[/b] každý z dvoch vypínačov prepína fázu medzi dve cesty (vodiče 1 a 2). Svetlo svieti, keď sú oba vypínače nastavené na tú istú cestu. Preklopením ktoréhokoľvek z nich cestu prerušíš alebo spojíš – svetlo tak ovládaš z oboch koncov chodby.")))
	elif a == "styk" or "U" in bs:
		out.append("\n" + _ram(JZ.t("[b]Ako funguje stýkač:[/b] motor berie veľký prúd a obyčajné tlačidlo by sa pri ňom opálilo. Zelené tlačidlo preto pustí len malý prúd do cievky. Cievka sa zmení na magnet, pritiahne tri kontakty naraz a tie prepoja prívod 1, 3, 5 s motorom na 2, 4, 6. Keď cievka stratí prúd, pružina kontakty rozpojí a zvon stíchne.")))
	elif "L1" in bs or "L2" in bs or "L3" in bs:
		out.append("\n" + _ram(JZ.t("[b]Prečo tri fázy:[/b] veľké spotrebiče (sporák, motor) potrebujú veľký výkon. Rozdelia si ho na tri fázy, aby jeden vodič nebol preťažený. Medzi dvoma fázami je 400 V.")))
	elif a in ["socket", "ip44"]:
		out.append("\n" + _ram(JZ.t("[b]Ako funguje zásuvka:[/b] fáza a nulák vytvárajú okruh, ktorým tečie prúd do spotrebiča. Ochranný kolík je spojený s kovovým krytom spotrebiča – keď sa vo vnútri niečo pokazí, prúd odtečie ochranným vodičom a istič alebo chránič vypne skôr, než by ťa kopol.")))
	return "".join(out)


func kable_text() -> String:
	var f: Array = []
	for c in _cs():
		if not c["fs"] in f:
			f.append(c["fs"])
	return ", ".join(f)


## Vysvetľujúci odsek v jemnom žltom rámčeku (bunka tabuľky – na rozdiel od [bgcolor] neprekrýva susedné riadky).
func _ram(t: String) -> String:
	return "[table=1][cell bg=#fff6dc padding=10,6,10,6]" + t + "[/cell][/table]"


## Dve spínané fázy z rôznych vypínačov (Lsw@1, Lsw@2) – v schéme ich rozlíš číslom.
func _cislo_vetvy(rola: String) -> String:
	var i := rola.find("@")
	if i < 0:
		return ""
	var x := rola.substr(i + 1)
	return (" " + x) if x.is_valid_int() else ""
