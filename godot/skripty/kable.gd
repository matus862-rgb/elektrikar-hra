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


const BEAMX := [-3.0, -1.5, 0.0, 1.5, 3.0]
const BHW := 0.09
const BBOT := H - 0.2


static func _tangenta(stena: String) -> Vector3:
	if stena == "back" or stena == "front":
		return Vector3(1, 0, 0)
	if stena == "left" or stena == "right":
		return Vector3(0, 0, 1)
	return Vector3.ZERO


## Kábel po strope s trámami: ide medzi trámami a cez trám po jeho spodku (ako v pôvodnej hre).
static func _tramy(A: Dictionary, B: Dictionary, off: float) -> PackedVector3Array:
	var wA: Dictionary = B if A["wall"] == "ceil" else A
	var cA: Dictionary = A if A["wall"] == "ceil" else B
	var pw: Vector3 = wA.get("e", wA["p"])
	var pc: Vector3 = cA.get("e", cA["p"])
	var cy0 := H - 0.016
	var o := 0.016
	var pruh := func(x: float) -> float:
		for b in BEAMX:
			if abs(x - b) < BHW + 0.06:
				return b + (-(BHW + 0.07) if x < b else (BHW + 0.07))
		return x
	var pts: Array = [pw]
	var x: float = pruh.call(pw.x)
	var z := pw.z
	if off != 0.0:
		var nb: float = BEAMX[0]
		for b in BEAMX:
			if abs(b - x) < abs(nb - x):
				nb = b
		x += off * (-1.0 if x < nb else 1.0)
	if abs(x - pw.x) > 0.005:
		pts.append(Vector3(pw.x, pw.y, pw.z))
		pts.append(Vector3(x, pw.y, pw.z))
	pts.append(Vector3(x, cy0, z))
	var tz: float = pc.z + ((off * (-1.0 if pc.z > pw.z else 1.0)) if off != 0.0 else 0.0)
	pts.append(Vector3(x, cy0, tz))
	z = tz
	var dir: float = sign(pc.x - x)
	var zor := BEAMX.duplicate()
	zor.sort_custom(func(a, c): return dir * (a - c) < 0)
	for b in zor:
		if (b - x) * dir > 0 and (pc.x - b) * dir > 0:
			var s1: float = b - dir * (BHW + o)
			var s2: float = b + dir * (BHW + o)
			pts.append(Vector3(s1, cy0, z))
			pts.append(Vector3(s1, BBOT - o, z))
			pts.append(Vector3(s2, BBOT - o, z))
			pts.append(Vector3(s2, cy0, z))
			x = s2
	pts.append(Vector3(pc.x, cy0, z))
	if abs(z - pc.z) > 0.005:
		pts.append(Vector3(pc.x, cy0, pc.z))
	pts.append(pc)
	if A["wall"] == "ceil":
		pts.reverse()
	return _cisti(PackedVector3Array(pts))


## Najlepšia trasa ako v pôvodnej hre: skúša odsadenia, aby sa kábel neprekrýval s inými,
## a kde iný kábel kríži, prekročí ho oblúčikom.
static func najlepsia_trasa(A: Dictionary, B: Dictionary, kap: Dictionary, cesty: Array) -> PackedVector3Array:
	var best := PackedVector3Array()
	var bs := 1e9
	var bo := 0.0
	for k in 9:
		var off := k * 0.024
		var r := trasa(A, B, kap, off)
		var sc := prekryv(r, cesty)
		if sc < bs - 0.005:
			bs = sc
			best = r
			bo = off
		if sc < 0.005:
			break
	var SH := [0.024, -0.024, 0.048, -0.048, 0.072, -0.072]
	var sa := 0.0
	if bs > 0.005:
		for v in SH:
			var r := trasa(A, B, kap, bo, v, 0.0)
			var sc := prekryv(r, cesty)
			if sc < bs - 0.005:
				bs = sc
				best = r
				sa = v
			if sc < 0.005:
				break
	if bs > 0.005:
		for v in SH:
			var r := trasa(A, B, kap, bo, sa, v)
			var sc := prekryv(r, cesty)
			if sc < bs - 0.005:
				bs = sc
				best = r
			if sc < 0.005:
				break
	return preskoc(best, cesty)


## Dĺžka, v ktorej by nový kábel ležal na už natiahnutých.
static func prekryv(pts: PackedVector3Array, cesty: Array) -> float:
	var tot := 0.0
	for k in range(1, pts.size()):
		var a := pts[k - 1]
		var b := pts[k]
		var L0 := a.distance_to(b)
		if L0 < 0.02:
			continue
		var u := (b - a) / L0
		for P in cesty:
			for j in range(1, P.size()):
				var c: Vector3 = P[j - 1]
				var e: Vector3 = P[j]
				var L1 := c.distance_to(e)
				if L1 < 0.02:
					continue
				var v := (e - c) / L1
				if abs(u.dot(v)) < 0.97:
					continue
				var ac := c - a
				var t1 := ac.dot(u)
				if (ac - u * t1).length() > 0.019:
					continue
				var t2 := (e - a).dot(u)
				var lo: float = max(0.0, min(t1, t2))
				var hi: float = min(L0, max(t1, t2))
				if hi > lo:
					tot += hi - lo
	return tot


static func _najblizsie(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3):
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	if a < 1e-6 or e < 1e-6:
		return null
	var c := d1.dot(r)
	var b := d1.dot(d2)
	var den := a * e - b * b
	if abs(den) < 1e-8:
		return null
	var s := (b * f - c * e) / den
	var t := (a * f - b * c) / den
	if s < 0 or s > 1 or t < 0 or t > 1:
		return null
	var c1 := p1 + d1 * s
	var c2 := p2 + d2 * t
	return {"s": s, "t": t, "d": c1.distance_to(c2), "p": c1, "ang": abs(d1.normalized().dot(d2.normalized()))}


static func normala_bodu(p: Vector3) -> Vector3:
	if p.y > H - 0.06:
		return Vector3(0, -1, 0)
	if abs(p.z + D) < 0.08:
		return Vector3(0, 0, 1)
	if abs(p.x + W) < 0.08:
		return Vector3(1, 0, 0)
	if abs(p.x - W) < 0.08:
		return Vector3(-1, 0, 0)
	return Vector3(0, 0, 1)


## Kde nový kábel kríži starší, prejde ponad neho malým oblúčikom.
static func preskoc(pts: PackedVector3Array, cesty: Array) -> PackedVector3Array:
	if pts.is_empty():
		return pts
	var out := PackedVector3Array([pts[0]])
	for k in range(1, pts.size()):
		var a := pts[k - 1]
		var b := pts[k]
		var L0 := a.distance_to(b)
		var hits: Array = []
		for P in cesty:
			for j in range(1, P.size()):
				var c = _najblizsie(a, b, P[j - 1], P[j])
				var Lj: float = (P[j - 1] as Vector3).distance_to(P[j])
				if c and c["d"] < 0.03 and c["ang"] < 0.85 and c["s"] * L0 > 0.09 and (1 - c["s"]) * L0 > 0.09 and c["t"] * Lj > 0.05 and (1 - c["t"]) * Lj > 0.05:
					hits.append(c)
		hits.sort_custom(func(x, y): return x["s"] < y["s"])
		var dir := (b - a).normalized()
		var posl := -1.0
		for h in hits:
			if h["s"] - posl < 0.12 / L0:
				continue
			posl = h["s"]
			var n := normala_bodu(h["p"])
			var p: Vector3 = a + dir * (float(h["s"]) * L0)
			out.append(p - dir * 0.07)
			out.append(p - dir * 0.03 + n * 0.022)
			out.append(p + n * 0.03)
			out.append(p + dir * 0.03 + n * 0.022)
			out.append(p + dir * 0.07)
		out.append(b)
	return out


## A, B = {p, e, wall}; off = odsadenie, aby sa káble neprekrývali; sa/sb = posun pri prístroji pozdĺž steny.
static func trasa(A: Dictionary, B: Dictionary, kap: Dictionary, off := 0.0, sa := 0.0, sb := 0.0) -> PackedVector3Array:
	var o := 0.016
	var strop: bool = A["wall"] == "ceil" or B["wall"] == "ceil"
	if strop and kap.get("furn", []).any(func(f): return f[0] == "beams"):
		return _tramy(A, B, off)
	var ceil_y: float = kap.get("ceilY", H - 0.025)
	var ry := func(stena: String) -> float:
		if strop:
			return ceil_y - off * 0.5
		var run_w: Dictionary = kap.get("runW", {})
		return float(run_w.get(stena, kap.get("runY", 2.8))) - off
	var pa: Vector3 = A.get("e", A["p"])
	var pb: Vector3 = B.get("e", B["p"])
	var pts := PackedVector3Array([pa])
	var ta := _tangenta(A["wall"])
	var tb := _tangenta(B["wall"])
	var pb0 := pb
	if sa != 0.0 and ta != Vector3.ZERO:
		pa = pa + ta * sa
		pts.append(pa)
	if sb != 0.0 and tb != Vector3.ZERO:
		pb = pb + tb * sb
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
		if sb != 0.0 and tb != Vector3.ZERO:
			pts.append(pb0)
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
	if sb != 0.0 and tb != Vector3.ZERO:
		pts.append(pb0)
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
	var m := ShaderMaterial.new()
	m.shader = preload("res://shadery/kabel.gdshader")
	m.set_shader_parameter("farba", farba)
	m.set_shader_parameter("napis", preload("res://ui/kabel_napis.png"))
	mi.material_override = m
	mi.set_meta("dlzka", dlz)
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
	var kum := 0.0
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var dl := a.distance_to(b)
		kum += dl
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
			mi.set_meta("d", kum - dl + s - 0.3)
			g.add_child(mi)
			var k := MeshInstance3D.new()
			k.mesh = klinec
			k.material_override = km
			k.basis = Basis(x, n, z)
			k.position = p + n * 0.0105
			k.set_meta("d", kum - dl + s - 0.3)
			g.add_child(k)
	return g


## Rýchla trubica po kvadratickej krivke A–M–B (kábel, ktorý ťaháš za sebou; stavia sa každú snímku).
static func krivka(a: Vector3, m: Vector3, b: Vector3, r := 0.016, n := 20, seg := 5) -> ArrayMesh:
	var body := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		body.append(a.lerp(m, t).lerp(m.lerp(b, t), t))
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var idx := PackedInt32Array()
	var predch := Vector3.UP
	for i in body.size():
		var tg: Vector3 = (body[mini(i + 1, n)] - body[maxi(i - 1, 0)]).normalized()
		var nn := predch - tg * predch.dot(tg)
		if nn.length() < 0.01:
			nn = tg.cross(Vector3.RIGHT)
		nn = nn.normalized()
		predch = nn
		var bn := tg.cross(nn)
		for k in seg:
			var u := TAU * k / seg
			var d := nn * cos(u) + bn * sin(u)
			v.append(body[i] + d * r)
			nr.append(d)
	for i in n:
		for k in seg:
			var k2 := (k + 1) % seg
			idx.append_array([i * seg + k, (i + 1) * seg + k2, i * seg + k2, i * seg + k, (i + 1) * seg + k, (i + 1) * seg + k2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
