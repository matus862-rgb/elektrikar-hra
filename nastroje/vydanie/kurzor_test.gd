extends SceneTree
## Kurzor myši: na obrazovkách (zapájanie, menu, batoh, mapa) musí byť voľný, v hre zachytený – nech hráč robí čokoľvek.
## xvfb-run … --path godot --script …/kurzor_test.gd -- --bez_3d --mpserver=127.0.0.1:9
var h
var zle := 0
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	_test()
func _s(n := 1) -> void:
	for i in n:
		await process_frame
func _tl(i: int, kde: Vector2) -> void:
	for dole in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = i
		e.pressed = dole
		e.position = kde
		e.global_position = kde
		Input.parse_input_event(e)
		await _s(2)
func _kl(k: int) -> void:
	for dole in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = dole
		Input.parse_input_event(e)
		await _s(2)
func _ma(co: String, zachytena: bool) -> void:
	var je := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if je != zachytena:
		zle += 1
		print("KURZOR ZLE: ", co, " – myš je ", "zachytená" if je else "voľná")
	else:
		print("KURZOR ok: ", co)
func _dom(i: int) -> void:
	await h.spusti(i, false)
	h.ui.menu.visible = false
	await _s(10)
func _test() -> void:
	await _s(30)
	var stred := Vector2(root.size) / 2.0
	await _dom(1)
	_ma("v dome", true)
	h.ui.obr.otvor_panel()
	await _s(5)
	_ma("rozvádzač", false)
	for t in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1]:
		for kde in [stred, Vector2(6, 6), Vector2(root.size) - Vector2(8, 8), Vector2(stred.x, 60)]:
			await _tl(t, kde)
			if not h.ui.obr.visible:
				h.ui.obr.otvor_panel()
				await _s(3)
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				_ma("rozvádzač, tlačidlo myši %d na %s" % [t, kde], false)
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ma("rozvádzač po všetkých tlačidlách", false)
	# držané W pri otvorenej obrazovke hráča nikam neodvedie
	h.hrac.yaw = PI
	h.hrac._otoc()
	var kde0: Vector3 = h.hrac.global_position
	Input.action_press("vpred")
	await _s(60)
	Input.action_release("vpred")
	await _s(5)
	if h.hrac.global_position.distance_to(kde0) > 0.15:
		zle += 1
		print("KURZOR ZLE: za obrazovkou zapájania hráč odkráčal %.1f m" % h.hrac.global_position.distance_to(kde0))
	# rozhovor, ktorý sa začal nad obrazovkou zapájania
	var d := func():
		await h.ui.dialog([["h", "Dobrý večer."]])
		h.hrac.aktivny = true
		h.zachyt_mys()
	d.call()
	await _s(5)
	_ma("rozhovor nad rozvádzačom", false)
	for i in 4:
		await _kl(KEY_SPACE)
	_ma("rozvádzač po rozhovore (dlg=%s)" % h.ui._dlg_bezi, false)
	h.ui.obr.zavri()
	await _s(3)
	_ma("po zavretí rozvádzača", true)
	await _dotyk()
	h.ui.ukaz_batoh()
	await _s(3)
	_ma("batoh", false)
	for t in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_RIGHT]:
		await _tl(t, stred)
	_ma("batoh po koliesku", false)
	h.zachyt_mys()
	_ma("batoh, keď iná časť hry pýta myš", false)
	h.ui.zavri_batoh()
	await _s(3)
	_ma("po zavretí batohu", true)
	h.ui.ukaz_pauzu()
	await _s(3)
	for t in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_RIGHT]:
		await _tl(t, stred)
	_ma("pauza", false)
	# rozrobené nastavovanie klávesy nesmie neskôr v hre vyhodiť menu
	h.ui.ukaz_klavesy(true)
	h.ui._caka_klaves = "rada"
	h.ui.pokracuj()
	await _s(3)
	await _kl(KEY_K)
	if h.ui.menu.visible or Klavesy_rada() == KEY_K:
		zle += 1
		print("KURZOR ZLE: zabudnuté čakanie na kláves počas hry otvorilo menu alebo zmenilo ovládanie")
	h.ui.menu.visible = false
	await _s(3)
	_ma("po pauze", true)
	print("KURZOR HOTOVO zle=%d" % zle)
	quit(1 if zle else 0)
## Dotyková plocha (Mac): štipnutie priblíži nákres zapájania, dva prsty ho posunú.
func _dotyk() -> void:
	h.ui.obr.otvor_zapojenie("panel")
	await _s(10)
	var kr = null
	for c in root.find_children("*", "Control", true, false):
		if c.get_script() and str(c.get_script().resource_path).ends_with("zapojenie_kresba.gd") and c.is_visible_in_tree():
			kr = c
	if kr == null:
		zle += 1
		print("KURZOR ZLE: nákres zapájania sa nenašiel")
		h.ui.obr.zavri()
		return
	var m := InputEventMagnifyGesture.new()
	m.position = kr.get_global_rect().get_center()
	m.factor = 1.6
	Input.parse_input_event(m)
	await _s(3)
	var zk: float = kr.zk
	var zo: Vector2 = kr.zo
	var p := InputEventPanGesture.new()
	p.position = m.position
	p.delta = Vector2(3, 3)
	Input.parse_input_event(p)
	await _s(3)
	if zk < 1.5 or kr.zo == zo:
		zle += 1
		print("KURZOR ZLE: dotyková plocha nepribližuje alebo neposúva (%.2f, %s → %s)" % [zk, zo, kr.zo])
	_ma("nákres po dotykovej ploche", false)
	h.ui.obr.zavri()
	await _s(3)
func Klavesy_rada() -> int:
	return int(load("res://skripty/klavesy.gd").mapa.get("rada", 0))
