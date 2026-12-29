extends SceneTree
## Každé nastavenie sa po zmene uloží, načíta rovnaké a obrazovka ukazuje to, čo platí. Spúšťa sa cez --script.
var U
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	var h = root.get_child(-1)
	U = load("res://skripty/ulozene.gd")
	for i in 400: await process_frame
	h.ui.titul.visible = false
	await h.spusti(1, false)
	for i in 300: await process_frame
	var r := RandomNumberGenerator.new(); r.seed = 77
	var zle := 0
	for kolo in 60:
		h.ui.ukaz_nastavenia(kolo % 2 == 0)
		for f in 4: await process_frame
		var ovl := []
		for c in h.ui.menu.find_children("*", "Control", true, false):
			if c.is_queued_for_deletion() or not c.is_visible_in_tree(): continue
			if c is HSlider or c is CheckBox or c is CheckButton or c is OptionButton: ovl.append(c)
		# čo ukazuje obrazovka, musí sedieť s hodnotami
		for c in ovl:
			if c is HSlider and str(c.name).begins_with("Posuvnik_"):
				var kl := str(c.name).trim_prefix("Posuvnik_")
				if h.nastavenia.has(kl) and absf(c.value - float(h.nastavenia[kl])) > c.step * 0.51:
					zle += 1; print("NAS obrazovka %s ukazuje %s, je %s" % [kl, c.value, h.nastavenia[kl]])
		var c = ovl[r.randi() % ovl.size()]
		var co := ""
		if c is HSlider:
			c.value = snappedf(r.randf_range(c.min_value, c.max_value), c.step); co = "%s=%s" % [c.name, c.value]
		elif c is OptionButton:
			var i: int = r.randi() % c.item_count
			c.select(i); c.item_selected.emit(i); co = "%s volba %d" % [c.name, i]
		else:
			c.button_pressed = not c.button_pressed; co = "%s=%s" % [str(c.get("text")).left(30), c.button_pressed]
		for f in 150: await process_frame
		var cf := ConfigFile.new()
		var e := cf.load("user://nastavenia.cfg")
		for kl in h.nastavenia:
			var v = U.nastavenie(kl, cf.get_value("nastavenia", kl, "CHÝBA"), h.nastavenia[kl])
			var surova = cf.get_value("nastavenia", kl, "CHÝBA")
			if str(surova) != str(h.nastavenia[kl]) or str(v) != str(h.nastavenia[kl]):
				zle += 1; print("NAS po „%s“: %s v hre %s, v súbore %s, po načítaní %s" % [co, kl, h.nastavenia[kl], surova, v])
		h.ui.menu.visible = false
	# značka „novinky som už čítal“ sa musí aj načítať, inak by žltá bodka pri verzii svietila navždy
	h.ui.ukaz_novinky(h.kapitoly)
	for f in 100: await process_frame
	var druha = load("res://skripty/hra.gd").new()
	if not druha.nastavenia.has("videne_novinky"):
		zle += 1
		print("NAS prečítané novinky sa nenačítajú")
	druha.free()
	print("NAS HOTOVO zle=", zle)
	quit()
