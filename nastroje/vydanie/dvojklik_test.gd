extends SceneTree
## Dvojklik v menu nesmie trafiť tlačidlo na novej stránke; ovládač: Start a hneď A nesmie ukončiť hru. Spúšťa sa cez --script.
var h
var zle := 0
func cakaj(n: int) -> void:
	for i in n: await process_frame
func klik(p: Vector2, dvoj: bool) -> void:
	for dole in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = dole; e.double_click = dvoj and dole
		e.position = root.get_final_transform() * p; e.global_position = e.position
		Input.parse_input_event(e)
		await cakaj(1)
func najdi(t: String):
	for b in root.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree():
			var x: String = b.text
			for l in b.find_children("*", "Label", true, false): x += " " + l.text
			if x.contains(t): return b
	return null
func nadpis() -> String:
	for n in h.ui.menu.find_children("*", "Label", true, false):
		if n.is_visible_in_tree() and n.text != "": return n.text
	return ""
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	await cakaj(700)
	if h.ui._uvod: 
		await klik(najdi("SPUSTIŤ").get_global_rect().get_center(), false); await klik(najdi("SPUSTIŤ").get_global_rect().get_center() if najdi("SPUSTIŤ") else Vector2(300,790), true); await cakaj(120)
	print("DVK menu: ", nadpis(), " spustam=", h._spustam, " menu=", h.ui.menu.visible)
	# rýchle klikanie na tej istej stránke
	h.ui.ukaz_hrdinu(h.kapitoly, true); await cakaj(10)
	var zena: bool = true
	var m = najdi("Muž"); print("DVK muž=", m != null); if m == null: m = najdi("Späť"); await klik(m.get_global_rect().get_center(), false); var z = najdi("Žena"); await klik(z.get_global_rect().get_center(), true); await cakaj(3)
	print("DVK postava: stránka ostala ", nadpis())
	h.ui.ukaz_menu(h.kapitoly); await cakaj(5)
	var p: Vector2 = najdi("Kapitoly").get_global_rect().get_center()
	await klik(p, false); var po1 := nadpis(); await klik(p, true); await cakaj(5)
	print("DVK po dvojkliku na Kapitoly: ", po1, " → ", nadpis(), " spustam=", h._spustam, " menu=", h.ui.menu.visible)
	if nadpis() != "Kapitoly" or h._spustam: zle += 1
	await cakaj(30)
	await klik(p, false); await cakaj(5)
	if not h.v_kapitole and not h._spustam: zle += 1
	print("DVK obyčajný klik potom ide: spustam=", h._spustam, " kap=", h.kap_i)
	for i in 400:
		await process_frame
		if not h._spustam and i > 100: break
	# pauza → hlavné menu dvojklikom, potom ovládač Start a hneď A s myšou na Ukončiť hru
	h.ui.dialog_zavri(); h.zmaz_stavy(); h.ui.ukaz_menu(h.kapitoly)
	await h.spusti(0, false); await cakaj(60); h.ui.menu.visible = false; h.ui.hud.visible = true
	h.ui.ukaz_pauzu(); await cakaj(5)
	var q: Vector2 = najdi("Ukončiť hru").get_global_rect().get_center()
	h.ui.pokracuj(); await cakaj(10)
	var mm := InputEventMouseMotion.new(); mm.position = root.get_final_transform() * q; mm.global_position = mm.position; Input.parse_input_event(mm); await cakaj(3)
	h.ovladac._pouziva(true, 0); await cakaj(20)
	print("DVK v hre=", h.ui.v_hre())
	h.ovladac._stlac(JOY_BUTTON_START); await cakaj(1); h.ovladac._pusti(JOY_BUTTON_START); await cakaj(1)
	print("DVK pauza=", h.ui.menu.visible, " ", nadpis())
	h.ovladac._stlac(JOY_BUTTON_A); await cakaj(1); h.ovladac._pusti(JOY_BUTTON_A); await cakaj(10)
	if h.ui.menu.visible: zle += 1
	print("DVK HOTOVO zle=", zle, " (hra beží) menu=", h.ui.menu.visible, " kurzor=", h.ovladac._kurzor, " Ukončiť=", q)
	quit()
