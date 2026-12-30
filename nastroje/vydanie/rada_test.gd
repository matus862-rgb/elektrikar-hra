extends SceneTree
## Poslušný hráč: kapitolu najprv náhodne rozhádže (--kolko krokov) a potom robí len to, čo mu povie rada (H). Rada nesmie poradiť nič, čo sa
## nedá spraviť, nesmie sa točiť dokola, nesmie stáť život a musí doviesť až ku koncu.
## rada_test.gd -- kapitoly(1,2,…) semienok krokov
var h
var zle := 0

func _zle(co: String) -> void:
	zle += 1
	print("RADT ZLE kap=%d seed=%d: %s" % [h.kap_i + 1, sem, co])

var sem := 0

func _kym(podm: Callable, n := 600) -> bool:
	for i in n:
		if podm.call():
			return true
		await process_frame
	return false


func _zmeraj_vsetko() -> void:
	h.el.zmeraj(h._bod("IN1"), h._bod("N"))
	h.el.zmeraj(h._bod("o:main:0"), h._bod("N"))
	h.el.zmeraj(h._bod("o:main:0"), h._bod("PE"))
	for m in h.mods:
		if m["t"] != "main":
			h.el.zmeraj(h._bod("o:%s:0" % m["id"]), h._bod("N"))
			h.el.zmeraj(h._bod("o:%s:0" % m["id"]), h._bod("PE"))


func _pri(pole: Array, p: Vector3, kde: Callable) -> Variant:
	for x in pole:
		if (kde.call(x) as Vector3).distance_to(p) < 0.02:
			return x
	return null


## Spraví, čo hovorí rada. Vráti "" alebo dôvod, prečo sa to nedá.
func _posluchni(t: String, body: Array) -> String:
	var je := func(s: String) -> bool: return t.contains(s)
	if je.call("Tu je.") or je.call("Tu ťa čaká") or je.call("Hľadaj ďalší kotúč"):
		var c: Variant = _pri(h.klik.filter(func(x): return x["druh"] == "predmet" and is_instance_valid(x["uzol"])), body[0], func(x): return x["uzol"].global_position)
		if c == null and (je.call("Tu ťa čaká") or je.call("Hľadaj ďalší kotúč")):
			var kd: Variant = null
			for id in h.miestnost.kontajnery:
				if h.miestnost.kontajnery[id]["g"].global_position.distance_to(body[0]) < 0.02:
					kd = id
			c = null
			for x in h.klik:
				if x["druh"] == "predmet" and is_instance_valid(x["uzol"]) and t.contains(h.IT[x["t"]]["n"]):
					c = x
			if kd == null or c == null:
				return "v nádobe sa nedá nájsť, čo rada sľubuje"
		if c == null:
			return "na ukázanom mieste nič neleží"
		await h._zober(c)
		return ""
	if je.call("Skús sa pozrieť sem"):
		for id in h.miestnost.kontajnery:
			var ko: Dictionary = h.miestnost.kontajnery[id]
			if ko["g"].global_position.distance_to(body[0]) < 0.02:
				if ko["otvoreny"]:
					return "nádoba je už otvorená"
				await h._otvor(ko)
				return ""
		return "nádoba sa nenašla"
	if je.call("Skús otvoriť debny"):
		return "rada nevie, kde vec je"
	if je.call("skúšačka funguje"):
		h.el.zmeraj(h._bod("IN1"), h._bod("N"))
		return ""
	if je.call("je pod napätím") or je.call("až pri vypnutom hlavnom"):
		if not h.hlavny:
			return "hlavný vypínač je už vypnutý"
		h.prepni_istic("main")
		return ""
	if je.call("Zmeraj skúšačkou výstup") or je.call("zmeraj výstup"):
		_zmeraj_vsetko()
		return ""
	if je.call("namier na modrý krúžok"):
		var c: Variant = _pri(h.klik.filter(func(x): return x["druh"] == "miesto"), body[0], func(x): return h.Miestnost.wpos(x["m"]))
		if c == null:
			return "miesto montáže sa nenašlo"
		if int(h.inv.get(c["m"]["acc"], 0)) <= 0:
			return "v inventári nie je %s" % c["m"]["acc"]
		h.sel = c["m"]["acc"]
		await h._montuj(c["m"])
		return ""
	if je.call("z tácky potiahni") or je.call("Chránič musí mať") or je.call("Nový istič ešte nemá") or je.call("Otvor rozvádzač"):
		await h._zapoj_podla_rady("panel")
		return ""
	if t.begins_with("Vyber kábel"):
		for w in h.k["wires"]:
			if not h.kable.has(w[0] + "|" + w[1]):
				if int(h.inv.get(w[2], 0)) <= 0:
					return "v inventári nie je kábel %s" % w[2]
				h.caka = null
				h.sel = w[2]
				h._svorka(w[0])
				h._svorka(w[1])
				h.sel = null
				return ""
		return "žiadny kábel nechýba"
	if je.call("Nasaď kryt") or je.call("Odskrutkuj kryt") or je.call("ozvádzač"):
		for d in h.el.zariadenia():
			if not h.el.hotove(d):
				await h._zapoj_podla_rady(d)
				return ""
		return "všetky zariadenia sú hotové"
	if je.call("Pri poslednom zapnutí"):
		return "ostáva stará chyba: " + str(h.posledna_chyba)
	if je.call("zapni hlavný vypínač"):
		if not h.hlavny:
			h.prepni_istic("main")
		for m in h.mods:
			if not m["on"]:
				h.prepni_istic(m["id"])
		return ""
	if je.call("Podíď k") or je.call("Prejdi popod"):
		for x in h.svietidla():
			if not h.samo.vyskusane(x):
				for d in h.samo.ovladace(x):
					h.prepni_vypinac(d)
				if je.call("Prejdi popod"):
					h.hrac.umiestni(Vector3(body[0].x, 0, body[0].z), 0.0)
				for i in 200:
					await process_frame
				return ""
	return "neznáma rada"


func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 30:
		await process_frame
	var a := OS.get_cmdline_user_args()
	Engine.time_scale = 6.0
	var spolu := 0
	var od := int(a[3]) if a.size() > 3 and a[3].is_valid_int() else 0      # 4. číslo: posun semienok
	for kk in a[0].split(","):
		for s in int(a[1]):
			sem = int(kk) * 100 + s + od
			spolu += 1
			h.zmaz_stavy()
			h.ui.menu.visible = false
			await h.spusti(int(kk) - 1, false)
			for i in 30:
				await process_frame
			if int(a[2]) > 0:
				await h._chaos(int(a[2]), sem)
			for i in 30:
				await process_frame
			if h.zivoty <= 0 or h.ui.menu.visible:
				await h.odznova()
				for i in 30:
					await process_frame
			if h.ui.batoh_okno and h.ui.batoh_okno.visible:
				h.ui.zavri_batoh()
			var rn := RandomNumberGenerator.new()      # polovicu batoha vysype na zem
			rn.seed = sem
			h.caka = null
			for t in h.inv.duplicate():
				for i in int(h.inv.get(t, 0)):
					if rn.randf() < 0.5:
						h.vyhod(t)
			var minule := ""
			var opak := 0
			for krok in 300:
				h.ui.obr.zavri()
				await _kym(func(): return not h.zamok)
				if h.hotovo:
					break
				var ziv: int = h.zivoty
				var r: Array = h._rada(true)
				var stav := str(r) + str(h.inv) + str(h.kable.keys()) + str(h.namontovane.keys()) + str(h.mods) + str(h.rt)
				opak = opak + 1 if stav == minule else 0
				minule = stav
				if opak > 3:
					_zle("točí sa dokola: " + r[0])
					break
				var preco: String = await _posluchni(r[0], r[1])
				if preco != "":
					_zle("%s <- „%s“" % [preco, r[0]])
					break
				if h.zivoty < ziv:
					_zle("rada stála život: „%s“ %s" % [r[0], h.ui.oznam_l.text])
			for i in 300:
				if h.hotovo:
					break
				await process_frame
			if not h.hotovo and minule != "" and opak <= 3:
				_zle("nedokončené, posledná rada: " + h._rada(true)[0])
			elif h.hotovo:
				print("RADT ok kap=%d seed=%d" % [h.kap_i + 1, sem])
			await _kym(func(): return not h._spustam)
	print("RADT HOTOVO spolu=", spolu, " zle=", zle)
	quit()
