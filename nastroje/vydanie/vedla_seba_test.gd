extends SceneTree
## Dvojica na začiatku domu stojí vedľa seba, nie v sebe, a vidí sa; keď sa postavy prekryjú, kamarátova sa skryje a po rozídení
## (nie po jeho odchode) sa zas ukáže. Spúšťa vedla_seba.sh; h = hostiteľ, g = hosť.
var h
var zle := 0
var Z := OS.get_environment("Z")
func _over(co: String, ok: bool, viac = "") -> void:
	if not ok: zle += 1
	print("VED ", "ok  " if ok else "ZLE ", co, " ", viac if not ok else "")
func _ms(ms: int) -> void:
	var c := Time.get_ticks_msec()
	while Time.get_ticks_msec() - c < ms:
		if h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
func _kym(f: Callable, ms: int) -> bool:
	var c := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - c < ms: await _ms(50)
	return f.call()
func _odlozene(co: String) -> void: FileAccess.open(Z + co, FileAccess.WRITE).store_string("x")
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 200: await process_frame
	var kto := OS.get_cmdline_user_args()[0]
	var S = h.siet
	if kto == "h":
		S.zaloz(0)
		await _kym(func(): return S.pripojene, 10000)
		FileAccess.open(Z + "kod", FileAccess.WRITE).store_string(S.kod)
	else:
		await _kym(func(): return FileAccess.file_exists(Z + "kod"), 60000)
		await _ms(300)
		S.pripoj(FileAccess.get_file_as_string(Z + "kod"))
	await _kym(func(): return S.druhy >= 2, 30000)
	for i in 17:
		if i > 0 and kto == "h": h.spusti_spolocne(i, false)
		var tu := await _kym(func(): return h.kap_i == i and h.v_kapitole and not h._spustam and S.druhy >= 2, 60000)
		_odlozene("%s%d" % [kto, i])
		await _kym(func(): return FileAccess.file_exists(Z + "h%d" % i) and FileAccess.file_exists(Z + "g%d" % i), 60000)
		await _kym(func(): return S.avatar != null and is_instance_valid(S.avatar), 5000)
		await _ms(900)
		var d := 9.0
		if S.avatar and is_instance_valid(S.avatar): d = Vector2(S.avatar.position.x - h.hrac.global_position.x, S.avatar.position.z - h.hrac.global_position.z).length()
		_over("%s dom %d: stojíme vedľa seba a vidíme sa" % [kto, i + 1], tu and d > 0.55 and d < 1.6 and S.avatar.visible, "%s d=%.2f vidno=%s" % [tu, d, S.avatar.visible if S.avatar else null])
		_odlozene("%s%dx" % [kto, i])
		await _kym(func(): return FileAccess.file_exists(Z + "h%dx" % i) and FileAccess.file_exists(Z + "g%dx" % i), 60000)
	if kto == "g":
		h.hrac.aktivny = true
		h.hrac.umiestni(Vector3(S.avatar.position.x, 0, S.avatar.position.z), 0.0)
		_over("prekryté postavy: kamarát sa skryje", await _kym(func(): return not S.avatar.visible, 3000))
		h.hrac.umiestni(Vector3(S.avatar.position.x + 0.8, 0, S.avatar.position.z), 0.0)
		_over("po rozídení ho zas vidno", await _kym(func(): return S.avatar.visible, 3000))
		h.hrac.umiestni(Vector3(S.avatar.position.x, 0, S.avatar.position.z), 0.0)
		await _kym(func(): return not S.avatar.visible, 3000)
		_odlozene("odid")
		await _kym(func(): return S.druhy < 2, 40000)
		await _ms(500)
		h.hrac.umiestni(h.hrac.global_position + Vector3(0.9, 0, 0), 0.0)
		await _ms(600)
		_over("po odchode kamaráta neostane jeho duch", S.avatar == null or not is_instance_valid(S.avatar) or not S.avatar.visible)
	else:
		await _kym(func(): return FileAccess.file_exists(Z + "odid"), 60000)
	print("VED HOTOVO ", kto, " zle=", zle)
	quit()
