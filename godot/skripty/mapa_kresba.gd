extends Control
## Mapa Lipovca: ulica, námestie, budovy s číslami zákaziek (žltá = nová, zelená = hotová,
## šedá = zamknutá) a hráč ako šípka. Veľká mapa (kláves Mapa) aj malá mapka v rohu.
## Na veľkej mape sa dá kliknúť na dom – hráč sa presunie pred jeho dvere.

const JZ := preload("res://skripty/jazyk.gd")
const PISMO := preload("res://pisma/BarlowCondensed-SemiBold.ttf")
const PISMO_T := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")

signal presun(kap: int)

var hra
var mala := false          # malá mapka: stred na hráčovi, otáča sa podľa pohľadu
var mierka := 2.2          # pixely na meter (malá mapka)
var _pod_mysou := -1
var _podpis := ""          # čo bolo naposledy nakreslené (hráč, pohľad, myš) – kreslí sa len pri zmene
var _od_kreslenia := 0.0
var _popisy := []          # mená domov na veľkej mape – kreslia sa nakoniec, aby sa neprekrývali
var _prekazky := []        # obdĺžniky, cez ktoré mená nesmú ísť (značky domov, už položené mená)

const FARBY := {"nova": Color(1.0, 0.82, 0.12), "hotovo": Color(0.23, 0.83, 0.35), "zamknute": Color(0.5, 0.52, 0.56), "porucha": Color(1.0, 0.36, 0.22)}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE if mala else Control.MOUSE_FILTER_STOP
	clip_contents = true


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		_podpis = ""
		return
	# mapa sa prekreslí, len keď sa hráč pohne alebo otočí (alebo sa pohne myš nad veľkou mapou);
	# inak raz za pol sekundy (zmena stavu zákaziek) – netreba ju kresliť 60× za sekundu
	_od_kreslenia += dt
	var hp := _hrac_xz()
	var yaw: float = hra.hrac.yaw if hra and hra.hrac else 0.0
	var podpis := "%d|%d|%d" % [roundi(hp.x * 10.0), roundi(hp.y * 10.0), roundi(yaw * 150.0)]
	if not mala:
		podpis += "|%v|%v" % [get_local_mouse_position().round(), size]
	if podpis != _podpis or _od_kreslenia > 0.5:
		_podpis = podpis
		_od_kreslenia = 0.0
		queue_redraw()


func _dedina():
	if hra == null or hra.miestnost == null or not hra.v_dedine:
		return null
	return hra.miestnost


## Veľká mapa: celá dedina vojde do okna.
func _velka_mierka() -> float:
	return min(size.x / 175.0, size.y / 86.0)


func _hrac_xz() -> Vector2:
	if hra and hra.hrac:
		return Vector2(hra.hrac.global_position.x, hra.hrac.global_position.z)
	return Vector2.ZERO


func _na_mapu(p: Vector2) -> Vector2:
	if mala:
		var yaw: float = hra.hrac.yaw if hra and hra.hrac else 0.0
		return size * 0.5 + ((p - _hrac_xz()) * mierka).rotated(yaw)
	var m := _velka_mierka()
	return size * 0.5 + (p - Vector2(2.5, -6.0)) * m


func _obdlznik(stred: Vector2, w: float, d: float, ry: float) -> PackedVector2Array:
	var body := PackedVector2Array()
	for r in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		var o := Vector3(r.x * w, 0, r.y * d).rotated(Vector3.UP, ry)
		body.append(_na_mapu(stred + Vector2(o.x, o.z)))
	return body


func _draw() -> void:
	var d = _dedina()
	if d == null:
		return
	var m := mierka if mala else _velka_mierka()
	if not mala:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.075, 0.09, 0.085))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.1, 0.09, 0.92))
	# cesty, chodníky, námestie
	for e in d.budovy_mapa:
		if e["druh"] in ["cesta", "chodnik", "namestie"]:
			var r: Rect2 = e["r"]
			var f: Color = {"cesta": Color(0.22, 0.23, 0.25), "chodnik": Color(0.36, 0.36, 0.37), "namestie": Color(0.33, 0.32, 0.31)}[e["druh"]]
			draw_colored_polygon(_obdlznik(r.position + r.size * 0.5, r.size.x, r.size.y, 0.0), f)
	# budovy
	_pod_mysou = -1
	_popisy.clear()
	_prekazky.clear()
	var mys := get_local_mouse_position()
	for e in d.budovy_mapa:
		if e["druh"] != "budova":
			continue
		var c := Vector2(e["x"], e["z"])
		var poly := _obdlznik(c, e["w"], e["d"], e["ry"])
		var kap_i: int = e["kap"]
		var farba: Color = (e["farba"] as Color).darkened(0.25)
		draw_colored_polygon(poly, farba)
		var obrys := Color(0.0, 0.0, 0.0, 0.5)
		var hrubka := 1.0
		if kap_i >= 0:
			var st: String = "porucha" if kap_i == d.porucha_kap else d.stav_kapitol.get(kap_i, "zamknute")
			obrys = FARBY[st]
			hrubka = 2.0 if mala else 3.0
			if not mala and Geometry2D.is_point_in_polygon(mys, poly):
				_pod_mysou = kap_i
				hrubka = 5.0
		var uzavrete := poly.duplicate()
		uzavrete.append(poly[0])
		draw_polyline(uzavrete, obrys, hrubka, true)
		if kap_i >= 0:
			var stred := _na_mapu(c)
			var rr: float = 10.0 if mala else clampf(m * 3.2, 13.0, 22.0)
			var st2: String = "porucha" if kap_i == d.porucha_kap else d.stav_kapitol.get(kap_i, "zamknute")
			draw_circle(stred, rr, FARBY[st2])
			draw_circle(stred, rr, Color(0, 0, 0, 0.6), false, 1.5, true)
			if hra.je_vedlajsia(kap_i):
				_blesk(stred, rr * 0.75, Color(0.08, 0.08, 0.09))
			else:
				var txt := str(kap_i + 1)
				var vel := int(rr * 1.15)
				var tw := PISMO_T.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, vel).x
				draw_string(PISMO_T, stred + Vector2(-tw * 0.5, vel * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, vel, Color(0.08, 0.08, 0.09))
			if not mala:
				_prekazky.append(Rect2(stred - Vector2(rr, rr), Vector2(rr, rr) * 2.0))
				_popisy.append([stred, rr, JZ.t(str(hra.kapitoly[kap_i]["short"])), float(e["z"]) < 0.0])
	# stromy a lipa na námestí
	for t in d.STROMY:
		var sp := _na_mapu(Vector2(t[0], t[1]))
		draw_circle(sp, (1.6 if mala else 2.2) * (m / 2.2 if not mala else 1.0) + 1.5, Color(0.16, 0.28, 0.18))
	var vs := _na_mapu(Vector2(12.5, -13.0))
	draw_circle(vs, 5.0 if mala else 8.5, Color(0.72, 0.5, 0.18))
	draw_circle(vs - Vector2(1.2, 1.2), 3.0 if mala else 5.0, Color(0.88, 0.66, 0.28))
	# kostol: krížik
	for e in d.budovy_mapa:
		if e["druh"] == "budova" and e["typ"] == "kostol":
			var s := _na_mapu(Vector2(e["x"], e["z"]))
			var a := 7.0 if mala else 12.0
			s.y += (18.0 if mala else 38.0) if int(e["kap"]) >= 0 else 0.0      # značka úlohy je v strede kostola a nad ňou jej názov, krížik pod ňou
			draw_line(s + Vector2(0, -a), s + Vector2(0, a), Color(0.95, 0.92, 0.8), 3.0)
			draw_line(s + Vector2(-a * 0.6, -a * 0.35), s + Vector2(a * 0.6, -a * 0.35), Color(0.95, 0.92, 0.8), 3.0)
	# hráč: šípka v smere pohľadu
	var hp := _na_mapu(_hrac_xz())
	var uhol := 0.0 if mala else -float(hra.hrac.yaw)
	var sip := PackedVector2Array([Vector2(0, -12), Vector2(8, 9), Vector2(0, 4), Vector2(-8, 9)])
	var sip2 := PackedVector2Array()
	for b in sip:
		sip2.append(hp + b.rotated(uhol))
	draw_colored_polygon(sip2, Color(0.2, 0.75, 1.0))
	sip2.append(sip2[0])
	draw_polyline(sip2, Color(1, 1, 1), 2.0, true)
	if not mala:
		for p in _popisy:
			_popis(p[0], p[1], p[2], p[3], m)
		_legenda()


func _legenda() -> void:
	var x := 18.0
	var y := size.y - 22.0
	var druhy := [["nova", JZ.t("Nová zákazka")], ["hotovo", JZ.t("Hotovo")], ["zamknute", JZ.t("Zamknuté")], ["blesk", JZ.t("Vedľajšia úloha")]]
	if hra.miestnost and "porucha_kap" in hra.miestnost and hra.miestnost.porucha_kap >= 0:
		druhy.insert(1, ["porucha", JZ.t("Porucha")])
	for p in druhy:
		if p[0] == "blesk":
			draw_circle(Vector2(x + 8, y - 6), 8.0, FARBY["nova"])
			_blesk(Vector2(x + 8, y - 6), 6.0, Color(0.08, 0.08, 0.09))
		else:
			draw_circle(Vector2(x + 8, y - 6), 8.0, FARBY[p[0]])
		draw_string(PISMO, Vector2(x + 22, y), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.9, 0.9, 0.88))
		x += 30.0 + PISMO.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18.0
	var tip := JZ.t("Klikni na dom a presunieš sa k jeho dverám.")
	var tw := PISMO.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	draw_string(PISMO, Vector2(size.x - tw - 18.0, y), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.75, 0.76, 0.78))


func _gui_input(e: InputEvent) -> void:
	if mala:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _pod_mysou >= 0:
		accept_event()
		presun.emit(_pod_mysou)



## Meno domu pod (južná strana) alebo nad (severná strana) značkou, dlhé na dva riadky.
func _popis(stred: Vector2, rr: float, meno: String, sever: bool, m: float) -> void:
	var vm := int(clampf(m * 3.0, 12.0, 17.0))
	var riadky: Array = [meno]
	if PISMO.get_string_size(meno, HORIZONTAL_ALIGNMENT_LEFT, -1, vm).x > 120.0:
		var slova := meno.split(" ")
		var pol := int(ceil(slova.size() / 2.0))
		riadky = [" ".join(slova.slice(0, pol)), " ".join(slova.slice(pol))]
	var vyska := riadky.size() * (vm + 1.0)
	var sirka := 0.0
	for r in riadky:
		sirka = max(sirka, PISMO.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, vm).x)
	# miesto pre meno: najprv nad/pod značkou (podľa strany ulice), potom opačne, potom vedľa;
	# ak je všade plno, posúva sa ďalej od značky, kým sa nič neprekrýva
	var w2 := sirka + 10.0
	var h2 := vyska + 5.0
	var nad := Vector2(stred.x - w2 * 0.5, stred.y - rr - 7.0 - vyska)
	var pod := Vector2(stred.x - w2 * 0.5, stred.y + rr + 3.0)
	var kandidati := [nad, pod] if sever else [pod, nad]
	kandidati.append(Vector2(stred.x + rr + 5.0, stred.y - h2 * 0.5))
	kandidati.append(Vector2(stred.x - rr - 5.0 - w2, stred.y - h2 * 0.5))
	for k in range(1, 5):
		var o := k * (h2 * 0.55)
		kandidati.append((nad - Vector2(0, o)) if sever else (pod + Vector2(0, o)))
		kandidati.append((pod + Vector2(0, o)) if sever else (nad - Vector2(0, o)))
	var obd := Rect2(kandidati[0], Vector2(w2, h2))
	for kp in kandidati:
		var r := Rect2(kp, Vector2(w2, h2))
		var volne := Rect2(Vector2(4, 4), size - Vector2(8, 40)).encloses(r)
		if volne:
			for pr in _prekazky:
				if (pr as Rect2).grow(1.0).intersects(r):
					volne = false
					break
		if volne:
			obd = r
			break
	_prekazky.append(obd)
	draw_rect(obd, Color(0, 0, 0, 0.55))
	for i in riadky.size():
		var w := PISMO.get_string_size(riadky[i], HORIZONTAL_ALIGNMENT_LEFT, -1, vm).x
		draw_string(PISMO, Vector2(obd.position.x + (w2 - w) * 0.5, obd.position.y + 1.0 + (i + 1) * (vm + 1.0) - 3.0), riadky[i], HORIZONTAL_ALIGNMENT_LEFT, -1, vm, Color(0.95, 0.94, 0.9))




## Blesk (vedľajšia úloha elektrikára).
func _blesk(c: Vector2, r: float, f: Color) -> void:
	var b := PackedVector2Array([Vector2(0.15, -1.0), Vector2(-0.55, 0.15), Vector2(-0.05, 0.15), Vector2(-0.2, 1.0), Vector2(0.55, -0.2), Vector2(0.05, -0.2)])
	var bb := PackedVector2Array()
	for v in b:
		bb.append(c + v * r)
	draw_colored_polygon(bb, f)


## Kam preskočí kurzor krížom ovládača: domy na veľkej mape.
func body_ovladaca() -> Array:
	return [] if mala else _popisy.map(func(p): return p[0])
