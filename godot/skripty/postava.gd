extends RefCounted
## 3D postava elektrikára podľa zvoleného vzhľadu: kamarát v hre s kamarátom
## a otáčajúci sa náhľad pri úprave postavy. Montérky s reflexnými pásmi,
## rukavice, opasok s náradím, prilba s čelovkou; pri chôdzi hýbe rukami aj nohami.

const TV := preload("res://skripty/tvary.gd")
const R := preload("res://skripty/ruky.gd")
const Z := preload("res://skripty/zdroje.gd")

const PLET := [0xf3d3bf, 0xe2b598, 0xc98f6b, 0x9b6646, 0x65412c]
const VLASY := [0x2a1d16, 0x5b3b22, 0x8c5c33, 0xcfa75c, 0xb4532c, 0x9b9b9b, 0x141414]
const BUNDY := [0x2e5aa8, 0xe2691f, 0x3e6e3a, 0x4b5058, 0xb02b2b, 0x6b40a3]
const PRILBY := [0xf1d220, 0xf0f0ec, 0xe8711a, 0x2f6fd6, 0xc8372d, 0x3a9a4a]
const UCESY := ["Krátke", "Ježko", "Mikádo", "Dlhé", "Vrkoč", "Chvost", "Bez vlasov"]
const BRADY := ["Bez brady", "Strnisko", "Fúzy", "Brada"]


## Vzhľad z uloženej postavy; čo chýba (staršia hra), sa doplní podľa pohlavia.
static func vzhlad(hrdina: Dictionary) -> Dictionary:
	var zena: bool = bool(hrdina.get("zena", true))
	var v: Dictionary = {"plet": 1, "ucs": 4 if zena else 0, "fv": 1, "brada": 0, "okuliare": false, "bunda": 0, "prilba": 0}
	var u = hrdina.get("vzhlad", {})
	if u is Dictionary:
		for kl in v:
			if u.has(kl) and typeof(u[kl]) == typeof(v[kl]) or (u.has(kl) and v[kl] is int and u[kl] is float):
				v[kl] = u[kl]
	v["plet"] = clampi(int(v["plet"]), 0, PLET.size() - 1)
	v["ucs"] = clampi(int(v["ucs"]), 0, UCESY.size() - 1)
	v["fv"] = clampi(int(v["fv"]), 0, VLASY.size() - 1)
	v["brada"] = 0 if zena else clampi(int(v["brada"]), 0, BRADY.size() - 1)
	v["bunda"] = clampi(int(v["bunda"]), 0, BUNDY.size() - 1)
	v["prilba"] = clampi(int(v["prilba"]), 0, PRILBY.size() - 1)
	v["okuliare"] = bool(v["okuliare"])
	v["zena"] = zena
	return v


static func nahodny(zena: bool) -> Dictionary:
	return {"plet": randi() % PLET.size(), "ucs": (([2, 3, 4, 5, 0][randi() % 5]) if zena else ([0, 1, 0, 2, 6][randi() % 5])),
		"fv": randi() % VLASY.size(), "brada": 0 if zena else randi() % BRADY.size(), "okuliare": randf() < 0.25,
		"bunda": randi() % BUNDY.size(), "prilba": randi() % PRILBY.size()}


static func _int(c: Color) -> int:
	return c.to_rgba32() >> 8


static func _caps(r: Node3D, rad: float, vys: float, m: Material, p: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var cm := CapsuleMesh.new()
	cm.radius = rad
	cm.height = max(vys, rad * 2.0)
	cm.radial_segments = 16
	cm.rings = 6
	return TV.mi(r, cm, m, p, rot)


static func _gula(r: Node3D, rad: float, m: Material, p: Vector3, mierka := Vector3.ONE, pologula := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * (1.0 if pologula else 2.0)
	sm.is_hemisphere = pologula
	sm.radial_segments = 24
	sm.rings = 12
	var mi := TV.mi(r, sm, m, p, rot)
	mi.scale = mierka
	return mi


static func _uzol(r: Node3D, meno: String, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = meno
	n.position = p
	r.add_child(n)
	return n


## Látka montérok: obyčajný materiál s reliéfom tkaniny – pri každom svetle vyzerá ako látka.
static func _latka(c: int, drs := 0.88) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.hex((c << 8) | 0xff)
	m.roughness = drs
	if Z.ma_sadu("fabric_086"):
		m.normal_enabled = true
		m.normal_texture = Z.textura("materialy/fabric_086_nor.jpg", false)
		m.normal_scale = 0.8
		m.uv1_scale = Vector3(3.0, 3.0, 3.0)
	return m


## Profil trupu (polomer, výška) – v páse užší, v hrudi širší, k ramenám a golieru zaoblený.
static func _profil_trupu(zena: bool) -> Array:
	if zena:
		return [[0.0, 0.0], [0.135, 0.0], [0.128, 0.08], [0.138, 0.2], [0.155, 0.3], [0.158, 0.36], [0.145, 0.42], [0.1, 0.46], [0.062, 0.48], [0.0, 0.48]]
	return [[0.0, 0.0], [0.148, 0.0], [0.152, 0.08], [0.165, 0.2], [0.178, 0.31], [0.178, 0.37], [0.16, 0.425], [0.11, 0.465], [0.066, 0.485], [0.0, 0.485]]


static func _polomer(pr: Array, y: float) -> float:
	for i in range(1, pr.size()):
		if y <= pr[i][1]:
			var t: float = (y - pr[i - 1][1]) / max(pr[i][1] - pr[i - 1][1], 0.0001)
			return lerp(float(pr[i - 1][0]), float(pr[i][0]), t)
	return 0.0


## Postaví celú postavu (nohy na zemi, tvár smerom -Z).
static func postav(v: Dictionary) -> Node3D:
	var zena: bool = bool(v.get("zena", true))
	var vy := 0.96 if zena else 1.0          # výška
	var ram := 0.172 if zena else 0.198       # ramenný kĺb od stredu
	var hlbka := 0.64                          # trup je vpredu a vzadu plochší ako do strán
	var fb: int = BUNDY[int(v["bunda"])]
	var bunda := _latka(fb)
	var nohavice := _latka(_int(Color.hex((fb << 8) | 0xff).darkened(0.4)))
	var reflex := StandardMaterial3D.new()   # strieborná reflexná páska (bez žiary – tá by ju rozmazala)
	reflex.albedo_color = Color.hex(0xdfe2e4ff)
	reflex.roughness = 0.38
	var rukavica := _latka(0x2a2b2e, 0.8)
	var topanka := TV.mat(0x1d1b1a, 0.55)
	var podrazka := TV.mat(0x3a3330, 0.8)
	var koza := TV.mat(PLET[int(v["plet"])], 0.55)
	var vlasy := TV.mat(VLASY[int(v["fv"])], 0.78)
	var tmava := TV.mat(0x1a1a1c, 0.5)
	var opasok := TV.mat(0x26211d, 0.6)
	var koza_puzdro := TV.mat(0x6b4426, 0.7)

	var g := Node3D.new()
	g.name = "Postava"
	var panva := _uzol(g, "Panva", Vector3(0, 0.95 * vy, 0))
	panva.set_meta("y0", panva.position.y)
	# boky, opasok a puzdro s náradím
	var sb := 0.148 if zena else 0.142
	TV.lathe(panva, [[0.0, -0.13], [sb * 0.82, -0.13], [sb, -0.06], [sb, 0.03], [sb * 0.97, 0.09], [0.0, 0.09]], nohavice, Vector3.ZERO).scale = Vector3(1, 1, 0.72)
	TV.cy(panva, sb + 0.004, sb + 0.004, 0.045, opasok, Vector3(0, 0.065, 0)).scale = Vector3(1, 1, 0.74)
	TV.bx(panva, Vector3(0.045, 0.034, 0.01), TV.kov(0xbfc3c7, 0.3), Vector3(0, 0.065, -sb * 0.74 - 0.006))
	TV.rb(panva, 0.07, 0.12, 0.09, 0.02, koza_puzdro, Vector3(sb + 0.02, -0.0, 0.01))
	TV.cy(panva, 0.01, 0.01, 0.07, TV.plast(0xf1d220, 0.4), Vector3(sb + 0.01, 0.08, 0.0))
	TV.cy(panva, 0.008, 0.008, 0.06, TV.plast(0xc8372d, 0.4), Vector3(sb + 0.035, 0.075, 0.02))
	# nohy: stehno, koleno, lýtko s reflexným pásom, pracovná topánka
	for s in [-1, 1]:
		var noha := _uzol(panva, "NohaL" if s < 0 else "NohaP", Vector3(s * 0.082, -0.08, 0))
		_caps(noha, 0.066, 0.46, nohavice, Vector3(0, -0.2, 0))
		var kol := _uzol(noha, "Koleno", Vector3(0, -0.42 * vy, 0))
		_caps(kol, 0.056, 0.44, nohavice, Vector3(0, -0.2, 0))
		TV.cy(kol, 0.059, 0.059, 0.035, reflex, Vector3(0, -0.24, 0))
		TV.rb(kol, 0.1, 0.1, 0.25, 0.035, topanka, Vector3(0, -0.42 * vy + 0.04, -0.035))
		TV.bx(kol, Vector3(0.102, 0.022, 0.255), podrazka, Vector3(0, -0.42 * vy - 0.005, -0.035))
	# trup: zaoblená bunda s reflexnými pásmi, zips, náprsné vrecko, nášivka
	var trup := _uzol(panva, "Trup", Vector3(0, 0.07, 0))
	var pr := _profil_trupu(zena)
	TV.lathe(trup, pr, bunda, Vector3.ZERO).scale = Vector3(1, 1, hlbka)
	for yy in [0.12, 0.25]:
		var rr := _polomer(pr, yy) + 0.003
		TV.cy(trup, rr, rr, 0.03, reflex, Vector3(0, yy, 0), Vector3.ZERO, 28).scale = Vector3(1, 1, hlbka + 0.008)
	var predok := func(y: float) -> float: return -_polomer(pr, y) * hlbka
	TV.bx(trup, Vector3(0.011, 0.4, 0.008), tmava, Vector3(0, 0.25, predok.call(0.3) - 0.002))
	TV.bx(trup, Vector3(0.075, 0.07, 0.01), bunda, Vector3(-0.075, 0.34, predok.call(0.34) - 0.003))
	TV.bx(trup, Vector3(0.045, 0.045, 0.006), TV.plast(0xf1d220, 0.4), Vector3(0.075, 0.35, predok.call(0.35) - 0.002))
	TV.cy(trup, 0.064, 0.056, 0.05, bunda, Vector3(0, 0.475, 0)).scale = Vector3(1, 1, 0.9)
	TV.cy(trup, 0.044, 0.044, 0.08, koza, Vector3(0, 0.5, 0))
	# hlava (oči asi 1,65 m nad zemou – ako kamera hráča)
	var hlava := _uzol(trup, "Hlava", Vector3(0, 0.52, 0))
	_hlava(hlava, v, koza, vlasy, tmava, zena)
	# ruky: rameno, nadlaktie, lakeť, predlaktie, manžeta, rukavica
	for s in [-1, 1]:
		var ruka := _uzol(trup, "RukaL" if s < 0 else "RukaP", Vector3(s * ram, 0.42, 0))
		ruka.rotation.z = s * 0.06
		_gula(ruka, 0.056, bunda, Vector3(0, 0.0, 0))
		_caps(ruka, 0.047, 0.31, bunda, Vector3(0, -0.15, 0))
		TV.cy(ruka, 0.05, 0.05, 0.03, reflex, Vector3(0, -0.19, 0))
		var laket := _uzol(ruka, "Laket", Vector3(0, -0.29, 0))
		laket.rotation.x = 0.12
		_caps(laket, 0.042, 0.27, bunda, Vector3(0, -0.12, 0))
		TV.cy(laket, 0.04, 0.043, 0.045, tmava, Vector3(0, -0.245, 0))
		TV.rb(laket, 0.062, 0.095, 0.04, 0.018, rukavica, Vector3(0, -0.305, 0))
		TV.rb(laket, 0.022, 0.048, 0.022, 0.01, rukavica, Vector3(-s * 0.036, -0.285, -0.012))
		if s > 0:
			_uzol(laket, "Ruka", Vector3(0, -0.33, -0.03))
	return g


static func _hlava(h: Node3D, v: Dictionary, koza: Material, vlasy: Material, tmava: Material, zena: bool) -> void:
	var ucs := int(v["ucs"])
	var brada := int(v["brada"])
	_gula(h, 0.1, koza, Vector3(0, 0.11, 0), Vector3(1.0, 1.1 if not zena else 1.07, 1.06))
	for s in [-1, 1]:
		_gula(h, 0.025, koza, Vector3(s * 0.102, 0.105, 0.005), Vector3(0.45, 1.0, 0.75))
		_gula(h, 0.0175, TV.mat(0xf6f4ef, 0.3), Vector3(s * 0.036, 0.126, -0.094))
		_gula(h, 0.0105, TV.mat(0x2b2118, 0.25), Vector3(s * 0.036, 0.126, -0.105))
		TV.bx(h, Vector3(0.04, 0.0085, 0.012), vlasy, Vector3(s * 0.037, 0.153, -0.094)).rotation.z = s * -0.08
	_gula(h, 0.019, koza, Vector3(0, 0.1, -0.104), Vector3(0.75, 1.15, 1.0))
	if zena:
		for s in [-1, 1]:
			TV.bx(h, Vector3(0.036, 0.005, 0.008), tmava, Vector3(s * 0.036, 0.139, -0.104)).rotation.z = s * -0.12
	TV.bx(h, Vector3(0.042, 0.009 if zena else 0.0075, 0.01), TV.mat(0xb2565a if zena else 0x8a4a42, 0.45), Vector3(0, 0.058, -0.097 if brada < 3 else -0.112))
	# účes (vlasy vidno spod prilby vzadu a po bokoch)
	if ucs != 6:
		var hrubka := 0.108 if ucs == 1 else 0.112
		var dole := 0.85
		if ucs == 2:
			dole = 1.18
		elif ucs == 3:
			dole = 1.05
		_gula(h, hrubka, vlasy, Vector3(0, 0.12 if ucs != 2 else 0.1, 0.006), Vector3(1.03, 1.0, dole), true, Vector3(PI / 2, 0, 0))
		_gula(h, hrubka, vlasy, Vector3(0, 0.13, 0.0), Vector3(1.03, 0.9, 1.05), true)
		if ucs == 2:
			for s in [-1, 1]:
				TV.rb(h, 0.03, 0.12, 0.1, 0.014, vlasy, Vector3(s * 0.1, 0.07, 0.0))
		elif ucs == 3:
			TV.rb(h, 0.19, 0.3, 0.055, 0.025, vlasy, Vector3(0, -0.04, 0.12))
		elif ucs == 4:
			# vrkoč spoza pravého ucha cez rameno dopredu na hruď
			var body := [Vector3(0.075, 0.06, 0.06), Vector3(0.1, -0.03, 0.03), Vector3(0.11, -0.1, -0.03), Vector3(0.108, -0.15, -0.1), Vector3(0.1, -0.22, -0.125), Vector3(0.095, -0.3, -0.128)]
			for i in range(body.size() - 1):
				for j in 3:
					var q: Vector3 = body[i].lerp(body[i + 1], j / 3.0)
					_gula(h, 0.027 - (i * 3 + j) * 0.0008, vlasy, q, Vector3(1.0, 0.85, 1.0))
			TV.cy(h, 0.015, 0.015, 0.02, TV.plast(0xc8372d, 0.5), body[5] + Vector3(0, -0.012, 0))
			_gula(h, 0.016, vlasy, body[5] + Vector3(0, -0.035, 0), Vector3(1.0, 1.4, 1.0))
		elif ucs == 5:
			_caps(h, 0.036, 0.22, vlasy, Vector3(0, 0.0, 0.15), Vector3(-0.45, 0, 0))
			TV.cy(h, 0.03, 0.03, 0.02, TV.plast(0x2f6fd6, 0.5), Vector3(0, 0.095, 0.105), Vector3(-0.45, 0, 0))
	# brada a fúzy
	if brada == 1:
		var st := StandardMaterial3D.new()
		st.albedo_color = Color.hex((VLASY[int(v["fv"])] << 8) | 0x60)
		st.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		st.roughness = 0.9
		_gula(h, 0.108, st, Vector3(0, 0.1, -0.002), Vector3(1.01, 1.0, 1.02), true, Vector3(PI, 0, 0))
	elif brada == 2:
		TV.rb(h, 0.06, 0.016, 0.022, 0.007, vlasy, Vector3(0, 0.074, -0.104))
	elif brada == 3:
		_gula(h, 0.111, vlasy, Vector3(0, 0.105, -0.002), Vector3(1.0, 1.05, 1.04), true, Vector3(PI, 0, 0))
		TV.rb(h, 0.07, 0.018, 0.024, 0.008, vlasy, Vector3(0, 0.074, -0.108))
	# okuliare
	if bool(v.get("okuliare", false)):
		var ram := TV.mat(0x1c1c1e, 0.35)
		for s in [-1, 1]:
			var tm := TorusMesh.new()
			tm.inner_radius = 0.016
			tm.outer_radius = 0.0205
			tm.rings = 18
			tm.ring_segments = 6
			TV.mi(h, tm, ram, Vector3(s * 0.037, 0.126, -0.112), Vector3(PI / 2, 0, 0))
			TV.bx(h, Vector3(0.004, 0.004, 0.11), ram, Vector3(s * 0.1, 0.13, -0.06))
		TV.bx(h, Vector3(0.016, 0.004, 0.004), ram, Vector3(0, 0.13, -0.112))
	# prilba s čelovkou
	var pm := TV.plast(PRILBY[int(v["prilba"])], 0.35)
	_gula(h, 0.13, pm, Vector3(0, 0.15, 0.0), Vector3(1.0, 0.92, 1.1), true)
	var strecha := TV.cy(h, 0.142, 0.142, 0.012, pm, Vector3(0, 0.152, -0.018))
	strecha.scale = Vector3(1.0, 1.0, 1.18)
	TV.rb(h, 0.03, 0.028, 0.25, 0.012, pm, Vector3(0, 0.265, 0.0))
	TV.cy(h, 0.1315, 0.1315, 0.022, tmava, Vector3(0, 0.168, 0.0)).scale = Vector3(1.0, 1.0, 1.1)
	TV.rb(h, 0.05, 0.034, 0.03, 0.01, tmava, Vector3(0, 0.19, -0.148))
	var sk := StandardMaterial3D.new()
	sk.albedo_color = Color.hex(0xfff3d6ff)
	sk.emission_enabled = true
	sk.emission = Color.hex(0xfff0c8ff)
	sk.emission_energy_multiplier = 1.6
	TV.cy(h, 0.012, 0.012, 0.006, sk, Vector3(0, 0.19, -0.164), Vector3(PI / 2, 0, 0))


## Úkony postavy kamaráta: ako dlho trvajú (s).
const UKONY_POSTAVY := {"siahni": 0.45, "zober": 0.8, "montuj": 1.12, "vypinac": 0.44, "otvor": 0.95, "suplik": 0.85, "kabel_chyt": 0.55, "kabel": 0.95, "zasah": 0.85, "lampa": 0.6}


## Kamarát začal úkon – postava ho zahrá rukami (a pri zdvíhaní sa zohne).
static func ukon(g: Node3D, druh: String) -> void:
	if UKONY_POSTAVY.has(druh):
		g.set_meta("ukon", druh)
		g.set_meta("ukon_t", 0.0)


## Pohyb postavy: chôdza podľa rýchlosti (m/s), ruka s predmetom vpredu, hlava podľa sklonu pohľadu.
static func animuj(g: Node3D, dt: float, rychlost: float, drzi: bool, sklon := 0.0, cup := 0.0) -> void:
	var u = g.get_meta("uzly") if g.has_meta("uzly") else null
	if u == null:
		u = {}
		for n in ["Panva", "Trup", "Hlava", "NohaL", "NohaP", "RukaL", "RukaP"]:
			u[n] = g.find_child(n, true, false)
		u["KolenoL"] = u["NohaL"].get_node("Koleno")
		u["KolenoP"] = u["NohaP"].get_node("Koleno")
		u["LaketL"] = u["RukaL"].get_node("Laket")
		u["LaketP"] = u["RukaP"].get_node("Laket")
		g.set_meta("uzly", u)
	var amp: float = g.get_meta("amp", 0.0)
	amp = lerp(amp, clamp(rychlost / 2.6, 0.0, 1.0), min(1.0, dt * 8.0))
	var f: float = g.get_meta("faza", 0.0) + dt * (1.6 + rychlost * 3.4)
	var t: float = g.get_meta("cas", 0.0) + dt
	g.set_meta("amp", amp)
	g.set_meta("faza", f)
	g.set_meta("cas", t)
	var s := sin(f)
	# podrep (kamarát drží Čupnúť): stehná dopredu, kolená ohnuté, panva nižšie, trup naklonený
	var c: float = lerp(float(g.get_meta("cup_s", 0.0)), clamp(cup, 0.0, 1.0), min(1.0, dt * 6.0))
	g.set_meta("cup_s", c)
	var ka := amp * (1.0 - 0.7 * c)   # v podrepe drobné kroky
	u["NohaL"].rotation.x = lerp(s * 0.55 * amp, 1.5 + s * 0.2 * ka, c)
	u["NohaP"].rotation.x = lerp(-s * 0.55 * amp, 1.5 - s * 0.2 * ka, c)
	u["KolenoL"].rotation.x = lerp(-max(0.0, -cos(f)) * 0.85 * amp, -1.85, c)
	u["KolenoP"].rotation.x = lerp(-max(0.0, cos(f)) * 0.85 * amp, -1.85, c)
	u["RukaL"].rotation.x = lerp(-s * 0.45 * amp, 0.75, c)
	u["LaketL"].rotation.x = lerp(0.12 + 0.25 * amp, 0.45, c)
	var cr: float = 0.7 if drzi else lerp(s * 0.45 * amp, 0.75, c)
	u["RukaP"].rotation.x = lerp_angle(u["RukaP"].rotation.x, cr, min(1.0, dt * 10.0))
	u["LaketP"].rotation.x = 0.55 if drzi else lerp(0.12 + 0.25 * amp, 0.45, c)
	_ukon_postavy(g, u, dt, sklon)
	var y0: float = float(u["Panva"].get_meta("y0"))
	u["Panva"].position.y = y0 + absf(cos(f)) * 0.022 * ka - 0.36 * (y0 / 0.95) * c
	# dýchanie v stoji, mierny náklon dopredu pri chôdzi a hlava podľa pohľadu (kladný sklon = hore)
	u["Trup"].rotation.x = sin(t * 1.7) * 0.012 * (1.0 - amp) - 0.04 * amp - 0.45 * c + float(g.get_meta("ukon_trup", 0.0))
	u["Hlava"].rotation.x = lerp_angle(u["Hlava"].rotation.x, clamp(sklon * 0.7, -0.55, 0.55) + 0.4 * c, min(1.0, dt * 8.0))
	if g.has_meta("menovka"):
		var m: Node3D = g.get_meta("menovka")
		if is_instance_valid(m):
			m.position.y = 2.02 - 0.42 * c


## Ruky (a trup) počas úkonu: rýchlo k cieľu, chvíľu tam, plynulo späť.
static func _ukon_postavy(g: Node3D, u: Dictionary, dt: float, sklon: float) -> void:
	var druh: String = g.get_meta("ukon", "")
	if druh == "":
		g.set_meta("ukon_trup", 0.0)
		return
	var t: float = float(g.get_meta("ukon_t", 0.0)) + dt
	var dl: float = UKONY_POSTAVY.get(druh, 0.6)
	if t >= dl:
		g.set_meta("ukon", "")
		g.set_meta("ukon_trup", 0.0)
		return
	g.set_meta("ukon_t", t)
	var x := t / dl
	var e := smoothstep(0.0, 0.28, x) * (1.0 - smoothstep(0.7, 1.0, x))
	# ruka mieri tam, kam sa kamarát pozerá (sklon pohľadu)
	var ruka_vpred: float = 1.35 + clampf(sklon, -0.8, 0.6) * 0.8
	match druh:
		"zober":
			u["RukaP"].rotation.x = lerp(float(u["RukaP"].rotation.x), 0.75, e)
			u["LaketP"].rotation.x = lerp(float(u["LaketP"].rotation.x), 0.15, e)
			g.set_meta("ukon_trup", -0.42 * e)
		"montuj":
			u["RukaP"].rotation.x = lerp(float(u["RukaP"].rotation.x), ruka_vpred, e)
			u["LaketP"].rotation.x = lerp(float(u["LaketP"].rotation.x), 0.35, e)
			u["RukaP"].rotation.z = sin(t * TAU / 0.14) * 0.25 * e if t > 0.29 and t < 0.85 else 0.0
			u["RukaL"].rotation.x = lerp(float(u["RukaL"].rotation.x), ruka_vpred + 0.1, e)
			u["LaketL"].rotation.x = lerp(float(u["LaketL"].rotation.x), 0.1, e)
		"vypinac", "siahni", "kabel_chyt", "kabel":
			var r: Node3D = u["RukaL"] if druh.begins_with("kabel") else u["RukaP"]
			var l: Node3D = u["LaketL"] if druh.begins_with("kabel") else u["LaketP"]
			r.rotation.x = lerp(float(r.rotation.x), ruka_vpred, e)
			l.rotation.x = lerp(float(l.rotation.x), 0.12, e)
		"otvor", "suplik":
			var hore := 1.0 + 0.7 * smoothstep(0.35, 0.7, x) if druh == "otvor" else 1.0
			for n in ["RukaP", "RukaL"]:
				u[n].rotation.x = lerp(float(u[n].rotation.x), hore, e)
			for n in ["LaketP", "LaketL"]:
				u[n].rotation.x = lerp(float(u[n].rotation.x), 0.3, e)
			g.set_meta("ukon_trup", -0.25 * e)
		"zasah":
			var tr := sin(t * 70.0) * 0.12 * (1.0 - x)
			for n in ["RukaP", "RukaL"]:
				u[n].rotation.x = lerp(float(u[n].rotation.x), -0.35 + tr, e)
			g.set_meta("ukon_trup", 0.12 * e + tr * 0.3)
		"lampa":
			u["RukaL"].rotation.x = lerp(float(u["RukaL"].rotation.x), 2.7, e)
			u["LaketL"].rotation.x = lerp(float(u["LaketL"].rotation.x), 1.7, e)
