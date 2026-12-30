extends "res://skripty/miestnost.gd"
## Lipovec – dedina medzi kapitolami. Hráč vyjde z domu, kde dokončil zákazku, prejde sa po ulici
## a vojde do domu, ktorého zákazku chce robiť: každý dom je jedna kapitola. Kde je už všetko
## opravené, tam svietia okná aj svetlo nad dverami; kde ešte nie, je po búrke potme.
## Všetko je postavené z jednoduchých tvarov s fotografickými materiálmi.

const TVD := preload("res://skripty/tvary.gd")
const KBL := preload("res://skripty/kable.gd")
const FASADY := preload("res://skripty/fasady.gd")
const PISMO := preload("res://pisma/BarlowCondensed-SemiBold.ttf")
const PISMO_T := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")

## Budovy kapitol aj ostatné domy. kap = kapitola (index) alebo -1; x, z = stred pôdorysu;
## ry = otočenie (priečelie hľadí pred otočením do +Z); w = šírka priečelia, d = hĺbka,
## h = výška múrov; stit = štít do ulice; dv = poloha dverí na priečelí; okna = polohy okien.
const BUDOVY := [
	{"id": "jano", "kap": 10, "x": -52.0, "z": -17.5, "ry": 0.0, "w": 15.0, "d": 10.0, "h": 4.0, "typ": "stodola", "stena": 0xb9a58a, "strecha": 0x7d4a33, "dv": 0.0, "okna": [-5.0, 5.0]},
	{"id": "hrusova", "kap": 0, "x": -36.0, "z": -14.0, "ry": 0.0, "w": 8.5, "d": 10.0, "h": 2.9, "typ": "stary", "stit": true, "stena": 0xe9dfc8, "strecha": 0x9a5238, "dv": 2.3, "okna": [-2.2, 0.0]},
	{"id": "kovac", "kap": 1, "x": -22.0, "z": -13.5, "ry": 0.0, "w": 10.5, "d": 8.5, "h": 3.0, "typ": "dom", "stena": 0xf0d28c, "strecha": 0x6b4436, "dv": -2.6, "okna": [-4.2, 0.4, 3.4]},
	{"id": "dielna", "kap": 7, "x": -11.5, "z": -17.0, "ry": 0.0, "w": 7.0, "d": 7.0, "h": 3.1, "typ": "dielna", "stena": 0xcdc8bf, "strecha": 0x50555c, "dv": 2.4, "okna": []},
	{"id": "kulturny", "kap": 5, "x": 4.0, "z": -28.0, "ry": 0.0, "w": 16.0, "d": 11.0, "h": 5.2, "typ": "kulturny", "stena": 0xe9cc92, "strecha": 0x5b3a2e, "dv": 0.0, "okna": [-6.0, -3.2, 3.2, 6.0], "sklon": 0.42},
	{"id": "kostol", "kap": -1, "x": 19.5, "z": -34.0, "ry": 0.0, "w": 9.0, "d": 18.0, "h": 7.5, "typ": "kostol", "stit": true, "stena": 0xf1ede2, "strecha": 0x4a3029, "dv": 0.0, "okna": [], "sklon": 0.85},
	{"id": "fara", "kap": 6, "x": 33.0, "z": -17.0, "ry": -PI / 2, "w": 10.0, "d": 8.5, "h": 3.2, "typ": "fara", "stena": 0xf0d9a8, "strecha": 0x7a4030, "dv": 0.0, "okna": [-3.4, 3.4]},
	{"id": "skola", "kap": 8, "x": 47.0, "z": -16.0, "ry": 0.0, "w": 19.0, "d": 10.0, "h": 6.6, "typ": "skola", "stena": 0xecd498, "strecha": 0x6e3a2c, "dv": 0.0, "okna": [-7.8, -5.2, -2.6, 2.6, 5.2, 7.8], "okna2": [-7.8, -5.2, -2.6, 0.0, 2.6, 5.2, 7.8], "sklon": 0.5},
	{"id": "skolka", "kap": 11, "x": 66.0, "z": -14.5, "ry": 0.0, "w": 12.0, "d": 9.0, "h": 3.4, "typ": "skolka", "stena": 0xf3d56a, "strecha": 0x3f7a4a, "dv": -2.0, "okna": [-4.4, 1.2, 4.2]},
	{"id": "gregusova", "kap": 3, "x": -52.0, "z": 14.0, "ry": PI, "w": 8.5, "d": 9.5, "h": 2.9, "typ": "pivnica", "stit": true, "stena": 0xcfdcb8, "strecha": 0x8d4b35, "dv": -2.2, "okna": [0.2, 2.4]},
	{"id": "novy", "kap": 9, "x": -35.0, "z": 14.0, "ry": PI, "w": 11.0, "d": 9.0, "h": 3.0, "typ": "novy", "stena": 0xf4f3ef, "strecha": 0x36393e, "dv": 1.6, "okna": [-3.8, -1.2, 4.2], "sklon": 0.38},
	{"id": "zbrojnica", "kap": 2, "x": -13.0, "z": 15.0, "ry": PI, "w": 13.0, "d": 11.0, "h": 4.4, "typ": "zbrojnica", "stena": 0xefe2c4, "strecha": 0x6a3a2d, "dv": 4.9, "okna": [], "sklon": 0.45},
	{"id": "urad", "kap": 4, "x": 6.0, "z": 14.0, "ry": PI, "w": 11.0, "d": 9.0, "h": 3.4, "typ": "urad", "stena": 0xecc98c, "strecha": 0x7b3f2f, "dv": 0.0, "okna": [-3.6, -1.8, 1.8, 3.6]},
	{"id": "dom_a", "kap": -1, "x": 31.0, "z": 13.5, "ry": PI, "w": 9.0, "d": 8.5, "h": 2.9, "typ": "dom", "stena": 0xecc19c, "strecha": 0x8a4632, "dv": 2.4, "okna": [-2.4, 0.0], "svieti": [true, false]},
	{"id": "dom_b", "kap": -1, "x": 50.0, "z": 13.5, "ry": PI, "w": 8.0, "d": 9.5, "h": 2.9, "typ": "stary", "stit": true, "stena": 0xbcd3e2, "strecha": 0x96513a, "dv": -2.0, "okna": [0.3, 2.3], "svieti": [false, true]},
	{"id": "dom_c", "kap": -1, "x": 66.0, "z": 13.5, "ry": PI, "w": 10.0, "d": 8.5, "h": 3.0, "typ": "dom", "stena": 0xf2e0b0, "strecha": 0x5d3d32, "dv": -2.8, "okna": [-0.4, 2.6], "svieti": [true, true]},
	{"id": "dom_d", "kap": -1, "x": -68.0, "z": 13.5, "ry": PI, "w": 9.0, "d": 9.0, "h": 2.9, "typ": "stary", "stit": true, "stena": 0xe8c79e, "strecha": 0x8f4a34, "dv": 2.2, "okna": [-2.2, 0.0], "svieti": [false, false]},
]

const ULICA_X := Vector2(-90.0, 95.0)
const NAMESTIE := Rect2(-3.0, -24.5, 31.0, 20.0)   # x, z, šírka, hĺbka (námestie pred kultúrnym domom a kostolom)
const CESTA_Y := 0.04            # výška povrchu cesty (autá stoja na ňom, nie v ňom)
const LAMPY := [-66.0, -42.0, -18.0, 6.0, 30.0, 54.0, 78.0]
const STLPY_NAMESTIE := [Vector2(9.0, -21.0), Vector2(26.0, -21.0)]

## Domy, ktoré patria k vedľajšej úlohe (inak sú to obyčajné domy bez zákazky).
const DOM_ULOHY := {"zvoncek": "dom_a"}       # zvonček: dom suseda Fera

var zvonec: Node3D = null  # zvonček pri dverách suseda Fera, keď ho už hráč zapojil
var budovy: Array = []     # BUDOVY doplnené o domy vedľajších úloh
var _fas = null            # staviteľ priečelí (okná, dvere, rímsy, kostol)
var dvere := []            # [{uzol, kap, id, spawn, yaw}]
var budovy_mapa := []      # pre mapu: obrysy budov
var zvon_ide := true       # kostolný zvon bije a ciferník svieti (kým hráč neopraví zvonicu, je ticho a tma)
var stav_kapitol := {}     # kap → "hotovo" | "nova" | "zamknute"
var _znacky_dveri := []    # plávajúce značky nad dverami
var porucha_kap := -1      # hotový dom, v ktorom sused Fero „dolaďoval“ (nočná porucha)
var _porucha_svetlo: OmniLight3D = null   # lampáš nad jeho dverami poblikáva
var _cas := 0.0
var _mat_cache := {}
var _drobnosti := []       # [sieť, pôvodné tieňovanie] – drobnosti, ktoré sa v diaľke nekreslia
var _tvrde: Array[Rect2] = []   # spevnené plochy (cesta, chodníky, námestie, chodníčky) – pre zvuk krokov


## Postaví dedinu. k = {"odomknute": int, "hviezdy": {}} (postup hráča).
## Koľko milisekúnd smie stavba dediny zabrať z jednej snímky. 0 = všetko naraz (skúšky),
## malé číslo = skladá sa potichu, kým hráč ešte čosi číta v izbe; väčšie = načítacia obrazovka.
var rozpocet := 0
var hotova := false
var _zrusena := false
var _od := 0
signal _nikdy


## Medzi krokmi stavby: ak už tento krok zabral svoj diel snímky, pokračuje sa až v ďalšej.
func _oddych() -> void:
	if rozpocet > 0 and Time.get_ticks_usec() - _od > rozpocet * 1000:
		await get_tree().process_frame
		_od = Time.get_ticks_usec()
		if _zrusena:
			queue_free()
			await _nikdy   # stavba sa tu skončí, nedostavaná dedina zanikne aj s rozrobenou prácou


## Rozostavaná alebo nepoužitá dedina už nebude treba.
func zrus() -> void:
	if hotova or rozpocet <= 0:
		queue_free()
	else:
		_zrusena = true


func postav(k: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	kap = {"name": "Lipovec", "env": "dedina", "short": "Lipovec"}
	var odomk: int = int(k.get("odomknute", 0))
	var hv: Dictionary = k.get("hviezdy", {})
	porucha_kap = int(k.get("porucha", -1))
	var vedlajsie: Array = k.get("vedlajsie", [])
	budovy = BUDOVY.duplicate(true)
	for v in vedlajsie:
		for b in budovy:
			if b["id"] == DOM_ULOHY.get(str(v.get("dedina", "")), ""):
				b["kap"] = int(v["kap"])
				b["ved"] = true
	for b in budovy:
		var i: int = b["kap"]
		if i < 0 or b.has("ved"):
			continue
		stav_kapitol[i] = "hotovo" if hv.has(str(i)) else ("nova" if i <= odomk else "zamknute")
	# vedľajšie úlohy (prístrešok na auto…): odomknú sa po hlavnej kapitole „od“
	for v in vedlajsie:
		var i: int = v["kap"]
		stav_kapitol[i] = "hotovo" if hv.has(str(i)) else ("nova" if odomk >= int(v.get("od", 0)) else "zamknute")
		if str(v.get("dedina", "")) == "zvonica":
			zvon_ide = stav_kapitol[i] == "hotovo" and i != porucha_kap
	_od = Time.get_ticks_usec()
	_prostredie()
	await _oddych()
	_zem()
	await _oddych()
	for b in budovy:
		_budova(b)
		await _oddych()
	_namestie()
	await _oddych()
	for v in vedlajsie:
		match str(v.get("dedina", "")):
			"pristresok": _pristresok(int(v["kap"]))
			"zastavka": _zastavka(int(v["kap"]))
			"nabijacka": _nabijacka(int(v["kap"]))
			"zvonica": _zvonica(int(v["kap"]))
		await _oddych()
	await _lampy_a_vedenie()
	await _stromy()
	await _oddych()
	_okolie()
	await _oddych()
	await _zivot_ulice()
	_tancovacka()
	_kolizie_dediny()
	await _oddych()
	await _zlep()
	preload("res://skripty/tiene_listia.gd").priprav(self)
	_optimalizuj()
	hotova = true
	if "--dedina_test" in OS.get_cmdline_user_args():
		print("TEST DED stavba %d ms" % (Time.get_ticks_msec() - t0))
		print("TEST AUTO ", auto_sim())


# --- materiály -----------------------------------------------------------------

func _m(kluc: String, f: Callable) -> Material:
	if not _mat_cache.has(kluc):
		_mat_cache[kluc] = f.call()
	return _mat_cache[kluc]


## Materiál s textúrou zo sady, súradnice zo sveta (múry, podlahy, ploty – bez naťahovania).
func _svet(id: String, mierka: float, farba := Color.WHITE, drsnost := -1.0) -> Material:
	return _m("svet|%s|%s|%s|%s" % [id, mierka, farba.to_html(), drsnost], func():
		var m: StandardMaterial3D
		if Z.ma_sadu(id):
			# na Nízkej a Strednej stačia v dedine textúry 1024 px (4× menej pamäte), od Vysokej plné
			m = Z.material_sady(id, Vector2.ONE, farba, false, 1024 if kvalita <= 1 else 0).duplicate()
		else:
			m = StandardMaterial3D.new()
			m.albedo_color = farba
			m.roughness = 0.85
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / mierka
		m.uv1_triplanar_sharpness = 4.0
		if drsnost >= 0.0:
			m.roughness_texture = null
			m.roughness = drsnost
		return m)


## Omietka fasády: hrubá vápenná omietka z fotky (svetlejšia, preto trochu stlmená farba).
## Fotka má veľké sivé mapy (dom potom vyzerá opustene), preto sa jej kontrast stlmí – ostane
## zrnitosť omietky a len náznak nerovnej farby.
func _omietka(mierka: float, farba: Color) -> Material:
	if not Z.ma_sadu("white_plaster_rough_01"):
		return _svet("painted_plaster_wall", mierka, farba)
	return _m("omietka|%s|%s" % [mierka, farba.to_html()], func():
		var m: StandardMaterial3D = _svet("white_plaster_rough_01", mierka * 0.8, farba).duplicate()
		m.albedo_texture = _jemna_omietka()
		m.albedo_color = Color(farba.r * 0.92, farba.g * 0.92, farba.b * 0.92)
		return m)


static var _om_tex: Texture2D = null


static func _jemna_omietka() -> Texture2D:
	if _om_tex == null:
		var t: Texture2D = Z.textura("materialy/white_plaster_rough_01_diff.jpg", true, 1024)
		var img: Image = t.get_image() if t else null
		if img == null or img.is_empty():
			return t
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.adjust_bcs(1.0, 0.38, 0.0)
		img.adjust_bcs(1.28, 1.0, 1.0)
		img.generate_mipmaps()
		_om_tex = ImageTexture.create_from_image(img)
	return _om_tex


func _farba(c: int) -> Color:
	return Color.hex((c << 8) | 0xff)


func _tex(cesta: String) -> Texture2D:
	return load(cesta) if ResourceLoader.exists(cesta) else null


func _jednofarebny(c: int, drsnost := 0.7, kov := 0.0) -> StandardMaterial3D:
	return _m("jf|%d|%s|%s" % [c, drsnost, kov], func():
		var m := StandardMaterial3D.new()
		m.albedo_color = _farba(c)
		m.roughness = drsnost
		m.metallic = kov
		m.set_meta("jf", true)   # jednofarebný – pri zlepovaní ide farba do vrcholov
		return m)


func _ziari(c: Color, sila: float) -> StandardMaterial3D:
	return _m("ziari|%s|%s" % [c.to_html(), sila], func():
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = sila
		return m)


# --- obloha, mesiac, hmla --------------------------------------------------------

func _prostredie() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var ob := _tex("res://textury/dedina_obloha.hdr")
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://shadery/obloha_dedina.gdshader")
	pm.set_shader_parameter("panorama", ob)
	# hviezda má mať na každej obrazovke asi dva body (zvislé zorné pole 55°)
	var vyska := float(DisplayServer.window_get_size().y) if DisplayServer.window_get_size().y > 200 else 1080.0
	pm.set_shader_parameter("bod", clampf(0.72 / vyska, 0.0003, 0.0012))
	sky.sky_material = pm
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.background_mode = Environment.BG_SKY if ob else Environment.BG_COLOR
	env.background_color = Color.hex(0x070910ff)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if ob else Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.hex(0x7f90b8ff)
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = expozicia(true)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.1
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.8
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.3
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.2
	env.sdfgi_energy = 0.8
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.85
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# nočný opar: svetlá lámp majú v ňom kužele, diaľka sa stráca v modrastej hmle
	env.volumetric_fog_density = 0.012
	hmla_zaklad = env.volumetric_fog_density
	# neutrálna farba: do modra ho zafarbí sám mesiac. S modrým oparom bolo pole za dedinou z výšky sýtomodré ako jazero.
	env.volumetric_fog_albedo = Color(0.78, 0.75, 0.76)
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_sky_affect = 0.0
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color.hex(0x10141dff)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	kam_atr = CameraAttributesPractical.new()
	we.camera_attributes = kam_atr
	add_child(we)
	pouzi_kvalitu()
	env.fog_enabled = true   # vonku hmla aj pri vyššej kvalite (diaľka splýva s oblohou)
	# mesiac: rovnaký smer ako na oblohe (azimut 338°, výška 17°) – dlhé tiene po ulici
	var mesiac := DirectionalLight3D.new()
	mesiac.name = "Mesiac"
	mesiac.light_color = Color.hex(0x9fb4ffff)
	mesiac.light_energy = 0.32
	mesiac.shadow_enabled = true
	mesiac.shadow_blur = 2.0
	mesiac.directional_shadow_max_distance = 70.0
	mesiac.light_volumetric_fog_energy = 0.42
	add_child(mesiac)
	var az := deg_to_rad(-22.0)
	var el := deg_to_rad(17.0)
	var k_mesiacu := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	mesiac.look_at_from_position(k_mesiacu * 10.0, Vector3.ZERO)
	if opengl:
		# bez objemovej hmly by bola noc na starom počítači čierna: opar nahradí obyčajná hmla, jasnejšia obloha a mesiac
		env.background_energy_multiplier = 2.6
		env.ambient_light_energy = 0.75
		env.fog_light_color = Color(0.2, 0.235, 0.32)
		env.fog_density = 0.011
		mesiac.light_energy = 0.55


func _rozostri_dialku() -> bool:
	return false


## Kvalita grafiky vonku. Ultra: všetko naplno – globálne osvetlenie (svetlo lámp sa odráža
## od cesty a stien), presné odrazy v mlákach. Nižšie kvality:
## drahé efekty, ktoré vonku takmer nevidno, sú vypnuté. Hmla vždy (diaľka splýva s oblohou).
func pouzi_kvalitu() -> void:
	super.pouzi_kvalitu()
	if env:
		var ultra := kvalita >= 3
		env.sdfgi_enabled = ultra and not opengl
		env.ssil_enabled = false   # odrazené svetlo vonku počíta globálne osvetlenie (SSIL by od značiek zafarbil steny)
		env.fog_enabled = true
		env.ssr_max_steps = 96 if ultra else 40
		env.volumetric_fog_length = 64.0 if ultra else 48.0
	for p in _dymy:
		if is_instance_valid(p):
			_nastav_dym(p)
	for l in _svetla_auta:
		if is_instance_valid(l):
			l.visible = kvalita >= 1
	if is_inside_tree() and not dvere.is_empty():
		_optimalizuj()


# --- zem: tráva, ulica, chodníky, námestie --------------------------------------------

func _zem() -> void:
	var trava := _svet("withered_grass" if Z.ma_sadu("withered_grass") else "leafy_grass", 3.0, Color(0.62, 0.66, 0.55))
	# steblá sa proti mesiacu neligocú ako hladina (bez toho vyzerala lúka ako modré jazero)
	(trava as StandardMaterial3D).metallic_specular = 0.06
	# starý počítač (OpenGL) osvetlí jednu sieť najviac ôsmimi lampami, zem sa mu preto skladá z dielov
	var nx := 16 if opengl else 1
	var nz := 8 if opengl else 1
	for ix in nx:
		for iz in nz:
			var pl := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(320.0 / nx, 160.0 / nz) + Vector2.ONE * 0.02   # malý presah, aby na spoji nebola čiara
			pl.mesh = pm
			pl.material_override = trava
			pl.position = Vector3((ix + 0.5) * 320.0 / nx - 160.0, 0, (iz + 0.5) * 160.0 / nz - 80.0)
			add_child(pl)
	# ulica: mokrý asfalt s mlákami (odrážajú sa v ňom lampy)
	var asf := StandardMaterial3D.new()
	var at := _tex("res://textury/asfalt.png")
	var ar := _tex("res://textury/asfalt_r.png")
	if at:
		asf.albedo_texture = at
	else:
		asf.albedo_color = Color(0.11, 0.11, 0.12)
	if ar:
		asf.roughness_texture = ar
		asf.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	asf.roughness = 1.0 if ar else 0.55
	asf.uv1_triplanar = true
	asf.uv1_world_triplanar = true
	asf.uv1_scale = Vector3.ONE / 7.0
	var dl := ULICA_X.y - ULICA_X.x
	_pas_ulice(0.04, 6.0, asf, 0.02, 0.0)
	# cesta pokračuje aj za dedinou – do tmy medzi poľami
	kvader(ULICA_X.x + 158.0, 0.04, 6.0, asf, Vector3((ULICA_X.x - 158.0) * 0.5, 0.02, 0.0), null, false)
	kvader(158.0 - ULICA_X.y, 0.04, 6.0, asf, Vector3((ULICA_X.y + 158.0) * 0.5, 0.02, 0.0), null, false)
	# stredová čiara (prerušovaná) a okraje
	var biela := _jednofarebny(0xd8d6cc, 0.6)
	var x := -156.0
	while x < 154.0:
		# na priechode pre chodcov (pri škole) je stredová čiara prerušená
		if x + 3.0 < 41.6 or x > 46.4:
			kvader(3.0, 0.005, 0.12, biela, Vector3(x + 1.5, 0.043, 0.0), null, false)
		x += 6.0
	# chodníky so zámkovou dlažbou a obrubníky
	var dlazba := _svet("concrete_pavement", 2.0, Color(0.62, 0.64, 0.66)) if Z.ma_sadu("concrete_pavement") else _svet("large_floor_tiles_02", 1.6, Color(0.55, 0.55, 0.56))
	(dlazba as StandardMaterial3D).roughness = 0.62   # vlhká dlažba po daždi – jemne sa leskne
	var obrub := _jednofarebny(0x9c9a94, 0.8)
	for s in [-1.0, 1.0]:
		_pas_ulice(0.12, 1.6, dlazba, 0.06, s * 3.85)
		_pas_ulice(0.15, 0.14, obrub, 0.075, s * 3.07)
	# námestie: veľká dlažba, uprostred stará lipa s lavicou (namestie.gd)
	var nd := _svet("large_floor_tiles_02", 2.4, Color(0.62, 0.6, 0.58))
	(nd as StandardMaterial3D).roughness = 0.6
	kvader(NAMESTIE.size.x, 0.1, NAMESTIE.size.y, nd, Vector3(NAMESTIE.position.x + NAMESTIE.size.x * 0.5, 0.05, NAMESTIE.position.y + NAMESTIE.size.y * 0.5), null, false)
	budovy_mapa.append({"druh": "cesta", "r": Rect2(ULICA_X.x, -3.0, dl, 6.0)})
	budovy_mapa.append({"druh": "chodnik", "r": Rect2(ULICA_X.x, -4.65, dl, 1.6)})
	budovy_mapa.append({"druh": "chodnik", "r": Rect2(ULICA_X.x, 3.05, dl, 1.6)})
	budovy_mapa.append({"druh": "namestie", "r": NAMESTIE})
	_tvrde.append(Rect2(ULICA_X.x, -4.7, dl, 9.4))
	_tvrde.append(Rect2(-158.0, -3.0, 316.0, 6.0))
	_tvrde.append(NAMESTIE)


## Pás pozdĺž celej ulice (cesta, chodník, obrubník); pre OpenGL po kusoch.
func _pas_ulice(v: float, sirka: float, mat: Material, y: float, z: float) -> void:
	var n := 8 if opengl else 1
	var dl := (ULICA_X.y - ULICA_X.x) / n
	for i in n:
		kvader(dl + (0.02 if n > 1 else 0.0), v, sirka, mat, Vector3(ULICA_X.x + (i + 0.5) * dl, y, z), null, false)


# --- budovy ------------------------------------------------------------------------

## Bod v súradniciach budovy (x pozdĺž priečelia, z dopredu od stredu) → svet.
func _bod(b: Dictionary, lx: float, ly: float, lz: float) -> Vector3:
	var ry: float = b["ry"]
	var o := Vector3(lx, ly, lz).rotated(Vector3.UP, ry)
	return Vector3(b["x"], 0, b["z"]) + o


var _fas_dom := {}


func _budova(b: Dictionary) -> void:
	if _fas == null:
		_fas = FASADY.new(self)
	_fas_dom = FASADY.dom(str(b["id"]))
	var g := skupina(Vector3(b["x"], 0, b["z"]), b["ry"])
	g.name = "Budova_" + str(b["id"])
	var w: float = b["w"]
	var d: float = b["d"]
	var h: float = b["h"]
	var typ: String = b["typ"]
	var stena: Material
	match typ:
		"stodola":
			stena = _svet("weathered_brown_planks", 1.6, Color(0.82, 0.74, 0.66))
		"dielna":
			stena = _omietka(2.5, _farba(b["stena"]))
		_:
			stena = _omietka(2.5, _farba(b["stena"]))
	# múry (pevný kváder) a sokel
	# (bez zrazených hrán – na styku so štítom by zostala viditeľná ryha)
	TVD.bx(g, Vector3(w, h, d), stena, Vector3(0, h * 0.5, 0))
	var sokel := _svet("rustic_stone_wall_02", 1.2, Color(0.62, 0.6, 0.57)) if typ in ["stary", "pivnica", "kostol", "fara", "stodola"] else _omietka(2.0, _farba(b["stena"]).darkened(0.35))
	kvader(w + 0.08, 0.55, d + 0.08, sokel, Vector3(0, 0.275, 0), g)
	# strecha
	var sklon: float = b.get("sklon", 0.72)
	if typ == "dielna":
		_strecha_pultova(g, w, d, h)
	else:
		_strecha(g, w, d, h, sklon, bool(b.get("stit", false)), _farba(b["strecha"]))
	_fas.priecelie(g, b, _mat_cache.get("strecha|%s" % _farba(b["strecha"]).to_html(), _svet("planks_037a", 1.0)))
	# komín
	if typ in ["stary", "dom", "pivnica", "novy", "fara", "urad"]:
		var vrch: float = h + (d if b.get("stit", false) else d) * 0.5 * tan(sklon) * 0.55
		kvader(0.55, 1.6, 0.55, _svet("red_brick_03", 0.8, Color(0.8, 0.72, 0.68)), Vector3(w * 0.22, vrch, -d * 0.12), g)
		kvader(0.68, 0.1, 0.68, _jednofarebny(0x55524e), Vector3(w * 0.22, vrch + 0.82, -d * 0.12), g)
		# v novembri sa kúri – z väčšiny komínov sa dymí
		if budovy.find(b) % 4 != 3:
			_dym(g, Vector3(w * 0.22, vrch + 0.95, -d * 0.12))
	# okná na priečelí (a na školách aj na poschodí)
	var svieti: bool = stav_kapitol.get(int(b["kap"]), "") == "hotovo" if int(b["kap"]) >= 0 and not b.has("ved") else true
	var vzor: Array = b.get("svieti", [])
	var oi := 0
	for ox in b.get("okna", []):
		var zap: bool = svieti and (vzor.is_empty() or bool(vzor[oi % vzor.size()]))
		if (int(b["kap"]) < 0 or b.has("ved")) and not vzor.is_empty():
			zap = bool(vzor[oi % vzor.size()])
		_okno_von(g, float(ox), 1.55 if h < 5.0 else 1.6, d * 0.5, zap, typ)
		oi += 1
	for ox in b.get("okna2", []):
		_okno_von(g, float(ox), 4.7, d * 0.5, svieti and oi % 3 != 1, typ)
		oi += 1
	# bočné okná
	if typ in ["dom", "stary", "pivnica", "novy", "fara", "skolka"]:
		for sx in [-1.0, 1.0]:
			var bo := Node3D.new()
			g.add_child(bo)
			bo.position = Vector3(sx * w * 0.5, 0, 0)
			bo.rotation.y = sx * PI / 2
			_okno_von(bo, -d * 0.12, 1.55, 0.0, svieti and sx > 0.0, typ)
	if typ != "kostol":
		_dvere_von(g, b, svieti and (not b.has("ved") or stav_kapitol.get(int(b["kap"]), "") == "hotovo"))
	match typ:
		"stodola":
			_stodola(g, b)
		"dielna":
			_dielna(g, b)
		"zbrojnica":
			_zbrojnica(g, b)
		"kostol":
			_kostol(g, b)
		"skola":
			_fas.tabula(g, "ZÁKLADNÁ ŠKOLA LIPOVEC", Vector3(0, 3.02, d * 0.5), 3.4, 0.42, 0.28, 0xf4f3ec, Color(0.12, 0.18, 0.34), 0x1d3a78)
		"skolka":
			_fas.tabula(g, "MATERSKÁ ŠKOLA", Vector3(2.7, 2.56, d * 0.5), 1.8, 0.29, 0.2, 0xf7f7f2, Color(0.16, 0.36, 0.6), 0x3f8fc4)
			_ihrisko(b)
		"kulturny":
			_napis(g, "KULTÚRNY DOM", Vector3(0, h - 0.6, d * 0.5 + 0.06), 0.7, Color(0.36, 0.16, 0.12))
		"urad":
			_fas.tabula(g, "OBECNÝ ÚRAD LIPOVEC", Vector3(0, 2.63, d * 0.5), 2.3, 0.32, 0.2, 0xf4f3ec, Color(0.12, 0.18, 0.34), 0x1d3a78)
			_fas.uradna_tabula(g, Vector3(-4.4, 0, d * 0.5 + 2.3))
			pevne.append(_aabb_sveta(b, Vector3(-4.4, 1.0, d * 0.5 + 2.3), Vector3(2.1, 2.0, 0.25)))
			_dvor_jarmok(b)
		"pivnica":
			for ox in [0.2, 2.4]:
				# pivničné okienka tesne nad zemou
				kvader(0.7, 0.32, 0.06, _jednofarebny(0x16181c, 0.3), Vector3(ox, 0.3, d * 0.5 + 0.04), g)
				kvader(0.82, 0.06, 0.1, _jednofarebny(0xbfbcb4), Vector3(ox, 0.13, d * 0.5 + 0.06), g)
	# predzáhradka s plotom a chodníkom k dverám
	if typ != "kostol" and b["id"] != "fara":
		_predzahradka(b)
	_detaily_domu(g, b)
	budovy_mapa.append({"druh": "budova", "id": b["id"], "kap": b["kap"], "x": b["x"], "z": b["z"], "w": w, "d": d, "ry": b["ry"], "farba": _farba(b["strecha"]), "typ": typ})


## Sedlová strecha: hrebeň pozdĺž priečelia (alebo kolmo naň, keď je štít do ulice), so štítmi.
func _strecha(g: Node3D, w: float, d: float, h: float, sklon: float, stit: bool, farba: Color) -> void:
	var pres := 0.45   # presah strechy
	var dlzka := (w if not stit else d) + 2 * pres * 0.6
	var polsirka := (d if not stit else w) * 0.5
	var vyska := polsirka * tan(sklon)
	var mat := _m("strecha|%s" % farba.to_html(), func():
		if farba.s > 0.3 and Z.ma_sadu("clay_roof_tiles_02"):
			# pálená škridla z fotky, zafarbená smerom k farbe strechy domu
			var ms: StandardMaterial3D = Z.material_sady("clay_roof_tiles_02", Vector2(0.45, 0.45), Color.WHITE.lerp(farba.lightened(0.35), 0.55), false, 1024 if kvalita <= 1 else 0).duplicate()
			ms.normal_scale = 1.3
			return ms
		var m := StandardMaterial3D.new()
		var t := _tex("res://textury/strecha_skridla.png")
		var n := _tex("res://textury/strecha_skridla_n.png")
		m.albedo_color = farba.lightened(0.25) if t else farba
		if t:
			m.albedo_texture = t
		if n:
			m.normal_enabled = true
			m.normal_texture = n
			m.normal_scale = 1.4
		m.roughness = 0.82
		m.uv1_scale = Vector3(1.6, 1.6, 1)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		return m)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# dve roviny strechy (s presahom), hrúbka cez spodnú plochu
	for s in [-1.0, 1.0]:
		var a := Vector3(-dlzka * 0.5, h + vyska, 0)
		var b2 := Vector3(dlzka * 0.5, h + vyska, 0)
		var c := Vector3(dlzka * 0.5, h - pres * tan(sklon), s * (polsirka + pres))
		var e := Vector3(-dlzka * 0.5, h - pres * tan(sklon), s * (polsirka + pres))
		var sklz := (polsirka + pres) / cos(sklon)
		_stvoruholnik(st, [a, b2, c, e], [Vector2(0, 0), Vector2(dlzka, 0), Vector2(dlzka, sklz), Vector2(0, sklz)], s < 0.0)
	var mi := MeshInstance3D.new()
	st.generate_normals()
	st.generate_tangents()
	mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
	mi.material_override = mat
	if stit:
		mi.rotation.y = PI / 2
	g.add_child(mi)
	# spodok strechy (podbitie) a čelné dosky
	var drevo := _svet("planks_037a", 1.0, Color(0.5, 0.4, 0.32))
	var stl := SurfaceTool.new()
	stl.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		var a := Vector3(-dlzka * 0.5, h + vyska - 0.14, 0)
		var b2 := Vector3(dlzka * 0.5, h + vyska - 0.14, 0)
		var c := Vector3(dlzka * 0.5, h - pres * tan(sklon) - 0.14, s * (polsirka + pres))
		var e := Vector3(-dlzka * 0.5, h - pres * tan(sklon) - 0.14, s * (polsirka + pres))
		_stvoruholnik(stl, [a, b2, c, e], [Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], s > 0.0)
	var mp := MeshInstance3D.new()
	stl.generate_normals()
	mp.mesh = preload("res://skripty/polia.gd").hotovo(stl)
	mp.material_override = drevo
	if stit:
		mp.rotation.y = PI / 2
	g.add_child(mp)
	# štíty (trojuholníky múru pod strechou)
	var stena_mat: Material = (g.get_child(0) as MeshInstance3D).material_override
	var sts := SurfaceTool.new()
	sts.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pol := (w if not stit else d) * 0.5
	for s in [-1.0, 1.0]:
		var p0 := Vector3(s * pol, h, -polsirka)
		var p1 := Vector3(s * pol, h, polsirka)
		var p2 := Vector3(s * pol, h + vyska, 0)
		var n := Vector3(s, 0, 0)
		for p in ([p0, p1, p2] if s > 0.0 else [p0, p2, p1]):
			sts.set_normal(n)
			sts.add_vertex(p)
	var ms := MeshInstance3D.new()
	ms.mesh = preload("res://skripty/polia.gd").hotovo(sts)
	ms.material_override = stena_mat
	if stit:
		ms.rotation.y = PI / 2
	g.add_child(ms)
	if stit:
		# vetracie okienko v štíte: drevený rám s lamelami
		var drevo_ok := _svet("planks_037a", 1.0, Color(0.42, 0.33, 0.26))
		var tma := _jednofarebny(0x121212, 0.95)
		for zs in [1.0, -1.0]:
			var oz: float = zs * (pol + 0.03)
			var y0 := h + vyska * 0.34
			kvader(0.72, 0.52, 0.06, drevo_ok, Vector3(0, y0, oz), g)
			kvader(0.6, 0.4, 0.02, tma, Vector3(0, y0, oz + zs * 0.025), g, false)
			for i in 4:
				var l := kvader(0.6, 0.07, 0.025, drevo_ok, Vector3(0, y0 - 0.15 + i * 0.1, oz + zs * 0.04), g, false)
				l.rotation.x = -0.6 * zs
	# hrebenáč a odkvapy
	var hreben := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.13
	hc.bottom_radius = 0.13
	hc.height = dlzka
	hc.radial_segments = 10
	hreben.mesh = hc
	hreben.material_override = _jednofarebny(farba.to_rgba32() >> 8, 0.8)
	hreben.rotation.z = PI / 2
	hreben.position = Vector3(0, h + vyska + 0.02, 0)
	var os := Node3D.new()
	if stit:
		os.rotation.y = PI / 2
	g.add_child(os)
	os.add_child(hreben)
	var zlab := _jednofarebny(0x7c7f82, 0.35, 0.6)
	for s in [-1.0, 1.0]:
		var ok := MeshInstance3D.new()
		var oc := CylinderMesh.new()
		oc.top_radius = 0.07
		oc.bottom_radius = 0.07
		oc.height = dlzka
		oc.radial_segments = 8
		ok.mesh = oc
		ok.material_override = zlab
		ok.rotation.z = PI / 2
		ok.position = Vector3(0, h - pres * tan(sklon) - 0.08, s * (polsirka + pres - 0.05))
		os.add_child(ok)
	# zvodové rúry pri predných rohoch: z odkvapu šikmo k múru, dole popri ňom a kolenom od domu
	var roh := (w if not stit else d) * 0.5 - 0.16
	var yo := h - pres * tan(sklon) - 0.1
	var zo := polsirka + pres - 0.05
	var zm := polsirka + 0.1
	var rury := [[roh, 1.0], [-roh, 1.0]] if not stit else [[-roh, 1.0], [-roh, -1.0]]
	for r in rury:
		var xl: float = r[0]
		var s: float = r[1]
		var hore := Vector3(xl, yo, s * zo)
		var pri_mure := Vector3(xl, yo - 0.38, s * zm)
		var dole := Vector3(xl, 0.32, s * zm)
		var koleno := Vector3(xl, 0.1, s * (zm + 0.24))
		_rura(hore, pri_mure, 0.045, zlab, os)
		_rura(pri_mure, dole, 0.045, zlab, os)
		_rura(dole, koleno, 0.045, zlab, os)
		for y in [1.0, yo - 0.9]:
			if y > 0.6 and y < yo - 0.5:
				_rura(Vector3(xl, y, s * (polsirka + 0.01)), Vector3(xl, y, s * zm), 0.012, zlab, os)


## Rúra (valec s 8 stenami) medzi dvoma bodmi.
func _rura(a: Vector3, b: Vector3, r: float, mat: Material, rodic: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	cm.radial_segments = 8
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	rodic.add_child(mi)
	var smer := (b - a).normalized()
	var bok := smer.cross(Vector3.FORWARD) if absf(smer.dot(Vector3.FORWARD)) < 0.95 else smer.cross(Vector3.RIGHT)
	bok = bok.normalized()
	mi.transform = Transform3D(Basis(bok, smer, bok.cross(smer)).orthonormalized(), (a + b) * 0.5)
	return mi


func _stvoruholnik(st: SurfaceTool, p: Array, uv: Array, obrat: bool) -> void:
	var poradie := [0, 1, 2, 0, 2, 3] if not obrat else [0, 2, 1, 0, 3, 2]
	for i in poradie:
		st.set_uv(uv[i])
		st.add_vertex(p[i])


## Pultová strecha (dielňa): plech, mierny sklon dozadu.
func _strecha_pultova(g: Node3D, w: float, d: float, h: float) -> void:
	var plech := _svet("metal_009", 1.5, Color(0.42, 0.45, 0.5), 0.45)
	var mi := kvader(w + 0.6, 0.08, d + 0.6, plech, Vector3(0, h + 0.3, 0), g)
	mi.rotation.x = 0.1


## Okno zvonku: rám, parapet, sklo – rozsvietené (teplé svetlo, záclona) alebo tmavé so odrazom oblohy.
func _okno_von(g: Node3D, x: float, y: float, z: float, svieti: bool, typ: String) -> void:
	var sirka := 1.1
	var vyska := 1.3 if typ not in ["skola", "kulturny"] else 1.6
	var sklo: Material
	var hsh := int(absf(x * 13.0 + z * 5.0 + g.position.x * 3.1 + g.position.z * 1.3))
	if svieti:
		var variant := int(absf(x * 7.0 + z * 3.0 + g.position.x * 1.7 + g.position.z)) % 3
		# v niektorých oknách svieti len lampička na parapete (izba za ňou je tmavá)
		var lampicka := hsh % 5 == 0 and typ not in ["skola", "kulturny", "kostol", "dielna"]
		sklo = _m("okno_svieti%d%s" % [variant, "l" if lampicka else ""], func():
			var m := StandardMaterial3D.new()
			var gt := _okno_textura(variant, lampicka)
			m.albedo_texture = gt
			m.albedo_color = Color(0.16, 0.13, 0.1)
			m.emission_enabled = true
			m.emission_texture = gt
			# farba × textúra (pri predvolenom sčítaní by sa k textúre pridala biela a okno by bolo biele)
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission = Color(1, 1, 1)
			m.emission_energy_multiplier = 1.6   # teplé svetlo izby – nie prepálený biely obdĺžnik
			m.roughness = 0.05   # hladké sklo: odlesk čelovky či lampy je malý a ostrý
			m.metallic_specular = 0.35
			return m)
	elif hsh % 2 == 0 and typ not in ["kostol", "dielna"]:
		# stiahnutá roleta – celá alebo do polovice
		var cast: float = [1.0, 0.55, 0.8][hsh % 3]
		sklo = _m("okno_roleta%d" % (hsh % 3), func():
			var m := StandardMaterial3D.new()
			m.albedo_texture = _roleta_textura(cast)
			m.roughness = 0.42
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			return m)
	else:
		sklo = _m("okno_tma", func():
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.03, 0.035, 0.05)
			m.roughness = 0.06
			m.metallic = 0.6
			return m)
	_fas.okno(g, x, y, z, sirka, vyska, sklo, _fas_dom)


## Rozsvietené okno zvnútra: teplé svetlo lampy pod stropom, záclona hore a závesy po stranách
## (so záhybmi), dole tmavší parapet. Tri farby závesov, nech okná v dedine nie sú rovnaké.
## Plastová roleta (lamely) stiahnutá zhora po „cast“ výšky okna, pod ňou tmavé sklo.
func _roleta_textura(cast: float) -> ImageTexture:
	var w := 64
	var h := 96
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for py in h:
		var v := py / float(h - 1)
		for px in w:
			var c: Color
			if v <= cast:
				var lamela := fposmod(py, 6.0) / 6.0
				var tien := 0.78 + 0.22 * sin(lamela * PI)
				c = Color(0.74, 0.72, 0.68) * tien
				if lamela > 0.86:
					c = c * 0.55
				if v > cast - 0.03:
					c = Color(0.55, 0.54, 0.52)   # spodná lišta rolety
			else:
				c = Color(0.03, 0.035, 0.05)
			img.set_pixel(px, py, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _okno_textura(variant: int, lampicka := false) -> ImageTexture:
	var w := 64
	var h := 96
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var zaves: Color = [Color(0.95, 0.88, 0.74), Color(0.78, 0.36, 0.26), Color(0.55, 0.62, 0.42)][variant % 3]
	var svetlo := Color(1.0, 0.66, 0.34)
	for py in h:
		var v := py / float(h - 1)
		for px in w:
			var u := px / float(w - 1)
			# svetlo izby: najsilnejšie hore v strede (lampa), k okrajom a dolu slabne
			var d := Vector2((u - 0.5) * 1.3, (v - 0.28) * 0.9).length()
			var c := svetlo * clampf(1.08 - d * 1.1, 0.25, 1.0)
			# záclona cez celé okno (jemná, priesvitná, so zvislými záhybmi)
			var zah := 0.78 + 0.22 * sin(u * 70.0)
			c = c.lerp(Color(1.0, 0.9, 0.76) * zah * c.r, 0.3)
			# závesy po stranách – hustá látka so záhybmi, svetlo cez ňu presvitá slabšie
			var okraj := minf(u, 1.0 - u)
			if okraj < 0.17:
				var fald := 0.55 + 0.45 * absf(sin(u * 46.0 + 0.6))
				c = (zaves * svetlo * 0.62) * fald * (0.75 + 0.25 * (1.0 - v))
			# horná garnižová lišta a tieň parapetu dole
			if v < 0.05:
				c = c * 0.35
			if v > 0.9:
				c = c * lerpf(1.0, 0.55, (v - 0.9) / 0.1)
			if lampicka:
				# stolová lampička na parapete: tienidlo, nožička a žiara okolo; zvyšok izby je tmavý
				var dx := px - w * 0.5
				var dy := py - h * 0.72
				var ziara := exp(-sqrt(dx * dx + dy * dy) / 17.0)
				c = c * 0.2 + Color(1.0, 0.7, 0.36) * ziara * 0.62
				var pol := 6.5 + (dy + 9.0) * 0.32      # tienidlo sa nadol rozširuje
				if dy > -9.0 and dy < 6.0 and absf(dx) < pol:
					c = Color(1.0, 0.84, 0.55) * (1.0 - 0.18 * absf(dx) / pol)
				elif dy >= 6.0 and dy < 20.0 and absf(dx) < (1.3 if dy < 17.0 else 5.0):
					c = Color(0.16, 0.09, 0.05)
			img.set_pixel(px, py, Color(clampf(c.r, 0, 1), clampf(c.g, 0, 1), clampf(c.b, 0, 1)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Vchodové dvere s kľučkou, striežkou a svetlom; pre kapitoly aj tabuľa a plávajúca značka.
func _dvere_von(g: Node3D, b: Dictionary, svieti: bool) -> void:
	var d: float = b["d"]
	var x: float = b["dv"]
	var typ: String = b["typ"]
	var siroke := typ in ["stodola"]
	var sirka := 2.8 if siroke else 1.05
	var vyska := 3.0 if siroke else 2.15
	# krídlo dverí na pántoch (otvorí sa, keď hráč vchádza)
	var pant := Node3D.new()
	pant.name = "Pant"
	pant.position = Vector3(x - sirka * 0.5, 0, d * 0.5 + 0.04)
	g.add_child(pant)
	# dvere stoja na prahu (8 cm) – pri otváraní von tak krídlo neprejde cez podestu
	var prah := 0.0 if siroke else 0.08
	if siroke:
		_fas.vrata(pant, sirka, vyska)
		var tram := _svet("rough_wood", 1.0, Color(0.42, 0.31, 0.23))
		kvader(sirka + 0.6, 0.24, 0.2, tram, Vector3(x, vyska + 0.12, d * 0.5 + 0.08), g)
		for s2 in [-1.0, 1.0]:
			kvader(0.2, vyska, 0.16, tram, Vector3(x + s2 * (sirka * 0.5 + 0.1), vyska * 0.5, d * 0.5 + 0.07), g)
	elif typ != "kostol":
		_fas.dvere(g, b, pant, x, sirka, vyska, d * 0.5, svieti)
	# prah, podesta pred dverami a rohožka (podesta je o kúsok vyššie ako chodníček, nech sa neprekrývajú)
	if not siroke:
		kvader(sirka, prah, 0.12, _jednofarebny(0x6f6c67, 0.7), Vector3(x, prah * 0.5, d * 0.5 + 0.04), g, false)
		kvader(sirka + 0.7, prah, 0.85, _jednofarebny(0x8d8a84, 0.85), Vector3(x, prah * 0.5, d * 0.5 + 0.525), g, false)
		kvader(0.85, 0.015, 0.5, _jednofarebny(0x3b2f26, 0.95), Vector3(x, prah + 0.0075, d * 0.5 + 0.45), g, false)
	# striežka a lampáš nad dverami (svieti, keď je zákazka hotová)
	_fas.strieska(g, b, x, vyska + 0.3, d * 0.5, sirka, _mat_cache.get("strecha|%s" % _farba(b["strecha"]).to_html(), _svet("planks_037a", 1.0)))
	var lampa := Vector3(x + sirka * 0.5 + 0.42, vyska - 0.22, d * 0.5 + 0.1)
	_fas.lampas(g, lampa, svieti)
	if svieti:
		var l := OmniLight3D.new()
		l.light_color = Color.hex(0xffd29aff)
		l.light_energy = 1.4
		l.omni_range = 6.0
		l.omni_attenuation = 1.6
		l.light_volumetric_fog_energy = 1.2
		l.position = lampa + Vector3(0, -0.05, 0.25)
		l.set_meta("tien", true)
		g.add_child(l)
		if int(b["kap"]) >= 0 and int(b["kap"]) == porucha_kap:
			_porucha_svetlo = l
	var kap_i: int = b["kap"]
	if kap_i < 0:
		return
	var uzol := Node3D.new()
	uzol.name = "Dvere"
	g.add_child(uzol)
	uzol.position = Vector3(x, 0, d * 0.5)
	# neviditeľná „klikacia“ plocha pred dverami (obrys pre zameranie)
	var cl := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sirka + 0.2, vyska, 0.3)
	cl.mesh = bm
	cl.position = Vector3(0, vyska * 0.5, 0.15)
	cl.visible = true
	cl.material_override = _m("neviditelny", func():
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0, 0, 0, 0)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return m)
	cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	uzol.add_child(cl)
	var von := Vector3(0, 0, 1).rotated(Vector3.UP, float(b["ry"]))
	var spawn := _bod(b, x, 0, d * 0.5 + 1.6)
	# po výstupe z domu stojí hráč kúsok pred dverami a pozerá do ulice
	dvere.append({"uzol": uzol, "kap": kap_i, "id": b["id"], "pant": pant, "spawn": spawn, "yaw": atan2(-von.x, -von.z)})
	# plávajúca značka nad dverami: žltá = nová zákazka, zelená = hotovo, šedá = zamknuté
	var stav: String = stav_kapitol.get(kap_i, "zamknute")
	var zn := _znacka_dveri("porucha" if kap_i == porucha_kap else stav)
	g.add_child(zn)
	zn.position = Vector3(x, vyska + 1.25, d * 0.5 + 0.45)
	_znacky_dveri.append(zn)
	zn.add_to_group("znacky_dveri")
	if b.has("ved") and stav == "hotovo":
		# nový zvonček vedľa dverí: dá sa naň zazvoniť aj zvonka
		var zo := preload("res://skripty/pristroje.gd").zvoncek_tlacidlo()
		zo.name = "Zvonec"
		for mi in zo.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visibility_range_end = 24.0
		g.add_child(zo)
		zo.position = Vector3(x + sirka * 0.5 + 0.42, 1.22, d * 0.5 + 0.012)
		zvonec = zo


func _znacka_dveri(stav: String) -> Node3D:
	var f: Color = {"nova": Color(1.0, 0.82, 0.12), "hotovo": Color(0.23, 0.83, 0.35), "zamknute": Color(0.45, 0.47, 0.5), "porucha": Color(1.0, 0.16, 0.06)}[stav]
	var n := Node3D.new()
	n.name = "Znacka"
	var mi := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.17
	pm.height = 0.5
	pm.radial_segments = 4
	pm.rings = 2
	mi.mesh = pm
	mi.material_override = _ziari(f, 2.5 if stav != "zamknute" else 0.4)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED   # značka nesmie zafarbiť pol domu odrazeným svetlom
	n.add_child(mi)
	# bez vlastného svetla: žiariaca značka svieti sama (svetlo by zafarbilo stenu a štít domu)
	n.set_meta("stav", stav)
	return n


## Nápis na budove (písmená ako výrezy z plechu).
func _napis(g: Node3D, text: String, p: Vector3, velkost: float, farba: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = PISMO_T
	l.font_size = 96
	l.pixel_size = velkost / 96.0
	l.modulate = farba
	l.outline_size = 0
	l.position = p
	l.shaded = true
	l.double_sided = false
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	g.add_child(l)


# --- zvláštne budovy ------------------------------------------------------------

func _stodola(g: Node3D, b: Dictionary) -> void:
	var d: float = b["d"]
	# balíky sena a ohrada pred maštaľou
	for i in 4:
		var p := Vector3(-6.0 + i * 1.3, 0, d * 0.5 + 2.2 + (i % 2) * 0.4)
		var nab := preload("res://skripty/nabytok.gd").new(self)
		var sg := skupina(p, 0.12 * (i - 1.5), g)
		for poschodie in (2 if i == 1 else 1):
			nab.balik(sg, Vector3(0, poschodie * 0.46, 0), 0.1 * poschodie, i * 7 + poschodie)


func _dielna(g: Node3D, b: Dictionary) -> void:
	var d: float = b["d"]
	_fas.brana(g, -1.2, d * 0.5, 3.2, 2.4, 0x8f979b, true, false)
	_fas.tabula(g, "KOVÁČ · OPRAVY", Vector3(1.0, 2.86, d * 0.5), 1.9, 0.34, 0.24, 0x23262b, Color(0.95, 0.9, 0.78), 0x8a5a2a)
	var s := skupina(Vector3(1.6, 0, d * 0.5 + 0.9), 0.3, g)
	if not model_do("old_tyre", s, Vector3(0.65, 0.22, 0.65)):
		valec(0.32, 0.2, _jednofarebny(0x1b1b1c, 0.9), Vector3(0, 0.1, 0), s)


func _zbrojnica(g: Node3D, b: Dictionary) -> void:
	var w: float = b["w"]
	var d: float = b["d"]
	var h: float = b["h"]
	for x in [-3.6, 0.4]:
		_fas.brana(g, x, d * 0.5, 3.4, 3.1, 0xa8231b, true, stav_kapitol.get(int(b["kap"]), "") == "hotovo")
	_fas.tabula(g, "HASIČSKÁ ZBROJNICA", Vector3(-1.6, h - 0.62, d * 0.5), 4.2, 0.46, 0.34, 0xf4f3ec, Color(0.66, 0.1, 0.08), 0xb3261e)
	# sušiaca veža hadíc s malou strieškou a sirénou
	var vez := _omietka(2.5, _farba(b["stena"]))
	kvader(2.6, 11.0, 2.6, vez, Vector3(w * 0.5 + 1.3, 5.5, -d * 0.25), g)
	var str_mat := _jednofarebny(0x6a3a2d, 0.8)
	var ihlan := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 2.2
	cm.height = 1.8
	cm.radial_segments = 4
	ihlan.mesh = cm
	ihlan.material_override = str_mat
	ihlan.position = Vector3(w * 0.5 + 1.3, 11.9, -d * 0.25)
	ihlan.rotation.y = PI / 4
	g.add_child(ihlan)
	valec(0.28, 0.35, _jednofarebny(0x9aa0a6, 0.35, 0.8), Vector3(w * 0.5 + 1.3, 11.2, -d * 0.25 + 1.4), g)


func _kostol(g: Node3D, b: Dictionary) -> void:
	var d: float = b["d"]
	var h: float = b["h"]
	var biela := _omietka(3.0, _farba(b["stena"]))
	var vz := d * 0.5 + 1.6
	_fas.kostol(g, b, biela, zvon_ide)
	for s in [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		_fas.cifernik(g, Vector3(0, 15.9, vz) + s * 2.2, Vector3(0, atan2(s.x, s.z), 0), 1.05, zvon_ide)
		# ručičky ukazujú skutočný čas (otáčajú sa okolo osi kolmej na ciferník)
		var ruc := _jednofarebny(0x1a1a1a, 0.5)
		var os := Node3D.new()
		# Tri ciferníky v jednom dome: každý potrebuje vlastné meno. S rovnakým ho Godot druhým dvom zmenil,
		# _zlep() ich potom nespoznal ako pohyblivé a bočné hodiny stáli na dvanástej.
		os.name = "Hodiny%d" % _hodiny.size()
		os.set_meta("pohyblive", true)
		g.add_child(os)
		os.position = Vector3(0, 15.9, vz) + s * 2.25
		os.basis = Basis(Vector3.UP.cross(s), Vector3.UP, s)
		var hod := Node3D.new()
		os.add_child(hod)
		var mn := Node3D.new()
		os.add_child(mn)
		kvader(0.075, 0.46, 0.02, ruc, Vector3(0, 0.17, 0.0), hod, false)
		kvader(0.05, 0.68, 0.02, ruc, Vector3(0, 0.27, 0.014), mn, false)
		kvader(0.11, 0.11, 0.03, ruc, Vector3(0, 0, 0.01), os, false)
		_hodiny.append([hod, mn])


func _ihrisko(b: Dictionary) -> void:
	# pieskovisko, šmykľavka a hojdačka pri škôlke
	var p := _bod(b, -9.5, 0, 1.0)
	var g := skupina(p, b["ry"])
	kvader(2.4, 0.25, 2.4, _jednofarebny(0x6b4a2e, 0.9), Vector3(0, 0.125, 0), g)
	kvader(2.1, 0.05, 2.1, _jednofarebny(0xd8c189, 0.95), Vector3(0, 0.22, 0), g)
	var hoj := skupina(Vector3(-3.6, 0, -1.2), 0.0, g)
	var kov := _jednofarebny(0x2f6fd6, 0.4, 0.5)
	for sx in [-1.0, 1.0]:
		var n := kvader(0.08, 2.4, 0.08, kov, Vector3(sx * 1.1, 1.2, 0.4), hoj)
		n.rotation.x = 0.3
		var n2 := kvader(0.08, 2.4, 0.08, kov, Vector3(sx * 1.1, 1.2, -0.4), hoj)
		n2.rotation.x = -0.3
	kvader(2.3, 0.08, 0.08, kov, Vector3(0, 2.32, 0), hoj)
	kvader(0.5, 0.05, 0.25, _jednofarebny(0xe33d2e), Vector3(0, 0.55, 0), hoj)


func _dvor_jarmok(b: Dictionary) -> void:
	# dvor pri úrade: stánky na jarmok so pruhovanými strieškami
	var g := skupina(_bod(b, -10.0, 0, 0.5), b["ry"])
	var farby := [0xb8302a, 0x2a5fae, 0x2f7f45]
	for i in 3:
		var s := skupina(Vector3(-2.6 + i * 2.6, 0, -1.0 + (i % 2) * 0.6), 0.0, g)
		_fas.stanok(s, farby[i], i)
	# svetielka natiahnuté nad stánkami
	_svetielka_odkvap(g, 8.2, 2.86, 0.35, false, 3)
	var tyc := _jednofarebny(0x4a3a2c, 0.85)
	for sx in [-4.05, 4.05]:
		valec(0.035, 3.0, tyc, Vector3(sx, 1.5, 0.35), g)
	var predch := Vector3(-4.05, 2.88, 0.35)
	for i in range(1, 29):
		var xd := lerpf(-4.05, 4.05, i / 28.0)
		var td := fposmod(xd + 3.9, 1.15) / 1.15
		var bd := Vector3(xd, 2.88 - 0.4 * td * (1.0 - td), 0.35)
		_rura(predch, bd, 0.005, tyc, g)
		predch = bd


## Predzáhradka: drevený plot s bránkou oproti dverám a dláždený chodník k dverám.
func _predzahradka(b: Dictionary) -> void:
	var d: float = b["d"]
	var w: float = b["w"]
	var x_dv: float = b["dv"]
	# vzdialenosť od priečelia k plotu pri chodníku (ulica má okraj na |z| = 4,7)
	var front_z: float = absf(float(b["z"])) - d * 0.5
	var k_plotu: float = front_z - 4.9
	if absf(float(b["ry"])) > 1.0 and absf(absf(float(b["ry"])) - PI) > 0.1:
		return   # budova bokom k ulici (fara) – plot nemá
	if k_plotu < 1.0 or k_plotu > 9.0:
		return
	var plot_z := d * 0.5 + k_plotu
	var g := skupina(Vector3(b["x"], 0, b["z"]), b["ry"])
	# laty majú vlákna po dĺžke (drevo z dosiek by na nich robilo priečne pásy)
	var drevo := _svet("oak_veneer_01", 1.1, Color(0.44, 0.38, 0.33) if b["typ"] in ["stary", "stodola", "pivnica"] else (Color(0.46, 0.36, 0.28) if b["typ"] != "novy" else Color(0.3, 0.31, 0.33)))
	var dlzka := w + 3.0
	var branka := 1.3
	# laty v dvoch častiach (vľavo a vpravo od bránky)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _fas.latka(0.09, 1.0, 0.025, b["typ"] in ["stary", "pivnica"])
	var pozicie := []
	var x := -dlzka * 0.5
	while x <= dlzka * 0.5:
		if absf(x - x_dv) > branka * 0.5:
			pozicie.append(x)
		x += 0.16
	mm.instance_count = pozicie.size()
	for i in pozicie.size():
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(pozicie[i], 0.55, plot_z)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = drevo
	g.add_child(mmi)
	for y in [0.3, 0.85]:
		var l1: float = (x_dv - branka * 0.5) - (-dlzka * 0.5)
		var l2: float = dlzka * 0.5 - (x_dv + branka * 0.5)
		kvader(l1, 0.07, 0.04, drevo, Vector3(-dlzka * 0.5 + l1 * 0.5, y, plot_z - 0.03), g)
		kvader(l2, 0.07, 0.04, drevo, Vector3(x_dv + branka * 0.5 + l2 * 0.5, y, plot_z - 0.03), g)
	# pri novších domoch rastú za plotom tuje (na strane, kde nie sú smetné nádoby)
	if b["typ"] == "novy":
		var od := -dlzka * 0.5 + 0.15
		var po := x_dv - branka * 0.5 - 0.35
		if po - od > 1.5:
			var zp := skupina(Vector3((od + po) * 0.5, 0, plot_z - 0.42), PI / 2, g)
			preload("res://skripty/zelen.gd").plot(zp, po - od, 1.28, 0.56, -1.0)
			pevne.append(_aabb_sveta(b, Vector3((od + po) * 0.5, 0.65, plot_z - 0.42), Vector3(po - od, 1.3, 0.6)))
	# stĺpiky bránky a bočné ploty
	for sx in [-1.0, 1.0]:
		kvader(0.14, 1.25, 0.14, _svet("rustic_stone_wall_02", 0.8, Color(0.6, 0.58, 0.55)), Vector3(x_dv + sx * branka * 0.5, 0.62, plot_z), g)
	# súpisné číslo (modrá smaltovaná tabuľka) na ľavom stĺpiku a poštová schránka na plote vedľa neho
	var i_b := budovy.find(b)
	var cislo: int = [112, 47, 63, 18, 205, 91, 134, 7, 76, 158, 23, 99, 141, 36, 88, 170, 54][i_b % 17]
	var stlp := Vector3(x_dv - branka * 0.5, 0, plot_z + 0.07)
	kvader(0.13, 0.1, 0.012, _jednofarebny(0x1d4f91, 0.3, 0.2), stlp + Vector3(0, 1.06, 0.006), g, false)
	var c := Label3D.new()
	c.text = str(cislo)
	c.font = PISMO_T
	c.font_size = 64
	c.pixel_size = 0.075 / 64.0
	c.modulate = Color(0.96, 0.96, 0.94)
	c.outline_size = 0
	c.shaded = true
	c.double_sided = false
	c.position = stlp + Vector3(0, 1.058, 0.014)
	c.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	g.add_child(c)
	# smetné nádoby za plotom vedľa bránky (čierna na zmesový, niekde aj žltá na plasty)
	for k in (2 if i_b % 3 == 0 else 1):
		var nad := Vector3(x_dv + branka * 0.5 + 0.62 + k * 0.62, 0, plot_z - 0.5)
		var fn: int = 0x2b2d30 if k == 0 else 0xd9b41c
		kvader(0.5, 0.88, 0.56, _jednofarebny(fn, 0.55), nad + Vector3(0, 0.48, 0), g)
		kvader(0.55, 0.05, 0.62, _jednofarebny(fn, 0.5), nad + Vector3(0, 0.945, 0.02), g)
		kvader(0.4, 0.04, 0.05, _jednofarebny(0x1d1e20, 0.5), nad + Vector3(0, 0.9, -0.3), g)
		for sx in [-0.2, 0.2]:
			var kol := valec(0.075, 0.05, _jednofarebny(0x111213, 0.8), nad + Vector3(sx, 0.075, -0.24), g)
			kol.rotation.z = PI / 2
		pevne.append(_aabb_sveta(b, nad + Vector3(0, 0.5, 0), Vector3(0.56, 1.0, 0.62)))
		TVD.tien_zem(g, 0.5, 0.56, nad)
	var farba_schr: int = [0x2f5d3a, 0x7a2e22, 0x2a4d7a, 0x55595e, 0x8a6a2a][i_b % 5]
	var schr := Vector3(x_dv - branka * 0.5 - 0.32, 0, plot_z + 0.075)
	kvader(0.3, 0.36, 0.12, _jednofarebny(farba_schr, 0.45, 0.35), schr + Vector3(0, 0.9, 0), g, false)
	kvader(0.33, 0.03, 0.15, _jednofarebny(farba_schr, 0.45, 0.35), schr + Vector3(0, 1.095, 0.01), g, false)
	kvader(0.18, 0.018, 0.005, _jednofarebny(0x101113, 0.4), schr + Vector3(0, 1.0, 0.062), g, false)
	# chodník z dlaždíc od bránky k dverám
	var dl := _svet("large_floor_tiles_02", 1.2, Color(0.5, 0.49, 0.48))
	(dl as StandardMaterial3D).roughness = 0.66
	kvader(1.2, 0.06, k_plotu + 0.2, dl, Vector3(x_dv, 0.03, d * 0.5 + k_plotu * 0.5), g, false)
	var chod := _aabb_sveta(b, Vector3(x_dv, 0.03, d * 0.5 + k_plotu * 0.5), Vector3(1.2, 0.06, k_plotu + 0.2))
	_tvrde.append(Rect2(chod.position.x, chod.position.z, chod.size.x, chod.size.z))
	# tabuľa zákazky pri bránke
	if int(b["kap"]) >= 0:
		_tabula(g, b, Vector3(x_dv + branka * 0.5 + 0.66, 0, plot_z + 0.15))
	for s in [-1.0, 1.0]:
		pevne.append(_aabb_sveta(b, Vector3((s * (dlzka * 0.5) + (x_dv + s * branka * 0.5)) * 0.5, 0.6, plot_z), Vector3(absf(s * dlzka * 0.5 - (x_dv + s * branka * 0.5)), 1.2, 0.2)))


## Tabuľa s číslom a menom zákazky (a hviezdičkami, keď je hotová).
func _tabula(g: Node3D, b: Dictionary, p: Vector3) -> void:
	if "--bez_tabul" in OS.get_cmdline_user_args():
		return   # snímky do menu: bez nápisov kapitol
	var t := skupina(p, 0.0, g)
	var drevo := _svet("planks_037a", 1.0, Color(0.55, 0.42, 0.32))
	_fas.stlpik_tabule(t)
	var kap_i: int = b["kap"]
	var stav: String = stav_kapitol.get(kap_i, "zamknute")
	var l := Label3D.new()
	l.font = PISMO
	l.pixel_size = 0.0042
	_tabula_v_jazyku(l, func() -> Array:
		var h = get_meta("hra", null)
		var meno := ""
		if h and kap_i < h.kapitoly.size():
			meno = JZ.t(str(h.kapitoly[kap_i]["short"]))
		var riadok3 := ""
		var hv := -1
		match stav:
			"hotovo":
				if kap_i == porucha_kap:
					riadok3 = JZ.t("Porucha")
				else:
					hv = int(get_meta("hviezdy", {}).get(str(kap_i), 0))
			"nova":
				riadok3 = JZ.t("Nová zákazka")
			_:
				riadok3 = JZ.t("Zamknuté")
		return [[JZ.t("Vedľajšia úloha") if b.has("ved") else JZ.t("Kapitola %d") % (kap_i + 1), meno, riadok3], hv])
	l.modulate = Color(0.98, 0.95, 0.86)
	l.outline_modulate = Color(0.12, 0.09, 0.06)
	l.position = Vector3(0, 1.45, 0.085)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	t.add_child(l)


## Tabuľa, ktorá sa po zmene jazyka uprostred dediny napíše nanovo (hra.zmen_jazyk). riadky() → [[text, …], hviezdičky]
func _tabula_v_jazyku(l: Label3D, riadky: Callable) -> void:
	var napis := func(x: Label3D) -> void:
		for hv in x.get_children():
			hv.queue_free()
		var q: Array = riadky.call()
		_text_tabule(x, q[0], q[1])
	napis.call(l)
	l.set_meta("preloz", napis)
	l.add_to_group("prelozit")


## Text na tabuľu 1,2 × 0,8 m: najväčšie písmo, pri ktorom sa celý zmestí (dlhé riadky sa
## zalomia medzi slovami) – v každom jazyku, aj keď je meno zákazky dlhé.
## hviezdy ≥ 0: namiesto posledného riadku tri hviezdičky, získané zlaté a chýbajúce tmavé.
func _text_tabule(l: Label3D, riadky: Array, hviezdy := -1, max_w := 262.0, max_h := 176.0) -> void:
	var fs := 46
	var vysledok := PackedStringArray()
	while true:
		vysledok.clear()
		var ok := true
		for r in riadky:
			var riadok := ""
			for sl in str(r).split(" "):
				var skuska: String = sl if riadok == "" else riadok + " " + sl
				if PISMO.get_string_size(skuska, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= max_w:
					riadok = skuska
					continue
				if riadok != "":
					vysledok.append(riadok)
				riadok = sl
				if PISMO.get_string_size(sl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
					ok = false
			vysledok.append(riadok)
		if fs <= 22 or (ok and vysledok.size() * PISMO.get_height(fs) <= max_h):
			break
		fs -= 2
	l.font_size = fs
	l.outline_size = maxi(4, fs / 6)
	if hviezdy >= 0:
		vysledok[vysledok.size() - 1] = "\u00a0"      # miesto na hviezdičky (celkom prázdny riadok by sa nerátal)
	l.text = "\n".join(vysledok)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	if hviezdy < 0:
		return
	var krok := PISMO.get_string_size("★", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 1.12 * l.pixel_size
	for i in 3:
		var h := Label3D.new()
		h.font = PISMO
		h.font_size = fs
		h.pixel_size = l.pixel_size
		h.text = "★"
		h.modulate = Color(1.0, 0.82, 0.24) if i < hviezdy else Color(0.2, 0.16, 0.12)
		h.outline_size = l.outline_size if i < hviezdy else 0
		h.outline_modulate = Color(0.12, 0.09, 0.06)
		h.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		h.position = Vector3((i - 1) * krok, -(vysledok.size() - 1) * 0.5 * PISMO.get_height(fs) * l.pixel_size, 0)
		l.add_child(h)


func _aabb_sveta(b: Dictionary, stred: Vector3, vel: Vector3) -> AABB:
	var c := _bod(b, stred.x, stred.y, stred.z)
	var v := vel.rotated(Vector3.UP, float(b["ry"])).abs()
	return AABB(c - v * 0.5, v)


# --- námestie --------------------------------------------------------------------

func _namestie() -> void:
	preload("res://skripty/namestie.gd").postav(self)


# --- lampy a vedenie ---------------------------------------------------------------

## Betónové stĺpy vedenia na severnom okraji ulice; na každom lampa nad cestu.
func _lampy_a_vedenie() -> void:
	var beton := _svet("concrete_floor_worn_001", 1.0, Color(0.72, 0.71, 0.68))
	var vrchy := []
	for x in LAMPY:
		var p := Vector3(x, 0, -4.4)
		_lampa_blika = x == LAMPY[1]
		var s := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.1
		cm.bottom_radius = 0.17
		cm.height = 9.0
		cm.radial_segments = 10
		s.mesh = cm
		s.material_override = beton
		s.position = p + Vector3(0, 4.5, 0)
		add_child(s)
		# konzola s izolátormi
		kvader(1.6, 0.1, 0.1, _jednofarebny(0x5c5f63, 0.5, 0.5), p + Vector3(0, 8.6, 0), null, true)
		for ix in [-0.7, -0.25, 0.25, 0.7]:
			valec(0.045, 0.16, _jednofarebny(0xe8e4da, 0.2), p + Vector3(ix, 8.73, 0))
		vrchy.append(p + Vector3(0, 8.82, 0))
		_lampa_na_stlpe(p, 6.8)
		await _oddych()
		pevne.append(AABB(p - Vector3(0.25, 0, 0.25), Vector3(0.5, 3.0, 0.5)))
	# vodiče medzi stĺpmi (prevesené)
	var drot := _jednofarebny(0x2a2c2f, 0.4, 0.6)
	for i in vrchy.size() - 1:
		for ix in [-0.7, -0.25, 0.25, 0.7]:
			var a: Vector3 = vrchy[i] + Vector3(ix, 0, 0)
			var b2: Vector3 = vrchy[i + 1] + Vector3(ix, 0, 0)
			var m := (a + b2) * 0.5 - Vector3(0, 0.9, 0)
			var mi := MeshInstance3D.new()
			mi.mesh = KBL.krivka(a, m, b2, 0.012, 24, 4)
			mi.material_override = drot
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
		await _oddych()
	for q in STLPY_NAMESTIE:
		_kandelaber(Vector3(q.x, 0, q.y))
		await _oddych()


func _lampa_na_stlpe(p: Vector3, y: float) -> void:
	var kov := _jednofarebny(0x6d7177, 0.4, 0.7)
	var rameno := kvader(0.08, 0.08, 1.7, kov, p + Vector3(0, y, 0.85), null, true)
	rameno.rotation.x = -0.12
	kvader(0.5, 0.16, 0.7, _jednofarebny(0x3d4045, 0.45, 0.5), p + Vector3(0, y + 0.05, 1.75), null, true)
	var panel := kvader(0.4, 0.03, 0.55, _ziari(Color(1.0, 0.86, 0.62), 9.0), p + Vector3(0, y - 0.04, 1.75), null, false)
	var l := SpotLight3D.new()
	l.light_color = Color.hex(0xffd8a0ff)
	l.light_energy = 11.0
	l.spot_range = 17.0
	l.spot_angle = 64.0
	l.spot_angle_attenuation = 0.9
	l.light_volumetric_fog_energy = 2.0
	l.shadow_enabled = false
	l.set_meta("tien", true)
	add_child(l)
	l.position = p + Vector3(0, y - 0.1, 1.75)
	l.rotation.x = -PI / 2
	if _lampa_blika:
		# po búrke blikajúca lampa: vlastný materiál (nezlepí sa s ostatnými) a bzučanie
		var bm := (panel.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		panel.material_override = bm
		panel.name = "Blik"
		_blik_lampa = l
		_blik_mat = bm
		var bz := AudioStreamPlayer3D.new()
		bz.stream = load("res://zvuky/bzucanie.wav")
		bz.volume_db = -14.0
		bz.unit_size = 3.0
		bz.max_distance = 22.0
		add_child(bz)
		bz.position = l.position
		_blik_zvuk = bz


## Keď je v kultúrnom dome zapojený reproduktor, na námestí spoza múrov tlmene počuť tancovačku.
func _tancovacka() -> void:
	if stav_kapitol.get(5, "") != "hotovo":
		return
	var st = load("res://zvuky/polka.ogg")
	var h = get_meta("hra", null)
	if st == null or h == null:
		return
	st.loop = true
	if AudioServer.get_bus_index("ZaStenou") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "ZaStenou")
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 520.0
		lp.resonance = 0.4
		AudioServer.add_bus_effect(i, lp)
	for b in budovy:
		if int(b["kap"]) == 5:
			var a := AudioStreamPlayer3D.new()
			a.name = "Tancovacka"
			a.stream = st
			a.bus = "ZaStenou"
			a.unit_size = 7.0
			a.max_distance = 34.0
			a.volume_db = h.zv.v_priestore(float(h.nastavenia.get("hudba", 45.0))) + 1.0
			a.set_meta("db", 1.0)
			a.add_to_group("hudba3d")      # posuvník Hudba platí hneď aj tu
			a.position = Vector3(float(b["x"]), 2.0, float(b["z"]) + float(b["d"]) * 0.5)
			a.autoplay = true
			add_child(a)
			# blízko kultúrneho domu hudba v pozadí ustúpi, aby sa dve skladby nebili
			var cas := Timer.new()
			cas.wait_time = 0.4
			cas.autostart = true
			a.add_child(cas)
			cas.timeout.connect(func():
				if h.hrac and is_instance_valid(h.hrac) and h.zv:
					var d: float = Vector2(h.hrac.global_position.x - a.global_position.x, h.hrac.global_position.z - a.global_position.z).length()
					h.zv.stlm_hudbu(d < (19.0 if h.zv.stlmena else 16.0)))
			a.tree_exiting.connect(func():
				if is_instance_valid(h) and h.zv:
					h.zv.stlm_hudbu(false))


## Kandeláber na námestí (nižší, s guľou).
func _kandelaber(p: Vector3) -> void:
	var kov := _jednofarebny(0x23262b, 0.4, 0.7)
	valec(0.07, 3.6, kov, p + Vector3(0, 1.8, 0))
	valec(0.16, 0.4, kov, p + Vector3(0, 0.2, 0))
	var g := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	g.mesh = sm
	g.material_override = _ziari(Color(1.0, 0.9, 0.72), 4.0)
	g.position = p + Vector3(0, 3.85, 0)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	var l := OmniLight3D.new()
	l.light_color = Color.hex(0xffe0b0ff)
	# svetlo dopadne až na dlažbu – pod kandelábrom je teplý kruh ako na skutočnom námestí
	l.light_energy = 3.6
	l.omni_range = 12.0
	l.omni_attenuation = 1.1
	l.light_volumetric_fog_energy = 1.5
	l.position = p + Vector3(0, 3.8, 0)
	l.set_meta("tien", true)
	add_child(l)
	pevne.append(AABB(p - Vector3(0.25, 0, 0.25), Vector3(0.5, 3.0, 0.5)))


# --- stromy ----------------------------------------------------------------------

const STROMY := [
	[-60.0, -24.0, 0], [-44.0, -26.0, 1], [-30.0, -23.0, 0], [-16.0, -25.0, 1], [-4.0, -18.0, 0],
	[0.0, -36.0, 1], [30.0, -30.0, 1], [40.0, -27.0, 0], [58.0, -26.0, 1], [74.0, -22.0, 0],
	[-62.0, 23.0, 1], [-44.0, 24.0, 0], [-25.0, 24.0, 1], [-4.0, 25.0, 0], [16.0, 22.0, 1],
	[24.0, 9.0, 0], [41.0, 23.0, 0], [58.0, 9.5, 1], [75.0, 22.0, 1], [-74.0, -14.0, 1],
	[-31.5, 23.0, 0], [-44.5, 8.5, 1], [35.0, -8.0, 0], [-46.0, -8.0, 1], [80.0, -10.0, 0],
]


func _stromy() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for s in STROMY:
		var p := Vector3(s[0], 0, s[1])
		if int(s[2]) == 0:
			_smrek(p, rng.randf_range(7.5, 11.5), rng.randf_range(2.1, 2.9), rng)
		else:
			_listnaty_holy(p, rng.randf_range(6.0, 9.0), rng)
		await _oddych()
		pevne.append(AABB(p - Vector3(0.35, 0, 0.35), Vector3(0.7, 3.0, 0.7)))


## Smrek: kmeň, tmavé jadro a praslenovité konáre z kariet s ihličím. Karty sú obojstranné
## a ich normály smerujú od kmeňa von – koruna sa osvetľuje ako objem, nie ako ploché listy.
func _smrek(p: Vector3, vyska: float, sirka: float, rng: RandomNumberGenerator) -> void:
	var kmen := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 0.03
	km.bottom_radius = 0.07 + vyska * 0.016
	km.height = vyska * 0.94
	km.radial_segments = 10
	kmen.mesh = km
	kmen.material_override = _svet("bark_brown_02", 1.0, Color(0.5, 0.42, 0.38))
	kmen.position = p + Vector3(0, vyska * 0.47, 0)
	add_child(kmen)
	# tmavé jadro koruny – cez hustý smrek nie je vidieť oblohu
	var jadro := MeshInstance3D.new()
	var jm := CylinderMesh.new()
	jm.top_radius = 0.02
	jm.bottom_radius = sirka * 0.42
	jm.height = vyska * 0.78
	jm.radial_segments = 10
	jm.rings = 1
	jadro.mesh = jm
	jadro.material_override = _jednofarebny(0x0b140e, 0.95)
	jadro.position = p + Vector3(0, vyska * 0.14 + vyska * 0.39, 0)
	add_child(jadro)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := vyska * 0.09
	var y := y0
	var odtien := rng.randf_range(0.8, 1.05)
	while y < vyska * 0.95:
		var t := (y - y0) / (vyska - y0)
		var n := 6 if t < 0.6 else (5 if t < 0.85 else 4)
		var a0 := rng.randf() * TAU
		for i in n:
			var az := a0 + TAU * i / n + rng.randf_range(-0.25, 0.25)
			var dl := sirka * pow(1.0 - t, 0.85) * rng.randf_range(0.82, 1.08) + 0.3
			var ovis := lerpf(0.45, 0.12, t) + rng.randf_range(-0.08, 0.08)
			_vetva_karta(st, Vector3(0, y, 0), az, ovis, dl, rng.randf_range(-0.35, 0.35), odtien)
			_vetva_karta(st, Vector3(0, y + 0.05, 0), az + rng.randf_range(-0.25, 0.25), ovis * 0.7, dl * 0.82, rng.randf_range(1.0, 1.35) * (1.0 if rng.randf() < 0.5 else -1.0), odtien)
		y += lerpf(0.4, 0.2, t) * rng.randf_range(0.85, 1.15)
	# vrcholec (zvislý výhonok)
	for a in [0.0, PI / 2]:
		_vetva_karta(st, Vector3(0, vyska * 0.86, 0), a, -1.5, vyska * 0.16, 0.0, odtien)
	var mi := MeshInstance3D.new()
	mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
	mi.material_override = _ihlicie_mat()
	mi.position = p
	add_child(mi)


## Jedna vetva: karta s ihličím v dvoch článkoch (pri kmeni ovisnutá, na konci sa dvíha),
## z oboch strán; normály von od kmeňa, pri kmeni tmavšia (tieň vnútri koruny).
func _vetva_karta(st: SurfaceTool, zaklad: Vector3, az: float, ovis: float, dlzka: float, natocenie: float, odtien: float) -> void:
	var vod := Vector3(cos(az), 0, sin(az))
	var napriec := Vector3(-sin(az), 0, cos(az))
	var s1 := (vod * cos(ovis * 1.35) + Vector3.DOWN * sin(ovis * 1.35)).normalized()
	var s2 := (vod * cos(ovis * 0.35) + Vector3.DOWN * sin(ovis * 0.35)).normalized()
	var b0 := zaklad + vod * 0.04
	var b1 := b0 + s1 * dlzka * 0.55
	var b2 := b1 + s2 * dlzka * 0.45
	var sir := dlzka * 0.5
	var q0 := napriec.rotated(s1, natocenie) * sir * 0.5
	var q2 := napriec.rotated(s2, natocenie) * sir * 0.5
	var q1 := (q0 + q2) * 0.5
	var body := [b0 - q0, b0 + q0, b1 - q1, b1 + q1, b2 - q2, b2 + q2]
	var uv := [Vector2(0, 0), Vector2(0, 1), Vector2(0.55, 0), Vector2(0.55, 1), Vector2(1, 0), Vector2(1, 1)]
	var jas := [0.55, 0.55, 0.85, 0.85, 1.0, 1.0]
	var tri := [[0, 2, 1], [1, 2, 3], [2, 4, 3], [3, 4, 5]]
	for strana in [0, 1]:
		for tr in tri:
			var poradie: Array = tr if strana == 0 else [tr[0], tr[2], tr[1]]
			for k in poradie:
				var v: Vector3 = body[k]
				var n := (Vector3(v.x, 0, v.z).normalized() * 0.8 + Vector3.UP * 0.6).normalized()
				st.set_normal(n)
				st.set_uv(uv[k])
				var c: float = jas[k] * odtien
				st.set_color(Color(c, c, c))
				st.add_vertex(v)


## Materiál ihličia: textúra vetvy s vlastnými mipmapami (aby koruna v diaľke neprerieďovala),
## mäkké svetlo cez ihličie a obe strany kariet.
## Vietor v korunách: vrcholky stromov sa pomaly kývu, konce konárov sa jemne chvejú.
const VIETOR_GLSL := """
vec3 vietor_posun(vec3 w, float t) {
	float k = clamp((w.y - 0.6) / 7.0, 0.0, 1.0);
	k *= k;
	float faza = w.x * 0.11 + w.z * 0.07;
	vec2 s = vec2(sin(t * 0.83 + faza), sin(t * 0.61 + faza * 1.3)) * 0.07;
	s += vec2(sin(t * 2.9 + w.x * 1.9 + w.y * 1.1), sin(t * 3.3 + w.z * 1.7 + w.y * 0.9)) * 0.016;
	return vec3(s.x, 0.0, s.y) * k;
}
"""


func _ihlicie_mat() -> Material:
	return _m("ihlicie", func():
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, depth_draw_opaque;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float prah = 0.4;
uniform vec3 podsvit : source_color = vec3(0.04, 0.07, 0.03);
uniform float sila_vetra = 1.0;
uniform float hrana = 0.0;     // karta otočená k oku hranou sa stráca (inak z nej ostane dlhá čiara)
""" + VIETOR_GLSL + """
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * vietor_posun(w, TIME) * sila_vetra;
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * COLOR.rgb;
	float cez = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), normalize(VERTEX)));
	ALPHA = c.a * (hrana > 0.0 ? smoothstep(hrana * 0.5, hrana, cez) : 1.0);
	ALPHA_SCISSOR_THRESHOLD = prah;
	ROUGHNESS = 0.9;
	SPECULAR = 0.06;   // inak ihličie proti mesiacu zbelie, akoby bolo zasnežené
	BACKLIGHT = podsvit;
}
"""
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("tex", _textura_listia("res://textury/smrek_vetva.png"))
		return m)


## Žiarovky na reťazi nad stánkami.
func _svetielka_shader_mat(jas: float, vietor: float) -> ShaderMaterial:
	var sh: Shader = _m("svetielka_shader", func():
		var x := ShaderMaterial.new()
		var q := Shader.new()
		q.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform float jas = 1.5;
uniform float sila_vetra = 0.0;
varying float v_jas;
""" + VIETOR_GLSL + """
void vertex() {
	v_jas = 1.0;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * vietor_posun(w, TIME) * sila_vetra;
}
void fragment() {
	ALBEDO = COLOR.rgb * jas * v_jas;
}
"""
		x.shader = q
		return x).shader
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("jas", jas)
	m.set_shader_parameter("sila_vetra", vietor)
	return m


static var _listie_tex := {}     # cesta → hotová textúra s vlastnými mipmapami

## Textúra s priehľadnosťou, ktorej mipmapy zachovávajú pokrytie: v každej menšej úrovni sa
## priehľadnosť zosilní tak, aby nad prahom ostal rovnaký podiel pixelov ako v plnom rozlíšení.
static func _textura_listia(cesta: String) -> Texture2D:
	if _listie_tex.has(cesta):
		return _listie_tex[cesta]
	var t: Texture2D = load(cesta) if ResourceLoader.exists(cesta) else null
	if t == null:
		return null
	var img := t.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.clear_mipmaps()
	img.generate_mipmaps()
	var data := img.get_data()
	var w := img.get_width()
	var h := img.get_height()
	var prah := 0.4 * 255.0
	var plne := 0
	for i in range(3, w * h * 4, 4):
		if data[i] >= prah:
			plne += 1
	var pokrytie := float(plne) / float(w * h)
	for uroven in range(1, img.get_mipmap_count() + 1):
		var off := img.get_mipmap_offset(uroven)
		var n := maxi(1, w >> uroven) * maxi(1, h >> uroven)
		var hist := PackedInt32Array()
		hist.resize(256)
		for k in n:
			hist[data[off + k * 4 + 3]] += 1
		var ciel := int(pokrytie * n)
		var spolu := 0
		var a := 255
		while a > 1 and spolu + hist[a] < ciel:
			spolu += hist[a]
			a -= 1
		var mierka := prah / float(a)
		if mierka <= 1.0:
			continue
		for k in n:
			var idx := off + k * 4 + 3
			data[idx] = mini(255, int(data[idx] * mierka))
	_listie_tex[cesta] = ImageTexture.create_from_image(Image.create_from_data(w, h, true, Image.FORMAT_RGBA8, data))
	return _listie_tex[cesta]


## Listnatý strom v zime: holé konáre (rozvetvené valčeky v jednej sieti).
func _listnaty_holy(p: Vector3, vyska: float, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_konar(st, Vector3.ZERO, Vector3.UP, vyska * 0.42, 0.2, 0, rng)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = preload("res://skripty/polia.gd").hotovo(st)
	mi.material_override = _svet("bark_brown_02", 0.6, Color(0.55, 0.47, 0.42))
	mi.position = p
	add_child(mi)


var _konce = null      # keď je pole, _konar doň zapisuje konce tenkých konárov (lístie lipy)


func _konar(st: SurfaceTool, od: Vector3, smer: Vector3, dlzka: float, r: float, uroven: int, rng: RandomNumberGenerator) -> void:
	# konár je jemne zalomený v polovici (skutočné konáre nie sú rovné tyče)
	var ohyb := (smer + Vector3(rng.randf_range(-0.18, 0.18), rng.randf_range(-0.05, 0.12), rng.randf_range(-0.18, 0.18))).normalized()
	var stred := od + smer * dlzka * 0.5
	var do_ := stred + ohyb * dlzka * 0.5
	var steny := 6 if uroven < 2 else (5 if uroven < 3 else 4)
	if r > 0.25:
		steny = 12
	# v ohybe majú oba diely spoločný prstenec, inak by na vonkajšej strane ostala medzera
	var spolu := (smer + ohyb).normalized()
	_valcek(st, od, stred, r, r * 0.84, steny, smer, spolu)
	_valcek(st, stred, do_, r * 0.84, r * 0.68, steny, spolu, ohyb)
	smer = ohyb
	if _konce != null and uroven >= 3:
		_konce.append([do_, smer])
	if uroven >= 4:
		return
	var n := 3 if uroven < 3 else 2
	# hlavný konár pokračuje ďalej z konca (kmeň sa nekončí odrezaným pahýľom), ostatné sú odbočky
	_konar(st, do_ - ohyb * r * 0.3, (ohyb + Vector3(rng.randf_range(-0.22, 0.22), 0.12, rng.randf_range(-0.22, 0.22))).normalized(), dlzka * rng.randf_range(0.62, 0.74), r * 0.67, uroven + 1, rng)
	for i in n - 1:
		var odklon := rng.randf_range(0.45, 0.85)
		var okolo := rng.randf() * TAU
		var kolmy := smer.cross(Vector3.RIGHT if absf(smer.x) < 0.9 else Vector3.FORWARD).normalized()
		var novy := smer.rotated(kolmy, odklon).rotated(smer, okolo + i * TAU / (n - 1)).normalized()
		novy = (novy + Vector3.UP * 0.35).normalized()
		# odbočky vyrastajú z druhej polovice konára (presne na jeho zalomenej osi)
		_konar(st, stred.lerp(do_, rng.randf_range(0.15, 1.0)), novy, dlzka * rng.randf_range(0.55, 0.72), r * 0.62, uroven + 1, rng)


## Kúsok konára. os_a, os_b = smer konára na oboch koncoch (kolmo naň leží prstenec).
func _valcek(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, seg := 6, os_a := Vector3.ZERO, os_b := Vector3.ZERO) -> void:
	var os := (b - a).normalized()
	var pom := Vector3.UP if absf(os.y) < 0.8 else Vector3.RIGHT
	var kr := []
	for q in [[os_a, a, ra], [os_b, b, rb]]:
		var o: Vector3 = os if q[0] == Vector3.ZERO else q[0]
		var x := o.cross(pom).normalized()
		var y := o.cross(x)
		var body := []
		for i in seg + 1:
			var u := TAU * (i % seg) / seg
			body.append(q[1] + (x * cos(u) + y * sin(u)) * q[2])
		kr.append(body)
	for i in seg:
		var v := [kr[0][i], kr[0][i + 1], kr[1][i + 1], kr[1][i]]
		for j in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(v[j])


# --- okolie: kopce za dedinou, zastávka ---------------------------------------------

func _okolie() -> void:
	# polia až po obzor a za nimi kopce (rovnaký obrázok ako za oknami v kapitolách); kopce siahajú
	# pod úroveň zeme, aby medzi nimi a poľom nepresvital svetlý pás oblohy
	var pole := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 192.0
	pc.bottom_radius = 192.0
	pc.height = 0.02
	pc.radial_segments = 48
	pc.rings = 1
	pole.mesh = pc
	var lan := StandardMaterial3D.new()
	lan.albedo_color = _farba(0x3d4030)
	lan.roughness = 1.0
	lan.metallic_specular = 0.06
	pole.material_override = lan
	pole.position = Vector3(0, -0.12, 2)
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pole)
	_obzor("res://textury/vyhlad_kopce.png", 188.0, 6, 0.14, Color(2.1, 2.1, 2.0), 0.4)


# --- kolízie ------------------------------------------------------------------------

func _kolizie_dediny() -> void:
	var telo := StaticBody3D.new()
	_telo = telo
	add_child(telo)
	var kvad := func(stred: Vector3, vel: Vector3):
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = vel
		cs.shape = bs
		cs.position = stred
		telo.add_child(cs)
	kvad.call(Vector3(0, -0.5, 0), Vector3(400, 1, 200))
	# okraj dediny (polia za humnami)
	kvad.call(Vector3(0, 2, -44), Vector3(200, 4, 1))
	kvad.call(Vector3(0, 2, 34), Vector3(200, 4, 1))
	kvad.call(Vector3(-88, 2, 0), Vector3(1, 4, 90))
	kvad.call(Vector3(92, 2, 0), Vector3(1, 4, 90))
	for b in BUDOVY:
		var v := Vector3(float(b["w"]) + 0.2, 6.0, float(b["d"]) + 0.2).rotated(Vector3.UP, float(b["ry"])).abs()
		kvad.call(Vector3(b["x"], 3.0, b["z"]), v)
		if b["typ"] == "kostol":
			kvad.call(_bod(b, 0, 9.0, float(b["d"]) * 0.5 + 1.6), Vector3(4.6, 18.0, 4.6))
		if b["typ"] == "zbrojnica":
			kvad.call(_bod(b, float(b["w"]) * 0.5 + 1.3, 5.0, -float(b["d"]) * 0.25), Vector3(2.8, 10.0, 2.8))
	for a in pevne:
		kvad.call(a.get_center(), a.size)


# --- živé detaily ----------------------------------------------------------------------

func _process(dt: float) -> void:
	super._process(dt)
	_cas += dt
	_auto_tik(dt)
	_hodiny_tik()
	_lampa_tik()
	for s in _snimace:
		_snimac_tik(s)
	if _porucha_svetlo and is_instance_valid(_porucha_svetlo):
		# svetlo pri dverách domu s poruchou sa trasie, občas na okamih zhasne
		var tr := sin(_cas * 23.0) * sin(_cas * 7.3) + 0.5 * sin(_cas * 41.0)
		_porucha_svetlo.light_energy = 1.4 * (0.08 if fmod(_cas, 5.3) < 0.35 else clampf(0.75 + 0.35 * tr, 0.2, 1.1))
	for i in _znacky_dveri.size():
		if not is_instance_valid(_znacky_dveri[i]):
			continue
		var z: Node3D = _znacky_dveri[i]
		z.rotation.y += dt * 1.4
		var zakl: float = z.get_meta("y0", z.position.y)
		z.set_meta("y0", zakl)
		z.position.y = zakl + sin(_cas * 2.2 + i) * 0.08


# --- auto, hodiny na kostole, blikajúca lampa --------------------------------------------

## Zaparkované autá pri krajnici: x, z, farba.
const PARKUJUCE := [[31.0, 2.2, 0x1d3557], [-14.0, -2.2, 0xd9dad5]]
const AUTO_KONIEC := 168.0
var _auto: Node3D = null
var _auto_x := 0.0
var _auto_smer := 1.0
var _auto_v := 0.0
var _auto_pauza := 7.0
var _auto_stoji := 0.0
var _auto_trubil := false
var _auto_kolesa: Array = []
var _auto_motor: AudioStreamPlayer3D = null
var _auto_trubka: AudioStreamPlayer3D = null
var _auto_test := false
var _auto_hrac_test := Vector3.INF   # test: poloha „hráča“ bez skutočného hráča
var _hodiny: Array = []
var _lampa_blika := false
var _blik_lampa: SpotLight3D = null
var _blik_mat: StandardMaterial3D = null
var _blik_zvuk: AudioStreamPlayer3D = null
var _blik_do := 0.0
var _blik_dalsia := 4.0
var _blik_zmena := 0.0
var _blik_stav := 1.0


## Auto, ktoré občas prejde dedinou: svieti, pri prechode pre chodcov spomalí,
## zaparkované autá obchádza a pred hráčom na ceste zastaví (a po chvíli zatrúbi).
func _auto_vytvor() -> void:
	var A := preload("res://skripty/nabytok.gd").new(self)
	_auto = Node3D.new()
	_auto.name = "Auto"
	add_child(_auto)
	var g: Node3D = A.auto(0.0, 0.0, 0.0, 0x8a1c1c, false)
	g.get_parent().remove_child(g)
	_auto.add_child(g)
	g.transform = Transform3D.IDENTITY
	_auto_kolesa = g.find_children("Koleso*", "", true, false)
	var predne := StandardMaterial3D.new()
	predne.albedo_color = Color(1.0, 0.97, 0.9)
	predne.emission_enabled = true
	predne.emission = Color(1.0, 0.95, 0.82)
	predne.emission_energy_multiplier = 6.0
	var zadne := StandardMaterial3D.new()
	zadne.albedo_color = Color(0.6, 0.02, 0.02)
	zadne.emission_enabled = true
	zadne.emission = Color(1.0, 0.08, 0.05)
	zadne.emission_energy_multiplier = 3.0
	for sx in [-0.62, 0.62]:
		kvader(0.22, 0.09, 0.012, predne, Vector3(sx * 0.766, 0.612, -2.198), g, false)
		kvader(0.15, 0.075, 0.012, zadne, Vector3(sx * 0.95, 0.752, 2.19), g, false)
		var l := SpotLight3D.new()
		l.light_color = Color(1.0, 0.94, 0.82)
		l.light_energy = 7.0
		l.spot_range = 30.0
		l.spot_angle = 26.0
		l.spot_angle_attenuation = 1.2
		l.shadow_enabled = false
		l.position = Vector3(sx * 0.766, 0.62, -2.3)
		l.rotation.x = -0.09
		g.add_child(l)
		_svetla_auta.append(l)
		l.visible = kvalita >= 1
	var zl := OmniLight3D.new()
	zl.light_color = Color(1.0, 0.1, 0.06)
	zl.light_energy = 0.6
	zl.omni_range = 2.5
	zl.position = Vector3(0, 0.8, 2.6)
	g.add_child(zl)
	_svetla_auta.append(zl)
	zl.visible = kvalita >= 1
	_auto_motor = AudioStreamPlayer3D.new()
	_auto_motor.stream = load("res://zvuky/auto_motor.wav")
	_auto_motor.volume_db = -4.0
	_auto_motor.unit_size = 7.0
	_auto_motor.max_distance = 75.0
	_auto.add_child(_auto_motor)
	_auto_trubka = AudioStreamPlayer3D.new()
	_auto_trubka.stream = load("res://zvuky/auto_trubi.wav")
	_auto_trubka.volume_db = -6.0
	_auto_trubka.unit_size = 8.0
	_auto.add_child(_auto_trubka)
	_auto.visible = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--auto_test="):
			# test: auto stojí na danom mieste (x, smer) – na snímky
			var c := a.split("=")[1].split(",")
			_auto_smer = float(c[1]) if c.size() > 1 else 1.0
			_auto_x = float(c[0])
			_auto_pauza = 0.0
			_auto_test = true
			_auto.visible = true


## Priečna poloha auta (z) v jazdnom pruhu; pri zaparkovanom aute v pruhu ho obíde.
func _auto_pruh(x: float) -> float:
	var zaklad := 1.45 * _auto_smer
	var z := zaklad
	for pa in PARKUJUCE:
		if signf(pa[1]) != signf(zaklad):
			continue
		var od: float = (x - float(pa[0])) * _auto_smer
		var w := smoothstep(-15.0, -6.5, od) * (1.0 - smoothstep(4.5, 12.0, od))
		z = lerpf(zaklad, 0.05 * _auto_smer, w)
	return z


func _auto_tik(dt: float) -> void:
	if _auto == null or not is_instance_valid(_auto):
		return
	if _auto_test:
		_auto.position = Vector3(_auto_x, CESTA_Y, _auto_pruh(_auto_x))
		_auto.rotation.y = atan2(-_auto_smer, -(_auto_pruh(_auto_x + 0.5) - _auto_pruh(_auto_x - 0.5)) * _auto_smer)
		return
	if _auto_pauza > 0.0:
		_auto_pauza -= dt
		if _auto_pauza <= 0.0:
			_auto_x = -AUTO_KONIEC * _auto_smer
			_auto_v = 9.0
			_auto.visible = true
			if _auto_motor and _auto_motor.stream:
				_auto_motor.play()
		return
	var ciel := 9.5
	if absf(_auto_x - 44.0) < 14.0:
		ciel = 5.0   # prechod pre chodcov pri škole
	var z := _auto_pruh(_auto_x)
	var hra_n = get_meta("hra", null)
	var hp := _auto_hrac_test
	if hp == Vector3.INF and hra_n and hra_n.hrac:
		hp = hra_n.hrac.global_position
	if hp != Vector3.INF:
		var pred: float = (hp.x - _auto_x) * _auto_smer
		if pred > -1.5 and pred < 12.0 and absf(hp.z - z) < 1.9:
			ciel = 0.0
	_auto_v = move_toward(_auto_v, ciel, dt * (8.0 if ciel < _auto_v else 2.4))
	if _auto_v < 0.05 and ciel == 0.0:
		_auto_stoji += dt
		if _auto_stoji > 2.5 and not _auto_trubil:
			_auto_trubil = true
			if _auto_trubka and _auto_trubka.stream:
				_auto_trubka.play()
	else:
		_auto_stoji = 0.0
		if _auto_v > 3.0:
			_auto_trubil = false
	_auto_x += _auto_v * dt * _auto_smer
	z = _auto_pruh(_auto_x)
	var dzdx := (_auto_pruh(_auto_x + 0.5) - _auto_pruh(_auto_x - 0.5))
	_auto.position = Vector3(_auto_x, CESTA_Y, z)
	_auto.rotation.y = atan2(-_auto_smer, -dzdx * _auto_smer)
	for k in _auto_kolesa:
		(k as Node3D).rotation.x -= _auto_v * dt / 0.33
	if _auto_motor:
		_auto_motor.pitch_scale = 0.62 + _auto_v / 9.5 * 0.5
	if (_auto_x - AUTO_KONIEC * _auto_smer) * _auto_smer > 0.0:
		# za dedinou zmizne a o chvíľu príde z druhej strany
		_auto.visible = false
		if _auto_motor:
			_auto_motor.stop()
		_auto_smer = -_auto_smer
		_auto_pauza = randf_range(25.0, 70.0)


## Test jazdy auta: prejde dedinu tam aj späť bez nárazu do zaparkovaných áut a pred
## „hráčom“ na ceste zastaví a zatrúbi.
func auto_sim() -> String:
	var dt := 1.0 / 30.0
	var najmenej := 99.0
	var prejazdy := 0
	_auto_hrac_test = Vector3(0, 0, 60)
	for smer in [1.0, -1.0]:
		_auto_smer = smer
		_auto_pauza = dt
		_auto_test = false
		var krokov := 0
		while krokov < 4000:
			_auto_tik(dt)
			krokov += 1
			if _auto_pauza > 0.0 and krokov > 5:
				prejazdy += 1
				break
			if not _auto.visible:
				continue
			for pa in PARKUJUCE:
				if absf(_auto_x - float(pa[0])) < 4.5:
					var medzera := absf(_auto.position.z - float(pa[1])) - 1.78 - 0.04
					najmenej = minf(najmenej, medzera)
	# hráč stojí v pruhu: auto zastaví pred ním
	_auto_smer = 1.0
	_auto_pauza = dt
	_auto_trubil = false
	_auto_hrac_test = Vector3(20.0, 0, 1.45)
	var zastavilo := false
	var odstup := 0.0
	for i in 3000:
		_auto_tik(dt)
		if _auto.visible and _auto_v < 0.05 and _auto_x > 0.0:
			zastavilo = true
		if zastavilo and _auto_trubil:
			break
	odstup = 20.0 - (_auto_x + 2.25)
	_auto_hrac_test = Vector3.INF
	return "prejazdy=%d medzera_pri_zaparkovanych=%.2f zastavilo=%s odstup=%.2f trubil=%s" % [prejazdy, najmenej, zastavilo, odstup, _auto_trubil]


## Ručičky na kostolných hodinách ukazujú skutočný čas.
func _hodiny_tik() -> void:
	if _hodiny.is_empty():
		return
	var t := Time.get_time_dict_from_system()
	var m := float(t["minute"]) + float(t["second"]) / 60.0
	var h := float(int(t["hour"]) % 12) + m / 60.0
	for par in _hodiny:
		if is_instance_valid(par[0]):
			(par[0] as Node3D).rotation.z = -h / 12.0 * TAU
			(par[1] as Node3D).rotation.z = -m / 60.0 * TAU


## Lampa poškodená búrkou: občas sériu bliknutí, pri tom bzučí.
func _lampa_tik() -> void:
	if _blik_lampa == null or not is_instance_valid(_blik_lampa):
		return
	var t := _cas
	if t >= _blik_dalsia:
		_blik_do = t + randf_range(0.5, 1.6)
		_blik_dalsia = t + randf_range(6.0, 16.0)
		if _blik_zvuk and _blik_zvuk.stream and not _blik_zvuk.playing:
			_blik_zvuk.play()
	var stav := 1.0
	if t < _blik_do:
		if t >= _blik_zmena:
			_blik_stav = 0.06 if _blik_stav > 0.5 else 1.0
			_blik_zmena = t + randf_range(0.03, 0.15)
		stav = _blik_stav
	else:
		_blik_stav = 1.0
		if _blik_zvuk and _blik_zvuk.playing and t > _blik_do + 0.3:
			_blik_zvuk.stop()
	_blik_lampa.light_energy = 11.0 * stav
	_blik_mat.emission_energy_multiplier = 9.0 * stav


## Otvorí dvere budovy (keď hráč vchádza).
func otvor_dvere(kap_i: int) -> void:
	for d in dvere:
		if int(d["kap"]) == kap_i and is_instance_valid(d["pant"]):
			var tw := create_tween()
			tw.tween_property(d["pant"], "rotation:y", -1.45, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)



## Výška povrchu pod bodom (dlažba námestia, chodník, cesta), aby postavy nestáli v dlažbe po členky.
func zem_y(p: Vector3) -> float:
	if NAMESTIE.has_point(Vector2(p.x, p.z)):
		return 0.1
	if p.x > ULICA_X.x and p.x < ULICA_X.y and absf(p.z) > 3.0 and absf(p.z) < 4.65:
		return 0.12
	return CESTA_Y if absf(p.z) < 3.0 else 0.0

## Kde sa hráč objaví pred dverami budovy (po kapitole) – poloha a smer pohľadu.
func pred_dverami(kap_i: int) -> Array:
	for d in dvere:
		if int(d["kap"]) == kap_i:
			return [d["spawn"], d["yaw"]]
	return [Vector3(12.5, 0, -6.0), 0.0]



## Statické časti s rovnakým materiálom sa zlepia do jednej siete na štvrť dediny – namiesto
## tisícok malých kresieb je ich pár desiatok. Pohyblivé veci (dvere, značky) ostanú samostatne.
func _zlep() -> void:
	var skupiny := {}
	for mi in find_children("*", "MeshInstance3D", true, false):
		if rozpocet > 0:
			await _oddych()
		if mi.mesh == null or mi.material_override == null or not mi.visible:
			continue
		var n: Node = mi.get_parent()
		var pohyblive := false
		while n != null and n != self:
			if n.has_meta("pohyblive") or n.name in ["Pant", "Znacka", "Dvere", "Auto", "Blik"]:
				pohyblive = true
				break
			n = n.get_parent()
		if pohyblive:
			continue
		var gp: Vector3 = mi.global_position
		var obrys: AABB = mi.global_transform * mi.get_aabb()
		var drobnost := maxf(obrys.size.x, maxf(obrys.size.y, obrys.size.z)) < 1.6
		var stvrt := int(floor((gp.x + 100.0) / (25.0 if drobnost else 50.0)))
		var pas := int(floor((gp.z + 60.0) / 30.0))
		# všetky jednofarebné materiály sa zlepia do jedného: farba ide do vrcholov, drsnosť a kovovosť
		# sa čítajú z maličkej tabuľky (_tabulka_povrchov) – menej samostatných kreslení
		var mat: Material = mi.material_override
		var kl_mat := "jf" if mat.has_meta("jf") else _kluc_textury(mat)
		for si in mi.mesh.get_surface_count():
			var k := "%s|%d|%d|%d|%s" % [kl_mat, mi.cast_shadow, stvrt, pas, drobnost]
			if not skupiny.has(k):
				skupiny[k] = []
			skupiny[k].append([mi, si, drobnost])
	var zmazat := {}
	var inv := global_transform.affine_inverse()
	for k in skupiny:
		if rozpocet > 0:
			await _oddych()
		var zoznam: Array = skupiny[k]
		if zoznam.size() < 2:
			if zoznam[0][2]:
				var jedna: MeshInstance3D = zoznam[0][0]
				_drobnosti.append([jedna, jedna.cast_shadow])
			continue
		var novy := MeshInstance3D.new()
		if (k as String).begins_with("jf|"):
			novy.mesh = _zlep_farebne(zoznam, inv, true)
			novy.material_override = _m("zlep|jf", _material_zlepeny)
			for e in zoznam:
				zmazat[e[0]] = true
		elif _viac_farieb(zoznam):
			# tá istá textúra v rôznych farbách (omietky, nátery, drevo) – farba ide do vrcholov
			novy.mesh = _zlep_farebne(zoznam, inv)
			var tm: StandardMaterial3D = zoznam[0][0].material_override.duplicate()
			tm.albedo_color = Color.WHITE
			tm.vertex_color_use_as_albedo = true
			tm.vertex_color_is_srgb = true
			novy.material_override = _m("zlep|" + str(k).get_slice("|", 0), func(): return tm)
			for e in zoznam:
				zmazat[e[0]] = true
		else:
			if _da_sa_naraz(zoznam):
				novy.mesh = _zlep_farebne(zoznam, inv, false, false)
				for e in zoznam:
					zmazat[e[0]] = true
			else:
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				for e in zoznam:
					var mi: MeshInstance3D = e[0]
					# Siete bez indexov (štíty, strechy, karosérie áut zo SurfaceTool) treba pred
					# zlepením oindexovať: SurfaceTool by ich vrcholy pridal, ale žiadne trojuholníky
					# – zmizli by a cez štít či auto by bolo vidieť oblohu.
					var zdroj: Array = _s_indexom(mi.mesh, e[1])
					st.append_from(preload("res://skripty/polia.gd").ako_siet(zdroj[0]), zdroj[1], inv * mi.global_transform)
					zmazat[mi] = true
				novy.mesh = preload("res://skripty/polia.gd").hotovo(st)
			novy.material_override = zoznam[0][0].material_override
		novy.cast_shadow = zoznam[0][0].cast_shadow
		if zoznam[0][2]:
			# drobnosti (rámy okien, kľučky, parapety…): podľa kvality bez tieňa a v diaľke sa nekreslia
			_drobnosti.append([novy, novy.cast_shadow])
		add_child(novy)
	for mi in zmazat:
		(mi as MeshInstance3D).queue_free()
		if rozpocet > 0:
			await _oddych()
	_polia.clear()
	if "--dedina_test" in OS.get_cmdline_user_args():
		print("TEST DED zlepené: %d sietí → %d skupín" % [zmazat.size(), skupiny.size()])



const TAB_R := 32   # stĺpce tabuľky: drsnosť 0 – 1
const TAB_K := 16   # riadky tabuľky: kovovosť 0 – 1

func _material_zlepeny() -> Material:
	var img := Image.create_empty(TAB_R, TAB_K, false, Image.FORMAT_RGB8)
	for x in TAB_R:
		for y in TAB_K:
			img.set_pixel(x, y, Color(1.0, x / float(TAB_R - 1), y / float(TAB_K - 1)))
	var t := ImageTexture.create_from_image(img)
	var vm := StandardMaterial3D.new()
	vm.vertex_color_use_as_albedo = true
	vm.vertex_color_is_srgb = true
	vm.roughness = 1.0
	vm.roughness_texture = t
	vm.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	vm.metallic = 1.0
	vm.metallic_texture = t
	vm.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	vm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return vm


var _kluce_textur := {}

## Materiály, ktoré sa líšia len farbou, dostanú rovnaký kľúč – dajú sa zlepiť do jednej siete.
## (Priesvitné a svietiace sa nemiešajú.)
func _kluc_textury(m: Material) -> String:
	var id := m.get_instance_id()
	if _kluce_textur.has(id):
		return _kluce_textur[id]
	var k := str(id)
	var sm := m as StandardMaterial3D
	if sm != null and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not sm.emission_enabled \
			and not sm.vertex_color_use_as_albedo and sm.next_pass == null \
			and maxf(sm.albedo_color.r, maxf(sm.albedo_color.g, sm.albedo_color.b)) <= 1.0:
		var cast := PackedStringArray()
		for p in sm.get_property_list():
			var meno: String = p["name"]
			if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE) or meno.begins_with("metadata/") \
					or meno in ["albedo_color", "resource_name", "resource_path", "resource_local_to_scene", "script"]:
				continue
			var v = sm.get(meno)
			cast.append(str((v as Object).get_instance_id()) if v is Object else var_to_str(v))
		k = "tx%d" % "|".join(cast).hash()
	_kluce_textur[id] = k
	return k


func _viac_farieb(zoznam: Array) -> bool:
	var prvy: Material = zoznam[0][0].material_override
	for e in zoznam:
		if e[0].material_override != prvy:
			return true
	return false


## Majú siete len body, normály, dotyčnice a jedny súradnice textúry? (Inak ich zlepí SurfaceTool.)
func _da_sa_naraz(zoznam: Array) -> bool:
	for e in zoznam:
		var arr := _polia_siete(e[0].mesh, e[1])
		for i in Mesh.ARRAY_MAX:
			if arr[i] != null and i not in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX] \
					and arr[i].size() > 0:
				return false
	return true


## Povrch siete s indexmi: ak ich nemá, vráti kópiu s indexmi 0, 1, 2… ([sieť, povrch]).
static func _s_indexom(mesh: Mesh, si: int) -> Array:
	var a: Array = preload("res://skripty/polia.gd").body(mesh, si).duplicate()
	var ii = a[Mesh.ARRAY_INDEX]
	if ii != null and (ii as PackedInt32Array).size() > 0:
		return [mesh, si]
	var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var idx := PackedInt32Array()
	idx.resize(n)
	for i in n:
		idx[i] = i
	a[Mesh.ARRAY_INDEX] = idx
	return [preload("res://skripty/polia.gd").z_poli(a), 0]


## Zlepí siete do jednej – farba každej ide do farby jej vrcholov (ak sa farby líšia).
## S tabulka=true smerujú súradnice textúry do tabuľky povrchov (drsnosť, kovovosť).
## Body, normály a farby sa prerátavajú naraz pre celú sieť (nie bod po bode) – dedina má
## vyše milióna bodov a takto sa zlepí niekoľkonásobne rýchlejšie.
func _zlep_farebne(zoznam: Array, inv: Transform3D, tabulka := false, s_farbou := true) -> ArrayMesh:
	var prvy: StandardMaterial3D = zoznam[0][0].material_override as StandardMaterial3D
	var dotyc := prvy != null and prvy.normal_enabled and not prvy.uv1_triplanar   # reliéf podľa UV potrebuje dotyčnice
	var tang := PackedFloat32Array()
	var maju_tang := true
	var vrcholy := PackedVector3Array()
	var normaly := PackedVector3Array()
	var farby := PackedColorArray()
	var uv := PackedVector2Array()
	var indexy := PackedInt32Array()
	for e in zoznam:
		var mi: MeshInstance3D = e[0]
		var arr: Array = _polia_siete(mi.mesh, e[1])
		var t: Transform3D = inv * mi.global_transform
		var mm := mi.material_override as StandardMaterial3D
		var zaklad := vrcholy.size()
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var pocet := vv.size()
		vrcholy.append_array(t * vv)
		normaly.append_array(_otoc_normaly(t.basis, arr[Mesh.ARRAY_NORMAL], pocet))
		if s_farbou:
			var cc := PackedColorArray()
			cc.resize(pocet)
			cc.fill(mm.albedo_color)
			farby.append_array(cc)
		if dotyc:
			var tt = arr[Mesh.ARRAY_TANGENT]
			if tt != null and (tt as PackedFloat32Array).size() == pocet * 4:
				tang.append_array(_otoc_dotycnice(t.basis, tt))
			else:
				maju_tang = false
		var uu = arr[Mesh.ARRAY_TEX_UV]
		if tabulka:
			var bod := Vector2((roundf(clampf(mm.roughness, 0.0, 1.0) * (TAB_R - 1)) + 0.5) / TAB_R,
				(roundf(clampf(mm.metallic, 0.0, 1.0) * (TAB_K - 1)) + 0.5) / TAB_K)
			var bb := PackedVector2Array()
			bb.resize(pocet)
			bb.fill(bod)
			uv.append_array(bb)
		elif uu != null and (uu as PackedVector2Array).size() == pocet:
			uv.append_array(uu)
		else:
			uv.resize(vrcholy.size())
		var ii = arr[Mesh.ARRAY_INDEX]
		var od := indexy.size()
		if ii == null or (ii as PackedInt32Array).is_empty():
			indexy.resize(od + pocet)
			for i in pocet:
				indexy[od + i] = zaklad + i
		else:
			var pi := (ii as PackedInt32Array).duplicate()   # polia sa odovzdávajú odkazom – zapamätané sa meniť nesmú
			if zaklad > 0:
				for i in pi.size():
					pi[i] += zaklad
			indexy.append_array(pi)
	var polia := []
	polia.resize(Mesh.ARRAY_MAX)
	polia[Mesh.ARRAY_VERTEX] = vrcholy
	polia[Mesh.ARRAY_NORMAL] = normaly
	if s_farbou:
		polia[Mesh.ARRAY_COLOR] = farby
	polia[Mesh.ARRAY_TEX_UV] = uv
	polia[Mesh.ARRAY_INDEX] = indexy
	if dotyc and maju_tang:
		polia[Mesh.ARRAY_TANGENT] = tang
	if dotyc and not maju_tang:
		var st := SurfaceTool.new()
		st.create_from_arrays(polia)
		st.generate_tangents()
		return preload("res://skripty/polia.gd").hotovo(st)
	return preload("res://skripty/polia.gd").z_poli(polia)


var _polia := {}

## Body siete si zapamätá: tá istá doska, tyč či kvetináč sa v dedine opakuje aj stokrát.
func _polia_siete(mesh: Mesh, si: int) -> Array:
	var k := [mesh, si]
	if not _polia.has(k):
		_polia[k] = preload("res://skripty/polia.gd").body(mesh, si)
	return _polia[k]


static func _otoc_normaly(b: Basis, nn, pocet: int) -> PackedVector3Array:
	var von := PackedVector3Array()
	if nn == null or (nn as PackedVector3Array).size() != pocet:
		von.resize(pocet)
		von.fill(Vector3.UP)
		return von
	var m := b.get_scale().abs()
	if absf(m.x - m.y) < 0.0001 * m.x and absf(m.x - m.z) < 0.0001 * m.x:
		# bez deformácie: stačí otočiť (a zrušiť zväčšenie)
		return Transform3D(b.scaled(Vector3.ONE / m.x), Vector3.ZERO) * (nn as PackedVector3Array)
	von = Transform3D(b.inverse().transposed(), Vector3.ZERO) * (nn as PackedVector3Array)
	for i in pocet:
		von[i] = von[i].normalized()
	return von


static func _otoc_dotycnice(b: Basis, povodne: PackedFloat32Array) -> PackedFloat32Array:
	var tt := povodne.duplicate()
	for i in range(0, tt.size(), 4):
		var tv := (b * Vector3(tt[i], tt[i + 1], tt[i + 2])).normalized()
		tt[i] = tv.x
		tt[i + 1] = tv.y
		tt[i + 2] = tv.z
	return tt


# --- život v dedine: dym, svetielka, satelity, antény, drevo, autá, značky -----------

var _dymy: Array = []
var _svetla_auta: Array = []      # reflektory prechádzajúceho auta (na nízkej grafike nesvietia)

## Na nízkej grafike sa nedymí, na strednej je dymu menej. Platí aj hneď po zmene v nastaveniach.
func _nastav_dym(p: GPUParticles3D) -> void:
	p.visible = kvalita > 0
	var n := 16 if kvalita <= 1 else 26
	if p.amount != n:
		p.amount = n


## Dym z komína: pomaly stúpa a vietor ho odnáša; osvetľuje ho mesiac a lampy.
func _dym(g: Node3D, kde: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nastav_dym(p)
	_dymy.append(p)
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.randomness = 0.35
	p.fixed_fps = 30
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(12, 14, 7))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.1, 1, 0)
	pm.spread = 9.0
	pm.initial_velocity_min = 0.45
	pm.initial_velocity_max = 0.7
	pm.gravity = Vector3(0.24, 0.05, 0.06)
	pm.damping_min = 0.04
	pm.damping_max = 0.1
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -10.0
	pm.angular_velocity_max = 10.0
	pm.scale_min = 0.55
	pm.scale_max = 0.85
	var krivka := Curve.new()
	krivka.add_point(Vector2(0.0, 0.45))
	krivka.add_point(Vector2(1.0, 1.0))
	krivka.max_value = 1.0
	var kt := CurveTexture.new()
	kt.curve = krivka
	pm.scale_curve = kt
	pm.scale_max *= 3.2
	pm.scale_min *= 3.2
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.1, 0.55, 1.0])
	gr.colors = PackedColorArray([Color(0.74, 0.74, 0.76, 0.0), Color(0.74, 0.74, 0.76, 0.8), Color(0.68, 0.69, 0.72, 0.45), Color(0.64, 0.66, 0.7, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	q.material = _m("dym", func():
		var m := StandardMaterial3D.new()
		m.albedo_texture = _tex("res://textury/dym.png")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# dym nad dedinou slabo osvetľujú lampy a okná zdola – inak by na nočnej oblohe nebol vidieť
		m.emission_enabled = true
		m.emission = Color(0.2, 0.19, 0.18)
		return m)
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = kde
	g.add_child(p)


## Reťaz teplých žiaroviek nad stánkami na jarmok: medzi úchytmi sa jemne prevesí.
func _svetielka_odkvap(g: Node3D, w: float, y: float, z: float, farebne: bool, seed_: int, svieti := true) -> void:
	var body := []
	var x := -w * 0.5 + 0.2
	var rozpatie := 1.15
	while x < w * 0.5 - 0.2:
		var t := fposmod(x + w * 0.5 - 0.2, rozpatie) / rozpatie
		body.append(Vector3(x, y - 0.1 * 4.0 * t * (1.0 - t), z))
		x += 0.17
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var gm := SphereMesh.new()
	gm.radius = 0.032
	gm.height = 0.064
	gm.radial_segments = 6
	gm.rings = 3
	mm.mesh = gm
	mm.instance_count = body.size()
	var farby := [Color(1.0, 0.55, 0.1), Color(1.0, 0.12, 0.08), Color(0.15, 0.4, 1.0), Color(0.2, 0.9, 0.25), Color(1.0, 0.8, 0.3)]
	for i in body.size():
		mm.set_instance_transform(i, Transform3D(Basis(), body[i]))
		mm.set_instance_color(i, farby[(i + seed_) % farby.size()] if farebne else Color(1.0, 0.82, 0.55))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if svieti:
		mmi.material_override = _m("svetielka_odkvap", func(): return _svetielka_shader_mat(1.05, 0.0))
	else:
		mmi.material_override = _m("svetielka_zhasnute", func():
			var zh := StandardMaterial3D.new()
			zh.vertex_color_use_as_albedo = true
			zh.vertex_color_is_srgb = true
			zh.albedo_color = Color(0.4, 0.4, 0.4)
			zh.roughness = 0.3
			return zh)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mmi)


## Satelitný tanier na priečelí (smeruje na juh – k ulici – a šikmo hore).
func _satelit(g: Node3D, p: Vector3) -> void:
	var biela := _jednofarebny(0xd3d5d7, 0.45, 0.15)
	kvader(0.05, 0.05, 0.36, biela, p + Vector3(0, 0, 0.18), g)
	kvader(0.12, 0.16, 0.02, biela, p + Vector3(0, 0, 0.01), g)
	var tanier := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.34
	cm.bottom_radius = 0.06
	cm.height = 0.1
	cm.radial_segments = 20
	cm.rings = 1
	tanier.mesh = cm
	tanier.material_override = biela
	tanier.position = p + Vector3(0.03, 0.02, 0.4)
	tanier.rotation = Vector3(deg_to_rad(62), 0.35, 0)
	g.add_child(tanier)
	var lnb := p + Vector3(0.18, 0.28, 0.85)
	_rura(p + Vector3(0.03, -0.24, 0.43), lnb, 0.012, biela, g)
	kvader(0.06, 0.06, 0.1, _jednofarebny(0x2a2c30, 0.5), lnb, g)


## Stará televízna anténa na hrebeni strechy (stožiar a dve ráhna s prvkami).
func _antena(g: Node3D, p: Vector3, pozdlz_x: bool) -> void:
	var kov := _jednofarebny(0x8f959b, 0.4, 0.8)
	_rura(p, p + Vector3(0, 2.3, 0), 0.022, kov, g)
	for k in 2:
		var y := p.y + 2.15 - k * 0.65
		var dl := 1.3 - k * 0.35
		var os := Vector3(1, 0, 0.35).normalized() if pozdlz_x else Vector3(0.6, 0, 1).normalized()
		var kolmo := Vector3(-os.z, 0, os.x)
		var c := Vector3(p.x, y, p.z)
		_rura(c - os * dl * 0.5, c + os * dl * 0.5, 0.016, kov, g)
		var n := 7 - k * 2
		for i in n:
			var t := (float(i) / (n - 1) - 0.5) * dl * 0.92
			var l := 0.55 - i * 0.035
			_rura(c + os * t - kolmo * l * 0.5, c + os * t + kolmo * l * 0.5, 0.01, kov, g)


## Kôpka polien pri bočnej stene pod presahom strechy (čelá polien von).
func _drevo_pri_stene(g: Node3D, w: float, d: float, vpravo: bool) -> void:
	var dl := clampf(d * 0.5 - 1.2, 1.4, 3.2)
	var sx := 1.0 if vpravo else -1.0
	var stred := Vector3(sx * (w * 0.5 + 0.24), 0.6, -d * 0.5 + 0.35 + dl * 0.5)
	kvader(0.42, 1.2, dl, _svet("bark_brown_02", 1.2, Color(0.5, 0.4, 0.33)), stred, g)
	var cela := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(dl, 1.2)
	cela.mesh = q
	cela.material_override = _m("polena", func():
		var m := StandardMaterial3D.new()
		m.albedo_texture = _tex("res://textury/polena.png")
		m.roughness = 0.92
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		return m)
	cela.position = stred + Vector3(sx * 0.215, 0, 0)
	cela.rotation.y = sx * PI / 2
	g.add_child(cela)
	# doska ako strieška nad drevom
	kvader(0.55, 0.04, dl + 0.2, _svet("weathered_brown_planks", 1.0, Color(0.5, 0.42, 0.36)), stred + Vector3(sx * 0.04, 0.64, 0), g)


## Detaily domu podľa toho, kto v ňom býva: satelit, anténa, drevo na zimu.
func _detaily_domu(g: Node3D, b: Dictionary) -> void:
	var id: String = b["id"]
	var w: float = b["w"]
	var d: float = b["d"]
	var h: float = b["h"]
	var stit: bool = b.get("stit", false)
	var sklon: float = b.get("sklon", 0.72)
	# satelit na južnom priečelí (domy na severnej strane ulice)
	if id in ["kovac", "fara", "skolka"]:
		_satelit(g, Vector3(w * 0.5 - 0.7, h - 0.55, d * 0.5))
	# stará anténa na hrebeni
	if id in ["hrusova", "gregusova", "dom_b", "dom_d"]:
		var polsirka := (w if stit else d) * 0.5
		var hreben := h + polsirka * tan(sklon) - 0.02
		# pri štíte do ulice čo najbližšie k priečeliu, inak by ju štít zakryl
		_antena(g, Vector3(-w * 0.18, hreben, 0) if not stit else Vector3(0, hreben, d * 0.32), not stit)
	# drevo na zimu pri bočnej stene
	if id in ["hrusova", "gregusova", "dom_d", "dom_b"]:
		_drevo_pri_stene(g, w, d, budovy.find(b) % 2 == 0)


## Ulica: obecný rozhlas na stĺpoch, tabule obce, prechod pre chodcov pri škole, zaparkované autá.
func _zivot_ulice() -> void:
	var kov := _jednofarebny(0xb9bec4, 0.35, 0.7)
	# obecný rozhlas – dva reproduktory na každom druhom stĺpe
	for i in range(1, LAMPY.size(), 2):
		var p := Vector3(LAMPY[i], 5.5, -4.4 + 0.2)
		kvader(0.08, 0.3, 0.1, kov, p + Vector3(0, 0, -0.08), null)
		for sx in [-1.0, 1.0]:
			var r := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.05
			cm.bottom_radius = 0.17
			cm.height = 0.42
			cm.radial_segments = 12
			cm.rings = 1
			r.mesh = cm
			r.material_override = kov
			r.position = p + Vector3(sx * 0.22, 0.02, 0)
			r.rotation.z = -sx * (PI / 2 - 0.18)
			add_child(r)
	# tabule obce: na začiatku „Lipovec“, z druhej strany „koniec obce“ s červeným pruhom
	_tabula_obce(Vector3(ULICA_X.x + 4.0, 0, 5.4), -PI / 2)
	_tabula_obce(Vector3(ULICA_X.y - 4.0, 0, -5.4), PI / 2)
	# prechod pre chodcov od zastávky ku škole
	var biela := _jednofarebny(0xe4e2da, 0.55)
	for zz in [-2.5, -1.5, -0.5, 0.5, 1.5, 2.5]:
		kvader(3.0, 0.006, 0.5, biela, Vector3(44.0, 0.045, zz), null, false)
	_znacka_prechod(Vector3(42.3, 0, 5.3), -PI / 2)
	_znacka_prechod(Vector3(45.7, 0, -5.3), PI / 2)
	_tvrde.append(Rect2(42.0, -3.0, 4.0, 6.0))
	# zaparkované autá pri krajnici
	var A := preload("res://skripty/nabytok.gd").new(self)
	for pa in PARKUJUCE:
		await _oddych()
		A.auto(pa[0], pa[1], PI / 2 if pa[1] > 0.0 else -PI / 2, pa[2]).position.y = CESTA_Y
		pevne.append(AABB(Vector3(pa[0] - 2.3, 0, pa[1] - 0.95), Vector3(4.6, 1.5, 1.9)))
	await _oddych()
	_auto_vytvor()
	await _oddych()


## Tabuľa začiatku obce (biela s čiernym okrajom) – zozadu koniec obce s červeným pruhom.
func _tabula_obce(p: Vector3, ry: float) -> void:
	var g := skupina(p, ry)
	var kov := _jednofarebny(0x8d9196, 0.4, 0.7)
	for sx in [-0.62, 0.62]:
		_rura(Vector3(sx, 0, 0), Vector3(sx, 2.35, 0), 0.03, kov, g)
	kvader(1.5, 0.52, 0.03, _jednofarebny(0x111111, 0.5), Vector3(0, 2.05, 0.035), g)
	kvader(1.42, 0.44, 0.036, _jednofarebny(0xf2f2ee, 0.45), Vector3(0, 2.05, 0.035), g)
	for strana in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = "Lipovec"
		l.font = PISMO_T
		l.font_size = 96
		l.pixel_size = 0.3 / 96.0
		l.modulate = Color(0.06, 0.06, 0.06)
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(0, 2.05, 0.035 + strana * 0.02)
		l.rotation.y = 0.0 if strana > 0.0 else PI
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		g.add_child(l)
	var pruh := kvader(1.5, 0.05, 0.004, _jednofarebny(0xc4161c, 0.5), Vector3(0, 2.05, 0.035 - 0.021), g, false)
	pruh.rotation.z = -0.32


## Značka priechodu pre chodcov na stĺpe.
func _znacka_prechod(p: Vector3, ry: float) -> void:
	var g := skupina(p, ry)
	var kov := _jednofarebny(0x8d9196, 0.4, 0.7)
	_rura(Vector3.ZERO, Vector3(0, 2.6, 0), 0.03, kov, g)
	kvader(0.62, 0.62, 0.02, kov, Vector3(0, 2.25, 0.03), g)
	var z := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	z.mesh = q
	z.material_override = _m("znacka_prechod", func():
		var m := StandardMaterial3D.new()
		var t := _tex("res://textury/znacka_prechod.png")
		m.albedo_texture = t
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.roughness = 0.35
		# reflexná fólia: v tme mierne „svieti“
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = t
		m.emission = Color(1, 1, 1)
		m.emission_energy_multiplier = 0.12
		return m)
	z.position = Vector3(0, 2.25, 0.041)
	z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(z)


# --- vedľajšia úloha: prístrešok na auto pri novomanželoch ---------------------------

const PRISTRESOK := Vector3(-26.2, 0, 13.0)   # stred prístrešku (vedľa nového domu)


func _pristresok(kap_i: int) -> void:
	var p := PRISTRESOK
	var g := skupina(p, 0.0)
	g.name = "Pristresok"
	var drevo := _svet("oak_veneer_01", 1.1, Color(0.46, 0.34, 0.26))
	var hotovo: bool = stav_kapitol.get(kap_i, "") == "hotovo"
	# štyri stĺpy, väznice, krokvy a priesvitná strecha (mierne dozadu)
	for sx in [-1.8, 1.8]:
		for sz in [-3.0, 0.0, 3.0]:
			kvader(0.14, 2.5, 0.14, drevo, Vector3(sx, 1.25, sz), g)
	for sx in [-1.8, 1.8]:
		kvader(0.14, 0.18, 6.4, drevo, Vector3(sx, 2.55, 0), g)
	var z := -3.0
	while z <= 3.01:
		kvader(3.9, 0.12, 0.07, drevo, Vector3(0, 2.7, z), g)
		z += 0.75
	var pk := StandardMaterial3D.new()
	pk.albedo_color = Color(0.82, 0.88, 0.92, 0.4)
	pk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pk.roughness = 0.25
	pk.cull_mode = BaseMaterial3D.CULL_DISABLED
	kvader(4.2, 0.02, 6.8, pk, Vector3(0, 2.8, 0), g, false)
	# betónová príjazdová cesta až k chodníku
	var dl_cesty := 6.5 + (p.z - 3.25 - 4.7)
	kvader(3.6, 0.05, dl_cesty, _svet("concrete_floor_worn_001", 2.0, Color(0.95, 0.94, 0.9)), Vector3(0, 0.025, -(p.z - 3.25 - 4.7) * 0.5), g, false)
	_tvrde.append(Rect2(p.x - 1.8, p.z - (p.z - 3.25 - 4.7) * 0.5 - dl_cesty * 0.5, 3.6, dl_cesty))
	# auto pod prístreškom (keď je hotovo, svieti nad ním reflektor)
	preload("res://skripty/nabytok.gd").new(self).auto(p.x, p.z + 0.6, PI).position.y = 0.05
	if hotovo:
		kvader(0.3, 0.22, 0.12, _ziari(Color(1.0, 0.96, 0.9), 6.0), Vector3(0, 2.4, 3.0), g, false)
		var l := SpotLight3D.new()
		l.light_color = Color.hex(0xfff1dcff)
		l.light_energy = 6.0
		l.spot_range = 9.0
		l.spot_angle = 55.0
		l.light_volumetric_fog_energy = 1.5
		l.position = Vector3(0, 2.35, 3.0)
		l.rotation.x = -PI / 2 + 0.5
		l.set_meta("tien", true)
		g.add_child(l)
	_vchod_ulohy(kap_i, "pristresok", g, Vector3(0, 0, -3.2), 3.4, p + Vector3(0, 0, -5.0), Vector3(0, 3.5, -3.0))
	_tabulka_ulohy(kap_i, g, Vector3(2.4, 0, -4.8))
	pevne.append(AABB(p + Vector3(-1.95, 0, -3.15), Vector3(0.3, 2.5, 6.3)))
	pevne.append(AABB(p + Vector3(1.65, 0, -3.15), Vector3(0.3, 2.5, 6.3)))
	budovy_mapa.append({"druh": "budova", "id": "pristresok", "kap": kap_i, "x": p.x, "z": p.z, "w": 3.9, "d": 6.6, "ry": 0.0, "farba": Color(0.5, 0.55, 0.6), "typ": "pristresok"})



## „Dvere“ vedľajšej úlohy pod holým nebom: neviditeľná plocha na otvorenej strane, na ktorú hráč zamieri.
func _vchod_ulohy(kap_i: int, id: String, g: Node3D, kde: Vector3, sirka: float, spawn: Vector3, znacka: Vector3, yaw := 0.0) -> void:
	var uzol := Node3D.new()
	uzol.name = "Dvere"
	g.add_child(uzol)
	uzol.position = kde
	var cl := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sirka, 2.2, 0.3)
	cl.mesh = bm
	cl.position = Vector3(0, 1.1, 0)
	cl.material_override = _m("neviditelny", func():
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0, 0, 0, 0)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return m)
	cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	uzol.add_child(cl)
	dvere.append({"uzol": uzol, "kap": kap_i, "id": id, "pant": null, "spawn": spawn, "yaw": yaw})
	var zn := _znacka_dveri("porucha" if kap_i == porucha_kap else stav_kapitol.get(kap_i, "zamknute"))
	g.add_child(zn)
	zn.position = znacka
	_znacky_dveri.append(zn)
	zn.add_to_group("znacky_dveri")


## Drevená tabuľa pri mieste vedľajšej úlohy (číta sa z ulice, teda z -Z).
func _tabulka_ulohy(kap_i: int, g: Node3D, kde: Vector3, otoc := 0.0) -> void:
	if "--bez_tabul" in OS.get_cmdline_user_args():
		return
	var t := skupina(kde, otoc, g)
	var dr := _svet("planks_037a", 1.0, Color(0.55, 0.42, 0.32))
	var ram := _svet("oak_veneer_01", 1.1, Color(0.4, 0.29, 0.21))
	kvader(0.08, 1.5, 0.08, ram, Vector3(0, 0.75, 0.0), t)
	kvader(1.2, 0.8, 0.05, dr, Vector3(0, 1.45, -0.05), t)
	# rám okolo tabuľky
	for s in [-1.0, 1.0]:
		kvader(1.28, 0.06, 0.07, ram, Vector3(0, 1.45 + s * 0.4, -0.055), t)
		kvader(0.06, 0.86, 0.07, ram, Vector3(s * 0.61, 1.45, -0.055), t)
	var stav: String = stav_kapitol.get(kap_i, "zamknute")
	var l3 := Label3D.new()
	l3.font = PISMO
	l3.pixel_size = 0.0042
	_tabula_v_jazyku(l3, func() -> Array:
		var h = get_meta("hra", null)
		var meno: String = JZ.t(str(h.kapitoly[kap_i]["short"])) if h else ""
		var riadok3: String = JZ.t("Porucha") if kap_i == porucha_kap else (JZ.t("Nová zákazka") if stav == "nova" else (JZ.t("Zamknuté") if stav == "zamknute" else ""))
		return [[JZ.t("Vedľajšia úloha"), meno, riadok3], int(get_meta("hviezdy", {}).get(str(kap_i), 0)) if riadok3 == "" else -1])
	l3.modulate = Color(0.98, 0.95, 0.86)
	l3.outline_modulate = Color(0.12, 0.09, 0.06)
	l3.position = Vector3(0, 1.45, -0.085)
	l3.rotation.y = PI
	l3.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	t.add_child(l3)


# --- vedľajšia úloha: autobusová zastávka -----------------------------------------------

const ZASTAVKA := Vector3(39.6, 0.12, 6.8)     # stred zadnej steny (južná strana ulice, pri priechode)
var _snimace: Array = []      # svetlá so snímačom (zastávka, nabíjačka): po opravení sa zapínajú, keď niekto prejde


func _zastavka(kap_i: int) -> void:
	var ZS := preload("res://skripty/zastavka.gd")
	var hotovo: bool = stav_kapitol.get(kap_i, "") == "hotovo"
	var p := ZASTAVKA
	var g := skupina(p, PI)
	g.name = "Zastavka"
	var hl := 1.9
	var v := 2.6
	var r: Dictionary = ZS.postav(self, g, 4.6, hl, v, hotovo, true)
	if hotovo:
		ZS.tabula_svieti(r["tabula"], true)
	for b in r["prekazky"]:
		# otočenie o 180°: x a z zmenia znamienko
		var q: AABB = b
		pevne.append(AABB(Vector3(p.x - q.end.x, p.y, p.z - q.end.z), q.size))
	pevne.append(AABB(Vector3(p.x - 2.3, 0, p.z), Vector3(4.6, 2.8, 0.3)))
	_tvrde.append(Rect2(p.x - 2.5, p.z - hl - 0.4, 5.0, hl + 0.4))
	# dve svietidlá pod strechou (a snímač na zadnej stene, keď je hotovo)
	var sv := StandardMaterial3D.new()
	sv.albedo_color = Color(0.86, 0.85, 0.8)
	sv.emission = Color(1.0, 0.88, 0.66)
	sv.emission_energy_multiplier = 3.0
	var blik := Node3D.new()
	blik.name = "Blik"       # nezlepuje sa – materiál sa zapína
	g.add_child(blik)
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.89, 0.7)
	l.light_energy = 0.0
	l.visible = false
	l.spot_range = 7.0
	l.spot_angle = 72.0
	l.position = Vector3(0, v - 0.06, hl * 0.55)
	l.rotation.x = -PI / 2
	l.set_meta("tien", true)
	for sx in [-1.0, 1.0]:
		valec(0.14, 0.05, sv, Vector3(sx * 1.05, v - 0.02, hl * 0.5), blik).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(l)
	if hotovo:
		var sn := preload("res://skripty/pristroje.gd").snimac()
		blik.add_child(sn)
		sn.position = Vector3(-0.3, 2.2, 0.0)
		_snimace.append({"mat": sv, "l": l, "p": Vector3(p.x, 0, p.z - hl * 0.6), "r": 4.6, "sila": 5.0, "do": -1.0, "svieti": false})
	_vchod_ulohy(kap_i, "zastavka", g, Vector3(0, 0, hl + 0.15), 3.8, Vector3(p.x, 0, 3.3), Vector3(0, 3.9, hl * 0.5))
	_tabulka_ulohy(kap_i, g, Vector3(-3.9, -0.12, 0.3), PI)
	budovy_mapa.append({"druh": "budova", "id": "zastavka", "kap": kap_i, "x": p.x, "z": p.z - hl * 0.5, "w": 4.8, "d": 2.2, "ry": 0.0, "farba": Color(0.42, 0.5, 0.58), "typ": "zastavka"})


## Hotové svetlo so snímačom: vidí hráča aj okoloidúce auto.
func _snimac_tik(sn: Dictionary) -> void:
	var h = get_meta("hra", null)
	var kde: Array = []
	if h and h.hrac and is_instance_valid(h.hrac):
		kde.append(h.hrac.global_position)
	if _auto and is_instance_valid(_auto) and _auto.visible:
		kde.append(_auto.global_position)
	for q in kde:
		if Vector2(q.x - sn["p"].x, q.z - sn["p"].z).length() < float(sn["r"]):
			sn["do"] = _cas + 8.0
	var ma: bool = _cas < float(sn["do"])
	if ma != bool(sn["svieti"]) and is_instance_valid(sn["l"]):
		sn["svieti"] = ma
		(sn["mat"] as StandardMaterial3D).emission_enabled = ma
		var svetlo: SpotLight3D = sn["l"]
		if ma:
			svetlo.visible = true
		var tw := svetlo.create_tween()
		tw.tween_property(svetlo, "light_energy", float(sn["sila"]) if ma else 0.0, 0.12 if ma else 0.5)
		if not ma:
			tw.tween_callback(svetlo.hide)      # zhasnuté svetlo nemá počítať tiene


# --- vedľajšia úloha: nabíjačka pri obecnom úrade ---------------------------------------

const NABIJACKA := Vector3(0.5, 0, 12.3)      # bočná stena úradu (hľadí na západ, k hasičskej zbrojnici)


func _nabijacka(kap_i: int) -> void:
	var p := NABIJACKA
	var g := skupina(p)
	g.name = "Nabijacka"
	var hotovo: bool = stav_kapitol.get(kap_i, "") == "hotovo"
	# spevnený vjazd od chodníka a státie pri stene
	var plocha_mat := _svet("concrete_floor_worn_001", 2.0, Color(0.95, 0.94, 0.9))
	kvader(2.8, 0.05, 6.6, plocha_mat, Vector3(-2.9, 0.025, -4.3), g, false)
	kvader(5.6, 0.052, 3.2, plocha_mat, Vector3(-2.8, 0.026, 0.5), g, false)
	_tvrde.append(Rect2(p.x - 4.3, p.z - 7.6, 2.8, 6.6))
	_tvrde.append(Rect2(p.x - 5.6, p.z - 1.1, 5.6, 3.2))
	var zelena := _jednofarebny(0x2f7f45, 0.6)
	for zz in [-0.75, 1.75]:
		kvader(4.6, 0.004, 0.1, zelena, Vector3(-3.0, 0.054, zz), g, false)
	var A := preload("res://skripty/nabytok.gd").new(self)
	A.elektroauto(p.x - 3.22, p.z + 0.5, -PI / 2, false).position.y = 0.052
	pevne.append(AABB(Vector3(p.x - 5.45, 0, p.z - 0.42), Vector3(4.4, 1.45, 1.84)))
	# prístroje na stene hľadia od nej (−X)
	var st := skupina(Vector3(-0.01, 0, 0), -PI / 2, g)
	var PR := preload("res://skripty/pristroje.gd")
	_okno_von(st, -1.85, 1.55, 0.0, stav_kapitol.get(4, "") == "hotovo", "urad")
	if hotovo:
		var nb := PR.nabijacka()
		st.add_child(nb)
		nb.position = Vector3(-0.35, 1.3, 0)
		var pas: MeshInstance3D = nb.find_child("Pas", true, false)
		if pas:
			var pm: StandardMaterial3D = pas.material_override
			pm.emission_enabled = true
			pm.emission = Color(0.1, 0.95, 0.35)
			pm.emission_energy_multiplier = 2.2
		nabijaj_auto(nb, true, true)
		var sn := PR.snimac()
		st.add_child(sn)
		sn.position = Vector3(-1.2, 2.4, 0)
		var blik := skupina(Vector3(0.6, 2.62, 0), 0.0, st)
		blik.name = "Blik"       # nezlepuje sa – materiál sa zapína
		var rf := PR.reflektor()
		blik.add_child(rf)
		var sv: StandardMaterial3D = (rf.find_child("Ziarovka", true, false) as MeshInstance3D).material_override
		sv.emission = Color(1.0, 0.95, 0.86)
		sv.emission_energy_multiplier = 5.0
		var l := SpotLight3D.new()
		l.light_color = Color(1.0, 0.94, 0.84)
		l.light_energy = 0.0
		l.visible = false
		l.spot_range = 8.0
		l.spot_angle = 58.0
		l.position = Vector3(0.6, 2.6, 0.2)
		l.rotation = Vector3(-0.78, PI, 0)
		l.set_meta("tien", true)
		st.add_child(l)
		_snimace.append({"mat": sv, "l": l, "p": Vector3(p.x - 1.4, 0, p.z), "r": 5.2, "sila": 6.0, "do": -1.0, "svieti": false})
	else:
		# kábel vytiahnutý z okna úradu: takto sa auto nabíjalo doteraz
		_predlzovacka_z_okna(st)
	_vchod_ulohy(kap_i, "nabijacka", g, Vector3(-2.9, 0, -0.75), 5.0, p + Vector3(-2.9, 0, -2.4), Vector3(-2.9, 2.75, 0.2))
	_tabulka_ulohy(kap_i, g, Vector3(-4.95, 0, -6.9))
	budovy_mapa.append({"druh": "budova", "id": "nabijacka", "kap": kap_i, "x": p.x - 2.9, "z": p.z + 0.5, "w": 4.6, "d": 2.8, "ry": 0.0, "farba": Color(0.36, 0.6, 0.42), "typ": "nabijacka"})


# --- vedľajšia úloha: zvon na veži -------------------------------------------------------

const VEZA := Vector3(19.5, 0, -21.2)      # stred portálu kostola, čelo veže mieri do +Z


## Vráta kostola: cez ne sa ide po schodoch hore k zvonu.
func _zvonica(kap_i: int) -> void:
	var g := skupina(VEZA)
	g.name = "Zvonica"
	_vchod_ulohy(kap_i, "zvonica", g, Vector3(0, 0, 1.5), 2.2, VEZA + Vector3(0, 0, 3.1), Vector3(0, 4.0, 0.9), PI)
	_tabulka_ulohy(kap_i, g, Vector3(2.75, 0, 1.7), PI)
	pevne.append(AABB(VEZA + Vector3(2.65, 0, 1.6), Vector3(0.2, 1.9, 0.2)))
	for e in budovy_mapa:
		if e.get("id", "") == "kostol":
			e["kap"] = kap_i


## Oranžová predlžovačka po stene a po zemi až k autu.
func _predlzovacka_z_okna(st: Node3D) -> void:
	var o := _jednofarebny(0xc8541a, 0.6)
	preload("res://skripty/pristroje.gd").drot(st, [Vector3(-1.62, 1.07, 0.0), Vector3(-1.6, 1.07, 0.1), Vector3(-1.56, 0.9, 0.13), Vector3(-1.5, 0.1, 0.16), Vector3(-1.2, 0.06, 0.5),
		Vector3(-0.5, 0.06, 0.42), Vector3(0.05, 0.06, 0.74), Vector3(0.4, 0.09, 0.86), Vector3(0.5, 0.4, 0.93), Vector3(0.5, 0.6, 1.04)], 0.0065, o, 8)




## Povrch pod hráčom (pre zvuk krokov): cesta, chodníky, námestie a chodníčky znejú tvrdo, inde tráva.
func povrch_pod(p: Vector3) -> String:
	var b := Vector2(p.x, p.z)
	for r in _tvrde:
		if r.grow(0.15).has_point(b):
			return "concrete"
	return "grass"


## Nech dedina nie je náročná: svetlá ďaleko od hráča sa nepočítajú, nápisy, laty plotov a
## drobnosti sa v diaľke nekreslia, klikacie plochy dverí sa nekreslia vôbec, tiene mesiaca len
## nablízku. Na Ultra naopak naplno: tiene aj od lámp, mesiac v štyroch pásmach ďaleko,
## drobnosti s tieňmi a bez obmedzenia vzdialenosti.
func _optimalizuj() -> void:
	var ultra := kvalita >= 3
	for l in find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D:
			var dl := l as DirectionalLight3D
			dl.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if ultra else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			dl.directional_shadow_max_distance = 110.0 if ultra else (60.0 if kvalita == 2 else 45.0)
			dl.directional_shadow_split_1 = 0.1 if ultra else 0.3
			dl.directional_shadow_blend_splits = ultra
			dl.shadow_enabled = kvalita >= 1
			continue
		var dosah: float = (l as OmniLight3D).omni_range if l is OmniLight3D else ((l as SpotLight3D).spot_range if l is SpotLight3D else 10.0)
		var od := clampf(dosah * 3.5, 18.0, 55.0) * (1.6 if ultra else 1.0)
		l.distance_fade_enabled = true
		l.distance_fade_begin = od
		l.distance_fade_length = od * 0.25
		l.distance_fade_shadow = od * 0.6
		if l.has_meta("tien"):
			# Ultra: pouličné lampy, kandeláre aj lampy nad dverami hádžu tiene (plot, stĺpy, stromy)
			l.shadow_enabled = ultra
			l.shadow_blur = 1.5
			l.shadow_bias = 0.05
	for t in find_children("*", "Label3D", true, false):
		var lb := t as Label3D
		lb.visibility_range_end = lb.get_meta("dosah", 45.0 if ultra else 30.0)      # drobné písmo stačí zblízka
		lb.visibility_range_end_margin = 6.0
		lb.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for m in find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := m as MultiMeshInstance3D
		mmi.visibility_range_end = 0.0 if ultra else (120.0 if mmi.multimesh and mmi.multimesh.use_colors else 75.0)
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for e in _drobnosti:
		if not is_instance_valid(e[0]):
			continue
		var mi: MeshInstance3D = e[0]
		mi.cast_shadow = e[1] if ultra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 0.0 if ultra else 65.0
		mi.visibility_range_end_margin = 10.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for dv in dvere:
		for mi in (dv["uzol"] as Node3D).find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = 0   # len na zameranie, kresliť ju netreba
