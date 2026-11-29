extends Node3D
## Hlavný uzol hry: menu, načítanie kapitoly, hráč, horná lišta.

const Miestnost := preload("res://skripty/miestnost.gd")
const Hrac := preload("res://skripty/hrac.gd")

var kapitoly: Array = []
var miestnost
var hrac
var ui: CanvasLayer
var menu: Control
var hud: Control
var nazov: Label
var vyzva: Label
var ciel = null
var argy := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		argy[p[0]] = p[1] if p.size() > 1 else "1"
	var f := FileAccess.open("res://data/kapitoly.json", FileAccess.READ)
	kapitoly = JSON.parse_string(f.get_as_text())
	_ui()
	if argy.has("kapitola"):
		await spusti(int(argy["kapitola"]) - 1)
		if argy.has("pozicia"):
			var c: PackedFloat64Array = PackedFloat64Array(Array(argy["pozicia"].split(",")).map(func(x): return float(x)))
			hrac.umiestni(Vector3(c[0], 0, c[2]), c[3])
			hrac.pitch = c[4]
			hrac._otoc()
		if argy.has("snimka"):
			for i in 30:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(argy["snimka"])
			print("SNIMKA ", argy["snimka"])
			get_tree().quit()
	else:
		ukaz_menu()


func _ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	# menu
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(menu)
	var pozadie := ColorRect.new()
	pozadie.color = Color(0.04, 0.05, 0.07, 0.92)
	pozadie.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(pozadie)
	var stlpec := VBoxContainer.new()
	stlpec.set_anchors_preset(Control.PRESET_CENTER)
	stlpec.custom_minimum_size = Vector2(520, 0)
	stlpec.position = Vector2(-260, -330)
	stlpec.add_theme_constant_override("separation", 8)
	menu.add_child(stlpec)
	var t := Label.new()
	t.text = "Elektrikár"
	t.add_theme_font_size_override("font_size", 64)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stlpec.add_child(t)
	var st := Label.new()
	st.text = "Noc v Lipovci – nová verzia (vo vývoji)"
	st.add_theme_color_override("font_color", Color(0.95, 0.8, 0.2))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stlpec.add_child(st)
	for i in kapitoly.size():
		var b := Button.new()
		b.text = "Kapitola %d · %s" % [i + 1, kapitoly[i]["short"]]
		b.custom_minimum_size.y = 38
		b.pressed.connect(func(): spusti(i))
		stlpec.add_child(b)
	var k := Button.new()
	k.text = "Ukončiť hru"
	k.custom_minimum_size.y = 38
	k.pressed.connect(func(): get_tree().quit())
	stlpec.add_child(k)
	# horná lišta počas hry
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	nazov = Label.new()
	nazov.position = Vector2(20, 14)
	nazov.add_theme_font_size_override("font_size", 22)
	hud.add_child(nazov)
	var kriz := Label.new()
	kriz.text = "+"
	kriz.add_theme_font_size_override("font_size", 26)
	kriz.set_anchors_preset(Control.PRESET_CENTER)
	kriz.position = Vector2(-8, -18)
	hud.add_child(kriz)
	var pomoc := Label.new()
	pomoc.text = "W A S D – chôdza · Shift – beh · F – otvoriť · L – čelovka · Esc – menu"
	pomoc.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	pomoc.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pomoc.position = Vector2(20, -40)
	hud.add_child(pomoc)
	vyzva = Label.new()
	vyzva.set_anchors_preset(Control.PRESET_CENTER)
	vyzva.position = Vector2(-160, 30)
	vyzva.custom_minimum_size.x = 320
	vyzva.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vyzva.add_theme_font_size_override("font_size", 20)
	hud.add_child(vyzva)
	hud.visible = false


func _obrys(n: Node3D) -> AABB:
	var bb := AABB()
	var prvy := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.global_transform * mi.get_aabb()
		bb = b if prvy else bb.merge(b)
		prvy = false
	return bb


func _process(_dt: float) -> void:
	if not (hud.visible and miestnost and hrac):
		return
	var kam: Camera3D = hrac.kamera
	var od: Vector3 = kam.global_position
	var smer: Vector3 = -kam.global_transform.basis.z
	ciel = null
	var najblizsie := 2.3
	for id in miestnost.kontajnery:
		var c: Dictionary = miestnost.kontajnery[id]
		var bod = _obrys(c["g"]).grow(0.03).intersects_ray(od, smer)
		if bod != null and od.distance_to(bod) < najblizsie:
			najblizsie = od.distance_to(bod)
			ciel = c
	if ciel:
		vyzva.text = ("F – zavrieť" if ciel["otvoreny"] else "F – otvoriť")
	else:
		vyzva.text = ""


func _otvor(c: Dictionary) -> void:
	c["otvoreny"] = not c["otvoreny"]
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var o: bool = c["otvoreny"]
	match c["druh"]:
		"crate":
			tw.tween_property(c["veko"], "rotation:x", -1.62 if o else 0.0, 0.6)
		"tool":
			tw.tween_property(c["veko"], "rotation:x", -1.22 if o else 0.0, 0.5)
		_:
			tw.tween_property(c["veko"], "position:z", 0.38 if o else 0.0, 0.5)


func ukaz_menu() -> void:
	menu.visible = true
	hud.visible = false
	if hrac:
		hrac.aktivny = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func spusti(i: int) -> void:
	if miestnost:
		miestnost.queue_free()
		await get_tree().process_frame
	miestnost = Miestnost.new()
	miestnost.name = "Miestnost"
	add_child(miestnost)
	miestnost.postav(kapitoly[i])
	if not hrac:
		hrac = Hrac.new()
		add_child(hrac)
	hrac.umiestni(Vector3(0, 0, 1.8), 0.0)
	hrac.aktivny = true
	nazov.text = kapitoly[i]["name"]
	menu.visible = false
	hud.visible = true
	if not argy.has("snimka"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and hud.visible:
		ukaz_menu()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F and hud.visible and ciel:
		_otvor(ciel)
