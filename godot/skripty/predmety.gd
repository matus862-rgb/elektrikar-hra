extends RefCounted
const JZ := preload("res://skripty/jazyk.gd")
## 3D podoby predmetov (na zemi, v ruke aj namontované na stene).
## Predná strana predmetu je +Z, spodok na y = 0 (pri namontovaných je stred na stene).

const Z := preload("res://skripty/zdroje.gd")
const TV := preload("res://skripty/tvary.gd")
const EL := preload("res://skripty/elektrina.gd")
const DETAIL := ["switch", "sw6", "socket", "box", "lamp", "ledp", "fan", "boiler", "stove", "motor", "wago", "mcb16", "mcb10", "rcd", "rcd3", "flood", "ip44", "siren"]
const STENOVE := ["switch", "sw6", "socket", "box", "mcb16", "rcd", "siren", "flood", "ip44", "mcb10", "rcd3", "fan"]
const VELKE := ["boiler", "stove", "motor"]

static var _m := {}


static func m(c: int, drsnost := 0.6, kov := 0.0, lesk := 0.0) -> StandardMaterial3D:
	var k := "%d|%s|%s|%s" % [c, drsnost, kov, lesk]
	if _m.has(k):
		return _m[k]
	var x := StandardMaterial3D.new()
	x.albedo_color = Z.farba(c)
	x.roughness = drsnost
	x.metallic = kov
	if lesk > 0:
		x.clearcoat_enabled = true
		x.clearcoat = lesk
	_m[k] = x
	return x


static func plast(c: int) -> StandardMaterial3D:
	return m(c, 0.42, 0.0, 0.4)


static func kvader(r: Node3D, s: Vector3, mat: Material, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.material_override = mat
	mi.position = p
	r.add_child(mi)
	return mi


static func valec(r: Node3D, r1: float, r2: float, h: float, mat: Material, p: Vector3, rot := Vector3.ZERO, seg := 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r1
	c.bottom_radius = r2
	c.height = h
	c.radial_segments = seg
	mi.mesh = c
	mi.material_override = mat
	mi.position = p
	mi.rotation = rot
	r.add_child(mi)
	return mi


static func prstenec(r: Node3D, vnutorny: float, vonkajsi: float, mat: Material, p: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = vnutorny
	t.outer_radius = vonkajsi
	t.rings = 28
	t.ring_segments = 14
	mi.mesh = t
	mi.material_override = mat
	mi.position = p
	mi.rotation = rot
	r.add_child(mi)
	return mi


## Detailné zariadenie ako v pôvodnej hre – predná strana +Z, stred na stene.
static func zariadenie(t: String) -> Node3D:
	var g := Node3D.new()
	var W1 := TV.plast(0xf4f2ec)
	var W2 := TV.plast(0xe6e2d8)
	match t:
		"switch", "sw6":
			TV.rb(g, 0.088, 0.088, 0.011, 0.01, W1, Vector3(0, 0, 0.0055))
			TV.rb(g, 0.07, 0.07, 0.004, 0.006, W2, Vector3(0, 0, 0.012))
			var rk := TV.rb(g, 0.054, 0.058, 0.009, 0.006, W1, Vector3(0, 0, 0.017))
			rk.rotation.x = 0.12
			rk.name = "Kolieska"
			TV.bx(rk, Vector3(0.012, 0.002, 0.001), TV.mat(0xc9c5bb), Vector3(0, -0.02, 0.0052))
			if t == "sw6":
				for sg in [1, -1]:
					TV.bx(rk, Vector3(0.008, 0.004, 0.001), TV.mat(0x777777), Vector3(0, sg * 0.014, 0.0052))
		"socket":
			TV.rb(g, 0.088, 0.088, 0.011, 0.01, W1, Vector3(0, 0, 0.0055))
			TV.rb(g, 0.07, 0.07, 0.004, 0.006, W2, Vector3(0, 0, 0.012))
			TV.lathe(g, [[0, 0.016], [0.036, 0.016], [0.036, 0.01], [0.034, 0.006], [0, 0.006]], W1, Vector3.ZERO, Vector3(PI / 2, 0, 0))
			TV.cy(g, 0.03, 0.03, 0.002, TV.mat(0xdcd8ce), Vector3(0, 0, 0.0165), Vector3(PI / 2, 0, 0), 28)
			for sg in [-1, 1]:
				TV.cy(g, 0.0045, 0.0045, 0.004, TV.mat(0x151515), Vector3(sg * 0.0095, 0, 0.0168), Vector3(PI / 2, 0, 0), 12)
			TV.cy(g, 0.0028, 0.0028, 0.012, TV.kov(0xd8dde2, 0.22), Vector3(0, 0.017, 0.022), Vector3(PI / 2, 0, 0), 10)
		"box":
			TV.lathe(g, [[0, 0.016], [0.048, 0.016], [0.052, 0.012], [0.052, 0.004], [0.05, 0], [0, 0]], TV.plast(0xc9ccd0, 0.55, 0.1), Vector3.ZERO, Vector3(PI / 2, 0, 0), 32)
			# vyvýšený lem veka namiesto tenkých rebier (tie z diaľky trblietali)
			var lem := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = 0.038
			tor.outer_radius = 0.046
			tor.rings = 40
			tor.ring_segments = 8
			lem.mesh = tor
			lem.material_override = TV.mat(0xb4b8bd, 0.6)
			lem.rotation.x = PI / 2
			lem.position = Vector3(0, 0, 0.0158)
			lem.scale = Vector3(1, 0.25, 1)
			g.add_child(lem)
			TV.skrutka(g, Vector3(0, 0, 0.017), 0.006)
			TV.napis(g, JZ.t("KU 68"), 0.04, 0.01, Z.farba(0xc9ccd0), Z.farba(0x5f646a), Vector3(0, -0.022, 0.0172))
		"lamp":
			var y := Node3D.new()
			y.rotation.x = -PI / 2
			g.add_child(y)
			TV.cy(y, 0.17, 0.165, 0.028, W1, Vector3(0, -0.014, 0), Vector3.ZERO, 40)
			TV.cy(y, 0.172, 0.172, 0.006, TV.kov(0xbfc5cb, 0.25), Vector3(0, -0.031, 0), Vector3.ZERO, 40)
			var kupola := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.155
			sm.height = 0.31
			sm.is_hemisphere = true
			sm.radial_segments = 40
			kupola.mesh = sm
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color.hex(0xfffaf0ff)
			gm.roughness = 0.25
			gm.clearcoat_enabled = true
			gm.clearcoat = 0.6
			kupola.material_override = gm
			kupola.rotation.x = PI
			kupola.scale = Vector3(1, 0.42, 1)
			kupola.position.y = -0.032
			kupola.name = "Ziarovka"
			y.add_child(kupola)
		"ledp":
			var y := Node3D.new()
			y.rotation.x = -PI / 2
			g.add_child(y)
			var rm := TV.rb(y, 0.5, 0.5, 0.018, 0.008, TV.kov(0xd6dadd, 0.4), Vector3.ZERO)
			rm.rotation.x = PI / 2
			var q := QuadMesh.new()
			q.size = Vector2(0.46, 0.46)
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color.hex(0xfdfcf8ff)
			gm.roughness = 0.5
			var d := TV.mi(y, q, gm, Vector3(0, -0.0095, 0), Vector3(PI / 2, 0, 0))
			d.name = "Ziarovka"
		"fan":
			TV.rb(g, 0.16, 0.16, 0.02, 0.02, W1, Vector3(0, 0, 0.01))
			var gr := TV.mat(0xdcd9d2)
			for r in [0.025, 0.042, 0.058]:
				var t2 := TorusMesh.new()
				t2.inner_radius = r - 0.0025
				t2.outer_radius = r + 0.0025
				TV.mi(g, t2, gr, Vector3(0, 0, 0.021), Vector3(PI / 2, 0, 0))
			for kk in 4:
				TV.bx(g, Vector3(0.12, 0.004, 0.003), gr, Vector3(0, 0, 0.021)).rotation.z = kk * PI / 4
			var rot := Node3D.new()
			rot.name = "Vrtula"
			rot.position.z = 0.014
			g.add_child(rot)
			TV.cy(rot, 0.014, 0.014, 0.01, TV.mat(0x9aa0a6), Vector3.ZERO, Vector3(PI / 2, 0, 0), 14)
			for kk in 5:
				var u := kk * TAU / 5
				var bl := TV.bx(rot, Vector3(0.05, 0.016, 0.002), TV.plast(0xbfc4c8), Vector3(0.03 * cos(u), 0.03 * sin(u), 0))
				bl.rotation = Vector3(0.4, 0, u)
			# rozmazaný kotúč lopatiek pri plných otáčkach (pri státí neviditeľný)
			var rz := MeshInstance3D.new()
			rz.name = "Rozmaz"
			var dm := CylinderMesh.new()
			dm.top_radius = 0.057
			dm.bottom_radius = 0.057
			dm.height = 0.004
			dm.radial_segments = 36
			dm.rings = 1
			rz.mesh = dm
			rz.rotation.x = PI / 2
			var gt := GradientTexture2D.new()
			gt.fill = GradientTexture2D.FILL_RADIAL
			gt.fill_from = Vector2(0.5, 0.5)
			gt.fill_to = Vector2(1.0, 0.5)
			var gg := Gradient.new()
			gg.offsets = PackedFloat32Array([0.0, 0.22, 0.3, 0.75, 0.95, 1.0])
			gg.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0)])
			gt.gradient = gg
			var rm := StandardMaterial3D.new()
			rm.albedo_texture = gt
			rm.albedo_color = Color(0.78, 0.8, 0.82, 0.0)
			rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rm.roughness = 0.45
			rm.cull_mode = BaseMaterial3D.CULL_DISABLED
			rz.material_override = rm
			rz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rz.visible = false
			rot.add_child(rz)
			_kontrolka(g, Vector3(0.006, 0.006, 0.003), Vector3(0.06, -0.06, 0.021))
		"boiler":
			TV.lathe(g, [[0, -0.43], [0.12, -0.43], [0.19, -0.41], [0.215, -0.36], [0.22, -0.3], [0.22, 0.3], [0.215, 0.36], [0.19, 0.41], [0.12, 0.43], [0, 0.43]], TV.plast(0xf4f2ec, 0.28), Vector3(0, 0, 0.225), Vector3.ZERO, 40)
			TV.rb(g, 0.12, 0.06, 0.012, 0.006, TV.mat(0x2b2d31, 0.4), Vector3(0, -0.24, 0.442))
			TV.cy(g, 0.018, 0.018, 0.012, TV.plast(0xe6e2d8), Vector3(0.03, -0.24, 0.452), Vector3(PI / 2, 0, 0))
			for d in [[-0.07, 0x3d7cf0], [0.07, 0xc8372d]]:
				TV.cy(g, 0.012, 0.012, 0.12, TV.kov(0xb9bec4), Vector3(d[0], -0.48, 0.2), Vector3.ZERO, 10)
				TV.cy(g, 0.016, 0.016, 0.012, TV.mat(d[1]), Vector3(d[0], -0.42, 0.2), Vector3.ZERO, 12)
			TV.bx(g, Vector3(0.3, 0.03, 0.03), TV.kov(0x9aa3ab), Vector3(0, 0.3, 0.015))
			TV.bx(g, Vector3(0.3, 0.03, 0.03), TV.kov(0x9aa3ab), Vector3(0, -0.25, 0.015))
			TV.napis(g, JZ.t("80 l · 2 kW"), 0.12, 0.03, Z.farba(0xf4f2ec), Z.farba(0x5f646a), Vector3(0, 0.12, 0.446), 40)
			_kontrolka(g, Vector3(0.008, 0.008, 0.004), Vector3(-0.03, -0.24, 0.45))
		"stove":
			var n := Node3D.new()
			g.add_child(n)
			var mdl := _model("electric_stove", Vector3(0.6, 0.86, 0.6), true)
			if mdl:
				n.add_child(mdl)
				mdl.position = Vector3(0, -0.43, 0.0)
				mdl.rotation.y = 0
				var roz: Vector3 = mdl.get_meta("rozmer", Vector3(0.6, 0.86, 0.6))
				_platne(n, -0.43 + roz.y)
			else:
				TV.rb(n, 0.6, 0.86, 0.58, 0.02, TV.plast(0xeeece6, 0.32), Vector3(0, 0, 0.29))
				var cier := StandardMaterial3D.new()
				cier.albedo_color = Color.hex(0x0d0e10ff)
				cier.roughness = 0.08
				cier.clearcoat_enabled = true
				TV.rb(n, 0.6, 0.012, 0.6, 0.02, cier, Vector3(0, 0.436, 0.3))
				TV.rb(n, 0.5, 0.36, 0.012, 0.02, cier, Vector3(0, -0.04, 0.586))
				TV.cy(n, 0.008, 0.008, 0.42, TV.kov(0xc3c9ce, 0.2), Vector3(0, 0.18, 0.61), Vector3(0, 0, PI / 2), 10)
				for kk in 5:
					TV.cy(n, 0.018, 0.018, 0.02, TV.plast(0x2b2d31), Vector3(-0.2 + kk * 0.1, 0.34, 0.595), Vector3(PI / 2, 0, 0), 16)
		"motor":
			var mdl := _model("kompresor", Vector3(0.7, 0.6, 0.45), true)
			if mdl:
				g.add_child(mdl)
				mdl.position = Vector3(0, -0.36, 0.0)
			else:
				var rd := TV.plast(0xc8372d, 0.4)
				TV.cy(g, 0.16, 0.16, 0.62, rd, Vector3(0, -0.17, 0.2), Vector3(0, 0, PI / 2), 28)
				TV.cy(g, 0.085, 0.085, 0.22, TV.kov(0x4f6f8f, 0.45), Vector3(-0.1, 0.06, 0.2), Vector3(0, 0, PI / 2), 24)
		"wago":
			for i in [-1, 0, 1]:
				TV.rb(g, 0.03, 0.035, 0.05, 0.004, TV.plast(0xe7ebee, 0.3), Vector3(i * 0.036, 0.0175, 0))
				TV.bx(g, Vector3(0.026, 0.008, 0.03), TV.plast(0xf08a1c), Vector3(i * 0.036, 0.04, -0.004))
		"mcb16", "mcb10":
			var xs: Array = [-0.032, 0.032] if t == "mcb10" else [0.0]
			for x in xs:
				TV.rb(g, 0.058, 0.1, 0.07, 0.006, W1, Vector3(x, 0, 0.035))
				TV.bx(g, Vector3(0.02, 0.032, 0.02), TV.plast(0x151515), Vector3(x, 0.018, 0.075))
				TV.bx(g, Vector3(0.04, 0.012, 0.002), TV.mat(0xf08a1c if t == "mcb10" else 0x3d7cf0), Vector3(x, -0.03, 0.0705))
				for yy in [-0.045, 0.045]:
					TV.skrutka(g, Vector3(x, yy, 0.0705), 0.0045)
				TV.napis(g, "B10" if t == "mcb10" else "B16", 0.04, 0.013, Z.farba(0xf4f2ec), Z.farba(0x1b1c1e), Vector3(x, -0.012, 0.0702), 32)
		"rcd", "rcd3":
			var w: float = 0.15 if t == "rcd3" else 0.11
			TV.rb(g, w, 0.1, 0.07, 0.006, W1, Vector3(0, 0, 0.035))
			TV.bx(g, Vector3(0.02, 0.032, 0.02), TV.plast(0x151515), Vector3(-w / 2 + 0.025, 0.018, 0.075))
			TV.cy(g, 0.009, 0.009, 0.008, TV.plast(0xf1d220), Vector3(w / 2 - 0.02, 0.022, 0.073), Vector3(PI / 2, 0, 0), 14)
			TV.bx(g, Vector3(w - 0.02, 0.012, 0.002), TV.mat(0x2fa84a), Vector3(0, -0.03, 0.0705))
			TV.napis(g, JZ.t("4P 30mA") if t == "rcd3" else JZ.t("2P 30mA"), w * 0.6, 0.014, Z.farba(0xf4f2ec), Z.farba(0x1b1c1e), Vector3(-0.005, -0.01, 0.0702), 32)
			for xx in [-w / 2 + 0.02, w / 2 - 0.02]:
				for yy in [-0.045, 0.045]:
					TV.skrutka(g, Vector3(xx, yy, 0.0705), 0.0045)
		"flood":
			var al := TV.kov(0x2b2d31, 0.35)
			TV.rb(g, 0.24, 0.18, 0.05, 0.012, al, Vector3(0, 0, 0.06))
			for kk in range(-5, 6):
				TV.bx(g, Vector3(0.008, 0.16, 0.025), al, Vector3(kk * 0.02, 0, 0.022))
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color.hex(0xfff8eaff)
			gm.roughness = 0.15
			gm.clearcoat_enabled = true
			var sk := TV.rb(g, 0.2, 0.14, 0.006, 0.006, gm, Vector3(0, 0, 0.087))
			sk.name = "Ziarovka"
			TV.bx(g, Vector3(0.04, 0.05, 0.04), al, Vector3(0, -0.1, 0.02))
		"ip44":
			var gm := TV.plast(0x8f969d, 0.45)
			TV.rb(g, 0.1, 0.12, 0.035, 0.012, gm, Vector3(0, 0, 0.0175))
			TV.cy(g, 0.035, 0.035, 0.01, TV.plast(0x6f757b), Vector3(0, -0.005, 0.038), Vector3(PI / 2, 0, 0), 24)
			for sg in [-1, 1]:
				TV.cy(g, 0.0045, 0.0045, 0.004, TV.mat(0x151515), Vector3(sg * 0.0095, -0.005, 0.043), Vector3(PI / 2, 0, 0), 12)
			var vk := Node3D.new()
			vk.position = Vector3(0, 0.058, 0.04)
			vk.rotation.x = -1.15
			g.add_child(vk)
			var vm := StandardMaterial3D.new()
			vm.albedo_color = Color(0.56, 0.59, 0.62, 0.75)
			vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			vm.roughness = 0.2
			TV.rb(vk, 0.094, 0.1, 0.014, 0.012, vm, Vector3(0, 0.05, 0.007))
		"siren":
			TV.bx(g, Vector3(0.1, 0.2, 0.06), TV.kov(0x555b61, 0.5), Vector3(0, -0.06, 0.03))
			var rm := TV.mat(0xc8372d, 0.4)
			rm.metallic = 0.3
			TV.cy(g, 0.11, 0.11, 0.18, rm, Vector3(0, 0, 0.15), Vector3(PI / 2, 0, 0), 28)
			var kon := CylinderMesh.new()
			kon.top_radius = 0.0
			kon.bottom_radius = 0.15
			kon.height = 0.09
			kon.radial_segments = 28
			kon.cap_bottom = false
			var km := TV.mat(0x9e2a22, 0.4)
			km.metallic = 0.3
			km.cull_mode = BaseMaterial3D.CULL_DISABLED
			TV.mi(g, kon, km, Vector3(0, 0, 0.28), Vector3(-PI / 2, 0, 0))
			TV.cy(g, 0.1, 0.1, 0.01, TV.mat(0x222222), Vector3(0, 0, 0.245), Vector3(PI / 2, 0, 0), 28)
			for kk in 6:
				TV.bx(g, Vector3(0.2, 0.008, 0.006), TV.kov(0x888888), Vector3(0, 0, 0.25)).rotation.z = kk * PI / 6
	return g


## Predmet ležiaci na zemi / v kontajneri.
static func vytvor(t: String, it: Dictionary) -> Node3D:
	var g := Node3D.new()
	g.name = "Predmet_" + t
	if t in DETAIL:
		var z := zariadenie(t)
		g.add_child(z)
		if t in STENOVE:
			z.rotation.x = -PI / 2
			z.position.y = 0.002
		elif t in ["lamp", "ledp"]:
			z.rotation.x = -PI / 2
			z.position.y = 0.045 if t == "lamp" else 0.012
		elif t == "boiler":
			z.position = Vector3(0, 0.49, -0.2)
		elif t == "stove":
			z.position = Vector3(0, 0.43, -0.29)
		elif t == "motor":
			z.position = Vector3(0, 0.36, 0)
		return g
	if it.get(t, {}).get("cable", 0):
		_cievka(g, t, it[t])
		return g
	match t:
		"tester":
			_skusacka(g)
		"switch", "sw6":
			kvader(g, Vector3(0.086, 0.086, 0.012), plast(0xf4f2ec), Vector3(0, 0.043, 0))
			kvader(g, Vector3(0.05, 0.062, 0.01), plast(0xe7e3da), Vector3(0, 0.043, 0.01))
			g.rotation.x = -PI / 2
		"socket", "ip44":
			var c: int = 0x8f969d if t == "ip44" else 0xf4f2ec
			kvader(g, Vector3(0.086, 0.086, 0.012), plast(c), Vector3(0, 0.043, 0))
			valec(g, 0.026, 0.026, 0.01, plast(0xe0dcd2 if t == "socket" else 0x6f757b), Vector3(0, 0.043, 0.01), Vector3(PI / 2, 0, 0))
			g.rotation.x = -PI / 2
		"lamp", "ledp":
			if t == "ledp":
				kvader(g, Vector3(0.3, 0.03, 0.3), m(0xc9ccd0, 0.4, 0.6), Vector3(0, 0.015, 0))
			else:
				valec(g, 0.13, 0.15, 0.03, plast(0xf1f0ea), Vector3(0, 0.015, 0))
				valec(g, 0.12, 0.13, 0.012, m(0xfff6dc, 0.3), Vector3(0, 0.034, 0))
		"box":
			valec(g, 0.04, 0.042, 0.05, m(0xc9ccd0, 0.55), Vector3(0, 0.025, 0))
			valec(g, 0.046, 0.046, 0.006, m(0xd6d9dc, 0.5), Vector3(0, 0.051, 0))
		"wago":
			for k in 3:
				kvader(g, Vector3(0.012, 0.018, 0.02), plast(0xf08a1c), Vector3(-0.016 + k * 0.016, 0.009, 0))
				kvader(g, Vector3(0.012, 0.006, 0.014), m(0xd5d7da, 0.4), Vector3(-0.016 + k * 0.016, 0.021, 0.002))
		"mcb16", "mcb10", "rcd", "rcd3":
			var sirka: float = {"mcb16": 0.018, "mcb10": 0.018, "rcd": 0.036, "rcd3": 0.072}[t]
			kvader(g, Vector3(sirka, 0.085, 0.065), plast(0xf4f2ec), Vector3(0, 0.0325, 0))
			kvader(g, Vector3(sirka * 0.4, 0.02, 0.012), m(0x222222, 0.5), Vector3(0, 0.07, 0))
			if t.begins_with("rcd"):
				kvader(g, Vector3(0.008, 0.008, 0.004), plast(0xf1d220), Vector3(sirka * 0.3, 0.068, 0.034))
			g.rotation.x = -PI / 2
		"broken":
			var iz := m(0xd9d8d0, 0.5)
			valec(g, 0.006, 0.006, 0.5, iz, Vector3(0, 0.006, 0), Vector3(0, 0, PI / 2), 10)
			valec(g, 0.0035, 0.0035, 0.08, m(0xc87533, 0.3, 1.0), Vector3(0.28, 0.006, 0), Vector3(0, 0, PI / 2), 8)
		_:
			kvader(g, Vector3(0.12, 0.1, 0.1), plast(0x9aa0a6), Vector3(0, 0.05, 0))
	return g


const STITKY := {"c15": 0, "c15o": 1, "c25": 2, "c525": 3}
static var _cievky := {}


## Kábel na cievke z preglejky (os pozdĺž Z, stred vo výške 0,15 m): čelá so stredovým otvorom,
## skrutkami a štítkom, závity uložené tesne vedľa seba v troch vrstvách a voľný koniec zastrčený do čela.
static func _cievka(g: Node3D, t: String, udaj: Dictionary) -> void:
	var farba: int = udaj.get("col", 0xd9d8d0)
	var NAD := preload("res://skripty/nadoby.gd")
	var drevo: StandardMaterial3D
	if _cievky.has("drevo"):
		drevo = _cievky["drevo"]
	else:
		drevo = StandardMaterial3D.new()
		if Z.ma_sadu("oak_veneer_01"):
			drevo = Z.material_sady("oak_veneer_01", Vector2(1.6, 1.6), Color(0.92, 0.8, 0.64)).duplicate()
		else:
			drevo.albedo_color = Color(0.72, 0.56, 0.38)
		drevo.uv1_triplanar = true
		drevo.uv1_scale = Vector3.ONE * 2.2
		_cievky["drevo"] = drevo
	var hrana := m(0xb08d5e, 0.85)
	var os := Vector3(PI / 2, 0, 0)
	var s := Vector3(0, 0.15, 0)
	var kab: StandardMaterial3D = m(farba, 0.42, 0.0, 0.3)
	TV.cy(g, 0.055, 0.055, 0.1, hrana, s, os, 28)
	# závity: tri vrstvy tesne vedľa seba (vrchná trochu neporiadna)
	var tenky: bool = t in ["c15", "c15o"]
	var rk := 0.0052 if tenky else (0.0062 if t == "c25" else 0.0078)
	var siet: ArrayMesh = _cievky.get("s%s" % rk)
	if siet == null:
		siet = _zavity(0.058, 0.128, 0.096, rk)
		_cievky["s%s" % rk] = siet
	TV.mi(g, siet, kab, s, os)
	for q in [-1, 1]:
		# čelo: 9 mm preglejka so zrazenou hranou, vrstvy vidno na obvode
		TV.lathe(g, [[0.022, -0.0045], [0.147, -0.0045], [0.15, -0.0025], [0.15, 0.0025], [0.147, 0.0045], [0.022, 0.0045]], drevo, s + Vector3(0, 0, q * 0.0545), os, 44)
		TV.lathe(g, [[0.1502, -0.0014], [0.1502, 0.0014]], hrana, s + Vector3(0, 0, q * 0.0545), os, 44)
		TV.cy(g, 0.0225, 0.0225, 0.004, m(0x0d0b09, 0.95), s + Vector3(0, 0, q * 0.0565), os, 22)
		for k in 3:
			var u := k * TAU / 3 + 0.5
			TV.cy(g, 0.0065, 0.0065, 0.004, TV.kov(0xb4babf, 0.3), s + Vector3(cos(u) * 0.047, sin(u) * 0.047, q * 0.06), os, 6)
	# štítok s typom kábla na oboch čelách
	if STITKY.has(t):
		var i: int = STITKY[t]
		var r := Rect2(514 + (i % 2) * 256, 770 + (i / 2) * 128, 252, 124)
		if not _cievky.has(t):
			var x := StandardMaterial3D.new()
			x.albedo_texture = NAD.ATLAS
			x.uv1_scale = Vector3(r.size.x / 1024.0, r.size.y / 1024.0, 1)
			x.uv1_offset = Vector3(r.position.x / 1024.0, r.position.y / 1024.0, 0)
			x.roughness = 0.5
			x.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			_cievky[t] = x
		var qm := QuadMesh.new()
		qm.size = Vector2(0.13, 0.064)
		TV.mi(g, qm, _cievky[t], s + Vector3(0, 0.09, 0.0594))
		TV.mi(g, qm, _cievky[t], s + Vector3(0, 0.09, -0.0594), Vector3(0, PI, 0))
	# voľný koniec: vychádza z návinu, prehnutý cez okraj čela, na konci odizolované žily
	var konc := [Vector3(0.09, 0.093, 0.03), Vector3(0.108, 0.112, 0.045), Vector3(0.112, 0.118, 0.062), Vector3(0.104, 0.1, 0.069), Vector3(0.09, 0.075, 0.07)]
	for k in konc.size() - 1:
		_rurka_medzi(g, s + konc[k], s + konc[k + 1], rk, kab)
	var zily: Array = EL.CORES.get(t, EL.CORES["c15"])
	for k in zily.size():
		var a1: Vector3 = s + konc[-1] + Vector3((k - (zily.size() - 1) / 2.0) * rk * 1.6 / zily.size(), 0, 0)
		var f := Color(EL.FARBA_ZILY[zily[k][0]])
		_rurka_medzi(g, a1, a1 + Vector3((k - (zily.size() - 1) / 2.0) * 0.0055, -0.026, 0.001), rk * 0.32, m(f.to_rgba32() >> 8, 0.5))


static func _rurka_medzi(g: Node3D, a: Vector3, b: Vector3, r: float, mt: Material) -> void:
	var c := TV.cy(g, r, r, a.distance_to(b) + r * 0.6, mt, (a + b) * 0.5, Vector3.ZERO, 8)
	c.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))


## Závity kábla ako jedna sieť: prstence vedľa seba po vrstvách (nahrádza desiatky samostatných prstencov).
static func _zavity(r1: float, r2: float, sirka: float, rk: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seg := 40
	var pr := 8
	var n := int(floor(sirka / (rk * 2.0)))
	# viditeľné sú len vrchné dve vrstvy, spodok vyplní valec
	for v in 2:
		var rr := r2 - rk - (1 - v) * rk * 1.75
		var nn := n - (v % 2)
		for i in nn:
			var y := (i - (nn - 1) / 2.0) * rk * 2.0
			var dr := rng.randf_range(-0.0009, 0.0012) if v == 1 else 0.0
			var fz := rng.randf() * TAU
			for a in seg:
				for b in pr:
					var q := []
					for h in [[a, b], [a + 1, b], [a + 1, b + 1], [a, b + 1]]:
						var u: float = TAU * h[0] / seg
						var w: float = TAU * h[1] / pr
						var yy: float = y + sin(u + fz) * rk * 0.18
						var stred := Vector3(cos(u) * (rr + dr), yy, sin(u) * (rr + dr))
						var nor := Vector3(cos(u) * cos(w), sin(w), sin(u) * cos(w))
						q.append([stred + nor * rk, nor, Vector2(u, w)])
					for h in [0, 1, 2, 0, 2, 3]:
						st.set_normal(q[h][1])
						st.set_uv(q[h][2])
						st.add_vertex(q[h][0])
	st.index()
	return st.commit()


## Namontované zariadenie: stred na stene, predná strana +Z (pre strop dole).
static func _model(id: String, velkost: Vector3, spodok := false) -> Node3D:
	var n := Z.model(id)
	if n == null:
		return null
	var w := Node3D.new()
	w.add_child(n)
	var bb := AABB()
	var prvy := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.transform * mi.get_aabb()
		var p = mi.get_parent()
		while p != n and p is Node3D:
			b = p.transform * b
			p = p.get_parent()
		bb = b if prvy else bb.merge(b)
		prvy = false
	if prvy:
		return null
	# predná strana modelu je jeho najtenší rozmer
	var kk: float = min(velkost.x / bb.size.x, velkost.y / bb.size.y)
	n.scale = Vector3.ONE * kk
	n.position = -bb.get_center() * kk
	n.position.z = -bb.position.z * kk
	if spodok:
		# spodok modelu v nule (stojí na zemi)
		n.position.y = -bb.position.y * kk
	w.set_meta("rozmer", bb.size * kk)
	return w


## Kontrolka prístroja: po zapnutí prúdu zasvieti nazeleno (ako v pôvodnej hre).
static func _kontrolka(g: Node3D, velkost: Vector3, pos: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color.hex(0x444444ff)
	var b := TV.bx(g, velkost, m, pos)
	b.name = "Kontrolka"
	b.material_override = m


## Platne sporáka, ktoré sa po zapnutí rozžeravia: mäkká žiara nad platňami modelu.
static func _platne(g: Node3D, y: float) -> void:
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 1, 1, 1))
	gg.set_color(1, Color(1, 1, 1, 0))
	gg.add_point(0.55, Color(1, 1, 1, 0.85))
	gt.gradient = gg
	var ip := 0
	for pl in [[-0.1, 0.19, 0.058], [0.1, 0.205, 0.066], [-0.088, 0.44, 0.09], [0.12, 0.48, 0.054]]:
		ip += 1
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = gt
		m.albedo_color = Color(1, 0.15, 0.04, 0.0)
		var q := PlaneMesh.new()
		q.size = Vector2(pl[2] * 2.3, pl[2] * 2.3)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(pl[0], y + 0.002, pl[1])
		mi.name = "Platna%d" % ip
		g.add_child(mi)


static func namontuj(t: String, it: Dictionary) -> Node3D:
	var g := Node3D.new()
	var mdl: Node3D = null
	if t == "switch":
		mdl = _model("vypinac_4", Vector3(0.086, 0.086, 0.04))
	elif t == "socket":
		mdl = _model("zasuvka_3", Vector3(0.086, 0.086, 0.04))
	if mdl:
		g.add_child(mdl)
		return g
	if t in DETAIL:
		g.add_child(zariadenie(t))
		return g
	var p := vytvor(t, it)
	g.add_child(p)
	match t:
		"switch", "sw6", "socket", "ip44":
			p.rotation = Vector3.ZERO
			p.position = Vector3(0, -0.043, 0.006)
		"box":
			p.rotation.x = PI / 2
		"lamp", "ledp":
			p.rotation.x = PI / 2
		_:
			p.rotation.x = PI / 2
	return g


## Dvojpólová skúšačka podľa pôvodnej hry: žlté telo, gumená rukoväť, displej so stupnicou, druhý hrot na kábli.
static func _skusacka(g: Node3D) -> void:
	var y: Material = Z.material_sady("tester_body", Vector2(9, 9), Color.WHITE) if Z.ma_sadu("tester_body") else TV.plast(0xf2cf1d, 0.42, 0.5)
	if y is StandardMaterial3D:
		y = y.duplicate()
		y.clearcoat_enabled = true
		y.clearcoat = 0.25
		y.uv1_triplanar = true
		y.uv1_scale = Vector3(9, 9, 9)
	var bk: Material = Z.material_sady("rubber_004", Vector2(14, 14), Color(0.54, 0.54, 0.54)) if Z.ma_sadu("rubber_004") else TV.plast(0x1b1d20, 0.62, 0.15)
	if bk is StandardMaterial3D:
		bk = bk.duplicate()
		bk.uv1_triplanar = true
		bk.uv1_scale = Vector3(14, 14, 14)
	var rd := TV.plast(0xc8281e, 0.4)
	var hrot := TV.kov(0xd3d8dc, 0.18)
	var telo := TV.rb(g, 0.048, 0.165, 0.028, 0.013, y, Vector3(0, 0.02, -0.005))
	telo.rotation.x = -PI / 2
	var ruk := TV.rb(g, 0.052, 0.075, 0.031, 0.014, bk, Vector3(0, 0.02, 0.035))
	ruk.rotation.x = -PI / 2
	for k in 5:
		TV.bx(g, Vector3(0.054, 0.003, 0.006), bk, Vector3(0, 0.02, 0.006 + k * 0.013))
	var ram := TV.rb(g, 0.036, 0.052, 0.003, 0.004, bk, Vector3(0, 0.0335, -0.03))
	ram.rotation.x = -PI / 2
	# displej so stupnicou
	var d := Node3D.new()
	d.position = Vector3(0, 0.0352, -0.03)
	d.rotation.x = -PI / 2
	g.add_child(d)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color.hex(0x16241bff)
	dm.roughness = 0.08
	dm.clearcoat_enabled = true
	dm.clearcoat = 1.0
	dm.emission_enabled = true
	dm.emission = Color(0.05, 0.09, 0.06)
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.045)
	TV.mi(d, q, dm, Vector3.ZERO)
	var hodnoty := ["400", "230", "120", "50", "24", "12"]
	for k in 6:
		var yy := 0.019 - k * 0.0066
		var led := CylinderMesh.new()
		led.top_radius = 0.0019
		led.bottom_radius = 0.0019
		led.height = 0.0005
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color.hex(0x3a1410ff) if k < 2 else Color.hex(0x13301bff)
		var l := TV.mi(d, led, lm, Vector3(-0.0093, yy, 0.0003), Vector3(PI / 2, 0, 0))
		l.name = "Led%d" % k
		var t := Label3D.new()
		t.text = hodnoty[k] + " V"
		t.font_size = 32
		t.pixel_size = 0.00012
		t.modulate = Color(0.85, 0.89, 0.85)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.position = Vector3(-0.0055, yy, 0.0004)
		t.double_sided = false
		d.add_child(t)
	# potlač
	var n := Node3D.new()
	n.position = Vector3(0, 0.0346, 0.012)
	n.rotation.x = -PI / 2
	g.add_child(n)
	var nm := StandardMaterial3D.new()
	nm.albedo_color = Color.hex(0x16171aff)
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.036, 0.018)
	TV.mi(n, q2, nm, Vector3.ZERO)
	for r in [[JZ.t("SKÚŠAČKA"), Color(0.95, 0.82, 0.13), 0.0045, 0.00016], [JZ.t("12 – 1000 V  AC/DC"), Color(0.91, 0.91, 0.91), -0.001, 0.0001], [JZ.t("CAT IV 600 V · IP65"), Color(0.78, 0.78, 0.78), -0.0058, 0.00008]]:
		var t := Label3D.new()
		t.text = r[0]
		t.font_size = 32
		t.pixel_size = r[3]
		t.modulate = r[1]
		t.position = Vector3(0, r[2], 0.0003)
		t.double_sided = false
		n.add_child(t)
	# hrot
	TV.cy(g, 0.012, 0.008, 0.022, bk, Vector3(0, 0.02, -0.095), Vector3(PI / 2, 0, 0), 20)
	TV.cy(g, 0.0055, 0.0042, 0.018, rd, Vector3(0, 0.02, -0.113), Vector3(PI / 2, 0, 0), 14)
	TV.cy(g, 0.0022, 0.0012, 0.016, hrot, Vector3(0, 0.02, -0.128), Vector3(PI / 2, 0, 0), 10)
	# druhý hrot
	var p2 := Node3D.new()
	p2.name = "DruhyHrot"
	p2.position = Vector3(0.08, 0.012, 0.02)
	g.add_child(p2)
	TV.cy(p2, 0.0105, 0.0105, 0.085, bk, Vector3.ZERO, Vector3(PI / 2, 0, 0), 18)
	TV.cy(p2, 0.012, 0.012, 0.012, y, Vector3(0, 0, 0.032), Vector3(PI / 2, 0, 0), 18)
	TV.cy(p2, 0.0055, 0.0042, 0.018, rd, Vector3(0, 0, -0.05), Vector3(PI / 2, 0, 0), 14)
	TV.cy(p2, 0.0022, 0.0012, 0.016, hrot, Vector3(0, 0, -0.066), Vector3(PI / 2, 0, 0), 10)
	# kábel medzi hrotmi
	var body := PackedVector3Array([Vector3(0, 0.02, 0.08), Vector3(0.005, 0.016, 0.12), Vector3(0.03, 0.008, 0.16), Vector3(0.07, 0.004, 0.14), Vector3(0.085, 0.008, 0.1), Vector3(0.08, 0.012, 0.065)])
	var kab := preload("res://skripty/kable.gd").trubica(body, Color.hex(0x141517ff), 0.0032)
	kab.name = "KabelHrotov"
	g.add_child(kab)
