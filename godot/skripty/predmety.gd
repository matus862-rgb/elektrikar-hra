extends RefCounted
## 3D podoby predmetov (na zemi, v ruke aj namontované na stene).
## Predná strana predmetu je +Z, spodok na y = 0 (pri namontovaných je stred na stene).

const Z := preload("res://skripty/zdroje.gd")
const TV := preload("res://skripty/tvary.gd")
const DETAIL := ["switch", "sw6", "socket", "box", "lamp", "ledp", "fan"]

static var _m := {}


static func m(c: int, drsnost := 0.6, kov := 0.0, lesk := 0.0) -> StandardMaterial3D:
	var k := "%d|%s|%s|%s" % [c, drsnost, kov, lesk]
	if _m.has(k):
		return _m[k]
	var x := StandardMaterial3D.new()
	x.albedo_color = Z.farba(c)
	x.roughness = drsnost
	x.metallic = kov
	if lesk > 0:
		x.clearcoat_enabled = true
		x.clearcoat = lesk
	_m[k] = x
	return x


static func plast(c: int) -> StandardMaterial3D:
	return m(c, 0.42, 0.0, 0.4)


static func kvader(r: Node3D, s: Vector3, mat: Material, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.material_override = mat
	mi.position = p
	r.add_child(mi)
	return mi


static func valec(r: Node3D, r1: float, r2: float, h: float, mat: Material, p: Vector3, rot := Vector3.ZERO, seg := 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r1
	c.bottom_radius = r2
	c.height = h
	c.radial_segments = seg
	mi.mesh = c
	mi.material_override = mat
	mi.position = p
	mi.rotation = rot
	r.add_child(mi)
	return mi


static func prstenec(r: Node3D, vnutorny: float, vonkajsi: float, mat: Material, p: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = vnutorny
	t.outer_radius = vonkajsi
	t.rings = 28
	t.ring_segments = 14
	mi.mesh = t
	mi.material_override = mat
	mi.position = p
	mi.rotation = rot
	r.add_child(mi)
	return mi


## Detailné zariadenie ako v pôvodnej hre – predná strana +Z, stred na stene.
static func zariadenie(t: String) -> Node3D:
	var g := Node3D.new()
	var W1 := TV.plast(0xf4f2ec)
	var W2 := TV.plast(0xe6e2d8)
	match t:
		"switch", "sw6":
			TV.rb(g, 0.088, 0.088, 0.011, 0.01, W1, Vector3(0, 0, 0.0055))
			TV.rb(g, 0.07, 0.07, 0.004, 0.006, W2, Vector3(0, 0, 0.012))
			var rk := TV.rb(g, 0.054, 0.058, 0.009, 0.006, W1, Vector3(0, 0, 0.017))
			rk.rotation.x = 0.12
			rk.name = "Kolieska"
			TV.bx(rk, Vector3(0.012, 0.002, 0.001), TV.mat(0xc9c5bb), Vector3(0, -0.02, 0.0052))
			if t == "sw6":
				for sg in [1, -1]:
					TV.bx(rk, Vector3(0.008, 0.004, 0.001), TV.mat(0x777777), Vector3(0, sg * 0.014, 0.0052))
		"socket":
			TV.rb(g, 0.088, 0.088, 0.011, 0.01, W1, Vector3(0, 0, 0.0055))
			TV.rb(g, 0.07, 0.07, 0.004, 0.006, W2, Vector3(0, 0, 0.012))
			TV.lathe(g, [[0, 0.016], [0.036, 0.016], [0.036, 0.01], [0.034, 0.006], [0, 0.006]], W1, Vector3.ZERO, Vector3(PI / 2, 0, 0))
			TV.cy(g, 0.03, 0.03, 0.002, TV.mat(0xdcd8ce), Vector3(0, 0, 0.0165), Vector3(PI / 2, 0, 0), 28)
			for sg in [-1, 1]:
				TV.cy(g, 0.0045, 0.0045, 0.004, TV.mat(0x151515), Vector3(sg * 0.0095, 0, 0.0168), Vector3(PI / 2, 0, 0), 12)
			TV.cy(g, 0.0028, 0.0028, 0.012, TV.kov(0xd8dde2, 0.22), Vector3(0, 0.017, 0.022), Vector3(PI / 2, 0, 0), 10)
		"box":
			TV.lathe(g, [[0, 0.016], [0.048, 0.016], [0.052, 0.012], [0.052, 0.004], [0.05, 0], [0, 0]], TV.plast(0xc9ccd0, 0.55, 0.1), Vector3.ZERO, Vector3(PI / 2, 0, 0), 32)
			for kk in 12:
				var a := kk / 12.0 * TAU
				TV.bx(g, Vector3(0.002, 0.012, 0.002), TV.mat(0xa9adb2), Vector3(cos(a) * 0.044, sin(a) * 0.044, 0.0165)).rotation.z = a
			TV.skrutka(g, Vector3(0, 0, 0.017), 0.006)
			TV.napis(g, "KU 68", 0.04, 0.01, Z.farba(0xc9ccd0), Z.farba(0x5f646a), Vector3(0, -0.022, 0.0172))
		"lamp":
			var y := Node3D.new()
			y.rotation.x = -PI / 2
			g.add_child(y)
			TV.cy(y, 0.17, 0.165, 0.028, W1, Vector3(0, -0.014, 0), Vector3.ZERO, 40)
			TV.cy(y, 0.172, 0.172, 0.006, TV.kov(0xbfc5cb, 0.25), Vector3(0, -0.031, 0), Vector3.ZERO, 40)
			var kupola := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.155
			sm.height = 0.31
			sm.is_hemisphere = true
			sm.radial_segments = 40
			kupola.mesh = sm
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color.hex(0xfffaf0ff)
			gm.roughness = 0.25
			gm.clearcoat_enabled = true
			gm.clearcoat = 0.6
			kupola.material_override = gm
			kupola.rotation.x = PI
			kupola.scale = Vector3(1, 0.42, 1)
			kupola.position.y = -0.032
			kupola.name = "Ziarovka"
			y.add_child(kupola)
		"ledp":
			var y := Node3D.new()
			y.rotation.x = -PI / 2
			g.add_child(y)
			var rm := TV.rb(y, 0.5, 0.5, 0.018, 0.008, TV.kov(0xd6dadd, 0.4), Vector3.ZERO)
			rm.rotation.x = PI / 2
			var q := QuadMesh.new()
			q.size = Vector2(0.46, 0.46)
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color.hex(0xfdfcf8ff)
			gm.roughness = 0.5
			var d := TV.mi(y, q, gm, Vector3(0, -0.0095, 0), Vector3(PI / 2, 0, 0))
			d.name = "Ziarovka"
		"fan":
			TV.rb(g, 0.16, 0.16, 0.02, 0.02, W1, Vector3(0, 0, 0.01))
			for r in [0.025, 0.042, 0.058]:
				var t2 := TorusMesh.new()
				t2.inner_radius = r - 0.0025
				t2.outer_radius = r + 0.0025
				TV.mi(g, t2, TV.mat(0xdcd9d2), Vector3(0, 0, 0.021), Vector3(PI / 2, 0, 0))
	return g


## Predmet ležiaci na zemi / v kontajneri.
static func vytvor(t: String, it: Dictionary) -> Node3D:
	var g := Node3D.new()
	g.name = "Predmet_" + t
	if t in DETAIL:
		var z := zariadenie(t)
		z.rotation.x = -PI / 2
		z.position.y = 0.002
		g.add_child(z)
		if t in ["lamp", "ledp"]:
			z.position.y = 0.045 if t == "lamp" else 0.012
		return g
	if it.get(t, {}).get("cable", 0):
		# kotúč kábla na drevenej cievke (os pozdĺž Z, stred vo výške 0,15 m)
		var farba: int = it[t].get("col", 0xd9d8d0)
		var km := m(farba, 0.45, 0.0, 0.3)
		var drevo := Z.material_sady("planks_037a", Vector2(0.5, 0.5), Color.hex(0xc8a888ff)) if Z.ma_sadu("planks_037a") else m(0x8a6a48, 0.8)
		var os := Vector3(PI / 2, 0, 0)
		valec(g, 0.065, 0.065, 0.1, drevo, Vector3(0, 0.15, 0), os)
		for vrstva in 4:
			for z in [-0.033, 0.0, 0.033]:
				var r := 0.065 + 0.012 * vrstva
				prstenec(g, r, r + 0.016, km, Vector3(0, 0.15, z + (vrstva % 2) * 0.004), os)
		for s in [-0.056, 0.056]:
			valec(g, 0.15, 0.15, 0.012, drevo, Vector3(0, 0.15, s), os)
		return g
	match t:
		"tester":
			_skusacka(g)
		"switch", "sw6":
			kvader(g, Vector3(0.086, 0.086, 0.012), plast(0xf4f2ec), Vector3(0, 0.043, 0))
			kvader(g, Vector3(0.05, 0.062, 0.01), plast(0xe7e3da), Vector3(0, 0.043, 0.01))
			g.rotation.x = -PI / 2
		"socket", "ip44":
			var c: int = 0x8f969d if t == "ip44" else 0xf4f2ec
			kvader(g, Vector3(0.086, 0.086, 0.012), plast(c), Vector3(0, 0.043, 0))
			valec(g, 0.026, 0.026, 0.01, plast(0xe0dcd2 if t == "socket" else 0x6f757b), Vector3(0, 0.043, 0.01), Vector3(PI / 2, 0, 0))
			g.rotation.x = -PI / 2
		"lamp", "ledp":
			if t == "ledp":
				kvader(g, Vector3(0.3, 0.03, 0.3), m(0xc9ccd0, 0.4, 0.6), Vector3(0, 0.015, 0))
			else:
				valec(g, 0.13, 0.15, 0.03, plast(0xf1f0ea), Vector3(0, 0.015, 0))
				valec(g, 0.12, 0.13, 0.012, m(0xfff6dc, 0.3), Vector3(0, 0.034, 0))
		"box":
			valec(g, 0.04, 0.042, 0.05, m(0xc9ccd0, 0.55), Vector3(0, 0.025, 0))
			valec(g, 0.046, 0.046, 0.006, m(0xd6d9dc, 0.5), Vector3(0, 0.051, 0))
		"wago":
			for k in 3:
				kvader(g, Vector3(0.012, 0.018, 0.02), plast(0xf08a1c), Vector3(-0.016 + k * 0.016, 0.009, 0))
				kvader(g, Vector3(0.012, 0.006, 0.014), m(0xd5d7da, 0.4), Vector3(-0.016 + k * 0.016, 0.021, 0.002))
		"mcb16", "mcb10", "rcd", "rcd3":
			var sirka: float = {"mcb16": 0.018, "mcb10": 0.018, "rcd": 0.036, "rcd3": 0.072}[t]
			kvader(g, Vector3(sirka, 0.085, 0.065), plast(0xf4f2ec), Vector3(0, 0.0325, 0))
			kvader(g, Vector3(sirka * 0.4, 0.02, 0.012), m(0x222222, 0.5), Vector3(0, 0.07, 0))
			if t.begins_with("rcd"):
				kvader(g, Vector3(0.008, 0.008, 0.004), plast(0xf1d220), Vector3(sirka * 0.3, 0.068, 0.034))
			g.rotation.x = -PI / 2
		"broken":
			var iz := m(0xd9d8d0, 0.5)
			valec(g, 0.006, 0.006, 0.5, iz, Vector3(0, 0.006, 0), Vector3(0, 0, PI / 2), 10)
			valec(g, 0.0035, 0.0035, 0.08, m(0xc87533, 0.3, 1.0), Vector3(0.28, 0.006, 0), Vector3(0, 0, PI / 2), 8)
		_:
			kvader(g, Vector3(0.12, 0.1, 0.1), plast(0x9aa0a6), Vector3(0, 0.05, 0))
	return g


## Namontované zariadenie: stred na stene, predná strana +Z (pre strop dole).
static func _model(id: String, velkost: Vector3) -> Node3D:
	var n := Z.model(id)
	if n == null:
		return null
	var w := Node3D.new()
	w.add_child(n)
	var bb := AABB()
	var prvy := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.transform * mi.get_aabb()
		var p = mi.get_parent()
		while p != n and p is Node3D:
			b = p.transform * b
			p = p.get_parent()
		bb = b if prvy else bb.merge(b)
		prvy = false
	if prvy:
		return null
	# predná strana modelu je jeho najtenší rozmer
	var kk: float = min(velkost.x / bb.size.x, velkost.y / bb.size.y)
	n.scale = Vector3.ONE * kk
	n.position = -bb.get_center() * kk
	n.position.z = -bb.position.z * kk
	return w


static func namontuj(t: String, it: Dictionary) -> Node3D:
	var g := Node3D.new()
	var mdl: Node3D = null
	if t == "switch":
		mdl = _model("vypinac_4", Vector3(0.086, 0.086, 0.04))
	elif t == "socket":
		mdl = _model("zasuvka_3", Vector3(0.086, 0.086, 0.04))
	if mdl:
		g.add_child(mdl)
		return g
	if t in DETAIL:
		g.add_child(zariadenie(t))
		return g
	var p := vytvor(t, it)
	g.add_child(p)
	match t:
		"switch", "sw6", "socket", "ip44":
			p.rotation = Vector3.ZERO
			p.position = Vector3(0, -0.043, 0.006)
		"box":
			p.rotation.x = PI / 2
		"lamp", "ledp":
			p.rotation.x = PI / 2
		_:
			p.rotation.x = PI / 2
	return g


## Dvojpólová skúšačka podľa pôvodnej hry: žlté telo, gumená rukoväť, displej so stupnicou, druhý hrot na kábli.
static func _skusacka(g: Node3D) -> void:
	var y: Material = Z.material_sady("tester_body", Vector2(9, 9), Color.WHITE) if Z.ma_sadu("tester_body") else TV.plast(0xf2cf1d, 0.42, 0.5)
	if y is StandardMaterial3D:
		y = y.duplicate()
		y.clearcoat_enabled = true
		y.clearcoat = 0.25
		y.uv1_triplanar = true
		y.uv1_scale = Vector3(9, 9, 9)
	var bk: Material = Z.material_sady("rubber_004", Vector2(14, 14), Color(0.54, 0.54, 0.54)) if Z.ma_sadu("rubber_004") else TV.plast(0x1b1d20, 0.62, 0.15)
	if bk is StandardMaterial3D:
		bk = bk.duplicate()
		bk.uv1_triplanar = true
		bk.uv1_scale = Vector3(14, 14, 14)
	var rd := TV.plast(0xc8281e, 0.4)
	var hrot := TV.kov(0xd3d8dc, 0.18)
	var telo := TV.rb(g, 0.048, 0.165, 0.028, 0.013, y, Vector3(0, 0.02, -0.005))
	telo.rotation.x = -PI / 2
	var ruk := TV.rb(g, 0.052, 0.075, 0.031, 0.014, bk, Vector3(0, 0.02, 0.035))
	ruk.rotation.x = -PI / 2
	for k in 5:
		TV.bx(g, Vector3(0.054, 0.003, 0.006), bk, Vector3(0, 0.02, 0.006 + k * 0.013))
	var ram := TV.rb(g, 0.036, 0.052, 0.003, 0.004, bk, Vector3(0, 0.0335, -0.03))
	ram.rotation.x = -PI / 2
	# displej so stupnicou
	var d := Node3D.new()
	d.position = Vector3(0, 0.0352, -0.03)
	d.rotation.x = -PI / 2
	g.add_child(d)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color.hex(0x16241bff)
	dm.roughness = 0.08
	dm.clearcoat_enabled = true
	dm.clearcoat = 1.0
	dm.emission_enabled = true
	dm.emission = Color(0.05, 0.09, 0.06)
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.045)
	TV.mi(d, q, dm, Vector3.ZERO)
	var hodnoty := ["400", "230", "120", "50", "24", "12"]
	for k in 6:
		var yy := 0.019 - k * 0.0066
		var led := CylinderMesh.new()
		led.top_radius = 0.0019
		led.bottom_radius = 0.0019
		led.height = 0.0005
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color.hex(0x3a1410ff) if k < 2 else Color.hex(0x13301bff)
		var l := TV.mi(d, led, lm, Vector3(-0.0093, yy, 0.0003), Vector3(PI / 2, 0, 0))
		l.name = "Led%d" % k
		var t := Label3D.new()
		t.text = hodnoty[k] + " V"
		t.font_size = 32
		t.pixel_size = 0.00012
		t.modulate = Color(0.85, 0.89, 0.85)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.position = Vector3(-0.0055, yy, 0.0004)
		t.double_sided = false
		d.add_child(t)
	# potlač
	var n := Node3D.new()
	n.position = Vector3(0, 0.0346, 0.012)
	n.rotation.x = -PI / 2
	g.add_child(n)
	var nm := StandardMaterial3D.new()
	nm.albedo_color = Color.hex(0x16171aff)
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.036, 0.018)
	TV.mi(n, q2, nm, Vector3.ZERO)
	for r in [["SKÚŠAČKA", Color(0.95, 0.82, 0.13), 0.0045, 0.00016], ["12 – 1000 V  AC/DC", Color(0.91, 0.91, 0.91), -0.001, 0.0001], ["CAT IV 600 V · IP65", Color(0.78, 0.78, 0.78), -0.0058, 0.00008]]:
		var t := Label3D.new()
		t.text = r[0]
		t.font_size = 32
		t.pixel_size = r[3]
		t.modulate = r[1]
		t.position = Vector3(0, r[2], 0.0003)
		t.double_sided = false
		n.add_child(t)
	# hrot
	TV.cy(g, 0.012, 0.008, 0.022, bk, Vector3(0, 0.02, -0.095), Vector3(PI / 2, 0, 0), 20)
	TV.cy(g, 0.0055, 0.0042, 0.018, rd, Vector3(0, 0.02, -0.113), Vector3(PI / 2, 0, 0), 14)
	TV.cy(g, 0.0022, 0.0012, 0.016, hrot, Vector3(0, 0.02, -0.128), Vector3(PI / 2, 0, 0), 10)
	# druhý hrot
	var p2 := Node3D.new()
	p2.name = "DruhyHrot"
	p2.position = Vector3(0.08, 0.012, 0.02)
	g.add_child(p2)
	TV.cy(p2, 0.0105, 0.0105, 0.085, bk, Vector3.ZERO, Vector3(PI / 2, 0, 0), 18)
	TV.cy(p2, 0.012, 0.012, 0.012, y, Vector3(0, 0, 0.032), Vector3(PI / 2, 0, 0), 18)
	TV.cy(p2, 0.0055, 0.0042, 0.018, rd, Vector3(0, 0, -0.05), Vector3(PI / 2, 0, 0), 14)
	TV.cy(p2, 0.0022, 0.0012, 0.016, hrot, Vector3(0, 0, -0.066), Vector3(PI / 2, 0, 0), 10)
	# kábel medzi hrotmi
	var body := PackedVector3Array([Vector3(0, 0.02, 0.08), Vector3(0.005, 0.016, 0.12), Vector3(0.03, 0.008, 0.16), Vector3(0.07, 0.004, 0.14), Vector3(0.085, 0.008, 0.1), Vector3(0.08, 0.012, 0.065)])
	var kab := preload("res://skripty/kable.gd").trubica(body, Color.hex(0x141517ff), 0.0032)
	kab.name = "KabelHrotov"
	g.add_child(kab)
