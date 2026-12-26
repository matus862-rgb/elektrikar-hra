extends RefCounted
## Skúška (--zakrytie_test): či namontovaný prístroj na stene nezakrýva obklad, nábytok, záves či iná vec.
## Z očí hráča pred prístrojom sa vyšlú lúče na sieť bodov prístroja; bod je zakrytý, keď lúč narazí na niečo iné skôr.

static func spusti(h) -> void:
	var zle := []
	for m in h.k["mounts"]:
		var d: Node3D = h.namontovane.get(m["id"])
		if d == null or m.get("wall", "") == "ceil":
			continue
		var n: Vector3 = {"back": Vector3(0, 0, 1), "left": Vector3(1, 0, 0), "right": Vector3(-1, 0, 0)}[m["wall"]]
		var bok := Vector3(0, 1, 0).cross(n)
		var bb: AABB = h._obrys_spocitaj(d)
		var svoje := _siete(d, [])
		# čo je v priestore medzi očami a prístrojom
		var c := bb.get_center()
		var oblast := bb.merge(AABB(c + n * 0.75 - bok * 0.4, Vector3.ZERO)).merge(AABB(c + n * 0.75 + bok * 0.4, Vector3.ZERO)).expand(Vector3(c.x, 1.62, c.z) + n * 0.75)
		var cudzie := []
		for x in _siete(h.miestnost, [d]):
			if oblast.intersects(x[0].global_transform * x[0].get_aabb()):
				cudzie.append(x)
		var spolu := 0
		var zakryte := 0
		var kym := {}
		var sir := absf(bb.size.dot(bok.abs())) * 0.46
		var vys := bb.size.y * 0.46
		for os: float in [-0.35, 0.0, 0.35]:
			var oko: Vector3 = Vector3(c.x, 1.62, c.z) + n * 0.7 + bok * os
			for i in 7:
				for j in 7:
					var ciel: Vector3 = c - n * absf(bb.size.dot(n.abs())) * 0.5 + bok * sir * (i / 3.0 - 1.0) + Vector3(0, vys * (j / 3.0 - 1.0), 0)
					var od := _prvy(svoje, oko, ciel)
					if od[0] > 90.0:
						continue
					spolu += 1
					var ine := _prvy(cudzie, oko, ciel)
					if ine[0] < od[0] - 0.0008:
						zakryte += 1
						kym[ine[1]] = int(kym.get(ine[1], 0)) + 1
		if spolu > 0 and float(zakryte) / spolu > 0.12:
			zle.append("%s %d%% %s" % [m["id"], 100 * zakryte / spolu, kym])
	print("TEST ZAKRYTIE dom=%d zle=%d %s" % [h.kap_i + 1, zle.size(), zle])


static func _siete(koren: Node, okrem: Array) -> Array:
	var o := []
	for x in koren.find_children("*", "MeshInstance3D", true, false):
		var u: Node = x
		var von := false
		while u != null and u != koren:
			if u in okrem or str(u.name).begins_with("Spotrebic_") or u.is_in_group("kabel") or u.is_in_group("klient"):
				von = true
				break
			u = u.get_parent()
		if von or not x.is_visible_in_tree() or x.mesh == null or x.skin != null:
			continue
		var mt: Material = x.get_active_material(0)
		if mt is BaseMaterial3D and mt.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			continue
		o.append([x, null])
	return o


## [vzdialenosť, meno] prvého zásahu
static func _prvy(siete: Array, a: Vector3, b: Vector3) -> Array:
	var naj := 99.0
	var kto := ""
	for x in siete:
		var mi: MeshInstance3D = x[0]
		var inv := mi.global_transform.affine_inverse()
		if mi.get_aabb().grow(0.0005).intersects_segment(inv * a, inv * b) == null:
			continue
		if x[1] == null:
			x[1] = mi.mesh.generate_triangle_mesh()
		if x[1] == null:
			continue
		var r: Dictionary = x[1].intersect_segment(inv * a, inv * b)
		if r.is_empty():
			continue
		var l := a.distance_to(mi.global_transform * (r["position"] as Vector3))
		if l < naj:
			naj = l
			kto = "%s/%s" % [mi.get_parent().name, mi.name]
	return [naj, kto]
