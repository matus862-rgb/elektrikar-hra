extends SceneTree
## Kláves E na každej veci: v každom dome a v každom štádiu práce, s každou vecou v ruke. Zapíše, čo sľuboval nápis pod
## krížikom a čo sa naozaj stalo. Chyba = nápis sľubuje „E – …“ a po stlačení sa nič viditeľné nestane.
## Spustenie: godot --headless --fixed-fps 60 --path godot --script …/klaves_e_test.gd -- --mpserver=127.0.0.1:9 --domy=1,2,3 [--vypis]
var h
var mrtve := {}
var tab := {}
var spolu := 0


func _sn(n: int) -> void:
	for i in n:
		if h and h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame


func _stav() -> Dictionary:
	var k := {}
	for id in h.miestnost.kontajnery if "kontajnery" in h.miestnost else {}: k[id] = h.miestnost.kontajnery[id]["otvoreny"]
	return {"veci": str(h.inv), "metre": str(h.metre), "montáž": str(h.namontovane.keys()), "káble": str(h.kable.keys()), "ťahá": str(h.caka), "skrinky": str(k), "okno": "%s %s" % [h.ui.obr.visible, h.ui.obr.druh],
		"batoh": h.ui.batoh_okno != null and h.ui.batoh_okno.visible, "menu": h.ui.menu.visible, "vypínače": str(h.vyp), "hlavný": h.hlavny, "miesto": "%s %s %s" % [h.kap_i, h.v_dedine, h._spustam],
		"hlásenie": h.ui.oznam_l.text if h.ui.oznam_panel.is_visible_in_tree() else "", "rozhovor": h.ui._dlg_bezi, "tv": h.tv, "porucha": str(h.porucha.get("stav", ""))}


func _zavri() -> void:
	if h.ui.obr.visible: h.ui.obr.zavri()
	if h.ui.batoh_okno and h.ui.batoh_okno.visible: h.ui.zavri_batoh()
	h.ui.menu.visible = false
	h.ui.hud.visible = true
	h.zivoty = 3


func _norm(t: String) -> String:
	for m in h.k.get("mounts", []):
		if m.has("n"): t = t.replace(str(m["n"]), "‹prístroj›")
	for x in h.IT:
		t = t.replace(str(h.IT[x]["n"]), "‹vec›").replace(str(h.IT[x]["s"]), "‹vec›")
	return RegEx.create_from_string("[0-9]+([,.][0-9]+)?").sub(t, "#", true).replace("\n", " ").left(130)


func _stlac(c: Dictionary, drzim, faza: String) -> void:
	if not c in h.klik or not is_instance_valid(c.get("uzol")): return
	if not c["uzol"].is_visible_in_tree(): return
	for i in 200:
		if not h.zamok and not h._spustam: break
		await _sn(1)
	_zavri()
	h.ui.skry_oznam()
	h._cakajuce.clear()
	h.sel = drzim
	h.ciel = c
	var sub: String = h._text_vyzvy()
	var a := _stav()
	spolu += 1
	h.pouzi()
	var zmena: Array = []
	for i in 110:
		if h._dlg if "_dlg" in h else false: pass
		await process_frame
		if h._spustam or not is_instance_valid(h.miestnost):
			zmena = ["miesto"]
			break
		var b := _stav()
		zmena = a.keys().filter(func(x): return a[x] != b[x])
		if not zmena.is_empty(): break
	var co := ",".join(zmena)
	var hl: String = h.ui.oznam_l.text if "hlásenie" in zmena else ""
	var kl := "%s | %s | drží %s | %s | %s" % [c["druh"], _norm(sub), "nič" if drzim == null else ("kábel" if h.je_kabel(drzim) else ("skúšačku" if drzim == "tester" else "vec")), co if co != "" else "NIČ", _norm(hl)]
	tab[kl] = tab.get(kl, 0) + 1
	if zmena.is_empty() and sub != "":      # otvorená skrinka nič nesľubuje
		var m := "dom %d %s: %s %s [%s] drží %s" % [h.kap_i + 1, faza, c["druh"], str(c.get("id", c.get("t", ""))), sub, drzim]
		mrtve[m] = 1
	await _sn(4)
	_zavri()
	if h.caka != null and h.caka == str(c.get("id", "")):
		h.ciel = c
		h.pouzi()      # druhé stlačenie ťahanie zruší
		await _sn(2)


func _vsetky(faza: String, len_druh := "") -> void:
	var drz: Array = [null]
	for t in h.inv:
		if h.IT.has(t): drz.append(t)
	var videne := {}
	for c in h.klik.duplicate():
		if not is_instance_valid(c.get("uzol")) or (len_druh != "" and c["druh"] != len_druh) or c["druh"] in ["vychod", "dom"]: continue
		for d in drz:
			# rovnaký druh prístroja a rovnaká vec v ruke stačí raz
			var co: String = str(h.el.pristroj(c["id"])) if c["druh"] == "svorka" else str(c.get("t", c["m"]["acc"] if c.has("m") else ""))
			var kk := "%s %s %s" % [c["druh"], co, d]
			if videne.has(kk): continue
			videne[kk] = 1
			if c["druh"] == "miesto" and d == c["m"]["acc"]: continue      # montuje sa naraz neskôr
			await _stlac(c, d, faza)


func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	await _sn(60)
	var domy: Array = range(17)
	var vypis := false
	var rezim := "domy"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--domy="): domy = Array(a.get_slice("=", 1).split(",")).map(func(x): return int(x) - 1)
		if a == "--vypis": vypis = true
		if a.begins_with("--rezim="): rezim = a.get_slice("=", 1)
	if rezim == "poruchy":
		for k in domy:
			for typ in 3:
				h.spusti_poruchu(k, typ)
				while h._spustam or not h.v_kapitole: await _sn(1)
				await _sn(200)
				h.inv["tester"] = 1
				await _vsetky("porucha %d pod prúdom" % typ)
				_zavri()
				if h.porucha.is_empty(): continue
				h.hlavny = false
				for m in h.mods: h.mz["o:%s:0" % m["id"]] = true
				h.okP = true
				await _vsetky("porucha %d vypnuté" % typ)
		domy = []
	if rezim == "dedina":
		for od in [-1, 3]:
			h.spusti_dedinu(od)
			while h._spustam or not h.v_dedine: await _sn(1)
			await _sn(200)
			for c in h.klik.duplicate():
				if not h.v_dedine or not c in h.klik:
					h.spusti_dedinu(od)
					while h._spustam or not h.v_dedine: await _sn(1)
					await _sn(150)
					var d: Array = h.klik.filter(func(x): return x["druh"] == c["druh"] and x.get("kap") == c.get("kap"))
					if d.is_empty(): continue
					c = d[0]
				await _stlac(c, null, "dedina")
				for i in 600:
					if not h._spustam: break
					await _sn(1)
				await _sn(5)
		domy = []
	for k in domy:
		h.spusti(k, false)
		while h._spustam or not h.v_kapitole: await _sn(1)
		await _sn(200)
		_zavri()
		await _vsetky("na začiatku")
		for c in h.klik.duplicate():
			if c["druh"] == "kont": await _stlac(c, null, "skrinky")
		for i in 3:
			for c in h.klik.duplicate():
				if c["druh"] == "predmet": await _stlac(c, null, "veci")
		await _vsetky("mám veci")
		for c in h.klik.duplicate():
			if c["druh"] == "miesto": await _stlac(c, c["m"]["acc"], "montáž")
		await _sn(100)
		await _vsetky("namontované")
		_zavri()
		await h._vyries()
		await _sn(60)
		await _vsetky("dokončené")
		print("KE dom ", k + 1, " hotovo=", h.hotovo, " svieti=", h.svieti)
	for m in mrtve: print("KE MŔTVE ", m)
	if vypis:
		var kl := tab.keys()
		kl.sort()
		for x in kl: print("KET ", tab[x], "× ", x)
	print("KE HOTOVO stlačení=", spolu, " mŕtvych=", mrtve.size())
	quit()
