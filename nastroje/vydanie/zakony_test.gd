extends SceneTree
## Zákony hry pri náhodnom hraní (opica.sh, opica_spolu.sh): nič sa nestratí ani nezdvojí – ani vo dvojici a po výpadkoch
## internetu, hráč neopustí dom, v ruke je len to, čo naozaj má. --zakony_stopa vypíše každú zmenu batohu.
var h
var trva := {}
var hlasene := {}
var ma_byt := {}
var n := 0
var _spust := -1
var _px := ""
var _pred_ine := "[]"
var _zlom := 0
var _rozdiel := 0
var _ine0 := ""
var _dal := false
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	process_frame.connect(_krok)
func _plati(co: String, zle: bool, snimok: int, viac = "") -> void:
	if not zle:
		trva.erase(co)
		return
	trva[co] = int(trva.get(co, 0)) + 1
	if trva[co] == snimok:
		hlasene[co] = int(hlasene.get(co, 0)) + 1
		if hlasene[co] <= 5:
			print("ZAKON ", co, " [kap=%d por=%s hotovo=%s zamok=%s] %s" % [h.kap_i + 1, h.porucha, h.hotovo, h.zamok, viac])
func _oznam() -> String:
	return h.ui.oznam_l.text.left(60) if h.ui and h.ui.oznam_panel and h.ui.oznam_panel.visible else ""
func _krok() -> void:
	n += 1
	if h.argy.has("zakony_stopa") and h.siet:
		var sd = h.siet
		var tx := "kod=%s oz=%s ja=%s on=%s cak=%s nechaj=%s druhy=%d pokus=%d beh=%d c=%d p=%d cakam=%s sp=%d ded=%s kap=%s v_kap=%s zob=%s zem=%s" % [sd.kod, _oznam(), h.inv, sd.stav_druheho.get("inv"), sd._cakajuce.get("inv"), sd.nechaj, sd.druhy, sd._pokusy, sd._beh, sd._cislo, sd._prijate, sd._cakam_start, h._spusteni, h.v_dedine, h.kap_i + 1, h.v_kapitole, h.zobrate, h.na_zemi.size()]
		if tx != _px:
			_px = tx
			print("SPO %s %d %s" % [Time.get_time_string_from_system(), Time.get_ticks_msec(), tx])
	if n % 5 != 0 or h.ui == null or h.hrac == null:
		return
	if paused: return
	if h._spustam or h._nacitava or h.miestnost == null or not h.v_kapitole:
		trva.clear()
		return
	var u = h.ui
	_plati("vybraná vec nie je v batohu", h.sel != null and int(h.inv.get(h.sel, 0)) <= 0, 12, str(h.sel) + " " + str(h.inv))
	var hs: Array = h.hot.filter(func(x): return x != null)
	_plati("v rade je vec, ktorú nemá", hs.any(func(x): return int(h.inv.get(x, 0)) <= 0), 24, str(h.hot) + str(h.inv))
	var dvoj := false
	for x in hs:
		if hs.count(x) > 1: dvoj = true
	_plati("v rade je tá istá vec dvakrát", dvoj, 12, str(h.hot))
	_plati("záporný počet", h.inv.values().any(func(x): return int(x) < 0), 2, str(h.inv))
	_plati("neplatná vec na klikanie", h.klik.any(func(c): return not is_instance_valid(c["uzol"])), 24)
	var p: Vector3 = h.hrac.global_position
	_plati("hráč je mimo domu", str(h.k.get("env", "")) != "garden" and (absf(p.x) > 3.95 or absf(p.z) > 2.95) or p.y < -0.3 or p.y > 2.2, 6, str(p))
	_plati("životy mimo rozsahu", h.zivoty < 0 or h.zivoty > 3, 2, str(h.zivoty))
	var bez: Array = h.kable.keys().filter(func(x): return not is_instance_valid(h._kabel_uzly.get(x)))
	_plati("kábel bez obrazu", not bez.is_empty(), 60, str(bez))
	var nm: Array = h.namontovane.keys().filter(func(x): return not is_instance_valid(h.namontovane[x]))
	_plati("namontované bez obrazu", not nm.is_empty(), 60, str(nm))
	if not h.siet._cakajuce.is_empty():
		return      # kamarátovi vypadol internet, jeho veci čakajú, kým sa vráti
	if h.siet.obnovuje_sa():
		_zlom = Time.get_ticks_msec()
		return      # pripájam sa späť: čo má kamarát v batohu, má stále
	var s := {}
	if h.siet.zapnute():
		if h.siet.druhy < 2 or h.siet.stav_druheho.is_empty():
			_zlom = Time.get_ticks_msec()
			_rozdiel = 0
			return
		if Time.get_ticks_msec() - _zlom < 8000: return
		var si: Dictionary = h.siet.stav_druheho.get("inv", {})
		for t in si: s[t] = int(si[t])
	for t in h.inv:
		s[t] = int(s.get(t, 0)) + int(h.inv[t])
	if h._montuje != "": s[h._montuje] = int(s.get(h._montuje, 0)) + 1
	for c in h.klik:
		if c["druh"] == "predmet" and is_instance_valid(c["uzol"]):
			s[c["t"]] = int(s.get(c["t"], 0)) + 1
	for id in h.miestnost.kontajnery:
		var ko: Dictionary = h.miestnost.kontajnery[id]
		if not ko["otvoreny"] and ko["predmet"] and is_instance_valid(ko["predmet"]):
			var t = ko["predmet"].get_meta("info")["t"]
			s[t] = int(s.get(t, 0)) + 1
	for id in h.namontovane:
		for m in h.k["mounts"]:
			if m["id"] == id:
				s[m["acc"]] = int(s.get(m["acc"], 0)) + 1
	for m in h.mods:
		s[m["t"]] = int(s.get(m["t"], 0)) + 1
	var I2M: Dictionary = load("res://skripty/elektrina.gd").I2M
	var ma := {}
	for it in h.k["items"]:
		ma[it["t"]] = int(ma.get(it["t"], 0)) + 1
	for t in I2M:
		if s.has(I2M[t]): s[t] = int(s.get(t, 0)) + int(s[I2M[t]])
		s.erase(I2M[t])
	for d in h.k.get("din", []):
		for t in I2M:
			if I2M[t] == d["t"]: ma[t] = int(ma.get(t, 0)) + 1
	if not h.porucha.is_empty():
		# pri poruche je všetko namontované už od začiatku: platí, čo v dome bolo na začiatku
		var por := "%d/%s" % [h.kap_i, h.porucha.get("n")]
		if not ma_byt.has(por): ma_byt[por] = s.duplicate()
		ma = ma_byt[por]
	var ine := []
	for x in ma.keys() + s.keys():
		if x in ["wago", "tester", "main"] or not h.IT.has(x) or h.IT[x].get("cable", 0): continue
		if int(s.get(x, 0)) != int(ma.get(x, 0)) and not (x in ine):
			var t := "%s %d→%d" % [x, int(ma.get(x, 0)), int(s.get(x, 0))]
			if not (t in ine): ine.append(t)
	if h.siet.zapnute():
		if ine.is_empty() or str(ine) != _ine0 or _rozdiel == 0:
			_rozdiel = Time.get_ticks_msec() if not ine.is_empty() else 0
			_ine0 = str(ine)
			_dal = false
		elif Time.get_ticks_msec() - _rozdiel > 6000 and not _dal:
			_dal = true
			print("ZAKON vo dvojici sa stratilo alebo zdvojilo [kap=%d hostiteľ=%s hotovo=%s] %s ja=%s on=%s zem=%s" % [h.kap_i + 1, h.siet.som_hostitel, h.hotovo, _ine0, h.inv, h.siet.stav_druheho.get("inv"), h.klik.filter(func(c): return c["druh"] == "predmet").map(func(c): return c["t"])])
		return
	if h.argy.has("zakony_stopa") and str(ine) != _pred_ine:
		_pred_ine = str(ine)
		print("ZMENA spusteni=%d kap=%d %s montuje=%s inv=%s zobrate=%s zem=%s nam=%s klik=%s" % [h._spusteni, h.kap_i + 1, ine, h._montuje, h.inv, h.zobrate, h.na_zemi.values().map(func(q): return q["t"]), h.namontovane.keys(), h.klik.filter(func(c): return c["druh"] == "predmet").map(func(c): return c["t"])])
	if str(ine) != _ine0:      # keď zbiera jednu vec za druhou, vždy práve jedna letí do ruky – to nie je strata
		_ine0 = str(ine)
		trva.erase("stratilo alebo zdvojilo sa")
	_plati("stratilo alebo zdvojilo sa", not ine.is_empty(), 60, str(ine))
