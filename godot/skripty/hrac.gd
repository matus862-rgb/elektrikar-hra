extends CharacterBody3D
## Hráč z pohľadu prvej osoby: chôdza, rozhliadanie myšou, čelovka.

const RYCHLOST := 2.6
const BEH := 4.2
const VYSKA_OCI := 1.62

var kamera: Camera3D
var ruky
var celovka: SpotLight3D
var citlivost := 0.0025
var yaw := 0.0
var pitch := 0.0
var aktivny := false
var _krok := 0.0


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var tvar := CapsuleShape3D.new()
	tvar.radius = 0.28
	tvar.height = 1.75
	cs.shape = tvar
	cs.position.y = 0.875
	add_child(cs)
	kamera = Camera3D.new()
	kamera.position.y = VYSKA_OCI
	kamera.fov = 55
	kamera.near = 0.03
	add_child(kamera)
	celovka = SpotLight3D.new()
	celovka.light_color = Color.hex(0xfff0d8ff)
	celovka.light_energy = 5.0
	celovka.spot_range = 14.0
	celovka.spot_angle = 30.0
	celovka.spot_angle_attenuation = 0.9
	celovka.spot_attenuation = 1.2
	celovka.shadow_enabled = true
	celovka.shadow_blur = 1.2
	celovka.light_volumetric_fog_energy = 0.8
	celovka.light_size = 0.03
	celovka.position = Vector3(0, 0.1, 0.16)
	kamera.add_child(celovka)
	ruky = preload("res://skripty/ruky.gd").new()
	ruky.hrac = self
	kamera.add_child(ruky)

	_vstupy()


func _vstupy() -> void:
	var mapa := {
		"vpred": [KEY_W, KEY_UP], "vzad": [KEY_S, KEY_DOWN],
		"vlavo": [KEY_A, KEY_LEFT], "vpravo": [KEY_D, KEY_RIGHT],
		"beh": [KEY_SHIFT], "lampa": [KEY_L],
	}
	for akcia in mapa:
		if InputMap.has_action(akcia):
			continue
		InputMap.add_action(akcia)
		for k in mapa[akcia]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(akcia, e)


func umiestni(pos: Vector3, smer := 0.0) -> void:
	global_position = pos
	yaw = smer
	pitch = 0.0
	_otoc()


func _unhandled_input(e: InputEvent) -> void:
	if not aktivny:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * citlivost
		pitch = clamp(pitch - e.relative.y * citlivost, -1.45, 1.45)
		_otoc()
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed("lampa"):
		prepni_lampu()


func prepni_lampu() -> void:
	celovka.visible = not celovka.visible
	var h = get_parent()
	if h and h.get("ui"):
		h.ui.obnov_lampu()
		if h.get("zv"):
			h.zv.hraj("cvak", -10.0, 1.3)


func _otoc() -> void:
	rotation.y = yaw
	if kamera:
		kamera.rotation.x = pitch


func _physics_process(dt: float) -> void:
	if not aktivny:
		return
	var smer := Input.get_vector("vlavo", "vpravo", "vpred", "vzad")
	var v := (transform.basis * Vector3(smer.x, 0, smer.y))
	v.y = 0
	v = v.normalized() * (BEH if Input.is_action_pressed("beh") else RYCHLOST) if smer.length() > 0.01 else Vector3.ZERO
	velocity.x = lerp(velocity.x, v.x, min(1.0, dt * 12))
	velocity.z = lerp(velocity.z, v.z, min(1.0, dt * 12))
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * dt
	move_and_slide()
	# jemné pohupovanie hlavy pri chôdzi
	var hor := Vector2(velocity.x, velocity.z).length()
	var pred := int(_krok / PI)
	_krok += dt * hor * 3.2
	if int(_krok / PI) != pred and hor > 0.5:
		var h = get_parent()
		if h and h.get("zv"):
			var pod: String = h.k.get("floor", "wood") if h.get("k") is Dictionary else "wood"
			var druh := "krok_tv" if pod in ["tile", "concrete"] else ("krok_tr" if pod in ["grass", "straw"] else "krok")
			h.zv.hraj(druh + str(randi() % 4), (-14.0 if hor < 3.0 else -10.0) + (2.0 if druh == "krok_tr" else 0.0))
	kamera.position.y = VYSKA_OCI + sin(_krok) * 0.018 * min(1.0, hor / RYCHLOST)
