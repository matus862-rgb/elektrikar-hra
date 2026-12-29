extends RefCounted
## Realistická postava z MakeHuman (CC0): kostra so skinom z balíka (modely/clovek_X.glb)
## sa nasadí na procedurálnu postavu z postava.gd. Procedurálne uzly (Panva, Trup, Hlava,
## Ruka, Lakeť, Noha, Koleno) ďalej riadi postava.gd (chôdza, úkony, podrep) – ich siete sa
## len skryjú a ich pohyb sa každú snímku prenesie na kosti modelu.

const VIECKO_UHOL := -0.12
const VIECKO_POSUN := Vector3(0, -0.0078, -0.0008)
const OBOCIE_POSUN := Vector3(0, -0.0014, 0.0015)
static var zavri_oci := "--zavri_oci" in OS.get_cmdline_user_args()   # skúška: postavy držia oči zatvorené
const PRAVA := {"Ruka": "hand_r", "RukaDrz": "hand_l"}
const Z := preload("res://skripty/zdroje.gd")
## Paleta z postava.gd (pleť, vlasy, bundy, tričká) – kópia, aby skripty neboli previazané dokola.
const PLET := [0xf3d3bf, 0xe2b598, 0xc98f6b, 0x9b6646, 0x65412c, 0xf8e3d6, 0xd9a77e]
const VLASY := [0x2a1d16, 0x5b3b22, 0x8c5c33, 0xcfa75c, 0xb4532c, 0x9b9b9b, 0x141414, 0xe6dcc4]
const BUNDY := [0x2e5aa8, 0xe2691f, 0x3e6e3a, 0x4b5058, 0xb02b2b, 0x6b40a3, 0x233350, 0xc79a2e]
const TRICKA := [0xe9e7e2, 0x2d3038, 0x8c2330, 0x3b6290, 0x5d6d3b, 0xd8902f, 0x9aa3ad]
const NOHAVICE := 0x3a3d42
const HRAC_VYSKY := [0.95, 1.0, 1.05]
const NEUTRAL := 0.85


## Obočie drží na hlave, nie na viečkach – inak by sa pri žmurknutí spodný okraj stiahol
## a obočie by na okamih zhrublo. Stačí prepojiť väzby viečok v koži (Skin) na kosť hlavy.
static func _obocie_na_hlavu(model: Node3D) -> void:
	for mi in model.find_children("Obocie*", "MeshInstance3D", true, false):
		var sk: Skin = mi.skin
		if sk == null:
			continue
		var hl := -1
		for i in sk.get_bind_count():
			if str(sk.get_bind_name(i)) == "head":
				hl = i
		if hl < 0:
			continue
		sk = sk.duplicate()
		for i in sk.get_bind_count():
			if str(sk.get_bind_name(i)).begins_with("viecko"):
				sk.set_bind_name(i, sk.get_bind_name(hl))
				sk.set_bind_bone(i, sk.get_bind_bone(hl))
				sk.set_bind_pose(i, sk.get_bind_pose(hl))
		mi.skin = sk


## Nasadí model na procedurálnu postavu g. Vráti false, ak model nemá kostru.
static func nasad(g: Node3D, model: Node3D) -> bool:
	var sk: Skeleton3D = null
	for s in model.find_children("*", "Skeleton3D", true, false):
		sk = s
		break
	if sk == null:
		return false
	# procedurálne siete preč (uzly zostávajú – riadi ich animácia a držia predmety)
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).queue_free()
	g.add_child(model)
	model.name = "MH"
	var u := {}
	for n in ["Panva", "Trup", "Hlava", "NohaL", "NohaP", "RukaL", "RukaP"]:
		u[n] = g.find_child(n, true, false)
	u["KolenoL"] = u["NohaL"].get_node("Koleno")
	u["KolenoP"] = u["NohaP"].get_node("Koleno")
	u["LaketL"] = u["RukaL"].get_node("Laket")
	u["LaketP"] = u["RukaP"].get_node("Laket")
	# pokoj procedurálnej postavy = všetky uzly bez rotácie (animácia nastavuje rotácie priamo)
	var rest := {}
	for k in u:
		rest[k] = Basis.IDENTITY
	var b := {}
	for i in sk.get_bone_count():
		b[sk.get_bone_name(i)] = i
	_obocie_na_hlavu(model)
	# polohy kostí v pokoji (rotácie kostí sú v pokoji nulové)
	var poz := {}
	for nm in b:
		poz[nm] = sk.get_bone_global_rest(b[nm]).origin
	var korekcie := {}
	for strana in [["L", "_l"], ["P", "_r"]]:
		var s: String = strana[0]
		var x: String = strana[1]
		# MakeHuman stojí v polohe A (ruky šikmo dolu) – korekcia otočí kosti do pokoja procedurálnej postavy
		var hore: Vector3 = (poz["lowerarm" + x] - poz["upperarm" + x]).normalized()
		var dole: Vector3 = (poz["hand" + x] - poz["lowerarm" + x]).normalized()
		var c_hore := _obluk(hore, -(rest["Ruka" + s] as Basis).y)
		var c_dole := _obluk(c_hore * dole, -(rest["Laket" + s] as Basis).y) * c_hore
		korekcie["upperarm" + x] = c_hore
		korekcie["lowerarm" + x] = c_dole
		var st: Vector3 = (poz["calf" + x] - poz["thigh" + x]).normalized()
		var lyt: Vector3 = (poz["foot" + x] - poz["calf" + x]).normalized()
		var c_st := _obluk(st, -(rest["Noha" + s] as Basis).y)
		korekcie["thigh" + x] = c_st
		korekcie["calf" + x] = _obluk(c_st * lyt, -(rest["Koleno" + s] as Basis).y) * c_st
	# uvoľnená ruka: prsty mierne pokrčené k dlani (v polohe A dlaň hľadí dolu)
	var prsty := {}
	for x in ["_l", "_r"]:
		for f in ["index", "middle", "ring", "pinky"]:
			for c in [1, 2, 3]:
				var nm: String = "%s_0%d%s" % [f, c, x]
				var dalsi: String = "%s_0%d%s" % [f, c + 1, x] if c < 3 else ""
				if not b.has(nm):
					continue
				var smer: Vector3 = ((poz[dalsi] if dalsi != "" and b.has(dalsi) else poz[nm] + (poz[nm] - poz["%s_0%d%s" % [f, c - 1, x]])) - poz[nm]).normalized()
				var os := smer.cross(Vector3.DOWN).normalized()
				if os.length() < 0.5:
					continue
				prsty[b[nm]] = Quaternion(os, [0.0, 0.3, 0.45, 0.3][c] + (0.06 if f == "pinky" or f == "ring" else 0.0))
		var palec: String = "thumb_02" + x
		if b.has(palec) and b.has("thumb_03" + x):
			var smer2: Vector3 = (poz["thumb_03" + x] - poz[palec]).normalized()
			var os2 := smer2.cross(Vector3.DOWN).normalized()
			if os2.length() > 0.5:
				prsty[b[palec]] = Quaternion(os2, 0.25)
	var data := {"sk": sk, "u": u, "rest": rest, "b": b, "kor": korekcie, "prsty": prsty,
		"panva0": _model_t(g, u["Panva"]).origin, "pelvis0": sk.get_bone_rest(b["pelvis"]).origin,
		"mierka": poz["pelvis"].y / maxf(_model_t(g, u["Panva"]).origin.y, 0.1)}
	g.set_meta("mh", data)
	prenes(g)
	return true


static func _model_t(g: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var x: Node = n
	while x != null and x != g:
		if x is Node3D:
			t = (x as Node3D).transform * t
		x = x.get_parent()
	return t


static func _obluk(a: Vector3, b: Vector3) -> Basis:
	return Basis(Quaternion(a.normalized(), b.normalized()))


## Prenesie pohyb procedurálnych uzlov na kosti modelu (volá postava.gd po animácii).
static func prenes(g: Node3D) -> void:
	var d: Dictionary = g.get_meta("mh")
	if not is_instance_valid(d["sk"]):
		return
	var sk: Skeleton3D = d["sk"]
	var u: Dictionary = d["u"]
	var rest: Dictionary = d["rest"]
	var b: Dictionary = d["b"]
	var kor: Dictionary = d["kor"]
	var D := {}
	for k in u:
		D[k] = _model_t(g, u[k]).basis.orthonormalized() * (rest[k] as Basis).inverse()
	var glob := {}   # želaná globálna rotácia kostí (v priestore modelu)
	var dp: Basis = D["Panva"]
	glob["pelvis"] = dp
	var rel: Quaternion = Quaternion(dp.inverse() * (D["Trup"] as Basis))
	var vahy := {"spine_01": 0.35, "spine_02": 0.7, "spine_03": 1.0}
	for nm in vahy:
		glob[nm] = dp * Basis(Quaternion.IDENTITY.slerp(rel, vahy[nm]))
	glob["head"] = D["Hlava"]
	glob["neck_01"] = Basis((Quaternion(glob["spine_03"]).slerp(Quaternion(D["Hlava"]), 0.5)))
	for strana in [["L", "_l"], ["P", "_r"]]:
		var s: String = strana[0]
		var x: String = strana[1]
		glob["clavicle" + x] = glob["spine_03"]
		glob["upperarm" + x] = (D["Ruka" + s] as Basis) * (kor["upperarm" + x] as Basis)
		glob["lowerarm" + x] = (D["Laket" + s] as Basis) * (kor["lowerarm" + x] as Basis)
		glob["hand" + x] = glob["lowerarm" + x]
		glob["thigh" + x] = (D["Noha" + s] as Basis) * (kor["thigh" + x] as Basis)
		glob["calf" + x] = (D["Koleno" + s] as Basis) * (kor["calf" + x] as Basis)
		glob["foot" + x] = glob["calf" + x]
	# ruky: najprv postoj (zložené ruky, barle), potom držaná vec – predlaktie a dlaň sa natočia,
	# prsty sa zovrú; každá ruka má váhu „w“ (pri odkladaní a gestách klesá k 0)
	var drz: Dictionary = d.get("drz", {})
	var prsty: Dictionary = d["prsty"]
	var kopia := false
	for vrstva in [d.get("postoj", {}), d.get("tlesk", {}), drz]:
		if (vrstva as Dictionary).is_empty():
			continue
		for x in vrstva["ruky"]:
			var r: Dictionary = vrstva["ruky"][x]
			var w: float = float(r.get("w", 1.0)) * float(vrstva.get("w", 1.0))
			if w < 0.005:
				continue
			if not kopia:
				prsty = prsty.duplicate()
				kopia = true
			var zov: Dictionary = r["zov"]
			for i in zov:
				prsty[i] = zov[i] if w > 0.999 else (prsty.get(i, Quaternion.IDENTITY) as Quaternion).slerp(zov[i], w)
			if not r.has("hore"):
				continue   # visiaca ruka (lampáš): len zovreté prsty
			var smer: Vector3 = r.get("ciel", Vector3.UP)
			var G: Basis = glob["lowerarm" + x]
			var os: Vector3 = (G * (r["os"] as Vector3)).normalized()
			var ciel := smer - os * os.dot(smer)
			var ma: Vector3 = G * (r["hore"] as Vector3)
			ma -= os * ma.dot(os)
			if ciel.length() > 0.25 and ma.length() > 0.1:
				var uhol := ma.signed_angle_to(ciel, os) * w
				glob["lowerarm" + x] = Basis(os, uhol * 0.45) * G
				var gr: Basis = Basis(os, uhol) * G
				# zápästie dorovná zvyšok (najviac „zap“ rad), nech vec nestojí nakrivo
				var q := Quaternion((gr * (r["hore"] as Vector3)).normalized(), smer)
				var qu := q.get_angle()
				if qu > 0.001:
					gr = Basis(Quaternion.IDENTITY.slerp(q, minf(1.0, float(r.get("zap", 0.6)) / qu) * w)) * gr
				glob["hand" + x] = gr
	# lokálne rotácie: G_rodič⁻¹ · G (pokojové rotácie kostí sú nulové)
	var hotove := {}
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		var p := sk.get_bone_parent(i)
		var gp: Basis = hotove.get(p, Basis.IDENTITY) if p >= 0 else Basis.IDENTITY
		var gb: Basis = glob.get(nm, gp)
		if prsty.has(i):
			gb = gp * Basis(prsty[i])
		hotove[i] = gb
		sk.set_bone_pose_rotation(i, Quaternion((gp.inverse() * gb).orthonormalized()))
	# žmurkanie: každé 2 – 6 s sa viečka na chvíľu zatvoria
	if b.has("viecko_l"):
		var t: float = float(g.get_meta("cas", 0.0))
		var dalsie: float = float(g.get_meta("mh_zmurk", 0.0))
		if dalsie == 0.0:
			dalsie = t + randf_range(1.0, 4.0)
			g.set_meta("mh_zmurk", dalsie)
		var x := (t - dalsie) / 0.16
		var zav := 0.0
		if x >= 0.0 and x <= 1.0:
			zav = sin(x * PI)
		elif x > 1.0:
			g.set_meta("mh_zmurk", t + randf_range(2.0, 6.0))
		if zavri_oci:
			zav = 1.0
		for vk in ["viecko_l", "viecko_r"]:
			# viečko sa po oku zosunie nadol a len málo sa natočí: keby sa otáčalo celé, koža pod
			# obočím by sa odvrátila od svetla a oči by pri žmurknutí na okamih sčerneli
			var bi: int = b[vk]
			sk.set_bone_pose_rotation(bi, Quaternion(Vector3.RIGHT, VIECKO_UHOL * zav))
			sk.set_bone_pose_position(bi, sk.get_bone_rest(bi).origin + VIECKO_POSUN * zav)
		# koža pod obočím sa pri zatvorení oka trochu stiahne – obočie ide s ňou, aby nevystúpilo
		if not sk.has_meta("obocie"):
			var ob0 := sk.find_child("Obocie*", true, false)
			sk.set_meta("obocie", ob0 if ob0 else false)
		var ob = sk.get_meta("obocie")
		if ob is Node3D and is_instance_valid(ob):
			ob.position = OBOCIE_POSUN * zav
	# sánka pri reči
	if b.has("jaw"):
		var otv: float = float(g.get_meta("mh_usta", 0.0))
		sk.set_bone_pose_rotation(b["jaw"], Quaternion(Vector3.RIGHT, -0.1 * otv))
	# panva: výška (chôdza, podrep) v mierke modelu
	var dpos: Vector3 = _model_t(g, u["Panva"]).origin - (d["panva0"] as Vector3)
	sk.set_bone_pose_position(b["pelvis"], (d["pelvis0"] as Vector3) + dpos * float(d["mierka"]))
	# veľká vec v oboch rukách: visí medzi dlaňami, rovno pred telom
	if drz.has("obe") and is_instance_valid(drz["obe"]):
		var st := Vector3.ZERO
		var dl: Array = []
		for x in drz["ruky"]:
			dl.append(_model_t(g, sk) * (sk.get_bone_global_pose(b["hand" + x]) * (drz["ruky"][x]["dlan"] as Vector3)))
		st = ((dl[0] as Vector3) + (dl[1] as Vector3)) * 0.5
		var rozdiel: float = absf((dl[0] as Vector3).x - (dl[1] as Vector3).x) - float(drz["sirka"])
		g.set_meta("obe_uhol", clampf(float(g.get_meta("obe_uhol", 0.0)) + rozdiel * 0.5, -0.3, 0.7))
		(drz["obe"] as Node3D).position = st
	# úchyty predmetov v rukách na skutočné dlane modelu
	if not sk.is_inside_tree():
		return
	for meno in PRAVA:
		var h := g.find_child(meno, true, false) as Node3D
		if h == null or not h.is_inside_tree():
			continue
		var kost: int = b.get(PRAVA[meno], -1)
		var stred: int = b.get(str(PRAVA[meno]).replace("hand", "middle_01"), -1)
		if kost < 0 or stred < 0:
			continue
		var xs: String = str(PRAVA[meno]).trim_prefix("hand")
		if not drz.is_empty() and (drz["ruky"] as Dictionary).has(xs) and (drz["ruky"][xs] as Dictionary).has("bod"):
			h.global_position = sk.global_transform * (sk.get_bone_global_pose(kost) * (drz["ruky"][xs]["bod"] as Vector3))
			continue
		var a := sk.global_transform * sk.get_bone_global_pose(kost).origin
		var c := sk.global_transform * sk.get_bone_global_pose(stred).origin
		h.global_position = a.lerp(c, 0.7)


## Veľké veci sa nosia v oboch rukách (mierku určí šírka medzi dlaňami a výška, nech nezakryjú tvár).
const OBOMA := ["boiler", "stove", "motor", "ledp"]


## Dá postave do ruky vec t ("" = nič): skúšačku do päste palcom hore, malé veci na dlaň,
## veľké do oboch rúk pred telo. Vráti false, ak postava nemá realistický model.
static func drz_vec(g: Node3D, t: String, it: Dictionary) -> bool:
	if not g.has_meta("mh"):
		return false
	var d: Dictionary = g.get_meta("mh")
	if not is_instance_valid(d["sk"]):
		return false
	var sk: Skeleton3D = d["sk"]
	for n in (d.get("drz", {}) as Dictionary).get("uzly", []):
		if is_instance_valid(n):
			(n as Node).queue_free()
	d["drz"] = {}
	g.set_meta("drz_obe", false)
	g.set_meta("obe_uhol", 0.0)
	if t == "":
		return true
	var RK = load("res://skripty/ruky.gd")
	var o: Node3D = load("res://skripty/predmety.gd").vytvor(t, it)
	var obe: bool = t in OBOMA
	var ruky := {}
	var uzly: Array = []
	var u: Dictionary = RK.UCHOP.get(t, {})
	var pest: bool = u.has("os")
	for x in (["_r", "_l"] if obe else ["_r"]):
		var r := _ruka_os(sk, d["b"], x)
		var stisk: float = 0.12 if obe else (float(u.get("stisk", 0.85)) if pest else 0.3)
		r["zov"] = _zovri(r, stisk)
		r["hore"] = r["L"] if obe or pest else r["D"]
		r["dlan"] = (r["kost0"] as Vector3) - (r["F"] as Vector3) * 0.03 + (r["D"] as Vector3) * 0.022
		ruky[x] = r
	d["drz"] = {"ruky": ruky, "uzly": uzly}
	if obe:
		var n := Node3D.new()
		n.name = "VecOboma"
		g.add_child(n)
		n.add_child(o)
		uzly.append(n)
		if t == "ledp":
			o.rotation = Vector3(PI / 2, PI, 0)
		else:
			o.rotation = Vector3(0, PI, 0)
		var bb: AABB = Transform3D(o.basis, Vector3.ZERO) * (RK._aabb_lok(o) as AABB)
		var m: float = minf(minf(0.33 / maxf(bb.size.x, 0.05), 0.8), 0.5 / maxf(bb.size.y, 0.05))
		o.basis = o.basis.scaled(Vector3.ONE * m)
		# stred veci medzi dlane, ťažisko trochu nad nimi, zadná strana kúsok od brucha
		var c := bb.get_center() * m
		o.position = Vector3(-c.x, -c.y + bb.size.y * m * 0.18, -c.z - maxf(0.0, bb.size.z * m * 0.5 - 0.16))
		(d["drz"] as Dictionary)["obe"] = n
		(d["drz"] as Dictionary)["sirka"] = bb.size.x * m
		g.set_meta("drz_obe", true)
		return true
	var rp: Dictionary = ruky["_r"]
	var ba := BoneAttachment3D.new()
	ba.bone_name = "hand_r"
	sk.add_child(ba)
	uzly.append(ba)
	# osi úchopu ako pri vlastných rukách: X vpravo, Y chrbát ruky, Z od prstov k lakťu
	var uch := Node3D.new()
	ba.add_child(uch)
	var F: Vector3 = rp["F"]
	var D: Vector3 = rp["D"]
	uch.basis = Basis((-D).cross(-F).normalized(), -D, -F)
	uch.add_child(o)
	if pest:
		var bz: Basis = RK._zarovnaj(u["os"][0], u["os"][1], u["tvar"][0], u["tvar"][1])
		o.basis = bz * Basis().scaled(Vector3.ONE * float(u.get("mierka", 1.0)))
		o.position = -(o.basis * (u["bod"] as Vector3))
		uch.position = (rp["kost0"] as Vector3) + D * (float(u.get("r", 0.012)) + 0.013) - F * 0.004
	else:
		if int((it.get(t, {}) as Dictionary).get("cable", 0)) > 0:
			o.rotation = Vector3(PI / 2, 0, 0)
			o.scale = Vector3.ONE * 0.6
		else:
			RK.velkost_v_ruke(t, o, true)
		RK.poloz_na_dlan(o, Vector3(0, 0, -1), -PI)
		uch.position = (rp["kost0"] as Vector3) - F * 0.035 + D * 0.016
	return true


## Svetlo v ľavej ruke obyvateľa: sviečka stojí na dlani, lampáš visí v zovretej pästi,
## baterka je v pästi (palcom k svetlu), telefón leží v dlani obrazovkou k tvári.
static func drz_svetlo(g: Node3D, druh: String) -> bool:
	if not g.has_meta("mh"):
		return false
	var d: Dictionary = g.get_meta("mh")
	if not is_instance_valid(d["sk"]):
		return false
	var sk: Skeleton3D = d["sk"]
	var r := _ruka_os(sk, d["b"], "_l")
	var F: Vector3 = r["F"]
	var D: Vector3 = r["D"]
	var K: Vector3 = r["kost0"]
	var stisk := 0.3
	match druh:
		"svieca":
			r["hore"] = D
			r["bod"] = K - F * 0.02 + D * 0.02
		"lampas":
			stisk = 1.0
			r["bod"] = K + D * 0.02 - F * 0.004
		"baterka":
			stisk = 0.85
			r["hore"] = r["L"]
			r["zap"] = 0.65
			r["bod"] = K + D * 0.029 - F * 0.004
		"mobil":
			stisk = 0.38
			r["hore"] = D
			r["zap"] = 0.95
			r["bod"] = K + F * 0.012 + D * 0.022
		_:
			return false
	r["zov"] = _zovri(r, stisk)
	r["dlan"] = r["bod"]
	d["drz"] = {"ruky": {"_l": r}, "uzly": [], "w": 1.0}
	return true


## Prirodzený postoj rúk: „vpredu“ (dlane zložené na bruchu), „vzadu“ (za chrbtom), „barle“ (päste
## na rukovätiach). Váhu každej ruky nastavuje volajúci v d["postoj"]["ruky"][x]["w"].
static func postoj_ruk(g: Node3D, druh: String) -> void:
	if not g.has_meta("mh"):
		return
	var d: Dictionary = g.get_meta("mh")
	if not is_instance_valid(d["sk"]):
		return
	var sk: Skeleton3D = d["sk"]
	if not druh in ["vpredu", "vzadu", "barle"]:
		return
	var ruky := {}
	for x in ["_l", "_r"]:
		var r := _ruka_os(sk, d["b"], x)
		match druh:
			"vpredu":
				# dlane k telu, pravá cez ľavú
				r["hore"] = r["D"]
				r["ciel"] = Vector3(0, 0.12, 1).normalized()
				r["zov"] = _zovri(r, 0.3 if x == "_r" else 0.42)
			"vzadu":
				r["hore"] = r["D"]
				r["ciel"] = Vector3(0, 0.25, 1).normalized()
				r["zov"] = _zovri(r, 0.55 if x == "_r" else 0.4)
			"barle":
				r["hore"] = r["L"]
				r["ciel"] = Vector3(0, 0.1, -1).normalized()
				r["zap"] = 0.7
				r["zov"] = _zovri(r, 0.95)
		r["w"] = 0.0
		r["bod"] = (r["kost0"] as Vector3) + (r["D"] as Vector3) * 0.027 - (r["F"] as Vector3) * 0.004
		ruky[x] = r
	d["postoj"] = {"ruky": ruky}
	# tlieskanie: vystreté dlane oproti sebe
	var tl := {}
	for x in ["_l", "_r"]:
		var r := _ruka_os(sk, d["b"], x)
		r["hore"] = r["D"]
		r["ciel"] = Vector3(1.0 if x == "_l" else -1.0, 0, 0)
		r["zap"] = 0.8
		r["zov"] = _zovri(r, 0.1)
		r["w"] = 0.0
		tl[x] = r
	d["tlesk"] = {"ruky": tl}


## Bod v pästi (stred rukoväte) vo svete.
static func past_bod(g: Node3D, x: String) -> Vector3:
	var d: Dictionary = g.get_meta("mh")
	var sk: Skeleton3D = d["sk"]
	return sk.global_transform * (sk.get_bone_global_pose(d["b"]["hand" + x]) * (d["postoj"]["ruky"][x]["bod"] as Vector3))


## Natočenie ľavej dlane vo svete: X = priečne, Y = prsty, Z = z dlane von.
static func dlan_svet(g: Node3D) -> Basis:
	var d: Dictionary = g.get_meta("mh")
	var sk: Skeleton3D = d["sk"]
	var r: Dictionary = (d["drz"] as Dictionary)["ruky"]["_l"]
	var b: Basis = (sk.global_transform.basis * sk.get_bone_global_pose(d["b"]["hand_l"]).basis).orthonormalized()
	var y: Vector3 = b * (r["F"] as Vector3)
	var z: Vector3 = b * (r["D"] as Vector3)
	return Basis(y.cross(z), y, z)


## Súradnice ruky v pokoji modelu: F smer prstov, L od malíčka k ukazováku, D von z dlane.
static func _ruka_os(sk: Skeleton3D, b: Dictionary, x: String) -> Dictionary:
	var p := func(n: String) -> Vector3: return sk.get_bone_global_rest(b[n + x]).origin
	var W: Vector3 = p.call("hand")
	var F: Vector3 = ((p.call("middle_01") as Vector3) - W).normalized()
	var L: Vector3 = ((p.call("index_01") as Vector3) - (p.call("pinky_01") as Vector3)).normalized()
	var D: Vector3 = (L.cross(F) if x == "_r" else F.cross(L)).normalized()
	D = (D - F * F.dot(D)).normalized()
	var prsty: Array = []
	for f in ["index", "middle", "ring", "pinky"]:
		var smer: Vector3 = ((p.call(f + "_02") as Vector3) - (p.call(f + "_01") as Vector3)).normalized()
		prsty.append({"b": [b[f + "_01" + x], b[f + "_02" + x], b[f + "_03" + x]], "os": smer.cross(D).normalized()})
	var t3: Vector3 = p.call("thumb_03")
	var tsmer: Vector3 = (t3 - (p.call("thumb_02") as Vector3)).normalized()
	return {"F": F, "L": L, "D": D, "os": (W - (p.call("lowerarm") as Vector3)).normalized(), "prsty": prsty,
		"palec": [b["thumb_01" + x], b["thumb_02" + x], b["thumb_03" + x]],
		"pos": tsmer.cross((-L * 0.75 + D * 0.65).normalized()).normalized(),
		"opoz": signf(F.cross(t3 - (p.call("thumb_01") as Vector3)).dot(D)),
		"kost0": ((p.call("index_01") as Vector3) + (p.call("pinky_01") as Vector3)) * 0.5 - W}


## Zovretie prstov f (0 = rovné, 1 = päsť) – rovnaké uhly ako vlastné ruky hráča.
static func _zovri(r: Dictionary, f: float) -> Dictionary:
	var zov := {}
	for k in 4:
		var pr: Dictionary = r["prsty"][k]
		var uhly := [f + k * 0.04 * f, 1.3 * f, 0.9 * f]
		for c in 3:
			zov[pr["b"][c]] = Quaternion(pr["os"], uhly[c] * 0.92)
	zov[r["palec"][0]] = Quaternion(r["F"], float(r["opoz"]) * (0.05 + 0.22 * f))
	zov[r["palec"][1]] = Quaternion(r["pos"], 0.05 + 0.5 * f)
	zov[r["palec"][2]] = Quaternion(r["pos"], 0.05 + 0.55 * f)
	return zov


## Svetový bod medzi očami modelu (na zamierenie kamery pri rozhovore), alebo INF.
static func hlava_bod(g: Node3D) -> Vector3:
	if not g.has_meta("mh"):
		return Vector3.INF
	var d: Dictionary = g.get_meta("mh")
	if not is_instance_valid(d["sk"]):
		return Vector3.INF
	var sk: Skeleton3D = d["sk"]
	if not sk.is_inside_tree():
		return Vector3.INF
	var i: int = (d["b"] as Dictionary).get("head", -1)
	if i < 0:
		return Vector3.INF
	return sk.global_transform * (sk.get_bone_global_pose(i) * Vector3(0, 0.085, -0.03))


## Obrys postavy pre mierenie a kolízie: z polôh kostí v aktuálnej póze (sieť so skinom má
## obrys z polohy A s rozpaženými rukami – bol by zbytočne široký).
static func obrys(g: Node3D) -> AABB:
	var d: Dictionary = g.get_meta("mh")
	if not is_instance_valid(d["sk"]):
		return AABB(g.global_position - Vector3(0.3, 0, 0.3), Vector3(0.6, 1.7, 0.6))
	var sk: Skeleton3D = d["sk"]
	if not sk.is_inside_tree():
		return AABB(g.global_position - Vector3(0.3, 0, 0.3), Vector3(0.6, 1.7, 0.6))
	var bb := AABB()
	var prvy := true
	for nm in ["head", "neck_01", "pelvis", "hand_l", "hand_r", "lowerarm_l", "lowerarm_r", "upperarm_l", "upperarm_r", "foot_l", "foot_r", "ball_l", "ball_r", "calf_l", "calf_r"]:
		var i: int = (d["b"] as Dictionary).get(nm, -1)
		if i < 0:
			continue
		var p := sk.global_transform * sk.get_bone_global_pose(i).origin
		if prvy:
			bb = AABB(p, Vector3.ZERO)
			prvy = false
		else:
			bb = bb.expand(p)
	var hl: int = (d["b"] as Dictionary).get("head", -1)
	if hl >= 0:
		bb = bb.expand(sk.global_transform * (sk.get_bone_global_pose(hl) * Vector3(0, 0.22, 0)))
	return bb.grow(0.1)


static func _farba(c: int) -> Color:
	return Color.hex((c << 8) | 0xff)


## Skladačka postavy hráča (a spoluhráča) z balíka: základ (telo + pracovný odev) podľa
## pohlavia, stavby a odevu, k nemu vlasy, brada a okuliare na tú istú kostru. Textúry sú
## zdieľané a farby (pleť, vlasy, bunda, tričko) sa nastavia tu. Vráti null, ak balík chýba.
static func model_hraca(v: Dictionary) -> Node3D:
	var kusy := casti_hraca(v)
	var id: String = kusy.pop_front()
	if not Z.existuje("modely/%s.glb" % id):
		return null
	var zak := Z.model(id)
	if zak == null:
		return null
	var sk: Skeleton3D = null
	for s in zak.find_children("*", "Skeleton3D", true, false):
		sk = s
		break
	if sk == null:
		zak.free()
		return null
	for k in kusy:
		if not Z.existuje("modely/%s.glb" % k):
			continue
		var m := Z.model(k)
		if m == null:
			continue
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var mn := mi as MeshInstance3D
			var skin := mn.skin
			mn.owner = null
			mn.get_parent().remove_child(mn)
			sk.add_child(mn)
			mn.skin = skin
			mn.skeleton = NodePath("..")
		m.free()
	_materialy_hraca(zak, v)
	# ženský základ má 1,60 m – o kúsok vyššia, aby zodpovedala priemernej žene (1,66 m)
	zak.scale = Vector3.ONE * float(HRAC_VYSKY[clampi(int(v.get("vyska", 1)), 0, 2)]) * (1.04 if bool(v.get("zena", false)) else 1.0)
	return zak


## Modely, z ktorých sa postava skladá: prvý je základ, potom vlasy, brada a okuliare.
static func casti_hraca(v: Dictionary) -> Array:
	var g := "z" if bool(v.get("zena", false)) else "m"
	var kusy: Array = ["hrac/zaklad_%s%d_%d" % [g, clampi(int(v.get("stavba", 1)), 0, 2), clampi(int(v.get("odev", 0)), 0, 2)]]
	var ucs := int(v.get("ucs", 0))
	if ucs != 6:
		kusy.append("hrac/vlasy_%s_%d%s" % [g, ucs, "_c" if int(v.get("pokryvka", 3)) != 3 else ""])
	var br := int(v.get("brada", 0))
	if g == "m" and br > 0:
		kusy.append("hrac/brada_m_%d" % br)
	if bool(v.get("okuliare", false)):
		kusy.append("hrac/okuliare_%s_%d" % [g, clampi(int(v.get("okul", 0)), 0, 2) + 1])
	return kusy


## Všetko z balíka, čo treba na ukázanie tejto postavy (kľúče pre Z.priprav).
static func zdroje_hraca(v: Dictionary) -> Array:
	var g := "z" if bool(v.get("zena", false)) else "m"
	var von: Array = casti_hraca(v).filter(func(id): return Z.existuje("modely/%s.glb" % id)).map(func(id): return "M:" + id)
	for t in ["koza_%s.jpg" % g, "oci_%d.png" % clampi(int(v.get("oci", 0)), 0, 4), "obocie_%s.png" % g, "odev%d.jpg" % clampi(int(v.get("odev", 0)), 0, 2), "topanky.jpg"]:
		if Z.existuje("modely/hrac/tex/" + t):
			von.append("T:modely/hrac/tex/%s|s" % t)
	von.append("T:materialy/knitted_fleece_diff.jpg|s|512")
	return von


static func _materialy_hraca(zak: Node3D, v: Dictionary) -> void:
	var tint := farby_hraca(v)
	var oci := clampi(int(v.get("oci", 0)), 0, 4)
	_materialy_hraca_tint(zak, tint, oci)


## Pleť realistickej postavy (rovnaké poradie ako PLET). Farby z ponuky boli pre kreslenú postavu;
## na skutočnej koži by svetlé odtiene na svetle vybledli do biela, preto sú o kúsok tmavšie a teplejšie.
const PLET_MH := [0xdaab8f, 0xca9472, 0xb27a56, 0x8a583c, 0x593826, 0xe2b8a1, 0xc08d64]


## Farby (násobky textúr) pre postavu hráča podľa vzhľadu: pleť, vlasy, bunda, tričko, nohavice.
static func farby_hraca(v: Dictionary) -> Dictionary:
	var pl: Color = _farba(PLET_MH[clampi(int(v.get("plet", 1)), 0, PLET_MH.size() - 1)])
	var zakl: Color = _farba(PLET[5])
	var tint := {
		"plet": Color(pl.r / zakl.r, pl.g / zakl.g, pl.b / zakl.b),
		"vlasy": _farba(VLASY[clampi(int(v.get("fv", 1)), 0, VLASY.size() - 1)]),
		"bunda": _farba(BUNDY[clampi(int(v.get("bunda", 0)), 0, BUNDY.size() - 1)]),
		"tricko": _farba(TRICKA[clampi(int(v.get("tricko", 1)), 0, TRICKA.size() - 1)]),
		"nohavice": _farba(NOHAVICE)}
	if bool(v.get("stary", false)):
		tint["vlasy"] = (tint["vlasy"] as Color).lerp(Color(0.72, 0.71, 0.69), 0.6)
	for k in ["vlasy", "bunda", "tricko", "nohavice"]:
		var c: Color = tint[k]
		tint[k] = Color(minf(c.r / NEUTRAL, 1.15), minf(c.g / NEUTRAL, 1.15), minf(c.b / NEUTRAL, 1.15))
	return tint


static func _materialy_hraca_tint(zak: Node3D, tint: Dictionary, oci: int) -> void:
	var hotove := {}
	for mi in zak.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var stary = mesh.surface_get_material(i)
			var meno: String = stary.resource_name if stary else ""
			if meno.begins_with("Rukavica") and not hotove.has(meno):
				# montérske rukavice: farby vo vrcholoch a pletenina, rovnako ako z vlastného pohľadu
				var mr := StandardMaterial3D.new()
				mr.vertex_color_use_as_albedo = true
				mr.albedo_color = Color(1.25, 1.25, 1.25)
				mr.roughness = 0.88
				mr.albedo_texture = Z.textura("materialy/knitted_fleece_diff.jpg", true, 512)
				mr.uv1_scale = Vector3(26, 26, 26)
				mr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				hotove[meno] = mr
			elif not meno.contains(";"):
				continue
			if hotove.has(meno):
				(mi as MeshInstance3D).set_surface_override_material(i, hotove[meno])
				continue
			var m := StandardMaterial3D.new()
			m.roughness = 0.8
			m.vertex_color_use_as_albedo = meno.begins_with("Vesta")   # tmavý lem vesty
			for cast in meno.split(";"):
				var kv := cast.split("=", true, 1)
				match kv[0]:
					"tex":
						var cesta: String = kv[1].replace("oci_0", "oci_%d" % oci)
						m.albedo_texture = Z.textura(cesta)
					"tint":
						m.albedo_color = tint.get(kv[1], Color.WHITE)
					"alfa":
						if kv[1] == "MASK":
							m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
							m.alpha_scissor_threshold = 0.45
						else:
							m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					"obojstranny":
						m.cull_mode = BaseMaterial3D.CULL_DISABLED
					"drs":
						m.roughness = float(kv[1])
			if stary is BaseMaterial3D and m.albedo_texture == null:
				m.albedo_color = (stary as BaseMaterial3D).albedo_color * m.albedo_color
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			hotove[meno] = m
			(mi as MeshInstance3D).set_surface_override_material(i, m)

