extends RefCounted
## Priečelia domov v dedine: okná so šambránami a okenicami, dvere podľa domu, rímsy, nárožia, štíty,
## strieška nad dverami, lampáš, brány a kostol. Stavia do uzlov, ktoré potom dedina zlepí do väčších sietí.

const TV := preload("res://skripty/tvary.gd")
const Z := preload("res://skripty/zdroje.gd")
const NAD := preload("res://skripty/nadoby.gd")
const ATLAS := preload("res://textury/fasady.png")

## Ako vyzerá ktorý dom: šambrána (farba alebo -1), tvar okna, delenie okna, okenice, dvere, rok v štíte…
const DOMY := {
	"jano": {"delenie": "tabulky", "ram": 0x4f3a29, "dvere": ["stodola"]},
	"hrusova": {"sambrana": 0xf6f0e0, "okno": "obluk", "delenie": "tabulky", "ram": 0xe9e3d2, "okenice": 0x35614b, "dvere": ["panel", 0x35614b], "rok": "1926"},
	"kovac": {"sambrana": 0xf7f1df, "okno": "usi", "delenie": "T", "dvere": ["panel", 0x6a3a22], "narozie": true},
	"dielna": {"delenie": "dve", "dvere": ["ocelove"]},
	"kulturny": {"sambrana": 0xf3ead0, "okno": "obluk", "delenie": "T", "dvere": ["dvoj", 0x5a2a1c], "narozie": true, "pasy": true},
	"kostol": {"dvere": []},
	"fara": {"sambrana": 0xfaf5e8, "okno": "obluk", "delenie": "tabulky", "dvere": ["panel", 0x4f3222], "narozie": true},
	"skola": {"sambrana": 0xf6eed8, "okno": "rovna", "delenie": "T", "dvere": ["skolske"], "narozie": true, "pasy": true},
	"skolka": {"sambrana": 0xffffff, "okno": "rovna", "delenie": "dve", "dvere": ["skolkarske"], "bodky": true},
	"gregusova": {"sambrana": 0xf4f2ea, "okno": "rovna", "delenie": "tabulky", "ram": 0xe9e3d2, "okenice": 0x7a2f24, "dvere": ["panel", 0x7a2f24], "rok": "1938"},
	"novy": {"delenie": "jedno", "ram": 0x33363b, "dvere": ["moderne"]},
	"zbrojnica": {"sambrana": -1, "delenie": "dve", "dvere": ["ocelove"], "pasy": true},
	"urad": {"sambrana": 0xf8f1de, "okno": "usi", "delenie": "T", "dvere": ["panel", 0x47301f], "narozie": true},
	"dom_a": {"sambrana": 0xf4ede0, "okno": "rovna", "delenie": "T", "dvere": ["domove"]},
	"dom_b": {"sambrana": 0xf7f7f2, "okno": "obluk", "delenie": "tabulky", "ram": 0xe9e3d2, "okenice": 0x2f5680, "dvere": ["panel", 0x2f5680], "rok": "1931"},
	"dom_c": {"sambrana": 0xe2cfae, "okno": "usi", "delenie": "T", "dvere": ["domove"]},
	"dom_d": {"sambrana": 0xf5eddb, "okno": "rovna", "delenie": "tabulky", "ram": 0x6b4a32, "okenice": 0x6b5a2c, "dvere": ["panel", 0x6b5a2c], "rok": "1919"},
}

var D        # dedina
var N        # nádoby a dvere (dosky s kresbou dreva, rúrky, kľučky)
static var _mt := {}


func _init(dedina) -> void:
	D = dedina
	N = NAD.new(dedina)


static func dom(id: String) -> Dictionary:
	return DOMY.get(id, {})


# --- pomôcky ------------------------------------------------------------------------------------

func jf(c: int, drs := 0.7, kov := 0.0) -> StandardMaterial3D:
	return D._jednofarebny(c, drs, kov)


func kv(g: Node3D, v: Vector3, mt: Material, p: Vector3, tien := true) -> MeshInstance3D:
	return D.kvader(v.x, v.y, v.z, mt, p, g, tien)


## Obrys otvoru (proti smeru hodín od ľavého dolného rohu); obluk = o koľko je stred vyšší než päty.
static func obrys(w: float, v: float, obluk: float, seg := 12) -> PackedVector2Array:
	var b := PackedVector2Array([Vector2(-w / 2, -v / 2), Vector2(w / 2, -v / 2)])
	var yp := v / 2 - obluk
	if obluk <= 0.001:
		for i in seg + 1:
			b.append(Vector2(lerpf(w / 2, -w / 2, float(i) / seg), v / 2))
		return b
	# kružnica cez päty a vrchol
	var r := (w * w / 4.0 + obluk * obluk) / (2.0 * obluk)
	var a := asin(clampf(w / 2 / r, 0.0, 1.0))
	if obluk > w / 2:
		a = PI - a
	for i in seg + 1:
		var u := lerpf(a, -a, float(i) / seg)
		b.append(Vector2(sin(u) * r, yp + obluk - r + cos(u) * r))
	return b


## Plochý útvar vytiahnutý zo steny (z0 → z1); UV v metroch.
func tvar(g: Node3D, b: PackedVector2Array, z0: float, z1: float, mt: Material, p: Vector3, uv_mier := Vector2.ONE, uv_pos := Vector2.ZERO) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := Geometry2D.triangulate_polygon(b)
	var plocha := 0.0
	for i in b.size():
		plocha += b[i].cross(b[(i + 1) % b.size()])
	for i in range(0, tri.size(), 3):
		var q := [b[tri[i]], b[tri[i + 1]], b[tri[i + 2]]]
		if (q[1] - q[0]).cross(q[2] - q[0]) > 0.0:
			q = [q[0], q[2], q[1]]
		for v in q:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(v.x, -v.y) * uv_mier + uv_pos)
			st.add_vertex(Vector3(v.x, v.y, z1))
	if z1 - z0 > 0.0005:
		for i in b.size():
			var a := b[i]
			var c := b[(i + 1) % b.size()]
			if a.distance_to(c) < 0.0001:
				continue
			var n2 := Vector2(c.y - a.y, a.x - c.x).normalized() * (1.0 if plocha > 0.0 else -1.0)
			_pas(st, a, c, z0, z1, Vector3(n2.x, n2.y, 0))
	st.generate_tangents()
	return TV.mi(g, preload("res://skripty/polia.gd").hotovo(st), mt, p)


static func _pas(st: SurfaceTool, a: Vector2, c: Vector2, z0: float, z1: float, n: Vector3) -> void:
	var v := [Vector3(a.x, a.y, z0), Vector3(c.x, c.y, z0), Vector3(c.x, c.y, z1), Vector3(a.x, a.y, z1)]
	var gn: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
	var por := [0, 2, 1, 0, 3, 2] if gn.dot(n) > 0.0 else [0, 1, 2, 0, 2, 3]
	var d := a.distance_to(c)
	var uv := [Vector2(0, z0), Vector2(d, z0), Vector2(d, z1), Vector2(0, z1)]
	for h in por:
		st.set_normal(n)
		st.set_uv(uv[h])
		st.add_vertex(v[h])


## Rám medzi vnútorným a vonkajším obrysom (rovnaký počet bodov): čelo, vonkajší a vnútorný bok.
func ram(g: Node3D, vn: PackedVector2Array, vo: PackedVector2Array, z0: float, z1: float, mt: Material, p: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in vn.size():
		var j := (i + 1) % vn.size()
		var q := [vn[i], vn[j], vo[j], vo[i]]
		for t in [[0, 1, 2], [0, 2, 3]]:
			var a: Vector2 = q[t[0]]
			var b: Vector2 = q[t[1]]
			var c: Vector2 = q[t[2]]
			var pl := (b - a).cross(c - a)
			if absf(pl) < 1e-9:
				continue
			for v in ([a, c, b] if pl > 0.0 else [a, b, c]):
				st.set_normal(Vector3.BACK)
				st.set_uv(Vector2(v.x, -v.y))
				st.add_vertex(Vector3(v.x, v.y, z1))
		for s in [0, 1]:
			var a: Vector2 = (vo if s == 0 else vn)[i]
			var c: Vector2 = (vo if s == 0 else vn)[j]
			if a.distance_to(c) < 0.0001:
				continue
			var n2 := Vector2(c.y - a.y, a.x - c.x).normalized()
			if s == 1:
				n2 = -n2
			_pas(st, a, c, z0, z1, Vector3(n2.x, n2.y, 0))
	st.generate_tangents()
	return TV.mi(g, preload("res://skripty/polia.gd").hotovo(st), mt, p)


func kresba(r: Rect2, sila := 0.0) -> Material:
	var k := "f%s|%s" % [r, sila]
	if not _mt.has(k):
		var x := StandardMaterial3D.new()
		x.albedo_texture = ATLAS
		x.uv1_scale = Vector3(r.size.x / 1024.0, r.size.y / 1024.0, 1)
		x.uv1_offset = Vector3(r.position.x / 1024.0, r.position.y / 1024.0, 0)
		x.roughness = 0.45
		x.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if sila > 0.0:
			x.emission_enabled = true
			x.emission_texture = ATLAS
			x.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			x.emission = Color(1, 0.93, 0.82)
			x.emission_energy_multiplier = sila
			x.albedo_color = Color(0.35, 0.35, 0.35)
		_mt[k] = x
	return _mt[k]


# --- okno ---------------------------------------------------------------------------------------

## Okno na stene: sklo, rám s krídlami a priečkami, šambrána, parapet s konzolami, okenice.
func okno(g: Node3D, x: float, y: float, z: float, w: float, v: float, sklo: Material, st: Dictionary) -> void:
	var p := Vector3(x, y, z)
	var obl := 0.1 if str(st.get("okno", "")) == "obluk" else 0.0
	var ram_m := jf(int(st.get("ram", 0xf3f1ea)), 0.45)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w - 0.04, v - 0.04)
	q.mesh = qm
	q.material_override = sklo
	q.position = p + Vector3(0, 0, 0.012)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(q)
	# rám okna a krídla
	ram(g, obrys(w - 0.12, v - 0.12, obl), obrys(w, v, obl), 0.0, 0.05, ram_m, p)
	var del: String = st.get("delenie", "dve")
	var yp := v * 0.17      # poloha vodorovnej priečky (okno tvaru T)
	if del != "jedno":
		kv(g, Vector3(0.075, v - 0.1, 0.046), ram_m, p + Vector3(0, 0, 0.024), false)
		kv(g, Vector3(0.026, v - 0.12, 0.014), ram_m, p + Vector3(0, 0, 0.052), false)
	else:
		kv(g, Vector3(0.06, v - 0.1, 0.04), ram_m, p + Vector3(w * 0.17, 0, 0.022), false)
	if del == "T":
		kv(g, Vector3(w - 0.1, 0.075, 0.048), ram_m, p + Vector3(0, yp, 0.025), false)
	for s in [-1, 1]:
		if del == "jedno":
			break
		# rámiky krídel
		var ws := (w - 0.12 - 0.075) / 2
		var xs: float = s * (0.0375 + ws / 2)
		for q2 in [-1, 1]:
			kv(g, Vector3(0.034, v - 0.12, 0.03), ram_m, p + Vector3(xs + q2 * (ws / 2 - 0.017), 0, 0.018), false)
			kv(g, Vector3(ws, 0.034, 0.03), ram_m, p + Vector3(xs, q2 * (v / 2 - 0.077), 0.018), false)
		if del == "tabulky":
			for t in [-0.17, 0.17]:
				kv(g, Vector3(ws, 0.02, 0.022), ram_m, p + Vector3(xs, t * v * 0.98, 0.016), false)
		if del == "T":
			for dy in [-0.055, 0.055]:
				kv(g, Vector3(ws, 0.034, 0.03), ram_m, p + Vector3(xs, yp + dy, 0.018), false)
		if s > 0:
			kv(g, Vector3(0.014, 0.075, 0.02), jf(0xc9ced3, 0.3, 0.8), p + Vector3(0.018, -v * 0.08, 0.058), false)
	# šambrána
	var sf := int(st.get("sambrana", -1))
	var sir := 0.095 if st.has("okenice") else 0.135
	if sf >= 0:
		var sm := jf(sf, 0.88)
		var dolu := 0.0
		var vo := obrys(w + sir * 2, v + sir + dolu, obl)
		for i in vo.size():
			vo[i] += Vector2(0, sir / 2)
		if str(st.get("okno", "")) == "usi":
			# „uši“: šambrána sa hore rozšíri
			ram(g, obrys(w, v, obl), vo, 0.0, 0.055, sm, p)
			for s in [-1, 1]:
				kv(g, Vector3(0.075, 0.26, 0.055), sm, p + Vector3(s * (w / 2 + sir + 0.03), v / 2 + sir - 0.13, 0.0275), false)
			kv(g, Vector3(w + sir * 2 + 0.24, 0.05, 0.1), sm, p + Vector3(0, v / 2 + sir + 0.02, 0.05), false)
			kv(g, Vector3(w + sir * 2 + 0.18, 0.03, 0.075), sm, p + Vector3(0, v / 2 + sir - 0.02, 0.0375), false)
		else:
			ram(g, obrys(w, v, obl), vo, 0.0, 0.055, sm, p)
			if obl > 0.0:
				# klenák uprostred oblúka
				tvar(g, PackedVector2Array([Vector2(-0.055, v / 2 - 0.02), Vector2(0.055, v / 2 - 0.02), Vector2(0.085, v / 2 + sir + 0.045), Vector2(-0.085, v / 2 + sir + 0.045)]), 0.0, 0.08, sm, p)
	# parapet: plech so spádom na murovanej lište
	var sp := w + (sir * 2 + 0.06 if sf >= 0 else 0.22)
	kv(g, Vector3(sp, 0.07, 0.075), jf(sf if sf >= 0 else 0xbdb9ae, 0.88), p + Vector3(0, -v / 2 - 0.05, 0.0375), false)
	var pl := kv(g, Vector3(sp + 0.05, 0.014, 0.17), jf(0x7d6a58 if sf >= 0 else 0x8c8b86, 0.5, 0.3), p + Vector3(0, -v / 2 - 0.004, 0.08), false)
	pl.rotation.x = 0.14
	# okenice otvorené k stene: rám, výplň zo zvislých dosiek, vyrezané srdiečko, pánty
	if st.has("okenice"):
		var om := jf(int(st["okenice"]), 0.6)
		var ot := jf(Color.hex((int(st["okenice"]) << 8) | 0xff).darkened(0.35).to_rgba32() >> 8, 0.7)
		var so := 0.36
		for s in [-1, 1]:
			var o := p + Vector3(s * (w / 2 + sir + so / 2 + 0.012), 0, 0)
			for k in 3:
				kv(g, Vector3(so / 3 - 0.004, v - 0.02, 0.018), om, o + Vector3((k - 1) * so / 3, 0, 0.03), false)
			for ys in [-0.34, 0.34]:
				kv(g, Vector3(so - 0.02, 0.085, 0.02), om, o + Vector3(0, ys * v, 0.049), false)
				kv(g, Vector3(so * 0.62, 0.022, 0.006), jf(0x26241f, 0.6, 0.5), o + Vector3(-s * so * 0.17, ys * v, 0.062), false)
			var b := PackedVector2Array()
			for k in 20:
				var u := TAU * k / 20.0
				b.append(Vector2(0.052 * pow(sin(u), 3.0), 0.0033 * (13.0 * cos(u) - 5.0 * cos(2 * u) - 2.0 * cos(3 * u) - cos(4 * u))))
			tvar(g, b, 0.039, 0.0405, ot, o + Vector3(0, 0.05, 0))


# --- dvere --------------------------------------------------------------------------------------

## Vchodové dvere: krídlo do uzla pántu (otvára sa), zárubňa, strieška na vzperách a lampáš.
func dvere(g: Node3D, b: Dictionary, pant: Node3D, x: float, sirka: float, vyska: float, zd: float, svieti: bool) -> void:
	var s: Dictionary = dom(b["id"])
	var ty: Array = s.get("dvere", ["domove"])
	var typ: String = ty[0] if not ty.is_empty() else ""
	var prah := 0.08
	var mier := Vector3(sirka / 0.9, (vyska - prah) / 2.02, 1.0)
	var kr := Node3D.new()
	kr.position = Vector3(sirka * 0.5, prah, 0.006)
	kr.scale = mier
	pant.add_child(kr)
	var za := Node3D.new()
	za.position = Vector3(x, prah, zd + 0.042)
	za.scale = mier
	g.add_child(za)
	match typ:
		"panel":
			_panel(za, kr, int(ty[1]), svieti, false)
		"dvoj":
			_panel(za, kr, int(ty[1]), svieti, true)
		"moderne":
			_moderne(za, kr, svieti)
		_:
			N.kap = {"short": "Zbrojnica pred polnocou"} if b["id"] == "zbrojnica" else {"short": str(b["id"])}
			N.dvere(typ, za, kr)
	# tmavá chodba za dverami
	kv(g, Vector3(sirka, vyska - prah, 0.004), jf(0x0d0b09, 0.95), Vector3(x, (vyska + prah) / 2, zd + 0.043), false)


## Natreté dvere s kazetami dole a zasklením hore; dvoj = dvojkrídlové.
func _panel(za: Node3D, kr: Node3D, farba: int, svieti: bool, dvoj: bool) -> void:
	var a: Material = N.nater(farba, 0.42)
	var t: Material = N.nater(Color.hex((farba << 8) | 0xff).darkened(0.22).to_rgba32() >> 8, 0.5)
	var mo := TV.kov(0xb08a45, 0.3)
	var k := Node3D.new()
	kr.add_child(k)
	var sk := _sklo_dveri(svieti)
	var kridla := [[-0.225, 0.45], [0.225, 0.45]] if dvoj else [[0.0, 0.9]]
	for q in kridla:
		var cx: float = q[0]
		var w: float = q[1]
		var st := 0.075 if dvoj else 0.115
		for s in [-1, 1]:
			N.lata(k, Vector3(st, 2.02, 0.042), a, Vector3(cx + s * (w / 2 - st / 2), 1.01, 0.022), 1, 0.004)
		var wi := w - 2 * st
		for r in [[0.11, 0.22], [0.86, 0.13], [1.945, 0.15]]:
			N.lata(k, Vector3(wi, r[1], 0.042), a, Vector3(cx, r[0], 0.022), 0, 0.004)
		# spodná kazeta so skosenou výplňou a lištou
		N.lata(k, Vector3(wi, 0.58, 0.014), t, Vector3(cx, 0.508, 0.016), 1, 0.002)
		N.lata(k, Vector3(wi - 0.09, 0.49, 0.018), a, Vector3(cx, 0.508, 0.026), 1, 0.0085)
		# zasklenie s priečkami, hore oblúk
		N.obrazok(k, wi, 0.95, sk, Vector3(cx, 1.396, 0.016))
		var n := 1 if dvoj else 2
		for i in range(1, n):
			N.lata(k, Vector3(0.03, 0.95, 0.034), a, Vector3(cx + (float(i) / n - 0.5) * wi, 1.396, 0.022), 1, 0.004)
		N.lata(k, Vector3(wi, 0.026, 0.03), a, Vector3(cx, 1.6, 0.022), 0, 0.004)
		var pw := wi / n
		for i in n:
			var c := Vector3(cx + ((i + 0.5) / n - 0.5) * wi, 1.8, 0.0)
			# výplň rohov nad oblúkom
			var ob := obrys(pw - 0.02, 0.36, 0.12, 8)
			var vo := obrys(pw + 0.01, 0.4, 0.0, 8)
			ram(k, ob, vo, 0.016, 0.034, a, c + Vector3(0, -0.02, 0))
	if dvoj:
		N.lata(k, Vector3(0.04, 2.0, 0.02), t, Vector3(0.0, 1.01, 0.05), 1, 0.006)
	# štrbina na listy, kľučka, okopový plech
	if not dvoj:
		TV.rb(k, 0.22, 0.045, 0.006, 0.006, mo, Vector3(0, 0.86, 0.046))
	N._klucka(k, mo, 0.044)
	TV.rb(k, 0.84 if not dvoj else 0.86, 0.12, 0.003, 0.004, mo, Vector3(0, 0.085, 0.0445))
	N._hotovo(k)
	# murovaná zárubňa s klenákom
	var ka := jf(0xd8d2c2, 0.9)
	kv(za, Vector3(0.13, 2.06, 0.1), ka, Vector3(-0.515, 1.03, 0.05))
	kv(za, Vector3(0.13, 2.06, 0.1), ka, Vector3(0.515, 1.03, 0.05))
	kv(za, Vector3(1.2, 0.15, 0.115), ka, Vector3(0, 2.115, 0.0575))
	kv(za, Vector3(1.28, 0.045, 0.16), ka, Vector3(0, 2.2, 0.08))
	for s in [-1, 1]:
		kv(za, Vector3(0.16, 0.22, 0.125), ka, Vector3(s * 0.515, 0.11, 0.0625))


func _sklo_dveri(svieti: bool) -> Material:
	var k := "sklo_dveri%s" % svieti
	if not _mt.has(k):
		var x := StandardMaterial3D.new()
		x.roughness = 0.1
		if svieti:
			var gt := GradientTexture2D.new()
			gt.fill = GradientTexture2D.FILL_RADIAL
			gt.fill_from = Vector2(0.5, 0.25)
			gt.fill_to = Vector2(1.1, 1.0)
			var gg := Gradient.new()
			gg.set_color(0, Color(1.0, 0.86, 0.6))
			gg.set_color(1, Color(0.3, 0.17, 0.08))
			gt.gradient = gg
			x.albedo_color = Color(0.2, 0.15, 0.1)
			x.emission_enabled = true
			x.emission_texture = gt
			x.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			x.emission = Color(1, 1, 1)
			x.emission_energy_multiplier = 0.9
		else:
			x.albedo_color = Color(0.035, 0.045, 0.06)
			x.metallic = 0.4
		_mt[k] = x
	return _mt[k]


## Dvere novostavby: antracit, zvislé okienko, dlhé nerezové madlo.
func _moderne(za: Node3D, kr: Node3D, svieti: bool) -> void:
	var a: Material = N.lak(0x2e3136, 0.38)
	var ko := TV.kov(0xd0d4d8, 0.2)
	var k := Node3D.new()
	kr.add_child(k)
	TV.rb(k, 0.9, 2.02, 0.05, 0.006, a, Vector3(0, 1.01, 0.02))
	for i in 5:
		TV.bx(k, Vector3(0.6, 0.006, 0.003), TV.mat(0x141517, 0.8), Vector3(0.1, 0.35 + i * 0.33, 0.046))
	N.obrazok(k, 0.13, 1.7, _sklo_dveri(svieti), Vector3(-0.29, 1.05, 0.0465))
	for s in [-1, 1]:
		TV.bx(k, Vector3(0.012, 1.72, 0.008), ko, Vector3(-0.29 + s * 0.071, 1.05, 0.047))
	TV.cy(k, 0.013, 0.013, 1.1, ko, Vector3(0.36, 1.05, 0.095), Vector3.ZERO, 14)
	for y in [0.62, 1.48]:
		TV.cy(k, 0.009, 0.009, 0.05, ko, Vector3(0.36, y, 0.07), Vector3(PI / 2, 0, 0), 12)
	N._hotovo(k)
	var ra := jf(0x33363b, 0.45)
	for s in [-1, 1]:
		kv(za, Vector3(0.07, 2.08, 0.07), ra, Vector3(s * 0.485, 1.04, 0.035))
	kv(za, Vector3(1.04, 0.07, 0.07), ra, Vector3(0, 2.055, 0.035))


## Vrkoč cesnaku alebo cibule: hlávky po dvoch, stenčujúci sa vrkoč a slučka na zavesenie.
func _vrkoc(g: Node3D, p: Vector3, n: int, cibula: bool) -> void:
	var u := Node3D.new()
	u.position = p
	g.add_child(u)
	var hlavky := [0xb06a26, 0xc07c34, 0x9c5a22] if cibula else [0xcfc3ab, 0xd8ccb8, 0xc2b196]
	var st := TV.mat(0xb39a63, 0.95)
	for i in n:
		for s in [-1.0, 1.0]:
			var x: float = s * 0.034 * (1.0 - 0.35 * i / n)
			var h := TV.lathe(u, [[0.0, -0.026], [0.01, -0.027], [0.027, -0.012], [0.03, 0.0], [0.024, 0.015], [0.01, 0.027], [0.005, 0.042], [0.0, 0.043]], TV.plast(hlavky[(i * 2 + int(s > 0.0)) % 3], 0.6, 0.1), Vector3(x, -0.36 + i * 0.05 + (0.012 if s > 0.0 else 0.0), 0.03), Vector3(0.5, 0.0, -s * 0.7), 14)
			h.scale = Vector3.ONE * (1.05 - 0.25 * i / n)
		TV.rb(u, 0.036 - 0.014 * i / n, 0.052, 0.024, 0.01, st, Vector3(0, -0.345 + i * 0.05, 0.008)).rotation.z = 0.35 * (1 if i % 2 else -1)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.014
	tm.outer_radius = 0.021
	tm.rings = 16
	tm.ring_segments = 6
	TV.mi(u, tm, st, Vector3(0, -0.34 + n * 0.05, 0.008), Vector3(PI / 2, 0, 0))


## Veľké perníkové srdcia na stuhách, aké visia na jarmokoch.
func _srdcia(g: Node3D, sx: float) -> void:
	for k in 2:
		var o := PackedVector2Array()
		var o2 := PackedVector2Array()
		for q in 28:
			var u := TAU * q / 28.0
			var c := Vector2(pow(sin(u), 3.0), 0.0625 * (13.0 * cos(u) - 5.0 * cos(2 * u) - 2.0 * cos(3 * u) - cos(4 * u)))
			o.append(c * 0.105)
			o2.append(c * 0.088)
		var h := Node3D.new()
		h.position = Vector3(sx - 0.12 + k * 0.24, 1.86, -0.44)
		h.rotation = Vector3(-0.06, 0, (k * 2 - 1) * 0.06)
		g.add_child(h)
		tvar(h, o, 0.0, 0.018, jf(0x6a3512, 0.8), Vector3.ZERO)
		tvar(h, o2, 0.018, 0.021, jf([0xf4efe4, 0xb3261e][k], 0.6), Vector3.ZERO)
		for b in 9:
			var u := TAU * b / 9.0
			TV.cy(h, 0.007, 0.007, 0.006, jf([0xb3261e, 0xf4efe4][k], 0.6), Vector3(cos(u) * 0.045, sin(u) * 0.04 + 0.004, 0.022), Vector3(PI / 2, 0, 0), 10)
		for s in [-1.0, 1.0]:
			var l := TV.rb(h, 0.012, 0.22, 0.002, 0.0008, jf(0xb3261e, 0.7), Vector3(s * 0.034, 0.165, 0.008))
			l.rotation.z = s * 0.33


## Debnička s jablkami.
func _jablka(g: Node3D, p: Vector3, farby: Array, sem: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sem
	var dr: Material = N.drevo("rough_wood", Color(0.86, 0.68, 0.48), 1.0)
	var u := Node3D.new()
	u.position = p
	u.rotation.x = 0.28
	g.add_child(u)
	kv(u, Vector3(0.44, 0.012, 0.28), dr, Vector3(0, 0.006, 0))
	for s in [-1, 1]:
		for k in 2:
			N.lata(u, Vector3(0.46, 0.045, 0.012), dr, Vector3(0, 0.03 + k * 0.055, s * 0.146), 0, 0.003)
			N.lata(u, Vector3(0.012, 0.045, 0.28), dr, Vector3(s * 0.226, 0.03 + k * 0.055, 0), 2, 0.003)
	for r in 2:
		for i in 15:
			var v := rng.randf_range(0.031, 0.037)
			var m := TV.plast(farby[rng.randi() % farby.size()], 0.28, 0.6)
			var a := TV.lathe(u, [[0.0, -0.8], [0.25, -0.86], [0.7, -0.62], [0.98, 0.0], [0.86, 0.55], [0.45, 0.82], [0.16, 0.74], [0.0, 0.6]], m, Vector3(-0.176 + (i % 5) * 0.088 + rng.randf_range(-0.008, 0.008) + r * 0.02, 0.044 + r * 0.054, -0.094 + (i / 5) * 0.094 + rng.randf_range(-0.006, 0.006)), Vector3(rng.randf_range(-0.9, 0.9), rng.randf() * TAU, rng.randf_range(-0.9, 0.9)), 14)
			a.scale = Vector3.ONE * v
			TV.cy(a, 0.04, 0.05, 0.5, TV.mat(0x4a3018, 0.9), Vector3(0, 0.85, 0), Vector3(0.2, 0, 0.1), 5)


## Strieška nad dverami: drevená na šikmých vzperách so škridlami, pri verejných budovách sklená doska na tiahlach.
func strieska(g: Node3D, b: Dictionary, x: float, y: float, z: float, sirka: float, krytina: Material) -> void:
	var typ: String = b["typ"]
	if typ == "stodola" or typ == "urad":
		return
	if not b.get("stit", false) and float(b["h"]) < 3.15 and typ != "novy" and typ != "dielna":
		return   # nízky dom: dvere kryje presah strechy, strieška by do nej zasahovala
	if typ in ["novy", "skola", "skolka", "zbrojnica", "dielna"]:
		var ko := jf(0x4a4e53, 0.4, 0.6)
		var sk := StandardMaterial3D.new()
		if _mt.has("strieska_sklo"):
			sk = _mt["strieska_sklo"]
		else:
			sk.albedo_color = Color(0.55, 0.66, 0.7, 0.35)
			sk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sk.roughness = 0.08
			_mt["strieska_sklo"] = sk
		var pl := kv(g, Vector3(sirka + 0.5, 0.018, 0.9), sk, Vector3(x, y, z + 0.46), false)
		pl.rotation.x = 0.06
		pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kv(g, Vector3(sirka + 0.54, 0.05, 0.04), ko, Vector3(x, y + 0.02, z + 0.02))
		for s in [-1, 1]:
			var xs: float = x + s * (sirka / 2 + 0.1)
			D._rura(Vector3(xs, y + 0.42, z + 0.02), Vector3(xs, y + 0.0, z + 0.78), 0.011, ko, g)
			kv(g, Vector3(0.05, 0.05, 0.05), ko, Vector3(xs, y, z + 0.78))
			kv(g, Vector3(0.07, 0.1, 0.02), ko, Vector3(xs, y + 0.42, z + 0.01))
		return
	var dr: Material = N.drevo("rough_wood", Color(0.62, 0.44, 0.31), 1.2)
	var sk2 := 0.42
	for s in [-1, 1]:
		var xs: float = x + s * (sirka / 2 + 0.16)
		N.lata(g, Vector3(0.07, 0.62, 0.06), dr, Vector3(xs, y - 0.16, z + 0.03), 1, 0.008)
		N.lata(g, Vector3(0.07, 0.07, 0.72), dr, Vector3(xs, y + 0.06, z + 0.36), 2, 0.008)
		var vz: MeshInstance3D = N.lata(g, Vector3(0.055, 0.055, 0.68), dr, Vector3(xs, y - 0.17, z + 0.3), 2, 0.008)
		vz.rotation.x = -0.72
	# krokvy a škridly so spádom od steny
	var sp := Node3D.new()
	sp.position = Vector3(x, y + 0.28, z + 0.0)
	sp.rotation.x = sk2
	g.add_child(sp)
	N.lata(sp, Vector3(sirka + 0.62, 0.028, 0.92), dr, Vector3(0, 0.0, 0.44), 0, 0.004)
	var q := MeshInstance3D.new()
	q.mesh = _skridly(sirka + 0.68, 0.96)
	q.material_override = krytina
	q.position = Vector3(0, 0.022, -0.02)
	sp.add_child(q)
	N.lata(g, Vector3(sirka + 0.6, 0.09, 0.03), dr, Vector3(x, y - 0.075 + 0.0, z + 0.86), 0, 0.006)


static var _skr := {}


## Šikmá plocha krytá škridlami (vlnky v priereze), UV ako na veľkej streche.
static func _skridly(w: float, d: float) -> ArrayMesh:
	var k := "%.2f|%.2f" % [w, d]
	if _skr.has(k):
		return _skr[k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n := int(w / 0.03)
	for i in n:
		for r in 3:
			var xs := [w * (float(i) / n - 0.5), w * (float(i + 1) / n - 0.5)]
			var zs := [d * r / 3.0, d * (r + 1) / 3.0]
			var b := []
			for q in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var x: float = xs[q[0]]
				var z: float = zs[q[1]]
				b.append(Vector3(x, 0.022 * absf(sin(x / 0.19 * PI)) + (0.018 if q[1] == 1 else 0.0), z))
			for h in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(b[h].x, b[h].z))
				st.add_vertex(b[h])
	# hrubá spodná hrana škridiel
	for i in n:
		var x0 := w * (float(i) / n - 0.5)
		var x1 := w * (float(i + 1) / n - 0.5)
		var a := Vector3(x0, 0.022 * absf(sin(x0 / 0.19 * PI)) + 0.018, d)
		var c := Vector3(x1, 0.022 * absf(sin(x1 / 0.19 * PI)) + 0.018, d)
		st.set_smooth_group(1)
		for v in [a, c, Vector3(c.x, -0.02, d), a, Vector3(c.x, -0.02, d), Vector3(a.x, -0.02, d)]:
			st.set_uv(Vector2(v.x, v.y + d))
			st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	_skr[k] = preload("res://skripty/polia.gd").hotovo(st, true)
	return _skr[k]


## Kovaný lampáš vedľa dverí.
func lampas(g: Node3D, p: Vector3, svieti: bool) -> void:
	var ko := jf(0x1c1d1f, 0.5, 0.5)
	kv(g, Vector3(0.09, 0.2, 0.02), ko, p + Vector3(0, 0.02, -0.09), false)
	D._rura(p + Vector3(0, 0.08, -0.08), p + Vector3(0, 0.17, 0.0), 0.009, ko, g)
	D._rura(p + Vector3(0, 0.17, 0.0), p + Vector3(0, 0.17, 0.06), 0.009, ko, g)
	var c := p + Vector3(0, 0, 0.06)
	var sk: Material = D._ziari(Color(1.0, 0.85, 0.6), 4.0) if svieti else jf(0x39404a, 0.12, 0.3)
	TV.lathe(g, [[0.0, -0.085], [0.042, -0.085], [0.062, 0.07], [0.0, 0.07]], sk, c, Vector3.ZERO, 6).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	TV.lathe(g, [[0.09, 0.066], [0.084, 0.078], [0.03, 0.125], [0.014, 0.13], [0.014, 0.165], [0.0, 0.17]], ko, c, Vector3.ZERO, 6)
	TV.lathe(g, [[0.0, -0.115], [0.02, -0.105], [0.05, -0.095], [0.05, -0.082], [0.0, -0.08]], ko, c, Vector3.ZERO, 6)
	for k in 6:
		var u := k * TAU / 6.0
		D._rura(c + Vector3(cos(u) * 0.045, -0.085, sin(u) * 0.045), c + Vector3(cos(u) * 0.065, 0.07, sin(u) * 0.065), 0.0045, ko, g)


# --- priečelie: rímsy, nárožia, štít ---------------------------------------------------------------

func priecelie(g: Node3D, b: Dictionary, krytina: Material) -> void:
	var s: Dictionary = dom(b["id"])
	var w: float = b["w"]
	var d: float = b["d"]
	var h: float = b["h"]
	var stit: bool = b.get("stit", false)
	var typ: String = b["typ"]
	if typ in ["stodola", "kostol"]:
		return
	var sf := int(s.get("sambrana", -1))
	var ls := jf(sf if sf >= 0 else 0xd9d4c8, 0.88)
	# hrana sokla
	var hs := jf(0xa8a398, 0.9)
	for sx in [-1, 1]:
		kv(g, Vector3(0.07, 0.05, d + 0.14), hs, Vector3(sx * (w / 2 + 0.035), 0.565, 0))
	kv(g, Vector3(w, 0.05, 0.07), hs, Vector3(0, 0.565, -d / 2 - 0.035))
	# na priečelí je hrana prerušená dverami (a bránami)
	var volne := [[-w / 2, w / 2]]
	var diery := [[float(b["dv"]) - 0.68, float(b["dv"]) + 0.68]]
	if typ == "dielna":
		diery.append([-2.9, 0.5])
	if typ == "zbrojnica":
		diery.append_array([[-5.42, -1.78], [-1.42, 2.22]])
	for q in diery:
		var nove := []
		for u in volne:
			if q[0] > u[0]:
				nove.append([u[0], minf(u[1], q[0])])
			if q[1] < u[1]:
				nove.append([maxf(u[0], q[1]), u[1]])
		volne = nove
	for u in volne:
		if u[1] - u[0] > 0.05:
			kv(g, Vector3(u[1] - u[0], 0.05, 0.07), hs, Vector3((u[0] + u[1]) / 2, 0.565, d / 2 + 0.035))
	if typ == "dielna" or typ == "novy":
		return
	# korunná rímsa pod strechou (pri štíte do ulice ide po bokoch), zuborez pri verejných budovách
	for q in [[0.3, 0.1, 0.05], [0.215, 0.09, 0.1]]:
		if stit:
			for sx in [-1, 1]:
				kv(g, Vector3(q[2], q[1], d + 0.02), ls, Vector3(sx * (w / 2 + q[2] / 2), h - q[0], 0))
		else:
			for sz in [-1, 1]:
				kv(g, Vector3(w + 0.02, q[1], q[2]), ls, Vector3(0, h - q[0], sz * (d / 2 + q[2] / 2)))
	if s.get("pasy", false) and not stit:
		# kordónová rímsa medzi podlažiami alebo pod nápisom
		var yp := 3.35 if h > 5.0 else h - 1.05
		kv(g, Vector3(w + 0.1, 0.12, 0.06), ls, Vector3(0, yp, d / 2 + 0.03))
		kv(g, Vector3(w + 0.14, 0.05, 0.1), ls, Vector3(0, yp + 0.08, d / 2 + 0.05))
	if s.get("narozie", false):
		# nárožné lizény s pätkou a hlavicou
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				var x: float = sx * (w / 2 - 0.19)
				kv(g, Vector3(0.42, h - 0.9, 0.05), ls, Vector3(x + sx * 0.02, 0.58 + (h - 0.9) / 2, sz * (d / 2 + 0.018)))
				kv(g, Vector3(0.05, h - 0.9, 0.42), ls, Vector3(sx * (w / 2 + 0.018), 0.58 + (h - 0.9) / 2, sz * (d / 2 - 0.17)))
			kv(g, Vector3(0.5, 0.1, 0.09), ls, Vector3(sx * (w / 2 - 0.17), h - 0.38, d / 2 + 0.035))
			kv(g, Vector3(0.5, 0.14, 0.08), ls, Vector3(sx * (w / 2 - 0.17), 0.66, d / 2 + 0.03))
	if s.get("bodky", false):
		# škôlka: veselé farebné kruhy na omietke
		var fb := [0xe2574c, 0x3f8fc4, 0x5fa85a, 0xe88a2a, 0x8a5fb0]
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in 16:
			var x := -w / 2 + 0.7 + (w - 1.4) * i / 15.0
			var r := rng.randf_range(0.07, 0.15)
			var o := PackedVector2Array()
			for k in 20:
				o.append(Vector2(cos(k * TAU / 20) * r, sin(k * TAU / 20) * r))
			tvar(g, o, 0.0, 0.006, jf(fb[i % 5], 0.85), Vector3(x, 0.78 + rng.randf_range(-0.03, 0.08), d / 2 + 0.002))
	# štít do ulice
	var sklon: float = b.get("sklon", 0.72)
	var pol := (w if stit else d) / 2
	var vs := pol * tan(sklon)
	if stit:
		# podlomenica: pás škridiel na päte štítu, pod ním rímsa
		for sz in [-1, 1]:
			if sz < 0:
				continue
			kv(g, Vector3(w + 0.06, 0.09, 0.07), ls, Vector3(0, h - 0.06, d / 2 + 0.035))
			kv(g, Vector3(w + 0.1, 0.06, 0.12), ls, Vector3(0, h + 0.01, d / 2 + 0.06))
			var q := MeshInstance3D.new()
			q.mesh = _skridly(w + 0.2, 0.42)
			q.material_override = krytina
			q.position = Vector3(0, h + 0.21, d / 2 - 0.02)
			q.rotation.x = 0.5
			g.add_child(q)
		if s.has("rok"):
			# štukový medailón s rokom stavby a dve malé okienka na povalu
			var y0 := h + vs * 0.62
			var o := PackedVector2Array()
			var o2 := PackedVector2Array()
			for k in 28:
				var u := TAU * k / 28.0
				o.append(Vector2(cos(u) * 0.4, sin(u) * 0.23))
				o2.append(Vector2(cos(u) * 0.46, sin(u) * 0.29))
			tvar(g, o, 0.0, 0.02, jf(0xe9e2d0, 0.9), Vector3(0, y0, d / 2))
			ram(g, o, o2, 0.0, 0.05, ls, Vector3(0, y0, d / 2))
			D._napis(g, str(s["rok"]), Vector3(0, y0 - 0.005, d / 2 + 0.024), 0.27, Color(0.36, 0.27, 0.2))
	# veterné dosky na hranách štítov
	var dr: Material = N.drevo("rough_wood", Color(0.52, 0.38, 0.28), 1.0)
	var pres := 0.45
	var dls := (pol + pres) / cos(sklon)
	var kon := (d if stit else w) / 2 + pres * 0.6
	for e in [-1, 1]:
		for r in [-1, 1]:
			var n := Node3D.new()
			if stit:
				n.position = Vector3(r * (pol + pres) / 2, h + vs - (pol + pres) / 2 * tan(sklon) - 0.075, e * (kon + 0.012))
				n.rotation.z = -r * sklon
			else:
				n.position = Vector3(e * (kon + 0.012), h + vs - (pol + pres) / 2 * tan(sklon) - 0.075, r * (pol + pres) / 2)
				n.rotation = Vector3(r * sklon, 0, 0)
			g.add_child(n)
			if stit:
				N.lata(n, Vector3(dls + 0.04, 0.2, 0.03), dr, Vector3.ZERO, 0, 0.005)
			else:
				N.lata(n, Vector3(0.03, 0.2, dls + 0.04), dr, Vector3.ZERO, 2, 0.005)


# --- nápisy, tabule ----------------------------------------------------------------------------------

## Smaltovaná tabuľa s nápisom (rám, zaoblené rohy, skrutky).
func tabula(g: Node3D, text: String, p: Vector3, w: float, v: float, vel: float, podklad: int, pismo: Color, lem: int) -> void:
	TV.rb(g, w, v, 0.03, 0.05, jf(lem, 0.35, 0.1), p + Vector3(0, 0, 0.018))
	TV.rb(g, w - 0.06, v - 0.06, 0.012, 0.035, jf(podklad, 0.3, 0.05), p + Vector3(0, 0, 0.032))
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			TV.cy(g, 0.009, 0.009, 0.006, jf(0x9a9ea2, 0.4, 0.7), p + Vector3(sx * (w / 2 - 0.05), sy * (v / 2 - 0.05), 0.041), Vector3(PI / 2, 0, 0), 8)
	D._napis(g, text, p + Vector3(0, -0.005, 0.0405), vel, pismo)


## Úradná tabuľa so sklom, strieškou a plagátmi.
func uradna_tabula(g: Node3D, p: Vector3) -> void:
	var dr: Material = N.drevo("rough_wood", Color(0.5, 0.36, 0.26), 1.2)
	for sx in [-1, 1]:
		N.lata(g, Vector3(0.09, 2.15, 0.09), dr, p + Vector3(sx * 0.98, 1.075, 0), 1, 0.012)
	kv(g, Vector3(1.9, 1.12, 0.05), jf(0x5a4632, 0.9), p + Vector3(0, 1.45, 0))
	kv(g, Vector3(1.82, 1.04, 0.01), jf(0xb8926a, 0.95), p + Vector3(0, 1.45, 0.03), false)
	for s in [-1, 1]:
		N.lata(g, Vector3(1.96, 0.07, 0.09), dr, p + Vector3(0, 1.45 + s * 0.55, 0.02), 0, 0.008)
	N.lata(g, Vector3(0.05, 1.06, 0.07), dr, p + Vector3(0.0, 1.45, 0.03), 1, 0.006)
	var i := 0
	for r in [[Rect2(392, 520, 200, 283), -0.66, 0.0], [Rect2(604, 520, 200, 283), -0.25, 0.03], [Rect2(816, 520, 200, 283), 0.32, -0.02]]:
		var q := QuadMesh.new()
		q.size = Vector2(0.36, 0.51)
		TV.mi(g, q, kresba(r[0]), p + Vector3(r[1], 1.5 + r[2], 0.038 + i * 0.0006), Vector3(0, 0, [0.02, -0.035, 0.03][i])).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i += 1
	for k in [[0.7, 1.62, 0.2, 0.28], [0.72, 1.24, 0.24, 0.17], [-0.5, 1.12, 0.3, 0.2]]:
		kv(g, Vector3(k[2], k[3], 0.002), jf(0xf1eee4, 0.95), p + Vector3(k[0], k[1], 0.037), false)
		for r in 5:
			kv(g, Vector3(k[2] * (0.75 - 0.12 * (r % 3)), 0.006, 0.001), jf(0x55585c, 0.9), p + Vector3(k[0] - 0.01, k[1] + k[3] * 0.3 - r * 0.028, 0.0385), false)
	for s in [-1, 1]:
		var st: MeshInstance3D = N.lata(g, Vector3(2.35, 0.03, 0.42), dr, p + Vector3(0, 2.24, s * 0.17), 0, 0.005)
		st.rotation.x = s * 0.5


## Latka plotu: hore zrezaná do hrotu, alebo (v starých domoch) zaoblená.
func latka(w: float, v: float, h: float, okruhla: bool) -> ArrayMesh:
	var b := PackedVector2Array([Vector2(-w / 2, -v / 2), Vector2(w / 2, -v / 2)])
	if okruhla:
		for i in 9:
			var u := PI * i / 8.0
			b.append(Vector2(cos(u) * w / 2, v / 2 - w / 2 + sin(u) * w / 2))
	else:
		b.append_array(PackedVector2Array([Vector2(w / 2, v / 2 - 0.05), Vector2(0, v / 2), Vector2(-w / 2, v / 2 - 0.05)]))
	var pom := Node3D.new()
	var a := tvar(pom, b, -h / 2, h / 2, jf(0xffffff), Vector3.ZERO)
	# zadná strana (plot je vidieť aj z dvora)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(preload("res://skripty/polia.gd").ako_siet(a.mesh), 0, Transform3D.IDENTITY)
	st.append_from(preload("res://skripty/polia.gd").ako_siet(a.mesh), 0, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	var m := preload("res://skripty/polia.gd").hotovo(st)
	pom.free()
	return m


## Tabuľa zákazky pri bránke: dva stĺpiky, doska z latiek v ráme a šindľová strieška.
func stlpik_tabule(t: Node3D) -> void:
	var a: Material = N.drevo("rough_wood", Color(0.36, 0.25, 0.18), 1.0)
	var r: Material = N.drevo("rough_wood", Color(0.62, 0.45, 0.32), 1.0)
	for s in [-1, 1]:
		N.lata(t, Vector3(0.08, 2.0, 0.08), r, Vector3(s * 0.62, 1.0, 0.0), 1, 0.01)
	N._rng.seed = 9
	for i in 6:
		N.lata(t, Vector3(1.18, 0.132, 0.03), a, Vector3(0, 1.45 + (i - 2.5) * 0.1345, 0.035), 0, 0.005)
	for s in [-1, 1]:
		N.lata(t, Vector3(1.3, 0.055, 0.05), r, Vector3(0, 1.45 + s * 0.425, 0.045), 0, 0.007)
		N.lata(t, Vector3(0.055, 0.8, 0.05), r, Vector3(s * 0.6, 1.45, 0.047), 1, 0.007)
		var st: MeshInstance3D = N.lata(t, Vector3(1.56, 0.024, 0.26), r, Vector3(0, 2.06, s * 0.105), 0, 0.004)
		st.rotation.x = s * 0.55
	N.lata(t, Vector3(1.58, 0.05, 0.05), r, Vector3(0, 2.125, 0), 0, 0.01)


## Stánok na jarmoku: drevený pult, pruhovaná plachta s vykrajovaným lemom a tovar.
func stanok(s: Node3D, farba: int, i: int) -> void:
	var a: Material = N.drevo("rough_wood", Color(0.8, 0.6, 0.43), 1.0)
	var b: Material = N.drevo("rough_wood", Color(0.66, 0.48, 0.34), 1.0)
	N._rng.seed = i + 2
	for sx in [-1, 1]:
		N.lata(s, Vector3(0.075, 2.45, 0.075), b, Vector3(sx * 0.98, 1.225, -0.5), 1, 0.01)
		N.lata(s, Vector3(0.075, 2.1, 0.075), b, Vector3(sx * 0.98, 1.05, 0.48), 1, 0.01)
		N.lata(s, Vector3(0.05, 0.05, 1.0), b, Vector3(sx * 0.98, 0.45, 0), 2, 0.008)
	for k in 7:
		N.lata(s, Vector3(1.94, 0.12, 0.02), a if k % 2 else b, Vector3(0, 0.08 + k * 0.124, 0.45), 0, 0.005)
	for k in 5:
		N.lata(s, Vector3(2.1, 0.03, 0.165), a if k % 2 else b, Vector3(0, 0.95, 0.52 - k * 0.17), 0, 0.006)
	N.lata(s, Vector3(1.9, 0.03, 0.26), a, Vector3(0, 1.45, -0.52), 0, 0.005)
	# plachta: pruhy so spádom dopredu a polkruhový lem
	var pr := [jf(farba, 0.9), jf(0xf0ece0, 0.9)]
	var n := 11
	var w := 2.5 / n
	for k in n:
		var m: Material = pr[k % 2]
		var p := kv(s, Vector3(w, 0.012, 1.42), m, Vector3((k - (n - 1) / 2.0) * w, 2.33, 0.03))
		p.rotation.x = 0.25
		var o := PackedVector2Array([Vector2(w / 2, 0.0), Vector2(-w / 2, 0.0), Vector2(-w / 2, -0.09)])
		for q in 7:
			var u := PI + PI * (q + 1) / 8.0
			o.append(Vector2(cos(u) * w / 2, -0.09 + sin(u) * 0.07))
		o.append(Vector2(w / 2, -0.09))
		tvar(s, o, 0.0, 0.01, m, Vector3((k - (n - 1) / 2.0) * w, 2.155, 0.715))
	# tovar na pulte
	var sk: Material = N.dk._sklo(Color(0.95, 0.9, 0.75, 0.25))
	match i:
		0:
			# med a medovina
			for k in 9:
				var p := Vector3(-0.75 + (k % 5) * 0.17, 0.965, 0.38 - (k / 5) * 0.2)
				TV.cy(s, 0.042, 0.042, 0.09, TV.plast(0xd08a1a if k % 3 else 0x8a4a12, 0.2, 0.8), p + Vector3(0, 0.046, 0), Vector3.ZERO, 14)
				TV.cy(s, 0.044, 0.044, 0.018, TV.mat([0xb3261e, 0xe0d8c0, 0x2f7f45][k % 3], 0.7), p + Vector3(0, 0.1, 0), Vector3.ZERO, 14)
			for k in 4:
				TV.lathe(s, [[0.0, 0.0], [0.036, 0.0], [0.038, 0.13], [0.014, 0.18], [0.014, 0.25], [0.0, 0.25]], TV.plast(0x5a2f0c, 0.15, 0.8), Vector3(0.35 + k * 0.13, 0.965, 0.3), Vector3.ZERO, 14)
		1:
			# medovníčky: srdcia s bielou polevou
			for k in 8:
				var o := PackedVector2Array()
				var o2 := PackedVector2Array()
				for q in 20:
					var u := TAU * q / 20.0
					var c := Vector2(pow(sin(u), 3.0), 0.0625 * (13.0 * cos(u) - 5.0 * cos(2 * u) - 2.0 * cos(3 * u) - cos(4 * u)))
					o.append(c * 0.075)
					o2.append(c * 0.058)
				var h := Node3D.new()
				h.position = Vector3(-0.78 + k * 0.215, 1.02, 0.36 - (k % 2) * 0.16)
				h.rotation = Vector3(-0.9, (k % 3 - 1) * 0.2, 0)
				s.add_child(h)
				tvar(h, o, 0.0, 0.016, jf(0x6a3512, 0.8), Vector3.ZERO)
				tvar(h, o2, 0.016, 0.019, jf([0xf4efe4, 0xb3261e, 0xf4efe4][k % 3], 0.6), Vector3.ZERO)
		_:
			# včelie sviečky a jablká z dedinských sadov
			for k in 6:
				var v := 0.1 + 0.05 * (k % 3)
				TV.cy(s, 0.024, 0.026, v, TV.mat([0xd9a441, 0xe3c37a, 0xc98f35][k % 3], 0.45), Vector3(-0.8 + k * 0.1, 0.965 + v / 2, 0.36 - (k % 2) * 0.14), Vector3.ZERO, 14)
				TV.cy(s, 0.0012, 0.0012, 0.014, TV.mat(0x2a2420, 0.9), Vector3(-0.8 + k * 0.1, 0.972 + v, 0.36 - (k % 2) * 0.14), Vector3.ZERO, 5)
			_jablka(s, Vector3(0.08, 0.97, 0.3), [0xb3241c, 0xc4402a, 0x9e1f22], 3)
			_jablka(s, Vector3(0.62, 0.97, 0.3), [0xcfb83a, 0x9fb23c, 0xd8a33a], 4)
	# nad zadnou policou visia vrkoče cesnaku, pod nimi sú debničky
	for sx in [-0.5, 0.42]:
		if i == 1:
			_srdcia(s, sx)
		else:
			for k in 3:
				_vrkoc(s, Vector3(sx - 0.16 + k * 0.16, 2.08, -0.44), 7 - k % 2, i == 2)
		for k in 3:
			N.lata(s, Vector3(0.42, 0.06, 0.016), a, Vector3(sx, 1.5 + k * 0.07 - 0.0, -0.42), 0, 0.004)
			N.lata(s, Vector3(0.42, 0.06, 0.016), b, Vector3(sx, 1.5 + k * 0.07, -0.62), 0, 0.004)


# --- brány -------------------------------------------------------------------------------------------

## Sekčná brána: vodiace lišty, lamely s prelismi, rad okienok, madlo, gumové tesnenie a svetlo nad ňou.
func brana(g: Node3D, x: float, z: float, w: float, v: float, farba: int, okienka: bool, svieti: bool) -> void:
	var la := jf(farba, 0.5, 0.1)
	var la2 := jf(Color.hex((farba << 8) | 0xff).darkened(0.12).to_rgba32() >> 8, 0.55, 0.1)
	var sp := jf(0x1a1b1d, 0.9)
	var za := jf(0x55595d, 0.5, 0.3)
	kv(g, Vector3(w, v, 0.02), sp, Vector3(x, v / 2, z + 0.012), false)
	var n := 5 if v < 2.9 else 6
	var hs := v / n
	for i in n:
		var y := hs * (i + 0.5)
		TV.rb(g, w - 0.04, hs - 0.018, 0.04, 0.008, la, Vector3(x, y, z + 0.036))
		var m := int(round(w / 0.8))
		for k in m:
			var xk := x + (float(k) + 0.5 - m / 2.0) * (w - 0.12) / m
			if okienka and i == n - 2:
				TV.rb(g, (w - 0.12) / m - 0.12, hs * 0.62, 0.014, 0.03, za, Vector3(xk, y, z + 0.056))
				TV.rb(g, (w - 0.12) / m - 0.18, hs * 0.5, 0.006, 0.024, D._ziari(Color(1.0, 0.72, 0.4), 0.7) if svieti else jf(0x0b0e13, 0.08, 0.5), Vector3(xk, y, z + 0.063))
			else:
				TV.rb(g, (w - 0.12) / m - 0.1, hs * 0.62, 0.016, 0.02, la2, Vector3(xk, y, z + 0.055))
	for s in [-1, 1]:
		kv(g, Vector3(0.1, v + 0.1, 0.1), za, Vector3(x + s * (w / 2 + 0.05), (v + 0.1) / 2, z + 0.05))
	kv(g, Vector3(w + 0.2, 0.12, 0.1), za, Vector3(x, v + 0.06, z + 0.05))
	kv(g, Vector3(w - 0.04, 0.05, 0.05), jf(0x121314, 0.95), Vector3(x, 0.025, z + 0.045), false)
	TV.rb(g, 0.2, 0.05, 0.03, 0.012, jf(0xc9ced3, 0.3, 0.8), Vector3(x, hs * 1.5, z + 0.075))
	# svietidlo na ohnutom ramene
	var ko := jf(0x2a2c30, 0.45, 0.5)
	var p := Vector3(x, v + 0.2, z)
	D._rura(p, p + Vector3(0, 0.1, 0.16), 0.012, ko, g)
	D._rura(p + Vector3(0, 0.1, 0.16), p + Vector3(0, 0.05, 0.32), 0.012, ko, g)
	TV.lathe(g, [[0.13, -0.05], [0.126, -0.03], [0.05, 0.03], [0.022, 0.05], [0.0, 0.052]], ko, p + Vector3(0, 0.02, 0.34), Vector3.ZERO, 18)
	TV.cy(g, 0.05, 0.05, 0.03, D._ziari(Color(1.0, 0.9, 0.72), 3.0) if svieti else jf(0xd8d6cc, 0.3), p + Vector3(0, -0.02, 0.34), Vector3.ZERO, 14).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Vráta maštale: dve krídla zo zvislých dosiek so zvlakmi do Z, kované závesy, závora.
func vrata(pant: Node3D, w: float, v: float) -> void:
	var f := Color(0.7, 0.52, 0.38)
	var a: Material = N.drevo("rough_wood", f, 0.8)
	var b: Material = N.drevo("rough_wood", f.darkened(0.12), 0.8)
	var d: Material = N.drevo("rough_wood", f.darkened(0.3), 0.9)
	var ko := TV.kov(0x2c2a28, 0.6)
	var n := Node3D.new()
	pant.add_child(n)
	N._rng.seed = 11
	for s in [-1, 1]:
		var cx: float = w / 2 + s * w / 4
		for i in 7:
			N.lata(n, Vector3(w / 14 - 0.006, v - 0.06 + N._rng.randf_range(-0.02, 0.0), 0.035), a if N._rng.randf() < 0.5 else b, Vector3(cx + (i - 3) * w / 14, v / 2, -0.005), 1, 0.006)
		for y in [0.38, v / 2, v - 0.42]:
			N.lata(n, Vector3(w / 2 - 0.08, 0.16, 0.03), d, Vector3(cx, y, 0.026), 0, 0.008)
		for q in [[0.38, v / 2], [v / 2, v - 0.42]]:
			var vy: float = q[1] - q[0] - 0.16
			var vx := w / 2 - 0.2
			var vz: MeshInstance3D = N.lata(n, Vector3(0.13, sqrt(vx * vx + vy * vy), 0.028), d, Vector3(cx, (q[0] + q[1]) / 2, 0.025), 1, 0.008)
			vz.rotation.z = s * atan2(vx, vy)
		for y in [0.38, v - 0.42]:
			TV.rb(n, 0.85, 0.05, 0.007, 0.012, ko, Vector3(cx + s * (w / 4 - 0.44), y, 0.045))
			for k in 5:
				N.klinec(n, Vector3(cx + s * (w / 4 - 0.12 - k * 0.16), y, 0.05), 2, 0.012)
	TV.rb(n, 0.9, 0.09, 0.05, 0.012, N.drevo("rough_wood", f.darkened(0.2), 1.0), Vector3(w / 2, v * 0.42, 0.075))
	for s in [-1, 1]:
		TV.rb(n, 0.04, 0.17, 0.09, 0.01, ko, Vector3(w / 2 + s * 0.27, v * 0.42, 0.065))
	N._hotovo(n)


# --- kostol ------------------------------------------------------------------------------------------

func _svetlo_z_veze() -> Material:
	if not _mt.has("veza"):
		var x := StandardMaterial3D.new()
		x.albedo_color = Color(0.2, 0.15, 0.1)
		x.emission_enabled = true
		x.emission = Color(1.0, 0.7, 0.38)
		x.emission_energy_multiplier = 0.7
		_mt["veza"] = x
	return _mt["veza"]


func kostol(g: Node3D, b: Dictionary, stena: Material, svieti := true) -> void:
	var w: float = b["w"]
	var d: float = b["d"]
	var h: float = b["h"]
	var ka := jf(0xcfc6b2, 0.92)
	var ks := jf(0xe6dfcd, 0.9)
	var vz := d * 0.5 + 1.6
	var a := 4.4
	var zp := vz + a / 2          # čelo veže
	var kam: Material = D._svet("rustic_stone_wall_02", 1.2, Color(0.66, 0.63, 0.58))
	kv(g, Vector3(a, 19.0, a), stena, Vector3(0, 9.5, vz))
	kv(g, Vector3(a + 0.24, 0.9, a + 0.24), kam, Vector3(0, 0.45, vz))
	kv(g, Vector3(a + 0.34, 0.09, a + 0.34), ka, Vector3(0, 0.94, vz))
	# nárožné kvádre striedavo dlhé a krátke
	for i in 28:
		var y := 1.2 + i * 0.44
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				var dl := [0.62, 0.4] if (i % 2 == 0) else [0.4, 0.62]
				kv(g, Vector3(dl[0], 0.4, dl[1]), ks, Vector3(sx * (a / 2 + 0.045 - dl[0] / 2), y, vz + sz * (a / 2 + 0.045 - dl[1] / 2)))
	# rímsy: pod zvonicou, pod hodinami a korunná
	for r in [[5.35, 0.1], [9.75, 0.12], [13.6, 0.2], [18.8, 0.28]]:
		var y: float = r[0]
		var p: float = r[1]
		kv(g, Vector3(a + p * 1.0, 0.12, a + p * 1.0), ka, Vector3(0, y - 0.13, vz))
		kv(g, Vector3(a + p * 2.0, 0.13, a + p * 2.0), ka, Vector3(0, y, vz))
		kv(g, Vector3(a + p * 2.7, 0.06, a + p * 2.7), ka, Vector3(0, y + 0.09, vz))
	# portál: tri schody, kamenné ostenie s oblúkom, vráta, kruhové okno a rok
	for i in 3:
		kv(g, Vector3(3.4 - i * 0.5, 0.15, 1.5 - i * 0.36), ka, Vector3(0, 0.075 + i * 0.15, zp + 0.12 + (1.5 - i * 0.36) / 2 - 0.12))
	var y0 := 0.45
	var pw := 1.6
	var pv := 3.05
	var po := Vector3(0, y0 + pv / 2, zp)
	var ot := obrys(pw, pv, pw / 2, 20)
	var oo := obrys(pw + 0.56, pv + 0.28, (pw + 0.56) / 2, 20)
	for i in oo.size():
		oo[i] += Vector2(0, 0.14)
	ram(g, ot, oo, 0.0, 0.2, ka, po)
	var oo2 := obrys(pw + 0.72, pv + 0.36, (pw + 0.72) / 2, 20)
	for i in oo2.size():
		oo2[i] += Vector2(0, 0.18)
	ram(g, oo, oo2, 0.0, 0.12, ks, po)
	tvar(g, PackedVector2Array([Vector2(-0.12, pv / 2 - 0.02), Vector2(0.12, pv / 2 - 0.02), Vector2(0.17, pv / 2 + 0.42), Vector2(-0.17, pv / 2 + 0.42)]), 0.0, 0.26, ka, po)
	for sx in [-1, 1]:
		kv(g, Vector3(0.4, 0.42, 0.26), ka, Vector3(sx * (pw / 2 + 0.16), y0 + 0.21, zp + 0.12))
		kv(g, Vector3(0.38, 0.12, 0.25), ka, Vector3(sx * (pw / 2 + 0.15), y0 + pv - pw / 2, zp + 0.12))
	var du: Material = N.drevo("rough_wood", Color(0.5, 0.33, 0.23), 0.8)
	var dt: Material = N.drevo("rough_wood", Color(0.4, 0.26, 0.18), 0.9)
	var ko := TV.kov(0x2a2826, 0.6)
	tvar(g, ot, 0.0, 0.05, du, po)
	N._rng.seed = 3
	for i in 10:
		var xd := (i - 4.5) * pw / 10
		var vd: float = pv - pw / 2 + sqrt(maxf(0.0, pw * pw / 4 - xd * xd)) - 0.05
		N.lata(g, Vector3(pw / 10 - 0.008, vd, 0.03), du if i % 2 else dt, Vector3(xd, y0 + vd / 2 + 0.01, zp + 0.06), 1, 0.006)
	kv(g, Vector3(0.07, pv - 0.05, 0.04), dt, Vector3(0, y0 + pv / 2 - 0.02, zp + 0.09))
	for sx in [-1, 1]:
		for yy in [0.42, 1.95]:
			TV.rb(g, 0.62, 0.055, 0.008, 0.014, ko, Vector3(sx * (pw / 2 - 0.33), y0 + yy, zp + 0.08))
			TV.cy(g, 0.05, 0.05, 0.008, ko, Vector3(sx * (pw / 2 - 0.66), y0 + yy, zp + 0.08), Vector3(PI / 2, 0, 0), 16)
			for k in 4:
				N.klinec(g, Vector3(sx * (pw / 2 - 0.08 - k * 0.14), y0 + yy, zp + 0.086), 2, 0.012)
		N._kruzok(g, ko, Vector3(sx * 0.14, y0 + 1.12, zp + 0.08))
	var ro := PackedVector2Array()
	var rv := PackedVector2Array()
	for k in 32:
		var u := TAU * k / 32.0
		ro.append(Vector2(cos(u), sin(u)) * 0.52)
		rv.append(Vector2(cos(u), sin(u)) * 0.72)
	var ps := Vector3(0, 4.55, zp)
	ram(g, ro, rv, 0.0, 0.14, ka, ps)
	tvar(g, ro, 0.0, 0.03, kresba(Rect2(54, 422, 276, 276), 0.9), ps, Vector2(1.0 / 1.04, 1.0 / 1.04), Vector2(0.5, 0.5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	D._napis(g, "A. D. 1784", Vector3(0, 5.98, zp + 0.012), 0.34, Color(0.42, 0.36, 0.28))
	# úzke okno veže a zvonica s drevenými žalúziami na štyroch stranách
	for q in 4:
		var n := Node3D.new()
		n.position = Vector3(0, 0, vz)
		n.rotation.y = q * PI / 2
		g.add_child(n)
		if q != 2:
			var o1 := obrys(0.7, 1.7, 0.35, 14)
			var o2 := obrys(1.0, 1.85, 0.5, 14)
			for i in o2.size():
				o2[i] += Vector2(0, 0.075)
			ram(n, o1, o2, 0.0, 0.1, ka, Vector3(0, 7.6, a / 2))
			tvar(n, o1, 0.0, 0.02, jf(0x11141a, 0.12, 0.4), Vector3(0, 7.6, a / 2))
			kv(n, Vector3(0.05, 1.6, 0.03), jf(0x2a2826, 0.6), Vector3(0, 7.55, a / 2 + 0.03), false)
			for yy in [-0.35, 0.15]:
				kv(n, Vector3(0.66, 0.04, 0.03), jf(0x2a2826, 0.6), Vector3(0, 7.6 + yy, a / 2 + 0.03), false)
			kv(n, Vector3(1.15, 0.09, 0.2), ka, Vector3(0, 6.7, a / 2 + 0.08))
		var z1 := obrys(1.3, 2.5, 0.65, 16)
		var z2 := obrys(1.66, 2.68, 0.83, 16)
		for i in z2.size():
			z2[i] += Vector2(0, 0.09)
		var pz := Vector3(0, 11.6, a / 2)
		ram(n, z1, z2, 0.0, 0.13, ka, pz)
		# po oprave zvonice cez žalúzie presvitá svetlo z veže
		tvar(n, z1, 0.0, 0.01, _svetlo_z_veze() if svieti else jf(0x0d0c0b, 0.95), pz)
		kv(n, Vector3(1.85, 0.1, 0.24), ka, Vector3(0, 10.3, a / 2 + 0.09))
		for i in 13:
			var yy := -1.13 + i * 0.185
			var pol := 0.62 if yy < 0.6 else sqrt(maxf(0.0, 0.62 * 0.62 - pow(yy - 0.6, 2.0)))
			if pol < 0.12:
				continue
			var l := kv(n, Vector3(pol * 2, 0.16, 0.022), jf(0x4f3a29, 0.8), pz + Vector3(0, yy, 0.06), false)
			l.rotation.x = -0.7
	# baroková helmica z medeného plechu, lucerna, guľa a kríž
	var me: Material = _medenka()
	# spodok helmice je štvorcový ako veža, smerom hore sa zaobľuje do kruhu
	var vrstvy := []
	for q in [[5.5, 0.05, -0.08], [5.62, 0.06, 0.0], [5.6, 0.1, 0.1], [5.3, 0.3, 0.3], [4.86, 0.75, 0.7], [4.62, 1.2, 1.15], [4.56, 1.6, 1.6], [4.46, 1.95, 2.1], [4.16, 2.0, 2.6], [3.6, 1.76, 3.05], [2.86, 1.42, 3.4], [2.22, 1.11, 3.64], [1.88, 0.94, 3.85], [1.8, 0.9, 4.0], [2.04, 1.02, 4.05], [2.04, 1.02, 4.14], [1.6, 0.8, 4.2]]:
		vrstvy.append([q[0], q[0], q[1], q[2]])
	var he: MeshInstance3D = preload("res://skripty/nabytok.gd").new(D)._vrstvy(vrstvy, me, g, false)
	he.position = Vector3(0, 18.92, vz)
	kv(g, Vector3(5.45, 0.02, 5.45), jf(0x5a4a3a, 0.9), Vector3(0, 18.86, vz), false)
	TV.cy(g, 0.62, 0.62, 1.4, jf(0x14110e, 0.95), Vector3(0, 18.92 + 4.85, vz), Vector3.ZERO, 16)
	for k in 8:
		var u := k * TAU / 8.0 + PI / 8
		kv(g, Vector3(0.16, 1.4, 0.16), jf(0x6f9484, 0.5, 0.35), Vector3(cos(u) * 0.68, 18.92 + 4.85, vz + sin(u) * 0.68)).rotation.y = -u
	TV.lathe(g, [[0.8, 5.5], [1.08, 5.56], [1.08, 5.66], [0.98, 5.8], [0.9, 6.1], [0.72, 6.5], [0.42, 6.82], [0.2, 7.05], [0.13, 7.4], [0.07, 8.1], [0.0, 8.12]], me, Vector3(0, 18.92, vz), Vector3.ZERO, 32)
	var zl: Material = D._ziari(Color(1.0, 0.85, 0.45), 0.6)
	var gu := SphereMesh.new()
	gu.radius = 0.2
	gu.height = 0.4
	gu.radial_segments = 18
	gu.rings = 10
	TV.mi(g, gu, zl, Vector3(0, 27.1, vz))
	kv(g, Vector3(0.09, 1.5, 0.09), zl, Vector3(0, 27.95, vz))
	kv(g, Vector3(0.78, 0.09, 0.09), zl, Vector3(0, 28.2, vz))
	kv(g, Vector3(0.46, 0.08, 0.09), zl, Vector3(0, 28.45, vz))
	# loď: rímsa, oporné piliere, vysoké okná s vitrážou
	for sx in [-1, 1]:
		kv(g, Vector3(0.12, 0.16, d + 0.05), ka, Vector3(sx * (w / 2 + 0.05), h - 0.32, 0))
		kv(g, Vector3(0.22, 0.12, d + 0.05), ka, Vector3(sx * (w / 2 + 0.09), h - 0.2, 0))
		for i in 4:
			var zo := -7.0 + i * 4.0
			kv(g, Vector3(0.6, 4.4, 0.7), stena, Vector3(sx * (w / 2 + 0.28), 2.2, zo))
			var vr := kv(g, Vector3(0.78, 0.1, 0.82), ka, Vector3(sx * (w / 2 + 0.26), 4.5, zo))
			vr.rotation.z = -sx * 0.55
			kv(g, Vector3(0.72, 0.8, 0.82), kam, Vector3(sx * (w / 2 + 0.3), 0.4, zo))
		for i in 3:
			var n := Node3D.new()
			n.position = Vector3(sx * w / 2, 4.15, -5.0 + i * 4.0)
			n.rotation.y = sx * PI / 2
			g.add_child(n)
			var o1 := obrys(1.15, 3.4, 0.575, 16)
			var o2 := obrys(1.5, 3.58, 0.75, 16)
			for k in o2.size():
				o2[k] += Vector2(0, 0.09)
			ram(n, o1, o2, 0.0, 0.12, ka, Vector3.ZERO)
			tvar(n, o1, 0.0, 0.025, kresba(Rect2(0, 0, 384, 1024), 0.85), Vector3.ZERO, Vector2(1.0 / 1.15, 1.0 / 3.4), Vector2(0.5, 0.5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kv(n, Vector3(1.7, 0.1, 0.24), ka, Vector3(0, -1.75, 0.1))
	# čelo lode vedľa veže: volúta (oblúkové krídlo) prekrýva hranu strechy
	for sx in [-1, 1]:
		kv(g, Vector3(0.5, h - 0.4, 0.09), ks, Vector3(sx * (w / 2 - 0.25), 0.9 + (h - 1.3) / 2, d / 2 + 0.04))


## Medený plech so zelenou patinou a zvislými drážkami.
func _medenka() -> Material:
	if not _mt.has("medenka"):
		var x := StandardMaterial3D.new()
		x.albedo_color = Color(0.4, 0.56, 0.5)
		x.metallic = 0.3
		x.roughness = 0.55
		if Z.ma_sadu("metal_009"):
			x.normal_enabled = true
			x.normal_texture = Z.textura("materialy/metal_009_nor.jpg", false)
			x.normal_scale = 0.8
			x.uv1_triplanar = true
			x.uv1_scale = Vector3.ONE * 0.7
		_mt["medenka"] = x
	return _mt["medenka"]


## Ciferník: kresba s rímskymi číslicami v murovanom kruhu.
func cifernik(g: Node3D, p: Vector3, rot: Vector3, r: float, svieti := true) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation = rot
	g.add_child(n)
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for k in 40:
		var u := TAU * k / 40.0
		a.append(Vector2(cos(u), sin(u)) * r)
		b.append(Vector2(cos(u), sin(u)) * (r + 0.13))
	ram(n, a, b, -0.03, 0.07, jf(0xcfc6b2, 0.9), Vector3.ZERO)
	tvar(n, a, -0.03, 0.02, kresba(Rect2(384, 0, 512, 512), 1.25 if svieti else 0.05), Vector3.ZERO, Vector2.ONE / (2.0 * r), Vector2(0.5, 0.5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
