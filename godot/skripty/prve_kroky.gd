extends PanelContainer
## Karta „Prvé kroky“: v prvej kapitole vpravo hore stále ukazuje, čo má nový hráč urobiť teraz
## a ktorým klávesom. Kroky sa odškrtnú samy podľa toho, čo hráč naozaj spravil. Ďalej text
## preberá z rady (H), takže karta a rada nikdy nehovoria rôzne veci.
## V ostatných kapitolách len ticho sleduje postup: keď sa dlho nič nedeje, pripomenie klávesu Rada.

const JZ := preload("res://skripty/jazyk.gd")
const F7 := preload("res://pisma/Barlow-SemiBold.ttf")
const FC := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")
## Kapitoly s kartou: nadpis a počet krokov. V prvej sa učí ovládanie, v ďalších dvoch to, čo je v nich nové.
const KARTY := [["Prvé kroky", 9], ["Nové: istič v rozvádzači", 8], ["Nové: chránič a tri fázy", 8],
	["Nové: zásuvka do mokra", 8], ["Nové: práca vonku", 8], ["Nové: dva ističe, dva obvody", 8],
	["Nové: bojler s chráničom", 8], ["Nové: motor na tri fázy", 8], ["Nové: svetlo z dvoch miest", 8],
	["Nové: sporák na tri fázy", 8], ["Nové: dve skupiny svetiel", 8], ["Nové: prázdny rozvádzač", 8]]
const TICHO := 100.0        # po koľkých sekundách bez postupu sa ozve pripomienka

var hra
var ui
var _krok := -1
var _krokov := 9
var _nadpis: Label
var _cas := 0.0
var _hotovo_cas := 0.0       # chvíľu po splnení kroku svieti zelená fajka
var _cesta := 0.0            # koľko už hráč prešiel (m)
var _minule = null
var _podpis_postupu := ""
var _bez_postupu := 0.0
var _text: Label
var _pocitadlo: Label
var _fajka: Label
var _klavesy: HFlowContainer
var _pruh: Control


func priprav(h, u) -> void:
	hra = h
	ui = u
	name = "PrveKroky"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.078, 0.086, 0.102, 0.9)
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 13
	add_theme_stylebox_override("panel", sb)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size.x = 330
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	var hl := HBoxContainer.new()
	hl.add_theme_constant_override("separation", 8)
	v.add_child(hl)
	_nadpis = _napis("", 19, FC, Color(0.949, 0.937, 0.910))
	hl.add_child(_nadpis)
	_fajka = _napis("✓", 19, F7, Color(0.36, 0.86, 0.47))
	_fajka.modulate.a = 0.0
	_fajka.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.add_child(_fajka)
	_pocitadlo = _napis("", 15, F7, Color(0.655, 0.671, 0.694))
	hl.add_child(_pocitadlo)
	# postup: toľko dielikov, koľko je krokov
	_pruh = Control.new()
	_pruh.custom_minimum_size.y = 5
	_pruh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pruh.draw.connect(func():
		var w: float = (_pruh.size.x - (_krokov - 1) * 4.0) / _krokov
		for i in _krokov:
			_pruh.draw_rect(Rect2(i * (w + 4.0), 0, w, 4), Color(0.36, 0.86, 0.47) if i < _krok else (Color(0.945, 0.824, 0.125) if i == _krok else Color(1, 1, 1, 0.16))))
	v.add_child(_pruh)
	_text = _napis("", 17, F7, Color(0.949, 0.937, 0.910))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 296
	v.add_child(_text)
	_klavesy = HFlowContainer.new()
	_klavesy.add_theme_constant_override("h_separation", 6)
	_klavesy.add_theme_constant_override("v_separation", 6)
	v.add_child(_klavesy)
	visible = false


func _napis(t: String, vel: int, f: Font, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", vel)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Nová kapitola: začni odznova.
func zacni() -> void:
	_krok = -1
	_cas = 0.0
	_cesta = 0.0
	_minule = null
	_podpis_postupu = ""
	_bez_postupu = 0.0
	visible = false
	_krokov = KARTY[clampi(int(hra.kap_i), 0, KARTY.size() - 1)][1]
	preloz()


## Nadpis karty v zvolenom jazyku (hráč ho môže zmeniť aj uprostred kapitoly).
func preloz() -> void:
	_nadpis.text = JZ.t(KARTY[clampi(int(hra.kap_i), 0, KARTY.size() - 1)][0])


## Kartu vidí len ten, kto túto kapitolu ešte nikdy nedokončil.
func _treba() -> bool:
	return hra.kap_i < KARTY.size() and hra.porucha.is_empty() and not hra.v_dedine and not hra.hotovo and bool(hra.nastavenia.get("prve_kroky", true)) and not hra.citaj_postup("hviezdy", {}).has(str(int(hra.kap_i)))


## Kde hráč je: [číslo kroku, text, klávesy].
func stav() -> Array:
	var Kl := preload("res://skripty/klavesy.gd")
	var r: Dictionary = hra.potrebne()
	var mam := 0
	var chyba := 0
	for t in r:
		var z := mini(int(hra.ziskane.get(t, 0)), int(r[t]))
		mam += z
		chyba += int(r[t]) - z
	var rd := [Kl.nazov("rada"), JZ.t("ukáže kam")]
	if hra.kap_i > 0:
		return _stav_dalsie(chyba, rd)
	if mam == 0 and _cesta < 1.6 and Kl.ovladac:
		return [0, JZ.t("Rozhliadni sa pravou páčkou a ľavou sa prejdi po izbe."), ["R", "L"]]
	if mam == 0 and _cesta < 1.6:
		return [0, JZ.t("Rozhliadni sa myšou a prejdi sa po izbe."), [Kl.nazov("vpred"), Kl.nazov("vlavo"), Kl.nazov("vzad"), Kl.nazov("vpravo")]]
	if mam == 0:
		return [1, JZ.t("Namier krížikom na vec, ktorú potrebuješ, a zober ju. Debny a skrinky sa dajú otvoriť."), [Kl.nazov("pouzit")] + ([] if Kl.ovladac else ["@mys"])]
	if chyba > 0:
		return [2, JZ.t("Pozbieraj aj zvyšok materiálu. Chýba ešte: %d.") % chyba, rd]
	# od konca: čo je už hotové, na to sa karta nevracia (napr. keď hráč zase zapne hlavný vypínač)
	var i := 6
	if hra.el.zariadenia().all(func(d): return hra.el.hotove(d)):
		i = 8
	elif hra.k["wires"].all(func(w): return hra.kable.has(w[0] + "|" + w[1])):
		i = 7
	elif not hra.tv:
		i = 3
	elif hra.namontovane.size() < hra.k["mounts"].size():
		i = 4
	elif not hra.okP and hra.kable.is_empty():
		i = 5
	return [i, hra.G(hra._rada()[0]), rd]


## Druhá a tretia kapitola: ovládanie už hráč pozná, nový je prístroj v rozvádzači.
func _stav_dalsie(chyba: int, rd: Array) -> Array:
	if chyba > 0:
		return [0, JZ.t("Pozbieraj materiál. Chýba ešte: %d.") % chyba, rd]
	var i := 6
	if hra.el.zariadenia().all(func(d): return hra.el.hotove(d)):
		i = 7
	elif not hra.tv:
		i = 1
	elif hra.namontovane.size() < hra.k["mounts"].size():
		i = 2
	elif hra.el.osadene() < hra.el.treba_osadit() or hra.mods.any(func(m): return m.get("inv", false) and (m["in"].has(0) or not m.get("nin", true))):
		i = 4 if hra.okP and not hra.hlavny else 3
	elif hra.k["wires"].any(func(w): return not hra.kable.has(w[0] + "|" + w[1])):
		i = 5
	return [i, hra.G(hra._rada()[0]), rd]


var _klavesy_teraz: Array = []


func _process(dt: float) -> void:
	if hra == null or ui == null:
		return
	var v_hre: bool = ui.v_hre() and hra.hrac != null and hra.miestnost != null and not hra.v_dedine and hra.k.has("wires")
	if v_hre and is_instance_valid(hra.hrac):
		var p: Vector3 = hra.hrac.global_position
		if _minule is Vector3:
			_cesta += minf(Vector2(p.x - _minule.x, p.z - _minule.z).length(), 0.5)
		_minule = p
	if _hotovo_cas > 0.0:
		_hotovo_cas -= dt
		_fajka.modulate.a = clampf(_hotovo_cas / 0.6, 0.0, 1.0)
	_cas -= dt
	if _cas > 0.0:
		return
	_cas = 0.5
	if v_hre:
		_pripomen(0.5)
	if not v_hre or not _treba():
		visible = false
		return
	var s := stav()
	var i: int = s[0]
	if i != _krok:
		if i > _krok and _krok >= 0:
			_hotovo_cas = 2.2
			if hra.zv:
				hra.zv.hraj("pip", -20.0, 1.25)
		_krok = i
		_pruh.queue_redraw()
		if hra.argy.has("kroky_log"):
			print("TEST KROK %d/%d %s" % [i + 1, _krokov, s[1]])
	_pocitadlo.text = "%d / %d" % [i + 1, _krokov]
	if _text.text != s[1] or _klavesy_teraz != s[2] or not visible:
		_klavesy_teraz = s[2]
		_text.text = s[1]
		for c in _klavesy.get_children():
			c.queue_free()
		for kl in s[2]:
			if str(kl).length() > 7 and kl != "@mys":
				_klavesy.add_child(_napis(kl, 15, F7, Color(0.655, 0.671, 0.694)))
			else:
				_klavesy.add_child(ui._klaves_cap(kl))
		_klavesy.queue_sort()
		reset_size()
	offset_right = -10
	offset_left = -340
	offset_top = 92.0 if ui.fps_l and ui.fps_l.visible else 66.0
	offset_bottom = offset_top
	visible = true


## Dlho bez postupu: raz za čas pripomeň, že existuje Rada.
func _pripomen(dt: float) -> void:
	if hra.hotovo or not bool(hra.nastavenia.get("prve_kroky", true)):
		return
	var p := str([hra.ziskane, hra.namontovane.size(), hra.kable.size(), hra.tv, hra.okP, hra.hlavny, hra.mz.size(), hra.svieti]) + str(hra.tp.values().map(func(x): return x.size())) + str(hra.kryt.values().map(func(x): return x["st"]))
	if p != _podpis_postupu or hra._rada_cas > Time.get_ticks_msec() - 8000 and hra._rada_cas > 0:
		_podpis_postupu = p
		_bez_postupu = 0.0
		return
	_bez_postupu += dt
	if _bez_postupu >= TICHO and not ui.oznam_panel.visible:
		_bez_postupu = -TICHO      # ďalšia pripomienka až po dvojnásobnom čase
		ui.oznam(JZ.t("Nevieš, čo ďalej? Stlač %s a ukážem ti to.") % preload("res://skripty/klavesy.gd").nazov("rada"), 6.0)
