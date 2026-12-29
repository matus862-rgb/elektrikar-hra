extends RefCounted
## Nepoužiteľné nálezy na zemi: každý vyzerá tak, ako o ňom hra píše – kábel ohryzený myšami, premočený kábel,
## detská rukavica, rozbitý zvonček, roztopená predlžovačka, istič čierny od skratu. Predmet leží na y = 0.

const Z := preload("res://skripty/zdroje.gd")
const TV := preload("res://skripty/tvary.gd")
const PR := preload("res://skripty/pristroje.gd")

static var _r := RandomNumberGenerator.new()


static func postav(kap_i: int, t: String) -> Node3D:
	var g := Node3D.new()
	g.name = "Nalez"
	_r.seed = 40 + kap_i
	if t == "burnt":
		_spaleny_istic(g, kap_i == 7)
		return g
	match kap_i:
		0:
			# prasknutá izolácia, vidno meď
			_kabel(g, _had(1.1, 0.12, 2.2), 0.0052, TV.plast(0xe0dccb, 0.55, 0.15), [[0.38, 0.07], [0.74, 0.03]])
		2:
			_kabel(g, _klbko(2.4, 0.15), 0.0052, TV.plast(0xdedbd0, 0.55, 0.15), [[0.3, 0.02], [0.52, 0.03], [0.58, 0.012], [1.1, 0.025], [1.62, 0.035], [1.9, 0.015]])
			_omrvinky(g, 26, 0.2, TV.mat(0xe4e1d6, 0.8), 0.0035)
		3:
			_mlaka(g, 0.34)
			_kabel(g, _klbko(2.1, 0.16), 0.0062, TV.plast(0x5f553f, 0.35, 0.7), [[0.7, 0.03]])
			_omrvinky(g, 30, 0.24, TV.mat(0x4a3d2c, 0.9), 0.005)
		4:
			_kabel(g, _had(1.5, 0.16, 2.6), 0.0062, TV.plast(0xd8641c, 0.5, 0.25), [[0.34, 0.03], [0.41, 0.012], [0.86, 0.045], [1.2, 0.02]])
			_omrvinky(g, 18, 0.22, TV.mat(0xd8641c, 0.8), 0.004)
		6:
			_hlinikovy(g)
		8:
			_pajkovany(g)
		9:
			_predlzovacka(g, false)
		10:
			_kabel(g, _klbko(2.7, 0.17), 0.0068, TV.plast(0x24262a, 0.55, 0.2), [[0.25, 0.03], [0.7, 0.05], [0.79, 0.015], [1.3, 0.03], [1.36, 0.012], [2.0, 0.045], [2.4, 0.02]])
			_omrvinky(g, 30, 0.22, TV.mat(0x2a2c30, 0.9), 0.0045)
		12:
			var c := _kabel(g, _klbko(3.2, 0.19), 0.0062, TV.plast(0xd8641c, 0.5, 0.25), [[0.6, 0.03], [1.5, 0.05], [1.58, 0.014], [2.5, 0.03]])
			_vidlica(g, c[0], (c[0] - c[1]).normalized(), TV.plast(0xd8641c, 0.45, 0.3))
			_omrvinky(g, 16, 0.24, TV.mat(0xd8641c, 0.8), 0.004)
		13:
			_rukavica(g)
		14:
			_zvoncek(g)
		15:
			_predlzovacka(g, true)
		_:
			_kabel(g, _had(1.1, 0.12, 2.2), 0.0052, TV.plast(0xe0dccb, 0.55, 0.15), [[0.4, 0.06]])
	return g


# --- káble ---------------------------------------------------------------------------------

## Kábel pohodený po zemi v oblúkoch (body v rovine zeme).
static func _had(dlzka: float, vychylka: float, vln: float) -> Array:
	var o := []
	var n := 15
	for i in n:
		var u := float(i) / (n - 1)
		o.append(Vector3((u - 0.5) * dlzka * 0.72, 0, sin(u * PI * vln + 0.6) * vychylka * (0.75 + _r.randf() * 0.4)))
	return o


## Neporiadne stočené klbko.
static func _klbko(otacok: float, r: float) -> Array:
	var o := []
	var n := int(otacok * 11)
	for i in n:
		var u := float(i) / 11.0 * TAU
		var rr := r * (1.0 + 0.16 * sin(u * 0.63 + 1.0) + _r.randf_range(-0.05, 0.05))
		o.append(Vector3(cos(u) * rr + 0.02 * sin(u * 0.31), float(i) / 11.0 * 0.0085, sin(u) * rr * 0.86))
	# koniec trčí von
	var k: Vector3 = o[-1]
	var smer := (k - (o[-2] as Vector3)).normalized()
	o.append(Vector3(k.x, 0, k.z) + smer * 0.09 + Vector3(k.x, 0, k.z).normalized() * 0.05)
	o.append(o[-1] + smer * 0.07 + Vector3(k.x, 0, k.z).normalized() * 0.05)
	return o


## Plášť s ranami [vzdialenosť, dĺžka]: v rane vidno farebné žily a na nich miestami holú meď. Vráti hladkú stopu.
static func _kabel(g: Node3D, body: Array, r: float, plast: Material, rany: Array, jadro := 0xb87038, konce := true) -> Array:
	var c := Curve3D.new()
	c.up_vector_enabled = false
	c.bake_interval = 0.008
	for i in body.size():
		var t := Vector3.ZERO
		if i > 0 and i < body.size() - 1:
			t = (body[i + 1] - body[i - 1]) * 0.18
		c.add_point((body[i] as Vector3) + Vector3(0, r, 0), -t, t)
	var L := c.get_baked_length()
	var od := 0.0
	var useky := []
	for x in rany:
		if x[0] + x[1] < L - 0.02:
			useky.append([od, x[0]])
			od = x[0] + x[1]
	useky.append([od, L])
	for i in useky.size():
		var a: float = useky[i][0]
		var b: float = useky[i][1]
		if b - a > 0.004:
			_usek(g, c, a, b, r, plast)
		if i < useky.size() - 1:
			_rana(g, c, b, useky[i + 1][0], r, jadro)
	if konce:
		for s in [[0.0, 0.01], [L, L - 0.01]]:
			var p := c.sample_baked(s[0])
			_zily_von(g, p, (p - c.sample_baked(s[1])).normalized(), r, jadro)
	var stopa := []
	for i in 41:
		stopa.append(c.sample_baked(L * i / 40.0))
	return stopa


static func _usek(g: Node3D, c: Curve3D, a: float, b: float, r: float, mt: Material) -> void:
	var n := maxi(2, int((b - a) / 0.02))
	var q := []
	for i in n + 1:
		q.append(c.sample_baked(lerpf(a, b, float(i) / n)))
	PR.drot(g, q, r, mt, 9)
	# okraje plášťa sú roztrhané
	for s in [[a, -1.0], [b, 1.0]]:
		var p := c.sample_baked(s[0])
		var d := (c.sample_baked(clampf(s[0] + s[1] * 0.004, 0, c.get_baked_length())) - c.sample_baked(clampf(s[0] - s[1] * 0.004, 0, c.get_baked_length()))).normalized()
		if d.length() < 0.5:
			continue
		var z := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r * 1.02
		sm.height = r * 2.0
		sm.radial_segments = 10
		sm.rings = 5
		z.mesh = sm
		z.material_override = mt
		z.position = p - d * s[1] * r * 0.55
		g.add_child(z)


static func _farby() -> Array:
	return [TV.plast(0x6b3a22, 0.45, 0.3), TV.plast(0x2766b8, 0.45, 0.3), TV.plast(0xb9c634, 0.45, 0.3)]


static func _rana(g: Node3D, c: Curve3D, a: float, b: float, r: float, jadro: int) -> void:
	var med := TV.kov(jadro, 0.28)
	var f := _farby()
	for k in 3:
		var u := TAU * k / 3.0 + _r.randf()
		var q := []
		var von := r * (0.55 + _r.randf() * 0.5)
		for i in 7:
			var t := i / 6.0
			var p := c.sample_baked(lerpf(a - 0.004, b + 0.004, t))
			var d := (c.sample_baked(lerpf(a, b, t) + 0.003) - c.sample_baked(lerpf(a, b, t) - 0.003)).normalized()
			var bok := d.cross(Vector3.UP).normalized()
			var w := r * 0.4 + von * sin(t * PI) * 0.8
			var y := bok * cos(u) * w + Vector3.UP * sin(u) * w
			q.append(Vector3(p.x + y.x, maxf(p.y + y.y, r * 0.42), p.z + y.z))
		if k == 0 or b - a > 0.04:
			# stred žily je obhryzený až na kov
			PR.drot(g, q.slice(0, 3), r * 0.4, f[k], 7)
			PR.drot(g, q.slice(4, 7), r * 0.4, f[k], 7)
			PR.drot(g, q, r * 0.22, med, 6)
		else:
			PR.drot(g, q, r * 0.4, f[k], 7)


static func _zily_von(g: Node3D, p: Vector3, d: Vector3, r: float, jadro: int) -> void:
	var f := _farby()
	var med := TV.kov(jadro, 0.28)
	var bok := d.cross(Vector3.UP).normalized()
	for k in 3:
		var s := (k - 1) * (0.6 + _r.randf() * 0.5)
		var l := 0.022 + _r.randf() * 0.014
		var q := [p - d * 0.004 + bok * s * r * 0.4, p + d * l * 0.5 + bok * s * r * 0.9, p + d * l + bok * s * r * 1.9 + Vector3(0, _r.randf_range(-0.3, 0.5) * r, 0)]
		PR.drot(g, q, r * 0.38, f[k], 7)
		PR.drot(g, [q[2] - d * 0.002, q[2] + d * 0.009 + bok * s * r * 0.4], r * 0.2, med, 6)


static func _omrvinky(g: Node3D, n: int, polomer: float, mt: Material, v: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(v, v * 0.6, v * 0.8)
	mm.mesh = bm
	mm.instance_count = n
	for i in n:
		var u := _r.randf() * TAU
		var rr := polomer * sqrt(_r.randf())
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(_r.randf() * 0.6, _r.randf() * TAU, _r.randf() * 0.6)).scaled(Vector3.ONE * _r.randf_range(0.5, 1.3)), Vector3(cos(u) * rr, v * 0.3, sin(u) * rr)))
	var x := MultiMeshInstance3D.new()
	x.multimesh = mm
	x.material_override = mt
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(x)


## Tmavá mláčka s hladkým okrajom.
static func _mlaka(g: Node3D, r: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 48
	var okraj := func(i: int) -> Vector3:
		var u := TAU * (i % n) / n
		var rr := r * (0.86 + 0.1 * sin(u * 3.0 + 0.7) + 0.07 * sin(u * 5.0 + 2.0))
		return Vector3(cos(u) * rr, 0.0022, sin(u) * rr * 0.8)
	st.set_normal(Vector3.UP)
	for i in n:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(0, 0.0022, 0))
		st.add_vertex(okraj.call(i))
		st.add_vertex(okraj.call(i + 1))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.045, 0.035, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	m.metallic_specular = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var x := TV.mi(g, preload("res://skripty/polia.gd").hotovo(st), m, Vector3.ZERO)
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	x.name = "Mlaka"


## Dvojica starých hliníkových žíl v spuchrenej gume.
static func _hlinikovy(g: Node3D) -> void:
	var guma := TV.mat(0x3a3733, 0.95)
	var hl := TV.kov(0xb9bdc1, 0.45)
	var a := _had(1.0, 0.1, 1.7)
	for k in [-1.0, 1.0]:
		var c := Curve3D.new()
		c.bake_interval = 0.01
		for i in a.size():
			var p: Vector3 = a[i]
			var d: Vector3 = (a[mini(i + 1, a.size() - 1)] - a[maxi(i - 1, 0)]).normalized()
			var t: Vector3 = Vector3.ZERO if i == 0 or i == a.size() - 1 else (a[i + 1] - a[i - 1]) * 0.18
			c.add_point(p + d.cross(Vector3.UP) * k * 0.0052 + Vector3(0, 0.005, 0), -t, t)
		var L := c.get_baked_length()
		# guma je popraskaná, medzi kúskami vidno hliník
		var od := 0.045 + _r.randf() * 0.03
		while od < L - 0.06:
			var kus := _r.randf_range(0.05, 0.2)
			_usek(g, c, od, minf(od + kus, L - 0.05), 0.005, guma)
			od += kus + _r.randf_range(0.004, 0.016)
		var q := []
		for i in 61:
			q.append(c.sample_baked(L * i / 60.0))
		PR.drot(g, q, 0.0026, hl, 8)
	_omrvinky(g, 34, 0.3, guma, 0.006)


## Pokus o pájkovanie: opálená doštička, kábel a hrudky cínu.
static func _pajkovany(g: Node3D) -> void:
	TV.rb(g, 0.17, 0.012, 0.11, 0.003, Z.material_sady("oak_veneer_01", Vector2(1, 1), Color(0.8, 0.66, 0.48)), Vector3(0.02, 0.006, 0.0))
	var spal := _skvrna(0.05, Color(0.03, 0.02, 0.015, 0.92))
	for q in [[0.03, 0.01, 1.0], [-0.02, -0.02, 0.6], [0.07, -0.015, 0.45]]:
		_polozskvrnu(g, spal, Vector3(q[0], 0.0126, q[1]), 0.09 * q[2])
	_kabel(g, [Vector3(-0.42, 0, 0.1), Vector3(-0.32, 0, 0.16), Vector3(-0.2, 0, 0.13), Vector3(-0.13, 0.002, 0.05), Vector3(-0.085, 0.012, 0.012), Vector3(-0.045, 0.012, 0.006)], 0.0052, TV.plast(0xe0dccb, 0.55, 0.15), [])
	var cin := TV.kov(0xc4c8cc, 0.2)
	for q in [[0.0, 0.004, 0.011], [0.016, 0.012, 0.008], [0.032, 0.0, 0.0125], [0.05, 0.016, 0.006], [0.062, -0.012, 0.005], [0.012, -0.022, 0.0045]]:
		var x := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = q[2]
		sm.height = q[2] * 1.3
		sm.radial_segments = 18
		sm.rings = 9
		x.mesh = sm
		x.material_override = cin
		x.position = Vector3(q[0], 0.012 + q[2] * 0.4, q[1])
		x.scale = Vector3(1.0, 1.0, _r.randf_range(0.75, 1.25))
		g.add_child(x)
	# zvyšok cínového drôtu
	var s := []
	for i in 40:
		var u := i * 0.55
		s.append(Vector3(0.17 + cos(u) * 0.022, 0.002 + i * 0.00022, 0.075 + sin(u) * 0.022))
	s.append(Vector3(0.21, 0.0015, 0.12))
	PR.drot(g, s, 0.0011, cin, 6)


## Predlžovačka s tromi zásuvkami; ohryzený alebo roztopený kábel.
static func _predlzovacka(g: Node3D, roztopena: bool) -> void:
	var biela := TV.plast(0xe9e6dc, 0.45, 0.3)
	var tma := TV.mat(0x111214, 0.7)
	var b := Node3D.new()
	g.add_child(b)
	b.position = Vector3(0.12, 0, -0.1)
	b.rotation.y = 0.35
	TV.rb(b, 0.24, 0.042, 0.056, 0.012, biela, Vector3(0, 0.021, 0))
	for k in 3:
		var p := Vector3(-0.075 + k * 0.075, 0.0421, 0)
		TV.lathe(b, [[0.0, -0.012], [0.0195, -0.012], [0.0205, 0.0002], [0.0225, 0.0014], [0.0245, 0.0]], biela, p, Vector3.ZERO, 26)
		TV.cy(b, 0.0198, 0.0198, 0.0004, TV.mat(0x8f8c84, 0.8), p + Vector3(0, 0.0004, 0), Vector3.ZERO, 26)
		for s in [-1.0, 1.0]:
			TV.cy(b, 0.0028, 0.0028, 0.0006, tma, p + Vector3(0.0095 * s * cos(0.8), 0.0008, 0.0095 * s * sin(0.8)), Vector3.ZERO, 10)
		TV.cy(b, 0.0022, 0.0022, 0.012, TV.kov(0xb98a3e, 0.3), p + Vector3(0.011 * sin(0.8), 0.005, -0.011 * cos(0.8)), Vector3.ZERO, 10)
	var zac := b.transform * Vector3(-0.122, 0.0, 0)
	var smer := (b.basis * Vector3(-1, 0, 0)).normalized()
	var body := [zac + Vector3(0, 0.014, 0), zac + smer * 0.05]
	for i in 26:
		var u := 2.6 + i / 9.0 * TAU
		var rr := 0.15 * (1.0 + 0.14 * sin(u * 0.7) + _r.randf_range(-0.04, 0.04))
		body.append(Vector3(-0.2 + cos(u) * rr, i / 9.0 * 0.008, 0.08 + sin(u) * rr * 0.85))
	body.append(Vector3(-0.02, 0, 0.27))
	body.append(Vector3(0.1, 0, 0.29))
	var rany := [] if roztopena else [[0.5, 0.03], [0.95, 0.045], [1.04, 0.014], [1.7, 0.03]]
	var st := _kabel(g, body, 0.0056, biela, rany, 0xb87038, false)
	_vidlica(g, st[-1], (st[-1] - st[-2]).normalized(), biela)
	if not roztopena:
		_omrvinky(g, 14, 0.26, TV.mat(0xe4e1d6, 0.8), 0.004)
		return
	# dve roztopené miesta na kábli a jedna zásuvka
	var pecene := TV.plast(0x2a1b12, 0.6, 0.5)
	for k in [9, 24]:
		for i in 9:
			var x := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.0075 + _r.randf() * 0.006
			sm.height = sm.radius * 1.5
			sm.radial_segments = 14
			sm.rings = 7
			x.mesh = sm
			x.material_override = pecene
			x.position = (st[k] as Vector3).lerp(st[k + 1], i / 8.0) + Vector3(_r.randf_range(-0.005, 0.005), 0.0, _r.randf_range(-0.005, 0.005))
			g.add_child(x)
		_polozskvrnu(g, _skvrna(0.0, Color(0.03, 0.02, 0.015, 0.8)), Vector3(st[k].x, 0.0025, st[k].z), 0.16)
	_polozskvrnu(b, _skvrna(0.0, Color(0.04, 0.022, 0.012, 0.95)), Vector3(0.072, 0.0446, 0.004), 0.085)
	for i in 5:
		var y := MeshInstance3D.new()
		var sn := SphereMesh.new()
		sn.radius = 0.006 + _r.randf() * 0.005
		sn.height = sn.radius
		y.mesh = sn
		y.material_override = pecene
		y.position = Vector3(0.06 + _r.randf() * 0.03, 0.043, _r.randf_range(-0.02, 0.026))
		b.add_child(y)


## Zástrčka na konci šnúry ležiaca na zemi.
static func _vidlica(g: Node3D, p: Vector3, d: Vector3, m: Material) -> void:
	var u := Node3D.new()
	g.add_child(u)
	var v := Vector3(d.x, 0, d.z).normalized()
	u.position = Vector3(p.x, 0.0195, p.z)
	u.basis = Basis.looking_at(-v, Vector3.UP)
	var x90 := Vector3(PI / 2, 0, 0)
	TV.lathe(u, [[0.0, 0.0], [0.0055, 0.0], [0.0075, 0.005], [0.013, 0.017], [0.0195, 0.031], [0.0195, 0.044], [0.0185, 0.047], [0.0, 0.047]], m, Vector3.ZERO, x90, 22)
	for k in [-1.0, 1.0]:
		TV.cy(u, 0.0023, 0.0023, 0.018, TV.kov(0xc9ccd0, 0.3), Vector3(k * 0.0095, 0, 0.055), x90, 8)


# --- ostatné nálezy ------------------------------------------------------------------------

## Mäkká tmavá škvrna (opálené miesto).
static func _skvrna(_v: float, f: Color) -> StandardMaterial3D:
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.set_color(0, f)
	gg.set_color(1, Color(f.r, f.g, f.b, 0.0))
	gg.add_point(0.45, Color(f.r, f.g, f.b, f.a * 0.75))
	gt.gradient = gg
	var m := StandardMaterial3D.new()
	m.albedo_texture = gt
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	return m


static func _polozskvrnu(g: Node3D, m: Material, p: Vector3, v: float, rot := Vector3.ZERO) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(v, v * 0.85)
	var x := TV.mi(g, pm, m, p, rot)
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Pletená detská rukavica s palcom a bielou vločkou na lemu.
static func _rukavica(g: Node3D) -> void:
	var uplet := func(c: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		if Z.ma_sadu("knitted_fleece"):
			m = Z.material_sady("knitted_fleece", Vector2(1, 1), c).duplicate()
		m.albedo_color = c
		m.roughness = 0.95
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 9.0
		return m
	var cerv: StandardMaterial3D = uplet.call(Color(0.66, 0.08, 0.09))
	var biela: StandardMaterial3D = uplet.call(Color(0.93, 0.91, 0.86))
	var r := Node3D.new()
	g.add_child(r)
	r.rotation.y = 0.7
	r.scale = Vector3(1, 0.36, 1)
	var x90 := Vector3(PI / 2, 0, 0)
	r.position.y = 0.0145
	# telo (os pozdĺž Z), lem a prúžky
	TV.lathe(r, [[0.032, 0.0], [0.034, 0.004], [0.0335, 0.03], [0.031, 0.036], [0.036, 0.048], [0.041, 0.075], [0.041, 0.1], [0.037, 0.122], [0.026, 0.138], [0.012, 0.145], [0.0, 0.1465]], cerv, Vector3.ZERO, x90, 30)
	TV.lathe(r, [[0.035, 0.002], [0.0365, 0.006], [0.0365, 0.012], [0.035, 0.016]], biela, Vector3.ZERO, x90, 30)
	TV.lathe(r, [[0.0345, 0.02], [0.0358, 0.023], [0.0358, 0.027], [0.0345, 0.03]], biela, Vector3.ZERO, x90, 30)
	TV.lathe(r, [[0.0, 0.006], [0.031, 0.004]], TV.mat(0x3a0a0c, 1.0), Vector3.ZERO, x90, 30)
	var p := TV.lathe(r, [[0.0, 0.0], [0.014, 0.004], [0.0165, 0.02], [0.016, 0.04], [0.012, 0.054], [0.005, 0.0605], [0.0, 0.061]], cerv, Vector3(0.03, 0, 0.058), Vector3(PI / 2, 0.75, 0), 22)
	p.name = "Palec"
	# vločka
	for k in 6:
		var u := PI / 3 * k
		var a := Node3D.new()
		r.add_child(a)
		a.position = Vector3(0, 0.0408, 0.088)
		a.rotation.y = u
		TV.rb(a, 0.0026, 0.0026, 0.019, 0.001, biela, Vector3(0, 0, 0.0095))
		for s in [-1.0, 1.0]:
			var v := TV.rb(a, 0.0022, 0.0024, 0.007, 0.001, biela, Vector3(s * 0.0026, 0, 0.0145))
			v.rotation.y = s * 0.8
	# šnúrka s uzlom, na ktorej druhá rukavica už nie je
	PR.drot(g, [Vector3(-0.012, 0.008, -0.006), Vector3(-0.05, 0.003, -0.03), Vector3(-0.09, 0.003, 0.0), Vector3(-0.14, 0.003, -0.05), Vector3(-0.12, 0.003, -0.11), Vector3(-0.17, 0.003, -0.13)], 0.0022, biela, 7)


## Bakelitový zvonček rozbitý kladivom: prasknutá krabička, dve misky a črepy.
static func _zvoncek(g: Node3D) -> void:
	var bak := TV.plast(0x3b2116, 0.28, 0.7)
	var kov := TV.kov(0xc7cacd, 0.22)
	var a := Node3D.new()
	g.add_child(a)
	a.rotation = Vector3(0.0, 0.35, 0.0)
	TV.rb(a, 0.062, 0.03, 0.1, 0.007, bak, Vector3(-0.036, 0.015, 0))
	var b := Node3D.new()
	g.add_child(b)
	b.rotation = Vector3(0.12, 0.75, 0.16)
	b.position = Vector3(0.045, 0.002, 0.012)
	TV.rb(b, 0.045, 0.028, 0.088, 0.007, bak, Vector3(0, 0.014, 0))
	# cievky elektromagnetu
	for k in [-1.0, 1.0]:
		TV.cy(a, 0.0095, 0.0095, 0.03, TV.kov(0x9a4d22, 0.35), Vector3(-0.036 + k * 0.012, 0.038, -0.02), Vector3(PI / 2, 0, 0), 18)
		for s in [-1.0, 1.0]:
			TV.cy(a, 0.0115, 0.0115, 0.002, TV.mat(0x1a1a1c, 0.6), Vector3(-0.036 + k * 0.012, 0.038, -0.02 + s * 0.016), Vector3(PI / 2, 0, 0), 18)
	# misky: jedna drží nakrivo, druhá odletela
	var profil := [[0.0, 0.02], [0.012, 0.0195], [0.024, 0.0155], [0.031, 0.008], [0.0335, 0.0], [0.0325, 0.0], [0.03, 0.0075], [0.023, 0.0145], [0.0, 0.0188]]
	TV.lathe(a, profil, kov, Vector3(-0.036, 0.03, 0.03), Vector3(0.25, 0, 0.2), 34)
	TV.cy(a, 0.003, 0.003, 0.03, kov, Vector3(-0.036, 0.04, 0.03), Vector3(0.25, 0, 0.2), 10)
	var m := TV.lathe(g, profil, kov, Vector3(0.13, 0.0165, 0.07), Vector3(2.6, 0.4, 0.3), 34)
	m.scale = Vector3(1, 0.92, 0.86)
	# kladivko a drôty
	PR.drot(g, [Vector3(-0.02, 0.032, 0.03), Vector3(0.02, 0.04, 0.05), Vector3(0.045, 0.02, 0.075)], 0.0016, kov, 6)
	var s1 := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.0055
	sm.height = 0.011
	s1.mesh = sm
	s1.material_override = kov
	s1.position = Vector3(0.047, 0.018, 0.078)
	g.add_child(s1)
	PR.drot(g, [Vector3(-0.07, 0.02, -0.03), Vector3(-0.11, 0.004, -0.06), Vector3(-0.15, 0.003, -0.03), Vector3(-0.19, 0.003, -0.07)], 0.0021, TV.plast(0xd9d6cc, 0.5, 0.3), 7)
	PR.drot(g, [Vector3(-0.07, 0.02, -0.02), Vector3(-0.12, 0.004, -0.02), Vector3(-0.17, 0.003, 0.02), Vector3(-0.2, 0.003, 0.0)], 0.0021, TV.plast(0xa33226, 0.5, 0.3), 7)
	# črepy
	for i in 13:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v := _r.randf_range(0.006, 0.019)
		var q := [Vector3(-v, 0, -v * 0.4), Vector3(v * 0.9, 0, -v * _r.randf_range(0.2, 0.9)), Vector3(v * _r.randf_range(-0.4, 0.5), 0, v)]
		var hh := Vector3(0, 0.0035, 0)
		for tr in [[q[0] + hh, q[1] + hh, q[2] + hh], [q[0], q[1], q[1] + hh], [q[0], q[1] + hh, q[0] + hh], [q[1], q[2], q[2] + hh], [q[1], q[2] + hh, q[1] + hh], [q[2], q[0], q[0] + hh], [q[2], q[0] + hh, q[2] + hh]]:
			for w in tr:
				st.add_vertex(w)
		st.generate_normals()
		var u := _r.randf() * TAU
		var rr := _r.randf_range(0.08, 0.19)
		var c := TV.mi(g, preload("res://skripty/polia.gd").hotovo(st), _obojstranny(bak), Vector3(cos(u) * rr, 0.0005, sin(u) * rr * 0.8), Vector3(_r.randf_range(-0.1, 0.1), _r.randf() * TAU, _r.randf_range(-0.1, 0.1)))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


static var _obm: StandardMaterial3D


static func _obojstranny(m: StandardMaterial3D) -> StandardMaterial3D:
	if _obm == null:
		_obm = m.duplicate()
		_obm.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _obm


## Istič čierny od skratu; s drôtom = niekto ho „opravil“ premostením.
static func _spaleny_istic(g: Node3D, drotom: bool) -> void:
	var o := Node3D.new()
	g.add_child(o)
	o.rotation.y = 0.5
	var z := Node3D.new()
	o.add_child(z)
	z.rotation.x = -PI / 2
	z.position.y = 0.002
	var d := PR.modul(PR.TYP["mcb16"], false)
	d.scale = Vector3.ONE * 1.35
	z.add_child(d)
	# sadza: čierna v strede (pri páčke), smerom ku krajom riedne
	var sadza := _skvrna(0.0, Color(0.012, 0.01, 0.009, 1.0))
	sadza.uv1_triplanar = true
	sadza.uv1_scale = Vector3.ONE / 0.125
	sadza.uv1_offset = Vector3(0.5, 0.5, 0.42)
	var stmavene := {}
	for x in d.find_children("*", "MeshInstance3D", true, false):
		var pov: Material = x.material_override
		if pov is StandardMaterial3D and pov.albedo_color.v > 0.5 and pov.metallic < 0.5 and pov.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			if not stmavene.has(pov):
				var n: StandardMaterial3D = pov.duplicate()
				n.albedo_color = Color(pov.albedo_color.r * 0.74, pov.albedo_color.g * 0.66, pov.albedo_color.b * 0.56, pov.albedo_color.a)
				n.roughness = 0.8
				n.clearcoat_enabled = false
				n.next_pass = sadza
				stmavene[pov] = n
			x.material_override = stmavene[pov]
	_polozskvrnu(g, _skvrna(0.0, Color(0.02, 0.015, 0.012, 0.5)), Vector3(0, 0.0022, 0), 0.22)
	_omrvinky(g, 20, 0.08, TV.mat(0x17120f, 1.0), 0.0035)
	if not drotom:
		return
	# dva skrútené medené drôty z jednej svorky do druhej, ponad páčku
	var med := TV.kov(0xb87038, 0.3)
	var draha := [Vector3(0, 0.036, -0.05), Vector3(0, 0.036, -0.072), Vector3(0.002, 0.062, -0.076), Vector3(0.004, 0.092, -0.045), Vector3(0.0, 0.104, 0.0), Vector3(-0.004, 0.09, 0.045), Vector3(-0.002, 0.062, 0.076), Vector3(0, 0.036, 0.072), Vector3(0, 0.036, 0.05)]
	var c := Curve3D.new()
	c.bake_interval = 0.003
	for i in draha.size():
		var tt: Vector3 = Vector3.ZERO if i == 0 or i == draha.size() - 1 else (draha[i + 1] - draha[i - 1]) * 0.2
		c.add_point(draha[i], -tt, tt)
	var L := c.get_baked_length()
	for f in [0.0, PI]:
		var q := []
		for i in 91:
			var p := c.sample_baked(L * i / 90.0)
			var s := (c.sample_baked(minf(L, L * i / 90.0 + 0.002)) - c.sample_baked(maxf(0.0, L * i / 90.0 - 0.002))).normalized()
			var bok := s.cross(Vector3.RIGHT).normalized()
			var u: float = f + i / 90.0 * TAU * 11.0
			q.append(p + (Vector3.RIGHT * cos(u) + bok * sin(u)) * 0.0014)
		PR.drot(o, q, 0.0013, med, 6)
