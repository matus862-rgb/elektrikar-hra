extends Node3D
## Zvonica kostola (vedľajšia úloha „Zvon na veži“): dubová zvonová stolica, bronzový zvon s hnacím kolesom,
## vežový hodinový stroj, presvetlený ciferník videný zvnútra a otvory s drevenými žalúziami.
## Zvon sa rozkýva, len keď beží jeho motor (zvon(true)); srdce udiera, keď dobehne k okraju zvona.

const Z := preload("res://skripty/zdroje.gd")
const TV := preload("res://skripty/tvary.gd")
const PR := preload("res://skripty/pristroje.gd")

const OSKA := Vector3(2.65, 2.2, -1.35)       # os, okolo ktorej sa zvon kýve (ide pozdĺž X)
const KOLESO_X := -1.2                      # hnacie koleso voči stredu zvona
const KOLESO_R := 0.42
const REMENICA := Vector3(1.45, 1.15, -2.75)   # retiazkové koliesko na motore (motor visí na zadnej stene)
const HODINY := Vector3(-2.35, 1.62, -3.0)  # stred ciferníka na zadnej stene
const CIF_R := 0.82
const OTVOR := Vector2(0.95, 1.5)           # otvor so žalúziami
const VYCHYL := 0.62                        # najväčšie vychýlenie zvona (rad)
const UDER := 0.5                           # pri tomto vychýlení srdce dobehne k vencu
const OMEGA := 2.7

var m                       # miestnosť
var _zvon: Node3D
var _srdce: Node3D
var _lano: Node3D
var _retaz: Node3D
var _remenica: Node3D
var _kyvadlo: Node3D
var _kolesa: Array = []
var _rucky: Array = []
var _sklo: StandardMaterial3D
var _prach: CPUParticles3D
var _hukot: AudioStreamPlayer3D
var _bezi := false
var _svieti := false
var _a := 0.0               # okamžitý rozkyv 0–1
var _faza := 0.0
var _cas := 0.0
var _bol_uder := false
var _retaz_u := 0.0
var udery := 0              # koľkokrát zvon udrel (skúšky)
var _mt := {}


func postav(miestnost) -> void:
	m = miestnost
	name = "Zvonica"
	m.add_child(self)
	_stolica()
	_kyvny_zvon()
	_retaz_od_motora()
	_cifernik()
	_hodinovy_stroj()
	_drobnosti()
	for c in get_children():
		if c is Node3D and c.get_script() == null:
			TV.zluc(c)
	TV.zluc(self)
	_ruky_hodin()


# --- materiály -----------------------------------------------------------------------------------

func _dub(tmavost := 1.0) -> Material:
	var nt := {"dlazdica": 2.0, "mierka_uv": Vector2(1, 4), "prekryv": 0.0}
	return Z.povrch_izby("tram_dub", 3, Color(0.95, 0.88, 0.8) * tmavost, nt)


func _zelezo() -> StandardMaterial3D:
	return TV.kov(0x2f2c2a, 0.62)


## Zvonovina: hnedozlatý bronz s jemnou zrnitosťou; na nápise ešte reliéf písmen.
func _bronz(relief := false) -> StandardMaterial3D:
	var k := "bronz%s" % relief
	if _mt.has(k):
		return _mt[k]
	var x := StandardMaterial3D.new()
	x.albedo_color = Color(0.5, 0.37, 0.2)
	x.metallic = 0.82
	x.roughness = 0.42
	if relief:
		x.albedo_color = Color(0.56, 0.42, 0.23)
		x.albedo_texture = preload("res://textury/zvon_relief.png")
		x.normal_enabled = true
		x.normal_texture = preload("res://textury/zvon_relief_nor.png")
		x.normal_scale = 1.2
	elif Z.ma_sadu("metal_009"):
		x.normal_enabled = true
		x.normal_texture = Z.textura("materialy/metal_009_nor.jpg", false)
		x.normal_scale = 0.35
		x.roughness_texture = Z.textura("materialy/metal_009_arm.jpg", false)
		x.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		x.roughness = 0.75
		x.uv1_triplanar = true
		x.uv1_scale = Vector3.ONE * 1.6
	_mt[k] = x
	return x


# --- pomocné tvary ---------------------------------------------------------------------------------

func _uzol(p: Vector3, rodic: Node3D = null) -> Node3D:
	var g := Node3D.new()
	(rodic if rodic else self).add_child(g)
	g.position = p
	return g


## Trám medzi dvoma bodmi (šírka w v smere X, výška h kolmo naň).
func _tram(g: Node3D, a: Vector3, b: Vector3, w: float, h: float, mt: Material) -> MeshInstance3D:
	var dl := a.distance_to(b)
	var x := TV.mi(g, TV.rb_mesh(w, h, dl, 0.014), mt, (a + b) * 0.5)
	var z := (b - a).normalized()
	var os_x := Vector3.RIGHT if absf(z.x) < 0.9 else Vector3.FORWARD
	var y := z.cross(os_x).normalized()
	x.basis = Basis(y.cross(z).normalized(), y, z)
	return x


func _tyc(g: Node3D, a: Vector3, b: Vector3, r: float, mt: Material, seg := 12) -> MeshInstance3D:
	var c := TV.cy(g, r, r, a.distance_to(b), mt, (a + b) * 0.5, Vector3.ZERO, seg)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	c.basis = Basis(x, y, x.cross(y))
	return c


func _matica(g: Node3D, p: Vector3, rot: Vector3, r := 0.02) -> void:
	TV.cy(g, r, r, r * 0.9, _zelezo(), p, rot, 6)


## Ozubené koleso s osou v smere Z: veniec so zubami, náboj a lúče.
func _ozubene(rodic: Node3D, p: Vector3, r: float, zubov: int, hr: float, mt: Material) -> Node3D:
	var n := _uzol(p, rodic)
	TV.lathe(n, [[r * 0.8, -hr / 2], [r * 0.95, -hr / 2], [r * 0.95, hr / 2], [r * 0.8, hr / 2], [r * 0.8, -hr / 2]], mt, Vector3.ZERO, Vector3(PI / 2, 0, 0), 36)
	TV.cy(n, r * 0.17, r * 0.17, hr * 1.5, mt, Vector3.ZERO, Vector3(PI / 2, 0, 0), 18)
	for i in zubov:
		var u := TAU * i / zubov
		var z := TV.bx(n, Vector3(TAU * r / zubov * 0.5, r * 0.1, hr), mt, Vector3(sin(u) * r, cos(u) * r, 0))
		z.rotation.z = -u
	for i in 5:
		var u := TAU * i / 5.0
		var l := TV.bx(n, Vector3(r * 0.09, r * 0.72, hr * 0.7), mt, Vector3(sin(u) * r * 0.48, cos(u) * r * 0.48, 0))
		l.rotation.z = -u
	return n


# --- zvonová stolica a zvon ------------------------------------------------------------------------

func _stolica() -> void:
	var g := _uzol(Vector3(OSKA.x, 0, OSKA.z))
	var dub := _dub()
	var tm := _dub(0.8)
	var ko := _zelezo()
	for s: float in [-1.0, 1.0]:
		var x: float = s * 0.9
		_tram(g, Vector3(x, 0.09, -1.02), Vector3(x, 0.09, 1.02), 0.2, 0.18, tm)          # prah
		_tram(g, Vector3(x, 0.17, -0.8), Vector3(x, 2.02, -0.16), 0.16, 0.17, dub)        # šikmé nohy
		_tram(g, Vector3(x, 0.17, 0.8), Vector3(x, 2.02, 0.16), 0.16, 0.17, dub)
		_tram(g, Vector3(x, 0.95, -0.6), Vector3(x, 0.95, 0.6), 0.13, 0.15, tm)           # rozpera
		_tram(g, Vector3(x, 2.08, -0.32), Vector3(x, 2.08, 0.32), 0.19, 0.16, dub)        # sedlo ložiska
		for z in [-0.52, 0.52]:
			_matica(g, Vector3(x + s * 0.085, 0.95, z), Vector3(0, 0, PI / 2), 0.022)
			_matica(g, Vector3(x - s * 0.085, 0.95, z), Vector3(0, 0, PI / 2), 0.022)
		# železné pásy na pätách nôh
		for z in [-0.72, 0.72]:
			var p := TV.bx(g, Vector3(0.17, 0.05, 0.2), ko, Vector3(x, 0.36, z * 1.0))
			p.rotation.x = 0.33 * signf(z)
		# liatinové ložisko s vekom a maznicou
		TV.rb(g, 0.13, 0.05, 0.3, 0.012, ko, Vector3(x, 2.17, 0))
		TV.cy(g, 0.075, 0.075, 0.12, ko, Vector3(x, 2.2, 0), Vector3(0, 0, PI / 2), 24)
		TV.cy(g, 0.016, 0.022, 0.05, TV.kov(0xb08d45, 0.35), Vector3(x, 2.29, 0), Vector3.ZERO, 12)
		for z in [-0.115, 0.115]:
			_matica(g, Vector3(x, 2.21, z), Vector3.ZERO, 0.018)
	for z in [-0.88, 0.88]:
		_tram(g, Vector3(-1.02, 0.25, z), Vector3(1.02, 0.25, z), 0.14, 0.14, tm)         # priečne prahy
	m.pevne.append(AABB(Vector3(OSKA.x - 1.24, 0, OSKA.z - 1.05), Vector3(2.36, 2.4, 2.1)))


func _kyvny_zvon() -> void:
	_zvon = _uzol(OSKA)
	_zvon.name = "Zvon"
	var dub := _dub(0.9)
	var ko := _zelezo()
	var br := _bronz()
	# hlavica (dubový trám) s čapmi a železnými strmeňmi
	TV.rb(_zvon, 1.36, 0.28, 0.24, 0.03, dub, Vector3(0, 0.02, 0))
	_tyc(_zvon, Vector3(-1.28, 0, 0), Vector3(-0.6, 0, 0), 0.032, ko, 16)
	_tyc(_zvon, Vector3(0.6, 0, 0), Vector3(1.0, 0, 0), 0.032, ko, 16)
	for x in [-0.58, -0.17, 0.17, 0.58]:
		TV.bx(_zvon, Vector3(0.05, 0.296, 0.256), ko, Vector3(x, 0.02, 0))
		for z in [-0.09, 0.09]:
			_matica(_zvon, Vector3(x, 0.178, z), Vector3.ZERO, 0.02)
	# koruna zvona: šesť uší
	for i in 6:
		var u := TAU * i / 6.0
		var o := Vector3(cos(u), 0, sin(u))
		PR.drot(_zvon, [Vector3(0, -0.2, 0) + o * 0.13, Vector3(0, -0.14, 0) + o * 0.135, Vector3(0, -0.115, 0) + o * 0.09, Vector3(0, -0.12, 0) + o * 0.02], 0.024, br, 10)
	# plášť zvona zvnútra von (poradie bodov určuje, ktorá strana je vidno)
	var t := -0.19
	var obrys := [[0.0, -0.035], [0.235, -0.05], [0.268, -0.12], [0.282, -0.25], [0.31, -0.45], [0.365, -0.64], [0.45, -0.82], [0.505, -0.905], [0.53, -0.92],
			[0.556, -0.915], [0.56, -0.895], [0.545, -0.865], [0.527, -0.838], [0.53, -0.83], [0.521, -0.818], [0.482, -0.76], [0.425, -0.665], [0.4205, -0.65], [0.416, -0.65], [0.375, -0.54], [0.342, -0.41], [0.322, -0.3],
			[0.325, -0.295], [0.32, -0.288], [0.306, -0.115], [0.309, -0.108], [0.303, -0.1], [0.288, -0.055], [0.25, -0.02], [0.17, -0.002], [0.0, 0.0]]
	TV.lathe(_zvon, obrys, br, Vector3(0, t, 0), Vector3.ZERO, 64)
	_pas_s_napisom(t)
	# hnacie koleso: liatinový veniec so žliabkom na reťaz, drevené lúče
	var kx := KOLESO_X
	TV.lathe(_zvon, [[KOLESO_R - 0.045, -0.02], [KOLESO_R + 0.012, -0.022], [KOLESO_R + 0.012, -0.012], [KOLESO_R - 0.012, -0.006], [KOLESO_R - 0.012, 0.006], [KOLESO_R + 0.012, 0.012], [KOLESO_R + 0.012, 0.022], [KOLESO_R - 0.045, 0.02], [KOLESO_R - 0.045, -0.02]], ko, Vector3(kx, 0, 0), Vector3(0, 0, PI / 2), 48)
	TV.cy(_zvon, 0.075, 0.075, 0.07, ko, Vector3(kx, 0, 0), Vector3(0, 0, PI / 2), 24)
	for i in 6:
		var u := TAU * i / 6.0 + 0.26
		var l := TV.rb(_zvon, 0.028, KOLESO_R - 0.1, 0.05, 0.006, dub, Vector3(kx, cos(u) * 0.225, sin(u) * 0.225))
		l.rotation.x = u
	TV.zluc(_zvon)
	# srdce visí na čape pod korunou
	_srdce = _uzol(Vector3(0, t - 0.09, 0), _zvon)
	_tyc(_srdce, Vector3(0, 0, 0), Vector3(0, -0.66, 0), 0.02, ko, 12)
	TV.lathe(_srdce, [[0.0, -0.86], [0.02, -0.86], [0.026, -0.78], [0.05, -0.75], [0.074, -0.7], [0.07, -0.645], [0.034, -0.59], [0.02, -0.54], [0.0, -0.54]], ko, Vector3.ZERO, Vector3.ZERO, 24)
	TV.zluc(_srdce)
	# lano na ručné zvonenie visí z kolesa
	_lano = _uzol(OSKA + Vector3(kx, 0, KOLESO_R + 0.014))
	var kon := Z.material_sady("rope_001", Vector2(1, 14), Color(0.8, 0.7, 0.55)) if Z.ma_sadu("rope_001") else TV.mat(0xa58d63, 0.9)
	TV.cy(_lano, 0.013, 0.013, 1.5, kon, Vector3(0, -0.75, 0), Vector3.ZERO, 10)
	TV.lathe(_lano, [[0.0, -1.62], [0.022, -1.62], [0.03, -1.57], [0.028, -1.52], [0.016, -1.49], [0.0, -1.49]], kon, Vector3.ZERO, Vector3.ZERO, 14)
	TV.zluc(_lano)


## Pás s reliéfnym nápisom okolo ramena zvona.
func _pas_s_napisom(t: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72
	for i in n:
		var q := []
		for e in [[0.0, i], [1.0, i], [1.0, i + 1], [0.0, i + 1]]:
			var u: float = TAU * float(e[1]) / n
			var r: float = lerpf(0.3085, 0.3215, float(e[0]))
			q.append([Vector3(sin(u) * r, t + lerpf(-0.118, -0.285, float(e[0])), cos(u) * r), Vector3(sin(u), 0.08, cos(u)).normalized(), Vector2(float(e[1]) / n, float(e[0]))])
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_normal(q[k][1])
			st.set_uv(q[k][2])
			st.add_vertex(q[k][0])
	st.index()
	st.generate_tangents()
	TV.mi(_zvon, preload("res://skripty/polia.gd").hotovo(st), _bronz(true), Vector3.ZERO).name = "Napis"


## Retiazka od motora ku kolesu – vidno ju, až keď je motor na stene.
func _retaz_od_motora() -> void:
	_retaz = _uzol(Vector3.ZERO)
	_retaz.name = "Retaz"
	var ko := TV.kov(0x4a4643, 0.5)
	var c1 := OSKA + Vector3(KOLESO_X, 0, 0)
	var d := Vector2(REMENICA.z - c1.z, REMENICA.y - c1.y)
	var smer := d.normalized()
	var kolmo := Vector2(-smer.y, smer.x)
	for s: float in [-1.0, 1.0]:
		var a := Vector2(c1.z, c1.y) + kolmo * s * KOLESO_R
		var b := Vector2(REMENICA.z, REMENICA.y) + kolmo * s * 0.055
		var n := int(a.distance_to(b) / 0.034)
		var u := atan2(b.y - a.y, b.x - a.x)
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			var c := TV.bx(_retaz, Vector3(0.014 if i % 2 else 0.007, 0.012, 0.036), ko, Vector3(c1.x, p.y, p.x))
			c.rotation.x = -u
	_retaz.visible = false


# --- hodiny ------------------------------------------------------------------------------------------

func _cifernik() -> void:
	var g := _uzol(HODINY)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 64
	for i in n:
		for u in [-1.0, float(i + 1), float(i)]:
			var v := Vector2.ZERO if u < 0.0 else Vector2(cos(TAU * u / n), sin(TAU * u / n))
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2(0.5 + v.x * 0.5, 0.5 - v.y * 0.5))
			st.add_vertex(Vector3(v.x * CIF_R, v.y * CIF_R, 0))
	st.index()
	st.generate_tangents()
	_sklo = StandardMaterial3D.new()
	_sklo.albedo_texture = preload("res://textury/cifernik_zozadu.png")
	_sklo.roughness = 0.35
	_sklo.emission_enabled = true
	_sklo.emission_texture = _sklo.albedo_texture
	_sklo.emission = Color(0.0, 0.0, 0.0)
	_sklo.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	var c := TV.mi(g, preload("res://skripty/polia.gd").hotovo(st), _sklo, Vector3(0, 0, 0.012))
	c.name = "Sklo"
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cifernik_svieti(false)
	var ko := _zelezo()
	var kam := Z.material_sady("rustic_stone_wall_02", Vector2(3, 0.4), Color(0.8, 0.77, 0.72)) if Z.ma_sadu("rustic_stone_wall_02") else TV.mat(0xb8b0a2, 0.9)
	# kamenný prstenec, liatinový rám a tenké rebrá skla
	TV.lathe(g, [[CIF_R - 0.01, 0.0], [CIF_R + 0.14, 0.0], [CIF_R + 0.13, 0.05], [CIF_R + 0.02, 0.06], [CIF_R - 0.01, 0.0]], kam, Vector3.ZERO, Vector3(PI / 2, 0, 0), 64)
	TV.lathe(g, [[CIF_R - 0.045, 0.012], [CIF_R + 0.022, 0.012], [CIF_R + 0.022, 0.066], [CIF_R - 0.02, 0.066], [CIF_R - 0.045, 0.04], [CIF_R - 0.045, 0.012]], ko, Vector3.ZERO, Vector3(PI / 2, 0, 0), 64)
	for i in 4:
		var r := TV.bx(g, Vector3(0.016, CIF_R * 2.0 - 0.06, 0.018), ko, Vector3(0, 0, 0.026))
		r.rotation.z = i * PI / 4
	# prevod v strede: skrinka s kužeľovými kolesami a hriadeľ dolu k hodinovému stroju
	TV.rb(g, 0.13, 0.13, 0.1, 0.02, TV.kov(0x3c5246, 0.5), Vector3(0, 0, 0.1))
	TV.cy(g, 0.03, 0.03, 0.05, TV.kov(0xb08d45, 0.35), Vector3(0, 0, 0.17), Vector3(PI / 2, 0, 0), 20)
	_tyc(g, Vector3(0, -0.06, 0.1), Vector3(0, -0.98, 0.1), 0.012, TV.kov(0x8d9298, 0.35))
	TV.cy(g, 0.022, 0.022, 0.06, TV.kov(0xb08d45, 0.35), Vector3(0, -0.5, 0.1), Vector3.ZERO, 16)
	m.vrstvy.append(["back", HODINY.x - CIF_R, HODINY.x + CIF_R, HODINY.y - CIF_R, HODINY.y + CIF_R, 0.0])


## Tiene ručičiek za sklom: zvnútra idú opačne ako zvonku a ukazujú skutočný čas.
func _ruky_hodin() -> void:
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.05, 0.05, 0.055, 0.86)
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.roughness = 0.8
	for q in [[0.5, 0.055], [0.72, 0.036]]:
		var r := _uzol(HODINY + Vector3(0, 0, 0.0145 + 0.0008 * _rucky.size()))
		var w: float = q[1]
		var dl: float = q[0]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var b := [Vector2(-w * 0.45, -0.17), Vector2(w * 0.45, -0.17), Vector2(w * 0.4, dl * 0.72), Vector2(w * 0.95, dl * 0.74), Vector2(0, dl), Vector2(-w * 0.95, dl * 0.74), Vector2(-w * 0.4, dl * 0.72)]
		for i in range(1, b.size() - 1):
			for v in [b[0], b[i + 1], b[i]]:
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(Vector3(v.x, v.y, 0))
		var x := TV.mi(r, preload("res://skripty/polia.gd").hotovo(st), tm, Vector3.ZERO)
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x.name = "Rucicka"
		_rucky.append(r)
	_nastav_cas()


func _nastav_cas() -> void:
	var t := Time.get_time_dict_from_system()
	var mi := float(t["minute"]) + float(t["second"]) / 60.0
	var h := float(int(t["hour"]) % 12) + mi / 60.0
	_rucky[0].rotation.z = h / 12.0 * TAU
	_rucky[1].rotation.z = mi / 60.0 * TAU


## Sklo ciferníka: potme cezeň presvitá len noc, pri rozsvietenej lampe žiari celé.
func cifernik_svieti(ano: bool) -> void:
	if ano == _svieti and ano:
		return
	_svieti = ano
	var ciel := Color(0.2, 0.17, 0.12) if ano else Color(0.028, 0.036, 0.055)
	if is_inside_tree() and ano:
		create_tween().tween_property(_sklo, "emission", ciel, 0.5)
	else:
		_sklo.emission = ciel


func _hodinovy_stroj() -> void:
	var g := _uzol(Vector3(HODINY.x, 0, -2.63))
	var zel := PR.lak(0x2f5a45, 0.45, 0.1, 0.4)
	var mos := TV.kov(0xc19a4a, 0.28)
	var ko := _zelezo()
	# dubový podstavec a liatinový rám
	TV.rb(g, 0.98, 0.1, 0.56, 0.015, _dub(0.8), Vector3(0, 0.05, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			TV.lathe(g, [[0.0, 0.0], [0.034, 0.0], [0.034, 0.02], [0.018, 0.05], [0.015, 0.3], [0.02, 0.33], [0.015, 0.36], [0.015, 0.58], [0.024, 0.6], [0.0, 0.62]], zel, Vector3(sx * 0.42, 0.1, sz * 0.2), Vector3.ZERO, 16)
	for y in [0.18, 0.64]:
		for sz in [-1.0, 1.0]:
			TV.rb(g, 0.9, 0.035, 0.022, 0.005, zel, Vector3(0, y, sz * 0.2))
		for sx in [-1.0, 1.0]:
			TV.rb(g, 0.022, 0.035, 0.42, 0.005, zel, Vector3(sx * 0.42, y, 0))
	# ozubené kolesá na hriadeľoch
	for q in [[-0.17, 0.42, 0.185, 44, 0.05], [0.115, 0.45, 0.1, 26, 0.05], [0.27, 0.36, 0.08, 20, 0.09], [-0.17, 0.42, 0.07, 18, -0.06]]:
		var k := _ozubene(g, Vector3(q[0], q[1], q[4]), q[2], q[3], 0.018, mos)
		TV.zluc(k)
		_kolesa.append([k, (1.0 if _kolesa.size() % 2 == 0 else -1.0) * 0.185 / float(q[2])])
		_tyc(g, Vector3(q[0], q[1], -0.2), Vector3(q[0], q[1], 0.2), 0.009, TV.kov(0x9aa0a6, 0.3))
	# bubon s lankom závažia
	TV.cy(g, 0.075, 0.075, 0.16, _dub(1.0), Vector3(-0.17, 0.42, -0.06), Vector3(PI / 2, 0, 0), 28)
	for i in 9:
		TV.lathe(g, [[0.076, -0.005], [0.081, 0.0], [0.076, 0.005]], ko, Vector3(-0.17, 0.42, -0.125 + i * 0.0162), Vector3(PI / 2, 0, 0), 28)
	# tabuľka výrobcu
	TV.rb(g, 0.2, 0.07, 0.006, 0.006, mos, Vector3(0, 0.64, 0.214))
	# kyvadlo pred strojom
	_kyvadlo = _uzol(Vector3(HODINY.x + 0.3, 0.72, -2.38))
	_tyc(_kyvadlo, Vector3.ZERO, Vector3(0, -0.46, 0), 0.006, TV.kov(0x9aa0a6, 0.3))
	TV.lathe(_kyvadlo, [[0.0, -0.014], [0.05, -0.011], [0.068, 0.0], [0.05, 0.011], [0.0, 0.014]], mos, Vector3(0, -0.5, 0), Vector3(PI / 2, 0, 0), 32)
	TV.zluc(_kyvadlo)
	m.pevne.append(AABB(Vector3(HODINY.x - 0.52, 0, -3.0), Vector3(1.04, 0.8, 0.72)))


# --- otvory so žalúziami, drobnosti -----------------------------------------------------------------------

## Otvor vo veži: výhľad na nočnú dedinu cez šikmé drevené lamely a mesačné svetlo, ktoré cez ne prúži podlahu.
static func okno(m, stena: String, a: float, y: float) -> void:
	var g: Node3D = m.na_stenu(stena, a, y)
	var q := QuadMesh.new()
	q.size = OTVOR + Vector2(0.1, 0.1)
	var vm: Material
	if m.kvalita >= 1:
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://shadery/vyhlad_okno.gdshader")
		sm.set_shader_parameter("obloha", preload("res://textury/vyhlad_obloha.png"))
		sm.set_shader_parameter("kopce", preload("res://textury/vyhlad_kopce.png"))
		sm.set_shader_parameter("dedina", preload("res://textury/vyhlad_dedina.png"))
		sm.set_shader_parameter("blizko", preload("res://textury/vyhlad_blizko.png"))
		sm.set_shader_parameter("posun", a + float({"left": 137.0, "right": 291.0}.get(stena, 0.0)))
		sm.set_shader_parameter("dazd", 0.0)
		vm = sm
	else:
		var sm2 := StandardMaterial3D.new()
		sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm2.albedo_color = Color(0.1, 0.13, 0.2)
		vm = sm2
	TV.mi(g, q, vm, Vector3(0, 0, -0.29)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var nt := {"dlazdica": 1.2, "mierka_uv": Vector2(1, 3), "prekryv": 0.0}
	var dr: Material = Z.povrch_izby("tram_dub", 3, Color(0.62, 0.54, 0.46), nt)
	for sx in [-1.0, 1.0]:
		TV.rb(g, 0.07, OTVOR.y, 0.12, 0.01, dr, Vector3(sx * (OTVOR.x / 2 - 0.035), 0, -0.14))
	for sy in [-1.0, 1.0]:
		TV.rb(g, OTVOR.x, 0.07, 0.12, 0.01, dr, Vector3(0, sy * (OTVOR.y / 2 - 0.035), -0.14))
	var n := 9
	for i in n:
		var l := TV.rb(g, OTVOR.x - 0.13, 0.014, 0.13, 0.004, dr, Vector3(0, -OTVOR.y / 2 + 0.15 + i * (OTVOR.y - 0.3) / (n - 1), -0.14))
		l.rotation.x = 0.62
	var lu := SpotLight3D.new()
	lu.light_color = Color(0.62, 0.72, 1.0)
	lu.light_energy = 4.2 * float(m.kap.get("moon", 0.35)) / 0.35
	lu.spot_range = 15.0
	lu.spot_angle = 14.0
	lu.spot_attenuation = 0.6
	lu.shadow_enabled = true
	lu.shadow_blur = 0.5
	lu.light_volumetric_fog_energy = 3.0
	g.add_child(lu)
	var zv := Vector3(0.3 if stena == "left" else -0.35, 0.62, -1.4).normalized() * 6.0
	lu.transform = Transform3D(Basis.looking_at(-zv, Vector3.UP), zv)
	m.mesiac_lucy.append(lu)


func _drobnosti() -> void:
	var ko := _zelezo()
	var kon := Z.material_sady("rope_001", Vector2(20, 1.0), Color(0.78, 0.68, 0.52)) if Z.ma_sadu("rope_001") else TV.mat(0xa58d63, 0.9)
	# stočené lano na podlahe pod kolesom
	var l := _uzol(Vector3(1.08, 0, -0.62))
	var st := []
	for i in 74:
		var u := i * 0.42
		var r := 0.2 - 0.0009 * i + 0.012 * sin(i * 0.9)
		st.append(Vector3(cos(u) * r, 0.016 + floorf(u / TAU) * 0.021, sin(u) * r))
	PR.drot(l, st, 0.0125, kon, 8)
	m.pevne.append(AABB(Vector3(0.88, 0, -0.82), Vector3(0.4, 0.1, 0.4)))
	# olejnička, kladivo a stará sviečka na prahu stolice
	var o := _uzol(Vector3(1.75, 0.18, -0.52))
	TV.lathe(o, [[0.0, 0.0], [0.045, 0.0], [0.047, 0.012], [0.04, 0.05], [0.014, 0.075], [0.008, 0.09], [0.003, 0.17], [0.0, 0.17]], TV.kov(0x9a4a2a, 0.45), Vector3.ZERO, Vector3.ZERO, 20)
	var s := _uzol(Vector3(3.55, 0.18, -0.6))
	TV.lathe(s, [[0.0, 0.0], [0.05, 0.0], [0.055, 0.012], [0.02, 0.014], [0.014, 0.02], [0.0135, 0.07], [0.0, 0.074]], TV.mat(0xe6dcc0, 0.6), Vector3.ZERO, Vector3.ZERO, 16)
	# rok a mená zvonárov vyrezané do trámu
	for q in [["1784", Vector3(1.669, 1.34, -0.98), 0.075, PI], ["J. HRUŠ 1951", Vector3(1.669, 0.96, -1.35), 0.05, PI]]:
		var t := Label3D.new()
		t.font = preload("res://pisma/BarlowCondensed-SemiBold.ttf")
		t.text = q[0]
		t.font_size = 64
		t.pixel_size = float(q[2]) / 64.0
		t.modulate = Color(0.1, 0.07, 0.045)
		t.outline_size = 0
		t.shaded = true
		t.double_sided = false
		t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		t.position = q[1]
		t.rotation.y = -PI / 2
		add_child(t)
	# prach, ktorý z trámov strasie prvý úder
	_prach = CPUParticles3D.new()
	_prach.name = "Prach"
	_prach.emitting = false
	_prach.visible = false
	_prach.one_shot = true
	_prach.amount = 90
	_prach.lifetime = 5.0
	_prach.explosiveness = 0.75
	_prach.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_prach.emission_box_extents = Vector3(2.6, 0.02, 1.8)
	_prach.position = Vector3(1.2, 2.72, -0.8)
	_prach.gravity = Vector3(0, -0.35, 0)
	_prach.initial_velocity_max = 0.12
	_prach.direction = Vector3.DOWN
	_prach.damping_min = 0.1
	_prach.damping_max = 0.3
	_prach.scale_amount_min = 0.4
	_prach.scale_amount_max = 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.02, 0.02)
	var pm := StandardMaterial3D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.width = 32
	gt.height = 32
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	pm.albedo_texture = gt
	pm.albedo_color = Color(0.7, 0.62, 0.5, 0.32)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.roughness = 1.0
	qm.material = pm
	_prach.mesh = qm
	_prach.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_prach)


# --- pohyb ---------------------------------------------------------------------------------------------------

## Motor na stene: retiazka sa napne medzi ním a kolesom. d = namontovaný pohon.
func motor(d) -> void:
	_retaz.visible = is_instance_valid(d)
	_remenica = d.find_child("Remenica", true, false) if is_instance_valid(d) else null


## Rozkýva zvon, alebo ho nechá dokývať.
func zvon(ano: bool) -> void:
	if ano == _bezi:
		return
	_bezi = ano
	if ano:
		if _a < 0.02:
			_faza = 0.0
		if _hukot == null:
			_hukot = AudioStreamPlayer3D.new()
			_hukot.stream = load("res://zvuky/bzucanie.wav")
			_hukot.pitch_scale = 0.62
			_hukot.volume_db = -9.0
			add_child(_hukot)
			_hukot.position = REMENICA
			_hukot.finished.connect(func():
				if _bezi:
					_hukot.play())
		_hukot.play()
	elif _hukot:
		_hukot.stop()


func kyve_sa() -> bool:
	return _a > 0.02


func _process(dt: float) -> void:
	_cas += dt
	if _kyvadlo:
		_kyvadlo.rotation.z = sin(_cas * 3.4) * 0.12
		# krokové koleso: posunie sa pri každom kyve
		var kr := floorf(_cas * 3.4 / PI) + smoothstep(0.0, 0.18, fposmod(_cas * 3.4 / PI, 1.0))
		for q in _kolesa:
			(q[0] as Node3D).rotation.z = kr * 0.024 * float(q[1])
	if not _rucky.is_empty() and int(_cas) != int(_cas - dt):
		_nastav_cas()
	_a = move_toward(_a, 1.0 if _bezi else 0.0, dt * (0.24 if _bezi else 0.13))
	if _a <= 0.0 and _zvon.rotation.x == 0.0:
		return
	_faza += dt * OMEGA
	var u := sin(_faza) * VYCHYL * smoothstep(0.0, 1.0, _a)
	_zvon.rotation.x = u
	# srdce visí zvislo, kým ho nezastaví veniec zvona
	_srdce.rotation.x = clampf(-u * 1.12, -UDER, UDER)
	_lano.position.y = OSKA.y - u * KOLESO_R
	if _remenica:
		_remenica.rotation.x = u * KOLESO_R / 0.055
	var teraz := absf(u) >= UDER * 0.96
	if teraz and not _bol_uder:
		_udri()
	_bol_uder = teraz


func _udri() -> void:
	udery += 1
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://zvuky/zvon.wav")
	p.pitch_scale = 1.0 if udery % 2 else 0.996
	p.volume_db = 1.0
	p.unit_size = 14.0
	p.max_distance = 60.0
	add_child(p)
	p.position = OSKA + Vector3(0, -0.7, 0)
	p.play()
	p.finished.connect(p.queue_free)
	if udery == 1 and _prach:
		_prach.visible = true
		_prach.restart()
		_prach.emitting = true
