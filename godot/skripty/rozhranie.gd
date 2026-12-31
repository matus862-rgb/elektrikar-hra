extends CanvasLayer
const Novinky := preload("res://skripty/novinky.gd")
const JZ := preload("res://skripty/jazyk.gd")
## Všetko 2D: hlavné menu, horná lišta, výzvy, inventár, oznamy, úlohy a dialógy.

signal dalej
signal riadok_dialogu(kto: String, dlzka: int)   # kto práve hovorí v dialógu ("" = koniec)

const ZLTA := Color(0.95, 0.8, 0.13)
const NADPIS := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")
const TUCNE := preload("res://pisma/Barlow-ExtraBold.ttf")
const TMAVA := Color(0.06, 0.07, 0.09, 0.88)

var hra
var obr  # obrazovky rozvádzača, zapojenia a merania
var menu: Control
var menu_stlpec: VBoxContainer
var titul: Control           # titulný obraz (nočný Lipovec) za hlavným menu
var _menu_scena: ColorRect   # v pauze a po kapitole je za menu rozmazaná hra
var _menu_stred: CenterContainer
var hud: Control
var nazov: Label
var online_l: Label
var fps_l: Label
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
var _dlg_cislo := 0
var _oznam_cas := 0.0


## Šípky, srdiečka, hviezdičky a žiarovku písmo Barlow nemá. Bez vlastnej náhrady by ich Godot hľadal v písmach
## počítača – na každom by vyzerali inak a niekde by namiesto nich boli prázdne rámčeky.
static var _pisma: Array = []

static func symboly_do_pisiem() -> void:
	if not _pisma.is_empty():
		return
	for m in ["Barlow-Regular", "Barlow-SemiBold", "Barlow-ExtraBold", "BarlowCondensed-SemiBold", "BarlowCondensed-ExtraBold"]:
		var f: FontFile = load("res://pisma/%s.ttf" % m)
		f.fallbacks = [preload("res://pisma/Symboly.ttf")]
		_pisma.append(f)


func _ready() -> void:
	layer = 10
	symboly_do_pisiem()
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
	# spoločný vzhľad ostatných tlačidiel a polí v menu (ako v pôvodnej hre)
	var th := Theme.new()
	for stav in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.14) if stav == "hover" else (Color.hex(0x3d7cf0ff) if stav == "pressed" else Color(1, 1, 1, 0.07))
		sb.border_color = Color(1, 1, 1, 0.1)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		th.set_stylebox(stav, "Button", sb)
		if stav == "normal":
			th.set_stylebox("normal", "LineEdit", sb)
	var foc := StyleBoxEmpty.new()
	th.set_stylebox("focus", "Button", foc)
	th.set_font("font", "Button", preload("res://pisma/BarlowCondensed-SemiBold.ttf"))
	th.set_font_size("font_size", "Button", 19)
	# prepínače: tmavý riadok a vpravo vypínač, ktorý sa pri zapnutí rozsvieti
	for stav in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var cs: StyleBoxFlat = th.get_stylebox("hover" if stav.begins_with("hover") else "normal", "Button").duplicate()
		th.set_stylebox(stav, "CheckButton", cs)
	th.set_stylebox("focus", "CheckButton", foc)
	for x in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
		th.set_color(x, "CheckButton", INK)
	th.set_icon("checked", "CheckButton", _svg_obrazok('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><rect x="1" y="5.5" width="22" height="13" rx="6.5" fill="#3d7cf0"/><circle cx="16.5" cy="12" r="4.8" fill="#fff"/></svg>', 24))
	th.set_icon("unchecked", "CheckButton", _svg_obrazok('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><rect x="1" y="5.5" width="22" height="13" rx="6.5" fill="#5a6270"/><circle cx="7.5" cy="12" r="4.8" fill="#aab1bd"/></svg>', 24))
	menu.theme = th
	# hlavné menu: skutočný záber na dedinu, menu vľavo
	titul = preload("res://skripty/titulny_obraz.gd").new()
	titul.set_anchors_preset(Control.PRESET_FULL_RECT)
	titul.visible = false
	menu.add_child(titul)
	# pauza a koniec kapitoly ako v pôvodnej hre: rozmazaná scéna, stred stmavený viac, okraje menej
	var poz := ColorRect.new()
	_menu_scena = poz
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://shadery/menu_pozadie.gdshader")
	poz.material = pm
	poz.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(poz)
	var stred := CenterContainer.new()
	stred.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(stred)
	_menu_stred = stred
	var sc := ScrollContainer.new()
	sc.name = "Posun"
	sc.custom_minimum_size = Vector2(532, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stred.add_child(sc)
	menu_stlpec = VBoxContainer.new()
	menu_stlpec.custom_minimum_size = Vector2(520, 0)
	menu_stlpec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_stlpec.add_theme_constant_override("separation", 8)
	sc.add_child(menu_stlpec)
	menu.resized.connect(_prisposob_menu)
	# zalomené nadpisy poznajú svoju výšku až po rozložení – stĺpec sa potom znova vycentruje
	menu_stlpec.minimum_size_changed.connect(func(): _prisposob_menu.call_deferred())


## Výška stĺpca menu podľa obsahu, najviac po okraj obrazovky (vtedy sa posúva).
func _prisposob_menu() -> void:
	var sc: ScrollContainer = menu.find_child("Posun", true, false)
	if sc == null:
		return
	var v: float = menu_stlpec.get_combined_minimum_size().y
	sc.custom_minimum_size.y = min(v + 6, menu.size.y - 40)


## V hlavnom menu je za tlačidlami dedina a stĺpec stojí vľavo; počas hry ostáva v strede nad rozmazanou scénou.
func _pozadie_menu(rezim := "menu") -> void:
	var v_hre_: bool = hra.v_kapitole or hra.v_dedine
	titul.visible = not v_hre_
	_menu_scena.visible = v_hre_
	if v_hre_:
		_menu_stred.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		_menu_stred.anchor_left = 0.0
		_menu_stred.anchor_right = 0.0
		_menu_stred.offset_left = 84.0
		_menu_stred.offset_right = 84.0 + 532.0
		titul.rezim(rezim)
		titul.postup(hotove_domy(), hra.hlavnych(), _veza_svieti())
		titul.jas(float(hra.nastavenia.get("jas", 1.0)))


## Opravil už hráč zvon a hodiny na kostole?
func _veza_svieti() -> bool:
	var hv: Dictionary = hra.citaj_postup("hviezdy", {})
	for i in hra.kapitoly.size():
		if str(hra.kapitoly[i].get("dedina", "")) == "zvonica":
			return hv.has(str(i))
	return false


## Koľko zákaziek príbehu je hotových (toľko domov v dedine svieti).
func hotove_domy() -> int:
	var n := int(hra.citaj_postup("odomknute", 0))
	# posledná kapitola už ďalšiu neodomkne – hotová je, keď má hviezdičky
	var hv: Dictionary = hra.citaj_postup("hviezdy", {})
	if n >= hra.hlavnych() - 1 and hv.has(str(hra.hlavnych() - 1)):
		return hra.hlavnych()
	return clampi(n, 0, hra.hlavnych() - 1)


func _vycisti_menu() -> void:
	_zavri_tvorbu()
	var vm: Node = menu.get_node_or_null("VerziaMenu")
	if vm:
		menu.remove_child(vm)
		vm.queue_free()
	_pozadie_menu()
	for c in menu_stlpec.get_children():
		menu_stlpec.remove_child(c)
		c.queue_free()
	menu_stlpec.modulate.a = 0.0
	menu_stlpec.position.y = 0
	var tw := create_tween()
	tw.tween_property(menu_stlpec, "modulate:a", 1.0, 0.28).set_ease(Tween.EASE_OUT)
	if not menu_stlpec.sort_children.is_connected(_prisposob_menu):
		menu_stlpec.sort_children.connect(_prisposob_menu, CONNECT_ONE_SHOT)
	call_deferred("_prisposob_menu")


## Hviezda hodnotenia (plná žltá alebo prázdna).
static func hviezda(plna: bool, vel: int) -> TextureRect:
	var f := "#f1d220" if plna else "none"
	var o := "#f1d220" if plna else "#5a5f66"
	var img := Image.new()
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><path d="M12 2.5l2.9 6.1 6.6.8-4.9 4.6 1.3 6.6L12 17.3l-5.9 3.3 1.3-6.6L2.5 9.4l6.6-.8z" fill="%s" stroke="%s" stroke-width="1.6" stroke-linejoin="round"/></svg>' % [f, o], vel / 24.0 * 2.0)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(vel, vel)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Ikona blesku (ako v pôvodnom logu).
static func ikona_blesk(vel: int, farba := "#f1d220") -> TextureRect:
	var img := Image.new()
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><path d="M13 2 4 14h6l-1 8 9-12h-6z" fill="%s"/></svg>' % farba, vel / 24.0 * 2.0)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(vel, vel)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Tri farebné žily pod nadpisom: hnedá L, modrá N, zelenožltá PE.
func _drot(sirka := 320.0) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var okraj := MarginContainer.new()
	okraj.add_theme_constant_override("margin_top", 12)
	okraj.add_theme_constant_override("margin_bottom", 16)
	okraj.add_child(v)
	for f in [Color.hex(0xa0622dff), Color.hex(0x3d7cf0ff), null]:
		var pr := Panel.new()
		pr.custom_minimum_size = Vector2(sirka, 5)
		pr.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(3)
		if f != null:
			sb.bg_color = f
			pr.add_theme_stylebox_override("panel", sb)
		else:
			sb.bg_color = Color(0, 0, 0, 0)
			pr.add_theme_stylebox_override("panel", sb)
			pr.clip_contents = true
			var img := Image.create(32, 1, false, Image.FORMAT_RGB8)
			for x in 32:
				img.set_pixel(x, 0, Color.hex(0x2fa84aff) if x < 16 else Color.hex(0xf1d220ff))
			var tr := TextureRect.new()
			tr.texture = ImageTexture.create_from_image(img)
			tr.stretch_mode = TextureRect.STRETCH_TILE
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			pr.add_child(tr)
		v.add_child(pr)
	return okraj


## Tlačidlo menu ako v pôvodnej hre: nadpis + drobný popis, hlavné je modré.
func _mb(text: String, pod: String, f: Callable, hlavne := false, zamknute := false) -> Button:
	var bt := Button.new()
	bt.custom_minimum_size = Vector2(0, 56)
	bt.focus_mode = Control.FOCUS_NONE
	# nad obrázkom dediny sú tlačidlá tmavšie, aby sa dali čítať
	var nad_obrazom: bool = titul != null and titul.visible
	var zaklad := Color.hex(0x3d7cf0ff) if hlavne else (Color(0.06, 0.075, 0.12, 0.66) if nad_obrazom else Color(1, 1, 1, 0.07))
	for stav in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = zaklad
		if stav == "hover":
			sb.bg_color = zaklad.lightened(0.12) if hlavne else (Color(0.2, 0.25, 0.38, 0.8) if nad_obrazom else Color(1, 1, 1, 0.14))
		elif stav == "pressed":
			sb.bg_color = zaklad.darkened(0.1) if hlavne else (Color(0.12, 0.15, 0.24, 0.85) if nad_obrazom else Color(1, 1, 1, 0.1))
		sb.border_color = Color(0, 0, 0, 0) if hlavne else Color(1, 1, 1, 0.1)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(12)
		bt.add_theme_stylebox_override(stav, sb)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 18
	vb.offset_right = -18
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	var l1 := _label(text, 21, Color.WHITE)
	l1.add_theme_font_override("font", preload("res://pisma/BarlowCondensed-SemiBold.ttf"))
	l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(l1)
	if pod != "":
		var l2 := _label(pod, 15, Color(1, 1, 1, 0.88) if hlavne else Color.hex(0xc3c9d3ff))
		l2.add_theme_font_override("font", preload("res://pisma/Barlow-Regular.ttf"))
		l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(l2)
		bt.custom_minimum_size.y = 62
	bt.add_child(vb)
	if zamknute:
		bt.disabled = true
		bt.modulate.a = 0.45
	else:
		bt.mouse_entered.connect(func(): create_tween().tween_property(vb, "offset_left", 24.0, 0.15))
		bt.mouse_exited.connect(func(): create_tween().tween_property(vb, "offset_left", 18.0, 0.15))
		bt.pressed.connect(func():
			if hra._spustam:
				return       # druhý klik, kým sa ešte len stmieva
			if hra.zv:
				hra.zv.hraj("cvak", -16.0, 1.3)
			f.call())
	if hlavne and not zamknute:
		bt.set_meta("hlavne", true)
	menu_stlpec.add_child(bt)
	return bt


func _h1(text: String) -> void:
	var t := _label(text, 92)
	t.add_theme_font_override("font", NADPIS)
	t.add_theme_constant_override("line_spacing", -14)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	t.add_theme_constant_override("shadow_offset_y", 4)
	t.add_theme_constant_override("shadow_outline_size", 6)
	menu_stlpec.add_child(t)


func _h2(text: String, kick := "") -> void:
	if kick != "":
		menu_stlpec.add_child(_label(kick, 16, PE2))
	var t := _label(text, 46)
	t.add_theme_font_override("font", NADPIS)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_stlpec.add_child(t)
	var m := Control.new()
	m.custom_minimum_size.y = 4
	menu_stlpec.add_child(m)


var _aktual_box: PanelContainer


## Pruh v hlavnom menu: „Je dostupná nová verzia – Aktualizovať“.
func _aktual_banner() -> void:
	var a = hra.aktual
	if a == null or not a.zapnute():
		return
	_aktual_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.45, 0.25, 0.92)
	sb.border_color = Color(0.48, 0.88, 0.56, 0.6)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(14)
	_aktual_box.add_theme_stylebox_override("panel", sb)
	menu_stlpec.add_child(_aktual_box)
	if not a.zmena.is_connected(_obnov_aktual):
		a.zmena.connect(_obnov_aktual)
	_obnov_aktual()


func _obnov_aktual() -> void:
	if _aktual_box == null or not is_instance_valid(_aktual_box):
		return
	var a = hra.aktual
	for c in _aktual_box.get_children():
		c.queue_free()
	_aktual_box.visible = a.stav in ["dostupna", "stahujem", "hotovo", "chyba"]
	if not _aktual_box.visible:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_aktual_box.add_child(vb)
	var mb := func(n: int) -> String: return (JZ.t("%.1f MB") % (n / 1048576.0)).replace(".", "," if JZ.kod != "en" else ".")
	match a.stav:
		"dostupna":
			vb.add_child(_label((JZ.t("Je dostupná nová verzia hry") + " " + a.verzia).strip_edges(), 22, Color.WHITE))
			if a.sprava != "" and JZ.kod in ["sk", "cs"]:      # poznámky k verzii sú písané len po slovensky
				var pozn := _label(a.sprava, 15, Color(1, 1, 1, 0.8))
				pozn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				vb.add_child(pozn)
			var b := Button.new()
			b.text = JZ.t("AKTUALIZOVAŤ · ") + mb.call(a.velkost)
			b.custom_minimum_size = Vector2(0, 48)
			b.add_theme_font_size_override("font_size", 20)
			var bs := StyleBoxFlat.new()
			bs.bg_color = Color(0.21, 0.7, 0.4)
			bs.set_corner_radius_all(10)
			b.add_theme_stylebox_override("normal", bs)
			var bh := bs.duplicate()
			bh.bg_color = bs.bg_color.lightened(0.12)
			b.add_theme_stylebox_override("hover", bh)
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(func(): a.spusti())
			vb.add_child(b)
		"stahujem":
			vb.add_child(_label(JZ.t("Sťahujem novú verziu…"), 20, Color.WHITE))
			var pb := ProgressBar.new()
			pb.max_value = max(a.velkost, 1)
			pb.value = a.stiahnute
			pb.show_percentage = false
			pb.custom_minimum_size = Vector2(0, 12)
			vb.add_child(pb)
			vb.add_child(_label(JZ.t("%s z %s") % [mb.call(a.stiahnute), mb.call(a.velkost)], 15, Color(1, 1, 1, 0.8)))
		"hotovo":
			var l := _label(a.sprava, 18, Color.WHITE)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(l)
		"chyba":
			var l2 := _label(a.sprava, 17, Color(1, 0.75, 0.7))
			l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(l2)
			var b2 := Button.new()
			b2.text = JZ.t("Skúsiť znova")
			b2.custom_minimum_size = Vector2(0, 40)
			b2.focus_mode = Control.FOCUS_NONE
			b2.pressed.connect(func():
				a.stav = "nic"
				a.skontroluj())
			vb.add_child(b2)


func ukaz_menu(kapitoly: Array) -> void:
	if hra._spustam:
		return       # práve sa stavia iná scéna; menu by jej vzalo hráča a hra by ostala stáť
	hra.pozadie_menu()
	_vycisti_menu()
	_h1(JZ.t("Elektrikár"))
	var podt := _label(JZ.t("Noc v Lipovci"), 24, PE2)
	podt.add_theme_font_override("font", preload("res://pisma/BarlowCondensed-SemiBold.ttf"))
	menu_stlpec.add_child(podt)
	menu_stlpec.add_child(_drot())
	_aktual_banner()
	var odomk: int = hra.citaj_postup("odomknute", 0)
	var posl: int = hra.citaj_postup("posledna", -1)
	# kým sú spojení dvaja, vlastná rozrobená práca počká: v spoločnej hre sa neukladá
	var st = hra.nacitaj_stav() if not (hra.siet and hra.siet.zapnute() and hra.siet.druhy >= 2) else null
	if hotove_domy() > 0:
		menu_stlpec.add_child(_domceky(hotove_domy(), hra.hlavnych()))
	var ma_pokracovat := false
	if st != null and int(st["i"]) < kapitoly.size():
		var ci := int(st["i"])
		var je_p: bool = st.has("porucha")
		var meno := JZ.t(str(kapitoly[ci]["short"]))
		var popis := JZ.t("Kapitola %d · %s · rozohraná") % [ci + 1, meno]
		if je_p:
			popis = JZ.t("Nočná porucha · %s · rozrobená") % meno
		elif hra.je_vedlajsia(ci):
			popis = JZ.t("Vedľajšia úloha · %s · rozohraná") % meno
		_mb(JZ.t("Pokračovať"), popis, func(): hra.pokracuj(ci, je_p), true)
		ma_pokracovat = true
	elif posl >= 0 and posl < kapitoly.size() and odomk > 0:
		_mb(JZ.t("Pokračovať"), JZ.t("Dedina Lipovec · vyber si zákazku"), func(): hra.spusti_dedinu(-1), true)
		ma_pokracovat = true
	elif posl >= 0 and posl < kapitoly.size():
		_mb(JZ.t("Pokračovať"), JZ.t("Kapitola %d · %s") % [posl + 1, JZ.t(kapitoly[posl]["short"])], func(): hra.vstup(posl), true)
		ma_pokracovat = true
	_mb(JZ.t("Nová hra"), JZ.t("Začneš od prvej kapitoly") if odomk > 0 else JZ.t("Búrka, tma a dvanásť zákaziek v Lipovci"), func(): ukaz_hrdinu(kapitoly), not ma_pokracovat)
	_mb(JZ.t("Hra s kamarátom (cez internet)"), JZ.t("Čakáreň – spolu si vyberiete kapitolu"), func(): ukaz_online(kapitoly))
	# menej dôležité voľby v dvoch stĺpcoch, aby menu nezakrylo dedinu
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", 8)
	gr.add_theme_constant_override("v_separation", 8)
	menu_stlpec.add_child(gr)
	var male := [["Kapitoly", func(): ukaz_kapitoly(kapitoly)]]
	if st != null and odomk > 0:
		male.push_front([JZ.t("Do dediny"), func(): hra.spusti_dedinu(-1)])      # rozrobená práca počká
	if hra.citaj_postup("hrdina", null) != null:
		male.append([JZ.t("Upraviť postavu"), func(): ukaz_hrdinu(kapitoly, true)])
	male.append_array([["Nastavenia", func(): ukaz_nastavenia(false)],
		[JZ.t("Ako hrať"), func(): ukaz_pomoc(func(): ukaz_menu(kapitoly))],
		[JZ.t("Ukončiť hru"), func(): get_tree().quit()]])
	for m in male:
		var bt := _mb(m[0], "", m[1])
		bt.reparent(gr)
		bt.custom_minimum_size.y = 50
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_verzia_v_menu(kapitoly)
	menu.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Vpravo dole číslo verzie; po kliknutí zoznam noviniek (žltá bodka = hráč ich ešte nevidel).
func _verzia_v_menu(kapitoly: Array) -> void:
	var bt := Button.new()
	bt.name = "VerziaMenu"
	bt.text = JZ.t("Verzia %s · Čo je nové") % str(ProjectSettings.get_setting("application/config/version", ""))
	bt.flat = true
	bt.focus_mode = Control.FOCUS_NONE
	bt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	bt.add_theme_font_size_override("font_size", 16)
	bt.add_theme_color_override("font_color", Color(1, 1, 1, 0.66))
	bt.add_theme_color_override("font_hover_color", PE2)
	bt.add_theme_color_override("font_pressed_color", PE2)
	for stav in ["normal", "hover", "pressed"]:
		bt.add_theme_stylebox_override(stav, StyleBoxEmpty.new())
	if str(hra.nastavenia.get("videne_novinky", "")) != Novinky.najnovsia():
		bt.icon = _svg_obrazok('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><circle cx="12" cy="12" r="6" fill="#f1d220"/></svg>', 20)
		bt.add_theme_constant_override("icon_max_width", 20)
	bt.pressed.connect(func():
		hra.zv.hraj("cvak", -14.0, 1.2)
		ukaz_novinky(kapitoly))
	menu.add_child(bt)
	bt.visible = _uvod == null
	bt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	bt.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bt.offset_right = -24
	bt.offset_bottom = -14


func ukaz_novinky(kapitoly: Array) -> void:
	hra.nastavenia["videne_novinky"] = Novinky.najnovsia()
	hra.uloz_nastavenia_neskor()
	_vycisti_menu()
	var siroka := _siroka(JZ.t("Čo je nové"), 1000.0)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	siroka.add_child(sc)
	var st := VBoxContainer.new()
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st.add_theme_constant_override("separation", 10)
	sc.add_child(st)
	for v in Novinky.ZOZNAM:
		var h := _label(JZ.t("Verzia %s") % v[0], 26, PE2)
		h.add_theme_font_override("font", preload("res://pisma/BarlowCondensed-SemiBold.ttf"))
		st.add_child(h)
		for r in v[1]:
			var riadok := HBoxContainer.new()
			riadok.add_theme_constant_override("separation", 12)
			var b := _label("•", 19, PE2)
			b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			riadok.add_child(b)
			var l := _label(JZ.t(r), 19, INK)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			riadok.add_child(l)
			st.add_child(riadok)
		var med := Control.new()
		med.custom_minimum_size.y = 8
		st.add_child(med)
	sc.custom_minimum_size.y = minf(menu.size.y - 220.0, 560.0)
	_spat_siroka(siroka, func(): ukaz_menu(kapitoly))


## Rad domčekov pod názvom: žlté už svietia, sivé čakajú na elektrikára.
func _domceky(hotove: int, spolu: int) -> Control:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 5)
	for i in spolu:
		var sv := i < hotove
		r.add_child(_svg('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><path d="M12 3 2.5 11H5v10h14V11h2.5z" fill="%s"/><path d="M9.5 13h5v5h-5z" fill="%s"/></svg>' % (["#f1d220", "#3b3105"] if sv else ["#59616e", "#262b34"]), 24))
	var l := _label("%d / %d" % [hotove, spolu], 17, Color(1, 1, 1, 0.75))
	l.add_theme_font_override("font", preload("res://pisma/Barlow-SemiBold.ttf"))
	r.add_child(l)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_bottom", 10)
	m.add_child(r)
	return m


static func _svg_obrazok(kod: String, vel: int) -> Texture2D:
	var img := Image.new()
	img.load_svg_from_string(kod, vel / 24.0 * 2.0)
	return ImageTexture.create_from_image(img)


static func _svg(kod: String, vel: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _svg_obrazok(kod, vel)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(vel, vel)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Široká obrazovka menu (kapitoly, nápoveda): nadpis, obsah a tlačidlo Späť v strede nad stmaveným obrazom.
func _siroka(nadpis: String, sirka: float) -> VBoxContainer:
	var sc: Control = menu.find_child("Posun", true, false)
	if sc:
		sc.visible = false
	if titul.visible:
		titul.rezim("panel")
	_tvorba = Control.new()
	_tvorba.name = "SirokeMenu"
	_tvorba.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tvorba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(_tvorba)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tvorba.add_child(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = minf(sirka, menu.size.x - 60.0)
	v.add_theme_constant_override("separation", 14)
	c.add_child(v)
	var h := HBoxContainer.new()
	h.name = "Hlavicka"
	v.add_child(h)
	var t := _label(nadpis, 46)
	t.add_theme_font_override("font", NADPIS)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	_tvorba.modulate.a = 0.0
	_tvorba.create_tween().tween_property(_tvorba, "modulate:a", 1.0, 0.25)
	return v


func _spat_siroka(v: VBoxContainer, spat: Callable) -> void:
	var bt := _mb(JZ.t("Späť"), "", spat, true)
	bt.reparent(v)
	bt.set_meta("spat", true)
	bt.custom_minimum_size = Vector2(260, 52)
	bt.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


func ukaz_kapitoly(kapitoly: Array) -> void:
	_vycisti_menu()
	var v := _siroka(JZ.t("Kapitoly"), 1480.0)
	var mx: int = hra.citaj_postup("odomknute", 0)
	var hv: Dictionary = hra.citaj_postup("hviezdy", {})
	var spolu := 0
	for x in hv.values():
		spolu += int(x)
	var hl: HBoxContainer = v.get_node("Hlavicka")
	hl.add_child(hviezda(true, 26))
	var poc := _label("%d / %d" % [spolu, kapitoly.size() * 3], 24, INK)
	poc.add_theme_font_override("font", preload("res://pisma/BarlowCondensed-SemiBold.ttf"))
	hl.add_child(poc)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var mr := HFlowContainer.new()
	mr.custom_minimum_size.x = v.custom_minimum_size.x - 14.0
	# na širokej obrazovke šesť vedľa seba, aby bolo všetko vidno naraz
	var W := 270.0 if mr.custom_minimum_size.x < 1400.0 else floorf((mr.custom_minimum_size.x - 5.0 * 14.0) / 6.0)
	mr.add_theme_constant_override("h_separation", 14)
	mr.add_theme_constant_override("v_separation", 14)
	sc.add_child(mr)
	for i in kapitoly.size():
		var vedl: bool = hra.je_vedlajsia(i)
		var meno := JZ.t(str(kapitoly[i]["short"]))
		if hra.odomknuta(i, mx):
			var n := int(hv.get(str(i), 0))
			var hotova: bool = hv.has(str(i)) if vedl else i < mx or n > 0
			mr.add_child(_karta_kapitoly(i, meno, (JZ.t("Hotová") if vedl else JZ.t("Dokončená")) if hotova else JZ.t("Odomknutá"), vedl, hotova, false, n, func(): hra.vstup(i), W, hra.rozohrana(i)))
		else:
			var dovod := JZ.t("Odomkne sa po kapitole %d") % int(kapitoly[i].get("od", 0)) if vedl else JZ.t("Zamknutá")
			mr.add_child(_karta_kapitoly(i, meno if vedl else "???", dovod, vedl, false, true, 0, func(): pass, W))
	_spat_siroka(v, func(): ukaz_menu(kapitoly))
	# kartičky sa posúvajú, len keď sa nezmestia
	await get_tree().process_frame
	if is_instance_valid(sc) and is_instance_valid(mr):
		sc.custom_minimum_size.y = minf(mr.size.y, menu.size.y - 186.0)


## Kartička kapitoly: dom v dedine (pred opravou bez svetla, potom rozsvietený), číslo, názov, hviezdičky.
func _karta_kapitoly(i: int, meno: String, popis: String, vedl: bool, hotova: bool, zamknuta: bool, hviezd: int, f: Callable, W := 270.0, rozrobena := false) -> Button:
	var vo := roundf((W - 12.0) * 0.56)      # výška obrázka
	var bt := Button.new()
	bt.custom_minimum_size = Vector2(W, vo + 77)
	bt.focus_mode = Control.FOCUS_NONE
	bt.disabled = zamknuta
	bt.pivot_offset = bt.custom_minimum_size * 0.5
	for stav in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.045, 0.055, 0.085, 0.86)
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(2)
		sb.border_color = PE2 if stav in ["hover", "pressed"] else Color(1, 1, 1, 0.12)
		bt.add_theme_stylebox_override(stav, sb)
	var ram := Panel.new()
	ram.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ram.position = Vector2(6, 6)
	ram.size = Vector2(W - 12, vo)
	ram.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color.WHITE
	rs.set_corner_radius_all(10)
	ram.add_theme_stylebox_override("panel", rs)
	bt.add_child(ram)
	var ob := TextureRect.new()
	ob.texture = load("res://ui/kap/%d_%s.jpg" % [i + 1, "svetlo" if hotova else "tma"])
	ob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ob.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ob.modulate = Color(0.34, 0.36, 0.44) if zamknuta else Color(1.25, 1.25, 1.25)
	ram.add_child(ob)
	if zamknuta:
		var z := _svg('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><path d="M7 10V8a5 5 0 0 1 10 0v2" fill="none" stroke="#dfe3ea" stroke-width="2.2"/><rect x="5" y="10" width="14" height="10.5" rx="2.2" fill="#dfe3ea"/><circle cx="12" cy="14.6" r="1.5" fill="#1b2130"/><rect x="11.3" y="14.8" width="1.4" height="3" fill="#1b2130"/></svg>', 44)
		z.position = Vector2(W / 2 - 22, vo / 2 - 16)
		z.size = Vector2(44, 44)
		z.modulate.a = 0.85
		bt.add_child(z)
	# číslo kapitoly (vedľajšia úloha má blesk)
	var c := PanelContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = Vector2(14, 14)
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(0.04, 0.05, 0.08, 0.78) if not hotova else PE2
	cs.set_corner_radius_all(9)
	cs.content_margin_left = 10
	cs.content_margin_right = 10
	cs.content_margin_top = 1
	cs.content_margin_bottom = 2
	c.add_theme_stylebox_override("panel", cs)
	if vedl:
		c.add_child(ikona_blesk(20, "#1a1a1a" if hotova else "#f1d220"))
	else:
		var cl := _label(str(i + 1), 21, Color(0.08, 0.08, 0.08) if hotova else INK)
		cl.add_theme_font_override("font", NADPIS)
		c.add_child(cl)
	bt.add_child(c)
	var ml := _label(meno, 20, INK if not zamknuta else MUT)
	ml.add_theme_font_override("font", preload("res://pisma/BarlowCondensed-SemiBold.ttf"))
	ml.position = Vector2(14, vo + 11)
	ml.size = Vector2(W - 28, 26)
	ml.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ml.clip_text = true
	ml.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bt.add_child(ml)
	var r := HBoxContainer.new()
	r.position = Vector2(14, vo + 42)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_constant_override("separation", 3)
	if hotova and hviezd > 0:
		for j in 3:
			r.add_child(hviezda(j < hviezd, 20))
	else:
		var pl := _label(popis, 15, PE2 if not zamknuta else MUT)
		pl.add_theme_font_override("font", preload("res://pisma/Barlow-Regular.ttf"))
		r.add_child(pl)
	bt.add_child(r)
	if rozrobena:
		# rozrobená práca: klik na kartičku v nej pokračuje
		var rp := PanelContainer.new()
		rp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rs2 := StyleBoxFlat.new()
		rs2.bg_color = Color.hex(0x3d7cf0ff)
		rs2.set_corner_radius_all(9)
		rs2.content_margin_left = 9
		rs2.content_margin_right = 9
		rs2.content_margin_top = 2
		rs2.content_margin_bottom = 3
		rp.add_theme_stylebox_override("panel", rs2)
		var rl := _label(JZ.t("Rozohraná"), 14)
		rl.add_theme_font_override("font", preload("res://pisma/Barlow-SemiBold.ttf"))
		rp.add_child(rl)
		bt.add_child(rp)
		rp.position = Vector2(W - 14.0 - rp.get_combined_minimum_size().x, 14)
	if not zamknuta:
		bt.mouse_entered.connect(func(): bt.create_tween().tween_property(bt, "scale", Vector2(1.03, 1.03), 0.12).set_ease(Tween.EASE_OUT))
		bt.mouse_exited.connect(func(): bt.create_tween().tween_property(bt, "scale", Vector2.ONE, 0.12))
		bt.pressed.connect(func():
			if hra.zv:
				hra.zv.hraj("cvak", -16.0, 1.3)
			f.call())
	return bt


func ukaz_pomoc(spat: Callable) -> void:
	_vycisti_menu()
	var siroka := _siroka(JZ.t("Ako hrať"), 1380.0)
	var dva := HBoxContainer.new()
	dva.add_theme_constant_override("separation", 36)
	siroka.add_child(dva)
	dva.add_child(_ovladac_prehlad() if Klavesy.ovladac else _klavesy_prehlad())
	var odseky := [
		[JZ.t("Myš:"), JZ.t(" Rozhliadaš sa myšou. Ak v Nastaveniach vypneš Rozhliadanie pohybom myši, pozeráš sa ťahaním so stlačeným tlačidlom a pri okraji obrazovky sa pohľad otáča sám.").strip_edges()],
		[JZ.t("Ovládač:"), JZ.t("hru môžeš hrať aj herným ovládačom, stačí ho pripojiť a niečo stlačiť. Pri zapájaní hýbeš kurzorom ľavou páčkou, kríž preskočí na najbližšiu svorku alebo tlačidlo a podržaným %s ťaháš žilu.") % Klavesy.tlacidlo("pouzit")],
		[JZ.t("Práca:"), JZ.t("zameraj krížik na vec a stlač %s. Predmet, ktorý máš vybratý v spodnom rade, držíš v ruke.") % Klavesy.nazov("pouzit")],
		[JZ.t("Spodný rad:"), JZ.t("prvé políčko je tvoja ruka (nič nedržíš), na ďalších piatich máš veci po ruke. Vyberáš ich klávesmi %s až %s alebo kolieskom myši. Ostatné veci sú v batohu (%s) – odtiaľ si ich presunieš do spodného radu.") % [Klavesy.nazov("s1"), Klavesy.nazov("s6"), Klavesy.nazov("batoh")]],
		[JZ.t("Kým obvod nie je pripojený v rozvádzači,"), JZ.t("nejde doň prúd a na krabiciach, vypínačoch, svetlách a zásuvkách môžeš robiť bez vypínania. Keď ho v rozvádzači pripojíš a zapneš, platí bezpečnosť nižšie.")],
		[JZ.t("Bezpečnosť:"), JZ.t("v rozvádzači vypni istič obvodu, na ktorom robíš (do rozvádzača samotného siahaj len pri vypnutom hlavnom vypínači). V meraní najprv over skúšačku na prívode (L prívod – N), potom na vypnutom obvode zmeraj L–N aj L–PE. Inak ťa kopne prúd.")],
		[JZ.t("Káble:"), JZ.t("s káblom v ruke použi prvý bod, prejdi k druhému a použi ho – kábel sa ťahá za tebou a potom sa odvinie po stene. Pozor na správny prierez. Svetlá aj zásuvky s rovnakým káblom môžeš zapojiť do série v ľubovoľnom poradí.")],
		[JZ.t("Rozvádzač:"), JZ.t("pri vypnutom hlavnom vypínači ho otvor, odskrutkuj kryt a nové ističe potiahni z tácky na voľné miesto DIN lišty. Hornú svorku ističa prepoj na fázový hrebeň L1, L2 alebo L3. Žily ukladaj do žľabu: klikni na oranžovú žilu a potom na ľavý alebo pravý žľab.")],
		[JZ.t("Otvoriť:"), JZ.t("keď zameriaš debnu alebo skrinku, stlač %s alebo %s. Kláves %s otvorí aj prístroj či rozvádzač, keď máš v ruke kábel alebo inú vec – nemusíš ju odkladať.") % [Klavesy.nazov("pouzit"), Klavesy.nazov("otvorit"), Klavesy.nazov("otvorit")]],
		[JZ.t("Schodiskový vypínač:"), JZ.t("má spoločnú svorku L a prepínacie svorky 1 a 2. Prepínacie vodiče oboch vypínačov spoj v krabici: jednotku s jednotkou, dvojku s dvojkou.")],
		[JZ.t("Svorky:"), JZ.t("otvor prístroj, odskrutkuj kryt, odizoluj kábel a pretiahni každú žilu na správnu svorku. V krabici si pridáš WAGO svorky (2, 3, 5 alebo 10 dierok) a do jednej daj vždy rovnaké vodiče. Potom kryt nasaď a priskrutkuj. Chybu prezradí až istič, ktorý pri zapnutí vypadne.")],
		[JZ.t("Rada"), JZ.t("(%s alebo tlačidlo v hornej lište) povie, čo robiť ďalej, a modrý svetelný stĺp ukáže, kam ísť.") % Klavesy.nazov("rada")],
		[JZ.t("Dedina:"), JZ.t("po dokončení zákazky vyjdi dverami von do Lipovca. Domy so žltou značkou čakajú na elektrikára – podíď k dverám a stlač %s. Mapa dediny je na klávese %s, malá mapka v rohu ukazuje, kam sa pozeráš. Na mape klikni na dom a ocitneš sa pred jeho dverami.") % [Klavesy.nazov("pouzit"), Klavesy.nazov("mapa")]],
		[JZ.t("Vedľajšie úlohy:"), JZ.t("v dedine sa postupne odomkne päť: prístrešok na auto, svetlo na zastávke, zvonček u suseda Fera, nabíjačka pre obec a zvon na veži. Príbeh neposúvajú, ale naučíš sa pri nich nové prístroje a získaš ďalšie hviezdičky.")],
		[JZ.t("Nočné poruchy:"), JZ.t("po %d. kapitole v dedine pribudne dom s červenou značkou: sused Fero tam niečo „doladil“. Prikladaj skúšačku k prístrojom, zisti, kam až prúd ide, a zle zapojenú žilu oprav. Hľadať môžete aj dvaja – v menu Hra s kamarátom.") % hra.POR.OD_KAPITOLY],
		[JZ.t("Fotenie:"), JZ.t("stlač %s alebo v pauze zvoľ Fotiť. Svet sa zastaví a s kamerou poletíš, kam chceš. Fotky nájdeš v Obrázkoch v priečinku Elektrikar.") % Klavesy.nazov_klavesu(int(Klavesy.mapa.get("foto", KEY_P)))],
	]
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size.y = minf(menu.size.y - 190.0, 690.0)
	dva.add_child(sc)
	var st := VBoxContainer.new()
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st.add_theme_constant_override("separation", 11)
	sc.add_child(st)
	for o in odseky:
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.fit_content = true
		r.scroll_active = false
		r.mouse_filter = Control.MOUSE_FILTER_PASS
		r.add_theme_font_size_override("normal_font_size", 17)
		r.add_theme_font_size_override("bold_font_size", 17)
		r.add_theme_font_override("bold_font", TUCNE)
		r.add_theme_color_override("default_color", INK)
		r.text = "[color=#f1d220][b]%s[/b][/color] %s" % [o[0], str(o[1]).replace("[", "[lb]")]
		st.add_child(r)
	_spat_siroka(siroka, spat)


## Prehľad klávesov ako na klávesnici – vždy podľa toho, ako si ich hráč nastavil.
func _klavesy_prehlad() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 400
	v.add_theme_constant_override("separation", 9)
	var riadok := func(klavesy: Array, popis: String):
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		var kl := HBoxContainer.new()
		kl.custom_minimum_size.x = 184
		kl.alignment = BoxContainer.ALIGNMENT_END
		kl.add_theme_constant_override("separation", 5)
		for k in klavesy:
			kl.add_child(_klaves_cap(k))
		h.add_child(kl)
		var m := Control.new()
		m.custom_minimum_size.x = 8
		h.add_child(m)
		var l := _label(popis, 18, INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(l)
		v.add_child(h)
	riadok.call([Klavesy.nazov("vpred"), Klavesy.nazov("vlavo"), Klavesy.nazov("vzad"), Klavesy.nazov("vpravo")], JZ.t("Chôdza"))
	for a in ["beh", "skok", "cupnut", "pouzit", "otvorit"]:
		riadok.call([Klavesy.nazov(a)] + (["@mys"] if a == "pouzit" else []), JZ.t(Klavesy.NAZVY[a]))
	riadok.call([Klavesy.nazov("s1"), "–", Klavesy.nazov("s6")], JZ.t("Spodný rad:").trim_suffix(":"))
	for a in ["batoh", "vyhodit", "lampa", "rada", "ulohy", "mapa", "foto"]:
		riadok.call([Klavesy.nazov(a)], JZ.t(Klavesy.NAZVY[a]))
	riadok.call(["Esc"], JZ.t("Pauza") + " / " + JZ.t("Späť"))
	riadok.call(["F11"], JZ.t("Celá obrazovka"))
	var p := _label(JZ.t("Klávesy si prestavíš v Nastaveniach."), 15, MUT)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(p)
	return v


## To isté pre herný ovládač.
func _ovladac_prehlad() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 400
	v.add_theme_constant_override("separation", 9)
	var N := Klavesy.NAZVY
	var riadky := [[["L"], JZ.t("Chôdza")], [["R"], JZ.t("Rozhliadanie")]]
	for a in ["beh", "skok", "cupnut", "pouzit", "otvorit"]:
		riadky.append([[Klavesy.nazov(a)], JZ.t(N[a])])
	riadky.append([[Klavesy.nazov("s1"), Klavesy.nazov("s6")], JZ.t("Spodný rad:").trim_suffix(":")])
	for a in ["batoh", "vyhodit", "lampa", "rada", "ulohy", "mapa"]:
		riadky.append([[Klavesy.nazov(a)], JZ.t(N[a])])
	riadky.append([["Start"], JZ.t("Pauza")])
	riadky.append([[Klavesy.nazov("skok")], JZ.t("Späť")])
	for q in riadky:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		var kl := HBoxContainer.new()
		kl.custom_minimum_size.x = 120
		kl.alignment = BoxContainer.ALIGNMENT_END
		kl.add_theme_constant_override("separation", 5)
		for k in q[0]:
			kl.add_child(_klaves_cap(k))
		h.add_child(kl)
		var m := Control.new()
		m.custom_minimum_size.x = 8
		h.add_child(m)
		h.add_child(_label(q[1], 18, INK))
		v.add_child(h)
	return v


func _klaves_cap(t: String) -> Control:
	if t == "–":
		return _label("–", 20, MUT)
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.18, 0.24, 0.95)
	sb.border_color = Color(1, 1, 1, 0.22)
	sb.set_border_width_all(1)
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	if t == "@mys2":
		# pravé tlačidlo myši
		p.add_child(_svg('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><rect x="6" y="2.5" width="12" height="19" rx="6" fill="none" stroke="#f2efe8" stroke-width="1.6"/><path d="M12 2.5v7.5h6V8.5a6 6 0 0 0-6-6z" fill="#f1d220"/></svg>', 24))
	elif t == "@mys":
		# ľavé tlačidlo myši
		p.add_child(_svg('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><rect x="6" y="2.5" width="12" height="19" rx="6" fill="none" stroke="#f2efe8" stroke-width="1.6"/><path d="M12 2.5v7.5H6V8.5a6 6 0 0 1 6-6z" fill="#f1d220"/></svg>', 24))
	else:
		var l := _label(t, 17, INK)
		l.add_theme_font_override("font", preload("res://pisma/Barlow-SemiBold.ttf"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 16
		p.add_child(l)
	return p


## Úvodná obrazovka ako v pôvodnej hre: nočný Lipovec, názov vľavo dole
## a vpravo karta s tlačidlom „Spustiť hru“.
signal uvod_hotovy
var _uvod: Control


func ukaz_uvod() -> void:
	_uvod = Control.new()
	_uvod.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_uvod.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_uvod)
	# ten istý obraz ako za menu: po kliknutí sa len vymení text za tlačidlá
	_menu_stred.visible = false
	_ukaz_verziu(false)      # úvod má vpravo dole vlastný nápis s verziou
	titul.rezim("uvod")
	titul.rozsviet()
	if hra.zv and not titul.rozsvietene.is_connected(_zvuk_rozsvietenia):
		titul.rozsvietene.connect(_zvuk_rozsvietenia)
	var ttl := VBoxContainer.new()
	ttl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ttl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ttl.offset_left = 84
	ttl.offset_bottom = -78
	ttl.add_theme_constant_override("separation", 0)
	_uvod.add_child(ttl)
	var h1 := _label(JZ.t("ELEKTRIKÁR"), 164)
	h1.add_theme_font_override("font", NADPIS)
	h1.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	h1.add_theme_constant_override("shadow_offset_y", 6)
	h1.add_theme_constant_override("shadow_outline_size", 14)
	ttl.add_child(h1)
	ttl.add_child(_drot(420.0))
	var p := _label(JZ.t("Noc v Lipovci"), 30, Color.hex(0xe4e8f0ff))
	p.add_theme_font_override("font", preload("res://pisma/Barlow-SemiBold.ttf"))
	p.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	p.add_theme_constant_override("shadow_offset_y", 2)
	ttl.add_child(p)
	var med := Control.new()
	med.custom_minimum_size.y = 30
	ttl.add_child(med)
	var play := Button.new()
	play.custom_minimum_size = Vector2(360, 74)
	play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	play.focus_mode = Control.FOCUS_NONE
	for stav in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = PE2 if stav != "hover" else Color(1.0, 0.9, 0.3)
		sb.set_corner_radius_all(14)
		sb.shadow_color = Color(0.945, 0.824, 0.125, 0.22 if stav != "hover" else 0.4)
		sb.shadow_size = 20
		play.add_theme_stylebox_override(stav, sb)
	var ph := HBoxContainer.new()
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	ph.add_theme_constant_override("separation", 12)
	ph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(ikona_blesk(28, "#14161b"))
	var pl := _label(JZ.t("SPUSTIŤ HRU"), 32, Color.hex(0x14161bff))
	pl.add_theme_font_override("font", NADPIS)
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(pl)
	play.add_child(ph)
	play.pressed.connect(func():
		hra.zv.hraj("cvak", -10.0, 1.1)
		_zavri_uvod())
	ttl.add_child(play)
	var ver := _label(JZ.t("Verzia %s · hra beží bez internetu") % str(ProjectSettings.get_setting("application/config/version", "")), 14, Color(1, 1, 1, 0.55))
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ver.offset_right = -28
	ver.offset_bottom = -20
	_uvod.add_child(ver)
	# nábeh: obraz sa vynorí z tmy, potom názov
	var clona := ColorRect.new()
	clona.color = Color(0.012, 0.016, 0.034)
	clona.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_uvod.add_child(clona)
	_uvod.move_child(clona, 0)
	clona.create_tween().tween_property(clona, "color:a", 0.0, 1.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	ttl.modulate.a = 0.0
	ttl.create_tween().tween_property(ttl, "modulate:a", 1.0, 0.9).set_delay(0.5).set_ease(Tween.EASE_OUT)


func _zvuk_rozsvietenia() -> void:
	if _uvod:
		hra.zv.hraj("svetlo", -10.0, 0.85, false)


func _ukaz_verziu(ano: bool) -> void:
	var vm: Node = menu.get_node_or_null("VerziaMenu")
	if vm:
		vm.visible = ano


func _zavri_uvod() -> void:
	if _uvod == null:
		return
	var u := _uvod
	_uvod = null
	titul.rezim("menu")
	_menu_stred.visible = true
	_ukaz_verziu(true)
	_menu_stred.modulate.a = 0.0
	_menu_stred.create_tween().tween_property(_menu_stred, "modulate:a", 1.0, 0.45).set_delay(0.2)
	var tw := create_tween()
	tw.tween_property(u, "modulate:a", 0.0, 0.45)
	tw.tween_callback(u.queue_free)
	uvod_hotovy.emit()


func obnov_zivoty() -> void:
	if srdcia:
		var z: int = clamp(hra.zivoty, 0, 3)
		srdcia.text = "♥".repeat(z) + "♡".repeat(3 - z)


## Obrazovka po dokončení kapitoly so štatistikou.
## Prišiel si o všetky životy – obrazovka ako v pôvodnej hre.
func ukaz_uraz() -> void:
	if obr:
		obr.zrus()             # nič nesmie túto stránku prekryť
	zavri_okna()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	_vycisti_menu()
	menu.visible = true
	_h2(JZ.t("V hre to môžeš skúsiť znova. V skutočnosti nie."), JZ.t("Úraz elektrickým prúdom"))
	menu_stlpec.add_child(_drot())
	var t := _label(JZ.t("Vypni, zaisti proti opätovnému zapnutiu, over skúšačkou, že nie je napätie. Až potom pracuj."), 17, INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_stlpec.add_child(t)
	var med := Control.new()
	med.custom_minimum_size.y = 6
	menu_stlpec.add_child(med)
	_mb(JZ.t("Skúsiť kapitolu znova") if hra.porucha.is_empty() else JZ.t("Skúsiť znova"), "", func():
		if hra.porucha.is_empty():
			hra.spusti(hra.kap_i, false)
		else:
			hra.odznova(), true)
	_mb("Menu", "", func(): ukaz_menu(hra.kapitoly))


var _caka_klaves := ""
var _klavesy_z_pauzy := false


## Ovládanie klávesnicou (ako v pôvodnej hre): klikni na akciu a stlač nový kláves.
func ukaz_klavesy(z_pauzy := false) -> void:
	_klavesy_z_pauzy = z_pauzy
	_vycisti_menu()
	menu.visible = true
	titul.rezim("stlpec")
	_h2(JZ.t("Ovládanie klávesnicou"))
	var pozn := _label(JZ.t("Klikni na akciu a stlač nový kláves. Esc zruší zmenu. Šípky na chôdzu fungujú vždy."), 15, MUT)
	pozn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_stlpec.add_child(pozn)
	if _upoz_klaves != "":
		menu_stlpec.add_child(_label(_upoz_klaves, 15, Color.hex(0xff8a80ff)))
	var gr := GridContainer.new()
	gr.columns = 4
	gr.add_theme_constant_override("h_separation", 16)
	gr.add_theme_constant_override("v_separation", 6)
	for a in Klavesy.PORADIE:
		var l := _label(Klavesy.NAZVY[a], 17, INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gr.add_child(l)
		var b := Button.new()
		b.text = JZ.t("Stlač kláves…") if _caka_klaves == a else Klavesy.nazov(a)
		b.custom_minimum_size = Vector2(150, 36)
		b.add_theme_font_size_override("font_size", 17)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			_caka_klaves = a
			ukaz_klavesy(_klavesy_z_pauzy))
		gr.add_child(b)
	menu_stlpec.add_child(gr)
	_mb(JZ.t("Obnoviť predvolené"), "", func():
		hra.nastavenia["klavesy"] = {}
		Klavesy.nastav({})
		_caka_klaves = ""
		_upoz_klaves = ""
		hra.uloz_nastavenia()
		obnov_klavesy()
		ukaz_klavesy(_klavesy_z_pauzy))
	_mb(JZ.t("Späť"), "", func():
		_caka_klaves = ""
		_upoz_klaves = ""
		ukaz_nastavenia(_klavesy_z_pauzy), true).set_meta("spat", true)


var _upoz_klaves := ""


func _priradi_klaves(e: InputEventKey) -> void:
	if e.physical_keycode == 0:
		return      # kláves, ktorý systém nevie pomenovať (niektoré multimediálne) – počkaj na iný
	if e.physical_keycode in Klavesy.ZAKAZANE and e.physical_keycode != KEY_ESCAPE:
		# šípky a medzerník majú stálu úlohu – počkaj na iný kláves
		_upoz_klaves = JZ.t("%s má stálu úlohu, vyber iný kláves.") % Klavesy.nazov_klavesu(e.physical_keycode)
		ukaz_klavesy(_klavesy_z_pauzy)
		return
	_upoz_klaves = ""
	if e.physical_keycode != KEY_ESCAPE:
		var k: int = e.physical_keycode
		var m: Dictionary = hra.nastavenia.get("klavesy", {})
		if not (m is Dictionary):
			m = {}
		# ak kláves už mala iná akcia, vymenia sa
		for a in Klavesy.mapa:
			if int(Klavesy.mapa[a]) == k and a != _caka_klaves:
				m[a] = int(Klavesy.mapa[_caka_klaves])
		m[_caka_klaves] = k
		hra.nastavenia["klavesy"] = m
		Klavesy.nastav(m)
		hra.uloz_nastavenia()
		obnov_klavesy()
	_caka_klaves = ""
	ukaz_klavesy(_klavesy_z_pauzy)


## Slovenský tvar podľa čísla: 1 chyba, 2 – 4 chyby, 0 a 5+ chýb.
static func _tvar(n: int, jeden: String, dva_styri: String, viac: String) -> String:
	if n == 1:
		return jeden
	if n >= 2 and n <= 4:
		return dva_styri
	return viac


func ukaz_koniec_kapitoly() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	_vycisti_menu()
	menu.visible = true
	var vedlajsia: bool = hra.je_vedlajsia(hra.kap_i)
	var posledna: bool = hra.kap_i == hra.hlavnych() - 1
	var st: Dictionary = hra.stat
	if posledna:
		menu_stlpec.add_child(_label(JZ.t("Koniec príbehu"), 16, PE2))
		_h1(JZ.t("Lipovec svieti"))
		menu_stlpec.add_child(_drot())
		var ptx := _label(hra.G(JZ.t("Pani Hrušová má svetlo, Kováč kávu aj kompresor, hasiči sirénu, Gregušová suchú pivnicu, farár teplú vodu, škola schodiskové svetlo, novomanželia kuchyňu, gazda Jano vodu pre kravy a deti novú škôlku. A {N} si {vyslúžila|vyslúžil} miesto vedľa majstra.")), 17, INK)
		ptx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu_stlpec.add_child(ptx)
	else:
		_h2(JZ.t(str(hra.k.get("short", ""))), JZ.t("Vedľajšia úloha hotová") if vedlajsia else JZ.t("Kapitola %d z %d hotová") % [hra.kap_i + 1, hra.hlavnych()])
		if hra.siet and hra.siet.zapnute():
			# ako v pôvodnej hre: hra s kamarátom sa počíta aj do vlastného postupu
			menu_stlpec.add_child(_label(JZ.t("Kapitola sa započítala aj do tvojej hry – ďalšia je odomknutá."), 16, PE2))
	# hviezdy – postupne „vyskočia“
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 8)
	var pocet: int = hra.hviezdy()
	for i in 3:
		var hz := hviezda(i < pocet, 46)
		hz.pivot_offset = Vector2(23, 23)
		hz.scale = Vector2.ZERO
		hr.add_child(hz)
		var tw := create_tween()
		tw.tween_interval(0.25 + i * 0.22)
		tw.tween_property(hz, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if i < pocet:
			tw.tween_callback(func(): hra.zv.hraj("pip", -12.0, 1.0 + i * 0.15))
	var hl := _label(["", JZ.t("Hotovo, ale opatrne nabudúce."), JZ.t("Dobrá práca!"), JZ.t("Bez chyby a bez zásahu – ako majster!")][pocet], 16, MUT)
	hl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hr.add_child(hl)
	menu_stlpec.add_child(hr)
	# prečo hviezdička chýba – nech hráč vie, čo nabudúce urobiť inak
	var preco := ""
	if int(st["zasahy"]) > 0 and int(st["chyby"]) > 0:
		preco = JZ.t("Zásah prúdom aj chyba v zapojení stoja po hviezdičke.")
	elif int(st["zasahy"]) > 0:
		preco = JZ.t("Zásah prúdom stojí hviezdičku. Nabudúce najprv vypni istič a over skúšačkou.")
	elif int(st["chyby"]) > 0:
		preco = JZ.t("Chyba v zapojení stojí hviezdičku. Nabudúce si žily skontroluj, skôr než zapneš istič.")
	if preco != "":
		var pl := _label(preco, 15, MUT)
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu_stlpec.add_child(pl)
	var mriezka := GridContainer.new()
	mriezka.columns = 4
	mriezka.add_theme_constant_override("h_separation", 10)
	for x in [["%s m" % String.num(st["kabel"], 1).replace(".", "," if JZ.kod != "en" else "."), JZ.t("natiahnutého kábla")], ["%d/3" % hra.zivoty, JZ.t("zdravie")], [str(st["zasahy"]), _tvar(int(st["zasahy"]), JZ.t("zásah"), JZ.t("zásahy"), JZ.t("zásahov")) + JZ.t(" prúdom")], [str(st["chyby"]), _tvar(int(st["chyby"]), JZ.t("chyba"), JZ.t("chyby"), JZ.t("chýb")) + JZ.t(" v zapojení")]]:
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
	var med := Control.new()
	med.custom_minimum_size.y = 6
	menu_stlpec.add_child(med)
	var spolu: bool = hra.siet and hra.siet.zapnute()
	if not spolu:
		# dvere von do dediny: hráč si sám vyberie, do ktorého domu pôjde ďalej
		_mb(JZ.t("Vyjsť do dediny"), JZ.t("Lipovec · vyber si ďalšiu zákazku") if not posledna else JZ.t("Lipovec · celá dedina svieti"), func(): hra.ukaz_vychod(), true)
	if vedlajsia and not spolu:
		_mb("Menu", "", func(): ukaz_menu(hra.kapitoly))
		return
	# po vedľajšej úlohe vo dvojici sa pokračuje tam, kde hostiteľ v príbehu skončil
	var dalsia: int = hra.kap_i + 1 if not vedlajsia else int(hra.citaj_postup("odomknute", 0))
	if vedlajsia and dalsia >= hra.hlavnych() and (hra.siet.druhy < 2 or hra.siet.som_hostitel):
		posledna = true
	# kto hru vytvoril, môže namiesto ďalšej kapitoly vybrať aj nočnú poruchu
	var dom_p: int = hra.dom_dvojice() if spolu and (hra.siet.druhy < 2 or hra.siet.som_hostitel and hra.siet.druhy_porucha) else -1
	var porucha_b := func(hlavne: bool) -> void:
		if dom_p >= 0:
			_mb(JZ.t("Nočná porucha"), JZ.t(str(hra.kapitoly[dom_p]["short"])), func(): hra.spusti_poruchu_dvojica(), hlavne)
	if not posledna:
		if spolu and hra.siet.druhy >= 2 and not hra.siet.som_hostitel:
			menu_stlpec.add_child(_label(JZ.t("Ďalšiu kapitolu spúšťa ten, kto hru vytvoril – počkaj na neho."), 16, MUT))
		else:
			_mb(JZ.t("Ďalšia kapitola"), JZ.t(str(hra.kapitoly[dalsia]["short"])) if vedlajsia else "", func(): hra.spusti_spolocne(dalsia), spolu)
		porucha_b.call(false)
		_mb("Menu", "", func(): ukaz_menu(hra.kapitoly))
	else:
		porucha_b.call(true)
		_mb(JZ.t("Do menu"), "", func(): ukaz_menu(hra.kapitoly), spolu and dom_p < 0)


## Pauza počas hry.
func ukaz_pauzu() -> void:
	if hra._spustam or hra.hrac == null:
		return       # za tmou sa práve mení scéna, pauza by ostala visieť nad novou
	zavri_okna()
	if obr and obr.visible:
		obr.zavri()      # karta rozvádzača by pauzu prekryla
	hra.hrac.aktivny = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hra._zapis_stav()
	_vycisti_menu()
	menu.visible = true
	hud.visible = false
	_h2(JZ.t(str(hra.k.get("short", hra.k.get("name", "")))), "Pauza")
	_mb(JZ.t("Pokračovať"), "", func(): pokracuj(), true).set_meta("spat", true)
	if hra.v_dedine:
		_mb(JZ.t("Mapa"), "", func():
			pokracuj()
			prepni_mapu())
	_mb(JZ.t("Fotiť"), "" if hra.siet.spolu() else JZ.t("Zastav svet a poleť okolo s fotoaparátom"), func():
		pokracuj()
		hra.fotak.zapni())
	_mb("Nastavenia", "", func(): ukaz_nastavenia(true))
	_mb(JZ.t("Ako hrať"), "", func(): ukaz_pomoc(func(): ukaz_pauzu()))
	if not hra.v_dedine:
		if not hra.siet.zapnute() and not hra.siet.obnovuje_sa() and int(hra.citaj_postup("odomknute", 0)) > 0:
			if hra.hotovo:
				_mb(JZ.t("Vyjsť do dediny"), "", func():
					menu.visible = false
					hra.spusti_dedinu(hra.kap_i))
			else:
				_mb(JZ.t("Odísť do dediny"), JZ.t("Rozrobená práca na teba počká"), func(): hra.odist_do_dediny())
		var naozaj := [false]
		var re: Array = [null]
		re[0] = _mb(JZ.t("Reštartovať kapitolu") if hra.porucha.is_empty() else JZ.t("Začať poruchu odznova"), "" if hra.hotovo else JZ.t("Rozrobená práca sa stratí"), func():
			if not naozaj[0] and not hra.hotovo:
				# jeden neopatrný klik nesmie zahodiť pol hodiny práce
				naozaj[0] = true
				var napis: Label = re[0].find_children("*", "Label", true, false)[0]
				napis.text = JZ.t("Naozaj začať odznova?")
				napis.add_theme_color_override("font_color", PE2)
				return
			menu.visible = false
			if not await hra.odznova():
				pokracuj())
	_mb(JZ.t("Hlavné menu"), "", func():
		if hra.siet.zapnute() or hra.siet.obnovuje_sa():      # (aj keď sa po výpadku ešte len pripája: inak by ho kamarátova hra o chvíľu vytiahla z menu)
			hra.siet.odpoj()
		ukaz_menu(hra.kapitoly))
	_mb(JZ.t("Ukončiť hru"), "", func():
		hra._zapis_stav()
		get_tree().quit())


func pokracuj() -> void:
	menu.visible = false
	hud.visible = true
	hra.hrac.aktivny = true
	hra.zachyt_mys()


## Nastavenia: hlasitosť, citlivosť myši, celá obrazovka, kvalita grafiky.
signal jazyk_zvoleny


## Riadok tlačidiel s jazykmi (každý vo vlastnom jazyku); po kliknutí sa hra hneď prepne.
func _jazyky(potom: Callable) -> GridContainer:
	var f := GridContainer.new()
	f.columns = 3
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	for j in JZ.JAZYKY:
		var b := Button.new()
		b.text = j[1]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(160, 46)
		b.add_theme_font_size_override("font_size", 19)
		for stav in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			var on: bool = JZ.kod == j[0]
			sb.bg_color = Color.hex(0x3d7cf0ff) if on else (Color(1, 1, 1, 0.14) if stav == "hover" else Color(1, 1, 1, 0.07))
			sb.border_color = Color(1, 1, 1, 0.1)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(10)
			b.add_theme_stylebox_override(stav, sb)
		var kod: String = j[0]
		b.pressed.connect(func():
			if hra.zv:
				hra.zv.hraj("cvak", -16.0, 1.3)
			hra.zmen_jazyk(kod)
			potom.call())
		f.add_child(b)
	return f


## Prvé spustenie: výber jazyka (predvolený je jazyk systému).
func ukaz_vyber_jazyka() -> void:
	menu.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_vycisti_menu()
	var h := _label("Elektrikár", 64)
	h.add_theme_font_override("font", NADPIS)
	h.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	menu_stlpec.add_child(h)
	var p := _label(JZ.t("Vyber si jazyk · Choose your language"), 18, MUT)
	p.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	menu_stlpec.add_child(p)
	menu_stlpec.add_child(_jazyky(func(): ukaz_vyber_jazyka()))
	var med := Control.new()
	med.custom_minimum_size.y = 8
	menu_stlpec.add_child(med)
	_mb("Pokračovať", JZ.nazov(JZ.kod), func(): jazyk_zvoleny.emit(), true)
	menu_stlpec.add_child(_label("Jazyk zmeníš kedykoľvek v Nastaveniach.", 14, MUT))


func ukaz_nastavenia(z_pauzy := false) -> void:
	menu.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_vycisti_menu()
	var N: Dictionary = hra.nastavenia
	var siroka := _siroka(JZ.t("Nastavenia"), 1420.0)
	var tri := HBoxContainer.new()
	tri.add_theme_constant_override("separation", 44)
	siroka.add_child(tri)
	var stlpec := func(nadpis: String) -> VBoxContainer:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_stretch_ratio = 1.0
		v.custom_minimum_size.x = 400
		v.add_theme_constant_override("separation", 8)
		var l := _label(nadpis, 22, PE2)
		l.add_theme_font_override("font", NADPIS)
		v.add_child(l)
		tri.add_child(v)
		return v
	# posuvník s hodnotou vpravo; kolieskom sa nemení, aby sa pri posúvaní stránky nič neprestavilo
	var posuvnik := func(kam: VBoxContainer, nazov: String, kluc: String, od: float, do_: float, krok: float, ako: Callable) -> HSlider:
		var riadok := HBoxContainer.new()
		var n := _label(nazov, 17, Color(1, 1, 1, 0.8))
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		riadok.add_child(n)
		var h := _label(ako.call(float(N[kluc])), 17, INK)
		riadok.add_child(h)
		kam.add_child(riadok)
		var sl := HSlider.new()
		sl.name = "Posuvnik_" + kluc
		sl.min_value = od
		sl.max_value = do_
		sl.step = krok
		sl.value = N[kluc]
		sl.scrollable = false
		sl.focus_mode = Control.FOCUS_NONE
		sl.custom_minimum_size = Vector2(300, 28)
		sl.value_changed.connect(func(v):
			N[kluc] = v
			h.text = ako.call(v)
			hra.pouzi_nastavenia(false)
			hra.uloz_nastavenia_neskor())
		kam.add_child(sl)
		return sl
	var prepinac := func(kam: VBoxContainer, nazov: String, kluc: String, predvolene: bool, vsetko := false) -> CheckButton:
		var cb := CheckButton.new()
		cb.name = "Prepinac_" + kluc
		cb.text = nazov
		cb.focus_mode = Control.FOCUS_NONE
		cb.button_pressed = bool(N.get(kluc, predvolene))
		cb.custom_minimum_size.y = 42
		cb.add_theme_font_size_override("font_size", 18)
		cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cb.toggled.connect(func(v):
			N[kluc] = v
			if hra.zv:
				hra.zv.hraj("cvak", -16.0, 1.3)
			hra.pouzi_nastavenia(vsetko)
			hra.uloz_nastavenia_neskor())
		kam.add_child(cb)
		return cb
	# rad tlačidiel, z ktorých svieti to zvolené
	var vyber := func(kam: VBoxContainer, nazov: String, moznosti: Array, zvolene: Callable, nastav: Callable):
		kam.add_child(_label(nazov, 17, Color(1, 1, 1, 0.8)))
		var rad := HBoxContainer.new()
		rad.add_theme_constant_override("separation", 6)
		var tl: Array = []
		for m in moznosti:
			var q := Button.new()
			q.text = m[0]
			q.toggle_mode = true
			q.focus_mode = Control.FOCUS_NONE
			q.button_pressed = zvolene.call(m[1])
			q.custom_minimum_size = Vector2(0, 38)
			q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			q.pressed.connect(func():
				nastav.call(m[1])
				for x in tl:
					x[0].set_pressed_no_signal(zvolene.call(x[1]))
				hra.pouzi_nastavenia()
				hra.uloz_nastavenia_neskor())
			tl.append([q, m[1]])
			rad.add_child(q)
		kam.add_child(rad)
	var medzera := func(kam: VBoxContainer):
		var m := Control.new()
		m.custom_minimum_size.y = 6
		kam.add_child(m)
	var perc := func(x: float) -> String: return "%d %%" % roundi(x)

	# jazyk hry – hneď navrchu, aby ho našiel aj ten, kto slovensky nerozumie
	var a: VBoxContainer = stlpec.call(JZ.t("Jazyk a zvuk") if JZ.kod == "en" else JZ.t("Jazyk a zvuk") + "  ·  Language")
	a.add_child(_jazyky(func(): ukaz_nastavenia(z_pauzy)))
	medzera.call(a)
	posuvnik.call(a, JZ.t("Hlasitosť"), "hlasitost", 0, 100, 1, perc)
	posuvnik.call(a, JZ.t("Hudba v pozadí"), "hudba", 0, 100, 1, perc)
	posuvnik.call(a, JZ.t("Zvuky prostredia (dážď, vietor)"), "prostredie", 0, 100, 1, perc)

	var M = preload("res://skripty/miestnost.gd")
	var b: VBoxContainer = stlpec.call(JZ.t("Obraz"))
	vyber.call(b, JZ.t("Grafika:  ").strip_edges().trim_suffix(":"), [[JZ.t("Nízka"), 0], [JZ.t("Stredná"), 1], [JZ.t("Vysoká"), 2], ["Ultra", 3]],
		func(q): return int(N["kvalita"]) == q, func(q): N["kvalita"] = q)
	vyber.call(b, JZ.t("Rozlíšenie:  ").strip_edges().trim_suffix(":"), [1.0, 0.85, 0.7, 0.55].map(func(m): return [perc.call(m * 100.0), m]),
		func(m): return absf(float(N.get("mierka3d", 1.0)) - m) < 0.01, func(m): N["mierka3d"] = m)
	prepinac.call(b, JZ.t("Automaticky znížiť rozlíšenie, keď hra nestíha"), "auto_mierka", true, true)
	var pozn_g := _label(JZ.t("Keď hra seká, zníž najprv rozlíšenie (obraz sa doostrí), potom grafiku. Zmena platí hneď; dážď na oknách a prach vo vzduchu sa pridajú alebo uberú až v ďalšej kapitole."), 14, Color(1, 1, 1, 0.6))
	pozn_g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_child(pozn_g)
	medzera.call(b)
	posuvnik.call(b, JZ.t("Jas obrazu"), "jas", 0.6, 1.8, 0.05, func(x: float): return perc.call(x * 100.0)).value_changed.connect(func(j): titul.jas(j))      # hneď aj na obraze za menu
	posuvnik.call(b, JZ.t("Zorný uhol"), "fov", 50, 80, 1, func(x: float): return "%d°" % roundi(x))
	var cela: CheckButton = prepinac.call(b, JZ.t("Celá obrazovka"), "cela", true, true)
	cela.tooltip_text = "F11"
	prepinac.call(b, JZ.t("Ukazovať snímky za sekundu"), "fps", false)

	var c: VBoxContainer = stlpec.call(JZ.t("Ovládanie"))
	posuvnik.call(c, JZ.t("Citlivosť myši"), "citlivost", 0.2, 3.0, 0.05, func(x: float): return perc.call(x * 100.0))
	prepinac.call(c, JZ.t("Rozhliadanie pohybom myši"), "mys_pohlad", true)
	prepinac.call(c, JZ.t("Obrátená os pohľadu"), "obratena", false)
	if Klavesy.ovladac or not Input.get_connected_joypads().is_empty():
		posuvnik.call(c, JZ.t("Citlivosť ovládača"), "citlivost_ovl", 0.3, 2.5, 0.05, func(x: float): return perc.call(x * 100.0))
		prepinac.call(c, JZ.t("Vibrácie ovládača"), "vibracie", true)
	prepinac.call(c, JZ.t("Pohupovanie pri chôdzi"), "pohupovanie", true)
	prepinac.call(c, JZ.t("Pomoc pre nových hráčov"), "prve_kroky", true)
	medzera.call(c)
	var kl := _mb(JZ.t("Ovládanie klávesnicou"), JZ.t("Nastav si vlastné klávesy"), func(): ukaz_klavesy(z_pauzy))
	kl.reparent(c)
	var ud: Array = [null]
	ud[0] = _mb(JZ.t("Skopírovať údaje o hre"), JZ.t("Grafická karta a plynulosť. Pošli ich autorovi, keď hra seká."), func():
		DisplayServer.clipboard_set(hra.vykon.udaje())
		(ud[0].find_children("*", "Label", true, false)[0] as Label).text = JZ.t("Údaje sú skopírované"))
	ud[0].reparent(c)
	ud[0].custom_minimum_size.y = 82
	_spat_siroka(siroka, func():
		hra.uloz_nastavenia()
		if z_pauzy:
			ukaz_pauzu()
		else:
			ukaz_menu(hra.kapitoly))


var _online_obnov: Callable


func ukaz_online(kapitoly: Array) -> void:
	var S = hra.siet
	_vycisti_menu()
	titul.rezim("stlpec")
	_h2(JZ.t("Hra s kamarátom"), JZ.t("Čakáreň"))
	var stav := _label("", 18, ZLTA)
	stav.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_stlpec.add_child(stav)
	# kód sa posiela kamarátovi správou – netreba ho opisovať
	var kopia := Button.new()
	kopia.name = "SkopirovatKod"
	kopia.custom_minimum_size = Vector2(285, 38)
	kopia.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	kopia.pressed.connect(func():
		DisplayServer.clipboard_set(S.kod)
		kopia.text = JZ.t("Kód je skopírovaný"))
	menu_stlpec.add_child(kopia)
	# z hlavného menu sa spojenie inak zrušiť nedá (z domu a z dediny áno: pauza → Hlavné menu)
	var odid := Button.new()
	odid.name = "OdpojitSa"
	odid.text = JZ.t("Odpojiť sa")
	odid.custom_minimum_size = Vector2(285, 38)
	odid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	odid.pressed.connect(func(): S.odpoj())
	menu_stlpec.add_child(odid)
	var domy: Array = []      # [tlačidlo, kapitola, porucha] – svieti to, na čo hostiteľ čaká s kamarátom
	var obnov_stav := func():
		if not is_instance_valid(stav):
			return
		for x in domy:
			x[0].set_pressed_no_signal(S.kod != "" and S.som_hostitel and int(S.get_meta("kapitola", -1)) == x[1] and S.nocna == x[2])
		kopia.text = JZ.t("Skopírovať kód")
		kopia.visible = S.kod != "" and S.som_hostitel and S.pripojene and S.druhy < 2
		odid.visible = S.pripojene and S.druhy >= 2
		if S.kod == "":
			stav.text = JZ.t("Založ hru a pošli kamarátovi kód, alebo sa pripoj do jeho hry.")
		elif not S.pripojene:
			stav.text = JZ.t("Pripájam sa k hre %s…") % S.kod
		elif S.druhy < 2 and not S.som_hostitel:
			stav.text = JZ.t("V hre s kódom %s zatiaľ nikto nie je. Skontroluj kód alebo počkaj na kamaráta.") % S.kod
		elif S.druhy < 2:
			stav.text = JZ.t("Kód hry: %s – čakám na kamaráta. Hra je aj v zozname nižšie.") % S.kod
		else:
			stav.text = JZ.t("Spojené s %s %s (kód %s).") % [JZ.t("hráčkou") if S.zena_druheho else JZ.t("hráčom"), S.meno_druheho, S.kod]
	# len jeden sledovač: starý (s už zmazaným nápisom) odpojiť
	if _online_obnov.is_valid() and S.zmena.is_connected(_online_obnov):
		S.zmena.disconnect(_online_obnov)
	_online_obnov = obnov_stav
	S.zmena.connect(obnov_stav)
	stav.tree_exiting.connect(func():
		if S.zmena.is_connected(obnov_stav):
			S.zmena.disconnect(obnov_stav))
	obnov_stav.call()
	var odomk: int = hra.citaj_postup("odomknute", 0)
	menu_stlpec.add_child(_label(JZ.t("Založiť hru – vyber kapitolu (len odomknuté):"), 16, Color(1, 1, 1, 0.65)))
	var mriezka := GridContainer.new()
	mriezka.columns = 2
	menu_stlpec.add_child(mriezka)
	for i in kapitoly.size():
		if not hra.odomknuta(i, odomk):
			continue
		var b := Button.new()
		b.text = JZ.t("%d · %s") % [i + 1, JZ.t(kapitoly[i]["short"])] if not hra.je_vedlajsia(i) else "• " + JZ.t(kapitoly[i]["short"])
		b.custom_minimum_size = Vector2(285, 38)
		b.toggle_mode = true
		b.pressed.connect(func():
			if S.druhy >= 2 and S.zapnute():
				hra.vstup(i)      # sme spolu: kamarát ide so mnou (hosť sa dozvie, že vyberá ten druhý)
			elif S.som_hostitel and (S.pripojene or S.obnovuje_sa() and S._bol_spojeny):
				S.nastav_hru(i, false)      # iná kapitola, ten istý kód: kamarát ho už možno má
			else:
				S.odpoj()
				S.zaloz(i)
			obnov_stav.call())
		mriezka.add_child(b)
		domy.append([b, i, false])
	var dom_p: int = hra.dom_dvojice()
	if dom_p >= 0:
		menu_stlpec.add_child(_label(JZ.t("Alebo spolu nájdite, čo Fero doladil:"), 16, Color(1, 1, 1, 0.65)))
		var bp := Button.new()
		bp.name = "PoruchaDvojica"
		bp.text = "%s · %s" % [JZ.t("Nočná porucha"), JZ.t(kapitoly[dom_p]["short"])]
		bp.custom_minimum_size = Vector2(574, 38)
		bp.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		bp.toggle_mode = true
		bp.pressed.connect(func():
			if S.druhy >= 2 and S.zapnute():
				hra.spusti_poruchu_dvojica()
			elif S.som_hostitel and (S.pripojene or S.obnovuje_sa() and S._bol_spojeny):
				S.nastav_hru(dom_p, true)
			else:
				S.odpoj()
				S.zaloz(dom_p, "", true)
			obnov_stav.call())
		menu_stlpec.add_child(bp)
		domy.append([bp, dom_p, true])
	else:
		menu_stlpec.add_child(_label(JZ.t("Nočné poruchy sa vo dvojici odomknú po %d. kapitole.") % hra.POR.OD_KAPITOLY, 14, Color(1, 1, 1, 0.45)))
	menu_stlpec.add_child(_label(JZ.t("Pripojiť sa kódom:"), 16, Color(1, 1, 1, 0.65)))
	var riadok := HBoxContainer.new()
	var kod := LineEdit.new()
	kod.placeholder_text = JZ.t("napr. K7Q2M")
	kod.max_length = 8
	kod.custom_minimum_size = Vector2(200, 42)
	_menu_pola(kod)
	riadok.add_child(kod)
	var pb := Button.new()
	pb.text = JZ.t("Pripojiť")
	pb.custom_minimum_size = Vector2(140, 42)
	pb.pressed.connect(func():
		var kd := kod.text.replace(" ", "").strip_edges()
		if kd.length() >= 4:
			S.odpoj()
			S.pripoj(kd)
			obnov_stav.call()
		else:
			stav.text = JZ.t("Kód hry má päť znakov, napríklad K7Q2M. Pošle ti ho kamarát, ktorý hru založil."))
	kod.text_submitted.connect(func(_x): pb.pressed.emit())
	riadok.add_child(pb)
	menu_stlpec.add_child(riadok)
	menu_stlpec.add_child(_label(JZ.t("Otvorené hry:"), 16, Color(1, 1, 1, 0.65)))
	var zoz := VBoxContainer.new()
	menu_stlpec.add_child(zoz)
	var kam: WeakRef = weakref(zoz)      # odpoveď zo servera môže prísť, až keď hráč z čakárne odíde
	var nacitaj := func():
		for c in zoz.get_children():
			c.queue_free()
		zoz.add_child(_label("…", 15, Color(1, 1, 1, 0.5)))      # kým príde odpoveď, nech vidno, že sa zoznam načítava
		var od := Time.get_ticks_msec()
		S.zoznam(func(hry: Array):
			var dosiel: bool = S.zoznam_dosiel
			if Time.get_ticks_msec() - od < 400:
				await get_tree().create_timer(0.4).timeout      # bez internetu príde odpoveď hneď a stlačenie by nebolo vidno
			var zoz2 = kam.get_ref()
			if zoz2 == null:
				return
			for c in zoz2.get_children():
				c.queue_free()
			if not dosiel:
				zoz2.add_child(_label(JZ.t("Server pre hru s kamarátom neodpovedá. Skontroluj internet a skús to znova."), 15, ZLTA))
			elif hry.is_empty():
				zoz2.add_child(_label(JZ.t("Zatiaľ žiadne."), 15, Color(1, 1, 1, 0.5)))
			for x in hry:
				if x["code"] == S.kod:
					continue
				var b := Button.new()
				b.text = JZ.t("%s · %s") % [x["name"], str(x["chn"]).trim_prefix(S.ZNACKA)]
				b.custom_minimum_size.y = 38
				b.pressed.connect(func():
					S.odpoj()
					S.pripoj(x["code"])
					obnov_stav.call())
				zoz2.add_child(b))
	nacitaj.call()
	var dole := HBoxContainer.new()
	var ob := Button.new()
	ob.text = JZ.t("Obnoviť zoznam")
	ob.custom_minimum_size = Vector2(200, 40)
	ob.pressed.connect(nacitaj)
	dole.add_child(ob)
	var sp := Button.new()
	sp.text = JZ.t("Späť")
	sp.set_meta("spat", true)
	sp.custom_minimum_size = Vector2(140, 40)
	sp.pressed.connect(func():
		if S.druhy < 2:
			S.odpoj()
		ukaz_menu(kapitoly))
	dole.add_child(sp)
	menu_stlpec.add_child(dole)


## Ponuka po pravom kliknutí do textového poľa: v jazyku hry a len to, čo hráč potrebuje.
static func _menu_pola(pole: LineEdit) -> void:
	var pm := pole.get_menu()
	var nazvy := {LineEdit.MENU_CUT: JZ.t("Vystrihnúť"), LineEdit.MENU_COPY: JZ.t("Kopírovať"), LineEdit.MENU_PASTE: JZ.t("Vložiť"), LineEdit.MENU_SELECT_ALL: JZ.t("Vybrať všetko")}
	for i in range(pm.item_count - 1, -1, -1):
		if nazvy.has(pm.get_item_id(i)) and not pm.is_item_separator(i):
			pm.set_item_text(i, nazvy[pm.get_item_id(i)])
		else:
			pm.remove_item(i)


## Avatar postavy z pôvodnej hry (žena s vlasmi, muž) – SVG.
static func avatar(zena: bool, vel: int) -> TextureRect:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 80 80" width="80" height="80"><circle cx="40" cy="40" r="38" fill="#2a2e35"/>'
	if zena:
		svg += '<path d="M52 40c10 6 10 20 4 28-2-8-6-14-10-18z" fill="#5a3522"/>'
	svg += '<rect x="24" y="56" width="32" height="24" rx="10" fill="#2e5aa8"/><rect x="24" y="64" width="32" height="4" fill="#dfe3e6"/><circle cx="40" cy="42" r="15" fill="#e2b596"/><circle cx="34" cy="42" r="2" fill="#1d1f22"/><circle cx="46" cy="42" r="2" fill="#1d1f22"/><path d="M35 50q5 3 10 0" stroke="#9a5a4a" stroke-width="2" fill="none"/><path d="M22 36a18 18 0 0 1 36 0z" fill="#f1d220"/><rect x="19" y="34" width="42" height="5" rx="2" fill="#f1d220"/><circle cx="40" cy="27" r="4" fill="#fff1cc"/></svg>'
	var img := Image.new()
	img.load_svg_from_string(svg, vel / 80.0 * 2.0)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(vel, vel)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


const PST := preload("res://skripty/postava.gd")
const PRI := preload("res://skripty/pristroje.gd")
var _tvorba: Control = null
var _tv_tocna: Node3D = null
var _tv_postava: Node3D = null
var _tv_tahanie := false
var _tv_kam: Camera3D = null
const TV_CELOM := PI + 0.22      # natočenie postavy čelom ku kamere
var _tv_sama := true           # postava sa jemne pootáča sama, kým ju hráč nechytí
var _tv_cas := 0.0
var _tv_detail := false        # záložky Tvár a Vlasy: kamera pri hlave, postava sa netočí
var _tv_ciel_y := NAN          # natočenie, ku ktorému sa postava plynulo otočí
var _tv_zalozka := 0
var _tv_v: Dictionary = {}       # upravovaný vzhľad (pre testy a záložky)
var _tv_hd: Dictionary = {}
var _tv_prestav := Callable()
var _tv_kamera := Callable()


func _zavri_tvorbu() -> void:
	if _tvorba and is_instance_valid(_tvorba):
		_tvorba.queue_free()
	_tvorba = null
	_tv_tocna = null
	_tv_postava = null
	_tv_kam = null
	_tv_detail = false
	_tv_ciel_y = NAN
	var sc = menu.find_child("Posun", true, false) if menu else null
	if sc:
		sc.visible = true


const Zdroje := preload("res://skripty/zdroje.gd")
const TV_DIELNA := ["T:materialy/old_wooden_floor_02_diff.jpg|s", "T:materialy/old_wooden_floor_02_nor.jpg|l", "T:materialy/old_wooden_floor_02_arm.jpg|l",
	"T:materialy/painted_plaster_wall_diff.jpg|s", "T:materialy/painted_plaster_wall_nor.jpg|l", "T:materialy/painted_plaster_wall_arm.jpg|l",
	"T:materialy/metal_009_nor.jpg|l", "T:materialy/plast_010_nor.jpg|l", "T:materialy/oak_veneer_01_diff.jpg|s", "T:materialy/oak_veneer_01_nor.jpg|l",
	"T:materialy/oak_veneer_01_arm.jpg|l"]
var _tv_caka := false      # postava sa ešte načítava, dovtedy sa nedá na nič kliknúť


## Čo z balíka potrebuje úprava postavy.
func zdroje_hrdinu() -> Array:
	return TV_DIELNA + preload("res://skripty/mh_postava.gd").zdroje_hraca(PST.vzhlad(hra.hrdina))


## Úprava postavy (ako vo Farming Simulatori): vľavo otáčajúci sa 3D náhľad, vpravo pohlavie,
## pleť, účes, farba vlasov, brada, okuliare, farba montérok a prilby a meno.
## Kým nie je z balíka načítaná postava a dielňa za ňou, ukáže sa načítacia obrazovka (predtým okno prvý raz niekoľko sekúnd stálo).
func ukaz_hrdinu(kapitoly: Array, uprava := false) -> void:
	if _tv_caka:
		return
	var skuska: Node3D = null
	var treba := zdroje_hrdinu()
	if Zdroje._odklada() and not Zdroje.pripravene(treba):
		_tv_caka = true
		await hra._nacitaj_za_tmou(treba, JZ.t("Upraviť postavu"))
		# dielňa a postava sa raz postavia bokom, každá v inej snímke: karta si pri nich pripraví povrchy a samotná úprava je hneď
		skuska = Node3D.new()
		skuska.visible = false
		hra.add_child(skuska)
		await get_tree().process_frame
		_tv_dielna(skuska)
		await get_tree().process_frame
		skuska.add_child(PST.postav_hraca(PST.vzhlad(hra.hrdina)))
		await get_tree().process_frame
		_tv_caka = false
		nacitavam("")
		rozjasni(0.3)
	_vycisti_menu()
	titul.rezim("panel")
	var sc: Control = menu.find_child("Posun", true, false)
	if sc:
		sc.visible = false
	var hd: Dictionary = {"zena": bool(hra.hrdina.get("zena", true)), "meno": str(hra.hrdina.get("meno", "Ela"))}
	var v: Dictionary = PST.vzhlad(hra.hrdina)
	_tvorba = Control.new()
	_tvorba.name = "TvorbaPostavy"
	_tvorba.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(_tvorba)
	var stred := CenterContainer.new()
	stred.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tvorba.add_child(stred)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 26)
	stred.add_child(hb)
	var vyska: float = clamp(menu.size.y - 90.0, 420.0, 640.0)
	# --- 3D náhľad ---
	var lavy := VBoxContainer.new()
	lavy.add_theme_constant_override("separation", 6)
	hb.add_child(lavy)
	var karta := PanelContainer.new()
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(0.05, 0.055, 0.065)
	ks.set_corner_radius_all(16)
	karta.add_theme_stylebox_override("panel", ks)
	karta.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	lavy.add_child(karta)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(round(vyska * 0.68), vyska - 30.0)
	karta.add_child(svc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	svc.add_child(sv)
	var ram := Panel.new()
	var rs := StyleBoxFlat.new()
	rs.draw_center = false
	rs.border_color = Color(1, 1, 1, 0.2)
	rs.set_border_width_all(1)
	rs.set_corner_radius_all(16)
	ram.add_theme_stylebox_override("panel", rs)
	ram.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karta.add_child(ram)
	var svet := Node3D.new()
	sv.add_child(svet)
	var kam := Camera3D.new()
	kam.fov = 30.0
	kam.position = Vector3(0, 0.97, 3.8)
	kam.rotation.x = -0.012
	# pozadie za postavou je mierne rozostrené, pri detaile tváre viac
	var ka := CameraAttributesPractical.new()
	ka.dof_blur_far_enabled = not preload("res://skripty/miestnost.gd").opengl
	ka.dof_blur_far_distance = 4.2
	ka.dof_blur_far_transition = 1.6
	ka.dof_blur_amount = 0.05
	kam.attributes = ka
	svet.add_child(kam)
	_tv_kam = kam
	_tv_dielna(svet)
	_tv_tocna = Node3D.new()
	_tv_tocna.rotation.y = TV_CELOM   # postava hľadí -Z: otoč ju tvárou ku kamere
	_tv_cas = 0.0
	_tv_sama = true
	svet.add_child(_tv_tocna)
	svc.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_tv_tahanie = e.pressed
			_tv_sama = false         # hráč si ju otočil sám – tak ju nechaj
			_tv_ciel_y = NAN
		elif e is InputEventMouseMotion and _tv_tahanie and _tv_tocna:
			_tv_tocna.rotation.y += e.relative.x * 0.012)
	var tip := _label(JZ.t("Ťahaj myšou – otočíš postavu"), 14, MUT)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lavy.add_child(tip)
	# --- možnosti ---
	var pstl := VBoxContainer.new()
	pstl.add_theme_constant_override("separation", 10)
	var podklad := PanelContainer.new()
	var pks := StyleBoxFlat.new()
	pks.bg_color = Color(0.045, 0.05, 0.062, 0.78)
	pks.set_corner_radius_all(16)
	pks.content_margin_left = 22
	pks.content_margin_right = 22
	pks.content_margin_top = 14
	pks.content_margin_bottom = 16
	podklad.add_theme_stylebox_override("panel", pks)
	podklad.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	podklad.add_child(pstl)
	hb.add_child(podklad)
	var posun := ScrollContainer.new()
	posun.custom_minimum_size = Vector2(500, vyska - 118.0)
	posun.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pstl.add_child(posun)
	var dole := HBoxContainer.new()
	dole.add_theme_constant_override("separation", 8)
	pstl.add_child(dole)
	var pravy := VBoxContainer.new()
	pravy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pravy.add_theme_constant_override("separation", 6)
	posun.add_child(pravy)
	var styl := func(b: Button, on: bool, farba):
		for stav in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			if farba != null:
				sb.bg_color = farba
				sb.border_color = Color.WHITE if on else Color(1, 1, 1, 0.22 if stav != "hover" else 0.6)
				sb.set_border_width_all(3 if on else 1)
				sb.set_corner_radius_all(18)
			else:
				sb.bg_color = Color.hex(0x3d7cf0ff) if on else (Color(1, 1, 1, 0.14) if stav == "hover" else Color(1, 1, 1, 0.07))
				sb.border_color = Color(1, 1, 1, 0.1)
				sb.set_border_width_all(1)
				sb.set_corner_radius_all(10)
				sb.content_margin_left = 12
				sb.content_margin_right = 12
			b.add_theme_stylebox_override(stav, sb)
	var prestav := [Callable()]
	var riadok := func(nadpis: String) -> HFlowContainer:
		pravy.add_child(_label(nadpis, 15, MUT))
		var f := HFlowContainer.new()
		f.add_theme_constant_override("h_separation", 8)
		f.add_theme_constant_override("v_separation", 8)
		pravy.add_child(f)
		return f
	var text_volby := func(f: HFlowContainer, mena: Array, zvolene: int, nastav: Callable):
		for i in mena.size():
			var b := Button.new()
			b.text = mena[i]
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size.y = 40
			b.add_theme_font_size_override("font_size", 17)
			styl.call(b, i == zvolene, null)
			b.pressed.connect(func():
				nastav.call(i)
				if hra.zv:
					hra.zv.hraj("cvak", -16.0, 1.3)
				prestav[0].call())
			f.add_child(b)
	var farby := func(f: HFlowContainer, zoznam: Array, zvolene: int, nastav: Callable):
		for i in zoznam.size():
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(38, 38)
			styl.call(b, i == zvolene, Color.hex((int(zoznam[i]) << 8) | 0xff))
			b.pressed.connect(func():
				nastav.call(i)
				if hra.zv:
					hra.zv.hraj("cvak", -16.0, 1.3)
				prestav[0].call())
			f.add_child(b)
	var meno := LineEdit.new()
	meno.text = hd["meno"]
	meno.max_length = 14
	meno.custom_minimum_size.y = 46
	_menu_pola(meno)
	meno.add_theme_font_size_override("font_size", 20)
	var ms := StyleBoxFlat.new()
	ms.bg_color = Color(1, 1, 1, 0.07)
	ms.border_color = Color(1, 1, 1, 0.14)
	ms.set_border_width_all(1)
	ms.set_corner_radius_all(12)
	ms.content_margin_left = 14
	meno.add_theme_stylebox_override("normal", ms)
	var mf := ms.duplicate()
	mf.border_color = Color.hex(0x3d7cf0ff)
	meno.add_theme_stylebox_override("focus", mf)
	meno.text_changed.connect(func(t: String): hd["meno"] = t)
	var uloz := func():
		var m := meno.text.strip_edges()
		hd["meno"] = m if m != "" else ("Ela" if hd["zena"] else "Erik")
		var vz := v.duplicate()
		vz.erase("zena")
		hra.hrdina = {"zena": hd["zena"], "meno": hd["meno"], "vzhlad": vz}
		hra.zapis_postup("hrdina", hra.hrdina)
		if hra.hrac and hra.hrac.has_method("prestav_ruky"):
			hra.hrac.prestav_ruky()
	# kamera náhľadu: celá postava, alebo detail hlavy (záložky Tvár a Vlasy)
	var kamera_k := func(detail: bool, hned := false):
		if _tv_kam == null or not is_instance_valid(_tv_kam):
			return
		var hy: float = PST.stred_hlavy_hraca(hd["zena"], int(v.get("vyska", 1)))
		var pos := Vector3(0, hy + 0.01, 1.2) if detail else Vector3(0, 0.97, 3.8)
		var fov := 24.0 if detail else 30.5
		if detail != _tv_detail:
			_tv_ciel_y = PI + 0.3 if detail else TV_CELOM
			_tv_sama = true
			_tv_cas = 0.0
		_tv_detail = detail
		if hned:
			_tv_kam.position = pos
			_tv_kam.fov = fov
			return
		var tw := _tv_kam.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_tv_kam, "position", pos, 0.55)
		tw.tween_property(_tv_kam, "fov", fov, 0.55)
	prestav[0] = func():
		if not is_instance_valid(_tv_tocna):
			return       # v tej istej chvíli už odišiel z obrazovky postavy
		for c in pravy.get_children():
			if c != meno:
				pravy.remove_child(c)
				c.queue_free()
			else:
				pravy.remove_child(c)
		v["zena"] = hd["zena"]
		if _tv_postava and is_instance_valid(_tv_postava):
			_tv_postava.queue_free()
		# v záložke Vlasy je postava bez prilby, inak by účes nebolo vidno
		var vn := v.duplicate()
		if _tv_zalozka == 2:
			vn["pokryvka"] = 3
		_tv_postava = PST.postav_hraca(vn)
		_tv_tocna.add_child(_tv_postava)
		var h := _label(JZ.t("Úprava postavy") if uprava else JZ.t("Kto pôjde do Lipovca?"), 34)
		h.add_theme_font_override("font", NADPIS)
		pravy.add_child(h)
		pravy.add_child(_label(JZ.t("Meno postavy"), 15, MUT))
		pravy.add_child(meno)
		# záložky: Telo, Tvár, Vlasy, Oblečenie
		var zal := HBoxContainer.new()
		zal.add_theme_constant_override("separation", 6)
		pravy.add_child(zal)
		for zi in 4:
			var zb := Button.new()
			zb.text = ["Telo", "Tvár", "Vlasy", "Oblečenie"][zi]
			zb.focus_mode = Control.FOCUS_NONE
			zb.custom_minimum_size.y = 44
			zb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			zb.add_theme_font_size_override("font_size", 18)
			styl.call(zb, zi == _tv_zalozka, null)
			zb.pressed.connect(func():
				if _tv_zalozka == zi:
					return
				_tv_zalozka = zi
				if hra.zv:
					hra.zv.hraj("cvak", -16.0, 1.1)
				kamera_k.call(zi == 1 or zi == 2)
				prestav[0].call())
			zal.add_child(zb)
		var oddel := HSeparator.new()
		oddel.add_theme_constant_override("separation", 6)
		pravy.add_child(oddel)
		match _tv_zalozka:
			0:
				text_volby.call(riadok.call("Pohlavie"), [JZ.t("Žena"), JZ.t("Muž")], 0 if hd["zena"] else 1, func(i):
					hd["zena"] = i == 0
					if str(hd["meno"]).strip_edges() in ["Ela", "Erik", ""]:
						hd["meno"] = "Ela" if hd["zena"] else "Erik"
						meno.text = hd["meno"]
					if hd["zena"]:
						v["brada"] = 0)
				text_volby.call(riadok.call("Výška"), PST.VYSKY, int(v["vyska"]), func(i): v["vyska"] = i)
				text_volby.call(riadok.call("Stavba tela"), PST.STAVBY, int(v["stavba"]), func(i): v["stavba"] = i)
				farby.call(riadok.call("Pleť"), PST.PLET, int(v["plet"]), func(i): v["plet"] = i)
			1:
				text_volby.call(riadok.call("Tvar tváre"), PST.TVARE, int(v["tvar"]), func(i): v["tvar"] = i)
				farby.call(riadok.call("Oči"), PST.OCI, int(v["oci"]), func(i): v["oci"] = i)
				text_volby.call(riadok.call("Pehy"), PST.PEHY, 1 if v["pehy"] else 0, func(i): v["pehy"] = i == 1)
				text_volby.call(riadok.call("Okuliare"), PST.OKULIARE, (int(v["okul"]) + 1) if v["okuliare"] else 0, func(i):
					v["okuliare"] = i > 0
					v["okul"] = maxi(0, i - 1))
				if not hd["zena"]:
					text_volby.call(riadok.call("Brada"), PST.BRADY, int(v["brada"]), func(i): v["brada"] = i)
			2:
				text_volby.call(riadok.call("Účes"), PST.UCESY, int(v["ucs"]), func(i): v["ucs"] = i)
				if int(v["ucs"]) != 6 or not hd["zena"]:
					farby.call(riadok.call("Farba vlasov"), PST.VLASY, int(v["fv"]), func(i): v["fv"] = i)
			3:
				text_volby.call(riadok.call("Odev"), PST.ODEVY, int(v["odev"]), func(i): v["odev"] = i)
				farby.call(riadok.call("Farba nohavíc" if int(v["odev"]) == 2 else "Farba montérok"), PST.BUNDY, int(v["bunda"]), func(i): v["bunda"] = i)
				if int(v["odev"]) > 0:
					farby.call(riadok.call("Farba trička" if int(v["odev"]) == 1 else "Farba mikiny"), PST.TRICKA, int(v["tricko"]), func(i): v["tricko"] = i)
				text_volby.call(riadok.call("Pokrývka hlavy"), PST.POKRYVKY, int(v["pokryvka"]), func(i): v["pokryvka"] = i)
				if int(v["pokryvka"]) < 3:
					farby.call(riadok.call(["Farba prilby", "Farba šiltovky", "Farba čiapky"][int(v["pokryvka"])]), PST.PRILBY, int(v["prilba"]), func(i): v["prilba"] = i)
		var pozn := _label(JZ.t("Podľa postavy sa ti budú ľudia v príbehu prihovárať. Kamarát ťa v hre uvidí presne takto."), 14, MUT)
		pozn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pravy.add_child(pozn)
	# tlačidlá dole sú mimo posuvnej časti – vždy viditeľné
	var nb := _mb(JZ.t("Náhodne"), "", func():
		var n := PST.nahodny(hd["zena"])
		for kl in n:
			v[kl] = n[kl]
		prestav[0].call()
		PST.ukon(_tv_postava, "zamavaj"))
	var hlavne := _mb(JZ.t("Uložiť") if uprava else JZ.t("Začať hru"), "", func():
		uloz.call()
		if not uprava and hra.vybera_hostitel():
			return
		_zavri_tvorbu()
		if uprava:
			ukaz_menu(kapitoly)
		else:
			hra.zmaz_kapitolu(0)
			hra.vstup(0), true)
	var spat := _mb(JZ.t("Späť"), "", func(): ukaz_menu(kapitoly))
	spat.set_meta("spat", true)
	for b in [nb, hlavne, spat]:
		b.get_parent().remove_child(b)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dole.add_child(b)
	_tv_zalozka = 0
	_tv_v = v
	_tv_hd = hd
	_tv_prestav = prestav[0]
	_tv_kamera = kamera_k
	kamera_k.call(false, true)
	prestav[0].call()
	PST.ukon(_tv_postava, "zamavaj")
	if skuska:
		skuska.queue_free()


## Scéna za postavou: kút zbrojnice s olejovým náterom, rozvádzačom, lampou a cievkami kábla.
func _tv_dielna(svet: Node3D) -> void:
	var TVA := preload("res://skripty/tvary.gd")
	var ZD := preload("res://skripty/zdroje.gd")
	var PRE := preload("res://skripty/predmety.gd")
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.024, 0.032)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.64, 0.78)
	env.ambient_light_energy = 0.26
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 1.6
	we.environment = env
	svet.add_child(we)
	const ZS := -1.05           # stena
	var plocha := func(w: float, h: float, m: Material, p: Vector3, rot := Vector3.ZERO):
		var q := QuadMesh.new()
		q.size = Vector2(w, h)
		TVA.mi(svet, q, m, p, rot)
	plocha.call(5.0, 5.2, ZD.povrch("stare_dosky", 5.0, 5.2, Color.WHITE), Vector3(0, 0, 1.55), Vector3(-PI / 2, 0, 0))
	plocha.call(5.0, 3.2, ZD.povrch("plaster", 5.0, 3.2, Color(0.66, 0.64, 0.58)), Vector3(0, 1.6, ZS))
	plocha.call(5.0, 1.32, ZD.povrch("plaster", 5.0, 1.32, Color(0.24, 0.38, 0.38)), Vector3(0, 0.66, ZS + 0.004))
	TVA.bx(svet, Vector3(5.0, 0.018, 0.004), TVA.mat(0x1f3233, 0.5), Vector3(0, 1.325, ZS + 0.005))
	TVA.rb(svet, 5.0, 0.09, 0.022, 0.004, TVA.mat(0x3b2f26, 0.6), Vector3(0, 0.045, ZS + 0.012))
	# rozvádzač s prístrojmi, k nemu trubka zo stropu
	var rz := Node3D.new()
	rz.position = Vector3(0.52, 1.52, ZS)
	svet.add_child(rz)
	PRI.rozvadzac(rz)
	PRI.moduly(rz, [{"id": "main", "t": "main", "slot": 0, "in": [1, 2, 3], "on": true}, {"id": "a", "t": "b16", "slot": 4, "in": [1], "on": true}, {"id": "b", "t": "b16", "slot": 5, "in": [2], "on": true}, {"id": "c", "t": "b10", "slot": 6, "in": [3], "on": true}, {"id": "d", "t": "rcbo", "slot": 8, "in": [1], "on": true, "nin": true}], true, {})
	for x in [0.42, 0.52, 0.62]:
		TVA.cy(svet, 0.011, 0.011, 1.3, TVA.plast(0xb9bcb8, 0.5, 0.2), Vector3(x, 2.59, ZS + 0.05))
	# košové svietidlo na stene vľavo hore
	var la: Node3D = PRI.lampa("korab")
	la.rotation.x = -PI / 2 + PI
	la.position = Vector3(-0.5, 2.12, ZS)
	svet.add_child(la)
	for z in la.find_children("Ziarovka", "MeshInstance3D", true, false):
		var zm: StandardMaterial3D = z.material_override.duplicate()
		zm.emission_enabled = true
		zm.emission = Color(1.0, 0.86, 0.62)
		zm.emission_energy_multiplier = 1.6
		z.material_override = zm
	var ls := OmniLight3D.new()
	ls.position = Vector3(-0.5, 2.1, ZS + 0.42)
	ls.light_color = Color(1.0, 0.80, 0.54)
	ls.light_energy = 0.9
	ls.omni_range = 3.2
	svet.add_child(ls)
	# cievky kábla na zemi
	for q in [["c525", Vector3(0.50, 0, ZS + 0.34), 0.5], ["c15", Vector3(-0.56, 0, ZS + 0.30), -0.5]]:
		var c: Node3D = PRE.vytvor(q[0], hra.IT)
		c.position = q[1]
		c.rotation.y = q[2]
		svet.add_child(c)
	# hlavné svetlo spredu zľava (tieň padá na stenu), chladná výplň a teplý obrys zozadu
	var hl := SpotLight3D.new()
	hl.position = Vector3(-1.35, 2.35, 2.9)
	hl.look_at_from_position(hl.position, Vector3(0, 1.05, 0))
	hl.spot_range = 7.0
	hl.spot_angle = 24.0
	hl.spot_angle_attenuation = 1.6
	hl.spot_attenuation = 0.8
	hl.light_energy = 4.4
	hl.light_color = Color(1.0, 0.95, 0.87)
	hl.light_size = 0.12
	hl.shadow_enabled = true
	svet.add_child(hl)
	var vy := OmniLight3D.new()
	vy.position = Vector3(1.7, 1.3, 2.3)
	vy.light_color = Color(0.90, 0.92, 1.0)
	vy.light_energy = 1.15
	vy.light_specular = 0.2
	vy.omni_range = 6.0
	svet.add_child(vy)
	var ob := OmniLight3D.new()
	ob.position = Vector3(0.95, 2.25, -0.75)
	ob.light_color = Color(1.0, 0.84, 0.62)
	ob.light_energy = 1.3
	ob.omni_range = 3.0
	svet.add_child(ob)


## Prepne záložku úpravy postavy (Telo, Tvár, Vlasy, Oblečenie) – aj pre testy.
func zalozka_hrdinu(i: int, zmeny := {}) -> void:
	for kl in zmeny:
		if kl == "zena":
			_tv_hd["zena"] = zmeny[kl]
		else:
			_tv_v[kl] = zmeny[kl]
	_tv_zalozka = clampi(i, 0, 3)
	if _tv_kamera.is_valid():
		_tv_kamera.call(_tv_zalozka == 1 or _tv_zalozka == 2, true)
	if _tv_prestav.is_valid():
		_tv_prestav.call()


## Otvorené je niečo, na čo sa kliká kurzorom.
func treba_kurzor() -> bool:
	return menu.visible or _dlg_bezi or (obr and obr.visible) or (batoh_okno and batoh_okno.visible) or (_mapa_okno and _mapa_okno.visible)


func v_hre() -> bool:
	return hud.visible and not menu.visible and not _dlg_bezi and not (obr and obr.visible) and not (batoh_okno and batoh_okno.visible) and not (_mapa_okno and _mapa_okno.visible)


# --- horná lišta a inventár -----------------------------------------------------------

const PANEL := Color(20 / 255.0, 22 / 255.0, 26 / 255.0, 0.88)
const INK := Color(0.949, 0.937, 0.910)
const MUT := Color(0.655, 0.671, 0.694)
const PE1 := Color(0.184, 0.659, 0.29)
const PE2 := Color(0.945, 0.824, 0.125)
var lampa_b: Button
var srdcia: Label
var ulohy_b: Button
var prve_kroky
var sel_l: RichTextLabel
var sel_panel: PanelContainer
const STITKY := {"c15": 0x3f86dcff, "c25": 0xe07b2aff, "c15o": 0x9aa0a6ff, "c525": 0xd23a2eff}
static var _ikony := {}
static var _pruhy: Texture2D


## Obrázok veci do spodného radu a batoha: snímka toho istého 3D modelu, aký hráč drží v ruke.
## Svietidlo a stroj sa líšia podľa kapitoly (košové svietidlo v pivnici, čerpadlo v maštali).
static func ikona(t: String) -> Texture2D:
	var id := t
	if t == "lamp":
		id = {"korab": "lamp_korab", "tanier": "lamp_tanier"}.get(PRI.LAMPY.get(PRI.miesto, ""), t)
	elif t == "motor" and PRI.MOTORY.has(PRI.miesto):
		id = "motor_" + str(PRI.MOTORY[PRI.miesto])
	if not _ikony.has(id):
		var cesta := "res://ikony/%s.png" % id
		_ikony[id] = load(cesta) if ResourceLoader.exists(cesta) else null
	return _ikony[id]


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
	# okná rozvádzača a zapojenia musia byť nad lištou úloh, nie pod ňou
	if obr:
		obr.move_to_front.call_deferred()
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
	lampa_b = _tlacidlo(JZ.t("💡 Čelovka"), Klavesy.nazov("lampa"), func():
		if hra.hrac and not hra._spustam:
			hra.hrac.prepni_lampu()
			obnov_lampu())
	hore.add_child(lampa_b)
	ulohy_b = _tlacidlo(JZ.t("Úlohy"), Klavesy.nazov("ulohy"), prepni_ulohy)
	hore.add_child(ulohy_b)
	rada_b = _tlacidlo(JZ.t("Rada"), Klavesy.nazov("rada"), func(): hra.prepni_radu())
	hore.add_child(rada_b)
	prve_kroky = preload("res://skripty/prve_kroky.gd").new()
	hud.add_child(prve_kroky)
	prve_kroky.priprav(hra, self)
	online_l = _label("", 15, ZLTA)
	online_l.position = Vector2(14, 60)
	hud.add_child(online_l)
	# zameriavač
	var kriz := _label("+", 26, Color(1, 1, 1, 0.85))
	kriz.set_anchors_preset(Control.PRESET_CENTER)
	kriz.position = Vector2(-8, -18)
	hud.add_child(kriz)
	# žltý krúžok okolo krížika, keď mieriš na niečo, s čím sa dá pracovať
	kruzok = Panel.new()
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(0, 0, 0, 0)
	ks.border_color = PE2
	ks.set_border_width_all(2)
	ks.set_corner_radius_all(14)
	kruzok.add_theme_stylebox_override("panel", ks)
	kruzok.size = Vector2(28, 28)
	kruzok.pivot_offset = Vector2(14, 14)
	kruzok.set_anchors_preset(Control.PRESET_CENTER)
	kruzok.position = Vector2(-14, -14)
	kruzok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kruzok.modulate.a = 0.0
	hud.add_child(kruzok)
	vyzva_l = _label("", 19)
	vyzva_l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	vyzva_l.anchor_top = 0.5
	vyzva_l.anchor_bottom = 0.5
	vyzva_l.offset_left = -300
	vyzva_l.offset_right = 300
	vyzva_l.offset_top = 26
	vyzva_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vyzva_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # dlhý popis kábla sa zalomí, neutečie zo stredu
	vyzva_l.grow_horizontal = Control.GROW_DIRECTION_BOTH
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
	_oznam_hore()
	oznam_l = _label("", 15, Color.hex(0x15171aff))
	oznam_l.add_theme_font_override("font", TUCNE)
	oznam_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	oznam_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	oznam_panel.add_child(oznam_l)
	oznam_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE      # hlásenie nesmie brať kliknutia tomu, čo je pod ním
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


## Titulná karta kapitoly: čierna obrazovka s číslom a názvom, potom sa rozjasní scéna.
func titulok_kapitoly(i: int, spolu: int, meno: String, vedlajsia := false, druh := "") -> void:
	var k := Control.new()
	k.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(k)
	var cier := ColorRect.new()
	cier.color = Color(0.02, 0.025, 0.04, 1.0)
	cier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.add_child(cier)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.add_child(v)
	var kick := _label(druh if druh != "" else JZ.t("Vedľajšia úloha v dedine") if vedlajsia else JZ.t("Kapitola %d z %d") % [i + 1, spolu], 18, PE2)
	kick.add_theme_font_override("font", TUCNE)
	kick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(kick)
	var t := _label(meno, 84)
	t.add_theme_font_override("font", NADPIS)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var d := _drot(260)
	d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(d)
	v.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 0.6)
	tw.tween_interval(1.2)
	tw.tween_property(v, "modulate:a", 0.0, 0.5)
	tw.parallel().tween_property(cier, "color:a", 0.0, 1.0)
	tw.tween_callback(k.queue_free)
	await get_tree().create_timer(1.9).timeout


func zacni_kapitolu(meno: String) -> void:
	nazov.text = meno
	menu.visible = false
	hud.visible = true
	hud_dediny(false)
	rozjasni(0.3)
	obnov_lampu()
	obnov_zivoty()


var rada_b: Button


## Písmená kláves na horných tlačidlách podľa nastavenia.
func obnov_klavesy() -> void:
	if lampa_b:
		lampa_b.text = JZ.t("💡 Čelovka   ") + Klavesy.nazov("lampa")
	if ulohy_b:
		ulohy_b.text = JZ.t("Úlohy   ") + Klavesy.nazov("ulohy")
	if rada_b:
		rada_b.text = JZ.t("Rada   ") + Klavesy.nazov("rada")
	if mapa_b:
		mapa_b.text = JZ.t("Mapa") + "   " + Klavesy.nazov("mapa")
	if _dlg_dalej:
		_dlg_dalej.text = JZ.t("%s – ďalej") % Klavesy.nazov("pouzit") if Klavesy.ovladac else JZ.t("Medzerník / %s / klik – ďalej") % Klavesy.nazov("pouzit")
	if sel_l:
		_popis_vybraneho()


func obnov_lampu() -> void:
	if not (lampa_b and hra.hrac):
		return
	var zap: bool = hra.hrac.celovka.visible
	lampa_b.add_theme_color_override("font_color", PE2 if zap else MUT)
	lampa_b.add_theme_stylebox_override("normal", styl(PANEL, 12, Color(241 / 255.0, 210 / 255.0, 32 / 255.0, 0.5) if zap else Color(1, 1, 1, 0.14)))


var kruzok: Panel
var _mieri := false


func vyzva(t: String) -> void:
	var m := t != ""
	if kruzok and m != _mieri:
		_mieri = m
		var tw := create_tween().set_parallel()
		tw.tween_property(kruzok, "modulate:a", 1.0 if m else 0.0, 0.12)
		tw.tween_property(kruzok, "scale", Vector2.ONE if m else Vector2(0.6, 0.6), 0.15).set_trans(Tween.TRANS_BACK)
	vyzva_l.text = JZ.t(t)


func oznam(t: String, cas := 2.6) -> void:
	_oznam_nad_menu = false
	oznam_l.text = hra.G(JZ.t(t))
	oznam_panel.visible = true
	# dlhší pokyn (a dlhší preklad) ostane tak dlho, aby sa dal pokojne prečítať: asi 16 písmen za sekundu
	_oznam_cas = maxf(cas, 0.8 + oznam_l.text.length() / 16.0)
	_umiestni_oznam()


## Hlásenie, ktoré musí byť vidno aj v menu (hra s kamarátom, odpojený ovládač): herný displej je tam skrytý, preto sa
## kartička na ten čas presunie nad menu.
func oznam_vsade(t: String, cas := 2.6) -> void:
	oznam(t, cas)
	_oznam_nad_menu = true
	_umiestni_oznam()


var _oznam_nad_menu := false


## Okná (zapájanie, meranie, mapa, batoh) ležia nad herným displejom, takže hlásenie pod nimi nebolo vidno. Kým je okno
## otvorené, kartička je nad ním; pri zapájaní a meraní vpravo v lište, aby nezakryla svorky ani žily.
func _umiestni_oznam() -> void:
	var okno: Control = null
	for o in [obr, batoh_okno, _mapa_okno]:
		if o and o.visible:
			okno = o
	var lista := Rect2()
	if okno:
		if oznam_panel.get_parent() != self:
			oznam_panel.reparent(self, false)
			move_child(oznam_panel, okno.get_index() + 1)
		elif oznam_panel.get_index() < okno.get_index():
			move_child(oznam_panel, okno.get_index())
		if okno == obr:
			lista = obr.volne_v_liste()
	else:
		_oznam_do(self if _oznam_nad_menu and menu.visible and not hud.visible else hud)
	if lista.size.x > 10.0:
		var y := roundf(minf(lista.position.y + 10.0, lista.end.y - oznam_panel.size.y))
		if oznam_panel.anchor_left != 0.0 or absf(oznam_panel.offset_top - y) > 0.5 or absf(oznam_panel.offset_left - lista.position.x) > 0.5:
			oznam_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
			oznam_panel.offset_left = lista.position.x
			oznam_panel.offset_right = lista.end.x
			oznam_panel.offset_top = y
			oznam_panel.offset_bottom = y
	elif oznam_panel.anchor_left != 0.5:
		_oznam_hore()


## Kartička hore v strede (výšku si určí text).
func _oznam_hore() -> void:
	oznam_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	oznam_panel.offset_top = 64
	oznam_panel.offset_bottom = 64
	oznam_panel.offset_left = -240
	oznam_panel.offset_right = 240


func _oznam_do(kam: Node) -> void:
	if oznam_panel.get_parent() != kam:
		oznam_panel.reparent(kam, false)
		kam.move_child(oznam_panel, -1)


func skry_oznam() -> void:
	_oznam_cas = 0.0
	if oznam_panel:
		oznam_panel.visible = false


## Počítadlo snímok za sekundu vpravo hore (Nastavenia → Ukazovať snímky za sekundu).
func ukaz_fps(zap: bool) -> void:
	if zap and fps_l == null and hud:
		fps_l = _label("", 15, Color(1, 1, 1, 0.8))
		fps_l.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		fps_l.offset_left = -170
		fps_l.offset_right = -14
		fps_l.offset_top = 62
		fps_l.offset_bottom = 86
		fps_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		fps_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(fps_l)
	if fps_l:
		fps_l.visible = zap


func _process(dt: float) -> void:
	if _tv_tocna and is_instance_valid(_tv_tocna):
		if not _tv_tahanie:
			if not is_nan(_tv_ciel_y):
				_tv_tocna.rotation.y = lerp_angle(_tv_tocna.rotation.y, _tv_ciel_y, minf(1.0, dt * 3.5))
				if absf(angle_difference(_tv_tocna.rotation.y, _tv_ciel_y)) < 0.01:
					_tv_ciel_y = NAN
			elif _tv_sama and not _tv_detail:
				# stojí čelom k hráčovi a len pomaly sa pootáča, aby bolo vidno aj boky
				_tv_cas += dt
				_tv_tocna.rotation.y = TV_CELOM + 0.3 * sin(_tv_cas * 0.5)
		if _tv_postava and is_instance_valid(_tv_postava):
			PST.animuj(_tv_postava, dt, 0.0, false, 0.0)
	if fps_l and fps_l.visible:
		var sk: float = get_viewport().scaling_3d_scale
		fps_l.text = JZ.t("%d snímok/s") % Engine.get_frames_per_second() + ("  ·  %d %%" % roundi(sk * 100.0) if sk < 0.995 else "")
		fps_l.offset_top = 282 if hra.v_dedine else 62
		fps_l.offset_bottom = fps_l.offset_top + 24
	if online_l and hra and hra.siet:
		online_l.text = (JZ.t("● Hráš s %s %s · kód %s") % [JZ.t("hráčkou") if hra.siet.zena_druheho else JZ.t("hráčom"), hra.siet.meno_druheho, hra.siet.kod]) if hra.siet.druhy >= 2 else (JZ.t("○ Hra s kamarátom · kód %s · čakám na kamaráta") % hra.siet.kod if hra.siet.kod != "" else "")
		var robi: String = hra.siet.co_robi()
		if robi != "" and not hra.v_dedine:
			online_l.text += "\n" + robi
		online_l.position.y = 62 + (ulohy.size.y + 8 if ulohy.visible else 0)
	if _oznam_cas > 0:
		_oznam_cas -= dt
		if _oznam_cas <= 0:
			oznam_panel.visible = false
	if oznam_panel.visible:
		_umiestni_oznam()


## Zásah prúdom: červený pulzujúci okraj obrazovky.
func zasah_efekt() -> void:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shadery/okraj_zasah.gdshader")
	r.material = sm
	add_child(r)
	move_child(r, 0)
	var tw := create_tween()
	tw.tween_method(func(v): sm.set_shader_parameter("sila", v), 0.0, 1.0, 0.06)
	tw.tween_method(func(v): sm.set_shader_parameter("sila", v), 1.0, 0.45, 0.15)
	tw.tween_method(func(v): sm.set_shader_parameter("sila", v), 0.45, 0.8, 0.1)
	tw.tween_method(func(v): sm.set_shader_parameter("sila", v), 0.8, 0.0, 1.1)
	tw.tween_callback(r.queue_free)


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


func _policko(t, i: int, vybrane: bool, klik = null) -> Control:
	# vybrané políčko má rámik zo zeleno-žltých pruhov ako ochranný vodič
	var vonk := Control.new()
	vonk.custom_minimum_size = Vector2(76, 86)
	if vybrane:
		var pr := TextureRect.new()
		pr.texture = pruhy()
		pr.stretch_mode = TextureRect.STRETCH_TILE
		pr.set_anchors_preset(Control.PRESET_FULL_RECT)
		vonk.add_child(pr)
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
	v.add_theme_constant_override("separation", -1)
	vn.add_child(v)
	var prazdne: bool = t is String and t == ""
	var ik := TextureRect.new()
	ik.texture = null if prazdne else ikona("ruka" if t == null else t)
	ik.custom_minimum_size = Vector2(46, 46)
	ik.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ik.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ik.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ik.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ik)
	var n := _label("" if prazdne else ("Ruka" if t == null else hra.IT[t].get("s", t)), 12, INK)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	if t != null and not prazdne:
		var it: Dictionary = hra.IT[t]
		var q := "%s m" % String.num(hra.metre.get(t, 0), 1).replace(".", "," if JZ.kod != "en" else ".") if it.get("cable", 0) else "× %d" % hra.inv[t]
		var ql := _label(q, 12, MUT)
		ql.add_theme_font_override("font", TUCNE)
		ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ql)
		# farba štítku cievky aj na spodku políčka – káble sa tak dajú rozoznať jedným pohľadom
		if STITKY.has(t):
			var pas := Panel.new()
			pas.add_theme_stylebox_override("panel", styl(Color.hex(STITKY[t]), 2, Color(0, 0, 0, 0)))
			pas.position = Vector2(23, 79)
			pas.size = Vector2(30, 3)
			pas.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vonk.add_child(pas)
	if i >= 0:
		var kl := _label(Klavesy.nazov("s%d" % (i + 1)) if i < 6 and not Klavesy.ovladac else str(i + 1), 12, MUT)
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
	if klik is Callable:
		b.pressed.connect(klik)
	else:
		b.pressed.connect(func():
			if prazdne:
				return
			hra.sel = null if t == null or hra.sel == t else t
			obnov())
	vonk.add_child(b)
	if prazdne:
		vonk.modulate.a = 0.55
	elif t is String and i >= 0 and _pribudlo.has(t):
		_poskoc(vn, int(_pribudlo[t]))
	return vonk


var _pocty_pred := {}
var _pocty_kap := -1
var _pribudlo := {}   # vec → kedy pribudla (ms)
const POSKOK_MS := 600.0


## Čoho pribudlo od posledného prekreslenia (políčko s tým potom krátko poskočí).
func _co_pribudlo() -> void:
	var teraz := {}
	for t in hra.inv:
		teraz[t] = float(hra.inv[t]) * 1000.0 + float(hra.metre.get(t, 0.0))
	var ted := Time.get_ticks_msec()
	if _pocty_kap != hra.kap_i:
		_pribudlo = {}
	else:
		for t in teraz:
			if teraz[t] > _pocty_pred.get(t, 0.0) + 0.001:
				_pribudlo[t] = ted
	for t in _pribudlo.keys():
		if ted - int(_pribudlo[t]) > POSKOK_MS:
			_pribudlo.erase(t)
	_pocty_pred = teraz
	_pocty_kap = hra.kap_i


## Políčko poskočí a zablysne sa (vec práve pribudla do inventára). Keď sa rad medzitým
## prekreslí, animácia pokračuje tam, kde bola.
func _poskoc(c: Control, od_ms: int) -> void:
	var p: float = (Time.get_ticks_msec() - od_ms) / POSKOK_MS
	if p >= 1.0:
		return
	var zost := 1.0 - p
	c.resized.connect(func(): c.pivot_offset = c.size * 0.5)
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * (1.0 + 0.3 * zost * zost)
	c.modulate = Color.WHITE.lerp(Color(1.9, 1.7, 0.9), zost)
	var tw := c.create_tween().set_parallel()
	var sk := tw.tween_property(c, "scale", Vector2.ONE, 0.42 * zost)
	if p < 0.05:
		sk.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate", Color.WHITE, 0.6 * zost)


func obnov() -> void:
	hra.obnov_kryty()
	for c in lista.get_children():
		c.queue_free()
	hra.sync_hot()
	_co_pribudlo()
	lista.add_child(_policko(null, 0, hra.sel == null))
	for i in hra.HOT_N:
		var t = hra.hot[i]
		lista.add_child(_policko(t if t != null else "", i + 1, t != null and hra.sel == t))
	lista.add_child(_batoh_tlacidlo())
	if batoh_okno and batoh_okno.visible:
		_kresli_batoh()
	_popis_vybraneho()
	_ulohy()


func _batoh_tlacidlo() -> Control:
	var vonk := Control.new()
	vonk.custom_minimum_size = Vector2(76, 86)
	var vn := PanelContainer.new()
	vn.set_anchors_preset(Control.PRESET_FULL_RECT)
	vn.add_theme_stylebox_override("panel", styl(PANEL, 14, Color(1, 1, 1, 0.14)))
	vonk.add_child(vn)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -1)
	vn.add_child(v)
	var ik := TextureRect.new()
	ik.texture = ikona("batoh")
	ik.custom_minimum_size = Vector2(46, 46)
	ik.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ik.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ik.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ik.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ik)
	var n := _label("Batoh", 12, INK)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	var kl := _label(Klavesy.nazov("batoh"), 12, MUT)
	kl.add_theme_font_override("font", TUCNE)
	kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(kl)
	var pocet: int = hra.batoh().size()
	if pocet > 0:
		var bd := _label(str(pocet), 13, Color.hex(0x15171aff))
		bd.add_theme_font_override("font", TUCNE)
		var bp := PanelContainer.new()
		bp.add_theme_stylebox_override("panel", styl(Color.hex(0xf1d220ff), 9, Color(0, 0, 0, 0)))
		bp.add_child(bd)
		bp.position = Vector2(52, -6)
		vonk.add_child(bp)
	var b := Button.new()
	b.flat = true
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pressed.connect(ukaz_batoh)
	vonk.add_child(b)
	for t in _pribudlo:
		if not (t in hra.hot):
			_poskoc(vn, int(_pribudlo[t]))
			break
	return vonk


# --- batoh (ako v pôvodnej hre) ---
var batoh_okno: PanelContainer
var _batoh_vyber = null


func ukaz_batoh() -> void:
	if batoh_okno and batoh_okno.visible:
		zavri_batoh()
		return
	if not v_hre():
		return
	_batoh_vyber = null
	if batoh_okno == null:
		batoh_okno = PanelContainer.new()
		batoh_okno.add_theme_stylebox_override("panel", styl(Color(0.07, 0.08, 0.1, 0.97), 16, Color(1, 1, 1, 0.12)))
		batoh_okno.set_anchors_preset(Control.PRESET_CENTER)
		add_child(batoh_okno)
	batoh_okno.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if hra.hrac:
		hra.hrac.aktivny = false
	_kresli_batoh()


func zavri_batoh() -> void:
	if batoh_okno:
		batoh_okno.visible = false
	_batoh_vyber = null
	if hra.hrac:
		hra.hrac.aktivny = true
	hra.zachyt_mys()
	obnov()


## Batoh ani mapa nesmú ostať otvorené pod pauzou alebo pri odchode – v ďalšom dome by zakryli celú obrazovku.
func zavri_okna() -> void:
	for o in [batoh_okno, _mapa_okno]:
		if o != null and o.visible:
			o.visible = false
	_batoh_vyber = null


func _kresli_batoh() -> void:
	for c in batoh_okno.get_children():
		c.queue_free()
	var m := MarginContainer.new()
	for x in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(x, 22)
	batoh_okno.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(560, 0)
	m.add_child(v)
	var h := _label("Batoh", 30, INK)
	h.add_theme_font_override("font", NADPIS)
	v.add_child(h)
	var pz := _label(JZ.t("Klikni na vec a potom na políčko spodného radu, kam ju chceš dať, alebo naopak z radu do batohu. Vec môžeš aj vziať rovno do ruky alebo vyhodiť na zem.") if Klavesy.ovladac else JZ.t("Klikni na vec a potom na políčko spodného radu (klávesy %s – %s), kam ju chceš dať, alebo naopak z radu do batohu. Vec môžeš aj vziať rovno do ruky alebo vyhodiť na zem (%s).") % [Klavesy.nazov("s2"), Klavesy.nazov("s6"), Klavesy.nazov("vyhodit")], 15, MUT)
	pz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pz.custom_minimum_size = Vector2(560, 0)
	v.add_child(pz)
	var mriezka := GridContainer.new()
	mriezka.columns = 6
	mriezka.add_theme_constant_override("h_separation", 8)
	mriezka.add_theme_constant_override("v_separation", 8)
	var vb: Array = hra.batoh()
	for t in vb:
		var tt: String = t
		mriezka.add_child(_policko(tt, -1, _batoh_vyber == tt, func():
			_batoh_vyber = null if _batoh_vyber == tt else tt
			_kresli_batoh()))
	if vb.is_empty():
		mriezka.free()
		v.add_child(_label(JZ.t("Batoh je prázdny. Všetko máš v spodnom rade."), 15, MUT))
	else:
		v.add_child(mriezka)
	v.add_child(_label(JZ.t("Spodný rad"), 16, INK))
	var rad := HBoxContainer.new()
	rad.add_theme_constant_override("separation", 8)
	for i in hra.HOT_N:
		var t = hra.hot[i]
		var ii: int = i
		rad.add_child(_policko(t if t != null else "", i + 1, t != null and _batoh_vyber == t, func():
			if _batoh_vyber != null and _batoh_vyber != hra.hot[ii]:
				hra.presun(_batoh_vyber, ii)
				_batoh_vyber = null
			else:
				var x = hra.hot[ii]
				_batoh_vyber = null if x == null or _batoh_vyber == x else x
			_kresli_batoh()))
	v.add_child(rad)
	var akcie := HBoxContainer.new()
	akcie.add_theme_constant_override("separation", 8)
	if _batoh_vyber != null:
		var t: String = _batoh_vyber
		akcie.add_child(_tl_maly(JZ.t("Vziať do ruky: ") + hra.IT[t].get("s", t), func():
			hra.sel = t
			zavri_batoh()))
		if t in hra.hot:
			akcie.add_child(_tl_maly(JZ.t("Dať do batohu"), func():
				hra.presun(t, -1)
				_batoh_vyber = null
				_kresli_batoh()))
		if t != "tester":
			akcie.add_child(_tl_maly(JZ.t("Vyhodiť na zem") if Klavesy.ovladac else JZ.t("Vyhodiť na zem (%s)") % Klavesy.nazov("vyhodit"), func():
				hra.sel = t
				zavri_batoh()
				hra.vyhod()))
	akcie.add_child(_tl_maly(JZ.t("Zavrieť (%s)") % Klavesy.nazov("batoh"), zavri_batoh))
	v.add_child(akcie)
	batoh_okno.reset_size()
	batoh_okno.position = (get_viewport().get_visible_rect().size - batoh_okno.get_combined_minimum_size()) / 2.0


func _tl_maly(text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", 15)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(f)
	return b


func _popis_vybraneho() -> void:
	if hra.v_dedine:
		sel_l.text = ""
		return
	var s = hra.sel
	var t := ""
	if s == null:
		t = JZ.t("Máš prázdnu ruku: môžeš brať veci a pri prístroji s káblom zapájať žily.")
	else:
		var it: Dictionary = hra.IT[s]
		var h := ""
		if it.get("cable", 0):
			h = (JZ.t("kábel ťaháš za sebou, dôjdi k cieľu (od: %s)") % hra.nazov(hra.caka)) if hra.caka != null else JZ.t("zameraj prvý bod zapojenia a stlač ") + Klavesy.nazov("pouzit").replace("[", "[lb]")
		elif s == "tester":
			h = JZ.t("podíď k rozvádzaču a zmeraj") if hra.porucha.is_empty() else JZ.t("prilož ju k prístroju – ukáže, či tam ide prúd")
		elif s == "wago":
			h = JZ.t("použiješ ich v krabici, keď do nej vedú všetky káble")
		elif s in ["mcb10", "mcb16", "rcd", "rcd3"]:
			h = JZ.t("osadíš ho na DIN lištu vo vnútri rozvádzača")
		else:
			h = JZ.t("zameraj modrý krúžok, kam patrí, a stlač ") + Klavesy.nazov("pouzit").replace("[", "[lb]")
		t = "[b][color=#f2efe8]%s[/color][/b] · %s" % [it["n"], h]
	sel_l.text = t


func _ulohy() -> void:
	if hra.v_dedine or not hra.k.has("wires"):
		return   # v dedine a v menu pred prvou kapitolou úlohy nie sú
	if not hra.porucha.is_empty():
		_ulohy_poruchy()
		return
	var r: Dictionary = hra.potrebne()
	var mam := 0
	var treba := 0
	for x in r:
		treba += r[x]
		mam += min(r[x], hra.ziskane.get(x, 0))
	var el = hra.el
	# poradie je rovnaké ako v rade (H) a na karte Prvé kroky, aby si nikdy neprotirečili
	var mt: int = hra.namontovane.size()
	var MT: int = hra.k.get("mounts", []).size()
	var ts: Array = [
		[JZ.t("Nájdi materiál (%d/%d)") % [mam, treba], mam >= treba],
		[JZ.t("Over skúšačku na živom mieste (L prívod – N)"), hra.tv],
		[JZ.t("Namontuj prístroje (%d/%d)") % [mt, MT], mt >= MT],
		[JZ.t("Pred prácou vypni istič a zmeraj L–N a L–PE"), hra.okP or not hra.mz.is_empty()],
	]
	if el and el.treba_osadit() > 0:
		ts.append([JZ.t("Osaď nové ističe do rozvádzača (%d/%d)") % [el.osadene(), el.treba_osadit()], el.osadene() >= el.treba_osadit()])
	ts.append([JZ.t("Natiahni káble (%d/%d)") % [hra.kable.size(), hra.k.get("wires", []).size()], hra.kable.size() >= hra.k.get("wires", []).size()])
	if el:
		var ds: Array = el.zariadenia()
		var dn := ds.filter(func(d): return el.hotove(d)).size()
		ts.append([JZ.t("Odskrutkuj kryty, zapoj žily a priskrutkuj (%d/%d)") % [dn, ds.size()], dn == ds.size()])
	ts.append([JZ.t("Zapni hlavný vypínač a všetky ističe"), hra.svieti])
	var druhy: Array = hra.k.get("mounts", []).map(func(m): return m["acc"])
	if "wbox" in druhy:
		ts.append([JZ.t("Pripoj auto k nabíjačke"), hra.hotovo])
	elif "styk" in druhy:
		ts.append([JZ.t("Rozsvieť vo veži a rozozvuč zvon"), hra.hotovo])
	elif "pir" in druhy:
		ts.append([JZ.t("Prejdi popod snímač, nech sa rozsvieti"), hra.hotovo])
	elif "tlac" in druhy:
		ts.append([JZ.t("Rozsvieť svetlo a zazvoň"), hra.hotovo])
	elif el and el.zariadenia().any(func(d): return el.je_vypinac(d)):
		ts.append([JZ.t("Rozsvieť svetlo vypínačom"), hra.hotovo])
	var cur := -1
	for k in ts.size():
		if not ts[k][1]:
			cur = k
			break
	var t := JZ.t("[font_size=17][b]Úlohy[/b][/font_size]\n")
	for k in ts.size():
		if ts[k][1]:
			t += "[color=#7fd88f]✓[/color] [color=#a7abb1]%s[/color]\n" % ts[k][0]
		elif k == cur:
			t += "[color=#f1d220]▸[/color] [b]%s[/b]\n" % ts[k][0]
		else:
			t += "○ %s\n" % ts[k][0]
	t += JZ.t("\n[font_size=17][b]Schéma zapojenia[/b][/font_size]\n")
	for w in hra.k.get("wires", []):
		var ok: bool = hra.kable.has(w[0] + "|" + w[1])
		t += ("[color=#a7abb1]✓ %s → %s · %s[/color]\n" if ok else "○ %s → %s · %s\n") % [hra.nazov(w[0]), hra.nazov(w[1]), hra.IT[w[2]]["s"]]
	ulohy_text.text = t.strip_edges()


## Nočná porucha: postup hľadania a stav obvodov (čo ide a čo nie), nie zoznam prác.
func _ulohy_poruchy() -> void:
	const POR := preload("res://skripty/porucha.gd")
	if hra.miestnost == null or hra.el == null or hra.namontovane.is_empty():
		return
	var zle: Array = POR.zle(hra)
	var otvoril: bool = hra.porucha["chyby"].any(func(c): return hra.el.kryt(c["d"])["st"] == "off") or zle.size() < hra.porucha["chyby"].size()
	var vsetko: bool = hra.hlavny and hra.mods.all(func(m): return m["on"]) and hra.el.zariadenia().all(func(d): return hra.el.kryt(d)["st"] == "on")
	var ts: Array = [
		[JZ.t("Skúšačkou a ističmi zisti, kam až ide prúd"), otvoril or zle.is_empty()],
		[JZ.t("Pred prácou vypni istič a zmeraj L–N a L–PE"), otvoril or zle.is_empty()],
		[JZ.t("Nájdi zle zapojenú žilu a oprav ju"), zle.is_empty()],
		[JZ.t("Priskrutkuj kryty a zapni všetky ističe"), zle.is_empty() and vsetko],
		[JZ.t("Vyskúšaj, či všetko funguje") if POR.ma_ine(hra) else JZ.t("Vyskúšaj všetky svetlá"), hra.hotovo],
	]
	if hra.svietidla().is_empty():
		ts.pop_back()
	var t := JZ.t("[font_size=17][b]Úlohy[/b][/font_size]\n")
	var cur := true
	for x in ts:
		if x[1]:
			t += "[color=#7fd88f]✓[/color] [color=#a7abb1]%s[/color]\n" % x[0]
		elif cur:
			t += "[color=#f1d220]▸[/color] [b]%s[/b]\n" % x[0]
			cur = false
		else:
			t += "○ %s\n" % x[0]
	t += "\n[font_size=17][b]%s[/b][/font_size]\n" % JZ.t("Obvody v dome")
	var pz: Array = POR.priznaky(hra)
	for c in hra.el.obvody():
		var dole: bool = pz[0].any(func(q): return q["id"] == c["id"])
		var nejde: Array = c["devs"].filter(func(d): return d in pz[1])
		var stav := "[color=#a7abb1]%s[/color]" % JZ.t("istič je vypnutý") if dole else ("[color=#ff8a66]%s[/color]" % (JZ.t("nejde: %s") % POR._mena(hra, nejde)) if not nejde.is_empty() else "[color=#7fd88f]%s[/color]" % JZ.t("ide"))
		t += "[b]%s[/b] – %s\n[color=#a7abb1]%s[/color]\n" % [c["n"], stav, POR._mena(hra, c["devs"])]
	t += JZ.t("\n[font_size=17][b]Schéma zapojenia[/b][/font_size]\n")
	for w in hra.k.get("wires", []):
		t += "[color=#a7abb1]%s → %s · %s[/color]\n" % [hra.nazov(w[0]), hra.nazov(w[1]), hra.IT[w[2]]["s"]]
	ulohy_text.text = t.strip_edges()


## Porucha opravená: hviezdičky, čas a hlavne čo bolo zle – aby si to hráč odniesol aj do skutočnosti.
func ukaz_opravenu_poruchu() -> void:
	const POR := preload("res://skripty/porucha.gd")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	_vycisti_menu()
	menu.visible = true
	_h2(JZ.t(str(hra.k.get("short", ""))), JZ.t("Porucha opravená"))
	var spolu: bool = hra.siet and hra.siet.zapnute()
	if spolu:
		menu_stlpec.add_child(_label(JZ.t("Porucha sa započítala obom."), 16, PE2))
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 8)
	var pocet: int = hra.hviezdy()
	for i in 3:
		var hz := hviezda(i < pocet, 46)
		hz.pivot_offset = Vector2(23, 23)
		hz.scale = Vector2.ZERO
		hr.add_child(hz)
		var tw := create_tween()
		tw.tween_interval(0.25 + i * 0.22)
		tw.tween_property(hz, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if i < pocet:
			tw.tween_callback(func(): hra.zv.hraj("pip", -12.0, 1.0 + i * 0.15))
	var hl := _label(JZ.t("Našli ste to bez prezradenia a bez zásahu!") if pocet == 3 and spolu else JZ.t("Našiel si to bez prezradenia a bez zásahu!") if pocet == 3 and not hra.hrdina["zena"] else (JZ.t("Našla si to bez prezradenia a bez zásahu!") if pocet == 3 else (JZ.t("Prezradené miesto chyby stojí hviezdičku.") if int(hra.porucha["rady"]) > 0 and int(hra.stat.get("zasahy", 0)) == 0 else JZ.t("Hotovo, ale opatrne nabudúce."))), 16, MUT)
	hl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hr.add_child(hl)
	menu_stlpec.add_child(hr)
	var p := PanelContainer.new()
	var ps: StyleBoxFlat = styl(PANEL, 12, Color(1, 1, 1, 0.08))
	ps.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", ps)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(_label(JZ.t("Čo Fero doladil"), 18, PE2))
	for c in hra.porucha["chyby"]:
		var lt := _label("• " + str(c["text"]), 16, INK)
		lt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lt.custom_minimum_size.x = 470
		v.add_child(lt)
	menu_stlpec.add_child(p)
	var cas := int(hra.porucha["cas"])
	var n: int = POR.opravene(hra.citaj_postup("poruchy", {}))
	menu_stlpec.add_child(_label(JZ.t("Čas opravy: %d:%02d") % [cas / 60, cas % 60] + "     " + JZ.t("Opravené poruchy: %d") % n + "     " + POR.hodnost(n), 16, MUT))
	if not spolu:
		_mb(JZ.t("Vyjsť do dediny"), JZ.t("Fero medzitým niekde určite niečo dolaďuje"), func(): hra.ukaz_vychod(), true)
	elif hra.siet.druhy >= 2 and not hra.siet.som_hostitel:
		menu_stlpec.add_child(_label(JZ.t("Ďalšiu poruchu spúšťa ten, kto hru vytvoril – počkaj na neho."), 16, MUT))
	elif hra.dom_dvojice() >= 0:
		_mb(JZ.t("Ďalšia porucha"), JZ.t(str(hra.kapitoly[hra.dom_dvojice()]["short"])), func(): hra.spusti_poruchu_dvojica(), true)
	_mb("Menu", "", func(): ukaz_menu(hra.kapitoly))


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
	var dal := _label(JZ.t("Medzerník / %s / klik – ďalej") % Klavesy.nazov("pouzit"), 13, Color(1, 1, 1, 0.45))
	dal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dlg_dalej = dal
	v.add_child(dal)
	dlg.visible = false
	add_child(dlg)


var _dlg_dalej: Label = null


func dialog(riadky: Array) -> void:
	if riadky.is_empty():
		return
	_dlg_bezi = true
	_dlg_cislo += 1
	var ja := _dlg_cislo         # keď sa dialóg medzitým zavrel (iná kapitola), tento už nesmie pokračovať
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
		dlg_text.text = hra.G(JZ.t(r[1]))
		riadok_dialogu.emit(str(r[0]), dlg_text.text.length())
		dlg_text.visible_ratio = 0.0
		var tw := create_tween()
		tw.tween_property(dlg_text, "visible_ratio", 1.0, min(1.4, r[1].length() * 0.018))
		await dalej
		if ja != _dlg_cislo:
			return
		if dlg_text.visible_ratio < 1.0:
			tw.kill()
			dlg_text.visible_ratio = 1.0
			await dalej
			if ja != _dlg_cislo:
				return
	dlg.visible = false
	_dlg_bezi = false
	riadok_dialogu.emit("", 0)


func dialog_zavri() -> void:
	_dlg_cislo += 1
	dlg.visible = false
	_dlg_bezi = false
	riadok_dialogu.emit("", 0)


var _klik_strana := 0


## Dvojklik na tlačidlo, ktoré otvorí inú stránku menu: druhý klik by na nej trafil to, čo je náhodou pod myšou (napr. „Kapitoly“
## a hneď spustená kapitola). Taký klik sa zahodí. Rýchle klikanie na tej istej stránke ostáva, ako bolo.
func _druhy_klik_dvojkliku(e: InputEventMouseButton) -> bool:
	if menu == null or not menu.visible:
		_klik_strana = 0
		return false
	var s: int = hra.ovladac._podpis_strany()
	var iny: bool = e.double_click and _klik_strana != 0 and s != _klik_strana
	_klik_strana = s
	return iny


func _input(e: InputEvent) -> void:
	if _tv_caka:
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _druhy_klik_dvojkliku(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and _caka_klaves == "" \
			and (e.physical_keycode == KEY_F11 and not Klavesy.mapa.values().has(KEY_F11) or e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and e.alt_pressed):
		get_viewport().set_input_as_handled()
		hra.prepni_celu()
		var cb = menu.find_child("Prepinac_cela", true, false)
		if cb:
			cb.set_pressed_no_signal(bool(hra.nastavenia["cela"]))
		return
	if batoh_okno and batoh_okno.visible and e is InputEventKey and e.pressed and not e.echo:
		if Klavesy.je(e, "batoh") or e.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			zavri_batoh()
			return
		if Klavesy.je(e, "vyhodit") and _batoh_vyber != null and _batoh_vyber != "tester":
			get_viewport().set_input_as_handled()
			hra.sel = _batoh_vyber
			zavri_batoh()
			hra.vyhod()
			return
		if Klavesy.policko(e) >= 1 and _batoh_vyber != null:
			get_viewport().set_input_as_handled()
			hra.presun(_batoh_vyber, Klavesy.policko(e) - 1)
			_batoh_vyber = null
			_kresli_batoh()
			return
	# veľká mapa sa zavrie tým istým klávesom, ktorým sa otvorila, alebo klávesom Esc
	if _mapa_okno and _mapa_okno.visible and not menu.visible and not _dlg_bezi and e is InputEventKey and e.pressed and not e.echo \
			and (Klavesy.je(e, "mapa") or e.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		prepni_mapu()
		return
	if _caka_klaves != "" and not menu.visible:
		_caka_klaves = ""      # stránka s klávesmi sa medzitým zavrela (kamarát spustil kapitolu)
	if _caka_klaves != "" and e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		_priradi_klaves(e)
		return
	if _uvod:
		if e is InputEventKey and e.pressed and e.physical_keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_zavri_uvod()
		return
	# Esc v menu ide o krok späť (z pauzy do hry)
	if menu.visible and not _dlg_bezi and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		for bt in menu.find_children("*", "Button", true, false):
			if bt.has_meta("spat") and bt.is_visible_in_tree() and not bt.disabled:
				get_viewport().set_input_as_handled()
				bt.pressed.emit()
				return
	# Enter v menu stlačí hlavné (modré) tlačidlo, napr. „Pokračovať“.
	if menu.visible and not _dlg_bezi and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		for bt in menu.find_children("*", "Button", true, false):
			if bt.has_meta("hlavne") and bt.is_visible_in_tree() and not bt.disabled:
				get_viewport().set_input_as_handled()
				bt.pressed.emit()
				return
	if not _dlg_bezi:
		return
	var stlacil := false
	if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E, KEY_KP_ENTER] or Klavesy.je(e, "pouzit")):
		stlacil = true
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		stlacil = true
	if stlacil:
		get_viewport().set_input_as_handled()
		dalej.emit()



# --- dedina Lipovec: horný panel, mapa, malá mapka, zatmenie pri prechode ------------------
var mapa_b: Button
var _minimapa_ram: Control
var ciele_dediny = null      # karta „Čaká na teba“: ďalšia zákazka, vzdialenosť a smer
var _mapa_okno: PanelContainer
var _mapa_velka: Control
var _clona: ColorRect
var _clona_tw: Tween
var _nacitavanie: Control
var _ulohy_pred := true
var _hud_dedina := false


## Panel v dedine: bez inventára, úloh a sŕdc; pribudne mapa (tlačidlo, malá mapka v rohu).
func zacni_dedinu() -> void:
	nazov.text = "Lipovec"
	menu.visible = false
	hud.visible = true
	hud_dediny(true)
	if ciele_dediny == null:
		ciele_dediny = preload("res://skripty/ciele_dediny.gd").new()
		ciele_dediny.priprav(hra)
		hud.add_child(ciele_dediny)
	ciele_dediny.obnov()
	obnov_lampu()
	vyzva("")


func hud_dediny(zap: bool) -> void:
	if zap and mapa_b == null:
		_postav_mapy()
	if mapa_b == null or zap == _hud_dedina:
		return
	_hud_dedina = zap
	srdcia.get_parent().visible = not zap
	ulohy_b.visible = not zap
	rada_b.visible = not zap
	sel_panel.get_parent().visible = not zap
	if zap:
		_ulohy_pred = ulohy.visible
		ulohy.visible = false
	else:
		ulohy.visible = _ulohy_pred
	mapa_b.visible = zap
	_minimapa_ram.visible = zap
	if not zap and ciele_dediny:
		ciele_dediny.visible = false
	if not zap and _mapa_okno:
		_mapa_okno.visible = false


func _postav_mapy() -> void:
	var MK := preload("res://skripty/mapa_kresba.gd")
	mapa_b = _tlacidlo(JZ.t("Mapa"), Klavesy.nazov("mapa"), prepni_mapu)
	var hore := lampa_b.get_parent()
	hore.add_child(mapa_b)
	hore.move_child(mapa_b, lampa_b.get_index())
	# malá mapka vpravo hore (kruh, otáča sa podľa pohľadu)
	_minimapa_ram = Panel.new()
	var kr := StyleBoxFlat.new()
	kr.bg_color = Color(1, 1, 1, 1)
	kr.set_corner_radius_all(105)
	_minimapa_ram.add_theme_stylebox_override("panel", kr)
	_minimapa_ram.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_minimapa_ram.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimapa_ram.offset_left = -224
	_minimapa_ram.offset_right = -14
	_minimapa_ram.offset_top = 64
	_minimapa_ram.offset_bottom = 274
	_minimapa_ram.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_minimapa_ram)
	var mm := MK.new()
	mm.mala = true
	mm.hra = hra
	mm.set_anchors_preset(Control.PRESET_FULL_RECT)
	mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimapa_ram.add_child(mm)
	var okraj := Panel.new()
	var ok := StyleBoxFlat.new()
	ok.bg_color = Color(0, 0, 0, 0)
	ok.border_color = Color(0.95, 0.93, 0.88, 0.85)
	ok.set_border_width_all(3)
	ok.set_corner_radius_all(105)
	okraj.add_theme_stylebox_override("panel", ok)
	okraj.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	okraj.offset_left = -224
	okraj.offset_right = -14
	okraj.offset_top = 64
	okraj.offset_bottom = 274
	okraj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimapa_ram.visibility_changed.connect(func(): okraj.visible = _minimapa_ram.visible)
	hud.add_child(okraj)
	# veľká mapa (kláves Mapa)
	_mapa_okno = PanelContainer.new()
	_mapa_okno.add_theme_stylebox_override("panel", styl(Color(0.07, 0.08, 0.1, 0.97), 16, Color(1, 1, 1, 0.12)))
	_mapa_okno.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mapa_okno.offset_left = 40
	_mapa_okno.offset_right = -40
	_mapa_okno.offset_top = 40
	_mapa_okno.offset_bottom = -40
	_mapa_okno.visible = false
	add_child(_mapa_okno)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_mapa_okno.add_child(v)
	var hl := HBoxContainer.new()
	v.add_child(hl)
	var t := _label("Lipovec", 30, INK)
	t.add_theme_font_override("font", NADPIS)
	hl.add_child(t)
	var med := Control.new()
	med.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.add_child(med)
	hl.add_child(_tl_maly(JZ.t("Zavrieť"), prepni_mapu))
	_mapa_velka = MK.new()
	_mapa_velka.hra = hra
	_mapa_velka.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mapa_velka.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mapa_velka.presun.connect(func(kap: int):
		prepni_mapu()
		hra.presun_k_domu(kap))
	v.add_child(_mapa_velka)
	if _clona:
		move_child(_clona, -1)


func prepni_mapu() -> void:
	if not hra.v_dedine:
		return
	if mapa_b == null:
		_postav_mapy()
	_mapa_okno.visible = not _mapa_okno.visible
	if _mapa_okno.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if hra.hrac:
			hra.hrac.aktivny = false
	else:
		if hra.hrac:
			hra.hrac.aktivny = true
		hra.zachyt_mys()


## Čierna clona pri prechode (dvere → dedina → dom).
func zatmi(cas: float) -> void:
	_clona_pripravena()
	_clona.visible = true
	if _clona_tw:
		_clona_tw.kill()       # ešte sa rozjasňovalo po predchádzajúcom prechode
	var tw := create_tween()
	_clona_tw = tw
	tw.tween_property(_clona, "color:a", 1.0, max(0.01, cas))
	# nečaká sa na „finished“: zrušená animácia by ho nikdy neposlala a hra by ostala čierna
	while tw.is_valid() and tw.is_running():
		await get_tree().process_frame


## Za tmou sa niečo načítava: názov miesta a bežiaci prúd ("" = skryť).
func nacitavam(miesto: String) -> void:
	_clona_pripravena()
	if miesto != "":
		if _clona_tw:
			_clona_tw.kill()
		_clona.visible = true
		_clona.color.a = 1.0
		move_child(_clona, -1)
	_nacitavanie.ukaz(miesto)


func rozjasni(cas: float) -> void:
	if _clona == null:
		return
	if _clona_tw:
		_clona_tw.kill()
	if cas <= 0.0:
		_clona.color.a = 0.0
		_clona.visible = false
		return
	var tw := create_tween()
	_clona_tw = tw
	tw.tween_property(_clona, "color:a", 0.0, cas)
	tw.tween_callback(func(): _clona.visible = false)


func _clona_pripravena() -> void:
	if _clona:
		return
	_clona = ColorRect.new()
	_clona.color = Color(0, 0, 0, 0)
	_clona.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clona.visible = false
	add_child(_clona)
	_nacitavanie = preload("res://skripty/nacitavanie.gd").new()
	_clona.add_child(_nacitavanie)

