extends Control
## Načítacia obrazovka pri prechode dedina ↔ dom: názov miesta a tri žily, po hnedej beží prúd.
## Ukáže sa až po chvíľke, aby pri rýchlom prechode neblikla.

const FAREBNE := [Color(0.627, 0.384, 0.176), Color(0.239, 0.486, 0.941)]
const PE_Z := Color(0.184, 0.659, 0.29)
const PE_ZL := Color(0.945, 0.824, 0.125)
const PISMO := preload("res://pisma/BarlowCondensed-SemiBold.ttf")
const DLZKA := 260.0

var miesto := ""
var _cas := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func ukaz(co: String) -> void:
	if co != "" and not visible:
		_cas = 0.0
	miesto = co
	visible = co != ""
	queue_redraw()


func _process(dt: float) -> void:
	if visible:
		_cas += minf(dt, 0.1)
		queue_redraw()


func _draw() -> void:
	var a := clampf((_cas - 0.25) / 0.35, 0.0, 1.0)
	if a <= 0.0:
		return
	var od := Vector2(56.0, size.y - 74.0)
	draw_string(PISMO, od + Vector2(0, -16), miesto, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.949, 0.937, 0.910, a))
	for i in 2:
		draw_line(od + Vector2(0, i * 7.0), od + Vector2(DLZKA, i * 7.0), Color(FAREBNE[i], a), 3.0, true)
	for i in int(DLZKA / 10.0):
		draw_line(od + Vector2(i * 10.0, 14.0), od + Vector2(minf(DLZKA, i * 10.0 + 10.0), 14.0), Color(PE_Z if i % 2 == 0 else PE_ZL, a), 3.0)
	# prúd: svetlý bod so slabnúcou stopou beží po hnedej žile
	var x := fposmod(_cas * 230.0, DLZKA + 90.0)
	for j in 14:
		var xj := x - j * 5.0
		if xj >= 0.0 and xj <= DLZKA:
			draw_circle(od + Vector2(xj, 0), 3.4 - j * 0.16, Color(1.0, 0.93, 0.72, a * (1.0 - j / 14.0)))
