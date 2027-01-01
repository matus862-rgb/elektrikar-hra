extends RefCounted
## Tvary a materiály ako v pôvodnej hre: zaoblený kváder so zrazenými hranami,
## sústružený tvar (lathe), plast s jemnou štruktúrou, kov s fotografickou textúrou.

const Z := preload("res://skripty/zdroje.gd")

static var _geo := {}
static var _mat := {}


## Kváder so zrazenými hranami (skosenie b): hrany zachytia svetlo ako pri skutočných
## predmetoch – ostré hrany kvádrov pôsobia počítačovo. Steny majú rovnaké UV ako BoxMesh
## (textúry sedia ako doteraz); skosenie pokračuje textúrou susednej steny a normály sa na
## ňom plynulo prelievajú, takže hrana pôsobí zaoblene.
static func skoseny_kvader(v: Vector3, b: float) -> Mesh:
	var k := "sk|%.4f|%.4f|%.4f|%.4f" % [v.x, v.y, v.z, b]
	if _geo.has(k):
		return _geo[k]
	var arr: Array = preload("res://skripty/polia.gd").kvader(v)
	var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var pn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var pt: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
	var pu: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var pi: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	# smer navíjania trojuholníkov rovnaký ako v BoxMesh
	var n0: Vector3 = pn[pi[0]]
	var vinutie := signf((pv[pi[1]] - pv[pi[0]]).cross(pv[pi[2]] - pv[pi[0]]).dot(n0))
	# pre každú stenu: afinné zobrazenie poloha → UV (z rohov BoxMesh) a tangenta
	var steny := {}
	for i in pv.size():
		var n: Vector3 = pn[i]
		var kl := Vector3i(roundi(n.x), roundi(n.y), roundi(n.z))
		if not steny.has(kl):
			steny[kl] = []
		steny[kl].append(i)
	var mapa := {}
	for kl in steny:
		var ix: Array = steny[kl]
		var os_n := 0 if kl.x != 0 else (1 if kl.y != 0 else 2)
		var a1 := (os_n + 1) % 3
		var a2 := (os_n + 2) % 3
		var i0: int = ix[0]
		var c1 := Vector2.ZERO
		var c2 := Vector2.ZERO
		for j in ix:
			var d: Vector3 = pv[j] - pv[i0]
			if absf(d[a1]) > 1e-6 and absf(d[a2]) < 1e-6:
				c1 = (pu[j] - pu[i0]) / d[a1]
			if absf(d[a2]) > 1e-6 and absf(d[a1]) < 1e-6:
				c2 = (pu[j] - pu[i0]) / d[a2]
		mapa[kl] = {"p0": pv[i0], "uv0": pu[i0], "c1": c1, "c2": c2, "a1": a1, "a2": a2,
			"t": Plane(pt[i0 * 4], pt[i0 * 4 + 1], pt[i0 * 4 + 2], pt[i0 * 4 + 3])}
	var h := v * 0.5
	# obyčajné polia (lambdy ich zdieľajú; „packed“ polia by si každá skopírovala)
	var vv := []
	var nn := []
	var tt := []
	var uu := []
	var ii := []
	var pridaj := func(p: Vector3, n: Vector3, kl_uv: Vector3i) -> int:
		var m: Dictionary = mapa[kl_uv]
		var d: Vector3 = p - m["p0"]
		uu.append(m["uv0"] + m["c1"] * d[m["a1"]] + m["c2"] * d[m["a2"]])
		vv.append(p)
		nn.append(n)
		var tg: Plane = m["t"]
		tt.append_array([tg.normal.x, tg.normal.y, tg.normal.z, tg.d])
		return vv.size() - 1
	var trojuholnik := func(a: int, b2: int, c: int) -> void:
		var pa: Vector3 = vv[a]
		var pb: Vector3 = vv[b2]
		var pc: Vector3 = vv[c]
		var s := signf((pb - pa).cross(pc - pa).dot(nn[a] + nn[b2] + nn[c]))
		if s == vinutie or s == 0.0:
			ii.append_array([a, b2, c])
		else:
			ii.append_array([a, c, b2])
	var stena := func(n: Vector3i) -> Vector3:
		return Vector3(n.x, n.y, n.z)
	# 1) steny zmenšené o skosenie
	for kl in mapa:
		var m: Dictionary = mapa[kl]
		var n: Vector3 = stena.call(kl)
		var os_n := 0 if kl.x != 0 else (1 if kl.y != 0 else 2)
		var a1: int = m["a1"]
		var a2: int = m["a2"]
		var rohy := []
		for s1 in [-1.0, 1.0]:
			for s2 in [-1.0, 1.0]:
				var p := Vector3.ZERO
				p[os_n] = n[os_n] * h[os_n]
				p[a1] = s1 * (h[a1] - b)
				p[a2] = s2 * (h[a2] - b)
				rohy.append(pridaj.call(p, n, kl))
		trojuholnik.call(rohy[0], rohy[1], rohy[3])
		trojuholnik.call(rohy[0], rohy[3], rohy[2])
	# 2) skosené pásy na 12 hranách (UV a tangenta zo steny A)
	for ai in 3:
		for bi in range(ai + 1, 3):
			var ei := 3 - ai - bi
			for sa in [-1, 1]:
				for sb in [-1, 1]:
					var kla := Vector3i.ZERO
					kla[ai] = sa
					var klb := Vector3i.ZERO
					klb[bi] = sb
					var na: Vector3 = stena.call(kla)
					var nb: Vector3 = stena.call(klb)
					var q := []
					for se in [-1.0, 1.0]:
						var pa := Vector3.ZERO
						pa[ai] = sa * h[ai]
						pa[bi] = sb * (h[bi] - b)
						pa[ei] = se * (h[ei] - b)
						var pb := Vector3.ZERO
						pb[ai] = sa * (h[ai] - b)
						pb[bi] = sb * h[bi]
						pb[ei] = se * (h[ei] - b)
						q.append(pridaj.call(pa, na, kla))
						q.append(pridaj.call(pb, nb, kla))
					trojuholnik.call(q[0], q[1], q[3])
					trojuholnik.call(q[0], q[3], q[2])
	# 3) trojuholníky v 8 rohoch
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				var kx := Vector3i(sx, 0, 0)
				var px := Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b))
				var py := Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b))
				var pz := Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z)
				trojuholnik.call(pridaj.call(px, Vector3(sx, 0, 0), kx), pridaj.call(py, Vector3(0, sy, 0), kx), pridaj.call(pz, Vector3(0, 0, sz), kx))
	var polia := []
	polia.resize(Mesh.ARRAY_MAX)
	polia[Mesh.ARRAY_VERTEX] = PackedVector3Array(vv)
	polia[Mesh.ARRAY_NORMAL] = PackedVector3Array(nn)
	polia[Mesh.ARRAY_TANGENT] = PackedFloat32Array(tt)
	polia[Mesh.ARRAY_TEX_UV] = PackedVector2Array(uu)
	polia[Mesh.ARRAY_INDEX] = PackedInt32Array(ii)
	_geo[k] = preload("res://skripty/polia.gd").z_poli(polia, true)
	return _geo[k]


## Zmení vrstvu veci, ktorá už môže byť v scéne. Mení sa na skrytej: engine si tak najprv zruší spojenie so svetlami,
## ktoré platilo pre starú vrstvu. Inak by veci ostal odkaz na svetlo (alebo svetlu na vec) aj po jeho zmazaní.
static func daj_vrstvu(g: GeometryInstance3D, vrstva: int) -> void:
	if g.layers == vrstva:
		return
	var vidno := g.visible
	g.visible = false
	g.layers = vrstva
	g.visible = vidno


## Zaoblený kváder (šírka, výška, hĺbka, polomer rohov) – stred v strede.
static func rb_mesh(w: float, h: float, d: float, r: float) -> ArrayMesh:
	var k := "%s|%s|%s|%s" % [w, h, d, r]
	if _geo.has(k):
		return _geo[k]
	var b: float = min(r * 0.6, d * 0.3, w * 0.25, h * 0.25)
	var rr: float = max(0.0005, min(r, w / 2 - b - 0.0005, h / 2 - b - 0.0005))
	var hw := w / 2 - b
	var hh := h / 2 - b
	# obrys zaobleného obdĺžnika (proti smeru hodinových ručičiek)
	var obrys: Array[Vector2] = []
	var seg := 5
	var rohy := [Vector2(hw - rr, -hh + rr), Vector2(hw - rr, hh - rr), Vector2(-hw + rr, hh - rr), Vector2(-hw + rr, -hh + rr)]
	var uhly := [-PI / 2, 0.0, PI / 2, PI]
	for i in 4:
		for s in seg + 1:
			var u: float = uhly[i] + (PI / 2) * s / seg
			obrys.append(rohy[i] + Vector2(cos(u), sin(u)) * rr)
	var n := obrys.size()
	# vrstvy: (posun obrysu von, z)
	var vrstvy: Array = []
	var bs := 3
	var hd: float = max(0.0005, d / 2 - b)
	for s in bs + 1:
		var t := (PI / 2) * s / bs
		vrstvy.append([b * sin(t), -hd - b * cos(t)])
	for s in bs + 1:
		var t := (PI / 2) * s / bs
		vrstvy.append([b * cos(t), hd + b * sin(t)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var bod := func(i: int, v: Array) -> Vector3:
		var p: Vector2 = obrys[i % n]
		var dirn := Vector2.ZERO
		# normála obrysu v bode
		var a: Vector2 = obrys[(i - 1 + n) % n]
		var c: Vector2 = obrys[(i + 1) % n]
		var tng := (c - a).normalized()
		dirn = Vector2(tng.y, -tng.x)
		var q: Vector2 = p + dirn * v[0]
		return Vector3(q.x, q.y, v[1])
	for li in range(1, vrstvy.size()):
		for i in n:
			var a0: Vector3 = bod.call(i, vrstvy[li - 1])
			var a1: Vector3 = bod.call(i + 1, vrstvy[li - 1])
			var b0: Vector3 = bod.call(i, vrstvy[li])
			var b1: Vector3 = bod.call(i + 1, vrstvy[li])
			for v in [a0, b1, a1, a0, b0, b1]:
				st.set_uv(Vector2(v.x + v.z, v.y))
				st.add_vertex(v)
	# predná a zadná plocha – vlastná skupina, aby sa normály nemiešali s hranami
	st.set_smooth_group(1)
	for strana in [-1, 1]:
		var z: float = (hd + b) * strana
		for i in n:
			var p0: Vector2 = obrys[i]
			var p1: Vector2 = obrys[(i + 1) % n]
			var tri := [Vector3(0, 0, z), Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z)]
			if strana > 0:
				tri = [tri[0], tri[2], tri[1]]
			for v in tri:
				st.set_uv(Vector2(v.x, v.y))
				st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	var m := preload("res://skripty/polia.gd").hotovo(st, true)
	_geo[k] = m
	return m


## Sústružený tvar: body [polomer, výška] okolo osi Y.
static func lathe_mesh(body: Array, seg := 28) -> ArrayMesh:
	var k := str(body) + str(seg)
	if _geo.has(k):
		return _geo[k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, body.size()):
		var p0: Array = body[i - 1]
		var p1: Array = body[i]
		for s in seg:
			var u0 := TAU * s / seg
			var u1 := TAU * (s + 1) / seg
			var a := Vector3(cos(u0) * p0[0], p0[1], sin(u0) * p0[0])
			var b := Vector3(cos(u1) * p0[0], p0[1], sin(u1) * p0[0])
			var c := Vector3(cos(u0) * p1[0], p1[1], sin(u0) * p1[0])
			var d := Vector3(cos(u1) * p1[0], p1[1], sin(u1) * p1[0])
			for v in [a, b, c, b, d, c]:
				st.set_uv(Vector2(atan2(v.z, v.x) / TAU, v.y * 4))
				st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	var m := preload("res://skripty/polia.gd").hotovo(st, true)
	_geo[k] = m
	return m


static func plast(c: int, drs := 0.36, lak := 0.4) -> StandardMaterial3D:
	var k := "p%d|%s|%s" % [c, drs, lak]
	if _mat.has(k):
		return _mat[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = Z.farba(c)
	m.roughness = max(drs, 0.42)
	m.clearcoat_enabled = lak > 0
	m.clearcoat = lak
	m.clearcoat_roughness = 0.35
	var id := "porcelain_001" if lak >= 0.7 else "plast_010"
	if Z.ma_sadu(id):
		m.normal_enabled = true
		m.normal_texture = Z.textura("materialy/%s_nor.jpg" % id, false)
		m.normal_scale = 0.3
		m.uv1_scale = Vector3(7, 7, 1)
		m.uv1_triplanar = true
	_mat[k] = m
	return m


static func kov(c: int, drs := 0.32) -> StandardMaterial3D:
	var k := "k%d|%s" % [c, drs]
	if _mat.has(k):
		return _mat[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = Z.farba(c)
	m.metallic = 0.85
	m.roughness = drs
	if Z.ma_sadu("metal_009"):
		m.normal_enabled = true
		m.normal_texture = Z.textura("materialy/metal_009_nor.jpg", false)
		m.normal_scale = 0.5
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(3, 3, 3)
	_mat[k] = m
	return m


static func mat(c: int, drs := 0.6) -> StandardMaterial3D:
	var k := "m%d|%s" % [c, drs]
	if _mat.has(k):
		return _mat[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = Z.farba(c)
	m.roughness = drs
	_mat[k] = m
	return m


static func papier_mat(obrazok: String, drs := 0.8) -> StandardMaterial3D:
	var k := "papier|%s|%s" % [obrazok, drs]
	if not _mat.has(k):
		var m := StandardMaterial3D.new()
		var img: Image = (load(obrazok) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		if not img.has_mipmaps():
			img.generate_mipmaps()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.albedo_color = Color(0.86, 0.86, 0.86)      # čistá biela by sa pod čelovkou vypálila
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness = drs
		_mat[k] = m
	return _mat[k]


## Papier (oznam, plagát, kalendár, menovka): výrez z obrázka textury/papiere.png; vyrez je v bodoch obrázka 1024 × 1024.
static func papier(r: Node3D, w: float, h: float, vyrez: Rect2, p: Vector3, nakrivo := 0.0, obrazok := "res://textury/papiere.png", drs := 0.8) -> MeshInstance3D:
	var a := vyrez.position / 1024.0
	var b := vyrez.end / 1024.0
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-w / 2, h / 2, 0), Vector3(w / 2, h / 2, 0), Vector3(w / 2, -h / 2, 0), Vector3(-w / 2, -h / 2, 0)])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var x := mi(r, preload("res://skripty/polia.gd").z_poli(arr), papier_mat(obrazok, drs), p, Vector3(0, 0, nakrivo))
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return x


## Zlúči nepomenované siete s rovnakým materiálom pod každým uzlom do jednej – predmet z dvadsiatich dielov sa potom
## kreslí na pár ťahov. Pohyblivé časti (vlastný uzol) a pomenované diely ostávajú samostatné.
static func zluc(uzol: Node) -> void:
	var skup := {}
	for c in uzol.get_children():
		if c is MeshInstance3D:
			var x: MeshInstance3D = c
			if x.mesh == null or x.material_override == null or x.skin != null or not x.visible or x.get_child_count() > 0 or x.transparency > 0.0:
				continue
			if not str(x.name).trim_prefix("@").begins_with("MeshInstance3D") or not x.get_meta_list().is_empty() or x.get_script() != null:
				continue
			if x.mesh.get_surface_count() != 1 or x.visibility_range_end > 0.0:
				continue
			if x.mesh is ArrayMesh and ((x.mesh as ArrayMesh).surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES or not ((x.mesh as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_INDEX)):
				continue
			var druh: int = (x.mesh as ArrayMesh).surface_get_format(0) & (Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2 | Mesh.ARRAY_FORMAT_BONES) if x.mesh is ArrayMesh else -1
			var k := "%d|%d|%d|%d|%d" % [x.material_override.get_instance_id(), x.cast_shadow, x.layers, x.gi_mode, druh]
			if not skup.has(k):
				skup[k] = []
			skup[k].append(x)
		elif c is Node3D and c.get_class() == "Node3D" and c.get_script() == null:
			zluc(c)
	for k in skup:
		var z: Array = skup[k]
		if z.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x in z:
			st.append_from(preload("res://skripty/polia.gd").ako_siet(x.mesh), 0, x.transform)
		var novy := MeshInstance3D.new()
		novy.mesh = preload("res://skripty/polia.gd").hotovo(st)
		novy.material_override = z[0].material_override
		novy.cast_shadow = z[0].cast_shadow
		novy.layers = z[0].layers
		novy.gi_mode = z[0].gi_mode
		for x in z:
			uzol.remove_child(x)
			x.free()
		uzol.add_child(novy)


static func mi(r: Node3D, mesh: Mesh, m: Material, p: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var x := MeshInstance3D.new()
	x.mesh = mesh
	x.material_override = m
	x.position = p
	x.rotation = rot
	r.add_child(x)
	return x


static func rb(r: Node3D, w: float, h: float, d: float, rad: float, m: Material, p: Vector3) -> MeshInstance3D:
	return mi(r, rb_mesh(w, h, d, rad), m, p)


static func lathe(r: Node3D, body: Array, m: Material, p: Vector3, rot := Vector3.ZERO, seg := 28) -> MeshInstance3D:
	return mi(r, lathe_mesh(body, seg), m, p, rot)


static func bx(r: Node3D, s: Vector3, m: Material, p: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	return mi(r, b, m, p)


static func cy(r: Node3D, r1: float, r2: float, h: float, m: Material, p: Vector3, rot := Vector3.ZERO, seg := 20) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r1
	c.bottom_radius = r2
	c.height = h
	c.radial_segments = seg
	return mi(r, c, m, p, rot)


## Nápis, ktorý sa po zmene jazyka uprostred hry napíše nanovo (hra.zmen_jazyk). kluc = slovenský text.
static func napis_v_jazyku(r: Node3D, kluc: String, sirka: float, vyska: float, pozadie: Color, farba: Color, p: Vector3, velkost := 26) -> MeshInstance3D:
	var m := napis(r, preload("res://skripty/jazyk.gd").t(kluc), sirka, vyska, pozadie, farba, p, velkost)
	for i in range(r.get_child_count() - 1, -1, -1):
		var l := r.get_child(i)
		if l is Label3D:
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			l.set_meta("preloz", func(x: Label3D): x.text = preload("res://skripty/jazyk.gd").t(kluc))
			l.add_to_group("prelozit")
			break
	return m


static func napis(r: Node3D, text: String, sirka: float, vyska: float, pozadie: Color, farba: Color, p: Vector3, velkost := 26) -> MeshInstance3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = velkost
	l.pixel_size = vyska / velkost * 0.9
	l.modulate = farba
	l.outline_size = 0
	l.position = p + Vector3(0, 0, 0.0004)
	l.double_sided = false
	r.add_child(l)
	var q := QuadMesh.new()
	q.size = Vector2(sirka, vyska)
	var m := StandardMaterial3D.new()
	m.albedo_color = pozadie
	var x := mi(r, q, m, p)
	if pozadie.a < 0.01:
		x.visible = false
	return x


## Hladká nádoba zo sľučiek zaoblených obdĺžnikov [šírka, hĺbka, polomer rohu, výška]; posledná sa uzavrie dnom.
static func misa(r: Node3D, slucky: Array, m: Material, p: Vector3, seg := 8) -> MeshInstance3D:
	var rady := []
	for s in slucky:
		var b := PackedVector3Array()
		for roh in 4:
			var sx: float = [1, -1, -1, 1][roh]
			var sz: float = [1, 1, -1, -1][roh]
			for i in seg + 1:
				var u: float = PI / 2 * (roh + float(i) / seg)
				b.append(Vector3(sx * (s[0] / 2.0 - s[2]) + cos(u) * s[2], s[3], sz * (s[1] / 2.0 - s[2]) + sin(u) * s[2]))
		rady.append(b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n: int = rady[0].size()
	for k in rady.size() - 1:
		for i in n:
			var j := (i + 1) % n
			for v in [rady[k][i], rady[k][j], rady[k + 1][i], rady[k][j], rady[k + 1][j], rady[k + 1][i]]:
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
	var dno: PackedVector3Array = rady[-1]
	var stred := Vector3(0, dno[0].y, 0)
	for i in n:
		for v in [dno[i], dno[(i + 1) % n], stred]:
			st.set_uv(Vector2(v.x, v.z))
			st.add_vertex(v)
	st.index()
	st.generate_normals()
	return mi(r, preload("res://skripty/polia.gd").hotovo(st), m, p)


## Hlavička skrutky (v smere +Z).
static func skrutka(r: Node3D, p: Vector3, rr := 0.0045) -> void:
	cy(r, rr, rr, 0.003, kov(0xc3c9ce), p, Vector3(PI / 2, 0, 0), 10)
	bx(r, Vector3(rr * 1.5, rr * 0.35, 0.001), mat(0x333333), p + Vector3(0, 0, 0.0018))


## Mäkký tieň na zemi pod veľkou vecou (auto, lavička, postava): lampy v dedine tieň nehádžu a vec by bez neho visela.
## w × d = pôdorys veci, okraj sa rozmaže ešte kúsok za ňu.
static var _tien_zem_mat: StandardMaterial3D
static var _tiene_zem := {}

static func tien_zem(r: Node3D, w: float, d: float, p := Vector3.ZERO, sila := 1.0) -> MeshInstance3D:
	if _tien_zem_mat == null:
		var im := Image.create(64, 64, true, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var q := Vector2(absf(x - 31.5), absf(y - 31.5)) / 32.0
				var e := Vector2(maxf(q.x - 0.56, 0.0), maxf(q.y - 0.56, 0.0)).length() / 0.42
				im.set_pixel(x, y, Color(0, 0, 0, 0.84 * (1.0 - smoothstep(0.0, 1.0, e))))
		im.generate_mipmaps()
		_tien_zem_mat = StandardMaterial3D.new()
		_tien_zem_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tien_zem_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tien_zem_mat.albedo_texture = ImageTexture.create_from_image(im)
		_tien_zem_mat.disable_receive_shadows = true
		_tien_zem_mat.disable_fog = true      # hmla by tmavý tieň zosvetlila
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d) * 1.42
	var mi := MeshInstance3D.new()
	mi.name = "TienZem"
	mi.mesh = pm
	mi.material_override = _tien_zem_mat
	if sila < 1.0:
		# slabší tieň má vlastný materiál (priehľadnosť uzla staršia grafika nepozná)
		if not _tiene_zem.has(sila):
			var m2: StandardMaterial3D = _tien_zem_mat.duplicate()
			m2.albedo_color = Color(1, 1, 1, sila)
			_tiene_zem[sila] = m2
		mi.material_override = _tiene_zem[sila]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)
	mi.position = p + Vector3(0, 0.012, 0)
	return mi
