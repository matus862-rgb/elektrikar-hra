extends SceneTree
## Okno „Schéma zapojenia“: Esc zavrie najprv schému, až potom zapájanie; po zavretí zapájania (Esc, rana prúdom, ďalší dom,
## odchod do pauzy) stará schéma nesmie prekryť ďalšiu obrazovku.
var h
var zle := 0
func _over(co: String, ok: bool, viac := "") -> void:
	if not ok: zle += 1
	print("SCH ", "ok   " if ok else "ZLE  ", co, "" if ok else "  " + viac)
func _sn(n: int) -> void:
	for i in n:
		if h and h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
func _kl(k: int) -> void:
	for dole in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k as Key
		e.physical_keycode = k as Key
		e.pressed = dole
		Input.parse_input_event(e)
		await _sn(3)
## okná schémy, ktoré vidno
func _schem() -> int:
	return h.ui.obr.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and not l.is_queued_for_deletion() and str(l.text).contains("Schéma zapojenia – ")).size()
func _otvor(id: String) -> void:
	h.ui.obr.otvor_zapojenie(id)
	await _sn(4)
	for b in h.ui.obr.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and str(b.text).contains("Schéma zapojenia"): b.pressed.emit()
	await _sn(6)
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 60: await process_frame
	h.spusti(1, false)
	while h._spustam or not h.v_kapitole: await _sn(1)
	await _sn(300)
	h.ui.menu.visible = false
	h.ui.hud.visible = true
	h.hrac.aktivny = true
	for w in h.k["wires"]: h.kable[w[0] + "|" + w[1]] = PackedVector3Array([Vector3(0, 1, 0), Vector3(1, 1, 0)])
	h.hlavny = false
	h.okP = true
	var id: String = h.el.zariadenia().filter(func(x): return x != "panel")[0]
	await _otvor(id)
	_over("schéma sa otvorí", _schem() == 1, str(_schem()))
	await _kl(KEY_ESCAPE)
	_over("Esc zavrie len schému", _schem() == 0 and h.ui.obr.visible, "schém=%d zapájanie=%s" % [_schem(), h.ui.obr.visible])
	await _kl(KEY_ESCAPE)
	_over("druhé Esc zavrie zapájanie", not h.ui.obr.visible)
	await _otvor(id)
	h.ui.obr.zavri()
	await _sn(5)
	h.ui.obr.otvor_panel()
	await _sn(5)
	_over("po zavretí zapájania neprekryje kartu rozvádzača", _schem() == 0, str(_schem()))
	h.ui.obr.zavri()
	await _otvor(id)
	h.ui.ukaz_pauzu()
	await _sn(5)
	h.ui.menu.visible = false
	h.ui.obr.otvor_meranie()
	await _sn(5)
	_over("po pauze neprekryje meranie", _schem() == 0, str(_schem()))
	h.ui.obr.zavri()
	await _otvor(id)
	h.spusti(2, false)
	while h._spustam or not h.v_kapitole: await _sn(1)
	h.ui.menu.visible = false
	h.ui.obr.otvor_panel()
	await _sn(5)
	_over("v ďalšom dome neprekryje rozvádzač", _schem() == 0, str(_schem()))
	print("SCH HOTOVO zle=", zle)
	quit()
