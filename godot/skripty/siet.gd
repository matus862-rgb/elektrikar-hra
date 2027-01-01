extends Node
const JZ := preload("res://skripty/jazyk.gd")
## Hra s kamarátom cez internet (2 hráči v jednej kapitole).
## Používa ten istý server ako pôvodná hra: miestnosť /r/KÓD preposiela správy, /lobby zoznam hier.
## Stav kapitoly sa po každej zmene pošle druhému hráčovi a ten si ho zlúči so svojím.

var SERVER := "elektrikar-mp.matus862.workers.dev"
var WS := "wss"
var HTTP := "https"
const ZH := preload("res://skripty/zhoda.gd")
const ULOZ := preload("res://skripty/ulozene.gd")
const SUBOR_OZNACENIA := "user://kamarat.txt"
const CAKANIE := 30.0        # toľko sekúnd čakajú veci kamaráta, ktorému vypadlo spojenie (dlhšie, než sa hra sama pripája)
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
var _vypadok_c := 0
var _izba_startu = null      # izba, ktorú postavil posledný začiatok od hostiteľa
var aplikujem := false
var stav_druheho := {}      # posledný stav od kamaráta (jeho inventár)
var nechaj := {}            # čo dostane kamarát späť po opätovnom pripojení
var _jeho_na_zemi: Dictionary = {}   # čo po ňom ostalo ležať (id → vec); keď sa hostiteľ vráti, má to stále pri sebe
var _jeho_batoh := {}       # hostiteľ: čo mal kamarát v batohu, kým jeho veci nepadli na zem
var _beh_pred := 0          # hostiteľ: číslo izby, v ktorej kamarát hrá ďalej, aj keď mu dlho vypadol internet
var _cakajuce := {}         # veci kamaráta, ktorému vypadlo spojenie – chvíľu čakajú, kým sa vráti
var _posledny := ""
var _zname := {}            # rozložený stav, o ktorom kamarát už vie (pozri zhoda.gd)
var _cislo := 0             # číslo mojej poslednej správy o stave
var _prijate := 0           # číslo poslednej správy, ktorú som od kamaráta spracoval
var _poslane := {}          # kľúč → v ktorej správe som ho naposledy zmenil
var _prve := {}             # kľúč → v ktorej správe som ho poslal po prvý raz (od začiatku izby)
var _cas_kon := 0.0
var _nezhody := 0
## Po výpadku Wi-Fi server ešte chvíľu nevie, že hráč zmizol, a návrat odmieta (izba je preňho plná). Skúša sa preto asi tri minúty.
const POKUSOV := 40
var _oznacenie := ""        # náhodné označenie tohto hráča v tejto hre
var _pokusy := 0            # opätovné pripájanie po výpadku spojenia
var nocna := false          # hostiteľ založil nočnú poruchu (inak kapitolu)
var druhy_porucha := false  # kamarátova hra vie nočné poruchy vo dvojici (staršie verzie nie)
var skuska := false         # snímky a testy bez skutočného spojenia
var _beh := 0               # poradie spustenej izby: oneskorené správy z predošlej sa zahodia
var _zacate := false        # hosť už dostal od hostiteľa izbu
var _cakam_start := false   # po výpadku: kým nepríde stav od hostiteľa, nič neposielaj
var _vratil_sa := false     # hostiteľovi sa obnovilo spojenie: pošle kamarátovi, čo medzitým zmeškal
var _sam_ulozene := false
var _spolu_naposledy := 0   # kedy tu bol kamarát naposledy
var _bol_spojeny := false   # server už aspoň raz odpovedal
var _umyselne := false      # hráč sa odpojil sám (menu), nepripájať znova

signal zmena  # pre obrazovku čakárne


func zapnute() -> bool:
	return skuska or ws != null and pripojene


## Vypadlo spojenie a hra sa práve pripája späť. Stále je to spoločná hra: nesmie sa uložiť cez vlastnú rozrobenú kapitolu.
func obnovuje_sa() -> bool:
	return _pokusy > 0 and kod != "" and not pripojene


## Spoločná hra, aj keď sa po výpadku práve pripája späť: čo hráč zatiaľ urobí, sa potom bude zlaďovať s kamarátom.
func spolu() -> bool:
	return zapnute() or obnovuje_sa()


## Kamarát tu nie je už tak dlho, že jeho veci ležia na zemi: hrá sa ako v hre pre jedného, len sa ešte môže vrátiť.
func sam_dlho() -> bool:
	return druhy < 2 and _cakajuce.is_empty() and stav_druheho.is_empty() and Time.get_ticks_msec() - _spolu_naposledy > int(CAKANIE * 1000.0) + 2000


func _nahodny_kod() -> String:
	var z := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var s := ""
	for i in 5:
		s += z[randi() % z.length()]
	return s


func zaloz(kapitola: int, pevny_kod := "", porucha := false) -> void:
	_spolu_naposledy = Time.get_ticks_msec()
	_bol_spojeny = false
	nocna = porucha
	_pokusy = 0
	_umyselne = false
	kod = pevny_kod if pevny_kod != "" else _nahodny_kod()
	som_hostitel = true
	set_meta("kapitola", kapitola)
	_pripoj()
	_lobby_zapis()


## Hostiteľovi sa stavia iný dom (aj počas výpadku, keď ho spustil ako v hre pre jedného): čo mal kamarát v batohu v tom
## predošlom, sem nepatrí. Kamarát, ktorému práve vypadol internet, by to inak dostal späť.
func nova_izba() -> void:
	if not som_hostitel:
		_beh = 0      # izba, v ktorej by sa po výpadku dalo pokračovať, už nestojí (začal ju odznova alebo odišiel inam)
		return
	_beh += 1
	stav_druheho = {}
	_cakajuce = {}
	nechaj = {}
	_jeho_na_zemi = {}
	_jeho_batoh = {}


## Hostiteľ prešiel na inú kapitolu či poruchu; kým čaká na kamaráta, zmení sa aj v zozname hier.
func nastav_hru(kapitola: int, porucha: bool) -> void:
	nova_izba()
	set_meta("kapitola", kapitola)
	nocna = porucha
	if zapnute() and som_hostitel and druhy < 2:
		_lobby_zapis()


func pripoj(k: String) -> void:
	_spolu_naposledy = Time.get_ticks_msec()
	_bol_spojeny = false
	_pokusy = 0
	_umyselne = false
	kod = k.strip_edges().to_upper()
	som_hostitel = false
	_beh = 0
	_zacate = false
	_oznacenie_hosta()
	_pripoj()


## Keď hosťovi zhasol celý počítač, server ešte chvíľu drží jeho staré spojenie a izba by bola preňho plná. Do tej istej
## hry sa preto vracia s tým istým označením aj po reštarte.
func _oznacenie_hosta() -> void:
	var q := FileAccess.get_file_as_string(SUBOR_OZNACENIA).split(" ") if FileAccess.file_exists(SUBOR_OZNACENIA) else PackedStringArray()
	if q.size() == 2 and q[0] == kod and q[1].length() in range(8, 25) and q[1].is_valid_identifier():
		_oznacenie = q[1]
		return
	_oznacenie = "h" + _nahodny_kod() + _nahodny_kod()      # (h: označenie sa nesmie začínať číslicou, podľa toho sa overuje)
	ULOZ.zapis_text(kod + " " + _oznacenie, SUBOR_OZNACENIA)


func _pripoj() -> void:
	if _oznacenie == "":
		_oznacenie = "h" + _nahodny_kod() + _nahodny_kod()
	ws = WebSocketPeer.new()
	_stav_ws = -1      # keď pokus zlyhá hneď, stav „zatvorené“ sa nesmie pomýliť s tým z predošlého spojenia – ďalší pokus by už neprišiel
	# kým sa jednému načítava scéna alebo má pomalý internet, správy čakajú v rade – predvolených 64 kB by celé stavy zahadzovalo
	ws.inbound_buffer_size = 1 << 20
	ws.outbound_buffer_size = 1 << 20
	# aj keď sa práve nič neposiela (hostiteľ čaká na kamaráta), spojenie žije – a keď internet zmizne, hra to do pol minúty zistí
	ws.heartbeat_interval = 15.0
	# označenie hráča: po výpadku Wi-Fi ho server spozná a pustí hneď späť (starší server si ho nevšíma)
	ws.connect_to_url("%s://%s/r/%s?h=%s" % [WS, SERVER, kod, _oznacenie])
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
	if druhy >= 2 or not _cakajuce.is_empty() or not stav_druheho.is_empty():
		hra.dom_neukladat = true      # odchádzam od rozrobeného domu a časť vecí má kamarát: uložený by sa už nedal dokončiť
	stav_druheho = {}
	_cakajuce = {}
	_jeho_na_zemi = {}
	_jeho_batoh = {}
	nechaj = {}
	ws = null
	pripojene = false
	druhy = 0
	kod = ""
	if avatar:
		avatar.queue_free()
		avatar = null
	zmena.emit()


## Pripojenie kódom zlyhalo. Či je na vine kód alebo internet, prezradí až zoznam hier: ten bez internetu neodpovie.
func _preco_nie() -> void:
	var r := HTTPRequest.new()
	add_child(r)
	r.timeout = 8.0
	var povedz := func(server_zije: bool):
		hra.ui.oznam_vsade(JZ.t("Do hry sa nedá pripojiť – kód neexistuje alebo je hra plná.") if server_zije else JZ.t("Server pre hru s kamarátom neodpovedá. Skontroluj internet a skús to znova."), 5.0)
		r.queue_free()
	r.request_completed.connect(func(res, _kod_http, _h, _telo): povedz.call(res == HTTPRequest.RESULT_SUCCESS))
	if r.request("%s://%s/lobby" % [HTTP, SERVER]) != OK:
		povedz.call(false)


## Spojenie sa už neobnoví: hrá sa ďalej ako v hre pre jedného a čo mal kamarát pri sebe, ostane ležať na zemi.
func _ostal_sam() -> void:
	kod = ""
	druhy = 0
	_ukaz_avatar(false)
	if _cakajuce.is_empty() and not stav_druheho.is_empty():
		_cakajuce = {"inv": stav_druheho.get("inv", {}), "metre": stav_druheho.get("metre", {}), "kde": _kde_stal()}
	stav_druheho = {}
	if not _cakajuce.is_empty() and _v_izbe():
		if not _cakajuce.has("kde"):
			_cakajuce["kde"] = _kde_stal()
		_veci_ostanu(_cakajuce)
	if _v_izbe():
		hra.uloz()


func _posli(o: Dictionary) -> void:
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(o))


func _predstav_sa() -> void:
	_posli({"t": "hi", "v": "g1", "meno": hra.hrdina["meno"], "zena": hra.hrdina["zena"], "dat": hra.otlacok_dat, "vzhlad": hra.hrdina.get("vzhlad", {}), "por": 1, "zac": _zacate})


## Hosť bol v miestnosti skôr než hostiteľ (tomu práve vypadlo spojenie): jeho pozdrav nemal kto počuť a obaja by
## čakali donekonečna. Kým nepríde izba, občas sa predstaví znova. Staršia hra by pri druhom pozdrave izbu stavala
## dvakrát, tej preto necháme viac času.
func _pripomen_sa(kolky := 1) -> void:
	var k := kod
	get_tree().create_timer(3.0 if druhy_porucha else 12.0, true, false, true).timeout.connect(func():
		if _zacate and (not _cakam_start or kolky > 4) or som_hostitel or kod != k or druhy < 2 or not zapnute():
			return
		_predstav_sa()
		_pripomen_sa(kolky + 1))


## Zoznam otvorených hier – zavolá f(pole hier); či server vôbec odpovedal, povie zoznam_dosiel.
var zoznam_dosiel := false


func zoznam(f: Callable) -> void:
	var r := HTTPRequest.new()
	add_child(r)
	r.timeout = 12.0
	r.request_completed.connect(func(_res, kod_http, _h, telo):
		var hry: Array = []
		zoznam_dosiel = kod_http == 200
		if kod_http == 200:
			var d = JSON.parse_string(telo.get_string_from_utf8())
			if d is Dictionary and d.get("rooms") is Array:
				for x in d["rooms"]:
					if x is Dictionary and str(x.get("chn", "")).begins_with(ZNACKA) and str(x.get("code", "")) != "":
						# zakladateľ ju mohol zapísať v inom jazyku: názov domu podľa čísla kapitoly
						var chn := str(x["chn"]).left(80)
						var ch = x.get("ch")
						if (ch is float or ch is int) and int(ch) >= 0 and int(ch) < hra.kapitoly.size():
							chn = ZNACKA + (JZ.t("Nočná porucha") + " · " if " · " in chn.trim_prefix(ZNACKA) else "") + JZ.t(hra.kapitoly[int(ch)]["short"])
						hry.append({"code": str(x["code"]), "name": str(x.get("name", "")).left(24), "chn": chn})
		f.call(hry)
		r.queue_free())
	if r.request("%s://%s/lobby" % [HTTP, SERVER]) != OK:
		r.queue_free()
		zoznam_dosiel = false
		f.call([])


func _lobby_zapis(zavri := false) -> void:
	var r := HTTPRequest.new()
	add_child(r)
	r.timeout = 12.0
	r.request_completed.connect(func(_a, _b, _c, _d): r.queue_free())
	var ch: int = get_meta("kapitola", 0)
	var telo := {"code": kod, "name": hra.hrdina["meno"], "ch": ch, "chn": ZNACKA + (JZ.t("Nočná porucha") + " · " if nocna else "") + JZ.t(hra.kapitoly[ch]["short"])}
	if zavri:
		telo = {"code": kod, "close": true}
	if r.request("%s://%s/lobby" % [HTTP, SERVER], ["content-type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(telo)) != OK:
		r.queue_free()


func _process(dt: float) -> void:
	_posun_postavu(dt)
	if druhy >= 2:
		_spolu_naposledy = Time.get_ticks_msec()
		_sam_ulozene = false
	elif not _sam_ulozene and zapnute() and sam_dlho() and _v_izbe():
		_sam_ulozene = true
		hra.uloz()      # odteraz je to moja práca a nesmie sa stratiť, ani keď hru hneď vypnem
	if ws == null:
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st != _stav_ws:
		_stav_ws = st
		if st == WebSocketPeer.STATE_OPEN:
			pripojene = true
			_bol_spojeny = true
			if _pokusy > 0:
				hra.ui.oznam_vsade(JZ.t("Spojenie je späť."), 2.5)
				_cakam_start = not som_hostitel
				_vratil_sa = som_hostitel
			_pokusy = 0
			_predstav_sa()
		elif st == WebSocketPeer.STATE_CLOSED:
			var bol_v_hre := pripojene
			pripojene = false
			var zatvorenie := ws.get_close_code()
			ws = null
			if zatvorenie == 4000:
				# hráč sa medzitým pripojil do tej istej hry z druhého okna: to platí, inak by sa okná navzájom odpájali dookola
				hra.ui.oznam_vsade(hra.G(JZ.t("Spojenie sa nepodarilo obnoviť. Hráš ďalej {sama|sám} – kamaráta pozveš znova v menu Hra s kamarátom.")), 5.0)
				_ostal_sam()
			elif zatvorenie == 409 or (not som_hostitel and druhy == 0 and _pokusy == 0 and not bol_v_hre):
				_preco_nie()
				_ostal_sam()
			elif not _umyselne and kod != "":
				# výpadok spojenia (napr. Wi-Fi): kamarát „zamrzne“ – povedať to a skúsiť sa pripojiť znova
				druhy = 0
				_ukaz_avatar(false)
				if _pokusy < POKUSOV:
					_pokusy += 1
					if not _bol_spojeny:
						if _pokusy == 1:
							hra.ui.oznam_vsade(JZ.t("Server pre hru s kamarátom neodpovedá. Skontroluj internet a skús to znova."), 5.0)      # (hru založil bez internetu)
					elif _pokusy <= 2 or _pokusy % 5 == 0:
						hra.ui.oznam_vsade(JZ.t("Spojenie s kamarátom sa prerušilo – pripájam sa znova. Hraj zatiaľ ďalej."), 4.0)
					get_tree().create_timer(minf(1.5 * _pokusy, 5.0), true, false, true).timeout.connect(func():
						if ws == null and not _umyselne and kod != "":
							_pripoj())
				else:
					hra.ui.oznam_vsade(hra.G(JZ.t("Spojenie sa nepodarilo obnoviť. Hráš ďalej {sama|sám} – kamaráta pozveš znova v menu Hra s kamarátom.")), 5.0)
					_ostal_sam()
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
		_posli({"t": "p", "x": p.x, "z": p.z, "h": snappedf(p.y, 0.01), "y": hra.hrac.yaw, "pi": hra.hrac.pitch, "c": 1 if hra.hrac.cupi else 0, "s": hra.sel if hra.sel != null else "", "o": hra.ui.obr.zapaja(), "k": hra.kap_i if _v_izbe() else -1})


func _kde_stal() -> Vector3:
	return avatar.get_meta("ciel", avatar.position) if avatar and is_instance_valid(avatar) else Vector3.ZERO


## Kamarát sa už nevrátil: čo mal pri sebe, ostane ležať na zemi, aby sa kapitola dala dokončiť aj bez neho. Platí to pre
## oboch – aj hosť môže ostať sám, keď odíde hostiteľ.
func _veci_ostanu(cak: Dictionary) -> void:
	var pred: Array = hra.na_zemi.keys()
	nechaj = hra.kamarat_odisiel(cak["inv"], cak["metre"], cak["kde"])
	if som_hostitel:
		_beh_pred = _beh
		_jeho_batoh = {"inv": cak["inv"], "metre": cak["metre"]}
		_beh += 1      # jeho veci už ležia tu: kým si ich nevezme späť (_vezme_si_spat), nesmie pokračovať s tými istými v batohu
	_cakajuce = {}
	_jeho_na_zemi = {}
	for id in hra.na_zemi:
		if not id in pred:
			_jeho_na_zemi[id] = hra.na_zemi[id].duplicate(true)


## Hostiteľ: kamarát bol odpojený dlhšie a jeho veci už ležia na zemi, on však celý čas hral ďalej. Vezme si ich späť a jeho
## práca sa pripojí k mojej, nič sa nezahodí. Vráti, čo z jeho vecí som už použil ja (to mu z batohu zmizne).
func _vezme_si_spat() -> Dictionary:
	var pouzite := {}
	if nechaj.is_empty() or _jeho_batoh.is_empty() or not _v_izbe():
		return pouzite
	for t in hra.vrat_kamaratovi(_jeho_na_zemi):
		pouzite[t] = int(pouzite.get(t, 0)) + 1
	stav_druheho = _jeho_batoh.duplicate(true)
	for t in pouzite:
		var ma := int(stav_druheho["inv"].get(t, 0)) - int(pouzite[t])
		if ma > 0:
			stav_druheho["inv"][t] = ma
		else:
			stav_druheho["inv"].erase(t)
			stav_druheho["metre"].erase(t)
	_beh = _beh_pred
	nechaj = {}
	_jeho_na_zemi = {}
	_jeho_batoh = {}
	return pouzite


## Stojím v izbe kapitoly? (V dedine a v menu je hra.miestnost iná scéna alebo ostala po predošlej hre.)
func _v_izbe() -> bool:
	return hra.miestnost != null and hra.v_kapitole and not hra.v_dedine


func _sprava(d: Dictionary) -> void:
	match d.get("t"):
		"peers":
			if not (d.get("n") is int or d.get("n") is float):
				return
			druhy = int(d["n"])
			if druhy >= 2 and som_hostitel:
				_lobby_zapis(true)
				_predstav_sa()
				if _vratil_sa and druhy_porucha and hra.v_kapitole and hra.miestnost:
					# kamarát hral ďalej, izbu má; staršia verzia by ju postavila nanovo. Aj keď mi vypadlo na dlhšie a jeho veci
					# už ležia na zemi: pozdravil ma, kým som tu nebol, a znova sa neozve.
					var pz := _vezme_si_spat()
					if nechaj.is_empty():
						posli_start(hra.kap_i, {}, true, pz)
				_vratil_sa = false
			elif druhy < 2 and meno_druheho != "":
				druhy_pri = ""
				hra.ui.oznam_vsade((JZ.t("%s sa odpojila.") if zena_druheho else JZ.t("%s sa odpojil.")) % meno_druheho, 3.5)
				if not stav_druheho.is_empty():
					var kde := _kde_stal()
					# keď sa vráti včas (výpadok Wi-Fi), dostane veci späť do batohu;
					# inak ostanú ležať na zemi, kde stál
					var cak := {"inv": stav_druheho.get("inv", {}), "metre": stav_druheho.get("metre", {}), "kde": kde}
					_cakajuce = cak
					stav_druheho = {}
					_vypadok_c += 1
					var ja := _vypadok_c      # (skorší výpadok s tým istým batohom nesmie skrátiť čakanie pri tomto)
					get_tree().create_timer(CAKANIE, true, false, true).timeout.connect(func():
						if ja == _vypadok_c and _cakajuce == cak and druhy < 2 and _v_izbe():
							_veci_ostanu(cak))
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
			druhy_porucha = d.has("por")
			var vz = d.get("vzhlad", {})
			var novy_vzhlad: Dictionary = vz if vz is Dictionary else {}
			if novy_vzhlad != vzhlad_druheho and avatar and is_instance_valid(avatar):
				avatar.queue_free()   # kamarát si zmenil postavu: postaví sa nanovo pri ďalšej polohe
				avatar = null
			vzhlad_druheho = novy_vzhlad
			zmena.emit()
			if not (d.get("dat") is String and d["dat"] == hra.otlacok_dat):
				# iné údaje kapitol (staršia verzia): stav by sa nemusel zhodovať
				hra.ui.oznam_vsade(JZ.t("%s má inú verziu hry ako ty. Aktualizujte si ju obaja v hlavnom menu (zelený pruh „Je dostupná nová verzia“), inak sa vám hra môže rozchádzať.") % meno_druheho, 8.0)
			if not som_hostitel and (not _zacate or _cakam_start):
				_pripomen_sa()
			if som_hostitel:
				# hostiteľ pošle kapitolu a celý stav
				var ch: int = get_meta("kapitola", 0)
				var hra_sa: bool = hra.v_kapitole and hra.miestnost != null
				if not hra_sa:
					# čo mal kamarát v dome, z ktorého som už odišiel, do ďalšieho nepatrí
					_cakajuce = {}
					stav_druheho = {}
				if not hra_sa and d.get("zac") is bool and d["zac"]:
					# kamarátovi len vypadol internet, kým som v dedine alebo v menu: nič sa nezačína, ďalší dom vyberiem ja
					hra.ui.oznam_vsade(JZ.t("%s je v hre s tebou.") % meno_druheho, 3.5)
					_posli({"t": "netreba"})
					return
				if not druhy_porucha and (not hra.porucha.is_empty() if hra_sa else nocna):
					hra.ui.oznam_vsade(JZ.t("%s má staršiu verziu hry, v ktorej sa nočné poruchy nedajú hrať spolu. Najprv ju treba aktualizovať v hlavnom menu.") % meno_druheho, 8.0)
					return
				if hra.v_kapitole and hra.miestnost:
					# hostiteľ už hrá (aj v pauze, po zapojení do série či v ďalšej kapitole):
					# kamarát sa pridá do jeho rozohranej kapitoly, nič sa nezačína odznova
					ch = hra.kap_i
					set_meta("kapitola", ch)
				elif nocna:
					nechaj = {}
					hra.ui.oznam_vsade(JZ.t("%s je v hre s tebou.") % meno_druheho, 3.5)
					await hra.spusti_poruchu_dvojica()
					return
				else:
					await hra.spusti(ch, false)
					nechaj = {}
					if hra.miestnost == null or not hra.v_kapitole:
						return
				var nanovo: bool = d.get("zac") is bool and not d["zac"]
				var pouzite := {}
				if hra_sa and d.get("zac") is bool and d["zac"]:
					pouzite = _vezme_si_spat()
				if hra_sa and nanovo and _cakajuce.is_empty() and not stav_druheho.is_empty():
					# do hry vstúpil odznova (z menu, po reštarte počítača) skôr, ako server zistil, že mu vypadol internet:
					# batoh má prázdny, hoci tu je ešte zapísané, čo v ňom mal
					_cakajuce = {"inv": stav_druheho.get("inv", {}), "metre": stav_druheho.get("metre", {})}
				# krátky výpadok: jeho veci ešte neostali na zemi, takže môže pokračovať vo svojej izbe
				# (kto vstúpil odznova, nemá v čom pokračovať: izba sa mu postaví a veci dostane do batohu)
				var pokracuje: bool = hra_sa and nechaj.is_empty() and not nanovo
				if not _cakajuce.is_empty():
					nechaj = {"_batoh": {"inv": _cakajuce["inv"], "metre": _cakajuce["metre"]}}
					# kým sa sám neozve, stále platí, že má toto: internet mu môže hneď vypadnúť znova
					stav_druheho = {"inv": _cakajuce["inv"], "metre": _cakajuce["metre"]}
					_cakajuce = {}
				posli_start(ch, nechaj, pokracuje, pouzite)
				nechaj = {}
				_jeho_na_zemi = {}
				_jeho_batoh = {}
				hra.ui.oznam_vsade(JZ.t("%s je v hre s tebou.") % meno_druheho, 3.5)
		"start":
			var ch_s := int(d.get("ch", -1)) if (d.get("ch") is int or d.get("ch") is float) else -1
			if ch_s < 0 or ch_s >= hra.kapitoly.size():
				hra.ui.oznam_vsade(JZ.t("%s má inú verziu hry ako ty. Aktualizujte si ju obaja v hlavnom menu (zelený pruh „Je dostupná nová verzia“), inak sa vám hra môže rozchádzať.") % meno_druheho, 8.0)
				return   # kapitola, ktorú táto verzia hry nepozná
			_cakam_start = false
			_zacate = true
			_cakajuce = {}
			var pz := {}
			if not _jeho_na_zemi.is_empty() and _v_izbe():
				for t in hra.vrat_kamaratovi(_jeho_na_zemi):      # hostiteľ je späť a svoje veci má pri sebe
					pz[t] = int(pz.get(t, 0)) + 1
			_jeho_na_zemi = {}
			if hra.platny_stav(d.get("stav")):
				stav_druheho = {"inv": d["stav"].get("inv", {}), "metre": d["stav"].get("metre", {})}
			if _pokracuj_po_vypadku(d, ch_s):
				if not pz.is_empty():
					_posli({"t": "pouzite", "v": pz, "b": _beh})      # čo som z jeho vecí už namontoval, nech nemá aj v batohu
				return
			# všetko, čo patrí k stavu hry, sa dorovná hneď, ako izba stojí. Kým sa potom ukazuje názov kapitoly, chodia už ďalšie
			# správy a hostiteľ mohol poslať aj nový začiatok – ten tento starý nesmie prepísať.
			_izba_startu = null
			_po_postaveni(func():
				if hra.miestnost == null or not hra.v_kapitole or hra.kap_i != ch_s:
					return
				_izba_startu = hra.miestnost
				_zname = ZH.plocho(hra.stav_slovnik())
				_prijate = _cele(d.get("c"), 0)
				_cislo = maxi(_cislo, _cele(d.get("p"), 0))      # po reštarte hry sa čísluje od začiatku a hostiteľ by nové správy pokladal za dávno vybavené
				_beh = _cele(d.get("b"), 0)
				_poslane = {}
				_prve = {}
				_nezhody = 0
				var nech = d.get("nechaj", {})
				if (not nech is Dictionary or nech.is_empty()) and d.get("jeho") is Dictionary and not d["jeho"].is_empty():
					nech = {"_batoh": d["jeho"]}
				hra.vrat_veci(nech if nech is Dictionary else {}))
			await hra.spusti(ch_s, false, d.get("stav"))
			if hra.miestnost == null or not hra.v_kapitole or hra.miestnost != _izba_startu:
				return       # kým sa izba stavala, odišiel do menu alebo sa už začalo niečo iné
			hra.ui.oznam_vsade(JZ.t("Hráte spolu – %s a ty. Postup sa započíta obom.") % meno_druheho, 4.0)
			if not hra.porucha.is_empty():
				hra.porucha.erase("varovany")   # prvý dotyk pod napätím odpustí hra každému zvlášť
				hra._uvod_poruchy()
		"pouzite":
			if som_hostitel and _v_izbe() and d.get("v") is Dictionary and _cele(d.get("b"), -1) == _beh:
				hra.pouzil_kamarat(d["v"])
				hra.uloz()
		"netreba":
			_cakam_start = false      # hostiteľ je v dedine alebo v menu, začiatok príde až s ďalším domom
		"por":
			if not _stara(d):
				hra.porucha_od_kamarata(d)
		"stav":
			if _stara(d):
				return
			hra.ocisti_stav(d.get("s"))
			if not hra.platny_stav(d.get("s")):
				return   # stav z nezlučiteľnej verzie hry
			if not _v_izbe():
				return   # som v dedine alebo v menu, niet čo zlúčiť; do izby ma vráti až nový začiatok od hostiteľa
			if int(d["s"].get("i", hra.kap_i)) != hra.kap_i:
				# stav z inej kapitoly sa nesmie zlúčiť do tejto miestnosti
				if not som_hostitel:
					_po_postaveni(func():
						_zname = ZH.plocho(hra.stav_slovnik())
						_beh = _cele(d.get("b"), 0)      # inak by hostiteľ moje správy zahadzoval ako správy z predošlého domu
						_prijate = _cele(d.get("c"), 0)
						_poslane = {}
						_prve = {})
					hra.spusti(int(d["s"]["i"]), false, d["s"])
				return
			stav_druheho = {"inv": d["s"].get("inv", {}), "metre": d["s"].get("metre", {})}
			_stav_od_kamarata(d)
		"kon":
			_kontrola(d)
		"cely":
			# hosť má niečo inak ako hostiteľ: veci, ktoré len pribúdajú (nájdené, namontované, káble), sa spoja
			# a späť ide celý stav
			if som_hostitel and _v_izbe() and _cele(d.get("i"), -1) == hra.kap_i and not _stara(d):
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


## Hosť ešte poslal niečo z izby, ktorú hostiteľ medzitým vymenil (ďalšia kapitola, začatie odznova): do novej to nepatrí.
func _stara(d: Dictionary) -> bool:
	if not som_hostitel or not d.has("b") or _cele(d["b"], 0) == _beh:
		return false
	if _jeho_batoh.is_empty() or _cele(d["b"], 0) != _beh_pred:      # (v tej predošlej môže ešte pokračovať: čo poslal odtiaľ, nech pošle znova)
		_prijate = maxi(_prijate, _cele(d.get("c"), 0))
	return true


## Nočná porucha vo dvojici: správy, ktoré nepatria do stavu zapojenia (prezradené miesto, vypadnutý istič, čas).
func posli_poruchu(o: Dictionary) -> void:
	if druhy >= 2:
		_posli(o.merged({"t": "por", "b": _beh}))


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
func posli_start(ch: int, nech: Dictionary, pokracuje := false, pouzite := {}) -> void:
	var st: Dictionary = hra.stav_slovnik()
	_zname = ZH.plocho(st)
	_poslane = {}
	_prve = {}
	_nezhody = 0
	if not pokracuje or _beh <= 0:
		_beh += 1      # aj prvý vstup kamaráta do domu, kde hostiteľ už hrá: bez čísla by po výpadku nemohol pokračovať so svojimi vecami
	if pokracuje and stav_druheho.is_empty() and not _cakajuce.is_empty():
		# spojenie sa vrátilo mne aj jemu a ešte sa ani neozval: čo som mu odložil, má stále mať
		stav_druheho = {"inv": _cakajuce["inv"], "metre": _cakajuce["metre"]}
		_cakajuce = {}
	# jeho batoh: ak už vo svojej izbe pokračovať nemôže (vstúpil odznova, bol zatiaľ inde), postaví sa mu nová a veci nesmie stratiť
	var jeho := {"inv": stav_druheho.get("inv", {}), "metre": stav_druheho.get("metre", {})} if pokracuje and not stav_druheho.is_empty() else {}
	_posli({"t": "start", "ch": ch, "stav": st, "nechaj": nech, "jeho": jeho, "c": _cislo, "p": _prijate, "b": _beh, "nav": pokracuje, "pouzite": pouzite})


## Hosťovi na chvíľu vypadlo spojenie a hostiteľ hrá tú istú izbu ďalej: izba sa nestavia nanovo, oba stavy sa len
## spoja. Čo hosť zatiaľ urobil (aj to, čo sa cestou stratilo), pošle hostiteľovi. false = treba začať od začiatku.
func _pokracuj_po_vypadku(d: Dictionary, ch: int) -> bool:
	if not (d.get("nav") is bool and d["nav"]) or _beh <= 0 or _cele(d.get("b"), -1) != _beh or not hra.v_kapitole or hra.miestnost == null or hra.kap_i != ch:
		return false
	hra.ocisti_stav(d.get("stav"))
	if not hra.platny_stav(d.get("stav")):
		return false
	var teraz := ZH.plocho(hra.stav_slovnik())
	var nedoslo: Array = []
	for kl in _poslane:
		if int(_poslane[kl]) > _cele(d.get("p"), 0):
			nedoslo.append([kl, teraz.get(kl)])
	# to isté miesto či kábel, ktorý som medzitým spravil ja, spravil aj hostiteľ
	var jeho := ZH.plocho(d["stav"])
	var zdvojene := {}
	for z in nedoslo:
		# čo som zobral, o tom mohol hostiteľ vedieť aj odo mňa z niektorej skoršej správy – vtedy mi vec ostáva
		if z[1] != null and jeho.has(z[0]) and (not str(z[0]).get_slice(ZH.O, 0) in ["zobrate", "zdv"] or int(_prve.get(z[0], 0)) > _cele(d.get("p"), 0)):
			zdvojene[z[0]] = true
	for z in ZH.rozdiel(_zname, teraz):
		if z[1] != null and jeho.has(z[0]):
			zdvojene[z[0]] = true
	_poslane = {}
	_nezhody = 0
	_stav_od_kamarata({"s": d["stav"], "c": d.get("c"), "cely": true}, nedoslo)
	for kl in zdvojene:
		_spravil_aj_on(kl)
	if d.get("pouzite") is Dictionary and not d["pouzite"].is_empty():
		hra.pouzil_kamarat(d["pouzite"])
	_posledny = ""      # hostiteľ sa musí dozvedieť, čo mám v batohu, aj keď sa v izbe nič nezmenilo
	hra.uloz()
	return true


## Kým sa stavia izba podľa hostiteľa, platí jeho stav (bez jeho batohu). Hneď ako stojí, spraví sa toto a hrá sa ďalej.
func _po_postaveni(potom: Callable) -> void:
	for c in hra.izba_stoji.get_connections():
		hra.izba_stoji.disconnect(c["callable"])
	aplikujem = true
	hra.izba_stoji.connect(func():
		aplikujem = false
		potom.call(), CONNECT_ONE_SHOT)


## Kamarát osadil prístroj alebo natiahol kábel – ak som to isté spravil aj ja, druhý kus sa vráti (pozri hra.kamarat_osadil).
func _spravil_aj_on(kl: String) -> void:
	if kl.begins_with("namontovane" + ZH.O):
		hra.kamarat_osadil(kl.get_slice(ZH.O, 1))
	elif kl.begins_with("kable" + ZH.O):
		hra.kamarat_natiahol(kl.get_slice(ZH.O, 1))
	elif kl.begins_with("zobrate" + ZH.O) or kl.begins_with("zdv" + ZH.O):
		hra.kamarat_zobral(kl)


func _stav_od_kamarata(d: Dictionary, nedoslo: Array = []) -> void:
	_prijate = maxi(_prijate, _cele(d.get("c"), 0))
	aplikujem = true
	if d.get("zm") is Array and not d.has("cely"):
		var zm: Array = d["zm"]
		if som_hostitel:
			# tú istú vec sme zmenili naraz a kamarát o mojej zmene ešte nevedel: platí moja
			var vie := _cele(d.get("p"), 0)
			zm = zm.filter(func(z): return z is Array and z.size() == 2 and z[0] is String and int(_poslane.get(z[0], 0)) <= vie)
		if hra.zluc_zmeny(zm):
			for z in zm:
				if z[1] != null:
					_spravil_aj_on(str(z[0]))
			ZH.pouzi_plocho(_zname, zm)
			for kl in hra.uprac_po_zluceni():
				_zname.erase(kl)
	else:
		# staršia verzia hry alebo zosúladenie: celý stav; moje ešte neodoslané zmeny doň patria tiež
		var moje: Array = ZH.rozdiel(_zname, ZH.plocho(hra.stav_slovnik()))
		moje += nedoslo.filter(func(z): return not moje.any(func(m): return m[0] == z[0]))
		# kábel, o ktorom kamarát ešte nevie, sa nesmie zrušiť len preto, že v jeho schéme zatiaľ nie je
		hra.neodoslane_kable = moje.filter(func(z): return z[1] != null and str(z[0]).begins_with("kable" + ZH.O)).map(func(z): return str(z[0]).get_slice(ZH.O, 1))
		hra.zluc_stav(d["s"])
		hra.neodoslane_kable = []
		_zname = ZH.plocho(hra.stav_slovnik())
		_posledny = _otlacok(hra.stav_slovnik())
		# veci, ktoré len pribúdajú (zobraté, namontované…), v stave ostali – kamarát o nich ale ešte nevie, treba mu ich poslať
		var jeho := ZH.plocho(d["s"])
		for z in moje:
			if z[1] != null and not jeho.has(z[0]) and _zname.has(z[0]):
				_zname.erase(z[0])
				_posledny = ""
		if not moje.is_empty() and hra.zluc_zmeny(moje):
			hra.uprac_po_zluceni()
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
	if som_hostitel or not _v_izbe() or _cele(d.get("i"), -1) != hra.kap_i or _cele(d.get("c"), -1) != _prijate or _cele(d.get("p"), -1) != _cislo:
		return
	var pl := ZH.plocho(hra.stav_slovnik())
	if str(d.get("h", "")) == ZH.otlacok(pl) or not ZH.rozdiel(_zname, pl).filter(func(z): return not str(z[0]).begins_with("bh" + ZH.O)).is_empty():
		_nezhody = 0
		return
	_nezhody += 1
	if _nezhody >= 2:
		_nezhody = 0
		_posli({"t": "cely", "i": hra.kap_i, "zm": ZH.rozdiel({}, pl), "b": _beh})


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
	if aplikujem or druhy < 2 or _cakam_start:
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
		if not _prve.has(z[0]):
			_prve[z[0]] = _cislo
	_posli({"t": "stav", "s": st, "zm": zm, "c": _cislo, "p": _prijate, "b": _beh})


# --- postava kamaráta ----------------------------------------------------------

var _je_tu := false      # kamarát je so mnou v dome (nie je preč, inde ani bez spojenia)
var _v_nom := false      # obaja stojíme na tom istom mieste


func _ukaz_avatar(tu: bool) -> void:
	_je_tu = tu
	if avatar and is_instance_valid(avatar):
		avatar.visible = _je_tu and not _v_nom


## Postavy sa v hre pre dvoch dajú prekryť (obaja pri rozvádzači). Kamarátova hlava by vtedy zakryla celú obrazovku a jeho ruky
## by vyzerali ako moje, preto sa na tú chvíľu skryje.
func _prekrytie() -> void:
	var kam = hra.hrac.kamera if hra.hrac and is_instance_valid(hra.hrac) else null
	if kam == null or not kam.is_inside_tree():
		return
	var d := Vector2(kam.global_position.x - avatar.global_position.x, kam.global_position.z - avatar.global_position.z).length()
	var nove := d < (0.5 if _v_nom else 0.4)
	if nove != _v_nom:
		_v_nom = nove
		_ukaz_avatar(_je_tu)

func _poloha(d: Dictionary) -> void:
	if not _v_izbe():
		return
	# poškodená správa (iná verzia hry): bez platnej polohy ju vynecháme
	var cis := func(x, inak: float) -> float:
		return float(x) if (x is int or x is float) and is_finite(float(x)) and absf(float(x)) < 10000.0 else inak
	var px: float = cis.call(d.get("x"), NAN)
	var pz: float = cis.call(d.get("z"), NAN)
	if is_nan(px) or is_nan(pz):
		return
	# kamarát je zatiaľ v dedine alebo v inom dome: jeho poloha sem nepatrí, chodil by cez steny (staršia verzia miesto neposiela)
	var inde: bool = d.has("k") and _cele(d["k"], -1) != hra.kap_i
	if inde and (avatar == null or not is_instance_valid(avatar)):
		return
	if avatar == null or not is_instance_valid(avatar):
		avatar = _postava()
		hra.miestnost.add_child(avatar)
		avatar.position = Vector3(px, 0, pz)
		_trasa.clear()
	_ukaz_avatar(not inde)
	# pri ktorom prístroji má kamarát práve otvorené zapájanie (staršia verzia to neposiela)
	var pri: String = d["o"] if d.get("o") is String and hra.el and (d["o"] == "" or d["o"] == "panel" or hra.namontovane.has(d["o"])) else ""
	if inde:
		pri = ""
	if pri != druhy_pri:
		druhy_pri = pri
	# výška nad zemou (skok); staršia verzia kamaráta ju neposiela
	avatar.set_meta("ciel", Vector3(px, clampf(cis.call(d.get("h"), 0.0), -1.0, 3.0), pz))
	avatar.set_meta("yaw", cis.call(d.get("y"), float(avatar.get_meta("yaw", 0.0))))
	avatar.set_meta("sklon", clampf(cis.call(d.get("pi"), 0.0), -1.5, 1.5))
	# čas odoslania sa odhadne: správy chodia pravidelne, len ich doručenie kolíše
	var cas := _hodiny
	if not _trasa.is_empty():
		var cakany: float = _trasa[-1][0] + ROZOSTUP
		if absf(_hodiny - cakany) < 0.15:
			cas = lerpf(cakany, _hodiny, 0.15)
		else:      # výpadok alebo naraz viac správ po zaseknutí: odtiaľ, kde práve stojí
			_trasa = [[_hodiny - ROZOSTUP, avatar.position, avatar.rotation.y, _sklon]]
	_trasa.append([cas, avatar.get_meta("ciel"), avatar.get_meta("yaw"), avatar.get_meta("sklon")])
	if _trasa.size() > 12:
		_trasa.pop_front()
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


## Postava kamaráta sa posúva každú snímku (po krokoch pohybu, 120 za sekundu, by pri 100 snímkach trhala) a ide presne po
## jeho stopách so stálym oneskorením. Keď sa k poslednej známej polohe len približovala, desaťkrát za sekundu poskočila.
const ROZOSTUP := 0.1          # ako často sa posiela poloha
const ONESKORENIE := 0.16
var _hodiny := 0.0
var _trasa: Array = []         # posledné polohy kamaráta: [čas, miesto, natočenie, sklon hlavy]
var _sklon := 0.0


func _posun_postavu(dt: float) -> void:
	_hodiny += dt
	dt = minf(dt, 0.1)
	if avatar and is_instance_valid(avatar) and avatar.has_meta("ciel"):
		var pred: Vector3 = avatar.position
		var t := _hodiny - ONESKORENIE
		while _trasa.size() > 1 and float(_trasa[1][0]) <= t:
			_trasa.pop_front()
		if _trasa.size() > 1:
			var q: Array = _trasa[0]
			var d: Array = _trasa[1]
			var f := clampf((t - float(q[0])) / maxf(float(d[0]) - float(q[0]), 0.001), 0.0, 1.0)
			avatar.position = (q[1] as Vector3).lerp(d[1], f)
			avatar.rotation.y = lerp_angle(float(q[2]), float(d[2]), f)
			_sklon = lerpf(float(q[3]), float(d[3]), f)      # aj hlava (svieti z nej čelovka) sa skláňa plynulo
		elif not _trasa.is_empty():
			avatar.position = _trasa[0][1]
			avatar.rotation.y = float(_trasa[0][2])
			_sklon = float(_trasa[0][3])
		_prekrytie()
		# chôdza podľa toho, ako rýchlo sa postava naozaj posúva
		var rychlost: float = Vector2(avatar.position.x - pred.x, avatar.position.z - pred.z).length() / max(dt, 0.001)
		preload("res://skripty/postava.gd").animuj(avatar, dt, rychlost, str(avatar.get_meta("drzi", "")) != "", _sklon, float(avatar.get_meta("cup", 0.0)))
