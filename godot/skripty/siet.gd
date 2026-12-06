extends Node
## Hra s kamarátom cez internet (2 hráči v jednej kapitole).
## Používa ten istý server ako pôvodná hra: miestnosť /r/KÓD preposiela správy, /lobby zoznam hier.
## Stav kapitoly sa po každej zmene pošle druhému hráčovi a ten si ho zlúči so svojím.

var SERVER := "elektrikar-mp.matus862.workers.dev"
var WS := "wss"
var HTTP := "https"
const ZNACKA := "◆ "   # hry novej verzie v zozname (aby sa nemiešali so starou)

var hra
var ws: WebSocketPeer
var kod := ""
var som_hostitel := false
var pripojene := false
var druhy := 0
var _cas_p := 0.0
var _cas_lobby := 0.0
var _stav_ws := -1
var avatar: Node3D
var meno_druheho := ""
var aplikujem := false
var stav_druheho := {}      # posledný stav od kamaráta (jeho inventár)
var nechaj := {}            # čo dostane kamarát späť po opätovnom pripojení
var _posledny := ""

signal zmena  # pre obrazovku čakárne


func zapnute() -> bool:
	return ws != null and pripojene


func _nahodny_kod() -> String:
	var z := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var s := ""
	for i in 5:
		s += z[randi() % z.length()]
	return s


func zaloz(kapitola: int, pevny_kod := "") -> void:
	kod = pevny_kod if pevny_kod != "" else _nahodny_kod()
	som_hostitel = true
	set_meta("kapitola", kapitola)
	_pripoj()
	_lobby_zapis()


func pripoj(k: String) -> void:
	kod = k.strip_edges().to_upper()
	som_hostitel = false
	_pripoj()


func _pripoj() -> void:
	ws = WebSocketPeer.new()
	ws.connect_to_url("%s://%s/r/%s" % [WS, SERVER, kod])
	pripojene = false
	druhy = 0
	zmena.emit()


func odpoj() -> void:
	if ws:
		_posli({"t": "bye"})
		ws.close()
	if som_hostitel and kod != "":
		_lobby_zapis(true)
	ws = null
	pripojene = false
	druhy = 0
	kod = ""
	if avatar:
		avatar.queue_free()
		avatar = null
	zmena.emit()


func _posli(o: Dictionary) -> void:
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(o))


## Zoznam otvorených hier – zavolá f(pole hier).
func zoznam(f: Callable) -> void:
	var r := HTTPRequest.new()
	add_child(r)
	r.request_completed.connect(func(_res, kod_http, _h, telo):
		var hry: Array = []
		if kod_http == 200:
			var d = JSON.parse_string(telo.get_string_from_utf8())
			if d is Dictionary:
				for x in d.get("rooms", []):
					if str(x.get("chn", "")).begins_with(ZNACKA):
						hry.append(x)
		f.call(hry)
		r.queue_free())
	r.request("%s://%s/lobby" % [HTTP, SERVER])


func _lobby_zapis(zavri := false) -> void:
	var r := HTTPRequest.new()
	add_child(r)
	r.request_completed.connect(func(_a, _b, _c, _d): r.queue_free())
	var ch: int = get_meta("kapitola", 0)
	var telo := {"code": kod, "name": hra.hrdina["meno"], "ch": ch, "chn": ZNACKA + hra.kapitoly[ch]["short"]}
	if zavri:
		telo = {"code": kod, "close": true}
	r.request("%s://%s/lobby" % [HTTP, SERVER], ["content-type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(telo))


func _process(dt: float) -> void:
	if ws == null:
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st != _stav_ws:
		_stav_ws = st
		if st == WebSocketPeer.STATE_OPEN:
			pripojene = true
			_posli({"t": "hi", "v": "g1", "meno": hra.hrdina["meno"], "zena": hra.hrdina["zena"]})
		elif st == WebSocketPeer.STATE_CLOSED:
			pripojene = false
			if ws.get_close_code() == 409 or (not som_hostitel and druhy == 0):
				hra.ui.oznam("Do hry sa nedá pripojiť – kód neexistuje alebo je hra plná.", 4.0)
			ws = null
		zmena.emit()
	if ws == null:
		return
	while ws.get_available_packet_count() > 0:
		var d = JSON.parse_string(ws.get_packet().get_string_from_utf8())
		if d is Dictionary:
			_sprava(d)
	if som_hostitel and druhy < 2:
		_cas_lobby -= dt
		if _cas_lobby <= 0:
			_cas_lobby = 20.0
			_lobby_zapis()
	# poloha každú desatinu sekundy
	_cas_p -= dt
	if _cas_p <= 0 and druhy >= 2 and hra.hrac and hra.ui.hud.visible:
		_cas_p = 0.1
		var p: Vector3 = hra.hrac.global_position
		_posli({"t": "p", "x": p.x, "z": p.z, "y": hra.hrac.yaw, "pi": hra.hrac.pitch, "s": hra.sel if hra.sel != null else ""})


func _sprava(d: Dictionary) -> void:
	match d.get("t"):
		"peers":
			druhy = int(d["n"])
			if druhy >= 2 and som_hostitel:
				_lobby_zapis(true)
				_posli({"t": "hi", "v": "g1", "meno": hra.hrdina["meno"], "zena": hra.hrdina["zena"]})
			elif druhy < 2 and meno_druheho != "":
				hra.ui.oznam("%s odišiel z hry." % meno_druheho, 3.5)
				if som_hostitel and not stav_druheho.is_empty():
					var kde := Vector3.ZERO
					if avatar and is_instance_valid(avatar):
						kde = avatar.get_meta("ciel", avatar.position)
					nechaj = hra.kamarat_odisiel(stav_druheho.get("inv", {}), stav_druheho.get("metre", {}), kde)
					stav_druheho = {}
				if avatar:
					avatar.queue_free()
					avatar = null
			zmena.emit()
		"hi":
			if d.get("v") != "g1":
				return
			meno_druheho = str(d.get("meno", "Kamarát"))
			zmena.emit()
			if som_hostitel:
				# hostiteľ pošle kapitolu a celý stav
				var ch: int = get_meta("kapitola", 0)
				if not (hra.miestnost and hra.k == hra.kapitoly[ch] and hra.ui.hud.visible):
					await hra.spusti(ch, false)
					nechaj = {}
				_posli({"t": "start", "ch": ch, "stav": hra.stav_slovnik(), "nechaj": nechaj})
				nechaj = {}
				hra.ui.oznam("%s je v hre s tebou." % meno_druheho, 3.5)
		"start":
			aplikujem = true
			await hra.spusti(int(d["ch"]), false, d["stav"])
			aplikujem = false
			hra.vrat_veci(d.get("nechaj", {}))
			hra.ui.oznam("Hráte spolu s %s. Postup sa započíta obom." % meno_druheho, 4.0)
		"stav":
			if hra.miestnost and int(d["s"].get("i", hra.kap_i)) != hra.kap_i:
				# stav z inej kapitoly sa nesmie zlúčiť do tejto miestnosti
				if not som_hostitel:
					aplikujem = true
					await hra.spusti(int(d["s"]["i"]), false, d["s"])
					aplikujem = false
				return
			if hra.miestnost:
				_posledny = _otlacok(d["s"])
				if som_hostitel:
					stav_druheho = {"inv": d["s"].get("inv", {}), "metre": d["s"].get("metre", {})}
				aplikujem = true
				hra.zluc_stav(d["s"])
				aplikujem = false
		"p":
			_poloha(d)
		"bye":
			druhy = 1
			zmena.emit()


static func _otlacok(st: Dictionary) -> String:
	var c := st.duplicate()
	c.erase("poz")
	c.erase("sel")
	return JSON.stringify(c)


func posli_stav(st: Dictionary) -> void:
	if aplikujem or druhy < 2:
		return
	var o := _otlacok(st)
	if o == _posledny:
		return
	_posledny = o
	_posli({"t": "stav", "s": st})


# --- postava kamaráta ----------------------------------------------------------

func _poloha(d: Dictionary) -> void:
	if hra.miestnost == null:
		return
	if avatar == null or not is_instance_valid(avatar):
		avatar = _postava()
		hra.miestnost.add_child(avatar)
		avatar.position = Vector3(d["x"], 0, d["z"])
	avatar.set_meta("ciel", Vector3(d["x"], 0, d["z"]))
	avatar.set_meta("yaw", float(d["y"]))
	var s: String = d.get("s", "")
	if avatar.get_meta("drzi", "") != s:
		avatar.set_meta("drzi", s)
		var ruka: Node3D = avatar.get_node("Ruka")
		for c in ruka.get_children():
			c.queue_free()
		if s != "":
			var o := preload("res://skripty/predmety.gd").vytvor(s, hra.IT)
			o.scale = Vector3.ONE * 0.8
			ruka.add_child(o)


func _postava() -> Node3D:
	var TV = preload("res://skripty/tvary.gd")
	var g := Node3D.new()
	g.name = "Kamarat"
	var bunda := TV.mat(0x2e5aa8, 0.85)
	var nohavice := TV.mat(0x2b2f36, 0.9)
	var koza := TV.mat(0xe0b49a, 0.6)
	for s in [-0.1, 0.1]:
		TV.cy(g, 0.07, 0.065, 0.85, nohavice, Vector3(s, 0.43, 0))
		TV.rb(g, 0.11, 0.08, 0.24, 0.03, TV.mat(0x1c1c1e, 0.7), Vector3(s, 0.04, -0.04))
	var trup := TV.rb(g, 0.42, 0.62, 0.24, 0.08, bunda, Vector3(0, 1.17, 0))
	TV.bx(g, Vector3(0.43, 0.05, 0.25), TV.mat(0xdfe3e6, 0.3), Vector3(0, 1.05, 0))
	for s in [-1, 1]:
		var r := TV.cy(g, 0.055, 0.05, 0.6, bunda, Vector3(s * 0.26, 1.15, 0))
		r.rotation.z = s * 0.08
	var hlava := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.24
	hlava.mesh = sm
	hlava.material_override = koza
	hlava.position.y = 1.62
	g.add_child(hlava)
	var prilba := MeshInstance3D.new()
	var ph := SphereMesh.new()
	ph.radius = 0.125
	ph.height = 0.25
	ph.is_hemisphere = true
	prilba.mesh = ph
	prilba.material_override = TV.plast(0xf1d220, 0.4)
	prilba.position.y = 1.66
	g.add_child(prilba)
	var celovka := SpotLight3D.new()
	celovka.light_color = Color.hex(0xfff0d8ff)
	celovka.light_energy = 2.5
	celovka.spot_range = 9
	celovka.spot_angle = 28
	celovka.position = Vector3(0, 1.7, -0.13)
	g.add_child(celovka)
	var ruka := Node3D.new()
	ruka.name = "Ruka"
	ruka.position = Vector3(0.3, 0.95, -0.2)
	g.add_child(ruka)
	var l := Label3D.new()
	l.text = meno_druheho
	l.font_size = 48
	l.pixel_size = 0.004
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 1.95
	l.outline_size = 8
	l.modulate = Color(1, 0.85, 0.2)
	g.add_child(l)
	return g


func _physics_process(dt: float) -> void:
	if avatar and is_instance_valid(avatar) and avatar.has_meta("ciel"):
		avatar.position = avatar.position.lerp(avatar.get_meta("ciel"), min(1.0, dt * 10))
		avatar.rotation.y = lerp_angle(avatar.rotation.y, avatar.get_meta("yaw"), min(1.0, dt * 10))
