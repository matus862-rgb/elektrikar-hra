extends Control
## Kreslený rozvádzač: prívod, fázový hrebeň L1–L3, DIN lišta s prístrojmi, lišty N a PE.
## Klik na prístroj ho zapne/vypne, klik na vstup nového ističa ho prepojí na fázu,
## klik na voľné miesto osadí istič z inventára. V režime merania sa klikajú dva body.

const E := preload("res://skripty/elektrina.gd")
const NADPIS := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")
const PISMO := preload("res://pisma/Barlow-SemiBold.ttf")

const SIRKA := 720.0
const VYSKA := 560.0
const RX := 72.0
const SW := 48.0
const MY := 210.0
const MH := 110.0
const BUS := {1: 132.0, 2: 150.0, 3: 168.0}
const FAZA_F := {1: Color(0.478, 0.29, 0.141), 2: Color(0.11, 0.11, 0.11), 3: Color(0.608, 0.608, 0.608)}
const N_Y := 400.0
const PE_Y := 455.0

var h
var meranie := false
var mA = null
var mB = null
var volt = null
signal zmena


func nastav(hra) -> void:
	h = hra
	custom_minimum_size = Vector2(SIRKA, VYSKA)


func _body() -> Dictionary:
	# meracie body a ich poloha na kresbe
	var o := {}
	for ph in [1, 2, 3]:
		o["IN%d" % ph] = Vector2(80 + (ph - 1) * 46, 66)
	for m in h.mods:
		for p in E.MT[m["t"]]["ph"]:
			o["o:%s:%d" % [m["id"], p]] = Vector2(_mx(m, p), MY + MH + 4)
	o["N"] = Vector2(SIRKA - 120, N_Y + 12)
	o["PE"] = Vector2(SIRKA - 120, PE_Y + 12)
	return o


func _mx(m: Dictionary, p: int) -> float:
	var w: int = E.MT[m["t"]]["w"]
	var ph: int = E.MT[m["t"]]["ph"]
	var x0: float = RX + m["slot"] * SW
	return x0 + (w * SW) * (p + 0.5) / max(ph, 1) if m["t"] != "rcbo" else x0 + SW * 0.5


func _zaobl(c: Color, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	return s


func _text(stred: Vector2, t: String, velkost: int, c: Color, font: Font = PISMO) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, velkost).x
	draw_string(font, stred + Vector2(-w / 2, velkost * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, velkost, c)


func _draw() -> void:
	var sb := _zaobl(Color.hex(0xd3cdbfff), 16)
	sb.border_color = Color.hex(0x8f8a7dff)
	sb.set_border_width_all(3)
	draw_style_box(sb, Rect2(10, 10, SIRKA - 20, VYSKA - 20))
	# prívod
	_text(Vector2(150, 34), "PRÍVOD (stále pod napätím)", 15, Color.hex(0x7a2a20ff), NADPIS)
	for ph in [1, 2, 3]:
		var p := Vector2(80 + (ph - 1) * 46, 66)
		draw_style_box(_zaobl(FAZA_F[ph], 6), Rect2(p.x - 18, p.y - 14, 36, 28))
		_text(p, "L%d" % ph, 16, Color.WHITE, NADPIS)
	# fázový hrebeň
	for ph in [1, 2, 3]:
		draw_line(Vector2(RX - 10, BUS[ph]), Vector2(RX + 12 * SW, BUS[ph]), FAZA_F[ph], 5)
		_text(Vector2(RX - 30, BUS[ph]), "L%d" % ph, 13, FAZA_F[ph], NADPIS)
	# DIN lišta
	draw_rect(Rect2(RX - 14, MY + 40, 12 * SW + 28, 30), Color.hex(0x9aa3abff))
	var obs: Array = h.el.obsadenie()
	var nove: Array = h.inv.keys().filter(func(x): return E.I2M.has(x))
	for s in 12:
		if obs[s] == null:
			var r := Rect2(RX + s * SW + 2, MY + 4, SW - 4, MH - 8)
			var c := Color(0.95, 0.82, 0.13, 0.9) if not nove.is_empty() else Color.hex(0x7d838aff)
			_carkovany(r, c)
	for m in h.mods:
		_modul(m)
	# lišty N a PE
	draw_style_box(_zaobl(Color.hex(0x2f6fd6ff), 6), Rect2(RX, N_Y, 12 * SW, 24))
	_text(Vector2(RX + 40, N_Y + 12), "lišta N", 15, Color.WHITE, NADPIS)
	draw_style_box(_zaobl(Color.hex(0x2fa84aff), 6), Rect2(RX, PE_Y, 12 * SW, 24))
	for k in 24:
		draw_rect(Rect2(RX + k * SW / 2 + 6, PE_Y, SW / 4, 24), Color.hex(0xf1d220ff))
	_text(Vector2(RX + 40, PE_Y + 12), "lišta PE", 15, Color.BLACK, NADPIS)
	for x in range(0, 12):
		draw_circle(Vector2(RX + 120 + x * 36, N_Y + 12), 6, Color.hex(0xc4c8ccff))
		draw_circle(Vector2(RX + 120 + x * 36, PE_Y + 12), 6, Color.hex(0xc4c8ccff))
	# meranie
	if meranie:
		var B := _body()
		for id in B:
			var vyb: bool = id == mA or id == mB
			draw_circle(B[id], 12 if vyb else 9, Color(1, 0.85, 0.15, 0.95) if vyb else Color(1, 0.85, 0.15, 0.45))
			draw_arc(B[id], 12 if vyb else 9, 0, TAU, 20, Color.BLACK, 2)
		if mA != null and mB != null and B.has(mA) and B.has(mB):
			draw_line(B[mA], B[mB], Color(0.1, 0.1, 0.1, 0.5), 3)
		# skúšačka s displejom
		var tr := Rect2(SIRKA - 250, 18, 220, 96)
		draw_style_box(_zaobl(Color.hex(0xf2cf1dff), 18), tr)
		draw_style_box(_zaobl(Color.hex(0x16241bff), 8), Rect2(tr.position + Vector2(14, 14), Vector2(130, 68)))
		var txt := "— V" if volt == null else "%d V" % volt
		_text(tr.position + Vector2(79, 48), txt, 34, Color(0.5, 1, 0.6) if (volt == null or volt == 0) else Color(1, 0.45, 0.35), NADPIS)
		_text(tr.position + Vector2(184, 48), "SKÚŠAČKA", 14, Color.BLACK, NADPIS)


func _carkovany(r: Rect2, c: Color) -> void:
	var b := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y), r.position]
	for i in 4:
		var a: Vector2 = b[i]
		var e: Vector2 = b[i + 1]
		var d := a.distance_to(e)
		var k := 0.0
		while k < d:
			draw_line(a.lerp(e, k / d), a.lerp(e, min(k + 6, d) / d), c, 2)
			k += 11


func _modul(m: Dictionary) -> void:
	var w: int = E.MT[m["t"]]["w"]
	var x0: float = RX + m["slot"] * SW
	var r := Rect2(x0 + 2, MY, w * SW - 4, MH)
	var sb := _zaobl(Color.hex(0xf4f2ecff), 6)
	sb.border_color = Color(0, 0, 0, 0.35)
	sb.set_border_width_all(2)
	draw_style_box(sb, r)
	# páčka
	var zap: bool = h.hlavny if m["t"] == "main" else m["on"]
	var pk := Rect2(r.get_center().x - 9, MY + (22 if zap else 46), 18, 30)
	draw_style_box(_zaobl(Color.hex(0xc8372dff) if m["t"] == "main" else Color.hex(0x222222ff), 4), pk)
	draw_rect(Rect2(r.get_center().x - 14, MY + 18, 28, 62), Color(0, 0, 0, 0.15), false, 2)
	_text(Vector2(r.get_center().x, MY + 92), E.MT[m["t"]]["lab"], 14, Color.hex(0x1b1c1eff), NADPIS)
	if m["t"] in ["rcbo", "rcbo3"]:
		draw_circle(Vector2(r.end.x - 10, MY + 12), 5, Color.hex(0xf1d220ff))
	draw_rect(Rect2(r.position.x + 4, MY + 100, r.size.x - 8, 5), Color.hex(0x2fa84aff) if zap else Color.hex(0xc8372dff))
	# vstupy z hrebeňa
	if m["t"] != "main":
		for p in E.MT[m["t"]]["ph"]:
			var px := _mx(m, p)
			var f: int = int(m["in"][p])
			if f > 0:
				draw_line(Vector2(px, MY + 4), Vector2(px, BUS[f]), FAZA_F[f], 4)
				draw_circle(Vector2(px, BUS[f]), 5, Color.hex(0xd4d8dcff))
			elif m.get("inv", false):
				draw_arc(Vector2(px, MY + 6), 10, 0, TAU, 20, Color.hex(0xf1d220ff), 2)
		if m["t"] in ["rcbo", "rcbo3"]:
			var nx: float = r.end.x - 10
			if m.get("nin", true):
				draw_line(Vector2(nx, MY + 4), Vector2(nx, MY - 26), Color.hex(0x2f6fd6ff), 4)
				_text(Vector2(nx, MY - 34), "N", 13, Color.hex(0x2f6fd6ff), NADPIS)
			else:
				draw_arc(Vector2(nx, MY + 6), 10, 0, TAU, 20, Color.hex(0x2f6fd6ff), 2)
	else:
		for ph in [1, 2, 3]:
			var px := _mx(m, ph - 1)
			draw_line(Vector2(80 + (ph - 1) * 46, 80), Vector2(px, MY + 4), FAZA_F[ph], 3)
	# výstupy
	for p in E.MT[m["t"]]["ph"]:
		var px := _mx(m, p)
		draw_circle(Vector2(px, MY + MH - 2), 6, Color.hex(0xc4c8ccff))
	# čo napája
	var mena: Array = []
	for c in h.el.obvody():
		if h.el.modul_obvodu(c) == m:
			mena.append(c["n"])
	if m["t"] == "main":
		mena = ["hlavný vypínač"]
	var t: String = ", ".join(mena) if mena.size() else str(m.get("lbl", ""))
	if t != "":
		draw_set_transform(Vector2(r.get_center().x + 4, MY + MH + 18), PI / 2.6)
		draw_string(PISMO, Vector2.ZERO, t.substr(0, 22), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.hex(0x3a3d42ff))
		draw_set_transform(Vector2.ZERO)


func _modul_pod(p: Vector2) -> Variant:
	for m in h.mods:
		var w: int = E.MT[m["t"]]["w"]
		var r := Rect2(RX + m["slot"] * SW + 2, MY + 14, w * SW - 4, MH - 20)
		if r.has_point(p):
			return m
	return null


func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = e.position
	accept_event()
	if meranie:
		var B := _body()
		var naj = null
		var nd := 20.0
		for id in B:
			if B[id].distance_to(p) < nd:
				nd = B[id].distance_to(p)
				naj = id
		if naj == null:
			return
		if mA == null or (mA != null and mB != null):
			mA = naj
			mB = null
			volt = null
		elif naj != mA:
			mB = naj
			var body: Array = h.el.meracie_body()
			var a = null
			var b = null
			for x in body:
				if x["id"] == mA:
					a = x
				if x["id"] == mB:
					b = x
			if a and b:
				volt = h.el.zmeraj(a, b)
		queue_redraw()
		zmena.emit()
		return
	# vstupy nových ističov (prepojenie na hrebeň)
	for m in h.mods:
		if not m.get("inv", false):
			continue
		for ph in E.MT[m["t"]]["ph"]:
			if Vector2(_mx(m, ph), MY + 6).distance_to(p) < 14:
				if h.el.bezpecny_panel():
					m["in"][ph] = (int(m["in"][ph]) % 3) + 1
					h.zv.hraj("cvak", -8.0, 0.7)
					zmena.emit()
				queue_redraw()
				return
		if m["t"] in ["rcbo", "rcbo3"]:
			var nx: float = RX + m["slot"] * SW + E.MT[m["t"]]["w"] * SW - 12
			if Vector2(nx, MY + 6).distance_to(p) < 14:
				if h.el.bezpecny_panel():
					m["nin"] = not m.get("nin", false)
					zmena.emit()
				queue_redraw()
				return
	var mm = _modul_pod(p)
	if mm != null:
		h.prepni_istic(mm["id"])
		queue_redraw()
		zmena.emit()
		return
	# voľné miesto: osadiť istič z inventára
	if p.y > MY and p.y < MY + MH:
		var s := int((p.x - RX) / SW)
		if s >= 0 and s < 12:
			var nove: Array = h.inv.keys().filter(func(x): return E.I2M.has(x))
			if nove.is_empty():
				return
			var pr: String = h.sel if h.sel in nove else nove[0]
			if not s in h.el.volne_sloty(E.I2M[pr]):
				h.ui.oznam("Sem sa %s nezmestí." % h.IT[pr]["n"])
				return
			if not h.el.bezpecny_panel():
				return
			h.el.osad(pr, s)
			h.zv.hraj("montaz", -6.0)
			h.ui.oznam("Osadené na pozícii %d. Klikni na jeho žltý krúžok hore a prepoj ho na fázu L1, L2 alebo L3." % (s + 1), 4.5)
			queue_redraw()
			zmena.emit()
