extends RefCounted
## --opica=krokov (--seed=N): nezbedný hráč. Skutočnými udalosťami myši, klávesnice a ovládača náhodne kliká, ťahá, stláča a mení
## nastavenia od hlavného menu cez kapitoly a dedinu. Každé hlásenie enginu vypíše aj s tým, čo sa práve robilo, a stráži,
## či hra nezostala visieť: z každého stavu sa musí dať za pár sekúnd vrátiť do hry alebo do menu.
## --opica_od=N (kapitola od 0, -1 = dedina), --opica_tahy = vypisuje každý krok.
## --opica_nervozna: každý klik a kláves často zopakuje hneď o pár snímok (dvojklik) alebo ho preruší iným klávesom.

const JZ := preload("res://skripty/jazyk.gd")

class Strazca extends Logger:
	var zamok := Mutex.new()
	var nove: Array = []

	func _log_error(funkcia: String, subor: String, riadok: int, kod: String, dovod: String, _editor: bool, typ: int, stopy: Array) -> void:
		var s := ""
		for b in stopy:
			if b is ScriptBacktrace:
				for i in mini(b.get_frame_count(), 4):
					s += " <- %s:%d %s" % [b.get_frame_file(i).get_file(), b.get_frame_line(i), b.get_frame_function(i)]
		zamok.lock()
		nove.append("%s%s%s (%s:%d %s)%s" % [["CHYBA", "VAROVANIE", "SKRIPT", "SHADER"][clampi(typ, 0, 3)] + " ", kod, (" – " + dovod) if dovod != "" else "", subor.get_file(), riadok, funkcia, s])
		zamok.unlock()

	func vezmi() -> Array:
		zamok.lock()
		var r := nove
		nove = []
		zamok.unlock()
		return r


var hra
var r := RandomNumberGenerator.new()
var strazca := Strazca.new()
var posledne: Array = []
var chyb := 0
var zle := 0
var drzane := {}
var vela := false
var pocty := {}
var videne := {}
var nervozna := false


func _krok(co: String) -> void:
	posledne.append(co)
	if posledne.size() > 14:
		posledne.pop_front()
	if vela:
		print("OPICA ", co)


func _hlas() -> void:
	for e in strazca.vezmi():
		var kl: String = e.left(170)
		videne[kl] = int(videne.get(kl, 0)) + 1
		if videne[kl] > 1:
			continue
		chyb += 1
		print("OPICA HLÁSENIE: ", e, "\n    predtým: ", " | ".join(posledne))


func _strom() -> SceneTree:
	return hra.get_tree()


func _snimky(n: int) -> void:
	for i in n:
		await _strom().process_frame


func _mys(p: Vector2, tl: int, dole: bool, maska := 0, dvojklik := false) -> void:
	var e := InputEventMouseButton.new()
	e.double_click = dvojklik and dole
	e.button_index = tl as MouseButton
	e.pressed = dole
	e.position = hra.get_viewport().get_final_transform() * p
	e.global_position = e.position
	e.button_mask = maska as MouseButtonMask
	Input.parse_input_event(e)


func _pohyb(p: Vector2, rel: Vector2, maska := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = hra.get_viewport().get_final_transform() * p
	e.global_position = e.position
	e.relative = rel
	e.button_mask = maska as MouseButtonMask
	Input.parse_input_event(e)


func _klaves(k: int, dole: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k as Key
	e.physical_keycode = k as Key
	e.pressed = dole
	if k >= KEY_A and k <= KEY_Z:
		e.unicode = k + 32
	Input.parse_input_event(e)
	if dole:
		drzane[k] = true
	else:
		drzane.erase(k)


## Netrpezlivý hráč: to isté ešte raz (aj trikrát) skôr, než hra stihne zareagovať, alebo hneď niečo iné.
func _este_raz(p: Vector2, tl: int, k := 0) -> void:
	if not nervozna:
		return
	if r.randf() < 0.6:
		for i in r.randi_range(1, 3):
			await _snimky(r.randi_range(0, 4))
			if k != 0:
				_klaves(k, true)
				_klaves(k, false)
			elif not _strom().root.find_children("*", "BaseButton", true, false).any(func(b): return b.is_visible_in_tree() and b.get_global_rect().grow(4.0).has_point(p) and _zakazane(b)):
				_mys(p, tl, true, 1, true)
				await _snimky(r.randi_range(0, 2))
				_mys(p, tl, false)
	if r.randf() < 0.35:
		await _snimky(r.randi_range(0, 12))
		var ine: Array = [KEY_ESCAPE, KEY_B, KEY_H, KEY_Q, KEY_M, KEY_1, KEY_2, KEY_3, KEY_4, KEY_E, KEY_F, KEY_P, KEY_L, KEY_U, KEY_ENTER]
		var x: int = ine[r.randi() % ine.size()]
		_krok("hneď nato %s" % OS.get_keycode_string(x))
		_klaves(x, true)
		_klaves(x, false)


func _pusti_vsetko() -> void:
	for k in drzane.keys():
		_klaves(k, false)
	for t in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_mys(Vector2(5, 5), t, false)


func _text(x: Node) -> String:
	var t := str(x.get("text")) if x.get("text") != null else ""
	for l in x.find_children("*", "Label", true, false):
		t += " " + l.text
	return t.strip_edges().replace("\n", " ")


## Koniec hry a skutočná aktualizácia do skúšky nepatria.
func _zakazane(x: Node) -> bool:
	var t := _text(x)
	return t.contains(JZ.t("Ukončiť hru")) or t.contains("Ukončiť hru") or t.contains(JZ.t("Aktualizovať")) or t.contains("Aktualizovať")


func _ovladace() -> Array:
	var plocha: Rect2 = hra.get_viewport().get_visible_rect()
	return _strom().root.find_children("*", "Control", true, false).filter(func(c):
		if not (c is BaseButton or c is Range or c is LineEdit) or not c.is_visible_in_tree() or c is BaseButton and c.disabled:
			return false
		return plocha.has_point(c.get_global_rect().get_center()) and not _zakazane(c))


## Náhodný bod obrazovky, ale nie na tlačidle, ktoré hru ukončí.
func _bod(vk: Rect2) -> Vector2:
	for i in 20:
		var p := Vector2(r.randf() * vk.size.x, r.randf() * vk.size.y)
		if not _strom().root.find_children("*", "BaseButton", true, false).any(func(b): return b.is_visible_in_tree() and b.get_global_rect().grow(4.0).has_point(p) and _zakazane(b)):
			return p
	return Vector2(3, 3)


func _zije() -> String:
	var ui = hra.ui
	if ui == null:
		return "bez rozhrania"
	if hra.fotak and hra.fotak.zapnuty:
		return "foto"
	if ui.get("uvod") and is_instance_valid(ui.uvod) and ui.uvod.visible:
		return "úvod"
	if hra._spustam:
		return "načítava"
	if ui.menu.visible:
		return "menu"
	if ui._dlg_bezi:
		return "dialóg"
	if ui.obr and ui.obr.visible:
		return "obrazovka"
	if ui.batoh_okno and ui.batoh_okno.visible:
		return "batoh"
	if ui._mapa_okno and ui._mapa_okno.visible:
		return "mapa"
	if ui.v_hre():
		return "hra" if hra.hrac and hra.hrac.aktivny else "hra stojí"
	return "neznámy stav"


## Z každého stavu sa dá dostať späť do hry alebo do menu. Keď nie, hráč by musel hru zavrieť.
func _navrat() -> void:
	_pusti_vsetko()
	var t0 := Time.get_ticks_msec()
	var snimok := 0
	var cesta: Array = []
	while true:
		await _snimky(10)
		snimok += 10
		var s := _zije()
		if cesta.is_empty() or cesta[-1] != s:
			cesta.append(s)
		if s == "hra":
			await _ide_hrat()
			return
		if s == "menu":
			return
		if s in ["obrazovka", "batoh", "mapa", "foto"]:
			_klaves(KEY_ESCAPE, true)
			_klaves(KEY_ESCAPE, false)
		elif s in ["dialóg", "úvod"]:
			_klaves(KEY_ENTER, true)
			_klaves(KEY_ENTER, false)
		if snimok > 3600 and Time.get_ticks_msec() - t0 > 60000:
			zle += 1
			print("OPICA ZLE: hra visí, stavy %s (paused=%s aktivny=%s zamok=%s kap=%s dedina=%s)\n    predtým: %s" % [cesta.slice(-6), _strom().paused, hra.hrac and hra.hrac.aktivny, hra.zamok, hra.kap_i, hra.v_dedine, " | ".join(posledne)])
			if hra.fotak.zapnuty:
				hra.fotak._foti = false
				hra.fotak.vypni()
			hra.ui.ukaz_menu(hra.kapitoly)
			return


## V hre musí ísť chodiť, otáčať sa a ruky nesmú ostať zamknuté po nedokončenej činnosti.
func _ide_hrat() -> void:
	var hr = hra.hrac
	var kym := 0
	while hra.zamok and kym < 900 and _zije() == "hra":
		await _snimky(5)
		kym += 5
	if hra.zamok and _zije() == "hra":
		zle += 1
		print("OPICA ZLE: ruky ostali zamknuté\n    predtým: ", " | ".join(posledne))
		hra.zamok = false
	var naj := 0.0
	for smer in ["vpred", "vzad", "vlavo", "vpravo"]:
		if not is_instance_valid(hr) or _zije() != "hra":
			return
		var od: Vector3 = hr.global_position
		Input.action_press(smer)
		var ide := 0.0
		while ide < 0.33:
			await _strom().process_frame
			ide += hra.get_process_delta_time()
		Input.action_release(smer)
		if is_instance_valid(hr):
			naj = maxf(naj, Vector2(hr.global_position.x - od.x, hr.global_position.z - od.z).length())
	if naj < 0.05 and _zije() == "hra" and is_instance_valid(hr):
		zle += 1
		print("OPICA ZLE: hráč sa nepohne (pozícia %s, aktivny=%s, kap=%s)\n    predtým: %s" % [hr.global_position, hr.aktivny, hra.kap_i, " | ".join(posledne)])
	if absf(hr.global_position.y) > 3.0:
		zle += 1
		print("OPICA ZLE: hráč je mimo podlahy ", hr.global_position)


## --opica_dorob: občas kapitolu dokončí, aby sa klikalo aj do osláv, záverečného rozhovoru, hodnotenia a odchodu do dediny.
func _dorob() -> void:
	_krok("dokončí kapitolu %d" % (hra.kap_i + 1))
	var izba = hra.miestnost
	for id in izba.kontajnery:
		if not izba.kontajnery[id]["otvoreny"]:
			await hra._otvor(izba.kontajnery[id])
	for druh in ["predmet", "miesto"]:
		for c in hra.klik.duplicate():
			if hra.miestnost != izba:
				return
			if c["druh"] == druh and is_instance_valid(c["uzol"]):
				if druh == "predmet":
					await hra._zober(c)
				else:
					hra.sel = c["m"]["acc"]
					if hra.inv.get(hra.sel, 0) > 0:
						await hra._montuj(c["m"])
	var ma: bool = hra.miestnost == izba and not hra.hotovo and hra.k.has("panelMounts") or hra.k.has("wires")
	for p in hra.k.get("panelMounts", []):      # niečo mohol predtým zahodiť na zem
		ma = ma and int(hra.inv.get(p, 0)) >= hra.k["panelMounts"].count(p)
	if ma and hra.miestnost == izba and not hra.hotovo:
		await hra._vyries()
	pocty["dokončené" if hra.hotovo else "nedokončené"] = int(pocty.get("dokončené" if hra.hotovo else "nedokončené", 0)) + 1


## --opica_spolu=h / g: dvaja nezbední hráči v jednej hre. Kto odíde, o chvíľu sa vráti; občas vypadne internet.
func _spolu(i: int) -> void:
	var S = hra.siet
	if not S.zapnute():
		if i % 25 == 0:
			if str(hra.argy["opica_spolu"]) == "h" and S.obnovuje_sa():
				pass      # hostiteľ počká, kým sa spojenie obnoví
			elif str(hra.argy["opica_spolu"]) == "h":
				var kap := r.randi() % 5
				_krok("zakladá hru, kapitola %d" % (kap + 1))
				S.zaloz(kap, "TEST1", hra.argy.has("opica_porucha") and r.randf() < 0.8)      # (nočná porucha pre dvojicu)
			elif not S.obnovuje_sa():
				_krok("pripája sa")
				S.pripoj("TEST1")
			elif r.randf() < 0.3:
				_krok("nečaká na spojenie: odíde do menu a pripojí sa kódom")
				S.odpoj()
				hra.ui.ukaz_menu(hra.kapitoly)
				S.pripoj("TEST1")
	elif r.randf() < 0.012 and S.ws != null:
		_krok("vypadol internet")
		S.ws.close()
	if S.druhy >= 2:
		pocty["spolu"] = int(pocty.get("spolu", 0)) + 1


func spusti(h, krokov: int, seed_: int) -> void:
	hra = h
	vela = hra.argy.has("opica_tahy")
	r.seed = seed_
	seed(seed_)
	OS.add_logger(strazca)
	if hra.argy.has("opica_od"):
		var od := int(hra.argy["opica_od"])
		if hra.argy.has("opica_porucha"):
			hra.spusti_poruchu(od, int(hra.argy["opica_porucha"]))
		elif od >= 0:
			hra.spusti(od, false)
		else:
			hra.spusti_dedinu(-1)
	else:
		hra.ui.ukaz_uvod()
	var vk: Rect2 = hra.get_viewport().get_visible_rect()
	var klavesy: Array = Klavesy.mapa.values().map(func(x): return int(x)).filter(func(x): return x > 0) + [KEY_ESCAPE, KEY_ESCAPE, KEY_ENTER, KEY_SPACE, KEY_TAB, KEY_F11, KEY_F2, KEY_BACKSPACE, KEY_DELETE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_N, KEY_V, KEY_C, KEY_G, KEY_Z, KEY_0, KEY_9]
	nervozna = hra.argy.has("opica_nervozna")
	var pred_pam := OS.get_static_memory_usage() / 1048576.0
	for i in krokov:
		if hra.argy.has("opica_spolu"):
			_spolu(i)
		if hra.argy.has("opica_dorob") and i % 60 == 30 and _zije() == "hra" and hra.v_kapitole and not hra.hotovo and hra.porucha.is_empty() and hra.kable.is_empty():
			await _dorob()
		var a := r.randf()
		var stav := _zije()
		vk = hra.get_viewport().get_visible_rect()
		pocty[stav] = int(pocty.get(stav, 0)) + 1
		if stav == "hra" and a < 0.45:
			# v hre má zmysel hlavne mieriť na veci a používať ich
			var c = _ciel()
			if c != null:
				_krok("mieri na %s a klikne" % c[0])
				hra._pozri_na(c[1], 0.0)
				await _snimky(2)
				_mys(vk.get_center(), MOUSE_BUTTON_LEFT, true, 1)
				await _snimky(1 + r.randi() % 3)
				_mys(vk.get_center(), MOUSE_BUTTON_LEFT, false)
				await _este_raz(vk.get_center(), MOUSE_BUTTON_LEFT)
			else:
				a = 0.6
		elif a < 0.42:
			var o := _ovladace()
			if not o.is_empty():
				var c: Control = o[r.randi() % o.size()]
				var p := c.get_global_rect().get_center()
				_krok("klik na „%s“ (%s)" % [_text(c).left(40), c.get_class()])
				if c is Slider:
					p.x = c.get_global_rect().position.x + c.size.x * r.randf()
				_pohyb(p, Vector2.ONE)
				_mys(p, MOUSE_BUTTON_LEFT, true, 1)
				await _snimky(r.randi() % 3)
				_mys(p, MOUSE_BUTTON_LEFT, false)
				await _este_raz(p, MOUSE_BUTTON_LEFT)
		elif a < 0.50:
			var p := _bod(vk)
			var t: int = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE][r.randi() % 4]
			_krok("klik %d na %s" % [t, p.round()])
			_pohyb(p, Vector2.ONE)
			_mys(p, t, true, 1)
			await _snimky(r.randi() % 2)
			_mys(p, t, false)
			await _este_raz(p, t)
		elif a < 0.58:
			# ťahanie: žily, páčky, posuvníky
			var o := _ovladace()
			var p: Vector2 = o[r.randi() % o.size()].get_global_rect().get_center() if not o.is_empty() and r.randf() < 0.4 else _bod(vk)
			var q := _bod(vk)
			_krok("ťahá z %s na %s" % [p.round(), q.round()])
			_mys(p, MOUSE_BUTTON_LEFT, true, 1)
			for x in 4:
				_pohyb(p.lerp(q, (x + 1) / 4.0), (q - p) / 4.0, 1)
				await _snimky(1)
			if r.randf() < 0.9:
				_mys(q, MOUSE_BUTTON_LEFT, false)
		elif a < 0.84:
			var kl: int = klavesy[r.randi() % klavesy.size()]
			if kl == KEY_ESCAPE and stav == "hra" and r.randf() < 0.6:
				kl = KEY_W
			_krok("kláves %s" % OS.get_keycode_string(kl))
			_klaves(kl, true)
			if r.randf() < 0.75:
				await _snimky(r.randi() % 12)
				_klaves(kl, false)
			await _este_raz(Vector2.ZERO, 0, kl)
		elif a < 0.88:
			var t: int = [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN][r.randi() % 2]
			_krok("koliesko")
			for x in r.randi_range(1, 5):
				_mys(vk.get_center(), t, true)
				_mys(vk.get_center(), t, false)
		elif a < 0.92:
			_krok("rozhliada sa")
			for x in 5:
				_pohyb(vk.get_center(), Vector2(r.randf_range(-300, 300), r.randf_range(-120, 120)))
				await _snimky(1)
		elif a < 0.945:
			var tl: int = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER][r.randi() % 12]
			_krok("ovládač %d" % tl)
			var ov = hra.get_node_or_null("Ovladac")
			if ov and tl == JOY_BUTTON_A:
				ov._najdi_kurzor()
				if _strom().root.find_children("*", "BaseButton", true, false).any(func(b): return b.is_visible_in_tree() and b.get_global_rect().grow(4.0).has_point(ov._kurzor) and _zakazane(b)):
					ov = null      # kurzor práve stojí na „Ukončiť hru“
			if ov:
				ov._stlac(tl)
				await _snimky(2)
				ov._pusti(tl)
		elif a < 0.965:
			_krok("okno stratí a získa zameranie")
			_strom().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			await _snimky(r.randi() % 20)
			_strom().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		elif a < 0.975:
			_krok("mení veľkosť okna")
			hra.get_window().size = [Vector2i(1280, 720), Vector2i(800, 600), Vector2i(2560, 1080), Vector2i(640, 360), Vector2i(1024, 768)][r.randi() % 5]
		else:
			_krok("čaká")
			await _snimky(r.randi_range(20, 200))
		await _snimky(r.randi() % 4)
		# väčšinou počká, kým sa dom načíta; inak by sa do hry skoro nikdy nedostal
		if hra._spustam and r.randf() < 0.8:
			var c0 := Time.get_ticks_msec()
			while hra._spustam and Time.get_ticks_msec() - c0 < 60000:
				await _snimky(5)
			if hra._spustam:
				zle += 1
				print("OPICA ZLE: načítavanie sa neskončilo\n    predtým: ", " | ".join(posledne))
		_hlas()
		if i % 60 == 59:
			await _navrat()
			_hlas()
			if _zije() == "menu" and r.randf() < 0.75:
				# z menu rovno do náhodného domu, nech sa neskúša len menu
				var kam := r.randi_range(0, hra.kapitoly.size() - 1)
				if hra.argy.has("opica_dokonci"):
					await _spat_do_domu()
					continue
				if r.randf() < 0.3:
					_krok("ide do dediny")
					hra.ui.menu.visible = false
					hra.spusti_dedinu(r.randi_range(-1, hra.kapitoly.size() - 1), r.randf() < 0.5)
					continue
				_krok("spustí kapitolu %d" % (kam + 1))
				if not hra.vybera_hostitel():
					hra.ui.menu.visible = false      # (hosťovi ostane menu otvorené, dom vyberá hostiteľ)
				if hra.argy.has("opica_spolu"):
					hra.vstup(kam, r.randf() < 0.3)      # (ako kartou kapitoly z menu)
				else:
					hra.spusti(kam, r.randf() < 0.3)      # bez čakania: úvodný rozhovor musí niekto odklikať
	await _navrat()
	_hlas()
	print("OPICA HOTOVO kroky=%d hlásení=%d zle=%d stavy=%s pamäť %.0f -> %.0f MB, objektov %d, sirôt %d" % [krokov, chyb, zle, pocty, pred_pam, OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	if hra.argy.has("opica_dokonci"):
		# po všetkom vyčíňaní sa musí dať kapitola či porucha dokončiť, aj keď z nej medzitým odišiel a vrátil sa
		if hra.fotak.zapnuty:
			hra.fotak.vypni()
		if _zije() != "hra" or hra.v_dedine or hra.kap_i != int(hra.argy["opica_od"]) or not hra.v_kapitole:
			await _spat_do_domu()
		await _navrat()
		hra.samo._skuska = true      # pod snímačom sa odteraz akoby stále niekto hýbal
		await hra._dokonci_po_chaose()
		_hlas()
	if hra.argy.has("opica_zhoda"):
		await _zhoda()
	for k in videne:
		if videne[k] > 1:
			print("OPICA opakované %d×: %s" % [videne[k], k])
	OS.remove_logger(strazca)
	Node.print_orphan_nodes()


## --opica_zhoda=cesta: po vyčíňaní vo dvojici (a výpadkoch) musia mať obaja rovnaký dom, a keď hosť odíde, hostiteľ ho musí
## vedieť dokončiť sám. Obaja na seba čakajú cez súbory cesta_h1, cesta_g1…
func _zhoda() -> void:
	var S = hra.siet
	var c := str(hra.argy["opica_zhoda"])
	var ja := str(hra.argy["opica_spolu"])
	var on := "g" if ja == "h" else "h"
	var znacka := func(n: int): FileAccess.open("%s_%s%d" % [c, ja, n], FileAccess.WRITE).store_string("x")
	var pockaj := func(podm: Callable, ms: int) -> bool:
		var c0 := Time.get_ticks_msec()
		while not podm.call() and Time.get_ticks_msec() - c0 < ms:
			if hra.ui._dlg_bezi:
				hra.ui.dalej.emit()
			await _snimky(2)
		return podm.call()
	if hra.fotak.zapnuty:
		hra.fotak.vypni()
	znacka.call(1)
	await pockaj.call(func(): return FileAccess.file_exists("%s_%s1" % [c, on]), 400000)
	if S.kod != "TEST1":      # (mohol sa v čakárni naklikať aj do inej hry)
		S.odpoj()
		if ja == "g":
			S.pripoj("TEST1")
		else:
			S.zaloz(r.randi() % 5, "TEST1")
	var spolu: bool = await pockaj.call(func(): return S.druhy >= 2, 90000)
	if not spolu and ja == "g":      # hostiteľ hru medzitým založil odznova
		S.odpoj()
		S.pripoj("TEST1")
		spolu = await pockaj.call(func(): return S.druhy >= 2, 30000)
	await pockaj.call(func(): return false, 6000)
	if ja == "h" and (not hra.v_kapitole or hra.v_dedine or hra.miestnost == null):
		hra.ui.menu.visible = false
		hra.spusti_spolocne(r.randi() % 5)
	await pockaj.call(func(): return not hra._spustam and hra.v_kapitole and hra.miestnost != null, 60000)
	await _navrat()
	await pockaj.call(func(): return false, 25000)
	print("ZHODA %s spolu=%s kap=%d por=%s v_kap=%s stav=%s hotovo=%s ja=%s on=%s" % [ja, S.druhy >= 2, hra.kap_i + 1, hra.porucha.get("n"), hra.v_kapitole, S.ZH.otlacok(S.ZH.plocho(hra.stav_slovnik())).left(12), hra.hotovo, hra.inv, S.stav_druheho.get("inv")])
	znacka.call(2)
	await pockaj.call(func(): return FileAccess.file_exists("%s_%s2" % [c, on]), 60000)
	if ja == "g":
		S.odpoj()
		await pockaj.call(func(): return false, 1500)
		return
	await pockaj.call(func(): return S.druhy < 2 and S._cakajuce.is_empty() and S.stav_druheho.is_empty(), 60000)
	await pockaj.call(func(): return false, 2000)
	hra.samo._skuska = true
	if not hra.hotovo:
		await hra._dokonci_po_chaose()
	print("ZHODA dokončené=%s kap=%d por=%s" % [hra.hotovo, hra.kap_i + 1, hra.porucha.get("n")])
	_hlas()


func _spat_do_domu() -> void:
	var n := int(hra.argy["opica_od"])
	_krok("vráti sa do domu %d" % (n + 1))
	hra.ui.menu.visible = false
	while hra._spustam:
		await _snimky(1)
	if hra.argy.has("opica_porucha"):
		hra.spusti_poruchu(n)
	else:
		hra.vstup(n, false)
	var kym := 0
	while kym < 3000 and (_zije() != "hra" or hra.zamok):      # úvod poruchy treba odklikať
		if hra.ui._dlg_bezi:
			hra.ui.dalej.emit()
		await _snimky(1)
		kym += 1
	if kym >= 3000:
		zle += 1
		print("OPICA ZLE: po návrate do domu sa nedá hrať, stav %s\n    predtým: %s" % [_zije(), " | ".join(posledne)])


## Náhodná vec, s ktorou sa dá niečo robiť: [názov, bod v priestore].
func _ciel() -> Variant:
	var kand: Array = hra.klik.filter(func(c): return is_instance_valid(c["uzol"]) and c["uzol"].is_inside_tree() and c["uzol"].is_visible_in_tree())
	if kand.is_empty():
		return null
	var c: Dictionary = kand[r.randi() % kand.size()]
	var u: Node3D = c["uzol"]
	var bod: Vector3 = u.global_position
	# postaví sa na dosah, ak sa tam dá
	var hr = hra.hrac
	var smer := Vector3(hr.global_position.x - bod.x, 0, hr.global_position.z - bod.z)
	if smer.length() > 1.6:
		var p := bod + smer.normalized() * 1.2
		var t := Transform3D(hr.global_basis, Vector3(p.x, hr.global_position.y, p.z))
		if not hr.test_move(t, Vector3(0, 0.01, 0)):
			hr.global_position = t.origin
	return ["%s %s" % [c["druh"], str(c.get("id", c.get("t", "")))], bod]


## --vydrz=kôl: dookola všetky domy a dedina. Pamäť, objekty ani uzly nesmú z kola na kolo rásť.
func vydrz(h, kol: int) -> void:
	hra = h
	var zoznam: Array = range(hra.kapitoly.size()) + [-1]
	if hra.argy.has("opica_od"):
		zoznam = Array(str(hra.argy["opica_od"]).split(",")).map(func(x): return int(x))
	var kola: Array = []
	for kolo in kol:
		for i in zoznam:
			hra.ui.menu.visible = false
			if i < 0:
				await hra.spusti_dedinu(4)
			else:
				await hra.spusti(i, false)
			await _snimky(20)
			if i >= 0:
				# trocha života: rada, otvorenie rozvádzača, batoh, prepnutie čelovky
				hra.ui.obr.otvor_panel()
				await _snimky(4)
				hra.ui.obr.zavri()
				hra.ui.ukaz_batoh()
				await _snimky(4)
				hra.ui.zavri_batoh()
				hra.hrac.prepni_lampu()
				hra.prepni_radu()
				await _snimky(4)
			if hra.argy.has("vypis"):
				print("  scéna %d: %s RSS %d MB" % [i, _miery(), _rss()])
		if hra.v_dedine:
			await hra.spusti(0, false)
		hra.ui.ukaz_menu(hra.kapitoly)
		await _snimky(60)
		var x := _miery()
		kola.append(x)
		print("VYDRZ kolo %d: %s" % [kolo + 1, x])
	print("VYDRZ HOTOVO")


func _miery() -> Dictionary:
	return {"pamäť MB": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1), "textúry MB": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1),
		"siete MB": snappedf(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, 0.1), "video MB": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"objekty": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "uzly": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"zdroje": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "siroty": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))}


## Skutočná pamäť celého procesu (iba Linux).
func _rss() -> int:
	var f := FileAccess.open("/proc/self/statm", FileAccess.READ)
	if f == null:
		return -1
	var b := f.get_line().split(" ")
	return int(int(b[1]) * 4096.0 / 1048576.0) if b.size() > 1 else -1


## --prepinaj=kôl: počas hry (v izbách aj v dedine) mení kvalitu, rozlíšenie, okno, celú obrazovku, jazyk, minimalizuje a zmenšuje
## okno na nezmyselné rozmery. Hra nesmie nič hlásiť, zamrznúť ani nechať rásť pamäť.
func prepinaj(h, kol: int) -> void:
	hra = h
	OS.add_logger(strazca)
	vela = hra.argy.has("opica_tahy")
	r.seed = int(hra.argy.get("seed", "1"))
	var okno: Window = hra.get_window()
	var povodne := okno.size
	var domy: Array = Array(str(hra.argy.get("opica_od", "1,-1,8")).split(",")).map(func(x): return int(x))
	for kolo in kol:
		var i: int = domy[kolo % domy.size()]
		hra.ui.menu.visible = false
		if hra.argy.has("kapitola") or hra.argy.has("dedina"):
			i = hra.kap_i      # skúša sa v scéne, v ktorej hra začala
		elif i < 0:
			await hra.spusti_dedinu(4)
		else:
			await hra.spusti(i, false)
		_krok("scéna %d" % i)
		await _snimky(4)
		for x in (6 if hra.v_dedine and hra.argy.has("len_kvalita") else 14):
			var N: Dictionary = hra.nastavenia
			match x % 4 if hra.argy.has("len_kvalita") else (x if x < 4 else r.randi() % 12):
				0, 1, 2, 3, 4:
					N["kvalita"] = ([3, 0, 2, 1][x % 4]) if x < 4 or hra.argy.has("len_kvalita") else r.randi() % 4
					_krok("kvalita %d" % N["kvalita"])
				5:
					N["mierka3d"] = [1.0, 0.85, 0.7, 0.55][r.randi() % 4]
					_krok("rozlíšenie %.2f" % N["mierka3d"])
				6:
					hra.prepni_celu()
					_krok("celá obrazovka %s" % N["cela"])
				7:
					okno.size = [Vector2i(200, 120), Vector2i(64, 64), Vector2i(900, 200), Vector2i(120, 500), povodne][r.randi() % 5]
					_krok("okno %s" % okno.size)
				8:
					okno.mode = Window.MODE_MINIMIZED
					_krok("minimalizované")
					await _snimky(6)
					okno.mode = Window.MODE_WINDOWED
				9:
					N["jas"] = r.randf_range(0.6, 1.8)
					N["fov"] = r.randf_range(50, 80)
					_krok("jas a uhol")
				10:
					hra.zmen_jazyk(["sk", "cs", "de", "en", "pl", "hu"][r.randi() % 6])
					_krok("jazyk")
				11:
					hra.ui.ukaz_pauzu()
					hra.ui.ukaz_nastavenia(true)
					await _snimky(3)
					hra.ui.pokracuj()
					_krok("nastavenia z pauzy")
			hra.pouzi_nastavenia()
			await _snimky(4)
			_hlas()
			if vela:
				var m := _miery()
				print("    video %.0f MB, textúry %.0f, siete %.0f, RSS %d MB" % [m["video MB"], m["textúry MB"], m["siete MB"], _rss()])
		okno.size = povodne
		await _snimky(3)
		_hlas()
		print("PREPINAJ kolo %d scéna %d %s RSS %d MB" % [kolo + 1, i, _miery(), _rss()])
	print("PREPINAJ HOTOVO hlásení=%d" % chyb)


## --stoj=minút: hráč len stojí (v menu, v izbe, v dedine, v rozrobenej poruche). Pamäť ani počet objektov nesmú rásť a nič nesmie hlásiť chybu.
func stoj(h, minut: int) -> void:
	hra = h
	OS.add_logger(strazca)
	for kde in ["menu", 4, -1, 8, "porucha"]:
		hra.ui.menu.visible = false
		if kde is String and kde == "menu":
			hra.ui.ukaz_menu(hra.kapitoly)
		elif kde is String:
			await hra.spusti_poruchu(4, 3)
		elif kde < 0:
			await hra.spusti_dedinu(4)
		else:
			await hra.spusti(kde, false)
		_krok("stojí: %s" % kde)
		await _snimky(120)
		var a := _miery()
		var cas := 0.0
		while cas < minut * 60.0:
			await _strom().process_frame
			cas += hra.get_process_delta_time()
			if hra.ui._dlg_bezi:
				hra.ui.dalej.emit()
		_hlas()
		var b := _miery()
		print("STOJ %s: %d min, pamäť %.1f -> %.1f MB, objekty %d -> %d, uzly %d -> %d, siroty %d" % [kde, minut, a["pamäť MB"], b["pamäť MB"], a["objekty"], b["objekty"], a["uzly"], b["uzly"], b["siroty"]])
	print("STOJ HOTOVO hlásení=%d" % chyb)
