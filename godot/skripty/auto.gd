extends RefCounted
## Osobné auto z deväťdesiatych rokov (vlastný tvar, bez značky). Karoséria je plynulá plocha s vyrezanými
## podbehmi, zaoblenými rohmi a vypuklými sklami; siete sa vyrobia raz a zdieľajú ich všetky autá.
## Predok smeruje k −Z, kolesá sú uzly „Koleso“ (otáčajú sa okolo osi X).

const TV := preload("res://skripty/tvary.gd")
const PST := preload("res://skripty/postava.gd")

const ZF := -2.16
const ZR := 2.16
const KOLESA_Z := [-1.38, 1.36]
const R_PODBEH := 0.378
const Y_KOLESO := 0.33
const PLECO := 0.05      # výška zaoblenia pod oknami a kapotou
const VTIAHNUTIE := 0.06

# obrysové krivky [z, hodnota]
const SIRKA := [[-2.16, 0.68], [-2.1, 0.77], [-1.98, 0.825], [-1.6, 0.86], [-0.9, 0.876], [0.2, 0.882], [1.1, 0.876], [1.7, 0.858], [2.0, 0.825], [2.1, 0.785], [2.16, 0.7]]
const PAS := [[-2.16, 0.69], [-2.06, 0.755], [-1.8, 0.805], [-1.3, 0.856], [-0.95, 0.893], [0.0, 0.925], [1.0, 0.95], [1.9, 0.975], [2.08, 0.965], [2.16, 0.94]]
const STRECHA := [[-0.32, 1.338], [0.0, 1.372], [0.6, 1.39], [1.2, 1.38], [1.68, 1.342]]

static var _siete := {}
static var _mt := {}


static func _krivka(b: Array, z: float) -> float:
	if z <= b[0][0]:
		return b[0][1]
	if z >= b[-1][0]:
		return b[-1][1]
	var i := 0
	while z > b[i + 1][0]:
		i += 1
	var h: float = b[i + 1][0] - b[i][0]
	var t: float = (z - b[i][0]) / h
	var sk := func(j: int) -> float:
		if j <= 0:
			return (b[1][1] - b[0][1]) / (b[1][0] - b[0][0])
		if j >= b.size() - 1:
			return (b[-1][1] - b[-2][1]) / (b[-1][0] - b[-2][0])
		var a1: float = (b[j][1] - b[j - 1][1]) / (b[j][0] - b[j - 1][0])
		var a2: float = (b[j + 1][1] - b[j][1]) / (b[j + 1][0] - b[j][0])
		return 0.0 if a1 * a2 <= 0.0 else 2.0 * a1 * a2 / (a1 + a2)
	var m0: float = sk.call(i)
	var m1: float = sk.call(i + 1)
	var t2 := t * t
	var t3 := t2 * t
	return (2 * t3 - 3 * t2 + 1) * b[i][1] + (t3 - 2 * t2 + t) * h * m0 + (-2 * t3 + 3 * t2) * b[i + 1][1] + (t3 - t2) * h * m1


## Bod na boku karosérie (pravá strana, x > 0).
static func _bok(z: float, y: float) -> Vector3:
	var w := _krivka(SIRKA, z)
	var yp := _krivka(PAS, z)
	var v := clampf((y - 0.2) / maxf(yp - 0.2, 0.01), 0.0, 1.0)
	# vypuklý bok s jemným prelisom tesne pod pásom
	var x := w * (0.945 + 0.055 * sin(PI * clampf(v * 0.86 + 0.13, 0.0, 1.0)))
	x += 0.006 * smoothstep(0.62, 0.68, v) * (1.0 - smoothstep(0.7, 0.86, v))
	var h := yp - y
	if h < PLECO:
		var q := 1.0 - clampf(h / PLECO, 0.0, 1.0)
		x -= VTIAHNUTIE * (1.0 - sqrt(maxf(0.0, 1.0 - q * q)))
	return Vector3(x, y, z)


static func _bok_n(z: float, y: float) -> Vector3:
	var e := 0.004
	var yp := _krivka(PAS, z)
	var y1 := minf(y + e, yp - 0.0004)
	var y0 := y1 - 2.0 * e
	var dy := _bok(z, y1) - _bok(z, y0)
	var dz := _bok(minf(z + e, ZR), y1) - _bok(maxf(z - e, ZF), y1)
	return dy.cross(dz).normalized() * (1.0 if dy.cross(dz).x > 0.0 else -1.0)


static func _x_hore(z: float) -> float:
	return _bok(z, _krivka(PAS, z)).x


static func _spodok(z: float) -> float:
	var y := 0.215
	for kz in KOLESA_Z:
		var d: float = absf(z - kz)
		if d < R_PODBEH:
			y = maxf(y, Y_KOLESO + sqrt(R_PODBEH * R_PODBEH - d * d))
	# prevýšenie pod nárazníkmi
	if z < -1.76:
		y = maxf(y, 0.26)
	if z > 1.74:
		y = maxf(y, 0.27)
	return y


## Sieť z funkcie f(u, v) -> Vector3 (u, v v rozsahu 0–1); normály z okolia bodu.
static func _plocha(k: String, f: Callable, nu: int, nv: int, von: Vector3, obojstranne := false) -> ArrayMesh:
	if _siete.has(k):
		return _siete[k]
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var uu := PackedVector2Array()
	var ii := PackedInt32Array()
	var e := 0.002
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			var p: Vector3 = f.call(u, v)
			var du: Vector3 = f.call(minf(u + e, 1.0), v) - f.call(maxf(u - e, 0.0), v)
			var dv: Vector3 = f.call(u, minf(v + e, 1.0)) - f.call(u, maxf(v - e, 0.0))
			var n := du.cross(dv).normalized()
			if n.dot(von) < 0.0:
				n = -n
			vv.append(p)
			nn.append(n)
			uu.append(Vector2(p.x + p.z, p.y))
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			_stvorec(ii, vv, nn, a, a + 1, a + nu + 2, a + nu + 1)
	var am := _sprav(vv, nn, uu, ii)
	_siete[k] = am
	return am


## Pridá štvoruholník so správnym smerom (predná strana podľa normály).
static func _stvorec(ii: PackedInt32Array, vv: PackedVector3Array, nn: PackedVector3Array, a: int, b: int, c: int, d: int) -> void:
	var gn := (vv[c] - vv[a]).cross(vv[d] - vv[b])
	if gn.dot(nn[a] + nn[c]) < 0.0:
		ii.append_array(PackedInt32Array([a, b, c, a, c, d]))
	else:
		ii.append_array(PackedInt32Array([a, c, b, a, d, c]))


static func _sprav(vv: PackedVector3Array, nn: PackedVector3Array, uu: PackedVector2Array, ii: PackedInt32Array) -> ArrayMesh:
	var tt := PackedFloat32Array()
	for n in nn:
		var t := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		tt.append_array(PackedFloat32Array([t.x, t.y, t.z, 1.0]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vv
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uu
	arr[Mesh.ARRAY_TANGENT] = tt
	arr[Mesh.ARRAY_INDEX] = ii
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Bočnica od prahu po okná so skutočne vyrezanými podbehmi; aj zahnutý lem podbehu.
static func _bocnica(s: float) -> ArrayMesh:
	var k := "bocnica%d" % int(s)
	if _siete.has(k):
		return _siete[k]
	var stlpce := []
	var z := ZF
	while z < ZR:
		stlpce.append(z)
		var krok := 0.045
		for kz in KOLESA_Z:
			if absf(z - kz) < R_PODBEH + 0.03:
				krok = 0.016 if absf(absf(z - kz) - R_PODBEH) < 0.05 else 0.028
		z += krok
	stlpce.append(ZR)
	for kz in KOLESA_Z:
		for q in [-1.0, 1.0]:
			for d in [0.0, 0.0008, -0.0008]:
				stlpce.append(kz + q * (R_PODBEH + d))
	for zz in [-1.76, -1.7601, 1.74, 1.7401]:
		stlpce.append(zz)
	stlpce.sort()
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var uu := PackedVector2Array()
	var ii := PackedInt32Array()
	var hor := [0.05, 0.036, 0.024, 0.014, 0.006, 0.0015, 0.0]
	var dol := 9
	var riad := dol + hor.size()
	for zz in stlpce:
		var y0 := _spodok(zz)
		var yp := _krivka(PAS, zz)
		for j in riad:
			var y: float = lerpf(y0, yp - PLECO, pow(float(j) / dol, 0.9)) if j < dol else yp - hor[j - dol]
			var p := _bok(zz, y)
			var n := _bok_n(zz, y)
			vv.append(Vector3(p.x * s, p.y, p.z))
			nn.append(Vector3(n.x * s, n.y, n.z))
			uu.append(Vector2(p.z, p.y))
	for i in stlpce.size() - 1:
		if stlpce[i + 1] - stlpce[i] < 1e-6:
			continue
		for j in riad - 1:
			_stvorec(ii, vv, nn, i * riad + j, (i + 1) * riad + j, (i + 1) * riad + j + 1, i * riad + j + 1)
	# lem podbehu: pás zahnutý dovnútra
	for kz in KOLESA_Z:
		var seg := 26
		var a0 := asin((0.215 - Y_KOLESO) / R_PODBEH)
		var zac := vv.size()
		for i in seg + 1:
			var u := lerpf(a0, PI - a0, float(i) / seg)
			var zz: float = kz + cos(u) * R_PODBEH
			var y := Y_KOLESO + sin(u) * R_PODBEH
			var p := _bok(zz, y)
			var n := Vector3(0, -sin(u), -cos(u))
			for d in [0.0, 0.045]:
				vv.append(Vector3((p.x - d) * s, y, zz))
				nn.append(n)
				uu.append(Vector2(u, d))
		for i in seg:
			_stvorec(ii, vv, nn, zac + i * 2, zac + i * 2 + 2, zac + i * 2 + 3, zac + i * 2 + 1)
	var am := _sprav(vv, nn, uu, ii)
	_siete[k] = am
	return am


## Pás na boku karosérie pozdĺž lomenej čiary [z, y] (škára dverí, ochranná lišta), mierne nad povrchom.
static func _pas_boku(k0: String, s: float, body: Array, sirka: float, von: float) -> ArrayMesh:
	var k := "%s|%d" % [k0, int(s)]
	if _siete.has(k):
		return _siete[k]
	var husto := []
	for i in body.size() - 1:
		var a := Vector2(body[i][0], body[i][1])
		var b := Vector2(body[i + 1][0], body[i + 1][1])
		var n := maxi(1, int(ceil(a.distance_to(b) / 0.04)))
		for j in n:
			husto.append(a.lerp(b, float(j) / n))
	husto.append(Vector2(body[-1][0], body[-1][1]))
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var uu := PackedVector2Array()
	var ii := PackedInt32Array()
	for i in husto.size():
		var sm: Vector2 = (husto[mini(i + 1, husto.size() - 1)] - husto[maxi(i - 1, 0)]).normalized()
		var ko := Vector2(-sm.y, sm.x) * sirka * 0.5
		for q in [-1.0, 1.0]:
			var b: Vector2 = husto[i] + ko * q
			var n := _bok_n(b.x, b.y)
			var p := _bok(b.x, b.y) + n * von
			vv.append(Vector3(p.x * s, p.y, p.z))
			nn.append(Vector3(n.x * s, n.y, n.z))
			uu.append(Vector2(i, q))
	for i in husto.size() - 1:
		_stvorec(ii, vv, nn, i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1)
	var am := _sprav(vv, nn, uu, ii)
	_siete[k] = am
	return am


## Nárazník: profil ťahaný po pôdoryse okolo rohov (q = -1 predný, 1 zadný).
static func _naraznik(q: float) -> ArrayMesh:
	var k := "naraznik%d" % int(q)
	if _siete.has(k):
		return _siete[k]
	var trasa := []
	var od := 1.755 if q < 0 else 1.745
	var kon := 2.16
	for i in 12:
		var z := q * lerpf(od, kon, float(i) / 12.0)
		trasa.append(Vector2(_bok(z, 0.42).x, z))
	var xr: float = _bok(q * kon, 0.42).x
	for i in 25:
		var u := lerpf(1.0, -1.0, i / 24.0)
		trasa.append(Vector2(xr * u, q * (kon + 0.035 * (1.0 - u * u))))
	for i in 12:
		var z := q * lerpf(kon, od, float(i + 1) / 12.0)
		trasa.append(Vector2(-_bok(z, 0.42).x, z))
	# profil: [von, výška]
	var pf := [[-0.02, 0.235], [0.012, 0.238], [0.03, 0.255], [0.036, 0.3], [0.036, 0.36], [0.05, 0.372], [0.055, 0.385], [0.055, 0.455], [0.05, 0.47], [0.036, 0.478], [0.03, 0.505], [0.012, 0.518], [-0.01, 0.52]]
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var uu := PackedVector2Array()
	var ii := PackedInt32Array()
	for i in trasa.size():
		var sm: Vector2 = (trasa[mini(i + 1, trasa.size() - 1)] - trasa[maxi(i - 1, 0)]).normalized()
		var von := Vector2(sm.y, -sm.x)
		if von.dot(trasa[i] - Vector2(0, q * 1.2)) < 0.0:
			von = -von
		for j in pf.size():
			var p2: Vector2 = trasa[i] + von * float(pf[j][0])
			vv.append(Vector3(p2.x, pf[j][1], p2.y))
			var a: Array = pf[maxi(j - 1, 0)]
			var b: Array = pf[mini(j + 1, pf.size() - 1)]
			var np := Vector2(b[1] - a[1], -(b[0] - a[0])).normalized()
			nn.append(Vector3(von.x * np.x, np.y, von.y * np.x).normalized())
			uu.append(Vector2(i * 0.05, pf[j][1]))
	var r := pf.size()
	for i in trasa.size() - 1:
		for j in r - 1:
			_stvorec(ii, vv, nn, i * r + j, (i + 1) * r + j, (i + 1) * r + j + 1, i * r + j + 1)
	var am := _sprav(vv, nn, uu, ii)
	_siete[k] = am
	return am


## Plocha svetla obtočená okolo rohu karosérie: od x0 na čele po z1 na boku, medzi výškami y0 a y1.
static func _roh(k0: String, q: float, s: float, x0: float, z1: float, y0: float, y1: float, von: float) -> ArrayMesh:
	var f := func(u: float, v: float) -> Vector3:
		var y := lerpf(y0, y1, v)
		var xr: float = _bok(q * 2.16, y).x
		var l1 := xr - x0
		var l2 := 2.16 - z1
		var d := u * (l1 + l2)
		# hrany svetla sa zaoblia dovnútra
		var o := von * (1.0 - pow(absf(v * 2.0 - 1.0), 8.0)) * (1.0 - pow(absf(u * 2.0 - 1.0), 14.0))
		if d < l1:
			var x := x0 + d
			return Vector3(x * s, y, q * (2.16 + 0.035 * (1.0 - pow(x / xr, 2.0)) + o))
		var z := q * (2.16 - (d - l1))
		var p := _bok(z, y) + _bok_n(z, y) * o
		return Vector3(p.x * s, p.y, p.z)
	return _plocha("%s|%d" % [k0, int(s)], f, 22, 10, Vector3(s * 0.7, 0, q))


# --- plochy kabíny (všetky pre u, v v rozsahu 0–1) ------------------------------------------------

static func _y_strecha(z: float) -> float:
	return _krivka(STRECHA, z)


## Bočné okno: spodok na páse, vrch na hrane strechy.
static func _bok_okna(zb: float, zt: float, v: float, von := 0.0) -> Vector3:
	var zd := lerpf(zb, zt, v)
	var yb := _krivka(PAS, zb) - 0.004
	var dol := Vector3(_x_hore(zb) - 0.004, yb, zb)
	var hor := Vector3(0.612, _y_strecha(zt) - 0.012, zt)
	var p := dol.lerp(hor, v)
	p.x += 0.028 * sin(PI * v) + von
	p.z = zd
	return p


static func _celne(u: float, v: float, von := 0.0) -> Vector3:
	var x := u * 2.0 - 1.0
	var dol := Vector3(x * 0.79, 0.905 + 0.028 * (1.0 - x * x), -1.0 + 0.13 * x * x)
	var hor := Vector3(x * 0.607, 1.334 + 0.02 * (1.0 - x * x), -0.335 + 0.055 * x * x)
	var p := dol.lerp(hor, v)
	return p + Vector3(0, 0.55, -0.83) * (0.022 * sin(PI * v) + von)


static func _zadne(u: float, v: float, von := 0.0) -> Vector3:
	var x := u * 2.0 - 1.0
	var dol := Vector3(x * 0.735, 0.985 + 0.012 * (1.0 - x * x), 2.03 - 0.09 * x * x)
	var hor := Vector3(x * 0.607, 1.335 + 0.02 * (1.0 - x * x), 1.7 - 0.05 * x * x)
	var p := dol.lerp(hor, v)
	return p + Vector3(0, 0.6, 0.8) * (0.02 * sin(PI * v) + von)


static func _material(k: String, tvorba: Callable) -> Material:
	if not _mt.has(k):
		_mt[k] = tvorba.call()
	return _mt[k]


static func _rur(g: Node3D, body: Array, r: float, mt: Material, seg := 10) -> void:
	for i in body.size() - 1:
		var a: Vector3 = body[i]
		var b: Vector3 = body[i + 1]
		var c := TV.cy(g, r, r, a.distance_to(b), mt, (a + b) * 0.5, Vector3.ZERO, seg)
		c.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
		if i > 0:
			var s := SphereMesh.new()
			s.radius = r
			s.height = r * 2.0
			s.radial_segments = seg
			s.rings = 5
			TV.mi(g, s, mt, a)


static var _vzory := {}     # poskladané auto (obyčajné, elektrické) a jeho farba; ďalšie sú kópie s iným lakom

const PORT := Vector3(0, 0.61, -2.212)      # nabíjacia zásuvka elektromobilu v predku, kde bola mriežka chladiča

## Postaví auto do uzla g. Skladá sa zo stoviek plôch, preto sa tvar vyrobí iba raz.
## ev = obecný elektromobil: namiesto mriežky má nabíjaciu zásuvku, nemá výfuk a na dverách nesie nápis obce.
static func postav(g: Node3D, farba: int, ev := false) -> void:
	if not _vzory.has(ev):
		var v := Node3D.new()
		_zloz(v, farba, ev)
		for u in v.find_children("*", "", true, false):
			if not u.is_queued_for_deletion():
				u.owner = v
		var ps := PackedScene.new()
		ps.pack(v)
		_vzory[ev] = [ps, farba]
		v.free()
	var k: Node = _vzory[ev][0].instantiate()
	var povodny := _lak(_vzory[ev][1])
	var novy := _lak(farba)
	for u in k.find_children("*", "", true, false):
		if u is MeshInstance3D and u.material_override == povodny:
			u.material_override = novy
	for ch in k.get_children():
		k.remove_child(ch)
		_bez_vlastnika(ch)
		g.add_child(ch)
	k.free()


static func _bez_vlastnika(u: Node) -> void:
	u.owner = null
	for ch in u.get_children():
		_bez_vlastnika(ch)


static func _lak(farba: int) -> Material:
	return _material("lak%x" % farba, func():
		var x := StandardMaterial3D.new()
		x.albedo_color = Color.hex((farba << 8) | 0xff)
		x.metallic = 0.35
		x.roughness = 0.3
		x.clearcoat_enabled = true
		x.clearcoat = 0.9
		x.clearcoat_roughness = 0.07
		return x)


static func _zloz(g: Node3D, farba: int, ev := false) -> void:
	var t := Node3D.new()
	t.name = "Karoseria"
	g.add_child(t)
	var lak: Material = _lak(farba)
	var sklo: Material = _material("sklo", func():
		var x := StandardMaterial3D.new()
		x.albedo_color = Color(0.05, 0.07, 0.08, 0.72)
		x.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		x.metallic = 0.2
		x.metallic_specular = 0.9
		x.roughness = 0.03
		return x)
	var tma := TV.mat(0x0a0b0c, 0.95)
	var plast := TV.mat(0x26282b, 0.68)
	var guma := TV.mat(0x111213, 0.88)
	var chrom := TV.kov(0xd3d7da, 0.16)
	var spara := TV.mat(0x070708, 0.9)

	for s in [-1.0, 1.0]:
		TV.mi(t, _bocnica(s), lak, Vector3.ZERO)
		# škáry dverí, tankovacie viečko, ochranná lišta
		var sz := func(a: float) -> float: return _krivka(PAS, a) - 0.012
		TV.mi(t, _pas_boku("dv1", s, [[-0.86, sz.call(-0.86)], [-0.9, 0.7], [-0.9, 0.29], [-0.86, 0.255], [0.16, 0.255], [0.2, 0.29], [0.2, sz.call(0.2)]], 0.0075, 0.0012), spara, Vector3.ZERO)
		TV.mi(t, _pas_boku("dv2", s, [[0.2, 0.29], [0.24, 0.255], [0.86, 0.255], [0.93, 0.31], [0.985, 0.47], [1.06, 0.6], [1.2, 0.72], [1.27, sz.call(1.27)]], 0.0075, 0.0012), spara, Vector3.ZERO)
		TV.mi(t, _pas_boku("lista", s, [[-0.985, 0.5], [0.185, 0.505]], 0.05, 0.011), plast, Vector3.ZERO)
		TV.mi(t, _pas_boku("lista2", s, [[0.215, 0.505], [0.965, 0.51]], 0.05, 0.011), plast, Vector3.ZERO)
		TV.mi(t, _pas_boku("prah", s, [[-0.99, 0.235], [0.97, 0.235]], 0.045, 0.006), plast, Vector3.ZERO)
		if s > 0:
			TV.mi(t, _pas_boku("tank", s, [[1.62, 0.76], [1.62, 0.87], [1.74, 0.87], [1.74, 0.76], [1.62, 0.76]], 0.006, 0.0012), spara, Vector3.ZERO)
		# kľučky: mištička a páčka
		for kz in [0.06, 1.08]:
			var p := _bok(kz, 0.805)
			TV.rb(t, 0.15, 0.052, 0.006, 0.014, spara, Vector3(s * (p.x + 0.001), 0.805, kz)).rotation.y = PI / 2
			TV.rb(t, 0.13, 0.024, 0.014, 0.007, plast, Vector3(s * (p.x + 0.009), 0.815, kz)).rotation.y = PI / 2
		# bočné sklo a rámy okien
		var okno := func(k: String, zb0: float, zb1: float, zt0: float, zt1: float, v0: float, v1: float, mt: Material, von: float) -> void:
			var f := func(u: float, v: float) -> Vector3:
				var q := _bok_okna(lerpf(zb0, zb1, u), lerpf(zt0, zt1, u), lerpf(v0, v1, v), von)
				return Vector3(q.x * s, q.y, q.z)
			TV.mi(t, _plocha("%s|%d" % [k, int(s)], f, maxi(1, int(absf(zb1 - zb0) / 0.09)), 8, Vector3(s, 0.4, 0)), mt, Vector3.ZERO)
		okno.call("bs", -0.9, 1.9, -0.29, 1.655, 0.0, 1.0, sklo, 0.0)
		okno.call("st_b", 0.155, 0.26, 0.17, 0.255, 0.0, 1.0, lak, 0.007)
		okno.call("st_c", 1.2, 1.32, 1.12, 1.22, 0.0, 1.0, lak, 0.007)
		okno.call("st_d", 1.72, 1.94, 1.5, 1.68, 0.0, 1.0, lak, 0.008)
		okno.call("st_a", -0.92, -0.83, -0.32, -0.235, 0.0, 1.0, lak, 0.008)
		okno.call("hore", -0.9, 1.93, -0.3, 1.67, 0.915, 1.0, lak, 0.0075)
		okno.call("tes", -0.88, 1.86, -0.88, 1.86, 0.0, 0.0001, tma, 0.004)
		# gumové tesnenie pod oknami
		var tes := []
		for i in 15:
			var zz := lerpf(-0.86, 1.85, i / 14.0)
			tes.append(Vector3(s * (_x_hore(zz) + 0.004), _krivka(PAS, zz) + 0.004, zz))
		_rur(t, tes, 0.0085, guma, 6)
		# stĺpiky A a D v rohoch skiel
		_rur(t, [Vector3(s * 0.79, 0.885, -0.92), Vector3(s * 0.7, 1.142, -0.565), Vector3(s * 0.612, 1.335, -0.29)], 0.024, lak, 12)
		_rur(t, [Vector3(s * 0.752, 0.955, 1.935), Vector3(s * 0.692, 1.18, 1.79), Vector3(s * 0.61, 1.334, 1.655)], 0.03, lak, 12)
		# hrana strechy s odkvapovou lištou
		var hr := []
		for i in 11:
			var zz := lerpf(-0.3, 1.66, i / 10.0)
			hr.append(Vector3(s * 0.613, _y_strecha(zz) - 0.008, zz))
		_rur(t, hr, 0.0135, lak, 8)
		# spätné zrkadlo
		TV.rb(t, 0.17, 0.115, 0.075, 0.03, plast, Vector3(s * 0.905, 0.995, -0.735)).rotation.y = s * 0.12
		TV.rb(t, 0.145, 0.09, 0.004, 0.02, TV.kov(0xc9d4dc, 0.06), Vector3(s * 0.902, 0.995, -0.6965)).rotation.y = s * 0.12
		_rur(t, [Vector3(s * 0.8, 0.945, -0.77), Vector3(s * 0.86, 0.965, -0.75)], 0.02, plast, 10)
		# vnútro podbehov
		for kz in KOLESA_Z:
			var f2 := func(u: float, v: float) -> Vector3:
				var a := lerpf(-0.32, PI + 0.32, u)
				return Vector3(s * lerpf(0.835, 0.5, v), Y_KOLESO + sin(a) * R_PODBEH * 0.995, kz + cos(a) * R_PODBEH * 0.995)
			var pm := _plocha("podbeh%d|%.2f" % [int(s), kz], f2, 22, 1, Vector3(0, 0, 0.0001))
			TV.mi(t, pm, _material("podbeh", func():
				var x := StandardMaterial3D.new()
				x.albedo_color = Color(0.03, 0.03, 0.032)
				x.roughness = 1.0
				x.cull_mode = BaseMaterial3D.CULL_DISABLED
				return x), Vector3.ZERO)
			TV.bx(t, Vector3(0.02, 0.7, 0.76), tma, Vector3(s * 0.5, 0.4, kz))

	# kapota, čelo, zadné čelo, strecha, sklá
	var kapota := func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var z0 := ZF - 0.035 * (1.0 - x * x)
		var z := lerpf(z0, -0.985 + 0.13 * x * x, v)
		var zc := maxf(z, ZF)
		var vyp := 0.05 * smoothstep(0.0, 0.25, v)
		# dva pozdĺžne prelisy
		var pr := 0.007 * exp(-pow((absf(x) - 0.55) / 0.05, 2.0)) * smoothstep(0.05, 0.3, v)
		return Vector3(x * _x_hore(zc), _krivka(PAS, zc) + vyp * (1.0 - x * x) + pr, z)
	TV.mi(t, _plocha("kapota", kapota, 36, 26, Vector3(0, 1, -0.2)), lak, Vector3.ZERO)
	var celo := func(q: float) -> Callable:
		return func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			var zk := ZF if q < 0 else ZR
			var y := lerpf(0.26, _krivka(PAS, zk), v)
			var sk := 0.0 if q < 0 else 0.05 * smoothstep(0.55, 1.0, v)
			return Vector3(x * _bok(zk, y).x, y, zk + q * 0.035 * (1.0 - x * x) - sk * (1.0 - x * x))
	TV.mi(t, _plocha("celo_p", celo.call(-1.0), 24, 12, Vector3(0, 0, -1)), lak, Vector3.ZERO)
	TV.mi(t, _plocha("celo_z", celo.call(1.0), 24, 12, Vector3(0, 0, 1)), lak, Vector3.ZERO)
	# hrana piatych dverí medzi zadným čelom a sklom
	var plato := func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var ze := lerpf(ZR, 1.925, v)      # okraj ide presne po hrane bočnice
		var st := 1.0 - x * x
		var a := Vector3(x * _x_hore(ze), _krivka(PAS, ZR), ZR + 0.035 * st - 0.05 * st)
		var b := _zadne(u, 0.0) + Vector3(0, -0.004, 0.004)
		var r := a.lerp(b, v)
		return Vector3(x * _x_hore(ze), lerpf(r.y + 0.012 * sin(PI * v), _krivka(PAS, ze), pow(absf(x), 6.0)), lerpf(r.z, ze, pow(absf(x), 6.0)))
	TV.mi(t, _plocha("plato", plato, 24, 4, Vector3(0, 1, 0.3)), lak, Vector3.ZERO)
	var strecha := func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var z := lerpf(-0.335 + 0.055 * x * x, 1.7 - 0.05 * x * x, v)
		return Vector3(x * 0.613, _y_strecha(clampf(z, -0.32, 1.68)) + 0.034 * (1.0 - pow(absf(x), 2.6)) - 0.006, z)
	TV.mi(t, _plocha("strecha", strecha, 24, 26, Vector3.UP), lak, Vector3.ZERO)
	TV.mi(t, _plocha("celne", func(u, v): return _celne(u, v), 20, 10, Vector3(0, 0.6, -0.8)), sklo, Vector3.ZERO)
	TV.mi(t, _plocha("zadne", func(u, v): return _zadne(u, v), 20, 8, Vector3(0, 0.6, 0.8)), sklo, Vector3.ZERO)
	# čierne orámovanie skiel, stierače, vetracia mriežka pred čelným sklom
	for r in [["cr1", 0.0, 1.0, 0.0, 0.045], ["cr2", 0.0, 1.0, 0.94, 1.0]]:
		TV.mi(t, _plocha(r[0], func(u, v): return _celne(lerpf(r[1], r[2], u), lerpf(r[3], r[4], v), 0.002), 20, 1, Vector3(0, 0.6, -0.8)), guma, Vector3.ZERO)
		TV.mi(t, _plocha(r[0] + "z", func(u, v): return _zadne(lerpf(r[1], r[2], u), lerpf(r[3], r[4], v), 0.002), 20, 1, Vector3(0, 0.6, 0.8)), guma, Vector3.ZERO)
	for st in [[0.34, 0.05, 0.12, 0.13], [0.86, 0.05, 0.6, 0.13]]:
		var a := _celne(st[0], st[1], 0.012)
		var b := _celne(st[2], st[3], 0.012)
		_rur(t, [a, b], 0.006, guma, 6)
		_rur(t, [_celne(st[2] - 0.13, st[3] - 0.03, 0.006), _celne(st[2] + 0.2, st[3] + 0.03, 0.006)], 0.0045, guma, 6)
	_rur(t, [_zadne(0.5, 0.02, 0.012), _zadne(0.72, 0.18, 0.012)], 0.006, guma, 6)
	# škára piatych dverí
	var sk5 := []
	for i in 13:
		var x := lerpf(-1.0, 1.0, i / 12.0)
		sk5.append(Vector3(x * _bok(ZR, 0.565).x, 0.565, ZR + 0.035 * (1.0 - x * x)))
	_rur(t, sk5, 0.0035, spara, 5)

	# nárazníky, maska, svetlá, značky ŠPZ
	TV.mi(t, _naraznik(-1.0), plast, Vector3.ZERO)
	TV.mi(t, _naraznik(1.0), plast, Vector3.ZERO)
	if ev:
		_elektricke(t, lak, tma, chrom)
	else:
		TV.rb(t, 0.62, 0.105, 0.03, 0.02, tma, Vector3(0, 0.61, ZF - 0.03))
		for i in 5:
			TV.rb(t, 0.6, 0.007, 0.012, 0.003, plast, Vector3(0, 0.572 + i * 0.019, ZF - 0.046))
		TV.cy(t, 0.034, 0.034, 0.012, chrom, Vector3(0, 0.61, ZF - 0.05), Vector3(PI / 2, 0, 0), 24)
		TV.cy(t, 0.026, 0.026, 0.014, lak, Vector3(0, 0.61, ZF - 0.05), Vector3(PI / 2, 0, 0), 24)
	TV.rb(t, 0.5, 0.05, 0.02, 0.01, tma, Vector3(0, 0.33, ZF - 0.062))
	var sv: Material = _material("svetlo", func():
		var x := StandardMaterial3D.new()
		x.albedo_color = Color(0.86, 0.9, 0.93)
		x.metallic = 0.6
		x.roughness = 0.08
		x.clearcoat_enabled = true
		x.clearcoat = 1.0
		return x)
	var orz := TV.plast(0xe07a1a, 0.2, 0.8)
	var cer := TV.plast(0x9a1212, 0.18, 0.9)
	var biele := TV.plast(0xe9e9e4, 0.2, 0.9)
	for s in [-1.0, 1.0]:
		var ha := TV.rb(t, 0.27, 0.125, 0.045, 0.02, sv, Vector3(s * 0.475, 0.612, ZF - 0.012))
		ha.rotation.y = s * 0.07
		TV.cy(t, 0.046, 0.05, 0.008, chrom, Vector3(s * 0.49, 0.612, ZF - 0.034), Vector3(PI / 2, 0, 0), 24)
		TV.mi(t, _roh("smer", -1.0, s, 0.617, 2.03, 0.552, 0.672, 0.01), orz, Vector3.ZERO)
		# zadné svetlá: červená, biela a oranžová komôrka
		TV.mi(t, _roh("kon1", 1.0, s, 0.5, 2.05, 0.7, 0.8, 0.013), cer, Vector3.ZERO)
		TV.mi(t, _roh("kon2", 1.0, s, 0.5, 2.05, 0.803, 0.858, 0.013), orz, Vector3.ZERO)
		TV.rb(t, 0.085, 0.045, 0.014, 0.008, biele, Vector3(s * 0.552, 0.728, ZR + 0.022)).rotation.y = s * -0.09
	for q in [[-1.0, 0.425, ZF - 0.092], [1.0, 0.7, ZR + 0.037]]:
		var zn := Node3D.new()
		zn.position = Vector3(0, q[1], q[2])
		zn.rotation.y = PI if q[0] < 0 else 0.0
		t.add_child(zn)
		TV.rb(zn, 0.52, 0.112, 0.012, 0.008, TV.mat(0x17181a, 0.5), Vector3.ZERO)
		TV.rb(zn, 0.505, 0.098, 0.006, 0.006, TV.mat(0xf2f2ee, 0.4), Vector3(0, 0, 0.005))
		TV.bx(zn, Vector3(0.036, 0.094, 0.001), TV.mat(0x1f47a0, 0.4), Vector3(-0.233, 0, 0.0085))
		var l := TV.napis(zn, "LP 001 EV" if ev else "LP 284 ZK", 0.42, 0.085, Color(0, 0, 0, 0), Color(0.03, 0.4, 0.14) if ev else Color(0.05, 0.05, 0.06), Vector3(0.018, 0, 0.0085), 40)
		if l:
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	TV.rb(t, 0.2, 0.022, 0.03, 0.006, plast, Vector3(0, 0.775, ZR + 0.032))
	# podvozok, výfuk
	TV.bx(t, Vector3(1.3, 0.06, 3.9), tma, Vector3(0, 0.24, 0))
	if not ev:
		TV.cy(t, 0.026, 0.026, 0.2, TV.kov(0x8a8d90, 0.4), Vector3(0.5, 0.222, 2.1), Vector3(PI / 2, 0, 0), 14)
		TV.cy(t, 0.021, 0.021, 0.01, tma, Vector3(0.5, 0.222, 2.201), Vector3(PI / 2, 0, 0), 14)
	# anténa
	_rur(t, [Vector3(0.0, 1.41, 1.45), Vector3(0.0, 1.62, 1.68)], 0.0025, guma, 5)

	# interiér: palubná doska, volant, sedadlá, podlaha vo výške pásu (cez sklá)
	var cal := TV.mat(0x2b2d33, 0.95)
	TV.bx(t, Vector3(1.5, 0.02, 2.7), tma, Vector3(0, 0.66, 0.5))
	TV.rb(t, 1.42, 0.16, 0.42, 0.05, TV.mat(0x1b1c1f, 0.8), Vector3(0, 0.85, -0.68))
	for sx in [-0.34, 0.34]:
		for sz in [[0.12, 1.0], [0.98, 1.0]]:
			TV.rb(t, 0.44, 0.52, 0.12, 0.05, cal, Vector3(sx, 0.9, sz[0])).rotation.x = 0.2
			TV.rb(t, 0.26, 0.15, 0.09, 0.04, cal, Vector3(sx, 1.2, sz[0] + 0.07)).rotation.x = 0.15
			TV.rb(t, 0.44, 0.12, 0.44, 0.05, cal, Vector3(sx, 0.7, sz[0] - 0.25))
	var vm := TorusMesh.new()
	vm.inner_radius = 0.158
	vm.outer_radius = 0.182
	vm.rings = 28
	vm.ring_segments = 8
	TV.mi(t, vm, guma, Vector3(-0.34, 0.93, -0.38), Vector3(1.15, 0, 0))
	TV.cy(t, 0.045, 0.05, 0.04, guma, Vector3(-0.34, 0.93, -0.385), Vector3(1.15, 0, 0), 16)

	PST._zluc_uzol(t)
	for mi in t.find_children("*", "MeshInstance3D", true, false):
		var mt = (mi as MeshInstance3D).material_override
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if mt == sklo else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	for sx in [-1.0, 1.0]:
		for kz in KOLESA_Z:
			_koleso(g, Vector3(sx * 0.757, Y_KOLESO, kz), sx)
	preload("res://skripty/tvary.gd").tien_zem(g, 1.72, 4.25)


## Čím sa obecný elektromobil líši: hladké čelo so zásuvkou na nabíjanie, zelený pás po bokoch a nápis na dverách.
static func _elektricke(t: Node3D, lak: Material, tma: Material, chrom: Material) -> void:
	TV.rb(t, 0.62, 0.105, 0.03, 0.02, lak, Vector3(0, 0.61, ZF - 0.03))
	var zelena := TV.plast(0x2f8f46, 0.35, 0.5)
	for s in [-1.0, 1.0]:
		TV.mi(t, _pas_boku("ev1", s, [[-0.97, 0.625], [0.99, 0.632]], 0.045, 0.0016), zelena, Vector3.ZERO)
		TV.mi(t, _pas_boku("ev2", s, [[1.8, 0.66], [2.02, 0.662]], 0.045, 0.0016), zelena, Vector3.ZERO)
		var np := Node3D.new()
		var b := _bok(-0.36, 0.735)
		np.position = Vector3(s * (b.x + 0.006), 0.735, -0.36)
		np.rotation.y = s * PI / 2
		t.add_child(np)
		var l := TV.napis(np, "OBEC LIPOVEC", 0.62, 0.082, Color(0, 0, 0, 0), Color(0.1, 0.32, 0.17), Vector3.ZERO, 40)
		if l:
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# zásuvka typu 2 s odklopeným viečkom
	var p := PORT + Vector3(0, 0, 0.012)
	var x90 := Vector3(-PI / 2, 0, 0)
	TV.cy(t, 0.052, 0.052, 0.012, tma, p, x90, 36)
	TV.lathe(t, [[0.031, 0.0], [0.031, 0.012], [0.038, 0.013], [0.041, 0.009], [0.041, 0.0]], TV.plast(0x8d949b, 0.4, 0.3), p + Vector3(0, 0, -0.004), x90, 40)
	for q in [Vector2(0, 0), Vector2(-0.014, 0), Vector2(0.014, 0), Vector2(-0.008, -0.013), Vector2(0.008, -0.013), Vector2(-0.008, 0.0135), Vector2(0.008, 0.0135)]:
		TV.cy(t, 0.0055, 0.0055, 0.004, chrom, p + Vector3(q.x, q.y, -0.0075), x90, 12)
	var v := TV.rb(t, 0.105, 0.1, 0.008, 0.018, lak, p + Vector3(0.105, 0, -0.035))
	v.rotation.y = 1.25


## Koleso: pneumatika s ryhami, oceľový disk s otvormi a strieborný kryt.
static func _koleso(g: Node3D, p: Vector3, s: float) -> void:
	var k := Node3D.new()
	k.name = "Koleso%d" % g.get_child_count()
	g.add_child(k)
	k.position = p
	var guma := TV.mat(0x141516, 0.9)
	var disk := TV.kov(0xaab0b5, 0.34)
	var tma := TV.mat(0x0b0c0d, 0.95)
	var os := Vector3(0, 0, -s * PI / 2)
	TV.lathe(k, [[0.19, -0.085], [0.215, -0.095], [0.265, -0.1], [0.3, -0.093], [0.318, -0.078], [0.326, -0.05], [0.327, -0.03], [0.32, -0.027], [0.32, -0.021], [0.328, -0.018], [0.328, 0.018], [0.32, 0.021], [0.32, 0.027], [0.327, 0.03], [0.326, 0.05], [0.318, 0.078], [0.3, 0.093], [0.265, 0.1], [0.215, 0.095], [0.19, 0.085]], guma, Vector3.ZERO, os, 40)
	TV.lathe(k, [[0.0, 0.03], [0.19, 0.03], [0.192, 0.05]], tma, Vector3.ZERO, os, 32)
	# kryt kolesa: okraj, vypuklý stred
	TV.lathe(k, [[0.202, 0.08], [0.205, 0.094], [0.196, 0.099], [0.18, 0.092], [0.172, 0.07]], disk, Vector3.ZERO, os, 40)
	TV.lathe(k, [[0.075, 0.082], [0.07, 0.093], [0.045, 0.099], [0.0, 0.1]], disk, Vector3.ZERO, os, 32)
	for j in 7:
		var u := j * TAU / 7.0
		var lu := TV.rb(k, 0.012, 0.125, 0.062, 0.016, disk, Vector3(s * 0.083, sin(u) * 0.125, cos(u) * 0.125))
		lu.rotation.x = PI / 2 - u
	for j in 4:
		var u := j * TAU / 4.0 + 0.4
		TV.cy(k, 0.0075, 0.0075, 0.006, tma, Vector3(s * 0.099, sin(u) * 0.042, cos(u) * 0.042), Vector3(0, 0, PI / 2), 6)
	PST._zluc_uzol(k)
