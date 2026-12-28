extends Node
## Meranie plynulosti počas hry: koľko snímok za sekundu ide doma a v dedine a ako často obraz zaseká.
## Hráč si údaje skopíruje v Nastaveniach a môže ich poslať, keď mu hra nejde plynulo. Nikam sa neposielajú samy.

const KDE := ["dom", "dedina"]
const PRIEHRADKY := [4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 17.5, 20.0, 25.0, 34.0, 50.0, 100.0, 1e9]      # ms na snímku

var hra
var _m := {}
var _odklad := 0.0      # tesne po príchode sa ešte dočítava, to do plynulosti nepatrí


func _init() -> void:
	for x in KDE:
		_m[x] = {"n": 0, "cas": 0.0, "p": PackedInt32Array(), "naj": 0.0, "gpu": 0.0, "mierka": 0.0}
		_m[x]["p"].resize(PRIEHRADKY.size())


# --- záznam o chybách a nečakaných zavretiach -------------------------------------------
# Kým hra beží, je na disku súbor BEZI s tým, čo hráč práve robí. Pri riadnom zavretí zmizne; keď po štarte ešte existuje,
# hra sa minule zavrela nečakane (pád, vypnutý počítač, Správca úloh) a zapíše sa to do údajov pre autora.
const BEZI := "user://bezi.txt"
const PADY := "user://nedokoncene.txt"
const NAJVIAC_CHYB := 6

class Zapisnik extends Logger:
	var zamok := Mutex.new()
	var chyby := {}      # text → koľkokrát

	func _log_error(funkcia: String, subor: String, riadok: int, kod: String, dovod: String, _editor: bool, typ: int, stopy: Array) -> void:
		if typ == ERROR_TYPE_WARNING:
			return
		var kde := "%s:%d %s" % [subor.get_file(), riadok, funkcia]
		for b in stopy:
			if b is ScriptBacktrace and b.get_frame_count() > 0:
				kde += " < %s:%d %s" % [b.get_frame_file(0).get_file(), b.get_frame_line(0), b.get_frame_function(0)]
		var t := ("%s %s (%s)" % [kod, dovod, kde]).replace("\n", " ").left(260)
		zamok.lock()
		if chyby.has(t):
			chyby[t] += 1
		elif chyby.size() < 40:
			chyby[t] = 1
		zamok.unlock()

var _zapisnik: Zapisnik
var _hra_od := 0
var _minuta := 0.0


func _ready() -> void:
	if hra == null or OS.has_feature("editor") and not "--pad_test" in OS.get_cmdline_user_args():
		return      # skúšky si záznam nevedú
	_zapisnik = Zapisnik.new()
	OS.add_logger(_zapisnik)
	_hra_od = int(Time.get_unix_time_from_system())
	if FileAccess.file_exists(BEZI):
		var minule := FileAccess.get_file_as_string(BEZI).strip_edges().left(200)
		var zoznam := _riadky(PADY)
		zoznam.append(minule if minule != "" else "neznámy čas")
		_zapis(PADY, "\n".join(zoznam.slice(-5)))
	zaznac()
	zaznac.call_deferred()      # už s načítanými nastaveniami


func _riadky(cesta: String) -> PackedStringArray:
	return FileAccess.get_file_as_string(cesta).left(4000).split("\n", false) if FileAccess.file_exists(cesta) else PackedStringArray()


func _zapis(cesta: String, text: String) -> void:
	var f := FileAccess.open(cesta, FileAccess.WRITE)
	if f:
		f.store_string(text)


## Čo hráč práve robí (volá sa pri zmene miesta a raz za minútu).
func zaznac() -> void:
	if _zapisnik == null:
		return
	_minuta = 0.0
	var kde := "menu"
	if hra._spustam:
		kde = "načítavanie"
	elif hra.v_dedine:
		kde = "dedina"
	elif hra.v_kapitole:
		kde = "kapitola %d%s" % [hra.kap_i + 1, "" if hra.porucha.is_empty() else ", porucha"]
	_zapis(BEZI, "%s, %s, grafika %d, po %d min" % [Time.get_datetime_string_from_system(false, true).left(16), kde, int(hra.nastavenia["kvalita"]),
		(int(Time.get_unix_time_from_system()) - _hra_od) / 60])


func _exit_tree() -> void:
	if _zapisnik != null:
		OS.remove_logger(_zapisnik)
		DirAccess.remove_absolute(BEZI)


func _udaje_o_chybach(r: PackedStringArray) -> void:
	if _zapisnik == null:
		return
	_zapisnik.zamok.lock()
	var ch: Dictionary = _zapisnik.chyby.duplicate()
	_zapisnik.zamok.unlock()
	r.append("Chyby od spustenia: %d" % ch.values().reduce(func(a, b): return a + b, 0))
	for t in ch.keys().slice(0, NAJVIAC_CHYB):
		r.append("  %d× %s" % [ch[t], t])
	var p := _riadky(PADY)
	r.append("Nečakané zavretia: %s" % ("žiadne" if p.is_empty() else "%d, naposledy %s" % [p.size(), "; ".join(p.slice(-3))]))


func _process(dt: float) -> void:
	_minuta += dt
	if _minuta > 60.0:
		zaznac()
	if hra == null or hra.ui == null or not hra.ui.v_hre() or hra._spustam or not get_window().has_focus():
		_odklad = 2.0
		return
	if _odklad > 0.0:
		_odklad -= dt
		return
	var x: Dictionary = _m["dedina" if hra.v_dedine else "dom"]
	var ms := dt * 1000.0
	x["n"] += 1
	x["cas"] += dt
	x["naj"] = maxf(x["naj"], ms)
	x["mierka"] += get_viewport().scaling_3d_scale
	x["gpu"] += maxf(0.0, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	for i in PRIEHRADKY.size():
		if ms <= PRIEHRADKY[i]:
			x["p"][i] += 1
			break


## Snímok za sekundu, pod ktoré klesne najpomalšie jedno percento snímok.
func _najpomalsie(x: Dictionary) -> int:
	var treba := maxi(1, int(x["n"] * 0.01))
	var mam := 0
	for i in range(PRIEHRADKY.size() - 1, -1, -1):
		mam += x["p"][i]
		if mam >= treba:
			return roundi(1000.0 / (PRIEHRADKY[i] if PRIEHRADKY[i] < 1e8 else maxf(x["naj"], 100.0)))
	return 0


## Pre autora hry, preto vždy po slovensky.
func udaje() -> String:
	var r := PackedStringArray()
	var N: Dictionary = hra.nastavenia
	r.append("Elektrikár %s" % str(ProjectSettings.get_setting("application/config/version", "")))
	r.append("Grafická karta: %s (%s %s; ovládač %s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_api_version(), " ".join(OS.get_video_adapter_driver_info())])
	r.append("Procesor: %s (%d vlákien), pamäť %.0f GB" % [OS.get_processor_name(), OS.get_processor_count(), float(OS.get_memory_info().get("physical", 0)) / 1073741824.0])
	r.append("Systém: %s %s" % [OS.get_distribution_name(), OS.get_version()])
	var okno := get_window().size
	r.append("Obraz: %d × %d%s, %.0f Hz" % [okno.x, okno.y, ", celá obrazovka" if bool(N["cela"]) else "", maxf(0.0, DisplayServer.screen_get_refresh_rate())])
	r.append("Grafika: %s, rozlíšenie %d %%%s" % [["Nízka", "Stredná", "Vysoká", "Ultra"][clampi(int(N["kvalita"]), 0, 3)], roundi(float(N.get("mierka3d", 1.0)) * 100.0), ", automaticky znižovať" if bool(N.get("auto_mierka", true)) else ""])
	for k in KDE:
		var x: Dictionary = _m[k]
		if x["n"] < 60:
			continue
		var sek: int = x["p"][PRIEHRADKY.size() - 1] + x["p"][PRIEHRADKY.size() - 2]
		r.append("%s: %d snímok/s, najhoršie 1 %% pod %d, seknutia nad 50 ms: %d (najdlhšie %.0f ms), karta %.1f ms, skutočné rozlíšenie %d %%, merané %d:%02d min" % ["V domoch" if k == "dom" else "V dedine",
			roundi(x["n"] / maxf(x["cas"], 0.001)), _najpomalsie(x), sek, x["naj"], x["gpu"] / x["n"], roundi(x["mierka"] / x["n"] * 100.0), int(x["cas"]) / 60, int(x["cas"]) % 60])
	r.append("Pamäť grafiky: %.0f MB, textúry %.0f MB, kompresia %s" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"áno" if preload("res://skripty/kompresor.gd").vie() else "nie"])
	_udaje_o_chybach(r)
	return "\n".join(r)
