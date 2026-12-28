extends SceneTree
# Načítavanie modelov na pozadí nesmie siahať na materiály, ktoré práve dokončuje hlavné vlákno (hra by občas spadla pri prvom
# spustení po inštalácii alebo aktualizácii). Vlákno 40 s rozbaľuje modely skutočnou funkciou hry, hlavné vlákno mení materiály.
var Z
var stop := false
var pocet := 0

func praca() -> void:
	var ids := ["hasiaci_pristroj", "vypinac_4", "zasuvka_3", "balik_sena", "jug_01"]
	while not stop:
		Z._nacitaj_model(ids[pocet % ids.size()])
		pocet += 1

func _initialize() -> void:
	Z = load("res://skripty/zdroje.gd")
	Z._ma_displej = 0      # nič neodkladať na disk, rozbaľovať stále dookola
	Z.koren()
	var moje := []
	for i in 300:
		moje.append(StandardMaterial3D.new())
	var v := Thread.new()
	v.start(praca)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000:
		await process_frame
		for x in moje:
			x.uv1_triplanar = not x.uv1_triplanar
		Z.uprac()
	stop = true
	while v.is_alive():
		RenderingServer.force_sync()
		OS.delay_msec(1)
	v.wait_to_finish()
	print("VLAKNA rozbalených modelov %d" % pocet)
	quit()
