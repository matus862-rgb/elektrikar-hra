extends Control
## 2D obrazovky: rozvádzač (ističe), zapojenie žíl do svoriek a meranie skúšačkou.

const UI := preload("res://skripty/rozhranie.gd")
const E := preload("res://skripty/elektrina.gd")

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
	if visible and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		zavri()


func otvorena() -> bool:
	return visible


func zavri() -> void:
	h.uloz()
	if h.miestnost and (druh == "panel" or zariadenie == "panel"):
		h.miestnost.dvierka_rozvadzaca(false)
	visible = false
	druh = ""
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	h.ui.obnov()


func _otvor(d: String) -> void:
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


func prekresli() -> void:
	if h:
		h.uloz()
	for c in obsah.get_children():
		c.queue_free()
	for c in karta.get_children():
		c.queue_free()
	var len_karta := druh == "panel" and not panel_vnutro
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
	nad.text = "Rozvádzač"
	nad.add_theme_font_override("font", PISMO_NADPIS)
	nad.add_theme_font_size_override("font_size", 30)
	nad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.add_child(nad)
	var pod_napatim: bool = h.hlavny
	var stav := Label.new()
	stav.text = "Pod napätím" if pod_napatim else "Hlavný vypínač VYP"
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
	var hm := "ZAP" if h.hlavny else "VYP" + (" · 0 V ✓" if h.okP else "")
	mriezka.add_child(_brk("Hlavný vypínač", hm, h.hlavny, true, func(): h.prepni_istic("main")))
	var zoznam: Array = h.mods.filter(func(m): return m["t"] != "main")
	zoznam.sort_custom(func(a, b): return int(a["slot"]) < int(b["slot"]))
	for m in zoznam:
		var mena: Array = []
		for c in h.el.obvody():
			if h.el.modul_obvodu(c) == m:
				mena.append(c["n"])
		var popis: String = ", ".join(mena) if mena.size() else str(m.get("lbl", "nič nenapája"))
		if popis == "":
			popis = "nič nenapája"
		var mid: String = m["id"]
		mriezka.add_child(_brk("%s · poz. %d" % [E.MT[m["t"]]["lab"], int(m["slot"]) + 1], popis, bool(m["on"]), false, func(): h.prepni_istic(mid)))
	# tlačidlá
	if h.inv.has("tester"):
		vb.add_child(_tl("Merať skúšačkou", func():
			panel_meranie = true
			panel_vnutro = true
			prekresli(), true))
	else:
		var bez := _l("Na meranie potrebuješ skúšačku. Nájdi ju.", 16, Color.hex(0xa7abb1ff))
		vb.add_child(bez)
	var hotovo: bool = h.el.hotove("panel") and h.el.osadene() >= h.el.treba_osadit()
	vb.add_child(_tl("Otvoriť rozvádzač: DIN lišta a svorky" + (" ✓" if hotovo else ""), func():
		panel_meranie = false
		panel_vnutro = true
		prekresli()))
	var nove := false
	for t in h.inv:
		if E.I2M.has(t) and int(h.inv[t]) > 0:
			nove = true
	if nove and h.el.osadene() < h.el.treba_osadit():
		vb.add_child(_l("Nové ističe osadíš vo vnútri rozvádzača na DIN lištu.", 16, Color.hex(0xa7abb1ff)))
	vb.add_child(_tl("Zavrieť", zavri))


func _panel() -> void:
	if panel_meranie:
		_meranie_obr()
		return
	var hl := HBoxContainer.new()
	var nad := _l("Rozvádzač", 28)
	nad.autowrap_mode = TextServer.AUTOWRAP_OFF
	hl.add_child(nad)
	var stav := _l("   " + ("Pod napätím" if h.hlavny else "Hlavný vypínač VYP" + (" · overené 0 V" if h.okP else "")), 18, Color(1, 0.45, 0.4) if h.hlavny else Color(0.5, 0.9, 0.6))
	stav.autowrap_mode = TextServer.AUTOWRAP_OFF
	hl.add_child(stav)
	obsah.add_child(hl)
	var tip := "Meranie: klikni na prvý a druhý bod. Najprv L1 prívod a lištu N, potom výstup vypnutého ističa proti N aj PE." if panel_meranie else "Klik na prístroj ho zapne alebo vypne. Nový istič z inventára osadíš kliknutím na žlté voľné miesto, jeho žltý krúžok hore prepojí vstup na fázu."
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
		rad.add_child(_b("Koniec merania" if panel_meranie else "Merať skúšačkou", func():
			panel_meranie = not panel_meranie
			prekresli(), true, 240))
	else:
		var bez := _l("Na meranie potrebuješ skúšačku.", 16, Color(1, 1, 1, 0.6))
		bez.autowrap_mode = TextServer.AUTOWRAP_OFF
		rad.add_child(bez)
	rad.add_child(_b("Zapojiť žily (svorky a lišty)" + (" ✓" if h.el.hotove("panel") else ""), func():
		if h.el.bezpecny_panel():
			if h.el.zily("panel").is_empty():
				h.ui.oznam("Do rozvádzača zatiaľ nevedie žiadny kábel.")
			else:
				otvor_zapojenie("panel"), false, 320))
	rad.add_child(_b("Späť", func():
		panel_meranie = false
		panel_vnutro = false
		prekresli(), false, 140))
	rad.add_child(_b("Zavrieť", zavri, false, 140))
	obsah.add_child(rad)


## Skúška beznapäťového stavu – ako v pôvodnej hre: rozvádzač, skúšačka s hrotmi
## a vpravo zoznam, čo treba zmerať.
func _meranie_obr() -> void:
	var nad := _l("Skúška beznapäťového stavu", 28)
	nad.add_theme_font_override("font", PISMO_NADPIS)
	obsah.add_child(nad)
	obsah.add_child(_l("Potiahni červený a čierny hrot skúšačky na svorky (alebo klikni na bod). Žlté krúžky ukazujú, kde treba merať.", 15, Color(1, 1, 1, 0.65)))
	var riadok := HBoxContainer.new()
	riadok.add_theme_constant_override("separation", 16)
	obsah.add_child(riadok)
	var kr := preload("res://skripty/panel_kresba.gd").new()
	kr.nastav(h)
	kr.meranie = true
	riadok.add_child(kr)
	var prava := VBoxContainer.new()
	prava.custom_minimum_size = Vector2(400, 0)
	prava.add_theme_constant_override("separation", 14)
	riadok.add_child(prava)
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
	prava.add_child(_tl("Hotovo", func():
		panel_meranie = false
		panel_vnutro = false
		prekresli(), true))


func _istic(nadpis: String, popis: String, zap: bool, f: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(220, 110)
	b.text = "%s\n%s\n%s" % [nadpis, "▲ ZAP" if zap else "▼ VYP", popis]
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

func _zapojenie() -> void:
	var id := zariadenie
	obsah.add_child(_l("Zapojenie: " + h.nazov(id), 28))
	var napoveda := "Potiahni žilu myšou do svorky, kam patrí (alebo klikni na žilu a potom na svorku). Nevyužitú žilu daj do izolácie."
	if h.el.pristroj(id) == "box":
		napoveda = "Žily, ktoré patria k sebe, potiahni do rovnakej WAGO svorky. Nevyužitú žilu zaizoluj."
	elif id == "panel":
		napoveda = "Fázu na výstup ističa, modrý nulák na lištu N (pri chrániči na jeho svorku N), zelenožltý na lištu PE."
	obsah.add_child(_l(napoveda, 16, Color(1, 1, 1, 0.65)))
	var kr := preload("res://skripty/zapojenie_kresba.gd").new()
	kr.nastav(h, id)
	var krok := _l("", 19, UI.ZLTA)
	obsah.add_child(krok)
	var stred := CenterContainer.new()
	stred.add_child(kr)
	obsah.add_child(stred)
	var tlac := HBoxContainer.new()
	tlac.add_theme_constant_override("separation", 10)
	var b_odiz := _b("Odizolovať káble", kr.odizoluj, true, 260)
	var b_kryt := _b("Nasadiť kryt", kr.nasad_kryt, false, 220)
	tlac.add_child(b_odiz)
	tlac.add_child(b_kryt)
	obsah.add_child(tlac)
	var obnov := func():
		var st: String = kr.kryt_stav()
		var p: Dictionary = h.el.tp(id)
		var zostava := 0
		var neulozene := 0
		var r: Dictionary = h.rt.get(id, {})
		for z in h.el.zily(id):
			if h.el.odizolovany(id, z["k"].split("#")[0]) and not p.has(z["k"]):
				zostava += 1
			if id == "panel" and p.has(z["k"]) and not r.has(z["k"]):
				neulozene += 1
		b_odiz.visible = st == "off" and not kr.vsetky_odizolovane()
		b_kryt.visible = st == "off"
		if st == "on":
			krok.text = "Kryt je priskrutkovaný. Hotovo." if h.el.vsetko_zapojene(id) else "Najprv odskrutkuj kryt: klikni na každú skrutku."
		elif st == "loose":
			krok.text = "Kryt je nasadený. Klikni na skrutky a dotiahni ich."
		elif not kr.vsetky_odizolovane():
			krok.text = "Odizoluj káble: zlož plášť a obnaž konce žíl."
		elif zostava > 0:
			krok.text = "Pretiahni žily na svorky. Zostáva: %d." % zostava
		elif neulozene > 0:
			krok.text = "Ulož žily do lišty po krajoch: klikni na oranžovú žilu – vľavo ide do ľavej lišty, vpravo do pravej. Zostáva: %d." % neulozene
		else:
			krok.text = "Všetko je zapojené. Nasaď kryt a priskrutkuj ho."
	obnov.call()
	kr.zmena.connect(func():
		h.uloz()
		h.ui.obnov()
		obnov.call())
	var leg := HFlowContainer.new()
	for f in [["hnedá", "fáza L"], ["čierna", "L2 / vývod k svetlu"], ["sivá", "L3 / rezerva"], ["modrá", "nulák N"], ["zelenožltá", "ochranný PE"]]:
		var r := ColorRect.new()
		r.color = _farba(f[0]) if f[0] != "zelenožltá" else Color(0.55, 0.75, 0.2)
		r.custom_minimum_size = Vector2(22, 12)
		leg.add_child(r)
		var ll := _l(" %s – %s    " % [f[0], f[1]], 14, Color(1, 1, 1, 0.7))
		ll.autowrap_mode = TextServer.AUTOWRAP_OFF
		leg.add_child(ll)
	obsah.add_child(leg)
	obsah.add_child(_b("Hotovo", func():
		if h.el.vsetko_zapojene(id):
			h.ui.oznam("%s: všetky žily sú zapojené." % h.nazov(id))
		if id == "panel":
			otvor_panel()
		else:
			zavri(), true))


# --- meranie skúšačkou ------------------------------------------------------------------

func _meranie() -> void:
	obsah.add_child(_l("Meranie skúšačkou", 28))
	obsah.add_child(_l("Vyber prvý a druhý hrot. Najprv skúšačku over na prívode (L1 proti N), potom zmeraj výstup vypnutého ističa proti N aj proti PE.", 16, Color(1, 1, 1, 0.65)))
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
		st.add_child(_l("Hrot " + ("1 (skúšačka)" if strana == "A" else "2 (druhý hrot)"), 18, UI.ZLTA))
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
	obsah.add_child(_b("Späť k rozvádzaču", otvor_panel))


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
