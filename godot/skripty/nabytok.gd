extends RefCounted
const JZ := preload("res://skripty/jazyk.gd")
## Nábytok a výbava ostatných kapitol (kuchyňa, garáž, pivnica, záhrada, sála, kúpeľňa, dielňa, škola, stajňa, škôlka).
## Rozmery a umiestnenie podľa pôvodnej hry, povrchy z fotografických textúr a modely z balíka.

const W := 4.0
const D := 3.0
const H := 3.0

var m  # miestnost


func _init(miestnost) -> void:
	m = miestnost


func f(id: String, mierka := Vector2.ONE, farba := Color.WHITE, kov := false) -> Material:
	return m.foto(id, mierka, farba, kov)


func c(hex: int, drs := 0.6, kov := 0.0) -> StandardMaterial3D:
	return m.mat(hex, drs, kov)


static var _tram_mat: StandardMaterial3D


## Drevený trám, stĺp či lata: vlákna dreva idú po dĺžke a vzor má všade rovnakú veľkosť (nie je natiahnutý).
func tram(sx: float, sy: float, sz: float, farba: Color, pos: Vector3, g: Node3D, tien := true) -> MeshInstance3D:
	var Z = preload("res://skripty/zdroje.gd")
	if not Z.ma_sadu("oak_veneer_01") or preload("res://skripty/miestnost.gd").kvalita < 1:
		return m.kvader(sx, sy, sz, f("oak_veneer_01", Vector2.ONE, farba), pos, g, tien)
	var v := Vector3(sx, sy, sz)
	var arr: Array = preload("res://skripty/polia.gd").polia(preload("res://skripty/tvary.gd").skoseny_kvader(v, clampf(minf(sx, minf(sy, sz)) * 0.12, 0.0015, 0.012)))
	var dlha := v.max_axis_index()
	var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nv: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv := PackedVector2Array()
	uv.resize(pv.size())
	var od := Vector2(fposmod(pos.x * 3.7 + pos.y * 1.3, 1.0), fposmod(pos.z * 2.9 + pos.y * 0.7, 1.0))
	for i in pv.size():
		var hl := nv[i].abs().max_axis_index()
		var sir := 3 - dlha - hl if hl != dlha else (dlha + 1) % 3
		uv[i] = od + Vector2(pv[i][sir] + hl * 0.37, pv[i][dlha] if hl != dlha else pv[i][(dlha + 2) % 3] * 0.2) / 1.1
	arr[Mesh.ARRAY_TEX_UV] = uv
	# farba je vo vrcholoch: všetky trámy a latky majú spoločný materiál a kreslia sa naraz
	var fv := PackedColorArray()
	fv.resize(pv.size())
	fv.fill(farba)
	arr[Mesh.ARRAY_COLOR] = fv
	arr[Mesh.ARRAY_TANGENT] = null
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
	if _tram_mat == null:
		_tram_mat = f("oak_veneer_01").duplicate()
		_tram_mat.vertex_color_use_as_albedo = true
		_tram_mat.vertex_color_is_srgb = true
	mi.material_override = _tram_mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tien else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	return mi


## Plochý zaoblený kváder (zaoblené rohy pri pohľade zhora).
func doska(g: Node3D, w: float, h: float, d: float, r: float, mt: Material, pos: Vector3) -> MeshInstance3D:
	var TV = preload("res://skripty/tvary.gd")
	var x: MeshInstance3D = TV.rb(g, w, d, h, r, mt, pos)
	x.rotation.x = PI / 2
	return x


func postav(t: String, a: Array) -> bool:
	var n := a.map(func(x): return float(x) if (x is float or x is int) else x)
	match t:
		"counter": counter(n[0], n[1])
		"fridge": fridge(n[0], n[1])
		"table": table(n[0], n[1])
		"kettle": kettle(n[0], n[1])
		"helmets": helmets(n[0], n[1], n[2])
		"pump": pump(n[0], n[1])
		"hose": hose(n[0], n[1])
		"beams": beams()
		"barrels": barrels(n[0], n[1])
		"bottles": bottles(n[0], n[1], n[2])
		"puddle": puddle(n[0], n[1], n[2])
		"sump": sump(n[0], n[1])
		"sky": pass
		"trees": trees()
		"hedge": hedge()
		"gazebo": gazebo(n[0], n[1])
		"carport": pristresok(n[0] if n.size() > 0 else 2.0)
		"ecar": elektroauto(n[0], n[1], n[2] if n.size() > 2 else 0.0)
		"car": auto(n[0], n[1], n[2] if n.size() > 2 else 0.0)
		"gbench", "sbench": lavicka(n[0], n[1], n[2] if n.size() > 2 else 0.0)
		"stage": stage(n[0], n[1])
		"curtain": curtain(n[0], n[1])
		"rtable": rtable(n[0], n[1])
		"disco": disco(n[0], n[1], n[2])
		"bathtub": bathtub(n[0], n[1])
		"sink": sink(n[0], n[1])
		"mirror": mirror(n[0], n[1])
		"washer": washer(n[0], n[1])
		"towels": towels(n[0], n[1])
		"workbench": workbench(n[0], n[1])
		"pegboard": pegboard(n[0], n[1])
		"tires": tires(n[0], n[1])
		"lockers": lockers(n[0], n[1])
		"notice": notice(n[0], n[1])
		"hay": hay(n[0], n[1], n[2] if n.size() > 2 else 1.0)
		"trough": trough(n[0], n[1])
		"ktable": ktable(n[0], n[1])
		"rug": rug(n[0], n[1], n[2], n[3])
		"toyshelf": toyshelf(n[0], n[1], n[2] if n.size() > 2 else 0.0)
		_:
			return false
	return true


# --- kuchyňa ---------------------------------------------------------------------

func counter(x0: float, x1: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var dl := x1 - x0
	var cx := (x0 + x1) / 2
	var g = m.skupina(Vector3(cx, 0, -D + 0.3))
	var korpus := TV.mat(0xe8e4dc, 0.6)
	var dvierka = f("oak_veneer_01", Vector2(0.6, 0.8), Color(0.95, 0.93, 0.88))
	var chrom := TV.kov(0xb0b4b8, 0.25)
	# korpus, zapustený sokel, pracovná doska s hranou
	var sx := _miesto_drezu(cx, dl)
	var drez := sx < 90.0
	m.kvader(dl, 0.62 if drez else 0.76, 0.56, korpus, Vector3(0, 0.41 if drez else 0.48, -0.02), g)
	m.kvader(dl - 0.02, 0.1, 0.5, TV.mat(0x2a2c30, 0.6), Vector3(0, 0.05, -0.06), g)
	if drez:
		for kr in [-1.0, 1.0]:
			m.kvader(0.02, 0.14, 0.56, korpus, Vector3(kr * (dl / 2 - 0.01), 0.79, -0.02), g)
	_doska(g, dl + 0.02, Rect2(sx - 0.22, 0.02 - 0.18, 0.44, 0.36) if drez else Rect2(), f("granite_002a", Vector2(1, 1)))
	# obklad nad doskou
	var Zd = preload("res://skripty/zdroje.gd")
	var ob := {"dlazdica": 0.1, "pas_od": 9.0, "spina": 0.0, "kut": 0.0, "obklad_farba": Color(0.93, 0.91, 0.86)}
	match m.kap.get("short", ""):
		"Kuchyňa pre novomanželov":
			ob = {"dlazdica": 0.2, "mierka_uv": Vector2(1, 2), "vazba": 0.5, "pas_od": 9.0, "spina": 0.0, "kut": 0.0, "obklad_farba": Color(0.97, 0.97, 0.96)}
		"Nová škôlka":
			ob = {"dlazdica": 0.15, "pas_od": 9.0, "spina": 0.0, "kut": 0.0, "pestre": 1.0, "obklad_farba": Color(0.97, 0.97, 0.95)}
	m.kvader(dl, 0.3, 0.004, Zd.povrch_izby("plaster", 4, Color.WHITE, ob), Vector3(0, 1.05, -0.297), g, false)      # líce 5 mm pred stenou
	m.vrstvy.append(["back", x0, x1, 0.9, 1.2, 0.005])
	# dvierka a zásuvky po 60 cm
	var n := maxi(1, int(round(dl / 0.6)))
	var sir := dl / n
	for i in n:
		var x := -dl / 2 + sir * (i + 0.5)
		TV.rb(g, sir - 0.006, 0.17, 0.02, 0.006, dvierka, Vector3(x, 0.765, 0.27))
		TV.rb(g, sir - 0.006, 0.58, 0.02, 0.006, dvierka, Vector3(x, 0.385, 0.27))
		TV.rb(g, 0.16, 0.014, 0.022, 0.006, chrom, Vector3(x, 0.8, 0.292))
		TV.rb(g, 0.014, 0.16, 0.022, 0.006, chrom, Vector3(x + (sir / 2 - 0.06) * (1 if i % 2 == 0 else -1), 0.55, 0.292))
	if drez:
		_drez(g, sx)
	m.pevny(g)


## Stred drezu v linke (99 = linka drez nemá): tam, kde je najďalej od zásuviek a prístrojov na zadnej stene.
func _miesto_drezu(cx: float, dl: float) -> float:
	if dl <= 1.7 or (m.kap.get("short", "") == "Kuchyňa pre novomanželov" and cx < 0.0):
		return 99.0
	var n := maxi(1, int(round(dl / 0.6)))
	var sir := dl / n
	var sx := 99.0
	var najlepsie := -1.0
	for i in n:
		var kx := -dl / 2 + sir * (i + 0.5)
		var vzd := 99.0
		for mo in m.kap.get("mounts", []):
			if mo.get("wall", "") == "back":
				vzd = min(vzd, abs(float(mo.get("a", 0.0)) - (cx + kx)))
		if vzd > najlepsie:
			najlepsie = vzd
			sx = kx
	return sx


## Pracovná doska so zaoblenou prednou hranou, prípadne s výrezom pre drez. Kresba kameňa má všade rovnakú mierku.
func _doska(g: Node3D, dl: float, o: Rect2, mt: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ploska := func(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, nn: Vector3) -> void:
		for v in [a, b, cc, a, cc, d]:
			st.set_normal(nn)
			st.set_uv(Vector2(v.x, v.z) if absf(nn.y) > 0.5 else Vector2(v.x + v.z, v.y))
			st.add_vertex(v)
	var x0 := -dl / 2
	var x1 := dl / 2
	var z0 := -0.3
	var z1 := 0.32
	var platy := [[x0, z0, x1, z1]]
	if o.has_area():
		platy = [[x0, z0, o.position.x, z1], [o.end.x, z0, x1, z1], [o.position.x, z0, o.end.x, o.position.y], [o.position.x, o.end.y, o.end.x, z1]]
	for q in platy:
		ploska.call(Vector3(q[0], 0.9, q[1]), Vector3(q[2], 0.9, q[1]), Vector3(q[2], 0.9, q[3]), Vector3(q[0], 0.9, q[3]), Vector3.UP)
		ploska.call(Vector3(q[0], 0.86, q[3]), Vector3(q[2], 0.86, q[3]), Vector3(q[2], 0.86, q[1]), Vector3(q[0], 0.86, q[1]), Vector3.DOWN)
	ploska.call(Vector3(x1, 0.9, z1), Vector3(x1, 0.9, z0), Vector3(x1, 0.86, z0), Vector3(x1, 0.86, z1), Vector3.RIGHT)
	ploska.call(Vector3(x0, 0.9, z0), Vector3(x0, 0.9, z1), Vector3(x0, 0.86, z1), Vector3(x0, 0.86, z0), Vector3.LEFT)
	# predná hrana: oblý profil [výška, dopredu, normála y, normála z]
	var prof := [[0.9, 0.0, 1.0, 0.0], [0.8985, 0.0045, 0.88, 0.47], [0.8945, 0.008, 0.5, 0.87], [0.889, 0.01, 0.0, 1.0], [0.869, 0.01, 0.0, 1.0], [0.8635, 0.008, -0.5, 0.87], [0.86, 0.0, -1.0, 0.0]]
	var dlzka := z1
	for i in prof.size() - 1:
		var a: Array = prof[i]
		var b: Array = prof[i + 1]
		var dalej := dlzka + Vector2(b[0] - a[0], b[1] - a[1]).length()
		for v in [[x0, a, dlzka], [x1, a, dlzka], [x1, b, dalej], [x0, a, dlzka], [x1, b, dalej], [x0, b, dalej]]:
			st.set_normal(Vector3(0, v[1][2], v[1][3]))
			st.set_uv(Vector2(v[0], v[2]))
			st.add_vertex(Vector3(v[0], v[1][0], z1 + v[1][1]))
		dlzka = dalej
	st.index()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
	mi.material_override = mt
	g.add_child(mi)


## Nerezový drez s hĺbkou, odtokom a batériou s oblúkom.
func _drez(g: Node3D, sx: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var NAD = preload("res://skripty/nadoby.gd").new(m)
	var nerez: Material = TV.kov(0xc8ccd0, 0.3)
	var p := Vector3(sx, 0, 0.02)
	TV.misa(g, [[0.5, 0.42, 0.045, 0.9], [0.498, 0.418, 0.044, 0.9045], [0.49, 0.41, 0.04, 0.906], [0.43, 0.35, 0.05, 0.906], [0.42, 0.34, 0.05, 0.903], [0.414, 0.334, 0.05, 0.892], [0.4, 0.32, 0.055, 0.775], [0.385, 0.305, 0.055, 0.76], [0.35, 0.27, 0.05, 0.752], [0.08, 0.08, 0.039, 0.749]], nerez, p)
	TV.lathe(g, [[0.0, 0.002], [0.02, 0.002], [0.026, 0.004], [0.034, 0.0045], [0.037, 0.0]], TV.kov(0xe2e5e8, 0.18), p + Vector3(0, 0.749, 0), Vector3.ZERO, 28)
	for i in 9:
		var u := TAU * i / 8.0
		var rr := 0.0 if i == 8 else 0.012
		TV.cy(g, 0.0026, 0.0026, 0.0008, TV.mat(0x0c0d0f, 0.9), p + Vector3(cos(u) * rr, 0.7514, sin(u) * rr), Vector3.ZERO, 8)
	# batéria
	var chrom: Material = TV.kov(0xd9dcdf, 0.16)
	var b := Vector3(sx, 0.9, -0.225)
	TV.lathe(g, [[0.0, 0.0], [0.028, 0.0], [0.028, 0.006], [0.021, 0.012], [0.019, 0.09], [0.015, 0.1], [0.0, 0.102]], chrom, b, Vector3.ZERO, 26)
	var obluk := [b + Vector3(0, 0.09, 0), b + Vector3(0, 0.24, 0)]
	for i in range(1, 9):
		var u := PI * i / 8.0
		obluk.append(b + Vector3(0, 0.24 + sin(u) * 0.085, 0.085 - cos(u) * 0.085))
	obluk.append(b + Vector3(0, 0.205, 0.17))
	NAD.rurka(g, obluk, 0.0105, chrom, 40)
	TV.cy(g, 0.0125, 0.0125, 0.022, chrom, b + Vector3(0, 0.198, 0.17), Vector3.ZERO, 18)
	NAD.rurka(g, [b + Vector3(0.017, 0.065, 0), b + Vector3(0.036, 0.068, 0), b + Vector3(0.06, 0.095, 0.004), b + Vector3(0.078, 0.128, 0.008)], 0.0058, chrom, 12)
	# špongia a saponát
	TV.rb(g, 0.1, 0.03, 0.065, 0.006, TV.mat(0xe2c03a, 0.95), Vector3(sx - 0.19, 0.918, -0.235))
	TV.rb(g, 0.1, 0.008, 0.065, 0.003, TV.mat(0x3f7d4a, 0.98), Vector3(sx - 0.19, 0.937, -0.235))
	TV.lathe(g, [[0.0, 0.0], [0.03, 0.0], [0.032, 0.006], [0.032, 0.1], [0.026, 0.13], [0.011, 0.142], [0.011, 0.158], [0.013, 0.16], [0.013, 0.176], [0.006, 0.18], [0.005, 0.196], [0.0, 0.197]], TV.plast(0x4fa36a, 0.25, 0.7), Vector3(sx + 0.2, 0.9, -0.235), Vector3.ZERO, 26)
	TV.rb(g, 0.034, 0.05, 0.002, 0.004, TV.plast(0xf3f1e8, 0.4, 0.4), Vector3(sx + 0.2, 0.955, -0.2025))


func fridge(x: float, z: float) -> void:
	var g = m.skupina(Vector3(x, 0, z))
	if m.kap.get("short", "") == "Zásuvky u Kováčovcov":
		_stara_chladnicka(g)
	elif not m.model_do("chladnicka", g, Vector3(0.7, 1.9, 0.65)):
		m.kvader(0.7, 1.9, 0.65, c(0xe9edf0, 0.32), Vector3(0, 0.95, 0), g)
	# displej na dverách je bez prúdu tmavé sklo (rozsvieti ho spotrebice.gd)
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		for i in (mi.mesh.get_surface_count() if mi.mesh else 0):
			var mt = mi.get_active_material(i)
			if mt == null or mt.resource_name != "ХолодЭкранСтекло":
				continue
			var sklo := StandardMaterial3D.new()
			sklo.albedo_color = Color(0.012, 0.014, 0.018)
			sklo.roughness = 0.12
			mi.set_surface_override_material(i, sklo)
			var ob := AABB()
			var tr: Transform3D = Transform3D()
			var u: Node = mi
			while u != g:
				tr = (u as Node3D).transform * tr
				u = u.get_parent()
			for v in preload("res://skripty/polia.gd").body(mi.mesh, i)[Mesh.ARRAY_VERTEX]:
				ob = AABB(tr * v, Vector3.ZERO) if ob == AABB() else ob.expand(tr * v)
			g.set_meta("displej", ob)
	g.add_to_group("chladnicka")
	m.pevny(g)


## Stará biela chladnička so zaoblenými hranami a chrómovou kľučkou, na dverách magnetky.
func _stara_chladnicka(g: Node3D) -> void:
	const TV := preload("res://skripty/tvary.gd")
	var NAD = preload("res://skripty/nadoby.gd").new(m)
	var smalt := TV.plast(0xe9e4d6, 0.3, 0.75)
	var chrom := TV.kov(0xd3d6da, 0.22)
	var tma := TV.mat(0x1c1d20, 0.8)
	TV.rb(g, 0.6, 1.3, 0.52, 0.045, smalt, Vector3(0, 0.71, -0.05))
	TV.rb(g, 0.56, 1.14, 0.03, 0.02, TV.mat(0xb9b6ab, 0.7), Vector3(0, 0.77, 0.217))     # tesnenie
	TV.rb(g, 0.6, 1.18, 0.06, 0.04, smalt, Vector3(0, 0.77, 0.255))                       # dvere
	TV.rb(g, 0.52, 0.07, 0.02, 0.006, tma, Vector3(0, 0.12, 0.2))
	for i in 6:
		TV.rb(g, 0.5, 0.004, 0.024, 0.0015, chrom, Vector3(0, 0.094 + i * 0.0104, 0.2))
	for sx in [-0.25, 0.25]:
		for sz in [-0.26, 0.16]:
			TV.cy(g, 0.02, 0.026, 0.066, tma, Vector3(sx, 0.033, sz), Vector3.ZERO, 14)
	# kľučka: podložka a páka
	TV.rb(g, 0.05, 0.2, 0.012, 0.012, chrom, Vector3(-0.235, 0.98, 0.289))
	NAD.rurka(g, [Vector3(-0.235, 1.05, 0.292), Vector3(-0.235, 1.045, 0.318), Vector3(-0.235, 1.0, 0.33), Vector3(-0.235, 0.92, 0.328), Vector3(-0.235, 0.885, 0.322)], 0.0095, chrom, 14)
	# chrómová lišta so znakom
	TV.rb(g, 0.26, 0.007, 0.006, 0.002, chrom, Vector3(0.1, 1.235, 0.286))
	TV.rb(g, 0.05, 0.032, 0.008, 0.008, TV.plast(0xa4262a, 0.25, 0.8), Vector3(-0.04, 1.235, 0.288))
	# lístok a kresba na magnetkách
	TV.papier(g, 0.1, 0.153, Rect2(540, 775, 150, 230), Vector3(-0.1, 0.99, 0.2872), 0.05)
	TV.papier(g, 0.23, 0.169, Rect2(704, 775, 300, 220), Vector3(0.1, 0.99, 0.2872), -0.03)
	for q in [[-0.098, 1.054, 0xc93a2e], [0.01, 1.062, 0x2f6fb0], [0.196, 1.056, 0xe0a92c], [0.05, 0.8, 0x4a9a55]]:
		TV.cy(g, 0.0115, 0.0125, 0.007, TV.plast(q[2], 0.35, 0.5), Vector3(q[0], q[1], 0.291), Vector3(PI / 2, 0, 0), 18)
	# hore obrúsok a chlebník
	TV.rb(g, 0.42, 0.004, 0.34, 0.0015, TV.mat(0xf1ede2, 0.95), Vector3(0, 1.361, -0.03))
	var drevo = m.foto("oak_veneer_01", Vector2(2, 2), Color(0.95, 0.82, 0.64))
	TV.rb(g, 0.36, 0.17, 0.24, 0.02, drevo, Vector3(0, 1.448, -0.04))
	TV.rb(g, 0.31, 0.115, 0.012, 0.006, drevo, Vector3(0, 1.436, 0.084))
	TV.cy(g, 0.009, 0.012, 0.018, TV.plast(0x3a2415, 0.4, 0.4), Vector3(0, 1.478, 0.098), Vector3(PI / 2, 0, 0), 14)


func table(x: float, z: float) -> void:
	var g = m.skupina(Vector3(x, 0, z))
	if not m.model_do("wooden_table_02", g, Vector3(1.2, 0.76, 0.8), Vector3.ZERO, true):
		var w := f("oak_veneer_01", Vector2(1, 1))
		m.kvader(1.2, 0.05, 0.8, w, Vector3(0, 0.74, 0), g)
		for sx in [-0.55, 0.55]:
			for sz in [-0.35, 0.35]:
				m.kvader(0.05, 0.72, 0.05, w, Vector3(sx, 0.36, sz), g)
	m.pevny(g)


func kettle(x: float, z: float) -> void:
	# bokom, kolíkmi na šnúru k najbližšej zásuvke
	var k := 1.0
	for q in m.kap["mounts"]:
		if q["wall"] == "back" and q["acc"] == "socket" and absf(q["a"] - x) < 1.0:
			k = signf(float(q["a"]) - x)
	var g = m.skupina(Vector3(x, 0.9, z))
	if not m.model_do("vintage_electric_kettle", g, Vector3(0.25, 0.25, 0.25), Vector3.ZERO, false, -PI / 2 + k * (PI / 2 - 0.35)):
		m.valec(0.07, 0.2, c(0xf0f0f0, 0.35), Vector3(0, 0.1, 0), g)


# --- garáž / hasičská zbrojnica ------------------------------------------------------

func helmets(x: float, y: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	# hasičské prilby: kupola so strechou, štít, reflexný pruh a hrebeň
	var zlta := TV.plast(0xe7c92e, 0.3, 0.7)
	var refl := StandardMaterial3D.new()
	refl.albedo_color = Color(0.85, 0.87, 0.85)
	refl.metallic = 0.6
	refl.roughness = 0.25
	refl.emission_enabled = true
	refl.emission = Color(0.4, 0.42, 0.4)
	refl.emission_energy_multiplier = 0.1
	var stit := StandardMaterial3D.new()
	stit.albedo_color = Color(0.75, 0.6, 0.2, 0.55)
	stit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stit.roughness = 0.05
	for dz in [-0.5, 0.0, 0.5]:
		var g = m.skupina(Vector3(x, y, z + dz), PI / 2 + 0.25)
		TV.lathe(g, [[0.17, -0.01], [0.165, 0.0], [0.14, 0.02], [0.135, 0.09], [0.115, 0.15], [0.07, 0.19], [0.0, 0.2]], zlta, Vector3.ZERO, Vector3.ZERO, 32)
		TV.lathe(g, [[0.142, 0.03], [0.1411, 0.06]], refl, Vector3.ZERO, Vector3.ZERO, 32)
		TV.rb(g, 0.03, 0.03, 0.26, 0.012, zlta, Vector3(0, 0.19, 0)).rotation.x = 0
		var st := TV.lathe(g, [[0.152, -0.06], [0.15, 0.02]], stit, Vector3(0, 0.0, 0.0), Vector3.ZERO, 24)
		st.scale = Vector3(1, 1, 0.5)
		st.position = Vector3(0, 0.01, 0.04)
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Prenosná motorová striekačka: rúrkový rám so sklopnými držadlami, motor, nádrž, čerpadlo s hrdlami.
func pump(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var NAD = preload("res://skripty/nadoby.gd").new(m)
	var g0 = m.skupina(Vector3(x, 0, z), 0.3)
	var g := Node3D.new()
	g.position.y = -0.009      # kolesá stoja na zemi
	g0.add_child(g)
	var cer: Material = NAD.lak(0xb3221c, 0.34)
	var ram := TV.kov(0x2b2d31, 0.42)
	var guma := TV.mat(0x141517, 0.85)
	var chrom := TV.kov(0xdde1e4, 0.14)
	var hlinik := TV.kov(0xa4a8ab, 0.42)
	var liatina := TV.kov(0x55585b, 0.6)
	var mosadz := TV.kov(0xb99148, 0.3)
	# rám: dve sánky, stĺpiky a horné rúry s ohybmi
	for sz in [-0.27, 0.27]:
		NAD.rurka(g, [Vector3(-0.5, 0.13, sz), Vector3(-0.46, 0.05, sz), Vector3(-0.4, 0.028, sz), Vector3(0.4, 0.028, sz), Vector3(0.46, 0.05, sz), Vector3(0.5, 0.13, sz)], 0.019, ram, 12)
		NAD.rurka(g, [Vector3(-0.36, 0.03, sz), Vector3(-0.36, 0.56, sz), Vector3(-0.32, 0.6, sz), Vector3(0.32, 0.6, sz), Vector3(0.36, 0.56, sz), Vector3(0.36, 0.03, sz)], 0.017, ram, 12)
		# štyri držadlá vysunuté dopredu a dozadu, gumené rukoväte
		for sx in [-1, 1]:
			NAD.rurka(g, [Vector3(sx * 0.3, 0.565, sz * 1.09), Vector3(sx * 0.62, 0.565, sz * 1.09)], 0.013, ram, 12)
			TV.lathe(g, [[0.0, -0.075], [0.02, -0.075], [0.019, -0.05], [0.021, 0.0], [0.019, 0.05], [0.021, 0.07], [0.0, 0.076]], guma, Vector3(sx * 0.615, 0.565, sz * 1.09), Vector3(0, 0, PI / 2), 16)
			TV.rb(g, 0.045, 0.05, 0.03, 0.008, ram, Vector3(sx * 0.33, 0.58, sz * 1.045))
	for sx in [-0.36, 0.36]:
		for y in [0.1, 0.56]:
			NAD.rurka(g, [Vector3(sx, y, -0.27), Vector3(sx, y, 0.27)], 0.014, ram, 10)
	TV.rb(g, 0.66, 0.012, 0.46, 0.004, ram, Vector3(-0.02, 0.105, 0))
	# blok motora: kľuková skriňa, rebrovaný valec, hlava so sviečkami
	TV.rb(g, 0.36, 0.15, 0.27, 0.03, liatina, Vector3(-0.14, 0.19, 0))
	for k in 7:
		TV.rb(g, 0.345, 0.008, 0.245, 0.003, hlinik, Vector3(-0.14, 0.275 + k * 0.0165, 0))
	TV.rb(g, 0.3, 0.13, 0.2, 0.01, liatina, Vector3(-0.14, 0.32, 0))
	TV.rb(g, 0.33, 0.05, 0.19, 0.02, hlinik, Vector3(-0.14, 0.41, 0))
	for k in 4:
		var xk := -0.245 + k * 0.07
		TV.cy(g, 0.011, 0.013, 0.035, TV.plast(0xf1efe8, 0.3, 0.5), Vector3(xk, 0.395, 0.107), Vector3(PI / 2 - 0.5, 0, 0), 12)
		NAD.rurka(g, [Vector3(xk, 0.405, 0.125), Vector3(xk + 0.01, 0.44, 0.13), Vector3(-0.02 + k * 0.008, 0.45, 0.1), Vector3(0.04, 0.4, 0.09)], 0.0035, guma, 6)
		TV.cy(g, 0.007, 0.007, 0.006, chrom, Vector3(xk, 0.437, 0), Vector3.ZERO, 6)
	TV.cy(g, 0.03, 0.03, 0.05, guma, Vector3(0.045, 0.385, 0.085), Vector3.ZERO, 18)
	# zotrvačník s ochranným krytom a štartovacou kľukou
	TV.lathe(g, [[0.0, 0.0], [0.13, 0.0], [0.15, 0.012], [0.15, 0.05], [0.1, 0.062], [0.0, 0.062]], cer, Vector3(-0.325, 0.27, 0), Vector3(0, 0, PI / 2), 32)
	for k in 8:
		var u := k * TAU / 8
		TV.rb(g, 0.012, 0.05, 0.004, 0.003, guma, Vector3(-0.3885, 0.27 + cos(u) * 0.085, sin(u) * 0.085)).rotation = Vector3(u, 0, 0)
	TV.cy(g, 0.016, 0.016, 0.05, chrom, Vector3(-0.4, 0.27, 0), Vector3(0, 0, PI / 2), 14)
	# nasávanie: okrúhly filter, karburátor
	TV.cy(g, 0.062, 0.062, 0.055, guma, Vector3(-0.2, 0.36, -0.185), Vector3(PI / 2, 0, 0), 26)
	TV.cy(g, 0.052, 0.052, 0.06, chrom, Vector3(-0.2, 0.36, -0.187), Vector3(PI / 2, 0, 0), 26)
	TV.rb(g, 0.06, 0.07, 0.05, 0.01, hlinik, Vector3(-0.2, 0.36, -0.13))
	# výfuk: ohnuté zvody do tlmiča, zhrdzavené od tepla
	var hr = f("rust_coarse_01", Vector2(1, 1), Color(0.72, 0.62, 0.55), true)
	for k in 3:
		NAD.rurka(g, [Vector3(-0.22 + k * 0.08, 0.3, 0.12), Vector3(-0.22 + k * 0.08, 0.27, 0.165), Vector3(-0.12, 0.215, 0.18)], 0.014, hr, 10)
	TV.lathe(g, [[0.0, -0.13], [0.03, -0.13], [0.045, -0.115], [0.045, 0.115], [0.03, 0.13], [0.0, 0.13]], hr, Vector3(-0.17, 0.2, 0.19), Vector3(0, 0, PI / 2), 22)
	NAD.rurka(g, [Vector3(-0.3, 0.2, 0.19), Vector3(-0.36, 0.2, 0.19), Vector3(-0.42, 0.23, 0.2)], 0.015, hr, 12)
	# palivová nádrž v popruhoch
	TV.lathe(g, [[0.0, -0.2], [0.055, -0.198], [0.088, -0.18], [0.1, -0.15], [0.1, 0.15], [0.088, 0.18], [0.055, 0.198], [0.0, 0.2]], cer, Vector3(-0.1, 0.555, 0), Vector3(0, 0, PI / 2), 34)
	for sx in [-0.21, 0.01]:
		TV.cy(g, 0.1025, 0.1025, 0.022, TV.kov(0x3a3d42, 0.5), Vector3(sx, 0.555, 0), Vector3(0, 0, PI / 2), 34)
	TV.lathe(g, [[0.0, 0.0], [0.026, 0.0], [0.026, 0.008], [0.033, 0.01], [0.033, 0.026], [0.0, 0.03]], chrom, Vector3(-0.1, 0.65, 0), Vector3.ZERO, 20)
	# čerpadlo: špirálová skriňa s prírubou a skrutkami
	TV.lathe(g, [[0.0, -0.075], [0.1, -0.075], [0.15, -0.06], [0.165, -0.03], [0.165, 0.03], [0.15, 0.06], [0.08, 0.085], [0.0, 0.085]], cer, Vector3(0.2, 0.27, 0), Vector3(0, 0, PI / 2 * -1.0), 40)
	for k in 10:
		var u := k * TAU / 10
		TV.cy(g, 0.008, 0.008, 0.012, chrom, Vector3(0.262, 0.27 + cos(u) * 0.128, sin(u) * 0.128), Vector3(0, 0, PI / 2), 6)
	# sacie hrdlo s viečkom na retiazke
	TV.lathe(g, [[0.0, 0.0], [0.058, 0.0], [0.058, 0.05], [0.068, 0.052], [0.068, 0.075], [0.056, 0.078], [0.056, 0.1], [0.0, 0.1]], hlinik, Vector3(0.275, 0.27, 0), Vector3(0, 0, -PI / 2), 28)
	for k in 2:
		TV.rb(g, 0.03, 0.03, 0.02, 0.006, hlinik, Vector3(0.345, 0.27 + (0.072 if k == 0 else -0.072), 0))
	NAD.rurka(g, [Vector3(0.34, 0.2, 0.03), Vector3(0.35, 0.15, 0.06), Vector3(0.33, 0.13, 0.11)], 0.0025, chrom, 6)
	# dva výtlačné hrdlá s ventilmi a ručnými kolieskami
	for s in [-1, 1]:
		var sm := Vector3(0.35, 0.72, s * 0.6).normalized()
		var od := Vector3(0.2, 0.39, s * 0.05)
		var pr := TV.cy(g, 0.034, 0.04, 0.14, hlinik, od + sm * 0.07, Vector3.ZERO, 22)
		pr.basis = Basis(Quaternion(Vector3.UP, sm))
		var sp := TV.lathe(g, [[0.0, 0.0], [0.044, 0.0], [0.044, 0.018], [0.05, 0.02], [0.05, 0.042], [0.038, 0.045], [0.038, 0.052], [0.0, 0.054]], hlinik, od + sm * 0.14, Vector3.ZERO, 24)
		sp.basis = Basis(Quaternion(Vector3.UP, sm))
		var vr := od + sm * 0.075
		var hr2 := Vector3(1, 0.35, 0).normalized()
		var ty := TV.cy(g, 0.007, 0.007, 0.08, chrom, vr + hr2 * 0.055, Vector3.ZERO, 10)
		ty.basis = Basis(Quaternion(Vector3.UP, hr2))
		var tm := TorusMesh.new()
		tm.inner_radius = 0.026
		tm.outer_radius = 0.036
		tm.rings = 22
		tm.ring_segments = 8
		var ko := TV.mi(g, tm, cer, vr + hr2 * 0.095)
		ko.basis = Basis(Quaternion(Vector3.UP, hr2))
		for q in 2:
			var lu := TV.cy(g, 0.004, 0.004, 0.06, cer, vr + hr2 * 0.095, Vector3.ZERO, 6)
			var a1 := hr2.cross(Vector3.BACK).normalized() if q == 0 else Vector3.BACK
			lu.basis = Basis(Quaternion(Vector3.UP, a1))
	# prístrojová doska s dvoma tlakomermi
	var pd := Node3D.new()
	pd.position = Vector3(0.12, 0.52, 0.17)
	pd.rotation = Vector3(-0.35, 0, 0)
	g.add_child(pd)
	TV.rb(pd, 0.19, 0.105, 0.012, 0.01, TV.kov(0x3a3d42, 0.45), Vector3.ZERO)
	for s in [-1, 1]:
		TV.lathe(pd, [[0.0, 0.0], [0.041, 0.0], [0.041, 0.018], [0.036, 0.021], [0.034, 0.014], [0.0, 0.014]], mosadz if s < 0 else chrom, Vector3(s * 0.046, 0, 0.005), Vector3(PI / 2, 0, 0), 28)
		NAD.obrazok(pd, 0.068, 0.068, NAD.kresba(Rect2(0, 768, 256, 256), true, 0.3), Vector3(s * 0.046, 0, 0.0205))
	NAD.rurka(g, [Vector3(0.14, 0.47, 0.16), Vector3(0.17, 0.44, 0.12), Vector3(0.19, 0.4, 0.08)], 0.004, mosadz, 6)
	# štítok výrobcu na nádrži
	TV.napis(g, "PS 12", 0.2, 0.05, Color(0, 0, 0, 0), Color(0.96, 0.94, 0.88), Vector3(-0.1, 0.555, 0.1015), 30)
	NAD._hotovo(g)
	m.pevny(g0)


func hose(a: float, y: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(a, y, -D + 0.02))
	var drz := TV.kov(0xb9bec4, 0.3)
	# nástenný držiak
	TV.rb(g, 0.12, 0.3, 0.02, 0.01, drz, Vector3(0, 0.15, 0.01))
	TV.cy(g, 0.02, 0.02, 0.18, drz, Vector3(0, 0.0, 0.1), Vector3(PI / 2, 0, 0), 10)
	# zvinutá plochá hadica – navinuté vrstvy
	var bl := StandardMaterial3D.new()
	bl.albedo_color = Color(0.88, 0.86, 0.8)
	bl.roughness = 0.85
	if preload("res://skripty/zdroje.gd").ma_sadu("fabric_086"):
		bl = f("fabric_086", Vector2(2, 2), Color(0.9, 0.88, 0.82))
	for k in 7:
		var r := 0.08 + k * 0.022
		var t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r
		tm.outer_radius = r + 0.024
		tm.rings = 32
		t.mesh = tm
		t.material_override = bl
		t.rotation.x = PI / 2
		t.scale = Vector3(1, 3.0, 1)
		t.position = Vector3(0, 0, 0.1)
		g.add_child(t)
	# spojka na konci
	TV.cy(g, 0.045, 0.045, 0.06, TV.kov(0xd8dde2, 0.15), Vector3(0.0, -0.27, 0.1), Vector3.ZERO, 18)
	TV.rb(g, 0.11, 0.015, 0.02, 0.006, TV.kov(0xd8dde2, 0.15), Vector3(0.0, -0.3, 0.1))


# --- pivnica ---------------------------------------------------------------------

## Stropné trámy: tesané drevo so zaoblenými hranami, pomúrnice pri stenách a kované pásy na koncoch.
func beams() -> void:
	var TV = preload("res://skripty/tvary.gd")
	var Zd = preload("res://skripty/zdroje.gd")
	var nt := {"dlazdica": 2.0, "mierka_uv": Vector2(1, 4), "prekryv": 0.0}
	var drevo: Material = Zd.povrch_izby("tram_dub", 3, Color(1.0, 0.95, 0.9), nt)
	var tmave: Material = Zd.povrch_izby("tram_dub", 3, Color(0.8, 0.75, 0.7), nt)
	var zelezo := TV.kov(0x2b2724, 0.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	# pomúrnice – trámy ležiace pozdĺž zadnej a prednej steny, na nich ležia stropné trámy
	for z in [-D + 0.08, 3 - 0.08]:
		var p := MeshInstance3D.new()
		p.mesh = TV.rb_mesh(0.16, 0.14, 2 * W, 0.02)
		p.material_override = tmave
		p.rotation.y = PI / 2
		p.position = Vector3(0, H - 0.07, z)
		m.add_child(p)
	for x in [-3.0, -1.5, 0.0, 1.5, 3.0]:
		var sw := rng.randf_range(0.17, 0.2)
		var sh := rng.randf_range(0.2, 0.23)
		var b := MeshInstance3D.new()
		b.mesh = TV.rb_mesh(sw, sh, 6.0, 0.022)
		b.material_override = drevo
		b.position = Vector3(x + rng.randf_range(-0.03, 0.03), H - sh / 2 - 0.005, 0)
		b.rotation = Vector3(0, rng.randf_range(-0.006, 0.006), rng.randf_range(-0.01, 0.01))
		m.add_child(b)
		# kované pásy s klincami pri oboch koncoch
		for z in [-2.6, 2.6]:
			var zz: float = z + rng.randf_range(-0.08, 0.08)
			TV.bx(m, Vector3(sw + 0.012, 0.006, 0.05), zelezo, Vector3(b.position.x, H - sh - 0.008, zz))
			TV.bx(m, Vector3(0.006, sh * 0.8, 0.05), zelezo, Vector3(b.position.x - sw / 2 - 0.004, H - sh * 0.6, zz))
			TV.bx(m, Vector3(0.006, sh * 0.8, 0.05), zelezo, Vector3(b.position.x + sw / 2 + 0.004, H - sh * 0.6, zz))
			for dx in [-0.05, 0.05]:
				TV.cy(m, 0.008, 0.008, 0.006, zelezo, Vector3(b.position.x + dx, H - sh - 0.012, zz), Vector3.ZERO, 8)


func barrels(x: float, z: float) -> void:
	for d in [[0.0, 0.0], [0.66, 0.0], [0.33, 0.58]]:
		var g = m.skupina(Vector3(x + d[0], 0, z + d[1]), d[0] * 3 + d[1] * 5)
		if not m.model_do("wine_barrel_01", g, Vector3(0.62, 0.86, 0.62)):
			m.valec(0.3, 0.86, c(0x6e4a2a, 0.7), Vector3(0, 0.43, 0), g)
		m.pevny(g)


## Rady fliaš vína v regáli: [výška police, od, do] (od stredu regála).
const FLASE := [[0.964, -0.77, 0.02], [0.538, 0.12, 0.72]]


## Fľaše ležia hrdlom do izby na dvoch drevených lištách, aby sa nekotúľali; niektoré majú vinetu.
func bottles(x: float, _y: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g := Node3D.new()
	g.name = "Flase"
	m.add_child(g)
	var tvar := [[0.0, 0.004], [0.022, 0.0], [0.033, 0.002], [0.036, 0.01], [0.036, 0.19], [0.033, 0.208], [0.022, 0.228], [0.0145, 0.246], [0.0132, 0.29], [0.015, 0.292], [0.015, 0.302], [0.0, 0.302]]
	var skla := []
	for c0 in [0x1d3b22, 0x3a1d14, 0x24361a]:
		var sk := StandardMaterial3D.new()
		sk.albedo_color = Color.hex((c0 << 8) | 0xff)
		sk.roughness = 0.12
		sk.clearcoat_enabled = true
		skla.append(sk)
	var lista = f("weathered_brown_planks", Vector2(0.2, 1.0))
	var n := 0
	for rad in FLASE:
		var pocet := int((rad[2] - rad[1]) / 0.098)
		for dx in [0.065, -0.075]:
			m.kvader(0.03, 0.026, rad[2] - rad[1], lista, Vector3(x + dx, rad[0] + 0.013, z + (rad[1] + rad[2]) / 2.0), g)
		for k in pocet:
			var p := Vector3(x + 0.13, rad[0] + 0.052, z + rad[1] + 0.05 + k * 0.098)
			var natoc := 0.05 * sin(n * 2.3)
			TV.lathe(g, tvar, skla[n % 3], p, Vector3(natoc, 0, PI / 2), 22)
			var os := Basis.from_euler(Vector3(natoc, 0, PI / 2)) * Vector3.UP
			# záklopka na hrdle: vosk alebo hliník
			TV.lathe(g, [[0.0147, 0.0], [0.0149, 0.002], [0.0142, 0.034], [0.0158, 0.036], [0.0158, 0.044], [0.013, 0.0465], [0.0, 0.0465]], TV.plast([0x7a1e1e, 0x2c2c30, 0xa88a3c][n % 3], 0.4, 0.4), p + os * 0.258, Vector3(natoc, 0, PI / 2), 18)
			if n % 4 != 3:
				TV.lathe(g, [[0.0364, 0.0], [0.0364, 0.078]], TV.mat([0xe6dcc0, 0xd9d2bd, 0xe9e2d0][n % 3], 0.9), p + os * 0.075, Vector3(natoc, 0, PI / 2), 22)
			n += 1


func puddle(x: float, z: float, r: float) -> void:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(r * 2.0, r * 1.4)
	mi.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shadery/kaluz.gdshader")
	sm.set_shader_parameter("semienko", x * 3.1 + z)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(mi)
	mi.position = Vector3(x, 0.004, z)
	mi.add_to_group("kaluz")
	# kvapkanie zo stropu – priestorový zvuk z miesta kaluže
	var zv := AudioStreamPlayer3D.new()
	zv.unit_size = 2.0
	zv.volume_db = -16.0
	zv.max_distance = 9.0
	mi.add_child(zv)
	var tm := Timer.new()
	tm.wait_time = randf_range(1.8, 4.5)
	tm.autostart = true
	mi.add_child(tm)
	tm.timeout.connect(func():
		zv.stream = load("res://zvuky/kvapka%d.wav" % (randi() % 3))
		zv.pitch_scale = randf_range(0.9, 1.15)
		zv.play()
		tm.wait_time = randf_range(1.8, 4.5))


## Šachta s ponorným kalovým čerpadlom: rošt, plavákový spínač na kábli, výtlačná hadica hore po stene.
func sump(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var NAD = preload("res://skripty/nadoby.gd").new(m)
	m.kvader(0.7, 0.01, 0.7, c(0x050505), Vector3(x, 0.003, z))
	var g0 = m.skupina(Vector3(x, 0, z))
	var g := Node3D.new()
	g0.add_child(g)
	var ram := TV.kov(0x5a5f66, 0.5)
	for k in 2:
		TV.bx(g, Vector3(0.74, 0.024, 0.035), ram, Vector3(0, 0.014, -0.352 + k * 0.704))
		TV.bx(g, Vector3(0.035, 0.024, 0.74), ram, Vector3(-0.352 + k * 0.704, 0.014, 0))
	# oceľový rošt cez šachtu
	for k in 13:
		TV.bx(g, Vector3(0.008, 0.02, 0.67), ram, Vector3(-0.3 + k * 0.05, 0.014, 0))
	for k in 3:
		TV.bx(g, Vector3(0.67, 0.012, 0.008), ram, Vector3(0, 0.012, -0.2 + k * 0.2))
	var modra: Material = NAD.lak(0x1f5fb8, 0.32)
	var nerez := TV.kov(0xb4babf, 0.24)
	var cierna := TV.plast(0x1b1d20, 0.5, 0.2)
	var p := Vector3(0.04, 0.024, -0.02)
	# telo čerpadla: sitko, nerezový plášť, modrá hlava s rebrami
	TV.lathe(g, [[0.0, 0.0], [0.105, 0.0], [0.115, 0.012], [0.115, 0.06], [0.0, 0.06]], cierna, p, Vector3.ZERO, 30)
	for k in 16:
		var u := k * TAU / 16
		TV.bx(g, Vector3(0.012, 0.034, 0.008), TV.mat(0x050505, 0.95), p + Vector3(cos(u) * 0.1135, 0.034, sin(u) * 0.1135)).rotation.y = -u + PI / 2
	TV.lathe(g, [[0.0, 0.06], [0.1, 0.06], [0.1, 0.21], [0.0, 0.21]], nerez, p, Vector3.ZERO, 34)
	TV.lathe(g, [[0.0, 0.2], [0.112, 0.2], [0.116, 0.21], [0.116, 0.235], [0.105, 0.265], [0.075, 0.285], [0.0, 0.29]], modra, p, Vector3.ZERO, 34)
	for k in 4:
		TV.cy(g, 0.007, 0.007, 0.012, nerez, p + Vector3(cos(k * PI / 2 + 0.4) * 0.085, 0.283, sin(k * PI / 2 + 0.4) * 0.085), Vector3.ZERO, 6)
	NAD.rurka(g, [p + Vector3(-0.07, 0.27, 0), p + Vector3(-0.07, 0.34, 0), p + Vector3(-0.05, 0.365, 0), p + Vector3(0.05, 0.365, 0), p + Vector3(0.07, 0.34, 0), p + Vector3(0.07, 0.27, 0)], 0.012, cierna, 12)
	# výtlačné koleno a hadica k stene a hore
	var had := TV.plast(0x20242a, 0.6, 0.15)
	NAD.rurka(g, [p + Vector3(0.09, 0.16, 0), p + Vector3(0.15, 0.16, 0), p + Vector3(0.175, 0.185, 0), p + Vector3(0.175, 0.25, 0)], 0.022, cierna, 14)
	TV.cy(g, 0.029, 0.029, 0.018, nerez, p + Vector3(0.175, 0.245, 0), Vector3.ZERO, 20)
	var hb := []
	for k in 13:
		var t := k / 12.0
		hb.append(p + Vector3(0.175 + 0.05 * sin(t * PI), 0.25 + 1.75 * t, -0.02 - 0.46 * pow(sin(minf(t * 1.9, 1.0) * PI / 2), 2.0)))
	NAD.rurka(g, hb, 0.019, had, 12)
	# hore hadica prechádza kolenom cez stenu von na dvor
	var hv: Vector3 = hb[-1]
	NAD.rurka(g, [hv, hv + Vector3(0, 0.05, 0), hv + Vector3(0, 0.075, -0.025), hv + Vector3(0, 0.075, -0.06)], 0.024, cierna, 14)
	TV.cy(g, 0.027, 0.027, 0.022, nerez, hv, Vector3.ZERO, 20)
	TV.cy(g, 0.055, 0.055, 0.012, nerez, Vector3(hv.x, hv.y + 0.075, -0.542), Vector3(PI / 2, 0, 0), 26)
	for y in [1.3, 1.8]:
		TV.rb(g, 0.075, 0.024, 0.01, 0.004, nerez, Vector3(p.x + 0.2, y, -0.505))
	# plavákový spínač na kábli
	var kab := [p + Vector3(-0.05, 0.285, 0.06), p + Vector3(-0.09, 0.33, 0.13), p + Vector3(-0.17, 0.25, 0.2), p + Vector3(-0.23, 0.09, 0.22), p + Vector3(-0.24, 0.05, 0.2)]
	NAD.rurka(g, kab, 0.0055, cierna, 8)
	TV.rb(g, 0.075, 0.105, 0.045, 0.018, TV.plast(0xe0701c, 0.4, 0.4), p + Vector3(-0.245, 0.035, 0.15)).rotation = Vector3(PI / 2 - 0.12, 0.35, 0)
	NAD._hotovo(g)


# --- záhrada ----------------------------------------------------------------------

## Stromy za plotom: rovnaké holé stromy a smreky ako v dedine (je december).
func trees() -> void:
	var ded = load("res://skripty/dedina.gd").new()
	ded.name = "Stromy"
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for p in [[-3.4, 7.2, 0], [3.4, 8.2, 0], [-0.9, 10.5, 1], [6.8, 4.4, 1], [-8.0, 3.5, 0], [-7.0, 9.0, 1], [7.5, 9.5, 0], [9.5, 1.0, 0]]:
		var kde := Vector3(p[0], 0, p[1])
		if int(p[2]) == 0:
			ded._listnaty_holy(kde, rng.randf_range(5.0, 6.8), rng)
		else:
			ded._smrek(kde, rng.randf_range(5.5, 7.5), rng.randf_range(1.6, 2.1), rng)
	ded.set_script(null)      # ostanú len hotové siete, dedina tu nebeží
	m.add_child(ded)


## Živý plot zo strihaných tují na pravom okraji záhrady.
func hedge() -> void:
	preload("res://skripty/zelen.gd").plot(m.skupina(Vector3(W + 0.45, 0, 0)), 6.0)
	m.pevne.append(AABB(Vector3(W + 0.1, 0, -3.0), Vector3(0.7, 1.5, 6.0)))


## Prístrešok na auto pri dome: drevené stĺpy vpredu, trámy od steny domu, strecha
## z priesvitného polykarbonátu so žľabom (svetlo z reflektora pod ňou pekne preniká).
func pristresok(hlbka: float) -> void:
	var g = m.skupina(Vector3(0, 0, -D))
	var drevo := Color(0.7, 0.56, 0.44)
	var tmave := Color(0.5, 0.39, 0.31)
	var x0 := -3.4
	var x1 := 3.4
	var zv := D + hlbka     # predná hrana od zadnej steny
	var vys_stena := 2.72
	var vys_vpredu := 2.42
	for x in [x0 + 0.1, 0.0, x1 - 0.1]:
		tram(0.14, vys_vpredu, 0.14, drevo, Vector3(x, vys_vpredu * 0.5, zv), g)
		m.kvader(0.26, 0.06, 0.26, c(0x8d8c88, 0.9), Vector3(x, 0.03, zv), g)
		var vz = tram(0.07, 0.6, 0.07, drevo, Vector3(x, vys_vpredu - 0.25, zv - 0.2), g)
		vz.rotation.x = 0.75
	# väznica vpredu a pri stene
	tram(x1 - x0 + 0.3, 0.18, 0.14, tmave, Vector3(0, vys_vpredu + 0.09, zv), g)
	tram(x1 - x0 + 0.3, 0.14, 0.12, tmave, Vector3(0, vys_stena + 0.07, 0.08), g)
	# krokvy so sklonom od steny dopredu
	var sklon := atan2(vys_stena - vys_vpredu, zv)
	var dl := sqrt(zv * zv + pow(vys_stena - vys_vpredu, 2.0)) + 0.35
	var x := x0
	while x <= x1 + 0.01:
		var k = tram(0.07, 0.14, dl, drevo, Vector3(x, (vys_stena + vys_vpredu) * 0.5 + 0.2, zv * 0.5 + 0.1), g)
		k.rotation.x = sklon
		x += 0.85
	# strecha: priesvitný polykarbonát s rebrami
	var pk := StandardMaterial3D.new()
	pk.albedo_color = Color(0.82, 0.88, 0.92, 0.42)
	pk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pk.roughness = 0.25
	pk.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st = m.kvader(x1 - x0 + 0.5, 0.02, dl + 0.1, pk, Vector3(0, (vys_stena + vys_vpredu) * 0.5 + 0.29, zv * 0.5 + 0.1), g, false)
	st.rotation.x = sklon
	var hlinik := c(0xb8bcc0, 0.35, 0.7)
	x = x0
	while x <= x1 + 0.01:
		var r = m.kvader(0.03, 0.03, dl + 0.1, hlinik, Vector3(x + 0.42, (vys_stena + vys_vpredu) * 0.5 + 0.31, zv * 0.5 + 0.1), g, false)
		r.rotation.x = sklon
		x += 0.85
	# žľab a zvod
	var zlab: MeshInstance3D = m.valec(0.06, x1 - x0 + 0.5, c(0x7c7f82, 0.35, 0.6), Vector3(0, vys_vpredu + 0.12, zv + 0.18), g)
	zlab.rotation.z = PI / 2
	m.valec(0.04, vys_vpredu, c(0x7c7f82, 0.35, 0.6), Vector3(x1 + 0.2, vys_vpredu * 0.5, zv + 0.18), g)
	for xx in [x0 + 0.1, 0.0, x1 - 0.1]:
		m.pevne.append(AABB(Vector3(xx - 0.12, 0, zv - 0.12) + Vector3(0, 0, -D), Vector3(0.24, 2.4, 0.24)))


## Osobné auto (kombi) zaparkované pod prístreškom alebo v dedine; tvar je v skripty/auto.gd.
func auto(x: float, z: float, ry: float, farba := 0x8e1b1b, staticke := true) -> Node3D:
	var g = m.skupina(Vector3(x, 0, z), ry)
	preload("res://skripty/auto.gd").postav(g, farba)
	if staticke:
		_prekazka_auta(g)
	return g


## Prekážka je len karoséria so zrkadlami. Obrys celého uzla by zarátal aj tieň pod autom a svetlá a popri aute
## by sa nedalo prejsť k stene.
func _prekazka_auta(g: Node3D) -> void:
	m.pevne.append(g.global_transform * AABB(Vector3(-0.96, 0, -2.2), Vector3(1.92, 1.45, 4.4)))


## Obecný elektromobil: nabíja sa cez zásuvku v predku (miestnost.elektroauto = kde presne je).
func elektroauto(x: float, z: float, ry: float, staticke := true) -> Node3D:
	var AU = preload("res://skripty/auto.gd")
	var g = m.skupina(Vector3(x, 0, z), ry)
	AU.postav(g, 0xe9eae6, true)
	if staticke:
		_prekazka_auta(g)
	m.elektroauto = g
	return g


## Teleso vytiahnuté z bočného profilu (body v rovine z–y) do šírky v osi x.
func _profil(g: Node3D, body: PackedVector2Array, sirka: float, mt: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := sirka * 0.5
	var tri := Geometry2D.triangulate_polygon(body)
	for sx in [-1.0, 1.0]:
		for i in range(0, tri.size(), 3):
			var a: Vector2 = body[tri[i]]
			var b: Vector2 = body[tri[i + 1]]
			var c2: Vector2 = body[tri[i + 2]]
			var v := [Vector3(sx * hx, a.y, a.x), Vector3(sx * hx, b.y, b.x), Vector3(sx * hx, c2.y, c2.x)]
			var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
			if n.x * sx < 0.0:
				v = [v[0], v[2], v[1]]
			for q in v:
				st.add_vertex(q)
	for i in body.size():
		var a: Vector2 = body[i]
		var b: Vector2 = body[(i + 1) % body.size()]
		var p := [Vector3(-hx, a.y, a.x), Vector3(hx, a.y, a.x), Vector3(hx, b.y, b.x), Vector3(-hx, b.y, b.x)]
		# normála von (od stredu profilu)
		var stred := Vector3(0, 0.9, 0)
		var n: Vector3 = (p[1] - p[0]).cross(p[3] - p[0])
		var poradie := [0, 1, 2, 0, 2, 3] if n.dot((p[0] + p[2]) * 0.5 - stred) > 0.0 else [0, 2, 1, 0, 3, 2]
		for j in poradie:
			st.add_vertex(p[j])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
	mi.material_override = mt
	g.add_child(mi)


func gazebo(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z), 0.2)
	var w = f("weathered_brown_planks", Vector2(1, 2), Color(0.85, 0.72, 0.6))
	var dr := Color(0.74, 0.59, 0.46)
	for sx in [-1.2, 1.2]:
		for sz in [-1.0, 1.0]:
			tram(0.12, 2.3, 0.12, dr, Vector3(sx, 1.15, sz), g)
			# pätka a vzpery
			m.kvader(0.2, 0.08, 0.2, c(0x7a7a78, 0.9), Vector3(sx, 0.04, sz), g)
			var v1 = tram(0.06, 0.45, 0.06, dr, Vector3(sx - sign(sx) * 0.14, 2.1, sz), g)
			v1.rotation.z = sign(sx) * 0.78
			var v2 = tram(0.06, 0.45, 0.06, dr, Vector3(sx, 2.1, sz - sign(sz) * 0.14), g)
			v2.rotation.x = -sign(sz) * 0.78
	tram(2.7, 0.1, 0.12, dr, Vector3(0, 2.32, -1.0), g)
	tram(2.7, 0.1, 0.12, dr, Vector3(0, 2.32, 1.0), g)
	tram(0.12, 0.1, 2.3, dr, Vector3(-1.2, 2.32, 0), g)
	tram(0.12, 0.1, 2.3, dr, Vector3(1.2, 2.32, 0), g)
	var krytina = f("weathered_brown_planks", Vector2(2, 1), Color(0.75, 0.4, 0.33))
	var str1 = m.kvader(2.9, 0.06, 1.45, krytina, Vector3(0, 2.62, 0.56), g)
	str1.rotation.x = 0.45
	var str2 = m.kvader(2.9, 0.06, 1.45, krytina, Vector3(0, 2.62, -0.56), g)
	str2.rotation.x = -0.45
	tram(2.95, 0.1, 0.1, dr, Vector3(0, 2.94, 0), g)
	# štíty
	for sx in [-1.36, 1.36]:
		var st := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(2.2, 0.55, 0.04)
		st.mesh = pm
		st.material_override = w
		st.position = Vector3(sx, 2.64, 0)
		st.rotation.y = PI / 2
		g.add_child(st)
	# podlaha a zábradlie na troch stranách
	m.kvader(2.5, 0.06, 2.1, w, Vector3(0, 0.03, 0), g)
	tram(2.4, 0.06, 0.08, dr, Vector3(0, 0.9, -1.0), g)
	tram(0.08, 0.06, 2.0, dr, Vector3(-1.2, 0.9, 0), g)
	tram(0.08, 0.06, 2.0, dr, Vector3(1.2, 0.9, 0), g)
	var xx := -1.05
	while xx < 1.1:
		tram(0.04, 0.85, 0.04, dr, Vector3(xx, 0.45, -1.0), g)
		xx += 0.15
	var zz := -0.85
	while zz < 0.9:
		tram(0.04, 0.85, 0.04, dr, Vector3(-1.2, 0.45, zz), g)
		tram(0.04, 0.85, 0.04, dr, Vector3(1.2, 0.45, zz), g)
		zz += 0.15
	# okrúhly záhradný stôl uprostred (na ňom stojí kufrík s náradím)
	var NAD = preload("res://skripty/nadoby.gd").new(m)
	var st0 = m.skupina(Vector3(0, 0.06, 0), 0.0, g)
	var ze: Material = NAD.nater(0x3f5a46, 0.45)
	TV.lathe(st0, [[0.0, 0.672], [0.4, 0.672], [0.415, 0.68], [0.415, 0.696], [0.405, 0.704], [0.0, 0.704]], ze, Vector3.ZERO, Vector3.ZERO, 44)
	TV.cy(st0, 0.03, 0.036, 0.64, ze, Vector3(0, 0.35, 0), Vector3.ZERO, 18)
	for q in 3:
		var u := q * TAU / 3 + 0.5
		NAD.rurka(st0, [Vector3(0, 0.2, 0), Vector3(cos(u) * 0.14, 0.12, sin(u) * 0.14), Vector3(cos(u) * 0.3, 0.02, sin(u) * 0.3)], 0.018, ze, 10)
	NAD._hotovo(st0)
	m.pevny(st0)


func lavicka(x: float, z: float, r: float) -> void:
	var g = m.skupina(Vector3(x, 0, z), r)
	if not m.model_do("painted_wooden_bench", g, Vector3(1.4, 0.8, 0.45), Vector3.ZERO, true):
		var w := f("weathered_brown_planks", Vector2(1, 0.3))
		m.kvader(1.2, 0.05, 0.4, w, Vector3(0, 0.45, 0), g)
		m.kvader(1.2, 0.35, 0.04, w, Vector3(0, 0.72, -0.19), g)
	m.pevny(g)


# --- kultúrna sála -------------------------------------------------------------------

func stage(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z))
	var doska = f("weathered_brown_planks", Vector2(4, 0.8), Color(0.62, 0.48, 0.38))
	m.kvader(5, 0.04, 0.9, doska, Vector3(0, 0.38, 0), g)
	m.kvader(5, 0.36, 0.86, f("oak_veneer_01", Vector2(4, 0.5), Color(0.42, 0.3, 0.22)), Vector3(0, 0.18, -0.02), g)
	# predná lišta a mosadzná hrana
	m.kvader(5.02, 0.05, 0.06, c(0xc9a64a, 0.3, 0.6), Vector3(0, 0.4, 0.45), g)
	for i in 10:
		TV.rb(g, 0.46, 0.28, 0.02, 0.01, TV.mat(0x3a281c, 0.55), Vector3(-2.25 + i * 0.5, 0.2, 0.44))
	# schodíky vpravo
	for k in 2:
		m.kvader(0.6, 0.13 * (k + 1), 0.26, doska, Vector3(1.9, 0.065 * (k + 1), 0.58 - k * 0.0 + (1 - k) * 0.24), g)
	_odposluch(g, Vector3(-1.2, 0.4, 0.24))
	_mikrofon(g, Vector3(0.3, 0.4, 0.1))
	m.pevny(g)


## Klinový odposluch na kraji javiska: mriežkou k spevákovi, chrbtom do sály.
func _odposluch(g: Node3D, p: Vector3) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var SP = preload("res://skripty/spotrebice.gd")
	var s := Node3D.new()
	g.add_child(s)
	s.position = p
	s.rotation.y = 0.12
	var cier: Material = TV.plast(0x26282c, 0.6, 0.12)
	# bočný obrys (z, y): zadná stena do sály, šikmé čelo k spevákovi
	var ob := PackedVector2Array([Vector2(-0.19, 0.0), Vector2(0.15, 0.0), Vector2(0.17, 0.02), Vector2(0.17, 0.25), Vector2(0.155, 0.275), Vector2(0.09, 0.285), Vector2(-0.19, 0.045)])
	var telo := MeshInstance3D.new()
	telo.mesh = SP._vytlac(ob, 0.46)
	telo.material_override = cier
	telo.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(0.23, 0, 0))
	s.add_child(telo)
	# mriežka na šikmom čele
	var c := Node3D.new()
	s.add_child(c)
	c.transform = Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0.651, 0.759), Vector3(0, 0.759, -0.651)), Vector3(0, 0.165, -0.05))
	var drot: Material = TV.kov(0x3a3d42, 0.45)
	TV.rb(c, 0.42, 0.33, 0.006, 0.003, TV.mat(0x0b0c0e, 0.8), Vector3(0, 0, 0.004))
	for i in 20:
		TV.bx(c, Vector3(0.002, 0.33, 0.0016), drot, Vector3(-0.2 + i * 0.021, 0, 0.009))
	for i in 16:
		TV.bx(c, Vector3(0.42, 0.002, 0.0016), drot, Vector3(0, -0.158 + i * 0.021, 0.0105))
	# chrbát do sály: držadlo, prípojky a gumené nožičky
	TV.rb(s, 0.17, 0.065, 0.006, 0.01, TV.mat(0x070708, 0.9), Vector3(0, 0.19, 0.1695))
	TV.rb(s, 0.15, 0.02, 0.016, 0.007, TV.plast(0x2a2c30, 0.5, 0.2), Vector3(0, 0.2, 0.176))
	TV.rb(s, 0.09, 0.05, 0.004, 0.003, TV.kov(0x4a4d52, 0.4), Vector3(0.14, 0.08, 0.171))
	for k in 2:
		TV.cy(s, 0.0115, 0.0115, 0.006, TV.mat(0x0b0c0e, 0.7), Vector3(0.12 + k * 0.04, 0.08, 0.174), Vector3(PI / 2, 0, 0), 18)
	for sx in [-0.231, 0.231]:
		for q in [[0.15, 0.255], [0.15, 0.02], [-0.17, 0.03]]:
			TV.rb(s, 0.006, 0.035, 0.035, 0.004, TV.kov(0x5a5d62, 0.4), Vector3(sx, q[1], q[0]))


## Mikrofón na stojane: ťažká noha, zaisťovacia objímka, držiak a hlavica z pletiva; kábel ide po javisku dozadu.
func _mikrofon(g: Node3D, p: Vector3) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var PR = preload("res://skripty/pristroje.gd")
	var cier: Material = TV.kov(0x232529, 0.45)
	TV.lathe(g, [[0.0, 0.0], [0.125, 0.0], [0.128, 0.006], [0.122, 0.014], [0.05, 0.022], [0.018, 0.032], [0.014, 0.05], [0.0, 0.05]], cier, p, Vector3.ZERO, 40)
	TV.cy(g, 0.0095, 0.0095, 0.8, cier, p + Vector3(0, 0.44, 0), Vector3.ZERO, 16)
	TV.cy(g, 0.0062, 0.0062, 0.54, TV.kov(0xb9bdc1, 0.25), p + Vector3(0, 1.05, 0), Vector3.ZERO, 14)
	TV.lathe(g, [[0.0, 0.0], [0.013, 0.0], [0.0165, 0.012], [0.0165, 0.05], [0.012, 0.062], [0.0, 0.062]], TV.plast(0x17181b, 0.6, 0.1), p + Vector3(0, 0.81, 0), Vector3.ZERO, 20)
	var h := Node3D.new()
	g.add_child(h)
	h.position = p + Vector3(0, 1.32, 0)
	h.rotation.x = -0.95
	TV.lathe(h, [[0.0, -0.035], [0.0145, -0.035], [0.017, -0.02], [0.0175, 0.025], [0.0, 0.025]], TV.plast(0x17181b, 0.6, 0.1), Vector3.ZERO, Vector3.ZERO, 20)
	TV.lathe(h, [[0.0, -0.075], [0.0095, -0.075], [0.0105, -0.06], [0.0125, 0.03], [0.0165, 0.075], [0.019, 0.083], [0.0, 0.083]], TV.plast(0x2a2c30, 0.4, 0.3), Vector3.ZERO, Vector3.ZERO, 24)
	TV.lathe(h, [[0.0235, 0.098], [0.0245, 0.101], [0.0245, 0.107], [0.0235, 0.11]], TV.kov(0xc9ccd0, 0.25), Vector3.ZERO, Vector3.ZERO, 26)
	var pletivo: Material = TV.kov(0x8d9297, 0.4)
	TV.lathe(h, [[0.0185, 0.083], [0.0225, 0.093], [0.0238, 0.104], [0.0232, 0.118], [0.0195, 0.13], [0.0125, 0.1385], [0.0, 0.1415]], TV.mat(0x2b2d31, 0.8), Vector3.ZERO, Vector3.ZERO, 26)
	for k in 14:
		var u := TAU * k / 14.0
		var o := Vector3(cos(u), 0, sin(u))
		PR.drot(h, [o * 0.019 + Vector3(0, 0.084, 0), o * 0.0243 + Vector3(0, 0.104, 0), o * 0.0236 + Vector3(0, 0.118, 0), o * 0.0198 + Vector3(0, 0.1305, 0), o * 0.0126 + Vector3(0, 0.139, 0), o * 0.002 + Vector3(0, 0.142, 0)], 0.0005, pletivo, 4)
	var od := h.transform * Vector3(0, -0.075, 0)
	PR.drot(g, [od, od + Vector3(0.0, -0.05, 0.03), p + Vector3(0.03, 1.05, 0.035), p + Vector3(0.014, 0.75, 0.014), p + Vector3(-0.016, 0.45, 0.012), p + Vector3(0.02, 0.18, 0.03), p + Vector3(0.09, 0.03, 0.1), p + Vector3(0.24, 0.006, 0.12), p + Vector3(0.42, 0.006, -0.02), p + Vector3(0.5, 0.006, -0.28)], 0.0032, TV.plast(0x141518, 0.6, 0.1), 7)


## Zamatová opona: dve polovice poskladané do nepravidelných záhybov (látka je jedna vlnitá plocha).
func curtain(x0: float, x1: float) -> void:
	var mt: Material = f("velour_velvet", Vector2(1.2, 1.2), Color.hex(0x9c1f30ff))
	if mt is StandardMaterial3D:
		mt = mt.duplicate()
		mt.vertex_color_use_as_albedo = true
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var stred := (x0 + x1) * 0.5
	var riadky := [0.4, 0.46, 0.7, 1.1, 1.6, 2.1, 2.5, 2.74]
	for pol in 2:
		var od := x0 if pol == 0 else stred - 0.03
		var po := stred + 0.03 if pol == 0 else x1
		var n := int((po - od) / 0.0125)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n + 1:
			var x := lerpf(od, po, float(i) / n)
			var faza := TAU * x / 0.185 + 1.1 * sin(x * 2.3 + pol) + 0.7 * sin(x * 5.9)
			var z := sin(faza) + 0.28 * sin(faza * 2.0 + 0.9)      # ostrejšie hrebene, širšie údolia
			var hlb := 0.8 + 0.2 * sin(x * 3.7 + pol * 2.0)
			for y: float in riadky:
				var dole := clampf((1.6 - y) / 1.2, 0.0, 1.0)      # dolu sa záhyby roztvárajú
				var svetlo := lerpf(0.3, 1.0, clampf(z * 0.45 + 0.55, 0.0, 1.0))
				st.set_color(Color(svetlo, svetlo, svetlo))
				st.set_uv(Vector2(x * 1.6, y))
				st.add_vertex(Vector3(x + 0.012 * dole * sin(faza * 0.5), y + (0.008 * z if y < 0.45 else 0.0), -D + 0.27 + (pol * 0.012) + z * hlb * lerpf(0.042, 0.062, dole)))
		var m2 := riadky.size()
		for i in n:
			for j in m2 - 1:
				var q := i * m2 + j
				for k in [q, q + 1, q + m2, q + 1, q + m2 + 1, q + m2]:
					st.add_index(k)
		st.generate_normals()
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = "Opona"
		mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
		mi.material_override = mt
		m.add_child(mi)
	# zásteny (lambrekýn) so zlatým strapcom
	m.kvader(x1 - x0 + 0.1, 0.3, 0.14, f("velour_velvet", Vector2(3, 0.3), Color.hex(0x5a0f19ff)), Vector3((x0 + x1) / 2, 2.85, -D + 0.33))
	m.kvader(x1 - x0 + 0.1, 0.04, 0.15, c(0xc9a64a, 0.4, 0.5), Vector3((x0 + x1) / 2, 2.69, -D + 0.33))


func rtable(x: float, z: float) -> void:
	var g = m.skupina(Vector3(x, 0, z))
	var v := _obrus(g, 0.5, 0.77, 0.16, 13, int(absf(x * 7.0 + z * 3.0)))
	# stredová noha stola (vidno ju pod obrusom)
	var TV = preload("res://skripty/tvary.gd")
	TV.lathe(g, [[0.0, 0.0], [0.26, 0.0], [0.26, 0.02], [0.05, 0.07], [0.04, 0.5], [0.0, 0.5]], TV.mat(0x3a281c, 0.5), Vector3.ZERO, Vector3.ZERO, 26)
	var dk = preload("res://skripty/dekor.gd").new(m)
	for i in 4:
		var u := i * TAU / 4 + 0.35
		# stolička sedadlom k stolu (dedinská stolička sedí smerom k −Z, preto otočená o PI)
		var st = m.skupina(Vector3(cos(u) * 0.8, 0, sin(u) * 0.8), -u - PI / 2 + PI + randf_range(-0.12, 0.12), g)
		dk._stolicka(st, Color(0.5, 0.33, 0.2))
		preload("res://skripty/postava.gd")._zluc_uzol(st)
		m.pevny(st)   # každá stolička zvlášť, aby sa dalo prejsť pomedzi ne
	m.pevny(v)


## Obrus na okrúhlom stole: hladká doska, zaoblený prehyb cez hranu a riasenie, ktoré dolu hustne.
## Pri spodnom leme sú dva červené pruhy (farba vo vrcholoch).
func _obrus(g: Node3D, r0: float, y0: float, spodok: float, zahybov: int, seed_: int) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 3
	var seg := 208
	# riadky: [polomer, výška, riasenie 0–1, farba]
	var biela := Color(0.97, 0.955, 0.92)
	var cerv := Color(0.66, 0.1, 0.11)
	var riadky := []
	for k in 6:
		riadky.append([r0 * k / 5.6, y0, 0.0, biela])
	for k in 5:
		var u := PI / 2 * (k + 1) / 5.0
		riadky.append([r0 - 0.02 + sin(u) * 0.028, y0 - 0.028 + cos(u) * 0.028, 0.0, biela])
	var dl := y0 - 0.028 - spodok
	for t in [0.06, 0.14, 0.24, 0.36, 0.48, 0.6, 0.7, 0.78, 0.8, 0.8001, 0.822, 0.8221, 0.85, 0.8501, 0.925, 0.9251, 0.96, 1.0]:
		var pruh: bool = (t > 0.80005 and t < 0.82205) or (t > 0.85005 and t < 0.92505)
		riadky.append([r0 + 0.008 + 0.03 * t, y0 - 0.028 - dl * t, pow(t, 0.75), cerv if pruh else biela])
	# nepravidelné záhyby: šírka aj hĺbka sa mierne menia
	var fazy := []
	for k in zahybov:
		fazy.append([rng.randf_range(-0.16, 0.16), rng.randf_range(0.7, 1.2)])
	var vlna := func(u: float) -> float:
		var q: float = u / TAU * zahybov
		var i0 := int(floor(q)) % zahybov
		var i1 := (i0 + 1) % zahybov
		var fr: float = q - floor(q)
		var e := fr * fr * (3.0 - 2.0 * fr)
		var fz: float = lerpf(fazy[i0][0], fazy[i1][0], e)
		var am: float = lerpf(fazy[i0][1], fazy[i1][1], e)
		return (pow(0.5 + 0.5 * cos(TAU * (q + fz)), 1.5) - 0.42) * am
	var body := PackedVector3Array()
	var farby := PackedColorArray()
	var uv := PackedVector2Array()
	for r in riadky:
		for i in seg + 1:
			var u := TAU * (i % seg) / seg
			var w: float = vlna.call(u)
			var rr: float = r[0] + w * 0.075 * r[2]
			var yy: float = r[1] + (0.012 * w * r[2] if r[2] > 0.0 else 0.0)
			body.append(Vector3(cos(u) * rr, yy, sin(u) * rr))
			farby.append(r[3])
			uv.append(Vector2(TAU * i / seg * 0.55, r[0] if r[2] == 0.0 else r0 + (y0 - r[1])))
	var n := PackedVector3Array()
	n.resize(body.size())
	var ind := PackedInt32Array()
	var sirka := seg + 1
	for j in riadky.size() - 1:
		for i in seg:
			var a := j * sirka + i
			for q in [[a, a + 1, a + sirka + 1], [a, a + sirka + 1, a + sirka]]:
				ind.append_array(PackedInt32Array(q))
				var nn: Vector3 = (body[q[2]] - body[q[0]]).cross(body[q[1]] - body[q[0]])
				for h in q:
					n[h] += nn
	# spoločné normály na šve a na zdvojených riadkoch (hrana farby nesmie urobiť zlom)
	for j in riadky.size():
		var s0 := n[j * sirka] + n[j * sirka + seg]
		n[j * sirka] = s0
		n[j * sirka + seg] = s0
	for j in riadky.size() - 1:
		if absf(riadky[j][1] - riadky[j + 1][1]) < 0.0005 and riadky[j][2] > 0.0:
			for i in sirka:
				var s1 := n[j * sirka + i] + n[(j + 1) * sirka + i]
				n[j * sirka + i] = s1
				n[(j + 1) * sirka + i] = s1
	for i in n.size():
		n[i] = n[i].normalized() if n[i].length_squared() > 1e-12 else Vector3.UP
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = body
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = farby
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ind
	var am2: ArrayMesh = preload("res://skripty/polia.gd").z_poli(arr)
	var mt: StandardMaterial3D
	var zak = f("rough_linen", Vector2(1, 1), Color.WHITE)
	if zak is StandardMaterial3D:
		mt = zak.duplicate()
		mt.uv1_triplanar = true
		mt.uv1_scale = Vector3.ONE * 3.2
	else:
		mt = StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.vertex_color_is_srgb = true
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.roughness = 1.0
	mt.backlight_enabled = true
	mt.backlight = Color(0.1, 0.095, 0.085)
	var mi := MeshInstance3D.new()
	mi.mesh = am2
	mi.material_override = mt
	g.add_child(mi)
	return mi


func disco(x: float, y: float, z: float) -> void:
	# zrkadlová guľa z plôšok (každá plôška má vlastnú normálu, aby sa ligotala)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rs := 12
	var ss := 22
	var r := 0.2
	var bod := func(i: int, j: int) -> Vector3:
		var th := PI * i / rs
		var ph := TAU * j / ss
		return Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)) * r
	for i in rs:
		for j in ss:
			var a0: Vector3 = bod.call(i, j)
			var a1: Vector3 = bod.call(i, j + 1)
			var b0: Vector3 = bod.call(i + 1, j)
			var b1: Vector3 = bod.call(i + 1, j + 1)
			var n := (a0 + a1 + b0 + b1).normalized()
			# mierne zmenšená plôška = tmavá škára medzi zrkadielkami
			var ct := (a0 + a1 + b0 + b1) / 4.0
			var q := [a0.lerp(ct, 0.08), a1.lerp(ct, 0.08), b0.lerp(ct, 0.08), b1.lerp(ct, 0.08)]
			for v in [q[0], q[2], q[1], q[1], q[2], q[3]]:
				st.set_normal(n)
				st.add_vertex(v)
	var gula := MeshInstance3D.new()
	gula.mesh = preload("res://skripty/polia.gd").hotovo(st)
	var zm := StandardMaterial3D.new()
	zm.albedo_color = Color(0.85, 0.87, 0.9)
	zm.metallic = 0.75
	zm.roughness = 0.12
	zm.emission_enabled = true
	zm.emission = Color(0.6, 0.62, 0.7)
	zm.emission_energy_multiplier = 0.08
	gula.material_override = zm
	var jadro := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r * 0.97
	sm.height = r * 1.94
	jadro.mesh = sm
	jadro.material_override = c(0x050505, 0.95)
	gula.add_child(jadro)
	gula.name = "Disko"
	m.add_child(gula)
	gula.position = Vector3(x, y, z)
	m.valec(0.005, H - y, c(0x222222), Vector3(x, (H + y) / 2, z))


# --- kúpeľňa -------------------------------------------------------------------------

## Sieť z vrstiev zaoblených obdĺžnikov nad sebou (vaňa, umývadlo): [šírka, hĺbka, polomer rohu, výška, posun x].
func _vrstvy(vr: Array, mt: Material, g: Node3D, uzavri_dno := true) -> MeshInstance3D:
	var seg := 9
	var body := PackedVector3Array()
	var rad := (seg + 1) * 4
	for v in vr:
		var hx: float = v[0] / 2.0
		var hz: float = v[1] / 2.0
		var r: float = minf(v[2], minf(hx, hz))
		for q in 4:
			var cx: float = (hx - r) * (1 if q in [0, 3] else -1)
			var cz: float = (hz - r) * (1 if q in [0, 1] else -1)
			for k in seg + 1:
				var u: float = q * PI / 2 + PI / 2 * k / seg
				body.append(Vector3(cx + cos(u) * r + (v[4] if v.size() > 4 else 0.0), v[3], cz + sin(u) * r))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for p in body:
		st.set_uv(Vector2(p.x + p.y, p.z + p.y))
		st.add_vertex(p)
	for j in vr.size() - 1:
		for i in rad:
			var a := j * rad + i
			var b := j * rad + (i + 1) % rad
			for h in [a, b, b + rad, a, b + rad, a + rad]:
				st.add_index(h)
	if uzavri_dno:
		var posl := (vr.size() - 1) * rad
		st.set_uv(Vector2.ZERO)
		st.add_vertex(Vector3((vr[-1][4] if vr[-1].size() > 4 else 0.0), vr[-1][3], 0))
		var str_ := body.size()
		for i in rad:
			for h in [posl + i, posl + (i + 1) % rad, str_]:
				st.add_index(h)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
	mi.material_override = mt
	g.add_child(mi)
	return mi


func bathtub(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var NAD = preload("res://skripty/nadoby.gd").new(m)
	var g0 = m.skupina(Vector3(x, 0, z))
	var g := Node3D.new()
	g0.add_child(g)
	var sm: Material = TV.plast(0xf6f5f0, 0.15, 0.8)
	var ch := TV.kov(0xdfe3e6, 0.12)
	# smaltovaná vaňa: zužujúci sa plášť, zaoblený okraj a hladké vnútro so šikmým opretím
	_vrstvy([[1.42, 0.5, 0.2, 0.09], [1.5, 0.56, 0.24, 0.13], [1.6, 0.66, 0.28, 0.35], [1.64, 0.7, 0.3, 0.53], [1.69, 0.75, 0.32, 0.555], [1.71, 0.77, 0.33, 0.57], [1.7, 0.76, 0.33, 0.586], [1.66, 0.72, 0.31, 0.592], [1.61, 0.67, 0.28, 0.588], [1.575, 0.635, 0.27, 0.572],
		[1.52, 0.6, 0.26, 0.46, 0.012], [1.43, 0.55, 0.24, 0.3, 0.035], [1.33, 0.5, 0.22, 0.2, 0.06], [1.2, 0.42, 0.19, 0.165, 0.08], [0.6, 0.2, 0.1, 0.158, 0.1]], sm, g)
	# liatinové nôžky
	for sx in [-0.55, 0.55]:
		for sz in [-0.2, 0.2]:
			TV.lathe(g, [[0.0, 0.0], [0.026, 0.0], [0.031, 0.012], [0.027, 0.026], [0.015, 0.042], [0.022, 0.08], [0.036, 0.125], [0.03, 0.15], [0.0, 0.15]], ch, Vector3(sx, 0.0, sz), Vector3.ZERO, 20)
	# odtok, prepad a retiazka so zátkou
	TV.cy(g, 0.032, 0.032, 0.006, ch, Vector3(0.45, 0.166, 0), Vector3.ZERO, 22)
	TV.cy(g, 0.03, 0.03, 0.01, ch, Vector3(0.745, 0.47, 0), Vector3(0, 0, PI / 2 - 0.15), 22)
	NAD.rurka(g, [Vector3(0.735, 0.465, 0.0), Vector3(0.7, 0.35, 0.03), Vector3(0.62, 0.2, 0.05), Vector3(0.5, 0.172, 0.03)], 0.0025, ch, 6)
	# nástenná batéria s kohútikmi, výtokom a ručnou sprchou v držiaku
	var by := 0.8
	TV.cy(g, 0.02, 0.02, 0.2, ch, Vector3(-0.42, by, -0.34), Vector3(0, 0, PI / 2), 18)
	for s in [-1, 1]:
		TV.cy(g, 0.03, 0.03, 0.012, ch, Vector3(-0.42 + s * 0.075, by, -0.372), Vector3(PI / 2, 0, 0), 22)
		TV.cy(g, 0.012, 0.012, 0.05, ch, Vector3(-0.42 + s * 0.075, by, -0.355), Vector3(PI / 2, 0, 0), 12)
		for q in 2:
			TV.cy(g, 0.0075, 0.0075, 0.06, TV.plast(0xf1efe8, 0.25, 0.6), Vector3(-0.42 + s * 0.075, by, -0.305), Vector3(0, 0, q * PI / 2 + 0.4), 10)
		TV.cy(g, 0.01, 0.01, 0.04, ch, Vector3(-0.42 + s * 0.075, by, -0.32), Vector3(PI / 2, 0, 0), 12)
	NAD.rurka(g, [Vector3(-0.42, by, -0.33), Vector3(-0.42, by - 0.005, -0.24), Vector3(-0.42, by - 0.03, -0.19), Vector3(-0.42, by - 0.055, -0.18)], 0.0125, ch, 14)
	NAD.rurka(g, [Vector3(-0.42, by + 0.015, -0.34), Vector3(-0.42, by + 0.07, -0.34)], 0.007, ch, 10)
	NAD.rurka(g, [Vector3(-0.5, by + 0.09, -0.3), Vector3(-0.38, by + 0.1, -0.29), Vector3(-0.3, by + 0.1, -0.28)], 0.012, TV.plast(0xf1efe8, 0.25, 0.6), 14)
	TV.lathe(g, [[0.0, 0.0], [0.034, 0.0], [0.04, 0.01], [0.018, 0.035], [0.0, 0.035]], ch, Vector3(-0.285, by + 0.075, -0.275), Vector3(0.1, 0, 0), 24)
	var hb := []
	for k in 15:
		var t := k / 14.0
		hb.append(Vector3(-0.5 - 0.1 * sin(t * PI), by + 0.09 - 0.42 * sin(t * PI) - 0.09 * t, -0.31 - 0.02 * t).lerp(Vector3(-0.42, by - 0.02, -0.33), pow(t, 4.0)))
	NAD.rurka(g, hb, 0.0065, ch, 8)
	NAD._hotovo(g)
	m.pevny(g0)
	# froté predložka pri vani
	var pr = m.skupina(Vector3(x + 0.1, 0, z + 0.72), 0.06)
	var fr = f("terry_cloth", Vector2(1, 1), Color(0.55, 0.72, 0.78))
	if fr is StandardMaterial3D:
		fr = fr.duplicate()
		fr.uv1_triplanar = true
		fr.uv1_scale = Vector3.ONE * 3.0
	TV.rb(pr, 0.95, 0.55, 0.016, 0.05, fr, Vector3(0, 0.008, 0)).rotation.x = PI / 2


func sink(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z))
	var sm := TV.plast(0xf7f6f2, 0.15, 0.8)
	var vn: StandardMaterial3D = TV.plast(0xe3e8ea, 0.1, 0.8).duplicate()
	vn.cull_mode = BaseMaterial3D.CULL_DISABLED
	# misa so zaoblenými okrajmi
	TV.rb(g, 0.6, 0.16, 0.06, 0.025, sm, Vector3(0, 0.83, 0.195))
	TV.rb(g, 0.6, 0.16, 0.08, 0.025, sm, Vector3(0, 0.83, -0.185))
	TV.rb(g, 0.07, 0.16, 0.45, 0.025, sm, Vector3(0.265, 0.83, 0))
	TV.rb(g, 0.07, 0.16, 0.45, 0.025, sm, Vector3(-0.265, 0.83, 0))
	TV.lathe(g, [[0.0, 0.0], [0.19, 0.0], [0.22, 0.05], [0.235, 0.13]], vn, Vector3(0, 0.77, 0.01), Vector3.ZERO, 32).scale = Vector3(1, 1, 0.72)
	TV.cy(g, 0.022, 0.022, 0.004, TV.kov(0xc3c9ce, 0.2), Vector3(0, 0.773, 0.01))
	# stĺp a batéria
	TV.cy(g, 0.07, 0.09, 0.7, sm, Vector3(0, 0.38, -0.08), Vector3.ZERO, 24)
	TV.cy(g, 0.022, 0.026, 0.12, TV.kov(0xd8dde2, 0.15), Vector3(0, 0.97, -0.17))
	TV.cy(g, 0.011, 0.011, 0.11, TV.kov(0xd8dde2, 0.15), Vector3(0, 1.02, -0.12), Vector3(PI / 2, 0, 0))
	TV.rb(g, 0.016, 0.02, 0.09, 0.006, TV.kov(0xd8dde2, 0.15), Vector3(0, 1.045, -0.2))
	m.pevny(g)


func mirror(a: float, y: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.na_stenu("back", a, y)
	TV.rb(g, 0.6, 0.8, 0.02, 0.012, TV.kov(0xc3c9ce, 0.3), Vector3(0, 0, 0.01))
	var zr := StandardMaterial3D.new()
	zr.albedo_color = Color(0.62, 0.69, 0.73)
	zr.metallic = 0.9
	zr.roughness = 0.06
	# jemný odlesk, aby zrkadlo v tme nebolo čierna diera
	zr.emission_enabled = true
	zr.emission = Color(0.55, 0.6, 0.64)
	zr.emission_energy_multiplier = 0.05
	TV.bx(g, Vector3(0.56, 0.76, 0.004), zr, Vector3(0, 0, 0.022))
	# polička pod zrkadlom
	TV.rb(g, 0.5, 0.015, 0.11, 0.006, TV.plast(0xf2f4f5, 0.1, 0.8), Vector3(0, -0.46, 0.06))
	TV.cy(g, 0.028, 0.026, 0.1, TV.plast(0x6fa8c8, 0.3, 0.4), Vector3(-0.14, -0.4, 0.06))
	TV.cy(g, 0.022, 0.022, 0.13, TV.plast(0xf0e2c0, 0.3, 0.4), Vector3(0.12, -0.39, 0.06))


func washer(x: float, z: float) -> void:
	var g = m.skupina(Vector3(x, 0, z))
	if not m.model_do("pracka", g, Vector3(0.6, 0.85, 0.6)):
		m.kvader(0.6, 0.85, 0.6, c(0xf2f2ef, 0.3), Vector3(0, 0.425, 0), g)
	m.pevny(g)


func towels(a: float, y: float) -> void:
	var g = m.na_stenu("right", a, y)
	if m.model_do("rebrikovy_radiator", g, Vector3(0.55, 1.2, 0.22), Vector3(0, 0.3 - y, 0.11)):
		return
	m.valec(0.012, 0.6, f("metal_009", Vector2(0.2, 0.2), Color(0.9, 0.92, 0.95), true), Vector3(0, 0, 0.06), g).rotation.z = PI / 2
	for d in [[-0.15, Color(0.45, 0.65, 0.85)], [0.15, Color(0.95, 0.9, 0.82)]]:
		m.kvader(0.26, 0.55, 0.03, f("fabric_086", Vector2(0.5, 1), d[1]), Vector3(d[0], -0.27, 0.07), g)


# --- dielňa ------------------------------------------------------------------------

func workbench(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var dl := 2.4
	var g = m.skupina(Vector3(x, 0, z))
	var w = f("weathered_brown_planks", Vector2(2, 0.6), Color(0.9, 0.8, 0.7))
	var st = f("metal_009", Vector2(0.3, 1), Color(0.5, 0.53, 0.56))
	var lak := TV.kov(0x3d6a8f, 0.45)
	m.kvader(dl, 0.06, 0.7, w, Vector3(0, 0.88, 0), g)
	TV.rb(g, dl, 0.04, 0.04, 0.008, TV.mat(0x5a4636, 0.7), Vector3(0, 0.86, 0.355))
	for sx in [-dl / 2 + 0.06, dl / 2 - 0.06]:
		for sz in [-0.3, 0.3]:
			TV.rb(g, 0.05, 0.85, 0.05, 0.008, lak, Vector3(sx, 0.425, sz))
	m.kvader(dl - 0.1, 0.03, 0.6, w, Vector3(0, 0.22, 0), g)
	# zásuvkový kontajner vpravo
	TV.rb(g, 0.5, 0.6, 0.6, 0.015, lak, Vector3(0.75, 0.55, 0))
	for k in 3:
		TV.rb(g, 0.46, 0.17, 0.015, 0.01, TV.kov(0x4a7aa2, 0.4), Vector3(0.75, 0.75 - k * 0.19, 0.305))
		TV.rb(g, 0.16, 0.025, 0.03, 0.008, TV.kov(0xc3c9ce, 0.25), Vector3(0.75, 0.79 - k * 0.19, 0.32))
	_zverak(g, Vector3(-1.0, 0.91, 0.24))
	# nízka zadná lišta – zásuvky nad ponkom musia ostať voľné
	TV.rb(g, dl, 0.12, 0.022, 0.006, f("chipboard_004", Vector2(2, 0.12), Color(0.9, 0.86, 0.8)), Vector3(0, 0.97, -0.34))
	var vyb := [["vrtacka", Vector3(-0.6, 0.91, 0), Vector3(0.3, 0.25, 0.1)], ["multimeter", Vector3(-0.1, 0.91, 0.1), Vector3(0.09, 0.04, 0.17)], ["klieste", Vector3(0.25, 0.91, 0.05), Vector3(0.2, 0.03, 0.08)], ["skrutkovace", Vector3(0.75, 0.91, 0.0), Vector3(0.22, 0.05, 0.18)]]
	for v in vyb:
		var p = m.skupina(v[1], 0.0, g)
		m.model_do(v[0], p, v[2])
	m.pevny(g)


## Dielenský zverák: liatinová pätka s točňou, pevná a posuvná čeľusť, skrutka s kľukou.
func _zverak(g: Node3D, p: Vector3) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var z := Node3D.new()
	g.add_child(z)
	z.position = p
	z.rotation.y = 0.12
	var lak := TV.mat(0x2b4f74, 0.5)
	lak.metallic = 0.35
	var ocel := TV.kov(0xb9bec4, 0.3)
	var x90 := Vector3(PI / 2, 0, 0)
	# pätka so skrutkami do ponku a otočná točňa
	TV.rb(z, 0.15, 0.016, 0.15, 0.006, lak, Vector3(0, 0.008, 0))
	for sx in [-0.058, 0.058]:
		for sz in [-0.058, 0.058]:
			TV.cy(z, 0.009, 0.009, 0.01, ocel, Vector3(sx, 0.02, sz), Vector3.ZERO, 6)
	TV.lathe(z, [[0.0, 0.016], [0.058, 0.016], [0.058, 0.026], [0.05, 0.034], [0.036, 0.05], [0.0, 0.05]], lak, Vector3.ZERO, Vector3.ZERO, 32)
	# telo s pevnou čeľusťou a nákovkou
	TV.rb(z, 0.075, 0.05, 0.17, 0.012, lak, Vector3(0, 0.07, -0.02))
	TV.rb(z, 0.13, 0.05, 0.045, 0.01, lak, Vector3(0, 0.112, 0.0))
	TV.rb(z, 0.06, 0.03, 0.075, 0.006, lak, Vector3(0, 0.1, -0.075))
	TV.rb(z, 0.05, 0.006, 0.05, 0.002, ocel, Vector3(0, 0.117, -0.08))
	# posuvná čeľusť na hranole
	TV.rb(z, 0.05, 0.036, 0.13, 0.005, ocel, Vector3(0, 0.068, 0.1))
	TV.rb(z, 0.07, 0.058, 0.05, 0.012, lak, Vector3(0, 0.072, 0.135))
	TV.rb(z, 0.13, 0.05, 0.036, 0.01, lak, Vector3(0, 0.112, 0.124))
	# kalené vložky čeľustí
	for q in [0.0255, 0.1035]:
		TV.rb(z, 0.128, 0.028, 0.007, 0.0015, ocel, Vector3(0, 0.122, q))
	# skrutka a kľuka s guľkami
	TV.cy(z, 0.013, 0.013, 0.05, ocel, Vector3(0, 0.068, 0.18), x90, 18)
	TV.lathe(z, [[0.0, 0.0], [0.017, 0.0], [0.02, 0.004], [0.02, 0.022], [0.015, 0.028], [0.0, 0.028]], ocel, Vector3(0, 0.068, 0.2), x90, 24)
	var kl := Vector3(0, 0, PI / 2 - 0.5)
	TV.cy(z, 0.0055, 0.0055, 0.17, ocel, Vector3(0.01, 0.062, 0.214), kl, 12)
	for k in [-1.0, 1.0]:
		var q: Vector3 = Vector3(0.01, 0.062, 0.214) + Vector3(-sin(kl.z), cos(kl.z), 0) * 0.085 * k
		TV.lathe(z, [[0.0, -0.01], [0.007, -0.0075], [0.01, 0.0], [0.007, 0.0075], [0.0, 0.01]], ocel, q, Vector3.ZERO, 14)


func pegboard(a: float, y: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.na_stenu("back", a, y)
	m.kvader(1.0, 0.7, 0.015, f("chipboard_004", Vector2(1, 0.7), Color(0.94, 0.9, 0.85)), Vector3(0, 0, 0.008), g)
	# dierky perforovanej dosky
	var di := TV.mat(0x2a221a, 0.9)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var dm := CylinderMesh.new()
	dm.top_radius = 0.006
	dm.bottom_radius = 0.006
	dm.height = 0.002
	dm.radial_segments = 8
	mm.mesh = dm
	mm.instance_count = 19 * 13
	var i := 0
	for ix in 19:
		for iy in 13:
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.45 + ix * 0.05, -0.3 + iy * 0.05, 0.016)))
			i += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = di
	g.add_child(mmi)
	var N = preload("res://skripty/naradie.gd")
	N.kladivo(g, Vector3(-0.37, 0.23, 0.036))
	N.klieste(g, Vector3(-0.2, 0.17, 0.036))
	for q in [[-0.04, 0xf1d220, 0.1, false], [0.04, 0x2f6fd0, 0.09, true], [0.12, 0xc8302a, 0.075, false]]:
		N.skrutkovac(g, Vector3(q[0], 0.2, 0.036), q[1], q[2], q[3])
	for kl in 5:
		N.kluc(g, Vector3(0.22 + kl * 0.052 - kl * kl * 0.0025, 0.235 - (0.21 - kl * 0.021) * 0.42, 0.036), 0.21 - kl * 0.021)
	N.vodovaha(g, Vector3(-0.22, -0.2, 0.034))
	N.paska(g, Vector3(0.14, -0.2, 0.036), 0x1d1f22)
	N.paska(g, Vector3(0.24, -0.2, 0.036), 0x2f6fd0)
	N.paska(g, Vector3(0.34, -0.2, 0.036), 0x3f8f3a)
	TV.zluc(g)


func tires(x: float, z: float) -> void:
	for k in 3:
		var g = m.skupina(Vector3(x + (k % 2) * 0.03, 0.1 + k * 0.2, z - (0.02 if k == 1 else 0.0)), k * 1.3)
		if not m.model_do("old_tyre", g, Vector3(0.72, 0.2, 0.72), Vector3(0, -0.1, 0), true):
			var t := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.16
			tm.outer_radius = 0.36
			t.mesh = tm
			t.material_override = c(0x18191b, 0.85)
			g.add_child(t)
	var gg = m.skupina(Vector3(x, 0, z))
	m.kvader(0.72, 0.6, 0.72, StandardMaterial3D.new(), Vector3(0, 0.3, 0), gg).visible = false
	m.pevny(gg)


# --- škola ------------------------------------------------------------------------

func lockers(x0: float, x1: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var n := int(round((x1 - x0) / 0.4))
	var chrom := TV.kov(0xd8dde2, 0.2)
	var tmava := TV.mat(0x1d2024, 0.6)
	for k in n:
		var x := x0 + 0.2 + k * 0.4
		var farba := Color(0.25, 0.44, 0.62) if k % 2 == 0 else Color(0.31, 0.5, 0.69)
		var lak := StandardMaterial3D.new()
		lak.albedo_color = farba
		lak.metallic = 0.35
		lak.roughness = 0.38
		lak.clearcoat_enabled = true
		lak.clearcoat = 0.3
		var g = m.skupina(Vector3(x, 0, -D + 0.23))
		# korpus na sokli a dvierka s mierne zaoblenými hranami
		TV.rb(g, 0.38, 1.72, 0.45, 0.01, lak, Vector3(0, 0.94, 0))
		TV.bx(g, Vector3(0.36, 0.08, 0.42), tmava, Vector3(0, 0.04, -0.01))
		TV.rb(g, 0.34, 1.62, 0.02, 0.012, lak, Vector3(0, 0.95, 0.232))
		# vetracie štrbiny hore a dole
		for yy in [1.5, 1.54, 1.58, 1.62, 0.3, 0.34, 0.38]:
			TV.rb(g, 0.2, 0.014, 0.006, 0.004, tmava, Vector3(0, yy, 0.244))
		# menovka, rukoväť a zámok
		TV.rb(g, 0.13, 0.06, 0.004, 0.004, chrom, Vector3(0, 1.35, 0.243))
		TV.papier(g, 0.119, 0.05, Rect2(540 + k % 2 * 132, 640 + (k / 2) % 2 * 60, 128, 54), Vector3(0, 1.35, 0.2458))
		TV.rb(g, 0.03, 0.13, 0.03, 0.01, chrom, Vector3(0.12, 1.0, 0.255))
		TV.cy(g, 0.012, 0.012, 0.012, chrom, Vector3(0.12, 0.9, 0.247), Vector3(PI / 2, 0, 0), 14)
		TV.bx(g, Vector3(0.003, 0.012, 0.004), tmava, Vector3(0.12, 0.9, 0.254))
		# pánty
		for yy in [0.4, 1.5]:
			TV.cy(g, 0.008, 0.008, 0.07, chrom, Vector3(-0.17, yy, 0.24))
		m.pevny(g)


func notice(a: float, y: float) -> void:
	var g = m.na_stenu("back", a, y)
	m.kvader(1.1, 0.75, 0.02, f("cork_004", Vector2(1, 0.7)), Vector3(0, 0, 0.01), g)
	var TV = preload("res://skripty/tvary.gd")
	var ram := Color(0.62, 0.47, 0.34)
	for s in [-1.0, 1.0]:
		tram(1.16, 0.035, 0.03, ram, Vector3(0, s * 0.375, 0.015), g)
		tram(0.035, 0.75, 0.03, ram, Vector3(s * 0.56, 0, 0.015), g)
	# rozvrh, jedálny lístok, pozvánky a oznamy na pripináčikoch, každý trochu inak nakrivo
	var kde := [[0, -0.39, 0.16, 0.04], [1, -0.13, 0.17, -0.02], [2, 0.13, 0.155, 0.03], [3, 0.39, 0.16, -0.05], [4, -0.37, -0.17, -0.03], [5, -0.11, -0.175, 0.045], [7, 0.36, -0.17, 0.02]]
	for q in kde:
		var p := Vector3(q[1], q[2], 0.0215 + 0.0008 * q[0])
		TV.papier(g, 0.224, 0.28, Rect2((q[0] % 4) * 256, (q[0] / 4) * 320, 256, 320), p, q[3])
		TV.cy(g, 0.007, 0.007, 0.006, TV.plast([0xd23b30, 0x2f74c8, 0xe0b020][q[0] % 3], 0.35, 0.6), p + Vector3(0, 0.125, 0.004), Vector3(PI / 2, 0, 0), 12)


# --- stajňa ------------------------------------------------------------------------

## Balík slamy: hranatý, ale nerovný; povrch zo stebiel (tisíce tenkých pásikov) a motúzy zarezané do slamy.
func hay(x: float, z: float, st: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 100 + z * 10)
	var koren = m.skupina(Vector3(x, 0, z))
	for k in int(st):
		m.pevny(balik(koren, Vector3(0, k * 0.46, 0), rng.randf_range(-0.1, 0.1), rng.randi() % 1000))


## Jeden balík na danom mieste v rodičovskom uzle.
func balik(rodic: Node3D, p: Vector3, ry: float, seed_: int) -> Node3D:
	var NAD = preload("res://skripty/nadoby.gd").new(m)
	var TV = preload("res://skripty/tvary.gd")
	if _slama_povrch == null:
		var sl = f("withered_grass", Vector2(1, 1), Color(0.9, 0.78, 0.54))
		if sl is StandardMaterial3D:
			sl = sl.duplicate()
			sl.uv1_triplanar = true
			sl.uv1_scale = Vector3(2.6, 2.6, 2.6)
			sl.roughness = 1.0
			sl.metallic_specular = 0.2
		_slama_povrch = sl
	var spag := TV.mat(0x5f3a1c, 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var g = m.skupina(p, ry, rodic)
	var mi := MeshInstance3D.new()
	mi.mesh = _balik_siet(seed_)
	mi.material_override = _slama_povrch
	g.add_child(mi)
	_stebla_balika(g, rng)
	var mot := Node3D.new()
	g.add_child(mot)
	for sx in [-0.25, 0.25]:
		NAD.rurka(mot, [Vector3(sx, 0.018, 0.225), Vector3(sx, 0.415, 0.232), Vector3(sx, 0.44, 0.205), Vector3(sx, 0.442, -0.205), Vector3(sx, 0.415, -0.232), Vector3(sx, 0.018, -0.225)], 0.0055, spag, 7)
		# uzol
		TV.lathe(mot, [[0.0, -0.014], [0.011, -0.006], [0.011, 0.006], [0.0, 0.014]], spag, Vector3(sx, 0.448, 0.06), Vector3(0, 0, PI / 2), 8)
	NAD._hotovo(mot)
	return g


static var _slama_povrch: Material = null
static var _baliky := {}


## Teleso balíka 1,0 × 0,45 × 0,5 m so zvlneným povrchom, priehlbinami pod motúzmi a mäkkými hranami.
func _balik_siet(seed_: int) -> ArrayMesh:
	var var_ := seed_ % 3
	if _baliky.has(var_):
		return _baliky[var_]
	var fn := FastNoiseLite.new()
	fn.seed = 11 + var_
	fn.frequency = 5.0
	fn.fractal_octaves = 3
	var v := Vector3(1.0, 0.45, 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var posun := func(p: Vector3) -> Vector3:
		# zaoblenie hrán: bod sa pritiahne k zmenšenému jadru
		var r := 0.035
		var h := v * 0.5
		var j := Vector3(clampf(p.x, -h.x + r, h.x - r), clampf(p.y, -h.y + r, h.y - r), clampf(p.z, -h.z + r, h.z - r))
		var d := p - j
		var n := d.normalized() if d.length() > 1e-5 else Vector3.UP
		var q := j + n * r
		var hr := fn.get_noise_3dv(q * 3.0) * 0.022
		# zárezy pod motúzmi
		for sx in [-0.25, 0.25]:
			hr -= 0.016 * exp(-pow((q.x - sx) / 0.028, 2.0)) * (1.0 if absf(q.x) < 0.45 else 0.0)
		q += n * hr
		q.y = maxf(q.y, -h.y + 0.002)
		return q + Vector3(0, h.y, 0)
	for os in 3:
		var a1 := (os + 1) % 3
		var a2 := (os + 2) % 3
		var n1 := int(ceil(v[a1] / 0.028))
		var n2 := int(ceil(v[a2] / 0.028))
		for s in [-1, 1]:
			for i in n1:
				for j in n2:
					var r4 := []
					for q in [[0, 0], [1, 0], [1, 1], [0, 1]]:
						var p := Vector3.ZERO
						p[os] = s * v[os] / 2
						p[a1] = (float(i + q[0]) / n1 - 0.5) * v[a1]
						p[a2] = (float(j + q[1]) / n2 - 0.5) * v[a2]
						r4.append(posun.call(p))
					for h in ([0, 2, 1, 0, 3, 2] if s > 0 else [0, 1, 2, 0, 2, 3]):
						st.add_vertex(r4[h])
	st.index()
	st.generate_normals()
	_baliky[var_] = preload("res://skripty/polia.gd").hotovo(st, true)
	return _baliky[var_]


static var _steblo_siet: ArrayMesh


## Tenké steblo (dva trojuholníky) – kreslí sa hromadne cez MultiMesh.
static func _steblo() -> ArrayMesh:
	if _steblo_siet == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(-0.0016, 0, -0.5), Vector3(0.0016, 0, -0.5), Vector3(0.0012, 0, 0.5), Vector3(-0.0016, 0, -0.5), Vector3(0.0012, 0, 0.5), Vector3(-0.0012, 0, 0.5)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x * 100.0, v.z))
			st.add_vertex(v)
		_steblo_siet = preload("res://skripty/polia.gd").hotovo(st, true)
	return _steblo_siet


static var _slama_m: StandardMaterial3D


static func _slama_mat() -> StandardMaterial3D:
	if _slama_m == null:
		_slama_m = StandardMaterial3D.new()
		_slama_m.vertex_color_use_as_albedo = true
		_slama_m.vertex_color_is_srgb = true
		_slama_m.roughness = 0.8
		_slama_m.metallic_specular = 0.3
		_slama_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _slama_m


static func _farba_stebla(rng: RandomNumberGenerator) -> Color:
	return Color(0.62, 0.47, 0.22).lerp(Color(0.95, 0.82, 0.5), rng.randf()) * rng.randf_range(0.75, 1.05)


func _stebla_balika(g: Node3D, rng: RandomNumberGenerator) -> void:
	var n := 1500 if m.kvalita >= 1 else 500
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _steblo()
	mm.instance_count = n
	var h := Vector3(0.5, 0.225, 0.25)
	for i in n:
		# náhodná stena podľa plochy: vrch, boky, čelá
		var q := rng.randf()
		var os := 1 if q < 0.36 else (2 if q < 0.8 else 0)
		var s := 1.0 if (os == 1 or rng.randf() < 0.5) else -1.0
		var p := Vector3(rng.randf_range(-h.x, h.x), rng.randf_range(-h.y, h.y), rng.randf_range(-h.z, h.z)) * 0.97
		p[os] = s * (h[os] + rng.randf_range(-0.004, 0.012))
		var nor := Vector3.ZERO
		nor[os] = s
		# steblo leží v ploche (väčšinou pozdĺž balíka), každé desiate trčí von
		var smer := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.6), rng.randf_range(-1, 1))
		smer[os] = rng.randf_range(0.25, 0.9) * s if rng.randf() < 0.12 else rng.randf_range(-0.08, 0.14) * s
		smer = smer.normalized()
		var x := nor.cross(smer).normalized()
		if x.length() < 0.5:
			x = Vector3.RIGHT
		var y := smer.cross(x).normalized()
		var dl := rng.randf_range(0.05, 0.19)
		mm.set_instance_transform(i, Transform3D(Basis(x * rng.randf_range(0.8, 1.7), y, smer * dl), p + Vector3(0, h.y, 0)))
		mm.set_instance_color(i, _farba_stebla(rng))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _slama_mat()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 9.0
	g.add_child(mmi)


## Rozsypaná slama na zemi maštale: hustejšie chumáče pri stenách a balíkoch, riedko v strede.
func slama_na_zemi() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var n := 5200 if m.kvalita >= 1 else 1600
	var fn := FastNoiseLite.new()
	fn.seed = 4
	fn.frequency = 0.55
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _steblo()
	mm.instance_count = n
	var i := 0
	var pokusy := 0
	while i < n and pokusy < n * 12:
		pokusy += 1
		var p := Vector3(rng.randf_range(-W + 0.05, W - 0.05), 0, rng.randf_range(-D + 0.05, D - 0.05))
		var kraj := minf(W - absf(p.x), D - absf(p.z))
		var hust := 0.22 + 0.6 * clampf(1.0 - kraj / 0.9, 0.0, 1.0) + 0.75 * maxf(0.0, fn.get_noise_2d(p.x, p.z))
		if rng.randf() > hust:
			continue
		var u := rng.randf() * TAU
		var sk := rng.randf_range(-0.1, 0.1)
		var smer := Vector3(cos(u) * cos(sk), sin(sk), sin(u) * cos(sk))
		var x := Vector3.UP.cross(smer).normalized()
		var y := smer.cross(x).normalized()
		var dl := rng.randf_range(0.05, 0.22)
		p.y = 0.004 + absf(sin(sk)) * dl * 0.5 + rng.randf() * 0.006
		mm.set_instance_transform(i, Transform3D(Basis(x * rng.randf_range(0.8, 1.6), y, smer * dl), p))
		mm.set_instance_color(i, _farba_stebla(rng) * 0.9)
		i += 1
	mm.visible_instance_count = i
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _slama_mat()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(mmi)


func trough(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var NAD = preload("res://skripty/nadoby.gd").new(m)
	var g = m.skupina(Vector3(x, 0, z), PI / 2)
	# pozinkované koryto: šedý matný plech (nie zrkadlo), smerom hore sa rozširuje, okraj je zarolovaný
	var gm: StandardMaterial3D = f("metal_009", Vector2(2.5, 2.5), Color(0.6, 0.63, 0.65), true).duplicate()
	gm.metallic = 0.25
	gm.metallic_texture = null
	gm.roughness = 0.55
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	TV.misa(g, [[1.8, 0.5, 0.06, 0.52], [1.795, 0.495, 0.06, 0.51], [1.76, 0.45, 0.06, 0.3], [1.72, 0.41, 0.07, 0.15], [1.66, 0.35, 0.09, 0.115], [1.5, 0.2, 0.08, 0.105]], gm, Vector3.ZERO)
	var ob := []
	for s in [[0.84, 0.19, 0.0], [-0.84, 0.19, 0.5], [-0.84, -0.19, 1.0], [0.84, -0.19, 1.5]]:
		for k in 5:
			var u: float = PI * (float(s[2]) + k / 8.0)
			ob.append(Vector3(s[0] + cos(u) * 0.06, 0.522, s[1] + sin(u) * 0.06))
	ob.append(ob[0])
	NAD.rurka(g, ob, 0.013, gm, 12)
	# výstužné prelisy po bokoch a nohy
	for sx in [-0.6, -0.2, 0.2, 0.6]:
		for sz in [-1.0, 1.0]:
			NAD.rurka(g, [Vector3(sx, 0.5, sz * 0.243), Vector3(sx, 0.3, sz * 0.223), Vector3(sx, 0.17, sz * 0.205)], 0.0075, gm, 8)
	var noha: Material = TV.kov(0x6a6f74, 0.55)
	for sx in [-0.68, 0.68]:
		TV.rb(g, 0.05, 0.03, 0.46, 0.006, noha, Vector3(sx, 0.105, 0))
		for sz in [-0.2, 0.2]:
			TV.rb(g, 0.045, 0.1, 0.03, 0.006, noha, Vector3(sx, 0.05, sz))
	# voda
	var voda := StandardMaterial3D.new()
	voda.albedo_color = Color(0.1, 0.13, 0.11, 0.72)
	voda.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	voda.roughness = 0.03
	voda.metallic_specular = 0.6
	var v = TV.rb(g, 1.77, 0.004, 0.462, 0.002, voda, Vector3(0, 0.42, 0))
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# plavákový ventil na konci: prívod cez okraj, rameno a plavák
	var kov: Material = TV.kov(0xb9bec4, 0.3)
	NAD.rurka(g, [Vector3(0.79, 0.02, -0.285), Vector3(0.79, 0.58, -0.285), Vector3(0.79, 0.6, -0.265), Vector3(0.79, 0.6, -0.17), Vector3(0.79, 0.58, -0.155), Vector3(0.79, 0.5, -0.155)], 0.0125, kov, 14)
	TV.cy(g, 0.02, 0.02, 0.05, TV.kov(0xb98a3e, 0.35), Vector3(0.79, 0.495, -0.155), Vector3.ZERO, 6)
	NAD.rurka(g, [Vector3(0.79, 0.49, -0.155), Vector3(0.7, 0.475, -0.155), Vector3(0.62, 0.45, -0.155)], 0.004, TV.kov(0xb98a3e, 0.35), 8)
	var pl := MeshInstance3D.new()
	var ps := SphereMesh.new()
	ps.radius = 0.048
	ps.height = 0.096
	pl.mesh = ps
	pl.material_override = TV.plast(0xd8553f, 0.45, 0.3)
	pl.position = Vector3(0.58, 0.432, -0.155)
	g.add_child(pl)
	m.pevny(g)


# --- škôlka ------------------------------------------------------------------------

func ktable(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z))
	var farby := [0xf2c24a, 0x5fb3a6, 0xe8705f, 0x7a8fe0]
	var fi := int(abs(x * 10)) % 3
	var buk = f("oak_veneer_01", Vector2(0.2, 0.5), Color(1, 0.95, 0.85))
	doska(g, 1.1, 0.035, 0.7, 0.1, TV.plast(0xf3efe6, 0.4, 0.4), Vector3(0, 0.5, 0))
	doska(g, 1.08, 0.008, 0.68, 0.1, TV.plast(farby[fi], 0.4, 0.5), Vector3(0, 0.52, 0))
	for sx in [-0.46, 0.46]:
		for sz in [-0.26, 0.26]:
			TV.cy(g, 0.025, 0.03, 0.5, buk, Vector3(sx, 0.25, sz), Vector3.ZERO, 12)
	# detské stoličky okolo
	var poz := [[-0.3, 0.55, 0.0], [0.3, 0.55, 0.0], [-0.3, -0.55, PI], [0.3, -0.55, PI]]
	for k in poz.size():
		var st = m.skupina(Vector3(poz[k][0], 0, poz[k][1]), poz[k][2], g)
		var fs := TV.plast(farby[(fi + k + 1) % 4], 0.4, 0.4)
		doska(st, 0.3, 0.025, 0.28, 0.05, fs, Vector3(0, 0.3, 0))
		TV.rb(st, 0.3, 0.2, 0.025, 0.05, fs, Vector3(0, 0.46, 0.13))
		for sx in [-0.12, 0.12]:
			for sz in [-0.11, 0.11]:
				TV.cy(st, 0.014, 0.016, 0.3, buk, Vector3(sx, 0.15, sz), Vector3.ZERO, 8)
	# výkres a pastelky na stole
	doska(g, 0.3, 0.002, 0.21, 0.004, TV.mat(0xfbfaf5, 0.8), Vector3(0.15, 0.526, 0.05))
	for k in 5:
		TV.cy(g, 0.005, 0.005, 0.12, TV.plast([0xe23a2a, 0x2f6fd0, 0x2a9b4a, 0xf1c24a, 0x8a4ab8][k], 0.4, 0.2), Vector3(-0.25 + k * 0.02, 0.531, -0.12), Vector3(PI / 2, 0, 0.3 + k * 0.1), 6)
	m.pevny(g)


func rug(x: float, z: float, w: float, d: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z))
	var mi = doska(g, w, 0.012, d, 0.12, f("carpet_016", Vector2(w / 1.5, d / 1.5), Color(0.85, 0.75, 0.95)), Vector3(0, 0.006, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var o = doska(g, w + 0.08, 0.008, d + 0.08, 0.16, TV.mat(0x5fb3a6, 0.95), Vector3(0, 0.004, 0))
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func toyshelf(x: float, z: float, r: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z), r)
	var w = f("oak_veneer_01", Vector2(1, 0.4), Color(0.95, 0.9, 0.8))
	for yy in [0.02, 0.5, 0.98]:
		TV.rb(g, 1.4, 0.04, 0.4, 0.015, w, Vector3(0, yy, 0))
	for sx in [-0.68, 0.0, 0.68]:
		TV.rb(g, 0.04, 1.0, 0.4, 0.015, w, Vector3(sx, 0.5, 0))
	TV.bx(g, Vector3(1.4, 1.0, 0.01), TV.mat(0xe9e4d8, 0.8), Vector3(0, 0.5, -0.195))
	var farby := [0xe8705f, 0x5fb3a6, 0xf1c24a, 0x7a8fe0, 0x8ac06a]
	var gula := func(rr: float, mt: Material, pos: Vector3):
		var b := MeshInstance3D.new()
		var bs := SphereMesh.new()
		bs.radius = rr
		bs.height = rr * 2
		b.mesh = bs
		b.material_override = mt
		b.position = pos
		g.add_child(b)
	# kocky s písmenami
	var pis := ["A", "B", "C"]
	for i in 3:
		var kk: MeshInstance3D = TV.rb(g, 0.11, 0.11, 0.11, 0.012, TV.plast(farby[i], 0.4, 0.3), Vector3(-0.56 + i * 0.12, 0.095, 0.05))
		kk.rotation.y = 0.15 * i
		TV.napis(kk, pis[i], 0.08, 0.08, Color(0, 0, 0, 0), Color.WHITE, Vector3(0, 0, 0.056), 40)
	TV.rb(g, 0.11, 0.11, 0.11, 0.012, TV.plast(farby[3], 0.4, 0.3), Vector3(-0.5, 0.205, 0.04))
	# lopta
	gula.call(0.13, TV.plast(0xe23a2a, 0.35, 0.6), Vector3(-0.2, 0.17, 0.02))
	# skladacie krúžky na tyčke
	TV.cy(g, 0.07, 0.08, 0.02, TV.plast(0xf3efe6, 0.4, 0.3), Vector3(0.32, 0.05, 0), Vector3.ZERO, 20)
	TV.cy(g, 0.012, 0.012, 0.22, TV.plast(0xf3efe6, 0.4, 0.3), Vector3(0.32, 0.15, 0), Vector3.ZERO, 8)
	for k in 4:
		var t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.015
		tm.outer_radius = 0.07 - k * 0.011
		t.mesh = tm
		t.material_override = TV.plast(farby[k], 0.35, 0.5)
		t.position = Vector3(0.32, 0.075 + k * 0.042, 0)
		t.scale = Vector3(1, 1.6, 1)
		g.add_child(t)
	# medvedík
	var hneda := TV.mat(0xa8794a, 0.95)
	for t2 in [[0.0, 0.62, 0.11], [0.0, 0.79, 0.08], [-0.06, 0.85, 0.03], [0.06, 0.85, 0.03], [-0.09, 0.6, 0.04], [0.09, 0.6, 0.04], [-0.05, 0.54, 0.045], [0.05, 0.54, 0.045]]:
		gula.call(t2[2], hneda, Vector3(-0.35 + t2[0], t2[1], 0.02))
	gula.call(0.03, TV.mat(0xd9b48a, 0.95), Vector3(-0.35, 0.775, 0.085))
	gula.call(0.013, TV.mat(0x2a1d14, 0.4), Vector3(-0.35, 0.78, 0.112))
	for ex in [-0.028, 0.028]:
		gula.call(0.009, TV.mat(0x1a1410, 0.3), Vector3(-0.35 + ex, 0.81, 0.093))
	# autíčko
	TV.rb(g, 0.22, 0.07, 0.1, 0.03, TV.plast(0x2f6fd0, 0.3, 0.6), Vector3(0.3, 0.57, 0.04))
	TV.rb(g, 0.12, 0.06, 0.09, 0.025, TV.plast(0xd8eef8, 0.2, 0.6), Vector3(0.28, 0.63, 0.04))
	for sx in [-0.07, 0.07]:
		for sz in [-0.05, 0.05]:
			TV.cy(g, 0.025, 0.025, 0.02, TV.mat(0x1d1f22, 0.7), Vector3(0.3 + sx, 0.545, 0.04 + sz), Vector3(PI / 2, 0, 0), 14)
	# knižky hore
	for k in 5:
		TV.rb(g, 0.03, 0.2 + (k % 2) * 0.03, 0.15, 0.004, TV.plast(farby[k], 0.6, 0.1), Vector3(0.45 + k * 0.035, 1.1 + (k % 2) * 0.015, 0))
	m.pevny(g)



# --- výzdoba prednej steny (nebola v pôvodnej hre, oživuje prázdnu stenu) --------------

func _na_prednu(x: float, y: float) -> Node3D:
	return m.skupina(Vector3(x, y, 3.0 - 0.005), PI)


func _obrazok_krajina(sirka: int, vyska: int, seed_: int) -> ImageTexture:
	var img := Image.create(sirka, vyska, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var f1 := rng.randf_range(2.0, 4.0)
	var f2 := rng.randf_range(5.0, 9.0)
	for x in sirka:
		var u := float(x) / sirka
		var h1 := 0.55 + 0.12 * sin(u * f1 + 1.0) + 0.05 * sin(u * 11.0)
		var h2 := 0.72 + 0.07 * sin(u * f2 + 2.0)
		for y in vyska:
			var v := float(y) / vyska
			var c := Color(0.55, 0.7, 0.88).lerp(Color(0.95, 0.85, 0.7), v * 0.9)
			if Vector2(u - 0.72, (v - 0.28) * vyska / sirka).length() < 0.07:
				c = Color(1.0, 0.92, 0.65)
			if v > h1:
				c = Color(0.33, 0.45, 0.32).lerp(Color(0.25, 0.35, 0.25), (v - h1) * 2)
			if v > h2:
				c = Color(0.45, 0.58, 0.3).lerp(Color(0.38, 0.5, 0.26), (v - h2) * 3)
			# ťahy štetca
			c = c.darkened(rng.randf() * 0.06)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _obraz(x: float, y: float, w: float, h: float, seed_: int) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g := _na_prednu(x, y)
	TV.rb(g, w + 0.1, h + 0.1, 0.03, 0.01, f("oak_veneer_01", Vector2(0.5, 0.5), Color(0.6, 0.42, 0.25)), Vector3(0, 0, 0.015))
	var pl := StandardMaterial3D.new()
	pl.albedo_texture = _obrazok_krajina(160, int(160 * h / w), seed_)
	pl.roughness = 0.7
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	TV.mi(g, q, pl, Vector3(0, 0, 0.0315))


func _hodiny(x: float, y: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g := _na_prednu(x, y)
	TV.cy(g, 0.17, 0.17, 0.04, TV.plast(0x2a2c30, 0.4, 0.4), Vector3(0, 0, 0.02), Vector3(PI / 2, 0, 0), 40)
	TV.cy(g, 0.155, 0.155, 0.006, TV.mat(0xf4f1e8, 0.6), Vector3(0, 0, 0.042), Vector3(PI / 2, 0, 0), 40)
	for i in 12:
		var u := i * TAU / 12
		var d := 0.025 if i % 3 == 0 else 0.012
		var t := TV.bx(g, Vector3(0.006, d, 0.002), TV.mat(0x1d1f22, 0.5), Vector3(sin(u) * 0.13, cos(u) * 0.13, 0.046))
		t.rotation.z = -u
	# 23:47 – noc pred búrkou; ručičky idú (sekundovka tiká), čas beží od začiatku kapitoly
	var tmava := TV.mat(0x1d1f22, 0.5)
	var rucicky := {}
	for r in [["Hodinova", Vector3(0.01, 0.075, 0.003), 0.048, -0.008, tmava], ["Minutova", Vector3(0.007, 0.112, 0.003), 0.05, -0.01, tmava], ["Sekundova", Vector3(0.0028, 0.15, 0.002), 0.0525, -0.03, TV.mat(0xc8372d, 0.45)]]:
		var os := Node3D.new()
		os.name = r[0]
		os.position = Vector3(0, 0, r[2])
		g.add_child(os)
		var dl: float = r[1].y
		TV.bx(os, r[1], r[4], Vector3(0, dl * 0.5 + r[3], 0))
		rucicky[r[0]] = os
	TV.cy(rucicky["Sekundova"], 0.006, 0.006, 0.003, TV.mat(0xc8372d, 0.45), Vector3(0, 0, 0.001), Vector3(PI / 2, 0, 0), 14)
	for u in rucicky["Sekundova"].find_children("*", "MeshInstance3D", true, false):
		u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # tenká ručička tieň nehádže, no každú sekundu by si pýtala nové tiene izby
	TV.cy(g, 0.008, 0.008, 0.008, TV.kov(0xc9a64a, 0.3), Vector3(0, 0, 0.0565), Vector3(PI / 2, 0, 0), 12)
	g.set_meta("rucicky", rucicky)
	m.hodiny.append(g)
	m.nastav_hodiny(g, 0.0)


func _hasiaci_pristroj(x: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g := _na_prednu(x, 0.0)
	TV.rb(g, 0.12, 0.08, 0.02, 0.01, TV.kov(0x5a5f66, 0.4), Vector3(0, 0.95, 0.01))
	if m.model_do("hasiaci_pristroj", g, Vector3(0.36, 0.62, 0.36), Vector3(0, 0.42, 0.14)):
		TV.rb(g, 0.22, 0.22, 0.004, 0.01, TV.mat(0xc8282a, 0.5), Vector3(0, 1.4, 0.004))
		TV.napis_v_jazyku(g, "HASIACI\nPRÍSTROJ", 0.2, 0.03, Color(0, 0, 0, 0), Color.WHITE, Vector3(0, 1.4, 0.007), 30)
		return
	TV.lathe(g, [[0.0, 0.0], [0.075, 0.0], [0.08, 0.02], [0.08, 0.5], [0.06, 0.56], [0.025, 0.58], [0.0, 0.58]], TV.plast(0xc8282a, 0.3, 0.6), Vector3(0, 0.45, 0.1), Vector3.ZERO, 28)
	TV.cy(g, 0.022, 0.022, 0.06, TV.mat(0x1d1f22, 0.5), Vector3(0, 1.06, 0.1), Vector3.ZERO, 12)
	TV.rb(g, 0.12, 0.02, 0.03, 0.006, TV.mat(0x1d1f22, 0.5), Vector3(0.03, 1.1, 0.1))
	TV.cy(g, 0.012, 0.012, 0.35, TV.mat(0x1d1f22, 0.6), Vector3(0.07, 0.9, 0.12), Vector3(0, 0, 0.12), 8)
	TV.rb(g, 0.11, 0.16, 0.002, 0.006, TV.mat(0xf4f1e8, 0.6), Vector3(0, 0.72, 0.181)).rotation.x = 0
	TV.napis_v_jazyku(g, "PRÁŠKOVÝ\n6 kg", 0.1, 0.022, Color(0, 0, 0, 0), Color(0.15, 0.15, 0.15), Vector3(0, 0.72, 0.183), 28)
	# značka nad prístrojom
	TV.rb(g, 0.22, 0.22, 0.004, 0.01, TV.mat(0xc8282a, 0.5), Vector3(0, 1.4, 0.004))
	TV.napis_v_jazyku(g, "HASIACI\nPRÍSTROJ", 0.2, 0.03, Color(0, 0, 0, 0), Color.WHITE, Vector3(0, 1.4, 0.007), 30)


func _plagat_pozor(x: float, y: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g := _na_prednu(x, y)
	TV.rb(g, 0.42, 0.56, 0.004, 0.005, TV.mat(0xf1d220, 0.6), Vector3(0, 0, 0.003))
	TV.rb(g, 0.38, 0.52, 0.002, 0.004, TV.mat(0xf4f1e8, 0.7), Vector3(0, 0, 0.006))
	var tr := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.26, 0.22, 0.003)
	tr.mesh = pm
	tr.material_override = TV.mat(0xf1d220, 0.5)
	tr.position = Vector3(0, 0.1, 0.009)
	g.add_child(tr)
	TV.napis(g, "!", 0.1, 0.12, Color(0, 0, 0, 0), Color(0.1, 0.1, 0.1), Vector3(0, 0.08, 0.012), 60)
	TV.napis_v_jazyku(g, "POZOR!\nELEKTRICKÉ\nZARIADENIE", 0.3, 0.045, Color(0, 0, 0, 0), Color(0.1, 0.1, 0.1), Vector3(0, -0.13, 0.009), 30)


func _detske_kresby(x0: float, y: float, n: int) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var farby := [0xe23a2a, 0x2f6fd0, 0x2a9b4a, 0xf1c24a, 0x8a4ab8, 0xe8705f]
	for i in n:
		var g := _na_prednu(x0 + i * 0.42, y + rng.randf_range(-0.06, 0.06))
		g.rotation.z = rng.randf_range(-0.08, 0.08)
		# kresba voskovkami (vyrobí ju miestnosť)
		var q := QuadMesh.new()
		q.size = Vector2(0.32, 0.223)
		var mt := StandardMaterial3D.new()
		mt.albedo_texture = m._kresba(i + 3)
		mt.roughness = 0.9
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mt
		mi.position.z = 0.003
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)
		# pripináčik
		TV.cy(g, 0.008, 0.008, 0.006, TV.plast(farby[(i + 4) % 6], 0.3, 0.5), Vector3(0, 0.1, 0.006), Vector3(PI / 2, 0, 0), 10)


func _podkova_a_vidly(x: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g := _na_prednu(x, 1.9)
	var t := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.055
	tm.outer_radius = 0.075
	t.mesh = tm
	t.material_override = TV.kov(0x5a5048, 0.6)
	t.rotation = Vector3(PI / 2, 0, 0)
	t.position = Vector3(0, 0, 0.012)
	g.add_child(t)
	TV.bx(g, Vector3(0.05, 0.05, 0.03), TV.mat(0x4a4038, 0.9), Vector3(0, -0.075, 0.012))
	# vidly opreté o stenu
	var v := _na_prednu(x + 0.6, 0.0)
	var drevo = f("oak_veneer_01", Vector2(0.2, 1), Color(0.7, 0.55, 0.4))
	var ra := TV.cy(v, 0.017, 0.017, 1.4, drevo, Vector3(0, 0.7, 0.12), Vector3(-0.08, 0, 0), 10)
	ra.position = Vector3(0, 0.7, 0.12)
	for k in 3:
		TV.cy(v, 0.006, 0.004, 0.32, TV.kov(0x6a6e72, 0.5), Vector3(-0.04 + k * 0.04, 1.52, 0.06), Vector3(-0.08, 0, 0), 6)
	TV.rb(v, 0.11, 0.03, 0.02, 0.008, TV.kov(0x6a6e72, 0.5), Vector3(0, 1.38, 0.07))


static var _pavucina_tex: ImageTexture


static func pavucina_textura() -> ImageTexture:
	if _pavucina_tex:
		return _pavucina_tex
	var n := 192
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var stred := Vector2(n / 2.0, 0)
	var luce: Array = []
	for i in 11:
		luce.append(deg_to_rad(8 + i * 16.4 + rng.randf_range(-4, 4)))
	var ciara := func(a: Vector2, b: Vector2, alfa: float):
		var k := int(a.distance_to(b)) + 1
		for j in k:
			var p := a.lerp(b, float(j) / k)
			for ox in 2:
				for oy in 2:
					var x := int(p.x) + ox
					var y := int(p.y) + oy
					if x >= 0 and y >= 0 and x < n and y < n:
						var c := img.get_pixel(x, y)
						img.set_pixel(x, y, Color(1, 1, 1, max(c.a, alfa)))
	for u in luce:
		ciara.call(stred, stred + Vector2(cos(u), sin(u)) * n * 1.2, 0.75)
	var r := 8.0
	while r < n * 0.95:
		for i in range(luce.size() - 1):
			var a: float = luce[i]
			var b: float = luce[i + 1]
			var pa: Vector2 = stred + Vector2(cos(a), sin(a)) * r
			var pb: Vector2 = stred + Vector2(cos(b), sin(b)) * (r + rng.randf_range(-3, 4))
			var sr := (pa + pb) / 2.0 * 0.96
			ciara.call(pa, sr, 0.55)
			ciara.call(sr, pb, 0.55)
		r += rng.randf_range(9, 15)
	img.generate_mipmaps()
	_pavucina_tex = ImageTexture.create_from_image(img)
	return _pavucina_tex


## Pavučiny v horných rohoch (pivnica, maštaľ, dielňa, zbrojnica).
func pavuciny() -> void:
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = pavucina_textura()
	mt.albedo_color = Color(0.78, 0.78, 0.75, 0.42)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.roughness = 1.0
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for roh in [[-W, -D, 1, 1], [W, -D, -1, 1], [-W, 3.0, 1, -1], [W, 3.0, -1, -1]]:
		if rng.randf() < 0.2:
			continue
		var q := QuadMesh.new()
		var d := rng.randf_range(0.16, 0.28)
		var v := d * 2.0
		q.size = Vector2(v, v * 0.8)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mt
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(mi)
		# štvorec pavučiny s rohom v kúte miestnosti, šikmo cez roh
		var sx: float = roh[2]
		var sz: float = roh[3]
		# rovina šikmo cez kút: stred pavučiny pri strope, okraje na oboch stenách
		var smer := Vector3(sx, 0, sz).normalized()
		mi.position = Vector3(roh[0], H - v * 0.4 - 0.01, roh[1]) + smer * d * 1.414
		mi.look_at(mi.position + smer, Vector3.UP)


func vyzdoba() -> void:
	var typy: Array = m.kap.get("furn", []).map(func(f): return f[0])
	var env: String = m.kap.get("env", "")
	if env == "cellar" or "hay" in typy or "workbench" in typy or "helmets" in typy:
		pavuciny()
	if env in ["garden", "cellar", "bath", "hall"]:
		return
	if "helmets" in typy:
		_hasiaci_pristroj(-1.2)
		_plagat_pozor(1.0, 1.6)
	elif "workbench" in typy:
		_plagat_pozor(-1.0, 1.6)
		_hasiaci_pristroj(1.4)
	elif "hay" in typy:
		_podkova_a_vidly(-0.8)
	elif "ktable" in typy or "lockers" in typy:
		_detske_kresby(-1.6, 1.45, 5)
	else:
		# všeobecný obrázok len tam, kde izba nemá vlastnú výzdobu (dekor.gd)
		if not preload("res://skripty/dekor.gd").ma_steny(m.kap):
			_obraz(-1.0, 1.6, 0.7, 0.5, int(abs(m.kap.get("panel", {}).get("a", 0.0) * 100)) + typy.size())
		if not "belfry" in typy:
			_hodiny(1.3, 2.05)
