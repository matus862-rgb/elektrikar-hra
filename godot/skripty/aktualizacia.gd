extends Node
const JZ := preload("res://skripty/jazyk.gd")
const ULOZ := preload("res://skripty/ulozene.gd")
## Aktualizácia novej hry priamo z menu.
## Spúšťač pri zapnutej novej hre neotvára svoju stránku, takže hra sa o novej
## verzii musí dozvedieť sama: stiahne manifest, porovná ho so súbormi, ktoré má
## spúšťač zapísané v balik-index.json, a chýbajúce/zmenené súbory stiahne.
## Bežiace súbory hry (exe a pck) vymení po zatvorení malý pomocný skript,
## ktorý potom hru znova spustí cez Elektrikár.

signal zmena

var verzia := ""          # číslo novej verzie zo zoznamu na serveri (1.131, 1.132, …)
var manifest_url := "https://raw.githubusercontent.com/matus862-rgb/elektrikar-hra/main/manifest.json"

var stav := "nic"        # nic | hladam | dostupna | stahujem | hotovo | chyba
var sprava := ""
var velkost := 0         # spolu na stiahnutie (bajty)
var stiahnute := 0
var _treba: Array = []   # [{f, sha, size}]
var _hra_dir := ""       # …\hra
var _godot_dir := ""     # …\hra\godot
var _http: HTTPRequest
var _aktualny := 0       # koľko bajtov mali hotové súbory pred práve sťahovaným

var _plny_disk := false
var _caka_vymena := false   # nová verzia je pripravená vedľa bežiacej, vymení sa po zatvorení hry

const TICHO := 25.0      # toľko sekúnd bez jediného bajtu = spojenie je mŕtve, skúsi sa znova od miesta, kde skončilo


func zapnute() -> bool:
	if OS.has_feature("editor") or not OS.has_feature("windows"):
		return false
	var exe := OS.get_executable_path().replace("\\", "/")
	return exe.get_base_dir().get_file().to_lower() == "godot"


func _ready() -> void:
	if not zapnute():
		return
	_godot_dir = OS.get_executable_path().replace("\\", "/").get_base_dir()
	_hra_dir = _godot_dir.get_base_dir()
	_uprac_nedokoncene()
	_http = HTTPRequest.new()
	_http.timeout = 20.0     # len na zoznam súborov; samotné súbory sťahuje _stiahni bez časového limitu
	add_child(_http)
	get_tree().create_timer(1.5).timeout.connect(skontroluj)


## Pripravená nová verzia sa minule nestihla vymeniť (vypnutý počítač, zamknutý súbor): ponúkne sa znova.
func _uprac_nedokoncene() -> void:
	var ostalo := false
	for m in ["ElektrikarHra.pck.new", "ElektrikarHra.exe.new"]:
		if FileAccess.file_exists(_godot_dir + "/" + m):
			ostalo = true
			DirAccess.remove_absolute(_godot_dir + "/" + m)
	if ostalo:
		var idx := _index()
		if idx.erase("godot/hra.zip"):
			_uloz_index(idx)


## Hráč zavrel hru skôr, než sa stihla sama reštartovať: súbory sa vymenia aj tak.
func _exit_tree() -> void:
	if _caka_vymena:
		_vymen(false)


func _index() -> Dictionary:
	var t := FileAccess.get_file_as_string(_hra_dir + "/balik-index.json")
	var d = JSON.parse_string(t) if t != "" else null
	return d if d is Dictionary else {}


func _nastav(s: String, m := "") -> void:
	stav = s
	sprava = m
	zmena.emit()


func skontroluj() -> void:
	if stav in ["hladam", "stahujem", "hotovo"]:
		return
	_nastav("hladam")
	if _http.request(manifest_url + "?r=" + str(Time.get_unix_time_from_system())) != OK:
		_nastav("nic")
		return
	var v: Array = await _http.request_completed
	if v[0] != HTTPRequest.RESULT_SUCCESS or v[1] != 200:
		_nastav("nic")   # bez internetu sa hrá ďalej, nič netreba hlásiť
		return
	var m = JSON.parse_string((v[3] as PackedByteArray).get_string_from_utf8())
	if not (m is Dictionary):
		_nastav("nic")
		return
	verzia = str(m.get("hver", ""))
	var idx := _index()
	_treba = []
	velkost = 0
	for p in m.get("packs", []):
		var f: String = str(p.get("f", ""))
		if f == "" or ".." in f or f.begins_with("/"):
			continue
		var sha: String = str(p.get("sha", "")).to_lower()
		var ma: bool = str(idx.get(f, "")).to_lower() == sha and FileAccess.file_exists(_hra_dir + "/" + f)
		if not ma:
			_treba.append({"f": f, "sha": sha, "size": int(p.get("size", 0))})
			velkost += int(p.get("size", 0))
	if _treba.is_empty():
		_nastav("nic")
	else:
		_nastav("dostupna", str(m.get("gnotes", "")))


func spusti() -> void:
	if stav != "dostupna":
		return
	stiahnute = 0
	_aktualny = 0
	_nastav("stahujem")
	var idx := _index()
	var nova_hra := ""
	for p in _treba:
		var ciel: String = _hra_dir + "/" + p["f"]
		DirAccess.make_dir_recursive_absolute(ciel.get_base_dir())
		var tmp := ciel + ".tmp"
		var hotove := _aktualny
		var url: String = manifest_url.get_base_dir() + "/" + str(p["f"]) + "?v=" + str(p["sha"]).left(12)   # staršia kópia súboru z medzipamäte servera nevadí
		var ok := false
		for pokus in 2:
			DirAccess.remove_absolute(tmp)
			_aktualny = hotove
			if not await _stiahni(url, tmp, int(p["size"])):
				DirAccess.remove_absolute(tmp)
				_nastav("chyba", JZ.t("Novú verziu sa nepodarilo pripraviť na disku.") if _plny_disk else JZ.t("Sťahovanie sa prerušilo. Skontroluj internet a skús znova."))
				return
			if _sha(tmp) == p["sha"]:
				ok = true
				break
		if not ok:
			DirAccess.remove_absolute(tmp)
			_nastav("chyba", JZ.t("Stiahnutý súbor je poškodený. Skús to znova."))
			return
		_aktualny = hotove
		_aktualny += int(p["size"])
		if p["f"] == "godot/hra.zip":
			nova_hra = tmp      # rozbalí sa až nakoniec
		else:
			DirAccess.remove_absolute(ciel)
			if DirAccess.rename_absolute(tmp, ciel) != OK:      # súbor drží iný program (antivírus)
				_nastav("chyba", JZ.t("Novú verziu sa nepodarilo pripraviť na disku."))
				return
			idx[p["f"]] = p["sha"]
			_uloz_index(idx)
	if nova_hra != "":
		if not _priprav_hru(nova_hra):
			_zmaz_pripravene()
			DirAccess.remove_absolute(nova_hra)
			_nastav("chyba", JZ.t("Novú verziu sa nepodarilo pripraviť na disku."))
			return
		var zp := _godot_dir + "/hra.zip"
		DirAccess.remove_absolute(zp)
		DirAccess.rename_absolute(nova_hra, zp)
		for p in _treba:
			if p["f"] == "godot/hra.zip":
				idx["godot/hra.zip"] = p["sha"]
		_uloz_index(idx)
		_nastav("hotovo", JZ.t("Hotovo. Hra sa zavrie a otvorí sa Elektrikár – novú verziu zapneš tlačidlom SPUSTIŤ HRU."))
		_caka_vymena = true
		# hráč medzitým začal hrať: hra sa mu nezavrie pod rukami, počká, kým sa vráti do hlavného menu
		var h = get_parent()
		while h and "v_kapitole" in h and (h.v_kapitole or h.v_dedine or h._spustam):
			await get_tree().create_timer(0.5).timeout
		await get_tree().create_timer(3.0).timeout
		_vymen_a_restartuj()
	else:
		_nastav("hotovo", JZ.t("Hotovo. Nové súbory sa použijú pri ďalšom spustení kapitoly."))


## Stiahne súbor do tmp. Keď spojenie vypadne alebo stíchne, pokračuje od miesta, kde skončilo; vzdá sa až po štyroch
## pokusoch za sebou, pri ktorých neprišlo vôbec nič. (HTTPRequest by nedokončený súbor zmazal a jeho časový limit
## platí na celé sťahovanie – na pomalšom internete by sa hra neaktualizovala nikdy.)
func _stiahni(url: String, tmp: String, velkost_s: int) -> bool:
	var hotove := _aktualny
	var naprazdno := 0
	_plny_disk = false
	while naprazdno < 4 and not _plny_disk:
		var f := FileAccess.open(tmp, FileAccess.READ_WRITE if FileAccess.file_exists(tmp) else FileAccess.WRITE)
		if f == null:
			return false
		f.seek_end()
		var od := f.get_position()
		if velkost_s > 0 and od >= velkost_s:
			f.close()
			return true
		var v: Array = await _pokus(url, f, od, hotove)
		var kod := int(v[0])
		var prislo: bool = f.get_position() > od or kod == 200 and f.get_position() > 0
		f.close()
		if v[1] and kod in [200, 206]:
			return true
		naprazdno = 0 if prislo else naprazdno + 1
		if naprazdno < 4 and not _plny_disk:
			await get_tree().create_timer(1.0 + 2.0 * naprazdno).timeout
	return false


## Jeden pokus o stiahnutie od daného miesta; vráti [kód odpovede, či prišlo všetko].
func _pokus(url: String, f: FileAccess, od: int, hotove: int) -> Array:
	var tls := url.begins_with("https://")
	var zv := url.trim_prefix("https://").trim_prefix("http://")
	var host := zv.get_slice("/", 0)
	var cesta := zv.trim_prefix(host)
	var port := int(host.get_slice(":", 1)) if ":" in host else -1
	var c := HTTPClient.new()
	c.read_chunk_size = 1 << 18
	if c.connect_to_host(host.get_slice(":", 0), port, TLSOptions.client() if tls else null) != OK:
		return [0, false]
	var ms := Time.get_ticks_msec()      # kedy naposledy niečo prišlo
	var kod := 0
	while true:
		await get_tree().process_frame
		if c.poll() != OK:
			return [kod, false]
		var st := c.get_status()
		if st == HTTPClient.STATUS_CONNECTED and kod == 0:
			if c.request(HTTPClient.METHOD_GET, cesta, PackedStringArray(["Range: bytes=%d-" % od]) if od > 0 else PackedStringArray()) != OK:
				return [0, false]
			kod = -1
		elif st in [HTTPClient.STATUS_BODY, HTTPClient.STATUS_CONNECTED]:
			if kod == -1:
				kod = c.get_response_code()
				ms = Time.get_ticks_msec()
				if not kod in [200, 206]:
					return [kod, false]
				if kod == 200 and od > 0:
					f.resize(0)      # server nevie pokračovať, posiela súbor od začiatku
					f.seek(0)
			var dokedy := Time.get_ticks_msec() + 12      # menu sa pri sťahovaní nesmie sekať
			while c.get_status() == HTTPClient.STATUS_BODY and Time.get_ticks_msec() < dokedy:
				var cast := c.read_response_body_chunk()
				if cast.is_empty():
					break
				if not f.store_buffer(cast):
					_plny_disk = true
					return [0, false]
				ms = Time.get_ticks_msec()
			var n := hotove + f.get_position()
			if n != stiahnute:
				stiahnute = n
				zmena.emit()
			if c.get_status() == HTTPClient.STATUS_CONNECTED:
				return [kod, true]
		elif not st in [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING, HTTPClient.STATUS_CONNECTED]:
			return [kod, false]
		if Time.get_ticks_msec() - ms > TICHO * 1000.0:
			return [kod, false]
	return [kod, false]


func _sha(cesta: String) -> String:
	var f := FileAccess.open(cesta, FileAccess.READ)
	if f == null:
		return ""
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		hc.update(f.get_buffer(1 << 20))
	return hc.finish().hex_encode()


func _uloz_index(idx: Dictionary) -> void:
	ULOZ.zapis_text(JSON.stringify(idx), _hra_dir + "/balik-index.json")


## Rozbalí exe a pck vedľa bežiacej hry ako *.new (bežiace súbory sa nedajú prepísať).
func _priprav_hru(zip: String) -> bool:
	var z := ZIPReader.new()
	if z.open(zip) != OK:
		return false
	var hotovych := 0
	for n in z.get_files():
		var meno := n.get_file()
		if not meno in ["ElektrikarHra.exe", "ElektrikarHra.pck"]:
			continue
		var f := FileAccess.open(_godot_dir + "/" + meno + ".new", FileAccess.WRITE)
		if f == null:
			z.close()
			return false
		var obsah := z.read_file(n)
		f.store_buffer(obsah)
		f.close()
		# pri plnom disku by súbor ostal useknutý a po výmene by sa hra už nespustila
		var hc := HashingContext.new()
		hc.start(HashingContext.HASH_SHA256)
		hc.update(obsah)
		if obsah.is_empty() or hc.finish().hex_encode() != _sha(_godot_dir + "/" + meno + ".new"):
			z.close()
			return false
		hotovych += 1
	z.close()
	return hotovych == 2


func _zmaz_pripravene() -> void:
	for m in ["ElektrikarHra.pck.new", "ElektrikarHra.exe.new"]:
		if FileAccess.file_exists(_godot_dir + "/" + m):
			DirAccess.remove_absolute(_godot_dir + "/" + m)


func _vymen_a_restartuj() -> void:
	_vymen(true)
	get_tree().quit()


## Pomocný skript počká, kým sa hra zavrie, vymení súbory a (keď treba) spustí Elektrikár.
func _vymen(spustit: bool) -> void:
	_caka_vymena = false
	# Cesty len cez %~dp0 (priečinok, v ktorom skript leží): súbor .cmd číta Windows v starom kódovaní a cestu
	# s diakritikou, napríklad C:\Users\Matúš, by z neho neprečítal – hra by sa zavrela a nevymenila.
	var spustac := FileAccess.file_exists(_hra_dir.get_base_dir() + "/Elektrikar.exe") or FileAccess.file_exists(_hra_dir.get_base_dir() + "/elektrikar.exe")
	var cmd := "@echo off\r\ncd /d \"%~dp0\"\r\nset n=0\r\n:znova\r\nping 127.0.0.1 -n 2 > nul\r\nset /a n+=1\r\n"
	cmd += "if exist \"ElektrikarHra.pck.new\" move /y \"ElektrikarHra.pck.new\" \"ElektrikarHra.pck\" > nul 2>&1\r\n"
	cmd += "if exist \"ElektrikarHra.exe.new\" move /y \"ElektrikarHra.exe.new\" \"ElektrikarHra.exe\" > nul 2>&1\r\n"
	cmd += "if exist \"ElektrikarHra.pck.new\" if %n% lss 30 goto znova\r\n"
	cmd += "if exist \"ElektrikarHra.exe.new\" if %n% lss 30 goto znova\r\n"
	if spustac and spustit:
		cmd += "ping 127.0.0.1 -n 3 > nul\r\nstart \"\" \"%~dp0..\\..\\Elektrikar.exe\"\r\n"
	cmd += "del \"%~f0\"\r\n"
	var skript := _godot_dir + "/aktualizuj.cmd"
	var f := FileAccess.open(skript, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(cmd)
	f.close()
	OS.create_process("cmd.exe", ["/c", skript.replace("/", "\\")], false)
