extends SceneTree
## Dvojica a výpadok dlhší než 30 s: komu vypadol, hrá ďalej, a druhému zatiaľ jeho veci ležia na zemi. Po návrate sa práca oboch spojí,
## nič sa nestratí ani nezdvojí a ďalšia práca sa prenáša. Spúšťa dlhy_vypadok.sh (prípad: cisto, pouzil, obaja, hostitel).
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
	print("DLH ", "ok  " if ok else "ZLE ", co, " ", viac)
func _doma() -> bool: return h.v_kapitole and h.miestnost != null and not h._spustam and not h.v_dedine
func _zober(t: String, zo_zeme := false) -> bool:
	await _kym(_doma, 20000)
	for id in h.miestnost.kontajnery:
		var ko = h.miestnost.kontajnery[id]
		if not ko["otvoreny"] and ko["predmet"] and is_instance_valid(ko["predmet"]) and ko["predmet"].get_meta("info")["t"] == t: await h._otvor(ko)
	for c in h.klik.duplicate():
		if c["druh"] == "predmet" and c["t"] == t and (not zo_zeme or c["uzol"].get_meta("info").has("zem")):
			await h._zober(c); return true
	return false
func _namontuj(t: String) -> bool:
	for c in h.klik.duplicate():
		if c["druh"] == "miesto" and c["m"]["acc"] == t:
			h.sel = t
			await h._montuj(c["m"]); return true
	return false
## koľko kusov každej veci je v dome (u mňa, u kamaráta, na zemi, v debnách, na stene) mínus koľko ich má byť
func _rozdiel() -> Dictionary:
	var s := {}
	var pridaj := func(t, n: int): s[t] = int(s.get(t, 0)) + n
	for t in h.inv: pridaj.call(t, int(h.inv[t]))
	for t in S.stav_druheho.get("inv", {}): pridaj.call(t, int(S.stav_druheho["inv"][t]))
	for c in h.klik:
		if c["druh"] == "predmet" and is_instance_valid(c["uzol"]): pridaj.call(c["t"], 1)
	for id in h.miestnost.kontajnery:
		var ko = h.miestnost.kontajnery[id]
		if not ko["otvoreny"] and ko["predmet"] and is_instance_valid(ko["predmet"]): pridaj.call(ko["predmet"].get_meta("info")["t"], 1)
	for m in h.k["mounts"]:
		if h.namontovane.has(m["id"]): pridaj.call(m["acc"], 1)
	for it in h.k["items"]: pridaj.call(it["t"], -1)
	for t in s.keys():
		if s[t] == 0 or t in ["tester", "wago"] or h.IT[t].get("cable", 0): s.erase(t)
	return s
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 200: await process_frame
	S = h.siet
	var a := OS.get_cmdline_user_args(); var kto := a[0]; var pripad := a[1].trim_prefix("x")
	var z := OS.get_environment("Z")
	var on := "h" if pripad == "hostitel" else "g"      # komu vypadne internet
	var znacka := func(t: String): FileAccess.open(z + t, FileAccess.WRITE).store_string("x")
	var je := func(t: String) -> bool: return FileAccess.file_exists(z + t)
	if kto == "h": S.zaloz(8, "TEST1")
	else:
		await _ms(2500); S.pripoj("TEST1")
	await _kym(func(): return S.druhy >= 2 and _doma(), 60000)
	await _ms(4000)
	if kto == on:
		await _zober("box"); await _zober("lamp")
		await _ms(2500); znacka.call("priprav_g")
	await _kym(func(): return je.call("priprav_g"), 40000)
	await _kym(func(): return je.call("vypadok"), 40000)
	if kto == on:
		await _ms(9000)
		_over("kto vypadol, vie o tom", S.obnovuje_sa())
		_over("a pracuje ďalej", await _namontuj("box") and await _zober("socket"), h.inv)
	elif pripad != "obaja":
		_over("kamarátove veci sú na zemi", await _kym(func(): return not h.na_zemi.is_empty(), 60000), h.na_zemi.size())
	if kto != on and pripad in ["pouzil", "hostitel"]:
		await _kym(func(): return not h.na_zemi.is_empty(), 60000)
		await _ms(1000)
		_over("druhý použil kamarátovu lampu", await _zober("lamp", true) and await _namontuj("lamp"), h.namontovane.keys())
	await _kym(func(): return je.call("navrat"), 120000)
	_over("sú znova spojení", await _kym(func(): return S.druhy >= 2, 60000))
	await _ms(9000)
	# ďalšia práca oboch sa musí prenášať
	await _zober("mcb10" if kto == on else "sw6")
	await _ms(9000)
	_over("kamarátova práca počas výpadku ostala (krabica na stene)", h.namontovane.keys().any(func(id): return h.k["mounts"].any(func(m): return m["id"] == id and m["acc"] == "box")), h.namontovane.keys())
	_over("zásuvku, ktorú vzal počas výpadku, má stále", int((h.inv if kto == on else S.stav_druheho.get("inv", {})).get("socket", 0)) == 1, [h.inv, S.stav_druheho.get("inv")])
	_over("nová práca sa prenáša", int((h.inv if kto == on else S.stav_druheho.get("inv", {})).get("mcb10", 0)) >= 1 and int((h.inv if kto != on else S.stav_druheho.get("inv", {})).get("sw6", 0)) >= 1)
	_over("nič sa nestratilo ani nezdvojilo", _rozdiel().is_empty(), _rozdiel())
	print("DLH STAV ", S.ZH.otlacok(S.ZH.plocho(h.stav_slovnik())))
	znacka.call("koniec_" + kto)
	await _kym(func(): return je.call("koniec_h") and je.call("koniec_g"), 30000)
	print("DLH HOTOVO ", kto, " zle=", zle)
	quit()
