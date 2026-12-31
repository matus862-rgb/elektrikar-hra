extends SceneTree
## Kamarát hru vypne a hostiteľ hrá v tom dome ďalej sám: rozrobená práca sa uloží (aj s vecami po kamarátovi) a dá sa
## dokončiť; vlastná, ďalej rozrobená kapitola sa pritom neprepíše. Spúšťa ostal_sam.sh (prípad: prazdne, vlastne, porucha).
var h
var S
var zle := 0
func _ms(ms: int) -> void:
	var c := Time.get_ticks_msec()
	while Time.get_ticks_msec() - c < ms:
		if h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
func _kym(f: Callable, ms: int) -> bool:
	var c := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - c < ms: await _ms(50)
	return f.call()
func _over(co: String, ok: bool, viac = "") -> void:
	if not ok: zle += 1
	print("OSS ", "ok  " if ok else "ZLE ", co, " ", viac)
func _doma() -> bool: return h.v_kapitole and h.miestnost != null and not h._spustam and not h.v_dedine
func _zober(t: String) -> void:
	for c in h.klik.duplicate():
		if c["druh"] == "predmet" and c["t"] == t:
			await h._zober(c); return
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 200: await process_frame
	S = h.siet
	h.ui._menu_stred.visible = true
	var a := OS.get_cmdline_user_args(); var pripad := a[1].trim_prefix("x"); var por := pripad == "porucha"
	if a[0] == "g":
		await _ms(12000 if pripad == "vlastne" else 2500)
		S.pripoj("TEST1")
		await _kym(func(): return S.druhy >= 2 and _doma(), 60000)
		await _ms(3000)
		if not por: await _zober("box")
		await _ms(1500)
		print("OSS hosť má ", h.inv)
		if por: S.odpoj()      # (inak sa hra len vypne)
		await _ms(300)
		print("OSS HOTOVO g zle=0"); quit(); return
	var subor: String = h._subor_stavu(4, por)
	var pred := ""
	if pripad == "vlastne":
		h.spusti(4, false); await _kym(_doma, 40000)
		for t in ["box", "lamp", "ledp", "socket", "c15", "c25", "c15o"]: await _zober(t)
		h._zapis_stav(); pred = FileAccess.get_file_as_string(subor)
		_over("vlastná práca je uložená", pred != "")
		h.ui.ukaz_menu(h.kapitoly); await _ms(500)
	S.zaloz(4, "TEST1", por)
	await _kym(func(): return S.druhy >= 2 and _doma(), 60000)
	var dom: int = h.kap_i
	subor = h._subor_stavu(dom, por)
	if not por: _over("vidím, čo má kamarát", await _kym(func(): return int(S.stav_druheho.get("inv", {}).get("box", 0)) == 1, 30000))
	_over("kamarát odišiel", await _kym(func(): return S.druhy < 2, 40000))
	_over("hneď sa nič neukladá", (FileAccess.get_file_as_string(subor) if FileAccess.file_exists(subor) else "") == pred)
	await _ms(36000)
	var je: String = FileAccess.get_file_as_string(subor) if FileAccess.file_exists(subor) else ""
	if pripad == "vlastne":
		_over("vlastná ďalej rozrobená kapitola ostala", je == pred)
	else:
		_over("rozrobená práca je uložená", je != "" and je != pred)
	if pripad == "vlastne":
		for t in ["lamp", "ledp", "socket", "c15", "c25", "c15o", "ip44", "wago", "rcd", "mcb16"]: await _zober(t)
		await _zober("box")
		h._zapis_stav()
		print("OSS po zozbieraní všetkého: prepísaná=", FileAccess.get_file_as_string(subor) != pred)
	# hru vypnem a zapnem: „Pokračovať“ a dokončiť
	S.odpoj()
	h.ui.ukaz_menu(h.kapitoly); await _ms(800)
	var st = h.nacitaj_stav()
	_over("Pokračovať ponúka tento dom", st != null and int(st["i"]) == dom and st.has("porucha") == por)
	h.pokracuj(dom, por); await _ms(500)
	_over("dom sa načítal", await _kym(func(): return _doma() and h.kap_i == dom, 40000))
	await _ms(1500)
	h.samo._skuska = true
	await h._dokonci_po_chaose()
	_over("dá sa dokončiť", h.hotovo)
	print("OSS HOTOVO h zle=", zle)
	quit()
