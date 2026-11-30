extends Control
## 2D obrazovky: rozvádzač (ističe), zapojenie žíl do svoriek a meranie skúšačkou.

const UI := preload("res://skripty/rozhranie.gd")
const E := preload("res://skripty/elektrina.gd")

var h       # hra

var okno: PanelContainer
var obsah: VBoxContainer
var druh := ""          # "panel" | "zapojenie" | "meranie"
var zariadenie := ""
var vybrana_zila = null
var mA = null
var mB = null
var posledne_v = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tma := ColorRect.new()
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
	_otvor("panel")


func otvor_zapojenie(id: String) -> void:
	if id == "panel" and h.miestnost:
		h.miestnost.dvierka_rozvadzaca(true)
	zariadenie = id
	vybrana_zila = null
	_otvor("zapojenie")


func otvor_meranie() -> void:
	panel_meranie = true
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
	match druh:
		"panel":
			_panel()
		"zapojenie":
			_zapojenie()
		"meranie":
			_meranie()


# --- rozvádzač ------------------------------------------------------------------

var panel_meranie := false


func _panel() -> void:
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
	rad.add_child(_b("Zavrieť", zavri, false, 160))
	obsah.add_child(rad)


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
