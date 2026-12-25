extends Node
const JZ := preload("res://skripty/jazyk.gd")
## Hra s kamarátom cez internet (2 hráči v jednej kapitole).
## Používa ten istý server ako pôvodná hra: miestnosť /r/KÓD preposiela správy, /lobby zoznam hier.
## Stav kapitoly sa po každej zmene pošle druhému hráčovi a ten si ho zlúči so svojím.

var SERVER := "elektrikar-mp.matus862.workers.dev"
var WS := "wss"
var HTTP := "https"
const ZH := preload("res://skripty/zhoda.gd")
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
var zena_druheho := false
var druhy_pri := ""         # prístroj, ktorý kamarát práve zapája (id alebo prázdne)
var vzhlad_druheho := {}
var aplikujem := false
var stav_druheho := {}      # posledný stav od kamaráta (jeho inventár)
var nechaj := {}            # čo dostane kamarát späť po opätovnom pripojení
var _cakajuce := {}         # veci kamaráta, ktorému vypadlo spojenie – 15 s čakajú, kým sa vráti
var _posledny := ""
var _zname := {}            # rozložený stav, o ktorom kamarát už vie (pozri zhoda.gd)
var _cislo := 0             # číslo mojej poslednej správy o stave
var _prijate := 0           # číslo poslednej správy, ktorú som od kamaráta spracoval
var _poslane := {}          # kľúč → v ktorej správe som ho naposledy zmenil
var _cas_kon := 0.0
var _nezhody := 0
var _pokusy := 0            # opätovné pripájanie po výpadku spojenia
var _umyselne := false      # hráč sa odpojil sám (menu), nepripájať znova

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
	_pokusy = 0
	_umyselne = false
	kod = pevny_kod if pevny_kod != "" else _nahodny_kod()
	som_hostitel = true
	set_meta("kapitola", kapitola)
	_pripoj()
	_lobby_zapis()


func pripoj(k: String) -> void:
	_pokusy = 0
	_umyselne = false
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
	_umyselne = true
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
	var telo := {"code": kod, "name": hra.hrdina["meno"], "ch": ch, "chn": ZNACKA + JZ.t(hra.kapitoly[ch]["short"])}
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
			if _pokusy > 0:
				hra.ui.oznam(JZ.t("Spojenie je späť."), 2.5)
			_pokusy = 0
			_posli({"t": "hi", "v": "g1", "meno": hra.hrdina["meno"], "zena": hra.hrdina["zena"], "dat": hra.otlacok_dat, "vzhlad": hra.hrdina.get("vzhlad", {})})
		elif st == WebSocketPeer.STATE_CLOSED:
			var bol_v_hre := pripojene
			pripojene = false
			var zatvorenie := ws.get_close_code()
			ws = null
			if zatvorenie == 409 or (not som_hostitel and druhy == 0 and _pokusy == 0 and not bol_v_hre):
				hra.ui.oznam(JZ.t("Do hry sa nedá pripojiť – kód neexistuje alebo je hra plná."), 4.0)
			elif not _umyselne and kod != "":
				# výpadok spojenia (napr. Wi-Fi): kamarát „zamrzne“ – povedať to a skúsiť sa pripojiť znova
				druhy = 0
				if avatar and is_instance_valid(avatar):
					avatar.visible = false
				if _pokusy < 5:
					_pokusy += 1
					hra.ui.oznam(JZ.t("Spojenie s kamarátom sa prerušilo – pripájam sa znova (%d/5)…") % _pokusy, 3.0)
					get_tree().create_timer(1.5 * _pokusy).timeout.connect(func():
						if ws == null and not _umyselne and kod != "":
							_pripoj())
				else:
					hra.ui.oznam(hra.G(JZ.t("Spojenie sa nepodarilo obnoviť. Hráš ďalej {sama|sám} – kamaráta pozveš znova v menu Hra s kamarátom.")), 5.0)
					kod = ""
		zmena.emit()
	if ws == null:
		return
	# kým sa načítava iná scéna, správy počkajú v rade (patria už do nej); spojenie medzitým žije ďalej
	while ws.get_available_packet_count() > 0 and not hra._spustam:
		var d = JSON.parse_string(ws.get_packet().get_string_from_utf8())
		if d is Dictionary:
			_sprava(d)
	if som_hostitel and druhy < 2:
		_cas_lobby -= dt
		if _cas_lobby <= 0:
			_cas_lobby = 20.0
			_lobby_zapis()
	_cas_kon -= dt
	if _cas_kon <= 0:
		_cas_kon = 4.0
		_posli_kontrolu()
	# poloha každú desatinu sekundy
	_cas_p -= dt
	if _cas_p <= 0 and druhy >= 2 and hra.hrac and hra.ui.hud.visible:
		_cas_p = 0.1
		var p: Vector3 = hra.hrac.global_position
		_posli({"t": "p", "x": p.x, "z": p.z, "h": snappedf(p.y, 0.01), "y": hra.hrac.yaw, "pi": hra.hrac.pitch, "c": 1 if hra.hrac.cupi else 0, "s": hra.sel if hra.sel != null else "", "o": hra.ui.obr.zapaja()})


func _sprava(d: Dictionary) -> void:
	match d.get("t"):
		"peers":
			if not (d.get("n") is int or d.get("n") is float):
				return
			druhy = int(d["n"])
			if druhy >= 2 and som_hostitel:
				_lobby_zapis(true)
				_posli({"t": "hi", "v": "g1", "meno": hra.hrdina["meno"], "zena": hra.hrdina["zena"], "dat": hra.otlacok_dat, "vzhlad": hra.hrdina.get("vzhlad", {})})
			elif druhy < 2 and meno_druheho != "":
				druhy_pri = ""
				hra.ui.oznam((JZ.t("%s sa odpojila.") if zena_druheho else JZ.t("%s sa odpojil.")) % meno_druheho, 3.5)
				if som_hostitel and not stav_druheho.is_empty():
					var kde := Vector3.ZERO
					if avatar and is_instance_valid(avatar):
						kde = avatar.get_meta("ciel", avatar.position)
					# keď sa vráti do 15 s (výpadok Wi-Fi), dostane veci späť do batohu;
					# inak ostanú ležať na zemi, kde stál
					var cak := {"inv": stav_druheho.get("inv", {}), "metre": stav_druheho.get("metre", {}), "kde": kde}
					_cakajuce = cak
					stav_druheho = {}
					get_tree().create_timer(15.0).timeout.connect(func():
						if _cakajuce == cak and druhy < 2 and hra.miestnost:
							nechaj = hra.kamarat_odisiel(cak["inv"], cak["metre"], cak["kde"])
							_cakajuce = {})
				if avatar:
					avatar.queue_free()
					avatar = null
			zmena.emit()
		"hi":
			if not (d.get("v") is String and d["v"] == "g1"):
				return
			var mn = d.get("meno")
			meno_druheho = mn.strip_edges().left(24) if mn is String and mn.strip_edges() != "" else JZ.t("Kamarát")
			zena_druheho = d.get("zena") is bool and d["zena"]
			var vz = d.get("vzhlad", {})
			var novy_vzhlad: Dictionary = vz if vz is Dictionary else {}
			if novy_vzhlad != vzhlad_druheho and avatar and is_instance_valid(avatar):
				avatar.queue_free()   # kamarát si zmenil postavu: postaví sa nanovo pri ďalšej polohe
				avatar = null
			vzhlad_druheho = novy_vzhlad
			zmena.emit()
			if not (d.get("dat") is String and d["dat"] == hra.otlacok_dat):
				# iné údaje kapitol (staršia verzia): stav by sa nemusel zhodovať
				hra.ui.oznam(JZ.t("%s má inú verziu hry ako ty. Aktualizujte si ju obaja v hlavnom menu (zelený pruh „Je dostupná nová verzia“), inak sa vám hra môže rozchádzať.") % meno_druheho, 8.0)
			if som_hostitel:
				# hostiteľ pošle kapitolu a celý stav
				var ch: int = get_meta("kapitola", 0)
				if hra.v_kapitole and hra.miestnost:
					# hostiteľ už hrá (aj v pauze, po zapojení do série či v ďalšej kapitole):
					# kamarát sa pridá do jeho rozohranej kapitoly, nič sa nezačína odznova
					ch = hra.kap_i
					set_meta("kapitola", ch)
				else:
					await hra.spusti(ch, false)
					nechaj = {}
				if not _cakajuce.is_empty():
					nechaj = {"_batoh": {"inv": _cakajuce["inv"], "metre": _cakajuce["metre"]}}
					_cakajuce = {}
				posli_start(ch, nechaj)
				nechaj = {}
				hra.ui.oznam(JZ.t("%s je v hre s tebou.") % meno_druheho, 3.5)
		"start":
			var ch_s := int(d.get("ch", -1)) if (d.get("ch") is int or d.get("ch") is float) else -1
			if ch_s < 0 or ch_s >= hra.kapitoly.size():
				return   # kapitola, ktorú táto verzia hry nepozná
			aplikujem = true
			await hra.spusti(ch_s, false, d.get("stav"))
			aplikujem = false
			_zname = ZH.plocho(hra.stav_slovnik())
			_prijate = _cele(d.get("c"), 0)
			_poslane = {}
			_nezhody = 0
			var nech = d.get("nechaj", {})
			hra.vrat_veci(nech if nech is Dictionary else {})
			hra.ui.oznam(JZ.t("Hráte spolu – %s a ty. Postup sa započíta obom.") % meno_druheho, 4.0)
		"stav":
			hra.ocisti_stav(d.get("s"))
			if not hra.platny_stav(d.get("s")):
				return   # stav z nezlučiteľnej verzie hry
			if hra.miestnost and int(d["s"].get("i", hra.kap_i)) != hra.kap_i:
				# stav z inej kapitoly sa nesmie zlúčiť do tejto miestnosti
				if not som_hostitel:
					aplikujem = true
					await hra.spusti(int(d["s"]["i"]), false, d["s"])
					aplikujem = false
				return
			if hra.miestnost:
				if som_hostitel:
					stav_druheho = {"inv": d["s"].get("inv", {}), "metre": d["s"].get("metre", {})}
				_stav_od_kamarata(d)
		"kon":
			_kontrola(d)
		"cely":
			# hosť má niečo inak ako hostiteľ: veci, ktoré len pribúdajú (nájdené, namontované, káble), sa spoja
			# a späť ide celý stav
			if som_hostitel and hra.miestnost and _cele(d.get("i"), -1) == hra.kap_i:
				if d.get("zm") is Array:
					aplikujem = true
					hra.zluc_zmeny(d["zm"].filter(func(z): return z is Array and z.size() == 2 and z[0] is String and z[1] != null and (str(z[0]).split(ZH.O)[0] in ZH.MNOZINY or str(z[0]).begins_with("zem" + ZH.O))))
					aplikujem = false
				_posli({"t": "stav", "s": hra.stav_slovnik(), "cely": true, "c": _cislo, "p": _prijate})
				_zname = ZH.plocho(hra.stav_slovnik())
		"p":
			_poloha(d)
		"u":
			# kamarát niečo robí rukami (zdvíha, montuje, stláča vypínač…)
			if avatar and is_instance_valid(avatar) and d.get("k") is String:
				preload("res://skripty/postava.gd").ukon(avatar, d["k"])
		"bye":
			druhy = 1
			zmena.emit()


## „Zuzka zapája: Krabica“ – pre stavový riadok aj obrazovku zapájania; prázdne, keď kamarát nič nezapája.
func co_robi(kde := "") -> String:
	if not zapnute() or druhy < 2 or druhy_pri == "" or hra.miestnost == null:
		return ""
	if kde != "" and kde == druhy_pri:
		return JZ.t("%s tu pracuje spolu s tebou.") % meno_druheho
	return JZ.t("%s zapája: %s") % [meno_druheho, hra.nazov(druhy_pri)]


## Celé číslo zo správy; poškodená správa nesmie hru zhodiť.
static func _cele(x, inak: int) -> int:
	return int(x) if (x is int or x is float) and is_finite(float(x)) and absf(float(x)) < 1e9 else inak


## Hostiteľ spúšťa kapitolu aj kamarátovi: kapitola a celý jej stav.
func posli_start(ch: int, nech: Dictionary) -> void:
	var st: Dictionary = hra.stav_slovnik()
	_zname = ZH.plocho(st)
	_poslane = {}
	_nezhody = 0
	_posli({"t": "start", "ch": ch, "stav": st, "nechaj": nech, "c": _cislo})


func _stav_od_kamarata(d: Dictionary) -> void:
	_prijate = maxi(_prijate, _cele(d.get("c"), 0))
	aplikujem = true
	if d.get("zm") is Array and not d.has("cely"):
		var zm: Array = d["zm"]
		if som_hostitel:
			# tú istú vec sme zmenili naraz a kamarát o mojej zmene ešte nevedel: platí moja
			var vie := _cele(d.get("p"), 0)
			zm = zm.filter(func(z): return z is Array and z.size() == 2 and z[0] is String and int(_poslane.get(z[0], 0)) <= vie)
		if hra.zluc_zmeny(zm):
			ZH.pouzi_plocho(_zname, zm)
			for kl in hra.uprac_po_zluceni():
				_zname.erase(kl)
	else:
		# staršia verzia hry alebo zosúladenie: celý stav; moje ešte neodoslané zmeny doň patria tiež
		var moje: Array = ZH.rozdiel(_zname, ZH.plocho(hra.stav_slovnik()))
		hra.zluc_stav(d["s"])
		_zname = ZH.plocho(hra.stav_slovnik())
		_posledny = _otlacok(hra.stav_slovnik())
		if not moje.is_empty() and hra.zluc_zmeny(moje):
			hra.uloz()
	aplikujem = false


## Hostiteľ občas pošle otlačok stavu. Keď hosť nič nerobí a má iný, vypýta si celý stav – poistka, keby sa niečo rozišlo.
func _posli_kontrolu() -> void:
	if not som_hostitel or druhy < 2 or hra.miestnost == null or not hra.v_kapitole:
		return
	var pl := ZH.plocho(hra.stav_slovnik())
	if ZH.rozdiel(_zname, pl).is_empty():
		_posli({"t": "kon", "i": hra.kap_i, "h": ZH.otlacok(pl), "c": _cislo, "p": _prijate})


func _kontrola(d: Dictionary) -> void:
	if som_hostitel or hra.miestnost == null or _cele(d.get("i"), -1) != hra.kap_i or _cele(d.get("c"), -1) != _prijate or _cele(d.get("p"), -1) != _cislo:
		return
	var pl := ZH.plocho(hra.stav_slovnik())
	if str(d.get("h", "")) == ZH.otlacok(pl) or not ZH.rozdiel(_zname, pl).filter(func(z): return not str(z[0]).begins_with("bh" + ZH.O)).is_empty():
		_nezhody = 0
		return
	_nezhody += 1
	if _nezhody >= 2:
		_nezhody = 0
		_posli({"t": "cely", "i": hra.kap_i, "zm": ZH.rozdiel({}, pl)})


static func _otlacok(st: Dictionary) -> String:
	var c := st.duplicate()
	c.erase("poz")
	c.erase("sel")
	return JSON.stringify(c)


## Úkon rúk hráča – kamarát ho uvidí na postave (staršia verzia hry správu ignoruje).
func posli_ukon(druh: String) -> void:
	if druhy >= 2 and not aplikujem:
		_posli({"t": "u", "k": druh})


func posli_stav(st: Dictionary) -> void:
	if aplikujem or druhy < 2:
		return
	var o := _otlacok(st)
	if o == _posledny:
		return
	_posledny = o
	var pl := ZH.plocho(st)
	var zm := ZH.rozdiel(_zname, pl)
	_zname = pl
	_cislo += 1
	for z in zm:
		_poslane[z[0]] = _cislo
	_posli({"t": "stav", "s": st, "zm": zm, "c": _cislo, "p": _prijate})


# --- postava kamaráta ----------------------------------------------------------

func _poloha(d: Dictionary) -> void:
	if hra.miestnost == null:
		return
	# poškodená správa (iná verzia hry): bez platnej polohy ju vynecháme
	var cis := func(x, inak: float) -> float:
		return float(x) if (x is int or x is float) and is_finite(float(x)) else inak
	var px: float = cis.call(d.get("x"), NAN)
	var pz: float = cis.call(d.get("z"), NAN)
	if is_nan(px) or is_nan(pz):
		return
	if avatar == null or not is_instance_valid(avatar):
		avatar = _postava()
		hra.miestnost.add_child(avatar)
		avatar.position = Vector3(px, 0, pz)
	avatar.visible = true
	# pri ktorom prístroji má kamarát práve otvorené zapájanie (staršia verzia to neposiela)
	var pri: String = d["o"] if d.get("o") is String and hra.el and (d["o"] == "" or d["o"] == "panel" or hra.namontovane.has(d["o"])) else ""
	if pri != druhy_pri:
		druhy_pri = pri
	# výška nad zemou (skok); staršia verzia kamaráta ju neposiela
	avatar.set_meta("ciel", Vector3(px, clampf(cis.call(d.get("h"), 0.0), -1.0, 3.0), pz))
	avatar.set_meta("yaw", cis.call(d.get("y"), float(avatar.get_meta("yaw", 0.0))))
	avatar.set_meta("sklon", clampf(cis.call(d.get("pi"), 0.0), -1.5, 1.5))
	avatar.set_meta("cup", clampf(cis.call(d.get("c"), 0.0), 0.0, 1.0))   # staršia verzia kamaráta „c“ neposiela
	var s: String = d.get("s") if d.get("s") is String and hra.IT.has(d.get("s")) else ""
	if avatar.get_meta("drzi", "") != s:
		_daj_do_ruky(avatar, s, hra.IT)


## Vec, ktorú kamarát práve drží (realistická postava ju drží naozaj v ruke).
func _daj_do_ruky(g: Node3D, t: String, it: Dictionary) -> void:
	g.set_meta("drzi", t)
	if preload("res://skripty/mh_postava.gd").drz_vec(g, t, it):
		return
	var ruka: Node3D = g.find_child("Ruka", true, false)
	for c in ruka.get_children():
		c.queue_free()
	if t != "":
		var o := preload("res://skripty/predmety.gd").vytvor(t, it)
		o.scale = Vector3.ONE * 0.8
		if t in preload("res://skripty/mh_postava.gd").OBOMA:
			preload("res://skripty/ruky.gd").velkost_v_ruke(t, o, false)
		ruka.add_child(o)


func _postava() -> Node3D:
	var PST := preload("res://skripty/postava.gd")
	var g: Node3D = PST.postav_hraca(PST.vzhlad({"zena": zena_druheho, "vzhlad": vzhlad_druheho}))
	g.name = "Kamarat"
	# čelovka svieti tam, kam sa kamarát pozerá (hýbe sa s hlavou)
	var celovka := SpotLight3D.new()
	preload("res://skripty/hrac.gd").nastav_celovku(celovka, 0.45)
	celovka.shadow_enabled = false   # tiene kamarátovej čelovky by stáli veľa výkonu
	celovka.spot_range = 10.0
	var kde: Node3D = g.find_child("CelovkaMH", true, false)
	if kde:
		kde.add_child(celovka)
	else:
		celovka.position = Vector3(0, 0.19, -0.17)
		g.find_child("Hlava", true, false).add_child(celovka)
	var l := Label3D.new()
	l.text = meno_druheho
	l.font_size = 48
	l.pixel_size = 0.004
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 2.02
	l.outline_size = 8
	l.modulate = Color(1, 0.85, 0.2)
	g.add_child(l)
	g.set_meta("menovka", l)   # pri čupnutí ide menovka nižšie
	return g


func _physics_process(dt: float) -> void:
	if avatar and is_instance_valid(avatar) and avatar.has_meta("ciel"):
		var pred: Vector3 = avatar.position
		avatar.position = avatar.position.lerp(avatar.get_meta("ciel"), min(1.0, dt * 10))
		avatar.rotation.y = lerp_angle(avatar.rotation.y, avatar.get_meta("yaw"), min(1.0, dt * 10))
		# chôdza podľa toho, ako rýchlo sa postava naozaj posúva
		var rychlost: float = Vector2(avatar.position.x - pred.x, avatar.position.z - pred.z).length() / max(dt, 0.001)
		preload("res://skripty/postava.gd").animuj(avatar, dt, rychlost, str(avatar.get_meta("drzi", "")) != "", float(avatar.get_meta("sklon", 0.0)), float(avatar.get_meta("cup", 0.0)))
