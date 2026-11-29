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
signal zmena

const SIRKA := 720.0
const VYSKA := 600.0
const SV_Y := 210.0


func nastav(hra, zariadenie: String) -> void:
	h = hra
	id = zariadenie
	custom_minimum_size = Vector2(SIRKA, VYSKA)
	prepocitaj()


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


func _zaciatok(z: Dictionary, j: int, n: int) -> Vector2:
	var kk: String = z["k"].split("#")[0]
	return Vector2(kabel_x[kk] + (j - (n - 1) / 2.0) * 8, VYSKA - 120)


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
	return Vector2(kabel_x[kk2] + (j - (n - 1) / 2.0) * 30, VYSKA - 205)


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
	# káble a žily
	var g := _zoskup()
	for kk in g:
		var x: float = kabel_x[kk]
		var cs: Array = g[kk]
		var farba_pl: Color = Color.hex((int(h.IT[cs[0]["kabel"]].get("col", 0xd9d8d0)) << 8) | 0xff)
		draw_style_box(_zaobl(farba_pl, 16), Rect2(x - 30, VYSKA - 120, 60, 130))
		for j in cs.size():
			var z: Dictionary = cs[j]
			var a0 := _zaciatok(z, j, cs.size())
			var e := _koniec(z, j, cs.size())
			var body := PackedVector2Array()
			for s in 25:
				var tt := s / 24.0
				var c1 := a0 + Vector2(0, -120)
				var c2 := e + Vector2(0, 140)
				body.append(a0.bezier_interpolate(c1, c2, e + Vector2(0, 24), tt))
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
		var cs: Array = g[kk]
		for j in cs.size():
			var d := _koniec(cs[j], j, cs.size()).distance_to(m)
			if d < nd:
				nd = d
				naj = cs[j]["k"]
	return naj


func _prirad(k: String, t) -> void:
	var p: Dictionary = h.el.tp(id)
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
		if e.pressed:
			var z = _zila_pod(e.position)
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
