extends SceneTree
## Tvary počítané v polia.gd musia byť rovnaké ako tie, ktoré robí engine. Spúšťa sa cez --script.
var P
var zle := 0
var n := 0


func rovnake(co: String, a0: Array, b: Array) -> void:
	n += 1
	var a := a0.duplicate(true)
	for i in Mesh.ARRAY_MAX:
		var x = a[i]
		var y = b[i]
		var px: int = 0 if x == null else x.size()
		var py: int = 0 if y == null else y.size()
		if px != py:
			zle += 1
			print("POL %s: pole %d má %d, engine %d" % [co, i, px, py])
			return
		for j in px:
			if i == Mesh.ARRAY_NORMAL:      # (karta drží normály vždy s dĺžkou 1)
				x[j] = x[j].normalized()
				y[j] = y[j].normalized()
			var d: float = absf(x[j] - y[j]) if (x[j] is float or x[j] is int) else (x[j] - y[j]).length()
			var smie := 0.0 if i == Mesh.ARRAY_INDEX else (0.0004 if i in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT] else 0.00001)
			if d > smie:
				zle += 1
				print("POL %s: pole %d prvok %d je %s, engine %s" % [co, i, j, x[j], y[j]])
				return


func _initialize() -> void:
	P = load("res://skripty/polia.gd")
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var tvary: Array = []
	for i in 40:
		var b := BoxMesh.new()
		b.size = Vector3(r.randf_range(0.001, 5), r.randf_range(0.001, 5), r.randf_range(0.001, 5))
		tvary.append(b)
	for i in 60:
		var c := CylinderMesh.new()
		c.top_radius = 0.0 if i % 9 == 0 else r.randf_range(0.001, 2)
		c.bottom_radius = 0.0 if i % 11 == 1 else r.randf_range(0.001, 2)
		c.height = r.randf_range(0.001, 4)
		c.radial_segments = r.randi_range(4, 40)
		c.rings = r.randi_range(0, 6)
		c.cap_top = r.randf() < 0.8
		c.cap_bottom = r.randf() < 0.8
		tvary.append(c)
	for i in 40:
		var s := SphereMesh.new()
		s.radius = r.randf_range(0.001, 2)
		s.height = r.randf_range(0.001, 4)
		s.radial_segments = r.randi_range(4, 40)
		s.rings = r.randi_range(1, 20)
		s.is_hemisphere = r.randf() < 0.3
		tvary.append(s)
	for i in 30:
		var p: PlaneMesh = PlaneMesh.new() if i % 2 == 0 else QuadMesh.new()
		p.size = Vector2(r.randf_range(0.001, 5), r.randf_range(0.001, 5))
		p.subdivide_width = r.randi_range(0, 5)
		p.subdivide_depth = r.randi_range(0, 5)
		p.center_offset = Vector3(r.randf(), r.randf(), r.randf()) if i % 3 == 0 else Vector3.ZERO
		if i % 2 == 0:
			p.orientation = (i / 2) % 3 as PlaneMesh.Orientation
		tvary.append(p)
	for i in 20:
		var t := TorusMesh.new()
		t.inner_radius = r.randf_range(0.001, 1)
		t.outer_radius = t.inner_radius + r.randf_range(0.001, 1)
		t.rings = r.randi_range(3, 40)
		t.ring_segments = r.randi_range(3, 20)
		tvary.append(t)
	var pred: int = P.citani
	for m in tvary:
		rovnake(m.get_class(), P.body(m), m.surface_get_arrays(0))
		# zlučovanie: rovnaký výsledok z oboch zdrojov
		var tr := Transform3D(Basis.from_euler(Vector3(r.randf(), r.randf(), r.randf())).scaled(Vector3(r.randf_range(0.5, 2), 1, 1)), Vector3(r.randf(), 2, 3))
		var a := SurfaceTool.new()
		a.begin(Mesh.PRIMITIVE_TRIANGLES)
		a.append_from(P.ako_siet(m), 0, tr)
		a.append_from(P.ako_siet(m), 0, Transform3D.IDENTITY)
		var b := SurfaceTool.new()
		b.begin(Mesh.PRIMITIVE_TRIANGLES)
		b.append_from(m, 0, tr)
		b.append_from(m, 0, Transform3D.IDENTITY)
		var h: ArrayMesh = P.hotovo(a)
		rovnake("zlúčené " + m.get_class(), h.surface_get_arrays(0), b.commit().surface_get_arrays(0))
		if h.surface_get_format(0) != b.commit().surface_get_format(0):
			zle += 1
			print("POL iný formát ", m.get_class())
		var ph: Array = P.body(h).duplicate(true)
		ph[Mesh.ARRAY_TANGENT] = null
		var gh := h.surface_get_arrays(0)
		gh[Mesh.ARRAY_TANGENT] = null
		rovnake("hotovo " + m.get_class(), ph, gh)
	if P.citani != pred:
		zle += 1
		print("POL čítalo sa z karty ", P.citani - pred, "×")
	var hm: ArrayMesh = P.z_poli(P.kvader(Vector3.ONE))
	var kopia: Array = P.polia(hm)
	kopia[Mesh.ARRAY_VERTEX][0] = Vector3(9, 9, 9)
	kopia[Mesh.ARRAY_TANGENT] = null
	if P.body(hm)[Mesh.ARRAY_VERTEX][0] == Vector3(9, 9, 9) or P.body(hm)[Mesh.ARRAY_TANGENT] == null:
		zle += 1
		print("POL kópia prepísala pamätané body")
	P.uprac()
	if hm.has_meta(P.META):
		zle += 1
		print("POL upratovanie nič nespravilo")
	print("POL HOTOVO porovnaní=", n, " zle=", zle)
	quit()
