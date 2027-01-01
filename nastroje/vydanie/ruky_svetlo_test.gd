extends SceneTree
## Ruky a vec v nich musia byť osvetlené aj tesne pri stene (v skutočnosti sú vtedy za ňou a jej tieň by ich začiernil).
## Každá vec: je celá na vrstve rúk, hlavná čelovka (s tieňmi) na ňu nesvieti, vlastný lúč áno, a miesto, na ktorom sa
## jej svetlo počíta, je bližšie, než hráča pustí stena (0,28 m).
var h
var zle := 0
func _sn(n: int) -> void:
	for i in n:
		if h and h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
func chyba(t: String) -> void:
	zle += 1
	print("RUKY CHYBA ", t)
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	await _sn(60)
	h.spusti(8, false)
	while h._spustam or not h.v_kapitole: await _sn(1)
	await _sn(100)
	var hr = h.hrac
	var vrstva: int = load("res://skripty/ruky.gd").VRSTVA
	var priblizenie: float = hr.PRIBLIZ
	for s in ["ruky", "ruky_potlac"]:
		var kod := FileAccess.get_file_as_string("res://shadery/%s.gdshader" % s)
		if kod != "" and not kod.contains("LIGHT_VERTEX = mix(vec3(0.0, 0.1, 0.16), VERTEX, %s)" % str(priblizenie)): chyba("tieňovač %s počíta svetlo inak než hrac.gd" % s)
	if absf(pow(priblizenie, hr.celovka.spot_attenuation) - hr.JAS_NA_RUKACH) > 0.002: chyba("jas na rukách nesedí s priblížením")
	if not hr.celovka.position.is_equal_approx(Vector3(0, 0.1, 0.16)): chyba("čelovka je inde než v tieňovači")
	var veci := 0
	var naj := 0.0
	for t in h.IT:
		h.inv[t] = 1
		h.metre[t] = 20.0
		h.sel = t
		h.ui.obnov()
		hr.umiestni(Vector3(0.7, 0, -2.65), 0.0)
		await _sn(45)
		var inv: Transform3D = hr.kamera.global_transform.affine_inverse()
		for g in hr.ruky.find_children("*", "GeometryInstance3D", true, false):
			if not g.is_visible_in_tree(): continue
			veci += 1
			if g.layers != vrstva: chyba("%s: %s nie je na vrstve rúk" % [t, g.name])
			if hr.celovka.light_cull_mask & g.layers or not (hr._cel_ruky.light_cull_mask & g.layers): chyba("%s: %s svieti naň nesprávny lúč" % [t, g.name])
			if g is MeshInstance3D and g.mesh and g.skin == null:
				naj = maxf(naj, -(inv * g.global_transform * g.get_aabb()).position.z)
	var kde := (naj + 0.16) * priblizenie - 0.16
	if kde > 0.28: chyba("svetlo sa počíta až %.2f m pred okom" % kde)
	if hr._cel_ruky.shadow_enabled: chyba("lúč na ruky má tiene")
	# pri rozhovore sa čelovka stlmí: ruky s ňou
	hr._cel_sila = 0.5
	await _sn(3)
	if absf(hr._cel_ruky.light_energy / hr.celovka.light_energy - hr.JAS_NA_RUKACH) > 0.001: chyba("stlmená čelovka svieti na ruky inak")
	hr.celovka.visible = false
	await _sn(1)
	if hr._cel_ruky.is_visible_in_tree(): chyba("vypnutá čelovka ďalej svieti na ruky")
	hr.celovka.visible = true
	print("RUKY HOTOVO vecí=", veci, " najďalej=", snappedf(naj, 0.01), " svetlo=", snappedf(kde, 0.01), " zle=", zle)
	quit()
