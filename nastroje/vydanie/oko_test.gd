extends SceneTree
## Oko hráča nesmie byť vo vnútri veci ani tak blízko povrchu, že by cez ňu videl (predná rovina kamery je 3 cm).
## Každé miesto v dome, kam sa dá dôjsť, v stoji, v čupe a na vrchole skoku. --domy=1,2,3
var h
var troj := {}
func _sn(n: int) -> void:
	for i in n:
		if h and h.ui and h.ui._dlg_bezi: h.ui.dalej.emit()
		await process_frame
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	h = root.get_child(-1)
	for i in 60: await process_frame
	var domy: Array = range(17)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--domy="): domy = Array(a.get_slice("=", 1).split(",")).map(func(x): return int(x) - 1)
	var smery: Array = []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x or y or z: smery.append(Vector3(x, y, z).normalized())
	var vsetko := 0
	for k in domy:
		h.spusti(k, false)
		while h._spustam or not h.v_kapitole: await _sn(1)
		await _sn(60)
		await h._mapa_pohybu(h.hrac.global_position)
		var veci: Array = []
		for m in h.miestnost.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree() or m.skin != null or h.hrac.is_ancestor_of(m): continue
			if h.klient and h.klient.is_ancestor_of(m): continue
			var t = troj.get(m.mesh)
			if t == null:
				t = m.mesh.generate_triangle_mesh()
				troj[m.mesh] = t
			if t == null: continue
			var mat = m.get_active_material(0)
			if mat is BaseMaterial3D and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and mat.albedo_color.a < 0.5: continue
			veci.append([m, t, m.global_transform * m.get_aabb(), m.global_transform.affine_inverse()])
		var nalez := {}
		var miest := 0
		for b in h._dosiahnut:
			for v in [1.62, 1.1, 2.17]:
				var oko := Vector3(b.x * h.BUNKA, v, b.y * h.BUNKA)
				miest += 1
				for q in veci:
					if not q[2].grow(0.07).has_point(oko): continue
					var lo: Vector3 = q[3] * oko
					var blizko := false
					var zadna := 0
					for s in smery:
						var r = q[1].intersect_segment(lo, q[3] * (oko + s * 0.062))
						if not r.is_empty(): blizko = true
					if not blizko and q[2].has_point(oko):
						for s in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
							var d: Vector3 = (q[3].basis * s).normalized()
							var r2 = q[1].intersect_ray(lo, d)
							if not r2.is_empty() and (r2["normal"] as Vector3).dot(d) > 0.0: zadna += 1
					if blizko or zadna >= 5:
						var m: Node = q[0]
						var c := str(m.name)
						var p := m.get_parent()
						while p and p != h.miestnost and c.length() < 60:
							c = str(p.name) + "/" + c
							p = p.get_parent()
						c = RegEx.create_from_string("@?([A-Za-z0-9]+)@[0-9]+").sub(c, "$1", true)
						var kl := "%s %s" % ["pri povrchu" if blizko else "VNÚTRI", c]
						if not nalez.has(kl): nalez[kl] = [0, {}, oko, m.mesh.resource_path.get_file(), q[2].size.snappedf(0.01)]
						nalez[kl][0] += 1
						nalez[kl][1][v] = nalez[kl][1].get(v, 0) + 1
		for n in nalez: print("OKO dom ", k + 1, " ", nalez[n][0], "× ", n, " výšky=", nalez[n][1], " napr. ", nalez[n][2], " ", nalez[n][3], " veľkosť ", nalez[n][4])
		vsetko += nalez.size()
		print("OKO dom ", k + 1, " hotovo miest=", miest, " vecí=", veci.size(), " nálezov=", nalez.size())
	print("OKO HOTOVO nálezov=", vsetko)
	quit()
