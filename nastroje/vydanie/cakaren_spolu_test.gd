extends SceneTree
## Dvojica: ďalšia kapitola a porucha vybraná v čakárni (Menu → Hra s kamarátom) vezme so sebou aj kamaráta. Spúšťa cakaren_spolu.sh.
var zle := 0
func _over(co: String, ok: bool, viac = "") -> void:
	if not ok: zle += 1
	print("LOB ", "ok  " if ok else "ZLE ", co, " ", viac)
var h
func _ms(ms: int) -> void:
	var c := Time.get_ticks_msec()
	while Time.get_ticks_msec() - c < ms:
		if h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
func _kym(f: Callable, ms: int) -> bool:
	var c := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - c < ms: await _ms(50)
	return f.call()
func _tl(t: String) -> bool:
	for b in h.ui.menu.find_children("*", "Button", true, false):
		var x: String = b.text
		for l in b.find_children("*", "Label", true, false): x += "|" + l.text
		if x.contains(t) and not b.is_queued_for_deletion() and b.visible: b.pressed.emit(); return true
	print("LOB niet tlačidla ", t); return false
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 200: await process_frame
	var kto := OS.get_cmdline_user_args()[0]
	var Z := OS.get_environment("Z")
	if kto == "h":
		h.ui._menu_stred.visible = true
		h.spusti(2, false)
		await _kym(func(): return h.v_kapitole and not h._spustam, 60000)
		await _ms(1500)
		h.ui.ukaz_pauzu(); await _ms(300)
		_tl("Hlavné menu"); await _ms(300)
		print("LOB po menu: v_kapitole=", h.v_kapitole, " miestnost=", h.miestnost != null, " kap=", h.kap_i)
		h.ui.ukaz_online(h.kapitoly); await _ms(300)
		_tl("5 · "); await _ms(1500)
		print("LOB kód ", h.siet.kod)
		FileAccess.open(Z + "kod", FileAccess.WRITE).store_string(h.siet.kod)
	else:
		h.ui._menu_stred.visible = true
		await _kym(func(): return FileAccess.file_exists(Z + "kod"), 60000)
		await _ms(500)
		h.siet.pripoj(FileAccess.get_file_as_string(Z + "kod"))
	_over(kto + ": spolu v 5. dome", await _kym(func(): return h.siet.druhy >= 2 and h.kap_i == 4 and h.v_kapitole and not h._spustam, 45000), h.kap_i)
	var kod: String = h.siet.kod
	await _ms(4000)
	if kto == "g":
		h.ui.ukaz_online(h.kapitoly); await _ms(300)
		h.ui.menu.visible = true
		_tl("2 · "); await _ms(600)
		_over("hosť si nevyberá a neodpojí sa", h.siet.druhy >= 2 and h.siet.kod == kod and h.ui.oznam_l.text.contains("spúšťa ten"), h.ui.oznam_l.text)
		h.ui.menu.visible = false
		FileAccess.open(Z + "g1", FileAccess.WRITE).store_string("x")
	else:
		await _kym(func(): return FileAccess.file_exists(Z + "g1"), 60000)
		h.ui.ukaz_pauzu(); await _ms(300)
		h.ui.ukaz_menu(h.kapitoly); await _ms(300)
		h.ui.ukaz_online(h.kapitoly); await _ms(300)
		_tl("7 · ")
	_over(kto + ": spolu v 7. dome", await _kym(func(): return h.siet.druhy >= 2 and h.kap_i == 6 and h.v_kapitole and not h._spustam, 60000) and h.siet.kod == kod, "%s %s→%s" % [h.kap_i, kod, h.siet.kod])
	await _ms(4000)
	FileAccess.open(Z + kto + "2", FileAccess.WRITE).store_string("x")
	await _kym(func(): return FileAccess.file_exists(Z + "g2") and FileAccess.file_exists(Z + "h2"), 60000)
	if kto == "h":
		h.ui.ukaz_pauzu(); await _ms(300)
		h.ui.ukaz_menu(h.kapitoly); await _ms(300)
		h.ui.ukaz_online(h.kapitoly); await _ms(300)
		_tl(h.JZ.t("Nočná porucha") + " · ")
	_over(kto + ": spolu v poruche", await _kym(func(): return h.siet.druhy >= 2 and not h.porucha.is_empty() and h.v_kapitole and not h._spustam, 60000) and h.siet.kod == kod, h.kap_i)
	await _ms(4000)
	print("LOB HOTOVO ", kto, " zle=", zle)
	quit()
