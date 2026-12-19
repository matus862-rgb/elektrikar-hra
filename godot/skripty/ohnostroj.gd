extends Node3D
## Ohňostroj nad Lipovcom (záverečná oslava): rakety so svetielkujúcou stopou, rozprsk farebných
## iskier (guľa, zlatá vŕba, prsteň, praskajúce biele hviezdičky), záblesk, ktorý na chvíľu
## rozsvieti celú dedinu aj hmlu, a zvuk – svist rakety, rana a praskanie (rana dobieha
## s oneskorením podľa vzdialenosti, ako naozaj).

const FARBY := [Color(1.0, 0.22, 0.16), Color(1.0, 0.75, 0.28), Color(0.3, 1.0, 0.42), Color(0.32, 0.58, 1.0),
	Color(0.95, 0.95, 1.0), Color(0.86, 0.36, 1.0), Color(1.0, 0.48, 0.12), Color(0.2, 0.95, 0.95)]
const ZVUK := 343.0   # rýchlosť zvuku (m/s)

var hra
var odpal := Rect2(-6.0, -58.0, 34.0, 8.0)   # kde sa rakety odpaľujú (x, z, šírka, hĺbka)
var vyska := Vector2(17.0, 27.0)
var bezi := false
var max_dt := 0.1          # najdlhší krok (pri záseku nech iskry neodletia); skúšobné snímky dovolia viac
var pocet_vybuchov := 0
var _spustene := false
var finale_za := 70.0      # po koľkých sekundách príde veľké finále (rýchla salva) a koniec
var _cas := 0.0
var _do_dalsej := 0.4
var _rakety: Array = []
var _vybuchy: Array = []
var _iskra_mesh: QuadMesh
var _iskra_mat: StandardMaterial3D
var _stopa_mat: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var posledny_vybuch := Vector3.INF   # kam sa pozerajú ľudia na námestí
var _posledny_cas := -10.0

static var _z_svist: AudioStreamWAV
static var _z_rana: AudioStreamWAV
static var _z_praskanie: AudioStreamWAV


func _ready() -> void:
	_rng.randomize()
	_iskra_mesh = QuadMesh.new()
	_iskra_mesh.size = Vector2(1.1, 1.1)
	var gr := GradientTexture2D.new()
	gr.width = 64
	gr.height = 64
	gr.fill = GradientTexture2D.FILL_RADIAL
	gr.fill_from = Vector2(0.5, 0.5)
	gr.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 1, 1, 1))
	gg.set_color(1, Color(1, 1, 1, 0))
	gg.add_point(0.18, Color(1, 1, 1, 0.95))
	gg.add_point(0.45, Color(1, 1, 1, 0.28))
	gr.gradient = gg
	_iskra_mat = StandardMaterial3D.new()
	_iskra_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_iskra_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_iskra_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_iskra_mat.vertex_color_use_as_albedo = true
	_iskra_mat.albedo_texture = gr
	_iskra_mat.disable_receive_shadows = true
	_iskra_mat.no_depth_test = false
	_iskra_mat.disable_fog = true
	_stopa_mat = _iskra_mat.duplicate()


## Začne strieľať (po príhovore).
func spusti() -> void:
	_spustene = true
	bezi = true
	_cas = 0.0
	_do_dalsej = 0.3


func _process(dt: float) -> void:
	if not _spustene:
		return
	dt = minf(dt, max_dt)
	_cas += dt
	if bezi:
		_do_dalsej -= dt
		if _do_dalsej <= 0.0:
			if _cas > finale_za:
				# finále: salva rakiet za sebou, potom ticho
				for i in 9:
					get_tree().create_timer(i * 0.16).timeout.connect(_vystrel)
				bezi = false
			else:
				_vystrel()
				# občas dve naraz
				if _rng.randf() < 0.28:
					get_tree().create_timer(_rng.randf_range(0.08, 0.3)).timeout.connect(_vystrel)
				_do_dalsej = _rng.randf_range(0.7, 1.7)
	_hyb_rakety(dt)
	_hyb_vybuchy(dt)
	if not bezi and _rakety.is_empty() and _vybuchy.is_empty() and _cas > finale_za + 2.0:
		queue_free()


func _kamera() -> Camera3D:
	return get_viewport().get_camera_3d()


# --- rakety -----------------------------------------------------------------------------

func _vystrel() -> void:
	if not is_inside_tree():
		return
	var start := Vector3(odpal.position.x + _rng.randf() * odpal.size.x, 0.5, odpal.position.y + _rng.randf() * odpal.size.y)
	var vys := _rng.randf_range(vyska.x, vyska.y)
	var cas := _rng.randf_range(1.15, 1.6)
	var ciel := start + Vector3(_rng.randf_range(-4.0, 4.0), vys, _rng.randf_range(-3.0, 3.0))
	var mm := MultiMeshInstance3D.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = _iskra_mesh
	m.instance_count = 14
	mm.multimesh = m
	mm.material_override = _stopa_mat
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.extra_cull_margin = 60.0
	add_child(mm)
	var druhy := ["gula", "gula", "vrba", "prsten", "praskanie", "dvojfarebna"]
	_rakety.append({"mm": mm, "start": start, "ciel": ciel, "t": 0.0, "cas": cas, "stopa": [], "druh": druhy[_rng.randi() % druhy.size()],
		"farba": FARBY[_rng.randi() % FARBY.size()], "farba2": FARBY[_rng.randi() % FARBY.size()]})
	_zvuk(_svist(), start, -8.0, _rng.randf_range(0.9, 1.15))


func _hyb_rakety(dt: float) -> void:
	var kam := _kamera()
	for r in _rakety.duplicate():
		r["t"] += dt
		var x: float = clampf(r["t"] / r["cas"], 0.0, 1.0)
		# spomaľuje (ease-out) a jemne sa kolíše
		var e := 1.0 - pow(1.0 - x, 2.2)
		var p: Vector3 = (r["start"] as Vector3).lerp(r["ciel"], e) + Vector3(sin(r["t"] * 23.0) * 0.06, 0, cos(r["t"] * 19.0) * 0.06)
		var stopa: Array = r["stopa"]
		stopa.push_front(p)
		if stopa.size() > 14:
			stopa.pop_back()
		var mm: MultiMeshInstance3D = r["mm"]
		var m: MultiMesh = mm.multimesh
		var bz: Basis = kam.global_transform.basis if kam else Basis()
		for i in m.instance_count:
			if i < stopa.size():
				var k := 1.0 - float(i) / 14.0
				m.set_instance_transform(i, Transform3D(bz.scaled(Vector3.ONE * (0.6 * k + 0.12)), stopa[i]))
				m.set_instance_color(i, Color(1.0, 0.72, 0.35, 1.0) * (0.5 + 2.6 * k * k))
			else:
				m.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), p))
		if x >= 1.0:
			_rakety.erase(r)
			mm.queue_free()
			_vybuch(p, r)


# --- výbuchy ----------------------------------------------------------------------------

func _vybuch(p: Vector3, r: Dictionary) -> void:
	var druh: String = r["druh"]
	var farba: Color = r["farba"]
	var n := 110
	var rychlost := 15.0
	var zivot := 2.1
	var odpor := 1.5
	var tiaz := 3.2
	match druh:
		"vrba":
			farba = Color(1.0, 0.68, 0.25)
			n = 95
			rychlost = 11.0
			zivot = 3.6
			odpor = 1.05
			tiaz = 2.4
		"prsten":
			n = 80
			rychlost = 17.0
		"praskanie":
			farba = Color(0.98, 0.96, 0.9)
			n = 120
			rychlost = 13.0
			zivot = 2.4
	var mm := MultiMeshInstance3D.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = _iskra_mesh
	m.instance_count = n + 1   # posledná je záblesk v strede
	mm.multimesh = m
	mm.material_override = _iskra_mat
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.extra_cull_margin = 80.0
	add_child(mm)
	var poz := PackedVector3Array()
	var rych := PackedVector3Array()
	var farby := PackedColorArray()
	var zivoty := PackedFloat32Array()
	# prsteň: kruh náhodne naklonený
	var os := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.4, 1.0), _rng.randf_range(-1, 1)).normalized()
	var u := os.cross(Vector3.RIGHT if absf(os.x) < 0.9 else Vector3.FORWARD).normalized()
	var w := os.cross(u)
	for i in n:
		var d: Vector3
		if druh == "prsten":
			var a := TAU * i / n
			d = (u * cos(a) + w * sin(a)) * _rng.randf_range(0.95, 1.05)
		else:
			# rovnomerne po guli (Fibonacciho špirála + trocha náhody)
			var yy := 1.0 - (i + 0.5) / n * 2.0
			var rr := sqrt(maxf(0.0, 1.0 - yy * yy))
			var ph := i * 2.39996 + _rng.randf_range(-0.1, 0.1)
			d = Vector3(cos(ph) * rr, yy, sin(ph) * rr) * _rng.randf_range(0.85, 1.08)
		poz.append(p)
		rych.append(d * rychlost)
		var f: Color = farba
		if druh == "dvojfarebna" and i % 2 == 1:
			f = r["farba2"]
		farby.append(f)
		zivoty.append(zivot * _rng.randf_range(0.75, 1.15))
	var l := OmniLight3D.new()
	l.light_color = farba.lerp(Color.WHITE, 0.25)
	l.omni_range = 80.0
	l.omni_attenuation = 0.9
	l.light_energy = 0.0
	l.shadow_enabled = false
	l.light_volumetric_fog_energy = 3.0
	l.light_specular = 0.3
	add_child(l)
	l.global_position = p
	_vybuchy.append({"mm": mm, "poz": poz, "rych": rych, "farby": farby, "zivoty": zivoty, "t": 0.0, "druh": druh,
		"odpor": odpor, "tiaz": tiaz, "svetlo": l, "max": zivot * 1.15, "stred": p, "farba": farba})
	posledny_vybuch = p
	_posledny_cas = _cas
	pocet_vybuchov += 1
	if hra and hra.argy.has("oslava_hned"):
		print("TEST OHNOSTROJ výbuch %s %s t=%.1f" % [druh, p, _cas])
	var kam := _kamera()
	var dist := kam.global_position.distance_to(p) if kam else 40.0
	var tw := create_tween()
	tw.tween_interval(dist / ZVUK)
	tw.tween_callback(func(): _zvuk(_rana(), p, 2.0, _rng.randf_range(0.85, 1.12)))
	if druh == "praskanie" or druh == "vrba":
		var tw2 := create_tween()
		tw2.tween_interval(dist / ZVUK + 0.5)
		tw2.tween_callback(func(): _zvuk(_praskanie(), p, -2.0, _rng.randf_range(0.9, 1.1)))


func _hyb_vybuchy(dt: float) -> void:
	var kam := _kamera()
	var bz: Basis = kam.global_transform.basis if kam else Basis()
	for v in _vybuchy.duplicate():
		v["t"] += dt
		var t: float = v["t"]
		var mm: MultiMeshInstance3D = v["mm"]
		var m: MultiMesh = mm.multimesh
		var poz: PackedVector3Array = v["poz"]
		var rych: PackedVector3Array = v["rych"]
		var farby: PackedColorArray = v["farby"]
		var zivoty: PackedFloat32Array = v["zivoty"]
		var od := exp(-float(v["odpor"]) * dt)
		var g := Vector3(0, -float(v["tiaz"]) * dt, 0)
		var praska: bool = v["druh"] == "praskanie"
		for i in poz.size():
			rych[i] = rych[i] * od + g
			poz[i] += rych[i] * dt
			var x := t / zivoty[i]
			if x >= 1.0:
				m.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), poz[i]))
				continue
			# prvý okamih biely žiar, potom farba, ku koncu dohasína (vŕba trblieta)
			var jas := pow(1.0 - x, 1.4) * 4.0
			var c: Color = farby[i].lerp(Color(1, 1, 1), clampf(1.0 - t * 6.0, 0.0, 1.0))
			if v["druh"] == "vrba":
				jas *= 0.75 + 0.25 * sin(t * 31.0 + i)
			if praska and x > 0.45:
				jas *= 2.4 if (int(t * 18.0 + i * 7) % 5 == 0) else 0.0
			var vel := 0.85 * (1.0 - 0.5 * x) + (0.5 if t < 0.08 else 0.0)
			m.set_instance_transform(i, Transform3D(bz.scaled(Vector3.ONE * vel), poz[i]))
			m.set_instance_color(i, Color(c.r * jas, c.g * jas, c.b * jas, 1.0))
		v["poz"] = poz
		v["rych"] = rych
		# záblesk v strede rozprsku (prvé tri desatiny sekundy)
		var zb := clampf(1.0 - t / 0.3, 0.0, 1.0)
		var fz: Color = (v["farba"] as Color).lerp(Color.WHITE, 0.5) * (5.0 * zb)
		m.set_instance_transform(poz.size(), Transform3D(bz.scaled(Vector3.ONE * (9.0 * zb + 0.001)), v["stred"]))
		m.set_instance_color(poz.size(), Color(fz.r, fz.g, fz.b, 1.0))
		var l: OmniLight3D = v["svetlo"]
		if is_instance_valid(l):
			l.light_energy = 9.0 * exp(-t * 3.2) * clampf(t * 25.0, 0.0, 1.0)
		if t > float(v["max"]):
			_vybuchy.erase(v)
			mm.queue_free()
			if is_instance_valid(l):
				l.queue_free()


# --- zvuky (vyrobené za behu – žiadne nahrávky s licenciou) ----------------------------------

func _zvuk(s: AudioStreamWAV, p: Vector3, db: float, vyska_t := 1.0) -> void:
	if not is_inside_tree():
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = s
	a.volume_db = db
	a.pitch_scale = vyska_t
	a.unit_size = 40.0
	a.max_distance = 500.0
	a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(a)
	a.global_position = p
	a.finished.connect(a.queue_free)
	a.play()


static func _wav(data: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(data.size() * 2)
	for i in data.size():
		b.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = b
	return s


## Svist rakety: šum, ktorý stúpa a slabne.
static func _svist() -> AudioStreamWAV:
	if _z_svist:
		return _z_svist
	var rate := 22050
	var n := int(rate * 1.3)
	var d := PackedFloat32Array()
	d.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var bp := 0.0
	var lp := 0.0
	var faza := 0.0
	for i in n:
		var t := float(i) / rate
		var x := t / 1.3
		var w := rng.randf_range(-1.0, 1.0)
		# pásmový šum, ktorého výška stúpa
		var k := lerpf(0.08, 0.45, x)
		lp += (w - lp) * k
		bp += (lp - bp) * k * 0.5
		faza += TAU * lerpf(900.0, 2200.0, x) / rate
		var obal := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.75, 1.0, x))
		d[i] = ((lp - bp) * 1.6 + sin(faza) * 0.05) * obal * 0.7
	_z_svist = _wav(d, rate)
	return _z_svist


## Rana: hlboký úder a dozvuk.
static func _rana() -> AudioStreamWAV:
	if _z_rana:
		return _z_rana
	var rate := 22050
	var n := int(rate * 2.2)
	var d := PackedFloat32Array()
	d.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / rate
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.08
		lp2 += (lp - lp2) * 0.05
		var uder := sin(TAU * 52.0 * t * (1.0 - t * 0.25)) * exp(-t * 7.0)
		var dozvuk := lp2 * 3.2 * exp(-t * 2.2)
		var klik := w * exp(-t * 90.0) * 0.6
		d[i] = (uder * 0.75 + dozvuk + klik) * smoothstep(0.0, 0.004, t)
	_z_rana = _wav(d, rate)
	return _z_rana


## Praskanie: rad drobných ostrých lusknutí, ktoré rednú.
static func _praskanie() -> AudioStreamWAV:
	if _z_praskanie:
		return _z_praskanie
	var rate := 22050
	var n := int(rate * 1.8)
	var d := PackedFloat32Array()
	d.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var i := 0
	while i < n:
		var t := float(i) / rate
		var dlzka := int(rate * rng.randf_range(0.0015, 0.004))
		var sila := rng.randf_range(0.3, 1.0) * exp(-t * 1.4)
		for j in dlzka:
			if i + j < n:
				d[i + j] += rng.randf_range(-1.0, 1.0) * sila * exp(-float(j) / dlzka * 3.0)
		i += int(rate * rng.randf_range(0.008, 0.045) * (1.0 + t * 1.5))
	_z_praskanie = _wav(d, rate)
	return _z_praskanie
