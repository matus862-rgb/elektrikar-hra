extends SceneTree
## Kamarát v hre pre dvoch: jeho poloha prichádza 10-krát za sekundu a nie celkom pravidelne. Keď ide rovnomerne,
## musí sa rovnomerne hýbať aj u mňa (predtým každú desatinu sekundy poskočil a spomalil).
var h
class Pozorovatel extends Node:
	var co: Node3D
	var body: Array = []
	func _process(_d: float) -> void:
		if is_instance_valid(co): body.append(co.global_position)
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
	var fps := roundi(1.0 / root.get_process_delta_time())
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var V := 2.6
	var odosli := func(t: float):
		h.siet._poloha({"t": "p", "x": 1.0, "z": 2.0 - V * clampf(t - 0.5, 0.0, 1.3), "h": 0.0, "y": 0.0, "pi": 0.0, "c": 0, "s": "", "o": "", "k": h.kap_i})
	odosli.call(0.0)
	var poz := Pozorovatel.new()
	poz.process_priority = 1000
	root.add_child(poz)
	poz.co = h.siet.avatar
	# správy: odoslané presne po 0,1 s, doručené s meškaním 30 až 70 ms
	var fronta: Array = []
	for i in range(1, 26): fronta.append([i * 0.1 + r.randf_range(0.03, 0.07), i * 0.1])
	var t := 0.0
	while t < 2.4:
		while not fronta.is_empty() and fronta[0][0] <= t:
			odosli.call(fronta.pop_front()[1])
		await _sn(1)
		t += 1.0 / fps
	poz.set_process(false)
	var v: Array = []
	for i in range(1, poz.body.size()): v.append((poz.body[i] - poz.body[i - 1]).length() * fps)
	# ustálená chôdza: od 0,4 s po začiatku po koniec pohybu
	var usek: Array = v.slice(int(0.95 * fps), int(1.75 * fps))
	var s := 0.0; var mn := 99.0; var mx := 0.0
	for x in usek: s += x; mn = minf(mn, x); mx = maxf(mx, x)
	s /= usek.size()
	var konc: Vector3 = poz.body[-1]
	var dosiel := absf(konc.z - (2.0 - V * 1.3)) < 0.02
	# zaseknutie spojenia: 1,2 s nič, potom všetko naraz – postava nesmie cúvať ani preskočiť mimo cesty
	poz.body.clear()
	poz.set_process(true)
	await _sn(int(1.2 * fps))
	for i in 12: h.siet._poloha({"t": "p", "x": 1.0, "z": konc.z - i * 0.1, "h": 0.0, "y": 0.0, "pi": 0.0, "c": 0, "s": "", "o": "", "k": h.kap_i})
	await _sn(fps)
	var cuva := 0
	for i in range(1, poz.body.size()):
		if poz.body[i].z > poz.body[i - 1].z + 0.0005: cuva += 1
	dosiel = dosiel and cuva == 0 and absf(poz.body[-1].z - (konc.z - 1.1)) < 0.02
	print("KPL HOTOVO snímok=", fps, " rýchlosť=", snappedf(s, 0.01), " od ", snappedf(mn, 0.01), " do ", snappedf(mx, 0.01), " došiel=", dosiel, " zle=", 0 if dosiel and mx - mn < V * 0.25 and absf(s - V) < 0.3 else 1)
	quit()
