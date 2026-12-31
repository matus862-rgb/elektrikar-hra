extends Node
## Herný ovládač (Xbox, PlayStation, Steam Deck…). V hre páčky hýbu hráčom a pohľadom a tlačidlá robia to isté čo klávesy.
## V menu, na mape a na obrazovkách zapájania hýbe ľavá páčka kurzorom: A klikne (podržané ťahá žilu alebo istič),
## kríž preskočí na najbližšie tlačidlo, svorku alebo skrutku, pravá páčka posúva zoznam a približuje, B ide o krok späť.

const MRTVA := 0.18          # páčka v pokoji sa nikdy celkom nevráti do stredu
const POHLAD := 3.0          # rad/s pri plne vychýlenej páčke
const KURZOR := 1050.0       # body obrazovky za sekundu
const UMELE := 77            # podľa tohto čísla zariadenia spoznáme vlastné udalosti
const SMERY := {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}

var hra
var _dev := 0
var _kurzor := Vector2.INF
var _drzi := {}              # tlačidlo → čo po pustení uvoľniť (akcia alebo tlačidlo myši)
var _pohyb := {}             # akcie chôdze, ktoré teraz tlačí páčka
var _spuste := {}            # LT a RT: stlačené?
var _opakuj := 0.0
var _smer := Vector2.ZERO    # podržaný kríž
var _kolieska := 0.0
var _klik_cas := {}          # dvojklik: tlačidlo → [čas, miesto]
var _bola_hra := true
var _strana := 0
var _dalsia := 0.0
var _beh := false


func priprav(h) -> void:
	hra = h
	name = "Ovladac"
	process_mode = Node.PROCESS_MODE_ALWAYS
	# vstavané ovládanie okien páčkou a tlačidlom A by klikalo dvakrát
	for a in InputMap.get_actions():
		if str(a).begins_with("ui_"):
			for e in InputMap.action_get_events(a):
				if e is InputEventJoypadButton or e is InputEventJoypadMotion:
					InputMap.action_erase_event(a, e)
	Input.joy_connection_changed.connect(_zapojeny)
	if hra.argy.has("ovladac_ui"):      # snímky: nápovedy pre ovládač (ps = PlayStation)
		Klavesy.ovladac = true
		Klavesy.ps = str(hra.argy["ovladac_ui"]) == "ps"


func _zapojeny(dev: int, ano: bool) -> void:
	if ano:
		_dev = dev
		return
	if Klavesy.ovladac and dev == _dev:
		# ovládač sa odpojil (vybitá batéria): hra nesmie ísť ďalej s podržanou páčkou
		_pouziva(false)
		if hra.ui and hra.ui.v_hre():
			hra.ui.ukaz_pauzu()
		if hra.ui:
			hra.ui.oznam_vsade(JZ.t("Ovládač sa odpojil."), 4.0)


const JZ := preload("res://skripty/jazyk.gd")


## Prepne nápovedy medzi klávesmi a tlačidlami ovládača podľa toho, čím hráč práve hrá.
func _pouziva(ano: bool, dev := -1) -> void:
	if ano and dev >= 0:
		_dev = dev
	if ano == Klavesy.ovladac:
		return
	Klavesy.ovladac = ano
	if ano:
		var n := Input.get_joy_name(_dev).to_lower()
		Klavesy.ps = "ps3" in n or "ps4" in n or "ps5" in n or "playstation" in n or "dualshock" in n or "dualsense" in n or "sony" in n
		_bola_hra = _v_hre()
		_kurzor = Vector2.INF
		_strana = 0
	else:
		_pusti_vsetko()
	if hra.ui and hra.ui.hud:
		hra.ui.obnov_klavesy()


func _v_hre() -> bool:
	return hra.ui != null and hra.ui.hud != null and hra.ui.v_hre() and hra.hrac != null and hra.hrac.aktivny


# --- vstup ----------------------------------------------------------------------------------

## Niektoré klávesnice a myši sa hlásia ako herné zariadenie a posielajú nezmyselné osi – berú sa len známe ovládače.
func _znamy(dev: int) -> bool:
	return Input.is_joy_known(dev) or hra.argy.has("ovladac_test") or hra.argy.has("ovladac_uvod")


func _input(e: InputEvent) -> void:
	if (e is InputEventJoypadButton or e is InputEventJoypadMotion) and not _znamy(e.device):
		return
	if e is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		_pouziva(true, e.device)
		if e.pressed:
			_stlac(e.button_index)
		else:
			_pusti(e.button_index)
	elif e is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if absf(e.axis_value) > 0.4:
			_pouziva(true, e.device)
		if e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			var b := -1 if e.axis == JOY_AXIS_TRIGGER_LEFT else -2
			if e.axis_value > 0.5 and not _spuste.get(b, false):
				_spuste[b] = true
				_stlac(b)
			elif e.axis_value < 0.3 and _spuste.get(b, false):
				_spuste[b] = false
				_pusti(b)
	elif Klavesy.ovladac and e.device != UMELE:
		if e is InputEventKey and e.pressed or e is InputEventMouseButton and e.pressed:
			_pouziva(false)
		elif e is InputEventMouseMotion and e.relative.length() > 3.0 and (_kurzor == Vector2.INF or e.position.distance_to(_kurzor) > 6.0):
			_pouziva(false)


func _stlac(b: int) -> void:
	if hra.fotak != null and hra.fotak.zapnuty:
		hra.fotak.ovladac(b, true)
		return
	if _v_hre():
		match b:
			JOY_BUTTON_A, -2:
				_klaves("pouzit")
			JOY_BUTTON_X:
				_klaves("otvorit")
			JOY_BUTTON_B:
				_akcia(b, "skok")
			JOY_BUTTON_Y:
				_klaves("batoh")
			-1:
				_akcia(b, "cupnut")
			JOY_BUTTON_LEFT_STICK:
				_beh = not _beh
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				_koliesko(b == JOY_BUTTON_RIGHT_SHOULDER, get_viewport().get_visible_rect().size / 2.0)
			JOY_BUTTON_START:
				_surovy(KEY_ESCAPE)
			JOY_BUTTON_BACK:
				_klaves("mapa" if hra.v_dedine else "batoh")
			JOY_BUTTON_DPAD_UP:
				_ako_klaves("lampa")
			JOY_BUTTON_DPAD_RIGHT:
				_klaves("rada")
			JOY_BUTTON_DPAD_LEFT:
				_klaves("mapa" if hra.v_dedine else "ulohy")
			JOY_BUTTON_DPAD_DOWN:
				_klaves("vyhodit")
		return
	var ui = hra.ui
	match b:
		JOY_BUTTON_A, -2:
			if ui._dlg_bezi:
				_klaves("pouzit")
			elif ui._uvod:
				_surovy(KEY_ENTER)
			elif not _nova_strana():
				_mys(b, MOUSE_BUTTON_LEFT)
		JOY_BUTTON_X, -1:
			_mys(b, MOUSE_BUTTON_RIGHT)
		JOY_BUTTON_B, JOY_BUTTON_START:
			if ui._dlg_bezi:
				_klaves("pouzit")
			else:
				_surovy(KEY_ENTER if ui._uvod else KEY_ESCAPE)
		JOY_BUTTON_Y:
			if ui.batoh_okno and ui.batoh_okno.visible:
				_klaves("batoh")
			elif ui.obr and ui.obr.visible:
				_klaves("rada")
		JOY_BUTTON_BACK:
			if ui._mapa_okno and ui._mapa_okno.visible:
				_klaves("mapa")
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
			_smer = SMERY[b]
			_opakuj = 0.4
			_skoc(_smer)


## Stránka sa práve vymenila a kurzor na nej ešte nestojí na hlavnom tlačidle: rýchle druhé stlačenie by kliklo tam, kde
## ostal predtým – trebárs na „Ukončiť hru“. Kurzor sa len postaví, klikne až ďalšie stlačenie.
func _nova_strana() -> bool:
	if not Klavesy.ovladac:
		return false
	var s := _podpis_strany()
	if s == _strana:
		return false
	_strana = s
	_na_hlavne()
	return true


func _pusti(b: int) -> void:
	if hra.fotak != null and hra.fotak.zapnuty:
		hra.fotak.ovladac(b, false)
	if SMERY.has(b) and _smer == SMERY[b]:
		_smer = Vector2.ZERO
	if not _drzi.has(b):
		return
	var co = _drzi[b]
	_drzi.erase(b)
	if co is String:
		Input.action_release(co)
	else:
		_klik(int(co), false)


func _pusti_vsetko() -> void:
	for b in _drzi.keys():
		_pusti(b)
	for a in _pohyb:
		Input.action_release(a)
	_pohyb.clear()
	if _beh:
		_beh = false
		Input.action_release("beh")
	_smer = Vector2.ZERO


# --- umelé udalosti -----------------------------------------------------------------------------

func _surovy(k: int) -> void:
	for dole in [true, false]:
		var e := InputEventKey.new()
		e.device = UMELE
		e.physical_keycode = k
		e.keycode = k
		e.pressed = dole
		Input.parse_input_event(e)


func _klaves(akcia: String) -> void:
	var k := int(Klavesy.mapa.get(akcia, 0))
	if k == 0:
		k = int(Klavesy.PREDVOLENE[akcia])      # hráč si akcii na klávesnici nenechal žiadny kláves
	_surovy(k)


## Akcie, ktoré hra číta z InputMap (čelovka), nie z klávesov.
func _ako_klaves(akcia: String) -> void:
	if akcia == "lampa" and hra.hrac:
		hra.hrac.prepni_lampu()


func _akcia(b: int, akcia: String) -> void:
	Input.action_press(akcia)
	_drzi[b] = akcia


## Bod obrazovky hry → bod okna (hra sa kreslí v mierke 1600 × 900).
func _do_okna(p: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * p


func _mys(b: int, tl: int) -> void:
	_najdi_kurzor()
	_klik(tl, true)
	_drzi[b] = tl


func _klik(tl: int, dole: bool) -> void:
	var e := InputEventMouseButton.new()
	e.device = UMELE
	e.button_index = tl
	e.pressed = dole
	e.position = _do_okna(_kurzor)
	e.global_position = e.position
	e.button_mask = (1 << (tl - 1)) if dole else 0
	if dole:
		var t := Time.get_ticks_msec()
		var p: Array = _klik_cas.get(tl, [-9999, Vector2.INF])
		e.double_click = t - int(p[0]) < 350 and (p[1] as Vector2).distance_to(_kurzor) < 12.0
		_klik_cas[tl] = [t, _kurzor]
	Input.parse_input_event(e)


func _koliesko(dole: bool, kde: Vector2) -> void:
	for d in [true, false]:
		var e := InputEventMouseButton.new()
		e.device = UMELE
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN if dole else MOUSE_BUTTON_WHEEL_UP
		e.pressed = d
		e.factor = 1.0
		e.position = _do_okna(kde)
		e.global_position = e.position
		Input.parse_input_event(e)


# --- kurzor ---------------------------------------------------------------------------------------

func _najdi_kurzor() -> void:
	var r := get_viewport().get_visible_rect()
	if _kurzor == Vector2.INF:
		_kurzor = get_viewport().get_mouse_position()
		if not r.has_point(_kurzor):
			_kurzor = r.get_center()


func _posun(kam: Vector2) -> void:
	var r := get_viewport().get_visible_rect()
	kam = kam.clamp(r.position + Vector2(2, 2), r.end - Vector2(3, 3))
	var o := kam - _kurzor
	_kurzor = kam
	if DisplayServer.get_name() != "headless":
		get_viewport().warp_mouse(kam)
	var e := InputEventMouseMotion.new()
	e.device = UMELE
	e.position = _do_okna(kam)
	e.global_position = e.position
	e.relative = _do_okna(kam) - _do_okna(kam - o)
	for b in _drzi:
		if not _drzi[b] is String:
			e.button_mask |= 1 << (int(_drzi[b]) - 1)
	Input.parse_input_event(e)


## Miesta, na ktoré sa oplatí skočiť: viditeľné tlačidlá a posuvníky, na kresbách skrutky, konce žíl, svorky a domy na mape.
func _ciele() -> Array:
	var o: Array = []
	var r := get_viewport().get_visible_rect()
	for c in hra.ui.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree():
			continue
		if c is BaseButton and not c.disabled or c is Slider or c is LineEdit:
			o.append([(c as Control).get_global_rect().get_center(), c])
		elif c.has_method("body_ovladaca"):
			for p in c.body_ovladaca():
				var g: Vector2 = c.get_global_transform() * p
				if r.has_point(g):
					o.append([g, null])
	return o


## Ciele v danom smere od najlepšieho: blízko a čo najmenej nabok.
static func poradie(od: Vector2, smer: Vector2, ciele: Array) -> Array:
	var zoznam: Array = []
	for c in ciele:
		var d: Vector2 = c[0] - od
		var vpred := d.dot(smer)
		if vpred < 6.0:
			continue
		var bok := absf(d.dot(smer.orthogonal()))
		if bok > vpred * 2.6 + 30.0:
			continue
		zoznam.append([vpred + bok * 2.2, c[0], c[1]])
	zoznam.sort_custom(func(a, b): return a[0] < b[0])
	return zoznam


## Kríž: najbližší cieľ v danom smere. Tlačidlo mimo výrezu zoznamu sa najprv doň posunie.
func _skoc(smer: Vector2) -> void:
	_najdi_kurzor()
	var c0 := get_viewport().gui_get_hovered_control()
	if c0 is Slider and smer.x != 0.0:
		(c0 as Slider).value += (c0.max_value - c0.min_value) * 0.05 * smer.x      # posuvník: vľavo a vpravo mení hodnotu
		return
	var zoznam := poradie(_kurzor, smer, _ciele())
	for z in zoznam.slice(0, 14):
		var kam: Vector2 = z[1]
		var ovl: Control = z[2]
		if ovl != null:
			var sc := _rolovanie(ovl)
			if sc != null and not sc.get_global_rect().grow(-4.0).has_point(kam):
				sc.ensure_control_visible(ovl)
				await get_tree().process_frame
				if not is_instance_valid(ovl):
					return
				kam = ovl.get_global_rect().get_center()
		var pred := _kurzor
		_posun(kam)
		if ovl == null:
			return
		await get_tree().process_frame
		if not is_instance_valid(ovl):
			return
		var pod := get_viewport().gui_get_hovered_control()
		if pod == null or pod == ovl or ovl.is_ancestor_of(pod) or DisplayServer.get_name() == "headless":
			return
		_posun(pred)      # niečo ho zakrýva (okno navrchu): skús ďalší


func _rolovanie(c: Node) -> ScrollContainer:
	var p := c.get_parent()
	while p != null and p != hra.ui:
		if p is ScrollContainer:
			return p
		p = p.get_parent()
	return null


## Na novej obrazovke kurzor rovno stojí na hlavnom tlačidle (Pokračovať, Hotovo…).
func _na_hlavne() -> void:
	var naj: Control = null
	for bt in hra.ui.find_children("*", "Button", true, false):
		if bt.is_visible_in_tree() and not bt.disabled and bt.has_meta("hlavne"):
			naj = bt
	if naj == null and hra.ui.menu.visible:
		for bt in hra.ui.menu.find_children("*", "Button", true, false):
			if bt.is_visible_in_tree() and not bt.disabled:
				naj = bt
				break
	_najdi_kurzor()
	if naj != null:
		_posun(naj.get_global_rect().get_center())


# --- páčky --------------------------------------------------------------------------------------

func _packa(x: int, y: int) -> Vector2:
	var v := Vector2(Input.get_joy_axis(_dev, x), Input.get_joy_axis(_dev, y))
	var d := v.length()
	return Vector2.ZERO if d < MRTVA else v / d * minf(1.0, (d - MRTVA) / (0.95 - MRTVA))


func _chodza(v: Vector2) -> void:
	for q in [["vpred", -v.y], ["vzad", v.y], ["vlavo", -v.x], ["vpravo", v.x]]:
		if q[1] > 0.01:
			Input.action_press(q[0], q[1])
			_pohyb[q[0]] = true
		elif _pohyb.has(q[0]):
			_pohyb.erase(q[0])
			Input.action_release(q[0])


func _process(dt: float) -> void:
	if not Klavesy.ovladac or hra == null or hra.ui == null or hra.ui.hud == null:
		return
	var l := _packa(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var p := _packa(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if hra.fotak != null and hra.fotak.zapnuty:
		hra.fotak.packa_l = l
		hra.fotak.packa_p = p
		_bola_hra = false
		return
	var hra_ide := _v_hre()
	if hra_ide != _bola_hra:
		_bola_hra = hra_ide
		_pusti_vsetko()
		_strana = 0
		_kurzor = Vector2.INF
		_dalsia = 0.0      # kurzor na hlavné tlačidlo hneď, nie až o chvíľu
	if hra_ide:
		_chodza(l)
		if _beh:
			# beh ostáva zapnutý, kým páčka drží smer
			if l.length() < 0.5:
				_beh = false
				Input.action_release("beh")
			else:
				Input.action_press("beh")
		if p != Vector2.ZERO:
			var cit: float = POHLAD * float(hra.nastavenia.get("citlivost_ovl", 1.0)) * (0.55 if hra.ciel else 1.0)      # nad vecou sa pohľad spomalí, ľahšie sa mieri
			var k := p * p.length() * dt * cit
			hra.hrac.yaw -= k.x
			hra.hrac.pitch = clampf(hra.hrac.pitch - k.y * 0.75 * (-1.0 if hra.hrac.obratena_os else 1.0), -1.45, 1.45)
			hra.hrac._otoc()
		return
	# menu a obrazovky
	_dalsia -= dt
	if _dalsia <= 0.0:
		_dalsia = 0.25
		var s := _podpis_strany()
		if s != _strana:
			_strana = s
			_na_hlavne()
	if l != Vector2.ZERO:
		_najdi_kurzor()
		_posun(_kurzor + l * l.length() * KURZOR * dt)
	if absf(p.y) > 0.3:
		_kolieska += absf(p.y) * dt * 11.0
		if _kolieska >= 1.0:
			_kolieska = 0.0
			_najdi_kurzor()
			_koliesko(p.y > 0.0, _kurzor)
	if _smer != Vector2.ZERO:
		_opakuj -= dt
		if _opakuj <= 0.0:
			_opakuj = 0.14
			_skoc(_smer)


## Ktorá obrazovka je otvorená (aby sa kurzor na novej postavil na hlavné tlačidlo).
func _podpis_strany() -> int:
	var ui = hra.ui
	if ui._dlg_bezi:
		return 1
	if ui.obr and ui.obr.visible:
		return hash(["obr", ui.obr.druh, ui.obr.zariadenie])
	if ui.batoh_okno and ui.batoh_okno.visible:
		return 2
	if ui._mapa_okno and ui._mapa_okno.visible:
		return 3
	if ui.menu.visible:
		for n in ui.menu.find_children("*", "Label", true, false):
			if n.is_visible_in_tree() and n.text != "":
				return hash(["menu", n.text])      # nadpis stránky
	return 4


## Zavibruje (zásah prúdom, úder zvona) – len keď hráč hrá ovládačom a vibrácie si nevypol.
func zatras(slaby: float, silny: float, cas: float) -> void:
	if Klavesy.ovladac and bool(hra.nastavenia.get("vibracie", true)):
		Input.start_joy_vibration(_dev, slaby, silny, cas)
