extends RefCounted
## Zariadenie izieb: každá kapitola dostane podľa svojho prostredia nábytok a drobnosti
## (kachľová pec, kredenc, kreslo, fotky, kríž, muškáty, zaváraniny, konvy na mlieko…).
## Všetko stojí len tam, kde nezavadzia pri práci: nie pred prístrojmi a rozvádzačom, nie
## v stĺpci nad a pod nimi (tam idú káble), nie pri oknách, dverách, kontajneroch, veciach
## na zemi ani na chodníku od začiatku k rozvádzaču a k dverám.

const JZ := preload("res://skripty/jazyk.gd")
const TV := preload("res://skripty/tvary.gd")
const Z := preload("res://skripty/zdroje.gd")
const PST := preload("res://skripty/postava.gd")
const K := preload("res://skripty/kable.gd")
const W := 4.0
const D := 3.0
const H := 3.0
const WR := {"back": 0.0, "left": PI / 2, "right": -PI / 2, "front": PI}
const START := Vector2(0, 1.8)

## Čo pribudne do ktorej kapitoly: [druh, …] – poradie je zároveň priorita.
const PLANY := {
	"Tma u pani Hrušovej": ["regal_obsah", "kachle", "kredenc", "stolik_radio", "hojdacie_kreslo", "televizor", "kreslo", "skrina_modra",
		"kos_drevo", "stolicka", "kvetina", "kriz", "oval_foto", "fotky", "taniere", "vesiak", "kalendar", "muskaty"],
	"Zásuvky u Kováčovcov": ["regal_obsah", "obrus", "stolicky_stol", "sporak", "propan", "dzban", "kuchynska_skrinka", "metla", "kos_odpadky", "vesiak", "kalendar", "taniere", "misa_ovocie",
		"hrnce", "nastenka", "polica_korenie", "muskaty", "kvetina"],
	"Kuchyňa pre novomanželov": ["obrus", "stolicky_stol", "kvetina", "kytica", "dzban", "darceky", "kos_odpadky", "svadba_foto", "nastenka",
		"polica_korenie", "hrnce", "kalendar"],
	"Voda v pivnici": ["regal_obsah", "zavaraniny", "zemiaky", "vrecia", "demizon", "debna_stara", "kade", "kos_prutie", "vedro"],
	"Maštaľ u gazdu Jana": ["kurin", "konvy", "furik", "vidly_stena", "lano_lampas", "vedro_dreveny", "dojacia_stolicka", "vrecia",
		"gumaky", "lopata", "metla"],
	"Zbrojnica pred polnocou": ["regal_obsah", "cizmy", "kuzele", "pohare", "vesiak_bundy", "pec_sud", "kanister_zeleny", "kalendar"],
	"Kompresor v dielni": ["regal_obsah", "skrina_naradie", "vozik_naradie", "vrtacka_stojan", "kanistre", "bateria", "pec_sud", "disk",
		"pila", "metla", "stolicka", "kalendar", "kos_odpadky"],
	"Nová škôlka": ["hracky", "kocky", "lopta", "macko", "vesiak_detsky", "kvetina"],
	"Chodba v škole": ["aktovky", "kvetina", "pohare", "kos_odpadky"],
	"Katarínska zábava": ["stol_vino", "girlandy", "transparent", "vesiak_stojan", "kvetina", "debna_flase"],
	"Bojler na fare": ["kos_pradlo", "stolicka_kup", "polica_kozmetika", "kriz_maly", "oval_foto"],
	"Dvor pred jarmokom": ["kvetinace", "konva", "trpaslik", "furik", "hadica", "stolicky_zahradne", "gumaky", "lopata",
		"bicykel_zastupca"],
	"Prístrešok na auto": ["pneu_kopa", "kanistre", "hadica", "kvetinace", "konva", "stolicky_zahradne", "bicykel_zastupca"],
	"Zvonček u suseda Fera": ["stol_fero", "skrina_modra", "hojdacie_kreslo", "kos_drevo", "vrtacka_stojan", "gumaky", "vesiak", "metla", "kalendar", "oval_foto", "kvetina"],
	"Nabíjačka pre obec": ["bicykel_zastupca", "kvetinace", "lopata", "kos_odpadky", "konva"],
}

var m
var kap: Dictionary
var zony: Array = []          # [Vector2 stred, polomer] – podlaha, kde nesmie nič stáť
var cesty: Array = []         # [Vector2 a, Vector2 b, polomer] – chodníky
var podlaha: Array = []       # Rect2 (x, z) obsadené nábytkom
var steny := {"back": [], "left": [], "right": [], "front": []}   # [a0, a1, y0, y1]
var stoly: Array = []         # Rect2 stolov (kam patria stoličky)
var stoly_v: Array = []       # [Rect2, výška dosky, druh stola]
var na_stoloch: Array = []    # Vector2 – čo sme už položili na stoly
var _mats := {}
var _rng := RandomNumberGenerator.new()
var pridane: Array = []       # [druh, stena alebo "", poloha] – na kontrolu


func _init(miestnost) -> void:
	m = miestnost
	kap = m.kap
	_rng.seed = hash(str(kap.get("short", ""))) & 0x7fffffff


## Má kapitola vlastnú výzdobu stien? (vtedy sa nepridáva všeobecný obrázok)
static func ma_steny(k: Dictionary) -> bool:
	return PLANY.has(str(k.get("short", ""))) and str(k.get("env", "")) != "garden"


func zariad() -> void:
	var plan: Array = PLANY.get(str(kap.get("short", "")), [])
	if plan.is_empty():
		return
	_obsadenost()
	var info := "--dekor_info" in OS.get_cmdline_user_args()
	if info:
		var zz: Array = zony.map(func(z): return [z[0].x, z[0].y, z[1]])
		var cc: Array = cesty.map(func(c): return [c[0].x, c[0].y, c[1].x, c[1].y, c[2]])
		var pp: Array = podlaha.map(func(r): return [r.position.x, r.position.y, r.end.x, r.end.y])
		print("TEST DEKOR_MAPA ", JSON.stringify({"zony": zz, "cesty": cc, "podlaha": pp, "steny": steny}))
	for druh in plan:
		if has_method("_p_" + druh):
			var pred := pridane.size()
			call("_p_" + druh)
			if info:
				print("TEST DEKOR %s %s" % [druh, str(pridane.slice(pred)) if pridane.size() > pred else "nevošlo"])
		elif info:
			print("TEST DEKOR %s chýba" % druh)


# --- kde je voľno ------------------------------------------------------------------------

func _obsadenost() -> void:
	var zahrada: bool = kap.get("env", "") == "garden"
	for f in kap.get("furn", []):
		match str(f[0]):
			"window":
				var st: String = str(f[3]) if f.size() > 3 else "back"
				steny[st].append([float(f[1]) - 1.05, float(f[1]) + 1.05, 0.0, H])
			"door":
				var st2: String = str(f[1])
				var a := float(f[2])
				steny[st2].append([a - 0.75, a + 0.75, 0.0, H])
				var dp := _bod_steny(st2, a, 0.0, 0.7)
				zony.append([Vector2(dp.x, dp.z), 1.05])
				cesty.append([START, Vector2(dp.x, dp.z), 0.6])
			"ladder":
				steny["back"].append([float(f[1]) - 0.5, float(f[1]) + 0.5, 0.0, H])
				podlaha.append(Rect2(float(f[1]) - 0.35, -D, 0.7, 0.7))
	for mo in kap.get("mounts", []):
		var w: String = str(mo.get("wall", "back"))
		if w == "ceil":
			zony.append([Vector2(float(mo.get("x", 0.0)), float(mo.get("z", 0.0))), 1.15])
			continue
		var a := float(mo.get("a", 0.0))
		steny[w].append([a - 0.45, a + 0.45, 0.0, H])
		var p := _bod_steny(w, a, 0.0, 0.7)
		zony.append([Vector2(p.x, p.z), 0.88])
	var pd: Dictionary = kap.get("panel", {})
	var pw: String = str(pd.get("wall", "back"))
	steny[pw].append([float(pd.get("a", 0.0)) - 0.65, float(pd.get("a", 0.0)) + 0.65, 0.0, H])
	var pp := _bod_steny(pw, float(pd.get("a", 0.0)), 0.0, 0.75)
	zony.append([Vector2(pp.x, pp.z), 1.05])
	cesty.append([START, Vector2(pp.x, pp.z), 0.6])
	for c in kap.get("cont", []):
		# krabica na stole: k nej sa ide od stola, netreba voľný celý kruh okolo
		var na_stole := float(c.get("y", 0.0)) > 0.3
		zony.append([Vector2(float(c.get("x", 0.0)), float(c.get("z", 0.0))), 0.5 if na_stole else 0.85])
	for it in kap.get("items", []) + kap.get("decoys", []):
		if it.has("at"):
			var at: Array = it["at"]
			zony.append([Vector2(float(at[0]), float(at[2])), 0.45 if float(at[1]) > 0.3 else 0.55])
	zony.append([START, 1.15])
	# nábytok, ktorý už v izbe stojí (aj pri stene – zaberá jej kus)
	for bb in m.pevne:
		var b: AABB = bb
		var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
		podlaha.append(r)
		if b.size.y > 0.5 and b.size.y < 1.2 and b.size.x < 1.8 and b.size.z < 1.8 and b.position.y < 0.2:
			stoly.append(r)
		var vrch: float = b.end.y + 0.08
		if r.position.y < -D + 0.45:
			steny["back"].append([r.position.x, r.end.x, 0.0, vrch])
		if r.end.y > 3.0 - 0.45:
			steny["front"].append([r.position.x, r.end.x, 0.0, vrch])
		if r.position.x < -W + 0.45:
			steny["left"].append([r.position.y, r.end.y, 0.0, vrch])
		if r.end.x > W - 0.45:
			steny["right"].append([r.position.y, r.end.y, 0.0, vrch])
	# stoly podľa zoznamu nábytku (aby sa stoličky nepostavili ku komode)
	for f in kap.get("furn", []):
		if str(f[0]) in ["table", "rtable", "ktable"]:
			var bod := Vector2(float(f[1]), float(f[2]))
			for bb in m.pevne:
				var b: AABB = bb
				var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
				if r.grow(0.05).has_point(bod) and b.size.y > 0.4 and b.size.y < 1.2 and b.size.x < 2.0:
					stoly_v.append([r, b.end.y, str(f[0])])
					break
	for rg in m.radiatory:
		if is_instance_valid(rg) and rg.visible:
			var gp: Vector3 = rg.global_position
			podlaha.append(Rect2(gp.x - 0.5, gp.z - 0.5, 1.0, 1.0))
	# hodiny na prednej stene (pridáva ich výzdoba miestnosti)
	if not zahrada and not kap.get("env", "") in ["cellar", "bath", "hall"]:
		steny["front"].append([1.0, 1.6, 1.75, 2.35])
	if zahrada:
		# dvor: vzadu dom, vľavo plot, vpravo živý plot; vpredu je voľný priestor (nič tam nestojí)
		steny["front"].append([-9.0, 9.0, 0.0, H])


static func _bod_steny(stena: String, a: float, y: float, von := 0.0) -> Vector3:
	match stena:
		"back":
			return Vector3(a, y, -D + von)
		"front":
			return Vector3(a, y, 3.0 - von)
		"left":
			return Vector3(-W + von, y, a)
	return Vector3(W - von, y, a)


func _dlzka(stena: String) -> float:
	return W if stena in ["back", "front"] else D


func _obdlznik(stena: String, a: float, w: float, d: float) -> Rect2:
	match stena:
		"back":
			return Rect2(a - w / 2, -D, w, d)
		"front":
			return Rect2(a - w / 2, 3.0 - d, w, d)
		"left":
			return Rect2(-W, a - w / 2, d, w)
	return Rect2(W - d, a - w / 2, d, w)


static func _vzd(r: Rect2, p: Vector2) -> float:
	var dx := maxf(maxf(r.position.x - p.x, 0.0), p.x - r.end.x)
	var dy := maxf(maxf(r.position.y - p.y, 0.0), p.y - r.end.y)
	return Vector2(dx, dy).length()


func _volno_podlaha(r: Rect2) -> float:
	## Vráti voľný odstup (záporné = zakázané miesto).
	if r.position.x < -W - 0.01 or r.end.x > W + 0.01 or r.position.y < -D - 0.01 or r.end.y > 3.01:
		return -1.0
	for o in podlaha:
		if r.intersects(o):
			return -1.0
	var naj := 9.0
	for z in zony:
		var d := _vzd(r, z[0]) - float(z[1])
		if d < 0.0:
			return -1.0
		naj = minf(naj, d)
	for c in cesty:
		var a: Vector2 = c[0]
		var b: Vector2 = c[1]
		var n := maxi(2, int(a.distance_to(b) / 0.15))
		for i in n + 1:
			var d := _vzd(r, a.lerp(b, float(i) / n)) - float(c[2])
			if d < 0.0:
				return -1.0
			naj = minf(naj, d)
	return naj


func _volno_stena(stena: String, a0: float, a1: float, y0: float, y1: float) -> bool:
	var lim := _dlzka(stena)
	a0 = maxf(a0, -lim)
	a1 = minf(a1, lim)
	for o in steny[stena]:
		if a0 < float(o[1]) and a1 > float(o[0]) and y0 < float(o[3]) and y1 > float(o[2]):
			return false
	return true


## Nájde miesto pri stene pre vec šírky w, hĺbky d a výšky h; vráti skupinu natočenú do izby
## (lokálne +Z smeruje od steny), alebo null. roh: radšej do kúta.
func _pri_stene(w: float, d: float, h: float, preferencie := ["back", "left", "right", "front"], roh := false, medzera := 0.06) -> Node3D:
	var naj_s := -INF
	var naj := []
	for si in preferencie.size():
		var stena: String = preferencie[si]
		var lim := _dlzka(stena)
		var a := -lim + w / 2 + 0.03
		while a <= lim - w / 2 - 0.03:
			if _volno_stena(stena, a - w / 2 - medzera, a + w / 2 + medzera, 0.0, h):
				var r := _obdlznik(stena, a, w, d)
				var v := _volno_podlaha(r.grow(medzera).intersection(Rect2(-W, -D, 2 * W, D + 3.0)))
				if v >= 0.0:
					var s := minf(v, 1.2) - si * 0.35
					if roh:
						s += 1.5 - minf(lim - absf(a) - w / 2, 1.5)
					if s > naj_s:
						naj_s = s
						naj = [stena, a]
			a += 0.1
	if naj.is_empty():
		return null
	var st: String = naj[0]
	var aa: float = naj[1]
	var r2 := _obdlznik(st, aa, w, d)
	podlaha.append(r2)
	steny[st].append([aa - w / 2, aa + w / 2, 0.0, h + 0.08])
	var g: Node3D = m.skupina(_bod_steny(st, aa, 0.0, 0.0), WR[st])
	g.set_meta("stena", st)
	g.set_meta("a", aa)
	pridane.append([st, aa])
	return g


## Miesto na stene pre vec w × h (stred vo výške y_od…y_do); vráti skupinu na stene.
func _na_stenu(w: float, h: float, y_od: float, y_do: float, preferencie := ["back", "left", "right", "front"], medzera := 0.12) -> Node3D:
	var naj_s := -INF
	var naj := []
	for si in preferencie.size():
		var stena: String = preferencie[si]
		var lim := _dlzka(stena)
		var a := -lim + w / 2 + 0.1
		while a <= lim - w / 2 - 0.1:
			var y := y_do
			while y >= y_od - 0.001:
				if _volno_stena(stena, a - w / 2 - medzera, a + w / 2 + medzera, y - h / 2 - medzera, y + h / 2 + medzera):
					# radšej do stredu voľného úseku a vyššie
					var s := -si * 0.5 + y * 0.2 - absf(a) * 0.04
					if s > naj_s:
						naj_s = s
						naj = [stena, a, y]
					break
				y -= 0.1
			a += 0.1
	if naj.is_empty():
		return null
	var st: String = naj[0]
	steny[st].append([float(naj[1]) - w / 2, float(naj[1]) + w / 2, float(naj[2]) - h / 2, float(naj[2]) + h / 2])
	var g: Node3D = m.skupina(_bod_steny(st, naj[1], naj[2], 0.004), WR[st])
	pridane.append([st, naj[1]])
	return g


func _hotovo(g: Node3D, pevne := true) -> void:
	PST._zluc_uzol(g)
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if pevne:
		m.pevny(g)


# --- materiály ------------------------------------------------------------------------------

func _drevo(farba := Color(0.8, 0.62, 0.45), mierka := 2.0, sada := "oak_veneer_01") -> StandardMaterial3D:
	var k := "d|%s|%s|%s" % [sada, farba.to_html(), mierka]
	if _mats.has(k):
		return _mats[k]
	var mt: StandardMaterial3D
	if Z.ma_sadu(sada):
		mt = Z.material_sady(sada, Vector2.ONE, farba).duplicate()
		mt.uv1_triplanar = true
		mt.uv1_scale = Vector3.ONE * mierka
	else:
		mt = StandardMaterial3D.new()
		mt.albedo_color = farba
		mt.roughness = 0.65
	_mats[k] = mt
	return mt


## Natretý povrch (farba so štetcom – jemná normála z dreva pod ňou).
func _nater(c: int, drs := 0.45) -> StandardMaterial3D:
	var k := "n|%x|%s" % [c, drs]
	if _mats.has(k):
		return _mats[k]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color.hex((c << 8) | 0xff)
	mt.roughness = drs
	if Z.ma_sadu("oak_veneer_01"):
		mt.normal_enabled = true
		mt.normal_texture = Z.textura("materialy/oak_veneer_01_nor.jpg", false)
		mt.normal_scale = 0.35
		mt.uv1_triplanar = true
		mt.uv1_scale = Vector3.ONE * 2.0
	_mats[k] = mt
	return mt


func _latka(c: int, sada := "fabric_086", mierka := 4.0) -> StandardMaterial3D:
	var k := "l|%x|%s|%s" % [c, sada, mierka]
	if _mats.has(k):
		return _mats[k]
	var mt: StandardMaterial3D
	if Z.ma_sadu(sada):
		mt = Z.material_sady(sada, Vector2.ONE, Color.hex((c << 8) | 0xff)).duplicate()
		mt.uv1_triplanar = true
		mt.uv1_scale = Vector3.ONE * mierka
	else:
		mt = TV.mat(c, 0.9).duplicate()
	_mats[k] = mt
	return mt


func _glazura(c: int) -> StandardMaterial3D:
	var k := "g|%x" % c
	if _mats.has(k):
		return _mats[k]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color.hex((c << 8) | 0xff)
	mt.roughness = 0.18
	mt.clearcoat_enabled = true
	mt.clearcoat = 0.9
	mt.clearcoat_roughness = 0.12
	if Z.ma_sadu("porcelain_001"):
		mt.normal_enabled = true
		mt.normal_texture = Z.textura("materialy/porcelain_001_nor.jpg", false)
		mt.normal_scale = 0.25
		mt.uv1_triplanar = true
		mt.uv1_scale = Vector3.ONE * 6.0
	_mats[k] = mt
	return mt


func _sklo(c := Color(0.85, 0.92, 0.95, 0.22)) -> StandardMaterial3D:
	var k := "s|%s" % c.to_html()
	if _mats.has(k):
		return _mats[k]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.roughness = 0.05
	mt.metallic_specular = 1.0
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[k] = mt
	return mt


func _textura_mat(t: Texture2D, drs := 0.7) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = t
	mt.roughness = drs
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mt


func _quad(g: Node3D, w: float, h: float, mt: Material, p: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	return TV.mi(g, q, mt, p, rot)


## Tanier: porcelánový okraj a maľovaná plocha (štvorec s priehľadnými rohmi).
## sklon: o koľko je opretý dozadu (0 = zvislo).
func _tanier(g: Node3D, r: float, seed_: int, p: Vector3, sklon := 0.15) -> void:
	var k := "tan%d" % seed_
	if not _mats.has(k):
		var mt := StandardMaterial3D.new()
		mt.albedo_texture = tanier_textura(seed_)
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mt.alpha_scissor_threshold = 0.5
		mt.roughness = 0.18
		mt.clearcoat_enabled = true
		mt.clearcoat = 0.8
		mt.clearcoat_roughness = 0.1
		_mats[k] = mt
	var n := Vector3(0, sin(sklon), cos(sklon))
	TV.cy(g, r * 0.99, r * 0.97, 0.012, _glazura(0xf3f0e8), p, Vector3(PI / 2 - sklon, 0, 0), 30)
	_quad(g, r * 2.0, r * 2.0, _mats[k], p + n * 0.0065, Vector3(-sklon, 0, 0))


## Rúrka medzi dvoma bodmi.
func _rurka(g: Node3D, a: Vector3, b: Vector3, r: float, mt: Material, seg := 10) -> MeshInstance3D:
	var c := TV.cy(g, r, r, a.distance_to(b), mt, (a + b) * 0.5, Vector3.ZERO, seg)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.95 else Vector3.RIGHT).normalized()
	c.basis = Basis(x, y, x.cross(y).normalized())
	return c


# --- obrázky (vyrobené za behu) -------------------------------------------------------------

static var _tex := {}


static func _img_tex(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Stará fotka v sépii: krajina, dom alebo dvojica (len obrysy, nikto konkrétny).
static func foto_textura(seed_: int) -> ImageTexture:
	var k := "foto%d" % seed_
	if _tex.has(k):
		return _tex[k]
	var w := 72
	var h := 96
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var druh := seed_ % 3
	var horizont := rng.randf_range(0.5, 0.62)
	for y in h:
		for x in w:
			var u := float(x) / w
			var v := float(y) / h
			var t := 0.72 - v * 0.25 if v < horizont else 0.45 + (v - horizont) * 0.4
			if druh == 1:
				# dom so strechou
				var dom := u > 0.25 and u < 0.75 and v > 0.42 and v < horizont + 0.08
				var strecha := v > 0.25 and v <= 0.42 and absf(u - 0.5) < (v - 0.25) * 1.5
				if dom:
					t = 0.62
					if absf(u - 0.38) < 0.05 and v > 0.5 and v < 0.58:
						t = 0.25
					if absf(u - 0.62) < 0.05 and v > 0.5 and v < 0.58:
						t = 0.25
				elif strecha:
					t = 0.3
			elif druh == 2:
				# dvojica (obrysy postáv)
				for s in [-1, 1]:
					var cx: float = 0.5 + s * 0.14
					var hlava := Vector2((u - cx) / 0.07, (v - 0.34) / 0.07).length() < 1.0
					var telo := absf(u - cx) < 0.11 - (0.03 if s < 0 else 0.0) and v > 0.4 and v < 0.95
					if hlava or telo:
						t = 0.22 if s > 0 else 0.3
			else:
				# kopce a strom
				var kopec := 0.55 + 0.06 * sin(u * 7.0 + seed_)
				if v > kopec:
					t = 0.38 + (v - kopec) * 0.3
				if Vector2((u - 0.7) / 0.1, (v - 0.4) / 0.14).length() < 1.0:
					t = 0.25
			# zrnitosť, vinetácia, zažltnutie
			var vin := 1.0 - 0.6 * pow(Vector2(u - 0.5, v - 0.5).length() * 1.4, 2.0)
			t = clampf((t + rng.randf_range(-0.04, 0.04)) * vin, 0.03, 1.0)
			img.set_pixel(x, y, Color(t * 1.05 + 0.04, t * 0.92 + 0.02, t * 0.7))
	var tx := _img_tex(img)
	_tex[k] = tx
	return tx


## Tanier s ľudovým vzorom (modrý lem, červené a modré kvety).
static func tanier_textura(seed_: int) -> ImageTexture:
	var k := "tanier%d" % seed_
	if _tex.has(k):
		return _tex[k]
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var lem: Color = [Color(0.13, 0.25, 0.55), Color(0.55, 0.12, 0.1), Color(0.1, 0.38, 0.25)][seed_ % 3]
	var kvet: Color = [Color(0.78, 0.15, 0.12), Color(0.95, 0.72, 0.15), Color(0.2, 0.35, 0.72)][(seed_ + 1) % 3]
	var lupene := rng.randi_range(5, 8)
	var biela := Color(0.95, 0.93, 0.86)
	for y in n:
		for x in n:
			var p := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5) / (n / 2.0)
			var r := p.length()
			var a := atan2(p.y, p.x)
			var c := biela
			if r > 0.86:
				c = lem
			elif r > 0.8:
				c = biela
			elif r > 0.74:
				c = lem.lerp(biela, 0.35)
			elif r > 0.55 and r < 0.7:
				# venček lístkov
				var f := fmod(a / TAU * 16.0 + 16.0, 1.0)
				if absf(f - 0.5) < 0.22 * (1.0 - absf(r - 0.62) / 0.08):
					c = Color(0.18, 0.45, 0.22)
			if r < 0.42:
				# kvet v strede
				var la := cos(a * lupene) * 0.5 + 0.5
				if r < 0.12:
					c = Color(0.95, 0.78, 0.2)
				elif r < 0.18 + 0.22 * la:
					c = kvet.lerp(kvet.lightened(0.3), r * 2.0)
			c = c.lerp(c * 0.92, rng.randf() * 0.5)
			c.a = 1.0 if r <= 0.985 else 0.0
			img.set_pixel(x, y, c)
	var tx := _img_tex(img)
	_tex[k] = tx
	return tx


## Nástenný kalendár: obrázok hore, mriežka dní, červený pásik.
static func kalendar_textura(seed_: int) -> ImageTexture:
	var k := "kal%d" % seed_
	if _tex.has(k):
		return _tex[k]
	var w := 96
	var h := 140
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color(0.96, 0.95, 0.92))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var hora := Color(0.42, 0.52, 0.62)
	for y in 62:
		for x in w:
			var u := float(x) / w
			var v := float(y) / 62.0
			var c := Color(0.55, 0.68, 0.85).lerp(Color(0.9, 0.85, 0.75), v)
			var vrch := 0.45 + 0.25 * absf(fmod(u * 2.3 + seed_ * 0.1, 1.0) - 0.5)
			if v > vrch:
				c = hora.lerp(Color(0.92, 0.94, 0.97), clampf((0.62 - v) * 3.0, 0.0, 1.0)) if v < 0.62 else Color(0.2, 0.42, 0.25).lerp(Color(0.12, 0.25, 0.15), v)
			if x > 4 and x < w - 4 and y > 4:
				img.set_pixel(x, y, c)
	for x in range(4, w - 4):
		for y in range(66, 74):
			img.set_pixel(x, y, Color(0.72, 0.12, 0.1))
	for r in 5:
		for s in 7:
			var x0 := 6 + s * 12
			var y0 := 80 + r * 11
			var vik := s >= 5
			for yy in 7:
				for xx in 8:
					img.set_pixel(x0 + xx, y0 + yy, Color(0.82, 0.3, 0.26) if vik else Color(0.58, 0.58, 0.6))
	# zakrúžkovaný deň
	var cx := 6 + 3 * 12 + 4
	var cy := 80 + 3 * 11 + 3
	for i in 40:
		var a := TAU * i / 40.0
		img.set_pixel(clampi(cx + int(cos(a) * 7), 0, w - 1), clampi(cy + int(sin(a) * 6), 0, h - 1), Color(0.15, 0.2, 0.6))
	var tx := _img_tex(img)
	_tex[k] = tx
	return tx


# --- pani Hrušová: stará izba -----------------------------------------------------------------

## Kachľová pec v kúte: glazované kachlice, rímsa, liatinové dvierka, rúra do steny.
func _p_kachle() -> void:
	var w := 0.92
	var d := 0.62
	var h := 1.86
	var g := _pri_stene(w, d, h, ["back", "left", "right", "front"], true)
	if g == null:
		return
	var tony := [0x3e5a3c, 0x456244, 0x3a5539, 0x4a6648]
	var gl: Array = []
	for t in tony:
		gl.append(_glazura(t))
	var spara := TV.mat(0xcfc6b4, 0.9)
	var liatina := TV.kov(0x1b1b1c, 0.6)
	var mosadz := TV.kov(0xb8923e, 0.3)
	# sokel a jadro (škáry medzi kachlicami)
	TV.rb(g, w + 0.04, 0.12, d + 0.04, 0.01, TV.mat(0x3a332d, 0.8), Vector3(0, 0.06, d / 2))
	TV.bx(g, Vector3(w - 0.01, h - 0.3, d - 0.01), spara, Vector3(0, 0.12 + (h - 0.3) / 2, d / 2))
	# kachlice spredu a z bokov (každá trocha iný odtieň glazúry)
	var kx := 5
	var ky := 7
	var tw := w / kx
	var th := (h - 0.42) / ky
	for iy in ky:
		var y := 0.12 + th * (iy + 0.5)
		for ix in kx:
			var x := -w / 2 + tw * (ix + 0.5)
			TV.rb(g, tw - 0.008, th - 0.008, 0.03, 0.006, gl[(ix * 3 + iy * 7) % gl.size()], Vector3(x, y, d - 0.008))
		for s in [-1.0, 1.0]:
			for iz in 3:
				var z := 0.04 + (d - 0.08) / 3.0 * (iz + 0.5)
				var kach := TV.rb(g, 0.03, th - 0.008, (d - 0.08) / 3.0 - 0.008, 0.006, gl[(iz * 5 + iy * 3 + int(s + 1)) % gl.size()], Vector3(s * (w / 2 - 0.008), y, z))
				kach.name = "Kachlica"
	# rímsa a vrchná časť
	var ry := 0.12 + th * ky
	TV.rb(g, w + 0.06, 0.06, d + 0.05, 0.015, gl[0], Vector3(0, ry + 0.03, d / 2))
	TV.rb(g, w - 0.04, 0.2, d - 0.06, 0.01, gl[1], Vector3(0, ry + 0.16, d / 2 - 0.02))
	TV.rb(g, w + 0.03, 0.05, d + 0.02, 0.015, gl[2], Vector3(0, ry + 0.285, d / 2))
	# dvierka na prikladanie a popolník
	var dv := Node3D.new()
	dv.position = Vector3(0, 0.42, d + 0.012)
	g.add_child(dv)
	TV.rb(dv, 0.3, 0.26, 0.02, 0.01, liatina, Vector3.ZERO)
	TV.rb(dv, 0.24, 0.2, 0.012, 0.01, TV.kov(0x262626, 0.55), Vector3(0, 0, 0.012))
	for i in 3:
		TV.bx(dv, Vector3(0.18, 0.012, 0.006), liatina, Vector3(0, -0.05 + i * 0.05, 0.02))
	TV.rb(dv, 0.06, 0.018, 0.02, 0.006, mosadz, Vector3(0.09, 0, 0.028))
	TV.rb(g, 0.26, 0.1, 0.02, 0.008, liatina, Vector3(0, 0.2, d + 0.012))
	TV.rb(g, 0.05, 0.015, 0.02, 0.005, mosadz, Vector3(0, 0.2, d + 0.03))
	# dymovod do steny
	_rurka(g, Vector3(0, ry + 0.3, d * 0.45), Vector3(0, ry + 0.62, d * 0.45), 0.07, liatina, 16)
	_rurka(g, Vector3(0, ry + 0.62, d * 0.45), Vector3(0, ry + 0.62, -0.02), 0.07, liatina, 16)
	TV.cy(g, 0.09, 0.09, 0.012, liatina, Vector3(0, ry + 0.62, 0.004), Vector3(PI / 2, 0, 0), 16)
	# na peci sušiace sa papuče a hrnček
	TV.rb(g, 0.1, 0.04, 0.26, 0.02, _latka(0x7a2b28), Vector3(-0.2, ry + 0.33, d * 0.55))
	TV.rb(g, 0.1, 0.04, 0.26, 0.02, _latka(0x7a2b28), Vector3(-0.08, ry + 0.33, d * 0.5)).rotation.y = 0.15
	TV.lathe(g, [[0.0, 0.0], [0.035, 0.0], [0.04, 0.09], [0.0, 0.09]], _glazura(0xe8e2d4), Vector3(0.24, ry + 0.31, d * 0.6))
	_hotovo(g)


## Kredenc: dole dvierka a šuflíky, hore presklená vitrína s tanierikmi a šálkami.
func _p_kredenc() -> void:
	var w := 1.12
	var d := 0.5
	var h := 1.98
	var g := _pri_stene(w, d, h, ["left", "right", "back", "front"])
	if g == null:
		return
	var nat := _nater(0xe7e0cc, 0.42)
	var hrana := _nater(0xcfc4a6, 0.45)
	var vnutro := _nater(0xb9c9c4, 0.6)
	var mosadz := TV.kov(0xb8923e, 0.3)
	# nožičky a spodná skriňa
	for sx in [-1.0, 1.0]:
		for sz in [0.06, d - 0.06]:
			TV.lathe(g, [[0.0, 0.0], [0.022, 0.0], [0.03, 0.05], [0.026, 0.08], [0.0, 0.08]], hrana, Vector3(sx * (w / 2 - 0.05), 0, sz))
	TV.rb(g, w, 0.82, d, 0.01, nat, Vector3(0, 0.08 + 0.41, d / 2))
	TV.rb(g, w + 0.05, 0.04, d + 0.05, 0.012, hrana, Vector3(0, 0.92, d / 2 + 0.01))
	# šuflíky a dvierka s kazetami
	for s in [-1.0, 1.0]:
		TV.rb(g, w / 2 - 0.04, 0.14, 0.02, 0.008, nat, Vector3(s * w / 4, 0.8, d + 0.005))
		TV.cy(g, 0.012, 0.009, 0.02, mosadz, Vector3(s * w / 4, 0.8, d + 0.025), Vector3(PI / 2, 0, 0), 10)
		TV.rb(g, w / 2 - 0.04, 0.5, 0.02, 0.008, nat, Vector3(s * w / 4, 0.42, d + 0.005))
		TV.rb(g, w / 2 - 0.14, 0.38, 0.01, 0.01, hrana, Vector3(s * w / 4, 0.42, d + 0.018))
		TV.cy(g, 0.011, 0.008, 0.02, mosadz, Vector3(s * (0.06), 0.5, d + 0.025), Vector3(PI / 2, 0, 0), 10)
	# horná vitrína (užšia, ustúpená)
	var hd := d * 0.62
	var y0 := 1.0
	var vh := 0.86
	TV.bx(g, Vector3(w - 0.06, vh, 0.02), vnutro, Vector3(0, y0 + vh / 2, 0.02))
	for s in [-1.0, 1.0]:
		TV.bx(g, Vector3(0.03, vh, hd), nat, Vector3(s * (w / 2 - 0.045), y0 + vh / 2, hd / 2))
	TV.bx(g, Vector3(w - 0.06, 0.02, hd), nat, Vector3(0, y0 + 0.01, hd / 2))
	TV.bx(g, Vector3(w - 0.06, 0.015, hd - 0.02), nat, Vector3(0, y0 + 0.43, hd / 2))
	# rímsa na vrchu
	TV.rb(g, w, 0.05, hd + 0.04, 0.01, nat, Vector3(0, y0 + vh + 0.025, hd / 2))
	TV.rb(g, w + 0.06, 0.04, hd + 0.08, 0.012, hrana, Vector3(0, y0 + vh + 0.07, hd / 2 + 0.01))
	# presklené dvierka s priečkami
	var sk := _sklo(Color(0.86, 0.92, 0.94, 0.16))
	for s in [-1.0, 1.0]:
		var dx: float = s * (w / 4 - 0.008)
		var dw := w / 2 - 0.05
		_quad(g, dw - 0.05, vh - 0.08, sk, Vector3(dx, y0 + vh / 2, hd + 0.004))
		for k2 in [[dw, 0.035, 0.0, vh / 2 - 0.018], [dw, 0.035, 0.0, -vh / 2 + 0.018], [0.035, vh, dw / 2 - 0.018, 0.0], [0.035, vh, -dw / 2 + 0.018, 0.0], [dw, 0.02, 0.0, 0.0], [0.02, vh, 0.0, 0.0]]:
			TV.bx(g, Vector3(k2[0], k2[1], 0.022), nat, Vector3(dx + k2[2], y0 + vh / 2 + k2[3], hd + 0.008))
		TV.cy(g, 0.01, 0.008, 0.02, mosadz, Vector3(s * 0.04, y0 + vh / 2, hd + 0.028), Vector3(PI / 2, 0, 0), 10)
	# taniere opreté o zadnú stenu a šálky na poličkách
	for police in [y0 + 0.02, y0 + 0.445]:
		for i in 4:
			var x := -w / 2 + 0.16 + i * 0.26
			_tanier(g, 0.1, i + int(police * 10), Vector3(x, police + 0.105, 0.055), 0.18)
			if i % 2 == 0:
				TV.lathe(g, [[0.0, 0.0], [0.025, 0.0], [0.034, 0.05], [0.036, 0.062], [0.0, 0.062]], _glazura(0xf2efe6), Vector3(x + 0.13, police + 0.004, hd * 0.6))
	_hotovo(g)
	# na doske kredenca petrolejová lampa a džbán, navrchu hodiny
	_model_do("vintage_oil_lamp", g, Vector3(-0.33, 0.94, hd + (d - hd) * 0.5), 0.3, 0.8)
	_model_do("jug_01", g, Vector3(0.3, 0.94, hd + (d - hd) * 0.5), -0.5, 0.85)
	_model_do("mantel_clock_01", g, Vector3(0, y0 + vh + 0.09, hd * 0.5), 0.0, 0.9)


## Kreslo: čalúnené sedadlo a operadlo, oblé opierky, drevené nožičky, háčkovaná dečka a pléd.
func _p_kreslo() -> void:
	var w := 0.76
	var d := 0.78
	var g := _pri_stene(w, d, 1.0, ["front", "left", "right", "back"])
	if g == null:
		return
	var calun := _latka(0x6e4a3a, "velour_velvet" if Z.ma_sadu("velour_velvet") else "fabric_086", 3.0)
	var drevo := _drevo(Color(0.45, 0.3, 0.2), 2.0)
	var biela := _latka(0xf0ece0, "fabric_086", 9.0)
	for sx in [-1.0, 1.0]:
		for sz in [0.1, d - 0.08]:
			TV.cy(g, 0.022, 0.016, 0.14, drevo, Vector3(sx * (w / 2 - 0.08), 0.07, sz), Vector3(0, 0, 0), 10)
	TV.rb(g, w, 0.2, d - 0.04, 0.05, calun, Vector3(0, 0.24, d / 2))
	TV.rb(g, w - 0.24, 0.14, d - 0.22, 0.05, calun, Vector3(0, 0.39, d / 2 + 0.07))
	var op := TV.rb(g, w - 0.1, 0.62, 0.2, 0.07, calun, Vector3(0, 0.62, 0.14))
	op.rotation.x = -0.12
	for s in [-1.0, 1.0]:
		TV.rb(g, 0.13, 0.34, d - 0.1, 0.06, calun, Vector3(s * (w / 2 - 0.065), 0.45, d / 2 + 0.02))
	# dečka na operadle
	var dk := TV.cy(g, 0.13, 0.13, 0.004, biela, Vector3(0, 0.82, 0.255), Vector3(PI / 2 - 0.12, 0, 0), 24)
	dk.scale = Vector3(1.3, 1, 0.75)
	# pléd prehodený cez opierku
	TV.rb(g, 0.16, 0.22, 0.45, 0.04, _latka(0xffffff, "wool_boucle", 2.5) if Z.ma_sadu("wool_boucle") else _latka(0x8a3b2c, "fabric_086", 6.0), Vector3(w / 2 - 0.06, 0.56, d / 2 + 0.04))
	_hotovo(g)


## Okrúhly stolík s háčkovanou dečkou a starým lampovým rádiom.
func _p_stolik_radio() -> void:
	var g := _pri_stene(0.56, 0.56, 1.0, ["front", "right", "left", "back"])
	if g == null:
		return
	var drevo := _drevo(Color(0.5, 0.33, 0.2), 2.0)
	var stred := Vector3(0, 0, 0.28)
	TV.cy(g, 0.27, 0.27, 0.03, drevo, stred + Vector3(0, 0.68, 0), Vector3.ZERO, 32)
	TV.lathe(g, [[0.0, 0.0], [0.14, 0.0], [0.15, 0.03], [0.05, 0.08], [0.035, 0.25], [0.05, 0.4], [0.03, 0.55], [0.045, 0.66], [0.0, 0.66]], drevo, stred)
	TV.cy(g, 0.2, 0.2, 0.004, _latka(0xf2eee2, "fabric_086", 9.0), stred + Vector3(0, 0.697, 0), Vector3.ZERO, 28)
	# rádio: lakovaná drevená skrinka, látková mriežka, stupnica, gombíky
	var r := Node3D.new()
	r.position = stred + Vector3(0, 0.7, 0.02)
	r.rotation.y = -0.25
	g.add_child(r)
	var skr := _drevo(Color(0.42, 0.24, 0.13), 3.0)
	TV.rb(r, 0.42, 0.26, 0.2, 0.025, skr, Vector3(0, 0.13, 0))
	TV.rb(r, 0.36, 0.13, 0.01, 0.01, _latka(0xc9b68e, "fabric_086", 14.0), Vector3(0, 0.165, 0.098))
	for i in 4:
		TV.bx(r, Vector3(0.006, 0.12, 0.012), skr, Vector3(-0.12 + i * 0.08, 0.165, 0.103))
	var st := StandardMaterial3D.new()
	st.albedo_color = Color(0.92, 0.82, 0.55)
	st.emission_enabled = true
	st.emission = Color(0.6, 0.45, 0.2)
	st.emission_energy_multiplier = 0.15
	TV.rb(r, 0.3, 0.04, 0.008, 0.006, st, Vector3(0, 0.06, 0.1))
	for x in [-0.15, 0.15]:
		TV.cy(r, 0.018, 0.02, 0.02, TV.plast(0x2b1d14, 0.4, 0.4), Vector3(x, 0.06, 0.106), Vector3(PI / 2, 0, 0), 14)
	_hotovo(g)


## Prútený kôš s polenami pri peci.
func _p_kos_drevo() -> void:
	var g := _pri_stene(0.5, 0.42, 0.5, ["back", "left", "right", "front"])
	if g == null:
		return
	var prut := _prutie(false)
	var c := Vector3(0, 0, 0.22)
	TV.lathe(g, [[0.0, 0.0], [0.2, 0.0], [0.22, 0.04], [0.24, 0.3], [0.245, 0.32], [0.23, 0.32], [0.215, 0.04], [0.0, 0.04]], prut, c, Vector3.ZERO, 24).scale = Vector3(1.0, 1.0, 0.8)
	# dve uchá z prútia
	for s in [-1.0, 1.0]:
		var u := TV.cy(g, 0.06, 0.06, 0.012, prut, c + Vector3(s * 0.235, 0.32, 0), Vector3(0, 0, PI / 2), 12)
		u.scale = Vector3(1, 1, 0.5)
	var kora := _drevo(Color(0.6, 0.48, 0.38), 5.0, "bark_brown_02" if Z.ma_sadu("bark_brown_02") else "oak_veneer_01")
	var rez := TV.mat(0xc8a070, 0.8)
	for i in 7:
		var p := c + Vector3(_rng.randf_range(-0.13, 0.13), 0.28 + (i / 4) * 0.08, _rng.randf_range(-0.1, 0.1))
		var poleno := Node3D.new()
		poleno.position = p
		poleno.rotation = Vector3(PI / 2 + _rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.6, 0.6), 0)
		g.add_child(poleno)
		var rr := _rng.randf_range(0.035, 0.05)
		TV.cy(poleno, rr, rr, 0.34, kora, Vector3.ZERO, Vector3.ZERO, 7)
		for s in [-1.0, 1.0]:
			TV.cy(poleno, rr - 0.004, rr - 0.004, 0.003, rez, Vector3(0, s * 0.171, 0), Vector3.ZERO, 7)
	_hotovo(g)


## Drevená stolička (model z balíka).
func _p_stolicka() -> void:
	var g := _pri_stene(0.5, 0.5, 0.95, ["right", "left", "front", "back"])
	if g == null:
		return
	var s := Node3D.new()
	s.position = Vector3(0, 0, 0.25)
	s.rotation.y = PI + _rng.randf_range(-0.3, 0.3)
	g.add_child(s)
	_stolicka(s, Color(0.55, 0.36, 0.22))
	m.pevny(g)


## Jednoduchá drevená stolička (kuchynská): kužeľové nohy, priečky, sedák, operadlo s priečkami.
## Predok smeruje k −Z (ako postavy), sedí sa smerom k −Z.
func _stolicka(s: Node3D, farba: Color, mierka := 1.0) -> void:
	var dr := _drevo(farba, 2.5)
	var k := mierka
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var vys := 0.45 * k if sz < 0 else 0.92 * k
			var nz := TV.cy(s, 0.016 * k, 0.012 * k, vys, dr, Vector3(sx * 0.19 * k, vys / 2, sz * 0.18 * k), Vector3.ZERO, 8)
			nz.name = "Noha"
		# bočné priečky
		TV.cy(s, 0.009 * k, 0.009 * k, 0.34 * k, dr, Vector3(sx * 0.19 * k, 0.17 * k, 0), Vector3(PI / 2, 0, 0), 6)
	TV.cy(s, 0.009 * k, 0.009 * k, 0.36 * k, dr, Vector3(0, 0.2 * k, -0.18 * k), Vector3(0, 0, PI / 2), 6)
	TV.rb(s, 0.44 * k, 0.035 * k, 0.42 * k, 0.012, dr, Vector3(0, 0.465 * k, 0))
	TV.rb(s, 0.4 * k, 0.07 * k, 0.025 * k, 0.01, dr, Vector3(0, 0.86 * k, 0.18 * k))
	for i in 3:
		TV.cy(s, 0.008 * k, 0.008 * k, 0.33 * k, dr, Vector3((-0.08 + i * 0.08) * k, 0.65 * k, 0.18 * k), Vector3.ZERO, 6)


## Izbová kvetina v kvetináči (model z balíka).
func _p_kvetina() -> void:
	var g := _pri_stene(0.45, 0.45, 1.1, ["front", "left", "right", "back"], true)
	if g == null:
		return
	var s := Node3D.new()
	s.position = Vector3(0, 0, 0.23)
	g.add_child(s)
	if not m.model_do("potted_plant_02", s, Vector3(0.42, 1.0, 0.42)):
		TV.lathe(s, [[0.0, 0.0], [0.13, 0.0], [0.17, 0.3], [0.0, 0.3]], TV.mat(0xa3532f, 0.8), Vector3.ZERO)
		PST._gula(s, 0.22, TV.mat(0x2f5a2a, 0.8), Vector3(0, 0.55, 0))
	m.pevny(g)


## Drevený kríž s korpusom (v dedinských izbách visí nad dverami či stolom).
func _p_kriz() -> void:
	var g := _na_stenu(0.3, 0.46, 1.95, 2.25, ["back", "left", "right", "front"])
	if g == null:
		return
	_kriz(g, 1.0)


func _kriz(g: Node3D, mierka: float) -> void:
	var dr := _drevo(Color(0.38, 0.22, 0.13), 3.0)
	var kov := TV.kov(0xb79a5a, 0.35)
	var s := mierka
	TV.rb(g, 0.04 * s, 0.46 * s, 0.025 * s, 0.004, dr, Vector3(0, 0, 0.0125 * s))
	TV.rb(g, 0.28 * s, 0.04 * s, 0.025 * s, 0.004, dr, Vector3(0, 0.1 * s, 0.0125 * s))
	# korpus (zjednodušený, kovový)
	PST._gula(g, 0.016 * s, kov, Vector3(0, 0.135 * s, 0.03 * s), Vector3(1, 1.1, 0.8))
	PST._caps(g, 0.016 * s, 0.13 * s, kov, Vector3(0, 0.05 * s, 0.03 * s))
	for x in [-1.0, 1.0]:
		PST._caps(g, 0.007 * s, 0.12 * s, kov, Vector3(x * 0.06 * s, 0.1 * s, 0.032 * s), Vector3(0, 0, PI / 2 + x * 0.2))
	PST._caps(g, 0.009 * s, 0.13 * s, kov, Vector3(0, -0.05 * s, 0.03 * s))
	TV.rb(g, 0.06 * s, 0.015 * s, 0.003, 0.002, TV.mat(0xf2efe6, 0.6), Vector3(0, 0.185 * s, 0.027 * s))
	PST._zluc_uzol(g)


## Skupina zarámovaných starých fotiek.
func _p_fotky() -> void:
	var g := _na_stenu(0.8, 0.42, 1.45, 1.75, ["right", "left", "back", "front"])
	if g == null:
		return
	var ram := _drevo(Color(0.35, 0.2, 0.1), 4.0)
	var zlato := TV.kov(0xb8923e, 0.35)
	var pos := [[-0.25, 0.04, 0.2, 0.26], [0.03, -0.02, 0.26, 0.34], [0.29, 0.06, 0.18, 0.24]]
	for i in pos.size():
		var p: Array = pos[i]
		var r := Node3D.new()
		r.position = Vector3(p[0], p[1], 0)
		r.rotation.z = _rng.randf_range(-0.025, 0.025)
		g.add_child(r)
		TV.rb(r, p[2] + 0.04, p[3] + 0.04, 0.018, 0.004, ram if i != 1 else zlato, Vector3(0, 0, 0.009))
		TV.rb(r, p[2] + 0.005, p[3] + 0.005, 0.004, 0.002, TV.mat(0xe9e2d0, 0.8), Vector3(0, 0, 0.018))
		_quad(r, p[2] - 0.04, p[3] - 0.05, _textura_mat(foto_textura(i + 3 * (abs(hash(kap.get("short", ""))) % 5)), 0.5), Vector3(0, 0.005, 0.0205))
		_quad(r, p[2] - 0.035, p[3] - 0.045, _sklo(Color(1, 1, 1, 0.06)), Vector3(0, 0.005, 0.022))
	PST._zluc_uzol(g)


## Polička na tanieriky s ľudovými vzormi.
func _p_taniere() -> void:
	var g := _na_stenu(0.92, 0.36, 1.6, 2.1, ["back", "right", "left", "front"])
	if g == null:
		return
	var dr := _drevo(Color(0.5, 0.33, 0.2), 3.0)
	TV.rb(g, 0.92, 0.025, 0.11, 0.006, dr, Vector3(0, -0.16, 0.055))
	TV.rb(g, 0.92, 0.02, 0.03, 0.005, dr, Vector3(0, -0.12, 0.1))
	for s in [-1.0, 1.0]:
		var konz := TV.rb(g, 0.02, 0.14, 0.09, 0.004, dr, Vector3(s * 0.4, -0.22, 0.045))
		konz.rotation.x = 0.0
	TV.rb(g, 0.92, 0.04, 0.012, 0.004, dr, Vector3(0, 0.15, 0.006))
	for i in 4:
		_tanier(g, 0.1, 10 + i, Vector3(-0.33 + i * 0.22, -0.03, 0.04), 0.12)
	PST._zluc_uzol(g)


## Vešiak s háčikmi: kabát a klobúk.
func _p_vesiak() -> void:
	var g := _na_stenu(0.7, 1.0, 1.5, 1.6, ["front", "left", "right", "back"])
	if g == null:
		return
	_vesiak(g, [[0x3d3a36, "kabat"], [0x5b2f2a, "satka"], [0x4b4033, "klobuk"]])


func _vesiak(g: Node3D, veci: Array, sirka := 0.7) -> void:
	var dr := _drevo(Color(0.42, 0.27, 0.16), 3.0)
	var kov := TV.kov(0x2a2a2a, 0.4)
	TV.rb(g, sirka, 0.09, 0.022, 0.008, dr, Vector3(0, 0.42, 0.011))
	var n := veci.size()
	for i in n:
		var x := -sirka / 2 + sirka / (n + 1) * (i + 1)
		_rurka(g, Vector3(x, 0.42, 0.02), Vector3(x, 0.45, 0.08), 0.006, kov, 8)
		PST._gula(g, 0.01, kov, Vector3(x, 0.452, 0.08))
		var v: Array = veci[i]
		var lt := _latka(int(v[0]), "fabric_086", 5.0)
		match str(v[1]):
			"kabat":
				_kabat(g, Vector3(x, 0.0, 0.1), 0.0, int(v[0]))
			"bunda":
				# pracovná (hasičská) bunda: telo, rukávy, golier, zips, reflexné pásy
				var bz := Vector3(x, 0.0, 0.11)
				TV.lathe(g, [[0.0, -0.34], [0.2, -0.34], [0.215, -0.3], [0.21, 0.1], [0.18, 0.27], [0.07, 0.37], [0.0, 0.38]], lt, bz, Vector3.ZERO, 22).scale = Vector3(1, 1, 0.42)
				var refl := _reflex()
				for sr in [-1.0, 1.0]:
					var ruk := PST._caps(g, 0.05, 0.55, lt, bz + Vector3(sr * 0.21, -0.03, 0.0), Vector3(0, 0, sr * 0.07))
					ruk.scale = Vector3(1, 1, 0.8)
					var pr := TV.cy(g, 0.052, 0.052, 0.035, refl, bz + Vector3(sr * 0.225, -0.15, 0.0), Vector3(0, 0, sr * 0.07), 14)
					pr.scale = Vector3(1, 1, 0.8)
				for yy in [-0.2, -0.08]:
					TV.bx(g, Vector3(0.4, 0.035, 0.008), refl, bz + Vector3(0, yy, 0.088))
				TV.bx(g, Vector3(0.012, 0.66, 0.006), TV.mat(0x14161a, 0.5), bz + Vector3(0, 0.0, 0.092))
				TV.rb(g, 0.2, 0.07, 0.07, 0.025, lt, bz + Vector3(0, 0.33, 0.02))
			"klobuk":
				TV.cy(g, 0.15, 0.15, 0.012, lt, Vector3(x, 0.4, 0.15), Vector3(0.3, 0, 0), 26)
				TV.lathe(g, [[0.0, 0.0], [0.09, 0.0], [0.085, 0.09], [0.06, 0.11], [0.0, 0.11]], lt, Vector3(x, 0.405, 0.15), Vector3(0.3, 0, 0), 22)
				TV.cy(g, 0.091, 0.091, 0.02, TV.mat(0x221d18, 0.6), Vector3(x, 0.415, 0.15), Vector3(0.3, 0, 0), 22)
			"satka":
				var sa := TV.rb(g, 0.3, 0.5, 0.02, 0.04, _latka(0xffffff, "fabric_pattern_07", 3.0) if Z.ma_sadu("fabric_pattern_07") else _latka(int(v[0]), "fabric_086", 8.0), Vector3(x, 0.17, 0.1))
				sa.rotation.z = 0.08
			"detska":
				# detská bundička s kapucňou: telo, rukávy, zips, vrecká, reflexný prúžok
				var dz := Vector3(x, 0.08, 0.09)
				TV.lathe(g, [[0.0, -0.2], [0.105, -0.2], [0.112, -0.16], [0.108, 0.12], [0.09, 0.22], [0.045, 0.28], [0.0, 0.29]], lt, dz, Vector3.ZERO, 20).scale = Vector3(1, 1, 0.5)
				for sr in [-1.0, 1.0]:
					var ruk := PST._caps(g, 0.03, 0.3, lt, dz + Vector3(sr * 0.108, 0.03, 0.0), Vector3(0, 0, sr * 0.1))
					ruk.scale = Vector3(1, 1, 0.8)
					TV.cy(g, 0.031, 0.031, 0.022, _latka(0x2a2a2a, "fabric_086", 8.0), dz + Vector3(sr * 0.12, -0.11, 0.0), Vector3(0, 0, sr * 0.1), 12).scale = Vector3(1, 1, 0.8)
					TV.rb(g, 0.05, 0.045, 0.01, 0.01, lt, dz + Vector3(sr * 0.05, -0.1, 0.054))
				PST._gula(g, 0.07, lt, dz + Vector3(0, 0.27, -0.025), Vector3(1, 1.0, 0.7), false, Vector3.ZERO, 14)
				TV.bx(g, Vector3(0.007, 0.42, 0.004), TV.mat(0x2a2a2a, 0.5), dz + Vector3(0, 0.02, 0.057))
				TV.bx(g, Vector3(0.2, 0.018, 0.004), _reflex(), dz + Vector3(0, -0.03, 0.056))
	PST._zluc_uzol(g)


func _p_kalendar() -> void:
	var g := _na_stenu(0.34, 0.5, 1.5, 1.7, ["left", "right", "back", "front"])
	if g == null:
		return
	var papier := _textura_mat(kalendar_textura(abs(hash(kap.get("short", ""))) % 97), 0.85)
	var q := _quad(g, 0.3, 0.44, papier, Vector3(0, 0, 0.004))
	q.rotation.z = _rng.randf_range(-0.03, 0.03)
	TV.bx(g, Vector3(0.31, 0.012, 0.006), TV.kov(0x9a9a9a, 0.4), Vector3(0, 0.22, 0.006))
	TV.cy(g, 0.004, 0.004, 0.02, TV.kov(0x777777, 0.4), Vector3(0, 0.245, 0.01), Vector3(PI / 2, 0, 0), 6)
	PST._zluc_uzol(g)


## Muškáty v hlinenom kvetináči na každom okne (červené kvety, zúbkované listy).
func _p_muskaty() -> void:
	for f in kap.get("furn", []):
		if str(f[0]) != "window":
			continue
		var st: String = str(f[3]) if f.size() > 3 else "back"
		# na vnútornom parapete (je zapustený v múre, vrch 45 cm pod stredom okna)
		var g: Node3D = m.skupina(_bod_steny(st, float(f[1]), float(f[2]) - 0.45, 0.0), WR[st])
		for i in 2:
			_muskat(g, Vector3(-0.24 + i * 0.48, 0.0, -0.08), i)
		_hotovo(g, false)
		pridane.append([st, float(f[1])])


# --- spoločné kúsky -------------------------------------------------------------------------

## Kabát zavesený na vešiačiku (p = miesto háčika, kabát visí pod ním).
func _kabat(par: Node3D, p: Vector3, ry: float, farba: int) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = ry
	par.add_child(n)
	var lt := _latka(farba + 0x101010, "caban", 4.0) if Z.ma_sadu("caban") else _latka(farba, "fabric_086", 5.0)
	TV.lathe(n, [[0.0, -0.62], [0.2, -0.62], [0.215, -0.3], [0.2, 0.05], [0.2, 0.2], [0.17, 0.3], [0.07, 0.38], [0.0, 0.39]], lt, Vector3.ZERO, Vector3.ZERO, 24).scale = Vector3(1, 1, 0.38)
	var tmave := TV.mat(0x1f1c19, 0.7)
	for sr in [-1.0, 1.0]:
		var ruk := PST._caps(n, 0.048, 0.62, lt, Vector3(sr * 0.2, -0.04, 0.01), Vector3(0, 0, sr * 0.08))
		ruk.scale = Vector3(1, 1, 0.8)
		var gl := TV.rb(n, 0.08, 0.2, 0.02, 0.01, _latka(farba + 0x0a0a0a, "fabric_086", 5.0), Vector3(sr * 0.05, 0.3, 0.075))
		gl.rotation.z = -sr * 0.45
		TV.rb(n, 0.12, 0.015, 0.02, 0.005, tmave, Vector3(sr * 0.1, -0.22, 0.078))
	TV.rb(n, 0.012, 0.6, 0.02, 0.005, tmave, Vector3(0.02, -0.2, 0.08))
	for b in 3:
		PST._gula(n, 0.011, TV.plast(0x2a2520, 0.35), Vector3(-0.03, 0.12 - b * 0.16, 0.08), Vector3(1, 1, 0.5))
	_rurka(n, Vector3(-0.19, 0.31, -0.01), Vector3(0.19, 0.31, -0.01), 0.008, _drevo(Color(0.6, 0.42, 0.25)), 8)
	PST._zluc_uzol(n)


## Muškát v hlinenom kvetináči (p = spodok kvetináča).
func _muskat(g: Node3D, p: Vector3, i: int, kvet_c := 0xc8192a) -> void:
	var hlina := _hlina()
	var list_ := TV.mat(0x3c6b2c, 0.75)
	var kvet := TV.mat(kvet_c, 0.6)
	TV.lathe(g, [[0.0, 0.0], [0.065, 0.0], [0.085, 0.13], [0.092, 0.13], [0.092, 0.15], [0.0, 0.15]], hlina, p)
	TV.cy(g, 0.08, 0.08, 0.01, TV.mat(0x3b2a1e, 0.95), p + Vector3(0, 0.14, 0))
	for j in 9:
		var a := TAU * j / 9.0 + i
		var rr := 0.06 + (j % 3) * 0.025
		var lp := PST._gula(g, 0.035, list_, p + Vector3(cos(a) * rr, 0.17 + (j % 2) * 0.03, sin(a) * rr * 0.7), Vector3(1.2, 0.35, 1.2), false, Vector3.ZERO, 10)
		lp.rotation.z = (j % 3) * 0.2
	for j in 5:
		var a := TAU * j / 5.0 + i * 0.7
		var c := p + Vector3(cos(a) * 0.06, 0.27 + (j % 2) * 0.05, sin(a) * 0.04)
		_rurka(g, p + Vector3(0, 0.15, 0), c, 0.004, list_, 6)
		for kk in 6:
			PST._gula(g, 0.016, kvet, c + Vector3(cos(kk) * 0.018, sin(kk * 1.7) * 0.01 + 0.012, sin(kk) * 0.018), Vector3.ONE, false, Vector3.ZERO, 8)


## Reflexný pás (svieti, keď naň padne svetlo baterky).
func _reflex() -> StandardMaterial3D:
	if _mats.has("reflex"):
		return _mats["reflex"]
	var r := StandardMaterial3D.new()
	r.albedo_color = Color(0.78, 0.8, 0.72)
	r.metallic = 0.65
	r.roughness = 0.22
	r.emission_enabled = true
	r.emission = Color(0.35, 0.37, 0.3)
	r.emission_energy_multiplier = 0.12
	_mats["reflex"] = r
	return r


## Voľné miesto na doske stola – ďalej od vecí, ktoré na ňom ležia. Vráti [Vector3] alebo [].
func _na_stole(okraj := 0.15, druhy := ["table", "rtable", "ktable"], odstup := 0.3, len_stol := Rect2()) -> Array:
	var veci: Array = na_stoloch.duplicate()
	for c in kap.get("cont", []):
		veci.append(Vector2(float(c.get("x", 0.0)), float(c.get("z", 0.0))))
	for it in kap.get("items", []) + kap.get("decoys", []):
		if it.has("at"):
			veci.append(Vector2(float(it["at"][0]), float(it["at"][2])))
	var naj := Vector3.ZERO
	var naj_s := -INF
	for sv in stoly_v:
		if not str(sv[2]) in druhy:
			continue
		var r: Rect2 = sv[0]
		if len_stol.has_area() and r != len_stol:
			continue
		var stred := r.get_center()
		var okruhly := str(sv[2]) == "rtable"
		var x := r.position.x + okraj
		while x <= r.end.x - okraj + 0.001:
			var z := r.position.y + okraj
			while z <= r.end.y - okraj + 0.001:
				var bod := Vector2(x, z)
				if not okruhly or bod.distance_to(stred) <= minf(r.size.x, r.size.y) / 2.0 - okraj:
					var d := 9.0
					for v in veci:
						d = minf(d, bod.distance_to(v))
					if d >= odstup:
						var sk := minf(d, 0.7) - bod.distance_to(stred) * 0.4 + _rng.randf() * 0.05
						if sk > naj_s:
							naj_s = sk
							naj = Vector3(x, float(sv[1]), z)
				z += 0.05
			x += 0.05
	if naj_s == -INF:
		return []
	na_stoloch.append(Vector2(naj.x, naj.z))
	pridane.append(["stol", naj])
	return [naj]


## Prútie (kôš, opletenie demižóna) – fotografia vŕbového pletiva.
func _prutie(svetle := true) -> StandardMaterial3D:
	if Z.ma_sadu("wicker_004"):
		return _drevo(Color(1.0, 0.93, 0.82) if svetle else Color(0.78, 0.66, 0.52), 7.0, "wicker_004")
	var sada := "bark_brown_02" if Z.ma_sadu("bark_brown_02") else "oak_veneer_01"
	return _drevo(Color(0.92, 0.74, 0.5) if svetle else Color(0.7, 0.52, 0.34), 9.0, sada)


## Fotografická sada s náhradou, keď v balíku ešte nie je (starší balík).
func _sada(sada: String, farba: Color, mierka: float, nahrada: Material, kov := false) -> Material:
	if not Z.ma_sadu(sada):
		return nahrada
	var k := "f|%s|%s|%s|%s" % [sada, farba.to_html(), mierka, kov]
	if not _mats.has(k):
		var mt: StandardMaterial3D = Z.material_sady(sada, Vector2.ONE, farba, kov).duplicate()
		mt.uv1_triplanar = true
		mt.uv1_scale = Vector3.ONE * mierka
		_mats[k] = mt
	return _mats[k]


## Pálená hlina (kvetináče).
func _hlina() -> Material:
	return _sada("clay_003", Color(0.95, 0.82, 0.74), 5.0, TV.mat(0xa4532f, 0.85))


## Smaltovaný plech s oprýskanými miestami (hrnce, kanvice).
func _smalt(c: int) -> Material:
	var k := "smalt|%x" % c
	if not _mats.has(k):
		var mt = _sada("painted_metal_010", Color.hex((c << 8) | 0xff), 6.0, _glazura(c))
		if mt is StandardMaterial3D and Z.ma_sadu("painted_metal_010"):
			mt = (mt as StandardMaterial3D).duplicate()
			mt.clearcoat_enabled = true
			mt.clearcoat = 0.7
			mt.clearcoat_roughness = 0.15
		_mats[k] = mt
	return _mats[k]


## Pozinkovaný plech s hrdzou (vedrá, kanvy na polievanie).
func _zinok(farba := Color(0.92, 0.95, 0.95)) -> Material:
	return _sada("rusty_metal_02", farba, 4.0, TV.kov(0xa9adb0, 0.45), true)


## Hrdzavé železo (náradie, rám fúrika).
func _hrdza(farba := Color(0.75, 0.68, 0.62)) -> Material:
	return _sada("rust_coarse_01", farba, 6.0, TV.kov(0x5d5f60, 0.45), true)


## Starý natretý drevený nábytok (oprýskaný náter).
func _nater_stary(c: int) -> Material:
	return _sada("distressed_painted_planks", Color.hex((c << 8) | 0xff), 0.9, _nater(c))


# --- obrázky ---------------------------------------------------------------------------------

## Svadobná fotka (farebná, mierne vyblednutá): ženích a nevesta v záhrade – len obrysy.
static func svadba_textura() -> ImageTexture:
	if _tex.has("svadba"):
		return _tex["svadba"]
	var w := 96
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for y in h:
		for x in w:
			var t := float(y) / h
			var c := Color(0.5, 0.64, 0.5).lerp(Color(0.84, 0.86, 0.74), clampf(t * 1.3 - 0.1, 0.0, 1.0))
			if y > 112:
				c = Color(0.42, 0.55, 0.3)
			# ženích
			var gx := 37.0
			if Vector2(x - gx, y - 36).length() < 7.0:
				c = Color(0.88, 0.71, 0.6)
			if Vector2(x - gx, y - 33).length() < 7.6 and y < 33:
				c = Color(0.2, 0.14, 0.1)
			var sir := 10.0 + (y - 45) * 0.05
			if y >= 45 and absf(x - gx) < sir:
				c = Color(0.13, 0.14, 0.19)
				if y < 64 and absf(x - gx) < (y - 45) * 0.22:
					c = Color(0.95, 0.95, 0.93)
				if y > 47 and y < 60 and absf(x - gx) < 1.2:
					c = Color(0.55, 0.12, 0.15)
			# nevesta
			var bx := 60.0
			var vlasy := Vector2(x - bx, y - 38).length() < 7.8 and y < 41
			if vlasy:
				c = Color(0.55, 0.38, 0.22)
			if Vector2(x - bx, y - 40).length() < 6.8:
				c = Color(0.92, 0.76, 0.66)
			var sat := 7.0 + maxf(0.0, y - 62) * 0.32
			if y >= 48 and absf(x - bx) < sat:
				c = Color(0.97, 0.96, 0.93).darkened(0.05 * absf(x - bx) / sat)
			# závoj
			var zav := (y > 32 and y < 100 and x > bx - 2 and x < bx + 9.0 + (y - 32) * 0.12)
			if zav and not (Vector2(x - bx, y - 40).length() < 6.8):
				c = c.lerp(Color(1, 1, 1), 0.45)
			# kytica
			if Vector2(x - 52, y - 72).length() < 6.0:
				c = Color(0.82, 0.24, 0.34) if rng.randf() < 0.6 else Color(0.95, 0.8, 0.85)
			# vyblednutie a zrno
			c = c.lerp(Color(0.95, 0.88, 0.74), 0.12)
			var zr := rng.randf_range(-0.025, 0.025)
			img.set_pixel(x, y, Color(c.r + zr, c.g + zr, c.b + zr))
	var tx := _img_tex(img)
	_tex["svadba"] = tx
	return tx


## Kockovaná látka (kapsa na pokrievku zaváraniny).
static func karo_textura(c: Color) -> ImageTexture:
	var k := "karo" + c.to_html()
	if _tex.has(k):
		return _tex[k]
	var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
	for y in 32:
		for x in 32:
			var a := (x / 4) % 2
			var b := (y / 4) % 2
			var f := Color(0.96, 0.95, 0.92)
			if a == 1 and b == 1:
				f = c
			elif a == 1 or b == 1:
				f = c.lerp(Color(0.96, 0.95, 0.92), 0.5)
			img.set_pixel(x, y, f)
	var tx := _img_tex(img)
	_tex[k] = tx
	return tx


## Detská lopta: farebné pruhy a biele póly.
static func lopta_textura() -> ImageTexture:
	if _tex.has("lopta"):
		return _tex["lopta"]
	var farby := [Color(0.85, 0.12, 0.12), Color(0.98, 0.8, 0.1), Color(0.1, 0.4, 0.8), Color(0.15, 0.65, 0.3)]
	var img := Image.create(128, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 128:
			var c: Color = farby[(x * 4 / 128) % 4]
			if y < 9 or y > 54:
				c = Color(0.96, 0.96, 0.94)
			img.set_pixel(x, y, c)
	var tx := _img_tex(img)
	_tex["lopta"] = tx
	return tx


# --- kuchyňa ---------------------------------------------------------------------------------

## Stoličky k obdĺžnikovému stolu: z voľných strán, sedákom zasunuté pod dosku.
func _p_stolicky_stol() -> void:
	for sv in stoly_v:
		if str(sv[2]) != "table":
			continue
		var r: Rect2 = sv[0]
		var c := r.get_center()
		var kand: Array = []   # [stred, natočenie, časť mimo stola]
		for sx in [-0.28, 0.28]:
			var p1 := Vector2(c.x + sx, r.position.y - 0.12)
			kand.append([p1, PI, Rect2(p1.x - 0.24, p1.y - 0.24, 0.48, r.position.y - 0.01 - (p1.y - 0.24))])
			var p2 := Vector2(c.x + sx, r.end.y + 0.12)
			kand.append([p2, 0.0, Rect2(p2.x - 0.24, r.end.y + 0.01, 0.48, p2.y + 0.24 - r.end.y - 0.01)])
		var p3 := Vector2(r.position.x - 0.12, c.y)
		kand.append([p3, -PI / 2, Rect2(p3.x - 0.24, p3.y - 0.24, r.position.x - 0.01 - (p3.x - 0.24), 0.48)])
		var p4 := Vector2(r.end.x + 0.12, c.y)
		kand.append([p4, PI / 2, Rect2(r.end.x + 0.01, p4.y - 0.24, p4.x + 0.24 - r.end.x - 0.01, 0.48)])
		var n := 0
		for k in kand:
			if n >= 3:
				break
			var mimo: Rect2 = k[2]
			if _volno_podlaha(mimo) < 0.0:
				continue
			podlaha.append(mimo)
			var p: Vector2 = k[0]
			var g: Node3D = m.skupina(Vector3(p.x, 0, p.y), float(k[1]) + _rng.randf_range(-0.12, 0.12))
			# model sedí smerom +Z, vlastná stolička smerom −Z
			if _model_do("painted_wooden_chair_02", g, Vector3.ZERO, PI, 0.8) == null:
				_stolicka(g, Color(0.55, 0.36, 0.22))
			_hotovo(g)
			pridane.append(["stol", p])
			n += 1


## Smaltovaný sporák: biela glazúra, liatinové platne, rúra s okienkom, gombíky, šuflík.
func _p_sporak() -> void:
	var g := _pri_stene(0.62, 0.62, 0.95, ["back", "left", "right", "front"], true)
	if g == null:
		return
	var s := Node3D.new()
	s.position = Vector3(0, 0, 0.31)
	g.add_child(s)
	var smalt := _glazura(0xeeebe2)
	var chrom := TV.kov(0xd6d8da, 0.12)
	var liatina := TV.kov(0x2a2826, 0.55)
	TV.rb(s, 0.6, 0.83, 0.58, 0.02, smalt, Vector3(0, 0.455, 0))
	for sx in [-0.26, 0.26]:
		for sz in [-0.24, 0.24]:
			TV.cy(s, 0.018, 0.022, 0.04, TV.mat(0x1a1a1a, 0.6), Vector3(sx, 0.02, sz), Vector3.ZERO, 10)
	TV.rb(s, 0.6, 0.02, 0.58, 0.006, _glazura(0x1d1c1b), Vector3(0, 0.875, 0))
	TV.rb(s, 0.6, 0.14, 0.03, 0.01, smalt, Vector3(0, 0.95, -0.275))
	for i in 4:
		var px := -0.14 if i % 2 == 0 else 0.14
		var pz := -0.12 if i < 2 else 0.13
		var rr := 0.09 if i % 3 == 0 else 0.075
		TV.cy(s, rr + 0.012, rr + 0.012, 0.008, chrom, Vector3(px, 0.888, pz), Vector3.ZERO, 32)
		TV.cy(s, rr, rr, 0.014, liatina, Vector3(px, 0.892, pz), Vector3.ZERO, 32)
	# ovládací pás s gombíkmi
	TV.rb(s, 0.58, 0.07, 0.01, 0.005, _glazura(0xd8d4c8), Vector3(0, 0.81, 0.29))
	for i in 5:
		var gx := -0.22 + i * 0.11
		TV.cy(s, 0.02, 0.022, 0.025, TV.plast(0x1a1a1a, 0.3, 0.5), Vector3(gx, 0.81, 0.305), Vector3(PI / 2, 0, 0), 16)
		TV.bx(s, Vector3(0.004, 0.02, 0.003), TV.mat(0xf0f0f0, 0.4), Vector3(gx, 0.815, 0.319))
	# rúra
	TV.rb(s, 0.52, 0.44, 0.025, 0.015, smalt, Vector3(0, 0.47, 0.295))
	TV.rb(s, 0.34, 0.2, 0.006, 0.01, _sklo(Color(0.08, 0.07, 0.06, 0.85)), Vector3(0, 0.5, 0.309))
	TV.rb(s, 0.36, 0.22, 0.004, 0.012, chrom, Vector3(0, 0.5, 0.306))
	_rurka(s, Vector3(-0.2, 0.67, 0.34), Vector3(0.2, 0.67, 0.34), 0.009, chrom, 12)
	for hx in [-0.2, 0.2]:
		_rurka(s, Vector3(hx, 0.67, 0.34), Vector3(hx, 0.67, 0.305), 0.007, chrom, 8)
	# šuflík
	TV.rb(s, 0.52, 0.13, 0.02, 0.01, smalt, Vector3(0, 0.13, 0.295))
	TV.rb(s, 0.14, 0.018, 0.02, 0.008, chrom, Vector3(0, 0.155, 0.31))
	# hrniec na zadnej platni (model smaltovaného hrnca, inak vlastný)
	if _model_do("pot_enamel_01", s, Vector3(-0.14, 0.899, -0.12), 0.4) != null:
		_hotovo(g)
		return
	var hr := _smalt(0xc0281f)
	TV.lathe(s, [[0.0, 0.0], [0.095, 0.0], [0.1, 0.01], [0.1, 0.13], [0.104, 0.135], [0.0, 0.135]], hr, Vector3(-0.14, 0.899, -0.12), Vector3.ZERO, 28)
	TV.lathe(s, [[0.0, 0.0], [0.104, 0.0], [0.09, 0.02], [0.03, 0.035], [0.0, 0.036]], hr, Vector3(-0.14, 1.034, -0.12), Vector3.ZERO, 28)
	PST._gula(s, 0.016, TV.plast(0x1a1a1a, 0.4), Vector3(-0.14, 1.072, -0.12), Vector3(1, 0.6, 1))
	for sx in [-1.0, 1.0]:
		TV.rb(s, 0.04, 0.016, 0.03, 0.006, hr, Vector3(-0.14 + sx * 0.115, 1.0, -0.12))
	_hotovo(g)


## Odpadkový kôš na pedál.
func _p_kos_odpadky() -> void:
	var g := _pri_stene(0.34, 0.34, 0.5, ["front", "left", "right", "back"], true)
	if g == null:
		return
	var c := Vector3(0, 0, 0.17)
	var telo := TV.kov(0xb9bdc0, 0.3) if kap.get("env", "") != "hall" else TV.plast(0x2f6a3a, 0.4, 0.5)
	if str(kap.get("short", "")).contains("novomanž"):
		telo = _glazura(0xe8e2d2)
	TV.lathe(g, [[0.0, 0.0], [0.125, 0.0], [0.13, 0.01], [0.14, 0.4], [0.0, 0.4]], telo, c, Vector3.ZERO, 32)
	TV.cy(g, 0.133, 0.133, 0.025, TV.plast(0x1b1b1b, 0.5), c + Vector3(0, 0.012, 0), Vector3.ZERO, 32)
	TV.lathe(g, [[0.0, 0.0], [0.146, 0.0], [0.145, 0.015], [0.12, 0.035], [0.0, 0.045]], telo, c + Vector3(0, 0.4, 0), Vector3.ZERO, 32)
	TV.cy(g, 0.146, 0.146, 0.008, TV.plast(0x1b1b1b, 0.5), c + Vector3(0, 0.4, 0), Vector3.ZERO, 32)
	TV.rb(g, 0.11, 0.014, 0.07, 0.006, TV.plast(0x1b1b1b, 0.5), c + Vector3(0, 0.03, 0.16))
	TV.rb(g, 0.05, 0.03, 0.03, 0.008, TV.plast(0x1b1b1b, 0.5), c + Vector3(0, 0.41, -0.14))
	_hotovo(g)


## Misa s ovocím na stole (jablká, hruška, slivky).
func _p_misa_ovocie() -> void:
	var naj := _na_stole(0.2)
	if naj.is_empty():
		return
	var g: Node3D = m.skupina(naj[0], _rng.randf() * TAU)
	TV.lathe(g, [[0.0, 0.0], [0.06, 0.0], [0.065, 0.012], [0.13, 0.05], [0.145, 0.075], [0.138, 0.078], [0.12, 0.056], [0.06, 0.022], [0.0, 0.022]], _glazura(0xf3efe6), Vector3.ZERO, Vector3.ZERO, 36)
	TV.cy(g, 0.146, 0.146, 0.006, _glazura(0x2a4f9a), Vector3(0, 0.074, 0), Vector3.ZERO, 36)
	var farby := [0xb3261e, 0xa32a1a, 0x9db83c, 0xc8a12a, 0xb3261e]
	var stopka := TV.mat(0x4a3220, 0.8)
	var jablko := Z.existuje("modely/food_apple_01.glb")
	for i in 5:
		var u := TAU * i / 5.0
		var p := Vector3(cos(u) * 0.065, 0.06 + (i % 2) * 0.01, sin(u) * 0.065)
		if jablko and i != 2 and i != 3:
			_model_do("food_apple_01", g, p - Vector3(0, 0.035, 0), _rng.randf() * TAU, 0.78)
			continue
		PST._gula(g, 0.04, TV.plast(farby[i], 0.42, 0.3), p, Vector3(1, 0.9, 1), false, Vector3.ZERO, 16)
		_rurka(g, p + Vector3(0, 0.033, 0), p + Vector3(0.006, 0.052, 0.003), 0.003, stopka, 5)
	# hruška navrchu
	var hp := Vector3(0.0, 0.1, 0.0)
	var hn := TV.lathe(g, [[0.0, 0.0], [0.03, 0.005], [0.04, 0.03], [0.034, 0.06], [0.02, 0.085], [0.012, 0.1], [0.0, 0.105]], TV.plast(0xc9b43a, 0.5, 0.25), hp, Vector3(0.0, 0.0, 0.5), 16)
	hn.name = "Hruska"
	for i in 4:
		PST._gula(g, 0.015, TV.plast(0x3b2550, 0.35, 0.4), Vector3(0.09 - i * 0.02, 0.085, -0.06 + (i % 2) * 0.02), Vector3(1, 1.2, 1), false, Vector3.ZERO, 10)
	_hotovo(g, false)


## Lišta s riadom na stene: liatinová panvica, medená panvička, naberačka, varecha.
func _p_hrnce() -> void:
	var g := _na_stenu(0.9, 0.55, 1.5, 1.75, ["back", "left", "right", "front"])
	if g == null:
		return
	var kov := TV.kov(0x9a9da0, 0.28)
	_rurka(g, Vector3(-0.42, 0.25, 0.06), Vector3(0.42, 0.25, 0.06), 0.008, kov)
	for x in [-0.43, 0.43]:
		_rurka(g, Vector3(x, 0.25, 0.0), Vector3(x, 0.25, 0.066), 0.007, kov, 8)
		TV.cy(g, 0.018, 0.018, 0.006, kov, Vector3(x, 0.25, 0.003), Vector3(PI / 2, 0, 0), 12)
	var xs := [-0.3, -0.06, 0.13, 0.31]
	for i in 4:
		var x: float = xs[i]
		_rurka(g, Vector3(x, 0.262, 0.06), Vector3(x, 0.2, 0.066), 0.003, kov, 6)
		match i:
			0, 1:
				var r := 0.12 if i == 0 else 0.09
				var mt := TV.kov(0x262422, 0.55) if i == 0 else TV.kov(0xb87333, 0.3)
				TV.rb(g, 0.026, 0.19, 0.012, 0.006, TV.mat(0x1c1a19, 0.5) if i == 0 else _drevo(Color(0.5, 0.33, 0.2)), Vector3(x, 0.1, 0.072))
				TV.lathe(g, [[0.0, 0.0], [r - 0.01, 0.0], [r, 0.04], [r - 0.007, 0.04], [r - 0.016, 0.007], [0.0, 0.007]], mt, Vector3(x, 0.005 - r, 0.07), Vector3(PI / 2, 0, 0), 30)
			2:
				_rurka(g, Vector3(x, 0.2, 0.068), Vector3(x, -0.12, 0.07), 0.006, kov, 8)
				PST._gula(g, 0.045, kov, Vector3(x, -0.13, 0.1), Vector3(1, 1, 1), true, Vector3(PI / 2 + 0.3, 0, 0), 16)
			3:
				var dv := _drevo(Color(0.78, 0.6, 0.4))
				_rurka(g, Vector3(x, 0.2, 0.068), Vector3(x, -0.07, 0.07), 0.008, dv, 8)
				PST._gula(g, 0.035, dv, Vector3(x, -0.11, 0.07), Vector3(0.8, 1.3, 0.3), false, Vector3.ZERO, 12)
	_hotovo(g, false)


## Kytica ruží v sklenenej váze.
func _p_kytica() -> void:
	var naj := _na_stole(0.22)
	if naj.is_empty():
		return
	var g: Node3D = m.skupina(naj[0], 0.0)
	_kytica(g, 1.0, 0xa3122a)
	_hotovo(g, false)


func _kytica(g: Node3D, k: float, farba: int) -> void:
	TV.lathe(g, [[0.0, 0.0], [0.05 * k, 0.0], [0.062 * k, 0.05 * k], [0.046 * k, 0.16 * k], [0.04 * k, 0.2 * k], [0.05 * k, 0.22 * k], [0.044 * k, 0.222 * k], [0.035 * k, 0.2 * k], [0.04 * k, 0.16 * k], [0.054 * k, 0.05 * k], [0.044 * k, 0.008 * k], [0.0, 0.008 * k]], _sklo(Color(0.8, 0.92, 0.95, 0.25)), Vector3.ZERO, Vector3.ZERO, 24)
	TV.cy(g, 0.05 * k, 0.042 * k, 0.1 * k, _sklo(Color(0.7, 0.85, 0.9, 0.3)), Vector3(0, 0.06 * k, 0), Vector3.ZERO, 20)
	var stonka := TV.mat(0x3f6a2a, 0.7)
	var kv := TV.mat(farba, 0.55)
	var kv2 := TV.mat(Color.hex((farba << 8) | 0xff).darkened(0.3).to_rgba32() >> 8, 0.6)
	var list_ := TV.mat(0x2f5a24, 0.65)
	var biele := TV.mat(0xf4f2ec, 0.8)
	for i in 9:
		var u := TAU * i / 9.0 + _rng.randf() * 0.3
		var rr := (0.03 + (i % 3) * 0.035) * k
		var hlava := Vector3(cos(u) * rr * 1.6, (0.33 + (i % 2) * 0.05 - (i % 3) * 0.02) * k, sin(u) * rr * 1.6)
		_rurka(g, Vector3(cos(u) * 0.01 * k, 0.02 * k, sin(u) * 0.01 * k), hlava, 0.003 * k, stonka, 5)
		if i % 4 == 3:
			for j in 5:
				PST._gula(g, 0.008 * k, biele, hlava + Vector3(_rng.randf_range(-0.02, 0.02), _rng.randf_range(0.0, 0.03), _rng.randf_range(-0.02, 0.02)) * k, Vector3.ONE, false, Vector3.ZERO, 6)
			continue
		# ruža: vonkajšie lupene a stočený stred
		PST._gula(g, 0.03 * k, kv, hlava, Vector3(1, 0.8, 1), false, Vector3.ZERO, 12)
		PST._gula(g, 0.019 * k, kv2, hlava + Vector3(0, 0.016 * k, 0), Vector3(1, 0.9, 1), false, Vector3.ZERO, 10)
		var lp := PST._gula(g, 0.022 * k, list_, hlava.lerp(Vector3(0, 0.2 * k, 0), 0.4) + Vector3(0.01, 0, 0) * k, Vector3(1.4, 0.25, 0.7), false, Vector3.ZERO, 8)
		lp.rotation = Vector3(0.4, u, 0.3)


## Svadobné dary: zabalené krabice so stuhou a mašľou.
func _p_darceky() -> void:
	var g := _pri_stene(0.5, 0.45, 0.75, ["front", "left", "right", "back"], true)
	if g == null:
		return
	_darcek(g, Vector3(0.0, 0.0, 0.22), Vector3(0.42, 0.3, 0.36), 0.05, 0xc8233a, 0xf0d060)
	_darcek(g, Vector3(0.02, 0.3, 0.22), Vector3(0.28, 0.2, 0.26), -0.25, 0x2f6db5, 0xf4f4f4)
	_darcek(g, Vector3(-0.02, 0.5, 0.22), Vector3(0.16, 0.13, 0.16), 0.4, 0xf2efe6, 0xd4a017)
	_hotovo(g)


func _darcek(g: Node3D, p: Vector3, v: Vector3, ry: float, c1: int, c2: int) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = ry
	g.add_child(n)
	var pap := TV.plast(c1, 0.45, 0.55)
	var stuha := TV.plast(c2, 0.3, 0.7)
	TV.rb(n, v.x, v.y, v.z, 0.006, pap, Vector3(0, v.y / 2, 0))
	TV.bx(n, Vector3(0.035, v.y + 0.004, v.z + 0.004), stuha, Vector3(0, v.y / 2, 0))
	TV.bx(n, Vector3(v.x + 0.004, v.y + 0.004, 0.035), stuha, Vector3(0, v.y / 2, 0))
	for s in [-1.0, 1.0]:
		var sl := PST._gula(n, 0.035, stuha, Vector3(s * 0.03, v.y + 0.02, 0), Vector3(1.2, 0.7, 0.45), false, Vector3.ZERO, 10)
		sl.rotation.z = s * 0.5
	PST._gula(n, 0.014, stuha, Vector3(0, v.y + 0.01, 0), Vector3.ONE, false, Vector3.ZERO, 8)
	PST._zluc_uzol(n)


## Svadobná fotka v zlatom ráme.
func _p_svadba_foto() -> void:
	var g := _na_stenu(0.4, 0.5, 1.5, 1.75, ["back", "left", "right", "front"])
	if g == null:
		return
	TV.rb(g, 0.4, 0.5, 0.026, 0.006, TV.kov(0xb5904a, 0.35), Vector3(0, 0, 0.013))
	TV.rb(g, 0.34, 0.44, 0.006, 0.002, TV.mat(0xf3efe4, 0.9), Vector3(0, 0, 0.026))
	_quad(g, 0.27, 0.36, _textura_mat(svadba_textura(), 0.5), Vector3(0, 0, 0.0295))
	_quad(g, 0.34, 0.44, _sklo(Color(0.9, 0.95, 1.0, 0.08)), Vector3(0, 0, 0.031))
	PST._zluc_uzol(g)


# --- pivnica a maštaľ -------------------------------------------------------------------------

## Regál so zaváraninami: uhorky, marhule, višne, lekvár, paprika, med.
func _p_zavaraniny() -> void:
	var g := _pri_stene(1.0, 0.32, 1.65, ["back", "left", "right", "front"])
	if g == null:
		return
	var sada := "weathered_brown_planks" if Z.ma_sadu("weathered_brown_planks") else "oak_veneer_01"
	var dr := _drevo(Color(0.75, 0.6, 0.45), 2.0, sada)
	for x in [-0.48, 0.48]:
		for z in [0.03, 0.29]:
			TV.bx(g, Vector3(0.04, 1.65, 0.04), dr, Vector3(x, 0.825, z))
	var police := [0.12, 0.55, 0.98, 1.41]
	for y in police:
		TV.rb(g, 1.0, 0.025, 0.3, 0.004, dr, Vector3(0, y, 0.16))
	var obsahy := [0x3d5a1e, 0xd98a1c, 0x5a0d1a, 0x2e1420, 0xb8401a, 0xc9952a, 0x6b8a2a]
	var vrchnaky := [TV.kov(0xc9a43a, 0.3), TV.kov(0xb32a22, 0.35), _textura_mat(karo_textura(Color(0.75, 0.12, 0.12)), 0.9), _textura_mat(karo_textura(Color(0.15, 0.3, 0.7)), 0.9)]
	if Z.ma_sadu("fabric_pattern_07"):
		vrchnaky[2] = _latka(0xffffff, "fabric_pattern_07", 12.0)
	if Z.ma_sadu("karo_modre"):
		vrchnaky[3] = _latka(0xffffff, "karo_modre", 12.0)
	var sklo := _sklo(Color(0.85, 0.95, 0.9, 0.18))
	for pi in police.size():
		var y: float = police[pi] + 0.0125
		var x := -0.44
		while true:
			var r := _rng.randf_range(0.04, 0.056) if pi > 0 else _rng.randf_range(0.07, 0.085)
			var cx := x + r
			if cx + r > 0.45:
				break
			var vys := r * _rng.randf_range(2.3, 2.9)
			var p := Vector3(cx, y, 0.16 + _rng.randf_range(-0.05, 0.05))
			var ob: int = obsahy[_rng.randi() % obsahy.size()]
			TV.cy(g, r - 0.004, r - 0.004, vys * 0.86, TV.plast(ob, 0.3, 0.6), p + Vector3(0, vys * 0.43 + 0.004, 0), Vector3.ZERO, 16)
			TV.lathe(g, [[0.0, 0.0], [r - 0.006, 0.0], [r, 0.008], [r, vys * 0.82], [r * 0.86, vys * 0.92], [r * 0.86, vys], [0.0, vys]], sklo, p, Vector3.ZERO, 18)
			var vr: StandardMaterial3D = vrchnaky[_rng.randi() % vrchnaky.size()]
			if vr.albedo_texture != null:
				# látková čiapočka previazaná špagátom
				TV.cy(g, r * 0.95, r * 1.12, 0.035, vr, p + Vector3(0, vys - 0.008, 0), Vector3.ZERO, 16)
				TV.cy(g, r * 0.9, r * 0.9, 0.006, TV.mat(0xd8c9a0, 0.9), p + Vector3(0, vys - 0.012, 0), Vector3.ZERO, 16)
			else:
				TV.cy(g, r * 0.9, r * 0.9, 0.016, vr, p + Vector3(0, vys + 0.006, 0), Vector3.ZERO, 16)
			x = cx + r + _rng.randf_range(0.01, 0.03)
	_hotovo(g)


## Laťková debnička so zemiakmi (pár sa ich vykotúľalo).
func _p_zemiaky() -> void:
	var g := _pri_stene(0.7, 0.45, 0.42, ["left", "right", "back", "front"], true)
	if g == null:
		return
	var dr := _drevo(Color(1.0, 0.92, 0.82), 3.0, "rough_wood") if Z.ma_sadu("rough_wood") else _drevo(Color(0.82, 0.68, 0.5), 3.0)
	var c := Vector3(-0.04, 0, 0.22)
	var w := 0.58
	var d := 0.38
	var h := 0.32
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			TV.bx(g, Vector3(0.035, h, 0.035), dr, c + Vector3(sx * (w / 2 - 0.018), h / 2, sz * (d / 2 - 0.018)))
	for i in 3:
		var y := 0.04 + i * 0.12
		for sz in [-1.0, 1.0]:
			TV.bx(g, Vector3(w, 0.06, 0.012), dr, c + Vector3(0, y, sz * (d / 2 - 0.006)))
		for sx in [-1.0, 1.0]:
			TV.bx(g, Vector3(0.012, 0.06, d), dr, c + Vector3(sx * (w / 2 - 0.006), y, 0))
	TV.bx(g, Vector3(w - 0.02, 0.012, d - 0.02), dr, c + Vector3(0, 0.02, 0))
	var mats := [TV.mat(0x9c7a4f, 0.92), TV.mat(0xae8b5c, 0.92), TV.mat(0x8a6a42, 0.95)]
	for i in 26:
		var p := c + Vector3(_rng.randf_range(-w / 2 + 0.06, w / 2 - 0.06), 0.22 + _rng.randf() * 0.09, _rng.randf_range(-d / 2 + 0.06, d / 2 - 0.06))
		var zm := PST._gula(g, _rng.randf_range(0.032, 0.045), mats[i % 3], p, Vector3(_rng.randf_range(1.1, 1.4), 0.85, 1.0), false, Vector3.ZERO, 10)
		zm.rotation.y = _rng.randf() * TAU
	for i in 3:
		var zm := PST._gula(g, 0.04, mats[i % 3], Vector3(0.3 + i * 0.03, 0.035, 0.12 + i * 0.09), Vector3(1.3, 0.85, 1.0), false, Vector3.ZERO, 10)
		zm.rotation.y = _rng.randf() * TAU
	_hotovo(g)


## Jutové vrecia (múka, zrno) opreté o stenu.
func _p_vrecia() -> void:
	var g := _pri_stene(0.95, 0.55, 0.85, ["right", "left", "back", "front"], true)
	if g == null:
		return
	var juta := _latka(0xffffff, "hessian_230", 3.0) if Z.ma_sadu("hessian_230") else _latka(0xb59c6e, "fabric_086", 2.5)
	var juta2 := _latka(0xe2d6c0, "hessian_230", 3.0) if Z.ma_sadu("hessian_230") else _latka(0xa48a5c, "fabric_086", 2.5)
	var spagat := TV.mat(0x8a7350, 0.9)
	for i in 2:
		var n := Node3D.new()
		n.position = Vector3(-0.22 + i * 0.44, 0.0, 0.22)
		n.rotation = Vector3(-0.1, _rng.randf_range(-0.3, 0.3), (i - 0.5) * 0.14)
		g.add_child(n)
		_vrece(n, juta if i == 0 else juta2, spagat, 1.0 - i * 0.12)
	# tretie leží naprieč pred nimi
	var l := Node3D.new()
	l.position = Vector3(-0.05, 0.15, 0.46)
	l.rotation = Vector3(0, 0.15, -PI / 2 + 0.08)
	g.add_child(l)
	_vrece(l, juta, spagat, 0.85)
	_hotovo(g)


func _vrece(n: Node3D, juta: Material, spagat: Material, k: float) -> void:
	# naplnené telo (zaoblený kváder), zúžené hrdlo, previazanie a strapatý koniec
	var t := TV.rb(n, 0.4 * k, 0.5 * k, 0.3 * k, 0.13 * k, juta, Vector3(0, 0.25 * k, 0))
	t.name = "Telo"
	var hr := TV.lathe(n, [[0.0, 0.0], [0.19 * k, 0.0], [0.17 * k, 0.06 * k], [0.09 * k, 0.15 * k], [0.05 * k, 0.2 * k], [0.0, 0.2 * k]], juta, Vector3(0, 0.44 * k, 0), Vector3.ZERO, 14)
	hr.scale = Vector3(1, 1, 0.72)
	TV.cy(n, 0.055 * k, 0.055 * k, 0.025 * k, spagat, Vector3(0, 0.63 * k, 0), Vector3.ZERO, 10)
	var ch := TV.lathe(n, [[0.0, 0.0], [0.05 * k, 0.0], [0.085 * k, 0.07 * k], [0.06 * k, 0.1 * k], [0.0, 0.08 * k]], juta, Vector3(0, 0.64 * k, 0), Vector3(0.2, 0, -0.15), 7)
	ch.scale = Vector3(1, 1, 0.7)
	# záhyby: pár plytkých valov po bokoch
	for s in [-1.0, 1.0]:
		var z := TV.rb(n, 0.04 * k, 0.3 * k, 0.26 * k, 0.02 * k, juta, Vector3(s * 0.19 * k, 0.28 * k, 0))
		z.rotation.z = s * 0.08


## Demižón vo vŕbovom opletení so zátkou.
func _p_demizon() -> void:
	var g := _pri_stene(0.48, 0.48, 0.65, ["left", "right", "back", "front"], true)
	if g == null:
		return
	var c := Vector3(0, 0, 0.24)
	TV.lathe(g, [[0.0, 0.0], [0.16, 0.0], [0.2, 0.1], [0.21, 0.24], [0.19, 0.35], [0.1, 0.44], [0.045, 0.48], [0.036, 0.56], [0.044, 0.575], [0.0, 0.575]], _sklo(Color(0.3, 0.5, 0.28, 0.42)), c, Vector3.ZERO, 28)
	TV.lathe(g, [[0.0, 0.01], [0.15, 0.01], [0.19, 0.1], [0.2, 0.24], [0.19, 0.3], [0.0, 0.3]], _sklo(Color(0.42, 0.05, 0.1, 0.8)), c, Vector3.ZERO, 24)
	var pr := _prutie()
	TV.lathe(g, [[0.0, 0.0], [0.168, 0.0], [0.208, 0.1], [0.218, 0.2], [0.214, 0.23], [0.2, 0.23], [0.0, 0.23]], pr, c, Vector3.ZERO, 28)
	for i in 6:
		var u := TAU * i / 6.0
		_rurka(g, c + Vector3(cos(u) * 0.215, 0.22, sin(u) * 0.215), c + Vector3(cos(u) * 0.12, 0.42, sin(u) * 0.12), 0.007, pr, 6)
	for s in [-1.0, 1.0]:
		var a := c + Vector3(s * 0.21, 0.22, 0)
		_rurka(g, a, a + Vector3(s * 0.04, 0.1, 0), 0.01, pr, 6)
		_rurka(g, a + Vector3(s * 0.04, 0.1, 0), a + Vector3(0, 0.16, 0), 0.01, pr, 6)
	TV.cy(g, 0.032, 0.03, 0.045, TV.mat(0xa77b4f, 0.9) if not Z.ma_sadu("cork_004") else _drevo(Color(1, 1, 1), 8.0, "cork_004"), c + Vector3(0, 0.585, 0), Vector3.ZERO, 14)
	_hotovo(g)


## Pozinkované vedro s drôtenou rúčkou.
func _p_vedro() -> void:
	var g := _pri_stene(0.36, 0.36, 0.42, ["right", "left", "front", "back"], true)
	if g == null:
		return
	var zinok := _zinok()
	var c := Vector3(0, 0, 0.18)
	TV.lathe(g, [[0.0, 0.0], [0.11, 0.0], [0.113, 0.006], [0.14, 0.28], [0.147, 0.29], [0.147, 0.3], [0.137, 0.3], [0.132, 0.28], [0.106, 0.014], [0.0, 0.014]], zinok, c, Vector3.ZERO, 32)
	for y in [0.08, 0.19]:
		var r: float = 0.113 + (0.14 - 0.113) * y / 0.28 + 0.003
		TV.cy(g, r, r, 0.01, zinok, c + Vector3(0, y, 0), Vector3.ZERO, 32)
	for s in [-1.0, 1.0]:
		TV.rb(g, 0.012, 0.04, 0.03, 0.004, zinok, c + Vector3(s * 0.148, 0.27, 0))
	# rúčka sklopená na okraj
	var drot := TV.kov(0x8e9193, 0.35)
	var body: Array = []
	for i in 11:
		var u := PI * i / 10.0
		var q := Vector3(cos(u) * 0.15, sin(u) * 0.14, 0.0)
		body.append(c + Vector3(q.x, 0.27 + q.y * cos(1.15), q.y * sin(1.15)))
	for i in 10:
		_rurka(g, body[i], body[i + 1], 0.0035, drot, 6)
	TV.cy(g, 0.012, 0.012, 0.09, _drevo(Color(0.5, 0.35, 0.2)), (body[5] as Vector3), Vector3(0, 0, PI / 2), 10)
	_hotovo(g)


## Hliníkové kanvy na mlieko.
func _p_konvy() -> void:
	if Z.existuje("modely/metal_jug.glb"):
		var gm := _pri_stene(0.86, 0.42, 0.6, ["back", "right", "left", "front"], true)
		if gm == null:
			return
		_model_do("metal_jug", gm, Vector3(-0.21, 0, 0.21), 0.4, 1.9)
		_model_do("metal_jug", gm, Vector3(0.22, 0, 0.21), 2.1, 1.75)
		m.pevny(gm)
		return
	var g := _pri_stene(0.85, 0.42, 0.75, ["back", "right", "left", "front"], true)
	if g == null:
		return
	var alu := TV.kov(0xc2c6c8, 0.38)
	for i in 2:
		var p := Vector3(-0.2 + i * 0.41, 0, 0.21)
		var k := 1.0 - i * 0.12
		TV.lathe(g, [[0.0, 0.0], [0.15 * k, 0.0], [0.158 * k, 0.012], [0.158 * k, 0.45 * k], [0.15 * k, 0.5 * k], [0.09 * k, 0.58 * k], [0.085 * k, 0.62 * k], [0.095 * k, 0.63 * k], [0.095 * k, 0.645 * k], [0.0, 0.645 * k]], alu, p, Vector3.ZERO, 32)
		TV.cy(g, 0.165 * k, 0.165 * k, 0.025, alu, p + Vector3(0, 0.0125, 0), Vector3.ZERO, 32)
		TV.cy(g, 0.162 * k, 0.162 * k, 0.03, alu, p + Vector3(0, 0.44 * k, 0), Vector3.ZERO, 32)
		TV.lathe(g, [[0.0, 0.0], [0.092 * k, 0.0], [0.096 * k, 0.025], [0.07 * k, 0.05], [0.03 * k, 0.07], [0.0, 0.075]], alu, p + Vector3(0, 0.645 * k, 0), Vector3.ZERO, 28)
		for s in [-1.0, 1.0]:
			var a := p + Vector3(s * 0.158 * k, 0.43 * k, 0)
			_rurka(g, a + Vector3(0, -0.03, 0), a + Vector3(s * 0.04, -0.02, 0), 0.008, alu, 8)
			_rurka(g, a + Vector3(s * 0.04, -0.02, 0), a + Vector3(s * 0.04, 0.05, 0), 0.008, alu, 8)
			_rurka(g, a + Vector3(s * 0.04, 0.05, 0), a + Vector3(0, 0.06, 0), 0.008, alu, 8)
	_hotovo(g)


## Fúrik: natretá korba, koleso s gumou, rúčky a nožičky.
func _p_furik() -> void:
	var g := _pri_stene(1.45, 0.66, 0.75, ["back", "right", "left", "front"])
	if g == null:
		return
	var s := Node3D.new()
	s.position = Vector3(0, 0, 0.33)
	s.rotation.y = PI if _rng.randf() < 0.5 else 0.0
	g.add_child(s)
	var korba_m := _sada("green_metal_rust", Color(1, 1, 1), 1.6, _nater(0x3f6b3a, 0.5))
	var kov := _hrdza(Color(0.5, 0.46, 0.42))
	var korba := Node3D.new()
	korba.position = Vector3(0.05, 0.3, 0)
	korba.scale = Vector3(1.35, 1.0, 0.95)
	s.add_child(korba)
	TV.lathe(korba, [[0.0, 0.0], [0.24, 0.0], [0.42, 0.28], [0.44, 0.3], [0.42, 0.3], [0.405, 0.285], [0.228, 0.012], [0.0, 0.012]], korba_m, Vector3.ZERO, Vector3(0, PI / 4, 0), 4)
	PST._zluc_uzol(korba)
	# koleso
	var t := TorusMesh.new()
	t.inner_radius = 0.1
	t.outer_radius = 0.17
	t.rings = 28
	t.ring_segments = 10
	TV.mi(s, t, _latka(0x1c1c1c, "rubber_004", 6.0), Vector3(0.66, 0.17, 0), Vector3(PI / 2, 0, 0))
	TV.cy(s, 0.105, 0.105, 0.06, TV.kov(0x8a1f1a, 0.45), Vector3(0.66, 0.17, 0), Vector3(PI / 2, 0, 0), 20)
	TV.cy(s, 0.02, 0.02, 0.16, kov, Vector3(0.66, 0.17, 0), Vector3(PI / 2, 0, 0), 10)
	for sz in [-1.0, 1.0]:
		_rurka(s, Vector3(0.66, 0.17, sz * 0.07), Vector3(0.2, 0.28, sz * 0.2), 0.016, kov, 10)
		_rurka(s, Vector3(0.2, 0.28, sz * 0.2), Vector3(-0.72, 0.52, sz * 0.27), 0.016, kov, 10)
		TV.cy(s, 0.02, 0.02, 0.13, TV.plast(0x1a1a1a, 0.5), Vector3(-0.68, 0.51, sz * 0.265), Vector3(0, 0, PI / 2 - 0.25), 10)
		_rurka(s, Vector3(-0.3, 0.38, sz * 0.24), Vector3(-0.36, 0.0, sz * 0.25), 0.014, kov, 8)
		TV.rb(s, 0.08, 0.015, 0.05, 0.004, kov, Vector3(-0.36, 0.008, sz * 0.25))
	_hotovo(g)


## Zvinuté lano na kolíku a stará petrolejová lampa na klinci.
func _p_lano_lampas() -> void:
	var g := _na_stenu(0.75, 0.7, 1.45, 1.65, ["back", "left", "right", "front"])
	if g == null:
		return
	var dr := _drevo(Color(0.55, 0.36, 0.2), 3.0)
	var lano := _latka(0xffffff, "rope_001", 9.0) if Z.ma_sadu("rope_001") else _latka(0xb59a68, "fabric_086", 12.0)
	# kolík a zvitok lana (niekoľko slučiek, každá trochu inak)
	var k := Vector3(-0.18, 0.22, 0.0)
	TV.cy(g, 0.018, 0.022, 0.16, dr, k + Vector3(0, 0, 0.08), Vector3(PI / 2, 0, 0), 10)
	for i in 6:
		var t := TorusMesh.new()
		t.inner_radius = 0.17 + i * 0.004
		t.outer_radius = 0.19 + i * 0.004
		t.rings = 32
		t.ring_segments = 8
		var sl := TV.mi(g, t, lano, k + Vector3((i - 2.5) * 0.006, -0.19 - i * 0.008, 0.06 + (i - 2.5) * 0.008), Vector3(PI / 2 + (i - 2.5) * 0.05, 0, (i - 2.5) * 0.04))
		sl.scale = Vector3(0.95, 1.0, 1.12)
	# previazanie zvitku a voľný koniec
	TV.cy(g, 0.03, 0.03, 0.05, lano, k + Vector3(0, -0.02, 0.06), Vector3(0, 0, 0), 10)
	var bod := k + Vector3(0.12, -0.33, 0.07)
	for i in 4:
		var dalsi := bod + Vector3(0.015 * sin(i * 1.3), -0.07, 0.004)
		_rurka(g, bod, dalsi, 0.01, lano, 6)
		bod = dalsi
	# petrolejka (model lampáša visí na klinci, inak vlastná)
	TV.cy(g, 0.005, 0.005, 0.05, TV.kov(0x555555, 0.5), Vector3(0.22, 0.32, 0.025), Vector3(PI / 2, 0, 0), 6)
	if _model_do("Lantern_01", g, Vector3(0.22, 0.02, 0.0), 0.0, 1.05, true) != null:
		_hotovo(g, false)
		return
	var l := Vector3(0.22, 0.12, 0.0)
	var plech := TV.kov(0x4a5a3a, 0.5)
	var mosadz := TV.kov(0xb08a40, 0.35)
	TV.cy(g, 0.005, 0.005, 0.05, TV.kov(0x555555, 0.5), l + Vector3(0, 0.2, 0.025), Vector3(PI / 2, 0, 0), 6)
	for i in 6:
		var u := PI * i / 5.0
		var u2 := PI * (i + 1) / 5.0
		if i < 5:
			_rurka(g, l + Vector3(cos(u) * 0.075, 0.1 + sin(u) * 0.08, 0.08), l + Vector3(cos(u2) * 0.075, 0.1 + sin(u2) * 0.08, 0.08), 0.003, TV.kov(0x555555, 0.5), 4)
	var c := l + Vector3(0, -0.17, 0.08)
	TV.lathe(g, [[0.0, 0.0], [0.07, 0.0], [0.075, 0.03], [0.07, 0.06], [0.03, 0.07], [0.0, 0.07]], plech, c, Vector3.ZERO, 22)
	TV.lathe(g, [[0.0, 0.07], [0.03, 0.07], [0.05, 0.11], [0.052, 0.15], [0.04, 0.2], [0.025, 0.22], [0.0, 0.22]], _sklo(Color(0.95, 0.9, 0.75, 0.3)), c, Vector3.ZERO, 22)
	TV.cy(g, 0.008, 0.008, 0.03, TV.mat(0xe8e0c8, 0.8), c + Vector3(0, 0.09, 0), Vector3.ZERO, 8)
	for i in 4:
		var u := TAU * i / 4.0 + PI / 4
		_rurka(g, c + Vector3(cos(u) * 0.06, 0.07, sin(u) * 0.06), c + Vector3(cos(u) * 0.05, 0.22, sin(u) * 0.05), 0.003, plech, 4)
	TV.lathe(g, [[0.0, 0.0], [0.045, 0.0], [0.04, 0.03], [0.015, 0.06], [0.0, 0.065]], plech, c + Vector3(0, 0.22, 0), Vector3.ZERO, 18)
	TV.cy(g, 0.015, 0.015, 0.02, mosadz, c + Vector3(0.07, 0.03, 0), Vector3(0, 0, PI / 2), 10)
	_hotovo(g, false)


## Vidly a drevené hrable opreté o stenu.
func _p_vidly_stena() -> void:
	var g := _pri_stene(0.7, 0.32, 1.8, ["right", "left", "back", "front"])
	if g == null:
		return
	var dr := _drevo(Color(0.95, 0.85, 0.72), 2.5, "rough_wood") if Z.ma_sadu("rough_wood") else _drevo(Color(0.68, 0.52, 0.34), 3.0)
	var ocel := _hrdza()
	# vidly: násada na zemi, hroty hore pri stene
	var a := Vector3(-0.17, 0.0, 0.26)
	var b := Vector3(-0.2, 1.3, 0.05)
	_rurka(g, a, b, 0.017, dr, 10)
	var smer := (b - a).normalized()
	var bok := Vector3.RIGHT
	_rurka(g, b, b + smer * 0.1, 0.02, ocel, 10)
	var priecka := b + smer * 0.1
	_rurka(g, priecka - bok * 0.1, priecka + bok * 0.1, 0.009, ocel, 8)
	for i in 4:
		var z0 := priecka + bok * (-0.1 + i * 0.0667)
		var z1 := z0 + smer * 0.18 + Vector3(0, 0, 0.025)
		var z2 := z1 + smer * 0.14 + Vector3(0, 0, 0.012)
		_rurka(g, z0, z1, 0.006, ocel, 6)
		_rurka(g, z1, z2, 0.005, ocel, 6)
	# hrable: hlava hore, zuby do izby
	var a2 := Vector3(0.2, 0.0, 0.28)
	var b2 := Vector3(0.18, 1.55, 0.06)
	_rurka(g, a2, b2, 0.016, dr, 10)
	var smer2 := (b2 - a2).normalized()
	TV.rb(g, 0.46, 0.04, 0.04, 0.008, dr, b2 + smer2 * 0.02)
	for i in 12:
		var x := -0.21 + i * 0.038
		var z0 := b2 + smer2 * 0.02 + Vector3(x, -0.015, 0.02)
		_rurka(g, z0, z0 + Vector3(0, -0.02, 0.07), 0.005, dr, 5)
	for s in [-1.0, 1.0]:
		_rurka(g, b2 - smer2 * 0.25, b2 + smer2 * 0.02 + Vector3(s * 0.16, 0, 0), 0.007, dr, 6)
	_hotovo(g)


# --- hasičská zbrojnica a dielňa ----------------------------------------------------------------

## Zásahové čižmy s reflexnými pásmi (tri páry).
func _p_cizmy() -> void:
	var g := _pri_stene(0.95, 0.4, 0.5, ["left", "right", "back", "front"])
	if g == null:
		return
	var guma := _latka(0x18181a, "rubber_004", 5.0)
	var podrazka := TV.mat(0x5a1a14, 0.7)
	var refl := _reflex()
	var zlta := TV.plast(0xd8c22a, 0.4, 0.4)
	for pi in 3:
		var px := -0.3 + pi * 0.31
		for s in [-1.0, 1.0]:
			var n := Node3D.new()
			n.position = Vector3(px + s * 0.065, 0, 0.16)
			n.rotation.y = _rng.randf_range(-0.15, 0.15) + (0.25 if s > 0 and pi == 1 else 0.0)
			g.add_child(n)
			TV.rb(n, 0.1, 0.075, 0.29, 0.035, guma, Vector3(0, 0.045, 0.05))
			TV.rb(n, 0.104, 0.025, 0.3, 0.02, podrazka, Vector3(0, 0.0125, 0.05))
			PST._gula(n, 0.05, guma, Vector3(0, 0.05, 0.17), Vector3(1, 0.8, 1), false, Vector3.ZERO, 12)
			TV.lathe(n, [[0.0, 0.0], [0.056, 0.0], [0.058, 0.2], [0.064, 0.38], [0.068, 0.4], [0.06, 0.4], [0.0, 0.39]], guma, Vector3(0, 0.03, -0.03), Vector3.ZERO, 18)
			TV.cy(n, 0.069, 0.069, 0.025, zlta, Vector3(0, 0.415, -0.03), Vector3.ZERO, 18)
			TV.cy(n, 0.063, 0.063, 0.03, refl, Vector3(0, 0.29, -0.03), Vector3.ZERO, 18)
			_rurka(n, Vector3(0.05, 0.42, -0.03), Vector3(0.07, 0.47, -0.03), 0.006, guma, 6)
			PST._zluc_uzol(n)
	m.pevny(g)


## Dopravné kužele (tri v sebe).
func _p_kuzele() -> void:
	var g := _pri_stene(0.45, 0.45, 0.85, ["front", "left", "right", "back"], true)
	if g == null:
		return
	var oranz := TV.plast(0xf05a14, 0.4, 0.3)
	var refl := _reflex()
	var c := Vector3(0, 0, 0.23)
	for i in 3:
		var y := i * 0.065
		TV.rb(g, 0.38, 0.03, 0.38, 0.03, TV.plast(0x1a1a1a, 0.6), c + Vector3(0, y + 0.015, 0))
		if i < 2:
			continue
		TV.lathe(g, [[0.0, 0.0], [0.14, 0.0], [0.13, 0.04], [0.032, 0.7], [0.022, 0.72], [0.0, 0.72]], oranz, c + Vector3(0, y, 0), Vector3.ZERO, 28)
		for b in [[0.28, 0.38], [0.46, 0.52]]:
			var y0: float = b[0]
			var y1: float = b[1]
			var r0 := 0.13 - (0.13 - 0.032) * (y0 - 0.04) / 0.66 + 0.002
			var r1 := 0.13 - (0.13 - 0.032) * (y1 - 0.04) / 0.66 + 0.002
			TV.lathe(g, [[r0, y0], [r1, y1]], refl, c + Vector3(0, y, 0), Vector3.ZERO, 28)
	for i in 2:
		TV.lathe(g, [[0.142, 0.03 + i * 0.065], [0.137, 0.065 + i * 0.065]], oranz, c, Vector3.ZERO, 28)
	_hotovo(g)


## Polica s pohármi zo súťaží.
func _p_pohare() -> void:
	var g := _na_stenu(0.9, 0.45, 1.7, 1.95, ["back", "left", "right", "front"])
	if g == null:
		return
	var dr := _drevo(Color(0.45, 0.3, 0.18), 2.5)
	TV.rb(g, 0.9, 0.03, 0.2, 0.006, dr, Vector3(0, -0.2, 0.1))
	for x in [-0.36, 0.36]:
		TV.bx(g, Vector3(0.025, 0.1, 0.12), TV.kov(0x2a2a2a, 0.45), Vector3(x, -0.26, 0.065))
	var kovy := [TV.kov(0xd4af37, 0.2), TV.kov(0xc4c6c8, 0.18), TV.kov(0xd4af37, 0.2), TV.kov(0xb0723a, 0.28)]
	var vysky := [0.26, 0.2, 0.32, 0.17]
	var xs := [-0.32, -0.12, 0.1, 0.31]
	for i in 4:
		var p := Vector3(xs[i], -0.185, 0.1)
		var v: float = vysky[i]
		var km: StandardMaterial3D = kovy[i]
		TV.rb(g, 0.09, 0.05, 0.09, 0.006, _glazura(0x1d1d1d) if i % 2 == 0 else dr, p + Vector3(0, 0.025, 0))
		TV.rb(g, 0.05, 0.018, 0.003, 0.002, TV.kov(0xd4af37, 0.3), p + Vector3(0, 0.025, 0.046))
		TV.lathe(g, [[0.0, 0.0], [0.035, 0.0], [0.03, 0.012], [0.01, 0.03], [0.008, v * 0.4], [0.02, v * 0.45], [0.045, v * 0.6], [0.06, v * 0.85], [0.064, v], [0.058, v], [0.0, v * 0.62]], km, p + Vector3(0, 0.05, 0), Vector3.ZERO, 28)
		for s in [-1.0, 1.0]:
			var h0 := p + Vector3(s * 0.055, 0.05 + v * 0.85, 0)
			var h1 := p + Vector3(s * 0.09, 0.05 + v * 0.75, 0)
			var h2 := p + Vector3(s * 0.045, 0.05 + v * 0.55, 0)
			_rurka(g, h0, h1, 0.006, km, 8)
			_rurka(g, h1, h2, 0.006, km, 8)
	_hotovo(g, false)


## Vešiak so zásahovými bundami.
func _p_vesiak_bundy() -> void:
	var g := _na_stenu(1.0, 1.0, 1.5, 1.6, ["back", "left", "right", "front"])
	if g == null:
		return
	_vesiak(g, [[0x1f2a44, "bunda"], [0x1f2a44, "bunda"]], 1.0)


## Kanistre na benzín a naftu.
func _p_kanistre() -> void:
	if Z.existuje("modely/metal_jerrycan.glb") and Z.existuje("modely/metal_jerrycan_green.glb"):
		var gm := _pri_stene(0.82, 0.24, 0.52, ["back", "left", "right", "front"], true)
		if gm == null:
			return
		_model_do("metal_jerrycan", gm, Vector3(-0.2, 0, 0.02), 0.0, 1.0, true)
		_model_do("metal_jerrycan_green", gm, Vector3(0.21, 0, 0.02), 0.08, 1.0, true)
		m.pevny(gm)
		return
	var g := _pri_stene(0.76, 0.22, 0.52, ["back", "left", "right", "front"], true)
	if g == null:
		return
	for i in 2:
		var farba := 0xb3241c if i == 0 else 0x3c6b2e
		var mt := TV.plast(farba, 0.42, 0.5)
		var p := Vector3(-0.18 + i * 0.37, 0, 0.1)
		TV.rb(g, 0.34, 0.44, 0.16, 0.02, mt, p + Vector3(0, 0.22, 0))
		for s in [-1.0, 1.0]:
			var x := TV.rb(g, 0.36, 0.028, 0.008, 0.008, mt, p + Vector3(0, 0.22, 0.081))
			x.rotation.z = s * 0.9
		TV.rb(g, 0.3, 0.012, 0.008, 0.004, mt, p + Vector3(0, 0.4, 0.081))
		var kov := TV.kov(0x8a8c8e, 0.4)
		for k in 3:
			var hx := -0.11 + k * 0.07
			_rurka(g, p + Vector3(hx, 0.44, -0.03), p + Vector3(hx, 0.5, -0.03), 0.009, mt, 8)
		_rurka(g, p + Vector3(-0.125, 0.5, -0.03), p + Vector3(0.035, 0.5, -0.03), 0.01, mt, 8)
		TV.cy(g, 0.022, 0.022, 0.03, mt, p + Vector3(0.12, 0.45, 0.02), Vector3(0.6, 0, 0), 14)
		TV.cy(g, 0.026, 0.026, 0.02, kov, p + Vector3(0.12, 0.47, 0.03), Vector3(0.6, 0, 0), 14)
		TV.rb(g, 0.012, 0.012, 0.06, 0.004, kov, p + Vector3(0.12, 0.49, 0.0))
	_hotovo(g)


## Autobatéria s nabíjačkou a krokosvorkami.
func _p_bateria() -> void:
	var g := _pri_stene(0.62, 0.35, 0.32, ["back", "left", "right", "front"], true)
	if g == null:
		return
	var b := Vector3(-0.13, 0, 0.16)
	TV.rb(g, 0.28, 0.17, 0.17, 0.008, TV.plast(0x1c1c1e, 0.5), b + Vector3(0, 0.085, 0))
	TV.rb(g, 0.282, 0.025, 0.172, 0.006, TV.plast(0x3a3d40, 0.45), b + Vector3(0, 0.18, 0))
	TV.rb(g, 0.16, 0.07, 0.003, 0.004, TV.plast(0x1f4fa0, 0.4), b + Vector3(0, 0.1, 0.086))
	TV.bx(g, Vector3(0.16, 0.014, 0.003), TV.mat(0xf0f0f0, 0.5), b + Vector3(0, 0.12, 0.088))
	var olovo := TV.kov(0x8c8c8c, 0.45)
	for s in [-1.0, 1.0]:
		TV.cy(g, 0.011, 0.013, 0.022, olovo, b + Vector3(s * 0.1, 0.2, -0.04), Vector3.ZERO, 12)
	# nabíjačka
	var n := Vector3(0.17, 0, 0.16)
	TV.rb(g, 0.17, 0.13, 0.22, 0.02, TV.plast(0xd2641e, 0.4, 0.5), n + Vector3(0, 0.065, 0))
	TV.rb(g, 0.08, 0.035, 0.004, 0.004, _sklo(Color(0.08, 0.15, 0.1, 0.9)), n + Vector3(0, 0.09, 0.111))
	TV.cy(g, 0.015, 0.015, 0.012, TV.plast(0x1a1a1a, 0.4), n + Vector3(0.05, 0.05, 0.112), Vector3(PI / 2, 0, 0), 12)
	for s in [-1.0, 1.0]:
		var farba := TV.plast(0xc81e1e if s < 0 else 0x1a1a1a, 0.4, 0.4)
		var kabel := TV.plast(0xc81e1e if s < 0 else 0x1a1a1a, 0.5, 0.3)
		var z := b + Vector3(s * 0.1, 0.225, -0.04)
		var stred := b.lerp(n, 0.5) + Vector3(s * 0.03, 0.26, 0.05)
		_rurka(g, z, stred, 0.005, kabel, 6)
		_rurka(g, stred, n + Vector3(-0.08, 0.1, 0.02), 0.005, kabel, 6)
		TV.rb(g, 0.02, 0.022, 0.06, 0.006, farba, z + Vector3(0, 0.01, 0.0))
	_hotovo(g)


# --- škôlka a škola -----------------------------------------------------------------------------

## Truhlica na hračky s otvoreným vekom.
func _p_hracky() -> void:
	var g := _pri_stene(0.76, 0.45, 0.85, ["back", "left", "right", "front"], true)
	if g == null:
		return
	var modra := _nater_stary(0x8cc4ea)
	var w := 0.7
	var d := 0.38
	var h := 0.42
	var c := Vector3(0, 0, 0.22)
	TV.rb(g, w, 0.02, d, 0.005, modra, c + Vector3(0, 0.03, 0))
	for s in [-1.0, 1.0]:
		TV.rb(g, w, h, 0.02, 0.006, modra, c + Vector3(0, h / 2, s * (d / 2 - 0.01)))
		TV.rb(g, 0.02, h, d, 0.006, modra, c + Vector3(s * (w / 2 - 0.01), h / 2, 0))
	for sx in [-1.0, 1.0]:
		TV.cy(g, 0.025, 0.025, 0.03, TV.plast(0xf2c230, 0.5), c + Vector3(sx * 0.3, 0.015, 0.16), Vector3.ZERO, 10)
	# veko opreté o stenu
	var veko := TV.rb(g, w + 0.02, 0.02, d + 0.02, 0.006, modra, c + Vector3(0, h + 0.18, -d / 2 - 0.0))
	veko.rotation.x = -PI / 2 + 0.12
	# maľované bodky na čele
	var farby := [0xe0453a, 0xf2c230, 0x58b368, 0xffffff]
	for i in 7:
		var fp := c + Vector3(-0.27 + i * 0.09, 0.14 + (i % 2) * 0.12, d / 2 + 0.001)
		TV.cy(g, 0.025, 0.025, 0.004, TV.plast(farby[i % 4], 0.45), fp, Vector3(PI / 2, 0, 0), 14)
	# hračky
	PST._gula(g, 0.08, _textura_mat(lopta_textura(), 0.35), c + Vector3(-0.17, 0.42, 0.02), Vector3.ONE, false, Vector3(0.4, 0.3, 0.2), 20)
	var kocky := [0xe0453a, 0x58b368, 0xf2c230]
	for i in 3:
		var k := TV.rb(g, 0.08, 0.08, 0.08, 0.008, _nater(kocky[i], 0.4), c + Vector3(0.05 + i * 0.07, 0.4 + (i % 2) * 0.03, -0.05 + i * 0.04))
		k.rotation = Vector3(0.3 * i, 0.5 * i, 0.2)
	# autíčko
	var a := Vector3(0.2, 0.43, 0.08)
	TV.rb(g, 0.16, 0.05, 0.08, 0.01, TV.plast(0xd8261e, 0.35, 0.5), a)
	TV.rb(g, 0.07, 0.04, 0.07, 0.01, TV.plast(0xd8261e, 0.35, 0.5), a + Vector3(-0.03, 0.045, 0))
	for sx in [-0.05, 0.05]:
		for sz in [-0.045, 0.045]:
			TV.cy(g, 0.02, 0.02, 0.014, TV.plast(0x1a1a1a, 0.6), a + Vector3(sx, -0.025, sz), Vector3(PI / 2, 0, 0), 12)
	_hotovo(g)


## Drevené kocky: veža a rozhádzané kúsky na zemi.
func _p_kocky() -> void:
	var g := _pri_stene(0.65, 0.6, 0.45, ["front", "right", "left", "back"], true)
	if g == null:
		return
	var farby := [0xe0453a, 0xf2c230, 0x3a7fd0, 0x58b368, 0xf08a24]
	var c := Vector3(-0.1, 0, 0.3)
	var y := 0.0
	for i in 4:
		var f: int = farby[i % 5]
		var k := TV.rb(g, 0.09, 0.09, 0.09, 0.008, _nater(f, 0.4), c + Vector3(_rng.randf_range(-0.01, 0.01), y + 0.045, _rng.randf_range(-0.01, 0.01)))
		k.rotation.y = _rng.randf_range(-0.3, 0.3)
		TV.rb(g, 0.055, 0.055, 0.004, 0.006, _nater(farby[(i + 2) % 5], 0.4), k.position + Vector3(0, 0, 0.046).rotated(Vector3.UP, k.rotation.y)).rotation.y = k.rotation.y
		y += 0.09
	var strecha := TV.cy(g, 0.06, 0.06, 0.09, _nater(0xe0453a, 0.4), c + Vector3(0, y + 0.03, 0), Vector3(PI / 2, 0, 0), 3)
	strecha.rotation = Vector3(PI / 2, 0, PI / 2)
	for i in 6:
		var p := c + Vector3(_rng.randf_range(0.05, 0.35), 0.045, _rng.randf_range(-0.15, 0.15))
		var k := TV.rb(g, 0.09, 0.09, 0.09, 0.008, _nater(farby[(i + 1) % 5], 0.4), p)
		k.rotation = Vector3(0, _rng.randf() * TAU, 0)
	var val := TV.cy(g, 0.045, 0.045, 0.09, _nater(0x3a7fd0, 0.4), c + Vector3(0.12, 0.045, 0.2), Vector3.ZERO, 18)
	val.rotation.z = PI / 2
	_hotovo(g, false)


## Farebná lopta v kúte.
func _p_lopta() -> void:
	var g := _pri_stene(0.32, 0.32, 0.3, ["front", "left", "right", "back"], true)
	if g == null:
		return
	PST._gula(g, 0.11, _textura_mat(lopta_textura(), 0.35), Vector3(0, 0.11, 0.16), Vector3.ONE, false, Vector3(0.3, 0.8, 0.2), 28)
	_hotovo(g, false)


## Plyšový macko opretý o stenu.
func _p_macko() -> void:
	var g := _pri_stene(0.42, 0.4, 0.5, ["front", "right", "left", "back"], true)
	if g == null:
		return
	var tsada := "curly_teddy_natural" if Z.ma_sadu("curly_teddy_natural") else "fabric_086"
	var plys := _latka(0xa87444, tsada, 9.0)
	var svetly := _latka(0xe8cda4, tsada, 9.0)
	var cierne := TV.plast(0x0d0d0d, 0.15, 0.8)
	var n := Node3D.new()
	n.position = Vector3(0, 0, 0.16)
	n.rotation.x = -0.12
	g.add_child(n)
	PST._gula(n, 0.11, plys, Vector3(0, 0.13, 0), Vector3(1, 1.15, 0.9), false, Vector3.ZERO, 20)
	PST._gula(n, 0.07, svetly, Vector3(0, 0.12, 0.05), Vector3(1, 1.2, 0.6), false, Vector3.ZERO, 16)
	PST._gula(n, 0.085, plys, Vector3(0, 0.31, 0.02), Vector3(1, 0.95, 0.95), false, Vector3.ZERO, 20)
	PST._gula(n, 0.036, svetly, Vector3(0, 0.29, 0.095), Vector3(1.1, 0.8, 0.9), false, Vector3.ZERO, 14)
	PST._gula(n, 0.014, cierne, Vector3(0, 0.303, 0.127), Vector3(1.2, 0.8, 0.8), false, Vector3.ZERO, 10)
	for s in [-1.0, 1.0]:
		PST._gula(n, 0.011, cierne, Vector3(s * 0.032, 0.33, 0.088), Vector3.ONE, false, Vector3.ZERO, 10)
		PST._gula(n, 0.033, plys, Vector3(s * 0.06, 0.38, 0.01), Vector3(1, 1, 0.55), false, Vector3.ZERO, 12)
		PST._gula(n, 0.02, svetly, Vector3(s * 0.06, 0.38, 0.022), Vector3(1, 1, 0.4), false, Vector3.ZERO, 10)
		PST._caps(n, 0.034, 0.15, plys, Vector3(s * 0.11, 0.17, 0.03), Vector3(-0.5, 0, s * 0.55))
		PST._caps(n, 0.042, 0.15, plys, Vector3(s * 0.065, 0.05, 0.09), Vector3(PI / 2 - 0.15, s * 0.2, 0))
		PST._gula(n, 0.032, svetly, Vector3(s * 0.068, 0.05, 0.165), Vector3(1, 1, 0.3), false, Vector3.ZERO, 12)
	# mašľa
	var masla := TV.plast(0xc8233a, 0.4, 0.4)
	for s in [-1.0, 1.0]:
		var sl := PST._gula(n, 0.028, masla, Vector3(s * 0.03, 0.23, 0.085), Vector3(1.2, 0.7, 0.4), false, Vector3.ZERO, 10)
		sl.rotation.z = s * 0.4
	PST._gula(n, 0.012, masla, Vector3(0, 0.23, 0.09), Vector3.ONE, false, Vector3.ZERO, 8)
	PST._zluc_uzol(n)


## Nízky detský vešiak s bundičkami a obrázkovými značkami.
func _p_vesiak_detsky() -> void:
	var g := _na_stenu(1.1, 0.8, 1.0, 1.15, ["back", "left", "right", "front"])
	if g == null:
		return
	var veci := [[0xe05a7a, "detska"], [0x3b8fd1, "detska"], [0xf2c230, "detska"], [0x58b368, "detska"]]
	var sirka := 1.05
	var znacky := [0xf2c230, 0xe0453a, 0x3a7fd0, 0x58b368]
	for i in 4:
		var x := -sirka / 2 + sirka / 5.0 * (i + 1)
		TV.rb(g, 0.09, 0.09, 0.006, 0.012, TV.plast(0xffffff, 0.5), Vector3(x, 0.56, 0.006))
		PST._gula(g, 0.026, TV.plast(znacky[i], 0.45), Vector3(x, 0.56, 0.01), Vector3(1, 1, 0.2), false, Vector3.ZERO, 12)
	_vesiak(g, veci, sirka)


## Školské aktovky opreté o stenu.
func _p_aktovky() -> void:
	var g := _pri_stene(0.95, 0.3, 0.45, ["left", "right", "back", "front"])
	if g == null:
		return
	var farby := [0x2f6db5, 0xe0453a, 0x58b368]
	for i in 3:
		var n := Node3D.new()
		n.position = Vector3(-0.31 + i * 0.31, 0, 0.1)
		n.rotation = Vector3(-0.14, _rng.randf_range(-0.15, 0.15), 0)
		g.add_child(n)
		var lt := _latka(farby[i], "fabric_086", 6.0)
		var tm := _latka(0x222428, "fabric_086", 6.0)
		TV.rb(n, 0.27, 0.36, 0.13, 0.045, lt, Vector3(0, 0.18, 0))
		TV.rb(n, 0.22, 0.15, 0.05, 0.03, lt, Vector3(0, 0.12, 0.075))
		TV.rb(n, 0.27, 0.16, 0.02, 0.03, tm, Vector3(0, 0.3, 0.06)).rotation.x = 0.1
		TV.bx(n, Vector3(0.2, 0.008, 0.004), TV.kov(0xb0b0b0, 0.4), Vector3(0, 0.2, 0.101))
		TV.rb(n, 0.06, 0.03, 0.004, 0.005, _reflex(), Vector3(-0.06, 0.08, 0.101))
		TV.rb(n, 0.06, 0.03, 0.004, 0.005, _reflex(), Vector3(0.06, 0.08, 0.101))
		_rurka(n, Vector3(-0.04, 0.36, 0.0), Vector3(0.0, 0.4, 0.0), 0.007, tm, 6)
		_rurka(n, Vector3(0.0, 0.4, 0.0), Vector3(0.04, 0.36, 0.0), 0.007, tm, 6)
		PST._zluc_uzol(n)
	m.pevny(g)


# --- sála, fara, dvor --------------------------------------------------------------------------

## Na okrúhlych stoloch: víno, poháre a malá kytička.
func _p_stol_vino() -> void:
	for sv in stoly_v:
		if str(sv[2]) != "rtable":
			continue
		var naj := _na_stole(0.14, ["rtable"], 0.3, sv[0])
		if naj.is_empty():
			continue
		var g: Node3D = m.skupina(naj[0], _rng.randf() * TAU)
		var flasa := _sklo(Color(0.12, 0.25, 0.12, 0.85))
		TV.lathe(g, [[0.0, 0.0], [0.036, 0.0], [0.037, 0.2], [0.03, 0.23], [0.014, 0.26], [0.013, 0.31], [0.0, 0.31]], flasa, Vector3(0, 0, 0), Vector3.ZERO, 20)
		TV.cy(g, 0.0375, 0.0375, 0.08, TV.mat(0xf1ead6, 0.8), Vector3(0, 0.1, 0), Vector3.ZERO, 20)
		TV.cy(g, 0.0145, 0.0145, 0.04, TV.kov(0x7a1222, 0.35), Vector3(0, 0.295, 0), Vector3.ZERO, 12)
		var sklo := _sklo(Color(0.9, 0.95, 1.0, 0.2))
		for s in [-1.0, 1.0]:
			var p := Vector3(s * 0.1, 0, 0.06)
			TV.lathe(g, [[0.0, 0.0], [0.03, 0.0], [0.03, 0.004], [0.004, 0.008], [0.004, 0.08], [0.03, 0.1], [0.036, 0.14], [0.034, 0.16], [0.0, 0.11]], sklo, p, Vector3.ZERO, 18)
			if s > 0:
				TV.lathe(g, [[0.0, 0.085], [0.024, 0.095], [0.03, 0.115], [0.0, 0.115]], _sklo(Color(0.5, 0.05, 0.1, 0.85)), p, Vector3.ZERO, 16)
		var k := Node3D.new()
		k.position = Vector3(-0.05, 0, -0.1)
		g.add_child(k)
		_kytica(k, 0.55, 0xf2f0ea)
		PST._zluc_uzol(k)
		_hotovo(g, false)


## Stojanový vešiak s kabátom, klobúkom a šálom.
func _p_vesiak_stojan() -> void:
	var g := _pri_stene(0.6, 0.6, 1.85, ["front", "left", "right", "back"], true)
	if g == null:
		return
	var s := Node3D.new()
	s.position = Vector3(0, 0, 0.3)
	g.add_child(s)
	var dr := _drevo(Color(0.42, 0.27, 0.16), 3.0)
	TV.lathe(s, [[0.0, 0.0], [0.03, 0.0], [0.028, 0.1], [0.02, 0.12], [0.022, 1.6], [0.03, 1.65], [0.035, 1.72], [0.02, 1.78], [0.0, 1.8]], dr, Vector3.ZERO, Vector3.ZERO, 16)
	for i in 4:
		var u := TAU * i / 4.0 + PI / 4
		var noha := Vector3(cos(u) * 0.25, 0.0, sin(u) * 0.25)
		_rurka(s, Vector3(0, 0.14, 0), noha.lerp(Vector3(0, 0.14, 0), 0.5) + Vector3(0, -0.02, 0), 0.016, dr, 8)
		_rurka(s, noha.lerp(Vector3(0, 0.14, 0), 0.5) + Vector3(0, -0.02, 0), noha + Vector3(0, 0.015, 0), 0.016, dr, 8)
		PST._gula(s, 0.02, dr, noha + Vector3(0, 0.015, 0), Vector3(1, 0.7, 1), false, Vector3.ZERO, 10)
		var hak := Vector3(cos(u) * 0.12, 1.66, sin(u) * 0.12)
		_rurka(s, Vector3(0, 1.6, 0), hak, 0.012, dr, 8)
		PST._gula(s, 0.018, dr, hak, Vector3.ONE, false, Vector3.ZERO, 10)
	# kabát na jednom háku (visí smerom do izby)
	_kabat(s, Vector3(0.0, 1.27, 0.14), 0.0, 0x3d3a36)
	# klobúk navrchu
	var kl := _latka(0x4b4033, "fabric_086", 5.0)
	TV.cy(s, 0.15, 0.15, 0.012, kl, Vector3(0.02, 1.8, 0), Vector3(0.1, 0, 0.08), 26)
	TV.lathe(s, [[0.0, 0.0], [0.09, 0.0], [0.085, 0.09], [0.06, 0.11], [0.0, 0.11]], kl, Vector3(0.02, 1.805, 0), Vector3(0.1, 0, 0.08), 22)
	TV.cy(s, 0.091, 0.091, 0.02, TV.mat(0x221d18, 0.6), Vector3(0.02, 1.815, 0), Vector3(0.1, 0, 0.08), 22)
	# šál prevesený cez hák
	var sal := _latka(0x8a1f2a, "fabric_086", 8.0)
	for sx in [-1.0, 1.0]:
		var p := Vector3(-0.08 + sx * 0.04, 1.42, -0.09)
		TV.rb(s, 0.14, 0.45, 0.02, 0.02, sal, p).rotation = Vector3(0.15, 0.6, sx * 0.05)
	_hotovo(g)


## Reprobedňa na statíve (kapela).
func _p_reproduktor() -> void:
	var g := _pri_stene(0.7, 0.7, 1.9, ["back", "left", "right", "front"], true)
	if g == null:
		return
	var s := Node3D.new()
	s.position = Vector3(0, 0, 0.35)
	s.rotation.y = _rng.randf_range(-0.35, 0.35)
	g.add_child(s)
	var kov := TV.kov(0x1c1c1c, 0.4)
	TV.cy(s, 0.02, 0.02, 1.2, kov, Vector3(0, 0.62, 0), Vector3.ZERO, 12)
	TV.cy(s, 0.026, 0.026, 0.06, kov, Vector3(0, 0.55, 0), Vector3.ZERO, 12)
	for i in 3:
		var u := TAU * i / 3.0
		_rurka(s, Vector3(0, 0.55, 0), Vector3(cos(u) * 0.42, 0.0, sin(u) * 0.42), 0.012, kov, 8)
		_rurka(s, Vector3(0, 0.3, 0), Vector3(cos(u) * 0.2, 0.28, sin(u) * 0.2), 0.008, kov, 6)
	var skrina := _latka(0x161616, "rubber_004", 4.0)
	TV.rb(s, 0.38, 0.58, 0.3, 0.02, skrina, Vector3(0, 1.52, 0))
	TV.rb(s, 0.35, 0.55, 0.01, 0.01, TV.kov(0x2a2a2c, 0.62), Vector3(0, 1.52, 0.151))
	TV.rb(s, 0.08, 0.02, 0.003, 0.003, TV.kov(0xc4c6c8, 0.25), Vector3(0, 1.3, 0.157))
	for sx in [-1.0, 1.0]:
		TV.rb(s, 0.012, 0.12, 0.05, 0.005, kov, Vector3(sx * 0.195, 1.6, 0))
	_rurka(s, Vector3(0.0, 1.3, -0.15), Vector3(0.03, 0.62, -0.04), 0.006, TV.plast(0x111111, 0.5), 6)
	_rurka(s, Vector3(0.03, 0.62, -0.04), Vector3(0.05, 0.01, -0.3), 0.006, TV.plast(0x111111, 0.5), 6)
	_hotovo(g)


## Plastové prepravky s fľašami (jedna na druhej).
func _p_debna_flase() -> void:
	var g := _pri_stene(0.48, 0.36, 0.62, ["front", "right", "left", "back"], true)
	if g == null:
		return
	var plast := TV.plast(0x2b6b34, 0.45, 0.4)
	var flasa := _sklo(Color(0.35, 0.17, 0.05, 0.82))
	var c := Vector3(0, 0, 0.18)
	var w := 0.4
	var d := 0.3
	for patro in 2:
		var y := patro * 0.29
		TV.rb(g, w, 0.015, d, 0.005, plast, c + Vector3(0, y + 0.008, 0))
		for s in [-1.0, 1.0]:
			TV.rb(g, w, 0.28, 0.012, 0.005, plast, c + Vector3(0, y + 0.14, s * (d / 2 - 0.006)))
			TV.rb(g, 0.012, 0.28, d, 0.005, plast, c + Vector3(s * (w / 2 - 0.006), y + 0.14, 0))
			TV.rb(g, 0.004, 0.04, 0.1, 0.01, TV.plast(0x10301a, 0.6), c + Vector3(s * (w / 2 + 0.001), y + 0.23, 0))
		for i in 3:
			TV.bx(g, Vector3(0.006, 0.18, d - 0.02), plast, c + Vector3(-0.1 + i * 0.1, y + 0.1, 0))
		for j in 2:
			TV.bx(g, Vector3(w - 0.02, 0.18, 0.006), plast, c + Vector3(0, y + 0.1, -0.05 + j * 0.1))
		if patro == 0:
			continue
		for i in 4:
			for j in 3:
				if _rng.randf() < 0.2:
					continue
				var p := c + Vector3(-0.15 + i * 0.1, y + 0.015, -0.1 + j * 0.1)
				TV.lathe(g, [[0.0, 0.0], [0.03, 0.0], [0.031, 0.15], [0.026, 0.18], [0.012, 0.21], [0.011, 0.25], [0.013, 0.255], [0.0, 0.255]], flasa, p, Vector3.ZERO, 14)
				TV.cy(g, 0.0135, 0.0135, 0.01, TV.kov(0xc9a43a, 0.35), p + Vector3(0, 0.26, 0), Vector3.ZERO, 10)
				TV.cy(g, 0.0315, 0.0315, 0.06, TV.mat(0xe9dcb0, 0.7), p + Vector3(0, 0.08, 0), Vector3.ZERO, 14)
	_hotovo(g)


## Prútený kôš na prádlo s uterákom prevaleným cez okraj.
func _p_kos_pradlo() -> void:
	var g := _pri_stene(0.5, 0.4, 0.55, ["front", "right", "left", "back"], true)
	if g == null:
		return
	var c := Vector3(0, 0, 0.2)
	var pr := _prutie()
	var k := TV.lathe(g, [[0.0, 0.0], [0.19, 0.0], [0.21, 0.44], [0.22, 0.45], [0.2, 0.45], [0.185, 0.02], [0.0, 0.02]], pr, c, Vector3.ZERO, 28)
	k.scale = Vector3(1, 1, 0.78)
	var o := TV.cy(g, 0.218, 0.218, 0.025, pr, c + Vector3(0, 0.445, 0), Vector3.ZERO, 28)
	o.scale = Vector3(1, 1, 0.78)
	for s in [-1.0, 1.0]:
		TV.rb(g, 0.006, 0.035, 0.08, 0.01, TV.mat(0x2a1e14, 0.9), c + Vector3(s * 0.21, 0.39, 0))
	var farby := [0xf2f0ea, 0x7fa8c9, 0xe8c4c4]
	var frote := "terry_cloth" if Z.ma_sadu("terry_cloth") else "fabric_086"
	for i in 3:
		PST._gula(g, 0.1, _latka(farby[i], frote, 6.0), c + Vector3(-0.07 + i * 0.07, 0.43, _rng.randf_range(-0.04, 0.04)), Vector3(1, 0.35, 0.8), false, Vector3.ZERO, 12)
	var ut := _latka(0x7fa8c9, frote, 5.0)
	TV.rb(g, 0.2, 0.02, 0.1, 0.01, ut, c + Vector3(0.05, 0.46, 0.13))
	TV.rb(g, 0.2, 0.22, 0.012, 0.006, ut, c + Vector3(0.05, 0.35, 0.18)).rotation.x = -0.08
	_hotovo(g)


## Biela kúpeľňová stolička so zloženými uterákmi.
func _p_stolicka_kup() -> void:
	var g := _pri_stene(0.42, 0.42, 0.6, ["right", "left", "front", "back"], true)
	if g == null:
		return
	var biela := _nater(0xf2f0ea, 0.4)
	var c := Vector3(0, 0, 0.21)
	var sedak := 0.475
	if _model_do("painted_wooden_stool", g, c, 0.2, 0.82) != null:
		sedak = 0.58 * 0.82
	else:
		TV.rb(g, 0.34, 0.03, 0.34, 0.01, biela, c + Vector3(0, 0.46, 0))
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_rurka(g, c + Vector3(sx * 0.13, 0.45, sz * 0.13), c + Vector3(sx * 0.16, 0.0, sz * 0.16), 0.016, biela, 8)
			_rurka(g, c + Vector3(sx * 0.15, 0.18, -0.15), c + Vector3(sx * 0.15, 0.18, 0.15), 0.01, biela, 6)
	var farby := [0x5d8fb8, 0xf4f2ec, 0x5d8fb8]
	for i in 3:
		var u := TV.rb(g, 0.28, 0.04, 0.2, 0.018, _latka(farby[i], "terry_cloth" if Z.ma_sadu("terry_cloth") else "fabric_086", 6.0), c + Vector3(_rng.randf_range(-0.01, 0.01), sedak + 0.02 + i * 0.04, 0))
		u.rotation.y = _rng.randf_range(-0.08, 0.08)
	PST._gula(g, 0.035, TV.plast(0xe8d7b0, 0.4), c + Vector3(0.06, sedak + 0.145, 0.0), Vector3(1.3, 0.55, 0.9), false, Vector3.ZERO, 12)
	_hotovo(g)


## Sklenená polička: šampón, sprchový gél, pohár s kefkami, mydlo.
func _p_polica_kozmetika() -> void:
	var g := _na_stenu(0.6, 0.35, 1.35, 1.55, ["back", "left", "right", "front"])
	if g == null:
		return
	var chrom := TV.kov(0xd6d8da, 0.12)
	TV.rb(g, 0.6, 0.01, 0.14, 0.004, _sklo(Color(0.75, 0.9, 0.85, 0.35)), Vector3(0, -0.12, 0.08))
	for x in [-0.25, 0.25]:
		TV.rb(g, 0.02, 0.05, 0.14, 0.006, chrom, Vector3(x, -0.13, 0.07))
		TV.cy(g, 0.016, 0.016, 0.01, chrom, Vector3(x, -0.13, 0.005), Vector3(PI / 2, 0, 0), 12)
	var y := -0.115
	TV.lathe(g, [[0.0, 0.0], [0.03, 0.0], [0.032, 0.15], [0.02, 0.17], [0.0, 0.17]], TV.plast(0x2f8f9a, 0.3, 0.5), Vector3(-0.2, y, 0.08), Vector3.ZERO, 18)
	TV.cy(g, 0.017, 0.017, 0.025, TV.plast(0xf2f2f2, 0.35), Vector3(-0.2, y + 0.18, 0.08), Vector3.ZERO, 12)
	TV.rb(g, 0.07, 0.17, 0.035, 0.015, TV.plast(0xd85a8a, 0.3, 0.5), Vector3(-0.1, y + 0.085, 0.08))
	TV.cy(g, 0.012, 0.012, 0.02, TV.plast(0xffffff, 0.35), Vector3(-0.1, y + 0.18, 0.08), Vector3.ZERO, 10)
	var pohar := Vector3(0.04, y, 0.08)
	TV.lathe(g, [[0.0, 0.0], [0.032, 0.0], [0.036, 0.1], [0.032, 0.1], [0.028, 0.008], [0.0, 0.008]], _sklo(Color(0.85, 0.95, 0.95, 0.3)), pohar, Vector3.ZERO, 18)
	var kf := [TV.plast(0x3a7fd0, 0.35), TV.plast(0x58b368, 0.35)]
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var top := pohar + Vector3(s * 0.025, 0.19, 0.0)
		_rurka(g, pohar + Vector3(-s * 0.01, 0.01, 0.0), top, 0.005, kf[i], 6)
		TV.rb(g, 0.012, 0.03, 0.015, 0.004, TV.mat(0xf4f4f4, 0.8), top + Vector3(0, 0.01, 0.008))
	TV.rb(g, 0.12, 0.012, 0.08, 0.02, _glazura(0xf3f0e8), Vector3(0.18, y + 0.006, 0.08))
	TV.rb(g, 0.08, 0.025, 0.05, 0.012, TV.plast(0xf2e2c0, 0.5), Vector3(0.18, y + 0.025, 0.08))
	_hotovo(g, false)


func _p_kriz_maly() -> void:
	var g := _na_stenu(0.2, 0.3, 1.8, 2.1, ["back", "left", "right", "front"])
	if g == null:
		return
	_kriz(g, 0.6)


## Hlinené kvetináče: muškát, buxus a levanduľa (na dvore pri dome).
func _p_kvetinace() -> void:
	var g := _pri_stene(1.2, 0.45, 0.8, ["back", "left", "right", "front"])
	if g == null:
		return
	var hlina := _hlina()
	var zem := TV.mat(0x3b2a1e, 0.95)
	# veľký kvetináč s buxusom
	var p1 := Vector3(-0.38, 0, 0.22)
	TV.lathe(g, [[0.0, 0.0], [0.13, 0.0], [0.17, 0.32], [0.185, 0.32], [0.185, 0.36], [0.0, 0.36]], hlina, p1, Vector3.ZERO, 24)
	TV.cy(g, 0.165, 0.165, 0.01, zem, p1 + Vector3(0, 0.35, 0), Vector3.ZERO, 24)
	var bux := [TV.mat(0x2d5a26, 0.75), TV.mat(0x3a6b2c, 0.75), TV.mat(0x24481f, 0.8)]
	PST._gula(g, 0.19, bux[0], p1 + Vector3(0, 0.55, 0), Vector3(1, 0.95, 1), false, Vector3.ZERO, 20)
	for i in 22:
		var u := _rng.randf() * TAU
		var v := _rng.randf_range(-1.1, 1.3)
		var smer := Vector3(cos(u) * cos(v), sin(v), sin(u) * cos(v))
		PST._gula(g, _rng.randf_range(0.04, 0.065), bux[i % 3], p1 + Vector3(0, 0.55, 0) + smer * 0.17, Vector3.ONE, false, Vector3.ZERO, 8)
	_rurka(g, p1 + Vector3(0, 0.35, 0), p1 + Vector3(0, 0.42, 0), 0.015, _drevo(Color(0.45, 0.32, 0.2)), 6)
	# muškát
	_muskat(g, Vector3(0.0, 0.0, 0.2), 3, 0xe0457a)
	# levanduľa
	var p3 := Vector3(0.36, 0, 0.21)
	TV.lathe(g, [[0.0, 0.0], [0.1, 0.0], [0.13, 0.22], [0.14, 0.22], [0.14, 0.25], [0.0, 0.25]], hlina, p3, Vector3.ZERO, 22)
	TV.cy(g, 0.125, 0.125, 0.01, zem, p3 + Vector3(0, 0.24, 0), Vector3.ZERO, 22)
	var stonka := TV.mat(0x7f9a6a, 0.8)
	var fial := TV.mat(0x7a5aa8, 0.7)
	for i in 26:
		var u := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 0.09
		var a := p3 + Vector3(cos(u) * r * 0.5, 0.25, sin(u) * r * 0.5)
		var b := p3 + Vector3(cos(u) * (r + 0.06), 0.45 + _rng.randf() * 0.1, sin(u) * (r + 0.06))
		_rurka(g, a, b, 0.0025, stonka, 4)
		_rurka(g, b, b + (b - a).normalized() * 0.06, 0.008, fial, 6)
	_hotovo(g)


## Kanva na polievanie.
func _p_konva() -> void:
	if _model_pri_stene("watering_can_metal_01", ["back", "left", "right", "front"], true, PI / 2 - 0.3, 1.25) != null:
		return
	var g := _pri_stene(0.55, 0.32, 0.45, ["back", "left", "right", "front"], true)
	if g == null:
		return
	var zinok := _zinok(Color(0.78, 0.9, 0.82))
	var n := Node3D.new()
	n.position = Vector3(-0.05, 0, 0.16)
	g.add_child(n)
	var telo := TV.lathe(n, [[0.0, 0.0], [0.1, 0.0], [0.11, 0.02], [0.11, 0.2], [0.095, 0.25], [0.05, 0.27], [0.0, 0.27]], zinok, Vector3.ZERO, Vector3.ZERO, 28)
	telo.scale = Vector3(1.3, 1, 0.85)
	TV.cy(n, 0.04, 0.04, 0.03, zinok, Vector3(-0.03, 0.28, 0), Vector3.ZERO, 16)
	var a := Vector3(0.12, 0.05, 0)
	var b := Vector3(0.32, 0.3, 0)
	var ch := TV.cy(n, 0.011, 0.02, a.distance_to(b), zinok, (a + b) / 2, Vector3.ZERO, 12)
	ch.rotation.z = -atan2(b.x - a.x, b.y - a.y)
	var rz := TV.cy(n, 0.035, 0.018, 0.035, zinok, b, Vector3.ZERO, 16)
	rz.rotation.z = -0.9
	var body: Array = []
	for i in 8:
		var u := PI * i / 7.0
		body.append(Vector3(-0.13 * cos(u) - 0.02, 0.26 + 0.12 * sin(u), 0))
	for i in 7:
		_rurka(n, body[i], body[i + 1], 0.009, zinok, 8)
	PST._zluc_uzol(n)
	_hotovo(g)


## Záhradný trpaslík z glazovanej keramiky.
func _p_trpaslik() -> void:
	if _model_pri_stene("garden_gnome", ["back", "left", "right", "front"], true, _rng.randf_range(-0.4, 0.4), 0.75) != null:
		return
	var g := _pri_stene(0.32, 0.32, 0.55, ["back", "left", "right", "front"], true)
	if g == null:
		return
	var n := Node3D.new()
	n.position = Vector3(0, 0, 0.17)
	n.rotation.y = _rng.randf_range(-0.4, 0.4)
	g.add_child(n)
	var koza := _glazura(0xf0c6a8)
	for s in [-1.0, 1.0]:
		PST._gula(n, 0.03, _glazura(0x3b2416), Vector3(s * 0.04, 0.02, 0.02), Vector3(1, 0.7, 1.5), false, Vector3.ZERO, 12)
	TV.lathe(n, [[0.0, 0.0], [0.085, 0.0], [0.09, 0.05], [0.075, 0.17], [0.045, 0.22], [0.0, 0.22]], _glazura(0x2f5fa8), Vector3(0, 0.025, 0), Vector3.ZERO, 22)
	TV.cy(n, 0.083, 0.083, 0.02, _glazura(0x2a1a10), Vector3(0, 0.1, 0), Vector3.ZERO, 22)
	TV.rb(n, 0.03, 0.025, 0.01, 0.004, TV.kov(0xd4af37, 0.3), Vector3(0, 0.1, 0.084))
	for s in [-1.0, 1.0]:
		PST._caps(n, 0.022, 0.1, _glazura(0xc8233a), Vector3(s * 0.08, 0.16, 0.02), Vector3(-0.6, 0, s * 0.5))
		PST._gula(n, 0.02, koza, Vector3(s * 0.07, 0.12, 0.07), Vector3.ONE, false, Vector3.ZERO, 10)
	PST._gula(n, 0.055, koza, Vector3(0, 0.29, 0), Vector3.ONE, false, Vector3.ZERO, 18)
	PST._gula(n, 0.018, _glazura(0xe08a7a), Vector3(0, 0.285, 0.055), Vector3.ONE, false, Vector3.ZERO, 10)
	for s in [-1.0, 1.0]:
		PST._gula(n, 0.008, _glazura(0x111111), Vector3(s * 0.02, 0.305, 0.048), Vector3.ONE, false, Vector3.ZERO, 8)
	var brada := PST._gula(n, 0.055, _glazura(0xf4f4f0), Vector3(0, 0.245, 0.035), Vector3(1, 1.25, 0.65), false, Vector3.ZERO, 16)
	brada.name = "Brada"
	TV.lathe(n, [[0.0, 0.0], [0.062, 0.0], [0.05, 0.07], [0.025, 0.15], [0.0, 0.19]], _glazura(0xc8233a), Vector3(0, 0.315, -0.005), Vector3(-0.2, 0, 0.1), 20)
	PST._zluc_uzol(n)
	m.pevny(g)


## Bicykel opretý o stenu domu (s košíkom na riadidlách).
func _p_bicykel_zastupca() -> void:
	var g := _pri_stene(1.8, 0.5, 1.15, ["back", "left", "right", "front"])
	if g == null:
		return
	var s := Node3D.new()
	s.position = Vector3(0, 0, 0.22)
	s.rotation.x = -0.1
	g.add_child(s)
	var ram := TV.kov(0x6e1f22, 0.35)
	var chrom := TV.kov(0xc8cacc, 0.18)
	var guma := _latka(0x1a1a1a, "rubber_004", 8.0)
	var R := Vector3(-0.53, 0.34, 0)
	var F := Vector3(0.53, 0.34, 0)
	for st in [R, F]:
		var t := TorusMesh.new()
		t.inner_radius = 0.305
		t.outer_radius = 0.345
		t.rings = 40
		t.ring_segments = 8
		TV.mi(s, t, guma, st, Vector3(PI / 2, 0, 0))
		var o := TorusMesh.new()
		o.inner_radius = 0.293
		o.outer_radius = 0.31
		o.rings = 40
		o.ring_segments = 6
		TV.mi(s, o, chrom, st, Vector3(PI / 2, 0, 0))
		TV.cy(s, 0.02, 0.02, 0.1, chrom, st, Vector3(PI / 2, 0, 0), 10)
		for i in 16:
			var u := TAU * i / 16.0
			var sz := 0.035 if i % 2 == 0 else -0.035
			_rurka(s, st + Vector3(0, 0, sz), st + Vector3(cos(u) * 0.295, sin(u) * 0.295, 0), 0.0018, chrom, 4)
	var BB := Vector3(-0.06, 0.3, 0)
	var S := Vector3(-0.2, 0.82, 0)
	var H1 := Vector3(0.36, 0.86, 0)
	var H0 := Vector3(0.4, 0.7, 0)
	_rurka(s, BB, S + Vector3(0, 0.03, 0), 0.016, ram, 10)
	_rurka(s, BB, H0, 0.018, ram, 10)
	_rurka(s, S.lerp(BB, 0.35), H0.lerp(H1, 0.3), 0.015, ram, 10)
	_rurka(s, H0, H1, 0.02, ram, 10)
	for sz in [-0.04, 0.04]:
		_rurka(s, R + Vector3(0, 0, sz), BB + Vector3(0, 0, sz * 0.5), 0.01, ram, 8)
		_rurka(s, R + Vector3(0, 0, sz), S + Vector3(0, -0.02, sz * 0.4), 0.009, ram, 8)
		_rurka(s, H0, F + Vector3(0, 0, sz), 0.011, ram, 8)

	# blatníky (oblúk z krátkych plechov)
	for st in [R, F]:
		for i in 7:
			var um := 0.25 + (i + 0.5) * 0.36
			var bl := TV.rb(s, 0.135, 0.005, 0.055, 0.002, chrom, (st as Vector3) + Vector3(cos(um) * 0.375, sin(um) * 0.375, 0))
			bl.rotation.z = um + PI / 2
	# sedlo
	_rurka(s, S, S + Vector3(-0.02, 0.12, 0), 0.012, chrom, 8)
	TV.rb(s, 0.24, 0.05, 0.15, 0.025, TV.mat(0x2a1a12, 0.55), S + Vector3(-0.02, 0.15, 0))
	# riadidlá
	var st2 := H1 + Vector3(-0.02, 0.1, 0)
	_rurka(s, H1, st2, 0.012, chrom, 8)
	for sz in [-1.0, 1.0]:
		var konc := st2 + Vector3(-0.1, 0.02, sz * 0.26)
		_rurka(s, st2, konc, 0.01, chrom, 8)
		TV.cy(s, 0.016, 0.016, 0.1, TV.mat(0x1a1a1a, 0.6), konc + Vector3(-0.04, 0, 0), Vector3(0, 0, PI / 2), 10)
	# kľuky, pedále a prevodník
	TV.cy(s, 0.09, 0.09, 0.006, chrom, BB + Vector3(0, 0, 0.05), Vector3(PI / 2, 0, 0), 24)
	for sz in [-1.0, 1.0]:
		var pd := BB + Vector3(sz * 0.12, -sz * 0.08, sz * 0.07)
		_rurka(s, BB + Vector3(0, 0, sz * 0.06), pd, 0.009, chrom, 6)
		TV.rb(s, 0.09, 0.02, 0.06, 0.005, TV.plast(0x1a1a1a, 0.6), pd + Vector3(0, 0, sz * 0.04))
	_rurka(s, BB + Vector3(0, 0.09, 0.05), R + Vector3(0, 0.05, 0.05), 0.004, TV.kov(0x333333, 0.5), 4)
	_rurka(s, BB + Vector3(0, -0.09, 0.05), R + Vector3(0, -0.05, 0.05), 0.004, TV.kov(0x333333, 0.5), 4)
	# košík
	var pr := _prutie(false)
	TV.rb(s, 0.26, 0.2, 0.34, 0.02, pr, H1 + Vector3(0.18, 0.02, 0))
	_hotovo(g)


## Kopa starých pneumatík.
func _p_pneu_kopa() -> void:
	var g := _pri_stene(0.66, 0.66, 0.9, ["back", "left", "right", "front"], true)
	if g == null:
		return
	var guma := _latka(0x1d1d1d, "rubber_004", 5.0)
	for i in 4:
		var t := TorusMesh.new()
		t.inner_radius = 0.18
		t.outer_radius = 0.3
		t.rings = 36
		t.ring_segments = 12
		var p := Vector3(_rng.randf_range(-0.02, 0.02), 0.1 + i * 0.19, 0.33 + _rng.randf_range(-0.02, 0.02))
		var mi := TV.mi(g, t, guma, p)
		mi.scale = Vector3(1, 1.55, 1)
		mi.rotation = Vector3(_rng.randf_range(-0.04, 0.04), _rng.randf() * TAU, _rng.randf_range(-0.04, 0.04))
		if i == 3:
			TV.cy(g, 0.2, 0.2, 0.12, TV.kov(0x2a2a2c, 0.5), p, Vector3.ZERO, 24)
			TV.cy(g, 0.06, 0.06, 0.125, TV.kov(0x8a8c8e, 0.35), p, Vector3.ZERO, 16)
	_hotovo(g)


## Girlandy z farebných vlajočiek od lustra (disko gule) do kútov sály.
func _p_girlandy() -> void:
	var stred := Vector3(0, 2.92, 0.5)
	for f in kap.get("furn", []):
		if str(f[0]) == "disco":
			stred = Vector3(float(f[1]), 2.92, float(f[3]) if f.size() > 3 else 0.0)
	var g: Node3D = m.skupina(Vector3.ZERO)
	var snura := TV.mat(0xe8e2d0, 0.8)
	var farby := [0xd8261e, 0xf2c230, 0x2f8a3e, 0x2f6db5, 0xf4f2ec]
	var mats: Array = farby.map(func(c): return TV.plast(c, 0.6, 0.1))
	var prizma := PrismMesh.new()
	prizma.size = Vector3(0.15, 0.19, 0.004)
	for roh in [Vector3(-3.97, 2.7, -2.0), Vector3(3.97, 2.7, -2.0), Vector3(-3.97, 2.7, 2.97), Vector3(3.97, 2.7, 2.97)]:
		var a := stred
		var b: Vector3 = roh
		var dlzka := a.distance_to(b)
		var n := int(dlzka / 0.24)
		var body: Array = []
		for i in n + 1:
			var t := float(i) / n
			body.append(a.lerp(b, t) + Vector3(0, -0.32 * 4.0 * t * (1.0 - t), 0))
		for i in n:
			_rurka(g, body[i], body[i + 1], 0.003, snura, 4)
			if i == 0:
				continue
			var p: Vector3 = body[i]
			var smer := (body[i + 1] as Vector3) - p
			var vl := TV.mi(g, prizma, mats[i % mats.size()], p + Vector3(0, -0.1, 0))
			vl.rotation = Vector3(0, -atan2(smer.z, smer.x), PI)
	_hotovo(g, false)
	pridane.append(["strop", stred])


## Ručne maľovaný transparent nad pódiom.
func _p_transparent() -> void:
	var st := Vector3.ZERO
	var nasiel := false
	for f in kap.get("furn", []):
		if str(f[0]) == "stage":
			st = Vector3(float(f[1]), 0, float(f[2]))
			nasiel = true
	if not nasiel:
		return
	var g: Node3D = m.skupina(Vector3(st.x, 2.42, -D + 0.75))
	var platno := _latka(0xf3efe2, "fabric_086", 3.0)
	TV.rb(g, 3.0, 0.5, 0.012, 0.004, platno, Vector3.ZERO)
	for s in [-1.0, 1.0]:
		TV.cy(g, 0.012, 0.012, 0.52, _drevo(Color(0.6, 0.45, 0.3)), Vector3(s * 1.52, 0, 0.0), Vector3.ZERO, 8)
		_rurka(g, Vector3(s * 1.5, 0.25, 0), Vector3(s * 1.3, 0.58, -0.05), 0.003, TV.mat(0xd8cfb8, 0.8), 4)
	var nap := Label3D.new()
	nap.text = "KATARÍNSKA ZÁBAVA"
	nap.font = load("res://pisma/BarlowCondensed-ExtraBold.ttf")
	nap.font_size = 96
	nap.pixel_size = 0.0034
	nap.modulate = Color(0.72, 0.1, 0.12)
	nap.shaded = true
	nap.double_sided = false
	nap.outline_size = 0
	nap.position = Vector3(0, 0.02, 0.008)
	g.add_child(nap)
	# kvietky po stranách nápisu
	for s in [-1.0, 1.0]:
		for i in 3:
			var c: int = [0xd8261e, 0x2f8a3e, 0xf2c230][i]
			PST._gula(g, 0.035, TV.plast(c, 0.6, 0.1), Vector3(s * (1.25 + i * 0.06), 0.1 - i * 0.09, 0.012), Vector3(1, 1, 0.2), false, Vector3.ZERO, 10)
	PST._zluc_uzol(g)
	pridane.append(["back", st.x])


## Vyšívaná kuchynská nástenka na drevenej tyčke (modrá výšivka na bielom plátne).
func _p_nastenka() -> void:
	var g := _na_stenu(0.75, 0.55, 1.6, 1.85, ["left", "right", "front", "back"])
	if g == null:
		return
	var platno := _latka(0xfbf8f0, "rough_linen", 4.0) if Z.ma_sadu("rough_linen") else _latka(0xf6f3ea, "fabric_086", 6.0)
	var modra := Color(0.12, 0.27, 0.62)
	TV.rb(g, 0.7, 0.46, 0.006, 0.003, platno, Vector3(0, -0.02, 0.012))
	# vyšitý okraj
	var vys := TV.mat(0x1f4a9e, 0.8)
	for y in [0.17, -0.21]:
		TV.bx(g, Vector3(0.62, 0.006, 0.002), vys, Vector3(0, y, 0.0165))
	for i in 9:
		PST._gula(g, 0.009, vys, Vector3(-0.28 + i * 0.07, -0.18, 0.016), Vector3(1, 1, 0.3), false, Vector3.ZERO, 6)
	TV.cy(g, 0.011, 0.011, 0.78, _drevo(Color(0.55, 0.38, 0.22)), Vector3(0, 0.22, 0.02), Vector3(0, 0, PI / 2), 10)
	for s in [-1.0, 1.0]:
		PST._gula(g, 0.017, _drevo(Color(0.45, 0.3, 0.18)), Vector3(s * 0.4, 0.22, 0.02), Vector3.ONE, false, Vector3.ZERO, 10)
		_rurka(g, Vector3(s * 0.3, 0.22, 0.02), Vector3(0, 0.33, 0.006), 0.002, TV.mat(0xd8cfb8, 0.8), 4)
	TV.cy(g, 0.006, 0.006, 0.02, TV.kov(0x777777, 0.4), Vector3(0, 0.33, 0.01), Vector3(PI / 2, 0, 0), 6)
	var texty := ["Kde je láska,\ntam je šťastie", "Dobrú chuť\na veselú myseľ", "Čo sa uvarí\ns láskou, chutí"]
	var nap := Label3D.new()
	nap.text = texty[absi(hash(str(kap.get("short", "")))) % texty.size()]
	nap.font = load("res://pisma/Barlow-SemiBold.ttf")
	nap.font_size = 64
	nap.pixel_size = 0.0018
	nap.line_spacing = -6.0
	nap.modulate = modra
	nap.shaded = true
	nap.position = Vector3(0, -0.01, 0.0165)
	g.add_child(nap)
	# vyšité kvietky v rohoch
	for s in [-1.0, 1.0]:
		for k in 5:
			var u := TAU * k / 5.0
			PST._gula(g, 0.011, TV.mat(0xc8233a, 0.8), Vector3(s * 0.28 + cos(u) * 0.016, 0.1 + sin(u) * 0.016, 0.016), Vector3(1, 1, 0.3), false, Vector3.ZERO, 6)
		PST._gula(g, 0.008, TV.mat(0xf2c230, 0.8), Vector3(s * 0.28, 0.1, 0.017), Vector3(1, 1, 0.3), false, Vector3.ZERO, 6)
	PST._zluc_uzol(g)


## Polička s koreninami a dózami (cukor, múka, soľ).
func _p_polica_korenie() -> void:
	var g := _na_stenu(0.7, 0.32, 1.45, 1.7, ["back", "left", "right", "front"])
	if g == null:
		return
	var dr := _drevo(Color(0.6, 0.42, 0.26), 2.5)
	TV.rb(g, 0.7, 0.025, 0.16, 0.005, dr, Vector3(0, -0.13, 0.08))
	TV.rb(g, 0.7, 0.03, 0.012, 0.004, dr, Vector3(0, -0.1, 0.155))
	for x in [-0.33, 0.33]:
		TV.rb(g, 0.02, 0.2, 0.16, 0.005, dr, Vector3(x, -0.04, 0.08))
	var y := -0.1175
	# smaltované dózy s nápisom (biele s červeným viečkom)
	var dozy := ["CUKOR", "MÚKA", "SOĽ"]
	for i in 3:
		var p := Vector3(-0.24 + i * 0.12, y, 0.075)
		TV.cy(g, 0.045, 0.045, 0.13, _glazura(0xf3f0e8), p + Vector3(0, 0.065, 0), Vector3.ZERO, 22)
		TV.cy(g, 0.047, 0.047, 0.02, _glazura(0xb3261e), p + Vector3(0, 0.14, 0), Vector3.ZERO, 22)
		PST._gula(g, 0.012, TV.plast(0x1a1a1a, 0.4), p + Vector3(0, 0.155, 0), Vector3(1, 0.6, 1), false, Vector3.ZERO, 8)
		var n := Label3D.new()
		n.text = dozy[i]
		n.font = load("res://pisma/BarlowCondensed-SemiBold.ttf")
		n.font_size = 48
		n.pixel_size = 0.0007
		n.modulate = Color(0.1, 0.2, 0.5)
		n.shaded = true
		n.position = p + Vector3(0, 0.07, 0.0462)
		g.add_child(n)
	# korenie v skle
	var farby := [0x8a2a14, 0x3e5a22, 0xc89a2a, 0x5a3a22]
	for i in 4:
		var p := Vector3(0.1 + i * 0.065, y, 0.08)
		TV.cy(g, 0.022, 0.022, 0.07, TV.mat(farby[i], 0.9), p + Vector3(0, 0.033, 0), Vector3.ZERO, 12)
		TV.cy(g, 0.025, 0.025, 0.085, _sklo(Color(0.9, 0.95, 0.95, 0.2)), p + Vector3(0, 0.0425, 0), Vector3.ZERO, 14)
		TV.cy(g, 0.026, 0.026, 0.018, TV.kov(0xb0b2b4, 0.3), p + Vector3(0, 0.094, 0), Vector3.ZERO, 14)
	PST._zluc_uzol(g)


## Obrus na kuchynskom stole: kockovaná látka s previsnutými okrajmi.
func _p_obrus() -> void:
	var sada := "fabric_pattern_07" if str(kap.get("short", "")).contains("Kováč") else "karo_modre"
	if not Z.ma_sadu(sada):
		return
	for sv in stoly_v:
		if str(sv[2]) != "table":
			continue
		var r: Rect2 = sv[0]
		var vrch: float = sv[1]
		var c := r.get_center()
		var g: Node3D = m.skupina(Vector3(c.x, vrch, c.y))
		var lat: StandardMaterial3D = _latka(0xffffff, sada, 2.6).duplicate()
		lat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var w := r.size.x * 0.86
		var d := r.size.y * 0.84
		var pres := 0.16
		TV.bx(g, Vector3(w, 0.004, d), lat, Vector3(0, 0.002, 0))
		# previsy po stranách so zaobleným ohybom
		for s in [-1.0, 1.0]:
			var a := TV.bx(g, Vector3(w, pres, 0.004), lat, Vector3(0, -pres / 2 + 0.002, s * (d / 2 + 0.002)))
			a.rotation.x = s * 0.05
			var b := TV.bx(g, Vector3(0.004, pres, d), lat, Vector3(s * (w / 2 + 0.002), -pres / 2 + 0.002, 0))
			b.rotation.z = -s * 0.05
		PST._zluc_uzol(g)
		pridane.append(["stol", c])
		return


# --- modely z balíka v skutočnej veľkosti -------------------------------------------------------

static var _obaly := {}


## Obal (AABB) modelu v jeho vlastných súradniciach (vrátane transformácií uzlov vnútri).
static func _obal(n: Node3D) -> AABB:
	var bb := AABB()
	var prvy := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != n:
			if p is Node3D:
				t = (p as Node3D).transform * t
			p = p.get_parent()
		var a: AABB = t * (mi as MeshInstance3D).mesh.get_aabb()
		bb = a if prvy else bb.merge(a)
		prvy = false
	return bb


## Rozmery modelu po otočení a zmenšení (bez vkladania do scény); prázdne, keď model chýba.
func _rozmer(id: String, ry := 0.0, mierka := 1.0) -> AABB:
	if not _obaly.has(id):
		var n: Node3D = Z.model(id)
		if n == null:
			return AABB()
		_obaly[id] = _obal(n)
		n.free()
	return Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * mierka), Vector3.ZERO) * (_obaly[id] as AABB)


## Vloží model do skupiny g: spodkom na p.y, stredom na p.x a p.z (zadok: zadná strana na p.z),
## otočený o ry a zmenšený. Vráti model, alebo null, keď v balíku chýba.
func _model_do(id: String, g: Node3D, p: Vector3, ry := 0.0, mierka := 1.0, zadok := false) -> Node3D:
	var n: Node3D = Z.model(id)
	if n == null:
		return null
	if not _obaly.has(id):
		_obaly[id] = _obal(n)
	g.add_child(n)
	n.rotation.y = ry
	n.scale = Vector3.ONE * mierka
	var bb: AABB = Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * mierka), Vector3.ZERO) * (_obaly[id] as AABB)
	var dz := -bb.position.z if zadok else -(bb.position.z + bb.size.z / 2)
	n.position = p + Vector3(-(bb.position.x + bb.size.x / 2), -bb.position.y, dz)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return n


## Model postavený pri stene (zadnou stranou k stene). Vráti skupinu alebo null.
func _model_pri_stene(id: String, preferencie: Array, roh := false, ry := 0.0, mierka := 1.0, pevne := true, medzera := 0.06) -> Node3D:
	if not Z.existuje("modely/%s.glb" % id):
		return null
	var bb := _rozmer(id, ry, mierka)
	if bb.size == Vector3.ZERO:
		return null
	var g := _pri_stene(bb.size.x + 0.02, bb.size.z + 0.03, bb.size.y, preferencie, roh, medzera)
	if g == null:
		return null
	_model_do(id, g, Vector3(0, 0, 0.012), ry, mierka, true)
	if pevne:
		m.pevny(g)
	return g


## Model zavesený na stene (stred vo výške y_od…y_do). Vráti skupinu alebo null.
func _model_na_stenu(id: String, y_od: float, y_do: float, preferencie: Array, ry := 0.0, mierka := 1.0) -> Node3D:
	if not Z.existuje("modely/%s.glb" % id):
		return null
	var bb := _rozmer(id, ry, mierka)
	var g := _na_stenu(bb.size.x, bb.size.y, y_od, y_do, preferencie)
	if g == null:
		return null
	_model_do(id, g, Vector3(0, -bb.size.y / 2, 0.002), ry, mierka, true)
	return g


# --- predmety z modelov ---------------------------------------------------------------------------

func _p_hojdacie_kreslo() -> void:
	_model_pri_stene("Rockingchair_01", ["front", "right", "left", "back"], true, 0.0, 0.95)


## Starý televízor na maľovanom nočnom stolíku s háčkovanou dečkou.
func _p_televizor() -> void:
	if not Z.existuje("modely/Television_01.glb") or not Z.existuje("modely/painted_wooden_nightstand.glb"):
		return
	var g := _pri_stene(0.62, 0.53, 1.1, ["left", "right", "back", "front"])
	if g == null:
		return
	_model_do("painted_wooden_nightstand", g, Vector3(0, 0, 0.012), 0.0, 1.0, true)
	var dk := TV.cy(g, 0.2, 0.2, 0.003, _latka(0xf3efe2, "fabric_086", 9.0), Vector3(0, 0.622, 0.27), Vector3.ZERO, 24)
	dk.scale = Vector3(1.3, 1, 1)
	_model_do("Television_01", g, Vector3(0, 0.624, 0.03), -0.08, 0.95, true)
	m.pevny(g)


func _p_skrina_modra() -> void:
	_model_pri_stene("painted_wooden_cabinet_02", ["left", "right", "back", "front"], true, 0.0, 0.92)


func _p_oval_foto() -> void:
	_model_na_stenu("hanging_picture_frame_03", 1.55, 1.85, ["right", "left", "back", "front"], 0.0, 0.85)


func _p_propan() -> void:
	_model_pri_stene("propane_tank", ["back", "left", "right", "front"], true, _rng.randf() * TAU, 1.0)


func _p_dzban() -> void:
	if not Z.existuje("modely/jug_01.glb"):
		return
	var naj := _na_stole(0.18)
	if naj.is_empty():
		return
	var g: Node3D = m.skupina(naj[0], _rng.randf() * TAU)
	_model_do("jug_01", g, Vector3.ZERO, 0.0, 0.85)


func _p_kuchynska_skrinka() -> void:
	_model_pri_stene("painted_wooden_cabinet", ["back", "left", "right", "front"], false, 0.0, 0.9)


## Metla a lopatka opreté v kúte.
func _p_metla() -> void:
	if not Z.existuje("modely/wooden_broom.glb"):
		return
	var g := _pri_stene(0.5, 0.34, 1.45, ["front", "left", "right", "back"], true)
	if g == null:
		return
	var n := _model_do("wooden_broom", g, Vector3(0, 0, 0.1), 0.0, 1.0)
	if n:
		n.rotation.x = -0.1
	_model_do("dustpan", g, Vector3(0.12, 0, 0.2), 0.6, 0.9)
	m.pevny(g)


func _p_debna_stara() -> void:
	_model_pri_stene("wooden_crate_01", ["back", "left", "right", "front"], true, 0.0, 1.0)


func _p_kade() -> void:
	_model_pri_stene("wooden_bucket_02", ["left", "right", "back", "front"], true, 0.0, 1.0)


func _p_kos_prutie() -> void:
	_model_pri_stene("wicker_basket_02", ["right", "left", "back", "front"], true, _rng.randf() * TAU, 1.1, false)


func _p_vedro_dreveny() -> void:
	_model_pri_stene("wooden_bucket_01", ["right", "left", "front", "back"], true, _rng.randf() * TAU, 0.85, false)



## Kurník v rohu maštale: hrada (šikmý rebrík s bidlami) pri stene, na nej driemu sliepky,
## kohút stojí na slame pri kŕmidle a napájačke. Správanie (obzeranie, zobanie, kvokanie,
## bučanie kráv za stenou) riadi skripty/hydina.gd.
func _p_kurin() -> void:
	if not Z.existuje("modely/sliepka.glb"):
		return
	var g := _pri_stene(1.55, 1.1, 1.3, ["front", "left", "right", "back"], true)
	if g == null:
		return
	var dr := _drevo(Color(0.66, 0.54, 0.42), 2.0, "weathered_brown_planks" if Z.ma_sadu("weathered_brown_planks") else "oak_veneer_01")
	var tyc := _drevo(Color(0.8, 0.68, 0.54), 1.5, "rough_wood" if Z.ma_sadu("rough_wood") else "oak_veneer_01")
	# šikmé hranoly: päta na zemi, vrch opretý o stenu
	var pata := Vector2(0.8, 0.0)   # (z, y)
	var vrch := Vector2(0.07, 1.22)
	var dl := pata.distance_to(vrch)
	var sklon := -atan2(pata.x - vrch.x, vrch.y - pata.y)
	for sx in [-0.7, 0.7]:
		var st := (pata + vrch) / 2.0
		var r := TV.bx(g, Vector3(0.05, dl, 0.065), dr, Vector3(sx, st.y, st.x))
		r.rotation.x = sklon
	# tri bidlá (okrúhle žrde) zošúchané od pazúrov
	var bidla: Array = []
	for t in [0.3, 0.58, 0.86]:
		var b: Vector2 = pata.lerp(vrch, t)
		var y := b.y + 0.045
		TV.cy(g, 0.022, 0.022, 1.5, tyc, Vector3(0, y, b.x), Vector3(0, 0, PI / 2), 10)
		bidla.append(Vector2(b.x, y + 0.018))
	# kŕmidlo (plechová miska so zrnom) a zvonová napájačka
	var plech := TV.kov(0x9aa1a6, 0.45)
	var krm := Vector3(0.42, 0, 1.0)
	TV.lathe(g, [[0.0, 0.0], [0.15, 0.0], [0.17, 0.058], [0.175, 0.064], [0.168, 0.066], [0.158, 0.014], [0.0, 0.014]], plech, krm, Vector3.ZERO, 24)
	var zrno := TV.mat(0xc99a3a, 0.85)
	var zrno2 := TV.mat(0xa8782a, 0.9)
	TV.lathe(g, [[0.0, 0.05], [0.07, 0.047], [0.13, 0.034], [0.158, 0.016], [0.0, 0.016]], zrno, krm, Vector3.ZERO, 20)
	for i in 40:
		var a := _rng.randf() * TAU
		var rr := sqrt(_rng.randf()) * 0.145
		var hy := 0.05 - (rr / 0.158) * (rr / 0.158) * 0.034
		var k := TV.bx(g, Vector3(0.01, 0.007, 0.012), zrno2 if i % 3 == 0 else zrno, krm + Vector3(cos(a) * rr, hy, sin(a) * rr))
		k.rotation = Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * PI, 0)
	var nap := Vector3(-0.5, 0, 1.0)
	TV.lathe(g, [[0.0, 0.0], [0.16, 0.0], [0.165, 0.045], [0.15, 0.05], [0.12, 0.05], [0.115, 0.07], [0.1, 0.24], [0.07, 0.3], [0.03, 0.33], [0.0, 0.335]], TV.plast(0xd8d4c6, 0.5, 0.2), nap, Vector3.ZERO, 22)
	var voda := TV.mat(0x2d3a36, 0.05)
	TV.cy(g, 0.155, 0.155, 0.004, voda, nap + Vector3(0, 0.04, 0), Vector3.ZERO, 22)
	# rozsypané zrno a pár pierok na slame
	for i in 28:
		var a := _rng.randf() * TAU
		var rr := sqrt(_rng.randf()) * 0.42 + 0.17
		var z := TV.bx(g, Vector3(0.009, 0.006, 0.011), zrno, krm + Vector3(cos(a) * rr, 0.003, sin(a) * rr * 0.7))
		z.rotation.y = _rng.randf() * PI
	for i in 7:
		var pf := TV.bx(g, Vector3(0.016, 0.002, 0.05), TV.mat([0xe9e2d4, 0x8a4b22, 0xb5652a][i % 3], 0.9), Vector3(_rng.randf_range(-0.7, 0.7), 0.002, _rng.randf_range(0.15, 1.1)))
		pf.rotation = Vector3(0, _rng.randf() * PI, _rng.randf_range(-0.2, 0.2))
	_hotovo(g)
	# vtáky až po zlúčení (animované siete sa nezlučujú)
	var hy := Node3D.new()
	hy.name = "Hydina"
	hy.set_script(preload("res://skripty/hydina.gd"))
	g.add_child(hy)
	var miesta := [[2, -0.38], [2, 0.24], [1, -0.04], [0, 0.42]]
	for i in miesta.size():
		var bd: Vector2 = bidla[miesta[i][0]]
		var n := Z.model("sliepka")
		if n == null:
			continue
		hy.add_child(n)
		n.scale = Vector3.ONE * _rng.randf_range(0.03, 0.034)
		n.position = Vector3(miesta[i][1], bd.y, bd.x)
		n.rotation.y = _rng.randf_range(-0.35, 0.35)
		hy.pridaj(n, false)
	var ko := Z.model("kohut")
	if ko:
		hy.add_child(ko)
		ko.scale = Vector3.ONE * 0.042
		ko.position = Vector3(-0.02, 0, 1.0)
		ko.rotation.y = PI / 2 + 0.25
		hy.pridaj(ko, true)
	for mi in hy.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _p_dojacia_stolicka() -> void:
	_model_pri_stene("wooden_stool_01", ["right", "left", "front", "back"], false, _rng.randf() * TAU, 0.85, false)


func _p_gumaky() -> void:
	_model_pri_stene("rubber_boots", ["back", "left", "right", "front"], false, 0.0, 1.0, false)


## Hrdzavý rýľ opretý o stenu.
## Ferov stôl: rozobratý televízor, kanvica a hodiny, k tomu skrutky, ktoré ostali.
func _p_stol_fero() -> void:
	var bb := _rozmer("wooden_table_02")
	if bb.size == Vector3.ZERO:
		return
	var g := _pri_stene(bb.size.x + 0.02, bb.size.z + 0.03, bb.size.y + 0.62, ["left", "front", "right", "back"])
	if g == null:
		return
	_model_do("wooden_table_02", g, Vector3(0, 0, 0.012), 0.0, 1.0, true)
	var v := bb.size.y
	var h := bb.size.z * 0.5 + 0.012
	var l := bb.size.x * 0.5
	_model_do("Television_01", g, Vector3(-l + 0.36, v, h - 0.06), PI - 0.35, 0.86)      # otočený zadkom, bez krytu
	var kryt := _drevo(Color(0.42, 0.24, 0.13), 3.0)
	TV.rb(g, 0.44, 0.02, 0.36, 0.012, kryt, Vector3(-l + 0.3, 0.02, h + 0.36)).rotation.y = 0.3
	_model_do("vintage_electric_kettle", g, Vector3(l - 0.19, v, h - 0.19), 0.7, 0.9)
	_model_do("mantel_clock_01", g, Vector3(0.09, v, h - 0.2), -0.1, 0.8)
	_model_do("klieste", g, Vector3(0.02, v, h + 0.2), 0.5, 1.0)
	_model_do("skrutkovace", g, Vector3(l - 0.17, v, h + 0.16), -0.35, 0.018)
	# ozubené kolieska z hodín, skrutky roztrúsené po doske a drôty, ktoré trčia z televízora
	var mos := TV.kov(0xc9a43a, 0.3)
	var ocel := TV.kov(0xb4bbc1, 0.3)
	for k in 5:
		var q := Vector3(-0.1 + k * 0.047, v + 0.002, h + 0.02 + 0.03 * sin(k * 2.4))
		var rr := 0.012 + 0.005 * (k % 3)
		TV.cy(g, rr, rr, 0.003, mos, q, Vector3.ZERO, 12)
		for z in 9:
			var u := z * TAU / 9
			TV.bx(g, Vector3(0.004, 0.003, 0.004), mos, q + Vector3(cos(u) * (rr + 0.001), 0, sin(u) * (rr + 0.001))).rotation.y = -u
	for k in 17:
		var q := Vector3(_rng.randf_range(-0.16, 0.34), v + 0.0035, h + _rng.randf_range(-0.04, 0.24))
		var s := TV.cy(g, 0.002, 0.002, 0.018, ocel, q, Vector3(PI / 2, _rng.randf() * TAU, 0), 6)
		TV.cy(g, 0.004, 0.004, 0.003, ocel, q + s.basis * Vector3(0, 0.0095, 0), s.rotation, 8)
	for k in 4:
		var x0 := -l + 0.27 + k * 0.055
		_rurka(g, Vector3(x0, v + 0.16, h + 0.14), Vector3(x0 + 0.02, v + 0.07, h + 0.2), 0.002, TV.plast([0xc62828, 0x1d4e9e, 0xe0b52a, 0x2c6e3d][k], 0.5, 0.2), 6)
		_rurka(g, Vector3(x0 + 0.02, v + 0.07, h + 0.2), Vector3(x0 + 0.06, v + 0.003, h + 0.23), 0.002, TV.plast([0xc62828, 0x1d4e9e, 0xe0b52a, 0x2c6e3d][k], 0.5, 0.2), 6)
	# kartónová tabuľka opretá o hodiny
	var t := Node3D.new()
	t.position = Vector3(0.13, v + 0.054, h - 0.05)
	t.rotation = Vector3(-0.3, -0.1, 0.02)
	g.add_child(t)
	TV.bx(t, Vector3(0.25, 0.11, 0.003), TV.mat(0xb39063, 0.95), Vector3.ZERO)
	var np := TV.napis(t, JZ.t("SKORO HOTOVÉ"), 0.24, 0.04, Color(0, 0, 0, 0), Color(0.16, 0.1, 0.08), Vector3(0, 0, 0.0022), 40)
	if np:
		np.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hotovo(g)


func _p_lopata() -> void:
	if not Z.existuje("modely/rusted_spade_01.glb"):
		return
	var g := _pri_stene(0.3, 0.3, 1.2, ["left", "right", "back", "front"])
	if g == null:
		return
	var n := _model_do("rusted_spade_01", g, Vector3(0, 0, 0.12), 0.0, 1.0)
	if n:
		n.rotation.x = -0.14
	m.pevny(g)


func _p_skrina_naradie() -> void:
	_model_pri_stene("metal_tool_chest", ["left", "right", "back", "front"], false, 0.0, 1.0)


func _p_vozik_naradie() -> void:
	_model_pri_stene("tool_cart", ["left", "right", "front", "back"], false, 0.0, 0.85)


func _p_vrtacka_stojan() -> void:
	_model_pri_stene("old_drill_press", ["right", "left", "back", "front"], true, 0.0, 1.0)


func _p_pec_sud() -> void:
	var g := _model_pri_stene("barrel_stove", ["left", "right", "back", "front"], true, 0.0, 1.0)
	if g == null:
		return
	# dymovod do steny
	var kov := TV.kov(0x2a2826, 0.5)
	var hore := Vector3(0, 0.86, 0.3)
	_rurka(g, hore, hore + Vector3(0, 0.5, 0), 0.055, kov, 14)
	_rurka(g, hore + Vector3(0, 0.5, 0), Vector3(0, 1.36, 0.0), 0.055, kov, 14)
	PST._gula(g, 0.056, kov, hore + Vector3(0, 0.5, 0), Vector3.ONE, false, Vector3.ZERO, 12)
	PST._zluc_uzol(g)


func _p_kanister_zeleny() -> void:
	_model_pri_stene("metal_jerrycan_green", ["back", "left", "right", "front"], true, 0.0, 1.0)


## Hrdzavý disk kolesa opretý o stenu.
func _p_disk() -> void:
	if not Z.existuje("modely/rusted_wheel_rim_01.glb"):
		return
	var g := _pri_stene(0.46, 0.22, 0.45, ["right", "left", "back", "front"], true)
	if g == null:
		return
	var n := _model_do("rusted_wheel_rim_01", g, Vector3(0, 0.0, 0.1), 0.0, 1.05)
	if n:
		n.rotation.x = -0.2
		n.position.y += 0.02
	m.pevny(g)


func _p_pila() -> void:
	_model_na_stenu("handsaw_wood", 1.45, 1.65, ["left", "right", "back", "front"], PI / 2, 1.0)


func _p_hadica() -> void:
	_model_na_stenu("garden_hose_wall_mounted_01", 0.9, 1.0, ["back", "left", "right"], 0.0, 1.0)


## Plastové záhradné stoličky (jedna, ak sa zmestí, aj druhá).
func _p_stolicky_zahradne() -> void:
	for i in 2:
		if _model_pri_stene("plastic_monobloc_chair_01", ["back", "left", "right"], false, _rng.randf_range(-0.3, 0.3), 1.0) == null:
			return


# --- čo leží na regáli --------------------------------------------------------------------------

const POLICE := [0.111, 0.538, 0.95, 1.389, 1.8]

## Obsah regála podľa miesta. Okolo vecí, ktoré hráč hľadá, ostáva voľno.
func _p_regal_obsah() -> void:
	for f in kap.get("furn", []):
		if str(f[0]) != "shelf":
			continue
		var x0 := float(f[1])
		var z0 := float(f[2])
		var g: Node3D = m.skupina(Vector3(x0, 0, z0), PI / 2 if str(f[3]) == "L" else -PI / 2)
		g.name = "Obsah_regala"
		var druhy: Array = {
			"Tma u pani Hrušovej": ["deka", "knihy", "zavaranina", "skatula", "zavaranina", "kosik"],
			"Zásuvky u Kováčovcov": ["hrniec", "zavaranina", "misky", "kosik", "zavaranina", "doza"],
			"Zbrojnica pred polnocou": ["hadica", "skatula", "hadica", "kanister", "deka"],
			"Voda v pivnici": ["zavaranina", "kosik", "skatula", "zavaranina", "kanister"],
			"Kompresor v dielni": ["farba", "skrutky", "olej", "skatula", "farba", "skrutky", "kanister"],
		}.get(str(kap.get("short", "")), ["skatula", "zavaranina"])
		var poradie := 0
		for vi in POLICE.size():
			var y: float = POLICE[vi]
			# obsadené miesta na tejto polici (veci na zber, prilby, fľaše)
			var obs := []
			for it in kap.get("items", []) + kap.get("decoys", []):
				if it.has("at") and absf(float(it["at"][0]) - x0) < 0.3 and absf(float(it["at"][1]) - y) < 0.3:
					var dz := float(it["at"][2]) - z0
					obs.append([dz - 0.27, dz + 0.27])
			for q in kap.get("furn", []):
				if str(q[0]) == "helmets" and absf(float(q[2]) - y) < 0.35 and absf(float(q[3]) - z0) < 0.5:
					obs.append([-0.9, 0.9])
				if str(q[0]) == "bottles" and absf(float(q[2]) - y) < 0.3:
					obs.append([-0.9, 0.9])
			var u := -0.72 + _rng.randf_range(0.0, 0.08)
			while u < 0.6:
				var druh: String = druhy[poradie % druhy.size()]
				var sir: float = {"deka": 0.36, "knihy": 0.26, "zavaranina": 0.2, "skatula": 0.32, "kosik": 0.34, "hrniec": 0.28, "misky": 0.24,
					"doza": 0.2, "hadica": 0.34, "kanister": 0.2, "farba": 0.3, "skrutky": 0.3, "olej": 0.17}[druh]
				if u + sir > 0.74:
					break
				var a := u
				var b := u + sir
				var volne := true
				for o in obs:
					# skupina je otočená: lokálna os x smeruje na opačnú stranu podľa steny
					var lo: float = -o[1] if str(f[3]) == "L" else o[0]
					var hi: float = -o[0] if str(f[3]) == "L" else o[1]
					if a < hi and b > lo:
						volne = false
						u = maxf(hi, u + 0.05)
						break
				if not volne:
					continue
				poradie += 1
				if _rng.randf() < 0.86 and (y < 1.7 or druh in ["skatula", "deka", "kosik", "hadica"]):
					_na_policu(druh, g, Vector3((a + b) / 2.0, y, _rng.randf_range(-0.03, 0.03)), sir)
				u = b + _rng.randf_range(0.02, 0.07)
		PST._zluc_uzol(g)


func _na_policu(druh: String, g: Node3D, p: Vector3, sir: float) -> void:
	match druh:
		"zavaranina":
			for k in 4:
				var q := p + Vector3((k % 2 - 0.5) * 0.098, 0, (k / 2 - 0.5) * 0.12)
				var r := 0.042
				var v := _rng.randf_range(0.105, 0.125)
				TV.cy(g, r - 0.003, r - 0.003, v * 0.84, TV.plast([0x3d5a1e, 0xd98a1c, 0x5a0d1a, 0xb8401a, 0xc9952a][_rng.randi() % 5], 0.3, 0.6), q + Vector3(0, v * 0.42 + 0.004, 0), Vector3.ZERO, 16)
				TV.lathe(g, [[0.0, 0.0], [r - 0.005, 0.0], [r, 0.007], [r, v * 0.82], [r * 0.87, v * 0.92], [r * 0.87, v]], _sklo(Color(0.85, 0.95, 0.9, 0.18)), q, Vector3.ZERO, 18)
				TV.cy(g, r * 0.92, r * 0.92, 0.014, TV.kov([0xc9a43a, 0xb32a22][_rng.randi() % 2], 0.32), q + Vector3(0, v + 0.005, 0), Vector3.ZERO, 18)
		"skatula":
			var h := _rng.randf_range(0.14, 0.2)
			var n := Node3D.new()
			n.position = p
			n.rotation.y = _rng.randf_range(-0.12, 0.12)
			g.add_child(n)
			var ka := TV.mat([0xa98458, 0x9c7a50, 0xb39063][_rng.randi() % 3], 0.95)
			TV.rb(n, sir - 0.05, h, 0.28, 0.005, ka, Vector3(0, h / 2, 0))
			TV.bx(n, Vector3(0.045, 0.0015, 0.282), TV.mat(0xc49a5a, 0.35), Vector3(0, h + 0.0005, 0))
			TV.bx(n, Vector3(0.045, 0.05, 0.0015), TV.mat(0xc49a5a, 0.35), Vector3(0, h - 0.025, 0.141))
			TV.bx(n, Vector3(0.09, 0.055, 0.0012), TV.mat(0xeeeae0, 0.85), Vector3(-0.06, h * 0.5, 0.1412))
		"deka":
			for k in 3:
				var c: int = [0x7a3b34, 0x4a5f6e, 0x8a7a55, 0x5c6b4a][_rng.randi() % 4]
				TV.rb(g, sir - 0.04 - k * 0.012, 0.05, 0.3 - k * 0.01, 0.022, _latka(c, "poly_wool_herringbone" if Z.ma_sadu("poly_wool_herringbone") else "fabric_086", 3.0), p + Vector3(_rng.randf_range(-0.006, 0.006), 0.026 + k * 0.05, 0))
		"knihy":
			var y := 0.0
			for k in 5:
				var hr := _rng.randf_range(0.02, 0.04)
				var n := Node3D.new()
				n.position = p + Vector3(0, y + hr / 2, 0)
				n.rotation.y = _rng.randf_range(-0.2, 0.2)
				g.add_child(n)
				TV.rb(n, 0.2, hr, 0.14, 0.003, _nater([0x6b2620, 0x24405a, 0x2f4a34, 0x5a4326, 0x3a2c3f][_rng.randi() % 5], 0.7), Vector3.ZERO)
				TV.bx(n, Vector3(0.194, hr - 0.008, 0.142), TV.mat(0xe6dcc2, 0.95), Vector3(0.002, 0, 0.001))
				y += hr
		"kosik":
			if _model_do("wicker_basket_02", g, p, _rng.randf_range(-0.2, 0.2), 0.62) == null:
				TV.rb(g, sir - 0.06, 0.16, 0.24, 0.04, _prutie(), p + Vector3(0, 0.08, 0))
		"hrniec":
			var c: int = [0x274a7a, 0x8a241c, 0xe8e2d2][_rng.randi() % 3]
			var sm := _smalt(c)
			TV.lathe(g, [[0.0, 0.0], [0.1, 0.0], [0.108, 0.01], [0.11, 0.13], [0.116, 0.134], [0.116, 0.14], [0.0, 0.14]], sm, p, Vector3.ZERO, 30)
			TV.lathe(g, [[0.118, 0.14], [0.112, 0.15], [0.06, 0.168], [0.0, 0.172]], sm, p, Vector3.ZERO, 30)
			TV.cy(g, 0.014, 0.01, 0.02, TV.plast(0x141414, 0.4), p + Vector3(0, 0.182, 0), Vector3.ZERO, 14)
			for s in [-1, 1]:
				TV.rb(g, 0.03, 0.012, 0.07, 0.005, sm, p + Vector3(s * 0.122, 0.11, 0))
		"misky":
			for k in 4:
				TV.lathe(g, [[0.0, 0.006], [0.035, 0.0], [0.045, 0.012], [0.085, 0.05], [0.09, 0.056], [0.083, 0.054], [0.04, 0.018], [0.0, 0.014]], _glazura([0xf1ede0, 0xc9d8dc, 0xf1ede0, 0xe6c98a][k]), p + Vector3(0, k * 0.018, 0), Vector3.ZERO, 30)
		"doza":
			for s in [-1, 1]:
				var q := p + Vector3(s * 0.05, 0, 0)
				TV.cy(g, 0.044, 0.044, 0.14, _glazura(0xe9e4d4 if s < 0 else 0x7f9f8a), q + Vector3(0, 0.07, 0), Vector3.ZERO, 24)
				TV.lathe(g, [[0.047, 0.14], [0.047, 0.155], [0.02, 0.168], [0.0, 0.17]], _glazura(0xb3261e), q, Vector3.ZERO, 24)
		"hadica":
			# zvinutá požiarna hadica so spojkou
			var bl := _latka(0xd9d0bd, "rough_linen" if Z.ma_sadu("rough_linen") else "fabric_086", 6.0)
			for k in 6:
				var tm := TorusMesh.new()
				tm.inner_radius = 0.028 + k * 0.02
				tm.outer_radius = 0.0475 + k * 0.02
				tm.rings = 30
				tm.ring_segments = 8
				TV.mi(g, tm, bl, p + Vector3(0, 0.045, 0)).scale = Vector3(1, 4.2, 1)
			TV.lathe(g, [[0.0, 0.0], [0.03, 0.0], [0.03, 0.03], [0.036, 0.032], [0.036, 0.05], [0.0, 0.052]], TV.kov(0xc3c8cc, 0.25), p + Vector3(0.15, 0.045, 0.05), Vector3(0, 0, -PI / 2), 22)
		"kanister":
			if _model_do("metal_jerrycan_green", g, p, _rng.randf_range(-0.2, 0.2), 0.62) == null:
				TV.rb(g, 0.13, 0.26, 0.24, 0.02, TV.plast(0x3f5a3a, 0.45), p + Vector3(0, 0.13, 0))
		"farba":
			for s in [-1, 1]:
				var q := p + Vector3(s * 0.074, 0, _rng.randf_range(-0.02, 0.02))
				var c: int = [0xc8481c, 0x2f6fa8, 0x4f8a3a, 0xe0b52a, 0xe9e6dc][_rng.randi() % 5]
				TV.cy(g, 0.064, 0.064, 0.13, TV.kov(0xb4b8bb, 0.35), q + Vector3(0, 0.066, 0), Vector3.ZERO, 28)
				TV.cy(g, 0.0648, 0.0648, 0.09, TV.plast(c, 0.4, 0.3), q + Vector3(0, 0.066, 0), Vector3.ZERO, 28)
				TV.lathe(g, [[0.067, 0.128], [0.067, 0.136], [0.056, 0.136], [0.054, 0.131], [0.0, 0.131]], TV.kov(0xc3c8cc, 0.3), q, Vector3.ZERO, 28)
				# stečená farba na boku
				TV.rb(g, 0.012, 0.05, 0.004, 0.004, TV.plast(c, 0.3, 0.5), q + Vector3(0.02, 0.108, 0.0655))
		"skrutky":
			# zásobníky na spojovací materiál
			for r in 2:
				for k in 3:
					var c: int = [0xc8341f, 0xe0b52a, 0x2f6fa8][(k + r) % 3]
					var q := p + Vector3((k - 1) * 0.094, r * 0.082, 0.02 - r * 0.02)
					var mt := TV.plast(c, 0.45, 0.2)
					TV.bx(g, Vector3(0.088, 0.004, 0.15), mt, q + Vector3(0, 0.003, 0))
					TV.bx(g, Vector3(0.088, 0.072, 0.004), mt, q + Vector3(0, 0.038, -0.074))
					TV.bx(g, Vector3(0.088, 0.034, 0.004), mt, q + Vector3(0, 0.019, 0.074))
					for s in [-1, 1]:
						TV.bx(g, Vector3(0.003, 0.05, 0.15), mt, q + Vector3(s * 0.0425, 0.027, 0))
					TV.bx(g, Vector3(0.08, 0.012, 0.14), TV.kov([0xb08a45, 0x9a9ea2, 0x5a5d60][(k * 2 + r) % 3], 0.5), q + Vector3(0, 0.018, 0))
		"olej":
			var q := p
			TV.rb(g, 0.11, 0.2, 0.07, 0.014, TV.plast([0x1f4f8a, 0x8a1c1c, 0x2a2c30][_rng.randi() % 3], 0.35, 0.4), q + Vector3(0, 0.1, 0))
			TV.cy(g, 0.016, 0.016, 0.03, TV.plast(0xe0b52a, 0.4), q + Vector3(-0.03, 0.212, 0), Vector3.ZERO, 14)
			TV.bx(g, Vector3(0.085, 0.09, 0.0012), TV.mat(0xe9e4d4, 0.6), q + Vector3(0, 0.09, 0.0356))
