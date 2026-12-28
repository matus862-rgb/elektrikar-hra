extends RefCounted
## Kontrola údajov z uložených súborov (nastavenia, postup). Súbor sa môže pokaziť – výpadok prúdu počas zápisu, chyba disku,
## ručná úprava. Hodnota zlého druhu by hru zastavila hneď pri štarte alebo pri vstupe do dediny; tu sa nahradí
## predvolenou, prípadne ju doplní záložná kópia postupu.

## Povolené rozsahy číselných nastavení (rovnaké ako posuvníky na obrazovke Nastavenia).
const ROZSAHY := {"hlasitost": [0.0, 100.0], "hudba": [0.0, 100.0], "prostredie": [0.0, 100.0], "citlivost": [0.2, 3.0], "citlivost_ovl": [0.3, 2.5],
	"fov": [50.0, 80.0], "jas": [0.6, 1.8], "mierka3d": [0.5, 1.0], "kvalita": [0.0, 3.0]}


static func je_cislo(v) -> bool:
	return v is int or (v is float and is_finite(v))


static func je_kratky_text(v, najviac: int) -> bool:
	return v is String and v.length() <= najviac


## Jedno nastavenie: druh musí sedieť s predvoleným, číslo aj s rozsahom.
static func nastavenie(kluc: String, v, predvolene):
	if predvolene is bool:
		return v if v is bool else predvolene
	if predvolene is int or predvolene is float:
		if not je_cislo(v):
			return predvolene
		var r: Array = ROZSAHY.get(kluc, [-1e9, 1e9])
		var x := clampf(float(v), r[0], r[1])
		return int(x) if predvolene is int else x
	if predvolene is String:
		return v if je_kratky_text(v, 12) else predvolene
	if predvolene is Dictionary:      # vlastné klávesy: akcia → kód klávesu
		if not v is Dictionary:
			return predvolene
		var d := {}
		for a in v:
			if a is String and v[a] is int and v[a] >= 0 and v[a] <= 0x7fffffff:
				d[a] = v[a]
		return d
	return predvolene


## Položka postupu; null = nedá sa použiť (vezme sa zo záložnej kópie alebo ako keby nebola).
static func postup(kluc: String, v):
	match kluc:
		"odomknute":
			return clampi(int(v), 0, 99) if je_cislo(v) else null
		"posledna":
			return clampi(int(v), -1, 99) if je_cislo(v) else null
		"fero":
			return clampi(int(v), 0, 9999) if je_cislo(v) else null
		"dedina_videna", "fero_videny":
			return v if v is bool else null
		"hviezdy":
			if not v is Dictionary:
				return null
			var h := {}
			for k in v:
				if str(k).is_valid_int() and int(str(k)) >= 0 and int(str(k)) < 100 and je_cislo(v[k]):
					h[str(int(str(k)))] = clampi(int(v[k]), 0, 3)
			return h
		"poruchy":
			if not v is Dictionary:
				return null
			var p := {}
			for k in ["n", "dv", "hv"]:
				if v.has(k) and je_cislo(v[k]):
					p[k] = clampi(int(v[k]), 0, 99999)
			for k in ["posl", "dposl"]:
				if v.has(k) and je_cislo(v[k]):
					p[k] = clampi(int(v[k]), -1, 99)
			if je_kratky_text(v.get("dkto"), 60):
				p["dkto"] = v["dkto"]
			return p
		"hrdina":
			if not v is Dictionary or not je_kratky_text(v.get("meno"), 40) or str(v["meno"]).strip_edges() == "":
				return null
			var q: Dictionary = v.duplicate(true)
			if not q.get("zena") is bool:
				q["zena"] = true
			if not q.get("vzhlad", {}) is Dictionary:
				q["vzhlad"] = {}
			return q
	return v


## Zápis súboru vcelku: najprv vedľa, prečíta sa späť a až keď sedí, ide na miesto starého. Pri plnom disku alebo výpadku
## ostane starý (Godot pri plnom disku chybu nehlási a súbor by ostal prázdny).
static func zapis_text(text: String, cesta: String) -> bool:
	var docasny := cesta + ".novy"
	var f := FileAccess.open(docasny, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(docasny) != text:
		DirAccess.remove_absolute(docasny)
		return false
	if DirAccess.rename_absolute(docasny, cesta) == OK:
		return true
	if FileAccess.file_exists(cesta):
		DirAccess.remove_absolute(cesta)
	return DirAccess.rename_absolute(docasny, cesta) == OK


static func zapis(cf: ConfigFile, cesta: String) -> bool:
	return zapis_text(cf.encode_to_text(), cesta)


## Odkiaľ čítať: keď počítač vypadol presne medzi zmazaním starého a premenovaním nového súboru, je tam zatiaľ len „.novy“.
static func na_citanie(cesta: String) -> String:
	return cesta + ".novy" if not FileAccess.file_exists(cesta) and FileAccess.file_exists(cesta + ".novy") else cesta
