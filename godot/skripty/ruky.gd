extends Node3D
## Ruky v pracovných rukaviciach a predmet v ruke – prenesené z pôvodnej hry
## (rukáv s reflexným pásom, manžeta, rukavica s gumenou dlaňou, článkované prsty).

const Z := preload("res://skripty/zdroje.gd")
## Farba rukávov podľa zvolených montérok (nastaví hráč pred vytvorením rúk).
static var farba_bundy := 0x2e5aa8
## Vzhľad hráča (pohlavie, pleť, odev, farby) – podľa neho sa vyberú realistické ruky.
static var vzhlad := {}
const MHP := preload("res://skripty/mh_postava.gd")
## Kde má byť zápästie realistickej ruky v priestore ramena (tam, kde mala manžetu rukavica).
const MH_ZAPASTIE := Vector3(0, 0.0, -0.255)
const P := preload("res://skripty/predmety.gd")
const TV := preload("res://skripty/tvary.gd")
const SHADER := preload("res://shadery/ruky.gdshader")
const SHADER_POTLAC := preload("res://shadery/ruky_potlac.gdshader")
const VRSTVA := 1 << 12   # ruky a vec v nich: čelovka na ne svieti vlastným lúčom bez tieňov (hrac.gd)

var prava: Node3D
var lava: Node3D
var slot: Node3D
var lslot: Node3D
var _kab = null  # [telo, hrot, mesh]
var _lstisk := 0.0
var drzane = "-"
var hrac
var _cas := 0.0
var _stisk := 0.0
var _cielovy_stisk := 0.0
static var _mats := {}


static func smat(c: int, sada := "", mierka := 1.0, drs := 0.8, sila := 1.0, ziara := Color.BLACK) -> ShaderMaterial:
	var k := "%d|%s|%s|%s|%s|%s" % [c, sada, mierka, drs, sila, ziara]
	if _mats.has(k):
		return _mats[k]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("farba", Z.farba(c))
	m.set_shader_parameter("drsnost", drs)
	m.set_shader_parameter("mierka", Vector2(mierka, mierka))
	m.set_shader_parameter("ziara", Vector3(ziara.r, ziara.g, ziara.b))
	if sada != "" and Z.ma_sadu(sada):
		m.set_shader_parameter("normala", Z.textura("materialy/%s_nor.jpg" % sada, false))
		m.set_shader_parameter("ma_normalu", true)
		m.set_shader_parameter("sila_normaly", sila)
	_mats[k] = m
	return m


## Prevedie bežné materiály predmetu na materiál pre ruky (aby neprechádzal stenou).
static func prevod(n: Node) -> void:
	var hotove := {}
	na_vrstvu(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm = mi.material_override
		if sm is StandardMaterial3D:
			if sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and sm.albedo_color.a < 0.3:
				mi.visible = false   # číre sklo: v ruke ho netreba, zakrylo by to, čo je za ním
				continue
			mi.material_override = _prevod_mat(sm)
		elif mi.material_override == null and mi.mesh:
			# modely z balíka majú materiály na plochách siete – aj tie kresliť pred scénou
			for i in mi.mesh.get_surface_count():
				var mt: Material = mi.get_surface_override_material(i)
				if mt == null:
					mt = mi.mesh.surface_get_material(i)
				if mt is BaseMaterial3D and (mt as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					if not hotove.has(mt):
						hotove[mt] = _prevod_mat(mt)
					mi.set_surface_override_material(i, hotove[mt])
	for l in n.find_children("*", "Label3D", true, false):
		l.no_depth_test = true
		l.render_priority = 10


## Dá všetko pod uzlom na vrstvu rúk.
static func na_vrstvu(n: Node) -> void:
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		TV.daj_vrstvu(g, VRSTVA)


static func _prevod_mat(sm: BaseMaterial3D) -> ShaderMaterial:
	if true:
		if true:
			var m := ShaderMaterial.new()
			m.shader = SHADER_POTLAC if sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else SHADER
			m.set_shader_parameter("farba", sm.albedo_color)
			m.set_shader_parameter("drsnost", sm.roughness)
			m.set_shader_parameter("kovovost", minf(sm.metallic, 0.45))   # bez odrazov okolia by plný kov vyšiel čierny
			if sm.albedo_texture:
				m.set_shader_parameter("textura", sm.albedo_texture)
				m.set_shader_parameter("ma_texturu", true)
				m.set_shader_parameter("mierka", Vector2(sm.uv1_scale.x, sm.uv1_scale.y))
				m.set_shader_parameter("posun", Vector2(sm.uv1_offset.x, sm.uv1_offset.y))
			if sm.normal_enabled and sm.normal_texture:
				m.set_shader_parameter("normala", sm.normal_texture)
				m.set_shader_parameter("ma_normalu", true)
				m.set_shader_parameter("sila_normaly", sm.normal_scale)
			if sm.emission_enabled:
				m.set_shader_parameter("ziara", Vector3(sm.emission.r, sm.emission.g, sm.emission.b) * sm.emission_energy_multiplier)
			return m
	return null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--snimka") or a.begins_with("--kapitola") or a.begins_with("--film") or a.begins_with("--mp"):
			necinnost = false
	prava = _ruka(1)
	lava = _ruka(-1)
	slot = Node3D.new()
	slot.position = Vector3(0, 0.04, -0.33)
	prava.add_child(slot)
	lslot = Node3D.new()
	lslot.position = Vector3(0, 0, -0.34)
	lava.add_child(lslot)
	# realistické ruky: veci sa držia v dutine dlane (uzol na kosti ruky)
	for r in [[prava, slot], [lava, lslot]]:
		if (r[0] as Node3D).has_meta("mh"):
			var sl: Node3D = r[1]
			sl.get_parent().remove_child(sl)
			sl.position = Vector3.ZERO
			(r[0].get_meta("mh")["uch"] as Node3D).add_child(sl)
	na_vrstvu(self)


func _cy(r: Node3D, r1: float, r2: float, h: float, m: Material, p: Vector3, rotx := PI / 2, seg := 18) -> MeshInstance3D:
	var x := TV.cy(r, r1, r2, h, m, p, Vector3(rotx, 0, 0), seg)
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return x


func _prst(par: Node3D, pos: Vector3, dl: float, rx: float, ry: float, r: float, m: Material) -> Node3D:
	var f := Node3D.new()
	f.position = pos
	f.rotation = Vector3(rx, ry, 0)
	par.add_child(f)
	var segs := [dl * 0.45, dl * 0.33, dl * 0.27]
	var klby: Array = []
	var cur := f
	for k in 3:
		var rr: float = r * (1 - k * 0.12)
		var j := Node3D.new()
		if k > 0:
			j.position.z = -segs[k - 1]
		cur.add_child(j)
		klby.append(j)
		_cy(j, rr, rr * 1.03, segs[k], m, Vector3(0, 0, -segs[k] / 2), PI / 2, 10)
		var gl := SphereMesh.new()
		gl.radius = rr
		gl.height = rr * 2
		gl.radial_segments = 10
		gl.rings = 6
		TV.mi(j, gl, m, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cur = j
	var sp := SphereMesh.new()
	sp.radius = r * 0.85
	sp.height = r * 1.7
	TV.mi(cur, sp, m, Vector3(0, 0, -segs[2])).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.set_meta("klby", klby)
	return f


func _ruka(s: int) -> Node3D:
	if not "--bez_mh" in OS.get_cmdline_user_args():
		var mh := _ruka_mh(s)
		if mh:
			return mh
	var a := Node3D.new()
	add_child(a)
	var bunda := smat(farba_bundy, "fabric_086", 2.2, 0.9, 1.1)
	var bunda2 := smat(farba_bundy, "", 1.0, 0.8)
	var reflex := smat(0xc9ced3, "", 1.0, 0.3, 1.0, Color(0.18, 0.18, 0.18))
	var rukavica := smat(0x232427, "fabric_086", 4.0, 0.85, 1.3)
	var dlan_m := smat(0x1b1c1e, "rubber_004", 1.5, 0.85, 1.2)
	var bodky := smat(0xf1d220, "", 1.0, 0.5)
	var manzeta := smat(0x23272c, "", 1.0, 0.7)
	var rukav := TV.lathe(a, [[0, -0.28], [0.05, -0.28], [0.056, -0.2], [0.062, -0.05], [0.068, 0.1], [0.07, 0.3], [0, 0.3]], bunda, Vector3(0, 0, 0.05), Vector3(PI / 2, 0, 0), 18)
	rukav.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.053 - k * 0.001 - 0.004
		t.outer_radius = 0.053 - k * 0.001 + 0.004
		t.rings = 20
		t.ring_segments = 6
		TV.mi(a, t, bunda2, Vector3(0, 0, -0.2 - k * 0.012), Vector3(PI / 2, 0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cy(a, 0.0605, 0.062, 0.028, reflex, Vector3(0, 0, -0.08), -PI / 2)
	_cy(a, 0.047, 0.05, 0.045, manzeta, Vector3(0, 0, -0.235), -PI / 2, 16)
	TV.rb(a, 0.084, 0.036, 0.1, 0.016, rukavica, Vector3(0, 0, -0.3)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	TV.bx(a, Vector3(0.07, 0.006, 0.05), dlan_m, Vector3(0, -0.019, -0.31)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	TV.bx(a, Vector3(0.05, 0.004, 0.03), bodky, Vector3(0, 0.019, -0.29)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var prsty: Array = []
	for k in 4:
		var dl: float = [0.05, 0.058, 0.055, 0.045][k]
		# ukazovák je vždy pri palci (ľavá ruka je zrkadlová)
		prsty.append(_prst(a, Vector3(s * (-0.03 + k * 0.02), -0.002, -0.345), dl, 0.55 + k * 0.05, s * (k - 1.5) * 0.03, 0.0098 - (0.0012 if k == 3 else 0.0), rukavica))
	var palec := _prst(a, Vector3(-s * 0.046, -0.004, -0.29), 0.05, 0.35, s * 0.9, 0.011, rukavica)
	a.set_meta("prsty", prsty)
	a.set_meta("palec", palec)
	a.set_meta("s", s)
	return a


## Realistická ruka (MakeHuman): predlaktie v rukáve bundy alebo holé (tričko), ruka
## v pracovnej rukavici. Lakeť sa vyrovná, zápästie a dlaň sa napasujú na miesto pôvodnej
## rukavice (dlaň dolu, prsty dopredu), prsty sa ohýbajú cez svoje kosti.
func _ruka_mh(s: int) -> Node3D:
	var zena := bool(vzhlad.get("zena", false))
	var rukav := 0 if int(vzhlad.get("odev", 0)) == 0 else 1
	var id := "hrac/ruky_%s_%d_%s" % ["z" if zena else "m", rukav, "p" if s == 1 else "l"]
	if not Z.existuje("modely/%s.glb" % id):
		return null
	var m := Z.model(id)
	if m == null:
		return null
	var sk: Skeleton3D = null
	for q in m.find_children("*", "Skeleton3D", true, false):
		sk = q
		break
	if sk == null:
		m.free()
		return null
	var x := "_r" if s == 1 else "_l"
	var bi := func(n: String) -> int: return sk.find_bone(n + x)
	var poz := func(n: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(n + x)).origin
	# lakeť vyrovnať: predlaktie do smeru ramena (v pokoji MakeHuman je ohnuté dopredu)
	var rame: Vector3 = poz.call("upperarm")
	var laket: Vector3 = poz.call("lowerarm")
	var zap: Vector3 = poz.call("hand")
	var R := Quaternion((zap - laket).normalized(), (laket - rame).normalized())
	sk.set_bone_pose_rotation(bi.call("lowerarm"), R)
	var po := func(p: Vector3) -> Vector3: return laket + R * (p - laket)
	# súradnice ruky v pokoji: smer prstov F, priečna os L (od malíčka k ukazováku), dlaň D
	var W0: Vector3 = zap
	var F0: Vector3 = (poz.call("middle_01") - W0).normalized()
	var L0: Vector3 = (poz.call("index_01") - poz.call("pinky_01")).normalized()
	var D0: Vector3 = (L0.cross(F0) if s == 1 else F0.cross(L0)).normalized()
	D0 = (D0 - F0 * F0.dot(D0)).normalized()
	# napasovanie: prsty → -Z, chrbát ruky → +Y, zápästie → MH_ZAPASTIE
	var F: Vector3 = R * F0
	var D: Vector3 = R * D0
	var zb := -F
	var yb := -D
	var xb := yb.cross(zb).normalized()
	var B := Basis(xb, yb, zb).transposed()
	var a := Node3D.new()
	add_child(a)
	# zápästie: predlaktie sa otáča okolo vlastnej osi (ruka palcom hore pri držaní rukoväte)
	var zp := Node3D.new()
	zp.name = "Zapastie"
	a.add_child(zp)
	zp.add_child(m)
	m.transform = Transform3D(B, MH_ZAPASTIE - B * (po.call(zap) as Vector3))
	var os_pred: Vector3 = (B * (R * (zap - laket))).normalized()
	# materiály: farby hráča, kresliť pred scénou ako ostatné ruky
	var tint := MHP.farby_hraca(vzhlad)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(mi as MeshInstance3D).extra_cull_margin = 0.5
		for i in mesh.get_surface_count():
			var st = mesh.surface_get_material(i)
			var meno: String = st.resource_name if st else ""
			var sm := ShaderMaterial.new()
			sm.shader = SHADER
			sm.set_shader_parameter("drsnost", 0.8)
			var c := Color.WHITE
			for cast in meno.split(";"):
				var kv := cast.split("=", true, 1)
				match kv[0]:
					"tex":
						sm.set_shader_parameter("textura", Z.textura(kv[1]))
						sm.set_shader_parameter("ma_texturu", true)
					"tint":
						c = tint.get(kv[1], Color.WHITE)
					"drs":
						sm.set_shader_parameter("drsnost", float(kv[1]))
			if meno.begins_with("Rukavica"):
				# tkanina rukavice: farby vo vrcholoch, jemná štruktúra cez normálovú mapu látky
				sm.set_shader_parameter("farby_vrcholov", true)
				sm.set_shader_parameter("drsnost", 0.88)
				# pletenina: šedá textúra pleteného úpletu (priemerný jas 0,8) ako jemný vzor
				if Z.existuje("materialy/knitted_fleece_diff.jpg"):
					sm.set_shader_parameter("textura", Z.textura("materialy/knitted_fleece_diff.jpg"))
					sm.set_shader_parameter("ma_texturu", true)
					sm.set_shader_parameter("mierka", Vector2(26.0, 26.0))
					c = Color(1.25, 1.25, 1.25)
			elif meno.begins_with("Rukav"):
				# rukáv: tieň v záhyboch a švy vo vrcholoch, neutrálna tkanina a jemné pokrčenie z rifľoviny
				sm.set_shader_parameter("farby_vrcholov", true)
				sm.set_shader_parameter("drsnost", 0.92)
				if Z.existuje("materialy/fabric_086_diff.jpg"):
					sm.set_shader_parameter("textura", Z.textura("materialy/fabric_086_diff.jpg", true, 1024))
					sm.set_shader_parameter("ma_texturu", true)
					# textúra má priemerný jas 0,41 (lineárne) a farba z ponuky už je násobok 1/0,85
					c = Color(c.srgb_to_linear().r * 1.75, c.srgb_to_linear().g * 1.75, c.srgb_to_linear().b * 1.75).linear_to_srgb()
				if Z.existuje("materialy/denim_fabric_nor.jpg"):
					sm.set_shader_parameter("normala", Z.textura("materialy/denim_fabric_nor.jpg", false))
					sm.set_shader_parameter("ma_normalu", true)
					sm.set_shader_parameter("sila_normaly", 0.9)
			elif meno.begins_with("koza"):
				sm.set_shader_parameter("drsnost", 0.6)
			sm.set_shader_parameter("farba", c)
			(mi as MeshInstance3D).set_surface_override_material(i, sm)
	# prsty: kosti a osi ohybu v pokoji (lokálne rotácie okolo rovnakých osí ostávajú platné)
	var prsty: Array = []
	for f in ["index", "middle", "ring", "pinky"]:
		var b1: int = bi.call(f + "_01")
		var smer: Vector3 = (poz.call(f + "_02") - poz.call(f + "_01")).normalized()
		prsty.append({"b": [b1, bi.call(f + "_02"), bi.call(f + "_03")], "os": smer.cross(D0).normalized()})
	var t1: Vector3 = poz.call("thumb_01")
	var t3: Vector3 = poz.call("thumb_03")
	var tsmer: Vector3 = (t3 - poz.call("thumb_02")).normalized()
	var opoz := signf(F0.cross(t3 - t1).dot(D0))
	var roz := signf(D0.cross(F0).dot(L0))
	# palec sa pri zovretí ohýba ponad prsty k malíčku a k dlani
	var u_pal: Vector3 = (-L0 * 0.75 + D0 * 0.65).normalized()
	# úchop: uzol na kosti dlane v dutine zovretej ruky, osi ako rameno (X vpravo, Y hore, Z dozadu)
	var ba := BoneAttachment3D.new()
	ba.bone_name = "hand" + x
	sk.add_child(ba)
	var uch := Node3D.new()
	uch.name = "Uchop"
	ba.add_child(uch)
	var B0: Basis = B * Basis(R)
	uch.basis = B0.inverse()
	var kost0: Vector3 = (poz.call("index_01") + poz.call("pinky_01")) * 0.5 - W0
	a.set_meta("mh", {"sk": sk, "prsty": prsty, "D": D0, "F": F0, "L": L0, "roz": roz, "laket": [bi.call("lowerarm"), R],
		"palec": [bi.call("thumb_01"), bi.call("thumb_02"), bi.call("thumb_03")], "pos": tsmer.cross(u_pal).normalized(), "opoz": opoz,
		"zap": zp, "os_pred": os_pred, "otoc": 0.0, "otoc_ciel": 0.0, "dev": 0.0, "dev_ciel": 0.0,
		"ruka": bi.call("hand"), "uch": uch, "kost0": kost0})
	_uchop_polomer(a, 0.012)
	a.set_meta("s", s)
	return a


## Úchopy pre realistickú ruku. Súradnice úchopu: X vpravo, Y hore, Z dozadu (ako rameno pri
## ruke dlaňou dolu), stred v dutine zovretej ruky; os úchopu ide naprieč dlaňou (ukazovák = -X).
## bod = miesto predmetu, ktoré je v päsťi; os = [os predmetu, kam mieri]; tvar = [druhá os, kam];
## otoc = natočenie predlaktia (záporné = palcom hore), dev = ohyb zápästia, r = polomer rukoväte.
const UCHOP := {
	"tester": {"bod": Vector3(0, 0.02, 0.035), "os": [Vector3(0, 0, -1), Vector3(-1, 0, -0.45)], "tvar": [Vector3(0, 1, 0), Vector3(0, 0, 1)],
		"r": 0.016, "stisk": 0.85, "otoc": -1.45, "dev": 0.0, "mierka": 1.1},
}
## Skrutkovač pri montáži: rukoväť v päsťi, hrot medzi palcom a ukazovákom dopredu.
const UCHOP_SKR := {"bod": Vector3(0, 0, -0.055), "os": [Vector3(0, 0, -1), Vector3(-1, 0, -1.0)], "tvar": [Vector3(0, 1, 0), Vector3(0, 0, 1)],
	"r": 0.0165, "otoc": -1.45, "dev": 0.3}


func _uchop_mh(t: String, o: Node3D) -> void:
	var d: Dictionary = prava.get_meta("mh")
	var u: Dictionary = UCHOP.get(t, {})
	if u.has("os"):
		# vec s rukoväťou: rukoväť naprieč dlaňou, natočenie podľa osí predmetu
		var b := _zarovnaj(u["os"][0], u["os"][1], u["tvar"][0], u["tvar"][1])
		o.basis = b * Basis().scaled(Vector3.ONE * float(u.get("mierka", 1.0)))
		o.position = -(o.basis * (u["bod"] as Vector3))
		_cielovy_stisk = u.get("stisk", 1.0)
		d["otoc_ciel"] = u.get("otoc", 0.0)
		d["dev_ciel"] = u.get("dev", 0.0)
		_uchop_polomer(prava, u.get("r", 0.012))
		_zapamataj_uchop()
		return
	# ostatné veci: nesie ich na dlani (dlaň hore, prsty mierne pokrčené okolo), alebo drží za
	# spodnú hranu ("hrana"); vec ostane natočená ako doteraz (lícom k hráčovi)
	var na_dlani: bool = not u.get("hrana", false)
	var otoc: float = u.get("otoc", -2.75 if na_dlani else -0.35)
	var hlbka := poloz_na_dlan(o, d["os_pred"], otoc, float(u.get("zasun", 0.0 if na_dlani else 0.012)), u.get("posun", Vector3.ZERO))
	var r: float = clampf(u.get("r", hlbka * 0.5), 0.008, 0.032)
	d["otoc_ciel"] = otoc
	d["dev_ciel"] = u.get("dev", 0.0)
	if na_dlani:
		_cielovy_stisk = u.get("stisk", 0.3)
		_uchop_dlan(prava)
	else:
		_cielovy_stisk = u.get("stisk", lerpf(0.98, 0.62, clampf((r - 0.008) / 0.024, 0.0, 1.0)))
		_uchop_polomer(prava, r)
	_zapamataj_uchop()


## Položí vec spodnou hranou do úchopu ruky natočenej o otoc okolo osi predlaktia; vec ostane
## natočená tak, ako bola (lícom k hráčovi). Vráti hĺbku veci.
static func poloz_na_dlan(o: Node3D, os_pred: Vector3, otoc: float, zasun := 0.0, posun := Vector3.ZERO) -> float:
	var V: Basis = o.basis
	var bb := _aabb_lok(o)
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for k in 8:
		var c: Vector3 = V * bb.get_endpoint(k)
		lo = lo.min(c)
		hi = hi.max(c)
	var bod_v := Vector3((lo.x + hi.x) * 0.5, lo.y + zasun, (lo.z + hi.z) * 0.5) + posun
	var Rr := Basis(-os_pred, otoc)
	o.basis = Rr.inverse() * V
	o.position = -(Rr.inverse() * bod_v)
	return hi.z - lo.z


## Úchop držanej veci (pravá ruka) – po montáži skrutkovačom sa k nemu ruka vráti.
func _zapamataj_uchop() -> void:
	var d: Dictionary = prava.get_meta("mh")
	d["vec"] = [d["otoc_ciel"], d["dev_ciel"], (d["uch"] as Node3D).position]
	d["skr"] = false


## Pravá ruka prepne medzi skrutkovačom a držanou vecou.
func _uchop_skrutkovac(zapni: bool) -> void:
	if not prava.has_meta("mh"):
		return
	var d: Dictionary = prava.get_meta("mh")
	if bool(d.get("skr", false)) == zapni:
		return
	d["skr"] = zapni
	if zapni:
		d["otoc_ciel"] = UCHOP_SKR["otoc"]
		d["dev_ciel"] = UCHOP_SKR["dev"]
		_uchop_polomer(prava, UCHOP_SKR["r"])
	elif d.has("vec"):
		d["otoc_ciel"] = d["vec"][0]
		d["dev_ciel"] = d["vec"][1]
		(d["uch"] as Node3D).position = d["vec"][2]


## Stred dlane (na nej leží nesená vec).
func _uchop_dlan(a: Node3D) -> void:
	var d: Dictionary = a.get_meta("mh")
	var D: Vector3 = d["D"]
	var F: Vector3 = d["F"]
	(d["uch"] as Node3D).position = (d["kost0"] as Vector3) - F * 0.035 + D * 0.016


## AABB všetkých sietí veci v jej vlastných súradniciach (aj mimo scény).
static func _aabb_lok(o: Node3D) -> AABB:
	var bb := AABB()
	var prvy := true
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var x := Transform3D.IDENTITY
		var n: Node = m
		while n != o and n is Node3D:
			x = (n as Node3D).transform * x
			n = n.get_parent()
		var b := x * m.mesh.get_aabb()
		bb = b if prvy else bb.merge(b)
		prvy = false
	return bb


## Dutina zovretej ruky pre rukoväť s polomerom r (os úchopu ide naprieč dlaňou).
func _uchop_polomer(a: Node3D, r: float) -> void:
	var d: Dictionary = a.get_meta("mh")
	var D: Vector3 = d["D"]
	var F: Vector3 = d["F"]
	(d["uch"] as Node3D).position = (d["kost0"] as Vector3) + D * (r + 0.013) - F * 0.004


## Natočenie predmetu: os predmetu os_a má mieriť na cieľ ciel_a, druhá os os_b čo najviac na ciel_b.
static func _zarovnaj(os_a: Vector3, ciel_a: Vector3, os_b: Vector3, ciel_b: Vector3) -> Basis:
	var bi := _baza(os_a, os_b)
	var bc := _baza(ciel_a, ciel_b)
	return bc * bi.inverse()


static func _baza(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var z := x.cross(b).normalized()
	var y := z.cross(x)
	return Basis(x, y, z)


## Prsty realistickej ruky: rovnaké zovretie ako pri pôvodnej rukavici, ale cez kosti.
func _prsty_mh(a: Node3D, f: float, u: float, sila: float) -> void:
	var d: Dictionary = a.get_meta("mh")
	var sk: Skeleton3D = d["sk"]
	var prsty: Array = d["prsty"]
	var D: Vector3 = d["D"]
	# vyrovnaný lakeť (póza nastavená pred vložením do scény by sa stratila)
	sk.set_bone_pose_rotation(d["laket"][0], d["laket"][1])
	for k in prsty.size():
		var fk: float = f if k == 0 else lerp(f, 1.08, u)
		var uhly := [1.0 * sila * fk + k * 0.04 * fk, 1.3 * sila * fk, 0.9 * sila * fk]
		if k == 0 and u > 0.0:
			uhly = [lerpf(uhly[0], 0.35, u), lerpf(uhly[1], 0.05, u), lerpf(uhly[2], 0.03, u)]
		var pr: Dictionary = prsty[k]
		var os: Vector3 = pr["os"]
		var roztiahni := Quaternion.IDENTITY
		if f < 0.0:
			roztiahni = Quaternion(D, float(d["roz"]) * (1.5 - k) * (-f * 0.35))
		for c in 3:
			var q := Quaternion(os, maxf(uhly[c], -0.2) * 0.92)
			if c == 0:
				q = roztiahni * q
			sk.set_bone_pose_rotation(pr["b"][c], q)
	var fp: float = clampf(lerp(f, 0.95, u), -0.3, 1.1)
	var pal: Array = d["palec"]
	var F: Vector3 = d["F"]
	sk.set_bone_pose_rotation(pal[0], Quaternion(F, float(d["opoz"]) * (0.05 + 0.22 * fp)))
	sk.set_bone_pose_rotation(pal[1], Quaternion(d["pos"], 0.05 + 0.5 * fp))
	sk.set_bone_pose_rotation(pal[2], Quaternion(d["pos"], 0.05 + 0.55 * fp))
	# natočenie predlaktia a ohyb zápästia plynulo k cieľu (podľa držanej veci)
	var dt := get_process_delta_time() if is_inside_tree() else 0.016
	d["otoc"] = lerpf(d["otoc"], d["otoc_ciel"], minf(1.0, dt * 9.0))
	d["dev"] = lerpf(d["dev"], d["dev_ciel"], minf(1.0, dt * 9.0))
	var zp: Node3D = d["zap"]
	var bo := Basis(-(d["os_pred"] as Vector3), d["otoc"])   # záporné otoc = pravá ruka palcom hore
	zp.transform = Transform3D(bo, MH_ZAPASTIE - bo * MH_ZAPASTIE)
	sk.set_bone_pose_rotation(d["ruka"], Quaternion(D, d["dev"]))


## Nastaví predmet v pravej ruke (null = prázdna ruka).
var _dip := 0.0
var _chce = null
var _chce_it := {}
var _vymena := false


## Vymeň vec v ruke ako v pôvodnej hre: ruky krátko klesnú, vec sa vymení a vrátia sa hore.
func drz(t, it: Dictionary) -> void:
	if t == _chce and (_vymena or t == drzane):
		return
	_chce = t
	_chce_it = it
	if _vymena or t == drzane:
		return
	_vymena = true
	var tw := create_tween()
	tw.tween_property(self, "_dip", 0.17, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _nastav(_chce, _chce_it))
	tw.tween_property(self, "_dip", 0.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_vymena = false
		if drzane != _chce:
			drz(_chce, _chce_it))


func _nastav(t, it: Dictionary) -> void:
	if t == drzane:
		return
	drzane = t
	for c in slot.get_children():
		c.queue_free()
	for c in lslot.get_children():
		c.queue_free()
	if _kab and is_instance_valid(_kab[2]):
		_kab[2].queue_free()
	_kab = null
	_kotuc = null
	_kotuc_cas = 0.0
	_cielovy_stisk = 0.22   # prázdna ruka: prsty uvoľnene pokrčené
	for r in [prava, lava]:
		if r.has_meta("mh"):
			var d: Dictionary = r.get_meta("mh")
			d["otoc_ciel"] = -0.2 * float(r.get_meta("s"))
			d["dev_ciel"] = 0.0
			_uchop_polomer(r, 0.012)
	if prava.has_meta("mh"):
		_zapamataj_uchop()
	if t == null:
		return
	var o := P.vytvor(t, it)
	slot.add_child(o)
	_cielovy_stisk = 1.0
	# polohy a mierky ako v pôvodnej hre
	if it.get(t, {}).get("cable", 0):
		o.rotation = Vector3(PI / 2, 0, 0)
		o.scale = Vector3.ONE * 0.6
		o.position = Vector3(0, 0.02, -0.02)
		_cielovy_stisk = 0.6
		# os kotúča (stred vo výške 0,15 m, os Z): pri ťahaní kábla sa kotúč odvíja
		var os := Node3D.new()
		os.name = "OsKotuca"
		os.position = Vector3(0, 0.15, 0)
		for c in o.get_children():
			o.remove_child(c)
			os.add_child(c)
			c.position.y -= 0.15
		o.add_child(os)
		_kotuc = os
	elif t == "tester":
		o.scale = Vector3.ONE * 1.25
		o.rotation = Vector3(0.62, -0.3, 0.18)
		o.position = Vector3(-0.02, 0.022, -0.03)
		var p2: Node3D = o.find_child("DruhyHrot", true, false)
		var kb: Node = o.find_child("KabelHrotov", true, false)
		if kb:
			kb.queue_free()
		if p2:
			p2.get_parent().remove_child(p2)
			lslot.add_child(p2)
			p2.position = Vector3.ZERO
			p2.rotation = Vector3(0.35, 0.1, 0)
			p2.scale = Vector3.ONE * 1.25
			if lava.has_meta("mh"):
				# ľavá ruka drží hrot v päsťi palcom hore, špička mieri hore a dopredu
				var b := _zarovnaj(Vector3(0, 0, -1), Vector3(1, 0, -0.45), Vector3(0, 1, 0), Vector3(0, 0, 1))
				p2.basis = b * Basis().scaled(Vector3.ONE * 1.1)
				p2.position = -(p2.basis * Vector3(0, 0, 0.008))
				var dl: Dictionary = lava.get_meta("mh")
				dl["otoc_ciel"] = 1.45
				_uchop_polomer(lava, 0.0105)
			var mesh := MeshInstance3D.new()
			mesh.material_override = smat(0x141517, "", 1.0, 0.4)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.layers = VRSTVA
			add_child(mesh)
			_kab = [o, p2, mesh, Vector3.INF, Vector3.INF]
	else:
		velkost_v_ruke(t, o, prava.has_meta("mh"))
	if prava.has_meta("mh"):
		_uchop_mh(t, o)
	prevod(o)
	prevod(lslot)


## Mierka a natočenie veci v ruke (spoločné pre vlastné ruky aj pre kamaráta).
static func velkost_v_ruke(t: String, o: Node3D, mh: bool) -> void:
	if t == "lamp":
		o.rotation = Vector3(-PI / 2, 0, 0)
		o.scale = Vector3.ONE * 0.3
	elif t == "ledp":
		o.rotation = Vector3(PI / 2 if mh else -PI / 2, 0, 0)
		o.scale = Vector3.ONE * 0.32
	elif t == "siren":
		o.scale = Vector3.ONE * 0.45
		o.rotation = Vector3(0, 0.5, 0)
	elif t == "styk":
		o.scale = Vector3.ONE * 0.6
		o.rotation = Vector3(0.3, 0.45, 0)
		o.position = Vector3(0, -0.01, -0.05)
	elif t == "wbox":
		o.scale = Vector3.ONE * 0.42
		o.rotation = Vector3(0.3, 0.45, 0)
		o.position = Vector3(0, -0.01, -0.05)
	elif t in ["pir", "gong"]:
		o.scale = Vector3.ONE * (1.15 if t == "pir" else 0.95)
		o.rotation = Vector3(0.75, 0.35, 0)
	elif t in ["boiler", "stove", "motor"]:
		o.scale = Vector3.ONE * (0.2 if t == "boiler" else 0.17)
		o.rotation = Vector3(0, 0.6, 0)
		o.position = Vector3(0.02, -0.02, -0.08)
	elif t == "flood":
		o.scale = Vector3.ONE * 0.75
		o.rotation = Vector3(0.5, 0.35, 0)
	elif t == "fan":
		o.scale = Vector3.ONE * 0.9
		o.rotation = Vector3(1.2, 0.3, 0)
	elif t == "wago":
		o.scale = Vector3.ONE * 1.8
	elif t.begins_with("mcb") or t.begins_with("rcd"):
		o.scale = Vector3.ONE * 1.1
		o.rotation = Vector3(1.15, 0.3, 0)
		o.position = Vector3(0, 0.0, -0.01)
	elif t in ["switch", "sw6", "socket", "ip44", "box", "tlac"]:
		# v Godote ležia na zemi lícom hore – v ruke ich natočíme lícom k hráčovi
		o.scale = Vector3.ONE * 1.2
		o.rotation = Vector3(0.95, 0.25, 0)
		o.position = Vector3(0, 0.01, -0.01)
	else:
		o.scale = Vector3.ONE * 1.4
		o.rotation = Vector3(-0.3, 0, 0)


## Tenký káblik medzi hrotmi skúšačky (prevesený oblúk), rýchla stavba bez SurfaceTool.
static func _kablik(a: Vector3, b: Vector3) -> ArrayMesh:
	const N := 14
	const SEG := 6
	const R := 0.0036
	var mid := a.lerp(b, 0.5) + Vector3(0, -0.11, 0)
	var body := PackedVector3Array()
	for i in N + 1:
		var t := float(i) / N
		body.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var predch := Vector3.UP
	for i in body.size():
		var tg: Vector3 = (body[mini(i + 1, N)] - body[maxi(i - 1, 0)]).normalized()
		var nn := predch - tg * predch.dot(tg)
		if nn.length() < 0.01:
			nn = tg.cross(Vector3.RIGHT)
		nn = nn.normalized()
		predch = nn
		var bn := tg.cross(nn)
		for k in SEG:
			var u := TAU * k / SEG
			var d := nn * cos(u) + bn * sin(u)
			v.append(body[i] + d * R)
			n.append(d)
	for i in N:
		for k in SEG:
			var k2 := (k + 1) % SEG
			var p0 := i * SEG + k
			var p1 := i * SEG + k2
			var p2 := (i + 1) * SEG + k2
			var p3 := (i + 1) * SEG + k
			idx.append_array([p0, p2, p1, p0, p3, p2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Krátke siahnutie (napr. na vec, ktorá sa nedá zobrať).
func siahni() -> void:
	akcia("siahni")


# --- úkony rúk -------------------------------------------------------------------
## Každý úkon má vlastný pohyb rúk. Kľúčové pózy: t = podiel dĺžky úkonu (0 – 1).
## p, r – posun a natočenie ruky, ktorá úkon robí (napísané pre pravú ruku, ľavej sa zrkadlia),
## d – koľko z dosahu k cieľu pridať k p, g – zovretie prstov (0 otvorená dlaň, 1 päsť,
## záporné = roztiahnuté prsty; bez g = ako zvyčajne), u – vystretý ukazovák,
## q, s, h – posun, natočenie a zovretie druhej ruky (napísané pre ľavú ruku).
## obe – úkon robia obe ruky naraz (druhá zrkadlí p, r, g).
const UKONY := {
	"siahni": {"dl": 0.45, "k": [
		{"t": 0.0},
		{"t": 0.4, "d": 0.8, "r": Vector3(0.3, 0.05, 0.0), "g": 0.35},
		{"t": 0.58, "d": 0.75, "r": Vector3(0.28, 0.05, 0.0), "g": 0.85},
		{"t": 1.0}]},
	"zober": {"dl": 0.8, "k": [
		{"t": 0.0},
		{"t": 0.38, "d": 1.0, "r": Vector3(0.2, 0.0, 0.0), "g": 0.0},
		{"t": 0.5, "d": 0.95, "r": Vector3(0.26, 0.0, 0.0), "g": 1.0},
		{"t": 0.76, "p": Vector3(0.0, -0.035, 0.05), "r": Vector3(-0.06, 0.0, 0.0), "g": 1.0},
		{"t": 1.0}]},
	"montuj": {"dl": 1.12, "k": [
		{"t": 0.0},
		{"t": 0.2, "p": Vector3(-0.1, 0.09, -0.15), "r": Vector3(0.3, 0.1, 0.0), "g": 1.0,
			"q": Vector3(0.05, 0.06, -0.05), "s": Vector3(0.3, 0.0, 0.0), "h": 0.1},
		{"t": 0.28, "p": Vector3(-0.105, 0.095, -0.175), "r": Vector3(0.32, 0.1, 0.0), "g": 1.0,
			"q": Vector3(0.055, 0.065, -0.06), "s": Vector3(0.32, 0.0, 0.0), "h": 0.1},
		{"t": 0.76, "p": Vector3(-0.105, 0.095, -0.175), "r": Vector3(0.32, 0.1, 0.0), "g": 1.0,
			"q": Vector3(0.055, 0.065, -0.06), "s": Vector3(0.32, 0.0, 0.0), "h": 0.1},
		{"t": 0.88, "p": Vector3(-0.07, 0.06, -0.12), "r": Vector3(0.2, 0.05, 0.0), "g": 1.0,
			"q": Vector3(0.03, 0.03, -0.03), "s": Vector3(0.15, 0.0, 0.0)},
		{"t": 1.0}]},
	"vypinac": {"dl": 0.44, "k": [
		{"t": 0.0},
		{"t": 0.14, "d": 0.35, "r": Vector3(0.15, 0.05, 0.0), "u": 1.0, "g": 1.0},
		{"t": 0.32, "d": 1.0, "p": Vector3(0.0, 0.02, -0.02), "r": Vector3(0.3, 0.08, 0.0), "u": 1.0, "g": 1.0},
		{"t": 0.44, "d": 1.0, "p": Vector3(0.0, 0.018, -0.01), "r": Vector3(0.3, 0.08, 0.0), "u": 1.0, "g": 1.0},
		{"t": 1.0}]},
	"otvor": {"dl": 0.95, "obe": true, "k": [
		{"t": 0.0},
		{"t": 0.27, "p": Vector3(-0.07, 0.0, -0.17), "r": Vector3(0.3, 0.0, 0.0), "g": 0.35},
		{"t": 0.36, "p": Vector3(-0.07, -0.005, -0.17), "r": Vector3(0.3, 0.0, 0.0), "g": 1.0},
		{"t": 0.66, "p": Vector3(-0.07, 0.1, -0.17), "r": Vector3(0.75, 0.0, 0.0), "g": 1.0},
		{"t": 0.76, "p": Vector3(-0.07, 0.105, -0.17), "r": Vector3(0.8, 0.0, 0.0), "g": 0.2},
		{"t": 1.0}]},
	"suplik": {"dl": 0.85, "k": [
		{"t": 0.0},
		{"t": 0.3, "p": Vector3(-0.06, 0.02, -0.17), "r": Vector3(0.3, 0.0, 0.0), "g": 0.4},
		{"t": 0.4, "p": Vector3(-0.06, 0.018, -0.17), "r": Vector3(0.3, 0.0, 0.0), "g": 1.0},
		{"t": 0.72, "p": Vector3(-0.04, 0.01, -0.02), "r": Vector3(0.15, 0.0, 0.0), "g": 1.0},
		{"t": 0.82, "p": Vector3(-0.04, 0.01, -0.02), "g": 0.3},
		{"t": 1.0}]},
	"kabel_chyt": {"dl": 0.55, "k": [
		{"t": 0.0},
		{"t": 0.36, "d": 1.0, "r": Vector3(0.3, 0.05, 0.0), "g": 0.3},
		{"t": 0.5, "d": 0.97, "r": Vector3(0.3, 0.05, 0.0), "g": 1.0},
		{"t": 1.0}]},
	"kabel": {"dl": 0.95, "k": [
		{"t": 0.0},
		{"t": 0.3, "d": 1.0, "r": Vector3(0.3, 0.05, 0.0), "g": 1.0, "q": Vector3(-0.02, 0.025, -0.04), "s": Vector3(0.12, 0.0, 0.0)},
		{"t": 0.42, "d": 0.97, "r": Vector3(0.3, 0.05, 0.0), "g": 0.25, "q": Vector3(-0.02, 0.025, -0.04), "s": Vector3(0.12, 0.0, 0.0)},
		{"t": 0.72, "p": Vector3(0.01, -0.02, 0.03), "r": Vector3(0.05, 0.0, 0.0), "g": 0.4, "q": Vector3(0.0, 0.01, -0.01)},
		{"t": 1.0}]},
	"zasah": {"dl": 0.85, "obe": true, "k": [
		{"t": 0.0},
		{"t": 0.07, "p": Vector3(-0.02, 0.06, 0.05), "r": Vector3(0.55, 0.0, 0.18), "g": -0.3},
		{"t": 0.4, "p": Vector3(-0.015, 0.05, 0.045), "r": Vector3(0.45, 0.0, 0.14), "g": -0.2},
		{"t": 1.0}]},
	"lampa": {"dl": 0.6, "k": [
		{"t": 0.0},
		{"t": 0.34, "p": Vector3(-0.06, 0.55, 0.06), "r": Vector3(0.9, 0.15, 0.0), "g": 0.55},
		{"t": 0.48, "p": Vector3(-0.06, 0.56, 0.06), "r": Vector3(0.9, 0.15, 0.0), "g": 0.75},
		{"t": 1.0}]},
	"pozri": {"dl": 2.8, "k": [
		{"t": 0.0},
		{"t": 0.22, "p": Vector3(-0.13, 0.08, 0.03), "r": Vector3(0.12, 0.6, -0.45)},
		{"t": 0.55, "p": Vector3(-0.13, 0.085, 0.03), "r": Vector3(0.28, -0.3, 0.55)},
		{"t": 0.68, "p": Vector3(-0.12, 0.08, 0.03), "r": Vector3(0.2, -0.25, 0.45)},
		{"t": 1.0}]},
}

var _ak := ""             # práve prebiehajúci úkon
var _ak_t := 0.0          # čas od začiatku úkonu (s)
var _ak_lava := false     # úkon robí ľavá ruka (pravá drží vec)
var _ak_jedna := false    # úkon pre obe ruky robí len jedna (druhá drží vec)
var _ak_dosah := Vector3(-0.08, 0.05, -0.15)
var _stare: Array = []    # póza prerušeného úkonu – z nej sa plynulo prejde do novej
var _prechod := 0.0
var _posledna: Array = []
var _necinnost := 0.0
## Po chvíli státia si hráč pozrie vec v ruke (pri skúškach a snímkach vypnuté).
var necinnost := true
## Len skúška: úkon zastane v danom okamihu (podiel 0 – 1), aby sa dal odfotiť.
var zmraz := -1.0
var _skr: Node3D          # skrutkovač počas montáže
var _kotuc: Node3D        # os kotúča kábla v ruke
var _kotuc_cas := 0.0
var _kotuc_cas0 := 1.0


## Začne úkon rúk. kam = bod vo svete, ku ktorému ruka siaha; lavou = vynútiť ruku.
func akcia(druh: String, kam = null, lavou = null) -> void:
	if not UKONY.has(druh):
		return
	if _ak != "" and not _posledna.is_empty():
		_stare = _posledna.duplicate()
		_prechod = 1.0
	_ukonci_montaz()
	_ak = druh
	_ak_t = 0.0
	_necinnost = 0.0
	var plna_prava: bool = drzane != null and drzane != "-"
	var volna_lava: bool = _kab == null
	match druh:
		"zasah", "montuj", "pozri":
			_ak_lava = false
		"lampa", "kabel", "kabel_chyt":
			_ak_lava = true
		_:
			_ak_lava = plna_prava and volna_lava
	_ak_jedna = UKONY[druh].get("obe", false) and plna_prava and druh != "zasah"
	if _ak_jedna:
		_ak_lava = volna_lava
	if lavou is bool:
		_ak_lava = lavou
	# dosah k cieľu: dlaň sa natiahne smerom, kde cieľ vidno, a ostane na obrazovke
	var dlan0 := Vector3(-0.31, -0.37, -0.67) if _ak_lava else Vector3(0.27, -0.3, -0.73)
	var smer := Vector3(0, -0.1, -1).normalized()
	if kam is Vector3 and is_inside_tree():
		smer = (global_transform.affine_inverse() * kam).normalized()
	smer.z = min(smer.z, -0.35)
	var ciel_dlane := smer * (0.85 / -smer.z)
	ciel_dlane.x = clampf(ciel_dlane.x, -0.22, 0.24)
	ciel_dlane.y = clampf(ciel_dlane.y, -0.3, 0.12)
	var chce := (ciel_dlane - dlan0) * 0.6
	chce.z = clampf(chce.z, -0.16, -0.05)
	_ak_dosah = _zrk(chce) if _ak_lava else chce
	if druh == "montuj":
		_skrutkovac_uzol().visible = true
		slot.visible = false


## Zruší úkon (hráč sa pohol, zmenil vec…) – ruky sa plynulo vrátia.
func zrus_ukon() -> void:
	if _ak == "":
		return
	if not _posledna.is_empty():
		_stare = _posledna.duplicate()
		_prechod = 1.0
	_ak = ""
	_ukonci_montaz()


func _ukonci_montaz() -> void:
	if is_instance_valid(_skr):
		_skr.visible = false
	if slot:
		slot.visible = true
	_uchop_skrutkovac(false)


## Kde je dlaň ruky vo svete (sem priletí zdvihnutá vec).
func dlan(lavou: bool) -> Vector3:
	return (lava if lavou else prava).to_global(Vector3(0, -0.012, -0.37))


## Vec zo zeme rovno do pravej ruky (bez klesnutia rúk pri výmene).
func prevezmi(t, it: Dictionary) -> void:
	_chce = t
	_chce_it = it
	_nastav(t, it)
	if slot.get_child_count() > 0:
		var o: Node3D = slot.get_child(slot.get_child_count() - 1)
		var s0 := o.scale
		o.scale = s0 * 0.55
		create_tween().tween_property(o, "scale", s0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Kotúč kábla v ruke sa na chvíľu roztočí (kábel sa z neho odvíja).
func toc_kotuc(cas: float) -> void:
	_kotuc_cas = cas
	_kotuc_cas0 = max(0.1, cas)


## Odkiaľ vychádza ťahaný kábel: zo spodku kotúča v ruke (bez kotúča z miesta pri pravej ruke).
func koniec_kabla() -> Vector3:
	if is_instance_valid(_kotuc) and _kotuc.is_inside_tree():
		return _kotuc.get_parent().to_global(Vector3(0, 0.06, 0.0))
	return get_parent().to_global(Vector3(0.2, -0.26, -0.5)) if get_parent() is Node3D else global_position


## Skrutkovač, ktorým sa skrutkuje pri montáži (hrot dopredu).
func _skrutkovac_uzol() -> Node3D:
	if is_instance_valid(_skr):
		return _skr
	_skr = Node3D.new()
	_skr.name = "Skrutkovac"
	_skr.position = Vector3(0.0, -0.014, -0.3)
	_skr.scale = Vector3.ONE * 1.5   # ruky sú väčšie ako skutočné, skrutkovač k nim
	prava.add_child(_skr)
	var zlta := TV.plast(0xf1c21f, 0.42, 0.3)
	var guma := TV.mat(0x1b1c1f, 0.85)
	var ocel := TV.kov(0xc9ced3, 0.22)
	var dopredu := Vector3(-PI / 2, 0, 0)
	TV.lathe(_skr, [[0, 0.0], [0.012, 0.0], [0.0155, 0.006], [0.0165, 0.02], [0.016, 0.062], [0.0135, 0.086], [0.009, 0.096], [0.0062, 0.1], [0, 0.1]], zlta, Vector3.ZERO, dopredu, 20)
	TV.lathe(_skr, [[0, 0.016], [0.0169, 0.016], [0.0174, 0.024], [0.0174, 0.054], [0.0167, 0.062], [0, 0.062]], guma, Vector3.ZERO, dopredu, 20)
	TV.cy(_skr, 0.0032, 0.0032, 0.12, ocel, Vector3(0, 0, -0.16), Vector3(PI / 2, 0, 0), 10)
	TV.cy(_skr, 0.0032, 0.0009, 0.012, ocel, Vector3(0, 0, -0.226), dopredu, 10)
	if prava.has_meta("mh"):
		# realistická ruka: skrutkovač v skutočnej veľkosti v päsťi
		prava.remove_child(_skr)
		(prava.get_meta("mh")["uch"] as Node3D).add_child(_skr)
		var u := UCHOP_SKR
		_skr.basis = _zarovnaj(u["os"][0], u["os"][1], u["tvar"][0], u["tvar"][1])
		_skr.position = -(_skr.basis * (u["bod"] as Vector3))
	prevod(_skr)
	_skr.visible = false
	return _skr


func _hodnota(k: Array, i: int, kl: String, zaklad: Variant) -> Variant:
	var j := clampi(i, 0, k.size() - 1)
	var x = k[j].get(kl)
	if kl == "p" and k[j].has("d"):
		x = (x if x != null else Vector3.ZERO) + _ak_dosah * float(k[j]["d"])
	return zaklad if x == null else x


## Plynulá krivka cez kľúčové pózy (Catmull–Rom s nerovnomernými časmi).
func _krivka(k: Array, i: int, w: float, kl: String, zaklad: Variant) -> Variant:
	var a = _hodnota(k, i, kl, zaklad)
	var b = _hodnota(k, i + 1, kl, zaklad)
	var pa = _hodnota(k, i - 1, kl, zaklad) if i > 0 else a
	var pb = _hodnota(k, i + 2, kl, zaklad) if i + 2 < k.size() else b
	var ta: float = k[i]["t"]
	var tb: float = k[i + 1]["t"]
	var tpa: float = (float(k[i - 1]["t"]) if i > 0 else ta - (tb - ta)) - ta
	var tpb: float = (float(k[i + 2]["t"]) if i + 2 < k.size() else tb + (tb - ta)) - ta
	if a is Vector3:
		return (a as Vector3).cubic_interpolate_in_time(b, pa, pb, w, tb - ta, tpa, tpb)
	return cubic_interpolate_in_time(float(a), float(b), float(pa), float(pb), w, tb - ta, tpa, tpb)


static func _zrk(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)


static func _zrk_r(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.y, -v.z)


## Póza úkonu v tomto okamihu: [posun pravej, natočenie pravej, posun ľavej, natočenie ľavej,
## zovretie pravej, zovretie ľavej, ukazovák pravej, ukazovák ľavej].
func _ukon(dt: float, pohyb: float) -> Array:
	var V := Vector3.ZERO
	var out: Array = [V, V, V, V, _stisk, _lstisk, 0.0, 0.0]
	# po chvíli státia si pozrie vec v ruke
	if necinnost and _ak == "" and drzane != null and drzane != "-" and not _vymena and pohyb < 0.05 and _kyv.length() < 0.003 and hrac and hrac.aktivny:
		_necinnost += dt
		if _necinnost > 18.0:
			akcia("pozri")
			_necinnost = -12.0
	elif _ak == "":
		_necinnost = min(_necinnost, 0.0) if _necinnost < 0.0 else 0.0
	if _ak == "pozri" and (pohyb > 0.1 or _kyv.length() > 0.01 or _vymena):
		zrus_ukon()
	if _ak != "":
		var U: Dictionary = UKONY[_ak]
		var dl: float = U["dl"]
		if zmraz < 0.0:
			_ak_t += dt
		else:
			_ak_t = zmraz * dl
		var tau: float = _ak_t / dl
		if tau >= 1.0:
			_ak = ""
			_ukonci_montaz()
		else:
			var k: Array = U["k"]
			var i := 0
			while i < k.size() - 2 and tau > float(k[i + 1]["t"]):
				i += 1
			var t0: float = k[i]["t"]
			var w: float = clampf((tau - t0) / maxf(0.0001, float(k[i + 1]["t"]) - t0), 0.0, 1.0)
			var zg: float = _lstisk if _ak_lava else _stisk
			var zh: float = _stisk if _ak_lava else _lstisk
			var p: Vector3 = _krivka(k, i, w, "p", V)
			var r: Vector3 = _krivka(k, i, w, "r", V)
			var g: float = _krivka(k, i, w, "g", zg)
			var u: float = clampf(_krivka(k, i, w, "u", 0.0), 0.0, 1.0)
			var obe: bool = U.get("obe", false) and not _ak_jedna
			var q: Vector3 = _zrk(p) if obe else _krivka(k, i, w, "q", V)
			var s: Vector3 = _zrk_r(r) if obe else _krivka(k, i, w, "s", V)
			var h: float = g if obe else _krivka(k, i, w, "h", zh)
			if _ak == "montuj":
				# štyri otočenia skrutkovačom presne v rytme cvaknutí (0,36 – 0,78 s)
				var cs: float = _ak_t
				if cs > 0.29 and cs < 0.85:
					var tw := (1.0 - cos(TAU * (cs - 0.29) / 0.14)) * 0.5
					r.z += 0.45 * tw
					p.z -= 0.012 * tw
				if is_instance_valid(_skr):
					_skr.visible = tau > 0.03 and tau < 0.97
					slot.visible = not _skr.visible
					_uchop_skrutkovac(_skr.visible)
			if _ak_lava:
				out = [_zrk(q), _zrk_r(s), _zrk(p), _zrk_r(r), h, g, 0.0, u]
			else:
				out = [p, r, q, s, g, h, u, 0.0]
			if _ak == "zasah":
				# trasenie od prúdu doznieva
				var j: float = 0.014 * pow(1.0 - tau, 2.0)
				out[0] += Vector3(randf_range(-j, j), randf_range(-j, j), randf_range(-j, j))
				out[2] += Vector3(randf_range(-j, j), randf_range(-j, j), randf_range(-j, j))
				out[1] += Vector3(randf_range(-j, j), randf_range(-j, j), randf_range(-j, j)) * 6.0
				out[3] += Vector3(randf_range(-j, j), randf_range(-j, j), randf_range(-j, j)) * 6.0
	# plynulý prechod z prerušeného úkonu
	if _prechod > 0.0 and _stare.size() == out.size():
		var e := _prechod * _prechod * (3.0 - 2.0 * _prechod)
		for n in out.size():
			out[n] = lerp(out[n], _stare[n], e)
		_prechod = max(0.0, _prechod - dt / 0.16)
	_posledna = out
	return out


## Prsty ruky: f = zovretie (0 – 1, záporné = roztiahnuté), u = vystretý ukazovák.
func _prsty(a: Node3D, f: float, u: float, sila := 1.0) -> void:
	f = clampf(f, -0.4, 1.15)
	if a.has_meta("mh"):
		_prsty_mh(a, f, u, sila)
		return
	var s: int = a.get_meta("s")
	var prsty: Array = a.get_meta("prsty")
	for k in prsty.size():
		var fk: float = f if k == 0 else lerp(f, 1.08, u)
		var J: Array = prsty[k].get_meta("klby")
		J[0].rotation.x = -(1.0 * sila * fk) - k * 0.04 * fk
		J[1].rotation.x = -(1.3 * sila * fk)
		J[2].rotation.x = -(0.9 * sila * fk)
		if k == 0 and u > 0.0:
			# vystretý ukazovák mieri dopredu (v rovine dlane), nie hore
			J[0].rotation.x = lerp(J[0].rotation.x, -0.5, u)
			J[1].rotation.x = lerp(J[1].rotation.x, -0.06, u)
			J[2].rotation.x = lerp(J[2].rotation.x, -0.04, u)
		if f < 0.0:
			# roztiahnuté prsty (zásah prúdom)
			prsty[k].rotation.y = s * (k - 1.5) * (0.03 - f * 0.35)
		else:
			prsty[k].rotation.y = s * (k - 1.5) * 0.03
	var pal: Node3D = a.get_meta("palec")
	var fp: float = lerp(f, 0.95, u)
	pal.rotation.y = s * (0.9 - 0.75 * fp)
	pal.rotation.x = 0.35 - 0.25 * fp


var _kyv := Vector2.ZERO
var _nizsie := 0.0
var _lnizsie := 1.0
var _posl_yaw := 0.0
var _posl_pitch := 0.0


func _process(dt: float) -> void:
	_cas += dt
	_stisk = lerp(_stisk, _cielovy_stisk, min(1.0, dt * 10))
	var pohyb := 0.0
	if hrac:
		pohyb = clamp(Vector2(hrac.velocity.x, hrac.velocity.z).length() / 2.6, 0, 1)
	# ruky sa pri otáčaní pohľadu jemne oneskorujú (zotrvačnosť)
	if hrac:
		var dy: float = wrapf(hrac.yaw - _posl_yaw, -PI, PI)
		var dp: float = hrac.pitch - _posl_pitch
		_posl_yaw = hrac.yaw
		_posl_pitch = hrac.pitch
		# zaostávanie rúk za pohľadom podľa rýchlosti otáčania, nie podľa počtu snímok za sekundu
		var na60 := 0.9 / maxf(dt * 60.0, 0.1)
		var ciel := Vector2(clamp(dy * na60, -0.05, 0.05), clamp(-dp * na60, -0.05, 0.05))
		_kyv = _kyv.lerp(ciel, min(1.0, dt * 9.0))
	# chôdza: ruky sa hojdajú v rytme krokov (rovnaká fáza ako pohupovanie hlavy)
	var krok: float = float(hrac.krok_obrazu) if hrac and "krok_obrazu" in hrac else _cas * 4.0
	var dych := sin(_cas * 1.7) * 0.004
	var ox: float = -sin(krok) * 0.011 * pohyb
	var oy: float = -(0.5 - 0.5 * cos(2.0 * krok)) * 0.014 * pohyb + dych
	ox += _kyv.x
	oy += _kyv.y
	_lstisk = lerp(_lstisk, 1.0 if _kab else 0.2, min(1.0, dt * 10))
	var A := _ukon(dt, pohyb)
	var f := _stisk
	# prázdne ruky sú uvoľnene nižšie (nedvíhajú sa pred seba ako pri držaní veci)
	var prazdna: bool = drzane == null and not _vymena
	_nizsie = lerp(_nizsie, 1.0 if prazdna else 0.0, min(1.0, dt * 6.0))
	_lnizsie = lerp(_lnizsie, 0.0 if _kab else 1.0, min(1.0, dt * 6.0))
	prava.position = Vector3(0.27 + ox, -0.3 + oy - _dip - 0.07 * _nizsie, -0.42 + 0.03 * _nizsie) + A[0]
	prava.rotation = Vector3(0.12 - 0.08 * f - 0.2 * _nizsie, -0.18, 0.05 - 0.12 * f) + A[1]
	lava.position = Vector3(-0.31 - ox * 0.7, -0.37 + oy * 0.8 - _dip - 0.05 * _lnizsie, -0.36 + 0.03 * _lnizsie) + A[2]
	lava.rotation = Vector3(0.25 - 0.22 * _lnizsie, 0.25, -0.1) + A[3]
	if not prava.has_meta("mh"):
		slot.position = Vector3(-0.006 * f, 0.04 - 0.05 * f, -0.33 - 0.085 * f)
	_prsty(prava, A[4], A[6])
	_prsty(lava, A[5], A[7], 1.05)
	if is_instance_valid(_kotuc) and _kotuc_cas > 0.0:
		# kotúč sa odvíja: rýchlo na začiatku, potom dobehne
		var e: float = _kotuc_cas / _kotuc_cas0
		_kotuc.rotation.z += dt * 13.0 * e * e
		_kotuc_cas -= dt
	if _kab:
		var inv := global_transform.affine_inverse()
		var a: Vector3 = inv * (_kab[0] as Node3D).to_global(Vector3(0, 0.02, 0.085))
		var b: Vector3 = inv * (_kab[1] as Node3D).to_global(Vector3(0, 0, 0.048))
		# káblik medzi hrotmi prestavať len keď sa ruky naozaj pohnú (inak hra seká)
		if a.distance_to(_kab[3]) > 0.003 or b.distance_to(_kab[4]) > 0.003:
			_kab[3] = a
			_kab[4] = b
			(_kab[2] as MeshInstance3D).mesh = _kablik(a, b)
