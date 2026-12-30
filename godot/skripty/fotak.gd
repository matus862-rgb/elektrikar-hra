extends CanvasLayer
## Režim fotenia: svet sa zastaví, hráč lieta voľnou kamerou, vyberie si priblíženie, vzhľad a ostrosť a fotka sa uloží
## do Obrázkov. Pri hre vo dvojici svet beží ďalej, kamarátovi sa hra zastaviť nesmie.

const JZ := preload("res://skripty/jazyk.gd")
const PST := preload("res://skripty/postava.gd")
const HRAC := preload("res://skripty/hrac.gd")
const TUCNE := preload("res://pisma/Barlow-ExtraBold.ttf")
const VZHLADY := ["Skutočný", "Teplý večer", "Studená noc", "Čiernobiely", "Stará fotka", "Film"]
const FILM := 5
const POMER_FILMU := 2.39
const ROZOSTRENIA := ["vypnuté", "jemné", "silné"]
const POSTOJE := ["nie", "stojím", "mávam", "ruky hore", "ukazujem", "tlieskam", "v podrepe"]
const UKONY := ["", "", "zamavaj", "radost", "ukaz", "tlieskaj", ""]
const FOV_OD := 12.0
const FOV_DO := 95.0
const POLOMER := 0.13           # ako blízko k stene sa dá priletieť
const DOSAH := 30.0             # ďaleko od hráča sa v dedine lietať nedá
const STRECHY := 9.0

var hra
var zapnuty := false
var kam: Camera3D
var yaw := 0.0
var pitch := 0.0
var naklon := 0.0
var fov := 55.0
var vzhlad := 0
var jas := 0.0
var rozostrenie := 0
var mriezka := false
var blesk := false
var ja := 0                     # postoj vlastnej postavy, 0 = nie je v zábere
var posledna := ""              # cesta k poslednej fotke

var _fov0 := 55.0
var _ciel_naklon := 0.0
var _v := Vector3.ZERO
var _start := Vector3.ZERO
var _zdroj_atr: CameraAttributesPractical
var _zaostrene := 4.0
var _ostri_cas := 0.0
var zamok_ostrosti := false
var _efekt: CanvasLayer
var _mat: ShaderMaterial
var _panel: PanelContainer
var _riadky := {}               # čo → Label s hodnotou
var _siet: Control
var _pasy: Control
var _blesk: ColorRect
var _svetlo: SpotLight3D         # blesk na fotoaparáte (svieti stále, nech hneď vidno, čo spraví)
var _karta: Control
var _karta_obr: TextureRect
var _karta_text: Label
var _karta_tw: Tween
var _foti := false
var _uklada := -1
var _ulozene_ok := [false]
var _ja: Node3D
var _lampa_bola := true
var _svieti_foto := true
var _skryte: Array = []         # značky nad domami, miesta montáže a svetelné stĺpy rady: na fotku nepatria
var _hlava := Vector2.ZERO
var _ovl := false               # zoznam teraz ukazuje tlačidlá ovládača
var _tlacidla := {}             # podržané tlačidlá ovládača


func priprav(h) -> void:
	hra = h
	name = "Fotak"
	layer = 30
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


# --- zapnúť a vypnúť -------------------------------------------------------------------------

func moze() -> bool:
	return not zapnuty and hra.ui != null and hra.hrac != null and hra.miestnost != null and hra.ui.v_hre() and hra.hrac.aktivny


func zapni() -> void:
	if not moze():
		return
	var hr = hra.hrac
	var ok: Camera3D = hr.kamera
	zapnuty = true
	hr.aktivny = false
	hr.velocity = Vector3.ZERO
	hra._zvyrazni(null)
	if hra._nahlad and is_instance_valid(hra._nahlad):
		hra._nahlad.visible = false
	_skryte = hra._stlpy.filter(func(x): return is_instance_valid(x) and x.visible)
	if hra.v_dedine:
		_skryte.append_array(hra.miestnost.find_children("Znacka*", "Node3D", true, false).filter(func(x): return x.has_meta("stav") and x.visible))
	if hra.miestnost.get("znacky") is Array:
		_skryte.append_array(hra.miestnost.znacky.filter(func(x): return is_instance_valid(x) and x.visible))      # krúžky a „duchovia“ na miestach montáže
	for x in _skryte:
		x.visible = false
	hra.ui.visible = false
	if hr.ruky:
		hr.ruky.visible = false
	_lampa_bola = hr.celovka.visible
	_svieti_foto = _lampa_bola
	kam = Camera3D.new()
	kam.near = ok.near
	kam.far = ok.far
	kam.cull_mask = ok.cull_mask
	kam.fov = ok.fov
	kam.process_mode = Node.PROCESS_MODE_ALWAYS
	hra.add_child(kam)
	kam.global_position = ok.global_position
	_zdroj_atr = ok.attributes if ok.attributes is CameraAttributesPractical else null
	kam.attributes = _zdroj_atr.duplicate() if _zdroj_atr else CameraAttributesPractical.new()
	kam.make_current()
	_svetlo = SpotLight3D.new()
	_svetlo.position = Vector3(0.05, 0.11, 0.0)
	_svetlo.light_color = Color(1.0, 0.965, 0.92)
	_svetlo.light_energy = 1.2
	_svetlo.light_specular = 0.35
	_svetlo.light_volumetric_fog_energy = 0.0
	_svetlo.spot_range = 11.0
	_svetlo.spot_angle = 52.0
	_svetlo.spot_angle_attenuation = 0.5
	_svetlo.spot_attenuation = 0.8
	_svetlo.shadow_enabled = true
	_svetlo.visible = false
	kam.add_child(_svetlo)
	blesk = false
	yaw = hr.yaw
	pitch = hr.pitch
	naklon = 0.0
	_ciel_naklon = 0.0
	_fov0 = ok.fov
	fov = ok.fov
	_v = Vector3.ZERO
	_start = ok.global_position
	vzhlad = 0
	jas = 0.0
	rozostrenie = 0
	zamok_ostrosti = false
	ja = 0
	_natoc()
	# fotky v plnom rozlíšení, aj keď ho hra práve znížila kvôli plynulosti
	get_viewport().scaling_3d_scale = clampf(float(hra.nastavenia.get("mierka3d", 1.0)), 0.5, 1.0)
	if not hra.siet.spolu():
		get_tree().paused = true
	hra.zv.process_mode = Node.PROCESS_MODE_ALWAYS      # vietor, hudba a cvaknutie znejú, aj keď svet stojí
	_postav()
	visible = true
	_efekt.visible = true
	_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if bool(hra.nastavenia.get("mys_pohlad", true)) else Input.MOUSE_MODE_VISIBLE
	_obnov()


func vypni() -> void:
	if not zapnuty or _foti:
		return
	zapnuty = false
	visible = false
	_efekt.visible = false
	_tlacidla.clear()
	if _ja and is_instance_valid(_ja):
		_ja.queue_free()
	_ja = null
	var hr = hra.hrac
	hr.celovka.visible = _lampa_bola
	for x in _skryte:
		if is_instance_valid(x):
			x.visible = true
	_skryte.clear()
	if hr.ruky:
		hr.ruky.visible = true
	hr.kamera.make_current()
	kam.queue_free()
	kam = null
	get_viewport().scaling_3d_scale = hra._dyn_mierka
	get_tree().paused = false
	hra.zv.process_mode = Node.PROCESS_MODE_INHERIT
	hra.ui.visible = true
	if not hra.ui._dlg_bezi:
		hr.aktivny = true
		hra.zachyt_mys()


# --- obrazovka ---------------------------------------------------------------------------------

func _postav() -> void:
	if _efekt == null:
		_efekt = CanvasLayer.new()
		_efekt.layer = 5
		_efekt.process_mode = Node.PROCESS_MODE_ALWAYS
		hra.add_child(_efekt)
		var r := ColorRect.new()
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shadery/fotka.gdshader")
		r.material = _mat
		_efekt.add_child(r)
		_pasy = _kresba(func(c: Control):
			if vzhlad != FILM:
				return
			var h := maxf(0.0, (c.size.y - c.size.x / POMER_FILMU) * 0.5)
			c.draw_rect(Rect2(0, 0, c.size.x, h), Color.BLACK)
			c.draw_rect(Rect2(0, c.size.y - h, c.size.x, h), Color.BLACK))
		_siet = _kresba(func(c: Control):
			if not mriezka:
				return
			var v := vyrez(c.size)
			for i in [1.0 / 3.0, 2.0 / 3.0]:
				for q in [[Color(0, 0, 0, 0.35), 3.0], [Color(1, 1, 1, 0.55), 1.0]]:
					c.draw_line(v.position + Vector2(v.size.x * i, 0), v.position + Vector2(v.size.x * i, v.size.y), q[0], q[1])
					c.draw_line(v.position + Vector2(0, v.size.y * i), v.position + Vector2(v.size.x, v.size.y * i), q[0], q[1]))
		_blesk = ColorRect.new()
		_blesk.color = Color(1, 1, 1, 0)
		_blesk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_blesk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_blesk)
	_postav_zoznam()


func _kresba(f: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): f.call(c))
	add_child(c)
	return c


## Časť obrazu, ktorá na fotke ostane (film je širokouhlý).
func vyrez(vel: Vector2) -> Rect2:
	if vzhlad != FILM or vel.x / vel.y >= POMER_FILMU:
		return Rect2(Vector2.ZERO, vel)
	var h := vel.x / POMER_FILMU
	return Rect2(0, (vel.y - h) * 0.5, vel.x, h)


## Čo → [klávesy, tlačidlá ovládača, názov].
func _polozky() -> Array:
	var N := Klavesy
	var k := func(x: int) -> String: return N.nazov_klavesu(x)
	return [
		["odfot", ["Enter", "@mys"], ["A"], JZ.t("Odfotiť")],
		["let", [N.nazov("vpred"), N.nazov("vlavo"), N.nazov("vzad"), N.nazov("vpravo")], ["L"], JZ.t("Let")],
		["vyska", [N.nazov("skok"), N.nazov("cupnut")], ["RT", "LT"], JZ.t("Hore a dole")],
		["fov", [JZ.t("Koliesko")], ["LB", "RB"], JZ.t("Priblíženie")],
		["naklon", [k.call(KEY_Q), k.call(KEY_E)], ["✚←", "✚→"], JZ.t("Náklon")],
		["jas", [k.call(KEY_N), k.call(KEY_M)], ["✚↓", "✚↑"], JZ.t("Jas")],
		["vzhlad", [k.call(KEY_V)], ["X"], JZ.t("Vzhľad")],
		["rozostrenie", [k.call(KEY_B)], ["Y"], JZ.t("Rozmazané pozadie")],
		["ostrost", ["@mys2"], [], JZ.t("Zamknúť ostrosť")],
		["ja", [k.call(KEY_C)], ["L3"], JZ.t("Ja v zábere")],
		["lampa", [N.nazov("lampa")], ["R3"], JZ.t("Čelovka")],
		["blesk", [k.call(KEY_F)], ["Back"], JZ.t("Blesk")],
		["mriezka", [k.call(KEY_G)], [], JZ.t("Mriežka")],
		["skry", [k.call(KEY_H)], ["Start"], JZ.t("Skryť zoznam")],
		["spat", ["Esc"], ["B"], JZ.t("Späť do hry")],
	]


func _postav_zoznam() -> void:
	if _panel:
		_panel.queue_free()
	_ovl = Klavesy.ovladac
	_riadky.clear()
	var ui = hra.ui
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", ui.panel_styl(Color(0.05, 0.06, 0.08, 0.78), 14))
	_panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.offset_left = 22
	add_child(_panel)
	move_child(_blesk, -1)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	_panel.add_child(v)
	var nadpis: Label = ui._label(JZ.t("Režim fotenia"), 24, ui.ZLTA)
	nadpis.add_theme_font_override("font", TUCNE)
	v.add_child(nadpis)
	for p in _polozky():
		if p[0] in ["rozostrenie", "ostrost"] and not _vie_rozostrit() or _ovl and p[2].is_empty():
			continue
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(456, 34)
		var id: String = p[0]
		b.pressed.connect(func(): _urob(id))
		if id in ["let", "vyska"]:
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(b)
		var h := HBoxContainer.new()
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", 5)
		b.add_child(h)
		var kl := HBoxContainer.new()
		kl.custom_minimum_size.x = 176
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kl.add_theme_constant_override("separation", 4)
		for x in (p[2].map(func(t): return Klavesy.OVLADAC_PS.get(t, t) if Klavesy.ps else t) if _ovl else p[1]):
			var cap: Control = ui._klaves_cap(x)
			cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			kl.add_child(cap)
		h.add_child(kl)
		var l: Label = ui._label(p[3], 17, ui.INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var o: Label = ui._label("", 17, ui.ZLTA)
		h.add_child(o)
		_riadky[id] = o


func _obnov() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("vzhlad", vzhlad)
	_mat.set_shader_parameter("jas", jas)
	var ano := func(x: bool) -> String: return JZ.t("áno") if x else JZ.t("nie")
	var hod := {
		"fov": ("%.1f×" % (tan(deg_to_rad(_fov0) * 0.5) / tan(deg_to_rad(fov) * 0.5))).replace(".", "." if JZ.kod == "en" else ","),
		"naklon": "%d°" % roundi(rad_to_deg(-_ciel_naklon)),
		"jas": ("%+.1f" % jas).replace(".", "." if JZ.kod == "en" else ",") if absf(jas) > 0.01 else "0",
		"vzhlad": JZ.t(VZHLADY[vzhlad]),
		"rozostrenie": JZ.t(ROZOSTRENIA[rozostrenie]),
		"ostrost": ano.call(zamok_ostrosti),
		"ja": JZ.t(POSTOJE[ja]),
		"lampa": ano.call(_svieti_foto),
		"blesk": ano.call(blesk),
		"mriezka": ano.call(mriezka),
	}
	for x in _riadky:
		_riadky[x].text = str(hod.get(x, ""))
	_siet.queue_redraw()
	_pasy.queue_redraw()


func _vie_rozostrit() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


# --- ovládanie --------------------------------------------------------------------------------------

func _urob(co: String, smer := 1) -> void:
	match co:
		"odfot":
			odfot()
			return
		"fov":
			fov = clampf(fov * pow(0.9, smer), FOV_OD, FOV_DO)
		"jas":
			jas = clampf(snappedf(jas + 0.25 * smer, 0.25), -2.0, 2.5)
		"vzhlad":
			vzhlad = posmod(vzhlad + smer, VZHLADY.size())
		"rozostrenie":
			if _vie_rozostrit():
				rozostrenie = posmod(rozostrenie + smer, ROZOSTRENIA.size())
				_ostri_cas = 0.0
				_zaostri(0.0)
		"ostrost":
			if _vie_rozostrit():
				zamok_ostrosti = not zamok_ostrosti
				if zamok_ostrosti:
					_zaostrene = _vzdialenost_stredu(true)      # zamkne to, čo je práve v strede; potom si záber zloží, ako chce
					if rozostrenie == 0:
						rozostrenie = 1
		"ja":
			ja = posmod(ja + smer, POSTOJE.size())
			_postav_ma()
		"lampa":
			_prepni_lampu()
		"blesk":
			blesk = not blesk
			_svetlo.visible = blesk
		"mriezka":
			mriezka = not mriezka
		"naklon":
			_ciel_naklon = 0.0      # klik na riadok: kamera sa vyrovná
		"skry":
			_panel.visible = not _panel.visible
		"spat":
			vypni()
			return
	_obnov()


func _input(e: InputEvent) -> void:
	if not zapnuty:
		return
	if e is InputEventMouseMotion:
		var zajata := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if zajata or e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) and get_viewport().gui_get_hovered_control() == null:
			var c: float = hra.hrac.citlivost * (1.0 if zajata else 1.3) * clampf(fov / 55.0, 0.2, 1.2)
			_otoc_o(e.relative.x * c, e.relative.y * c)
		if zajata:
			get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed:
				_urob("fov", 1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			get_viewport().set_input_as_handled()
		elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			get_viewport().set_input_as_handled()
			if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				odfot()
			elif e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
				_urob("ostrost")
		return
	if not (e is InputEventKey):
		return
	get_viewport().set_input_as_handled()
	if not e.pressed or e.echo:
		return
	var k: int = e.physical_keycode
	if k == KEY_ESCAPE or Klavesy.je(e, "foto"):
		vypni()
	elif k in [KEY_ENTER, KEY_KP_ENTER] and e.alt_pressed or k == KEY_F11:
		hra.prepni_celu()
	elif k in [KEY_ENTER, KEY_KP_ENTER]:
		odfot()
	elif k == KEY_O and posledna != "":
		otvor_priecinok()
	elif Klavesy.je(e, "lampa"):
		_urob("lampa")
	else:
		for q in [[KEY_V, "vzhlad", 1], [KEY_B, "rozostrenie", 1], [KEY_C, "ja", 1], [KEY_F, "blesk", 1], [KEY_G, "mriezka", 1], [KEY_H, "skry", 1], [KEY_N, "jas", -1], [KEY_M, "jas", 1]]:
			if k == q[0]:
				_urob(q[1], q[2])
				return


## Tlačidlo herného ovládača (volá ovladac.gd).
func ovladac(b: int, dole: bool) -> void:
	_tlacidla[b] = dole
	if not dole:
		return
	match b:
		JOY_BUTTON_A:
			odfot()
		JOY_BUTTON_B:
			vypni()
		JOY_BUTTON_X:
			_urob("vzhlad")
		JOY_BUTTON_Y:
			_urob("rozostrenie")
		JOY_BUTTON_DPAD_UP:
			_urob("jas", 1)
		JOY_BUTTON_DPAD_DOWN:
			_urob("jas", -1)
		JOY_BUTTON_LEFT_STICK:
			_urob("ja")
		JOY_BUTTON_RIGHT_STICK:
			_urob("lampa")
		JOY_BUTTON_BACK:
			_urob("blesk")
		JOY_BUTTON_START:
			_urob("skry")


func _otoc_o(x: float, y: float) -> void:
	yaw -= x
	pitch = clampf(pitch - y * (-1.0 if hra.hrac.obratena_os else 1.0), -1.5, 1.5)
	_natoc()


func _natoc() -> void:
	kam.global_basis = Basis.from_euler(Vector3(pitch, yaw, naklon))


var packa_l := Vector2.ZERO
var packa_p := Vector2.ZERO


func _process(dt: float) -> void:
	if _uklada >= 0 and WorkerThreadPool.is_task_completed(_uklada):
		WorkerThreadPool.wait_for_task_completion(_uklada)
		_uklada = -1
		_ukaz_kartu()
	if not zapnuty or kam == null:
		return
	if hra.ui._dlg_bezi and not _foti:
		vypni()      # niekto hráča oslovil
		return
	if _ovl != Klavesy.ovladac:
		var bol := _panel.visible
		_postav_zoznam()
		_panel.visible = bol
		_obnov()
	dt = minf(dt, 0.1)
	if packa_p != Vector2.ZERO:
		var c: float = 2.6 * float(hra.nastavenia.get("citlivost_ovl", 1.0)) * clampf(fov / 55.0, 0.2, 1.2) * packa_p.length() * dt
		_otoc_o(packa_p.x * c, packa_p.y * c * 0.75)
	# let
	var s := (Input.get_vector("vlavo", "vpravo", "vpred", "vzad") + packa_l).limit_length(1.0)
	var hore := float(Input.is_action_pressed("skok") or _tlacidla.get(-2, false)) - float(Input.is_action_pressed("cupnut") or _tlacidla.get(-1, false))
	var v := Basis(Vector3.UP, yaw) * Vector3(s.x, hore * 0.8, s.y)
	v *= (4.5 if hra.v_dedine else 1.5) * (2.6 if Input.is_action_pressed("beh") else 1.0)
	_v = _v.lerp(v, 1.0 - exp(-dt * 9.0))
	if _v.length_squared() > 1e-5:
		_let(_v * dt)
	# priblíženie a náklon plynulo dobiehajú
	if _tlacidla.get(JOY_BUTTON_LEFT_SHOULDER, false) or _tlacidla.get(JOY_BUTTON_RIGHT_SHOULDER, false):
		fov = clampf(fov * pow(0.45, dt * (1.0 if _tlacidla.get(JOY_BUTTON_RIGHT_SHOULDER, false) else -1.0)), FOV_OD, FOV_DO)
		_obnov()
	kam.fov = lerpf(kam.fov, fov, 1.0 - exp(-dt * 12.0))
	var n := float(Input.is_physical_key_pressed(KEY_Q) or _tlacidla.get(JOY_BUTTON_DPAD_LEFT, false)) - float(Input.is_physical_key_pressed(KEY_E) or _tlacidla.get(JOY_BUTTON_DPAD_RIGHT, false))
	if n != 0.0:
		_ciel_naklon = clampf(_ciel_naklon + n * dt * 0.7, -PI / 4, PI / 4)
		_obnov()
	if absf(naklon - _ciel_naklon) > 1e-5:
		naklon = lerpf(naklon, _ciel_naklon, 1.0 - exp(-dt * 12.0))
		_natoc()
	_zaostri(dt)
	if blesk:
		# ako skutočný blesk: na bližšiu vec slabšie, nech neprepáli tvár
		if rozostrenie == 0:
			_ostri_cas -= dt
			if _ostri_cas <= 0.0:
				_ostri_cas = 0.1
				_zaostrene = _vzdialenost_stredu()
		_svetlo.light_energy = lerpf(_svetlo.light_energy, clampf(0.55 * _zaostrene, 0.45, 3.5), 1.0 - exp(-dt * 8.0))
	if _ja and is_instance_valid(_ja):
		_ja.visible = kam.global_position.distance_to(hra.hrac.kamera.global_position) > 0.55
		_pozri_do_kamery(dt)


# --- let: cez steny, domy a nábytok sa neprejde ----------------------------------------------------

func _let(o: Vector3) -> void:
	var dlzka := o.length()
	var krokov := ceili(dlzka / 0.1)
	for i in krokov:
		var d := o / krokov
		if _skus(d):
			continue
		# šikmo do steny: pozdĺž nej sa ide ďalej
		var isiel := false
		for os in [Vector3(d.x, 0, 0), Vector3(0, d.y, 0), Vector3(0, 0, d.z)]:
			if os.length_squared() > 1e-10:
				isiel = _skus(os) or isiel
		if not isiel:
			return


func _skus(d: Vector3) -> bool:
	var p := kam.global_position
	if volne(p + d) or not volne(p) and (p + d).distance_to(_start) < p.distance_to(_start):
		kam.global_position = p + d
		return true
	return false


func volne(p: Vector3) -> bool:
	if p.y < 0.1:
		return false
	if hra.v_dedine:
		if p.y > 16.0 or p.distance_to(_start) > DOSAH:
			return false
		if p.y > 5.0:
			# nad stenami domov je ešte strecha
			for b in hra.miestnost.BUDOVY:
				var q := (p - Vector3(b["x"], 0, b["z"])).rotated(Vector3.UP, -float(b["ry"]))
				if p.y < STRECHY and absf(q.x) < float(b["w"]) * 0.5 + 0.6 and absf(q.z) < float(b["d"]) * 0.5 + 0.6:
					return false
	elif p.y > 2.86 or p.distance_to(_start) > DOSAH:
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var g := SphereShape3D.new()
	g.radius = POLOMER
	q.shape = g
	q.transform.origin = p
	q.exclude = [hra.hrac.get_rid()]
	return hra.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# --- ostrosť ------------------------------------------------------------------------------------------

## Zaostrí na vlastnú postavu, ak je v zábere, inak na to, čo je v strede obrazu.
func _vzdialenost_stredu(len_stred := false) -> float:
	var od := kam.global_position
	var smer := -kam.global_basis.z
	if not len_stred and _ja and is_instance_valid(_ja) and _ja.visible:
		var tvar: Vector3 = _ja.global_position + Vector3(0, 1.0 if POSTOJE[ja] == "v podrepe" else 1.5, 0)
		if kam.is_position_in_frustum(tvar):
			return maxf((tvar - od).dot(smer), 0.25)
	var q := PhysicsRayQueryParameters3D.create(od, od + smer * 80.0)
	q.exclude = [hra.hrac.get_rid()]
	var r: Dictionary = hra.get_world_3d().direct_space_state.intersect_ray(q)
	var naj: float = od.distance_to(r["position"]) if not r.is_empty() else 80.0
	# ľudia nemajú pevné telo: meria sa vzdialenosť lúča od ich osi
	var ludia := get_tree().get_nodes_in_group("klienti")
	if _ja and is_instance_valid(_ja) and _ja.visible:
		ludia.append(_ja)
	if hra.siet.avatar and is_instance_valid(hra.siet.avatar):
		ludia.append(hra.siet.avatar)
	for u in ludia:
		if not (u is Node3D and u.is_visible_in_tree()):
			continue
		var pata: Vector3 = u.global_position
		var b := Geometry3D.get_closest_points_between_segments(od, od + smer * naj, pata + Vector3(0, 0.2, 0), pata + Vector3(0, 1.75, 0))
		if b[0].distance_to(b[1]) < 0.3:
			naj = minf(naj, od.distance_to(b[0]))
	return maxf(naj, 0.25)


func _zaostri(dt: float) -> void:
	var a: CameraAttributesPractical = kam.attributes
	if rozostrenie == 0:
		a.dof_blur_near_enabled = false
		a.dof_blur_far_enabled = _zdroj_atr != null and _zdroj_atr.dof_blur_far_enabled
		if _zdroj_atr:
			a.dof_blur_amount = _zdroj_atr.dof_blur_amount
			a.dof_blur_far_distance = _zdroj_atr.dof_blur_far_distance
			a.dof_blur_far_transition = _zdroj_atr.dof_blur_far_transition
		return
	_ostri_cas -= dt
	if _ostri_cas <= 0.0 and not zamok_ostrosti:
		_ostri_cas = 0.08
		_zaostrene = _vzdialenost_stredu()
	var d := _zaostrene
	var t := 1.0 if dt <= 0.0 else 1.0 - exp(-dt * 7.0)
	a.dof_blur_amount = [0.0, 0.05, 0.13][rozostrenie]
	a.dof_blur_far_enabled = true
	a.dof_blur_far_distance = lerpf(a.dof_blur_far_distance, d * 1.12 + 0.1, t)
	a.dof_blur_far_transition = lerpf(a.dof_blur_far_transition, d * 1.1 + 0.3, t)
	a.dof_blur_near_enabled = d > 0.7
	a.dof_blur_near_distance = lerpf(a.dof_blur_near_distance, d * 0.72, t)
	a.dof_blur_near_transition = lerpf(a.dof_blur_near_transition, d * 0.45, t)


# --- hráčova postava a čelovka ------------------------------------------------------------------------

func _postav_ma() -> void:
	var hr = hra.hrac
	if ja == 0:
		if _ja and is_instance_valid(_ja):
			_ja.queue_free()
		_ja = null
		hr.celovka.visible = _svieti_foto
		return
	if _ja == null or not is_instance_valid(_ja):
		_ja = PST.postav_hraca(PST.vzhlad(hra.hrdina))
		_ja.name = "JaNaFotke"
		hra.miestnost.add_child(_ja)
		_ja.global_position = hr.global_position
		_ja.rotation.y = hr.yaw
		_hlava = Vector2(0, hr.pitch)
		if _drzi():
			hra.siet._daj_do_ruky(_ja, str(hra.sel), hra.IT)
		# svetlo svieti z čelovky na prilbe
		var s := SpotLight3D.new()
		HRAC.nastav_celovku(s, 1.0)
		s.name = "FotoCelovka"
		var kde: Node3D = _ja.find_child("CelovkaMH", true, false)
		if kde:
			s.position = Vector3(0, 0, -0.16)      # pred prilbou, inak by si lampa svietila do vlastného krytu
			kde.add_child(s)
		else:
			s.position = Vector3(0, 0.19, -0.33)
			_ja.find_child("Hlava", true, false).add_child(s)
		s.visible = _svieti_foto
		hr.celovka.visible = false
	# postoj: úkon sa zahrá do polovice a tam postava zamrzne
	if str(_ja.get_meta("ukon", "")) != "":
		_ja.set_meta("ukon_t", 99.0)
	var cup: float = 1.0 if POSTOJE[ja] == "v podrepe" else float(hr.cup)
	var krokov := 40
	if UKONY[ja] != "":
		PST.animuj(_ja, 0.01, 0.0, false, 0.0, 0.0)
		PST.ukon(_ja, UKONY[ja])
		krokov = roundi(float(PST.UKONY_POSTAVY[UKONY[ja]]) * 0.5 * 30.0)
	for i in krokov:
		PST.animuj(_ja, 1.0 / 30.0, 0.0, _drzi(), hr.pitch, cup)


func _drzi() -> bool:
	return hra.sel != null and not hra.v_dedine


## Postava otočí hlavu za fotoaparátom, kým je pred ňou. Keď zájde za chrbát, pozerá sa pred seba.
func _pozri_do_kamery(dt: float) -> void:
	var u = _ja.get_meta("uzly") if _ja.has_meta("uzly") else null
	if u == null:
		return
	var h: Node3D = u["Hlava"]
	var d: Vector3 = (h.get_parent() as Node3D).global_basis.inverse() * (kam.global_position - h.global_position - Vector3(0, 0.08, 0))
	var y := atan2(-d.x, -d.z)
	var x := atan2(d.y, Vector2(d.x, d.z).length())
	var ciel := Vector2(clampf(y, -1.0, 1.0), clampf(x, -0.6, 0.6)) if absf(y) < 1.45 else Vector2.ZERO
	if _hlava.distance_to(ciel) < 0.002 and dt > 0.0:
		return
	_hlava = _hlava.lerp(ciel, 1.0 - exp(-dt * 6.0))
	h.rotation = Vector3(_hlava.y, _hlava.x, 0)
	if _ja.has_meta("mh"):
		preload("res://skripty/mh_postava.gd").prenes(_ja)


func _prepni_lampu() -> void:
	_svieti_foto = not _svieti_foto
	var c: Node3D = hra.hrac.celovka
	if _ja and is_instance_valid(_ja):
		c = _ja.find_child("FotoCelovka", true, false)
	c.visible = _svieti_foto
	hra.zv.hraj("celovka", -10.0, 1.0)


# --- fotka ----------------------------------------------------------------------------------------------

## Priečinok Obrázky/Elektrikar (na Macu Pictures). Keď sa doň nedá zapisovať, fotky ostanú pri uloženej hre.
static func priecinok() -> String:
	var o := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	for d in ([o.path_join("Elektrikar")] if o != "" else []) + [ProjectSettings.globalize_path("user://fotky")]:
		if DirAccess.dir_exists_absolute(d) or DirAccess.make_dir_recursive_absolute(d) == OK:
			return d
	return ""


func odfot() -> void:
	if _foti or _uklada >= 0 or not zapnuty:
		return
	_foti = true
	var bol := _panel.visible
	visible = false      # zoznam, mriežka ani karta na fotku nepatria
	for i in 2:
		await _po_kresleni()
	var t := get_viewport().get_texture()
	var im: Image = t.get_image() if t and _dokreslene else null
	visible = true
	_panel.visible = bol
	_foti = false
	hra.zv.hraj("cvak", -6.0, 1.5, false)
	if im == null or im.is_empty():
		_ukaz_chybu()
		return
	var v := vyrez(Vector2(im.get_size()))
	if v.size != Vector2(im.get_size()):
		im = im.get_region(Rect2i(v))
	_blesk.color.a = 0.85
	create_tween().tween_property(_blesk, "color:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)
	var d := priecinok()
	if d == "":
		_ukaz_chybu()
		return
	var cas := Time.get_datetime_dict_from_system()
	var zaklad := d.path_join("Elektrikar %04d-%02d-%02d %02d.%02d.%02d" % [cas["year"], cas["month"], cas["day"], cas["hour"], cas["minute"], cas["second"]])
	var cesta := zaklad + ".png"
	var i := 2
	while FileAccess.file_exists(cesta):
		cesta = "%s (%d).png" % [zaklad, i]
		i += 1
	posledna = cesta
	im.convert(Image.FORMAT_RGB8)
	var maly: Image = im.duplicate()
	var sir := 300
	maly.resize(sir, maxi(1, roundi(float(sir) * im.get_height() / im.get_width())), Image.INTERPOLATE_LANCZOS)
	_priprav_kartu(ImageTexture.create_from_image(maly))
	# zápis PNG trvá aj pol sekundy, preto beží bokom
	var ok := [false]
	_ulozene_ok = ok
	_uklada = WorkerThreadPool.add_task(func():
		ok[0] = im.save_png(cesta) == OK
		if not ok[0]:
			DirAccess.remove_absolute(cesta)      # na plnom disku ostane len kus súboru, ktorý sa nedá otvoriť
		, false, "fotka")


var _dokreslene := false

func _dokreslil() -> void:
	_dokreslene = true


func _exit_tree() -> void:
	if RenderingServer.frame_post_draw.is_connected(_dokreslil):
		RenderingServer.frame_post_draw.disconnect(_dokreslil)


## Počká, kým sa dokreslí snímka. Okno zmenšené na lištu sa nekreslí vôbec, vtedy sa nečaká donekonečna.
func _po_kresleni() -> void:
	_dokreslene = false
	if not RenderingServer.frame_post_draw.is_connected(_dokreslil):
		RenderingServer.frame_post_draw.connect(_dokreslil)
	for i in 90:
		await get_tree().process_frame
		if _dokreslene:
			break
	# spojenie s grafikou nesmie prežiť koniec hry, zhodilo by ju pri zatváraní
	if RenderingServer.frame_post_draw.is_connected(_dokreslil):
		RenderingServer.frame_post_draw.disconnect(_dokreslil)


func otvor_priecinok() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	OS.shell_show_in_file_manager(posledna)


func _priprav_kartu(tex: Texture2D) -> void:
	if _karta == null:
		_karta = PanelContainer.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.96, 0.95, 0.92)
		s.set_content_margin_all(10)
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = 14
		_karta.add_theme_stylebox_override("panel", s)
		_karta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		_karta.add_child(v)
		_karta_obr = TextureRect.new()
		v.add_child(_karta_obr)
		_karta_text = hra.ui._label("", 15, Color(0.12, 0.13, 0.16))
		_karta_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_karta_text.custom_minimum_size.x = 300
		v.add_child(_karta_text)
		add_child(_karta)
	_karta_obr.texture = tex
	_karta.visible = false


func _ukaz_kartu() -> void:
	if not _ulozene_ok[0]:
		_ukaz_chybu()
		return
	_karta_text.text = JZ.t("Uložené do Obrázkov, priečinok Elektrikar.") if posledna.get_base_dir().get_file() == "Elektrikar" else JZ.t("Uložené pri uloženej hre.")
	if not Klavesy.ovladac:
		_karta_text.text += " " + JZ.t("Priečinok otvoríš klávesom %s.") % Klavesy.nazov_klavesu(KEY_O)
	_vysun(_karta)


func _ukaz_chybu() -> void:
	posledna = ""
	if _karta == null:
		_priprav_kartu(null)
	_karta_obr.texture = null
	_karta_text.text = JZ.t("Fotka sa neuložila. Skontroluj, či je na disku voľné miesto.")
	_vysun(_karta)


func _vysun(c: Control) -> void:
	c.reset_size()
	var r := get_viewport().get_visible_rect().size
	var kde := r - c.size - Vector2(34, 34)
	c.pivot_offset = c.size * 0.5
	c.rotation = deg_to_rad(2.0)
	c.modulate.a = 1.0
	c.position = kde + Vector2(0, c.size.y + 60.0)
	c.visible = true
	if _karta_tw:
		_karta_tw.kill()
	_karta_tw = create_tween()
	_karta_tw.tween_property(c, "position", kde, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_karta_tw.tween_interval(4.0)
	_karta_tw.tween_property(c, "modulate:a", 0.0, 0.5)
	_karta_tw.tween_callback(func(): c.visible = false)
