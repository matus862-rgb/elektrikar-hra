extends SceneTree
## Čakáreň hry s kamarátom hovorí pravdu: zlý kód, plná hra, bez internetu (--mpserver=… na zatvorenom porte = --bez_netu).
var h
func _ms(ms: int) -> void:
	var c := Time.get_ticks_msec()
	while Time.get_ticks_msec() - c < ms: await process_frame
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 300: await process_frame
	var zle := 0
	var net := not OS.has_environment("BEZ_NETU")
	h.ui.ukaz_online(h.kapitoly)
	for i in 10: await process_frame
	var pole: LineEdit = h.ui.menu.find_children("*", "LineEdit", true, false)[0]
	for t in [["AB", "", "Kód hry má päť znakov"], ["qqqqq", "V hre s kódom QQQQQ zatiaľ nikto nie je", ""], ["PLNA2", "", "je hra plná"]]:
		if t[0] == "PLNA2" and net:
			for i in 2:
				var w := WebSocketPeer.new()
				w.connect_to_url("ws://%s/r/PLNA2?h=cudzi%d" % [h.siet.SERVER, i])
				set_meta("w%d" % i, w)
				for j in 40: w.poll(); await _ms(20)
		h.ui.oznam_panel.visible = false
		h.ui.oznam_l.text = ""
		pole.text = t[0]
		pole.text_submitted.emit(t[0])
		for i in 150:
			await _ms(20)
			for j in 2:
				if has_meta("w%d" % j): get_meta("w%d" % j).poll()
		var stav: String = h.ui.menu.find_children("*", "Label", true, false).map(func(l): return l.text).filter(func(x): return x.contains("kód") or x.contains("Kód") or x.contains("Pripájam")).reduce(func(a, b): return a + " # " + b, "")
		var ma: String = t[1] + t[2]
		if not net and t[0] != "AB": ma = "Server pre hru s kamarátom neodpovedá"
		var ok: bool = (stav + h.ui.oznam_l.text).contains(ma) and not stav.contains("Pripájam sa")
		if not ok: zle += 1
		print("CAK ", t[0], " ok=", ok, " oznam=", h.ui.oznam_l.text, " stav=", stav.left(130), " kod=", h.siet.kod)
	h.siet.odpoj()
	h.ui.oznam_l.text = ""
	for b in h.ui.menu.find_children("*", "Button", true, false):
		if b.text.begins_with("1 ·"): b.pressed.emit(); break
	await _ms(3000)
	var ok2: bool = h.siet.kod != "" and (h.ui.oznam_l.text.contains("neodpovedá") != net)
	print("CAK založenie ok=", ok2, " oznam=", h.ui.oznam_l.text, " kod=", h.siet.kod != "")
	if not ok2: zle += 1
	print("CAK HOTOVO zle=", zle)
	quit()
