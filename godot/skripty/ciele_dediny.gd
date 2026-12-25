extends PanelContainer
## Karta v dedine vľavo hore: ktorá zákazka je na rade, ako je ďaleko a ktorým smerom.
## Vedľajšia úloha má vlastný riadok, aby si ju hráč všimol, keď sa odomkne.

const JZ := preload("res://skripty/jazyk.gd")
const F7 := preload("res://pisma/Barlow-SemiBold.ttf")
const F8 := preload("res://pisma/Barlow-ExtraBold.ttf")
const FC := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")
const ZLTA := Color(1.0, 0.82, 0.12)
const CERVENA := Color(1.0, 0.42, 0.28)
const SVETLA := Color(0.949, 0.937, 0.910)
const SIVA := Color(0.655, 0.671, 0.694)
const VR := 44.0             # výška riadku

var hra
var _plocha: Control
var _nadpis: Label
var _ciele: Array = []       # [{kap, meno, spawn}]
var _cas := 0.0


func priprav(h) -> void:
	hra = h
	name = "CieleDediny"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.078, 0.086, 0.102, 0.86)
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 8
	add_theme_stylebox_override("panel", sb)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(10, 64)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	_nadpis = Label.new()
	_nadpis.add_theme_font_override("font", FC)
	_nadpis.add_theme_font_size_override("font_size", 19)
	_nadpis.add_theme_color_override("font_color", SVETLA)
	v.add_child(_nadpis)
	_plocha = Control.new()
	_plocha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plocha.draw.connect(_kresli)
	v.add_child(_plocha)
	visible = false


## Volá sa pri vstupe do dediny: čo je nové a ešte nie hotové (príbeh prvý, vedľajšie úlohy za ním).
func obnov() -> void:
	_ciele = []
	_cas = 0.0
	if hra == null or not hra.v_dedine or hra.miestnost == null or not ("stav_kapitol" in hra.miestnost):
		visible = false
		return
	for ved in [false, true]:
		for i in hra.kapitoly.size():
			if hra.je_vedlajsia(i) == ved and hra.miestnost.stav_kapitol.get(i, "") == "nova":
				_ciele.append({"kap": i, "ved": ved, "meno": JZ.t(str(hra.kapitoly[i].get("short", hra.kapitoly[i]["name"]))), "kde": hra.miestnost.pred_dverami(i)[0]})
	var pk: int = hra.miestnost.porucha_kap
	if pk >= 0:
		_ciele.append({"kap": pk, "ved": true, "por": true, "meno": JZ.t("Porucha: %s") % JZ.t(str(hra.kapitoly[pk]["short"])), "kde": hra.miestnost.pred_dverami(pk)[0]})
	visible = not _ciele.is_empty()
	if not visible:
		return
	_nadpis.text = JZ.t("Čaká na teba")
	var w := 0.0
	for c in _ciele:
		w = maxf(w, F7.get_string_size(c["meno"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x)
	_plocha.custom_minimum_size = Vector2(48.0 + w + 106.0, VR * _ciele.size())
	reset_size()


func _process(dt: float) -> void:
	if not visible or hra == null:
		return
	_cas -= dt
	if _cas <= 0.0:
		_cas = 0.05
		_plocha.queue_redraw()


func _kresli() -> void:
	if hra == null or hra.hrac == null or not is_instance_valid(hra.hrac):
		return
	var ja: Vector3 = hra.hrac.global_position
	var w := _plocha.size.x
	for i in _ciele.size():
		var c: Dictionary = _ciele[i]
		var y := VR * (i + 0.5)
		# značka ako na mape: číslo zákazky, pri vedľajšej úlohe blesk
		_plocha.draw_circle(Vector2(17, y), 16.0, Color(0, 0, 0, 0.55))
		var f: Color = CERVENA if c.has("por") else ZLTA
		_plocha.draw_circle(Vector2(17, y), 14.5, f)
		if c["ved"]:
			var s := PackedVector2Array()
			for q in [Vector2(3.0, -9.5), Vector2(-6.0, 1.8), Vector2(-0.8, 1.8), Vector2(-3.0, 9.5), Vector2(6.0, -1.8), Vector2(0.8, -1.8)]:
				s.append(Vector2(17, y) + q)
			_plocha.draw_colored_polygon(s, Color(0.08, 0.08, 0.08))
		else:
			var t := str(int(c["kap"]) + 1)
			var tw := F8.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			_plocha.draw_string(F8, Vector2(17 - tw / 2.0, y + 6.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.08, 0.08, 0.08))
		_plocha.draw_string(F7, Vector2(46, y + 6.5), c["meno"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, SVETLA)
		var d: Vector3 = c["kde"] - ja
		var m := Vector2(d.x, d.z).length()
		var mt := JZ.t("%d m") % int(round(m))
		var mw := F7.get_string_size(mt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_plocha.draw_string(F7, Vector2(w - 38 - mw, y + 6.0), mt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, SIVA)
		# šípka ukazuje smer vzhľadom na to, kam sa hráč pozerá (hore = rovno pred tebou)
		var u: float = wrapf(atan2(-d.x, -d.z) - float(hra.hrac.yaw), -PI, PI)
		var st := Vector2(w - 14, y)
		var sip := PackedVector2Array()
		for q in [Vector2(0, -12), Vector2(8.5, 9), Vector2(0, 4.5), Vector2(-8.5, 9)]:
			sip.append(st + q.rotated(-u))
		if m > 2.5:
			_plocha.draw_colored_polygon(sip, f)
		else:
			_plocha.draw_circle(st, 6.0, f)
