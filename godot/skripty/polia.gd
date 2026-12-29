extends RefCounted
## Body tvarov v pamäti počítača. Engine si hotovú sieť drží len v grafickej karte: keď ju hra chce zlúčiť s inými alebo
## upraviť, číta ju späť – a pri každom takom čítaní celá hra stojí, kým karta dokončí všetko rozrobené. Pri stavbe domu to boli
## tisíce čakaní, pri dedine ešte viac, a pri namontovaní prístroja vidno seknutie. Tu si hra body pamätá sama:
##  - hotovo(st) namiesto st.commit(): tá istá sieť, body ostanú po ruke;
##  - polia(sieť) namiesto sieť.surface_get_arrays(0);
##  - ako_siet(sieť) pre SurfaceTool.append_from / create_from.
## Základné tvary (kváder, valec, guľa…) sa počítajú rovnakými vzorcami ako v engine (overuje nastroje/vydanie/polia_test.gd).

const META := &"polia"

static var _zakladne := {}          # tvar a rozmery → body
static var _nove: Array = []        # siete, ktorých body treba len počas stavania
static var _medza := 4000
static var citani := 0              # koľkokrát sa predsa len čítalo z karty (skúšky)


## Sieť, ktorú SurfaceTool prečíta bez grafickej karty.
class Siet extends Mesh:
	var p: Array
	var druh := Mesh.PRIMITIVE_TRIANGLES

	func _get_surface_count() -> int:
		return 1

	func _surface_get_arrays(_i: int) -> Array:
		return p

	func _surface_get_primitive_type(_i: int) -> int:
		return druh

	func _get_blend_shape_count() -> int:
		return 0

	func _surface_get_material(_i: int) -> Material:
		return null

	func _surface_get_array_len(_i: int) -> int:
		return p[Mesh.ARRAY_VERTEX].size()

	func _surface_get_array_index_len(_i: int) -> int:
		return p[Mesh.ARRAY_INDEX].size() if p[Mesh.ARRAY_INDEX] != null else 0

	func _surface_get_blend_shape_arrays(_i: int) -> Array[Array]:
		return []

	func _surface_get_lods(_i: int) -> Dictionary:
		return {}

	func _surface_get_format(_i: int) -> int:
		return 0

	func _surface_set_material(_i: int, _m: Material) -> void:
		pass

	func _get_blend_shape_name(_i: int) -> StringName:
		return &""

	func _set_blend_shape_name(_i: int, _n: StringName) -> void:
		pass

	func _get_aabb() -> AABB:
		return AABB()


static func hotovo(st: SurfaceTool, natrvalo := false) -> ArrayMesh:
	return z_poli(st.commit_to_arrays(), natrvalo)


static func z_poli(p: Array, natrvalo := false) -> ArrayMesh:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p)
	zapamataj(am, p, natrvalo)
	return am


static func zapamataj(m: Mesh, p: Array, natrvalo := false) -> void:
	m.set_meta(META, p)
	if natrvalo:
		return
	_nove.append(weakref(m))
	if _nove.size() > _medza:       # dlhá hra v jednom dome: zaniknuté siete zo zoznamu preč
		_nove = _nove.filter(func(w): return w.get_ref() != null)
		_medza = maxi(4000, _nove.size() * 2)


## Dom alebo dedina už stoja: body sietí, ktoré sa len kreslia, netreba.
static func uprac() -> void:
	for w in _nove:
		var m = w.get_ref()
		if m != null and m.has_meta(META):
			m.remove_meta(META)
	_nove.clear()


## Body siete (len na čítanie – pamätajú sa aj pre ďalších).
static func body(m: Mesh, si := 0) -> Array:
	var kl := META if si == 0 else StringName("polia%d" % si)
	if m.has_meta(kl):
		return m.get_meta(kl)
	if m is PrimitiveMesh:
		return _zakladny(m)
	citani += 1
	var a := m.surface_get_arrays(si)
	m.set_meta(kl, a)      # čítala sa raz, bude treba aj nabudúce
	return a


## Body siete, ktoré si volajúci môže prepísať.
static func polia(m: Mesh, si := 0) -> Array:
	var a := body(m, si).duplicate()
	for i in a.size():
		if a[i] != null:
			a[i] = a[i].duplicate()
	return a


static func ako_siet(m: Mesh) -> Mesh:
	if m.get_surface_count() != 1:
		return m
	var s := Siet.new()
	s.p = body(m)
	if m is ArrayMesh:
		s.druh = (m as ArrayMesh).surface_get_primitive_type(0)
	return s


# --- základné tvary -------------------------------------------------------------------------

static func _zakladny(m: PrimitiveMesh) -> Array:
	var k := ""
	if not m.flip_faces and not m.add_uv2 and m.get_script() == null:
		if m is BoxMesh:
			if m.subdivide_width == 0 and m.subdivide_height == 0 and m.subdivide_depth == 0:
				k = "b|%s" % [m.size]
		elif m is CylinderMesh:
			k = "v|%s|%s|%s|%d|%d|%s|%s" % [m.top_radius, m.bottom_radius, m.height, m.radial_segments, m.rings, m.cap_top, m.cap_bottom]
		elif m is SphereMesh:
			k = "g|%s|%s|%d|%d|%s" % [m.radius, m.height, m.radial_segments, m.rings, m.is_hemisphere]
		elif m is PlaneMesh:       # aj QuadMesh
			k = "p|%s|%d|%d|%s|%d" % [m.size, m.subdivide_width, m.subdivide_depth, m.center_offset, m.orientation]
		elif m is TorusMesh:
			k = "t|%s|%s|%d|%d" % [m.inner_radius, m.outer_radius, m.rings, m.ring_segments]
	if k == "":
		citani += 1
		return m.surface_get_arrays(0)
	if not _zakladne.has(k):
		var a: Array
		match k[0]:
			"b": a = kvader(m.size)
			"v": a = _valec(m.top_radius, m.bottom_radius, m.height, m.radial_segments, m.rings, m.cap_top, m.cap_bottom)
			"g": a = _gula(m.radius, m.height, m.radial_segments, m.rings, m.is_hemisphere)
			"p": a = _plocha(m.size, m.subdivide_width, m.subdivide_depth, m.center_offset, m.orientation)
			"t": a = _prstenec(m.inner_radius, m.outer_radius, m.rings, m.ring_segments)
		_zakladne[k] = a
	return _zakladne[k]


static func _zlozka(v: PackedVector3Array, n: PackedVector3Array, t: PackedFloat32Array, u: PackedVector2Array, ii: PackedInt32Array) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = t
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = ii
	return a


## Mriežka trojuholníkov medzi dvoma radmi (rovnaké poradie ako v engine).
static func _stvorec(ii: PackedInt32Array, pred: int, teraz: int, i: int, krok := 1) -> void:
	ii.append_array([pred + i - krok, pred + i, teraz + i - krok, pred + i, teraz + i, teraz + i - krok])


## BoxMesh bez delenia.
static func kvader(s: Vector3) -> Array:
	var h := s * 0.5
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var u := PackedVector2Array()
	var ii := PackedInt32Array()
	for j in 2:
		var y := h.y - s.y * j
		for i in 2:
			var x := -h.x + s.x * i
			v.append_array([Vector3(x, y, h.z), Vector3(-x, y, -h.z)])
			n.append_array([Vector3(0, 0, 1), Vector3(0, 0, -1)])
			t.append_array([1.0, 0.0, 0.0, 1.0, -1.0, 0.0, 0.0, 1.0])
			u.append_array([Vector2(i / 3.0, j / 2.0), Vector2(2.0 / 3.0 + i / 3.0, j / 2.0)])
	for j in 2:
		var y := h.y - s.y * j
		for i in 2:
			var z := -h.z + s.z * i
			v.append_array([Vector3(h.x, y, -z), Vector3(-h.x, y, z)])
			n.append_array([Vector3(1, 0, 0), Vector3(-1, 0, 0)])
			t.append_array([0.0, 0.0, -1.0, 1.0, 0.0, 0.0, 1.0, 1.0])
			u.append_array([Vector2(1.0 / 3.0 + i / 3.0, j / 2.0), Vector2(i / 3.0, 0.5 + j / 2.0)])
	for j in 2:
		var z := -h.z + s.z * j
		for i in 2:
			var x := -h.x + s.x * i
			v.append_array([Vector3(-x, h.y, -z), Vector3(x, -h.y, -z)])
			n.append_array([Vector3(0, 1, 0), Vector3(0, -1, 0)])
			t.append_array([-1.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0])
			u.append_array([Vector2(1.0 / 3.0 + i / 3.0, 0.5 + j / 2.0), Vector2(2.0 / 3.0 + i / 3.0, 0.5 + j / 2.0)])
	for st in 3:
		var o := st * 8
		_stvorec(ii, o, o + 4, 2, 2)
		_stvorec(ii, o, o + 4, 3, 2)
	return _zlozka(v, n, t, u, ii)


static func _valec(r1: float, r2: float, vyska: float, seg: int, rady: int, hore: bool, dole: bool) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var u := PackedVector2Array()
	var ii := PackedInt32Array()
	var kr := PackedVector2Array()
	for i in seg + 1:
		kr.append(Vector2(0, 1) if i == seg else Vector2(sin(float(i) / seg * TAU), cos(float(i) / seg * TAU)))
	var sklon := (r2 - r1) / vyska
	var pred := 0
	for j in rady + 2:
		var teraz := v.size()
		var w := float(j) / (rady + 1)
		var r := r1 + (r2 - r1) * w
		var y := vyska * 0.5 - vyska * w
		for i in seg + 1:
			var q := kr[i]
			v.append(Vector3(q.x * r, y, q.y * r))
			n.append(Vector3(q.x, sklon, q.y).normalized())
			t.append_array([q.y, 0.0, -q.x, 1.0])
			u.append(Vector2(float(i) / seg, w * 0.5))
			if i > 0 and j > 0:
				_stvorec(ii, pred, teraz, i)
		pred = teraz
	for strana in 2:
		var r := r1 if strana == 0 else r2
		if not (hore if strana == 0 else dole) or r <= 0.0:
			continue
		var y := vyska * (0.5 if strana == 0 else -0.5)
		var nn := Vector3(0, 1 if strana == 0 else -1, 0)
		var stred := v.size()
		v.append(Vector3(0, y, 0))
		n.append(nn)
		t.append_array([1.0, 0.0, 0.0, 1.0])
		u.append(Vector2(0.25 if strana == 0 else 0.75, 0.75))
		for i in seg + 1:
			var q := kr[i]
			v.append(Vector3(q.x * r, y, q.y * r))
			n.append(nn)
			t.append_array([1.0, 0.0, 0.0, 1.0])
			u.append(Vector2((q.x + 1.0) * 0.25, 0.5 + (q.y + 1.0) * 0.25) if strana == 0 else Vector2(0.5 + (q.x + 1.0) * 0.25, 1.0 - (q.y + 1.0) * 0.25))
			if i > 0:
				var bod := v.size()
				ii.append_array([stred, bod - 1, bod - 2] if strana == 0 else [stred, bod - 2, bod - 1])
	return _zlozka(v, n, t, u, ii)


static func _gula(r: float, vyska: float, seg: int, rady: int, pol: bool) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var u := PackedVector2Array()
	var ii := PackedInt32Array()
	var sc := vyska / r * (1.0 if pol else 0.5)
	var pred := 0
	for j in rady + 2:
		var teraz := v.size()
		var q := float(j) / (rady + 1)
		var w := 0.0 if j == rady + 1 else sin(PI * q)
		var y := -1.0 if j == rady + 1 else cos(PI * q)
		for i in seg + 1:
			var x := 0.0 if i == seg else sin(float(i) / seg * TAU)
			var z := 1.0 if i == seg else cos(float(i) / seg * TAU)
			if pol and y < 0.0:
				v.append(Vector3(x * r * w, 0, z * r * w))
				n.append(Vector3(0, -1, 0))
			else:
				v.append(Vector3(x * w, y * sc, z * w) * r)
				n.append(Vector3(x * w * sc, y, z * w * sc).normalized())
			t.append_array([z, 0.0, -x, 1.0])
			u.append(Vector2(float(i) / seg, q))
			if i > 0 and j > 0:
				_stvorec(ii, pred, teraz, i)
		pred = teraz
	return _zlozka(v, n, t, u, ii)


static func _plocha(s: Vector2, dx: int, dz: int, posun: Vector3, smer: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var u := PackedVector2Array()
	var ii := PackedInt32Array()
	var nn: Vector3 = [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)][smer]
	var pred := 0
	for j in dz + 2:
		var teraz := v.size()
		var z := -s.y * 0.5 + s.y * j / (dz + 1.0)
		for i in dx + 2:
			var x := -s.x * 0.5 + s.x * i / (dx + 1.0)
			v.append((Vector3(0, z, x) if smer == PlaneMesh.FACE_X else (Vector3(-x, 0, -z) if smer == PlaneMesh.FACE_Y else Vector3(-x, z, 0))) + posun)
			n.append(nn)
			t.append_array([0.0, 0.0, -1.0, 1.0] if smer == PlaneMesh.FACE_X else [1.0, 0.0, 0.0, 1.0])
			u.append(Vector2(1.0 - i / (dx + 1.0), 1.0 - j / (dz + 1.0)))
			if i > 0 and j > 0:
				_stvorec(ii, pred, teraz, i)
		pred = teraz
	return _zlozka(v, n, t, u, ii)


static func _prstenec(r1: float, r2: float, rady: int, seg: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var u := PackedVector2Array()
	var ii := PackedInt32Array()
	var mn := minf(r1, r2)
	var r := (maxf(r1, r2) - mn) * 0.5
	for i in rady + 1:
		var pred := (i - 1) * (seg + 1)
		var teraz := i * (seg + 1)
		var a := float(i) / rady * TAU
		var ni := Vector2(0, -1) if i == rady else Vector2(-sin(a), -cos(a))
		for j in seg + 1:
			var b := float(j) / seg * TAU
			var nj := Vector2(-1, 0) if j == seg else Vector2(-cos(b), sin(b))
			var nk := nj * r + Vector2(mn + r, 0)
			v.append(Vector3(ni.x * nk.x, nk.y, ni.y * nk.x))
			n.append(Vector3(ni.x * nj.x, nj.y, ni.y * nj.x))
			t.append_array([ni.y, 0.0, -ni.x, 1.0])
			u.append(Vector2(float(i) / rady, float(j) / seg))
			if i > 0 and j > 0:
				ii.append_array([teraz + j - 1, pred + j, pred + j - 1, teraz + j - 1, teraz + j, pred + j])
	return _zlozka(v, n, t, u, ii)
