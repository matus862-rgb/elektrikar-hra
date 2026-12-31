extends SceneTree
## Mŕtve tlačidlá: v každom menu a stave hry skutočným klikom myši stlačí každé tlačidlo a porovná, čo sa na obrazovke zmenilo.
## Tlačidlo, po ktorom sa nezmení nič (ani text, ani farba, ani okno, ani hlásenie), je chyba.
## Spustenie: godot --headless --fixed-fps 60 --path godot --script …/tlacidla_test.gd -- --mpserver=127.0.0.1:9 --stavy=menu|dom|dedina
var h
var mrtve := 0
var spolu := 0
var pod_mysou := ""
var _ciel: Control
var _subory := {}
var _nast := {}


func _snimky(n: int, dialog := true) -> void:
	for i in n:
		if dialog and h and h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame


func _pokoj() -> void:
	for i in 3000:
		if not h._spustam: break
		await _snimky(1)
	await _snimky(6)


func _uloz_subory() -> void:
	for f in DirAccess.get_files_at("user://"):
		if f.get_extension() in ["cfg", "json", "txt"]: _subory[f] = FileAccess.get_file_as_bytes("user://" + f)
	_nast = h.nastavenia.duplicate(true)


func _obnov_subory() -> void:
	for f in DirAccess.get_files_at("user://"):
		if f.get_extension() in ["cfg", "json", "txt"] and not _subory.has(f): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
	for f in _subory:
		var s := FileAccess.open("user://" + f, FileAccess.WRITE)
		s.store_buffer(_subory[f])
		s.close()
	h.nastavenia = _nast.duplicate(true)


func _farba(c: Control, n: String) -> String:
	var st = c.get_theme_stylebox(n) if c.has_theme_stylebox(n) else null
	return st.bg_color.to_html() + st.border_color.to_html() if st is StyleBoxFlat else ""


## Všetko viditeľné ako zoznam riadkov.
func _odtlacok() -> Dictionary:
	var r := {}
	var fronta: Array = [h.ui]
	while not fronta.is_empty():
		var n: Node = fronta.pop_back()
		if n is CanvasItem and (not n.visible or n.modulate.a < 0.05): continue
		if n is Control and n != h.ui.fps_l and n != h.ui.online_l:
			var s := ""
			if n is Label: s = "L " + n.text + " " + n.get_theme_color("font_color").to_html()
			elif n is LineEdit: s = "P %s %s" % [n.text, n.has_focus()]
			elif n is RichTextLabel: s = "R " + n.text
			elif n is BaseButton: s = "T %s %s %s %s" % [n.text if n is Button else "", n.disabled, n.button_pressed, _farba(n, "normal")]
			elif n is Range and not (n is ScrollBar): s = "H %s" % n.value
			elif n is Panel or n is PanelContainer: s = "K " + _farba(n, "panel")
			elif n is ColorRect: s = "F " + n.color.to_html()
			elif n is TextureRect: s = "O %s" % (n.texture.get_rid().get_id() if n.texture else 0)
			if s != "":
				var p: Vector2 = n.get_global_rect().position
				r["%s @%d,%d" % [s, roundi(p.x), roundi(p.y)]] = 1
		for d in n.get_children(): fronta.append(d)
	r["STAV %s %s %s %s mys=%d sel=%s lampa=%s" % [h.v_dedine, h.kap_i, h.v_kapitole, h._spustam, Input.mouse_mode, h.sel, h.hrac.lampa.visible if h.hrac and "lampa" in h.hrac and h.hrac.lampa else ""]] = 1
	return r


func _rozdiel(a: Dictionary, b: Dictionary) -> Array:
	var z := []
	for x in b:
		if not a.has(x): z.append("+" + x)
	for x in a:
		if not b.has(x): z.append("-" + x)
	return z


func _ovladace() -> Array:
	var r := []
	for b in h.ui.find_children("*", "BaseButton", true, false) + h.ui.find_children("*", "LineEdit", true, false) + h.ui.find_children("*", "Slider", true, false):
		if not b.is_visible_in_tree() or b.is_queued_for_deletion() or (b is BaseButton and b.disabled): continue
		if b.get_global_rect().size.x < 4: continue
		r.append(b)
	return r


func _meno(b: Control) -> String:
	var t := str(b.text) if b is Button or b is LineEdit else ""
	for l in b.find_children("*", "Label", true, false): t += "|" + l.text
	if t == "" and b.get_parent():
		for l in b.get_parent().find_children("*", "Label", false, false): t += "(" + l.text + ")"
	return b.get_class() + " „" + t.replace("\n", " ").left(80) + "“"


## Voľba, ktorá už platí (medzi susedmi je zvýraznená ako jediná).
func _vybrana(b: Control) -> bool:
	if not (b is Button) or b.get_parent() == null: return false
	if b.toggle_mode and b.button_pressed and not (b is CheckButton): return true
	var ja := _farba(b, "normal")
	var ini := 0
	for d in b.get_parent().get_children():
		if d == b or not (d is Button): continue
		if _farba(d, "normal") == ja: return false
		ini += 1
	return ini > 0


## Čo je pod myšou, ak to nie je to tlačidlo.
func _prekryva(b: Control) -> String:
	var c: Control = h.get_viewport().gui_get_hovered_control()
	if c == null: return "nič pod myšou"
	if c == b or b.is_ancestor_of(c): return ""
	for o in [h.ui.obr, h.ui.batoh_okno, h.ui._mapa_okno, h.ui.menu]:
		if o and o.visible and (o == c or o.is_ancestor_of(c)) and not o.is_ancestor_of(b): return "okno"      # displej pod otvoreným oknom
	return str(c.get_path()).right(70)


func _klik(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = h.get_viewport().get_final_transform() * p
	m.global_position = m.position
	Input.parse_input_event(m)
	await process_frame
	await process_frame
	pod_mysou = _prekryva(_ciel) if is_instance_valid(_ciel) else ""
	for dole in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = dole
		e.position = m.position
		e.global_position = m.position
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if dole else 0
		Input.parse_input_event(e)
		await process_frame
		await process_frame


func _stav(meno: String, priprav: Callable) -> void:
	var n := -1
	var i := 0
	var vynechane := 0
	var uz := 0
	var podokn := 0
	while n < 0 or i < n:
		if meno == "úvod" and i > 0: break
		_obnov_subory()
		await priprav.call()
		await _snimky(45 if meno.ends_with("online") else 12)
		h.ui.skry_oznam()
		var o := _ovladace()
		n = o.size()
		if i >= n:
			if n == 0: print("TLAC prázdny stav: ui=", h.ui.visible, " tlačidiel=", h.ui.find_children("*", "BaseButton", true, false).map(func(b): return [b.visible, b.is_visible_in_tree(), b.disabled, b.size]).slice(0, 4), " foto=", h.fotak.zapnuty if "zapnuty" in h.fotak else "?", " menu=", h.ui.menu.visible, " hud=", h.ui.hud.visible, " obr=", h.ui.obr.visible, " kap=", h.kap_i, " dedina=", h.v_dedine, " v_kapitole=", h.v_kapitole, " uvod=", h.ui._uvod)
			break
		var b: Control = o[i]
		i += 1
		var mb := _meno(b)
		if mb.contains("Ukončiť hru"):
			vynechane += 1
			continue
		var sc: Node = b.get_parent()
		while sc and not (sc is ScrollContainer): sc = sc.get_parent()
		if sc: sc.ensure_control_visible(b)
		await _snimky(4)
		var a0 := _odtlacok()
		await _snimky(20)
		var a1 := _odtlacok()
		var samo := {}      # čo sa mení aj bez kliknutia
		for x in _rozdiel(a0, a1): samo[x.substr(1).get_slice(" @", 0).left(12)] = 1
		var vybrana := _vybrana(b)
		var r := b.get_global_rect()
		var bod := r.get_center() if not (b is Slider) else r.position + r.size * Vector2(0.23, 0.5)
		spolu += 1
		_ciel = b
		var prazdne := mb.begins_with("Button „(") and b.find_children("*", "TextureRect", true, false).is_empty()      # prázdne políčko v rade
		await _klik(bod)
		var kym := pod_mysou
		await _snimky(3, false)
		var zmena := false
		for k in 12:
			var z := _rozdiel(a1, _odtlacok()).filter(func(x): return not samo.has(x.substr(1).get_slice(" @", 0).left(12)))
			if not z.is_empty():
				zmena = true
				break
			await _snimky(3, false)
		if kym == "okno":
			podokn += 1
		elif not zmena and (vybrana or prazdne):
			uz += 1
		elif not zmena:
			mrtve += 1
			print("TLAC MŔTVE  ", meno, ": ", mb, " miesto=", r, " nad ním=", kym)
		await _pokoj()
	print("TLAC stav ", meno, " prvkov=", n, " vynechané=", vynechane, " už vybrané alebo prázdne=", uz, " displej pod oknom=", podokn)


func _do_menu() -> void:
	if h.fotak.zapnuty: h.fotak.vypni()
	h.ui.zavri_okna()
	if h.ui.obr.visible: h.ui.obr.zavri()
	if h.siet and h.siet.kod != "": h.siet.odpoj()
	h.ui.ukaz_menu(h.kapitoly)


func _do_domu(k: int) -> void:
	if h.fotak.zapnuty: h.fotak.vypni()
	h.ui.zavri_okna()
	if h.ui.obr.visible: h.ui.obr.zavri()
	if h.siet and h.siet.kod != "": h.siet.odpoj()
	if not h.v_kapitole or h.kap_i != k or h.v_dedine or not h.porucha.is_empty():
		h.spusti(k, false)
		await _pokoj()
		await _snimky(420)
	h.ui.menu.visible = false
	h.ui.hud.visible = true
	h.hrac.aktivny = true
	h.inv["tester"] = 1
	h._rada_cas = 0
	h.ui.obnov()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _do_poruchy() -> void:
	if h.fotak.zapnuty: h.fotak.vypni()
	h.ui.zavri_okna()
	if h.ui.obr.visible: h.ui.obr.zavri()
	if h.porucha.is_empty() or not h.v_kapitole:
		h.spusti_poruchu(2, 1)
		await _pokoj()
		await _snimky(300)
	h.ui.menu.visible = false
	h.ui.hud.visible = true
	h.hrac.aktivny = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _do_dediny() -> void:
	if h.fotak.zapnuty: h.fotak.vypni()
	h.ui.zavri_okna()
	if not h.v_dedine:
		h.spusti_dedinu(-1)
		await _pokoj()
		await _snimky(120)
	h.ui.menu.visible = false
	h.ui.hud.visible = true
	h.hrac.aktivny = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	await _snimky(90)
	var chcem := "menu"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stavy="): chcem = a.get_slice("=", 1)
	_uloz_subory()
	var K = h.kapitoly
	if h.ui._uvod: await _stav("úvod", func(): await _snimky(2))
	await _snimky(120)
	_do_menu()
	await _snimky(60)
	if chcem == "menu":
		var s := {"menu": func(): h.ui.ukaz_menu(K), "kapitoly": func(): h.ui.ukaz_kapitoly(K), "novinky": func(): h.ui.ukaz_novinky(K), "pomoc": func(): h.ui.ukaz_pomoc(func(): h.ui.ukaz_menu(K)),
			"klávesy": func(): h.ui.ukaz_klavesy(), "nastavenia": func(): h.ui.ukaz_nastavenia(), "jazyk": func(): h.ui.ukaz_vyber_jazyka(), "online": func(): h.ui.ukaz_online(K),
			"nová hra": func(): h.ui.ukaz_hrdinu(K), "úprava postavy": func(): h.ui.ukaz_hrdinu(K, true)}
		for m in s:
			await _stav("menu/" + m, func():
				_do_menu()
				await _snimky(2)
				await s[m].call())
	elif chcem == "dom":
		var s := {"displej": func(): pass, "pauza": func(): h.ui.ukaz_pauzu(), "nastavenia": func():
				h.ui.ukaz_pauzu()
				h.ui.ukaz_nastavenia(true),
			"klávesy": func():
				h.ui.ukaz_pauzu()
				h.ui.ukaz_klavesy(true),
			"pomoc": func():
				h.ui.ukaz_pauzu()
				h.ui.ukaz_pomoc(func(): h.ui.ukaz_pauzu()),
			"karta ističov": func(): h.ui.obr.otvor_panel(), "karta bez skúšačky": func():
				h.inv.erase("tester")
				h.ui.obr.otvor_panel(),
			"meranie": func(): h.ui.obr.otvor_meranie(), "zapájanie": func(): h.ui.obr.otvor_zapojenie(h.el.zariadenia()[1]), "zapájanie rozvádzača": func(): h.ui.obr.otvor_zapojenie("panel"),
			"batoh": func(): h.ui.ukaz_batoh(), "batoh s vecami": func():
				for t in ["wago", "box", "sw", "light", "cable3", "sock", "b10", "b16"]:
					if h.IT.has(t): h.inv[t] = 2
				h.ui.obnov()
				h.ui.ukaz_batoh(),
			"úraz": func(): h.ui.ukaz_uraz(), "koniec": func(): h.ui.ukaz_koniec_kapitoly()}
		for m in s:
			await _stav("dom/" + m, func():
				await _do_domu(3)
				await s[m].call())
	elif chcem == "porucha":
		var s := {"displej": func(): pass, "pauza": func(): h.ui.ukaz_pauzu(), "opravené": func(): h.ui.ukaz_opravenu_poruchu(), "úraz": func(): h.ui.ukaz_uraz()}
		for m in s:
			await _stav("porucha/" + m, func():
				await _do_poruchy()
				await s[m].call())
	else:
		var s := {"displej": func(): pass, "pauza": func(): h.ui.ukaz_pauzu(), "mapa": func(): h.ui.prepni_mapu()}
		for m in s:
			await _stav("dedina/" + m, func():
				await _do_dediny()
				await s[m].call())
	print("TLAC HOTOVO stlačených=", spolu, " mŕtvych=", mrtve)
	quit()
