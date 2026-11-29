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
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var tma := ColorRect.new()
	tma.color = Color(0, 0, 0, 0.55)
	tma.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(tma)
	var stred := CenterContainer.new()
	stred.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(stred)
	okno = PanelContainer.new()
	okno.add_theme_stylebox_override("panel", UI.panel_styl(Color(0.07, 0.08, 0.1, 0.97), 14))
	okno.custom_minimum_size = Vector2(980, 600)
	stred.add_child(okno)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(960, 600)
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
	_otvor("panel")


func otvor_zapojenie(id: String) -> void:
	zariadenie = id
	vybrana_zila = null
	_otvor("zapojenie")


func otvor_meranie() -> void:
	mA = null
	mB = null
	posledne_v = null
	_otvor("meranie")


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

func _panel() -> void:
	var hl := HBoxContainer.new()
	hl.add_child(_l("Rozvádzač", 28))
	var stav := _l("   " + ("Pod napätím" if h.hlavny else "Hlavný vypínač VYP"), 18, Color(1, 0.45, 0.4) if h.hlavny else Color(0.5, 0.9, 0.6))
	hl.add_child(stav)
	obsah.add_child(hl)
	var rad := HFlowContainer.new()
	rad.add_theme_constant_override("h_separation", 10)
	rad.add_theme_constant_override("v_separation", 10)
	obsah.add_child(rad)
	rad.add_child(_istic("Hlavný vypínač", ("ZAP" if h.hlavny else "VYP") + (" · 0 V ✓" if (not h.hlavny and h.okP) else ""), h.hlavny, func(): h.prepni_istic("main")))
	var ms: Array = h.mods.duplicate()
	ms.sort_custom(func(a, b): return a["slot"] < b["slot"])
	for m in ms:
		if m["t"] == "main":
			continue
		var mena: Array = []
		for c in h.el.obvody():
			if h.el.modul_obvodu(c) == m:
				mena.append(c["n"])
		var popis: String = ", ".join(mena) if mena.size() else m.get("lbl", "nič nenapája")
		rad.add_child(_istic("%s · poz. %d" % [E.MT[m["t"]]["lab"], m["slot"] + 1], popis, m["on"], func(): h.prepni_istic(m["id"])))
	# osadenie nových prístrojov na DIN lištu a prepojenie hrebeňom
	var nove: Array = h.inv.keys().filter(func(x): return E.I2M.has(x))
	for pr in nove:
		var t: String = E.I2M[pr]
		var riadok := HFlowContainer.new()
		riadok.add_child(_l("Osadiť %s na pozíciu: " % h.IT[pr]["n"], 16, UI.ZLTA))
		for sl in h.el.volne_sloty(t):
			riadok.add_child(_b(str(sl + 1), func():
				if not h.el.bezpecny_panel():
					return
				h.el.osad(pr, sl)
				h.ui.oznam("Osadené na pozícii %d. Teraz prepoj vstup na fázový hrebeň." % (sl + 1))
				prekresli(), false, 44))
		obsah.add_child(riadok)
	for m in h.mods:
		if not m.get("inv", false):
			continue
		var riadok := HFlowContainer.new()
		riadok.add_child(_l("%s poz. %d – vstup: " % [E.MT[m["t"]]["lab"], m["slot"] + 1], 16, UI.ZLTA))
		for p in m["in"].size():
			for f in [1, 2, 3]:
				var aktivny: bool = m["in"][p] == f
				riadok.add_child(_b(("● " if aktivny else "") + ("L%d" % f if m["in"].size() == 1 else "pól %d → L%d" % [p + 1, f]), func():
					if not h.el.bezpecny_panel():
						return
					m["in"][p] = f
					prekresli(), false, 70))
		if m["t"] in ["rcbo", "rcbo3"]:
			riadok.add_child(_b(("● " if m["nin"] else "") + "N vstup na lištu N", func():
				if not h.el.bezpecny_panel():
					return
				m["nin"] = not m["nin"]
				prekresli(), false))
		obsah.add_child(riadok)
	obsah.add_child(HSeparator.new())
	if h.inv.has("tester"):
		obsah.add_child(_b("Merať skúšačkou", otvor_meranie, true))
	else:
		obsah.add_child(_l("Na meranie potrebuješ skúšačku. Nájdi ju.", 16, Color(1, 1, 1, 0.6)))
	obsah.add_child(_b("Otvoriť rozvádzač: svorky a lišty" + (" ✓" if h.el.hotove("panel") else ""), func():
		if h.el.bezpecny_panel():
			if h.el.zily("panel").is_empty():
				h.ui.oznam("Do rozvádzača zatiaľ nevedie žiadny kábel.")
			else:
				otvor_zapojenie("panel")))
	obsah.add_child(_b("Zavrieť", zavri))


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
	var p: Dictionary = h.el.tp(id)
	var T: Array = h.el.svorky(id)
	obsah.add_child(_l("Zapojenie: " + h.nazov(id), 28))
	var napoveda := "Klikni na žilu a potom na svorku, kam patrí. Nevyužitú žilu zaizoluj." if h.el.pristroj(id) != "box" else "Žily, ktoré patria k sebe, spoj do rovnakej WAGO svorky. Nevyužitú žilu zaizoluj."
	obsah.add_child(_l(napoveda, 16, Color(1, 1, 1, 0.65)))
	var dva := HBoxContainer.new()
	dva.add_theme_constant_override("separation", 24)
	obsah.add_child(dva)
	var lavy := VBoxContainer.new()
	lavy.custom_minimum_size.x = 470
	dva.add_child(lavy)
	lavy.add_child(_l("Žily", 20, UI.ZLTA))
	for c in h.el.zily(id):
		var hb := HBoxContainer.new()
		var farba := ColorRect.new()
		farba.color = _farba(c["farba"])
		farba.custom_minimum_size = Vector2(28, 28)
		if c["farba"] == "zelenožltá":
			farba.color = Color(0.55, 0.75, 0.2)
		hb.add_child(farba)
		var kam = p.get(c["k"])
		var tn := ""
		for t in T:
			if t["id"] == kam:
				tn = t["n"]
		var b := Button.new()
		b.text = "%s · od: %s%s" % [c["farba"], c["od"], ("  →  " + tn) if tn != "" else ""]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 36
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if vybrana_zila == c["k"]:
			b.add_theme_color_override("font_color", UI.ZLTA)
			b.text = "▶ " + b.text
		b.pressed.connect(func():
			if p.has(c["k"]) and vybrana_zila != c["k"]:
				p.erase(c["k"])
			vybrana_zila = null if vybrana_zila == c["k"] else c["k"]
			prekresli())
		hb.add_child(b)
		lavy.add_child(hb)
	var pravy := VBoxContainer.new()
	pravy.custom_minimum_size.x = 420
	dva.add_child(pravy)
	pravy.add_child(_l("Svorky", 20, UI.ZLTA))
	for t in T:
		var obsadene := 0
		for kz in p:
			if p[kz] == t["id"]:
				obsadene += 1
		var b := Button.new()
		b.text = "%s  ·  %s   (%d/%d)" % [t["n"], t["d"], obsadene, t["cap"]]
		b.custom_minimum_size.y = 40
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func():
			if vybrana_zila == null:
				h.ui.oznam("Najprv vyber žilu vľavo.")
				return
			if obsadene >= t["cap"]:
				h.ui.oznam("Svorka %s je plná." % t["n"])
				return
			p[vybrana_zila] = t["id"]
			vybrana_zila = null
			prekresli())
		pravy.add_child(b)
	obsah.add_child(HSeparator.new())
	obsah.add_child(_b("Hotovo", func():
		var bolo_panel := id == "panel"
		if h.el.vsetko_zapojene(id):
			h.ui.oznam("%s: všetky žily sú zapojené." % h.nazov(id))
		if bolo_panel:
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
