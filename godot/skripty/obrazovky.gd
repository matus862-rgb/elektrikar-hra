extends Control
const JZ := preload("res://skripty/jazyk.gd")
## 2D obrazovky: rozvádzač (ističe), zapojenie žíl do svoriek a meranie skúšačkou.

const UI := preload("res://skripty/rozhranie.gd")
const E := preload("res://skripty/elektrina.gd")
const Klavesy := preload("res://skripty/klavesy.gd")

var h       # hra

var okno: PanelContainer
var karta_dole: VBoxContainer
var karta: PanelContainer
var tma: ColorRect
var obsah: VBoxContainer
var druh := ""          # "panel" | "zapojenie" | "meranie"
var zariadenie := ""
var vybrana_zila = null
var mA = null
var mB = null
var posledne_v = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tma = ColorRect.new()
	tma.color = Color(0, 0, 0, 0.55)
	tma.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(tma)
	var stred := CenterContainer.new()
	stred.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stred)
	okno = PanelContainer.new()
	okno.add_theme_stylebox_override("panel", UI.panel_styl(Color(0.07, 0.08, 0.1, 0.97), 14))
	okno.custom_minimum_size = Vector2(1000, 800)
	stred.add_child(okno)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(980, 780)
	okno.add_child(sc)
	obsah = VBoxContainer.new()
	obsah.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	obsah.add_theme_constant_override("separation", 8)
	sc.add_child(obsah)
	# karta rozvádzača dole v strede – ako v pôvodnej hre
	karta_dole = VBoxContainer.new()
	karta_dole.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	karta_dole.alignment = BoxContainer.ALIGNMENT_END
	karta_dole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(karta_dole)
	var kc := CenterContainer.new()
	kc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karta_dole.add_child(kc)
	karta = PanelContainer.new()
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color.hex(0x1b1e23ff)
	ks.border_color = Color(1, 1, 1, 0.12)
	ks.set_border_width_all(1)
	ks.set_corner_radius_all(22)
	ks.set_content_margin_all(22)
	ks.shadow_color = Color(0, 0, 0, 0.5)
	ks.shadow_size = 24
	ks.shadow_offset = Vector2(0, 10)
	karta.add_theme_stylebox_override("panel", ks)
	karta.custom_minimum_size = Vector2(640, 0)
	kc.add_child(karta)
	var medzera := Control.new()
	medzera.custom_minimum_size = Vector2(0, 14)
	medzera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karta_dole.add_child(medzera)
	visible = false


func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	if e.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if not _zavri_schemu():
			zavri()
	elif druh == "zapojenie" and Klavesy.je(e, "rada") and porad.is_valid():
		get_viewport().set_input_as_handled()
		_zavri_schemu()      # rada sa ukazuje pod ňou
		porad.call()


var _schema: Control      # otvorené okno „Schéma zapojenia“


## Zavrie okno so schémou, ak je otvorené. Bez toho by ostalo visieť a prekrylo by ďalšiu obrazovku.
func _zavri_schemu() -> bool:
	if _schema == null or not is_instance_valid(_schema) or _schema.is_queued_for_deletion():
		return false
	_schema.visible = false
	_schema.queue_free()
	return true


var porad := Callable()      # rada na otvorenej obrazovke zapájania


func otvorena() -> bool:
	return visible


## Zapájanie a meranie majú nepriehľadné pozadie cez celú obrazovku – 3D izba sa za nimi nemusí kresliť.
func zakryva_vsetko() -> bool:
	return is_visible_in_tree() and (druh == "zapojenie" or (druh == "panel" and panel_meranie))


func zavri() -> void:
	h.uloz()
	if h.miestnost and (druh == "panel" or zariadenie == "panel"):
		h.miestnost.dvierka_rozvadzaca(false)
	_zavri_schemu()
	visible = false
	druh = ""
	h.zachyt_mys()
	h.ui.obnov()


## Hráč odchádza z izby: obrazovka zmizne aj s ňou, v novej scéne by jej tlačidlá siahali na zariadenia, ktoré tam nie sú.
func zrus() -> void:
	_zavri_schemu()
	visible = false
	druh = ""


func _otvor(d: String) -> void:
	if h._spustam:
		return
	_zavri_schemu()
	druh = d
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	prekresli()


func otvor_panel() -> void:
	if h.miestnost:
		h.miestnost.dvierka_rozvadzaca(true)
	panel_meranie = false
	panel_vnutro = false
	_otvor("panel")


func otvor_zapojenie(id: String) -> void:
	if id == "panel" and h.miestnost:
		h.miestnost.dvierka_rozvadzaca(true)
	zariadenie = id
	vybrana_zila = null
	_otvor("zapojenie")


func otvor_meranie() -> void:
	panel_meranie = true
	panel_vnutro = true
	_otvor("panel")


# --- pomocné prvky -----------------------------------------------------------

func _l(t: String, v := 18, f := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", v)
	l.add_theme_color_override("font_color", f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _b(t: String, f: Callable, zvyrazni := false, sirka := 0.0) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(sirka, 42)
	b.add_theme_font_size_override("font_size", 17)
	if zvyrazni:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.95, 0.8, 0.13)
		s.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", s)
		b.add_theme_color_override("font_color", Color.BLACK)
		b.add_theme_color_override("font_hover_color", Color.BLACK)
	b.pressed.connect(f)
	return b


func _farba(f: String) -> Color:
	return Color.html(E.FARBA_ZILY.get(f, "#888888"))


## Prístroj, ktorý hráč práve zapája (pre kamaráta), inak prázdne. Karta s ističmi a meranie sa nepočítajú.
func zapaja() -> String:
	if not visible:
		return ""
	return zariadenie if druh == "zapojenie" else ""


## Kamarát niečo zmenil (kľúče podľa zhoda.gd). Otvorená obrazovka sa nestavia nanovo: ťahaná žila, priblíženie
## aj rada ostanú, a prekreslí sa len vtedy, keď sa zmena týka prístroja, ktorý má hráč pred sebou.
var _po_pusteni := false
var obnov_zapojenie := Callable()


func zmena_zvonka(kluce: Array) -> void:
	var moje := false
	var pre_panel := druh == "panel" or zariadenie == "panel"
	for x in kluce:
		var p: PackedStringArray = str(x).split("\t")
		if p[0] in ["tp", "rt", "kryt", "wg"]:
			moje = moje or (p.size() > 1 and p[1] == ("panel" if druh == "panel" else zariadenie))
		elif p[0] == "odiz":
			moje = moje or (p.size() > 1 and p[1].begins_with(("panel" if druh == "panel" else zariadenie) + "@"))
		elif p[0] in ["mods", "hlavny", "mz", "tv", "okP"]:
			moje = moje or pre_panel
		elif p[0] in ["kable", "allW"]:
			moje = true
	if not moje:
		return
	if druh == "zapojenie" and obnov_zapojenie.is_valid():
		obnov_zapojenie.call()
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_po_pusteni = true          # hráč práve ťahá hrot skúšačky: prekreslí sa, až keď ho pustí
	else:
		prekresli()


var _vs := Vector2.ZERO      # veľkosť, pre ktorú je obrazovka poskladaná
var _vs_stoji := 0.0


## Hráč zmenil veľkosť okna alebo prepol celú obrazovku, kým zapája: kresba aj lišta sa poskladajú nanovo, inak by spodné
## tlačidlá ostali mimo obrazovky. Kým okno ešte ťahá, čaká sa.
func _sleduj_velkost(dt: float) -> void:
	if not visible or not zakryva_vsetko():
		return
	var vs := get_viewport().get_visible_rect().size
	if vs.is_equal_approx(_vs):
		_vs_stoji = 0.0
		return
	_vs_stoji += dt
	if _vs_stoji > 0.15 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_vs_stoji = 0.0
		prekresli()


func _process(dt: float) -> void:
	_sleduj_velkost(dt)
	if _po_pusteni and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_po_pusteni = false
		if visible:
			prekresli()


func prekresli() -> void:
	if h:
		h.uloz()
	_volne = null
	for c in obsah.get_children():
		c.queue_free()
	for c in karta.get_children():
		c.queue_free()
	var velke := druh == "zapojenie" or (druh == "panel" and panel_meranie)
	var vs := get_viewport().get_visible_rect().size
	_vs = vs
	# zapájanie a meranie ako v pôvodnej hre: cez celú obrazovku, kresba vľavo, lišta vpravo
	okno.custom_minimum_size = vs if velke else Vector2(1000, 800)
	okno.add_theme_stylebox_override("panel", _styl(Color.hex(0x16181cff), Color(0, 0, 0, 0), 0) if velke else UI.panel_styl(Color(0.07, 0.08, 0.1, 0.97), 14))
	okno.get_child(0).custom_minimum_size = okno.custom_minimum_size - (Vector2(0, 0) if velke else Vector2(20, 20))
	var len_karta := druh == "panel" and not panel_vnutro and not panel_meranie
	karta_dole.visible = len_karta
	okno.get_parent().visible = not len_karta
	tma.color = Color(0, 0, 0, 0.25 if len_karta else 0.55)
	if len_karta:
		_panel_karta()
		return
	match druh:
		"panel":
			_panel()
		"zapojenie":
			_zapojenie()
		"meranie":
			_meranie()


# --- rozvádzač ------------------------------------------------------------------

var panel_meranie := false
var _volne: Control      # voľné miesto v pravej lište pri zapájaní a meraní


## Kde v pravej lište je miesto na hlásenie (prázdne = okno nie je cez celú obrazovku, hlásenie patrí hore do stredu).
func volne_v_liste() -> Rect2:
	if _volne == null or not is_instance_valid(_volne) or not _volne.is_visible_in_tree():
		return Rect2()
	return _volne.get_global_rect()


var panel_vnutro := false   # false = karta s ističmi (ako v pôvodnej hre), true = DIN lišta / meranie

const KREM := Color(0.925, 0.922, 0.902)
const MODRA := Color(0.239, 0.486, 0.941)
const PISMO_NADPIS := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")
const PISMO_TUCNE := preload("res://pisma/Barlow-SemiBold.ttf")
const PISMO := preload("res://pisma/Barlow-Regular.ttf")


func _styl(farba: Color, okraj := Color(0, 0, 0, 0), r := 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = farba
	sb.border_color = okraj
	sb.set_border_width_all(1 if okraj.a > 0 else 0)
	sb.set_corner_radius_all(r)
	return sb


## Tlačidlo v štýle pôvodnej hry (modré hlavné, ostatné tmavé s jemným okrajom).
func _tl(text: String, f: Callable, hlavne := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 56)
	b.add_theme_font_override("font", PISMO_TUCNE if hlavne else PISMO)
	b.add_theme_font_size_override("font_size", 20)
	var n := _styl(MODRA if hlavne else Color(0.08, 0.086, 0.1, 0.9), Color(0, 0, 0, 0) if hlavne else Color(1, 1, 1, 0.14))
	var hv := n.duplicate()
	hv.bg_color = n.bg_color.lightened(0.12)
	hv.border_color = Color(0.945, 0.824, 0.125)
	hv.set_border_width_all(2)
	var pr := n.duplicate()
	pr.bg_color = n.bg_color.darkened(0.1)
	for st in [["normal", n], ["hover", hv], ["pressed", pr], ["focus", n]]:
		b.add_theme_stylebox_override(st[0], st[1])
	for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(fc, Color.hex(0xf2efe8ff))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(f)
	return b


## Modré (hlavné) alebo tmavé tlačidlo – mení sa podľa toho, či je práve na rade.
func _zvyrazni_tl(b: Button, on: bool) -> void:
	if b.has_meta("na_rade") and bool(b.get_meta("na_rade")) == on:
		return
	b.set_meta("na_rade", on)
	var n := _styl(MODRA if on else Color(0.08, 0.086, 0.1, 0.9), Color(0, 0, 0, 0) if on else Color(1, 1, 1, 0.14))
	var hv := n.duplicate()
	hv.bg_color = n.bg_color.lightened(0.12)
	hv.border_color = Color(0.945, 0.824, 0.125)
	hv.set_border_width_all(2)
	var pr := n.duplicate()
	pr.bg_color = n.bg_color.darkened(0.1)
	for st in [["normal", n], ["hover", hv], ["pressed", pr], ["focus", n]]:
		b.add_theme_stylebox_override(st[0], st[1])
	b.add_theme_font_override("font", PISMO_TUCNE if on else PISMO)


## Zoznam krokov pri zapájaní: fajka pri hotovom, žltý bod pri tom, čo je na rade.
func _postup_prac(v: VBoxContainer, kroky: Array) -> void:
	var podpis := str(kroky)
	if str(v.get_meta("podpis", "")) == podpis:
		return
	v.set_meta("podpis", podpis)
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	var na_rade := true
	for i in kroky.size():
		var hot: bool = kroky[i][1]
		var teraz := not hot and na_rade
		if teraz:
			na_rade = false
		var r := PanelContainer.new()
		var rs := _styl(Color(0.945, 0.824, 0.125, 0.13) if teraz else Color(1, 1, 1, 0.0), Color(0.945, 0.824, 0.125, 0.55) if teraz else Color(0, 0, 0, 0), 9)
		rs.content_margin_left = 9
		rs.content_margin_right = 11
		rs.content_margin_top = 4
		rs.content_margin_bottom = 5
		r.add_theme_stylebox_override("panel", rs)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(r)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 9)
		r.add_child(hb)
		var zn := _l("✓" if hot else str(i + 1), 16, Color(0.36, 0.86, 0.47) if hot else (Color(0.945, 0.824, 0.125) if teraz else Color(0.55, 0.57, 0.6)))
		zn.add_theme_font_override("font", PISMO_TUCNE)
		zn.autowrap_mode = TextServer.AUTOWRAP_OFF
		zn.custom_minimum_size.x = 16
		zn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hb.add_child(zn)
		var t := _l(kroky[i][0], 16, Color(0.62, 0.65, 0.68) if hot else (Color(0.95, 0.94, 0.91) if teraz else Color(0.76, 0.78, 0.8)))
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(t)
		if kroky[i][2] != "" and not hot:
			var p := _l(kroky[i][2], 15, Color(0.95, 0.94, 0.91) if teraz else Color(0.6, 0.62, 0.65))
			p.autowrap_mode = TextServer.AUTOWRAP_OFF
			hb.add_child(p)


## Kartička ističa: svetlý prístroj s páčkou hore (ZAP) alebo dole (VYP).
func _brk(nadpis: String, popis: String, zap: bool, hlavny_vyp: bool, f: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(140, 156)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	var n := _styl(KREM, Color(0, 0, 0, 0), 12)
	var hv := n.duplicate()
	hv.border_color = Color(0.945, 0.824, 0.125)
	hv.set_border_width_all(3)
	for st in [["normal", n], ["hover", hv], ["pressed", n], ["focus", n]]:
		b.add_theme_stylebox_override(st[0], st[1])
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_top = 12
	vb.offset_bottom = -8
	vb.offset_left = 6
	vb.offset_right = -6
	vb.alignment = BoxContainer.ALIGNMENT_BEGIN
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)
	# páčka
	var pc := CenterContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(pc)
	var telo := Panel.new()
	telo.custom_minimum_size = Vector2(30, 58)
	telo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	telo.add_theme_stylebox_override("panel", _styl(Color.hex(0x2b2d31ff), Color(0, 0, 0, 0), 6))
	pc.add_child(telo)
	var packa := Panel.new()
	packa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps: StyleBoxFlat
	if hlavny_vyp:
		ps = _styl(Color.hex(0xc8372dff), Color(0, 0, 0, 0), 4)
	else:
		ps = _styl(Color.hex(0x1d1f22ff), Color(0.53, 0.53, 0.53), 4)
		ps.set_border_width_all(2)
	packa.add_theme_stylebox_override("panel", ps)
	packa.position = Vector2(4, 4 if zap else 58 - 4 - 23)
	packa.size = Vector2(22, 23)
	telo.add_child(packa)
	var l1 := Label.new()
	l1.text = nadpis
	l1.add_theme_font_override("font", PISMO_TUCNE)
	l1.add_theme_font_size_override("font_size", 17)
	l1.add_theme_color_override("font_color", Color.hex(0x15171aff))
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(l1)
	var l2 := Label.new()
	l2.text = popis
	l2.add_theme_font_override("font", PISMO)
	l2.add_theme_font_size_override("font_size", 15)
	l2.add_theme_color_override("font_color", Color.hex(0x555555ff))
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(l2)
	# dlhý názov obvodu (alebo viac obvodov na jednom ističi): políčko sa natiahne, text nepretečie
	vb.minimum_size_changed.connect(func():
		var v := maxf(156.0, vb.get_combined_minimum_size().y + 22.0)
		if absf(b.custom_minimum_size.y - v) > 0.5:
			b.set_deferred("custom_minimum_size", Vector2(140, v)))
	b.pressed.connect(func():
		f.call()
		prekresli())
	return b


## Rozvádzač po otvorení – rovnaká karta ako v pôvodnej hre.
func _panel_karta() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	karta.add_child(vb)
	# hlavička: názov + stav
	var hl := HBoxContainer.new()
	var nad := Label.new()
	nad.text = JZ.t("Rozvádzač")
	nad.add_theme_font_override("font", PISMO_NADPIS)
	nad.add_theme_font_size_override("font_size", 30)
	nad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.add_child(nad)
	var pod_napatim: bool = h.hlavny
	var stav := Label.new()
	stav.text = JZ.t("Pod napätím") if pod_napatim else JZ.t("Hlavný vypínač VYP")
	stav.add_theme_font_override("font", PISMO_TUCNE)
	stav.add_theme_font_size_override("font_size", 17)
	stav.add_theme_color_override("font_color", Color.hex(0xff8a80ff) if pod_napatim else Color.hex(0x7fe39aff))
	var ss := _styl(Color(0.898, 0.282, 0.231, 0.18) if pod_napatim else Color(0.184, 0.659, 0.29, 0.18), Color(0, 0, 0, 0), 99)
	ss.content_margin_left = 14
	ss.content_margin_right = 14
	ss.content_margin_top = 4
	ss.content_margin_bottom = 4
	stav.add_theme_stylebox_override("normal", ss)
	stav.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hl.add_child(stav)
	vb.add_child(hl)
	# ističe
	var mriezka := GridContainer.new()
	mriezka.columns = 4
	mriezka.add_theme_constant_override("h_separation", 10)
	mriezka.add_theme_constant_override("v_separation", 10)
	vb.add_child(mriezka)
	var hm: String = JZ.t("ZAP") if h.hlavny else JZ.t("VYP") + (" · 0 V ✓" if h.okP else "")
	mriezka.add_child(_brk(JZ.t("Hlavný vypínač"), hm, h.hlavny, true, func(): h.prepni_istic("main")))
	var zoznam: Array = h.mods.filter(func(m): return m["t"] != "main")
	zoznam.sort_custom(func(a, b): return int(a["slot"]) < int(b["slot"]))
	for m in zoznam:
		var mena: Array = []
		for c in h.el.obvody():
			if h.el.modul_obvodu(c) == m:
				mena.append(c["n"])
		var popis: String = ", ".join(mena) if mena.size() else JZ.t(str(m.get("lbl", "")))
		if popis == "":
			popis = JZ.t("nič nenapája")
		var mid: String = m["id"]
		mriezka.add_child(_brk(JZ.t("%s · poz. %d") % [E.znacka(m["t"]), int(m["slot"]) + 1], popis, bool(m["on"]), false, func(): h.prepni_istic(mid)))
	# tlačidlá
	if h.inv.has("tester"):
		vb.add_child(_tl(JZ.t("Merať skúšačkou"), func():
			panel_meranie = true
			panel_vnutro = true
			prekresli(), true))
	else:
		var bez := _l(JZ.t("Na meranie potrebuješ skúšačku. Nájdi ju."), 16, Color.hex(0xa7abb1ff))
		vb.add_child(bez)
	var hotovo: bool = h.el.hotove("panel") and h.el.osadene() >= h.el.treba_osadit()
	vb.add_child(_tl(JZ.t("Otvoriť rozvádzač: DIN lišta a svorky") + (" ✓" if hotovo else ""), func():
		if h.el.bezpecny_panel():
			panel_meranie = false
			otvor_zapojenie("panel")))
	var nove := false
	for t in h.inv:
		if E.I2M.has(t) and int(h.inv[t]) > 0:
			nove = true
	if nove and h.el.osadene() < h.el.treba_osadit():
		vb.add_child(_l(JZ.t("Nové ističe osadíš vo vnútri rozvádzača na DIN lištu."), 16, Color.hex(0xa7abb1ff)))
	vb.add_child(_tl(JZ.t("Zavrieť"), zavri))


func _panel() -> void:
	if panel_meranie:
		_meranie_obr()
		return
	var hl := HBoxContainer.new()
	var nad := _l(JZ.t("Rozvádzač"), 28)
	nad.autowrap_mode = TextServer.AUTOWRAP_OFF
	hl.add_child(nad)
	var stav := _l("   " + (JZ.t("Pod napätím") if h.hlavny else JZ.t("Hlavný vypínač VYP") + (JZ.t(" · overené 0 V") if h.okP else "")), 18, Color(1, 0.45, 0.4) if h.hlavny else Color(0.5, 0.9, 0.6))
	stav.autowrap_mode = TextServer.AUTOWRAP_OFF
	hl.add_child(stav)
	obsah.add_child(hl)
	var tip := JZ.t("Meranie: klikni na prvý a druhý bod. Najprv L1 prívod a lištu N, potom výstup vypnutého ističa proti N aj PE.") if panel_meranie else JZ.t("Klik na prístroj ho zapne alebo vypne. Nový istič z inventára osadíš kliknutím na žlté voľné miesto, jeho žltý krúžok hore prepojí vstup na fázu.")
	obsah.add_child(_l(tip, 16, Color(1, 1, 1, 0.65)))
	var kr := preload("res://skripty/panel_kresba.gd").new()
	kr.nastav(h)
	kr.meranie = panel_meranie
	kr.zmena.connect(func(): h.uloz(); h.ui.obnov())
	var stred := CenterContainer.new()
	stred.add_child(kr)
	obsah.add_child(stred)
	var rad := HBoxContainer.new()
	rad.add_theme_constant_override("separation", 10)
	if h.inv.has("tester"):
		rad.add_child(_b(JZ.t("Koniec merania") if panel_meranie else JZ.t("Merať skúšačkou"), func():
			panel_meranie = not panel_meranie
			prekresli(), true, 240))
	else:
		var bez := _l(JZ.t("Na meranie potrebuješ skúšačku."), 16, Color(1, 1, 1, 0.6))
		bez.autowrap_mode = TextServer.AUTOWRAP_OFF
		rad.add_child(bez)
	rad.add_child(_b(JZ.t("Zapojiť žily (svorky a lišty)") + (" ✓" if h.el.hotove("panel") else ""), func():
		if h.el.bezpecny_panel():
			if h.el.zily("panel").is_empty():
				h.ui.oznam(JZ.t("Do rozvádzača zatiaľ nevedie žiadny kábel."))
			else:
				otvor_zapojenie("panel"), false, 320))
	rad.add_child(_b(JZ.t("Späť"), func():
		panel_meranie = false
		panel_vnutro = false
		prekresli(), false, 140))
	rad.add_child(_b(JZ.t("Zavrieť"), zavri, false, 140))
	obsah.add_child(rad)


## Skúška beznapäťového stavu – ako v pôvodnej hre: rozvádzač, skúšačka s hrotmi
## a vpravo zoznam, čo treba zmerať.
func _meranie_obr() -> void:
	var kr := preload("res://skripty/panel_kresba.gd").new()
	kr.nastav(h)
	kr.meranie = true
	var mr := _mriezka(Vector2(360.0, kr._vyska))
	kr.S = mr[2]
	kr.custom_minimum_size = Vector2(360.0, kr._vyska) * kr.S
	mr[0].add_child(kr)
	var prava: VBoxContainer = mr[1]
	_nadpis_listy(prava, JZ.t("Skúška beznapäťového stavu"))
	var pop := _l(JZ.t("Potiahni červený a čierny hrot skúšačky na svorky (alebo klikni na bod). Žlté krúžky ukazujú, kde treba merať."), 15, Color.hex(0xc9cdd2ff))
	pop.custom_minimum_size = Vector2(300, 0)
	prava.add_child(pop)
	var zoz := VBoxContainer.new()
	zoz.add_theme_constant_override("separation", 8)
	prava.add_child(zoz)
	var obnov := func():
		for c in zoz.get_children():
			c.queue_free()
		for u in kr.ulohy():
			var pc := PanelContainer.new()
			var farby := {"ok": [Color(0.18, 0.66, 0.29, 0.18), Color.hex(0x7fe39aff)], "cur": [Color(0.95, 0.82, 0.13, 0.16), Color.hex(0xf1d220ff)], "warn": [Color(0.9, 0.28, 0.23, 0.18), Color.hex(0xff8a80ff)], "na": [Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.45)], "": [Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.75)]}
			var f: Array = farby.get(u[0], farby[""])
			var sb := _styl(f[0], Color(0, 0, 0, 0), 10)
			sb.set_content_margin_all(10)
			pc.add_theme_stylebox_override("panel", sb)
			var l := _l(("✓ " if u[0] == "ok" else "") + u[1], 15, f[1])
			pc.add_child(l)
			zoz.add_child(pc)
	obnov.call()
	kr.zmena.connect(func():
		h.uloz()
		h.ui.obnov()
		obnov.call())
	var med2 := Control.new()
	med2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prava.add_child(med2)
	_volne = med2
	prava.add_child(_tl("Hotovo", func():
		panel_meranie = false
		panel_vnutro = false
		prekresli(), true))


## Okno „📘 Schéma zapojenia“ – obrázok a vysvetlenie ako v pôvodnej hre.
func _ukaz_schemu(id: String) -> void:
	if h.el.zily(id).is_empty():
		h.ui.oznam(JZ.t("Najprv sem priveď kábel – potom ti ukážem, ako ho zapojiť."))
		return
	_zavri_schemu()
	var vrstva := ColorRect.new()
	_schema = vrstva
	vrstva.color = Color(0.03, 0.04, 0.055, 0.78)
	vrstva.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vrstva.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(vrstva)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vrstva.add_child(cc)
	var karta2 := PanelContainer.new()
	var ks := _styl(Color.hex(0xf6f3ecff), Color(0, 0, 0, 0), 18)
	ks.set_content_margin_all(18)
	karta2.add_theme_stylebox_override("panel", ks)
	cc.add_child(karta2)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(900, 764)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# tlačidlo je pod posuvnou časťou, aby ho bolo vidno vždy
	var stlp := VBoxContainer.new()
	stlp.add_theme_constant_override("separation", 12)
	karta2.add_child(stlp)
	stlp.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)
	var sk := preload("res://skripty/schema_kresba.gd").new()
	sk.nastav(h, id, 860)
	var nm: String = JZ.t("Krabica") if h.el.pristroj(id) == "box" else (JZ.t("Rozvádzač") if id == "panel" else h.nazov(id))
	var nad := _l(JZ.t("📘 Schéma zapojenia – ") + nm, 22, Color.hex(0x15171aff))
	nad.add_theme_font_override("font", PISMO_TUCNE)
	v.add_child(nad)
	v.add_child(_l(JZ.t("Káble: ") + sk.kable_text(), 15, Color.hex(0x5a5f66ff)))
	v.add_child(sk)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.custom_minimum_size = Vector2(860, 0)
	rt.add_theme_color_override("default_color", Color.hex(0x15171aff))
	rt.add_theme_font_size_override("normal_font_size", 15)
	rt.add_theme_font_size_override("bold_font_size", 15)
	rt.add_theme_font_override("normal_font", PISMO)
	rt.add_theme_font_override("bold_font", PISMO_TUCNE)
	rt.text = sk.text_bb()
	v.add_child(rt)
	var cl := _tl(JZ.t("Rozumiem, idem zapájať"), func(): vrstva.queue_free(), true)
	cl.custom_minimum_size = Vector2(320, 52)
	cl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stlp.add_child(cl)
	vrstva.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and not karta2.get_global_rect().has_point(ev.global_position):
			vrstva.queue_free())


func _istic(nadpis: String, popis: String, zap: bool, f: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(220, 110)
	b.text = "%s\n%s\n%s" % [nadpis, JZ.t("▲ ZAP") if zap else JZ.t("▼ VYP"), popis]
	b.add_theme_font_size_override("font_size", 16)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.16, 0.3, 0.18) if zap else Color(0.32, 0.12, 0.11)
	s.set_corner_radius_all(10)
	s.border_color = Color(1, 1, 1, 0.25)
	s.set_border_width_all(1)
	b.add_theme_stylebox_override("normal", s)
	var s2 := s.duplicate()
	s2.bg_color = s.bg_color.lightened(0.15)
	b.add_theme_stylebox_override("hover", s2)
	b.pressed.connect(func():
		f.call()
		prekresli())
	return b


# --- zapojenie žíl -----------------------------------------------------------------

## Rozloženie obrazovky zapájania z pôvodnej hry: vľavo kresba na celú výšku, vpravo lišta 300 bodov.
## Vráti [ľavá plocha, pravá lišta, mierka kresby].
func _mriezka(vb: Vector2) -> Array:
	var vs := get_viewport().get_visible_rect().size
	var okraj := MarginContainer.new()
	for m in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		okraj.add_theme_constant_override(m, 12 if m != "margin_left" and m != "margin_right" else 16)
	okraj.custom_minimum_size = vs
	obsah.add_child(okraj)
	var riadok := HBoxContainer.new()
	riadok.add_theme_constant_override("separation", 16)
	okraj.add_child(riadok)
	var lava := PanelContainer.new()
	lava.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lava.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	lava.add_child(_stena_v_pozadi())
	lava.clip_contents = true
	riadok.add_child(lava)
	var cc := CenterContainer.new()
	lava.add_child(cc)
	var prava := VBoxContainer.new()
	prava.custom_minimum_size = Vector2(300, 0)
	prava.add_theme_constant_override("separation", 8)
	riadok.add_child(prava)
	var vyska := vs.y - 24.0
	var sirka := vs.x - 32.0 - 16.0 - 300.0
	var mierka: float = min(vyska / vb.y, sirka / vb.x)
	return [cc, prava, mierka]


## Za prístrojom je stena z miestnosti (omietka, tehla, kameň, dosky) vo farbe kapitoly, osvetlená čelovkou.
func _stena_v_pozadi() -> Control:
	var Z := preload("res://skripty/zdroje.gd")
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Color.hex(0x1c1f24ff)
	var typ := str(h.k.get("wtex", "plaster"))
	var mt: StandardMaterial3D = Z.povrch(typ if typ != "wtile" else "plaster", 1.0, 1.0, Z.farba(h.k.get("wall", 0xd8c6a6)))
	if mt.albedo_texture == null or mt.normal_texture == null:
		return r   # bez balíka s textúrami ostane tmavé pozadie
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shadery/stena_2d.gdshader")
	sm.set_shader_parameter("tex", mt.albedo_texture)
	sm.set_shader_parameter("nor", mt.normal_texture)
	sm.set_shader_parameter("farba", Vector3(mt.albedo_color.r, mt.albedo_color.g, mt.albedo_color.b))
	r.material = sm
	r.resized.connect(func(): sm.set_shader_parameter("pomer", r.size.x / maxf(r.size.y, 1.0)))
	return r


func _nadpis_listy(prava: VBoxContainer, text: String) -> void:
	var nad := _l(text, 22)
	nad.add_theme_font_override("font", PISMO_TUCNE)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 6)
	m.add_child(nad)
	prava.add_child(m)


func _zapojenie() -> void:
	var id := zariadenie
	var kr := preload("res://skripty/zapojenie_kresba.gd").new()
	kr.nastav(h, id)
	var mr := _mriezka(kr._vb())
	kr.S = mr[2]
	kr.custom_minimum_size = kr._vb() * kr.S
	mr[0].add_child(kr)
	var prava: VBoxContainer = mr[1]
	_nadpis_listy(prava, JZ.t("Rozvádzač: DIN lišta a svorky") if id == "panel" else JZ.t("Zapojenie: ") + h.nazov(id))
	# hra s kamarátom: či je pri tom istom prístroji, alebo čo zapája inde
	var kam := _l("", 15, Color(0.55, 0.85, 1.0))
	kam.custom_minimum_size = Vector2(300, 0)
	kam.visible = false
	prava.add_child(kam)
	if h.siet and h.siet.zapnute():
		var cas := Timer.new()
		cas.wait_time = 0.4
		cas.autostart = true
		kam.add_child(cas)
		var ukaz := func():
			kam.text = h.siet.co_robi(id)
			kam.visible = kam.text != ""
		ukaz.call()
		cas.timeout.connect(ukaz)
	var krok := _l("", 15, Color.hex(0xc9cdd2ff))
	krok.custom_minimum_size = Vector2(300, 0)
	prava.add_child(krok)
	# postup prác: čo je hotové a čo je práve na rade
	var zoznam := VBoxContainer.new()
	zoznam.add_theme_constant_override("separation", 4)
	var zk := MarginContainer.new()
	zk.add_theme_constant_override("margin_top", 8)
	zk.add_child(zoznam)
	prava.add_child(zk)
	# rada: čo je práve na rade a prečo (tlačidlo alebo kláves Rada); zmizne, keď hráč niečo zmení
	var rp := PanelContainer.new()
	var rs := _styl(Color(0.945, 0.824, 0.125, 0.13), Color(0.945, 0.824, 0.125, 0.75), 12)
	rs.set_content_margin_all(12)
	rp.add_theme_stylebox_override("panel", rs)
	var rt := _l("", 16, Color.hex(0xf6e9b0ff))
	rt.custom_minimum_size = Vector2(270, 0)
	rt.add_theme_font_override("font", PISMO_TUCNE)
	rp.add_child(rt)
	rp.visible = false
	prava.add_child(rp)
	# legenda „Farby žíl“ (ako v pôvodnej hre, skrytá, kým ju nezapneš)
	var leg := PanelContainer.new()
	var ls := _styl(Color.hex(0xf2efe8ff), Color(0, 0, 0, 0), 14)
	ls.set_content_margin_all(14)
	leg.add_theme_stylebox_override("panel", ls)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	leg.add_child(lv)
	var lt := _l(JZ.t("Farby žíl"), 17, Color.hex(0x15171aff))
	lt.add_theme_font_override("font", PISMO_TUCNE)
	lv.add_child(lt)
	for f in [[JZ.t("hnedá"), JZ.t("hnedá – fáza L (pri 5 žilách L1)")], [JZ.t("čierna"), JZ.t("čierna – L2, pri vypínači vývod k svetlu")], [JZ.t("sivá"), JZ.t("sivá – L3, v kábli CYKY-O rezerva")], [JZ.t("modrá"), JZ.t("modrá – nulový vodič N")], [JZ.t("zelenožltá"), JZ.t("zelenožltá – ochranný vodič PE")]]:
		var rr := HBoxContainer.new()
		var r := ColorRect.new()
		r.color = _farba(f[0]) if f[0] != "zelenožltá" else Color(0.55, 0.75, 0.2)
		r.custom_minimum_size = Vector2(28, 8)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rr.add_child(r)
		var ll := _l("  " + f[1], 14, Color.hex(0x15171aff))
		ll.autowrap_mode = TextServer.AUTOWRAP_OFF
		rr.add_child(ll)
		lv.add_child(rr)
	for t in ["Pri prístroji najprv odskrutkuj kryt. V rozvádzači žily ukladaj do lišty po krajoch, aby nezakrývali svorky ani popisy. Na konci kryt nasaď a skrutky dotiahni.", JZ.t("Vypínač prerušuje fázu: prívod L, vývod ↑ ide na svetlo. Vo WAGO krabici spoj do jednej svorky vždy rovnaké vodiče. Nevyužitú žilu zaizoluj.")]:
		var lp := _l(t, 14, Color.hex(0x15171aff))
		lp.custom_minimum_size = Vector2(270, 0)
		lv.add_child(lp)
	leg.visible = false
	prava.add_child(leg)
	var medzera := Control.new()
	medzera.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prava.add_child(medzera)
	_volne = medzera
	var hint := _l(JZ.t("Nevieš, kam žila patrí? Rada ti to ukáže.") + "\n" + (JZ.t("Kríž: ďalšia svorka · podržané %s: ťahanie žily · pravá páčka: priblíženie") % Klavesy.nazov("pouzit") if Klavesy.ovladac else JZ.t("Koliesko myši: priblíženie · pravé tlačidlo: posun · dvojklik pravým: pôvodná veľkosť")), 13, Color.hex(0xa7abb1ff))
	hint.custom_minimum_size = Vector2(300, 0)
	prava.add_child(hint)
	var b_sch := _tl(JZ.t("📘 Schéma zapojenia"), func(): _ukaz_schemu(id))
	var sch_st := _styl(Color.hex(0xe0a83aff), Color(0, 0, 0, 0), 14)
	b_sch.add_theme_stylebox_override("normal", sch_st)
	var sch_h := sch_st.duplicate()
	sch_h.bg_color = sch_st.bg_color.lightened(0.1)
	b_sch.add_theme_stylebox_override("hover", sch_h)
	for fc in ["font_color", "font_hover_color", "font_pressed_color"]:
		b_sch.add_theme_color_override(fc, Color.hex(0x1a1300ff))
	b_sch.add_theme_font_override("font", PISMO_TUCNE)
	prava.add_child(b_sch)
	porad = func():
		rt.text = kr.poradca.porad()
		if not h.porucha.is_empty() and id in h.POR.zle(h):
			h.prezradene()   # rada ukázala chybu: tá stojí hviezdičku
		rp.visible = true
		leg.visible = false
		zk.visible = true
		hint.visible = false
		if h.zv:
			h.zv.hraj("cvak", -18.0, 1.7)
	var dvojica := HBoxContainer.new()
	dvojica.add_theme_constant_override("separation", 8)
	var b_rad := _tl("%s   %s" % [JZ.t("Rada"), Klavesy.tlacidlo("batoh") if Klavesy.ovladac else Klavesy.nazov("rada")], func(): porad.call())      # krížom sa tu skáče po svorkách, radu má tlačidlo Y
	var b_far := _tl(JZ.t("Farby žíl"), func():
		leg.visible = not leg.visible
		zk.visible = not leg.visible
		rp.visible = false)
	for b in [b_rad, b_far]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
		dvojica.add_child(b)
	prava.add_child(dvojica)
	var b_odiz := _tl(JZ.t("Odizolovať"), kr.odizoluj)
	var b_kryt := _tl(JZ.t("Nasadiť veko") if h.el.pristroj(id) == "box" else JZ.t("Nasadiť kryt"), kr.nasad_kryt)
	prava.add_child(b_odiz)
	prava.add_child(b_kryt)
	var b_hot := _tl("Hotovo", func():
		if h.el.vsetko_zapojene(id) and h.el.kryt(id)["st"] == "on":
			h.ui.oznam(JZ.t("%s: zapojené a kryt je priskrutkovaný. Či je to správne, ukáže zapnutie ističa.") % (JZ.t("Rozvádzač") if id == "panel" else h.nazov(id)), 3.8)
		elif h.el.kryt(id)["st"] != "on":
			h.ui.oznam(JZ.t("%s: kryt ešte nie je priskrutkovaný.") % (JZ.t("Rozvádzač") if id == "panel" else h.nazov(id)))
		if id == "panel":
			otvor_panel()
		else:
			zavri())
	prava.add_child(b_hot)
	var obnov := func():
		var st: String = kr.kryt_stav()
		krok.text = kr.krok_text()
		b_odiz.visible = st == "off" and not kr.vsetky_odizolovane()
		b_kryt.visible = st == "off"
		# modré je vždy len to tlačidlo, ktoré je práve na rade
		var pp: Array = kr.postup()
		_postup_prac(zoznam, pp)
		var teraz := ""
		for x in pp:
			if not x[1]:
				teraz = x[0]
				break
		_zvyrazni_tl(b_odiz, teraz == JZ.t("Odizoluj káble"))
		_zvyrazni_tl(b_kryt, teraz in [JZ.t("Nasaď kryt"), JZ.t("Nasaď veko")])
		_zvyrazni_tl(b_hot, teraz == "")
	obnov.call()
	obnov_zapojenie = func():
		if not is_instance_valid(kr) or kr.is_queued_for_deletion():
			return
		kr.zmena_zvonka()
		if kr.poradca.bod.is_empty():
			rp.visible = false
			hint.visible = true
		obnov.call()
	kr.zmena.connect(func():
		rp.visible = false
		hint.visible = true
		h.uloz()
		h.ui.obnov()
		obnov.call())


# --- meranie skúšačkou ------------------------------------------------------------------

func _meranie() -> void:
	obsah.add_child(_l(JZ.t("Meranie skúšačkou"), 28))
	obsah.add_child(_l(JZ.t("Vyber prvý a druhý hrot. Najprv skúšačku over na prívode (L1 proti N), potom zmeraj výstup vypnutého ističa proti N aj proti PE."), 16, Color(1, 1, 1, 0.65)))
	var displej := _l("— V" if posledne_v == null else "%d V" % posledne_v, 44, Color(0.4, 1, 0.55) if (posledne_v == null or posledne_v == 0) else Color(1, 0.4, 0.3))
	obsah.add_child(displej)
	var dva := HBoxContainer.new()
	dva.add_theme_constant_override("separation", 24)
	obsah.add_child(dva)
	var body: Array = h.el.meracie_body()
	for strana in ["A", "B"]:
		var st := VBoxContainer.new()
		st.custom_minimum_size.x = 440
		dva.add_child(st)
		st.add_child(_l(JZ.t("Hrot ") + (JZ.t("1 (skúšačka)") if strana == "A" else JZ.t("2 (druhý hrot)")), 18, UI.ZLTA))
		var flow := HFlowContainer.new()
		st.add_child(flow)
		for b in body:
			var vybrany: bool = (mA if strana == "A" else mB) == b["id"]
			var tl := Button.new()
			tl.text = ("● " if vybrany else "") + b["n"]
			tl.custom_minimum_size = Vector2(210, 34)
			if vybrany:
				tl.add_theme_color_override("font_color", UI.ZLTA)
			tl.pressed.connect(func():
				if strana == "A":
					mA = b["id"]
				else:
					mB = b["id"]
				_zmeraj(body)
				prekresli())
			flow.add_child(tl)
	obsah.add_child(HSeparator.new())
	obsah.add_child(_b(JZ.t("Späť k rozvádzaču"), otvor_panel))


func _zmeraj(body: Array) -> void:
	if mA == null or mB == null or mA == mB:
		posledne_v = null
		return
	var a = null
	var b = null
	for x in body:
		if x["id"] == mA:
			a = x
		if x["id"] == mB:
			b = x
	posledne_v = h.el.zmeraj(a, b)
	h.ui.obnov()
