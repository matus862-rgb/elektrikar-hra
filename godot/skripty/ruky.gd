extends Node3D
## Ruky v pracovných rukaviciach a predmet v ruke – prenesené z pôvodnej hry
## (rukáv s reflexným pásom, manžeta, rukavica s gumenou dlaňou, článkované prsty).

const Z := preload("res://skripty/zdroje.gd")
## Farba rukávov podľa zvolených montérok (nastaví hráč pred vytvorením rúk).
static var farba_bundy := 0x2e5aa8
const P := preload("res://skripty/predmety.gd")
const TV := preload("res://skripty/tvary.gd")
const SHADER := preload("res://shadery/ruky.gdshader")

var prava: Node3D
var lava: Node3D
var slot: Node3D
var lslot: Node3D
var _kab = null  # [telo, hrot, mesh]
var _lstisk := 0.0
var drzane = "-"
var hrac
var _cas := 0.0
var _stisk := 0.0
var _cielovy_stisk := 0.0
var _siahnutie := 0.0
static var _mats := {}


static func smat(c: int, sada := "", mierka := 1.0, drs := 0.8, sila := 1.0, ziara := Color.BLACK) -> ShaderMaterial:
	var k := "%d|%s|%s|%s|%s|%s" % [c, sada, mierka, drs, sila, ziara]
	if _mats.has(k):
		return _mats[k]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("farba", Z.farba(c))
	m.set_shader_parameter("drsnost", drs)
	m.set_shader_parameter("mierka", mierka)
	m.set_shader_parameter("ziara", Vector3(ziara.r, ziara.g, ziara.b))
	if sada != "" and Z.ma_sadu(sada):
		m.set_shader_parameter("normala", Z.textura("materialy/%s_nor.jpg" % sada, false))
		m.set_shader_parameter("ma_normalu", true)
		m.set_shader_parameter("sila_normaly", sila)
	_mats[k] = m
	return m


## Prevedie bežné materiály predmetu na materiál pre ruky (aby neprechádzal stenou).
static func prevod(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm = mi.material_override
		if sm is StandardMaterial3D:
			var m := ShaderMaterial.new()
			m.shader = SHADER
			m.set_shader_parameter("farba", sm.albedo_color)
			m.set_shader_parameter("drsnost", sm.roughness)
			m.set_shader_parameter("kovovost", sm.metallic)
			if sm.albedo_texture:
				m.set_shader_parameter("textura", sm.albedo_texture)
				m.set_shader_parameter("ma_texturu", true)
				m.set_shader_parameter("mierka", sm.uv1_scale.x)
			if sm.normal_enabled and sm.normal_texture:
				m.set_shader_parameter("normala", sm.normal_texture)
				m.set_shader_parameter("ma_normalu", true)
				m.set_shader_parameter("sila_normaly", sm.normal_scale)
			if sm.emission_enabled:
				m.set_shader_parameter("ziara", Vector3(sm.emission.r, sm.emission.g, sm.emission.b) * sm.emission_energy_multiplier)
			mi.material_override = m
	for l in n.find_children("*", "Label3D", true, false):
		l.no_depth_test = true
		l.render_priority = 10


func _ready() -> void:
	prava = _ruka(1)
	lava = _ruka(-1)
	slot = Node3D.new()
	slot.position = Vector3(0, 0.04, -0.33)
	prava.add_child(slot)
	lslot = Node3D.new()
	lslot.position = Vector3(0, 0, -0.34)
	lava.add_child(lslot)


func _cy(r: Node3D, r1: float, r2: float, h: float, m: Material, p: Vector3, rotx := PI / 2, seg := 18) -> MeshInstance3D:
	var x := TV.cy(r, r1, r2, h, m, p, Vector3(rotx, 0, 0), seg)
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return x


func _prst(par: Node3D, pos: Vector3, dl: float, rx: float, ry: float, r: float, m: Material) -> Node3D:
	var f := Node3D.new()
	f.position = pos
	f.rotation = Vector3(rx, ry, 0)
	par.add_child(f)
	var segs := [dl * 0.45, dl * 0.33, dl * 0.27]
	var klby: Array = []
	var cur := f
	for k in 3:
		var rr: float = r * (1 - k * 0.12)
		var j := Node3D.new()
		if k > 0:
			j.position.z = -segs[k - 1]
		cur.add_child(j)
		klby.append(j)
		_cy(j, rr, rr * 1.03, segs[k], m, Vector3(0, 0, -segs[k] / 2), PI / 2, 10)
		var gl := SphereMesh.new()
		gl.radius = rr
		gl.height = rr * 2
		gl.radial_segments = 10
		gl.rings = 6
		TV.mi(j, gl, m, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cur = j
	var sp := SphereMesh.new()
	sp.radius = r * 0.85
	sp.height = r * 1.7
	TV.mi(cur, sp, m, Vector3(0, 0, -segs[2])).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.set_meta("klby", klby)
	return f


func _ruka(s: int) -> Node3D:
	var a := Node3D.new()
	add_child(a)
	var bunda := smat(farba_bundy, "fabric_086", 2.2, 0.9, 1.1)
	var bunda2 := smat(farba_bundy, "", 1.0, 0.8)
	var reflex := smat(0xc9ced3, "", 1.0, 0.3, 1.0, Color(0.18, 0.18, 0.18))
	var rukavica := smat(0x232427, "fabric_086", 4.0, 0.85, 1.3)
	var dlan_m := smat(0x1b1c1e, "rubber_004", 1.5, 0.85, 1.2)
	var bodky := smat(0xf1d220, "", 1.0, 0.5)
	var manzeta := smat(0x23272c, "", 1.0, 0.7)
	var rukav := TV.lathe(a, [[0, -0.28], [0.05, -0.28], [0.056, -0.2], [0.062, -0.05], [0.068, 0.1], [0.07, 0.3], [0, 0.3]], bunda, Vector3(0, 0, 0.05), Vector3(PI / 2, 0, 0), 18)
	rukav.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.053 - k * 0.001 - 0.004
		t.outer_radius = 0.053 - k * 0.001 + 0.004
		t.rings = 20
		t.ring_segments = 6
		TV.mi(a, t, bunda2, Vector3(0, 0, -0.2 - k * 0.012), Vector3(PI / 2, 0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cy(a, 0.0605, 0.062, 0.028, reflex, Vector3(0, 0, -0.08), -PI / 2)
	_cy(a, 0.047, 0.05, 0.045, manzeta, Vector3(0, 0, -0.235), -PI / 2, 16)
	TV.rb(a, 0.084, 0.036, 0.1, 0.016, rukavica, Vector3(0, 0, -0.3)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	TV.bx(a, Vector3(0.07, 0.006, 0.05), dlan_m, Vector3(0, -0.019, -0.31)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	TV.bx(a, Vector3(0.05, 0.004, 0.03), bodky, Vector3(0, 0.019, -0.29)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var prsty: Array = []
	for k in 4:
		var dl: float = [0.05, 0.058, 0.055, 0.045][k]
		prsty.append(_prst(a, Vector3(-0.03 + k * 0.02, -0.002, -0.345), dl, 0.55 + k * 0.05, (k - 1.5) * 0.03, 0.0098 - (0.0012 if k == 3 else 0.0), rukavica))
	var palec := _prst(a, Vector3(-s * 0.046, -0.004, -0.29), 0.05, 0.35, s * 0.9, 0.011, rukavica)
	a.set_meta("prsty", prsty)
	a.set_meta("palec", palec)
	a.set_meta("s", s)
	return a


## Nastaví predmet v pravej ruke (null = prázdna ruka).
var _dip := 0.0
var _chce = null
var _chce_it := {}
var _vymena := false


## Vymeň vec v ruke ako v pôvodnej hre: ruky krátko klesnú, vec sa vymení a vrátia sa hore.
func drz(t, it: Dictionary) -> void:
	if t == _chce and (_vymena or t == drzane):
		return
	_chce = t
	_chce_it = it
	if _vymena or t == drzane:
		return
	_vymena = true
	var tw := create_tween()
	tw.tween_property(self, "_dip", 0.17, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _nastav(_chce, _chce_it))
	tw.tween_property(self, "_dip", 0.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_vymena = false
		if drzane != _chce:
			drz(_chce, _chce_it))


func _nastav(t, it: Dictionary) -> void:
	if t == drzane:
		return
	drzane = t
	for c in slot.get_children():
		c.queue_free()
	for c in lslot.get_children():
		c.queue_free()
	if _kab and is_instance_valid(_kab[2]):
		_kab[2].queue_free()
	_kab = null
	_cielovy_stisk = 0.0
	if t == null:
		return
	var o := P.vytvor(t, it)
	slot.add_child(o)
	_cielovy_stisk = 1.0
	# polohy a mierky ako v pôvodnej hre
	if it.get(t, {}).get("cable", 0):
		o.rotation = Vector3(PI / 2, 0, 0)
		o.scale = Vector3.ONE * 0.6
		o.position = Vector3(0, 0.02, -0.02)
		_cielovy_stisk = 0.6
	elif t == "tester":
		o.scale = Vector3.ONE * 1.25
		o.rotation = Vector3(0.62, -0.3, 0.18)
		o.position = Vector3(-0.02, 0.022, -0.03)
		var p2: Node3D = o.find_child("DruhyHrot", true, false)
		var kb: Node = o.find_child("KabelHrotov", true, false)
		if kb:
			kb.queue_free()
		if p2:
			p2.get_parent().remove_child(p2)
			lslot.add_child(p2)
			p2.position = Vector3.ZERO
			p2.rotation = Vector3(0.35, 0.1, 0)
			p2.scale = Vector3.ONE * 1.25
			var mesh := MeshInstance3D.new()
			mesh.material_override = smat(0x141517, "", 1.0, 0.4)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mesh)
			_kab = [o, p2, mesh, Vector3.INF, Vector3.INF]
	elif t == "lamp":
		o.rotation = Vector3(-PI / 2, 0, 0)
		o.scale = Vector3.ONE * 0.3
	elif t == "ledp":
		o.rotation = Vector3(-PI / 2, 0, 0)
		o.scale = Vector3.ONE * 0.32
	elif t == "siren":
		o.scale = Vector3.ONE * 0.45
		o.rotation = Vector3(0, 0.5, 0)
	elif t in ["boiler", "stove", "motor"]:
		o.scale = Vector3.ONE * (0.2 if t == "boiler" else 0.17)
		o.rotation = Vector3(0, 0.6, 0)
		o.position = Vector3(0.02, -0.02, -0.08)
	elif t == "flood":
		o.scale = Vector3.ONE * 0.75
		o.rotation = Vector3(0.5, 0.35, 0)
	elif t == "fan":
		o.scale = Vector3.ONE * 0.9
		o.rotation = Vector3(1.2, 0.3, 0)
	elif t == "wago":
		o.scale = Vector3.ONE * 1.8
	elif t.begins_with("mcb") or t.begins_with("rcd"):
		o.scale = Vector3.ONE * 1.1
		o.rotation = Vector3(1.15, 0.3, 0)
		o.position = Vector3(0, 0.0, -0.01)
	elif t in ["switch", "sw6", "socket", "ip44", "box"]:
		# v Godote ležia na zemi lícom hore – v ruke ich natočíme lícom k hráčovi
		o.scale = Vector3.ONE * 1.2
		o.rotation = Vector3(0.95, 0.25, 0)
		o.position = Vector3(0, 0.01, -0.01)
	else:
		o.scale = Vector3.ONE * 1.4
		o.rotation = Vector3(-0.3, 0, 0)
	prevod(o)
	prevod(lslot)


## Tenký káblik medzi hrotmi skúšačky (prevesený oblúk), rýchla stavba bez SurfaceTool.
static func _kablik(a: Vector3, b: Vector3) -> ArrayMesh:
	const N := 14
	const SEG := 6
	const R := 0.0036
	var mid := a.lerp(b, 0.5) + Vector3(0, -0.11, 0)
	var body := PackedVector3Array()
	for i in N + 1:
		var t := float(i) / N
		body.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var predch := Vector3.UP
	for i in body.size():
		var tg: Vector3 = (body[mini(i + 1, N)] - body[maxi(i - 1, 0)]).normalized()
		var nn := predch - tg * predch.dot(tg)
		if nn.length() < 0.01:
			nn = tg.cross(Vector3.RIGHT)
		nn = nn.normalized()
		predch = nn
		var bn := tg.cross(nn)
		for k in SEG:
			var u := TAU * k / SEG
			var d := nn * cos(u) + bn * sin(u)
			v.append(body[i] + d * R)
			n.append(d)
	for i in N:
		for k in SEG:
			var k2 := (k + 1) % SEG
			var p0 := i * SEG + k
			var p1 := i * SEG + k2
			var p2 := (i + 1) * SEG + k2
			var p3 := (i + 1) * SEG + k
			idx.append_array([p0, p2, p1, p0, p3, p2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func siahni() -> void:
	_siahnutie = 1.0


var _kyv := Vector2.ZERO
var _posl_yaw := 0.0
var _posl_pitch := 0.0


func _process(dt: float) -> void:
	_cas += dt
	_stisk = lerp(_stisk, _cielovy_stisk, min(1.0, dt * 10))
	_siahnutie = max(0.0, _siahnutie - dt * 2.4)
	var pohyb := 0.0
	if hrac:
		pohyb = clamp(Vector2(hrac.velocity.x, hrac.velocity.z).length() / 2.6, 0, 1)
	# ruky sa pri otáčaní pohľadu jemne oneskorujú (zotrvačnosť)
	if hrac:
		var dy: float = wrapf(hrac.yaw - _posl_yaw, -PI, PI)
		var dp: float = hrac.pitch - _posl_pitch
		_posl_yaw = hrac.yaw
		_posl_pitch = hrac.pitch
		var ciel := Vector2(clamp(dy * 0.9, -0.05, 0.05), clamp(-dp * 0.9, -0.05, 0.05))
		_kyv = _kyv.lerp(ciel, min(1.0, dt * 9.0))
	var t := _cas * 6.2
	var dych := sin(_cas * 1.7) * 0.004
	var ox: float = cos(t) * 0.01 * pohyb
	var oy: float = -abs(sin(t)) * 0.014 * pohyb + dych
	var siah := sin(_siahnutie * PI)
	var f := _stisk
	ox += _kyv.x
	oy += _kyv.y
	prava.position = Vector3(0.27 + ox, -0.3 + oy + 0.04 * siah - _dip, -0.42 - 0.12 * siah)
	prava.rotation = Vector3(0.12 - 0.08 * f + 0.25 * siah, -0.18, 0.05 - 0.12 * f)
	lava.position = Vector3(-0.31 - ox * 0.7, -0.37 + oy * 0.8 - _dip, -0.36)
	lava.rotation = Vector3(0.25, 0.25, -0.1)
	slot.position = Vector3(-0.006 * f, 0.04 - 0.05 * f, -0.33 - 0.085 * f)
	var prsty: Array = prava.get_meta("prsty")
	for k in prsty.size():
		var J: Array = prsty[k].get_meta("klby")
		J[0].rotation.x = -(1.0 * f) - k * 0.04 * f
		J[1].rotation.x = -(1.3 * f)
		J[2].rotation.x = -(0.9 * f)
	_lstisk = lerp(_lstisk, 1.0 if _kab else 0.0, min(1.0, dt * 10))
	for k in lava.get_meta("prsty").size():
		var J: Array = lava.get_meta("prsty")[k].get_meta("klby")
		J[0].rotation.x = -1.05 * _lstisk - k * 0.04 * _lstisk
		J[1].rotation.x = -1.4 * _lstisk
		J[2].rotation.x = -1.0 * _lstisk
	if _kab:
		var inv := global_transform.affine_inverse()
		var a: Vector3 = inv * (_kab[0] as Node3D).to_global(Vector3(0, 0.02, 0.085))
		var b: Vector3 = inv * (_kab[1] as Node3D).to_global(Vector3(0, 0, 0.048))
		# káblik medzi hrotmi prestavať len keď sa ruky naozaj pohnú (inak hra seká)
		if a.distance_to(_kab[3]) > 0.003 or b.distance_to(_kab[4]) > 0.003:
			_kab[3] = a
			_kab[4] = b
			(_kab[2] as MeshInstance3D).mesh = _kablik(a, b)
	var pal: Node3D = prava.get_meta("palec")
	pal.rotation.y = 0.9 - 0.75 * f
	pal.rotation.x = 0.35 - 0.25 * f
