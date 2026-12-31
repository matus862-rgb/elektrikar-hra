extends SceneTree
## Zákazník stojí tesne pri hráčovi: jeho ruka so svetlom nesmie trčať do záberu bez neho, vyzerala by ako tretia ruka hráča.
## Pre každého zákazníka: hráč okolo neho v 12 smeroch, 0,56 a 0,75 m, pohľad do 16 strán a troch výšok.
var h
func _sn(n: int) -> void:
	for i in n:
		if h and h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 60: await process_frame
	var spolu := 0
	var zle := 0
	var domy: Array = [4, 6, 12]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--domy="): domy = Array(a.get_slice("=", 1).split(",")).map(func(x): return int(x) - 1)
	for k in domy:
		h.spusti(k, false)
		while h._spustam or not h.v_kapitole: await _sn(1)
		await _sn(120)
		h.ui.menu.visible = false
		var kl = h.klient
		if kl == null or kl.drzak == null: continue
		var moje := 0
		var vsetky := 0
		var najblizsie := 9.0
		h.hrac.set_physics_process(false)
		h.hrac.set_process(false)
		for vz in [0.56, 0.75]:
			for u in 12:
				var uh := TAU * u / 12.0
				h.hrac.global_position = kl.global_position + Vector3(sin(uh) * vz, 0, cos(uh) * vz)
				await _sn(110)
				var kam: Camera3D = h.hrac.kamera
				var ruka: Vector3 = kl.drzak.global_position
				var hlava: Vector3 = kl.hlava.global_position + Vector3(0, 0.1, 0)
				var hrud: Vector3 = kl.global_position + Vector3(0, 1.25, 0)
				najblizsie = minf(najblizsie, kam.global_position.distance_to(ruka))
				var stara := kam.global_transform
				for y in 16:
					for p in [0.0, -0.45, -0.8]:
						kam.global_transform = Transform3D(Basis.from_euler(Vector3(p, TAU * y / 16.0, 0)), stara.origin)
						vsetky += 1
						if kam.is_position_in_frustum(ruka) and not kam.is_position_in_frustum(hlava) and not kam.is_position_in_frustum(hrud) and kam.global_position.distance_to(ruka) < 0.75: moje += 1
				kam.global_transform = stara
		h.hrac.set_physics_process(true)
		h.hrac.set_process(true)
		spolu += vsetky
		zle += moje
		print("CRU dom ", k + 1, " ", kl.drzi, " záberov s cudzou rukou ", moje, " z ", vsetky, " najbližšie k oku ", snappedf(najblizsie, 0.01), " m")
	var podiel := 100.0 * zle / maxi(1, spolu)      # pred opravou 2,8 %
	print("CRU HOTOVO podiel=", snappedf(podiel, 0.01), " % zle=", 0 if podiel < 0.6 else 1)
	quit()
