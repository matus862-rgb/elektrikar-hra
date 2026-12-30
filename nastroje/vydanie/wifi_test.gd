extends SceneTree
## Dvaja hráči, jednému zmizne Wi-Fi tak, že sa to server dozvie až neskôr (wifi.sh). Nakoniec musia byť zasa spolu a každý mať svoje veci.
var h
var kto := ""
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	_t()
func _ms(m: int) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < m: await process_frame
var _posl := ""
func _stav() -> void:
	var S = h.siet
	var t := "druhy=%d pripojene=%s kod=%s pokusy=%d kap=%s ja=%s on=%s oznam=%s" % [S.druhy, S.pripojene, S.kod, S._pokusy, h.kap_i + 1 if h.v_kapitole else 0, h.inv, S.stav_druheho.get("inv"), h.ui.oznam_l.text.left(70) if h.ui.oznam_panel.visible else ""]
	if t != _posl:
		_posl = t
		print("WIFI %6.1f %s %s" % [Time.get_ticks_msec() / 1000.0, kto, t])
## hosť počas výpadku odíde do menu a po ňom sa vráti kódom
func _odchod() -> void:
	var z := OS.get_environment("WIFI_ZNACKA")
	while not FileAccess.file_exists(z + "odid"): await _ms(100)
	h.siet.odpoj()
	while not FileAccess.file_exists(z + "vrat"): await _ms(100)
	h.siet.pripoj("TEST1")
func _t() -> void:
	await _ms(500)
	var a := OS.get_cmdline_user_args()
	kto = a[0]
	var S = h.siet
	process_frame.connect(func(): if h.ui: _stav())
	if kto == "h":
		S.zaloz(9, "TEST1")
		await h.spusti(9, false)
	else:
		await _ms(3000)
		S.pripoj("TEST1")
	while h.miestnost == null or h._spustam or not h.v_kapitole or S.druhy < 2: await process_frame
	await _ms(3000)
	for t in ([] if OS.has_environment("WIFI_NAVRAT") else ["stove", "socket"] if kto == "h" else ["ledp", "box"]):
		for c in h.klik.duplicate():
			if c["druh"] == "predmet" and c["t"] == t:
				await h._zober(c)
				break
	await _ms(1500)
	FileAccess.open(OS.get_environment("WIFI_ZNACKA") + kto + "_pripraveny", FileAccess.WRITE).store_string("1")
	if kto == "g":
		_odchod()
	var do_kedy := Time.get_unix_time_from_system() + 120.0
	while Time.get_unix_time_from_system() < do_kedy and not FileAccess.file_exists(OS.get_environment("WIFI_ZNACKA") + "koniec"): await _ms(200)
	var ja := {"h": ["stove", "socket", "tester"], "g": ["ledp", "box", "tester"]}
	var on: Dictionary = S.stav_druheho.get("inv", {})
	var zle := 0 if S.druhy >= 2 else 1
	for t in ja[kto]: zle += 0 if int(h.inv.get(t, 0)) == 1 else 1
	for t in ja["g" if kto == "h" else "h"]: zle += 0 if int(on.get(t, 0)) == 1 else 1
	if h.inv.size() != 3 or on.size() != 3 or not h.na_zemi.is_empty(): zle += 1
	print("WIFI VYSLEDOK %s zle=%d" % [kto, zle])
	await _ms(3000)      # druhý ešte dohodnocuje
	print("WIFI KONIEC %s druhy=%d ja=%s on=%s kod=%s" % [kto, S.druhy, h.inv, S.stav_druheho.get("inv"), S.kod])
	quit()
