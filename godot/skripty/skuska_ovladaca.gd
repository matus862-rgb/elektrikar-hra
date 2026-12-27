extends RefCounted
## Skúška (--ovladac_test, spolu s --vsetko): herný ovládač. Posiela udalosti páčok a tlačidiel ako skutočný ovládač
## a kontroluje chôdzu, pohľad, zobratie veci, pauzu, krok späť, zapojenie žily a návrat na klávesnicu.

static func _tl(h, b: int, dole: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = dole
	e.pressure = 1.0 if dole else 0.0
	Input.parse_input_event(e)
	await h.get_tree().process_frame
	await h.get_tree().process_frame


static func _tuk(h, b: int) -> void:
	await _tl(h, b, true)
	await _tl(h, b, false)
	for i in 3:
		await h.get_tree().process_frame


static func _os(h, os: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = os
	e.axis_value = v
	Input.parse_input_event(e)
	await h.get_tree().process_frame


static func _cakaj(h, s: float) -> void:
	await h.get_tree().create_timer(s).timeout


static func spusti(h) -> void:
	var zle: Array = []
	var over := func(ok: bool, co: String) -> void:
		print("TEST OVL ", "ok  " if ok else "ZLE ", co)
		if not ok:
			zle.append(co)
	var o = h.ovladac
	h.hrac.aktivny = true
	h.zachyt_mys()
	await _cakaj(h, 0.3)
	# 1. chôdza, polovičná páčka je pomalšia, po pustení hráč stojí
	h.hrac.umiestni(Vector3(0, 0, 1.6), 0.0)
	await _os(h, JOY_AXIS_LEFT_Y, -1.0)
	over.call(Klavesy.ovladac, "po pohybe páčkou sú nápovedy pre ovládač: „%s“ na použitie" % Klavesy.nazov("pouzit"))
	var z0: float = h.hrac.global_position.z
	await _cakaj(h, 0.5)
	var cela: float = z0 - h.hrac.global_position.z
	await _os(h, JOY_AXIS_LEFT_Y, 0.0)
	await _cakaj(h, 0.5)
	var stoj: Vector3 = h.hrac.global_position
	await _cakaj(h, 0.3)
	over.call(cela > 0.4, "páčka dopredu: %.2f m za pol sekundy" % cela)
	over.call(stoj.distance_to(h.hrac.global_position) < 0.02 and not Input.is_action_pressed("vpred"), "po pustení páčky stojí")
	h.hrac.umiestni(Vector3(0, 0, 1.6), 0.0)
	await _os(h, JOY_AXIS_LEFT_Y, -0.55)
	z0 = h.hrac.global_position.z
	await _cakaj(h, 0.5)
	var pol: float = z0 - h.hrac.global_position.z
	await _os(h, JOY_AXIS_LEFT_Y, 0.0)
	over.call(pol > 0.05 and pol < cela * 0.8, "polovičná páčka je pomalšia: %.2f m" % pol)
	# 2. pohľad pravou páčkou
	var y0: float = h.hrac.yaw
	await _os(h, JOY_AXIS_RIGHT_X, 1.0)
	await _cakaj(h, 0.4)
	await _os(h, JOY_AXIS_RIGHT_X, 0.0)
	over.call(h.hrac.yaw < y0 - 0.4, "pravá páčka otočila pohľad o %.2f rad" % (y0 - h.hrac.yaw))
	var l0: bool = h.hrac.celovka.visible
	await _tuk(h, JOY_BUTTON_DPAD_UP)
	over.call(h.hrac.celovka.visible != l0, "kríž hore prepne čelovku")
	await _tuk(h, JOY_BUTTON_DPAD_UP)
	# 3. čupnutie spúšťou LT, kým ju drží
	await _os(h, JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _cakaj(h, 0.4)
	var cup: float = h.hrac.cup
	await _os(h, JOY_AXIS_TRIGGER_LEFT, 0.0)
	await _cakaj(h, 0.5)
	over.call(cup > 0.8 and h.hrac.cup < 0.2, "LT čupí, len kým ho drží (%.1f → %.1f)" % [cup, h.hrac.cup])
	if h.argy.has("vsetko"):
		await _menu_a_zapajanie(h, over, zle)
		return
	# 4. otvorenie debny tlačidlom A
	await h._mapa_pohybu(h.hrac.global_position)
	var kont = null
	for c in h.klik:
		if c["druh"] == "kont" and not h.miestnost.kontajnery[c["id"]]["otvoreny"] and await h._podid(c, h.obrys(c["uzol"]).get_center()):
			kont = c
			break
	if kont != null:
		await _tuk(h, JOY_BUTTON_A)
		await _cakaj(h, 0.9)
		over.call(h.miestnost.kontajnery[kont["id"]]["otvoreny"], "A otvorilo: %s" % kont["id"])
	else:
		print("TEST OVL    debny: ", h.klik.filter(func(c): return c["druh"] == "kont").map(func(c): return [c["id"], h.miestnost.kontajnery[c["id"]]["otvoreny"]]), " dosiahnuteľné=", h._dosiahnut.size(), " aktívny=", h.hrac.aktivny, " cieľ=", h.ciel)
		over.call(false, "nenašla sa zatvorená debna")
	# 5. políčka v spodnom rade
	h.dostan("c15")
	h.dostan("wago")
	h.sel = null
	await _tuk(h, JOY_BUTTON_RIGHT_SHOULDER)
	var s1 = h.sel
	await _tuk(h, JOY_BUTTON_LEFT_SHOULDER)
	over.call(s1 != null and h.sel == null, "RB a LB menia vec v ruke (%s → %s)" % [s1, h.sel])
	print("TEST OVLADAC HOTOVO zle=%d %s" % [zle.size(), zle])
	h.get_tree().quit()


static func _menu_a_zapajanie(h, over: Callable, zle: Array) -> void:
	var o = h.ovladac
	# 6. pauza: Start, kurzor sám na hlavnom tlačidle, kríž dolu na ďalšie, B späť do hry
	await _tuk(h, JOY_BUTTON_START)
	await _cakaj(h, 0.7)
	over.call(h.ui.menu.visible, "Start otvoril pauzu")
	var na := func() -> String:
		var c: Control = h.get_viewport().gui_get_hovered_control()
		while c != null and not c is BaseButton:
			c = c.get_parent() as Control
		if c == null:
			return ""
		var t: String = c.text if c is Button else ""
		for l in c.find_children("*", "Label", true, false):
			if t == "":
				t = l.text
		return t
	var prve: String = na.call()
	await _tuk(h, JOY_BUTTON_DPAD_DOWN)
	await _cakaj(h, 0.1)
	var druhe: String = na.call()
	over.call(prve != "" and druhe != "" and prve != druhe, "kríž v pauze: „%s“ → „%s“" % [prve, druhe])
	await _tuk(h, JOY_BUTTON_DPAD_UP)
	await _cakaj(h, 0.1)
	over.call(na.call() == prve, "kríž hore sa vrátil na „%s“" % na.call())
	await _tuk(h, JOY_BUTTON_B)
	await _cakaj(h, 0.4)
	over.call(h.ui.v_hre(), "B vrátilo hráča z pauzy do hry")
	await _tuk(h, JOY_BUTTON_START)
	await _cakaj(h, 0.7)
	await _tuk(h, JOY_BUTTON_A)
	await _cakaj(h, 0.6)
	over.call(h.ui.v_hre(), "A na hlavnom tlačidle pokračuje v hre")
	# 7. batoh
	await _tuk(h, JOY_BUTTON_Y)
	await _cakaj(h, 0.4)
	var bat: bool = h.ui.batoh_okno.visible
	await _tuk(h, JOY_BUTTON_Y)
	await _cakaj(h, 0.3)
	over.call(bat and not h.ui.batoh_okno.visible, "Y otvorí a zavrie batoh")
	# 8. zapájanie vypínača: skrutky, odizolovanie, ťahanie žily, zavretie
	for w in h.k["wires"]:
		h.sel = w[2]
		h._svorka(w[0])
		h._svorka(w[1])
	h.sel = null
	await _cakaj(h, 0.5)
	var d := ""
	for m in h.k["mounts"]:
		if m["acc"] in ["switch", "sw6", "tlac", "lamp", "socket"] and not h.el.zily(m["id"]).is_empty():
			d = m["id"]
			break
	h.ui.obr.otvor_zapojenie(d)
	await _cakaj(h, 0.6)
	var kr: Control = null
	for c in h.ui.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and c.has_method("body_ovladaca"):
			kr = c
	over.call(kr != null, "obrazovka zapájania je otvorená")
	if kr != null:
		for i in 2:
			var b: Array = kr.body_ovladaca()
			o._najdi_kurzor()
			o._posun(kr.get_global_transform() * b[i])
			await _tuk(h, JOY_BUTTON_A)
			await _cakaj(h, 0.9)
		await _cakaj(h, 0.8)
		over.call(h.el.kryt(d)["st"] == "off", "A odskrutkovalo obe skrutky krytu")
		for w in h.k["wires"]:
			if d in [w[0], w[1]]:
				h.odiz[d + "@" + w[0] + "|" + w[1]] = true
		h.ui.obr.prekresli()
		await _cakaj(h, 0.3)
		for c in h.ui.find_children("*", "Control", true, false):
			if c.is_visible_in_tree() and c.has_method("body_ovladaca"):
				kr = c
		var zila: Dictionary = h.el.zily(d)[0]
		var kon: Vector2 = kr._konce()[zila["k"]] + Vector2(0, 4)
		o._posun(kr.get_global_transform() * ((kon - kr.zo) * kr.S * kr.zk))
		await _tl(h, JOY_BUTTON_A, true)
		var pod: Control = h.get_viewport().gui_get_hovered_control()
		print("TEST OVL    kresba=%s pod=%s kurzor=%s konce=%s anim=%s" % [kr, pod, o._kurzor, kr._konce(), [kr.anim, kr.otvorenie, kr._q(kr.get_global_transform().affine_inverse() * o._kurzor), kr._zila_pod(kr._q(kr.get_global_transform().affine_inverse() * o._kurzor)), o._drzi, h.el.kryt(d)]])
		over.call(kr.tah != null and kr.tah["k"] == zila["k"], "podržané A chytilo žilu")
		await _tuk(h, JOY_BUTTON_DPAD_UP)
		await _tl(h, JOY_BUTTON_A, false)
		await _cakaj(h, 0.3)
		var kde = h.el.tp(d).get(zila["k"])
		over.call(kde != null, "kríž hore a pustenie: žila je na svorke %s" % str(kde))
		await _tuk(h, JOY_BUTTON_B)
		await _cakaj(h, 0.4)
		over.call(not h.ui.obr.visible and h.ui.v_hre(), "B zavrelo zapájanie")
	await siete(h, over)
	# 9. späť na klávesnicu
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	ev.pressed = true
	Input.parse_input_event(ev)
	await h.get_tree().process_frame
	await h.get_tree().process_frame
	over.call(not Klavesy.ovladac and Klavesy.nazov("pouzit") == "E", "po stlačení klávesu sú nápovedy zasa pre klávesnicu")
	print("TEST OVLADAC HOTOVO zle=%d %s" % [zle.size(), zle])
	h.get_tree().quit()


## Dá sa krížom dostať na každé tlačidlo a svorku otvorenej obrazovky?
static func _siet(h, co: String, over: Callable) -> void:
	await _cakaj(h, 0.7)
	var c: Array = h.ovladac._ciele()
	var n := c.size()
	if n < 2:
		print("TEST OVL    %s: cieľov %d" % [co, n])
		return
	var zac := 0
	for i in n:
		if c[i][1] != null and c[i][1].has_meta("hlavne"):
			zac = i
	var bol := {zac: true}
	var rad := [zac]
	while not rad.is_empty():
		var i: int = rad.pop_back()
		for s in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var p: Array = h.ovladac.poradie(c[i][0], s, c)
			if p.is_empty():
				continue
			for j in n:
				if not bol.has(j) and c[j][0].distance_to(p[0][1]) < 14.0:
					bol[j] = true
					rad.append(j)
	var chyba := []
	for j in n:
		if not bol.has(j):
			chyba.append([c[j][0].round(), c[j][1].text if c[j][1] is Button else str(c[j][1])])
	over.call(chyba.is_empty(), "%s: krížom sa dá na všetkých %d miest %s" % [co, n, chyba if not chyba.is_empty() else ""])


static func siete(h, over: Callable) -> void:
	var ui = h.ui
	ui.ukaz_pauzu()
	await _siet(h, "pauza", over)
	ui.ukaz_nastavenia(true)
	await _siet(h, "nastavenia", over)
	ui.ukaz_klavesy(true)
	await _siet(h, "klávesy", over)
	ui.ukaz_menu(h.kapitoly)
	await _siet(h, "hlavné menu", over)
	ui.ukaz_kapitoly(h.kapitoly)
	await _siet(h, "výber kapitol", over)
	ui.ukaz_vyber_jazyka()
	await _siet(h, "výber jazyka", over)
	ui.ukaz_hrdinu(h.kapitoly, true)
	await _siet(h, "úprava hrdinu", over)
	ui.ukaz_online(h.kapitoly)
	await _siet(h, "hra s kamarátom", over)
	ui.ukaz_novinky(h.kapitoly)
	await _siet(h, "novinky", over)
	ui.ukaz_pomoc(func(): pass)
	await _siet(h, "ako hrať", over)
	ui.ukaz_uraz()
	await _siet(h, "úraz", over)
	ui.ukaz_koniec_kapitoly()
	await _siet(h, "koniec kapitoly", over)
	h.zapis_postup("odomknute", 11)
	ui.ukaz_kapitoly(h.kapitoly)
	await _siet(h, "výber kapitol (odomknuté)", over)
	ui.menu.visible = false
	ui.hud.visible = true
	ui.ukaz_batoh()
	await _siet(h, "batoh", over)
	ui.zavri_batoh()
	ui.obr.otvor_panel()
	await _siet(h, "karta s ističmi", over)
	ui.obr.panel_meranie = true
	ui.obr.panel_vnutro = true
	ui.obr.prekresli()
	await _siet(h, "meranie", over)
	for d in ["panel"] + h.k["mounts"].map(func(m): return m["id"]):
		if h.el.zily(d).is_empty():
			continue
		h.el.kryt(d)["st"] = "off"
		for w in h.k["wires"]:
			if d in [w[0], w[1]]:
				h.odiz[d + "@" + w[0] + "|" + w[1]] = true
		if h.el.pristroj(d) == "box":
			for q in [3, 3, 3, 2]:
				h.wgid += 1
				h.el.box_wago(d).append({"id": "g%d" % h.wgid, "n": q})
		ui.obr.otvor_zapojenie(d)
		await _siet(h, "zapojenie: " + d, over)
	ui.obr.zavri()


## Skúška (--ovladac_uvod, prázdny domovský priečinok): od titulnej obrazovky až do prvej izby len tlačidlom A.
static func uvod(h) -> void:
	await _cakaj(h, 2.0)
	for krok in 60:
		if h.ui and h.ui.hud and h.hrac and h.hrac.aktivny and h.ui.v_hre() and h.miestnost and not h._spustam:
			print("TEST OVLADAC UVOD HOTOVO krokov=%d izba=%s výzva pre ovládač=%s zle=0" % [krok, h.k.get("short", "?"), Klavesy.ovladac])
			h.get_tree().quit()
			return
		var pod: Control = h.get_viewport().gui_get_hovered_control()
		var t := ""
		if pod != null:
			for l in [pod] + pod.find_children("*", "Label", true, false):
				if t == "" and "text" in l:
					t = l.text
		print("TEST OVL %d uvod=%s dialóg=%s menu=%s kurzor na „%s“" % [krok, h.ui._uvod, h.ui._dlg_bezi, h.ui.menu.visible, t.left(40)])
		await _tuk(h, JOY_BUTTON_A)
		await _cakaj(h, 0.8)
	print("TEST OVLADAC UVOD zle=1 nedostal sa do hry")
	h.get_tree().quit()


## Skúška v dedine (--dedina=0 --ovladac_test): mapa krížom vľavo, skok krížom na iný dom, A a hráč stojí pred ním.
static func dedina(h) -> void:
	var zle: Array = []
	var over := func(ok: bool, co: String) -> void:
		print("TEST OVL ", "ok  " if ok else "ZLE ", co)
		if not ok:
			zle.append(co)
	h.hrac.aktivny = true
	await _cakaj(h, 0.5)
	await _tuk(h, JOY_BUTTON_DPAD_LEFT)
	await _cakaj(h, 0.6)
	over.call(h.ui._mapa_okno != null and h.ui._mapa_okno.visible, "kríž vľavo otvoril mapu")
	await _siet(h, "mapa dediny", over)
	var domy: Array = h.ovladac._ciele().filter(func(c): return c[1] == null)
	over.call(domy.size() >= h.kapitoly.size(), "na mape je %d domov" % domy.size())
	if not domy.is_empty():
		h.ovladac._najdi_kurzor()
		h.ovladac._posun(domy[0][0] + Vector2(-60, 0))
		await _tuk(h, JOY_BUTTON_DPAD_RIGHT)
		var kde: Vector2 = h.ovladac._kurzor
		over.call(domy.any(func(d): return d[0].distance_to(kde) < 2.0), "kríž skočil na dom")
		var p0: Vector3 = h.hrac.global_position
		await _tuk(h, JOY_BUTTON_A)
		await _cakaj(h, 1.4)
		over.call(not h.ui._mapa_okno.visible and h.hrac.global_position.distance_to(p0) > 2.0, "A presunulo hráča o %.1f m" % h.hrac.global_position.distance_to(p0))
		await _cakaj(h, 0.6)
		over.call(h.ciel != null and h.ciel["druh"] == "dom", "hráč stojí pred dverami: %s" % str(h.ciel["kap"] + 1 if h.ciel != null and h.ciel.has("kap") else "?"))
	print("TEST OVLADAC HOTOVO zle=%d %s" % [zle.size(), zle])
	h.get_tree().quit()
