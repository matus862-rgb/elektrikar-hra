extends RefCounted
## Jazyk hry. Zdrojový jazyk je slovenčina: texty v kóde a v dátach sú po slovensky
## a preklady sú v data/preklady/<kód>.json (slovenský text → preklad).
## Ovládacie prvky (tlačidlá, nápisy) sa prekladajú samy cez TranslationServer,
## zložené texty (s číslami, menami) sa prekladajú cez t() ešte pred doplnením hodnôt.

const JAZYKY := [["sk", "Slovenčina"], ["cs", "Čeština"], ["de", "Deutsch"], ["en", "English"], ["pl", "Polski"], ["hu", "Magyar"]]

static var kod := "sk"
static var _nacitane := false


static func nacitaj() -> void:
	if _nacitane:
		return
	_nacitane = true
	for j in JAZYKY:
		if j[0] == "sk":
			continue
		var cesta := "res://data/preklady/%s.json" % j[0]
		if not FileAccess.file_exists(cesta):
			continue
		var d = JSON.parse_string(FileAccess.get_file_as_string(cesta))
		if not d is Dictionary:
			continue
		var tr := Translation.new()
		tr.locale = j[0]
		for k in d:
			if str(d[k]) != "":
				tr.add_message(k, str(d[k]))
		TranslationServer.add_translation(tr)


static func nastav(k: String) -> void:
	nacitaj()
	kod = k if JAZYKY.any(func(j): return j[0] == k) else "sk"
	TranslationServer.set_locale(kod)


## Jazyk systému, ak ho hra pozná (inak angličtina; slovenčina pre Slovensko).
static func zo_systemu() -> String:
	var l := OS.get_locale_language()
	for j in JAZYKY:
		if j[0] == l:
			return l
	return "en"


static func t(s: String) -> String:
	if kod == "sk" or s == "":
		return s
	return String(TranslationServer.translate(s))


## Desatinné číslo: čiarka všade okrem angličtiny.
static func des(s: String) -> String:
	return s if kod == "en" else s.replace(".", ",")


static func nazov(k: String) -> String:
	for j in JAZYKY:
		if j[0] == k:
			return j[1]
	return k
