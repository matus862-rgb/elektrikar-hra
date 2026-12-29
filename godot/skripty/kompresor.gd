extends RefCounted
## Kompresia textúr pre grafickú kartu (BC/DXT) za behu hry. Godot ju má len v editore – vydaná hra by textúry nechala
## nekomprimované (4- až 8-krát viac pamäte grafiky) a pri každom spustení by ich rozbaľovala odznova.
## Počíta grafická karta na vlastnom, oddelenom zariadení; to smie používať len vlákno, ktoré ho vytvorilo, preto
## práca chodí cez rad jednému vláknu a ten, kto o ňu požiadal (hlavné vlákno či načítavanie na pozadí), počká.

const SHADER := preload("res://shadery/kompresia.glsl")

## Kým prvá textúra neprejde, je na disku tento súbor. Ak by hra na niektorej karte pri tom spadla, po druhom páde to už
## neskúša a textúry radšej zmenší – hráč sa do hry dostane vždy.
const SKUSKA := "user://sklad/skuska_karty"

static var _zamok := Mutex.new()
static var _prace: Array = []
static var _signal := Semaphore.new()
static var _vlakno: Thread
static var _nejde := false          # karta to nevie (staré počítače bez Vulkanu a DirectX 12)


## Vie to tento počítač? (Bez Vulkanu a DirectX 12 beží hra cez OpenGL a vlastné výpočty na karte nemá.)
static func vie() -> bool:
	return not _nejde and RenderingServer.get_rendering_device() != null


## Skúšky s falošnou kartou, ktorá nič nepočíta (nastroje/vydanie/karta): komprimuje procesor. Vydaná hra to nevie.
static func _procesorom() -> bool:
	return OS.has_feature("editor") and "--kompresia_procesorom" in OS.get_cmdline_user_args()


## Skomprimuje obrázok na mieste (aj s mipmapami). Vráti false, keď to na tomto počítači nejde.
static func komprimuj(img: Image, zdroj: int) -> bool:
	if _nejde or img.is_compressed() or img.is_empty():
		return false
	if _procesorom():
		return img.compress(Image.COMPRESS_S3TC, zdroj) == OK
	var w := img.get_width()
	var h := img.get_height()
	if w % 4 != 0 or h % 4 != 0:
		return false
	var format := Image.FORMAT_DXT1
	match img.detect_used_channels(zdroj):
		Image.USED_CHANNELS_R:
			format = Image.FORMAT_RGTC_R
		Image.USED_CHANNELS_RG:
			format = Image.FORMAT_RGTC_RG
		Image.USED_CHANNELS_LA, Image.USED_CHANNELS_RGBA:
			format = Image.FORMAT_DXT5
	var mipy := img.has_mipmaps()
	var vzor := Image.create_empty(w, h, mipy, format)      # rozloženie mipmáp v skomprimovanom obrázku
	var rgba := img
	if img.get_format() != Image.FORMAT_RGBA8:
		rgba = img.duplicate()
		rgba.convert(Image.FORMAT_RGBA8)
	var urovne: Array = []
	for i in vzor.get_mipmap_count() + 1:
		var mw := maxi(1, w >> i)
		var mh := maxi(1, h >> i)
		urovne.append([rgba.get_mipmap_offset(i) / 4, vzor.get_mipmap_offset(i) / 4, mw, mh, (mw + 3) / 4, (mh + 3) / 4])
	var praca := {"vstup": rgba.get_data(), "velkost": vzor.get_data_size(), "urovne": urovne, "vystup": PackedByteArray(), "hotovo": Semaphore.new(),
		"druh": {Image.FORMAT_DXT1: 0, Image.FORMAT_DXT5: 1, Image.FORMAT_RGTC_R: 2, Image.FORMAT_RGTC_RG: 3}[format]}
	_zamok.lock()
	if _vlakno == null:
		_vlakno = Thread.new()
		if _vlakno.start(_pracuj) != OK:
			_vlakno = null
			_nejde = true
			_zamok.unlock()
			return false
	_prace.append(praca)
	_zamok.unlock()
	_signal.post()
	praca["hotovo"].wait()
	if praca["vystup"].size() != vzor.get_data_size():
		return false
	img.set_data(w, h, mipy, format, praca["vystup"])
	return true


## Pred ukončením hry: vlákno uvoľní grafickú kartu a skončí.
static func zastav() -> void:
	if _vlakno == null:
		return
	_zamok.lock()
	_prace.append(null)
	_zamok.unlock()
	_signal.post()
	_vlakno.wait_to_finish()
	_vlakno = null


static func _pracuj() -> void:
	var pokusov := FileAccess.get_file_as_string(SKUSKA).to_int() if FileAccess.file_exists(SKUSKA) else 0
	var rd: RenderingDevice = null
	if pokusov < 2:
		DirAccess.make_dir_recursive_absolute(SKUSKA.get_base_dir())
		var f := FileAccess.open(SKUSKA, FileAccess.WRITE)
		if f:
			f.store_string(str(pokusov + 1))
			f.close()
		rd = RenderingServer.create_local_rendering_device()
	var program := RID()
	var retaz := RID()
	if rd != null:
		program = rd.shader_create_from_spirv(SHADER.get_spirv())
		if program.is_valid():
			retaz = rd.compute_pipeline_create(program)
			if retaz.is_valid() and not _pocita_spravne(rd, program, retaz):
				rd.free_rid(retaz)
				retaz = RID()
	if not retaz.is_valid():
		_nejde = true
		if pokusov < 2:
			DirAccess.remove_absolute(SKUSKA)      # nespadlo to, len to karta nevie – nabudúce sa skúsi znova
	else:
		DirAccess.remove_absolute(SKUSKA)
	while true:
		_signal.wait()
		_zamok.lock()
		var praca = _prace.pop_front() if not _prace.is_empty() else {}
		_zamok.unlock()
		if praca == null:
			break
		if praca.is_empty():
			continue
		if retaz.is_valid():
			praca["vystup"] = _spocitaj(rd, program, retaz, praca)
		praca["hotovo"].post()
	if rd != null:
		if program.is_valid():
			rd.free_rid(program)
		rd.free()


## Skúška na malom farebnom prechode: skomprimovať, rozbaliť a porovnať. Karta s chybným ovládačom by inak pokazila
## všetky povrchy v hre.
static func _pocita_spravne(rd: RenderingDevice, program: RID, retaz: RID) -> bool:
	var a := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			a.set_pixel(x, y, Color8((x + y) * 8, 255 - (x + y) * 8, 128))
	var d := _spocitaj(rd, program, retaz, {"vstup": a.get_data(), "velkost": 128, "druh": 0, "urovne": [[0, 0, 16, 16, 4, 4]]})
	if d.size() != 128:
		return false
	var b := Image.create_from_data(16, 16, false, Image.FORMAT_DXT1, d)
	if b.decompress() != OK:
		return false
	for y in 16:
		for x in 16:
			var r := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if absf(r.r - q.r) > 0.12 or absf(r.g - q.g) > 0.12 or absf(r.b - q.b) > 0.12:
				return false
	return true


static func _spocitaj(rd: RenderingDevice, program: RID, retaz: RID, praca: Dictionary) -> PackedByteArray:
	var vstup := rd.storage_buffer_create(praca["vstup"].size(), praca["vstup"])
	var vystup := rd.storage_buffer_create(praca["velkost"])
	var vysledok := PackedByteArray()
	if vstup.is_valid() and vystup.is_valid():
		var viazania: Array[RDUniform] = []
		for i in 2:
			var u := RDUniform.new()
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
			u.binding = i
			u.add_id([vstup, vystup][i])
			viazania.append(u)
		var sada := rd.uniform_set_create(viazania, program, 0)
		var zoznam := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(zoznam, retaz)
		rd.compute_list_bind_uniform_set(zoznam, sada, 0)
		for m in praca["urovne"]:
			var k := PackedInt32Array([m[0], m[1], m[2], m[3], m[4], m[5], praca["druh"], 0]).to_byte_array()
			rd.compute_list_set_push_constant(zoznam, k, k.size())
			rd.compute_list_dispatch(zoznam, (m[4] + 7) / 8, (m[5] + 7) / 8, 1)
		rd.compute_list_end()
		rd.submit()
		rd.sync()
		vysledok = rd.buffer_get_data(vystup)
	for r in [vstup, vystup]:
		if r.is_valid():
			rd.free_rid(r)      # sada väzieb zanikne s nimi
	return vysledok
