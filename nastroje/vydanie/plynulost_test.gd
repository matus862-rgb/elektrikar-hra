extends SceneTree
## Kamera sa pri chôdzi musí každú snímku posunúť o rovnaký kus, nech má hráč koľkokoľvek snímok za sekundu
## (pohyb sa počíta 120-krát za sekundu; bez vyrovnania robí obraz pri 100 snímkach malé skoky). Spúšťa sa s --fixed-fps.
var h
class Pozorovatel extends Node:      # číta kameru na konci snímky, teda tam, odkiaľ sa naozaj kreslí
	var kam: Camera3D
	var body: Array = []
	func _process(_d: float) -> void:
		if kam: body.append(kam.global_position)
func _sn(n: int) -> void:
	for i in n:
		if h and h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	await _sn(60)
	h.spusti(8, false)
	while h._spustam or not h.v_kapitole: await _sn(1)
	await _sn(150)
	h.ui.menu.visible = false; h.ui.hud.visible = true
	h.hrac.aktivny = true
	h.hrac.umiestni(Vector3(0, 0, 2.2), 0.0)
	Input.action_press("vpred")
	var fps := roundi(1.0 / root.get_process_delta_time())
	var poz := Pozorovatel.new()
	poz.process_priority = 1000
	root.add_child(poz)
	h.hrac.umiestni(Vector3(0, 0, 2.2), 0.0)
	await _sn(fps / 2)
	poz.kam = h.hrac.kamera
	await _sn(int(fps * 0.9))
	poz.set_process(false)
	var kroky: Array = []
	for i in range(1, poz.body.size()):
		var d: Vector3 = poz.body[i] - poz.body[i - 1]
		kroky.append(Vector2(d.x, d.z).length() * fps)
	Input.action_release("vpred")
	var s := 0.0; var mn := 99.0; var mx := 0.0
	for x in kroky: s += x; mn = minf(mn, x); mx = maxf(mx, x)
	s /= kroky.size()
	print("PLY HOTOVO snímok=", fps, " rýchlosť=", snappedf(s, 0.01), " m/s, po snímkach od ", snappedf(mn, 0.01), " do ", snappedf(mx, 0.01), " zle=", 0 if s > 0.5 and mx - mn < s * 0.12 else 1)
	quit()
