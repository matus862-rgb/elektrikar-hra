extends RefCounted
## 3D postava elektrikára podľa zvoleného vzhľadu: kamarát v hre s kamarátom
## a otáčajúci sa náhľad pri úprave postavy. Tvarovaná hlava (sánka, brada, líca),
## oči s viečkami, ktoré žmurkajú, tri druhy pracovného odevu, prilba, šiltovka
## alebo zimná čiapka; pri chôdzi hýbe rukami aj nohami, v stoji dýcha a rozhliada sa.

const TV := preload("res://skripty/tvary.gd")
const R := preload("res://skripty/ruky.gd")
const Z := preload("res://skripty/zdroje.gd")
const MHP := preload("res://skripty/mh_postava.gd")

# Poradie farieb a možností sa nemení – uložené postavy a kamaráti so staršou hrou
# používajú indexy. Nové možnosti sa pridávajú len na koniec.
const PLET := [0xf3d3bf, 0xe2b598, 0xc98f6b, 0x9b6646, 0x65412c, 0xf8e3d6, 0xd9a77e]
const VLASY := [0x2a1d16, 0x5b3b22, 0x8c5c33, 0xcfa75c, 0xb4532c, 0x9b9b9b, 0x141414, 0xe6dcc4]
const BUNDY := [0x2e5aa8, 0xe2691f, 0x3e6e3a, 0x4b5058, 0xb02b2b, 0x6b40a3, 0x233350, 0xc79a2e]
const PRILBY := [0xf1d220, 0xf0f0ec, 0xe8711a, 0x2f6fd6, 0xc8372d, 0x3a9a4a, 0x26272b]
const TRICKA := [0xe9e7e2, 0x2d3038, 0x8c2330, 0x3b6290, 0x5d6d3b, 0xd8902f, 0x9aa3ad]
const OCI := [0x5a3a1e, 0x3f74b5, 0x4e8a3e, 0x7d8a96, 0x24170e]
const UCESY := ["Krátke", "Ježko", "Mikádo", "Dlhé", "Vrkoč", "Chvost", "Bez vlasov", "Kučery", "Drdol", "Na stranu"]
const BRADY := ["Bez brady", "Strnisko", "Fúzy", "Brada", "Bradka"]
const ODEVY := ["Montérková bunda", "Laclové nohavice", "Reflexná vesta"]
const POKRYVKY := ["Prilba", "Šiltovka", "Zimná čiapka", "Bez pokrývky"]
const VYSKY := ["Nižšia", "Stredná", "Vyššia"]
const STAVBY := ["Štíhla", "Stredná", "Mohutná"]
const TVARE := ["Oválna", "Okrúhla", "Hranatá"]
const OKULIARE := ["Bez okuliarov", "Okrúhle", "Hranaté", "Ochranné"]
const PEHY := ["Bez pieh", "S pehami"]
const REFLEX_VESTA := 0xcfe83c

## Stred hlavy (lebky) v uzle „Hlava“ a jej polomery.
const HLAVA_STRED := Vector3(0, 0.11, 0)
## Ako sa procedurálna hlava (pokrývky) prekryje s hlavou modelu MakeHuman (kosť „head“):
## posun a mierka po osiach podľa zmeranej lebky (šírka, hĺbka, temeno, výška očí).
const MH_HLAVA_POSUN := [Vector3(0, -0.045, -0.013), Vector3(0, -0.052, -0.010)]
const MH_HLAVA_MIERKA := [Vector3(0.69, 0.81, 0.865), Vector3(0.66, 0.80, 0.81)]


## Výška stredu hlavy postavy hráča (na zaostrenie kamery v úprave postavy).
static func stred_hlavy_hraca(zena: bool, vyska: int) -> float:
	var vy: float = [0.95, 1.0, 1.05][clampi(vyska, 0, 2)]
	if not "--bez_mh" in OS.get_cmdline_user_args() and Z.existuje("modely/hrac/zaklad_m1_0.glb"):
		return (1.557 if zena else 1.645) * vy
	return ((0.912 if zena else 0.95) + 0.7) * vy


## Vzhľad z uloženej postavy; čo chýba (staršia hra), sa doplní podľa pohlavia.
static func vzhlad(hrdina: Dictionary) -> Dictionary:
	var zena: bool = bool(hrdina.get("zena", true))
	var v: Dictionary = {"plet": 1, "ucs": 4 if zena else 0, "fv": 1, "brada": 0, "okuliare": false, "okul": 0, "bunda": 0, "prilba": 0,
		"odev": 0, "tricko": 1, "pokryvka": 0, "vyska": 1, "stavba": 1, "tvar": 0, "oci": 0, "pehy": false, "stary": false}
	var u = hrdina.get("vzhlad", {})
	if u is Dictionary:
		for kl in v:
			if u.has(kl) and (typeof(u[kl]) == typeof(v[kl]) or (v[kl] is int and u[kl] is float)):
				v[kl] = u[kl]
	v["plet"] = clampi(int(v["plet"]), 0, PLET.size() - 1)
	v["ucs"] = clampi(int(v["ucs"]), 0, UCESY.size() - 1)
	v["fv"] = clampi(int(v["fv"]), 0, VLASY.size() - 1)
	v["brada"] = 0 if zena else clampi(int(v["brada"]), 0, BRADY.size() - 1)
	v["bunda"] = clampi(int(v["bunda"]), 0, BUNDY.size() - 1)
	v["prilba"] = clampi(int(v["prilba"]), 0, PRILBY.size() - 1)
	v["okuliare"] = bool(v["okuliare"])
	v["okul"] = clampi(int(v["okul"]), 0, OKULIARE.size() - 2)
	v["odev"] = clampi(int(v["odev"]), 0, ODEVY.size() - 1)
	v["tricko"] = clampi(int(v["tricko"]), 0, TRICKA.size() - 1)
	v["pokryvka"] = clampi(int(v["pokryvka"]), 0, POKRYVKY.size() - 1)
	v["vyska"] = clampi(int(v["vyska"]), 0, VYSKY.size() - 1)
	v["stavba"] = clampi(int(v["stavba"]), 0, STAVBY.size() - 1)
	v["tvar"] = clampi(int(v["tvar"]), 0, TVARE.size() - 1)
	v["oci"] = clampi(int(v["oci"]), 0, OCI.size() - 1)
	v["pehy"] = bool(v["pehy"])
	v["stary"] = bool(v["stary"])
	v["zena"] = zena
	return v


static func nahodny(zena: bool) -> Dictionary:
	var ucs_z := [2, 3, 4, 5, 0, 7, 8, 9]
	var ucs_m := [0, 1, 0, 2, 6, 7, 9]
	return {"plet": randi() % PLET.size(), "ucs": ucs_z[randi() % ucs_z.size()] if zena else ucs_m[randi() % ucs_m.size()],
		"fv": randi() % VLASY.size(), "brada": 0 if zena else randi() % BRADY.size(), "okuliare": randf() < 0.3, "okul": randi() % 3,
		"bunda": randi() % BUNDY.size(), "prilba": randi() % PRILBY.size(), "odev": randi() % ODEVY.size(), "tricko": randi() % TRICKA.size(),
		"pokryvka": [0, 0, 1, 2, 3][randi() % 5], "vyska": randi() % VYSKY.size(), "stavba": randi() % STAVBY.size(),
		"tvar": randi() % TVARE.size(), "oci": randi() % OCI.size(), "pehy": randf() < 0.2}


static func _int(c: Color) -> int:
	return c.to_rgba32() >> 8


static func _caps(r: Node3D, rad: float, vys: float, m: Material, p: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var cm := CapsuleMesh.new()
	cm.radius = rad
	cm.height = max(vys, rad * 2.0)
	cm.radial_segments = 16
	cm.rings = 6
	return TV.mi(r, cm, m, p, rot)


static func _gula(r: Node3D, rad: float, m: Material, p: Vector3, mierka := Vector3.ONE, pologula := false, rot := Vector3.ZERO, seg := 24) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * (1.0 if pologula else 2.0)
	sm.is_hemisphere = pologula
	sm.radial_segments = seg
	sm.rings = maxi(6, seg / 2)
	var mi := TV.mi(r, sm, m, p, rot)
	mi.scale = mierka
	return mi


static func _uzol(r: Node3D, meno: String, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = meno
	n.position = p
	r.add_child(n)
	return n


## Realistická postava z balíka používa zo skladanej iba kĺby (hýbe nimi animácia); jej plochy sa
## hneď zahodia. Vtedy netreba vyrábať vlasy, tvár, brady ani načítavať látky.
static var len_kostra := false


## Látka montérok: obyčajný materiál s reliéfom tkaniny – pri každom svetle vyzerá ako látka.
## Látka odevu: farba z hry, štruktúra (väzba, pletenie, keper) z fotografie látky.
## sada: fabric_086 (bavlna), knitted_fleece (pletený sveter), denim_fabric (keper nohavíc),
## poly_wool_herringbone (vlnené sako, sukňa), caban (hrubé súkno).
static func _latka(c: int, drs := 0.88, sada := "fabric_086") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.hex((c << 8) | 0xff)
	m.roughness = drs
	if len_kostra:
		return m
	if not Z.ma_sadu(sada):
		sada = "fabric_086"
	if Z.ma_sadu(sada):
		m.normal_enabled = true
		m.normal_texture = Z.textura("materialy/%s_nor.jpg" % sada, false)
		m.normal_scale = 0.8 if sada == "fabric_086" else 1.0
		var mierka: float = {"fabric_086": 3.0, "knitted_fleece": 4.0, "denim_fabric": 3.5, "poly_wool_herringbone": 4.0, "caban": 3.0}.get(sada, 3.0)
		m.uv1_scale = Vector3.ONE * mierka
	return m


## Koža: jemný rozptyl svetla pod povrchom – tvár nepôsobí ako plast.
static func _koza(c: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	# farby pleti v ponuke sú svetlé; skutočná koža odráža menej svetla – pod čelovkou
	# by tvár inak zbelela
	m.albedo_color = Color.hex((c << 8) | 0xff).darkened(0.15)
	m.roughness = 0.58
	m.subsurf_scatter_enabled = not preload("res://skripty/miestnost.gd").opengl
	m.subsurf_scatter_strength = 0.18
	m.subsurf_scatter_skin_mode = true
	m.rim_enabled = true
	m.rim = 0.15
	m.rim_tint = 0.55
	return m


static var _tvar_tex := {}
const TVAR_VERZIA := 2


## Farebná mapa tváre na UV hlavy (u = 0,5 je stred tváre, v = 0 temeno): rumenec na lícach,
## červenšia brada a okolie úst, jemné tiene pod očami a v záhyboch viečok, u mužov
## modrastý tieň oholenej brady, u starších vrásky na čele, vejáriky pri očiach, ryhy od nosa
## k ústam a pigmentové škvrny. Násobí farbu pleti, takže platí pre každý odtieň.
## Počíta sa len oblasť tváre a uloží sa do user://, ďalšie spustenie ju len načíta.
static func _tvar_textura(zena: bool, stary: bool) -> ImageTexture:
	if len_kostra:
		return null
	var kl := "%d%d" % [int(zena), int(stary)]
	if _tvar_tex.has(kl):
		return _tvar_tex[kl]
	var cesta := "user://tvar_v%d_%s.png" % [TVAR_VERZIA, kl]
	var img := Image.new()
	if not (FileAccess.file_exists(cesta) and img.load(cesta) == OK and img.get_width() == 512):
		img = _tvar_obraz(zena, stary)
		img.save_png(cesta)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tvar_tex[kl] = t
	return t


static func _tvar_obraz(zena: bool, stary: bool) -> Image:
	var w := 512
	var hh := 256
	var img := Image.create(w, hh, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	var sum := FastNoiseLite.new()
	sum.seed = 3
	sum.frequency = 0.045
	var g := func(u: float, v: float, cu: float, cv: float, su: float, sv: float) -> float:
		return exp(-(pow(u - cu, 2.0) / (2.0 * su * su) + pow(v - cv, 2.0) / (2.0 * sv * sv)))
	for y in range(int(0.27 * hh), int(0.86 * hh)):
		var v := (y + 0.5) / hh
		for x in range(int(0.3 * w), int(0.7 * w)):
			var u := (x + 0.5) / w
			# okraj oblasti prechádza plynulo do čistej pleti
			var okraj := (1.0 - smoothstep(0.15, 0.2, absf(u - 0.5))) * smoothstep(0.27, 0.31, v) * (1.0 - smoothstep(0.8, 0.86, v))
			var c := Vector3.ONE
			var licka := 0.0
			var pod_okom := 0.0
			var viecko := 0.0
			for sg in [-1.0, 1.0]:
				licka += g.call(u, v, 0.5 + sg * 0.1, 0.535, 0.042, 0.048)
				pod_okom += g.call(u, v, 0.5 + sg * 0.058, 0.488, 0.028, 0.011)
				viecko += g.call(u, v, 0.5 + sg * 0.06, 0.428, 0.034, 0.013)
			c = c.lerp(c * Vector3(1.0, 0.78, 0.76), clampf(licka, 0.0, 1.0) * (0.66 if zena else 0.52))
			c = c.lerp(c * Vector3(0.86, 0.82, 0.88), clampf(pod_okom, 0.0, 1.0) * (0.6 if stary else 0.45))
			c = c.lerp(c * Vector3(0.9, 0.82, 0.82), clampf(viecko, 0.0, 1.0) * (0.55 if zena else 0.42))
			c = c.lerp(c * Vector3(1.0, 0.86, 0.84), float(g.call(u, v, 0.5, 0.65, 0.04, 0.028)) * 0.35)
			c = c.lerp(c * Vector3(1.0, 0.88, 0.86), float(g.call(u, v, 0.5, 0.745, 0.032, 0.03)) * 0.3)
			if not zena:
				var b := smoothstep(0.585, 0.64, v) * (1.0 - smoothstep(0.9, 0.97, v)) * (1.0 - smoothstep(0.2, 0.3, absf(u - 0.5)))
				b = maxf(b, float(g.call(u, v, 0.5, 0.61, 0.03, 0.012)))
				c = c.lerp(c * Vector3(0.86, 0.87, 0.93), b * 0.4)
			if stary:
				var vr := 0.0
				# vrásky na čele: tri vlnité vodorovné čiary
				var celo := 1.0 - smoothstep(0.055, 0.095, absf(u - 0.5))
				for k in 3:
					var vv := 0.33 + k * 0.019 + 0.003 * sin(u * 70.0 + k * 1.7)
					vr += exp(-pow((v - vv) / 0.0034, 2.0)) * celo * (0.85 - k * 0.2)
				for sg in [-1.0, 1.0]:
					# vejáriky v kútikoch očí
					for k in 3:
						var du: float = (u - (0.5 + sg * 0.088)) * sg
						var dv: float = v - (0.452 + (k - 1) * 0.012) - du * (k - 1) * 0.45
						vr += exp(-pow(dv / 0.003, 2.0)) * smoothstep(-0.002, 0.004, du) * (1.0 - smoothstep(0.012, 0.024, du)) * 0.75
					# ryhy od krídla nosa ku kútiku úst
					var t := clampf((v - 0.555) / 0.1, 0.0, 1.0)
					var uz: float = 0.5 + sg * (0.03 + 0.017 * t + 0.008 * sin(t * PI))
					vr += exp(-pow((u - uz) / 0.0042, 2.0)) * smoothstep(0.55, 0.57, v) * (1.0 - smoothstep(0.645, 0.67, v))
					# vačky pod očami
					vr += float(g.call(u, v, 0.5 + sg * 0.06, 0.502, 0.026, 0.0055)) * 0.55
				c = c.lerp(c * Vector3(0.78, 0.7, 0.7), clampf(vr, 0.0, 1.0) * 0.55)
				var sk := maxf(0.0, sum.get_noise_2d(x * 2.0 + 100.0, y * 4.0) - 0.42)
				c = c.lerp(c * Vector3(0.88, 0.79, 0.7), clampf(sk * 3.0, 0.0, 1.0) * 0.45)
			# drobná nerovnomernosť pleti
			c *= 1.0 + sum.get_noise_2d(x * 0.5, y) * 0.035
			c.y *= 1.0 - maxf(0.0, sum.get_noise_2d(x * 1.5 + 50.0, y * 3.0)) * 0.05
			c = Vector3.ONE.lerp(c, okraj)
			img.set_pixel(x, y, Color(clampf(c.x, 0, 1), clampf(c.y, 0, 1), clampf(c.z, 0, 1)))
	return img


## Koža tváre: rovnaký materiál ako ostatná koža, navyše s farebnou mapou tváre.
static func _koza_tvar(koza: Material, zena: bool, stary := false) -> StandardMaterial3D:
	var m: StandardMaterial3D = (koza as StandardMaterial3D).duplicate()
	m.albedo_texture = _tvar_textura(zena, stary)
	return m


static var _vlasy_tex: Array = []


## Vlasy: pramene (svetlejšie a tmavšie vlákna s reliéfom) namiesto hladkej plochy.
static func _vlasy_mat(c: int) -> StandardMaterial3D:
	if _vlasy_tex.is_empty():
		var w := 64
		var hh := 128
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var st := PackedFloat32Array()
		for x in w:
			st.append(rng.randf())
		var vl := PackedFloat32Array()
		for x in w:
			vl.append((st[(x - 1 + w) % w] + 2.0 * st[x] + st[(x + 1) % w]) * 0.25 * 0.7 + st[(x * 7 + 3) % w] * 0.3)
		var vys := func(x: int, y: int) -> float:
			var xx := posmod(x, w)
			return vl[xx] + 0.04 * sin(TAU * (y / float(hh) + st[xx]))
		var alb := Image.create(w, hh, false, Image.FORMAT_RGB8)
		var nor := Image.create(w, hh, false, Image.FORMAT_RGB8)
		for y in hh:
			for x in w:
				var h0: float = vys.call(x, y)
				var a := clampf(0.7 + 0.34 * h0, 0.0, 1.0)
				alb.set_pixel(x, y, Color(a, a, a))
				var dx: float = (float(vys.call(x + 1, y)) - float(vys.call(x - 1, y))) * 1.4
				var nn := Vector3(-dx, 0.0, 1.0).normalized()
				nor.set_pixel(x, y, Color(nn.x * 0.5 + 0.5, 0.5, nn.z * 0.5 + 0.5))
		alb.generate_mipmaps()
		nor.generate_mipmaps()
		_vlasy_tex = [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(nor)]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.hex((c << 8) | 0xff).lightened(0.06)
	m.albedo_texture = _vlasy_tex[0]
	m.normal_enabled = true
	m.normal_texture = _vlasy_tex[1]
	m.normal_scale = 0.7
	m.roughness = 0.55
	m.uv1_scale = Vector3(14.0, 1.0, 1.0)
	return m


static var _skalp_tex := {}
static var _skalpy := {}
const SKALP_VERZIA := 1


## Hranica vlasov (v na UV hlavy) podľa vzdialenosti od stredu tváre a = |u − 0,5|:
## čelo, kúty na spánkoch, bokombrady pred uchom, oblúk nad uchom, zátylok.
static func _hranica_vlasov(a: float, zena: bool, ofina := false) -> float:
	var v := _hranica_zaklad(a, zena)
	if ofina:
		# ofina (mikádo): vpredu vlasy siahajú po obočie, k spánkom sa stáčajú hore
		v = lerpf(maxf(v, 0.372 - a * 0.25), v, smoothstep(0.1, 0.17, a))
	return v


static func _hranica_zaklad(a: float, zena: bool) -> float:
	var body: Array = [[0.0, 0.29], [0.07, 0.3], [0.1, 0.335], [0.16, 0.37], [0.2, 0.43], [0.215, 0.5], [0.232, 0.43], [0.27, 0.41], [0.32, 0.5], [0.4, 0.6], [0.5, 0.645]] if not zena else \
		[[0.0, 0.285], [0.07, 0.29], [0.1, 0.31], [0.16, 0.36], [0.2, 0.42], [0.215, 0.46], [0.232, 0.42], [0.27, 0.41], [0.32, 0.5], [0.4, 0.61], [0.5, 0.66]]
	for i in range(1, body.size()):
		if a <= body[i][0]:
			var t := smoothstep(0.0, 1.0, (a - float(body[i - 1][0])) / (float(body[i][0]) - float(body[i - 1][0])))
			return lerpf(body[i - 1][1], body[i][1], t)
	return body[-1][1]


## Textúra vlasov priliehajúcich na lebku (UV hlavy): pramene od temena dole a hranica vlasov
## s nepravidelným okrajom (priehľadnosť – orez). Pri prvom spustení sa vyrobí a uloží do user://.
static func _skalp_textura(zena: bool, ofina := false) -> Array:
	var kl := "%d%d" % [int(zena), int(ofina)]
	if _skalp_tex.has(kl):
		return _skalp_tex[kl]
	var w := 512
	var hh := 256
	var c_alb := "user://skalp_v%d_%s.png" % [SKALP_VERZIA, kl]
	var c_nor := "user://skalp_v%d_%s_n.png" % [SKALP_VERZIA, kl]
	var alb := Image.new()
	var nor := Image.new()
	if not (FileAccess.file_exists(c_alb) and FileAccess.file_exists(c_nor) and alb.load(c_alb) == OK and nor.load(c_nor) == OK and alb.get_width() == w):
		var rng := RandomNumberGenerator.new()
		rng.seed = 21
		var sum := FastNoiseLite.new()
		sum.seed = 9
		sum.frequency = 0.05
		# vlákna: hodnota pre každý stĺpec (pramene idú po poludníkoch od temena)
		var st := PackedFloat32Array()
		for x in w:
			st.append(rng.randf())
		var vl := PackedFloat32Array()
		for x in w:
			vl.append((st[posmod(x - 1, w)] + 2.0 * st[x] + st[posmod(x + 1, w)]) * 0.25 * 0.65 + st[posmod(x * 13 + 5, w)] * 0.35)
		var hran := PackedFloat32Array()
		for x in w:
			var u := (x + 0.5) / w
			hran.append(_hranica_vlasov(absf(u - 0.5), zena, ofina) + 0.007 * sum.get_noise_1d(x * 3.0) + 0.0035 * sum.get_noise_1d(x * 17.0 + 300.0))
		alb = Image.create(w, hh, false, Image.FORMAT_RGBA8)
		nor = Image.create(w, hh, false, Image.FORMAT_RGB8)
		for y in hh:
			var v := (y + 0.5) / hh
			for x in w:
				# pri okraji redšie vlasy – zúbkovaný okraj, nie rovná čiara
				var a := clampf((hran[x] - v) / 0.014 + 0.5 + (rng.randf() - 0.5) * 0.9, 0.0, 1.0)
				var jas := clampf(0.68 + 0.4 * vl[x] + 0.05 * sum.get_noise_2d(x * 0.7, y * 2.0), 0.0, 1.0)
				alb.set_pixel(x, y, Color(jas, jas, jas, a))
				var dx := (vl[posmod(x + 1, w)] - vl[posmod(x - 1, w)]) * 1.3
				var nn := Vector3(-dx, 0.0, 1.0).normalized()
				nor.set_pixel(x, y, Color(nn.x * 0.5 + 0.5, 0.5, nn.z * 0.5 + 0.5))
		alb.save_png(c_alb)
		nor.save_png(c_nor)
	alb.generate_mipmaps()
	nor.generate_mipmaps()
	var t := [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(nor)]
	_skalp_tex[kl] = t
	return t


## Vlasy tesne na lebke: kopíruje tvar hlavy, na temene sú hrubšie, k okrajom sa stenčujú.
static func _skalp(h: Node3D, tvar: int, zena: bool, hrubka: float, c: int, ofina := false) -> MeshInstance3D:
	if len_kostra:
		return null
	var kl := "%d|%s|%.3f|%s" % [tvar, zena, hrubka, ofina]
	var mesh: ArrayMesh = _skalpy.get(kl)
	if mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var kruhy := 30
		var dielov := 40
		var riadkov := 22   # po v ≈ 0,73 – nižšie vlasy nie sú
		for i in riadkov + 1:
			var phi := PI * i / kruhy
			var v := float(i) / kruhy
			for j in dielov + 1:
				var th := TAU * j / dielov
				var u := float(j) / dielov
				var d := Vector3(sin(phi) * sin(th), cos(phi), sin(phi) * cos(th))
				var t := hrubka * (0.4 + 0.6 * smoothstep(-0.3, 0.85, d.y))
				# k okraju sa vlasy stenčujú (ofina si hrúbku drží – je to zastrihnutý prameň)
				t *= (0.75 if ofina and absf(u - 0.5) < 0.12 else 0.3) + (0.25 if ofina and absf(u - 0.5) < 0.12 else 0.7) * smoothstep(0.0, 0.07, _hranica_vlasov(absf(u - 0.5), zena, ofina) - v)
				st.set_uv(Vector2(u, v))
				st.add_vertex(bod_hlavy(d, tvar, zena) + d * (0.0015 + t))
		for i in riadkov:
			for j in dielov:
				var a := i * (dielov + 1) + j
				var b := a + dielov + 1
				for x in [a, a + 1, b, a + 1, b + 1, b]:
					st.add_index(x)
		st.generate_normals()
		st.generate_tangents()
		mesh = preload("res://skripty/polia.gd").hotovo(st, true)
		_skalpy[kl] = mesh
	var tx := _skalp_textura(zena, ofina)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.hex((c << 8) | 0xff).lightened(0.06)
	m.albedo_texture = tx[0]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.normal_enabled = true
	m.normal_texture = tx[1]
	m.normal_scale = 0.8
	m.roughness = 0.55
	var mi := TV.mi(h, mesh, m, HLAVA_STRED)
	mi.name = "Skalp"
	return mi


## Kde rastie brada (UV hlavy, a = |u − 0,5|): kladné vnútri, záporné vonku (v jednotkách v).
## fuzy – nad hornou perou, bradka – fúzy a briadka na brade, brada – celá s otvorom pre pery.
static func _maska_brady(a: float, v: float, druh: String) -> float:
	var fuzy := minf(minf(v - (0.611 + a * 0.12), (0.637 + a * a * 9.0) - v), 0.055 - a)
	match druh:
		"fuzy":
			return fuzy
		"bradka":
			return maxf(fuzy, minf(minf(v - 0.674, 0.795 - v), 0.038 - a * (1.0 + (v - 0.674) * 4.0)))
	var hore := 0.6
	if a > 0.05:
		hore = lerpf(0.6, 0.5, smoothstep(0.05, 0.21, a))
	var m := minf(minf(v - hore, (0.905 - a * 0.7) - v), 0.235 - a)
	var r := sqrt(pow(a / 0.031, 2.0) + pow((v - 0.654) / 0.0135, 2.0))
	return minf(m, (r - 1.0) * 0.0135)


static var _brady_tex := {}


static func _brada_textura(druh: String) -> Array:
	if _brady_tex.has(druh):
		return _brady_tex[druh]
	var w := 512
	var hh := 256
	var c_alb := "user://brada_v%d_%s.png" % [SKALP_VERZIA, druh]
	var c_nor := "user://brada_v%d_%s_n.png" % [SKALP_VERZIA, druh]
	var alb := Image.new()
	var nor := Image.new()
	if not (FileAccess.file_exists(c_alb) and FileAccess.file_exists(c_nor) and alb.load(c_alb) == OK and nor.load(c_nor) == OK and alb.get_width() == w):
		var rng := RandomNumberGenerator.new()
		rng.seed = 33
		var sum := FastNoiseLite.new()
		sum.seed = 4
		sum.frequency = 0.06
		var vl := PackedFloat32Array()
		for x in w:
			vl.append(rng.randf())
		alb = Image.create(w, hh, false, Image.FORMAT_RGBA8)
		nor = Image.create(w, hh, false, Image.FORMAT_RGB8)
		for y in hh:
			var v := (y + 0.5) / hh
			for x in w:
				var u := (x + 0.5) / w
				var a := absf(u - 0.5)
				var m := -1.0
				if v > 0.45 and a < 0.26:
					m = _maska_brady(a, v, druh) + 0.004 * sum.get_noise_2d(x * 2.0, y * 2.0)
				var al := clampf(m / 0.012 + 0.5 + (rng.randf() - 0.5) * 0.9, 0.0, 1.0)
				var st := (vl[posmod(x - 1, w)] + 2.0 * vl[x] + vl[posmod(x + 1, w)]) * 0.25
				var jas := clampf(0.66 + 0.42 * st + 0.06 * sum.get_noise_2d(x * 1.5, y * 3.0), 0.0, 1.0)
				alb.set_pixel(x, y, Color(jas, jas, jas, al))
				var dx := (vl[posmod(x + 1, w)] - vl[posmod(x - 1, w)]) * 0.6
				var nn := Vector3(-dx, 0.0, 1.0).normalized()
				nor.set_pixel(x, y, Color(nn.x * 0.5 + 0.5, 0.5, nn.z * 0.5 + 0.5))
		alb.save_png(c_alb)
		nor.save_png(c_nor)
	alb.generate_mipmaps()
	nor.generate_mipmaps()
	var t := [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(nor)]
	_brady_tex[druh] = t
	return t


## Brada a fúzy ako porast tesne na tvári (kopíruje sánku a bradu), na brade najhustejšia.
static func _brada(h: Node3D, tvar: int, zena: bool, druh: String, hrubka: float, c: int) -> MeshInstance3D:
	if len_kostra:
		return null
	var kl := "brada|%d|%s|%s|%.3f" % [tvar, zena, druh, hrubka]
	var mesh: ArrayMesh = _skalpy.get(kl)
	if mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var kruhy := 60
		var dielov := 80
		var od := 28   # v ≈ 0,47
		var po := 58   # v ≈ 0,97
		for i in range(od, po + 1):
			var phi := PI * i / kruhy
			var v := float(i) / kruhy
			for j in dielov + 1:
				var th := TAU * j / dielov
				var u := float(j) / dielov
				var d := Vector3(sin(phi) * sin(th), cos(phi), sin(phi) * cos(th))
				var m := _maska_brady(absf(u - 0.5), v, druh)
				var t := hrubka * (0.45 + 0.55 * smoothstep(0.62, 0.8, v)) * (0.35 + 0.65 * smoothstep(0.0, 0.03, m))
				st.set_uv(Vector2(u, v))
				st.add_vertex(bod_hlavy(d, tvar, zena) + d * (0.0012 + maxf(t, 0.0)))
		var n := po - od
		for i in n:
			for j in dielov:
				var a := i * (dielov + 1) + j
				var b := a + dielov + 1
				for x in [a, a + 1, b, a + 1, b + 1, b]:
					st.add_index(x)
		st.generate_normals()
		st.generate_tangents()
		mesh = preload("res://skripty/polia.gd").hotovo(st, true)
		_skalpy[kl] = mesh
	var tx := _brada_textura(druh)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.hex((c << 8) | 0xff).lightened(0.04)
	m.albedo_texture = tx[0]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.normal_enabled = true
	m.normal_texture = tx[1]
	m.normal_scale = 0.8
	m.roughness = 0.7
	var mi := TV.mi(h, mesh, m, HLAVA_STRED)
	mi.name = "Brada"
	return mi


## Profil trupu (polomer, výška) – v páse užší, v hrudi širší, k ramenám a golieru zaoblený.
static func _profil_trupu(zena: bool, k := 1.0) -> Array:
	var p: Array
	if zena:
		p = [[0.0, 0.0], [0.135, 0.0], [0.128, 0.08], [0.138, 0.2], [0.155, 0.3], [0.16, 0.36], [0.16, 0.4], [0.15, 0.43], [0.125, 0.452], [0.09, 0.468], [0.062, 0.48], [0.0, 0.48]]
	else:
		p = [[0.0, 0.0], [0.148, 0.0], [0.152, 0.08], [0.165, 0.2], [0.178, 0.31], [0.182, 0.37], [0.18, 0.41], [0.168, 0.438], [0.138, 0.458], [0.1, 0.474], [0.066, 0.485], [0.0, 0.485]]
	if k != 1.0:
		var q: Array = []
		for b in p:
			q.append([float(b[0]) * k, b[1]])
		return q
	return p


static func _polomer(pr: Array, y: float) -> float:
	for i in range(1, pr.size()):
		if y <= pr[i][1]:
			var t: float = (y - pr[i - 1][1]) / max(pr[i][1] - pr[i - 1][1], 0.0001)
			return lerp(float(pr[i - 1][0]), float(pr[i][0]), t)
	return 0.0


## Časť sústruženého tvaru len v uhloch [od, do] (0 = +X, −PI/2 = vpred −Z): náprsenka,
## vesta. Profil [polomer, výška] zdola nahor.
static func _obluk(r: Node3D, body: Array, od: float, do_: float, m: Material, mierka: Vector3, seg := 18) -> MeshInstance3D:
	var k := "obluk|%s|%.3f|%.3f|%d" % [str(body), od, do_, seg]
	var mesh: ArrayMesh = TV._geo.get(k)
	if mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(1, body.size()):
			var p0: Array = body[i - 1]
			var p1: Array = body[i]
			for s in seg:
				var u0 := lerpf(od, do_, float(s) / seg)
				var u1 := lerpf(od, do_, float(s + 1) / seg)
				var a := Vector3(cos(u0) * p0[0], p0[1], sin(u0) * p0[0])
				var b := Vector3(cos(u1) * p0[0], p0[1], sin(u1) * p0[0])
				var c := Vector3(cos(u0) * p1[0], p1[1], sin(u0) * p1[0])
				var d := Vector3(cos(u1) * p1[0], p1[1], sin(u1) * p1[0])
				for v in [a, b, c, b, d, c]:
					st.set_uv(Vector2(atan2(v.z, v.x) / TAU * 3.0, v.y * 4))
					st.add_vertex(v)
		st.generate_normals()
		st.generate_tangents()
		mesh = preload("res://skripty/polia.gd").hotovo(st, true)
		TV._geo[k] = mesh
	var mi := TV.mi(r, mesh, m, Vector3.ZERO)
	mi.scale = mierka
	return mi


# --- hlava ---------------------------------------------------------------------------

static var _hlavy := {}


## Bod na povrchu hlavy v smere d (jednotkový vektor od stredu lebky, tvár hľadí −Z).
static func bod_hlavy(d: Vector3, tvar: int, zena: bool) -> Vector3:
	var rx := 0.1
	var ry := 0.107 if zena else 0.11
	var rz := 0.106
	var zuz: float = [0.16, 0.08, 0.05][tvar] + (0.03 if zena else 0.0)   # zúženie k brade
	var licka: float = [0.0, 0.01, 0.003][tvar]                           # plnšie líca
	var p := Vector3(d.x * rx, d.y * ry, d.z * rz)
	var dole := clampf(-d.y, 0.0, 1.0)
	var vpredu := clampf(-d.z, 0.0, 1.0)
	var vzadu := clampf(d.z, 0.0, 1.0)
	# sánka: dolná časť tváre je užšia (hranatá tvár drží šírku dlhšie)
	var od := 0.3 if tvar == 2 else 0.05
	p.x *= 1.0 - zuz * smoothstep(od, 0.95, dole) * (0.55 + 0.45 * vpredu)
	# brada vystupuje dopredu, záhlavie dozadu
	p.z -= 0.012 * vpredu * smoothstep(0.45, 0.92, dole)
	p.y -= 0.006 * vpredu * smoothstep(0.55, 0.95, dole)
	p.z += 0.01 * vzadu * smoothstep(-0.3, 0.45, d.y)
	# tvár je plochšia než zátylok
	p.z *= 1.0 - 0.07 * vpredu * (1.0 - 0.6 * dole)
	for s in [-1.0, 1.0]:
		# lícne kosti a líca
		p += d * (0.0035 + licka) * _hrb(d, Vector3(s * 0.62, -0.08, -0.78), 0.26)
		# jamky očí pod obočím
		p -= d * 0.0065 * _hrb(d, Vector3(s * 0.35, 0.17, -0.92), 0.13)
	# obočnicové oblúky a čelo
	p += d * 0.003 * _hrb(d, Vector3(0, 0.42, -0.9), 0.3)
	# sploštené spánky
	p -= d * 0.004 * (_hrb(d, Vector3(1, 0.35, -0.2), 0.3) + _hrb(d, Vector3(-1, 0.35, -0.2), 0.3))
	return p


static func _hrb(d: Vector3, c: Vector3, sirka: float) -> float:
	return exp(-d.distance_squared_to(c.normalized()) / (2.0 * sirka * sirka))


## Hlava ako jedna hladká sieť (lebka, sánka, brada, líca, jamky očí).
static func _hlava_siet(tvar: int, zena: bool) -> ArrayMesh:
	var kl := "%d|%s" % [tvar, zena]
	if _hlavy.has(kl):
		return _hlavy[kl]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var kruhy := 30
	var dielov := 40
	for i in kruhy + 1:
		var phi := PI * i / kruhy
		for j in dielov + 1:
			var th := TAU * j / dielov
			var d := Vector3(sin(phi) * sin(th), cos(phi), sin(phi) * cos(th))
			st.set_uv(Vector2(float(j) / dielov, float(i) / kruhy))
			st.add_vertex(bod_hlavy(d, tvar, zena))
	for i in kruhy:
		for j in dielov:
			var a := i * (dielov + 1) + j
			var b := a + dielov + 1
			for x in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(x)
	st.generate_normals()
	var m := preload("res://skripty/polia.gd").hotovo(st, true)
	_hlavy[kl] = m
	return m


## Postaví celú postavu (nohy na zemi, tvár smerom -Z).
static func postav(v: Dictionary) -> Node3D:
	var zena: bool = bool(v.get("zena", true))
	var odev := clampi(int(v.get("odev", 0)), 0, ODEVY.size() - 1)
	var sk: float = [0.91, 1.0, 1.11][clampi(int(v.get("stavba", 1)), 0, 2)]   # stavba tela
	var kk := lerpf(1.0, sk, 0.7)                                                # hrúbka končatín
	var vy := 0.96 if zena else 1.0
	var ram := (0.172 if zena else 0.198) * lerpf(1.0, sk, 0.75)
	var hlbka := 0.64 * lerpf(1.0, sk, 0.4)
	var fb: int = BUNDY[clampi(int(v["bunda"]), 0, BUNDY.size() - 1)]
	var ft: int = TRICKA[clampi(int(v.get("tricko", 1)), 0, TRICKA.size() - 1)]
	var bunda := _latka(fb)
	var tricko := _latka(ft, 0.93)
	var horny: StandardMaterial3D = bunda if odev == 0 else tricko         # trup a rukávy
	var nohavice := _latka(_int(Color.hex((fb << 8) | 0xff).darkened(0.4)), 0.88, "denim_fabric") if odev == 0 else _latka(fb, 0.88, "denim_fabric")
	var reflex := StandardMaterial3D.new()   # strieborná reflexná páska (bez žiary – tá by ju rozmazala)
	reflex.albedo_color = Color.hex(0xdfe2e4ff)
	reflex.roughness = 0.38
	var rukavica := _latka(0x2a2b2e, 0.8)
	var topanka := TV.mat(0x1d1b1a, 0.55)
	var podrazka := TV.mat(0x3a3330, 0.8)
	var koza := _koza(PLET[clampi(int(v["plet"]), 0, PLET.size() - 1)])
	var vlasy := _vlasy_mat(VLASY[clampi(int(v["fv"]), 0, VLASY.size() - 1)])
	var tmava := TV.mat(0x1a1a1c, 0.5)
	var opasok := TV.mat(0x26211d, 0.6)
	var koza_puzdro := TV.mat(0x6b4426, 0.7)
	var chranic := TV.mat(0x2b2d31, 0.7)

	var g := Node3D.new()
	g.name = "Postava"
	var telo := _uzol(g, "Telo", Vector3.ZERO)
	telo.scale = Vector3.ONE * [0.95, 1.0, 1.05][clampi(int(v.get("vyska", 1)), 0, 2)]
	var panva := _uzol(telo, "Panva", Vector3(0, 0.95 * vy, 0))
	panva.set_meta("y0", panva.position.y)
	# boky, opasok a puzdro s náradím
	var sb := (0.148 if zena else 0.142) * lerpf(1.0, sk, 0.8)
	TV.lathe(panva, [[0.0, -0.13], [sb * 0.82, -0.13], [sb, -0.06], [sb, 0.03], [sb * 0.97, 0.09], [0.0, 0.09]], nohavice, Vector3.ZERO).scale = Vector3(1, 1, 0.72)
	TV.cy(panva, sb + 0.004, sb + 0.004, 0.045, opasok, Vector3(0, 0.065, 0)).scale = Vector3(1, 1, 0.74)
	TV.bx(panva, Vector3(0.045, 0.034, 0.01), TV.kov(0xbfc3c7, 0.3), Vector3(0, 0.065, -sb * 0.74 - 0.006))
	TV.rb(panva, 0.07, 0.12, 0.09, 0.02, koza_puzdro, Vector3(sb + 0.02, -0.0, 0.01))
	TV.cy(panva, 0.01, 0.01, 0.07, TV.plast(0xf1d220, 0.4), Vector3(sb + 0.01, 0.08, 0.0))
	TV.cy(panva, 0.008, 0.008, 0.06, TV.plast(0xc8372d, 0.4), Vector3(sb + 0.035, 0.075, 0.02))
	# nohy: stehno, koleno, lýtko, pracovná topánka (pri montérkach chrániče kolien a reflexné pásy)
	for s in [-1, 1]:
		var noha := _uzol(panva, "NohaL" if s < 0 else "NohaP", Vector3(s * 0.082 * lerpf(1.0, sk, 0.6), -0.08, 0))
		_caps(noha, 0.066 * kk, 0.46, nohavice, Vector3(0, -0.2, 0))
		if odev != 2:
			TV.rb(noha, 0.1 * kk, 0.06, 0.03, 0.012, nohavice, Vector3(0, -0.15, -0.058 * kk)).rotation.x = 0.05   # vrecko na stehne
		var kol := _uzol(noha, "Koleno", Vector3(0, -0.42 * vy, 0))
		_caps(kol, 0.056 * kk, 0.44, nohavice, Vector3(0, -0.2, 0))
		if odev != 2:
			TV.rb(kol, 0.092 * kk, 0.1, 0.035, 0.014, chranic, Vector3(0, -0.01, -0.05 * kk))
			TV.cy(kol, 0.059 * kk, 0.059 * kk, 0.035, reflex, Vector3(0, -0.24, 0))
		# topánka: špička s podrážkou, zvršok okolo členku, šnúrky
		TV.rb(kol, 0.1, 0.1, 0.25, 0.035, topanka, Vector3(0, -0.42 * vy + 0.04, -0.035))
		TV.cy(kol, 0.058, 0.062, 0.09, topanka, Vector3(0, -0.42 * vy + 0.1, 0.0))
		TV.bx(kol, Vector3(0.102, 0.022, 0.255), podrazka, Vector3(0, -0.42 * vy - 0.005, -0.035))
		for j in 3:
			TV.bx(kol, Vector3(0.05, 0.004, 0.006), TV.mat(0x8a7a62, 0.8), Vector3(0, -0.42 * vy + 0.075 + j * 0.016, -0.091 + j * 0.012))
	# trup podľa odevu
	var trup := _uzol(panva, "Trup", Vector3(0, 0.07, 0))
	var pr := _profil_trupu(zena, lerpf(1.0, sk, 0.85))
	TV.lathe(trup, pr, horny, Vector3.ZERO).scale = Vector3(1, 1, hlbka)
	var predok := func(y: float) -> float: return -_polomer(pr, y) * hlbka
	match odev:
		0:
			# montérková bunda: reflexné pásy, zips, náprsné vrecko, nášivka
			for yy in [0.12, 0.25]:
				var rr := _polomer(pr, yy) + 0.003
				TV.cy(trup, rr, rr, 0.03, reflex, Vector3(0, yy, 0), Vector3.ZERO, 28).scale = Vector3(1, 1, hlbka + 0.008)
			TV.bx(trup, Vector3(0.011, 0.4, 0.008), tmava, Vector3(0, 0.25, predok.call(0.3) - 0.002))
			TV.bx(trup, Vector3(0.075, 0.07, 0.01), bunda, Vector3(-0.075, 0.34, predok.call(0.34) - 0.003))
			TV.bx(trup, Vector3(0.045, 0.045, 0.006), TV.plast(0xf1d220, 0.4), Vector3(0.075, 0.35, predok.call(0.35) - 0.002))
		1:
			# laclové nohavice: náprsenka s vreckom, traky cez plecia, pracky
			var lac: Array = []
			for b in pr:
				if float(b[1]) <= 0.36 and float(b[0]) > 0.01:
					lac.append([float(b[0]) + 0.006, b[1]])
			lac.append([_polomer(pr, 0.36) + 0.006, 0.36])
			_obluk(trup, lac, -PI / 2 - 0.62, -PI / 2 + 0.62, nohavice, Vector3(1, 1, hlbka + 0.01))
			_obluk(trup, [[_polomer(pr, 0.0) + 0.008, 0.0], [_polomer(pr, 0.1) + 0.008, 0.1]], 0.0, TAU, nohavice, Vector3(1, 1, hlbka + 0.012), 28)
			TV.rb(trup, 0.1, 0.075, 0.012, 0.01, nohavice, Vector3(0, 0.25, predok.call(0.25) - 0.01))
			TV.bx(trup, Vector3(0.07, 0.004, 0.004), TV.mat(0xd9c27a, 0.6), Vector3(0, 0.288, predok.call(0.29) - 0.016))
			for s in [-1, 1]:
				var x0: float = s * 0.085
				var spred: float = predok.call(0.36)
				var strap := TV.bx(trup, Vector3(0.034, 0.13, 0.008), nohavice, Vector3(x0 * 1.05, 0.415, spred * 0.62 - 0.012))
				strap.rotation.x = -0.75
				TV.bx(trup, Vector3(0.034, 0.24, 0.008), nohavice, Vector3(x0 * 0.7, 0.33, _polomer(pr, 0.3) * hlbka + 0.008)).rotation.z = s * 0.28
				TV.bx(trup, Vector3(0.03, 0.022, 0.01), TV.kov(0xd4d7da, 0.3), Vector3(x0 * 1.04, 0.36, spred - 0.014))
		2:
			# reflexná vesta cez mikinu: rozopnutá vpredu, dva strieborné pásy, kapucňa na chrbte
			var vesta: Array = [[_polomer(pr, 0.03) + 0.007, 0.03]]
			for b in pr:
				if float(b[1]) > 0.03 and float(b[1]) < 0.43:
					vesta.append([float(b[0]) + 0.007, b[1]])
			vesta.append([_polomer(pr, 0.43) + 0.007, 0.43])
			var vm := _latka(REFLEX_VESTA, 0.7)
			vm.emission_enabled = true          # fluorescenčná farba – svieti aj v šere
			vm.emission = Color.hex((REFLEX_VESTA << 8) | 0xff) * 0.12
			_obluk(trup, vesta, -PI / 2 + 0.1, 3.0 * PI / 2 - 0.1, vm, Vector3(1, 1, hlbka + 0.012), 30)
			for yy in [0.13, 0.26]:
				var rr := _polomer(pr, yy) + 0.009
				_obluk(trup, [[rr, yy - 0.016], [rr, yy + 0.016]], -PI / 2 + 0.1, 3.0 * PI / 2 - 0.1, reflex, Vector3(1, 1, hlbka + 0.013), 30)
			TV.bx(trup, Vector3(0.008, 0.36, 0.006), tmava, Vector3(0, 0.22, predok.call(0.3) - 0.001))
			_gula(trup, 0.085, tricko, Vector3(0, 0.43, _polomer(pr, 0.43) * hlbka + 0.01), Vector3(1.15, 0.55, 0.55))
	# golier a krk
	TV.cy(trup, 0.064, 0.056, 0.05, horny, Vector3(0, 0.475, 0)).scale = Vector3(1, 1, 0.9)
	TV.cy(trup, 0.049, 0.052, 0.08, koza, Vector3(0, 0.5, 0))
	# hlava (oči asi 1,65 m nad zemou – ako kamera hráča)
	var hlava := _uzol(trup, "Hlava", Vector3(0, 0.52, 0))
	_hlava(hlava, v, koza, vlasy, tmava, zena)
	_plecia(trup, ram, kk, horny, zena)
	# ruky: rameno, nadlaktie, lakeť, predlaktie, manžeta, rukavica
	for s in [-1, 1]:
		var ruka := _uzol(trup, "RukaL" if s < 0 else "RukaP", Vector3(s * ram, 0.42, 0))
		ruka.rotation.z = s * 0.06
		_gula(ruka, 0.052 * kk, horny, Vector3(-s * 0.006, -0.006, 0), Vector3(1.0, 0.92, 0.86))
		_caps(ruka, 0.047 * kk, 0.31, horny, Vector3(0, -0.15, 0))
		if odev == 0:
			TV.cy(ruka, 0.05 * kk, 0.05 * kk, 0.03, reflex, Vector3(0, -0.19, 0))
		var laket := _uzol(ruka, "Laket", Vector3(0, -0.29, 0))
		laket.rotation.x = 0.12
		_caps(laket, 0.042 * kk, 0.27, horny, Vector3(0, -0.12, 0))
		TV.cy(laket, 0.04 * kk, 0.043 * kk, 0.045, tmava if odev == 0 else _latka(_int(Color.hex((ft << 8) | 0xff).darkened(0.18)), 0.95), Vector3(0, -0.245, 0))
		# rukavica: dlaň, článkované prsty a palec
		_dlan(laket, s, rukavica, true)
		if s > 0:
			_uzol(laket, "Ruka", Vector3(0, -0.33, -0.03))
	_zluc_uzol(g)
	return g


## Plecia (trapézový sval): sploštený valček od krku šikmo k ramennému kĺbu na oboch
## stranách, takže línia ramien klesá od krku ako u človeka a guľa ramena nevytŕča.
static func _plecia(trup: Node3D, ram: float, kk: float, m: Material, zena: bool) -> void:
	var r := (0.038 if zena else 0.044) * kk
	for s in [-1.0, 1.0]:
		var mi := _kost(trup, r, Vector3(s * 0.058, 0.455, 0.004), Vector3(s * (ram - 0.014), 0.424 if zena else 0.428, 0.0), m)
		mi.scale = Vector3(1, 1, 0.78)


## Valček s guľatými koncami medzi bodmi a a b (článok prsta, palec).
static func _kost(r: Node3D, rad: float, a: Vector3, b: Vector3, m: Material) -> MeshInstance3D:
	var cm := CapsuleMesh.new()
	cm.radius = rad
	cm.height = a.distance_to(b) + 2.0 * rad
	cm.radial_segments = 10
	cm.rings = 4
	var mi := TV.mi(r, cm, m, (a + b) * 0.5)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(x, y, x.cross(y).normalized())
	return mi


## Ruka na konci predlaktia (kĺb Laket): dlaň hľadí k telu, palec dopredu, prsty sú
## v dvoch článkoch mierne pokrčené ako pri uvoľnenej ruke. Rozmery dospelej ruky
## (dlaň asi 8 × 7 cm, prsty 5 – 6,5 cm); rukavica má hrubšie prsty.
static func _dlan(laket: Node3D, s: float, m: Material, rukavica: bool) -> void:
	var hr := 0.034 if rukavica else 0.027
	var rf := 0.0093 if rukavica else 0.0078
	TV.rb(laket, hr, 0.084, 0.074 if rukavica else 0.07, 0.012, m, Vector3(-s * 0.002, -0.297, 0.0))
	# vankúšik pod palcom
	_gula(laket, 0.017, m, Vector3(-s * 0.006, -0.285, -0.024), Vector3(0.8, 1.25, 0.85), false, Vector3.ZERO, 12)
	var dlzky := [0.058, 0.064, 0.06, 0.048]   # ukazovák vpredu, malíček vzadu
	for j in 4:
		var pz := (j - 1.5) * 0.0172
		var l: float = float(dlzky[j]) - rf
		var a1 := 0.2 + j * 0.05
		var a2 := a1 + 0.5 + j * 0.04
		var p0 := Vector3(-s * 0.002, -0.334, pz)
		var p1 := p0 + Vector3(-s * sin(a1), -cos(a1), (j - 1.5) * 0.06) * l * 0.54
		var p2 := p1 + Vector3(-s * sin(a2), -cos(a2), (j - 1.5) * 0.05) * l * 0.46
		_kost(laket, rf, p0, p1, m)
		_kost(laket, rf * 0.92, p1, p2, m)
	# palec: od zápästia dopredu a mierne k dlani
	var t0 := Vector3(-s * 0.008, -0.27, -0.03)
	var t1 := t0 + Vector3(-s * 0.012, -0.03, -0.017)
	var t2 := t1 + Vector3(-s * 0.016, -0.022, -0.004)
	_kost(laket, rf * 1.22, t0, t1, m)
	_kost(laket, rf * 1.1, t1, t2, m)


## Zlúči siete s rovnakým materiálom pod každým kĺbom postavy do jednej (namiesto ~150
## kreslení ich je zhruba tretina). Viečka ostávajú samostatné – žmurkajú.
static func _zluc_uzol(uzol: Node) -> void:
	for c in uzol.get_children():
		if c is Node3D and not (c is MeshInstance3D):
			_zluc_uzol(c)
	var skup := {}
	for c in uzol.get_children():
		if c is MeshInstance3D and not (str(c.name) in ["Viecko", "Pera", "Usta", "Listie"]) and c.mesh != null and c.material_override != null and c.mesh.get_surface_count() == 1:
			var k: int = c.material_override.get_instance_id()
			if not skup.has(k):
				skup[k] = []
			skup[k].append(c)
	for k in skup:
		var z: Array = skup[k]
		if z.size() < 2:
			continue
		var polia_z: Array = []
		var s_uv := true
		var s_tang := true
		for mi in z:
			var a: Array = preload("res://skripty/polia.gd").body((mi as MeshInstance3D).mesh)
			polia_z.append(a)
			if a[Mesh.ARRAY_TEX_UV] == null:
				s_uv = false
			if a[Mesh.ARRAY_TANGENT] == null:
				s_tang = false
		var vv := PackedVector3Array()
		var nn := PackedVector3Array()
		var uu := PackedVector2Array()
		var tt := PackedFloat32Array()
		var ii := PackedInt32Array()
		for zi in z.size():
			var mi: MeshInstance3D = z[zi]
			var a: Array = polia_z[zi]
			var t: Transform3D = mi.transform
			var nb := t.basis.inverse().transposed()
			var zaklad := vv.size()
			var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var pn = a[Mesh.ARRAY_NORMAL]
			var pu = a[Mesh.ARRAY_TEX_UV]
			var pt = a[Mesh.ARRAY_TANGENT]
			for i in pv.size():
				vv.append(t * pv[i])
				nn.append((nb * (pn[i] if pn != null and i < pn.size() else Vector3.UP)).normalized())
				if s_uv:
					uu.append(pu[i])
				if s_tang:
					var tg := (t.basis * Vector3(pt[i * 4], pt[i * 4 + 1], pt[i * 4 + 2])).normalized()
					tt.append(tg.x)
					tt.append(tg.y)
					tt.append(tg.z)
					tt.append(pt[i * 4 + 3])
			var pi = a[Mesh.ARRAY_INDEX]
			if pi == null or (pi as PackedInt32Array).is_empty():
				for i in pv.size():
					ii.append(zaklad + i)
			else:
				for i in (pi as PackedInt32Array):
					ii.append(zaklad + i)
		var polia := []
		polia.resize(Mesh.ARRAY_MAX)
		polia[Mesh.ARRAY_VERTEX] = vv
		polia[Mesh.ARRAY_NORMAL] = nn
		if s_uv:
			polia[Mesh.ARRAY_TEX_UV] = uu
		if s_tang:
			polia[Mesh.ARRAY_TANGENT] = tt
		polia[Mesh.ARRAY_INDEX] = ii
		var novy := MeshInstance3D.new()
		novy.mesh = preload("res://skripty/polia.gd").z_poli(polia)
		novy.material_override = (z[0] as MeshInstance3D).material_override
		uzol.add_child(novy)
		for mi in z:
			uzol.remove_child(mi)
			mi.free()


static func _hlava(h: Node3D, v: Dictionary, koza: Material, vlasy: Material, tmava: Material, zena: bool) -> void:
	var ucs := int(v["ucs"])
	var brada := int(v["brada"])
	var tvar := clampi(int(v.get("tvar", 0)), 0, TVARE.size() - 1)
	var pokr := clampi(int(v.get("pokryvka", 0)), 0, POKRYVKY.size() - 1)
	var c_koza: int = PLET[clampi(int(v["plet"]), 0, PLET.size() - 1)]
	var hs := HLAVA_STRED
	var na_hlave := func(d: Vector3, von := 0.0) -> Vector3:
		var dn := d.normalized()
		return hs + bod_hlavy(dn, tvar, zena) + dn * von
	TV.mi(h, _hlava_siet(tvar, zena), _koza_tvar(koza, zena, bool(v.get("stary", false))), hs)
	# uši a nos sú prekrvenejšie – o odtieň ružovejšie než ostatná pleť
	var koza_r := _koza(_int(Color.hex((c_koza << 8) | 0xff).lerp(Color(0.86, 0.45, 0.42), 0.1)))
	for s in [-1, 1]:
		_gula(h, 0.025, koza_r, na_hlave.call(Vector3(s, -0.05, 0.08), -0.004), Vector3(0.42, 1.0, 0.72))
		_gula(h, 0.012, TV.mat(_int(Color.hex((c_koza << 8) | 0xff).darkened(0.25)), 0.7), na_hlave.call(Vector3(s, -0.05, 0.06), 0.004), Vector3(0.3, 0.8, 0.6))
	# oči: bielko, dúhovka, zrenička, lesk, horné viečko (žmurká) a obočie
	var duh := TV.mat(OCI[clampi(int(v.get("oci", 0)), 0, OCI.size() - 1)], 0.25)
	var biela := TV.mat(0xf1eee8, 0.22)
	var zren := TV.mat(0x0c0a09, 0.15)
	var lesk := StandardMaterial3D.new()
	lesk.albedo_color = Color.WHITE
	lesk.emission_enabled = true
	lesk.emission = Color(1, 1, 1)
	lesk.emission_energy_multiplier = 0.6
	var viecka: Array = []
	var mihalnice := TV.mat(0x17110e, 0.65)
	for s in [-1, 1]:
		var stred_oka: Vector3 = na_hlave.call(Vector3(s * 0.35, 0.15, -0.93), -0.0112)
		var oko := _uzol(h, "Oko", stred_oka)
		_gula(oko, 0.0166, biela, Vector3.ZERO, Vector3.ONE, false, Vector3.ZERO, 20)
		# dúhovka vystupuje nad bielko presne o hrúbku rohovky – inak by ju bielko zakrylo
		_gula(oko, 0.0094, duh, Vector3(0, 0, -0.0136), Vector3(1, 1, 0.45), false, Vector3.ZERO, 16)
		_gula(oko, 0.0045, zren, Vector3(0, 0, -0.0169), Vector3(1, 1, 0.35), false, Vector3.ZERO, 12)
		_gula(oko, 0.0018, lesk, Vector3(0.003, 0.0034, -0.0184), Vector3.ONE, false, Vector3.ZERO, 8)
		var vk := _gula(oko, 0.018, koza, Vector3.ZERO, Vector3.ONE, true, Vector3(0.42, 0, 0), 20)
		vk.name = "Viecko"
		viecka.append(vk)
		# mihalnice: tmavý okraj viečka (žmurká s ním)
		var mh := TorusMesh.new()
		mh.inner_radius = 0.0171
		mh.outer_radius = 0.0193 if zena else 0.0186
		mh.rings = 24
		mh.ring_segments = 4
		TV.mi(vk, mh, mihalnice, Vector3.ZERO)
		# spodné viečko – jemný oblúk pod okom
		_gula(oko, 0.0176, koza, Vector3(0, -0.0006, 0.0008), Vector3(1.0, 1.0, 1.0), true, Vector3(PI - 0.95, 0, 0), 20)
		# obočie
		var ob_hr := 0.0036 if zena else 0.0048
		for j in 2:
			var t := float(j)
			var p: Vector3 = na_hlave.call(Vector3(s * (0.24 + t * 0.2), 0.36 - t * 0.04, -0.93), 0.002)
			var ob := _caps(h, ob_hr * (1.0 - t * 0.25), 0.026, vlasy, p, Vector3(0, 0, PI / 2 - s * (0.18 - t * 0.38)))
			ob.scale = Vector3(1, 1, 0.6)
	h.set_meta("viecka", viecka)
	# nos: koreň, chrbát, špička a nosné krídla
	var nk: Vector3 = na_hlave.call(Vector3(0, 0.06, -1.0), -0.002)
	_caps(h, 0.009, 0.042, koza, nk + Vector3(0, 0.0, -0.006), Vector3(0.28, 0, 0))
	_gula(h, 0.0125, koza_r, nk + Vector3(0, -0.018, -0.014), Vector3(0.95, 0.9, 1.0))
	for s in [-1, 1]:
		_gula(h, 0.0085, koza_r, nk + Vector3(s * 0.011, -0.022, -0.006), Vector3(1.0, 0.8, 1.0))
	# ústa: pery a kútiky
	var pery := TV.mat(_int(Color.hex((c_koza << 8) | 0xff).darkened(0.18).lerp(Color(0.72, 0.3, 0.32), 0.38 if zena else 0.16)), 0.45)
	var us: Vector3 = na_hlave.call(Vector3(0, -0.45, -0.89), 0.001)
	_caps(h, 0.0044, 0.04 if zena else 0.042, pery, us + Vector3(0, 0.0035, 0.002), Vector3(0, 0, PI / 2)).scale = Vector3(1, 1, 0.6)
	var dolna := _caps(h, 0.0052 if zena else 0.0046, 0.034, pery, us + Vector3(0, -0.0042, 0.0025), Vector3(0, 0, PI / 2))
	dolna.scale = Vector3(1, 1, 0.6)
	dolna.name = "Pera"   # spodná pera sa pri reči hýbe (obyvatelia dediny v dialógu)
	# tmavá štrbina medzi perami – pri reči sa roztvorí
	var ustne := _caps(h, 0.0045, 0.03, TV.mat(0x2a1414, 0.7), us + Vector3(0, -0.0006, 0.004), Vector3(0, 0, PI / 2))
	ustne.scale = Vector3(0.12, 1, 0.5)
	ustne.name = "Usta"
	h.set_meta("pera", dolna)
	h.set_meta("usta", ustne)
	# pehy
	if bool(v.get("pehy", false)):
		var pm := TV.mat(_int(Color.hex((c_koza << 8) | 0xff).darkened(0.3)), 0.7)
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		for i in 26:
			var s := -1.0 if i % 2 == 0 else 1.0
			var d := Vector3(s * rng.randf_range(0.12, 0.6), rng.randf_range(-0.15, 0.1), -1.0)
			_gula(h, rng.randf_range(0.0016, 0.0024), pm, na_hlave.call(d, 0.0002), Vector3(1, 1, 0.35), false, Vector3.ZERO, 6)
	# účes
	_ucesy(h, ucs, vlasy, na_hlave, pokr, tvar, zena, VLASY[clampi(int(v["fv"]), 0, VLASY.size() - 1)])
	# brada a fúzy
	match brada:
		1:
			# strnisko: tenká polopriehľadná vrstva len na brade, lícach a pod nosom
			var bs := TV.mi(h, _hlava_siet(tvar, zena), _strnisko_mat(VLASY[int(v["fv"])]), hs + Vector3(0, -0.001, -0.001))
			bs.scale = Vector3(1.02, 1.0, 1.025)
		2:
			_brada(h, tvar, zena, "fuzy", 0.0065, VLASY[int(v["fv"])])
		3:
			_brada(h, tvar, zena, "brada", 0.013, VLASY[int(v["fv"])])
		4:
			_brada(h, tvar, zena, "bradka", 0.009, VLASY[int(v["fv"])])
	# okuliare
	if bool(v.get("okuliare", false)):
		_okuliare(h, int(v.get("okul", 0)), na_hlave)
	# pokrývka hlavy
	_pokryvka(h, v)


## Pokrývka hlavy (prilba, šiltovka, zimná čiapka) do uzla h so stredom hlavy v HLAVA_STRED.
static var _siltok_m: ArrayMesh = null

## Šilt čiapky: prehnutý pás okolo čela, v strede najdlhší a po stranách ohnutý nadol.
static func _siltok() -> ArrayMesh:
	if _siltok_m:
		return _siltok_m
	const NA := 18
	const NS := 5
	const KRAJ := 1.12
	var bod := func(i: int, j: int, spodok: bool) -> Vector3:
		var a := lerpf(-KRAJ, KRAJ, float(i) / NA)
		var s := float(j) / NS
		var dlzka := 0.082 * pow(maxf(cos(a / KRAJ * PI * 0.5), 0.0), 0.5)
		var von := Vector3(sin(a) * 0.4, 0, -1).normalized() * dlzka * s
		var y := 0.153 - 0.024 * sin(a) * sin(a) * (0.25 + 0.75 * s) - 0.02 * s * s
		return Vector3(sin(a) * 0.119, y - (0.0045 if spodok else 0.0), 0.004 - cos(a) * 0.125) + von
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stvorec := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, hladko: int) -> void:
		st.set_smooth_group(hladko)
		for q in [a, b, c, a, c, d]:
			st.set_uv(Vector2(q.x, q.z) * 6.0)
			st.add_vertex(q)
	for i in NA:
		for j in NS:
			stvorec.call(bod.call(i, j, false), bod.call(i, j + 1, false), bod.call(i + 1, j + 1, false), bod.call(i + 1, j, false), 0)
			stvorec.call(bod.call(i + 1, j, true), bod.call(i + 1, j + 1, true), bod.call(i, j + 1, true), bod.call(i, j, true), 1)
		stvorec.call(bod.call(i, NS, false), bod.call(i, NS, true), bod.call(i + 1, NS, true), bod.call(i + 1, NS, false), 2)
	st.generate_normals()
	st.generate_tangents()
	_siltok_m = preload("res://skripty/polia.gd").hotovo(st, true)
	return _siltok_m


static func _pokryvka(h: Node3D, v: Dictionary) -> void:
	match clampi(int(v.get("pokryvka", 0)), 0, POKRYVKY.size() - 1):
		0:
			_prilba(h, v)
		1:
			var cm := _latka(PRILBY[int(v["prilba"])], 0.85)
			_gula(h, 0.119, cm, Vector3(0, 0.144, 0.004), Vector3(1.0, 0.86, 1.06), true, Vector3.ZERO, 28)
			TV.mi(h, _siltok(), cm, Vector3.ZERO)
			_gula(h, 0.009, cm, Vector3(0, 0.247, 0.004), Vector3(1, 0.6, 1))
			TV.cy(h, 0.12, 0.12, 0.014, _latka(_int(Color.hex((PRILBY[int(v["prilba"])] << 8) | 0xff).darkened(0.25)), 0.9), Vector3(0, 0.15, 0.004)).scale = Vector3(1, 1, 1.06)
		2:
			var km := _latka(PRILBY[int(v["prilba"])], 0.97)
			_gula(h, 0.122, km, Vector3(0, 0.152, 0.003), Vector3(1.0, 1.0, 1.07), true, Vector3.ZERO, 28)
			TV.cy(h, 0.1255, 0.1235, 0.046, km, Vector3(0, 0.178, 0.003), Vector3.ZERO, 28).scale = Vector3(1, 1, 1.07)
			_gula(h, 0.036, TV.mat(0xf2efe8, 0.97), Vector3(0, 0.282, 0.01), Vector3(1, 0.92, 1), false, Vector3.ZERO, 14)


## Postava hráča alebo kamaráta: procedurálna kostra a na nej realistický model (ak je v balíku
## a nie je vypnutý prepínačom --bez_mh). Animuje sa rovnako cez animuj().
static func postav_hraca(v: Dictionary) -> Node3D:
	var m: Node3D = null if "--bez_mh" in OS.get_cmdline_user_args() else MHP.model_hraca(v)
	len_kostra = m != null
	var g := postav(v)
	len_kostra = false
	if m:
		nasad_mh_hraca(g, v, m)
	return g


## Realistická postava hráča (skladačka z MakeHuman) na procedurálnu kostru g: model sa
## nasadí cez mh_postava.gd, pokrývka hlavy a drdol sa pripnú na kosť hlavy.
static func nasad_mh_hraca(g: Node3D, v: Dictionary, m: Node3D = null) -> bool:
	if m == null:
		m = MHP.model_hraca(v)
	if m == null:
		return false
	if not MHP.nasad(g, m):
		m.free()
		return false
	var sk: Skeleton3D = null
	for s in m.find_children("*", "Skeleton3D", true, false):
		sk = s
		break
	var ba := BoneAttachment3D.new()
	ba.bone_name = "head"
	sk.add_child(ba)
	var h := Node3D.new()
	h.name = "PokryvkaMH"
	ba.add_child(h)
	var zi := 1 if bool(v.get("zena", false)) else 0
	h.position = MH_HLAVA_POSUN[zi]
	h.scale = MH_HLAVA_MIERKA[zi]
	_pokryvka(h, v)
	# miesto pre svetlo čelovky (na prilbe nad čelom)
	var cel := Node3D.new()
	cel.name = "CelovkaMH"
	ba.add_child(cel)
	cel.position = h.position + h.scale * Vector3(0, 0.19, -0.17)
	if int(v.get("ucs", 0)) == 8 and int(v.get("pokryvka", 3)) == 3:
		# drdol na temene vzadu
		var vm := StandardMaterial3D.new()
		vm.albedo_color = Color.hex((VLASY[clampi(int(v.get("fv", 1)), 0, VLASY.size() - 1)] << 8) | 0xff)
		vm.roughness = 0.75
		_gula(h, 0.045, vm, Vector3(0, 0.17, 0.085), Vector3(1.0, 0.9, 0.9))
	return true



static var _strnisko_tex: ImageTexture


## Maska strniska na UV hlavy (u = 0,5 je tvár, v rastie smerom nadol).
static func _strnisko_mat(c: int) -> StandardMaterial3D:
	if _strnisko_tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var u := (x + 0.5) / 64.0
				var vv := (y + 0.5) / 64.0
				var a := smoothstep(0.585, 0.64, vv) * (1.0 - smoothstep(0.9, 0.97, vv))
				a *= 1.0 - smoothstep(0.23, 0.3, absf(u - 0.5))
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_strnisko_tex = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.hex((c << 8) | 0x70)
	m.albedo_texture = _strnisko_tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	return m


static func _fuzy(h: Node3D, us: Vector3, vlasy: Material) -> void:
	_caps(h, 0.0046, 0.046, vlasy, us + Vector3(0, 0.0112, 0.0008), Vector3(0, 0, PI / 2)).scale = Vector3(1, 1, 0.55)
	for s in [-1, 1]:
		_caps(h, 0.0036, 0.018, vlasy, us + Vector3(s * 0.022, 0.005, 0.0025), Vector3(0, 0, s * 0.85)).scale = Vector3(1, 1, 0.55)


static func _okuliare(h: Node3D, typ: int, na_hlave: Callable) -> void:
	var ram := TV.mat(0x1c1c1e, 0.35)
	var oko_l: Vector3 = na_hlave.call(Vector3(-0.35, 0.15, -0.93), 0.0)
	var oko_p: Vector3 = na_hlave.call(Vector3(0.35, 0.15, -0.93), 0.0)
	var z := minf(oko_l.z, oko_p.z) - 0.012
	match typ:
		0:
			for o in [oko_l, oko_p]:
				var tm := TorusMesh.new()
				tm.inner_radius = 0.016
				tm.outer_radius = 0.0205
				tm.rings = 20
				tm.ring_segments = 6
				TV.mi(h, tm, ram, Vector3(o.x, o.y, z), Vector3(PI / 2, 0, 0))
			TV.bx(h, Vector3(0.016, 0.004, 0.004), ram, Vector3(0, oko_l.y + 0.004, z))
		1:
			for o in [oko_l, oko_p]:
				for b in [[Vector3(0.042, 0.0045, 0.005), Vector3(0, 0.0135, 0)], [Vector3(0.042, 0.0045, 0.005), Vector3(0, -0.0125, 0)],
						[Vector3(0.0045, 0.03, 0.005), Vector3(-0.019, 0, 0)], [Vector3(0.0045, 0.03, 0.005), Vector3(0.019, 0, 0)]]:
					TV.bx(h, b[0], ram, Vector3(o.x, o.y, z) + b[1])
			TV.bx(h, Vector3(0.014, 0.004, 0.004), ram, Vector3(0, oko_l.y + 0.008, z))
		2:
			# ochranné okuliare: jeden zahnutý zorník s gumičkou okolo hlavy
			var sklo := StandardMaterial3D.new()
			sklo.albedo_color = Color(0.8, 0.92, 1.0, 0.14)
			sklo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sklo.roughness = 0.05
			sklo.metallic_specular = 0.9
			var y := oko_l.y
			_obluk(h, [[0.114, y - 0.024], [0.116, y + 0.022]], -PI / 2 - 0.85, -PI / 2 + 0.85, sklo, Vector3.ONE)
			_obluk(h, [[0.116, y + 0.021], [0.117, y + 0.026]], -PI / 2 - 0.88, -PI / 2 + 0.88, ram, Vector3.ONE)
			_obluk(h, [[0.114, y - 0.029], [0.115, y - 0.024]], -PI / 2 - 0.88, -PI / 2 + 0.88, ram, Vector3.ONE)
			_obluk(h, [[0.123, y - 0.005], [0.123, y + 0.009]], -PI / 2 + 0.85, 3.0 * PI / 2 - 0.85, TV.mat(0x2d3a4a, 0.8), Vector3(1, 1, 1.04))
	if typ != 2:
		# stránky: od pántu na kraji rámu popri spánku, na ucho a za ním mierne dole
		for s in [-1, 1]:
			var pant := Vector3(s * (absf(oko_p.x) + 0.022), oko_l.y + 0.004, z)
			var nad_uchom: Vector3 = na_hlave.call(Vector3(s, 0.03, 0.1), 0.005)
			var za_uchom: Vector3 = na_hlave.call(Vector3(s, -0.12, 0.42), 0.004)
			_kost(h, 0.0022, pant, nad_uchom, ram)
			_kost(h, 0.0022, nad_uchom, za_uchom, ram)


static func _ucesy(h: Node3D, ucs: int, vlasy: Material, na_hlave: Callable, pokr: int, tvar := 0, zena := false, farba := 0x5b3b22) -> void:
	if ucs == 6:
		return
	var hrubka := 0.108 if ucs == 1 else 0.112
	var dole := 0.85
	if ucs == 2:
		dole = 1.18
	elif ucs == 3:
		dole = 1.05
	# vlasy priliehajú na lebku s prirodzenou hranicou (čelo, kúty, bokombrady, zátylok)
	_skalp(h, tvar, zena, {1: 0.006, 0: 0.009, 9: 0.012}.get(ucs, 0.013), farba, ucs == 2 and pokr == 3)
	# objem vzadu pri dlhších účesoch (mikádo, dlhé, vrkoč, chvost, drdol)
	if ucs in [2, 3, 4, 5, 8]:
		_gula(h, hrubka * 0.97, vlasy, Vector3(0, 0.12 if ucs != 2 else 0.1, 0.012), Vector3(1.03, 1.0, dole), true, Vector3(PI / 2, 0, 0))
	match ucs:
		2:
			for s in [-1, 1]:
				TV.rb(h, 0.03, 0.12, 0.1, 0.014, vlasy, Vector3(s * 0.1, 0.07, 0.0))
		3:
			TV.rb(h, 0.19, 0.3, 0.055, 0.025, vlasy, Vector3(0, -0.04, 0.12))
		4:
			# vrkoč spoza pravého ucha cez rameno dopredu na hruď
			var body := [Vector3(0.075, 0.06, 0.06), Vector3(0.1, -0.03, 0.03), Vector3(0.11, -0.1, -0.03), Vector3(0.108, -0.15, -0.1), Vector3(0.1, -0.22, -0.125), Vector3(0.095, -0.3, -0.128)]
			for i in range(body.size() - 1):
				for j in 3:
					var q: Vector3 = body[i].lerp(body[i + 1], j / 3.0)
					_gula(h, 0.027 - (i * 3 + j) * 0.0008, vlasy, q, Vector3(1.0, 0.85, 1.0), false, Vector3.ZERO, 12)
			TV.cy(h, 0.015, 0.015, 0.02, TV.plast(0xc8372d, 0.5), body[5] + Vector3(0, -0.012, 0))
			_gula(h, 0.016, vlasy, body[5] + Vector3(0, -0.035, 0), Vector3(1.0, 1.4, 1.0), false, Vector3.ZERO, 12)
		5:
			_caps(h, 0.036, 0.22, vlasy, Vector3(0, 0.0, 0.15), Vector3(-0.45, 0, 0))
			TV.cy(h, 0.03, 0.03, 0.02, TV.plast(0x2f6fd6, 0.5), Vector3(0, 0.095, 0.105), Vector3(-0.45, 0, 0))
		7:
			# kučery: drobné chumáče po temene a zátylku (pod pokrývkou hlavy len okolo nej)
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var n := 90
			for i in n:
				var y := 1.0 - (i + 0.5) / n * 1.3
				var r := sqrt(maxf(0.0, 1.0 - y * y))
				var u := i * 2.39996
				var d := Vector3(cos(u) * r, y, sin(u) * r)
				if d.z < -0.42 and d.y < 0.5:
					continue
				if d.y < -0.38 or (pokr != 3 and d.y > 0.22):
					continue
				var vel := rng.randf_range(0.016, 0.023)
				_gula(h, vel, vlasy, na_hlave.call(d, 0.006 + rng.randf_range(0.0, 0.008)), Vector3(1.0, rng.randf_range(0.8, 1.1), 1.0), false, Vector3(rng.randf(), rng.randf(), 0), 10)
		8:
			# drdol nízko na zátylku (zmestí sa aj pod prilbu)
			_gula(h, 0.045, vlasy, Vector3(0, 0.1, 0.118), Vector3(1.0, 0.9, 0.85), false, Vector3.ZERO, 18)
			TV.cy(h, 0.03, 0.03, 0.012, TV.plast(0x2b2b2e, 0.5), Vector3(0, 0.1, 0.098), Vector3(PI / 2, 0, 0))
		9:
			# na stranu: prameň cez čelo (pod prilbou či čiapkou ho nevidno)
			if pokr == 3:
				var pr := TV.rb(h, 0.16, 0.032, 0.085, 0.015, vlasy, na_hlave.call(Vector3(-0.05, 0.62, -0.75), -0.012))
				pr.rotation = Vector3(-0.55, 0, 0.16)


static func _prilba(h: Node3D, v: Dictionary) -> void:
	var tmava := TV.mat(0x1a1a1c, 0.5)
	var pm := TV.plast(PRILBY[int(v["prilba"])], 0.35)
	_gula(h, 0.13, pm, Vector3(0, 0.15, 0.0), Vector3(1.0, 0.92, 1.1), true, Vector3.ZERO, 32)
	var strecha := TV.cy(h, 0.142, 0.142, 0.012, pm, Vector3(0, 0.152, -0.018), Vector3.ZERO, 32)
	strecha.scale = Vector3(1.0, 1.0, 1.18)
	TV.rb(h, 0.03, 0.028, 0.25, 0.012, pm, Vector3(0, 0.265, 0.0))
	TV.cy(h, 0.1315, 0.1315, 0.022, tmava, Vector3(0, 0.168, 0.0), Vector3.ZERO, 28).scale = Vector3(1.0, 1.0, 1.1)
	TV.rb(h, 0.05, 0.034, 0.03, 0.01, tmava, Vector3(0, 0.19, -0.148))
	var sk := StandardMaterial3D.new()
	sk.albedo_color = Color.hex(0xfff3d6ff)
	sk.emission_enabled = true
	sk.emission = Color.hex(0xfff0c8ff)
	sk.emission_energy_multiplier = 1.6
	TV.cy(h, 0.012, 0.012, 0.006, sk, Vector3(0, 0.19, -0.164), Vector3(PI / 2, 0, 0))


## Úkony postavy kamaráta: ako dlho trvajú (s).
const UKONY_POSTAVY := {"siahni": 0.45, "zober": 0.8, "montuj": 1.12, "vypinac": 0.44, "otvor": 0.95, "suplik": 0.85, "kabel_chyt": 0.55, "kabel": 0.95, "zasah": 0.85, "lampa": 0.6, "zamavaj": 1.6,
	"zlakne": 1.35, "tlieskaj": 2.4, "radost": 1.6, "ukaz": 1.7, "usi": 7.0}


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
		u["viecka"] = u["Hlava"].get_meta("viecka", [])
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
	var stoj := (1.0 - amp) * (1.0 - c)
	# v stoji sa váha pomaly prenáša z nohy na nohu
	var vaha := sin(t * 0.55) * stoj
	u["NohaL"].rotation.x = lerp(s * 0.55 * amp, 1.5 + s * 0.2 * ka, c)
	u["NohaP"].rotation.x = lerp(-s * 0.55 * amp, 1.5 - s * 0.2 * ka, c)
	u["NohaL"].rotation.z = -0.025 * vaha
	u["NohaP"].rotation.z = -0.025 * vaha
	u["KolenoL"].rotation.x = lerp(-max(0.0, -cos(f)) * 0.85 * amp - max(0.0, vaha) * 0.08, -1.85, c)
	u["KolenoP"].rotation.x = lerp(-max(0.0, cos(f)) * 0.85 * amp - max(0.0, -vaha) * 0.08, -1.85, c)
	u["RukaL"].rotation.x = lerp(-s * 0.45 * amp + sin(t * 1.1) * 0.02 * stoj, 0.75, c)
	u["LaketL"].rotation.x = lerp(0.12 + 0.25 * amp + 0.1 * max(0.0, -s) * amp, 0.45, c)
	var cr: float = 0.7 if drzi else lerp(s * 0.45 * amp + sin(t * 1.1 + 1.3) * 0.02 * stoj, 0.75, c)
	u["RukaP"].rotation.x = lerp_angle(u["RukaP"].rotation.x, cr, min(1.0, dt * 10.0))
	u["LaketP"].rotation.x = 0.55 if drzi else lerp(0.12 + 0.25 * amp + 0.1 * max(0.0, s) * amp, 0.45, c)
	# veľká vec v oboch rukách pred telom
	var ob: float = lerpf(float(g.get_meta("obe_s", 0.0)), 1.0 if drzi and bool(g.get_meta("drz_obe", false)) else 0.0, minf(1.0, dt * 8.0))
	g.set_meta("obe_s", ob)
	if ob > 0.01:
		for str2 in ["L", "P"]:
			u["Ruka" + str2].rotation.x = lerpf(u["Ruka" + str2].rotation.x, 0.42, ob)
			u["Laket" + str2].rotation.x = lerpf(u["Laket" + str2].rotation.x, 1.1, ob)
			# predlaktia sa privrú k sebe podľa šírky veci (uhol dolaďuje MHP.prenes)
			u["Laket" + str2].rotation.y = float(g.get_meta("obe_uhol", 0.0)) * ob * (1.0 if str2 == "P" else -1.0)
	_ukon_postavy(g, u, dt, sklon)
	var y0: float = float(u["Panva"].get_meta("y0"))
	u["Panva"].position.y = y0 + absf(cos(f)) * 0.022 * ka - 0.36 * (y0 / 0.95) * c
	u["Panva"].position.x = 0.012 * vaha
	# pri chôdzi sa boky a plecia jemne protiotáčajú
	u["Panva"].rotation.y = s * 0.07 * amp
	u["Panva"].rotation.z = 0.02 * vaha
	# dýchanie v stoji, mierny náklon dopredu pri chôdzi a hlava podľa pohľadu (kladný sklon = hore)
	u["Trup"].rotation.x = sin(t * 1.7) * 0.012 * (1.0 - amp) - 0.04 * amp - 0.45 * c + float(g.get_meta("ukon_trup", 0.0))
	u["Trup"].rotation.y = -s * 0.1 * amp
	u["Trup"].rotation.z = -0.02 * vaha
	u["Hlava"].rotation.x = lerp_angle(u["Hlava"].rotation.x, clamp(sklon * 0.7, -0.55, 0.55) + 0.4 * c, min(1.0, dt * 8.0))
	# v stoji sa občas rozhliadne
	var rozhlad := (sin(t * 0.37) * 0.22 + sin(t * 0.91 + 1.7) * 0.08) * stoj
	u["Hlava"].rotation.y = lerp_angle(u["Hlava"].rotation.y, rozhlad + s * 0.08 * amp, min(1.0, dt * 4.0))
	_zmurkni(g, u, t)
	if g.has_meta("mh"):
		MHP.prenes(g)
	if g.has_meta("menovka"):
		var m: Node3D = g.get_meta("menovka")
		if is_instance_valid(m):
			m.position.y = 2.02 - 0.42 * c


## Žmurkanie: viečka sa každé 2 – 6 s na chvíľu zatvoria.
static func _zmurkni(g: Node3D, u: Dictionary, t: float) -> void:
	var viecka: Array = u.get("viecka", [])
	if viecka.is_empty():
		return
	var dalsie: float = g.get_meta("zmurk", 0.0)
	if dalsie == 0.0:
		dalsie = t + randf_range(1.0, 4.0)
		g.set_meta("zmurk", dalsie)
	var x := (t - dalsie) / 0.16
	var zavrete := 0.0
	if x >= 0.0 and x <= 1.0:
		zavrete = sin(x * PI)
	elif x > 1.0:
		g.set_meta("zmurk", t + randf_range(2.0, 6.0))
	for vk in viecka:
		if is_instance_valid(vk):
			(vk as Node3D).rotation.x = lerpf(0.42, -1.25, zavrete)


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
		u["RukaP"].rotation.z = 0.06
		u["RukaL"].rotation.z = -0.06
		u["LaketP"].rotation.y = 0.0
		u["LaketL"].rotation.y = 0.0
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
		"zamavaj":
			# zamáva pravou rukou (náhľad postavy po zmene vzhľadu)
			u["RukaP"].rotation.x = lerp(float(u["RukaP"].rotation.x), 2.65, e)
			u["RukaP"].rotation.z = lerp(0.06, 0.35, e)
			u["LaketP"].rotation.x = lerp(float(u["LaketP"].rotation.x), 0.25 + sin(t * 11.0) * 0.35, e)
		"zlakne":
			# zľakne sa (iskry, rana): ruky k hrudi a mykne sa dozadu
			var mykne := smoothstep(0.0, 0.12, x) * (1.0 - smoothstep(0.45, 1.0, x))
			for s in [-1.0, 1.0]:
				var r: Node3D = u["RukaL"] if s < 0 else u["RukaP"]
				var l: Node3D = u["LaketL"] if s < 0 else u["LaketP"]
				r.rotation.x = lerp(float(r.rotation.x), 0.4, e)
				r.rotation.z = lerp(float(r.rotation.z), -s * 0.12, e)
				l.rotation.x = lerp(float(l.rotation.x), 2.3, e)
				l.rotation.y = s * 0.7 * e
			g.set_meta("ukon_trup", 0.16 * mykne)
		"usi":
			# zapcháva si uši (zvon na veži): lakte vpredu do strán, dlane na ušiach, hlava sa mierne skrčí
			e = smoothstep(0.0, 0.55, t) * (1.0 - smoothstep(dl - 0.8, dl, t))
			for s in [-1.0, 1.0]:
				var r: Node3D = u["RukaL"] if s < 0 else u["RukaP"]
				var l: Node3D = u["LaketL"] if s < 0 else u["LaketP"]
				r.rotation.x = lerp(float(r.rotation.x), 2.33, e)
				r.rotation.z = lerp(float(r.rotation.z), s * 0.86, e)
				l.rotation.x = lerp(float(l.rotation.x), 2.25, e)
				l.rotation.y = s * 0.73 * e
			g.set_meta("ukon_trup", -0.06 * e)
		"tlieskaj":
			# tlieska: predlaktia pred hruďou, dlane sa rytmicky stretávajú
			var tl := absf(sin(t * TAU * 2.3))
			for s in [-1.0, 1.0]:
				var r: Node3D = u["RukaL"] if s < 0 else u["RukaP"]
				var l: Node3D = u["LaketL"] if s < 0 else u["LaketP"]
				r.rotation.x = lerp(float(r.rotation.x), 0.62, e)
				r.rotation.z = lerp(float(r.rotation.z), -s * (0.3 + 0.2 * tl), e)
				l.rotation.x = lerp(float(l.rotation.x), 1.25, e)
			g.set_meta("ukon_trup", 0.03 * e)
		"radost":
			# radosť: obe ruky hore, jemne poskočí
			for s in [-1.0, 1.0]:
				var r: Node3D = u["RukaL"] if s < 0 else u["RukaP"]
				var l: Node3D = u["LaketL"] if s < 0 else u["LaketP"]
				r.rotation.x = lerp(float(r.rotation.x), 2.75, e)
				r.rotation.z = lerp(float(r.rotation.z), s * 0.38, e)
				l.rotation.x = lerp(float(l.rotation.x), 0.35 + sin(t * 12.0) * 0.12, e)
			g.set_meta("ukon_trup", -0.06 * e)
		"ukaz":
			# ukáže pravou rukou hore (na rozsvietené svetlo)
			u["RukaP"].rotation.x = lerp(float(u["RukaP"].rotation.x), 2.25, e)
			u["RukaP"].rotation.z = lerp(float(u["RukaP"].rotation.z), 0.12, e)
			u["LaketP"].rotation.x = lerp(float(u["LaketP"].rotation.x), 0.18, e)


# --- obyvatelia dediny (zákazníci v kapitolách) --------------------------------------------

static var _vzory := {}


## Vzor látky (kockovaná košeľa, bodkovaná zástera) – vyrobí sa raz a zdieľa sa.
static func _vzor(druh: String, c1: int, c2: int) -> ImageTexture:
	if len_kostra:
		return null
	var kl := "%s|%x|%x" % [druh, c1, c2]
	if _vzory.has(kl):
		return _vzory[kl]
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var a := Color.hex((c1 << 8) | 0xff)
	var b := Color.hex((c2 << 8) | 0xff)
	for y in n:
		for x in n:
			var c := a
			if druh == "kocka":
				# kocka: široké pásy oboch smerov, kde sa kryjú, je tmavšie; tenká svetlá linka
				var px := (x % 32) < 12
				var py := (y % 32) < 12
				if px and py:
					c = b.darkened(0.2)
				elif px or py:
					c = a.lerp(b, 0.55)
				if x % 32 == 21 or y % 32 == 21:
					c = c.lerp(Color(0.93, 0.89, 0.8), 0.55)
			else:
				var dx := float(x % 16) - 7.5
				var dy := float((y + (8 if (x / 16) % 2 == 1 else 0)) % 16) - 7.5
				if dx * dx + dy * dy < 6.5:
					c = b
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_vzory[kl] = t
	return t


static func _latka_vzor(druh: String, c1: int, c2: int, mierka := 7.0) -> StandardMaterial3D:
	var m := _latka(c1, 0.9)
	m.albedo_color = Color.WHITE
	m.albedo_texture = _vzor(druh, c1, c2)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * mierka
	return m


static func _tmavsia(c: int, o := 0.22) -> int:
	return _int(Color.hex((c << 8) | 0xff).darkened(o))


## Ako _obluk, ale každý riadok profilu má vlastnú medzeru vpredu (polovičný uhol od −Z):
## rozopnutý sveter, sako s výstrihom do V, vesta. body: [[polomer, výška], …] zdola nahor.
static func _obal(r: Node3D, body: Array, medzery: Array, m: Material, mierka: Vector3, seg := 22) -> MeshInstance3D:
	var k := "obal|%s|%s|%d" % [str(body), str(medzery), seg]
	var mesh: ArrayMesh = TV._geo.get(k)
	if mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(1, body.size()):
			var p0: Array = body[i - 1]
			var p1: Array = body[i]
			var od0: float = -PI / 2 + float(medzery[i - 1])
			var do0: float = 3.0 * PI / 2 - float(medzery[i - 1])
			var od1: float = -PI / 2 + float(medzery[i])
			var do1: float = 3.0 * PI / 2 - float(medzery[i])
			for s in seg:
				var t0 := float(s) / seg
				var t1 := float(s + 1) / seg
				var u0a := lerpf(od0, do0, t0)
				var u1a := lerpf(od0, do0, t1)
				var u0b := lerpf(od1, do1, t0)
				var u1b := lerpf(od1, do1, t1)
				var a := Vector3(cos(u0a) * float(p0[0]), float(p0[1]), sin(u0a) * float(p0[0]))
				var b := Vector3(cos(u1a) * float(p0[0]), float(p0[1]), sin(u1a) * float(p0[0]))
				var c := Vector3(cos(u0b) * float(p1[0]), float(p1[1]), sin(u0b) * float(p1[0]))
				var d := Vector3(cos(u1b) * float(p1[0]), float(p1[1]), sin(u1b) * float(p1[0]))
				for v in [a, b, c, b, d, c]:
					st.set_uv(Vector2(atan2(v.z, v.x) / TAU * 3.0, v.y * 4))
					st.add_vertex(v)
		st.generate_normals()
		st.generate_tangents()
		mesh = preload("res://skripty/polia.gd").hotovo(st, true)
		TV._geo[k] = mesh
	var mi := TV.mi(r, mesh, m, Vector3.ZERO)
	mi.scale = mierka
	return mi


## Bod na povrchu trupu v uhle u (0 = +X, −PI/2 = vpred) a výške y, o `von` nad látkou.
static func _na_trupe(pr: Array, hl: float, u: float, y: float, von := 0.0) -> Vector3:
	var rr := _polomer(pr, y) + von
	return Vector3(cos(u) * rr, y, sin(u) * rr * hl)


## Plochý pás (klopa saka, náprsenka) položený na trup medzi bodmi a a b, široký `sirka`
## smerom von od stredu postavy (`bok` = −1 vľavo, 1 vpravo).
static func _pas(r: Node3D, a: Vector3, b: Vector3, sirka: float, hrubka: float, m: Material, bok: float) -> MeshInstance3D:
	var yax := (b - a).normalized()
	var von := Vector3((a.x + b.x) * 0.5, 0.0, (a.z + b.z) * 0.5).normalized()
	var xax := yax.cross(von).normalized()
	if xax.x * bok < 0.0:
		xax = -xax
	var zax := xax.cross(yax).normalized()
	var mi := TV.bx(r, Vector3(sirka, a.distance_to(b), hrubka), m, (a + b) * 0.5 + xax * sirka * 0.5)
	mi.basis = Basis(xax, yax, zax)
	return mi


## Šatka uviazaná pod bradou (staré mamy z dediny): temeno, boky a zátylok, tvár voľná.
static func _satka(h: Node3D, c: int, vlasy: Material) -> void:
	var m := _latka_vzor("bodky", c, 0xe6cf8a, 11.0)   # drobné kvietky – hneď vidno, že je to látka
	var s := _uzol(h, "Satka", HLAVA_STRED + Vector3(0, 0.004, 0.008))
	var rr := func(y: float) -> float: return 0.1 * sqrt(maxf(0.0, 1.0 - pow(y / 0.113, 2.0))) + 0.012
	var hore: Array = []
	for y in [0.05, 0.066, 0.082, 0.095, 0.105, 0.112]:
		hore.append([rr.call(y), y])
	hore.append([0.0, 0.121])
	_obluk(s, hore, 0.0, TAU, m, Vector3(1.04, 1.0, 1.1), 28)
	var boky: Array = []
	for y in [-0.095, -0.075, -0.045, -0.015, 0.015, 0.05]:
		boky.append([float(rr.call(maxf(y, -0.072))) + (0.008 if y < -0.06 else 0.0), y])
	_obluk(s, boky, -PI / 2 + 0.8, 3.0 * PI / 2 - 0.8, m, Vector3(1.04, 1.0, 1.1), 26)
	# lem okolo tváre (látka je zahnutá) a pramienok sivých vlasov pod ním
	_obluk(s, [[float(rr.call(0.046)) + 0.002, 0.04], [float(rr.call(0.056)) + 0.002, 0.056]], -PI / 2 - 0.82, -PI / 2 + 0.82, m, Vector3(1.04, 1.0, 1.1), 14)
	_caps(h, 0.0075, 0.1, vlasy, HLAVA_STRED + Vector3(0, 0.047, -0.103), Vector3(0, 0, PI / 2)).scale = Vector3(1, 1, 0.55)
	# uzol pod bradou a dva konce
	_gula(s, 0.019, m, Vector3(0, -0.122, -0.052), Vector3(1.2, 0.85, 1.0), false, Vector3.ZERO, 14)
	for k in [-1.0, 1.0]:
		var ko := TV.rb(s, 0.028, 0.06, 0.008, 0.004, m, Vector3(k * 0.013, -0.15, -0.05))
		ko.rotation = Vector3(0.25, 0.0, k * 0.32)
	# cíp šatky na zátylku
	var cip := TV.rb(s, 0.11, 0.09, 0.012, 0.006, m, Vector3(0, -0.075, 0.118))
	cip.rotation.x = 0.28


## Baretka gazdu (plochá čiapka so šiltom).
static func _ciapka(h: Node3D, c: int) -> void:
	var m := _latka(c, 0.97)
	var k := _gula(h, 0.124, m, Vector3(0, 0.152, 0.01), Vector3(1.05, 0.6, 1.13), true, Vector3(0.12, 0, 0), 28)
	k.name = "Ciapka"
	TV.cy(h, 0.1215, 0.1225, 0.03, m, Vector3(0, 0.152, 0.008), Vector3(0.12, 0, 0), 28).scale = Vector3(1.04, 1.0, 1.12)
	var silt := TV.cy(h, 0.075, 0.08, 0.01, m, Vector3(0, 0.156, -0.118), Vector3(-0.16, 0, 0), 24)
	silt.scale = Vector3(1.05, 1.0, 0.52)
	_gula(h, 0.008, m, Vector3(0, 0.226, -0.01), Vector3(1, 0.6, 1))


## Golier košele (dva cípy vpredu pod krkom).
static func _golier(trup: Node3D, m: Material, y := 0.462) -> void:
	for s in [-1.0, 1.0]:
		var c := TV.bx(trup, Vector3(0.044, 0.004, 0.036), m, Vector3(s * 0.027, y, -0.05))
		c.rotation = Vector3(-0.95, s * 0.55, s * 0.32)
	TV.cy(trup, 0.058, 0.054, 0.026, m, Vector3(0, y + 0.018, 0)).scale = Vector3(1, 1, 0.92)


## Postaví obyvateľa dediny (zákazníka): civilné oblečenie, holé ruky, bez náradia.
## Kostra (uzly a ich mená) je rovnaká ako pri elektrikárovi, takže ho animuje animuj().
## v["obcan"]: typ (sveter, kardigan, kosela, sako, uniforma, reverenda, mikina), farby horny/pod/
## spodny, spodok (nohavice, sukna, dlha_sukna), obuv (topanky, gumaky, cizmy, tenisky, lodicky),
## zastera, satka, ciapka, vesta (farby), vzor (kocka).
static func postav_obcana(v: Dictionary) -> Node3D:
	var zena: bool = bool(v.get("zena", true))
	var ob: Dictionary = v.get("obcan", {})
	var typ: String = ob.get("typ", "sveter")
	var spodok: String = ob.get("spodok", "sukna" if zena else "nohavice")
	if typ == "reverenda":
		spodok = "reverenda"
	var sk: float = [0.91, 1.0, 1.11][clampi(int(v.get("stavba", 1)), 0, 2)]
	var kk := lerpf(1.0, sk, 0.7)
	var vy := 0.96 if zena else 1.0
	var ram := (0.172 if zena else 0.198) * lerpf(1.0, sk, 0.75)
	var hlbka := 0.64 * lerpf(1.0, sk, 0.4)
	var c_horny: int = int(ob.get("horny", 0x6b4a3a))
	var sada_vrch: String = {"sveter": "knitted_fleece", "kardigan": "knitted_fleece", "sako": "poly_wool_herringbone", "reverenda": "caban", "uniforma": "caban"}.get(typ, "fabric_086")
	var horny: StandardMaterial3D = _latka_vzor("kocka", c_horny, int(ob.get("horny2", 0x2a2a2a))) if ob.get("vzor", "") == "kocka" else _latka(c_horny, 0.95, sada_vrch)
	var lem := _latka(_tmavsia(c_horny, 0.18 if ob.get("vzor", "") != "kocka" else 0.45), 0.96)   # rebrovaný lem, manžety
	var pod := _latka(int(ob.get("pod", 0xe9e4da)), 0.84)                 # blúzka / košeľa pod svetrom
	var c_spodny: int = int(ob.get("spodny", 0x34363c))
	var spodny := _latka(c_spodny, 0.9, "poly_wool_herringbone" if spodok == "sukna" else ("caban" if spodok == "reverenda" else "denim_fabric"))
	var koza := _koza(PLET[clampi(int(v["plet"]), 0, PLET.size() - 1)])
	var vlasy := _vlasy_mat(VLASY[clampi(int(v["fv"]), 0, VLASY.size() - 1)])
	var tmava := TV.mat(0x1a1a1c, 0.5)
	var obuv_typ: String = ob.get("obuv", "topanky")
	var obuv := TV.mat(int(ob.get("obuv_c", 0x2a211c)), 0.3 if obuv_typ == "gumaky" else 0.5)
	var podrazka := TV.mat(0xdcdcd8 if obuv_typ == "tenisky" else 0x24201d, 0.8)
	var puncochy := _latka(int(ob.get("puncochy", 0x6e5a4e)), 0.55)
	var reflex := StandardMaterial3D.new()
	reflex.albedo_color = Color.hex(0xdfe2e4ff)
	reflex.roughness = 0.38
	var fluo := _latka(0xd7e33a, 0.7)
	fluo.emission_enabled = true
	fluo.emission = Color.hex(0xd7e33aff) * 0.1

	var g := Node3D.new()
	g.name = "Postava"
	var telo := _uzol(g, "Telo", Vector3.ZERO)
	telo.scale = Vector3.ONE * [0.95, 1.0, 1.05][clampi(int(v.get("vyska", 1)), 0, 2)]
	var panva := _uzol(telo, "Panva", Vector3(0, 0.95 * vy, 0))
	panva.set_meta("y0", panva.position.y)
	var sb := (0.148 if zena else 0.142) * lerpf(1.0, sk, 0.8)
	var spodok_m: Material = horny if spodok == "reverenda" else spodny
	TV.lathe(panva, [[0.0, -0.13], [sb * 0.82, -0.13], [sb, -0.06], [sb, 0.03], [sb * 0.97, 0.09], [0.0, 0.09]], spodok_m, Vector3.ZERO).scale = Vector3(1, 1, 0.72)
	if spodok == "nohavice":
		# opasok s prackou (uniforma ho má skrytý pod bundou)
		TV.cy(panva, sb + 0.004, sb + 0.004, 0.03, TV.mat(0x2a2420, 0.6), Vector3(0, 0.068, 0)).scale = Vector3(1, 1, 0.74)
		TV.bx(panva, Vector3(0.034, 0.024, 0.008), TV.kov(0xb9b2a0, 0.35), Vector3(0, 0.068, -sb * 0.74 - 0.005))
	elif spodok in ["sukna", "dlha_sukna", "reverenda"]:
		# sukňa / reverenda: kužeľ od pása, dole uzavretý tesne nad lemom
		var dole: float = {"sukna": -0.5, "dlha_sukna": -0.7, "reverenda": -0.84}[spodok]
		var rl: float = {"sukna": 0.2, "dlha_sukna": 0.235, "reverenda": 0.25}[spodok] * lerpf(1.0, sk, 0.6)
		var r_sukne := func(yy: float) -> float:
			if yy >= -0.06:
				return lerpf(sb + 0.012, sb * 0.97 + 0.01, clampf((yy + 0.06) / 0.15, 0.0, 1.0))
			return lerpf(rl, sb + 0.012, pow(clampf((yy - dole) / (-0.06 - dole), 0.0, 1.0), 0.8))
		var sukna: Array = [[0.0, dole + 0.03], [rl - 0.008, dole + 0.004], [rl, dole], [rl * 0.99, dole + 0.012]]
		for f in [0.25, 0.5, 0.75]:
			var yy: float = lerpf(dole, -0.06, f)
			sukna.append([r_sukne.call(yy), yy])
		sukna.append([sb + 0.012, -0.06])
		sukna.append([sb * 0.97 + 0.01, 0.09])
		sukna.append([0.0, 0.09])
		TV.lathe(panva, sukna, spodok_m, Vector3.ZERO, Vector3.ZERO, 32).scale = Vector3(1, 1, 0.8)
		if spodok == "reverenda":
			for j in 9:
				var yb := 0.05 - j * 0.07
				_gula(panva, 0.0055, tmava, Vector3(0, yb, -float(r_sukne.call(yb)) * 0.8 - 0.003), Vector3(1, 1, 0.5), false, Vector3.ZERO, 8)
		if ob.has("zastera"):
			# zástera: predný diel do kolien so šnúrkou okolo pása a mašľou vzadu
			var zm := _latka_vzor("bodky", int(ob["zastera"]), 0xf2efe6, 4.0)
			var zb: Array = []
			var spod_z := maxf(dole + 0.06, -0.48)
			for f in [0.0, 0.3, 0.6, 0.85, 1.0]:
				var yy: float = lerpf(spod_z, 0.075, f)
				zb.append([float(r_sukne.call(yy)) + 0.01, yy])
			_obluk(panva, zb, -PI / 2 - 0.85, -PI / 2 + 0.85, zm, Vector3(1, 1, 0.82), 20)
			TV.cy(panva, sb + 0.016, sb + 0.016, 0.022, zm, Vector3(0, 0.07, 0)).scale = Vector3(1, 1, 0.82)
			for k in [-1.0, 1.0]:
				_gula(panva, 0.022, zm, Vector3(k * 0.024, 0.07, sb * 0.82 + 0.014), Vector3(1.0, 0.7, 0.45), false, Vector3.ZERO, 10)
				TV.rb(panva, 0.018, 0.08, 0.006, 0.003, zm, Vector3(k * 0.02, 0.02, sb * 0.82 + 0.018)).rotation.z = k * 0.25
	# nohy: stehno, koleno, lýtko, obuv
	for s in [-1, 1]:
		var noha := _uzol(panva, "NohaL" if s < 0 else "NohaP", Vector3(s * 0.082 * lerpf(1.0, sk, 0.6), -0.08, 0))
		var hore_m: Material = spodny if spodok == "nohavice" else puncochy
		_caps(noha, 0.064 * kk, 0.46, hore_m, Vector3(0, -0.2, 0))
		var kol := _uzol(noha, "Koleno", Vector3(0, -0.42 * vy, 0))
		_caps(kol, 0.053 * kk, 0.44, hore_m, Vector3(0, -0.2, 0))
		if typ == "uniforma":
			TV.cy(kol, 0.056 * kk, 0.056 * kk, 0.028, reflex, Vector3(0, -0.13, 0))
		var zem := -0.42 * vy
		match obuv_typ:
			"gumaky", "cizmy":
				# gumáky / čižmy: holeň až pod koleno, hrubá podrážka
				TV.cy(kol, 0.066 * kk, 0.061, 0.33, obuv, Vector3(0, zem + 0.2, 0))
				TV.cy(kol, 0.069 * kk, 0.069 * kk, 0.022, obuv if obuv_typ == "cizmy" else TV.mat(_tmavsia(int(ob.get("obuv_c", 0x2a211c)), 0.3), 0.35), Vector3(0, zem + 0.365, 0))
				TV.rb(kol, 0.104, 0.095, 0.26, 0.04, obuv, Vector3(0, zem + 0.045, -0.035))
				TV.bx(kol, Vector3(0.108, 0.026, 0.265), podrazka, Vector3(0, zem - 0.003, -0.035))
			"tenisky":
				TV.rb(kol, 0.097, 0.08, 0.25, 0.034, obuv, Vector3(0, zem + 0.04, -0.035))
				TV.bx(kol, Vector3(0.102, 0.03, 0.258), podrazka, Vector3(0, zem + 0.002, -0.035))
				TV.bx(kol, Vector3(0.104, 0.012, 0.11), TV.plast(int(ob.get("pasik", 0xc8372d)), 0.5), Vector3(0, zem + 0.048, -0.02))
				TV.cy(kol, 0.056, 0.056, 0.05, TV.mat(0xe9e9e6, 0.8), Vector3(0, zem + 0.1, 0.0))
			"lodicky":
				# nízke dámske topánky s malým podpätkom
				TV.rb(kol, 0.082, 0.062, 0.235, 0.026, obuv, Vector3(0, zem + 0.036, -0.04))
				TV.bx(kol, Vector3(0.05, 0.03, 0.05), obuv, Vector3(0, zem + 0.0, 0.055))
			_:
				TV.rb(kol, 0.095, 0.085, 0.245, 0.035, obuv, Vector3(0, zem + 0.038, -0.035))
				TV.bx(kol, Vector3(0.098, 0.018, 0.25), podrazka, Vector3(0, zem - 0.004, -0.035))
				for j in 2:
					TV.bx(kol, Vector3(0.038, 0.004, 0.005), TV.mat(0x1a1513, 0.8), Vector3(0, zem + 0.068 + j * 0.014, -0.086 + j * 0.012))
	# trup
	var trup := _uzol(panva, "Trup", Vector3(0, 0.07, 0))
	var pr := _profil_trupu(zena, lerpf(1.0, sk, 0.85))
	var predok := func(y: float) -> float: return -_polomer(pr, y) * hlbka
	var otvoreny := typ in ["kardigan", "sako"]
	TV.lathe(trup, pr, pod if otvoreny else horny, Vector3.ZERO).scale = Vector3(1, 1, hlbka)
	var rukav: Material = horny
	var manzeta: Material = lem
	match typ:
		"sveter":
			var rr := _polomer(pr, 0.025) + 0.005
			TV.cy(trup, rr, rr, 0.05, lem, Vector3(0, 0.025, 0), Vector3.ZERO, 28).scale = Vector3(1, 1, hlbka + 0.01)
			if ob.get("golier", false):
				_golier(trup, pod)
			TV.cy(trup, 0.066, 0.06, 0.03, lem, Vector3(0, 0.47, 0)).scale = Vector3(1, 1, 0.92)
		"mikina":
			var rr := _polomer(pr, 0.025) + 0.005
			TV.cy(trup, rr, rr, 0.045, lem, Vector3(0, 0.022, 0), Vector3.ZERO, 28).scale = Vector3(1, 1, hlbka + 0.01)
			# klokanie vrecko, kapucňa na chrbte, šnúrky
			TV.rb(trup, 0.2, 0.1, 0.02, 0.012, horny, Vector3(0, 0.1, predok.call(0.1) - 0.004))
			_gula(trup, 0.09, horny, Vector3(0, 0.44, _polomer(pr, 0.44) * hlbka + 0.012), Vector3(1.2, 0.6, 0.6))
			for s in [-1.0, 1.0]:
				TV.cy(trup, 0.003, 0.003, 0.13, TV.mat(0xeeeae2, 0.7), Vector3(s * 0.03, 0.39, predok.call(0.39) - 0.006), Vector3(0.08, 0, 0))
			TV.cy(trup, 0.07, 0.062, 0.035, horny, Vector3(0, 0.47, 0)).scale = Vector3(1, 1, 0.92)
		"kardigan", "sako":
			# rozopnutý sveter / sako: vpredu výstrih do V, dole zapnuté
			var dlz := typ == "sako"
			var c_vrch := c_horny
			var vrch := horny
			var bd: Array = []
			var md: Array = []
			for y in [0.0, 0.06, 0.14, 0.21, 0.26, 0.31, 0.36, 0.4, 0.435]:
				bd.append([_polomer(pr, y) + (0.011 if dlz else 0.008), y])
				md.append(lerpf(0.0 if dlz else 0.035, 0.7 if dlz else 0.5, smoothstep(0.2 if dlz else 0.3, 0.435, y)))
			# cez plecia až ku krku – výstrih sa pri krku rozširuje okolo hrdla
			for q in [[0.455, 0.74 if dlz else 0.58], [0.472, 0.82 if dlz else 0.7]]:
				bd.append([_polomer(pr, q[0]) + (0.011 if dlz else 0.008), q[0]])
				md.append(q[1])
			_obal(trup, bd, md, vrch, Vector3(1, 1, hlbka + 0.012), 26)
			# golier vzadu okolo krku
			_obluk(trup, [[_polomer(pr, 0.435) + 0.008, 0.435], [0.07, 0.468]], -PI / 2 + 0.75, 3.0 * PI / 2 - 0.75, vrch, Vector3(1, 1, 0.95), 18)
			# spodný diel cez boky (pod pásom)
			var bb: Array = [[sb + 0.014, -0.13], [sb + 0.016, -0.06], [sb + 0.014, 0.03], [sb * 0.97 + 0.012, 0.09]]
			_obal(panva, bb, [0.1 if dlz else 0.08, 0.05 if dlz else 0.06, 0.0 if dlz else 0.04, 0.0 if dlz else 0.035], vrch, Vector3(1, 1, 0.74), 24)
			# gombíky na ľavom diele
			var n_gomb := 2 if dlz else 6
			for j in n_gomb:
				var y: float = (0.08 + j * 0.08) if dlz else (0.02 + j * 0.052)
				var uu: float = -PI / 2 - (0.0 if dlz else 0.035) - (0.04 if dlz else 0.05)
				var p := _na_trupe(pr, hlbka + 0.012, uu, y, (0.011 if dlz else 0.008) + 0.004)
				_gula(trup, 0.0075 if dlz else 0.006, TV.plast(_tmavsia(c_vrch, 0.45), 0.4), p, Vector3(1, 1, 0.5), false, Vector3.ZERO, 10)
			if dlz:
				# klopy saka a vreckovka
				for s in [-1.0, 1.0]:
					var ua: float = -PI / 2 - s * 0.075
					var ub: float = -PI / 2 - s * 0.66
					var a := _na_trupe(pr, hlbka + 0.012, ua, 0.21, 0.013)
					var b := _na_trupe(pr, hlbka + 0.012, ub, 0.432, 0.013)
					_pas(trup, a, b, 0.05, 0.005, vrch, signf(a.x + b.x))
				var vp := _na_trupe(pr, hlbka + 0.012, -PI / 2 - 0.55, 0.34, 0.014)
				TV.bx(trup, Vector3(0.05, 0.012, 0.004), TV.mat(0xf1efe9, 0.8), vp).rotation.y = -0.5
				_golier(trup, pod, 0.455)
			else:
				# nášivkové vrecká
				for s in [-1.0, 1.0]:
					var vp := _na_trupe(pr, hlbka + 0.012, -PI / 2 + s * 0.62, 0.09, 0.012)
					TV.bx(trup, Vector3(0.07, 0.075, 0.005), vrch, vp).rotation.y = -s * 0.62
				TV.cy(trup, 0.06, 0.056, 0.022, pod, Vector3(0, 0.474, 0)).scale = Vector3(1, 1, 0.92)
			rukav = vrch
		"kosela":
			# košeľa: golier, légia s gombíkmi, náprsné vrecká; prípadne vesta
			_golier(trup, horny)
			TV.bx(trup, Vector3(0.026, 0.44, 0.005), horny, Vector3(0, 0.22, predok.call(0.22) - 0.003))
			for j in 6:
				var y := 0.04 + j * 0.075
				_gula(trup, 0.0045, TV.plast(0xe9e4d6, 0.4), Vector3(0, y, predok.call(y) - 0.006), Vector3(1, 1, 0.5), false, Vector3.ZERO, 8)
			if not ob.has("vesta"):
				for s in [-1.0, 1.0]:
					var vp := _na_trupe(pr, hlbka, -PI / 2 + s * 0.42, 0.32, 0.004)
					var vr := TV.bx(trup, Vector3(0.06, 0.07, 0.005), horny, vp)
					vr.rotation.y = -s * 0.42
					var kl := TV.bx(trup, Vector3(0.064, 0.022, 0.007), horny, vp + Vector3(0, 0.03, -0.003))
					kl.rotation.y = -s * 0.42
			else:
				var vm := _latka(int(ob["vesta"]), 0.85)
				var bd: Array = []
				var md: Array = []
				for y in [-0.02, 0.06, 0.14, 0.22, 0.28, 0.33, 0.38, 0.42]:
					bd.append([_polomer(pr, maxf(y, 0.0)) + 0.012, y])
					md.append(lerpf(0.06, 0.6, smoothstep(0.18, 0.42, y)))
				_obal(trup, bd, md, vm, Vector3(1, 1, hlbka + 0.014), 26)
				# prešívanie vesty a zips
				for y in [0.06, 0.14, 0.22, 0.3]:
					var rr := _polomer(pr, y) + 0.014
					_obluk(trup, [[rr, y - 0.003], [rr, y + 0.003]], -PI / 2 + 0.1, 3.0 * PI / 2 - 0.1, TV.mat(_tmavsia(int(ob["vesta"]), 0.3), 0.9), Vector3(1, 1, hlbka + 0.016), 22)
				for s in [-1.0, 1.0]:
					var vp := _na_trupe(pr, hlbka + 0.014, -PI / 2 + s * 0.6, 0.08, 0.014)
					TV.bx(trup, Vector3(0.07, 0.008, 0.005), TV.mat(_tmavsia(int(ob["vesta"]), 0.4), 0.9), vp).rotation.y = -s * 0.6
		"uniforma":
			# zásahová bunda DHZ: reflexné pásy, zips, nášivka
			for yy in [0.12, 0.24]:
				var rr := _polomer(pr, yy) + 0.003
				TV.cy(trup, rr, rr, 0.034, fluo, Vector3(0, yy, 0), Vector3.ZERO, 28).scale = Vector3(1, 1, hlbka + 0.008)
				TV.cy(trup, rr + 0.001, rr + 0.001, 0.012, reflex, Vector3(0, yy, 0), Vector3.ZERO, 28).scale = Vector3(1, 1, hlbka + 0.009)
			TV.bx(trup, Vector3(0.011, 0.4, 0.008), tmava, Vector3(0, 0.25, predok.call(0.3) - 0.002))
			TV.bx(trup, Vector3(0.06, 0.05, 0.006), TV.plast(0xc8372d, 0.45), Vector3(-0.07, 0.34, predok.call(0.34) - 0.003))
			TV.bx(trup, Vector3(0.05, 0.012, 0.007), TV.plast(0xf1d220, 0.45), Vector3(-0.07, 0.33, predok.call(0.33) - 0.005))
			TV.cy(trup, 0.07, 0.064, 0.05, horny, Vector3(0, 0.47, 0)).scale = Vector3(1, 1, 0.92)
		"reverenda":
			# reverenda: rad gombíkov a biely kolárik
			for j in 12:
				var y := 0.43 - j * 0.037
				_gula(trup, 0.0052, tmava, Vector3(0, y, predok.call(y) - 0.003), Vector3(1, 1, 0.5), false, Vector3.ZERO, 8)
			TV.cy(trup, 0.058, 0.055, 0.045, horny, Vector3(0, 0.48, 0)).scale = Vector3(1, 1, 0.92)
			TV.bx(trup, Vector3(0.022, 0.018, 0.004), TV.mat(0xf6f5f0, 0.6), Vector3(0, 0.485, -0.054))
	# krk
	TV.cy(trup, 0.049, 0.052, 0.08, koza, Vector3(0, 0.5, 0))
	# hlava (bez prilby; šatka a baretka sú navrchu)
	var hlava := _uzol(trup, "Hlava", Vector3(0, 0.52, 0))
	var vh := v.duplicate()
	vh["pokryvka"] = 3
	for kl in ["brada", "prilba", "okul"]:
		if not vh.has(kl):
			vh[kl] = 0
	if zena:
		vh["brada"] = 0
	if ob.has("satka"):
		vh["ucs"] = 6
	elif ob.has("ciapka"):
		vh["ucs"] = 1   # krátke vlasy bez ofiny – nevytŕčajú spod baretky
	_hlava(hlava, vh, koza, vlasy, tmava, zena)
	if ob.has("satka"):
		_satka(hlava, int(ob["satka"]), vlasy)
	if ob.has("ciapka"):
		_ciapka(hlava, int(ob["ciapka"]))
	# plecia: šikmý sval od krku k ramenu, aby ramená neboli hranaté ako s vypchávkami
	_plecia(trup, ram, kk, rukav, zena)
	# ruky: rameno, rukáv, manžeta, holá dlaň s prstami
	for s in [-1, 1]:
		var ruka := _uzol(trup, "RukaL" if s < 0 else "RukaP", Vector3(s * ram, 0.42, 0))
		ruka.rotation.z = s * 0.06
		_gula(ruka, (0.056 if typ == "sako" else (0.045 if zena else 0.05)) * kk, rukav, Vector3(-s * 0.008, -0.012 if zena else -0.006, 0), Vector3(1.0, 0.92, 0.86))
		_caps(ruka, 0.046 * kk, 0.31, rukav, Vector3(0, -0.15, 0))
		if typ == "uniforma":
			TV.cy(ruka, 0.049 * kk, 0.049 * kk, 0.03, fluo, Vector3(0, -0.2, 0))
		var laket := _uzol(ruka, "Laket", Vector3(0, -0.29, 0))
		laket.rotation.x = 0.12
		_caps(laket, 0.041 * kk, 0.27, rukav, Vector3(0, -0.12, 0))
		TV.cy(laket, 0.039 * kk, 0.042 * kk, 0.035, manzeta if typ != "kosela" else horny, Vector3(0, -0.24, 0))
		# dlaň, článkované prsty a palec
		_dlan(laket, s, koza, false)
		_uzol(laket, "Ruka" if s > 0 else "RukaDrz", Vector3(0, -0.33, -0.03))
	if bool(v.get("dieta", false)):
		# dieťa zo škôlky: menšie telo, hlava väčšia oproti telu
		telo.scale *= 0.6
		hlava.scale = Vector3.ONE * 1.34
	_zluc_uzol(g)
	return g
