extends RefCounted
## Načítavanie textúr a modelov z priečinka „balik“ (rovnaké balíky ako v súčasnej hre).
## Súbory sa čítajú priamo z disku, takže sa dajú aktualizovať bez nového vydania hry.

const KOMP := preload("res://skripty/kompresor.gd")
const SKLAD_TEXTUR := "user://sklad/textury"
const SKLAD_MODELOV := "user://sklad/modely"
const STARE_SKLADY := ["user://textury_cache", "user://modely_cache"]   # do verzie 1.139, s neskomprimovanými textúrami

static var _koren := ""
static var _tex := {}
static var _mat := {}
static var _mdl := {}
static var _mdl_gen := {}      # model → „generácia“ scény, v ktorej sa naposledy použil
static var _generacia := 0

## Fotografické povrchy miestností: druh -> [balík, veľkosť dlaždice v metroch, farbiť farbou steny]
const FOTO := {
	"plaster": ["painted_plaster_wall", 2.0, true],
	"concrete": ["concrete_floor_worn_001", 3.0, false],
	"brick": ["red_brick_03", 1.0, false],
	"stone": ["rustic_stone_wall_02", 1.5, false],
	"planks": ["weathered_brown_planks", 1.8, false],
	"wood": ["wood_floor", 1.7, false],
	"parquet": ["laminate_floor_02", 1.7, false],
	"tile": ["large_floor_tiles_02", 1.5, true],
	"wtile": ["large_floor_tiles_02", 1.1, true],
	"lino": ["linoleum_brown", 2.0, false],
	"grass": ["leafy_grass", 2.5, false],
	"straw": ["withered_grass", 2.0, false],
	"stare_dosky": ["old_wooden_floor_02", 2.2, false],
	"terakota": ["terracotta_floor_tiles", 1.7, false],
}


static func koren() -> String:
	if _koren != "":
		return _koren
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--balik="):
			var d := a.trim_prefix("--balik=")
			if DirAccess.dir_exists_absolute(d):
				_koren = d
				return _koren
	var kandidati := [
		OS.get_executable_path().get_base_dir().path_join("balik"),
		ProjectSettings.globalize_path("res://").path_join("balik"),
		ProjectSettings.globalize_path("res://").path_join("../balik"),
	]
	for k in kandidati:
		if DirAccess.dir_exists_absolute(k):
			_koren = k.simplify_path()
			return _koren
	_koren = kandidati[0]
	return _koren


static func cesta(rel: String) -> String:
	return koren().path_join(rel)


static func existuje(rel: String) -> bool:
	return FileAccess.file_exists(cesta(rel))


## Textúra z balíka; srgb=false pre normálové a drsnostné mapy.
## Pripravená (zmenšená na mipmapy a skomprimovaná) textúra sa odloží na disk,
## takže nabudúce sa už len načíta – bez dekódovania JPG a kompresie.
static func textura(rel: String, srgb := true, max_rozmer := 0) -> Texture2D:
	var k := rel + ("|s" if srgb else "|l") + ("|%d" % max_rozmer if max_rozmer > 0 else "")
	if zaznam != null:
		zaznam["T:" + k] = true
	if _tex.has(k):
		return _tex[k]
	var r := _vezmi_pripravene("T:" + k)
	var t: Texture2D = r[0] if r[1] else _nacitaj_texturu(rel, srgb, max_rozmer)
	_tex[k] = t
	return t


## Samotné načítanie textúry. Beží aj na pozadí – nesmie siahať na spoločné slovníky.
static func _nacitaj_texturu(rel: String, srgb: bool, max_rozmer: int, len_na_disk := false) -> Texture2D:
	if not existuje(rel):
		return null
	var odlozena := _cesta_odlozenej(rel, srgb, max_rozmer)
	if odlozena != "" and FileAccess.file_exists(odlozena) and _cely(odlozena):
		var r = ResourceLoader.load(odlozena, "", ResourceLoader.CACHE_MODE_IGNORE)
		if r is Image:
			return ImageTexture.create_from_image(r)
		if r is Texture2D:
			return r   # odložené staršou verziou hry
	var img := Image.load_from_file(cesta(rel))
	if img == null:
		return null
	if max_rozmer > 0 and maxi(img.get_width(), img.get_height()) > max_rozmer:
		# povrchy videné z diaľky (dedina): menšia textúra stačí a zaberie 4× menej pamäte
		var f := float(max_rozmer) / maxi(img.get_width(), img.get_height())
		img.resize(maxi(4, int(img.get_width() * f)), maxi(4, int(img.get_height() * f)), Image.INTERPOLATE_LANCZOS)
	if img.get_width() % 4 != 0 or img.get_height() % 4 != 0:
		# kompresia potrebuje rozmery deliteľné 4 (napr. 2048 × 1971 → 2048 × 1972)
		img.resize(maxi(4, (img.get_width() + 3) / 4 * 4), maxi(4, (img.get_height() + 3) / 4 * 4), Image.INTERPOLATE_BILINEAR)
	img.generate_mipmaps()
	komprimuj(img, Image.COMPRESS_SOURCE_NORMAL if rel.contains("_nor") else (Image.COMPRESS_SOURCE_SRGB if srgb else Image.COMPRESS_SOURCE_GENERIC))
	if odlozena != "" and img.is_compressed():
		_odloz(img, odlozena)   # obrázok, nie textúra – tú by bolo treba čítať späť z grafickej karty
	return null if len_na_disk else ImageTexture.create_from_image(img)


## Odloží pripravený zdroj na disk. Najprv pod dočasným menom, aby po páde alebo vypnutí
## počítača nezostal polovičný súbor, ktorý by sa nabudúce nedal prečítať. Bez balenia: textúry sú už
## skomprimované pre grafickú kartu, baliť ich znova trvá aj 0,7 s a nič neušetrí.
static func _odloz(r: Resource, kam: String) -> void:
	DirAccess.make_dir_recursive_absolute(kam.get_base_dir())
	var docasny := kam.get_basename() + ".%d.tmp.%s" % [OS.get_thread_caller_id(), kam.get_extension()]
	if ResourceSaver.save(r, docasny) != OK or not _cely(docasny) \
			or DirAccess.rename_absolute(docasny, kam) != OK:
		DirAccess.remove_absolute(docasny)


## Je odložený súbor celý? Godot dáva na koniec značku RSRC – useknutý súbor (plný disk, výpadok prúdu) ju nemá.
static func _cely(c: String) -> bool:
	var f := FileAccess.open(c, FileAccess.READ)
	if f == null or f.get_length() < 32:
		return false
	f.seek_end(-4)
	return f.get_buffer(4).get_string_from_ascii() in ["RSRC", "RSCC"]


## Kam sa odloží pripravená textúra: meno podľa súboru, jeho veľkosti a času zmeny
## (keď sa textúra v balíku zmení, pripraví sa nanovo).
static func _cesta_odlozenej(rel: String, srgb: bool, max_rozmer := 0) -> String:
	if not _odklada():
		return ""   # skúšky bez grafickej karty si nič neodkladajú
	var c := cesta(rel)
	var kl := "%s|%s|%d|%d|%d|v1" % [rel, srgb, FileAccess.get_modified_time(c), FileAccess.get_size(c), max_rozmer]
	return SKLAD_TEXTUR + "/%s.res" % kl.md5_text()


static func _cesta_odlozeneho_modelu(rel: String) -> String:
	var c := cesta(rel)
	return SKLAD_MODELOV + "/%s.scn" % ("%s|%d|%d|%s" % [rel, FileAccess.get_modified_time(c), FileAccess.get_size(c), "v1" if KOMP.vie() else "bez"]).md5_text()


static var _ma_displej := -1

static func _odklada() -> bool:
	if _ma_displej < 0:
		_ma_displej = 0 if DisplayServer.get_name() == "headless" else 1
	return _ma_displej == 1


## Uvoľní z pamäte textúry a materiály, ktoré už žiadna scéna nepoužíva (drží ich len
## vyrovnávacia pamäť) – napr. textúry dediny, keď hráč vojde do domu. Vráti počet uvoľnených.
static func uvolni_nepouzite() -> int:
	var n := 0
	for k in _mat.keys():
		var m = _mat[k]
		if m is RefCounted and m.get_reference_count() <= 2:
			_mat.erase(k)
			n += 1
		m = null
	for k in _tex.keys():
		var t = _tex[k]
		if t is RefCounted and t.get_reference_count() <= 2:
			_tex.erase(k)
			n += 1
		t = null
	# modely, ktoré nová scéna nepoužila (ani tá pred ňou), sa načítajú znova, až keď budú treba
	for id in _mdl.keys():
		if int(_mdl_gen.get(id, -1)) < _generacia - 1:
			_mdl.erase(id)
			_mdl_gen.erase(id)
			n += 1
	n += _zahod_nepouzite_vopred()
	_generacia += 1
	return n


## Kompresia pre grafickú kartu (BC/DXT ako v bežných hrách): 4- až 8-krát menej pamäte
## grafiky a rýchlejšie vykresľovanie. Normálové mapy idú do formátu len s X a Y (Z dopočíta Godot).
static func komprimuj(img: Image, zdroj: int) -> void:
	if img.is_compressed() or img.get_width() % 4 != 0 or img.get_height() % 4 != 0:
		return
	if not _odklada():
		if OS.has_feature("editor"):
			img.compress(Image.COMPRESS_S3TC, zdroj)      # skúšky bez okna; vydaná hra túto funkciu nemá
		return
	if RenderingServer.has_os_feature("s3tc") and KOMP.komprimuj(img, zdroj):
		return
	# starý počítač, ktorý to nevie: aspoň polovičné rozmery, aby sa textúry zmestili do pamäte grafiky
	if maxi(img.get_width(), img.get_height()) > 1024:
		var mipy := img.has_mipmaps()
		img.clear_mipmaps()
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		if mipy:
			img.generate_mipmaps()


static func ma_sadu(id: String) -> bool:
	for x in ["diff", "nor", "arm"]:
		if not existuje("materialy/%s_%s.jpg" % [id, x]):
			return false
	return true


## Fyzikálny materiál z fotografickej sady (farba, normála, drsnosť v zelenom kanáli).
static func material_sady(id: String, mierka: Vector2, farba := Color.WHITE, kov := false, max_rozmer := 0) -> StandardMaterial3D:
	var k := "%s|%s|%s|%s|%d" % [id, mierka, farba.to_html(), kov, max_rozmer]
	if _mat.has(k):
		return _mat[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = farba
	if ma_sadu(id):
		var b := "materialy/%s_" % id
		m.albedo_texture = textura(b + "diff.jpg", true, max_rozmer)
		m.normal_enabled = true
		m.normal_texture = textura(b + "nor.jpg", false, max_rozmer)
		m.roughness_texture = textura(b + "arm.jpg", false, max_rozmer)
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.roughness = 1.0
		if kov:
			m.metallic_texture = m.roughness_texture
			m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
			m.metallic = 1.0
	else:
		m.roughness = 0.85
	m.uv1_scale = Vector3(mierka.x, mierka.y, 1)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat[k] = m
	return m


## Materiál povrchu miestnosti (podlaha, stena, strop) pre plochu w × h metrov.
static func povrch(druh: String, w: float, h: float, farba: Color) -> StandardMaterial3D:
	if FOTO.has(druh):
		var f: Array = FOTO[druh]
		var tint: Color = farba if f[2] else Color.WHITE
		if druh == "grass":
			# jesenný trávnik: zelenší, tmavší a bez lesku, v mesačnom svetle inak vyzeral ako zasnežený
			var tr := material_sady(f[0], Vector2(w / f[1], h / f[1]), Color(0.5, 0.62, 0.4))
			tr.metallic_specular = 0.06
			return tr
		return material_sady(f[0], Vector2(w / f[1], h / f[1]), tint)
	var m := StandardMaterial3D.new()
	m.albedo_color = farba
	m.roughness = 0.9
	return m


static var _sum: ImageTexture


## Bezšvový šum pre fľaky, špinu a mapy na povrchoch (vyrobí sa raz).
static func sum_textura() -> ImageTexture:
	if _sum == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.012
		fn.fractal_octaves = 4
		fn.seed = 7
		var img := fn.get_seamless_image(256, 256)
		img.convert(Image.FORMAT_L8)
		img.generate_mipmaps()
		_sum = ImageTexture.create_from_image(img)
	return _sum


## Povrch miestnosti so shaderom (súradnice zo sveta, kúty, špina). druh: 0 podlaha, 1 stena, 2 strop, 3 trám.
static func povrch_izby(typ: String, druh: int, farba: Color, nast := {}) -> Material:
	var f: Array = FOTO.get(typ, [typ, 1.5, true])
	if not ma_sadu(f[0]):
		return povrch(typ, 2.0, 2.0, farba)
	var k := "izba|%s|%d|%s|%s" % [typ, druh, farba.to_html(), str(nast)]
	if _mat.has(k):
		return _mat[k]
	var b := "materialy/%s_" % f[0]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shadery/povrch.gdshader")
	m.set_shader_parameter("tex_diff", textura(b + "diff.jpg", true))
	m.set_shader_parameter("tex_nor", textura(b + "nor.jpg", false))
	m.set_shader_parameter("tex_arm", textura(b + "arm.jpg", false))
	m.set_shader_parameter("sum", sum_textura())
	m.set_shader_parameter("farba", farba if f[2] else Color.WHITE)
	m.set_shader_parameter("dlazdica", float(nast.get("dlazdica", f[1])))
	m.set_shader_parameter("druh", druh)
	if typ in ["grass", "straw"]:
		m.set_shader_parameter("odlesk", 0.06)
	for p in nast:
		if p != "dlazdica":
			m.set_shader_parameter(p, nast[p])
	_mat[k] = m
	return m


## Model .glb z balik/modely – vráti novú kópiu alebo null.
static func model(id: String) -> Node3D:
	_mdl_gen[id] = _generacia
	if zaznam != null:
		zaznam["M:" + id] = true
	if not _mdl.has(id):
		var r := _vezmi_pripravene("M:" + id)
		_mdl[id] = r[0] if r[1] else _nacitaj_model(id)
	var p: PackedScene = _mdl[id]
	return p.instantiate() if p else null


## Samotné načítanie modelu (beží aj na pozadí). Rozbalený model s pripravenými textúrami
## sa odloží na disk – prečítať ho odtiaľ je mnohonásobne rýchlejšie než rozbaľovať .glb.
## Materiály, ktoré vyrobí rozbaľovanie .glb, Godot priebežne dokončuje v hlavnom vlákne. Vedľajšie vlákno ich preto nesmie
## zahodiť (hra by mohla spadnúť) a hra radšej používa kópiu prečítanú z disku, na tej sa už vlákna nestretnú.
## Obrázky z modelu si hra rozbalí sama a engine dostane len drobnú značku (šírka = poradie + 1). Inak by ich celé nahral do
## grafickej karty a hra by ich odtiaľ hneď čítala späť, aby im dorobila mipmapy – celý obraz pri tom čaká.
class ObrazkyModelu extends GLTFDocumentExtension:
	func _parse_image_data(st: GLTFState, data: PackedByteArray, mime: String, von: Image) -> Error:
		var zoz = st.get_additional_data(OBR)
		if not zoz is Array:
			return OK
		var img := Image.new()
		var e := img.load_jpg_from_buffer(data) if mime == "image/jpeg" else (img.load_png_from_buffer(data) if mime == "image/png" else ERR_SKIP)
		if e != OK or img.is_empty():
			zoz.append(null)
			return OK      # iný druh: spracuje ho engine po svojom
		zoz.append(img)
		von.set_data(zoz.size(), 1, false, Image.FORMAT_L8, PackedByteArray(range(zoz.size()).map(func(_x): return 255)))
		return OK


const OBR := &"obrazky_hry"

static func zapni_obrazky_modelov() -> void:
	GLTFDocument.register_gltf_document_extension(ObrazkyModelu.new(), true)


static func _nacitaj_model(id: String, len_na_disk := false) -> PackedScene:
	var rel := "modely/%s.glb" % id
	if not existuje(rel):
		return null
	var odlozeny := ""
	if _odklada():
		odlozeny = _cesta_odlozeneho_modelu(rel)
		if FileAccess.file_exists(odlozeny) and _cely(odlozeny):
			var r = ResourceLoader.load(odlozeny, "", ResourceLoader.CACHE_MODE_IGNORE)
			if r is PackedScene:
				return r
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var obrazky: Array = []
	st.set_additional_data(OBR, obrazky)
	if doc.append_from_file(cesta(rel), st) != OK:
		return null
	var n := doc.generate_scene(st)
	if n == null:
		_zahod_v_hlavnom([st])
		return null
	_oprav_textury(n, obrazky)
	var sc := PackedScene.new()
	sc.pack(n)
	_zahod_v_hlavnom([st, sc, n])
	if odlozeny != "":
		_odloz(sc, odlozeny)
		if len_na_disk:
			return null
		if _cely(odlozeny):
			var r = ResourceLoader.load(odlozeny, "", ResourceLoader.CACHE_MODE_IGNORE)
			if r is PackedScene:
				return r
	return sc


static var _na_zahodenie: Array = []      # čo má uvoľniť hlavné vlákno; chráni _zamok

static func _zahod_v_hlavnom(co: Array) -> void:
	_zamok.lock()
	_na_zahodenie.append(co)
	_zamok.unlock()


## Volá hlavné vlákno v každej snímke.
static func uprac() -> void:
	if _na_zahodenie.is_empty():
		return
	_zamok.lock()
	var co := _na_zahodenie
	_na_zahodenie = []
	_zamok.unlock()
	for x: Array in co:
		for y in x:
			if y is Node:
				y.free()


# --- príprava na pozadí --------------------------------------------------------------
# Kým hráč číta hodnotenie, kráča dedinou alebo je v menu, vedľajšie vlákna načítajú, čo bude
# treba na ďalšom mieste. Prechod potom nestojí na disku a rozbaľovaní.
# Kľúč: "T:materialy/x_diff.jpg|s|1024" (textúra) alebo "M:model" (model).

static var zaznam = null            # vývoj: slovník, do ktorého sa zapisuje, čo scéna použila
static var _zamok := Mutex.new()    # chráni _vopred, _robi_sa, _rad, _beru a _koniec
static var _vopred := {}            # kľúč → pripravený zdroj
static var _robi_sa := {}           # kľúč → true (len na disk) / false (do pamäte), práve sa načítava
static var _rad: Array = []         # kľúče, ktoré čakajú na načítanie: [kľúč, len_na_disk]
static var _vlakna: Array[Thread] = []
static var _beru := 0               # koľko vlákien ešte berie z radu
static var vlakien := 0             # vývoj: presný počet vlákien (0 = podľa procesora)
static var _koniec := false
static var _odkladam := false


## Zaradí zdroje na prípravu. len_na_disk: nenechá ich v pamäti, iba ich odloží na disk
## (po prvom spustení alebo po aktualizácii, aby ani prvá návšteva nič nerozbaľovala).
## potichu: hráč práve hrá – pracuje len jedno vlákno, aby sa obraz nezasekával.
static func priprav(kluce: Array, len_na_disk := false, potichu := false) -> void:
	if len_na_disk and not _odklada():
		return
	koren()   # cesty musia byť známe, skôr než sa rozbehnú vlákna
	var nove := []
	_zamok.lock()
	for k: String in kluce:
		if _vopred.has(k) or _robi_sa.get(k, true) == false:
			continue
		if not len_na_disk and (_tex.has(k.substr(2)) if k[0] == "T" else _mdl.has(k.substr(2))):
			if k[0] == "M":
				_mdl_gen[k.substr(2)] = _generacia   # nech sa medzitým neuvoľní
			continue
		nove.append([k, len_na_disk])
	if len_na_disk:
		_rad.append_array(nove)
	elif not nove.is_empty():
		# to, čo treba hneď, ide pred odkladaním na disk
		var mam := {}
		for n in nove:
			mam[n[0]] = true
		_rad = nove + _rad.filter(func(r): return not mam.has(r[0]))
	var treba := not _rad.is_empty()
	_zamok.unlock()
	if treba:
		_rozbehni(potichu)


static func _rozbehni(potichu := false) -> void:
	_uprac_vlakna()
	var najviac := vlakien if vlakien > 0 else clampi(OS.get_processor_count() / 2, 1, 3)
	if potichu:
		najviac = 1
	_zamok.lock()
	# počíta sa, koľko ich ešte berie z radu – vlákno, ktoré práve končí, už nič nové nevezme
	var novych := 0 if _rad.is_empty() else najviac - _beru
	_beru += maxi(0, novych)
	_zamok.unlock()
	for i in novych:
		var v := Thread.new()
		if v.start(_pracuj, Thread.PRIORITY_LOW) == OK:
			_vlakna.append(v)
		else:
			_zamok.lock()
			_beru -= 1
			_zamok.unlock()


static func _uprac_vlakna() -> void:
	for v: Thread in _vlakna.duplicate():
		if not v.is_alive():
			v.wait_to_finish()
			_vlakna.erase(v)


## Vlákno na pozadí: berie z radu, kým je čo.
static func _pracuj() -> void:
	while true:
		_zamok.lock()
		if _koniec or _rad.is_empty():
			_beru -= 1
			_zamok.unlock()
			return
		var r: Array = _rad.pop_front()
		var k: String = r[0]
		if _vopred.has(k) or _robi_sa.has(k):
			var pockat: bool = not r[1] and _robi_sa.get(k, false)
			if pockat:
				_rad.push_back(r)   # práve sa odkladá na disk – o chvíľu sa odtiaľ prečíta
			_zamok.unlock()
			if pockat:
				OS.delay_msec(5)
			continue
		if r[1]:
			if _odkladam:
				_rad.push_front(r)   # odkladanie na disk robí naraz len jedno vlákno
				_beru -= 1
				_zamok.unlock()
				return
			_odkladam = true
		_robi_sa[k] = r[1]
		_zamok.unlock()
		var zdroj: Resource = null
		var casti := k.substr(2).split("|")
		var hned: bool = r[1] and k[0] != "P" and _je_odlozene(k, casti)
		if hned:
			pass
		elif k[0] == "P":
			_priprav_program(casti[0])
		elif k[0] == "M":
			zdroj = _nacitaj_model(casti[0], r[1])
		else:
			zdroj = _nacitaj_texturu(casti[0], casti[1] == "s", int(casti[2]) if casti.size() > 2 else 0, r[1])
		_zamok.lock()
		_robi_sa.erase(k)
		if r[1]:
			_odkladam = false
		else:
			_vopred[k] = zdroj
		_zamok.unlock()
		if r[1] and not hned:
			_pockaj_na_hru()


static var hra_sa := false      # hráč sa práve hýbe po dome či dedine (nie menu, rozhovor, načítavanie)

## Odkladanie na disk nikam neponáhľa, hra má prednosť. Príprava textúry zamestná kartu a uloženie modelu ju na chvíľu zastaví;
## v menu a pri načítavaní to nevadí, počas hry by z toho bolo malé seknutie za druhým – vtedy ide len jedna vec za dve sekundy.
static func _pockaj_na_hru() -> void:
	OS.delay_msec(15)
	for i in 100:
		if not hra_sa or _koniec:
			return
		_zamok.lock()
		var treba: bool = _rad.any(func(r): return not r[1])
		_zamok.unlock()
		if treba:
			return      # niečo treba hneď
		OS.delay_msec(20)


static func _je_odlozene(k: String, casti: PackedStringArray) -> bool:
	var c := _kam_odlozit(k, casti)
	return c == "" or FileAccess.file_exists(c)


static func _kam_odlozit(k: String, casti: PackedStringArray) -> String:
	if k[0] == "M":
		var rel := "modely/%s.glb" % casti[0]
		return _cesta_odlozeneho_modelu(rel) if existuje(rel) else ""
	return _cesta_odlozenej(casti[0], casti[1] == "s", int(casti[2]) if casti.size() > 2 else 0) if existuje(casti[0]) else ""


## Po prvom spustení a po aktualizácii: na pozadí odloží na disk všetko, čo hra používa, a zmaže
## odložené veci, ktoré patria k starým verziám súborov. Keď je na disku málo miesta, nerobí nič.
static func odloz_vsetko(kluce: Array) -> void:
	if not _odklada() or kluce.is_empty():
		return
	var platne := {}
	for k: String in kluce:
		platne[_kam_odlozit(k, k.substr(2).split("|")).get_file()] = true
	if not KOMP.vie():
		kluce = kluce.filter(func(k): return k[0] == "M")      # neskomprimované textúry sa neodkladajú, netreba ich ani rozbaľovať
	var stare := Time.get_unix_time_from_system() - 30 * 86400
	for d: String in STARE_SKLADY:
		if DirAccess.dir_exists_absolute(d):
			for s in DirAccess.get_files_at(d):
				DirAccess.remove_absolute(d.path_join(s))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(d))
	for d: String in [SKLAD_TEXTUR, SKLAD_MODELOV]:
		DirAccess.make_dir_recursive_absolute(d)
		for s in DirAccess.get_files_at(d):
			var c: String = d.path_join(s)
			if s.contains(".tmp.") or (not platne.has(s) and FileAccess.get_modified_time(c) < stare):
				DirAccess.remove_absolute(c)
	var dir := DirAccess.open("user://")
	if dir == null or dir.get_space_left() < 3 * 1024 * 1024 * 1024:
		return
	priprav(kluce, true)


## Vráti [zdroj, true], ak bol pripravený na pozadí. Ak sa práve načítava, chvíľu počká –
## je to stále rýchlejšie, než začať odznova. Ak ešte len čaká v rade, vyradí ho.
static func _vezmi_pripravene(k: String) -> Array:
	while true:
		_zamok.lock()
		if _vopred.has(k):
			var z = _vopred[k]
			_vopred.erase(k)
			_zamok.unlock()
			return [z, true]
		if not _robi_sa.has(k):
			if not _rad.is_empty():
				_rad = _rad.filter(func(r): return r[0] != k)
			_zamok.unlock()
			return [null, false]
		_zamok.unlock()
		# vlákno môže čakať na odpoveď od vykresľovania – to beží tu, v hlavnom vlákne
		RenderingServer.force_sync()
		OS.delay_msec(1)
	return [null, false]


## Je všetko z tohto zoznamu už v pamäti alebo pripravené?
static func pripravene(kluce: Array) -> bool:
	_zamok.lock()
	var ano := true
	for k: String in kluce:
		if not _vopred.has(k) and not (_tex.has(k.substr(2)) if k[0] == "T" else _mdl.has(k.substr(2))):
			ano = false
			break
	_zamok.unlock()
	return ano


## Čo sa pripravilo pre predošlé miesto a hráč tam nešiel, uvoľní.
static func _zahod_nepouzite_vopred() -> int:
	_zamok.lock()
	var n := _vopred.size()
	_vopred.clear()
	_rad = _rad.filter(func(r): return r[1])
	_zamok.unlock()
	return n


## Pred ukončením hry: vlákna dokončia rozrobené a skončia.
static func zastav() -> void:
	_zamok.lock()
	_koniec = true
	_rad.clear()
	_zamok.unlock()
	while not _vlakna.is_empty():
		_uprac_vlakna()
		RenderingServer.force_sync()
		OS.delay_msec(1)
	_zamok.lock()
	_koniec = false
	_vopred.clear()
	_zamok.unlock()
	uprac()
	KOMP.zastav()


# --- programy pre grafickú kartu -------------------------------------------------------
# Každý druh povrchu (priesvitný, s reliéfom, s textúrou zo sveta…) má vlastný program. Keď zanikne
# posledný materiál toho druhu, Godot program zahodí a na ďalšom mieste ho vyrába odznova – to
# predlžovalo prechody. Od každého druhu si preto hra nechá jeden prázdny materiál bez textúr.
static var _drzane := {}
static var _prepinace: Array = []     # vlastnosti, od ktorých závisí program (prepínače a výbery)
static var _sloty_textur: Array = []

static func _druh_materialu(m: BaseMaterial3D) -> String:
	if _prepinace.is_empty():
		for p in ClassDB.class_get_property_list("BaseMaterial3D", true):
			if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE):
				continue
			if int(p["type"]) in [TYPE_BOOL, TYPE_INT]:
				_prepinace.append(p["name"])
			elif int(p["type"]) == TYPE_OBJECT and str(p["hint_string"]).contains("Texture"):
				_sloty_textur.append(p["name"])
	var c := PackedStringArray([m.get_class()])
	for p in _prepinace:
		c.append(str(int(m.get(p))))
	return ",".join(c)


## Zapamätá si druhy povrchov, ktoré scéna používa. Vráti, koľko ich pribudlo.
static func podrz_programy(scena: Node) -> int:
	if not _odklada() and zaznam == null:
		return 0
	var videne := {}
	var pred := _drzane.size()
	for u in scena.find_children("*", "GeometryInstance3D", true, false):
		var mm: Array = [u.material_override, u.material_overlay]
		if u is MeshInstance3D and u.mesh != null:
			for i in u.mesh.get_surface_count():
				mm.append(u.get_active_material(i))
		elif u is MultiMeshInstance3D and u.multimesh != null and u.multimesh.mesh != null:
			for i in u.multimesh.mesh.get_surface_count():
				mm.append(u.multimesh.mesh.surface_get_material(i))
		for m in mm:
			while m != null and not videne.has(m):
				videne[m] = true
				if m is BaseMaterial3D:
					var k := _druh_materialu(m)
					if not _drzane.has(k):
						var kopia: BaseMaterial3D = m.duplicate()
						kopia.next_pass = null
						for s in _sloty_textur:
							kopia.set(s, null)
						_drzane[k] = kopia
				elif m is ShaderMaterial and m.shader != null and m.shader.resource_path.begins_with("res://"):
					_drzane[m.shader.resource_path] = m.shader
				m = m.next_pass
	return _drzane.size() - pred


## Vývoj: druhy povrchov uloží do res://povrchy – hra ich potom pripravuje na pozadí už v menu.
static func uloz_druhy() -> int:
	var n := 0
	DirAccess.make_dir_recursive_absolute("res://povrchy")
	for k: String in _drzane:
		var c := "res://povrchy/%s.tres" % k.md5_text().left(12)
		if _drzane[k] is BaseMaterial3D and not FileAccess.file_exists(c):
			ResourceSaver.save(_drzane[k], c)
			n += 1
	return n


static func _supis_programov() -> Array:
	var von: Array = []
	for s in ResourceLoader.list_directory("res://povrchy"):
		von.append("res://povrchy/" + s)
	for s in ["povrch", "kabel", "koberec", "vyhlad_okno", "ruky", "ruky_potlac", "dazd_sklo", "kaluz", "zvyraznenie", "nocna_obloha", "obloha_dedina"]:
		von.append("res://shadery/%s.gdshader" % s)
	return von


## Nové karty (Vulkan) vedia prijať programy povrchov z vedľajšieho vlákna: menu sa pri tom neseká a prvý dom ich má už hotové.
## Volá sa raz z menu. Na starých kartách (OpenGL) to ide len v hlavnom vlákne, po jednom cez dalsi_program.
static func priprav_programy() -> void:
	if _programy_rad != null or not _odklada() or RenderingServer.get_current_rendering_method() != "forward_plus":
		return
	_programy_rad = []
	priprav(_supis_programov().map(func(c): return "P:" + c), true)


static func _priprav_program(c: String) -> void:
	var r = ResourceLoader.load(c)
	if r is Material or r is Shader:
		r.get_rid()      # až tu sa program naozaj zloží, a to v tomto vlákne
		_zamok.lock()
		_programy.append(r)
		_zamok.unlock()



static var _programy: Array = []       # pripravené druhy povrchov – držia programy grafickej karty
static var _programy_rad = null

## Pripraví program pre ďalší druh povrchu, ktorý hra používa. Vyrába ho hlavné vlákno, preto sa
## volá iba v menu, po jednom. false = všetky sú hotové.
static func dalsi_program() -> bool:
	if not _odklada():
		return false
	if _programy_rad == null:
		_programy_rad = _supis_programov()
	if _programy_rad.is_empty():
		return false
	var r = ResourceLoader.load(_programy_rad.pop_front())
	if r != null:
		_programy.append(r)
	return true


## Textúry modelov načítaných za behu nemajú mipmapy – pri pohybe by trblietali.
## Materiál, ktorý už patrí modelu, sa na pozadí nesmie meniť: Godot by ho zapísal do zoznamu, ktorý v tej istej chvíli spracúva
## hlavné vlákno, a hra by z času na čas spadla. Preto sa upraví kópia a do modelu sa vloží až hotová.
static func _oprav_textury(n: Node, obrazky: Array = []) -> void:
	var hotove := {}
	var materialy := {}
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var povodny = mesh.surface_get_material(i)
			if not (povodny is BaseMaterial3D):
				continue
			if materialy.has(povodny):
				if materialy[povodny] != povodny:
					mesh.surface_set_material(i, materialy[povodny])
				continue
			var mat: BaseMaterial3D = povodny.duplicate()
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			for slot in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_ORM, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_EMISSION, BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION]:
				var tx = mat.get_texture(slot)
				if tx == null or not (tx is Texture2D):
					continue
				if hotove.has(tx):
					mat.set_texture(slot, hotove[tx])
					continue
				var ktory: int = tx.get_width() - 1
				var img: Image = obrazky[ktory] if tx.get_height() == 1 and ktory < obrazky.size() and obrazky[ktory] != null else tx.get_image()
				if img == null:
					continue
				if img.is_compressed():
					img.decompress()
				if not img.has_mipmaps():
					img.generate_mipmaps()
				komprimuj(img, Image.COMPRESS_SOURCE_NORMAL if slot == BaseMaterial3D.TEXTURE_NORMAL else (Image.COMPRESS_SOURCE_SRGB if slot in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_EMISSION] else Image.COMPRESS_SOURCE_GENERIC))
				var nova := ImageTexture.create_from_image(img)
				hotove[tx] = nova
				mat.set_texture(slot, nova)
			materialy[povodny] = mat
			materialy[mat] = mat
			mesh.surface_set_material(i, mat)


static func farba(c) -> Color:
	if c == null:
		return Color.WHITE
	return Color.hex((int(c) << 8) | 0xff)
