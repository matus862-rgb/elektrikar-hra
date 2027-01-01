extends SceneTree
## Veci položené na zem (vyhodené z ruky, alebo ostali po kamarátovi, ktorý odišiel) sa musia dať zdvihnúť a nesmú ležať
## v nábytku ani jedna v druhej. --domy=1,2  --miest=6
var h
var zle := 0
var v_sebe := 0        # drobné prekrytie znesieme, len keď je na jednom mieste priveľa vecí
var spolu := 0
func _sn(n: int) -> void:
	for i in n:
		if h and h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
func arg(n: String, z: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n): return a.get_slice("=", 1)
	return z
func stlpec(o: Node3D) -> AABB:
	return h._obrys_spocitaj(o)
func over(k: int, co: String, kde: Vector3, nove: Array) -> void:
	# 1. v nábytku? 2. jedna v druhej? 3. dá sa zamerať odniekiaľ, kam sa dá dôjsť?
	var ss: PhysicsDirectSpaceState3D = h.get_viewport().get_world_3d().direct_space_state
	for i in nove.size():
		var c: Dictionary = nove[i]
		var o: Node3D = c["uzol"]
		var bb := stlpec(o)
		var t: String = o.get_meta("info")["t"]
		var q := PhysicsShapeQueryParameters3D.new()
		var b := BoxShape3D.new()
		var dno := maxf(bb.position.y, 0.0) + 0.02      # podlaha sa neráta
		b.size = Vector3(bb.size.x - 0.06, maxf(0.02, bb.end.y - dno - 0.02), bb.size.z - 0.06).max(Vector3.ONE * 0.01)
		q.shape = b
		q.transform = Transform3D(Basis(), Vector3(bb.get_center().x, dno + b.size.y * 0.5, bb.get_center().z))
		q.exclude = [h.hrac.get_rid()]
		if not ss.intersect_shape(q, 1).is_empty():
			zle += 1
			print("ZEM dom %d %s z %s: %s je v nábytku (%s)" % [k + 1, co, kde.snappedf(0.1), t, bb.get_center().snappedf(0.01)])
		for j in i:
			var b2 := stlpec(nove[j]["uzol"])
			if bb.grow(-0.02).intersects(b2.grow(-0.02)):
				v_sebe += 1
				print("ZEM dom %d %s z %s: %s a %s ležia v sebe" % [k + 1, co, kde.snappedf(0.1), t, nove[j]["uzol"].get_meta("info")["t"]])
				break
	# berie sa postupne: čo je zakryté inou vecou, musí ísť zobrať po nej
	var ostava: Array = nove.duplicate()
	# (ani pôvodné veci domu, ktoré tu ešte ležia, nie sú prekážka: hráč ich zoberie)
	var povodne: Array = h.klik.filter(func(c): return c["druh"] in ["predmet", "navnada"] and not c in nove)
	var kolo := 0
	while not ostava.is_empty():
		var zobrate := 0
		kolo += 1
		if kolo == 2:
			for c in povodne: h.klik.erase(c)
		for c in ostava.duplicate():
			if await h._podid(c, stlpec(c["uzol"]).get_center()):
				ostava.erase(c)
				h.klik.erase(c)
				c["uzol"].visible = false
				zobrate += 1
		if zobrate == 0 and kolo > 1: break
	for c in ostava:
		zle += 1
		var bo := stlpec(c["uzol"]).get_center()
		h.hrac.umiestni(kde, atan2(kde.x - bo.x, kde.z - bo.z))
		var oko: Vector3 = h.hrac.kamera.global_position
		h.hrac.pitch = atan2(bo.y - oko.y, Vector2(bo.x - oko.x, bo.z - oko.z).length())
		h.hrac._otoc()
		await _sn(3)
		print("ZEM   odtiaľ hráč mieri na: ", h.ciel["druh"] if h.ciel else "nič", " ", h._meno_testu(h.ciel) if h.ciel else "")
		print("ZEM dom %d %s z %s: %s sa nedá zdvihnúť (%s)" % [k + 1, co, kde.snappedf(0.1), c["uzol"].get_meta("info")["t"], stlpec(c["uzol"]).get_center().snappedf(0.01)])
	for c in nove + povodne:
		if not c in h.klik: h.klik.append(c)
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	await _sn(60)
	var domy: Array = range(17)
	if arg("domy", "") != "": domy = Array(arg("domy", "").split(",")).map(func(x): return int(x) - 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(arg("seed", "1"))
	for k in domy:
		h.spusti(k, false)
		while h._spustam or not h.v_kapitole: await _sn(1)
		await _sn(60)
		await h._mapa_pohybu(h.hrac.global_position)
		var bunky: Array = h._dosiahnut.keys()
		var veci: Array = []
		for it in h.k["items"]: if it["t"] != "tester": veci.append(it["t"])
		var vsetko := 0
		for m in int(arg("miest", "6")):
			var bu: Vector2i = bunky[rng.randi() % bunky.size()]
			var kde := Vector3(bu.x * h.BUNKA, 0, bu.y * h.BUNKA)
			for co in ["kamarát odišiel", "vyhodené"]:
				var pred: Array = h.klik.duplicate()
				var ji := {}; var jm := {}
				for t in veci:
					ji[t] = ji.get(t, 0) + 1
					if h.IT[t].get("cable", 0): jm[t] = jm.get(t, 0.0) + 20.0
				if co == "vyhodené":
					h.hrac.umiestni(kde, rng.randf() * TAU)
					await _sn(2)
					h.inv = ji.duplicate(); h.metre = jm.duplicate()
					for t in veci: h.vyhod(t)
				else:
					h.kamarat_odisiel(ji, jm, kde)
				await _sn(2)
				await physics_frame
				var nove: Array = h.klik.filter(func(c): return not c in pred)
				vsetko += nove.size()
				if nove.size() != veci.size(): print("ZEM dom ", k + 1, " vecí ", nove.size(), " z ", veci.size()); zle += 1
				await over(k, co, kde, nove)
				h.zabudni_na_zemi(h.na_zemi.keys())
				await _sn(2)
		spolu += vsetko
		print("ZEM dom ", k + 1, " hotovo, vecí=", vsetko, " zle=", zle, " v sebe=", v_sebe)
	if v_sebe > maxi(2, spolu / 50): zle += 1
	print("ZEM HOTOVO zle=", zle)
	quit()
