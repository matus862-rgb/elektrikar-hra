extends Control
## Kreslená obrazovka zapojenia ako v pôvodnej hre: prístroj so svorkami hore,
## káble vchádzajú zdola, žily sa ťahajú myšou (alebo klik na žilu a potom na svorku).

const E := preload("res://skripty/elektrina.gd")
const NADPIS := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")
const PISMO := preload("res://pisma/Barlow-SemiBold.ttf")

var h
var id := ""
var svorky: Array = []
var zily: Array = []
var poz := {}          # svorka -> Vector2 stred
var kabel_x := {}      # kľúč kábla -> x
var tah = null         # {k, pos}
var vybrana = null
var anim = null        # {t, dur, krok: Callable(k), koniec: Callable}
var otvorenie := 0.0   # 0 = kryt na mieste, 1 = kryt dole
var uhly := {}         # skrutka -> uhol (stupne)
var skrutkovac = null  # Vector2, kde je práve skrutkovač
signal zmena

const SIRKA := 720.0
const VYSKA := 600.0
const SV_Y := 210.0


func nastav(hra, zariadenie: String) -> void:
	h = hra
	id = zariadenie
	custom_minimum_size = Vector2(SIRKA, VYSKA)
	otvorenie = 1.0 if h.el.kryt(id)["st"] == "off" else 0.0
	prepocitaj()


func _process(dt: float) -> void:
	if anim == null:
		if skrutkovac != null:
			queue_redraw()
		return
	anim["t"] += dt
	var k: float = min(1.0, anim["t"] / anim["dur"])
	anim["krok"].call(k)
	queue_redraw()
	if k >= 1.0:
		var a = anim
		anim = null
		a["koniec"].call()
		queue_redraw()


func _spusti(dur: float, krok: Callable, koniec: Callable) -> void:
	anim = {"t": 0.0, "dur": dur, "krok": krok, "koniec": koniec}


static func _ease(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func kryt_stav() -> String:
	return h.el.kryt(id)["st"]


func vsetky_odizolovane() -> bool:
	for kk in kabel_x:
		if not h.el.odizolovany(id, kk):
			return false
	return true


func odizoluj() -> void:
	for kk in kabel_x:
		h.odiz[id + "@" + kk] = true
	if h.zv:
		h.zv.hraj("izolacia", -6.0)
	zmena.emit()
	queue_redraw()


func nasad_kryt() -> void:
	var c: Dictionary = h.el.kryt(id)
	if c["st"] != "off" or anim != null:
		return
	vybrana = null
	if h.zv:
		h.zv.hraj("kryt", -6.0)
	_spusti(0.5, func(k): otvorenie = 1.0 - _ease(k), func():
		c["st"] = "loose"
		for i in c["s"].size():
			c["s"][i] = 3
			uhly[i] = 0.0
		zmena.emit())


func _skrutky() -> Array:
	if id == "panel":
		return [Vector2(58, 86), Vector2(SIRKA - 58, 86), Vector2(58, 300), Vector2(SIRKA - 58, 300)]
	return [Vector2(SIRKA * 0.27, 180), Vector2(SIRKA * 0.73, 180)]


func _skrutka_pod(m: Vector2):
	var c: Dictionary = h.el.kryt(id)
	if otvorenie > 0.0:
		return null
	var b := _skrutky()
	for i in b.size():
		var v: int = c["s"][i]
		if ((c["st"] == "on" and v == 2) or (c["st"] == "loose" and v == 3)) and m.distance_to(b[i]) < 40:
			return i
	return null


func _toc_skrutku(i: int) -> void:
	var c: Dictionary = h.el.kryt(id)
	var von: bool = c["st"] == "on"
	skrutkovac = _skrutky()[i]
	if h.zv:
		h.zv.hraj("skrutka", -8.0, 1.0 if von else 0.92)
	_spusti(0.6, func(k): uhly[i] = (-k if von else k) * 720.0, func():
		skrutkovac = null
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
				h.ui.oznam("Kryt je priskrutkovaný.")
				if h.zv:
					h.zv.hraj("pip", -10.0, 1.3)
		zmena.emit())


func prepocitaj() -> void:
	svorky = h.el.svorky(id)
	zily = h.el.zily(id)
	poz.clear()
	var n := svorky.size()
	var sirka_s: float = min(110.0, (SIRKA - 60) / max(n, 1) - 10)
	for i in n:
		var x := 30 + (SIRKA - 60) * (i + 0.5) / n
		poz[svorky[i]["id"]] = Vector2(x, SV_Y)
	set_meta("sirka_s", sirka_s)
	kabel_x.clear()
	var ks: Array = []
	for z in zily:
		var kk: String = z["k"].split("#")[0]
		if not kk in ks:
			ks.append(kk)
	for i in ks.size():
		kabel_x[ks[i]] = SIRKA * (i + 1) / (ks.size() + 1)
	queue_redraw()


func _farba(f: String) -> Color:
	return Color.html(E.FARBA_ZILY.get(f, "#888888"))


const PAN_VRCH := VYSKA - 56.0   # vrch plášťa odizolovaného kábla v rozvádzači
const LISTA_DOLE := VYSKA - 78.0
const LISTA_HORE := 352.0


func _zaciatok(z: Dictionary, j: int, n: int) -> Vector2:
	var kk: String = z["k"].split("#")[0]
	return Vector2(kabel_x[kk] + (j - (n - 1) / 2.0) * 8, PAN_VRCH if id == "panel" else VYSKA - 120)


func _rt() -> Dictionary:
	if not h.rt.has(id):
		h.rt[id] = {}
	return h.rt[id]


## Body žily: v rozvádzači uložená žila ide dole, do bočnej lišty, hore a k svorke.
func _body_zily(z: Dictionary, j: int, n: int, poradie: Dictionary) -> PackedVector2Array:
	var a0 := _zaciatok(z, j, n)
	var e := _koniec(z, j, n)
	var body := PackedVector2Array()
	var r: Dictionary = _rt() if id == "panel" else {}
	var p: Dictionary = h.el.tp(id)
	if id == "panel" and p.has(z["k"]) and r.has(z["k"]) and not (tah and tah["k"] == z["k"]):
		var sd: String = r[z["k"]]
		var o := float(poradie[sd] % 9) * 4.8 - 19.2
		poradie[sd] += 1
		var dx := (32.0 + o) if sd == "L" else (SIRKA - 32.0 + o)
		var by := LISTA_DOLE + o * 0.5
		var chy := LISTA_HORE + o * 0.6
		for b in [a0, Vector2(a0.x, by), Vector2(dx, by), Vector2(dx, chy), Vector2(e.x, chy), e + Vector2(0, 24)]:
			body.append(b)
		return body
	for s in 25:
		var tt := s / 24.0
		body.append(a0.bezier_interpolate(a0 + Vector2(0, -120), e + Vector2(0, 140), e + Vector2(0, 24), tt))
	return body


func _volna(z: Dictionary) -> bool:
	return id == "panel" and h.el.tp(id).has(z["k"]) and not _rt().has(z["k"]) and not (tah and tah["k"] == z["k"])


func _koniec(z: Dictionary, j: int, n: int) -> Vector2:
	if tah and tah["k"] == z["k"]:
		return tah["pos"]
	var p: Dictionary = h.el.tp(id)
	if p.has(z["k"]):
		var t: String = p[z["k"]]
		if poz.has(t):
			# viac žíl v jednej svorke sa rozloží vedľa seba
			var rovnake: Array = []
			for kk in p:
				if p[kk] == t:
					rovnake.append(kk)
			rovnake.sort()
			var i := rovnake.find(z["k"])
			return poz[t] + Vector2((i - (rovnake.size() - 1) / 2.0) * 12, 0)
	var kk2: String = z["k"].split("#")[0]
	return Vector2(kabel_x[kk2] + (j - (n - 1) / 2.0) * 30, VYSKA - 150 if id == "panel" else VYSKA - 205)


func _zoskup() -> Dictionary:
	var g := {}
	for z in zily:
		var kk: String = z["k"].split("#")[0]
		if not g.has(kk):
			g[kk] = []
		g[kk].append(z)
	return g


func _draw() -> void:
	var a: String = h.el.pristroj(id)
	var pan := id == "panel"
	var box := a == "box"
	var pozadie := Color.hex(0x2a2d31ff) if pan else (Color.hex(0x7d838aff) if box else Color.hex(0xe4e2dbff))
	draw_style_box(_zaobl(pozadie, 14), Rect2(16, 30, SIRKA - 32, 300))
	if pan:
		draw_rect(Rect2(40, 92, SIRKA - 80, 14), Color.hex(0x9aa3abff))
	var sirka_s: float = get_meta("sirka_s", 90.0)
	var p: Dictionary = h.el.tp(id)
	for t in svorky:
		var P: Vector2 = poz[t["id"]]
		var acc: Array = t.get("acc", [])
		var nn: bool = not t.get("wago", false) and not t.get("iso", false) and acc.size() == 1 and acc[0] == "N"
		var pe: bool = not t.get("wago", false) and not t.get("iso", false) and acc.size() == 1 and acc[0] == "PE"
		var vypln: Color = Color.hex(0xf08a1cff) if t.get("wago", false) else (Color.hex(0x2b2d31ff) if t.get("iso", false) else (Color.hex(0x2f6fd6ff) if nn else (Color.hex(0x9bc53dff) if pe else (Color.hex(0xd9dcdfff) if pan else Color.hex(0xf7f6f2ff)))))
		var lc := Color.WHITE if (pan or box) else Color.hex(0x15171aff)
		var dc := Color.hex(0xdfe2e5ff) if (pan or box) else Color.hex(0x555555ff)
		_text(P + Vector2(0, -112), str(t.get("d", "")), 17, dc, PISMO)
		_text(P + Vector2(0, -80), str(t["n"]), 30, Color.hex(0x5f9bffff) if nn else (Color.hex(0x5fd17aff) if pe else lc), NADPIS)
		var r := Rect2(P.x - sirka_s / 2, P.y - 60, sirka_s, 132)
		var sb := _zaobl(vypln, 12)
		sb.border_color = Color(0, 0, 0, 0.35)
		sb.set_border_width_all(2)
		if vybrana != null and _svorka_pod(get_local_mouse_position()) == t["id"]:
			sb.border_color = Color.hex(0xf1d220ff)
			sb.set_border_width_all(4)
		draw_style_box(sb, r)
		if pe:
			for k in 8:
				draw_rect(Rect2(r.position.x + 6 + k * (sirka_s - 12) / 8.0, r.position.y + 100, (sirka_s - 12) / 16.0, 22), Color.hex(0xf1d220ff))
		var pouzita := false
		for kk in p:
			if p[kk] == t["id"]:
				pouzita = true
		if not t.get("iso", false):
			draw_circle(P + Vector2(0, -16), 18, Color.hex(0xc4c8ccff))
			draw_arc(P + Vector2(0, -16), 18, 0, TAU, 32, Color.hex(0x6b7075ff), 2)
			var uh := PI / 4 if pouzita else 0.0
			var d := Vector2(cos(uh), sin(uh)) * 12
			draw_line(P + Vector2(0, -16) - d, P + Vector2(0, -16) + d, Color.hex(0x555555ff), 4.8)
		else:
			draw_style_box(_zaobl(Color(0, 0, 0, 0.5), 6), Rect2(P.x - sirka_s / 2 + 12, P.y - 32, sirka_s - 24, 28))
		draw_style_box(_zaobl(Color(0, 0, 0, 0.2), 6), Rect2(P.x - sirka_s / 2 + 8, P.y + 40, sirka_s - 16, 28))
	# lišty (žľaby) po krajoch rozvádzača
	if pan:
		var lc := Color.hex(0x454a51ff)
		draw_rect(Rect2(20, LISTA_HORE - 18, 48, VYSKA - LISTA_HORE + 4), lc)
		draw_rect(Rect2(SIRKA - 68, LISTA_HORE - 18, 48, VYSKA - LISTA_HORE + 4), lc)
		draw_rect(Rect2(20, LISTA_HORE - 18, SIRKA - 40, 30), lc)
		draw_rect(Rect2(20, LISTA_DOLE - 14, SIRKA - 40, 30), lc)
		var yy := LISTA_HORE + 24
		while yy < VYSKA - 20:
			draw_rect(Rect2(20, yy, 48, 5), Color.hex(0x2f3338ff))
			draw_rect(Rect2(SIRKA - 68, yy, 48, 5), Color.hex(0x2f3338ff))
			yy += 32
	# káble a žily
	var poradie := {"L": 0, "R": 0}
	var g := _zoskup()
	for kk in g:
		var x: float = kabel_x[kk]
		var cs: Array = g[kk]
		var farba_pl: Color = Color.hex((int(h.IT[cs[0]["kabel"]].get("col", 0xd9d8d0)) << 8) | 0xff)
		var odiz: bool = h.el.odizolovany(id, kk)
		var vrch := (PAN_VRCH if pan else VYSKA - 120.0) if odiz else VYSKA - 210.0
		draw_style_box(_zaobl(farba_pl, 16), Rect2(x - 30, vrch, 60, VYSKA - vrch + 10))
		draw_rect(Rect2(x - 22, vrch + 8, 8, VYSKA - vrch - 20), Color(1, 1, 1, 0.12))
		if not odiz:
			draw_style_box(_zaobl(farba_pl.darkened(0.25), 16), Rect2(x - 30, vrch, 60, 20))
		for j in (cs.size() if odiz else 0):
			var z: Dictionary = cs[j]
			var e := _koniec(z, j, cs.size())
			var body := _body_zily(z, j, cs.size(), poradie)
			if _volna(z):
				draw_polyline(body, Color(1, 0.54, 0, 0.45 if _volna_pod(get_local_mouse_position()) != z["k"] else 0.8), 26, true)
			var f := _farba(z["farba"])
			draw_polyline(body, Color(0, 0, 0, 0.45), 13, true)
			draw_polyline(body, f, 10, true)
			if z["farba"] == "zelenožltá":
				# žlté pruhy na zelenej
				for s in range(0, body.size() - 1, 2):
					draw_line(body[s], body[s + 1], Color.hex(0xf1d220ff), 10)
			draw_line(e + Vector2(0, 24), e, Color.hex(0xd08a3cff), 8)
			var hr := 12.0 if (tah and tah["k"] == z["k"]) or vybrana == z["k"] else 9.0
			draw_circle(e, hr, Color.hex(0xe0a060ff))
			draw_arc(e, hr, 0, TAU, 20, Color.hex(0x7a4a1aff), 2)
			if vybrana == z["k"]:
				draw_arc(e, 18, 0, TAU, 24, Color.hex(0xf1d220ff), 3)
		var q: Dictionary = cs[0]
		var nap := "od: " + str(q["od"])
		var tw := 30 + nap.length() * 9.0
		draw_style_box(_zaobl(Color.hex(0x1f9d55ff), 20), Rect2(x - tw / 2, VYSKA - 30, tw, 30))
		_text(Vector2(x, VYSKA - 15), nap, 18, Color.WHITE, PISMO)
	if otvorenie < 1.0:
		_kresli_kryt()
	if skrutkovac != null:
		_kresli_skrutkovac(skrutkovac)


func _kresli_kryt() -> void:
	var a: String = h.el.pristroj(id)
	var dy := -otvorenie * 420.0
	var alfa := 1.0 - otvorenie * 0.6
	var y0 := 30.0 + dy
	var vh := 300.0
	var c: Dictionary = h.el.kryt(id)
	var sb: StyleBoxFlat
	var stred := Vector2(SIRKA / 2, y0 + vh / 2)
	if id == "panel":
		sb = _zaobl(Color(0.77, 0.79, 0.8, alfa), 20)
		sb.border_color = Color(0.49, 0.51, 0.53, alfa)
		sb.set_border_width_all(4)
		draw_style_box(sb, Rect2(12, y0, SIRKA - 24, vh))
		var vn := _zaobl(Color(0, 0, 0, 0), 12)
		vn.border_color = Color(0.66, 0.68, 0.7, alfa)
		vn.set_border_width_all(2)
		draw_style_box(vn, Rect2(36, y0 + 24, SIRKA - 72, vh - 48))
		var tr := PackedVector2Array([Vector2(SIRKA / 2, y0 + 56), Vector2(SIRKA / 2 + 44, y0 + 132), Vector2(SIRKA / 2 - 44, y0 + 132)])
		draw_colored_polygon(tr, Color(0.945, 0.82, 0.125, alfa))
		draw_polyline(tr + PackedVector2Array([tr[0]]), Color(0.08, 0.09, 0.1, alfa), 4)
		var bl := PackedVector2Array([Vector2(4, 76), Vector2(-12, 104), Vector2(2, 104), Vector2(-6, 126), Vector2(16, 94), Vector2(2, 94)])
		for i in bl.size():
			bl[i] += Vector2(SIRKA / 2, y0)
		draw_colored_polygon(bl, Color(0.08, 0.09, 0.1, alfa))
		_text(Vector2(SIRKA / 2, y0 + vh - 44), "ROZVÁDZAČ RS1 · 230/400 V", 30, Color(0.23, 0.25, 0.27, alfa), NADPIS)
		draw_style_box(_zaobl(Color(0.37, 0.39, 0.42, alfa), 8), Rect2(SIRKA - 80, y0 + vh / 2 - 40, 20, 80))
	elif a == "box":
		sb = _zaobl(Color(0.6, 0.63, 0.65, alfa), 80)
		sb.border_color = Color(0.42, 0.44, 0.46, alfa)
		sb.set_border_width_all(6)
		draw_style_box(sb, Rect2(60, y0, SIRKA - 120, vh))
		draw_arc(stred, vh / 2 - 36, 0, TAU, 64, Color(0.49, 0.51, 0.54, alfa), 6, true)
		_text(stred, "KU 68", 36, Color(0.23, 0.25, 0.27, alfa), NADPIS)
	elif a in ["siren", "motor", "stove", "boiler"]:
		var cl: Array = [Color.hex(0xb3352bff), Color.hex(0x7a2019ff), Color.WHITE] if a == "siren" else ([Color.hex(0x4f6f8fff), Color.hex(0x2c4560ff), Color.WHITE] if a == "motor" else [Color.hex(0xeceae4ff), Color.hex(0x9aa0a6ff), Color.hex(0x3b3f45ff)])
		sb = _zaobl(Color(cl[0], alfa), 24)
		sb.border_color = Color(cl[1], alfa)
		sb.set_border_width_all(6)
		draw_style_box(sb, Rect2(80, y0, SIRKA - 160, vh))
		var nap := "SVORKOVNICA SPORÁKA" if a == "stove" else ("SVORKOVNICA OHRIEVAČA" if a == "boiler" else "SVORKOVNICA MOTORA")
		_text(stred, nap, 34, Color(cl[2], alfa), NADPIS)
	else:
		var ip := a == "ip44"
		var fl := a == "flood"
		var pl := Color.hex(0x8f969dff) if ip else Color.hex(0xf4f2ecff)
		sb = _zaobl(Color(pl, alfa), 36)
		sb.border_color = Color(0, 0, 0, 0.3 * alfa)
		sb.set_border_width_all(4)
		draw_style_box(sb, Rect2(140, y0, SIRKA - 280, vh))
		if a == "socket" or ip:
			draw_circle(stred, 92, Color(Color.hex(0x7b8187ff) if ip else Color.hex(0xe7e3d9ff), alfa))
			draw_circle(stred + Vector2(-36, 0), 12, Color(0.13, 0.13, 0.13, alfa))
			draw_circle(stred + Vector2(36, 0), 12, Color(0.13, 0.13, 0.13, alfa))
			draw_style_box(_zaobl(Color(0.75, 0.77, 0.78, alfa), 4), Rect2(stred.x - 8, stred.y - 100, 16, 28))
			if ip:
				_text(Vector2(SIRKA / 2, y0 + vh - 24), "IP44", 26, Color(1, 1, 1, alfa), NADPIS)
		elif a == "switch" or a == "sw6":
			var kl := _zaobl(Color(0.89, 0.87, 0.83, alfa), 16)
			kl.border_color = Color(0, 0, 0, 0.15 * alfa)
			kl.set_border_width_all(2)
			draw_style_box(kl, Rect2(SIRKA / 2 - 60, y0 + 44, 120, vh - 88))
			if a == "sw6":
				draw_colored_polygon(PackedVector2Array([stred + Vector2(0, -110), stred + Vector2(18, -86), stred + Vector2(-18, -86)]), Color(0.42, 0.44, 0.46, alfa))
				draw_colored_polygon(PackedVector2Array([stred + Vector2(0, 110), stred + Vector2(18, 86), stred + Vector2(-18, 86)]), Color(0.42, 0.44, 0.46, alfa))
		elif a == "fan":
			draw_circle(stred, 104, Color(0.91, 0.9, 0.88, alfa))
			for r in [28, 52, 76, 100]:
				draw_arc(stred, r, 0, TAU, 48, Color(0.73, 0.74, 0.75, alfa), 6, true)
		elif a == "ledp":
			var lp := _zaobl(Color(1, 0.96, 0.86, alfa), 8)
			lp.border_color = Color(0.73, 0.74, 0.75, alfa)
			lp.set_border_width_all(8)
			draw_style_box(lp, Rect2(SIRKA / 2 - 140, y0 + 36, 280, vh - 72))
		else:
			draw_circle(stred, 104, Color(Color.hex(0x2b2d31ff) if fl else Color.hex(0xfff6dcff), alfa))
	# skrutky
	var b := _skrutky()
	for i in b.size():
		var v: int = c["s"][i] if i < c["s"].size() else 2
		var p: Vector2 = b[i] + Vector2(0, dy)
		if v == 0 and not (anim != null and skrutkovac == b[i]):
			draw_circle(p, 13, Color(0.23, 0.25, 0.27, alfa))
			continue
		var r := 23.0 if v == 3 else 21.0
		if v == 3:
			draw_circle(p + Vector2(0, 4), r, Color(0, 0, 0, 0.35 * alfa))
		draw_circle(p, r, Color(0.83, 0.85, 0.86, alfa))
		draw_arc(p, r, 0, TAU, 28, Color(0.37, 0.39, 0.42, alfa), 3, true)
		var u := deg_to_rad(45.0 + float(uhly.get(i, 0.0)))
		var d1 := Vector2(cos(u), sin(u)) * 13
		var d2 := Vector2(-sin(u), cos(u)) * 13
		draw_line(p - d1, p + d1, Color(0.29, 0.31, 0.33, alfa), 6)
		draw_line(p - d2, p + d2, Color(0.29, 0.31, 0.33, alfa), 6)
		if _skrutka_pod(get_local_mouse_position()) == i:
			draw_arc(p, r + 8, 0, TAU, 32, Color.hex(0xf1d220ff), 4, true)


func _kresli_skrutkovac(p: Vector2) -> void:
	var ph := fmod(Time.get_ticks_msec() / 60.0, 15.0) * 2.0
	draw_set_transform(p, deg_to_rad(-32), Vector2.ONE)
	draw_rect(Rect2(-5, 12, 10, 148), Color.hex(0xc3c9ceff))
	draw_rect(Rect2(-6.5, 0, 13, 18), Color.hex(0x8d959cff))
	var r := Rect2(-26, 156, 52, 164)
	draw_style_box(_zaobl(Color.hex(0xf1d220ff), 20), r)
	for i in 5:
		var yy := 164 + fmod(i * 30 + ph, 150.0)
		draw_rect(Rect2(-26, yy, 52, 10), Color(0.78, 0.22, 0.18, 0.9))
	var ob := _zaobl(Color(0, 0, 0, 0), 20)
	ob.border_color = Color.hex(0x15171aff)
	ob.set_border_width_all(3)
	draw_style_box(ob, r)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _zaobl(c: Color, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	return s


func _text(stred: Vector2, t: String, velkost: int, c: Color, font: Font) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, velkost).x
	draw_string(font, stred + Vector2(-w / 2, velkost * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, velkost, c)


func _svorka_pod(m: Vector2):
	var sirka_s: float = get_meta("sirka_s", 90.0)
	for t in svorky:
		var P: Vector2 = poz[t["id"]]
		if Rect2(P.x - sirka_s / 2, P.y - 130, sirka_s, 210).has_point(m):
			return t["id"]
	return null


func _zila_pod(m: Vector2):
	var g := _zoskup()
	var naj = null
	var nd := 26.0
	for kk in g:
		if not h.el.odizolovany(id, kk):
			continue
		var cs: Array = g[kk]
		for j in cs.size():
			var d := _koniec(cs[j], j, cs.size()).distance_to(m)
			if d < nd:
				nd = d
				naj = cs[j]["k"]
	return naj


func _volna_pod(m: Vector2):
	var g := _zoskup()
	var poradie := {"L": 0, "R": 0}
	for kk in g:
		if not h.el.odizolovany(id, kk):
			continue
		var cs: Array = g[kk]
		for j in cs.size():
			var body := _body_zily(cs[j], j, cs.size(), poradie)
			if not _volna(cs[j]):
				continue
			for b in body:
				if b.distance_to(m) < 22:
					return cs[j]["k"]
	return null


func _prirad(k: String, t) -> void:
	var p: Dictionary = h.el.tp(id)
	_rt().erase(k)
	if t == null:
		p.erase(k)
	else:
		var cap := 1
		for s in svorky:
			if s["id"] == t:
				cap = s["cap"]
		var obs := 0
		for kk in p:
			if p[kk] == t and kk != k:
				obs += 1
		if obs >= cap:
			h.ui.oznam("Svorka je plná.")
			return
		p[k] = t
		if h.zv:
			h.zv.hraj("cvak", -12.0, 0.8)
	zmena.emit()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if anim != null:
			return
		if e.pressed:
			var si = _skrutka_pod(e.position)
			if si != null:
				_toc_skrutku(si)
				accept_event()
				return
			if kryt_stav() != "off":
				if kryt_stav() == "on":
					h.ui.oznam("Najprv odskrutkuj kryt: klikni na každú skrutku.")
				return
			var z = _zila_pod(e.position)
			var vz = _volna_pod(e.position) if z == null else null
			if vz != null:
				_rt()[vz] = "L" if e.position.x < SIRKA / 2 else "R"
				if h.zv:
					h.zv.hraj("cvak", -14.0, 1.2)
				zmena.emit()
				queue_redraw()
				accept_event()
				return
			if z != null:
				tah = {"k": z, "pos": e.position, "start": e.position}
				queue_redraw()
				accept_event()
			elif vybrana != null:
				var t = _svorka_pod(e.position)
				if t != null:
					_prirad(vybrana, t)
				vybrana = null
				queue_redraw()
		elif tah:
			var t = _svorka_pod(e.position)
			var k: String = tah["k"]
			var bol_klik: bool = e.position.distance_to(tah["start"]) < 8
			tah = null
			if bol_klik:
				vybrana = null if vybrana == k else k
			elif t != null:
				_prirad(k, t)
				vybrana = null
			else:
				_prirad(k, null)
			queue_redraw()
	elif e is InputEventMouseMotion:
		if tah:
			tah["pos"] = e.position
		queue_redraw()
