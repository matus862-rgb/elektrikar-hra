extends CharacterBody3D
## Hráč z pohľadu prvej osoby: chôdza, rozhliadanie myšou, čelovka.

const RYCHLOST := 2.6
const BEH := 4.2
const VYSKA_OCI := 1.62
const VYSKA_CUP := 1.1      # oči pri čupnutí (zhruba ako postava v podrepe, ktorú vidí kamarát)
const CUP_RYCHLOST := 1.25  # chôdza v podrepe
const SKOK := 3.3           # m/s pri odraze – výskok asi pol metra (ako skutočný človek v pracovných topánkach)

var kamera: Camera3D
var ruky
var celovka: SpotLight3D
var _cel_ruky: SpotLight3D   # ten istý lúč, len pre ruky a vec v nich
var citlivost := 0.0025
var pohupovanie := true
var obratena_os := false
var yaw := 0.0
var pitch := 0.0
var aktivny := false
var _krok := 0.0
var cup := 0.0          # 0 = stojí, 1 = čupí (plynulý prechod)
var cupi := false       # hráč drží kláves Čupnúť
var _vo_vzduchu := false
var _dopad := 0.0       # kamera pri dopade klesne a odpruží späť
var _dopad_v := 0.0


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
	Engine.physics_jitter_fix = 0.0      # vyrovnáva to _vyrovnaj_kameru presnejšie
	process_priority = -100      # kamera je na mieste skôr, než sa podľa nej zameriava a kladú nápisy
	add_child(kamera)
	celovka = SpotLight3D.new()
	nastav_celovku(celovka, 1.0)
	celovka.position = Vector3(0, 0.1, 0.16)
	kamera.add_child(celovka)
	_celovka_na_ruky()
	_prach()
	_vytvor_ruky()

	_vstupy()


func _vstupy() -> void:
	Klavesy.nastav(get_parent().nastavenia.get("klavesy") if get_parent() and "nastavenia" in get_parent() else null)


func umiestni(pos: Vector3, smer := 0.0) -> void:
	global_position = pos
	_poz_pred = pos
	_poz_teraz = pos
	_volne_miesto = Vector3.INF
	_stoji_cas = 0.0
	yaw = smer
	pitch = 0.0
	_otoc()


func _unhandled_input(e: InputEvent) -> void:
	if not aktivny:
		return
	if e is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (not mys_pohlad and e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_LEFT))):
		# pri vypnutom rozhliadaní myšou sa pozerá ťahaním so stlačeným tlačidlom (ako v pôvodnej hre)
		var k := 1.0 if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else 1.3
		yaw -= e.relative.x * citlivost * k
		pitch = clamp(pitch - e.relative.y * citlivost * k * (-1.0 if obratena_os else 1.0), -1.45, 1.45)
		_otoc()
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and mys_pohlad:
		# koliesko prejde sem aj cez otvorenú obrazovku zapájania – tam musí kurzor ostať
		var h = get_parent()
		if h and h.has_method("zachyt_mys"):
			h.zachyt_mys()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed("lampa"):
		prepni_lampu()


func prepni_lampu() -> void:
	celovka.visible = not celovka.visible
	var h = get_parent()
	if h and h.has_method("_ukon"):
		h._ukon("lampa")   # ľavá ruka siahne na prilbu
	if h and h.get("ui"):
		h.ui.obnov_lampu()
		if h.get("zv"):
			h.zv.hraj("celovka", -10.0, 1.0)


## Trhnutie hlavou (zásah prúdom): x = hore, y = nabok; doznie ako pružina.
var _trh := Vector2.ZERO
var _trh_v := Vector2.ZERO
var _naklon := 0.0
var _naklon_ciel := 0.0
var _bok := 0.0


func trhni(sila: Vector2) -> void:
	_trh_v += sila * 22.0


func _otoc() -> void:
	rotation.y = yaw
	if kamera:
		kamera.rotation.x = pitch + _trh.x


var mys_pohlad := true


## Keď je kurzor voľný a pri okraji okna, pohľad sa pomaly otáča (edgeTurn v pôvodnej hre).
func _otacanie_pri_okraji(dt: float) -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not get_window().has_focus():
		return
	if preload("res://skripty/klavesy.gd").ovladac:
		return      # hrá ovládačom a myš leží odložená pri okraji
	var h = get_parent()
	if h and h.get("ui") and not h.ui.v_hre():
		return
	var vp := get_viewport()
	var m := vp.get_mouse_position()
	var r := vp.get_visible_rect().size
	if m.x < 0 or m.y < 0 or m.x > r.x or m.y > r.y:
		return
	# nad tlačidlom (menu, rada, inventár…) sa pohľad neotáča
	var nad := vp.gui_get_hovered_control()
	if nad != null and nad.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return
	var o: float = max(28.0, r.x * 0.04)
	if m.x < o:
		yaw += dt * 1.6 * (1.0 - m.x / o)
	elif m.x > r.x - o:
		yaw -= dt * 1.6 * (1.0 - (r.x - m.x) / o)
	if m.y < o:
		pitch = clamp(pitch + dt * 0.9 * (1.0 - m.y / o) * (-1.0 if obratena_os else 1.0), -1.45, 1.45)
	_otoc()


var _cel_rot := Quaternion.IDENTITY
var _cel_ok := false
var _cel_sila := 1.0


## Lúč čelovky mierne zaostáva za pohľadom (zotrvačnosť hlavy): pri rýchlom otočení
## sa oneskorí o pár stupňov a hneď dobehne – svetlo pôsobí ako naozaj pripevnené na hlave.
func _process(dt: float) -> void:
	if celovka == null:
		return
	if aktivny and is_physics_processing():
		_otacanie_pri_okraji(minf(dt, 0.1))
	_vyrovnaj_kameru()
	# trhnutie hlavou (pružina) a jemný náklon pri chôdzi nabok
	if _trh_v.length_squared() > 1e-8 or _trh.length_squared() > 1e-8:
		# po krátkych krokoch: pri dlhej snímke (načítavanie, slabý počítač) by sa pružina rozkmitala a hlava pretočila
		var ostava := minf(dt, 0.25)
		while ostava > 0.0:
			var kus := minf(ostava, 1.0 / 60.0)
			_trh_v += (-_trh * 170.0 - _trh_v * 15.0) * kus
			_trh += _trh_v * kus
			ostava -= kus
		if _trh.length() < 0.0004 and _trh_v.length() < 0.004:
			_trh = Vector2.ZERO
			_trh_v = Vector2.ZERO
		kamera.rotation.x = pitch + _trh.x
	_naklon = lerp(_naklon, _naklon_ciel, min(1.0, dt * 6.0))
	var rz := _naklon + _trh.y
	if absf(kamera.rotation.z - rz) > 0.00001:
		kamera.rotation.z = rz
	var ciel := kamera.global_transform.basis.get_rotation_quaternion()
	if not _cel_ok:
		_cel_rot = ciel
		_cel_ok = true
	_cel_rot = _cel_rot.slerp(ciel, 1.0 - exp(-dt * 16.0))
	var uhol := _cel_rot.angle_to(ciel)
	if uhol > 0.12:
		_cel_rot = ciel.slerp(_cel_rot, 0.12 / uhol)   # nikdy nie viac ako asi 7°
	celovka.global_basis = Basis(_cel_rot)
	# pri rozhovore čelovku stlmí, nech nesvieti človeku rovno do očí
	var h = get_parent()
	var chce := 1.0
	if h and "ui" in h and h.ui and h.ui._dlg_bezi:
		var naj := 9.0
		for q in get_tree().get_nodes_in_group("klienti"):
			naj = minf(naj, kamera.global_position.distance_to(q.global_position + Vector3(0, 1.5, 0)))
		chce = clampf(remap(naj, 1.2, 4.0, 0.3, 1.0), 0.3, 1.0)   # čím bližšie stojí, tým slabšie
	if absf(_cel_sila - chce) > 0.001:
		_cel_sila = move_toward(_cel_sila, chce, dt * 1.6)
		celovka.light_energy = 5.0 * _cel_sila
		_cel_ruky.light_energy = celovka.light_energy * JAS_NA_RUKACH


## Pohyb sa počíta 120-krát za sekundu, obraz sa kreslí inokedy: pri 100 snímkach by sa kamera posunula raz o jeden krok,
## raz o dva a chôdza by jemne trhala. Kamera je preto vždy medzi posledným a predposledným krokom, presne podľa času snímky.
var _poz_pred := Vector3.ZERO
var _poz_teraz := Vector3.ZERO
var _kam_pred := Vector3(0, VYSKA_OCI, 0)
var _kam_teraz := Vector3(0, VYSKA_OCI, 0)
var _krok_pred := 0.0
var krok_obrazu := 0.0      # fáza kroku v čase snímky (hojdajú sa podľa nej ruky)


func _vyrovnaj_kameru() -> void:
	if not is_physics_processing():
		krok_obrazu = _krok
		return
	if global_position != _poz_teraz:      # medzitým ho niekto premiestnil
		_poz_pred = global_position
		_poz_teraz = global_position
	var f := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var posun := (_poz_pred - _poz_teraz) * (1.0 - f)
	if posun.length_squared() > 0.25:
		posun = Vector3.ZERO
	kamera.position = _kam_pred.lerp(_kam_teraz, f) + global_basis.inverse() * posun
	krok_obrazu = lerpf(_krok_pred, _krok, f)


func _physics_process(dt: float) -> void:
	_poz_pred = global_position
	_kam_pred = _kam_teraz
	_krok_pred = _krok
	if aktivny:
		_pohyb(dt)
	_poz_teraz = global_position


func _pohyb(dt: float) -> void:
	# pri otvorenej obrazovke zapájania stojí (držané W alebo páčka, ktorou sa hýbe kurzor, by ho odviedli preč)
	var smer := Input.get_vector("vlavo", "vpravo", "vpred", "vzad") if _v_hre() else Vector2.ZERO
	var v := (transform.basis * Vector3(smer.x, 0, smer.y))
	v.y = 0
	# čupnutie (Ctrl): nižší pohľad, pomalšia chôdza, v podrepe sa nebeží
	cupi = Input.is_action_pressed("cupnut")
	cup = move_toward(cup, 1.0 if cupi else 0.0, dt * 5.0)
	var rychlost: float = CUP_RYCHLOST if cupi else (BEH if Input.is_action_pressed("beh") else RYCHLOST)
	v = v.normalized() * rychlost * clampf(smer.length(), 0.3, 1.0) if smer.length() > 0.01 else Vector3.ZERO      # páčka ovládača: podľa vychýlenia
	velocity.x = lerp(velocity.x, v.x, min(1.0, dt * 12))
	velocity.z = lerp(velocity.z, v.z, min(1.0, dt * 12))
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * dt
	# skok (medzerník): len zo zeme a nie v podrepe
	if is_on_floor() and not cupi and cup < 0.35 and Input.is_action_just_pressed("skok") and _v_hre():
		velocity.y = SKOK
		_vo_vzduchu = true
		_zvuk_kroku(-15.0)
	var pad := velocity.y
	move_and_slide()
	_poistka_uviaznutia(dt, smer.length() > 0.01)
	if is_on_floor():
		if _vo_vzduchu:
			# dopad: krok je počuť hlasnejšie a kamera mierne klesne (pri vyššom páde viac)
			_vo_vzduchu = false
			var sila := clampf(-pad / 4.5, 0.25, 1.0)
			_dopad_v -= 0.55 * sila
			_zvuk_kroku(-11.0 + sila * 3.0)
	elif absf(velocity.y) > 0.6:
		_vo_vzduchu = true
	_dopad_v += (-_dopad * 160.0 - _dopad_v * 15.0) * dt
	_dopad += _dopad_v * dt
	# jemné pohupovanie hlavy pri chôdzi (vo vzduchu nie)
	var hor := Vector2(velocity.x, velocity.z).length() if is_on_floor() else 0.0
	var pred := int(_krok / PI)
	_krok += dt * hor * 3.2
	if int(_krok / PI) != pred and hor > 0.5:
		_zvuk_kroku((-14.0 if hor < 3.0 else -10.0) - 5.0 * cup)
	# pohupovanie hlavy ako pri skutočnej chôdzi: pri každom došľapnutí hlava klesne,
	# raz za dva kroky sa prenesie nabok (nad nohu, na ktorej stojí) a mierne sa nakloní
	var a: float = min(1.4, hor / RYCHLOST) * (1.0 - 0.5 * cup) if pohupovanie else 0.0
	_bok = lerp(_bok, sin(_krok) * 0.011 * a, min(1.0, dt * 20.0))
	_kam_teraz = Vector3(_bok, vyska_oci() - cos(2.0 * _krok) * 0.012 * a + _dopad, 0.0)
	var lok: Vector3 = transform.basis.inverse() * velocity
	_naklon_ciel = (-lok.x / BEH * 0.012 + sin(_krok) * 0.0035 * a) if pohupovanie else 0.0


var _volne_miesto := Vector3.INF      # posledné miesto na zemi, odkiaľ sa dalo pohnúť aspoň troma smermi
var _kotva := Vector3.INF
var _stoji_cas := 0.0
var _volne_cas := 0.0


## Keď sa hráč pri skákaní po nábytku zakliesni medzi dve veci tak, že sa nedá pohnúť nikam ani vyskočiť,
## po chvíli ho to pustí na posledné voľné miesto (inak by musel kapitolu začať odznova).
func _poistka_uviaznutia(dt: float, chce_ist: bool) -> void:
	_volne_cas -= dt
	if _volne_cas <= 0.0 and is_on_floor() and global_position.y < 0.12:
		_volne_cas = 0.4
		if _volnych_smerov() >= 3:
			_volne_miesto = global_position
	if global_position.distance_to(_kotva) > 0.08:
		_kotva = global_position
		_stoji_cas = 0.0
		return
	if chce_ist:
		_stoji_cas += dt
	if _stoji_cas < 1.0:
		return
	_stoji_cas = 0.0
	if _volne_miesto.is_finite() and _volnych_smerov() == 0 and _volne_miesto.distance_to(global_position) < 6.0:
		global_position = _volne_miesto
		velocity = Vector3.ZERO


func _volnych_smerov() -> int:
	var n := 0
	for i in 8:
		if not test_move(global_transform, Vector3(sin(i * PI / 4), 0, cos(i * PI / 4)) * 0.2):
			n += 1
	return n


## Výška očí nad podlahou podľa toho, nakoľko hráč čupí.
## Hráč je v hre (nie v dialógu či okne) – medzerník, ktorý posunul dialóg, nesmie aj vyskočiť.
func _v_hre() -> bool:
	var h = get_parent()
	return h == null or h.get("ui") == null or h.ui.v_hre()


## Krok podľa povrchu pod nohami (drevo, dlažba/betón, tráva/slama).
func _zvuk_kroku(db: float) -> void:
	var h = get_parent()
	if h == null or not h.get("zv"):
		return
	var pod := "wood"
	if h.get("v_dedine") and h.miestnost and h.miestnost.has_method("povrch_pod"):
		pod = h.miestnost.povrch_pod(global_position)   # v dedine podľa toho, kde práve stojí
	elif h.get("k") is Dictionary:
		pod = h.k.get("floor", "wood")
	var druh := "krok_tv" if pod in ["tile", "concrete", "terakota"] else ("krok_tr" if pod in ["grass", "straw"] else "krok")
	h.zv.hraj(druh + str(randi() % 4), db + (2.0 if druh == "krok_tr" else 0.0))


func vyska_oci() -> float:
	return lerp(VYSKA_OCI, VYSKA_CUP, smoothstep(0.0, 1.0, cup))



## Ruky siahajú až 80 cm pred oči, takže tesne pri stene sú v skutočnosti za ňou (kreslia sa pred ňou) a jej tieň
## by z nich spravil čierne siluety. Tieňovač rúk preto počíta svetlo o kus bližšie k čelovke (PRIBLIZ v ruky.gdshader)
## a čelovka na ne svieti vlastným lúčom bez tieňov, slabším presne o to, o koľko sú bližšie.
const PRIBLIZ := 0.4
const JAS_NA_RUKACH := 0.5266   # = PRIBLIZ ^ 0.7 (spot_attenuation)


func _celovka_na_ruky() -> void:
	var vrstva: int = preload("res://skripty/ruky.gd").VRSTVA
	_cel_ruky = SpotLight3D.new()
	nastav_celovku(_cel_ruky, JAS_NA_RUKACH)
	_cel_ruky.shadow_enabled = false
	_cel_ruky.spot_range = 1.5      # ďalej ako ruky svietiť nemusí (karta ho inak počíta po celej izbe)
	_cel_ruky.light_volumetric_fog_energy = 0.0
	_cel_ruky.light_cull_mask = vrstva
	celovka.light_cull_mask &= ~vrstva
	celovka.add_child(_cel_ruky)   # svieti a otáča sa s ňou


static var _kuzel_tex: ImageTexture


## Svetelná stopa LED čelovky: jasný stred, mäkký prechod, slabý prstenec od reflektora
## a široký rozptyl do strán (namiesto plochého kruhu s ostrým okrajom).
static func kuzel_celovky() -> ImageTexture:
	if _kuzel_tex:
		return _kuzel_tex
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# jemné nerovnosti reflektora: niekoľko slabých sústredných vĺn s náhodnou fázou
	var faza := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5) / (n * 0.5)
			var r := d.length()
			if r >= 1.0:
				img.set_pixel(x, y, Color.BLACK)
				continue
			var stred := exp(-pow(r / 0.2, 2.0))
			var luc := 0.62 * (1.0 - smoothstep(0.18, 0.6, r))
			var prsten := 0.1 * exp(-pow((r - 0.56) / 0.045, 2.0))
			var rozptyl := 0.2 * (1.0 - smoothstep(0.5, 0.98, r))
			var vlny := 1.0 + 0.035 * sin(r * 48.0 + faza[0]) + 0.02 * sin(r * 91.0 + faza[1]) + 0.015 * sin(atan2(d.y, d.x) * 5.0 + faza[2]) * r
			var v: float = clampf((stred * 0.75 + luc + prsten + rozptyl) / 1.37 * vlny, 0.0, 1.0)
			# mierne teplejší okraj (LED s reflektorom má studený stred a teplejší rozptyl)
			img.set_pixel(x, y, Color(v, v * (0.985 + 0.015 * (1.0 - r)), v * (0.95 + 0.05 * (1.0 - r))))
	img.generate_mipmaps()
	_kuzel_tex = ImageTexture.create_from_image(img)
	return _kuzel_tex


## Nastavenie svetla čelovky (hráč aj kamarát v hre pre dvoch); sila 1.0 = vlastná čelovka.
static func nastav_celovku(l: SpotLight3D, sila: float) -> void:
	l.light_color = Color.hex(0xfff3e2ff)
	l.light_projector = kuzel_celovky()
	# miernejší pokles so vzdialenosťou: stena na 3 m je osvetlená rovnako ako predtým,
	# ale vec tesne pred očami (tvár, vypínač, sadra) už nezbelie do bielej plochy
	l.light_energy = 5.0 * sila
	l.spot_range = 15.0
	l.spot_angle = 44.0
	# starý počítač (OpenGL) nevie premietať obrázok kužeľa: úbytok svetla ku kraju spraví samo svetlo
	l.spot_angle_attenuation = 1.5 if preload("res://skripty/miestnost.gd").opengl else 0.35
	l.spot_attenuation = 0.7
	l.shadow_enabled = true
	l.shadow_blur = 1.0
	l.light_volumetric_fog_energy = 0.9
	l.light_size = 0.025


## Prach vznášajúci sa vo vzduchu – vidno ho len tam, kam svieti čelovka alebo lampa.
func _prach() -> void:
	if preload("res://skripty/miestnost.gd").kvalita < 1:
		return
	var p := GPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = 150
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-4, -2, -6), Vector3(8, 4, 8))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(2.2, 1.3, 2.0)
	pm.gravity = Vector3(0, -0.004, 0)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.005
	pm.initial_velocity_max = 0.03
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_speed_random = 0.3
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	var krivka := Curve.new()
	krivka.add_point(Vector2(0, 0))
	krivka.add_point(Vector2(0.15, 1))
	krivka.add_point(Vector2(0.85, 1))
	krivka.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = krivka
	pm.scale_curve = ct
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.008, 0.008)
	var mt := StandardMaterial3D.new()
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(1, 0.97, 0.9, 0.5)
	mt.roughness = 1.0
	mt.disable_receive_shadows = true
	var gr := GradientTexture2D.new()
	gr.fill = GradientTexture2D.FILL_RADIAL
	gr.fill_from = Vector2(0.5, 0.5)
	gr.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	gr.gradient = g
	mt.albedo_texture = gr
	q.material = mt
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0, 0, -2.8)
	kamera.add_child(p)


func _vytvor_ruky() -> void:
	var RK := preload("res://skripty/ruky.gd")
	var h = get_parent()
	if h and "hrdina" in h:
		var PST := preload("res://skripty/postava.gd")
		var vz: Dictionary = PST.vzhlad(h.hrdina)
		# rukávy: montérková bunda, alebo tričko či mikina pod laclovými nohavicami a vestou
		RK.farba_bundy = PST.BUNDY[int(vz["bunda"])] if int(vz["odev"]) == 0 else PST.TRICKA[int(vz["tricko"])]
		RK.vzhlad = vz
	ruky = RK.new()
	ruky.hrac = self
	kamera.add_child(ruky)


## Po úprave postavy: rukávy v novej farbe montérok.
func prestav_ruky() -> void:
	if ruky and is_instance_valid(ruky):
		ruky.queue_free()
	_vytvor_ruky()
