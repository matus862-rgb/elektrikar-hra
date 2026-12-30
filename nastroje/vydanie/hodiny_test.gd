extends SceneTree
## Hodiny počítača spadnú o roky dozadu (vybitá batéria na doske): „Pokračovať“ musí stále ponúknuť to, na čom hráč robil naposledy.
var h
func cakaj(n: int) -> void:
	for i in n: await process_frame
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	await cakaj(400)
	var zle := 0
	for i in [3, 6, 4]:
		h.spusti(i, false)
		await cakaj(500)
		for j in 40:
			if h.ui._dlg_bezi: h.ui.dalej.emit()
			await cakaj(5)
		h._zapis_stav()
		var d = h.nacitaj_stav()
		print("HOD dom ", i + 1, " naposledy=", int(d["i"]) + 1 if d else null)
		if d == null or int(d["i"]) != i: zle += 1
		# toto uloženie akoby vzniklo, keď hodiny išli o desať rokov dopredu
		var c: String = h._subor_stavu(i, false)
		var s = JSON.parse_string(FileAccess.get_file_as_string(c)); s["cas"] = float(s["cas"]) + 3.2e8
		var f := FileAccess.open(c, FileAccess.WRITE); f.store_string(JSON.stringify(s)); f.close()
		h._cas_posledny = -1.0      # hra sa medzitým zavrela
	print("HOD HOTOVO zle=", zle)
	quit()
