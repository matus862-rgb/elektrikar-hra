extends Node3D
## Ruky v pracovných rukaviciach a predmet v ruke (pohľad z prvej osoby).

const Z := preload("res://skripty/zdroje.gd")
const P := preload("res://skripty/predmety.gd")

var prava: Node3D
var lava: Node3D
var slot: Node3D
var drzane = null
var _cas := 0.0
var hrac


func _mat(id: String, mierka: Vector2, farba: Color) -> Material:
	if Z.ma_sadu(id):
		return Z.material_sady(id, mierka, farba)
	var m := StandardMaterial3D.new()
	m.albedo_color = farba
	m.roughness = 0.85
	return m


func _ready() -> void:
	scale = Vector3.ONE * 0.75
	position = Vector3(0, 0.02, -0.06)
	prava = _ruka(1)
	lava = _ruka(-1)
	lava.position = Vector3(-0.31, -0.37, -0.36)
	lava.rotation = Vector3(0.3, 0.3, -0.1)
	slot = Node3D.new()
	slot.position = Vector3(0, 0.03, -0.33)
	prava.add_child(slot)


func _valec(r: Node3D, rr: float, h: float, m: Material, p: Vector3, rot := Vector3(PI / 2, 0, 0)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = rr
	c.bottom_radius = rr * 1.04
	c.height = h
	c.radial_segments = 16
	mi.mesh = c
	mi.material_override = m
	mi.position = p
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)
	return mi


func _ruka(s: int) -> Node3D:
	var a := Node3D.new()
	a.position = Vector3(s * 0.27, -0.3, -0.42)
	a.rotation = Vector3(0.12, -s * 0.18, s * 0.05)
	add_child(a)
	var bunda := _mat("fabric_086", Vector2(2, 2), Color(0.18, 0.35, 0.66))
	var reflex := StandardMaterial3D.new()
	reflex.albedo_color = Color(0.85, 0.87, 0.9)
	reflex.emission_enabled = true
	reflex.emission = Color(0.4, 0.4, 0.4)
	reflex.roughness = 0.25
	var rukavica := _mat("fabric_086", Vector2(4, 4), Color(0.14, 0.14, 0.15))
	var guma := _mat("rubber_004", Vector2(1.5, 1.5), Color(0.1, 0.1, 0.11))
	var bodky := StandardMaterial3D.new()
	bodky.albedo_color = Color(0.95, 0.82, 0.13)
	# rukáv
	var rukav := _valec(a, 0.058, 0.2, bunda, Vector3(0, 0, -0.12))
	(rukav.mesh as CylinderMesh).top_radius = 0.052
	_valec(a, 0.06, 0.022, reflex, Vector3(0, 0, -0.16))
	_valec(a, 0.05, 0.045, _mat("rubber_004", Vector2(1, 1), Color(0.14, 0.15, 0.17)), Vector3(0, 0, -0.235))
	# dlaň
	var dlan := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.084, 0.036, 0.1)
	dlan.mesh = bm
	dlan.material_override = rukavica
	dlan.position = Vector3(0, 0, -0.3)
	dlan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(dlan)
	var podl := MeshInstance3D.new()
	var bm2 := BoxMesh.new()
	bm2.size = Vector3(0.07, 0.006, 0.05)
	podl.mesh = bm2
	podl.material_override = guma
	podl.position = Vector3(0, -0.019, -0.31)
	a.add_child(podl)
	var znak := MeshInstance3D.new()
	var bm3 := BoxMesh.new()
	bm3.size = Vector3(0.05, 0.004, 0.03)
	znak.mesh = bm3
	znak.material_override = bodky
	znak.position = Vector3(0, 0.019, -0.29)
	a.add_child(znak)
	# prsty
	var prsty: Array = []
	for k in 4:
		var dl: float = [0.05, 0.058, 0.055, 0.045][k]
		var f := Node3D.new()
		f.position = Vector3(-0.03 + k * 0.02, -0.002, -0.345)
		f.rotation.x = -(0.55 + k * 0.05)
		a.add_child(f)
		_valec(f, 0.0098, dl, rukavica, Vector3(0, 0, -dl / 2))
		var spicka := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.0098
		sm.height = 0.0196
		spicka.mesh = sm
		spicka.material_override = rukavica
		spicka.position = Vector3(0, 0, -dl)
		f.add_child(spicka)
		prsty.append(f)
	var palec := Node3D.new()
	palec.position = Vector3(-s * 0.046, -0.004, -0.29)
	palec.rotation = Vector3(-0.35, s * 0.9, 0)
	a.add_child(palec)
	_valec(palec, 0.011, 0.05, rukavica, Vector3(0, 0, -0.025))
	a.set_meta("prsty", prsty)
	a.set_meta("palec", palec)
	return a


## Nastaví predmet v pravej ruke (null = prázdna ruka).
func drz(t, it: Dictionary) -> void:
	if t == drzane:
		return
	drzane = t
	for c in slot.get_children():
		c.queue_free()
	var stisk := 0.0
	if t != null:
		var o := P.vytvor(t, it)
		for mi in o.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slot.add_child(o)
		stisk = 1.0
		if it.get(t, {}).get("cable", 0):
			o.scale = Vector3.ONE * 0.55
			o.position = Vector3(0, -0.11, -0.02)
			o.rotation = Vector3(0, PI / 2, 0)
		elif t == "tester":
			o.scale = Vector3.ONE * 1.2
			o.rotation = Vector3(0.62, -0.3, 0.18)
			o.position = Vector3(-0.02, 0.02, -0.02)
		else:
			o.scale = Vector3.ONE * 0.9
			o.rotation = Vector3(0.3, 0.4, 0)
			o.position = Vector3(-0.02, 0.0, -0.02)
	for f in prava.get_meta("prsty"):
		create_tween().tween_property(f, "rotation:x", -(0.55 + 1.4 * stisk), 0.15)


func _process(dt: float) -> void:
	_cas += dt
	var pohyb := 0.0
	if hrac:
		pohyb = clamp(Vector2(hrac.velocity.x, hrac.velocity.z).length() / 2.6, 0, 1)
	var t := _cas * 6.5
	var dych := sin(_cas * 1.6) * 0.004
	prava.position = Vector3(0.2 + cos(t) * 0.008 * pohyb, -0.235 + dych + abs(sin(t)) * 0.012 * pohyb, -0.36)
	lava.position = Vector3(-0.25 - cos(t) * 0.006 * pohyb, -0.29 + dych + abs(cos(t)) * 0.01 * pohyb, -0.32)


## Krátka animácia siahnutia (pri zbieraní, montáži, ťahaní kábla).
func siahni() -> void:
	var tw := create_tween()
	tw.tween_property(prava, "rotation:x", -0.35, 0.15).set_trans(Tween.TRANS_SINE)
	tw.tween_property(prava, "rotation:x", 0.12, 0.25).set_trans(Tween.TRANS_SINE)
