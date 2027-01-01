extends Node3D
const JZ := preload("res://skripty/jazyk.gd")
## Stavba miestnosti kapitoly z dát (data/kapitoly.json).
## Rozmery a súradnice sú rovnaké ako v pôvodnej hre: miestnosť 8 × 6 m, výška 3 m.

const Z := preload("res://skripty/zdroje.gd")
const TVARY := preload("res://skripty/tvary.gd")
const VEDENIE := preload("res://skripty/kable.gd")
const NADOBY := preload("res://skripty/nadoby.gd")
const W := 4.0
const D := 3.0
const H := 3.0
const WR := {"back": 0.0, "left": PI / 2, "right": -PI / 2, "front": PI}

var kap: Dictionary
var pevne: Array[AABB] = []   # prekážky pre hráča
var znacky: Array[Node3D] = []
var kontajnery := {}
var radiatory: Array[Node3D] = []


var _nadych_od := 0

## Medzi krokmi stavby sa hra nadýchne: keby dom vznikol v jedinej snímke, okno by na slabšom počítači prvý raz neodpovedalo aj
## vyše 5 sekúnd a Windows by napísal „Neodpovedá“.
func nadych() -> void:
	if Time.get_ticks_usec() - _nadych_od > 60000:
		await get_tree().process_frame
		_nadych_od = Time.get_ticks_usec()


## Treba počkať (await) – stavia sa cez viac snímok, za zatmenou obrazovkou.
func postav(k: Dictionary) -> void:
	kap = k
	_nadych_od = Time.get_ticks_usec()
	_povrchy()
	_svetla()
	await nadych()
	for f in kap.get("furn", []):
		_nabytok(f)
		await nadych()
	preload("res://skripty/nabytok.gd").new(self).vyzdoba()
	await nadych()
	_rozvadzac(kap["panel"])
	await nadych()
	for m in kap.get("mounts", []):
		_znacka(m)
	for c in kap.get("cont", []):
		_kontajner(c)
		await nadych()
	_uprac_radiatory()
	# zariadenie izby: nábytok a drobnosti tam, kde nezavadzajú pri práci
	if not "--bez_dekoru" in OS.get_cmdline_user_args():
		var dekor = preload("res://skripty/dekor.gd").new(self)
		await dekor.zariad()
	if not "--bez_zlucenia" in OS.get_cmdline_user_args():
		TVARY.zluc(self)
	_kolizie()


# --- pomocné ---------------------------------------------------------------

static func wpos(m: Dictionary) -> Vector3:
	var w: String = m.get("wall", "back")
	if w == "ceil":
		return Vector3(m.get("x", 0.0), H, m.get("z", 0.0))
	if w == "back":
		return Vector3(m.get("a", 0.0), m.get("y", 0.0), -D)
	if w == "left":
		return Vector3(-W, m.get("y", 0.0), m.get("a", 0.0))
	return Vector3(W, m.get("y", 0.0), m.get("a", 0.0))


func skupina(pos: Vector3, ry := 0.0, rodic: Node3D = null) -> Node3D:
	var g := Node3D.new()
	(rodic if rodic else self).add_child(g)
	g.position = pos
	g.rotation.y = ry
	return g


func na_stenu(stena: String, a: float, y: float) -> Node3D:
	var g := skupina(wpos({"wall": stena, "a": a, "y": y}), WR.get(stena, 0.0))
	return g


func kvader(sx: float, sy: float, sz: float, mat: Material, pos: Vector3, rodic: Node3D = null, tien := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var najmensi := minf(sx, minf(sy, sz))
	if najmensi >= 0.012 and kvalita >= 1:
		# zrazené hrany: aj nábytok, rámy a steny chytajú na hranách svetlo ako naozajstné
		mi.mesh = TVARY.skoseny_kvader(Vector3(sx, sy, sz), clampf(najmensi * 0.12, 0.0015, 0.012))
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(sx, sy, sz)
		mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tien else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(rodic if rodic else self).add_child(mi)
	return mi


func valec(r: float, h: float, mat: Material, pos: Vector3, rodic: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 16 if r < 0.05 else (26 if r < 0.12 else 40)
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	(rodic if rodic else self).add_child(mi)
	return mi


func plocha(w: float, h: float, mat: Material, pos: Vector3, ry := 0.0, rx := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.rotation = Vector3(rx, ry, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(mi)
	return mi


static func mat(c: int, drsnost := 0.7, kov := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Z.farba(c)
	m.roughness = drsnost
	m.metallic = kov
	return m


func pevny(uzol: Node3D) -> void:
	# celý uzol ako prekážka (podľa jeho obrysu)
	var bb := AABB()
	var prvy := true
	for mi in uzol.find_children("*", "MeshInstance3D", true, false) + ([uzol] if uzol is MeshInstance3D else []):
		var b: AABB = mi.global_transform * mi.get_aabb()
		bb = b if prvy else bb.merge(b)
		prvy = false
	if not prvy:
		pevne.append(bb)


# --- miestnosť --------------------------------------------------------------

## Ako veľmi je ktorá miestnosť zašpinená: [špina, mapy na strope, vlhkosť]
const OPOTREBENIE := {
	"Tma u pani Hrušovej": [0.6, 0.8, 0.0],
	"Zásuvky u Kováčovcov": [0.35, 0.2, 0.0],
	"Zbrojnica pred polnocou": [0.7, 0.4, 0.0],
	"Voda v pivnici": [0.8, 0.0, 0.9],
	"Katarínska zábava": [0.4, 0.3, 0.0],
	"Bojler na fare": [0.3, 0.5, 0.0],
	"Kompresor v dielni": [0.9, 0.6, 0.0],
	"Chodba v škole": [0.5, 0.2, 0.0],
	"Kuchyňa pre novomanželov": [0.1, 0.0, 0.0],
	"Maštaľ u gazdu Jana": [0.9, 0.0, 0.3],
	"Nová škôlka": [0.1, 0.0, 0.0],
	"Zvonček u suseda Fera": [0.55, 0.5, 0.0],
	"Zvon na veži": [0.75, 0.0, 0.25],
}


const ZVONICA := preload("res://skripty/zvonica.gd")
var zvonica: Node3D       # zvon, hodiny a ich pohon (len úloha „Zvon na veži“)


## Otvory pre okná v stenách: stena -> Rect2 v súradniciach steny (x pozdĺž steny, y výška).
var otvory := {}
const OSTENIE := 0.3      # hĺbka ostenia (hrúbka múru)
const OKNO_ZAPUST := 0.2  # o koľko je rám okna zapustený do múru
const OTVOR := Vector2(1.14, 0.96)


func _skupina_steny(stena: String) -> Node3D:
	var g := Node3D.new()
	g.position = wpos({"wall": stena, "a": 0.0, "y": 0.0})
	if stena == "front":
		g.position = Vector3(0, 0, 3)
	g.rotation.y = WR[stena]
	add_child(g)
	return g


func _najdi_otvory() -> void:
	otvory = {}
	for fx in kap.get("furn", []):
		if fx is Array and fx.size() >= 3 and fx[0] in ["window", "louvre"]:
			var OT: Vector2 = OTVOR if fx[0] == "window" else ZVONICA.OTVOR
			var st: String = fx[3] if fx.size() > 3 else "back"
			var pos := wpos({"wall": st, "a": float(fx[1]), "y": float(fx[2])})
			var g := Transform3D(Basis(Vector3.UP, WR[st]), wpos({"wall": st, "a": 0.0, "y": 0.0}))
			var lp := g.affine_inverse() * pos
			otvory[st] = Rect2(lp.x - OT.x / 2, lp.y - OT.y / 2, OT.x, OT.y)


func _kus(g: Node3D, mt: Material, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(x1 - x0, y1 - y0)
	mi.mesh = q
	mi.material_override = mt
	mi.position = Vector3((x0 + x1) / 2, (y0 + y1) / 2, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	g.add_child(mi)


## Pás stien od výšky y0 po y1 (posunutý o z do izby), s vyrezanými otvormi pre okná.
## Materiály stien a stropu, v ktorých sa vysekávajú drážky na káble (diery a sadra v shaderi).
var mat_drazky: Array = []
const MAX_DRAZOK := 96


## Nastaví drážky do všetkých materiálov stien: u = [[začiatok, koniec, zasádrovaná], …].
func nastav_drazky(u: Array) -> void:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for s in u.slice(0, MAX_DRAZOK):
		var p0: Vector3 = s[0]
		var p1: Vector3 = s[1]
		a.append(Vector4(p0.x, p0.y, p0.z, 0.022))
		b.append(Vector4(p1.x, p1.y, p1.z, 1.0 if s[2] else 0.0))
	var n := a.size()
	while a.size() < MAX_DRAZOK:
		a.append(Vector4.ZERO)
		b.append(Vector4.ZERO)
	for mt in mat_drazky:
		(mt as ShaderMaterial).set_shader_parameter("drazky_n", n)
		(mt as ShaderMaterial).set_shader_parameter("drazky_a", a)
		(mt as ShaderMaterial).set_shader_parameter("drazky_b", b)


## Maľovaná linka na stene (tým istým shaderom ako stena, aby sa v nej dala vysekať drážka).
func _linka(c: int) -> Material:
	return Z.povrch_izby("plaster", 1, Color.hex((c << 8) | 0xff), {"premena": 0.0, "spina": 0.0, "kut": 0.0, "lesk": 0.45, "prekryv": 0.0})


## Vrstvy na stene (náter, obklad): [stena alebo "" = všetky, od, do, výška od, výška do, hrúbka]
var vrstvy: Array = []


## O koľko je povrch steny v mieste prístroja pred holou stenou – náter spodku stien a obklad majú svoju hrúbku.
## Bez posunu by sa zásuvka do nich vnorila: obklad by zakryl rámik a náter dno s dierkami.
func povrch_v(m: Dictionary) -> float:
	var o := 0.0
	var a: float = m.get("a", 0.0)
	var y: float = m.get("y", 0.0)
	for v in vrstvy:
		if (v[0] == "" or v[0] == m.get("wall", "")) and a + 0.04 > v[1] and a - 0.04 < v[2] and y + 0.04 > v[3] and y - 0.04 < v[4]:
			o = maxf(o, v[5])
	return o


func _steny(mt: Material, y0: float, y1: float, z: float) -> void:
	if z > 0.0:
		vrstvy.append(["", -99.0, 99.0, y0, y1, z])
	if mt is ShaderMaterial and not mt in mat_drazky:
		mat_drazky.append(mt)
	for st in ["back", "left", "right", "front"]:
		var g := _skupina_steny(st)
		var L := 2 * W if st in ["back", "front"] else 6.0
		if not otvory.has(st):
			_kus(g, mt, -L / 2, L / 2, y0, y1, z)
			continue
		var r: Rect2 = otvory[st]
		_kus(g, mt, -L / 2, r.position.x, y0, y1, z)
		_kus(g, mt, r.end.x, L / 2, y0, y1, z)
		_kus(g, mt, r.position.x, r.end.x, y0, min(y1, r.position.y), z)
		_kus(g, mt, r.position.x, r.end.x, max(y0, r.end.y), y1, z)


## Ostenie okolo okna: štyri omietnuté plochy v hĺbke múru a zadná výplň za rámom.
func _ostenia(mt: Material) -> void:
	for st in otvory:
		var g := _skupina_steny(st)
		var r: Rect2 = otvory[st]
		var c := r.get_center()
		var T := OSTENIE
		var dvere := [
			[Vector2(r.size.x, T), Vector3(c.x, r.end.y, -T / 2), Vector3(PI / 2, 0, 0)],
			[Vector2(r.size.x, T), Vector3(c.x, r.position.y, -T / 2), Vector3(-PI / 2, 0, 0)],
			[Vector2(T, r.size.y), Vector3(r.position.x, c.y, -T / 2), Vector3(0, PI / 2, 0)],
			[Vector2(T, r.size.y), Vector3(r.end.x, c.y, -T / 2), Vector3(0, -PI / 2, 0)],
		]
		for d in dvere:
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = d[0]
			mi.mesh = q
			mi.material_override = mt
			mi.position = d[1]
			mi.rotation = d[2]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			g.add_child(mi)


## Látka závesov podľa izby: [sada, farba, mierka UV na záves 0,3 × 1,32 m]
const ZAVESY := {
	"Tma u pani Hrušovej": ["quatrefoil_jacquard_fabric", Color(0.58, 0.32, 0.26), Vector2(1.0, 4.4)],
	"Zásuvky u Kováčovcov": ["karo_modre", Color(1, 1, 1), Vector2(1.2, 5.2)],
	"Kuchyňa pre novomanželov": ["rough_linen", Color(0.96, 0.93, 0.86), Vector2(0.8, 3.5)],
	"Nová škôlka": ["gingham_check", Color(1, 1, 1), Vector2(1.2, 5.2)],
	"Chodba v škole": ["rough_linen", Color(0.8, 0.72, 0.58), Vector2(0.8, 3.5)],
	"Katarínska zábava": ["quatrefoil_jacquard_fabric", Color(0.72, 0.2, 0.18), Vector2(1.0, 4.4)],
	"Zvonček u suseda Fera": ["gingham_check", Color(0.85, 0.95, 0.7), Vector2(1.2, 5.2)],
}


## Nátery stien podľa kapitoly: olejový náter dole, linka a vzor od valčeka hore.
const NATERY := {
	"Tma u pani Hrušovej": {"dole": Color(0.6, 0.47, 0.34), "vyska": 1.05, "linka": 0x5a2418, "valcek": [0.4, Color(0.56, 0.27, 0.22)]},
	"Zásuvky u Kováčovcov": {"dole": Color(0.58, 0.71, 0.78), "vyska": 1.45, "linka": 0x22406a, "valcek": [0.36, Color(0.33, 0.47, 0.68)]},
	"Katarínska zábava": {"dole": Color(0.52, 0.4, 0.29), "vyska": 1.3, "linka": 0x3a2a1c},
	"Zbrojnica pred polnocou": {"dole": Color(0.52, 0.58, 0.62), "vyska": 1.4, "linka": 0x2a3440},
	"Zvonček u suseda Fera": {"dole": Color(0.5, 0.56, 0.42), "vyska": 1.12, "linka": 0x3c4a2a, "valcek": [0.42, Color(0.62, 0.52, 0.3)]},
}


## Povrchy s pravidelným vzorom (škáry, dosky) – nemiešajú sa s posunutou kópiou.
const PRAVIDELNE := ["tile", "wtile", "brick", "planks", "wood", "parquet", "lino", "stare_dosky", "terakota"]


func _povrchy() -> void:
	var zahrada: bool = kap.get("env") == "garden"
	var fl_druh: String = kap.get("floor", "wood")
	var fw := 34.0 if zahrada else 2 * W
	var fh := 30.0 if zahrada else 6.0
	if zahrada:
		var tr := kvader(fw, 0.25, fh, Z.povrch(fl_druh, fw, fh, Color.WHITE), Vector3(0, -0.125, 2.0), null, false)
		tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kap.get("scena", "") == "zastavka":
			_zastavka_pri_ceste()
		else:
			_dom_a_plot(kap)
		return
	var op: Array = OPOTREBENIE.get(kap.get("short", ""), [0.4, 0.2, 0.0])
	var pivnica: bool = kap.get("env") == "cellar"
	var stena: String = kap.get("wtex", "plaster")
	var strop: String = kap.get("ctex", "planks" if pivnica else "plaster")
	var cw := Z.farba(kap.get("wall", 0xd8c6a6))
	var cs := Z.farba(kap.get("ceil", 0xe8e6e0))
	var izba := {"izba_min": Vector3(-W, 0, -D), "izba_max": Vector3(W, H, 3)}
	var np := izba.duplicate()
	np["spina"] = op[0]
	np["vlhkost"] = op[2]
	if fl_druh in PRAVIDELNE:
		np["prekryv"] = 0.0
		np["premena"] = 0.12
	if fl_druh == "concrete":
		np["spary"] = 1.0
		np["skvrny"] = 0.0 if pivnica else op[0] * 0.9
	# lak, glazúra a vyleštené podlahy odrážajú svetlo (zašpinené menej)
	np["lesk"] = float(LESK_PODLAHY.get(fl_druh, 1.0)) * (1.0 + float(op[0]) * 0.35)
	var podlaha := kvader(fw, 0.25, fh, Z.povrch_izby(fl_druh, 0, Color.WHITE, np), Vector3(0, -0.125, 0), null, false)
	podlaha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ns := izba.duplicate()
	ns["spina"] = op[0]
	if op[0] <= 0.15:
		ns["premena"] = 0.07
	ns["vlhkost"] = op[2]
	if stena in ["stone", "brick", "planks"]:
		ns["kut"] = 0.55
	if stena == "plaster" and op[1] >= 0.4:
		ns["trhliny"] = 1.0
	if stena in PRAVIDELNE:
		ns["prekryv"] = 0.0
		ns["premena"] = 0.12
	var obklad := stena == "wtile"
	var nat: Dictionary = NATERY.get(kap.get("short", ""), {})
	var nsv := ns.duplicate()
	if nat.has("valcek"):
		nsv["valcek"] = nat["valcek"][0]
		nsv["valcek_farba"] = nat["valcek"][1]
		nsv["valcek_od"] = float(nat["vyska"]) + 0.02
	var ms := Z.povrch_izby("plaster" if obklad else stena, 1, Color(0.9, 0.89, 0.85) if obklad else cw, nsv)
	_najdi_otvory()
	_steny(ms, 0.0, H, 0.0)
	if not nat.is_empty():
		# spodok steny natretý olejovou farbou a nad ním maľovaná linka (ako v starých dedinských domoch)
		var nn := ns.duplicate()
		nn["lesk"] = 0.35
		nn["premena"] = 0.1
		_steny(Z.povrch_izby("plaster", 1, nat["dole"], nn), 0.0, float(nat["vyska"]), 0.003)
		_steny(_linka(int(nat["linka"])), float(nat["vyska"]) - 0.009, float(nat["vyska"]) + 0.009, 0.0035)
	if not otvory.is_empty():
		var nsr := ns.duplicate()
		nsr["izba_min"] = Vector3(-W - 0.5, 0, -D - 0.5)
		nsr["izba_max"] = Vector3(W + 0.5, H, 3.5)
		_ostenia(Z.povrch_izby("plaster" if obklad else stena, 1, Color(0.9, 0.89, 0.85) if obklad else cw, nsr))
	if kap.get("short", "") == "Tma u pani Hrušovej":
		var gs := skupina(Vector3(-2.55, 0, 2.66), PI)
		NADOBY.new(self).satnik(gs)
		pevny(gs)
		# na šatníku staré kufre
		preload("res://skripty/dekor.gd").new(self)._model_do("vintage_suitcase", gs, Vector3(0, 1.988, 0.02), 0.0, 0.7)
		var gl := skupina(Vector3(1.68, 0.9, -2.74), 0.3)
		preload("res://skripty/spotrebice.gd").lampicka(gl, Vector3.ZERO, 0x7a3b2a)
		_koberec(Vector3(0.3, 0, 0.2), Vector2(2.2, 1.5), Color(0.45, 0.09, 0.08), Color(0.12, 0.14, 0.26), Color(0.82, 0.68, 0.42))
	if kap.get("short", "") == "Zbrojnica pred polnocou":
		# žlté vyznačenie miesta pre čerpadlo a hadice na betóne (ošúchaná farba)
		var zl := Z.povrch_izby("plaster", 0, Color(0.95, 0.72, 0.08), {"dlazdica": 0.6, "premena": 0.45, "spina": 0.0, "kut": 0.0, "prekryv": 0.0})
		var x0 := -1.7
		var x1 := 1.5
		var z0 := 0.05
		var z1 := 2.45
		var sir := 0.08
		for z in [z0, z1]:
			plocha(x1 - x0, sir, zl, Vector3((x0 + x1) / 2, 0.002, z), 0, -PI / 2)
		for x in [x0, x1]:
			plocha(sir, z1 - z0 - sir, zl, Vector3(x, 0.002, (z0 + z1) / 2), 0, -PI / 2)
	if kap.get("short", "") == "Nová škôlka":
		_skolka_steny(ns)
	if fl_druh == "straw":
		preload("res://skripty/nabytok.gd").new(self).slama_na_zemi()
	if kap.get("short", "") == "Chodba v škole":
		# školská chodba: spodok steny natretý olejovou farbou, navrchu tmavá linka
		var vn := 1.45
		var nn := ns.duplicate()
		nn["lesk"] = 0.3
		nn["premena"] = 0.1
		var mn := Z.povrch_izby("plaster", 1, Color(0.36, 0.55, 0.5), nn)
		var o2 := 0.003
		_steny(mn, 0.0, vn, o2)
		var ln := _linka(0x1f3a36)
		var o3 := 0.0035
		_steny(ln, vn - 0.01, vn + 0.01, o3)
	if obklad:
		# kúpeľňa: obklad do výšky 1,6 m, nad ním omietka, na hrane lišta
		var vo := 1.6
		var no := ns.duplicate()
		no["dlazdica"] = 0.2
		no["obklad_farba"] = cw.lerp(Color.WHITE, 0.62)
		no["pas_farba"] = Color(0.18, 0.36, 0.44)
		no["spina"] = op[0] * 0.5
		var mo := Z.povrch_izby("plaster", 4, Color.WHITE, no)
		var o := 0.004
		_steny(mo, 0.0, vo, o)
		var lm := mat(0xe9edf0, 0.12)
		kvader(2 * W, 0.03, 0.014, lm, Vector3(0, vo, -D + 0.007))
		kvader(0.014, 0.03, 6, lm, Vector3(-W + 0.007, vo, 0))
		kvader(0.014, 0.03, 6, lm, Vector3(W - 0.007, vo, 0))
		kvader(2 * W, 0.03, 0.014, lm, Vector3(0, vo, 3 - 0.007))
	var nc := izba.duplicate()
	nc["skvrny"] = op[1]
	if op[1] >= 0.4:
		nc["trhliny"] = 1.0
	if strop == "planks":
		nc["prekryv"] = 0.0
		nc["dlazdica"] = 1.4
		nc["kut"] = 0.55
	var mstrop := Z.povrch_izby(strop, 2, cs if strop == "plaster" else cs.lerp(Color.WHITE, 0.4), nc)
	if mstrop is ShaderMaterial and not mstrop in mat_drazky:
		mat_drazky.append(mstrop)
	plocha(2 * W, 6, mstrop, Vector3(0, H, 0), 0, PI / 2)
	nastav_drazky([])
	var dielna: bool = kap.get("short", "") in ["Zbrojnica pred polnocou", "Kompresor v dielni"]
	if (stena == "plaster" or stena == "wtile") and strop == "plaster" and not dielna:
		_rimsa(cs.lerp(cw, 0.25).lerp(Color.WHITE, 0.15))
		if kap.get("short", "") in ["Tma u pani Hrušovej", "Katarínska zábava", "Bojler na fare"]:
			_rozety(cs.lerp(Color(0.86, 0.84, 0.8), 0.5))
	if not stena in ["planks", "stone"]:
		var lis := foto("oak_veneer_01", Vector2(4, 0.1), Color(0.75, 0.62, 0.5))
		if stena == "wtile":
			lis = mat(0xdfe6e9, 0.3)
		elif dielna:
			lis = mat(0x5a5d5f, 0.85)   # v dielni a zbrojnici betónový sokel, nie izbová lišta
		kvader(2 * W, 0.09, 0.022, lis, Vector3(0, 0.045, -D + 0.011))
		kvader(0.022, 0.09, 6, lis, Vector3(-W + 0.011, 0.045, 0))
		kvader(0.022, 0.09, 6, lis, Vector3(W - 0.011, 0.045, 0))
		kvader(2 * W, 0.09, 0.022, lis, Vector3(0, 0.045, 3 - 0.011))


## Škôlka: pastelový náter spodku stien, pás farebných obdĺžnikov a detské kresby na stenách.
func _skolka_steny(ns: Dictionary) -> void:
	var vn := 1.1
	var nn := ns.duplicate()
	nn["lesk"] = 0.5
	nn["premena"] = 0.05
	nn["spina"] = 0.05
	_steny(Z.povrch_izby("plaster", 1, Color(0.66, 0.85, 0.78), nn), 0.0, vn, 0.003)
	# farebný pás na hornom okraji náteru
	var img := Image.create(6, 1, false, Image.FORMAT_RGB8)
	var farby := [Color(0.95, 0.35, 0.3), Color(0.98, 0.75, 0.2), Color(0.45, 0.78, 0.35), Color(0.3, 0.6, 0.92), Color(0.65, 0.42, 0.85), Color(0.98, 0.55, 0.7)]
	for i in 6:
		img.set_pixel(i, 0, farby[i])
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = ImageTexture.create_from_image(img)
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pm.uv1_triplanar = true
	pm.uv1_world_triplanar = true
	pm.uv1_scale = Vector3(1.0 / 1.2, 1, 1.0 / 1.2)
	pm.roughness = 0.6
	_steny(pm, vn - 0.03, vn + 0.03, 0.004)
	# detské kresby prilepené páskou
	var miesta := [["back", -3.1, 1.45], ["back", -2.3, 1.55], ["left", 1.18, 1.5]]
	var pasky := StandardMaterial3D.new()
	pasky.albedo_color = Color(1, 1, 0.92, 0.55)
	pasky.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in miesta.size():
		var mi_: Array = miesta[i]
		var g := Node3D.new()
		var st: String = mi_[0]
		if st == "front":
			g.position = Vector3(-float(mi_[1]), float(mi_[2]), 3.0)
		else:
			g.position = wpos({"wall": st, "a": float(mi_[1]), "y": float(mi_[2])})
		g.rotation.y = WR[st]
		g.rotation.z = randf_range(-0.07, 0.07)
		add_child(g)
		var q := QuadMesh.new()
		q.size = Vector2(0.3, 0.21)
		var mt := StandardMaterial3D.new()
		mt.albedo_texture = _kresba(i)
		mt.roughness = 0.9
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mt
		mi.position.z = 0.006
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)
		for r in [Vector2(-0.14, 0.095), Vector2(0.14, 0.095)]:
			var pq := QuadMesh.new()
			pq.size = Vector2(0.05, 0.018)
			var pi_ := MeshInstance3D.new()
			pi_.mesh = pq
			pi_.material_override = pasky
			pi_.position = Vector3(r.x, r.y, 0.0075)
			pi_.rotation.z = 0.6 if r.x < 0 else -0.6
			g.add_child(pi_)


## Jednoduchá detská kresba voskovkami: slnko, domček, postavičky, kvety, tráva.
func _kresba(n: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + n
	var w := 192
	var h := 134
	var im := Image.create(w, h, false, Image.FORMAT_RGB8)
	im.fill(Color(0.97, 0.96, 0.92))
	var kruh := func(cx: float, cy: float, r: float, c: Color, plny: bool) -> void:
		for y in range(max(0, int(cy - r - 2)), min(h, int(cy + r + 3))):
			for x in range(max(0, int(cx - r - 2)), min(w, int(cx + r + 3))):
				var d := Vector2(x - cx, y - cy).length() + rng.randf_range(-0.8, 0.8)
				if (plny and d < r) or (not plny and abs(d - r) < 1.6):
					im.set_pixel(x, y, c)
	var ciara := func(a: Vector2, b: Vector2, c: Color, hr: int) -> void:
		var kroky := int(a.distance_to(b)) + 1
		for i in kroky:
			var p := a.lerp(b, float(i) / kroky) + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6))
			for dy in range(-hr, hr + 1):
				for dx in range(-hr, hr + 1):
					var x := int(p.x) + dx
					var y := int(p.y) + dy
					if x >= 0 and x < w and y >= 0 and y < h:
						im.set_pixel(x, y, c)
	# tráva
	var zelena := Color(0.3, 0.7, 0.25)
	for x in range(0, w, 3):
		ciara.call(Vector2(x, h - 6), Vector2(x + rng.randf_range(-3, 3), h - 14 - rng.randf_range(0, 8)), zelena, 1)
	# slnko
	var sx := rng.randf_range(22, 50) if n % 2 == 0 else rng.randf_range(w - 50, w - 22)
	kruh.call(sx, 24, 13, Color(0.98, 0.8, 0.1), true)
	for i in 8:
		var a := TAU * i / 8.0
		ciara.call(Vector2(sx, 24) + Vector2(cos(a), sin(a)) * 17, Vector2(sx, 24) + Vector2(cos(a), sin(a)) * 26, Color(0.98, 0.7, 0.1), 1)
	match n % 3:
		0:
			# domček
			var hx := rng.randf_range(70, 110)
			var stena: Color = [Color(0.9, 0.3, 0.25), Color(0.3, 0.5, 0.9), Color(0.95, 0.6, 0.2)][rng.randi() % 3]
			for y in range(h - 60, h - 14):
				ciara.call(Vector2(hx, y), Vector2(hx + 50, y), stena, 0)
			for i in 26:
				ciara.call(Vector2(hx - 6 + i, h - 60 - i), Vector2(hx + 56 - i, h - 60 - i), Color(0.55, 0.25, 0.15), 0)
			for y in range(h - 36, h - 14):
				ciara.call(Vector2(hx + 20, y), Vector2(hx + 30, y), Color(0.4, 0.25, 0.15), 0)
			kruh.call(hx + 40, h - 46, 5, Color(0.6, 0.85, 1.0), true)
		1:
			# postavičky (rodina)
			for j in 3:
				var px := 60.0 + j * 38 + rng.randf_range(-5, 5)
				var vy := 1.0 - j * 0.15
				var c: Color = [Color(0.85, 0.2, 0.3), Color(0.2, 0.4, 0.85), Color(0.95, 0.55, 0.1)][j]
				kruh.call(px, h - 70 * vy, 8, Color(0.25, 0.2, 0.2), false)
				ciara.call(Vector2(px, h - 62 * vy), Vector2(px, h - 36 * vy), c, 1)
				ciara.call(Vector2(px, h - 36 * vy), Vector2(px - 8, h - 16), c, 1)
				ciara.call(Vector2(px, h - 36 * vy), Vector2(px + 8, h - 16), c, 1)
				ciara.call(Vector2(px - 12, h - 56 * vy), Vector2(px + 12, h - 52 * vy), c, 1)
		2:
			# kvety a dúha
			var duha := [Color(0.9, 0.2, 0.2), Color(0.98, 0.6, 0.1), Color(0.95, 0.9, 0.2), Color(0.3, 0.75, 0.3), Color(0.25, 0.45, 0.9)]
			for j in duha.size():
				kruh.call(w * 0.55, h - 20, 70.0 - j * 5, duha[j], false)
			for j in 4:
				var fx := 30.0 + j * 42 + rng.randf_range(-6, 6)
				ciara.call(Vector2(fx, h - 8), Vector2(fx, h - 40), zelena, 1)
				kruh.call(fx, h - 44, 7, [Color(0.95, 0.4, 0.7), Color(0.9, 0.2, 0.2), Color(0.7, 0.4, 0.9), Color(0.98, 0.7, 0.1)][j], true)
				kruh.call(fx, h - 44, 2.5, Color(0.98, 0.85, 0.2), true)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## Pohľad do domu cez okno: tmavá izba, závesy po bokoch a slabé teplé svetlo lampy.
func _izba_za_oknom() -> ImageTexture:
	var w := 160
	var h := 128
	var im := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var u := float(x) / w
			var v := float(y) / h
			# stena izby a slabá žiara lampy vpravo dole
			var c := Color(0.05, 0.04, 0.035).lerp(Color(0.1, 0.075, 0.05), v)
			var d := Vector2(u - 0.68, (v - 0.72) * 1.3).length()
			c += Color(0.55, 0.33, 0.12) * pow(max(0.0, 1.0 - d / 0.45), 2.2) * 0.6
			# tienidlo lampy
			if abs(u - 0.68) < 0.06 - (v - 0.6) * 0.15 and v > 0.6 and v < 0.7:
				c = Color(0.85, 0.55, 0.25)
			# závesy so záhybmi
			var zav := 0.0
			if u < 0.2:
				zav = 1.0 - smoothstep(0.15, 0.2, u)
			elif u > 0.84:
				zav = smoothstep(0.84, 0.89, u)
			if zav > 0.0:
				var zahyb := 0.55 + 0.45 * sin(u * 70.0 + v * 2.0)
				var zc := Color(0.32, 0.12, 0.1) * zahyb + Color(0.12, 0.05, 0.03) * (1.0 - v)
				c = c.lerp(zc, zav)
			# záclona hore
			if v < 0.12:
				c = c.lerp(Color(0.28, 0.26, 0.22) * (0.8 + 0.2 * sin(u * 120.0)), 0.8)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## Nočná obloha nad dvorom: hviezdy, jemný pás Mliečnej dráhy a mesiac.
func _obloha() -> void:
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.seed = 3
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://shadery/nocna_obloha.gdshader")
	if opengl:
		mt.set_shader_parameter("zosilnenie", 4.5)
	var sf := SphereMesh.new()
	sf.radius = 90.0
	sf.height = 180.0
	sf.radial_segments = 48
	sf.rings = 24
	var mi := MeshInstance3D.new()
	mi.mesh = sf
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0, 2)
	add_child(mi)
	# tmavé polia za dvorom až po obzor, za nimi dedina a kopce (tie isté obrázky ako za oknami)
	var pole := CylinderMesh.new()
	pole.top_radius = 86.0
	pole.bottom_radius = 86.0
	pole.height = 0.02
	pole.radial_segments = 48
	pole.rings = 1
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.11, 0.13, 0.08)
	pm.roughness = 1.0
	pm.metallic_specular = 0.05
	var po := MeshInstance3D.new()
	po.mesh = pole
	po.material_override = pm
	po.position = Vector3(0, -0.06, 2)
	po.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(po)
	_obzor("res://textury/vyhlad_kopce.png", 82.0, 3, 0.12, Color(1.7, 1.85, 2.3), 0.35)
	_obzor("res://textury/vyhlad_dedina.png", 74.0, 1, 0.185, Color(1.5, 1.55, 1.75), 1.9)
	# mesiac v smere mesačného svetla, so svätožiarou
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.disable_fog = true
	var mi2 := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 64, y - 64).length() / 64.0
			var a := 0.0
			var c := Color(1, 0.97, 0.88)
			if d < 0.34:
				a = 1.0
				var kr := fn.get_noise_2d(x * 4.0, y * 4.0) * 0.5 + 0.5
				c = Color(0.95, 0.93, 0.85) * (0.82 + 0.18 * kr)
			else:
				a = pow(max(0.0, 1.0 - (d - 0.34) / 0.66), 3.0) * 0.35
				c = Color(0.75, 0.8, 0.95)
			mi2.set_pixel(x, y, Color(c.r, c.g, c.b, a))
	mm.albedo_texture = ImageTexture.create_from_image(mi2)
	var mq := QuadMesh.new()
	mq.size = Vector2(9, 9)
	var mo := MeshInstance3D.new()
	mo.mesh = mq
	mo.material_override = mm
	mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mo.position = Vector3(2, 5, 6).normalized() * 70.0 + Vector3(0, 0, 2)
	add_child(mo)


## Pás obrázka okolo dvora (kopce, dedina): `zem` = podiel obrázka pod čiarou zeme, `opak` = koľkokrát sa zopakuje.
func _obzor(cesta: String, r: float, opak: int, zem: float, jas: Color, otoc: float) -> void:
	var tex: Texture2D = load(cesta)
	if tex == null:
		return
	var vys := TAU * r / opak * float(tex.get_height()) / float(tex.get_width())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 64
	for i in seg:
		var q := []
		for k in [i, i + 1]:
			var u: float = TAU * k / seg + otoc
			for y in [-zem * vys, (1.0 - zem) * vys]:
				q.append([Vector3(cos(u) * r, y, sin(u) * r), Vector2(float(k) / seg * opak, 1.0 if y < 0.0 else 0.0)])
		for h in [0, 1, 3, 0, 3, 2]:
			st.set_uv(q[h][1])
			st.set_normal(Vector3.UP)
			st.add_vertex(q[h][0])
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_texture = tex
	mt.albedo_color = jas * (2.6 if opengl else 1.0)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mt.alpha_scissor_threshold = 0.5
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.disable_fog = true
	mt.disable_receive_shadows = true
	var mi := MeshInstance3D.new()
	mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
	mi.material_override = mt
	mi.position = Vector3(0, 0, 2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Tkaný koberec so strapcami na kratších koncoch.
func _koberec(stred: Vector3, vel: Vector2, zaklad: Color, okraj_f: Color, vzor: Color) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shadery/koberec.gdshader")
	sm.set_shader_parameter("zaklad", zaklad)
	sm.set_shader_parameter("okraj", okraj_f)
	sm.set_shader_parameter("vzor", vzor)
	sm.set_shader_parameter("velkost", vel)
	sm.set_shader_parameter("sum", Z.sum_textura())
	var pm := PlaneMesh.new()
	pm.size = vel
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = sm
	mi.position = stred + Vector3(0, 0.0095, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# hrana koberca (aby nebol ako papier)
	var bok := kvader(vel.x - 0.004, 0.007, vel.y - 0.004, mat(0x2a1512, 0.95), stred + Vector3(0, 0.0035, 0), null, false)
	bok.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# strapce
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, 0.003, 0.006)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	var n := int(vel.y / 0.022)
	mm.instance_count = n * 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in n:
		for sgn in [-1, 1]:
			var z: float = -vel.y / 2 + 0.011 + i * (vel.y - 0.022) / float(max(1, n - 1))
			var t := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)), Vector3(sgn * (vel.x / 2 + 0.03), 0.003, z))
			mm.set_instance_transform(i * 2 + (0 if sgn < 0 else 1), t)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat(0xd9ccb0, 0.95)
	mmi.position = stred
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## Štukové rozety na strope okolo svietidiel (staré domy).
func _rozety(farba: Color) -> void:
	var TV = preload("res://skripty/tvary.gd")
	# stredový gombík, venček lístkov (zvlnenie), žliabky a vyvýšené prúžky smerom k okraju
	var prof := [[0.0, -0.06], [0.025, -0.058], [0.04, -0.045], [0.05, -0.05], [0.062, -0.03],
		[0.07, -0.036], [0.085, -0.044], [0.1, -0.04], [0.112, -0.022], [0.125, -0.02],
		[0.135, -0.032], [0.15, -0.034], [0.162, -0.018], [0.172, -0.012], [0.182, -0.022],
		[0.195, -0.022], [0.205, -0.01], [0.222, -0.008], [0.232, -0.014], [0.24, -0.004], [0.246, 0.0]]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = farba
	mt.roughness = 0.85
	for mo in kap.get("mounts", []):
		if mo.get("wall", "") == "ceil":
			var p := wpos(mo)
			TV.lathe(self, prof, mt, Vector3(p.x, H - 0.001, p.z), Vector3.ZERO, 48)


## Štuková rímsa pod stropom – profil (vzdialenosť od steny, výška pod stropom) vytiahnutý pozdĺž stien.
## Na rohoch sa dva rovnaké profily pretnú, takže vznikne čistý pokos.
func _rimsa(farba: Color) -> void:
	var prof: Array[Vector2] = [Vector2(0.0, 0.1), Vector2(0.01, 0.1), Vector2(0.012, 0.088)]
	for i in range(0, 9):
		var a := PI / 2 * float(i) / 8.0
		prof.append(Vector2(0.085 - cos(a) * 0.072, 0.088 - sin(a) * 0.072) + Vector2(0.0, 0.0))
	prof.append_array([Vector2(0.088, 0.012), Vector2(0.1, 0.01), Vector2(0.1, 0.0)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var dl := 1.0
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		# x = pozdĺž steny, z = od steny do izby, y = výška
		var p := [Vector3(-dl, H - a.y, a.x), Vector3(dl, H - a.y, a.x), Vector3(dl, H - b.y, b.x), Vector3(-dl, H - b.y, b.x)]
		for idx in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(p[idx])
	st.generate_normals()
	var mesh := preload("res://skripty/polia.gd").hotovo(st)
	var mt := StandardMaterial3D.new()
	mt.albedo_color = farba
	mt.roughness = 0.85
	var dlzky := {"back": 2 * W, "front": 2 * W, "left": 6.0, "right": 6.0}
	var stredy := {"back": Vector3(0, 0, -D), "front": Vector3(0, 0, 3), "left": Vector3(-W, 0, 0), "right": Vector3(W, 0, 0)}
	for s in dlzky:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mt
		mi.position = stredy[s]
		mi.rotation.y = WR[s]
		mi.scale = Vector3(dlzky[s] / 2.0 + 0.05, 1, 1)
		add_child(mi)


## Dvor: fasáda domu vzadu (omietka, tehlový sokel, odkvap so strechou) a drevený plot vľavo.
var tabula: Node3D = null       # svetelná tabuľa na zastávke (svieti, keď ide prúd do jej zásuvky)


var elektroauto: Node3D = null  # obecný elektromobil pri nabíjačke
var _kabel_auta: Node3D = null

## Pripojí alebo odpojí nabíjací kábel; keď do auta tečie prúd, svetielko pri zásuvke pulzuje nazeleno.
func nabijaj_auto(d: Node3D, pripojene: bool, ide: bool) -> void:
	if elektroauto == null or not is_instance_valid(elektroauto):
		return
	var EA := preload("res://skripty/elektroauto.gd")
	if pripojene and _kabel_auta == null:
		_kabel_auta = EA.kabel(self, d, elektroauto)
	elif not pripojene and _kabel_auta != null:
		_kabel_auta.queue_free()
		_kabel_auta = null
	EA.svetielko(elektroauto, ide)


## Vedľajšia úloha pri ceste: murovaná zastávka, chodník, obrubník, cesta a za ňou stromy.
func _zastavka_pri_ceste() -> void:
	var ZS := preload("res://skripty/zastavka.gd")
	_obloha()
	var g := skupina(Vector3(0, 0, -D))
	var r: Dictionary = ZS.postav(self, g, 7.0, 1.95, H)
	tabula = r["tabula"]
	for b in r["prekazky"]:
		pevne.append(AABB(b.position + g.position, b.size))
	var dlazba := Z.povrch_izby("concrete", 0, Color.WHITE, {"izba_min": Vector3(-40, 0, -4), "izba_max": Vector3(40, 3, 3), "spina": 0.4}) if not Z.ma_sadu("concrete_pavement") else foto("concrete_pavement", Vector2(12, 1.6), Color(0.62, 0.64, 0.66))
	kvader(34.0, 0.1, 2.75, dlazba, Vector3(0, -0.047, 0.62), null, false)
	kvader(34.0, 0.16, 0.14, mat(0x9c9a94, 0.8), Vector3(0, -0.07, 2.06), null, false)
	var cesta := kvader(80.0, 0.04, 6.4, ZS.asfalt(), Vector3(0, 0.0, 5.33), null, false)
	cesta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 9:
		kvader(2.4, 0.004, 0.12, mat(0xd8d6cc, 0.6), Vector3(-20.0 + i * 5.0, 0.022, 5.3), null, false)
	kvader(80.0, 0.16, 0.14, mat(0x9c9a94, 0.8), Vector3(0, -0.02, 8.6), null, false)
	# kríky za zastávkou a stromy na oboch stranách cesty
	var ded = load("res://skripty/dedina.gd").new()
	ded.name = "Stromy"
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for p in [[-7.2, -5.2, 0], [6.6, -5.6, 1], [-12.0, -3.5, 1], [11.5, -3.8, 0], [-4.6, 11.8, 1], [2.2, 13.4, 0], [8.2, 11.2, 1], [-11.0, 12.6, 0], [14.0, 13.5, 0]]:
		var kde := Vector3(p[0], 0, p[1])
		if int(p[2]) == 0:
			ded._listnaty_holy(kde, rng.randf_range(5.5, 7.5), rng)
		else:
			ded._smrek(kde, rng.randf_range(6.0, 9.0), rng.randf_range(1.8, 2.5), rng)
	ded.set_script(null)      # ostanú len hotové siete, dedina tu nebeží
	add_child(ded)


func _dom_a_plot(kap: Dictionary) -> void:
	var cw := Z.farba(kap.get("wall", 0xe6dccb))
	var sirka := 2 * W + 1
	plocha(sirka, 3.6, Z.povrch_izby("plaster", 1, cw, {"izba_min": Vector3(-30, 0, -D), "izba_max": Vector3(30, 3.6, 30), "spina": 0.8, "kut": 0.35, "trhliny": 0.6}), Vector3(0, 1.8, -D))
	_obloha()
	# tehlový sokel – vynechaný pod dverami
	var useky := [[-sirka / 2, sirka / 2]]
	for f in kap.get("furn", []):
		if f[0] == "door" and f[1] == "back":
			var a := float(f[2])
			var nove := []
			for u in useky:
				if a - 0.56 > u[0]:
					nove.append([u[0], min(u[1], a - 0.56)])
				if a + 0.56 < u[1]:
					nove.append([max(u[0], a + 0.56), u[1]])
			useky = nove
	for u in useky:
		var ds: float = u[1] - u[0]
		var sx: float = (u[0] + u[1]) / 2
		kvader(ds, 0.55, 0.06, Z.povrch("brick", ds, 0.55, Color.WHITE), Vector3(sx, 0.275, -D + 0.03))
		kvader(ds, 0.04, 0.09, mat(0x8d8a84, 0.8), Vector3(sx, 0.56, -D + 0.045))
	# strecha: odkvapová doska, krytina a žľab
	kvader(sirka + 0.6, 0.06, 0.9, foto("weathered_brown_planks", Vector2(6, 1), Color(0.55, 0.42, 0.34)), Vector3(0, 3.62, -D + 0.42))
	var kr := kvader(sirka + 0.6, 0.08, 1.1, Z.povrch("brick", sirka + 0.6, 1.1, Color(0.62, 0.3, 0.24)), Vector3(0, 3.82, -D + 0.38))
	kr.rotation.x = -0.32
	var zlab := valec(0.06, sirka + 0.6, foto("metal_009", Vector2(4, 0.3), Color(0.62, 0.64, 0.66), true), Vector3(0, 3.55, -D + 0.9))
	zlab.rotation.z = PI / 2
	var zvod := valec(0.045, 3.5, foto("metal_009", Vector2(0.3, 3), Color(0.62, 0.64, 0.66), true), Vector3(W + 0.35, 1.8, -D + 0.12))
	zvod.name = "Zvod"
	# drevený plot: stĺpiky, dve priečky a latky s medzerami; líce latiek je presne v rovine steny,
	# aby zásuvka a rúrky na plote neboli schované za latkami
	var A := preload("res://skripty/nabytok.gd").new(self)
	for i in 4:
		A.tram(0.1, 2.05, 0.1, Color(0.52, 0.43, 0.35), Vector3(-W - 0.125, 1.02, -3 + i * 2.0), self)
	for y in [0.45, 1.6]:
		A.tram(0.05, 0.1, 6.0, Color(0.52, 0.43, 0.35), Vector3(-W - 0.05, y, 0), self)
	var z := -2.95
	var j := 0
	while z < 3.0:
		var v := 1.85 + 0.08 * sin(z * 3.1)
		var o := 0.9 + 0.2 * fposmod(j * 0.618, 1.0)      # každá latka trochu inak vyblednutá
		A.tram(0.025, v, 0.11, Color(0.64 * o, 0.53 * o, 0.43 * o), Vector3(-W - 0.0125, v / 2, z), self)
		z += 0.15
		j += 1


## Otvorí alebo zavrie dvierka rozvádzača.
func dvierka_rozvadzaca(otvorit: bool) -> void:
	var d: Node3D = get_node_or_null("Rozvadzac/Dvierka")
	if d == null:
		return
	var h = get_parent()
	if h and h.get("zv") and abs(d.rotation.y - (-1.9 if otvorit else 0.0)) > 0.1:
		h.zv.hraj("otvor", -10.0, 1.25 if otvorit else 1.05)
	var tw := create_tween()
	tw.tween_property(d, "rotation:y", -1.9 if otvorit else 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Násobok drsnosti podlahy podľa druhu (menej = lesklejšia, viac odráža).
const LESK_PODLAHY := {"tile": 0.55, "parquet": 0.72, "wood": 0.82, "lino": 0.62, "concrete": 0.95, "stare_dosky": 0.9, "terakota": 0.7}


## Kvalita grafiky: 0 nízka, 1 stredná, 2 vysoká, 3 ultra (globálne osvetlenie)
static var kvalita := 2
static var jas := 1.0  # nastavenie jasu (expozícia)
static var opengl := false      # starý počítač bez Vulkanu a DirectX 12: jednoduchšie vykresľovanie je svetlejšie


## Expozícia obrazu: vonku trochu vyššia než v izbe, podľa jasu z nastavení.
static func expozicia(vonku := false) -> float:
	# v náhradnej grafike sa svetlá z viacerých lámp sčítavajú silnejšie, preto je rozsvietená izba stlmená viac
	return (1.45 if vonku else 1.35) * jas * ((0.36 if rozsvietene and not vonku else 0.62) if opengl else 1.0)


static var rozsvietene := false   # v izbe svieti aspoň jedno svietidlo


var env: Environment
var hmla_zaklad := 0.018   # prach vo vzduchu v tme (po rozsvietení sa vzduch „vyčistí“)
var kam_atr: CameraAttributesPractical
var odrazy: ReflectionProbe
var mesiac_lucy: Array[SpotLight3D] = []
var okna_obloha: Array[Material] = []
var zavesy: Array[Node3D] = []
var hodiny: Array[Node3D] = []
var _cas_hodin := 0.0


## Nástenné hodiny: od 23:47:00 plynie čas kapitoly; sekundovka každú sekundu skočí
## a jemne sa zakmitá ako pri ozajstných quartzových hodinách.
func nastav_hodiny(g: Node3D, cas: float) -> void:
	var r: Dictionary = g.get_meta("rucicky", {})
	if r.is_empty():
		return
	var sek := floorf(cas)
	var x := clampf((cas - sek) / 0.13, 0.0, 1.0)
	var tik := 1.0 + 2.70158 * pow(x - 1.0, 3.0) + 1.70158 * pow(x - 1.0, 2.0)
	var minuty := 47.0 + sek / 60.0      # posunú sa raz za sekundu: každý pohyb znamená nové tiene celej izby
	r["Sekundova"].rotation.z = -TAU * (sek - 1.0 + tik) / 60.0
	r["Minutova"].rotation.z = -TAU * minuty / 60.0
	r["Hodinova"].rotation.z = -TAU * (11.0 + minuty / 60.0) / 12.0
var okna_blesky: Array[MeshInstance3D] = []
static var _blesk_tex: ImageTexture


## Kľukatý blesk nakreslený do textúry (raz za hru).
static func blesk_textura() -> ImageTexture:
	if _blesk_tex:
		return _blesk_tex
	var w := 128
	var hh := 160
	var img := Image.create(w, hh, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var vetvy := [[Vector2(w * 0.55, 0), 1.0]]
	var i := 0
	while i < vetvy.size() and i < 6:
		var p: Vector2 = vetvy[i][0]
		var hrubka: float = vetvy[i][1]
		while p.y < hh and hrubka > 0.2:
			var q := p + Vector2(rng.randf_range(-9, 9), rng.randf_range(5, 12))
			for k in 12:
				var b := p.lerp(q, k / 11.0)
				for dx in range(-4, 5):
					for dy in range(-4, 5):
						var x := int(b.x) + dx
						var y := int(b.y) + dy
						if x < 0 or y < 0 or x >= w or y >= hh:
							continue
						var d := Vector2(dx, dy).length()
						var a: float = clamp(1.0 - d / (0.7 + 1.6 * hrubka), 0.0, 1.0)
						var c := img.get_pixel(x, y)
						img.set_pixel(x, y, Color(1, 1, 1, max(c.a, a * (1.0 if d < 1.2 else 0.5))))
			p = q
			if rng.randf() < 0.12 and vetvy.size() < 6:
				vetvy.append([p, hrubka * 0.5])
			hrubka -= 0.015
		i += 1
	_blesk_tex = ImageTexture.create_from_image(img)
	return _blesk_tex
var blesk_cas := 6.0
signal blesk


func _svetla() -> void:
	var zahrada: bool = kap.get("env") == "garden"
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.hex(0x070910ff)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.hex(0x7f90b8ff)
	env.ambient_light_energy = float(kap.get("amb", 0.38)) * 0.8
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	# filmové podanie farieb
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = expozicia()
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	# tiene v kútoch, nepriame svetlo, odrazy, GI – podľa kvality (pouzi_kvalitu)
	env.ssao_radius = 0.8
	env.ssao_intensity = 2.0
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssil_radius = 3.0
	env.ssil_intensity = 1.2
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.2
	env.ssr_fade_out = 2.0
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 2
	env.sdfgi_min_cell_size = 0.1
	env.sdfgi_energy = 1.1
	# Ultra: svetlo sa odráža viackrát (svetlejšie kúty ako v skutočnej izbe), jemnejšie bunky
	# po výške (miestnosti sú nízke) a prach vo vzduchu osvetlený aj odrazeným svetlom
	env.sdfgi_bounce_feedback = 0.45
	env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	env.volumetric_fog_gi_inject = 0.6
	# tiene v kútoch aj na priamo osvetlených miestach (kontakt predmetov so stenou a podlahou)
	env.ssao_light_affect = 0.12
	# žiara okolo svetiel
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# objemová hmla – lúče svetla z čelovky a mesiaca
	env.volumetric_fog_density = 0.018 if not zahrada else 0.012
	hmla_zaklad = env.volumetric_fog_density
	env.volumetric_fog_albedo = Color(0.75, 0.8, 0.9)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 24.0
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color.hex(0x0b0d12ff)
	env.fog_density = float(kap.get("fog", 0.022))
	var we := WorldEnvironment.new()
	we.environment = env
	var kam := CameraAttributesPractical.new()
	kam_atr = kam
	kam.dof_blur_far_distance = 9.0
	kam.dof_blur_far_transition = 6.0
	kam.dof_blur_amount = 0.05
	we.camera_attributes = kam
	add_child(we)
	# odrazy pre kov, sklo a zrkadlá
	var sonda := ReflectionProbe.new()
	sonda.size = Vector3(2 * W, H, 6) if not zahrada else Vector3(30, 8, 30)
	sonda.position = Vector3(0, H / 2, 0)
	sonda.box_projection = not zahrada
	sonda.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	sonda.enable_shadows = true
	add_child(sonda)
	odrazy = sonda
	pouzi_kvalitu()
	if not zahrada:
		return      # do izby mesiac svieti len oknami (mesiac_lucy); cez steny neprejde a jeho tiene stáli štvrtinu práce navyše
	var mesiac := DirectionalLight3D.new()
	mesiac.light_color = Color.hex(0x8fa8ffff)
	mesiac.light_energy = float(kap.get("moon", 0.35))
	mesiac.shadow_enabled = true
	mesiac.shadow_blur = 1.5
	mesiac.light_volumetric_fog_energy = 0.4
	# dvor je malý: dve mapy tieňov, prvá rovnako jemná ako predtým, namiesto štyroch až do 100 m
	mesiac.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	mesiac.directional_shadow_max_distance = 40.0
	mesiac.directional_shadow_split_1 = 0.25
	add_child(mesiac)
	mesiac.look_at_from_position(Vector3(2, 5, 6), Vector3.ZERO)


## Špina na šošovke: žiara okolo svetiel ňou prenikne ako vo filme (od Vysokej kvality).
const SPINA_SOSOVKY := preload("res://textury/spina_sosovky.png")


## Rozostrenie diaľky má zmysel len na dvore, kde zjemní siluety domov v pozadí. Začína na 9 m a izba je menšia: vnútri
## by nič nezmenilo, no karta by ho aj tak celé počítala. V dedine rozmazávalo hviezdy a vzdialené svetlá, tá je ostrá.
func _rozostri_dialku() -> bool:
	return kap.get("env") == "garden"


## Efekty podľa kvality grafiky – dajú sa meniť aj počas hry (Nastavenia).
func pouzi_kvalitu() -> void:
	if env:
		var spina := kvalita >= 2
		env.glow_map = SPINA_SOSOVKY if spina else null
		env.glow_map_strength = 1.0 if spina else 0.0
		# mapa má pozadie 0,55 – žiaru treba zosilniť späť, aby svetlá svietili rovnako
		env.glow_intensity = 0.55 / (0.58 if spina else 1.0)
		env.ssao_enabled = kvalita >= 1
		env.ssil_enabled = kvalita >= 2 and not opengl      # zvyšok nižšie staré karty (OpenGL) nevedia a Godot by na to stále upozorňoval
		env.ssr_enabled = kvalita >= 2 and not opengl
		env.sdfgi_enabled = kvalita >= 3 and not opengl
		env.volumetric_fog_enabled = kvalita >= 1 and not opengl
		env.fog_enabled = kvalita == 0
	if kam_atr:
		kam_atr.dof_blur_far_enabled = kvalita >= 2 and not opengl and _rozostri_dialku() and not ("--bez_rozostrenia" in OS.get_cmdline_user_args())
	if odrazy:
		# Prekresliť odrazy celé v každej snímke je veľmi drahé: miestnosť sa kreslí 6× navyše, bola to väčšina práce karty.
		# Kreslia sa preto po jednej strane za snímku. Na Ultra stále dookola (_obnovuj_odrazy), inak len pri zmene svetla.
		odrazy.update_mode = ReflectionProbe.UPDATE_ONCE


## Rozsvietilo sa alebo zhaslo svetlo: odrazy na kove, skle a dlažbe treba nakresliť znova.
func obnov_odrazy() -> void:
	_odrazy_do = 0.6


const TIENE_LISTIA := preload("res://skripty/tiene_listia.gd")


## Nepatrný posun sondy povie karte, že má začať nové kolo odrazov; kým predošlé beží, nič sa nepridá.
## Na Ultra idú kolá stále za sebou, inak len chvíľu po zmene svetla.
const ODRAZY_KROK := 0.1
var _odrazy_cas := 0.0
var _odrazy_do := 0.0
var _odrazy_y := 0.0


func _obnovuj_odrazy(dt: float) -> void:
	if odrazy == null or kvalita < 3 and _odrazy_do <= 0.0:
		return
	_odrazy_do = maxf(0.0, _odrazy_do - dt)
	_odrazy_cas += dt
	if _odrazy_cas < ODRAZY_KROK and _odrazy_do > 0.0 or _odrazy_cas < ODRAZY_KROK and kvalita >= 3:
		return
	_odrazy_cas = 0.0
	_odrazy_y = 0.0002 - _odrazy_y
	odrazy.position.y = H / 2 + _odrazy_y


func _process(dt: float) -> void:
	_obnovuj_odrazy(dt)
	if not hodiny.is_empty():
		_cas_hodin += dt
		for h in hodiny:
			if is_instance_valid(h):
				nastav_hodiny(h, _cas_hodin)
	if not zavesy.is_empty() and TIENE_LISTIA.po_takte(self):
		var t := Time.get_ticks_msec() / 1000.0
		var sila := 0.028 if kap.get("storm", false) else 0.01
		for i in zavesy.size():
			var z := zavesy[i]
			var naraz := pow(max(0.0, sin(t * 0.37 + i * 1.7)), 6.0)
			var rx := -(0.5 + 0.5 * sin(t * 1.15 + i * 0.9)) * sila * (0.4 + naraz * 1.6)
			z.rotation.x = rx
			z.rotation.z = sin(t * 0.8 + i) * sila * 0.25
	var dg := get_node_or_null("Disko")
	if dg:
		dg.rotation.y += dt * 0.35
	if _zn_mat:
		_zn_mat.albedo_color.a = 0.45 + 0.35 * sin(Time.get_ticks_msec() * 0.004)
	# búrka: občas blesk za oknom
	if not kap.get("storm", false) or mesiac_lucy.is_empty():
		return
	blesk_cas -= dt
	if blesk_cas <= 0:
		blesk_cas = randf_range(7.0, 16.0)
		zablesk()


## Blesk: záblesk mesačného svetla, rozžiarená obloha za oknami a čiara blesku.
func zablesk(drzat := false) -> void:
	blesk.emit()
	var tw := create_tween()
	for l in mesiac_lucy:
		var zaklad := l.light_energy
		tw.parallel().tween_property(l, "light_energy", zaklad * 9.0, 0.05)
	# obloha za oknami sa rozžiari a v jednom okne vidno blesk
	for m in okna_obloha:
		if m is ShaderMaterial:
			# výhľad do hĺbky: rozžiari sa obloha za siluetami dediny
			var sm: ShaderMaterial = m
			var nastav := func(v: float): sm.set_shader_parameter("blesk", v)
			if drzat:
				nastav.call(1.0)
				continue
			var tb := create_tween()
			tb.tween_method(nastav, 0.0, 1.0, 0.05)
			tb.tween_method(nastav, 1.0, 0.35, 0.08)
			tb.tween_method(nastav, 0.35, 0.85, 0.05)
			tb.tween_method(nastav, 0.85, 0.0, 0.6)
			continue
		if not m.has_meta("zc"):
			m.set_meta("zc", m.albedo_color)
		var zc: Color = m.get_meta("zc")
		if drzat:
			m.albedo_color = zc * 2.6
			continue
		var tm := create_tween()
		tm.tween_property(m, "albedo_color", zc * 3.0, 0.05)
		tm.tween_property(m, "albedo_color", zc * 1.4, 0.08)
		tm.tween_property(m, "albedo_color", zc * 2.6, 0.05)
		tm.tween_property(m, "albedo_color", zc, 0.6)
	if not okna_blesky.is_empty():
		var b: MeshInstance3D = okna_blesky[randi() % okna_blesky.size()]
		b.visible = true
		b.scale.x = -1.0 if randf() < 0.5 else 1.0
		b.position.x = randf_range(-0.25, 0.25)
		if not drzat:
			var tb := b.create_tween()   # patrí blesku: pri zmene kapitoly zanikne s ním
			tb.tween_interval(0.22)
			tb.tween_callback(func(): b.visible = false)
	tw.tween_interval(0.07)
	for l in mesiac_lucy:
		tw.parallel().tween_property(l, "light_energy", l.light_energy, 0.12)
	tw.tween_interval(0.12)
	for l in mesiac_lucy:
		tw.parallel().tween_property(l, "light_energy", l.light_energy * 6.0, 0.04)
	for l in mesiac_lucy:
		tw.parallel().tween_property(l, "light_energy", l.light_energy, 0.5)


# --- rozvádzač a montážne miesta ---------------------------------------------

var panel_led: StandardMaterial3D


func _rozvadzac(p: Dictionary) -> void:
	var PR = preload("res://skripty/pristroje.gd")
	var g := na_stenu(p.get("wall", "back"), p.get("a", 0.0), p.get("y", 1.5))
	g.name = "Rozvadzac"
	PR.rozvadzac(g)
	panel_led = StandardMaterial3D.new()
	panel_led.albedo_color = Color.hex(0x3bd35aff)
	panel_led.emission_enabled = true
	panel_led.emission = Color.hex(0x3bd35aff)
	panel_led.emission_energy_multiplier = 3.0
	var sm := SphereMesh.new()
	sm.radius = 0.0092
	sm.height = 0.012
	sm.is_hemisphere = false
	var mk := MeshInstance3D.new()
	mk.mesh = sm
	mk.material_override = panel_led
	mk.rotation.x = PI / 2
	mk.position = Vector3(PR.slot_x(12.6), PR.LISTA_Y + 0.0065, PR.ZAD + 0.012 + 0.0668 * PR.MER)
	g.add_child(mk)
	pevny(g)


var _panel_podpis := ""

## Lišta v skutočnom rozvádzači ukazuje presne to, čo je osadené a zapojené na obrazovke rozvádzača.
## Pri zmene polohy páčok sa len preklopia, inak sa moduly a vodiče postavia nanovo.
func panel_moduly(mods: Array, zap: bool, droty: Dictionary) -> void:
	var g: Node3D = get_node_or_null("Rozvadzac")
	if g == null:
		return
	var PR = preload("res://skripty/pristroje.gd")
	var tvar := str(mods.map(func(m): return [m["id"], m["t"], int(m["slot"]), m.get("in", []).map(func(x): return int(x))])) + str(droty)
	if tvar != _panel_podpis:
		_panel_podpis = tvar
		PR.moduly(g, mods, zap, droty)
	else:
		for m in mods:
			var d: Node3D = g.get_node_or_null("Moduly/Modul_" + str(m["id"]))
			var on: bool = zap if m["t"] == "main" else bool(m["on"])
			if d and bool(d.get_meta("zap", not on)) != on:
				PR.paka(d, on, create_tween() if is_inside_tree() else null)
				d.set_meta("zap", on)


func panel_stav(zap: bool) -> void:
	# tiché bzučanie rozvádzača pod prúdom (priestorový zvuk)
	var r: Node3D = get_node_or_null("Rozvadzac")
	if r:
		var bz: AudioStreamPlayer3D = r.get_node_or_null("Bzucanie")
		if bz == null:
			bz = AudioStreamPlayer3D.new()
			bz.name = "Bzucanie"
			var s: AudioStreamWAV = load("res://zvuky/bzucanie.wav")
			if s:
				bz.stream = s
			bz.unit_size = 0.6
			bz.max_distance = 4.5
			bz.volume_db = -26.0
			bz.position = Vector3(0, 0, 0.15)
			r.add_child(bz)
		if zap and not bz.playing and bz.stream:
			bz.play()
		elif not zap:
			bz.stop()
	if panel_led:
		var c := Color.hex(0x3bd35aff) if zap else Color.hex(0xff3b30ff)
		panel_led.albedo_color = c
		panel_led.emission = c


var _zn_mat: StandardMaterial3D
var _zn_mesh: ArrayMesh


func _znacka_mat() -> StandardMaterial3D:
	if _zn_mat == null:
		_zn_mat = StandardMaterial3D.new()
		_zn_mat.albedo_color = Color(0.435, 0.72, 1.0, 0.7)
		_zn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_zn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_zn_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_zn_mat.no_depth_test = false
	return _zn_mat


## Prstenec ako v pôvodnej hre (vnútorný polomer 0,11, vonkajší 0,155).
func _kruh_mesh() -> ArrayMesh:
	if _zn_mesh:
		return _zn_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p := [Vector3(cos(a0) * 0.11, sin(a0) * 0.11, 0), Vector3(cos(a0) * 0.155, sin(a0) * 0.155, 0),
			Vector3(cos(a1) * 0.11, sin(a1) * 0.11, 0), Vector3(cos(a1) * 0.155, sin(a1) * 0.155, 0)]
		for k in [0, 1, 2, 1, 3, 2]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(p[k])
	_zn_mesh = preload("res://skripty/polia.gd").hotovo(st)
	return _zn_mesh


func _znacka(m: Dictionary) -> void:
	var p := wpos(m)
	var g := skupina(p, WR.get(m.get("wall", "back"), 0.0))
	g.name = "Miesto_" + str(m.get("id", ""))
	if m.get("wall") == "ceil":
		g.rotation.x = PI / 2
	var mi := MeshInstance3D.new()
	mi.mesh = _kruh_mesh()
	mi.material_override = _znacka_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0, 0.012)
	g.add_child(mi)
	# v omietke je pre prístroj vyvŕtaný otvor s osadenou krabicou KU 68 (okolo čerstvá sadra);
	# prístroj ho po namontovaní zakryje
	if m.get("acc", "") in ["switch", "sw6", "socket", "box"] and m.get("wall") != "ceil" and VEDENIE.styl(kap) == "drazka":
		for e in [[0.047, 0.0006, 0xd9d5cc, 0.95], [0.0355, 0.0009, 0x8e9093, 0.6], [0.031, 0.0012, 0x1b1c1e, 0.9]]:
			var o := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = e[0]
			cm.bottom_radius = e[0]
			cm.height = 0.0006
			cm.radial_segments = 32
			cm.rings = 1
			o.mesh = cm
			o.material_override = mat(e[2], e[3])
			o.rotation.x = PI / 2
			o.position = Vector3(0, 0, e[1])
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_child(o)
	g.set_meta("montaz", m)
	znacky.append(g)


# --- nábytok ---------------------------------------------------------------

func _nabytok(f: Array) -> void:
	var t: String = f[0]
	var a := f.slice(1)
	match t:
		"door":
			_dvere(a[0], float(a[1]))
		"window":
			_okno(float(a[0]), float(a[1]), a[2] if a.size() > 2 else "back")
		"louvre":
			ZVONICA.okno(self, a[2], float(a[0]), float(a[1]))
		"belfry":
			zvonica = ZVONICA.new()
			zvonica.postav(self)
		"shelf":
			_regal(float(a[0]), float(a[1]), a[2] if a.size() > 2 else "L")
		"bench":
			_stol(float(a[0]), float(a[1]), float(a[2]) if a.size() > 2 else 0.0)
		"boxes":
			_krabice(float(a[0]), float(a[1]))
		"ladder":
			_rebrik(float(a[0]))
		_:
			if not preload("res://skripty/nabytok.gd").new(self).postav(t, a):
				_zastupca(t, a)


var vychod: Node3D        # prvé dvere miestnosti – po dokončení zákazky cez ne hráč vyjde do dediny
var vychod_pant: Node3D


func _dvere(stena: String, a: float) -> void:
	var g := na_stenu(stena, a, 0)
	# krídlo dverí visí na pántoch vľavo – otvorí sa dovnútra izby
	var pant := Node3D.new()
	pant.name = "Pant"
	pant.position = Vector3(-0.45, 0, 0)
	g.add_child(pant)
	var kr := Node3D.new()
	kr.position = Vector3(0.45, 0, 0)
	pant.add_child(kr)
	# vzhľad dverí podľa miesta (kazetové, doskové, oceľové, školské, domové)
	var nad := NADOBY.new(self)
	nad.dvere(NADOBY.styl(kap, 2), g, kr)
	if vychod == null:
		vychod = g
		vychod_pant = pant
		_za_dverami(g, stena, a)


## Čo vidno, keď sa dvere otvoria: noc vonku s dedinou (ten istý pohľad ako za oknami).
func _za_dverami(g: Node3D, stena: String, a: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 2.02)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = Vector3(0, 1.01, 0.003)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kvalita >= 1:
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://shadery/vyhlad_okno.gdshader")
		sm.set_shader_parameter("obloha", preload("res://textury/vyhlad_obloha.png"))
		sm.set_shader_parameter("kopce", preload("res://textury/vyhlad_kopce.png"))
		sm.set_shader_parameter("dedina", preload("res://textury/vyhlad_dedina.png"))
		sm.set_shader_parameter("blizko", preload("res://textury/vyhlad_blizko.png"))
		sm.set_shader_parameter("posun", a + float({"back": 0.0, "left": 137.0, "right": 291.0, "front": 53.0}.get(stena, 0.0)))
		sm.set_shader_parameter("dazd", 0.0)
		mi.material_override = sm
	else:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color.hex(0x1a2030ff)
		mi.material_override = m
	g.add_child(mi)


func _okno(a: float, y: float, stena: String) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var zahrada: bool = kap.get("env") == "garden"
	var g := na_stenu(stena, a, y)
	g.translate_object_local(Vector3(0, 0, 0.01))
	var ram = TV.plast(0xf2f0ea, 0.35)
	# rám je zapustený v múre (ostenie robí _ostenia), pri dvore ostáva na fasáde
	var zz := 0.0 if zahrada else -OKNO_ZAPUST
	# pohľad von: nočná obloha s dedinou
	var vyhlad := StandardMaterial3D.new()
	vyhlad.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vyhlad.albedo_color = Color.hex(0x2e241cff) if zahrada else Color.hex(0xb8c4dcff)
	var nebo := Z.textura("materialy/nocna_obloha.jpg")
	if nebo and not zahrada:
		vyhlad.albedo_texture = nebo
	if zahrada:
		vyhlad.albedo_color = Color.WHITE
		vyhlad.albedo_texture = _izba_za_oknom()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.8)
	TV.mi(g, q, vyhlad, Vector3(0, 0, 0.003 + zz)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not zahrada:
		var vm: Material = vyhlad.duplicate()
		if kvalita >= 1:
			# výhľad do hĺbky: obloha, kopce, dedina, plot so stromom a dážď (posúvajú sa s pohľadom)
			var sm := ShaderMaterial.new()
			sm.shader = preload("res://shadery/vyhlad_okno.gdshader")
			sm.set_shader_parameter("obloha", preload("res://textury/vyhlad_obloha.png"))
			sm.set_shader_parameter("kopce", preload("res://textury/vyhlad_kopce.png"))
			sm.set_shader_parameter("dedina", preload("res://textury/vyhlad_dedina.png"))
			sm.set_shader_parameter("blizko", preload("res://textury/vyhlad_blizko.png"))
			sm.set_shader_parameter("posun", a + float({"back": 0.0, "left": 137.0, "right": 291.0, "front": 53.0}.get(stena, 0.0)))
			sm.set_shader_parameter("dazd", 1.0 if kap.get("storm", false) else 0.35)
			vm = sm
		g.get_child(g.get_child_count() - 1).material_override = vm
		okna_obloha.append(vm)
		if kap.get("storm", false):
			var bm := StandardMaterial3D.new()
			bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			# nepriehľadný (orez podľa alfy), aby ho videlo aj zarosené sklo s dažďom
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			bm.alpha_scissor_threshold = 0.35
			bm.albedo_texture = blesk_textura()
			bm.albedo_color = Color(0.85, 0.9, 1.0) * 2.5
			var bq := QuadMesh.new()
			bq.size = Vector2(0.42, 0.48)
			var bl := TV.mi(g, bq, bm, Vector3(0, 0.14, 0.006 + zz))
			bl.visible = false
			bl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			okna_blesky.append(bl)
	var sklo := StandardMaterial3D.new()
	sklo.albedo_color = Color(0.13, 0.19, 0.28, 0.28)
	sklo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sklo.roughness = 0.03
	sklo.emission_enabled = true
	sklo.emission = Color.hex(0x1a2a50ff) * 0.25
	var sklo_mat: Material = sklo
	if kvalita >= 1 and not zahrada:
		# dážď stekajúci po skle (v búrke lejak, inak mrholenie)
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://shadery/dazd_sklo.gdshader")
		sm.set_shader_parameter("velkost", q.size)
		sm.set_shader_parameter("dazd", 1.0 if kap.get("storm", false) else 0.45)
		sklo_mat = sm
	TV.mi(g, q, sklo_mat, Vector3(0, 0, 0.02 + zz)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for r in [[1.12, 0.07, 0, 0.435], [1.12, 0.07, 0, -0.435], [0.07, 0.94, -0.525, 0], [0.07, 0.94, 0.525, 0], [0.05, 0.82, 0, 0]]:
		TV.rb(g, r[0], r[1], 0.07, 0.01, ram, Vector3(r[2], r[3], 0.03 + zz))
	for sx in [-0.25, 0.25]:
		TV.bx(g, Vector3(0.012, 0.07, 0.016), TV.kov(0xd8dde2, 0.2), Vector3(sx + (0.2 if sx < 0 else -0.2), 0, 0.07 + zz))
	if zahrada:
		TV.rb(g, 1.24, 0.035, 0.2, 0.01, TV.plast(0xe9e6df, 0.4), Vector3(0, -0.48, 0.09))
	else:
		# vnútorný parapet od rámu cez celé ostenie, kúsok prečnieva do izby
		var hl := OKNO_ZAPUST + 0.06
		TV.rb(g, 1.26, 0.03, hl, 0.008, TV.plast(0xe9e6df, 0.4), Vector3(0, -0.465, 0.05 - hl / 2 + 0.0))
	if not zahrada and kap.get("short", "") != "Maštaľ u gazdu Jana":
		# závesy z látky s vlnami a tyč
		var zv: Array = ZAVESY.get(kap.get("short", ""), [])
		var lat := foto("fabric_086", Vector2(0.6, 2.0), Color.hex(0x8a6a5aff))
		if not zv.is_empty() and Z.ma_sadu(str(zv[0])):
			lat = foto(str(zv[0]), zv[2], zv[1])
		if lat is StandardMaterial3D:
			lat = lat.duplicate()
			lat.cull_mode = BaseMaterial3D.CULL_DISABLED
		for s0 in [-1, 1]:
			var pm := PlaneMesh.new()
			pm.size = Vector2(0.3, 1.32)
			pm.subdivide_width = 24
			pm.orientation = PlaneMesh.FACE_Z
			var st := SurfaceTool.new()
			st.create_from(preload("res://skripty/polia.gd").ako_siet(pm), 0)
			var arr := st.commit_to_arrays()
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in v.size():
				v[i].z = sin(v[i].x * 38.0) * 0.025
			arr[Mesh.ARRAY_VERTEX] = v
			var am: ArrayMesh = preload("res://skripty/polia.gd").z_poli(arr)
			var st2 := SurfaceTool.new()
			st2.create_from(preload("res://skripty/polia.gd").ako_siet(am), 0)
			st2.generate_normals()
			st2.generate_tangents()
			# záves visí z tyče – pántom navrchu, aby sa mohol jemne hojdať v prievane
			var zp := Node3D.new()
			zp.position = Vector3(s0 * 0.83, 0.6, 0.06)
			g.add_child(zp)
			TV.mi(zp, preload("res://skripty/polia.gd").hotovo(st2), lat, Vector3(0, -0.66, 0))
			zavesy.append(zp)
		var tyc = TV.kov(0x8a8f95, 0.3)
		TV.cy(g, 0.012, 0.012, 2.0, tyc, Vector3(0, 0.6, 0.07), Vector3(0, 0, PI / 2), 10)
		for s0 in [-1, 1]:
			var gm := SphereMesh.new()
			gm.radius = 0.022
			gm.height = 0.044
			TV.mi(g, gm, tyc, Vector3(s0 * 1.0, 0.6, 0.07))
		# radiátor pod oknom (nie v maštali, kuchyni ani kúpeľni – ako v pôvodnej hre)
		var bez_rad := false
		for fu in kap.get("furn", []):
			if fu[0] in ["hay", "counter", "sink", "washer", "bathtub"]:
				bez_rad = true
		if y > 1.25 and not bez_rad and not kap.get("env", "") in ["garden", "cellar"]:
			var rg := Node3D.new()
			rg.position = Vector3(0, minf(0.87, y - 0.9) - y, 0.04)      # nízke okno: radiátor nižšie, aby nestál pred sklom
			g.add_child(rg)
			radiatory.append(rg)
			if not model_do("radiator_clankovy", rg, Vector3(0.9, 0.62, 0.1), Vector3(0, -0.31, 0), true):
				for kk in 12:
					TV.rb(rg, 0.06, 0.6, 0.08, 0.02, TV.plast(0xf2f0ea, 0.4), Vector3(-0.36 + kk * 0.066, 0, 0))
	# mesačné svetlo cez okno: svieti zvonku, takže prejde len otvorom – na podlahe je
	# svetlý obdĺžnik okna s tieňom rámu a závesov a v hmle lúč (pri blesku sa rozžiari celý)
	if not zahrada:
		var lucn := SpotLight3D.new()
		lucn.light_color = Color(0.62, 0.72, 1.0)
		lucn.light_energy = 3.0 * float(kap.get("moon", 0.35)) / 0.35
		lucn.spot_range = 15.0
		lucn.spot_angle = 12.0
		lucn.spot_attenuation = 0.6
		lucn.shadow_enabled = true
		lucn.shadow_blur = 0.6
		lucn.light_volumetric_fog_energy = 2.4
		g.add_child(lucn)
		# zďaleka (6 m) a úzkym kužeľom – lúče sú takmer rovnobežné ako od mesiaca
		var zvonku := Vector3(0.25, 0.85, -1.45).normalized() * 6.0
		lucn.transform = Transform3D(Basis.looking_at(Vector3.ZERO - zvonku, Vector3.UP), zvonku)
		mesiac_lucy.append(lucn)


func _regal(x: float, z: float, strana: String) -> void:
	var g := skupina(Vector3(x, 0, z), PI / 2 if strana == "L" else -PI / 2)
	if model_do("steel_frame_shelves_02", g, Vector3(1.62, 1.8, 0.42), Vector3.ZERO, true):
		pevny(g)
		return
	var kov := mat(0x7d838a, 0.5, 0.5)
	var drevo := Z.material_sady("weathered_brown_planks", Vector2(1, 0.4), Color(0.85, 0.75, 0.62)) if Z.ma_sadu("weathered_brown_planks") else mat(0x8a6a48)
	for sx in [-0.78, 0.78]:
		for sz in [-0.19, 0.19]:
			kvader(0.04, 1.8, 0.04, kov, Vector3(sx, 0.9, sz), g)
	for y in [0.41, 0.91, 1.41]:
		kvader(1.62, 0.04, 0.42, drevo, Vector3(0, y, 0), g)
	pevny(g)


func _stol(x: float, z: float, r: float) -> void:
	var g := skupina(Vector3(x, 0, z), r)
	var drevo := foto("weathered_brown_planks", Vector2(1.2, 0.6), Color(0.9, 0.82, 0.72))
	kvader(1.6, 0.06, 0.7, drevo, Vector3(0, 0.87, 0), g)
	for sx in [-0.74, 0.74]:
		for sz in [-0.3, 0.3]:
			kvader(0.06, 0.84, 0.06, drevo, Vector3(sx, 0.42, sz), g)
	kvader(1.5, 0.03, 0.6, drevo, Vector3(0, 0.25, 0), g)
	pevny(g)


## Model z balíka natiahnutý do kvádra; vráti true, ak sa podarilo.
func model_do(id: String, g: Node3D, velkost: Vector3, pos := Vector3.ZERO, natiahni := false, ry := 0.0) -> bool:
	var m := Z.model(id)
	if m == null:
		return false
	g.add_child(m)
	m.rotation.y = ry
	_prisposob(m, velkost, pos, natiahni)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return true


func foto(id: String, mierka := Vector2.ONE, farba := Color.WHITE, kov := false) -> Material:
	return Z.material_sady(id, mierka, farba, kov) if Z.ma_sadu(id) else mat(farba.to_rgba32() >> 8)


func _krabice(x: float, z: float) -> void:
	var g := skupina(Vector3(x, 0, z))
	var m1 := Z.model("cardboard_box_01")
	if m1:
		g.add_child(m1)
		_prisposob(m1, Vector3(0.6, 0.45, 0.5), Vector3(0, 0, 0), true)
		var m2 := Z.model("cardboard_box_01")
		g.add_child(m2)
		_prisposob(m2, Vector3(0.48, 0.34, 0.42), Vector3(0.04, 0.45, 0.02), true)
		m2.rotation.y = -0.3
	else:
		var lep := mat(0xb08a5a, 0.85)
		kvader(0.6, 0.45, 0.5, lep, Vector3(0, 0.225, 0), g).rotation.y = 0.1
		kvader(0.48, 0.34, 0.42, lep, Vector3(0.04, 0.62, 0.02), g).rotation.y = -0.2
	pevny(g)


func _rebrik(x: float) -> void:
	var TV = preload("res://skripty/tvary.gd")
	var g := skupina(Vector3(x, 0, -D + 0.36))
	g.rotation.x = -0.13
	var al = foto("metal_009", Vector2(0.5, 2), Color(0.92, 0.94, 0.97), true)
	var guma := TV.mat(0x1d1f22, 0.85)
	for s0 in [-0.2, 0.2]:
		# profil v tvare U: čelo a dve bočnice
		TV.rb(g, 0.012, 2.4, 0.06, 0.004, al, Vector3(s0, 1.2, 0))
		TV.rb(g, 0.04, 2.4, 0.008, 0.003, al, Vector3(s0 - sign(s0) * 0.014, 1.2, 0.026))
		TV.rb(g, 0.04, 2.4, 0.008, 0.003, al, Vector3(s0 - sign(s0) * 0.014, 1.2, -0.026))
		# gumené pätky a čiapočky
		TV.rb(g, 0.05, 0.06, 0.075, 0.012, guma, Vector3(s0, 0.03, 0))
		TV.rb(g, 0.05, 0.03, 0.07, 0.012, guma, Vector3(s0, 2.405, 0))
	var y := 0.3
	while y < 2.4:
		# drážkovaná priečka s nitmi
		TV.rb(g, 0.4, 0.03, 0.04, 0.01, al, Vector3(0, y, 0))
		for k in 3:
			TV.bx(g, Vector3(0.38, 0.003, 0.002), TV.kov(0x9aa0a6, 0.4), Vector3(0, y + 0.0155, -0.012 + k * 0.012))
		for s0 in [-0.2, 0.2]:
			TV.cy(g, 0.007, 0.007, 0.006, TV.kov(0xc3c9ce, 0.3), Vector3(s0 + sign(s0) * 0.008, y, 0), Vector3(0, 0, PI / 2), 10)
		y += 0.3
	# nálepka s výstrahou
	TV.rb(g, 0.035, 0.2, 0.002, 0.003, TV.mat(0xf1d220, 0.6), Vector3(0.214, 1.1, 0.0))
	TV.bx(g, Vector3(0.002, 0.2, 0.035), TV.mat(0xf1d220, 0.6), Vector3(0.208, 1.1, 0.0))


## Dočasný zástupca nábytku, ktorý ešte nie je prenesený.
func _zastupca(t: String, a: Array) -> void:
	if a.size() < 2 or not (a[0] is float or a[0] is int) or not (a[1] is float or a[1] is int):
		return
	var g := skupina(Vector3(float(a[0]), 0, float(a[1])))
	g.name = "Zastupca_" + t
	kvader(0.8, 0.9, 0.6, mat(0x777777, 0.8), Vector3(0, 0.45, 0), g)
	pevny(g)


## Natiahne model do zadaného kvádra (spodok na zemi, stred v strede).
func _prisposob(n: Node3D, velkost: Vector3, pos: Vector3, natiahni := false) -> void:
	var bb := AABB()
	var prvy := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (n.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		bb = b if prvy else bb.merge(b)
		prvy = false
	if prvy or bb.size.x <= 0:
		return
	var sk: Vector3 = Vector3.ONE * min(velkost.x / bb.size.x, min(velkost.y / bb.size.y, velkost.z / bb.size.z))
	if natiahni:
		sk = Vector3(velkost.x / max(bb.size.x, 0.001), velkost.y / max(bb.size.y, 0.001), velkost.z / max(bb.size.z, 0.001))
	n.scale = sk
	n.position = pos - Vector3(bb.get_center().x * sk.x, bb.position.y * sk.y, bb.get_center().z * sk.z)


## Radiátor pod oknom nesmie zasahovať do nábytku – posunie sa vedľa, inak sa skryje.
func _uprac_radiatory() -> void:
	for rg in radiatory:
		var ok := false
		for dx in [0.0, -0.7, 0.7, -1.2, 1.2]:
			rg.position.x = dx
			var bb := AABB()
			var prvy := true
			for mi in rg.find_children("*", "MeshInstance3D", true, false):
				var b: AABB = mi.global_transform * mi.get_aabb()
				bb = b if prvy else bb.merge(b)
				prvy = false
			if prvy:
				ok = true
				break
			var koliduje := false
			for p in pevne:
				if p.grow(-0.01).intersects(bb):
					koliduje = true
					break
			for c in kontajnery.values():
				var cb := AABB()
				var pr := true
				for mi in (c["g"] as Node3D).find_children("*", "MeshInstance3D", true, false):
					var b2: AABB = mi.global_transform * mi.get_aabb()
					cb = b2 if pr else cb.merge(b2)
					pr = false
				if not pr and cb.intersects(bb):
					koliduje = true
			if not koliduje:
				ok = true
				break
		rg.visible = ok


# --- kolízie ------------------------------------------------------------------

var _telo: StaticBody3D


## Dodatočná prekážka (napr. namontovaný sporák alebo motor).
func prekazka(uzol: Node3D) -> void:
	var n := pevne.size()
	pevny(uzol)
	if pevne.size() == n or _telo == null:
		return
	var b: AABB = pevne[-1]
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = b.size
	cs.shape = bs
	cs.position = b.get_center()
	_telo.add_child(cs)


func _kolizie() -> void:
	var telo := StaticBody3D.new()
	_telo = telo
	add_child(telo)
	var stena := func(stred: Vector3, vel: Vector3):
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = vel
		cs.shape = bs
		cs.position = stred
		telo.add_child(cs)
	stena.call(Vector3(0, -0.5, 0), Vector3(40, 1, 40))
	if kap.get("env") != "garden":
		stena.call(Vector3(0, H / 2, -D - 0.5), Vector3(2 * W + 2, H + 2, 1))
		stena.call(Vector3(0, H / 2, 3.5), Vector3(2 * W + 2, H + 2, 1))
		stena.call(Vector3(-W - 0.5, H / 2, 0), Vector3(1, H + 2, 8))
		stena.call(Vector3(W + 0.5, H / 2, 0), Vector3(1, H + 2, 8))
		stena.call(Vector3(0, H + 0.5, 0), Vector3(2 * W + 2, 1, 8))      # strop: pri skoku z vysokej skrinky sa cezeň nesmie vidieť von
	else:
		stena.call(Vector3(0, 1.5, -D - 0.5), Vector3(20, 3, 1))
		stena.call(Vector3(0, 1.5, 9), Vector3(20, 3, 1))
		stena.call(Vector3(-W - 0.5, 1.5, 3), Vector3(1, 3, 14))
		stena.call(Vector3(W + 3, 1.5, 3), Vector3(1, 3, 14))
	for b in pevne:
		stena.call(b.get_center(), b.size)


# --- kontajnery (debna, skrinka, kufrík s náradím) ---------------------------

## Ako vysoko nad počiatkom uzla je jeho najnižší bod (najviac 2 cm – inak 0).
func _spodok(g: Node3D) -> float:
	var y := INF
	var inv := g.global_transform.affine_inverse()
	for m in g.find_children("*", "MeshInstance3D", true, false):
		if m.mesh:
			y = minf(y, (inv * m.global_transform * m.get_aabb()).position.y)
	return y if y > 0.0 and y < 0.02 else 0.0


func _kontajner(cd: Dictionary) -> void:
	var g := skupina(Vector3(cd.get("x", 0.0), cd.get("y", 0.0), cd.get("z", 0.0)), cd.get("r", 0.0))
	g.name = "Kontajner_" + str(cd["id"])
	var veko := Node3D.new()
	var k: String = cd.get("k", "crate")
	if k == "crate":
		NADOBY.new(self).debna(NADOBY.styl(kap, 0), g, veko, str(cd["id"]))
		g.position.y -= _spodok(g)      # niektoré debny mali spodok centimeter nad zemou
		pevny(g)
	elif k == "tool":
		var tr: Material = Z.material_sady("toolbox_paint", Vector2(1, 1), Color.WHITE, true) if Z.ma_sadu("toolbox_paint") else mat(0xa8241b, 0.5)
		var tk := Z.material_sady("rubber_004", Vector2(0.6, 0.6), Color.hex(0x3a3a3aff)) if Z.ma_sadu("rubber_004") else mat(0x1c1d20, 0.7)
		var tm := mat(0xc3c9ce, 0.25, 1.0)
		# dutý kufrík: dno a štyri steny, aby bolo náradie naozaj vo vnútri
		kvader(0.46, 0.02, 0.22, tr, Vector3(0, 0.02, 0), g)
		kvader(0.46, 0.165, 0.012, tr, Vector3(0, 0.0925, 0.104), g)
		kvader(0.46, 0.165, 0.012, tr, Vector3(0, 0.0925, -0.104), g)
		kvader(0.012, 0.165, 0.22, tr, Vector3(0.224, 0.0925, 0), g)
		kvader(0.012, 0.165, 0.22, tr, Vector3(-0.224, 0.0925, 0), g)
		kvader(0.464, 0.022, 0.224, tk, Vector3(0, 0.011, 0), g)
		for sx in [-0.15, 0.15]:
			kvader(0.036, 0.052, 0.012, tm, Vector3(sx, 0.15, 0.114), g)
		# vnútorná polica s náradím (vidno ju po otvorení veka)
		var TVk = preload("res://skripty/tvary.gd")
		kvader(0.43, 0.008, 0.19, mat(0x1d1f22, 0.8), Vector3(0, 0.1, 0), g)
		for k2 in 3:
			var x2 := -0.12 + k2 * 0.06
			TVk.cy(g, 0.011, 0.012, 0.09, TVk.plast([0xf1d220, 0xc8282a, 0x2f6fd0][k2], 0.4, 0.2), Vector3(x2, 0.115, -0.02), Vector3(PI / 2, 0, 0), 10)
			TVk.cy(g, 0.003, 0.003, 0.076, TVk.kov(0xc3c9ce, 0.25), Vector3(x2, 0.115, 0.057), Vector3(PI / 2, 0, 0), 6)      # (dlhšie trčali cez prednú stenu)
		# kliešte a meter bližšie k skrutkovačom: vpravo ostane voľná priehradka na nájdenú vec
		for s3 in [-1, 1]:
			var rk = TVk.rb(g, 0.016, 0.012, 0.12, 0.005, TVk.plast(0xc8282a, 0.4, 0.2), Vector3(0.05 + s3 * 0.014, 0.112, -0.01))
			rk.rotation.y = s3 * 0.15
		TVk.rb(g, 0.035, 0.012, 0.045, 0.006, TVk.kov(0x6a6e72, 0.35), Vector3(0.05, 0.112, 0.065))
		veko.position = Vector3(0, 0.175, -0.11)
		g.add_child(veko)
		kvader(0.47, 0.05, 0.23, tr, Vector3(0, 0.025, 0.115), veko)
		var rukovat := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.054
		tor.outer_radius = 0.076
		rukovat.mesh = tor
		rukovat.material_override = tk
		rukovat.rotation = Vector3(PI / 2, 0, 0)
		rukovat.position = Vector3(0, 0.06, 0.115)
		rukovat.scale = Vector3(1, 1, 0.5)
		veko.add_child(rukovat)
	else:
		NADOBY.new(self).skrinka(NADOBY.styl(kap, 1), g, veko, str(cd["id"]))
		pevny(g)
	g.set_meta("kontajner", cd)
	var slot: Node3D = veko if k == "cab" else g
	var pos := Vector3(0, 0.67, 0.12) if k == "cab" else (Vector3(0, 0.22, 0) if k == "tool" else Vector3(0, 0.56, 0.02))
	kontajnery[cd["id"]] = {"g": g, "veko": veko, "druh": k, "otvoreny": false, "slot": slot, "pos": pos, "msg": cd.get("msg", ""), "predmet": null}
