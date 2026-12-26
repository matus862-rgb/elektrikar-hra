extends RefCounted
## Nabíjanie obecného elektromobilu: kábel s dvoma zástrčkami typu 2 medzi nástennou nabíjačkou a autom.

const TV := preload("res://skripty/tvary.gd")
const PR := preload("res://skripty/pristroje.gd")
const AU := preload("res://skripty/auto.gd")
const ZASUVKA := Vector3(0, -0.055, 0.112)       # kde má zásuvku nabíjačka (v jej súradniciach)


## Kábel od nabíjačky d k autu; vráti uzol, ktorý stačí zmazať, keď sa auto odpojí. Všetko v súradniciach m.
static func kabel(m: Node3D, d: Node3D, auto_: Node3D) -> Node3D:
	var g := Node3D.new()
	g.name = "NabijaciKabel"
	m.add_child(g)
	var do_m := m.global_transform.affine_inverse()
	var a: Vector3 = do_m * (d.global_transform * ZASUVKA)
	var b: Vector3 = do_m * (auto_.global_transform * AU.PORT)
	var na: Vector3 = (do_m.basis * (d.global_transform.basis * Vector3(0, 0, 1))).normalized()
	var nb: Vector3 = (do_m.basis * (auto_.global_transform.basis * Vector3(0, 0, -1))).normalized()
	var ka := _zastrcka(g, a, na)
	var kb := _zastrcka(g, b, nb)
	# kábel spadne od nabíjačky na zem, spraví slučku a vystúpi k autu
	var z1 := Vector3(a.x, 0.019, a.z) + na * 0.36
	var z2 := Vector3(b.x, 0.019, b.z) + nb * 0.34
	var bok := (z2 - z1).cross(Vector3.UP).normalized()
	var str_ := (z1 + z2) * 0.5
	var body := [ka, ka + na * 0.07 - Vector3(0, 0.1, 0), Vector3(a.x, 0.42, a.z) + na * 0.17, z1,
		str_ + bok * 0.2 + (z1 - z2) * 0.05, z2 + bok * 0.24, z2 + nb * 0.02,
		Vector3(b.x, 0.2, b.z) + nb * 0.24, kb + nb * 0.05 - Vector3(0, 0.09, 0), kb]
	var hladke: Array = []
	for i in body.size() - 1:
		var p0: Vector3 = body[maxi(i - 1, 0)]
		var p1: Vector3 = body[i]
		var p2: Vector3 = body[i + 1]
		var p3: Vector3 = body[mini(i + 2, body.size() - 1)]
		for j in 7:
			var q := p1.cubic_interpolate(p2, p0, p3, j / 7.0)
			q.y = maxf(q.y, 0.012)
			hladke.append(q)
	hladke.append(body[-1])
	PR.drot(g, hladke, 0.0088, TV.plast(0x2c6e3d, 0.5, 0.25), 9)
	return g


## Zástrčka typu 2: hlavica v zásuvke, zahnutá rukoväť. Vráti bod, z ktorého vychádza kábel.
static func _zastrcka(g: Node3D, p: Vector3, von: Vector3) -> Vector3:
	var u := Node3D.new()
	g.add_child(u)
	u.position = p
	u.basis = Basis.looking_at(-von, Vector3.UP)      # +Z uzla = von zo zásuvky
	var cierna := TV.plast(0x1b1d20, 0.5, 0.25)
	var x90 := Vector3(PI / 2, 0, 0)
	TV.lathe(u, [[0.0, 0.0], [0.0285, 0.0], [0.0305, 0.004], [0.0305, 0.022], [0.026, 0.028], [0.0235, 0.05], [0.022, 0.085], [0.0, 0.088]], cierna, Vector3.ZERO, x90, 28)
	var r := TV.rb(u, 0.036, 0.034, 0.1, 0.014, cierna, Vector3(0, -0.02, 0.112))
	r.rotation.x = 0.5
	TV.rb(u, 0.018, 0.006, 0.034, 0.003, TV.plast(0x2f9a50, 0.4, 0.4), Vector3(0, 0.0235, 0.055))
	TV.lathe(u, [[0.0, 0.0], [0.0145, 0.0], [0.0105, 0.03], [0.0, 0.03]], cierna, Vector3(0, -0.044, 0.152), Vector3(PI / 2 + 0.7, 0, 0), 16)
	return p + von * 0.166 - Vector3(0, 0.055, 0)


## Auto dá vedieť, že sa nabíja: pri zásuvke pomaly pulzuje zelené svetielko.
static func svetielko(auto_: Node3D, ide: bool) -> void:
	var s: MeshInstance3D = auto_.get_node_or_null("Nabija")
	if s == null:
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.05, 0.16, 0.08)
		mt.roughness = 0.25
		mt.emission = Color(0.1, 1.0, 0.4)
		s = TV.rb(auto_, 0.3, 0.008, 0.004, 0.0035, mt, AU.PORT + Vector3(0, 0.041, 0.017))
		s.name = "Nabija"
	var m: StandardMaterial3D = s.material_override
	if bool(s.get_meta("ide", false)) == ide:
		return
	s.set_meta("ide", ide)
	if s.has_meta("tw") and s.get_meta("tw") is Tween and s.get_meta("tw").is_valid():
		s.get_meta("tw").kill()
	m.emission_enabled = ide
	if ide and s.is_inside_tree():
		var tw := s.create_tween().set_loops()
		tw.tween_property(m, "emission_energy_multiplier", 3.2, 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(m, "emission_energy_multiplier", 0.7, 0.9).set_trans(Tween.TRANS_SINE)
		s.set_meta("tw", tw)
