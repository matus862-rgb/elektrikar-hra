extends RefCounted
## Zeleň z plochých vetvičiek a listov: tujový plot, guľatá tuja v kvetináči, muškáty. Obrázky sú vlastná kresba.

const TV := preload("res://skripty/tvary.gd")

static var _mat := {}


## Materiál listov: ostro orezané okraje, svetlo mierne presvitá, obe strany rovnako osvetlené, konce sa jemne chvejú.
static func material(obrazok: String, chvenie := 0.004, drsnost := 0.82) -> ShaderMaterial:
	if _mat.has(obrazok):
		return _mat[obrazok]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, depth_draw_opaque;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float chvenie = 0.004;
uniform float drsnost = 0.82;
varying vec3 v_nor;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += vec3(sin(TIME * 1.7 + w.z * 2.1), 0.0, sin(TIME * 2.3 + w.x * 3.0 + w.y * 2.0)) * chvenie * (1.0 - UV.y);
	v_nor = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * COLOR.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	NORMAL = normalize(v_nor);
	ROUGHNESS = drsnost;
	SPECULAR = 0.25;
	BACKLIGHT = c.rgb * 0.12;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", preload("res://skripty/dedina.gd")._textura_listia(obrazok))
	m.set_shader_parameter("chvenie", chvenie)
	m.set_shader_parameter("drsnost", drsnost)
	_mat[obrazok] = m
	return m


static func _siet(st: SurfaceTool, m: Material, rodic: Node3D, p := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Listie"      # nezlučuje sa s inými sieťami (má vlastné farby vrcholov)
	mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
	mi.material_override = m
	mi.position = p
	rodic.add_child(mi)
	return mi


## Jedna vetvička tuje: rastie z p smerom hore, vejár je pootočený; von = kam sa pozerá povrch kra.
static func _vetvicka(st: SurfaceTool, p: Vector3, hore: Vector3, von: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var bok := hore.cross(von)
	if bok.length() < 0.15:
		bok = hore.cross(Vector3(rng.randf_range(-1, 1), 0.1, rng.randf_range(-1, 1)))
	bok = bok.normalized().rotated(hore, rng.randf_range(-1.0, 1.0))
	var kol := bok.cross(hore).normalized() * (1.0 if von.dot(bok.cross(hore)) > 0.0 else -1.0)
	var tien := rng.randf_range(0.62, 1.05)
	var far := Color(tien * rng.randf_range(0.94, 1.1), tien, tien * rng.randf_range(0.82, 1.0))
	var zrk := rng.randf() < 0.5
	var nor := (von * 0.8 + Vector3.UP * 0.35 + hore * 0.3).normalized()
	for i in 2:
		for q in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
			var u: float = (i + q[1]) * 0.5
			st.set_uv(Vector2(1.0 - q[0] if zrk else float(q[0]), 1.0 - u))
			st.set_color(Color(far.r, far.g, far.b) * (0.38 + 0.62 * u))      # pri koreni je tieň kra
			st.set_normal(nor)
			st.add_vertex(p + hore * s * u + kol * s * 0.16 * u * u + bok * (q[0] - 0.5) * s * 0.92)


static func _tma() -> StandardMaterial3D:
	if not _mat.has("tma"):
		var x := StandardMaterial3D.new()
		x.albedo_color = Color(0.0018, 0.0028, 0.0014)
		x.roughness = 1.0
		x.metallic_specular = 0.0
		_mat["tma"] = x
	return _mat["tma"]


## Strihaný živý plot z tují pozdĺž osi Z (stred dole v počiatku g); lic = strana, ktorú hráč vidí zblízka.
static func plot(g: Node3D, dlzka: float, vyska := 1.5, hrubka := 0.6, lic := -1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var hl := hrubka * 0.5
	var dl := dlzka * 0.5
	TV.bx(g, Vector3(hrubka - 0.24, vyska - 0.24, dlzka - 0.14), _tma(), Vector3(0, (vyska - 0.24) * 0.5, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# strihaný povrch sa jemne vlní
	var vlna := func(z: float, y: float) -> float:
		return 0.035 * sin(z * 2.3 + y * 1.7) + 0.02 * sin(z * 5.1 - y * 3.0)
	for strana: float in [-1.0, 1.0]:
		var von := Vector3(strana, 0, 0)
		for i in int((210.0 if strana == lic else 70.0) * dlzka):
			var z := rng.randf_range(-dl, dl)
			var y := rng.randf() * (vyska - 0.2) - 0.06
			var hore := (Vector3.UP + von * rng.randf_range(0.25, 0.75) + Vector3(0, 0, rng.randf_range(-0.35, 0.35))).normalized()
			_vetvicka(st, Vector3(strana * (hl - 0.13 + rng.randf_range(-0.05, 0.05) + vlna.call(z, y)), y, z), hore, von, 0.31 * rng.randf_range(0.8, 1.2), rng)
	for i in int(84.0 * dlzka):
		var z := rng.randf_range(-dl, dl)
		var hore := Vector3(rng.randf_range(-0.5, 0.5), 1, rng.randf_range(-0.5, 0.5)).normalized()
		_vetvicka(st, Vector3(rng.randf_range(-hl + 0.08, hl - 0.08), vyska - 0.22 + vlna.call(z, 1.0), z), hore, Vector3.UP, 0.24 * rng.randf_range(0.8, 1.2), rng)
	for kon: float in [-1.0, 1.0]:
		for i in 110:
			var von := Vector3(0, 0, kon)
			var hore := (Vector3.UP + von * rng.randf_range(0.25, 0.75) + Vector3(rng.randf_range(-0.35, 0.35), 0, 0)).normalized()
			_vetvicka(st, Vector3(rng.randf_range(-hl + 0.08, hl - 0.08), rng.randf() * (vyska - 0.2), kon * (dl - 0.12)), hore, von, 0.28 * rng.randf_range(0.8, 1.2), rng)
	_siet(st, material("res://textury/tuja_vetva.png"), g)


## Guľatá zakrpatená tuja (stred gule v p).
static func gula_tuja(g: Node3D, p: Vector3, r: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	TV.cy(g, r * 0.55, r * 0.55, r * 1.2, _tma(), p, Vector3.ZERO, 12)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 230
	for i in n:
		# rovnomerne po guli (zlatý uhol), dole je kríček riedky
		var y := 1.0 - 1.75 * (i + 0.5) / n
		var u := i * 2.39996
		var q := sqrt(maxf(0.0, 1.0 - y * y))
		var von := Vector3(cos(u) * q, y, sin(u) * q)
		var hore := (von * 0.75 + Vector3.UP * 0.7 + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))).normalized()
		_vetvicka(st, p + von * r * rng.randf_range(0.42, 0.56), hore, von, r * rng.randf_range(0.5, 0.66), rng)
	_siet(st, material("res://textury/tuja_vetva.png"), g)


## Muškát: trs zúbkovaných listov na stopkách a okolíky drobných kvetov (p = zem v kvetináči).
static func muskat(g: Node3D, p: Vector3, i: int, farba: Color, stonka: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71 + i * 13
	var PR = preload("res://skripty/pristroje.gd")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 34
	for j in n:
		var a := j * 2.39996 + i
		var u := (j + 0.5) / n
		var rr := 0.025 + 0.085 * sqrt(u)
		var k := p + Vector3(cos(a) * rr, 0.115 - 0.085 * u * u + rng.randf_range(-0.012, 0.012), sin(a) * rr * 0.85)
		var von := Vector3(cos(a), 0, sin(a))
		var nor := (von * (0.25 + 0.75 * u) + Vector3.UP * rng.randf_range(0.6, 1.0)).normalized()
		_list(st, k, nor, von, rng.randf_range(0.048, 0.066), rng)
		PR.drot(g, [p + Vector3(cos(a) * 0.01, 0, sin(a) * 0.01), p + Vector3(cos(a) * rr * 0.45, (k.y - p.y) * 0.7, sin(a) * rr * 0.4), k - nor * 0.002], 0.0014, stonka, 5)
	for j in 5:
		var a := TAU * j / 5.0 + i * 0.7
		var c := p + Vector3(cos(a) * rng.randf_range(0.03, 0.065), 0.165 + (j % 2) * 0.03 + rng.randf_range(0, 0.012), sin(a) * rng.randf_range(0.025, 0.05))
		PR.drot(g, [p, p + Vector3(cos(a) * 0.02, 0.09, sin(a) * 0.015), c - Vector3(0, 0.012, 0)], 0.0018, stonka, 5)
		var kv := 13
		for q in kv:
			var y := 1.0 - 1.35 * (q + 0.5) / kv
			var w := q * 2.39996 + j
			var z := sqrt(maxf(0.0, 1.0 - y * y))
			var smer := Vector3(cos(w) * z, y, sin(w) * z)
			var jas := rng.randf_range(0.78, 1.12)
			_kvietok(st, c + smer * 0.0175, smer, rng.randf_range(0.022, 0.027), Color(farba.r * jas, farba.g * jas, farba.b * jas), rng)
	_siet(st, material("res://textury/muskat.png", 0.0006, 0.6), g)


## List vyhnutý do plytkej misky; stopka je v spodnej časti obrázka.
static func _list(st: SurfaceTool, p: Vector3, nor: Vector3, von: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var hore := (von - nor * von.dot(nor)).normalized().rotated(nor, rng.randf_range(-0.5, 0.5))
	var bok := hore.cross(nor).normalized()
	var t := rng.randf_range(0.72, 1.12)
	var far := Color(t * rng.randf_range(0.9, 1.12), t, t * 0.95)
	var bod := func(x: float, y: float) -> Vector3:
		var okraj := (x * x + (y - 0.0) * (y - 0.0)) * 4.0
		return p + bok * x * s + hore * (y + 0.05) * s + nor * okraj * s * 0.07
	for ix in 2:
		for iy in 2:
			for q in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var x: float = (ix + q[0]) * 0.5
				var y: float = (iy + q[1]) * 0.5
				st.set_uv(Vector2(x * 0.5, 1.0 - y))
				st.set_color(far)
				st.set_normal((nor + bok * (0.5 - x) * 0.5 + hore * (0.5 - y) * 0.5).normalized())
				st.add_vertex(bod.call(x - 0.5, y - 0.5))


static func _kvietok(st: SurfaceTool, p: Vector3, nor: Vector3, s: float, far: Color, rng: RandomNumberGenerator) -> void:
	var a := nor.cross(Vector3.UP if absf(nor.y) < 0.9 else Vector3.RIGHT).normalized().rotated(nor, rng.randf() * TAU)
	var b := nor.cross(a)
	for q in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
		st.set_uv(Vector2(0.5 + q[0] * 0.5, 1.0 - q[1]))
		st.set_color(far)
		st.set_normal(nor)
		st.add_vertex(p + a * (q[0] - 0.5) * s + b * (q[1] - 0.5) * s)
