extends RefCounted
## Natáčanie traileru: zábery hry cez --write-movie (pevný počet snímok za sekundu, takže
## pohyb aj animácie sú plynulé, aj keď sa jedna snímka počíta niekoľko sekúnd).
## --trailer=<sekvencia>: jedna sekvencia natočí viac záberov za sebou. Každý záber vypíše
## „TRAILER ZAC_<záber> snimka=N“ a „TRAILER KON_<záber> snimka=N“ – podľa toho sa strihá.

const PST := preload("res://skripty/postava.gd")
const EL := preload("res://skripty/elektrina.gd")
const JZ := preload("res://skripty/jazyk.gd")

var hra
var kam: Camera3D = null
var kurzor: Kurzor = null


## Šípka myši pre zábery obrazovky zapájania (ťahanie žíl sa robí v kóde, tak ju kreslíme sami).
class Kurzor extends Control:
	var stlaceny := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(36, 44)

	func _draw() -> void:
		var s := 0.88 if stlaceny else 1.0
		var b := PackedVector2Array([Vector2(0, 0), Vector2(0, 27), Vector2(7, 21), Vector2(12, 32), Vector2(17, 30), Vector2(12, 19.5), Vector2(21, 19.5)])
		for i in b.size():
			b[i] *= s * 1.25
		var tien := PackedVector2Array()
		for v in b:
			tien.append(v + Vector2(2, 3))
		draw_colored_polygon(tien, Color(0, 0, 0, 0.35))
		draw_colored_polygon(b, Color(1, 1, 1))
		var o := b.duplicate()
		o.append(b[0])
		draw_polyline(o, Color(0.06, 0.07, 0.09), 2.2, true)


func _init(h) -> void:
	hra = h


func _strom():
	return hra.get_tree()


func znacka(meno: String) -> void:
	print("TRAILER ", meno, " snimka=", Engine.get_frames_drawn())


func skry_rozhranie(aj_ruky := true) -> void:
	for c in hra.get_children():
		if c is CanvasLayer:
			c.visible = false
	hra.ui.visible = false
	for zn in _strom().root.find_children("Znacka", "", true, false):
		zn.visible = false
	if hra.hrac and hra.hrac.ruky:
		hra.hrac.ruky.visible = not aj_ruky


## Rozhranie viditeľné len s obrazovkami (zapojenie, mapa) – bez zameriavača a nápovied.
func ukaz_len_obrazovky() -> void:
	hra.ui.visible = true
	for c in hra.ui.get_children():
		if c is CanvasItem and c != hra.ui.obr and c != hra.ui.get("_mapa_okno"):
			c.visible = false


func vlastna_kamera(fov := 52.0) -> void:
	if kam == null:
		kam = Camera3D.new()
		kam.far = 320.0
		kam.near = 0.05
		hra.add_child(kam)
	kam.fov = fov
	kam.current = true
	if hra.hrac:
		hra.hrac.set_physics_process(false)
		hra.hrac.aktivny = false


func hracova_kamera() -> void:
	if kam:
		kam.current = false
	hra.hrac.kamera.current = true


func cakaj(s: float) -> void:
	var t := 0.0
	while t < s:
		await _strom().process_frame
		t += hra.get_process_delta_time()


## Kvalita natáčania: Ultra (GI, odrazy, tiene), 3D obraz v 67 % rozlíšenia doostrí FSR 2
## na plných 1920×1080; objemová hmla a tiene v kútoch o stupeň nižšie (takmer bez rozdielu
## v obraze, snímka je o ~12 % rýchlejšia).
func _kvalita(mierka := -1.0) -> void:
	var vp: Viewport = hra.get_viewport()
	vp.scaling_3d_scale = mierka if mierka > 0.0 else float(hra.argy.get("tr_mierka", "0.62"))
	vp.mesh_lod_threshold = 1.0
	if int(hra.argy.get("kvalita", "3")) >= 3:
		var R := RenderingServer
		R.environment_set_volumetric_fog_volume_size(64, 64)
		R.environment_set_ssao_quality(R.ENV_SSAO_QUALITY_HIGH, true, 0.5, 2, 50.0, 300.0)
		R.environment_set_ssil_quality(R.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50.0, 300.0)


## Po strihu (nová poloha kamery) sa časové vyhladenie, GI aj hmla chvíľu ustaľujú.
func usadit(s := 0.45) -> void:
	await cakaj(s)


## Let kamery cez body [[pozícia, cieľ pohľadu], …] za `trvanie` sekúnd (Catmull-Rom).
func let(body: Array, trvanie: float, plynulo := 0.3, sledovat := Callable()) -> void:
	var t := 0.0
	while t < trvanie:
		var x := t / trvanie
		_poloz(body, lerpf(x, smoothstep(0.0, 1.0, x), plynulo), sledovat, x)
		await _strom().process_frame
		t += hra.get_process_delta_time()


func _poloz(body: Array, u: float, sledovat := Callable(), x := 0.0) -> void:
	var f := u * (body.size() - 1)
	var i := mini(int(f), body.size() - 2)
	var lt := f - i
	var p := _cr(body, i, lt, 0)
	var c := _cr(body, i, lt, 1)
	if sledovat.is_valid():
		c = sledovat.call(c, x)
	kam.global_position = p
	if not p.is_equal_approx(c):
		kam.look_at(c, Vector3.UP)


func _cr(b: Array, i: int, t: float, k: int) -> Vector3:
	var p0: Vector3 = b[maxi(i - 1, 0)][k]
	var p1: Vector3 = b[i][k]
	var p2: Vector3 = b[i + 1][k]
	var p3: Vector3 = b[mini(i + 2, b.size() - 1)][k]
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


## Hráč (prvá osoba s rukami) sa plynulo otočí na cieľ.
func otoc_hraca(ciel: Vector3, trvanie: float) -> void:
	var h = hra.hrac
	var y0: float = h.yaw
	var p0: float = h.pitch
	var d: Vector3 = ciel - h.kamera.global_position
	var y1 := atan2(-d.x, -d.z)
	var p1 := atan2(d.y, Vector2(d.x, d.z).length())
	var t := 0.0
	while t < trvanie:
		var u := smoothstep(0.0, 1.0, t / trvanie)
		h.yaw = lerp_angle(y0, y1, u)
		h.pitch = lerpf(p0, p1, u)
		h._otoc()
		await _strom().process_frame
		t += hra.get_process_delta_time()


func natoc(sekvencia: String) -> void:
	Engine.time_scale = 1.0
	# hudba hry by sa v strihu bila s hudbou traileru – nahrávajú sa len zvuky hry
	if hra.zv and hra.zv.hudba:
		hra.zv.hudba.stop()
		hra.zv.hudba.volume_db = -80.0
	_kvalita()
	_ticho_v_dedine()
	if hra.miestnost and "blesk_cas" in hra.miestnost:
		hra.miestnost.blesk_cas = 9999.0   # blesky len vtedy, keď ich záber chce
	await cakaj(0.4)
	match sekvencia:
		"dedina0":
			await _nebo()
			await _ulica()
			await _lampa()
			await _dom()
			await _dvere()
			await _rozsvietenie("tma")
		"dedina12":
			await _stromcek()
			await _auto()
			await _hodiny()
			await _rozsvietenie("svetlo")
			await _dedina()
		"dedina1":
			await _von()
			await _mapa()
		"izba1":
			await _celovka()
			await _izba()
			await _zasah()
		"zapojenie":
			await _zapojenie()
		"zapni":
			await _zapni()
		"kap":
			await _kap_zapni()
		"kamarat":
			await _kamarat()
		"postavy":
			await _postavy()
		"staticky":
			await _staticky()
		"meranie":
			await _meranie_vykonu()
		_:
			print("TRAILER chyba: neznáma sekvencia ", sekvencia)
	await cakaj(0.2)


# --- dedina ----------------------------------------------------------------------

func _ticho_v_dedine() -> void:
	# zvon odbíja, len keď to chce záber (inak by sa náhodne ozýval pod hudbou)
	if hra.get("v_dedine"):
		hra._zvon_cakaj = 0
		hra._zvon_cas = 0.0
		hra._zvon_dalsi = 0.0


func _auto_stranou() -> void:
	# auto nereaguje na (skrytého) hráča – na zábere jazdí samo
	var d = hra.miestnost
	if d and "_auto_hrac_test" in d:
		d._auto_hrac_test = Vector3(0, 0, 400)


func _auto_start(x: float, smer: float, v := 9.0) -> void:
	var d = hra.miestnost
	d._auto_smer = smer
	d._auto_pauza = 0.0
	d._auto_x = x
	d._auto_v = v
	d._auto.visible = true
	if d._auto_motor and d._auto_motor.stream:
		d._auto_motor.play()


func _auto_skry() -> void:
	var d = hra.miestnost
	d._auto_x = 900.0
	d._auto_v = 0.0
	d._auto_pauza = 9999.0


func _dedina_zaber(fov: float) -> void:
	skry_rozhranie()
	vlastna_kamera(fov)
	_auto_stranou()


## Od mesiaca nad strechami dole na námestie s kostolom a stromčekom.
func _nebo() -> void:
	_dedina_zaber(50.0)
	_auto_skry()
	var mesiac := Vector3(-0.35, 0.29, -0.89).normalized()
	var start := Vector3(15.0, 1.6, 3.0)
	var body := [
		[start, start + mesiac * 30.0 + Vector3(0, 6.0, 0)],
		[Vector3(14.0, 2.4, 4.2), Vector3(8.0, 7.0, -20.0)],
		[Vector3(13.0, 3.4, 5.6), Vector3(12.5, 3.2, -18.0)],
	]
	_poloz(body, 0.0)
	await usadit(0.6)
	znacka("ZAC_nebo")
	await let(body, 5.4, 0.55)
	znacka("KON_nebo")


func _ulica() -> void:
	_dedina_zaber(55.0)
	_auto_skry()
	# od hviezd nadol na tabuľu obce a pomaly do dediny
	var body := [
		[Vector3(-95.0, 1.5, 3.6), Vector3(-86.0, 14.0, -2.0)],
		[Vector3(-91.5, 1.55, 3.1), Vector3(-70.0, 3.0, -0.5)],
		[Vector3(-86.0, 1.65, 2.4), Vector3(-55.0, 2.6, -1.0)],
		[Vector3(-80.0, 1.75, 1.8), Vector3(-40.0, 2.6, -1.5)],
	]
	_poloz(body, 0.0)
	await usadit()
	znacka("ZAC_ulica")
	await let(body, 5.4, 0.45)
	znacka("KON_ulica")


## Lampa na ulici bliká – po búrke nejde všetko, ako má.
func _lampa() -> void:
	_dedina_zaber(46.0)
	var d = hra.miestnost
	var body := [
		[Vector3(-38.4, 1.05, 2.2), Vector3(-41.6, 7.6, -3.0)],
		[Vector3(-39.2, 1.25, 1.0), Vector3(-41.8, 7.9, -3.4)],
	]
	_poloz(body, 0.0)
	await usadit()
	znacka("ZAC_lampa")
	var t := 0.0
	var blikla := false
	while t < 2.9:
		if t >= 0.5 and not blikla and "_blik_dalsia" in d:
			d._blik_dalsia = d._cas   # zablikaj hneď
			blikla = true
		if blikla and t < 2.0 and "_blik_do" in d:
			d._blik_do = maxf(d._blik_do, d._cas + 0.2)
		_poloz(body, smoothstep(0.0, 1.0, t / 2.9))
		await _strom().process_frame
		t += hra.get_process_delta_time()
	znacka("KON_lampa")


func _dom() -> void:
	_dedina_zaber(50.0)
	var body := [
		[Vector3(-28.5, 1.62, 4.3), Vector3(-36.0, 3.2, -12.0)],
		[Vector3(-32.0, 1.62, 2.0), Vector3(-36.0, 2.6, -10.0)],
		[Vector3(-34.6, 1.6, -1.6), Vector3(-36.0, 2.2, -9.3)],
	]
	_poloz(body, 0.0)
	await usadit()
	znacka("ZAC_dom")
	await let(body, 4.0, 0.2)
	znacka("KON_dom")


func _dvere_uzol(kap_i: int) -> Node3D:
	for dv in hra.miestnost.dvere:
		if int(dv["kap"]) == kap_i:
			for kluc in ["uzol", "pant"]:
				if dv.has(kluc) and is_instance_valid(dv[kluc]):
					return dv[kluc]
	return null


## Prvá osoba pred dverami pani Hrušovej: dvere sa otvoria do tmy.
func _dvere() -> void:
	_dedina_zaber(54.0)
	var kde: Array = hra.miestnost.pred_dverami(0)
	var spawn: Vector3 = kde[0]
	var dv := _dvere_uzol(0)
	var dvere_p: Vector3 = dv.global_position if dv else spawn + Vector3(0, 0, -1.5)
	var k_dverom := Vector3(dvere_p.x - spawn.x, 0, dvere_p.z - spawn.z).normalized()
	var stred := Vector3(dvere_p.x, 1.25, dvere_p.z)
	var body := [
		[stred - k_dverom * 3.4 + Vector3(0, 0.4, 0), stred + Vector3(0, 0.05, 0)],
		[stred - k_dverom * 1.0 + Vector3(0, 0.35, 0), stred - k_dverom * -2.0 + Vector3(0, 0.1, 0)],
	]
	_poloz(body, 0.0)
	await usadit()
	znacka("ZAC_dvere")
	var t := 0.0
	var otvorene := false
	while t < 3.3:
		if t >= 0.9 and not otvorene:
			hra.miestnost.otvor_dvere(0)
			hra.zv.hraj("otvor", -6.0, 0.9)
			znacka("dvere_OTVOR")
			otvorene = true
		_poloz(body, lerpf(t / 3.3, smoothstep(0.0, 1.0, t / 3.3), 0.6))
		await _strom().process_frame
		t += hra.get_process_delta_time()
	znacka("KON_dvere")


## Dedina z výšky – raz potme (stav 0), raz rozsvietená (stav 12); rovnaký let kamery aj
## auto, v strihu sa dedina „rozsvieti“ prechodom medzi nimi.
func _rozsvietenie(druh: String) -> void:
	_dedina_zaber(52.0)
	if druh == "tma":
		_dedina_bez_pradu()
	var body := [
		[Vector3(-74.0, 2.2, 3.2), Vector3(-30.0, 3.0, -3.0)],
		[Vector3(-73.0, 6.5, 6.5), Vector3(-26.0, 1.5, -3.5)],
		[Vector3(-71.5, 12.5, 10.0), Vector3(-20.0, 0.0, -4.0)],
	]
	_poloz(body, 0.0)
	_auto_start(-66.0, 1.0, 8.5)
	await usadit(0.6)
	znacka("ZAC_rozsvietenie_" + druh)
	# tmavá verzia stačí na začiatok letu (potom sa v strihu dedina rozsvieti)
	var trvanie := 9.8
	var t := 0.0
	var koniec := 4.3 if druh == "tma" else trvanie
	while t < koniec:
		var x := t / trvanie
		_poloz(body, lerpf(x, smoothstep(0.0, 1.0, x), 0.4))
		await _strom().process_frame
		t += hra.get_process_delta_time()
	znacka("KON_rozsvietenie_" + druh)


## Výpadok prúdu v celej dedine: zhasnú lampy aj okná (svieti len mesiac a stromček).
func _dedina_bez_pradu() -> void:
	var d = hra.miestnost
	for l in d.find_children("*", "Light3D", true, false):
		if not (l is DirectionalLight3D):
			l.visible = false
	if "_mat_cache" in d:
		for m in d._mat_cache.values():
			if m is BaseMaterial3D and m.emission_enabled:
				m.emission_energy_multiplier = 0.0


## Dedina z výšky nad námestím s autom (záver pred logom).
func _dedina() -> void:
	_dedina_zaber(55.0)
	var body := [
		[Vector3(-20.0, 1.7, 4.0), Vector3(10.0, 2.2, -8.0)],
		[Vector3(-17.0, 3.6, 6.5), Vector3(12.0, 2.4, -10.0)],
		[Vector3(-13.0, 7.0, 10.0), Vector3(14.0, 2.0, -12.0)],
	]
	_poloz(body, 0.0)
	_auto_start(-62.0, 1.0, 9.5)
	await usadit()
	znacka("ZAC_dedina")
	await let(body, 5.2, 0.35)
	znacka("KON_dedina")


func _hodiny() -> void:
	_dedina_zaber(40.0)
	_auto_skry()
	var body := [
		[Vector3(14.8, 1.5, -7.5), Vector3(19.5, 13.6, -24.0)],
		[Vector3(15.8, 1.9, -10.5), Vector3(19.5, 13.9, -24.5)],
	]
	_poloz(body, 0.0)
	await usadit()
	znacka("ZAC_hodiny")
	var t := 0.0
	var zvonil := false
	while t < 5.0:
		if t >= 0.35 and not zvonil:
			hra.zv.zvon(14.0)
			zvonil = true
		_poloz(body, smoothstep(0.0, 1.0, t / 5.0))
		await _strom().process_frame
		t += hra.get_process_delta_time()
	znacka("KON_hodiny")


func _auto() -> void:
	_dedina_zaber(48.0)
	var d = hra.miestnost
	var poz := Vector3(5.0, 0.72, 3.85)
	kam.global_position = poz
	var smer := Vector3(-30.0, 1.0, 1.0)
	kam.look_at(smer)
	_auto_start(-30.0, 1.0, 9.5)
	await cakaj(0.3)
	znacka("ZAC_auto")
	var t := 0.0
	var ciel := smer
	while t < 5.4:
		var a: Vector3 = d._auto.global_position + Vector3(0, 0.75, 0)
		# kamera sleduje auto s oneskorením (ako kameraman)
		ciel = ciel.lerp(a, minf(1.0, hra.get_process_delta_time() * 3.2))
		kam.look_at(ciel)
		await _strom().process_frame
		t += hra.get_process_delta_time()
	znacka("KON_auto")


func _stromcek() -> void:
	_dedina_zaber(50.0)
	_auto_skry()
	var s := Vector3(12.5, 0, -13.0)
	var body := []
	for i in 5:
		var a := lerpf(-0.75, 0.55, i / 4.0)
		var r := lerpf(10.5, 8.0, i / 4.0)
		body.append([s + Vector3(sin(a) * r, 1.4 + i * 0.25, cos(a) * r), s + Vector3(0, 3.4, 0)])
	_poloz(body, 0.0)
	await usadit()
	znacka("ZAC_stromcek")
	await let(body, 5.0, 0.15)
	znacka("KON_stromcek")


## Po kapitole 1: dom pani Hrušovej už svieti, kamera cúva na ulicu.
func _von() -> void:
	_dedina_zaber(52.0)
	_auto_skry()
	var kde: Array = hra.miestnost.pred_dverami(0)
	var spawn: Vector3 = kde[0]
	var dv := _dvere_uzol(0)
	var dvere_p: Vector3 = dv.global_position if dv else spawn + Vector3(0, 0, -1.5)
	var od := Vector3(spawn.x - dvere_p.x, 0, spawn.z - dvere_p.z).normalized()
	var dom := Vector3(dvere_p.x, 2.1, dvere_p.z)
	var body := [
		[dom + od * 2.6 + Vector3(0, -0.45, 0), dom + Vector3(0, -0.2, 0)],
		[dom + od * 6.5 + Vector3(1.2, 0.3, 0), dom + Vector3(0, 0.2, 0)],
		[dom + od * 10.5 + Vector3(2.6, 1.6, 0), dom + Vector3(-0.5, 0.6, 0)],
	]
	_poloz(body, 0.0)
	await usadit()
	znacka("ZAC_von")
	await let(body, 4.0, 0.35)
	znacka("KON_von")


func _mapa() -> void:
	skry_rozhranie()
	hra.ui.prepni_mapu()
	ukaz_len_obrazovky()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	hra.get_viewport().disable_3d = true
	await usadit(0.4)
	znacka("ZAC_mapa")
	await cakaj(3.0)
	znacka("KON_mapa")
	hra.ui.prepni_mapu()
	hra.get_viewport().disable_3d = false


# --- kapitola --------------------------------------------------------------------

## Všetko namontované (a pri vyriesit aj zapojené) – zrýchlene a v malom rozlíšení,
## do záberu to nepôjde. zapnut = či na konci zapnúť ističe a vypínače (ako hráč).
func _priprav_izbu(vyriesit: bool, zapnut := true, bez_zil := false) -> void:
	_kvalita(0.25)
	Engine.time_scale = 12.0
	for id in hra.miestnost.kontajnery:
		await hra._otvor(hra.miestnost.kontajnery[id])
	for c in hra.klik.duplicate():
		if c["druh"] == "predmet":
			await hra._zober(c)
	for c in hra.klik.duplicate():
		if c["druh"] == "miesto":
			hra.sel = c["m"]["acc"]
			if hra.inv.get(hra.sel, 0) > 0:
				await hra._montuj(c["m"])
	if vyriesit:
		if not zapnut:
			hra.argy["tr_nezapinaj"] = true
		if bez_zil:
			hra.argy["tr_bez_zil"] = true
		await hra._vyries()
		hra.argy.erase("tr_nezapinaj")
		hra.argy.erase("tr_bez_zil")
	Engine.time_scale = 1.0
	hra.sel = null
	_kvalita()


func _zapni_vsetko(vypinace := true) -> void:
	if not hra.hlavny:
		hra.prepni_istic("main")
	for m in hra.mods:
		if m["t"] != "main" and not m["on"]:
			hra.prepni_istic(m["id"])
	if vypinace:
		for d in hra.el.zariadenia():
			if hra.el.je_vypinac(d) and not hra.vyp.get(d, false):
				hra.prepni_vypinac(d)


## Tmavá izba: hráč si zapne čelovku a rozhliadne sa (za oknom zablýska).
func _celovka() -> void:
	skry_rozhranie(false)
	hracova_kamera()
	var h = hra.hrac
	h.aktivny = false
	h.celovka.visible = false
	if h.ruky:
		h.ruky.necinnost = false
	var okno := Vector3.ZERO
	for l in hra.miestnost.mesiac_lucy:
		okno = l.global_position
		break
	var panel_p: Vector3 = hra.svorky["panel"]["p"] if hra.svorky.has("panel") else h.kamera.global_position + Vector3(-1, 0, -2)
	# začne s pohľadom kúsok vedľa rozvádzača, aby otočenie malo kam ísť
	var y0: float = h.yaw
	h.pitch = -0.05
	h._otoc()
	await usadit(0.8)
	znacka("ZAC_celovka")
	await cakaj(0.9)
	h.prepni_lampu()
	znacka("celovka_ZAP")
	await cakaj(0.9)
	await otoc_hraca(panel_p, 2.0)
	await cakaj(0.5)
	if okno != Vector3.ZERO:
		await otoc_hraca(okno + Vector3(0, -0.2, 0), 2.0)
		hra.miestnost.zablesk()
		znacka("celovka_BLESK")
		await cakaj(1.4)
	else:
		h.yaw = y0
		await cakaj(1.0)
	znacka("KON_celovka")


func _izba() -> void:
	skry_rozhranie(false)
	hracova_kamera()
	if hra.hrac and hra.hrac.ruky:
		hra.hrac.ruky.necinnost = false
	if not hra.hrac.celovka.visible:
		hra.hrac.celovka.visible = true
	await usadit(0.3)
	znacka("ZAC_izba")
	for krok in ["otvor", "zober", "montuj", "kabel"]:
		znacka("izba_" + krok)
		await hra._film(krok)
	znacka("KON_izba")


## Kto zabudne vypnúť, toho kopne prúd.
func _zasah() -> void:
	skry_rozhranie(false)
	hracova_kamera()
	var ciel = null
	for id in hra.svorky:
		if id != "panel":
			ciel = hra.svorky[id]["p"]
			break
	if ciel != null:
		hra._film_pohlad(ciel, 0.95)
	await usadit(0.5)
	# červený okraj pri zásahu sa kreslí v rozhraní – to ostane, nápovedy nie
	ukaz_len_obrazovky()
	znacka("ZAC_zasah")
	await cakaj(2.0)
	hra._ukon("siahni", ciel if ciel != null else hra.hrac.kamera.global_position + Vector3(0, 0, -1))
	await cakaj(0.35)
	znacka("zasah_RAN")
	hra.zasah()
	await cakaj(2.6)
	znacka("KON_zasah")
	skry_rozhranie(false)


## Z rozvádzača hore hlavný vypínač a ističe, potom vypínač na stene – izba sa rozsvieti.
func _zapni() -> void:
	skry_rozhranie(false)
	hracova_kamera()
	await _priprav_izbu(true, false)
	print("TRAILER stav hlavny=", hra.hlavny, " svieti=", hra.svieti)
	var vyp_id := ""
	for d in hra.el.zariadenia():
		if hra.el.je_vypinac(d):
			vyp_id = d
			break
	if vyp_id == "":
		print("TRAILER chyba: vypínač sa nenašiel")
		return
	if hra.hlavny:
		hra.prepni_istic("main")   # hlavný dole, nech ho hráč zapne pred kamerou
	for m in hra.mods:
		if m["t"] != "main" and m["on"]:
			hra.prepni_istic(m["id"])
	if hra.hrac.ruky:
		hra.hrac.ruky.necinnost = false
	hra.hrac.celovka.visible = true
	hra._film_pohlad(hra.svorky["panel"]["p"], 1.45)
	await usadit(1.2)
	znacka("ZAC_zapni")
	# hráč pomaly podíde k rozvádzaču
	var p_start: Vector3 = hra.hrac.global_position
	var k_panelu: Vector3 = hra.svorky["panel"]["p"] - p_start
	k_panelu.y = 0
	var p_ciel: Vector3 = p_start + k_panelu.normalized() * 0.5
	var t0 := 0.0
	while t0 < 3.6:
		hra.hrac.global_position = p_start.lerp(p_ciel, smoothstep(0.0, 1.0, t0 / 3.6))
		var dd: Vector3 = hra.svorky["panel"]["p"] - hra.hrac.kamera.global_position
		hra.hrac.yaw = atan2(-dd.x, -dd.z)
		hra.hrac.pitch = atan2(dd.y, Vector2(dd.x, dd.z).length())
		hra.hrac._otoc()
		await _strom().process_frame
		t0 += hra.get_process_delta_time()
	hra._ukon("siahni", hra.svorky["panel"]["p"])
	await cakaj(0.25)
	hra.prepni_istic("main")
	znacka("zapni_HLAVNY")
	await cakaj(0.45)
	for m in hra.mods:
		if m["t"] != "main" and not m["on"]:
			hra.prepni_istic(m["id"])
			await cakaj(0.4)
	print("TRAILER po isticoch hlavny=", hra.hlavny, " svieti=", hra.svieti)
	await cakaj(0.35)
	await otoc_hraca(hra.svorky[vyp_id]["p"], 1.3)
	await cakaj(0.3)
	znacka("zapni_CVAK")
	hra.sel = null   # s káblom v ruke by klik na vypínač zapájal, nie cvakol
	hra._svorka(vyp_id)
	await cakaj(0.9)
	var ciel: Vector3 = hra.hrac.kamera.global_position + Vector3(0, 0.6, -1.0)
	for sid in hra.svetla:
		var l = hra.svetla[sid]
		if is_instance_valid(l):
			ciel = l.global_position
			break
	await otoc_hraca(ciel, 2.2)
	await cakaj(2.4)
	znacka("KON_zapni")


## Kapitola: izba potme (len čelovka), potom ide prúd – svetlá, siréna, čerpadlo, motor…
func _kap_zapni() -> void:
	await _priprav_izbu(true, false)
	skry_rozhranie()
	vlastna_kamera(float(hra.argy.get("tr_fov", "64")))
	var h = hra.hrac
	h.celovka.visible = true
	var hk: Transform3D = h.kamera.global_transform
	var vzad: Vector3 = hk.basis.z
	vzad.y = 0
	vzad = vzad.normalized()
	# koľko miesta je za hráčom (kamera nesmie vojsť do steny)
	var volno := 1.6
	var q := PhysicsRayQueryParameters3D.create(hk.origin, hk.origin + vzad * 1.6)
	q.exclude = [h.get_rid()]
	var zasah_lucu: Dictionary = hra.get_viewport().world_3d.direct_space_state.intersect_ray(q)
	if not zasah_lucu.is_empty():
		volno = hk.origin.distance_to(zasah_lucu["position"])
	var cuv := clampf(volno - 0.3, 0.0, 1.3)
	var p_zac: Vector3 = hk.origin + vzad * minf(0.85, cuv * 0.6) + Vector3(0, 0.18, 0)
	var p_kon: Vector3 = hk.origin + vzad * cuv + Vector3(0, 0.2, 0)
	var smer: Vector3 = -hk.basis.z
	print("TRAILER kap volno=", volno)
	var body := [
		[p_zac, p_zac + smer * 4.0 + Vector3(0, -0.25, 0)],
		[p_kon, p_kon + smer * 4.0 + Vector3(0, -0.2, 0)],
	]
	_poloz(body, 0.0)
	await usadit(0.8)
	znacka("ZAC_kap")
	var t := 0.0
	var zap := false
	while t < 3.3:
		if t >= 0.8 and not zap:
			_zapni_vsetko()
			znacka("kap_SVETLO")
			zap = true
		_poloz(body, smoothstep(0.0, 1.0, t / 3.3))
		await _strom().process_frame
		t += hra.get_process_delta_time()
	znacka("KON_kap")


# --- zapájanie v obrazovke zapojenia ---------------------------------------------------

func _kresba():
	for c in hra.ui.obr.find_children("*", "Control", true, false):
		if c.get_script() == preload("res://skripty/zapojenie_kresba.gd"):
			return c
	return null


func _bod(kr, q: Vector2) -> Vector2:
	# súradnice kresby (360 široká) → obrazovka (plátno rozhrania)
	return kr.get_global_transform_with_canvas() * ((q - kr.zo) * kr.S * kr.zk)


func _tlacidlo(text: String):
	for b in hra.ui.obr.find_children("*", "Button", true, false):
		if b.visible and b.text == text:
			return b
	return null


func _kurzor_na(ciel: Vector2, trvanie: float, pocas := Callable()) -> void:
	var z := kurzor.position
	var t := 0.0
	# mierny oblúk, nech pohyb nevyzerá strojovo
	var kolmo := (ciel - z).orthogonal().normalized() * minf(40.0, z.distance_to(ciel) * 0.12)
	while t < trvanie:
		var u := smoothstep(0.0, 1.0, t / trvanie)
		var p := z.lerp(ciel, u) + kolmo * sin(u * PI)
		kurzor.position = p
		if pocas.is_valid():
			pocas.call(p)
		await _strom().process_frame
		t += hra.get_process_delta_time()
	kurzor.position = ciel
	if pocas.is_valid():
		pocas.call(ciel)


func _klik() -> void:
	kurzor.stlaceny = true
	kurzor.queue_redraw()
	await cakaj(0.1)
	kurzor.stlaceny = false
	kurzor.queue_redraw()


func _stlac_tlacidlo(text: String) -> void:
	var b = _tlacidlo(text)
	if b == null:
		print("TRAILER chyba: tlačidlo nenájdené: ", text)
		return
	await _kurzor_na(b.get_global_transform_with_canvas() * (b.size * 0.5), 0.45)
	await _klik()
	b.pressed.emit()
	await cakaj(0.2)


func _cakaj_anim(kr) -> void:
	var n := 0
	while kr.anim != null and n < 200:
		await _strom().process_frame
		n += 1


## Odskrutkovať kryt (alebo ho naopak priskrutkovať) – klik na každú skrutku.
func _skrutky(kr) -> void:
	var b: Array = kr._skrutky()
	for i in b.size():
		await _kurzor_na(_bod(kr, b[i]), 0.35)
		await _klik()
		kr._stlac(b[i])
		await _cakaj_anim(kr)
	await _cakaj_anim(kr)


## Správne zapojenie žíl zariadenia (rovnako ako riešenie v hre): {kľúč žily: svorka}.
func _mapa_zil(d: String) -> Dictionary:
	var out := {}
	var T: Array = hra.el.svorky(d)
	for c in hra.el.zily(d):
		var r: String = c["rola"]
		for t in T:
			if r in t.get("acc", []) or EL.zaklad(r) in t.get("acc", []):
				out[c["k"]] = t["id"]
				break
	return out


func _tahaj_zilu(kr, k: String, ciel_q: Vector2) -> void:
	var konce: Dictionary = kr._konce()
	if not konce.has(k):
		print("TRAILER chyba: žila ", k, " nemá koniec")
		return
	var start_q: Vector2 = konce[k] + Vector2(0, 4)
	await _kurzor_na(_bod(kr, start_q), 0.32)
	kurzor.stlaceny = true
	kurzor.queue_redraw()
	kr._stlac(start_q)
	await cakaj(0.06)
	var inv: Transform2D = kr.get_global_transform_with_canvas().affine_inverse()
	await _kurzor_na(_bod(kr, ciel_q), 0.55, func(p: Vector2):
		if kr.tah != null:
			kr.tah["pos"] = (inv * p) / (kr.S * kr.zk) + kr.zo - Vector2(0, 4)
			kr.queue_redraw())
	kr._pusti(ciel_q)
	kurzor.stlaceny = false
	kurzor.queue_redraw()
	await _cakaj_anim(kr)
	await cakaj(0.08)


func _zapoj_zariadenie(d: String) -> void:
	znacka("zapojenie_" + d)
	hra.ui.obr.otvor_zapojenie(d)
	await cakaj(0.5)
	var kr = _kresba()
	if kr == null:
		print("TRAILER chyba: kresba zapojenia nenájdená pre ", d)
		return
	if hra.el.kryt(d)["st"] == "on":
		await _skrutky(kr)
		await cakaj(0.25)
	if not kr.vsetky_odizolovane():
		await _stlac_tlacidlo(JZ.t("Odizolovať"))
		await cakaj(0.35)
	var mapa := _mapa_zil(d)
	if hra.el.pristroj(d) == "box":
		# jedna WAGO svorka pre každý druh vodiča – klik na ponuku svoriek hore
		var podla := {}
		for c in hra.el.zily(d):
			if c["rola"] == "X":
				continue
			if not podla.has(c["rola"]):
				podla[c["rola"]] = []
			podla[c["rola"]].append(c["k"])
		for r in podla:
			var n: int = podla[r].size()
			var i := 0
			for j in EL.WG.size():
				if EL.WG[j] >= n:
					i = j
					break
			var q := Vector2(24.0 + i * 62 + 28, 61)
			await _kurzor_na(_bod(kr, q), 0.35)
			await _klik()
			kr._stlac(q)
			await cakaj(0.15)
			var w: Dictionary = hra.el.box_wago(d)[hra.el.box_wago(d).size() - 1]
			var diery: Array = hra.el.svorky(d).filter(func(t): return str(t["id"]).begins_with("w:%s:" % w["id"]))
			for x in n:
				await _tahaj_zilu(kr, podla[r][x], Vector2(diery[x]["x"], diery[x]["y"]))
		for c in hra.el.zily(d):
			if c["rola"] == "X":
				await _tahaj_zilu(kr, c["k"], Vector2(311.0, 58.0))
	else:
		var lay: Dictionary = kr._lay()
		for c in hra.el.zily(d):
			var tid = mapa.get(c["k"])
			if tid == null or not lay["pos"].has(tid):
				continue
			var P: Dictionary = lay["pos"][tid]
			await _tahaj_zilu(kr, c["k"], Vector2(P["x"], P["y"] + 18))
	await cakaj(0.3)
	await _stlac_tlacidlo(JZ.t("Nasadiť veko") if hra.el.pristroj(d) == "box" else JZ.t("Nasadiť kryt"))
	await _cakaj_anim(kr)
	await cakaj(0.2)
	await _skrutky(kr)
	await cakaj(0.6)
	print("TRAILER zapojenie ", d, " hotove=", hra.el.hotove(d), " chyby=", hra.el.chyby(d))


func _zapojenie() -> void:
	skry_rozhranie(false)
	hracova_kamera()
	await _priprav_izbu(true, false, true)
	# 3D za obrazovkou je stlmené a mimo stredu – stačí v menšom rozlíšení
	_kvalita(0.45)
	hra.hrac.celovka.visible = true
	var ciel = null
	for id in hra.svorky:
		if id != "panel":
			ciel = hra.svorky[id]["p"]
			break
	if ciel != null:
		hra._film_pohlad(ciel, 1.4)
	ukaz_len_obrazovky()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var vrstva := CanvasLayer.new()
	vrstva.layer = 120
	hra.add_child(vrstva)
	kurzor = Kurzor.new()
	vrstva.add_child(kurzor)
	kurzor.position = Vector2(1180, 640)
	await usadit(0.5)
	# obrazovka zapojenia zakryje celý obraz – 3D sa pod ňou nemusí počítať
	hra.get_viewport().disable_3d = true
	print("TRAILER mierka_platna=", hra.get_viewport().get_final_transform().get_scale())
	znacka("ZAC_zapojenie")
	var poradie: Array = []
	for d in hra.el.zariadenia():
		if hra.el.pristroj(d) == "box":
			poradie.append(d)
	for d in hra.el.zariadenia():
		if hra.el.je_vypinac(d):
			poradie.append(d)
	for d in poradie:
		await _zapoj_zariadenie(d)
		await cakaj(0.3)
	znacka("KON_zapojenie")
	hra.ui.obr.zavri()
	hra.get_viewport().disable_3d = false
	vrstva.queue_free()


func _kamarat() -> void:
	await _priprav_izbu(true)
	await cakaj(0.6)
	skry_rozhranie()
	vlastna_kamera(52.0)
	var vz := [
		{"zena": true, "plet": 2, "ucs": 8, "fv": 0, "bunda": 6, "prilba": 4, "odev": 2, "tricko": 3, "pokryvka": 2, "tvar": 0, "oci": 1, "okuliare": false},
		{"zena": false, "plet": 1, "ucs": 0, "fv": 1, "bunda": 0, "prilba": 0, "odev": 1, "tricko": 2, "pokryvka": 0, "tvar": 2, "oci": 0, "brada": 1},
	]
	var poz := [Vector3(-0.75, 0, -1.95), Vector3(0.85, 0, -1.35)]
	var rot := [0.5, PI * 0.82]
	var postavy := []
	for i in 2:
		var q: Node3D = PST.postav(PST.vzhlad({"zena": vz[i]["zena"], "vzhlad": vz[i]}))
		hra.add_child(q)
		q.global_position = poz[i]
		q.rotation.y = rot[i]
		postavy.append(q)
	var stred := Vector3(0.05, 1.25, -1.7)
	var body := [
		[Vector3(2.4, 1.55, 1.3), stred + Vector3(0.2, 0, 0)],
		[Vector3(1.5, 1.5, 1.55), stred],
		[Vector3(0.5, 1.45, 1.7), stred + Vector3(-0.15, -0.05, 0)],
	]
	_poloz(body, 0.0)
	for i in 2:
		PST.animuj(postavy[i], 0.033, 0.0, false, 0.0, 0.0)
	await usadit(0.5)
	znacka("ZAC_kamarat")
	var t := 0.0
	var dalsi := [0.2, 0.9]
	var trvanie := 5.0
	var ukony_b := ["zamavaj", "zober", "montuj"]
	var nb := 0
	while t < trvanie:
		var dt: float = hra.get_process_delta_time()
		if t >= dalsi[0]:
			PST.ukon(postavy[0], "montuj")
			dalsi[0] = t + 1.25
		if t >= dalsi[1]:
			PST.ukon(postavy[1], ukony_b[nb % ukony_b.size()])
			dalsi[1] = t + 1.9
			nb += 1
		PST.animuj(postavy[0], dt, 0.0, false, 0.2, 0.0)
		PST.animuj(postavy[1], dt, 0.0, nb > 1, 0.05, 0.0)
		_poloz(body, lerpf(t / trvanie, smoothstep(0.0, 1.0, t / trvanie), 0.3))
		await _strom().process_frame
		t += dt
	znacka("KON_kamarat")


# --- úprava postavy (menu) -----------------------------------------------------------

func _postavy() -> void:
	await cakaj(0.5)
	znacka("ZAC_postavy")
	var semienko := 3
	for zal in [1, 1, 1, 1, 3, 3, 3, 3]:
		semienko += 1
		seed(semienko * 7)
		var muz := semienko % 2 == 1
		var zm: Dictionary = PST.nahodny(not muz)
		zm["zena"] = not muz
		hra.ui.zalozka_hrdinu(zal, zm)
		await cakaj(0.62)
	znacka("KON_postavy")


# --- skúšky ----------------------------------------------------------------------------

## Skúšobný statický záber: --tr_kam=x,y,z,cx,cy,cz (kamera a cieľ) alebo hrac, --tr_s=trvanie.
func _staticky() -> void:
	skry_rozhranie()
	vlastna_kamera(float(hra.argy.get("tr_fov", "55")))
	if hra.argy.has("tr_vyries"):
		await _priprav_izbu(true)
	if str(hra.argy.get("tr_kam", "hrac")) == "hrac":
		kam.global_transform = hra.hrac.kamera.global_transform
	else:
		var c: PackedFloat64Array = str(hra.argy["tr_kam"]).split_floats(",")
		kam.global_position = Vector3(c[0], c[1], c[2])
		kam.look_at(Vector3(c[3], c[4], c[5]))
	await cakaj(0.8)
	znacka("ZAC_staticky")
	await cakaj(float(hra.argy.get("tr_s", "1.0")))
	znacka("KON_staticky")


## Meranie, koľko stojí ktorá časť grafiky pri natáčaní (čas na snímku).
func _meranie_vykonu() -> void:
	skry_rozhranie()
	vlastna_kamera(55.0)
	if hra.argy.has("tr_vyries"):
		await _priprav_izbu(true)
	if hra.get("v_dedine"):
		kam.global_position = Vector3(-74.0, 2.2, 3.2)
		kam.look_at(Vector3(-30.0, 3.0, -3.0))
	else:
		kam.global_transform = hra.hrac.kamera.global_transform
	var env: Environment = hra.miestnost.env
	var lampy: Array = []
	for l in hra.miestnost.find_children("*", "Light3D", true, false):
		if not (l is DirectionalLight3D) and l.shadow_enabled:
			lampy.append(l)
	print("MERANIE lampy s tienmi: ", lampy.size())
	var tiene := func(zap: bool):
		for l in lampy:
			l.shadow_enabled = zap
	var varianty := [
		["zahrievanie", func(): pass, func(): pass],
		["trailer", func(): pass, func(): pass],
		["bez_sdfgi", func(): env.sdfgi_enabled = false, func(): env.sdfgi_enabled = true],
		["bez_tienov_lamp", func(): tiene.call(false), func(): tiene.call(true)],
		["mierka_055", func(): hra.get_viewport().scaling_3d_scale = 0.55, func(): _kvalita()],
		["trailer_znova", func(): pass, func(): pass],
	]
	for v in varianty:
		v[1].call()
		for i in 3:
			await _strom().process_frame
		var t := Time.get_ticks_msec()
		for i in 6:
			await _strom().process_frame
		print("MERANIE ", v[0], " ms/snimku=", (Time.get_ticks_msec() - t) / 6.0)
		v[2].call()
