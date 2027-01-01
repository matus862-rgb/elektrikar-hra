extends SceneTree
## Debny, skrinky, kufríky, materiál aj nálezy musia stáť presne na tom, na čom ležia: nesmú visieť ani byť zapustené
## (najviac 1 cm). Porovnáva skutočné tvary, nie kolízie. --domy=1,2
var h
var troj := {}
func _sn(n: int) -> void:
	for i in n:
		if h and h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	await _sn(60)
	var domy: Array = range(17)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--domy="): domy = Array(a.get_slice("=", 1).split(",")).map(func(x): return int(x) - 1)
	var zle := 0
	var spolu := 0
	for k in domy:
		h.spusti(k, false)
		while h._spustam or not h.v_kapitole: await _sn(1)
		await _sn(30)
		var veci: Array = []
		for m in h.miestnost.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree() or m.skin != null or str(m.name).begins_with("Tien"): continue
			var t = troj.get(m.mesh)
			if t == null:
				t = m.mesh.generate_triangle_mesh()
				troj[m.mesh] = t
			if t: veci.append([m, t, m.global_transform * m.get_aabb(), m.global_transform.affine_inverse()])
		var skus := {}
		for id in h.miestnost.kontajnery: skus[h.miestnost.kontajnery[id]["g"]] = str(id) + " " + h.miestnost.kontajnery[id]["druh"]
		for c in h.klik:
			if c["druh"] in ["predmet", "navnada"]: skus[c["uzol"]] = str(c.get("t", "nález"))
		for g in skus:
			spolu += 1
			var bb: AABB = h._obrys_spocitaj(g)
			if h.k.get("env") == "garden" and bb.position.y < 0.05 and bb.position.y > -0.05: continue      # tráva
			var naj := -INF
			for bx in [-0.8, -0.4, 0.0, 0.4, 0.8]:
				for bz in [-0.8, -0.4, 0.0, 0.4, 0.8]:
					var p := Vector3(bb.get_center().x + bx * bb.size.x * 0.5, bb.position.y + minf(0.15, bb.size.y * 0.5 + 0.02), bb.get_center().z + bz * bb.size.z * 0.5)
					for q in veci:
						if g == q[0] or g.is_ancestor_of(q[0]) or not q[2].grow(0.001).intersects_segment(p, p + Vector3.DOWN * 1.5): continue
						if skus.keys().any(func(x): return x != g and not x in h.miestnost.kontajnery.values().map(func(y): return y["g"]) and x.is_ancestor_of(q[0])): continue      # iná voľná vec vedľa
						var r = q[1].intersect_segment(q[3] * p, q[3] * (p + Vector3.DOWN * 1.5))
						if not r.is_empty(): naj = maxf(naj, (q[0].global_transform * (r["position"] as Vector3)).y)
			var roz := bb.position.y - naj
			if absf(roz) > 0.01:
				zle += 1
				print("STOJA ZLE dom %d %s pri %s: %s o %.3f m" % [k + 1, skus[g], bb.get_center().snappedf(0.01), "visí" if roz > 0.0 else "je zapustené", absf(roz)])
	print("STOJA HOTOVO vecí=", spolu, " zle=", zle)
	quit()
