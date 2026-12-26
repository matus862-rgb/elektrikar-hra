extends RefCounted
## Murovaná autobusová zastávka: rovnaká stojí v dedine aj vo vedľajšej úlohe „Svetlo na zastávke“.
## Miestne súradnice: vnútorná strana zadnej steny je na z = 0, otvorená strana mieri do +Z.
## Staviteľ m je miestnosť alebo dedina (majú rovnaké kvader/valec/skupina).

const JZ := preload("res://skripty/jazyk.gd")
const Z := preload("res://skripty/zdroje.gd")
const TV := preload("res://skripty/tvary.gd")
const PISMO := preload("res://pisma/BarlowCondensed-SemiBold.ttf")

static var _hv: ArrayMesh = null
static var _drobne := 0.0       # písmo cestovného poriadku sa kreslí, len keď je hráč pri ňom


static func _mat(c: int, drs := 0.7, kov := 0.0) -> StandardMaterial3D:
	return TV.mat(c, drs) if kov <= 0.0 else TV.kov(c, drs)


static func _sada(id: String, w: float, h: float, farba: Color) -> Material:
	return Z.material_sady(id, Vector2(w, h), farba) if Z.ma_sadu(id) else _mat(farba.to_rgba32() >> 8, 0.85)


## w = šírka, hl = hĺbka, v = svetlá výška. Vráti {"hviezda": uzol, "prekazky": [AABB v miestnych súradniciach]}.
static func postav(m, g: Node3D, w: float, hl: float, v: float, svieti_hviezda := false, znacka_vpravo := false) -> Dictionary:
	var om := _sada("painted_plaster_wall", w * 0.5, v * 0.5, Color(0.86, 0.83, 0.74))
	var omb := _sada("painted_plaster_wall", hl * 0.5, v * 0.5, Color(0.86, 0.83, 0.74))
	var beton := _sada("concrete_floor_worn_001", w * 0.4, hl * 0.4, Color(0.78, 0.77, 0.74))
	var modra := _sada("painted_plaster_wall", w * 0.5, 0.5, Color(0.2, 0.36, 0.5))
	var cervena := _mat(0x9a2f26, 0.75)
	var plech := _mat(0x4a5056, 0.45, 1.0)
	var sx := w * 0.5
	var prek: Array = []
	# podlaha a zadná stena
	m.kvader(w + 0.5, 0.1, hl + 0.5, beton, Vector3(0, -0.046, hl * 0.5 + 0.05), g, false)
	m.kvader(w, v, 0.2, om, Vector3(0, v * 0.5, -0.1), g)
	# olejový náter do výšky pása a linka
	m.kvader(w - 0.4, 1.05, 0.003, modra, Vector3(0, 0.53, 0.0015), g, false)
	m.kvader(w - 0.4, 0.035, 0.004, cervena, Vector3(0, 1.075, 0.002), g, false)
	# bočné steny s okienkom
	for s in [-1.0, 1.0]:
		var x: float = s * (sx - 0.1)
		m.kvader(0.2, 1.05, hl, omb, Vector3(x, 0.525, hl * 0.5), g)
		m.kvader(0.2, v - 1.95, hl, omb, Vector3(x, 1.95 + (v - 1.95) * 0.5, hl * 0.5), g)
		m.kvader(0.2, 0.9, 0.5, omb, Vector3(x, 1.5, 0.25), g)
		m.kvader(0.2, 0.9, 0.35, omb, Vector3(x, 1.5, hl - 0.175), g)
		m.kvader(0.26, 0.035, hl - 0.82, beton, Vector3(x, 1.065, (0.5 + hl - 0.35) * 0.5), g, false)
		m.kvader(0.003, 1.05, hl, modra, Vector3(x - s * 0.1015, 0.53, hl * 0.5), g, false)
		m.kvader(0.004, 0.035, hl, cervena, Vector3(x - s * 0.102, 1.075, hl * 0.5), g, false)
		prek.append(AABB(Vector3(x - 0.12, 0, 0), Vector3(0.24, v, hl)))
	# strecha: betónová doska, plechové lemovanie a názov zastávky do cesty
	m.kvader(w + 0.6, 0.16, hl + 0.75, _sada("concrete_floor_worn_001", w * 0.4, 0.8, Color(0.6, 0.6, 0.58)), Vector3(0, v + 0.082, hl * 0.5 + 0.075), g)
	m.kvader(w + 0.66, 0.24, 0.03, plech, Vector3(0, v + 0.1, hl + 0.46), g)
	for s in [-1.0, 1.0]:
		m.kvader(0.03, 0.24, hl + 0.8, plech, Vector3(s * (sx + 0.32), v + 0.1, hl * 0.5 + 0.075), g)
	_text(g, "LIPOVEC · " + JZ.t("škola").to_upper(), Vector3(0, v + 0.1, hl + 0.478), 0.17, Color(0.95, 0.94, 0.88))
	# lavička: drevené laty na murovaných pätkách
	var lat := _sada("weathered_brown_planks", 1.6, 0.12, Color(0.72, 0.56, 0.42))
	var lx := w * 0.12
	var dl := w * 0.44
	for i in 3:
		m.kvader(dl, 0.035, 0.115, lat, Vector3(lx, 0.45, 0.14 + i * 0.128), g)
	for s in [-1.0, 1.0]:
		m.kvader(0.12, 0.43, 0.36, om, Vector3(lx + s * (dl * 0.5 - 0.25), 0.215, 0.27), g)
	prek.append(AABB(Vector3(lx - dl * 0.5, 0, 0), Vector3(dl, 0.48, 0.46)))
	_poriadok(m, g, Vector3(w * 0.27, 1.62, 0.0))
	# odpadkový kôš na bočnej stene a stĺpik so značkou zastávky
	var ks := Vector3(sx - 0.42, 0.0, hl - 0.32)
	var zel := TV.plast(0x2f5b3a, 0.5, 0.25)
	var tm := _mat(0x111213, 0.95)
	TV.lathe(g, [[0.0, 0.2], [0.128, 0.2], [0.136, 0.206], [0.142, 0.24], [0.15, 0.66], [0.157, 0.672], [0.161, 0.684], [0.157, 0.696], [0.149, 0.692], [0.145, 0.67], [0.138, 0.5]], zel, ks, Vector3.ZERO, 40)
	TV.cy(g, 0.14, 0.138, 0.004, tm, ks + Vector3(0, 0.52, 0), Vector3.ZERO, 32)
	for i in 18:                                    # zvislé prelisy
		var u := TAU * i / 18.0
		var l := TV.rb(g, 0.012, 0.36, 0.006, 0.0025, zel, ks + Vector3(sin(u) * 0.148, 0.45, cos(u) * 0.148))
		l.rotation = Vector3(0.0, u, 0.0)
	TV.lathe(g, [[0.0, 0.0], [0.075, 0.0], [0.075, 0.008], [0.026, 0.012], [0.023, 0.02], [0.023, 0.2], [0.0, 0.2]], plech, ks, Vector3.ZERO, 24)
	for i in 4:
		TV.cy(g, 0.007, 0.007, 0.007, plech, ks + Vector3(cos(i * PI / 2 + 0.78) * 0.055, 0.0115, sin(i * PI / 2 + 0.78) * 0.055), Vector3.ZERO, 6)
	# v koši pokrčený papier a téglik
	var pap := _mat(0xe6e2d8, 0.9)
	for q in [[-0.05, 0.03, 0.05], [0.055, -0.05, 0.042], [0.02, 0.07, 0.036]]:
		var sm := SphereMesh.new()
		sm.radius = q[2]
		sm.height = q[2] * 1.7
		sm.radial_segments = 7
		sm.rings = 4
		TV.mi(g, sm, pap, ks + Vector3(q[0], 0.545, q[1]), Vector3(q[0] * 20.0, q[1] * 30.0, 0.4))
	TV.lathe(g, [[0.0, 0.0], [0.024, 0.0], [0.034, 0.088], [0.036, 0.09], [0.033, 0.088], [0.023, 0.004], [0.0, 0.004]], TV.plast(0xb23a2c, 0.5, 0.2), ks + Vector3(0.05, 0.545, 0.03), Vector3(0.7, 0.2, 0.5), 20)
	prek.append(AABB(ks - Vector3(0.17, 0, 0.17), Vector3(0.34, 0.75, 0.34)))
	var st := Vector3((sx + 0.55) * (1.0 if znacka_vpravo else -1.0), 0.0, hl + 0.25)
	m.valec(0.03, 2.75, _mat(0xa9afb4, 0.35, 1.0), st + Vector3(0, 1.375, 0), g)
	m.kvader(0.5, 0.5, 0.012, _mat(0x1d4fa0, 0.45), st + Vector3(0, 2.45, 0.035), g)
	m.kvader(0.38, 0.38, 0.004, _mat(0xf2f1ec, 0.5), st + Vector3(0, 2.45, 0.043), g, false)
	_autobus(m, g, st + Vector3(0, 2.45, 0.047))
	prek.append(AABB(st - Vector3(0.06, 0, 0.06), Vector3(0.12, 2.6, 0.12)))
	# vianočná hviezda na okraji strechy
	var hv := Node3D.new()
	hv.name = "Hviezda"
	g.add_child(hv)
	hv.position = Vector3(sx - 0.7, v + 0.52, hl + 0.4)
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(0.85, 0.7, 0.25)
	hm.metallic = 0.3
	hm.roughness = 0.45
	hm.emission = Color(1.0, 0.8, 0.32)
	hm.emission_enabled = svieti_hviezda
	hm.emission_energy_multiplier = 2.6
	TV.mi(hv, _hviezda(0.34, 0.145, 0.09), hm, Vector3.ZERO)
	m.valec(0.012, 0.4, plech, hv.position - Vector3(0, 0.34, 0.02), g)
	return {"hviezda": hv, "prekazky": prek}


## Zažne alebo zhasne hviezdu (keď ide prúd do jej zásuvky).
static func hviezda_svieti(hv: Node3D, ano: bool) -> void:
	for x in hv.find_children("*", "MeshInstance3D", true, false):
		(x.material_override as StandardMaterial3D).emission_enabled = ano
	var l: OmniLight3D = hv.get_node_or_null("Svetlo")
	if l == null and ano:
		l = OmniLight3D.new()
		l.name = "Svetlo"
		l.light_color = Color(1.0, 0.82, 0.45)
		l.light_energy = 0.9
		l.omni_range = 4.5
		l.position = Vector3(0, 0, 0.35)
		hv.add_child(l)
	if l:
		l.visible = ano


static func _text(g: Node3D, t: String, p: Vector3, vyska: float, farba: Color, rot := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = PISMO
	l.font_size = 96
	l.pixel_size = vyska / 96.0
	l.modulate = farba
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.position = p
	l.rotation = rot
	if _drobne > 0.0:
		l.set_meta("dosah", _drobne)
		l.visibility_range_end = _drobne
	g.add_child(l)
	return l


## Zasklený cestovný poriadok.
static func _poriadok(m, g: Node3D, p: Vector3) -> void:
	var ram := _mat(0x5b6167, 0.4, 1.0)
	m.kvader(0.52, 0.72, 0.022, ram, p + Vector3(0, 0, 0.013), g, false)
	m.kvader(0.47, 0.67, 0.003, _mat(0xf4f1e6, 0.9), p + Vector3(0, 0, 0.0255), g, false)
	m.kvader(0.47, 0.105, 0.001, _mat(0x1d4fa0, 0.8), p + Vector3(0, 0.282, 0.0275), g, false)
	_drobne = 9.0
	_text(g, JZ.t("CESTOVNÝ PORIADOK"), p + Vector3(0, 0.297, 0.0285), 0.04, Color(1, 1, 1))
	_text(g, "Lipovec – Štiavnik – Hrabovo", p + Vector3(0, 0.255, 0.0285), 0.026, Color(0.85, 0.9, 1.0))
	var casy := [["4", "52"], ["5", "18   45"], ["6", "05   22   48"], ["7", "10   20   55"], ["8", "30"], ["10", "15"], ["12", "40"], ["13", "25   55"], ["14", "20   50"], ["15", "35"], ["17", "05"], ["19", "40"], ["22", "35"]]
	for i in casy.size():
		var y: float = p.y + 0.2 - i * 0.0385
		var l := _text(g, casy[i][0], Vector3(p.x - 0.17, y, p.z + 0.0285), 0.03, Color(0.1, 0.2, 0.45))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var l2 := _text(g, casy[i][1], Vector3(p.x - 0.125, y, p.z + 0.0285), 0.03, Color(0.12, 0.12, 0.12))
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_drobne = 0.0
	var sk := StandardMaterial3D.new()
	sk.albedo_color = Color(0.8, 0.9, 1.0, 0.07)
	sk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sk.roughness = 0.06
	m.kvader(0.48, 0.68, 0.002, sk, p + Vector3(0, 0, 0.032), g, false)


## Obrázok autobusu na značke (z jednoduchých plôšok).
static func _autobus(m, g: Node3D, p: Vector3) -> void:
	var c := _mat(0x15171a, 0.7)
	var b := _mat(0xf2f1ec, 0.5)
	m.kvader(0.29, 0.15, 0.002, c, p + Vector3(0, 0.02, 0), g, false)
	for i in 4:
		m.kvader(0.052, 0.055, 0.002, b, p + Vector3(-0.1 + i * 0.066, 0.045, 0.0015), g, false)
	for s in [-1.0, 1.0]:
		var k = m.valec(0.03, 0.002, c, p + Vector3(s * 0.085, -0.06, 0.0005), g)
		k.rotation.x = PI * 0.5


## Päťcípa hviezda s vystúpeným stredom z oboch strán.
static func _hviezda(r: float, r2: float, hrubka: float) -> ArrayMesh:
	if _hv:
		return _hv
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for sz in [-1.0, 1.0]:
		for i in 10:
			var a := PI / 2 + i * PI / 5
			var b := PI / 2 + (i + 1) * PI / 5
			var ra := r if i % 2 == 0 else r2
			var rb := r if i % 2 == 1 else r2
			var A := Vector3(cos(a) * ra, sin(a) * ra, 0)
			var B := Vector3(cos(b) * rb, sin(b) * rb, 0)
			for v in ([Vector3(0, 0, sz * hrubka), B, A] if sz > 0.0 else [Vector3(0, 0, sz * hrubka), A, B]):
				st.add_vertex(v)
	st.generate_normals()
	_hv = st.commit()
	return _hv


## Mokrý asfalt ako na dedinskej ceste.
static func asfalt() -> StandardMaterial3D:
	var a := StandardMaterial3D.new()
	a.albedo_texture = preload("res://textury/asfalt.png")
	a.roughness_texture = preload("res://textury/asfalt_r.png")
	a.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	a.uv1_triplanar = true
	a.uv1_world_triplanar = true
	a.uv1_scale = Vector3.ONE / 7.0
	return a
