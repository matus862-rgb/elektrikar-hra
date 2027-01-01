extends Node3D
const MHP := preload("res://skripty/mh_postava.gd")
const JZ := preload("res://skripty/jazyk.gd")
## Hlavný uzol hry: menu, kapitola, hráč, inventár, dialógy, zbieranie a montáž.

const Miestnost := preload("res://skripty/miestnost.gd")
const Dedina := preload("res://skripty/dedina.gd")
const ZDROJE_SCEN := preload("res://skripty/zdroje_scen.gd")
const POR := preload("res://skripty/porucha.gd")
const FERO := preload("res://skripty/fero.gd")
const ZAHRIATIE := preload("res://skripty/zahriatie.gd")
var spotr = preload("res://skripty/spotrebice.gd").new(self)   # lampička, kanvica… pri zásuvkách
var ovladac = preload("res://skripty/ovladac.gd").new()        # herný ovládač
var samo = preload("res://skripty/samocinne.gd").new(self)   # snímač, zvonček, nabíjačka
const Hrac := preload("res://skripty/hrac.gd")
const P := preload("res://skripty/predmety.gd")
const UI := preload("res://skripty/rozhranie.gd")
const K := preload("res://skripty/kable.gd")
const EL := preload("res://skripty/elektrina.gd")
const HH := {"switch": 0.044, "sw6": 0.044, "socket": 0.044, "box": 0.05, "ip44": 0.06, "flood": 0.1, "siren": 0.16, "fan": 0.08, "boiler": 0.44, "stove": 0.44, "motor": 0.24, "pir": 0.055, "tlac": 0.044, "gong": 0.07, "wbox": 0.215, "styk": 0.16}

var kapitoly: Array = []
var _kapitoly_zdroj: Array = []
var _jazyk_ulozeny := false
var _texty_zdroj: Dictionary = {}
## Odtlačok údajov kapitol, na ktoré sa odvoláva stav hry (predmety, prístroje, káble, debny).
## Texty doň nepatria – oprava preklepu nesmie brániť hre s kamarátom.
var otlacok_dat := ""
var IT: Dictionary
var CH: Dictionary
var PROLOG: Array
var hrdina := {"zena": true, "meno": "Ela"}
var fotak                    # režim fotenia (kláves P alebo pauza)
var nastavenia := {"jazyk": "sk", "hlasitost": 80.0, "citlivost": 1.0, "fov": 55.0, "cela": true, "kvalita": 2, "jas": 1.0, "pohupovanie": true, "prve_kroky": true, "obratena": false, "hudba": 45.0, "prostredie": 40.0, "klavesy": {}, "mys_pohlad": true, "mierka3d": 1.0, "fps": false, "auto_mierka": true, "citlivost_ovl": 1.0, "vibracie": true, "videne_novinky": ""}

var miestnost
var zv  # zvuky
var siet  # hra s kamarátom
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
var _kabel_uzly := {}      # "a|b" -> trubica kábla (na zvýraznenie pri zameraní)
var ciel_kabel = null      # natiahnutý kábel, na ktorý hráč mieri (len popis: odkiaľ kam vedie)
var caka = null            # prvý koniec ťahaného kábla
var caka_gula: MeshInstance3D
var el                     # elektrická logika
var mods: Array = []       # prístroje v rozvádzači
var wg := {}               # WAGO svorky v krabiciach: id -> [{id, n, x, y}]
var wgid := 0
var tp := {}               # zariadenie -> {žila: svorka}
var kryt := {}             # zariadenie -> {st, s}
var odiz := {}             # "zariadenie@kábel" -> odizolovaný
var bh := {}               # žila -> číslo dierky na lište N/PE v rozvádzači (ako L.bh v pôvodnej hre)
var rt := {}               # zariadenie -> {žila: "L"/"R"} uloženie žíl do lišty v rozvádzači
var hlavny := true         # hlavný vypínač
var tv := false            # skúšačka overená na prívode
var okP := false           # overené, že za hlavným vypínačom je 0 V
var mpN := false
var mpPE := false
var mz := {}               # overené merania ističov
var vyp := {}              # stav vypínačov
var svieti := false
var hotovo := false
var svetla := {}
var porucha := {}          # nočná porucha v hotovom dome (porucha.gd); prázdne = obyčajná kapitola
var klient = null          # zákazník v izbe (skripty/klient.gd)
var _cas_zasahu := -100.0
var kap_i := 0
var zivoty := 3
var stat := {"kabel": 0.0, "zasahy": 0, "chyby": 0}
var zobrate: Array = []     # indexy zobratých predmetov
var na_zemi := {}           # vyhodené veci: id -> {t, x, z, extra}
var zdvihnute: Array = []   # id vyhodených vecí, ktoré už niekto zdvihol
var _id_zem := 0
var _ulozit := false
const ULOZ := preload("res://skripty/ulozene.gd")
const SUBOR_POSTUP := "user://postup.cfg"
const SUBOR_STAV := "user://rozohrana.json"     # do verzie 1.140: jediná rozohraná kapitola
const STAVY := "user://rozohrane"                # každá kapitola má vlastné uloženie, rozrobená porucha tiež


var aktual: Node   # aktualizácia novej hry z menu
var vykon: Node    # meranie plynulosti


func _ready() -> void:
	get_tree().node_added.connect(func(n: Node):
		if n is Light3D:
			TIENE_LISTIA.svetlo(n))
	aktual = preload("res://skripty/aktualizacia.gd").new()
	add_child(aktual)
	Miestnost.Z.zapni_obrazky_modelov()
	vykon = preload("res://skripty/vykon.gd").new()
	vykon.hra = self
	add_child(vykon)
	get_window().min_size = Vector2i(640, 360)      # menšie okno je na nič
	# Okno spustené z Elektrikára niekedy ostane za ním – vytiahni ho dopredu.
	get_tree().create_timer(0.6).timeout.connect(func():
		DisplayServer.window_move_to_foreground()
		get_window().grab_focus())
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		argy[p[0]] = p[1] if p.size() > 1 else "1"
	add_child(ovladac)
	ovladac.priprav(self)
	if argy.has("ovladac_uvod"):
		load("res://skripty/skuska_ovladaca.gd").uvod(self)
	if argy.has("vlakna"):
		Miestnost.Z.vlakien = int(argy["vlakna"])
	if argy.has("supis_zdrojov"):
		Miestnost.Z.zaznam = {}
	if argy.has("test_postup") and OS.has_feature("editor"):
		set_process(false)
		set_physics_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)
		_test_postup.call_deferred()
		return
	var cf := ConfigFile.new()
	if cf.load(ULOZ.na_citanie("user://nastavenia.cfg")) == OK:
		_jazyk_ulozeny = cf.has_section_key("nastavenia", "jazyk")
		for kl in nastavenia:
			nastavenia[kl] = ULOZ.nastavenie(kl, cf.get_value("nastavenia", kl, nastavenia[kl]), nastavenia[kl])
		nastavenia["kvalita"] = ULOZ.nastavenie("kvalita", cf.get_value("grafika", "kvalita", nastavenia["kvalita"]), nastavenia["kvalita"])
	elif RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		# prvé spustenie na notebooku so zabudovanou grafikou: radšej plynulá hra
		nastavenia["kvalita"] = 1
		nastavenia["mierka3d"] = 0.85
	Miestnost.kvalita = int(nastavenia["kvalita"])
	Klavesy.nastav(nastavenia.get("klavesy"))
	var hd = citaj_postup("hrdina", {})
	if hd is Dictionary and hd.has("meno"):
		hrdina = hd
	if argy.has("kvalita"):
		Miestnost.kvalita = int(argy["kvalita"])
	if argy.has("fps"):
		nastavenia["fps"] = true
	_kapitoly_zdroj = JSON.parse_string(FileAccess.get_file_as_string("res://data/kapitoly.json"))
	kapitoly = _kapitoly_zdroj
	otlacok_dat = _otlacok_dat()   # z pôvodných (slovenských) údajov – kamaráti môžu mať rôzne jazyky
	_texty_zdroj = JSON.parse_string(FileAccess.get_file_as_string("res://data/texty.json"))
	JZ.nastav(str(argy.get("jazyk", nastavenia.get("jazyk", "sk"))))
	JZ.zber = argy.has("texty")
	_preloz_data()
	zv = preload("res://skripty/zvuky.gd").new()
	add_child(zv)
	if not argy.has("kapitola") and not argy.has("menu"):
		pouzi_nastavenia()
	siet = preload("res://skripty/siet.gd").new()
	siet.hra = self
	add_child(siet)
	# vineta a filmové zrno pod rozhraním
	var post := CanvasLayer.new()
	post.layer = 1
	var vr := ColorRect.new()
	vr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://shadery/vineta.gdshader")
	vr.material = vm
	vr.name = "Vineta"
	post.add_child(vr)
	add_child(post)
	ui = UI.new()
	ui.hra = self
	add_child(ui)
	fotak = preload("res://skripty/fotak.gd").new()
	fotak.priprav(self)
	add_child(fotak)
	if not await _over_licenciu():
		return
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_priprav_opengl()
	else:
		ZAHRIATIE.pripoj()
		_zahrieva = true
		await ZAHRIATIE.rozbehni(self)
		_zahrieva = false
	if argy.has("mpserver"):
		siet.SERVER = argy["mpserver"]
		siet.WS = "ws"
		siet.HTTP = "http"
	if not OS.has_feature("editor"):
		# vo vydanej hre žiadne skúšobné prepínače
		for x in ["mptest", "naostro", "ovladac_test", "ovladac_uvod", "ovladac_ui", "bez_3d", "kroky_log", "mphost", "mpguest", "mp_poruchy", "kamarat", "fero_test", "fero_hovor", "kapitola", "menu", "uvod", "obrazovka_menu", "snimka", "vsetko", "vyries", "stlac_e", "mier", "stav", "dvojklik", "vnutro", "tz", "prekryv", "schema", "obhliadka", "flex", "tahaj", "rada", "uraz", "iskry", "meraj_cas", "uloz_stav", "vypis", "zasah", "chyba", "dalsia", "prehliadka", "batoh", "klavesy_test", "ui_zapoj", "ui_panel", "ui_meranie", "zamer_test", "mp_dalsia", "mp_spolu", "mp_chaos", "cudzi_test", "mp_pribeh", "od_kapitoly", "rada_kroky", "rada_zily", "cas_skriptov", "tah_test", "zila_test", "foto_test", "mena_test", "vydrz", "prepinaj", "len_kvalita", "pad_test", "stoj", "opica_spolu", "opica_dorob", "opica_dokonci", "opica_nervozna", "opica_porucha", "opica", "opica_od", "opica_tahy", "male_tiene", "gi_pol", "plne_kuty", "atlas_test", "gi_pohyb", "porovnaj", "tien_test", "kresba_test", "dosah_test", "porucha", "porucha_test", "poruchy_pribeh", "porucha_koniec", "bez_poruch", "vlakna", "cas_prechodov", "postupy", "cakaj_menu", "snimka_nacitania", "prestavka", "supis_zdrojov", "bez_pripravy", "zataz_test", "zataz_supis", "pribeh_test", "poradit", "mp_zivoty", "mys_klik", "hrac_test", "cely", "vyhod_test", "unik_test", "cas_nacitania", "polovica", "fps", "chaos", "po_chaose", "krok_ulozenie", "spanok_test", "kabel_test", "strom_test", "poradie_test", "strom_uloz", "krok_medzi", "skrutka_test", "kriz_test", "jazyk_zmena", "velkost_test", "seed", "mp_vypadok", "menu_chaos", "stavy_test", "udaje", "bez_kreslenia", "kresli", "otvor_test", "zakrytie_test", "mutacie", "mp_rejoin", "mp_naraz", "mp_flex", "mp_sam", "nacitaj_fuzz", "kabel_popis", "mier_kabel", "mier_na", "drz", "odstup", "zacni_z", "dokonci", "ukaz_trasu", "postavy_test", "otvor_kont", "zily", "krabica_test", "vznasanie", "jazyk", "jazyk_test", "jazyk_prvy", "jazyk_subor", "audit", "texty", "pretec", "text_fit", "ui_vypis", "cup_test", "okno", "over_stav", "mp_fuzz", "hostitel", "ruky_poza", "ruky_pozy", "film", "dedina", "dedina_stav", "dedina_test", "pohlady", "mapa", "vychod_test", "dvere_otvor", "tulanie", "pamat_test", "tex_diag", "skok_test", "kable_test", "bez_ui", "tv_nahodne", "postavy_vsetky", "trailer", "tr_bez_zil", "tr_nezapinaj",
				"test_postup", "test_postup_bez_kopie", "klient_info", "klienti_test", "klienti_kto", "bez_klienta", "klienti_vsetci", "dialog_uvod", "vychod_otoc", "oslava_hned", "pozri_klienta", "cakaj", "oslava_test", "klient_ukon", "klient_ukon_t", "osvetli", "bez_dekoru", "hydina_test", "bez_mh", "mat_audit", "kamery", "bez_tabul", "skus_postup", "bez_prudu", "menu_start", "dedina_hotove", "svetla_test"]:
			argy.erase(x)
	if argy.has("bez_kreslenia"):
		# snímky na serveri bez grafickej karty: kým sa hrá a čaká, nič sa nekreslí (spolu s --fixed-fps 60, len OpenGL)
		RenderingServer.render_loop_enabled = false
	if argy.has("okno"):
		# test: iná veľkosť okna (pomer strán 4:3, 21:9, malý notebook…)
		var wh: PackedStringArray = str(argy["okno"]).split("x")
		get_window().size = Vector2i(int(wh[0]), int(wh[1]))
		if DisplayServer.get_name() == "headless":
			get_window().min_size = get_window().size      # bez obrazovky sa veľkosť dá určiť len takto
			get_window().min_size = Vector2i(int(wh[0]), int(wh[1]))
	if OS.get_name() == "macOS" or argy.has("cup_test"):
		# na Macu je Ctrl+klik pravé tlačidlo – pri čupnutí na Ctrl ho vrátime na ľavé
		var mk := Node.new()
		mk.name = "MacKlik"
		mk.set_script(preload("res://skripty/mac_klik.gd"))
		get_tree().root.add_child.call_deferred(mk)
	if argy.has("mptest"):
		await _mp_test(argy["mptest"])
		return
	if argy.has("mp_poruchy"):
		_mp_poruchy_priprav()
	if argy.has("mphost"):
		siet.zaloz(int(argy["mphost"]) - 1 if not argy.has("mp_poruchy") else dom_dvojice(), "TEST1", argy.has("mp_poruchy"))
		while siet.druhy < 2:
			await get_tree().process_frame
		await get_tree().create_timer(2.0).timeout
		argy["kapitola"] = argy["mphost"]
		_ulozit = false
		await _testovacie_kroky()
	elif argy.has("mpguest"):
		await get_tree().create_timer(1.0).timeout
		siet.pripoj("TEST1")
		await get_tree().create_timer(float(argy["mpguest"])).timeout
		argy["kapitola"] = "1"
		print("TEST HOST->HOSŤ inv=", inv, " mont=", namontovane.keys(), " kable=", kable.keys(), " hlavny=", hlavny, " svieti=", svieti, " hotovo=", hotovo)
		await _testovacie_kroky()
	elif argy.has("dedina"):
		# test: rovno do dediny (--dedina=N: pred dverami domu kapitoly N, 0 = námestie)
		await spusti_dedinu(int(argy["dedina"]) - 1)
		await _testovacie_kroky()
	elif argy.has("kapitola"):
		var st = null
		if argy.has("stav"):
			st = JSON.parse_string(FileAccess.get_file_as_string(argy["stav"]))
		if argy.has("dvojklik"):
			spusti(int(argy["kapitola"]) - 1, false, st)
		if argy.has("porucha"):
			var pn: PackedStringArray = str(argy["porucha"]).split(":")
			await spusti_poruchu(int(argy["kapitola"]) - 1, int(pn[0]), int(pn[1]) if pn.size() > 1 else 0)
		else:
			await spusti(int(argy["kapitola"]) - 1, false, st)
		await _testovacie_kroky()
	else:
		var z_instalacie := str(argy.get("jazyk_prvy", ""))
		if not _jazyk_ulozeny and JZ.JAZYKY.map(func(j): return j[0]).has(z_instalacie):
			# jazyk si hráč vybral už pri inštalácii hry
			zmen_jazyk(z_instalacie)
		elif not _jazyk_ulozeny and not argy.has("menu") and not argy.has("menu_chaos") and not argy.has("opica") and not argy.has("stavy_test"):
			# prvé spustenie: najprv jazyk (predvolený podľa systému)
			zmen_jazyk(JZ.zo_systemu())
			ui.ukaz_vyber_jazyka()
			await ui.jazyk_zvoleny
		else:
			_jazyk_pre_spustac()
		ui.ukaz_menu(kapitoly)
		if argy.has("cas_prechodov"):
			# od menu: chvíľu počká (hra si chystá veci na pozadí), potom prechádza domami
			await get_tree().create_timer(float(argy.get("cakaj_menu", "5"))).timeout
			print("TEST PRECH v menu: pripravené %d, druhov povrchov %d, v rade %d" % [Miestnost.Z._vopred.size(), Miestnost.Z._programy.size(), Miestnost.Z._rad.size()])
			await _cas_prechodov()
			get_tree().quit()
			return
		if argy.has("fero_test"):
			await _fero_test()
			get_tree().quit()
			return
		if argy.has("poruchy_pribeh"):
			await _poruchy_pribeh(int(argy["poruchy_pribeh"]))
			get_tree().quit()
			return
		if argy.has("pribeh_test"):
			await _pribeh_test()
			get_tree().quit()
			return
		if argy.has("stavy_test"):
			await _stavy_test()
			get_tree().quit()
			return
		if argy.has("stoj"):
			await preload("res://skripty/skuska_opica.gd").new().stoj(self, int(argy["stoj"]))
			get_tree().quit()
			return
		if argy.has("prepinaj"):
			await preload("res://skripty/skuska_opica.gd").new().prepinaj(self, int(argy["prepinaj"]))
			get_tree().quit()
			return
		if argy.has("vydrz"):
			await preload("res://skripty/skuska_opica.gd").new().vydrz(self, int(argy["vydrz"]))
			get_tree().quit()
			return
		if argy.has("opica"):
			await preload("res://skripty/skuska_opica.gd").new().spusti(self, int(argy["opica"]), int(argy.get("seed", "1")))
			get_tree().quit()
			return
		if argy.has("menu_chaos"):
			await _menu_chaos(int(argy["menu_chaos"]), int(argy.get("seed", "1")))
			get_tree().quit()
		if not argy.has("menu") or argy.has("uvod"):
			ui.ukaz_uvod()
		if argy.has("uvod"):
			# snímka úvodnej obrazovky a hneď po nej menu po kliknutí na „Spustiť hru“
			await get_tree().create_timer(4.5).timeout
			get_viewport().get_texture().get_image().save_png(argy["uvod"])
			ui._zavri_uvod()
			await get_tree().create_timer(1.5).timeout
			get_viewport().get_texture().get_image().save_png(str(argy["uvod"]).replace(".png", "_menu.png"))
			get_tree().quit()
		if argy.has("obrazovka_menu"):
			match argy["obrazovka_menu"]:
				"kapitoly": ui.ukaz_kapitoly(kapitoly)
				"novinky": ui.ukaz_novinky(kapitoly)
				"pomoc": ui.ukaz_pomoc(func(): pass)
				"hrdina": await ui.ukaz_hrdinu(kapitoly)
				"hrdina_telo", "hrdina_tvar", "hrdina_vlasy", "hrdina_odev":
					await ui.ukaz_hrdinu(kapitoly)
					var zm := {}
					if argy.has("tv_nahodne"):
						seed(int(argy["tv_nahodne"]))
						var muz := int(argy["tv_nahodne"]) % 2 == 1
						zm = preload("res://skripty/postava.gd").nahodny(not muz)
						zm["zena"] = not muz
					ui.zalozka_hrdinu(["hrdina_telo", "hrdina_tvar", "hrdina_vlasy", "hrdina_odev"].find(argy["obrazovka_menu"]), zm)
				"jazyk": ui.ukaz_vyber_jazyka()
				"online": ui.ukaz_online(kapitoly)
				"online_kod":
					ui.ukaz_online(kapitoly)      # čakáreň po založení hry
					siet.kod = "K7Q2M"
					siet.som_hostitel = true
					siet.pripojene = true
					siet.zmena.emit()
				"titulok": ui.titulok_kapitoly(2, 12, JZ.t("Zbrojnica pred polnocou"))
				"nastavenia": ui.ukaz_nastavenia()
				"klavesy": ui.ukaz_klavesy()
		if argy.has("menu_start"):
			# skúška: z menu do kapitoly tak ako hráč (modré tlačidlo), snímka z hry a potom späť do menu
			for bt in ui.menu.find_children("*", "Button", true, false):
				if bt.has_meta("hlavne") and bt.is_visible_in_tree():
					bt.pressed.emit()
					break
			while not v_kapitole or _spustam:
				await get_tree().process_frame
			await get_tree().create_timer(9.0).timeout   # nech zmizne titulok kapitoly
			for i in 6:
				await get_tree().process_frame
			print("TEST MENU hra: disable_3d=", get_viewport().disable_3d, " titul=", ui.titul.visible, " menu=", ui.menu.visible)
			get_viewport().get_texture().get_image().save_png(str(argy["menu_start"]))
			ui.ukaz_menu(kapitoly)
			for i in 6:
				await get_tree().process_frame
			print("TEST MENU späť: disable_3d=", get_viewport().disable_3d, " titul=", ui.titul.visible)
			get_viewport().get_texture().get_image().save_png(str(argy["menu_start"]).replace(".png", "_2.png"))
			get_tree().quit()
			return
		if argy.has("trailer"):
			await preload("res://skripty/trailer.gd").new(self).natoc(str(argy["trailer"]))
			get_tree().quit()
			return
		if argy.has("menu"):
			for i in 20:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(argy["menu"])
			get_tree().quit()


## Dosadí rod a meno hrdinu do textu: {ženský|mužský}, {N}
func G(t: String) -> String:
	var r := RegEx.new()
	r.compile("\\{([^|{}]*)\\|([^{}]*)\\}")
	var vys := t
	for mt in r.search_all(t):
		vys = vys.replace(mt.get_string(0), mt.get_string(1) if hrdina["zena"] else mt.get_string(2))
	for a in Klavesy.PORADIE:
		vys = vys.replace("{kl:%s}" % a, Klavesy.nazov(a))
	return vys.replace("{N}", hrdina["meno"])


# --- kapitola -----------------------------------------------------------------

var _spustam := false
## Hráč je v rozohranej kapitole (aj v pauze či na obrazovke konca), nie v hlavnom menu.
var v_kapitole := false
var v_dedine := false   # hráč je v dedine Lipovec (medzi kapitolami)


## Krátky záznam do denníka (user://logs/godot.log) – pomáha nájsť, prečo „nejde brať veci“.
func _diag(co: String) -> void:
	var platne := 0
	for c in klik:
		if is_instance_valid(c["uzol"]) and c["uzol"].is_inside_tree():
			platne += 1
	print("DIAG %s v_hre=%s hud=%s menu=%s dlg=%s obr=%s aktivny=%s mys=%d ciel=%s zamok=%s klik=%d/%d spustam=%s" % [co,
		ui.v_hre(), ui.hud.visible, ui.menu.visible, ui._dlg_bezi, ui.obr != null and ui.obr.visible,
		hrac != null and hrac.aktivny, Input.mouse_mode, (ciel["druh"] + ":" + str(ciel.get("id", ciel.get("t", "")))) if ciel else "nic",
		zamok, platne, klik.size(), _spustam])

## Spustí kapitolu. Druhé spustenie počas načítavania (napr. dvojklik na „Pokračovať“)
## sa ignoruje – inak by sa postavili dve miestnosti naraz a nič by sa nedalo zobrať.
func spusti(i: int, s_dialogom := true, stav = null) -> void:
	if _spustam:
		return      # (nič nemeniť: práve sa načítava uložená práca)
	_obrysy.clear()
	hot = [null, null, null, null, null]
	v_batohu = {}
	_hlasene_batoh = {}
	posledna_chyba = []
	_rada_cas = 0
	_stlpy.clear()
	_pred_odchodom()
	_spustam = true
	_spusteni += 1
	var ja := _spusteni
	if siet:
		siet.nova_izba()
	_dom_zo_spolocnej = siet != null and siet.spolu()
	dom_neukladat = false
	_spolocny_subor = ""
	vykon.zaznac()
	if ui._dlg_bezi:
		ui.dialog_zavri()       # kamarát ešte čítal záver predchádzajúcej kapitoly
	if (not v_kapitole or i != kap_i) and not (siet and siet.zapnute()):
		ui.skry_oznam()         # hlásenie z predchádzajúceho domu už neplatí
	await _spusti(i, s_dialogom, stav)
	if ja == _spusteni:
		_spustam = false        # medzitým mohol hráč spustiť inú kapitolu, tá sa ešte načítava


## Názov nad úlohami, v jazyku, ktorý je práve zvolený.
func _meno_izby() -> String:
	return JZ.t(k["name"]) if porucha.is_empty() else "%s · %s" % [JZ.t("Nočná porucha"), JZ.t(str(k["short"]))]


## Posledná zmena sa dopíše na disk ešte zo starej scény a zavrie sa obrazovka zapájania.
func _pred_odchodom() -> void:
	if _ulozit:
		_zapis_stav()
	if ui and ui.obr:
		ui.obr.zrus()
		ui.zavri_okna()


signal izba_stoji      # izba kapitoly je postavená (názov kapitoly sa ešte len ukáže)
var _spusteni := 0


## Počká, kým hráč zavrie pauzu, batoh, mapu alebo fotenie. false = medzitým odišiel do inej scény alebo do hlavného menu,
## to, čo sa malo stať potom, sa už stať nesmie.
func _kym_je_v_hre(izba) -> bool:
	while miestnost == izba and is_instance_valid(izba) and (v_kapitole or v_dedine) \
			and (ui.menu.visible or fotak.zapnuty or ui.obr.visible or (ui.batoh_okno and ui.batoh_okno.visible) or (ui._mapa_okno and ui._mapa_okno.visible)):
		await get_tree().process_frame
	return miestnost == izba and is_instance_valid(izba) and (v_kapitole or v_dedine)


## Staré karty (OpenGL) si program pre povrch chystajú až vtedy, keď ho majú prvý raz nakresliť, a hra na to čaká. Keby prvá snímka
## ukázala všetko naraz, okno by pri prvom spustení dlho neodpovedalo. Za tmou sa preto scéna odkrýva po kúskoch, dopredu aj dozadu.
func _rozkresli(kde: Vector3, natocenie: float, dosahy: Array) -> void:
	if not Miestnost.opengl or DisplayServer.get_name() == "headless" or argy.has("bez_kreslenia"):
		return
	var kam := Camera3D.new()
	kam.fov = 100.0
	add_child(kam)
	var sonda = miestnost.odrazy
	if sonda:
		sonda.visible = false      # odrazy kreslia celú izbu naraz, prídu na rad až po nej
	for uhol in [0.0, PI]:
		kam.global_transform = Transform3D(Basis(Vector3.UP, natocenie + uhol), kde)
		for d in dosahy:
			kam.far = d
			kam.current = true
			await get_tree().process_frame
	if sonda:
		sonda.visible = true
		await get_tree().process_frame
	hrac.kamera.current = true
	kam.queue_free()


func _spusti(i: int, s_dialogom := true, stav = null) -> void:
	_zahod_dedinu_vopred()
	await _nacitaj_za_tmou(ZDROJE_SCEN.kapitola(i, Miestnost.kvalita), JZ.t(str(kapitoly[i].get("short", kapitoly[i]["name"]))))
	v_dedine = false
	if miestnost:
		miestnost.queue_free()
		klik = []      # nič z nej už nie je klikateľné, ani kým sa stavia nová
		ciel = null
		miestnost = null   # nech počas čakania nikto nesiaha na zanikajúcu scénu
		await get_tree().process_frame
	# vlastná kópia kapitoly: zapojenie do série môže zmeniť poradie káblov (ako v pôvodnej hre)
	ocisti_stav(stav)
	if stav != null and (not platny_stav(stav) or int(stav["i"]) != i):
		stav = null   # poškodený, nezlučiteľný alebo z inej kapitoly: kapitola začne odznova
	k = kapitoly[i].duplicate(true)
	porucha = stav.get("porucha", {}) if stav is Dictionary else {}
	if not porucha.is_empty():
		POR.preloz(porucha, kapitoly[i], i)
	kap_i = i
	v_kapitole = true
	zobrate = []
	na_zemi = {}
	zdvihnute = []
	zivoty = 3
	stat = {"kabel": 0.0, "zasahy": 0, "chyby": 0}
	inv = {}
	# od druhej kapitoly má elektrikár skúšačku pri sebe (ako v pôvodnej hre)
	if i > 0:
		inv["tester"] = 1
	metre = {}
	ziskane = {}
	if ui and ui.prve_kroky:
		ui.prve_kroky.zacni()
	sel = null
	namontovane = {}
	klik = []
	svorky = {}
	kable = {}
	_kabel_uzly = {}
	ciel_kabel = null
	_nahlad = null
	_nahlad_kluc = ""
	caka = null
	el = EL.new(self)
	tp = {}
	wg = {}
	wgid = 0
	kryt = {}
	odiz = {}
	rt = {}
	bh = {}
	hlavny = true
	tv = false
	okP = false
	mpN = false
	mpPE = false
	mz = {}
	vyp = {}
	samo.nova_izba()
	_montuje = ""
	_montuje_na = ""
	_moje_montaze = {}
	_moje_veci = {}
	_moje_kable = {}
	svieti = false
	hotovo = false
	svetla = {}
	_posledne_svieti = false   # nová kapitola začína v tme bez „prispôsobenia očí“
	mods = [{"id": "main", "t": "main", "slot": 0, "in": [1, 2, 3], "on": true}]
	var di: Array = k.get("din", [])
	for j in di.size():
		var d: Dictionary = di[j]
		mods.append({"id": "p%d" % j, "t": d["t"], "slot": d["slot"], "in": d["in"].duplicate(), "on": d.get("on", true) != false, "pre": d.get("pre"), "lbl": _stitok_modulu(j), "nin": true})
	P.PR.miesto = str(k.get("short", ""))
	# dom sa stavia cez viac snímok; kým nestojí celý, nikto naň nesiahne (miestnost je null)
	klient = null
	ui.nacitavam(JZ.t(str(k.get("short", k["name"]))))      # tma (a po chvíli názov), aby rozostavaný dom nebolo vidieť
	var nova := Miestnost.new()
	nova.name = "Miestnost"
	nova.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(nova)
	if hrac == null:
		# pri prvom dome ešte niet hráča: s kamerou sa programy karty chystajú priebežne, nie všetky naraz v prvej snímke hotového domu
		var docasna := Camera3D.new()
		docasna.name = "DocasnaKamera"
		docasna.position = Vector3(0, 1.6, 1.8)
		nova.add_child(docasna)
		docasna.current = true
	await nova.postav(k)
	var veci: Array = []
	for it in k.get("items", []):
		veci.append(P.vytvor(it["t"], IT))
		P.TV.zluc(veci[-1])
		await nova.nadych()
	nova.process_mode = Node.PROCESS_MODE_INHERIT
	miestnost = nova
	spotr.nova_izba()
	miestnost.blesk.connect(zv.hrom)
	if k.get("storm", false):
		zv.dazd_zapni(k.get("env") == "garden")
	else:
		zv.dazd_vypni()
	var typy: Array = k.get("furn", []).map(func(f): return f[0])
	if k.get("env") == "garden":
		zv.vietor_zapni(-10.0)
	elif "hay" in typy:
		zv.vietor_zapni(-16.0)
	elif k.get("storm", false):
		zv.vietor_zapni(-22.0)
	else:
		zv.vietor_vypni()
	_predmety(veci)
	for z in miestnost.znacky:
		klik.append({"uzol": z, "druh": "miesto", "m": z.get_meta("montaz")})
	for id in miestnost.kontajnery:
		klik.append({"uzol": miestnost.kontajnery[id]["g"], "druh": "kont", "id": id})
	var pd: Dictionary = k["panel"]
	var pn := K.normala(pd.get("wall", "back"))
	var pp: Vector3 = Miestnost.wpos(pd)
	svorky["panel"] = {"p": pp + Vector3(0, 0.42, 0) + pn * 0.06, "e": pp + Vector3(0, 0.43, 0) + pn * 0.035, "wall": pd.get("wall", "back")}
	klik.append({"uzol": miestnost.get_node("Rozvadzac"), "druh": "svorka", "id": "panel"})
	_panel_3d()
	if not hrac:
		hrac = Hrac.new()
		add_child(hrac)
		hrac.kamera.current = true
		if miestnost.has_node("DocasnaKamera"):
			miestnost.get_node("DocasnaKamera").queue_free()
		if not argy.has("kapitola"):
			pouzi_nastavenia()
		elif argy.has("fps") or argy.has("snimka"):
			_pouzi_vykreslovanie()   # snímky na skúšku: tiene a vyhladzovanie ako v hre
	hrac.kamera.far = 120.0   # izba je malá – ďalej netreba nič kresliť
	TIENE_LISTIA.priprav(miestnost)
	_atlas_tienov()
	await _rozkresli(Vector3(0, 1.6, 1.8), 0.0, [1.0, 2.0, 2.8, 3.6, 4.6, 6.0, 10.0, 120.0])
	_uvolni_neskor()
	await get_tree().process_frame
	_postav_klienta()
	hrac.umiestni(Vector3(0, 0, 1.8), 0.0)
	hrac.umiestni(await _volny_start(Vector3(0, 0, 1.8)), 0.0)
	if ui._nacitavanie:
		ui.nacitavam("")
	ui.zacni_kapitolu(_meno_izby())
	if stav is Dictionary:
		_obnov_stav(stav)
		s_dialogom = false
	if siet and siet.zapnute() and not siet.som_hostitel:
		hrac.umiestni(await _start_vedla(hrac.global_position), hrac.yaw)
	ui.obnov()
	if porucha.is_empty():
		zapis_postup("posledna", i)
	else:
		_izba_uz_hotova()
	_spustam = false   # miestnosť je postavená, ďalšie spustenie už nič nepokazí
	izba_stoji.emit()
	vykon.zaznac()
	var izba = miestnost
	if not argy.has("snimka") and not argy.has("kapitola") and not argy.has("mphost") and not argy.has("mpguest"):
		hrac.aktivny = false      # za čiernym titulkom nevidno, na čo by klikol
		await ui.titulok_kapitoly(i, hlavnych(), JZ.t(str(k.get("short", k.get("name", "")))), je_vedlajsia(i), JZ.t("Nočná porucha") if not porucha.is_empty() else "")
		if not await _kym_je_v_hre(izba):
			return       # počas titulku odišiel cez pauzu do menu
	if s_dialogom:
		hrac.aktivny = false
		var riadky: Array = (PROLOG if i == 0 else []) + _vety(k.get("intro", []))
		if klient and is_instance_valid(klient):
			_pozri_na(klient.hlava_bod(), 1.1)
		await ui.dialog(riadky)
		if miestnost != izba or not v_kapitole:
			return
		if not _tip_dany:
			# ako v pôvodnej hre: po prvom úvode krátka rada k ovládaniu
			_tip_dany = true
			if Klavesy.ovladac:
				ui.oznam(JZ.t("Ľavou páčkou chodíš, pravou sa rozhliadaš. Zameraj krížik na vec a stlač %s. Tlačidlo Start otvorí pauzu.") % Klavesy.nazov("pouzit"), 8.0)
			elif bool(nastavenia.get("mys_pohlad", true)):
				ui.oznam(JZ.t("Pohybom myši sa rozhliadaš, %s %s %s %s chodíš. Zameraj krížik na vec a stlač %s alebo ľavé tlačidlo myši. Esc myš uvoľní a otvorí pauzu.") % [Klavesy.nazov("vpred"), Klavesy.nazov("vlavo"), Klavesy.nazov("vzad"), Klavesy.nazov("vpravo"), Klavesy.nazov("pouzit")], 8.0)
			else:
				ui.oznam(JZ.t("Myš je voľná: klikni na vec, ktorú chceš použiť, a so stlačeným tlačidlom ťahaním sa rozhliadaš. %s %s %s %s chodíš.") % [Klavesy.nazov("vpred"), Klavesy.nazov("vlavo"), Klavesy.nazov("vzad"), Klavesy.nazov("vpravo")], 8.0)
	hrac.aktivny = true
	if stav is Dictionary and not (siet and siet.zapnute()) and not porucha.has("nova"):
		ui.oznam(JZ.t("Pokračuješ tam, kde si skončil{a|}."), 3.6)
	if not argy.has("snimka"):
		zachyt_mys()


var fero = null            # sused Fero pri dome s poruchou (klient.gd), len v dedine
var _fero_volal := false   # už na hráča zakýval


## Pri dome s poruchou postáva sused Fero.
func _postav_fera(d) -> void:
	fero = null
	_fero_volal = false
	if d.porucha_kap < 0 or argy.has("bez_klienta"):
		return
	for dv in d.dvere:
		if int(dv["kap"]) != d.porucha_kap or not is_instance_valid(dv["uzol"]):
			continue
		var uz: Node3D = dv["uzol"]
		var von: Vector3 = dv["spawn"] - uz.global_position
		von.y = 0.0
		if von.length() < 0.5:
			return
		von = von.normalized()
		var bok := von.cross(Vector3.UP).normalized()
		var kl = preload("res://skripty/klient.gd").new()
		d.add_child(kl)
		# bokom od chodníka k dverám, aby nezavadzal
		var kde := _volne_v_dedine(uz.global_position + von * 2.3 + bok * 1.9)
		kde.y = d.zem_y(kde)
		kl.nastav(self, "F" if FERO.je_ucen(int(citaj_postup("fero", 0))) else "f", kde, true)
		kl.name = "Fero"
		fero = kl
		klik.append({"uzol": kl.postava, "druh": "fero"})
		if not ui.riadok_dialogu.is_connected(_riadok_dialogu):
			ui.riadok_dialogu.connect(_riadok_dialogu)
		return


func _meno_fera() -> String:
	return str(CH.get(fero.kto, {}).get("n", "Fero")) if fero and is_instance_valid(fero) else ""


## Keď má Fero čo povedať, na hráča zakýva, len čo príde bližšie.
func _fero_vola() -> void:
	# (kým je na obrazovke iné hlásenie, počká: inak by hneď po príchode prepísal vysvetlenie o červenej značke)
	if _fero_volal or fero == null or not is_instance_valid(fero) or not hrac.aktivny or ui._dlg_bezi or ui.oznam_panel.visible or hrac.global_position.distance_to(fero.global_position) > 8.0:
		return
	_fero_volal = true
	if not FERO.caka(int(citaj_postup("fero", 0)), POR.opravene(citaj_postup("poruchy", {}))):
		return
	preload("res://skripty/postava.gd").ukon(fero.postava, "zamavaj")
	ui.oznam("%s: %s" % [_meno_fera(), JZ.t("Haló! Poď sem na chvíľu.")], 4.0)


## Rozhovor so susedom Ferom: najprv to nové, potom prizná, čo v dome robil.
func _rozhovor_fero() -> void:
	if fero == null or not is_instance_valid(fero) or ui._dlg_bezi or miestnost.porucha_kap < 0:
		return
	var d = miestnost
	_fero_volal = true
	var povedane := int(citaj_postup("fero", 0))
	var nove: bool = FERO.caka(povedane, POR.opravene(citaj_postup("poruchy", {})))
	var riadky: Array = []
	if nove:
		riadky = FERO.rozhovor(povedane)
	else:
		var i: int = d.porucha_kap
		var st = rozohrana_porucha()
		if st == null or int(st["i"]) != i:
			st = POR.vyrob(kapitoly[i], i, int(citaj_postup("poruchy", {}).get("n", 0)))
		if st.is_empty():
			return
		riadky = FERO.stopa(st["porucha"], fero.kto, str(kapitoly[i].get("dedina", "")) == "zvoncek")
	hrac.aktivny = false
	_pozri_na(fero.hlava_bod(), 0.7)
	await ui.dialog(riadky)
	if miestnost != d or not v_dedine:
		return
	if nove:
		zapis_postup("fero", povedane + 1)
		if povedane + 1 == FERO.UCEN_OD:
			ui.oznam(JZ.t("Fero sa stal učňom v dielni majstra Ondreja."), 6.0)
			zv.hraj("pip", -9.0, 1.5)
	hrac.aktivny = true
	if not argy.has("snimka"):
		zachyt_mys()


## Po zákazke vyjde zákazník pred svoj dom a zamáva elektrikárovi na rozlúčku.
func _klient_na_rozlucku(d, kap: int) -> bool:
	var kto := _klient_kapitoly(kapitoly[kap])
	if kto == "":
		return false
	for dv in d.dvere:
		if int(dv["kap"]) != kap or not is_instance_valid(dv["uzol"]):
			continue
		var uz: Node3D = dv["uzol"]
		var von: Vector3 = dv["spawn"] - uz.global_position
		von.y = 0.0
		if von.length() < 0.5:
			return false
		von = von.normalized()
		# stojí na podeste pri dverách – na strane, kam sa neotvára krídlo (podesta je 8 cm vysoko)
		var bok := von.cross(Vector3.UP).normalized()
		if dv["pant"] != null and is_instance_valid(dv["pant"]):
			var od_pantu: Vector3 = uz.global_position - (dv["pant"] as Node3D).global_position
			od_pantu.y = 0.0
			if od_pantu.length() > 0.05:
				bok = od_pantu.normalized()
		var kl = preload("res://skripty/klient.gd").new()
		d.add_child(kl)
		kl.nastav(self, kto, uz.global_position + von * 0.4 + bok * 0.72 + Vector3(0, 0.08 if dv["pant"] != null else 0.0, 0), true)
		kl.rozlucka()
		klient = kl
		# elektrikár stojí o kus ďalej, nech sa nemusia tlačiť
		var dalej: Vector3 = _volne_v_dedine(hrac.global_position + von * 1.0)
		if dalej.distance_to(hrac.global_position + von * 1.0) < 0.3:
			hrac.umiestni(Vector3(dalej.x, hrac.global_position.y, dalej.z), hrac.yaw)
		return true
	return false


## Vety, ktoré sedia k tomu, čo už hráč urobil. Tretia položka riadku je podmienka: {"ak": i} = zákazka i je hotová,
## {"nie": i} = ešte nie je (vedľajšiu úlohu si hráč môže nechať na hocikedy).
func _vety(riadky: Array) -> Array:
	var hv: Dictionary = citaj_postup("hviezdy", {})
	return riadky.filter(func(r):
		var p: Dictionary = r[2] if r.size() > 2 and r[2] is Dictionary else {}
		return (not p.has("ak") or hv.has(str(int(p["ak"])))) and (not p.has("nie") or not hv.has(str(int(p["nie"])))))


## Zákazník kapitoly: prvý z domácich, kto hovorí v úvode (nie majster po telefóne).
func _klient_kapitoly(kap: Dictionary) -> String:
	var KL := preload("res://skripty/klient.gd")
	for r in kap.get("intro", []):
		var kto := str(r[0])
		if KL.VZHLADY.has(kto):
			return kto
	return ""


## Postaví zákazníka do izby (bokom, kde nezavadzia) a zaradí ho medzi veci, na ktoré sa dá kliknúť.
func _postav_klienta() -> void:
	klient = null
	var kto := _klient_kapitoly(k)
	if kto == "" or argy.has("bez_klienta") or miestnost == null:
		return
	klient = preload("res://skripty/klient.gd").new()
	miestnost.add_child(klient)
	klient.nastav(self, kto)
	klik.append({"uzol": klient.postava, "druh": "klient"})
	if not ui.riadok_dialogu.is_connected(_riadok_dialogu):
		ui.riadok_dialogu.connect(_riadok_dialogu)


func _meno_klienta() -> String:
	if klient == null or not is_instance_valid(klient):
		return ""
	return str(CH.get(klient.kto, {}).get("n", ""))


## Riadok dialógu: kto z ľudí v scéne práve hovorí, rozpráva aj ústami a rukami.
func _riadok_dialogu(kto: String, dlzka: int) -> void:
	for q in get_tree().get_nodes_in_group("klienti"):
		if is_instance_valid(q) and not q.is_queued_for_deletion():
			q.hovor(kto == q.kto, dlzka)


## Záverečná oslava po poslednej kapitole príbehu: celý Lipovec na námestí, majster Ondrej
## o barlách, deti zo škôlky, krátky príhovor a potom ohňostroj nad kultúrnym domom.
func _zaverecna_oslava(d) -> void:
	var KL := preload("res://skripty/klient.gd")
	if ui.ciele_dediny:
		ui.ciele_dediny.visible = false      # počas osláv sa nepracuje
	# hráč stojí na námestí a pozerá ku kultúrnemu domu, nad ním bude ohňostroj (lipa a kostol vpravo)
	var P := Vector3(6.0, 0.1, -7.0)
	var yaw := 0.0
	hrac.umiestni(P, yaw)
	hrac.pitch = 0.0
	hrac._otoc()
	var oh = preload("res://skripty/ohnostroj.gd").new()
	oh.name = "Ohnostroj"
	oh.hra = self
	oh.odpal = Rect2(-22.0, -62.0, 34.0, 8.0)
	oh.vyska = Vector2(27.0, 39.0)
	if argy.has("cakaj"):
		oh.max_dt = 0.6   # pomalé skúšobné vykresľovanie: ohňostroj nesmie stáť
	d.add_child(oh)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_instance_valid(oh) or not v_dedine:
		return
	var ondrej = null
	# ľudia v oblúku pred hráčom (uhol od smeru pohľadu v stupňoch, vzdialenosť) – deti a majster vpredu
	for x in [["O", 0.0, 4.2], ["m", -17.0, 4.6], ["d1", 13.0, 3.6], ["d2", -8.0, 3.4], ["d3", 25.0, 3.9],
			["h", -31.0, 5.2], ["a", -44.0, 6.2], ["k", 32.0, 5.5], ["g", 44.0, 6.0], ["p", -22.0, 6.6], ["z", 17.0, 6.3],
			["j", 55.0, 6.9], ["l", -56.0, 6.8]]:
		var smer := Vector3(sin(deg_to_rad(float(x[1]))), 0, -cos(deg_to_rad(float(x[1])))).rotated(Vector3.UP, yaw)
		var poz: Vector3 = _volne_v_dedine(P + smer * float(x[2]))
		var q = KL.new()
		d.add_child(q)
		poz.y = d.zem_y(poz)
		q.nastav(self, str(x[0]), poz, true)
		q.oslava(oh)
		if x[0] == "O":
			ondrej = q
	await get_tree().create_timer(1.2).timeout
	if not is_instance_valid(oh) or not await _kym_je_v_hre(d) or not is_instance_valid(oh):
		return
	if not argy.has("oslava_hned"):
		hrac.aktivny = false
		if ondrej and is_instance_valid(ondrej):
			_pozri_na(ondrej.hlava_bod(), 0.9)
		await ui.dialog([["O", "Tak takto vyzerá dedina, ktorá má {dobrú elektrikárku|dobrého elektrikára}. Celý Lipovec sa ti prišiel poďakovať."],
			["h", "Jožko vždy hovoril: kým má Lipovec svojho elektrikára, nikto tu nebude sedieť potme. A pozri – moje vnúčatá sa už tmy neboja."],
			["p", "A miesto v našom zbore stále platí, {N}. Ľudí, čo sa v noci nezľaknú, nikdy nie je dosť."],
			["O", "Mňa kedysi učil Jožko, teba som učil ja. A raz budeš ty učiť niekoho ďalšieho – tak to v remesle chodí."],
			["O", "Od zajtra visí na dielni nová tabuľka: Ondrej a {N} – elektroinštalácie."],
			["e", "Pred týždňom som sa bál{a|}, že to {sama|sám} nezvládnem. A teraz svieti celá dedina."],
			["m", "A teraz ohňostroj! Lipovec svieti – vďaka tebe, {N}!"]])
		if not is_instance_valid(oh) or not v_dedine:
			return
		hrac.aktivny = true
		if not argy.has("snimka"):
			zachyt_mys()
	oh.spusti()
	_pozri_na(Vector3(2.0, 25.0, -58.0), 1.8)
	ui.oznam(JZ.t("Koniec príbehu. Ďakujeme, že si hral{a|} Elektrikára! V Lipovci môžeš ostať a zákazky si zopakovať."), 9.0)
	await get_tree().create_timer(14.0).timeout
	if is_instance_valid(oh) and v_dedine and ui.ciele_dediny:
		ui.ciele_dediny.obnov()


## Voľné miesto na zemi v dedine blízko bodu p (nie v strome, lavičke či stĺpe) a výška zeme.
func _volne_v_dedine(p: Vector3) -> Vector3:
	var ss := get_viewport().get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var tv := CapsuleShape3D.new()
	tv.radius = 0.32
	tv.height = 1.4
	q.shape = tv
	q.exclude = [hrac.get_rid()]
	for r in [0.0, 0.35, 0.7, 1.1, 1.6]:
		var n := 1 if r == 0.0 else 10
		for i in n:
			var a := TAU * i / n
			var x := p + Vector3(sin(a) * r, 0, cos(a) * r)
			q.transform = Transform3D(Basis(), Vector3(x.x, 1.05, x.z))
			if ss.intersect_shape(q, 1).is_empty():
				var lr := PhysicsRayQueryParameters3D.create(Vector3(x.x, 3.0, x.z), Vector3(x.x, -1.0, x.z))
				lr.exclude = [hrac.get_rid()]
				var hit := ss.intersect_ray(lr)
				x.y = float(hit["position"].y) if not hit.is_empty() else 0.1
				return x
	return p


## Zákazník povie vetu podľa toho, ako ďaleko je práca (alebo niečo svoje).
func _prihovor() -> void:
	if klient == null or not is_instance_valid(klient):
		return
	var veta: String = klient.veta(aktualna_uloha(), Time.get_ticks_msec() / 1000.0 - _cas_zasahu < 25.0)
	if not porucha.is_empty():
		veta = POR.veta(self)
	ui.oznam("%s: %s" % [_meno_klienta(), G(JZ.t(veta))], 5.0)
	klient.hovor(true, veta.length())


## Ktorá úloha kapitoly je na rade (poradie ako v zozname úloh), −1 = všetko hotové.
func aktualna_uloha() -> int:
	var r: Dictionary = potrebne()
	var mam := 0
	var treba := 0
	for x in r:
		treba += r[x]
		mam += mini(int(r[x]), int(ziskane.get(x, 0)))
	var mt: int = namontovane.size() + (el.osadene() if el else 0)
	var MT: int = k.get("mounts", []).size() + (el.treba_osadit() if el else 0)
	var ok: Array = [mam >= treba, tv, okP or not mz.is_empty(), mt >= MT, kable.size() >= k.get("wires", []).size()]
	if el:
		var ds: Array = el.zariadenia()
		ok.append(ds.filter(func(d): return el.hotove(d)).size() == ds.size())
	else:
		ok.append(true)
	ok.append(svieti)
	ok.append(hotovo)
	for j in ok.size():
		if not ok[j]:
			return j
	return -1


## Plynulo otočí pohľad hráča na bod (napr. na tvár zákazníka pri úvode).
func _pozri_na(bod: Vector3, cas := 0.9) -> void:
	if hrac == null or hrac.kamera == null:
		return
	var d: Vector3 = bod - hrac.kamera.global_position
	var y_ciel := atan2(-d.x, -d.z)
	var p_ciel := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.6)
	var y0: float = hrac.yaw
	var dy := wrapf(y_ciel - y0, -PI, PI)
	var p0: float = hrac.pitch
	var tw := create_tween()
	tw.tween_method(func(t: float):
		if hrac == null or not is_instance_valid(hrac):
			return
		var e := t * t * (3.0 - 2.0 * t)
		hrac.yaw = y0 + dy * e
		hrac.pitch = lerpf(p0, p_ciel, e)
		hrac._otoc(), 0.0, 1.0, cas)


## Vedľajšia úloha v dedine (napr. prístrešok na auto) – nie je súčasťou príbehu.
func je_vedlajsia(i: int) -> bool:
	return i >= 0 and i < kapitoly.size() and bool(kapitoly[i].get("vedlajsia", false))


## Počet kapitol príbehu (bez vedľajších úloh).
func hlavnych() -> int:
	var n := 0
	for c in kapitoly:
		if not c.get("vedlajsia", false):
			n += 1
	return n


## Je kapitola/úloha odomknutá? Vedľajšia úloha sa odomkne po hlavnej kapitole („od“).
func odomknuta(i: int, odomk: int) -> bool:
	if je_vedlajsia(i):
		return odomk >= int(kapitoly[i].get("od", 0))
	return i <= odomk


## Dedina Lipovec medzi kapitolami: hráč sa objaví pred dverami domu, z ktorého vyšiel
## (alebo na námestí), a sám si vyberie, do ktorého domu pôjde ďalej.
# Dedina sa stavia vedľa izby, neviditeľná a pozastavená. Keď hráč dokončí kapitolu, začne sa
# skladať po kúskoch na pozadí – kým dočíta hodnotenie a vyjde z dverí, zvyčajne už stojí.
var _dedina_vopred: Dedina = null
var _dedina_kluc := ""


## Čo dedina ukazuje: odomknuté domy, hviezdičky, vedľajšie úlohy.
func _stav_dediny() -> Dictionary:
	var hv: Dictionary = citaj_postup("hviezdy", {})
	var odomk: int = citaj_postup("odomknute", 0)
	if argy.has("dedina_stav"):
		# test: postup bez zápisu (N odomknutých, hotové s rôznym počtom hviezdičiek)
		odomk = int(argy["dedina_stav"])
		hv = {}
		for j in odomk:
			hv[str(j)] = [3, 2, 3, 1][j % 4]
		if argy.has("dedina_hotove"):
			hv = {}
			for j2 in str(argy["dedina_hotove"]).split(",", false):
				hv[j2] = 3
	var vedl := []
	for j in kapitoly.size():
		if je_vedlajsia(j):
			vedl.append({"kap": j, "od": int(kapitoly[j].get("od", 0)), "dedina": str(kapitoly[j].get("dedina", ""))})
	return {"odomknute": odomk, "hviezdy": hv, "vedlajsie": vedl, "porucha": dom_s_poruchou(odomk, hv)}


## V ktorom hotovom dome dnes Fero „dolaďoval“ (−1 = v žiadnom). Kým hráč poruchu neopraví, ostáva v tom istom.
func dom_s_poruchou(odomk: int, hv: Dictionary) -> int:
	if odomk < POR.OD_KAPITOLY or siet and siet.zapnute() or argy.has("bez_poruch"):
		return -1
	var st = rozohrana_porucha()
	if st != null:
		return int(st["i"])
	var p: Dictionary = citaj_postup("poruchy", {})
	var n := int(p.get("n", 0))
	var domy: Array = range(kapitoly.size()).filter(func(i): return hv.has(str(i)) and not POR.hotovy(i).is_empty())
	if n < 3:
		# na začiatok domy s jedným či dvoma obvodmi
		var male: Array = domy.filter(func(i): return kapitoly[i].get("circ", []).size() <= (1 if n == 0 else 2))
		if not male.is_empty():
			domy = male
	return _dom_na_rade(domy, "dom", n, int(p.get("posl", -1)))


## Domy sa striedajú v náhodnom poradí: kým sa niektorý zopakuje, príde na rad každý.
func _dom_na_rade(domy: Array, druh: String, n: int, posledny: int) -> int:
	if domy.is_empty():
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d" % [druh, n / domy.size()])
	var rad: Array = domy.duplicate()
	for i in range(rad.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x = rad[i]
		rad[i] = rad[j]
		rad[j] = x
	var d: int = rad[n % rad.size()]
	return d if d != posledny else rad[(n + 1) % rad.size()]


## Nočná porucha: hráč vojde do hotového domu, v ktorom niečo prestalo fungovať.
func spusti_poruchu(i: int, n := -1, chyb := 0) -> void:
	if _spustam:
		return
	var st = rozohrana_porucha()
	if n < 0 and st != null and int(st["i"]) == i:
		await spusti(i, false, st)   # rozrobená porucha pokračuje
		return
	if n < 0:
		n = int(citaj_postup("poruchy", {}).get("n", 0))
	st = POR.vyrob(kapitoly[i], i, n, chyb)
	if st.is_empty():
		await spusti(i, false)
		return
	st["porucha"]["ucen"] = FERO.je_ucen(int(citaj_postup("fero", 0)))
	await spusti(i, false, st)
	if kap_i != i or not v_kapitole or porucha.is_empty():
		return       # hráč medzitým odišiel
	uloz()
	await _uvod_poruchy()


## Porucha pre dvojicu: vyberie ju a spustí ten, kto hru vytvoril; kamarát dostane ten istý dom s tými istými chybami.
## (kap_i, n) len pri opakovaní tej istej poruchy odznova.
func spusti_poruchu_dvojica(i := -1, n := -1) -> bool:
	if siet.druhy >= 2 and not siet.som_hostitel:
		ui.oznam_vsade(JZ.t("Ďalšiu poruchu spúšťa ten, kto hru vytvoril."), 4.0)
		return false
	if _spustam:
		return false
	if n < 0:
		i = dom_dvojice()
		n = POR.DVOJICA + int(citaj_postup("poruchy", {}).get("dv", 0))
	if i < 0:
		return false
	var st := POR.vyrob(kapitoly[i], i, n)
	if st.is_empty():
		return false
	st["porucha"]["ucen"] = FERO.je_ucen(int(citaj_postup("fero", 0)))
	siet.nastav_hru(i, true)
	await spusti(i, false, st)
	if kap_i != i or not v_kapitole or porucha.is_empty() or miestnost == null or _spustam:
		return false
	if siet.druhy >= 2:
		siet.posli_start(i, {})
	_uvod_poruchy()
	return true


## V ktorom hotovom dome čaká porucha pre dvojicu (−1 = zatiaľ v žiadnom).
func dom_dvojice() -> int:
	if argy.has("bez_poruch") or int(citaj_postup("odomknute", 0)) < POR.OD_KAPITOLY:
		return -1
	var p: Dictionary = citaj_postup("poruchy", {})
	var hv: Dictionary = citaj_postup("hviezdy", {})
	var domy: Array = range(kapitoly.size()).filter(func(i): return hv.has(str(i)) and not POR.hotovy(i).is_empty())
	var velke: Array = domy.filter(func(i): return kapitoly[i].get("circ", []).size() >= 2)   # nech má každý čo hľadať
	if not velke.is_empty():
		domy = velke
	return _dom_na_rade(domy, "dvaja", int(p.get("dv", 0)), int(p.get("dposl", -1)))


## Domáci povie, čo nefunguje. Vo dvojici si to každý prečíta sám, hra zatiaľ nestojí.
func _uvod_poruchy() -> void:
	if porucha.is_empty() or miestnost == null or hotovo:
		return
	if argy.has("porucha") or argy.has("porucha_test"):
		porucha.erase("nova")
		return
	if porucha.has("nova"):
		var izba = miestnost
		if not await _kym_je_v_hre(izba):
			return
		hrac.aktivny = false
		if klient and is_instance_valid(klient):
			_pozri_na(klient.hlava_bod(), 1.1)
		await ui.dialog(POR.uvod(self, porucha, klient.kto if klient and is_instance_valid(klient) else "h"))
		if miestnost != izba:
			return
		porucha.erase("nova")
		hrac.aktivny = true
		if not argy.has("snimka"):
			zachyt_mys()
	ui.oznam(JZ.t("Vezmi skúšačku (%s) a prikladaj ju k prístrojom: ukáže, kam až prúd ide. Prv než niečo otvoríš, vypni istič!") % str(hot.find("tester") + 2), 7.0)


## Kapitola alebo porucha odznova (pauza, úraz).
func odznova() -> bool:
	if porucha.is_empty():
		if not (siet and siet.zapnute()):
			zmaz_stav()
		return await spusti_spolocne(kap_i, false)
	var n := int(porucha["n"])
	if siet and siet.zapnute():
		return await spusti_poruchu_dvojica(kap_i, n)
	zmaz_stav()
	await spusti_poruchu(kap_i, n)
	return true


## Rozohraná hra sa po dokončení zmaže. Vo dvojici sa neukladá, preto tam môže čakať iná, vlastná porucha – tá ostane.
func _zmaz_rozohrane() -> void:
	if siet and siet.spolu() and not porucha.is_empty():
		var st = rozohrana_porucha()
		if st != null and (int(st["i"]) != kap_i or int(st["porucha"].get("n", -1)) != int(porucha.get("n", -1))):
			return
	zmaz_stav()


## Rada prezradila miesto chyby: hviezdičku to stojí oboch, preto sa to dozvie aj kamarát.
func prezradene() -> void:
	porucha["rady"] = int(porucha["rady"]) + 1
	if siet and siet.zapnute():
		siet.posli_poruchu({"rady": porucha["rady"]})


## Čo sa pri spoločnej poruche stalo u kamaráta: prezradené miesto, vypadnutý istič, čas opravy.
func porucha_od_kamarata(d: Dictionary) -> void:
	if porucha.is_empty() or miestnost == null or not v_kapitole:
		return
	var cislo := func(x) -> bool: return (x is int or x is float) and is_finite(float(x)) and float(x) >= 0.0 and float(x) < 1e6
	if cislo.call(d.get("rady")) and int(d["rady"]) > int(porucha["rady"]):
		porucha["rady"] = int(d["rady"])
		ui.oznam((JZ.t("%s si dala prezradiť miesto chyby.") if siet.zena_druheho else JZ.t("%s si dal prezradiť miesto chyby.")) % siet.meno_druheho, 4.0)
	if cislo.call(d.get("cas")):
		porucha["cas"] = float(d["cas"])
		porucha["cas_pevny"] = true   # hostiteľ je hotový; tu sa už ďalej nepočíta
	if d.get("vypadol") is String:
		for c in el.obvody():
			if str(c["id"]) == d["vypadol"]:
				zv.hraj("vypadok", -5.0)
				_iskry_rozvadzaca()
				ui.oznam(JZ.t("%s: istič „%s“ hneď vypadol.") % [siet.meno_druheho, c["n"]], 4.5)


## Dom bol dokončený už predtým: žliabky sú zasadrované, mláky vysušené, v skrinkách nič nechýba.
func _izba_uz_hotova() -> void:
	for kl in _kabel_uzly:
		var t = _kabel_uzly[kl]
		var dr: Node = t.get_node_or_null("Drazka") if is_instance_valid(t) else null
		if dr == null or K.styl(k) != "drazka":
			continue
		dr.set_meta("sadra", true)
		for mi in dr.get_children():
			mi.visible = false
		(t.material_override as ShaderMaterial).set_shader_parameter("odkryte", -1.0)
	_obnov_drazky()
	for kl in get_tree().get_nodes_in_group("kaluz"):
		kl.scale = Vector3.ONE * 0.25
	porucha["ide"] = POR.spotrebice(self).filter(func(d): return POR.funguje(self, d))
	_poruchove_kontrolky()


## Kontrolky na spotrebičoch podľa toho, či k nim naozaj ide prúd; motor po oprave zahučí.
func _poruchove_kontrolky() -> void:
	var rz := POR.rozvod(self)
	var ide: Array = []
	for id in POR.spotrebice(self):
		if not is_instance_valid(namontovane.get(id)):
			continue
		var f := POR.funguje(self, id, rz)
		if f:
			ide.append(id)
		if id in svietidla():
			continue
		_kontrolky(namontovane[id], f)
		if f and not id in porucha.get("ide", []) and el.pristroj(id) == "motor":
			_hukot(namontovane[id], 2.5, 0.5)
	porucha["ide"] = ide


## Skúšačka priložená k prístroju: ukáže, či až sem ide prúd.
func _priloz_skusacku(id: String) -> void:
	_ukon("siahni", svorky[id]["p"])
	porucha["meral"] = int(porucha.get("meral", 0)) + 1
	var t := POR.skusacka(self, id)
	var c = el.obvod_zariadenia(id)
	zv.hraj("pip", -8.0, 1.25 if c != null and POR.zapnuty(self, c) and not POR.bez_fazy(self, id) else 0.8)
	ui.oznam(t, 4.6)
	ui.obnov()


## Je porucha opravená? Všetko zapojené správne, kryty dotiahnuté, ističe držia a každé svetlo svieti.
func _skontroluj_poruchu() -> void:
	if not hlavny or not el.komplet() or not POR.zle(self).is_empty() or not svietidla().all(func(x): return samo.vyskusane(x)) \
			or not el.obvody().all(func(c): return el.zivy(c)):
		return
	hotovo = true
	ui.obnov()
	if klient and is_instance_valid(klient):
		klient.raduj()
	for kk in 4:
		get_tree().create_timer(kk * 0.12).timeout.connect(func(): zv.hraj("pip", -9.0, [1.0, 1.26, 1.5, 2.0][kk]))
	var izba = miestnost
	var p: Dictionary = citaj_postup("poruchy", {}).duplicate()
	var n := int(p.get("n", 0))
	if siet and siet.zapnute() and siet.som_hostitel:
		siet.posli_poruchu({"cas": porucha["cas"]})   # nech je na výsledku u oboch rovnaký čas
	if int(porucha["n"]) >= POR.DVOJICA:
		# spoločné poruchy majú vlastné počítadlo; tá istá (opakovaná odznova) sa započíta len raz
		var ktora := "%s|%d" % [siet.kod if siet else "", int(porucha["n"])]
		if str(p.get("dkto", "")) != ktora:
			p.merge({"dv": int(p.get("dv", 0)) + 1, "dposl": kap_i, "dkto": ktora, "hv": int(p.get("hv", 0)) + hviezdy()}, true)
			zapis_postup("poruchy", p)
		_zmaz_rozohrane()
	elif not argy.has("porucha") and not argy.has("porucha_test"):
		# počíta sa len tá, ktorá je na rade – zopakovaná porucha (reštart po dokončení) nič nepridá
		if int(porucha["n"]) == n:
			p.merge({"n": n + 1, "posl": kap_i, "hv": int(p.get("hv", 0)) + hviezdy()}, true)
			zapis_postup("poruchy", p)
		zmaz_stav()
	await get_tree().create_timer(1.0).timeout
	if argy.has("porucha") or argy.has("porucha_test"):
		print("TEST PORUCHA OPRAVENÁ")
		return
	if not await _kym_je_v_hre(izba):
		return
	_priprav_dedinu()
	hrac.aktivny = false
	await ui.dialog(POR.zaver(porucha, klient.kto if klient and is_instance_valid(klient) else "h"))
	if miestnost != izba or not v_kapitole:
		return
	ui.ukaz_opravenu_poruchu()


## Od čoho závisí, ako dedina vyzerá – ak sa niečo z toho zmenilo, pripravená sa nedá použiť.
func _kluc_dediny(st: Dictionary) -> String:
	return "%s|%d|%s" % [JSON.stringify(st), Miestnost.kvalita, JZ.kod]


func _postav_vedla(st: Dictionary, rozpocet: int) -> void:
	var d := Dedina.new()
	d.name = "DedinaVopred"
	d.set_meta("hra", self)
	d.set_meta("hviezdy", st["hviezdy"])
	d.visible = false
	d.process_mode = Node.PROCESS_MODE_DISABLED
	d.rozpocet = rozpocet
	_dedina_vopred = d
	_dedina_kluc = _kluc_dediny(st)
	add_child(d)
	d.postav(st)


func _zahod_dedinu_vopred() -> void:
	if _dedina_vopred:
		_dedina_vopred.zrus()
	_dedina_vopred = null


## Kapitola je hotová, hráč ide o chvíľu von: začne potichu chystať dedinu.
func _priprav_dedinu() -> void:
	if v_dedine or _spustam or _dedina_vopred or argy.has("bez_pripravy") or siet and siet.zapnute():
		return
	var izba = miestnost
	var treba: Array = ZDROJE_SCEN.dedina(Miestnost.kvalita)
	Miestnost.Z.priprav(treba, false, true)
	var kym := Time.get_ticks_msec() + 30000
	while not Miestnost.Z.pripravene(treba) and Time.get_ticks_msec() < kym:
		await get_tree().create_timer(0.1).timeout
	if miestnost != izba or _spustam or _dedina_vopred or not hotovo:
		return
	_postav_vedla(_stav_dediny(), 4)


## Textúry a modely, ktoré ešte nie sú v pamäti, načítajú vedľajšie vlákna; na obrazovke
## medzitým beží prúd po žilách (hra nezamrzne).
var _nacitava := false
var _zahrieva := false        # pri štarte sa za úvodným obrazom rozbieha kreslenie

func _nacitaj_za_tmou(treba: Array, miesto: String) -> void:
	var Z := Miestnost.Z
	if not Z._odklada() or Z.pripravene(treba):
		return
	_nacitava = true
	ui.nacitavam(miesto)
	Z.priprav(treba)
	var kym := Time.get_ticks_msec() + 60000
	while not Z.pripravene(treba) and Time.get_ticks_msec() < kym:
		await get_tree().process_frame
		# vlákna si občas pýtajú niečo od vykresľovania – odpovede dostanú hneď, nie až v ďalšej snímke
		for i in 8:
			RenderingServer.force_sync()
			OS.delay_msec(1)
		if argy.has("snimka_nacitania") and Time.get_ticks_msec() > kym - 58500:
			get_viewport().get_texture().get_image().save_png(str(argy["snimka_nacitania"]))
			argy.erase("snimka_nacitania")
	_nacitava = false


## Potichu načíta, čo bude treba o chvíľu: v menu miesto, kam vedie „Pokračovať“, v dedine
## najbližší dom. Potom (iba raz) odloží na disk všetko ostatné, aby sa nič nerozbaľovalo za chodu.
var _vopred_cas := 0.0
var _vopred_menu := false
var _vopred_disk := false

func _priprav_vopred(dt: float) -> void:
	_vopred_cas += dt
	if ui.menu.visible and not v_kapitole and not v_dedine and not _spustam and _vopred_menu and Engine.get_process_frames() % 4 == 0:
		Miestnost.Z.dalsi_program()
	if _vopred_cas < 0.7 or _spustam or argy.has("bez_pripravy") or not Miestnost.Z._odklada():
		return
	_vopred_cas = 0.0
	if ui.menu.visible and not v_kapitole and not v_dedine and not _vopred_menu:
		_vopred_menu = true
		var st = nacitaj_stav()
		var posl: int = citaj_postup("posledna", 0)
		if st != null:
			Miestnost.Z.priprav(ZDROJE_SCEN.kapitola(int(st["i"]), Miestnost.kvalita))
		elif int(citaj_postup("odomknute", 0)) > 0:
			Miestnost.Z.priprav(ZDROJE_SCEN.dedina(Miestnost.kvalita))
		else:
			# nový hráč: najprv si upraví postavu, potom ide do prvého domu
			Miestnost.Z.priprav(ui.zdroje_hrdinu() + ZDROJE_SCEN.kapitola(maxi(0, posl), Miestnost.kvalita))
		Miestnost.Z.priprav_programy()
		if not _vopred_disk:
			_vopred_disk = true
			Miestnost.Z.odloz_vsetko(ZDROJE_SCEN.vsetko(Miestnost.kvalita))
	elif v_dedine and miestnost and hrac and "stav_kapitol" in miestnost:
		# najbližší dom, do ktorého sa dá vojsť; na slabšej grafike až keď je hráč naozaj blízko
		var kde: Vector3 = hrac.global_position
		var naj := -1
		var naj_d := 26.0 if Miestnost.kvalita >= 2 else 12.0
		for dv in miestnost.dvere:
			if miestnost.stav_kapitol.get(int(dv["kap"]), "zamknute") == "zamknute":
				continue
			var dd := kde.distance_to(dv["spawn"]) * (1.0 if miestnost.stav_kapitol.get(int(dv["kap"])) == "nova" or int(dv["kap"]) == miestnost.porucha_kap else 2.5)
			if dd < naj_d:
				naj_d = dd
				naj = int(dv["kap"])
		if naj >= 0 and naj != _vopred_dom:
			_vopred_dom = naj
			Miestnost.Z.priprav(ZDROJE_SCEN.kapitola(naj, Miestnost.kvalita), false, true)

var _vopred_dom := -1


## Vráti hotovú dedinu: pripravenú, alebo ju dostavia za zatmenou obrazovkou.
func _ziskaj_dedinu() -> Dedina:
	var st := _stav_dediny()
	if _dedina_vopred and _dedina_kluc != _kluc_dediny(st):
		_zahod_dedinu_vopred()
	if _dedina_vopred == null:
		await _nacitaj_za_tmou(ZDROJE_SCEN.dedina(Miestnost.kvalita), "Lipovec")
		_postav_vedla(st, 0 if not Miestnost.Z._odklada() else 30)
	var d := _dedina_vopred
	if not d.hotova:
		d.rozpocet = 30
		_nacitava = true
		ui.nacitavam("Lipovec")
		while not d.hotova:
			await get_tree().process_frame
		_nacitava = false
	ui.nacitavam("")
	_dedina_vopred = null
	_vopred_dom = -1
	return d


func spusti_dedinu(z_kapitoly := -1, nehotova := false) -> void:
	if _spustam:
		return
	_pred_odchodom()
	_spustam = true
	_spusteni += 1
	if hrac:
		hrac.aktivny = false
	await ui.zatmi(0.35)
	# dedina sa skladá vedľa doterajšej scény (alebo je už poskladaná) a potom sa len vymenia
	var d: Dedina = await _ziskaj_dedinu()
	if miestnost:
		miestnost.queue_free()
		klik = []      # nič z nej už nie je klikateľné, ani kým sa stavia nová
		ciel = null
		miestnost = null
		await get_tree().process_frame
	v_kapitole = false
	v_dedine = true
	hotovo = false
	k = {"name": "Lipovec", "short": "Lipovec"}
	klik = []
	svorky = {}
	kable = {}
	_kabel_uzly = {}
	caka = null
	ciel = null
	ciel_kabel = null
	sel = null
	inv = {}
	metre = {}
	namontovane = {}
	svetla = {}
	_obrysy.clear()
	var po_poruche := not porucha.is_empty()
	porucha = {}
	miestnost = d
	d.name = "Dedina"
	d.visible = true
	d.process_mode = Node.PROCESS_MODE_INHERIT
	for dv in d.dvere:
		klik.append({"uzol": dv["uzol"], "druh": "dom", "kap": dv["kap"]})
	if d.zvonec:
		klik.append({"uzol": d.zvonec, "druh": "zvonec"})
	zv.dazd_vypni()
	zv.vietor_zapni(-24.0)
	if not hrac:
		hrac = Hrac.new()
		add_child(hrac)
		if not argy.has("kapitola") and not argy.has("dedina"):
			pouzi_nastavenia()
		elif argy.has("fps") or argy.has("snimka"):
			_pouzi_vykreslovanie()
	hrac.kamera.far = 260.0   # za kopcami na obzore už nič nie je
	_atlas_tienov()
	_zvon_cakaj = 3 if d.zvon_ide else 0
	_zvon_dalsi = _zvon_cas + 2.5
	_uvolni_neskor()
	var kde: Array = d.pred_dverami(z_kapitoly) if z_kapitoly >= 0 else [Vector3(12.5, 0, -2.2), 0.0]
	hrac.umiestni(kde[0], kde[1])
	hrac.pitch = -0.05
	hrac._otoc()
	klient = null
	var maval := false
	# po poslednej kapitole príbehu: záverečná oslava na námestí (inak zákazník máva pred domom)
	var oslava: bool = z_kapitoly >= 0 and z_kapitoly == hlavnych() - 1 and not argy.has("bez_klienta") and not po_poruche and not nehotova
	if z_kapitoly >= 0 and z_kapitoly < kapitoly.size() and not argy.has("bez_klienta") and not oslava and not nehotova:
		maval = _klient_na_rozlucku(d, z_kapitoly)
	if not oslava:
		_postav_fera(d)
	if hrac.ruky:
		hrac.ruky.drz(null, IT)
	# prvá snímka novej dediny trvá dlhšie: odohrá sa ešte za tmou, aby sa potom rozjasnila plynulo
	await _rozkresli(kde[0] + Vector3(0, 1.6, 0), float(kde[1]), [4.0, 8.0, 12.0, 17.0, 23.0, 30.0, 40.0, 55.0, 80.0, 120.0, 260.0])
	for i in 2:
		await get_tree().process_frame
	ui.zacni_dedinu()
	ui.obnov()
	ui.rozjasni(0.7)
	_spustam = false
	vykon.zaznac()
	hrac.aktivny = true
	if not argy.has("snimka"):
		zachyt_mys()
	if oslava:
		_zaverecna_oslava(d)
	elif nehotova:
		ui.oznam(JZ.t("Rozrobená práca na teba počká: %s.") % JZ.t(str(kapitoly[z_kapitoly]["short"])), 4.5)
	elif not bool(citaj_postup("dedina_videna", false)):
		zapis_postup("dedina_videna", true)
		ui.oznam(JZ.t("Vitaj v Lipovci! Domy so žltou značkou čakajú na elektrikára. Mapa je na klávese %s.") % Klavesy.nazov("mapa"), 6.5)
	elif d.porucha_kap >= 0 and not bool(citaj_postup("fero_videny", false)):
		zapis_postup("fero_videny", true)
		ui.oznam(JZ.t("Sused Fero dolaďoval zapojenie a niečo prestalo fungovať: %s. Dom má červenú značku.") % JZ.t(str(kapitoly[d.porucha_kap]["short"])), 8.0)
	elif maval and klient:
		ui.oznam(JZ.t("%s ti máva na rozlúčku.") % _meno_klienta(), 4.5)
	elif d.porucha_kap >= 0 and not d.stav_kapitol.values().has("nova"):
		ui.oznam(JZ.t("Lipovec. V dome s červenou značkou čaká porucha. Mapa je na klávese %s.") % Klavesy.nazov("mapa"), 4.0)
	elif not d.stav_kapitol.values().has("nova"):
		ui.oznam(JZ.t("Lipovec svieti, všetky zákazky máš hotové. Do domov so zelenou značkou môžeš vojsť znova."), 5.0)
	else:
		ui.oznam(JZ.t("Lipovec. Vyber si dom so žltou značkou – alebo sa pozri na mapu (%s).") % Klavesy.nazov("mapa"), 4.0)


## Po dokončení zákazky: koniec kapitoly sa zavrie a hráč môže vyjsť dverami von do dediny.
func ukaz_vychod() -> void:
	ui.menu.visible = false
	ui.hud.visible = true
	if miestnost == null or miestnost.vychod == null:
		spusti_dedinu(kap_i)
		return
	var uz := false
	for c in klik:
		if c["druh"] == "vychod":
			uz = true
	if not uz:
		klik.append({"uzol": miestnost.vychod, "druh": "vychod"})
		# zelená značka nad dverami (ako na domoch v dedine)
		var zn := MeshInstance3D.new()
		zn.name = "ZnackaVychodu"
		var pm := SphereMesh.new()
		pm.radius = 0.1
		pm.height = 0.3
		pm.radial_segments = 4
		pm.rings = 2
		zn.mesh = pm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.23, 0.83, 0.35)
		mt.emission_enabled = true
		mt.emission = Color(0.23, 0.83, 0.35)
		mt.emission_energy_multiplier = 2.5
		zn.material_override = mt
		zn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		miestnost.vychod.add_child(zn)
		zn.position = Vector3(0, 2.45, 0.25)
		var tw := zn.create_tween().set_loops()
		tw.tween_property(zn, "position:y", 2.55, 0.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(zn, "position:y", 2.45, 0.8).set_trans(Tween.TRANS_SINE)
	hrac.aktivny = true
	zachyt_mys()
	var hv: Dictionary = citaj_postup("hviezdy", {})
	var dalsi := range(kapitoly.size()).any(func(i): return not hv.has(str(i)))
	ui.oznam(JZ.t("Hotovo! Dvere sú otvorené – vyjdi von do dediny a vyber si ďalší dom.") if dalsi else JZ.t("Hotovo! Dvere sú otvorené – vyjdi von do dediny."), 4.5)


## Hráč otvorí dvere izby a vyjde do dediny (pred dvere domu, kde práve robil).
func _vyjdi_von() -> void:
	if zamok or miestnost == null or miestnost.vychod_pant == null:
		return
	zamok = true
	hrac.aktivny = false
	zv.hraj("otvor", -6.0, 0.85)
	var tw := create_tween()
	tw.tween_property(miestnost.vychod_pant, "rotation:y", -1.75, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var izba = miestnost
	await get_tree().create_timer(0.75).timeout
	zamok = false
	if await _kym_je_v_hre(izba):
		await spusti_dedinu(kap_i)


## Po prechode do inej scény (dom ↔ dedina) sa z pamäte uvoľnia textúry, ktoré nová scéna
## nepoužíva – v pamäti nie je naraz dedina aj izba.
func _uvolni_neskor() -> void:
	for f in 3:
		await get_tree().process_frame
	var pred := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	if miestnost:
		var t0 := Time.get_ticks_usec()
		var prib: int = Miestnost.Z.podrz_programy(miestnost)
		if argy.has("cas_prechodov"):
			print("TEST PRECH   druhy povrchov: +%d, spolu %d (%.1f ms)" % [prib, Miestnost.Z._drzane.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	preload("res://skripty/polia.gd").uprac()
	var n := Miestnost.Z.uvolni_nepouzite()
	if argy.has("pamat_test"):
		await get_tree().process_frame
		await get_tree().process_frame
		print("TEST PAMAT uvoľnené=%d textúry pred=%.1f MB po=%.1f MB" % [n, pred, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])


## Automatické rozlíšenie: keď grafická karta nestíha 60 snímok za sekundu, hra plynulo
## zníži rozlíšenie 3D obrazu (FSR ho doostrí); keď má rezervu, rozlíšenie vráti.
var _dyn_mierka := 1.0
var _dyn_cas := 0.0
var _dyn_suma := 0.0
var _dyn_n := 0
var _dyn_dobre := 0


func _dynamicke_rozlisenie(dt: float) -> void:
	if not bool(nastavenia.get("auto_mierka", true)) or argy.has("snimka") or argy.has("film"):
		return
	if Engine.get_write_movie_path() != "":
		return   # natáčanie videa: plné rozlíšenie, aj keď jedna snímka trvá dlho
	var vp := get_viewport()
	if vp.disable_3d:
		return   # menu, zapájanie: izba sa nekreslí, z toho sa o rýchlosti karty nedá nič zistiť
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	if gpu <= 0.0:
		return
	_dyn_suma += gpu
	_dyn_n += 1
	_dyn_cas += dt
	if _dyn_cas < 0.8:
		return
	var priemer: float = _dyn_suma / float(maxi(1, _dyn_n))
	_dyn_suma = 0.0
	_dyn_n = 0
	_dyn_cas = 0.0
	var najviac := clampf(float(nastavenia.get("mierka3d", 1.0)), 0.5, 1.0)
	var ultra := Miestnost.kvalita >= 3
	# Ultra chce najlepší obraz: rozlíšenie ide dole až pod ~40 snímok/s a nie pod 75 %
	var hranica := 25.0 if ultra else 17.0
	var najmenej := 0.75 if ultra else 0.55
	var nova := _dyn_mierka
	if priemer > hranica:
		# nestíha: menšie rozlíšenie (pri veľkom sekaní väčší krok)
		nova = maxf(najmenej, _dyn_mierka - (0.1 if priemer > hranica * 1.5 else 0.05))
		_dyn_dobre = 0
	elif priemer < hranica * 0.62 and _dyn_mierka < najviac - 0.001:
		_dyn_dobre += 1
		if _dyn_dobre >= 3:
			nova = minf(najviac, _dyn_mierka + 0.05)
			_dyn_dobre = 0
	else:
		_dyn_dobre = 0
	if absf(nova - _dyn_mierka) > 0.001:
		_dyn_mierka = nova
		vp.scaling_3d_scale = nova
		if Miestnost.kvalita < 3:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if nova < 0.99 and not Miestnost.opengl else Viewport.SCALING_3D_MODE_BILINEAR


## Kostolné hodiny v dedine odbíjajú štvrťhodiny (1 až 4 údery); po príchode do dediny
## zvon trikrát udrie – na privítanie.
var _zvon_cas := 0.0
var _zvon_uder := 0
var _zvon_cakaj := 0
var _zvon_dalsi := 0.0
const ZVONICA := Vector3(19.5, 12.0, -27.0)


func _zvon_dediny(dt: float) -> void:
	if not v_dedine or zv == null or hrac == null:
		return
	_zvon_cas += dt
	if miestnost == null or not miestnost.get("zvon_ide"):
		return      # zvon na veži čaká na opravu
	if _zvon_cakaj > 0:
		if _zvon_cas >= _zvon_dalsi:
			_zvon_cakaj -= 1
			_zvon_dalsi = _zvon_cas + 2.7
			zv.zvon(hrac.global_position.distance_to(ZVONICA))
	elif _zvon_cas >= _zvon_dalsi + 95.0:
		_zvon_uder += 1
		_zvon_cakaj = 1 + _zvon_uder % 4
		_zvon_dalsi = _zvon_cas


## Vstup do domu v dedine = spustenie jeho kapitoly.
func _vojdi(i: int) -> void:
	if not v_dedine or miestnost == null or zamok:
		return
	if miestnost.stav_kapitol.get(i, "zamknute") == "zamknute":
		ui.oznam(JZ.t("Tu je zatiaľ zamknuté. Najprv dokonči predchádzajúce zákazky."), 3.2)
		return
	var je_porucha: bool = i == miestnost.porucha_kap
	if vybera_hostitel(je_porucha):
		return
	if je_porucha and siet and siet.zapnute() and siet.druhy >= 2 and not siet.druhy_porucha:
		ui.oznam(JZ.t("%s má staršiu verziu hry, v ktorej sa nočné poruchy nedajú hrať spolu. Najprv ju treba aktualizovať v hlavnom menu.") % siet.meno_druheho, 8.0)
		return
	zamok = true
	hrac.aktivny = false
	miestnost.otvor_dvere(i)
	zv.hraj("otvor", -6.0, 0.9)
	var d = miestnost
	await get_tree().create_timer(0.5).timeout
	if not await _kym_je_v_hre(d):
		zamok = false
		return
	await ui.zatmi(0.4)
	zamok = false
	if not await _kym_je_v_hre(d):
		ui.rozjasni(0.2)
		return
	var ide: bool
	if je_porucha and siet and siet.zapnute() and siet.druhy >= 2:
		ide = await spusti_poruchu_dvojica(i, POR.DVOJICA + int(citaj_postup("poruchy", {}).get("dv", 0)))
	elif je_porucha:
		spusti_poruchu(i)
		ide = true
	else:
		ide = await vstup(i)
	if not ide and miestnost == d and v_dedine and not ui.menu.visible:
		ui.rozjasni(0.2)      # (kým sa stmievalo, zmenila sa hra vo dvojici) ostáva sa stáť pred domom
		hrac.aktivny = true


## Hráč príde do domu: rozrobená práca pokračuje, kde skončila, inak sa začína od úvodu.
func vstup(i: int, s_dialogom := true) -> bool:
	if siet and siet.zapnute():
		if siet.druhy >= 2:
			return await spusti_spolocne(i, s_dialogom)      # aj cez kartu kapitoly či dvere v dedine ide kamarát so mnou
		if siet.som_hostitel:
			siet.nastav_hru(i, false)      # na kamaráta sa ešte čaká: izba aj zoznam hier ukazujú novú kapitolu
	var st = null if siet and siet.zapnute() else nacitaj_stav(i)
	await spusti(i, s_dialogom and st == null, st)
	return true


## „Pokračovať“ v hlavnom menu. Kým sú spojení dvaja, nepokračuje sa vo vlastnej rozrobenej práci, tá počká.
func pokracuj(i: int, je_porucha: bool) -> void:
	if siet and siet.zapnute() and siet.druhy >= 2:
		await vstup(i)
	else:
		await spusti(i, false, rozohrana_porucha() if je_porucha else nacitaj_stav(i))


## Z rozrobenej práce von do dediny (z pauzy). Všetko počká uložené.
func odist_do_dediny() -> void:
	_zapis_stav()
	ui.menu.visible = false
	spusti_dedinu(kap_i, true)


## Rýchly presun z mapy: hráč sa ocitne pred dverami vybraného domu.
func presun_k_domu(i: int) -> void:
	if not v_dedine or miestnost == null:
		return
	var d = miestnost
	hrac.aktivny = false
	await ui.zatmi(0.25)
	if miestnost != d or not v_dedine:
		ui.rozjasni(0.2)
		return       # medzitým odišiel z dediny
	var kde: Array = d.pred_dverami(i)
	# postaví sa kúsok od dverí a pozerá na ne
	hrac.umiestni(kde[0], float(kde[1]) + PI)
	hrac.pitch = 0.0
	hrac._otoc()
	await get_tree().process_frame
	ui.rozjasni(0.35)
	if miestnost != d or not v_dedine or ui.menu.visible:
		return
	hrac.aktivny = true
	zachyt_mys()


## Predmet v nádobe leží spodkom na dne: v debne na drevitej vlne, v šuflíku na dne,
## v kufríku na polici vedľa klieští; čo je na kufrík priveľké, leží naprieč na jeho okrajoch.
func _uloz_na_dno(o: Node3D, c: Dictionary) -> void:
	if IT[o.get_meta("info")["t"]].get("cable", 0) and c["druh"] != "tool":
		o.rotation.x = -PI / 2.0      # kotúč leží štítkom hore: postojačky by prešiel cez zavreté veko
	var bb := AABB()
	var prvy := true
	var do_nadoby: Transform3D = (c["slot"] as Node3D).global_transform.affine_inverse()
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var a: AABB = (do_nadoby * mi.global_transform) * mi.get_aabb()
		bb = a if prvy else bb.merge(a)
		prvy = false
	if prvy:
		return
	var stred := Vector2(bb.get_center().x, bb.get_center().z)
	var miesto := Vector3(0, 0.36, 0.0)          # debna: vrch drevitej vlny
	match c["druh"]:
		"cab":
			miesto = Vector3(0, 0.659, 0.05)       # dno šuflíka
		"tool":
			if bb.size.x <= 0.13 and bb.size.z <= 0.19:
				miesto = Vector3(0.213 - bb.size.x / 2.0, 0.105, 0.0)   # voľná priehradka na polici vpravo
			else:
				miesto = Vector3(0, 0.178, 0.0)          # priveľké: naprieč na okrajoch
	o.position += Vector3(miesto.x - stred.x, miesto.y - bb.position.y, miesto.z - stred.y)


func _predmety(veci: Array) -> void:
	for pi in k.get("items", []).size():
		var it: Dictionary = k["items"][pi]
		var o: Node3D = veci[pi]
		o.set_meta("info", {"t": it["t"], "extra": it.get("extra"), "idx": pi, "m": it.get("m")})
		if it.has("in"):
			var c: Dictionary = miestnost.kontajnery[it["in"]]
			c["slot"].add_child(o)
			o.position = c["pos"]
			_uloz_na_dno(o, c)
			o.visible = false
			c["predmet"] = o
		else:
			miestnost.add_child(o)
			var a: Array = it["at"]
			o.position = Vector3(a[0], a[1], a[2])
			if float(a[1]) < 0.1 and _obrys_spocitaj(o).position.y < 0.03:
				_tien_pod(o)
			klik.append({"uzol": o, "druh": "predmet", "t": it["t"], "extra": it.get("extra")})
	for d in k.get("decoys", []):
		var o := preload("res://skripty/nalezy.gd").postav(kap_i, d["t"])
		P.TV.zluc(o)
		miestnost.add_child(o)
		o.position = Vector3(d["at"][0], d["at"][1], d["at"][2])
		klik.append({"uzol": o, "druh": "navnada", "nalez": d})


## Mäkký tieň v mieste dotyku so zemou (bez neho sa zdá, že cievka či motor visia nad podlahou).
## Nie je dieťaťom predmetu, aby sa nezväčšil jeho obrys; zmizne spolu s ním.
func _tien_pod(o: Node3D) -> void:
	var bb := _obrys_spocitaj(o)
	if bb.size.y < 0.05 or maxf(bb.size.x, bb.size.z) > 1.6:
		return
	if _tien_mat == null:
		var gt := GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var gg := Gradient.new()
		gg.set_color(0, Color(0, 0, 0, 0.78))
		gg.set_color(1, Color(0, 0, 0, 0))
		gg.add_point(0.45, Color(0, 0, 0, 0.42))
		gt.gradient = gg
		_tien_mat = StandardMaterial3D.new()
		_tien_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tien_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tien_mat.albedo_texture = gt
	var pm := PlaneMesh.new()
	# kotúč sa zeme dotýka len úzkym pásikom, tieň je preto užší ako predmet
	var guly := bb.size.y > 0.25 and bb.size.x < 0.4 and bb.size.z < 0.4
	pm.size = Vector2(bb.size.x * (0.85 if guly else 1.25), bb.size.z * 1.35)
	var mi := MeshInstance3D.new()
	mi.name = "Tien"
	mi.mesh = pm
	mi.material_override = _tien_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	miestnost.add_child(mi)
	mi.global_position = Vector3(bb.get_center().x, 0.0065, bb.get_center().z)
	o.set_meta("tien", mi)
	o.tree_exiting.connect(func():
		if is_instance_valid(mi) and not mi.is_queued_for_deletion():
			mi.queue_free())


var _tien_mat: StandardMaterial3D


func potrebne() -> Dictionary:
	var r := {}
	if not porucha.is_empty():
		return r   # v hotovom dome nič nechýba
	for it in k.get("items", []):
		if not it.get("extra"):
			r[it["t"]] = r.get(it["t"], 0) + 1
	return r


# --- mierenie a akcie ---------------------------------------------------------------

var _obrysy := {}

## Spodný rad ako v pôvodnej hre: ruka + 5 políčok; ostatné veci sú v batohu (kláves B).
const HOT_N := 5
var hot: Array = [null, null, null, null, null]
var _hlasene_batoh := {}
var _tip_dany := false   # rada k ovládaniu sa ukáže raz za spustenie hry
var posledna_chyba: Array = []   # chyby z posledného výpadku (lastErr v pôvodnej hre)
var v_batohu := {}   # veci, ktoré hráč sám dal do batohu (nevyťahujú sa samé do radu)


## Myš zachytená (rozhliadanie pohybom myši) alebo voľná – podľa nastavenia, ako v pôvodnej hre.
var _klik_od := Vector2.INF


func zachyt_mys() -> void:
	var voli: bool = ui != null and ui.treba_kurzor()   # otvorená obrazovka: bez kurzora by sa na nej nedalo klikať
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if bool(nastavenia.get("mys_pohlad", true)) and not voli else Input.MOUSE_MODE_VISIBLE


func sync_hot() -> void:
	for i in HOT_N:
		if hot[i] != null and not inv.has(hot[i]):
			hot[i] = null
	for t in v_batohu.keys():
		if not inv.has(t):
			v_batohu.erase(t)
	# vec v ruke musí byť v rade
	if sel != null and inv.has(sel) and not (sel in hot):
		v_batohu.erase(sel)
		var volne := hot.find(null)
		if volne < 0:
			volne = HOT_N - 1
			v_batohu[hot[volne]] = true
		hot[volne] = sel
	for t in inv:
		if t in hot or v_batohu.has(t):
			continue
		var volne := hot.find(null)
		if volne < 0:
			# rad je plný: vec ostane v batohu a hráč sa to dozvie (ako v pôvodnej hre);
			# keď sa v rade uvoľní miesto, sama sa doň vráti
			if IT.has(t) and ui and not _spustam and not _hlasene_batoh.has(t):
				_hlasene_batoh[t] = true
				var nm: String = IT[t]["n"]
				_oznam_neskor(3.3, JZ.t("%s je v batohu – spodný rad je plný. Otvor batoh (%s alebo tlačidlo Batoh).") % [nm, Klavesy.nazov("batoh")], 4.2)
			continue
		hot[volne] = t


func batoh() -> Array:
	return inv.keys().filter(func(t): return not (t in hot))


## Presun veci: do políčka i spodného radu (vymení sa s tým, čo tam bolo) alebo do batohu (i = -1).
func presun(t: String, i: int) -> void:
	var od := hot.find(t)
	if i < 0:
		if od >= 0:
			hot[od] = null
		v_batohu[t] = true
		if sel == t:
			sel = null
	else:
		var pred = hot[i]
		if od >= 0:
			hot[od] = pred
		elif pred != null:
			v_batohu[pred] = true
			if sel == pred:
				sel = null
		hot[i] = t
		v_batohu.erase(t)
	zv.hraj("cvak", -16.0, 1.4)
	uloz()
	ui.obnov()


## Obrys sa pamätá krátku chvíľu (počítať ho každú snímku pre každú vec spomaľovalo hru).
func obrys(n: Node3D) -> AABB:
	var kl := n.get_instance_id()
	var teraz := Time.get_ticks_msec()
	var z = _obrysy.get(kl)
	if z != null and teraz - int(z[0]) < 400 and z[1] == n.global_transform:
		return z[2]
	var bb := _obrys_spocitaj(n)
	_obrysy[kl] = [teraz, n.global_transform, bb]
	return bb


func _obrys_spocitaj(n: Node3D) -> AABB:
	if n.has_meta("mh"):
		return MHP.obrys(n)
	var bb := AABB()
	var prvy := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		bb = b if prvy else bb.merge(b)
		prvy = false
	return bb


var _tah_kabel: MeshInstance3D
var _tah_konce := []


## Kábel, ktorý ťaháš za sebou: od miesta, kde si začal, do ruky, prevesený (ako v pôvodnej hre).
func _kabel_za_sebou() -> void:
	var ma := caka != null and svorky.has(caka) and hrac != null and miestnost != null
	if not ma:
		if is_instance_valid(_tah_kabel):
			_tah_kabel.queue_free()
		_tah_kabel = null
		return
	var A: Vector3 = svorky[caka]["p"]
	var B: Vector3 = hrac.ruky.koniec_kabla() if hrac.ruky and is_instance_valid(hrac.ruky) else hrac.kamera.to_global(Vector3(0.2, -0.26, -0.5))
	var M: Vector3 = (A + B) * 0.5
	M.y -= min(0.7, A.distance_to(B) * 0.18)
	if not is_instance_valid(_tah_kabel):
		_tah_kabel = MeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = preload("res://shadery/kabel_tah.gdshader")
		m.set_shader_parameter("farba", Z_farba(IT.get(sel, {}).get("col", 0xcccccc)) if sel != null else Color(0.8, 0.8, 0.8))
		_tah_kabel.mesh = K.rovna_trubica()
		_tah_kabel.material_override = m
		_tah_konce = []
		miestnost.add_child(_tah_kabel)
	if _tah_konce == [A, B]:
		return
	_tah_konce = [A, B]
	var mt: ShaderMaterial = _tah_kabel.material_override
	mt.set_shader_parameter("a", A)
	mt.set_shader_parameter("m", M)
	mt.set_shader_parameter("b", B)
	_tah_kabel.custom_aabb = AABB(A, Vector3.ZERO).expand(M).expand(B).grow(0.03)


var _texty_snimka := 0


## Test: prejde viditeľné nápisy a tlačidlá a nahlási tie, ktoré ostali po slovensky.
var _hlasene_sk := {}


func _skontroluj_texty() -> void:
	for n in get_tree().root.find_children("*", "Control", true, false):
		if not n.is_visible_in_tree():
			continue
		var tx := ""
		if n is RichTextLabel:
			tx = n.get_parsed_text()
		elif n is Label or n is Button:
			tx = n.text
			if n.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED:
				var povodny_tx := tx
				tx = String(n.tr(tx))
				if JZ.kod == "sk" and tx != povodny_tx and not _hlasene_sk.has(povodny_tx):
					# v slovenčine nesmie Godot nič „preložiť“ (napr. náhradným jazykom)
					_hlasene_sk[povodny_tx] = true
					print("TEST TEXT v slovenčine preložené: ", povodny_tx, " → ", tx)
		elif n is LineEdit:
			tx = n.placeholder_text
		if tx != "" and JZ.kod != "sk":
			JZ.hlas(tx, "na obrazovke (" + str(n.get_path()).get_file() + ")")
		if tx != "" and argy.has("pretec") and (n is Label or n is Button):
			_skontroluj_pretek(n, tx)
	if argy.has("pretec"):
		_skontroluj_polohy()


## Test: tlačidlá mimo obrazovky, tlačidlá cez seba a nápisy odrezané panelom, v ktorom sú (na výšku aj na šírku).
func _skontroluj_polohy() -> void:
	var vp := get_viewport().get_visible_rect()
	var tl: Array = []
	for n in get_tree().root.find_children("*", "Control", true, false):
		if not n.is_visible_in_tree() or n.modulate.a < 0.05 or n.size.x < 2 or n.size.y < 2:
			continue
		if not (n is BaseButton or n is Label or n is Slider or n is LineEdit or n is RichTextLabel):
			continue
		var r: Rect2 = n.get_global_rect()
		var posuv := false
		var orez := Rect2(-1e6, -1e6, 2e6, 2e6)
		var pr = n.get_parent()
		while pr is Control:
			if pr is ScrollContainer or pr.is_queued_for_deletion():      # (práve sa vymieňa za nový obsah)
				posuv = true
				break
			if pr.clip_contents:
				orez = orez.intersection(pr.get_global_rect())
			pr = pr.get_parent()
		if posuv:
			continue
		var txt: String = str(n.get("text")) if n.get("text") != null else ""
		var kto: String = "%s „%s“ %s v okne %s" % [str(n.get_path()).right(70), txt.replace("\n", " ").left(50), r, vp.size]
		var zle := ""
		if r.position.x < -2 or r.position.y < -2 or r.end.x > vp.size.x + 2 or r.end.y > vp.size.y + 2:
			zle = "trčí z obrazovky"
		elif not orez.grow(2.0).encloses(r) and (n is BaseButton or txt != ""):
			zle = "odrezané panelom"
		if zle != "" and not (n is Label and txt == ""):
			var kl: String = JZ.kod + zle + txt + str(n.name)
			if not _pretek_hlasene.has(kl):
				_pretek_hlasene[kl] = true
				print("TEST PRETEK [%s] %s: %s" % [JZ.kod, zle, kto])
		if n is BaseButton and n.mouse_filter == Control.MOUSE_FILTER_STOP:
			for q in tl:
				var spolu: Rect2 = r.intersection(q[0])
				if spolu.get_area() > 0.25 * minf(r.get_area(), q[0].get_area()) and not q[2].is_ancestor_of(n) and not n.is_ancestor_of(q[2]):
					var kl2: String = "cez" + kto.left(120) + str(q[1]).left(120)
					if not _pretek_hlasene.has(kl2):
						_pretek_hlasene[kl2] = true
						print("TEST PRETEK [%s] tlačidlá cez seba: %s | %s" % [JZ.kod, kto, q[1]])
			tl.append([r, kto, n])


var _pretek_hlasene := {}


## Test: nápis alebo tlačidlo, do ktorého sa text nezmestí, alebo ktoré trčí z obrazovky.
func _skontroluj_pretek(n: Control, tx: String) -> void:
	var r := n.get_global_rect()
	var vp := get_viewport().get_visible_rect()
	var zle := ""
	if r.size.x > 4 and (r.position.x < -2 or r.end.x > vp.size.x + 2 or r.end.y > vp.size.y + 2 or r.position.y < -2):
		zle = "mimo obrazovky"
	var f: Font = n.get_theme_font("font")
	var fs: int = n.get_theme_font_size("font_size")
	if f != null and zle == "":
		var riadky := tx.split("\n")
		var najsirsi := 0.0
		for rd in riadky:
			najsirsi = max(najsirsi, f.get_string_size(rd, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		var mieste := n.size.x
		if n is Button:
			var sb: StyleBox = n.get_theme_stylebox("normal")
			if sb:
				mieste -= sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
			if n.icon:
				mieste -= n.icon.get_width() + n.get_theme_constant("h_separation")
			if (n.clip_text or n.autowrap_mode == TextServer.AUTOWRAP_OFF) and najsirsi > mieste + 2:
				zle = "text sa nezmestí do tlačidla (%d > %d px)" % [najsirsi, mieste]
		elif n is Label and n.autowrap_mode == TextServer.AUTOWRAP_OFF and (n.clip_text or n.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING) and najsirsi > mieste + 2:
			zle = "text je orezaný (%d > %d px)" % [najsirsi, mieste]
	if zle != "":
		var kl := JZ.kod + "|" + tx
		if not _pretek_hlasene.has(kl):
			_pretek_hlasene[kl] = true
			print("TEST PRETEK [%s] %s: „%s“" % [JZ.kod, zle, tx.replace("\n", " ⏎ ").substr(0, 90)])


func _process(_dt: float) -> void:
	Miestnost.Z.uprac()
	Miestnost.Z.hra_sa = not _spustam and miestnost != null and ui.v_hre()
	_dynamicke_rozlisenie(_dt)
	_zvon_dediny(_dt)
	if JZ.zber:
		_texty_snimka += 1
		if _texty_snimka % 20 == 0:
			_skontroluj_texty()
	_menu_pohyb(_dt)
	_priprav_vopred(_dt)
	samo.krok(_dt)
	if v_dedine and fero != null:
		_fero_vola()
	_ukaz_cakajuce(_dt)
	_skus_zapisat_znova(_dt)
	if not porucha.is_empty() and not hotovo and not porucha.has("cas_pevny") and (ui.v_hre() or siet.zapnute() and siet.druhy >= 2):
		porucha["cas"] = float(porucha["cas"]) + minf(_dt, 1.0)      # keď počítač medzitým spal, čas opravy nebeží
	for id in namontovane:
		var dv = namontovane[id]
		if not is_instance_valid(dv):
			continue
		# ventilátor sa roztáča asi sekundu a po vypnutí ešte chvíľu dobieha
		var toci: bool = dv.get_meta("toci", false)
		var ot: float = dv.get_meta("otacky", 0.0)
		if not toci and ot <= 0.0:
			continue
		ot = move_toward(ot, 25.0 if toci else 0.0, _dt * (22.0 if toci else 8.0))
		dv.set_meta("otacky", ot)
		for v in dv.find_children("Vrtula", "", true, false):
			v.rotation.z += _dt * ot
			var rozmaz: MeshInstance3D = v.get_node_or_null("Rozmaz")
			if rozmaz and rozmaz.material_override is StandardMaterial3D:
				# pri plných otáčkach lopatky splynú do priesvitného kotúča
				rozmaz.visible = ot > 5.0
				rozmaz.material_override.albedo_color.a = 0.5 * clampf((ot - 5.0) / 20.0, 0.0, 1.0)
	_kabel_za_sebou()
	if hrac and hrac.ruky:
		hrac.ruky.drz(sel, IT)
	if not (ui.v_hre() and miestnost and hrac):
		return
	var kam: Camera3D = hrac.kamera
	var od: Vector3 = kam.global_position
	var smer: Vector3 = -kam.global_transform.basis.z
	var volna := _volna_mys()
	if volna:
		# voľná myš: mieri sa tým, na čo ukazuje kurzor (ako ťuknutie v pôvodnej hre)
		var mp := get_viewport().get_mouse_position()
		od = kam.project_ray_origin(mp)
		smer = kam.project_ray_normal(mp)
	ciel = _luc(od, smer, 2.4)
	if ciel != null and _dxz(ciel) > DOSAH:
		ciel = null
	if _test_ciel != null:
		ciel = _test_ciel
	ciel_kabel = _luc_kabel(od, smer, 3.0) if ciel == null else null
	if ciel == null and ciel_kabel == null and not volna:
		# ako v pôvodnej hre: keď krížik nemieri na nič, ponúkne sa najbližšia vec do 1,1 m
		var bd := 1.1
		var hp: Vector3 = hrac.global_position
		for c in klik:
			if not is_instance_valid(c["uzol"]) or not c["uzol"].is_visible_in_tree():
				continue
			var u: Node3D = c["uzol"]
			if c["druh"] == "kont" and miestnost.kontajnery[c["id"]]["otvoreny"]:
				continue
			if c["druh"] in ["klient", "fero", "zvonec"]:
				continue   # zákazníkovi sa prihovára (a pri dverách zvoní) len zameraním
			var up: Vector3 = obrys(u).get_center()
			var dxz := Vector2(up.x - hp.x, up.z - hp.z).length()
			# len to, čo hráč naozaj vidí: vec za chrbtom alebo pod nohami mimo obrazu sa neponúka
			if dxz < bd and kam.is_position_in_frustum(up):
				bd = dxz
				ciel = c
	_obnov_duchov()
	if ciel != null:
		_zvyrazni(ciel["uzol"] if ciel["druh"] == "predmet" else null)
	else:
		_zvyrazni(_kabel_uzly.get(ciel_kabel) if ciel_kabel != null and is_instance_valid(_kabel_uzly.get(ciel_kabel)) else null)
	ui.vyzva(_text_vyzvy())


const DOSAH := 1.85   # REACH + 0,35 z pôvodnej hry (vodorovná vzdialenosť hráča od veci)

var _duch_mat: StandardMaterial3D
var _duch_t := 0.0


## Priesvitný „duch“ prístroja na voľnom mieste: ukáže sa, keď naň hráč mieri
## alebo keď drží v ruke presne ten prístroj (vtedy vidno všetky miesta, kam patrí).
func _obnov_duchov() -> void:
	if miestnost == null:
		return
	_duch_t += get_process_delta_time()
	var drzi_pristroj := false
	for z in miestnost.znacky:
		if not is_instance_valid(z):
			continue
		var m: Dictionary = z.get_meta("montaz")
		var chcem: bool = (ciel != null and ciel["druh"] == "miesto" and ciel["uzol"] == z) or (sel != null and sel == m["acc"])
		var g = z.get_node_or_null("Duch")
		if chcem and g == null:
			g = _postav_ducha(m)
			z.add_child(g)
		if g != null:
			g.visible = chcem
		drzi_pristroj = drzi_pristroj or chcem
	_obnov_nahlad_kabla()
	if (drzi_pristroj or _nahlad != null) and _duch_mat:
		_duch_mat.albedo_color.a = 0.32 + 0.12 * sin(_duch_t * 4.0)


var _nahlad: MeshInstance3D = null
var _nahlad_body := PackedVector3Array()
var _test_ciel = null   # len pre snímky: podrží zameraný cieľ, keď kamera odstúpi
var _nahlad_kluc := ""
var _nahlad_dlzka := 0.0


## Náhľad trasy: keď ťaháš kábel a mieriš na prístroj, kam tento kábel patrí,
## priesvitne sa ukáže, kade po stenách povedie (rovnaká trasa, aká sa potom natiahne).
func _obnov_nahlad_kabla() -> void:
	var w = null
	if caka != null and je_kabel(sel) and ciel != null and ciel["druh"] == "svorka" and ciel["id"] != caka and svorky.has(caka) and svorky.has(ciel["id"]):
		var b: String = ciel["id"]
		for x in k.get("wires", []):
			if (x[0] == caka and x[1] == b) or (x[0] == b and x[1] == caka):
				w = x
		if w == null:
			var r = _flex_najdi(caka, b)
			if r != null:
				w = r[1]
		if w != null and (w[2] != sel or kable.has(w[0] + "|" + w[1])):
			w = null
	var kl := "" if w == null else "%s|%s|%d" % [w[0], w[1], kable.size()]
	if kl == _nahlad_kluc and (kl == "" or is_instance_valid(_nahlad)):
		return
	_nahlad_kluc = kl
	if is_instance_valid(_nahlad):
		_nahlad.queue_free()
	_nahlad = null
	_nahlad_dlzka = 0.0
	if w == null:
		return
	var body := K.najlepsia_trasa(svorky[w[0]], svorky[w[1]], k, kable.values())
	_nahlad_body = body
	_nahlad_dlzka = K.dlzka(body)
	_nahlad = K.trubica(body, Color.WHITE, 0.011)
	_nahlad.material_override = _duch_material()
	_nahlad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	miestnost.add_child(_nahlad)


func _duch_material() -> StandardMaterial3D:
	if _duch_mat == null:
		_duch_mat = StandardMaterial3D.new()
		_duch_mat.albedo_color = Color(0.3, 0.62, 1.0, 0.3)   # sýtejšia modrá: vidno ju aj na svetlej stene
		_duch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_duch_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_duch_mat.cull_mode = BaseMaterial3D.CULL_BACK
	return _duch_mat


## Metre s desatinnou čiarkou (4,2).
func _m(x: float) -> String:
	return ("%.1f" % x).replace(".", "," if JZ.kod != "en" else ".")


func _postav_ducha(m: Dictionary) -> Node3D:
	_duch_material()
	var g: Node3D = P.namontuj(m["acc"], IT)
	g.name = "Duch"
	if _na_povrchu(m):
		_na_povrch(g, m["acc"])
	for l in g.find_children("*", "Light3D", true, false):
		l.queue_free()
	for c in g.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()
	var geo: Array = g.find_children("*", "GeometryInstance3D", true, false)
	if g is GeometryInstance3D:
		geo.append(g)
	for gi in geo:
		gi.material_override = _duch_mat
		gi.material_overlay = null
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


## Na ktorý natiahnutý kábel mieri lúč: najbližší úsek trasy, ktorý lúč minie o menej ako 6 cm.
func _luc_kabel(od: Vector3, smer: Vector3, dlzka: float):
	# Vo zväzku vedú káble pár centimetrov od seba: rozhoduje, ktorý je lúču najbližšie,
	# pri rovnakej vzdialenosti ten bližší k hráčovi.
	var vys = null
	var naj := INF
	var kon := od + smer * dlzka
	for kl in kable:
		var b: PackedVector3Array = kable[kl]
		for i in range(b.size() - 1):
			var pp := Geometry3D.get_closest_points_between_segments(od, kon, b[i], b[i + 1])
			var bok: float = pp[0].distance_to(pp[1])
			if bok < 0.06:
				var skore: float = bok + 0.01 * od.distance_to(pp[0])
				if skore < naj:
					naj = skore
					vys = kl
	return vys


## Popis zameraného kábla: druh, odkiaľ (bližšie k rozvádzaču) a kam vedie, a ktorý obvod napája.
func popis_kabla(kl: String) -> String:
	var w = null
	for x in k.get("wires", []):
		if EL.kluc(x) == kl:
			w = x
	if w == null:
		return ""
	var hl := {"panel": 0}
	var fronta: Array = ["panel"]
	while not fronta.is_empty():
		var x = fronta.pop_front()
		for v in k["wires"]:
			for i in 2:
				if v[i] == x and not hl.has(v[1 - i]):
					hl[v[1 - i]] = hl[x] + 1
					fronta.append(v[1 - i])
	var a: String = w[0]
	var b: String = w[1]
	if int(hl.get(b, 99)) < int(hl.get(a, 99)):
		var t := a
		a = b
		b = t
	var txt := JZ.t("Kábel %s: %s → %s") % [IT[w[2]]["s"], nazov(a), nazov(b)]
	var ob = el.obvod_zariadenia(b)
	if ob != null and el.pristroj(b) != "box":
		txt += JZ.t(" · obvod „%s“") % ob["n"]
	return txt


func _volna_mys() -> bool:
	return Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not bool(nastavenia.get("mys_pohlad", true)) and not Klavesy.ovladac


func _dxz(c: Dictionary) -> float:
	var up: Vector3 = obrys(c["uzol"]).get_center()
	var hp: Vector3 = hrac.global_position
	return Vector2(up.x - hp.x, up.z - hp.z).length()


## Prvá klikateľná vec na lúči do vzdialenosti `naj` (veci majú prednosť pred tým, na čom ležia).
func _luc(od: Vector3, smer: Vector3, naj: float):
	var vys = null
	for c in klik:
		if not is_instance_valid(c["uzol"]) or not c["uzol"].is_visible_in_tree():
			continue      # vec, ktorá medzitým zanikla
		var u: Node3D = c["uzol"]
		# Otvorená debna/krabica sa už nedá použiť – nesmie zakrývať vec, čo leží v nej.
		if c["druh"] == "kont" and miestnost.kontajnery[c["id"]]["otvoreny"]:
			continue
		var bb := obrys(u).grow(0.12 if c["druh"] in ["miesto", "predmet", "navnada", "svorka", "zvonec"] else 0.03)
		var bod = bb.intersects_ray(od, smer)
		if bod == null:
			continue
		var d := od.distance_to(bod)
		if c["druh"] == "predmet":
			d -= 0.35   # veci majú prednosť pred tým, na čom/v čom ležia
		if d < naj:
			naj = d
			vys = c
	return vys


## Meno veci do hlásenia „Podíď bližšie“ (ako label() v pôvodnej hre).
func _meno_ciela(c: Dictionary) -> String:
	match c["druh"]:
		"vychod":
			return JZ.t("Dvere")
		"dom":
			return JZ.t(str(kapitoly[int(c["kap"])]["short"]))
		"predmet":
			return IT[c["t"]]["s"]
		"navnada":
			return JZ.t("Predmet")
		"klient":
			return _meno_klienta()
		"fero":
			return _meno_fera()
		"zvonec":
			return JZ.t("Zvonček")
		"kont":
			var dr: String = miestnost.kontajnery[c["id"]]["druh"]
			return JZ.t(preload("res://skripty/nadoby.gd").meno(k)) if dr == "crate" else (JZ.t("Kufrík") if dr == "tool" else JZ.t("Skrinka"))
		"miesto":
			return JZ.t("Miesto: ") + nazov(str(c["m"].get("id", ""))) if c["m"].has("id") else JZ.t("Miesto: ") + IT[c["m"]["acc"]]["s"]
		"svorka":
			return nazov(c["id"])
	return ""


## Klik voľnou myšou: keď kurzor ukazuje na vec, ktorá je ďaleko, hra povie „Podíď bližšie“.
func _klik_mysou() -> void:
	if ciel == null and hrac and hrac.kamera:
		var kam: Camera3D = hrac.kamera
		var mp := get_viewport().get_mouse_position()
		var c = _luc(kam.project_ray_origin(mp), kam.project_ray_normal(mp), 6.0)
		if c != null and _dxz(c) > DOSAH:
			ui.oznam(JZ.t("Podíď bližšie: %s.") % _meno_ciela(c))
			return
	pouzi()


var _zvyr_uzol = null
var _zvyr_mat: ShaderMaterial


## Mierený predmet dostane jemný pulzujúci žltý okraj, aby bol v tme lepšie vidieť.
func _zvyrazni(u) -> void:
	if u == _zvyr_uzol:
		return
	if _zvyr_uzol != null and is_instance_valid(_zvyr_uzol):
		for mi in _zvyr_uzol.find_children("*", "GeometryInstance3D", true, false):
			mi.material_overlay = null
		if _zvyr_uzol is GeometryInstance3D:
			_zvyr_uzol.material_overlay = null
	_zvyr_uzol = u
	if u == null:
		return
	if _zvyr_mat == null:
		_zvyr_mat = ShaderMaterial.new()
		_zvyr_mat.shader = preload("res://shadery/zvyraznenie.gdshader")
	for mi in u.find_children("*", "GeometryInstance3D", true, false):
		if not mi is Label3D:
			mi.material_overlay = _zvyr_mat
	if u is GeometryInstance3D:
		u.material_overlay = _zvyr_mat


func _text_vyzvy() -> String:
	if ciel == null:
		if caka != null and je_kabel(sel):
			return JZ.t("Ťaháš kábel %s z: %s – zameraj prístroj, kam ho dotiahneš.") % [IT[sel]["s"], nazov(caka)]
		return popis_kabla(ciel_kabel) if ciel_kabel != null else ""
	match ciel["druh"]:
		"vychod":
			return _kl() + JZ.t(" – vyjsť von do dediny")
		"dom":
			var ki: int = ciel["kap"]
			var meno_k := "%d · %s" % [ki + 1, JZ.t(str(kapitoly[ki]["short"]))]
			if ki == miestnost.porucha_kap:
				return _kl() + JZ.t(" – pozrieť sa na poruchu: ") + JZ.t(str(kapitoly[ki]["short"]))
			if rozohrana(ki) and not (siet and siet.zapnute()):
				return _kl() + JZ.t(" – pokračovať v práci: ") + (JZ.t(str(kapitoly[ki]["short"])) if je_vedlajsia(ki) else meno_k)
			if je_vedlajsia(ki):
				match miestnost.stav_kapitol.get(ki, "zamknute"):
					"zamknute":
						return JZ.t("Vedľajšia úloha – odomkne sa po kapitole %d") % int(kapitoly[ki].get("od", 0))
					"hotovo":
						return _kl() + JZ.t(" – urobiť znova: ") + JZ.t(str(kapitoly[ki]["short"]))
				return _kl() + JZ.t(" – pustiť sa do práce: ") + JZ.t(str(kapitoly[ki]["short"]))
			match miestnost.stav_kapitol.get(ki, "zamknute"):
				"zamknute":
					return JZ.t("Zamknuté – najprv dokonči predchádzajúce zákazky")
				"hotovo":
					return _kl() + JZ.t(" – vojsť znova: ") + meno_k
			return _kl() + JZ.t(" – vojsť: ") + meno_k
		"predmet":
			return _kl() + JZ.t(" – zobrať: ") + IT[ciel["t"]]["n"]
		"navnada":
			return _kl() + JZ.t(" – pozrieť")
		"klient":
			return _kl() + JZ.t(" – prihovoriť sa: ") + _meno_klienta()
		"fero":
			return _kl() + JZ.t(" – prihovoriť sa: ") + _meno_fera()
		"zvonec":
			return _kl() + JZ.t(" – zazvoniť")
		"kont":
			var c: Dictionary = miestnost.kontajnery[ciel["id"]]
			return "" if c["otvoreny"] else _kl() + JZ.t(" – otvoriť")
		"svorka":
			var meno := nazov(ciel["id"])
			if not je_kabel(sel):
				if ciel["id"] == "panel":
					return _kl() + JZ.t(" – rozvádzač")
				if not porucha.is_empty() and sel == "tester" and POR.zapnuty(self, el.obvod_zariadenia(ciel["id"])):
					return _kl() + JZ.t(" – priložiť skúšačku: ") + meno
				if el.je_vypinac(ciel["id"]) and svieti and (porucha.is_empty() or POR.zapnuty(self, el.obvod_zariadenia(ciel["id"]))):
					return _kl() + samo.vyzva(ciel["id"])
				if not el.zily(ciel["id"]).is_empty():
					return _kl() + (JZ.t(" – zapojiť žily: ") if porucha.is_empty() else JZ.t(" – otvoriť") + ": ") + meno
			if je_kabel(sel):
				if caka == ciel["id"]:
					return _kl() + JZ.t(" – zrušiť ťahanie kábla")
				if caka != null and _nahlad != null:
					var zost: float = metre.get(sel, 0.0)
					# posledný kotúč v dome vystačí vždy (pozri _svorka), vtedy hráča neposielaj hľadať ďalší
					if zost < _nahlad_dlzka and _iny_kotuc(sel):
						return JZ.t("%s – sem treba %s m kábla, máš len %s m. Hľadaj ďalší kotúč.") % [meno, _m(_nahlad_dlzka), _m(zost)]
					if zost < _nahlad_dlzka and _kamarat_ma_kabel(sel, _nahlad_dlzka):
						return JZ.t("Kábla je málo. Kamarát ho má na svojom kotúči ešte dosť, tento nech natiahne on.")
					return _kl() + JZ.t(" – dotiahnuť kábel sem: %s (%s m)") % [meno, _m(_nahlad_dlzka)]
				return (_kl() + JZ.t(" – dotiahnuť kábel sem: ") if caka != null else _kl() + JZ.t(" – začať ťahať kábel z: ")) + meno
			return meno
		"miesto":
			var m: Dictionary = ciel["m"]
			# pri viacerých rovnakých prístrojoch je v mene číslo (Zásuvka 1 pri pódiu)
			var kde := nazov(str(m.get("id", "")))
			if sel == m["acc"]:
				return _kl() + JZ.t(" – namontovať sem: ") + kde
			if kde == IT[m["acc"]]["s"] or kde == IT[m["acc"]]["n"]:
				return JZ.t("Sem patrí: ") + IT[m["acc"]]["n"]   # jediný taký prístroj – stačí názov veci
			return JZ.t("Sem patrí: %s (%s)") % [kde, IT[m["acc"]]["n"]]
	return ""


## Úkon rúk hráča (v hre pre dvoch ho kamarát uvidí aj na postave).
func _ukon(druh: String, kam = null, lavou = null) -> void:
	if hrac and hrac.ruky:
		hrac.ruky.akcia(druh, kam, lavou)
	if siet and siet.zapnute():
		siet.posli_ukon(druh)


func pouzi() -> void:
	if ciel == null or zamok:
		return
	if ciel.has("uzol") and not is_instance_valid(ciel["uzol"]):
		ciel = null   # vec medzitým zmizla (napr. ju zobral kamarát)
		return
	match ciel["druh"]:
		"vychod":
			_vyjdi_von()
		"dom":
			_vojdi(int(ciel["kap"]))
		"predmet":
			_zober(ciel)
		"navnada":
			_ukon("siahni", ciel["uzol"].global_position)
			ui.oznam(ciel["nalez"]["msg"])
		"kont":
			var kc: Dictionary = miestnost.kontajnery[ciel["id"]]
			if kc["otvoreny"] and is_instance_valid(kc.get("g")):
				_ukon("siahni", kc["g"].global_position)
			_otvor(kc)
		"miesto":
			_montuj(ciel["m"])
		"svorka":
			_svorka(ciel["id"])
		"klient":
			_prihovor()
		"fero":
			_rozhovor_fero()
		"zvonec":
			_ukon("siahni", ciel["uzol"].global_position)
			samo.zazvon_vonku(ciel["uzol"])


func je_kabel(t) -> bool:
	return t != null and IT.get(t, {}).get("cable", 0) == 1


func nazov(id: String) -> String:
	if id == "panel":
		return JZ.t("Rozvádzač")
	for m in k.get("mounts", []):
		if m["id"] == id:
			return m.get("n", id)
	return id


func kabel_hlaska(t: String, w: Array = []) -> String:
	var druhy: Array = w.slice(0, 2).map(func(x): return el.pristroj(x) if x != "panel" else "panel")
	if "tlac" in druhy:
		return JZ.t("Na tlačidlo ťahaj kábel CYKY-O 3×1,5 ako na vypínač. Potrebuješ hnedú a čiernu žilu.")
	if "styk" in druhy and "motor" in druhy:
		return JZ.t("Zo skrinky do motora ťahaj kábel 5×2,5. Ide tadiaľ taký istý prúd ako prívodom.")
	if "gong" in druhy:
		return JZ.t("Gong potrebuje fázu aj nulák: ťahaj k nemu kábel CYKY 3×1,5.")
	if "pir" in druhy:
		return JZ.t("Snímač má vlastnú elektroniku. Ťahaj k nemu aj od neho kábel CYKY 3×1,5 – fázu, nulák aj ochranný vodič.")
	match t:
		"c25":
			return JZ.t("Na zásuvky a bojler je 1,5 mm² málo, kábel by sa prehrieval. Treba 3×2,5.")
		"c525":
			return JZ.t("Trojfázový spotrebič potrebuje päť žíl: kábel 5×2,5.")
		"c15o":
			return JZ.t("Na vypínač ťahaj kábel CYKY-O 3×1,5. Potrebuješ hnedú a čiernu žilu, ochranný vodič vypínač nemá.")
	return JZ.t("Na svetlo patrí kábel CYKY 3×1,5 s ochranným vodičom.")


func _svorka(id: String) -> void:
	if not svorky.has(id):
		return   # prístroj tu ešte nie je namontovaný
	if not je_kabel(sel):
		if id == "panel":
			ui.obr.otvor_panel()
			return
		# pod prúdom sa skúšačkou meria, po vypnutí ističa sa prístroj otvára ako holou rukou
		if not porucha.is_empty() and sel == "tester" and POR.zapnuty(self, el.obvod_zariadenia(id)):
			_priloz_skusacku(id)
			return
		# pri poruche sa vypínač prepína, kým je pod prúdom; po vypnutí ističa sa otvorí
		if el.je_vypinac(id) and svieti and (el.hotove(id) if porucha.is_empty() else POR.zapnuty(self, el.obvod_zariadenia(id))):
			# prst stlačí vypínač – svetlo cvakne, keď sa ho dotkne
			_ukon("vypinac", svorky[id]["p"])
			var izba: int = miestnost.get_instance_id()
			get_tree().create_timer(0.13).timeout.connect(func():
				if is_instance_valid(miestnost) and miestnost.get_instance_id() == izba and svieti and el.je_vypinac(id) and (el.hotove(id) or not porucha.is_empty()):
					prepni_vypinac(id))
			return
		if el.zily(id).is_empty():
			_ukon("siahni", svorky[id]["p"])
			var mam: bool = inv.keys().any(func(t): return IT.has(t) and IT[t].get("cable", 0))
			ui.oznam((JZ.t("%s. Najprv sem natiahni kábel: vyber ho v inventári.") if mam else JZ.t("%s. Najprv sem treba natiahnuť kábel. Pohľadaj ho.")) % nazov(id))
			return
		if el.pristroj(id) == "box" and not inv.has("wago"):
			ui.oznam(JZ.t("V krabici budeš spájať žily svorkami WAGO. Najprv ich nájdi."))
			return
		if not porucha.is_empty() and el.zivy(el.obvod_zariadenia(id)) and not porucha.has("varovany"):
			# hotový dom je pod prúdom: prvý raz stačí varovanie
			porucha["varovany"] = true
			ui.oznam(JZ.t("Pozor, tu je prúd! Najprv vypni istič obvodu „%s“ a over skúšačkou. Nabudúce by si dostal{a|} ranu.") % el.obvod_zariadenia(id)["n"], 5.5)
			return
		if not el.bezpecny(el.obvod_zariadenia(id)):
			return
		if id in porucha.get("povolene", []):
			# Fero nechal skrutky na poslednom závite: kryt ostane hráčovi v ruke
			porucha["povolene"].erase(id)
			el.kryt(id)["st"] = "off"
			el.kryt(id)["s"] = el.kryt(id)["s"].map(func(_v): return 0)
			zv.hraj("kryt", -8.0, 1.1)
			ui.oznam(JZ.t("%s: kryt držal len na poslednom závite. Tu niekto bol!") % nazov(id), 3.6)
		ui.obr.otvor_zapojenie(id)
		return
	if caka == null:
		caka = id
		_ukon("kabel_chyt", svorky[id]["p"])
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
		w = _flex_kabel(a, id)
	if w == null:
		ui.oznam(JZ.t("Spoj %s – %s tu nedáva zmysel. Pozri schému v úlohách.") % [nazov(a), nazov(id)], 3.6)
		return
	var kluc: String = w[0] + "|" + w[1]
	if kable.has(kluc):
		ui.oznam(JZ.t("Tento kábel je už natiahnutý."))
		return
	if w[2] != sel:
		ui.oznam(kabel_hlaska(w[2], w), 4.0)
		return
	if not el.bezpecny(el.obvod_kabla(w)):
		return
	var body := K.najlepsia_trasa(svorky[w[0]], svorky[w[1]], k, kable.values())
	var dl := K.dlzka(body)
	if metre.get(sel, 0.0) < dl:
		if _iny_kotuc(sel):
			ui.oznam(JZ.t("Kábla je málo. Hľadaj ďalší kotúč."))
			return
		if _kamarat_ma_kabel(sel, dl):
			ui.oznam(JZ.t("Kábla je málo. Kamarát ho má na svojom kotúči ešte dosť, tento nech natiahne on."), 4.5)
			return
		metre[sel] = dl      # posledný kotúč v dome: vyjde naozaj len tak-tak, inak by sa kapitola nedala dokončiť
	metre[sel] -= dl
	stat["kabel"] += dl
	zv.hraj("kabel", -4.0)
	_ukon("kabel", svorky[id]["p"])
	if hrac and hrac.ruky:
		hrac.ruky.toc_kotuc(0.5 + dl * 0.1)
	_moje_kable[kluc] = [sel, dl]
	_poloz_kabel(kluc, body, sel, true)
	ui.oznam(JZ.t("Natiahnuté: %s m kábla %s.") % [String.num(dl, 1).replace(".", "," if JZ.kod != "en" else "."), IT[sel]["s"]])
	ui.obnov()


func _kamarat_ma_kabel(t: String, dl: float) -> bool:
	return siet != null and siet.zapnute() and float(siet.stav_druheho.get("metre", {}).get(t, 0.0)) >= dl and int(siet.stav_druheho.get("inv", {}).get(t, 0)) > 0


## Je ešte niekde v dome (aj v zatvorenej debne alebo zahodený na zemi) ďalší kotúč tohto kábla?
func _iny_kotuc(t: String) -> bool:
	for i in k.get("items", []).size():
		if k["items"][i]["t"] == t and not i in zobrate:
			return true
	return na_zemi.values().any(func(q): return str(q.get("t")) == t)


# --- rozvádzač, istenie, svetlo ------------------------------------------------------

## Hra s kamarátom: zapnutím tohto ističa by prúd išiel do prístroja, ktorý kamarát práve zapája.
func _kamarat_ma_ruky_vnutri(id: String) -> bool:
	if siet == null or not siet.zapnute() or siet.druhy < 2 or siet.druhy_pri == "":
		return false
	if siet.druhy_pri == "panel":
		return id == "main" and not hlavny
	var ob = el.obvod_zariadenia(siet.druhy_pri)
	var m = el.modul_obvodu(ob) if ob != null else null
	if m == null:
		return false
	return (id == "main" and not hlavny and m["on"]) or (id == str(m["id"]) and hlavny and not m["on"])


func prepni_istic(id: String) -> void:
	if id == "main" and not hlavny and el.kryt("panel")["st"] != "on":
		ui.oznam(JZ.t("Najprv priskrutkuj kryt rozvádzača, až potom zapni hlavný vypínač."))
		return
	if _kamarat_ma_ruky_vnutri(id):
		ui.oznam(JZ.t("%s práve zapája: %s. Počkaj, kým skončí, až potom pusti prúd.") % [siet.meno_druheho, nazov(siet.druhy_pri)], 4.5)
		return
	zv.hraj("istic", -2.0)
	if id == "main":
		hlavny = not hlavny
		if hlavny:
			mz = {}
			okP = false
			mpN = false
			mpPE = false
			ui.oznam(JZ.t("Hlavný vypínač zapnutý."))
		else:
			ui.oznam(JZ.t("Hlavný vypínač vypnutý. Celý rozvádzač za ním je bez napätia, ale prívod hore ostáva živý. Over to skúšačkou."), 4.6)
	else:
		var m = el.modul(id)
		m["on"] = not m["on"]
		var lab: String = EL.znacka(m["t"])
		if m["on"]:
			for kk in mz.keys():
				if kk.begins_with(id + "|"):
					mz.erase(kk)
			ui.oznam(JZ.t("%s na pozícii %d zapnutý.") % [lab, m["slot"] + 1])
		else:
			ui.oznam(JZ.t("%s na pozícii %d vypnutý. Teraz over skúšačkou, že je bez napätia.") % [lab, m["slot"] + 1], 4.2)
	miestnost.panel_stav(hlavny)
	_panel_3d()
	uloz()
	var r: String = el.vyhodnot()
	if r == "fin":
		ui.obr.zavri()
		finale()
	_aktualizuj_svetla()
	ui.obnov()
	if not porucha.is_empty() and r == "fin" and not hotovo:
		ui.oznam(_co_skusit(true) if POR.ma_ine(self) else JZ.t("Ističe držia a všetko je zapojené. Ešte rozsvieť všetky svetlá vypínačmi."), 5.0)


## Hodnotenie kapitoly: 3 hviezdy, mínus jedna za zásah prúdom a jedna za chybu v zapojení.
func hviezdy() -> int:
	var h := 3
	if int(stat.get("zasahy", 0)) > 0:
		h -= 1
	if int(stat.get("chyby", 0) if porucha.is_empty() else porucha["rady"]) > 0:
		h -= 1   # pri poruche je skúšobné zapnutie v poriadku, hviezdičku stojí prezradené miesto chyby
	return max(1, h)


func zasah() -> void:
	if zivoty <= 0:
		return      # už leží na zemi, úraz sa o chvíľu ukáže; ďalšia rana by ho ohlásila dvakrát
	zv.hraj("zasah", -2.0)
	_cas_zasahu = Time.get_ticks_msec() / 1000.0
	if klient and is_instance_valid(klient) and hrac:
		klient.zlakni(hrac.global_position + Vector3(0, 1.2, 0))
	if hrac and hrac.kamera:
		iskry(hrac.kamera.to_global(Vector3(0.12, -0.18, -0.45)))
		hrac.trhni(Vector2(0.075, randf_range(-0.035, 0.035)))
	_ukon("zasah")
	ui.zasah_efekt()
	ovladac.zatras(0.7, 1.0, 0.45)
	_tras_kamerou(0.45, 0.035)
	stat["zasahy"] += 1
	zivoty -= 1
	ui.obnov_zivoty()
	if zivoty <= 0:
		var izba = miestnost
		ui.blesk(Color(1, 1, 1, 1))
		if not (siet and siet.zapnute()):
			zmaz_stav()   # vo dvojici sa neukladá – čaká tam iná, vlastná rozohraná kapitola
		if siet and siet.zapnute() and siet.druhy >= 2:
			if siet.som_hostitel:
				# hostiteľ začne kapitolu odznova pre oboch (kamarát dostane nový začiatok)
				ui.oznam(JZ.t("Priš{la|iel} si o všetky životy. Porucha začína odznova pre oboch – a tentoraz najprv vypni istič a over skúšačkou!") if not porucha.is_empty() else JZ.t("Priš{la|iel} si o všetky životy. Kapitola začína odznova pre oboch – a tentoraz najprv vypni istič a over skúšačkou!"), 6.0)
				await get_tree().create_timer(2.5).timeout
				if miestnost == izba and v_kapitole:
					odznova()
			else:
				# kamarát nemôže reštartovať spoločnú hru – dostane životy späť a varovanie
				zivoty = 3
				ui.obnov_zivoty()
				ui.oznam(JZ.t("Priš{la|iel} si o všetky životy! V spoločnej hre pokračuješ ďalej, ale nabudúce najprv vypni istič a over skúšačkou."), 6.0)
			return
		if siet and siet.zapnute():
			ui.oznam(JZ.t("Priš{la|iel} si o všetky životy. Porucha začína odznova – a tentoraz najprv vypni istič a over skúšačkou!") if not porucha.is_empty() else JZ.t("Priš{la|iel} si o všetky životy. Kapitola začína odznova – a tentoraz najprv vypni istič a over skúšačkou!"), 6.0)
			await get_tree().create_timer(2.5).timeout
			if miestnost == izba and v_kapitole:
				odznova()
			return
		if hrac:
			hrac.aktivny = false
		await get_tree().create_timer(1.2).timeout
		if miestnost == izba and v_kapitole:
			ui.ukaz_uraz()
		return
	ui.oznam(JZ.t("AU! Dostal{a|} si ranu – obvod je pod napätím! Najprv vypni istič a over skúšačkou."), 4.5)
	ui.blesk(Color(1, 1, 1, 0.8))


## Krátke trasenie pohľadu (zásah prúdom).
func _tras_kamerou(cas: float, sila: float) -> void:
	if not hrac or not hrac.kamera:
		return
	var kam: Camera3D = hrac.kamera
	var tw := create_tween()
	var n := int(cas / 0.03)
	for i in n:
		var s := sila * (1.0 - float(i) / n)
		tw.tween_property(kam, "h_offset", randf_range(-s, s), 0.03)
		tw.parallel().tween_property(kam, "v_offset", randf_range(-s, s), 0.03)
	tw.tween_property(kam, "h_offset", 0.0, 0.05)
	tw.parallel().tween_property(kam, "v_offset", 0.0, 0.05)


## Rozprsknutie čiastočiek (iskry, dym) ako burst() v pôvodnej hre.
func _burst(p: Vector3, n: int, farba: Color, rychlost: float, grav: float, zivot: float, velkost: float, pridaj := true, hore := 0.0) -> void:
	if miestnost == null:
		return
	var c := CPUParticles3D.new()
	# častice majú vysielanie zapnuté hneď od vzniku: vypnúť, kým nie sú na správnom mieste,
	# inak by sa vypustili v strede miestnosti (pri podlahe) namiesto pri rozvádzači či debne
	c.emitting = false
	c.one_shot = true
	c.explosiveness = 1.0
	c.amount = n
	c.lifetime = zivot
	c.direction = Vector3.UP
	c.spread = 180.0
	c.initial_velocity_min = rychlost * 0.3
	c.initial_velocity_max = rychlost
	c.gravity = Vector3(0, grav + hore * 2.0, 0)
	c.damping_min = 0.0 if pridaj else 0.6
	c.damping_max = 0.0 if pridaj else 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(velkost, velkost)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if pridaj:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 1, 1, 1))
	gg.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gg
	m.albedo_texture = gt
	qm.material = m
	c.mesh = qm
	var ramp := Gradient.new()
	ramp.set_color(0, farba)
	ramp.set_color(1, Color(farba.r, farba.g, farba.b, 0.0))
	c.color_ramp = ramp
	if not pridaj:
		var cr := Curve.new()
		cr.add_point(Vector2(0, 1.0))
		cr.add_point(Vector2(1, 3.0))
		c.scale_amount_curve = cr
		c.scale_amount_max = 1.0
	c.position = miestnost.to_local(p)
	miestnost.add_child(c)
	c.restart()
	get_tree().create_timer(zivot + 0.3).timeout.connect(c.queue_free)


func iskry(p: Vector3, smer := Vector3.ZERO) -> void:
	if miestnost == null:
		return
	if klient and is_instance_valid(klient):
		klient.zlakni(p)
	_iskry_ciarky(p, smer, 70 if Miestnost.kvalita >= 1 else 36)
	_burst(p, 14, Color.hex(0x9fc8ffff), 1.4, -2.0, 0.25, 0.06)   # modrastý záblesk oblúka
	var l := OmniLight3D.new()
	l.light_color = Color.hex(0xcfe0ffff)
	l.light_energy = 7.0
	l.omni_range = 4.0
	l.light_volumetric_fog_energy = 2.0
	miestnost.add_child(l)
	l.global_position = p
	# oblúk pri skrate bliká, kým nezhasne
	var tw := create_tween()
	for i in 5:
		tw.tween_property(l, "light_energy", randf_range(1.0, 7.5) * (1.0 - i / 6.0), 0.035)
	tw.tween_property(l, "light_energy", 0.0, 0.2)
	tw.tween_callback(l.queue_free)


static var _iskra_mesh: ArrayMesh


## Tenká žiariaca čiarka iskry: dve skrížené plôšky pozdĺž osi Y (smer letu), hlava jasná, chvost slabne.
static func _iskra_tvar() -> ArrayMesh:
	if _iskra_mesh:
		return _iskra_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.0024
	var dl := 0.075
	for os in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		var a: Vector3 = -os * w
		var b: Vector3 = os * w
		var hore := Vector3(0, dl * 0.15, 0)
		var dole := Vector3(0, -dl * 0.85, 0)
		var hlava := Color(1, 1, 1, 1)
		var chvost := Color(1, 1, 1, 0)
		for v in [[a + hore, hlava], [b + hore, hlava], [b + dole, chvost], [a + hore, hlava], [b + dole, chvost], [a + dole, chvost]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
	_iskra_mesh = preload("res://skripty/polia.gd").hotovo(st)
	return _iskra_mesh


func _iskry_ciarky(p: Vector3, smer: Vector3, n: int) -> void:
	var g := CPUParticles3D.new()
	g.emitting = false   # spustí sa až na mieste (pozri _burst)
	g.one_shot = true
	g.explosiveness = 0.9
	g.randomness = 0.5
	g.amount = n
	g.lifetime = 1.0
	g.direction = smer if smer.length() > 0.1 else Vector3.UP
	g.spread = 75.0 if smer.length() > 0.1 else 180.0
	g.initial_velocity_min = 1.2
	g.initial_velocity_max = 4.2
	g.gravity = Vector3(0, -9.8, 0)
	g.damping_min = 0.2
	g.damping_max = 0.8
	g.particle_flag_align_y = true   # čiarka mieri v smere letu
	g.scale_amount_min = 0.6
	g.scale_amount_max = 1.3
	# farba: biela → žltá → oranžová → tmavočervená (iskra chladne)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 0.97, 0.85, 1))
	gr.set_color(1, Color(0.6, 0.08, 0.02, 0))
	gr.add_point(0.25, Color(1, 0.82, 0.35, 1))
	gr.add_point(0.6, Color(1, 0.45, 0.08, 0.85))
	g.color_ramp = gr
	# iskry postupne hasnú (zmenšujú sa)
	var kr := Curve.new()
	kr.add_point(Vector2(0, 1))
	kr.add_point(Vector2(0.7, 0.8))
	kr.add_point(Vector2(1, 0.2))
	g.scale_amount_curve = kr
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.vertex_color_use_as_albedo = true
	mt.albedo_color = Color(5.0, 4.0, 3.0)   # nad hranicou žiary – iskry sa rozžiaria
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.disable_receive_shadows = true
	var tvar := _iskra_tvar().duplicate()
	tvar.surface_set_material(0, mt)
	g.mesh = tvar
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.position = miestnost.to_local(p)
	miestnost.add_child(g)
	g.restart()
	get_tree().create_timer(g.lifetime + 0.5).timeout.connect(g.queue_free)


func dym(p: Vector3) -> void:
	_burst(p, 22, Color.hex(0x8a8a8aff), 0.35, 0.6, 1.8, 0.22, false, 0.25)


func vypadok(c: Dictionary, er: Array) -> void:
	zv.hraj("vypadok")
	stat["chyby"] += 1
	var m = el.modul_obvodu(c)
	if m:
		m["on"] = false
		for kk in mz.keys():
			if kk.begins_with(m["id"] + "|"):
				mz.erase(kk)
	ui.blesk(Color(1, 0.9, 0.6, 0.5))
	_iskry_rozvadzaca()
	if not porucha.is_empty():
		ui.oznam(JZ.t("%s (%s) hneď vypadol. Na jeho obvode je skrat alebo zámena žíl. Patria tam: %s.") % [EL.znacka(m["t"]) if m else JZ.t("Istič"), c["n"], POR._mena(self, c["devs"])], 6.5)
		if siet and siet.zapnute() and not siet.aplikujem:
			siet.posli_poruchu({"vypadol": str(c["id"])})
		if ui.obr.visible:
			ui.obr.prekresli()
		return
	posledna_chyba = er.duplicate()
	ui.oznam(JZ.t("%s (%s) vypadol! %s%s") % [EL.znacka(m["t"]) if m else JZ.t("Istič"), c["n"], er[0], (JZ.t(" (a ďalšie chyby: %d)") % (er.size() - 1)) if er.size() > 1 else ""], 7.0)
	if ui.obr.visible:
		ui.obr.prekresli()


func _iskry_rozvadzaca() -> void:
	if svorky.has("panel") and miestnost:
		var pp: Vector3 = svorky["panel"]["p"]
		var nrm := Vector3(0, 0, 1)
		match str(k["panel"].get("wall", "back")):
			"left": nrm = Vector3(1, 0, 0)
			"right": nrm = Vector3(-1, 0, 0)
			"front": nrm = Vector3(0, 0, -1)
		iskry(pp + nrm * 0.2, (nrm + Vector3(0, 0.35, 0)).normalized())
		dym(pp + nrm * 0.2)


func _je_ventilator(id: String) -> bool:
	for m in k["mounts"]:
		if m["id"] == id:
			return m["acc"] == "fan"
	return false


func svietidla() -> Array:
	return k["mounts"].filter(func(m): return m["acc"] in ["lamp", "ledp", "flood", "fan", "gong", "wbox", "styk"]).map(func(m): return m["id"])


func svieti_svetlo(id: String) -> bool:
	if not porucha.is_empty():
		return svieti and POR.funguje(self, id) and samo.zopnute(id)
	var c = el.obvod_zariadenia(id)
	if c == null or not svieti or not el.zivy(c):
		return false
	var sw: Array = samo.ovladace(id)
	if sw.is_empty():
		return true
	if el.pristroj(sw[0]) == "sw6":
		var x := false
		for s in sw:
			x = x != bool(vyp.get(s, false))
		return x
	for s in sw:
		if not vyp.get(s, false):
			return false
	return true


var _tw_svetla := {}


func _aktualizuj_svetla() -> void:
	for id in svietidla():
		if not svorky.has(id):
			continue
		var on := svieti_svetlo(id)
		if samo.ukaz(id, on):
			continue
		if _je_ventilator(id):
			# ventilátor nesvieti, ale roztočí sa a zabzučí (ako v pôvodnej hre)
			var dv: Node3D = namontovane.get(id)
			if dv and on != bool(dv.get_meta("toci", false)):
				dv.set_meta("toci", on)
				_kontrolky(dv, on)
				if on:
					_hukot(dv, 1.2, 1.4)
			continue
		if not svetla.has(id):
			var l := OmniLight3D.new()
			l.light_color = Color.hex(0xffe2b0ff)
			l.omni_range = 10.0
			l.omni_attenuation = 1.4
			l.shadow_enabled = true
			l.light_volumetric_fog_energy = 1.5
			l.light_size = 0.08
			l.shadow_blur = 1.5
			l.light_energy = 0.0
			miestnost.add_child(l)
			l.global_position = svorky[id]["p"] + Vector3(0, -0.35, 0)
			svetla[id] = l
			# jemná žiara okolo svietidla (vidno ju aj priamo, nielen osvetlenie)
			var zi := MeshInstance3D.new()
			zi.name = "Ziara"
			var gr := GradientTexture2D.new()
			gr.width = 128
			gr.height = 128
			gr.fill = GradientTexture2D.FILL_RADIAL
			gr.fill_from = Vector2(0.5, 0.5)
			gr.fill_to = Vector2(1.0, 0.5)
			var gg := Gradient.new()
			gg.set_color(0, Color(1, 0.88, 0.65, 0.7))
			gg.set_color(1, Color(1, 0.8, 0.5, 0.0))
			gg.add_point(0.3, Color(1, 0.85, 0.6, 0.22))
			gr.gradient = gg
			var qm := QuadMesh.new()
			qm.size = Vector2(1.3, 1.3)
			zi.mesh = qm
			var zm := StandardMaterial3D.new()
			zm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			zm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			zm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			zm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			zm.albedo_texture = gr
			zm.albedo_color = Color(1, 1, 1, 0)
			zm.disable_receive_shadows = true
			zi.material_override = zm
			zi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			l.add_child(zi)
			zi.position = Vector3(0, 0.22, 0)
		var cie := 2.2 if on else 0.0
		var zia: MeshInstance3D = svetla[id].get_node_or_null("Ziara")
		if zia:
			create_tween().tween_property(zia.material_override, "albedo_color:a", 1.0 if on else 0.0, 0.5)
		var bolo: float = svetla[id].light_energy
		# predchádzajúce prechody tohto svetla zrušiť, inak by prepísali nový stav
		if _tw_svetla.has(id) and _tw_svetla[id].is_valid():
			_tw_svetla[id].kill()
		var tw := create_tween()
		_tw_svetla[id] = tw
		var lampa: OmniLight3D = svetla[id]
		if on or bolo > 0.0:
			lampa.visible = true
		if on and bolo < 0.1:
			# žiarovka pri zapnutí krátko blikne, kým sa ustáli
			for kr in [[1.5, 0.05], [0.15, 0.06], [2.0, 0.07], [0.6, 0.05], [cie, 0.25]]:
				tw.tween_property(svetla[id], "light_energy", float(kr[0]), float(kr[1]))
		else:
			tw.tween_property(svetla[id], "light_energy", cie, 0.6)
		if not on and bolo <= 0.0:
			# Na začiatku kapitoly ostane lampa chvíľu zapnutá s nulovým jasom: karta si pripraví jej tiene
			# a pri prvom rozsvietení hra nesekne.
			tw.tween_interval(2.5)
		var slabo: WeakRef = weakref(lampa)      # hráč medzitým mohol odísť do inej izby
		tw.tween_callback(func():
			var zhas = slabo.get_ref()
			if not on and zhas:
				zhas.visible = false      # zhasnutá lampa nemá kresliť tiene
			if miestnost:
				miestnost.obnov_odrazy())
		var d: Node3D = namontovane.get(id)
		if d:
			for z in d.find_children("Ziarovka", "MeshInstance3D", true, false):
				var kopia: StandardMaterial3D = z.material_override.duplicate()
				kopia.emission_enabled = on
				kopia.emission = Color(1, 0.86, 0.62)
				# reflektor svieti len čipmi (násobí sa textúrou), sklo lampy celé – nech mu ostane tvar
				kopia.emission_energy_multiplier = 5.0 if kopia.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY else 1.5
				z.material_override = kopia
	spotr.ukaz()
	if miestnost.zvonica and svorky.has("hod"):
		miestnost.zvonica.cifernik_svieti(svieti_svetlo("hod"))
	if miestnost.tabula and is_instance_valid(miestnost.tabula):
		var oz = el.obvod_zariadenia("pz")
		preload("res://skripty/zastavka.gd").tabula_svieti(miestnost.tabula, oz != null and svieti and (el.zivy(oz) if porucha.is_empty() else POR.funguje(self, "pz")))
	if not porucha.is_empty():
		_poruchove_kontrolky()
	var nieco := false
	for x in svietidla():
		if svorky.has(x) and samo.je_svetlo(x) and svieti_svetlo(x):
			nieco = true
	_disko_svetla(nieco)
	_ovzdusie(nieco)
	if nieco != _posledne_svieti:
		_posledne_svieti = nieco
		_adaptacia(nieco)
		if klient and is_instance_valid(klient):
			var bod := Vector3(0, Miestnost.H - 0.3, 0)
			for x in svietidla():
				if svetla.has(x) and svorky.has(x) and svieti_svetlo(x):
					bod = svetla[x].global_position
					break
			klient.rozsvietilo(nieco, bod)


var _hmla_tw: Tween
var _posledne_svieti := false
var _adapt_tw: Tween


## Oči si zvykajú: po rozsvietení v tme chvíľu oslní, po zhasnutí je chvíľu úplná tma.
func _adaptacia(svieti: bool) -> void:
	if miestnost == null or miestnost.env == null:
		return
	var zaklad := Miestnost.expozicia()
	if _adapt_tw and _adapt_tw.is_valid():
		_adapt_tw.kill()
	miestnost.env.tonemap_exposure = zaklad * (1.75 if svieti else 0.5)
	_adapt_tw = create_tween()
	_adapt_tw.tween_property(miestnost.env, "tonemap_exposure", zaklad, 1.8 if svieti else 2.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


var _odraz_tw: Tween


## Rozsvietená izba je svetlá aj v kútoch: svetlo z lampy sa odrazí od stropu a stien. Ultra si odrazy počíta samo,
## inde ich nahradí teplejšie a silnejšie okolité svetlo.
func _odrazene_svetlo(svieti: bool) -> void:
	var zahrada: bool = k.get("env") == "garden"
	Miestnost.rozsvietene = svieti and (not zahrada or kap_i == 13)
	var e: Environment = miestnost.env
	var sila := float(k.get("amb", 0.38)) * 0.8
	var farba := Color.hex(0x7f90b8ff)
	if svieti and not zahrada and Miestnost.kvalita < 3 and not Miestnost.opengl:
		sila += 0.3 if Miestnost.kvalita < 2 else 0.22
		farba = Color(0.95, 0.84, 0.69)
	if is_equal_approx(e.ambient_light_energy, sila) and e.ambient_light_color.is_equal_approx(farba):
		return
	if _odraz_tw and _odraz_tw.is_valid():
		_odraz_tw.kill()
	_odraz_tw = create_tween().set_parallel()
	_odraz_tw.tween_property(e, "ambient_light_energy", sila, 0.5)
	_odraz_tw.tween_property(e, "ambient_light_color", farba, 0.5)


## Pri rozsvietenej izbe je vzduch čistý: prach v hmle je pekný v lúči čelovky,
## no pri svetle zo stropu by izbu zbelel a zmazal kontrast. Po zhasnutí sa vráti.
func _ovzdusie(svieti: bool) -> void:
	if miestnost == null or miestnost.env == null:
		return
	_odrazene_svetlo(svieti)
	var ciel: float = miestnost.hmla_zaklad * (0.3 if svieti else 1.0)
	if absf(miestnost.env.volumetric_fog_density - ciel) < 0.0001:
		return
	if _hmla_tw and _hmla_tw.is_valid():
		_hmla_tw.kill()
	_hmla_tw = create_tween()
	_hmla_tw.tween_property(miestnost.env, "volumetric_fog_density", ciel, 2.5 if svieti else 1.0)


## V sále sa po rozsvietení roztočí aj zrkadlová guľa a po stenách behajú svetielka.
func _disko_svetla(zapnut: bool) -> void:
	var gula: Node3D = miestnost.get_node_or_null("Disko") if miestnost else null
	if gula == null:
		return
	var sp: SpotLight3D = gula.get_node_or_null("Bodky")
	if sp == null:
		if not zapnut:
			return
		var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
		img.fill(Color.BLACK)
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in 140:
			var c := Vector2(rng.randf() * 256, rng.randf() * 256)
			var r := rng.randf_range(1.5, 3.2)
			for x in range(int(c.x - r), int(c.x + r) + 1):
				for y in range(int(c.y - r), int(c.y + r) + 1):
					if x >= 0 and y >= 0 and x < 256 and y < 256 and Vector2(x, y).distance_to(c) <= r:
						img.set_pixel(x, y, Color.WHITE)
		for d in [Vector3.DOWN, Vector3(-1, -0.3, 0.4).normalized(), Vector3(1, -0.3, -0.4).normalized()]:
			var l := SpotLight3D.new()
			l.name = "Bodky" if d == Vector3.DOWN else "Bodky2"
			l.light_projector = ImageTexture.create_from_image(img)
			l.spot_angle = 75.0
			l.spot_range = 9.0
			l.spot_attenuation = 0.4
			l.light_energy = 0.0
			l.light_color = Color(1.0, 0.95, 0.85)
			l.shadow_enabled = false
			gula.add_child(l)
			l.look_at_from_position(Vector3.ZERO, d + Vector3(0.001, 0.0, 0.001), Vector3.UP if abs(d.y) < 0.5 else Vector3.FORWARD)
			l.position = Vector3.ZERO
		sp = gula.get_node("Bodky")
	for l in gula.get_children():
		if l is SpotLight3D:
			create_tween().tween_property(l, "light_energy", 1.8 if zapnut else 0.0, 1.2)


func prepni_vypinac(id: String) -> void:
	if samo.stlac(id):
		return
	vyp[id] = not vyp.get(id, false)
	uloz()          # prst stláča vypínač s oneskorením, preto sa zmena ukladá (a posiela kamarátovi) až tu
	zv.hraj("cvak", -4.0)
	var d: Node3D = namontovane.get(id)
	if d:
		for r in d.find_children("Kolieska", "MeshInstance3D", true, false):
			create_tween().tween_property(r, "rotation:x", -0.12 if vyp[id] else 0.12, 0.07).set_trans(Tween.TRANS_BACK)
	_aktualizuj_svetla()
	_skontroluj_koniec()


## Prúd ide: čo ešte vyskúšať (podľa toho, čím sa v tejto kapitole svieti, zvoní či nabíja).
func _co_skusit(ma_vyp: bool) -> String:
	var druhy: Array = k["mounts"].map(func(m): return m["acc"])
	if "wbox" in druhy:
		return JZ.t("Všetko je pod prúdom. Nabíjačka svieti namodro – pripoj k nej auto.")
	if "styk" in druhy:
		return JZ.t("Všetko je pod prúdom. Rozsvieť vo veži a zeleným tlačidlom rozozvuč zvon.")
	if "tlac" in druhy:
		return JZ.t("Všetko je pod prúdom. Zazvoň tlačidlom a rozsvieť svetlo.") if "switch" in druhy else JZ.t("Všetko je pod prúdom. Zazvoň tlačidlom.")
	if "pir" in druhy:
		return JZ.t("Všetko je pod prúdom. Snímač sa ešte nastavuje – prejdi popod neho.")
	return JZ.t("Všetko je pod prúdom. Teraz rozsvieť svetlá vypínačmi.") if ma_vyp else JZ.t("Všetko je pod prúdom.")


func finale() -> void:
	posledna_chyba = []
	if not svieti:
		svieti = true
		# v kapitole bez svetla (samé zásuvky) nie je čo rozsvecovať
		var ma_vyp: bool = el.zariadenia().any(func(d): return el.je_vypinac(d))
		ui.oznam(_co_skusit(ma_vyp), 4.5)
		_efekty_napajania()
	_aktualizuj_svetla()
	_skontroluj_koniec()


## Čo sa stane, keď ide prúd (ako finale() v pôvodnej hre): zvonček, siréna s majákom,
## hukot motora, čerpadlo vysuší mláky.
func _efekty_napajania() -> void:
	for kk in 3:
		get_tree().create_timer(kk * 0.11).timeout.connect(func(): zv.hraj("pip", -10.0, [1.0, 1.26, 1.5][kk]))
	for id in namontovane:
		var acc: String = ""
		for m in k["mounts"]:
			if m["id"] == id:
				acc = m["acc"]
		if not is_instance_valid(namontovane[id]):
			continue
		var d: Node3D = namontovane[id]
		var c = el.obvod_zariadenia(id)
		var zivy: bool = c != null and el.zivy(c)
		if zivy and acc != "fan":
			_kontrolky(d, true)
		if zivy and acc == "stove":
			var kk := 0
			for pl in d.find_children("*Platna*", "MeshInstance3D", true, false):
				var mt: StandardMaterial3D = pl.material_override
				var tw := create_tween()
				tw.tween_interval(int(kk / 2) * 0.5)
				tw.tween_method(func(t: float):
					mt.albedo_color = Color(1.0, 0.15, 0.04, 0.9 * t), 0.0, 1.0, 2.5)
				kk += 1
		if acc == "siren" or id == "siren":
			_sirena(d)
		elif acc == "motor" and not k["mounts"].any(func(m): return m["acc"] == "styk"):      # cez stýkač sa motor sám nerozbehne
			_hukot(d, 3.0, 0.5)
		if id == "pz":
			_hukot(d, 4.0, 0.7)
			for kl in get_tree().get_nodes_in_group("kaluz"):
				create_tween().tween_property(kl, "scale", Vector3.ONE * 0.25, 4.0)


func _kontrolky(d: Node3D, zap: bool) -> void:
	for kl in d.find_children("Kontrolka", "MeshInstance3D", true, false):
		var m: StandardMaterial3D = kl.material_override
		m.albedo_color = Color.hex(0x3bd35aff) if zap else Color.hex(0x444444ff)


func _hukot(d: Node3D, cas: float, vyska: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://zvuky/bzucanie.wav")
	p.pitch_scale = vyska
	p.volume_db = 2.0
	d.add_child(p)
	p.play()
	var tw := create_tween()
	tw.tween_interval(cas * 0.6)
	tw.tween_property(p, "volume_db", -40.0, cas * 0.4)
	tw.tween_callback(p.queue_free)


func _sirena(d: Node3D) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://zvuky/sirena.wav")
	p.volume_db = 4.0
	p.max_distance = 30.0
	d.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	var l := OmniLight3D.new()
	l.light_color = Color.hex(0xff2a1aff)
	l.omni_range = 9.0
	l.omni_attenuation = 1.3
	l.light_energy = 0.0
	d.add_child(l)
	l.position = Vector3(0, 0, 0.6)
	var tw := create_tween()
	for i in 13:
		tw.tween_property(l, "light_energy", 3.0, 0.12)
		tw.tween_property(l, "light_energy", 0.2, 0.36)
	tw.tween_property(l, "light_energy", 0.0, 0.2)
	tw.tween_callback(l.queue_free)


func _skontroluj_koniec() -> void:
	if hotovo or not svieti:
		return
	if not porucha.is_empty():
		_skontroluj_poruchu()
		return
	for id in svietidla():
		if not samo.vyskusane(id):
			return
	hotovo = true
	ui.obnov()
	if klient and is_instance_valid(klient):
		klient.raduj()
	for kk in 4:
		get_tree().create_timer(kk * 0.12).timeout.connect(func(): zv.hraj("pip", -9.0, [1.0, 1.26, 1.5, 2.0][kk]))
	_zasadruj()
	# postup sa zapíše hneď: v hre s kamarátom môže hostiteľ spustiť ďalšiu kapitolu, kým sa tu ešte rozpráva
	var kde := kap_i
	var izba = miestnost
	if not argy.has("kapitola"):
		var odomk: int = citaj_postup("odomknute", 0)
		var hv: Dictionary = citaj_postup("hviezdy", {})
		hv[str(kde)] = max(int(hv.get(str(kde), 0)), hviezdy())
		zapis_postup("hviezdy", hv)
		if not je_vedlajsia(kde):
			# vedľajšia úloha v dedine neposúva príbeh – odomyká sa len hlavnými kapitolami
			zapis_postup("odomknute", max(odomk, kde + 1))
			zapis_postup("posledna", min(kde + 1, hlavnych() - 1))
		_zmaz_rozohrane()
	await get_tree().create_timer(1.0).timeout
	if argy.has("kapitola"):
		print("TEST KAPITOLA DOKONČENÁ")
		return
	if kap_i != kde or not await _kym_je_v_hre(izba):
		return
	_priprav_dedinu()   # kým hráč číta záver a hodnotenie, dedina sa potichu poskladá
	hrac.aktivny = false
	await ui.dialog(_vety(k.get("outro", [])))
	if kap_i != kde or miestnost != izba or not v_kapitole:
		return       # medzitým sa začala iná kapitola
	ui.ukaz_koniec_kapitoly()


func E_WG_INDEX(n: int) -> int:
	for i in EL.WG.size():
		if EL.WG[i] >= n:
			return i
	return EL.WG.size() - 1


func _kl() -> String:
	return Klavesy.nazov("pouzit")


func _podpis(w: Array) -> String:
	var roly: Array = w[3] if w.size() > 3 else el.CORES[w[2]].map(func(c): return c[1])
	return str(w[2]) + "/" + ",".join(roly)


## Zariadenia s rovnakými žilami (svetlá, zásuvky) môžeš zapojiť do série v ľubovoľnom poradí –
## ak spoj a–b zachová strom zapojenia, nahradí ešte nenatiahnutý kábel (ako flexWire v pôvodnej hre).
func _flex_kabel(a: String, b: String, ticho := false):
	var r = _flex_najdi(a, b)
	if r == null:
		return null
	var ws: Array = k["wires"]
	ws[ws.find(r[0])] = r[1]
	if not ticho:
		ui.oznam(JZ.t("Zapojenie do série: %s → %s.") % [nazov(r[1][0]), nazov(r[1][1])], 2.6)
	return r[1]


## Dá sa kábel a–b zapojiť do série namiesto niektorého ešte nenatiahnutého kábla toho istého obvodu?
## Vráti [pôvodný, nový] alebo null – nič nemení (používa ho aj náhľad trasy).
func _flex_najdi(a: String, b: String):
	var ws: Array = k["wires"]
	var podpisy := {}
	for w in ws:
		podpisy[_podpis(w)] = 1
	for sig in podpisy:
		var E: Array = ws.filter(func(w): return _podpis(w) == sig)
		var N := {}
		for w in E:
			N[w[0]] = 1
			N[w[1]] = 1
		if not (N.has(a) and N.has(b)):
			continue
		if a == "panel" and b == "panel":
			continue
		var joins: Array = k.get("joins", [])
		var huby: Array = N.keys().filter(func(n): return n == "panel" or n in joins)
		if huby.size() > 1 and a in huby and b in huby:
			continue
		for e in E:
			if kable.has(e[0] + "|" + e[1]):
				continue
			var E2: Array = E.filter(func(x): return x != e)
			E2.append([a, b])
			var par := {}
			var koren := func(x, f):
				while par.has(x) and par[x] != x:
					x = par[x]
				return x
			var ok := true
			for x in E2:
				var r1 = koren.call(x[0], koren)
				var r2 = koren.call(x[1], koren)
				if r1 == r2:
					ok = false
					break
				par[r1] = r2
			if not ok:
				continue
			var korene := {}
			for n in N:
				korene[koren.call(n, koren)] = 1
			if korene.size() != 1:
				continue
			var a_prvy: bool = a == "panel" or (a in huby and not b in huby)
			var nw: Array = [a if a_prvy else b, b if a_prvy else a, e[2]]
			if e.size() > 3:
				nw.append(e[3])
			return [e, nw]
	return null


func _poloz_kabel(kluc: String, body: PackedVector3Array, druh: String, anim := false) -> void:
	kable[kluc] = body
	# ako v praxi: v omietke kábel leží v drážke, na obklade v lište, inde v trubke s príchytkami
	var styl := K.styl(k)
	var farba_k := Z_farba(IT[druh].get("col", 0xd9d8d0))
	# v drážke leží kábel na dne (skutočná hrúbka okolo 11 mm), vytŕča z nej len jeho vrch
	var t := K.trubica(K.do_steny(body, k), farba_k, 0.0055) if styl == "drazka" else K.trubica(body, farba_k)
	miestnost.add_child(t)
	_kabel_uzly[kluc] = t
	var pr: Node3D
	match styl:
		"drazka":
			pr = K.drazky(body, k)
		"lista":
			pr = K.listy(body, k)
		_:
			pr = K.trubky(body)
	t.add_child(pr)
	if styl == "drazka":
		_obnov_drazky()
	var skryty := styl != "drazka"   # kábel v lište či trubke nevidno
	var mat: ShaderMaterial = t.material_override
	if skryty:
		mat.set_shader_parameter("odkryte", -1.0)
	uloz()
	if not anim:
		return
	# ako v pôvodnej hre: kábel sa postupne odvíja po stene a príchytky pribúdajú s cvaknutím
	var dl: float = t.get_meta("dlzka", K.dlzka(body))
	var trvanie := 0.5 + dl * 0.1
	var rura: MeshInstance3D = pr.get_node_or_null("Rura")
	var mat_r: ShaderMaterial = rura.material_override if rura else null
	if not skryty:
		mat.set_shader_parameter("odkryte", 0.0)
	if mat_r:
		mat_r.set_shader_parameter("odkryte", 0.0)
	var spony: Array = pr.find_children("*", "MeshInstance3D", true, false).filter(func(c): return c.has_meta("d"))
	for c in spony:
		c.visible = false
	var n := [0]
	# animácia patrí káblu: keď kábel zanikne (reštart, načítanie), zanikne aj ona
	var tw := t.create_tween()
	tw.tween_method(func(x: float):
		if not skryty:
			mat.set_shader_parameter("odkryte", x)
		if mat_r:
			mat_r.set_shader_parameter("odkryte", x)
		for c in spony:
			if is_instance_valid(c) and not c.visible and x >= float(c.get_meta("d", 0.0)):
				c.visible = true
				if c.mesh is ArrayMesh and c.get_parent().name == "Prichytky":
					n[0] += 1
					if n[0] % 2 == 1:
						zv.hraj("cvak", -16.0, 2.4)
		, 0.0, dl + 0.05, trvanie)
	tw.tween_callback(func():
		if not skryty:
			mat.set_shader_parameter("odkryte", 100000.0)
		if mat_r:
			mat_r.set_shader_parameter("odkryte", 100000.0)
		for c in spony:
			if is_instance_valid(c):
				c.visible = true)


## Hotová práca: drážky v omietke sa zasádrujú – káble zmiznú pod čerstvou sadrou, na stene
## ostanú svetlejšie pásy (ako po skutočnej elektroinštalácii pred maľovaním).
func _zasadruj() -> void:
	if K.styl(k) != "drazka":
		return
	var izba = miestnost
	var i := 0
	# (oneskorené volanie dostane kľúč kábla, nie jeho uzly – kým príde na rad, hráč mohol odísť a uzly zanikli)
	for kl in _kabel_uzly:
		var t = _kabel_uzly[kl]
		if not is_instance_valid(t):
			continue
		var dr: Node = t.get_node_or_null("Drazka")
		if dr == null:
			continue
		get_tree().create_timer(0.5 + i * 0.35).timeout.connect(_zasadruj_kabel.bind(izba.get_instance_id(), kl))
		i += 1


func _zasadruj_kabel(izba: int, kl: String) -> void:
	if not is_instance_valid(miestnost) or miestnost.get_instance_id() != izba or not is_instance_valid(_kabel_uzly.get(kl)):
		return
	var t = _kabel_uzly[kl]
	var dr: Node = t.get_node_or_null("Drazka")
	if dr == null:
		return
	# žliabok sa zaplní sadrou: diera v omietke zmizne a na stene ostane svetlý pás
	dr.set_meta("sadra", true)
	for mi in dr.get_children():
		mi.visible = false
	(t.material_override as ShaderMaterial).set_shader_parameter("odkryte", -1.0)
	_obnov_drazky()
	zv.hraj("kryt", -20.0, 0.6)


## Prenesie všetky drážky natiahnutých káblov do shadera stien (diery, resp. čerstvá sadra).
func _obnov_drazky() -> void:
	if not is_instance_valid(miestnost) or not miestnost.has_method("nastav_drazky"):
		return
	var u := []
	for kl in _kabel_uzly:
		var t = _kabel_uzly[kl]
		if not is_instance_valid(t):
			continue
		var dr: Node = t.get_node_or_null("Drazka")
		if dr == null:
			continue
		var zas: bool = dr.get_meta("sadra", false)
		for s in dr.get_meta("useky", []):
			u.append([s[0], s[1], zas])
	miestnost.nastav_drazky(u)


static func Z_farba(c: int) -> Color:
	return Color.hex((c << 8) | 0xff)


func _zober(c: Dictionary) -> void:
	klik.erase(c)
	if not is_instance_valid(c["uzol"]):
		return
	var o: Node3D = c["uzol"]
	if o.has_meta("bere"):
		return      # druhý klik v tej istej snímke: vec už letí do ruky, nesmie pribudnúť dvakrát
	o.set_meta("bere", true)
	var izba: Node3D = miestnost
	var info: Dictionary = o.get_meta("info")
	# do ruky ide vec, keď je pravá ruka prázdna; inak ju ľavá ruka vezme a odloží do batohu
	var do_ruky: bool = sel == null
	var lavou: bool = not do_ruky and not (sel == "tester")
	_ukon("zober", o.global_position, lavou)
	zv.hraj("zober")
	var start: Vector3 = o.global_position
	var s0: Vector3 = o.scale
	var ruky = hrac.ruky
	var kam := func() -> Vector3:
		if ruky and is_instance_valid(ruky):
			return ruky.dlan(lavou)
		return hrac.kamera.to_global(Vector3(0.24, -0.3, -0.45))
	# tieň pod vecou zmizne, len čo sa zdvihne (predtým po nej na podlahe ešte pol sekundy ostala tmavá škvrna)
	var tien = o.get_meta("tien") if o.has_meta("tien") else null
	if is_instance_valid(tien):
		var tt: Tween = tien.create_tween()
		tt.tween_property(tien, "scale", Vector3(0.01, 1.0, 0.01), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tt.tween_callback(tien.hide)
	var tw := create_tween()
	# vec vyskočí a priletí presne do dlane, ktorá sa k nej naťahuje
	var slabo: WeakRef = weakref(o)      # vec môže počas letu zaniknúť (načítanie, reštart)
	var otocenie0: float = o.rotation.y
	tw.tween_method(func(x: float):
		var q = slabo.get_ref()
		if q:
			var e := x * x * (3.0 - 2.0 * x)
			q.global_position = start.lerp(kam.call(), e) + Vector3.UP * sin(x * PI) * 0.1
			q.scale = s0 * lerp(1.0, 0.45, e)
			q.rotation.y = otocenie0 + x      # (nie po snímkach: na 240 Hz by sa vec roztočila)
		, 0.0, 1.0, 0.34)
	if not do_ruky:
		# ruka s vecou ide k telu a vec zmizne v batohu
		tw.tween_method(func(x: float):
			var q = slabo.get_ref()
			if q:
				q.global_position = kam.call()
				q.scale = s0 * lerp(0.45, 0.02, x * x)
			, 0.0, 1.0, 0.22)
	await tw.finished
	if not is_instance_valid(o) or miestnost != izba:
		return   # medzitým sa kapitola reštartovala alebo načítala – vec patrí starej miestnosti
	o.queue_free()
	if siet and siet.spolu() and (info["zem"] in zdvihnute if info.has("zem") else zobrate.any(func(x): return int(x) == int(info["idx"]))):
		return   # siahli sme po nej obaja a kamarát ju má skôr (správa prišla, kým vec letela do ruky)
	var m_pred: float = metre.get(info["t"], 0.0)
	var znacka := ""
	if info.has("zem"):
		zdvihnute.append(info["zem"])
		na_zemi.erase(info["zem"])
		znacka = "zdv\t" + str(info["zem"])
	elif not (info["t"] == "tester" and siet and siet.spolu()):
		# v hre s kamarátom si skúšačku berie každý svoju
		zobrate.append(info["idx"])
		znacka = "zobrate\t" + str(int(info["idx"]))
	dostan(info["t"], info.get("extra"), info.get("m"))
	if znacka != "" and siet and siet.spolu():
		_moje_veci[znacka] = [info["t"], maxf(0.0, float(metre.get(info["t"], 0.0)) - m_pred)]
	if do_ruky and sel == info["t"] and hrac and hrac.ruky:
		hrac.ruky.prevezmi(sel, IT)   # vec ostane v ruke, ktorá ju chytila


func dostan(t: String, extra = null, na_kotuci = null) -> void:
	inv[t] = inv.get(t, 0) + 1
	if IT[t].get("cable", 0):
		var m: float = na_kotuci if na_kotuci != null else IT[t].get("m", 30)      # väčší dom má dlhší kotúč
		if extra is Dictionary and extra.has("m"):
			m = extra["m"]
		metre[t] = metre.get(t, 0.0) + m
	if extra == null:
		ziskane[t] = ziskane.get(t, 0) + 1
	ui.oznam(JZ.t("Do inventára: %s. %s") % [IT[t]["n"], IT[t]["d"]], 3.2)
	uloz()
	if sel == null:
		sel = t
	var r := potrebne()
	var hotovo := true
	for x in r:
		if ziskane.get(x, 0) < r[x]:
			hotovo = false
	if hotovo:
		_oznam_neskor(3.3, func(): return JZ.t("Materiál je kompletný. Prúd je vypnutý, môžeš montovať.") if okP and not hlavny else JZ.t("Materiál je kompletný. Teraz k rozvádzaču: vypni istič a over skúšačkou."), 4.2)
	ui.obnov()


## Hlásenie o chvíľu – patrí k tejto miestnosti; keď hráč medzitým odíde inam, už sa neukáže. Počká, kým zmizne to, čo je
## práve na obrazovke: predtým sa dve hlásenia stretli v jednej chvíli („Materiál je kompletný“ a „je v batohu“) a prvé
## nebolo vidno vôbec. „text“ je text, alebo funkcia, ktorá ho zostaví až pri ukázaní.
var _cakajuce: Array = []


func _oznam_neskor(za: float, text, cas: float) -> void:
	_cakajuce = _cakajuce.filter(func(c): return typeof(c["text"]) != typeof(text) or c["text"] != text)
	_cakajuce.append({"za": za, "text": text, "cas": cas, "izba": miestnost.get_instance_id() if is_instance_valid(miestnost) else 0})


func _ukaz_cakajuce(dt: float) -> void:
	if _cakajuce.is_empty() or _spustam:
		return
	var izba: int = miestnost.get_instance_id() if is_instance_valid(miestnost) else 0
	for c in _cakajuce:
		c["za"] -= dt
	_cakajuce = _cakajuce.filter(func(c): return c["izba"] == izba and izba != 0 and c["za"] > -20.0)
	if ui.oznam_panel.visible or not ui.hud.visible or ui.menu.visible or ui._dlg_bezi:
		return
	for c in _cakajuce:
		if c["za"] <= 0.0:
			_cakajuce.erase(c)
			ui.oznam(c["text"].call() if c["text"] is Callable else c["text"], c["cas"])
			return


func _otvor(c: Dictionary) -> void:
	if c["otvoreny"]:
		return
	c["otvoreny"] = true
	uloz()
	zv.hraj("otvor", -4.0)
	# vec je vo vnútri vidno hneď, ako sa veko pohne (predtým sa v prázdnej debne zjavila, až keď bola otvorená)
	if c["predmet"] and is_instance_valid(c["predmet"]):
		c["predmet"].visible = true
	# ako v pôvodnej hre: ruky zdvihnú veko (zásuvku vytiahnu) a z debny sa zvíri prach
	_ukon("otvor" if c["druh"] in ["crate", "tool"] else "suplik", c["g"].global_position if is_instance_valid(c.get("g")) else null)
	if c.has("g") and is_instance_valid(c["g"]):
		var pp: Vector3 = c["g"].global_position + Vector3(0, 0.55, 0)
		get_tree().create_timer(0.22).timeout.connect(func(): _burst(pp, 26, Color.hex(0xbfa77fff), 0.6, -0.4, 1.1, 0.09, false, 0.15))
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
		ui.oznam(JZ.t("Niečo tu je! Zober si to."))
	else:
		ui.oznam(c["msg"] if c["msg"] != "" else JZ.t("Prázdne. Hľadaj ďalej."))


## Prístroj, ktorý hráč práve skrutkuje na stenu: v batohu už nie je a na stene ešte nie – do uloženej hry patrí
## stále do batohu (inak by zmizol, keby hráč práve vtedy hru vypol).
var _montuje := ""
var _montuje_na := ""          # miesto, na ktoré práve skrutkujem
var _zdvojene := false         # to isté miesto medzitým namontoval kamarát
var _moje_veci := {}           # dvojica: „zobrate/zdv + číslo“ → [druh, metre], ktoré som zobral ja
var _moje_montaze := {}        # dvojica: miesto → vec, ktorú som tam dal ja
var _moje_kable := {}          # dvojica: kábel → [druh, metre], ktorý som natiahol ja


## Obaja sme naraz siahli po tej istej veci: ostáva hostiteľovi, inak by bola v dome dvakrát.
func kamarat_zobral(znacka: String) -> void:
	if siet.som_hostitel or not _moje_veci.has(znacka):
		return
	var v: Array = _moje_veci[znacka]
	_moje_veci.erase(znacka)
	var t: String = v[0]
	if int(inv.get(t, 0)) <= 0:
		return
	inv[t] = int(inv[t]) - 1
	if float(v[1]) > 0.0:
		metre[t] = maxf(0.0, float(metre.get(t, 0.0)) - float(v[1]))
	if int(inv[t]) <= 0:
		inv.erase(t)
		metre.erase(t)
		if sel == t:
			sel = null
			caka = null
	sync_hot()
	ui.obnov()
	uloz()


## Kamarát oznámil, že na toto miesto namontoval prístroj, resp. natiahol tento kábel. Keď sme to isté spravili naraz,
## na stene je len jeden kus: druhý sa vráti hosťovi (alebo tomu, kto ešte len skrutkuje). Inak by v dome chýbal a kapitola
## by sa nedala dokončiť.
func kamarat_osadil(id: String) -> void:
	if _montuje_na == id:
		_zdvojene = true
	elif not siet.som_hostitel and _moje_montaze.has(id):
		inv[_moje_montaze[id]] = int(inv.get(_moje_montaze[id], 0)) + 1
		_moje_montaze.erase(id)
		uloz()


func kamarat_natiahol(kl: String) -> void:
	if not siet.som_hostitel and _moje_kable.has(kl):
		var c: Array = _moje_kable[kl]
		if inv.get(c[0], 0) > 0:
			metre[c[0]] = metre.get(c[0], 0.0) + float(c[1])
		stat["kabel"] = maxf(0.0, float(stat["kabel"]) - float(c[1]))
		_moje_kable.erase(kl)
		uloz()


func _montuj(m: Dictionary) -> void:
	var acc: String = m["acc"]
	if sel != acc or inv.get(acc, 0) <= 0:
		_ukon("siahni", Miestnost.wpos(m))
		if sel != null and IT.has(sel) and IT[sel].get("cable", 0):
			ui.oznam(JZ.t("Najprv sem namontuj: %s.") % IT[acc]["n"])
			return
		ui.oznam(JZ.t("Sem patrí: %s.%s") % [IT[acc]["n"], JZ.t(" Vyber ho v inventári.") if inv.get(acc, 0) > 0 else ""])
		return
	zamok = true
	inv[acc] -= 1
	if inv[acc] <= 0:
		inv.erase(acc)
		sel = null
	_montuje = acc
	_montuje_na = str(m["id"])
	_zdvojene = false
	var zn: Node3D = null
	for c in klik:
		if c["druh"] == "miesto" and c["m"]["id"] == m["id"]:
			zn = c["uzol"]
			klik.erase(c)
			break
	# ako v pôvodnej hre: najprv chvíľu skrutkuješ (štyri cvaknutia), potom je prístroj na stene
	_ukon("montuj", Miestnost.wpos(m))
	ui.obnov()
	var t0 := 0.0
	for tt in [0.36, 0.5, 0.64, 0.78]:
		await get_tree().create_timer(tt - t0).timeout
		t0 = tt
		zv.hraj("cvak", -14.0, randf_range(2.2, 2.6))
	await get_tree().create_timer(1.05 - t0).timeout
	_montuje = ""
	_montuje_na = ""
	if miestnost == null or not is_instance_valid(zn):
		zamok = false
		if namontovane.has(m["id"]):
			inv[acc] = int(inv.get(acc, 0)) + 1      # na to isté miesto medzitým montoval kamarát, vec ostáva mne
			ui.obnov()
		return
	zv.hraj("montaz", -3.0)
	if _zdvojene:
		inv[acc] = int(inv.get(acc, 0)) + 1
	else:
		_moje_montaze[str(m["id"])] = acc
	var d := _osad(m, zn)
	d.scale = Vector3.ONE * 0.01
	var tw := create_tween()
	tw.tween_property(d, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_iskricka(Miestnost.wpos(m) + K.normala(m["wall"]) * 0.04)
	ui.oznam(JZ.t("Namontované: %s.") % IT[acc]["n"])
	ui.obnov()
	await tw.finished
	zamok = false


## Krátke zablysnutie pri namontovaní (sparkle v pôvodnej hre).
func _iskricka(p: Vector3) -> void:
	var sp := Sprite3D.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 1, 1, 1))
	gg.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gg
	sp.texture = gt
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = true
	sp.modulate = Color.hex(0xfff2c0ff)
	sp.pixel_size = 0.5 / 64.0
	miestnost.add_child(sp)
	sp.global_position = p
	sp.material_override = null
	var tw := create_tween()
	tw.tween_property(sp, "pixel_size", 0.9 / 64.0, 0.45)
	tw.parallel().tween_property(sp, "modulate:a", 0.0, 0.45)
	tw.tween_callback(sp.queue_free)


## Na obklade, kameni, tehle, dreve a vonku sa do steny nesekáva: vypínač, zásuvka aj
## krabica sedia na krabici na povrch.
func _na_povrchu(m: Dictionary) -> bool:
	return K.styl(k) != "drazka" and m.get("wall", "") != "ceil" and m.get("acc", "") in ["switch", "sw6", "socket", "box"]


func _na_povrch(d: Node3D, acc: String) -> void:
	var hlbka := 0.034
	for c in d.get_children():
		if c is Node3D:
			(c as Node3D).position.z += hlbka
	var TVR = preload("res://skripty/tvary.gd")
	if acc == "box":
		TVR.cy(d, 0.05, 0.051, hlbka, TVR.plast(0xbdc0c4, 0.55, 0.1), Vector3(0, 0, hlbka * 0.5), Vector3(PI / 2, 0, 0), 32)
	else:
		TVR.rb(d, 0.086, 0.086, hlbka, 0.008, TVR.plast(0xf1efe8), Vector3(0, 0, hlbka * 0.5))


func _osad(m: Dictionary, zn: Node3D) -> Node3D:
	var acc: String = m["acc"]
	var d := P.namontuj(acc, IT)
	if _na_povrchu(m):
		_na_povrch(d, acc)
	P.TV.zluc(d)
	miestnost.add_child(d)
	d.global_transform = zn.global_transform
	zn.queue_free()
	namontovane[m["id"]] = d
	var nn := K.normala(m["wall"])
	if m.get("wall", "") != "ceil":
		d.global_position += nn * miestnost.povrch_v(m)
	var wp: Vector3 = Miestnost.wpos(m)
	svorky[m["id"]] = {"p": wp + nn * 0.04, "wall": m["wall"]}
	if m["wall"] != "ceil":
		svorky[m["id"]]["e"] = wp + nn * 0.016 + Vector3(0, HH.get(acc, 0.0), 0)
	klik.append({"uzol": d, "druh": "svorka", "id": m["id"]})
	if acc == "motor" and miestnost.zvonica:
		miestnost.zvonica.motor(d)
	if acc in ["stove", "motor"] and m["wall"] != "ceil":
		# veľké prístroje sú prekážka ako v pôvodnej hre (až keď dorastú na plnú veľkosť)
		var tw := d.create_tween()      # patrí prístroju: keď zanikne, nič sa už nestane
		tw.tween_interval(0.45)
		tw.tween_callback(miestnost.prekazka.bind(d))
	uloz()
	return d


# --- vstup ------------------------------------------------------------------------

func vyber(i: int) -> void:
	# políčko 1 je prázdna ruka, ďalšie sú predmety
	if i == 0:
		sel = null
		caka = null
		ui.obnov()
		return
	sync_hot()
	if i - 1 < HOT_N and hot[i - 1] != null:
		sel = null if sel == hot[i - 1] else hot[i - 1]
		zv.hraj("cvak", -16.0, 1.6)
		ui.obnov()


## Použitie (E, F, ľavé tlačidlo) sa spracuje skôr než rozhranie, aby ho nič neprekrylo.
func _input(e: InputEvent) -> void:
	if (e is InputEventKey and e.pressed and not e.echo and Klavesy.je(e, "pouzit")) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		_diag("E" if e is InputEventKey else "klik")
	if not ui.v_hre() or hrac == null or not hrac.aktivny or miestnost == null:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not bool(nastavenia.get("mys_pohlad", true)):
		# voľná myš: klik bez ťahania = použiť, ťahanie = rozhliadanie (ako v pôvodnej hre)
		if e.pressed:
			var hc := get_viewport().gui_get_hovered_control()
			if hc is BaseButton or hc is Range or hc is LineEdit:
				_klik_od = Vector2.INF
				return
			_klik_od = e.position
		elif _klik_od != Vector2.INF and e.position.distance_to(_klik_od) < 10.0:
			_klik_od = Vector2.INF
			get_viewport().set_input_as_handled()
			_klik_mysou()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			# Klik na skutočné tlačidlo (menu, úlohy, inventár…) nechaj tlačidlu.
			var h := get_viewport().gui_get_hovered_control()
			if h is BaseButton or h is Range or h is LineEdit:
				return
			# Inak vráť ovládanie myšou a klik hneď aj použi (predtým sa „stratil“).
			zachyt_mys()
		get_viewport().set_input_as_handled()
		pouzi()
	elif e is InputEventKey and e.pressed and not e.echo and (Klavesy.je(e, "pouzit") or Klavesy.je(e, "otvorit")):
		get_viewport().set_input_as_handled()
		if not Klavesy.je(e, "pouzit"):
			# Otvoriť: debna, skrinka, ale aj prístroj či rozvádzač bez odkladania veci z ruky (ako v pôvodnej hre)
			if ciel and ciel["druh"] == "svorka" and not zamok:
				var drz = sel
				sel = null
				_svorka(ciel["id"])
				sel = drz
				return
			if not (ciel and ciel["druh"] == "kont"):
				return
		pouzi()


func _unhandled_input(e: InputEvent) -> void:
	if not ui.v_hre() or _spustam or miestnost == null:
		return      # kým sa dom stavia, nemá sa čo ovládať (rada by hľadala rozvádzač, ktorý ešte nestojí)
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE:
			ui.ukaz_pauzu()
		elif Klavesy.je(e, "foto"):
			fotak.zapni()
		elif Klavesy.je(e, "mapa"):
			if v_dedine:
				ui.prepni_mapu()
			else:
				ui.oznam(JZ.t("Mapa dediny je vonku – po dokončení zákazky vyjdi dverami von."), 3.0)
		elif v_dedine:
			pass   # v dedine nie je inventár ani úlohy
		elif Klavesy.je(e, "ulohy"):
			ui.prepni_ulohy()
		elif Klavesy.je(e, "vyhodit"):
			vyhod()
		elif Klavesy.je(e, "rada"):
			prepni_radu()
		elif Klavesy.je(e, "batoh"):
			ui.ukaz_batoh()
		elif Klavesy.policko(e) >= 0:
			vyber(Klavesy.policko(e))
	elif e is InputEventMouseButton and e.pressed and not v_dedine:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			sync_hot()
			var zoznam: Array = [null] + hot.filter(func(x): return x != null)
			var i: int = zoznam.find(sel)
			i = (i + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1) + zoznam.size()) % zoznam.size()
			sel = zoznam[i]
			ui.obnov()



# --- automatické skúšanie (spúšťa sa z príkazového riadku) -----------------------------

func _bod(id: String) -> Dictionary:
	for b in el.meracie_body():
		if b["id"] == id:
			return b
	return {}


## Skúška hry s kamarátom: host / guest / guest2 (spúšťa sa z príkazového riadku).
func _mp_test(rola: String) -> void:
	var t0 := Time.get_ticks_msec()
	if rola == "host":
		siet.zaloz(0, "TEST2")
		var vyhodil := false
		while Time.get_ticks_msec() - t0 < 70000:
			await get_tree().create_timer(2.0).timeout
			if not vyhodil and siet.druhy >= 2 and miestnost:
				vyhodil = true
				dostan("box", {"drop": 1})
				vyhod("box")
			print("TEST H ws=", siet.ws.get_ready_state() if siet.ws else -1, " srv=", siet.SERVER, " druhy=", siet.druhy, " ziskane=", ziskane, " zem=", na_zemi.values().map(func(q): return q["t"]), " nechaj=", siet.nechaj, " inv=", inv)
	else:
		await get_tree().create_timer(1.0).timeout
		siet.pripoj("TEST2")
		while not (miestnost and ui.hud.visible and siet.druhy >= 2) and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().process_frame
		await get_tree().create_timer(3.0).timeout
		if rola == "guest":
			for c in klik.duplicate():
				if c["druh"] == "predmet" and c["t"] != "tester" and not c["uzol"].get_meta("info").has("zem"):
					await _zober(c)
					break
			inv["tester"] = 1
			ziskane["tester"] = 1
			dostan("c15")
			await get_tree().create_timer(3.0).timeout
			print("TEST G inv=", inv, " ziskane=", ziskane, " zem=", na_zemi.size())
			siet.odpoj()
			await get_tree().create_timer(1.0).timeout
		else:
			print("TEST G2 inv=", inv, " ziskane=", ziskane, " zem=", na_zemi.values().map(func(q): return q["t"]))
	get_tree().quit()


## Automaticky prejde celú kapitolu správnym postupom (na skúšanie).
## Miesto štartu bez nábytku: keď na štarte niečo stojí (napr. stolička pri okrúhlom stole),
## hráč sa objaví na najbližšom voľnom mieste, aby sa hneď nezasekol.
func _volny_start(p: Vector3) -> Vector3:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ss := get_viewport().get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var tv := CapsuleShape3D.new()
	tv.radius = 0.3
	tv.height = 1.6
	q.shape = tv
	q.exclude = [hrac.get_rid()]
	for r in [0.0, 0.2, 0.35, 0.5, 0.7, 0.9, 1.2, 1.5, 1.9]:
		var n := 1 if r == 0.0 else 16
		for i in n:
			var a := TAU * i / n
			var x: float = p.x + sin(a) * r
			var z: float = p.z + cos(a) * r
			if absf(x) > Miestnost.W - 0.4 or absf(z) > Miestnost.D - 0.4:
				continue
			q.transform = Transform3D(Basis(), Vector3(x, 0.9, z))
			if ss.intersect_shape(q, 1).is_empty():
				return Vector3(x, 0, z)
	return p


## Hosť sa v hre pre dvoch postaví vedľa hostiteľa, nie doňho (len tam, kam sa od neho dá aj dôjsť). Uložený stav domu mu
## dá presne hostiteľovu polohu.
func _start_vedla(p: Vector3) -> Vector3:
	for bok in [Vector3(0.9, 0, 0), Vector3(-0.9, 0, 0), Vector3(0, 0, 0.9), Vector3(0, 0, -0.9)]:
		var v: Vector3 = await _volny_start(p + bok)
		var d := Vector2(v.x - p.x, v.z - p.z).length()
		if d < 0.6 or d > 1.5:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var tv := CapsuleShape3D.new()
		tv.radius = 0.28
		tv.height = 1.6
		q.shape = tv
		q.exclude = [hrac.get_rid()]
		q.transform = Transform3D(Basis(), Vector3(p.x, 0.9, p.z))
		q.motion = Vector3(v.x - p.x, 0, v.z - p.z)
		if get_viewport().get_world_3d().direct_space_state.cast_motion(q)[0] >= 0.99:
			return v
	return p


# --- test: kapitola ako hráč (pozícia, krížik, Použiť) ------------------------------------

var _volne := {}        # bunka mriežky -> voľná pre hráča
var _dosiahnut := {}    # bunka -> dá sa na ňu dôjsť zo štartu
const BUNKA := 0.1


func _bunka(x: float, z: float) -> Vector2i:
	return Vector2i(roundi(x / BUNKA), roundi(z / BUNKA))


## Mriežka miest, kde hráč stojí bez zrážky s nábytkom, a ktoré sú dosiahnuteľné zo štartu.
func _mapa_pohybu(start: Vector3) -> void:
	await get_tree().physics_frame
	var ss := get_viewport().get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var tv := CapsuleShape3D.new()
	tv.radius = 0.28
	tv.height = 1.6
	q.shape = tv
	q.exclude = [hrac.get_rid()]
	_volne = {}
	for ix in range(-39, 40):
		for iz in range(-29, 30):
			q.transform = Transform3D(Basis(), Vector3(ix * BUNKA, 0.9, iz * BUNKA))
			_volne[Vector2i(ix, iz)] = ss.intersect_shape(q, 1).is_empty()
	_dosiahnut = {}
	var b0 := _bunka(start.x, start.z)
	if not _volne.get(b0, false):
		q.transform = Transform3D(Basis(), Vector3(start.x, 0.9, start.z))
		for r in ss.intersect_shape(q, 8):
			var co = r["collider"]
			var sh = co.shape_owner_get_owner(co.shape_find_owner(r["shape"])) if co is CollisionObject3D else null
			print("TEST HT štart je v prekážke: ", co.name, " tvar=", sh.name if sh else "?", " poz=", sh.global_position if sh is Node3D else "?", " ", sh.shape if sh is CollisionShape3D else "")
	var fronta: Array = [b0]
	_dosiahnut[b0] = true
	while not fronta.is_empty():
		var b: Vector2i = fronta.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = b + d
			if _volne.get(n, false) and not _dosiahnut.has(n):
				_dosiahnut[n] = true
				fronta.append(n)
	print("TEST HT voľné=", _volne.values().count(true), " dosiahnuteľné=", _dosiahnut.size())


## Postaví hráča na dosiahnuteľné miesto pred bod a namieri naň krížik. Vráti true, ak krížik zameria `c`.
func _podid(c: Dictionary, bod: Vector3) -> bool:
	var naj := []
	for r in [0.7, 0.9, 1.1, 1.3, 0.55, 1.5, 1.7, 1.8]:
		for i in 24:
			var a := TAU * i / 24.0
			var x: float = bod.x + sin(a) * r
			var z: float = bod.z + cos(a) * r
			if _dosiahnut.has(_bunka(x, z)):
				naj.append(Vector3(x, 0, z))
	for pos in naj:
		var yaw := atan2(pos.x - bod.x, pos.z - bod.z)
		hrac.umiestni(pos, yaw)
		var oko: Vector3 = hrac.kamera.global_position
		hrac.pitch = atan2(bod.y - oko.y, Vector2(bod.x - oko.x, bod.z - oko.z).length())
		hrac._otoc()
		await get_tree().process_frame
		await get_tree().process_frame
		if ciel == c or (ciel != null and c["druh"] == "svorka" and ciel["druh"] == "svorka" and ciel["id"] == c["id"]):
			if naj.size() < 12 or pos.distance_to(Vector3(bod.x, 0, bod.z)) > 1.35:
				print("TEST HT zďaleka: ", _meno_testu(c), " z ", pos, " vzdialenosť ", snappedf(pos.distance_to(Vector3(bod.x, 0, bod.z)), 0.01), " miest ", naj.size())
			return true
	return false


func _meno_testu(c: Dictionary) -> String:
	match c["druh"]:
		"predmet":
			return "predmet " + str(c.get("t", ""))
		"kont":
			return "debna/skrinka " + str(c["id"])
		"miesto":
			return JZ.t("miesto ") + str(c["m"]["id"])
		"svorka":
			return JZ.t("svorka ") + str(c["id"])
	return c["druh"]


## Test dosahu: z koľkých miest, kam sa dá dôjsť, vidno a dosiahnuť každé miesto montáže.
func _dosah_test() -> void:
	await get_tree().create_timer(0.5).timeout
	await _mapa_pohybu(hrac.global_position)
	if argy.has("mapa"):
		for iz in range(-29, 30):
			var r := ""
			for ix in range(-39, 40):
				var bb := Vector2i(ix, iz)
				r += "." if _dosiahnut.has(bb) else ("o" if _volne.get(bb, false) else "#")
			print("TEST DOSAH ", "%5.1f " % (iz * BUNKA), r)
	var zle := 0
	for c in klik.duplicate():
		if c["druh"] != "miesto":
			continue
		var acc: String = c["m"]["acc"]
		inv[acc] = 1
		sel = acc
		var bod: Vector3 = obrys(c["uzol"]).get_center()
		var blizko := 0
		var ok := 0
		var naj := 99.0
		var kde := Vector3.ZERO
		for b in _dosiahnut:
			var pos := Vector3(b.x * BUNKA, 0, b.y * BUNKA)
			var vzd := Vector2(pos.x - bod.x, pos.z - bod.z).length()
			if vzd > DOSAH or vzd < 0.3:
				continue
			blizko += 1
			hrac.umiestni(pos, atan2(pos.x - bod.x, pos.z - bod.z))
			var oko: Vector3 = hrac.kamera.global_position
			hrac.pitch = atan2(bod.y - oko.y, Vector2(bod.x - oko.x, bod.z - oko.z).length())
			hrac._otoc()
			await get_tree().process_frame
			await get_tree().process_frame
			if ciel == c:
				ok += 1
				if vzd < naj:
					naj = vzd
					kde = pos
		if ok < 25:
			zle += 1
		print("TEST DOSAH ", _meno_testu(c), " bod=", bod.snappedf(0.01), " miest v dosahu=", blizko, " zamerateľných=", ok, " najbližšie=", snappedf(naj, 0.01), " z ", kde)
	print("TEST DOSAH HOTOVO kapitola=", int(argy.get("kapitola", "0")), " zle=", zle)


func _hrac_test() -> void:
	var zle: Array = []
	await get_tree().create_timer(0.5).timeout
	await _mapa_pohybu(hrac.global_position)
	# 1. debny, skrinky a materiál
	for kolo in 6:
		var nieco := false
		for c in klik.duplicate():
			if c["druh"] == "kont" and not miestnost.kontajnery[c["id"]]["otvoreny"]:
				nieco = true
				if await _podid(c, obrys(c["uzol"]).get_center()):
					pouzi()
					await get_tree().create_timer(0.9).timeout
				else:
					zle.append("nedá sa zamerať: " + _meno_testu(c))
					await _otvor(miestnost.kontajnery[c["id"]])
		for c in klik.duplicate():
			if c["druh"] == "predmet" and is_instance_valid(c["uzol"]) and c["uzol"].is_visible_in_tree():
				nieco = true
				if await _podid(c, obrys(c["uzol"]).get_center()):
					pouzi()
					await get_tree().create_timer(0.45).timeout
				else:
					zle.append("nedá sa zamerať: " + _meno_testu(c))
					await _zober(c)
		if not nieco:
			break
	var chyba_mat: Array = []
	for t in potrebne():
		if inv.get(t, 0) < int(potrebne()[t]) and not IT.get(t, {}).get("cable", 0):
			chyba_mat.append(t)
	print("TEST HT materiál: inv=", inv, " chýba=", chyba_mat)
	# 2. montáž
	for c in klik.duplicate():
		if c["druh"] != "miesto":
			continue
		var acc: String = c["m"]["acc"]
		if inv.get(acc, 0) <= 0:
			zle.append(JZ.t("chýba materiál na montáž: ") + acc)
			continue
		var i := hot.find(acc)
		if sel != acc:
			if i >= 0:
				vyber(i + 1)
			else:
				sel = acc
		var sel0 = sel
		if await _podid(c, obrys(c["uzol"]).get_center()):
			pouzi()
			await get_tree().create_timer(0.3).timeout
			var tt := 0
			while zamok and tt < 300:
				await get_tree().process_frame
				tt += 1
			if not namontovane.has(c["m"]["id"]):
				zle.append(JZ.t("montáž sa nepodarila: %s (sel=%s, zamok=%s)") % [c["m"]["id"], sel0, zamok])
		else:
			zle.append("nedá sa zamerať: " + _meno_testu(c))
	print("TEST HT namontované ", namontovane.size(), "/", k.get("mounts", []).size())
	# 3. vypnúť a overiť (meranie má vlastný test), potom káble ako hráč
	prepni_istic("main")
	el.zmeraj(_bod("IN1"), _bod("N"))
	el.zmeraj(_bod("o:main:0"), _bod("N"))
	el.zmeraj(_bod("o:main:0"), _bod("PE"))
	for m in mods:
		if m["t"] != "main":
			el.zmeraj(_bod("o:%s:0" % m["id"]), _bod("N"))
			el.zmeraj(_bod("o:%s:0" % m["id"]), _bod("PE"))
	for w in k.get("wires", []):
		sel = w[2]
		for kon in [w[0], w[1]]:
			var cs = null
			for c in klik:
				if c["druh"] == "svorka" and c["id"] == kon:
					cs = c
			if cs == null:
				zle.append(JZ.t("svorka nie je klikateľná: ") + kon)
				_svorka(kon)
				continue
			if await _podid(cs, svorky[kon]["p"]):
				pouzi()
			else:
				zle.append("nedá sa zamerať: svorka " + kon)
				_svorka(kon)
			await get_tree().process_frame
	print("TEST HT káble ", kable.size(), "/", k.get("wires", []).size())
	print("TEST HT problémy=", zle.size())
	for z in zle:
		print("TEST HT   ", z)
	if argy.has("cely") or argy.has("polovica"):
		return   # ďalej meranie, rozvádzač a prístroje myšou (ui_panel, ui_zapoj), potom zapnutie
	if not hlavny:
		prepni_istic("main")   # riešenie si hlavný vypínač vypne samo
	await _vyries()


## Test: náhodné akcie zvedavého hráča – hľadá pády a chyby skriptu, nie správne riešenie.
func _chaos(krokov: int, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var log_ := func(t: String): print("TEST CH ", t)
	for i in krokov:
		if miestnost == null:
			await get_tree().process_frame
			continue
		var a := r.randi() % 16
		var obr = ui.obr
		if obr.otvorena() and r.randf() < 0.75:
			# obrazovka je otvorená: klikať, ťahať, stláčať tlačidlá
			var kr = null
			for n in obr.find_children("*", "Control", true, false):
				var sc = n.get_script()
				if sc == preload("res://skripty/zapojenie_kresba.gd") or sc == preload("res://skripty/panel_kresba.gd"):
					if n.is_visible_in_tree():
						kr = n
			var b := r.randi() % 4
			if kr != null and b < 3:
				var vel: Vector2 = kr.size
				var p1 := Vector2(r.randf() * vel.x, r.randf() * vel.y)
				var p2 := Vector2(r.randf() * vel.x, r.randf() * vel.y) if b == 1 else p1
				log_.call("%d myš %s→%s v %s" % [i, p1.round(), p2.round(), obr.druh])
				var mb := InputEventMouseButton.new()
				mb.button_index = MOUSE_BUTTON_LEFT if r.randf() < 0.9 else MOUSE_BUTTON_RIGHT
				mb.pressed = true
				mb.position = p1
				kr._gui_input(mb)
				if b == 1:
					var mm := InputEventMouseMotion.new()
					mm.position = p2
					kr._gui_input(mm)
				var mb2 := mb.duplicate()
				mb2.pressed = false
				mb2.position = p2
				kr._gui_input(mb2)
			else:
				var tl: Array = obr.find_children("*", "BaseButton", true, false).filter(func(x): return x.is_visible_in_tree() and not x.disabled)
				if not tl.is_empty():
					var t = tl[r.randi() % tl.size()]
					log_.call("%d tlačidlo „%s“ v %s" % [i, t.get("text") if t.get("text") != null else t.name, obr.druh])
					t.emit_signal("pressed")
			for f in 2:
				await get_tree().process_frame
			continue
		match a:
			0, 1, 2, 3:
				var kand: Array = klik.filter(func(c): return is_instance_valid(c["uzol"]) and c["uzol"].is_visible_in_tree())
				if kand.is_empty():
					continue
				var c = kand[r.randi() % kand.size()]
				ciel = c
				log_.call("%d použi %s (v ruke %s)" % [i, _meno_testu(c), sel])
				if not zamok:
					pouzi()
			4, 5:
				var moz: Array = [null] + inv.keys()
				sel = moz[r.randi() % moz.size()]
				log_.call("%d v ruke %s" % [i, sel])
			6:
				log_.call("%d vyber políčko" % i)
				vyber(r.randi() % 6)
			7:
				var ids: Array = ["main"] + mods.map(func(m): return m["id"])
				var id: String = ids[r.randi() % ids.size()]
				log_.call("%d istič %s" % [i, id])
				prepni_istic(id)
			8:
				log_.call("%d vyhoď" % i)
				vyhod()
			9:
				log_.call("%d čelovka/rada/úlohy" % i)
				[func(): hrac.prepni_lampu(), func(): prepni_radu(), func(): ui.prepni_ulohy()][r.randi() % 3].call()
			10:
				log_.call("%d batoh" % i)
				if ui.batoh_okno and ui.batoh_okno.visible:
					ui.zavri_batoh()
				else:
					ui.ukaz_batoh()
			11:
				log_.call("%d zavri obrazovku" % i)
				if obr.otvorena():
					obr.zavri()
			12:
				if r.randf() < 0.15 and not (siet and siet.zapnute()):
					log_.call("%d ulož a načítaj" % i)
					var st := stav_slovnik()
					await spusti(kap_i, false, JSON.parse_string(JSON.stringify(st)))
			13:
				var d: Array = el.zariadenia()
				var id2: String = d[r.randi() % d.size()]
				log_.call("%d otvor %s" % [i, id2])
				sel = null
				_svorka(id2)
			14, 15:
				# kábel: správny spoj správnym káblom, iným káblom, náhodné konce alebo len prvý koniec
				var w: Array = k["wires"][r.randi() % k["wires"].size()]
				var kab: Array = inv.keys().filter(func(x): return je_kabel(x))
				var druh := r.randi() % 4
				sel = w[2] if druh == 0 or kab.is_empty() else kab[r.randi() % kab.size()]
				var kon: Array = svorky.keys()
				var a1: String = w[0] if druh < 2 else kon[r.randi() % kon.size()]
				var b1: String = w[1] if druh < 2 else kon[r.randi() % kon.size()]
				log_.call("%d kábel %s %s–%s (druh %d)" % [i, sel, a1, b1, druh])
				_svorka(a1)
				if druh != 3:
					_svorka(b1)
		for f in 2:
			await get_tree().process_frame
	print("TEST CH hotové kroky=%d kapitola=%d hotovo=%s" % [krokov, kap_i + 1, hotovo])


## --tulanie=sekundy: hráč sa náhodne túla – chodí, behá, skáče, čupí a naráža do všetkého. Hlási, keď uviazne,
## prepadne sa, vylezie privysoko alebo sa dostane mimo miesta, kde má byť. Ide aj v dedine (--dedina=0).
## Spúšťa sa s prepínačom enginu --fixed-fps 60, vtedy čas beží tak rýchlo, ako stíha procesor.
func _tulanie(sekund: float, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var smery := ["vpred", "vzad", "vlavo", "vpravo"]
	var mn := Vector3.INF
	var mx := -Vector3.INF
	var zle := {}
	var cas := 0.0
	var draha := 0.0
	var stoji := 0.0
	var kotva: Vector3 = hrac.global_position
	var hore := {}
	var pocty := func() -> String: return "obj=%d uzly=%d siroty=%d pamäť=%.0f MB" % [Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() / 1048576.0]
	var pred: String = pocty.call()
	hrac.aktivny = true
	while cas < sekund:
		for s in smery:
			Input.action_release(s)
		Input.action_press("vpred" if r.randf() < 0.75 else smery[r.randi() % 4])
		if r.randf() < 0.3:
			Input.action_press(smery[2 + r.randi() % 2])
		if r.randf() < 0.5:
			Input.action_press("beh")
		else:
			Input.action_release("beh")
		if r.randf() < 0.12:
			Input.action_press("cupnut")
		else:
			Input.action_release("cupnut")
		hrac.yaw += r.randf_range(-1.6, 1.6) if r.randf() < 0.7 else r.randf_range(-PI, PI)
		hrac._otoc()
		var usek := r.randf_range(0.4, 2.2)
		var t := 0.0
		while t < usek:
			if r.randf() < 0.03:
				Input.action_press("skok")
			var p0: Vector3 = hrac.global_position
			await get_tree().physics_frame
			Input.action_release("skok")
			var p: Vector3 = hrac.global_position
			t += 1.0 / Engine.physics_ticks_per_second
			draha += Vector2(p.x - p0.x, p.z - p0.z).length()
			mn = mn.min(p)
			mx = mx.max(p)
			if p.y < -0.25:
				zle["prepad pri %.1f %.1f" % [p.x, p.z]] = true
				hrac.umiestni(Vector3(0, 0, 1.8), 0.0)
			if hrac.is_on_floor() and p.y > 0.35:
				hore["%.0f,%.0f" % [p.x, p.z]] = maxf(hore.get("%.0f,%.0f" % [p.x, p.z], 0.0), snappedf(p.y, 0.05))
		cas += usek
		if hrac.global_position.distance_to(kotva) > 0.25:
			kotva = hrac.global_position
			stoji = 0.0
		else:
			stoji += usek
			if stoji > 14.0:
				var smv := range(8).map(func(i): return Vector3(sin(i * PI / 4), 0, cos(i * PI / 4))).filter(func(d): return not hrac.test_move(hrac.global_transform, d * 0.3))
				zle["uviazol pri %.2f %.2f %.2f (voľné smery %s, dráha skoku %s)" % [kotva.x, kotva.y, kotva.z, smv, not hrac.test_move(hrac.global_transform, Vector3(0, 0.5, 0))]] = true
				print("TEST TUL okolo: ", miestnost.pevne.filter(func(b): return b.grow(0.4).has_point(kotva + Vector3(0, 0.3, 0))))
				hrac.umiestni(Vector3(0, 0, 1.8) if not v_dedine else Vector3(12.5, 0, -2.2), 0.0)
				stoji = 0.0
	for s in smery + ["beh", "cupnut"]:
		Input.action_release(s)
	print("TEST TUL pred: ", pred, " po: ", pocty.call())
	print("TEST TUL %s dráha=%.0f m x=%.2f..%.2f y=%.2f..%.2f z=%.2f..%.2f stál vyššie=%s zle=%s" % ["dedina" if v_dedine else str(kap_i + 1), draha, mn.x, mx.x, mn.y, mx.y, mn.z, mx.z, hore, zle.keys()])


## --mp_chaos=N (hostiteľ aj hosť): obaja N krokov naraz náhodne vyčíňajú, potom kapitolu spolu dokončia. Žiadna vec
## sa nesmie stratiť a na konci musia mať obaja to isté.
func _mp_chaos_test(krokov: int) -> void:
	while miestnost == null or _spustam or not v_kapitole or siet.druhy < 2:
		await get_tree().process_frame
	var hos: bool = siet.som_hostitel
	var kto := "hostiteľ" if hos else "hosť"
	var vady: Array = []
	var cakaj := func(podm: Callable, s: float) -> bool:
		var do_ms := Time.get_ticks_msec() + int(s * 1000.0)
		while not podm.call():
			if Time.get_ticks_msec() > do_ms:
				return false
			await get_tree().process_frame
		return true
	await _chaos(krokov, int(argy.get("seed", "1")) * 2 + (1 if hos else 0))
	print("TEST MPCH ", kto, " dovyčíňal, životy=", zivoty, " hotovo=", hotovo)
	await get_tree().create_timer(9.0).timeout       # kamarát ešte dobieha; prípadný reštart po treťom zásahu sa dokončí
	await cakaj.call(func(): return miestnost != null and not _spustam and not zamok, 30.0)
	ui.obr.zavri()
	if ui.batoh_okno and ui.batoh_okno.visible:
		ui.zavri_batoh()
	caka = null
	if hlavny:
		prepni_istic("main")
	for kolo in 4:
		for id in miestnost.kontajnery:
			if not miestnost.kontajnery[id]["otvoreny"]:
				await _otvor(miestnost.kontajnery[id])
		for c in klik.duplicate():
			if c["druh"] == "predmet" and is_instance_valid(c["uzol"]):
				await cakaj.call(func(): return not zamok, 5.0)
				await _zober(c)
		for c in klik.duplicate():
			if c["druh"] == "miesto" and is_instance_valid(c["uzol"]):
				sel = c["m"]["acc"]
				if inv.get(sel, 0) > 0:
					await cakaj.call(func(): return not zamok, 5.0)
					await _montuj(c["m"])
		await get_tree().create_timer(1.5).timeout
	await cakaj.call(func(): return namontovane.size() >= k["mounts"].size(), 15.0)
	if namontovane.size() < k["mounts"].size():
		vady.append("nenamontované %s, u mňa %s, na zemi %s" % [k["mounts"].filter(func(m): return not namontovane.has(m["id"])).map(func(m): return m["id"]), inv, na_zemi])
	if hos:
		el.zmeraj(_bod("IN1"), _bod("N"))
		el.zmeraj(_bod("o:main:0"), _bod("N"))
		el.zmeraj(_bod("o:main:0"), _bod("PE"))
		for m in mods:
			if m["t"] != "main":
				el.zmeraj(_bod("o:%s:0" % m["id"]), _bod("N"))
				el.zmeraj(_bod("o:%s:0" % m["id"]), _bod("PE"))
	await get_tree().create_timer(3.0).timeout
	for w in k["wires"]:
		if not kable.has(w[0] + "|" + w[1]) and inv.get(w[2], 0) > 0:
			sel = w[2]
			_svorka(w[0])
			_svorka(w[1])
			caka = null
			ui.obr.zavri()
			await get_tree().create_timer(0.6 if hos else 0.8).timeout
	sel = null
	if not await cakaj.call(func(): return kable.size() >= k["wires"].size(), 15.0):
		vady.append("káble %d/%d, u mňa %s %s" % [kable.size(), k["wires"].size(), inv, metre])
	# hosť položí, čo má (ističe, svorky), hostiteľ si to pozbiera
	if not hos:
		for x in inv.keys():
			while x != "tester" and inv.get(x, 0) > 0:
				vyhod(x)
				await get_tree().create_timer(0.3).timeout
	else:
		await get_tree().create_timer(6.0).timeout
		for c in klik.duplicate():
			if c["druh"] == "predmet" and is_instance_valid(c["uzol"]):
				await _zober(c)
	if hos and vady.is_empty():
		for d in el.zariadenia():
			await _zapoj_podla_rady(d)
			ui.obr.zavri()
			if not el.hotove(d) or not el.chyby(d).is_empty():
				vady.append("%s nie je hotové: %s" % [d, el.chyby(d)])
		await cakaj.call(func(): return siet.druhy_pri == "", 15.0)
		prepni_istic("main")
		for m in mods:
			if not m["on"]:
				prepni_istic(m["id"])
		for d in el.zariadenia():
			if el.je_vypinac(d) and svietidla().any(func(x): return not samo.vyskusane(x) and d in samo.ovladace(x)):
				prepni_vypinac(d)
				await get_tree().create_timer(0.6).timeout
	if vady.is_empty() and not await cakaj.call(func(): return hotovo, 150.0):
		vady.append("nie je hotovo: svieti=%s chyba=%s ističe=%s vyp=%s" % [svieti, posledna_chyba, mods.map(func(m): return m["on"]), vyp])
	await get_tree().create_timer(4.0).timeout
	var sub := FileAccess.open("/tmp/mpch_%s.json" % ("h" if hos else "g"), FileAccess.WRITE)
	if sub:
		sub.store_string(JSON.stringify(preload("res://skripty/zhoda.gd").plocho(stav_slovnik()), " ", true))
		sub.close()
	if not vady.is_empty():
		vady.append("inv=%s zem=%s mods=%s zobrate=%d/%d druhý=%s" % [inv, na_zemi.values().map(func(q): return q["t"]), mods.map(func(m): return "%s:%s@%d" % [m["id"], m["t"], m["slot"]]), zobrate.size(), k["items"].size(), siet.stav_druheho.get("inv")])
	print("TEST MPCH ", kto, " kapitola=", kap_i + 1, " hotovo=", hotovo, " zle=", vady.size(), " stav=", preload("res://skripty/zhoda.gd").otlacok(preload("res://skripty/zhoda.gd").plocho(stav_slovnik())), " ", vady)
	await get_tree().create_timer(6.0).timeout
	get_tree().quit()


## --po_chaose (spolu s --chaos): po náhodnom vyčíňaní sa kapitola stále musí dať dokončiť – nazbierať, čo leží po zemi,
## dotiahnuť chýbajúce káble a zvyšok zapojiť len podľa rady. Nič sa nesmie stratiť ani zaseknúť.
## Kábla musí stačiť na každé poradie a každé dovolené zapojenie do série, inak by hráč kapitolu nedokončil.
func _kabel_test() -> void:
	for m in k["mounts"]:
		for c in klik.duplicate():
			if c["druh"] == "miesto" and c["m"]["id"] == m["id"]:
				klik.erase(c)
				_osad(m, c["uzol"])
	var druhy := {}
	for w in k["wires"]:
		druhy[w[2]] = true
	for d in druhy:
		var mam := 0.0
		for it in k["items"]:
			if it["t"] == d:
				mam += float(it.get("m", IT[d].get("m", 30)))
		var naj := [0.0, "", 0]
		_kabel_najhorsi(d, 0.0, "", naj)
		# to isté poradie naozaj natiahnuť, aj s uložením zo staršej verzie (30 m na kotúči)
		if mam < naj[0] + 12.0:
			var zal: Array = k["wires"].duplicate(true)
			zobrate = range(k["items"].size())
			hlavny = false
			inv[d] = 1
			metre[d] = 30.0
			for usek in str(naj[1]).strip_edges().split(" "):
				sel = d
				caka = null
				_svorka(usek.split("–")[0])
				_svorka(usek.split("–")[1])
				if not kable.has(usek.replace("–", "|")):
					print("TEST KAB  ZLE: %s sa nenatiahlo: %s" % [usek, ui.oznam_l.text])
			for x in kable.keys():
				kable.erase(x)
			k["wires"].clear()
			k["wires"].append_array(zal)
		print("TEST KAB kapitola=%d %s mám %.0f m, najhoršie poradie %.1f m (%d možností)%s %s" % [kap_i + 1, d, mam, naj[0], naj[2], "  ZLE: nestačí" if naj[0] > mam else "", naj[1]])


## Hráč nemusí robiť veci v poradí zo zoznamu úloh: zapojí kus krabice, potom natiahne ďalší kábel, zatvorí kryt, zapne istič, skúsi,
## vypne… Rozumné úkony v náhodnom poradí; kapitola sa potom musí dať dokončiť.
func _poradie_test(kolko: int) -> void:
	var ja_kap := kap_i
	var zle := 0
	for kolo in kolko:
		await spusti(ja_kap, false)
		var r := RandomNumberGenerator.new()
		r.seed = hash([int(argy.get("seed", "1")), ja_kap, kolo])
		Engine.time_scale = 8.0
		var denik: Array = []
		for krok in 140:
			if hotovo or zivoty <= 0:
				break
			await get_tree().process_frame
			if zamok:
				continue
			var a := r.randi() % 100
			if a < 12:
				for id in miestnost.kontajnery:
					if not miestnost.kontajnery[id]["otvoreny"]:
						denik.append("otvorí " + id)
						await _otvor(miestnost.kontajnery[id])
						break
			elif a < 34:
				var veci: Array = klik.filter(func(c): return c["druh"] == "predmet" and is_instance_valid(c["uzol"]))
				if not veci.is_empty():
					denik.append("zoberie " + str(veci[0]["t"]))
					await _zober(veci[r.randi() % veci.size()])
			elif a < 46:
				var miesta: Array = klik.filter(func(c): return c["druh"] == "miesto" and inv.get(c["m"]["acc"], 0) > 0)
				if not miesta.is_empty():
					var m: Dictionary = miesta[r.randi() % miesta.size()]["m"]
					sel = m["acc"]
					denik.append("namontuje " + str(m["id"]))
					await _montuj(m)
			elif a < 54:
				denik.append("hlavný %s" % (not hlavny))
				prepni_istic("main")
				if not hlavny:
					el.zmeraj(_bod("IN1"), _bod("N"))
					el.zmeraj(_bod("o:main:0"), _bod("N"))
					el.zmeraj(_bod("o:main:0"), _bod("PE"))
			elif a < 60:
				var ist: Dictionary = mods[r.randi() % mods.size()]
				if ist["t"] != "main":
					denik.append("istič %s %s" % [ist["id"], not ist["on"]])
					prepni_istic(ist["id"])
			elif a < 78:
				var w: Array = k["wires"][r.randi() % k["wires"].size()]
				var uzly := {}
				for x in k["wires"]:
					if _podpis(x) == _podpis(w):
						uzly[x[0]] = 1
						uzly[x[1]] = 1
				if inv.get(w[2], 0) > 0 and not hlavny and okP:
					var a1: String = uzly.keys()[r.randi() % uzly.size()]
					var b1: String = uzly.keys()[r.randi() % uzly.size()]
					if a1 != b1:
						denik.append("kábel %s–%s" % [a1, b1])
						sel = w[2]
						_svorka(a1)
						_svorka(b1)
						caka = null
						ui.obr.zavri()
			else:
				var d: String = el.zariadenia()[r.randi() % el.zariadenia().size()]
				if not hlavny and okP and (d == "panel" or namontovane.has(d)) and (not el.zily(d).is_empty() or d == "panel" and el.treba_osadit() > 0) and (el.pristroj(d) != "box" or inv.has("wago")):
					var n := r.randi_range(1, 30)
					denik.append("zapája %s (%d)" % [d, n])
					await _zapoj_podla_rady(d, n)
					ui.obr.zavri()
		sel = null
		if zivoty <= 0:
			continue
		if not hotovo:
			await _dokonci_po_chaose()
		if not hotovo:
			zle += 1
			print("TEST POR zle: kapitola %d kolo %d: %s" % [ja_kap + 1, kolo, " | ".join(denik)])
	print("TEST POR HOTOVO kapitola=%d kôl=%d zle=%d" % [ja_kap + 1, kolko, zle])


## Každé dovolené zapojenie do série (iný strom káblov) sa musí dať aj zapojiť a kapitola dokončiť.
func _strom_test() -> void:
	var ja_kap := kap_i
	var druhy := {}
	for w in k["wires"]:
		druhy[w[2]] = true
	var stromy := []
	for d in druhy:
		_vsetky_stromy(d, [], stromy)
	var zle := 0
	var najviac_dr := 0
	for st in stromy:
		await spusti(ja_kap, false)
		await get_tree().process_frame
		for i in k["items"].size():      # všetok materiál rovno do batohu
			for c in klik.duplicate():
				if c["druh"] == "predmet" and int(c["uzol"].get_meta("info")["idx"]) == i:
					await _zober(c)
		for id in miestnost.kontajnery:
			if not miestnost.kontajnery[id]["otvoreny"]:
				await _otvor(miestnost.kontajnery[id])
		for c in klik.duplicate():
			if c["druh"] == "predmet" and is_instance_valid(c["uzol"]):
				await _zober(c)
		Engine.time_scale = 8.0
		for c in klik.duplicate():
			if c["druh"] == "miesto":
				sel = c["m"]["acc"]
				await _montuj(c["m"])
		if hlavny:
			prepni_istic("main")
		el.zmeraj(_bod("IN1"), _bod("N"))
		el.zmeraj(_bod("o:main:0"), _bod("N"))
		el.zmeraj(_bod("o:main:0"), _bod("PE"))
		var nejde := ""
		for h in st[1]:
			sel = st[0]
			caka = null
			_svorka(h[0])
			_svorka(h[1])
			if not kable.has(h[0] + "|" + h[1]) and not kable.has(h[1] + "|" + h[0]):
				nejde += "kábel %s sa nenatiahol: %s; " % [h, ui.oznam_l.text]
		await _dokonci_po_chaose()
		var drazok := 0
		for t in _kabel_uzly.values():
			var dr = t.get_node_or_null("Drazka") if is_instance_valid(t) else null
			drazok += dr.get_meta("useky", []).size() if dr else 0
		najviac_dr = maxi(najviac_dr, drazok)
		if argy.has("strom_uloz"):
			ULOZ.zapis_text(JSON.stringify(stav_slovnik()), "%s_%d.json" % [str(argy["strom_uloz"]), stromy.find(st)])
		if not hotovo:
			zle += 1
			print("TEST STR zle: kapitola %d, %s %s: %s" % [ja_kap + 1, st[0], st[1], nejde])
	if najviac_dr > Miestnost.MAX_DRAZOK:
		zle += 1
		print("TEST STR zle: drážok je %d, na steny sa ich zmestí %d" % [najviac_dr, Miestnost.MAX_DRAZOK])
	print("TEST STR HOTOVO kapitola=%d stromov=%d zle=%d drážok najviac %d" % [ja_kap + 1, stromy.size(), zle, najviac_dr])


## Všetky množiny káblov, ku ktorým sa dá prísť: [druh, [[od, do], …]]
func _vsetky_stromy(druh: String, cesta: Array, von: Array) -> void:
	var este := false
	var uzly := {}
	for w in k["wires"]:
		if w[2] == druh:
			uzly[w[0]] = 1
			uzly[w[1]] = 1
	var u: Array = uzly.keys()
	for i in u.size():
		for j in range(i + 1, u.size()):
			var wires0: Array = k["wires"].duplicate(true)
			var w = null
			for x in k["wires"]:
				if (x[0] == u[i] and x[1] == u[j]) or (x[0] == u[j] and x[1] == u[i]):
					w = x
			if w == null:
				w = _flex_kabel(u[i], u[j], true)
			if w != null and w[2] == druh and not kable.has(w[0] + "|" + w[1]):
				este = true
				var h := [w[0], w[1]]
				kable[h[0] + "|" + h[1]] = PackedVector3Array()
				_vsetky_stromy(druh, cesta + [h], von)
				kable.erase(h[0] + "|" + h[1])
			k["wires"].clear()
			k["wires"].append_array(wires0)
	if este:
		return
	var podpis := func(c: Array) -> Array:
		var o: Array = c.map(func(x): return str(x))
		o.sort()
		return o
	if not von.any(func(x): return x[0] == druh and podpis.call(x[1]) == podpis.call(cesta)):
		von.append([druh, cesta])


func _kabel_najhorsi(druh: String, spolu: float, cesta: String, naj: Array) -> void:
	var este := false
	var uzly := {}
	for w in k["wires"]:
		if w[2] == druh:
			uzly[w[0]] = 1
			uzly[w[1]] = 1
	var u: Array = uzly.keys()
	for i in u.size():
		for j in range(i + 1, u.size()):
			var wires0: Array = k["wires"].duplicate(true)
			var w = null
			for x in k["wires"]:
				if (x[0] == u[i] and x[1] == u[j]) or (x[0] == u[j] and x[1] == u[i]):
					w = x
			if w == null:
				w = _flex_kabel(u[i], u[j])
			if w != null and w[2] == druh and not kable.has(w[0] + "|" + w[1]):
				este = true
				var body := K.najlepsia_trasa(svorky[w[0]], svorky[w[1]], k, kable.values())
				kable[w[0] + "|" + w[1]] = body
				_kabel_najhorsi(druh, spolu + K.dlzka(body), cesta + " %s–%s" % [w[0], w[1]], naj)
				kable.erase(w[0] + "|" + w[1])
			k["wires"].clear()
			k["wires"].append_array(wires0)
	if not este:
		naj[2] += 1
		if spolu > naj[0]:
			naj[0] = spolu
			naj[1] = cesta


func _okno_test(wh: Vector2i) -> void:
	get_window().size = wh
	if DisplayServer.get_name() == "headless":
		get_window().min_size = Vector2i(16, 16)
		get_window().min_size = wh
	for i in 6:
		await get_tree().process_frame


## Kde čo na obrazovke je (len viditeľné prvky rozhrania).
func _rozlozenie() -> Dictionary:
	var o := {}
	for n in ui.find_children("*", "Control", true, false):
		if n.is_visible_in_tree() and n.modulate.a > 0.02 and not n.is_queued_for_deletion():
			var cesta := ""
			var x: Node = n
			while x != ui and x != null:      # mená vytvorených prvkov majú číslo, ktoré sa vždy mení
				cesta = x.get_class() + str(x.get_index()) + "/" + cesta
				x = x.get_parent()
			o[cesta] = n.get_global_rect()
	return o


## Okno sa zväčší, zmenší alebo prepne na celú obrazovku, kým je niečo otvorené: všetko musí byť tam, kde by bolo, keby sa
## obrazovka otvorila až v novej veľkosti.
func _velkost_test() -> void:
	ui.hud.visible = true
	var box: String = el.zariadenia().filter(func(d): return d != "panel")[0]
	var obrazovky := {
		"hra": [func(): pass, func(): pass],
		"pauza": [func(): ui.ukaz_pauzu(), func(): ui.menu.visible = false; hrac.aktivny = true],
		"batoh": [func(): ui.ukaz_batoh(), func(): ui.zavri_batoh()],
		"zapojenie": [func(): ui.obr.otvor_zapojenie(box), func(): ui.obr.zavri()],
		"rozvádzač": [func(): ui.obr.otvor_zapojenie("panel"), func(): ui.obr.zavri()],
		"karta ističov": [func(): ui.obr.otvor_panel(), func(): ui.obr.zavri()],
		"meranie": [func(): ui.obr.otvor_meranie(), func(): ui.obr.zavri()],
	}
	var spat := func(): ui.menu.visible = false
	obrazovky.merge({
		"menu": [func(): ui.ukaz_menu(kapitoly), spat], "novinky": [func(): ui.ukaz_novinky(kapitoly), spat], "kapitoly": [func(): ui.ukaz_kapitoly(kapitoly), spat],
		"pomoc": [func(): ui.ukaz_pomoc(spat), spat], "klávesy": [func(): ui.ukaz_klavesy(true), spat], "nastavenia": [func(): ui.ukaz_nastavenia(true), spat],
		"online": [func(): ui.ukaz_online(kapitoly), spat], "hrdina": [func(): ui.ukaz_hrdinu(kapitoly, true), spat], "koniec": [func(): ui.ukaz_koniec_kapitoly(), spat],
		"jazyk": [func(): ui.ukaz_vyber_jazyka(), spat], "úraz": [func(): ui.ukaz_uraz(), spat]})
	var zle := 0
	var velkosti := [Vector2i(1600, 900), Vector2i(1024, 768), Vector2i(2560, 1080), Vector2i(1280, 800), Vector2i(1600, 900)]
	for m in obrazovky:
		for i in velkosti.size() - 1:
			await _okno_test(velkosti[i])
			obrazovky[m][0].call()
			for f in 40:
				await get_tree().process_frame
			await _okno_test(velkosti[i + 1])
			for f in 20:
				await get_tree().process_frame
			_cakajuce.clear()
			ui.skry_oznam()      # (dve rôzne hlásenia majú rôznu výšku, tu ide o rozloženie obrazovky)
			await get_tree().process_frame
			var a := _rozlozenie()
			obrazovky[m][1].call()
			for f in 40:
				await get_tree().process_frame
			obrazovky[m][0].call()
			for f in 40:
				await get_tree().process_frame
			ui.skry_oznam()
			await get_tree().process_frame
			var b := _rozlozenie()
			obrazovky[m][1].call()
			for f in 40:
				await get_tree().process_frame
			var ine := []
			for x in b:
				if not a.has(x) or a[x].position.distance_to(b[x].position) > 2.0 or a[x].size.distance_to(b[x].size) > 2.0:
					ine.append("%s malo byť %s je %s" % [x, b[x], a.get(x)])
			if not ine.is_empty():
				zle += 1
				print("TEST VEL zle: %s, okno %s → %s, iné %d z %d: %s" % [m, velkosti[i], velkosti[i + 1], ine.size(), b.size(), ine[0]])
	print("TEST VEL HOTOVO kapitola=%d zle=%d" % [kap_i + 1, zle])


## Skrutka sa ešte krúti a hráč obrazovku zavrie a hneď otvorí, alebo hru vypne: aj potom sa musí dať odskrutkovať a dotiahnuť.
func _skrutka_test() -> void:
	var zle := 0
	for d in ["panel"] + namontovane.keys():
		for stav in ["on", "loose"]:
			var c: Dictionary = el.kryt(d)
			c["st"] = stav
			c["s"] = c["s"].map(func(_x): return 2 if stav == "on" else 3)
			for sposob in ["zavrieť", "načítať"]:
				ui.obr.otvor_zapojenie(d)
				await get_tree().process_frame
				var kr = _kresba_zapojenia()
				kr._toc_skrutku(0)
				await get_tree().process_frame
				if sposob == "načítať":
					ui.obr.zrus()
					await spusti(kap_i, false, JSON.parse_string(JSON.stringify(stav_slovnik())))
				else:
					ui.obr.zavri()
				ui.obr.otvor_zapojenie(d)
				await get_tree().process_frame
				kr = _kresba_zapojenia()
				c = el.kryt(d)
				for i in c["s"].size():
					while kr.anim != null:
						await get_tree().process_frame
					var ktora = kr._skrutka_pod(kr._skrutky()[i])
					if ktora != null:
						kr._toc_skrutku(ktora)
				for i in 120:
					await get_tree().process_frame
				if c["st"] != ("off" if stav == "on" else "on"):
					zle += 1
					print("TEST SKR zle: %s, kryt %s, %s → %s" % [d, stav, sposob, c])
				ui.obr.zavri()
				c["st"] = stav
				c["s"] = c["s"].map(func(_x): return 2 if stav == "on" else 3)
			c["st"] = "on"
			c["s"] = c["s"].map(func(_x): return 2)
	# zásah prúdom pri veľmi nízkej plynulosti: hlava sa len trhne, nesmie sa pretočiť
	for kolko in [0.016, 0.1, 0.14, 0.5]:
		hrac.trhni(Vector2(0.05, 0.03))
		var naj := 0.0
		for i in 60:
			hrac._process(kolko)
			naj = maxf(naj, hrac._trh.length())
		if naj > 0.35 or hrac._trh.length() > 0.01 or not is_finite(naj):
			zle += 1
			print("TEST SKR zle: trhnutie hlavou pri snímke %.3f s: najviac %s, nakoniec %s" % [kolko, naj, hrac._trh])
	print("TEST SKR HOTOVO kapitola=%d zle=%d" % [kap_i + 1, zle])


## Hráč môže hru zavrieť po ktoromkoľvek úkone. Prejde kapitolu (aj s náhodným vyčíňaním, --chaos=N), z každého úkonu si nechá
## uloženie a potom z vybraných uložení hru načíta: stav musí byť do bodky rovnaký a kapitola sa musí dať dokončiť.
func _krok_ulozenie_test(kolko: int) -> void:
	_kroky_stavov = []
	# --krok_medzi: okno sa dá zavrieť aj uprostred pohybu, berie sa stav z každej snímky
	if argy.has("krok_medzi"):
		get_tree().process_frame.connect(func():
			if _kroky_stavov != null:
				_zapamataj_krok())
	if argy.has("chaos"):
		await _chaos(int(argy["chaos"]), int(argy.get("seed", "1")))
	await _dokonci_po_chaose()
	var stavy: Array = _kroky_stavov
	_kroky_stavov = null
	var ja_kap := kap_i
	var zle := 0
	var skusene := 0
	for i in stavy.size():
		if not platny_stav(JSON.parse_string(stavy[i])):
			zle += 1
			print("TEST KU neplatný stav po kroku ", i, ": ", stavy[i])
	var krok := maxf(1.0, stavy.size() / float(maxi(1, kolko)))
	var f := 0.0
	while f < stavy.size():
		var i := int(f)
		f += krok
		skusene += 1
		Engine.time_scale = 1.0
		var st = JSON.parse_string(stavy[i])
		var ma: Dictionary = JSON.parse_string(stavy[i])
		if int(ma["zivoty"]) <= 0:
			continue
		await spusti(ja_kap, false, st)
		await get_tree().process_frame
		var je: Dictionary = JSON.parse_string(JSON.stringify(stav_slovnik()))
		var ine: Array = []
		for x in ma["kryt"]:
			preload("res://skripty/zapojenie_kresba.gd").vrat_skrutky(ma["kryt"][x])      # skrutka uprostred krútenia
			ma["kryt"][x]["s"] = ma["kryt"][x]["s"].map(func(v): return float(v))
		if ma["sel"] != null and not ma["inv"].has(ma["sel"]):
			ma["sel"] = null
		for q in [ma, je]:
			if q.has("porucha"):
				q["porucha"].erase("cas")
			for x in ["hot", "batoh"]:      # spodný rad a batoh sa dorovnajú pri kreslení
				q.erase(x)
			for x in ["namontovane", "kable", "zobrate", "otvorene", "zdv"]:      # na poradí nezáleží
				q[x].sort()
			for kk in ["tp", "wg", "rt"]:      # prázdny záznam je to isté ako žiadny
				for id in q[kk].keys():
					if q[kk][id].is_empty():
						q[kk].erase(id)
		for kk in ma:
			if kk != "poz" and JSON.stringify(ma[kk], "", true) != JSON.stringify(je.get(kk), "", true):
				ine.append("%s: malo byť %s je %s" % [kk, JSON.stringify(ma[kk]).left(160), JSON.stringify(je.get(kk)).left(160)])
		if not ine.is_empty():
			zle += 1
			print("TEST KU po kroku %d/%d sa načítalo iné: %s" % [i, stavy.size(), " ; ".join(ine)])
		await _dokonci_po_chaose()
		if not hotovo:
			zle += 1
			print("TEST KU po kroku %d/%d sa nedá dokončiť; stav: %s" % [i, stavy.size(), stavy[i]])
	print("TEST KU HOTOVO kapitola=%d krokov=%d skúšané=%d zle=%d" % [ja_kap + 1, stavy.size(), skusene, zle])


func _dokonci_po_chaose() -> void:
	Engine.time_scale = 8.0
	var vady: Array = []
	for i in 40:
		await get_tree().process_frame
	if zivoty <= 0 or ui.menu.visible:
		await odznova()
		for i in 30:
			await get_tree().process_frame
	if hotovo:
		print("TEST PCH kapitola=%d hotová už počas vyčíňania" % (kap_i + 1))
		return
	ui.obr.zavri()
	if ui.batoh_okno and ui.batoh_okno.visible:
		ui.zavri_batoh()
	var cas := func(podm: Callable) -> void:
		for i in 400:
			if podm.call():
				return
			await get_tree().process_frame
	await cas.call(func(): return not zamok)
	if not porucha.is_empty():
		# nočná porucha: stačí ju opraviť podľa rady (všetko je natiahnuté a namontované)
		if not hlavny:
			prepni_istic("main")      # oprava sa začína vypnutím hlavného vypínača
		caka = null
		for c in klik.duplicate():      # čo predtým zahodil na zem (bez svoriek sa krabica neotvorí)
			if c["druh"] == "predmet" and is_instance_valid(c["uzol"]):
				await cas.call(func(): return not zamok)
				await _zober(c)
		vady = await _oprav_poruchu()
		await get_tree().create_timer(4.0).timeout
		if not hotovo:
			vady.append("nie je hotovo: zlé=%s príznaky=%s ističe=%s svetlá=%s vyp=%s" % [POR.zle(self), POR.priznaky(self), mods.map(func(m): return m["on"]), svietidla().map(func(x): return samo.vyskusane(x)), vyp])
		print("TEST PCH kapitola=%d porucha=%d hotovo=%s zle=%d %s" % [kap_i + 1, int(porucha["n"]), hotovo, vady.size(), vady])
		return
	for id in miestnost.kontajnery:
		if not miestnost.kontajnery[id]["otvoreny"]:
			await _otvor(miestnost.kontajnery[id])
	for kolo in 3:
		for c in klik.duplicate():
			if c["druh"] == "predmet" and is_instance_valid(c["uzol"]):
				await cas.call(func(): return not zamok)
				await _zober(c)
	for c in klik.duplicate():
		if c["druh"] == "miesto":
			sel = c["m"]["acc"]
			if inv.get(sel, 0) > 0:
				await cas.call(func(): return not zamok)
				await _montuj(c["m"])
	var ch: Array = k["mounts"].filter(func(m): return not namontovane.has(m["id"])).map(func(m): return m["id"])
	if not ch.is_empty():
		vady.append("nenamontované %s, v batohu %s, na zemi %s" % [ch, inv, klik.filter(func(c): return c["druh"] == "predmet").map(func(c): return c["t"])])
	if hlavny:
		prepni_istic("main")
	el.zmeraj(_bod("IN1"), _bod("N"))
	el.zmeraj(_bod("o:main:0"), _bod("N"))
	el.zmeraj(_bod("o:main:0"), _bod("PE"))
	for m in mods:
		if m["t"] != "main":
			el.zmeraj(_bod("o:%s:0" % m["id"]), _bod("N"))
			el.zmeraj(_bod("o:%s:0" % m["id"]), _bod("PE"))
	caka = null
	# nie vždy v poradí zo schémy: niekedy inou dovolenou cestou (zásuvky každá zvlášť, svetlá do série naopak…)
	var rs := RandomNumberGenerator.new()
	rs.seed = hash([kap_i, int(argy.get("seed", "0")), _spusteni])
	for pokus in rs.randi_range(0, 10):
		var w: Array = k["wires"][rs.randi() % k["wires"].size()]
		var uzly := {}
		for x in k["wires"]:
			if _podpis(x) == _podpis(w):
				uzly[x[0]] = 1
				uzly[x[1]] = 1
		var a: String = uzly.keys()[rs.randi() % uzly.size()]
		var b: String = uzly.keys()[rs.randi() % uzly.size()]
		if a != b and inv.get(w[2], 0) > 0 and _flex_najdi(a, b) != null:
			sel = w[2]
			_svorka(a)
			_svorka(b)
			caka = null
			ui.obr.zavri()
	for w in k["wires"]:
		if not kable.has(w[0] + "|" + w[1]):
			if inv.get(w[2], 0) <= 0:
				vady.append("chýba kábel %s na %s|%s" % [w[2], w[0], w[1]])
				continue
			sel = w[2]
			_svorka(w[0])
			_svorka(w[1])
			if not kable.has(w[0] + "|" + w[1]):
				vady.append("kábel %s|%s sa nenatiahol: %s" % [w[0], w[1], ui.oznam_l.text])
				caka = null
			ui.obr.zavri()
	sel = null
	if vady.is_empty():
		for d in el.zariadenia():
			await _zapoj_podla_rady(d)
			ui.obr.zavri()
			if not el.hotove(d) or not el.chyby(d).is_empty():
				vady.append("%s nie je hotové: %s" % [d, el.chyby(d)])
		prepni_istic("main")
		for m in mods:
			if not m["on"]:
				prepni_istic(m["id"])
		for kolo in 2:
			for d in el.zariadenia():
				if el.je_vypinac(d) and svietidla().any(func(x): return not samo.vyskusane(x) and d in samo.ovladace(x)):
					prepni_vypinac(d)
		await get_tree().create_timer(4.0).timeout
		if not hotovo:
			vady.append("nie je hotovo: svieti=%s chyba=%s ističe=%s svetlá=%s rada=%s" % [svieti, posledna_chyba, mods.map(func(m): return m["on"]), svietidla().map(func(x): return samo.vyskusane(x)), _rada()[0]])
	print("TEST PCH kapitola=%d hotovo=%s zle=%d %s" % [kap_i + 1, hotovo, vady.size(), vady])


## Test: náhodné klikanie po menu, dialógoch a obrazovkách a náhodné klávesy.
## --stavy_test: každá kapitola má vlastné uloženie, dá sa z nej odísť do dediny a vrátiť sa, Esc a F11 v menu.
## Spúšťa sa s prázdnym domovským priečinkom (kontrola.sh).
## Okno hry zavreté v ľubovoľnej chvíli: počas načítavania, po prehre, z menu, po začatí odznova.
func _zavretie_test(over: Callable, cakaj: Callable) -> void:
	var zavri := func(): _notification(NOTIFICATION_WM_CLOSE_REQUEST)
	zmaz_stavy()
	await spusti(1, false)
	await cakaj.call(func(): return hrac.aktivny)
	dostan("box")
	dostan("wago")
	zavri.call()
	var mal = nacitaj_stav(1)
	over.call("zavretie počas hry neuložilo prácu", mal != null and int(mal["inv"].get("box", 0)) == 1)
	ui.ukaz_pauzu()
	ui.ukaz_menu(kapitoly)
	# zavretie v každej snímke načítavania: uložená práca musí ostať, aká bola
	var pred := FileAccess.get_file_as_string(_subor_stavu(1, false))
	vstup(1)
	var snimok := 0
	var zmenene := 0
	while _spustam or not hrac.aktivny:
		if _spustam:
			zavri.call()
			snimok += 1
			if FileAccess.get_file_as_string(_subor_stavu(1, false)) != pred:
				zmenene += 1
		if ui._dlg_bezi:
			ui.dalej.emit()
		await get_tree().process_frame
	over.call("zavretie počas načítavania prepísalo prácu (%d z %d snímok)" % [zmenene, snimok], zmenene == 0 and snimok > 0)
	over.call("po načítaní chýba predmet", int(inv.get("box", 0)) == 1)
	# začať odznova a hneď zavrieť
	odznova()
	for x in 400:
		if not _spustam:
			break
		zavri.call()
		await get_tree().process_frame
	await cakaj.call(func(): return not _spustam and hrac.aktivny)
	var po = nacitaj_stav(1)
	over.call("zahodená práca sa vrátila", po == null or int(po["inv"].get("box", 0)) == 0)
	# prehra a zavretie na obrazovke úrazu aj z menu
	zivoty = 1
	zasah()
	zavri.call()
	over.call("prehratá kapitola sa uložila hneď", nacitaj_stav(1) == null)
	await get_tree().create_timer(1.6).timeout
	zavri.call()
	ui.ukaz_menu(kapitoly)
	zavri.call()
	over.call("prehratá kapitola sa uložila z menu", nacitaj_stav(1) == null)
	# nová hra z menu: rozrobená prvá kapitola sa zahodí
	await spusti(0, false)
	await cakaj.call(func(): return hrac.aktivny)
	dostan("box")
	ui.ukaz_pauzu()
	ui.ukaz_menu(kapitoly)
	over.call("odchod do menu neuložil prácu", nacitaj_stav(0) != null)
	zmaz_kapitolu(0)
	zavri.call()
	over.call("zahodená prvá kapitola sa vrátila", nacitaj_stav(0) == null)
	# klik na Menu, kým sa kapitola ešte len stavia, nesmie hráča nechať stáť
	spusti(1, false)
	while _spustam:
		ui.ukaz_menu(kapitoly)
		await get_tree().process_frame
	over.call("menu počas načítavania zastavilo hráča", await cakaj.call(func(): return not _spustam and v_kapitole and hrac.aktivny and not ui.menu.visible))
	print("TEST ZAVRETIE snímok načítavania %d" % snimok)


func _stavy_test() -> void:
	var zle := []
	var over := func(co: String, ok: bool):
		if argy.has("kroky_log"):
			print("TEST STAVY krok ", co, ": ", ok)
		if not ok:
			zle.append(co)
	var klaves := func(kc: int, alt := false):
		for pr in [true, false]:
			var ev := InputEventKey.new()
			ev.keycode = kc
			ev.physical_keycode = kc
			ev.alt_pressed = alt
			ev.pressed = pr
			Input.parse_input_event(ev)
			await get_tree().process_frame
		for x in 3:
			await get_tree().process_frame
	var cakaj := func(podm: Callable) -> bool:
		var do_ms := Time.get_ticks_msec() + 40000
		while not podm.call():
			if ui._dlg_bezi:
				ui.dalej.emit()
			if Time.get_ticks_msec() > do_ms:
				return false
			await get_tree().process_frame
		return true
	var tlacidlo := func(text: String) -> bool:
		for bt in ui.menu.find_children("*", "Button", true, false):
			if bt.is_visible_in_tree() and (bt.text == text or bt.find_children("*", "Label", true, false).any(func(l): return l.text == text)):
				bt.pressed.emit()
				return true
		return false
	zapis_postup("odomknute", 3)
	zapis_postup("hviezdy", {"0": 3, "1": 2, "2": 3})
	zapis_postup("posledna", 3)
	zapis_postup("dedina_videna", true)
	await _zavretie_test(over, cakaj)
	# staré uloženie z verzie 1.140 sa presunie
	DirAccess.make_dir_recursive_absolute(STAVY)
	await spusti(1, false)
	await cakaj.call(func(): return hrac.aktivny)
	dostan("wago")
	_ulozit = false
	_zapis_stav()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(_subor_stavu(1, false)), ProjectSettings.globalize_path(SUBOR_STAV))
	_rozohrane = null
	over.call("staré uloženie sa neprenieslo", nacitaj_stav(1) != null and not FileAccess.file_exists(SUBOR_STAV) and rozohrana(1))
	# druhá kapitola popri prvej
	vstup(3)
	over.call("kapitola 4 nenabehla", await cakaj.call(func(): return v_kapitole and not _spustam and kap_i == 3 and hrac.aktivny and not ui._dlg_bezi))
	dostan("box")
	_zapis_stav()
	over.call("dve rozohrané kapitoly", rozohrana(1) and rozohrana(3) and int(nacitaj_stav()["i"]) == 3)
	# z pauzy do dediny a späť cez dvere
	await klaves.call(KEY_ESCAPE)
	over.call("Esc neotvoril pauzu", ui.menu.visible)
	await klaves.call(KEY_ESCAPE)
	over.call("Esc nezavrel pauzu", not ui.menu.visible and hrac.aktivny)
	ui.ukaz_pauzu()
	over.call("chýba Odísť do dediny", tlacidlo.call(JZ.t("Odísť do dediny")))
	over.call("neprišiel do dediny", await cakaj.call(func(): return v_dedine and not _spustam and hrac.aktivny))
	await get_tree().create_timer(0.5).timeout
	over.call("v dedine nemá čo mávať zákazník", klient == null)
	for c in klik:
		if c["druh"] == "dom" and int(c["kap"]) == 3:
			ciel = c
	over.call("výzva pri dverách: " + _text_vyzvy(), _text_vyzvy().contains(JZ.t(" – pokračovať v práci: ")))
	_vojdi(3)
	over.call("nevošiel do domu", await cakaj.call(func(): return v_kapitole and not _spustam and kap_i == 3 and hrac.aktivny))
	over.call("stratil sa predmet", int(inv.get("box", 0)) == 1)
	# kartička kapitoly pokračuje tam, kde sa skončilo
	ui.ukaz_pauzu()
	ui.ukaz_menu(kapitoly)
	ui.ukaz_kapitoly(kapitoly)
	await get_tree().process_frame
	over.call("odznak Rozohraná", ui.menu.find_children("*", "Label", true, false).filter(func(l): return l.text == JZ.t("Rozohraná")).size() == 2)
	over.call("kartička", tlacidlo.call(JZ.t(str(kapitoly[1]["short"]))))
	over.call("kapitola 2 nenabehla", await cakaj.call(func(): return v_kapitole and not _spustam and kap_i == 1 and hrac.aktivny))
	over.call("kapitola 2 nepokračuje", int(inv.get("wago", 0)) == 1)
	# odznova až na druhý klik
	ui.ukaz_pauzu()
	tlacidlo.call(JZ.t("Reštartovať kapitolu"))
	await get_tree().create_timer(0.3).timeout
	over.call("odznova hneď na prvý klik", ui.menu.visible and int(inv.get("wago", 0)) == 1)
	tlacidlo.call(JZ.t("Naozaj začať odznova?"))
	await get_tree().create_timer(0.3).timeout
	over.call("odznova nenabehla", await cakaj.call(func(): return v_kapitole and not _spustam and hrac.aktivny))
	over.call("odznova nezahodila staré", int(inv.get("wago", 0)) == 0)
	over.call("druhá kapitola zostala", rozohrana(3))
	# späť klávesom Esc a celá obrazovka klávesom F11 a Alt + Enter
	ui.ukaz_pauzu()
	ui.ukaz_nastavenia(true)
	var cela0 := bool(nastavenia["cela"])
	await klaves.call(KEY_F11)
	over.call("F11", bool(nastavenia["cela"]) != cela0 and ui.menu.find_child("Prepinac_cela", true, false).button_pressed != cela0)
	await klaves.call(KEY_ENTER, true)
	over.call("Alt + Enter", bool(nastavenia["cela"]) == cela0)
	ui.menu.find_child("Posuvnik_hlasitost", true, false).value = 33.0
	await get_tree().create_timer(0.9).timeout
	var cf := ConfigFile.new()
	cf.load("user://nastavenia.cfg")
	over.call("posuvník sa neuložil sám", int(cf.get_value("nastavenia", "hlasitost", 0)) == 33)
	await klaves.call(KEY_ESCAPE)
	over.call("Esc z nastavení do pauzy", ui.menu.find_child("SirokeMenu", true, false) == null and ui.menu.visible)
	await klaves.call(KEY_ESCAPE)
	over.call("Esc z pauzy do hry", not ui.menu.visible)
	print("TEST STAVY ", "OK" if zle.is_empty() else str(zle))


func _menu_chaos(krokov: int, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var klavesy := [KEY_ESCAPE, KEY_E, KEY_F, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_B, KEY_H, KEY_U, KEY_L, KEY_Q, KEY_ENTER, KEY_SPACE, KEY_TAB, KEY_W, KEY_X]
	var stats := {"tl": 0, "kl": 0, "rada": 0, "kap": 0}
	for i in krokov:
		var a := r.randf()
		if a < 0.55:
			var nap := func(x) -> String:
				var tx := str(x.get("text")) if x.get("text") != null else ""
				for l in x.find_children("*", "Label", true, false):
					tx += " " + l.text
				return tx.strip_edges()
			var tl: Array = ui.find_children("*", "BaseButton", true, false).filter(func(x): return x.is_visible_in_tree() and not x.disabled and not nap.call(x).contains("Ukončiť") and not nap.call(x).contains(JZ.t("Ukončiť hru")))
			if not tl.is_empty():
				var t = tl[r.randi() % tl.size()]
				print("TEST MC %d tlačidlo „%s“" % [i, nap.call(t).replace("\n", " ").left(50)])
				stats["tl"] += 1
				if t is CheckButton or (t is Button and t.toggle_mode):
					t.button_pressed = not t.button_pressed
				t.emit_signal("pressed")
		elif a < 0.9:
			var kc: int = klavesy[r.randi() % klavesy.size()]
			print("TEST MC %d kláves %s" % [i, OS.get_keycode_string(kc)])
			stats["kl"] += 1
			for pr in [true, false]:
				var ev := InputEventKey.new()
				ev.keycode = kc
				ev.physical_keycode = kc
				ev.pressed = pr
				Input.parse_input_event(ev)
				await get_tree().process_frame
		else:
			if miestnost and k and not v_dedine:
				stats["rada"] += 1
				_rada()
				_text_vyzvy()
		if miestnost and v_kapitole:
			stats["kap"] += 1
		for f in 3:
			await get_tree().process_frame
		# väčšinou počká, kým sa izba či dedina načíta – inak by sa test do hry nikdy nedostal
		if _spustam and r.randf() < 0.85:
			var do_ms := Time.get_ticks_msec() + 40000
			while _spustam and Time.get_ticks_msec() < do_ms:
				await get_tree().process_frame
			if _spustam:
				print("TEST MC %d ZLE: načítavanie sa neskončilo" % i)
			await get_tree().create_timer(0.4).timeout
		if r.randf() < 0.06:
			var posuvniky: Array = ui.find_children("*", "Range", true, false).filter(func(x): return x is Slider and x.is_visible_in_tree())
			if not posuvniky.is_empty():
				var po = posuvniky[r.randi() % posuvniky.size()]
				print("TEST MC %d posuvník %s" % [i, po.name])
				po.value = lerpf(po.min_value, po.max_value, r.randf())
		if r.randf() < 0.02:
			await get_tree().create_timer(1.5).timeout   # nech dobehnú animácie a dialógy
	print("TEST MC hotové kroky=%d %s" % [krokov, stats])


func _rk(tag: String) -> void:
	if argy.has("rada_kroky"):
		print("TEST RK [", tag, "] ", _rada()[0])


## --rad_snimok=počet:krok – snímky zákazníka po rozsvietení, tak ako ich vidí hráč (spolu s --vyries a --cakaj).
func _rad_snimok() -> void:
	var p: PackedStringArray = str(argy["rad_snimok"]).split(":")
	while not _posledne_svieti or klient == null:
		await get_tree().process_frame
	print("TEST RAD svieti")
	for i in int(p[0]):
		if not is_instance_valid(klient):
			break
		_pozri_na(klient.global_position + Vector3(0, 1.0, 0), 0.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_r%d.png" % [str(argy["snimka"]).trim_suffix(".png"), i])
		for f in int(p[1]):
			await get_tree().process_frame
	print("TEST RAD hotovo")


## --pribeh_test: celý príbeh na jeden záťah tak, ako ho zažije hráč: hlavné tlačidlo v menu, dialógy, dvanásť zákaziek,
## východ dverami, dedina, ďalší dom so žltou značkou, vedľajšia úloha a záverečná oslava. Sleduje aj pamäť.
## Spúšťa sa s prázdnym domovským priečinkom (HOME=/tmp/…) a s --jazyk_prvy=sk, aby začínal úplne nový hráč.
var _pribeh_vety: Array = []


func _pribeh_test() -> void:
	Engine.time_scale = float(argy.get("rychlo", "8")) if str(argy.get("rychlo", "8")).is_valid_float() else 8.0
	ui.riadok_dialogu.connect(func(kto, _n):
		if kto != "":
			_pribeh_vety.append("%s: %s" % [kto, ui.dlg_text.text]))
	var pokracuje := [true]
	var dalej := func() -> void:
		while pokracuje[0]:
			await get_tree().create_timer(0.35).timeout
			if ui._dlg_bezi:
				ui.dalej.emit()
	dalej.call()
	var cakaj := func(podm: Callable, s: float) -> bool:
		var do_ms := Time.get_ticks_msec() + int(s * 1000.0)
		while not podm.call():
			if Time.get_ticks_msec() > do_ms:
				return false
			await get_tree().process_frame
		return true
	var zle := 0
	ui.ukaz_menu(kapitoly)
	# nový hráč ide stále hlavným (modrým) tlačidlom, kým sa nezačne prvá kapitola
	for krok in 12:
		await get_tree().create_timer(1.0).timeout
		if v_kapitole or _spustam:
			break
		var hl = null
		var napisy: Array = []
		for bt in ui.menu.find_children("*", "Button", true, false):
			if bt.is_visible_in_tree():
				var np: Array = bt.find_children("*", "Label", true, false).map(func(l): return l.text)
				napisy.append(("*" if bt.has_meta("hlavne") else "") + (bt.text if bt.text != "" else " ".join(np)))
				if hl == null and bt.has_meta("hlavne") and not bt.disabled:
					hl = bt
		print("TEST PRIBEH obrazovka ", krok + 1, ": ", napisy)
		if hl:
			hl.pressed.emit()
	var poradie: Array = range(hlavnych())
	if str(argy["pribeh_test"]) == "vedlajsia":
		for j in range(kapitoly.size() - 1, hlavnych() - 1, -1):
			poradie.insert(poradie.find(int(kapitoly[j]["od"]) - 1) + 1, j)      # každú vedľajšiu úlohu spraví hneď, ako sa odomkne
	for n in poradie.size():
		var i: int = poradie[n]
		if not await cakaj.call(func(): return v_kapitole and not _spustam and kap_i == i and hrac != null and hrac.aktivny and not ui._dlg_bezi, 90.0):
			print("TEST PRIBEH zle: kapitola ", i + 1, " sa nezačala (v_kapitole=", v_kapitole, " kap=", kap_i + 1, " dialóg=", ui._dlg_bezi, ")")
			zle += 1
			break
		var uvod := _pribeh_vety.size()
		if argy.has("kroky_log"):
			print("TEST PRIBEH ", i + 1, " úvod: ", _pribeh_vety)
		_pribeh_vety.clear()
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
		await _vyries()
		if not await cakaj.call(func(): return ui.menu.visible and hotovo and not ui._dlg_bezi, 60.0):
			print("TEST PRIBEH zle: kapitola ", i + 1, " neskončila (svieti=", svieti, " hotovo=", hotovo, " chyba=", posledna_chyba, ")")
			zle += 1
			break
		var tl := ""
		for bt in ui.menu.find_children("*", "Button", true, false):
			if bt.has_meta("hlavne") and bt.is_visible_in_tree():
				tl = JZ.t("Vyjsť do dediny")
				bt.pressed.emit()
				break
		await get_tree().process_frame
		# zastávka pod holým nebom dvere nemá – tlačidlo vedie rovno do dediny
		if tl == "" or miestnost == null or (miestnost.vychod == null and str(k.get("scena", "")) != "zastavka" and not _spustam and not v_dedine):
			print("TEST PRIBEH zle: kapitola ", i + 1, " nemá cestu von")
			zle += 1
			break
		if miestnost.vychod != null and not v_dedine:
			await _vyjdi_von()
		if not await cakaj.call(func(): return v_dedine and not _spustam, 60.0):
			print("TEST PRIBEH zle: po kapitole ", i + 1, " nie som v dedine")
			zle += 1
			break
		var stavy: Dictionary = miestnost.stav_kapitol
		if argy.has("kroky_log"):
			print("TEST PRIBEH ", i + 1, " záver: ", _pribeh_vety)
		print("TEST PRIBEH kap=%d viet úvod=%d záver=%d hviezdy=%d objekty=%d uzly=%d siroty=%d pamäť=%.0f MB dedina=%s" % [i + 1, uvod, _pribeh_vety.size(), int(citaj_postup("hviezdy", {}).get(str(i), 0)), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() / 1048576.0, str(stavy)])
		_pribeh_vety.clear()
		await get_tree().create_timer(3.0).timeout
		if n + 1 < poradie.size():
			_vojdi(poradie[n + 1])
	# záverečná oslava
	if zle == 0:
		var ok: bool = await cakaj.call(func(): return miestnost and miestnost.has_node("Ohnostroj") and not ui._dlg_bezi and hrac.aktivny, 90.0)
		await get_tree().create_timer(6.0).timeout
		print("TEST PRIBEH oslava=", ok, " viet=", _pribeh_vety.size(), " ľudí=", get_tree().get_nodes_in_group("klienti").size())
		if not ok:
			zle += 1
		# vedľajšia úloha po príbehu
		for j in kapitoly.size():
			if je_vedlajsia(j):
				_pribeh_vety.clear()
				_vojdi(j)
				var vs: bool = await cakaj.call(func(): return v_kapitole and not _spustam and kap_i == j and hrac.aktivny and not ui._dlg_bezi, 60.0)
				print("TEST PRIBEH vedľajšia=", vs, " ", _pribeh_vety)
				if not vs:
					zle += 1
				await spusti_dedinu(j)
				await cakaj.call(func(): return v_dedine and not _spustam and hrac.aktivny, 60.0)
	pokracuje[0] = false
	Engine.time_scale = 1.0
	print("TEST PRIBEH HOTOVO zle=", zle)


## --zataz_supis: čo je v scéne – trojuholníky, počet uzlov a tiene podľa povrchu (ide aj bez grafiky).
func _zataz_supis() -> void:
	var druhy := {}
	var vsetky: Array = miestnost.find_children("*", "GeometryInstance3D", true, false)
	var korene := {}
	for g in vsetky:
		if g.is_visible_in_tree():
			var kor := str(miestnost.get_path_to(g)).get_slice("/", 0)
			korene[kor] = int(korene.get(kor, 0)) + 1
	var krl: Array = korene.keys().filter(func(q): return korene[q] >= 6)
	krl.sort_custom(func(a1, b1): return korene[a1] > korene[b1])
	print("TEST SUPIS najviac uzlov: ", krl.map(func(q): return "%s=%d" % [q, korene[q]]))
	for g in vsetky:
		if not g.is_visible_in_tree():
			continue
		var tr := 0
		var ks := 1
		var siet: Mesh = null
		if g is MeshInstance3D:
			siet = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh:
			siet = g.multimesh.mesh
			ks = g.multimesh.instance_count if g.multimesh.visible_instance_count < 0 else g.multimesh.visible_instance_count
		if siet == null:
			continue
		for i in siet.get_surface_count():
			var ar := siet.surface_get_arrays(i)
			var ix = ar[Mesh.ARRAY_INDEX]
			tr += (ix.size() if ix != null and ix.size() > 0 else ar[Mesh.ARRAY_VERTEX].size()) / 3
		var m: Material = g.material_override if g.material_override else (g.get_active_material(0) if g is MeshInstance3D and siet.get_surface_count() > 0 else siet.surface_get_material(0))
		var kl := "?"
		if m is ShaderMaterial:
			kl = "shader " + m.shader.resource_path.get_file() + (m.shader.code.left(0) if m.shader.resource_path != "" else " (z kódu)")
		elif m is BaseMaterial3D:
			var tx: Texture2D = m.albedo_texture
			kl = (tx.resource_path.get_file().left(12) if tx and tx.resource_path != "" else ("textúra" if tx else "farba")) + (" priehľadné %d" % m.transparency if m.transparency != 0 else "")
		if g is MultiMeshInstance3D:
			kl = "MM " + kl
		if not druhy.has(kl):
			druhy[kl] = {"n": 0, "tr": 0, "tien": 0, "mena": {}, "ks": 0}
		var q: Dictionary = druhy[kl]
		q["n"] += 1
		q["ks"] += ks
		q["tr"] += tr * ks
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			q["tien"] += tr * ks
		var u: Node = g
		var cesta := str(g.name)
		for j in 3:
			u = u.get_parent()
			if u == miestnost or u == null:
				break
			cesta = str(u.name) + "/" + cesta
		q["mena"][cesta.replace("@", "").left(46)] = tr * ks
	var ks2: Array = druhy.keys()
	ks2.sort_custom(func(x, y): return druhy[x]["tr"] > druhy[y]["tr"])
	print("TEST SUPIS uzlov=", vsetky.size(), " trojuholníkov=", druhy.values().reduce(func(s, x): return s + x["tr"], 0), " v tieňoch=", druhy.values().reduce(func(s, x): return s + x["tien"], 0))
	for x in ks2.slice(0, 26):
		var q: Dictionary = druhy[x]
		var mena: Array = q["mena"].keys()
		mena.sort_custom(func(a, b): return q["mena"][a] > q["mena"][b])
		print("TEST SUPIS %7d tr, tieň %7d, %3d uzlov, %5d ks  %s | %s" % [q["tr"], q["tien"], q["n"], q["ks"], x, ", ".join(mena.slice(0, 3).map(func(a): return "%s=%d" % [a, q["mena"][a]]))])


## --zataz_test=x,z,yaw,pitch: koľko percent času snímky zoberie každý efekt a každý druh povrchu. Meria sa aj softvérovou
## grafikou – čísla sú len pomery, no ukážu, čo je drahé.
func _zataz_test() -> void:
	RenderingServer.render_loop_enabled = true
	if ui.obr:
		ui.obr.visible = false
	var c: Array = Array(str(argy["zataz_test"]).split(",")).map(func(x): return float(x))
	if c.size() == 4:
		hrac.umiestni(Vector3(c[0], 0, c[1]), c[2])
		hrac.pitch = c[3]
		hrac._otoc()
	hrac.aktivny = false
	var meraj := func() -> float:
		# prvé snímky po zmene prekladajú shadre, preto sa nerátajú; z ďalších platí najrýchlejšia
		for i in 3:
			await get_tree().process_frame
		var naj := 1e9
		for i in 4:
			var t0 := Time.get_ticks_usec()
			await get_tree().process_frame
			naj = minf(naj, (Time.get_ticks_usec() - t0) / 1000.0)
		return naj
	for i in 6:
		await get_tree().process_frame
	var e: Environment = miestnost.env
	var svetla_v: Array = miestnost.find_children("*", "Light3D", true, false).filter(func(l): return l.visible and not (l is DirectionalLight3D))
	var skusky: Array = []
	for p in ["volumetric_fog_enabled", "ssao_enabled", "ssil_enabled", "ssr_enabled", "sdfgi_enabled", "glow_enabled", "fog_enabled", "adjustment_enabled"]:
		if e.get(p):
			skusky.append([p, func(): e.set(p, false), func(): e.set(p, true)])
	if miestnost.get("kam_atr") and miestnost.kam_atr.dof_blur_far_enabled:
		skusky.append(["rozostrenie diaľky", func(): miestnost.kam_atr.dof_blur_far_enabled = false, func(): miestnost.kam_atr.dof_blur_far_enabled = true])
	for dl in miestnost.find_children("*", "DirectionalLight3D", true, false):
		if dl.shadow_enabled:
			skusky.append(["tiene mesiaca", func(): dl.shadow_enabled = false, func(): dl.shadow_enabled = true])
	skusky.append(["svetlá (%d)" % svetla_v.size(), func(): svetla_v.map(func(l): l.visible = false), func(): svetla_v.map(func(l): l.visible = true)])
	skusky.append(["čelovka", func(): hrac.celovka.visible = false, func(): hrac.celovka.visible = true])
	if hrac.ruky:
		skusky.append(["ruky", func(): hrac.ruky.visible = false, func(): hrac.ruky.visible = true])
	skusky.append(["obrazovka", func(): ui.hud.visible = false, func(): ui.hud.visible = true])
	var druhy := {}
	for g in miestnost.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var m: Material = g.material_override
		if m == null and g is MeshInstance3D and g.mesh and g.mesh.get_surface_count() > 0:
			m = g.get_active_material(0)
		var kl: String = g.get_class() + ": "
		if m is ShaderMaterial:
			kl += m.shader.resource_path.get_file()
		elif m is BaseMaterial3D:
			var tx: Texture2D = m.albedo_texture
			kl += (tx.resource_path.get_file() if tx and tx.resource_path != "" else ("textúra" if tx else "farba")) + (" priehľadné" if m.transparency != 0 else "")
		else:
			kl += "?"
		if not druhy.has(kl):
			druhy[kl] = []
		druhy[kl].append(g)
	for kl in druhy:
		if argy.has("len_efekty"):
			break
		var zoz: Array = druhy[kl]
		skusky.append([kl + " (%d×)" % zoz.size(), func(): zoz.map(func(g): g.visible = false), func(): zoz.map(func(g): g.visible = true)])
	for i in 25:
		await get_tree().process_frame
	var zaklad: float = await meraj.call()
	print("TEST ZATAZ základ %.0f ms, druhov povrchov %d" % [zaklad, druhy.size()])
	var vys: Array = []
	for s in skusky:
		s[1].call()
		var bez: float = await meraj.call()
		s[2].call()
		var po: float = await meraj.call()
		vys.append([100.0 * ((zaklad + po) / 2.0 - bez) / ((zaklad + po) / 2.0), s[0]])
		zaklad = po
	vys.sort()
	vys.reverse()
	print("TEST ZATAZ základ na konci %.0f ms" % zaklad)
	for x in vys.slice(0, 30):
		print("TEST ZATAZ %5.1f %%  %s" % x)


## --vsetko --tah_test=60: čo stojí ťahanie kábla. Rovnaký pohyb hráča bez kábla, s kotúčom v ruke a s káblom za sebou.
func _tah_test() -> void:
	RenderingServer.render_loop_enabled = true
	if ui.obr:
		ui.obr.visible = false
	hrac.aktivny = false
	var w = null
	for x in k["wires"]:
		if w == null and namontovane.has(x[1]) and (x[0] == "panel" or namontovane.has(x[0])):
			w = x
	if w == null:
		print("TEST TAH niet kábla")
		return
	inv[w[2]] = 1
	metre[w[2]] = 99.0
	var stred: Vector3 = svorky[w[0]]["p"]
	var P0: Vector3 = Vector3(stred.x * 0.45, 0, stred.z * 0.45) if absf(stred.x) > 3.5 or absf(stred.z) > 2.5 else hrac.global_position
	var n := int(argy["tah_test"])
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var meraj := func(meno: String, hyb: bool):
		for i in int(argy.get("tah_rozbeh", "12")):
			await get_tree().process_frame
		var s := {"skript": 0.0, "cpu": 0.0, "gpu": 0.0, "kresieb": 0.0, "tien": 0.0, "tien_tr": 0.0}
		var t0 := Time.get_ticks_usec()
		for i in n:
			if hyb:
				hrac.umiestni(P0 + Vector3(sin(i * 0.09) * 0.35, 0, cos(i * 0.09) * 0.35), 0.4 + sin(i * 0.05) * 0.5)
			await get_tree().process_frame
			s["skript"] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			s["cpu"] += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
			s["gpu"] += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			s["kresieb"] += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			s["tien"] += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			s["tien_tr"] += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / n
		print("TEST TAH %-22s snímka %7.1f ms | skripty %6.2f | kreslenie procesor %6.2f, karta %7.1f | kresieb %5.0f, tiene %5.0f (%.0f tis. tr)" % [meno, ms, s["skript"] / n, s["cpu"] / n, s["gpu"] / n, s["kresieb"] / n, s["tien"] / n, s["tien_tr"] / n / 1000.0])
	hrac.umiestni(P0, 0.4)
	sel = null
	await meraj.call("stojí", false)
	await meraj.call("hýbe sa", true)
	sel = w[2]
	ui.obnov()
	await meraj.call("kotúč v ruke, stojí", false)
	await meraj.call("kotúč v ruke, hýbe sa", true)
	_svorka(w[0])
	print("TEST TAH ťahá z ", caka, " do ", w[1])
	hrac.umiestni(P0, 0.4)
	await meraj.call("ťahá kábel, stojí", false)
	await meraj.call("ťahá kábel, hýbe sa", true)


## --vsetko --tien_test: ktoré svetlo koľko tieňov kreslí v každej snímke, aj keď hráč stojí, a čo sa v izbe hýbe.
func _tien_test() -> void:
	RenderingServer.render_loop_enabled = true
	if ui.obr:
		ui.obr.visible = false
	hrac.aktivny = false
	var rid := get_viewport().get_viewport_rid()
	var tr := func() -> float:
		for i in 5:
			await get_tree().process_frame
		var s := 0.0
		for i in 3:
			await get_tree().process_frame
			s += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		return s / 3000.0
	var spolu: float = await tr.call()
	print("TEST TIEN spolu %.0f tis. trojuholníkov na snímku" % spolu)
	var vid := func() -> float:
		return RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000.0
	var bolo_lod: float = get_viewport().mesh_lod_threshold
	for prah in [0.0, 0.3, 0.5, 1.0]:
		get_viewport().mesh_lod_threshold = prah
		var q: float = await tr.call()
		print("TEST TIEN prah detailov %.1f: tiene %.0f tis., pohľad %.0f tis." % [prah, q, vid.call()])
	get_viewport().mesh_lod_threshold = bolo_lod
	if argy.has("len_lod"):
		return
	if argy.has("mesiac"):
		# svieti mesiac do izby? Rozdiel obrazu s ním a bez neho oproti rozdielu dvoch rovnakých snímok.
		var ml: DirectionalLight3D = null
		for l in miestnost.find_children("*", "DirectionalLight3D", true, false):
			ml = l
		hrac.celovka.visible = false
		var foto := func() -> Image:
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			return get_viewport().get_texture().get_image()
		var roz := func(x: Image, y: Image) -> Array:
			var dx := x.get_data()
			var dy := y.get_data()
			var naj := 0
			var s := 0.0
			for i in dx.size():
				var d := absi(dx[i] - dy[i])
				naj = maxi(naj, d)
				s += d
			return [naj, snappedf(s / dx.size(), 0.001)]
		var P0: Vector3 = hrac.global_position
		for i in 4:
			hrac.umiestni(P0, i * PI / 2)
			hrac.pitch = -0.1
			hrac._otoc()
			var x1: Image = await foto.call()
			ml.visible = false
			var x2: Image = await foto.call()
			ml.visible = true
			var x3: Image = await foto.call()
			if argy.has("snimka"):
				x1.save_png("%s_%d_a.png" % [argy["snimka"].get_basename(), i])
				x2.save_png("%s_%d_b.png" % [argy["snimka"].get_basename(), i])
				x3.save_png("%s_%d_c.png" % [argy["snimka"].get_basename(), i])
			print("TEST MESIAC smer %d: bez mesiaca %s, dve rovnaké %s" % [i, roz.call(x1, x2), roz.call(x1, x3)])
		return
	for l in get_tree().root.find_children("*", "Light3D", true, false):
		if not l.is_visible_in_tree() or not l.shadow_enabled:
			continue
		var bolo: bool = l.shadow_enabled
		l.shadow_enabled = false
		var bez: float = await tr.call()
		l.shadow_enabled = bolo
		print("TEST TIEN %6.0f tis.  %s %s energia %.2f dosah %.1f  %s" % [spolu - bez, l.get_class(), l.name, l.light_energy, l.get("omni_range") if l is OmniLight3D else (l.get("spot_range") if l is SpotLight3D else 0.0), l.get_parent().get_path()])
	var pred := {}
	for g in get_tree().root.find_children("*", "Node3D", true, false):
		pred[g] = g.global_transform
	for i in 6:
		await get_tree().process_frame
	for g in pred:
		if is_instance_valid(g) and g.global_transform != pred[g] and (g is VisualInstance3D or g is Skeleton3D):
			print("TEST HYBE %s %s tieň=%s" % [g.get_class(), g.get_path(), g.cast_shadow if g is GeometryInstance3D else "-"])


## --porovnaj=x,z,yaw,pitch: pri zastavenom čase nakreslí to isté s rôznymi nastaveniami efektov, porovná obraz s terajším
## a zmeria čas. Prvý riadok (nič sa nezmenilo) ukáže, ako sa líšia dve snímky toho istého.
func _porovnaj_test() -> void:
	RenderingServer.render_loop_enabled = true
	if ui.obr:
		ui.obr.visible = false
	ui.hud.visible = false
	var c: Array = Array(str(argy["porovnaj"]).split(",")).map(func(x): return float(x))
	if c.size() == 4:
		hrac.umiestni(Vector3(c[0], 0, c[1]), c[2])
		hrac.pitch = c[3]
		hrac._otoc()
	hrac.aktivny = false
	for x in 20:
		await get_tree().process_frame
	get_tree().paused = true
	for u in get_tree().root.find_children("*", "GPUParticles3D", true, false):
		u.visible = false
	var RS := RenderingServer
	var e: Environment = miestnost.env
	var ka = miestnost.get("kam_atr")
	var vp := get_viewport()
	var zakl := func():
		_pouzi_vykreslovanie()
		miestnost.pouzi_kvalitu()
	var n := int(argy.get("snimok", "10"))
	const PRIEMER := 6
	# Priemer viacerých snímok (zrno sa vyruší), najrýchlejšia snímka, chvenie obrazu medzi snímkami a počet kresieb.
	var foto := func() -> Array:
		for i in n:
			await get_tree().process_frame
		var naj := 1e9
		var suma := PackedInt32Array()
		var chvenie := 0.0
		var pred: PackedByteArray
		var im: Image
		for i in PRIEMER:
			var t0 := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			await get_tree().process_frame
			naj = minf(naj, (Time.get_ticks_usec() - t0) / 1000.0)
			im = vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var maly: Image = im.duplicate()
			if argy.has("hrubo"):
				# zmenšením sa vyruší zrno a ostane len to, čo vidí oko: jas a farba plôch
				maly.resize(im.get_width() / 8, im.get_height() / 8, Image.INTERPOLATE_TRILINEAR if maly.has_mipmaps() else Image.INTERPOLATE_LANCZOS)
			var a := maly.get_data()
			if suma.is_empty():
				suma.resize(a.size())
			for j in a.size():
				suma[j] += a[j]
				if i > 0:
					chvenie += absi(a[j] - pred[j])
			pred = a
		var pr := PackedFloat32Array()
		pr.resize(suma.size())
		for j in suma.size():
			pr[j] = suma[j] / float(PRIEMER)
		var r := vp.get_viewport_rid()
		return [im, naj, pr, chvenie / (PRIEMER - 1) / suma.size(),
			RS.viewport_get_render_info(r, RS.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RS.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RS.viewport_get_render_info(r, RS.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RS.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RS.viewport_get_render_info(r, RS.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RS.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
	var lampy: Array = miestnost.find_children("*", "Light3D", true, false).filter(func(l): return not (l is DirectionalLight3D) and l.shadow_enabled)
	var ml: DirectionalLight3D = miestnost.get_node_or_null("Mesiac")
	var skusky := [
		["nič", func(): pass],
		["bez rozostrenia diaľky", func(): if ka: ka.dof_blur_far_enabled = false],
		["GI 64 lúčov", func(): RS.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_64)],
		["GI 32 lúčov", func(): RS.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_32)],
		["hmla 128×128×64", func(): RS.environment_set_volumetric_fog_volume_size(128, 64)],
		["GI svetlo každých 8 snímok", func(): RS.environment_set_sdfgi_frames_to_update_light(RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_8_FRAMES)],
		["SSAO v polovičnom rozlíšení", func(): RS.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_ULTRA, true, 0.5, 2, 50.0, 300.0)],
		["tiene mesiaca do 80 m", func(): if ml: ml.directional_shadow_max_distance = 80.0],
		["tiene mesiaca 4096", func(): RS.directional_shadow_atlas_set_size(4096, true)],
		["lampy bez tieňov", func(): lampy.map(func(l): l.shadow_enabled = false)],
		["bez mesiaca", func(): if ml: ml.visible = false],
		["nič znova", func(): pass],
		["okraje tieňov lámp vysoké", func(): RS.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)],
		["okraje tieňov lámp stredné", func(): RS.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)],
		["okraje tieňov mesiaca vysoké", func(): RS.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)],
		["okraje tieňov mesiaca stredné", func(): RS.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)],
		["všetky okraje vysoké", func():
			RS.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			RS.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)],
		["odrazené svetlo v polovičnom", func(): RS.gi_set_use_half_resolution(true)],
		["SSIL v polovičnom rozlíšení", func(): RS.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_ULTRA, true, 0.5, 4, 50.0, 300.0)],
		["SSIL vysoké, plné rozlíšenie", func(): RS.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH, false, 0.5, 4, 50.0, 300.0)],
		["zjednodušené modely do 1 bodu", func(): vp.mesh_lod_threshold = 1.0],
		["zjednodušené modely do pol bodu", func(): vp.mesh_lod_threshold = 0.5],
	]
	if argy.has("len"):
		var len_: Array = Array(str(argy["len"]).split(",")).map(func(x): return int(x))
		skusky = len_.map(func(i): return skusky[i])
	zakl.call()
	var z: Array = await foto.call()
	print("TEST POR základ %.0f ms %s chvenie %.3f, kresieb %d, v tieňoch %d, lámp s tieňom %d, trojuholníkov %d tisíc" % [z[1], z[0].get_size(), z[3], z[4], z[5], lampy.size(), z[6] / 1000])
	z[0].save_png("/tmp/kl/por_zaklad.png")
	for i in skusky.size():
		skusky[i][1].call()
		var y: Array = await foto.call()
		var a: PackedFloat32Array = z[2]
		var b: PackedFloat32Array = y[2]
		var naj := 0.0
		var s := 0.0
		var vid := 0
		for j in range(0, a.size(), 3):
			var d := maxf(maxf(absf(a[j] - b[j]), absf(a[j + 1] - b[j + 1])), absf(a[j + 2] - b[j + 2]))
			naj = maxf(naj, d)
			s += d
			if d > 4.0:
				vid += 1
		var bodov := a.size() / 3
		print("TEST POR %-28s %6.0f ms (%+5.1f %%)  rozdiel priemer %.3f, najviac %3.0f, nad 4 stupne %.3f %%, chvenie %.3f, kresieb %d + %d, troj. %d tis." % [skusky[i][0], y[1], 100.0 * (y[1] - z[1]) / z[1], s / bodov, naj, 100.0 * vid / bodov, y[3], y[4], y[5], y[6] / 1000])
		y[0].save_png("/tmp/kl/por_%02d.png" % i)
		RS.environment_set_sdfgi_frames_to_update_light(RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_4_FRAMES)
		RS.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_32)
		RS.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
		RS.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
		RS.gi_set_use_half_resolution(false)
		RS.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_ULTRA, false, 0.5, 2, 50.0, 300.0)
		RS.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_ULTRA, false, 0.5, 4, 50.0, 300.0)
		vp.mesh_lod_threshold = 0.0
		if argy.has("hrubo") or argy.has("bez_obnovy"):
			continue
		lampy.map(func(l): l.shadow_enabled = true)
		if ml:
			ml.visible = true
		zakl.call()
	print("TEST POR HOTOVO")


## --vsetko --zila_test=prístroj: skutočná obrazovka zapájania, žila sa ťahá myšou v každej snímke. Porovná čas snímky v pokoji a pri ťahaní.
func _zila_test() -> void:
	for w in k.get("wires", []):
		sel = w[2]
		inv[w[2]] = maxi(1, int(inv.get(w[2], 0)))
		metre[w[2]] = 99.0
		_svorka(w[0])
		_svorka(w[1])
	var d := str(argy["zila_test"])
	el.kryt(d)["st"] = "off"
	ui.obr.otvor_zapojenie(d)
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	var kr = null
	for n in ui.obr.find_children("*", "Control", true, false):
		if n.get_script() == preload("res://skripty/zapojenie_kresba.gd"):
			kr = n
	kr.odizoluj()
	var mys := func(tl: int, q: Vector2):
		var e: InputEventMouse
		if tl == 0:
			e = InputEventMouseMotion.new()
		else:
			e = InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = tl > 0
		e.position = (q - kr.zo) * kr.S * kr.zk
		kr._gui_input(e)
	var meraj := func(hyb: bool) -> float:
		var c: Array = []
		for i in 24:
			var t0 := Time.get_ticks_usec()
			if hyb:
				mys.call(0, Vector2(180 + 90 * sin(i * 0.4), 330 + 60 * cos(i * 0.3)))
			await get_tree().process_frame
			c.append((Time.get_ticks_usec() - t0) / 1000.0)
		c.sort()
		return c[12]
	for i in 6:
		await get_tree().process_frame
	var pokoj: float = await meraj.call(false)
	var kon: Dictionary = kr._konce()
	mys.call(1, kon[kon.keys()[0]] + Vector2(0, 4))
	print("TEST ZILA chytená=", kr.tah != null, " izba za obrazovkou sa kreslí=", not get_viewport().disable_3d)
	var tahanie: float = await meraj.call(true)
	print("TEST ZILA %s: snímka v pokoji %.1f ms, pri ťahaní %.1f ms, okno %s" % [d, pokoj, tahanie, get_window().size])
	if argy.has("snimka"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(argy["snimka"].get_basename() + "_tah.png")
	mys.call(-1, Vector2(180, 330))


## --gi_pohyb: ako rýchlo sa po presune na nové miesto ustáli odrazené svetlo pri rôznom počte lúčov. Porovnáva sa s ustáleným
## obrazom na tom istom mieste (zmenšeným, aby nerušilo zrno).
func _gi_pohyb() -> void:
	RenderingServer.render_loop_enabled = true
	ui.hud.visible = false
	hrac.aktivny = false
	hrac.celovka.visible = false
	for u in get_tree().root.find_children("*", "GPUParticles3D", true, false):
		u.visible = false
	var tu := Vector3(19.5, 0, -6)
	var inde := Vector3(-40, 0, 0)
	if not v_dedine:
		tu = Vector3(0, 0, 1.2)
		inde = tu
	var chod := func(q: Vector3, n: int):
		hrac.umiestni(q, 0.2)
		hrac.pitch = 0.0
		hrac._otoc()
		for i in n:
			await get_tree().process_frame
	var priemer := func(n: int) -> PackedFloat32Array:
		var s := PackedFloat32Array()
		for i in n:
			await RenderingServer.frame_post_draw
			await get_tree().process_frame
			var im: Image = get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(im.get_width() / 8, im.get_height() / 8, Image.INTERPOLATE_LANCZOS)
			var a := im.get_data()
			if s.is_empty():
				s.resize(a.size())
			for j in a.size():
				s[j] += a[j] / float(n)
		return s
	var roz := func(a: PackedFloat32Array, b: PackedFloat32Array) -> String:
		var s := 0.0
		var naj := 0.0
		for j in a.size():
			s += absf(a[j] - b[j])
			naj = maxf(naj, absf(a[j] - b[j]))
		return "%.3f (najviac %.0f)" % [s / a.size(), naj]
	await chod.call(tu, 45)
	var ustaleny: PackedFloat32Array = await priemer.call(5)
	for r in [[RenderingServer.ENV_SDFGI_RAY_COUNT_96, "96"], [RenderingServer.ENV_SDFGI_RAY_COUNT_32, "32"], [RenderingServer.ENV_SDFGI_RAY_COUNT_64, "64"], [RenderingServer.ENV_SDFGI_RAY_COUNT_96, "96 znova"]]:
		RenderingServer.environment_set_sdfgi_ray_count(r[0])
		await chod.call(inde, 12)
		await chod.call(tu, 2)
		var a: PackedFloat32Array = await priemer.call(4)
		await chod.call(tu, 6)
		var b: PackedFloat32Array = await priemer.call(4)
		await chod.call(tu, 16)
		var c: PackedFloat32Array = await priemer.call(4)
		print("TEST GIP %-9s hneď po presune %s, po 12 snímkach %s, po 32 snímkach %s" % [r[1], roz.call(a, ustaleny), roz.call(b, ustaleny), roz.call(c, ustaleny)])
	print("TEST GIP HOTOVO")


## --atlas_test: pri zastavenom čase by sa tiene lámp nemali kresliť vôbec. Ak sa kreslia, lampy sa bijú o miesta v mape tieňov.
## Skúša rozdelenie mapy na štvrtiny (4 = štyri veľké miesta, 16, 64) na viacerých miestach.
func _atlas_test() -> void:
	RenderingServer.render_loop_enabled = true
	ui.hud.visible = false
	hrac.aktivny = false
	for i in 4:
		await get_tree().process_frame
	get_tree().paused = true
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	var ml: DirectionalLight3D = miestnost.get_node_or_null("Mesiac")
	if ml:
		ml.shadow_enabled = false
	if argy.has("len_teraz"):
		# koľko trojuholníkov tieňov sa kreslí v zastavenom svete (má byť nula) a kvôli ktorým svetlám
		var tr := func() -> int:
			for i in 5:
				await get_tree().process_frame
			return RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		print("TEST ATLAS dom=%s zastavený svet: %d tis. trojuholníkov tieňov na snímku" % ["dedina" if v_dedine else str(kap_i + 1), int(await tr.call()) / 1000])
		get_tree().paused = false
		Engine.max_fps = 0
		# v bežiacom svete: koľko z krátkych krokov (po 10 ms ako pri 100 snímkach) kreslí tiene lámp
		var kr := 0
		var su := 0
		for i in 40:
			await get_tree().process_frame
			var q := RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
			kr += 1 if q > 0 else 0
			su += q
		print("TEST ATLAS bežiaci svet: tiene v %d zo 40 snímok, priemer %d tis." % [kr, su / 40000])
		# čo sa hýbe a vrhá tieň: v koľkých zo 40 snímok
		var pohyb := {}
		var kosti := {}
		var pred := {}
		var veci: Array = get_tree().root.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.is_visible_in_tree() and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		for l in get_tree().root.find_children("*", "Light3D", true, false):
			if l.shadow_enabled and l.is_visible_in_tree():
				veci.append(l)
		for s in get_tree().root.find_children("*", "Skeleton3D", true, false):
			if s.is_visible_in_tree():
				s.skeleton_updated.connect(func(): kosti[s.get_path()] = int(kosti.get(s.get_path(), 0)) + 1)
		for g in veci:
			pred[g] = g.global_transform
		var stopa := ""
		for i in 40:
			var k0: int = kosti.values().reduce(func(s, x): return s + x, 0)
			await get_tree().process_frame
			var ozn := ""
			for g in veci:
				if is_instance_valid(g) and g.global_transform != pred[g]:
					pred[g] = g.global_transform
					pohyb[g] = int(pohyb.get(g, 0)) + 1
					ozn = "P"
			var k1: int = kosti.values().reduce(func(s, x): return s + x, 0)
			if k1 - k0 > 2:
				ozn += "K"
			if RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) > 0:
				ozn += "t"
			stopa += (ozn if ozn != "" else "·") + " "
		print("TEST ATLAS stopa (P poloha, K kosti, t tiene): ", stopa)
		for g in pohyb:
			print("TEST ATLAS   %2d× %s" % [pohyb[g], str(g.get_path()).right(100)])
		for s in kosti:
			print("TEST ATLAS   %2d× kosti %s" % [kosti[s], str(s).right(90)])
		return
	var miesta := [Vector4(19.5, -6, 0.2, 0), Vector4(-12, 0.6, -1.57, 0), Vector4(40, 2, 1.4, 0)] if v_dedine else [Vector4(0, 1.2, 0.3, 0)]
	if argy.has("miesta_lamp"):
		# koľko miest v mape tieňov treba naraz (guľová lampa dve, kužeľová jedno) po celej dedine a do všetkých strán
		var lampy: Array = get_tree().root.find_children("*", "Light3D", true, false).filter(func(l): return l.shadow_enabled and l.is_visible_in_tree() and not (l is DirectionalLight3D))
		var hist := {}
		var naj := [0, "", []]
		for x in range(-70, 74, 6):
			for z in [-20, -6, 0, 6, 16]:
				for u in 8:
					hrac.umiestni(Vector3(x, 0, z), u * TAU / 8)
					hrac.pitch = 0.0
					hrac._otoc()
					var pl: Array = hrac.kamera.get_frustum()
					var oko: Vector3 = hrac.kamera.global_position
					var n := 0
					var zoz := []
					for l in lampy:
						var q: Vector3 = l.global_position
						var r: float = l.omni_range if l is OmniLight3D else l.spot_range
						if l.distance_fade_enabled and oko.distance_to(q) > l.distance_fade_shadow + l.distance_fade_length:
							continue
						if pl.any(func(p): return p.distance_to(q) > r):
							continue
						n += 2 if l is OmniLight3D else 1
						zoz.append("%s%.0f" % ["O" if l is OmniLight3D else "S", r])
					hist[n] = int(hist.get(n, 0)) + 1
					if n > naj[0]:
						naj = [n, "x=%d z=%d smer=%d" % [x, z, u], zoz]
		var kl: Array = hist.keys()
		kl.sort()
		print("TEST ATLAS lámp %d, treba miest → koľkokrát: %s" % [lampy.size(), ", ".join(kl.map(func(k): return "%d:%d" % [k, hist[k]]))])
		print("TEST ATLAS najviac ", naj)
		return
	var S4 := Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
	var S16 := Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16
	var S64 := Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_64
	var delenia := [[S4, S4, S16, S64], [S4, S16, S16, S16], [S4, S4, S4, S16], [S4, S4, S4, S4], [S16, S16, S16, S16], [S4, S4, S16, S16]]
	if argy.has("cesta_dedinou"):
		miesta = []
		for x in [-62, -48, -36, -24, -8, 4, 12, 20, 28, 36, 48, 60]:
			miesta.append(Vector4(x, [0.0, -5.0, 5.0][absi(x / 4) % 3], [1.57, -1.57, 0.2, 3.0][absi(x / 4) % 4], 0))
		delenia = [[S4, S4, S4, S16], [S4, S4, S4, S4], [S4, S4, S16, S64]]
	for r in delenia:
		for i in 4:
			vp.set_positional_shadow_atlas_quadrant_subdiv(i, r[i])
		var txt := ""
		for m in miesta:
			hrac.umiestni(Vector3(m.x, 0, m.y), m.z)
			hrac.pitch = 0.0
			hrac._otoc()
			for i in 7:
				await get_tree().process_frame
			var n := []
			for i in 4:
				await get_tree().process_frame
				n.append(RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
			txt += "  %s" % str(n if not argy.has("cesta_dedinou") else n.max())
		print("TEST ATLAS ", r.map(func(q): return [0, 1, 4, 16, 64, 256, 1024][q]), txt)
	print("TEST ATLAS HOTOVO")


## --cas_skriptov: koľko milisekúnd na snímku zoberie každý skript (volá sa priamo, 400×) a koľko kreslenie obrazovky
## (snímky so skrytou a zobrazenou časťou sa striedajú, počíta sa medián rozdielov).
func _cas_skriptov() -> void:
	hrac.aktivny = true
	await get_tree().create_timer(2.0).timeout
	var skupiny := {}
	for u in get_tree().root.find_children("*", "", true, false):
		if u.get_script():
			var c: String = u.get_script().resource_path.get_file()
			for fn in ["_process", "_physics_process"]:
				if u.has_method(fn) and (u.is_processing() if fn == "_process" else u.is_physics_processing()):
					var kl := c + ("" if fn == "_process" else " (fyzika)")
					if not skupiny.has(kl):
						skupiny[kl] = []
					skupiny[kl].append([u, fn])
	var vys: Array = []
	for c in skupiny:
		var v: Array = []
		for kolo in 8:
			var t0 := Time.get_ticks_usec()
			for i in 50:
				for x in skupiny[c]:
					if is_instance_valid(x[0]):
						x[0].call(x[1], 0.0167)
			v.append((Time.get_ticks_usec() - t0) / 50000.0)
			await get_tree().process_frame
		v.sort()
		vys.append([v[v.size() / 2], c, skupiny[c].size()])
	vys.sort()
	vys.reverse()
	for x in vys:
		print("TEST CAS %7.3f ms  %s (%d×)" % x)
	# kreslenie častí obrazovky
	for nazov_casti in ["hud", "_minimapa_ram", "ciele_dediny", "prve_kroky"]:
		var u = ui.get(nazov_casti) if nazov_casti in ui else null
		if u == null or not (u is CanvasItem) or not u.is_visible_in_tree():
			continue
		var v: Array = []
		for kolo in 40:
			var c2: Array = []
			for ano in [true, false]:
				u.modulate.a = 1.0
				u.visible = ano
				for i in 2:
					await get_tree().process_frame
				var t0 := Time.get_ticks_usec()
				for i in 6:
					await get_tree().process_frame
				c2.append((Time.get_ticks_usec() - t0) / 6000.0)
			v.append(c2[0] - c2[1])
		u.visible = true
		v.sort()
		print("TEST CAS %7.3f ms  kreslenie: %s" % [v[v.size() / 2], nazov_casti])


## --rada_zily[=zle] (spolu s --vsetko): zapojí všetky prístroje aj rozvádzač len podľa rady na obrazovke zapájania –
## kryt, osadenie ističov, fázy, žily, žľab aj skrutky, myšou presne tam, kam ukazuje značka. So „zle“ sú žily,
## prístroje na lište aj fázy najprv poprehadzované a rada ich musí napraviť.
## --porucha_test=0,1,4: v dome kapitoly postupne vyrobí poruchy, overí príznaky aj skúšačku a opraví ich len podľa
## rady na obrazovke zapájania, ako hráč.
func _porucha_test() -> void:
	Engine.time_scale = 6.0
	var spolu := 0
	var zle := 0
	for nn in str(argy["porucha_test"]).split(","):
		var n := int(nn)
		await spusti_poruchu(kap_i, n)
		spolu += 1
		var vady: Array = []
		var ch: Array = porucha["chyby"]
		if ch.size() != POR.pocet_chyb(n):
			vady.append("chýb %d namiesto %d" % [ch.size(), POR.pocet_chyb(n)])
		var pz := POR.priznaky(self)
		if pz[0].is_empty() and pz[1].is_empty():
			vady.append("porucha sa neprejavuje")
		if hotovo:
			vady.append("hotovo hneď na začiatku")
		if not platny_stav(JSON.parse_string(JSON.stringify(stav_slovnik()))):
			vady.append("stav sa nedá uložiť")
		print("TEST POR %d/%d %s | vypadnuté %s | nejde %s" % [kap_i + 1, n, ch.map(func(c): return c["druh"] + "@" + c["d"]), pz[0].map(func(c): return c["n"]), pz[1]])
		for r in POR.uvod(self, porucha, klient.kto if klient and is_instance_valid(klient) else "h") + POR.zaver(porucha, klient.kto if klient and is_instance_valid(klient) else "h"):
			JZ.t(r[1])
			if argy.has("kroky_log"):
				print("TEST POR   ", r[0], ": ", G(r[1]))
		for d in el.zariadenia():
			if d != "panel":
				var tx := POR.skusacka(self, d)
				if argy.has("kroky_log"):
					print("TEST POR   skúšačka: ", tx)
		# vypadnuté ističe po zapnutí nesmú držať, ostatné áno
		for c in el.obvody():
			var m = POR.istic(self, c)
			var ma_skrat: bool = ch.any(func(x): return x["c"] == c["id"] and x["druh"] == "zla")
			if ma_skrat:
				prepni_istic(m["id"])
			if m["on"] == ma_skrat and POR.zapnuty(self, c) and el.pripojeny(c):
				vady.append("istič %s: zapnutý=%s, skrat=%s" % [c["n"], m["on"], ma_skrat])
		# výzvy, skúšačka, rozhovor a varovanie tak, ako ich spustí hráč klávesom
		for vec in [null, "tester"]:
			sel = vec
			for c in klik:
				if c.has("uzol") and is_instance_valid(c["uzol"]):
					ciel = c
					var vz := _text_vyzvy()
					if c["druh"] == "svorka" and c["id"] != "panel":
						if argy.has("kroky_log"):
							print("TEST POR   výzva: ", vz)
						if vec == "tester" and POR.zapnuty(self, el.obvod_zariadenia(c["id"])):
							var m0 := int(porucha["meral"])
							pouzi()
							if int(porucha["meral"]) != m0 + 1 or ui.obr.visible:
								vady.append("skúšačka na %s nemeria" % c["id"])
		sel = null
		_prihovor()
		var zivoty0 := zivoty
		for c in klik:
			if c["druh"] == "svorka" and c["id"] != "panel" and not el.je_vypinac(c["id"]) and el.zivy(el.obvod_zariadenia(c["id"])):
				ciel = c
				pouzi()
				if zivoty != zivoty0 or ui.obr.visible or not porucha.has("varovany"):
					vady.append("prvý dotyk pod prúdom má len varovať")
				break
		for i in 3:
			var rr := _rada(true)
			if argy.has("kroky_log"):
				print("TEST POR   rada: ", rr[0])
		vady.append_array(await _oprav_poruchu())
		if not hotovo:
			vady.append("po oprave nie je hotovo: zlé=%s príznaky=%s ističe=%s" % [POR.zle(self), POR.priznaky(self), mods.map(func(m): return m["on"])])
		if not vady.is_empty():
			zle += 1
			print("TEST POR zle %d/%d: %s" % [kap_i + 1, n, vady])
		await get_tree().create_timer(1.2).timeout
	print("TEST PORUCHY dom=%d skúšok=%d zle=%d" % [kap_i + 1, spolu, zle])


## Skúška: vypne prúd, overí, opraví všetky zle zapojené prístroje podľa rady, zakrytuje, zapne a rozsvieti.
func _oprav_poruchu() -> Array:
	var vady: Array = []
	prepni_istic("main")
	el.zmeraj(_bod("IN1"), _bod("N"))
	el.zmeraj(_bod("o:main:0"), _bod("N"))
	el.zmeraj(_bod("o:main:0"), _bod("PE"))
	if not okP:
		vady.append("nedá sa overiť beznapäťový stav")
	for d in porucha.get("povolene", []).duplicate():
		sel = null
		_svorka(d)
		if not ui.obr.visible or el.kryt(d)["st"] != "off":
			vady.append("povolený kryt neodpadol: %s (%s) wago=%s" % [d, ui.oznam_l.text, inv.get("wago", 0)])
		ui.obr.zavri()
	var poradie := 0
	while not POR.zle(self).is_empty() and poradie < 8:
		poradie += 1
		await _zapoj_podla_rady(POR.zle(self)[0])
		ui.obr.zavri()
	for d in el.zariadenia():
		if el.kryt(d)["st"] != "on":
			await _zapoj_podla_rady(d)
			ui.obr.zavri()
	prepni_istic("main")
	for m in mods:
		if not m["on"]:
			prepni_istic(m["id"])
	_prihovor()
	for d in el.zariadenia():
		if el.je_vypinac(d) and svietidla().any(func(x): return not samo.vyskusane(x) and d in samo.ovladace(x)):
			prepni_vypinac(d)
	if k["mounts"].any(func(m): return m["acc"] == "pir"):
		await get_tree().create_timer(2.0).timeout      # snímač si prúd všimne až o chvíľu
	_prihovor()
	return vady


## --poruchy_pribeh=N: hráč s dohratým príbehom rieši z dediny N porúch za sebou; prvú preruší odchodom do menu
## a pokračuje v nej z uloženého stavu.
func _poruchy_pribeh(kolko: int) -> void:
	Engine.time_scale = 6.0
	var hv := {}
	for i in kapitoly.size():
		hv[str(i)] = 3
	zapis_postup("hviezdy", hv)
	zapis_postup("odomknute", hlavnych())
	zapis_postup("dedina_videna", true)
	zapis_postup("poruchy", {})
	zmaz_stavy()
	var pokracuje := [true]
	var dalej := func() -> void:
		while pokracuje[0]:
			await get_tree().create_timer(0.35).timeout
			if ui._dlg_bezi:
				ui.dalej.emit()
	dalej.call()
	var cakaj := func(podm: Callable, s: float) -> bool:
		var do_ms := Time.get_ticks_msec() + int(s * 1000.0)
		while not podm.call():
			if Time.get_ticks_msec() > do_ms:
				return false
			await get_tree().process_frame
		return true
	var zle := 0
	var domy: Array = []
	await spusti_dedinu(-1)
	for n in kolko:
		var i: int = miestnost.porucha_kap
		if i < 0 or (not domy.is_empty() and domy[-1] == i):
			print("TEST PORP zle: v dedine nie je (nová) porucha: ", i, " predtým ", domy)
			zle += 1
			break
		domy.append(i)
		await get_tree().create_timer(1.0).timeout
		_vojdi(i)
		if not await cakaj.call(func(): return v_kapitole and not _spustam and kap_i == i and not porucha.is_empty() and hrac.aktivny and not ui._dlg_bezi and not porucha.has("nova"), 60.0):
			print("TEST PORP zle: porucha %d sa nezačala (kap=%d porucha=%s)" % [n, kap_i + 1, porucha])
			zle += 1
			break
		if n == 0:
			await get_tree().create_timer(0.5).timeout
			var chyby := JSON.stringify(porucha["chyby"])
			ui.ukaz_pauzu()
			ui.ukaz_menu(kapitoly)
			await get_tree().create_timer(0.5).timeout
			var st = rozohrana_porucha()
			if st == null:
				print("TEST PORP zle: rozrobená porucha sa neuložila")
				zle += 1
				break
			var nap: Array = ui.menu.find_children("*", "Label", true, false).map(func(l): return l.text).filter(func(x): return "·" in x)
			print("TEST PORP menu: ", nap)
			await spusti(int(st["i"]), false, st)
			if JSON.stringify(porucha.get("chyby", [])) != chyby or hotovo:
				print("TEST PORP zle: po pokračovaní je iná porucha: ", porucha)
				zle += 1
			await odznova()
			if JSON.stringify(porucha.get("chyby", [])) != chyby:
				print("TEST PORP zle: odznova vyrobila inú poruchu")
				zle += 1
		var vady := await _oprav_poruchu()
		if not await cakaj.call(func(): return ui.menu.visible and hotovo and not ui._dlg_bezi, 60.0):
			print("TEST PORP zle: porucha %d neskončila: %s zlé=%s" % [n, vady, POR.zle(self)])
			zle += 1
			break
		print("TEST PORP %d dom=%d chýb=%d hviezdy=%d spolu=%s text=%s" % [n, i + 1, porucha["chyby"].size(), hviezdy(), citaj_postup("poruchy", {}), ui.menu.find_children("*", "Label", true, false).map(func(l): return l.text)])
		if int(citaj_postup("poruchy", {}).get("n", 0)) != n + 1 or int(citaj_postup("odomknute", 0)) != hlavnych():
			print("TEST PORP zle: postup sa nezapísal správne")
			zle += 1
		ukaz_vychod()
		await get_tree().process_frame
		await _vyjdi_von()
		if not await cakaj.call(func(): return v_dedine and not _spustam, 60.0) or not porucha.is_empty() or miestnost.has_node("Ohnostroj"):
			print("TEST PORP zle: po poruche nie som v dedine")
			zle += 1
			break
	pokracuje[0] = false
	Engine.time_scale = 1.0
	print("TEST PORP HOTOVO domy=", domy.map(func(x): return x + 1), " zle=", zle)


## --fero_test: rozhovory so susedom Ferom po poradí v dedine – stojí pri dome s poruchou, dá sa k nemu prísť,
## zakýva, povie nové veci, potom prezradí druh chýb a nakoniec chodí v prilbe ako učeň.
func _fero_test() -> void:
	var hv := {}
	for i in kapitoly.size():
		hv[str(i)] = 3
	zapis_postup("hviezdy", hv)
	zapis_postup("odomknute", hlavnych())
	zapis_postup("dedina_videna", true)
	zapis_postup("fero_videny", true)
	zapis_postup("fero", 0)
	zmaz_stavy()
	var zle := 0
	var riadky: Array = []
	var zber := func(kto: String, dlzka: int): riadky.append([kto, dlzka])
	ui.riadok_dialogu.connect(zber)
	for t in [0, 0, 1, 3, 5, 8, 11, 15, 16, 20]:
		zapis_postup("poruchy", {"n": t, "posl": (t * 5) % 13})
		await spusti_dedinu(-1)
		await get_tree().create_timer(0.3).timeout
		if fero == null or not is_instance_valid(fero):
			print("TEST FERO zle: pri ", t, " nie je v dedine")
			zle += 1
			continue
		var pred := int(citaj_postup("fero", 0))
		var caka_nove: bool = FERO.caka(pred, t)
		var dv: Array = miestnost.pred_dverami(miestnost.porucha_kap)
		var od_dveri: float = Vector2(fero.global_position.x - dv[0].x, fero.global_position.z - dv[0].z).length()
		if od_dveri > 5.0 or od_dveri < 0.8 or absf(fero.global_position.y) > 1.2:
			print("TEST FERO zle: stojí divne, od dverí ", od_dveri, " výška ", fero.global_position.y)
			zle += 1
		if fero.kto != ("F" if pred >= FERO.UCEN_OD else "f"):
			print("TEST FERO zle: vzhľad ", fero.kto, " pri ", pred)
			zle += 1
		presun_k_domu(miestnost.porucha_kap)
		await get_tree().create_timer(1.2).timeout
		var volal: String = ui.oznam_l.text if ui.oznam_panel.visible else ""
		var c = null
		for x in klik:
			if x["druh"] == "fero":
				c = x
		var vidi := false
		var bod: Vector3 = fero.hlava_bod() - Vector3(0, 0.3, 0)
		for i in 24:
			if vidi or c == null:
				break
			# postaví sa oproti nemu z rôznych strán – tam, kde naozaj je voľné miesto
			var chce := Vector3(bod.x + sin(TAU * i / 24.0) * (1.2 if i % 2 == 0 else 1.6), 0.1, bod.z + cos(TAU * i / 24.0) * (1.2 if i % 2 == 0 else 1.6))
			var kde := _volne_v_dedine(chce)
			if Vector2(kde.x - chce.x, kde.z - chce.z).length() > 0.05 or absf(kde.y - fero.global_position.y) > 0.6:
				continue
			hrac.umiestni(kde, atan2(kde.x - bod.x, kde.z - bod.z))
			var oko: Vector3 = hrac.kamera.global_position
			hrac.pitch = atan2(bod.y - oko.y, Vector2(bod.x - oko.x, bod.z - oko.z).length())
			hrac._otoc()
			for q in 3:
				await get_tree().process_frame
			vidi = ciel == c
		if not vidi:
			print("TEST FERO zle: nedá sa osloviť pri ", t, " dom ", miestnost.porucha_kap + 1)
			zle += 1
			continue
		var vyzva := _text_vyzvy()
		riadky.clear()
		pouzi()
		var kym := Time.get_ticks_msec() + 20000
		while Time.get_ticks_msec() < kym and (ui._dlg_bezi or riadky.is_empty() or not hrac.aktivny):
			await get_tree().create_timer(0.15).timeout
			if ui._dlg_bezi:
				ui.dalej.emit()
		var po := int(citaj_postup("fero", 0))
		if po != pred + (1 if caka_nove else 0) or riadky.size() < 2 or not hrac.aktivny:
			print("TEST FERO zle: po rozhovore ", pred, "→", po, " viet ", riadky.size())
			zle += 1
		print("TEST FERO opravené=%d dom=%d %s rozhovor=%d→%d viet=%d výzva=„%s“ volal=„%s“ od dverí %.1f m" % [t, miestnost.porucha_kap + 1, fero.kto, pred, po, riadky.size(), vyzva, volal, od_dveri])
	ui.riadok_dialogu.disconnect(zber)
	print("TEST FERO HOTOVO zle=", zle)


func _rada_zily_test() -> void:
	Engine.time_scale = 8.0
	await _vyries()              # káble a merania; prístroje v rozvádzači a žily sa hneď odpoja
	if hlavny:
		prepni_istic("main")
	rt.clear()
	wg.clear()
	bh.clear()
	odiz.clear()
	tp.clear()
	var zle: bool = str(argy["rada_zily"]) == "zle"
	for m in mods.duplicate():
		if m.get("inv", false):
			el.vyber(m)
	if zle:
		# časť prístrojov osadí „hráč“ s medzerami a na jednu fázu
		for pr in k.get("panelMounts", []):
			if randf() < 0.6:
				var vs: Array = el.volne_sloty(EL.I2M[pr])
				if not vs.is_empty():
					var m: Dictionary = el.osad(pr, vs.pick_random())
					if randf() < 0.5:
						m["in"] = m["in"].map(func(_x): return 1)
	var spolu := {"zil": 0, "zle": 0}
	for d in el.zariadenia():
		el.kryt(d)["st"] = "on"
		el.kryt(d)["s"] = el.kryt(d)["s"].map(func(_x): return 2)
		var zily: Array = el.zily(d)
		if zle:
			_poprehadzuj(d, zily)
			for c in zily:
				if el.tp(d).has(c["k"]):
					odiz[d + "@" + c["k"].split("#")[0]] = true
		await _zapoj_podla_rady(d)
		spolu["zil"] += zily.size()
		var chyb: Array = el.chyby(d)
		if not el.hotove(d) or not chyb.is_empty():
			spolu["zle"] += 1
			print("TEST RADA zle: ", d, " hotové=", el.hotove(d), " chyby=", chyb)
		ui.obr.zavri()
	print("TEST RADA ZILY kapitola=", kap_i + 1, " žíl=", spolu["zil"], " zle=", spolu["zle"], " lišta=", mods.map(func(m): return [m["t"], int(m["slot"]), m["in"]]))


var _mp_prestavby := 0


func _kresba_zapojenia():
	for n in ui.obr.find_children("*", "Control", true, false):
		if n.get_script() == preload("res://skripty/zapojenie_kresba.gd") and not n.is_queued_for_deletion():
			return n
	return null


## Otvorí prístroj a zapojí ho od prvej skrutky po poslednú len podľa rady, myšou tam, kam ukazuje značka.
func _zapoj_podla_rady(d: String, najviac := -1) -> void:
	ui.obr.otvor_zapojenie(d)
	await get_tree().process_frame
	var kr = _kresba_zapojenia()
	while is_instance_valid(kr) and kr.anim != null:      # kryt bez skrutiek z uloženej hry sa ešte len skladá
		await get_tree().process_frame
	var tahov := 0
	while not el.hotove(d) or not el.chyby(d).is_empty():
		tahov += 1
		if tahov > (el.zily(d).size() * 5 + 60 if najviac < 0 else najviac):
			break
		if not is_instance_valid(kr) or kr.is_queued_for_deletion():
			# obrazovku medzitým postavil nanovo stav od kamaráta
			_mp_prestavby += 1
			kr = _kresba_zapojenia()
			if kr == null:
				print("TEST RADA zle: obrazovka sa zavrela ", d)
				break
		var txt: String = kr.poradca.porad()
		var b: Dictionary = kr.poradca.bod
		if argy.has("kroky_log"):
			print("TEST RADA %s: %s" % [d, txt])
		if b.is_empty():
			print("TEST RADA zle: bez cieľa ", d, " ", txt)
			break
		var klik := func(q: Vector2, dole: bool) -> void:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = dole
			e.position = (q - kr.zo) * kr.S * kr.zk
			kr._gui_input(e)
		var pohyb := func(q: Vector2) -> void:
			var mm := InputEventMouseMotion.new()
			mm.position = (q - kr.zo) * kr.S * kr.zk
			kr._gui_input(mm)
		if b.get("tlacidlo", "") == "odizoluj":
			kr.odizoluj()
		elif b.get("tlacidlo", "") == "kryt":
			kr.nasad_kryt()
		elif b["kam"].is_empty():
			print("TEST RADA zle: bez cieľa ", d, " ", txt)
			break
		else:
			var ciel: Vector2 = b["kam"][0][0]
			if b.get("zlab", false):
				klik.call(b["od"] + Vector2(0, 40), true)
				if kr.sel_w == null:
					kr.sel_w = b["k"]
				klik.call(ciel, true)
			elif b.get("tahaj", false):
				klik.call(b["od"], true)
				pohyb.call(ciel)
				klik.call(ciel, false)
			elif int(b.get("wago", 0)) > 0 or b.get("od") == null:
				klik.call(ciel, true)
			else:
				klik.call(b["od"] + Vector2(0, 4), true)
				pohyb.call(ciel + Vector2(0, 4))
				klik.call(ciel + Vector2(0, 4), false)
			klik.call(Vector2(-900, -900), false)
		for i in 3:
			await get_tree().process_frame
		while is_instance_valid(kr) and kr.anim != null:
			await get_tree().process_frame


## --mp_spolu (hostiteľ aj hosť): kamaráti zapájajú naraz, každý polovicu prístrojov. Na konci musí byť všetko
## zapojené u oboch rovnako a nikomu nesmie zmiznúť hotová práca.
func _mp_spolu_test() -> void:
	while miestnost == null or _spustam or not v_kapitole:
		await get_tree().process_frame   # hosť ešte načítava kapitolu
	if siet.som_hostitel:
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
		await _vyries()
		if hlavny:
			prepni_istic("main")
		await get_tree().create_timer(2.0).timeout
		hotovo = false
		ui.menu.visible = false
		for x in [rt, wg, bh, odiz, tp]:
			x.clear()
		for x in kryt:
			kryt[x]["st"] = "on"
			kryt[x]["s"] = kryt[x]["s"].map(func(_v): return 2)
		uloz()
	else:
		while not k.has("wires") or kable.size() < k["wires"].size() or not tp.values().all(func(x): return x.is_empty()) or hlavny:
			await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	var moje: Array = el.zariadenia()
	if str(argy["mp_spolu"]) != "vsetci":       # =vsetci: obaja naraz na tom istom prístroji
		moje = moje.filter(func(d): return (moje.find(d) % 2 == 0) == siet.som_hostitel)
	var kto := "hostiteľ" if siet.som_hostitel else "hosť"
	if str(argy["mp_spolu"]) == "zamok":
		# kým hostiteľ zapája, hosť mu nesmie pustiť prúd
		if siet.som_hostitel:
			ui.obr.otvor_zapojenie("panel")
			await get_tree().create_timer(8.0).timeout
			ui.obr.zavri()
			await get_tree().create_timer(12.0).timeout
		else:
			await get_tree().create_timer(4.0).timeout
			prepni_istic("main")
			print("TEST MPS zámok: kamarát zapája, hlavný=", hlavny, " (má byť false) hláška=", ui.oznam_l.text if "oznam_l" in ui else "")
			await get_tree().create_timer(8.0).timeout
			prepni_istic("main")
			print("TEST MPS zámok: kamarát skončil, hlavný=", hlavny, " (má byť true)")
		return
	print("TEST MPS ", kto, " zapája ", moje)
	Engine.time_scale = 2.0
	var stratene := 0
	if str(argy["mp_spolu"]) == ("vypadok_h" if siet.som_hostitel else "vypadok"):
		# uprostred práce vypadne internet; po návrate musí všetko sedieť
		get_tree().create_timer(16.0).timeout.connect(func():
			print("TEST MPS ", kto, " stráca spojenie, hotové=", el.zariadenia().filter(func(d): return el.hotove(d)))
			siet._pokusy = 3   # spojenie sa vráti až po chvíli, zatiaľ sa pracuje ďalej
			siet.ws.close())
	for d in moje:
		await _zapoj_podla_rady(d)
	await get_tree().create_timer(3.0).timeout
	for kolo in 3:
		for d in moje:
			if not el.hotove(d):
				stratene += 1
				print("TEST MPS ", kto, " zmizla hotová práca: ", d, " žíl=", el.tp(d).size(), "/", el.zily(d).size(), " kryt=", el.kryt(d)["st"])
				await _zapoj_podla_rady(d)
		await get_tree().create_timer(3.0).timeout
	Engine.time_scale = 1.0
	await get_tree().create_timer(6.0).timeout
	const ZH := preload("res://skripty/zhoda.gd")
	var pl := ZH.plocho(stav_slovnik())
	var sub := FileAccess.open("/tmp/mps_%s.json" % ("h" if siet.som_hostitel else "g"), FileAccess.WRITE)
	if sub:
		sub.store_string(JSON.stringify(pl, " ", true))
	print("TEST MPS ", kto, " hotové=", el.zariadenia().filter(func(d): return el.hotove(d)).size(), "/", el.zariadenia().size(), " chyby=", el.zariadenia().filter(func(d): return not el.chyby(d).is_empty()), " stratené=", stratene, " prestavby=", _mp_prestavby, " stav=", ZH.otlacok(pl))


## --mp_pribeh=N: N kapitol za sebou vo dvojici (hostiteľ aj hosť). Každý zapojí polovicu, hostiteľ zapne prúd a svetlá,
## obaja musia uvidieť koniec kapitoly a hostiteľ spustí ďalšiu.
func _mp_pribeh_test() -> void:
	argy.erase("kapitola")
	argy["tr_bez_zil"] = "1"
	Engine.time_scale = 4.0
	var kto := "hostiteľ" if siet.som_hostitel else "hosť"
	var prva: int = int(argy.get("mphost", argy.get("od_kapitoly", "1"))) - 1
	var cakaj := func(podm: Callable, s: float) -> bool:
		var do_ms := Time.get_ticks_msec() + int(s * (6000.0 if argy.has("mp_burka") else 1000.0))      # (--mp_burka: internet stále vypadáva)
		while not podm.call():
			if ui._dlg_bezi:
				ui.dalej.emit()
			if Time.get_ticks_msec() > do_ms:
				return false
			await get_tree().process_frame
		return true
	for i in range(prva, mini(prva + int(argy["mp_pribeh"]), kapitoly.size())):
		if not await cakaj.call(func(): return kap_i == i and v_kapitole and miestnost != null and not _spustam and not hotovo and k.has("wires"), 200.0 if argy.has("mp_burka") else 60.0):
			print("TEST MPB zle: ", kto, " nie je v kapitole ", i + 1, " (je v ", kap_i + 1, ") ", [siet.kod, siet.druhy, siet._pokusy, siet._zacate, siet._beh, v_kapitole, _spustam, hotovo])
			break
		if siet.som_hostitel:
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
			await _vyries()
			if hlavny:
				prepni_istic("main")
			uloz()
		if not await cakaj.call(func(): return kable.size() >= k["wires"].size() and el.osadene() >= el.treba_osadit() and not hlavny, 60.0):
			print("TEST MPB zle: ", kto, " nedostal káble a ističe")
			break
		var vsetky: Array = el.zariadenia()
		for d in vsetky:
			if (vsetky.find(d) % 2 == 0) == siet.som_hostitel:
				await _zapoj_podla_rady(d)
				ui.obr.zavri()
				if argy.has("mp_burka"):
					print("TEST MPB ", Time.get_time_string_from_system(), " ", kto, " zapojil ", d, " hotové=", el.hotove(d), " druhy=", siet.druhy, " c/p=", [siet._cislo, siet._prijate])
		if not await cakaj.call(func(): return el.zariadenia().all(func(d): return el.hotove(d)), 90.0):
			print("TEST MPB zle: ", kto, " kapitola ", i + 1, " nezapojené ", el.zariadenia().filter(func(d): return not el.hotove(d)), " ", el.zariadenia().filter(func(d): return not el.hotove(d)).map(func(d): return [el.chyby(d), siet.ZH.plocho(stav_slovnik()).keys().filter(func(x): return str(x).contains(d))]), " druhy=", siet.druhy, " aplikujem=", siet.aplikujem, " čísla=", [siet._cislo, siet._prijate], " nezhody=", siet._nezhody, " ulozit=", _ulozit, " kap=", kap_i, " vpred=", v_kapitole)
			break
		if siet.som_hostitel:
			await cakaj.call(func(): return siet.druhy_pri == "", 20.0)
			prepni_istic("main")
			for m in mods:
				if m["t"] != "main" and not m["on"]:
					prepni_istic(m["id"])
			await get_tree().create_timer(1.5).timeout
			for d in el.zariadenia():
				if el.je_vypinac(d) and not hotovo:
					prepni_vypinac(d)
					await get_tree().create_timer(0.5).timeout
		var koniec: bool = await cakaj.call(func(): return hotovo and ui.menu.visible and not ui._dlg_bezi, 60.0)
		print("TEST MPB ", Time.get_time_string_from_system(), " ", kto, " kapitola ", i + 1, " koniec=", koniec, " hviezdy=", int(citaj_postup("hviezdy", {}).get(str(i), 0)), " svieti=", svieti, " chyba=", posledna_chyba, " uzly=", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "" if koniec else " kap=%d hotovo=%s menu=%s dialóg=%s hlavný=%s vypínače=%s čísla=%s" % [kap_i + 1, hotovo, ui.menu.visible, ui._dlg_bezi, hlavny, vyp, [siet._cislo, siet._prijate]])
		if not koniec:
			break
		if siet.som_hostitel:
			# po prvej kapitole hostiteľ pokračuje hneď, kým kamarát ešte číta záver; inak ho počká
			await get_tree().create_timer(1.0 if i == prva and prva == 1 else 16.0).timeout
			if argy.has("mp_burka"):
				for ticho in 100:      # kamarát musí vidieť koniec, preto naňho počká
					await cakaj.call(func(): return siet.druhy >= 2, 60.0)
					if not await cakaj.call(func(): return siet.druhy < 2, 1.5):
						break
			if i + 1 < mini(prva + int(argy["mp_pribeh"]), kapitoly.size()):
				print("TEST MPB hostiteľ ide do kapitoly ", i + 2, " ", Time.get_time_string_from_system(), " druhy=", siet.druhy)
				await spusti_spolocne(i + 1)
	Engine.time_scale = 1.0
	await get_tree().create_timer(3.0).timeout
	print("TEST MPB ", kto, " HOTOVO")


## --mp_poruchy=N (hostiteľ aj hosť): N nočných porúch za sebou vo dvojici. Každý opraví polovicu chýb naraz.
## V prvej si hosť dá prezradiť miesto, v druhej hostiteľ skúsi zapnúť istič so skratom a začne odznova, v tretej
## hosťovi vypadne internet. Hosť hrá po anglicky a má uloženú vlastnú rozrobenú poruchu, ktorá sa nesmie stratiť.
func _mp_poruchy_priprav() -> void:
	var hv := {}
	for i in kapitoly.size():
		hv[str(i)] = 3
	if argy.has("mphost"):
		zapis_postup("hviezdy", hv)
		zapis_postup("odomknute", hlavnych())
		zapis_postup("poruchy", {"n": 2, "posl": 0, "hv": 5})
		ui.ukaz_online(kapitoly)
		var b = ui.menu.find_child("PoruchaDvojica", true, false)
		print("TEST MPP čakáreň: ", b.text if b else "zle: chýba tlačidlo")
	else:
		zmen_jazyk("en")
		var f := FileAccess.open(SUBOR_STAV, FileAccess.WRITE)
		f.store_string(JSON.stringify(POR.vyrob(kapitoly[2], 2, 1)))
		f.close()


func _mp_poruchy_test(kolko: int) -> void:
	argy.erase("kapitola")
	Engine.time_scale = 4.0
	var hos: bool = siet.som_hostitel
	var kto := "hostiteľ" if hos else "hosť"
	var zle := [0]
	var chyba := func(t: String) -> void:
		zle[0] += 1
		print("TEST MPP zle: ", kto, " ", t)
	var cakaj := func(podm: Callable, s: float) -> bool:
		var do_ms := Time.get_ticks_msec() + int(s * 1000.0)
		while not podm.call():
			if ui._dlg_bezi:
				ui.dalej.emit()
			if Time.get_ticks_msec() > do_ms:
				return false
			await get_tree().process_frame
		return true
	# obaja počkajú na rovnaké miesto v skúške (značky na disku – hry bežia na tom istom počítači)
	var stretnutie := func(krok: String) -> void:
		var znacka := "/tmp/mpp_%s_%s_" % [str(argy["mpserver"]).get_slice(":", 1), krok]
		FileAccess.open(znacka + ("h" if hos else "g"), FileAccess.WRITE).close()
		if not await cakaj.call(func(): return FileAccess.file_exists(znacka + ("g" if hos else "h")), 60.0):
			chyba.call("nedočkal sa druhého: " + krok)
	for nn in kolko:
		if not await cakaj.call(func(): return v_kapitole and miestnost != null and not _spustam and not hotovo and int(porucha.get("n", -1)) == POR.DVOJICA + nn and not porucha.has("nova") and not ui._dlg_bezi, 90.0):
			chyba.call("nie je v poruche %d (kap=%d porucha=%s) hláška=%s" % [nn, kap_i + 1, porucha, ui.oznam_l.text])
			break
		await stretnutie.call("zaciatok%d" % nn)
		await get_tree().create_timer(4.0).timeout
		var ch: Array = porucha["chyby"]
		if nn == 0:
			if hos:
				if not await cakaj.call(func(): return int(porucha["rady"]) > 0, 30.0):
					chyba.call("nedozvedel sa o prezradenom mieste")
			else:
				rada()
				if int(porucha["rady"]) != 0:
					chyba.call("prvá rada už stojí hviezdičku")
				print("TEST MPP hosť rada: ", G(rada()))
				if await odznova():
					chyba.call("hosť smie začať poruchu odznova")
			await get_tree().create_timer(3.0).timeout
		if nn == 1:
			var skrat: Array = ch.filter(func(c): return c["druh"] == "zla")
			if skrat.is_empty():
				print("TEST MPP poznámka: v druhej poruche nie je skrat")
			elif hos:
				for c in el.obvody():
					if c["id"] == skrat[0]["c"]:
						prepni_istic(POR.istic(self, c)["id"])
						if POR.istic(self, c)["on"]:
							chyba.call("istič so skratom drží")
			else:
				var hlaska := [""]
				if not await cakaj.call(func():
					hlaska[0] = ui.oznam_l.text
					return "„" in hlaska[0] or "“" in hlaska[0], 20.0):
					chyba.call("nedozvedel sa o vypadnutom ističi")
				print("TEST MPP hosť o ističi: ", hlaska[0])
			await get_tree().create_timer(3.0).timeout
			var beh0: int = siet._beh
			await stretnutie.call("odznova")
			if hos:
				await odznova()
			if not await cakaj.call(func(): return siet._beh > beh0 and not _spustam and int(porucha.get("n", -1)) == POR.DVOJICA + nn and not porucha.has("nova") and not ui._dlg_bezi, 60.0):
				chyba.call("odznova nespustilo poruchu obom")
				break
			ch = porucha["chyby"]
			await stretnutie.call("poodznova")
			await get_tree().create_timer(4.0).timeout
		if nn == 3:
			# hostiteľ príde o všetky životy: porucha sa začne odznova obom
			var beh1: int = siet._beh
			await stretnutie.call("zivoty")
			if hos:
				for x in 3:
					zasah()
			if not await cakaj.call(func(): return siet._beh > beh1 and not _spustam and int(porucha.get("n", -1)) == POR.DVOJICA + nn and not porucha.has("nova") and not ui._dlg_bezi, 60.0) or zivoty != 3:
				chyba.call("po strate životov sa nezačalo odznova")
				break
			ch = porucha["chyby"]
			await stretnutie.call("pozivotoch")
			await get_tree().create_timer(4.0).timeout
		if nn == 4 and not hos:
			for x in 3:
				zasah()
			if zivoty != 3 or _spustam:
				chyba.call("hosť po strate životov nepokračuje")
		# vypnúť a overiť môže ktokoľvek: raz jeden, raz druhý
		if (nn % 2 == 0) == hos:
			prepni_istic("main")
			el.zmeraj(_bod("IN1"), _bod("N"))
			el.zmeraj(_bod("o:main:0"), _bod("N"))
			el.zmeraj(_bod("o:main:0"), _bod("PE"))
			uloz()
		if not await cakaj.call(func(): return not hlavny and okP, 30.0):
			chyba.call("vypnutie a overenie neprišlo")
			break
		if nn == 2 and not hos:
			get_tree().create_timer(10.0).timeout.connect(func():
				print("TEST MPP hosť stráca spojenie")
				siet.ws.close())
		var moje: Array = ch.map(func(c): return c["d"])
		moje = moje.filter(func(d): return (moje.find(d) % 2 == 0) == hos)
		for d in moje:
			sel = null
			if d in porucha.get("povolene", []):
				_svorka(d)
				ui.obr.zavri()
			await _zapoj_podla_rady(d)
			ui.obr.zavri()
		if not await cakaj.call(func(): return POR.zle(self).is_empty() and siet.druhy >= 2, 120.0):
			chyba.call("po oprave ostalo zle: %s (moje %s)" % [POR.zle(self), moje])
			break
		if hos:
			for d in el.zariadenia():
				if el.kryt(d)["st"] != "on":
					await _zapoj_podla_rady(d)
					ui.obr.zavri()
			await cakaj.call(func(): return siet.druhy_pri == "", 20.0)
			await get_tree().create_timer(3.0).timeout
			prepni_istic("main")
			for m in mods:
				if not m["on"]:
					prepni_istic(m["id"])
			_prihovor()
			for d in el.zariadenia():
				if el.je_vypinac(d) and svietidla().any(func(x): return not samo.vyskusane(x) and d in samo.ovladace(x)):
					prepni_vypinac(d)
					await get_tree().create_timer(0.5).timeout
		if not await cakaj.call(func(): return hotovo and ui.menu.visible and not ui._dlg_bezi, 90.0):
			chyba.call("porucha %d neskončila: hotovo=%s zlé=%s ističe=%s hlavný=%s vypínače=%s kryty=%s" % [nn, hotovo, POR.zle(self), mods.map(func(m): return m["on"]), hlavny, vyp, el.zariadenia().filter(func(d): return el.kryt(d)["st"] != "on")])
			break
		var texty: Array = ui.menu.find_children("*", "Label", true, false).map(func(l): return l.text)
		var p: Dictionary = citaj_postup("poruchy", {})
		print("TEST MPP %s %d dom=%d chýb=%d hviezdy=%d čas=%d postup=%s\n   %s" % [kto, nn, kap_i + 1, ch.size(), hviezdy(), int(porucha["cas"]), p, texty])
		if int(p.get("dv", 0)) != nn + 1 or int(p.get("n", 0)) != (2 if hos else 0):
			chyba.call("postup sa nezapísal správne")
		if hviezdy() != (2 if nn == 0 or nn == 4 and not hos else 3):
			chyba.call("hviezdičky %d" % hviezdy())
		if not hos:
			var st = rozohrana_porucha()
			if st == null or int(st["i"]) != 2 or int(st.get("porucha", {}).get("n", -1)) != 1:
				chyba.call("stratila sa vlastná rozrobená porucha")
		await get_tree().create_timer(8.0).timeout
		if hos and nn + 1 < kolko:
			await spusti_poruchu_dvojica()
	Engine.time_scale = 1.0
	await get_tree().create_timer(3.0).timeout
	print("TEST MPP ", kto, " HOTOVO zle=", zle[0])


## Náhodne zlé zapojenie pre skúšku rady.
func _poprehadzuj(d: String, zily: Array) -> void:
	if el.pristroj(d) == "box":
		wg[d] = []
		for i in 4:
			wg[d].append({"id": "t%d" % i, "n": [2, 3, 2, 5][i]})
	var volne: Array = []
	for t in el.svorky(d):
		for i in int(t.get("cap", 1)):
			volne.append(t["id"])
	volne.shuffle()
	for c in zily:
		if not volne.is_empty() and randf() < 0.75:
			el.tp(d)[c["k"]] = volne.pop_back()


## --krabica_test=posun|pol|izo – ťažšie stavy krabice pre snímku: svorka posunutá pod ostatné, len časť žíl
## zapojená, dve žily v izolácii (spolu s --vyries a --obrazovka=box --kryt=dole).
func _krabica_test(d: String, druh: String) -> void:
	var zily: Array = el.zily(d).map(func(z): return z["k"])
	if druh == "posun":
		var lay: Array = el.box_layout(d)
		for l in lay:
			l["w"]["x"] = l["x"]
			l["w"]["y"] = l["y"]
		lay[1]["w"]["x"] = lay[0]["x"] + 14.0
		lay[1]["w"]["y"] = 170.0
	elif druh == "pol":
		for i in zily.size():
			if i % 2 == 1:
				el.tp(d).erase(zily[i])
	elif druh == "izo":
		el.tp(d)[zily[0]] = "X"
		el.tp(d)[zily[zily.size() - 1]] = "X"


func _vyries() -> void:
	_rk("zaciatok")
	# 1. vypnúť hlavný vypínač a overiť skúšačkou
	prepni_istic("main")
	_rk(JZ.t("hlavny vyp"))
	el.zmeraj(_bod("IN1"), _bod("N"))
	_rk("tv")
	el.zmeraj(_bod("IN1"), _bod("N"))
	el.zmeraj(_bod("o:main:0"), _bod("N"))
	el.zmeraj(_bod("o:main:0"), _bod("PE"))
	for m in mods:
		if m["t"] != "main":
			el.zmeraj(_bod("o:%s:0" % m["id"]), _bod("N"))
			el.zmeraj(_bod("o:%s:0" % m["id"]), _bod("PE"))
	print("TEST tv=", tv, " okP=", okP)
	_rk("overene")
	# 2. káble
	for w in k.get("wires", []):
		sel = w[2]
		_svorka(w[0])
		_svorka(w[1])
	print("TEST kable=", kable.keys())
	_rk("kable")
	for pr in k.get("panelMounts", []):
		var t: String = EL.I2M[pr]
		var m: Dictionary = el.osad(pr, el.volne_sloty(t)[0])
		for i in m["in"].size():
			m["in"][i] = i + 1
		m["nin"] = true
	_rk("osadene")
	if argy.has("tr_bez_zil"):
		return   # trailer: žily zapojí „hráč“ pred kamerou v obrazovke zapojenia
	# 3. žily v zariadeniach (kryty dole, káble odizolované, potom kryty späť)
	for d in el.zariadenia():
		for c in el.zily(d):
			odiz[d + "@" + c["k"].split("#")[0]] = true
		el.kryt(d)
	var wago := {}
	sel = null
	for d in el.zariadenia():
		var p: Dictionary = el.tp(d)
		var T: Array = el.svorky(d)
		for c in el.zily(d):
			var r: String = c["rola"]
			if d == "panel":
				if not rt.has("panel"):
					rt["panel"] = {}
				rt["panel"][c["k"]] = "L" if rt["panel"].size() % 2 == 0 else "R"
				var ci = el.obvod_zariadenia(k["wires"].filter(func(w): return w[0] + "|" + w[1] == c["k"].split("#")[0])[0][1])
				var m = null
				for x in mods:
					if ci.has("pre") and x.get("pre") == ci["id"]:
						m = x
				if m == null:
					for x in mods:
						if x.get("inv", false) and x["t"] == ci.get("need", ""):
							m = x
				var pol := 0
				var zr := EL.zaklad(r)
				if zr in ["L1", "L2", "L3"]:
					pol = int(zr.substr(1)) - 1
				if EL.je_faza(r):
					p[c["k"]] = "o:%s:%d" % [m["id"], pol]
				elif zr == "N" and m["t"] in ["rcbo", "rcbo3"]:
					p[c["k"]] = "n:" + m["id"]
				else:
					p[c["k"]] = zr
			elif el.pristroj(d) == "box":
				if r == "X":
					p[c["k"]] = "X"
				else:
					# jedna WAGO svorka pre každý druh vodiča (ako by to spravil elektrikár)
					var rovnake: Array = el.zily(d).filter(func(z): return z["rola"] == r)
					if not wago.has(d + r):
						var n := 2
						for x in EL.WG:
							if x >= rovnake.size():
								n = x
								break
						wgid += 1
						el.box_wago(d).append({"id": "g%d" % wgid, "n": n})
						wago[d + r] = ["g%d" % wgid, 0]
					p[c["k"]] = "w:%s:%d" % [wago[d + r][0], wago[d + r][1]]
					wago[d + r][1] += 1
			else:
				for t in T:
					if r in t.get("acc", []) or EL.zaklad(r) in t.get("acc", []):
						p[c["k"]] = t["id"]
						break
		print("TEST ", d, " hotove=", el.hotove(d), " chyby=", el.chyby(d))
	if argy.has("chyba"):
		var p: Dictionary = el.tp("lamp")
		for c in el.zily("lamp"):
			if c["rola"] == "Lsw" or c["rola"] == "L":
				p[c["k"]] = "N"
	_rk("zily")
	if str(argy.get("trailer", "")) == "zapni" or argy.has("tr_nezapinaj"):
		return   # trailer: prúd zapne až hráč vypínačom pred kamerou
	# 4. zapnúť
	prepni_istic("main")
	for m in mods:
		if not m["on"]:
			prepni_istic(m["id"])
	print("TEST istice=", mods.map(func(m): return m["on"]))
	print("TEST svieti=", svieti)
	_rk("zapnute")
	for d in el.zariadenia():
		if el.je_vypinac(d):
			prepni_vypinac(d)
	await get_tree().create_timer(1.3).timeout
	for sid in svetla:
		print("TEST L ", sid, " ", svetla[sid].light_energy)
	print("TEST svetla=", svietidla().map(func(x): return [x, svieti_svetlo(x)]), " vyp=", vyp)
	print("TEST toci=", namontovane.keys().filter(func(x): return is_instance_valid(namontovane[x]) and namontovane[x].get_meta("toci", false)), " kaluze=", get_tree().get_nodes_in_group("kaluz").size())
	print("TEST hotovo=", hotovo)
	for sp in spotr._s:
		print("TEST SPOTR %s=%s" % [sp["druh"], sp["ide"]])


## Skúška dediny: všetky dvere sa dajú zamerať, výzvy sedia, zamknutý dom nepustí,
## odomknutý spustí svoju kapitolu a po návrate je hráč pred jeho dverami.
func _dedina_test() -> void:
	var zle := []
	var d = miestnost
	print("TEST DED dvere=", d.dvere.size(), " budovy=", d.budovy.size(), " stav=", d.stav_kapitol)
	if d.dvere.size() != kapitoly.size():
		zle.append("počet dverí/miest %d != kapitol %d" % [d.dvere.size(), kapitoly.size()])
	for dv in d.dvere:
		var i: int = dv["kap"]
		presun_k_domu(i)
		await get_tree().create_timer(0.7).timeout
		# postav sa pred dvere a pozri sa na ne
		hrac.umiestni(dv["spawn"], float(dv["yaw"]) + PI)
		var ciel_b: Vector3 = obrys(dv["uzol"]).get_center()
		var smer: Vector3 = ciel_b - hrac.kamera.global_position
		hrac.pitch = atan2(smer.y, Vector2(smer.x, smer.z).length())
		hrac._otoc()
		for f in 4:
			await get_tree().process_frame
		var vz := _text_vyzvy()
		var ok: bool = ciel != null and ciel["druh"] == "dom" and int(ciel["kap"]) == i
		print("TEST DED %d %s ciel=%s výzva=„%s“" % [i + 1, d.stav_kapitol.get(i, "?"), ok, vz])
		if not ok:
			zle.append("dvere %d sa nedajú zamerať" % (i + 1))
		# hráč nesmie stáť v stene ani v plote
		var p0: Vector3 = hrac.global_position
		hrac.aktivny = true
		Input.action_press("vzad")
		await get_tree().create_timer(0.5).timeout
		Input.action_release("vzad")
		if hrac.global_position.distance_to(p0) < 0.3:
			zle.append("pred dverami %d sa nedá pohnúť" % (i + 1))
	# zamknutý dom nepustí, odomknutý spustí kapitolu
	var zamk := -1
	var otv := -1
	for i in d.stav_kapitol:
		if d.stav_kapitol[i] == "zamknute" and zamk < 0:
			zamk = i
		if d.stav_kapitol[i] != "zamknute" and otv < 0:
			otv = i
	if zamk >= 0:
		await _vojdi(zamk)
		if not v_dedine:
			zle.append("zamknutý dom %d pustil dnu" % (zamk + 1))
	if otv >= 0:
		_vojdi(otv)
		await get_tree().create_timer(2.5).timeout
		if v_dedine or kap_i != otv:
			zle.append("dom %d nespustil kapitolu (v_dedine=%s kap=%d)" % [otv + 1, v_dedine, kap_i + 1])
		await spusti_dedinu(otv)
		var p: Vector3 = hrac.global_position
		var ocak: Vector3 = miestnost.pred_dverami(otv)[0]
		print("TEST DED návrat pred dvere %d: vzdialenosť %.2f m" % [otv + 1, p.distance_to(ocak)])
		# pri rozlúčke so zákazníkom stojí elektrikár o meter ďalej od dverí (aby sa netlačili)
		var tol := 1.1 if klient and is_instance_valid(klient) else 0.5
		if p.distance_to(ocak) > tol:
			zle.append("po návrate nie je pred dverami")
	# mapa: otvoriť a zavrieť
	ui.prepni_mapu()
	await get_tree().process_frame
	var mapa_ok: bool = ui._mapa_okno != null and ui._mapa_okno.visible
	ui.prepni_mapu()
	print("TEST DED mapa=", mapa_ok)
	if not mapa_ok:
		zle.append("mapa sa neotvorila")
	# zvuk krokov: cesta, chodník, námestie, chodníček k domu a príjazd k prístrešku tvrdo, tráva mäkko
	d = miestnost   # dedina sa medzitým postavila znova
	var body := {"cesta": [Vector3(40, 0, 0.5), "concrete"], "chodník": [Vector3(-60, 0, 4.0), "concrete"],
		"námestie": [Vector3(20, 0, -14), "concrete"], "príjazd": [d.PRISTRESOK + Vector3(0, 0, -6), "concrete"],
		"tráva": [Vector3(60, 0, -40), "grass"], "pod stromom": [Vector3(-31.5, 0, 23), "grass"]}
	for dv in d.dvere:
		for b in d.budovy:
			# chodníček k dverám má každý dom s predzáhradkou (rovnaká podmienka ako pri stavbe)
			var k_plotu: float = absf(float(b["z"])) - float(b["d"]) * 0.5 - 4.9
			if b.get("kap", -1) == dv["kap"] and b["typ"] != "kostol" and b["id"] != "fara" and k_plotu >= 1.0 and k_plotu <= 9.0:
				body["chodníček %d" % (int(dv["kap"]) + 1)] = [dv["spawn"], "concrete"]
	var zle_kroky := []
	for n in body:
		var povrch: String = d.povrch_pod(body[n][0])
		if povrch != body[n][1]:
			zle_kroky.append("%s=%s" % [n, povrch])
	print("TEST DED kroky: ", body.size(), " bodov, zlé: ", zle_kroky)
	if not zle_kroky.is_empty():
		zle.append("zvuk krokov: " + ", ".join(zle_kroky))
	print("TEST DED problémy=", zle.size(), " ", zle)


## Skúška: hráč sa postaví pred cieľ a pozerá naň (pre film úkonov).
func _film_pohlad(p: Vector3, vzd: float, n := Vector3.ZERO) -> void:
	var smer := Vector3(n.x, 0, n.z)
	if smer.length() < 0.1:
		smer = Vector3(-p.x, 0, -p.z)
	smer = smer.normalized()
	var stoj := p + smer * vzd
	hrac.global_position = Vector3(stoj.x, 0, stoj.z)
	var d: Vector3 = p - (hrac.global_position + Vector3(0, hrac.vyska_oci(), 0))
	hrac.yaw = atan2(-d.x, -d.z)
	hrac.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	hrac.velocity = Vector3.ZERO
	hrac._otoc()


## Skúška: krátky film úkonov rúk – natáča sa cez --write-movie s pevným počtom snímok za sekundu.
func _film(postup: String) -> void:
	if hrac and hrac.ruky:
		hrac.ruky.necinnost = false
	await get_tree().create_timer(0.5).timeout
	for krok in postup.split(","):
		print("FILM ", krok)
		match krok:
			"otvor":
				for id in miestnost.kontajnery:
					var c: Dictionary = miestnost.kontajnery[id]
					if not c["otvoreny"] and is_instance_valid(c.get("g")):
						_film_pohlad(c["g"].global_position + Vector3(0, 0.25, 0), 1.3)
						await get_tree().create_timer(0.5).timeout
						await _otvor(c)
						await get_tree().create_timer(0.7).timeout
						break
			"zober", "zober_l":
				if krok == "zober":
					sel = null
				for c in klik.duplicate():
					if c["druh"] == "predmet" and is_instance_valid(c["uzol"]) and c["uzol"].is_visible_in_tree():
						_film_pohlad(c["uzol"].global_position, 1.15)
						await get_tree().create_timer(0.5).timeout
						await _zober(c)
						await get_tree().create_timer(0.9).timeout
						break
			"montuj":
				for c in klik.duplicate():
					if c["druh"] == "miesto":
						var m: Dictionary = c["m"]
						inv[m["acc"]] = max(1, inv.get(m["acc"], 0))
						sel = m["acc"]
						ui.obnov()
						_film_pohlad(Miestnost.wpos(m), 1.25, K.normala(m["wall"]))
						await get_tree().create_timer(0.8).timeout
						await _montuj(m)
						await get_tree().create_timer(0.9).timeout
						break
			"kabel":
				for w in k.get("wires", []):
					if svorky.has(w[0]) and svorky.has(w[1]) and not kable.has(w[0] + "|" + w[1]):
						sel = w[2]
						inv[sel] = max(1, inv.get(sel, 0))
						metre[sel] = max(40.0, metre.get(sel, 0.0))
						ui.obnov()
						_film_pohlad(svorky[w[1]]["p"], 1.7)
						await get_tree().create_timer(0.8).timeout
						_svorka(w[0])
						await get_tree().create_timer(1.0).timeout
						_svorka(w[1])
						await get_tree().create_timer(1.8).timeout
						break
			"vypinac":
				sel = null
				ui.obnov()
				for id in svorky:
					if el.je_vypinac(id) and el.hotove(id):
						_film_pohlad(svorky[id]["p"], 1.0)
						await get_tree().create_timer(0.6).timeout
						for i in 2:
							_svorka(id)
							await get_tree().create_timer(1.0).timeout
						break
			"zasah":
				await get_tree().create_timer(0.3).timeout
				zasah()
				await get_tree().create_timer(1.4).timeout
			"lampa":
				for i in 2:
					hrac.prepni_lampu()
					await get_tree().create_timer(1.0).timeout
			"pozri":
				if sel == null:
					for t in inv:
						if not IT[t].get("cable", 0):
							sel = t
							break
				ui.obnov()
				await get_tree().create_timer(0.6).timeout
				hrac.ruky.akcia("pozri")
				await get_tree().create_timer(3.0).timeout
			"chodza":
				hrac.aktivny = true
				Input.action_press("vpred")
				await get_tree().create_timer(1.8).timeout
				Input.action_release("vpred")
				Input.action_press("vpravo")
				await get_tree().create_timer(0.9).timeout
				Input.action_release("vpravo")
				await get_tree().create_timer(0.6).timeout
			_:
				if krok.begins_with("cakaj"):
					await get_tree().create_timer(float(krok.substr(5))).timeout
	await get_tree().create_timer(0.3).timeout


## Skúška: ktoré textúry v scéne zaberajú najviac pamäte grafiky.
func _tex_diag() -> void:
	for f in 5:
		await get_tree().process_frame
	var videne := {}
	var zoznam := []
	var pridaj := func(t, odkial: String):
		if t == null or not (t is Texture2D) or videne.has(t):
			return
		videne[t] = true
		var img: Image = t.get_image() if t is ImageTexture or t is CompressedTexture2D else null
		var fmt := img.get_format() if img else -1
		var mb: float = (img.get_data_size() / 1048576.0) if img else 0.0
		zoznam.append([mb, "%dx%d f=%d %s %s" % [t.get_width(), t.get_height(), fmt, t.resource_path.get_file(), odkial]])
	for mi in miestnost.find_children("*", "GeometryInstance3D", true, false):
		var mats := []
		if mi.material_override:
			mats.append(mi.material_override)
		if mi is MeshInstance3D and mi.mesh:
			for i in mi.mesh.get_surface_count():
				var sm = mi.get_active_material(i)
				if sm:
					mats.append(sm)
		for m in mats:
			if m is BaseMaterial3D:
				for slot in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_ORM, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_EMISSION]:
					pridaj.call(m.get_texture(slot), mi.name)
			elif m is ShaderMaterial:
				for u in m.shader.get_shader_uniform_list():
					var v = m.get_shader_parameter(u["name"])
					if v is Texture2D:
						pridaj.call(v, "shader:" + str(u["name"]))
	zoznam.sort_custom(func(a, b): return a[0] > b[0])
	var spolu := 0.0
	for z in zoznam:
		spolu += z[0]
	print("TEX s3tc=%s bptc=%s textúr=%d spolu=%.1f MB monitor=%.1f MB" % [RenderingServer.has_os_feature("s3tc"), RenderingServer.has_os_feature("bptc"), zoznam.size(), spolu, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	for i in mini(18, zoznam.size()):
		print("TEX %.1f MB %s" % [zoznam[i][0], zoznam[i][1]])
	# modely v zásobníku (každý drží svoje textúry, kým ho zásobník nepustí)
	var ZZ = Miestnost.Z
	var mdl_spolu := 0.0
	for id in ZZ._mdl:
		var ps: PackedScene = ZZ._mdl[id]
		if ps == null:
			continue
		var uzol := ps.instantiate()
		var videne_m := {}
		var mb := 0.0
		for mi in uzol.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			for i in mi.mesh.get_surface_count():
				var mat = mi.mesh.surface_get_material(i)
				if mat is BaseMaterial3D:
					for slot in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_ORM, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_EMISSION]:
						var tx = mat.get_texture(slot)
						if tx and not videne_m.has(tx):
							videne_m[tx] = true
							var im: Image = tx.get_image()
							if im:
								mb += im.get_data_size() / 1048576.0
		uzol.free()
		mdl_spolu += mb
		print("TEXMDL %.1f MB %s" % [mb, id])
	var tex_spolu := 0.0
	for k in ZZ._tex:
		var t = ZZ._tex[k]
		if t is Texture2D:
			var im2: Image = t.get_image()
			if im2:
				tex_spolu += im2.get_data_size() / 1048576.0
	print("TEXMDL modely spolu %.1f MB (%d), textúry v zásobníku %.1f MB (%d), materiálov %d" % [mdl_spolu, ZZ._mdl.size(), tex_spolu, ZZ._tex.size(), ZZ._mat.size()])
	# koľko pamäte berú pracovné textúry: postupne ich zmenšíme a meriame rozdiel
	var tm := func() -> float: return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	var vp := get_viewport()
	var kroky := [
		["pozičné tiene → 1024", func(): vp.positional_shadow_atlas_size = 1024],
		["tiene mesiaca → 1024", func(): RenderingServer.directional_shadow_atlas_set_size(1024, true)],
		["objemová hmla vyp.", func(): miestnost.env.volumetric_fog_enabled = false],
		["SSAO+SSIL+SSR vyp.", func():
			miestnost.env.ssao_enabled = false
			miestnost.env.ssil_enabled = false
			miestnost.env.ssr_enabled = false],
		["SDFGI vyp.", func(): miestnost.env.sdfgi_enabled = false],
		["žiara vyp.", func(): miestnost.env.glow_enabled = false],
		["obloha → farba", func(): miestnost.env.background_mode = Environment.BG_COLOR],
		["miestnosť preč", func(): miestnost.visible = false],
	]
	for k in kroky:
		var pred: float = tm.call()
		k[1].call()
		for f in 4:
			await get_tree().process_frame
		print("TEXDELTA %-26s -%.1f MB (ostáva %.1f MB)" % [k[0], pred - float(tm.call()), tm.call()])


## Koľko kresliacich postupov grafická karta vyrobila od minula: pri načítaní siete (na pozadí),
## pri vložení do scény a až pri kreslení (to by hráč pocítil ako seknutie).
var _postupy_pred := [0, 0, 0]

func _postupy() -> String:
	var ter := [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW].map(func(m): return int(Performance.get_monitor(m)))
	var v := "načítanie +%d, vloženie +%d, kreslenie +%d" % [ter[0] - _postupy_pred[0], ter[1] - _postupy_pred[1], ter[2] - _postupy_pred[2]]
	_postupy_pred = ter
	return v


func _cas_prechodov() -> void:
	# ako dlho trvá prechod dom → dedina → ďalší dom a ako dlho hra pritom „zamrzne“ (najdlhšia snímka)
	Engine.max_fps = 60   # ako na obrazovke – inak by samotné kreslenie bralo vláknam procesor
	var naj := [0.0]
	var bezi := [true]
	var sledovac := func():
		var p := Time.get_ticks_usec()
		while bezi[0]:
			await get_tree().process_frame
			var te := Time.get_ticks_usec()
			naj[0] = maxf(naj[0], (te - p) / 1000.0)
			p = te
	sledovac.call()
	for i in int(argy.get("cas_prechodov", "6")):
		for kam in ["kapitola", "dedina"]:
			naj[0] = 0.0
			var t0 := Time.get_ticks_msec()
			if kam == "kapitola":
				await spusti(i, false)
			else:
				await spusti_dedinu(i)
			var cas: int = Time.get_ticks_msec() - t0
			await get_tree().create_timer(1.0).timeout
			print("TEST PRECH %s %d: %5d ms, najdlhšie zamrznutie %5.0f ms, kresliace postupy: %s" % [kam, i + 1, cas, naj[0], _postupy()])
			# hráč medzitým číta hodnotenie alebo kráča – vtedy sa chystá ďalšie miesto
			naj[0] = 0.0
			if kam == "kapitola":
				hotovo = true
				_priprav_dedinu()
			elif i + 1 < kapitoly.size():
				hrac.umiestni(miestnost.pred_dverami(i + 1)[0], 0.0)
			await get_tree().create_timer(float(argy.get("prestavka", "4"))).timeout
			print("TEST PRECH   medzitým najdlhšia snímka %5.0f ms%s" % [naj[0], (", dedina " + ("stojí" if _dedina_vopred and _dedina_vopred.hotova else "nestojí")) if kam == "kapitola" else ""])
	bezi[0] = false


func _testovacie_kroky() -> void:
	if argy.has("prepinaj"):
		await preload("res://skripty/skuska_opica.gd").new().prepinaj(self, int(argy["prepinaj"]))
		get_tree().quit()
		return
	if argy.has("fero_hovor") and v_dedine:
		ui.dialog(FERO.rozhovor(int(argy["fero_hovor"])))   # snímka rozhovoru
	if argy.has("kamarat"):
		# snímky hry vo dvojici bez spojenia: --kamarat=x,z,otočenie[,vec v ruke]
		var kk: PackedStringArray = str(argy["kamarat"]).split(",")
		siet.skuska = true
		siet.som_hostitel = true
		siet.druhy = 2
		siet.druhy_porucha = true
		siet.meno_druheho = "Zuzka"
		siet.zena_druheho = true
		siet._sprava({"t": "p", "x": float(kk[0]), "z": float(kk[1]), "y": float(kk[2]), "pi": -0.05, "c": 0, "s": kk[3] if kk.size() > 3 else ""})
	if argy.has("porucha_koniec"):
		porucha["cas"] = 194.0
		ui.ukaz_opravenu_poruchu()
		await get_tree().create_timer(1.6).timeout
	if argy.has("porucha_test"):
		await _porucha_test()
		get_tree().quit()
		return
	if argy.has("postupy"):
		print("TEST POSTUPY po stavbe: ", _postupy())
		for f in 4:
			await get_tree().process_frame
		print("TEST POSTUPY prvé snímky: ", _postupy())
		await get_tree().create_timer(20.0).timeout
		print("TEST POSTUPY neskôr: ", _postupy(), " pamäť textúr %d MB, sietí %d MB" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])
		get_tree().quit()
		return
	if argy.has("supis_zdrojov"):
		# vývoj: čo všetko scéna načíta z balíka (pre zdroje_scen.gd)
		await get_tree().create_timer(2.0).timeout
		for zk in Miestnost.Z.zaznam:
			print("ZDROJ ", zk)
		Miestnost.Z.podrz_programy(get_tree().root)
		print("DRUHY ", Miestnost.Z.uloz_druhy())
		get_tree().quit()
		return
	if argy.has("trailer"):
		await preload("res://skripty/trailer.gd").new(self).natoc(str(argy["trailer"]))
		get_tree().quit()
		return
	if argy.has("tulanie"):
		await _tulanie(float(str(argy["tulanie"]).split(":")[0]), int(argy.get("seed", "1")))
	if argy.has("svetla_test"):
		for i in 30:
			await get_tree().process_frame
		load("res://skripty/skuska_svetla.gd").spusti(self)
	if argy.has("skok_test"):
		# skok: výška výskoku, dopad späť na zem, v podrepe sa neskáče, kláves Medzera
		hrac.aktivny = true
		await get_tree().create_timer(0.6).timeout
		var y0: float = hrac.global_position.y
		var naj := y0
		Input.action_press("skok")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("skok")
		for f in 90:
			await get_tree().physics_frame
			naj = maxf(naj, hrac.global_position.y)
		var dole: float = hrac.global_position.y - y0
		Input.action_press("cupnut")
		await get_tree().create_timer(0.5).timeout
		var naj_c: float = hrac.global_position.y
		Input.action_press("skok")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("skok")
		for f in 40:
			await get_tree().physics_frame
			naj_c = maxf(naj_c, hrac.global_position.y)
		Input.action_release("cupnut")
		print("TEST SKOK výška=%.2f m dopad=%.3f podrep=%.3f kláves=%s ok=%s" % [naj - y0, dole, naj_c - y0, Klavesy.nazov("skok"), naj - y0 > 0.4 and naj - y0 < 0.75 and absf(dole) < 0.02 and naj_c - y0 < 0.02])
		get_tree().quit()
		return
	if argy.has("tex_diag"):
		await _tex_diag()
		get_tree().quit()
		return
	if argy.has("ovladac_test") and v_dedine:
		await load("res://skripty/skuska_ovladaca.gd").dedina(self)
		return
	if argy.has("dedina_test"):
		await _dedina_test()
		get_tree().quit()
		return
	if argy.has("film"):
		await _film(str(argy["film"]))
		get_tree().quit()
		return
	if argy.has("flex"):
		var ab: PackedStringArray = argy["flex"].split(",")
		print("TEST flex ", ab, " -> ", _flex_kabel(ab[0], ab[1], true), " wires=", k["wires"].map(func(w): return w[0] + "|" + w[1]))
	if argy.has("dosah_test"):
		await _dosah_test()
		get_tree().quit()
		return
	if argy.has("hrac_test"):
		if not bool(nastavenia.get("mys_pohlad", true)):
			var stred_o := InputEventMouseMotion.new()      # voľná myš: ukazovateľ stojí v strede obrazovky
			stred_o.position = get_window().size / 2.0
			stred_o.global_position = stred_o.position
			Input.parse_input_event(stred_o)
			await get_tree().process_frame
		await _hrac_test()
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
		print("TEST montaz hotova")
		print("TEST inv=", inv, " namontovane=", namontovane.keys(), " potrebne=", potrebne(), " ziskane=", ziskane)
	if argy.has("rad_snimok"):
		_rad_snimok()
	if argy.has("vyries"):
		await _vyries()
	if argy.has("vychod_test"):
		# po dokončení: dvere sa dajú zamerať a otvoriť, hráč sa ocitne v dedine pred správnym domom
		ukaz_vychod()
		var g: Node3D = miestnost.vychod if miestnost and not v_dedine else null
		if g:       # zastávka pod holým nebom dvere nemá, z nej sa ide rovno do dediny
			var pred: Vector3 = g.global_position + g.global_transform.basis.z * 1.3
			hrac.umiestni(Vector3(pred.x, 0, pred.z), 0.0)
			var sm: Vector3 = (obrys(g).get_center() - hrac.kamera.global_position)
			hrac.yaw = atan2(-sm.x, -sm.z)
			hrac.pitch = atan2(sm.y, Vector2(sm.x, sm.z).length())
			hrac._otoc()
			for f in 4:
				await get_tree().process_frame
			var vz := _text_vyzvy()
			print("TEST VYCHOD ciel=", ciel != null and ciel["druh"] == "vychod", " výzva=„", vz, "“")
			pouzi()
		await get_tree().create_timer(3.0).timeout
		var ocak: Vector3 = miestnost.pred_dverami(kap_i)[0] if v_dedine else Vector3.INF
		print("TEST VYCHOD v_dedine=", v_dedine, " vzdialenosť od dverí domu=%.2f" % hrac.global_position.distance_to(ocak))
		print("TEST ROZLUCKA klient=", klient.kto if klient and is_instance_valid(klient) else "-")
		if argy.has("vychod_otoc") and klient and is_instance_valid(klient):
			# snímka: elektrikár sa otočí a zákazník mu máva spred domu
			_pozri_na(klient.hlava_bod(), 0.3)
			await get_tree().create_timer(1.4).timeout
	if argy.has("kable_test"):
		# natiahne všetky káble (bez zapojenia) – na snímky vedenia v drážkach, lištách a trubkách
		for w in k.get("wires", []):
			sel = w[2]
			inv[w[2]] = maxi(1, int(inv.get(w[2], 0)))
			metre[w[2]] = 99.0
			_svorka(w[0])
			_svorka(w[1])
		await get_tree().create_timer(4.0).timeout
		print("TEST KABLE natiahnuté=", kable.keys(), " štýl=", K.styl(k))
		if str(argy["kable_test"]) == "sadra":
			_zasadruj()
			await get_tree().create_timer(3.0).timeout
	if argy.has("ulozenie"):
		for w in k.get("wires", []):
			sel = w[2]
			_svorka(w[0])
			_svorka(w[1])
		prepni_istic("main")
		el.kryt("box")["st"] = "off"
		odiz["box@test"] = true
		print("TEST pred: kryt=", kryt, " odiz=", odiz, " inv=", inv, " mont=", namontovane.keys(), " kable=", kable.keys(), " hlavny=", hlavny)
		_zapis_stav()
		await spusti(kap_i, false, rozohrana_porucha() if not porucha.is_empty() else nacitaj_stav(kap_i))
		print("TEST po:   kryt=", kryt, " odiz=", odiz, " inv=", inv, " mont=", namontovane.keys(), " kable=", kable.keys(), " hlavny=", hlavny, " klik=", klik.size())
	if argy.has("pozicia"):
		var c: Array = Array(argy["pozicia"].split(",")).map(func(x): return float(x))
		hrac.umiestni(Vector3(c[0], 0, c[2]), c[3])
		hrac.pitch = c[4]
		hrac._otoc()
	if argy.has("drz"):
		sel = argy["drz"]
		ui.obnov()
	if argy.has("tahaj"):
		caka = argy["tahaj"]
	if argy.has("mys_klik"):
		# voľná myš: kurzor na vec → zameranie a použitie; vzdialená vec → „Podíď bližšie“
		nastavenia["mys_pohlad"] = false
		hrac.mys_pohlad = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var vp := get_viewport()
		var posun := func(q: Vector2):
			var mm := InputEventMouseMotion.new()
			mm.position = q
			mm.global_position = q
			Input.parse_input_event(mm)
			Input.warp_mouse(q)
			for i in 3:
				await get_tree().process_frame
		var klikni := func(q: Vector2):
			for pr in [true, false]:
				var mb := InputEventMouseButton.new()
				mb.button_index = MOUSE_BUTTON_LEFT
				mb.pressed = pr
				mb.position = q
				mb.global_position = q
				Input.parse_input_event(mb)
				await get_tree().process_frame
			for i in 3:
				await get_tree().process_frame
		var c0 = null
		for c in klik:
			if c["druh"] == "kont" and not miestnost.kontajnery[c["id"]]["otvoreny"]:
				c0 = c
				break
		var stred: Vector3 = obrys(c0["uzol"]).get_center()
		var k2 := Vector2(-stred.x, 1.0 - stred.z).normalized()
		# blízko: 1,1 m pred debnou, pozerám mierne vedľa, kurzor priamo na debnu
		hrac.umiestni(Vector3(stred.x + k2.x * 1.1, 0, stred.z + k2.y * 1.1), atan2(k2.x, k2.y) + 0.35)
		hrac.pitch = -0.35
		hrac._otoc()
		await get_tree().process_frame
		var sp: Vector2 = hrac.kamera.unproject_position(stred)
		await posun.call(sp)
		print("TEST MK viewport=", vp.get_visible_rect().size, " mys=", vp.get_mouse_position(), " bod=", sp, " ciel=", ciel["druh"] + ":" + str(ciel.get("id", "")) if ciel else "nic")
		await klikni.call(sp)
		print("TEST MK po kliku otvorena=", miestnost.kontajnery[c0["id"]]["otvoreny"])
		# ďaleko: iná zatvorená debna 4+ m od hráča
		var c1 = null
		for c in klik:
			if c["druh"] in ["kont", "svorka"] and c != c0 and (c["druh"] != "kont" or not miestnost.kontajnery[c["id"]]["otvoreny"]):
				hrac.umiestni(Vector3(0, 0, 0), 0.0)
				if _dxz(c) > 2.5:
					c1 = c
					break
		var st1: Vector3 = obrys(c1["uzol"]).get_center()
		var smer := Vector2(st1.x, st1.z).normalized()
		hrac.umiestni(Vector3(0, 0, 0), atan2(-smer.x, -smer.y))
		hrac.pitch = atan2(st1.y - 1.6, Vector2(st1.x, st1.z).length())
		hrac._otoc()
		await get_tree().process_frame
		var sp1: Vector2 = hrac.kamera.unproject_position(st1)
		await posun.call(sp1)
		var pred = ciel
		await klikni.call(sp1)
		print("TEST MK ďaleko ", c1["druh"], ":", c1.get("id", ""), " dxz=%.1f" % _dxz(c1), " ciel=", pred, " oznam=", ui.oznam_l.text if ui.oznam_panel.visible else "")
	if argy.has("mp_zivoty"):
		if siet.som_hostitel:
			await get_tree().create_timer(2.0).timeout
			for c in klik.duplicate():
				if c["druh"] == "predmet":
					await _zober(c)
					break
			await get_tree().create_timer(6.0).timeout
			print("TEST MPZ host pred: inv=", inv, " zobrate=", zobrate)
			for i in 3:
				await zasah()
			await get_tree().create_timer(5.0).timeout
			print("TEST MPZ host po: zivoty=", zivoty, " inv=", inv, " zobrate=", zobrate)
			await get_tree().create_timer(4.0).timeout
		else:
			for i in 3:
				await zasah()
			print("TEST MPZ hosť: zivoty=", zivoty, " kap=", kap_i, " uraz_okno=", not ui.hud.visible)
			for i in int(argy.get("tah_rozbeh", "12")):
				await get_tree().create_timer(2.0).timeout
				print("TEST MPZ hosť t=", i * 2, " zobrate=", zobrate, " kable=", kable.size(), " mont=", namontovane.size())
	if argy.has("text_fit"):
		# nápisy kreslené priamo (rozvádzač, meranie, schémy, zapájanie): v každom jazyku sa
		# musia zmestiť do obrázka a nesmú sa prekrývať viac než v slovenčine
		var PKs = preload("res://skripty/panel_kresba.gd")
		var SKs = preload("res://skripty/schema_kresba.gd")
		var ZKs = preload("res://skripty/zapojenie_kresba.gd")
		var SC := 1.5
		var zber := func(texty: Array, sirka: float) -> Array:
			var boxy: Array = []
			for t in texty:
				var f: Font = t[4]
				var vel: int = PKs.vel_pre(t, SC)
				if vel < int(round(t[2] * SC)) * 0.8:
					print("TEST FIT zmenšené %s → %d %%: %s" % [JZ.kod, int(100.0 * vel / round(t[2] * SC)), t[1]])
				var w: float = f.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel).x / SC
				var x0: float = t[0].x
				var v: float = vel / SC
				var x: float = x0 - (w / 2.0 if t[5] == "middle" else 0.0)
				boxy.append([str(t[1]), Rect2(x, t[0].y - v * 0.72, w, v * 0.9)])
			return boxy
		var obrazky := func() -> Dictionary:
			var r := {}
			var pk = PKs.new()
			pk.nastav(self)
			for mer in [false, true]:
				pk.meranie = mer
				pk._svg()
				r["panel" + ("_meranie" if mer else "")] = [zber.call(pk._texty, 360.0), 360.0]
			pk.free()
			for d in el.zariadenia():
				var sk = SKs.new()
				sk.nastav(self, d, 860)
				sk._svg()
				r["schema_" + d] = [zber.call(sk._texty, 820.0), 820.0]
				sk.free()
				var zk = ZKs.new()
				zk.nastav(self, d)
				zk._svg()
				r["zapoj_" + d] = [zber.call(zk._texty, zk._vb().x), zk._vb().x]
				zk.free()
			return r
		var prekryvy := func(boxy: Array) -> Dictionary:
			var r := {}
			for i in boxy.size():
				for j in range(i + 1, boxy.size()):
					var a1: Rect2 = boxy[i][1].grow(-0.6)
					var b1: Rect2 = boxy[j][1].grow(-0.6)
					if a1.intersects(b1):
						r["%d|%d" % [i, j]] = [boxy[i][0], boxy[j][0]]
			return r
		var povodny: String = JZ.kod
		zmen_jazyk("sk")
		var zaklad: Dictionary = obrazky.call()
		var chyb := 0
		for jz in JZ.JAZYKY:
			zmen_jazyk(jz[0])
			var teraz: Dictionary = obrazky.call()
			for nm in teraz:
				var boxy: Array = teraz[nm][0]
				var sirka: float = teraz[nm][1]
				for b in boxy:
					var rr: Rect2 = b[1]
					if rr.position.x < -0.5 or rr.end.x > sirka + 0.5:
						chyb += 1
						print("TEST FIT %s %s mimo obrázka (%.0f–%.0f / %.0f): %s" % [jz[0], nm, rr.position.x, rr.end.x, sirka, b[0]])
				var zp: Dictionary = prekryvy.call(zaklad[nm][0]) if zaklad.has(nm) and zaklad[nm][0].size() == boxy.size() else {}
				var pr: Dictionary = prekryvy.call(boxy)
				for kl in pr:
					if not zp.has(kl):
						chyb += 1
						print("TEST FIT %s %s prekryv: %s  ×  %s" % [jz[0], nm, pr[kl][0], pr[kl][1]])
		zmen_jazyk(povodny)
		print("TEST FIT hotovo chyb=", chyb)
		get_tree().quit()
		return
	if argy.has("audit"):
		# kontrola dát kapitoly: je všetko potrebné naozaj k dispozícii?
		var a_zle: Array = []
		var mam := {}
		var metre_k := {}
		for it in k.get("items", []):
			mam[it["t"]] = mam.get(it["t"], 0) + 1
			if IT.get(it["t"], {}).get("cable", 0):
				metre_k[it["t"]] = metre_k.get(it["t"], 0.0) + float(it.get("m", IT[it["t"]].get("m", 30)))
		var treba := {}
		for m in k.get("mounts", []):
			treba[m["acc"]] = treba.get(m["acc"], 0) + 1
		for m in k.get("panelMounts", []):
			if m is Dictionary and m.has("acc"):
				treba[m["acc"]] = treba.get(m["acc"], 0) + 1
		for t in treba:
			if mam.get(t, 0) < treba[t]:
				a_zle.append("málo %s: treba %d, je %d" % [t, treba[t], mam.get(t, 0)])
		var ma_skusacku: bool = kap_i > 0 or mam.has("tester")
		if not ma_skusacku:
			a_zle.append("chýba skúšačka")
		var cesty: Array = []
		var treba_m := {}
		for w in k.get("wires", []):
			if not svorky.has(w[0]) or not svorky.has(w[1]):
				a_zle.append("svorka neexistuje: %s / %s" % [w[0], w[1]])
				continue
			var body := K.najlepsia_trasa(svorky[w[0]], svorky[w[1]], k, cesty)
			cesty.append(body)
			treba_m[w[2]] = treba_m.get(w[2], 0.0) + K.dlzka(body)
		for t in treba_m:
			var je: float = metre_k.get(t, 0.0)
			print("TEST AUDIT kábel %s: treba %.1f m, je %.1f m (rezerva %d %%)" % [t, treba_m[t], je, int(100.0 * (je - treba_m[t]) / max(treba_m[t], 0.01))])
			if je < treba_m[t] * 1.15:
				a_zle.append("tesno alebo málo kábla %s: treba %.1f m, je %.1f m" % [t, treba_m[t], je])
		var konty := {}
		for c in k.get("cont", []):
			konty[c["id"]] = true
		for it in k.get("items", []):
			if it.has("in") and not konty.has(it["in"]):
				a_zle.append("predmet %s v neexistujúcom kontajneri %s" % [it["t"], it["in"]])
		print("TEST AUDIT kapitola %d: %s" % [kap_i + 1, "OK" if a_zle.is_empty() else str(a_zle)])
		get_tree().quit()
		return
	if argy.has("jazyk_test"):
		# prepínanie jazyka počas rozohranej kapitoly: nič nesmie spadnúť a texty sa musia zmeniť
		var povodny: String = JZ.kod
		for kd in ["en", "de", "cs", "pl", "hu", "sk"]:
			zmen_jazyk(kd)
			await get_tree().process_frame
			print("TEST JAZYK ", kd, " | ", ui.ulohy_text.text.split("\n")[1] if ui.ulohy_text else "", " | ", rada().substr(0, 60), " | ", nazov(k["mounts"][0]["id"]))
		zmen_jazyk(povodny)
	if argy.has("mutacie"):
		# po vyriešení: každú žilu skús dať na každú inú svorku; vypíš presuny, ktoré hra neoznačí ako chybu
		var prešlo: Array = []
		var spolu := 0
		for d in el.zariadenia():
			var P: Dictionary = el.tp(d)
			var ciele: Array = []
			var kap := {}
			for t in (el.panel_svorky() if d == "panel" else el.svorky(d)):
				if t.has("acc") or t.has("cap") or t.get("wago", false):
					ciele.append(t["id"])
					kap[t["id"]] = int(t.get("cap", 1))
			for c in el.zily(d):
				var povod = P.get(c["k"])
				if povod == null:
					continue
				for ci in ciele:
					if ci == povod:
						continue
					var plne := 0
					for kk in P:
						if kk != c["k"] and P[kk] == ci:
							plne += 1
					if plne >= kap[ci]:
						continue
					P[c["k"]] = ci
					spolu += 1
					var er: Array = el.chyby(d)
					if d != "panel":
						var ob = el.obvod_zariadenia(d)
						if ob != null:
							er += el.chyby_panel(ob["id"])
					for e in er:
						print("TEST HLAS ", e)
					if er.is_empty():
						var typ := ""
						if str(ci).begins_with("o:"):
							typ = JZ.t(" [%s → %s]") % [el.modul(str(povod).split(":")[1])["t"], el.modul(str(ci).split(":")[1])["t"]]
						prešlo.append(JZ.t("%s: %s (%s) %s → %s%s") % [d, c["farba"], c["rola"], povod, ci, typ])
				P[c["k"]] = povod
		print("TEST MUT presunov=%d bez chyby=%d" % [spolu, prešlo.size()])
		for x in prešlo:
			print("TEST MUT   ", x)
	if argy.has("zakrytie_test"):
		load("res://skripty/skuska_zakrytia.gd").spusti(self)
		get_tree().quit()
	if argy.has("otvor_test"):
		prepni_istic("main")
		el.zmeraj(_bod("IN1"), _bod("N"))
		el.zmeraj(_bod("o:main:0"), _bod("N"))
		el.zmeraj(_bod("o:main:0"), _bod("PE"))
		for w in k["wires"]:
			if "box" in [w[0], w[1]]:
				sel = w[2]
				_svorka(w[0])
				_svorka(w[1])
				break
		for c in klik:
			if c["druh"] == "svorka" and c["id"] == "box":
				ciel = c
		sel = "c15"
		zachyt_mys()
		var ev := InputEventKey.new()
		ev.keycode = KEY_F
		ev.physical_keycode = KEY_F
		ev.pressed = true
		_input(ev)
		await get_tree().process_frame
		print("TEST OTV obrazovka=", ui.obr.otvorena(), " druh=", ui.obr.druh, " zariadenie=", ui.obr.zariadenie, " v ruke=", sel, " ťahám=", caka)
		print("TEST OTV dialóg: ", G("klávesom {kl:otvorit} a {kl:pouzit}"))
	if argy.has("mp_vypadok"):
		# výpadok spojenia u hosťa: spojenie spadne, hra sa má sama pripojiť späť
		if siet.som_hostitel:
			for t in 40:
				await get_tree().create_timer(1.0).timeout
				if t % 5 == 0 or t > 35:
					print("TEST MPV hostiteľ t=%d druhy=%d pripojený=%s veci na zemi=%d" % [t, siet.druhy, siet.zapnute(), na_zemi.size()])
		else:
			await get_tree().create_timer(2.0).timeout
			dostan("lamp")
			dostan("c15")
			uloz()
			await get_tree().create_timer(1.0).timeout
			var inv0 := inv.duplicate()
			print("TEST MPV hosť pred výpadkom druhy=", siet.druhy, " inv=", inv0)
			siet.ws.close()
			for t in 12:
				await get_tree().create_timer(1.0).timeout
				if siet.zapnute() and siet.druhy >= 2 and t > 2:
					break
			await get_tree().create_timer(2.0).timeout
			print("TEST MPV hosť po: pripojený=", siet.zapnute(), " druhy=", siet.druhy, " pokusy=", siet._pokusy, " inv=", inv, " kap=", kap_i)
	if argy.has("kabel_popis"):
		for z in klik:
			if z["druh"] == "miesto":
				ciel = z
				print("TEST POPIS miesto: ", _text_vyzvy(), " | ", _meno_ciela(z))
		ciel = null
		var zle := 0
		for kl in kable:
			var b: PackedVector3Array = kable[kl]
			var i := b.size() / 2
			var stred: Vector3 = (b[max(i - 1, 0)] + b[i]) * 0.5
			var od: Vector3 = stred + Vector3(0.35, -0.25, 0.9).normalized() * 1.3
			var trafil = _luc_kabel(od, (stred - od).normalized(), 3.0)
			if trafil != kl:
				zle += 1
			print("TEST POPIS %s → zameraný %s: %s" % [kl, trafil, popis_kabla(str(trafil)) if trafil != null else "-"])
		print("TEST POPIS netrafené=", zle)
	if argy.has("vznasanie"):
		# voľne položené predmety: spodok má ležať na povrchu pod nimi – lúč nadol proti trojuholníkom skutočných modelov
		var predmety: Array = klik.filter(func(z): return z["druh"] == "predmet" and is_instance_valid(z["uzol"])).map(func(z): return z["uzol"])
		var modely: Array = []
		for mi in miestnost.find_children("*", "MeshInstance3D", true, false):
			var cudzi := false
			for u in predmety:
				if u == mi or u.is_ancestor_of(mi):
					cudzi = true
			if cudzi or not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			modely.append([mi, mi.global_transform * mi.get_aabb()])
		var tm_cache := {}
		for z in klik:
			if z["druh"] != "predmet" or not is_instance_valid(z["uzol"]):
				continue
			var bb := obrys(z["uzol"])
			if bb.size == Vector3.ZERO:
				continue
			var povrch := -1.0
			for dx in [-0.25, 0.0, 0.25]:
				for dz in [-0.25, 0.0, 0.25]:
					var bod := bb.get_center() + Vector3(bb.size.x * dx, 0, bb.size.z * dz)
					var zac := Vector3(bod.x, max(bb.position.y + 0.025, bb.get_center().y), bod.z)
					for md in modely:
						var a: AABB = md[1]
						if bod.x < a.position.x or bod.x > a.end.x or bod.z < a.position.z or bod.z > a.end.z or a.position.y > zac.y:
							continue
						var mi: MeshInstance3D = md[0]
						var tm = tm_cache.get(mi.mesh)
						if tm == null:
							tm = mi.mesh.generate_triangle_mesh()
							tm_cache[mi.mesh] = tm
						if tm == null:
							continue
						var inv := mi.global_transform.affine_inverse()
						var r: Dictionary = tm.intersect_ray(inv * zac, (inv.basis * Vector3.DOWN).normalized())
						if not r.is_empty():
							var hy: float = (mi.global_transform * r["position"]).y
							if hy <= zac.y and hy > povrch:
								povrch = hy
			var medzera: float = bb.position.y - povrch
			var idx = z["uzol"].get_meta("info", {}).get("idx", -1)
			print("TEST VZN %s idx=%s %s spodok=%.3f povrch=%.3f medzera=%+.3f%s" % [z["t"], idx, bb.get_center(), bb.position.y, povrch, medzera, "  <<<" if absf(medzera) > 0.025 else ""])
	if argy.has("nacitaj_fuzz"):
		# poškodené uložené hry: menu ich má zahodiť alebo načítať bez chyby skriptu
		var dir := str(argy["nacitaj_fuzz"])
		var subory := Array(DirAccess.get_files_at(dir))
		subory.sort()
		for f in subory:
			print("TEST FZ >>> ", f)
			var fa := FileAccess.open(SUBOR_STAV, FileAccess.WRITE)
			fa.store_string(FileAccess.get_file_as_string(dir + "/" + f))
			fa.close()
			var st = _citaj_stav(SUBOR_STAV)
			if st == null:
				print("TEST FZ <<< ", f, " zahodené")
				continue
			await spusti(int(st["i"]), false, st)
			await get_tree().process_frame
			ui.obnov()
			_rada()
			el.vyhodnot()
			print("TEST FZ <<< ", f, " načítané kap=", kap_i, " mont=", namontovane.size(), " káble=", kable.size())
	if argy.has("mp_sam"):
		# materiál si dvojica rozdelí a potom sa rozíde; kto ostane, musí kapitolu dokončiť aj sám
		# --mp_sam=h (odíde hostiteľ) | g (odíde hosť) | s (obom naveky vypadne internet)
		while miestnost == null or _spustam or not v_kapitole or siet.druhy < 2:
			await get_tree().process_frame
		await get_tree().create_timer(3.0).timeout
		var kto_s := "hostiteľ" if siet.som_hostitel else "hosť"
		var parny := 0 if siet.som_hostitel else 1
		for id in miestnost.kontajnery:
			if not miestnost.kontajnery[id]["otvoreny"]:
				await _otvor(miestnost.kontajnery[id])
		await get_tree().create_timer(2.0).timeout
		for c in klik.duplicate():
			if c["druh"] == "predmet" and is_instance_valid(c["uzol"]) and int(c["uzol"].get_meta("info")["idx"]) % 2 == parny:
				await _zober(c)
				await get_tree().create_timer(0.3).timeout
		await get_tree().create_timer(4.0).timeout
		print("TEST MPO ", kto_s, " mám ", inv.keys())
		match str(argy["mp_sam"]):
			"s":
				DirAccess.make_dir_recursive_absolute(STAVY)
				ULOZ.zapis_text("VLASTNA", _subor_stavu(kap_i, false))
				siet.SERVER = "127.0.0.1:9"
				siet.ws.close()
				for i in 6:
					await get_tree().create_timer(1.0).timeout
					uloz()
				print("TEST MPO ", kto_s, " vlastná kapitola počas výpadku ", "ostala" if FileAccess.get_file_as_string(_subor_stavu(kap_i, false)) == "VLASTNA" else "PREPÍSANÁ")
			"h", "g":
				if (str(argy["mp_sam"]) == "h") == siet.som_hostitel:
					siet.odpoj()
					ui.ukaz_menu(kapitoly)
					print("TEST MPO ", kto_s, " odišiel")
					return
		await get_tree().create_timer(215.0 if str(argy["mp_sam"]) == "s" else 38.0).timeout      # (kým to hra s pripájaním vzdá)
		samo._skuska = true
		await _dokonci_po_chaose()
		print("TEST MPO ", kto_s, " hotovo=", hotovo)
		return
	if argy.has("mp_flex"):
		# obaja naraz ťahajú kábel k inej zásuvke od rozvádzača: jeden z nich zmení, ktoré káble v dome majú byť. Kapitola sa aj tak
		# musí dať dokončiť. --mp_flex=a: hostiteľ panel–s2, hosť panel–s1; =b naopak; =c hostiteľ panel–s2, hosť s1–s2
		while miestnost == null or _spustam or not v_kapitole or siet.druhy < 2:
			await get_tree().process_frame
		await get_tree().create_timer(3.0).timeout
		var kto_f := "hostiteľ" if siet.som_hostitel else "hosť"
		if siet.som_hostitel:
			for id in miestnost.kontajnery:
				await _otvor(miestnost.kontajnery[id])
			for c in klik.duplicate():
				if c["druh"] == "predmet":
					await _zober(c)
			for c in klik.duplicate():
				if c["druh"] == "miesto":
					sel = c["m"]["acc"]
					await _montuj(c["m"])
			prepni_istic("main")
			el.zmeraj(_bod("IN1"), _bod("N"))
			el.zmeraj(_bod("o:main:0"), _bod("N"))
			el.zmeraj(_bod("o:main:0"), _bod("PE"))
		while namontovane.size() < k["mounts"].size() or not okP or hlavny:
			await get_tree().process_frame
		await get_tree().create_timer(3.0).timeout
		var kam_f: Array = {"a": [["panel", "s2"], ["panel", "s1"]], "b": [["panel", "s1"], ["panel", "s2"]], "c": [["panel", "s2"], ["s1", "s2"]]}[str(argy["mp_flex"])][0 if siet.som_hostitel else 1]
		inv["c25"] = 1
		metre["c25"] = 30.0
		while int(Time.get_unix_time_from_system()) % 10 != 0:
			await get_tree().process_frame
		sel = "c25"
		_svorka(kam_f[0])
		_svorka(kam_f[1])
		await get_tree().create_timer(14.0).timeout
		print("TEST MPF ", kto_f, " káble=", kable.keys(), " majú byť=", k["wires"].map(func(w): return w[0] + "|" + w[1]), " metrov=%.1f" % metre["c25"])
		if siet.som_hostitel:
			samo._skuska = true
			await _dokonci_po_chaose()
		else:
			await get_tree().create_timer(45.0).timeout
		print("TEST MPF ", kto_f, " hotovo=", hotovo, " platný=", platny_stav(JSON.parse_string(JSON.stringify(stav_slovnik()))))
		return
	if argy.has("mp_naraz"):
		# obaja v tej istej chvíli namontujú prístroj na to isté miesto a natiahnu ten istý kábel: druhý kus sa nesmie stratiť
		# --mp_naraz=ms: o koľko neskôr začne hosť; =v: hosťovi pritom vypadne spojenie
		while miestnost == null or _spustam or not v_kapitole or siet.druhy < 2:
			await get_tree().process_frame
		await get_tree().create_timer(3.0).timeout
		var kto_n := "hostiteľ" if siet.som_hostitel else "hosť"
		var miesto = k["mounts"][0]
		var acc_n: String = miesto["acc"]
		inv[acc_n] = 1
		uloz()
		var o_kolko := maxi(0, int(argy["mp_naraz"]) * (-1 if siet.som_hostitel else 1))      # záporné: neskôr začne hostiteľ
		while int(Time.get_unix_time_from_system()) % 20 != 0:
			await get_tree().process_frame
		await get_tree().create_timer(0.5 + o_kolko / 1000.0).timeout
		if str(argy["mp_naraz"]) == "v" and not siet.som_hostitel:
			siet.ws.close()      # hosťovi práve vtedy vypadne internet
		sel = acc_n
		await _montuj(miesto)
		await get_tree().create_timer(3.0).timeout
		print("TEST MPN ", kto_n, " čas=", int(Time.get_unix_time_from_system()) % 1000, " namontované=", namontovane.has(miesto["id"]), " u mňa=", inv.get(acc_n, 0))
		var w_n = null
		for x in k["wires"]:
			if x[0] == "panel" and x[1] == miesto["id"] or x[1] == "panel" and x[0] == miesto["id"]:
				w_n = x
		if w_n != null:
			inv[w_n[2]] = 1
			metre[w_n[2]] = 30.0
			while int(Time.get_unix_time_from_system()) % 20 != 0:
				await get_tree().process_frame
			await get_tree().create_timer(0.5 + o_kolko / 1000.0).timeout
			if str(argy["mp_naraz"]) == "v" and not siet.som_hostitel:
				siet.ws.close()
			sel = w_n[2]
			_svorka(w_n[0])
			_svorka(w_n[1])
			await get_tree().create_timer(3.0).timeout
			print("TEST MPN ", kto_n, " kábel=", kable.has(w_n[0] + "|" + w_n[1]), " metrov=", snappedf(metre[w_n[2]], 0.1))
	if argy.has("mp_rejoin"):
		# kamarát odíde na viac ako 30 s (siet.CAKANIE) a vráti sa: hostiteľ nesmie prísť o rozohranú kapitolu
		var druh := str(argy["mp_rejoin"])
		if siet.som_hostitel:
			await get_tree().create_timer(1.0).timeout
			print("TEST MPR hostiteľ na začiatku kap=", kap_i, " káble=", kable.size(), " drôty=", k["wires"].map(func(w): return w[0] + "|" + w[1]))
			for t in 300:
				if siet.druhy < 2:
					break
				await get_tree().create_timer(0.1).timeout
			await get_tree().create_timer(31.5).timeout
			if druh == "2":
				await spusti_spolocne(kap_i + 1, false)
				for c in klik.duplicate():
					if c["druh"] == "predmet":
						await _zober(c)
						break
			else:
				ui.ukaz_pauzu()
			print("TEST MPR hostiteľ po odchode druhy=%d pripojený=%s stav_ws=%d" % [siet.druhy, siet.pripojene, siet._stav_ws])
			var kap0 := kap_i
			var kab0 := kable.size()
			var inv0 := inv.duplicate()
			var mont0 := namontovane.size()
			for t in 400:
				if siet.druhy >= 2:
					break
				await get_tree().create_timer(0.1).timeout
			print("TEST MPR hostiteľ čakal druhy=%d pripojený=%s stav_ws=%d" % [siet.druhy, siet.pripojene, siet._stav_ws])
			await get_tree().create_timer(5.0).timeout
			print("TEST MPR hostiteľ po návrate kamaráta: kap=%d (pred %d) káble=%d (pred %d) namontované=%d (pred %d) inv rovnaký=%s pauza=%s" % [kap_i, kap0, kable.size(), kab0, namontovane.size(), mont0, inv == inv0, ui.menu.visible])
		else:
			await get_tree().create_timer(3.0).timeout
			print("TEST MPR hosť pred odchodom kap=", kap_i, " káble=", kable.size())
			siet.odpoj()
			await get_tree().create_timer(42.0).timeout
			siet.pripoj("TEST1")
			await get_tree().create_timer(9.0).timeout
			print("TEST MPR hosť po návrate kap=", kap_i, " káble=", kable.size(), " druhy=", siet.druhy)
	if argy.has("cudzi_test"):
		# po dohranej kapitole sa v ďalšej otvorí zapájanie: stav sa musí dať uložiť aj načítať, aj ten zo staršej verzie
		ui.obr.otvor_zapojenie(el.zariadenia()[1])
		await get_tree().process_frame
		ui.obr.zavri()
		var dalsia: int = kap_i + 1
		await spusti(dalsia, false)
		for w in k.get("wires", []):
			sel = w[2]
			_svorka(w[0])
			_svorka(w[1])
		sel = null
		ui.obr.otvor_zapojenie("panel")
		for x in 5:
			await get_tree().process_frame
		ui.obr.zavri()
		var ul = JSON.parse_string(JSON.stringify(stav_slovnik()))
		var ok1 := platny_stav(ul)
		ul["kryt"]["cudzi"] = {"st": "on", "s": [2, 2]}
		ul["tp"]["cudzi"] = {}
		var ok2 := platny_stav(ul)
		ocisti_stav(ul)
		print("TEST CUDZI kapitola=", kap_i + 1, " uložený stav platný=", ok1, " starý chybný=", ok2, " po očistení=", platny_stav(ul))
	if argy.has("mp_spolu"):
		await _mp_spolu_test()
	if argy.has("mp_chaos"):
		await _mp_chaos_test(int(argy["mp_chaos"]))
	if argy.has("mp_pribeh"):
		await _mp_pribeh_test()
	if argy.has("mp_poruchy"):
		await _mp_poruchy_test(int(argy["mp_poruchy"]))
	if argy.has("mp_dalsia"):
		if siet.som_hostitel:
			await get_tree().create_timer(2.0).timeout
			await spusti_spolocne(kap_i + 1)
			await get_tree().create_timer(2.0).timeout
			# zmena stavu v novej kapitole
			for c in klik.duplicate():
				if c["druh"] == "predmet":
					await _zober(c)
					break
			print("TEST MPD host kap=", kap_i, " inv=", inv)
			await get_tree().create_timer(8.0).timeout
		else:
			var r = await spusti_spolocne(kap_i + 1)
			print("TEST MPD hosť sám spustiť=", r, " kap=", kap_i)
			await get_tree().create_timer(12.0).timeout
			print("TEST MPD hosť kap=", kap_i, " inv=", inv, " kont=", miestnost.kontajnery.keys())
	if argy.has("zamer_test"):
		# každá klikateľná vec: postav sa 1,1 m pred ňu, pozri sa na ňu a over, že ju krížik zameria
		var zle: Array = []
		var spolu := 0
		for c in klik.duplicate():
			if not is_instance_valid(c["uzol"]) or not c["uzol"].is_visible_in_tree():
				continue
			var u: Node3D = c["uzol"]
			if c["druh"] == "kont" and miestnost.kontajnery[c["id"]]["otvoreny"]:
				continue
			spolu += 1
			var stred: Vector3 = obrys(u).get_center()
			var k2 := Vector2(-stred.x, 1.0 - stred.z)
			if k2.length() < 0.01:
				k2 = Vector2(0, 1)
			k2 = k2.normalized()
			var pos := Vector3(stred.x + k2.x * 1.1, 0, stred.z + k2.y * 1.1)
			hrac.umiestni(pos, atan2(k2.x, k2.y))
			var oko: Vector3 = hrac.kamera.global_position
			hrac.pitch = atan2(stred.y - oko.y, Vector2(stred.x - oko.x, stred.z - oko.z).length())
			hrac._otoc()
			for i in 2:
				await get_tree().process_frame
			var prvy = ciel
			if ciel != c:
				# skús, či sa to dá zamerať aspoň z iného miesta (ako by to skúsil hráč)
				for uh in [-0.6, 0.6, -1.1, 1.1, 0.0]:
					for vz in [0.8, 1.5]:
						if ciel == c:
							break
						var k3 := k2.rotated(uh)
						var p3 := Vector3(stred.x + k3.x * vz, 0, stred.z + k3.y * vz)
						hrac.umiestni(p3, atan2(k3.x, k3.y))
						var oko3: Vector3 = hrac.kamera.global_position
						hrac.pitch = atan2(stred.y - oko3.y, Vector2(stred.x - oko3.x, stred.z - oko3.z).length())
						hrac._otoc()
						for i in 2:
							await get_tree().process_frame
			if ciel != c:
				zle.append([c["druh"], c.get("id", c.get("t", "")), "->", (prvy["druh"] + ":" + str(prvy.get("id", prvy.get("t", "")))) if prvy else "nic", "dxz=%.2f" % _dxz(c), "ani z iného miesta"])
			elif prvy != c:
				print("TEST ZAMER (len z iného miesta) ", c["druh"], " ", c.get("id", c.get("t", "")))
		print("TEST ZAMER spolu=", spolu, " zle=", zle.size())
		for z in zle:
			print("TEST ZAMER ", z)
	if argy.has("ui_meranie"):
		# skúška beznapäťového stavu ako hráč: ťahanie hrotov skúšačky na svorky
		var PK = preload("res://skripty/panel_kresba.gd")
		if argy.has("vyries"):
			# po vyriešení: hlavný zapnutý, ističe obvodov vypnuté, merania zabudnuté
			if not hlavny:
				prepni_istic("main")
			for m in mods:
				if m["t"] != "main":
					m["on"] = false
			mz = {}
			okP = false
			tv = false
		elif hlavny:
			prepni_istic("main")
		ui.obr.otvor_meranie()
		await get_tree().process_frame
		var kr = null
		for n in ui.obr.find_children("*", "Control", true, false):
			if n.get_script() == PK:
				kr = n
		var tahaj := func(pr: String, ciel: Vector2):
			var bp: Vector2 = kr._bod_sondy(pr) + Vector2(0, 26)
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.pressed = true
			mb.position = bp * kr.S
			kr._gui_input(mb)
			var mm := InputEventMouseMotion.new()
			mm.position = (ciel + Vector2(0, 26)) * kr.S
			kr._gui_input(mm)
			var mb2 := mb.duplicate()
			mb2.pressed = false
			mb2.position = mm.position
			kr._gui_input(mb2)
			await get_tree().process_frame
		var B: Dictionary = kr._body()
		var mer := func(a: String, b: String):
			await tahaj.call("A", B[a])
			await tahaj.call("B", B[b])
			print("TEST UM ", a, "–", b, " = ", kr.volt)
		await mer.call("IN1", "N")
		if not hlavny:
			await mer.call("o:main:0", "N")
			await mer.call("o:main:0", "PE")
		for c in el.obvody():
			var m = el.modul_obvodu(c)
			if m == null or not el.pripojeny(c) or el.overeny(c):
				continue
			for ph in EL.MT[m["t"]]["ph"]:
				await mer.call("o:%s:%d" % [m["id"], ph], "PE")
			await mer.call("o:%s:0" % m["id"], "N")
		print("TEST UM tv=", tv, " okP=", okP, " ulohy=", kr.ulohy().map(func(u): return u[0]))
		print("TEST UM neoverene=", el.obvody().filter(func(c): return el.pripojeny(c) and not el.overeny(c)).map(func(c): return c["n"]))
	if argy.has("ui_panel"):
		# rozvádzač ako hráč: vypnúť, odskrutkovať, istič z tácky na DIN, vstup na fázu, žily, žľab, kryt
		var ZK = preload("res://skripty/zapojenie_kresba.gd")
		if hlavny:
			prepni_istic("main")
		el.zmeraj(_bod("IN1"), _bod("N"))
		el.zmeraj(_bod("o:main:0"), _bod("N"))
		el.zmeraj(_bod("o:main:0"), _bod("PE"))
		for w in k.get("wires", []):
			sel = w[2]
			_svorka(w[0])
			_svorka(w[1])
		sel = null
		ui.obr.otvor_zapojenie("panel")
		await get_tree().process_frame
		var kr = null
		for n in ui.obr.find_children("*", "Control", true, false):
			if n.get_script() == ZK:
				kr = n
		var mys := func(q: Vector2, ciel = null):
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.pressed = true
			mb.position = (q - kr.zo) * kr.S * kr.zk
			kr._gui_input(mb)
			if ciel != null:
				var mm := InputEventMouseMotion.new()
				mm.position = (ciel - kr.zo) * kr.S * kr.zk
				kr._gui_input(mm)
			var mb2 := mb.duplicate()
			mb2.pressed = false
			if ciel != null:
				mb2.position = (ciel - kr.zo) * kr.S * kr.zk
			kr._gui_input(mb2)
			for i in 2:
				await get_tree().process_frame
			while kr.anim != null:
				await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var sv: String = kr._svg()
		var t1 := Time.get_ticks_usec()
		var im := Image.new()
		im.load_svg_from_string(sv, kr.S * kr.zk)
		var t2 := Time.get_ticks_usec()
		print("TEST UP cas svg=%d ms raster=%d ms S=%.2f zk=%.2f velkost=%s" % [(t1 - t0) / 1000, (t2 - t1) / 1000, kr.S, kr.zk, im.get_size()])
		for i in kr._skrutky().size():
			await mys.call(kr._skrutky()[i])
		print("TEST UP kryt=", el.kryt("panel")["st"])
		for pr in k.get("panelMounts", []):
			var t: String = EL.I2M[pr]
			var rect = null
			for tr in kr._tray_rects():
				if tr[0] == pr:
					rect = tr[1]
			if rect == null:
				print("TEST UP chyba: v tácke nie je ", pr)
				continue
			var slot: int = el.volne_sloty(t)[0]
			var w: int = EL.MT[t]["w"]
			await mys.call(rect.get_center(), Vector2(ZK.RX + (slot + w / 2.0) * ZK.SW, ZK.MY + 40))
			var m = null
			for x in mods:
				if x.get("inv", false) and x["t"] == t and x["slot"] == slot:
					m = x
			if m == null:
				print("TEST UP chyba: ", pr, " sa neosadil")
				continue
			for ph in EL.MT[t]["ph"]:
				await mys.call(Vector2(kr._pk._mx(m, ph), ZK.MY + 8), Vector2(ZK.RX + 4 * ZK.SW + 12, ZK.BUSY[ph + 1]))
			if t in ["rcbo", "rcbo3"]:
				await mys.call(Vector2(kr._pk._nx(m), ZK.MY + 8))
			print("TEST UP osadeny ", pr, " slot=", m["slot"], " in=", m["in"], " nin=", m.get("nin"))
		kr.odizoluj()
		for c in el.zily("panel"):
			var r: String = c["rola"]
			var ci = el.obvod_zariadenia(k["wires"].filter(func(w): return w[0] + "|" + w[1] == c["k"].split("#")[0])[0][1])
			var m = null
			for x in mods:
				if ci.has("pre") and x.get("pre") == ci["id"]:
					m = x
			if m == null:
				for x in mods:
					if x.get("inv", false) and x["t"] == ci.get("need", ""):
						m = x
			var zr := EL.zaklad(r)
			var pol := 0
			if zr in ["L1", "L2", "L3"]:
				pol = int(zr.substr(1)) - 1
			var ciel: Vector2
			if EL.je_faza(r):
				ciel = kr._term_pt("o:%s:%d" % [m["id"], pol])
			elif zr == "N" and m["t"] in ["rcbo", "rcbo3"]:
				ciel = kr._term_pt("n:" + m["id"])
			else:
				var b: Array = kr._bar(zr)
				var u: Dictionary = kr._bar_used(zr)
				var hi := 5
				while u.has(hi) and hi > 0:
					hi -= 1
				ciel = Vector2(b[0] + 14 + hi * 16, b[2])
			await mys.call(kr._konce()[c["k"]] + Vector2(0, 4), ciel)
			# žilu ulož do žľabu
			kr.sel_w = c["k"]
			await mys.call(Vector2(30 if kr._rt().size() % 2 == 0 else 330, 400))
		print("TEST UP bh=", bh, " N=", kr._bar_used("N"), " PE=", kr._bar_used("PE"), " konce=", el.zily("panel").filter(func(c): return el.tp("panel").get(c["k"]) in ["N", "PE"]).map(func(c): return [c["k"], kr._konce().get(c["k"])]))
		print("TEST UP zapojene=", el.vsetko_zapojene("panel"), " chyby=", el.chyby("panel"), " zlab=", kr._rt().size(), "/", el.zily("panel").size())
		kr.nasad_kryt()
		while kr.anim != null:
			await get_tree().process_frame
		for i in kr._skrutky().size():
			await mys.call(kr._skrutky()[i])
		print("TEST UP kryt=", el.kryt("panel")["st"], " hotove=", el.hotove("panel"))
		if not argy.has("snimka"):
			ui.obr.zavri()
	if argy.has("rada_zily"):
		await _rada_zily_test()
	if argy.has("ui_zapoj"):
		# zapojenie prístroja ako hráč: myšou skrutky, žily na svorky, kryt
		for w in k.get("wires", []):
			sel = w[2]
			_svorka(w[0])
			_svorka(w[1])
		sel = null
		var zoz: Array = Array(str(argy["ui_zapoj"]).split(","))
		if argy["ui_zapoj"] == "vsetko":
			zoz = el.zariadenia().filter(func(x): return x != "panel")
		for d in zoz:
			ui.obr.otvor_zapojenie(d)
			await get_tree().process_frame
			var kr = null
			for n in ui.obr.find_children("*", "Control", true, false):
				if n.get_script() == preload("res://skripty/zapojenie_kresba.gd"):
					kr = n
			var klik := func(q: Vector2, ciel = null):
				var mb := InputEventMouseButton.new()
				mb.button_index = MOUSE_BUTTON_LEFT
				mb.pressed = true
				mb.position = (q - kr.zo) * kr.S * kr.zk
				kr._gui_input(mb)
				if ciel != null:
					var mm := InputEventMouseMotion.new()
					mm.position = (ciel - kr.zo) * kr.S * kr.zk
					kr._gui_input(mm)
				var mb2 := mb.duplicate()
				mb2.pressed = false
				if ciel != null:
					mb2.position = (ciel - kr.zo) * kr.S * kr.zk
				kr._gui_input(mb2)
				for i in 2:
					await get_tree().process_frame
				while kr.anim != null:
					await get_tree().process_frame
			for i in kr._skrutky().size():
				await klik.call(kr._skrutky()[i])
			print("TEST UI ", d, " kryt po odskrutkovaní=", el.kryt(d)["st"])
			kr.odizoluj()
			if kr.a == "box":
				# skupiny žíl podľa úlohy → jedna WAGO na skupinu
				var skup := {}
				for c in kr._cs():
					if c["rola"] == "X":
						continue
					skup[c["rola"]] = skup.get(c["rola"], []) + [c["k"]]
				for r in skup:
					var i_wg: int = E_WG_INDEX(skup[r].size())
					await klik.call(Vector2(24.0 + i_wg * 62 + 28, 60))
				var lay_b: Array = el.box_layout(d)
				var ri := 0
				for r in skup:
					var wid: String = lay_b[ri]["w"]["id"]
					var hole := 0
					for kk in skup[r]:
						var ciel_t: Vector2
						for t in el.svorky(d):
							if t["id"] == "w:%s:%d" % [wid, hole]:
								ciel_t = Vector2(t["x"], t["y"])
						await klik.call(kr._konce()[kk] + Vector2(0, 4), ciel_t)
						hole += 1
					ri += 1
				for c in kr._cs():
					if c["rola"] == "X":
						await klik.call(kr._konce()[c["k"]] + Vector2(0, 4), Vector2(310, 58))
				print("TEST UI box wago=", el.box_wago(d).size(), " zapojene=", el.vsetko_zapojene(d), " chyby=", el.chyby(d))
				kr.nasad_kryt()
				while kr.anim != null:
					await get_tree().process_frame
				for i in kr._skrutky().size():
					await klik.call(kr._skrutky()[i])
				print("TEST UI ", d, " kryt=", el.kryt(d)["st"], " hotove=", el.hotove(d))
				ui.obr.zavri()
				continue
			var lay: Dictionary = kr._lay()
			for c in kr._cs():
				var tid = null
				for t in el.svorky(d):
					if c["rola"] in t.get("acc", []) or EL.zaklad(c["rola"]) in t.get("acc", []):
						tid = t["id"]
						break
				var konce: Dictionary = kr._konce()
				var cpos: Vector2 = lay["pos"][tid]["x"] * Vector2(1, 0) + Vector2(0, lay["pos"][tid]["y"])
				await klik.call(konce[c["k"]] + Vector2(0, 4), cpos)
			print("TEST UI ", d, " zapojene=", el.vsetko_zapojene(d), " chyby=", el.chyby(d), " tp=", el.tp(d))
			kr.nasad_kryt()
			while kr.anim != null:
				await get_tree().process_frame
			for i in kr._skrutky().size():
				await klik.call(kr._skrutky()[i])
			print("TEST UI ", d, " kryt=", el.kryt(d)["st"], " hotove=", el.hotove(d))
			ui.obr.zavri()
	if argy.has("vyhod_test"):
		# hráč tesne pred nábytkom, pozerá naň, vyhodí vec – musí sa dať znova zamerať a zdvihnúť
		await _mapa_pohybu(hrac.global_position)
		var kraj: Array = []
		for b in _dosiahnut:
			for d in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
				if _volne.has(b + d) and not _volne[b + d]:
					kraj.append([b, d])
					break
		kraj.shuffle()
		if not inv.has("c15"):
			dostan("c15")   # test potrebuje vec, ktorú sa dá vyhodiť
		var ok := 0
		var zle2: Array = []
		var n := mini(kraj.size(), 14)
		for i in n:
			var b: Vector2i = kraj[i][0]
			var d: Vector2i = kraj[i][1]
			hrac.umiestni(Vector3(b.x * BUNKA, 0, b.y * BUNKA), atan2(-float(d.x), -float(d.y)))
			await get_tree().physics_frame
			sel = "c15" if inv.has("c15") else inv.keys().filter(func(x): return x != "tester")[0]
			var t: String = sel
			var pred := klik.size()
			vyhod()
			await get_tree().process_frame
			var c = klik[-1] if klik.size() > pred else null
			if c == null:
				zle2.append(JZ.t("nič neleží"))
				continue
			var pz: Vector3 = c["uzol"].global_position
			if await _podid(c, obrys(c["uzol"]).get_center()):
				pouzi()
				await get_tree().create_timer(0.45).timeout
				if inv.has(t):
					ok += 1
				else:
					zle2.append(JZ.t("nezdvihlo sa"))
			else:
				zle2.append("nedá sa zamerať pri %s" % pz)
				await _zober(c)
		print("TEST VYH spolu=", n, " ok=", ok, " zle=", zle2)
	if argy.has("cas_nacitania"):
		for i in kapitoly.size():
			var t0 := Time.get_ticks_msec()
			await spusti(i, false)
			print("TEST NAC kap=%d %.2f s" % [i + 1, (Time.get_ticks_msec() - t0) / 1000.0])
	if argy.has("velkost_test"):
		await _velkost_test()
	if argy.has("jazyk_zmena"):
		# hráč zmení jazyk uprostred kapitoly: na obrazovke musí byť to isté, ako keby hru v tom jazyku práve načítal
		ui.hud.visible = true
		if str(argy["jazyk_zmena"]) == "dedina":
			await spusti_dedinu(-1)
			await get_tree().create_timer(5.0).timeout
		var napisy := func() -> Array:
			var o: Array = []
			for n in get_tree().root.find_children("*", "Control", true, false) + get_tree().root.find_children("*", "Label3D", true, false):
				if n.is_visible_in_tree() and (n is Label or n is Button or n is RichTextLabel or n is Label3D) and n.modulate.a > 0.05:
					var tx: String = n.get_parsed_text() if n is RichTextLabel else n.text
					if tx != "" and not o.has(tx):
						o.append(tx)
			return o
		if inv.has("tester"):
			sel = "tester"
			ui.obnov()
		for kod in ["de", "hu", "en", "cs", "pl", "sk"]:
			ui.ukaz_pauzu()
			ui.ukaz_nastavenia(true)
			zmen_jazyk(kod)
			ui.pokracuj()
			await get_tree().create_timer(9.0).timeout
			var a1: Array = napisy.call()
			if v_dedine:
				await spusti_dedinu(-1)
			else:
				await spusti(kap_i, false, JSON.parse_string(JSON.stringify(stav_slovnik())))
			await get_tree().create_timer(9.0).timeout
			var b1: Array = napisy.call()
			for tx in a1:
				if not b1.has(tx):
					print("TEST JZM %s ostalo: %s" % [kod, tx.replace("\n", " ⏎ ").left(200)])
			for tx in b1:
				if not a1.has(tx):
					print("TEST JZM %s má byť: %s" % [kod, tx.replace("\n", " ⏎ ").left(200)])
		print("TEST JZM HOTOVO")
	if argy.has("kriz_test"):
		# hotová kapitola so schodiskovými vypínačmi: vymenené prepínacie vodiče nie sú chyba, skutočné zámeny áno
		var zle_k := 0
		var bx: String = k["mounts"].filter(func(m): return m["acc"] == "box")[0]["id"]
		var T1a := ""
		var T2a := ""
		var T1b := ""
		var T2b := ""
		for c in el.zily(bx):
			if c["rola"] == "T1" and T1a == "":
				T1a = c["k"]
			elif c["rola"] == "T1":
				T1b = c["k"]
			elif c["rola"] == "T2" and T2a == "":
				T2a = c["k"]
			elif c["rola"] == "T2":
				T2b = c["k"]
		var L0: String = el.zily(bx).filter(func(c): return EL.zaklad(c["rola"]) == "L")[0]["k"]
		var vymen := func(d: String, a: String, b: String, ma_byt: bool, co: String) -> bool:
			var p: Dictionary = el.tp(d)
			var x = p[a]
			p[a] = p[b]
			p[b] = x
			var er: Array = el.chyby(d)
			p[b] = p[a]
			p[a] = x
			if er.is_empty() != ma_byt:
				print("TEST KRIZ zle: ", co, " ", er)
				return false
			return true
		for sw in k["mounts"].filter(func(m): return m["acc"] == "sw6"):
			var zl: Array = el.zily(sw["id"]).filter(func(c): return EL.zaklad(c["rola"]) in ["T1", "T2"]).map(func(c): return c["k"])
			var ck: String = el.zily(sw["id"]).filter(func(c): return not EL.zaklad(c["rola"]) in ["T1", "T2"])[0]["k"]
			zle_k += 0 if vymen.call(sw["id"], zl[0], zl[1], true, "1 a 2 na " + sw["id"]) else 1
			zle_k += 0 if vymen.call(sw["id"], zl[0], ck, false, "1 a L na " + sw["id"]) else 1
		zle_k += 0 if vymen.call(bx, T1b, T2b, true, "do kríža v krabici") else 1
		zle_k += 0 if vymen.call(bx, T1b, T2a, false, "oba vodiče jedného kábla spolu") else 1
		zle_k += 0 if vymen.call(bx, T1a, L0, false, "prepínací s fázou") else 1
		print("TEST KRIZ HOTOVO kapitola=%d zle=%d" % [kap_i + 1, zle_k])
	if argy.has("skrutka_test"):
		await _skrutka_test()
	if argy.has("kabel_test"):
		_kabel_test()
	if argy.has("poradie_test"):
		await _poradie_test(int(argy["poradie_test"]))
	if argy.has("strom_test"):
		await _strom_test()
	if argy.has("spanok_test"):
		# počítač sa počas hry uspí a zobudí: jedna snímka „trvá“ hodiny. Stane sa to v náhodných chvíľach počas celej kapitoly.
		var spi := [true, 0]
		var ra := RandomNumberGenerator.new()
		ra.seed = int(argy.get("seed", "1"))
		get_tree().process_frame.connect(func():
			if not spi[0]:
				return
			if Engine.time_scale > 100.0:
				Engine.time_scale = 8.0
			elif ra.randf() < 0.02 and miestnost and not _spustam:
				spi[1] += 1
				Engine.time_scale = 200000.0)
		await _dokonci_po_chaose()
		for i in 200:
			await get_tree().process_frame
		spi[0] = false
		Engine.time_scale = 1.0
		await get_tree().process_frame
		var ph: Vector3 = hrac.global_position
		print("TEST SPA HOTOVO kapitola=%d hotovo=%s uspatí=%d hlava=%s poloha=%s čas opravy=%s" % [kap_i + 1, hotovo, spi[1], hrac.kamera.rotation, ph, porucha.get("cas")])
	if argy.has("krok_ulozenie"):
		await _krok_ulozenie_test(int(argy["krok_ulozenie"]))
		get_tree().quit()
		return
	if argy.has("chaos"):
		await _chaos(int(argy["chaos"]), int(argy.get("seed", "1")))
		if argy.has("po_chaose"):
			await _dokonci_po_chaose()
	if argy.has("unik_test"):
		# spodný rad: 500 prekreslení s vybranou vecou nesmie nechať osirotené objekty
		var o0 := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
		sel = inv.keys()[0] if not inv.is_empty() else null
		for i in 500:
			ui.obnov()
		await get_tree().process_frame
		await get_tree().process_frame
		print("TEST UNIK spodný rad: osirotené pred=%d po=%d (sel=%s)" % [o0, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), sel])
		# pamäť a objekty po opakovanom spúšťaní kapitol (únik pamäte)
		for kolo in 2:
			for i in kapitoly.size():
				await spusti(i, false)
				for f in 30:
					await get_tree().process_frame
				if i == kapitoly.size() - 1:
					var spolu := 0
					var n := 0
					var najv := {}
					for kl in Miestnost.Z._tex:
						var t = Miestnost.Z._tex[kl]
						if t is ImageTexture:
							n += 1
							var b: int = t.get_image().get_data_size() if t.get_image() else 0
							spolu += b
							najv[kl] = b
					var zor: Array = najv.keys()
					zor.sort_custom(func(a, b): return najv[a] > najv[b])
					print("TEST UNIK textúr=%d spolu≈%.0f MB (nekomprimované s mipmapami), najväčšie=%s" % [n, spolu / 1048576.0, zor.slice(0, 5).map(func(x): return [x, Miestnost.Z._tex[x].get_size()])])
				print("TEST UNIK kolo=%d kap=%d uzly=%d objekty=%d pamäť=%.1f MB orphan=%d" % [kolo, i + 1, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	if argy.has("cely"):
		# koniec celého prechodu: zapnúť hlavný vypínač a ističe, potom vypínač ako hráč
		if _dosiahnut.is_empty():
			await _mapa_pohybu(hrac.global_position)
		print("TEST CELY zariadenia hotové=", el.zariadenia().filter(func(d): return el.hotove(d)).size(), "/", el.zariadenia().size(), " kryt rozvádzača=", el.kryt("panel")["st"])
		if not hlavny:
			prepni_istic("main")
		for m in mods:
			if m["t"] != "main" and not m["on"]:
				prepni_istic(m["id"])
		await get_tree().create_timer(1.0).timeout
		print("TEST CELY hlavný=", hlavny, " ističe=", mods.map(func(m): return m["on"]), " svieti=", svieti)
		for d in el.zariadenia():
			if el.je_vypinac(d):
				var cs = null
				for c in klik:
					if c["druh"] == "svorka" and c["id"] == d:
						cs = c
				if cs != null and await _podid(cs, svorky[d]["p"]):
					sel = null
					pouzi()
					print("TEST CELY stlačený vypínač ", d)
				else:
					print("TEST CELY vypínač sa nedá zamerať: ", d)
				await get_tree().create_timer(1.3).timeout
				if hotovo:
					break
		await get_tree().create_timer(1.3).timeout
		print("TEST CELY svetlá=", svetla.keys().map(func(x): return [x, snapped(svetla[x].light_energy, 0.1)]), " hotovo=", hotovo)
	if argy.has("mp_fuzz"):
		# správy od kamaráta (iná či poškodená verzia hry): žiadna nesmie zhodiť hru
		var r := RandomNumberGenerator.new()
		r.seed = int(argy.get("seed", "1"))
		var zaklad: Dictionary = JSON.parse_string(JSON.stringify(stav_slovnik()))
		var ZLE := [null, true, false, -1, 0, 3, 99999999, 2.5, -1e30, NAN, INF, "", "x", "panel", "c15", "tester", "main", [], {}, [1, "a"], {"a": 1}, "ľščť".repeat(40)]
		var nahodna := func(): return ZLE[r.randi() % ZLE.size()]
		var pokaz := func(o) -> Variant:
			var c = JSON.parse_string(JSON.stringify(o))
			for i in r.randi_range(1, 3):
				var kl: Array = c.keys()
				var k1 = kl[r.randi() % kl.size()]
				if c[k1] is Dictionary and not c[k1].is_empty() and r.randf() < 0.6:
					var k2 = c[k1].keys()[r.randi() % c[k1].size()]
					c[k1][k2] = nahodna.call()
				elif c[k1] is Array and not c[k1].is_empty() and r.randf() < 0.6:
					c[k1][r.randi() % c[k1].size()] = nahodna.call()
				else:
					c[k1] = nahodna.call()
			return c
		siet.som_hostitel = argy.has("hostitel")
		siet.druhy = 2
		siet.meno_druheho = "Test"
		var n := int(argy["mp_fuzz"])
		var druhy_spr := {"peers": 0, "hi": 0, "start": 0, "stav": 0, "zm": 0, "kon": 0, "cely": 0, "p": 0, "bye": 0, "u": 0, "por": 0, "pouzite": 0, "netreba": 0, "?": 0}
		const ZHF := preload("res://skripty/zhoda.gd")
		var kusky: Dictionary = ZHF.plocho(zaklad)
		var zmeny := func() -> Array:
			var o: Array = []
			for j in r.randi_range(0, 5):
				var kl: String = kusky.keys()[r.randi() % kusky.size()]
				if r.randf() < 0.25:
					var cc: PackedStringArray = kl.split(ZHF.O)
					cc[r.randi() % cc.size()] = str(nahodna.call())
					kl = ZHF.O.join(cc)
				o.append([kl, kusky.get(kl) if r.randf() < 0.4 else nahodna.call()])
			if r.randf() < 0.1:
				o.append(nahodna.call())
			return o
		for i in n:
			var t: String = ["p", "p", "p", "p", "stav", "stav", "stav", "hi", "hi", "peers", "start", "bye", "u", "u", "?", "zm", "zm", "zm", "zm", "zm", "kon", "cely", "por", "por", "pouzite", "netreba"][r.randi() % 26]
			var m := {"t": t}
			match t:
				"u":
					m["k"] = ["zober", "montuj", "vypinac", "otvor", "zasah", "lampa", "kabel", "nic"][r.randi() % 8]
				"p":
					m.merge({"x": r.randf_range(-3, 3), "z": r.randf_range(-3, 3), "y": r.randf() * 6.0, "pi": r.randf() - 0.5, "c": r.randi() % 2, "s": ["", "c15", "box", "tester"][r.randi() % 4], "k": [kap_i, kap_i, -1][r.randi() % 3]})
				"stav":
					m["s"] = zaklad if r.randf() < 0.2 else pokaz.call(zaklad)
				"zm":
					m = {"t": "stav", "s": zaklad, "zm": zmeny.call() if r.randf() < 0.95 else nahodna.call(), "c": i, "p": nahodna.call() if r.randf() < 0.2 else i}
				"kon":
					m.merge({"i": kap_i, "h": "abc", "c": siet._prijate, "p": siet._cislo})
				"cely":
					m.merge({"i": kap_i, "zm": zmeny.call()})
				"por":
					m.merge([{"rady": r.randi() % 4}, {"cas": r.randf() * 500.0}, {"vypadol": str(el.obvody()[r.randi() % el.obvody().size()]["id"])}, {"rady": nahodna.call(), "cas": nahodna.call(), "vypadol": nahodna.call()}][r.randi() % 4])
				"hi":
					m.merge({"v": "g1", "meno": "Kamarát", "zena": r.randf() < 0.5, "dat": otlacok_dat, "vzhlad": {"plet": r.randi() % 5, "ucs": r.randi() % 8, "prilba": r.randi() % 3}, "por": 1, "zac": [false, false, true, nahodna.call()][r.randi() % 4]})
				"peers":
					m["n"] = [2, 2, 1, 0][r.randi() % 4]
				"start":
					m.merge({"ch": kap_i, "stav": zaklad, "nechaj": {"c15": 1}})
					if r.randf() < 0.6:
						m.merge({"nechaj": {}, "nav": true, "b": siet._beh, "c": i, "p": i, "jeho": {"inv": {"c15": 1, "box": 1}, "metre": {"c15": 4.0}}, "pouzite": {"c15": 1, "box": 1}}, true)
				"pouzite":
					m.merge({"b": siet._beh, "v": {"c15": 1, "box": 2, "nic": 1}})
			if i % 37 == 5 and miestnost != null and v_kapitole:
				siet._veci_ostanu({"inv": {"tester": 1, "box": 1, "c15": 1}, "metre": {"c15": 5.0}, "kde": Vector3.ZERO})
			if t != "stav" and r.randf() < 0.7:
				m = pokaz.call(m)
				m["t"] = ("stav" if t == "zm" else t) if r.randf() < 0.9 else nahodna.call()
			druhy_spr[t if druhy_spr.has(t) else "?"] += 1
			siet.druhy = 2
			var cez = JSON.parse_string(JSON.stringify(m))   # správa ide internetom: nikdy nezdieľa objekty s hrou
			if cez is Dictionary:
				await siet._sprava(cez)
			if i % 20 == 0:
				await get_tree().process_frame
		await get_tree().create_timer(0.5).timeout
		print("TEST MPF hotovo správ=", n, " ", druhy_spr, " kap=", kap_i, " mont=", namontovane.size())
		get_tree().quit()
		return
	if argy.has("cup_test"):
		# čupnutie: Ctrl ako skutočný kláves, výška očí, rýchlosť, návrat a kolízia s uloženými klávesmi
		var stlac_ctrl := func(dole: bool):
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_CTRL
			ev.keycode = KEY_CTRL
			ev.ctrl_pressed = dole
			ev.pressed = dole
			Input.parse_input_event(ev)
		hrac.aktivny = true
		await get_tree().create_timer(0.3).timeout
		var stoj: float = hrac.kamera.position.y
		stlac_ctrl.call(true)
		await get_tree().create_timer(0.6).timeout
		var dole: float = hrac.kamera.position.y
		var p0: Vector3 = hrac.global_position
		Input.action_press("vpred")
		await get_tree().create_timer(1.0).timeout
		var cup_v: float = Vector2(hrac.velocity.x, hrac.velocity.z).length()
		Input.action_press("beh")
		await get_tree().create_timer(0.5).timeout
		var cup_beh: float = Vector2(hrac.velocity.x, hrac.velocity.z).length()
		Input.action_release("beh")
		Input.action_release("vpred")
		stlac_ctrl.call(false)
		await get_tree().create_timer(0.6).timeout
		var hore: float = hrac.kamera.position.y
		print("TEST CUP oci stoj=%.2f cup=%.2f po=%.2f rychlost=%.2f s_behom=%.2f posun=%.2f" % [stoj, dole, hore, cup_v, cup_beh, hrac.global_position.distance_to(p0)])
		# postava kamaráta v podrepe: chodidlá na zemi, hlava nižšie
		var PSTc := preload("res://skripty/postava.gd")
		for zena in [true, false]:
			var q: Node3D = PSTc.postav(PSTc.vzhlad({"zena": zena}))
			miestnost.add_child(q)
			q.global_position = Vector3(0, 0, 0)
			var miery := []
			for cv in [0.0, 1.0]:
				for j in 80:
					PSTc.animuj(q, 0.016, 0.0, false, 0.0, cv)
				var spodok := 99.0
				var vrch := -99.0
				var predok := 99.0
				for mi in q.find_children("*", "MeshInstance3D", true, false):
					var bb: AABB = mi.global_transform * mi.get_aabb()
					spodok = min(spodok, bb.position.y)
					vrch = max(vrch, bb.end.y)
					predok = min(predok, bb.position.z)
				miery.append("spodok=%.3f vrch=%.2f predok=%.2f" % [spodok, vrch, predok])
			print("TEST CUP postava ", "žena" if zena else "muž", " stojí: ", miery[0], " | čupí: ", miery[1])
			q.queue_free()
		# správa o polohe kamaráta: nová (s „c“) aj zo staršej verzie (bez „c“)
		siet._sprava({"t": "p", "x": 0.5, "z": 0.5, "y": 0.0, "pi": 0.3, "c": 1, "s": ""})
		await get_tree().create_timer(1.0).timeout
		var av: Node3D = siet.avatar
		var panva_c: float = av.find_child("Panva", true, false).position.y
		siet._sprava({"t": "p", "x": 0.5, "z": 0.5, "y": 0.0, "pi": 0.3, "s": ""})
		await get_tree().create_timer(1.0).timeout
		print("TEST CUP kamarát: panva čupí=%.2f stojí=%.2f menovka=%.2f" % [panva_c, av.find_child("Panva", true, false).position.y, av.get_meta("menovka").position.y])
		# Mac: Ctrl+klik príde ako pravé tlačidlo → musí sa z neho stať ľavé (aj keď Ctrl pustí skôr)
		var lavych := [0]
		var poc := func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				lavych[0] += 1
		get_viewport().window_input.connect(poc)
		var klik := func(dole: bool, ctrl: bool):
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_RIGHT
			mb.pressed = dole
			mb.ctrl_pressed = ctrl
			mb.position = get_viewport().get_visible_rect().size / 2
			Input.parse_input_event(mb)
		klik.call(true, true)
		await get_tree().create_timer(0.2).timeout
		var drzi_lave := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		klik.call(false, false)
		await get_tree().create_timer(0.2).timeout
		var pustene := not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		klik.call(true, false)
		await get_tree().create_timer(0.2).timeout
		var obycajne_prave := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		klik.call(false, false)
		await get_tree().create_timer(0.2).timeout
		get_viewport().window_input.disconnect(poc)
		print("TEST CUP mac klik: lave_stlacene=", drzi_lave, " pustene=", pustene, " prave_bez_ctrl=", obycajne_prave, " lavych_udalosti=", lavych[0])
		Klavesy.nastav({"lampa": KEY_CTRL})
		print("TEST CUP kolizia: lampa=", Klavesy.nazov("lampa"), " cupnut=", Klavesy.nazov("cupnut"))
		Klavesy.nastav({})
		print("TEST CUP predvolene: cupnut=", Klavesy.nazov("cupnut"), " ok=", stoj > 1.55 and dole < 1.15 and hore > 1.55 and cup_v < 1.4 and cup_beh < 1.4)
		get_tree().quit()
		return
	if argy.has("klavesy_test"):
		var stlac := func(kc: int):
			var ev := InputEventKey.new()
			ev.physical_keycode = kc
			ev.keycode = kc
			ev.pressed = true
			Input.parse_input_event(ev)
			await get_tree().process_frame
			var ev2 := ev.duplicate()
			ev2.pressed = false
			Input.parse_input_event(ev2)
			for i in 3:
				await get_tree().process_frame
		ui.obnov()
		for i in 10:
			await get_tree().process_frame
		print("TEST K0 hot=", hot, " batoh=", batoh(), " sel=", sel)
		await stlac.call(KEY_3)
		print("TEST K1 po 3: sel=", sel)
		await stlac.call(KEY_B)
		print("TEST K2 po B: okno=", ui.batoh_okno.visible if ui.batoh_okno else null, " aktivny=", hrac.aktivny)
		var b0 = batoh()[0] if not batoh().is_empty() else null
		ui._batoh_vyber = b0
		await stlac.call(KEY_2)
		print("TEST K3 po 2: hot=", hot, " batoh=", batoh(), " (", b0, " ma byt v hot[0])")
		await stlac.call(KEY_B)
		print("TEST K4 po B: okno=", ui.batoh_okno.visible, " aktivny=", hrac.aktivny, " v_hre=", ui.v_hre())
		await stlac.call(KEY_H)
		print("TEST K5 po H: oznam=", ui.oznam_panel.visible, " stlpy=", _stlpy.filter(func(x): return is_instance_valid(x)).size())
		await stlac.call(KEY_H)
		await get_tree().process_frame
		print("TEST K6 po H znova: oznam=", ui.oznam_panel.visible, " stlpy=", _stlpy.size())
		await stlac.call(KEY_Q)
		print("TEST K7 po Q: sel=", sel, " na_zemi=", na_zemi.size())
		for smer in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			var mb := InputEventMouseButton.new()
			mb.button_index = smer
			mb.pressed = true
			Input.parse_input_event(mb)
			for i in 3:
				await get_tree().process_frame
		print("TEST K8 koliesko: sel=", sel)
		nastavenia["mys_pohlad"] = false
		pouzi_nastavenia()
		print("TEST K9 voľná myš: rezim=", Input.mouse_mode, " hrac.mys_pohlad=", hrac.mys_pohlad)
		var y0: float = hrac.yaw
		for i in 5:
			await get_tree().process_frame
		print("TEST K9b bez pohybu: zmena yaw=", snapped(hrac.yaw - y0, 0.001), " mys=", get_viewport().get_mouse_position(), " citlivost=", hrac.citlivost)
		y0 = hrac.yaw
		var mm := InputEventMouseMotion.new()
		mm.relative = Vector2(80, 0)
		mm.button_mask = MOUSE_BUTTON_MASK_RIGHT
		Input.parse_input_event(mm)
		for i in 3:
			await get_tree().process_frame
		print("TEST K10 ťahanie pravým: zmena yaw=", snapped(hrac.yaw - y0, 0.01))
		# prestavené klávesy: políčko 3 na 9, batoh na I, kláves 3 už nič nerobí
		nastavenia["mys_pohlad"] = true
		hrac.mys_pohlad = true
		zachyt_mys()
		Klavesy.nastav({"s3": KEY_9, "batoh": KEY_I})
		sel = null
		await stlac.call(KEY_3)
		var po3 = sel
		await stlac.call(KEY_9)
		print("TEST K11 po 3: sel=", po3, " po 9: sel=", sel, " (má byť ", hot[1], ")")
		await stlac.call(KEY_B)
		var okno_b: bool = ui.batoh_okno != null and ui.batoh_okno.visible
		await stlac.call(KEY_I)
		print("TEST K12 B otvorí=", okno_b, " I otvorí=", ui.batoh_okno != null and ui.batoh_okno.visible, " nazov=", Klavesy.nazov("s3"), "/", Klavesy.nazov("batoh"))
		await stlac.call(KEY_I)
		Klavesy.nastav({})
	if argy.has("udaje"):
		await get_tree().create_timer(float(argy["udaje"])).timeout
		print("TEST UDAJE\n", vykon.udaje())
	if argy.has("batoh"):
		ui.obnov()
		ui.ukaz_batoh()
		print("TEST batoh hot=", hot, " batoh=", batoh())
	if argy.has("prehliadka"):
		# všetky predmety vedľa seba na zemi pred hráčom
		var typy: Array = IT.keys()
		var rozsah: PackedStringArray = str(argy["prehliadka"]).split(",")
		if rozsah.size() == 2:
			typy = typy.slice(int(rozsah[0]), int(rozsah[0]) + int(rozsah[1]))
		var stlpce := 4
		for i in typy.size():
			var o := P.vytvor(typy[i], IT)
			miestnost.add_child(o)
			var r := int(i / stlpce)
			o.global_position = Vector3(-0.9 + (i % stlpce) * 0.6, 0.0 if not IT[typy[i]].get("cable", 0) else 0.08, 0.3 - r * 0.6)
			var lb := Label3D.new()
			lb.text = typy[i]
			lb.font_size = 32
			lb.pixel_size = 0.0018
			lb.modulate = Color(1, 1, 0.3)
			lb.no_depth_test = true
			miestnost.add_child(lb)
			lb.global_position = o.global_position + Vector3(0, 0.38, 0.12)
		print("TEST prehliadka ", typy.size(), " ", typy)
	if argy.has("dalsia"):
		await get_tree().create_timer(1.0).timeout
		await spusti(kap_i + 1, false)
		await get_tree().create_timer(1.0).timeout
		print("TEST dalsia kap=", kap_i + 1, " mont=", namontovane.size(), " kable=", kable.size(), " svetla=", svetla.size(), " hlavny=", hlavny, " svieti=", svieti, " hotovo=", hotovo, " deti_miestnosti=", get_children().filter(func(c): return c is Node3D).size(), " inv=", inv)
	if argy.has("zasah"):
		for i in int(argy["zasah"]):
			print("TEST bezpecny=", el.bezpecny(el.obvod_zariadenia("lamp")), " zivoty=", zivoty)
			await get_tree().create_timer(0.3).timeout
		await get_tree().create_timer(2.0).timeout
		print("TEST po_zasahu menu=", ui.menu.visible, " aktivny=", hrac.aktivny if hrac else null)
	if argy.has("uloz_stav"):
		var f := FileAccess.open(argy["uloz_stav"], FileAccess.WRITE)
		f.store_string(JSON.stringify(stav_slovnik()))
		f.close()
		print("TEST ulozene")
	if argy.has("ui_vypis"):
		# test: aký jazyk naozaj vidí hráč (kód, locale a viditeľné nápisy)
		await get_tree().process_frame
		print("TEST UI kod=", JZ.kod, " locale=", TranslationServer.get_locale(), " nast=", nastavenia.get("jazyk"), " obraz=", get_viewport().get_visible_rect().size)
		var n := 0
		for c in ui.find_children("*", "Control", true, false):
			if (c is Label or c is Button) and c.is_visible_in_tree() and str(c.text).strip_edges() != "" and n < 40:
				n += 1
				print("TEST UI ", c.get_class(), " „", str(c.text).replace("\n", " ").substr(0, 60), "“ → „", c.tr(c.text).replace("\n", " ").substr(0, 60) if c.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else "-", "“")
	if argy.has("vypis"):
		print("TEST nacitane mont=", namontovane.keys(), " kable=", kable.keys(), " wires=", k["wires"].map(func(w): return w[0] + "|" + w[1]), " tp=", tp.size(), " hlavny=", hlavny, " svieti=", svieti, " inv=", inv)
	if argy.has("cas_prechodov"):
		await _cas_prechodov()
	if argy.has("zataz_supis"):
		await get_tree().create_timer(1.0).timeout
		_zataz_supis()
	if argy.has("zataz_test"):
		await _zataz_test()
	if argy.has("tah_test"):
		await _tah_test()
	if argy.has("mena_test"):
		# súrodenci s rovnakým menom: Godot druhého premenuje na „@Meno@12“ a kód, ktorý ho hľadá podľa mena, ho nenájde
		var dv := {}
		for n in find_children("*", "", true, false):
			var m := str(n.name)
			if m.begins_with("@") and not ClassDB.class_exists(m.get_slice("@", 1)):
				var kl := "%s pod %s" % [m.get_slice("@", 1), str(n.get_parent().name)]
				dv[kl] = int(dv.get(kl, 0)) + 1
		print("TEST MENA ", dv)
		get_tree().quit()
		return
	if argy.has("foto_test"):
		await preload("res://skripty/skuska_fotaka.gd").new().spusti(self, str(argy["foto_test"]))
		get_tree().quit()
		return
	if argy.has("zila_test"):
		await _zila_test()
		get_tree().quit()
		return
	if argy.has("gi_pohyb"):
		await _gi_pohyb()
		get_tree().quit()
		return
	if argy.has("atlas_test"):
		await _atlas_test()
		get_tree().quit()
		return
	if argy.has("porovnaj"):
		await _porovnaj_test()
		get_tree().quit()
		return
	if argy.has("tien_test"):
		await _tien_test()
		get_tree().quit()
		return
	if argy.has("cas_skriptov"):
		await _cas_skriptov()
	if argy.has("meraj_cas"):
		var t0 := Time.get_ticks_usec()
		for i in 200:
			for c in klik:
				if is_instance_valid(c["uzol"]):
					obrys(c["uzol"])
		var t1 := Time.get_ticks_usec()
		for i in 200:
			for c in klik:
				if is_instance_valid(c["uzol"]):
					_obrys_spocitaj(c["uzol"])
		print("TEST cas s_pamatou=%.2f ms bez=%.2f ms na snimku, veci=%d" % [(t1 - t0) / 200000.0, (Time.get_ticks_usec() - t1) / 200000.0, klik.size()])
		# čas skriptov za snímku s rôznymi vecami v ruke (aj pri ťahaní kábla)
		var vzorky: Array = [null, "tester"] + inv.keys().filter(func(x): return x != "tester")
		for t in vzorky:
			sel = t
			if je_kabel(t) and svorky.has("panel"):
				caka = "panel"
			for i in 20:
				await get_tree().process_frame
			var spolu := 0.0
			var mx := 0.0
			for i in 60:
				var tz := Time.get_ticks_usec()
				await get_tree().process_frame
				var pt: float = (Time.get_ticks_usec() - tz) / 1000.0
				spolu += pt
				mx = max(mx, pt)
			caka = null
			print("TEST cas v ruke %s: priemer=%.2f ms max=%.2f ms" % [t, spolu / 60.0, mx])
	if argy.has("mat_audit"):
		_mat_audit()
	if argy.has("rada"):
		if str(argy["rada"]) == "tv":
			tv = true   # skúšačka overená, hlavný vypínač ostáva zapnutý
		print("TEST rada ", _rada())
		ui.oznam(rada(), 6.0)
	if argy.has("ovladac_test"):
		load("res://skripty/skuska_ovladaca.gd").spusti(self)
		return
	if argy.has("obrazovka"):
		# ukážka obrazovky zapojenia (po --vsetko a ťahaní káblov); pri poruche len otvorí prístroj, nič nezapája
		if not porucha.is_empty():
			if argy.get("kryt", "") == "dole":
				el.kryt(argy["obrazovka"])["st"] = "off"
				el.kryt(argy["obrazovka"])["s"] = el.kryt(argy["obrazovka"])["s"].map(func(_v): return 0)
			hlavny = false
			ui.obr.otvor_zapojenie(argy["obrazovka"])
		for w in (k.get("wires", []) if porucha.is_empty() else []):
			sel = w[2]
			_svorka(w[0])
			_svorka(w[1])
		sel = null
		var d: String = argy["obrazovka"]
		var zz: Array = el.zily(d)
		if zz.size() > 1 and porucha.is_empty():
			el.tp(d)[zz[0]["k"]] = el.svorky(d)[0]["id"]
		if not porucha.is_empty():
			pass
		elif argy.get("kryt", "") == "dole":
			var c: Dictionary = el.kryt(d)
			c["st"] = "off"
			c["s"] = c["s"].map(func(_v): return 0)
			if zz.size() > 0:
				odiz[d + "@" + zz[0]["k"].split("#")[0]] = true
			if d == "panel":
				prepni_istic("main")
				for z in zz:
					odiz[d + "@" + z["k"].split("#")[0]] = true
				rt["panel"] = {zz[0]["k"]: "L"}
				for z in zz.slice(1):
					if EL.zaklad(z["rola"]) in ["N", "PE"]:
						el.tp(d)[z["k"]] = EL.zaklad(z["rola"])
			if argy.has("krabica_test") and wg.has(d):
				_krabica_test(d, str(argy["krabica_test"]))
			ui.obr.otvor_zapojenie(d)
		elif d == "panel":
			prepni_istic("main")
			ui.obr.panel_meranie = true
			ui.obr.otvor_panel()
			if argy.has("vnutro"):
				ui.obr.panel_vnutro = true
				ui.obr.panel_meranie = argy["vnutro"] == "meranie"
				ui.obr.prekresli()
			if argy.has("zily"):
				ui.obr.otvor_zapojenie("panel")   # zapájanie žíl na svorky a lišty
		else:
			ui.obr.otvor_zapojenie(d)
	if argy.has("poradit") and ui.obr.porad.is_valid():
		ui.obr.porad.call()
	if argy.has("schema"):
		ui.obr._ukaz_schemu(argy["obrazovka"])
	if argy.has("koniec"):
		ui.ukaz_koniec_kapitoly()
	if argy.has("pauza"):
		ui.ukaz_pauzu()
	if argy.has("uraz"):
		ui.ukaz_uraz()

	if argy.has("nastavenia"):
		ui.ukaz_nastavenia(true)
	if argy.has("dialog"):
		ui.dialog(PROLOG)
	if argy.has("dialog_uvod") and klient:
		# úvod kapitoly so zákazníkom: kamera sa otočí k nemu a on rozpráva
		_pozri_na(klient.hlava_bod(), 0.4)
		ui.dialog(_vety(k.get("intro", [])))
	if argy.has("kontajnery"):
		for kc in miestnost.kontajnery.values():
			var vk = kc.get("veko")
			if vk:
				vk.rotation.x = -1.62 if kc.get("druh", "") == "crate" else -1.22
	if argy.has("dvierka"):
		var dd: Node3D = miestnost.get_node_or_null("Rozvadzac/Dvierka")
		if dd:
			dd.rotation.y = -1.9
	if argy.has("otvor"):
		el.kryt(argy["otvor"])["st"] = "off"
		ui.obnov()
	if argy.has("prekryv"):
		# hľadá veci, ktoré do seba zasahujú (nábytok, debny, predmety)
		var uzly: Array = []
		for ch in miestnost.get_children():
			if ch is Node3D and not ch is Camera3D and not ch is Light3D:
				uzly.append(ch)
		for c in klik:
			if c["druh"] in ["predmet", "kont"] and is_instance_valid(c["uzol"]) and not c["uzol"] in uzly:
				uzly.append(c["uzol"])
		var boxy: Array = []
		for u in uzly:
			var bb := obrys(u)
			if bb.size == Vector3.ZERO:
				continue
			# steny, podlaha, strop a veľké celky vynechaj
			if bb.size.x > 3.0 or bb.size.z > 3.0 or bb.size.y > 2.6:
				continue
			boxy.append([u, bb])
		var n := 0
		for i in boxy.size():
			for j in range(i + 1, boxy.size()):
				var a: AABB = boxy[i][1]
				var b: AABB = boxy[j][1]
				if a.intersects(b):
					var x := a.intersection(b)
					var obj: float = x.size.x * x.size.y * x.size.z
					var mensi: float = min(a.get_volume(), b.get_volume())
					if mensi > 0 and obj / mensi > 0.15:
						n += 1
						var popis := func(u: Node) -> String:
							var o := []
							for mm in u.find_children("*", "MeshInstance3D", true, false).slice(0, 3):
								o.append(str(mm.mesh.get_class()) + ":" + str(mm.mesh.get_aabb().size.snapped(Vector3.ONE * 0.01)))
							return str(u.get_meta("typ", "")) + " " + ",".join(o)
						print("   ", popis.call(boxy[i][0]), "  |  ", popis.call(boxy[j][0]))
						print("TEST PREKRYV ", boxy[i][0].name, " ", a.get_center().snapped(Vector3.ONE * 0.01), " x ", boxy[j][0].name, " ", b.get_center().snapped(Vector3.ONE * 0.01), " ", snappedf(obj / mensi, 0.01))
		print("TEST prekryvov=", n)
	if argy.has("kresba_test"):
		for w in k.get("wires", []):
			sel = w[2]
			inv[w[2]] = maxi(1, int(inv.get(w[2], 0)))
			metre[w[2]] = 99.0
			_svorka(w[0])
			_svorka(w[1])
		await get_tree().process_frame
		load("res://skripty/skuska_kresby.gd").spusti(self, float(argy["kresba_test"]) if float(argy["kresba_test"]) > 0.0 else 2.0)
		get_tree().quit()
		return
	if argy.has("tz"):
		# skúška zapojenia: každé zariadenie vykresliť, odskrutkovať kryt, odizolovať, ťahať žilu
		var ZK = load("res://skripty/zapojenie_kresba.gd")
		for d in el.zariadenia():
			var kr = ZK.new()
			add_child(kr)
			kr.nastav(self, d)
			var c: Dictionary = el.kryt(d)
			c["st"] = "off"
			kr.otvorenie = 1.0
			el.tp(d).clear()
			rt.erase(d)
			if d == "box":
				wg.erase(d)
			kr.odizoluj()
			var svg: String = kr._svg()
			var img := Image.new()
			var ok := img.load_svg_from_string(svg, kr.S)
			if d == "box":
				kr._stlac(Vector2(24 + 1 * 62 + 20, 60))   # pridať WAGO s 3 dierkami
			var konce: Dictionary = kr._konce()
			var k0 = konce.keys()[0] if konce.size() else null
			if k0 != null:
				kr._stlac(konce[k0] + Vector2(0, 4))
				kr._gui_input_pohyb(Vector2(200, 200))
				var ciel := Vector2(180, 92)
				if d == "box":
					var T: Array = el.svorky(d)
					ciel = Vector2(T[0]["x"], T[0]["y"]) if T.size() > 1 else ciel
				elif d == "panel":
					ciel = Vector2(106, 292)
				kr.tah["pos"] = ciel
				kr._pusti(ciel)
			var sk = load("res://skripty/schema_kresba.gd").new()
			sk.nastav(self, d, 860)
			var bb: String = sk.text_bb()
			print("TEST schema ", d, " ok=", sk._tex != null, " text=", bb.length(), " vyska=", sk._vyska)
			sk.free()
			print("TEST tz ", d, " svg=", svg.length(), " ok=", ok == OK, " krok=", kr.krok_text(), " tp=", el.tp(d))
			kr.queue_free()
	if argy.has("mier"):
		var g: Node3D = miestnost.kontajnery[argy["mier"]]["g"]
		var stred := obrys(g).get_center()
		hrac.global_position = stred + Vector3(0, 0, 1.0) - Vector3(0, hrac.kamera.position.y, 0) + Vector3(0, 0.5, 0)
		for i in 5:
			await get_tree().process_frame
		hrac.kamera.look_at(stred)
		for i in 5:
			await get_tree().process_frame
		print("TEST mier stred=", stred, " ciel=", ciel, " mods=", mods.map(func(m): return m["id"]))
	if argy.has("mier_kabel") or argy.has("mier_na"):
		# postav hráča pred stred kábla / miesto / prístroj (zo strany miestnosti) a pozri sa naň – na snímky výziev
		var stred := Vector3.ZERO
		if argy.has("mier_kabel"):
			var b: PackedVector3Array = kable[str(argy["mier_kabel"])]
			var spolu := 0.0
			for j in range(b.size() - 1):
				spolu += b[j].distance_to(b[j + 1])
			stred = b[0]
			var x := spolu * 0.5
			for j in range(b.size() - 1):
				var dl := b[j].distance_to(b[j + 1])
				if x <= dl:
					stred = b[j].lerp(b[j + 1], x / max(dl, 0.001))
					break
				x -= dl
		else:
			var id := str(argy["mier_na"])
			for z in klik:
				if (z["druh"] == "miesto" and str(z["m"].get("id", "")) == id) or (z["druh"] == "svorka" and z["id"] == id) or (z["druh"] == "kont" and z["id"] == id) or (z["druh"] == "predmet" and z["t"] == id):
					stred = obrys(z["uzol"]).get_center()
			if argy.has("otvor_kont") and miestnost.kontajnery.has(id):
				await _otvor(miestnost.kontajnery[id])
				await get_tree().create_timer(0.3).timeout
		if argy.has("drz"):
			sel = str(argy["drz"])
			if argy.has("zacni_z"):
				_svorka(str(argy["zacni_z"]))   # začni ťahať kábel ako hráč (guľôčka na začiatku, kábel za sebou)
			ui.obnov()
		var ku: Vector3 = -stred
		ku.y = 0
		ku = ku.normalized() if ku.length() > 0.01 else Vector3(0, 0, 1)
		var pp: Vector3 = stred + ku * float(argy.get("odstup", 1.2))
		hrac.global_position = Vector3(pp.x, 0.0, pp.z)
		for j in 5:
			await get_tree().process_frame
		# po vyriešení býva otvorená záverečná obrazovka: vráť sa do hry, nech sa zameranie prepočítava
		for j in 30:
			await get_tree().process_frame
		ui.menu.visible = false
		ui.hud.visible = true
		ui._dlg_bezi = false
		if ui.obr:
			ui.obr.visible = false
		if ui.dlg:
			ui.dlg.visible = false
		# hráč si natočenie drží v yaw/pitch – nastav ich, inak ho ďalší snímok prepíše
		# myš do stredu: pri okraji obrazovky by sa pohľad sám otáčal (voľná myš)
		get_viewport().warp_mouse(get_viewport().get_visible_rect().size * 0.5)
		for opak in 3:
			var oko: Vector3 = hrac.kamera.global_position
			var sm: Vector3 = (stred - oko).normalized()
			hrac.yaw = atan2(-sm.x, -sm.z)
			hrac.pitch = asin(clamp(sm.y, -1.0, 1.0))
			hrac.set_physics_process(false)   # bez okna je myš v rohu a pohľad by sa pri okraji sám otáčal
			hrac._otoc()
			print("TEST mier_kabel nastavené yaw=", hrac.yaw, " pitch=", hrac.pitch, " oko=", oko, " smer=", sm, " kamera vpred=", -hrac.kamera.global_transform.basis.z)
			for j in 10:
				await get_tree().process_frame
		var kam: Camera3D = hrac.kamera
		print("TEST mier_nahlad=", _nahlad != null, " dĺžka=", _nahlad_dlzka)
		if argy.has("ukaz_trasu") and _nahlad != null:
			# odstúp a pozri sa na stred trasy, cieľ ostáva zameraný (výzva aj náhľad zostanú)
			_test_ciel = ciel
			var b2 := _nahlad_body
			var sp := 0.0
			for j in range(b2.size() - 1):
				sp += b2[j].distance_to(b2[j + 1])
			var mid: Vector3 = b2[0]
			var xx := sp * 0.5
			for j in range(b2.size() - 1):
				var dl2 := b2[j].distance_to(b2[j + 1])
				if xx <= dl2:
					mid = b2[j].lerp(b2[j + 1], xx / max(dl2, 0.001))
					break
				xx -= dl2
			var ku2: Vector3 = -mid
			ku2.y = 0
			ku2 = ku2.normalized()
			var pp2: Vector3 = mid + ku2 * float(argy["ukaz_trasu"])
			hrac.global_position = Vector3(pp2.x, 0.0, pp2.z)
			for j in 5:
				await get_tree().process_frame
			var sm2: Vector3 = (mid - hrac.kamera.global_position).normalized()
			hrac.yaw = atan2(-sm2.x, -sm2.z)
			hrac.pitch = asin(clamp(sm2.y, -1.0, 1.0))
			hrac._otoc()
			for j in 20:
				await get_tree().process_frame
			print("TEST ukaz_trasu výzva=", ui.vyzva_l.text, " náhľad=", _nahlad != null)
		if argy.has("dokonci") and ciel != null and ciel["druh"] == "svorka":
			var pred := kable.duplicate()
			_svorka(ciel["id"])
			for kk in kable:
				if not pred.has(kk):
					print("TEST mier_natiahnutý %s dĺžka=%s rovnaká_ako_náhľad=%s" % [kk, K.dlzka(kable[kk]), absf(K.dlzka(kable[kk]) - _nahlad_dlzka) < 0.001 or _nahlad_dlzka == 0.0])
		print("TEST mier_kabel ciel_kabel=", ciel_kabel, " výzva=", ui.vyzva_l.text, " v_hre=", ui.v_hre(), " hud=", ui.hud.visible, " menu=", ui.menu.visible, " dlg=", ui._dlg_bezi, " priamo=", _luc_kabel(kam.global_position, -kam.global_transform.basis.z, 3.0), " oko=", kam.global_position, " stred=", stred, " yaw=", hrac.yaw)
	if argy.has("oslava_test"):
		# záverečná oslava: ľudia na námestí a ohňostroj (výbuchy, svetlá, zvuky) bez chýb
		await get_tree().create_timer(12.0).timeout
		var oh = miestnost.get_node_or_null("Ohnostroj") if miestnost else null
		print("TEST OSLAVA ľudí=%d výbuchov=%d" % [get_tree().get_nodes_in_group("klienti").size(), oh.pocet_vybuchov if oh else -1])
	if argy.has("pozri_klienta") and klient and is_instance_valid(klient):
		_pozri_na(klient.hlava_bod(), 0.3)
		await get_tree().create_timer(1.4).timeout
		print("TEST POZRI_KLIENTA ", klient.kto)
	if argy.has("klient_info"):
		# kde stojí zákazník v tejto kapitole + mapa prekážok a pracovných miest (JSON pre kontrolu)
		var info := {"kap": kap_i, "klient": klient.kto if klient else "", "poz": [klient.position.x, klient.position.z] if klient else [],
			"pevne": [], "body": [], "dvere": []}
		for b in miestnost.pevne:
			info["pevne"].append([b.position.x, b.position.z, b.end.x, b.end.z, b.position.y, b.end.y])
		for c in klik:
			if c["druh"] == "klient" or not is_instance_valid(c["uzol"]):
				continue
			var p: Vector3 = obrys(c["uzol"]).get_center()
			info["body"].append([c["druh"], p.x, p.y, p.z, str(c["m"].get("wall", "")) if c.has("m") else ""])
		for f in k.get("furn", []):
			if str(f[0]) == "door":
				var dp := Miestnost.wpos({"wall": str(f[1]), "a": float(f[2]), "y": 0.0})
				info["dvere"].append([dp.x, dp.z, str(f[1])])
		print("TEST KLIENT_INFO ", JSON.stringify(info))
	if argy.has("klienti_test"):
		# rad všetkých zákazníkov pred kamerou: --klienti_test=x,z,yaw[,tma][,detail]
		var KL := preload("res://skripty/klient.gd")
		var pc := str(argy["klienti_test"]).split(",")
		var stred := Vector3(float(pc[0]), 0, float(pc[1]))
		var smer_yaw := float(pc[2])
		var tma := "tma" in pc
		var detail := "detail" in pc
		var kto_vsetci: Array = KL.VZHLADY.keys()
		if argy.has("klienti_kto"):
			kto_vsetci = Array(str(argy["klienti_kto"]).split(""))
		var fw := Vector3(-sin(smer_yaw), 0, -cos(smer_yaw))
		var rt := fw.cross(Vector3.UP)
		hrac.yaw = smer_yaw
		hrac.pitch = -0.03 if detail else -0.1
		hrac.set_physics_process(false)
		hrac._otoc()
		var n := kto_vsetci.size()
		var rozostup := 0.55 if detail else 0.78
		hrac.global_position = stred - fw * (1.55 if detail else (2.0 + n * 0.28))
		if not tma:
			var sv := OmniLight3D.new()
			sv.omni_range = 12.0
			sv.light_energy = 1.6
			sv.light_color = Color(1.0, 0.92, 0.8)
			miestnost.add_child(sv)
			sv.global_position = stred - fw * 1.2 + Vector3(0.6, 2.6, 0)
		svieti = not tma
		var otocenie := 0.0
		for x in pc:
			if x.begins_with("otoc"):
				otocenie = float(x.trim_prefix("otoc"))
		for i in n:
			var q = KL.new()
			miestnost.add_child(q)
			q.nastav(self, str(kto_vsetci[i]), stred + rt * (i - (n - 1) / 2.0) * rozostup)
			if otocenie != 0.0:
				q.staticky = true
				q._yaw = smer_yaw + PI + otocenie
				q.postava.rotation.y = q._yaw
		for j in 30:
			await get_tree().process_frame
		print("TEST klienti_test hotovo")
	if argy.has("postavy_test"):
		# štyri rôzne postavy pred kamerou v osvetlenej miestnosti (kontrola vzhľadu)
		for j in 30:
			await get_tree().process_frame
		ui.menu.visible = false
		ui.hud.visible = true
		ui._dlg_bezi = false
		if ui.obr:
			ui.obr.visible = false
		if ui.dlg:
			ui.dlg.visible = false
		var PST := preload("res://skripty/postava.gd")
		var sady: Array = [[
			{"zena": true, "plet": 1, "ucs": 4, "fv": 4, "bunda": 0, "prilba": 0, "brada": 0, "okuliare": false},
			{"zena": false, "plet": 2, "ucs": 0, "fv": 0, "bunda": 1, "prilba": 1, "brada": 3, "okuliare": false},
			{"zena": true, "plet": 3, "ucs": 5, "fv": 6, "bunda": 2, "prilba": 2, "brada": 0, "okuliare": true},
			{"zena": false, "plet": 0, "ucs": 6, "fv": 5, "bunda": 3, "prilba": 3, "brada": 2, "okuliare": true},
		], [
			{"zena": true, "plet": 5, "ucs": 7, "fv": 4, "bunda": 6, "prilba": 0, "odev": 1, "tricko": 0, "pokryvka": 3, "tvar": 1, "oci": 1, "pehy": true},
			{"zena": false, "plet": 2, "ucs": 9, "fv": 1, "bunda": 3, "prilba": 6, "odev": 2, "tricko": 3, "pokryvka": 1, "tvar": 2, "oci": 2, "brada": 4, "okuliare": true, "okul": 1, "stavba": 2, "vyska": 2},
			{"zena": true, "plet": 3, "ucs": 8, "fv": 0, "bunda": 1, "prilba": 4, "odev": 0, "pokryvka": 2, "tvar": 0, "oci": 0, "okuliare": true, "okul": 2, "stavba": 0, "vyska": 0},
			{"zena": false, "plet": 0, "ucs": 1, "fv": 7, "bunda": 7, "prilba": 2, "odev": 1, "tricko": 2, "pokryvka": 0, "tvar": 1, "oci": 3, "brada": 1},
		]]
		var pc := str(argy["postavy_test"]).split(",")
		var vz: Array = sady[clampi(int(pc[3]) if pc.size() >= 4 else 0, 0, sady.size() - 1)]
		var detail := pc.size() >= 5 and pc[4] == "detail"
		var stred := Vector3(float(pc[0]), 0, float(pc[1])) if pc.size() >= 2 else Vector3.ZERO
		var smer_yaw := float(pc[2]) if pc.size() >= 3 else 0.0
		hrac.yaw = smer_yaw
		hrac.pitch = -0.02 if detail else -0.08
		hrac.set_physics_process(false)
		hrac._otoc()
		var fw := Vector3(-sin(smer_yaw), 0, -cos(smer_yaw))
		var rt := fw.cross(Vector3.UP)
		hrac.global_position = stred - fw * (1.75 if detail else 2.3)
		for i in 4:
			var q: Node3D = PST.postav_hraca(PST.vzhlad({"zena": vz[i]["zena"], "vzhlad": vz[i]}))
			miestnost.add_child(q)
			q.global_position = stred + rt * (i - 1.5) * (0.46 if detail else 0.72)
			q.rotation.y = smer_yaw + PI + (0.0 if i != 3 or detail else -1.1)
			if i == 1:
				var o := P.vytvor("tester", IT)
				o.scale = Vector3.ONE * 0.8
				q.find_child("Ruka", true, false).add_child(o)
			for j in 40:
				# prvá sa pozerá hore, štvrtá čupí (kontrola hlavy a podrepu)
				if detail:
					PST.animuj(q, 0.016, 0.0, false, 0.0, 0.0)
				else:
					PST.animuj(q, 0.016, 2.6 if i == 2 else 0.0, i == 1, 0.5 if i == 0 else 0.0, 1.0 if i == 3 else 0.0)
		for j in 20:
			await get_tree().process_frame
		print("TEST postavy_test hotovo")
	if argy.has("klienti_vsetci"):
		# všetci obyvatelia (zákazníci): nohy na zemi, hlava v rozumnej výške, póza rúk bez chýb
		var KLv := preload("res://skripty/klient.gd")
		var PSTk := preload("res://skripty/postava.gd")
		var zle_k := 0
		var siete_k := 0
		for kto_k in KLv.VZHLADY:
			var vzk: Dictionary = KLv.VZHLADY[kto_k]
			var q: Node3D = PSTk.postav(PSTk.vzhlad({"zena": false, "vzhlad": vzk["pracovny"]})) if vzk.has("pracovny") else PSTk.postav_obcana(vzk)
			add_child(q)
			for j in 40:
				PSTk.animuj(q, 0.05, 0.0, false, 0.0, 0.0)
			var siete := q.find_children("*", "MeshInstance3D", true, false)
			siete_k = maxi(siete_k, siete.size())
			var spodok := 99.0
			var vrch := -99.0
			for mi in siete:
				var bb: AABB = mi.global_transform * mi.get_aabb()
				spodok = minf(spodok, bb.position.y)
				vrch = maxf(vrch, bb.end.y)
			var dieta := bool(vzk.get("dieta", false))
			var ok := absf(spodok) < 0.04 and (vrch > 0.95 and vrch < 1.4 if dieta else vrch > 1.5 and vrch < 2.1)
			if not ok:
				zle_k += 1
			print("TEST KLIENT %s spodok=%.3f vrch=%.3f sietí=%d%s" % [kto_k, spodok, vrch, siete.size(), "" if ok else " ZLÉ"])
			q.free()
		print("TEST KLIENTI_VSETCI zlé=%d najviac sietí=%d" % [zle_k, siete_k])
		# svetlo v ruke: kým je tma, vec je v dlani; po rozsvietení je sviečka či lampáš na zemi,
		# baterka a telefón vo vrecku a ruky sú voľné
		var svietilo := svieti
		svieti = false
		var skup: Array = []
		for kto_k in KLv.VZHLADY:
			var q = KLv.new()
			miestnost.add_child(q)
			q.nastav(self, kto_k, Vector3(skup.size() * 0.1 - 0.6, 0, 0.5))
			skup.append(q)
		await get_tree().create_timer(1.0).timeout
		var zle_s := 0
		for q in skup:
			var ch := ""
			if q.drzi != "" and q.postava.has_meta("mh"):
				var skq: Skeleton3D = q.postava.get_meta("mh")["sk"]
				var dl: Vector3 = skq.global_transform * skq.get_bone_global_pose(skq.find_bone("middle_01_l")).origin
				if not q._v_ruke or q.drzak.global_position.distance_to(dl) > 0.09:
					ch += " %s nie je v dlani (%.2f m)" % [q.drzi, q.drzak.global_position.distance_to(dl)]
			q.rozsvietilo(true, Vector3(0, 2.2, 0))
			if ch != "":
				zle_s += 1
				print("TEST SVETLO zlé: ", q.kto, ch)
		await get_tree().create_timer(6.5).timeout
		for q in skup:
			var ch := ""
			if q.drzi != "":
				if q._v_ruke or q.svetlo_zapnute or q.svetlo.visible:
					ch += " %s neodložil" % q.drzi
				if q.drzi in ["svieca", "lampas"]:
					var sp := 9.0
					for mi in q.drzak.find_children("*", "MeshInstance3D", true, false):
						sp = minf(sp, (mi.global_transform * mi.mesh.get_aabb()).position.y)
					if absf(sp) > 0.03 or q.drzak.global_position.distance_to(q.global_position) > 0.9:
						ch += " %s nestojí na zemi (%.2f)" % [q.drzi, sp]
				elif q.drzak.visible:
					ch += " %s ostal viditeľný" % q.drzi
			if ch != "":
				zle_s += 1
				print("TEST SVETLO zlé: ", q.kto, ch)
			q.queue_free()
		svieti = svietilo
		print("TEST SVETLO obyvateľov=%d zlé=%d" % [skup.size(), zle_s])
	if argy.has("postavy_vsetky"):
		# všetky kombinácie odevu, pokrývky hlavy a účesu (aj s bradou, okuliarmi, stavbou) – bez chýb
		var PSTv := preload("res://skripty/postava.gd")
		var n := 0
		var siete_max := 0
		var zle := 0
		for zena in [true, false]:
			for odev in PSTv.ODEVY.size():
				for pokr in PSTv.POKRYVKY.size():
					for ucs in PSTv.UCESY.size():
						var vz: Dictionary = PSTv.vzhlad({"zena": zena, "vzhlad": {"odev": odev, "pokryvka": pokr, "ucs": ucs, "brada": ucs % PSTv.BRADY.size(),
							"okuliare": ucs % 2 == 0, "okul": ucs % 3, "tvar": ucs % 3, "stavba": odev, "vyska": pokr % 3, "pehy": ucs % 3 == 0,
							"oci": ucs % PSTv.OCI.size(), "plet": ucs % PSTv.PLET.size(), "fv": ucs % PSTv.VLASY.size(), "tricko": ucs % PSTv.TRICKA.size(),
							"bunda": ucs % PSTv.BUNDY.size(), "prilba": ucs % PSTv.PRILBY.size()}})
						var q := PSTv.postav(vz)
						add_child(q)
						for j in 24:
							PSTv.animuj(q, 0.05, 1.5 if j % 2 == 0 else 0.0, j % 3 == 0, 0.2, 1.0 if j > 18 else 0.0)
						var siete := q.find_children("*", "MeshInstance3D", true, false)
						siete_max = maxi(siete_max, siete.size())
						# nohy na zemi a hlava v rozumnej výške
						for j in 40:
							PSTv.animuj(q, 0.05, 0.0, false, 0.0, 0.0)
						var spodok := 99.0
						var vrch := -99.0
						for mi in siete:
							var bb: AABB = mi.global_transform * mi.get_aabb()
							spodok = minf(spodok, bb.position.y)
							vrch = maxf(vrch, bb.end.y)
						if absf(spodok) > 0.04 or vrch < 1.5 or vrch > 2.15:
							zle += 1
							print("TEST POSTAVA zlá: ", vz, " spodok=%.3f vrch=%.3f" % [spodok, vrch])
						q.free()
						n += 1
		print("TEST POSTAVY_VSETKY postáv=%d najviac sietí=%d zlé=%d" % [n, siete_max, zle])
		# realistická skladačka (MakeHuman): každá kombinácia sa poskladá, kosti stoja na zemi,
		# hlava je v rozumnej výške, kúsky (vlasy, brada, okuliare) sú naviazané na kostru
		if preload("res://skripty/zdroje.gd").existuje("modely/hrac/zaklad_m1_0.glb"):
			var n_mh := 0
			var zle_mh := 0
			var cas_mh := 0
			for zena in [true, false]:
				for odev in PSTv.ODEVY.size():
					for pokr in PSTv.POKRYVKY.size():
						for ucs in PSTv.UCESY.size():
							var vz: Dictionary = PSTv.vzhlad({"zena": zena, "vzhlad": {"odev": odev, "pokryvka": pokr, "ucs": ucs, "brada": ucs % PSTv.BRADY.size(),
								"okuliare": ucs % 2 == 0, "okul": ucs % 3, "stavba": (odev + ucs) % 3, "vyska": pokr % 3,
								"plet": ucs % PSTv.PLET.size(), "fv": ucs % PSTv.VLASY.size(), "tricko": ucs % PSTv.TRICKA.size(),
								"bunda": ucs % PSTv.BUNDY.size(), "prilba": ucs % PSTv.PRILBY.size()}})
							var t0 := Time.get_ticks_usec()
							var q := PSTv.postav_hraca(vz)
							cas_mh += Time.get_ticks_usec() - t0
							add_child(q)
							var chyba := ""
							if not q.has_meta("mh"):
								chyba = "bez modelu"
							else:
								for j in 20:
									PSTv.animuj(q, 0.05, 0.0, false, 0.0, 0.0)
								var d: Dictionary = q.get_meta("mh")
								var sk: Skeleton3D = d["sk"]
								var hy := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin).y
								var py := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("ball_l")).origin).y
								if hy < 1.3 or hy > 1.8:
									chyba += " hlava=%.2f" % hy
								if py < -0.03 or py > 0.12:
									chyba += " špička=%.2f" % py
								var ma := {}
								for mi in sk.get_children():
									if mi is MeshInstance3D:
										ma[String(mi.name)] = true
										if (mi as MeshInstance3D).skin == null or (mi as MeshInstance3D).get_node_or_null((mi as MeshInstance3D).skeleton) != sk:
											chyba += " neviazané:" + String(mi.name)
								if int(vz["ucs"]) != 6 and not ma.has("Vlasy"):
									chyba += " bez vlasov"
								if bool(vz.get("okuliare", false)) and not ma.has("Okuliare"):
									chyba += " bez okuliarov"
								if not zena and int(vz.get("brada", 0)) > 0 and not ma.has("Brada") and not ma.has("Strnisko"):
									chyba += " bez brady"
								if int(vz["pokryvka"]) != 3 and q.find_child("PokryvkaMH", true, false).get_child_count() == 0:
									chyba += " bez pokrývky"
							if chyba != "":
								zle_mh += 1
								print("TEST POSTAVA_MH zlá: ", vz, chyba)
							q.free()
							n_mh += 1
			print("TEST POSTAVY_MH postáv=%d zlé=%d priemer=%.0f ms" % [n_mh, zle_mh, cas_mh / 1000.0 / maxf(1.0, n_mh)])
			# držanie vecí: kamarát dostane do ruky každú vec, tá musí byť pri dlani a nie v zemi
			var n_dr := 0
			var zle_dr := 0
			for zena in [true, false]:
				var q := PSTv.postav_hraca(PSTv.vzhlad({"zena": zena, "vzhlad": {"odev": 0}}))
				add_child(q)
				for t in IT.keys() + [""]:
					var ok: bool = MHP.drz_vec(q, t, IT)
					for j in 40:
						PSTv.animuj(q, 0.05, 0.0, t != "", 0.0, 0.0)
					var ch := "" if ok else " nedrží"
					var dr: Dictionary = (q.get_meta("mh") as Dictionary)["drz"]
					if t == "":
						if not dr.is_empty():
							ch += " nepustil"
					elif ok:
						var skd: Skeleton3D = (q.get_meta("mh") as Dictionary)["sk"]
						var ruka: Vector3 = skd.global_transform * (skd.get_bone_global_pose(skd.find_bone("hand_r")) * (dr["ruky"]["_r"]["dlan"] as Vector3))
						var uz: Node3D = dr["uzly"][0]
						if uz is BoneAttachment3D:
							# úchyt na kosti sa inak posunie až v ďalšej snímke
							uz.transform = skd.get_bone_global_pose(skd.find_bone("hand_r"))
						var naj := INF
						var spod := INF
						for mi in uz.find_children("*", "MeshInstance3D", true, false):
							if (mi as MeshInstance3D).mesh:
								var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).mesh.get_aabb()
								spod = minf(spod, bb.position.y)
								naj = minf(naj, ruka.distance_to(ruka.clamp(bb.position, bb.end)))
						if naj > 0.06:
							ch += " vec je %.2f m od dlane" % naj
						if spod < 0.5 or ruka.y < 0.8:
							ch += " nízko (vec %.2f, ruka %.2f)" % [spod, ruka.y]
					n_dr += 1
					if ch != "":
						zle_dr += 1
						print("TEST DRZANIE zlé: ", t, " žena=", zena, ch)
				q.free()
			print("TEST DRZANIE vecí=%d zlé=%d" % [n_dr, zle_dr])
	if argy.has("stlac_e"):
		for i in 30:
			await get_tree().process_frame
		print("TEST ciel=", ciel["druh"] if ciel else null, " v_hre=", ui.v_hre(), " zamok=", zamok)
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		ev.pressed = true
		Input.parse_input_event(ev)
		for i in 40:
			await get_tree().process_frame
		print("TEST inv po E=", inv)
	if argy.has("obhliadka"):
		# snímky miestnosti zo štyroch strán (hľadanie grafických chýb)
		var pohlady := [[0.0, 2.5, 0.0], [0.0, -2.4, PI], [3.7, 0.0, PI / 2], [-3.7, 0.0, -PI / 2]]
		for c in get_children():
			if c is CanvasLayer:
				c.visible = false
		ui.visible = false
		for pi2 in pohlady.size():
			var po: Array = pohlady[pi2]
			hrac.umiestni(Vector3(po[0], 0, po[1]), po[2])
			hrac.pitch = -0.12
			hrac._otoc()
			for i in 6:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s_%d.png" % [argy["obhliadka"], pi2])
		print("OBHLIADKA hotova")
	if argy.has("snimka"):
		if argy.has("cakaj"):
			# --cakaj=N: snímka až po N sekundách (ohňostroj, animácie)
			await get_tree().create_timer(float(argy["cakaj"])).timeout
		if argy.has("ruky_poza") and hrac and hrac.ruky:
			# --ruky_poza=úkon:okamih[:L|P] – póza rúk zastavená v danom okamihu úkonu
			for i in int(argy.get("tah_rozbeh", "12")):
				await get_tree().process_frame
			var rp: PackedStringArray = str(argy["ruky_poza"]).split(":")
			hrac.ruky.zmraz = float(rp[1]) if rp.size() > 1 else 0.4
			hrac.ruky.akcia(rp[0], hrac.kamera.to_global(Vector3(0.05, -0.25, -1.2)), (rp[2] == "L") if rp.size() > 2 else null)
		for i in 40:
			await get_tree().process_frame
		if argy.has("bez_ui"):
			# čisté zábery (obrázky do spúšťača): bez rozhrania a bez rúk
			for c in get_children():
				if c is CanvasLayer:
					c.visible = false
			ui.visible = false
			if hrac and hrac.ruky:
				hrac.ruky.visible = false
			for zn in get_tree().root.find_children("Znacka", "", true, false):
				zn.visible = false
		if argy.has("osvetli") and miestnost:
			# prieskumné snímky: izba osvetlená dvoma stropnými svetlami (bez riešenia kapitoly)
			for sx in [-1.8, 1.8]:
				var ol := OmniLight3D.new()
				ol.omni_range = 9.0
				ol.light_energy = 1.3
				ol.light_color = Color(1.0, 0.93, 0.82)
				ol.shadow_enabled = sx < 0
				miestnost.add_child(ol)
				ol.global_position = Vector3(sx, 2.6, 0.0)
			for i in 4:
				await get_tree().process_frame
		if argy.has("kamery") and hrac:
			# obrázky do menu: voľná kamera bez rúk a čelovky – x,y,z,yaw,pitch,fov;… → súbor_0.png…
			var ck: String = str(argy["snimka"]).trim_suffix(".png")
			var vk2 := Camera3D.new()
			vk2.near = 0.1
			vk2.attributes = hrac.kamera.attributes
			add_child(vk2)
			hrac.celovka.visible = false
			for zn2 in get_tree().get_nodes_in_group("znacky_dveri"):
				zn2.visible = false
			var bez_prudu := func():
				# dedina pri výpadku: nesvietia lampy ani okná (len mesiac)
				for sv3 in miestnost.find_children("*", "Light3D", true, false):
					if not sv3 is DirectionalLight3D:
						sv3.visible = false
				for gi in miestnost.find_children("*", "GeometryInstance3D", true, false):
					var mm3: Material = gi.material_override
					if mm3 is BaseMaterial3D and mm3.emission_enabled:
						mm3.emission_enabled = false
					elif mm3 is ShaderMaterial and gi is MultiMeshInstance3D and str(mm3.shader.code).contains("EMISSION"):
						gi.visible = false
			if argy.has("bez_prudu"):
				bez_prudu.call()
			for sn4 in miestnost.get("_snimace") if miestnost.get("_snimace") != null else []:
				sn4["r"] = 999.0      # svetlá so snímačom svietia, aj keď pri nich nikto nestojí
			var ki := 0
			for spec in str(argy["kamery"]).split(";"):
				var c: Array = Array(spec.split(",")).map(func(x): return float(x))
				hrac.umiestni(Vector3(c[0], 0, c[2]), c[3])
				hrac.visible = false
				hrac.celovka.visible = false
				vk2.global_position = Vector3(c[0], c[1], c[2])
				vk2.rotation = Vector3(c[4], c[3], 0)
				vk2.fov = c[5]
				vk2.make_current()
				RenderingServer.render_loop_enabled = true
				for i in 14:
					await get_tree().process_frame
					if argy.has("bez_prudu"):
						bez_prudu.call()
				get_viewport().get_texture().get_image().save_png("%s_%d.png" % [ck, ki])
				print("KAMERA ", ki, " ", spec)
				ki += 1
		if argy.has("pohlady") and hrac:
			# viac pohľadov za sebou: x,z,yaw,pitch;x,z,yaw,pitch… → súbor_0.png, súbor_1.png…
			var cesta2: String = str(argy["snimka"]).trim_suffix(".png")
			var pv := 0
			# oči si po rozsvietení zvykajú asi dve sekundy – fotí sa až ustálený obraz
			if argy.has("bez_kreslenia"):
				for i in 170:
					await get_tree().process_frame
			if _adapt_tw and _adapt_tw.is_valid():
				_adapt_tw.custom_step(5.0)
			for tws in [_hmla_tw, _odraz_tw]:
				if tws and tws.is_valid():
					tws.custom_step(5.0)
			for spec in str(argy["pohlady"]).split(";"):
				var c: Array = Array(spec.split(",")).map(func(x): return float(x))
				hrac.umiestni(Vector3(c[0], 0, c[1]), c[2])
				hrac.pitch = c[3]
				hrac._otoc()
				if argy.has("bez_kreslenia"):
					RenderingServer.render_loop_enabled = true
				for i in 14 if not argy.has("bez_kreslenia") else int(argy.get("kresli", 5)):
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png("%s_%d.png" % [cesta2, pv])
				print("POHLAD ", pv, " ", spec)
				# výkon: koľko vecí a kresieb stojí tento pohľad, koľko pamäte grafiky zaberá scéna
				var vrid := get_viewport().get_viewport_rid()
				var ri := func(typ: int, co: int) -> int:
					return RenderingServer.viewport_get_render_info(vrid, typ, co)
				print("VYKON %d objekty=%d kreslenia=%d trojuholniky=%d | tiene: objekty=%d kreslenia=%d | pamat_MB=%.1f textury_MB=%.1f" % [pv,
					ri.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
					ri.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
					ri.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
					ri.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
					ri.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
					Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
				pv += 1
		if argy.has("dvere_otvor") and miestnost and miestnost.vychod_pant:
			miestnost.vychod_pant.rotation.y = -1.75
			for i in 6:
				await get_tree().process_frame
		if argy.has("mapa") and v_dedine:
			ui.prepni_mapu()
			for i in 6:
				await get_tree().process_frame
		if argy.has("ruky_pozy") and hrac and hrac.ruky:
			# viac póz rúk za sebou (jedno načítanie scény): súbor_0.png, súbor_1.png…
			var cesta: String = str(argy["snimka"]).trim_suffix(".png")
			var n := 0
			for spec in str(argy["ruky_pozy"]).split(","):
				var rp: PackedStringArray = spec.split(":")
				if rp[0].begins_with("drz="):
					sel = rp[0].substr(4) if rp[0].substr(4) != "nic" else null
					ui.obnov()
					hrac.ruky.zrus_ukon()
					for i in 20:
						await get_tree().process_frame
					continue
				hrac.ruky.zmraz = float(rp[1]) if rp.size() > 1 else 0.4
				hrac.ruky.akcia(rp[0], hrac.kamera.to_global(Vector3(0.05, -0.25, -1.2)), (rp[2] == "L") if rp.size() > 2 else null)
				for i in 10:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png("%s_%d.png" % [cesta, n])
				print("POZA ", n, " ", spec)
				n += 1
		if argy.has("zasah"):
			ui.zasah_efekt()
			await get_tree().process_frame
		if argy.has("iskry"):
			# --iskry=0.15: snímka až po toľkých sekundách herného času (pomalé vykresľovanie
			# na skúšku by inak iskry „preskočilo“ – čas preto beží spomalene už od začiatku)
			var po := float(argy["iskry"]) if str(argy["iskry"]) != "1" else 0.0
			iskry(svorky["panel"]["p"] + Vector3(0, 0, 0.2), Vector3(0, 0.35, 1).normalized())
			dym(svorky["panel"]["p"] + Vector3(0, 0, 0.2))
			var ubehlo := 0.0
			while ubehlo < po:
				await get_tree().process_frame
				ubehlo += get_process_delta_time()
			Engine.time_scale = 0.05
			for i in 2:
				await get_tree().process_frame
		if argy.has("blesk"):
			miestnost.zablesk(true)
			for i in 3:
				await get_tree().process_frame
		if argy.has("klient_ukon") and klient and is_instance_valid(klient):
			# snímka uprostred úkonu zákazníka (tlieska, máva…)
			preload("res://skripty/postava.gd").ukon(klient.postava, str(argy["klient_ukon"]))
			var ub := 0.0
			while ub < float(argy.get("klient_ukon_t", "0.7")):
				await get_tree().process_frame
				ub += get_process_delta_time()
		var ohd = miestnost.get_node_or_null("Ohnostroj") if miestnost else null
		if ohd and hrac:
			for v in ohd._vybuchy:
				var pp: Vector3 = v["poz"][0]
				var kam: Camera3D = get_viewport().get_camera_3d()
				print("TEST SNIMKA výbuch t=%.2f poz=%s na_obrazovke=%s za_kamerou=%s kamera=%s" % [v["t"], pp, kam.unproject_position(pp), kam.is_position_behind(pp), kam == hrac.kamera])
		if DisplayServer.get_name() != "headless":
			get_viewport().get_texture().get_image().save_png(argy["snimka"])
		print("SNIMKA ", argy["snimka"])
	get_tree().quit()


# --- ukladanie ---------------------------------------------------------------------

## Postup hráča (odomknuté kapitoly, hviezdy, postava) je v troch kópiách: hlavný súbor,
## záloha vedľa neho a kópia mimo priečinka hry (%APPDATA%/ElektrikarHra na Windows).
## Pri štarte sa všetky zlúčia – odomknuté kapitoly a hviezdy sa berú najvyššie, takže
## pokazený či chýbajúci súbor (pád hry, aktualizácia, nová inštalácia) postup nezmaže.
## Zápis ide vždy cez dočasný súbor, aby sa súbor nikdy neuložil len do polovice.
const SUBOR_POSTUP_ZALOHA := "user://postup_zaloha.cfg"
var _postup: ConfigFile = null


func _postup_mimo() -> String:
	return OS.get_data_dir().path_join("ElektrikarHra").path_join("postup.cfg")


func _postup_cesty() -> Array:
	var c := [SUBOR_POSTUP, SUBOR_POSTUP_ZALOHA]
	if not argy.has("kapitola") and not argy.has("dedina") and not argy.has("test_postup_bez_kopie"):
		c.append(_postup_mimo())
	return c


func _nacitaj_postup() -> ConfigFile:
	var spolu := ConfigFile.new()
	var najdene := 0
	for c in _postup_cesty():
		var cesta := ULOZ.na_citanie(c)
		var cf := ConfigFile.new()
		if not FileAccess.file_exists(cesta) or cf.load(cesta) != OK or not cf.has_section("postup"):
			continue
		najdene += 1
		for kl in cf.get_section_keys("postup"):
			var v = ULOZ.postup(kl, cf.get_value("postup", kl))
			if v == null:
				continue   # pokazená položka: vezme sa z ďalšej kópie
			var mam = spolu.get_value("postup", kl) if spolu.has_section_key("postup", kl) else null
			if kl == "odomknute":
				v = max(int(v), int(mam) if mam != null else 0)
			elif kl == "hviezdy" and v is Dictionary:
				var hv: Dictionary = (mam if mam is Dictionary else {}).duplicate()
				for kk in v:
					hv[str(kk)] = max(int(hv.get(str(kk), 0)), int(v[kk]))
				v = hv
			elif kl == "dedina_videna":
				v = bool(v) or bool(mam if mam != null else false)
			elif mam != null:
				continue   # ostatné kľúče: prednosť má prvá (hlavná) kópia
			spolu.set_value("postup", kl, v)
	if najdene > 0:
		print("POSTUP načítaný z %d kópií, odomknuté %s" % [najdene, str(spolu.get_value("postup", "odomknute", 0))])
	_postup_zapisany = FileAccess.get_modified_time(SUBOR_POSTUP) if FileAccess.file_exists(SUBOR_POSTUP) else 0
	return spolu


## Hra spustená omylom dvakrát: druhé okno medzitým odomklo ďalšie kapitoly. Staršie okno ich svojím zápisom nesmie zmazať.
var _postup_zapisany := 0

func _prevezmi_z_druheho_okna() -> void:
	var cesta := ULOZ.na_citanie(SUBOR_POSTUP)
	if not FileAccess.file_exists(cesta) or FileAccess.get_modified_time(cesta) == _postup_zapisany:
		return
	var cf := ConfigFile.new()
	if cf.load(cesta) != OK or not cf.has_section("postup"):
		return
	var o = ULOZ.postup("odomknute", cf.get_value("postup", "odomknute", 0))
	if o != null and int(o) > int(_postup.get_value("postup", "odomknute", 0)):
		_postup.set_value("postup", "odomknute", int(o))
	var hv = ULOZ.postup("hviezdy", cf.get_value("postup", "hviezdy", {}))
	if hv is Dictionary:
		var moje: Dictionary = _postup.get_value("postup", "hviezdy", {}).duplicate()
		for kk in hv:
			moje[str(kk)] = max(int(moje.get(str(kk), 0)), int(hv[kk]))
		if not moje.is_empty():
			_postup.set_value("postup", "hviezdy", moje)


func _uloz_postup_vsade() -> void:
	_prevezmi_z_druheho_okna()
	var ok := false      # stačí jedna z kópií, pri štarte sa zlúčia
	for cesta in _postup_cesty():
		var dir: String = str(cesta).get_base_dir()
		if not DirAccess.dir_exists_absolute(dir):
			DirAccess.make_dir_recursive_absolute(dir)
		ok = ULOZ.zapis(_postup, cesta) or ok
	_zapisane("postup", ok)
	_postup_zapisany = FileAccess.get_modified_time(SUBOR_POSTUP)


func _zmaz_subor(cesta: String) -> void:
	if FileAccess.file_exists(cesta):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cesta) if cesta.begins_with("user://") else cesta)


## Test: postup prežije pokazený súbor, novú inštaláciu aj opakovanie kapitoly.
func _test_postup() -> void:
	var zle := []
	for c in _postup_cesty():
		_zmaz_subor(c)
	_postup = null
	zapis_postup("odomknute", 5)
	zapis_postup("hviezdy", {"0": 3, "1": 2, "4": 1})
	zapis_postup("hrdina", {"meno": "Test"})
	var f := FileAccess.open(SUBOR_POSTUP, FileAccess.WRITE)
	f.store_string("[postup]\nodomknute=?? pokazene")
	f.close()
	_postup = null
	if int(citaj_postup("odomknute", 0)) != 5:
		zle.append("pokazený hlavný súbor: odomknuté %s" % str(citaj_postup("odomknute", 0)))
	_zmaz_subor(SUBOR_POSTUP)
	_zmaz_subor(SUBOR_POSTUP_ZALOHA)
	_postup = null
	if int(citaj_postup("odomknute", 0)) != 5:
		zle.append("nová inštalácia: odomknuté %s" % str(citaj_postup("odomknute", 0)))
	if int(citaj_postup("hviezdy", {}).get("1", 0)) != 2:
		zle.append("nová inštalácia: hviezdy %s" % str(citaj_postup("hviezdy", {})))
	if str(citaj_postup("hrdina", {}).get("meno", "")) != "Test":
		zle.append("nová inštalácia: postava")
	zapis_postup("odomknute", 1)
	zapis_postup("hviezdy", {"0": 1, "2": 2})
	_postup = null
	if int(citaj_postup("odomknute", 0)) != 5:
		zle.append("opakovaná kapitola zmenšila postup: %s" % str(citaj_postup("odomknute", 0)))
	var hv: Dictionary = citaj_postup("hviezdy", {})
	if int(hv.get("0", 0)) != 3 or int(hv.get("2", 0)) != 2 or int(hv.get("4", 0)) != 1:
		zle.append("hviezdy po opakovaní: %s" % str(hv))
	for c in _postup_cesty():
		if not FileAccess.file_exists(c):
			zle.append("chýba kópia " + c)
		if FileAccess.file_exists(c + ".novy"):
			zle.append("ostal dočasný súbor " + c)
	for c in _postup_cesty():
		_zmaz_subor(c)
	print("TEST POSTUP ", "OK" if zle.is_empty() else str(zle))
	get_tree().quit()


func citaj_postup(kluc: String, predvolene = 0):
	if argy.has("skus_postup"):
		# skúška obrazoviek menu: N hotových kapitol bez zápisu do uloženej hry
		var hot_ := int(argy["skus_postup"])
		if kluc == "hviezdy":
			var hv_ := {}
			for j in hot_:
				hv_[str(j)] = [3, 2, 3, 1][j % 4]
			return hv_
		if kluc in ["odomknute", "posledna"]:
			return mini(hot_, hlavnych() - 1)
	if _postup == null:
		_postup = _nacitaj_postup()
	# predvolené null Godot berie ako „bez predvolenej hodnoty“ a pri chýbajúcom kľúči vypíše chybu
	if not _postup.has_section_key("postup", kluc):
		return predvolene
	var v = _postup.get_value("postup", kluc, predvolene)
	if not kapitoly.is_empty():      # viac kapitol, než hra má (súbor z inej verzie alebo pokazený)
		if kluc == "odomknute":
			return mini(int(v), hlavnych())
		if kluc == "posledna":
			return mini(int(v), hlavnych() - 1)
		if kluc == "hviezdy" and v is Dictionary:
			var h := {}
			for i in v:
				if int(i) < kapitoly.size():
					h[i] = v[i]
			return h
	return v.duplicate(true) if v is Dictionary or v is Array else v


func zapis_postup(kluc: String, hodnota) -> void:
	if _postup == null:
		_postup = _nacitaj_postup()
	# odomknuté kapitoly a hviezdy sa nikdy nezmenšia (opakovaná kapitola nič nezoberie)
	if kluc == "odomknute":
		hodnota = max(int(hodnota), int(_postup.get_value("postup", "odomknute", 0)))
	elif kluc == "hviezdy" and hodnota is Dictionary:
		var hv: Dictionary = _postup.get_value("postup", "hviezdy", {}).duplicate()
		for kk in hodnota:
			hv[str(kk)] = max(int(hv.get(str(kk), 0)), int(hodnota[kk]))
		hodnota = hv
	_postup.set_value("postup", kluc, hodnota)
	_uloz_postup_vsade()


## Uloženie sa zlúči do jedného zápisu na konci snímky.
var _over_n := 0


## Rozvádzač v miestnosti ukáže to, čo je naozaj osadené a zapojené.
func _panel_3d() -> void:
	if miestnost and is_instance_valid(miestnost) and el:
		miestnost.panel_moduly(mods, hlavny, el.panel_droty())


var _kroky_stavov = null      # skúška: každý stav, ktorým hráč prešiel


func _zapamataj_krok() -> void:
	if miestnost == null or hotovo or not v_kapitole or _spustam or not hrac:
		return
	var st := stav_slovnik()
	st["poz"] = [0, 1.8, 0]
	if st.has("porucha"):
		st["porucha"] = st["porucha"].merged({"cas": 0.0}, true)
	var tx := JSON.stringify(st)
	if _kroky_stavov.is_empty() or _kroky_stavov[-1] != tx:
		_kroky_stavov.append(tx)


func uloz() -> void:
	_panel_3d()
	if _kroky_stavov != null and not argy.has("krok_medzi"):
		_zapamataj_krok()
	if argy.has("over_stav") and miestnost:
		# test: každý uložený stav (po ceste cez JSON ako v súbore) musí prejsť kontrolou načítania
		_over_n += 1
		var st = JSON.parse_string(JSON.stringify(stav_slovnik()))
		if not platny_stav(st):
			var cesta := "user://neplatny_%d_%d.json" % [kap_i + 1, _over_n]
			var f := FileAccess.open(cesta, FileAccess.WRITE)
			f.store_string(JSON.stringify(st, " "))
			f.close()
			print("TEST STAV neplatný uložený stav! ", ProjectSettings.globalize_path(cesta))
	if _ulozit or (argy.has("kapitola") and not (siet and siet.zapnute())):
		return
	_ulozit = true
	_zapis_cakajuci.call_deferred()


func _zapis_cakajuci() -> void:
	if _ulozit:      # medzitým sa už zapísalo alebo hráč prácu zahodil
		_zapis_stav()


## Popis ističa, ktorý v dome už bol (Kuchyňa, Kotol…), po slovensky. Je v uloženej hre aj v spoločnom stave dvoch hráčov, a tí
## môžu mať každý iný jazyk – prekladá sa až pri zobrazení.
func _stitok_modulu(j: int) -> String:
	var di: Array = _kapitoly_zdroj[kap_i].get("din", [])
	return str(di[j].get("lbl", "")) if j >= 0 and j < di.size() else ""


func stav_slovnik() -> Dictionary:
	var otv: Array = []
	for id in miestnost.kontajnery:
		if miestnost.kontajnery[id]["otvoreny"]:
			otv.append(id)
	var st := {
		"v": 1, "i": kap_i, "inv": inv if _montuje == "" else inv.merged({_montuje: int(inv.get(_montuje, 0)) + 1}, true), "metre": metre, "ziskane": ziskane, "sel": sel, "hot": hot, "batoh": v_batohu.keys(),
		"zobrate": zobrate, "otvorene": otv, "namontovane": namontovane.keys(),
		"kable": kable.keys(), "allW": k["wires"], "tp": tp, "wg": wg, "wgid": wgid, "kryt": kryt, "odiz": odiz, "rt": rt, "bh": bh, "mods": mods, "hlavny": hlavny, "tv": tv, "okP": okP,
		"mpN": mpN, "mpPE": mpPE, "mz": mz, "vyp": vyp, "svieti": svieti, "zivoty": zivoty, "stat": stat,
		"zem": na_zemi, "zdv": zdvihnute,
		"poz": [hrac.global_position.x, hrac.global_position.z, hrac.yaw] if hrac else [0, 1.8, 0],
	}
	if not porucha.is_empty():
		st["porucha"] = porucha
	return st


func _zapis_stav() -> void:
	_ulozit = false
	if miestnost == null or k.is_empty() or v_dedine or (hotovo and not siet.zapnute()):
		return
	var st := stav_slovnik()
	if siet and siet.zapnute():
		siet.posli_stav(st)
		if hotovo or not siet.sam_dlho():
			return  # v hre s kamarátom sa rozohraná kapitola neukladá; keď kamarát odišiel, je to už len moja práca
	if siet and siet.obnovuje_sa() or dom_neukladat:
		return
	if _spustam or not v_kapitole or zivoty <= 0:
		# Okno sa dá zavrieť kedykoľvek. Kým sa kapitola stavia, ešte v nej nie je to, čo mal hráč hotové – prázdny začiatok by
		# prepísal jeho prácu. A prehratá alebo zahodená kapitola sa po zavretí z menu nesmie vrátiť.
		return
	st["cas"] = _cas_ulozenia()
	# cez dočasný súbor – pád hry počas zápisu nesmie pokaziť rozohranú kapitolu
	var subor := _subor_stavu(kap_i, not porucha.is_empty())
	if _dom_zo_spolocnej and _spolocny_subor != subor:
		if not _je_dalej(st, _citaj_stav(subor)):
			return
		_spolocny_subor = subor
	DirAccess.make_dir_recursive_absolute(STAVY)
	var ok: bool = ULOZ.zapis_text(JSON.stringify(st), subor)
	_zapisane("dom", ok)
	if ok:
		_rozohrane = null


## Keď sa nedá zapisovať (plný disk, zápis blokuje antivírus), hráč to musí vedieť: inak by hral ďalej a po vypnutí by
## o všetko prišiel. Hra to skúša znova sama a povie, keď sa už zas ukladá.
var _neulozene := {}            # čo sa naposledy nepodarilo zapísať
var _neulozene_znova := 0.0
var _neulozene_oznam := -1      # kedy to hráč videl naposledy (ms)


func _zapisane(co: String, ok: bool) -> void:
	if ok:
		_neulozene.erase(co)
		if _neulozene.is_empty() and _neulozene_oznam >= 0:
			_neulozene_oznam = -1
			ui.oznam_vsade(JZ.t("Hra sa už znova ukladá."), 3.0)
		return
	if _neulozene.is_empty():
		_neulozene_znova = 10.0
	_neulozene[co] = true
	if ui == null or ui.oznam_panel == null or (_neulozene_oznam >= 0 and Time.get_ticks_msec() - _neulozene_oznam < 60000):
		return
	_neulozene_oznam = Time.get_ticks_msec()
	ui.oznam_vsade(JZ.t("Hra sa nedá uložiť. Uvoľni miesto na disku alebo jej povoľ zápis v antivíruse. Dovtedy ju nevypínaj."), 9.0)


func _skus_zapisat_znova(dt: float) -> void:
	if _neulozene.is_empty() or _spustam:
		return
	_neulozene_znova -= dt
	if _neulozene_znova > 0.0:
		return
	_neulozene_znova = 10.0
	var co := _neulozene.keys()
	if "dom" in co:
		if v_kapitole and not v_dedine and not hotovo:
			_zapis_stav()
		else:
			_neulozene.erase("dom")      # z domu už hráč odišiel
	if "postup" in co:
		_uloz_postup_vsade()
	if "nastavenia" in co:
		uloz_nastavenia()


var dom_neukladat := false          # hráč odišiel z hry s kamarátom od rozrobeného domu
var _dom_zo_spolocnej := false      # tento dom sa začal v hre s kamarátom
var _spolocny_subor := ""           # sem sa z neho už ukladalo

## Dom zo spoločnej hry nesmie prepísať vlastnú rozrobenú prácu v tom istom dome, ak je v nej hráč ďalej.
func _je_dalej(st: Dictionary, vlastny) -> bool:
	if vlastny == null:
		return true
	if st.has("porucha") or vlastny.has("porucha"):      # iná porucha je iná práca
		return st.get("porucha", {}).get("n") == vlastny.get("porucha", {}).get("n") and int(st["i"]) == int(vlastny["i"])
	return siet.ZH.plocho(st).size() >= siet.ZH.plocho(vlastny).size()


var _cas_posledny := -1.0      # najnovšie uloženie na disku; -1 = ešte sa naň nepozrel

## Podľa času uloženia sa vyberá, na čom hráč robil naposledy. Hodiny počítača sa môžu vrátiť aj o roky (vybitá batéria
## na doske), nové uloženie je však vždy novšie než všetky doterajšie.
func _cas_ulozenia() -> float:
	if _cas_posledny < 0.0:
		_rozohrane = null
		rozohrana(0)      # (menu ich už zvyčajne prečítalo, pri hraní netreba)
	_cas_posledny = maxf(Time.get_unix_time_from_system(), _cas_posledny + 1.0)
	return _cas_posledny


static func _subor_stavu(i: int, je_porucha: bool) -> String:
	return STAVY + ("/porucha.json" if je_porucha else "/%d.json" % i)


## Zmaže uloženie toho, čo hráč práve robí (dokončené, začaté odznova alebo prehraté).
func zmaz_stav() -> void:
	if siet and siet.obnovuje_sa() and not hotovo:
		return      # je to spoločná hra, vlastná rozrobená kapitola ostáva
	if not (siet and siet.zapnute()):
		_ulozit = false      # (vo dvojici by sa tým zahodila posledná zmena, ktorú má ešte dostať kamarát)
	var subor := _subor_stavu(kap_i, not porucha.is_empty())
	_zmaz_subor(subor)
	_zmaz_subor(subor + ".novy")
	_rozohrane = null


## Zahodí rozrobenú prácu v jednej kapitole.
func zmaz_kapitolu(i: int) -> void:
	_zmaz_subor(_subor_stavu(i, false))
	_zmaz_subor(_subor_stavu(i, false) + ".novy")
	_rozohrane = null


## Preč so všetkým rozrobeným (skúšky).
func zmaz_stavy() -> void:
	_zmaz_subor(SUBOR_STAV)
	if DirAccess.dir_exists_absolute(STAVY):
		for s in DirAccess.get_files_at(STAVY):
			_zmaz_subor(STAVY.path_join(s))
	_rozohrane = null


## Uloženie rozohranej kapitoly; bez čísla to, na čom hráč robil naposledy (aj porucha).
func nacitaj_stav(i := -1):
	_prenes_stary_stav()
	if i >= 0:
		return _citaj_stav(_subor_stavu(i, false))
	var naj = null
	for s in _subory_stavov():
		var d = _citaj_stav(STAVY.path_join(s))
		if d != null and (naj == null or float(d.get("cas", 0.0)) > float(naj.get("cas", 0.0))):
			naj = d
	return naj


func rozohrana_porucha():
	_prenes_stary_stav()
	var d = _citaj_stav(_subor_stavu(0, true))
	return d if d != null and d.has("porucha") else null


var _rozohrane = null      # kapitola → true; null = treba sa pozrieť na disk

## Má hráč túto kapitolu rozrobenú?
func rozohrana(i: int) -> bool:
	if _rozohrane == null:
		_prenes_stary_stav()
		_rozohrane = {}
		_cas_posledny = maxf(_cas_posledny, 0.0)
		for s in _subory_stavov():
			var d = _citaj_stav(STAVY.path_join(s))
			if d != null:
				_cas_posledny = maxf(_cas_posledny, float(d.get("cas", 0.0)))
			if d != null and not d.has("porucha"):
				_rozohrane[int(d["i"])] = true
	return _rozohrane.has(i)


func _subory_stavov() -> Array:
	var o := {}
	if not DirAccess.dir_exists_absolute(STAVY):
		return []
	for s in DirAccess.get_files_at(STAVY):
		o[s.trim_suffix(".novy")] = true
	return o.keys().filter(func(x): return str(x).ends_with(".json"))


## Staršia verzia hry mala jediné uloženie: presunie sa na nové miesto, aby hráč o rozrobenú prácu neprišiel.
func _prenes_stary_stav() -> void:
	if not FileAccess.file_exists(SUBOR_STAV) and not FileAccess.file_exists(SUBOR_STAV + ".novy"):
		return
	var d = _citaj_stav(SUBOR_STAV)
	if d != null:
		var subor := _subor_stavu(int(d["i"]), d.has("porucha"))
		if not FileAccess.file_exists(subor):
			DirAccess.make_dir_recursive_absolute(STAVY)
			d["cas"] = d.get("cas", FileAccess.get_modified_time(SUBOR_STAV))
			if not ULOZ.zapis_text(JSON.stringify(d), subor):
				return      # plný disk: staré uloženie nechať na mieste
	_zmaz_subor(SUBOR_STAV)
	_zmaz_subor(SUBOR_STAV + ".novy")
	_rozohrane = null


func _citaj_stav(subor: String):
	if not FileAccess.file_exists(subor):
		subor += ".novy"      # počítač sa vypol presne medzi zmazaním starého a premenovaním nového uloženia
		if not FileAccess.file_exists(subor):
			return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(subor))
	# verzia musí byť číslo 1 (poškodený súbor môže mať namiesto nej text či zoznam)
	if not (d is Dictionary and (d.get("v") is int or d.get("v") is float) and float(d.get("v")) == 1.0):
		return null
	# poškodený alebo neúplný súbor radšej zahoď, než by hra spadla
	if not platny_stav(d):
		return null
	return d


## Kontrola tvaru uloženého alebo prijatého stavu. Poškodený stav radšej zahodiť,
## než aby sa kapitola načítala napoly a hráč v nej uviazol.
## Staršie verzie mohli do stavu zapísať aj prístroj z predošlej kapitoly (dokreslila sa jej zatvorená obrazovka).
## Taký stav je inak v poriadku: cudzie prístroje sa vyhodia, aby hráč o rozohranú kapitolu neprišiel.
func ocisti_stav(d) -> void:
	if not (d is Dictionary) or not (d.get("i") is int or d.get("i") is float) or int(d["i"]) < 0 or int(d["i"]) >= kapitoly.size():
		return
	var pozna := {"panel": true}
	for m in kapitoly[int(d["i"])].get("mounts", []):
		pozna[str(m["id"])] = true
	for slovnik in ["tp", "rt", "kryt", "wg"]:
		if d.get(slovnik) is Dictionary:
			for id in d[slovnik].keys():
				if not pozna.has(str(id)):
					d[slovnik].erase(id)
	if d.get("odiz") is Dictionary:
		for kl in d["odiz"].keys():
			if not pozna.has(str(kl).split("@")[0]):
				d["odiz"].erase(kl)


func platny_stav(d) -> bool:
	if not d is Dictionary:
		return false
	var cis := func(x): return x is int or x is float
	var txt := func(x): return x is String
	var slo := func(x): return x is Dictionary
	var pol := func(x): return x is Array
	var bul := func(x): return x is bool
	var vsetky := func(zbierka, test: Callable) -> bool:
		for x in (zbierka.values() if zbierka is Dictionary else zbierka):
			if not test.call(x):
				return false
		return true
	var povinne := {"i": cis, "inv": slo, "kable": pol, "metre": slo, "namontovane": pol, "otvorene": pol, "zobrate": pol, "ziskane": slo, "tp": slo, "mz": slo, "vyp": slo, "stat": slo, "zivoty": cis, "hlavny": bul, "tv": bul, "okP": bul, "mpN": bul, "mpPE": bul, "svieti": bul}
	var volitelne := {"cas": cis, "allW": pol, "batoh": pol, "bh": slo, "hot": pol, "kryt": slo, "mods": pol, "odiz": slo, "poz": pol, "rt": slo, "wg": slo, "wgid": cis, "zdv": pol, "zem": slo}
	for kl in povinne:
		if not d.has(kl) or not povinne[kl].call(d[kl]):
			return false
	for kl in volitelne:
		if d.has(kl) and not volitelne[kl].call(d[kl]):
			return false
	if d.get("sel") != null and not d["sel"] is String:
		return false
	if int(d["i"]) < 0 or int(d["i"]) >= kapitoly.size() or float(d["i"]) != floor(float(d["i"])):
		return false
	if not (vsetky.call(d["inv"], cis) and vsetky.call(d["metre"], cis) and vsetky.call(d["ziskane"], cis) and vsetky.call(d["zobrate"], cis) and vsetky.call(d["stat"], cis)):
		return false
	if not (vsetky.call(d["namontovane"], txt) and vsetky.call(d["otvorene"], txt) and vsetky.call(d["kable"], txt) and vsetky.call(d.get("batoh", []), txt) and vsetky.call(d.get("zdv", []), txt)):
		return false
	if not vsetky.call(d["tp"], func(x): return x is Dictionary and vsetky.call(x, txt)):
		return false
	if not vsetky.call(d.get("kryt", {}), func(x): return x is Dictionary and x.get("s") is Array and vsetky.call(x["s"], cis) and x.get("st") in ["on", "loose", "off"]):
		return false
	if not vsetky.call(d.get("wg", {}), func(x): return x is Array and vsetky.call(x, func(g): return g is Dictionary and g.get("id") is String and cis.call(g.get("n")))):
		return false
	if not vsetky.call(d.get("mods", []), func(m): return m is Dictionary and m.get("id") is String and EL.MT.has(str(m.get("t"))) and cis.call(m.get("slot")) and m.get("on") is bool and m.get("in") is Array and vsetky.call(m.get("in"), cis) \
			and m.get("nin", true) is bool and m.get("inv", false) is bool and m.get("lbl", "") is String and (m.get("pre") == null or m.get("pre") is String)):
		return false
	if not vsetky.call(d.get("zem", {}), func(q): return q is Dictionary and q.get("t") is String and cis.call(q.get("x")) and cis.call(q.get("z"))):
		return false
	# trasy žíl v kanáloch rozvádzača: prístroj → {žila: "L"/"R"}
	if not vsetky.call(d.get("rt", {}), func(x): return x is Dictionary and vsetky.call(x, txt)):
		return false
	if not vsetky.call(d.get("allW", []), func(w): return w is Array and w.size() >= 3 and w[0] is String and w[1] is String and w[2] is String):
		return false
	if d.has("poz") and not (d["poz"].size() == 3 and vsetky.call(d["poz"], cis)):
		return false
	# obsah musí sedieť s údajmi kapitoly (poškodený súbor či stav od kamaráta so staršou verziou):
	# neznámy prístroj, kábel či žila by inak zhodili výpočty obvodov a zoznam úloh
	var kd: Dictionary = kapitoly[int(d["i"])]
	var pristroje := {"panel": true}
	for m in kd.get("mounts", []):
		pristroje[str(m["id"])] = true
	var drotove: Array = d.get("allW", kd.get("wires", []))
	var kluce := {}
	for w in drotove:
		if not (pristroje.has(w[0]) and pristroje.has(w[1]) and EL.CORES.has(w[2]) and IT.has(w[2])):
			return false
		if w.size() > 3 and not (w[3] is Array and w[3].size() == EL.CORES[w[2]].size() and vsetky.call(w[3], func(r): return r is String and EL.ROLE.has(EL.zaklad(r)))):
			return false
		kluce[w[0] + "|" + w[1]] = true
	if not vsetky.call(d["kable"], func(x): return kluce.has(x)):
		return false
	if not vsetky.call(d["namontovane"], func(x): return pristroje.has(x)):
		return false
	for slovnik in ["tp", "rt", "kryt", "wg"]:
		for id in d.get(slovnik, {}):
			if not pristroje.has(id):
				return false
	if not (vsetky.call(d["vyp"], bul) and vsetky.call(d.get("odiz", {}), bul)):
		return false
	# svorky: v rozvádzači N, PE alebo „n:modul“ / „o:modul:číslo“, v krabici „w:svorka:otvor“
	for id in d["tp"]:
		for zila in d["tp"][id]:
			var cast: PackedStringArray = str(d["tp"][id][zila]).split(":")
			if cast[0] == "w" and (cast.size() < 2 or cast[1] == ""):
				return false
			if id == "panel" and not (cast[0] in ["N", "PE"] or (cast.size() >= 2 and cast[1] != "")):
				return false
	if not vsetky.call(d.get("hot", []), func(x): return x == null or x is String):
		return false
	return not d.has("porucha") or POR.platna(d["porucha"])


func _obnov_stav(st: Dictionary) -> void:
	zluc_stav(st)
	var p: Array = st.get("poz", [0, 1.8, 0])
	hrac.umiestni(Vector3(p[0], 0, p[1]), p[2])


## Spustenie kapitoly z obrazovky konca alebo pauzy. V hre s kamarátom ju spúšťa len ten,
## kto hru vytvoril, a kamarátovi ju hneď pošle (ako v pôvodnej hre).
func spusti_spolocne(i: int, s_dialogom := true) -> bool:
	if siet and siet.zapnute() and siet.druhy >= 2:
		if vybera_hostitel():
			return false
		siet.nastav_hru(i, false)
		await spusti(i, false)
		if kap_i != i or not v_kapitole or miestnost == null or _spustam:
			return false      # kým sa čakalo, začalo sa stavať už niečo iné
		siet.posli_start(i, {})
		return true
	return await vstup(i, s_dialogom)


## Domy pre dvojicu vyberá ten, kto hru vytvoril. Hosťovi to hra povie, nech sa spýta odkiaľkoľvek (menu, dvere v dedine).
func vybera_hostitel(je_porucha := false) -> bool:
	if not siet or not siet.zapnute() or siet.druhy < 2 or siet.som_hostitel:
		return false
	ui.oznam_vsade(JZ.t("Ďalšiu poruchu spúšťa ten, kto hru vytvoril.") if je_porucha else JZ.t("Ďalšiu kapitolu spúšťa ten, kto hru vytvoril."), 4.0)
	return true


## Texty z dát (príbeh, mená prístrojov a obvodov, predmety) v zvolenom jazyku.
## Mená kapitol ("name", "short") ostávajú po slovensky – podľa nich sa stavia výzdoba miestností;
## prekladajú sa až pri zobrazení.
func _preloz_data() -> void:
	kapitoly = _preloz(_kapitoly_zdroj, ["name", "short"])
	IT = _preloz(_texty_zdroj["IT"])
	CH = _preloz(_texty_zdroj["CH"])
	PROLOG = _preloz(_texty_zdroj["PROLOG"])


func _preloz(o, vynechaj: Array = []):
	if o is String:
		return JZ.t(o)
	if o is Array:
		var a: Array = []
		for x in o:
			a.append(_preloz(x, vynechaj))
		return a
	if o is Dictionary:
		var d := {}
		for kk in o:
			d[kk] = o[kk] if kk in vynechaj else _preloz(o[kk], vynechaj)
		return d
	return o


## Prepnutie jazyka počas hry: preložené dáta, mená v rozohranej kapitole, uloženie voľby.
## Spúšťač hry (Elektrikar.exe) si číta jazyk zo súboru, aby hovoril rovnakým jazykom ako hra.
func _jazyk_pre_spustac() -> void:
	var p := str(argy.get("jazyk_subor", ""))
	if p == "" or not p.get_file().begins_with("jazyk"):
		return
	if FileAccess.file_exists(p):
		var f0 := FileAccess.open(p, FileAccess.READ)
		if f0 and f0.get_as_text().strip_edges() == JZ.kod:
			return
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(JZ.kod)


func zmen_jazyk(kod: String) -> void:
	JZ.nastav(kod)
	nastavenia["jazyk"] = JZ.kod
	uloz_nastavenia()
	_jazyk_pre_spustac()
	_preloz_data()
	if not k.is_empty() and kap_i >= 0 and kap_i < kapitoly.size():
		var nove: Dictionary = kapitoly[kap_i]
		for kl in ["mounts", "circ", "cont", "din", "pterms", "decoys"]:
			var stare: Array = k.get(kl, [])
			var pre: Array = nove.get(kl, [])
			for i in stare.size():
				for j in pre.size():
					var x: Dictionary = stare[i]
					var y: Dictionary = pre[j]
					if (x["id"] == y.get("id")) if x.has("id") else i == j:      # svorky rozvádzača a nálezy meno nemajú, tie idú podľa poradia
						for pole in ["n", "msg", "sn", "lbl", "d"]:
							if y.get(pole) is String:
								x[pole] = y[pole]
		for kl in ["intro", "outro", "novinka", "tip"]:
			if nove.has(kl):
				k[kl] = nove[kl]
		if v_kapitole and not v_dedine and is_instance_valid(miestnost):
			for x in k.get("cont", []):
				if miestnost.kontajnery.has(x["id"]):
					miestnost.kontajnery[x["id"]]["msg"] = x.get("msg", "")      # prázdna debna či zásuvka
	if not porucha.is_empty() and v_kapitole and kap_i >= 0 and kap_i < kapitoly.size():
		POR.preloz(porucha, kapitoly[kap_i], kap_i)
	if ui:
		if v_kapitole and not v_dedine and k.has("name"):
			ui.nazov.text = _meno_izby()
		if ui.prve_kroky:
			ui.prve_kroky.preloz()
		for l in get_tree().get_nodes_in_group("prelozit"):      # tabule v dedine a na zastávke
			l.get_meta("preloz").call(l)
		ui.obnov()
		if v_dedine and ui.ciele_dediny:
			ui.ciele_dediny.obnov()


## Zvýšiť vždy, keď sa zmení, aké zapojenie hra uznáva (2: dva káble pod jeden istič, zamenené korešpondenčné žily) –
## dvaja kamaráti s rôznymi pravidlami sa inak rozídu bez varovania.
const PRAVIDLA := 2


func _otlacok_dat() -> String:
	var o: Array = []
	for kp in kapitoly:
		o.append([
			kp.get("items", []).map(func(x): return [x.get("t"), x.get("in")]),
			kp.get("mounts", []).map(func(x): return [x.get("id"), x.get("acc")]),
			kp.get("wires", []),
			kp.get("cont", []).map(func(x): return x.get("id")),
			kp.get("circ", []).map(func(x): return x.get("id")),
			kp.get("din", []), kp.get("panelMounts", []), kp.get("joins", []),
		])
	o.append(PRAVIDLA)
	return JSON.stringify(o).md5_text().substr(0, 10)


## Zmeny od kamaráta: použijú sa len ony, vlastná práca ostane nedotknutá. false = správa sa nedá použiť.
func zluc_zmeny(zmeny) -> bool:
	const ZH := preload("res://skripty/zhoda.gd")
	if miestnost == null or not ZH.platne(zmeny):
		return false
	var skuska := stav_slovnik().duplicate(true)
	ZH.pouzi(skuska, zmeny)
	_len_platne_kable(skuska)
	if not platny_stav(skuska):
		return false
	var st := stav_slovnik()          # slovníky zapojenia sú živé, menia sa na mieste
	for x in ["zobrate", "zdv", "zem", "allW"]:
		st[x] = st[x].duplicate(true)  # tieto si zlúčenie porovnáva s tým, čo je v miestnosti
	ZH.pouzi(st, zmeny)
	_len_platne_kable(st)
	zluc_stav(st)
	return true


## Obaja naraz ťahali kábel a zapojenie do série tým zmenili každý inak: platí len to, čo je v spoločnej schéme.
static func _len_platne_kable(st: Dictionary) -> void:
	var su := {}
	for w in st["allW"]:
		if w is Array and w.size() > 1:
			su[str(w[0]) + "|" + str(w[1])] = true
	st["kable"] = st["kable"].filter(func(x): return su.has(x))


var neodoslane_kable: Array = []      # moje káble, o ktorých kamarát ešte nevie (pozri siet._stav_od_kamarata)


## Kábel, ktorý po kamarátovej zmene do schémy už nepatrí: zmizne zo steny a metre sa vrátia tomu, kto ho natiahol.
func _zrus_kabel(kl: String) -> void:
	kable.erase(kl)
	if _kabel_uzly.has(kl):
		if is_instance_valid(_kabel_uzly[kl]):
			_kabel_uzly[kl].queue_free()
		_kabel_uzly.erase(kl)
	if K.styl(k) == "drazka":
		_obnov_drazky()
	for d in tp:
		for z in tp[d].keys():
			if str(z).begins_with(kl + "#"):
				tp[d].erase(z)
				if rt.has(d):
					rt[d].erase(z)
	for d in odiz.keys():
		if str(d).ends_with("@" + kl):
			odiz.erase(d)
	if _moje_kable.has(kl):
		var c: Array = _moje_kable[kl]
		_moje_kable.erase(kl)
		if inv.get(c[0], 0) > 0:
			metre[c[0]] = metre.get(c[0], 0.0) + float(c[1])
		stat["kabel"] = maxf(0.0, float(stat["kabel"]) - float(c[1]))
		ui.oznam(JZ.t("Kamarát práve natiahol iný kábel. Tvoj máš späť na kotúči."), 4.0)


## Dvaja naraz: dve žily v tej istej dierke alebo dva ističe na tom istom mieste. Pravidlo pre žily je u oboch rovnaké,
## preto každý spraví to isté a netreba to posielať. Vráti kľúče žíl, ktoré prišli o miesto (pozri zhoda.gd).
func uprac_po_zluceni() -> Array:
	var prec: Array = []
	for d in tp:
		var cap := {}
		for s in el.svorky(d):
			cap[s["id"]] = int(s.get("cap", 1))
		var plne := {}
		var ks: Array = tp[d].keys()
		ks.sort()
		for kk in ks:
			var sv = tp[d][kk]
			plne[sv] = int(plne.get(sv, 0)) + 1
			if cap.has(sv) and plne[sv] > maxi(cap[sv], el.kapacita(d, str(sv), kk) if d == "panel" else 1):
				tp[d].erase(kk)
				prec.append("tp\t%s\t%s" % [d, kk])
				if rt.has(d) and rt[d].has(kk):
					rt[d].erase(kk)
					prec.append("rt\t%s\t%s" % [d, kk])
	# môj čerstvo osadený istič na mieste, kde ho má už hostiteľ, sa mi vráti do tácky
	if not siet.som_hostitel:
		for m in mods.duplicate():
			if m["t"] == "main" or not str(m["id"]).ends_with("g"):
				continue
			for q in mods:
				if q != m and int(m["slot"]) < int(q["slot"]) + EL.MT[q["t"]]["w"] and int(q["slot"]) < int(m["slot"]) + EL.MT[m["t"]]["w"]:
					el.vyber(m)
					ui.oznam(JZ.t("Na to miesto dal istič kamarát. Tvoj máš späť v tácke."), 4.0)
					uloz()
					if ui.obr.visible:
						ui.obr.zmena_zvonka(["mods"])
					break
	if not prec.is_empty() and ui.obr.visible:
		ui.obr.zmena_zvonka(prec)
	return prec


## Zlúči uložený alebo prijatý stav do práve postavenej kapitoly (bez jej prestavby).
func zluc_stav(st: Dictionary) -> void:
	const ZH := preload("res://skripty/zhoda.gd")
	var pred := ZH.plocho(stav_slovnik())
	var allw = st.get("allW")
	if allw is Array and allw.size() == k["wires"].size():
		k["wires"].clear()
		for w in allw:
			k["wires"].append(w.duplicate())
		if siet != null and siet.aplikujem:
			for kl in kable.keys():
				if not kl in neodoslane_kable and not k["wires"].any(func(w): return w[0] + "|" + w[1] == kl):
					_zrus_kabel(kl)
	var zob: Array = st["zobrate"].map(func(x): return int(x))
	for c in klik.duplicate():
		if c["druh"] == "predmet" and int(c["uzol"].get_meta("info")["idx"]) in zob:
			klik.erase(c)
			c["uzol"].queue_free()
	for id in st["otvorene"]:
		if not miestnost.kontajnery.has(id):
			continue   # debna zo staršej verzie kapitoly
		var c: Dictionary = miestnost.kontajnery[id]
		if c["otvoreny"]:
			continue
		c["otvoreny"] = true
		match c["druh"]:
			"crate":
				c["veko"].rotation.x = -1.62
			"tool":
				c["veko"].rotation.x = -1.22
			_:
				c["veko"].position.z = 0.38
		var o = c["predmet"]
		if o and is_instance_valid(o):
			var info: Dictionary = o.get_meta("info")
			if int(info["idx"]) in zob:
				o.queue_free()
				c["predmet"] = null
			else:
				o.visible = true
				klik.append({"uzol": o, "druh": "predmet", "t": info["t"], "extra": info.get("extra")})
	for c in miestnost.kontajnery.values():
		var o = c["predmet"]
		if o and is_instance_valid(o) and int(o.get_meta("info")["idx"]) in zob:
			for x in klik.duplicate():
				if x["uzol"] == o:
					klik.erase(x)
			o.queue_free()
			c["predmet"] = null
	for x in zob:
		if not x in zobrate:
			zobrate.append(x)
	_zluc_zem(st)
	var zo_siete: bool = siet != null and siet.aplikujem
	if zo_siete:
		# v hre s kamarátom má každý vlastný inventár, nájdený materiál sa počíta obom
		_prepocitaj_ziskane()
	else:
		# neznáme veci (zo staršej verzie hry) vynechaj
		inv = {}
		for x in st["inv"]:
			if IT.has(x):
				inv[x] = int(st["inv"][x])
		metre = {}
		for x in st["metre"]:
			if IT.has(x):
				metre[x] = float(st["metre"][x])
		ziskane = {}
		for x in st["ziskane"]:
			if IT.has(x):
				ziskane[x] = int(st["ziskane"][x])
		# uloženie zo staršej verzie, v ktorej skúšačka od 2. kapitoly chýbala
		if kap_i > 0 and not inv.has("tester"):
			inv["tester"] = 1
	if not zo_siete and st.get("hot") is Array and st["hot"].size() == HOT_N:
		hot = st["hot"].map(func(x): return x if x != null and IT.has(x) else null)
		v_batohu = {}
		for t in st.get("batoh", []):
			v_batohu[t] = true
	if sel != null and not inv.has(sel):
		sel = null
	if sel == null and st.get("sel") != null and inv.has(st["sel"]) and not siet.zapnute():
		sel = st["sel"]
	for m in k["mounts"]:
		if m["id"] in st["namontovane"] and not namontovane.has(m["id"]):
			for c in klik.duplicate():
				if c["druh"] == "miesto" and c["m"]["id"] == m["id"]:
					klik.erase(c)
					_osad(m, c["uzol"])
	for kl in st["kable"]:
		if kable.has(kl):
			continue
		var w = null
		for x in k["wires"]:
			if x[0] + "|" + x[1] == kl:
				w = x
		if w and svorky.has(w[0]) and svorky.has(w[1]):
			_poloz_kabel(kl, K.najlepsia_trasa(svorky[w[0]], svorky[w[1]], k, kable.values()), w[2])
	tp = st["tp"]
	wg = st.get("wg", {})
	wgid = int(st.get("wgid", 0))
	# staré pevné svorky krabice (A–F) už neplatia
	for d in tp:
		if el.pristroj(d) == "box":
			for kk in tp[d].keys():
				var v := str(tp[d][kk])
				if v != "X" and not v.begins_with("w:"):
					tp[d].erase(kk)
	kryt = st.get("kryt", {})
	for x in kryt:
		kryt[x]["s"] = kryt[x]["s"].map(func(v): return int(v))
		if not zo_siete:
			preload("res://skripty/zapojenie_kresba.gd").vrat_skrutky(kryt[x])
	odiz = st.get("odiz", {})
	rt = st.get("rt", {})
	bh = st.get("bh", {})
	# Uložený zoznam prístrojov ber len ak je úplný – prázdny (zo staršej verzie)
	# by z rozvádzača zmazal hlavný vypínač aj ističe kapitoly.
	var ulozene: Array = st.get("mods", [])
	var ids: Array = ulozene.map(func(m): return str(m.get("id", "")))
	var uplne: bool = "main" in ids
	for m in mods:
		if not m.get("inv", false) and not str(m["id"]) in ids:
			uplne = false
	if uplne:
		mods = ulozene
	for m in mods:
		m["slot"] = int(m["slot"])
		m["in"] = m["in"].map(func(x): return int(x))
		if str(m["id"]).begins_with("p") and str(m["id"]).substr(1).is_valid_int():
			m["lbl"] = _stitok_modulu(int(str(m["id"]).substr(1)))      # staršie uloženie ho malo v jazyku, v ktorom vzniklo
	hlavny = st["hlavny"]
	tv = st["tv"]
	okP = st["okP"]
	mpN = st["mpN"]
	mpPE = st["mpPE"]
	mz = st["mz"]
	vyp = st["vyp"]
	svieti = st["svieti"]
	if st.has("zivoty") and not siet.zapnute():
		zivoty = clampi(int(st["zivoty"]), 1, 3)
		stat = st["stat"]
	ui.obnov_zivoty()
	miestnost.panel_stav(hlavny)
	_panel_3d()
	_aktualizuj_svetla()
	ui.obnov()
	if ui.obr.visible:
		ui.obr.zmena_zvonka(ZH.rozdiel(pred, ZH.plocho(stav_slovnik())).map(func(z): return z[0]))
	_skontroluj_koniec()


## Nájdený materiál podľa zobratých vecí (obaja hráči), skúšačka podľa vlastného inventára.
func _prepocitaj_ziskane() -> void:
	var r := {}
	var it: Array = k.get("items", [])
	for x in zobrate:
		var i := int(x)
		if i >= 0 and i < it.size() and not it[i].get("extra"):
			r[it[i]["t"]] = r.get(it[i]["t"], 0) + 1
	if inv.get("tester", 0) > 0 or ziskane.get("tester", 0) > 0:
		r["tester"] = max(r.get("tester", 0), 1)
	ziskane = r


func zabudni_na_zemi(id: Array) -> void:
	_zluc_zem({"zdv": id})


## Hostiteľ sa vrátil a svoje veci má stále pri sebe: čo po ňom ležalo na zemi, zmizne. Čo som si z toho medzitým zobral,
## odovzdám – inak by tá istá vec bola v dome dvakrát.
func vrat_kamaratovi(veci: Dictionary) -> Array:
	var pouzite: Array = []
	for id in veci:
		if not id in zdvihnute:
			continue
		var t := str(veci[id]["t"])
		if int(inv.get(t, 0)) > 0:
			var ex = veci[id].get("extra")
			inv[t] = int(inv[t]) - 1
			if ex is Dictionary and ex.has("m"):
				metre[t] = maxf(0.0, float(metre.get(t, 0.0)) - float(ex["m"]))
			if int(inv[t]) <= 0:
				inv.erase(t)
				metre.erase(t)
				if sel == t:
					sel = null
					caka = null
		else:
			var nasla := false
			for ine in na_zemi.keys():      # zase som ju položil inam
				if not veci.has(ine) and str(na_zemi[ine]["t"]) == t:
					zabudni_na_zemi([ine])
					nasla = true
					break
			if not nasla:
				pouzite.append(t)      # už som ju namontoval
	zabudni_na_zemi(veci.keys())
	sync_hot()
	ui.obnov()
	uloz()
	return pouzite


## Kým mi vypadol internet, kamarát použil veci, ktoré mám v batohu: druhý raz v dome nie sú.
func pouzil_kamarat(veci: Dictionary) -> void:
	for t in veci:
		if not (t is String and IT.has(t)) or not (veci[t] is int or veci[t] is float) or not is_finite(float(veci[t])):
			continue
		var ostane := int(inv.get(t, 0)) - maxi(0, int(veci[t]))
		if ostane > 0:
			inv[t] = ostane
		elif inv.has(t):
			inv.erase(t)
			metre.erase(t)
			if sel == t:
				sel = null
				caka = null
	sync_hot()
	ui.obnov()


## Vyhodené veci: zlúči zoznam vecí na zemi a zdvihnutých (od kamaráta alebo z uloženia).
func _zluc_zem(st: Dictionary) -> void:
	for id in st.get("zdv", []):
		if id in zdvihnute:
			continue
		zdvihnute.append(id)
		na_zemi.erase(id)
		for c in klik.duplicate():
			if c["druh"] == "predmet" and c["uzol"].get_meta("info").get("zem", "") == id:
				klik.erase(c)
				c["uzol"].queue_free()
	var zem: Dictionary = st.get("zem", {})
	for id in zem:
		if na_zemi.has(id) or id in zdvihnute:
			continue
		var q: Dictionary = zem[id]
		if not IT.has(str(q["t"])):
			continue
		_poloz_na_zem(str(q["t"]), float(q["x"]), float(q["z"]), q.get("extra"), id)


func _poloz_na_zem(t: String, x: float, z: float, extra, id: String) -> void:
	na_zemi[id] = {"t": t, "x": x, "z": z, "extra": extra}
	var o := P.vytvor(t, IT)
	miestnost.add_child(o)
	o.position = Vector3(x, 0, z)
	o.rotation.y = randf() * TAU
	var spodok := _obrys_spocitaj(o).position.y
	if spodok < -0.004:
		o.position.y -= spodok      # bojler má vývody pod dnom: nesmie byť zapustený v podlahe
	_tien_pod(o)
	o.set_meta("info", {"t": t, "extra": extra, "idx": -1, "zem": id})
	klik.append({"uzol": o, "druh": "predmet", "t": t, "extra": extra})


func _nove_id_zem() -> String:
	_id_zem += 1
	var kto := "s"
	if siet and siet.zapnute():
		kto = "h" if siet.som_hostitel else "g"
	return "%s%d_%d" % [kto, _id_zem, Time.get_ticks_msec() % 1000000]


## Vyhodí vybranú vec (alebo zadanú) na zem pred hráča.
func vyhod(t = null) -> void:
	if t == null:
		t = sel
	if t == null:
		ui.oznam(JZ.t("V ruke nič nemáš."), 2.0)
		return
	if t == "tester":
		ui.oznam(JZ.t("Skúšačku si nechaj – bez nej na vodiče nesiahaj."), 3.0)
		return
	if caka != null and t == sel:
		ui.oznam(JZ.t("Najprv dokonči ťahanie kábla alebo ho zruš."), 3.0)
		return
	if inv.get(t, 0) <= 0:
		return
	var extra := {"drop": 1}
	if IT[t].get("cable", 0):
		var m: float = snappedf(metre.get(t, 0.0) / inv[t], 0.01)
		extra["m"] = m
		metre[t] = max(0.0, metre.get(t, 0.0) - m)
	inv[t] -= 1
	if inv[t] <= 0:
		inv.erase(t)
		metre.erase(t)
		if sel == t:
			sel = null
	var p := _miesto_na_zem(t, hrac.global_position, hrac.yaw)
	_poloz_na_zem(t, p.x, p.z, extra, _nove_id_zem())
	zv.hraj("zober", -10.0, 0.7)
	ui.oznam(JZ.t("Vyhodené na zem: %s. Zdvihneš ho späť klávesom %s.") % [IT[t]["n"], Klavesy.nazov("pouzit")], 3.0)
	uloz()
	ui.obnov()


## Polomer a výška veci, keď stojí na zemi (kvôli natočeniu sa počíta uhlopriečka).
var _rozmery_veci := {}

func _rozmer_veci(t: String) -> Vector2:
	if not _rozmery_veci.has(t):
		var o := P.vytvor(t, IT)
		miestnost.add_child(o)
		o.position = Vector3(0, -50, 0)
		var bb := _obrys_spocitaj(o)
		miestnost.remove_child(o)
		o.free()
		# od osi, okolo ktorej sa natočí (motor ju nemá v strede)
		_rozmery_veci[t] = Vector2(Vector2(maxf(-bb.position.x, bb.end.x), maxf(-bb.position.z, bb.end.z)).length(), bb.size.y)
	return _rozmery_veci[t]


## Čo už leží na zemi (aj nepoužiteľné nálezy): stred a polomer.
func _co_lezi() -> Array:
	var von: Array = []
	for c in klik:
		if not c["druh"] in ["predmet", "navnada"] or not is_instance_valid(c["uzol"]) or c["uzol"].is_queued_for_deletion():
			continue
		var bb := _obrys_spocitaj(c["uzol"])
		if bb.position.y > 0.3:
			continue      # na stole alebo na poličke
		var st := bb.get_center()
		var info: Dictionary = c["uzol"].get_meta("info", {})
		if info.has("t") and IT.has(str(info["t"])):
			von.append([Vector2(st.x, st.z), _rozmer_veci(str(info["t"])).x])
		else:
			von.append([Vector2(st.x, st.z), maxf(bb.size.x, bb.size.z) * 0.5])
	return von


## Voľné miesto na zemi okolo bodu, kde hráč (alebo kamarát) stojí: nie v nábytku, za stenou ani v inej veci a len tam,
## kam odtiaľ vidno a dočiahne – aby sa každá vec dala zdvihnúť. Najprv pred ním, potom čoraz viac dokola.
func _miesto_na_zem(t: String, hp: Vector3, yaw: float) -> Vector3:
	var ss := get_viewport().get_world_3d().direct_space_state
	var rozmer := _rozmer_veci(t)
	var pol := maxf(rozmer.x, 0.1)
	var q := PhysicsShapeQueryParameters3D.new()
	var valec := CylinderShape3D.new()
	valec.radius = pol + 0.02
	valec.height = maxf(rozmer.y, 0.2)
	q.shape = valec
	q.exclude = [hrac.get_rid()]
	var vonku: bool = k.get("env") == "garden"
	var lezi := _co_lezi()
	var oko := Vector3(hp.x, hp.y + 1.5, hp.z)
	var nudza := Vector3.INF      # keď už nikde nie je celkom voľno: mimo nábytku a čo najďalej od ostatných vecí
	var naj := -INF
	for r in [0.75, 0.95, 0.55, 1.15, 0.4, 1.35, 1.55, 1.75]:
		for da in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4, 1.8, -1.8, 2.2, -2.2, 2.65, -2.65, PI]:
			var a: float = yaw + da
			var p := Vector3(hp.x - sin(a) * r, 0, hp.z - cos(a) * r)
			if not vonku and (absf(p.x) > Miestnost.W - pol - 0.05 or p.z < -Miestnost.D + pol + 0.05 or p.z > Miestnost.D - pol - 0.05):
				continue
			q.transform = Transform3D(Basis(), Vector3(p.x, valec.height * 0.5 + 0.03, p.z))
			if not ss.intersect_shape(q, 1).is_empty():
				continue
			var luc := PhysicsRayQueryParameters3D.create(oko, Vector3(p.x, minf(rozmer.y * 0.5, 0.3) + 0.03, p.z), 0xFFFFFFFF, [hrac.get_rid()])
			if not ss.intersect_ray(luc).is_empty():
				continue
			var m := Vector2(p.x, p.z)
			var medzera := INF
			for x in lezi:
				medzera = minf(medzera, m.distance_to(x[0]) - pol - x[1])
			if medzera >= 0.0:
				return p
			if medzera > naj:
				naj = medzera
				nudza = p
	return nudza if nudza != Vector3.INF else Vector3(hp.x, 0, hp.z)   # nikde inde: pod nohy


## Kamarát sa odpojil: jeho veci ostanú ležať tam, kde stál (skúšačku si nechá).
func kamarat_odisiel(jeho_inv: Dictionary, jeho_metre: Dictionary, kde: Vector3) -> Dictionary:
	var nechaj := {}
	if miestnost == null:
		return nechaj
	var n := 0
	# najprv veľké veci (sporák, bojler), kým je okolo miesto
	var poradie: Array = jeho_inv.keys().filter(func(t): return IT.has(t))
	poradie.sort_custom(func(a, b): return _rozmer_veci(a).x > _rozmer_veci(b).x)
	for t in poradie:
		var pocet := int(jeho_inv[t])
		if pocet <= 0:
			continue
		if t == "tester":
			nechaj[t] = pocet
			continue
		var na_kus = null
		if IT[t].get("cable", 0):
			na_kus = snappedf(float(jeho_metre.get(t, 0.0)) / pocet, 0.01)
		for j in pocet:
			n += 1
			var p := _miesto_na_zem(t, kde, n * 2.4)
			var ex := {"drop": 1}
			if na_kus != null:
				ex["m"] = na_kus
			_poloz_na_zem(t, p.x, p.z, ex, _nove_id_zem())
	if n > 0:
		_oznam_neskor(1.2, JZ.t("Veci, ktoré mal kamarát pri sebe, ostali ležať na zemi."), 4.0)
		uloz()
		ui.obnov()
	return nechaj


## Po opätovnom pripojení dostane hráč späť to, čo si mal nechať (skúšačku).
func vrat_veci(nechaj: Dictionary) -> void:
	var cis := func(x) -> bool: return (x is int or x is float) and is_finite(float(x))
	if nechaj.has("_batoh"):
		# krátky výpadok spojenia: celý batoh späť
		var b = nechaj["_batoh"]
		if not b is Dictionary:
			return
		var bi = b.get("inv", {})
		var bm = b.get("metre", {})
		for t in (bi if bi is Dictionary else {}):
			if IT.has(t) and cis.call(bi[t]) and int(bi[t]) > 0:
				inv[t] = inv.get(t, 0) + int(bi[t]) if t != "tester" else 1      # skúšačku má každý len jednu
				ziskane[t] = max(ziskane.get(t, 0), 1)
		for t in (bm if bm is Dictionary else {}):
			if IT.has(t) and cis.call(bm[t]) and float(bm[t]) > 0.0:
				metre[t] = metre.get(t, 0.0) + float(bm[t])
		ui.oznam(JZ.t("Spojenie je späť – veci máš stále pri sebe."), 3.5)
		ui.obnov()
		uloz()
		return
	var nieco := false
	for t in nechaj:
		if not IT.has(t) or not cis.call(nechaj[t]) or int(nechaj[t]) <= 0:
			continue
		nieco = true
		inv[t] = inv.get(t, 0) + int(nechaj[t]) if t != "tester" else 1
		ziskane[t] = max(ziskane.get(t, 0), 1)
		for c in miestnost.kontajnery.values():
			var o = c["predmet"]
			if o and is_instance_valid(o) and o.get_meta("info")["t"] == t:
				for x in klik.duplicate():
					if x["uzol"] == o:
						klik.erase(x)
				o.queue_free()
				c["predmet"] = null
	if nieco:
		ui.oznam(JZ.t("Skúšačku máš stále pri sebe."), 3.5)
		ui.obnov()


func _exit_tree() -> void:
	Miestnost.Z.zastav()   # vlákna na pozadí dokončia rozrobené


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_zapis_stav()
		if _uloz_caka:
			uloz_nastavenia()
	if what == NOTIFICATION_PREDELETE and argy.has("over_stav"):
		print("TEST STAV overených uložení: ", _over_n)



## Pozadie hlavného menu: posledná kapitola v tme, kamera pomaly obchádza miestnosť.
func pozadie_menu() -> void:
	_zahod_dedinu_vopred()
	_vopred_menu = false
	v_kapitole = false
	if v_dedine and miestnost:
		miestnost.queue_free()
		klik = []      # nič z nej už nie je klikateľné, ani kým sa stavia nová
		ciel = null
		miestnost = null
	v_dedine = false
	if hrac:
		hrac.aktivny = false
	# za menu je titulný obraz (rozhranie.titul) – 3D scéna sa pre menu nestavia, hra nabehne skôr
	zv.dazd_vypni()
	zv.vietor_zapni(-20.0)
	zv.stlm_hudbu(false)      # reproduktor z kultúrneho domu v menu nehrá, vráti sa hudba hry
	vykon.zaznac()


## Kým je na obrazovke titulný obraz, 3D sa vôbec nekreslí – menu nezaťažuje grafickú kartu.
func _menu_pohyb(_dt: float) -> void:
	var vp := get_viewport()
	var len_menu: bool = ui != null and ui.menu.visible and ui.titul.visible
	if argy.has("bez_3d"):
		len_menu = true   # snímky obrazoviek bez čakania na 3D (vývoj)
	if _nacitava:
		len_menu = true   # za načítacou obrazovkou netreba nič kresliť
	if _zahrieva:
		len_menu = false
	if ui != null and ui.obr != null and ui.obr.zakryva_vsetko():
		len_menu = true   # zapájanie a meranie sú cez celú obrazovku: izbu za nimi nevidno
	if vp.disable_3d != len_menu:
		vp.disable_3d = len_menu
	# v hlavnom menu nepočuť spotrebiče a sliepky z domu, z ktorého hráč odišiel (v pauze áno)
	var pocuje: bool = v_kapitole or v_dedine or ui == null or not ui.menu.visible
	if vp.audio_listener_enable_3d != pocuje:
		vp.audio_listener_enable_3d = pocuje


## Skúška: koľko rôznych shaderov scéna naozaj potrebuje. Každá kombinácia vlastností materiálu
## (a formátu siete) sa na grafickej karte prekladá zvlášť – menej druhov = rýchlejší štart kapitoly.
func _mat_audit() -> void:
	var druhy := {}
	var spojenia := {}
	var vsetky := {}
	for mi in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var zoz: Array = []
		var siet3: Mesh = mi.mesh if mi is MeshInstance3D else (mi.multimesh.mesh if mi is MultiMeshInstance3D and mi.multimesh else null)
		if siet3 == null:
			continue
		for i in siet3.get_surface_count():
			var mm: Material = mi.material_override
			if mm == null and mi is MeshInstance3D:
				mm = mi.get_active_material(i)
			if mm == null:
				mm = siet3.surface_get_material(i)
			var fmt := 0
			if siet3 is ArrayMesh:
				fmt = siet3.surface_get_format(i) & 0x1fff
			zoz.append([mm, fmt])
		for z in zoz:
			var mm = z[0]
			if mm == null:
				continue
			vsetky[mm.get_instance_id()] = true
			var kl := ""
			if mm is ShaderMaterial:
				kl = "SH " + str(mm.shader.resource_path if mm.shader else "?")
			elif mm is BaseMaterial3D:
				var c := PackedStringArray()
				for v in ["texture_filter", "depth_draw_mode", "transparency", "cull_mode", "blend_mode", "shading_mode", "diffuse_mode", "specular_mode", "billboard_mode", "emission_operator", "alpha_antialiasing_mode", "distance_fade_mode", "detail_blend_mode"]:
					if int(mm.get(v)) != int(_mat_predvolene(v)):
						c.append("%s=%s" % [v, mm.get(v)])
				for v in ["emission_enabled", "normal_enabled", "rim_enabled", "clearcoat_enabled", "anisotropy_enabled", "ao_enabled", "heightmap_enabled", "subsurf_scatter_enabled", "backlight_enabled", "refraction_enabled", "detail_enabled", "uv1_triplanar", "uv1_world_triplanar", "uv2_triplanar", "vertex_color_use_as_albedo", "vertex_color_is_srgb", "grow", "proximity_fade_enabled", "no_depth_test", "disable_receive_shadows", "disable_ambient_light", "texture_repeat", "ao_on_uv2", "fixed_size"]:
					if bool(mm.get(v)) != bool(_mat_predvolene(v)):
						c.append(v)
				kl = " ".join(c)
			druhy[kl] = druhy.get(kl, 0) + 1
			spojenia["%s|%x" % [kl, z[1]]] = 1
	var zoznam := druhy.keys()
	zoznam.sort_custom(func(a, b): return druhy[a] < druhy[b])
	print("AUDIT materiálov=%d druhov shaderov=%d s formátom siete=%d" % [vsetky.size(), druhy.size(), spojenia.size()])
	for kl in zoznam:
		print("AUDIT %5d  %s" % [druhy[kl], kl])


var _predv_mat: StandardMaterial3D

func _mat_predvolene(v: String):
	if _predv_mat == null:
		_predv_mat = StandardMaterial3D.new()
	return _predv_mat.get(v)


## Kde v miestnosti je vec, ktorú hráč nemá pri sebe: leží na očiach, alebo je v nádobe. Prázdne pole = nikde.
func _kde_je(t: String) -> Array:
	for c in klik:
		if c["druh"] == "predmet" and c["t"] == t and is_instance_valid(c["uzol"]):
			return [JZ.t("Chýba %s. Tu je.") % IT[t]["n"], [c["uzol"].global_position]]
	for naozaj in [true, false]:      # najprv potrebné kusy, náhradné až potom
		for pi in k.get("items", []).size():
			var it: Dictionary = k["items"][pi]
			if it["t"] == t and it.has("in") and bool(it.get("extra", false)) != naozaj and not (pi in zobrate) and miestnost.kontajnery.has(it["in"]):
				var kc: Dictionary = miestnost.kontajnery[it["in"]]
				return [JZ.t("Tu ťa čaká: %s.") % IT[t]["n"] if kc["otvoreny"] else JZ.t("Skús sa pozrieť sem. Chýba ešte %s.") % IT[t]["n"], [kc["g"].global_position]]
	return []


## Čo ešte treba namontovať, osadiť a natiahnuť: druh → koľko kusov.
func _este_treba() -> Dictionary:
	var von := {}
	for m in k.get("mounts", []):
		if not namontovane.has(m["id"]):
			von[m["acc"]] = int(von.get(m["acc"], 0)) + 1
	var osad: Array = mods.filter(func(m): return m.get("inv", false)).map(func(m): return m["t"])
	for x in k.get("panelMounts", []):
		var i := osad.find(EL.I2M[x])
		if i >= 0:
			osad.remove_at(i)
		else:
			von[x] = int(von.get(x, 0)) + 1
	for w in k.get("wires", []):
		if not kable.has(w[0] + "|" + w[1]):
			von[w[2]] = 1
	if el.zariadenia().any(func(d): return el.pristroj(d) == "box" and not el.hotove(d)):
		von["wago"] = 1
	return von


## Vo dvojici má každý vlastný batoh: toto ja nemám a kamarát áno.
func _ma_kamarat(t: String) -> bool:
	return siet != null and siet.zapnute() and siet.druhy >= 2 and int(inv.get(t, 0)) <= 0 and _montuje != t and int(siet.stav_druheho.get("inv", {}).get(t, 0)) > 0


var _dlzky := {}

## Koľko kábla treba na spoj zo schémy (počíta sa len raz pre to, čo je práve natiahnuté).
func _dlzka_spoja(w: Array) -> float:
	if not svorky.has(w[0]) or not svorky.has(w[1]):
		return 0.0
	var kl := "%d|%s|%s|%s" % [_spusteni, w[0], w[1], kable.keys()]
	if not _dlzky.has(kl):
		_dlzky = {kl: K.dlzka(K.najlepsia_trasa(svorky[w[0]], svorky[w[1]], k, kable.values()))}
	return _dlzky[kl]


## Rada: čo robiť ďalej (podľa pôvodnej hry).
func _rada(dalej := false) -> Array:
	if not porucha.is_empty():
		var pred := int(porucha["rady"])
		var rp := POR.rada(self, porucha, dalej)
		if int(porucha["rady"]) > pred and siet and siet.zapnute():
			siet.posli_poruchu({"rady": porucha["rady"]})
		return [rp[0], rp[1].filter(func(d): return svorky.has(d)).map(func(d): return svorky[d]["p"])]
	var r := potrebne()
	for t in r:
		if ziskane.get(t, 0) < r[t]:
			var kd := _kde_je(t)
			return kd if not kd.is_empty() else [JZ.t("Chýba ešte %s. Skús otvoriť debny, skrinky a kufríky.") % IT[t]["n"], []]
	# už to mal, ale zahodil to na zem
	var este := _este_treba()
	for t in este:
		if int(inv.get(t, 0)) + int(_montuje == t) < int(este[t]):
			for c in klik:
				if c["druh"] == "predmet" and c["t"] == t and is_instance_valid(c["uzol"]):
					return [JZ.t("Chýba %s. Tu je.") % IT[t]["n"], [c["uzol"].global_position]]
	if not tv:
		return [JZ.t("Najprv over, že skúšačka funguje: v rozvádzači daj Merať a zmeraj L1 prívod proti N."), [svorky["panel"]["p"]]]
	var pp: Array = [svorky["panel"]["p"]]
	# ako pwr() a pin v pôvodnej hre: napätie a overenie skúšačkou majú prednosť
	var pwr := func(c) -> String:
		if c == null or not el.pripojeny(c):
			return ""
		var m = el.modul_obvodu(c)
		var lab: String = (JZ.t("%s na pozícii %d") % [EL.znacka(m["t"]), int(m["slot"]) + 1]) if m else ""
		if el.zivy(c):
			return JZ.t("Obvod „%s“ je pod napätím. V rozvádzači vypni jeho istič (%s) alebo hlavný vypínač.") % [c["n"], lab]
		if not el.overeny(c):
			return JZ.t("Zmeraj skúšačkou výstup ističa %s proti N aj proti PE.") % lab
		return ""
	var pin := JZ.t("Do rozvádzača siahneš až pri vypnutom hlavnom vypínači.") if hlavny else (JZ.t("Za vypnutým hlavným vypínačom zmeraj výstup ističa proti N aj PE.") if not okP else "")
	var bez_veci := ""      # vo dvojici: patrí sem niečo, čo má pri sebe kamarát
	for m in k["mounts"]:
		if not namontovane.has(m["id"]):
			if _ma_kamarat(m["acc"]):
				bez_veci = m["acc"]
				continue
			return [JZ.t("Vyber v inventári: %s. Potom namier na modrý krúžok, kam to patrí.") % IT[m["acc"]]["n"], [Miestnost.wpos(m)]]
	if bez_veci != "":
		return [JZ.t("Kamarát má pri sebe: %s. Nech to namontuje, alebo položí na zem.") % IT[bez_veci]["n"], []]
	if el.osadene() < el.treba_osadit():
		return [pin if pin != "" else (JZ.t("Otvor rozvádzač, odskrutkuj kryt a z tácky potiahni na voľné miesto DIN lišty: %s. Potom jeho tri horné svorky prepoj na L1, L2 a L3 a modrú svorku na lištu N.") if el.chyba_osadit() == el.chyba_osadit("rcbo3") else JZ.t("Otvor rozvádzač, odskrutkuj kryt a z tácky potiahni na voľné miesto DIN lišty: %s. Potom jeho hornú svorku prepoj na fázu L1, L2 alebo L3.")) % el.chyba_osadit(), pp]
	for m in mods:
		if m.get("inv", false) and not m["in"].has(0) and not m.get("nin", true):
			return [pin if pin != "" else JZ.t("Chránič musí mať pripojený aj nulák: klikni na jeho hornú modrú svorku N – prepojí sa s nulovou lištou."), pp]
		if m.get("inv", false) and m["in"].has(0):
			return [pin if pin != "" else JZ.t("Nový istič ešte nemá prívod: v rozvádzači potiahni z jeho hornej svorky na hrebeň L1, L2 alebo L3."), pp]
	for w in k["wires"]:
		if not kable.has(w[0] + "|" + w[1]):
			var tx: String = pwr.call(el.obvod_kabla(w))
			if tx != "":
				return [tx, pp]
			break
	for w in k["wires"]:
		if not kable.has(w[0] + "|" + w[1]):
			if _ma_kamarat(w[2]):
				bez_veci = w[2]
				continue
			if _iny_kotuc(w[2]) and metre.get(w[2], 0.0) < _dlzka_spoja(w):
				var kk := _kde_je(w[2])
				if not kk.is_empty():
					return [JZ.t("Kábla je málo. Hľadaj ďalší kotúč."), kk[1]]
			var bw: Array = []
			for x in [w[0], w[1]]:
				if svorky.has(x):
					bw.append(svorky[x]["p"])
			return [JZ.t("Vyber kábel %s a klikni sem: %s. Potom sem: %s.") % [IT[w[2]]["s"], nazov(w[0]), nazov(w[1])], bw]
	if bez_veci != "":
		return [JZ.t("Kamarát má pri sebe: %s. Nech to natiahne, alebo položí na zem.") % IT[bez_veci]["n"], []]
	for d in el.zariadenia():
		if not el.hotove(d):
			var tx2: String = pin if d == "panel" else pwr.call(el.obvod_zariadenia(d))
			if tx2 != "":
				return [tx2, pp]
			if d == "panel":
				return [JZ.t("Do rozvádzača siahneš až pri vypnutom hlavnom vypínači.") if hlavny else (JZ.t("Za vypnutým hlavným vypínačom zmeraj výstup proti N aj PE.") if not okP else (JZ.t("Rozvádzač: žily sú zapojené. Nasaď kryt a priskrutkuj ho.") if el.vsetko_zapojene("panel") else JZ.t("V rozvádzači klikni na „%s“, odskrutkuj kryt a pripoj žily: fázu na spodnú svorku 2 ističa, modrú na lištu N (pri chrániči na jeho svorku N), zelenožltú na PE. Potom ich ulož do žľabu.") % JZ.t("Zapojiť žily (svorky a lišty)"))), [svorky["panel"]["p"]]]
			var bd: Array = [svorky[d]["p"]] if svorky.has(d) else []
			if el.vsetko_zapojene(d):
				return [JZ.t("%s: žily sú zapojené. Nasaď kryt a priskrutkuj ho.") % nazov(d), bd]
			return [JZ.t("Podíď k: %s, zameraj ho a stlač %s. Odskrutkuj kryt, odizoluj kábel, zapoj žily a kryt zase priskrutkuj.") % [nazov(d), _kl()], bd]
	if not posledna_chyba.is_empty():
		return [JZ.t("Pri poslednom zapnutí: %s Oprav to a skús znova.") % posledna_chyba[0], pp]
	if svieti:
		for x in svietidla():
			if samo.vyskusane(x):
				continue
			for d in samo.ovladace(x):
				if svorky.has(d):
					return [samo.rada(d), [svorky[d]["p"]]]
	if hotovo:
		return [JZ.t("Všetko funguje – kapitola je hotová."), []]
	return [JZ.t("Hotovo. Priskrutkuj kryty, zapni hlavný vypínač a všetky ističe."), pp]




## Rada (H): text a modrý svetelný stĺp tam, kam treba ísť (ako v pôvodnej hre).
var _rada_cas := 0
var _stlpy: Array = []


## H: rada; druhé stlačenie do 4 sekúnd radu aj stĺp schová (toggleHint v pôvodnej hre).
func prepni_radu() -> void:
	if _spustam or miestnost == null or not v_kapitole:
		return      # tlačidlo na obrazovke počas načítavania: izba ešte nestojí, niet v čom radiť
	if _rada_cas > 0 and Time.get_ticks_msec() - _rada_cas < 4200:
		_rada_cas = 0
		for st in _stlpy:
			if is_instance_valid(st):
				st.queue_free()
		_stlpy.clear()
		ui.oznam_panel.visible = false
		return
	ui.oznam(rada(), 6.0)
	_rada_cas = Time.get_ticks_msec()


func rada() -> String:
	var r := _rada(true)
	for p in r[1]:
		_stlp_rady(p)
	return r[0]


func _stlp_rady(p: Vector3) -> void:
	if miestnost == null:
		return
	var cm := CylinderMesh.new()
	cm.top_radius = 0.2
	cm.bottom_radius = 0.2
	cm.height = 3.2
	cm.radial_segments = 20
	cm.cap_top = false
	cm.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_color = Color(0.5, 0.77, 1.0, 0.4)
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	miestnost.add_child(mi)
	mi.global_position = Vector3(p.x, 1.6, p.z)
	_stlpy.append(mi)
	var tw := create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 3.5)
	tw.tween_callback(mi.queue_free)

## vsetko = aj grafika a okno; pri hlasitosti, jase či citlivosti sa vykresľovanie nemá čo prestavovať.
func pouzi_nastavenia(vsetko := true) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(max(float(nastavenia["hlasitost"]) / 100.0, 0.0001)))
	Miestnost.kvalita = int(nastavenia["kvalita"])
	if argy.has("kvalita"):
		Miestnost.kvalita = int(argy["kvalita"])   # skúšky: vynútená kvalita platí aj po načítaní nastavení
	Miestnost.jas = float(nastavenia.get("jas", 1.0))
	if miestnost and miestnost.env:
		miestnost.env.tonemap_exposure = Miestnost.expozicia(v_dedine)
	if vsetko:
		for l in get_tree().get_nodes_in_group("tiene_od_vysokej"):      # lampička, digestor, svetlo v ruke obyvateľa
			l.shadow_enabled = Miestnost.kvalita >= 2
		if miestnost:
			miestnost.pouzi_kvalitu()
			if not v_dedine and miestnost.env:
				_odrazene_svetlo(_posledne_svieti)
		_pouzi_vykreslovanie()
	elif ui:
		ui.ukaz_fps(bool(nastavenia.get("fps", false)))
	if hrac:
		hrac.citlivost = 0.0025 * float(nastavenia["citlivost"])
		hrac.kamera.fov = float(nastavenia["fov"])
		hrac.pohupovanie = bool(nastavenia.get("pohupovanie", true))
		hrac.obratena_os = bool(nastavenia.get("obratena", false))
		hrac.mys_pohlad = bool(nastavenia.get("mys_pohlad", true))
		if ui and ui.v_hre():
			zachyt_mys()
	if zv:
		zv.nastav_hudbu(float(nastavenia.get("hudba", 45.0)))
		zv.nastav_prostredie(float(nastavenia.get("prostredie", 40.0)))
	if not vsetko:
		return
	var cela: bool = nastavenia["cela"]
	var rezim := DisplayServer.WINDOW_MODE_FULLSCREEN if cela else DisplayServer.WINDOW_MODE_WINDOWED
	var teraz := DisplayServer.window_get_mode()
	# okno, ktoré si hráč roztiahol na celú plochu, ostáva roztiahnuté aj po zmene iného nastavenia
	if teraz != rezim and (cela or not teraz in [DisplayServer.WINDOW_MODE_MAXIMIZED, DisplayServer.WINDOW_MODE_MINIMIZED]):
		DisplayServer.window_set_mode(rezim)
		_okno_overene = false
	if not cela and not _okno_overene:
		_okno_overene = true
		_okno_na_obrazovku()


var _okno_overene := false


## Na malom notebooku (1366 × 768) je predvolené okno väčšie než obrazovka: horná lišta by ostala nad jej okrajom a okno by sa
## nedalo ani posunúť, ani zavrieť. Zmenší sa tak, aby sa zmestilo celé.
func _okno_na_obrazovku() -> void:
	if DisplayServer.get_name() == "headless" or argy.has("okno"):
		return
	for i in 4:      # systém okno prestavuje až o chvíľu
		await get_tree().process_frame
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var plocha := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	if plocha.size.x < 320 or plocha.size.y < 240:
		return
	var vel := DisplayServer.window_get_size()
	var ram := DisplayServer.window_get_size_with_decorations() - vel
	var miesto := plocha.size - ram
	if vel.x > miesto.x or vel.y > miesto.y:
		var m := minf(miesto.x / float(vel.x), miesto.y / float(vel.y))
		vel = Vector2i(Vector2(vel) * m).max(get_window().min_size)
		DisplayServer.window_set_size(vel)
		for i in 2:
			await get_tree().process_frame
	var celok := DisplayServer.window_get_size_with_decorations()
	var poz := DisplayServer.window_get_position_with_decorations()
	var kam := poz.clamp(plocha.position, (plocha.end - celok).max(plocha.position))
	if kam != poz:
		DisplayServer.window_set_position(DisplayServer.window_get_position() + kam - poz)


## Tiene a rozlíšenie vykresľovania podľa nastavení (menej = plynulejšie na slabšom počítači).
var _filtr_tienov := -1

func _pouzi_vykreslovanie() -> void:
	var q := Miestnost.kvalita   # = nastavenie kvality (pri skúškach ho môže prepísať --kvalita)
	# kvalita mäkkých tieňov: Nízka → nízka … Ultra → najvyššia; Vysoká ostáva ako doteraz
	var filtr: int = [RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][clampi(q, 0, 3)]
	# len pri zmene: aj rovnaká hodnota zahodí všetky pripravené programy povrchov a karta by ich skladala odznova (najdlhšia snímka
	# pri vstupe do prvého domu, zaseknutie po F11 a po každej zmene v nastaveniach)
	if filtr != _filtr_tienov:
		_filtr_tienov = filtr
		RenderingServer.positional_soft_shadow_filter_set_quality(filtr)
		RenderingServer.directional_soft_shadow_filter_set_quality(filtr)
	# objemová hmla a tiene v kútoch: na Strednej v menšom rozlíšení, od Vysokej ako doteraz,
	# na Ultra všetko v najvyššej kvalite (nepriame svetlo, GI, hmla, odrazy)
	if q <= 1:
		RenderingServer.environment_set_volumetric_fog_volume_size(64, 64)
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 300.0)
		RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 4, 50.0, 300.0)
	elif q == 2:
		RenderingServer.environment_set_volumetric_fog_volume_size(96, 96)
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, true, 0.5, 2, 50.0, 300.0)
		RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50.0, 300.0)
	else:
		RenderingServer.environment_set_volumetric_fog_volume_size(128, 128)
		# Tiene v kútoch a jemné odrazy farieb: najvyššia kvalita v polovičnej mriežke. Obraz je v rámci zrna rovnaký ako v plnej
		# (v izbách najviac o 2 až 4 stupne z 255 v kútoch) a stojí asi štvrtinu.
		var plne: bool = argy.has("plne_kuty")
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_ULTRA, not plne, 0.5, 2, 50.0, 300.0)
		RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_ULTRA, not plne, 0.5, 4, 50.0, 300.0)
	# Odrazené svetlo sa priemeruje cez 30 snímok: 32 lúčov dá ten istý obraz ako 96 (merané v dedine, v izbe aj pri pohybe),
	# no v dedine to bola najväčšia položka celej snímky.
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_32)
	RenderingServer.gi_set_use_half_resolution(q < 3 or argy.has("gi_pol"))
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH if q >= 3 else RenderingServer.DOF_BLUR_QUALITY_MEDIUM, q >= 2)
	# tiene mesiaca: na Ultra ostrejšie (väčšia mapa tieňov), na slabších menšia
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096, 8192][clampi(q, 0, 3)] if not argy.has("male_tiene") else 1024, true)
	var vp := get_viewport()
	_atlas_tienov()
	# na Ultra bez zjednodušovania modelov a s ostrejšími textúrami (vyhladenie FSR 2 to unesie)
	vp.mesh_lod_threshold = 0.0 if q >= 3 else 1.0
	vp.texture_mipmap_bias = -0.5 if q >= 3 else 0.0
	var m := clampf(float(nastavenia.get("mierka3d", 1.0)), 0.5, 1.0)
	vp.scaling_3d_scale = m
	_dyn_mierka = m
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var taa := q < 3 and not Miestnost.opengl      # FSR 2 vyhladzuje v čase samo, spolu nefungujú: nikdy nesmú byť zapnuté naraz
	if not taa:
		vp.use_taa = false
	if Miestnost.opengl:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR      # FSR staré karty nevedia
	elif q >= 3:
		# Ultra: FSR 2 aj pri plnom rozlíšení – lepšie vyhladenie hrán než TAA a ostré textúry
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		vp.fsr_sharpness = 0.35
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if m < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
		vp.fsr_sharpness = 0.25
	if taa:
		vp.use_taa = true
	if ui:
		ui.ukaz_fps(bool(nastavenia.get("fps", false)))


## Atlas tieňov od lámp a čelovky. V dedine tiene hádže okrem Ultra len čelovka –
## stačí menší atlas (na Vysokej ušetrí 96 MB pamäte grafiky).
func _atlas_tienov() -> void:
	var q := clampi(Miestnost.kvalita, 0, 3)
	var vel: int = [2048, 4096, 8192, 8192][q]
	if v_dedine and q < 3:
		vel = [1024, 2048, 4096][q]
	var vp := get_viewport()
	if argy.has("male_tiene"):      # skúšky na počítači s malou pamäťou
		vel = 2048
	vp.positional_shadow_atlas_size = vel
	# Šestnásť rovnako veľkých miest. Pri pôvodnom delení (4 veľké, 4 veľké, 16, 64) chcelo veľké miesto viac lámp, než ich bolo:
	# v dedine si ho každú snímku brali navzájom a tiene sa kreslili stále nanovo. Naraz ich treba najviac 15 (merané po celej dedine).
	for i in 4:
		vp.set_positional_shadow_atlas_quadrant_subdiv(i, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)


var _uloz_poradie := 0
var _uloz_caka := false

## Zmena v nastaveniach sa uloží sama, chvíľu po poslednom pohybe posuvníka.
func uloz_nastavenia_neskor() -> void:
	_uloz_poradie += 1
	_uloz_caka = true
	var p := _uloz_poradie
	get_tree().create_timer(0.6).timeout.connect(func():
		if p == _uloz_poradie and _uloz_caka:
			uloz_nastavenia())


const TIENE_LISTIA := preload("res://skripty/tiene_listia.gd")


## Celá obrazovka klávesom F11 alebo Alt + Enter.
func prepni_celu() -> void:
	nastavenia["cela"] = not bool(nastavenia["cela"])
	pouzi_nastavenia()
	uloz_nastavenia()


func uloz_nastavenia() -> void:
	_uloz_caka = false
	if argy.has("menu_chaos"):
		return   # náhodný test nesmie meniť uložené nastavenia
	var cf := ConfigFile.new()
	cf.load("user://nastavenia.cfg")
	for kl in nastavenia:
		cf.set_value("nastavenia", kl, nastavenia[kl])
	cf.set_value("grafika", "kvalita", int(nastavenia["kvalita"]))
	_zapisane("nastavenia", ULOZ.zapis(cf, "user://nastavenia.cfg"))



# --- licencia cez spúšťač ------------------------------------------------------------

## Hru spúšťa Elektrikar.exe (spúšťač) s portom a kľúčom relácie. Hra sa ho opýta,
## či je licencia platná, a každé 4 sekundy mu dá vedieť, že beží.
## Starý počítač bez Vulkanu a DirectX 12: tiene potrebujú väčší odstup od povrchu (inak sú na stenách bodky)
## a hrany vyhladí grafická karta, lebo časové vyhladzovanie tu nie je.
func _priprav_opengl() -> void:
	Miestnost.opengl = true
	get_viewport().msaa_3d = Viewport.MSAA_2X
	get_viewport().use_taa = false
	get_tree().node_added.connect(func(n):
		if n is Light3D:
			(func():
				if is_instance_valid(n):
					# väčšie posunutie pozdĺž povrchu (bolo 3,0) odsúvalo tiene od vecí a tenké dosky nehádzali žiadny
					n.shadow_bias = 0.1
					n.shadow_normal_bias = 1.0).call_deferred())


func _over_licenciu() -> bool:
	var port := str(argy.get("port", ""))
	var t := str(argy.get("t", ""))
	if port == "" or t == "":
		# bez spúšťača sa dá hrať len pri vývoji a skúšaní
		# skúšobné prepínače fungujú len vo vývojovej verzii, nie vo vydanej hre
		if OS.has_feature("editor"):
			return true
		_blokuj(JZ.t("Hru spusti cez Elektrikár (spúšťač), ktorý overí licenciu."))
		return false
	var vys: Array = []
	for pokus in 4:
		# spúšťač môže byť na pomalom počítači chvíľu zaneprázdnený: kým vôbec neodpovie, skúša sa to znova
		var r := HTTPRequest.new()
		add_child(r)
		r.timeout = 6.0
		if r.request("http://127.0.0.1:%s/over?t=%s" % [port, t]) != OK:
			vys = [HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray()]
		else:
			vys = await r.request_completed
		r.queue_free()
		if vys[0] == HTTPRequest.RESULT_SUCCESS:
			break
		await get_tree().create_timer(1.0).timeout
	var ok := false
	if vys[1] == 200:
		var d = JSON.parse_string(vys[3].get_string_from_utf8())
		ok = d is Dictionary and d.get("ok", false) and d.get("lic", false)
	if not ok:
		_blokuj(JZ.t("Licencia nie je overená. Zavri hru a spusti ju znova cez Elektrikár."))
		return false
	var tm := Timer.new()
	tm.wait_time = 4.0
	tm.autostart = true
	add_child(tm)
	tm.timeout.connect(func():
		var p := HTTPRequest.new()
		p.timeout = 3.5
		add_child(p)
		p.request_completed.connect(func(_a, _b, _c, _d): p.queue_free())
		if p.request("http://127.0.0.1:%s/ping?t=%s" % [port, t]) != OK:
			p.queue_free())
	return true


func _blokuj(text: String) -> void:
	var stred := CenterContainer.new()
	stred.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 26)
	l.custom_minimum_size.x = 900
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	# na celej obrazovke by sa hra inak nedala zavrieť
	var b := Button.new()
	b.text = JZ.t("Ukončiť hru")
	b.custom_minimum_size = Vector2(260, 52)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): get_tree().quit())
	v.add_child(b)
	stred.add_child(v)
	ui.add_child(stred)
	ui.menu.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE



# --- otvorený kryt v 3D --------------------------------------------------------------

## Keď je z prístroja zložený kryt, v miestnosti z neho trčia odizolované žily.
func obnov_kryty() -> void:
	if el == null:
		return
	for id in namontovane:
		var d = namontovane[id]
		if not is_instance_valid(d):
			continue
		var z: Node3D = d.get_node_or_null("OtvoreneZily")
		var otv: bool = kryt.has(id) and kryt[id]["st"] != "on"
		if z == null:
			if not otv:
				continue
			z = Node3D.new()
			z.name = "OtvoreneZily"
			d.add_child(z)
			var farby := [Color.hex(0x8a5a2aff), Color.hex(0x2f6fd0ff), Color.hex(0x9cc23aff)]
			for i in 3:
				var zila := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.005
				cm.bottom_radius = 0.005
				cm.height = 0.13
				cm.radial_segments = 8
				zila.mesh = cm
				var mt := StandardMaterial3D.new()
				mt.albedo_color = farby[i]
				mt.roughness = 0.45
				zila.material_override = mt
				var u := -0.5 + i * 0.5
				zila.position = Vector3(u * 0.045, -0.02 - abs(u) * 0.01, 0.075)
				zila.rotation = Vector3(PI / 2 - 0.35, 0, u * 0.6)
				z.add_child(zila)
				# obnažená meď na konci
				var med := MeshInstance3D.new()
				var mm := CylinderMesh.new()
				mm.top_radius = 0.0018
				mm.bottom_radius = 0.0018
				mm.height = 0.012
				med.mesh = mm
				var mk := StandardMaterial3D.new()
				mk.albedo_color = Color(0.85, 0.5, 0.3)
				mk.metallic = 0.9
				mk.roughness = 0.3
				med.material_override = mk
				med.position = Vector3(0, 0.07, 0)
				zila.add_child(med)
		z.visible = otv
