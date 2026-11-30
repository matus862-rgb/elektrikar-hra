extends RefCounted
## Tvary a materiály ako v pôvodnej hre: zaoblený kváder so zrazenými hranami,
## sústružený tvar (lathe), plast s jemnou štruktúrou, kov s fotografickou textúrou.

const Z := preload("res://skripty/zdroje.gd")

static var _geo := {}
static var _mat := {}


## Zaoblený kváder (šírka, výška, hĺbka, polomer rohov) – stred v strede.
static func rb_mesh(w: float, h: float, d: float, r: float) -> ArrayMesh:
	var k := "%s|%s|%s|%s" % [w, h, d, r]
	if _geo.has(k):
		return _geo[k]
	var b: float = min(r * 0.6, d * 0.3, w * 0.25, h * 0.25)
	var rr: float = max(0.0005, min(r, w / 2 - b - 0.0005, h / 2 - b - 0.0005))
	var hw := w / 2 - b
	var hh := h / 2 - b
	# obrys zaobleného obdĺžnika (proti smeru hodinových ručičiek)
	var obrys: Array[Vector2] = []
	var seg := 5
	var rohy := [Vector2(hw - rr, -hh + rr), Vector2(hw - rr, hh - rr), Vector2(-hw + rr, hh - rr), Vector2(-hw + rr, -hh + rr)]
	var uhly := [-PI / 2, 0.0, PI / 2, PI]
	for i in 4:
		for s in seg + 1:
			var u: float = uhly[i] + (PI / 2) * s / seg
			obrys.append(rohy[i] + Vector2(cos(u), sin(u)) * rr)
	var n := obrys.size()
	# vrstvy: (posun obrysu von, z)
	var vrstvy: Array = []
	var bs := 3
	var hd: float = max(0.0005, d / 2 - b)
	for s in bs + 1:
		var t := (PI / 2) * s / bs
		vrstvy.append([b * sin(t), -hd - b * cos(t)])
	for s in bs + 1:
		var t := (PI / 2) * s / bs
		vrstvy.append([b * cos(t), hd + b * sin(t)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var bod := func(i: int, v: Array) -> Vector3:
		var p: Vector2 = obrys[i % n]
		var dirn := Vector2.ZERO
		# normála obrysu v bode
		var a: Vector2 = obrys[(i - 1 + n) % n]
		var c: Vector2 = obrys[(i + 1) % n]
		var tng := (c - a).normalized()
		dirn = Vector2(tng.y, -tng.x)
		var q: Vector2 = p + dirn * v[0]
		return Vector3(q.x, q.y, v[1])
	for li in range(1, vrstvy.size()):
		for i in n:
			var a0: Vector3 = bod.call(i, vrstvy[li - 1])
			var a1: Vector3 = bod.call(i + 1, vrstvy[li - 1])
			var b0: Vector3 = bod.call(i, vrstvy[li])
			var b1: Vector3 = bod.call(i + 1, vrstvy[li])
			for v in [a0, b1, a1, a0, b0, b1]:
				st.set_uv(Vector2(v.x + v.z, v.y))
				st.add_vertex(v)
	# predná a zadná plocha – vlastná skupina, aby sa normály nemiešali s hranami
	st.set_smooth_group(1)
	for strana in [-1, 1]:
		var z: float = (hd + b) * strana
		for i in n:
			var p0: Vector2 = obrys[i]
			var p1: Vector2 = obrys[(i + 1) % n]
			var tri := [Vector3(0, 0, z), Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z)]
			if strana > 0:
				tri = [tri[0], tri[2], tri[1]]
			for v in tri:
				st.set_uv(Vector2(v.x, v.y))
				st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit()
	_geo[k] = m
	return m


## Sústružený tvar: body [polomer, výška] okolo osi Y.
static func lathe_mesh(body: Array, seg := 28) -> ArrayMesh:
	var k := str(body) + str(seg)
	if _geo.has(k):
		return _geo[k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, body.size()):
		var p0: Array = body[i - 1]
		var p1: Array = body[i]
		for s in seg:
			var u0 := TAU * s / seg
			var u1 := TAU * (s + 1) / seg
			var a := Vector3(cos(u0) * p0[0], p0[1], sin(u0) * p0[0])
			var b := Vector3(cos(u1) * p0[0], p0[1], sin(u1) * p0[0])
			var c := Vector3(cos(u0) * p1[0], p1[1], sin(u0) * p1[0])
			var d := Vector3(cos(u1) * p1[0], p1[1], sin(u1) * p1[0])
			for v in [a, b, c, b, d, c]:
				st.set_uv(Vector2(atan2(v.z, v.x) / TAU, v.y * 4))
				st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit()
	_geo[k] = m
	return m


static func plast(c: int, drs := 0.36, lak := 0.4) -> StandardMaterial3D:
	var k := "p%d|%s|%s" % [c, drs, lak]
	if _mat.has(k):
		return _mat[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = Z.farba(c)
	m.roughness = max(drs, 0.42)
	m.clearcoat_enabled = lak > 0
	m.clearcoat = lak
	m.clearcoat_roughness = 0.35
	var id := "porcelain_001" if lak >= 0.7 else "plast_010"
	if Z.ma_sadu(id):
		m.normal_enabled = true
		m.normal_texture = Z.textura("materialy/%s_nor.jpg" % id, false)
		m.normal_scale = 0.3
		m.uv1_scale = Vector3(7, 7, 1)
		m.uv1_triplanar = true
	_mat[k] = m
	return m


static func kov(c: int, drs := 0.32) -> StandardMaterial3D:
	var k := "k%d|%s" % [c, drs]
	if _mat.has(k):
		return _mat[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = Z.farba(c)
	m.metallic = 0.85
	m.roughness = drs
	if Z.ma_sadu("metal_009"):
		m.normal_enabled = true
		m.normal_texture = Z.textura("materialy/metal_009_nor.jpg", false)
		m.normal_scale = 0.5
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(3, 3, 3)
	_mat[k] = m
	return m


static func mat(c: int, drs := 0.6) -> StandardMaterial3D:
	var k := "m%d|%s" % [c, drs]
	if _mat.has(k):
		return _mat[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = Z.farba(c)
	m.roughness = drs
	_mat[k] = m
	return m


static func mi(r: Node3D, mesh: Mesh, m: Material, p: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var x := MeshInstance3D.new()
	x.mesh = mesh
	x.material_override = m
	x.position = p
	x.rotation = rot
	r.add_child(x)
	return x


static func rb(r: Node3D, w: float, h: float, d: float, rad: float, m: Material, p: Vector3) -> MeshInstance3D:
	return mi(r, rb_mesh(w, h, d, rad), m, p)


static func lathe(r: Node3D, body: Array, m: Material, p: Vector3, rot := Vector3.ZERO, seg := 28) -> MeshInstance3D:
	return mi(r, lathe_mesh(body, seg), m, p, rot)


static func bx(r: Node3D, s: Vector3, m: Material, p: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	return mi(r, b, m, p)


static func cy(r: Node3D, r1: float, r2: float, h: float, m: Material, p: Vector3, rot := Vector3.ZERO, seg := 20) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r1
	c.bottom_radius = r2
	c.height = h
	c.radial_segments = seg
	return mi(r, c, m, p, rot)


static func napis(r: Node3D, text: String, sirka: float, vyska: float, pozadie: Color, farba: Color, p: Vector3, velkost := 26) -> MeshInstance3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = velkost
	l.pixel_size = vyska / velkost * 0.9
	l.modulate = farba
	l.outline_size = 0
	l.position = p + Vector3(0, 0, 0.0004)
	l.double_sided = false
	r.add_child(l)
	var q := QuadMesh.new()
	q.size = Vector2(sirka, vyska)
	var m := StandardMaterial3D.new()
	m.albedo_color = pozadie
	var x := mi(r, q, m, p)
	if pozadie.a < 0.01:
		x.visible = false
	return x


## Hlavička skrutky (v smere +Z).
static func skrutka(r: Node3D, p: Vector3, rr := 0.0045) -> void:
	cy(r, rr, rr, 0.003, kov(0xc3c9ce), p, Vector3(PI / 2, 0, 0), 10)
	bx(r, Vector3(rr * 1.5, rr * 0.35, 0.001), mat(0x333333), p + Vector3(0, 0, 0.0018))
