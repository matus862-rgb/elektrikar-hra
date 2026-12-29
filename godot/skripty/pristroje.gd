extends RefCounted
## Elektrické prístroje zblízka: ističe a chrániče so skutočným tvarom a potlačou, vypínač s pohyblivou
## kolískou, zásuvka IP44 s viečkom, krabica, svietidlá podľa miesta, ventilátor, reflektor, siréna,
## bojler, čerpadlo a celý rozvádzač s lištou DIN, žľabmi, prepojovacou lištou a zbernicami N a PE.
## Predná strana prístroja je +Z, stred leží na stene (ako v predmety.gd).

const TV := preload("res://skripty/tvary.gd")
const Z := preload("res://skripty/zdroje.gd")
const EL := preload("res://skripty/elektrina.gd")
const ATLAS := preload("res://textury/pristroje.png")
const VPRED := Vector3(PI / 2, 0, 0)   # valec otočený osou k hráčovi

## Oblasti potlače v textúre pristroje.png
const POTLAC := {
	"b10": Rect2(0, 0, 140, 360), "b16": Rect2(144, 0, 140, 360), "rcbo": Rect2(288, 0, 280, 360),
	"rcbo3": Rect2(572, 0, 450, 289), "main": Rect2(572, 300, 336, 288), "blesk": Rect2(6, 388, 188, 166),
	"teplomer": Rect2(2, 574, 252, 252), "gombik": Rect2(266, 576, 248, 248), "bojler": Rect2(208, 372, 356, 190),
	"led": Rect2(572, 590, 320, 224), "karta": Rect2(0, 836, 640, 184), "sirena": Rect2(648, 836, 372, 88),
	"cerpadlo": Rect2(648, 930, 372, 90), "ip44": Rect2(900, 652, 122, 88),
}

## Druh stropného svietidla podľa miesta (rovnaká žiarovka, iný kryt).
const LAMPY := {
	"Tma u pani Hrušovej": "tanier", "Zvonček u suseda Fera": "tanier", "Zbrojnica pred polnocou": "korab", "Voda v pivnici": "korab",
	"Kompresor v dielni": "korab", "Maštaľ u gazdu Jana": "korab", "Zvon na veži": "korab",
}
## Motor podľa miesta: v dielni je to kompresor, inde čerpadlo alebo pohon zvona.
const MOTORY := {"Maštaľ u gazdu Jana": "cerpadlo", "Zvon na veži": "pohon_zvona"}
static var miesto := ""   # krátky názov kapitoly – podľa neho sa vyberie svietidlo a stroj

static var _mt := {}
static var _siete := {}


# --- materiály a tvary ---------------------------------------------------------------------------

static func potlac(id: String, drs := 0.45) -> StandardMaterial3D:
	var k := id + str(drs)
	if _mt.has(k):
		return _mt[k]
	var r: Rect2 = POTLAC[id]
	var m := StandardMaterial3D.new()
	m.albedo_texture = ATLAS
	m.albedo_color = Color(0.82, 0.82, 0.82)   # pod čelovkou by čistá biela vypálila potlač
	m.uv1_scale = Vector3(r.size.x / 1024.0, r.size.y / 1024.0, 1)
	m.uv1_offset = Vector3(r.position.x / 1024.0, r.position.y / 1024.0, 0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	m.roughness = drs
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mt[k] = m
	return m


static func obrazok(g: Node3D, id: String, w: float, h: float, p: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var x := TV.mi(g, q, potlac(id), p, rot)
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return x


static func lak(c: int, drs := 0.35, kov := 0.0, clona := 0.5) -> StandardMaterial3D:
	var k := "l%d|%s|%s|%s" % [c, drs, kov, clona]
	if _mt.has(k):
		return _mt[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = Z.farba(c)
	m.roughness = drs
	m.metallic = kov
	if clona > 0:
		m.clearcoat_enabled = true
		m.clearcoat = clona
		m.clearcoat_roughness = 0.25
	_mt[k] = m
	return m


## Priesvitný plast alebo sklo.
static func sklo(c: Color, drs := 0.12) -> StandardMaterial3D:
	var k := "s%s|%s" % [c.to_html(), drs]
	if _mt.has(k):
		return _mt[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = drs
	m.metallic_specular = 0.35
	_mt[k] = m
	return m


## Sústružený tvar; obrys zadaný od osi vpredu dozadu (zhora dole) sa otočí, aby bola viditeľná vonkajšia strana.
static func toc(g: Node3D, body: Array, m: Material, p: Vector3, rot := Vector3.ZERO, seg := 28) -> MeshInstance3D:
	if body[0][0] == 0.0 and body[0][1] > body[-1][1]:
		body = body.duplicate()
		body.reverse()
	return TV.lathe(g, body, m, p, rot, seg)


## Opálové sklo svietidla – pri každom kuse vlastný materiál (hra ho rozsvecuje).
static func _opal(c := 0xe2ddd2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Z.farba(c)
	m.roughness = 0.22
	m.clearcoat_enabled = true
	m.clearcoat = 0.7
	return m


## Hranol z bočného obrysu (body [z, y] dookola) široký w pozdĺž X so zrazenými bočnými hranami b.
static func profil(body: Array, w: float, b := 0.0008) -> ArrayMesh:
	var kl := "%s|%s|%s" % [str(body), w, b]
	if _siete.has(kl):
		return _siete[kl]
	var n := body.size()
	var o := PackedVector2Array()
	for p in body:
		o.append(Vector2(p[0], p[1]))
	if Geometry2D.is_polygon_clockwise(o):
		o.reverse()
	# obrys zmenšený o b (posun hrán dovnútra)
	var v := PackedVector2Array()
	for i in n:
		var a := (o[i] - o[(i - 1 + n) % n]).normalized()
		var c := (o[(i + 1) % n] - o[i]).normalized()
		var na := Vector2(-a.y, a.x)
		var nc := Vector2(-c.y, c.x)
		var s := (na + nc)
		v.append(o[i] + s / maxf(0.3, 1.0 + na.dot(nc)) * b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var bod := func(q: Vector2, x: float) -> Vector3: return Vector3(x, q.y, q.x)
	var h := w / 2.0
	var stena := func(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, von: Vector3):
		var nn := (bb - a).cross(c - a)
		# Godot kreslí trojuholníky v smere hodinových ručičiek
		var tr := [a, c, bb, a, d, c] if nn.dot(von) > 0 else [a, bb, c, a, c, d]
		for t in tr:
			st.set_uv(Vector2(t.x + t.z, t.y))
			st.add_vertex(t)
	for i in n:
		var j := (i + 1) % n
		var e := (o[j] - o[i]).normalized()
		var von := Vector3(0, -e.x, e.y)
		stena.call(bod.call(o[i], -h + b), bod.call(o[j], -h + b), bod.call(o[j], h - b), bod.call(o[i], h - b), von)
		for s in [-1.0, 1.0]:
			stena.call(bod.call(o[i], s * (h - b)), bod.call(o[j], s * (h - b)), bod.call(v[j], s * h), bod.call(v[i], s * h), von + Vector3(s, 0, 0))
	var tri := Geometry2D.triangulate_polygon(v)
	for s in [-1.0, 1.0]:
		for i in range(0, tri.size(), 3):
			var a: Vector3 = bod.call(v[tri[i]], s * h)
			var bb: Vector3 = bod.call(v[tri[i + 1]], s * h)
			var c: Vector3 = bod.call(v[tri[i + 2]], s * h)
			if (bb - a).cross(c - a).x * s > 0:
				var pom := bb
				bb = c
				c = pom
			for t in [a, bb, c]:
				st.set_uv(Vector2(t.z, t.y))
				st.add_vertex(t)
	st.generate_normals()
	st.generate_tangents()
	var m := preload("res://skripty/polia.gd").hotovo(st, true)
	_siete[kl] = m
	return m


## Doska v rovine XY s okrúhlym otvorom (vonkajší obrys zaoblený štvorec a × a, otvor r), hrúbka d.
static func doska_s_otvorom(a: Vector2, rohy: float, r: float, d: float) -> ArrayMesh:
	var kl := "ds%s|%s|%s|%s" % [a, rohy, r, d]
	if _siete.has(kl):
		return _siete[kl]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 96
	var h := a / 2.0
	var von := func(u: float) -> Vector2:
		# priesečník lúča zo stredu so zaobleným obdĺžnikom
		var s := Vector2(cos(u), sin(u))
		var o := s * minf(h.x / maxf(absf(s.x), 1e-6), h.y / maxf(absf(s.y), 1e-6))
		var q := Vector2(absf(o.x), absf(o.y)) - (h - Vector2(rohy, rohy))
		if q.x > 0 and q.y > 0:
			var c := (h - Vector2(rohy, rohy)) * Vector2(signf(s.x), signf(s.y))
			var bb := s.dot(c)
			return s * (bb + sqrt(maxf(0.0, bb * bb - c.length_squared() + rohy * rohy)))
		return o
	var b := minf(d * 0.4, 0.004)
	var kr := func(u: float, i: int) -> Vector3:
		var s := Vector2(cos(u), sin(u))
		var o: Vector2 = von.call(u)
		match i:
			0: return Vector3(o.x, o.y, 0)
			1: return Vector3(o.x, o.y, d - b)
			2: return Vector3(o.x - s.x * b, o.y - s.y * b, d)
			3: return Vector3(s.x * (r + b), s.y * (r + b), d)
			4: return Vector3(s.x * r, s.y * r, d - b)
		return Vector3(s.x * r, s.y * r, 0)
	for i in 5:
		st.set_smooth_group(i)
		for k in n:
			var u0 := TAU * k / n + PI / 4
			var u1 := TAU * (k + 1) / n + PI / 4
			var q := [kr.call(u0, i), kr.call(u1, i), kr.call(u1, i + 1), kr.call(u0, i + 1)]
			for t in [q[0], q[2], q[1], q[0], q[3], q[2]]:
				st.set_uv(Vector2(t.x, t.y))
				st.add_vertex(t)
	st.generate_normals()
	st.generate_tangents()
	var m := preload("res://skripty/polia.gd").hotovo(st, true)
	_siete[kl] = m
	return m


## Drôt alebo rúrka cez zadané body (hladko zaoblená), polomer r.
static func drot(g: Node3D, body: Array, r: float, mt: Material, seg := 8) -> MeshInstance3D:
	var c := Curve3D.new()
	c.up_vector_enabled = false
	c.bake_interval = maxf(r * 1.5, 0.004)
	for i in body.size():
		var t := Vector3.ZERO
		if i > 0 and i < body.size() - 1:
			t = (body[i + 1] - body[i - 1]) * 0.22
		c.add_point(body[i], -t, t)
	var bb := c.get_baked_points()
	if bb.size() < 2:
		return null
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var uu := PackedVector2Array()
	var tg := PackedFloat32Array()
	var ii := PackedInt32Array()
	var smer := (bb[1] - bb[0]).normalized()
	var kol := smer.cross(Vector3.UP if absf(smer.y) < 0.9 else Vector3.RIGHT).normalized()
	for i in bb.size():
		var s: Vector3 = (bb[mini(i + 1, bb.size() - 1)] - bb[maxi(i - 1, 0)]).normalized()
		kol = (kol - s * kol.dot(s)).normalized()
		var bin := s.cross(kol)
		for k in seg:
			var u := TAU * k / seg
			var nor := kol * cos(u) + bin * sin(u)
			vv.append(bb[i] + nor * r)
			nn.append(nor)
			uu.append(Vector2(float(k) / seg, i * 0.1))
			tg.append_array([s.x, s.y, s.z, 1.0])
	for i in bb.size() - 1:
		for k in seg:
			var a := i * seg + k
			var b := i * seg + (k + 1) % seg
			ii.append_array([a, a + seg, b, b, a + seg, b + seg])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vv
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uu
	arr[Mesh.ARRAY_TANGENT] = tg
	arr[Mesh.ARRAY_INDEX] = ii
	return TV.mi(g, preload("res://skripty/polia.gd").z_poli(arr), mt, Vector3.ZERO)


## Skrutka s krížovou drážkou (hlava k hráčovi).
static func skrutka(g: Node3D, p: Vector3, r: float, uhol := 0.4) -> void:
	var ko := TV.kov(0xb9c0c6, 0.3)
	toc(g, [[0, r * 0.5], [r * 0.6, r * 0.42], [r, r * 0.1], [r, -r * 0.3]], ko, p, VPRED, 14)
	for k in 2:
		var d := TV.bx(g, Vector3(r * 1.3, r * 0.26, r * 0.2), TV.mat(0x24272b, 0.7), p + Vector3(0, 0, r * 0.42))
		d.rotation.z = uhol + k * PI / 2


## Statické diely sa zlepia podľa materiálu; pomenované (kolíska, páčka, vrtuľa…) ostanú samostatne.
static func _hotovo(n: Node3D) -> Node3D:
	preload("res://skripty/postava.gd")._zluc_uzol(n)
	return n


# --- ističe a chrániče ---------------------------------------------------------------------------

const TYP := {"mcb10": "b10", "mcb16": "b16", "rcd": "rcbo", "rcd3": "rcbo3"}
const M := 0.0175        # šírka jedného modulu v metroch (skutočná)

## Modulový prístroj na lištu DIN v skutočných rozmeroch (šírka n × 17,5 mm, výška 85 mm, hĺbka 68 mm).
## Zadná strana na z = 0. Páčka je uzol „Paka“ (hore = zapnuté).
static func modul(t: String, zap := true) -> Node3D:
	var g := Node3D.new()
	var telo := Node3D.new()
	g.add_child(telo)
	var w: int = EL.MT[t]["w"]
	var ph: int = EL.MT[t]["ph"]
	var s := w * M
	var biely := TV.plast(0xc6c3ba, 0.42, 0.25)
	var tmavy := TV.mat(0x141618, 0.85)
	for i in w:
		# každý modul je samostatný kus – medzi nimi vidno škáru ako v skutočnosti
		var x := (i - (w - 1) / 2.0) * M
		TV.mi(telo, profil([[0.006, -0.0425], [0.0495, -0.0425], [0.0505, -0.0245], [0.0655, -0.0225], [0.0665, -0.0215], [0.0665, 0.0215], [0.0655, 0.0225], [0.0505, 0.0245], [0.0495, 0.0425], [0.006, 0.0425]], M - 0.0003, 0.0007), biely, Vector3(x, 0, 0))
		for sy in [1.0, -1.0]:
			# otvor na skrutku svorky a otvor na vodič na hrane
			TV.cy(telo, 0.0037, 0.0037, 0.0012, tmavy, Vector3(x, sy * 0.0335, 0.0499), VPRED, 16)
			skrutka(telo, Vector3(x, sy * 0.0335, 0.0499), 0.003, 0.3 + i * 0.9 + sy)
			TV.bx(telo, Vector3(0.0085, 0.0008, 0.0085), tmavy, Vector3(x, sy * 0.04255, 0.036))
	# západka na lištu
	TV.bx(telo, Vector3(minf(s, 0.02) * 0.6, 0.006, 0.004), TV.plast(0x5d646b), Vector3(0, -0.0445, 0.0075))
	obrazok(telo, t, s - 0.0012, 0.0445, Vector3(0, 0, 0.06665))
	# páčka: jednopólová, pri viacpólových spojená
	var p := Node3D.new()
	p.name = "Paka"
	var pol: int = ph if t != "rcbo3" else 4
	var px: float = {"rcbo": -M * 0.5, "main": -M * 0.0}.get(t, 0.0)
	var ps: float = {"b10": 0.009, "b16": 0.009, "rcbo": 0.01, "rcbo3": 0.034, "main": M * 3 - 0.012}[t]
	if t == "rcbo3":
		px = -M * 0.9
	p.position = Vector3(px, 0.0065, 0.0655)
	g.add_child(p)
	TV.bx(telo, Vector3(ps + 0.0022, 0.0165, 0.0006), tmavy, Vector3(px, 0.0065, 0.0667))
	var mp: Material = TV.plast(0xc22a20, 0.4, 0.4) if t == "main" else TV.plast(0x1d2023, 0.42, 0.3)
	TV.mi(p, profil([[0.0, -0.005], [0.0035, -0.0052], [0.0105, -0.0019], [0.0112, 0.0], [0.0105, 0.0019], [0.0035, 0.0052], [0.0, 0.005]], ps, 0.0006), mp, Vector3.ZERO)
	TV.bx(p, Vector3(minf(ps * 0.5, 0.012), 0.0007, 0.0004), TV.mat(0xe9e6de), Vector3(0, 0, 0.0112))
	paka(g, zap)
	# okienko stavu: červené = zapnuté, zelené = vypnuté
	var ok := TV.bx(g, Vector3(0.0018, 0.006, 0.0004), stav_mat(zap), Vector3(px + ps / 2 + 0.0025, 0.0065, 0.0668))
	ok.name = "Okienko"
	if t in ["rcbo", "rcbo3"]:
		var bx := M * 0.5 if t == "rcbo" else M * 1.03
		TV.bx(telo, Vector3(0.0088, 0.0088, 0.0006), tmavy, Vector3(bx, 0.0065, 0.0667))
		TV.rb(telo, 0.0076, 0.0076, 0.003, 0.0012, TV.plast(0xf2c81c, 0.4, 0.4), Vector3(bx, 0.0065, 0.0676))
	_hotovo(telo)
	return g


static func stav_mat(zap: bool) -> Material:
	return TV.mat(0xd2382c, 0.35) if zap else TV.mat(0x2fa84a, 0.35)


static func paka(g: Node3D, zap: bool, tw: Tween = null) -> void:
	var p: Node3D = g.get_node_or_null("Paka")
	if p == null:
		return
	var u := -0.62 if zap else 0.62
	if tw:
		tw.tween_property(p, "rotation:x", u, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		p.rotation.x = u
	var o: MeshInstance3D = g.get_node_or_null("Okienko")
	if o:
		o.material_override = stav_mat(zap)


# --- prístroje na stenu --------------------------------------------------------------------------

static func vypinac(seriovy: bool) -> Node3D:
	var g := Node3D.new()
	var t := Node3D.new()
	g.add_child(t)
	var biely := TV.plast(0xc9c6bd, 0.4, 0.35)
	var skara := TV.mat(0x8b8880, 0.8)
	_ramik(t, biely)
	TV.rb(t, 0.0605, 0.0605, 0.004, 0.0035, skara, Vector3(0, 0, 0.0074))
	# kolíska s jemne prelomenou plochou (hra ju nakláňa o ±0,12 rad)
	var k := MeshInstance3D.new()
	k.name = "Kolieska"
	k.mesh = profil([[-0.004, -0.029], [0.0032, -0.029], [0.0042, -0.0282], [0.0026, 0.0], [0.0042, 0.0282], [0.0032, 0.029], [-0.004, 0.029]], 0.058, 0.0009)
	k.material_override = biely
	k.position.z = 0.0105
	k.rotation.x = 0.12
	g.add_child(k)
	if seriovy:
		# striedavý vypínač (č. 6): dve šípky, pri dverách na oboch koncoch chodby
		for s in [1.0, -1.0]:
			var sm := PrismMesh.new()
			sm.size = Vector3(0.006, 0.004, 0.0005)
			TV.mi(k, sm, TV.mat(0x9a978e, 0.7), Vector3(0, s * 0.021, 0.004), Vector3(0, 0, 0.0 if s > 0 else PI))
	_hotovo(t)
	return g


## Rámček 84 × 84 mm: plytká obruba s prehĺbeným stredom.
static func _ramik(t: Node3D, m: Material) -> void:
	TV.rb(t, 0.084, 0.084, 0.0075, 0.007, m, Vector3(0, 0, 0.0038))
	TV.rb(t, 0.0685, 0.0685, 0.003, 0.0045, m, Vector3(0, 0, 0.0079))


static func zasuvka() -> Node3D:
	var g := Node3D.new()
	var biely := TV.plast(0xc9c6bd, 0.4, 0.35)
	TV.mi(g, doska_s_otvorom(Vector2(0.084, 0.084), 0.008, 0.0285, 0.0076), biely, Vector3.ZERO)
	TV.mi(g, doska_s_otvorom(Vector2(0.0685, 0.0685), 0.005, 0.0285, 0.0094), biely, Vector3.ZERO)
	_vlozka(g, biely, TV.plast(0xbdb9ae, 0.5, 0.1), 0.0094, 0.0205)
	return _hotovo(g)


## Vložka zásuvky typu E: kruhová priehlbina, dva otvory s clonkami, ochranný kolík, skrutka.
static func _vlozka(g: Node3D, m: Material, dno: Material, z: float, r: float, y := 0.0) -> void:
	toc(g, [[r + 0.0085, 0.0], [r + 0.008, 0.0018], [r + 0.0012, 0.0024], [r, 0.0016], [r - 0.0008, -0.0065], [0.0, -0.0065]], dno, Vector3(0, y, z), VPRED, 40)
	toc(g, [[r + 0.0098, -0.001], [r + 0.0095, 0.0012], [r + 0.008, 0.0019]], m, Vector3(0, y, z), VPRED, 40)
	var tm := TV.mat(0x0d0e0f, 0.9)
	for sg in [-1, 1]:
		toc(g, [[0.0036, 0.0003], [0.0031, 0.0006], [0.0026, 0.0001]], m, Vector3(sg * 0.0095, y, z - 0.0065), VPRED, 16)
		TV.cy(g, 0.0027, 0.0027, 0.0004, tm, Vector3(sg * 0.0095, y, z - 0.0063), VPRED, 14)
	var ko := TV.kov(0xd0d5d9, 0.22)
	toc(g, [[0.0, 0.0075], [0.0014, 0.0068], [0.0024, 0.005], [0.0024, -0.0065]], ko, Vector3(0, y + 0.0125, z), VPRED, 14)
	skrutka(g, Vector3(0, y - 0.0105, z - 0.0062), 0.0026, 0.7)


## Zásuvka do vlhka: sivá krabička s priechodkou, odklopené dymové viečko na pružinke.
static func zasuvka_ip44() -> Node3D:
	var g := Node3D.new()
	var t := Node3D.new()
	g.add_child(t)
	var siva := TV.plast(0xaab0b5, 0.5, 0.15)
	var tm := TV.plast(0x5e656c, 0.5, 0.15)
	TV.rb(t, 0.082, 0.094, 0.032, 0.009, siva, Vector3(0, -0.006, 0.016))
	TV.rb(t, 0.0835, 0.0955, 0.0022, 0.0095, tm, Vector3(0, -0.006, 0.0215))
	TV.mi(t, doska_s_otvorom(Vector2(0.074, 0.084), 0.008, 0.0285, 0.0125), siva, Vector3(0, -0.006, 0.0305))
	# priechodka s maticou
	toc(t, [[0.0, 0.0], [0.0125, 0.0], [0.0125, 0.004], [0.011, 0.0045], [0.011, 0.0105], [0.0085, 0.013], [0.0068, 0.0135], [0.0, 0.0135]], tm, Vector3(0, 0.0405, 0.016), Vector3.ZERO, 6)
	_vlozka(t, siva, tm, 0.0428, 0.0205, -0.006)
	obrazok(t, "ip44", 0.0175, 0.0126, Vector3(0.0245, -0.0392, 0.0433))
	for sx in [-1, 1]:
		skrutka(t, Vector3(sx * 0.031, 0.026, 0.0432), 0.0022, 0.5 * sx)
	# pánt s pružinkou
	TV.cy(t, 0.0032, 0.0032, 0.05, tm, Vector3(0, 0.0355, 0.0455), Vector3(0, 0, PI / 2), 12)
	var pr: Array = []
	for k in 41:
		var u := k * TAU / 8.0
		pr.append(Vector3(-0.010 + k * 0.0005, 0.0355 + cos(u) * 0.0042, 0.0455 + sin(u) * 0.0042))
	drot(t, pr, 0.0006, TV.kov(0xc3c9ce, 0.3), 5)
	# viečko odklopené nahor
	var v := Node3D.new()
	v.position = Vector3(0, 0.0365, 0.0465)
	v.rotation.x = -2.0
	g.add_child(v)
	var dym := sklo(Color(0.3, 0.33, 0.36, 0.72), 0.16)
	TV.rb(v, 0.07, 0.074, 0.004, 0.011, dym, Vector3(0, -0.037, 0.0062))
	for q in [[0.07, 0.0035, 0, -0.0028], [0.07, 0.0035, 0, -0.0722]]:
		TV.rb(v, q[0], q[1], 0.0085, 0.0015, tm, Vector3(q[2], q[3], 0.0025))
	for sx in [-1, 1]:
		TV.rb(v, 0.0035, 0.071, 0.0085, 0.0015, tm, Vector3(sx * 0.0335, -0.0375, 0.0025))
	TV.rb(v, 0.02, 0.007, 0.006, 0.0025, tm, Vector3(0, -0.0755, 0.0045))
	_hotovo(v)
	_hotovo(t)
	return g


## Krabica KU 68: biele viečko s vyvýšeným medzikružím a dvoma skrutkami.
static func krabica() -> Node3D:
	var g := Node3D.new()
	var b := TV.plast(0xc6c3ba, 0.5, 0.15)
	toc(g, [[0.0, 0.0062], [0.0275, 0.0062], [0.0288, 0.0076], [0.0312, 0.0076], [0.0325, 0.0062], [0.045, 0.0056], [0.0468, 0.0044], [0.0474, 0.0025], [0.0474, 0.0]], b, Vector3.ZERO, VPRED, 48)
	for s in [-1, 1]:
		TV.cy(g, 0.0042, 0.0042, 0.0006, TV.mat(0x9c998f, 0.8), Vector3(s * 0.0382, 0, 0.0058), VPRED, 18)
		skrutka(g, Vector3(s * 0.0382, 0, 0.0063), 0.0032, 0.5 + s * 0.6)
	TV.napis(g, "KU 68", 0.026, 0.0062, Color(1, 1, 1, 0), Z.farba(0x9a978d), Vector3(0, -0.0175, 0.0064))
	return _hotovo(g)


# --- svietidlá -----------------------------------------------------------------------------------
# Svietidlo visí zo stropu: uzol je otočený tak, že -Y mieri dole do miestnosti.

static func lampa(styl := "") -> Node3D:
	if styl == "":
		styl = str(LAMPY.get(miesto, "kupola"))
	var g := Node3D.new()
	var y := Node3D.new()
	y.rotation.x = -PI / 2
	g.add_child(y)
	var t := Node3D.new()
	y.add_child(t)
	match styl:
		"korab": _korab(y, t)
		"tanier": _tanier(y, t)
		_: _kupola(y, t)
	_hotovo(t)
	return g


static func _ziarovka(y: Node3D, body: Array, m: Material, p: Vector3, seg := 44) -> MeshInstance3D:
	body = body.duplicate()
	body.reverse()   # sklo visí dole – vonkajšia strana je naspodku
	var k := toc(y, body, m, p, Vector3.ZERO, seg)
	k.name = "Ziarovka"
	return k


## Opálová kupola v bielej podstave s kovovým lemom.
static func _kupola(y: Node3D, t: Node3D) -> void:
	var b := TV.plast(0xc9c6bd, 0.4, 0.3)
	toc(t, [[0.0, 0.0], [0.176, 0.0], [0.178, -0.004], [0.176, -0.022], [0.170, -0.028], [0.0, -0.028]], b, Vector3.ZERO, Vector3.ZERO, 52)
	toc(t, [[0.158, -0.036], [0.162, -0.039], [0.1665, -0.036], [0.1665, -0.030], [0.1645, -0.026]], TV.kov(0xc6cbd0, 0.28), Vector3.ZERO, Vector3.ZERO, 52)
	var o: Array = []
	for i in 13:
		var u := (PI / 2) * i / 12.0
		o.append([0.160 * cos(u), -0.034 - 0.062 * pow(sin(u), 0.92)])
	o[-1][0] = 0.0
	_ziarovka(y, o, _opal(), Vector3.ZERO)


## Staré tanierové svietidlo: mliečne sklo s vlnovkou, zelený pásik, mosadzná matica.
static func _tanier(y: Node3D, t: Node3D) -> void:
	var mos := TV.kov(0xb58a3c, 0.32)
	toc(t, [[0.0, 0.0], [0.062, 0.0], [0.064, -0.006], [0.056, -0.016], [0.034, -0.022], [0.014, -0.028], [0.0, -0.028]], mos, Vector3.ZERO, Vector3.ZERO, 40)
	TV.cy(t, 0.0045, 0.0045, 0.075, mos, Vector3(0, -0.05, 0), Vector3.ZERO, 12)
	toc(t, [[0.0, -0.106], [0.006, -0.1045], [0.0105, -0.099], [0.0085, -0.093], [0.0125, -0.0905], [0.0125, -0.0875], [0.0, -0.0875]], mos, Vector3.ZERO, Vector3.ZERO, 20)
	var m := _opal(0xe0d8c4)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ziarovka(y, [[0.172, -0.030], [0.176, -0.0335], [0.172, -0.0365], [0.150, -0.047], [0.122, -0.063], [0.09, -0.076], [0.05, -0.085], [0.011, -0.088]], m, Vector3.ZERO, 52)
	# maľovaný pásik na skle
	toc(t, [[0.1475, -0.0502], [0.1525, -0.0472]], lak(0x3f7a5a, 0.4), Vector3.ZERO, Vector3.ZERO, 52)
	toc(t, [[0.1425, -0.0532], [0.1445, -0.0520]], lak(0xb58a3c, 0.4), Vector3.ZERO, Vector3.ZERO, 52)


## Priemyselné „korábové“ svietidlo: liatinový spodok, rebrované sklo a drôtený kôš.
static func _korab(y: Node3D, t: Node3D) -> void:
	var li := TV.plast(0x59636a, 0.55, 0.1)
	toc(t, [[0.0, 0.0], [0.118, 0.0], [0.122, -0.006], [0.122, -0.024], [0.116, -0.034], [0.0, -0.034]], li, Vector3.ZERO, Vector3.ZERO, 44)
	for k in 3:
		var u := k * TAU / 3 + 0.4
		var p := Vector3(cos(u) * 0.128, -0.014, sin(u) * 0.128)
		TV.cy(t, 0.0135, 0.0135, 0.028, li, p, Vector3.ZERO, 16)
		TV.cy(t, 0.006, 0.006, 0.006, TV.kov(0xb9c0c6, 0.3), p + Vector3(0, -0.017, 0), Vector3.ZERO, 6)
	toc(t, [[0.0, 0.0], [0.015, 0.0], [0.015, 0.02], [0.011, 0.026], [0.0, 0.026]], li, Vector3(0.118, -0.016, 0), Vector3(0, 0, -PI / 2), 16)
	var o: Array = []
	for i in 13:
		var u := (PI / 2) * i / 12.0
		o.append([0.098 * pow(cos(u), 0.62), -0.034 - 0.088 * sin(u)])
	o[-1][0] = 0.0
	_ziarovka(y, o, _opal(0xdfd8c8), Vector3.ZERO, 36)
	# kôš z drôtu: obruče a rebrá
	var ko := TV.kov(0x9aa3aa, 0.38)
	for q in [[0.111, -0.040], [0.108, -0.082]]:
		var kr: Array = []
		for i in 25:
			var u := TAU * i / 24.0
			kr.append(Vector3(cos(u) * q[0], q[1], sin(u) * q[0]))
		drot(t, kr, 0.0022, ko, 6)
	for k in 3:
		var u := k * PI / 3 + 0.2
		var d := Vector3(cos(u), 0, sin(u))
		var kr: Array = [d * 0.111 + Vector3(0, -0.034, 0), d * 0.110 + Vector3(0, -0.082, 0), d * 0.088 + Vector3(0, -0.118, 0), d * 0.045 + Vector3(0, -0.1295, 0), Vector3(0, -0.131, 0)]
		var druha: Array = kr.slice(0, 4).map(func(v): return Vector3(-v.x, v.y, -v.z))
		druha.reverse()
		drot(t, kr + druha, 0.0022, ko, 6)


static func led_panel() -> Node3D:
	var g := Node3D.new()
	var y := Node3D.new()
	y.rotation.x = -PI / 2
	g.add_child(y)
	var t := Node3D.new()
	y.add_child(t)
	var ram := TV.plast(0xcfd0ce, 0.4, 0.2)
	# rám s pokosovými rohmi: štyri lišty s prierezom L
	for k in 4:
		var l := TV.mi(t, profil([[-0.25, 0.0], [-0.25, -0.022], [-0.247, -0.024], [-0.232, -0.0195], [-0.232, 0.0]], 0.5, 0.0005), ram, Vector3.ZERO)
		l.rotation.y = k * PI / 2
	TV.bx(t, Vector3(0.496, 0.004, 0.496), TV.kov(0xaab0b6, 0.5), Vector3(0, 0.001, 0))
	var q := QuadMesh.new()
	q.size = Vector2(0.466, 0.466)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Z.farba(0xe2e1dc)
	gm.roughness = 0.4
	var d := TV.mi(y, q, gm, Vector3(0, -0.0185, 0), Vector3(PI / 2, 0, 0))
	d.name = "Ziarovka"
	_hotovo(t)
	return g


# --- stroje a väčšie prístroje -------------------------------------------------------------------

## Kontrolka prístroja: po zapnutí prúdu ju hra rozsvieti nazeleno.
static func kontrolka(g: Node3D, p: Vector3, r := 0.004) -> void:
	toc(g, [[r * 1.0, 0.0], [r * 1.45, 0.0], [r * 1.45, 0.0012], [r * 1.05, 0.0016]], TV.kov(0xb9c0c6, 0.3), p, VPRED, 18)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color.hex(0x444444ff)
	var k := toc(g, [[r, 0.0], [r * 0.92, 0.0012], [r * 0.6, 0.0022], [0.0, 0.0026]], m, p, VPRED, 16)
	k.name = "Kontrolka"


## Axiálny ventilátor: kryt s kruhovým otvorom, lopatky v tmavej rúre, mriežka z tenkých krúžkov.
static func ventilator() -> Node3D:
	var g := Node3D.new()
	var t := Node3D.new()
	g.add_child(t)
	var biely := TV.plast(0xc9c6bd, 0.4, 0.3)
	TV.mi(t, doska_s_otvorom(Vector2(0.16, 0.16), 0.022, 0.0585, 0.022), biely, Vector3.ZERO)
	toc(t, [[0.0585, 0.021], [0.0575, 0.016], [0.0575, 0.0], [0.0, 0.0005]], TV.mat(0x2c2f33, 0.8), Vector3.ZERO, VPRED, 40)
	toc(t, [[0.066, 0.0215], [0.0645, 0.0245], [0.0605, 0.0245], [0.0585, 0.0205]], biely, Vector3.ZERO, VPRED, 48)
	for r in [0.0145, 0.0255, 0.0365, 0.0475]:
		var kr: Array = []
		for i in 29:
			var u := TAU * i / 28.0
			kr.append(Vector3(cos(u) * r, sin(u) * r, 0.0222))
		drot(t, kr, 0.0011, biely, 6)
	for k in 6:
		var u := k * PI / 3 + PI / 6
		var l := TV.bx(t, Vector3(0.049, 0.0018, 0.0022), biely, Vector3(cos(u) * 0.0355, sin(u) * 0.0355, 0.0215))
		l.rotation.z = u
	TV.cy(t, 0.0125, 0.0125, 0.0028, biely, Vector3(0, 0, 0.0218), VPRED, 24)
	for q in [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		skrutka(t, Vector3(q.x * 0.067, q.y * 0.067, 0.0222), 0.003, q.x)
	var rot := Node3D.new()
	rot.name = "Vrtula"
	rot.position.z = 0.011
	g.add_child(rot)
	var lop := TV.plast(0xc9cdd1, 0.45, 0.2)
	toc(rot, [[0.0, 0.006], [0.010, 0.0055], [0.0135, 0.003], [0.0135, -0.006], [0.0, -0.006]], lop, Vector3.ZERO, VPRED, 24)
	for k in 5:
		var bl := TV.mi(rot, _lopatka(), lop, Vector3.ZERO)
		bl.rotation.z = k * TAU / 5
	_hotovo(rot)
	# rozmazaný kotúč lopatiek pri plných otáčkach (pri státí neviditeľný)
	var rz := MeshInstance3D.new()
	rz.name = "Rozmaz"
	var dm := CylinderMesh.new()
	dm.top_radius = 0.0565
	dm.bottom_radius = 0.0565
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
	_hotovo(t)
	kontrolka(g, Vector3(0.067, -0.067, 0.022), 0.0024)
	return g


## Skrútená lopatka ventilátora (obojstranná plôška).
static func _lopatka() -> ArrayMesh:
	if _siete.has("lopatka"):
		return _siete["lopatka"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bod := func(i: int, j: int) -> Vector3:
		var r := 0.012 + 0.044 * i / 6.0
		var sir := lerpf(0.34, 0.40, i / 6.0)
		var u := (j / 4.0 - 0.5) * 2.0 * sir + 0.10 * i / 6.0
		var sklon := lerpf(0.62, 0.34, i / 6.0)
		return Vector3(cos(u) * r, sin(u) * r, (j / 4.0 - 0.5) * r * sir * 2.0 * tan(sklon) * -1.0)
	for st_ in [0, 1]:
		st.set_smooth_group(st_)
		for i in 6:
			for j in 4:
				var q := [bod.call(i, j), bod.call(i + 1, j), bod.call(i + 1, j + 1), bod.call(i, j + 1)]
				for t in ([q[0], q[1], q[2], q[0], q[2], q[3]] if st_ == 0 else [q[0], q[2], q[1], q[0], q[3], q[2]]):
					st.set_uv(Vector2(t.x, t.y))
					st.add_vertex(t + Vector3(0, 0, -0.0004 if st_ == 0 else 0.0004))
	st.generate_normals()
	st.generate_tangents()
	var m := preload("res://skripty/polia.gd").hotovo(st, true)
	_siete["lopatka"] = m
	return m


## LED reflektor: hliníkové telo s rebrami, sklo, vanička s čipmi, strmeň s krídlovými maticami.
static func reflektor() -> Node3D:
	var g := Node3D.new()
	var al := lak(0x33373c, 0.5, 0.25, 0.15)
	var ko := TV.kov(0xb4bbc1, 0.32)
	var t := Node3D.new()
	g.add_child(t)
	# strmeň: pätka na stene a dve ramená
	TV.rb(t, 0.09, 0.045, 0.005, 0.006, al, Vector3(0, -0.012, 0.0025))
	for sx in [-1, 1]:
		skrutka(t, Vector3(sx * 0.03, -0.012, 0.0055), 0.0055, sx * 0.6)
		drot(t, [Vector3(sx * 0.035, -0.012, 0.006), Vector3(sx * 0.10, -0.012, 0.007), Vector3(sx * 0.126, -0.012, 0.012), Vector3(sx * 0.1285, -0.012, 0.03), Vector3(sx * 0.1285, -0.008, 0.062)], 0.0045, al, 8)
		TV.cy(t, 0.011, 0.011, 0.009, ko, Vector3(sx * 0.1285, -0.006, 0.062), Vector3(0, 0, PI / 2), 18)
	var h := Node3D.new()
	h.position = Vector3(0, -0.004, 0.062)
	h.rotation.x = 0.2
	g.add_child(h)
	TV.rb(h, 0.238, 0.178, 0.018, 0.012, al, Vector3(0, 0, 0.012))
	TV.mi(h, profil([[-0.030, -0.045], [0.004, -0.076], [0.004, 0.076], [-0.030, 0.045]], 0.19, 0.003), al, Vector3.ZERO)
	for k in range(-6, 7):
		TV.mi(h, profil([[-0.036, -0.048], [0.004, -0.083], [0.004, 0.083], [-0.036, 0.048]], 0.0032, 0.0006), al, Vector3(k * 0.0148, 0, 0))
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			skrutka(h, Vector3(sx * 0.108, sy * 0.078, 0.0215), 0.0038, sx + sy * 0.3)
	# vanička s LED čipmi – svietiaca časť
	var m := StandardMaterial3D.new()
	m.albedo_texture = ATLAS
	var r: Rect2 = POTLAC["led"]
	m.uv1_scale = Vector3(r.size.x / 1024.0, r.size.y / 1024.0, 1)
	m.uv1_offset = Vector3(r.position.x / 1024.0, r.position.y / 1024.0, 0)
	m.roughness = 0.35
	m.emission_texture = ATLAS
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.14)
	var z := TV.mi(h, q, m, Vector3(0, 0, 0.0213))
	z.name = "Ziarovka"
	for l in [[0.206, 0.004, 0, 0.0715], [0.206, 0.004, 0, -0.0715], [0.004, 0.146, 0.1015, 0], [0.004, 0.146, -0.1015, 0]]:
		TV.bx(h, Vector3(l[0], l[1], 0.0025), TV.mat(0x15171a, 0.8), Vector3(l[2], l[3], 0.0215))
	var s := TV.bx(h, Vector3(0.202, 0.142, 0.0006), sklo(Color(0.8, 0.88, 0.94, 0.1), 0.05), Vector3(0, 0, 0.0226))
	s.name = "Sklo"
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# prívodná krabička s priechodkou
	TV.rb(h, 0.05, 0.036, 0.024, 0.004, al, Vector3(0, -0.052, -0.028))
	toc(h, [[0.0, 0.0], [0.0095, 0.0], [0.0095, 0.006], [0.007, 0.012], [0.0, 0.012]], al, Vector3(0, -0.068, -0.028), Vector3(PI, 0, 0), 8)
	drot(g, [Vector3(0, -0.078, 0.038), Vector3(0, -0.098, 0.03), Vector3(0, -0.098, 0.012), Vector3(0, -0.086, 0.0)], 0.0042, TV.plast(0x1b1d20, 0.6, 0.0), 8)
	_hotovo(h)
	_hotovo(t)
	return g


## Motorová siréna: držiak, rebrovaný motor, bubon s okienkami, zvon s ochranným košom, štítok.
static func sirena() -> Node3D:
	var g := Node3D.new()
	var cer := lak(0xb9261d, 0.42, 0.0, 0.5)
	var tmc := lak(0x8f1c15, 0.5, 0.0, 0.3)
	cer.cull_mode = BaseMaterial3D.CULL_DISABLED
	var poz := TV.kov(0x8d959c, 0.45)
	var tm := TV.mat(0x17181a, 0.9)
	# držiak zo stenovej platne a dvoch vzpier
	TV.rb(g, 0.13, 0.25, 0.006, 0.008, poz, Vector3(0, -0.055, 0.003))
	for sx in [-1, 1]:
		for y in [0.052, -0.165]:
			TV.cy(g, 0.0085, 0.0085, 0.006, poz, Vector3(sx * 0.05, y, 0.0085), VPRED, 6)
		TV.mi(g, profil([[0.0, -0.15], [0.012, -0.15], [0.165, -0.105], [0.165, -0.092], [0.0, -0.095]], 0.006, 0.0008), poz, Vector3(sx * 0.044, 0, 0))
	TV.rb(g, 0.1, 0.006, 0.12, 0.002, poz, Vector3(0, -0.0925, 0.11))
	# motor s chladiacimi rebrami
	var body: Array = [[0.0, 0.012], [0.05, 0.012], [0.062, 0.02]]
	for i in 9:
		var z := 0.028 + i * 0.0115
		body.append_array([[0.062, z], [0.071, z + 0.0008], [0.071, z + 0.0042], [0.062, z + 0.005]])
	body.append_array([[0.064, 0.136], [0.092, 0.146], [0.108, 0.15], [0.108, 0.158], [0.099, 0.158]])
	toc(g, body, tmc, Vector3.ZERO, VPRED, 36)
	TV.rb(g, 0.052, 0.036, 0.05, 0.004, tmc, Vector3(0, 0.082, 0.078))
	for sx in [-1, 1]:
		skrutka(g, Vector3(sx * 0.019, 0.09, 0.1035), 0.0032, sx * 0.4)
	# bubon: tmavé vnútro, dve obruče a medzi nimi stĺpiky
	toc(g, [[0.098, 0.155], [0.098, 0.216]], tm, Vector3.ZERO, VPRED, 36)
	for k in 14:
		var u := k * TAU / 14
		var st := TV.bx(g, Vector3(0.011, 0.022, 0.06), cer, Vector3(cos(u) * 0.101, sin(u) * 0.101, 0.186))
		st.rotation.z = u
	toc(g, [[0.096, 0.206], [0.108, 0.208], [0.111, 0.212], [0.108, 0.217], [0.092, 0.221], [0.091, 0.232], [0.099, 0.252], [0.115, 0.275], [0.138, 0.299], [0.149, 0.309], [0.153, 0.316], [0.150, 0.321], [0.145, 0.3185], [0.133, 0.303], [0.111, 0.280], [0.094, 0.255], [0.086, 0.232], [0.0, 0.231]], cer, Vector3.ZERO, VPRED, 48)
	# rotor vo zvone a drôtený kôš
	TV.cy(g, 0.084, 0.084, 0.001, tm, Vector3(0, 0, 0.2325), VPRED, 32)
	for k in 8:
		var l := TV.bx(g, Vector3(0.066, 0.003, 0.012), poz, Vector3(cos(k * TAU / 8) * 0.045, sin(k * TAU / 8) * 0.045, 0.238))
		l.rotation = Vector3(0, 0, k * TAU / 8)
	toc(g, [[0.0, 0.254], [0.013, 0.251], [0.017, 0.243], [0.017, 0.232]], poz, Vector3.ZERO, VPRED, 20)
	for r in [0.045, 0.082, 0.119]:
		var kr: Array = []
		for i in 33:
			var u := TAU * i / 32.0
			kr.append(Vector3(cos(u) * r, sin(u) * r, 0.321 - (0.004 if r > 0.1 else 0.0)))
		drot(g, kr, 0.0016, poz, 6)
	for k in 3:
		var u := k * PI / 3
		var d := Vector3(cos(u), sin(u), 0)
		drot(g, [d * -0.147 + Vector3(0, 0, 0.316), d * -0.08 + Vector3(0, 0, 0.3215), d * 0.08 + Vector3(0, 0, 0.3215), d * 0.147 + Vector3(0, 0, 0.316)], 0.0018, poz, 6)
	obrazok(g, "sirena", 0.1, 0.0237, Vector3(0, -0.128, 0.0065))
	return _hotovo(g)


## Obrázok nalepený na valec s osou Y (polomer r, stred valca v c): šírka w, výška h, uhol stredu u.
static func _oblepka(g: Node3D, id: String, w: float, h: float, r: float, c: Vector3, u := 0.0) -> void:
	var kl := "ob%s|%s|%s" % [w, h, r]
	if not _siete.has(kl):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 10
		for i in n:
			var q := []
			for e in [[i, 1.0], [i + 1, 1.0], [i + 1, 0.0], [i, 0.0]]:
				var a: float = (float(e[0]) / n - 0.5) * w / r
				q.append([Vector3(sin(a) * r, (0.5 - e[1]) * h, cos(a) * r), Vector3(sin(a), 0, cos(a)), Vector2(float(e[0]) / n, e[1])])
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_normal(q[k][1])
				st.set_uv(q[k][2])
				st.add_vertex(q[k][0])
		st.generate_tangents()
		_siete[kl] = preload("res://skripty/polia.gd").hotovo(st, true)
	var x := TV.mi(g, _siete[kl], potlac(id), c, Vector3(0, u, 0))
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Elektrický ohrievač vody 80 l: smaltovaný plášť s lemami, teplomer, gombík, armatúry.
static func bojler() -> Node3D:
	var g := Node3D.new()
	var t := Node3D.new()
	g.add_child(t)
	var c := Vector3(0, 0, 0.225)
	var sm := TV.plast(0xcdcac2, 0.3, 0.5)
	var sivy := TV.plast(0x5d656d, 0.5, 0.2)
	var ko := TV.kov(0xb9c0c6, 0.3)
	var med := TV.kov(0xb8713f, 0.3)
	toc(t, [[0.0, -0.395], [0.17, -0.395], [0.205, -0.385], [0.217, -0.365], [0.22, -0.345], [0.2215, -0.343], [0.2215, -0.337], [0.22, -0.335], [0.22, 0.335], [0.2215, 0.337], [0.2215, 0.343], [0.22, 0.345], [0.216, 0.372], [0.2, 0.396], [0.165, 0.414], [0.1, 0.426], [0.0, 0.43]], sm, c, Vector3.ZERO, 56)
	# spodný plastový kryt s vývodmi
	toc(t, [[0.0, -0.43], [0.12, -0.43], [0.15, -0.424], [0.165, -0.41], [0.17, -0.394]], sivy, c, Vector3.ZERO, 48)
	_oblepka(t, "teplomer", 0.082, 0.082, 0.2212, c + Vector3(0, 0.12, 0))
	var am := StandardMaterial3D.new()
	am = TV.kov(0xc9ced2, 0.25)
	toc(t, [[0.0455, 0.0], [0.0455, 0.005], [0.0425, 0.0075], [0.0405, 0.005], [0.0405, 0.0]], am, c + Vector3(0, 0.12, 0.2185), VPRED, 40)
	var ruc := TV.bx(t, Vector3(0.0022, 0.03, 0.001), TV.mat(0xb3261e, 0.5), c + Vector3(-0.0075, 0.1295, 0.2232))
	ruc.rotation.z = 0.75
	TV.cy(t, 0.0035, 0.0035, 0.003, TV.mat(0x1b1c1e, 0.5), c + Vector3(0, 0.12, 0.2232), VPRED, 14)
	_oblepka(t, "bojler", 0.115, 0.0614, 0.2206, c + Vector3(0, -0.02, 0))
	# ovládací panel: gombík so stupnicou
	_oblepka(t, "gombik", 0.084, 0.084, 0.2207, c + Vector3(0, -0.27, 0))
	toc(t, [[0.0, 0.021], [0.014, 0.021], [0.0165, 0.018], [0.0185, 0.004], [0.0215, 0.0], [0.0215, -0.003]], sivy, c + Vector3(0, -0.27, 0.2205), VPRED, 28)
	var ry := TV.bx(t, Vector3(0.0022, 0.013, 0.001), TV.mat(0xc6c3ba, 0.5), c + Vector3(0.004, -0.2635, 0.2417))
	ry.rotation.z = -0.55
	# závesy a skrutky na stene
	for y in [0.27, -0.25]:
		TV.rb(t, 0.3, 0.036, 0.004, 0.004, TV.kov(0x9aa3ab, 0.4), Vector3(0, y, 0.003))
		for sx in [-1, 1]:
			TV.bx(t, Vector3(0.03, 0.03, 0.05), TV.kov(0x9aa3ab, 0.4), Vector3(sx * 0.075, y, 0.026))
			TV.cy(t, 0.0095, 0.0095, 0.007, ko, Vector3(sx * 0.13, y, 0.0085), VPRED, 6)
	# prívod studenej (poistný ventil s páčkou) a vývod teplej vody
	for d in [[-0.07, 0x2f6fd6], [0.07, 0xc8372d]]:
		var x: float = d[0]
		TV.cy(t, 0.0125, 0.0125, 0.03, ko, Vector3(x, -0.443, 0.2), Vector3.ZERO, 6)
		TV.cy(t, 0.0155, 0.0155, 0.008, TV.plast(d[1], 0.4, 0.4), Vector3(x, -0.431, 0.2), Vector3.ZERO, 24)
		drot(t, [Vector3(x, -0.45, 0.2), Vector3(x, -0.505, 0.2), Vector3(x, -0.535, 0.17), Vector3(x, -0.54, 0.09), Vector3(x, -0.54, 0.0)], 0.0088, med, 10)
		toc(t, [[0.0, 0.0], [0.024, 0.0], [0.022, 0.004], [0.012, 0.0075], [0.0, 0.0075]], am, Vector3(x, -0.54, 0.0), VPRED, 24)
	TV.rb(t, 0.03, 0.04, 0.028, 0.004, TV.kov(0xb08d45, 0.35), Vector3(-0.07, -0.48, 0.2))
	TV.cy(t, 0.0095, 0.0095, 0.026, TV.kov(0xb08d45, 0.35), Vector3(-0.07, -0.48, 0.224), VPRED, 14)
	TV.rb(t, 0.011, 0.042, 0.006, 0.0025, TV.plast(0xc8372d, 0.4, 0.4), Vector3(-0.07, -0.49, 0.24))
	drot(t, [Vector3(0.0, -0.428, 0.24), Vector3(0.0, -0.462, 0.235), Vector3(0.0, -0.475, 0.17), Vector3(0.0, -0.45, 0.06), Vector3(0.0, -0.42, 0.0)], 0.0052, TV.plast(0xc9c6bd, 0.5, 0.0), 8)
	_hotovo(t)
	kontrolka(g, c + Vector3(0.058, -0.27, 0.2125), 0.0042)
	return g


## Domáca vodáreň k napájačkám: modrá tlaková nádoba na nohách, na nej motor s čerpadlom a manometrom.
static func cerpadlo() -> Node3D:
	var g := Node3D.new()
	var mod := lak(0x1f5f9e, 0.4, 0.0, 0.5)
	var liat := lak(0x3b4148, 0.6, 0.1, 0.1)
	var zel := lak(0x2f6b4c, 0.45, 0.0, 0.4)
	var ko := TV.kov(0xb4bbc1, 0.32)
	var mos := TV.kov(0xb08d45, 0.35)
	var lezi := Vector3(0, 0, PI / 2)
	var y0 := -0.36
	# nádoba (os X)
	var o: Array = [[0.0, -0.285]]
	for i in range(1, 9):
		var u := (PI / 2) * i / 8.0
		o.append([0.13 * sin(u), -0.225 - 0.06 * cos(u)])
	for i in range(0, 8):
		var u := (PI / 2) * i / 8.0
		o.append([0.13 * cos(u), 0.225 + 0.06 * sin(u)])
	o.append([0.0, 0.285])
	var stred := Vector3(0, y0 + 0.205, 0.22)
	toc(g, o, mod, stred, lezi, 40)
	toc(g, [[0.1305, -0.006], [0.1325, -0.003], [0.1325, 0.003], [0.1305, 0.006]], mod, stred, lezi, 40)
	for sx in [-1, 1]:
		TV.mi(g, profil([[0.10, y0], [0.34, y0], [0.34, y0 + 0.006], [0.315, y0 + 0.03], [0.30, y0 + 0.115], [0.14, y0 + 0.115], [0.125, y0 + 0.03], [0.10, y0 + 0.006]], 0.028, 0.002), mod, Vector3(sx * 0.17, 0, 0))
	toc(g, [[0.0, 0.026], [0.034, 0.026], [0.046, 0.02], [0.046, 0.008], [0.058, 0.004], [0.058, 0.0]], ko, stred + Vector3(-0.281, 0, 0), Vector3(0, 0, PI / 2), 28)
	# konzola a motor s rebrami (os X)
	TV.rb(g, 0.3, 0.012, 0.13, 0.004, mod, stred + Vector3(0.0, 0.142, 0))
	var mo := stred + Vector3(0.07, 0.232, 0)
	var body: Array = [[0.0, -0.095], [0.066, -0.095], [0.072, -0.088]]
	for i in 11:
		var x := -0.082 + i * 0.0125
		body.append_array([[0.07, x], [0.08, x + 0.0008], [0.08, x + 0.0044], [0.07, x + 0.0052]])
	body.append_array([[0.072, 0.058], [0.077, 0.062], [0.077, 0.098], [0.068, 0.108], [0.0, 0.11]])
	toc(g, body, zel, mo, Vector3(0, 0, -PI / 2), 36)
	for r in [0.02, 0.036, 0.052]:
		var kr: Array = []
		for i in 25:
			var u := TAU * i / 24.0
			kr.append(mo + Vector3(0.1105, cos(u) * r, sin(u) * r))
		drot(g, kr, 0.0016, TV.mat(0x15181b, 0.8), 6)
	for sz in [-1, 1]:
		TV.rb(g, 0.11, 0.016, 0.03, 0.003, zel, mo + Vector3(-0.01, -0.082, sz * 0.05))
	TV.rb(g, 0.085, 0.04, 0.07, 0.006, liat, mo + Vector3(0.0, 0.092, 0))
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		TV.cy(g, 0.0045, 0.0045, 0.004, ko, mo + Vector3(q.x * 0.034, 0.114, q.y * 0.027), Vector3.ZERO, 6)
	# hlava čerpadla s prírubou, sacie a výtlačné hrdlo
	toc(g, [[0.0, -0.098], [0.045, -0.098], [0.066, -0.088], [0.082, -0.07], [0.086, -0.04], [0.086, -0.012], [0.094, -0.012], [0.094, 0.0], [0.0, 0.0]], liat, mo + Vector3(-0.095, 0, 0), Vector3(0, 0, -PI / 2), 40)
	for k in 6:
		var u := k * TAU / 6 + 0.3
		TV.cy(g, 0.006, 0.006, 0.008, ko, mo + Vector3(-0.111, cos(u) * 0.09, sin(u) * 0.09), lezi, 6)
	TV.cy(g, 0.026, 0.026, 0.035, liat, mo + Vector3(-0.205, 0, 0), lezi, 24)
	TV.cy(g, 0.031, 0.031, 0.016, mos, mo + Vector3(-0.226, 0, 0), lezi, 6)
	TV.cy(g, 0.022, 0.022, 0.05, liat, mo + Vector3(-0.145, 0.095, 0), Vector3.ZERO, 24)
	TV.rb(g, 0.045, 0.045, 0.045, 0.006, mos, mo + Vector3(-0.145, 0.135, 0))
	# manometer a tlakový spínač na mosadznom kríži
	TV.cy(g, 0.008, 0.008, 0.03, mos, mo + Vector3(-0.145, 0.170, 0), Vector3.ZERO, 12)
	toc(g, [[0.0, -0.012], [0.03, -0.012], [0.032, -0.008], [0.032, 0.010], [0.029, 0.012], [0.0275, 0.008]], ko, mo + Vector3(-0.145, 0.208, 0), VPRED, 32)
	obrazok(g, "teplomer", 0.055, 0.055, mo + Vector3(-0.145, 0.208, 0.0085))
	var ruc := TV.bx(g, Vector3(0.0016, 0.022, 0.0008), TV.mat(0xb3261e, 0.5), mo + Vector3(-0.139, 0.215, 0.0094))
	ruc.rotation.z = -0.7
	TV.cy(g, 0.009, 0.009, 0.03, mos, mo + Vector3(-0.11, 0.135, 0), lezi, 12)
	TV.rb(g, 0.05, 0.055, 0.045, 0.005, TV.plast(0x22262a, 0.5, 0.2), mo + Vector3(-0.075, 0.145, 0))
	# opletená hadica z čerpadla do nádoby a prívodný kábel
	drot(g, [mo + Vector3(-0.145, 0.135, 0.022), mo + Vector3(-0.15, 0.13, 0.09), mo + Vector3(-0.19, 0.03, 0.14), stred + Vector3(-0.21, 0.05, 0.135), stred + Vector3(-0.2, 0.0, 0.118)], 0.0125, TV.kov(0x9aa2a9, 0.4), 12)
	drot(g, [mo + Vector3(0.043, 0.09, 0), mo + Vector3(0.075, 0.1, -0.03), mo + Vector3(0.06, 0.12, -0.1), Vector3(0.05, 0.2, 0.03), Vector3(0.0, 0.25, 0.006)], 0.0055, TV.plast(0x17191c, 0.6, 0.0), 8)
	drot(g, [mo + Vector3(-0.05, 0.15, 0), mo + Vector3(-0.03, 0.155, 0.015), mo + Vector3(-0.015, 0.125, 0.02), mo + Vector3(-0.012, 0.112, 0.01)], 0.0045, TV.plast(0x17191c, 0.6, 0.0), 8)
	var nap := _oblepka_os(g, "cerpadlo", 0.105, 0.0254, 0.0815, mo + Vector3(-0.012, 0, 0))
	nap.rotation.x = 0.1
	return _hotovo(g)


## Štítok na ležiacom valci (os X).
static func _oblepka_os(g: Node3D, id: String, w: float, h: float, r: float, c: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = c
	g.add_child(p)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6
	for i in n:
		var q := []
		for e in [[0.0, i], [1.0, i], [1.0, i + 1], [0.0, i + 1]]:
			var a: float = (0.5 - float(e[1]) / n) * h / r
			q.append([Vector3((e[0] - 0.5) * w, sin(a) * r, cos(a) * r), Vector3(0, sin(a), cos(a)), Vector2(e[0], float(e[1]) / n)])
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(q[k][1])
			st.set_uv(q[k][2])
			st.add_vertex(q[k][0])
	st.generate_tangents()
	TV.mi(p, preload("res://skripty/polia.gd").hotovo(st), potlac(id), Vector3.ZERO)
	return p


## Tri svorky WAGO: priehľadné telo, mosadzná lišta, oranžové páčky, otvory na vodiče.
static func wago() -> Node3D:
	var g := Node3D.new()
	var telo := sklo(Color(0.88, 0.92, 0.95, 0.55), 0.1)
	var or_ := TV.plast(0xf08a1c, 0.4, 0.4)
	var tm := TV.mat(0x1c1e21, 0.8)
	for q in [[-0.0335, 2, 0.16], [0.0, 3, 0.0], [0.034, 2, -0.2]]:
		var k := Node3D.new()
		k.position = Vector3(q[0], 0, 0)
		k.rotation.y = q[2]
		g.add_child(k)
		var n: int = q[1]
		var w := n * 0.0112 + 0.003
		TV.mi(k, profil([[-0.021, 0.0], [0.022, 0.0], [0.022, 0.0175], [0.015, 0.0215], [-0.017, 0.0215], [-0.021, 0.0175]], w, 0.0008), telo, Vector3.ZERO)
		TV.bx(k, Vector3(w - 0.004, 0.011, 0.02), TV.kov(0xb9bec2, 0.35), Vector3(0, 0.009, -0.004))
		TV.bx(k, Vector3(w - 0.004, 0.0035, 0.034), TV.plast(0x8d949a, 0.5, 0.0), Vector3(0, 0.0028, 0.0))
		for i in n:
			var x := (i - (n - 1) / 2.0) * 0.0112
			TV.mi(k, profil([[-0.0195, 0.0195], [-0.016, 0.0185], [0.013, 0.0195], [0.0145, 0.0215], [0.013, 0.0245], [-0.0165, 0.0245], [-0.0195, 0.0225]], 0.0088, 0.0006), or_, Vector3(x, 0, 0))
			TV.cy(k, 0.0036, 0.0036, 0.0008, tm, Vector3(x, 0.0085, 0.0221), VPRED, 16)
			toc(k, [[0.0048, 0.0], [0.0044, 0.0008], [0.0036, 0.0]], telo, Vector3(x, 0.0085, 0.0221), VPRED, 16)
		_hotovo(k)
	return g


# --- rozvádzač -----------------------------------------------------------------------------------

const MER := 1.6          # zväčšenie modulov v rozvádzači (aby bolo z diaľky vidno, čo je osadené)
const LISTA_Y := 0.115    # výška lišty DIN voči stredu skrine
const ZAD := 0.014        # montážny plech

static func slot_x(s: float) -> float:
	return -0.205 + (s + 0.5) * M * MER


## Oceľová skriňa 64 × 84 cm so zapusteným vnútrom, žľabmi, lištou a zbernicami. Dvierka sú uzol
## „Dvierka“ s pántom vľavo, moduly a vodiče sa kreslia do uzla „Moduly“ (moduly()).
static func rozvadzac(g: Node3D) -> void:
	var t := Node3D.new()
	t.name = "Skrina"
	g.add_child(t)
	var ral := lak(0xb3b8b9, 0.5, 0.0, 0.25)
	var vnu := lak(0x878d91, 0.6, 0.0, 0.1)
	var tes := TV.mat(0x23262a, 0.9)
	var ko := TV.kov(0xb4bbc1, 0.34)
	for q in [[0.03, 0.84, -0.305, 0.0], [0.03, 0.84, 0.305, 0.0], [0.6, 0.03, 0.0, 0.405], [0.6, 0.03, 0.0, -0.405]]:
		TV.rb(t, q[0], q[1], 0.162, 0.004, ral, Vector3(q[2], q[3], 0.081))
	TV.bx(t, Vector3(0.6, 0.8, 0.006), vnu, Vector3(0, 0, ZAD - 0.003))
	for q in [[0.004, 0.782, -0.292, 0.0], [0.004, 0.782, 0.292, 0.0], [0.588, 0.004, 0.0, 0.392], [0.588, 0.004, 0.0, -0.392]]:
		TV.bx(t, Vector3(q[0], q[1], 0.006), tes, Vector3(q[2], q[3], 0.1625))
	# priechodky na vrchu
	for x in [-0.15, -0.05, 0.05, 0.15]:
		toc(t, [[0.0, 0.0], [0.022, 0.0], [0.022, 0.006], [0.017, 0.007], [0.017, 0.014], [0.011, 0.018], [0.0, 0.018]], TV.plast(0x7d858c, 0.5, 0.1), Vector3(x, 0.42, 0.06), Vector3.ZERO, 6)
	# žľaby s hrebeňom: vodorovný hore a v strede, zvislý vľavo
	_zlab(t, Vector3(0.0, 0.285, ZAD), 0.56, false)
	_zlab(t, Vector3(0.0, -0.05, ZAD), 0.56, false)
	_zlab(t, Vector3(-0.255, 0.1175, ZAD), 0.285, true)
	# lišta DIN (klobúkový profil) s otvormi
	var li := TV.kov(0x98a0a7, 0.42)
	var x0 := -0.225
	var x1 := 0.278
	for sy in [-1.0, 1.0]:
		TV.bx(t, Vector3(x1 - x0, 0.0125, 0.0016), li, Vector3((x0 + x1) / 2, LISTA_Y + sy * 0.0218, ZAD + 0.0122))
		TV.bx(t, Vector3(x1 - x0, 0.0016, 0.012), li, Vector3((x0 + x1) / 2, LISTA_Y + sy * 0.0156, ZAD + 0.0062))
	TV.bx(t, Vector3(x1 - x0, 0.031, 0.0016), li, Vector3((x0 + x1) / 2, LISTA_Y, ZAD + 0.0009))
	for k in 12:
		TV.rb(t, 0.022, 0.008, 0.0006, 0.0035, tes, Vector3(x0 + 0.03 + k * 0.04, LISTA_Y, ZAD + 0.0019))
	# zbernice N (modré držiaky) a PE (zelené)
	for q in [[-0.1375, 0x2f6fd6, "N"], [0.1375, 0x2fa84a, "PE"]]:
		var c := Vector3(q[0], -0.155, ZAD)
		for sx in [-1, 1]:
			TV.rb(t, 0.022, 0.05, 0.036, 0.004, TV.plast(q[1], 0.45, 0.2), c + Vector3(sx * 0.107, 0, 0.018))
		TV.rb(t, 0.225, 0.017, 0.015, 0.002, TV.kov(0xc09a4c, 0.3), c + Vector3(0, 0.0, 0.0415))
		for k in 9:
			skrutka(t, c + Vector3(-0.084 + k * 0.021, 0, 0.049), 0.0052, k * 0.7)
		TV.napis(t, q[2], 0.05, 0.026, Color(1, 1, 1, 0), Z.farba(q[1]).lightened(0.55), c + Vector3(0, -0.047, 0.001))
	obrazok(t, "karta", 0.36, 0.1035, Vector3(-0.06, -0.31, ZAD + 0.001))
	TV.rb(t, 0.372, 0.1155, 0.0008, 0.004, sklo(Color(0.86, 0.92, 0.97, 0.14), 0.08), Vector3(-0.06, -0.31, ZAD + 0.0024))
	# kontrolka napätia a servisná zásuvka na lište
	var mk := Node3D.new()
	mk.position = Vector3(slot_x(12.6), LISTA_Y, ZAD + 0.012)
	mk.scale = Vector3.ONE * MER
	t.add_child(mk)
	var biely := TV.plast(0xc6c3ba, 0.42, 0.25)
	var obrys := [[0.006, -0.0425], [0.0495, -0.0425], [0.0505, -0.0245], [0.0655, -0.0225], [0.0665, -0.0215], [0.0665, 0.0215], [0.0655, 0.0225], [0.0505, 0.0245], [0.0495, 0.0425], [0.006, 0.0425]]
	TV.mi(mk, profil(obrys, M - 0.0003, 0.0007), biely, Vector3.ZERO)
	toc(mk, [[0.0062, 0.0], [0.0062, 0.0014], [0.0052, 0.002]], TV.mat(0x1b1d20, 0.6), Vector3(0, 0.004, 0.0665), VPRED, 24)
	var zs := Vector3(M * 2.05, 0, 0)
	TV.mi(mk, profil(obrys, M * 2.6, 0.0007), TV.plast(0xbfc3c5, 0.45, 0.2), zs)
	_vlozka(mk, TV.plast(0xbfc3c5, 0.45, 0.2), TV.plast(0xaeb3b6, 0.5, 0.1), 0.0738, 0.0165)
	for c in mk.get_children().slice(3):
		(c as Node3D).position += zs
	_hotovo(mk)
	var mod := Node3D.new()
	mod.name = "Moduly"
	g.add_child(mod)
	_hotovo(t)
	_dvierka(g, ral, ko, tes)


static func _zlab(t: Node3D, p: Vector3, dl: float, zvisly: bool) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.z = PI / 2 if zvisly else 0.0
	t.add_child(n)
	var si := TV.plast(0x747c82, 0.55, 0.05)
	var tm := TV.mat(0x3f454b, 0.9)
	TV.bx(n, Vector3(dl, 0.046, 0.046), tm, Vector3(0, 0, 0.024))
	TV.rb(n, dl, 0.05, 0.004, 0.003, si, Vector3(0, 0, 0.052))
	var pocet := int(dl / 0.0125)
	for sy in [-1.0, 1.0]:
		TV.bx(n, Vector3(dl, 0.002, 0.014), si, Vector3(0, sy * 0.024, 0.007))
		for k in pocet:
			TV.bx(n, Vector3(0.0072, 0.002, 0.044), si, Vector3((k - (pocet - 1) / 2.0) * 0.0125, sy * 0.024, 0.028))
	for x in [-dl / 2, dl / 2]:
		TV.bx(n, Vector3(0.002, 0.048, 0.05), si, Vector3(x, 0, 0.026))


static func _dvierka(g: Node3D, ral: Material, ko: Material, tes: Material) -> void:
	var p := Node3D.new()
	p.name = "Dvierka"
	p.position = Vector3(-0.305, 0, 0.172)
	g.add_child(p)
	var t := Node3D.new()
	t.position.x = 0.305
	p.add_child(t)
	for q in [[0.632, 0.052, 0.0, 0.39], [0.632, 0.052, 0.0, -0.39], [0.052, 0.832, -0.29, 0.0], [0.052, 0.832, 0.29, 0.0]]:
		TV.rb(t, q[0], q[1], 0.016, 0.006, ral, Vector3(q[2], q[3], 0.0))
	for q in [[0.532, 0.005, 0.0, 0.3625], [0.532, 0.005, 0.0, -0.3625], [0.005, 0.73, -0.2635, 0.0], [0.005, 0.73, 0.2635, 0.0]]:
		TV.bx(t, Vector3(q[0], q[1], 0.018), tes, Vector3(q[2], q[3], 0.0))
	var s := TV.bx(t, Vector3(0.53, 0.73, 0.003), sklo(Color(0.62, 0.7, 0.76, 0.05), 0.12), Vector3.ZERO)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obrazok(t, "blesk", 0.085, 0.075, Vector3(0.19, -0.3, 0.0022))
	# zámok na štvrť otáčky a pánty
	toc(t, [[0.0, 0.009], [0.012, 0.009], [0.014, 0.0065], [0.014, 0.0]], ko, Vector3(0.29, 0.0, 0.008), VPRED, 28)
	TV.rb(t, 0.0085, 0.034, 0.012, 0.003, TV.plast(0x24282c, 0.45, 0.3), Vector3(0.29, 0.0, 0.0215))
	for y in [0.28, -0.28]:
		TV.cy(t, 0.0075, 0.0075, 0.07, ko, Vector3(-0.316, y, 0.004), Vector3.ZERO, 16)
		TV.cy(t, 0.0045, 0.0045, 0.078, ko, Vector3(-0.316, y, 0.004), Vector3.ZERO, 10)
	_hotovo(t)


## Moduly podľa skutočného stavu hry. mods – prístroje na lište, zap – hlavný vypínač,
## droty – {svorka: [farba, …]} žily, ktoré už hráč zapojil (svorky ako v elektrina.panel_svorky()).
static func moduly(g: Node3D, mods: Array, zap: bool, droty: Dictionary) -> void:
	var r: Node3D = g.get_node_or_null("Moduly")
	if r == null:
		return
	for c in r.get_children():
		r.remove_child(c)
		c.queue_free()
	var zf := ZAD + 0.012
	var hore := LISTA_Y + 0.0425 * MER
	var dole := LISTA_Y - 0.0425 * MER
	var zd := zf + 0.036 * MER
	var n := Node3D.new()
	r.add_child(n)
	var fazy := [0x7a4a24, 0x1b1c1e, 0x868d93]
	var med := TV.kov(0xb8713f, 0.3)
	# prívod: tri fázy na hlavný vypínač, modrá na N a zelenožltá na PE
	for i in 3:
		var x := slot_x(i)
		drot(n, [Vector3(x, hore - 0.004, zd), Vector3(x, hore + 0.026, zd + 0.002), Vector3(x - 0.004, 0.262, 0.05)], 0.0046, _izol(fazy[i]), 8)
	_zila(n, -0.1375 - 0.084, 0x2f6fd6)
	_zila(n, 0.1375 - 0.084, 0x2fa84a)
	var plne := {}
	for m in mods:
		var t: String = m["t"]
		var w: int = EL.MT[t]["w"]
		var ph: int = EL.MT[t]["ph"]
		var d := modul(t, zap if t == "main" else bool(m["on"]))
		d.name = "Modul_" + str(m["id"])
		d.scale = Vector3.ONE * MER
		d.position = Vector3(slot_x(m["slot"] + (w - 1) / 2.0), LISTA_Y, zf)
		r.add_child(d)
		for i in w:
			plne[int(m["slot"]) + i] = true
		var vin: Array = m.get("in", [])
		for p in ph:
			var x := slot_x(m["slot"] + p)
			# zub prepojovacej lišty pod každým pólom, ktorý má fázu
			if t == "main" or (p < vin.size() and int(vin[p]) > 0):
				TV.bx(n, Vector3(0.0085, 0.022, 0.003), med, Vector3(x, dole - 0.009, zd))
			if t == "main":
				continue
			var zily: Array = droty.get("o:%s:%d" % [m["id"], p], [])
			if zily.is_empty() and not m.get("inv", false) and str(m.get("pre", "")) in ["", "<null>"]:
				zily = [0x1b1c1e]   # okruhy, ktoré boli zapojené už pred hráčom
			for i in zily.size():
				var xi := x + (i - (zily.size() - 1) / 2.0) * 0.0064      # dve vetvy jedného obvodu vedľa seba
				drot(n, [Vector3(xi, hore - 0.004, zd), Vector3(xi, hore + 0.024, zd + 0.004), Vector3(xi + 0.003, 0.262, 0.05)], 0.0036, _izol(zily[i]), 8)
		var nul: Array = droty.get("n:" + str(m["id"]), [])
		for i in nul.size():
			var xn := slot_x(m["slot"] + w - 1) + (i - (nul.size() - 1) / 2.0) * 0.0064
			drot(n, [Vector3(xn, hore - 0.004, zd), Vector3(xn, hore + 0.024, zd + 0.004), Vector3(xn + 0.003, 0.262, 0.05)], 0.0036, _izol(nul[i]), 8)
	# prepojovacia lišta v izolačnom profile
	TV.rb(n, 12 * M * MER, 0.013, 0.02, 0.003, TV.plast(0x5f6b78, 0.5, 0.1), Vector3(slot_x(5.5), dole - 0.022, zd))
	# záslepky na voľných miestach
	for s in range(3, 12):
		if not plne.has(s):
			TV.rb(n, M * MER - 0.001, 0.0445 * MER, 0.004, 0.0015, TV.plast(0x9da2a5, 0.5, 0.1), Vector3(slot_x(s), LISTA_Y, zf + 0.0515 * MER))
	var poz := {"N": 0, "PE": 0}
	for q in ["N", "PE"]:
		for f in droty.get(q, []):
			if poz[q] > 6:
				break
			poz[q] += 1
			_zila(n, (-0.1375 if q == "N" else 0.1375) - 0.084 + (poz[q] + 0.0) * 0.021, f)
	_hotovo(n)


## Žila zo stredného žľabu na skrutku zbernice.
static func _zila(n: Node3D, x: float, f: int) -> void:
	drot(n, [Vector3(x + 0.004, -0.07, 0.05), Vector3(x, -0.105, 0.068), Vector3(x, -0.142, 0.0585)], 0.0036, _izol(f), 8)
	if f == 0x2fa84a:
		# žltý pásik ochranného vodiča
		drot(n, [Vector3(x + 0.004, -0.07, 0.0525), Vector3(x, -0.105, 0.0705), Vector3(x, -0.140, 0.061)], 0.0017, _izol(0xf2cf1c), 6)


static func _izol(f: int) -> Material:
	return lak(f, 0.45, 0.0, 0.2)


# --- prístroje z vedľajších úloh: pohybový snímač, zvonček, nabíjačka --------------------------------

static func _gulka(g: Node3D, r: float, mt: Material, p: Vector3) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 20
	sm.rings = 10
	return TV.mi(g, sm, mt, p)


## Pohybový snímač (PIR): základňa na stenu, kĺb a sklonená hlava so šošovkou. Dióda „Led“ blikne pri pohybe.
static func snimac() -> Node3D:
	var g := Node3D.new()
	var t := Node3D.new()
	g.add_child(t)
	var biely := TV.plast(0xcfcdc5, 0.42, 0.3)
	var siva := TV.plast(0x8f959a, 0.5, 0.15)
	TV.rb(t, 0.072, 0.096, 0.02, 0.012, biely, Vector3(0, 0, 0.01))
	TV.rb(t, 0.0733, 0.0973, 0.0014, 0.0125, siva, Vector3(0, 0, 0.0135))
	TV.rb(t, 0.065, 0.089, 0.005, 0.011, biely, Vector3(0, 0, 0.0218))
	for s in [-1, 1]:
		TV.cy(t, 0.0052, 0.0052, 0.0006, TV.mat(0x9c998f, 0.8), Vector3(s * 0.0245, s * -0.0362, 0.0244), VPRED, 18)
		skrutka(t, Vector3(s * 0.0245, s * -0.0362, 0.0249), 0.0036, 0.4 + s * 0.5)
	# priechodka hore (kábel prichádza zhora), kĺb
	toc(t, [[0.0, 0.0], [0.0115, 0.0], [0.0115, 0.004], [0.0095, 0.0048], [0.0095, 0.009], [0.0, 0.009]], siva, Vector3(0, 0.0475, 0.0105), Vector3.ZERO, 8)
	toc(t, [[0.0, 0.004], [0.0125, 0.0035], [0.0145, 0.0]], siva, Vector3(0, 0.004, 0.0243), VPRED, 24)
	_gulka(t, 0.0115, siva, Vector3(0, 0.004, 0.031))
	var h := Node3D.new()
	h.position = Vector3(0, 0.003, 0.05)
	h.rotation.x = 0.2
	g.add_child(h)
	TV.rb(h, 0.058, 0.042, 0.026, 0.01, biely, Vector3.ZERO)
	TV.rb(h, 0.05, 0.0345, 0.003, 0.009, siva, Vector3(0, 0, 0.0128))
	# Fresnelova šošovka: mliečna kupola s jemnými ryhami
	var sos := TV.plast(0xe4e6e2, 0.3, 0.5)
	var body: Array = []
	for i in 9:
		var u := PI * 0.5 * i / 8.0
		body.append([sin(u) * 0.0162, 0.0138 + cos(u) * 0.0125])
	toc(h, body, sos, Vector3.ZERO, VPRED, 32)
	var ryha := TV.mat(0xa9aca8, 0.8)
	for i in [2, 4, 6]:
		var kr: Array = []
		for j in 25:
			var v := TAU * j / 24.0
			kr.append(Vector3(cos(v) * body[i][0], sin(v) * body[i][0], body[i][1] + 0.0001))
		drot(h, kr, 0.00028, ryha, 4)
	for j in 6:
		var v := PI * j / 6.0
		var ob: Array = []
		for i in range(-8, 9):
			var b: Array = body[absi(i)]
			ob.append(Vector3(cos(v) * b[0] * signf(i), sin(v) * b[0] * signf(i), b[1] + 0.0001))
		drot(h, ob, 0.00028, ryha, 4)
	_hotovo(h)
	_hotovo(t)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.32, 0.05, 0.04)
	lm.roughness = 0.25
	lm.emission = Color(1.0, 0.12, 0.05)
	var led := _gulka(h, 0.0019, lm, Vector3(0.0215, -0.0135, 0.0145))
	led.name = "Led"
	return g


## Tlačidlo zvončeka: rámček ako vypínač, okrúhle tlačidlo a podsvietená menovka.
static func zvoncek_tlacidlo(meno := "FERO") -> Node3D:
	var g := Node3D.new()
	var t := Node3D.new()
	g.add_child(t)
	var biely := TV.plast(0xc9c6bd, 0.4, 0.35)
	_ramik(t, biely)
	toc(t, [[0.0205, 0.0094], [0.0205, 0.0103], [0.0225, 0.0103], [0.0232, 0.0094]], TV.kov(0xb9c0c6, 0.3), Vector3(0, 0.0095, 0), VPRED, 36)
	toc(t, [[0.0, 0.0092], [0.0205, 0.0092]], TV.mat(0x2a2c2f, 0.8), Vector3(0, 0.0095, 0.0002), VPRED, 32)
	# menovka pod okienkom
	TV.rb(t, 0.046, 0.0125, 0.0016, 0.0025, TV.plast(0x8f8c83, 0.5, 0.1), Vector3(0, -0.0235, 0.0098))
	var pod := StandardMaterial3D.new()
	pod.albedo_color = Color(0.95, 0.9, 0.74)
	pod.emission_enabled = true
	pod.emission = Color(1.0, 0.86, 0.55)
	pod.emission_energy_multiplier = 0.22
	TV.rb(t, 0.043, 0.0098, 0.0012, 0.0015, pod, Vector3(0, -0.0235, 0.0104))
	_hotovo(t)
	TV.napis(g, meno, 0.036, 0.0072, Color(1, 1, 1, 0), Z.farba(0x2b2a26), Vector3(0, -0.0235, 0.0112))
	# samotné tlačidlo: hra ho pri stlačení zatlačí (uzol „Tlacidlo“)
	var k := Node3D.new()
	k.name = "Tlacidlo"
	k.position = Vector3(0, 0.0095, 0.0)
	g.add_child(k)
	toc(k, [[0.0, 0.0142], [0.012, 0.0139], [0.0165, 0.0131], [0.0186, 0.0118], [0.0188, 0.009]], TV.plast(0xd9d6cd, 0.3, 0.5), Vector3.ZERO, VPRED, 36)
	# zvonček na tlačidle
	var znak := TV.mat(0x6d6a62, 0.6)
	toc(k, [[0.0, 0.0052], [0.0011, 0.0051], [0.0021, 0.0042], [0.0026, 0.0024], [0.003, 0.0004], [0.0041, -0.0012], [0.0, -0.0013]], znak, Vector3(0, 0.0, 0.0141), Vector3.ZERO, 16).scale = Vector3(1, 1, 0.22)
	TV.cy(k, 0.0011, 0.0011, 0.0004, znak, Vector3(0, -0.0024, 0.0144), VPRED, 12)
	_hotovo(k)
	return g


## Gong nad dverami: zaoblená skrinka s mriežkou, pod ňou dve ladené kovové lišty.
static func gong() -> Node3D:
	var g := Node3D.new()
	var t := Node3D.new()
	g.add_child(t)
	var kremova := TV.plast(0xd8d3c4, 0.4, 0.35)
	var tma := TV.mat(0x2b2a27, 0.85)
	var mosadz := TV.kov(0xc9a24a, 0.24)
	TV.rb(t, 0.15, 0.105, 0.034, 0.014, kremova, Vector3(0, 0.02, 0.017))
	TV.rb(t, 0.1515, 0.1065, 0.0016, 0.0145, TV.plast(0xa9a493, 0.5, 0.1), Vector3(0, 0.02, 0.008))
	TV.rb(t, 0.138, 0.093, 0.004, 0.012, kremova, Vector3(0, 0.02, 0.0352))
	# mriežka reproduktora: zvislé štrbiny, kratšie po krajoch
	for i in range(-6, 7):
		var v := 0.052 - absf(i) * 0.0042
		TV.rb(t, 0.0034, v, 0.001, 0.0016, tma, Vector3(i * 0.0078, 0.024, 0.0372))
	for s in [-1, 1]:
		TV.cy(t, 0.0048, 0.0048, 0.0006, TV.mat(0x8f8b7e, 0.8), Vector3(s * 0.0605, 0.02, 0.0373), VPRED, 18)
		skrutka(t, Vector3(s * 0.0605, 0.02, 0.0378), 0.0034, 0.5 + s * 0.4)
		# ladené lišty visia na čapoch pod skrinkou
		var l := Node3D.new()
		l.name = "Lista%d" % (1 if s < 0 else 2)
		l.position = Vector3(s * 0.034, -0.0325, 0.017)
		g.add_child(l)
		TV.rb(l, 0.052, 0.019, 0.004, 0.0045, mosadz, Vector3(0, -0.0115, 0))
		TV.cy(l, 0.0022, 0.0022, 0.012, TV.kov(0x9aa0a6, 0.35), Vector3(0, -0.0045, 0), VPRED, 12)
	_hotovo(t)
	kontrolka(g, Vector3(0.0605, -0.0165, 0.0372), 0.0018)
	return g


## Nástenná nabíjačka na elektromobil: biele telo, tmavé čelo so svetelným pásom, zásuvka typu 2 a držiak kábla.
static func nabijacka() -> Node3D:
	var g := Node3D.new()
	var t := Node3D.new()
	g.add_child(t)
	var biela := lak(0xd9dbdc, 0.35, 0.0, 0.6)
	var graf := lak(0x1c1f23, 0.22, 0.1, 0.8)
	var guma := TV.mat(0x141517, 0.85)
	TV.rb(t, 0.27, 0.4, 0.09, 0.045, biela, Vector3(0, 0, 0.055))
	TV.rb(t, 0.24, 0.36, 0.02, 0.03, TV.mat(0x55595e, 0.7), Vector3(0, 0, 0.01))
	TV.rb(t, 0.225, 0.3, 0.012, 0.035, graf, Vector3(0, 0.028, 0.102))
	# zásuvka typu 2: krúžok, sedem otvorov
	toc(t, [[0.030, 0.0], [0.031, 0.008], [0.0385, 0.009], [0.041, 0.004], [0.041, 0.0]], TV.plast(0x8d949b, 0.4, 0.3), Vector3(0, -0.055, 0.107), VPRED, 40)
	toc(t, [[0.0, 0.001], [0.0305, 0.001]], guma, Vector3(0, -0.055, 0.108), VPRED, 32)
	for q in [Vector2(0, 0), Vector2(-0.014, 0), Vector2(0.014, 0), Vector2(-0.008, -0.013), Vector2(0.008, -0.013), Vector2(-0.008, 0.0135), Vector2(0.008, 0.0135)]:
		var rr: float = 0.0058 if q.y <= 0.0 else 0.0032
		toc(t, [[rr * 0.62, 0.0012], [rr * 0.7, 0.0032], [rr, 0.0032], [rr * 1.08, 0.0012]], TV.plast(0x7b8289, 0.4, 0.3), Vector3(q.x, -0.055 + q.y, 0.108), VPRED, 16)
	# háky na stočený kábel po stranách a priechodka hore
	for s in [-1, 1]:
		TV.rb(t, 0.022, 0.05, 0.03, 0.006, graf, Vector3(s * 0.142, -0.11, 0.05))
	toc(t, [[0.0, 0.0], [0.017, 0.0], [0.017, 0.007], [0.014, 0.008], [0.014, 0.018], [0.0, 0.018]], TV.plast(0x5e656c, 0.5, 0.15), Vector3(0, 0.199, 0.05), Vector3.ZERO, 8)
	_hotovo(t)
	# svetelný pás a blesk: „Pas“ hra rozsvieti (modrý = pripravená, zelený = nabíja)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.09, 0.11, 0.12)
	pm.roughness = 0.3
	var pas := TV.rb(g, 0.15, 0.007, 0.003, 0.003, pm, Vector3(0, 0.128, 0.1085))
	pas.name = "Pas"
	var bl := Node3D.new()
	bl.name = "Blesk"
	g.add_child(bl)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tr in [[Vector2(0.006, 0.026), Vector2(-0.014, -0.004), Vector2(0.001, -0.004)], [Vector2(-0.006, -0.026), Vector2(0.014, 0.004), Vector2(-0.001, 0.004)]]:
		for v in [tr[0], tr[2], tr[1]]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(v.x, v.y, 0))
	TV.mi(bl, preload("res://skripty/polia.gd").hotovo(st), pm, Vector3(0, 0.072, 0.1086))
	return g


# --- zvon na veži --------------------------------------------------------------------------------

static func _skrinka_mat() -> StandardMaterial3D:
	if _mt.has("skrinka_zvona"):
		return _mt["skrinka_zvona"]
	var m := StandardMaterial3D.new()
	m.albedo_texture = preload("res://textury/skrinka_zvona.png")
	m.albedo_color = Color(0.85, 0.85, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	m.roughness = 0.5
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mt["skrinka_zvona"] = m
	return m


## Ovládacia skrinka zvona: sivá plastová skriňa so stýkačom, zelený štart, červený stop a kontrolka.
static func skrinka_zvona() -> Node3D:
	var g := Node3D.new()
	var t := Node3D.new()
	g.add_child(t)
	var siva := lak(0xa9adaf, 0.45, 0.0, 0.35)
	var tma := lak(0x4c5156, 0.5, 0.0, 0.2)
	var chrom := TV.kov(0xc4c9cd, 0.25)
	var pryz := TV.mat(0x17181a, 0.85)
	TV.rb(t, 0.198, 0.278, 0.07, 0.014, tma, Vector3(0, 0, 0.036))
	TV.rb(t, 0.201, 0.281, 0.004, 0.014, pryz, Vector3(0, 0, 0.0725))
	TV.rb(t, 0.2, 0.28, 0.038, 0.014, siva, Vector3(0, 0, 0.0935))
	TV.rb(t, 0.176, 0.256, 0.003, 0.008, siva, Vector3(0, 0, 0.113))
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		skrutka(t, Vector3(q.x * 0.079, q.y * 0.119, 0.1148), 0.0058, 0.5 + q.x * 0.6 + q.y * 0.3)
	# piktogram zvona a typový štítok
	for e in [[Rect2(0, 0, 512, 230), Vector2(0.092, 0.0413), Vector3(-0.022, 0.073, 0.1153)], [Rect2(36, 262, 440, 214), Vector2(0.075, 0.0365), Vector3(-0.036, -0.082, 0.1153)]]:
		var q := QuadMesh.new()
		q.size = e[1]
		var m: StandardMaterial3D = _skrinka_mat().duplicate()
		var r: Rect2 = e[0]
		m.uv1_scale = Vector3(r.size.x / 512.0, r.size.y / 512.0, 1)
		m.uv1_offset = Vector3(r.position.x / 512.0, r.position.y / 512.0, 0)
		TV.mi(t, q, m, e[2]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# prstence tlačidiel; stop je hríbik, ktorý ostáva vysunutý
	for x in [-0.036, 0.036]:
		toc(t, [[0.0155, 0.0], [0.0205, 0.0], [0.0205, 0.004], [0.0185, 0.007], [0.0155, 0.007]], chrom, Vector3(x, 0.006, 0.1145), VPRED, 32)
	var cerv := TV.plast(0xb3231b, 0.35, 0.5)
	toc(t, [[0.0, 0.0245], [0.013, 0.0235], [0.0185, 0.0195], [0.0185, 0.0155], [0.011, 0.013], [0.011, 0.0], [0.0, 0.0]], cerv, Vector3(0.036, 0.006, 0.1145), VPRED, 32)
	toc(t, [[0.0062, 0.0248], [0.0083, 0.0248], [0.0083, 0.0244], [0.0062, 0.0244], [0.0062, 0.0248]], TV.mat(0xe8e6e0, 0.5), Vector3(0.036, 0.006, 0.1146), VPRED, 24)
	# dve vývodky na káble hore, jedna slepá dole
	for q in [[-0.03, 1.0], [0.03, 1.0], [0.0, -1.0]]:
		toc(t, [[0.0, 0.0], [0.0165, 0.0], [0.0165, 0.007], [0.0125, 0.009], [0.0125, 0.02], [0.0, 0.021]], TV.plast(0x6b7278, 0.5, 0.15), Vector3(q[0], 0.14 * q[1], 0.04), Vector3.ZERO if q[1] > 0 else Vector3(PI, 0, 0), 8)
	_hotovo(t)
	var st := Node3D.new()
	st.name = "Tlacidlo"
	g.add_child(st)
	var tl := Node3D.new()
	tl.position = Vector3(-0.036, 0.006, 0.1145)
	st.add_child(tl)
	toc(tl, [[0.0, 0.0088], [0.0125, 0.0085], [0.0148, 0.0065], [0.0148, 0.0], [0.0, 0.0]], TV.plast(0x1f8a43, 0.35, 0.5), Vector3.ZERO, VPRED, 32)
	TV.bx(tl, Vector3(0.0022, 0.013, 0.0004), TV.mat(0xe8e6e0, 0.5), Vector3(0, 0, 0.0088))
	kontrolka(g, Vector3(0.054, 0.076, 0.1146), 0.0062)
	return g


## Pohon zvona: elektromotor s prevodovkou na nástennej konzole a retiazkové koliesko („Remenica“) vpravo vpredu.
static func pohon_zvona() -> Node3D:
	var g := Node3D.new()
	var t := Node3D.new()
	g.add_child(t)
	var mod := lak(0x2b5c86, 0.42, 0.0, 0.45)
	var liat := lak(0x3b4148, 0.6, 0.1, 0.1)
	var ko := TV.kov(0xb4bbc1, 0.32)
	var oc := lak(0x565b60, 0.55, 0.2, 0.1)
	var lezi := Vector3(0, 0, PI / 2)
	# konzola z uholníkov priskrutkovaná do muriva
	TV.rb(t, 0.56, 0.3, 0.01, 0.006, oc, Vector3(0.02, -0.05, 0.005))
	TV.rb(t, 0.56, 0.01, 0.3, 0.004, oc, Vector3(0.02, -0.095, 0.155))
	for x in [-0.22, 0.26]:
		TV.mi(t, profil([[0.008, -0.1], [0.29, -0.1], [0.008, -0.2]], 0.008, 0.001), oc, Vector3(x, 0, 0))
	for x in [-0.23, 0.27]:
		for y in [-0.17, 0.07]:
			TV.cy(t, 0.0125, 0.0125, 0.008, ko, Vector3(x, y, 0.014), VPRED, 6)
	# motor s rebrami (os X), vľavo kryt ventilátora
	var mo := Vector3(-0.08, 0.0, 0.17)
	var body: Array = [[0.0, -0.165], [0.074, -0.163], [0.082, -0.155], [0.083, -0.11], [0.079, -0.106]]
	for i in 14:
		var x := -0.1 + i * 0.0125
		body.append_array([[0.074, x], [0.085, x + 0.0008], [0.085, x + 0.0044], [0.074, x + 0.0052]])
	body.append_array([[0.076, 0.08], [0.088, 0.084], [0.088, 0.1], [0.0, 0.1]])
	toc(t, body, mod, mo, Vector3(0, 0, -PI / 2), 40)
	for r in [0.022, 0.04, 0.058]:
		var kr: Array = []
		for i in 25:
			var u := TAU * i / 24.0
			kr.append(mo + Vector3(-0.1655, cos(u) * r, sin(u) * r))
		drot(t, kr, 0.0018, TV.mat(0x15181b, 0.8), 6)
	for sz in [-1, 1]:
		TV.rb(t, 0.15, 0.022, 0.034, 0.003, mod, mo + Vector3(-0.01, -0.083, sz * 0.058))
	# svorkovnicová skrinka na motore a ohybná hadica od steny
	TV.rb(t, 0.1, 0.05, 0.085, 0.007, liat, mo + Vector3(0.0, 0.1, 0))
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		TV.cy(t, 0.0045, 0.0045, 0.004, ko, mo + Vector3(q.x * 0.04, 0.126, q.y * 0.033), Vector3.ZERO, 6)
	TV.cy(t, 0.012, 0.012, 0.022, TV.plast(0x9aa0a6, 0.5, 0.2), Vector3(0, 0.236, 0.018), Vector3.ZERO, 12)
	drot(t, [Vector3(0, 0.25, 0.018), Vector3(0, 0.2, 0.022), Vector3(-0.004, 0.165, 0.04), Vector3(-0.02, 0.13, 0.08), Vector3(-0.04, 0.105, 0.128)], 0.0078, TV.mat(0x1b1d20, 0.7), 10)
	# závitovková prevodovka: hranatá liatinová skriňa s rebrami, výstup hore vpredu
	TV.rb(t, 0.15, 0.24, 0.16, 0.022, liat, Vector3(0.105, 0.045, 0.17))
	TV.rb(t, 0.13, 0.11, 0.12, 0.02, liat, Vector3(0.115, 0.15, 0.225))
	for i in 4:
		TV.rb(t, 0.154, 0.007, 0.164, 0.003, liat, Vector3(0.105, -0.03 + i * 0.03, 0.17))
	toc(t, [[0.0, 0.0], [0.05, 0.0], [0.05, 0.012], [0.032, 0.016], [0.032, 0.045], [0.0, 0.045]], liat, Vector3(0.18, 0.15, 0.25), Vector3(0, 0, -PI / 2), 28)
	for i in 6:
		var u := TAU * i / 6.0
		TV.cy(t, 0.005, 0.005, 0.006, ko, Vector3(0.194, 0.15 + cos(u) * 0.041, 0.25 + sin(u) * 0.041), lezi, 6)
	TV.cy(t, 0.009, 0.009, 0.012, TV.kov(0xb08d45, 0.35), Vector3(0.1, 0.212, 0.215), Vector3.ZERO, 6)
	# typový štítok
	var q := QuadMesh.new()
	q.size = Vector2(0.075, 0.0365)
	var m: StandardMaterial3D = _skrinka_mat().duplicate()
	m.uv1_scale = Vector3(440 / 512.0, 214 / 512.0, 1)
	m.uv1_offset = Vector3(36 / 512.0, 262 / 512.0, 0)
	TV.mi(t, q, m, Vector3(0.105, 0.02, 0.2541))
	# konzolové ložisko pri koliesku
	TV.rb(t, 0.02, 0.07, 0.26, 0.004, oc, Vector3(0.285, 0.15, 0.13))
	TV.cy(t, 0.026, 0.026, 0.03, liat, Vector3(0.285, 0.15, 0.25), lezi, 24)
	_hotovo(t)
	var r := Node3D.new()
	r.name = "Remenica"
	r.position = Vector3(0.35, 0.15, 0.25)
	g.add_child(r)
	TV.cy(r, 0.011, 0.011, 0.16, ko, Vector3(-0.06, 0, 0), lezi, 18)
	TV.cy(r, 0.026, 0.026, 0.034, liat, Vector3.ZERO, lezi, 24)
	TV.cy(r, 0.05, 0.05, 0.009, liat, Vector3.ZERO, lezi, 32)
	for i in 14:
		var u := TAU * i / 14.0
		var z := TV.bx(r, Vector3(0.008, 0.012, 0.011), liat, Vector3(0, cos(u) * 0.053, sin(u) * 0.053))
		z.rotation.x = u
	TV.cy(r, 0.0055, 0.0055, 0.05, ko, Vector3(0, 0, 0.0), Vector3.ZERO, 8)
	TV.zluc(r)
	return g
