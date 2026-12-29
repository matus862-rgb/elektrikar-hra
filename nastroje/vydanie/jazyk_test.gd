extends SceneTree
## Zmena jazyka uprostred kapitoly aj nočnej poruchy: v údajoch kapitoly nesmie ostať nič v starom jazyku a v ukladanom stave
## nesmie byť text (dvaja hráči môžu mať každý iný jazyk). Spúšťa sa cez --script, s odomknutým príbehom.
var zle := 0
func cakaj(n: int) -> void:
	for i in n: await process_frame
func rozdiel(a, b, p: String) -> void:
	if a is Dictionary and b is Dictionary:
		for x in a:
			if b.has(x): rozdiel(a[x], b[x], p + "." + str(x))
	elif a is Array and b is Array:
		for i in mini(a.size(), b.size()): rozdiel(a[i], b[i], p + "[]")
	elif a is String and b is String and a != b:
		zle += 1
		print("JAZT %s: %s | %s" % [p, a.left(50), b.left(50)])
func _initialize() -> void:
	root.add_child(load("res://main.tscn").instantiate())
	var h = root.get_child(-1)
	await cakaj(700)
	h.ui.titul.visible = false
	h.zmaz_stavy()
	for i in 17:
		h.zmen_jazyk("sk")
		h.ui.menu.visible = false
		await h.spusti(i, false)
		await cakaj(30)
		h.zmen_jazyk("hu")
		rozdiel(h.k, h.kapitoly[i], "%d" % (i + 1))
		var hu: Array = h.mods.map(func(m): return str(m.get("lbl", "")))
		h.zmen_jazyk("sk")
		if hu != h.mods.map(func(m): return str(m.get("lbl", ""))):
			zle += 1
			print("JAZT %d: popis ističa sa v stave mení s jazykom %s" % [i + 1, hu])
	h.spusti_poruchu(0)
	await cakaj(500)
	var sk: String = h.porucha["chyby"][0]["text"]
	h.zmen_jazyk("de")
	if h.porucha["chyby"][0]["text"] == sk:
		zle += 1
		print("JAZT opis poruchy ostal po slovensky: ", sk)
	print("JAZT HOTOVO zle=", zle)
	quit()
