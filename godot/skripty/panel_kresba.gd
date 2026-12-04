extends Control
## Vnútro rozvádzača nakreslené presne ako v pôvodnej hre (rovnaké súradnice,
## farby a tvary): prívodná svorkovnica, hlavný vypínač, fázové lišty L1–L3,
## DIN lišta s prístrojmi (svorky 1/2, páčka, indikátor) a lišty N a PE.
## Tvary sa skladajú do SVG a vykreslia naraz, texty sa kreslia písmom Barlow.
## Klik na prístroj ho zapne/vypne, klik na vstup nového ističa ho prepojí na fázu,
## klik na voľné miesto osadí istič z inventára. V režime merania sa klikajú dva body.

const E := preload("res://skripty/elektrina.gd")
const F8 := preload("res://pisma/Barlow-ExtraBold.ttf")
const F7 := preload("res://pisma/Barlow-SemiBold.ttf")
const FC := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")
const NADPIS := FC

const S := 1.9                    # mierka: pôvodná kresba má šírku 360
const RX := 20.0
const SW := 320.0 / 12.0
const MY := 120.0
const BUSY := [0.0, 78.0, 94.0, 110.0]
const PHC := ["", "#a0622d", "#1f1f1f", "#8a9096"]

var h
var meranie := false:
	set(v):
		meranie = v
		_velkost()
var mA = null
var mB = null
var volt = null
signal zmena

var _tex: Texture2D
var _texty: Array = []
var _vyska := 330.0


func nastav(hra) -> void:
	h = hra
	_velkost()


func _velkost() -> void:
	_vyska = 410.0 if meranie else 330.0
	custom_minimum_size = Vector2(360.0, _vyska) * S


# --- geometria (pôvodné súradnice) ---------------------------------------------

func _isR(m: Dictionary) -> bool:
	return m["t"] in ["rcbo", "rcbo3"]


func _pw(m: Dictionary) -> float:
	return SW if _isR(m) else E.MT[m["t"]]["w"] * SW / E.MT[m["t"]]["ph"]


func _mx(m: Dictionary, p: int) -> float:
	return RX + m["slot"] * SW + (p + 0.5) * _pw(m)


func _nx(m: Dictionary) -> float:
	return _mx(m, E.MT[m["t"]]["ph"])


func _main() -> Dictionary:
	for m in h.mods:
		if m["t"] == "main":
			return m
	return {"id": "main", "t": "main", "slot": 0, "in": [1, 2, 3], "on": true}


func _zap(m: Dictionary) -> bool:
	return h.hlavny if m["t"] == "main" else bool(m["on"])


func _body() -> Dictionary:
	# meracie body (v pôvodných súradniciach)
	var o := {}
	var mn := _main()
	for ph in [1, 2, 3]:
		o["IN%d" % ph] = Vector2(_mx(mn, ph - 1), 40)
	for m in h.mods:
		for p in E.MT[m["t"]]["ph"]:
			o["o:%s:%d" % [m["id"], p]] = Vector2(_mx(m, p), MY + (70.0 if m["t"] == "main" else 72.0))
	o["N"] = Vector2(106, 288)
	o["PE"] = Vector2(254, 288)
	return o


# --- skladanie SVG ---------------------------------------------------------------

func _t(x: float, y: float, txt: String, vel: float, farba: String, f: Font = F8, zarov := "middle") -> void:
	_texty.append([Vector2(x, y), txt, vel, Color.html(farba), f, zarov])


func _f(v: float) -> String:
	return str(snappedf(v, 0.01))


func _rect(x: float, y: float, w: float, hh: float, rx: float, fill: String, stroke := "", sw := 1.0, extra := "") -> String:
	return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s"%s%s/>' % [_f(x), _f(y), _f(w), _f(hh), _f(rx), fill, (' stroke="%s" stroke-width="%s"' % [stroke, _f(sw)]) if stroke != "" else "", extra]


func _kruh(x: float, y: float, r: float, fill: String, stroke := "", sw := 1.0, extra := "") -> String:
	return '<circle cx="%s" cy="%s" r="%s" fill="%s"%s%s/>' % [_f(x), _f(y), _f(r), fill, (' stroke="%s" stroke-width="%s"' % [stroke, _f(sw)]) if stroke != "" else "", extra]


func _cesta(d: String, stroke: String, w: float, extra := "") -> String:
	return '<path d="%s" stroke="%s" stroke-width="%s" fill="none" stroke-linejoin="round"%s/>' % [d, stroke, _f(w), extra]


func _zz(d: String, w: float) -> String:
	# zelenožltý vodič
	return _cesta(d, "#2fa84a", w, ' stroke-linecap="round"') + _cesta(d, "#f1d220", w, ' stroke-dasharray="9 9"')


func _pruhy(x0: float, x1: float, y0: float, hh: float) -> String:
	# zelenožlté šikmé pruhy lišty PE (orezané na obdĺžnik)
	var o := ""
	var x := 0.0
	o = _rect(x0, y0, x1 - x0, hh, 4, "#2fa84a")
	x = x0 - hh
	while x < x1:
		var pts: Array = []
		for q in [Vector2(x, y0 + hh), Vector2(x + 6, y0 + hh), Vector2(x + 6 + hh, y0), Vector2(x + hh, y0)]:
			pts.append(Vector2(clamp(q.x, x0 + 2, x1 - 2), q.y))
		o += '<polygon points="%s" fill="#f1d220"/>' % " ".join(pts.map(func(v): return _f(v.x) + "," + _f(v.y)))
		x += 12
	return o


func _supply() -> String:
	var mn := _main()
	var o := _cesta("M15 12 L15 292 L40 292", "#2f6fd6", 4.6) + _zz("M11 12 L11 312 L180 312 L180 292 L188 292", 4.6)
	o += _rect(6, 0, 98, 13, 5, "#34373c") + _rect(110, 0, 112, 14, 7, "#1f9d55")
	_t(166, 11, "Prívod CYKY 5×6", 10, "#ffffff", F7)
	o += _rect(22, 26, 82, 34, 5, "#4a1f1c", "#e5483b", 2)
	for i in 3:
		var ph := i + 1
		var x := _mx(mn, i)
		o += _cesta("M%s 12 L%s 36" % [_f(x), _f(x)], PHC[ph], 4.6)
		o += _cesta("M%s 52 L%s %s" % [_f(x), _f(x), _f(MY - 46)], PHC[ph], 4.6)
		o += _kruh(x, 40, 6, "#c4c8cc", "#555", 1)
		o += '<line x1="%s" y1="40" x2="%s" y2="40" stroke="#555" stroke-width="2" transform="rotate(45 %s 40)"/>' % [_f(x - 4), _f(x + 4), _f(x)]
		_t(x, 56, "L%d" % ph, 8, "#ffd0cb", F7)
	o += '<path d="M118 31l9 16h-18z" fill="#f1d220" stroke="#15171a" stroke-width="1.2"/><path d="M119 35l-3.5 6h3l-1.8 4.5 4.6-6.5h-3z" fill="#15171a"/>'
	_t(134, 40, "PRÍVODNÁ SVORKOVNICA", 11, "#b3261e", FC, "start")
	_t(134, 53, "vždy pod napätím – nesiahať", 9.5, "#b3261e", F7, "start")
	return o


func _bus() -> String:
	var o := ""
	var x0 := RX + 3 * SW
	var mn := _main()
	for ph in [1, 2, 3]:
		var ox := _mx(mn, ph - 1)
		var rx: float = x0 + 15 + (ph - 1) * 6
		var yb: float = MY + 80 + (3 - ph) * 5
		o += _cesta("M%s %s L%s %s L%s %s L%s %s" % [_f(ox), _f(MY + 70), _f(ox), _f(yb), _f(rx), _f(yb), _f(rx), _f(BUSY[ph])], PHC[ph], 3.4)
	_t(x0 + 28, BUSY[1] - 9, "FÁZOVÉ LIŠTY – sem prepoj vstup každého ističa", 8.5, "#3b3f45", F7, "start")
	for ph in [1, 2, 3]:
		var y: float = BUSY[ph]
		o += _rect(x0 + 10, y - 5, 340 - x0 - 10, 10, 2, PHC[ph], "rgba(0,0,0,0.55)")
		for sl in range(4, 11):
			o += _kruh(RX + (sl + 0.5) * SW, y, 2.4, "#0d0f12", "#5c5f63", 0.6)
		o += _kruh(x0 + 15 + (ph - 1) * 6, y, 3.4, "#d4d8dc", "#333", 1)
		o += _rect(302, y - 5, 38, 10, 2, "#000000", "", 1, ' fill-opacity="0.35"')
		_t(321, y + 3.2, "L%d lišta" % ph, 8, "#ffffff", F8)
	return o


func _modul(m: Dictionary, x: float, y: float) -> String:
	var w: float = E.MT[m["t"]]["w"] * SW - 2
	var ph: int = E.MT[m["t"]]["ph"]
	var main: bool = m["t"] == "main"
	var fix: bool = str(m.get("lbl", "")) != ""
	var top := y - 52 if main else y
	var hh := 128.0 if main else 76.0
	var on := _zap(m)
	var o := _rect(x + 1, top, w, hh, 4, "#dcdad3" if fix else "#f4f3ee", "#5f646a", 1)
	if _isR(m):
		var nx := x + (ph + 0.5) * SW
		o += _rect(x + 3, y + 48, w - 4, 5, 0, "#2fa84a") + _kruh(x + w - 6, y + 30, 3.5, "#f1d220", "#555")
		o += _kruh(nx, y + 8, 4.5, "#c4c8cc", "#2f6fd6", 2) + _kruh(nx, y + 72, 5.5, "#c4c8cc", "#2f6fd6", 2)
		_t(nx, y + 20, "N", 8, "#2f6fd6")
	var lw: float = w - 18 if main else min(14.0, w - 8)
	var lx := x + 1 + (w - lw) / 2
	o += _rect(lx, y + 20 if main else y + 24, lw, 30 if main else 24, 3, "#2b2d31")
	var py := (y + 22 if on else y + 36) if main else (y + 26 if on else y + 36)
	o += _rect(lx + 2, py, lw - 4, 12 if main else 10, 2, "#c8372d" if main else "#111111")
	_t(x + 1 + w / 2, y + 64 if main else y + 62, E.MT[m["t"]]["lab"], 8 if w < 30 else 10.5, "#15171a", F7)
	if main:
		_t(x + 1 + w / 2, y - 30, "HLAVNÝ", 9, "#555555", F7)
	for p in ph:
		var px := x + (p + 0.5) * _pw(m)
		if main:
			o += _kruh(px, y - 46, 4.5, "#c4c8cc", "#555") + _kruh(px, y + 70, 5.5, "#c4c8cc", "#555")
		else:
			o += _kruh(px, y + 8, 4.5, "#c4c8cc", "#555") + _kruh(px, y + 72, 5.5, "#c4c8cc", "#555")
		var ty := y - 46 if main else y + 8
		var by := y + 70 if main else y + 72
		var ph0: int = 0 if main else int(m["in"][p])
		if ph0 > 0:
			var pyy := y + 19
			o += _rect(px - 8, pyy - 6, 16, 9, 2.5, ["", "#7a4a24", "#1c1c1c", "#8a8f96"][ph0], "#ffffff", 0.8)
			_t(px, pyy + 1.6, "L%d" % ph0, 7, "#ffffff")
		_t(px + (9.0 if main else 8.3), ty + 2.6, str(2 * p + 1), 7.5, "#15171a")
		_t(px + (9.5 if main else 9.2), by + 2.6, str(2 * p + 2), 7.5, "#15171a")
	if _isR(m):
		var nx2 := x + (ph + 0.5) * SW
		_t(nx2 + 9, y + 74.6, "N", 7.5, "#2f6fd6")
		_t(x + w - 6, y + 42, "T", 6, "#333333")
	var ix := x + 1 + w / 2
	var iy := y - 12 if main else y + 50
	o += _rect(ix - 4, iy, 8, 4, 1.5, "#d23a2e" if on else "#2fa84a", "#333", 0.6)
	return o


func _nj() -> String:
	var o := ""
	var i := 0
	for m in h.mods:
		if not (_isR(m) and m.get("nin", true)):
			continue
		var x := _nx(m)
		var yy := MY - 3 + i * 2
		var xr := 343.0 - i * 4
		var yb := 308.0 + i * 3
		var xe := 150.0 - i * 12
		var d := "M%s %s L%s %s L%s %s L%s %s L%s %s L%s 300" % [_f(x), _f(MY + 8), _f(x), _f(yy), _f(xr), _f(yy), _f(xr), _f(yb), _f(xe), _f(yb), _f(xe)]
		o += _cesta(d, "#1d4fa8", 5) + _cesta(d, "#2f6fd6", 3.2) + _kruh(x, MY + 8, 3.4, "#d4d8dc", "#222")
		i += 1
	return o


func _lista(id: String, x0: float, x1: float, y: float) -> String:
	var pe := id == "PE"
	var used := 0
	for k in h.el.tp("panel"):
		if str(h.el.tp("panel")[k]) == id:
			used += 1
	var o := (_pruhy(x0, x1, y - 10, 20) if pe else _rect(x0, y - 10, x1 - x0, 20, 4, "#2f6fd6")) + _rect(x0, y - 10, x1 - x0, 20, 4, "none", "#000000", 1, ' stroke-opacity="0.5"')
	var i := 0
	var x := x0 + 14
	while x < x1 - 26:
		o += _kruh(x, y - 4, 4, "#d4d8dc", "#444")
		o += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#444" stroke-width="1.6" transform="rotate(%d %s %s)"/>' % [_f(x - 3), _f(y - 4), _f(x + 3), _f(y - 4), 45 if i < used else 0, _f(x), _f(y - 4)]
		o += _rect(x - 3.5, y + 1, 7, 7, 2, "#0d0f12", "#5c5f63", 0.8)
		x += 16
		i += 1
	o += _rect(x1 - 24, y - 8, 21, 16, 3, "#000000", "", 1, ' fill-opacity="0.55"')
	_t(x1 - 13.5, y + 4.5, "PE" if pe else "N", 12, "#ffffff", FC)
	return o


func _svg() -> String:
	_texty = []
	var o := '<svg xmlns="http://www.w3.org/2000/svg" width="360" height="%s" viewBox="0 0 360 %s">' % [_f(_vyska), _f(_vyska)]
	o += _rect(8, 20, 344, 300, 14, "#d3cdbf", "#8f8a7d", 2)
	o += _supply()
	o += _rect(RX, MY + 32, 320, 10, 0, "#9aa3ab")
	# vstupy ističov z fázových líšt (pod lištami a prístrojmi)
	var jl := ""
	for m in h.mods:
		if m["t"] == "main":
			continue
		for p in E.MT[m["t"]]["ph"]:
			var f: int = int(m["in"][p])
			if f > 0:
				var px := _mx(m, p)
				jl += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="%s" stroke-width="3.2"/>' % [_f(px), _f(MY + 6), _f(px), _f(BUSY[f]), PHC[f]]
	o += jl + _bus()
	# voľné miesta na DIN lište
	var obs: Array = h.el.obsadenie()
	var nove: bool = not h.inv.keys().filter(func(x): return E.I2M.has(x) and int(h.inv[x]) > 0).is_empty()
	for sl in range(4, 12):
		if obs[sl] == null:
			o += _rect(RX + sl * SW + 2, MY + 4, SW - 4, 70, 3, "#ffffff", "#f1d220" if nove else "#7d838a", 2 if nove else 1, ' fill-opacity="0.03" stroke-dasharray="4 4"')
	for m in h.mods:
		o += _modul(m, RX + m["slot"] * SW, MY)
	for m in h.mods:
		if m["t"] == "main":
			continue
		for p in E.MT[m["t"]]["ph"]:
			var f2: int = int(m["in"][p])
			var px2 := _mx(m, p)
			if f2 > 0:
				o += _kruh(px2, BUSY[f2], 3.6, "#d4d8dc", "#222")
				o += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#222" stroke-width="1.2" transform="rotate(45 %s %s)"/>' % [_f(px2 - 2.5), _f(BUSY[f2]), _f(px2 + 2.5), _f(BUSY[f2]), _f(px2), _f(BUSY[f2])]
			elif m.get("inv", false):
				o += _kruh(px2, MY + 8, 8, "none", "#f1d220", 2, ' stroke-dasharray="3 3"')
		if _isR(m) and m.get("inv", false) and not m.get("nin", false):
			o += _kruh(_nx(m), MY + 8, 8, "none", "#2f6fd6", 2.2, ' stroke-dasharray="3 3"')
	o += _lista("N", 40, 172, 292) + _lista("PE", 188, 320, 292)
	o += _nj()
	return o + "</svg>"


func _draw() -> void:
	var img := Image.new()
	if img.load_svg_from_string(_svg(), S) == OK:
		_tex = ImageTexture.create_from_image(img)
	if _tex:
		draw_texture(_tex, Vector2.ZERO)
	for t in _texty:
		var f: Font = t[4]
		var vel := int(round(t[2] * S))
		var w := f.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel).x
		var p: Vector2 = t[0] * S
		if t[5] == "middle":
			p.x -= w / 2
		draw_string(f, p, t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel, t[3])
	if meranie:
		var B := _body()
		for id in B:
			var vyb: bool = id == mA or id == mB
			var bp: Vector2 = B[id] * S
			draw_circle(bp, 12 if vyb else 9, Color(1, 0.85, 0.15, 0.95) if vyb else Color(1, 0.85, 0.15, 0.5))
			draw_arc(bp, 12 if vyb else 9, 0, TAU, 20, Color.BLACK, 2)
		if mA != null and mB != null and B.has(mA) and B.has(mB):
			draw_line(B[mA] * S, B[mB] * S, Color(0.1, 0.1, 0.1, 0.55), 3)
		# skúšačka s displejom pod rozvádzačom
		var tr := Rect2(Vector2(60, 334) * S, Vector2(240, 70) * S)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.hex(0xf2cf1dff)
		sb.set_corner_radius_all(int(18 * S))
		draw_style_box(sb, tr)
		var sd := StyleBoxFlat.new()
		sd.bg_color = Color.hex(0x16241bff)
		sd.set_corner_radius_all(10)
		draw_style_box(sd, Rect2(tr.position + Vector2(14, 12) * S, Vector2(130, 46) * S))
		var txt := "— V" if volt == null else "%d V" % volt
		var vel2 := int(30 * S)
		var w2 := FC.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, vel2).x
		draw_string(FC, tr.position + Vector2(79 * S - w2 / 2, 47 * S), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, vel2, Color(0.5, 1, 0.6) if (volt == null or volt == 0) else Color(1, 0.45, 0.35))
		draw_string(FC, tr.position + Vector2(158, 42) * S, "SKÚŠAČKA", HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * S), Color.BLACK)


func _modul_pod(q: Vector2) -> Variant:
	for m in h.mods:
		var w: float = E.MT[m["t"]]["w"] * SW - 2
		var main: bool = m["t"] == "main"
		var r := Rect2(RX + m["slot"] * SW + 1, MY - 52 if main else MY + 14, w, 128 if main else 62)
		if r.has_point(q):
			return m
	return null


func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = e.position / S   # v pôvodných súradniciach
	accept_event()
	if meranie:
		var B := _body()
		var naj = null
		var nd := 13.0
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
			if Vector2(_mx(m, ph), MY + 8).distance_to(p) < 11:
				if h.el.bezpecny_panel():
					m["in"][ph] = (int(m["in"][ph]) % 3) + 1
					h.zv.hraj("cvak", -8.0, 0.7)
					zmena.emit()
				queue_redraw()
				return
		if m["t"] in ["rcbo", "rcbo3"]:
			var nx: float = _nx(m)
			if Vector2(nx, MY + 8).distance_to(p) < 11:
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
	if p.y > MY and p.y < MY + 76:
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
