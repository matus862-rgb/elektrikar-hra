extends SceneTree
## Hlásenie musí byť vidno v každom okne (zapájanie, meranie, karta ističov, mapa, batoh) a pri zapájaní nesmie zakryť
## svorky ani žily. Dve odložené hlásenia naraz sa ukážu po sebe, nie jedno cez druhé.
## Spustenie: godot --headless --fixed-fps 60 --path godot --script …/hlasenia_test.gd -- --bez_3d --mpserver=127.0.0.1:9
var h
var zle := 0


func _over(co: String, ok: bool, viac := "") -> void:
	if not ok: zle += 1
	print("HLASENIA ", "ok   " if ok else "ZLE  ", co, "" if ok else "  " + viac)


func _snimky(n: int) -> void:
	for i in n:
		if h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame


## Nepriehľadná plocha nad hlásením (priehľadný obal cez celú obrazovku neprekáža).
func _zakryva(c: Control, r: Rect2) -> String:
	if not c.visible or c.modulate.a < 0.3: return ""
	if c.get_global_rect().intersects(r):
		var st = c.get_theme_stylebox("panel") if c is PanelContainer or c is Panel else null
		if (c is ColorRect and c.color.a > 0.3) or c is TextureRect or c is SubViewportContainer or c is Button or (st is StyleBoxFlat and st.bg_color.a > 0.3): return str(c) + " "
	for d in c.get_children():
		if d is Control:
			var k := _zakryva(d, r)
			if k != "": return k
	return ""


func _vidno(co: String, v_liste: bool) -> void:
	h.ui.oznam("Najprv skúšačkou over, že obvod „Čerpadlo“ je bez napätia: zmeraj výstup ističa B16 na pozícii 6 proti N aj proti PE.", 5.0)
	await _snimky(4)
	var p: Control = h.ui.oznam_panel
	var r: Rect2 = p.get_global_rect()
	var plocha: Rect2 = h.ui.menu.get_viewport_rect()
	var nad := ""
	var koren: Node = p
	while koren.get_parent() != h.ui: koren = koren.get_parent()
	for i in range(koren.get_index() + 1, h.ui.get_child_count()):
		var c = h.ui.get_child(i)
		if c is Control and c != h.ui._clona: nad += _zakryva(c, r)
	_over(co + ": hlásenie vidno", p.is_visible_in_tree() and nad == "" and plocha.encloses(r), "nad ním: %s miesto=%s" % [nad, r])
	if v_liste:
		var kr: Control = null
		for c in h.ui.obr.find_children("*", "Control", true, false):
			if c.get_script() and str(c.get_script().resource_path).ends_with("_kresba.gd") and c.is_visible_in_tree(): kr = c
		_over(co + ": nezakrýva kresbu", kr != null and not kr.get_global_rect().intersects(r), "kresba=%s hlásenie=%s" % [kr.get_global_rect() if kr else "?", r])
	else:
		_over(co + ": je hore v strede", absf(r.get_center().x - plocha.get_center().x) < 3.0 and absf(r.position.y - 64.0) < 3.0, str(r))


func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	await _snimky(60)
	h.spusti(3, false)
	while h._spustam or not h.v_kapitole: await _snimky(1)
	h.ui.menu.visible = false
	h.ui.hud.visible = true
	await _snimky(500)
	await _vidno("v dome", false)
	h.ui.obr.otvor_panel()
	await _vidno("karta ističov", false)
	h.ui.obr.zavri()
	h.inv["tester"] = 1
	h.ui.obr.otvor_meranie()
	await _vidno("meranie", true)
	h.ui.obr.zavri()
	for d in ["panel"] + h.el.zariadenia().slice(0, 3):
		h.ui.obr.otvor_zapojenie(d)
		await _vidno("zapájanie " + d, true)
		h.ui.obr.porad.call()
		await _vidno("zapájanie s radou " + d, true)
		h.ui.obr.zavri()
	await _vidno("po zavretí okna", false)
	h.ui.ukaz_batoh()
	await _vidno("batoh", false)
	h.ui.zavri_batoh()
	# dve odložené hlásenia v tej istej chvíli: hráč uvidí obe
	h.ui.skry_oznam()
	h._oznam_neskor(0.2, "prvé", 1.0)
	h._oznam_neskor(0.2, func(): return "druhé", 1.0)
	var videne := {}
	for i in 240:
		await _snimky(1)
		if h.ui.oznam_panel.is_visible_in_tree(): videne[h.ui.oznam_l.text] = videne.get(h.ui.oznam_l.text, 0) + 1
	_over("dve odložené hlásenia vidno po sebe", videne.get("prvé", 0) > 50 and videne.get("druhé", 0) > 50, str(videne))
	# odložené hlásenie nepatrí do ďalšieho domu
	h._oznam_neskor(0.5, "zo starého domu", 1.0)
	h.spusti(1, false)
	while h._spustam or not h.v_kapitole: await _snimky(1)
	h.ui.menu.visible = false
	h.ui.hud.visible = true
	var stare := false
	for i in 200:
		await _snimky(1)
		if h.ui.oznam_l.text == "zo starého domu": stare = true
	_over("odložené hlásenie neprejde do ďalšieho domu", not stare)
	print("HLASENIA HOTOVO zle=", zle)
	quit()
