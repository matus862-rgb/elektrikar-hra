extends RefCounted
## Skúška (--vsetko --kresba_test[=mierka]): koľko stojí obrazovka zapájania pri ťahaní žily a či rozdelenie na vrstvy
## dá ten istý obrázok ako kresba v jednom kuse.

const ZK := preload("res://skripty/zapojenie_kresba.gd")
const E := preload("res://skripty/elektrina.gd")


static func _ms(t0: int) -> float:
	return (Time.get_ticks_usec() - t0) / 1000.0


## Zloží vrstvy do jedného obrázka tak, ako ich na seba kladie grafická karta.
static func _spoj(vr) -> Image:
	var o := Image.create(vr._vel.x, vr._vel.y, false, Image.FORMAT_RGBA8)
	for x in vr.vrstvy:
		if x.has("foto"):
			break
		if x.get("tex") == null:
			continue
		var im: Image = x["tex"].get_image()
		im.convert(Image.FORMAT_RGBA8)
		var a: float = x.get("a", 1.0)
		if a < 1.0:
			for j in im.get_height():
				for i in im.get_width():
					var c := im.get_pixel(i, j)
					c.a *= a
					im.set_pixel(i, j, c)
		var r: Rect2i = x["r"]
		o.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), r.position + Vector2i(0, roundi(x.get("dy", 0.0) * vr._m)))
	return o


## Najväčší a priemerný rozdiel farieb (0–255) dvoch obrázkov na šachovnicovom pozadí, podiel bodov s rozdielom nad 24.
static func _rozdiel(a: Image, b: Image) -> Array:
	var da := a.get_data()
	var db := b.get_data()
	if a.get_size() != b.get_size():
		return [999.0, 999.0, 1.0]
	var naj := 0
	var suma := 0.0
	var vela := 0
	var n := da.size() / 4
	for i in range(0, da.size(), 4):
		var x := 0
		for k in 3:
			x = maxi(x, absi(da[i + k] * da[i + 3] - db[i + k] * db[i + 3]) / 255)
		naj = maxi(naj, x)
		suma += x
		if x > 24:
			vela += 1
	return [naj, suma / n, float(vela) / n]


static func spusti(h, mierka: float) -> void:
	var zle := 0
	var najviac := 0.0
	var stary = load("res://skripty/zk_stara.gd") if ResourceLoader.exists("res://skripty/zk_stara.gd") else null
	for d in ["panel"] + h.el.zariadenia().filter(func(x): return x != "panel"):
		if h.el.zily(d).is_empty():
			continue
		var kr = ZK.new()
		kr.nastav(h, d)
		kr.S = mierka
		var c: Dictionary = h.el.kryt(d)
		c["st"] = "off"
		kr.otvorenie = 1.0
		h.add_child(kr)
		kr.odizoluj()
		if d == "box" or h.el.pristroj(d) == "box":
			for n in [3, 5]:
				kr._stlac(Vector2(24 + E.WG.find(n) * 62 + 20, 60))
		var konce: Dictionary = kr._konce()
		if konce.is_empty():
			kr.queue_free()
			continue
		var kr2 = null
		if stary:
			kr2 = stary.new()
			kr2.nastav(h, d)
			kr2.S = mierka
		var stavy := ["ťah", "ťah2", "ťah3", "skrutka", "kryt", "kryt_pol"]
		if d == "panel" and h.mods.size() > 1:
			stavy.append_array(["faza", "istic"])
		var cena := 0.0
		for st in stavy:
			for zk in ([1.0, 2.0] if st in ["ťah", "kryt_pol"] else [1.0]):
				for q in [kr, kr2]:
					if q == null:
						continue
					q.tah = null
					q.sd = null
					q.jdrag = null
					q.mdrag = null
					q.otvorenie = 1.0
					q.zk = zk
					q.zo = q._vb0() + (Vector2(40, 60) if zk > 1.0 else Vector2.ZERO)
					if str(st).begins_with("ťah"):
						q.tah = {"k": konce.keys()[-1 if st == "ťah3" else 0], "pos": Vector2(120, 200) if st == "ťah2" else Vector2(210.4, 301.7), "start": Vector2.ZERO}
					elif st == "skrutka":
						q.sd = Vector2(170, 180)
					elif st == "kryt":
						q.otvorenie = 0.0
					elif st == "kryt_pol":
						q.otvorenie = 0.4
					elif st == "faza":
						var m = h.mods[1]
						q.jdrag = {"m": m, "p": 0, "pos": Vector2(230, 90), "start": Vector2.ZERO}
					elif st == "istic":
						q.mdrag = {"item": "mcb10", "t": "b10", "pos": Vector2(250, 330)}
				var vel := Vector2i((kr._vb() * kr.S).round())
				kr._vr.nastav(kr._zloz(), kr.S * zk, kr.zo, vel)
				kr._vr.ozij()
				# koľko stojí jedna snímka pohybu
				var t0 := Time.get_ticks_usec()
				for i in 5:
					kr._vr.ozij()
				var ms := _ms(t0) / 5.0
				if st != "kryt_pol" and st != "kryt":
					cena = maxf(cena, ms)
				var cela := Rect2i(Vector2i.ZERO, vel)
				var img: Image = kr._vr._obrazok(kr._vr.spolu(kr._zloz()), cela).get_image()
				img.convert(Image.FORMAT_RGBA8)
				var roz := _rozdiel(_spoj(kr._vr), img)
				if kr2:
					# stará kresba proti novej, obe tým istým spôsobom
					var i1 := Image.new()
					i1.load_svg_from_string(kr2._svg(), kr.S)
					var i2 := Image.new()
					i2.load_svg_from_string(kr._svg(), kr.S)
					i1.convert(Image.FORMAT_RGBA8)
					i2.convert(Image.FORMAT_RGBA8)
					var r2 := _rozdiel(i1, i2)
					if r2[0] > 0 and r2[2] > {"kryt_pol": 0.004, "skrutka": 0.003}.get(st, 0.0):
						zle += 1
						print("TEST KRESBA %s %s zk=%.0f STARÁ A NOVÁ SA LÍŠIA %s" % [d, st, zk, r2])
				var ok: bool = roz[2] < {"kryt_pol": 0.01, "skrutka": 0.0008}.get(st, 0.0002) and roz[1] < (1.5 if st == "kryt_pol" else 0.35)
				if not ok:
					zle += 1
					img.save_png("/tmp/kl/kr_%s_%s_stare.png" % [d, st])
					_spoj(kr._vr).save_png("/tmp/kl/kr_%s_%s_nove.png" % [d, st])
				if not ok or h.argy.has("podrobne"):
					print("TEST KRESBA %-6s %-8s zk=%.0f %s vrstiev %d, rozdiel najviac %d, priemer %.3f, viditeľne iných bodov %.3f %%" % [d, st, zk, "ok" if ok else "ZLE", kr._vr.vrstvy.size(), roz[0], roz[1], roz[2] * 100.0])
		najviac = maxf(najviac, cena)
		print("TEST KRESBA %-6s %-8s pohyb %.1f ms na snímku" % [d, h.el.pristroj(d), cena])
		kr.queue_free()
		if kr2:
			kr2.free()
	# meranie skúšačkou v rozvádzači
	var mr = preload("res://skripty/panel_kresba.gd").new()
	mr.meranie = true
	mr.nastav(h)
	mr.S = mierka
	h.add_child(mr)
	var mr2 = load("res://skripty/pk_stara.gd").new() if ResourceLoader.exists("res://skripty/pk_stara.gd") else null
	if mr2:
		mr2.meranie = true
		mr2.nastav(h)
		mr2.S = mierka
	for st in [null, {"p": "A", "pos": Vector2(210, 180)}, {"p": "B", "pos": Vector2(90, 290)}, {"p": "A", "pos": Vector2(20, 60)}]:
		for q in [mr, mr2]:
			if q:
				q._tah = st
				q.sonda = {"A": null, "B": "N"}
		var vel := Vector2i((Vector2(360, mr._vyska) * mierka).round())
		var casti: Array = mr._zloz()
		mr._vr.nastav(casti, mierka, Vector2.ZERO, vel)
		var t0 := Time.get_ticks_usec()
		for i in 5:
			mr._vr.ozij()
		var ms := _ms(t0) / 5.0
		var img: Image = mr._vr._obrazok(mr._vr.spolu(mr._zloz()), Rect2i(Vector2i.ZERO, vel)).get_image()
		img.convert(Image.FORMAT_RGBA8)
		var roz := _rozdiel(_spoj(mr._vr), img)
		var r2 := [0]
		if mr2:
			var i1 := Image.new()
			i1.load_svg_from_string(mr2._svg(), mierka)
			var i2 := Image.new()
			i2.load_svg_from_string(mr._svg(), mierka)
			i1.convert(Image.FORMAT_RGBA8)
			i2.convert(Image.FORMAT_RGBA8)
			r2 = _rozdiel(i1, i2)
		var ok: bool = roz[2] < 0.0002 and roz[1] < 0.35 and r2[0] == 0
		if not ok:
			zle += 1
		najviac = maxf(najviac, ms)
		print("TEST KRESBA meranie %s %s vrstiev %d, pohyb %.1f ms, rozdiel %s, proti starej %s" % [st["p"] if st else "-", "ok" if ok else "ZLE", mr._vr.vrstvy.size(), ms, roz, r2])
	mr.queue_free()
	if mr2:
		mr2.free()
	print("TEST KRESBA HOTOVO najdrahší pohyb %.1f ms, zle=%d" % [najviac, zle])
