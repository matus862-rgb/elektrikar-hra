extends RefCounted
## Stred námestia: stará lipa so zvyškom jesenného lístia, okolo kmeňa osemhranná lavica, na dlažbe
## opadané listy a liatinové parkové lavičky. Korunu zospodu osvetľujú dva zemné reflektory.

const TV := preload("res://skripty/tvary.gd")
const PR := preload("res://skripty/pristroje.gd")
const STRED := Vector3(12.5, 0, -13.0)
const VYSKA := 8.6                  # výška lipy
const KORUNA := 3.7                 # polomer koruny
const DLAZBA := 0.1                 # výška dlažby námestia


static func postav(d) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	_lipa(d, rng)
	_ohrada(d)
	_listy_na_zemi(d, rng)
	_padajuce(d)
	for a in [0.35, 0.35 + PI / 2, 0.35 + PI, 0.35 + 3 * PI / 2]:
		var q: Vector3 = STRED + Vector3(cos(a), 0, sin(a)) * 5.2 + Vector3(0, DLAZBA, 0)
		var s: Node3D = d.skupina(q, atan2(-cos(a), -sin(a)))
		parkova_lavicka(d, s)
		d.pevne.append(AABB(q - Vector3(0.85, DLAZBA, 0.85), Vector3(1.7, 0.95, 1.7)))
	d.pevne.append(AABB(STRED - Vector3(0.42, 0, 0.42), Vector3(0.84, 3.0, 0.84)))
	d.pevne.append(AABB(STRED - Vector3(1.3, 0, 1.3), Vector3(2.6, 0.55, 2.6)))


static func _lipa(d, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# kmeň pokračuje ako mierne zvlnený vodca až do vrcholca, z neho vyrastajú hlavné konáre; koruna je vajcovitá
	var os := []
	var x := Vector3.ZERO
	for i in 10:
		os.append(x)
		x += Vector3(rng.randf_range(-0.13, 0.13) * (0.4 if i < 2 else 1.0), VYSKA / 9.0, rng.randf_range(-0.13, 0.13) * (0.4 if i < 2 else 1.0))
	var hrubka := func(y: float) -> float: return lerpf(0.36, 0.035, pow(clampf(y / VYSKA, 0.0, 1.0), 0.72))
	for i in 9:
		var o0: Vector3 = (os[i + 1] - os[maxi(0, i - 1)]).normalized()
		var o1: Vector3 = (os[mini(9, i + 2)] - os[i]).normalized()
		d._valcek(st, os[i], os[i + 1], hrubka.call(os[i].y), hrubka.call(os[i + 1].y), 14 if i < 4 else 9, o0, o1)
	d._konce = []
	var az := rng.randf() * TAU
	for i in 19:
		var t := i / 18.0
		var y := lerpf(2.7, VYSKA * 0.9, pow(t, 0.9))
		var na := clampi(int(y / VYSKA * 9.0), 0, 8)
		var od: Vector3 = (os[na] as Vector3).lerp(os[na + 1], y / VYSKA * 9.0 - na)
		az += 2.4 + rng.randf_range(-0.35, 0.35)
		# polomer koruny v tejto výške: dole široká, hore sa zužuje
		var sir := KORUNA * sin(PI * pow(clampf((y - 1.5) / (VYSKA + 0.9 - 1.5), 0.0, 1.0), 0.62)) * rng.randf_range(0.86, 1.1)
		var zdvih := lerpf(0.28, 1.3, t)
		var smer := Vector3(cos(az), zdvih, sin(az)).normalized()
		d._konar(st, od, smer, maxf(0.55, sir * 0.5), minf(hrubka.call(y) * 0.62, 0.12), 2, rng)
	d._konce.append([os[9], Vector3.UP])
	var konce: Array = d._konce
	d._konce = null
	# rozšírené korene pri zemi
	for i in 7:
		var u := TAU * i / 7.0 + rng.randf_range(-0.2, 0.2)
		var v := Vector3(cos(u), 0, sin(u))
		d._valcek(st, v * 0.1 + Vector3(0, 0.62, 0), v * rng.randf_range(0.46, 0.58) + Vector3(0, -0.04, 0), 0.24, 0.13, 9)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
	mi.material_override = d._svet("bark_brown_02", 0.8, Color(0.62, 0.55, 0.48))
	mi.position = STRED + Vector3(0, DLAZBA, 0)
	d.add_child(mi)
	# lístie: karty s vetvičkami na koncoch konárov; normály od stredu koruny, aby sa koruna svietila ako objem
	var kr := SurfaceTool.new()
	kr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stred := Vector3.ZERO
	for k in konce:
		stred += k[0]
	stred /= maxf(1.0, konce.size())
	for k in konce:
		if rng.randf() < 0.1:
			continue            # tu už lístie opadalo
		var o: Vector3 = k[0]
		for i in 4:
			var smer := ((k[1] as Vector3) + Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.55, 0.35), rng.randf_range(-0.9, 0.9))).normalized()
			_karta(kr, o - (k[1] as Vector3) * rng.randf_range(0.0, 0.5), smer, rng.randf_range(0.75, 1.1), rng.randf() * PI, stred, rng.randf_range(0.72, 1.12))
	var lm := MeshInstance3D.new()
	lm.mesh = preload("res://skripty/polia.gd").hotovo(kr)
	lm.material_override = _listie_mat(d)
	lm.position = mi.position
	d.add_child(lm)


static func _karta(st: SurfaceTool, z: Vector3, smer: Vector3, dl: float, natoc: float, stred: Vector3, odt: float) -> void:
	var bok := smer.cross(Vector3.UP if absf(smer.y) < 0.95 else Vector3.RIGHT).normalized().rotated(smer, natoc) * dl * 0.5
	var ohyb := smer * dl * 0.5
	var b := [z - bok, z + bok, z + ohyb - bok, z + ohyb + bok, z + ohyb + (ohyb + Vector3.DOWN * dl * 0.12) - bok, z + ohyb + (ohyb + Vector3.DOWN * dl * 0.12) + bok]
	var uv := [Vector2(0, 0), Vector2(0, 1), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(1, 0), Vector2(1, 1)]
	for strana in 2:
		for tr in [[0, 2, 1], [1, 2, 3], [2, 4, 3], [3, 4, 5]]:
			for k in (tr if strana == 0 else [tr[0], tr[2], tr[1]]):
				st.set_normal(((b[k] - stred).normalized() * 0.85 + Vector3.UP * 0.35).normalized())
				st.set_uv(uv[k])
				st.set_color(Color(odt * 0.98, odt * 1.06, odt * 0.8))
				st.add_vertex(b[k])


static func _listie_mat(d) -> Material:
	return d._m("lipa_listie", func():
		var m: ShaderMaterial = (d._ihlicie_mat() as ShaderMaterial).duplicate()
		m.set_shader_parameter("tex", d._textura_listia("res://textury/lipa_vetva.png"))
		m.set_shader_parameter("podsvit", Color(0.36, 0.22, 0.06))
		m.set_shader_parameter("hrana", 0.3)
		return m)


## Osemhranná lavica okolo kmeňa a dva zemné reflektory.
static func _ohrada(d) -> void:
	var g: Node3D = d.skupina(STRED + Vector3(0, DLAZBA, 0), 0.0)
	var dr: Material = d._svet("weathered_brown_planks", 0.7, Color(0.95, 0.74, 0.52))
	var kov := TV.kov(0x2a2d31, 0.55)
	# hlina pri kmeni v žulovom obrubníku
	TV.cy(g, 0.86, 0.86, 0.05, d._svet("brown_mud_03", 1.0, Color(0.5, 0.42, 0.34)) if preload("res://skripty/zdroje.gd").ma_sadu("brown_mud_03") else TV.mat(0x2f261d, 1.0), Vector3(0, 0.02, 0), Vector3.ZERO, 32)
	TV.lathe(g, [[0.86, 0.0], [0.86, 0.09], [0.875, 0.1], [0.965, 0.1], [0.98, 0.09], [0.98, 0.0]], d._svet("concrete_floor_worn_001", 0.8, Color(0.7, 0.7, 0.69)), Vector3.ZERO, Vector3.ZERO, 32)
	for k in 8:
		var s := Node3D.new()
		g.add_child(s)
		s.rotation.y = TAU * k / 8.0
		for i in 4:
			var r := 0.86 + i * 0.115
			TV.rb(s, 2.0 * r * tan(PI / 8.0) - 0.016, 0.034, 0.1, 0.006, dr, Vector3(0, 0.45, r))
		# opierka zo zvislých lát pri kmeni
		TV.rb(s, 2.0 * 0.76 * tan(PI / 8.0) - 0.02, 0.09, 0.028, 0.006, dr, Vector3(0, 0.86, 0.74))
		TV.rb(s, 2.0 * 0.78 * tan(PI / 8.0) - 0.02, 0.09, 0.028, 0.006, dr, Vector3(0, 0.7, 0.765))
		# liatinová noha na každom rohu osemhranu
		var n := Node3D.new()
		s.add_child(n)
		n.rotation.y = PI / 8.0
		var c := cos(PI / 8.0)
		TV.rb(n, 0.045, 0.03, 0.46, 0.006, kov, Vector3(0, 0.42, 1.04 / c))
		TV.rb(n, 0.045, 0.42, 0.045, 0.006, kov, Vector3(0, 0.21, 1.2 / c))
		TV.rb(n, 0.045, 0.94, 0.04, 0.006, kov, Vector3(0, 0.47, 0.79 / c))
	TV.zluc(g)
	TV.tien_zem(g, 2.3, 2.3, Vector3.ZERO, 0.6)
	for u in [0.55, 0.55 + PI * 0.92]:
		var p := STRED + Vector3(sin(u) * 2.5, DLAZBA, cos(u) * 2.5)
		var r: Node3D = d.skupina(p, u + PI)
		TV.lathe(r, [[0.0, 0.0], [0.11, 0.0], [0.11, 0.012], [0.03, 0.02], [0.022, 0.03], [0.022, 0.07], [0.0, 0.07]], kov, Vector3.ZERO, Vector3.ZERO, 24)
		var h := Node3D.new()
		r.add_child(h)
		h.position = Vector3(0, 0.13, 0)
		h.rotation.x = 0.5
		TV.lathe(h, [[0.0, -0.09], [0.05, -0.088], [0.07, -0.07], [0.078, 0.05], [0.088, 0.06], [0.088, 0.085], [0.08, 0.088], [0.074, 0.066], [0.0, 0.062]], kov, Vector3.ZERO, Vector3.ZERO, 28)
		TV.cy(h, 0.072, 0.072, 0.004, d._ziari(Color(1.0, 0.86, 0.62), 5.0), Vector3(0, 0.068, 0), Vector3.ZERO, 28)
		var l := SpotLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.62)
		l.light_energy = 4.2
		l.spot_range = 13.0
		l.spot_angle = 40.0
		l.spot_angle_attenuation = 0.8
		l.spot_attenuation = 0.7
		l.shadow_enabled = false
		l.position = Vector3(0, 0.1, 0)
		l.rotation.x = PI / 2
		h.add_child(l)


## Parková lavička: dve liatinové bočnice s oblúkmi a drevené laty (predok smeruje do +Z).
static func parkova_lavicka(d, g: Node3D) -> void:
	var dr: Material = d._svet("weathered_brown_planks", 0.7, Color(0.95, 0.74, 0.52))
	var kov := TV.kov(0x23262a, 0.5)
	for sx in [-0.66, 0.66]:
		var o := func(z: float, y: float) -> Vector3: return Vector3(sx, y, z)
		# predná noha s oblúkom do podrúčky, zadná noha až po opierku
		PR.drot(g, [o.call(0.27, 0.0), o.call(0.235, 0.05), o.call(0.215, 0.2), o.call(0.235, 0.36), o.call(0.25, 0.5), o.call(0.235, 0.61), o.call(0.17, 0.655), o.call(0.02, 0.65), o.call(-0.17, 0.635)], 0.017, kov, 8)
		PR.drot(g, [o.call(-0.3, 0.0), o.call(-0.255, 0.06), o.call(-0.2, 0.22), o.call(-0.165, 0.4), o.call(-0.185, 0.6), o.call(-0.25, 0.86)], 0.017, kov, 8)
		PR.drot(g, [o.call(0.235, 0.385), o.call(0.08, 0.385), o.call(-0.06, 0.375), o.call(-0.165, 0.385)], 0.015, kov, 8)
		PR.drot(g, [o.call(0.215, 0.18), o.call(0.1, 0.275), o.call(0.02, 0.29), o.call(-0.08, 0.27), o.call(-0.195, 0.2)], 0.011, kov, 7)
		# závitnica pod podrúčkou
		var z := []
		for i in 16:
			var u := i / 15.0 * TAU * 1.35
			var r := 0.062 * (1.0 - i / 19.0)
			z.append(o.call(0.1 + cos(u) * r, 0.545 + sin(u) * r))
		PR.drot(g, z, 0.007, kov, 6)
		for q in [0.27, -0.3]:
			TV.cy(g, 0.032, 0.036, 0.014, kov, Vector3(sx, 0.007, q), Vector3.ZERO, 16)
	for i in 5:
		TV.rb(g, 1.5, 0.028, 0.072, 0.007, dr, Vector3(0, 0.41 - 0.004 * absf(i - 1.5), 0.205 - i * 0.083))
	for i in 4:
		var l := TV.rb(g, 1.5, 0.072, 0.026, 0.007, dr, Vector3(0, 0.525 + i * 0.09, -0.155 - i * 0.021))
		l.rotation.x = -0.22
	for sx in [-0.66, 0.66]:
		for i in 5:
			TV.cy(g, 0.008, 0.008, 0.004, kov, Vector3(sx, 0.426 - 0.004 * absf(i - 1.5), 0.205 - i * 0.083), Vector3.ZERO, 10)
	TV.zluc(g)
	TV.tien_zem(g, 1.4, 0.5, Vector3(0, 0, -0.02), 0.6)


static func _list_mesh(k: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u0 := Vector2(0.5 * (k % 2), 0.5 * (k / 2))
	# list je jemne prehnutý pozdĺž stredu
	var b := [Vector3(-0.5, 0.05, -0.5), Vector3(-0.5, 0.0, 0.0), Vector3(-0.5, 0.05, 0.5), Vector3(0.5, 0.09, -0.5), Vector3(0.5, 0.03, 0.0), Vector3(0.5, 0.09, 0.5)]
	var uv := [Vector2(0, 0), Vector2(0, 0.25), Vector2(0, 0.5), Vector2(0.5, 0), Vector2(0.5, 0.25), Vector2(0.5, 0.5)]
	for i in [0, 3, 1, 1, 3, 4, 1, 4, 2, 2, 4, 5]:
		st.set_normal(Vector3.UP)
		st.set_uv(u0 + uv[i])
		st.add_vertex(b[i])
	return preload("res://skripty/polia.gd").hotovo(st)


static func _list_mat(d) -> StandardMaterial3D:
	return d._m("lipa_list", func():
		var m := StandardMaterial3D.new()
		m.albedo_texture = d._textura_listia("res://textury/lipa_listy.png")
		m.albedo_color = Color(0.8, 0.76, 0.7)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.7
		return m)


static func _listy_na_zemi(d, rng: RandomNumberGenerator) -> void:
	for k in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _list_mesh(k)
		mm.instance_count = 210
		for i in mm.instance_count:
			var u := rng.randf() * TAU
			var r := 0.95 + 8.0 * pow(rng.randf(), 1.7)
			# vietor ich naviał viac na východ
			var p := STRED + Vector3(cos(u) * r + r * 0.12, 0, sin(u) * r)
			p.y = DLAZBA + 0.004 + rng.randf() * 0.004 if r > 1.45 else (DLAZBA + 0.055 if r < 0.0 else DLAZBA + 0.004)
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, rng.randf_range(-0.12, 0.12)))
			mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.085, 0.13)), p))
		var x := MultiMeshInstance3D.new()
		x.multimesh = mm
		x.material_override = _list_mat(d)
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x.visibility_range_end = 34.0
		d.add_child(x)


## Občas sa z koruny uvoľní list a kolísavo padá na dlažbu.
static func _padajuce(d) -> void:
	var p := GPUParticles3D.new()
	p.name = "PadajuceListy"
	p.amount = 9
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.visibility_aabb = AABB(Vector3(-6, -7, -6), Vector3(12, 9, 12))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(2.8, 0.9, 2.8)
	m.direction = Vector3(0.3, -1, 0.1)
	m.spread = 25.0
	m.initial_velocity_min = 0.45
	m.initial_velocity_max = 0.75
	m.gravity = Vector3(0.05, -0.05, 0.0)
	m.damping_min = 0.0
	m.damping_max = 0.05
	m.particle_flag_rotate_y = true
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.angular_velocity_min = -140.0
	m.angular_velocity_max = 140.0
	m.scale_min = 0.085
	m.scale_max = 0.125
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.5
	m.turbulence_noise_scale = 1.6
	m.turbulence_influence_min = 0.04
	m.turbulence_influence_max = 0.1
	p.process_material = m
	p.draw_pass_1 = _list_mesh(0)
	p.material_override = _list_mat(d)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = STRED + Vector3(0, 4.8, 0)
	d.add_child(p)
