extends SceneTree
## Nezávislá kontrola pravidiel zapojenia: hotové zapojenie každej kapitoly náhodne pokazí a porovná, čo povedia pravidlá
## (elektrina.gd, podľa názvov žíl), s tým, kam by naozaj tiekol prúd (porucha.gd). Pravidlá nesmú uznať zapojenie,
## ktoré by v skutočnosti nešlo, nebolo chránené alebo by zhadzovalo istič.
##   godot --headless --path . --script …/elektrika_test.gd -- [pokusov] [semeno]

const POR := preload("res://skripty/porucha.gd")
const EL := preload("res://skripty/elektrina.gd")
const OCHRANA := ["lamp", "ledp", "flood", "fan", "socket", "ip44", "boiler", "stove", "wbox", "styk", "siren", "motor", "pir"]


## Pravdivostná tabuľka domu: pri každej polohe vypínačov, čo funguje; k tomu výpadky a ochranný vodič.
func _tabulka(h) -> Dictionary:
	var vypinace: Array = h.k["mounts"].filter(func(m): return m["acc"] in ["switch", "sw6"]).map(func(m): return m["id"])
	var o := {}
	var zle := []
	for x in 1 << vypinace.size():
		for i in vypinace.size():
			h.vyp[vypinace[i]] = bool(x >> i & 1)
		for c in h.el.obvody():
			var v := POR.vypadne(h, c)
			if v != "" and not zle.has("%s vypadne: %s" % [c["n"], v]):
				zle.append("%s vypadne: %s" % [c["n"], v])
		var rz := POR.rozvod(h)
		for s in POR.spotrebice(h):
			o["%d %s" % [x, s]] = POR.funguje(h, s, rz)
		for m in h.k["mounts"]:
			if m["acc"] in OCHRANA:
				var q: Dictionary = rz.get(m["id"] + ":PE", {})
				if q.keys() != ["PE"] and not zle.has("%s bez ochranného vodiča" % m["id"]):
					zle.append("%s bez ochranného vodiča" % m["id"])
	return {"t": o, "zle": zle}


func _rovnaka(a: Dictionary, b: Dictionary, h) -> String:
	for s in POR.spotrebice(h):
		var ine := 0
		var spolu := 0
		for kk in a:
			if kk.get_slice(" ", 1) == s:
				spolu += 1
				if a[kk] != b[kk]:
					ine += 1
		# schodisko: opačná poloha oboch vypínačov je to isté
		var schody: bool = h.k["mounts"].any(func(m): return m["acc"] == "sw6")
		if ine != 0 and not (schody and ine == spolu):
			return "%s sa nespráva ako má" % s
	return ""


func _initialize() -> void:
	var ar := OS.get_cmdline_user_args()
	var pokusov := int(ar[0]) if ar.size() > 0 else 4000
	var r := RandomNumberGenerator.new()
	r.seed = int(ar[1]) if ar.size() > 1 else 1
	var kap: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/kapitoly.json"))
	var falosne := 0
	var prisne := {}
	for i in kap.size():
		var vzor := POR.hotovy(i)
		var h0 := POR.dom(kap[i], vzor.duplicate(true))
		var dobra := _tabulka(h0)
		var er0: Array = []
		for d in h0.el.zariadenia():
			er0 += h0.el.chyby(d)
		if not dobra["zle"].is_empty() or not er0.is_empty() or not dobra["t"].values().any(func(x): return x):
			print("ELT zle: vzor kapitoly ", i + 1, " ", dobra["zle"], er0)
			falosne += 1
		var uznane := 0
		for n in pokusov:
			var h := POR.dom(kap[i], vzor.duplicate(true))
			var zmeny := []
			for z in r.randi_range(1, 3):
				var zar: Array = h.el.zariadenia()
				var d: String = zar[r.randi() % zar.size()]
				var p: Dictionary = h.el.tp(d)
				var zily: Array = p.keys()
				var a = r.randf()
				if d == "panel" and a < 0.2:
					var m: Dictionary = h.mods[r.randi() % h.mods.size()]
					if m["t"] != "main":
						if m["t"] in ["rcbo", "rcbo3"] and r.randf() < 0.3:
							m["nin"] = not m["nin"]
							zmeny.append("prepoj N %s" % m["id"])
						else:
							m["in"][r.randi() % m["in"].size()] = r.randi_range(0, 3)
							zmeny.append("vstup %s %s" % [m["id"], m["in"]])
				elif a < 0.6:
					var x = zily[r.randi() % zily.size()]
					var y = zily[r.randi() % zily.size()]
					var t = p[x]
					p[x] = p[y]
					p[y] = t
					zmeny.append("%s: %s↔%s" % [d, x, y])
				else:
					var x = zily[r.randi() % zily.size()]
					var T: Array = h.el.svorky(d).filter(func(t): return p.values().count(t["id"]) < int(t.get("cap", 1)))
					if not T.is_empty():
						p[x] = T[r.randi() % T.size()]["id"]
						zmeny.append("%s: %s→%s" % [d, x, p[x]])
			var er: Array = []
			for d in h.el.zariadenia():
				er += h.el.chyby(d)
			var je := _tabulka(h)
			var preco: String = ", ".join(je["zle"])
			if preco == "":
				preco = _rovnaka(dobra["t"], je["t"], h)
			if er.is_empty():
				uznane += 1
				if preco != "":
					falosne += 1
					if falosne < 40:
						print("ELT zle: kapitola %d uznaná, hoci %s; zmeny %s" % [i + 1, preco, zmeny])
			elif preco == "":
				# pravidlá sú prísnejšie než prúd (farby, označenie svoriek, druh ističa) – len prehľad
				var q: String = str(er[0]).get_slice(":", 1).strip_edges().left(70)
				if not prisne.has(q):
					prisne[q] = [0, i + 1, zmeny, er]
				prisne[q][0] += 1
		print("ELT kapitola %d: pokusov %d, uznaných %d" % [i + 1, pokusov, uznane])
	for q in prisne:
		print("ELT prísne %d× (kap %d) %s | %s" % [prisne[q][0], prisne[q][1], prisne[q][3], prisne[q][2]])
	print("ELT HOTOVO zle=%d" % falosne)
	quit()
