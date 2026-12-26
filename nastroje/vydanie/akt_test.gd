extends SceneTree
## Skúška aktualizácie z menu proti akt_server.py: godot --headless --path godot --script akt_test.gd -- priečinok_inštalácie port
func _init() -> void:
	await process_frame
	var a = load("res://skripty/aktualizacia.gd").new()
	root.add_child(a)
	var ar := OS.get_cmdline_user_args()
	a._hra_dir = ar[0]
	a._godot_dir = ar[0] + "/godot"
	a.manifest_url = "http://127.0.0.1:%s/manifest.json" % ar[1]
	a._http = HTTPRequest.new()
	a.add_child(a._http)
	var t := Time.get_ticks_msec()
	await a.skontroluj()
	print("AKT po kontrole: ", a.stav, " verzia=", a.verzia, " veľkosť=", a.velkost)
	if a.stav == "dostupna":
		var naj := [0, 0]
		a.zmena.connect(func(): naj[0] = maxi(naj[0], a.stiahnute); naj[1] += 1)
		a.spusti()
		while a.stav == "stahujem":
			await process_frame
		print("AKT koniec: ", a.stav, " | ", a.sprava, " | ", snappedf((Time.get_ticks_msec() - t) / 1000.0, 0.1), " s, naj=", naj[0], "/", a.velkost)
	if a.stav != "hotovo":
		quit()      # inak sa hra po chvíli ukončí sama
