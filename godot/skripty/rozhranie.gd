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
	move_child(menu, -1)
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
		bt.custom_minimum_size.y = 62 if pod != "" else 44
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 22
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 0)
		var farba_t := Color.BLACK if zvyrazni else Color.WHITE
		var l1 := _label(text, 21, farba_t)
		l1.add_theme_font_override("font", NADPIS)
		l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(l1)
		if pod != "":
			var l2 := _label(pod, 15, Color(farba_t, 0.7))
			l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(l2)
		bt.add_child(vb)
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
	var nb := Button.new()
	nb.text = "Nastavenia"
	nb.custom_minimum_size.y = 44
	nb.pressed.connect(func(): ukaz_nastavenia(false))
	menu_stlpec.add_child(nb)
	var kb := Button.new()
	kb.text = "Ukončiť hru"
	kb.custom_minimum_size.y = 40
	kb.pressed.connect(func(): get_tree().quit())
	menu_stlpec.add_child(kb)
	menu.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Úvodná obrazovka: názov, blesk s hromom, „Klikni alebo stlač ľubovoľný kláves“.
signal uvod_hotovy
var _uvod: Control


func ukaz_uvod() -> void:
	_uvod = Control.new()
	_uvod.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_uvod)
	var poz := ColorRect.new()
	poz.color = Color.hex(0x07090fff)
	poz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_uvod.add_child(poz)
	var stred := CenterContainer.new()
	stred.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_uvod.add_child(stred)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	stred.add_child(v)
	var t := _label("ELEKTRIKÁR", 140)
	t.add_theme_font_override("font", NADPIS)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var pas := HBoxContainer.new()
	pas.alignment = BoxContainer.ALIGNMENT_CENTER
	pas.add_theme_constant_override("separation", 0)
	for f in [Color.hex(0x7a4a24ff), Color.hex(0x2f6fd6ff), Color.hex(0x9bc53dff), Color.hex(0x1c1c1cff), Color.hex(0x9b9b9bff)]:
		var r := ColorRect.new()
		r.color = f
		r.custom_minimum_size = Vector2(110, 7)
		pas.add_child(r)
	v.add_child(pas)
	var st := _label("NOC V LIPOVCI", 38, ZLTA)
	st.add_theme_font_override("font", NADPIS)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var pr := _label("Klikni alebo stlač ľubovoľný kláves", 18, Color(1, 1, 1, 0.55))
	pr.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	pr.offset_top = -80
	pr.offset_left = -200
	pr.offset_right = 200
	pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_uvod.add_child(pr)
	var tw := create_tween().set_loops()
	tw.tween_property(pr, "modulate:a", 0.3, 0.9)
	tw.tween_property(pr, "modulate:a", 1.0, 0.9)
	_uvod.modulate.a = 0.0
	create_tween().tween_property(_uvod, "modulate:a", 1.0, 0.8)
	# blesk s hromom
	get_tree().create_timer(1.6).timeout.connect(func():
		if is_instance_valid(_uvod):
			var b := ColorRect.new()
			b.color = Color(0.85, 0.9, 1.0, 0.85)
			b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_uvod.add_child(b)
			var tb := create_tween()
			tb.tween_property(b, "color:a", 0.0, 0.08)
			tb.tween_property(b, "color:a", 0.6, 0.05)
			tb.tween_property(b, "color:a", 0.0, 0.5)
			tb.tween_callback(b.queue_free)
			hra.zv.hraj("hrom", -3.0))


func _zavri_uvod() -> void:
	if _uvod == null:
		return
	var u := _uvod
	_uvod = null
	var tw := create_tween()
	tw.tween_property(u, "modulate:a", 0.0, 0.4)
	tw.tween_callback(u.queue_free)
	uvod_hotovy.emit()


func obnov_zivoty() -> void:
	if srdcia:
		var z: int = clamp(hra.zivoty, 0, 3)
		srdcia.text = "♥".repeat(z) + "♡".repeat(3 - z)


## Obrazovka po dokončení kapitoly so štatistikou.
func ukaz_koniec_kapitoly() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	for c in menu_stlpec.get_children():
		c.queue_free()
	menu.visible = true
	var posledna: bool = hra.kap_i == hra.kapitoly.size() - 1
	var st: Dictionary = hra.stat
	if posledna:
		menu_stlpec.add_child(_label("Koniec príbehu", 20, ZLTA))
		var t := _label("LIPOVEC SVIETI", 72)
		t.add_theme_font_override("font", NADPIS)
		menu_stlpec.add_child(t)
		menu_stlpec.add_child(_label(hra.G("Pani Hrušová má svetlo, Kováč kávu aj kompresor, hasiči sirénu, Gregušová suchú pivnicu, farár teplú vodu, škola schodiskové svetlo, novomanželia kuchyňu, gazda Jano vodu pre kravy a deti novú škôlku. A {N} si {vyslúžila|vyslúžil} miesto vedľa majstra."), 18, INK))
	else:
		menu_stlpec.add_child(_label("Kapitola %d z %d hotová" % [hra.kap_i + 1, hra.kapitoly.size()], 20, ZLTA))
		var t := _label(str(hra.k.get("short", "")).to_upper(), 64)
		t.add_theme_font_override("font", NADPIS)
		menu_stlpec.add_child(t)
	var mriezka := GridContainer.new()
	mriezka.columns = 4
	mriezka.add_theme_constant_override("h_separation", 10)
	for x in [["%s m" % String.num(st["kabel"], 1).replace(".", ","), "natiahnutého kábla"], ["%d/3" % hra.zivoty, "zdravie"], [str(st["zasahy"]), "zásahy prúdom"], [str(st["chyby"]), "chyby v zapojení"]]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", styl(PANEL, 12, Color(1, 1, 1, 0.08)))
		p.custom_minimum_size = Vector2(138, 86)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var a := _label(x[0], 30, INK)
		a.add_theme_font_override("font", NADPIS)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(a)
		var b := _label(x[1], 13, MUT)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(b)
		p.add_child(v)
		mriezka.add_child(p)
	menu_stlpec.add_child(mriezka)
	if not posledna:
		var d := Button.new()
		d.text = "Ďalšia kapitola"
		d.custom_minimum_size.y = 54
		d.add_theme_font_size_override("font_size", 21)
		var sb := StyleBoxFlat.new()
		sb.bg_color = ZLTA
		sb.set_corner_radius_all(10)
		d.add_theme_stylebox_override("normal", sb)
		d.add_theme_stylebox_override("hover", sb)
		d.add_theme_color_override("font_color", Color.BLACK)
		d.add_theme_color_override("font_hover_color", Color.BLACK)
		d.pressed.connect(func(): hra.spusti(hra.kap_i + 1))
		menu_stlpec.add_child(d)
	var m := Button.new()
	m.text = "Do menu"
	m.custom_minimum_size.y = 46
	m.pressed.connect(func(): ukaz_menu(hra.kapitoly))
	menu_stlpec.add_child(m)


## Pauza počas hry.
func ukaz_pauzu() -> void:
	hra.hrac.aktivny = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hra._zapis_stav()
	for c in menu_stlpec.get_children():
		c.queue_free()
	menu.visible = true
	hud.visible = false
	var t := _label("PAUZA", 64)
	t.add_theme_font_override("font", NADPIS)
	menu_stlpec.add_child(t)
	menu_stlpec.add_child(_label(hra.k.get("name", ""), 20, ZLTA))
	var med := Control.new()
	med.custom_minimum_size.y = 12
	menu_stlpec.add_child(med)
	for x in [["Pokračovať v hre", func(): pokracuj()], ["Nastavenia", func(): ukaz_nastavenia(true)], ["Hlavné menu", func():
		if hra.siet.zapnute():
			hra.siet.odpoj()
		ukaz_menu(hra.kapitoly)], ["Ukončiť hru", func():
		hra._zapis_stav()
		get_tree().quit()]]:
		var b := Button.new()
		b.text = x[0]
		b.custom_minimum_size.y = 50
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(x[1])
		menu_stlpec.add_child(b)


func pokracuj() -> void:
	menu.visible = false
	hud.visible = true
	hra.hrac.aktivny = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Nastavenia: hlasitosť, citlivosť myši, celá obrazovka, kvalita grafiky.
func ukaz_nastavenia(z_pauzy := false) -> void:
	menu.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for c in menu_stlpec.get_children():
		c.queue_free()
	var t := _label("NASTAVENIA", 54)
	t.add_theme_font_override("font", NADPIS)
	menu_stlpec.add_child(t)
	var N: Dictionary = hra.nastavenia
	var posuvnik := func(nazov: String, kluc: String, od: float, do_: float, krok: float):
		menu_stlpec.add_child(_label(nazov, 17, Color(1, 1, 1, 0.75)))
		var sl := HSlider.new()
		sl.min_value = od
		sl.max_value = do_
		sl.step = krok
		sl.value = N[kluc]
		sl.custom_minimum_size = Vector2(500, 30)
		sl.value_changed.connect(func(v):
			N[kluc] = v
			hra.pouzi_nastavenia())
		menu_stlpec.add_child(sl)
	posuvnik.call("Hlasitosť", "hlasitost", 0, 100, 1)
	posuvnik.call("Citlivosť myši", "citlivost", 0.2, 3.0, 0.05)
	posuvnik.call("Zorný uhol", "fov", 50, 80, 1)
	var cel := CheckButton.new()
	cel.text = "Celá obrazovka"
	cel.button_pressed = N["cela"]
	cel.add_theme_font_size_override("font_size", 18)
	cel.toggled.connect(func(v):
		N["cela"] = v
		hra.pouzi_nastavenia())
	menu_stlpec.add_child(cel)
	var gr := HBoxContainer.new()
	gr.add_child(_label("Grafika:  ", 17, Color(1, 1, 1, 0.75)))
	var M = preload("res://skripty/miestnost.gd")
	for i in 4:
		var q := Button.new()
		q.text = ["Nízka", "Stredná", "Vysoká", "Ultra"][i]
		q.toggle_mode = true
		q.button_pressed = M.kvalita == i
		q.custom_minimum_size = Vector2(110, 36)
		q.pressed.connect(func():
			N["kvalita"] = i
			hra.pouzi_nastavenia()
			ukaz_nastavenia(z_pauzy))
		gr.add_child(q)
	menu_stlpec.add_child(gr)
	menu_stlpec.add_child(_label("Zmena grafiky sa prejaví pri ďalšom spustení kapitoly.", 14, Color(1, 1, 1, 0.5)))
	var sp := Button.new()
	sp.text = "Späť"
	sp.custom_minimum_size.y = 46
	sp.pressed.connect(func():
		hra.uloz_nastavenia()
		if z_pauzy:
			ukaz_pauzu()
		else:
			ukaz_menu(hra.kapitoly))
	menu_stlpec.add_child(sp)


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

const PANEL := Color(20 / 255.0, 22 / 255.0, 26 / 255.0, 0.88)
const INK := Color(0.949, 0.937, 0.910)
const MUT := Color(0.655, 0.671, 0.694)
const PE1 := Color(0.184, 0.659, 0.29)
const PE2 := Color(0.945, 0.824, 0.125)
var lampa_b: Button
var srdcia: Label
var ulohy_b: Button
var sel_l: RichTextLabel
var sel_panel: PanelContainer
static var _ikony := {}
static var _pruhy: Texture2D


static func ikona(t: String) -> Texture2D:
	if _ikony.has(t):
		return _ikony[t]
	var tx: Texture2D = null
	var cesta := "res://ikony/%s.svg" % t
	if FileAccess.file_exists(cesta):
		var img := Image.new()
		if img.load_svg_from_string(FileAccess.get_file_as_string(cesta), 1.0) == OK:
			tx = ImageTexture.create_from_image(img)
	_ikony[t] = tx
	return tx


## Šikmé zeleno-žlté pruhy ako ochranný vodič (rámik vybraného políčka).
static func pruhy() -> Texture2D:
	if _pruhy:
		return _pruhy
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			img.set_pixel(x, y, PE1 if int((x + y) / 11.3) % 2 == 0 else PE2)
	_pruhy = ImageTexture.create_from_image(img)
	return _pruhy


static func styl(farba := PANEL, polomer := 12, okraj := Color(1, 1, 1, 0.14), hr := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = farba
	s.set_corner_radius_all(polomer)
	s.border_color = okraj
	s.set_border_width_all(hr)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _tlacidlo(text: String, klaves: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text + ("   " + klaves if klaves != "" else "")
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", styl())
	b.add_theme_stylebox_override("hover", styl(Color(0.13, 0.14, 0.17, 0.92)))
	b.add_theme_stylebox_override("pressed", styl(Color(0.13, 0.14, 0.17, 0.92)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", INK)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(f)
	return b


func _hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	# horný riadok: menu, kapitola, čelovka, úlohy, rada
	var hore := HBoxContainer.new()
	hore.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hore.offset_left = 10
	hore.offset_right = -10
	hore.offset_top = 10
	hore.add_theme_constant_override("separation", 8)
	hud.add_child(hore)
	hore.add_child(_tlacidlo("☰", "", func(): ukaz_pauzu()))
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", styl(PANEL, 12, Color(1, 1, 1, 0.08)))
	chip.custom_minimum_size.y = 44
	nazov = _label("", 17, INK)
	nazov.add_theme_font_override("font", NADPIS)
	nazov.add_theme_font_size_override("font_size", 19)
	nazov.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(nazov)
	hore.add_child(chip)
	var chip2 := PanelContainer.new()
	chip2.add_theme_stylebox_override("panel", styl(PANEL, 12, Color(1, 1, 1, 0.08)))
	srdcia = _label("♥♥♥", 22, Color.hex(0xe5483bff))
	srdcia.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip2.add_child(srdcia)
	hore.add_child(chip2)
	var med := Control.new()
	med.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	med.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hore.add_child(med)
	lampa_b = _tlacidlo("💡 Čelovka", "L", func(): hra.hrac.prepni_lampu(); obnov_lampu())
	hore.add_child(lampa_b)
	ulohy_b = _tlacidlo("Úlohy", "U", prepni_ulohy)
	hore.add_child(ulohy_b)
	hore.add_child(_tlacidlo("Rada", "H", func(): oznam(hra.rada(), 6.0)))
	online_l = _label("", 15, ZLTA)
	online_l.position = Vector2(14, 60)
	hud.add_child(online_l)
	# zameriavač
	var kriz := _label("+", 26, Color(1, 1, 1, 0.85))
	kriz.set_anchors_preset(Control.PRESET_CENTER)
	kriz.position = Vector2(-8, -18)
	hud.add_child(kriz)
	vyzva_l = _label("", 19)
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
	# oznam – svetlá kartička hore v strede
	oznam_panel = PanelContainer.new()
	var ts := styl(INK, 12, Color(0, 0, 0, 0), 0)
	ts.content_margin_left = 14
	ts.content_margin_right = 14
	ts.content_margin_top = 10
	ts.content_margin_bottom = 10
	ts.shadow_color = Color(0, 0, 0, 0.4)
	ts.shadow_size = 14
	ts.shadow_offset = Vector2(0, 8)
	oznam_panel.add_theme_stylebox_override("panel", ts)
	oznam_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	oznam_panel.offset_top = 64
	oznam_panel.offset_left = -240
	oznam_panel.offset_right = 240
	oznam_l = _label("", 15, Color.hex(0x15171aff))
	oznam_l.add_theme_font_override("font", TUCNE)
	oznam_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	oznam_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	oznam_panel.add_child(oznam_l)
	oznam_panel.visible = false
	hud.add_child(oznam_panel)
	# úlohy vľavo pod horným riadkom
	ulohy = PanelContainer.new()
	var us := styl(PANEL, 14, Color(1, 1, 1, 0.08))
	us.content_margin_left = 14
	us.content_margin_right = 14
	us.content_margin_top = 12
	us.content_margin_bottom = 12
	ulohy.add_theme_stylebox_override("panel", us)
	ulohy.position = Vector2(10, 62)
	ulohy.custom_minimum_size = Vector2(330, 0)
	ulohy_text = RichTextLabel.new()
	ulohy_text.bbcode_enabled = true
	ulohy_text.fit_content = true
	ulohy_text.custom_minimum_size = Vector2(302, 0)
	ulohy_text.add_theme_font_size_override("normal_font_size", 14)
	ulohy_text.add_theme_font_size_override("bold_font_size", 14)
	ulohy_text.add_theme_font_override("bold_font", TUCNE)
	ulohy_text.add_theme_color_override("default_color", INK)
	ulohy.add_child(ulohy_text)
	hud.add_child(ulohy)
	# spodok: popis predmetu v ruke a rad políčok
	var dole := VBoxContainer.new()
	dole.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dole.offset_left = 10
	dole.offset_bottom = -10
	dole.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dole.add_theme_constant_override("separation", 6)
	dole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dole)
	sel_panel = PanelContainer.new()
	var ss := styl(PANEL, 10, Color(0, 0, 0, 0), 0)
	ss.content_margin_left = 10
	ss.content_margin_right = 10
	sel_panel.add_theme_stylebox_override("panel", ss)
	sel_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sel_l = RichTextLabel.new()
	sel_l.bbcode_enabled = true
	sel_l.fit_content = true
	sel_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	sel_l.add_theme_font_size_override("normal_font_size", 13)
	sel_l.add_theme_font_size_override("bold_font_size", 13)
	sel_l.add_theme_font_override("bold_font", TUCNE)
	sel_l.add_theme_color_override("default_color", MUT)
	sel_panel.add_child(sel_l)
	dole.add_child(sel_panel)
	lista = HBoxContainer.new()
	lista.add_theme_constant_override("separation", 8)
	dole.add_child(lista)
	hud.visible = false


func zacni_kapitolu(meno: String) -> void:
	nazov.text = meno
	menu.visible = false
	hud.visible = true
	obnov_lampu()
	obnov_zivoty()


func obnov_lampu() -> void:
	if not (lampa_b and hra.hrac):
		return
	var zap: bool = hra.hrac.celovka.visible
	lampa_b.add_theme_color_override("font_color", PE2 if zap else MUT)
	lampa_b.add_theme_stylebox_override("normal", styl(PANEL, 12, Color(241 / 255.0, 210 / 255.0, 32 / 255.0, 0.5) if zap else Color(1, 1, 1, 0.14)))


func vyzva(t: String) -> void:
	vyzva_l.text = t


func oznam(t: String, cas := 2.6) -> void:
	oznam_l.text = hra.G(t)
	oznam_panel.visible = true
	_oznam_cas = cas


func _process(dt: float) -> void:
	if online_l and hra and hra.siet:
		online_l.text = ("● Online s hráčom %s · kód %s" % [hra.siet.meno_druheho, hra.siet.kod]) if hra.siet.druhy >= 2 else ("○ Online · kód %s · čakám na kamaráta" % hra.siet.kod if hra.siet.kod != "" else "")
		online_l.position.y = 62 + (ulohy.size.y + 8 if ulohy.visible else 0)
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


func _policko(t, i: int, vybrane: bool) -> Control:
	# vybrané políčko má rámik zo zeleno-žltých pruhov ako ochranný vodič
	var vonk := Control.new()
	vonk.custom_minimum_size = Vector2(76, 86)
	if vybrane:
		var pr := TextureRect.new()
		pr.texture = pruhy()
		pr.stretch_mode = TextureRect.STRETCH_TILE
		pr.set_anchors_preset(Control.PRESET_FULL_RECT)
		vonk.add_child(pr)
		var maska := Panel.new()
		var ms := StyleBoxFlat.new()
		ms.bg_color = Color(0, 0, 0, 0)
		ms.set_corner_radius_all(14)
		ms.border_color = Color(0, 0, 0, 0)
		vonk.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
	var vn := PanelContainer.new()
	vn.set_anchors_preset(Control.PRESET_FULL_RECT)
	if vybrane:
		vn.offset_left = 3
		vn.offset_top = 3
		vn.offset_right = -3
		vn.offset_bottom = -3
	vn.add_theme_stylebox_override("panel", styl(Color.hex(0x22252bff) if vybrane else PANEL, 12 if vybrane else 14, Color(0, 0, 0, 0) if vybrane else Color(1, 1, 1, 0.14)))
	vonk.add_child(vn)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	vn.add_child(v)
	var ik := TextureRect.new()
	ik.texture = ikona("ruka" if t == null else t)
	ik.custom_minimum_size = Vector2(38, 38)
	ik.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ik.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ik.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ik)
	var n := _label("Ruka" if t == null else hra.IT[t].get("s", t), 12, INK)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	if t != null:
		var it: Dictionary = hra.IT[t]
		var q := "%s m" % String.num(hra.metre.get(t, 0), 1).replace(".", ",") if it.get("cable", 0) else ("sada" if t == "wago" else "× %d" % hra.inv[t])
		var ql := _label(q, 12, MUT)
		ql.add_theme_font_override("font", TUCNE)
		ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ql)
	var kl := _label(str(i + 1), 12, MUT)
	kl.add_theme_font_override("font", NADPIS)
	kl.position = Vector2(8, 5)
	vonk.add_child(kl)
	# klik myšou vyberie predmet
	var b := Button.new()
	b.flat = true
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	b.pressed.connect(func():
		hra.sel = null if t == null or hra.sel == t else t
		obnov())
	vonk.add_child(b)
	return vonk


func obnov() -> void:
	hra.obnov_kryty()
	for c in lista.get_children():
		c.queue_free()
	lista.add_child(_policko(null, 0, hra.sel == null))
	var i := 1
	for t in hra.inv:
		lista.add_child(_policko(t, i, hra.sel == t))
		i += 1
	_popis_vybraneho()
	_ulohy()


func _popis_vybraneho() -> void:
	var s = hra.sel
	var t := ""
	if s == null:
		t = "Máš prázdnu ruku: môžeš brať veci a pri prístroji s káblom zapájať žily."
	else:
		var it: Dictionary = hra.IT[s]
		var h := ""
		if it.get("cable", 0):
			h = ("kábel ťaháš za sebou, dôjdi k cieľu (od: %s)" % hra.nazov(hra.caka)) if hra.caka != null else "zameraj prvý bod zapojenia a stlač E"
		elif s == "tester":
			h = "podíď k rozvádzaču a zmeraj"
		elif s == "wago":
			h = "použiješ ich v krabici, keď do nej vedú všetky káble"
		elif s in ["mcb10", "mcb16", "rcd", "rcd3"]:
			h = "osadíš ho na DIN lištu vo vnútri rozvádzača"
		else:
			h = "zameraj modrý krúžok, kam patrí, a stlač E"
		t = "[b][color=#f2efe8]%s[/color][/b] · %s" % [it["n"], h]
	sel_l.text = t


func _ulohy() -> void:
	var r: Dictionary = hra.potrebne()
	var mam := 0
	var treba := 0
	for x in r:
		treba += r[x]
		mam += min(r[x], hra.ziskane.get(x, 0))
	var el = hra.el
	var mt: int = hra.namontovane.size() + (el.osadene() if el else 0)
	var MT: int = hra.k.get("mounts", []).size() + (el.treba_osadit() if el else 0)
	var ts: Array = [
		["Nájdi materiál (%d/%d)" % [mam, treba], mam >= treba],
		["Over skúšačku na živom mieste (L prívod – N)", hra.tv],
		["Pred prácou vypni istič a zmeraj L–N a L–PE", hra.okP or not hra.mz.is_empty()],
		["Namontuj prístroje (%d/%d)" % [mt, MT], mt >= MT],
		["Natiahni káble (%d/%d)" % [hra.kable.size(), hra.k.get("wires", []).size()], hra.kable.size() >= hra.k.get("wires", []).size()],
	]
	if el:
		var ds: Array = el.zariadenia()
		var dn := ds.filter(func(d): return el.hotove(d)).size()
		ts.append(["Odskrutkuj kryty, zapoj žily a priskrutkuj (%d/%d)" % [dn, ds.size()], dn == ds.size()])
	ts.append(["Zapni hlavný vypínač a všetky ističe", hra.svieti])
	ts.append(["Rozsvieť svetlo vypínačom", hra.hotovo])
	var cur := -1
	for k in ts.size():
		if not ts[k][1]:
			cur = k
			break
	var t := "[font_size=17][b]Úlohy[/b][/font_size]\n"
	for k in ts.size():
		if ts[k][1]:
			t += "[color=#7fd88f]✓[/color] [color=#a7abb1]%s[/color]\n" % ts[k][0]
		elif k == cur:
			t += "[color=#f1d220]▸[/color] [b]%s[/b]\n" % ts[k][0]
		else:
			t += "○ %s\n" % ts[k][0]
	t += "\n[font_size=17][b]Schéma zapojenia[/b][/font_size]\n"
	for w in hra.k.get("wires", []):
		var ok: bool = hra.kable.has(w[0] + "|" + w[1])
		t += ("[color=#a7abb1]✓ %s → %s · %s[/color]\n" if ok else "○ %s → %s · %s\n") % [hra.nazov(w[0]), hra.nazov(w[1]), hra.IT[w[2]]["s"]]
	ulohy_text.text = t.strip_edges()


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
	if _uvod and ((e is InputEventKey and e.pressed) or (e is InputEventMouseButton and e.pressed)):
		get_viewport().set_input_as_handled()
		_zavri_uvod()
		return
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
