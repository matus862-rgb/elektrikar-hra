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
	m.kvader(dl, 0.76, 0.56, korpus, Vector3(0, 0.48, -0.02), g)
	m.kvader(dl - 0.02, 0.1, 0.5, TV.mat(0x2a2c30, 0.6), Vector3(0, 0.05, -0.06), g)
	m.kvader(dl + 0.02, 0.04, 0.62, f("granite_002a", Vector2(dl, 0.6)), Vector3(0, 0.88, 0.01), g)
	TV.rb(g, dl + 0.02, 0.04, 0.02, 0.008, f("granite_002a", Vector2(dl, 0.1)), Vector3(0, 0.88, 0.32))
	# obklad nad doskou
	var Zd = preload("res://skripty/zdroje.gd")
	var ob := {"dlazdica": 0.1, "pas_od": 9.0, "spina": 0.0, "kut": 0.0, "obklad_farba": Color(0.93, 0.91, 0.86)}
	match m.kap.get("short", ""):
		"Kuchyňa pre novomanželov":
			ob = {"dlazdica": 0.2, "mierka_uv": Vector2(1, 2), "vazba": 0.5, "pas_od": 9.0, "spina": 0.0, "kut": 0.0, "obklad_farba": Color(0.97, 0.97, 0.96)}
		"Nová škôlka":
			ob = {"dlazdica": 0.15, "pas_od": 9.0, "spina": 0.0, "kut": 0.0, "pestre": 1.0, "obklad_farba": Color(0.97, 0.97, 0.95)}
	m.kvader(dl, 0.3, 0.004, Zd.povrch_izby("plaster", 4, Color.WHITE, ob), Vector3(0, 1.05, -0.29), g)
	# dvierka a zásuvky po 60 cm
	var n := maxi(1, int(round(dl / 0.6)))
	var sir := dl / n
	for i in n:
		var x := -dl / 2 + sir * (i + 0.5)
		TV.rb(g, sir - 0.006, 0.17, 0.02, 0.006, dvierka, Vector3(x, 0.765, 0.27))
		TV.rb(g, sir - 0.006, 0.58, 0.02, 0.006, dvierka, Vector3(x, 0.385, 0.27))
		TV.rb(g, 0.16, 0.014, 0.022, 0.006, chrom, Vector3(x, 0.8, 0.292))
		TV.rb(g, 0.014, 0.16, 0.022, 0.006, chrom, Vector3(x + (sir / 2 - 0.06) * (1 if i % 2 == 0 else -1), 0.55, 0.292))
	# drez s batériou v strede linky
	if dl > 1.7:
		var nerez := TV.kov(0xc8ccd0, 0.22)
		# drez tam, kde je najďalej od zásuviek a prístrojov na zadnej stene
		var sx := -dl / 2 + sir * (int(n / 2) + 0.5)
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
		TV.rb(g, 0.5, 0.42, 0.012, 0.03, nerez, Vector3(sx, 0.902, 0.02)).rotation.x = PI / 2
		TV.rb(g, 0.42, 0.34, 0.01, 0.04, TV.kov(0x8e9296, 0.3), Vector3(sx, 0.905, 0.02)).rotation.x = PI / 2
		TV.cy(g, 0.022, 0.026, 0.06, nerez, Vector3(sx, 0.93, -0.22), Vector3.ZERO, 14)
		TV.cy(g, 0.012, 0.012, 0.28, nerez, Vector3(sx, 1.08, -0.22), Vector3.ZERO, 10)
		TV.cy(g, 0.011, 0.011, 0.2, nerez, Vector3(sx, 1.2, -0.13), Vector3(PI / 2, 0, 0), 10)
		TV.rb(g, 0.02, 0.012, 0.09, 0.005, nerez, Vector3(sx + 0.03, 1.0, -0.2))
	m.pevny(g)


func fridge(x: float, z: float) -> void:
	var g = m.skupina(Vector3(x, 0, z))
	if not m.model_do("chladnicka", g, Vector3(0.7, 1.9, 0.65)):
		m.kvader(0.7, 1.9, 0.65, c(0xe9edf0, 0.32), Vector3(0, 0.95, 0), g)
	m.pevny(g)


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
	var g = m.skupina(Vector3(x, 0.91, z))
	if not m.model_do("vintage_electric_kettle", g, Vector3(0.22, 0.25, 0.22), Vector3.ZERO, false, -PI / 2):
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


func pump(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z), 0.3)
	var rd := TV.plast(0xc8282a, 0.3, 0.6)
	var ram := TV.kov(0x2a2c30, 0.4)
	var chrom := TV.kov(0xd8dde2, 0.15)
	# rúrkový rám s madlami
	for sz in [-0.3, 0.3]:
		TV.cy(g, 0.02, 0.02, 1.0, ram, Vector3(0, 0.05, sz), Vector3(0, 0, PI / 2), 10)
		TV.cy(g, 0.02, 0.02, 1.0, ram, Vector3(0, 0.7, sz), Vector3(0, 0, PI / 2), 10)
		for sx in [-0.5, 0.5]:
			TV.cy(g, 0.02, 0.02, 0.65, ram, Vector3(sx, 0.375, sz), Vector3.ZERO, 10)
			TV.cy(g, 0.022, 0.022, 0.25, TV.mat(0x1d1f22, 0.8), Vector3(sx + 0.15 * sign(sx), 0.7, sz), Vector3(0, 0, PI / 2), 10)
	# motor s nádržou
	TV.rb(g, 0.45, 0.35, 0.42, 0.05, rd, Vector3(-0.15, 0.3, 0))
	TV.rb(g, 0.4, 0.14, 0.36, 0.06, rd, Vector3(-0.15, 0.56, 0))
	TV.cy(g, 0.035, 0.035, 0.04, TV.mat(0x1d1f22, 0.6), Vector3(-0.05, 0.65, 0.05), Vector3.ZERO, 14)
	for k in 6:
		TV.rb(g, 0.012, 0.25, 0.4, 0.004, TV.kov(0x5a5f66, 0.4), Vector3(-0.35 + k * 0.02, 0.32, 0))
	# výfuk a čerpadlo
	TV.cy(g, 0.04, 0.04, 0.18, TV.kov(0x6a6056, 0.5), Vector3(-0.42, 0.45, 0.2), Vector3(0, 0, PI / 2), 12)
	TV.lathe(g, [[0.0, -0.12], [0.16, -0.12], [0.19, -0.06], [0.19, 0.06], [0.16, 0.12], [0.0, 0.12]], rd, Vector3(0.28, 0.3, 0), Vector3(0, 0, PI / 2), 28)
	# spojky B (sací a výtlačný hrdlo)
	TV.cy(g, 0.06, 0.06, 0.1, chrom, Vector3(0.47, 0.3, 0), Vector3(0, 0, PI / 2), 20)
	TV.cy(g, 0.05, 0.05, 0.12, chrom, Vector3(0.28, 0.5, 0), Vector3.ZERO, 20)
	for k in 2:
		TV.rb(g, 0.02, 0.03, 0.15, 0.006, chrom, Vector3(0.53, 0.3, 0)).rotation.x = k * PI / 2
	TV.napis(g, "PS 12", 0.2, 0.05, Color(0, 0, 0, 0), Color.WHITE, Vector3(-0.15, 0.32, 0.212), 30)
	m.pevny(g)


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


func bottles(x: float, y: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var farby := [0x1d3b22, 0x3a1d14, 0x24361a]
	var tvar := [[0.0, 0.0], [0.034, 0.0], [0.036, 0.01], [0.036, 0.19], [0.03, 0.22], [0.013, 0.26], [0.012, 0.31], [0.014, 0.315], [0.0, 0.315]]
	for yy in [y, y + 0.5]:
		m.kvader(0.3, 0.03, 1.5, f("weathered_brown_planks", Vector2(0.3, 1.5)), Vector3(x, yy - 0.03, z))
		for k in range(-6, 7):
			var sk := StandardMaterial3D.new()
			sk.albedo_color = Color.hex((farby[(k + 6) % 3] << 8) | 0xff)
			sk.roughness = 0.08
			sk.metallic = 0.3
			sk.clearcoat_enabled = true
			var b := TV.lathe(m, tvar, sk, Vector3(x + 0.13, yy + 0.04, z + k * 0.11), Vector3(0, 0, PI / 2), 16)
			b.rotation = Vector3(0, 0, PI / 2)
			TV.cy(m, 0.0145, 0.0145, 0.03, TV.mat(0x7a1e1e, 0.6), Vector3(x - 0.18, yy + 0.04, z + k * 0.11), Vector3(0, 0, PI / 2), 10)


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


func sump(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	m.kvader(0.7, 0.01, 0.7, c(0x050505), Vector3(x, 0.003, z))
	var g = m.skupina(Vector3(x, 0, z))
	var ram := TV.kov(0x5a5f66, 0.5)
	for k in 2:
		TV.bx(g, Vector3(0.72, 0.02, 0.03), ram, Vector3(0, 0.012, -0.35 + k * 0.7))
		TV.bx(g, Vector3(0.03, 0.02, 0.72), ram, Vector3(-0.35 + k * 0.7, 0.012, 0))
	# kalové čerpadlo s rukoväťou a káblom
	TV.lathe(g, [[0.0, 0.0], [0.13, 0.0], [0.14, 0.05], [0.13, 0.3], [0.1, 0.34], [0.0, 0.34]], TV.plast(0x2f6fd6, 0.35, 0.4), Vector3(0.05, 0.01, 0.0), Vector3.ZERO, 28)
	TV.rb(g, 0.2, 0.08, 0.03, 0.015, TV.plast(0x1d1f22, 0.4, 0.2), Vector3(0.05, 0.4, 0))
	TV.cy(g, 0.03, 0.03, 0.12, TV.mat(0x1d1f22, 0.6), Vector3(0.18, 0.2, 0), Vector3(0, 0, PI / 2), 12)
	TV.cy(g, 0.008, 0.008, 0.5, TV.mat(0x1d1f22, 0.6), Vector3(-0.1, 0.32, 0.2), Vector3(1.1, 0, 0.4), 8)


# --- záhrada ----------------------------------------------------------------------

func _listie(farba: Color, mierka: float) -> Material:
	var Z = preload("res://skripty/zdroje.gd")
	if not Z.ma_sadu("forest_leaves_04"):
		return c(farba.to_rgba32() >> 8, 0.9)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shadery/listie.gdshader")
	sm.set_shader_parameter("tex_diff", Z.textura("materialy/forest_leaves_04_diff.jpg", true))
	sm.set_shader_parameter("tex_nor", Z.textura("materialy/forest_leaves_04_nor.jpg", false))
	sm.set_shader_parameter("farba", farba)
	sm.set_shader_parameter("mierka", mierka)
	return sm


func _hrca(r: float, lis: Material, pos: Vector3, rodic: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 1.7
	sm.radial_segments = 32
	sm.rings = 18
	mi.mesh = sm
	mi.material_override = lis
	mi.position = pos
	rodic.add_child(mi)


func trees() -> void:
	var TV = preload("res://skripty/tvary.gd")
	var kora = f("bark_brown_02", Vector2(1, 2), Color(0.8, 0.75, 0.7))
	if kora is StandardMaterial3D:
		kora = kora.duplicate()
		kora.uv1_triplanar = true
		kora.uv1_scale = Vector3(1.5, 1.5, 1.5)
	var tony := [Color(0.5, 0.66, 0.45), Color(0.42, 0.58, 0.4), Color(0.58, 0.7, 0.48)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for p in [Vector3(-3.2, 0, 6.5), Vector3(3.6, 0, 7.5), Vector3(-1.0, 0, 9.0), Vector3(5.5, 0, 4.0)]:
		var g = m.skupina(p, rng.randf() * TAU)
		var vys := rng.randf_range(2.6, 3.2)
		TV.cy(g, 0.11, 0.22, vys, kora, Vector3(0, vys / 2, 0), Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05)), 12)
		# rozšírená päta kmeňa
		TV.cy(g, 0.2, 0.34, 0.35, kora, Vector3(0, 0.17, 0), Vector3.ZERO, 12)
		# konáre
		var konce := []
		for k in 4:
			var u := k * TAU / 4 + rng.randf_range(-0.4, 0.4)
			var dl := rng.randf_range(0.8, 1.2)
			var y0 := vys * rng.randf_range(0.6, 0.85)
			var smer := Vector3(cos(u) * 0.7, 0.7, sin(u) * 0.7).normalized()
			var kon := TV.cy(g, 0.035, 0.08, dl, kora, Vector3(0, y0, 0) + smer * dl / 2, Vector3.ZERO, 8)
			kon.basis = Basis(Quaternion(Vector3.UP, smer))
			konce.append(Vector3(0, y0, 0) + smer * dl)
		# koruna z niekoľkých chumáčov
		var lis := _listie(tony[rng.randi() % 3], 1.4)
		_hrca(1.05, lis, Vector3(0, vys + 0.55, 0), g)
		for kk in konce:
			_hrca(rng.randf_range(0.7, 0.9), lis, kk + Vector3(0, 0.25, 0), g)
		for k in 3:
			var u := rng.randf() * TAU
			_hrca(rng.randf_range(0.55, 0.75), _listie(tony[(k + 1) % 3], 1.6), Vector3(cos(u) * 0.6, vys + rng.randf_range(0.9, 1.3), sin(u) * 0.6), g)


func hedge() -> void:
	var lis := _listie(Color(0.48, 0.63, 0.43), 2.0)
	var tm := _listie(Color(0.4, 0.55, 0.38), 2.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var g = m.skupina(Vector3.ZERO)
	var z := -2.9
	while z <= 2.9:
		_hrca(rng.randf_range(0.48, 0.58), lis if rng.randf() < 0.6 else tm, Vector3(W + 0.45 + rng.randf_range(-0.08, 0.08), rng.randf_range(0.45, 0.6), z), g)
		_hrca(rng.randf_range(0.4, 0.5), lis if rng.randf() < 0.5 else tm, Vector3(W + 0.45 + rng.randf_range(-0.1, 0.1), rng.randf_range(1.0, 1.15), z + 0.2), g)
		z += 0.45
	m.kvader(0.8, 0.9, 6.0, tm, Vector3(W + 0.45, 0.45, 0))


## Prístrešok na auto pri dome: drevené stĺpy vpredu, trámy od steny domu, strecha
## z priesvitného polykarbonátu so žľabom (svetlo z reflektora pod ňou pekne preniká).
func pristresok(hlbka: float) -> void:
	var g = m.skupina(Vector3(0, 0, -D))
	var drevo = f("planks_037a", Vector2(1, 2), Color(0.72, 0.56, 0.42))
	var tmave = f("planks_037a", Vector2(1, 2), Color(0.5, 0.38, 0.28))
	var x0 := -3.4
	var x1 := 3.4
	var zv := D + hlbka     # predná hrana od zadnej steny
	var vys_stena := 2.72
	var vys_vpredu := 2.42
	for x in [x0 + 0.1, 0.0, x1 - 0.1]:
		m.kvader(0.14, vys_vpredu, 0.14, drevo, Vector3(x, vys_vpredu * 0.5, zv), g)
		m.kvader(0.26, 0.06, 0.26, c(0x8d8c88, 0.9), Vector3(x, 0.03, zv), g)
		var vz = m.kvader(0.07, 0.6, 0.07, drevo, Vector3(x, vys_vpredu - 0.25, zv - 0.2), g)
		vz.rotation.x = 0.75
	# väznica vpredu a pri stene
	m.kvader(x1 - x0 + 0.3, 0.18, 0.14, tmave, Vector3(0, vys_vpredu + 0.09, zv), g)
	m.kvader(x1 - x0 + 0.3, 0.14, 0.12, tmave, Vector3(0, vys_stena + 0.07, 0.08), g)
	# krokvy so sklonom od steny dopredu
	var sklon := atan2(vys_stena - vys_vpredu, zv)
	var dl := sqrt(zv * zv + pow(vys_stena - vys_vpredu, 2.0)) + 0.35
	var x := x0
	while x <= x1 + 0.01:
		var k = m.kvader(0.07, 0.14, dl, drevo, Vector3(x, (vys_stena + vys_vpredu) * 0.5 + 0.2, zv * 0.5 + 0.1), g)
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


## Osobné auto (červené kombi) zaparkované pod prístreškom: karoséria a kabína sú
## vytiahnuté z bočného profilu (kapota, šikmé čelné sklo, strecha, zadné dvere).
func auto(x: float, z: float, ry: float, farba := 0x8e1b1b, staticke := true) -> Node3D:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z), ry)
	var lak := StandardMaterial3D.new()
	lak.albedo_color = Color.hex((farba << 8) | 0xff)
	lak.metallic = 0.55
	lak.roughness = 0.22
	lak.clearcoat_enabled = true
	lak.clearcoat = 0.8
	lak.clearcoat_roughness = 0.1
	var sklo := StandardMaterial3D.new()
	sklo.albedo_color = Color(0.07, 0.09, 0.11, 0.92)
	sklo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sklo.metallic = 0.5
	sklo.roughness = 0.04
	sklo.cull_mode = BaseMaterial3D.CULL_DISABLED
	var guma := c(0x151516, 0.85)
	var plast := c(0x1d1e20, 0.6)
	var chrom := c(0xcfd3d6, 0.15, 1.0)
	var spara := c(0x0b0b0c, 0.9)
	# profil karosérie (z dopredu = predok k domu, y hore)
	var spodok := PackedVector2Array([Vector2(-2.12, 0.3), Vector2(-2.2, 0.52), Vector2(-2.14, 0.74), Vector2(-1.85, 0.82), Vector2(-1.0, 0.9), Vector2(1.9, 0.95), Vector2(2.14, 0.88), Vector2(2.2, 0.5), Vector2(2.12, 0.3)])
	var kabina := PackedVector2Array([Vector2(-0.98, 0.89), Vector2(-0.3, 1.33), Vector2(1.62, 1.37), Vector2(2.02, 0.96), Vector2(1.9, 0.94)])
	var strecha := PackedVector2Array([Vector2(-0.34, 1.33), Vector2(1.64, 1.37), Vector2(1.6, 1.41), Vector2(-0.3, 1.37)])
	_profil(g, spodok, 1.78, lak)
	_profil(g, kabina, 1.6, sklo)
	_profil(g, strecha, 1.62, lak)
	# stĺpiky medzi oknami a rám okien
	for sx in [-0.79, 0.79]:
		m.kvader(0.04, 0.46, 0.09, lak, Vector3(sx, 1.12, 0.55), g)
		TV.rb(g, 0.025, 0.02, 2.7, 0.008, chrom, Vector3(sx * 1.003, 0.905, 0.5))
	# škáry dverí a línia pod oknami (tenké tmavé čiary na boku)
	for sx in [-0.892, 0.892]:
		for zz in [-0.98, 0.18, 1.32]:
			m.kvader(0.006, 0.44, 0.012, spara, Vector3(sx, 0.66, zz), g, false)
		m.kvader(0.006, 0.012, 2.3, spara, Vector3(sx, 0.86, 0.17), g, false)
		m.kvader(0.006, 0.012, 2.3, spara, Vector3(sx, 0.45, 0.17), g, false)
	# nárazníky, maska so znakom, svetlá, ŠPZ, výfuk
	TV.rb(g, 1.82, 0.22, 0.16, 0.06, plast, Vector3(0, 0.4, -2.14))
	TV.rb(g, 1.82, 0.22, 0.16, 0.06, plast, Vector3(0, 0.4, 2.14))
	TV.rb(g, 0.8, 0.14, 0.04, 0.03, plast, Vector3(0, 0.64, -2.2))
	for i in 3:
		m.kvader(0.74, 0.012, 0.01, chrom, Vector3(0, 0.6 + i * 0.035, -2.222), g, false)
	TV.cy(g, 0.045, 0.045, 0.012, chrom, Vector3(0, 0.64, -2.226), Vector3(PI / 2, 0, 0), 16)
	for sx in [-0.62, 0.62]:
		TV.rb(g, 0.34, 0.12, 0.05, 0.03, c(0xe8eef2, 0.1), Vector3(sx, 0.7, -2.18))
		var zl = TV.rb(g, 0.3, 0.14, 0.05, 0.03, c(0x7a0d0d, 0.2), Vector3(sx, 0.78, 2.19))
		zl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	TV.rb(g, 0.52, 0.12, 0.02, 0.01, c(0xf2f2ee, 0.4), Vector3(0, 0.5, 2.235))
	TV.napis(g, "LP 284 ZK", 0.5, 0.1, Color(0, 0, 0, 0), Color(0.08, 0.08, 0.1), Vector3(0, 0.5, 2.247), 26)
	TV.cy(g, 0.035, 0.035, 0.16, chrom, Vector3(0.55, 0.25, 2.12), Vector3(PI / 2, 0, 0), 12)
	# kolesá s diskami – zarovno s bokom karosérie, nad nimi tmavé lemy podbehov
	for sx in [-0.78, 0.78]:
		for sz in [-1.38, 1.36]:
			var k := Node3D.new()
			k.name = "Koleso"
			g.add_child(k)
			k.position = Vector3(sx, 0.33, sz)
			TV.cy(k, 0.33, 0.33, 0.21, guma, Vector3.ZERO, Vector3(0, 0, PI / 2), 22)
			TV.cy(k, 0.2, 0.2, 0.22, chrom, Vector3.ZERO, Vector3(0, 0, PI / 2), 16)
			for j in 5:
				var lu := TV.rb(k, 0.035, 0.16, 0.02, 0.008, c(0x8d9297, 0.3, 0.8), Vector3(signf(sx) * 0.112, 0, 0))
				lu.rotation.x = j * TAU / 5.0
				lu.position = Vector3(signf(sx) * 0.112, 0, 0)
			_lem_podbehu(g, Vector3(signf(sx) * 0.893, 0.33, sz), signf(sx), spara)
	# spätné zrkadlá a kľučky
	for sx in [-0.93, 0.93]:
		TV.rb(g, 0.07, 0.1, 0.16, 0.03, lak, Vector3(sx, 0.98, -0.72))
		for sz in [-0.1, 0.95]:
			TV.rb(g, 0.02, 0.03, 0.16, 0.01, chrom, Vector3(sx * 0.99, 0.84, sz))
	if staticke:
		m.pevny(g)
	return g


## Lem podbehu: tmavý polkruh nad kolesom na boku karosérie.
func _lem_podbehu(g: Node3D, stred: Vector3, strana: float, mt: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r0 := 0.345
	var r1 := 0.41
	var n := 14
	for i in n:
		var a0 := PI * i / n
		var a1 := PI * (i + 1) / n
		var p := [Vector3(0, sin(a0) * r0, cos(a0) * r0), Vector3(0, sin(a0) * r1, cos(a0) * r1), Vector3(0, sin(a1) * r1, cos(a1) * r1), Vector3(0, sin(a1) * r0, cos(a1) * r0)]
		var poradie := [0, 1, 2, 0, 2, 3] if strana > 0.0 else [0, 2, 1, 0, 3, 2]
		for j in poradie:
			st.set_normal(Vector3(strana, 0, 0))
			st.add_vertex(stred + p[j])
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mt
	g.add_child(mi)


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
	mi.mesh = st.commit()
	mi.material_override = mt
	g.add_child(mi)


func gazebo(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z), 0.2)
	var w = f("weathered_brown_planks", Vector2(1, 2), Color(0.85, 0.72, 0.6))
	for sx in [-1.2, 1.2]:
		for sz in [-1.0, 1.0]:
			m.kvader(0.12, 2.3, 0.12, w, Vector3(sx, 1.15, sz), g)
			# pätka a vzpery
			m.kvader(0.2, 0.08, 0.2, c(0x7a7a78, 0.9), Vector3(sx, 0.04, sz), g)
			var v1 = m.kvader(0.06, 0.45, 0.06, w, Vector3(sx - sign(sx) * 0.14, 2.1, sz), g)
			v1.rotation.z = sign(sx) * 0.78
			var v2 = m.kvader(0.06, 0.45, 0.06, w, Vector3(sx, 2.1, sz - sign(sz) * 0.14), g)
			v2.rotation.x = -sign(sz) * 0.78
	m.kvader(2.7, 0.1, 0.12, w, Vector3(0, 2.32, -1.0), g)
	m.kvader(2.7, 0.1, 0.12, w, Vector3(0, 2.32, 1.0), g)
	m.kvader(0.12, 0.1, 2.3, w, Vector3(-1.2, 2.32, 0), g)
	m.kvader(0.12, 0.1, 2.3, w, Vector3(1.2, 2.32, 0), g)
	var krytina = f("weathered_brown_planks", Vector2(2, 1), Color(0.75, 0.4, 0.33))
	var str1 = m.kvader(2.9, 0.06, 1.45, krytina, Vector3(0, 2.62, 0.56), g)
	str1.rotation.x = 0.45
	var str2 = m.kvader(2.9, 0.06, 1.45, krytina, Vector3(0, 2.62, -0.56), g)
	str2.rotation.x = -0.45
	m.kvader(2.95, 0.1, 0.1, w, Vector3(0, 2.94, 0), g)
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
	m.kvader(2.4, 0.06, 0.08, w, Vector3(0, 0.9, -1.0), g)
	m.kvader(0.08, 0.06, 2.0, w, Vector3(-1.2, 0.9, 0), g)
	m.kvader(0.08, 0.06, 2.0, w, Vector3(1.2, 0.9, 0), g)
	var xx := -1.05
	while xx < 1.1:
		m.kvader(0.04, 0.85, 0.04, w, Vector3(xx, 0.45, -1.0), g)
		xx += 0.15
	var zz := -0.85
	while zz < 0.9:
		m.kvader(0.04, 0.85, 0.04, w, Vector3(-1.2, 0.45, zz), g)
		m.kvader(0.04, 0.85, 0.04, w, Vector3(1.2, 0.45, zz), g)
		zz += 0.15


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
	# monitor a stojan na mikrofón
	TV.rb(g, 0.42, 0.26, 0.3, 0.03, TV.plast(0x1d1f22, 0.5, 0.2), Vector3(-1.2, 0.53, 0.25)).rotation.x = -0.5
	TV.cy(g, 0.11, 0.12, 0.02, TV.kov(0x2a2c30, 0.4), Vector3(0.3, 0.41, 0.1))
	TV.cy(g, 0.008, 0.008, 1.3, TV.kov(0x2a2c30, 0.35), Vector3(0.3, 1.06, 0.1))
	TV.cy(g, 0.022, 0.016, 0.1, TV.kov(0x3a3d42, 0.3), Vector3(0.3, 1.74, 0.13), Vector3(-0.6, 0, 0))
	m.pevny(g)


func curtain(x0: float, x1: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var x := x0
	var k := 0
	while x < x1:
		var farba := Color.hex(0x6d1420ff) if k % 2 else Color.hex(0x821a28ff)
		var p = m.valec(0.13, 2.5, f("velour_velvet", Vector2(0.3, 2), farba), Vector3(x + 0.11, 1.62, -D + 0.24 + (k % 2) * 0.05))
		(p.mesh as CylinderMesh).radial_segments = 10
		p.scale = Vector3(1, 1, 0.45)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x += 0.22
		k += 1
	# zásteny (lambrekýn) so zlatým strapcom
	m.kvader(x1 - x0 + 0.1, 0.3, 0.14, f("velour_velvet", Vector2(3, 0.3), Color.hex(0x5a0f19ff)), Vector3((x0 + x1) / 2, 2.85, -D + 0.33))
	m.kvader(x1 - x0 + 0.1, 0.04, 0.15, c(0xc9a64a, 0.4, 0.5), Vector3((x0 + x1) / 2, 2.69, -D + 0.33))


func rtable(x: float, z: float) -> void:
	var g = m.skupina(Vector3(x, 0, z))
	var cl := f("fabric_086", Vector2(1.5, 1.5), Color(0.95, 0.94, 0.9))
	var v = m.valec(0.54, 0.72, cl, Vector3(0, 0.37, 0), g)
	(v.mesh as CylinderMesh).top_radius = 0.52
	(v.mesh as CylinderMesh).radial_segments = 48
	var v2 = m.valec(0.5, 0.04, cl, Vector3(0, 0.75, 0), g)
	(v2.mesh as CylinderMesh).radial_segments = 48
	var dk = preload("res://skripty/dekor.gd").new(m)
	for i in 4:
		var u := i * TAU / 4 + 0.35
		# stolička sedadlom k stolu (dedinská stolička sedí smerom k −Z, preto otočená o PI)
		var st = m.skupina(Vector3(cos(u) * 0.8, 0, sin(u) * 0.8), -u - PI / 2 + PI + randf_range(-0.12, 0.12), g)
		dk._stolicka(st, Color(0.5, 0.33, 0.2))
		preload("res://skripty/postava.gd")._zluc_uzol(st)
		m.pevny(st)   # každá stolička zvlášť, aby sa dalo prejsť pomedzi ne
	m.pevny(v)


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
	gula.mesh = st.commit()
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

func bathtub(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z))
	var sm := TV.plast(0xf7f6f2, 0.15, 0.8)
	var vn := TV.plast(0xeef2f3, 0.1, 0.8)
	# dutá vaňa: steny so zaoblenou hranou, dno a vnútro
	TV.rb(g, 1.7, 0.58, 0.1, 0.045, sm, Vector3(0, 0.29, 0.33))
	TV.rb(g, 1.7, 0.58, 0.1, 0.045, sm, Vector3(0, 0.29, -0.33))
	TV.rb(g, 0.12, 0.58, 0.58, 0.045, sm, Vector3(0.79, 0.29, 0))
	TV.rb(g, 0.12, 0.58, 0.58, 0.045, sm, Vector3(-0.79, 0.29, 0))
	TV.rb(g, 1.5, 0.2, 0.58, 0.08, vn, Vector3(0, 0.12, 0))
	# odtok a batéria
	TV.cy(g, 0.03, 0.03, 0.006, TV.kov(0xd8dde2, 0.15), Vector3(0.6, 0.222, 0), Vector3.ZERO, 20)
	TV.cy(g, 0.022, 0.026, 0.14, TV.kov(0xd8dde2, 0.15), Vector3(-0.79, 0.65, -0.24))
	TV.cy(g, 0.013, 0.013, 0.14, TV.kov(0xd8dde2, 0.15), Vector3(-0.73, 0.71, -0.24), Vector3(0, 0, PI / 2))
	TV.rb(g, 0.05, 0.03, 0.08, 0.012, TV.kov(0xd8dde2, 0.15), Vector3(-0.79, 0.735, -0.24))
	# sprcha v držiaku
	TV.cy(g, 0.02, 0.028, 0.22, TV.plast(0xe9e9e6, 0.3, 0.3), Vector3(-0.79, 0.86, -0.3), Vector3(0.25, 0, 0))
	TV.cy(g, 0.04, 0.04, 0.03, TV.kov(0xc3c9ce, 0.2), Vector3(-0.79, 0.98, -0.27), Vector3(0.25, 0, 0))
	m.pevny(g)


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
	# zverák na ľavom rohu
	var zv := TV.kov(0x2f5a3a, 0.45)
	TV.rb(g, 0.16, 0.08, 0.14, 0.015, zv, Vector3(-1.0, 0.95, 0.24))
	TV.rb(g, 0.16, 0.09, 0.05, 0.01, zv, Vector3(-1.0, 1.03, 0.2))
	TV.rb(g, 0.16, 0.09, 0.05, 0.01, zv, Vector3(-1.0, 1.03, 0.32))
	TV.cy(g, 0.01, 0.01, 0.22, TV.kov(0xc3c9ce, 0.25), Vector3(-1.0, 1.0, 0.43), Vector3(PI / 2, 0, 0), 10)
	TV.cy(g, 0.008, 0.008, 0.2, TV.kov(0xc3c9ce, 0.25), Vector3(-1.0, 1.0, 0.54), Vector3(0, 0, PI / 2), 8)
	# zadná doska a lampa
	TV.rb(g, dl, 0.5, 0.025, 0.01, f("chipboard_004", Vector2(2, 0.5), Color(0.9, 0.86, 0.8)), Vector3(0, 1.16, -0.34))
	var vyb := [["vrtacka", Vector3(-0.6, 0.91, 0), Vector3(0.3, 0.25, 0.1)], ["multimeter", Vector3(-0.1, 0.91, 0.1), Vector3(0.09, 0.04, 0.17)], ["klieste", Vector3(0.25, 0.91, 0.05), Vector3(0.2, 0.03, 0.08)], ["skrutkovace", Vector3(0.75, 0.91, 0.0), Vector3(0.22, 0.05, 0.18)]]
	for v in vyb:
		var p = m.skupina(v[1], 0.0, g)
		m.model_do(v[0], p, v[2])
	m.pevny(g)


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
	var kov := TV.kov(0xb9bec4, 0.3)
	var hak := func(x: float, yy: float):
		TV.cy(g, 0.004, 0.004, 0.05, kov, Vector3(x, yy, 0.04), Vector3(PI / 2, 0, 0), 8)
	# kladivo
	hak.call(-0.35, 0.2)
	TV.rb(g, 0.035, 0.3, 0.025, 0.008, TV.mat(0x9a6b3e, 0.6), Vector3(-0.35, 0.03, 0.06))
	TV.rb(g, 0.13, 0.04, 0.035, 0.006, TV.kov(0x5a5f66, 0.35), Vector3(-0.35, 0.2, 0.06))
	# kliešte
	hak.call(-0.15, 0.2)
	for s0 in [-1, 1]:
		var r := TV.rb(g, 0.02, 0.2, 0.012, 0.006, TV.plast(0xc8302a, 0.4, 0.2), Vector3(-0.15 + s0 * 0.025, 0.02, 0.055))
		r.rotation.z = s0 * 0.12
	TV.rb(g, 0.04, 0.07, 0.014, 0.008, kov, Vector3(-0.15, 0.17, 0.055))
	# skrutkovače
	for k in 3:
		var x := 0.05 + k * 0.07
		hak.call(x, 0.2)
		TV.cy(g, 0.016, 0.018, 0.1, TV.plast([0xf1d220, 0x2f6fd0, 0xc8302a][k], 0.4, 0.2), Vector3(x, 0.12, 0.06), Vector3.ZERO, 12)
		TV.cy(g, 0.004, 0.004, 0.12, kov, Vector3(x, 0.01, 0.06), Vector3.ZERO, 8)
	# kľúče
	for k in 4:
		var x := 0.33 + k * 0.035
		TV.rb(g, 0.014, 0.14 + k * 0.02, 0.005, 0.004, kov, Vector3(x, 0.12 - k * 0.01, 0.05))
	# zvitok izolačky
	TV.cy(g, 0.04, 0.04, 0.02, TV.plast(0x1d1f22, 0.4, 0.3), Vector3(0.38, -0.2, 0.05), Vector3(PI / 2, 0, 0), 20)
	TV.cy(g, 0.04, 0.04, 0.02, TV.plast(0x2f6fd0, 0.4, 0.3), Vector3(0.28, -0.2, 0.05), Vector3(PI / 2, 0, 0), 20)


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
		TV.rb(g, 0.12, 0.05, 0.004, 0.004, TV.mat(0xeceae3, 0.6), Vector3(0, 1.35, 0.244))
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
	var farby := [Color(1, 1, 0.8), Color(0.85, 0.95, 1), Color(1, 0.88, 0.88), Color(1, 1, 1)]
	for i in 6:
		m.kvader(0.18, 0.22, 0.003, c(farby[i % 4].to_rgba32() >> 8, 0.9), Vector3(-0.4 + (i % 3) * 0.3, 0.15 - (i / 3) * 0.3, 0.022), g)


# --- stajňa ------------------------------------------------------------------------

func hay(x: float, z: float, st: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var sl = f("withered_grass", Vector2(1, 1), Color(1, 0.9, 0.6))
	if sl is StandardMaterial3D:
		sl = sl.duplicate()
		sl.uv1_triplanar = true
		sl.uv1_scale = Vector3(1.6, 1.6, 1.6)
		sl.roughness = 1.0
	var spag := TV.mat(0x8a5a2a, 0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 100 + z * 10)
	for k in int(st):
		var g = m.skupina(Vector3(x, k * 0.46, z), rng.randf_range(-0.1, 0.1))
		TV.rb(g, 1.0, 0.45, 0.5, 0.06, sl, Vector3(0, 0.225, 0))
		# motúzy okolo balíka
		for sx in [-0.25, 0.25]:
			TV.bx(g, Vector3(0.012, 0.462, 0.012), spag, Vector3(sx, 0.225, 0.252))
			TV.bx(g, Vector3(0.012, 0.462, 0.012), spag, Vector3(sx, 0.225, -0.252))
			TV.bx(g, Vector3(0.012, 0.012, 0.51), spag, Vector3(sx, 0.457, 0))
		# vytŕčajúce steblá
		for i in 10:
			var st2 := TV.bx(g, Vector3(0.006, 0.006, rng.randf_range(0.06, 0.14)), TV.mat(0xd9be6a, 0.9), Vector3(rng.randf_range(-0.48, 0.48), rng.randf_range(0.05, 0.44), 0.26 * (1 if i % 2 == 0 else -1)))
			st2.rotation = Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.8, 0.8), 0)
		m.pevny(g)


func trough(x: float, z: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g = m.skupina(Vector3(x, 0, z), PI / 2)
	var gm = f("metal_009", Vector2(1.5, 0.5), Color(0.62, 0.66, 0.7), true)
	# pozinkované koryto so zahnutým okrajom na nožičkách
	TV.rb(g, 1.8, 0.04, 0.5, 0.015, gm, Vector3(0, 0.1, 0))
	for sz in [-0.23, 0.23]:
		TV.rb(g, 1.8, 0.42, 0.03, 0.012, gm, Vector3(0, 0.3, sz))
		TV.cy(g, 0.018, 0.018, 1.82, gm, Vector3(0, 0.515, sz), Vector3(0, 0, PI / 2), 10)
	for sx in [-0.885, 0.885]:
		TV.rb(g, 0.03, 0.42, 0.5, 0.012, gm, Vector3(sx, 0.3, 0))
	for sx in [-0.7, 0.7]:
		TV.rb(g, 0.06, 0.1, 0.56, 0.01, TV.kov(0x4a4e53, 0.5), Vector3(sx, 0.05, 0))
	# voda
	var voda := StandardMaterial3D.new()
	voda.albedo_color = Color(0.16, 0.22, 0.2, 0.85)
	voda.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	voda.roughness = 0.02
	voda.metallic = 0.2
	var v := TV.bx(g, Vector3(1.74, 0.004, 0.44), voda, Vector3(0, 0.42, 0))
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# plavákový ventil na konci
	TV.cy(g, 0.02, 0.02, 0.3, TV.kov(0xb9bec4, 0.3), Vector3(0.8, 0.55, -0.2))
	TV.cy(g, 0.012, 0.012, 0.18, TV.kov(0xb9bec4, 0.3), Vector3(0.72, 0.68, -0.2), Vector3(0, 0, PI / 2))
	var pl := MeshInstance3D.new()
	var ps := SphereMesh.new()
	ps.radius = 0.05
	ps.height = 0.1
	pl.mesh = ps
	pl.material_override = TV.plast(0xe8705f, 0.4, 0.3)
	pl.position = Vector3(0.6, 0.43, -0.2)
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
		TV.napis(g, JZ.t("HASIACI\nPRÍSTROJ"), 0.2, 0.03, Color(0, 0, 0, 0), Color.WHITE, Vector3(0, 1.4, 0.007), 30)
		return
	TV.lathe(g, [[0.0, 0.0], [0.075, 0.0], [0.08, 0.02], [0.08, 0.5], [0.06, 0.56], [0.025, 0.58], [0.0, 0.58]], TV.plast(0xc8282a, 0.3, 0.6), Vector3(0, 0.45, 0.1), Vector3.ZERO, 28)
	TV.cy(g, 0.022, 0.022, 0.06, TV.mat(0x1d1f22, 0.5), Vector3(0, 1.06, 0.1), Vector3.ZERO, 12)
	TV.rb(g, 0.12, 0.02, 0.03, 0.006, TV.mat(0x1d1f22, 0.5), Vector3(0.03, 1.1, 0.1))
	TV.cy(g, 0.012, 0.012, 0.35, TV.mat(0x1d1f22, 0.6), Vector3(0.07, 0.9, 0.12), Vector3(0, 0, 0.12), 8)
	TV.rb(g, 0.11, 0.16, 0.002, 0.006, TV.mat(0xf4f1e8, 0.6), Vector3(0, 0.72, 0.181)).rotation.x = 0
	TV.napis(g, JZ.t("PRÁŠKOVÝ\n6 kg"), 0.1, 0.022, Color(0, 0, 0, 0), Color(0.15, 0.15, 0.15), Vector3(0, 0.72, 0.183), 28)
	# značka nad prístrojom
	TV.rb(g, 0.22, 0.22, 0.004, 0.01, TV.mat(0xc8282a, 0.5), Vector3(0, 1.4, 0.004))
	TV.napis(g, JZ.t("HASIACI\nPRÍSTROJ"), 0.2, 0.03, Color(0, 0, 0, 0), Color.WHITE, Vector3(0, 1.4, 0.007), 30)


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
	TV.napis(g, JZ.t("POZOR!\nELEKTRICKÉ\nZARIADENIE"), 0.3, 0.045, Color(0, 0, 0, 0), Color(0.1, 0.1, 0.1), Vector3(0, -0.13, 0.009), 30)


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
		_hodiny(1.3, 2.05)
