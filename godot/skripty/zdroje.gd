extends RefCounted
## Načítavanie textúr a modelov z priečinka „balik“ (rovnaké balíky ako v súčasnej hre).
## Súbory sa čítajú priamo z disku, takže sa dajú aktualizovať bez nového vydania hry.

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
	if _tex.has(k):
		return _tex[k]
	var t: Texture2D = null
	if existuje(rel):
		var odlozena := _cesta_odlozenej(rel, srgb, max_rozmer)
		if odlozena != "" and FileAccess.file_exists(odlozena):
			var r = ResourceLoader.load(odlozena, "", ResourceLoader.CACHE_MODE_IGNORE)
			if r is Texture2D:
				t = r
		if t == null:
			var img := Image.load_from_file(cesta(rel))
			if img:
				if max_rozmer > 0 and maxi(img.get_width(), img.get_height()) > max_rozmer:
					# povrchy videné z diaľky (dedina): menšia textúra stačí a zaberie 4× menej pamäte
					var f := float(max_rozmer) / maxi(img.get_width(), img.get_height())
					img.resize(maxi(4, int(img.get_width() * f)), maxi(4, int(img.get_height() * f)), Image.INTERPOLATE_LANCZOS)
				if img.get_width() % 4 != 0 or img.get_height() % 4 != 0:
					# kompresia potrebuje rozmery deliteľné 4 (napr. 2048 × 1971 → 2048 × 1972)
					img.resize(maxi(4, (img.get_width() + 3) / 4 * 4), maxi(4, (img.get_height() + 3) / 4 * 4), Image.INTERPOLATE_BILINEAR)
				img.generate_mipmaps()
				komprimuj(img, Image.COMPRESS_SOURCE_NORMAL if rel.contains("_nor") else (Image.COMPRESS_SOURCE_SRGB if srgb else Image.COMPRESS_SOURCE_GENERIC))
				t = ImageTexture.create_from_image(img)
				if odlozena != "" and img.is_compressed():
					DirAccess.make_dir_recursive_absolute(odlozena.get_base_dir())
					ResourceSaver.save(t, odlozena, ResourceSaver.FLAG_COMPRESS)
	_tex[k] = t
	return t


## Kam sa odloží pripravená textúra: meno podľa súboru, jeho veľkosti a času zmeny
## (keď sa textúra v balíku zmení, pripraví sa nanovo).
static func _cesta_odlozenej(rel: String, srgb: bool, max_rozmer := 0) -> String:
	if DisplayServer.get_name() == "headless":
		return ""   # skúšky bez grafickej karty si nič neodkladajú
	var c := cesta(rel)
	var kl := "%s|%s|%d|%d|%d|v1" % [rel, srgb, FileAccess.get_modified_time(c), FileAccess.get_size(c), max_rozmer]
	return "user://textury_cache/%s.res" % kl.md5_text()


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
	_generacia += 1
	return n


## Kompresia pre grafickú kartu (BC/DXT ako v bežných hrách): 4- až 8-krát menej pamäte
## grafiky a rýchlejšie vykresľovanie. Normálové mapy idú do formátu len s X a Y (Z dopočíta Godot).
static func komprimuj(img: Image, zdroj: int) -> void:
	if img.is_compressed() or img.get_width() % 4 != 0 or img.get_height() % 4 != 0:
		return
	if DisplayServer.get_name() != "headless" and not RenderingServer.has_os_feature("s3tc"):
		return
	img.compress(Image.COMPRESS_S3TC, zdroj)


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
	for p in nast:
		if p != "dlazdica":
			m.set_shader_parameter(p, nast[p])
	_mat[k] = m
	return m


## Model .glb z balik/modely – vráti novú kópiu alebo null.
static func model(id: String) -> Node3D:
	_mdl_gen[id] = _generacia
	if not _mdl.has(id):
		var rel := "modely/%s.glb" % id
		var sc: PackedScene = null
		if existuje(rel):
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(cesta(rel), st) == OK:
				var n := doc.generate_scene(st)
				if n:
					_oprav_textury(n)
					sc = PackedScene.new()
					sc.pack(n)
					n.free()
		_mdl[id] = sc
	var p: PackedScene = _mdl[id]
	return p.instantiate() if p else null


## Textúry modelov načítaných za behu nemajú mipmapy – pri pohybe by trblietali.
static func _oprav_textury(n: Node) -> void:
	var hotove := {}
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var mat = mesh.surface_get_material(i)
			if not (mat is BaseMaterial3D):
				continue
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			for slot in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_ORM, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_EMISSION, BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION]:
				var tx = mat.get_texture(slot)
				if tx == null or not (tx is Texture2D):
					continue
				if hotove.has(tx):
					mat.set_texture(slot, hotove[tx])
					continue
				var img: Image = tx.get_image()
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


static func farba(c) -> Color:
	if c == null:
		return Color.WHITE
	return Color.hex((int(c) << 8) | 0xff)
