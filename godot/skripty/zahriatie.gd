extends RefCounted
## Prvé spustenie po inštalácii. Karta potrebuje pre každý druh povrchu malý program. Engine si ich skladá sám a ukladá, lenže
## prvý raz ich pri vstupe do prvého domu skladal vyše sto naraz v jedinej snímke: okno desiatky sekúnd neodpovedalo a vyzeralo to,
## že hra spadla. Preto má hra programy pripravené v balíku a kreslenie domu si rozbehne už pri štarte, kým je na obrazovke úvodný obraz.

const Miestnost := preload("res://skripty/miestnost.gd")
const SUBOR := "modely/programy_karty_%d.pck"      # 1, 2, 3…; keď pribudnú nové povrchy, pridá sa ďalší malý súbor
const OVERENE := "user://programy.cfg"


## Pripravené programy z balíka. Platia pre Vulkan (Windows), pre každú kartu rovnako; keď chýbajú alebo nesedia, engine si ich
## zloží sám ako doteraz. Poškodený súbor by kartu zhodil, preto sa po stiahnutí raz celý overí (0,2 s) a potom už len veľkosť a čas.
static func pripoj() -> int:
	if RenderingServer.get_rendering_device() == null:
		return 0
	var maju = JSON.parse_string(FileAccess.get_file_as_string("res://data/programy.json"))
	if not maju is Array:
		return 0
	var overene := ConfigFile.new()
	overene.load(OVERENE)
	var n := 0
	for i in maju.size():
		var c: String = Miestnost.Z.cesta(SUBOR % (i + 1))
		if not FileAccess.file_exists(c):
			continue
		var znak := "%s|%d|%d" % [maju[i], FileAccess.get_size(c), FileAccess.get_modified_time(c)]
		if overene.get_value("programy", str(i + 1), "") != znak:
			if FileAccess.get_sha256(c) != maju[i]:
				print("PROGRAMY súbor ", i + 1, " je iný, než má byť – nepoužije sa")
				continue
			overene.set_value("programy", str(i + 1), znak)
			overene.save(OVERENE)
		if ProjectSettings.load_resource_pack(c, false):
			n += 1
	return n


## Nakreslí za úvodným obrazom jednu kocku so svetlom a so všetkými efektmi izby.
static func rozbehni(hra: Node) -> void:
	if RenderingServer.get_rendering_device() == null:
		return
	var clona := CanvasLayer.new()
	clona.layer = 120
	var tma := ColorRect.new()
	tma.color = Color(0.0196, 0.0314, 0.0824)
	tma.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clona.add_child(tma)
	var obr := TextureRect.new()
	obr.texture = load("res://ui/nacitanie.png")
	obr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	obr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	obr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clona.add_child(obr)
	hra.add_child(clona)
	var m := Miestnost.new()
	m.kap = {}
	hra.add_child(m)
	m._svetla()
	var kocka := MeshInstance3D.new()
	kocka.mesh = BoxMesh.new()
	kocka.material_override = StandardMaterial3D.new()
	m.add_child(kocka)
	var lampa := OmniLight3D.new()
	lampa.shadow_enabled = true
	lampa.position = Vector3(0, 1, 2)
	m.add_child(lampa)
	var kamera := Camera3D.new()
	kamera.position = Vector3(0, 0, 4)
	m.add_child(kamera)
	kamera.current = true
	for i in 3:
		await hra.get_tree().process_frame
	m.queue_free()
	await hra.get_tree().process_frame
	clona.queue_free()
