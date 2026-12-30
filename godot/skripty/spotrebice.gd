extends RefCounted
## Spotrebiče pri zásuvkách: keď zásuvka naozaj ide, niečo sa v izbe rozsvieti či rozbehne – lampička na linke, kanvica,
## lampa nad ponkom, nočné svetielko v škôlke. Kým prúd nejde, zástrčka leží vedľa.

const TV := preload("res://skripty/tvary.gd")
const PR := preload("res://skripty/pristroje.gd")
const POR := preload("res://skripty/porucha.gd")

## kapitola (od 0) → čo je pri ktorej zásuvke; p = miesto v izbe
const KDE := {
	1: [{"z": "s1", "druh": "lampicka", "p": Vector3(-1.24, 0.91, -2.74)}, {"z": "s2", "druh": "kanvica", "p": Vector3(2.3, 0.91, -2.68)}],
	3: [{"z": "pz", "druh": "cerpadlo", "p": Vector3(1.64, 0.024, -2.47)}],
	4: [{"z": "pz", "druh": "girlanda", "p": Vector3(1.8, 0, 0.9)}],
	5: [{"z": "s1", "druh": "reproduktor", "p": Vector3(2.74, 0, -2.5)}],
	7: [{"z": "s1", "druh": "ponk", "p": Vector3(-0.72, 1.52, -2.985)}],
	8: [{"z": "s1", "druh": "akvarium", "p": Vector3(3.76, 0, -0.45)}],
	9: [{"z": "s1", "druh": "kanvica", "p": Vector3(-3.1, 0.91, -2.68)}, {"z": "s2", "druh": "chladnicka", "p": Vector3(2.02, 0.99, -2.93)}],
	10: [{"z": "pz", "druh": "infra", "p": Vector3(2.0, 1.45, -2.35)}],
	11: [{"z": "s1", "druh": "mesiacik", "p": Vector3.ZERO}],
	13: [{"z": "pz", "druh": "tabula", "p": Vector3.ZERO}],
	12: [{"z": "pz", "druh": "vysavac", "p": Vector3(-3.55, 0, -0.1)}],
}

var h                    # hra
var _s: Array = []       # postavené spotrebiče


func _init(hra) -> void:
	h = hra


## Je zásuvka pod prúdom a všetko okolo nej v poriadku?
func ide(id: String) -> bool:
	var c = h.el.obvod_zariadenia(id)
	return c != null and h.svieti and (h.el.zivy(c) if h.porucha.is_empty() else POR.funguje(h, id))


func nova_izba() -> void:
	_s = []
	for x in KDE.get(h.kap_i, []):
		var m: Dictionary = {}
		for q in h.k["mounts"]:
			if q["id"] == x["z"]:
				m = q
		if m.is_empty():
			continue
		var g := Node3D.new()
		g.name = "Spotrebic_" + str(x["z"])
		h.miestnost.add_child(g)
		var von: Vector3 = {"back": Vector3(0, 0, 1), "left": Vector3(1, 0, 0), "right": Vector3(-1, 0, 0)}[m["wall"]]
		var zas: Vector3 = h.Miestnost.wpos(m) + von * h.miestnost.povrch_v(m)
		var s := {"id": x["z"], "druh": x["druh"], "g": g, "ide": false, "svieti": [], "svetlo": null, "zas": zas, "von": von, "celo": 0.0452 if m["acc"] == "ip44" else (0.046 if h._na_povrchu(m) else 0.012)}
		match x["druh"]:
			"lampicka":
				_lampicka(s, x["p"])
			"kanvica":
				_kanvica(s, x["p"])
			"ponk":
				_nad_ponkom(s, x["p"])
			"mesiacik":
				_mesiacik(s)
			"cerpadlo":
				_cerpadlo(s, x["p"])
			"chladnicka":
				_chladnicka(s, x["p"])
			"tabula":
				_tabula(s)
			"girlanda":
				_girlanda(s, x["p"])
			"reproduktor":
				_reproduktor(s, x["p"])
			"akvarium":
				_akvarium(s, x["p"])
			"infra":
				_infra(s, x["p"])
			"vysavac":
				_vysavac(s, x["p"])
		_s.append(s)


## Zavolá sa pri každej zmene prúdu.
func ukaz() -> void:
	for s in _s:
		if not is_instance_valid(s["g"]):
			continue
		var on := ide(s["id"])
		if on == s["ide"]:
			continue
		s["ide"] = on
		for x in ["Vsunuta", "Volna"]:
			var u: Node3D = s["g"].get_node_or_null(x)
			if u:
				u.visible = on == (x == "Vsunuta")
		for m in s["svieti"]:
			if m is ShaderMaterial:
				m.set_shader_parameter("zap", 1.0 if on else 0.0)
			else:
				m.emission_enabled = on
		if s["svetlo"]:
			var l: Light3D = s["svetlo"]
			l.visible = true
			var tw: Tween = l.create_tween()
			tw.tween_property(l, "light_energy", float(l.get_meta("sila")) if on else 0.0, 0.25)
			if not on:
				tw.tween_callback(func(): l.visible = false)
		if on:
			h.zv.hraj("cvak", -14.0, 1.15)
		match s["druh"]:
			"kanvica":
				_var(s, on)
			"reproduktor":
				_hraj_polku(s, on)
			"vysavac":
				if on:
					h._hukot(s["uzol"], 1.8, 1.6)
			"chladnicka":
				var d: Node3D = s["g"].get_node_or_null("Displej")
				if d:
					d.visible = on
					if on:
						h._hukot(d, 0.9, 0.7)
			"akvarium":
				s["g"].get_node("Akvarium/Bubliny").visible = on
				if on:
					h._hukot(s["g"].get_node("Akvarium"), 0.35, 1.6)
			"mesiacik":
				var t: Node3D = s["g"].get_node("Teleso")
				t.visible = on
				if on:
					t.scale = Vector3.ONE * 0.2
					t.create_tween().tween_property(t, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- jednotlivé spotrebiče ----------------------------------------------------------------

func _svetlo(s: Dictionary, l: Light3D, sila: float, p: Vector3) -> void:
	l.light_color = Color(1.0, 0.83, 0.58)
	l.light_energy = 0.0
	l.light_specular = 0.3
	l.set_meta("sila", sila)
	l.visible = false
	l.position = p
	s["g"].add_child(l)
	s["svetlo"] = l


static func _ziari(farba: Color, svetlo: Color, sila: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farba
	m.roughness = 0.75
	m.emission = svetlo
	m.emission_energy_multiplier = sila
	return m


## Šnúra od spotrebiča k zásuvke a tá istá šnúra so zástrčkou odloženou vedľa.
func _snura(s: Dictionary, od: Vector3, body: Array, volny: Array) -> void:
	var g: Node3D = s["g"]
	var farba := TV.plast(int(s.get("snura", 0xe9e6df)), 0.55, 0.2)
	var a := Node3D.new()
	a.name = "Vsunuta"
	a.visible = false
	g.add_child(a)
	var kon: Vector3 = s["zas"] + s["von"] * float(s["celo"])      # telo zástrčky dosadne na zásuvku
	var u := _zastrcka(a, kon, s["von"], farba)
	PR.drot(a, _hladko([od] + body + [u + Vector3(0, -0.035, 0) + s["von"] * 0.012, u]), 0.0032, farba, 7)
	var b := Node3D.new()
	b.name = "Volna"
	g.add_child(b)
	var smer: Vector3 = volny[-1] - volny[-2]
	smer.y = 0.0
	PR.drot(b, _hladko([od] + volny), 0.0032, farba, 7)
	_zastrcka(b, volny[-1] + smer.normalized() * 0.047, -smer.normalized(), farba)


## Zástrčka kolíkmi do p, telo smerom von; vráti bod, z ktorého vychádza šnúra.
static func _zastrcka(g: Node3D, p: Vector3, von: Vector3, m: Material) -> Vector3:
	var u := Node3D.new()
	g.add_child(u)
	u.position = p
	u.basis = Basis.looking_at(-von, Vector3.UP)
	var x90 := Vector3(PI / 2, 0, 0)
	for k in [-1.0, 1.0]:
		TV.cy(u, 0.0023, 0.0023, 0.018, TV.kov(0xc9ccd0, 0.3), Vector3(k * 0.0095, 0, -0.009), x90, 8)
	TV.lathe(u, [[0.0, 0.0], [0.0185, 0.0], [0.0195, 0.003], [0.0195, 0.016], [0.013, 0.03], [0.0075, 0.042], [0.0055, 0.047], [0.0, 0.047]], m, Vector3.ZERO, x90, 22)
	return p + von * 0.047


static func _hladko(body: Array) -> Array:
	var o: Array = []
	for i in body.size() - 1:
		var p0: Vector3 = body[maxi(i - 1, 0)]
		var p3: Vector3 = body[mini(i + 2, body.size() - 1)]
		for j in 8:
			var q: Vector3 = (body[i] as Vector3).cubic_interpolate(body[i + 1], p0, p3, j / 8.0)
			# šnúra sa medzi dvoma bodmi nesmie prehnúť pod zem ani pod dosku linky
			q.y = clampf(q.y, minf(body[i].y, body[i + 1].y), maxf(body[i].y, body[i + 1].y))
			o.append(q)
	o.append(body[-1])
	return o


## Keramická lampička s látkovým tienidlom; vráti materiály, ktoré svietia, keď ide prúd.
static func lampicka(g: Node3D, p: Vector3, farba: int) -> Array:
	TV.lathe(g, [[0.0, 0.0], [0.068, 0.0], [0.07, 0.006], [0.05, 0.018], [0.016, 0.03], [0.014, 0.045], [0.031, 0.085], [0.036, 0.12], [0.022, 0.17], [0.009, 0.195], [0.008, 0.25], [0.0, 0.25]], TV.plast(farba, 0.18, 0.8), p, Vector3.ZERO, 32)
	var tien := _ziari(Color(0.93, 0.87, 0.74), Color(1.0, 0.72, 0.4), 0.4)
	tien.cull_mode = BaseMaterial3D.CULL_DISABLED
	var t := TV.lathe(g, [[0.118, 0.215], [0.119, 0.219], [0.074, 0.36], [0.073, 0.364]], tien, p, Vector3.ZERO, 36)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ziar := _ziari(Color(0.95, 0.93, 0.88), Color(1.0, 0.85, 0.6), 4.0)
	TV.lathe(g, [[0.0, 0.25], [0.012, 0.25], [0.026, 0.285], [0.024, 0.305], [0.0, 0.318]], ziar, p, Vector3.ZERO, 18).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return [tien, ziar]


## Stolová lampička na kuchynskej linke.
func _lampicka(s: Dictionary, p: Vector3) -> void:
	var g: Node3D = s["g"]
	s["svieti"] = lampicka(g, p, 0x2f5f86)
	var l := OmniLight3D.new()
	l.omni_range = 6.5
	l.omni_attenuation = 0.6     # mäkký prechod, aby stena pri tienidle nebola prepálená
	l.shadow_enabled = h.Miestnost.kvalita >= 2
	l.add_to_group("tiene_od_vysokej")
	l.light_size = 0.05
	_svetlo(s, l, 0.5, p + Vector3(0, 0.3, 0.02))
	l.light_specular = 0.04      # tienidlo zakrýva žiarovku – na doske sa nemá zrkadliť
	var z: Vector3 = s["zas"]
	var od := p + Vector3(0.06, 0.006, -0.03)
	_snura(s, od, [Vector3(p.x + 0.12, p.y + 0.004, p.z - 0.1), Vector3(z.x - 0.03, p.y + 0.03, z.z + 0.05), Vector3(z.x + 0.015, z.y - 0.12, z.z + 0.055)],
		[Vector3(p.x + 0.1, p.y + 0.004, p.z + 0.03), Vector3(p.x + 0.2, p.y + 0.004, p.z + 0.0), Vector3(p.x + 0.29, p.y + 0.0195, p.z + 0.05)])


## Stará elektrická kanvica (jej model už v kuchyni stojí): šnúra s vypínačom a kontrolkou, para.
func _kanvica(s: Dictionary, p: Vector3) -> void:
	var g: Node3D = s["g"]
	s["p"] = p
	var z: Vector3 = s["zas"]
	var k := signf(z.x - p.x)
	# prívodka na kolíkoch pri dne kanvice
	var bak := TV.plast(0x2a2522, 0.35, 0.6)
	var smer := Vector3(k * cos(0.35), 0, sin(0.35))
	var priv := p + smer * 0.105 + Vector3(0, 0.028, 0)
	var u := Node3D.new()
	g.add_child(u)
	u.position = priv
	u.basis = Basis.looking_at(smer, Vector3.UP)
	TV.rb(u, 0.046, 0.022, 0.04, 0.008, bak, Vector3(0, 0, -0.012))
	# vypínač na šnúre s červenou kontrolkou
	var vp := p + Vector3(k * 0.23, 0.009, 0.075)
	var v := Node3D.new()
	g.add_child(v)
	v.position = vp
	v.rotation.y = 0.12 * k
	TV.rb(v, 0.062, 0.018, 0.026, 0.007, bak, Vector3.ZERO)
	TV.rb(v, 0.016, 0.006, 0.012, 0.002, TV.plast(0xe9e6df, 0.4, 0.4), Vector3(-0.012, 0.0105, 0)).rotation.z = 0.22
	var led := _ziari(Color(0.42, 0.06, 0.05), Color(1.0, 0.12, 0.05), 1.8)
	TV.lathe(v, [[0.0045, 0.0], [0.0042, 0.002], [0.0025, 0.0036], [0.0, 0.004]], led, Vector3(0.013, 0.009, 0), Vector3.ZERO, 14)
	s["svieti"] = [led]
	var kus := TV.plast(0xe9e6df, 0.55, 0.2)
	var za := priv + smer * 0.03
	var dn := p.y + 0.004
	PR.drot(g, _hladko([za, Vector3(za.x + smer.x * 0.03, dn + 0.004, za.z + smer.z * 0.03), vp + Vector3(-k * 0.031, -0.004, 0.004 * k)]), 0.0032, kus, 7)
	var von := vp + Vector3(k * 0.031, -0.004, -0.004)
	_snura(s, von, [Vector3(z.x + k * 0.03, dn, z.z + 0.17), Vector3(z.x + k * 0.03, dn + 0.02, z.z + 0.07), Vector3(z.x + k * 0.008, z.y - 0.12, z.z + 0.055)],
		[von + Vector3(k * 0.05, -0.001, -0.02), von + Vector3(k * 0.1, -0.001, -0.06), von + Vector3(k * 0.13, 0.0145, -0.1)])


## Voda v kanvici chvíľu hreje, potom sa z nej parí a kanvica sama vypne.
func _var(s: Dictionary, on: bool) -> void:
	var g: Node3D = s["g"]
	for x in ["Para", "Zvuk"]:
		var stara: Node = g.get_node_or_null(x)
		if stara:
			g.remove_child(stara)
			stara.queue_free()
	if not on:
		return
	var zvuk := AudioStreamPlayer3D.new()
	zvuk.name = "Zvuk"
	zvuk.stream = load("res://zvuky/varenie.wav")
	zvuk.volume_db = -9.0
	zvuk.unit_size = 2.0
	zvuk.max_distance = 12.0
	zvuk.position = s["p"] + Vector3(0, 0.12, 0)
	g.add_child(zvuk)
	zvuk.play()
	var para := CPUParticles3D.new()
	para.name = "Para"
	# čiastočky, ktoré sa ešte nezačali hýbať, kreslí engine ako čierny kruh v mieste vzniku; preto sa celý
	# stĺpec pary predpočíta (preprocess) a odkryje sa až plynulým zosilnením
	para.preprocess = 2.7
	para.visible = false
	para.amount = 14
	para.lifetime = 2.6
	para.position = s["p"] + Vector3(0.0, 0.27, 0.0)
	para.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	para.emission_sphere_radius = 0.018
	para.direction = Vector3(0, 1, 0)
	para.spread = 12.0
	para.gravity = Vector3(0, 0.05, 0)
	para.initial_velocity_min = 0.1
	para.initial_velocity_max = 0.17
	para.angle_max = 360.0
	para.scale_amount_min = 0.7
	para.scale_amount_max = 1.2
	var kr := Curve.new()
	kr.add_point(Vector2(0, 0.35))
	kr.add_point(Vector2(1, 1.0))
	para.scale_amount_curve = kr
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.set_color(1, Color(1, 1, 1, 0.0))
	gr.add_point(0.2, Color(0.9, 0.92, 0.95, 0.2))
	para.color_ramp = gr
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var m := StandardMaterial3D.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 1, 1, 0.8))
	gg.set_color(1, Color(1, 1, 1, 0.0))
	gg.add_point(0.5, Color(1, 1, 1, 0.3))
	gt.gradient = gg
	m.albedo_texture = gt
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	q.material = m
	para.mesh = q
	para.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(para)
	var tw := para.create_tween()
	tw.tween_interval(5.0)
	m.albedo_color = Color(1, 1, 1, 0)
	tw.tween_callback(func():
		para.visible = true
		para.restart())
	tw.tween_property(m, "albedo_color:a", 1.0, 2.5)
	tw.tween_interval(8.3)
	tw.tween_callback(func():
		para.emitting = false
		h.zv.hraj("cvak", -16.0, 0.95)
		for x in s["svieti"]:
			x.emission_enabled = false)


## Kĺbová lampa na stene nad ponkom.
func _nad_ponkom(s: Dictionary, p: Vector3) -> void:
	var g: Node3D = s["g"]
	var zel := TV.plast(0x2c5a45, 0.3, 0.6)
	var kov := TV.kov(0xb9bdc2, 0.35)
	TV.rb(g, 0.07, 0.1, 0.014, 0.005, zel, p + Vector3(0, 0, 0.007))
	var a := p + Vector3(0, 0.02, 0.022)
	var b := a + Vector3(0.05, 0.17, 0.13)
	var c := b + Vector3(0.03, 0.05, 0.2)
	for u in [[a, b], [b, c]]:
		for k in [-0.008, 0.008]:
			PR.drot(g, [u[0] + Vector3(k, 0, 0), u[1] + Vector3(k, 0, 0)], 0.0032, kov, 6)
	for q in [a, b, c]:
		TV.cy(g, 0.012, 0.012, 0.03, zel, q, Vector3(0, 0, PI / 2), 14)
	# tienidlo mieri dole na ponk
	var hl := Node3D.new()
	g.add_child(hl)
	hl.position = c
	hl.rotation = Vector3(0.28, 0, 0)
	var vnutro := _ziari(Color(0.95, 0.94, 0.9), Color(1.0, 0.86, 0.62), 1.6)
	var telo := zel.duplicate()
	telo.cull_mode = BaseMaterial3D.CULL_DISABLED
	TV.lathe(hl, [[0.0, 0.012], [0.028, 0.008], [0.034, -0.02], [0.046, -0.045], [0.088, -0.11], [0.09, -0.115]], telo, Vector3.ZERO, Vector3.ZERO, 32).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	TV.lathe(hl, [[0.0, -0.05], [0.04, -0.052], [0.082, -0.11]], vnutro, Vector3.ZERO, Vector3.ZERO, 28).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ziar := _ziari(Color(0.95, 0.93, 0.88), Color(1.0, 0.85, 0.6), 5.0)
	TV.lathe(hl, [[0.0, -0.098], [0.02, -0.092], [0.027, -0.075], [0.014, -0.052], [0.0, -0.05]], ziar, Vector3.ZERO, Vector3.ZERO, 18).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s["svieti"] = [vnutro, ziar]
	var l := SpotLight3D.new()
	l.spot_range = 3.6
	l.spot_angle = 58.0
	l.spot_angle_attenuation = 0.8
	l.shadow_enabled = h.Miestnost.kvalita >= 2
	l.add_to_group("tiene_od_vysokej")
	l.rotation = Vector3(-PI / 2 + 0.28, 0, 0)
	l.spot_attenuation = 0.6
	_svetlo(s, l, 1.3, c + Vector3(0, -0.09, 0.02))
	var z: Vector3 = s["zas"]
	_snura(s, p + Vector3(-0.02, -0.05, 0.008), [Vector3(p.x - 0.06, p.y - 0.2, p.z + 0.012), Vector3((p.x + z.x) * 0.5, z.y - 0.02, p.z + 0.02), Vector3(z.x + 0.09, z.y - 0.13, z.z + 0.04), Vector3(z.x + 0.01, z.y - 0.1, z.z + 0.055)],
		[Vector3(p.x - 0.045, p.y - 0.15, p.z + 0.012), Vector3(p.x - 0.03, p.y - 0.26, p.z + 0.016), Vector3(p.x - 0.045, p.y - 0.36, p.z + 0.016)])


## Plochý tvar s danou hrúbkou (predok, zadok a boky).
static func _vytlac(obrys: PackedVector2Array, hrubka: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tr := Geometry2D.triangulate_polygon(obrys)
	for strana in [1.0, 0.0]:
		st.set_normal(Vector3(0, 0, 1 if strana > 0.5 else -1))
		for i in range(0, tr.size(), 3):
			var idx := [tr[i], tr[i + 1], tr[i + 2]]
			var a := obrys[idx[0]]
			var b := obrys[idx[1]]
			var c := obrys[idx[2]]
			if ((b - a).cross(c - a) > 0.0) == (strana > 0.5):
				idx.reverse()      # predná strana trojuholníka je v smere hodinových ručičiek
			for j in idx:
				st.add_vertex(Vector3(obrys[j].x, obrys[j].y, strana * hrubka))
	var plocha := 0.0
	for i in obrys.size():
		plocha += obrys[i].cross(obrys[(i + 1) % obrys.size()])
	for i in obrys.size():
		var a := obrys[i]
		var b := obrys[(i + 1) % obrys.size()]
		var n := (b - a).orthogonal().normalized() * (-1.0 if plocha < 0.0 else 1.0)
		st.set_normal(Vector3(n.x, n.y, 0))
		var q := [Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(b.x, b.y, hrubka), Vector3(a.x, a.y, hrubka)]
		if plocha < 0.0:
			q.reverse()
		for j in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(q[j])
	return preload("res://skripty/polia.gd").hotovo(st, true)


## Nočné svetielko v tvare mesiačika, zasunuté rovno do zásuvky.
func _mesiacik(s: Dictionary) -> void:
	var g: Node3D = s["g"]
	var t := Node3D.new()
	t.name = "Teleso"
	t.visible = false
	g.add_child(t)
	t.position = s["zas"] + s["von"] * 0.03
	t.basis = Basis.looking_at(-(s["von"] as Vector3), Vector3.UP)
	TV.rb(t, 0.05, 0.05, 0.026, 0.01, TV.plast(0xf4f2ec, 0.4, 0.3), Vector3(0, 0, 0.013))
	var mm := _ziari(Color(1.0, 0.92, 0.66), Color(1.0, 0.74, 0.32), 0.75)
	var kruh := PackedVector2Array()
	var n := 28
	for i in n + 1:      # vonkajší oblúk
		var u := lerpf(-2.2, 2.2, i / float(n))
		kruh.append(Vector2(cos(u + PI) * 0.052, sin(u + PI) * 0.052))
	var od: Vector2 = kruh[-1]
	var do_: Vector2 = kruh[0]
	var str_ := Vector2(0.021, 0)
	var r2 := od.distance_to(str_)
	var u0 := (od - str_).angle()
	var u1 := (do_ - str_).angle()
	if u1 > u0:
		u1 -= TAU
	for i in range(1, n):      # vnútorný oblúk späť
		var u := lerpf(u0, u1, i / float(n))
		kruh.append(str_ + Vector2(cos(u), sin(u)) * r2)
	TV.mi(t, _vytlac(kruh, 0.012), mm, Vector3(0, 0.012, 0.03)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s["svieti"] = [mm]
	var l := OmniLight3D.new()
	l.omni_range = 2.6
	l.omni_attenuation = 0.8
	_svetlo(s, l, 0.3, s["zas"] + s["von"] * 0.12 + Vector3(0, 0.03, 0))


## Žiarovky na šnúre: každá pomaly pulzuje svojím tempom; kým nejde prúd, sú to len tmavé sklíčka.
static func _ziarovky(g: Node3D, body: Array, farby: Array, r: float, jas: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back;
uniform float zap = 0.0;
uniform float jas = 2.0;
varying flat float faza;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	faza = fract(sin(dot(w, vec3(12.9, 78.2, 37.7))) * 437.5) * 6.283;
}
void fragment() {
	float p = 0.82 + 0.18 * sin(TIME * 1.6 + faza);
	ALBEDO = COLOR.rgb * mix(0.35, 0.8, zap);
	ROUGHNESS = 0.15;
	EMISSION = COLOR.rgb * jas * p * zap;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("jas", jas)
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.6
	sm.radial_segments = 10
	sm.rings = 6
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sm
	mm.instance_count = body.size()
	for i in body.size():
		mm.set_instance_transform(i, Transform3D(Basis(), body[i]))
		mm.set_instance_color(i, farby[i % farby.size()])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	return m


## Svetelná reťaz po obvode altánku na dvore (na jarmok).
func _girlanda(s: Dictionary, p: Vector3) -> void:
	var g: Node3D = s["g"]
	var cier := TV.plast(0x1c2a20, 0.6, 0.1)
	var b := Basis(Vector3.UP, 0.2)
	var roh := func(x: float, z: float, y: float) -> Vector3: return p + b * Vector3(x, 0, z) + Vector3(0, y, 0)
	var stlpy := [roh.call(-1.29, -1.09, 2.27), roh.call(1.29, -1.09, 2.27), roh.call(1.29, 1.09, 2.27), roh.call(-1.29, 1.09, 2.27)]
	var ziar: Array = []
	for i in 4:
		var a: Vector3 = stlpy[i]
		var c: Vector3 = stlpy[(i + 1) % 4]
		for pol in 2:
			# medzi stĺpmi visí reťaz v dvoch oblúkoch
			var z1 := a.lerp(c, pol * 0.5)
			var z2 := a.lerp(c, (pol + 1) * 0.5)
			var body: Array = []
			for j in 13:
				var u := j / 12.0
				body.append(z1.lerp(z2, u) + Vector3(0, -0.17 * 4.0 * u * (1.0 - u), 0))
				if j % 3 == 1 or j == 6:
					ziar.append(body[-1] + Vector3(0, -0.03, 0))
			PR.drot(g, body, 0.003, cier, 6)
	for z in ziar:
		TV.cy(g, 0.008, 0.008, 0.022, cier, z + Vector3(0, 0.022, 0), Vector3.ZERO, 8)
	s["svieti"] = [_ziarovky(g, ziar, [Color(1.0, 0.72, 0.36)], 0.0155, 2.6)]
	var l := OmniLight3D.new()
	l.omni_range = 5.0
	l.omni_attenuation = 0.8
	_svetlo(s, l, 0.55, p + Vector3(0, 1.95, 0))
	# prívod: dole po stĺpe a po zemi k zásuvke na plote
	var dole: Vector3 = roh.call(-1.265, -1.02, 0.012)
	PR.drot(g, [stlpy[0], dole + Vector3(0, 2.18, 0), dole + Vector3(0, 1.2, 0), dole + Vector3(0, 0.03, 0)], 0.0042, cier, 7)
	var z: Vector3 = s["zas"]
	var cesta := [Vector3(-0.4, 0.008, 0.02), Vector3(-1.5, 0.008, 0.2), Vector3(-2.5, 0.008, 0.75)]
	_snura(s, dole, cesta + [Vector3(z.x + 0.3, 0.01, z.z + 0.1), Vector3(z.x + 0.07, 0.12, z.z + 0.02)],
		cesta + [Vector3(z.x + 0.75, 0.008, z.z + 0.15), Vector3(z.x + 0.5, 0.0195, z.z + 0.2)])


## Akvárium na školskej chodbe: rybičky, rastliny a kamene; pod prúdom svieti trubica v kryte a filter bublá.
func _akvarium(s: Dictionary, p: Vector3) -> void:
	var g: Node3D = s["g"]
	var n := Node3D.new()
	n.name = "Akvarium"
	g.add_child(n)
	n.position = p
	n.rotation.y = -PI / 2          # čelo do chodby, zadnou stranou k stene
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	# skrinka s dvierkami
	var dr: Material = h.miestnost.foto("oak_veneer_01", Vector2(1.6, 1.6), Color(0.86, 0.72, 0.55))
	var tm := TV.mat(0x1b1c1e, 0.7)
	TV.rb(n, 0.98, 0.06, 0.4, 0.004, tm, Vector3(0, 0.03, -0.01))
	TV.rb(n, 1.02, 0.66, 0.42, 0.006, dr, Vector3(0, 0.39, 0))
	for sx in [-0.253, 0.253]:
		TV.rb(n, 0.496, 0.62, 0.018, 0.005, dr, Vector3(sx, 0.39, 0.216))
		TV.cy(n, 0.011, 0.009, 0.024, TV.kov(0xb9bdc2, 0.3), Vector3(sx * 0.18, 0.42, 0.236), Vector3(PI / 2, 0, 0), 18)
	TV.rb(n, 1.06, 0.028, 0.45, 0.005, dr, Vector3(0, 0.734, 0.005))
	# nádrž
	var W := 0.96
	var V := 0.46
	var L := 0.37
	var y0 := 0.752
	var sklo := StandardMaterial3D.new()
	sklo.albedo_color = Color(0.75, 0.9, 0.86, 0.08)
	sklo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sklo.roughness = 0.03
	sklo.metallic_specular = 0.7
	for q in [[W, V, 0.006, 0, L / 2], [0.006, V, L, -W / 2, 0], [0.006, V, L, W / 2, 0]]:
		TV.bx(n, Vector3(q[0], q[1], q[2]), sklo, Vector3(q[3], y0 + V / 2, q[4]))
	var pozadie := StandardMaterial3D.new()
	pozadie.albedo_color = Color(0.03, 0.12, 0.2)
	pozadie.roughness = 0.5
	pozadie.emission = Color(0.02, 0.14, 0.26)
	pozadie.emission_energy_multiplier = 0.7
	TV.bx(n, Vector3(W, V, 0.004), pozadie, Vector3(0, y0 + V / 2, -L / 2 - 0.002))
	for x in [-1.0, 1.0]:      # silikónové rohy
		for z in [-1.0, 1.0]:
			TV.bx(n, Vector3(0.007, V, 0.007), tm, Vector3(x * W / 2, y0 + V / 2, z * L / 2))
	TV.rb(n, W + 0.02, 0.018, L + 0.02, 0.004, tm, Vector3(0, y0 + 0.004, 0))
	var voda := StandardMaterial3D.new()
	voda.albedo_color = Color(0.12, 0.42, 0.45, 0.16)
	voda.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	voda.roughness = 0.05
	voda.render_priority = -1
	voda.cull_mode = BaseMaterial3D.CULL_DISABLED
	TV.bx(n, Vector3(W - 0.014, V - 0.07, L - 0.014), voda, Vector3(0, y0 + 0.012 + (V - 0.07) / 2, 0))
	# piesok s kôpkou, kamene, črepník ako úkryt
	var pies := TV.mat(0xb89c6c, 0.95)
	TV.rb(n, W - 0.014, 0.05, L - 0.014, 0.012, pies, Vector3(0, y0 + 0.032, 0))
	var kam := SphereMesh.new()
	kam.radial_segments = 14
	kam.rings = 8
	for q in [[-0.3, 0.06, 0.055], [-0.22, -0.03, 0.04], [-0.36, -0.05, 0.045], [0.33, 0.08, 0.035], [0.27, 0.11, 0.022]]:
		var x := TV.mi(n, kam, TV.mat([0x5d5f60, 0x77705f, 0x4b4f55][rng.randi() % 3], 0.85), Vector3(q[0], y0 + 0.06, q[1]), Vector3(rng.randf(), rng.randf() * 6.0, 0))
		x.scale = Vector3(q[2] * 2.4, q[2] * 1.7, q[2] * 2.0)
	var crep := TV.mat(0xa4532f, 0.9)
	crep.cull_mode = BaseMaterial3D.CULL_DISABLED
	TV.lathe(n, [[0.035, 0.0], [0.05, 0.085], [0.057, 0.085], [0.057, 0.1], [0.05, 0.1]], crep, Vector3(0.2, y0 + 0.085, -0.03), Vector3(PI / 2 - 0.1, 0.5, 0), 22)
	# vodné rastliny: dlhé listy, ktoré sa jemne vlnia
	var zel := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float k = UV.y * UV.y;
	VERTEX.x += sin(TIME * 0.9 + UV.x * 40.0 + VERTEX.y * 9.0) * 0.014 * k;
	VERTEX.z += cos(TIME * 0.7 + UV.x * 31.0) * 0.01 * k;
}
void fragment() {
	ALBEDO = COLOR.rgb * mix(0.55, 1.15, UV.y);
	ROUGHNESS = 0.6;
	BACKLIGHT = vec3(0.12, 0.2, 0.04);
}
"""
	zel.shader = sh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for trs in [[-0.42, -0.11, 13, 0.34, 0x3f7a2a], [-0.1, -0.13, 11, 0.3, 0x5a8f2f], [0.42, -0.1, 14, 0.35, 0x3a6f34], [0.08, 0.02, 9, 0.12, 0x7da23a], [-0.45, 0.09, 8, 0.16, 0x8a3b33], [0.12, -0.14, 9, 0.27, 0x2f6a3a]]:
		for i in trs[2]:
			var u := rng.randf() * TAU
			var o := Vector3(trs[0] + cos(u) * 0.028, y0 + 0.05, trs[1] + sin(u) * 0.022)
			var vys: float = trs[3] * rng.randf_range(0.6, 1.0)
			var nak := Vector3(cos(u), 0, sin(u)) * vys * rng.randf_range(0.08, 0.26)
			var bok := Vector3(-sin(u), 0, cos(u)) * 0.0055
			var f := Color.hex((int(trs[4]) << 8) | 0xff) * rng.randf_range(0.8, 1.2)
			var id := rng.randf()
			for k in 5:
				var a := k / 5.0
				var b := (k + 1) / 5.0
				var pa := o + Vector3(0, vys * a, 0) + nak * a * a
				var pb := o + Vector3(0, vys * b, 0) + nak * b * b
				var sa := sin(PI * clampf(a * 0.86 + 0.14, 0, 1))
				var sb := sin(PI * clampf(b * 0.86 + 0.14, 0, 1))
				for v in [[pa - bok * sa, a], [pa + bok * sa, a], [pb + bok * sb, b], [pa - bok * sa, a], [pb + bok * sb, b], [pb - bok * sb, b]]:
					st.set_color(f)
					st.set_uv(Vector2(id, v[1]))
					st.set_normal(Vector3(cos(u) * 0.4, 0.6, 0.7).normalized())
					st.add_vertex(Vector3(clampf(v[0].x, -W / 2 + 0.012, W / 2 - 0.012), minf(v[0].y, y0 + V - 0.075), clampf(v[0].z, -L / 2 + 0.012, L / 2 - 0.012)))
	TV.mi(n, preload("res://skripty/polia.gd").hotovo(st), zel, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# filter v rohu a kryt so svetlom
	TV.rb(n, 0.05, 0.24, 0.05, 0.008, tm, Vector3(-W / 2 + 0.036, y0 + V - 0.17, -L / 2 + 0.036))
	TV.rb(n, W + 0.03, 0.055, L + 0.03, 0.012, tm, Vector3(0, y0 + V + 0.022, 0))
	TV.rb(n, 0.12, 0.008, 0.05, 0.003, TV.plast(0x2c2f33, 0.5, 0.3), Vector3(0.3, y0 + V + 0.053, 0.06))
	var trub := _ziari(Color(0.85, 0.88, 0.9), Color(0.86, 0.95, 1.0), 3.0)
	TV.cy(n, 0.009, 0.009, W - 0.1, trub, Vector3(0, y0 + V - 0.018, 0.02), Vector3(0, 0, PI / 2), 12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s["svieti"] = [trub, pozadie]
	_rybky(n, y0, W, V, L, rng)
	# bublinky od filtra: kreslia sa len pod prúdom
	var bub := CPUParticles3D.new()
	bub.name = "Bubliny"
	bub.amount = 26
	bub.lifetime = 2.1
	bub.preprocess = 2.2             # nespustené čiastočky by engine kreslil čierne v mieste vzniku
	bub.position = Vector3(-W / 2 + 0.05, y0 + 0.08, -0.06)
	bub.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bub.emission_sphere_radius = 0.008
	bub.direction = Vector3.UP
	bub.spread = 7.0
	bub.gravity = Vector3.ZERO
	bub.initial_velocity_min = 0.13
	bub.initial_velocity_max = 0.165
	bub.scale_amount_min = 0.5
	bub.scale_amount_max = 1.2
	var bm := SphereMesh.new()
	bm.radius = 0.0034
	bm.height = 0.0068
	bm.radial_segments = 8
	bm.rings = 4
	var bmt := StandardMaterial3D.new()
	bmt.albedo_color = Color(0.85, 0.96, 1.0, 0.55)
	bmt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmt.roughness = 0.05
	bm.material = bmt
	bub.mesh = bm
	bub.visible = false
	bub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(bub)
	var l := OmniLight3D.new()
	l.omni_range = 2.6
	l.omni_attenuation = 1.0
	_svetlo(s, l, 0.55, p + Vector3(-0.28, y0 + V * 0.62, 0))
	l.light_color = Color(0.62, 0.88, 1.0)
	var z: Vector3 = s["zas"]
	var od := p + Vector3(0.17, 0.86, -0.5)
	_snura(s, od, [od + Vector3(0.0, -0.3, -0.05), Vector3(p.x + 0.12, 0.012, p.z - 0.62), Vector3(z.x - 0.05, 0.006, -2.0), Vector3(z.x - 0.03, 0.006, -2.75), Vector3(z.x + 0.01, z.y - 0.14, z.z + 0.06)],
		[od + Vector3(0.0, -0.3, -0.05), Vector3(p.x + 0.12, 0.012, p.z - 0.62), Vector3(z.x - 0.08, 0.006, -1.9), Vector3(z.x - 0.1, 0.0195, -2.35)])
	h.miestnost.prekazka(n)


## Rybičky: plávajú od steny k stene, na konci sa otočia; každá má svoju hĺbku a tempo.
func _rybky(n: Node3D, y0: float, W: float, V: float, L: float, rng: RandomNumberGenerator) -> void:
	for i in 7:
		var zlta := i % 3
		var mt := TV.plast([0xe0641a, 0xd9b22c, 0xc9ced4][zlta], 0.25, 0.8)
		var r := Node3D.new()
		r.name = "Rybka%d" % i
		n.add_child(r)
		var v := rng.randf_range(0.75, 1.15) * (1.0 if zlta < 2 else 0.7)
		var telo := TV.lathe(r, [[0.0, -0.034], [0.006, -0.03], [0.0135, -0.012], [0.0155, 0.004], [0.012, 0.02], [0.005, 0.029], [0.0, 0.031]], mt, Vector3.ZERO, Vector3(PI / 2, 0, 0), 14)
		telo.scale = Vector3(0.5, 1.0, 1.0) * 1.0
		var pl := PackedVector2Array([Vector2(0, 0), Vector2(-0.026, 0.017), Vector2(-0.018, 0.0), Vector2(-0.026, -0.017)])
		var chv := TV.mi(r, _vytlac(pl, 0.0012), mt, Vector3(0.0006, 0, -0.03), Vector3(0, -PI / 2, 0))
		chv.name = "Chvost"
		var ch := PackedVector2Array([Vector2(0.012, 0.0), Vector2(-0.004, 0.012), Vector2(-0.016, 0.008), Vector2(-0.012, 0.0)])
		TV.mi(r, _vytlac(ch, 0.001), mt, Vector3(0.0005, 0.011, 0.0), Vector3(0, -PI / 2, 0))
		for sx in [-1.0, 1.0]:
			TV.cy(r, 0.0024, 0.0024, 0.001, TV.mat(0x0a0a0b, 0.3), Vector3(sx * 0.0058, 0.003, 0.02), Vector3(0, 0, PI / 2), 8)
		r.scale = Vector3.ONE * v
		var kraj := W / 2 - 0.09 - rng.randf() * 0.1
		var y := y0 + 0.13 + rng.randf() * (V - 0.26)
		var z := rng.randf_range(-L / 2 + 0.07, L / 2 - 0.05)
		var smer := 1.0 if i % 2 else -1.0
		r.position = Vector3(-kraj * smer, y, z)
		r.rotation.y = PI / 2 * smer
		var cas := rng.randf_range(4.5, 9.0)
		var tw := r.create_tween().set_loops()
		tw.tween_property(r, "position", Vector3(kraj * smer, y + rng.randf_range(-0.05, 0.05), z), cas).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(r, "rotation:y", PI / 2 * smer + PI, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(r, "position", Vector3(-kraj * smer, y, z), cas * 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(r, "rotation:y", PI / 2 * smer + TAU, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): r.rotation.y = PI / 2 * smer)
		var tc := chv.create_tween().set_loops()
		tc.tween_property(chv, "rotation:y", -PI / 2 + 0.45, 0.22).set_trans(Tween.TRANS_SINE)
		tc.tween_property(chv, "rotation:y", -PI / 2 - 0.45, 0.22).set_trans(Tween.TRANS_SINE)


## Infražiarič pre kuriatka: hliníkový tanier na retiazke, červená žiarovka.
func _infra(s: Dictionary, p: Vector3) -> void:
	var g: Node3D = s["g"]
	var H: float = h.Miestnost.H
	var hlin := TV.kov(0xc9ccd0, 0.35)
	var tan := hlin.duplicate()
	tan.cull_mode = BaseMaterial3D.CULL_DISABLED
	TV.lathe(g, [[0.0, 0.15], [0.03, 0.15], [0.036, 0.09], [0.07, 0.07], [0.115, 0.02], [0.13, -0.045], [0.134, -0.05]], tan, p, Vector3.ZERO, 36).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	TV.cy(g, 0.028, 0.032, 0.05, TV.plast(0x1d1f22, 0.5, 0.3), p + Vector3(0, 0.17, 0), Vector3.ZERO, 20)
	var ziar := _ziari(Color(0.55, 0.05, 0.03), Color(1.0, 0.16, 0.05), 3.2)
	ziar.roughness = 0.2
	TV.lathe(g, [[0.0, -0.06], [0.03, -0.055], [0.05, -0.03], [0.052, -0.012], [0.03, 0.05], [0.02, 0.07], [0.0, 0.07]], ziar, p, Vector3.ZERO, 28).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# ochranný drôtený kôš
	for k in 2:
		var ob: Array = []
		for i in 13:
			var a := PI * i / 12.0
			var sm := Vector3(cos(a) * 0.13, -0.05 - sin(a) * 0.045, 0).rotated(Vector3.UP, k * PI / 2 + 0.4)
			ob.append(p + sm)
		PR.drot(g, ob, 0.0018, hlin, 6)
	# retiazka k trámu a kábel popri nej
	var i := 0
	var y := p.y + 0.2
	while y < H - 0.02:
		TV.mi(g, _krizok(), hlin, Vector3(p.x, y, p.z), Vector3(0, (i % 2) * PI / 2, 0))
		y += 0.026
		i += 1
	s["svieti"] = [ziar]
	var l := SpotLight3D.new()
	l.spot_range = 3.2
	l.spot_angle = 52.0
	l.spot_angle_attenuation = 0.7
	l.spot_attenuation = 0.6
	l.shadow_enabled = h.Miestnost.kvalita >= 2
	l.add_to_group("tiene_od_vysokej")
	l.rotation.x = -PI / 2
	_svetlo(s, l, 2.2, p + Vector3(0, -0.07, 0))
	l.light_color = Color(1.0, 0.28, 0.12)
	var z: Vector3 = s["zas"]
	var xk := z.x + 0.14
	var hor := [Vector3(p.x - 0.02, p.y + 0.6, p.z), Vector3(p.x - 0.02, H - 0.14, p.z), Vector3(p.x - 0.06, H - 0.03, p.z - 0.04), Vector3(lerpf(p.x, xk, 0.5), H - 0.025, lerpf(p.z, z.z, 0.5)),
		Vector3(xk + 0.03, H - 0.03, z.z + 0.13), Vector3(xk, H - 0.12, z.z + 0.055), Vector3(xk, H - 0.45, z.z + 0.05), Vector3(xk, z.y + 0.6, z.z + 0.02), Vector3(xk, z.y + 0.25, z.z + 0.02)]
	_snura(s, p + Vector3(0, 0.2, 0), hor + [Vector3(xk, z.y - 0.02, z.z + 0.03), Vector3(z.x + 0.06, z.y - 0.16, z.z + 0.05)],
		hor + [Vector3(xk, z.y + 0.05, z.z + 0.02), Vector3(xk, z.y - 0.12, z.z + 0.025)])


static func _krizok() -> Mesh:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.007
	tm.outer_radius = 0.0105
	tm.rings = 12
	tm.ring_segments = 6
	var st := SurfaceTool.new()
	st.append_from(preload("res://skripty/polia.gd").ako_siet(tm), 0, Transform3D(Basis(Vector3(1, 0, 0), PI / 2).scaled(Vector3(1, 1.5, 1)), Vector3.ZERO))
	return preload("res://skripty/polia.gd").hotovo(st, true)


## Dielenský vysávač pri aute.
func _vysavac(s: Dictionary, p: Vector3) -> void:
	var g: Node3D = s["g"]
	var n := Node3D.new()
	g.add_child(n)
	n.position = p
	n.rotation.y = 0.5
	s["uzol"] = n
	var zlta := TV.plast(0xe2b11c, 0.35, 0.6)
	var cier := TV.plast(0x1b1d20, 0.5, 0.35)
	var hadica := TV.mat(0x26282b, 0.6)
	# nádoba na kolieskach, veko s motorom a držadlo
	TV.lathe(n, [[0.0, 0.07], [0.14, 0.07], [0.155, 0.085], [0.165, 0.33], [0.172, 0.335], [0.172, 0.352], [0.0, 0.352]], zlta, Vector3.ZERO, Vector3.ZERO, 36)
	TV.lathe(n, [[0.0, 0.35], [0.174, 0.35], [0.176, 0.375], [0.16, 0.42], [0.125, 0.475], [0.07, 0.5], [0.0, 0.505]], cier, Vector3.ZERO, Vector3.ZERO, 36)
	for sx in [-1.0, 1.0]:
		TV.rb(n, 0.02, 0.075, 0.05, 0.006, cier, Vector3(sx * 0.172, 0.345, 0))      # spony veka
	for i in 4:
		var a := PI / 4 + i * PI / 2
		TV.cy(n, 0.012, 0.012, 0.03, cier, Vector3(cos(a) * 0.125, 0.06, sin(a) * 0.125), Vector3.ZERO, 10)
		TV.cy(n, 0.03, 0.03, 0.022, cier, Vector3(cos(a) * 0.125, 0.03, sin(a) * 0.125), Vector3(0, 0, PI / 2), 18)
	PR.drot(n, _hladko([Vector3(-0.1, 0.46, 0), Vector3(-0.075, 0.545, 0), Vector3(0.075, 0.545, 0), Vector3(0.1, 0.46, 0)]), 0.011, cier, 10)
	var led := _ziari(Color(0.05, 0.2, 0.06), Color(0.2, 1.0, 0.3), 3.0)
	TV.cy(n, 0.007, 0.007, 0.006, led, Vector3(0.04, 0.476, 0.115), Vector3(0.75, 0, 0), 14)
	TV.rb(n, 0.034, 0.012, 0.022, 0.003, TV.plast(0xb3261e, 0.4, 0.4), Vector3(-0.015, 0.478, 0.113)).rotation.x = 0.75
	s["svieti"] = [led]
	# hadica s hubicou položenou na zemi
	TV.cy(n, 0.026, 0.026, 0.05, cier, Vector3(0, 0.24, 0.18), Vector3(PI / 2, 0, 0), 18)
	PR.drot(n, _hladko([Vector3(0, 0.24, 0.2), Vector3(0.02, 0.22, 0.32), Vector3(0.12, 0.05, 0.46), Vector3(0.3, 0.022, 0.42), Vector3(0.42, 0.022, 0.22), Vector3(0.4, 0.022, 0.0)]), 0.019, hadica, 12)
	TV.cy(n, 0.017, 0.017, 0.34, TV.kov(0xb9bdc2, 0.3), Vector3(0.4, 0.024, -0.17), Vector3(PI / 2, 0, 0), 16)
	TV.rb(n, 0.26, 0.03, 0.07, 0.01, cier, Vector3(0.4, 0.017, -0.37))
	var z: Vector3 = s["zas"]
	var od := p + Vector3(0.02, 0.36, 0.17)
	_snura(s, od, [Vector3(p.x + 0.0, 0.06, p.z + 0.3), Vector3(p.x - 0.08, 0.008, p.z + 0.5), Vector3(z.x + 0.18, 0.02, z.z - 0.12), Vector3(z.x + 0.07, 0.2, z.z + 0.0)],
		[Vector3(p.x + 0.0, 0.06, p.z + 0.3), Vector3(p.x + 0.05, 0.008, p.z + 0.45), Vector3(p.x + 0.1, 0.0195, p.z + 0.62)])
	h.miestnost.prekazka(n)


## Reproduktor na trojnožke pri pódiu: kontrolka a po zapojení hudba na tancovačku.
func _reproduktor(s: Dictionary, p: Vector3) -> void:
	var g: Node3D = s["g"]
	var n := Node3D.new()
	g.add_child(n)
	n.position = p
	n.rotation.y = -0.35
	s["uzol"] = n
	var cier := TV.plast(0x17181b, 0.55, 0.2)
	var kov := TV.kov(0x2b2d31, 0.4)
	# trojnožka so zaisťovacou objímkou
	TV.cy(n, 0.0175, 0.0175, 1.05, kov, Vector3(0, 0.92, 0), Vector3.ZERO, 16)
	TV.cy(n, 0.026, 0.026, 0.07, cier, Vector3(0, 0.95, 0), Vector3.ZERO, 16)
	TV.cy(n, 0.024, 0.024, 0.05, cier, Vector3(0, 0.62, 0), Vector3.ZERO, 16)
	for i in 3:
		var a := i * TAU / 3 + PI / 6
		var noha := Vector3(cos(a) * 0.36, 0.02, sin(a) * 0.36)
		PR.drot(n, [Vector3(cos(a) * 0.024, 0.62, sin(a) * 0.024), noha], 0.011, kov, 8)
		PR.drot(n, [Vector3(cos(a) * 0.02, 0.36, sin(a) * 0.02), (Vector3(0, 0.62, 0) + noha) * 0.5], 0.006, kov, 6)
		TV.cy(n, 0.018, 0.02, 0.04, cier, noha, Vector3.ZERO, 12)
	# ozvučnica: skriňa, mriežka, dva meniče pod ňou, držadlo a značka
	var y := 1.72
	TV.rb(n, 0.36, 0.6, 0.31, 0.03, cier, Vector3(0, y, 0))
	TV.rb(n, 0.32, 0.55, 0.012, 0.012, TV.mat(0x0c0d0f, 0.7), Vector3(0, y, 0.154))
	for q in [[0.128, -0.1], [0.052, 0.17]]:
		TV.lathe(n, [[0.0, 0.0], [q[0] * 0.3, 0.004], [q[0] * 0.42, -0.004], [q[0] * 0.86, 0.006], [q[0] * 0.95, 0.011], [q[0], 0.008], [q[0], 0.0]], TV.mat(0x24262a, 0.45), Vector3(0, y + q[1], 0.156), Vector3(PI / 2, 0, 0), 36)
	# pletená mriežka z tenkých drôtov
	var dr := TV.kov(0x3a3d42, 0.45)
	for i in 15:
		var xx := -0.147 + i * 0.021
		TV.bx(n, Vector3(0.0022, 0.54, 0.0016), dr, Vector3(xx, y, 0.172))
	for i in 26:
		TV.bx(n, Vector3(0.31, 0.0022, 0.0016), dr, Vector3(0, y - 0.2625 + i * 0.021, 0.1735))
	TV.rb(n, 0.07, 0.022, 0.004, 0.002, TV.kov(0xc9ccd0, 0.3), Vector3(0, y - 0.245, 0.176))
	var led := _ziari(Color(0.05, 0.18, 0.06), Color(0.25, 1.0, 0.35), 3.0)
	TV.cy(n, 0.005, 0.005, 0.005, led, Vector3(0.13, y - 0.245, 0.176), Vector3(PI / 2, 0, 0), 12)
	s["svieti"] = [led]
	var z: Vector3 = s["zas"]
	var od := p + Vector3(0.05, y - 0.22, -0.15)
	_snura(s, od, [Vector3(p.x + 0.07, 0.9, p.z - 0.1), Vector3(p.x + 0.1, 0.1, p.z - 0.05), Vector3(p.x + 0.25, 0.008, p.z + 0.02), Vector3(z.x - 0.06, 0.02, z.z + 0.2), Vector3(z.x - 0.01, z.y - 0.2, z.z + 0.07)],
		[Vector3(p.x + 0.07, 0.9, p.z - 0.1), Vector3(p.x + 0.1, 0.1, p.z - 0.05), Vector3(p.x + 0.22, 0.008, p.z + 0.05), Vector3(p.x + 0.36, 0.0195, p.z + 0.16)])
	h.miestnost.prekazka(n)


## Tancovačka: hrá, kým má reproduktor prúd; hudba v pozadí zatiaľ mlčí.
func _hraj_polku(s: Dictionary, on: bool) -> void:
	var n: Node3D = s["uzol"]
	var stara: Node = n.get_node_or_null("Hudba")
	if stara:
		n.remove_child(stara)
		stara.queue_free()
	if not on:
		h.zv.stlm_hudbu(false)
		return
	var st = load("res://zvuky/polka.ogg")
	if st == null:
		return
	st.loop = true
	var a := AudioStreamPlayer3D.new()
	a.name = "Hudba"
	a.stream = st
	a.unit_size = 5.0
	a.max_distance = 40.0
	a.attenuation_filter_cutoff_hz = 9000.0
	a.volume_db = h.zv.v_priestore(float(h.nastavenia.get("hudba", 45.0))) - 2.0
	a.set_meta("db", -2.0)
	a.add_to_group("hudba3d")      # posuvník Hudba platí hneď aj tu
	a.position = Vector3(0, 1.7, 0.2)
	n.add_child(a)
	a.play()
	h.zv.stlm_hudbu(true)
	a.tree_exiting.connect(func(): h.zv.stlm_hudbu(false))


## Kalové čerpadlo v pivnici (model stojí v šachte): prívodná šnúra so zástrčkou.
func _cerpadlo(s: Dictionary, p: Vector3) -> void:
	s["snura"] = 0x1b1d20
	var z: Vector3 = s["zas"]
	var od := p + Vector3(-0.03, 0.285, -0.05)
	_snura(s, od, [od + Vector3(-0.03, 0.09, -0.06), Vector3(p.x - 0.14, 0.12, p.z - 0.28), Vector3(z.x - 0.1, 0.18, z.z + 0.06), Vector3(z.x - 0.012, z.y - 0.2, z.z + 0.06)],
		[od + Vector3(-0.05, 0.09, -0.02), Vector3(p.x - 0.32, 0.1, p.z - 0.04), Vector3(p.x - 0.48, 0.008, p.z + 0.04), Vector3(p.x - 0.62, 0.0195, p.z + 0.12)])


## Nová chladnička v kuchyni: šnúra po linke a displej na dverách.
func _chladnicka(s: Dictionary, p: Vector3) -> void:
	for g in h.miestnost.find_children("*", "Node3D", true, false):
		if g.is_in_group("chladnicka") and g.has_meta("displej"):
			var ob: AABB = g.get_meta("displej")
			var d := Label3D.new()
			d.name = "Displej"
			d.text = "4°C\n-18°"
			d.font = load("res://pisma/BarlowCondensed-SemiBold.ttf")
			d.font_size = 48
			d.pixel_size = ob.size.x * 0.9 / 74.0
			d.outline_size = 0
			d.modulate = Color(0.55, 0.82, 1.0)
			d.visible = false
			s["g"].add_child(d)
			d.global_transform = g.global_transform * Transform3D(Basis(), Vector3(ob.get_center().x, ob.get_center().y, ob.end.z + 0.002))
	var z: Vector3 = s["zas"]
	_snura(s, p, [Vector3(p.x - 0.12, 0.98, p.z), Vector3(p.x - 0.5, 0.918, p.z - 0.01), Vector3(z.x + 0.4, 0.916, p.z), Vector3(z.x + 0.06, 0.95, z.z + 0.07)],
		[Vector3(p.x - 0.03, 0.8, p.z + 0.05), Vector3(p.x - 0.08, 0.4, p.z + 0.1), Vector3(p.x - 0.12, 0.012, p.z + 0.2), Vector3(p.x - 0.2, 0.0195, p.z + 0.42)])


## Šnúra svetelnej tabule na zastávke: zo strechy cez priechodku popri stene k zásuvke.
func _tabula(s: Dictionary) -> void:
	s["snura"] = 0x2a2c30
	var z: Vector3 = s["zas"]
	var od := Vector3(z.x + 0.16, h.Miestnost.H - 0.004, z.z + 0.05)
	TV.lathe(s["g"], [[0.0, 0.0], [0.02, 0.0], [0.018, -0.012], [0.007, -0.02], [0.0, -0.02]], TV.plast(0x2a2c30, 0.5, 0.2), od, Vector3.ZERO, 18)
	var dole := [od + Vector3(0.0, -0.12, 0.0), Vector3(od.x + 0.004, lerpf(od.y, z.y, 0.45), z.z + 0.012), Vector3(od.x, z.y + 0.12, z.z + 0.016)]
	_snura(s, od, dole + [Vector3(z.x + 0.13, z.y - 0.08, z.z + 0.03), Vector3(z.x + 0.03, z.y - 0.13, z.z + 0.07)],
		dole + [Vector3(z.x + 0.165, z.y - 0.05, z.z + 0.03), Vector3(z.x + 0.17, z.y - 0.16, z.z + 0.03)])
