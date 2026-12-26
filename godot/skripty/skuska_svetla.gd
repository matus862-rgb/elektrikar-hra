extends RefCounted
## Skúška (--svetla_test): na starom počítači (OpenGL) osvetlí jednu sieť len obmedzený počet lámp a naraz sa kreslí
## tiež len obmedzený počet. Vypíše siete, na ktoré dosiahne lámp viac, a koľko lámp v scéne svieti.

static func spusti(h) -> void:
	var lim := int(ProjectSettings.get_setting("rendering/limits/opengl/max_lights_per_object", 8))
	var celkom := int(ProjectSettings.get_setting("rendering/limits/opengl/max_renderable_lights", 32))
	var lampy := [[], []]
	for l in h.get_tree().root.find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D or not l.is_visible_in_tree() or l.light_energy <= 0.001:
			continue
		lampy[1 if l is SpotLight3D else 0].append([l, l.global_transform * l.get_aabb()])
	var zle := []
	for mi in h.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi is Label3D:
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		var n := [0, 0]
		for t in 2:
			for q in lampy[t]:
				if q[1].intersects(bb):
					n[t] += 1
		if maxi(n[0], n[1]) > lim:
			zle.append([maxi(n[0], n[1]), str(mi.name), bb.size.snapped(Vector3.ONE * 0.1), n])
	zle.sort_custom(func(a, b): return a[0] > b[0])
	print("TEST SVETLA bodové=%d kužeľové=%d (najviac %d naraz), sietí nad %d lámp: %d %s" % [lampy[0].size(), lampy[1].size(), celkom, lim, zle.size(), zle.slice(0, 12)])
