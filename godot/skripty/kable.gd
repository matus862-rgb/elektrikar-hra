extends RefCounted
## Ťahanie káblov po stene a strope (trasa ako v pôvodnej hre) a ich 3D trubica.

const W := 4.0
const D := 3.0
const H := 3.0


static func dotyk_stena(stena: String) -> Vector3:
	match stena:
		"back":
			return Vector3(1, 0, 0)
		"left", "right":
			return Vector3(0, 0, 1)
	return Vector3.ZERO


static func normala(stena: String) -> Vector3:
	match stena:
		"back":
			return Vector3(0, 0, 1)
		"left":
			return Vector3(1, 0, 0)
		"right":
			return Vector3(-1, 0, 0)
		"ceil":
			return Vector3(0, -1, 0)
	return Vector3(0, 0, 1)


## A, B = {p, e, wall}; off = odsadenie, aby sa káble neprekrývali.
static func trasa(A: Dictionary, B: Dictionary, kap: Dictionary, off := 0.0) -> PackedVector3Array:
	var o := 0.016
	var strop: bool = A["wall"] == "ceil" or B["wall"] == "ceil"
	var ceil_y: float = kap.get("ceilY", H - 0.025)
	var ry := func(stena: String) -> float:
		if strop:
			return ceil_y - off * 0.5
		var run_w: Dictionary = kap.get("runW", {})
		return float(run_w.get(stena, kap.get("runY", 2.8))) - off
	var pa: Vector3 = A.get("e", A["p"])
	var pb: Vector3 = B.get("e", B["p"])
	var pts := PackedVector3Array([pa])
	if strop:
		var p1 := Vector3(pa.x, ceil_y, pa.z)
		var p2 := Vector3(pb.x, ceil_y, pb.z)
		var dv := p2 - p1
		dv.y = 0
		var nn := Vector3(-dv.z, 0, dv.x).normalized() if dv.length_squared() > 1e-6 else Vector3(1, 0, 0)
		if A["wall"] != "ceil":
			pts.append(p1)
		if off != 0.0:
			pts.append(p1 + nn * off * 1.1)
			pts.append(p2 + nn * off * 1.1)
		if B["wall"] != "ceil":
			pts.append(p2)
		pts.append(pb)
		return _cisti(pts)
	pts.append(Vector3(pa.x, ry.call(A["wall"]), pa.z))
	if A["wall"] != B["wall"]:
		var lb := Vector2(-W + o, -D + o)
		var rb := Vector2(W - o, -D + o)
		var postup: Array
		if A["wall"] == "left" and B["wall"] == "right":
			postup = [["left", "back", lb], ["back", "right", rb]]
		elif A["wall"] == "right" and B["wall"] == "left":
			postup = [["right", "back", rb], ["back", "left", lb]]
		else:
			postup = [[A["wall"], B["wall"], lb if (A["wall"] == "left" or B["wall"] == "left") else rb]]
		for s in postup:
			var c: Vector2 = s[2]
			pts.append(Vector3(c.x, ry.call(s[0]), c.y))
			pts.append(Vector3(c.x, ry.call(s[1]), c.y))
	pts.append(Vector3(pb.x, ry.call(B["wall"]), pb.z))
	pts.append(pb)
	return _cisti(pts)


static func _cisti(p: PackedVector3Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in p.size():
		if i == 0 or p[i].distance_to(p[i - 1]) > 0.01:
			o.append(p[i])
	return o


static func dlzka(p: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, p.size()):
		l += p[i].distance_to(p[i - 1])
	return l


## Trubica kábla so zaoblenými rohmi; vráti MeshInstance3D.
static func trubica(pts: PackedVector3Array, farba: Color, r := 0.0085) -> MeshInstance3D:
	# zaoblenie rohov
	var hl := PackedVector3Array()
	var rr := 0.06
	for i in pts.size():
		if i == 0 or i == pts.size() - 1:
			hl.append(pts[i])
			continue
		var a := pts[i - 1]
		var b := pts[i]
		var c := pts[i + 1]
		var s0: float = min(rr, a.distance_to(b) * 0.45)
		var s1: float = min(rr, b.distance_to(c) * 0.45)
		var b0 := b + (a - b).normalized() * s0
		var b1 := b + (c - b).normalized() * s1
		for k in 7:
			var t := k / 6.0
			hl.append(b0.lerp(b, t).lerp(b.lerp(b1, t), t))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 8
	var dlz := 0.0
	var predch := Vector3.UP
	var kruhy: Array = []
	for i in hl.size():
		var t: Vector3
		if i == 0:
			t = (hl[1] - hl[0]).normalized()
		elif i == hl.size() - 1:
			t = (hl[i] - hl[i - 1]).normalized()
		else:
			t = (hl[i + 1] - hl[i - 1]).normalized()
		if i > 0:
			dlz += hl[i].distance_to(hl[i - 1])
		var n := predch - t * predch.dot(t)
		if n.length() < 0.01:
			n = t.cross(Vector3.RIGHT)
		n = n.normalized()
		predch = n
		var bn := t.cross(n)
		var kruh := []
		for s in seg + 1:
			var u := TAU * s / seg
			var dir := n * cos(u) + bn * sin(u)
			kruh.append([hl[i] + dir * r, dir, Vector2(dlz / 0.45, float(s) / seg)])
		kruhy.append(kruh)
	for i in range(1, kruhy.size()):
		for s in seg:
			var q := [kruhy[i - 1][s], kruhy[i - 1][s + 1], kruhy[i][s + 1], kruhy[i][s]]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[idx][1])
				st.set_uv(q[idx][2])
				st.add_vertex(q[idx][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = farba
	m.roughness = 0.38
	m.clearcoat_enabled = true
	m.clearcoat = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


## Príchytky kábla po stene a strope (každých ~30 cm, nie v ohyboch).
static func prichytky(pts: PackedVector3Array, farba := Color(0.93, 0.92, 0.89)) -> Node3D:
	var g := Node3D.new()
	g.name = "Prichytky"
	var TV = load("res://skripty/tvary.gd")
	var mesh: ArrayMesh = TV.rb_mesh(0.018, 0.026, 0.012, 0.004)
	var mt := StandardMaterial3D.new()
	mt.albedo_color = farba
	mt.roughness = 0.45
	var klinec := CylinderMesh.new()
	klinec.top_radius = 0.0025
	klinec.bottom_radius = 0.0025
	klinec.height = 0.002
	klinec.radial_segments = 8
	var km := StandardMaterial3D.new()
	km.albedo_color = Color(0.55, 0.57, 0.6)
	km.metallic = 0.8
	km.roughness = 0.35
	var roviny := [[0, -W, Vector3(1, 0, 0)], [0, W, Vector3(-1, 0, 0)], [2, -D, Vector3(0, 0, 1)], [2, 3.0, Vector3(0, 0, -1)], [1, H, Vector3(0, -1, 0)], [1, 0.0, Vector3(0, 1, 0)]]
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var dl := a.distance_to(b)
		if dl < 0.2:
			continue
		var t := (b - a) / dl
		var s := 0.12
		while s < dl - 0.1:
			var p := a + t * s
			s += 0.3
			var n := Vector3.ZERO
			for r in roviny:
				if abs(p[r[0]] - r[1]) < 0.06:
					n = r[2]
					break
			if n == Vector3.ZERO or abs(n.dot(t)) > 0.1:
				continue
			var x := t
			var z := t.cross(n).normalized()
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mt
			# mostík cez kábel: dlhá strana naprieč káblom
			mi.basis = Basis(x, -z, n)
			mi.position = p + n * 0.004
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_child(mi)
			var k := MeshInstance3D.new()
			k.mesh = klinec
			k.material_override = km
			k.basis = Basis(x, n, z)
			k.position = p + n * 0.0105
			g.add_child(k)
	return g
