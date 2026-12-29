extends RefCounted
## Nádoby na hľadanie materiálu (debna, skrinka) a dvere v štýle miesta, kde stoja: maľovaná truhlica
## u starenky, plechová bedňa v zbrojnici, prútený kôš v kúpeľni, prepravný kufor v kultúrnom dome…
## Rozmery, závesy veka a šuflíka sú všade rovnaké – mení sa len vzhľad, hrateľnosť ostáva.

const TV := preload("res://skripty/tvary.gd")
const Z := preload("res://skripty/zdroje.gd")
const PST := preload("res://skripty/postava.gd")
const ATLAS := preload("res://textury/nadoby.png")

## Štýl podľa miesta: [debna, skrinka, dvere]
const STYLY := {
	"Tma u pani Hrušovej": ["truhlica", "komoda", "kazetove"],
	"Zásuvky u Kováčovcov": ["latkova", "kredencova", "biele"],
	"Zbrojnica pred polnocou": ["plechova", "dielenska", "ocelove"],
	"Voda v pivnici": ["debna", "doskova", "doskove"],
	"Dvor pred jarmokom": ["zahradna", "zahradna", "domove"],
	"Katarínska zábava": ["kufor", "barova", "kazetove"],
	"Bojler na fare": ["prutena", "kupelnova", "biele"],
	"Kompresor v dielni": ["debna", "dielenska", "ocelove"],
	"Chodba v škole": ["skolska", "kartoteka", "skolske"],
	"Kuchyňa pre novomanželov": ["kartonova", "kredencova", "biele"],
	"Maštaľ u gazdu Jana": ["debna", "doskova", "doskove"],
	"Nová škôlka": ["hrackova", "detska", "skolkarske"],
	"Prístrešok na auto": ["zahradna", "zahradna", "domove"],
	"Zvonček u suseda Fera": ["kartonova", "dielenska", "kazetove"],
	"Nabíjačka pre obec": ["kufor", "zahradna", "domove"],
	"Zvon na veži": ["debna", "doskova", "doskove"],
}
## Ako sa nádoba volá v nápovede (podľa štýlu).
const MENA := {
	"truhlica": "Truhlica", "plechova": "Plechová bedňa", "kufor": "Prepravný kufor", "prutena": "Prútený kôš",
	"skolska": "Bedňa so stratami a nálezmi", "kartonova": "Škatuľa", "hrackova": "Bedňa na hračky",
}
const PESTRE := [0xe2574c, 0x3f8fc4, 0xf0b93a, 0x5fa85a]

var m         # miestnosť
var kap: Dictionary
var dk        # výzdoba (sdílené materiály)
var _rng := RandomNumberGenerator.new()


func _init(miestnost) -> void:
	m = miestnost
	kap = m.kap
	dk = preload("res://skripty/dekor.gd").new(m)


static func styl(k: Dictionary, co: int) -> String:
	return str(STYLY.get(str(k.get("short", "")), ["debna", "komoda", "kazetove"])[co])


static func meno(k: Dictionary) -> String:
	return str(MENA.get(styl(k, 0), "Debna"))


# --- pomôcky ------------------------------------------------------------------------------------

static var _mt := {}


## Drevo s kresbou pozdĺž dosky (UV v metroch, bez triplanaru – kresba ide vždy po dĺžke).
func drevo(sada: String, farba: Color, mierka := 1.0, drsnost := 1.0) -> Material:
	var k := "%s|%s|%s|%s" % [sada, farba.to_html(), mierka, drsnost]
	if not _mt.has(k):
		var x: StandardMaterial3D
		if Z.ma_sadu(sada):
			x = Z.material_sady(sada, Vector2(mierka, mierka), farba).duplicate()
			x.roughness = drsnost
		else:
			x = StandardMaterial3D.new()
			x.albedo_color = farba * Color(0.62, 0.48, 0.34)
			x.roughness = 0.8
		_mt[k] = x
	return _mt[k]


## Natreté drevo: farba, pod ňou kresba dreva.
func nater(c: int, drs := 0.45) -> Material:
	var k := "n%x|%s" % [c, drs]
	if not _mt.has(k):
		var x := StandardMaterial3D.new()
		x.albedo_color = Color.hex((c << 8) | 0xff)
		x.roughness = drs
		if Z.ma_sadu("oak_veneer_01"):
			x.normal_enabled = true
			x.normal_texture = Z.textura("materialy/oak_veneer_01_nor.jpg", false)
			x.normal_scale = 0.4
			x.uv1_scale = Vector3(1.6, 1.6, 1)
		_mt[k] = x
	return _mt[k]


func lak(c: int, drs := 0.32) -> Material:
	var k := "l%x|%s" % [c, drs]
	if not _mt.has(k):
		var x := StandardMaterial3D.new()
		x.albedo_color = Color.hex((c << 8) | 0xff)
		x.roughness = drs
		x.metallic = 0.15
		x.clearcoat_enabled = true
		x.clearcoat = 0.45
		x.clearcoat_roughness = 0.3
		_mt[k] = x
	return _mt[k]


## Výrez z atlasu kresieb (v pixeloch atlasu 1024×1024).
func kresba(r: Rect2, priehladna := true, drs := 0.8) -> Material:
	r = r.grow(-6.0) if priehladna else r   # okraj výrezu nesmie nabrať susednú kresbu
	var k := "k%s|%s|%s" % [r, priehladna, drs]
	if not _mt.has(k):
		var x := StandardMaterial3D.new()
		x.albedo_texture = ATLAS
		x.uv1_scale = Vector3(r.size.x / 1024.0, r.size.y / 1024.0, 1)
		x.uv1_offset = Vector3(r.position.x / 1024.0, r.position.y / 1024.0, 0)
		x.roughness = drs
		x.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if priehladna:
			x.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			x.render_priority = 1
		_mt[k] = x
	return _mt[k]


func obrazok(g: Node3D, w: float, h: float, mt: Material, p: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var x := TV.mi(g, q, mt, p, rot)
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return x


static var _laty := {}


## Doska so zrazenými hranami; kresba dreva ide pozdĺž osi `os` (0 = x, 1 = y, 2 = z), každá doska má iný výrez.
func lata(g: Node3D, v: Vector3, mt: Material, p: Vector3, os := -1, zraz := 0.004) -> MeshInstance3D:
	if os < 0:
		os = 0 if v.x >= v.y and v.x >= v.z else (1 if v.y >= v.z else 2)
	var variant := _rng.randi() % 6
	var k := "%.4f|%.4f|%.4f|%d|%d|%.4f" % [v.x, v.y, v.z, os, variant, zraz]
	if not _laty.has(k):
		var arr: Array = preload("res://skripty/polia.gd").polia(TV.skoseny_kvader(v, minf(zraz, minf(v.x, minf(v.y, v.z)) * 0.3)))
		var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var pt: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
		var pn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv := PackedVector2Array()
		var posun := Vector2(0.37 * variant, 0.61 * variant + 0.13)
		for i in pv.size():
			var n: Vector3 = pn[i]
			var an := n.abs()
			var osn := 0 if an.x >= an.y and an.x >= an.z else (1 if an.y >= an.z else 2)
			var a := os          # smer kresby (V)
			if osn == os:
				a = (os + 1) % 3   # čelo dosky
			var b := 3 - osn - a   # naprieč (U)
			uv.append(Vector2(pv[i][b], pv[i][a]) + posun)
			var t := Vector3.ZERO
			t[b] = 1.0
			var vsm := Vector3.ZERO
			vsm[a] = 1.0
			pt[i * 4] = t.x
			pt[i * 4 + 1] = t.y
			pt[i * 4 + 2] = t.z
			pt[i * 4 + 3] = -signf(n.cross(t).dot(vsm))
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TANGENT] = pt
		_laty[k] = preload("res://skripty/polia.gd").z_poli(arr, true)
	return TV.mi(g, _laty[k], mt, p)


func klinec(g: Node3D, p: Vector3, os := 2, r := 0.005) -> void:
	var rot := Vector3(PI / 2, 0, 0) if os == 2 else (Vector3(0, 0, PI / 2) if os == 0 else Vector3.ZERO)
	TV.cy(g, r, r, 0.004, TV.kov(0x5a5550, 0.55), p, rot, 8)


## Rúrka cez viac bodov (držadlá z lana, drôtené úchytky).
func rurka(g: Node3D, body: Array, r: float, mt: Material, seg := 8) -> void:
	for i in body.size() - 1:
		dk._rurka(g, body[i], body[i + 1], r, mt, seg)
	for i in range(1, body.size() - 1):
		var s := SphereMesh.new()
		s.radius = r
		s.height = r * 2
		s.radial_segments = seg
		s.rings = 4
		TV.mi(g, s, mt, body[i])


## Zlúči diely podľa materiálu (menej kresieb) a zapne im tieň.
func _hotovo(n: Node3D) -> void:
	PST._zluc_uzol(n)
	for x in n.find_children("*", "MeshInstance3D", true, false):
		var mt = (x as MeshInstance3D).material_override
		if not (mt is StandardMaterial3D and (mt as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA):
			(x as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		else:
			(x as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- debny ----------------------------------------------------------------------------------------
# Telo stojí v počiatku (0,8 × 0,52 × 0,55 m), veko má pánt v (0; 0,52; -0,275) a otvára sa dozadu.
# Výplň má vrch vo výške 0,36 m – na nej leží nájdená vec.

func debna(st: String, g: Node3D, veko: Node3D, id := "c1") -> void:
	_rng.seed = hash(str(kap.get("short", "")) + id)
	veko.position = Vector3(0, 0.52, -0.275)
	g.add_child(veko)
	var t := Node3D.new()
	t.name = "Telo"
	g.add_child(t)
	match st:
		"truhlica": _truhlica(t, veko)
		"plechova": _plechova(t, veko, id)
		"kufor": _kufor(t, veko)
		"prutena": _prutena(t, veko)
		"skolska": _skolska(t, veko)
		"kartonova": _kartonova(t, veko)
		"hrackova": _hrackova(t, veko, id)
		"latkova": _latova(t, veko, Color(1.0, 0.86, 0.68), false)
		"zahradna": _latova(t, veko, Color(0.95, 0.95, 0.92), false)
		_: _latova(t, veko, Color(0.86, 0.68, 0.5), id == "c1")
	_hotovo(t)
	_hotovo(veko)


func _dno(t: Node3D, mt: Material) -> void:
	TV.bx(t, Vector3(0.74, 0.02, 0.49), mt, Vector3(0, 0.03, 0))


## Mäkká výplň s nerovným povrchom (vlna, látka, papier) – vrch vo výške 0,36 m.
func _vypln(t: Node3D, mt: Material, w := 0.74, d := 0.49, hrby := 0.012) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fn := FastNoiseLite.new()
	fn.seed = _rng.randi() % 1000
	fn.frequency = 6.0
	var n := 14
	var bod := func(i: int, j: int) -> Vector3:
		var x := (float(i) / n - 0.5) * w
		var z := (float(j) / n - 0.5) * d
		return Vector3(x, 0.355 + fn.get_noise_2d(x, z) * hrby * 2.0, z)
	st.set_smooth_group(0)
	for i in n:
		for j in n:
			var a: Vector3 = bod.call(i, j)
			var b: Vector3 = bod.call(i + 1, j)
			var c: Vector3 = bod.call(i + 1, j + 1)
			var e: Vector3 = bod.call(i, j + 1)
			for v in [a, b, c, a, c, e]:
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	TV.mi(t, preload("res://skripty/polia.gd").hotovo(st), mt, Vector3.ZERO)


## Debna z dosiek: rohové stĺpiky, dosky s medzerami, lišty s klincami, držadlá z povrazu.
func _latova(t: Node3D, veko: Node3D, farba: Color, sablona: bool) -> void:
	var a := drevo("rough_wood", farba, 1.1)
	var b := drevo("rough_wood", farba.darkened(0.14), 1.1)
	var li := drevo("rough_wood", farba.darkened(0.3), 1.3)
	_dno(t, b)
	for sx in [-0.365, 0.365]:
		for sz in [-0.235, 0.235]:
			lata(t, Vector3(0.036, 0.5, 0.036), b, Vector3(sx, 0.26, sz), 1)
	for i in 4:
		var y := 0.078 + i * 0.1235
		for sz in [-1, 1]:
			var d := lata(t, Vector3(0.8, 0.114, 0.02), a if _rng.randf() < 0.55 else b, Vector3(0, y, sz * 0.265), 0)
			d.rotation.z = _rng.randf_range(-0.004, 0.004)
		for sx in [-1, 1]:
			lata(t, Vector3(0.02, 0.114, 0.51), a if _rng.randf() < 0.55 else b, Vector3(sx * 0.39, y, 0), 2)
	# zvislé lišty s klincami
	for sz in [-1, 1]:
		for x in [-0.3, 0.3]:
			lata(t, Vector3(0.07, 0.49, 0.016), li, Vector3(x, 0.262, sz * 0.282), 1)
			for i in 4:
				for dx in [-0.016, 0.016]:
					klinec(t, Vector3(x + dx, 0.078 + i * 0.1235 + dx * 0.8, sz * 0.2915))
	for sx in [-1, 1]:
		lata(t, Vector3(0.014, 0.07, 0.5), li, Vector3(sx * 0.405, 0.42, 0), 2)
		# povrazové držadlo
		var pv = dk._sada("rope_001", Color(0.95, 0.85, 0.66), 9.0, TV.mat(0xb99a66, 0.9))
		var body := []
		for k in 7:
			var u := PI * k / 6.0
			body.append(Vector3(sx * (0.414 + sin(u) * 0.012), 0.415 - sin(u) * 0.075, cos(u) * 0.09))
		rurka(t, body, 0.008, pv, 7)
	_vypln(t, dk._sada("withered_grass", Color(1.0, 0.88, 0.6), 2.2, TV.mat(0xc9b07a, 0.95)))
	# veko: päť dosiek na dvoch priečkach
	for i in 5:
		lata(veko, Vector3(0.82 + _rng.randf_range(-0.012, 0.0), 0.02, 0.108), a if i % 2 else b, Vector3(0, 0.012, 0.056 + i * 0.1125), 0)
	for x in [-0.3, 0.3]:
		lata(veko, Vector3(0.075, 0.016, 0.545), li, Vector3(x, 0.03, 0.281), 2)
		for i in 5:
			for dz in [-0.018, 0.018]:
				klinec(veko, Vector3(x + dz * 0.8, 0.0395, 0.056 + i * 0.1125 + dz), 1)
	if sablona:
		obrazok(t, 0.44, 0.22, kresba(Rect2(512, 0, 512, 256)), Vector3(0, 0.27, 0.2765))


## Maľovaná truhlica po starej mame: rám s krémovými výplňami, kované pánty, zámok.
func _truhlica(t: Node3D, veko: Node3D) -> void:
	var ram := nater(0x27463d, 0.5)
	var tm := nater(0x5e1f18, 0.5)
	var ks := kresba(Rect2(0, 0, 512, 512), false, 0.6)
	var ko := TV.kov(0x3a3633, 0.5)
	_dno(t, tm)
	# sokel s vyrezanými nôžkami
	for sz in [-1, 1]:
		lata(t, Vector3(0.82, 0.05, 0.022), tm, Vector3(0, 0.075, sz * 0.274), 0)
		for sx in [-1, 1]:
			lata(t, Vector3(0.12, 0.05, 0.022), tm, Vector3(sx * 0.35, 0.025, sz * 0.274), 0)
			lata(t, Vector3(0.05, 0.028, 0.0215), tm, Vector3(sx * 0.27, 0.05, sz * 0.274), 0)
	for sx in [-1, 1]:
		lata(t, Vector3(0.022, 0.05, 0.53), tm, Vector3(sx * 0.399, 0.075, 0), 2)
		for sz in [-1, 1]:
			lata(t, Vector3(0.022, 0.05, 0.12), tm, Vector3(sx * 0.399, 0.025, sz * 0.205), 2)
	# steny a lišty rámu
	for sz in [-1, 1]:
		lata(t, Vector3(0.78, 0.43, 0.02), ram, Vector3(0, 0.305, sz * 0.255), 0)
	for sx in [-1, 1]:
		lata(t, Vector3(0.02, 0.43, 0.5), ram, Vector3(sx * 0.38, 0.305, 0), 2)
		obrazok(t, 0.3, 0.3, ks, Vector3(sx * 0.3915, 0.3, 0), Vector3(0, sx * PI / 2, 0))
		lata(t, Vector3(0.012, 0.028, 0.35), ram, Vector3(sx * 0.394, 0.462, 0), 2)
		lata(t, Vector3(0.012, 0.028, 0.35), ram, Vector3(sx * 0.394, 0.138, 0), 2)
		for sz in [-1, 1]:
			lata(t, Vector3(0.012, 0.35, 0.028), ram, Vector3(sx * 0.394, 0.3, sz * 0.162), 1)
	for x in [-0.187, 0.187]:
		obrazok(t, 0.3, 0.3, ks, Vector3(x, 0.3, 0.2665))
		for sy in [-1, 1]:
			lata(t, Vector3(0.35, 0.028, 0.014), ram, Vector3(x, 0.3 + sy * 0.162, 0.27), 0)
		for sx in [-1, 1]:
			lata(t, Vector3(0.028, 0.35, 0.014), ram, Vector3(x + sx * 0.162, 0.3, 0.27), 1)
	lata(t, Vector3(0.79, 0.02, 0.03), tm, Vector3(0, 0.505, 0.258), 0)
	# zámok s kľúčovou dierkou
	TV.rb(t, 0.075, 0.075, 0.006, 0.016, ko, Vector3(0, 0.455, 0.2785))
	TV.cy(t, 0.006, 0.006, 0.004, TV.mat(0x080808, 0.9), Vector3(0, 0.455, 0.283), Vector3(PI / 2, 0, 0), 10)
	TV.bx(t, Vector3(0.005, 0.016, 0.004), TV.mat(0x080808, 0.9), Vector3(0, 0.446, 0.283))
	_vypln(t, dk._sada("rough_linen", Color(0.7, 0.63, 0.52), 2.0, TV.mat(0xb3a285, 0.95)), 0.74, 0.49, 0.018)
	# veko: doska s profilovanou hranou, dva kované pásy
	lata(veko, Vector3(0.84, 0.026, 0.575), ram, Vector3(0, 0.02, 0.278), 0, 0.008)
	lata(veko, Vector3(0.8, 0.012, 0.535), ram, Vector3(0, 0.036, 0.276), 0, 0.005)
	lata(veko, Vector3(0.82, 0.012, 0.555), tm, Vector3(0, 0.006, 0.276), 0, 0.003)
	for x in [-0.27, 0.27]:
		TV.bx(veko, Vector3(0.034, 0.004, 0.5), ko, Vector3(x, 0.0435, 0.262))
		TV.bx(veko, Vector3(0.034, 0.035, 0.004), ko, Vector3(x, 0.027, -0.0125))
		for k in 4:
			klinec(veko, Vector3(x, 0.047, 0.06 + k * 0.135), 1, 0.006)
		TV.cy(veko, 0.024, 0.024, 0.004, ko, Vector3(x, 0.0435, 0.512), Vector3.ZERO, 14)
	TV.bx(veko, Vector3(0.036, 0.05, 0.005), ko, Vector3(0, -0.004, 0.5665))


## Plechová bedňa na výstroj: prelisy, okované rohy, pákové spony, držadlá.
func _plechova(t: Node3D, veko: Node3D, id: String) -> void:
	var hasici: bool = str(kap.get("short", "")).begins_with("Zbrojnica")
	var pl = dk._sada("toolbox_paint", Color(1.0, 0.92, 0.9), 1.6, lak(0xa8241b), false) if hasici else dk._sada("green_metal_rust", Color(1, 1, 1), 1.4, lak(0x4a5a40), false)
	var ko := TV.kov(0xa9aeb3, 0.35)
	var tm := TV.mat(0x141518, 0.75)
	TV.bx(t, Vector3(0.74, 0.012, 0.49), tm, Vector3(0, 0.03, 0))
	for sz in [-1, 1]:
		TV.rb(t, 0.8, 0.49, 0.012, 0.012, pl, Vector3(0, 0.265, sz * 0.266))
		for y in [0.15, 0.36]:
			TV.rb(t, 0.62, 0.026, 0.02, 0.012, pl, Vector3(0, y, sz * 0.27))
	for sx in [-1, 1]:
		TV.rb(t, 0.53, 0.49, 0.012, 0.012, pl, Vector3(sx * 0.394, 0.265, 0)).rotation.y = PI / 2
		for sz in [-1, 1]:
			# rohové okovanie a gumené nôžky
			TV.rb(t, 0.045, 0.06, 0.006, 0.008, ko, Vector3(sx * 0.38, 0.055, sz * 0.2745))
			TV.rb(t, 0.045, 0.06, 0.006, 0.008, ko, Vector3(sx * 0.4025, 0.055, sz * 0.252)).rotation.y = PI / 2
			TV.cy(t, 0.02, 0.024, 0.022, tm, Vector3(sx * 0.35, 0.011, sz * 0.22), Vector3.ZERO, 14)
		# sklopné držadlo
		TV.rb(t, 0.16, 0.07, 0.006, 0.01, ko, Vector3(sx * 0.4025, 0.3, 0)).rotation.y = PI / 2
		rurka(t, [Vector3(sx * 0.41, 0.31, -0.062), Vector3(sx * 0.42, 0.25, -0.062), Vector3(sx * 0.42, 0.25, 0.062), Vector3(sx * 0.41, 0.31, 0.062)], 0.006, ko)
		TV.cy(t, 0.011, 0.011, 0.09, tm, Vector3(sx * 0.42, 0.25, 0), Vector3(PI / 2, 0, 0), 12)
	_vypln(t, dk._sada("hessian_230", Color(0.9, 0.84, 0.72), 3.0, TV.mat(0x9a8258, 0.95)), 0.76, 0.51, 0.014)
	if hasici:
		obrazok(t, 0.42, 0.21, kresba(Rect2(512, 256, 512, 256)), Vector3(0, 0.262, 0.2735))
	# veko s lemom cez okraj
	TV.rb(veko, 0.82, 0.57, 0.018, 0.02, pl, Vector3(0, 0.02, 0.275)).rotation.x = PI / 2
	TV.rb(veko, 0.7, 0.45, 0.018, 0.03, pl, Vector3(0, 0.0255, 0.275)).rotation.x = PI / 2
	TV.rb(veko, 0.82, 0.045, 0.01, 0.006, pl, Vector3(0, -0.001, 0.555))
	TV.rb(veko, 0.82, 0.045, 0.01, 0.006, pl, Vector3(0, -0.001, -0.005))
	for sx in [-1, 1]:
		TV.rb(veko, 0.56, 0.045, 0.01, 0.006, pl, Vector3(sx * 0.406, -0.001, 0.275)).rotation.y = PI / 2
		for sz in [0.0, 0.55]:
			TV.rb(veko, 0.05, 0.05, 0.004, 0.01, ko, Vector3(sx * 0.386, 0.031, sz)).rotation.x = PI / 2
	# spony: horný diel na veku, páka na tele
	for x in [-0.24, 0.24]:
		TV.rb(veko, 0.05, 0.04, 0.008, 0.006, ko, Vector3(x, 0.0, 0.564))
		TV.rb(t, 0.045, 0.075, 0.01, 0.008, ko, Vector3(x, 0.44, 0.2775))
		TV.rb(t, 0.03, 0.05, 0.012, 0.006, TV.kov(0xd0d4d8, 0.22), Vector3(x, 0.445, 0.284))


## Prepravný kufor na ozvučenie: čierna preglejka, hliníkové hrany, guľové rohy, motýľové zámky.
func _kufor(t: Node3D, veko: Node3D) -> void:
	var pr := TV.plast(0x17181b, 0.62, 0.15)
	var al := TV.kov(0xc6cbd0, 0.3)
	var oc := TV.kov(0xdadde0, 0.22)
	var tm := TV.mat(0x0c0d0f, 0.85)
	TV.bx(t, Vector3(0.74, 0.02, 0.49), tm, Vector3(0, 0.05, 0))
	for sz in [-1, 1]:
		TV.bx(t, Vector3(0.77, 0.45, 0.012), pr, Vector3(0, 0.27, sz * 0.262))
	for sx in [-1, 1]:
		TV.bx(t, Vector3(0.012, 0.45, 0.52), pr, Vector3(sx * 0.387, 0.27, 0))
	# hliníkové profily po hranách
	for sz in [-1, 1]:
		for y in [0.052, 0.5]:
			TV.rb(t, 0.76, 0.03, 0.006, 0.004, al, Vector3(0, y, sz * 0.27))
		for sx in [-1, 1]:
			TV.rb(t, 0.03, 0.44, 0.006, 0.004, al, Vector3(sx * 0.379, 0.275, sz * 0.27))
			TV.rb(t, 0.03, 0.44, 0.006, 0.004, al, Vector3(sx * 0.395, 0.275, sz * 0.255)).rotation.y = PI / 2
	for sx in [-1, 1]:
		for y in [0.052, 0.5]:
			TV.rb(t, 0.52, 0.03, 0.006, 0.004, al, Vector3(sx * 0.395, y, 0)).rotation.y = PI / 2
	# guľové rohy a kolieska
	var gu := SphereMesh.new()
	gu.radius = 0.026
	gu.height = 0.052
	gu.radial_segments = 18
	gu.rings = 10
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			TV.mi(t, gu, oc, Vector3(sx * 0.384, 0.058, sz * 0.259))
			TV.mi(veko, gu, oc, Vector3(sx * 0.384, 0.018, 0.275 + sz * 0.259))
			TV.cy(t, 0.02, 0.02, 0.018, tm, Vector3(sx * 0.33, 0.02, sz * 0.2), Vector3(0, 0, PI / 2), 16)
			TV.rb(t, 0.032, 0.02, 0.05, 0.004, al, Vector3(sx * 0.33, 0.036, sz * 0.2))
		# zapustené držadlo: miska, strmeň s gumenou rukoväťou
		TV.rb(t, 0.17, 0.12, 0.004, 0.01, al, Vector3(sx * 0.3945, 0.29, 0)).rotation.y = PI / 2
		TV.rb(t, 0.14, 0.09, 0.004, 0.008, tm, Vector3(sx * 0.3965, 0.29, 0)).rotation.y = PI / 2
		rurka(t, [Vector3(sx * 0.398, 0.312, -0.058), Vector3(sx * 0.406, 0.272, -0.055), Vector3(sx * 0.406, 0.272, 0.055), Vector3(sx * 0.398, 0.312, 0.058)], 0.0045, oc)
		TV.cy(t, 0.0095, 0.0095, 0.08, tm, Vector3(sx * 0.406, 0.272, 0), Vector3(PI / 2, 0, 0), 12)
	# čierna pena s výrezmi
	_vypln(t, TV.mat(0x26282c, 0.97), 0.76, 0.51, 0.004)
	obrazok(t, 0.34, 0.17, kresba(Rect2(512, 512, 512, 256)), Vector3(0, 0.27, 0.2695))
	# veko
	TV.bx(veko, Vector3(0.77, 0.012, 0.52), pr, Vector3(0, 0.03, 0.275))
	for sz in [0.0, 0.55]:
		TV.rb(veko, 0.76, 0.034, 0.006, 0.004, al, Vector3(0, 0.018, 0.275 + (sz - 0.275) * 0.982))
		TV.rb(veko, 0.76, 0.03, 0.006, 0.004, al, Vector3(0, 0.0365, 0.275 + (sz - 0.275) * 0.925)).rotation.x = PI / 2
	for sx in [-1, 1]:
		TV.rb(veko, 0.52, 0.034, 0.006, 0.004, al, Vector3(sx * 0.395, 0.018, 0.275)).rotation.y = PI / 2
		var h := TV.rb(veko, 0.03, 0.52, 0.006, 0.004, al, Vector3(sx * 0.379, 0.0365, 0.275))
		h.rotation.x = PI / 2
	for x in [-0.23, 0.23]:
		TV.rb(t, 0.085, 0.09, 0.006, 0.006, oc, Vector3(x, 0.462, 0.274))
		TV.cy(t, 0.02, 0.02, 0.008, al, Vector3(x, 0.462, 0.279), Vector3(PI / 2, 0, 0), 18)
		TV.rb(t, 0.052, 0.014, 0.008, 0.005, oc, Vector3(x, 0.462, 0.286))
		TV.rb(veko, 0.07, 0.03, 0.007, 0.005, oc, Vector3(x, 0.018, 0.552))


## Prútený kôš na bielizeň s plátennou vložkou.
func _prutena(t: Node3D, veko: Node3D) -> void:
	var pr = dk._sada("wicker_004", Color(1.12, 1.2, 1.2), 5.0, dk._prutie(true))
	var tm = dk._prutie(false)
	var pl = dk._sada("rough_linen", Color(0.97, 0.95, 0.9), 3.0, TV.mat(0xefeae0, 0.95))
	TV.bx(t, Vector3(0.7, 0.02, 0.45), tm, Vector3(0, 0.03, 0))
	for sz in [-1, 1]:
		var a := TV.rb(t, 0.77, 0.47, 0.022, 0.03, pr, Vector3(0, 0.255, sz * 0.25))
		a.rotation.x = sz * 0.045
	for sx in [-1, 1]:
		var b := TV.rb(t, 0.5, 0.47, 0.022, 0.03, pr, Vector3(sx * 0.375, 0.255, 0))
		b.rotation = Vector3(0, PI / 2, 0)
		b.rotation.z = 0.0
		b.basis = Basis(Vector3.BACK, -sx * 0.045) * b.basis
	# pletené okraje: spodok, stred a horný veniec
	for o in [[0.025, 0.735, 0.475, 0.016], [0.28, 0.785, 0.523, 0.012], [0.485, 0.81, 0.548, 0.018]]:
		var hx: float = o[1] * 0.5
		var hz: float = o[2] * 0.5
		var kr := 0.05
		var body := []
		for q in 4:
			var stx: float = (hx - kr) * (1 if q in [0, 3] else -1)
			var stz: float = (hz - kr) * (1 if q in [0, 1] else -1)
			for k in 4:
				var u := q * PI / 2 + PI / 2 * k / 3.0
				body.append(Vector3(stx + cos(u) * kr, o[0], stz + sin(u) * kr))
		body.append(body[0])
		rurka(t, body, o[3], tm, 8)
	for sx in [-1, 1]:
		var body := []
		for k in 8:
			var u := PI * k / 7.0
			body.append(Vector3(sx * (0.408 + sin(u) * 0.02), 0.39 - sin(u) * 0.045, cos(u) * 0.075))
		rurka(t, body, 0.011, tm, 8)
	# vložka prehnutá cez okraj a uteráky vnútri
	for sz in [-1, 1]:
		TV.rb(t, 0.74, 0.1, 0.008, 0.02, pl, Vector3(0, 0.46, sz * 0.236))
	for sx in [-1, 1]:
		TV.rb(t, 0.47, 0.1, 0.008, 0.02, pl, Vector3(sx * 0.352, 0.46, 0)).rotation.y = PI / 2
	_vypln(t, dk._sada("terry_cloth", Color(0.72, 0.84, 0.9), 3.0, TV.mat(0xa8c4d0, 0.95)), 0.72, 0.47, 0.02)
	# veko
	TV.rb(veko, 0.8, 0.55, 0.02, 0.05, pr, Vector3(0, 0.02, 0.275)).rotation.x = PI / 2
	var ov := []
	for q in 4:
		var stx := 0.35 * (1 if q in [0, 3] else -1)
		var stz := 0.225 * (1 if q in [0, 1] else -1)
		for k in 4:
			var u := q * PI / 2 + PI / 2 * k / 3.0
			ov.append(Vector3(stx + cos(u) * 0.05, 0.018, 0.275 + stz + sin(u) * 0.05))
	ov.append(ov[0])
	rurka(veko, ov, 0.015, tm, 8)
	var dz := []
	for k in 8:
		var u := PI * k / 7.0
		dz.append(Vector3(cos(u) * 0.075, 0.026 + sin(u) * 0.032, 0.42))
	rurka(veko, dz, 0.01, tm, 8)


## Školská bedňa z lakovanej preglejky (straty a nálezy).
func _skolska(t: Node3D, veko: Node3D) -> void:
	var d := drevo("oak_veneer_01", Color(1.0, 0.86, 0.68), 0.9, 0.7)
	var h := drevo("oak_veneer_01", Color(0.78, 0.62, 0.46), 0.9, 0.8)
	var ko := TV.kov(0x9ea3a8, 0.4)
	_dno(t, h)
	for sz in [-1, 1]:
		lata(t, Vector3(0.8, 0.48, 0.018), d, Vector3(0, 0.27, sz * 0.264), 0, 0.003)
	for sx in [-1, 1]:
		lata(t, Vector3(0.018, 0.48, 0.51), d, Vector3(sx * 0.391, 0.27, 0), 2, 0.003)
		# okrúhly otvor na ruku
		TV.cy(t, 0.045, 0.045, 0.004, TV.mat(0x1a120c, 0.95), Vector3(sx * 0.4005, 0.39, 0), Vector3(0, 0, PI / 2), 24)
		for sz in [-1, 1]:
			for y in [0.075, 0.465]:
				TV.rb(t, 0.07, 0.07, 0.003, 0.012, ko, Vector3(sx * 0.367, y, sz * 0.2745))
				TV.rb(t, 0.07, 0.07, 0.003, 0.012, ko, Vector3(sx * 0.4015, y, sz * 0.24)).rotation.y = PI / 2
				klinec(t, Vector3(sx * 0.367, y, sz * 0.2765), 2, 0.006)
			TV.cy(t, 0.022, 0.022, 0.03, TV.mat(0x17181a, 0.8), Vector3(sx * 0.34, 0.015, sz * 0.21), Vector3.ZERO, 14)
	obrazok(t, 0.29, 0.21, kresba(Rect2(256, 800, 256, 184), true, 0.85), Vector3(0.05, 0.275, 0.2745))
	_vypln(t, dk._sada("knitted_fleece", Color(0.78, 0.42, 0.38), 3.0, TV.mat(0xa85a50, 0.95)), 0.76, 0.5, 0.022)
	lata(veko, Vector3(0.82, 0.022, 0.565), d, Vector3(0, 0.012, 0.277), 0, 0.005)
	for x in [-0.26, 0.26]:
		TV.rb(veko, 0.045, 0.06, 0.003, 0.006, ko, Vector3(x, 0.0245, 0.025)).rotation.x = PI / 2
	TV.rb(veko, 0.12, 0.016, 0.02, 0.006, ko, Vector3(0, 0.014, 0.566))


## Sťahovacia škatuľa z kartónu: páska, popis fixkou, veko s lemom.
func _kartonova(t: Node3D, veko: Node3D) -> void:
	var ka := _karton(0xb09374)
	var k2 := _karton(0x977b5e)
	var pa := StandardMaterial3D.new()
	pa.albedo_color = Color(0.8, 0.62, 0.36)
	pa.roughness = 0.25
	TV.bx(t, Vector3(0.76, 0.012, 0.51), k2, Vector3(0, 0.02, 0))
	for sz in [-1, 1]:
		TV.rb(t, 0.8, 0.5, 0.012, 0.004, ka, Vector3(0, 0.255, sz * 0.267))
	for sx in [-1, 1]:
		TV.rb(t, 0.54, 0.5, 0.012, 0.004, ka, Vector3(sx * 0.394, 0.255, 0)).rotation.y = PI / 2
		TV.rb(t, 0.1, 0.034, 0.003, 0.016, TV.mat(0x2a1b10, 0.95), Vector3(sx * 0.4002, 0.38, 0)).rotation.y = PI / 2
	TV.bx(t, Vector3(0.055, 0.13, 0.0012), pa, Vector3(0, 0.066, 0.2737))
	obrazok(t, 0.52, 0.26, kresba(Rect2(0, 512, 512, 256)), Vector3(0.02, 0.235, 0.2742))
	_vypln(t, TV.mat(0xb8b1a2, 0.95), 0.77, 0.52, 0.026)
	TV.rb(veko, 0.82, 0.565, 0.01, 0.004, ka, Vector3(0, 0.022, 0.275)).rotation.x = PI / 2
	for sz in [-0.006, 0.556]:
		TV.rb(veko, 0.82, 0.07, 0.007, 0.004, ka, Vector3(0, -0.01, sz))
	for sx in [-1, 1]:
		TV.rb(veko, 0.56, 0.07, 0.007, 0.004, ka, Vector3(sx * 0.408, -0.01, 0.275)).rotation.y = PI / 2
	TV.bx(veko, Vector3(0.055, 0.0012, 0.572), pa, Vector3(0, 0.0275, 0.275))
	TV.bx(veko, Vector3(0.055, 0.05, 0.0012), pa, Vector3(0, 0.002, 0.5605))


## Vlnitá lepenka: matný papier s jemnou štruktúrou.
func _karton(c: int) -> Material:
	var k := "kar%x" % c
	if not _mt.has(k):
		var x := StandardMaterial3D.new()
		x.albedo_color = Color.hex((c << 8) | 0xff)
		x.roughness = 0.95
		x.metallic_specular = 0.25
		if Z.ma_sadu("rough_linen"):
			x.normal_enabled = true
			x.normal_texture = Z.textura("materialy/rough_linen_nor.jpg", false)
			x.normal_scale = 0.22
			x.uv1_triplanar = true
			x.uv1_scale = Vector3.ONE * 2.5
		_mt[k] = x
	return _mt[k]


## Farebná bedňa na hračky so zaoblenými rohmi.
func _hrackova(t: Node3D, veko: Node3D, id: String) -> void:
	var i := int(id.right(1)) - 1 if id.right(1).is_valid_int() else 0
	var f1 := lak([0x3f8fc4, 0xe2574c, 0x5fa85a][i % 3], 0.4)
	var f2 := lak([0xf0b93a, 0x3f8fc4, 0xe2574c][i % 3], 0.4)
	var bi := lak(0xf4f0e6, 0.4)
	var d := drevo("oak_veneer_01", Color(1.0, 0.9, 0.76), 0.9, 0.7)
	_dno(t, d)
	for sz in [-1, 1]:
		TV.rb(t, 0.8, 0.47, 0.02, 0.04, bi, Vector3(0, 0.275, sz * 0.262))
	for sx in [-1, 1]:
		TV.rb(t, 0.54, 0.47, 0.02, 0.04, f1, Vector3(sx * 0.392, 0.275, 0)).rotation.y = PI / 2
		TV.rb(t, 0.13, 0.04, 0.004, 0.019, TV.mat(0x2a1b10, 0.95), Vector3(sx * 0.4022, 0.4, 0)).rotation.y = PI / 2
		for sz in [-1, 1]:
			TV.lathe(t, [[0.0, 0.0], [0.03, 0.0], [0.036, 0.018], [0.03, 0.04], [0.0, 0.042]], f2, Vector3(sx * 0.33, 0.0, sz * 0.2), Vector3.ZERO, 18)
	# veselé tvary na čele: kruh, štvorec, trojuholník, hviezda
	var x := -0.27
	for k in 4:
		var mt := lak(PESTRE[(k + i) % 4], 0.4)
		match k:
			0:
				TV.cy(t, 0.062, 0.062, 0.01, mt, Vector3(x, 0.28, 0.276), Vector3(PI / 2, 0, 0), 32)
			1:
				TV.rb(t, 0.112, 0.112, 0.01, 0.014, mt, Vector3(x, 0.28, 0.276))
			2:
				_hviezda(t, mt, Vector3(x, 0.262, 0.276), 0.078, 3, 0.5)
			_:
				_hviezda(t, mt, Vector3(x, 0.278, 0.276), 0.072, 5, 0.48)
		x += 0.18
	_vypln(t, dk._sada("curly_teddy_natural", Color(0.95, 0.85, 0.7), 3.0, TV.mat(0xd8bf95, 0.95)), 0.74, 0.49, 0.024)
	TV.rb(veko, 0.83, 0.57, 0.026, 0.05, f1, Vector3(0, 0.014, 0.277)).rotation.x = PI / 2
	TV.rb(veko, 0.24, 0.05, 0.02, 0.022, f2, Vector3(0, 0.02, 0.55))


## Plochý útvar s n cípmi (vn = pomer vnútorného polomeru; trojuholník má n = 3 a vn = 0,5).
func _hviezda(g: Node3D, mt: Material, p: Vector3, r: float, n_: int, vn: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b := []
	for i in n_ * 2:
		var u := PI / 2 + TAU * i / (n_ * 2.0)
		var q := r if i % 2 == 0 else r * vn
		b.append(Vector2(cos(u) * q, sin(u) * q))
	for i in n_ * 2:
		var a: Vector2 = b[i]
		var c: Vector2 = b[(i + 1) % (n_ * 2)]
		for v in [Vector3(0, 0, 0.005), Vector3(c.x, c.y, 0.005), Vector3(a.x, a.y, 0.005)]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(v.x, v.y))
			st.add_vertex(v)
		var n := Vector3(a.y - c.y, c.x - a.x, 0).normalized() * -1.0
		for v in [Vector3(a.x, a.y, 0.005), Vector3(c.x, c.y, 0.005), Vector3(c.x, c.y, -0.005), Vector3(a.x, a.y, 0.005), Vector3(c.x, c.y, -0.005), Vector3(a.x, a.y, -0.005)]:
			st.set_normal(n)
			st.set_uv(Vector2(v.x, v.y))
			st.add_vertex(v)
	st.generate_tangents()
	TV.mi(g, preload("res://skripty/polia.gd").hotovo(st), mt, p)


# --- skrinky ----------------------------------------------------------------------------------------
# 0,82 × 0,9 × 0,5 m, vysúva sa horný šuflík (uzol veko, o 0,38 m dopredu); jeho dno je vo výške 0,658 m.

func skrinka(st: String, g: Node3D, veko: Node3D, id := "k1") -> void:
	_rng.seed = hash(str(kap.get("short", "")) + id)
	g.add_child(veko)
	var t := Node3D.new()
	t.name = "Telo"
	g.add_child(t)
	match st:
		"kredencova": _s_kredencova(t, veko)
		"dielenska": _s_dielenska(t, veko)
		"doskova": _s_doskova(t, veko, false)
		"zahradna": _s_doskova(t, veko, true)
		"kupelnova": _s_kupelnova(t, veko)
		"kartoteka": _s_kartoteka(t, veko)
		"detska": _s_detska(t, veko)
		"barova": _s_komoda(t, veko, Color(0.74, 0.6, 0.52), true)
		_: _s_komoda(t, veko, Color(0.92, 0.8, 0.7), false)
	_hotovo(t)
	_hotovo(veko)


## Korpus s otvorom pre horný šuflík.
func _korpus(t: Node3D, mt: Material, os := 1, sokel := 0.06, vrch := 0.88) -> void:
	for sx in [-1, 1]:
		lata(t, Vector3(0.02, vrch - sokel, 0.5), mt, Vector3(sx * 0.39, (vrch + sokel) / 2, 0), os, 0.003)
	lata(t, Vector3(0.76, vrch - sokel, 0.016), mt, Vector3(0, (vrch + sokel) / 2, -0.242), 0, 0.002)
	lata(t, Vector3(0.76, 0.02, 0.48), mt, Vector3(0, sokel + 0.01, 0), 0, 0.002)
	lata(t, Vector3(0.76, 0.018, 0.48), mt, Vector3(0, 0.615, 0), 0, 0.002)
	var vn := TV.mat(0x231f1b, 0.95)
	TV.bx(t, Vector3(0.756, 0.004, 0.46), vn, Vector3(0, 0.626, 0))
	TV.bx(t, Vector3(0.756, 0.24, 0.004), vn, Vector3(0, 0.745, -0.231))
	if sokel < 0.1:
		TV.bx(t, Vector3(0.756, sokel, 0.004), vn, Vector3(0, sokel / 2, 0.19))


func _suflik(veko: Node3D, mt: Material) -> void:
	lata(veko, Vector3(0.7, 0.012, 0.42), mt, Vector3(0, 0.652, 0.04), 0, 0.002)
	for sx in [-0.344, 0.344]:
		lata(veko, Vector3(0.012, 0.17, 0.42), mt, Vector3(sx, 0.733, 0.04), 2, 0.002)
	lata(veko, Vector3(0.7, 0.17, 0.012), mt, Vector3(0, 0.733, -0.164), 0, 0.002)


func _gombik(g: Node3D, mt: Material, p: Vector3, r := 0.016) -> void:
	TV.lathe(g, [[r * 0.45, 0.0], [r * 0.4, r * 0.7], [r, r * 1.1], [r * 0.95, r * 1.7], [r * 0.5, r * 2.0], [0.0, r * 2.05]], mt, p, Vector3(PI / 2, 0, 0), 18)


## Komoda po starých rodičoch: rámové čelá, mosadzné úchytky a štítky kľúčových dierok.
func _s_komoda(t: Node3D, veko: Node3D, farba: Color, bar: bool) -> void:
	var a := drevo("wood_table_worn", farba, 0.9)
	var d := drevo("wood_table_worn", farba.darkened(0.22), 0.9)
	var mo := TV.kov(0xb08a45, 0.32)
	_korpus(t, a, 1, 0.09, 0.86)
	# vrchná doska s profilom, sokel, nôžky
	lata(t, Vector3(0.86, 0.022, 0.55), a, Vector3(0, 0.889, 0.012), 0, 0.007)
	lata(t, Vector3(0.83, 0.016, 0.52), d, Vector3(0, 0.87, 0.008), 0, 0.004)
	lata(t, Vector3(0.82, 0.05, 0.02), d, Vector3(0, 0.085, 0.25), 0, 0.005)
	for sx in [-1, 1]:
		lata(t, Vector3(0.02, 0.05, 0.5), d, Vector3(sx * 0.4, 0.085, 0), 2, 0.005)
		for sz in [-0.21, 0.225]:
			TV.lathe(t, [[0.0, 0.0], [0.024, 0.0], [0.034, 0.02], [0.034, 0.04], [0.022, 0.055], [0.03, 0.062], [0.0, 0.063]], d, Vector3(sx * 0.36, 0, sz), Vector3.ZERO, 18)
		lata(t, Vector3(0.03, 0.75, 0.02), d, Vector3(sx * 0.386, 0.485, 0.252), 1, 0.006)
	_suflik(veko, drevo("oak_veneer_01", Color(0.9, 0.78, 0.62), 1.0))
	for i in 3:
		var y: float = [0.76, 0.49, 0.225][i]
		var n: Node3D = veko if i == 0 else t
		var v := 0.2 if i == 0 else 0.235
		lata(n, Vector3(0.74, v, 0.022), a, Vector3(0, y, 0.262), 0, 0.005)
		for s in [-1, 1]:
			lata(n, Vector3(0.7, 0.014, 0.01), d, Vector3(0, y + s * (v / 2 - 0.022), 0.276), 0, 0.004)
			lata(n, Vector3(0.014, v - 0.044, 0.01), d, Vector3(s * 0.343, y, 0.276), 1, 0.004)
			# úchytka: rozeta a visiaci krúžok
			TV.cy(n, 0.02, 0.02, 0.004, mo, Vector3(s * 0.2, y + 0.008, 0.275), Vector3(PI / 2, 0, 0), 18)
			var b := []
			for k in 9:
				var u := PI + PI * k / 8.0
				b.append(Vector3(s * 0.2 + cos(u) * 0.024, y + 0.004 + sin(u) * 0.026, 0.284))
			rurka(n, b, 0.0035, mo, 6)
			TV.cy(n, 0.005, 0.005, 0.056, mo, Vector3(s * 0.2, y + 0.005, 0.282), Vector3(0, 0, PI / 2), 8)
		TV.rb(n, 0.022, 0.034, 0.003, 0.009, mo, Vector3(0, y + 0.02, 0.2745))
		TV.bx(n, Vector3(0.004, 0.012, 0.003), TV.mat(0x0a0806, 0.9), Vector3(0, y + 0.018, 0.2755))
	if not bar:
		return
	# bar v kultúrnom dome: pohánky na tácke
	var sk = dk._sklo(Color(0.85, 0.92, 0.95, 0.25))
	TV.cy(t, 0.14, 0.13, 0.01, TV.kov(0xb9bec4, 0.25), Vector3(-0.2, 0.906, -0.03), Vector3.ZERO, 30)
	for k in 5:
		var u := k * TAU / 5
		TV.cy(t, 0.026, 0.021, 0.07, sk, Vector3(-0.2 + cos(u) * 0.08, 0.947, -0.03 + sin(u) * 0.08), Vector3.ZERO, 14)


## Biela kuchynská skrinka s drevenou doskou a porcelánovými gombíkmi.
func _s_kredencova(t: Node3D, veko: Node3D) -> void:
	var bi := nater(0xeae6da, 0.42)
	var do_ := drevo("oak_veneer_01", Color(0.98, 0.84, 0.66), 0.9, 0.75)
	var po = dk._glazura(0xf6f4ee)
	_korpus(t, bi, 1, 0.08, 0.86)
	lata(t, Vector3(0.86, 0.03, 0.545), do_, Vector3(0, 0.885, 0.01), 0, 0.007)
	lata(t, Vector3(0.78, 0.07, 0.016), nater(0xd8d3c4, 0.5), Vector3(0, 0.04, 0.215), 0, 0.003)
	_suflik(veko, drevo("oak_veneer_01", Color(0.95, 0.84, 0.7), 1.0))
	lata(veko, Vector3(0.75, 0.2, 0.022), bi, Vector3(0, 0.755, 0.262), 0, 0.006)
	for s in [-1, 1]:
		_gombik(veko, po, Vector3(s * 0.19, 0.755, 0.273))
		# dvierka s rámom a výplňou
		var x: float = s * 0.189
		lata(t, Vector3(0.37, 0.54, 0.014), bi, Vector3(x, 0.352, 0.257), 1, 0.004)
		for q in [-1, 1]:
			lata(t, Vector3(0.37, 0.055, 0.016), bi, Vector3(x, 0.352 + q * 0.2425, 0.267), 0, 0.005)
			lata(t, Vector3(0.055, 0.43, 0.016), bi, Vector3(x + q * 0.1575, 0.352, 0.267), 1, 0.005)
		_gombik(t, po, Vector3(s * 0.034, 0.47, 0.275))
		TV.cy(t, 0.006, 0.006, 0.05, TV.kov(0xb9bec4, 0.3), Vector3(s * 0.376, 0.52, 0.268), Vector3.ZERO, 8)
		TV.cy(t, 0.006, 0.006, 0.05, TV.kov(0xb9bec4, 0.3), Vector3(s * 0.376, 0.18, 0.268), Vector3.ZERO, 8)


## Plechová dielenská skriňa na náradie: šuflíky s hliníkovými lištami, gumený vrch, kolieska.
func _s_dielenska(t: Node3D, veko: Node3D) -> void:
	var cervena: bool = str(kap.get("short", "")).begins_with("Zbrojnica")
	var pl := lak(0xa3221b if cervena else 0x1f4f7a, 0.36)
	var ce := lak(0xb42a20 if cervena else 0x275f91, 0.34)
	var al := TV.kov(0xc8cdd2, 0.28)
	var gu = dk._sada("rubber_004", Color(0.3, 0.3, 0.31), 3.0, TV.mat(0x1c1d20, 0.85))
	var tm := TV.mat(0x17181a, 0.8)
	for sx in [-1, 1]:
		TV.rb(t, 0.5, 0.76, 0.016, 0.01, pl, Vector3(sx * 0.392, 0.48, 0)).rotation.y = PI / 2
		TV.rb(t, 0.34, 0.5, 0.008, 0.02, pl, Vector3(sx * 0.401, 0.46, 0)).rotation.y = PI / 2
		for sz in [-0.19, 0.19]:
			TV.cy(t, 0.042, 0.042, 0.026, tm, Vector3(sx * 0.33, 0.042, sz), Vector3(0, 0, PI / 2), 22)
			TV.cy(t, 0.02, 0.02, 0.03, al, Vector3(sx * 0.33, 0.042, sz), Vector3(0, 0, PI / 2), 14)
			TV.rb(t, 0.045, 0.05, 0.06, 0.006, al, Vector3(sx * 0.33, 0.076, sz))
	TV.bx(t, Vector3(0.77, 0.76, 0.012), pl, Vector3(0, 0.48, -0.243))
	TV.bx(t, Vector3(0.77, 0.014, 0.49), pl, Vector3(0, 0.107, 0))
	TV.bx(t, Vector3(0.77, 0.012, 0.48), pl, Vector3(0, 0.62, 0))
	TV.bx(t, Vector3(0.768, 0.22, 0.004), tm, Vector3(0, 0.738, -0.232))
	TV.rb(t, 0.82, 0.53, 0.03, 0.02, pl, Vector3(0, 0.872, 0.005)).rotation.x = PI / 2
	TV.rb(t, 0.77, 0.48, 0.012, 0.012, gu, Vector3(0, 0.89, 0.005)).rotation.x = PI / 2
	# bočné držadlo
	rurka(t, [Vector3(0.4, 0.8, -0.16), Vector3(0.44, 0.8, -0.16), Vector3(0.44, 0.8, 0.16), Vector3(0.4, 0.8, 0.16)], 0.009, al, 10)
	# šuflíky: horný sa vysúva, ostatné štyri sú pod ním
	_suflik(veko, TV.kov(0x8d9298, 0.45))
	var radyy := [[0.752, 0.208], [0.557, 0.108], [0.443, 0.108], [0.309, 0.148], [0.176, 0.106]]
	for i in radyy.size():
		var n: Node3D = veko if i == 0 else t
		var y: float = radyy[i][0]
		var v: float = radyy[i][1]
		TV.rb(n, 0.752, v, 0.018, 0.006, ce, Vector3(0, y, 0.258))
		TV.rb(n, 0.752, 0.02, 0.018, 0.006, al, Vector3(0, y + v / 2 - 0.014, 0.272))
	TV.cy(t, 0.011, 0.011, 0.008, al, Vector3(0.34, 0.873, 0.272), Vector3(PI / 2, 0, 0), 16)
	if cervena:
		obrazok(veko, 0.19, 0.095, kresba(Rect2(512, 256, 512, 256)), Vector3(-0.22, 0.735, 0.2675))


## Skrinka zbitá z dosiek (pivnica, maštaľ, záhrada): dvierka so zvlakmi, kované krúžky.
func _s_doskova(t: Node3D, veko: Node3D, zahrada: bool) -> void:
	var f := Color(0.66, 0.84, 0.66) if zahrada else Color(0.8, 0.62, 0.45)
	var sada := "distressed_painted_planks" if zahrada and Z.ma_sadu("distressed_painted_planks") else "rough_wood"
	var a := drevo(sada, f, 1.0)
	var b := drevo(sada, f.darkened(0.12), 1.0)
	var d := drevo(sada, f.darkened(0.25), 1.2)
	var ko := TV.kov(0x35322f, 0.55)
	_korpus(t, b, 1, 0.07, 0.86)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			lata(t, Vector3(0.045, 0.86, 0.045), d, Vector3(sx * 0.385, 0.43, sz * 0.232), 1)
	for i in 4:
		lata(t, Vector3(0.86, 0.026, 0.134), a if i % 2 else b, Vector3(0, 0.885 + _rng.randf_range(-0.001, 0.001), -0.197 + i * 0.137), 0, 0.006)
	_suflik(veko, drevo("rough_wood", Color(0.95, 0.78, 0.58), 1.1))
	lata(veko, Vector3(0.715, 0.2, 0.024), a, Vector3(0, 0.752, 0.258), 0, 0.006)
	_kruzok(veko, ko, Vector3(0, 0.76, 0.271))
	# dvojo dvierok zo zvislých dosiek
	lata(t, Vector3(0.72, 0.03, 0.03), d, Vector3(0, 0.632, 0.246), 0)
	for s in [-1, 1]:
		for k in 3:
			lata(t, Vector3(0.113, 0.52, 0.018), a if (k + s) % 2 else b, Vector3(s * (0.063 + k * 0.1175), 0.35, 0.256), 1, 0.004)
		for y in [0.17, 0.53]:
			lata(t, Vector3(0.33, 0.06, 0.014), d, Vector3(s * 0.18, y, 0.272), 0, 0.004)
			TV.rb(t, 0.17, 0.022, 0.004, 0.008, ko, Vector3(s * 0.275, y, 0.281))
			for k in 3:
				klinec(t, Vector3(s * (0.215 + k * 0.055), y, 0.284), 2, 0.0055)
		_kruzok(t, ko, Vector3(s * 0.05, 0.38, 0.266))


func _kruzok(g: Node3D, ko: Material, p: Vector3) -> void:
	TV.cy(g, 0.016, 0.016, 0.005, ko, p, Vector3(PI / 2, 0, 0), 14)
	var b := []
	for k in 13:
		var u := TAU * k / 12.0 + PI / 2
		b.append(p + Vector3(cos(u) * 0.026, sin(u) * 0.026 - 0.024, 0.008))
	rurka(g, b, 0.0038, ko, 6)


## Kúpeľňová skrinka: biely lak, chrómové nôžky a madlá.
func _s_kupelnova(t: Node3D, veko: Node3D) -> void:
	var bi := lak(0xf1f2ef, 0.22)
	var ch := TV.kov(0xdfe3e6, 0.12)
	_korpus(t, bi, 1, 0.13, 0.87)
	TV.rb(t, 0.84, 0.53, 0.022, 0.012, dk._glazura(0xf7f7f4), Vector3(0, 0.888, 0.008)).rotation.x = PI / 2
	for sx in [-1, 1]:
		for sz in [-0.2, 0.2]:
			TV.cy(t, 0.014, 0.011, 0.13, ch, Vector3(sx * 0.36, 0.065, sz), Vector3.ZERO, 14)
	_suflik(veko, lak(0xe6e8e6, 0.35))
	for i in 3:
		var y: float = [0.752, 0.512, 0.265][i]
		var v: float = [0.212, 0.236, 0.236][i]
		var n: Node3D = veko if i == 0 else t
		TV.rb(n, 0.77, v, 0.02, 0.008, bi, Vector3(0, y, 0.261))
		var yy := y + v / 2 - 0.045
		TV.cy(n, 0.006, 0.006, 0.26, ch, Vector3(0, yy, 0.297), Vector3(0, 0, PI / 2), 12)
		for s in [-0.115, 0.115]:
			TV.cy(n, 0.005, 0.005, 0.028, ch, Vector3(s, yy, 0.284), Vector3(PI / 2, 0, 0), 10)


## Kancelárska kartotéka: šedozelený plech, úchytky-mušle a štítky.
func _s_kartoteka(t: Node3D, veko: Node3D) -> void:
	var pl := lak(0x75837b, 0.42)
	var ce := lak(0x7f8e85, 0.4)
	var ch := TV.kov(0xc3c8cc, 0.25)
	var tm := TV.mat(0x17181a, 0.85)
	for sx in [-1, 1]:
		TV.rb(t, 0.5, 0.86, 0.014, 0.008, pl, Vector3(sx * 0.393, 0.45, 0)).rotation.y = PI / 2
	TV.bx(t, Vector3(0.77, 0.86, 0.012), pl, Vector3(0, 0.45, -0.243))
	TV.rb(t, 0.8, 0.5, 0.02, 0.008, pl, Vector3(0, 0.888, 0)).rotation.x = PI / 2
	TV.bx(t, Vector3(0.77, 0.012, 0.48), pl, Vector3(0, 0.617, 0))
	TV.bx(t, Vector3(0.768, 0.24, 0.004), tm, Vector3(0, 0.745, -0.235))
	TV.bx(t, Vector3(0.77, 0.05, 0.4), tm, Vector3(0, 0.025, -0.02))
	_suflik(veko, TV.kov(0x8d9298, 0.5))
	for i in 3:
		var y: float = [0.752, 0.475, 0.19][i]
		var v: float = [0.22, 0.27, 0.27][i]
		var n: Node3D = veko if i == 0 else t
		TV.rb(n, 0.764, v, 0.02, 0.008, ce, Vector3(0, y, 0.258))
		TV.rb(n, 0.7, v - 0.06, 0.006, 0.012, pl, Vector3(0, y, 0.268))
		# štítok v rámčeku a mušľová úchytka
		TV.rb(n, 0.1, 0.045, 0.004, 0.004, ch, Vector3(-0.13, y + 0.02, 0.272))
		TV.bx(n, Vector3(0.088, 0.033, 0.002), TV.mat(0xf2eee2, 0.9), Vector3(-0.13, y + 0.02, 0.2745))
		TV.rb(n, 0.12, 0.02, 0.022, 0.008, ch, Vector3(0.12, y + 0.03, 0.281))
		TV.rb(n, 0.12, 0.034, 0.004, 0.006, tm, Vector3(0.12, y + 0.006, 0.272))
	TV.cy(t, 0.01, 0.01, 0.008, ch, Vector3(0.35, 0.876, 0.253), Vector3(PI / 2, 0, 0), 14)


## Detská skrinka: svetlá breza, každý šuflík inej farby, drevené gombíky.
func _s_detska(t: Node3D, veko: Node3D) -> void:
	var br := drevo("oak_veneer_01", Color(1.0, 0.92, 0.8), 0.9, 0.75)
	_korpus(t, br, 1, 0.06, 0.88)
	TV.rb(t, 0.82, 0.53, 0.024, 0.03, br, Vector3(0, 0.888, 0.01)).rotation.x = PI / 2
	_suflik(veko, br)
	for i in 3:
		var y: float = [0.752, 0.482, 0.206][i]
		var v: float = [0.215, 0.265, 0.265][i]
		var n: Node3D = veko if i == 0 else t
		TV.rb(n, 0.752, v, 0.022, 0.024, lak(PESTRE[[1, 2, 0][i]], 0.42), Vector3(0, y, 0.26))
		for s in [-1, 1]:
			_gombik(n, br, Vector3(s * 0.19, y, 0.271), 0.024)


## Starý dvojdverový šatník (1,22 × 2,0 × 0,6 m) k tej istej súprave ako komoda.
func satnik(g: Node3D) -> void:
	_rng.seed = 12
	var t := Node3D.new()
	g.add_child(t)
	var fa := Color(0.92, 0.8, 0.7)
	var a := drevo("wood_table_worn", fa, 0.75)
	var d := drevo("wood_table_worn", fa.darkened(0.24), 0.75)
	var v := drevo("wood_table_worn", fa.lightened(0.08), 0.6)
	var mo := TV.kov(0xb08a45, 0.32)
	for sx in [-1, 1]:
		lata(t, Vector3(0.022, 1.8, 0.54), a, Vector3(sx * 0.565, 1.0, -0.01), 1, 0.003)
		lata(t, Vector3(0.055, 1.8, 0.03), d, Vector3(sx * 0.55, 1.0, 0.268), 1, 0.008)
		for sz in [-0.22, 0.24]:
			TV.lathe(t, [[0.0, 0.0], [0.03, 0.0], [0.044, 0.024], [0.044, 0.05], [0.028, 0.068], [0.038, 0.078], [0.0, 0.08]], d, Vector3(sx * 0.52, 0, sz), Vector3.ZERO, 20)
	lata(t, Vector3(1.12, 1.8, 0.014), d, Vector3(0, 1.0, -0.275), 1, 0.002)
	# sokel a rímsa s profilom
	lata(t, Vector3(1.2, 0.08, 0.6), d, Vector3(0, 0.12, 0.0), 0, 0.008)
	lata(t, Vector3(1.17, 0.02, 0.58), a, Vector3(0, 0.17, 0.0), 0, 0.006)
	lata(t, Vector3(1.14, 0.07, 0.03), a, Vector3(0, 1.865, 0.268), 0, 0.004)
	lata(t, Vector3(1.18, 0.022, 0.58), d, Vector3(0, 1.911, 0.0), 0, 0.007)
	lata(t, Vector3(1.205, 0.03, 0.6), a, Vector3(0, 1.937, 0.002), 0, 0.012)
	lata(t, Vector3(1.235, 0.022, 0.62), d, Vector3(0, 1.963, 0.004), 0, 0.007)
	lata(t, Vector3(1.0, 0.016, 0.5), a, Vector3(0, 1.98, 0.0), 0, 0.004)
	# dvere: rám, dve výplne so skosením, klapačka uprostred
	for s in [-1, 1]:
		var x: float = s * 0.262
		for q in [-1, 1]:
			lata(t, Vector3(0.085, 1.645, 0.026), a, Vector3(x + q * 0.2165, 1.007, 0.272), 1, 0.004)
		for y in [[0.232, 0.095], [0.86, 0.1], [1.785, 0.09]]:
			lata(t, Vector3(0.35, y[1], 0.026), a, Vector3(x, y[0], 0.272), 0, 0.004)
		for y in [[0.545, 0.532], [1.325, 0.832]]:
			lata(t, Vector3(0.35, y[1], 0.012), v, Vector3(x, y[0], 0.264), 1, 0.002)
			lata(t, Vector3(0.262, y[1] - 0.09, 0.016), v, Vector3(x, y[0], 0.271), 1, 0.0078)
			for q in [-1, 1]:
				lata(t, Vector3(0.012, y[1], 0.012), d, Vector3(x + q * 0.168, y[0], 0.283), 1, 0.004)
				lata(t, Vector3(0.35, 0.012, 0.012), d, Vector3(x, y[0] + q * (y[1] / 2 - 0.006), 0.283), 0, 0.004)
		for y in [0.36, 1.66]:
			TV.cy(t, 0.007, 0.007, 0.09, mo, Vector3(s * 0.525, y, 0.288), Vector3.ZERO, 10)
		TV.rb(t, 0.026, 0.07, 0.004, 0.01, mo, Vector3(s * 0.046, 0.99, 0.287))
	lata(t, Vector3(0.028, 1.645, 0.012), d, Vector3(0, 1.007, 0.29), 1, 0.005)
	_gombik(t, mo, Vector3(-0.046, 1.03, 0.287), 0.012)
	# kľúč v zámku
	TV.cy(t, 0.0035, 0.0035, 0.03, mo, Vector3(0.046, 0.975, 0.303), Vector3(PI / 2, 0, 0), 8)
	var b := []
	for k in 9:
		var u := TAU * k / 8.0
		b.append(Vector3(0.046 + cos(u) * 0.011, 0.975 + sin(u) * 0.013, 0.32))
	rurka(t, b, 0.0025, mo, 6)
	_hotovo(t)


# --- dvere ----------------------------------------------------------------------------------------
# kr = krídlo (stred dole v počiatku, 0,9 × 2,02 m), g = zárubňa na stene.

func dvere(st: String, g: Node3D, kr: Node3D) -> void:
	_rng.seed = 7
	var k := Node3D.new()
	k.name = "Kridlo"
	kr.add_child(k)
	var r := Node3D.new()
	r.name = "Zarubna"
	g.add_child(r)
	match st:
		"doskove": _d_doskove(r, k)
		"ocelove": _d_ocelove(r, k)
		"biele": _d_kazetove(r, k, true)
		"domove": _d_domove(r, k)
		"skolske": _d_skolske(r, k, false)
		"skolkarske": _d_skolske(r, k, true)
		_: _d_kazetove(r, k, false)
	_hotovo(k)
	_hotovo(r)


func _klucka(k: Node3D, mt: Material, z: float, tmava := false) -> void:
	TV.rb(k, 0.042, 0.22, 0.01, 0.012, mt, Vector3(0.365, 1.0, z + 0.005))
	TV.cy(k, 0.0105, 0.0105, 0.045, mt, Vector3(0.365, 1.05, z + 0.026), Vector3(PI / 2, 0, 0), 14)
	rurka(k, [Vector3(0.365, 1.05, z + 0.046), Vector3(0.3, 1.052, z + 0.05), Vector3(0.252, 1.046, z + 0.044)], 0.0085, mt, 12)
	var ci := TV.mat(0x0c0c0c, 0.8)
	TV.cy(k, 0.006, 0.006, 0.003, ci, Vector3(0.365, 0.955, z + 0.0105), Vector3(PI / 2, 0, 0), 12)
	TV.bx(k, Vector3(0.0045, 0.014, 0.003), ci, Vector3(0.365, 0.946, z + 0.0105))


func _zarubna(r: Node3D, mt: Material, sirka := 0.1, hr := 0.018) -> void:
	for sx in [-1, 1]:
		lata(r, Vector3(sirka, 2.05 + sirka, hr), mt, Vector3(sx * (0.45 + sirka / 2 + 0.02), (2.05 + sirka) / 2, hr / 2), 1, 0.006)
		lata(r, Vector3(0.05, 2.07, 0.075), mt, Vector3(sx * 0.478, 1.035, 0.0375), 1, 0.006)
	lata(r, Vector3(0.94 + sirka * 2, sirka, hr), mt, Vector3(0, 2.05 + sirka / 2, hr / 2), 0, 0.006)
	lata(r, Vector3(1.0, 0.05, 0.075), mt, Vector3(0, 2.048, 0.0375), 0, 0.006)


func _d_kazetove(r: Node3D, k: Node3D, biele: bool) -> void:
	var a := nater(0xece8dc, 0.4) if biele else drevo("oak_veneer_01", Color(0.85, 0.62, 0.44), 0.8, 0.8)
	var v := nater(0xe2ddcf, 0.42) if biele else drevo("oak_veneer_01", Color(0.72, 0.5, 0.34), 0.8, 0.85)
	var ram := nater(0xf0ece1, 0.4)
	var ko := TV.kov(0xb89350 if biele else 0xc9ced3, 0.26)
	# rám krídla: zvislé vlysy, tri priečniky (kresba dreva po dĺžke každého dielu)
	for sx in [-1, 1]:
		lata(k, Vector3(0.115, 2.02, 0.04), a, Vector3(sx * 0.3925, 1.01, 0.022), 1, 0.003)
	for p in [[0.115, 0.23], [0.93, 0.16], [1.955, 0.13]]:
		lata(k, Vector3(0.67, p[1], 0.04), a, Vector3(0, p[0], 0.022), 0, 0.003)
	lata(k, Vector3(0.1, 1.66, 0.04), a, Vector3(0, 1.06, 0.022), 1, 0.003)
	for sx in [-1, 1]:
		for q in [[0.54, 0.62], [1.45, 0.88]]:
			# výplň so skosenou hranou medzi vlysmi, okolo nej profilová lišta
			var c := Vector3(sx * 0.1925, q[0], 0.0)
			lata(k, Vector3(0.285, q[1], 0.014), v, c + Vector3(0, 0, 0.018), 1, 0.002)
			lata(k, Vector3(0.2, q[1] - 0.085, 0.016), v, c + Vector3(0, 0, 0.026), 1, 0.0075)
			for s in [-1, 1]:
				lata(k, Vector3(0.012, q[1], 0.018), v, c + Vector3(s * 0.1365, 0, 0.034), 1, 0.005)
				lata(k, Vector3(0.285, 0.012, 0.018), v, c + Vector3(0, s * (q[1] / 2 - 0.006), 0.034), 0, 0.005)
	_klucka(k, ko, 0.042)
	_zarubna(r, ram)
	lata(r, Vector3(0.98, 0.014, 0.12), drevo("oak_veneer_01", Color(0.6, 0.44, 0.32), 0.8), Vector3(0, 0.007, 0.03), 0, 0.004)
	_panty(r, ko)


func _panty(r: Node3D, ko: Material) -> void:
	for y in [0.25, 1.75]:
		TV.cy(r, 0.009, 0.009, 0.1, ko, Vector3(-0.447, y, 0.052), Vector3.ZERO, 12)
		for s in [-1, 1]:
			TV.lathe(r, [[0.009, 0.0], [0.006, 0.006], [0.0, 0.01]], ko, Vector3(-0.447, y + s * 0.05, 0.052), Vector3(0, 0, 0 if s > 0 else PI), 12)


## Doskové dvere do pivnice a maštale: zvlaky do Z, kované závesy a petlica.
func _d_doskove(r: Node3D, k: Node3D) -> void:
	var f := Color(0.78, 0.6, 0.44)
	var a := drevo("rough_wood", f, 0.9)
	var b := drevo("rough_wood", f.darkened(0.1), 0.9)
	var c := drevo("rough_wood", f.lightened(0.06), 0.9)
	var d := drevo("rough_wood", f.darkened(0.24), 1.0)
	var ko := TV.kov(0x322f2c, 0.6)
	for i in 6:
		var s: float = 0.1475
		lata(k, Vector3(s, 2.02 + _rng.randf_range(-0.012, 0.0), 0.026), [a, b, c][_rng.randi() % 3], Vector3(-0.375 + i * 0.15, 1.008, 0.015), 1, 0.005)
	for y in [0.32, 1.7]:
		lata(k, Vector3(0.84, 0.13, 0.022), d, Vector3(0, y, 0.038), 0, 0.006)
		# dlhý kovaný záves s hrotom
		TV.rb(k, 0.62, 0.036, 0.005, 0.01, ko, Vector3(-0.13, y, 0.0515))
		TV.cy(k, 0.026, 0.026, 0.005, ko, Vector3(0.185, y, 0.0515), Vector3(PI / 2, 0, 0), 16)
		for q in 5:
			klinec(k, Vector3(-0.39 + q * 0.135, y, 0.0555), 2, 0.008)
		TV.cy(k, 0.013, 0.013, 0.07, ko, Vector3(-0.445, y, 0.05), Vector3.ZERO, 12)
	# šikmá vzpera
	var vz := lata(k, Vector3(0.12, 1.44, 0.022), d, Vector3(0, 1.01, 0.038), 1, 0.006)
	vz.rotation.z = -0.47
	# klenuté madlo a petlica s kolíkom
	TV.rb(k, 0.05, 0.27, 0.005, 0.016, ko, Vector3(0.37, 1.05, 0.031))
	rurka(k, [Vector3(0.37, 1.14, 0.034), Vector3(0.37, 1.115, 0.075), Vector3(0.37, 1.05, 0.085), Vector3(0.37, 0.985, 0.075), Vector3(0.37, 0.96, 0.034)], 0.009, ko, 10)
	TV.rb(k, 0.16, 0.026, 0.007, 0.006, ko, Vector3(0.375, 1.23, 0.036))
	TV.cy(k, 0.008, 0.008, 0.05, ko, Vector3(0.315, 1.23, 0.058), Vector3(PI / 2, 0, 0), 10)
	# mohutná zárubňa z trámov a kamenný prah
	var tr := drevo("rough_wood", f.darkened(0.32), 0.8)
	for sx in [-1, 1]:
		lata(r, Vector3(0.13, 2.2, 0.1), tr, Vector3(sx * 0.52, 1.1, 0.05), 1, 0.012)
	lata(r, Vector3(1.28, 0.15, 0.12), tr, Vector3(0, 2.13, 0.06), 0, 0.012)
	TV.rb(r, 1.0, 0.03, 0.14, 0.01, TV.mat(0x77736b, 0.95), Vector3(0, 0.012, 0.04))


## Oceľové dvere do zbrojnice a dielne: vystužené prelisy, vetracie žalúzie, čierna kľučka.
func _d_ocelove(r: Node3D, k: Node3D) -> void:
	var hasici: bool = str(kap.get("short", "")).begins_with("Zbrojnica")
	var pl := lak(0x8a2a22 if hasici else 0x5d6b66, 0.42)
	var tm := TV.mat(0x15161a, 0.7)
	var ko := TV.kov(0xa6abb0, 0.35)
	var za := lak(0x4a4e52, 0.45)
	TV.rb(k, 0.9, 2.02, 0.036, 0.006, pl, Vector3(0, 1.01, 0.02))
	# prelisy (zvislé polia) a výstuha v strede
	for sx in [-1, 1]:
		TV.rb(k, 0.36, 0.72, 0.012, 0.03, pl, Vector3(sx * 0.2, 0.47 + 0.1, 0.0385))
		TV.rb(k, 0.36, 0.6, 0.012, 0.03, pl, Vector3(sx * 0.2, 1.36, 0.0385))
	# žalúzie hore
	for i in 6:
		var z := TV.rb(k, 0.5, 0.022, 0.008, 0.004, pl, Vector3(0, 1.755 + i * 0.034, 0.045))
		z.rotation.x = 0.6
		TV.bx(k, Vector3(0.48, 0.01, 0.002), tm, Vector3(0, 1.744 + i * 0.034, 0.039))
	# okopový plech dolu s nitmi
	TV.rb(k, 0.84, 0.14, 0.004, 0.006, ko, Vector3(0, 0.095, 0.04))
	for q in 6:
		klinec(k, Vector3(-0.38 + q * 0.152, 0.145, 0.0435), 2, 0.006)
		klinec(k, Vector3(-0.38 + q * 0.152, 0.045, 0.0435), 2, 0.006)
	_klucka(k, tm if not hasici else ko, 0.039)
	# uholníková zárubňa
	for sx in [-1, 1]:
		TV.rb(r, 0.07, 2.1, 0.05, 0.005, za, Vector3(sx * 0.487, 1.05, 0.025))
	TV.rb(r, 1.044, 0.07, 0.05, 0.005, za, Vector3(0, 2.06, 0.025))
	TV.rb(r, 0.92, 0.012, 0.1, 0.004, ko, Vector3(0, 0.006, 0.04))
	_panty(r, tm)


## Domové dvere na dvore: tmavé drevo, tri okienka so svetlom z chodby, schránka na listy.
func _d_domove(r: Node3D, k: Node3D) -> void:
	var a := drevo("wood_table_worn", Color(0.92, 0.72, 0.6), 0.8, 0.8)
	var v := drevo("wood_table_worn", Color(0.7, 0.54, 0.46), 0.8, 0.85)
	var mo := TV.kov(0xb08a45, 0.3)
	for sx in [-1, 1]:
		lata(k, Vector3(0.13, 2.02, 0.044), a, Vector3(sx * 0.385, 1.01, 0.024), 1, 0.004)
	for p in [[0.12, 0.24], [0.98, 0.18], [1.94, 0.16]]:
		lata(k, Vector3(0.64, p[1], 0.044), a, Vector3(0, p[0], 0.024), 0, 0.004)
	# spodná výplň zo zvislých dosiek
	for i in 5:
		lata(k, Vector3(0.126, 0.65, 0.02), v, Vector3(-0.256 + i * 0.128, 0.565, 0.024), 1, 0.005)
	# tri okienka, za nimi teplé svetlo z chodby
	var sv := StandardMaterial3D.new()
	sv.albedo_color = Color(0.35, 0.22, 0.1)
	sv.emission_enabled = true
	sv.emission = Color(1.0, 0.68, 0.36)
	sv.emission_energy_multiplier = 0.6
	# svetlo z chodby: uprostred jasnejšie, ku krajom sa stráca
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.45, 0.3)
	gt.fill_to = Vector2(1.05, 0.95)
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 0.95, 0.85))
	gg.set_color(1, Color(0.16, 0.09, 0.05))
	gt.gradient = gg
	sv.emission_texture = gt
	sv.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	sv.roughness = 0.12
	obrazok(k, 0.63, 0.78, sv, Vector3(0, 1.465, 0.016))
	for x in [-0.107, 0.107]:
		lata(k, Vector3(0.034, 0.79, 0.036), a, Vector3(x, 1.465, 0.024), 1, 0.005)
	for s in [-1, 1]:
		lata(k, Vector3(0.64, 0.022, 0.03), v, Vector3(0, 1.465 + s * 0.385, 0.036), 0, 0.006)
	lata(k, Vector3(0.64, 0.022, 0.03), a, Vector3(0, 1.6, 0.026), 0, 0.005)
	# štrbina na listy
	TV.rb(k, 0.24, 0.055, 0.006, 0.008, mo, Vector3(0, 0.98, 0.048))
	TV.rb(k, 0.19, 0.026, 0.006, 0.006, mo, Vector3(0, 0.984, 0.0525))
	_klucka(k, mo, 0.046)
	var ram := nater(0xe9e6df, 0.5)
	_zarubna(r, ram, 0.11, 0.022)
	# kamenný schodík a rohožka
	TV.rb(r, 1.16, 0.045, 0.34, 0.012, TV.mat(0x8c8a84, 0.95), Vector3(0, 0.0, 0.17))
	TV.rb(r, 0.62, 0.012, 0.24, 0.005, dk._sada("hessian_230", Color(0.62, 0.45, 0.32), 5.0, TV.mat(0x6e5236, 0.95)), Vector3(0, 0.0275, 0.19))
	_panty(r, mo)


## Školské dvere: hladký laminát, okienko, okopový plech; v škôlke žlté s okrúhlym okienkom.
func _d_skolske(r: Node3D, k: Node3D, skolka: bool) -> void:
	var a: Material = lak(0xf2c14e, 0.4) if skolka else drevo("oak_veneer_01", Color(1.0, 0.85, 0.66), 0.8, 0.65)
	var ko := TV.kov(0xc9ced3, 0.28)
	var sk := StandardMaterial3D.new()
	sk.albedo_color = Color(0.1, 0.13, 0.17)
	sk.roughness = 0.06
	sk.metallic = 0.3
	if skolka:
		TV.rb(k, 0.9, 2.02, 0.042, 0.006, a, Vector3(0, 1.01, 0.022))
		TV.cy(k, 0.15, 0.15, 0.006, sk, Vector3(0, 1.5, 0.044), Vector3(PI / 2, 0, 0), 40)
		var tm := TorusMesh.new()
		tm.inner_radius = 0.145
		tm.outer_radius = 0.178
		tm.rings = 40
		tm.ring_segments = 10
		TV.mi(k, tm, lak(0xffffff, 0.35), Vector3(0, 1.5, 0.046), Vector3(PI / 2, 0, 0)).scale = Vector3(1, 0.7, 1)
		# farebné slniečko okolo okienka
		for i in 12:
			var u := TAU * i / 12.0
			var l := TV.rb(k, 0.03, 0.075, 0.008, 0.012, lak(PESTRE[i % 4], 0.4), Vector3(cos(u) * 0.235, 1.5 + sin(u) * 0.235, 0.046))
			l.rotation.z = u - PI / 2
	else:
		lata(k, Vector3(0.9, 2.02, 0.042), a, Vector3(0, 1.01, 0.022), 1, 0.003)
		TV.rb(k, 0.2, 0.7, 0.012, 0.006, ko, Vector3(-0.18, 1.45, 0.044))
		TV.bx(k, Vector3(0.16, 0.66, 0.004), sk, Vector3(-0.18, 1.45, 0.0505))
	TV.rb(k, 0.84, 0.2, 0.003, 0.005, ko, Vector3(0, 0.125, 0.0445))
	_klucka(k, ko, 0.043)
	var za := lak(0x5fa85a if skolka else 0x5b6a64, 0.42)
	for sx in [-1, 1]:
		TV.rb(r, 0.085, 2.12, 0.06, 0.006, za, Vector3(sx * 0.494, 1.06, 0.03))
	TV.rb(r, 1.073, 0.085, 0.06, 0.006, za, Vector3(0, 2.0775, 0.03))
	TV.rb(r, 0.92, 0.01, 0.1, 0.004, ko, Vector3(0, 0.005, 0.04))
	_panty(r, ko)
