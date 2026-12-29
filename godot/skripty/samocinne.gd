extends RefCounted
## Prístroje, ktoré robia niečo samy alebo len na chvíľu: pohybový snímač, tlačidlo zvončeka s gongom, nabíjačka
## a ovládacia skrinka zvona so stýkačom.
## Stav majú v hra.vyp ako vypínače, takže sa ukladajú aj posielajú kamarátovi rovnako.

const JZ := preload("res://skripty/jazyk.gd")
const POR := preload("res://skripty/porucha.gd")
const SVIETI := 8.0         # toľko sekúnd svieti po poslednom pohybe (v skutočnosti sa to na snímači nastavuje)
const DOSAH := 4.6          # ako ďaleko snímač vidí (m)
const NA_CHVILU := ["pir", "tlac"]          # spínajú fázu len na chvíľu
const BEZ_SVETLA := ["gong", "wbox", "styk"]        # spotrebiče, ktoré hráč vyskúša, ale nesvietia

var h
var _cas := 0.0
var _do := {}               # snímač → dokedy má svietiť
var _poz := {}              # kto sa hýbe → jeho posledná poloha
var _napaja := {}           # snímač → má prúd? (zisťuje sa párkrát za sekundu)
var _dalsia := 0.0
var zvonilo := {}           # gong alebo zvon → už sa ozval
const ZVONI := 15.0         # toľko sekúnd stýkač drží, potom ho časovač v skrinke pustí
var _uder := 0
var _zvon_do := {}          # ovládacia skrinka zvona → dokedy zvoní
var _skuska := false


func _init(hra) -> void:
	h = hra


func nova_izba() -> void:
	_skuska = ["vyries", "hrac_test", "porucha_test", "poruchy_pribeh", "pribeh_test", "mp_spolu", "mp_chaos", "mp_pribeh", "mp_poruchy", "rada_zily", "po_chaose", "krok_ulozenie", "spanok_test", "strom_test", "poradie_test"].any(func(x): return h.argy.has(x)) and not h.argy.has("naostro")
	_do.clear()
	_poz.clear()
	_napaja.clear()
	zvonilo.clear()
	_zvon_do.clear()
	_dalsia = 0.0
	_drzane.clear()


func je_svetlo(id: String) -> bool:
	return not h.el.pristroj(id) in BEZ_SVETLA


## Čím sa spotrebič zapína: vypínače, snímač alebo tlačidlo na jeho obvode (v údajoch kapitoly môže byť určené „sw“).
func ovladace(id: String) -> Array:
	if h.el.pristroj(id) in ["wbox", "styk"]:
		return [id]     # nabíjačka čaká, kým do nej niekto pripojí auto, zvon na zelené tlačidlo
	for m in h.k["mounts"]:
		if m["id"] == id and m.has("sw"):
			return [m["sw"]] if m["sw"] is String else m["sw"]
	var c = h.el.obvod_zariadenia(id)
	return c["devs"].filter(func(d): return h.el.pristroj(d) in ["switch", "sw6", "pir", "tlac"]) if c != null else []


## Nočná porucha: zapojenie je v poriadku, ale snímač práve nikoho nevidí alebo nikto nezvoní.
func zopnute(id: String) -> bool:
	return ovladace(id).all(func(x): return not h.el.pristroj(x) in NA_CHVILU + ["wbox", "styk"] or bool(h.vyp.get(x, false)))


## Vyskúšal už hráč, že to ide? Svetlo musí svietiť, gong a zvon stačí raz počuť.
func vyskusane(id: String) -> bool:
	return zvonilo.has(id) if h.el.pristroj(id) in ["gong", "styk"] else h.svieti_svetlo(id)


# --- pohybový snímač ------------------------------------------------------------------------

func krok(dt: float) -> void:
	if h.miestnost == null or h.v_dedine or h.el == null or h.k.is_empty():
		return
	_cas += dt
	var pohyb: Array = []
	var kto := {"ja": h.hrac}
	if h.siet and h.siet.avatar and is_instance_valid(h.siet.avatar):
		kto["kamarat"] = h.siet.avatar
	for x in kto:
		if kto[x] == null or not is_instance_valid(kto[x]):
			continue
		var p: Vector3 = kto[x].global_position
		if _poz.has(x) and Vector2(p.x - _poz[x].x, p.z - _poz[x].z).length() > 0.3 * dt + 0.001:
			pohyb.append(p)
		_poz[x] = p
	if h.ui._dlg_bezi and h.hrac:
		pohyb.append(h.hrac.global_position)      # pri rozhovore ľudia gestikulujú, svetlo nezhasne
	_dalsia -= dt
	var zisti := _dalsia <= 0.0
	if zisti:
		_dalsia = 0.2
	for m in h.k["mounts"]:
		if m["acc"] == "styk" and h.namontovane.has(m["id"]):
			_krok_zvona(m["id"])
		if m["acc"] == "tlac":
			_krok_tlacidla(m["id"], dt)
		if m["acc"] != "pir" or not h.namontovane.has(m["id"]):
			continue
		var id: String = m["id"]
		if zisti:
			_napaja[id] = _ma_prud(id)
		# vo dvojici rozhoduje hostiteľ (vidí aj kamaráta), hosťovi príde stav od neho
		var len_ukazuj: bool = h.siet and h.siet.zapnute() and h.siet.druhy >= 2 and not h.siet.som_hostitel
		if not _napaja.get(id, false):
			_do.erase(id)
			if h.vyp.get(id, false) and not len_ukazuj:
				_prepni(id, false)
			continue
		if not _do.has(id):
			_do[id] = _cas - 1.0          # po zapnutí prúdu čaká na prvý pohyb – hráč sám uvidí, že snímač funguje
			_blikni(id)
		var s: Vector3 = h.svorky[id]["p"]
		var n: Vector3 = h.K.normala(str(m["wall"]))
		for p in pohyb:
			var d := Vector3(p.x - s.x, 0, p.z - s.z)
			if d.length() < DOSAH and d.dot(n) > -0.1:
				_do[id] = _cas + SVIETI
				_blikni(id)
		if len_ukazuj:
			continue
		var chce: bool = _cas < _do[id] or _skuska      # v skúškach akoby popod snímač stále niekto chodil
		if chce != bool(h.vyp.get(id, false)):
			_prepni(id, chce)


func _ma_prud(id: String) -> bool:
	var c = h.el.obvod_zariadenia(id)
	if c == null or not h.svieti:
		return false
	if h.porucha.is_empty():
		return h.el.zivy(c)
	return POR.zapnuty(h, c) and POR.funguje(h, id)


func _prepni(id: String, zap: bool) -> void:
	h.vyp[id] = zap
	h.uloz()
	h.zv.hraj("cvak", -17.0, 0.75)      # relé v snímači
	h._aktualizuj_svetla()
	h._skontroluj_koniec()


func _blikni(id: String) -> void:
	var d = h.namontovane.get(id)
	if not is_instance_valid(d) or _cas < float(d.get_meta("led_do", -1.0)):
		return
	d.set_meta("led_do", _cas + 1.1)
	for l in d.find_children("Led", "MeshInstance3D", true, false):
		var m: StandardMaterial3D = l.material_override
		m.emission_enabled = true
		m.emission_energy_multiplier = 7.0
		var tw: Tween = l.create_tween()
		tw.tween_interval(0.16)
		tw.tween_property(m, "emission_energy_multiplier", 0.0, 0.25)


# --- zvonček a nabíjačka --------------------------------------------------------------------

## Čo ponúkne výzva pri zameraní prístroja, ktorý sa ovláda rukou.
func vyzva(id: String) -> String:
	match h.el.pristroj(id):
		"tlac":
			return JZ.t(" – zazvoniť")
		"wbox":
			return JZ.t(" – odpojiť auto") if h.vyp.get(id, false) else JZ.t(" – pripojiť auto")
		"styk":
			return JZ.t(" – zastaviť zvon") if h.vyp.get(id, false) else JZ.t(" – rozozvučať zvon")
	return JZ.t(" – prepnúť vypínač")


## Rada (H), keď je všetko zapojené a ostáva to už len vyskúšať.
func rada(id: String) -> String:
	match h.el.pristroj(id):
		"pir":
			return JZ.t("Prejdi popod snímač, nech sa rozsvieti")
		"tlac":
			return JZ.t("Podíď k: %s a stlač %s – zazvoň.") % [h.nazov(id), h._kl()]
		"wbox":
			return JZ.t("Podíď k: %s a stlač %s – pripoj auto.") % [h.nazov(id), h._kl()]
		"styk":
			return JZ.t("Podíď k: %s a stlač %s – rozozvuč zvon.") % [h.nazov(id), h._kl()]
	return JZ.t("Podíď k: %s a stlač %s – rozsvieť svetlo.") % [h.nazov(id), h._kl()]


var _drzane := {}

## Hra sa vypla alebo kamarát odišiel práve vo chvíli, keď bolo tlačidlo stlačené: pustí sa samo, inak by už nezvonilo.
func _krok_tlacidla(id: String, dt: float) -> void:
	if not h.vyp.get(id, false):
		_drzane.erase(id)
		return
	_drzane[id] = float(_drzane.get(id, 0.0)) + dt
	if _drzane[id] > 1.0:
		_drzane.erase(id)
		h.vyp[id] = false
		h.uloz()
		h._aktualizuj_svetla()


## Stlačenie tlačidla: kontakt je zopnutý len chvíľu. false = nie je to tlačidlo.
func stlac(id: String) -> bool:
	if h.el.pristroj(id) != "tlac":
		return false
	if h.vyp.get(id, false):
		return true
	_zatlac(h.namontovane.get(id))
	h.vyp[id] = true
	h.uloz()
	h._aktualizuj_svetla()
	var izba: int = h.miestnost.get_instance_id() if is_instance_valid(h.miestnost) else 0
	h.get_tree().create_timer(0.35).timeout.connect(func():
		if is_instance_valid(h.miestnost) and h.miestnost.get_instance_id() == izba and h.vyp.get(id, false):
			h.vyp[id] = false
			h.uloz()
			h._aktualizuj_svetla())
	h._skontroluj_koniec()
	return true


func _zatlac(d) -> void:
	if is_instance_valid(d):
		for t in d.find_children("Tlacidlo", "Node3D", true, false):
			var tw: Tween = t.create_tween()
			tw.tween_property(t, "position:z", -0.0032, 0.05)
			tw.tween_interval(0.25)
			tw.tween_property(t, "position:z", 0.0, 0.09)
	h.zv.hraj("cvak", -8.0, 1.3)


## Zvonček pri dverách suseda Fera v dedine: gong sa ozve zvnútra domu a Fero niečo zakričí cez dvere.
const SPOZA_DVERI := ["Už idem! Len si nájdem papuče.", "Kto je tam? Ja nič nemontujem!", "Ding-dong! Aj ja ho počujem!",
		"Nechaj dvere, sú otvorené. Kľučku som ešte nedorobil.", "Ešte raz! Prosím, ešte raz!"]
var _spoza := 0
var _spoza_cas := -10.0


func zazvon_vonku(d: Node3D) -> void:
	if not is_instance_valid(d) or _cas_v_dedine() - _spoza_cas < 1.3:
		return
	_spoza_cas = _cas_v_dedine()
	_zatlac(d)
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://zvuky/gong.wav")
	p.volume_db = -5.0
	p.attenuation_filter_cutoff_hz = 1600.0      # spoza dverí znie tlmene
	p.max_distance = 14.0
	d.add_child(p)
	p.position.z = -1.2
	p.play()
	p.finished.connect(p.queue_free)
	var veta: String = SPOZA_DVERI[_spoza % SPOZA_DVERI.size()]
	_spoza += 1
	var dom: int = d.get_instance_id()
	h.get_tree().create_timer(1.7).timeout.connect(func():
		if is_instance_id_valid(dom) and h.v_dedine:
			h.ui.oznam("%s: %s" % [str(h.CH["F" if h.FERO.je_ucen(int(h.citaj_postup("fero", 0))) else "f"]["n"]), JZ.t(veta)], 3.5))


func _cas_v_dedine() -> float:
	return Time.get_ticks_msec() / 1000.0


## Gong a nabíjačka namiesto svetla. true = vybavené (nič sa nerozsvecuje).
func ukaz(id: String, on: bool) -> bool:
	var a: String = h.el.pristroj(id)
	if not a in BEZ_SVETLA:
		return false
	var d = h.namontovane.get(id)
	if not is_instance_valid(d):
		return true
	if a == "gong":
		if on and not d.get_meta("znie", false):
			_zazvon(id, d)
		d.set_meta("znie", on)
	elif a == "styk":
		_rozkyvaj(id, d, on)
	else:
		_nabijaj(id, d, on)
	return true


func _zazvon(id: String, d: Node3D) -> void:
	zvonilo[id] = true
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://zvuky/gong.wav")
	p.volume_db = 3.0
	p.max_distance = 30.0
	d.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	for i in 2:
		var l: Node3D = d.find_child("Lista%d" % (i + 1), true, false)
		if l:
			var tw := l.create_tween()
			tw.tween_interval(0.62 * i)
			for kk in 9:
				tw.tween_property(l, "rotation:x", (0.16 if kk % 2 == 0 else -0.16) * pow(0.72, kk), 0.045)
			tw.tween_property(l, "rotation:x", 0.0, 0.05)
	h._kontrolky(d, true)
	if h.klient and is_instance_valid(h.klient):
		h.klient._pozri(d.global_position, 1.6)


func _nabijaj(_id: String, d: Node3D, on: bool) -> void:
	var c = h.el.obvod_zariadenia(_id)
	var ma: bool = c != null and h.svieti and (h.el.zivy(c) if h.porucha.is_empty() else POR.zapnuty(h, c) and POR.funguje(h, _id))
	var pas: MeshInstance3D = d.find_child("Pas", true, false)
	if pas:
		var m: StandardMaterial3D = pas.material_override
		m.emission_enabled = ma
		m.emission = Color(0.1, 0.95, 0.35) if on else Color(0.15, 0.5, 1.0)
		m.emission_energy_multiplier = 2.2 if on else 1.3
	if h.miestnost.has_method("nabijaj_auto"):
		h.miestnost.nabijaj_auto(d, bool(h.vyp.get(_id, false)), on)


# --- zvon na veži ------------------------------------------------------------------------------

## Motor zvona ide, len keď stýkač drží a všetky tri fázy prídu až k nemu.
func _motor_ide(id: String) -> bool:
	if h.porucha.is_empty():
		return true
	var c = h.el.obvod_zariadenia(id)
	var rz := POR.rozvod(h)
	return c != null and c["devs"].all(func(x): return h.el.pristroj(x) != "motor" or POR.funguje(h, x, rz))


## Zelené tlačidlo: stýkač cvakne, kontrolka sa rozsvieti a zvon sa rozkýva.
func _rozkyvaj(id: String, d: Node3D, on: bool) -> void:
	var bolo: bool = d.get_meta("drzi", false)
	d.set_meta("drzi", on)
	h._kontrolky(d, on)
	var ide := on and _motor_ide(id)
	if h.miestnost.get("zvonica") and is_instance_valid(h.miestnost.zvonica):
		h.miestnost.zvonica.zvon(ide)
	if on == bolo:
		return
	h.zv.hraj("cvak", -3.0, 0.55 if on else 0.68)      # stýkač pritiahne kontakty hlasnejšie než vypínač
	if on:
		_zvon_do[id] = _cas + ZVONI
		if not ide:
			h.ui.oznam(JZ.t("Stýkač cvakol, ale motor iba zabzučal. Chýba mu niektorá fáza."), 4.5)
		else:
			if _skuska:
				zvonilo[id] = true
			var izba: int = h.miestnost.get_instance_id() if is_instance_valid(h.miestnost) else 0
			h.get_tree().create_timer(2.4).timeout.connect(func():
				if is_instance_valid(h.miestnost) and h.miestnost.get_instance_id() == izba and is_instance_valid(h.klient) and h.vyp.get(id, false) and h.miestnost.get("zvonica"):
					h.klient.zakry_usi(h.miestnost.zvonica.to_global(h.miestnost.zvonica.OSKA)))
	else:
		_zvon_do.erase(id)


## Zvon sa počíta za vyskúšaný, až keď naozaj udrie. Po čase ho časovač v skrinke sám zastaví.
func _krok_zvona(id: String) -> void:
	if not h.vyp.get(id, false):
		return
	if h.miestnost.get("zvonica") and h.miestnost.zvonica.udery != _uder:
		_uder = h.miestnost.zvonica.udery
		if _uder > 0:
			h.ovladac.zatras(0.15, 0.4, 0.2)      # úder zvona cítiť aj v rukách
	if not zvonilo.has(id) and h.miestnost.get("zvonica") and is_instance_valid(h.miestnost.zvonica) and h.miestnost.zvonica.udery >= 2:
		zvonilo[id] = true
		if h.klient and is_instance_valid(h.klient):
			h.klient._pozri(h.miestnost.zvonica.to_global(h.miestnost.zvonica.OSKA), 3.0)
		h._skontroluj_koniec()
	if h.siet and h.siet.zapnute() and h.siet.druhy >= 2 and not h.siet.som_hostitel:
		return      # vo dvojici vypína časovač u hostiteľa
	if not _zvon_do.has(id):
		_zvon_do[id] = _cas + ZVONI      # uložená hra: zvon práve zvonil
	elif _cas > _zvon_do[id]:
		if h.argy.has("naostro"):
			print("TEST ZVON vypol sa sám, udery=%d hotovo=%s" % [h.miestnost.zvonica.udery, h.hotovo])
		h.vyp[id] = false
		h.uloz()
		h._aktualizuj_svetla()
