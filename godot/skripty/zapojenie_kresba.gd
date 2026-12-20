extends Control
const JZ := preload("res://skripty/jazyk.gd")
## Zapojenie žíl presne ako v pôvodnej hre (rovnaké súradnice, tvary a postup):
##  • prístroj (zásuvka, vypínač, svietidlo…): svorky hore, káble zdola, kryt so skrutkami,
##  • krabica: WAGO svorky (2/3/5/10 dierok) si pridávaš sám, posúvaš ich a nevyužité mažeš,
##  • rozvádzač: DIN lišta s prístrojmi, fázové lišty, lišty N/PE, bočné žľaby, tácka
##    s novými ističmi a kryt so štyrmi skrutkami.
## Kreslí sa do SVG (pôvodná kresba 360 široká) a texty písmom Barlow.

const E := preload("res://skripty/elektrina.gd")
const PK := preload("res://skripty/panel_kresba.gd")
const F8 := preload("res://pisma/Barlow-ExtraBold.ttf")
const F7 := preload("res://pisma/Barlow-SemiBold.ttf")
const F4 := preload("res://pisma/Barlow-Regular.ttf")
const FC := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")

const RX := 20.0
const SW := 320.0 / 12.0
const MY := 120.0
const BUSY := [0.0, 78.0, 94.0, 110.0]
const CCOL := {"hnedá": "#7a4a24", "modrá": "#2f6fd6", "čierna": "#1c1c1c", "sivá": "#9b9b9b"}

var h
var id := ""
var a := ""            # druh prístroja
var S := 1.35
var anim = null        # {t, dur, krok, koniec}
var otvorenie := 0.0   # 0 = kryt na mieste, 1 = kryt dole
var uhly := {}         # skrutka -> uhol
var sd = null          # skrutkovač (pôvodné súradnice)
var tah = null         # ťahaná žila {k, pos}
var sel_w = null       # rozvádzač: vybraná žila na uloženie do žľabu
var wdrag = null       # krabica: posúvaná WAGO {w, dx, dy, x0, y0}
var jdrag = null       # rozvádzač: vstup ističa na fázovú lištu {m, p, pos, start}
var mdrag = null       # rozvádzač: prístroj z tácky / posun {m?, item?, t, pos}
var _pk
var _texty: Array = []
var _tex: Texture2D
var zk := 1.0            # priblíženie (koliesko myši), 1–3
var zo := Vector2.ZERO    # posun priblíženého výrezu (pôvodné súradnice)
var _pan = null
var _kryt_dy := 0.0       # posun krytu pri jeho snímaní (texty na kryte idú s ním)
var _kryt_a := 1.0
var _v_kryte := false
signal zmena


func nastav(hra, zariadenie: String) -> void:
	h = hra
	id = zariadenie
	a = h.el.pristroj(id)
	otvorenie = 1.0 if h.el.kryt(id)["st"] == "off" else 0.0
	_pk = PK.new()
	_pk.h = h
	S = 1.05 if id == "panel" else 1.35
	custom_minimum_size = _vb() * S
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _exit_tree() -> void:
	if _pk:
		_pk.free()


func _vb() -> Vector2:
	return Vector2(360, 720) if id == "panel" else Vector2(360, 560)


func prepocitaj() -> void:
	queue_redraw()


# --- stav pre obrazovku -------------------------------------------------------------

func kryt_stav() -> String:
	return h.el.kryt(id)["st"]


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
		var druhy: String = cast[1] if cast[0] == id else cast[0]
		c["fs"] = _kratky(druhy)
	return out


func _kratky(d: String) -> String:
	if d == "panel":
		return JZ.t("Rozvádzač")
	for m in h.k.get("mounts", []):
		if m["id"] == d:
			return str(m.get("sn", m.get("n", d)))
	return h.nazov(d)


func _ws(cs: Array) -> Array:
	var ws: Array = []
	for c in cs:
		if not c["w"] in ws:
			ws.append(c["w"])
	return ws


func vsetky_odizolovane() -> bool:
	for w in _ws(_cs()):
		if not h.el.odizolovany(id, w):
			return false
	return true


func odizoluj() -> void:
	for w in _ws(_cs()):
		h.odiz[id + "@" + w] = true
	if h.zv:
		h.zv.hraj("izolacia", -6.0)
	zmena.emit()
	queue_redraw()


func _rt() -> Dictionary:
	if not h.rt.has(id):
		h.rt[id] = {}
	return h.rt[id]


func _edit() -> bool:
	return kryt_stav() == "off" and anim == null


## Text kroku (pod nadpisom) – rovnaké vety ako v pôvodnej hre.
func krok_text() -> String:
	var c: Dictionary = h.el.kryt(id)
	var cs := _cs()
	var p: Dictionary = h.el.tp(id)
	var un := false
	for w in _ws(cs):
		if not h.el.odizolovany(id, w):
			un = true
	var left := 0
	var ls := 0
	for q in cs:
		if h.el.odizolovany(id, q["w"]) and not p.has(q["k"]):
			left += 1
		if id == "panel" and p.has(q["k"]) and not _rt().has(q["k"]):
			ls += 1
	var vsetko: bool = h.el.vsetko_zapojene(id)
	var nazov_kr := JZ.t("veko krabice") if a == "box" else "kryt"
	if c["st"] == "on" and not vsetko:
		return JZ.t("Najprv odskrutkuj %s: klikni na skrutky.") % nazov_kr if a == "box" else JZ.t("Najprv odskrutkuj kryt: klikni na každú skrutku.")
	if c["st"] == "on":
		return (JZ.t("Veko je priskrutkované. Hotovo.") if a == "box" else JZ.t("Kryt je priskrutkovaný. Hotovo."))
	if c["st"] == "loose":
		return (JZ.t("Veko je nasadené. Klikni na skrutky a dotiahni ich.") if a == "box" else JZ.t("Kryt je nasadený. Klikni na skrutky a dotiahni ich."))
	if anim != null:
		return "…"
	if id == "panel":
		var tray := _tray()
		if not tray.is_empty() and h.el.osadene() < h.el.treba_osadit():
			return JZ.t("Potiahni nový prístroj z tácky na voľné miesto DIN lišty. Kam ho dáš, je na tebe.")
		for m in h.mods:
			if m["t"] != "main" and m.get("inv", false) and int(m["in"].min()) == 0:
				return JZ.t("Prepoj vstup ističa na fázu: potiahni z jeho hornej svorky na hrebeň L1, L2 alebo L3. Ktorú fázu zvolíš, je na tebe.")
			if m.get("inv", false) and m["t"] in ["rcbo", "rcbo3"] and not m.get("nin", false):
				return JZ.t("Chránič musí mať pripojený aj nulák: klikni na jeho hornú modrú svorku N – prepojí sa s nulovou lištou.")
		if sel_w != null:
			return JZ.t("Teraz klikni na ľavý alebo pravý žľab – tam žilu uložíš.")
		if un:
			return JZ.t("Odizoluj káble: zlož plášť a obnaž konce žíl.")
		if left:
			return JZ.t("Pretiahni žily: fázu na svorku 2 ističa (spodná, výstup), modrú na lištu N (pri chrániči na jeho spodnú svorku N), zelenožltú na PE. Zostáva: %d.") % left
		if ls:
			return JZ.t("Ulož žily do žľabu: klikni na oranžovú žilu a potom na ľavý alebo pravý žľab. Zostáva: %d.") % ls
		return JZ.t("Všetko je zapojené. Žily môžeš kedykoľvek preložiť. Nasaď kryt a priskrutkuj ho.")
	if a == "box":
		if un:
			return JZ.t("Odizoluj káble: zlož plášť a obnaž konce žíl.")
		if h.el.box_wago(id).is_empty():
			return JZ.t("Pridaj WAGO svorky – vyber si, koľko dierok majú mať.")
		if left:
			return JZ.t("Zasuň žily do dierok WAGO. Do jednej svorky patria vždy rovnaké vodiče. Nevyužitú žilu zaizoluj. Zostáva: %d.") % left
		return JZ.t("Všetko je zapojené. Nasaď veko a priskrutkuj ho.")
	if un:
		return JZ.t("Odizoluj káble: zlož plášť a obnaž konce žíl.")
	if left:
		return JZ.t("Pretiahni žily na svorky. Zostáva: %d.") % left
	return JZ.t("Všetko je zapojené. Nasaď kryt a priskrutkuj ho.")


# --- kryt a skrutky -------------------------------------------------------------------

func _process(dt: float) -> void:
	if anim == null:
		if sd != null:
			queue_redraw()
		return
	anim["t"] += dt
	var k: float = min(1.0, anim["t"] / anim["dur"])
	anim["krok"].call(k)
	queue_redraw()
	if k >= 1.0:
		var x = anim
		anim = null
		x["koniec"].call()
		queue_redraw()


func _spusti(dur: float, krok: Callable, koniec: Callable) -> void:
	anim = {"t": 0.0, "dur": dur, "krok": krok, "koniec": koniec}


static func _ease(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func nasad_kryt() -> void:
	var c: Dictionary = h.el.kryt(id)
	if c["st"] != "off" or anim != null:
		return
	sel_w = null
	if h.zv:
		h.zv.hraj("kryt", -6.0)
	_spusti(0.5, func(k): otvorenie = 1.0 - _ease(k), func():
		c["st"] = "loose"
		for i in c["s"].size():
			c["s"][i] = 3
			uhly[i] = 0.0
		zmena.emit())


func _bg_h() -> float:
	if id == "panel":
		return 300.0
	if a == "box":
		return 260.0
	return _lay()["bgH"]


func _skrutky() -> Array:
	var bh := _bg_h()
	if h.el.kryt(id)["s"].size() == 4:
		return [Vector2(30, 44), Vector2(330, 44), Vector2(30, bh - 4), Vector2(330, bh - 4)]
	return [Vector2(96, 20 + bh / 2), Vector2(264, 20 + bh / 2)]


func _toc_skrutku(i: int) -> void:
	var c: Dictionary = h.el.kryt(id)
	var von: bool = c["st"] == "on"
	sd = _skrutky()[i]
	if h.zv:
		h.zv.hraj("skrutka", -8.0, 1.0 if von else 0.92)
	c["s"][i] = 1
	_spusti(0.6, func(k): uhly[i] = (-k if von else k) * 720.0, func():
		sd = null
		if von:
			c["s"][i] = 0
			if c["s"].all(func(v): return v == 0):
				if h.zv:
					h.zv.hraj("kryt", -6.0, 1.1)
				_spusti(0.5, func(k): otvorenie = _ease(k), func():
					c["st"] = "off"
					zmena.emit())
		else:
			c["s"][i] = 2
			uhly[i] = 0.0
			if c["s"].all(func(v): return v == 2):
				c["st"] = "on"
				h.ui.oznam(JZ.t("Kryt je priskrutkovaný.") if a != "box" else JZ.t("Veko je priskrutkované."))
				if h.zv:
					h.zv.hraj("pip", -10.0, 1.3)
		zmena.emit())


# --- SVG pomocníci ----------------------------------------------------------------------

func _t(x: float, y: float, txt: String, vel: float, farba: String, f: Font = F8, zarov := "middle", maxw := -1.0) -> void:
	txt = JZ.t(txt)
	var c := Color.html(farba)
	if _v_kryte:
		c.a *= _kryt_a
	_texty.append([Vector2(x, y + (_kryt_dy if _v_kryte else 0.0)), txt, vel, c, f, zarov, _v_kryte, maxw])


func _f(v: float) -> String:
	return str(snappedf(v, 0.01))


func _rect(x: float, y: float, w: float, hh: float, rx: float, fill: String, stroke := "", sw := 1.0, extra := "") -> String:
	return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s"%s%s/>' % [_f(x), _f(y), _f(w), _f(hh), _f(rx), fill, (' stroke="%s" stroke-width="%s"' % [stroke, _f(sw)]) if stroke != "" else "", extra]


func _kruh(x: float, y: float, r: float, fill: String, stroke := "", sw := 1.0, extra := "") -> String:
	return '<circle cx="%s" cy="%s" r="%s" fill="%s"%s%s/>' % [_f(x), _f(y), _f(r), fill, (' stroke="%s" stroke-width="%s"' % [stroke, _f(sw)]) if stroke != "" else "", extra]


func _cesta(d: String, stroke: String, w: float, extra := "") -> String:
	return '<path d="%s" stroke="%s" stroke-width="%s" fill="none" stroke-linecap="round" stroke-linejoin="round"%s/>' % [d, stroke, _f(w), extra]


func _zila(d: String, farba: String, w := 7.0) -> String:
	# oblý vodič: tmavý okraj, farba izolácie, lesk zhora zľava
	var o := _cesta(d, "#000000", w + 2.2, ' stroke-opacity="0.5"')
	if farba == "zelenožltá":
		o += _cesta(d, "#2fa84a", w) + '<path d="%s" stroke="#f1d220" stroke-width="%s" fill="none" stroke-dasharray="9 9" stroke-linejoin="round"/>' % [d, _f(w)]
	else:
		o += _cesta(d, CCOL.get(farba, "#888888"), w)
	return o + _cesta(d, "#ffffff", w * 0.3, ' stroke-opacity="0.3" transform="translate(-1.1 -0.7)"')


func _pe_vypln(x: float, y: float, w: float, hh: float, rx: float) -> String:
	# zelenožlté šikmé pruhy (náhrada vzoru z pôvodnej hry)
	return _rect(x, y, w, hh, rx, "#2fa84a") + PK.pruhy_pe(x + 2, y + 1, w - 4, hh - 2)


func _hex(c: int) -> String:
	return "#%06x" % c




## Mäkký tieň pod plochým dielom (dve vrstvy – rozmazaný okraj).
func _tien(x: float, y: float, w: float, hh: float, rx: float, sila := 1.0) -> String:
	return _rect(x - 2, y + 3, w + 4, hh + 5, rx + 3, "#000000", "", 1, ' fill-opacity="%s"' % _f(0.12 * sila)) + _rect(x, y + 2, w, hh + 2, rx, "#000000", "", 1, ' fill-opacity="%s"' % _f(0.16 * sila))


## Hlava skrutky: kovová s krížovou drážkou (uhol pootočenia v stupňoch).
func _skrutka(x: float, y: float, r: float, uhol: float) -> String:
	var o := _kruh(x, y + 1.2, r + 0.6, "#000000", "", 1, ' fill-opacity="0.3"') + _kruh(x, y, r, "url(#gKov)", "#5a6168", 1)
	var d := r * 0.62
	var t := maxf(1.6, r * 0.24)
	o += '<g transform="rotate(%s %s %s)">' % [_f(uhol), _f(x), _f(y)]
	o += _rect(x - d, y - t / 2, d * 2, t, t * 0.3, "#3d4349") + _rect(x - t / 2, y - d, t, d * 2, t * 0.3, "#3d4349")
	o += _rect(x - d, y + t / 2 - 0.6, d * 2, 0.8, 0, "#ffffff", "", 1, ' fill-opacity="0.35"') + "</g>"
	return o


## Kábel v plášti: farba plášťa, valcový lesk a odrezaný koniec hore.
func _plast(x: float, top: float, spodok: float, farba: String) -> String:
	var o := _rect(x - 15, top, 30, spodok - top, 8, farba, "#00000080", 1) + _rect(x - 15, top, 30, spodok - top, 8, "url(#gTuba)")
	o += '<ellipse cx="%s" cy="%s" rx="14.2" ry="4.2" fill="%s" stroke="#00000059" stroke-width="1"/>' % [_f(x), _f(top + 3.5), farba]
	o += '<ellipse cx="%s" cy="%s" rx="10.5" ry="2.6" fill="#000000" fill-opacity="0.28"/>' % [_f(x), _f(top + 3.8)]
	return o


## Odizolovaný medený koniec žily (od ey po tip) a gulička, za ktorú sa žila ťahá.
func _med(ex: float, ey: float, tip: float, r: float) -> String:
	var o := '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#7a4518" stroke-width="5.4" stroke-linecap="round"/>' % [_f(ex), _f(tip), _f(ex), _f(ey)]
	o += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#d68f4c" stroke-width="3.8" stroke-linecap="round"/>' % [_f(ex), _f(tip), _f(ex), _f(ey)]
	o += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#ffd3a6" stroke-width="1.2" stroke-linecap="round"/>' % [_f(ex - 0.8), _f(tip), _f(ex - 0.8), _f(ey)]
	return o + _kruh(ex, ey, r, "url(#gMed)", "#6e3f15", 1)


func _skrutkovac(x: float, y: float) -> String:
	var ph := fmod(Time.get_ticks_msec() / 60.0, 15.0)
	var g := '<g transform="rotate(-32 %s %s)">' % [_f(x), _f(y)]
	g += _rect(x - 2.6, y + 6, 5.2, 74, 0, "#c3c9ce") + _rect(x - 3.2, y, 6.4, 9, 0, "#8d959c") + _rect(x - 13, y + 78, 26, 82, 10, "#f1d220", "#15171a", 1.5)
	for i in 5:
		var yy := y + 82 + fmod(i * 15 + ph, 75.0)
		g += _rect(x - 13, yy, 26, 5, 0, "#c8372d", "", 1, ' fill-opacity="0.9"')
	g += _rect(x - 13, y + 78, 26, 82, 10, "none", "#15171a", 1.5)
	return g + "</g>"


func _kryt_svg(bh: float) -> String:
	var y0 := 20.0
	var s := ""
	_v_kryte = true
	if id == "panel":
		s = _tien(6, y0, 348, bh, 10, 1.4) + _rect(6, y0, 348, bh, 10, "url(#gKryt)", "#6d7277", 2) + _rect(7.5, y0 + 1.5, 345, bh - 3, 9, "none", "#ffffff", 1.4, ' stroke-opacity="0.4"')
		s += _rect(18, y0 + 13, 324, bh - 24, 6, "none", "#ffffff", 1, ' stroke-opacity="0.35"') + _rect(18, y0 + 12, 324, bh - 24, 6, "none", "#7f858b", 1)
		s += '<path d="M180 %sl22 38h-44z" fill="#f1d220" stroke="#15171a" stroke-width="2"/><path d="M182 %sl-8 14h7l-4 11 11-16h-7z" fill="#15171a"/>' % [_f(y0 + 28), _f(y0 + 38)]
		_t(180, y0 + bh - 22, JZ.t("ROZVÁDZAČ RS1 · 230/400 V"), 16, "#3b3f45", FC)
		s += _rect(320, y0 + bh / 2 - 20, 10, 40, 4, "#5f646a")
	elif a == "box":
		# veko: plast s leskom na hrane, okrúhla drážka (svetlá a tmavá hrana)
		s = _tien(30, y0, 300, bh, 40, 1.4) + _rect(30, y0, 300, bh, 40, "url(#gKryt)", "#5f656b", 2.5)
		s += _rect(31.5, y0 + 1.5, 297, bh - 3, 38.5, "none", "#ffffff", 1.5, ' stroke-opacity="0.35"')
		s += _kruh(180, y0 + bh / 2 + 1.2, bh / 2 - 18, "none", "#ffffff", 2, ' stroke-opacity="0.35"') + _kruh(180, y0 + bh / 2, bh / 2 - 18, "none", "#5d6369", 2.4)
		_t(180, y0 + bh / 2 + 6, JZ.t("KU 68"), 18, "#3b3f45", FC)
	elif a in ["siren", "motor", "stove", "boiler"]:
		var cl: Array = ["#b3352b", "#7a2019", "#ffffff"] if a == "siren" else (["#4f6f8f", "#2c4560", "#ffffff"] if a == "motor" else ["#eceae4", "#9aa0a6", "#3b3f45"])
		s = _tien(40, y0, 280, bh, 12, 1.3) + _rect(40, y0, 280, bh, 12, cl[0], cl[1], 3) + _rect(40, y0, 280, bh, 12, "url(#gLesk)")
		_t(180, y0 + bh / 2 + 6, JZ.t("SVORKOVNICA SPORÁKA") if a == "stove" else (JZ.t("SVORKOVNICA OHRIEVAČA") if a == "boiler" else JZ.t("SVORKOVNICA MOTORA")), 17, cl[2], FC)
	else:
		var ip := a == "ip44"
		var fl := a == "flood"
		s = _tien(70, y0, 220, bh, 18, 1.3) + _rect(70, y0, 220, bh, 18, "#8f969d" if ip else "url(#gBiely)", "#00000050", 2) + _rect(70, y0, 220, bh, 18, "url(#gLesk)")
		var cy := y0 + bh / 2
		if a == "socket" or ip:
			s += _kruh(180, cy + 1.5, 47, "#000000", "", 1, ' fill-opacity="0.18"') + _kruh(180, cy, 46, "#7b8187" if ip else "#e7e3d9") + _kruh(180, cy, 46, "url(#gLesk)")
			s += _kruh(162, cy, 6, "url(#gDiera)") + _kruh(198, cy, 6, "url(#gDiera)") + _rect(176, cy - 50, 8, 14, 2, "url(#gKov)", "#6b7075", 0.6)
			if ip:
				_t(180, y0 + bh - 12, "IP44", 13, "#ffffff", F7)
		elif a == "switch" or a == "sw6":
			s += _rect(150, y0 + 22, 60, bh - 44, 8, "#e2ded3", "#00000026", 1)
			if a == "sw6":
				s += '<path d="M180 %sl9 12h-18zM180 %sl9-12h-18z" fill="#6b7075"/>' % [_f(y0 + 36), _f(y0 + bh - 36)]
		elif a == "fan":
			s += _kruh(180, cy, 52, "#e9e7e1", "#00000026", 1)
			for r in [14, 26, 38, 50]:
				s += _kruh(180, cy, r, "none", "#b9bcc0", 3)
		elif a == "ledp":
			s += _rect(110, y0 + 18, 140, bh - 36, 4, "#fff6dc", "#b9bcc0", 4)
		else:
			s += _kruh(180, cy, 52, "#2b2d31" if fl else "#fff6dc", "#00000026", 1)
	var c: Dictionary = h.el.kryt(id)
	var b := _skrutky()
	for i in b.size():
		var v: int = c["s"][i]
		var sx: float = b[i].x
		var sy: float = b[i].y
		if v == 0:
			# prázdna diera po vyskrutkovanej skrutke
			s += _kruh(sx, sy, 7, "url(#gDiera)", "#ffffff", 1, ' stroke-opacity="0.3"')
		else:
			s += _skrutka(sx, sy, 12.0 if v == 3 else 11.0, 45 + uhly.get(i, 0.0))
	_v_kryte = false
	return s


# --- rozloženie svoriek (prístroj) ----------------------------------------------------

func _lay() -> Dictionary:
	var T: Array = h.el.svorky(id)
	var n := T.size()
	var rows := 2 if n > 6 else 1
	var per := int(ceil(float(n) / rows))
	var tw: float = min(66.0, 336.0 / max(per, 1))
	var pos := {}
	for i in n:
		var r := i / per
		var c := i % per
		var cnt := (n - per * (rows - 1)) if r == rows - 1 else per
		pos[T[i]["id"]] = {"x": 180 + (c - (cnt - 1) / 2.0) * tw, "y": 100.0 + r * 130, "w": tw - 6, "t": T[i]}
	return {"T": T, "pos": pos, "bgH": 300.0 if rows > 1 else 158.0}


func _slot_pt(lay: Dictionary, tid: String, k: String, cs: Array) -> Vector2:
	var P: Dictionary = lay["pos"][tid]
	var ks: Array = cs.filter(func(c): return h.el.tp(id).get(c["k"]) == tid).map(func(c): return c["k"])
	var i := ks.find(k)
	var m: int = max(ks.size(), 1)
	var cap: int = max(int(P["t"].get("cap", 1)), 1)
	return Vector2(P["x"] + (i - (m - 1) / 2.0) * min(13.0, (P["w"] - 10) / cap), P["y"] + 28)


# --- kreslenie ---------------------------------------------------------------------------

func _svg() -> String:
	_texty = []
	var vb := _vb()
	var o := '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="%s %s %s %s">' % [_f(vb.x), _f(vb.y), _f(zo.x), _f(zo.y), _f(vb.x / zk), _f(vb.y / zk)] + PK.DEFS
	if id == "panel":
		o += _svg_panel()
	elif a == "box":
		o += _svg_box()
	else:
		o += _svg_pristroj()
	if sd != null:
		o += _skrutkovac(sd.x, sd.y)
	return o + "</svg>"


func _kabel_stitky(ws: Array, cs: Array) -> String:
	var o := ""
	for i in ws.size():
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var q: Dictionary = cs.filter(func(z): return z["w"] == ws[i])[0]
		var many := ws.size() > 3
		var fs := 10.5 if many else 12.0
		var tw: float = 14 + q["fs"].length() * fs * 0.55
		var yy := 516.0 if (many and i % 2 == 1) else 538.0
		if id == "panel":
			yy = 694.0
			tw = 16 + q["fs"].length() * 6.6
		o += _rect(x - tw / 2, yy, tw, 20, 10, "#1f9d55", "#0e5c30", 1)
		_t(x, yy + 14, q["fs"], fs if id != "panel" else 12.0, "#ffffff", F7)
	return o


func _hrot(ex: float, ey: float, tip: float, velky: bool) -> String:
	return _med(ex, ey, tip, 9.0 if velky else 6.0)


func _svg_pristroj() -> String:
	var lay := _lay()
	var p: Dictionary = h.el.tp(id)
	var cs := _cs()
	var ws := _ws(cs)
	var c: Dictionary = h.el.kryt(id)
	var o := _tien(8, 20, 344, lay["bgH"], 14) + _rect(8, 20, 344, lay["bgH"], 14, "url(#gPodklad)", "#a9a59a", 1.2)
	for tid in lay["pos"]:
		var P: Dictionary = lay["pos"][tid]
		var t: Dictionary = P["t"]
		var used := cs.any(func(q): return p.get(q["k"]) == tid)
		var acc: Array = t.get("acc", [])
		var nn: bool = not t.get("iso", false) and acc.size() == 1 and acc[0] == "N"
		var pe: bool = not t.get("iso", false) and acc.size() == 1 and acc[0] == "PE"
		var x: float = P["x"]
		var y: float = P["y"]
		var w: float = P["w"]
		_t(x, y - 56, str(t.get("d", "")), 10.5, "#555555", F4)
		_t(x, y - 38, str(t["n"]), 18, "#5f9bff" if nn else ("#5fd17a" if pe else "#15171a"), FC)
		o += _tien(x - w / 2, y - 30, w, 66, 7, 0.8)
		if pe:
			o += _pe_vypln(x - w / 2, y - 30, w, 66, 7) + _rect(x - w / 2, y - 30, w, 66, 7, "none", "#00000059", 1)
		else:
			o += _rect(x - w / 2, y - 30, w, 66, 7, "#2b2d31" if t.get("iso", false) else ("#2f6fd6" if nn else "url(#gBiely)"), "#00000059", 1)
		o += _rect(x - w / 2, y - 30, w, 66, 7, "url(#gLesk)")
		if not t.get("iso", false):
			# skrutka svorky (pootočená, keď je žila zovretá) a mosadzná objímka pod ňou
			o += _rect(x - 10, y - 20, 20, 24, 3, "#000000", "", 1, ' fill-opacity="0.22"')
			o += _skrutka(x, y - 8, 9, 45 if used else 0)
		else:
			o += _rect(x - w / 2 + 6, y - 16, w - 12, 14, 3, "#000000", "", 1, ' fill-opacity="0.5"')
		# otvor pre žilu
		o += _rect(x - w / 2 + 4, y + 20, w - 8, 14, 3, "url(#gDiera)", "", 1, ' fill-opacity="0.55"')
	var top0 := 470.0
	for i in ws.size():
		var w: String = ws[i]
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var s: bool = h.el.odizolovany(id, w)
		var cc: Array = cs.filter(func(q): return q["w"] == w)
		var top := top0 if s else 400.0
		o += _plast(x, top, 560, _hex(int(h.IT[cc[0]["kabel"]].get("col", 0xd9d8d0))))
		if not s:
			continue
		for j in cc.size():
			var q: Dictionary = cc[j]
			var sx: float = x + (j - (q["n"] - 1) / 2.0) * 6
			var ex: float
			var ey: float
			var drag: bool = tah != null and tah["k"] == q["k"]
			if drag:
				ex = tah["pos"].x
				ey = tah["pos"].y
			elif p.has(q["k"]) and lay["pos"].has(p[q["k"]]):
				var z := _slot_pt(lay, p[q["k"]], q["k"], cs)
				ex = z.x
				ey = z.y
			else:
				ex = x + (j - (q["n"] - 1) / 2.0) * 22
				ey = 392
			var d := "M%s %s C%s %s %s %s %s %s" % [_f(sx), _f(top0), _f(sx), _f(top0 - 60), _f(ex), _f(ey + 70), _f(ex), _f(ey + 12)]
			o += _zila(d, q["farba"]) + _hrot(ex, ey, ey + 12, drag)
	o += _kabel_stitky(ws, cs)
	if otvorenie < 1.0:
		_kryt_dy = -otvorenie * (lay["bgH"] + 80)
		_kryt_a = 1 - otvorenie * 0.6
		o += '<g transform="translate(0 %s)" opacity="%s">' % [_f(-otvorenie * (lay["bgH"] + 80)), _f(1 - otvorenie * 0.6)] + _kryt_svg(lay["bgH"]) + "</g>"
	return o


# --- krabica s WAGO -------------------------------------------------------------------------

func _wago_svg(n: int, x: float, y: float, used: Array) -> String:
	var wd := 16.0 + n * 14
	# priesvitné telo (vidno cez neho meď zasunutých žíl), oranžové páčky
	var s := _tien(x, y, wd, 54, 7) + _rect(x, y, wd, 54, 7, "url(#gWago)", "#5f646a", 1.5)
	s += _rect(x + 3, y + 28, wd - 6, 22, 4, "#b8c0c8", "#ffffff", 0.8, ' fill-opacity="0.75"')
	for k in n:
		var hx := x + 8 + (k + 0.5) * 14
		var u: bool = k < used.size() and used[k]
		if u:
			s += _rect(hx - 1.6, y + 32, 3.2, 16, 1, "#d68f4c", "", 1, ' fill-opacity="0.85"')
		s += _rect(hx - 5, y + 12 if u else y + 3, 10, 12 if u else 18, 2, "url(#gPaka)", "#9a4f08", 1)
		s += _rect(hx - 4, y + 13 if u else y + 4, 8, 2, 1, "#ffffff", "", 1, ' fill-opacity="0.45"')
		s += _kruh(hx, y + 38, 4.6, "url(#gDiera)", "#ffffff99", 0.8)
	# nápis nad svorkou: žily vchádzajú do dierok zdola, pod svorkou by ho prečiarkli
	_t(x + wd / 2, y - 3, JZ.t("WAGO %d") % n, 7.5, "#d8dce0", F7)
	return s


static func wg_lab(n: int) -> String:
	return JZ.t("2 dierky") if n == 2 else (JZ.t("3 dierky") if n == 3 else JZ.t("%d dierok") % n)


func _svg_box() -> String:
	var p: Dictionary = h.el.tp(id)
	var cs := _cs()
	var ws := _ws(cs)
	var edit := _edit()
	var lay: Array = h.el.box_layout(id)
	var T: Array = h.el.svorky(id)
	# telo krabice: plastový okraj a tmavšie dno s tieňom pri stenách
	var o := _tien(8, 20, 344, 260, 40, 1.3) + _rect(8, 20, 344, 260, 40, "url(#gSk)", "#50565c", 1.5)
	o += _rect(17, 29, 326, 242, 32, "url(#gDno)") + _rect(17, 29, 326, 242, 32, "none", "#000000", 3, ' stroke-opacity="0.25"')
	o += _rect(8.8, 20.8, 342.4, 258.4, 39, "none", "#ffffff", 1, ' stroke-opacity="0.25"')
	_t(24, 40, JZ.t("Pridaj WAGO svorku – koľko dierok, je na tebe:"), 11, "#ffffff", F7, "start", 258.0)
	for i in E.WG.size():
		var n: int = E.WG[i]
		var x := 24.0 + i * 62
		o += _rect(x, 49, 56, 26, 7, "#000000", "", 1, ' fill-opacity="0.3"')
		o += _rect(x, 48, 56, 26, 7, "#f08a1c" if int(h.get_meta("wago_sel", 2)) == n else "#3b3f45", "#15171a", 1) + _rect(x, 48, 56, 26, 7, "url(#gLesk)")
		_t(x + 28, 65, wg_lab(n), 11, "#ffffff", F7)
	o += _rect(282, 46, 58, 24, 5, "#1d1f22") + _rect(282, 46, 58, 24, 5, "url(#gLesk)")
	_t(311, 40, JZ.t("izolácia"), 9.5, "#ffffff", F4)
	for l in lay:
		var used: Array = []
		for k in int(l["w"]["n"]):
			var hid := "w:%s:%d" % [l["w"]["id"], k]
			used.append(cs.any(func(q): return p.get(q["k"]) == hid))
		o += _wago_svg(int(l["w"]["n"]), l["x"], l["y"], used)
		if edit and not used.has(true):
			o += _kruh(l["x"] + l["wd"] - 2, l["y"] - 2, 8, "#e5483b")
			_t(l["x"] + l["wd"] - 2, l["y"] + 2, "×", 11, "#ffffff")
	if lay.is_empty():
		_t(180, 150, JZ.t("Ešte tu nie je žiadna WAGO svorka."), 13, "#eef0f2", F4)
		_t(180, 170, JZ.t("Pridaj ju tlačidlami hore."), 11, "#dfe2e5", F4)
	var iso_k: Array = cs.filter(func(q): return p.get(q["k"]) == "X").map(func(q): return q["k"])
	for i in ws.size():
		var w: String = ws[i]
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var s: bool = h.el.odizolovany(id, w)
		var cc: Array = cs.filter(func(q): return q["w"] == w)
		var top := 470.0 if s else 400.0
		o += _plast(x, top, 560, _hex(int(h.IT[cc[0]["kabel"]].get("col", 0xd9d8d0))))
		if not s:
			continue
		for j in cc.size():
			var q: Dictionary = cc[j]
			var sx: float = x + (j - (q["n"] - 1) / 2.0) * 6
			var drag: bool = tah != null and tah["k"] == q["k"]
			var ex: float = x + (j - (q["n"] - 1) / 2.0) * 22
			var ey := 392.0
			var tid = p.get(q["k"])
			if drag:
				ex = tah["pos"].x
				ey = tah["pos"].y
			elif tid == "X":
				ex = 296 + iso_k.find(q["k"]) * 26
				ey = 58
			elif tid != null:
				for t in T:
					if t["id"] == tid:
						ex = t["x"]
						ey = t["y"]
			var d := "M%s 470 C%s 410 %s %s %s %s" % [_f(sx), _f(sx), _f(ex), _f(ey + 80), _f(ex), _f(ey + 12)]
			if tid == "X" and not drag:
				# do izolácie hore vpravo vedie žila popri pravej stene krabice – nekríži WAGO svorky ani ich nápisy
				var bok := 347.0 - iso_k.find(q["k"]) * 2.5
				d = "M%s 470 C%s 420 %s 330 %s 290 L%s 78 Q%s 76 %s %s" % [_f(sx), _f(sx), _f(bok), _f(bok), _f(bok), _f(ex), _f(ex), _f(ey + 12)]
			o += _zila(d, q["farba"]) + _med(ex, ey, ey + 12, 8.0 if drag else 4.5)
	o += _kabel_stitky(ws, cs)
	if otvorenie < 1.0:
		_kryt_dy = -otvorenie * 340
		_kryt_a = 1 - otvorenie * 0.6
		o += '<g transform="translate(0 %s)" opacity="%s">' % [_f(-otvorenie * 340), _f(1 - otvorenie * 0.6)] + _kryt_svg(260) + "</g>"
	return o


# --- rozvádzač ----------------------------------------------------------------------------

func _tray() -> Array:
	return h.inv.keys().filter(func(k): return E.I2M.has(k) and int(h.inv[k]) > 0)


func _bar(tid: String) -> Array:
	return [40.0, 172.0, 292.0] if tid == "N" else [188.0, 320.0, 292.0]


## Obsadené dierky lišty: {číslo dierky: žila} – ako barUsed v pôvodnej hre.
func _bar_used(tid: String) -> Dictionary:
	var u := {}
	var p: Dictionary = h.el.tp(id)
	var ks: Array = _cs().filter(func(q): return p.get(q["k"]) == tid).map(func(q): return q["k"])
	ks.sort()
	for k in ks:
		if h.bh.has(k) and not u.has(int(h.bh[k])):
			u[int(h.bh[k])] = k
	for k in ks:
		if not k in u.values():
			var i := 0
			while u.has(i):
				i += 1
			u[i] = k
			h.bh[k] = i
	return u


func _bar_pos(tid: String, k: String, _cs_: Array = []) -> Vector2:
	var b := _bar(tid)
	var u := _bar_used(tid)
	var i := -1
	for j in u:
		if u[j] == k:
			i = j
	if i < 0:
		i = 0
		while u.has(i):
			i += 1
	return Vector2(b[0] + 14 + i * 16, b[2] + 4)


func _term_pt(tid: String) -> Variant:
	if tid.begins_with("o:"):
		var cast: Array = tid.split(":")
		var m = h.el.modul(cast[1])
		if m == null:
			return null
		return Vector2(_pk._mx(m, int(cast[2])), MY + 72)
	if tid.begins_with("n:"):
		var m2 = h.el.modul(tid.substr(2))
		if m2 == null:
			return null
		return Vector2(_pk._nx(m2), MY + 72)
	return null


func _svg_panel() -> String:
	var p: Dictionary = h.el.tp(id)
	var R := _rt()
	var cs := _cs()
	var ws := _ws(cs)
	var edit := _edit()
	_pk._texty = []
	_pk._navrch = ""
	var o: String = _pk.plech()
	o += _pk._supply() + _pk.din()
	var jl := ""
	for m in h.mods:
		if m["t"] == "main":
			continue
		for ph in E.MT[m["t"]]["ph"]:
			var px: float = _pk._mx(m, ph)
			var f: int = int(m["in"][ph])
			if jdrag != null and jdrag["m"] == m and jdrag["p"] == ph:
				jl += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#f1d220" stroke-width="3"/>' % [_f(px), _f(MY + 6), _f(jdrag["pos"].x), _f(jdrag["pos"].y)] + _kruh(jdrag["pos"].x, jdrag["pos"].y, 5, "#f1d220")
			elif f > 0:
				jl += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="%s" stroke-width="3.2"/>' % [_f(px), _f(MY + 6), _f(px), _f(BUSY[f]), PK.PHC[f]]
	o += jl + _pk._bus()
	var obs: Array = h.el.obsadenie()
	for sl in range(4, 12):
		if obs[sl] == null:
			o += _rect(RX + sl * SW + 2, MY + 4, SW - 4, 70, 3, "#ffffff", "#7d838a", 1, ' fill-opacity="0.03" stroke-dasharray="4 4"')
	for m in h.mods:
		if mdrag != null and mdrag.get("m") == m:
			continue
		o += _pk._modul(m, RX + m["slot"] * SW, MY)
	for m in h.mods:
		if m["t"] == "main" or (mdrag != null and mdrag.get("m") == m):
			continue
		for ph in E.MT[m["t"]]["ph"]:
			var px2: float = _pk._mx(m, ph)
			var f2: int = int(m["in"][ph])
			if f2 > 0 and not (jdrag != null and jdrag["m"] == m and jdrag["p"] == ph):
				o += _pk._skr(px2, BUSY[f2], 3.6, 45)
			elif edit and m.get("inv", false) and f2 == 0:
				o += _kruh(px2, MY + 8, 8, "none", "#f1d220", 2, ' stroke-dasharray="3 3"')
	o += _pk._lista("N", 40, 172, 292) + _pk._lista("PE", 188, 320, 292)
	# žľaby
	var vyb := sel_w != null
	var dc := "#6b5f1f" if vyb else "#454a51"
	var zf := dc if vyb else "url(#gZlab)"
	o += _rect(10, 240, 24, 388, 0, zf) + _rect(326, 240, 24, 388, 0, zf) + _rect(10, 242, 340, 16, 0, "#454a51", "", 1, ' fill-opacity="0.9"') + _rect(10, 610, 340, 18, 0, "#454a51")
	o += _rect(10, 242, 340, 16, 0, "url(#gLesk)") + _rect(10, 610, 340, 18, 0, "url(#gLesk)")
	var yy := 266.0
	while yy < 604:
		# hrebeň žľabu: medzery medzi zubami so svetlou hranou
		o += _rect(10, yy, 24, 3, 0, "#22262a") + _rect(326, yy, 24, 3, 0, "#22262a")
		o += _rect(10, yy + 3, 24, 0.9, 0, "#ffffff", "", 1, ' fill-opacity="0.18"') + _rect(326, yy + 3, 24, 0.9, 0, "#ffffff", "", 1, ' fill-opacity="0.18"')
		yy += 16
	if vyb:
		o += _rect(8, 238, 28, 392, 0, "none", "#f1d220", 3, ' stroke-dasharray="8 6"') + _rect(324, 238, 28, 392, 0, "none", "#f1d220", 3, ' stroke-dasharray="8 6"')
		_t(22, 420, "◀", 18, "#f1d220", F7)
		_t(338, 420, "▶", 18, "#f1d220", F7)
	o += _pk._nj()
	for m in h.mods:
		if _isR(m) and edit and m.get("inv", false) and not m.get("nin", false):
			o += _kruh(_pk._nx(m), MY + 8, 8, "none", "#2f6fd6", 2.2, ' stroke-dasharray="3 3"')
	# káble a žily
	var side := {"L": 0, "R": 0}
	var top0 := 650.0
	for i in ws.size():
		var w: String = ws[i]
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var s: bool = h.el.odizolovany(id, w)
		var cc: Array = cs.filter(func(q): return q["w"] == w)
		var top := top0 if s else 600.0
		o += _plast(x, top, 720, _hex(int(h.IT[cc[0]["kabel"]].get("col", 0xd9d8d0))))
		if not s:
			continue
		for j in cc.size():
			var q: Dictionary = cc[j]
			var sx: float = x + (j - (q["n"] - 1) / 2.0) * 6
			var drag: bool = tah != null and tah["k"] == q["k"]
			var tid = p.get(q["k"])
			var bar: bool = tid in ["N", "PE"]
			var ex: float = x + (j - (q["n"] - 1) / 2.0) * 22
			var ey := 400.0
			if drag:
				ex = tah["pos"].x
				ey = tah["pos"].y
			elif tid != null:
				if bar:
					var bp := _bar_pos(tid, q["k"], cs)
					ex = bp.x
					ey = bp.y
				else:
					var tp2 = _term_pt(tid)
					if tp2 != null:
						ex = tp2.x
						ey = tp2.y
			var routed: bool = tid != null and not drag and R.has(q["k"])
			var tip := ey + 12
			var d: String
			if routed:
				var sd2: String = R[q["k"]]
				var oo: float = (side[sd2] % 9) * 2.4 - 9.6
				side[sd2] += 1
				var dx := (22 + oo) if sd2 == "L" else (338 + oo)
				var by := 619 + oo * 0.5
				var chy := 250 + oo * 0.6
				tip = (ey - 12) if bar else (ey + 12)
				d = "M%s %s L%s %s L%s %s L%s %s L%s %s L%s %s" % [_f(sx), _f(top0), _f(sx), _f(by), _f(dx), _f(by), _f(dx), _f(chy), _f(ex), _f(chy), _f(ex), _f(tip)]
			else:
				d = "M%s %s C%s %s %s %s %s %s" % [_f(sx), _f(top0), _f(sx), _f(top0 - 70), _f(ex), _f(ey + 110), _f(ex), _f(tip)]
			var loose: bool = tid != null and not drag and not routed
			if sel_w == q["k"]:
				o += _cesta(d, "#f1d220", 15, ' opacity="0.6"')
			elif loose:
				o += _cesta(d, "#ff8a00", 13, ' opacity="0.45"')
			o += _zila(d, q["farba"]) + _hrot(ex, ey, tip, drag)
	o += _kabel_stitky(ws, cs)
	o += _pk._navrch   # štítky líšt N a PE nad žilami
	_pk._navrch = ""
	# tácka s novými prístrojmi
	var tray := _tray()
	if edit and not tray.is_empty():
		o += _rect(56, 462, 248, 110, 12, "#ffffff", "#7d838a", 1, ' fill-opacity="0.06" stroke-dasharray="5 5"')
		_t(180, 480, JZ.t("Nové prístroje – potiahni na voľné miesto DIN lišty"), 11, "#dfe2e5", F4)
		for i in tray.size():
			var t: String = E.I2M[tray[i]]
			var tw: float = E.MT[t]["w"] * SW
			var tx: float = 180 + (i - (tray.size() - 1) / 2.0) * 80 - tw / 2
			o += _pk._modul({"id": "_", "t": t, "slot": 0, "in": [0, 0, 0], "on": false}, tx, 488)
			_t(tx + tw / 2, 582, "× %d" % int(h.inv[tray[i]]), 10, "#ffffff", F7)
	if mdrag != null:
		var tw2: float = E.MT[mdrag["t"]]["w"] * SW
		o += '<g opacity="0.8">' + _pk._modul({"id": "_", "t": mdrag["t"], "slot": 0, "in": [0, 0, 0], "on": false}, mdrag["pos"].x - tw2 / 2, mdrag["pos"].y - 38) + "</g>"
	if otvorenie < 1.0:
		_kryt_dy = -otvorenie * 380
		_kryt_a = 1 - otvorenie * 0.6
		o += '<g transform="translate(0 %s)" opacity="%s">' % [_f(-otvorenie * 380), _f(1 - otvorenie * 0.6)] + _kryt_svg(300) + "</g>"
	for tx2 in _pk._texty:
		_texty.append(tx2)
	return o


func _isR(m: Dictionary) -> bool:
	return m["t"] in ["rcbo", "rcbo3"]


func _tray_rects() -> Array:
	var tray := _tray()
	var out: Array = []
	for i in tray.size():
		var t: String = E.I2M[tray[i]]
		var tw: float = E.MT[t]["w"] * SW
		var tx: float = 180 + (i - (tray.size() - 1) / 2.0) * 80 - tw / 2
		out.append([tray[i], Rect2(tx, 484, tw, 84)])
	return out


func _draw() -> void:
	# SVG sa vykreslí v skutočnom rozlíšení obrazovky (pri 1080p/1440p je plátno zväčšené),
	# inak by sa zväčšený obrázok rozmazal
	var ss := 1.0
	if get_viewport():
		ss = clampf(get_viewport().get_final_transform().get_scale().x, 1.0, 3.0)
	var img := Image.new()
	if img.load_svg_from_string(_svg(), S * ss) == OK:
		_tex = ImageTexture.create_from_image(img)
		# test: --svg_dump=cesta uloží kresbu (bez textov) do PNG, ide aj bez grafiky
		for x in OS.get_cmdline_user_args():
			if x.begins_with("--svg_dump="):
				img.save_png(x.substr(11))
	if _tex:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, Vector2(_tex.get_size()) / ss), false)
	# texty: kryt je navrchu, preto texty prekryté krytom vynecháme podľa poradia nižšie
	var kryt_spodok := -1.0
	if otvorenie < 1.0:
		kryt_spodok = 20.0 + _bg_h() + _kryt_dy + 6
	for t in _texty:
		if not t[6] and kryt_spodok > 0 and t[0].y < kryt_spodok:
			continue   # text vnútri je zakrytý krytom
		var f: Font = t[4]
		var vel := PK.vel_pre(t, S * zk)
		var w := f.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel).x
		var pp: Vector2 = (t[0] - zo) * S * zk
		if t[5] == "middle":
			pp.x -= w / 2
		draw_string(f, pp, t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel, t[3])


# --- ovládanie ----------------------------------------------------------------------------

func _skrutka_pod(q: Vector2) -> Variant:
	var c: Dictionary = h.el.kryt(id)
	if otvorenie > 0.0:
		return null
	var b := _skrutky()
	for i in b.size():
		var v: int = c["s"][i]
		if ((c["st"] == "on" and v == 2) or (c["st"] == "loose" and v == 3)) and q.distance_to(b[i]) < 24:
			return i
	return null


## Kde je koniec žily (pôvodné súradnice) – na chytanie myšou.
func _konce() -> Dictionary:
	var out := {}
	var p: Dictionary = h.el.tp(id)
	var cs := _cs()
	var ws := _ws(cs)
	var lay := _lay() if (id != "panel" and a != "box") else {}
	var T: Array = h.el.svorky(id) if a == "box" else []
	var iso_k: Array = cs.filter(func(q): return p.get(q["k"]) == "X").map(func(q): return q["k"])
	for i in ws.size():
		var w: String = ws[i]
		if not h.el.odizolovany(id, w):
			continue
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var cc: Array = cs.filter(func(q): return q["w"] == w)
		for j in cc.size():
			var q: Dictionary = cc[j]
			var tid = p.get(q["k"])
			var e := Vector2(x + (j - (q["n"] - 1) / 2.0) * 22, 400.0 if id == "panel" else 392.0)
			if tid != null:
				if id == "panel":
					if tid in ["N", "PE"]:
						e = _bar_pos(tid, q["k"], cs)
					else:
						var tp2 = _term_pt(tid)
						if tp2 != null:
							e = tp2
				elif a == "box":
					if tid == "X":
						e = Vector2(296 + iso_k.find(q["k"]) * 26, 58)
					else:
						for t in T:
							if t["id"] == tid:
								e = Vector2(t["x"], t["y"])
				elif lay["pos"].has(tid):
					e = _slot_pt(lay, tid, q["k"], cs)
			out[q["k"]] = e
	return out


func _zila_pod(q: Vector2) -> Variant:
	var naj = null
	var nd := 16.0 if id == "panel" else (15.0 if a == "box" else 22.0)
	var k := _konce()
	for kk in k:
		var d: float = (k[kk] + Vector2(0, 4)).distance_to(q)
		if d < nd:
			nd = d
			naj = kk
	return naj


## Rozvádzač: priložená, ale neuložená žila pod myšou (na uloženie do žľabu).
func _volna_pod(q: Vector2) -> Variant:
	var p: Dictionary = h.el.tp(id)
	var R := _rt()
	var cs := _cs()
	var ws := _ws(cs)
	var k := _konce()
	for i in ws.size():
		var w: String = ws[i]
		if not h.el.odizolovany(id, w):
			continue
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var cc: Array = cs.filter(func(z): return z["w"] == w)
		for j in cc.size():
			var z: Dictionary = cc[j]
			if not p.has(z["k"]) or not k.has(z["k"]):
				continue
			var sx: float = x + (j - (z["n"] - 1) / 2.0) * 6
			var e: Vector2 = k[z["k"]]
			var tip := e.y + 12
			for s in 25:
				var tt := s / 24.0
				var b := Vector2(sx, 650).bezier_interpolate(Vector2(sx, 580), Vector2(e.x, e.y + 110), Vector2(e.x, tip), tt)
				if R.has(z["k"]):
					continue
				if b.distance_to(q) < 11:
					return z["k"]
	# uložené žily: klik na ich trasu ich vyberie znova
	return null


func _prirad(k: String, tid) -> void:
	var p: Dictionary = h.el.tp(id)
	if tid == null:
		p.erase(k)
		_rt().erase(k)
		zmena.emit()
		return
	var cap := 1
	for s in h.el.svorky(id):
		if s["id"] == tid:
			cap = int(s.get("cap", 1))
	var obs := 0
	for kk in p:
		if p[kk] == tid and kk != k:
			obs += 1
	if obs >= cap:
		h.ui.oznam(JZ.t("Táto svorka je už plná.") if a != "box" else JZ.t("Táto dierka je už obsadená."))
		zmena.emit()
		return
	p[k] = tid
	if h.zv:
		h.zv.hraj("cvak", -12.0, 0.8)
	if id != "panel" and a != "box":
		var lay := _lay()
		if lay["pos"].has(tid) and not lay["pos"][tid]["t"].get("iso", false):
			_skrutkuj_kratko(_slot_pt(lay, tid, k, _cs()) + Vector2(0, -36))
	elif id == "panel":
		var e = _konce().get(k)
		if e != null:
			_skrutkuj_kratko(e)
	zmena.emit()


func _skrutkuj_kratko(bod: Vector2) -> void:
	sd = bod
	_spusti(0.5, func(_k): pass, func(): sd = null)


func _pusti_zilu(k: String, q: Vector2) -> void:
	if id == "panel":
		var best = null
		var bd := 18.0
		var bhit := false
		for t in h.el.svorky(id):
			var tid: String = t["id"]
			var dd: float
			if tid in ["N", "PE"]:
				var b := _bar(tid)
				dd = 0.0 if (q.x > b[0] - 6 and q.x < b[1] + 6 and abs(q.y - b[2]) < 16) else 99.0
			else:
				var pt = _term_pt(tid)
				if pt == null:
					continue
				dd = q.distance_to(pt)
			if dd < bd:
				bd = dd
				best = tid
		if best in ["N", "PE"]:
			# dierku na lište si vyberáš sám (ako v pôvodnej hre)
			var bb := _bar(best)
			var hi := clampi(roundi((q.x - (bb[0] + 14)) / 16.0), 0, 5)
			var u := _bar_used(best)
			if u.has(hi) and u[hi] != k:
				h.ui.oznam(JZ.t("Táto dierka na lište je už obsadená. Vyber inú."))
				zmena.emit()
				queue_redraw()
				return
			h.bh[k] = hi
		_prirad(k, best)
		return
	if a == "box":
		var best2 = null
		var bd2 := 14.0
		for t in h.el.svorky(id):
			var dd2: float
			if t.get("iso", false):
				dd2 = 0.0 if (q.x > t["x0"] - 4 and q.x < t["x1"] + 4 and abs(q.y - t["y"]) < 18) else 99.0
			else:
				dd2 = q.distance_to(Vector2(t["x"], t["y"]))
			if dd2 < bd2:
				bd2 = dd2
				best2 = t["id"]
		_prirad(k, best2)
		if best2 != null and h.zv:
			h.zv.hraj("cvak", -10.0, 1.4)
		return
	var lay := _lay()
	var best3 = null
	for tid2 in lay["pos"]:
		var P: Dictionary = lay["pos"][tid2]
		if abs(q.x - P["x"]) < P["w"] / 2 + 4 and q.y > P["y"] - 50 and q.y < P["y"] + 60:
			best3 = tid2
	_prirad(k, best3)


func _q(pos: Vector2) -> Vector2:
	return pos / (S * zk) + zo


func _obmedz() -> void:
	var vb := _vb()
	zo.x = clamp(zo.x, 0.0, vb.x - vb.x / zk)
	zo.y = clamp(zo.y, 0.0, vb.y - vb.y / zk)


func _gui_input(e: InputEvent) -> void:
	# priblíženie a posun ako v pôvodnej hre
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var q1 := _q(e.position)
		var k0 := zk
		zk = clamp(zk * (1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), 1.0, 3.0)
		zo = q1 - (q1 - zo) * k0 / zk
		_obmedz()
		accept_event()
		queue_redraw()
		return
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		accept_event()
		if e.pressed and e.double_click and e.button_index == MOUSE_BUTTON_RIGHT:
			zk = 1.0
			zo = Vector2.ZERO
			_pan = null
			queue_redraw()
		elif e.pressed:
			_pan = e.position
		else:
			_pan = null
		return
	if e is InputEventMouseMotion and _pan != null:
		zo -= e.relative / (S * zk)
		_obmedz()
		accept_event()
		queue_redraw()
		return
	if e is InputEventMouseMotion:
		var q0: Vector2 = _q(e.position)
		if tah != null:
			tah["pos"] = q0 - Vector2(0, 4)
			queue_redraw()
		elif wdrag != null:
			var wd := 16.0 + int(wdrag["w"]["n"]) * 14
			wdrag["w"]["x"] = clamp(q0.x - wdrag["dx"], 16.0, 344.0 - wd)
			wdrag["w"]["y"] = clamp(q0.y - wdrag["dy"], 84.0, 226.0)
			queue_redraw()
		elif jdrag != null:
			jdrag["pos"] = q0
			queue_redraw()
		elif mdrag != null:
			mdrag["pos"] = q0
			queue_redraw()
		return
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var q: Vector2 = _q(e.position)
	accept_event()
	if e.pressed:
		_stlac(q)
	else:
		_pusti(q)


func _stlac(q: Vector2) -> void:
	if anim != null:
		return
	var si = _skrutka_pod(q)
	if si != null:
		_toc_skrutku(si)
		return
	var c: Dictionary = h.el.kryt(id)
	if c["st"] != "off":
		if c["st"] == "on":
			h.ui.oznam(JZ.t("Najprv odskrutkuj kryt: klikni na skrutky.") if a != "box" else JZ.t("Najprv odskrutkuj veko krabice: klikni na skrutky."))
		return
	if a == "box" and _stlac_box(q):
		return
	if id == "panel" and _stlac_panel(q):
		return
	var k = _zila_pod(q)
	if k == null:
		if id == "panel" and sel_w != null:
			sel_w = null
			queue_redraw()
		return
	tah = {"k": k, "pos": q - Vector2(0, 4), "start": q}
	var p: Dictionary = h.el.tp(id)
	p.erase(k)
	_rt().erase(k)
	sel_w = null
	queue_redraw()


func _pusti(q: Vector2) -> void:
	if wdrag != null:
		var d: Dictionary = wdrag
		wdrag = null
		var wd := 16.0 + int(d["w"]["n"]) * 14
		for o in h.el.box_layout(id):
			if o["w"] == d["w"]:
				continue
			if d["w"]["x"] < o["x"] + o["wd"] + 4 and d["w"]["x"] + wd + 4 > o["x"] and d["w"]["y"] < o["y"] + 58 and d["w"]["y"] + 58 > o["y"]:
				d["w"]["x"] = d["x0"]
				d["w"]["y"] = d["y0"]
				h.ui.oznam(JZ.t("Tam už je iná svorka."))
				break
		zmena.emit()
		queue_redraw()
		return
	if jdrag != null:
		var j: Dictionary = jdrag
		jdrag = null
		var ph := 0
		for kk in [1, 2, 3]:
			if abs(j["pos"].y - BUSY[kk]) < 7 and j["pos"].x > RX + 4 * SW - 4:
				ph = kk
		if j["pos"].distance_to(j["start"]) < 4:
			ph = (int(j["m"]["in"][j["p"]]) % 3) + 1   # klik = ďalšia fáza
		j["m"]["in"][j["p"]] = ph
		if ph > 0:
			_skrutkuj_kratko(Vector2(_pk._mx(j["m"], j["p"]), MY + 8))
		zmena.emit()
		queue_redraw()
		return
	if mdrag != null:
		var md: Dictionary = mdrag
		mdrag = null
		var t: String = md["t"]
		var w: int = E.MT[t]["w"]
		var m = md.get("m")
		if md["pos"].y > MY - 30 and md["pos"].y < MY + 110:
			var s: int = clampi(roundi((md["pos"].x - RX) / SW - w / 2.0), 4, 12 - w)
			var o: Array = h.el.obsadenie(m)
			var volne := true
			for x in range(s, s + w):
				if o[x] != null:
					volne = false
			if volne:
				if m != null:
					m["slot"] = s
				else:
					h.el.osad(md["item"], s)
				if h.zv:
					h.zv.hraj("montaz", -6.0)
				h.ui.oznam(JZ.t("%s je na DIN lište na pozícii %d, vo vypnutej polohe.") % [E.MT[t]["n"], s + 1])
			else:
				h.ui.oznam(JZ.t("Tu nie je dosť voľného miesta na DIN lište."))
		elif m != null:
			h.el.vyber(m)
			h.ui.oznam(JZ.t("%s je dole z lišty, späť v inventári.") % E.MT[t]["n"])
		zmena.emit()
		queue_redraw()
		return
	if tah != null:
		var k: String = tah["k"]
		var pos: Vector2 = tah["pos"]
		var klik: bool = (pos + Vector2(0, 4)).distance_to(tah["start"]) < 5
		tah = null
		if klik and id == "panel":
			h.el.tp(id).erase(k)
		_pusti_zilu(k, pos)
		queue_redraw()


func _stlac_box(q: Vector2) -> bool:
	# pridať WAGO
	for i in E.WG.size():
		var x := 24.0 + i * 62
		if Rect2(x - 2, 44, 60, 34).has_point(q):
			var n: int = E.WG[i]
			h.wgid += 1
			var w := {"id": "g%d%s" % [h.wgid, char(97 + randi() % 26) + char(97 + randi() % 26)], "n": n}
			var zoz: Array = h.el.box_wago(id)
			zoz.append(w)
			var lay: Array = h.el.box_layout(id)
			var posl: Dictionary = lay[lay.size() - 1]
			var koliz := false
			for o in lay.slice(0, lay.size() - 1):
				if posl["x"] < o["x"] + o["wd"] + 6 and posl["x"] + posl["wd"] + 6 > o["x"] and posl["y"] < o["y"] + 60 and posl["y"] + 60 > o["y"]:
					koliz = true
			if posl["y"] > 220 or koliz:
				zoz.erase(w)
				h.ui.oznam(JZ.t("V krabici už nie je miesto na ďalšiu svorku."))
			else:
				h.set_meta("wago_sel", n)
				if h.zv:
					h.zv.hraj("cvak", -8.0, 1.6)
			zmena.emit()
			queue_redraw()
			return true
	var p: Dictionary = h.el.tp(id)
	for l in h.el.box_layout(id):
		var used := false
		for kk in p:
			if str(p[kk]).begins_with("w:%s:" % l["w"]["id"]):
				used = true
		# zmazať nevyužitú
		if not used and Vector2(l["x"] + l["wd"] - 2, l["y"] - 2).distance_to(q) < 14:
			h.el.box_wago(id).erase(l["w"])
			zmena.emit()
			queue_redraw()
			return true
	# posun WAGO (chytiť za hornú časť)
	if _zila_pod(q) == null:
		var lay2: Array = h.el.box_layout(id)
		for l2 in lay2:
			if Rect2(l2["x"], l2["y"], l2["wd"], 26).has_point(q):
				for o2 in lay2:
					o2["w"]["x"] = o2["x"]
					o2["w"]["y"] = o2["y"]
				wdrag = {"w": l2["w"], "dx": q.x - l2["x"], "dy": q.y - l2["y"], "x0": l2["x"], "y0": l2["y"]}
				return true
	return false


func _stlac_panel(q: Vector2) -> bool:
	# žľab: uložiť vybranú žilu
	if sel_w != null and q.y > 236 and q.y < 636 and (q.x < 48 or q.x > 312):
		_rt()[sel_w] = "L" if q.x < 48 else "R"
		sel_w = null
		if h.zv:
			h.zv.hraj("cvak", -14.0, 1.2)
		zmena.emit()
		queue_redraw()
		return true
	# priložená žila mimo žľabu: vybrať na uloženie
	var vz = _volna_pod(q)
	if vz != null and _zila_pod(q) == null:
		sel_w = null if sel_w == vz else vz
		if h.zv:
			h.zv.hraj("cvak", -16.0, 1.4)
		queue_redraw()
		return true
	# N chrániča
	for m in h.mods:
		if _isR(m) and m.get("inv", false) and Vector2(_pk._nx(m), MY + 8).distance_to(q) < 11:
			m["nin"] = not m.get("nin", false)
			if m["nin"]:
				_skrutkuj_kratko(Vector2(_pk._nx(m), MY + 8))
				h.ui.oznam(JZ.t("Vstup N chrániča %s je prepojený s nulovou lištou. Nulák obvodu daj na jeho spodnú svorku N.") % E.MT[m["t"]]["lab"], 4.2)
			zmena.emit()
			queue_redraw()
			return true
	# vstup ističa -> fázová lišta
	for m2 in h.mods:
		if m2["t"] == "main" or not m2.get("inv", false):
			continue
		for ph in E.MT[m2["t"]]["ph"]:
			if Vector2(_pk._mx(m2, ph), MY + 8).distance_to(q) < 11:
				jdrag = {"m": m2, "p": ph, "pos": q, "start": q}
				queue_redraw()
				return true
	# tácka: nový prístroj
	for tr in _tray_rects():
		if tr[1].has_point(q):
			mdrag = {"item": tr[0], "t": E.I2M[tr[0]], "pos": q}
			queue_redraw()
			return true
	# posun nového prístroja (len kým k nemu nie sú pripojené žily)
	if _zila_pod(q) == null:
		for m3 in h.mods:
			if m3["t"] == "main":
				continue
			var w: float = E.MT[m3["t"]]["w"] * SW
			if Rect2(RX + m3["slot"] * SW + 2, MY + 22, w - 4, 44).has_point(q):
				if not m3.get("inv", false):
					h.ui.oznam(JZ.t("Tento istič (%s) patrí k inej časti domu. Nechaj ho na mieste.") % (str(m3.get("lbl", "")) if str(m3.get("lbl", "")) != "" else JZ.t("iný obvod")))
					return true
				var pripojene := false
				for kk in h.el.tp(id):
					var v := str(h.el.tp(id)[kk])
					if v.begins_with("o:%s:" % m3["id"]) or v == "n:" + m3["id"]:
						pripojene = true
				if not pripojene:
					mdrag = {"m": m3, "t": m3["t"], "pos": q}
					queue_redraw()
					return true
	return false


## len pre test: pohyb myši v pôvodných súradniciach
func _gui_input_pohyb(q: Vector2) -> void:
	if tah != null:
		tah["pos"] = q
