extends Node3D
## Zákazník v kapitole: stojí bokom pri dverách tak, aby nezavadzal pri práci, pozerá na
## elektrikára a otáča sa za ním. V tme si svieti sviečkou, baterkou, mobilom alebo lampášom
## (baterkou mieri tam, kam sa pozerá hráč), pri svojich vetách v dialógu rozpráva aj rukami,
## pri iskrách a rane sa zľakne, a keď sa rozsvieti, pozrie na svetlo, odloží svoje a zatlieska.

const PST := preload("res://skripty/postava.gd")
const TV := preload("res://skripty/tvary.gd")
const Miestnost := preload("res://skripty/miestnost.gd")
const K := preload("res://skripty/kable.gd")
const JZ := preload("res://skripty/jazyk.gd")
const Z := preload("res://skripty/zdroje.gd")
const MHP := preload("res://skripty/mh_postava.gd")

## Vzhľad obyvateľov Lipovca (kľúč = rečník v dialógoch kapitoly).
const VZHLADY := {
	# pani Hrušová – vdova a stará mama: šatka, zástera, kardigan, dlhá sukňa, okuliare
	"h": {"zena": true, "stary": true, "plet": 0, "fv": 5, "ucs": 8, "tvar": 1, "oci": 3, "vyska": 0, "stavba": 2, "okuliare": true, "okul": 0,
		"obcan": {"typ": "kardigan", "horny": 0x6b5873, "pod": 0xe6dfd0, "spodok": "dlha_sukna", "spodny": 0x3a3431, "obuv": "topanky",
			"obuv_c": 0x2b2421, "zastera": 0x34528a, "satka": 0x7d2b2b, "puncochy": 0x75604f},
		"svetlo": "svieca", "postoj": "vpredu"},
	# pán Kováč – sused spoza cesty: sveter s golierom košele, fúzy
	"k": {"zena": false, "stary": true, "plet": 1, "fv": 5, "ucs": 0, "brada": 2, "tvar": 2, "oci": 0, "vyska": 1, "stavba": 2,
		"obcan": {"typ": "sveter", "horny": 0x55653f, "golier": true, "pod": 0xd8d2c2, "spodok": "nohavice", "spodny": 0x3b404b,
			"obuv": "topanky", "obuv_c": 0x4a3324},
		"svetlo": "baterka", "postoj": "vzadu"},
	# veliteľ Peter – zásahová bunda DHZ a čižmy
	"p": {"zena": false, "plet": 2, "fv": 1, "ucs": 0, "brada": 1, "tvar": 2, "oci": 2, "vyska": 2, "stavba": 2,
		"obcan": {"typ": "uniforma", "horny": 0x1f2b40, "spodok": "nohavice", "spodny": 0x1f2b40, "obuv": "cizmy", "obuv_c": 0x141414},
		"svetlo": "baterka", "postoj": "vzadu"},
	# pani Gregušová – v zatopenej pivnici v gumákoch, s trvalou; nemá čím svietiť
	"g": {"zena": true, "stary": true, "plet": 0, "fv": 7, "ucs": 7, "tvar": 1, "oci": 1, "vyska": 0, "stavba": 2,
		"obcan": {"typ": "kardigan", "horny": 0x8a6b55, "pod": 0xd8c8b0, "spodok": "sukna", "spodny": 0x463d3b, "obuv": "gumaky",
			"obuv_c": 0x2c4a36, "puncochy": 0x6a5548},
		"svetlo": "", "postoj": "vpredu"},
	# starostka Mária – sako, blúzka, mikádo
	"m": {"zena": true, "plet": 1, "fv": 2, "ucs": 2, "tvar": 0, "oci": 4, "vyska": 1, "stavba": 1,
		"obcan": {"typ": "sako", "horny": 0x7a2c43, "pod": 0xf1ede6, "spodok": "nohavice", "spodny": 0x2a2d36, "obuv": "lodicky",
			"obuv_c": 0x161616},
		"svetlo": "mobil", "postoj": "vpredu"},
	# farár Anton – reverenda s kolárikom, okuliare
	"a": {"zena": false, "stary": true, "plet": 0, "fv": 5, "ucs": 9, "tvar": 0, "oci": 3, "vyska": 1, "stavba": 1, "okuliare": true, "okul": 1,
		"obcan": {"typ": "reverenda", "horny": 0x16171b, "obuv": "topanky", "obuv_c": 0x111111},
		"svetlo": "svieca", "postoj": "vpredu"},
	# riaditeľka Zuzana – kardigan, sukňa po kolená, drdol, okuliare
	"z": {"zena": true, "plet": 5, "fv": 0, "ucs": 8, "tvar": 0, "oci": 2, "vyska": 2, "stavba": 0, "okuliare": true, "okul": 1,
		"obcan": {"typ": "kardigan", "horny": 0x2d5c68, "pod": 0xf0ece4, "spodok": "sukna", "spodny": 0x34343e, "obuv": "lodicky",
			"obuv_c": 0x231c1a, "puncochy": 0x3b3330},
		"svetlo": "mobil", "postoj": "vpredu"},
	# Lucia – mladá žena po svadbe: mikina, rifle, tenisky, chvost, pehy
	"l": {"zena": true, "plet": 1, "fv": 3, "ucs": 5, "tvar": 0, "oci": 1, "vyska": 1, "stavba": 0, "pehy": true,
		"obcan": {"typ": "mikina", "horny": 0xc79aa2, "spodok": "nohavice", "spodny": 0x3b5578, "obuv": "tenisky", "obuv_c": 0xeeeeea,
			"pasik": 0x3b6290},
		"svetlo": "mobil", "postoj": "vpredu"},
	# gazda Jano – kockovaná košeľa, prešívaná vesta, baretka, gumáky, fúzy
	"j": {"zena": false, "stary": true, "plet": 2, "fv": 5, "ucs": 0, "brada": 2, "tvar": 2, "oci": 0, "vyska": 1, "stavba": 2,
		"obcan": {"typ": "kosela", "vzor": "kocka", "horny": 0x8a2b2b, "horny2": 0x23262b, "vesta": 0x3a4a30, "spodok": "nohavice",
			"spodny": 0x4a4136, "obuv": "gumaky", "obuv_c": 0x1c1c1c, "ciapka": 0x4c4641},
		"svetlo": "lampas", "postoj": "vzadu"},
	# majster Ondrej – starý elektrikár v montérkach, o barlách, pravá noha v sadre (záverečná oslava)
	"O": {"zena": false, "pracovny": {"stary": true, "plet": 1, "ucs": 0, "fv": 5, "brada": 2, "bunda": 0, "prilba": 0, "odev": 0, "tricko": 1,
		"pokryvka": 3, "vyska": 1, "stavba": 2, "tvar": 2, "oci": 0}, "svetlo": "", "postoj": "barle"},
	# sused Fero – domáci kutil v lacláčoch a šiltovke; ruky za chrbtom, niečo tam schováva
	"f": {"zena": false, "pracovny": {"plet": 6, "ucs": 7, "fv": 4, "brada": 1, "bunda": 6, "prilba": 5, "odev": 1, "tricko": 5,
		"pokryvka": 1, "vyska": 2, "stavba": 0, "tvar": 0, "oci": 2, "pehy": true}, "svetlo": "", "postoj": "vzadu"},
	# Fero ako učeň majstra Ondreja: montérková bunda a prilba
	"F": {"zena": false, "pracovny": {"plet": 6, "ucs": 7, "fv": 4, "brada": 0, "bunda": 0, "prilba": 0, "odev": 0, "tricko": 5,
		"pokryvka": 0, "vyska": 2, "stavba": 0, "tvar": 0, "oci": 2, "pehy": true}, "svetlo": "", "postoj": "vpredu"},
	# deti zo škôlky (záverečná oslava)
	"d1": {"zena": true, "dieta": true, "plet": 0, "fv": 3, "ucs": 4, "tvar": 1, "oci": 1, "vyska": 1, "stavba": 1, "pehy": true,
		"obcan": {"typ": "mikina", "horny": 0xd94b5a, "spodok": "nohavice", "spodny": 0x3b5578, "obuv": "tenisky", "obuv_c": 0xf0e8e0,
			"pasik": 0xe2a02f}, "svetlo": "", "postoj": "volne"},
	"d2": {"zena": false, "dieta": true, "plet": 1, "fv": 1, "ucs": 0, "tvar": 1, "oci": 0, "vyska": 1, "stavba": 1,
		"obcan": {"typ": "mikina", "horny": 0x2f7fd6, "spodok": "nohavice", "spodny": 0x2a2d33, "obuv": "tenisky", "obuv_c": 0xdedede,
			"pasik": 0x2fa84a}, "svetlo": "", "postoj": "volne"},
	"d3": {"zena": false, "dieta": true, "plet": 2, "fv": 0, "ucs": 7, "tvar": 1, "oci": 4, "vyska": 1, "stavba": 1,
		"obcan": {"typ": "mikina", "horny": 0xf0c330, "spodok": "nohavice", "spodny": 0x355c3a, "obuv": "tenisky", "obuv_c": 0xe8e2d8,
			"pasik": 0xc8372d}, "svetlo": "", "postoj": "volne"},
}

## Pózy rúk: [rameno dopredu, rameno do strany, lakeť, pretočenie predlaktia] pre ľavú ruku
## (pravá je zrkadlová).
const POZY := {
	"svieca": [0.3, 0.2, 1.5, -0.25],
	"mobil": [0.42, 0.12, 1.25, -0.15],
	"baterka": [0.72, 0.05, 0.5, 0.0],
	"lampas": [0.1, -0.12, 0.3, 0.0],
	"vpredu": [0.12, 0.0, 0.85, -1.05],
	"vzadu": [-0.4, 0.0, 0.8, -1.4],
	"volne": [0.0, -0.06, 0.12, 0.0],
	"poloz": [0.55, 0.12, 0.2, 0.0],
	"barle": [-0.16, -0.18, 0.64, 0.0],
}

## Pózy pre realistické postavy (vec je naozaj v dlani): baterka nízko pri boku, telefón vyššie.
const POZY_MH := {
	"svieca": [0.3, 0.14, 1.3, 0.15],
	"mobil": [0.22, 0.1, 1.9, 0.1],
	"baterka": [0.28, 0.06, 0.4, 0.0],
	"lampas": [0.12, -0.12, 0.25, 0.0],
	"vpredu": [0.1, 0.02, 1.0, -0.86],
	"vzadu": [-0.56, 0.02, 0.82, -1.15],
	"barle": [-0.12, -0.16, 0.5, 0.0],
}

## Keď je hráč tesne pri ňom, ruku so svetlom spustí nižšie k telu. Vystretá by hráčovi trčala do záberu bez neho a vyzerala
## by ako jeho tretia ruka.
const POZY_ZBLIZKA := {
	"mobil": [0.05, 0.08, 0.4, 0.0],
	"svieca": [-0.3, 0.14, 1.1, 0.15],
}

## Čo zákazník povie, keď sa mu elektrikár prihovorí – podľa toho, ktorá úloha je na rade.
const VETY_ULOH := [
	"Ešte ti niečo chýba? Pozri do skriniek a debien, tam sa nájde všeličo.",
	"Najprv to treba premerať skúšačkou, však? Bezpečnosť na prvom mieste.",
	"Istič vypni, nech ťa to nekopne. Toľko viem aj ja.",
	"Ty vieš najlepšie, kam čo patrí. Ja sa do toho nemiešam.",
	"Káble pôjdu po stene? Len nech je to pekne rovno.",
	"Toľko farebných drôtikov… Ako sa v tom vyznáš?",
	"Už to zapneš? Neviem sa dočkať!",
	"Už je všetko zapojené? Skús vypínač!",
]
const VETA_HOTOVO := "Ďakujem ti, {N}! Bez teba by sme tu sedeli potme."
const VETA_ZASAH := "Opatrne! S elektrinou nie sú žarty."
## Prvá veta každého zákazníka (a z času na čas znova).
const VETY_SVOJE := {
	"h": "Jožko by mal radosť, že sa jeho náradie ešte hodí.",
	"k": "Bez kávy som ráno ako bez ruky. Daj sa do toho!",
	"p": "Chlapi v Tatre už trúbia. Do polnoci to stihneme, však?",
	"g": "Len aby mi tá voda nevyplavila zemiaky…",
	"m": "Celá dedina sa na teba spolieha. Ale žiadny tlak!",
	"a": "Trpezlivosť ruže prináša – aj teplú vodu.",
	"z": "Deti budú mať radosť, keď uvidia, že všetko funguje.",
	"l": "Manžel príde až večer, tak som rada, že si tu.",
	"j": "Kravy už bučia od smädu. Ja by som bučal tiež.",
	"f": "Môžem ti držať skrutkovač? Nie? Dobre, budem sa len pozerať.",
}
const VETA_SKUS := "Už je všetko zapojené? Tak to vyskúšaj!"      # kde sa neskúša vypínačom, ale snímačom, zvončekom či nabíjačkou

var hra
var kto := ""
var _vznik := 0.0
var _prihovorov := 0
var vz: Dictionary
var postava: Node3D
var hlava: Node3D
var drzi := ""
var drzak: Node3D          # vec v ľavej ruke
var svetlo: Light3D
var plamen: MeshInstance3D
var _obrazovka: MeshInstance3D
var _barly: Array = []
var _sadra: Node3D
var svetlo_zapnute := false
var _mh_drz := false       # vec drží naozaj v dlani realistickej postavy
var _v_ruke := false       # vec je ešte v ruke (sviečku a lampáš po rozsvietení položí na zem)
var _odklada := -1.0       # čas od začiatku pokladania na zem
var _energia := 0.0
var _telo: StaticBody3D
var _yaw := 0.0
var _otaca := false
var _cas := 0.0
var _hovor_do := 0.0
var _hovor_s := 0.0
var _drz_s := 1.0
var _postoj_s := 0.0
var _hl_yaw := 0.0
var _hl_pitch := 0.0
var _pozri_bod = null
var _pozri_do := 0.0
var _krut_do := 0.0
var _ciel_luca := Vector3.ZERO
var _pera0 := Vector3.ZERO
var _rozsvietene := false
var _raduje := false
var _tlesk_t := -1.0
var _zvuk: AudioStreamPlayer3D
var _dalsi_pohlad := 4.0
var _bok_bod = null
var _bok_do := 0.0
var staticky := false      # skúšobné zábery: neotáča sa za hráčom
var _oh = null             # ohňostroj, na ktorý sa pozerá (záverečná oslava)
var _oh_cas := -10.0
var _oh_bod := Vector3.INF
var _rozlucka := false     # v dedine pred domom: máva elektrikárovi na rozlúčku
var _rozlucka_t := 0.0
var _mavol := 0.0
var _ukon_w := 1.0


func nastav(h, k_: String, poloha = null, bez_svetla := false) -> void:
	hra = h
	kto = k_
	vz = VZHLADY[kto]
	name = "Klient"
	add_to_group("klienti")
	# realistická postava (MakeHuman) z balíka, ak je k dispozícii
	var mh := "clovek_" + kto
	var m: Node3D = null
	if Z.existuje("modely/%s.glb" % mh) and not "--bez_mh" in OS.get_cmdline_user_args():
		m = Z.model(mh)
	PST.len_kostra = m != null
	if vz.has("pracovny") and m == null:
		postava = PST.postav_hraca(PST.vzhlad({"zena": bool(vz["zena"]), "vzhlad": vz["pracovny"]}))   # skladačka ako hráč
	elif vz.has("pracovny"):
		postava = PST.postav(PST.vzhlad({"zena": false, "vzhlad": vz["pracovny"]}))
	else:
		postava = PST.postav_obcana(vz)
	PST.len_kostra = false
	add_child(postava)
	if m:
		MHP.nasad(postava, m)
	MHP.postoj_ruk(postava, str(vz.get("postoj", "vpredu")))
	if str(vz.get("postoj", "")) == "barle":
		_barle()
	hlava = postava.find_child("Hlava", true, false)
	var pera = hlava.get_meta("pera") if hlava.has_meta("pera") else null
	if pera:
		_pera0 = (pera as Node3D).position
	# kde bude stáť: bokom pri dverách, mimo miest, kde elektrikár robí
	var p: Vector3 = poloha if poloha is Vector3 else _najdi_miesto()
	position = p
	var k_hracovi := Vector3(0, 0, 1.8) - p
	_yaw = atan2(-k_hracovi.x, -k_hracovi.z)
	postava.rotation.y = _yaw
	# zrážkové telo – hráč cez zákazníka neprejde
	_telo = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.27
	kap.height = 1.7
	cs.shape = kap
	cs.position = Vector3(0, 0.85, 0)
	_telo.add_child(cs)
	add_child(_telo)
	TV.tien_zem(self, 0.5, 0.42, Vector3.ZERO, 0.6)
	drzi = "" if bez_svetla else str(vz.get("svetlo", ""))
	var tmavo: bool = not hra.svieti and not bez_svetla
	if drzi != "":
		_mh_drz = MHP.drz_svetlo(postava, drzi)
		_v_ruke = true
		_svetlo_do_ruky(drzi)
		svetlo_zapnute = tmavo
		_drz_s = 1.0 if tmavo else 0.0
		if not tmavo:
			_odloz_hned()
	_postoj_s = 0.0 if (drzi != "" and tmavo) else 1.0
	_zvuk = AudioStreamPlayer3D.new()
	_zvuk.max_distance = 18.0
	_zvuk.unit_size = 3.0
	_zvuk.position = Vector3(0, 1.2, 0)
	add_child(_zvuk)
	# prvé snímky: ustáliť pózu, nech sa neobjaví s rukami pri tele
	for i in 30:
		_animuj(0.05)
	_vznik = _cas


## Bod, kam sa pozerá hlava (na otočenie kamery hráča pri úvode).
func hlava_bod() -> Vector3:
	var mh := MHP.hlava_bod(postava) if postava else Vector3.INF
	if mh != Vector3.INF:
		return mh
	return hlava.global_position + Vector3(0, 0.12, 0) if hlava else global_position + Vector3(0, 1.6, 0)


# --- kde stáť ---------------------------------------------------------------------------

func _najdi_miesto() -> Vector3:
	var m = hra.miestnost
	var kap: Dictionary = hra.k
	var W: float = Miestnost.W
	var D: float = Miestnost.D
	var body: Array = []   # [bod, normála steny (alebo nula), polomer voľného miesta]
	for c in hra.klik:
		var u = c.get("uzol")
		if u == null or not is_instance_valid(u):
			continue
		var p: Vector3 = hra.obrys(u).get_center()
		match str(c["druh"]):
			"miesto":
				var w: String = str(c["m"].get("wall", "back"))
				if w == "ceil":
					body.append([Vector3(p.x, 0, p.z), Vector3.ZERO, 1.15])
				else:
					body.append([p, K.normala(w), 1.0])
			"svorka":
				body.append([p, K.normala(str(kap["panel"].get("wall", "back"))), 1.15])
			"kont":
				body.append([p, Vector3.ZERO, 1.0])
			_:
				body.append([p, Vector3.ZERO, 0.8])
	for f in kap.get("furn", []):
		if str(f[0]) == "door" and f.size() >= 3:
			var dp := Miestnost.wpos({"wall": str(f[1]), "a": float(f[2]), "y": 0.0})
			body.append([dp, K.normala(str(f[1])), 1.05])
	body.append([Vector3(0, 0, 1.8), Vector3.ZERO, 1.15])   # odtiaľto hráč začína
	var dvere := Vector3(W, 0, 0)
	if m.vychod:
		dvere = m.vychod.global_position
	# chodníky, ktorými hráč chodí najčastejšie: od začiatku k rozvádzaču a k dverám von
	var start := Vector2(0, 1.8)
	var cesty: Array = []
	var pd: Dictionary = kap.get("panel", {})
	var pp := Miestnost.wpos(pd) + K.normala(str(pd.get("wall", "back"))) * 0.7
	cesty.append([start, Vector2(pp.x, pp.z)])
	if m.vychod:
		var dn: Vector3 = m.vychod.global_transform.basis.z
		var dz := dvere + Vector3(dn.x, 0, dn.z).normalized() * 0.7
		cesty.append([start, Vector2(dz.x, dz.z)])
	var naj := -INF
	var vys := Vector3(W - 0.7, 0, 1.0)
	for pas in 4:
		var kf: float = [1.0, 0.85, 0.7, 0.55][pas]
		for ix in range(-15, 16):
			for iz in range(-11, 11):
				var p := Vector3(ix * 0.25, 0, iz * 0.25)
				var stena := minf(minf(W - absf(p.x), p.z + D), 3.0 - p.z)
				if stena < 0.42 or _v_prekazke(p):
					continue
				var zle := false
				var skore := 0.0
				for b in body:
					var st: Vector3 = b[0] + b[1] * 0.7
					var d := Vector2(p.x - st.x, p.z - st.z).length()
					var r: float = float(b[2]) * kf
					if d < r:
						zle = true
						break
					skore += minf(d - r, 0.8) * 0.25
				if zle:
					continue
				var p2 := Vector2(p.x, p.z)
				for c in cesty:
					var na_ceste: Vector2 = Geometry2D.get_closest_point_to_segment(p2, c[0], c[1])
					if p2.distance_to(na_ceste) < 0.75 * kf:
						zle = true
						break
				if zle:
					continue
				var dd := Vector2(p.x - dvere.x, p.z - dvere.z).length()
				skore += 2.0 - absf(dd - 1.6) * 1.2
				skore -= absf(stena - 0.6) * 1.4
				# pri úvode ho hráč vidí pred sebou (začína pri prednej stene, pozerá dozadu)
				skore += 0.5 * clampf((1.8 - p.z) / 2.5, -1.0, 1.0)
				if skore > naj:
					naj = skore
					vys = p
		if naj > -INF:
			break
	return vys


func _v_prekazke(p: Vector3) -> bool:
	for b in hra.miestnost.pevne:
		var bb: AABB = b
		if bb.position.y > 1.75 or bb.end.y < 0.05:
			continue
		if p.x > bb.position.x - 0.32 and p.x < bb.end.x + 0.32 and p.z > bb.position.z - 0.32 and p.z < bb.end.z + 0.32:
			return true
	return false


# --- svetlo v ruke ------------------------------------------------------------------------

func _tiene() -> bool:
	return int(hra.nastavenia.get("kvalita", 2)) >= 2


func _plamen_mat() -> StandardMaterial3D:
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.albedo_color = Color(1.0, 0.78, 0.38)
	pm.emission_enabled = true
	pm.emission = Color(1.0, 0.62, 0.22)
	pm.emission_energy_multiplier = 5.0
	pm.disable_receive_shadows = true
	return pm


func _svetlo_do_ruky(druh: String) -> void:
	var ruka: Node3D = postava.find_child("RukaDrz", true, false)
	drzak = Node3D.new()
	drzak.name = "Drzane"
	ruka.add_child(drzak)
	var tien := _tiene()
	match druh:
		"svieca":
			# mosadzný svietnik s uškom, sviečka so stečeným voskom, knôt a plameň
			var mosadz := TV.kov(0xb58a3c, 0.35)
			TV.cy(drzak, 0.046, 0.04, 0.008, mosadz, Vector3(0, -0.004, 0), Vector3.ZERO, 24)
			TV.cy(drzak, 0.015, 0.018, 0.024, mosadz, Vector3(0, 0.012, 0))
			var ucho := TV.cy(drzak, 0.013, 0.013, 0.006, mosadz, Vector3(0.05, -0.002, 0), Vector3(PI / 2, 0, 0), 12)
			ucho.scale = Vector3(1.0, 1.0, 1.0)
			var vosk := StandardMaterial3D.new()
			vosk.albedo_color = Color.hex(0xf2ead4ff)
			vosk.roughness = 0.42
			vosk.subsurf_scatter_enabled = not preload("res://skripty/miestnost.gd").opengl
			vosk.subsurf_scatter_strength = 0.5
			TV.cy(drzak, 0.0105, 0.0115, 0.1, vosk, Vector3(0, 0.074, 0), Vector3.ZERO, 16)
			PST._gula(drzak, 0.0045, vosk, Vector3(0.009, 0.1, -0.004), Vector3(0.7, 2.2, 0.7), false, Vector3.ZERO, 8)
			PST._gula(drzak, 0.004, vosk, Vector3(-0.008, 0.112, 0.006), Vector3(0.7, 1.8, 0.7), false, Vector3.ZERO, 8)
			TV.cy(drzak, 0.0011, 0.0011, 0.012, TV.mat(0x15100c, 0.8), Vector3(0, 0.129, 0), Vector3.ZERO, 6)
			plamen = PST._gula(drzak, 0.0075, _plamen_mat(), Vector3(0, 0.143, 0), Vector3(1, 2.5, 1), false, Vector3.ZERO, 12)
			plamen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var o := OmniLight3D.new()
			o.light_color = Color.hex(0xffa458ff)
			o.omni_range = 3.6
			o.omni_attenuation = 1.5
			o.light_energy = 0.0
			o.shadow_enabled = tien
			o.add_to_group("tiene_od_vysokej")
			o.shadow_blur = 2.0
			o.light_size = 0.02
			o.position = Vector3(0, 0.17, -0.06)
			drzak.add_child(o)
			svetlo = o
			_energia = 0.62
		"lampas":
			# petrolejový lampáš: kovový rám, sklenený valec, plameň, drôtené ucho (visí pod rukou)
			var plech := TV.kov(0x4a4f50, 0.55)
			var hrdza := TV.mat(0x5c4a3a, 0.8)
			var l := Node3D.new()
			l.position = Vector3(0, -0.005 if _mh_drz else -0.04, 0)
			drzak.add_child(l)
			TV.cy(l, 0.012, 0.012, 0.004, plech, Vector3(0, 0.0, 0))
			var ucho := TV.cy(l, 0.065, 0.065, 0.004, plech, Vector3(0, -0.06, 0), Vector3(0, 0, PI / 2), 18)
			ucho.scale = Vector3(1, 1, 0.08)
			TV.cy(l, 0.05, 0.035, 0.035, plech, Vector3(0, -0.075, 0), Vector3.ZERO, 18)
			TV.cy(l, 0.016, 0.016, 0.02, plech, Vector3(0, -0.05, 0))
			var sklo := StandardMaterial3D.new()
			sklo.albedo_color = Color(1.0, 0.92, 0.78, 0.22)
			sklo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sklo.roughness = 0.08
			sklo.metallic_specular = 0.9
			var gl := PST._gula(l, 0.042, sklo, Vector3(0, -0.15, 0), Vector3(1, 1.45, 1), false, Vector3.ZERO, 18)
			gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4
				TV.cy(l, 0.003, 0.003, 0.15, plech, Vector3(cos(a) * 0.05, -0.15, sin(a) * 0.05), Vector3.ZERO, 6)
			TV.cy(l, 0.058, 0.062, 0.045, hrdza, Vector3(0, -0.245, 0), Vector3.ZERO, 20)
			TV.cy(l, 0.006, 0.006, 0.02, plech, Vector3(0.06, -0.235, 0), Vector3(0, 0, PI / 2), 8)
			plamen = PST._gula(l, 0.008, _plamen_mat(), Vector3(0, -0.15, 0), Vector3(1.4, 2.6, 1.4), false, Vector3.ZERO, 12)
			plamen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var o := OmniLight3D.new()
			o.light_color = Color.hex(0xffb062ff)
			o.omni_range = 4.6
			o.omni_attenuation = 1.4
			o.light_energy = 0.0
			o.shadow_enabled = tien
			o.add_to_group("tiene_od_vysokej")
			o.shadow_blur = 2.0
			o.light_size = 0.04
			o.position = Vector3(0, -0.12, -0.02)
			l.add_child(o)
			svetlo = o
			_energia = 1.25
		"baterka":
			# baterka: gumené telo, hlava s reflektorom, svetlo mieri tam, kam sa pozerá hráč
			var guma := TV.mat(0x202224, 0.6)
			TV.cy(drzak, 0.016, 0.016, 0.15, guma, Vector3(0, 0, 0.03), Vector3(PI / 2, 0, 0), 14)
			TV.cy(drzak, 0.026, 0.017, 0.045, TV.plast(0xf1d220, 0.4), Vector3(0, 0, -0.065), Vector3(PI / 2, 0, 0), 16)
			var sk := StandardMaterial3D.new()
			sk.albedo_color = Color(1, 0.97, 0.9)
			sk.emission_enabled = true
			sk.emission = Color(1, 0.96, 0.88)
			sk.emission_energy_multiplier = 3.0
			plamen = TV.cy(drzak, 0.022, 0.022, 0.003, sk, Vector3(0, 0, -0.088), Vector3(PI / 2, 0, 0), 16)
			var s := SpotLight3D.new()
			s.light_color = Color.hex(0xfff1dcff)
			s.spot_angle = 24.0
			s.spot_angle_attenuation = 1.6
			s.spot_range = 8.0
			s.spot_attenuation = 1.0
			s.light_energy = 0.0
			s.shadow_enabled = tien
			s.add_to_group("tiene_od_vysokej")
			s.position = Vector3(0, 0, -0.095)
			drzak.add_child(s)
			svetlo = s
			_energia = 3.2
		"mobil":
			# mobil s rozsvietenou bleskovkou
			var tel := TV.rb(drzak, 0.072, 0.148, 0.009, 0.008, TV.mat(0x17181b, 0.25), Vector3(0, 0.05, 0))
			tel.rotation.x = -PI / 2 + 0.35
			if _mh_drz:
				# telefón leží v dlani: obrazovka k tvári (+Z), bleskovka na zadnej strane hore
				tel.rotation.x = 0.0
				tel.position = Vector3(0, 0.03, 0)
				var obr := StandardMaterial3D.new()
				obr.albedo_color = Color(0.02, 0.025, 0.03)
				obr.emission_enabled = true
				obr.emission = Color(0.25, 0.42, 0.6)
				obr.emission_energy_multiplier = 0.7
				_obrazovka = TV.rb(drzak, 0.064, 0.134, 0.001, 0.004, obr, Vector3(0, 0.03, 0.005))
			var led := StandardMaterial3D.new()
			led.albedo_color = Color(1, 1, 1)
			led.emission_enabled = true
			led.emission = Color(0.92, 0.96, 1.0)
			led.emission_energy_multiplier = 4.0
			plamen = PST._gula(drzak, 0.0035, led, Vector3(0.022, 0.09, -0.006) if _mh_drz else Vector3(0.022, 0.06, -0.03), Vector3.ONE, false, Vector3.ZERO, 8)
			var s := SpotLight3D.new()
			s.light_color = Color.hex(0xeef3ffff)
			s.spot_angle = 48.0
			s.spot_angle_attenuation = 1.2
			s.spot_range = 5.0
			s.spot_attenuation = 1.4
			s.light_energy = 0.0
			s.shadow_enabled = tien
			s.add_to_group("tiene_od_vysokej")
			s.position = Vector3(0.022, 0.09, -0.012) if _mh_drz else Vector3(0.02, 0.06, -0.04)
			drzak.add_child(s)
			svetlo = s
			_energia = 1.5


## Kapitola začala už so svetlom (obnovená rozohraná hra): vec je odložená.
func _odloz_hned() -> void:
	svetlo_zapnute = false
	if svetlo:
		svetlo.light_energy = 0.0
		svetlo.visible = false
	if plamen:
		plamen.visible = false
	if drzak == null:
		return
	if drzi in ["svieca", "lampas"]:
		_poloz_na_zem(true)
	else:
		_do_vrecka()


## Baterka alebo telefón: schová do vrecka, ruka je zas voľná.
func _do_vrecka() -> void:
	_v_ruke = false
	drzak.visible = false
	_pusti_ruku()


func _pusti_ruku() -> void:
	if _mh_drz and postava.has_meta("mh"):
		(postava.get_meta("mh") as Dictionary)["drz"] = {}
	_mh_drz = false


## Sviečku či lampáš položí na zem vedľa seba (zostane tam stáť).
func _poloz_na_zem(hned := false) -> void:
	if not _v_ruke:
		return
	_v_ruke = false
	var vys := 0.273 if drzi == "lampas" and _mh_drz else (0.308 if drzi == "lampas" else 0.009)
	var p: Vector3 = drzak.global_position if drzak.is_inside_tree() and not hned else Vector3.INF
	if p == Vector3.INF or Vector2(p.x - global_position.x, p.z - global_position.z).length() > 0.9:
		# vedľa ľavej nohy
		p = global_position + Vector3(-cos(_yaw), 0, sin(_yaw)) * 0.4 + Vector3(-sin(_yaw), 0, -cos(_yaw)) * 0.14
		p.y = global_position.y + vys
	drzak.get_parent().remove_child(drzak)
	drzak.top_level = false
	add_child(drzak)
	drzak.global_transform = Transform3D(Basis(Vector3.UP, _yaw), p)
	_pusti_ruku()
	if hned:
		return
	var tw := create_tween()
	# postaví ju kúsok nabok od topánky
	var bok := global_position + Vector3(-cos(_yaw), 0, sin(_yaw)) * 0.4 + Vector3(-sin(_yaw), 0, -cos(_yaw)) * 0.14
	tw.tween_property(drzak, "global_position", Vector3(bok.x, global_position.y + vys, bok.z), 0.28).set_ease(Tween.EASE_IN)


## Izba už svieti (obnovená rozohraná kapitola): svetlo má odložené a nereaguje.
func uz_svieti() -> void:
	_rozsvietene = true
	_drz_s = 0.0
	_postoj_s = 1.0
	_odloz_hned()


## Zhasne svoje svetlo (sviečku sfúkne, baterku vypne, mobil schová, lampáš stiahne).
func _zhasni_svoje() -> void:
	if not svetlo_zapnute:
		return
	svetlo_zapnute = false
	var tw := create_tween()
	match drzi:
		"svieca":
			# sfúkne: plameň sa prikrčí a zmizne, zostane tenký dym
			tw.tween_property(plamen, "scale", Vector3(1.6, 0.4, 1.6), 0.12)
			tw.parallel().tween_property(svetlo, "light_energy", 0.0, 0.18)
			tw.tween_callback(func(): plamen.visible = false)
			_dym(plamen.global_position)
		"lampas":
			tw.tween_property(svetlo, "light_energy", 0.0, 1.4)
			tw.parallel().tween_property(plamen, "scale", Vector3(0.4, 0.5, 0.4), 1.4)
			tw.tween_callback(func(): plamen.visible = false)
		_:
			hra.zv.hraj("cvak", -16.0, 1.4)
			svetlo.light_energy = 0.0
			plamen.visible = false
	tw.tween_callback(func(): svetlo.visible = false)
	if drzi in ["svieca", "lampas"]:
		tw.tween_interval(0.7 if drzi == "svieca" else 0.1)
		tw.tween_callback(func(): _odklada = 0.0)


## Tenký dym zo sfúknutej sviečky.
func _dym(p: Vector3) -> void:
	# mäkký obláčik: kruhový prechod do stratena (nie ostrý štvorec)
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	gr.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 32
	gt.height = 32
	var dm := StandardMaterial3D.new()
	dm.albedo_texture = gt
	dm.albedo_color = Color(0.72, 0.73, 0.76, 0.0)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.billboard_keep_scale = true
	for i in 16:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.022, 0.03)
		q.mesh = qm
		q.material_override = dm.duplicate()
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hra.miestnost.add_child(q)
		q.global_position = p + Vector3(0, 0.004, 0)
		var tw := q.create_tween()
		tw.tween_interval(i * 0.07)
		tw.tween_callback(func(): (q.material_override as StandardMaterial3D).albedo_color.a = 0.32)
		# stúpa v tenkom vlnitom pramienku
		var vl := float(i) * 0.55
		tw.tween_property(q, "global_position", p + Vector3(sin(vl) * 0.012, 0.12, cos(vl) * 0.01), 0.6)
		tw.parallel().tween_property(q, "scale", Vector3.ONE * 1.9, 0.6)
		tw.tween_property(q, "global_position", p + Vector3(sin(vl + 1.4) * 0.045, 0.36 + i * 0.012, cos(vl + 1.1) * 0.035), 1.3)
		tw.parallel().tween_property(q, "scale", Vector3.ONE * 4.6, 1.3)
		tw.parallel().tween_property(q.material_override, "albedo_color:a", 0.0, 1.3)
		tw.tween_callback(q.queue_free)


# --- udalosti z hry -----------------------------------------------------------------------

## Rečník v dialógu: keď hovorí on, rozpráva aj rukami a ústami.
func hovor(ano: bool, dlzka := 0) -> void:
	if ano:
		_hovor_do = _cas + clampf(dlzka * 0.055, 1.2, 7.0)
	else:
		_hovor_do = minf(_hovor_do, _cas + 0.2)


## Iskry, rana alebo skrat: zľakne sa, pozrie tam a pokrúti hlavou.
func zlakni(bod: Vector3) -> void:
	if global_position.distance_to(bod) > 8.0 or str(postava.get_meta("ukon", "")) != "":
		return
	PST.ukon(postava, "zlakne")
	_pozri(bod, 1.6)
	_krut_do = _cas + 1.9


## Zvon na veži sa rozozvučal: chvíľu si zapcháva uši.
func zakry_usi(bod: Vector3) -> void:
	if _raduje or str(postava.get_meta("ukon", "")) != "":
		return
	PST.ukon(postava, "usi")
	_pozri(bod, 2.0)


## Svetlo v izbe sa zaplo alebo zhaslo.
func rozsvietilo(ano: bool, bod: Vector3) -> void:
	if not ano or _rozsvietene:
		return
	if _cas - _vznik < 0.6:
		uz_svieti()   # obnovená kapitola – svietilo už predtým
		return
	_rozsvietene = true
	_pozri(bod, 2.4)
	# časovače patria zákazníkovi – keď zmizne (koniec kapitoly), zmiznú s ním
	var tw := create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(func():
		if not _raduje and kto in ["h", "g", "j", "a"] and str(postava.get_meta("ukon", "")) == "":
			PST.ukon(postava, "ukaz"))
	tw.tween_interval(0.85)
	tw.tween_callback(_zhasni_svoje)


## Veta, keď sa mu elektrikár prihovorí.
func veta(uloha: int, po_zasahu: bool) -> String:
	_prihovorov += 1
	if po_zasahu:
		return VETA_ZASAH
	if uloha < 0:
		return VETA_HOTOVO
	if _prihovorov == 1 or randf() < 0.25:
		return VETY_SVOJE.get(kto, VETY_ULOH[0])
	if uloha >= VETY_ULOH.size() - 1 and preload("res://skripty/porucha.gd").ma_ine(hra):
		return VETA_SKUS
	return VETY_ULOH[clampi(uloha, 0, VETY_ULOH.size() - 1)]


## Záverečná oslava: sleduje ohňostroj (otočí sa za každým rozprskom, deti poskakujú, ostatní
## tlieskajú a ukazujú), po ňom sa rozlúči ako pred domom.
func oslava(oh) -> void:
	_oh = oh


func _sleduj_ohnostroj() -> void:
	if not is_instance_valid(_oh):
		_oh = null
		_oh_bod = Vector3.INF
		rozlucka()
		return
	if not _oh._spustene:
		return   # ešte sa nezačal (príhovor)
	if _oh._posledny_cas != _oh_cas:
		_oh_cas = _oh._posledny_cas
		_oh_bod = _oh.posledny_vybuch
		if str(postava.get_meta("ukon", "")) == "" and randf() < (0.45 if vz.get("dieta", false) else 0.16):
			var r := randf()
			var u := "radost" if vz.get("dieta", false) and r < 0.6 else ("ukaz" if r < 0.35 else "tlieskaj")
			if str(vz.get("postoj", "")) == "barle":
				return
			var tw := create_tween()
			tw.tween_interval(randf_range(0.1, 0.5))
			tw.tween_callback(func():
				PST.ukon(postava, u)
				if u == "tlieskaj":
					_tlesk_t = 0.0)
	elif _oh_bod == Vector3.INF:
		# pred prvou raketou sa pozerajú tam, odkiaľ budú lietať
		_oh_bod = Vector3(_oh.odpal.get_center().x, 18.0, _oh.odpal.get_center().y)


## Barle a sadra (majster Ondrej).
func _barle() -> void:
	var u: Node3D = postava.find_child("Panva", true, false)
	var hlinik := TV.kov(0xb9c0c6, 0.3)
	var guma := TV.mat(0x1d1e20, 0.7)
	var mh: bool = postava.has_meta("mh")
	_barly = []
	for s in [-1.0, 1.0]:
		# barla je samostatný uzol so stredom v rukoväti – pri realistickej postave ide za päsťou
		var b := Node3D.new()
		b.name = "Barla"
		var spodok := Vector3(s * 0.07, -0.89, -0.1)
		var drzadlo := Vector3.ZERO
		var objimka := Vector3(s * -0.02, 0.19, 0.08)
		if mh:
			add_child(b)
		else:
			u.add_child(b)
			b.position = Vector3(s * 0.29, -0.05, -0.1)
		_rurka(b, spodok, drzadlo, 0.012, hlinik)
		TV.cy(b, 0.016, 0.016, 0.04, guma, spodok + Vector3(0, 0.015, 0))
		var rd := TV.cy(b, 0.0145, 0.0145, 0.115, guma, Vector3(0, 0.0, -0.035), Vector3(PI / 2, 0, 0), 12)
		rd.name = "Drzadlo"
		# horná časť s objímkou ide pozdĺž predlaktia (os Y)
		var h := Node3D.new()
		h.name = "Horna"
		b.add_child(h)
		if not mh:
			h.basis = _os_y(objimka.normalized())
		_rurka(h, Vector3.ZERO, Vector3(0, 0.06, 0.05), 0.011, hlinik)
		_rurka(h, Vector3(0, 0.06, 0.05), Vector3(0, 0.2, 0.052), 0.011, hlinik)
		var pl := TV.plast(0x3a5fa8, 0.4)
		TV.rb(h, 0.09, 0.05, 0.014, 0.006, pl, Vector3(0, 0.2, 0.045))
		for bk in [-1.0, 1.0]:
			TV.rb(h, 0.012, 0.05, 0.075, 0.005, pl, Vector3(bk * 0.046, 0.2, 0.012))
		_barly.append(b)
	# sadra na pravej nohe (holeň aj chodidlo)
	var kol: Node3D = postava.find_child("NohaP", true, false).get_node("Koleno")
	var sadra := TV.mat(0xf3f1ec, 0.92)
	_sadra = Node3D.new()
	_sadra.name = "Sadra"
	kol.add_child(_sadra)
	if mh:
		# kužeľovitá rúrka od kolena po členok, zaoblené okraje, chodidlo a prsty von
		TV.cy(_sadra, 0.096, 0.068, 0.4, sadra, Vector3(0, -0.18, 0), Vector3.ZERO, 28)
		PST._gula(_sadra, 0.07, sadra, Vector3(0, -0.385, 0.005), Vector3(1.0, 0.95, 1.05), false, Vector3.ZERO, 24)
		PST._gula(_sadra, 0.062, sadra, Vector3(0, -0.405, -0.085), Vector3(0.9, 0.72, 1.75), false, Vector3.ZERO, 24)
		var koza := StandardMaterial3D.new()
		koza.albedo_color = Color.hex(0xca9472ff)
		koza.roughness = 0.6
		for i in 5:
			var rr: float = [0.0155, 0.0115, 0.011, 0.0105, 0.0095][i]
			PST._gula(_sadra, rr, koza, Vector3(-0.026 + i * 0.0135, -0.412, -0.192 + absf(i - 0.8) * 0.007), Vector3(1, 0.9, 1.5), false, Vector3.ZERO, 12)
	else:
		TV.cy(_sadra, 0.075, 0.068, 0.34, sadra, Vector3(0, -0.2, 0))
		TV.rb(_sadra, 0.115, 0.11, 0.27, 0.04, sadra, Vector3(0, -0.385, -0.035))


## Báza s osou Y v danom smere a osou Z čo najviac dozadu.
static func _os_y(y: Vector3, z := Vector3(0, 0, 1)) -> Basis:
	var x := y.cross(z).normalized()
	return Basis(x, y, x.cross(y).normalized())


## Barle idú za päsťami a stoja na zemi, sadra sedí na skutočnej holeni modelu.
func _barle_poloha() -> void:
	var d: Dictionary = postava.get_meta("mh")
	var sk: Skeleton3D = d["sk"]
	if not sk.is_inside_tree():
		return
	for i in 2:
		var b: Node3D = _barly[i]
		var p := MHP.past_bod(postava, "_l" if i == 0 else "_r")
		var vys := maxf(p.y - global_position.y, 0.3)
		b.global_transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis.from_scale(Vector3(1, vys / 0.895, 1)), p)
		# objímka na predlaktí: od päste k lakťu
		var laket := sk.global_transform * sk.get_bone_global_pose(d["b"]["lowerarm_l" if i == 0 else "lowerarm_r"]).origin
		var hn: Node3D = b.get_node("Horna")
		hn.global_transform = Transform3D(_os_y((laket - p).normalized(), Vector3(sin(_yaw), 0, cos(_yaw))), p)
	var kol: Node3D = _sadra.get_parent()
	var koleno := sk.global_transform * sk.get_bone_global_pose(d["b"]["calf_r"]).origin
	_sadra.position = kol.global_transform.affine_inverse() * koleno


func _rurka(r: Node3D, a: Vector3, b: Vector3, hr: float, m: Material) -> void:
	var c := TV.cy(r, hr, hr, a.distance_to(b), m, (a + b) * 0.5, Vector3.ZERO, 10)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	c.basis = Basis(x, y, x.cross(y).normalized())


## Po zákazke stojí pred svojím domom a máva elektrikárovi, kým neodíde ďalej.
func rozlucka() -> void:
	_rozlucka = true
	_rozlucka_t = 0.0
	_mavol = 0.9


func _mavanie(dt: float) -> void:
	_rozlucka_t += dt
	var hrac = hra.hrac
	var dist := 99.0
	var vidi := false
	if hrac and is_instance_valid(hrac) and hrac.kamera:
		dist = hrac.global_position.distance_to(global_position)
		vidi = hrac.kamera.is_position_in_frustum(global_position + Vector3(0, 1.0, 0))
	_mavol -= dt
	if _mavol <= 0.0 and dist < 22.0 and str(postava.get_meta("ukon", "")) == "":
		PST.ukon(postava, "zamavaj")
		_mavol = randf_range(3.2, 5.5) if _rozlucka_t < 20.0 else randf_range(7.0, 11.0)
	# keď elektrikár odíde (a nepozerá sa), vráti sa domov
	if not vidi and (dist > 26.0 or (_rozlucka_t > 50.0 and dist > 9.0)):
		if hra.klient == self:
			hra.klient = null
		queue_free()


## Hotovo – zatlieska (a gazda či veliteľ zdvihnú ruky).
func raduj() -> void:
	if _raduje:
		return
	_raduje = true
	var tw := create_tween()
	# najprv odloží sviečku či lampáš, potom tlieska oboma rukami
	tw.tween_interval(4.4 if _v_ruke and drzi in ["svieca", "lampas"] else 1.6)
	tw.tween_callback(func():
		PST.ukon(postava, "radost" if kto in ["p", "j"] else "tlieskaj")
		_tlesk_t = 0.0)


func _pozri(bod: Vector3, cas: float) -> void:
	_pozri_bod = bod
	_pozri_do = _cas + cas


# --- animácia -------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if hra == null or not is_instance_valid(postava):
		return
	_nazbierane += dt
	if _vec_neskor > 0.0:
		if drzak and _v_ruke:
			_drzak_poloha(_vec_neskor)
		_vec_neskor = 0.0
	_v_pokoji = _kludny()
	if _v_pokoji and not TIENE_LISTIA.kludovy_takt(self):
		return
	var d := minf(_nazbierane, 0.05)
	_nazbierane = 0.0
	_animuj(d)


## Keď len stojí a dýcha, stačí mu 30 krokov za sekundu: každý jeho pohyb znamená nové tiene celej izby od všetkých svetiel.
const TIENE_LISTIA := preload("res://skripty/tiene_listia.gd")
var _nazbierane := 0.0
var _v_pokoji := false
var _vec_neskor := 0.0     # v pokoji sa vec v ruke (aj s jej svetlom) pohne až v ďalšej snímke, naraz s telom – inak by sa tiene kreslili dvakrát
var _hl_chyba := 1.0       # ako ďaleko je hlava od toho, kam sa má pozerať
var _luc_chyba := 1.0      # a lúč baterky od toho, kam má svietiť


func _kludny() -> bool:
	return _blizko == _blizko_ciel and _cas > maxf(_hovor_do, _krut_do) and _hovor_s <= 0.0 and _odklada < 0.0 and not _otaca and _tlesk_t < 0.0 and not _rozlucka \
		and _oh == null and _ukon_w >= 1.0 and _hl_chyba < 0.02 and _luc_chyba < 0.02 and str(postava.get_meta("ukon", "")) == "" \
		and (_drz_s <= 0.0 or _drz_s >= 1.0) and (_postoj_s <= 0.0 or _postoj_s >= 1.0)


var _blizko := 0.0         # 1 = hráč stojí tesne pri ňom
var _blizko_ciel := 0.0


func _animuj(dt: float) -> void:
	_cas += dt
	var u = postava.get_meta("uzly") if postava.has_meta("uzly") else null
	# kam sa pozerá: na hráča, alebo krátko na to, čo sa stalo
	var ciel: Vector3 = global_position + Vector3(0, 1.6, 0) + Vector3(-sin(_yaw), 0, -cos(_yaw)) * 2.0
	var hrac = hra.hrac
	if hrac and is_instance_valid(hrac) and hrac.kamera:
		ciel = hrac.kamera.global_position
		if POZY_ZBLIZKA.has(drzi):
			# (hranice sa líšia, aby ruka nekmitala, keď hráč stojí práve na nich)
			var vz_h := Vector2(ciel.x - global_position.x, ciel.z - global_position.z).length()
			_blizko_ciel = 1.0 if vz_h < (1.15 if _blizko_ciel > 0.0 else 0.95) else 0.0
			_blizko = move_toward(_blizko, _blizko_ciel, dt * 2.2)
	if _oh != null:
		_sleduj_ohnostroj()
		if _oh_bod != Vector3.INF:
			ciel = _oh_bod
	if _pozri_bod != null and _cas < _pozri_do:
		ciel = _pozri_bod
	elif _bok_bod != null and _cas < _bok_do:
		ciel = _bok_bod
	else:
		# občas krátko pozrie inam (na prácu, do kúta) – nestojí ako socha
		_dalsi_pohlad -= dt
		if _dalsi_pohlad <= 0.0:
			_dalsi_pohlad = randf_range(5.0, 11.0)
			if hrac and randf() < 0.55:
				var bok := Vector3(randf_range(-1.5, 1.5), randf_range(-0.6, 0.4), randf_range(-1.5, 1.5))
				_bok_bod = global_position + Vector3(0, 1.5, 0) + Vector3(-sin(_yaw), 0, -cos(_yaw)) * 2.0 + bok
				_bok_do = _cas + randf_range(1.2, 2.2)
	var d := ciel - global_position
	var chce := atan2(-d.x, -d.z)
	var rozdiel := wrapf(chce - _yaw, -PI, PI)
	var rychlost := 0.0
	if staticky:
		rozdiel = 0.0
	var barle := str(vz.get("postoj", "")) == "barle"
	if absf(rozdiel) > 0.95 or (_otaca and absf(rozdiel) > 0.12):
		_otaca = true
		_yaw += clampf(rozdiel, -(0.8 if barle else 1.9) * dt, (0.8 if barle else 1.9) * dt)
		rychlost = 0.0 if barle else 0.75
	else:
		_otaca = false
	postava.rotation.y = _yaw
	var oko: Vector3 = (hlava.global_position if hlava else global_position + Vector3(0, 1.6, 0)) + Vector3(0, 0.1, 0)
	var dv := ciel - oko
	var sklon := atan2(dv.y, Vector2(dv.x, dv.z).length())
	if u != null:
		# natočenie predlaktí z minulej snímky by sa pri úkone (tlieskanie, ukázanie) nahromadilo
		for un in ["RukaL", "RukaP", "LaketL", "LaketP"]:
			u[un].rotation.y = 0.0
	# pokladanie sviečky či lampáša: čupne si, položí a vstane
	var cup := 0.0
	if _odklada >= 0.0:
		_odklada += dt
		cup = 0.95 if _odklada < 0.95 else 0.0
		if _odklada > 0.95 and _v_ruke:
			_poloz_na_zem()
		if _odklada > 2.0:
			_odklada = -1.0
	PST.animuj(postava, dt, rychlost, false, clampf(sklon / 0.7, -0.75, 0.75), cup)
	if u == null:
		u = postava.get_meta("uzly")
	# hlava sa natočí k cieľu (zvyšok otočenia preberie trup)
	var hy := clampf(wrapf(chce - _yaw, -PI, PI), -1.1, 1.1)
	_hl_yaw = lerp_angle(_hl_yaw, hy * 0.78, minf(1.0, dt * 5.0))
	var krut := 0.0
	if _cas < _krut_do and _cas > _krut_do - 1.0:
		krut = sin((_cas - _krut_do) * 17.0) * 0.2 * clampf((_krut_do - _cas) / 0.5, 0.0, 1.0)
	u["Hlava"].rotation.y = _hl_yaw + krut
	_hl_pitch = lerp_angle(_hl_pitch, clampf(sklon, -0.55, 0.6), minf(1.0, dt * 6.0))
	_hl_chyba = absf(_hl_yaw - hy * 0.78) + absf(_hl_pitch - clampf(sklon, -0.55, 0.6))
	u["Trup"].rotation.y += hy * 0.18
	# reč: ruky, kývanie hlavou, ústa
	var hovori := _cas < _hovor_do
	_hovor_s = move_toward(_hovor_s, 1.0 if hovori else 0.0, dt * 3.0)
	var hs := smoothstep(0.0, 1.0, _hovor_s)
	# svetlo v ruke: zdvihnuté, kým svieti
	var drzim: bool = svetlo_zapnute or (_v_ruke and drzi in ["svieca", "lampas"])
	_drz_s = move_toward(_drz_s, 1.0 if drzim else 0.0, dt * 1.3)
	_postoj_s = move_toward(_postoj_s, 0.0 if drzim or _odklada >= 0.0 else 1.0, dt * 0.9)
	if _v_ruke and not drzim and _drz_s < 0.12:
		_do_vrecka()
	var ukon_bezi := str(postava.get_meta("ukon", "")) != ""
	_ukon_w = move_toward(_ukon_w, 0.0 if ukon_bezi else 1.0, dt * (8.0 if ukon_bezi else 3.0))
	var w_ukon := smoothstep(0.0, 1.0, _ukon_w)
	var postoj: String = str(vz.get("postoj", "vpredu"))
	var t := _cas
	var mh_ruky: bool = postava.has_meta("mh") and (postava.get_meta("mh") as Dictionary).has("postoj")
	for s in [-1.0, 1.0]:
		var r: Node3D = u["RukaL"] if s < 0 else u["RukaP"]
		var l: Node3D = u["LaketL"] if s < 0 else u["LaketP"]
		var ciel_p: Array = POZY["volne"]
		var w := 0.0
		if s < 0 and drzi != "" and _drz_s > 0.001:
			ciel_p = POZY_MH.get(drzi, POZY[drzi]) if _mh_drz else POZY[drzi]
			w = smoothstep(0.0, 1.0, _drz_s)
			if _blizko > 0.0:
				var wb := smoothstep(0.0, 1.0, _blizko)
				var zb: Array = POZY_ZBLIZKA[drzi]
				ciel_p = range(4).map(func(q): return lerpf(ciel_p[q], zb[q], wb))
			if _odklada >= 0.0:
				var wo := smoothstep(0.0, 0.7, _odklada)
				ciel_p = [lerpf(ciel_p[0], POZY["poloz"][0], wo), lerpf(ciel_p[1], POZY["poloz"][1], wo),
					lerpf(ciel_p[2], POZY["poloz"][2], wo), lerpf(ciel_p[3], POZY["poloz"][3], wo)]
		elif _postoj_s > 0.001:
			ciel_p = POZY_MH.get(postoj, POZY[postoj]) if mh_ruky else POZY[postoj]
			if mh_ruky and postoj == "vpredu" and s > 0:
				ciel_p = [ciel_p[0] + 0.07, ciel_p[1], ciel_p[2] + 0.02, ciel_p[3] - 0.02]   # pravá leží cez ľavú
			w = smoothstep(0.0, 1.0, _postoj_s)
		# pri reči sa ruky uvoľnia a gestikulujú (ľavá, len keď nedrží svetlo)
		var gest_w := hs * (1.0 if s > 0 else (0.0 if (drzi != "" and _drz_s > 0.3) else 0.55))
		var gest: Array = [0.3 + 0.17 * sin(t * 2.1 + (0.0 if s > 0 else 2.0)) + 0.05 * sin(t * 4.7 + 1.0),
			-0.06 - 0.08 * (0.5 + 0.5 * sin(t * 1.3 + (0.0 if s > 0 else 1.1))),
			1.05 + 0.3 * sin(t * 2.1 + 0.7 + (0.0 if s > 0 else 1.6)),
			0.25]
		var px := lerpf(float(ciel_p[0]), float(gest[0]), gest_w)
		var pz := lerpf(float(ciel_p[1]), float(gest[1]), gest_w)
		var plx := lerpf(float(ciel_p[2]), float(gest[2]), gest_w)
		var ply := lerpf(float(ciel_p[3]), float(gest[3]), gest_w)
		var ww := maxf(w, gest_w) * w_ukon
		if mh_ruky:
			# natočenie dlaní podľa postoja: kým nedrží svetlo, negestikuluje a nerobí úkon
			var wp := smoothstep(0.0, 1.0, _postoj_s) * w_ukon * (1.0 - clampf(gest_w * 1.3, 0.0, 1.0))
			if s < 0 and drzi != "" and _drz_s > 0.001:
				wp = 0.0
			if postoj == "barle":
				wp = 1.0
			postava.get_meta("mh")["postoj"]["ruky"]["_l" if s < 0 else "_r"]["w"] = wp
		var z_zaklad: float = r.rotation.z if ukon_bezi else s * 0.06
		r.rotation.x = lerpf(r.rotation.x, px, ww)
		r.rotation.z = lerpf(z_zaklad, -s * pz, ww)
		l.rotation.x = lerpf(l.rotation.x, plx, ww)
		l.rotation.y = lerpf(l.rotation.y if ukon_bezi else 0.0, -s * ply, ww)
	u["Hlava"].rotation.x = _hl_pitch + (0.035 * sin(t * 5.6) + 0.02 * sin(t * 2.3)) * hs
	if barle:
		# pravá noha v sadre je pokrčená, nestúpa na ňu
		u["NohaP"].rotation.x = 0.2
		u["KolenoP"].rotation.x = -0.7
	u["Hlava"].rotation.z = 0.05 * sin(t * 1.1) * hs
	u["Trup"].rotation.y += 0.04 * sin(t * 1.6) * hs
	var pera = hlava.get_meta("pera") if hlava and hlava.has_meta("pera") else null
	var usta = hlava.get_meta("usta") if hlava and hlava.has_meta("usta") else null
	var otv := 0.0
	if hs > 0.01:
		otv = clampf(0.5 + 0.5 * sin(t * 13.0) * sin(t * 4.1 + 0.6) + 0.25 * sin(t * 21.0), 0.0, 1.0) * hs
	if pera:
		pera.position = _pera0 + Vector3(0, -0.0055 * otv, 0.0006 * otv)
	if usta:
		usta.scale = Vector3(0.12 + 0.95 * otv, 1.0, 0.5)
	postava.set_meta("mh_usta", otv)
	if _tlesk_t >= 0.0:
		_tleskanie(dt)
	if mh_ruky:
		var wt := (1.0 - w_ukon) if str(postava.get_meta("ukon", "")) == "tlieskaj" else 0.0
		for x in ["_l", "_r"]:
			postava.get_meta("mh")["tlesk"]["ruky"][x]["w"] = wt
	if _rozlucka:
		_mavanie(dt)
	# realistická postava: preniesť konečnú pózu (aj gestá a mávanie) na kosti, potom svetlo do dlane
	if postava.has_meta("mh"):
		if _mh_drz:
			var drz: Dictionary = (postava.get_meta("mh") as Dictionary)["drz"]
			if not drz.is_empty():
				drz["w"] = smoothstep(0.0, 1.0, _drz_s)
				if drzi in ["baterka", "mobil"] and _ciel_luca != Vector3.ZERO and drzak.is_inside_tree():
					# ruka sa natočí za lúčom: baterka palcom k cieľu, telefón obrazovkou od neho
					var lu := (_ciel_luca - drzak.global_position).normalized()
					lu = (postava.global_transform.basis.inverse() * lu).normalized()
					lu.y = clampf(lu.y, -0.75, 0.6)
					lu.z = minf(lu.z, -0.25)
					drz["ruky"]["_l"]["ciel"] = (lu if drzi == "baterka" else -lu).normalized()
		MHP.prenes(postava)
		if _barly.size() == 2:
			_barle_poloha()
	# svetlo v ruke: sviečka a lampáš stoja zvisle, baterka a mobil mieria
	_luc_chyba = 0.0
	if drzak and _v_ruke:
		if _v_pokoji:
			_vec_neskor = dt
		else:
			_drzak_poloha(dt)
	elif svetlo:
		svetlo.light_energy = 0.0


func _drzak_poloha(dt: float) -> void:
	# vec má vlastnú polohu v svete (top_level), aby sa nehýbala skôr než telo; drží sa dlane
	var ruka := drzak.get_parent() as Node3D
	if not drzak.top_level:
		drzak.top_level = true
	var gt := Transform3D(drzak.global_transform.basis, ruka.global_position)
	match drzi:
		"svieca", "lampas":
			var kyv := Vector3.ZERO
			if drzi == "lampas":
				kyv = Vector3(sin(_cas * 1.9) * 0.05, 0, sin(_cas * 1.3 + 0.6) * 0.04)
			drzak.global_transform = Transform3D(Basis.from_euler(Vector3(kyv.x, _yaw, kyv.z)), gt.origin)
		"baterka", "mobil":
			var ciel := _ciel_svetla()
			_ciel_luca = _ciel_luca.lerp(ciel, minf(1.0, dt * 2.2)) if _ciel_luca != Vector3.ZERO else ciel
			_luc_chyba = _ciel_luca.distance_to(ciel)
			var smer := (_ciel_luca - gt.origin)
			if smer.length() > 0.05:
				var sn := smer.normalized()
				var bl := Basis.looking_at(sn, Vector3.UP if absf(sn.y) < 0.97 else Vector3.FORWARD)
				if drzi == "mobil" and _mh_drz:
					# telefón je pevne v dlani, mieri len svetlo bleskovky
					drzak.global_transform = Transform3D(MHP.dlan_svet(postava), gt.origin)
					svetlo.global_transform = Transform3D(bl, svetlo.global_position)
				else:
					drzak.global_transform = Transform3D(bl, gt.origin)
	if svetlo and svetlo_zapnute:
		# plameň sa chveje, svetlo jemne pulzuje
		var chvej := 1.0
		if drzi in ["svieca", "lampas"]:
			chvej = 0.88 + 0.07 * sin(_cas * 23.0) + 0.05 * sin(_cas * 37.0 + 1.3) + randf_range(-0.03, 0.03)
			if plamen:
				plamen.scale = Vector3(1.0, 2.5, 1.0) * Vector3(1.0, chvej, 1.0) * (1.4 if drzi == "lampas" else 1.0)
		svetlo.light_energy = lerpf(svetlo.light_energy, _energia * chvej * _drz_s, minf(1.0, dt * 12.0))


## Kam svieti baterkou: tam, kam sa pozerá hráč (ak je to pred zákazníkom), inak pred seba.
func _ciel_svetla() -> Vector3:
	var pred := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var vlastny := global_position + pred * 1.6 + Vector3(0, 0.05, 0)
	var hrac = hra.hrac
	if hrac == null or not is_instance_valid(hrac) or hrac.kamera == null:
		return vlastny
	var o: Vector3 = hrac.kamera.global_position
	var sm: Vector3 = -hrac.kamera.global_transform.basis.z
	var t := 12.0
	for os in 3:
		var v: float = sm[os]
		if absf(v) < 0.0001:
			continue
		var hr: Array = [[-Miestnost.W, Miestnost.W], [0.0, Miestnost.H], [-Miestnost.D, 3.0]][os]
		for hh in hr:
			var tt: float = (float(hh) - o[os]) / v
			if tt > 0.05 and tt < t:
				t = tt
	var bod := o + sm * t
	var k_bodu := bod - global_position
	k_bodu.y = 0
	if k_bodu.length() < 0.5 or pred.dot(k_bodu.normalized()) < 0.35:
		return vlastny
	return bod


func _tleskanie(dt: float) -> void:
	var t0 := _tlesk_t
	_tlesk_t += dt
	if str(postava.get_meta("ukon", "")) != "tlieskaj":
		if _tlesk_t > 0.3:
			_tlesk_t = -1.0
		return
	# tlesk vždy, keď sa dlane stretnú (|sin| = 1)
	var f := 2.3 * 2.0
	var k0 := floorf(t0 * f + 0.5)
	var k1 := floorf(_tlesk_t * f + 0.5)
	if k1 > k0 and _tlesk_t > 0.35 and _tlesk_t < 2.1:
		_zvuk.stream = _zvuk_tlesku()
		_zvuk.pitch_scale = randf_range(0.9, 1.15)
		_zvuk.volume_db = -6.0
		_zvuk.play()


static var _tlesk: AudioStreamWAV


## Krátky tlesk dlaní (šum s rýchlym doznením).
static func _zvuk_tlesku() -> AudioStreamWAV:
	if _tlesk:
		return _tlesk
	var rate := 22050
	var n := int(rate * 0.08)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / rate
		var obal := exp(-t * 60.0) * (1.0 - exp(-t * 3000.0))
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.6
		lp2 += (lp - lp2) * 0.35
		var smp := (lp - lp2 * 0.6) * obal * 1.6
		data.encode_s16(i * 2, int(clampf(smp, -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = data
	_tlesk = s
	return s
