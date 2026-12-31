extends SceneTree
## Dvojica: ďalší dom sa dá vybrať všelijako (karta kapitoly, dvere v dedine, červené dvere s poruchou). Hostiteľ kamaráta
## vždy vezme so sebou a kamarátova práca sa k nemu dostane; hosť si sám nevyberá a z hry sa vie odpojiť. Spúšťa vyber_domu.sh.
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
	print("CES ", "ok  " if ok else "ZLE ", co, " ", viac)
## (bez úvodnej obrazovky „Spustiť hru“ je celé okno skryté, preto sa pozerá len po menu)
func _vidno(b: Control) -> bool:
	var u: Node = b
	while u != null and u != h.ui.menu:
		if not u.visible or u.is_queued_for_deletion(): return false
		u = u.get_parent()
	return h.ui.menu.visible
func _stlac(text: String) -> bool:
	var mam: Array = []
	for b in h.ui.menu.find_children("*", "BaseButton", true, false):
		var x: String = b.text if "text" in b else ""
		for l in b.find_children("*", "Label", true, false): x += "|" + l.text
		if x.contains(text) and _vidno(b):
			b.pressed.emit()
			return true
		mam.append(x + ("" if _vidno(b) else " (skryté)"))
	print("CES tlačidlo „", text, "“ tu nie je: ", mam, " menu=", h.ui.menu.visible)
	return false
func _v(k: int) -> bool:
	return await _kym(func(): return h.kap_i == k and h.v_kapitole and h.miestnost != null and not h._spustam and not h.v_dedine and not h.hotovo, 40000)
func _hotovo() -> void:
	await h._dokonci_po_chaose()
	Engine.time_scale = 1.0
	await _kym(func(): return h.ui.menu.visible, 30000)
	await _ms(4000)
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 200: await process_frame
	S = h.siet
	h.ui._menu_stred.visible = true      # (úvodná obrazovka „Spustiť hru“ je už za nimi)
	var kto := OS.get_cmdline_user_args()[0]
	if kto == "h": await _hostitel()
	else: await _host()
	print("CES HOTOVO ", kto, " zle=", zle)
	quit()
func _hostitel() -> void:
	S.zaloz(1, "TEST1")
	await _kym(func(): return S.druhy >= 2 and h.v_kapitole and h.miestnost != null and not h._spustam, 60000)
	await _ms(3000)
	await _hotovo()
	# 1) koniec → Menu → Pokračovať (dedina) → dvere domu
	_over("koniec → Menu", _stlac("Menu"))
	await _ms(1500)
	_over("Menu → Pokračovať vedie do dediny", _stlac("Dedina Lipovec"))
	_over("hostiteľ je v dedine", await _kym(func(): return h.v_dedine and not h._spustam and h.hrac and h.hrac.aktivny, 40000))
	await _ms(6000)
	h._vojdi(4)
	_over("hostiteľ v 5. dome", await _v(4))
	_over("kamarátova práca dorazila", await _kym(func(): return int(S.stav_druheho.get("inv", {}).get("box", 0)) == 1, 30000), S.stav_druheho.get("inv"))
	await _kym(func(): return FileAccess.file_exists(OS.get_environment("Z") + "1"), 60000)
	# 2) karta kapitoly z menu
	h.ui.ukaz_menu(h.kapitoly); await _ms(500)
	h.ui.ukaz_kapitoly(h.kapitoly); await _ms(500)
	_over("karta kapitoly", _stlac(h.JZ.t(h.kapitoly[3]["short"])))
	_over("hostiteľ v 4. dome", await _v(3))
	_over("kamarátova práca dorazila", await _kym(func(): return S.stav_druheho.get("inv", {}).size() >= 2, 30000), S.stav_druheho.get("inv"))
	_over("vidím kamaráta v dome", await _kym(func(): return S.avatar != null and is_instance_valid(S.avatar) and S.avatar.visible, 15000))
	FileAccess.open(OS.get_environment("Z") + "vidim", FileAccess.WRITE).store_string("x")
	await _kym(func(): return FileAccess.file_exists(OS.get_environment("Z") + "2"), 60000)
	await _ms(700)
	_over("kamarát v dedine nechodí po mojom dome", S.avatar == null or not is_instance_valid(S.avatar) or not S.avatar.visible)
	# 3) červené dvere: porucha pre dvoch
	h.ui.ukaz_menu(h.kapitoly); await _ms(500)
	h.ui.menu.visible = false
	h.spusti_dedinu(-1)
	await _kym(func(): return h.v_dedine and not h._spustam and h.hrac and h.hrac.aktivny, 40000)
	await _ms(1000)
	var p: int = h.miestnost.porucha_kap
	if p < 0:
		p = 2; h.miestnost.porucha_kap = 2
	h._vojdi(p)
	_over("hostiteľ v poruche", await _v(p) and not h.porucha.is_empty(), h.porucha.get("n"))
	await _kym(func(): return S.druhy < 2, 90000)
	_over("kamarát sa odpojil a hra ide ďalej", S.druhy < 2 and h.v_kapitole)
func _host() -> void:
	await _ms(2500)
	S.pripoj("TEST1")
	await _kym(func(): return S.druhy >= 2 and h.v_kapitole and h.miestnost != null and not h._spustam, 60000)
	_over("hosť vidí koniec", await _kym(func(): return h.hotovo and h.ui.menu.visible, 90000))
	await _ms(1500)
	# hosť si vyjde do dediny a skúsi dvere
	_stlac("Menu"); await _ms(700)
	h.ui.ukaz_kapitoly(h.kapitoly); await _ms(300)
	h.ui.oznam_l.text = ""
	_stlac(h.JZ.t(h.kapitoly[3]["short"])); await _ms(400)
	_over("hosť: karta kapitoly nič nespustí a menu ostane", h.ui.menu.visible and not h._spustam and h.ui.oznam_l.text.contains("spúšťa ten"), h.ui.oznam_l.text)
	h.ui.ukaz_menu(h.kapitoly); await _ms(300)
	_over("hosť: Pokračovať vedie do dediny", _stlac("Dedina Lipovec"))
	_over("hosť je v dedine", await _kym(func(): return h.v_dedine and not h._spustam and h.hrac and h.hrac.aktivny, 40000))
	h._vojdi(6)
	await _ms(300)
	_over("hosť si dom nevyberá", h.v_dedine and h.hrac.aktivny and h.ui.oznam_l.text.contains("spúšťa ten"), h.ui.oznam_l.text)
	_over("hosť ide za hostiteľom do 5. domu", await _v(4))
	await _ms(1500)
	await _zober("box")
	await _ms(1500)
	FileAccess.open(OS.get_environment("Z") + "1", FileAccess.WRITE).store_string("x")
	_over("hosť ide za hostiteľom do 4. domu", await _v(3))
	await _ms(1500)
	await _zober("")
	await _ms(1500)
	await _kym(func(): return FileAccess.file_exists(OS.get_environment("Z") + "vidim"), 30000)
	h.spusti_dedinu(-1)
	await _kym(func(): return h.v_dedine and not h._spustam and h.hrac and h.hrac.aktivny, 40000)
	await _ms(1500)
	FileAccess.open(OS.get_environment("Z") + "2", FileAccess.WRITE).store_string("x")
	_over("hosť ide za hostiteľom do poruchy", await _kym(func(): return not h.porucha.is_empty() and h.v_kapitole and not h._spustam, 60000), h.porucha.get("n"))
	await _ms(2000)
	h.ui.ukaz_menu(h.kapitoly); await _ms(300)
	h.ui.ukaz_online(h.kapitoly); await _ms(300)
	_over("hosť sa vie odpojiť", _stlac("Odpojiť sa") and S.kod == "" and not S.zapnute())
	await _ms(500)
	_over("po odpojení tlačidlo zmizne", not _stlac("Odpojiť sa"))
	await _ms(1500)
func _zober(t: String) -> void:
	for c in h.klik.duplicate():
		if c["druh"] == "predmet" and (c["t"] == t or t == "" and c["t"] != "tester" and not c["t"] in ["wago"]):
			await h._zober(c)
			return
