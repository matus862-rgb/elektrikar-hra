extends RefCounted
## Skúška režimu fotenia (--foto_test): let nesmie vyjsť z domu ani cez steny, fotka sa uloží a po návrate je všetko ako predtým.
## --foto_test=obrazky,cesta: uloží aj snímky obrazovky so zoznamom.

var hra
var zle := 0


func _over(ok: bool, co: String) -> void:
	if not ok:
		zle += 1
		print("TEST FOTO zle: ", co)


func _klaves(k: int) -> void:
	for dole in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = dole
		Input.parse_input_event(e)
	await hra.get_tree().process_frame
	await hra.get_tree().process_frame


func _snimka(cesta: String, i: int) -> void:
	if cesta == "":
		return
	for x in 12:
		await hra.get_tree().process_frame
	await RenderingServer.frame_post_draw
	hra.get_viewport().get_texture().get_image().save_png("%s_%d.png" % [cesta, i])


func spusti(h, arg: String) -> void:
	hra = h
	RenderingServer.render_loop_enabled = true
	if arg.begins_with("ukazky,"):
		await _ukazky(arg.trim_prefix("ukazky,"))
		return
	var cesta := arg.trim_prefix("obrazky,") if arg.begins_with("obrazky,") else ""
	var strom: SceneTree = hra.get_tree()
	var F = hra.fotak
	var hr = hra.hrac
	for i in 10:
		await strom.process_frame
	_over(hra.ui.v_hre() and hr.aktivny, "hráč nie je v hre")
	var lampa: bool = hr.celovka.visible
	var poloha: Vector3 = hr.global_position
	await _klaves(KEY_P)
	_over(F.zapnuty and strom.paused, "kláves P nespustil fotenie")
	if not F.zapnuty:
		print("TEST FOTO HOTOVO zle=%d" % zle)
		return
	_over(hra.get_viewport().get_camera_3d() == F.kam, "nekreslí kamera fotoaparátu")
	_over(not hr.ruky.is_visible_in_tree() and not hra.ui.visible, "ruky alebo lišta ostali v zábere")
	await _snimka(cesta, 0)
	# let nahodilo 60 metrov: nikdy nie v stene, nábytku ani vonku
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var naj := Vector3.ZERO
	var zlych := 0
	for i in 240:
		var smer := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.5), rng.randf_range(-1, 1)).normalized()
		for j in 10:
			F._let(smer * 0.12)
		naj = naj.max((F.kam.global_position - poloha).abs())
		if not F.volne(F.kam.global_position):
			zlych += 1
	print("TEST FOTO let: najďalej %s, na zlom mieste %d" % [naj, zlych])
	_over(zlych == 0, "kamera skončila v stene")
	_over(naj.length() > 1.0, "kamera sa nepohla")
	if not hra.v_dedine and hra.kap_i >= 0 and str(hra.k.get("env", "")) != "garden":
		_over(absf(F.kam.global_position.x) < 4.0 and absf(F.kam.global_position.z) < 3.05 and F.kam.global_position.y < 3.0, "kamera vyletela z izby")
	F.kam.global_position = F._start
	# odlet od hráča a pohľad späť naňho
	var naz: Vector3 = Basis(Vector3.UP, hr.yaw) * Vector3(0, 0, -1)
	for j in 22:
		F._let(naz * 0.1)
	for j in 6:
		F._let(Vector3(0.0, -0.05, 0.0))
	await _klaves(KEY_C)
	_over(F._ja != null and is_instance_valid(F._ja), "vlastná postava sa neukázala")
	F.yaw = hr.yaw + PI
	F.pitch = -0.02
	F._natoc()
	await _snimka(cesta, 1)
	for i in F.VZHLADY.size():
		await _klaves(KEY_V)
		_over(F.vzhlad == (i + 1) % F.VZHLADY.size(), "vzhľad sa neprepol")
		if F.vzhlad == F.FILM:
			await _klaves(KEY_G)
			await _snimka(cesta, 2)
			await _klaves(KEY_G)
		elif F.vzhlad == 4:
			await _snimka(cesta, 3)
	if arg == "" or cesta.ends_with("_p"):
		for i in range(2, F.POSTOJE.size()):
			await _klaves(KEY_C)
			_over(F.ja == i, "postoj sa neprepol")
			for x in 25:
				await strom.process_frame
			await _snimka(cesta, 10 + i)
		await _klaves(KEY_C)
		_over(F.ja == 0 and F._ja == null and hr.celovka.visible == F._svieti_foto, "postava nezmizla")
		await _klaves(KEY_C)
	await _klaves(KEY_B)
	_over(F.rozostrenie == (1 if F._vie_rozostrit() else 0), "rozostrenie sa neprepnulo")
	if F._vie_rozostrit():
		F._urob("ostrost")
		var d: float = F._zaostrene
		F.pitch = -1.2
		F._natoc()
		for i in 12:
			await strom.process_frame
		_over(F.zamok_ostrosti and is_equal_approx(F._zaostrene, d), "ostrosť sa nezamkla")
		F._urob("ostrost")
		F.pitch = -0.02
		F._natoc()
	await _klaves(KEY_M)
	await _klaves(KEY_M)
	_over(is_equal_approx(F.jas, 0.5), "jas sa nezmenil")
	await _klaves(KEY_L)
	_over(not F._svieti_foto == lampa, "čelovka sa neprepla")
	await _klaves(KEY_L)
	await _klaves(KEY_F)
	_over(F.blesk and F._svetlo.visible, "blesk sa nezapol")
	for q in [KEY_H, KEY_H]:
		await _klaves(q)
	# dve fotky, druhá filmová
	for film in [false, true]:
		F.vzhlad = F.FILM if film else 0
		F._obnov()
		if DisplayServer.get_name() == "headless":
			break
		await _klaves(KEY_ENTER)
		var t0 := Time.get_ticks_msec()
		while (F._foti or F._uklada >= 0) and Time.get_ticks_msec() - t0 < 20000:
			await strom.process_frame
		var im: Image = Image.load_from_file(F.posledna) if F.posledna != "" else null
		_over(im != null and not im.is_empty(), "fotka sa neuložila: " + F.posledna)
		if im:
			print("TEST FOTO uložené %s %s" % [F.posledna, im.get_size()])
			var okno: Vector2i = hra.get_window().size
			_over(im.get_width() == okno.x and (im.get_height() < okno.y) == film, "fotka má zlú veľkosť")
		if film:
			await strom.create_timer(0.7).timeout
			await _snimka(cesta, 4)
	await _klaves(KEY_ESCAPE)
	_over(not F.zapnuty and not strom.paused, "Esc fotenie neukončil")
	_over(hra.get_viewport().get_camera_3d() == hr.kamera and hr.ruky.visible and hra.ui.visible, "po návrate chýbajú ruky, lišta alebo kamera")
	_over(hr.celovka.visible == lampa, "čelovka ostala inak")
	_over(hr.global_position.distance_to(poloha) < 0.05 and hr.aktivny, "hráč nestojí tam, kde bol")
	_over(hra.miestnost.find_child("JaNaFotke", true, false) == null or hra.miestnost.find_child("JaNaFotke", true, false).is_queued_for_deletion(), "postava ostala v izbe")
	await _snimka(cesta, 5)
	# z pauzy
	hra.ui.ukaz_pauzu()
	var stlacil := false
	for b in hra.ui.menu.find_children("*", "Button", true, false):
		for l in b.find_children("*", "Label", true, false):
			if l.text == preload("res://skripty/jazyk.gd").t("Fotiť"):
				b.pressed.emit()
				stlacil = true
	await strom.process_frame
	_over(stlacil and F.zapnuty, "tlačidlo v pauze fotenie nespustilo")
	F.vypni()
	# herný ovládač: zoznam sa prepne na jeho tlačidlá a tlačidlá robia to isté
	var O = hra.get_node_or_null("Ovladac")
	if O:
		F.zapni()
		Klavesy.ovladac = true
		await strom.process_frame
		await strom.process_frame
		_over(F._ovl and not F._riadky.has("mriezka"), "zoznam neukazuje tlačidlá ovládača")
		await _snimka(cesta, 6)
		O._stlac(JOY_BUTTON_X)
		O._stlac(JOY_BUTTON_DPAD_UP)
		O._stlac(JOY_BUTTON_LEFT_STICK)
		_over(F.vzhlad == 1 and F.jas > 0.0 and F.ja == 1, "tlačidlá ovládača nefungujú")
		F.packa_l = Vector2(0, -1)
		var od: Vector3 = F.kam.global_position
		for i in 20:
			F._process(0.05)
		_over(F.kam.global_position.distance_to(od) > 0.3, "páčka kamerou nehýbe")
		F.packa_l = Vector2.ZERO
		O._stlac(JOY_BUTTON_B)
		_over(not F.zapnuty, "B fotenie neukončilo")
		Klavesy.ovladac = false
	# vo dvojici sa svet nezastaví
	var sk: bool = hra.siet.skuska
	hra.siet.skuska = true
	if hra.siet.zapnute():
		F.zapni()
		for i in 30:
			await strom.process_frame
		_over(F.zapnuty and not strom.paused and not hr.ruky.visible and hra.get_viewport().get_camera_3d() == F.kam, "vo dvojici fotenie nejde")
		await _klaves(KEY_ESCAPE)
		_over(not F.zapnuty and hra.ui.v_hre(), "vo dvojici Esc neukončil len fotenie")
	else:
		print("TEST FOTO dvojica sa neskúšala")
	hra.siet.skuska = sk
	print("TEST FOTO HOTOVO zle=%d" % zle)


## --foto_test=ukazky,cesta: fotky zo skutočného režimu fotenia pre správu k novej verzii.
func _ukazky(cesta: String) -> void:
	var F = hra.fotak
	var hr = hra.hrac
	var strom: SceneTree = hra.get_tree()
	for i in 10:
		await strom.process_frame
	# [hráč x, z, yaw, kamera x, y, z, yaw, sklon, priblíženie, postoj, vzhľad, rozostrenie, blesk, zoznam]
	var zabery := [
		[-12.0, 1.0, PI * 0.5, -14.0, 1.55, 0.35, -PI * 0.5 + 0.18, 0.05, 50.0, 2, 0, 2, true, false],
		[0.0, 0.0, 0.0, 2.0, 13.0, 2.0, -0.12, -0.30, 62.0, 0, 5, 0, false, false],
		[14.0, -9.0, PI, 12.6, 1.5, -6.6, 0.25, 0.10, 52.0, 4, 1, 1, true, true],
	] if hra.v_dedine else [
		[0.6, 1.4, 0.0, 0.0, 1.55, -0.9, PI + 0.2, -0.03, 55.0, 2, 0, 1, true, false],
	]
	for i in zabery.size():
		var z: Array = zabery[i]
		hr.umiestni(Vector3(z[0], 0, z[1]), z[2])
		for x in 6:
			await strom.process_frame
		F.zapni()
		F.kam.global_position = Vector3(z[3], z[4], z[5])
		F.yaw = z[6]
		F.pitch = z[7]
		F.fov = z[8]
		F.kam.fov = z[8]
		F._natoc()
		F.vzhlad = z[10]
		F.rozostrenie = z[11]
		if z[9] > 0:
			F.ja = z[9]
			F._postav_ma()
		if z[12]:
			F._urob("blesk")
		F._panel.visible = z[13]
		F._obnov()
		for x in 40:
			await strom.process_frame
		await _snimka(cesta, i)
		F.vypni()
	print("TEST FOTO HOTOVO zle=0")
