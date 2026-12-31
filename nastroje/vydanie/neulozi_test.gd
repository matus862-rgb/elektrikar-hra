extends SceneTree
## Keď sa nedá zapisovať (plný disk, antivírus), hra to hráčovi povie, nespadne, skúša to ďalej a po uvoľnení sa sama uloží.
## S --plny_disk=priečinok namiesto prekážok zaplní naozajstný malý disk, na ktorom sú uložené hry.
var h
var zle := 0
func _over(co: String, ok: bool, viac := "") -> void:
	if not ok: zle += 1
	print("NEU ", "ok   " if ok else "ZLE  ", co, "" if ok else "  " + viac)
func _sn(n: int) -> void:
	for i in n:
		if h and h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
var disk := ""
func _prekaz(ano: bool) -> void:
	if disk != "":
		if ano:
			var f := FileAccess.open(disk + "/vypln", FileAccess.WRITE)
			for i in 4000: f.store_buffer(PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8]) )
			f.close()
			for i in 200:      # posledné voľné miesto
				var g := FileAccess.open(disk + "/v%d" % i, FileAccess.WRITE)
				if g == null: break
				g.store_buffer(PackedByteArray([1])); g.close()
				if FileAccess.get_file_as_bytes(disk + "/v%d" % i).is_empty(): break
		else:
			for f in DirAccess.get_files_at(disk):
				if f.begins_with("v"): DirAccess.remove_absolute(disk + "/" + f)
		return
	var c := ["user://nastavenia.cfg.novy", "user://postup.cfg.novy", "user://postup_zaloha.cfg.novy", h._postup_mimo() + ".novy", "user://rozohrane/3.json.novy"]
	for x in c:
		if ano: DirAccess.make_dir_recursive_absolute(x)
		else: DirAccess.remove_absolute(ProjectSettings.globalize_path(x) if x.begins_with("user://") else x)
func _hlasi(t: String) -> bool:
	return h.ui.oznam_panel.is_visible_in_tree() and h.ui.oznam_l.text.begins_with(t)
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plny_disk="): disk = a.get_slice("=", 1)
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 60: await process_frame
	h.zmen_jazyk("sk")
	h.spusti(3, false)
	while h._spustam or not h.v_kapitole: await _sn(1)
	await _sn(300)
	h.ui.menu.visible = false
	h.ui.hud.visible = true
	h.uloz()
	await _sn(10)
	var subor: String = h._subor_stavu(3, false)
	var dobre := FileAccess.get_file_as_string(subor)
	_over("bežne sa ukladá a nič nehlási", dobre != "" and not _hlasi("Hra sa ned"), str(dobre.length()))
	_prekaz(true)
	h.inv["wago"] = 7
	h.uloz()
	await _sn(10)
	_over("neuložený dom hra oznámi", _hlasi("Hra sa nedá uložiť"), h.ui.oznam_l.text)
	_over("staré uloženie ostalo celé", FileAccess.get_file_as_string(subor) == dobre)
	h.ui.skry_oznam()
	for i in 5:
		h.uloz()
		await _sn(10)
	_over("neotravuje pri každom úkone", not _hlasi("Hra sa nedá uložiť"))
	h.zapis_postup("hviezdy", {"0": 3})
	h.uloz_nastavenia()
	await _sn(5)
	_over("neuložený postup si hra pamätá", h._neulozene.has("postup") and h._neulozene.has("dom") and h._neulozene.has("nastavenia"), str(h._neulozene))
	_prekaz(false)
	var povedala := false
	for i in 900:
		await _sn(1)
		if _hlasi("Hra sa už znova ukladá"): povedala = true
	var st = JSON.parse_string(FileAccess.get_file_as_string(subor))
	_over("po uvoľnení sa sama uloží a povie to", povedala and h._neulozene.is_empty(), "%s %s" % [povedala, h._neulozene])
	_over("uložil sa aj dom", st is Dictionary and int(st["inv"].get("wago", 0)) == 7)
	var cf := ConfigFile.new()
	cf.load("user://postup.cfg")
	_over("uložil sa aj postup", int(cf.get_value("postup", "hviezdy", {}).get("0", 0)) == 3, str(cf.get_value("postup", "hviezdy", {})))
	print("NEU HOTOVO zle=", zle)
	quit()
