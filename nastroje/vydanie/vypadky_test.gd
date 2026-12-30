extends SceneTree
## Hosť aj hostiteľ majú veci v batohu a internet im striedavo vypadáva (45 s). Nič sa nesmie stratiť ani zdvojiť.
## vypadky.sh od do; dvaja: h|g semienko najviac_ms
var h
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	_t()
func _ms(m: int) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < m: await process_frame
func _t() -> void:
	await _ms(500)
	var a := OS.get_cmdline_user_args()
	var S = h.siet
	var r := RandomNumberGenerator.new()
	r.seed = int(a[1]) * 7 + (1 if a[0] == "h" else 2)
	if a[0] == "h":
		S.zaloz(9, "TEST1")
		await h.spusti(9, false)
	else:
		await _ms(4000)
		S.pripoj("TEST1")
	while h.miestnost == null or h._spustam or not h.v_kapitole or S.druhy < 2: await process_frame
	await _ms(2500)
	var moje: Array = ["stove", "socket", "c25"] if a[0] == "h" else ["ledp", "box", "c15", "socket"]
	for t in moje:
		for c in h.klik.duplicate():
			if c["druh"] == "predmet" and c["t"] == t:
				await h._zober(c)
				break
	await _ms(1500)
	print("VYP %s na začiatku: ja=%s on=%s" % [a[0], h.inv, S.stav_druheho.get("inv")])
	var kon := Time.get_ticks_msec() + 45000
	while Time.get_ticks_msec() < kon:
		await _ms(r.randi_range(200, int(a[2])))
		if S.ws and not h._spustam:
			print("VYP %d %s vypadol internet" % [Time.get_ticks_msec(), a[0]])
			S.ws.close()
	await _ms(9000)
	var chcem := {"tester": 1}
	for t in moje: chcem[t] = 1
	var on: Dictionary = {"tester": 1}
	for t in (["ledp", "box", "c15", "socket"] if a[0] == "h" else ["stove", "socket", "c25"]): on[t] = 1
	var je_on: Dictionary = S.stav_druheho.get("inv", {}) if not S.stav_druheho.is_empty() else S._cakajuce.get("inv", {})
	var zle := 0
	for t in chcem.keys() + h.inv.keys():
		if int(h.inv.get(t, 0)) != int(chcem.get(t, 0)): zle += 1
	for t in on.keys() + je_on.keys():
		if int(je_on.get(t, 0)) != int(on.get(t, 0)): zle += 1
	if not h.na_zemi.is_empty() or h.zobrate.size() != 7: zle += 1
	print("VYP %s HOTOVO zle=%d" % [a[0], zle])
	print("VYP %s na konci: ja=%s on=%s cak=%s zem=%s druhy=%d zob=%s" % [a[0], h.inv, S.stav_druheho.get("inv"), S._cakajuce, h.na_zemi.values().map(func(q): return q["t"]), S.druhy, h.zobrate])
	quit()
