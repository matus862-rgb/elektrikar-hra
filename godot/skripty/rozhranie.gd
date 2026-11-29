extends CanvasLayer
## Všetko 2D: hlavné menu, horná lišta, výzvy, inventár, oznamy, úlohy a dialógy.

signal dalej

const ZLTA := Color(0.95, 0.8, 0.13)
const NADPIS := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")
const TUCNE := preload("res://pisma/Barlow-ExtraBold.ttf")
const TMAVA := Color(0.06, 0.07, 0.09, 0.88)

var hra
var obr  # obrazovky rozvádzača, zapojenia a merania
var menu: Control
var menu_stlpec: VBoxContainer
var hud: Control
var nazov: Label
var online_l: Label
var vyzva_l: Label
var oznam_l: Label
var oznam_panel: PanelContainer
var lista: HBoxContainer
var ulohy: PanelContainer
var ulohy_text: RichTextLabel
var dlg: PanelContainer
var dlg_meno: Label
var dlg_text: Label
var dlg_iniciala: Label
var _dlg_bezi := false
var _oznam_cas := 0.0


func _ready() -> void:
	layer = 10
	_menu()
	_hud()
	_dialog_panel()
	obr = preload("res://skripty/obrazovky.gd").new()
	obr.h = hra
	add_child(obr)


static func panel_styl(farba := TMAVA, okraj := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = farba
	s.set_corner_radius_all(okraj)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _label(t: String, velkost := 18, farba := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", velkost)
	l.add_theme_color_override("font_color", farba)
	return l


# --- menu --------------------------------------------------------------------------

func _menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	# prechod z tmy vľavo do priehľadna vpravo – vzadu je 3D miestnosť
	var grad := Gradient.new()
	grad.set_color(0, Color(0.03, 0.035, 0.05, 0.96))
	grad.set_color(1, Color(0.03, 0.035, 0.05, 0.25))
	grad.add_point(0.45, Color(0.03, 0.035, 0.05, 0.88))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	var poz := TextureRect.new()
	poz.texture = gt
	poz.stretch_mode = TextureRect.STRETCH_SCALE
	poz.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(poz)
	var okraj := MarginContainer.new()
	okraj.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	okraj.add_theme_constant_override("margin_left", 90)
	okraj.add_theme_constant_override("margin_top", 60)
	okraj.add_theme_constant_override("margin_bottom", 40)
	menu.add_child(okraj)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	okraj.add_child(sc)
	menu_stlpec = VBoxContainer.new()
	menu_stlpec.custom_minimum_size = Vector2(580, 0)
	menu_stlpec.add_theme_constant_override("separation", 8)
	sc.add_child(menu_stlpec)


func ukaz_menu(kapitoly: Array) -> void:
	for c in menu_stlpec.get_children():
		c.queue_free()
	hra.pozadie_menu()
	var t := _label("ELEKTRIKÁR", 96)
	t.add_theme_font_override("font", NADPIS)
	t.add_theme_constant_override("outline_size", 0)
	menu_stlpec.add_child(t)
	var drot := ColorRect.new()
	drot.custom_minimum_size = Vector2(0, 6)
	menu_stlpec.add_child(drot)
	var pas := HBoxContainer.new()
	pas.add_theme_constant_override("separation", 0)
	for f in [Color.hex(0x7a4a24ff), Color.hex(0x2f6fd6ff), Color.hex(0x9bc53dff), Color.hex(0x1c1c1cff), Color.hex(0x9b9b9bff)]:
		var r := ColorRect.new()
		r.color = f
		r.custom_minimum_size = Vector2(70, 5)
		pas.add_child(r)
	menu_stlpec.remove_child(drot)
	menu_stlpec.add_child(pas)
	var podt := _label("NOC V LIPOVCI", 26, ZLTA)
	podt.add_theme_font_override("font", NADPIS)
	menu_stlpec.add_child(podt)
	var med := Control.new()
	med.custom_minimum_size.y = 14
	menu_stlpec.add_child(med)
	var medzera := Control.new()
	medzera.custom_minimum_size.y = 12
	menu_stlpec.add_child(medzera)
	var odomk: int = hra.citaj_postup("odomknute", 0)
	var posl: int = hra.citaj_postup("posledna", -1)
	var st = hra.nacitaj_stav()
	var hlavne := func(text: String, pod: String, f: Callable, zvyrazni := false):
		var bt := Button.new()
		bt.text = text + ("\n" + pod if pod != "" else "")
		bt.custom_minimum_size.y = 58 if pod != "" else 44
		bt.add_theme_font_size_override("font_size", 20)
		if zvyrazni:
			var sb := StyleBoxFlat.new()
			sb.bg_color = ZLTA
			sb.set_corner_radius_all(10)
			bt.add_theme_stylebox_override("normal", sb)
			var sb2 := sb.duplicate()
			sb2.bg_color = ZLTA.lightened(0.15)
			bt.add_theme_stylebox_override("hover", sb2)
			bt.add_theme_color_override("font_color", Color.BLACK)
			bt.add_theme_color_override("font_hover_color", Color.BLACK)
		bt.pressed.connect(f)
		menu_stlpec.add_child(bt)
	if st != null and int(st["i"]) < kapitoly.size():
		var ci := int(st["i"])
		hlavne.call("Pokračovať", "Kapitola %d · %s · rozohraná" % [ci + 1, kapitoly[ci]["short"]], func(): hra.spusti(ci, false, hra.nacitaj_stav()), true)
	elif posl >= 0 and posl < kapitoly.size():
		hlavne.call("Pokračovať", "Kapitola %d · %s" % [posl + 1, kapitoly[posl]["short"]], func(): hra.spusti(posl), true)
	hlavne.call("Nová hra", "Začneš od prvej kapitoly" if odomk > 0 else "Búrka, tma a dvanásť zákaziek v Lipovci", func(): ukaz_hrdinu(kapitoly), st == null and posl < 0)
	hlavne.call("Hra s kamarátom (online)", "Dvaja hráči v jednej kapitole cez internet", func(): ukaz_online(kapitoly))
	var nad := _label("Kapitoly", 17, Color(1, 1, 1, 0.6))
	nad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_stlpec.add_child(nad)
	var mriezka := GridContainer.new()
	mriezka.columns = 2
	mriezka.add_theme_constant_override("h_separation", 6)
	mriezka.add_theme_constant_override("v_separation", 6)
	menu_stlpec.add_child(mriezka)
	for i in kapitoly.size():
		var b := Button.new()
		var otvorena: bool = i <= odomk
		b.text = ("%d · %s" % [i + 1, kapitoly[i]["short"]]) if otvorena else ("🔒 %d · %s" % [i + 1, kapitoly[i]["short"]])
		b.disabled = not otvorena
		b.custom_minimum_size = Vector2(275, 36)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func(): hra.spusti(i))
		mriezka.add_child(b)
	var gr := HBoxContainer.new()
	gr.alignment = BoxContainer.ALIGNMENT_CENTER
	gr.add_child(_label("Grafika:  ", 17, Color(1, 1, 1, 0.7)))
	var M = preload("res://skripty/miestnost.gd")
	for i in 4:
		var q := Button.new()
		q.text = ["Nízka", "Stredná", "Vysoká", "Ultra"][i]
		q.toggle_mode = true
		q.button_pressed = M.kvalita == i
		q.custom_minimum_size = Vector2(100, 34)
		q.pressed.connect(func():
			M.kvalita = i
			var cf := ConfigFile.new()
			cf.load("user://nastavenia.cfg")
			cf.set_value("grafika", "kvalita", i)
			cf.save("user://nastavenia.cfg")
			ukaz_menu(kapitoly))
		gr.add_child(q)
	menu_stlpec.add_child(gr)
	var kb := Button.new()
	kb.text = "Ukončiť hru"
	kb.custom_minimum_size.y = 40
	kb.pressed.connect(func(): get_tree().quit())
	menu_stlpec.add_child(kb)
	menu.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func ukaz_online(kapitoly: Array) -> void:
	var S = hra.siet
	for c in menu_stlpec.get_children():
		c.queue_free()
	var t := _label("HRA S KAMARÁTOM", 54)
	t.add_theme_font_override("font", NADPIS)
	menu_stlpec.add_child(t)
	var stav := _label("", 18, ZLTA)
	stav.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_stlpec.add_child(stav)
	var obnov_stav := func():
		if not is_instance_valid(stav):
			return
		if S.kod == "":
			stav.text = "Založ hru a pošli kamarátovi kód, alebo sa pripoj do jeho hry."
		elif not S.pripojene:
			stav.text = "Pripájam sa k hre %s…" % S.kod
		elif S.druhy < 2:
			stav.text = "Kód hry: %s – čakám na kamaráta. Hra je aj v zozname nižšie." % S.kod
		else:
			stav.text = "Spojené s hráčom %s (kód %s)." % [S.meno_druheho, S.kod]
	if not S.zmena.is_connected(obnov_stav):
		S.zmena.connect(obnov_stav)
	obnov_stav.call()
	var odomk: int = hra.citaj_postup("odomknute", 0)
	menu_stlpec.add_child(_label("Založiť hru – vyber kapitolu (len odomknuté):", 16, Color(1, 1, 1, 0.65)))
	var mriezka := GridContainer.new()
	mriezka.columns = 2
	menu_stlpec.add_child(mriezka)
	for i in min(odomk + 1, kapitoly.size()):
		var b := Button.new()
		b.text = "%d · %s" % [i + 1, kapitoly[i]["short"]]
		b.custom_minimum_size = Vector2(285, 38)
		b.pressed.connect(func():
			S.odpoj()
			S.zaloz(i)
			obnov_stav.call())
		mriezka.add_child(b)
	menu_stlpec.add_child(_label("Pripojiť sa kódom:", 16, Color(1, 1, 1, 0.65)))
	var riadok := HBoxContainer.new()
	var kod := LineEdit.new()
	kod.placeholder_text = "napr. K7Q2M"
	kod.max_length = 8
	kod.custom_minimum_size = Vector2(200, 42)
	riadok.add_child(kod)
	var pb := Button.new()
	pb.text = "Pripojiť"
	pb.custom_minimum_size = Vector2(140, 42)
	pb.pressed.connect(func():
		if kod.text.strip_edges().length() >= 4:
			S.odpoj()
			S.pripoj(kod.text)
			obnov_stav.call())
	riadok.add_child(pb)
	menu_stlpec.add_child(riadok)
	menu_stlpec.add_child(_label("Otvorené hry:", 16, Color(1, 1, 1, 0.65)))
	var zoz := VBoxContainer.new()
	menu_stlpec.add_child(zoz)
	var nacitaj := func():
		S.zoznam(func(hry: Array):
			if not is_instance_valid(zoz):
				return
			for c in zoz.get_children():
				c.queue_free()
			if hry.is_empty():
				zoz.add_child(_label("Zatiaľ žiadne.", 15, Color(1, 1, 1, 0.5)))
			for x in hry:
				if x["code"] == S.kod:
					continue
				var b := Button.new()
				b.text = "%s · %s" % [x["name"], str(x["chn"]).trim_prefix(S.ZNACKA)]
				b.custom_minimum_size.y = 38
				b.pressed.connect(func():
					S.odpoj()
					S.pripoj(x["code"])
					obnov_stav.call())
				zoz.add_child(b))
	nacitaj.call()
	var dole := HBoxContainer.new()
	var ob := Button.new()
	ob.text = "Obnoviť zoznam"
	ob.custom_minimum_size = Vector2(200, 40)
	ob.pressed.connect(nacitaj)
	dole.add_child(ob)
	var sp := Button.new()
	sp.text = "Späť"
	sp.custom_minimum_size = Vector2(140, 40)
	sp.pressed.connect(func():
		if S.druhy < 2:
			S.odpoj()
		ukaz_menu(kapitoly))
	dole.add_child(sp)
	menu_stlpec.add_child(dole)


func ukaz_hrdinu(kapitoly: Array) -> void:
	for c in menu_stlpec.get_children():
		c.queue_free()
	var t := _label("KTO IDE DO SLUŽBY?", 54)
	t.add_theme_font_override("font", NADPIS)
	menu_stlpec.add_child(t)
	menu_stlpec.add_child(_label("Vyber si, za koho budeš hrať. Meno si môžeš zmeniť.", 18, Color(1, 1, 1, 0.7)))
	var zena: bool = hra.hrdina["zena"]
	var meno := LineEdit.new()
	meno.text = hra.hrdina["meno"]
	meno.max_length = 16
	meno.custom_minimum_size.y = 46
	meno.add_theme_font_size_override("font_size", 22)
	var dva := HBoxContainer.new()
	dva.add_theme_constant_override("separation", 10)
	menu_stlpec.add_child(dva)
	for v in [[true, "Ela", "elektrikárka"], [false, "Erik", "elektrikár"]]:
		var b := Button.new()
		b.text = "%s\n%s" % [v[1], v[2]]
		b.toggle_mode = true
		b.button_pressed = zena == v[0]
		b.custom_minimum_size = Vector2(285, 90)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func():
			hra.hrdina["zena"] = v[0]
			if meno.text in ["Ela", "Erik", ""]:
				meno.text = v[1]
			for x in dva.get_children():
				x.button_pressed = x == b)
		dva.add_child(b)
	menu_stlpec.add_child(_label("Meno", 16, Color(1, 1, 1, 0.6)))
	menu_stlpec.add_child(meno)
	var zac := Button.new()
	zac.text = "Začať hru"
	zac.custom_minimum_size.y = 56
	zac.add_theme_font_size_override("font_size", 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = ZLTA
	sb.set_corner_radius_all(10)
	zac.add_theme_stylebox_override("normal", sb)
	zac.add_theme_stylebox_override("hover", sb)
	zac.add_theme_color_override("font_color", Color.BLACK)
	zac.add_theme_color_override("font_hover_color", Color.BLACK)
	zac.pressed.connect(func():
		hra.hrdina["meno"] = meno.text.strip_edges() if meno.text.strip_edges() != "" else ("Ela" if hra.hrdina["zena"] else "Erik")
		hra.zapis_postup("hrdina", hra.hrdina)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(hra.SUBOR_STAV))
		hra.spusti(0))
	menu_stlpec.add_child(zac)
	var spat := Button.new()
	spat.text = "Späť"
	spat.custom_minimum_size.y = 40
	spat.pressed.connect(func(): ukaz_menu(kapitoly))
	menu_stlpec.add_child(spat)


func v_hre() -> bool:
	return hud.visible and not menu.visible and not _dlg_bezi and not (obr and obr.visible)


# --- horná lišta a inventár -----------------------------------------------------------

func _hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	nazov = _label("", 22)
	nazov.position = Vector2(22, 16)
	online_l = _label("", 16, ZLTA)
	online_l.position = Vector2(22, 48)
	hud.add_child(online_l)
	nazov.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	hud.add_child(nazov)
	var kriz := _label("+", 26, Color(1, 1, 1, 0.85))
	kriz.set_anchors_preset(Control.PRESET_CENTER)
	kriz.position = Vector2(-8, -18)
	hud.add_child(kriz)
	vyzva_l = _label("", 20)
	vyzva_l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	vyzva_l.anchor_top = 0.5
	vyzva_l.anchor_bottom = 0.5
	vyzva_l.offset_left = -300
	vyzva_l.offset_right = 300
	vyzva_l.offset_top = 26
	vyzva_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vyzva_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	vyzva_l.add_theme_constant_override("shadow_offset_x", 1)
	vyzva_l.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(vyzva_l)
	# oznam hore v strede
	oznam_panel = PanelContainer.new()
	oznam_panel.add_theme_stylebox_override("panel", panel_styl())
	oznam_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	oznam_panel.offset_top = 18
	oznam_panel.offset_left = -330
	oznam_panel.offset_right = 330
	oznam_l = _label("", 18)
	oznam_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	oznam_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	oznam_panel.add_child(oznam_l)
	oznam_panel.visible = false
	hud.add_child(oznam_panel)
	# inventár dole
	lista = HBoxContainer.new()
	lista.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	lista.offset_top = -92
	lista.offset_bottom = -20
	lista.offset_left = -400
	lista.offset_right = 400
	lista.alignment = BoxContainer.ALIGNMENT_CENTER
	lista.add_theme_constant_override("separation", 6)
	hud.add_child(lista)
	var pomoc := _label("W A S D – chôdza · E – použiť · F – otvoriť · 1–9 – predmet · U – úlohy · L – čelovka · Esc – menu", 14, Color(1, 1, 1, 0.55))
	pomoc.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pomoc.offset_top = -16
	pomoc.offset_left = 14
	pomoc.offset_bottom = -2
	hud.add_child(pomoc)
	# úlohy vpravo hore
	ulohy = PanelContainer.new()
	ulohy.add_theme_stylebox_override("panel", panel_styl())
	ulohy.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ulohy.offset_left = -360
	ulohy.offset_right = -16
	ulohy.offset_top = 16
	ulohy_text = RichTextLabel.new()
	ulohy_text.bbcode_enabled = true
	ulohy_text.fit_content = true
	ulohy_text.custom_minimum_size = Vector2(320, 0)
	ulohy_text.add_theme_font_size_override("normal_font_size", 16)
	ulohy.add_child(ulohy_text)
	hud.add_child(ulohy)
	hud.visible = false


func zacni_kapitolu(meno: String) -> void:
	nazov.text = meno
	menu.visible = false
	hud.visible = true


func vyzva(t: String) -> void:
	vyzva_l.text = t


func oznam(t: String, cas := 2.6) -> void:
	oznam_l.text = hra.G(t)
	oznam_panel.visible = true
	_oznam_cas = cas


func _process(dt: float) -> void:
	if online_l and hra and hra.siet:
		online_l.text = ("● Online s hráčom %s · kód %s" % [hra.siet.meno_druheho, hra.siet.kod]) if hra.siet.druhy >= 2 else ("○ Online · kód %s · čakám na kamaráta" % hra.siet.kod if hra.siet.kod != "" else "")
	if _oznam_cas > 0:
		_oznam_cas -= dt
		if _oznam_cas <= 0:
			oznam_panel.visible = false


func blesk(f: Color) -> void:
	var r := ColorRect.new()
	r.color = f
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	var tw := create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.35)
	tw.tween_callback(r.queue_free)


func prepni_ulohy() -> void:
	ulohy.visible = not ulohy.visible


func obnov() -> void:
	for c in lista.get_children():
		c.queue_free()
	var i := 0
	for t in hra.inv:
		var it: Dictionary = hra.IT[t]
		var slot := PanelContainer.new()
		var vybrany: bool = hra.sel == t
		var s := panel_styl(Color(0.2, 0.17, 0.05, 0.92) if vybrany else TMAVA, 8)
		if vybrany:
			s.border_color = ZLTA
			s.set_border_width_all(2)
		s.content_margin_left = 10
		s.content_margin_right = 10
		slot.add_theme_stylebox_override("panel", s)
		slot.custom_minimum_size = Vector2(96, 64)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		slot.add_child(v)
		v.add_child(_label(str(i + 1), 12, Color(1, 1, 1, 0.5)))
		var n := _label(it.get("s", t), 15, ZLTA if vybrany else Color.WHITE)
		v.add_child(n)
		var pocet := "%d m" % int(hra.metre.get(t, 0)) if it.get("cable", 0) else ("× %d" % hra.inv[t] if hra.inv[t] > 1 else "")
		v.add_child(_label(pocet, 13, Color(1, 1, 1, 0.7)))
		lista.add_child(slot)
		i += 1
	_ulohy()


func _ulohy() -> void:
	var r: Dictionary = hra.potrebne()
	var t := "[b][color=#f2cc22]Úlohy[/color][/b]\n"
	var vsetko := true
	for x in r:
		var ma: int = min(r[x], hra.ziskane.get(x, 0))
		if ma < r[x]:
			vsetko = false
		t += ("[color=#7fd88f]✓[/color] " if ma >= r[x] else "○ ") + "%s  %d/%d\n" % [hra.IT[x]["n"], ma, r[x]]
	t += "\n"
	for m in hra.k.get("mounts", []):
		var hot: bool = hra.namontovane.has(m["id"])
		t += ("[color=#7fd88f]✓[/color] " if hot else "○ ") + "Namontovať: %s\n" % m.get("n", m["id"])
	t += "\n"
	for w in hra.k.get("wires", []):
		var ok: bool = hra.kable.has(w[0] + "|" + w[1])
		t += ("[color=#7fd88f]✓[/color] " if ok else "○ ") + "Kábel %s – %s (%s)\n" % [hra.nazov(w[0]), hra.nazov(w[1]), hra.IT[w[2]]["s"]]
	if hra.el:
		for d in hra.el.zariadenia():
			var ok: bool = hra.el.hotove(d)
			t += ("[color=#7fd88f]✓[/color] " if ok else "○ ") + "Zapojiť žily: %s\n" % hra.nazov(d)
		t += ("[color=#7fd88f]✓[/color] " if hra.svieti else "○ ") + "Zapnúť obvod a rozsvietiť\n"
	if not vsetko:
		t += "\n[color=#aaaaaa]Hľadaj v debnách, skrinkách a na regáloch.[/color]"
	ulohy_text.text = t


# --- dialóg ---------------------------------------------------------------------------

func _dialog_panel() -> void:
	dlg = PanelContainer.new()
	dlg.add_theme_stylebox_override("panel", panel_styl(Color(0.05, 0.06, 0.08, 0.95), 14))
	dlg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dlg.offset_left = -470
	dlg.offset_right = 470
	dlg.offset_top = -230
	dlg.offset_bottom = -40
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	dlg.add_child(h)
	var kruh := PanelContainer.new()
	var ks := StyleBoxFlat.new()
	ks.set_corner_radius_all(34)
	ks.bg_color = Color.GRAY
	kruh.add_theme_stylebox_override("panel", ks)
	kruh.custom_minimum_size = Vector2(68, 68)
	kruh.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dlg_iniciala = _label("", 30)
	dlg_iniciala.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg_iniciala.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kruh.add_child(dlg_iniciala)
	h.add_child(kruh)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	dlg_meno = _label("", 18, ZLTA)
	v.add_child(dlg_meno)
	dlg_text = _label("", 21)
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(dlg_text)
	var dal := _label("Medzerník / E / klik – ďalej", 13, Color(1, 1, 1, 0.45))
	dal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(dal)
	dlg.visible = false
	add_child(dlg)


func dialog(riadky: Array) -> void:
	if riadky.is_empty():
		return
	_dlg_bezi = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	dlg.visible = true
	for r in riadky:
		var kto: Dictionary = hra.CH.get(r[0], {"n": "", "i": "?", "c": "#555555"})
		var meno: String = kto["n"]
		if r[0] == "e":
			meno = hra.hrdina["meno"]
		dlg_meno.text = meno
		dlg_iniciala.text = meno.substr(0, 1) if r[0] == "e" else kto["i"]
		var ks: StyleBoxFlat = dlg_iniciala.get_parent().get_theme_stylebox("panel")
		ks.bg_color = Color.html(kto["c"])
		dlg_text.text = hra.G(r[1])
		dlg_text.visible_ratio = 0.0
		var tw := create_tween()
		tw.tween_property(dlg_text, "visible_ratio", 1.0, min(1.4, r[1].length() * 0.018))
		await dalej
		if dlg_text.visible_ratio < 1.0:
			tw.kill()
			dlg_text.visible_ratio = 1.0
			await dalej
	dlg.visible = false
	_dlg_bezi = false


func dialog_zavri() -> void:
	dlg.visible = false
	_dlg_bezi = false


func _input(e: InputEvent) -> void:
	if not _dlg_bezi:
		return
	var stlacil := false
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E, KEY_KP_ENTER]:
		stlacil = true
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		stlacil = true
	if stlacil:
		get_viewport().set_input_as_handled()
		dalej.emit()
