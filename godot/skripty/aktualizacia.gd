extends Node
const JZ := preload("res://skripty/jazyk.gd")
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
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	get_tree().create_timer(1.5).timeout.connect(skontroluj)


func _process(_dt: float) -> void:
	if stav == "stahujem" and _http:
		var n: int = _aktualny + maxi(_http.get_downloaded_bytes(), 0)
		if n != stiahnute:
			stiahnute = n
			zmena.emit()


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
	_http.download_file = ""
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
		_http.download_file = tmp
		_http.body_size_limit = 400 << 20
		var url: String = manifest_url.get_base_dir() + "/" + str(p["f"])
		if _http.request(url) != OK:
			_nastav("chyba", JZ.t("Nepodarilo sa začať sťahovanie."))
			return
		var v: Array = await _http.request_completed
		_http.download_file = ""
		if v[0] != HTTPRequest.RESULT_SUCCESS or v[1] != 200:
			DirAccess.remove_absolute(tmp)
			_nastav("chyba", JZ.t("Sťahovanie sa prerušilo. Skontroluj internet a skús znova."))
			return
		if _sha(tmp) != p["sha"]:
			DirAccess.remove_absolute(tmp)
			_nastav("chyba", JZ.t("Stiahnutý súbor je poškodený. Skús to znova."))
			return
		_aktualny += int(p["size"])
		if p["f"] == "godot/hra.zip":
			nova_hra = tmp      # rozbalí sa až nakoniec
		else:
			DirAccess.remove_absolute(ciel)
			DirAccess.rename_absolute(tmp, ciel)
			idx[p["f"]] = p["sha"]
			_uloz_index(idx)
	if nova_hra != "":
		if not _priprav_hru(nova_hra):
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
		await get_tree().create_timer(2.0).timeout
		_vymen_a_restartuj()
	else:
		_nastav("hotovo", JZ.t("Hotovo. Nové súbory sa použijú pri ďalšom spustení kapitoly."))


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
	var f := FileAccess.open(_hra_dir + "/balik-index.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(idx))


## Rozbalí exe a pck vedľa bežiacej hry ako *.new (bežiace súbory sa nedajú prepísať).
func _priprav_hru(zip: String) -> bool:
	var z := ZIPReader.new()
	if z.open(zip) != OK:
		return false
	var ok := false
	for n in z.get_files():
		var meno := n.get_file()
		if not meno in ["ElektrikarHra.exe", "ElektrikarHra.pck"]:
			continue
		var f := FileAccess.open(_godot_dir + "/" + meno + ".new", FileAccess.WRITE)
		if f == null:
			z.close()
			return false
		f.store_buffer(z.read_file(n))
		f.close()
		ok = true
	z.close()
	return ok


## Pomocný skript počká, kým sa hra zavrie, vymení súbory a spustí Elektrikár.
func _vymen_a_restartuj() -> void:
	var g := _godot_dir.replace("/", "\\")
	var spustac := ""
	for kand in [_hra_dir.get_base_dir() + "/Elektrikar.exe", _hra_dir.get_base_dir() + "/elektrikar.exe"]:
		if FileAccess.file_exists(kand):
			spustac = kand.replace("/", "\\")
			break
	var cmd := "@echo off\r\ncd /d \"%s\"\r\nset n=0\r\n:znova\r\nping 127.0.0.1 -n 2 > nul\r\nset /a n+=1\r\n" % g
	cmd += "if exist \"ElektrikarHra.pck.new\" move /y \"ElektrikarHra.pck.new\" \"ElektrikarHra.pck\" > nul 2>&1\r\n"
	cmd += "if exist \"ElektrikarHra.exe.new\" move /y \"ElektrikarHra.exe.new\" \"ElektrikarHra.exe\" > nul 2>&1\r\n"
	cmd += "if exist \"ElektrikarHra.pck.new\" if %n% lss 30 goto znova\r\n"
	cmd += "if exist \"ElektrikarHra.exe.new\" if %n% lss 30 goto znova\r\n"
	if spustac != "":
		cmd += "ping 127.0.0.1 -n 3 > nul\r\nstart \"\" \"%s\"\r\n" % spustac
	cmd += "del \"%~f0\"\r\n"
	var skript := _godot_dir + "/aktualizuj.cmd"
	var f := FileAccess.open(skript, FileAccess.WRITE)
	if f == null:
		get_tree().quit()
		return
	f.store_string(cmd)
	f.close()
	OS.create_process("cmd.exe", ["/c", skript.replace("/", "\\")], false)
	get_tree().quit()
