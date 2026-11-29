extends Node3D
## Hlavný uzol hry: menu, kapitola, hráč, inventár, dialógy, zbieranie a montáž.

const Miestnost := preload("res://skripty/miestnost.gd")
const Hrac := preload("res://skripty/hrac.gd")
const P := preload("res://skripty/predmety.gd")
const UI := preload("res://skripty/rozhranie.gd")
const K := preload("res://skripty/kable.gd")
const HH := {"switch": 0.044, "sw6": 0.044, "socket": 0.044, "box": 0.05, "ip44": 0.06, "flood": 0.1, "siren": 0.16, "fan": 0.08, "boiler": 0.44, "stove": 0.44, "motor": 0.24}

var kapitoly: Array = []
var IT: Dictionary
var CH: Dictionary
var PROLOG: Array
var hrdina := {"zena": true, "meno": "Ela"}

var miestnost
var hrac
var ui
var argy := {}

# stav kapitoly
var k: Dictionary          # dáta kapitoly
var inv := {}              # druh -> počet
var metre := {}            # kábel -> metre
var ziskane := {}          # potrebný materiál, ktorý už má
var sel = null             # vybraný predmet v ruke
var namontovane := {}      # id miesta -> uzol
var klik: Array = []       # [{uzol, druh, ...}]
var ciel = null
var zamok := false         # počas animácie/dialógu
var svorky := {}           # id -> {p, e, wall}
var kable := {}            # "a|b" -> body trasy
var caka = null            # prvý koniec ťahaného kábla
var caka_gula: MeshInstance3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		argy[p[0]] = p[1] if p.size() > 1 else "1"
	kapitoly = JSON.parse_string(FileAccess.get_file_as_string("res://data/kapitoly.json"))
	var tx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/texty.json"))
	IT = tx["IT"]
	CH = tx["CH"]
	PROLOG = tx["PROLOG"]
	ui = UI.new()
	ui.hra = self
	add_child(ui)
	if argy.has("kapitola"):
		await spusti(int(argy["kapitola"]) - 1, false)
		await _testovacie_kroky()
	else:
		ui.ukaz_menu(kapitoly)


## Dosadí rod a meno hrdinu do textu: {ženský|mužský}, {N}
func G(t: String) -> String:
	var r := RegEx.new()
	r.compile("\\{([^|{}]*)\\|([^{}]*)\\}")
	var vys := t
	for mt in r.search_all(t):
		vys = vys.replace(mt.get_string(0), mt.get_string(1) if hrdina["zena"] else mt.get_string(2))
	return vys.replace("{N}", hrdina["meno"])


# --- kapitola -----------------------------------------------------------------

func spusti(i: int, s_dialogom := true) -> void:
	if miestnost:
		miestnost.queue_free()
		await get_tree().process_frame
	k = kapitoly[i]
	inv = {}
	metre = {}
	ziskane = {}
	sel = null
	namontovane = {}
	klik = []
	svorky = {}
	kable = {}
	caka = null
	miestnost = Miestnost.new()
	miestnost.name = "Miestnost"
	add_child(miestnost)
	miestnost.postav(k)
	_predmety()
	for z in miestnost.znacky:
		klik.append({"uzol": z, "druh": "miesto", "m": z.get_meta("montaz")})
	for id in miestnost.kontajnery:
		klik.append({"uzol": miestnost.kontajnery[id]["g"], "druh": "kont", "id": id})
	var pd: Dictionary = k["panel"]
	var pn := K.normala(pd.get("wall", "back"))
	var pp: Vector3 = Miestnost.wpos(pd)
	svorky["panel"] = {"p": pp + Vector3(0, 0.42, 0) + pn * 0.06, "e": pp + Vector3(0, 0.43, 0) + pn * 0.035, "wall": pd.get("wall", "back")}
	klik.append({"uzol": miestnost.get_node("Rozvadzac"), "druh": "svorka", "id": "panel"})
	if not hrac:
		hrac = Hrac.new()
		add_child(hrac)
	hrac.umiestni(Vector3(0, 0, 1.8), 0.0)
	ui.zacni_kapitolu(k["name"])
	ui.obnov()
	if s_dialogom:
		hrac.aktivny = false
		var riadky: Array = (PROLOG if i == 0 else []) + k.get("intro", [])
		await ui.dialog(riadky)
	hrac.aktivny = true
	if not argy.has("snimka"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _predmety() -> void:
	for pi in k.get("items", []).size():
		var it: Dictionary = k["items"][pi]
		var o := P.vytvor(it["t"], IT)
		o.set_meta("info", {"t": it["t"], "extra": it.get("extra")})
		if it.has("in"):
			var c: Dictionary = miestnost.kontajnery[it["in"]]
			c["slot"].add_child(o)
			o.position = c["pos"]
			o.visible = false
			c["predmet"] = o
		else:
			miestnost.add_child(o)
			var a: Array = it["at"]
			o.position = Vector3(a[0], a[1], a[2])
			klik.append({"uzol": o, "druh": "predmet", "t": it["t"], "extra": it.get("extra")})
	for d in k.get("decoys", []):
		var o := P.vytvor(d["t"], IT)
		miestnost.add_child(o)
		o.position = Vector3(d["at"][0], d["at"][1], d["at"][2])
		klik.append({"uzol": o, "druh": "navnada", "msg": d["msg"]})


func potrebne() -> Dictionary:
	var r := {}
	for it in k.get("items", []):
		if not it.get("extra"):
			r[it["t"]] = r.get(it["t"], 0) + 1
	return r


# --- mierenie a akcie ---------------------------------------------------------------

func obrys(n: Node3D) -> AABB:
	var bb := AABB()
	var prvy := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		bb = b if prvy else bb.merge(b)
		prvy = false
	return bb


func _process(_dt: float) -> void:
	if not (ui.v_hre() and miestnost and hrac):
		return
	var kam: Camera3D = hrac.kamera
	var od: Vector3 = kam.global_position
	var smer: Vector3 = -kam.global_transform.basis.z
	ciel = null
	var naj := 2.4
	for c in klik:
		var u: Node3D = c["uzol"]
		if not is_instance_valid(u) or not u.is_visible_in_tree():
			continue
		var bb := obrys(u).grow(0.12 if c["druh"] in ["miesto", "predmet", "navnada", "svorka"] else 0.03)
		var bod = bb.intersects_ray(od, smer)
		if bod != null and od.distance_to(bod) < naj:
			naj = od.distance_to(bod)
			ciel = c
	ui.vyzva(_text_vyzvy())


func _text_vyzvy() -> String:
	if ciel == null:
		return ""
	match ciel["druh"]:
		"predmet":
			return "E – zobrať: " + IT[ciel["t"]]["n"]
		"navnada":
			return "E – pozrieť"
		"kont":
			var c: Dictionary = miestnost.kontajnery[ciel["id"]]
			return "" if c["otvoreny"] else "F – otvoriť"
		"svorka":
			var meno := nazov(ciel["id"])
			if je_kabel(sel):
				if caka == ciel["id"]:
					return "E – zrušiť ťahanie kábla"
				return ("E – dotiahnuť kábel sem: " if caka != null else "E – začať ťahať kábel z: ") + meno
			return meno
		"miesto":
			var m: Dictionary = ciel["m"]
			if sel == m["acc"]:
				return "E – namontovať: " + IT[m["acc"]]["n"]
			return "Sem patrí: " + IT[m["acc"]]["n"]
	return ""


func pouzi() -> void:
	if ciel == null or zamok:
		return
	match ciel["druh"]:
		"predmet":
			_zober(ciel)
		"navnada":
			ui.oznam(ciel["msg"])
		"kont":
			_otvor(miestnost.kontajnery[ciel["id"]])
		"miesto":
			_montuj(ciel["m"])
		"svorka":
			_svorka(ciel["id"])


func je_kabel(t) -> bool:
	return t != null and IT.get(t, {}).get("cable", 0) == 1


func nazov(id: String) -> String:
	if id == "panel":
		return "Rozvádzač"
	for m in k.get("mounts", []):
		if m["id"] == id:
			return m.get("n", id)
	return id


func kabel_hlaska(t: String) -> String:
	match t:
		"c25":
			return "Na zásuvky a bojler je 1,5 mm² málo, kábel by sa prehrieval. Treba 3×2,5."
		"c525":
			return "Trojfázový spotrebič potrebuje päť žíl: kábel 5×2,5."
		"c15o":
			return "Na vypínač ťahaj kábel CYKY-O 3×1,5. Potrebuješ hnedú a čiernu žilu, ochranný vodič vypínač nemá."
	return "Na svetlo patrí kábel CYKY 3×1,5 s ochranným vodičom."


func _svorka(id: String) -> void:
	if not je_kabel(sel):
		ui.oznam("%s. Najprv sem natiahni kábel: vyber ho v inventári." % nazov(id))
		return
	if caka == null:
		caka = id
		caka_gula = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.06
		sm.height = 0.12
		caka_gula.mesh = sm
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color.hex(0xf1d220ff)
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		caka_gula.material_override = gm
		miestnost.add_child(caka_gula)
		caka_gula.global_position = svorky[id]["p"]
		return
	var a: String = caka
	caka = null
	if is_instance_valid(caka_gula):
		caka_gula.queue_free()
	if a == id:
		return
	var w = null
	for x in k.get("wires", []):
		if (x[0] == a and x[1] == id) or (x[0] == id and x[1] == a):
			w = x
	if w == null:
		ui.oznam("Spoj %s – %s tu nedáva zmysel. Pozri schému v úlohách." % [nazov(a), nazov(id)], 3.6)
		return
	var kluc: String = w[0] + "|" + w[1]
	if kable.has(kluc):
		ui.oznam("Tento kábel je už natiahnutý.")
		return
	if w[2] != sel:
		ui.oznam(kabel_hlaska(w[2]), 4.0)
		return
	var body := K.trasa(svorky[w[0]], svorky[w[1]], k, kable.size() * 0.024)
	var dl := K.dlzka(body)
	if metre.get(sel, 0.0) < dl:
		ui.oznam("Kábla je málo. Hľadaj ďalší kotúč.")
		return
	metre[sel] -= dl
	kable[kluc] = body
	var t := K.trubica(body, Z_farba(IT[sel].get("col", 0xd9d8d0)))
	miestnost.add_child(t)
	ui.oznam("Natiahnuté: %s m kábla %s." % [String.num(dl, 1).replace(".", ","), IT[sel]["s"]])
	ui.obnov()


static func Z_farba(c: int) -> Color:
	return Color.hex((c << 8) | 0xff)


func _zober(c: Dictionary) -> void:
	klik.erase(c)
	var o: Node3D = c["uzol"]
	var info: Dictionary = o.get_meta("info")
	var tw := create_tween()
	var ciel_pos: Vector3 = hrac.kamera.to_global(Vector3(0.24, -0.3, -0.45))
	tw.tween_property(o, "global_position", ciel_pos, 0.3).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(o, "scale", Vector3.ONE * 0.35, 0.3)
	await tw.finished
	o.queue_free()
	dostan(info["t"], info.get("extra"))


func dostan(t: String, extra = null) -> void:
	inv[t] = inv.get(t, 0) + 1
	if IT[t].get("cable", 0):
		var m: float = IT[t].get("m", 30)
		if extra is Dictionary and extra.has("m"):
			m = extra["m"]
		metre[t] = metre.get(t, 0.0) + m
	if extra == null:
		ziskane[t] = ziskane.get(t, 0) + 1
	ui.oznam("Do inventára: %s. %s" % [IT[t]["n"], IT[t]["d"]], 3.2)
	if sel == null:
		sel = t
	var r := potrebne()
	var hotovo := true
	for x in r:
		if ziskane.get(x, 0) < r[x]:
			hotovo = false
	if hotovo:
		get_tree().create_timer(3.3).timeout.connect(func(): ui.oznam("Materiál je kompletný. Teraz k rozvádzaču: vypni istič a over skúšačkou.", 4.2))
	ui.obnov()


func _otvor(c: Dictionary) -> void:
	if c["otvoreny"]:
		return
	c["otvoreny"] = true
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	match c["druh"]:
		"crate":
			tw.tween_property(c["veko"], "rotation:x", -1.62, 0.6)
		"tool":
			tw.tween_property(c["veko"], "rotation:x", -1.22, 0.5)
		_:
			tw.tween_property(c["veko"], "position:z", 0.38, 0.5)
	await tw.finished
	var o = c["predmet"]
	if o and is_instance_valid(o):
		o.visible = true
		var info: Dictionary = o.get_meta("info")
		klik.append({"uzol": o, "druh": "predmet", "t": info["t"], "extra": info.get("extra")})
		ui.oznam("Niečo tu je! Zober si to.")
	else:
		ui.oznam(c["msg"] if c["msg"] != "" else "Prázdne. Hľadaj ďalej.")


func _montuj(m: Dictionary) -> void:
	var acc: String = m["acc"]
	if sel != acc or inv.get(acc, 0) <= 0:
		ui.oznam("Sem patrí: %s.%s" % [IT[acc]["n"], " Vyber ho v inventári." if inv.get(acc, 0) > 0 else ""])
		return
	zamok = true
	inv[acc] -= 1
	if inv[acc] <= 0:
		inv.erase(acc)
		sel = null
	var zn: Node3D = null
	for c in klik:
		if c["druh"] == "miesto" and c["m"]["id"] == m["id"]:
			zn = c["uzol"]
			klik.erase(c)
			break
	var d := P.namontuj(acc, IT)
	miestnost.add_child(d)
	d.global_transform = zn.global_transform
	zn.queue_free()
	d.scale = Vector3.ONE * 0.01
	var tw := create_tween()
	tw.tween_property(d, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	namontovane[m["id"]] = d
	var nn := K.normala(m["wall"])
	var wp: Vector3 = Miestnost.wpos(m)
	svorky[m["id"]] = {"p": wp + nn * 0.04, "wall": m["wall"]}
	if m["wall"] != "ceil":
		svorky[m["id"]]["e"] = wp + nn * 0.016 + Vector3(0, HH.get(acc, 0.0), 0)
	klik.append({"uzol": d, "druh": "svorka", "id": m["id"]})
	ui.oznam("Namontované: %s." % IT[acc]["n"])
	ui.obnov()
	await tw.finished
	zamok = false


# --- vstup ------------------------------------------------------------------------

func vyber(i: int) -> void:
	var zoznam: Array = inv.keys()
	if i >= 0 and i < zoznam.size():
		sel = null if sel == zoznam[i] else zoznam[i]
		ui.obnov()


func _unhandled_input(e: InputEvent) -> void:
	if not ui.v_hre():
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				hrac.aktivny = false
				ui.ukaz_menu(kapitoly)
			KEY_E:
				pouzi()
			KEY_F:
				if ciel and ciel["druh"] == "kont":
					pouzi()
			KEY_U:
				ui.prepni_ulohy()
			_:
				if e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:
					vyber(e.physical_keycode - KEY_1)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var zoznam: Array = inv.keys()
			if zoznam.is_empty():
				return
			var i: int = zoznam.find(sel)
			i = (i + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1) + zoznam.size()) % zoznam.size()
			sel = zoznam[i]
			ui.obnov()
		elif e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			pouzi()


# --- automatické skúšanie (spúšťa sa z príkazového riadku) -----------------------------

func _testovacie_kroky() -> void:
	if argy.has("vsetko"):
		# otvorí kontajnery, zoberie všetko a namontuje, čo sa dá
		for id in miestnost.kontajnery:
			await _otvor(miestnost.kontajnery[id])
		for c in klik.duplicate():
			if c["druh"] == "predmet":
				await _zober(c)
		for c in klik.duplicate():
			if c["druh"] == "miesto":
				sel = c["m"]["acc"]
				if inv.get(sel, 0) > 0:
					await _montuj(c["m"])
		for w in k.get("wires", []):
			sel = w[2]
			if svorky.has(w[0]) and svorky.has(w[1]):
				_svorka(w[0])
				_svorka(w[1])
		print("TEST kable=", kable.keys(), " metre=", metre)
		print("TEST inv=", inv, " namontovane=", namontovane.keys(), " potrebne=", potrebne(), " ziskane=", ziskane)
	if argy.has("pozicia"):
		var c: Array = Array(argy["pozicia"].split(",")).map(func(x): return float(x))
		hrac.umiestni(Vector3(c[0], 0, c[2]), c[3])
		hrac.pitch = c[4]
		hrac._otoc()
	if argy.has("dialog"):
		ui.dialog(PROLOG)
	if argy.has("snimka"):
		for i in 40:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(argy["snimka"])
		print("SNIMKA ", argy["snimka"])
	get_tree().quit()
