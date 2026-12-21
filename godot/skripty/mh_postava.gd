extends RefCounted
## Realistická postava z MakeHuman (CC0): kostra so skinom z balíka (modely/clovek_X.glb)
## sa nasadí na procedurálnu postavu z postava.gd. Procedurálne uzly (Panva, Trup, Hlava,
## Ruka, Lakeť, Noha, Koleno) ďalej riadi postava.gd (chôdza, úkony, podrep) – ich siete sa
## len skryjú a ich pohyb sa každú snímku prenesie na kosti modelu.

const PRAVA := {"Ruka": "hand_r", "RukaDrz": "hand_l"}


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
	var sk: Skeleton3D = d["sk"]
	if not is_instance_valid(sk):
		return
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
	# lokálne rotácie: G_rodič⁻¹ · G (pokojové rotácie kostí sú nulové)
	var hotove := {}
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		var p := sk.get_bone_parent(i)
		var gp: Basis = hotove.get(p, Basis.IDENTITY) if p >= 0 else Basis.IDENTITY
		var gb: Basis = glob.get(nm, gp)
		if (d["prsty"] as Dictionary).has(i):
			gb = gp * Basis(d["prsty"][i])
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
		for vk in ["viecko_l", "viecko_r"]:
			sk.set_bone_pose_rotation(b[vk], Quaternion(Vector3.RIGHT, -0.48 * zav))
	# sánka pri reči
	if b.has("jaw"):
		var otv: float = float(g.get_meta("mh_usta", 0.0))
		sk.set_bone_pose_rotation(b["jaw"], Quaternion(Vector3.RIGHT, -0.1 * otv))
	# panva: výška (chôdza, podrep) v mierke modelu
	var dpos: Vector3 = _model_t(g, u["Panva"]).origin - (d["panva0"] as Vector3)
	sk.set_bone_pose_position(b["pelvis"], (d["pelvis0"] as Vector3) + dpos * float(d["mierka"]))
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
		var a := sk.global_transform * sk.get_bone_global_pose(kost).origin
		var c := sk.global_transform * sk.get_bone_global_pose(stred).origin
		h.global_position = a.lerp(c, 0.7)


## Svetový bod medzi očami modelu (na zamierenie kamery pri rozhovore), alebo INF.
static func hlava_bod(g: Node3D) -> Vector3:
	if not g.has_meta("mh"):
		return Vector3.INF
	var d: Dictionary = g.get_meta("mh")
	var sk: Skeleton3D = d["sk"]
	if not is_instance_valid(sk) or not sk.is_inside_tree():
		return Vector3.INF
	var i: int = (d["b"] as Dictionary).get("head", -1)
	if i < 0:
		return Vector3.INF
	return sk.global_transform * (sk.get_bone_global_pose(i) * Vector3(0, 0.085, -0.03))


## Obrys postavy pre mierenie a kolízie: z polôh kostí v aktuálnej póze (sieť so skinom má
## obrys z polohy A s rozpaženými rukami – bol by zbytočne široký).
static func obrys(g: Node3D) -> AABB:
	var d: Dictionary = g.get_meta("mh")
	var sk: Skeleton3D = d["sk"]
	if not is_instance_valid(sk) or not sk.is_inside_tree():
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

