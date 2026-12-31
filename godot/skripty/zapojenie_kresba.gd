extends Control
const JZ := preload("res://skripty/jazyk.gd")
## Zapojenie žíl presne ako v pôvodnej hre (rovnaké súradnice, tvary a postup):
##  • prístroj (zásuvka, vypínač, svietidlo…): svorky hore, káble zdola, kryt so skrutkami,
##  • krabica: WAGO svorky (2/3/5/10 dierok) si pridávaš sám, posúvaš ich a nevyužité mažeš,
##  • rozvádzač: DIN lišta s prístrojmi, fázové lišty, lišty N/PE, bočné žľaby, tácka
##    s novými ističmi a kryt so štyrmi skrutkami.
## Kreslí sa do SVG (pôvodná kresba 360 široká) a texty písmom Barlow.

const E := preload("res://skripty/elektrina.gd")
const PK := preload("res://skripty/panel_kresba.gd")
const VR := preload("res://skripty/vrstvy.gd")
const F8 := preload("res://pisma/Barlow-ExtraBold.ttf")
const F7 := preload("res://pisma/Barlow-SemiBold.ttf")
const F4 := preload("res://pisma/Barlow-Regular.ttf")
const FC := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")

const RX := 20.0
const SW := 320.0 / 12.0
const MY := 120.0
const BUSY := [0.0, 78.0, 94.0, 110.0]
## Okrúhla krabica KU 68: stred, polomer veka, okraja a dna; skrutky veka sedia na stĺpikoch pri okraji.
const KS := Vector2(180, 165)
const KR := [222.0, 220.0, 209.0, 202.0]
const KSKR := 183.0
## Výška otvorenej skrine rozvádzača (žľaby aj priechodky sú v nej).
const SKRINA := 618.0
## Tácka s novými prístrojmi vedľa skrine: ľavý okraj, šírka a výška jednej priehradky.
## Rozvádzač: v tejto výške čakajú konce nepriložených žíl; dráhy priložených vedú až nad nimi.
const KONCE_Y := 470.0
const TACKA_X := 378.0
const TACKA_W := 126.0
const TACKA_KROK := 116.0
## Kryty prístrojov: snímka skutočného 3D prístroja spredu (ui/kryt). w = šírka snímky v kresbe,
## b = obrys prístroja na snímke, c = stred tela na snímke, s = skrutky na snímke (zlomky), r = polomer skrutky, z = tvar základne pod krytom.
const KRYTY := {
	"socket": {"w": 372.0, "b": [0.032, 0.032, 0.968, 0.968], "c": Vector2(0.5, 0.5), "s": [Vector2(0.079, 0.5), Vector2(0.921, 0.5)], "r": 8.5, "z": "ram"},
	"switch": {"w": 372.0, "b": [0.033, 0.033, 0.967, 0.967], "c": Vector2(0.5, 0.5), "s": [Vector2(0.079, 0.5), Vector2(0.921, 0.5)], "r": 8.5, "z": "ram"},
	"sw6": {"w": 372.0, "b": [0.033, 0.033, 0.967, 0.967], "c": Vector2(0.5, 0.5), "s": [Vector2(0.079, 0.5), Vector2(0.921, 0.5)], "r": 8.5, "z": "ram"},
	"fan": {"w": 364.0, "b": [0.022, 0.022, 0.978, 0.978], "c": Vector2(0.5, 0.5), "s": [Vector2(0.076, 0.102), Vector2(0.883, 0.905)], "r": 8.5, "z": "ram"},
	"ledp": {"w": 366.0, "b": [0.019, 0.019, 0.981, 0.981], "c": Vector2(0.5, 0.5), "s": [Vector2(0.041, 0.5), Vector2(0.959, 0.5)], "r": 6.0, "z": "ram"},
	"ip44": {"w": 560.0, "b": [0.229, 0.021, 0.771, 0.919], "c": Vector2(0.5, 0.62), "s": [Vector2(0.278, 0.404), Vector2(0.692, 0.404)], "r": 8.5, "z": "ip44"},
	"flood": {"w": 412.0, "b": [0.031, 0.168, 0.969, 0.816], "c": Vector2(0.5, 0.478), "s": [Vector2(0.095, 0.215), Vector2(0.862, 0.755)], "r": 8.5, "z": "flood"},
	"pir": {"w": 520.0, "b": [0.201, 0.115, 0.797, 0.926], "c": Vector2(0.5, 0.52), "s": [Vector2(0.297, 0.232), Vector2(0.703, 0.832)], "r": 9.5, "z": "stena"},
	"tlac": {"w": 372.0, "b": [0.029, 0.029, 0.969, 0.969], "c": Vector2(0.5, 0.5), "s": [Vector2(0.079, 0.5), Vector2(0.921, 0.5)], "r": 8.5, "z": "ram"},
	"gong": {"w": 392.0, "b": [0.032, 0.11, 0.967, 0.735], "c": Vector2(0.5, 0.425), "s": [Vector2(0.116, 0.435), Vector2(0.884, 0.435)], "r": 8.5, "z": "stena"},
	"lamp": {"w": 404.0, "b": [0.043, 0.043, 0.957, 0.957], "c": Vector2(0.5, 0.5), "s": [Vector2(0.046, 0.5), Vector2(0.954, 0.5)], "r": 7.0, "z": "kruh"},
	"lamp_tanier": {"w": 398.0, "b": [0.038, 0.038, 0.962, 0.962], "c": Vector2(0.5, 0.5), "s": [Vector2(0.068, 0.5), Vector2(0.932, 0.5)], "r": 8.0, "z": "kruh"},
	"lamp_korab": {"w": 450.0, "b": [0.056, 0.062, 0.945, 0.939], "c": Vector2(0.462, 0.466), "s": [Vector2(0.121, 0.207), Vector2(0.862, 0.303)], "r": 9.0, "z": "korab"},
}
## Veľké spotrebiče: za svorkovnicou je vidno samotný stroj (snímka 3D modelu). w = šírka snímky v kresbe,
## y = kde je na výšku stred svorkovnice (zlomok snímky), hore = koľko miesta nad svorkovnicou ukázať.
const STROJE := {
	"siren": {"w": 480.0, "y": 0.55, "hore": 176.0},
	"motor": {"w": 610.0, "y": 0.59, "hore": 200.0},
	"cerpadlo": {"w": 515.0, "y": 0.69, "hore": 236.0},
	"stove": {"w": 700.0, "y": 0.79, "hore": 196.0},
	"boiler": {"w": 660.0, "y": 0.715, "hore": 196.0},
	"wbox": {"w": 640.0, "y": 0.75, "hore": 196.0},
	"styk": {"w": 560.0, "y": 0.72, "hore": 196.0},
	"pohon_zvona": {"w": 600.0, "y": 0.62, "hore": 200.0},
}
const PRI := preload("res://skripty/pristroje.gd")
const CCOL := {"hnedá": "#7a4a24", "modrá": "#2f6fd6", "čierna": "#1c1c1c", "sivá": "#9b9b9b"}

var h
var id := ""
var a := ""            # druh prístroja
var S := 1.35
var anim = null        # {t, dur, krok, koniec}
var otvorenie := 0.0   # 0 = kryt na mieste, 1 = kryt dole
var uhly := {}         # skrutka -> uhol
var sd = null          # skrutkovač (pôvodné súradnice)
var tah = null         # ťahaná žila {k, pos}
var sel_w = null       # rozvádzač: vybraná žila na uloženie do žľabu
var wdrag = null       # krabica: posúvaná WAGO {w, dx, dy, x0, y0}
var jdrag = null       # rozvádzač: vstup ističa na fázovú lištu {m, p, pos, start}
var mdrag = null       # rozvádzač: prístroj z tácky / posun {m?, item?, t, pos}
var _pk
var _texty: Array = []
var _vr := VR.new(PK.DEFS)      # hotové vrstvy kresby
var _plne := true               # od posledného kreslenia sa zmenilo aj niečo iné než ťahaná vec
var zk := 1.0            # priblíženie (koliesko myši), 1–3
var zo := Vector2.ZERO    # posun priblíženého výrezu (pôvodné súradnice)
var _pan = null
var _kryt_dy := 0.0       # posun krytu pri jeho snímaní (texty na kryte idú s ním)
var _kryt_a := 1.0
var _v_kryte := false
var _kr := {}             # snímka krytu tohto prístroja (KRYTY + textúra), prázdne = kryt je nakreslený
var _stroj := {}          # snímka veľkého spotrebiča za svorkovnicou
signal zmena

var poradca = null       # vrstva s radou: ukáže ďalšiu žilu a kam patrí


func nastav(hra, zariadenie: String) -> void:
	h = hra
	id = zariadenie
	a = h.el.pristroj(id)
	vrat_skrutky(h.el.kryt(id))
	otvorenie = 1.0 if h.el.kryt(id)["st"] == "off" else 0.0
	_kr = {}
	var obr := a
	if a == "lamp":
		obr = {"korab": "lamp_korab", "tanier": "lamp_tanier"}.get(PRI.LAMPY.get(PRI.miesto, ""), a)
	if KRYTY.has(obr):
		_kr = KRYTY[obr].duplicate()
		_kr["tex"] = load("res://ui/kryt/%s.png" % obr)
		_kr["r0"] = _na_kryte(Vector2(_kr["b"][0], _kr["b"][1]))      # obrys krytu v kresbe
		_kr["r1"] = _na_kryte(Vector2(_kr["b"][2], _kr["b"][3]))
	_stroj = {}
	if a == "motor":
		obr = PRI.MOTORY.get(PRI.miesto, a)
	if STROJE.has(obr):
		_stroj = STROJE[obr].duplicate()
		_stroj["tex"] = load("res://ui/kryt/%s.png" % obr)
	zo = _vb0()
	_pk = PK.new()
	_pk.h = h
	S = 1.05 if id == "panel" else 1.35
	custom_minimum_size = _vb() * S
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	if poradca == null:
		poradca = preload("res://skripty/zapojenie_rada.gd").new()
		add_child(poradca)
		poradca.priprav(self)
		_dokonci_kryt.call_deferred()


func _exit_tree() -> void:
	if _pk:
		_pk.free()


func _vb() -> Vector2:
	if a == "box":
		return Vector2(456, 622)
	if not _kr.is_empty():
		return Vector2(maxf(360.0, 2.0 * (maxf(180.0 - _kr["r0"].x, _kr["r1"].x - 180.0) + 14.0)), 560.0 + maxf(0.0, 14.0 - _kr["r0"].y))
	if not _stroj.is_empty():
		return Vector2(minf(620.0, _stroj["w"] + 24.0), 560.0 + _stroj["hore"])
	if id == "panel":
		return Vector2(TACKA_X + TACKA_W + 8 if h.el.treba_osadit() > 0 else 360.0, 720)
	return Vector2(360, 560)


## Bod na snímke krytu (zlomky šírky) → súradnice kresby. Stred krytu je nad stredom svorkovnice.
func _na_kryte(u: Vector2) -> Vector2:
	return Vector2(180, 20.0 + _lay()["bgH"] / 2.0) + (u - _kr["c"]) * float(_kr["w"])


## Ľavý horný roh výrezu: okrúhla krabica presahuje pôvodnú kresbu na všetky strany.
func _vb0() -> Vector2:
	if not _kr.is_empty():
		var vb := _vb()
		return Vector2(180.0 - vb.x / 2.0, 560.0 - vb.y)
	if not _stroj.is_empty():
		return Vector2(180.0 - _vb().x / 2.0, -_stroj["hore"])
	return Vector2(-48, -62) if a == "box" else Vector2.ZERO


func prepocitaj() -> void:
	prekresli()


## Zmenilo sa zapojenie, kryt alebo prístroje: poskladať kresbu nanovo. Kým sa len ťahá, stačí queue_redraw().
func prekresli() -> void:
	_plne = true
	queue_redraw()


# --- stav pre obrazovku -------------------------------------------------------------

## Keď dvaja naraz vyskrutkujú každý svoju skrutku, ani jeden nevidí, že je posledná – kryt treba ešte zložiť
## (alebo po dotiahnutí označiť za hotový).
func _dokonci_kryt() -> void:
	var c: Dictionary = h.el.kryt(id)
	if c["st"] == "on" and c["s"].all(func(v): return int(v) == 0):
		_spusti(0.5, func(k): otvorenie = _ease(k), func():
			c["st"] = "off"
			zmena.emit())
	elif c["st"] == "loose" and c["s"].all(func(v): return int(v) == 2):
		c["st"] = "on"
		zmena.emit.call_deferred()


## Kamarát zmenil niečo na tomto prístroji: kryt, žily aj prístroje sa prekreslia, rozrobený pohyb ostane, ak ešte platí.
func zmena_zvonka() -> void:
	if anim == null:
		otvorenie = 1.0 if kryt_stav() == "off" else 0.0
		_dokonci_kryt()
	if tah != null and (h.el.tp(id).has(tah["k"]) or kryt_stav() != "off" or not h.el.odizolovany(id, str(tah["k"]).split("#")[0])):
		tah = null              # túto žilu medzitým zapojil kamarát
	if sel_w != null and (not h.el.tp(id).has(sel_w) or _rt().has(sel_w)):
		sel_w = null
	if jdrag != null and not h.mods.has(jdrag["m"]):
		jdrag = null
	if mdrag != null and mdrag.get("m") != null and not h.mods.has(mdrag["m"]):
		mdrag = null
	if wdrag != null and not h.el.box_wago(id).has(wdrag["w"]):
		wdrag = null
	poradca.over()
	prekresli()


func kryt_stav() -> String:
	return h.el.kryt(id)["st"]


func _cs() -> Array:
	var out: Array = h.el.zily(id)
	var n := {}
	for c in out:
		var w: String = c["k"].split("#")[0]
		n[w] = n.get(w, 0) + 1
	for c in out:
		var w2: String = c["k"].split("#")[0]
		c["w"] = w2
		c["n"] = n[w2]
		c["idx"] = int(c["k"].split("#")[1])
		var cast: Array = w2.split("|")
		var druhy: String = cast[1] if cast[0] == id else cast[0]
		c["fs"] = _kratky(druhy)
	return out


func _kratky(d: String) -> String:
	if d == "panel":
		return JZ.t("Rozvádzač")
	for m in h.k.get("mounts", []):
		if m["id"] == d:
			return str(m.get("sn", m.get("n", d)))
	return h.nazov(d)


func _ws(cs: Array) -> Array:
	var ws: Array = []
	for c in cs:
		if not c["w"] in ws:
			ws.append(c["w"])
	return ws


func vsetky_odizolovane() -> bool:
	for w in _ws(_cs()):
		if not h.el.odizolovany(id, w):
			return false
	return true


func odizoluj() -> void:
	for w in _ws(_cs()):
		h.odiz[id + "@" + w] = true
	if h.zv:
		h.zv.hraj("izolacia", -6.0)
	zmena.emit()
	prekresli()


func _rt() -> Dictionary:
	if not h.rt.has(id):
		if not h.el._patri(id):
			return {}          # dokresľuje sa zatvorená obrazovka z predošlej kapitoly
		h.rt[id] = {}
	return h.rt[id]


func _edit() -> bool:
	return kryt_stav() == "off" and anim == null


## Text kroku (pod nadpisom) – rovnaké vety ako v pôvodnej hre.
func krok_text() -> String:
	var c: Dictionary = h.el.kryt(id)
	var cs := _cs()
	var p: Dictionary = h.el.tp(id)
	var un := false
	for w in _ws(cs):
		if not h.el.odizolovany(id, w):
			un = true
	var left := 0
	var ls := 0
	for q in cs:
		if h.el.odizolovany(id, q["w"]) and not p.has(q["k"]):
			left += 1
		if id == "panel" and p.has(q["k"]) and not _rt().has(q["k"]):
			ls += 1
	var vsetko: bool = h.el.vsetko_zapojene(id)
	var nazov_kr := JZ.t("veko krabice") if a == "box" else "kryt"
	if c["st"] == "on" and not vsetko:
		return JZ.t("Najprv odskrutkuj %s: klikni na skrutky.") % nazov_kr if a == "box" else JZ.t("Najprv odskrutkuj kryt: klikni na každú skrutku.")
	if c["st"] == "on" and not h.porucha.is_empty() and not h.hotovo:
		return JZ.t("Kryt je priskrutkovaný. Ak sa chceš pozrieť dnu, klikni na skrutky.")
	if c["st"] == "on":
		return (JZ.t("Veko je priskrutkované. Hotovo.") if a == "box" else JZ.t("Kryt je priskrutkovaný. Hotovo."))
	if c["st"] == "loose":
		return (JZ.t("Veko je nasadené. Klikni na skrutky a dotiahni ich.") if a == "box" else JZ.t("Kryt je nasadený. Klikni na skrutky a dotiahni ich."))
	if anim != null:
		return "…"
	if id == "panel":
		var pr: Dictionary = poradca.pristroj_na_rade()
		if not pr.is_empty():
			return pr["text"]
		if sel_w != null:
			return JZ.t("Teraz klikni na ľavý alebo pravý žľab – tam žilu uložíš.")
		if un:
			return JZ.t("Odizoluj káble: zlož plášť a obnaž konce žíl.")
		if left:
			return JZ.t("Pretiahni žily: fázu na svorku 2 ističa (spodná, výstup), modrú na lištu N (pri chrániči na jeho spodnú svorku N), zelenožltú na PE. Zostáva: %d.") % left
		if ls:
			return JZ.t("Ulož žily do žľabu: klikni na oranžovú žilu a potom na ľavý alebo pravý žľab. Zostáva: %d.") % ls
		if not h.porucha.is_empty():
			return _skontroluj_farby()
		return JZ.t("Všetko je zapojené. Žily môžeš kedykoľvek preložiť. Nasaď kryt a priskrutkuj ho.")
	if a == "box":
		if un:
			return JZ.t("Odizoluj káble: zlož plášť a obnaž konce žíl.")
		if h.el.box_wago(id).is_empty():
			return JZ.t("Pridaj WAGO svorky – vyber si, koľko dierok majú mať.")
		if left:
			return JZ.t("Zasuň žily do dierok WAGO. Do jednej svorky patria vždy rovnaké vodiče. Nevyužitú žilu zaizoluj. Zostáva: %d.") % left
		if not h.porucha.is_empty():
			return _skontroluj_farby()
		return JZ.t("Všetko je zapojené. Nasaď veko a priskrutkuj ho.")
	if un:
		return JZ.t("Odizoluj káble: zlož plášť a obnaž konce žíl.")
	if left:
		return JZ.t("Pretiahni žily na svorky. Zostáva: %d.") % left
	if not h.porucha.is_empty():
		return _skontroluj_farby()
	return JZ.t("Všetko je zapojené. Nasaď kryt a priskrutkuj ho.")


## Pri nočnej poruche hra neprezradí, či je prístroj v poriadku – to, že sú žily zasunuté, ešte nič neznamená.
func _skontroluj_farby() -> String:
	return JZ.t("Všetky žily sú na svorkách. Pozri farby: patrí každá tam, kde je? Ak áno, nasaď kryt a priskrutkuj ho.")


## Postup prác pre zoznam vpravo: [názov, hotové, počet „2 / 6“ alebo ""]. Prvý nehotový je na rade.
func postup() -> Array:
	var out: Array = []
	var st := kryt_stav()
	var cs := _cs()
	var ws := _ws(cs)
	var p: Dictionary = h.el.tp(id)
	var vsetko: bool = h.el.vsetko_zapojene(id)
	var box := a == "box"
	var ma: int = h.k["wires"].filter(func(w): return id in [w[0], w[1]] and h.kable.has(w[0] + "|" + w[1])).size()
	var treba: int = h.k["wires"].filter(func(w): return id in [w[0], w[1]]).size()
	if ma < treba:
		out.append([JZ.t("Natiahni sem káble"), false, "%d / %d" % [ma, treba]])
	out.append([JZ.t("Odskrutkuj veko") if box else JZ.t("Odskrutkuj kryt"), st == "off" or vsetko, ""])
	if id == "panel" and h.el.treba_osadit() > 0:
		var nove: Array = h.mods.filter(func(m): return m.get("inv", false))
		var spojene := nove.filter(func(m): return not m["in"].any(func(x): return int(x) == 0 or m["in"].count(x) > 1) and (not _isR(m) or m.get("nin", false))).size()
		out.append([JZ.t("Osaď nové prístroje"), nove.size() >= h.el.treba_osadit(), "%d / %d" % [nove.size(), h.el.treba_osadit()]])
		out.append([JZ.t("Prepoj ich na fázu"), spojene >= h.el.treba_osadit(), "%d / %d" % [spojene, h.el.treba_osadit()]])
	var od := ws.filter(func(w): return h.el.odizolovany(id, w)).size()
	out.append([JZ.t("Odizoluj káble"), od >= ws.size() and not ws.is_empty(), "%d / %d" % [od, ws.size()] if not ws.is_empty() else ""])
	var zap := cs.filter(func(q): return p.has(q["k"])).size()
	out.append([JZ.t("Zapoj žily"), zap >= cs.size() and not cs.is_empty(), "%d / %d" % [zap, cs.size()] if not cs.is_empty() else ""])
	if id == "panel":
		var ul := cs.filter(func(q): return p.has(q["k"]) and _rt().has(q["k"])).size()
		out.append([JZ.t("Ulož žily do žľabu"), ul >= cs.size() and not cs.is_empty(), "%d / %d" % [ul, cs.size()] if not cs.is_empty() else ""])
	out.append([JZ.t("Nasaď veko") if box else JZ.t("Nasaď kryt"), st != "off" and vsetko, ""])
	out.append([JZ.t("Dotiahni skrutky"), st == "on" and vsetko, ""])
	return out


# --- kryt a skrutky -------------------------------------------------------------------

func _process(dt: float) -> void:
	if anim == null:
		if sd != null:
			queue_redraw()
		return
	anim["t"] += dt
	var k: float = min(1.0, anim["t"] / anim["dur"])
	if anim["krok"].is_valid():
		anim["krok"].call(k)
		prekresli()
	else:
		queue_redraw()          # len skrutkovač
	if k >= 1.0:
		var x = anim
		anim = null
		x["koniec"].call()
		prekresli()


func _spusti(dur: float, krok: Callable, koniec: Callable) -> void:
	anim = {"t": 0.0, "dur": dur, "krok": krok, "koniec": koniec}


static func _ease(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func nasad_kryt() -> void:
	var c: Dictionary = h.el.kryt(id)
	if c["st"] != "off" or anim != null:
		return
	sel_w = null
	if h.zv:
		h.zv.hraj("kryt", -6.0)
	_spusti(0.5, func(k): otvorenie = 1.0 - _ease(k), func():
		c["st"] = "loose"
		for i in c["s"].size():
			c["s"][i] = 3
			uhly[i] = 0.0
		zmena.emit())


func _bg_h() -> float:
	if id == "panel":
		return SKRINA
	if a == "box":
		return KS.y + KR[0] - 20.0
	return _lay()["bgH"]


func _skrutky() -> Array:
	var bh := _bg_h()
	if a == "box":
		return [KS - Vector2(KSKR, 0), KS + Vector2(KSKR, 0)]
	if not _kr.is_empty():
		return [_na_kryte(_kr["s"][0]), _na_kryte(_kr["s"][1])]
	if h.el.kryt(id)["s"].size() == 4:
		return [Vector2(30, 44), Vector2(330, 44), Vector2(30, bh - 4), Vector2(330, bh - 4)]
	var pol: float = _sirka_plastu(_lay()) / 2.0 - 18.0
	return [Vector2(180 - pol, 20 + bh / 2), Vector2(180 + pol, 20 + bh / 2)]


## Skrutka, ktorá sa ešte krútila (1), keď hráč obrazovku zavrel a hneď znova otvoril alebo hru vypol, je tam, kde bola.
## Inak by sa na ňu už nedalo kliknúť a kryt by sa nedal zložiť ani priskrutkovať.
static func vrat_skrutky(c: Dictionary) -> void:
	for i in c["s"].size():
		if int(c["s"][i]) == 1:
			c["s"][i] = 2 if c["st"] == "on" else 3


func _toc_skrutku(i: int) -> void:
	var c: Dictionary = h.el.kryt(id)
	var von: bool = c["st"] == "on"
	sd = _skrutky()[i]
	if h.zv:
		h.zv.hraj("skrutka", -8.0, 1.0 if von else 0.92)
	c["s"][i] = 1
	_spusti(0.6, func(k): uhly[i] = (-k if von else k) * 720.0, func():
		sd = null
		if von:
			c["s"][i] = 0
			if c["s"].all(func(v): return v == 0):
				if h.zv:
					h.zv.hraj("kryt", -6.0, 1.1)
				_spusti(0.5, func(k): otvorenie = _ease(k), func():
					c["st"] = "off"
					zmena.emit())
		else:
			c["s"][i] = 2
			uhly[i] = 0.0
			if c["s"].all(func(v): return v == 2):
				c["st"] = "on"
				h.ui.oznam(JZ.t("Kryt je priskrutkovaný.") if a != "box" else JZ.t("Veko je priskrutkované."))
				if h.zv:
					h.zv.hraj("pip", -10.0, 1.3)
		zmena.emit())


# --- SVG pomocníci ----------------------------------------------------------------------

func _t(x: float, y: float, txt: String, vel: float, farba: String, f: Font = F8, zarov := "middle", maxw := -1.0) -> void:
	txt = JZ.t(txt)
	var c := Color.html(farba)
	if _v_kryte:
		c.a *= _kryt_a
	_texty.append([Vector2(x, y + (_kryt_dy if _v_kryte else 0.0)), txt, vel, c, f, zarov, _v_kryte, maxw])


func _f(v: float) -> String:
	return str(snappedf(v, 0.01))


func _rect(x: float, y: float, w: float, hh: float, rx: float, fill: String, stroke := "", sw := 1.0, extra := "") -> String:
	return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s"%s%s/>' % [_f(x), _f(y), _f(w), _f(hh), _f(rx), fill, (' stroke="%s" stroke-width="%s"' % [stroke, _f(sw)]) if stroke != "" else "", extra]


func _kruh(x: float, y: float, r: float, fill: String, stroke := "", sw := 1.0, extra := "") -> String:
	return '<circle cx="%s" cy="%s" r="%s" fill="%s"%s%s/>' % [_f(x), _f(y), _f(r), fill, (' stroke="%s" stroke-width="%s"' % [stroke, _f(sw)]) if stroke != "" else "", extra]


func _cesta(d: String, stroke: String, w: float, extra := "") -> String:
	return '<path d="%s" stroke="%s" stroke-width="%s" fill="none" stroke-linecap="round" stroke-linejoin="round"%s/>' % [d, stroke, _f(w), extra]


func _zila(d: String, farba: String, w := 7.0) -> String:
	# oblý vodič: tmavý okraj, farba izolácie, lesk zhora zľava
	var o := _cesta(d, "#000000", w + 2.2, ' stroke-opacity="0.5"')
	if farba == "zelenožltá":
		o += _cesta(d, "#2fa84a", w) + '<path d="%s" stroke="#f1d220" stroke-width="%s" fill="none" stroke-dasharray="9 9" stroke-linejoin="round"/>' % [d, _f(w)]
	else:
		o += _cesta(d, CCOL.get(farba, "#888888"), w)
	return o + _cesta(d, "#ffffff", w * 0.3, ' stroke-opacity="0.3" transform="translate(-1.1 -0.7)"')


func _pe_vypln(x: float, y: float, w: float, hh: float, rx: float) -> String:
	# zelenožlté šikmé pruhy (náhrada vzoru z pôvodnej hry)
	return _rect(x, y, w, hh, rx, "#2fa84a") + PK.pruhy_pe(x + 2, y + 1, w - 4, hh - 2)


func _hex(c: int) -> String:
	return "#%06x" % c




## Mäkký tieň pod plochým dielom (dve vrstvy – rozmazaný okraj).
func _tien(x: float, y: float, w: float, hh: float, rx: float, sila := 1.0) -> String:
	return _rect(x - 2, y + 3, w + 4, hh + 5, rx + 3, "#000000", "", 1, ' fill-opacity="%s"' % _f(0.12 * sila)) + _rect(x, y + 2, w, hh + 2, rx, "#000000", "", 1, ' fill-opacity="%s"' % _f(0.16 * sila))


## Hlava skrutky: kovová s krížovou drážkou (uhol pootočenia v stupňoch).
func _skrutka(x: float, y: float, r: float, uhol: float) -> String:
	var o := _kruh(x, y + 1.2, r + 0.6, "#000000", "", 1, ' fill-opacity="0.3"') + _kruh(x, y, r, "url(#gKov)", "#5a6168", 1)
	var d := r * 0.62
	var t := maxf(1.6, r * 0.24)
	o += '<g transform="rotate(%s %s %s)">' % [_f(uhol), _f(x), _f(y)]
	o += _rect(x - d, y - t / 2, d * 2, t, t * 0.3, "#3d4349") + _rect(x - t / 2, y - d, t, d * 2, t * 0.3, "#3d4349")
	o += _rect(x - d, y + t / 2 - 0.6, d * 2, 0.8, 0, "#ffffff", "", 1, ' fill-opacity="0.35"') + "</g>"
	return o


## Kábel v plášti: farba plášťa, valcový lesk a odrezaný koniec hore.
func _plast(x: float, top: float, spodok: float, farba: String) -> String:
	var o := _rect(x - 15, top, 30, spodok - top, 8, farba, "#00000080", 1) + _rect(x - 15, top, 30, spodok - top, 8, "url(#gTuba)")
	o += '<ellipse cx="%s" cy="%s" rx="14.2" ry="4.2" fill="%s" stroke="#00000059" stroke-width="1"/>' % [_f(x), _f(top + 3.5), farba]
	o += '<ellipse cx="%s" cy="%s" rx="10.5" ry="2.6" fill="#000000" fill-opacity="0.28"/>' % [_f(x), _f(top + 3.8)]
	return o


## Odizolovaný medený koniec žily (od ey po tip) a gulička, za ktorú sa žila ťahá.
func _med(ex: float, ey: float, tip: float, r: float) -> String:
	var o := '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#7a4518" stroke-width="5.4" stroke-linecap="round"/>' % [_f(ex), _f(tip), _f(ex), _f(ey)]
	o += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#d68f4c" stroke-width="3.8" stroke-linecap="round"/>' % [_f(ex), _f(tip), _f(ex), _f(ey)]
	o += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#ffd3a6" stroke-width="1.2" stroke-linecap="round"/>' % [_f(ex - 0.8), _f(tip), _f(ex - 0.8), _f(ey)]
	return o + _kruh(ex, ey, r, "url(#gMed)", "#6e3f15", 1)


func _skrutkovac(x: float, y: float) -> String:
	var ph := fmod(Time.get_ticks_msec() / 60.0, 15.0)
	var g := '<g transform="rotate(-32 %s %s)">' % [_f(x), _f(y)]
	g += _rect(x - 2.6, y + 6, 5.2, 74, 0, "#c3c9ce") + _rect(x - 3.2, y, 6.4, 9, 0, "#8d959c") + _rect(x - 13, y + 78, 26, 82, 10, "#f1d220", "#15171a", 1.5)
	for i in 5:
		var yy := y + 82 + fmod(i * 15 + ph, 75.0)
		g += _rect(x - 13, yy, 26, 5, 0, "#c8372d", "", 1, ' fill-opacity="0.9"')
	g += _rect(x - 13, y + 78, 26, 82, 10, "none", "#15171a", 1.5)
	return g + "</g>"


func _kryt_svg(bh: float) -> String:
	var y0 := 20.0
	var s := ""
	_v_kryte = true
	if id == "panel":
		# plechové dvere skrine: ohnutý okraj, zámok, výstražný štítok a vetracie štrbiny
		s = _tien(3, y0, 354, bh, 7, 1.5) + _rect(2, y0, 356, bh, 7, "url(#gRal)", "#6b7275", 1.6) + _rect(3.6, y0 + 1.6, 352.8, bh - 3.2, 6, "none", "#ffffff", 1.4, ' stroke-opacity="0.6"')
		s += _rect(13, y0 + 11, 334, bh - 22, 4, "none", "#8d9497", 1.2) + _rect(14.2, y0 + 12.2, 331.6, bh - 24.4, 3.4, "none", "#ffffff", 1.2, ' stroke-opacity="0.55"')
		var ys := y0 + 150.0
		s += _rect(120, ys, 120, 112, 7, "#000000", "", 1, ' fill-opacity="0.14"') + _rect(119, ys - 1.5, 122, 112, 7, "#f6f5f1", "#9ba1a5", 1)
		s += '<path d="M180 %sl32 56h-64z" fill="#f1d220" stroke="#15171a" stroke-width="3.4" stroke-linejoin="round"/><path d="M184 %sl-12 21h10l-6 16 17-23h-10l6-14z" fill="#15171a"/>' % [_f(ys + 8), _f(ys + 22)]
		_t(180, ys + 84, JZ.t("ROZVÁDZAČ RS1 · 230/400 V"), 11, "#26292d", FC, "middle", 112.0)
		_t(180, ys + 99, JZ.t("vždy pod napätím – nesiahať"), 8.5, "#b3261e", F7, "middle", 112.0)
		# polodrážkový zámok v kovovej ružici
		var yz := y0 + bh / 2
		s += _kruh(322, yz + 1.6, 12.5, "#000000", "", 1, ' fill-opacity="0.25"') + _kruh(322, yz, 12, "url(#gKov)", "#5a6168", 1) + _kruh(322, yz, 7.4, "#262a2e") + _rect(320.2, yz - 6.6, 3.6, 13.2, 1.2, "#8d959c")
		for i in 7:
			var yv := y0 + bh - 118 + i * 11.0
			s += _rect(110, yv, 140, 4.4, 2.2, "#4a5055") + _rect(110, yv + 3.6, 140, 1.4, 0.7, "#ffffff", "", 1, ' fill-opacity="0.7"')
	elif a == "box":
		# okrúhle biele veko KU 68 s vystúpeným prstencom – rovnaké ako na stene
		s = _kruh(KS.x + 2, KS.y + 7, KR[0] + 1, "#000000", "", 1, ' fill-opacity="0.18"') + _kruh(KS.x + 1, KS.y + 3.5, KR[0], "#000000", "", 1, ' fill-opacity="0.26"')
		s += _kruh(KS.x, KS.y, KR[0], "url(#gVeko)", "#a5a298", 1.6) + _kruh(KS.x, KS.y, KR[0] - 3.2, "none", "#ffffff", 3, ' stroke-opacity="0.75"') + _kruh(KS.x, KS.y, KR[0] - 9, "none", "#b9b6ac", 1.4, ' stroke-opacity="0.6"')
		s += _kruh(KS.x + 1, KS.y + 2.6, 140, "none", "#6f6c63", 15, ' stroke-opacity="0.22"') + _kruh(KS.x, KS.y, 140, "none", "#f7f6f2", 13) + _kruh(KS.x - 0.7, KS.y - 0.9, 145.6, "none", "#ffffff", 1.6) + _kruh(KS.x + 0.6, KS.y + 0.9, 134, "none", "#c3c0b6", 1.4) + _kruh(KS.x + 0.8, KS.y + 1.2, 146.4, "none", "#a9a69c", 1.1, ' stroke-opacity="0.7"')
		_t(KS.x + 0.7, KS.y + 84.9, JZ.t("KU 68"), 24, "#ffffff", F7)
		_t(KS.x, KS.y + 84, JZ.t("KU 68"), 24, "#a5a298", F7)
	else:
		# kryt svorkovnice veľkého spotrebiča: farba podľa prístroja, prelis a výstražný trojuholník
		var cl: Array = {"siren": ["#b3352b", "#7a2019", "#ffffff"], "motor": ["#3f464d", "#1f2327", "#ffffff"]}.get(a, ["#eceae4", "#9aa0a6", "#3b3f45"])
		var kw: float = _sirka_plastu(_lay()) + 6.0
		var kx := 180.0 - kw / 2.0
		s = _tien(kx, y0, kw, bh, 12, 1.8) + _rect(kx, y0, kw, bh, 12, cl[0], cl[1], 2) + _rect(kx, y0, kw, bh, 12, "url(#gLesk)")
		s += _rect(kx + 38, y0 + 14, kw - 76, bh - 28, 9, "#000000", "", 1, ' fill-opacity="0.10"') + _rect(kx + 39, y0 + 15.4, kw - 78, bh - 29.4, 8, cl[0], "#ffffff", 0.9, ' stroke-opacity="0.35"') + _rect(kx + 39, y0 + 15.4, kw - 78, bh - 29.4, 8, "url(#gLesk)")
		var yt := y0 + bh / 2 - 44
		s += '<path d="M180 %sl26 45h-52z" fill="#f1d220" stroke="#15171a" stroke-width="3" stroke-linejoin="round"/><path d="M183 %sl-10 17h8l-5 13 14-19h-8l5-11z" fill="#15171a"/>' % [_f(yt), _f(yt + 12)]
		_t(180, yt + 72, JZ.t("SVORKOVNICA SPORÁKA") if a == "stove" else {"boiler": JZ.t("SVORKOVNICA OHRIEVAČA"), "wbox": JZ.t("SVORKOVNICA NABÍJAČKY"), "styk": JZ.t("STÝKAČ ZVONA")}.get(a, JZ.t("SVORKOVNICA MOTORA")), 17, cl[2], FC, "middle", kw - 92.0)
	return s


## Kryt a jeho skrutky ako samostatné obrázky: pri snímaní sa len posúvajú.
func _kryt_vrstva(bh: float) -> String:
	var bb := Rect2(0, 12, 360, bh + 22)
	if a == "box":
		bb = Rect2(KS.x - KR[0] - 8, KS.y - KR[0] - 8, 2 * KR[0] + 18, 2 * KR[0] + 24)
	elif id != "panel":
		var kw: float = _sirka_plastu(_lay()) + 6.0
		bb = Rect2(180 - kw / 2 - 8, 12, kw + 16, bh + 24)
	return _vr.rez({"svg": _kryt_svg(bh), "bb": bb, "dy": _kryt_dy, "a": _kryt_a}) + _hlavy()


func _hlavy() -> String:
	var s := _hlavy_skrutiek()
	var b := _skrutky()
	var bb := Rect2(b[0], Vector2.ZERO)
	for q in b:
		bb = bb.expand(q)
	return _vr.rez({"svg": s, "bb": bb.grow(float(_kr.get("r", 11.0)) + 5.0), "dy": _kryt_dy, "a": _kryt_a})


## Skrutky krytu (natočené podľa stavu) alebo prázdne diery po nich.
func _hlavy_skrutiek() -> String:
	var s := ""
	var r: float = _kr.get("r", 11.0)
	var c: Dictionary = h.el.kryt(id)
	var b := _skrutky()
	for i in b.size():
		var v: int = c["s"][i]
		var sx: float = b[i].x
		var sy: float = b[i].y
		if v == 0:
			# prázdna diera po vyskrutkovanej skrutke
			s += _kruh(sx, sy, r * 0.62, "url(#gDiera)", "#ffffff", 1, ' stroke-opacity="0.3"')
		else:
			s += _skrutka(sx, sy, r + 1.0 if v == 3 else r, 45 + uhly.get(i, 0.0))
	_v_kryte = false
	return s


# --- rozloženie svoriek (prístroj) ----------------------------------------------------

func _lay() -> Dictionary:
	var T: Array = h.el.svorky(id)
	var n := T.size()
	var rows := 2 if n > 6 else 1
	var per := int(ceil(float(n) / rows))
	var tw: float = min(66.0, 336.0 / max(per, 1))
	var pos := {}
	for i in n:
		var r := i / per
		var c := i % per
		var cnt := (n - per * (rows - 1)) if r == rows - 1 else per
		# spodný rad má medzery, cez ktoré prejdú žily k hornému radu (nesmú ísť cez svorky)
		var krok := tw + 10.0 if rows > 1 and r == rows - 1 else tw
		pos[T[i]["id"]] = {"x": 180 + (c - (cnt - 1) / 2.0) * krok, "y": 100.0 + r * 130, "w": tw - 6, "t": T[i]}
	# dráhy žíl k hornému radu: vedľa a medzi svorkami spodného radu, každej hornej svorke jedna
	if rows > 1:
		var dole: Array = pos.values().filter(func(q): return q["y"] > 200.0).map(func(q): return q["x"])
		var drahy: Array = [dole[0] - tw / 2.0 - 6.0]
		for i in range(1, dole.size()):
			drahy.append((dole[i - 1] + dole[i]) / 2.0)
		drahy.append(dole[-1] + tw / 2.0 + 7.0)
		for i in per:
			pos[T[i]["id"]]["draha"] = drahy[mini(i, drahy.size() - 1)]
	return {"T": T, "pos": pos, "bgH": 300.0 if rows > 1 else 158.0, "sir": per * tw}


func _slot_pt(lay: Dictionary, tid: String, k: String, cs: Array) -> Vector2:
	var P: Dictionary = lay["pos"][tid]
	var ks: Array = cs.filter(func(c): return h.el.tp(id).get(c["k"]) == tid).map(func(c): return c["k"])
	var i := ks.find(k)
	var m: int = max(ks.size(), 1)
	var cap: int = max(int(P["t"].get("cap", 1)), 1)
	return Vector2(P["x"] + (i - (m - 1) / 2.0) * min(13.0, (P["w"] - 10) / cap), P["y"] + 28)


# --- kreslenie ---------------------------------------------------------------------------

## Celá kresba v jednom kuse (pre skúšky).
func _svg() -> String:
	return _svg_hlava() + _vr.spolu(_zloz()) + "</svg>"


## Kresba rozdelená na vrstvy: čo stojí a čo sa hýbe.
func _zloz() -> Array:
	_texty = []
	_vr.zacni()
	var o := _svg_panel() if id == "panel" else (_svg_box() if a == "box" else _svg_pristroj())
	if sd != null:
		o += _vr.rez({"f": _zivy_skrutkovac})
	return _vr.rozdel(o)


func _zivy_skrutkovac() -> Dictionary:
	if sd == null:
		return {"svg": ""}
	return {"svg": _skrutkovac(sd.x, sd.y), "bb": Rect2(sd.x - 24, sd.y - 14, 136, 172)}


## Žila, ktorú hráč práve ťahá: od plášťa kábla (sx, dole) ku kurzoru. h1, h2 = ako ďaleko je ohyb od koncov.
func _ziva_zila(sx: float, dole: float, h1: float, h2: float, farba: String, r: float) -> Dictionary:
	if tah == null:
		return {"svg": ""}
	var e: Vector2 = tah["pos"]
	var d := "M%s %s C%s %s %s %s %s %s" % [_f(sx), _f(dole), _f(sx), _f(dole - h1), _f(e.x), _f(e.y + h2), _f(e.x), _f(e.y + 12)]
	# obrys: žila neopustí štvoruholník svojich riadiacich bodov
	var bb := Rect2(e, Vector2.ZERO).expand(Vector2(sx, dole)).expand(Vector2(sx, dole - h1)).expand(e + Vector2(0, h2)).grow(r + 5.0)
	return {"svg": _zila(d, farba) + _med(e.x, e.y, e.y + 12, r), "bb": bb}


## Vstup ističa, ktorý hráč ťahá na fázovú lištu.
func _ziva_linka(px: float) -> Dictionary:
	if jdrag == null:
		return {"svg": ""}
	var q: Vector2 = jdrag["pos"]
	return {"svg": '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#f1d220" stroke-width="3"/>' % [_f(px), _f(MY + 6), _f(q.x), _f(q.y)] + _kruh(q.x, q.y, 5, "#f1d220"),
		"bb": Rect2(q, Vector2.ZERO).expand(Vector2(px, MY + 6)).grow(8.0)}


## Prístroj, ktorý hráč nesie na DIN lištu.
func _zivy_pristroj() -> Dictionary:
	if mdrag == null:
		return {"svg": ""}
	var tw: float = E.MT[mdrag["t"]]["w"] * SW
	var p: Vector2 = mdrag["pos"] - Vector2(tw / 2, 38)
	var bolo: Array = _pk._texty
	_pk._texty = []
	var s: String = '<g opacity="0.8">' + _pk._modul({"id": "_", "t": mdrag["t"], "slot": 0, "in": [0, 0, 0], "on": false}, p.x, p.y) + "</g>"
	var texty: Array = _pk._texty
	_pk._texty = bolo
	return {"svg": s, "bb": Rect2(p.x - 14, p.y - 60, tw + 28, 170), "texty": texty}


func _svg_hlava() -> String:
	var vb := _vb()
	return '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="%s %s %s %s">' % [_f(vb.x), _f(vb.y), _f(zo.x), _f(zo.y), _f(vb.x / zk), _f(vb.y / zk)] + PK.DEFS


func _kabel_stitky(ws: Array, cs: Array) -> String:
	var o := ""
	# v rozvádzači s piatimi káblami (alebo s dlhými menami v inom jazyku) by sa štítky prekrývali: každý druhý je o riadok vyššie
	var tesno := false
	if id == "panel":
		var pred := -1000.0
		for i in ws.size():
			var sir: float = 16 + cs.filter(func(z): return z["w"] == ws[i])[0]["fs"].length() * 6.6
			var stred := 360.0 * (i + 1) / (ws.size() + 1)
			tesno = tesno or stred - sir / 2 < pred + 2.0
			pred = stred + sir / 2
	for i in ws.size():
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var q: Dictionary = cs.filter(func(z): return z["w"] == ws[i])[0]
		var many := ws.size() > 3
		var fs := 10.5 if many else 12.0
		var tw: float = 14 + q["fs"].length() * fs * 0.55
		var yy := 516.0 if (many and i % 2 == 1) else 538.0
		if id == "panel":
			yy = 694.0 if not tesno or i % 2 == 0 else 671.0
			tw = 16 + q["fs"].length() * 6.6
		o += _rect(x - tw / 2, yy, tw, 20, 10, "#1f9d55", "#0e5c30", 1)
		_t(x, yy + 14, q["fs"], fs if id != "panel" else 12.0, "#ffffff", F7)
	return o


func _hrot(ex: float, ey: float, tip: float) -> String:
	return _med(ex, ey, tip, 6.0)


## Šírka svorkovnice: podľa počtu svoriek, najviac cez celú kresbu.
func _sirka_plastu(lay: Dictionary) -> float:
	return 344.0 if _kr.is_empty() and _stroj.is_empty() else minf(344.0, lay["sir"] + 26.0)


## To, čo ostane na stene po zložení krytu: základňa v tvare prístroja a na nej svorkovnica.
func _zakladna(lay: Dictionary) -> String:
	var bh: float = lay["bgH"]
	var o := ""
	var sirka := _sirka_plastu(lay)
	if not _kr.is_empty():
		var c := Vector2(180, 20 + bh / 2)
		var p0: Vector2 = _kr["r0"]
		var p1: Vector2 = _kr["r1"]
		match str(_kr["z"]):
			"kruh", "korab":
				var kor: bool = _kr["z"] == "korab"
				var r: float = float(_kr["w"]) * (0.398 if kor else 0.448)
				if kor:
					for q in _skrutky():
						o += _kruh(q.x, q.y + 2, 17, "#000000", "", 1, ' fill-opacity="0.25"') + _kruh(q.x, q.y, 16, "#7d8894", "#4a535c", 1) + _kruh(q.x, q.y, 5.5, "url(#gDiera)")
				o += _kruh(c.x + 1, c.y + 5, r + 2, "#000000", "", 1, ' fill-opacity="0.26"') + _kruh(c.x, c.y, r, "#7d8894" if kor else "url(#gVeko)", "#4a535c" if kor else "#a5a298", 1.4)
				o += _kruh(c.x, c.y, r - 3, "none", "#ffffff", 1.6, ' stroke-opacity="%s"' % ("0.3" if kor else "0.8"))
				o += _kruh(c.x, c.y + 1.5, r - 13, "none", "#2c3238", 5, ' stroke-opacity="%s"' % ("0.85" if kor else "0.16")) + _kruh(c.x, c.y, r - 18, "url(#gLesk)", "", 1, ' fill-opacity="0.35"')
				if not kor:
					for q in _skrutky():
						o += _kruh(q.x + (7 if q.x < 180 else -7), q.y, 5, "url(#gDiera)", "#8f8c83", 1)
			"flood":
				o += _tien(p0.x + 26, p0.y + 6, p1.x - p0.x - 52, p1.y - p0.y - 22, 12, 1.4) + _rect(p0.x + 26, p0.y + 6, p1.x - p0.x - 52, p1.y - p0.y - 22, 12, "#33383d", "#15171a", 1.4)
				for i in 9:
					o += _rect(p0.x + 40, p0.y + 16 + i * (p1.y - p0.y - 48) / 9.0, p1.x - p0.x - 80, 6, 2, "#23272b") + _rect(p0.x + 40, p0.y + 22 + i * (p1.y - p0.y - 48) / 9.0, p1.x - p0.x - 80, 1.2, 0, "#ffffff", "", 1, ' fill-opacity="0.14"')
			"ip44":
				var y1: float = _na_kryte(Vector2(0.5, 0.325)).y
				o += _tien(p0.x + 6, y1, p1.x - p0.x - 12, p1.y - y1 - 8, 16, 1.4) + _rect(p0.x + 6, y1, p1.x - p0.x - 12, p1.y - y1 - 8, 16, "#aeb8c4", "#6b7683", 1.4) + _rect(p0.x + 14, y1 + 8, p1.x - p0.x - 28, p1.y - y1 - 24, 12, "#7e8a98", "#5b6673", 1.2)
				for q in _skrutky():
					o += _kruh(q.x, q.y, 9, "#aeb8c4", "#5b6673", 1) + _kruh(q.x, q.y, 4.6, "url(#gDiera)")
			"stena":
				# plastová základňa priskrutkovaná rovno na stenu (gong, snímač) – bez krabice v stene
				var v := p1 - p0
				o += _tien(p0.x + 9, p0.y + 9, v.x - 18, v.y - 18, 36, 1.4) + _rect(p0.x + 9, p0.y + 9, v.x - 18, v.y - 18, 36, "url(#gVeko)", "#a5a298", 1.4)
				o += _rect(p0.x + 19, p0.y + 19, v.x - 38, v.y - 38, 27, "#c9c6bc", "#a5a298", 1.2) + _rect(p0.x + 34, p0.y + 21, v.x - 68, 4, 2, "#000000", "", 1, ' fill-opacity="0.12"')
				for q in [Vector2(p1.x - 38, p0.y + 38), Vector2(p0.x + 38, p1.y - 38)]:
					o += _skrutka(q.x, q.y, 9.5, 30)
				for q in _skrutky():
					o += _kruh(q.x, q.y, 9, "#dedbd1", "#a5a298", 1) + _kruh(q.x, q.y, 4.4, "url(#gDiera)", "#8f8c83", 1)
			_:
				# montážny rámik s oválnymi otvormi v rohoch
				o += _tien(p0.x + 8, p0.y + 8, p1.x - p0.x - 16, p1.y - p0.y - 16, 16, 1.4) + _rect(p0.x + 8, p0.y + 8, p1.x - p0.x - 16, p1.y - p0.y - 16, 16, "url(#gRal)", "#8d9497", 1.4) + _rect(p0.x + 10, p0.y + 10, p1.x - p0.x - 20, p1.y - p0.y - 20, 14, "none", "#ffffff", 1.4, ' stroke-opacity="0.6"')
				o += _kruh(c.x, c.y + 1.5, (p1.x - p0.x) * 0.405, "none", "#000000", 3, ' stroke-opacity="0.18"') + _kruh(c.x, c.y, (p1.x - p0.x) * 0.405, "#c3c8ca", "#8d9497", 1.2)
				for sy in [-1.0, 1.0]:
					o += _rect(c.x - 34, c.y + sy * (p1.y - p0.y) * 0.345 - 5, 68, 10, 5, "#4a5055") + _skrutka(c.x + 8, c.y + sy * (p1.y - p0.y) * 0.345, 9.5, 30)
				for q in _skrutky():
					o += _kruh(q.x, q.y, 4.6, "url(#gDiera)", "#8d9497", 1)
	return o + _tien(180 - sirka / 2, 20, sirka, bh, 14) + _rect(180 - sirka / 2, 20, sirka, bh, 14, "url(#gPodklad)", "#a9a59a", 1.2)


## Plášte káblov, ktoré pri nasadenom kryte vchádzajú poň (inak by pod ním viseli prerezané).
func _pod_kryt(ws: Array, cs: Array, hore: float) -> String:
	var o := ""
	for i in ws.size():
		var hx: float = 360.0 * (i + 1) / (ws.size() + 1) - KS.x
		# okrúhle veko krabice: krajné káble vychádzajú vyššie než stredné
		var od_h: float = KS.y + sqrt(maxf(KR[0] * KR[0] - pow(absf(hx) + 14.0, 2.0), 0.0)) - 14.0 if a == "box" else hore
		var top: float = lerpf(od_h, 470.0 if h.el.odizolovany(id, ws[i]) else 400.0, otvorenie)
		o += _plast(360.0 * (i + 1) / (ws.size() + 1), top, 490, _hex(int(h.IT[cs.filter(func(q): return q["w"] == ws[i])[0]["kabel"]].get("col", 0xd9d8d0))))
	return o


func _svg_pristroj() -> String:
	var lay := _lay()
	var p: Dictionary = h.el.tp(id)
	var cs := _cs()
	var ws := _ws(cs)
	var c: Dictionary = h.el.kryt(id)
	var o := _zakladna(lay)
	for tid in lay["pos"]:
		var P: Dictionary = lay["pos"][tid]
		var t: Dictionary = P["t"]
		var used := cs.any(func(q): return p.get(q["k"]) == tid)
		var acc: Array = t.get("acc", [])
		var nn: bool = not t.get("iso", false) and acc.size() == 1 and acc[0] == "N"
		var pe: bool = not t.get("iso", false) and acc.size() == 1 and acc[0] == "PE"
		var x: float = P["x"]
		var y: float = P["y"]
		var w: float = P["w"]
		_t(x, y - 56, str(t.get("d", "")), 10.5, "#555555", F4)
		_t(x, y - 38, str(t["n"]), 18, "#1f5fc8" if nn else ("#1b8a3d" if pe else "#15171a"), FC)
		o += _tien(x - w / 2, y - 30, w, 66, 7, 0.8)
		if pe:
			o += _pe_vypln(x - w / 2, y - 30, w, 66, 7) + _rect(x - w / 2, y - 30, w, 66, 7, "none", "#00000059", 1)
		else:
			o += _rect(x - w / 2, y - 30, w, 66, 7, "#2b2d31" if t.get("iso", false) else ("#2f6fd6" if nn else "url(#gBiely)"), "#00000059", 1)
		o += _rect(x - w / 2, y - 30, w, 66, 7, "url(#gLesk)")
		if not t.get("iso", false):
			# skrutka svorky (pootočená, keď je žila zovretá) a mosadzná objímka pod ňou
			o += _rect(x - 10, y - 20, 20, 24, 3, "#000000", "", 1, ' fill-opacity="0.22"')
			o += _skrutka(x, y - 8, 9, 45 if used else 0)
		else:
			o += _rect(x - w / 2 + 6, y - 16, w - 12, 14, 3, "#000000", "", 1, ' fill-opacity="0.5"')
		# otvor pre žilu
		o += _rect(x - w / 2 + 4, y + 20, w - 8, 14, 3, "url(#gDiera)", "", 1, ' fill-opacity="0.55"')
	var top0 := 470.0
	for i in ws.size():
		var w: String = ws[i]
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var s: bool = h.el.odizolovany(id, w)
		var cc: Array = cs.filter(func(q): return q["w"] == w)
		var top := top0 if s else 400.0
		o += _plast(x, top, 560, _hex(int(h.IT[cc[0]["kabel"]].get("col", 0xd9d8d0))))
		if not s or otvorenie <= 0.0:
			continue               # pod zatvoreným krytom žily nevidno, von ide len plášť kábla
		for j in cc.size():
			var q: Dictionary = cc[j]
			var sx: float = x + (j - (q["n"] - 1) / 2.0) * 6
			var ex: float
			var ey: float
			if tah != null and tah["k"] == q["k"]:
				o += _vr.rez({"f": _ziva_zila.bind(sx, top0, 60.0, 70.0, q["farba"], 9.0)})
				continue
			if p.has(q["k"]) and lay["pos"].has(p[q["k"]]):
				var z := _slot_pt(lay, p[q["k"]], q["k"], cs)
				ex = z.x
				ey = z.y
			else:
				ex = x + (j - (q["n"] - 1) / 2.0) * 22
				ey = 392
			var d := "M%s %s C%s %s %s %s %s %s" % [_f(sx), _f(top0), _f(sx), _f(top0 - 60), _f(ex), _f(ey + 70), _f(ex), _f(ey + 12)]
			var P2: Dictionary = lay["pos"].get(p.get(q["k"], ""), {})
			if P2.has("draha"):
				# do horného radu: medzerou medzi svorkami spodného radu a až nad ním k svojej svorke
				var dx: float = P2["draha"] + (ex - P2["x"]) * 0.7
				d = "M%s %s C%s %s %s %s %s 280 L%s 176 C%s 156 %s %s %s %s" % [_f(sx), _f(top0), _f(sx), _f(top0 - 70), _f(dx), "350", _f(dx), _f(dx), _f(dx), _f(ex), _f(ey + 32), _f(ex), _f(ey + 12)]
			o += _zila(d, q["farba"]) + _hrot(ex, ey, ey + 12)
	if otvorenie < 1.0:
		o += _pod_kryt(ws, cs, 20.0 + lay["bgH"] / 2.0 + 40.0)
	o += _kabel_stitky(ws, cs)
	if otvorenie < 1.0 and not _kr.is_empty():
		_kryt_dy = -otvorenie * (_kr["r1"].y - _vb0().y + 20.0)
		_kryt_a = 1 - otvorenie * 0.6
		o += _vr.rez({"foto": true}) + _hlavy()
	elif otvorenie < 1.0:
		_kryt_dy = -otvorenie * (lay["bgH"] + 80)
		_kryt_a = 1 - otvorenie * 0.6
		o += _kryt_vrstva(lay["bgH"])
	return o


# --- krabica s WAGO -------------------------------------------------------------------------

func _wago_svg(n: int, x: float, y: float, used: Array) -> String:
	var wd := 16.0 + n * 14
	# priesvitné telo (vidno cez neho meď zasunutých žíl), oranžové páčky
	var s := _tien(x, y, wd, 54, 7) + _rect(x, y, wd, 54, 7, "url(#gWago)", "#5f646a", 1.5)
	s += _rect(x + 3, y + 28, wd - 6, 22, 4, "#b8c0c8", "#ffffff", 0.8, ' fill-opacity="0.75"')
	for k in n:
		var hx := x + 8 + (k + 0.5) * 14
		var u: bool = k < used.size() and used[k]
		if u:
			s += _rect(hx - 1.6, y + 32, 3.2, 16, 1, "#d68f4c", "", 1, ' fill-opacity="0.85"')
		s += _rect(hx - 5, y + 12 if u else y + 3, 10, 12 if u else 18, 2, "url(#gPaka)", "#9a4f08", 1)
		s += _rect(hx - 4, y + 13 if u else y + 4, 8, 2, 1, "#ffffff", "", 1, ' fill-opacity="0.45"')
		s += _kruh(hx, y + 38, 4.6, "url(#gDiera)", "#ffffff99", 0.8)
	# nápis nad svorkou: žily vchádzajú do dierok zdola, pod svorkou by ho prečiarkli
	_t(x + wd / 2, y - 3, JZ.t("WAGO %d") % n, 7.5, "#d8dce0", F7)
	return s


static func wg_lab(n: int) -> String:
	return JZ.t("2 dierky") if n == 2 else (JZ.t("3 dierky") if n == 3 else JZ.t("%d dierok") % n)


func _svg_box() -> String:
	var p: Dictionary = h.el.tp(id)
	var cs := _cs()
	var ws := _ws(cs)
	var edit := _edit()
	var lay: Array = h.el.box_layout(id)
	var T: Array = h.el.svorky(id)
	# okrúhla krabica zapustená v omietke: biely okraj, steny do hĺbky, dno a stĺpiky na skrutky veka
	var o := _kruh(KS.x, KS.y + 4, KR[1] + 5, "#000000", "", 1, ' fill-opacity="0.2"') + _kruh(KS.x, KS.y + 1.5, KR[1] + 2, "#000000", "", 1, ' fill-opacity="0.28"')
	o += _kruh(KS.x, KS.y, KR[1], "url(#gVeko)", "#8f8c83", 1.4) + _kruh(KS.x, KS.y, KR[1] - 2.4, "none", "#ffffff", 1.6, ' stroke-opacity="0.8"')
	o += _kruh(KS.x, KS.y, KR[2], "url(#gStena)", "#4c5157", 1.2) + _kruh(KS.x, KS.y + 2.5, KR[3], "url(#gKrabica)")
	for sx in [-1.0, 1.0]:
		var bs := KS + Vector2(sx * KSKR, 0)
		o += _kruh(bs.x + 1, bs.y + 3, 14.0, "#000000", "", 1, ' fill-opacity="0.3"') + _kruh(bs.x, bs.y, 13.0, "url(#gVeko)", "#6d7177", 1) + _kruh(bs.x, bs.y, 5.6, "url(#gDiera)", "#8f8c83", 1)
	_t(148, 40, JZ.t("Pridaj WAGO svorku – koľko dierok, je na tebe:"), 11, "#ffffff", F7, "middle", 226.0)
	for i in E.WG.size():
		var n: int = E.WG[i]
		var x := 24.0 + i * 62
		o += _rect(x, 49, 56, 26, 7, "#000000", "", 1, ' fill-opacity="0.3"')
		o += _rect(x, 48, 56, 26, 7, "#f08a1c" if int(h.get_meta("wago_sel", 2)) == n else "#3b3f45", "#15171a", 1) + _rect(x, 48, 56, 26, 7, "url(#gLesk)")
		_t(x + 28, 65, wg_lab(n), 11, "#ffffff", F7, "middle", 50.0)
	o += _rect(282, 46, 58, 24, 5, "#1d1f22") + _rect(282, 46, 58, 24, 5, "url(#gLesk)")
	_t(311, 40, JZ.t("izolácia"), 9.5, "#ffffff", F4)
	o += _vr.rez()          # krabica ostáva, keď sa v nej posúva svorka
	for l in lay:
		var used: Array = []
		for k in int(l["w"]["n"]):
			var hid := "w:%s:%d" % [l["w"]["id"], k]
			used.append(cs.any(func(q): return p.get(q["k"]) == hid))
		o += _wago_svg(int(l["w"]["n"]), l["x"], l["y"], used)
		if edit and not used.has(true):
			o += _kruh(l["x"] + l["wd"] - 2, l["y"] - 2, 8, "#e5483b")
			_t(l["x"] + l["wd"] - 2, l["y"] + 2, "×", 11, "#ffffff")
	if lay.is_empty():
		_t(180, 150, JZ.t("Ešte tu nie je žiadna WAGO svorka."), 13, "#eef0f2", F4)
		_t(180, 170, JZ.t("Pridaj ju tlačidlami hore."), 11, "#dfe2e5", F4)
	var volne := _volne_cesty()
	var kon := _konce()
	var navrchu := ""      # voľné a ťahané konce sú vždy nad ostatnými, aby sa dali chytiť
	for i in ws.size():
		var w: String = ws[i]
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var s: bool = h.el.odizolovany(id, w)
		var cc: Array = cs.filter(func(q): return q["w"] == w)
		o += _plast(x, 470.0 if s else 400.0, 560, _hex(int(h.IT[cc[0]["kabel"]].get("col", 0xd9d8d0))))
		if not s or otvorenie <= 0.0:
			continue               # pod zatvoreným vekom žily nevidno (ich dráhy idú aj popri okraji krabice)
		for j in cc.size():
			var q: Dictionary = cc[j]
			var ex: float = kon[q["k"]].x
			var ey: float = kon[q["k"]].y
			if volne.has(q["k"]):
				o += _zila(_zaoblena(volne[q["k"]], 11.0), q["farba"]) + _med(ex, ey, ey + 12, 4.5)
				continue
			var sx: float = x + (j - (q["n"] - 1) / 2.0) * (9.0 if q["n"] < 4 else 7.0)
			if tah != null and tah["k"] == q["k"]:
				navrchu += _vr.rez({"f": _ziva_zila.bind(sx, 470.0, 60.0, 80.0, q["farba"], 8.0)})
				continue
			var d := "M%s 470 C%s 410 %s %s %s %s" % [_f(sx), _f(sx), _f(ex), _f(ey + 80), _f(ex), _f(ey + 12)]
			navrchu += _zila(d, q["farba"]) + _med(ex, ey, ey + 12, 4.5)
	o += navrchu
	if otvorenie < 1.0:
		o += _pod_kryt(ws, cs, 340.0)
	o += _kabel_stitky(ws, cs)
	if otvorenie < 1.0:
		_kryt_dy = -otvorenie * 450
		_kryt_a = 1 - otvorenie * 0.6
		o += _kryt_vrstva(_bg_h())
	return o


# --- rozvádzač ----------------------------------------------------------------------------

func _tray() -> Array:
	return h.inv.keys().filter(func(k): return E.I2M.has(k) and int(h.inv[k]) > 0)


func _bar(tid: String) -> Array:
	return [40.0, 172.0, 292.0] if tid == "N" else [188.0, 320.0, 292.0]


## Obsadené dierky lišty: {číslo dierky: žila} – ako barUsed v pôvodnej hre.
func _bar_used(tid: String) -> Dictionary:
	var u := {}
	var p: Dictionary = h.el.tp(id)
	var ks: Array = _cs().filter(func(q): return p.get(q["k"]) == tid).map(func(q): return q["k"])
	ks.sort()
	for k in ks:
		if h.bh.has(k) and not u.has(int(h.bh[k])):
			u[int(h.bh[k])] = k
	for k in ks:
		if not k in u.values():
			var i := 0
			while u.has(i):
				i += 1
			u[i] = k
			h.bh[k] = i
	return u


func _bar_pos(tid: String, k: String, _cs_: Array = []) -> Vector2:
	var b := _bar(tid)
	var u := _bar_used(tid)
	var i := -1
	for j in u:
		if u[j] == k:
			i = j
	if i < 0:
		i = 0
		while u.has(i):
			i += 1
	return Vector2(b[0] + 14 + i * 16, b[2] + 4)


func _term_pt(tid: String) -> Variant:
	if tid.begins_with("o:"):
		var cast: Array = tid.split(":")
		var m = h.el.modul(cast[1])
		if m == null:
			return null
		return Vector2(_pk._mx(m, int(cast[2])), MY + 72)
	if tid.begins_with("n:"):
		var m2 = h.el.modul(tid.substr(2))
		if m2 == null:
			return null
		return Vector2(_pk._nx(m2), MY + 72)
	return null


## Koniec žily k na svorke ističa: dve žily jedného obvodu stoja vedľa seba.
func _koniec_na(tid: String, k: String) -> Variant:
	var e = _term_pt(tid)
	if e == null:
		return null
	var p: Dictionary = h.el.tp(id)
	var tu: Array = p.keys().filter(func(x): return str(p[x]) == tid)
	if tu.size() > 1 and tu.has(k):
		tu.sort()
		e.x += (tu.find(k) - (tu.size() - 1) / 2.0) * 9.0
	return e


func _svg_panel() -> String:
	var p: Dictionary = h.el.tp(id)
	var R := _rt()
	var cs := _cs()
	var ws := _ws(cs)
	var edit := _edit()
	_pk._texty = []
	_pk._navrch = ""
	var o: String = _pk.plech(SKRINA)
	o += _pk._supply() + _pk.din()
	var jl := ""
	for m in h.mods:
		if m["t"] == "main":
			continue
		for ph in E.MT[m["t"]]["ph"]:
			var px: float = _pk._mx(m, ph)
			var f: int = int(m["in"][ph])
			if jdrag != null and jdrag["m"] == m and jdrag["p"] == ph:
				jl += _vr.rez({"f": _ziva_linka.bind(px)})
			elif f > 0:
				jl += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="%s" stroke-width="3.2"/>' % [_f(px), _f(MY + 6), _f(px), _f(BUSY[f]), PK.PHC[f]]
	o += jl + _pk._bus()
	var obs: Array = h.el.obsadenie()
	var ma_co := edit and not _tray().is_empty()
	for sl in range(4, 12):
		if obs[sl] == null:
			o += _rect(RX + sl * SW + 2, MY + 4, SW - 4, 70, 3, "#ffffff", "#f1d220" if ma_co else "#7d838a", 2 if ma_co else 1, ' fill-opacity="0.03" stroke-dasharray="4 4"')
	for m in h.mods:
		if mdrag != null and mdrag.get("m") == m:
			continue
		o += _pk._modul(m, RX + m["slot"] * SW, MY)
	for m in h.mods:
		if m["t"] == "main" or (mdrag != null and mdrag.get("m") == m):
			continue
		for ph in E.MT[m["t"]]["ph"]:
			var px2: float = _pk._mx(m, ph)
			var f2: int = int(m["in"][ph])
			if f2 > 0 and not (jdrag != null and jdrag["m"] == m and jdrag["p"] == ph):
				o += _pk._skr(px2, BUSY[f2], 3.6, 45)
			elif edit and m.get("inv", false) and f2 == 0:
				o += _kruh(px2, MY + 8, 8, "none", "#f1d220", 2, ' stroke-dasharray="3 3"')
	o += _pk._lista("N", 40, 172, 292) + _pk._lista("PE", 188, 320, 292)
	# žľaby
	var vyb := sel_w != null
	# káblové žľaby ako v rozvádzači na stene: sivý plast s hrebeňom po bokoch
	var dc := "#a08a24" if vyb else "#7f878e"
	var zf := dc if vyb else "url(#gZlab)"
	for q in [Rect2(15, 242, 330, 16), Rect2(15, 612, 330, 18)]:
		o += _rect(q.position.x, q.position.y + 2, q.size.x, q.size.y, 1, "#000000", "", 1, ' fill-opacity="0.24"') + _rect(q.position.x, q.position.y, q.size.x, q.size.y, 1, dc if vyb else "#838b92") + _rect(q.position.x, q.position.y, q.size.x, q.size.y, 1, "url(#gLesk)")
		var xx: float = q.position.x + 7
		while xx < q.end.x - 6:
			o += _rect(xx, q.position.y + 1, 2.6, q.size.y - 2, 0.8, "#4b5157", "", 1, ' fill-opacity="0.75"')
			xx += 11
	for xz in [10.0, 326.0]:
		o += _rect(xz + 1.5, 242, 24, 388, 1, "#000000", "", 1, ' fill-opacity="0.24"') + _rect(xz, 240, 24, 390, 1, zf, "#565d63", 0.7)
	var yy := 250.0
	while yy < 622:
		# hrebeň žľabu: medzery medzi zubami so svetlou hranou
		for xz in [10.0, 326.0]:
			o += _rect(xz, yy, 6.4, 3.6, 0.8, "#3b4046") + _rect(xz + 17.6, yy, 6.4, 3.6, 0.8, "#3b4046") + _rect(xz, yy + 3.6, 6.4, 0.9, 0, "#ffffff", "", 1, ' fill-opacity="0.35"') + _rect(xz + 17.6, yy + 3.6, 6.4, 0.9, 0, "#ffffff", "", 1, ' fill-opacity="0.35"')
		yy += 11
	if vyb:
		o += _rect(8, 238, 28, 392, 0, "none", "#f1d220", 3, ' stroke-dasharray="8 6"') + _rect(324, 238, 28, 392, 0, "none", "#f1d220", 3, ' stroke-dasharray="8 6"')
		_t(22, 420, "◀", 18, "#f1d220", F7)
		_t(338, 420, "▶", 18, "#f1d220", F7)
	o += _pk._nj()
	for m in h.mods:
		if _isR(m) and edit and m.get("inv", false) and not m.get("nin", false):
			o += _kruh(_pk._nx(m), MY + 8, 8, "none", "#2f6fd6", 2.2, ' stroke-dasharray="3 3"')
	o += _vr.rez()          # skriňa a prístroje ostávajú, keď sa menia žily
	# káble a žily
	var side := {"L": 0, "R": 0}
	var top0 := 650.0
	var volne := _volne_cesty()
	var navrchu := ""      # nepriložené a ťahané žily sú vždy nad ostatnými, aby sa dali chytiť
	for i in ws.size():
		var w: String = ws[i]
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var s: bool = h.el.odizolovany(id, w)
		var cc: Array = cs.filter(func(q): return q["w"] == w)
		var top := top0 if s else 600.0
		o += _plast(x, top, 720, _hex(int(h.IT[cc[0]["kabel"]].get("col", 0xd9d8d0))))
		if not s:
			o += _priechodka(x)
		if not s:
			continue
		for j in cc.size():
			var q: Dictionary = cc[j]
			var sx: float = x + (j - (q["n"] - 1) / 2.0) * 6
			if tah != null and tah["k"] == q["k"]:
				navrchu += _vr.rez({"f": _ziva_zila.bind(sx, top0, 70.0, 110.0, q["farba"], 9.0)})
				continue
			var tid = p.get(q["k"])
			var bar: bool = tid in ["N", "PE"]
			var ex: float = x + (j - (q["n"] - 1) / 2.0) * 22
			var ey := KONCE_Y
			if tid != null:
				if bar:
					var bp := _bar_pos(tid, q["k"], cs)
					ex = bp.x
					ey = bp.y
				else:
					var tp2 = _koniec_na(tid, q["k"])
					if tp2 != null:
						ex = tp2.x
						ey = tp2.y
			var routed: bool = tid != null and R.has(q["k"])
			var tip := ey + 12
			var d: String
			if routed:
				var sd2: String = R[q["k"]]
				var oo: float = (side[sd2] % 9) * 2.4 - 9.6
				side[sd2] += 1
				var dx := (22 + oo) if sd2 == "L" else (338 + oo)
				var by := 619 + oo * 0.5
				var chy := 250 + oo * 0.6
				tip = (ey - 12) if bar else (ey + 12)
				d = "M%s %s L%s %s L%s %s L%s %s L%s %s L%s %s" % [_f(sx), _f(top0), _f(sx), _f(by), _f(dx), _f(by), _f(dx), _f(chy), _f(ex), _f(chy), _f(ex), _f(tip)]
			elif volne.has(q["k"]):
				d = _zaoblena(volne[q["k"]])
			else:
				d = "M%s %s C%s %s %s %s %s %s" % [_f(sx), _f(top0), _f(sx), _f(top0 - 70), _f(ex), _f(ey + 110), _f(ex), _f(tip)]
			var loose: bool = tid != null and not routed
			if sel_w == q["k"]:
				o += _cesta(d, "#f1d220", 15, ' opacity="0.6"')
			elif loose:
				o += _cesta(d, "#ff8a00", 13, ' opacity="0.45"')
			if tid == null:
				navrchu += _zila(d, q["farba"]) + _hrot(ex, ey, tip)
			else:
				o += _zila(d, q["farba"]) + _hrot(ex, ey, tip)
	o += navrchu
	for i in ws.size():
		if h.el.odizolovany(id, ws[i]):
			o += _priechodka(360.0 * (i + 1) / (ws.size() + 1))
	o += _kabel_stitky(ws, cs)
	o += _pk._navrch   # štítky líšt N a PE nad žilami
	_pk._navrch = ""
	# tácka s novými prístrojmi visí na stene vedľa skrine – cez prístroje nikdy nevedú žily
	var tray := _tray()
	if edit and not tray.is_empty():
		var r := _tacka()
		o += _tien(r.position.x, r.position.y, r.size.x, r.size.y, 9, 1.5) + _rect(r.position.x, r.position.y, r.size.x, r.size.y, 9, "#3a4148", "#15171a", 1.4) + _rect(r.position.x + 1.4, r.position.y + 1.4, r.size.x - 2.8, r.size.y - 2.8, 8, "none", "#ffffff", 1, ' stroke-opacity="0.22"')
		var yt := r.position.y + 17
		for riadok in _zalom(JZ.t("Nové prístroje – potiahni na voľné miesto DIN lišty"), 11.0, F7, r.size.x - 16):
			_t(r.get_center().x, yt, riadok, 11, "#f1efe8", F7, "middle", r.size.x - 10)
			yt += 13
		var pr := _tray_rects()
		for i in pr.size():
			var t: String = E.I2M[pr[i][0]]
			var q: Rect2 = pr[i][1]
			o += _rect(r.position.x + 8, q.position.y - 5, r.size.x - 16, q.size.y + 24, 5, "#23282d", "#15171a", 1) + _rect(r.position.x + 9, q.end.y + 17.6, r.size.x - 18, 1, 0, "#ffffff", "", 1, ' fill-opacity="0.16"')
			if mdrag == null or mdrag.get("item") != pr[i][0] or int(h.inv[pr[i][0]]) > 1:
				o += _pk._modul({"id": "_", "t": t, "slot": 0, "in": [0, 0, 0], "on": false}, q.position.x, q.position.y + 1)
			var kus := int(h.inv[pr[i][0]])
			_t(q.get_center().x, q.end.y + 13, h.el.naco(t) + (" × %d" % kus if kus > 1 else ""), 10.5, "#f1efe8", F7, "middle", r.size.x - 18)
	if mdrag != null:
		o += _vr.rez({"f": _zivy_pristroj})
	if otvorenie < 1.0:
		_kryt_dy = -otvorenie * 680
		_kryt_a = 1 - otvorenie * 0.6
		o += _kryt_vrstva(SKRINA)
	for tx2 in _pk._texty:
		_texty.append(tx2)
	return o


## Plastová priechodka, ktorou kábel vchádza zdola do skrine.
func _priechodka(x: float) -> String:
	var y := 20.0 + SKRINA - 3.0
	var o := _rect(x - 24, y + 2, 48, 13, 3, "#000000", "", 1, ' fill-opacity="0.3"') + _rect(x - 23, y, 46, 12, 2.5, "#6d757c", "#3b4046", 0.9) + _rect(x - 23, y, 46, 12, 2.5, "url(#gTuba)")
	o += _rect(x - 19, y + 11.5, 38, 13, 3, "#7d858c", "#3b4046", 0.9) + _rect(x - 19, y + 11.5, 38, 13, 3, "url(#gTuba)")
	for i in 5:
		o += _rect(x - 15 + i * 7, y + 12.4, 1.2, 11, 0, "#000000", "", 1, ' fill-opacity="0.22"')
	return o


func _isR(m: Dictionary) -> bool:
	return m["t"] in ["rcbo", "rcbo3"]


## Tácka: vpravo od skrine, prístroje pod sebou.
func _tacka() -> Rect2:
	var hlavicka := 10.0 + 13.0 * _zalom(JZ.t("Nové prístroje – potiahni na voľné miesto DIN lišty"), 11.0, F7, TACKA_W - 16).size()
	return Rect2(TACKA_X, 100, TACKA_W, hlavicka + _tray().size() * TACKA_KROK + 6)


func _tray_rects() -> Array:
	var tray := _tray()
	var out: Array = []
	if tray.is_empty():
		return out
	var y := _tacka().end.y - 6 - tray.size() * TACKA_KROK + 7
	for i in tray.size():
		var tw: float = E.MT[E.I2M[tray[i]]]["w"] * SW
		out.append([tray[i], Rect2(TACKA_X + (TACKA_W - tw) / 2, y + i * TACKA_KROK, tw, 84)])
	return out


## Rozdelí nápis do riadkov, aby sa zmestil do danej šírky (v jednotkách kresby).
static func _zalom(t: String, vel: float, f: Font, sirka: float) -> Array:
	var riadky: Array = [""]
	for slovo in t.split(" ", false):
		var skus: String = slovo if riadky[-1] == "" else riadky[-1] + " " + slovo
		if riadky[-1] != "" and f.get_string_size(skus, HORIZONTAL_ALIGNMENT_LEFT, -1, int(vel * 4)).x > sirka * 4.0:
			riadky.append(slovo)
		else:
			riadky[-1] = skus
	return riadky


func _draw() -> void:
	# kresba sa vyrobí v skutočnom rozlíšení obrazovky (pri 1080p/1440p je plátno zväčšené),
	# inak by sa zväčšený obrázok rozmazal
	var ss := 1.0
	if get_viewport():
		ss = clampf(get_viewport().get_final_transform().get_scale().x, 1.0, 3.0)
	var mb := S * ss * zk
	var vel_b := Vector2i((_vb() * S * ss).round())
	if _plne:
		_vr.nastav(_zloz(), mb, zo, vel_b)
		_plne = false
		if _svg_dump != "":
			var img := Image.new()
			img.load_svg_from_string(_svg(), S * ss)
			img.save_png(_svg_dump)
	elif not _vr.ma(mb, zo, vel_b):
		_vr.nastav(_vr.vrstvy, mb, zo, vel_b)
	_vr.ozij()
	if not _stroj.is_empty():
		var ms := S * zk
		var w0: float = _stroj["w"]
		var rs := Rect2((Vector2(180.0 - w0 / 2.0, 20.0 + _lay()["bgH"] / 2.0 - w0 * float(_stroj["y"])) - zo) * ms, Vector2.ONE * w0 * ms)
		for q in [[10.0, 0.10], [5.0, 0.16]]:
			draw_texture_rect(_stroj["tex"], Rect2(rs.position + Vector2(q[0] * 0.4, q[0]) * ms, rs.size), false, Color(0, 0, 0, q[1]))
		draw_texture_rect(_stroj["tex"], rs, false, Color(0.9, 0.9, 0.9))
	_vr.kresli(self, ss, _kresli_snimku_krytu)
	# texty: kryt je navrchu, preto texty prekryté krytom vynecháme podľa poradia nižšie
	var kryt_spodok := -1.0
	if otvorenie < 1.0:
		kryt_spodok = (20.0 + _bg_h() if _kr.is_empty() else float(_kr["r1"].y)) + _kryt_dy + 6
	var texty := _texty
	for x in _vr.vrstvy:
		if not x.get("texty", []).is_empty():
			texty = texty + x["texty"]
	for t in texty:
		if not t[6] and kryt_spodok > 0 and t[0].y < kryt_spodok:
			continue   # text vnútri je zakrytý krytom
		var f: Font = t[4]
		var vel := PK.vel_pre(t, S * zk)
		var w := f.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel).x
		var pp: Vector2 = (t[0] - zo) * S * zk
		if t[5] == "middle":
			pp.x -= w / 2
		draw_string(f, pp, t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel, t[3])


## Kryt je snímka skutočného prístroja: mäkký tieň a snímka, skrutky sú vo vrstve nad ňou.
func _kresli_snimku_krytu() -> void:
	var m := S * zk
	var r := Rect2((_na_kryte(Vector2.ZERO) + Vector2(0, _kryt_dy) - zo) * m, Vector2.ONE * float(_kr["w"]) * m)
	for q in [[7.0, 0.10], [4.0, 0.14], [1.6, 0.18]]:
		draw_texture_rect(_kr["tex"], Rect2(r.position + Vector2(q[0] * 0.35, q[0]) * m, r.size), false, Color(0, 0, 0, q[1] * _kryt_a))
	draw_texture_rect(_kr["tex"], r, false, Color(1, 1, 1, _kryt_a))


## Skúška: --svg_dump=cesta uloží kresbu (bez textov) do PNG, ide aj bez grafiky.
static var _svg_dump := _z_prepinaca("--svg_dump=")


static func _z_prepinaca(zac: String) -> String:
	for x in OS.get_cmdline_user_args():
		if x.begins_with(zac):
			return x.substr(zac.length())
	return ""


# --- ovládanie ----------------------------------------------------------------------------

func _skrutka_pod(q: Vector2) -> Variant:
	var c: Dictionary = h.el.kryt(id)
	if otvorenie > 0.0:
		return null
	var b := _skrutky()
	for i in b.size():
		var v: int = c["s"][i]
		if ((c["st"] == "on" and v == 2) or (c["st"] == "loose" and v == 3)) and q.distance_to(b[i]) < 24:
			return i
	return null


## Kde je koniec žily (pôvodné súradnice) – na chytanie myšou.
func _konce() -> Dictionary:
	var out := {}
	var p: Dictionary = h.el.tp(id)
	var cs := _cs()
	var ws := _ws(cs)
	var lay := _lay() if (id != "panel" and a != "box") else {}
	var T: Array = h.el.svorky(id) if a == "box" else []
	var iso_k: Array = cs.filter(func(q): return p.get(q["k"]) == "X").map(func(q): return q["k"])
	for i in ws.size():
		var w: String = ws[i]
		if not h.el.odizolovany(id, w):
			continue
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var cc: Array = cs.filter(func(q): return q["w"] == w)
		for j in cc.size():
			var q: Dictionary = cc[j]
			var tid = p.get(q["k"])
			var e := Vector2(x + (j - (q["n"] - 1) / 2.0) * 22, KONCE_Y if id == "panel" else 392.0)
			if tid != null:
				if id == "panel":
					if tid in ["N", "PE"]:
						e = _bar_pos(tid, q["k"], cs)
					else:
						var tp2 = _koniec_na(tid, q["k"])
						if tp2 != null:
							e = tp2
				elif a == "box":
					if tid == "X":
						e = Vector2(296 + iso_k.find(q["k"]) * 26, 58)
					else:
						for t in T:
							if t["id"] == tid:
								e = Vector2(t["x"], t["y"])
				elif lay["pos"].has(tid):
					e = _slot_pt(lay, tid, q["k"], cs)
			out[q["k"]] = e
	return out


func _zila_pod(q: Vector2) -> Variant:
	var naj = null
	var nd := 16.0 if id == "panel" else (15.0 if a == "box" else 22.0)
	var k := _konce()
	for kk in k:
		var d: float = (k[kk] + Vector2(0, 4)).distance_to(q)
		if d < nd:
			nd = d
			naj = kk
	return naj


## Rozvádzač: priložená, ale neuložená žila pod myšou (na uloženie do žľabu).
func _volna_pod(q: Vector2) -> Variant:
	var volne := _volne_cesty()
	for k in volne:
		var b: PackedVector2Array = volne[k]
		for i in b.size() - 1:
			if Geometry2D.get_closest_point_to_segment(q, b[i], b[i + 1]).distance_to(q) < 11:
				return k
	return null


## Trasy priložených žíl v krabici a v rozvádzači (tam len tých, čo ešte nie sú v žľabe): zvislo z kábla,
## vo vlastnej dráhe nabok a zvislo na svorku. Poradie dráh sa volí tak, aby sa čo najmenej križovali.
func _volne_cesty() -> Dictionary:
	var out := {}
	var krab := a == "box"
	if id != "panel" and not krab:
		return out
	var p: Dictionary = h.el.tp(id)
	var R := _rt()
	var cs := _cs()
	var ws := _ws(cs)
	var kon := _konce()
	var lay: Array = h.el.box_layout(id) if krab else []
	var spodok := 142.0       # spodná hrana najnižšej svorky v krabici
	for l in lay:
		spodok = maxf(spodok, l["y"] + 54.0)
	var z: Array = []         # [kľúč, x pri kábli, x zvislice hore, zvyšok trasy až po svorku]
	var izo := 0
	for i in ws.size():
		if not h.el.odizolovany(id, ws[i]):
			continue
		var x: float = 360.0 * (i + 1) / (ws.size() + 1)
		var cc: Array = cs.filter(func(q): return q["w"] == ws[i])
		for j in cc.size():
			var k: String = cc[j]["k"]
			if not p.has(k) or not kon.has(k) or (tah != null and tah["k"] == k):
				continue
			if not krab and R.has(k):
				continue
			var e: Vector2 = kon[k] + Vector2(0, 12)
			var zv: Array = [e]
			if krab and p[k] == "X":
				# do izolácie hore vpravo vedie žila popri pravej stene krabice: pod svorkami sa vyhne skrutke veka,
				# potom ide medzi svorkami a stenou
				var bok := 344.0 - izo * 7.0
				izo += 1
				zv = [Vector2(bok, 151.0 - izo * 2.0), Vector2(bok + 14.0, 145.0 - izo * 2.0), Vector2(bok + 14.0, 79.0 - izo * 3.0), Vector2(e.x, 79.0 - izo * 3.0), e]
			elif krab:
				zv = _obchadzka(lay, str(p[k]), e)
			z.append([k, x + (j - (cc[j]["n"] - 1) / 2.0) * (9.0 if cc[j]["n"] < 4 else 7.0), zv[0].x, zv])
	if z.is_empty():
		return out
	z = _poradie_drah(z)
	var dole := 470.0 if krab else 650.0
	var y_hore := spodok + 26.0 if krab else 324.0
	var y_dole := 356.0 if krab else KONCE_Y - 10.0
	var krok := minf(15.0, (y_dole - y_hore) / z.size())
	var y0 := (y_dole + y_hore) / 2.0 - krok * (z.size() - 1) / 2.0
	for i in z.size():
		var y := y0 + i * krok
		var b := PackedVector2Array([Vector2(z[i][1], dole)])
		if absf(z[i][2] - z[i][1]) < 16.0:
			# takmer rovno: namiesto schodíka mierny oblúk
			var pol := minf(46.0, y_dole - y_hore)
			b.append(Vector2(z[i][1], y + pol))
			b.append(Vector2(z[i][2], maxf(y - pol, y_hore - 20.0)))
		else:
			b.append(Vector2(z[i][1], y))
			b.append(Vector2(z[i][2], y))
		b.append_array(PackedVector2Array(z[i][3]))
		out[z[i][0]] = b
	return out


## Koniec trasy na svorku v krabici: keď je pod ňou iná svorka, žila ju obíde z boku – nejde cez ňu.
func _obchadzka(lay: Array, tid: String, e: Vector2) -> Array:
	var cast := tid.split(":")
	var moja = null
	for l in lay:
		if cast.size() == 3 and str(l["w"]["id"]) == cast[1]:
			moja = l
	if moja == null:
		return [e]
	for l in lay:
		if l["y"] > moja["y"] + 30.0 and e.x > l["x"] - 5.0 and e.x < l["x"] + l["wd"] + 5.0:
			var d := int(cast[2])
			var vlavo: float = l["x"] - 8.0 - d * 7.0
			var vpravo: float = l["x"] + l["wd"] + 8.0 + d * 7.0
			var gx := vlavo if e.x - vlavo < vpravo - e.x and vlavo > 4.0 else vpravo
			var gy: float = moja["y"] + 60.0 + d * 3.0
			return [Vector2(gx, gy), Vector2(e.x, gy), e]
	return [e]


## Zoradí dráhy zhora nadol. Žila = [kľúč, x dole, x hore, …]; skúša presunúť každú žilu na lepšie miesto,
## kým to uberá kríženia alebo miesta, kde by dve žily bežali po sebe.
func _poradie_drah(z: Array) -> Array:
	z.sort_custom(func(m, n): return absf(m[2] - m[1]) > absf(n[2] - n[1]))
	var n := z.size()
	var cena: Array = []      # cena[i][j] = koľko prekáža, keď má žila i vyššiu dráhu než j
	for i in n:
		var r := PackedInt32Array()
		for j in n:
			var c := 0
			if i != j:
				var m0: float = minf(z[i][1], z[i][2])
				var m1: float = maxf(z[i][1], z[i][2])
				var n0: float = minf(z[j][1], z[j][2])
				var n1: float = maxf(z[j][1], z[j][2])
				if z[i][1] > n0 - 4.0 and z[i][1] < n1 + 4.0:
					c += 2         # spodná zvislica žily i pretne dráhu j
				if z[j][2] > m0 - 4.0 and z[j][2] < m1 + 4.0:
					c += 2         # horná zvislica žily j pretne dráhu i
				if absf(z[i][1] - z[j][2]) < 7.0:
					c += 5         # zvislice by išli po sebe
			r.append(c)
		cena.append(r)
	var por: Array = range(n)
	for kolo in 12:
		var zmena := false
		for zdroj in n:
			var v: int = por[zdroj]
			var naj := 0
			var kam := zdroj
			var d := 0
			for c in range(zdroj + 1, n):
				d += cena[por[c]][v] - cena[v][por[c]]
				if d < naj:
					naj = d
					kam = c
			d = 0
			for c in range(zdroj - 1, -1, -1):
				d += cena[v][por[c]] - cena[por[c]][v]
				if d < naj:
					naj = d
					kam = c
			if kam != zdroj:
				por.remove_at(zdroj)
				por.insert(kam, v)
				zmena = true
		if not zmena:
			break
	return por.map(func(i): return z[i])


## Lomená čiara so zaoblenými rohmi – drôt sa neohýba do ostrého uhla.
func _zaoblena(b: PackedVector2Array, r := 14.0) -> String:
	var d := "M%s %s" % [_f(b[0].x), _f(b[0].y)]
	for i in range(1, b.size() - 1):
		var a1 := b[i - 1] - b[i]
		var a2 := b[i + 1] - b[i]
		var q := minf(r, minf(a1.length(), a2.length()) / 2.0)
		if q < 0.6:
			continue
		var p1 := b[i] + a1.normalized() * q
		var p2 := b[i] + a2.normalized() * q
		d += " L%s %s Q%s %s %s %s" % [_f(p1.x), _f(p1.y), _f(b[i].x), _f(b[i].y), _f(p2.x), _f(p2.y)]
	return d + " L%s %s" % [_f(b[-1].x), _f(b[-1].y)]


func _prirad(k: String, tid) -> void:
	var p: Dictionary = h.el.tp(id)
	if tid == null:
		p.erase(k)
		_rt().erase(k)
		zmena.emit()
		return
	if id == "panel" and str(tid).begins_with("o:"):
		var mc = h.el.modul(str(tid).split(":")[1])
		if mc != null and not mc.get("inv", false) and mc.get("pre") == null:
			# pod svorkou už je kábel iného okruhu (kotol, kuchyňa…), dva okruhy na jeden istič nepatria
			h.ui.oznam(JZ.t("Pod týmto ističom (%s) je už iný okruh domu. Žilu zapoj pod istič svojho obvodu.") % (JZ.t(str(mc.get("lbl", ""))) if str(mc.get("lbl", "")) != "" else JZ.t("iný obvod")))
			zmena.emit()
			return
	var cap: int = h.el.kapacita(id, str(tid), k)
	var obs := 0
	for kk in p:
		if p[kk] == tid and kk != k:
			obs += 1
	if obs >= cap:
		h.ui.oznam(JZ.t("Táto svorka je už plná.") if a != "box" else JZ.t("Táto dierka je už obsadená."))
		zmena.emit()
		return
	p[k] = tid
	if h.zv:
		h.zv.hraj("cvak", -12.0, 0.8)
	if id != "panel" and a != "box":
		var lay := _lay()
		if lay["pos"].has(tid) and not lay["pos"][tid]["t"].get("iso", false):
			_skrutkuj_kratko(_slot_pt(lay, tid, k, _cs()) + Vector2(0, -36))
	elif id == "panel":
		var e = _konce().get(k)
		if e != null:
			_skrutkuj_kratko(e)
	zmena.emit()


func _skrutkuj_kratko(bod: Vector2) -> void:
	sd = bod
	_spusti(0.5, Callable(), func(): sd = null)


func _pusti_zilu(k: String, q: Vector2) -> void:
	if id == "panel":
		var best = null
		var bd := 18.0
		var bhit := false
		for t in h.el.svorky(id):
			var tid: String = t["id"]
			var dd: float
			if tid in ["N", "PE"]:
				var b := _bar(tid)
				dd = 0.0 if (q.x > b[0] - 6 and q.x < b[1] + 6 and abs(q.y - b[2]) < 16) else 99.0
			else:
				var pt = _term_pt(tid)
				if pt == null:
					continue
				dd = q.distance_to(pt)
			if dd < bd:
				bd = dd
				best = tid
		if best in ["N", "PE"]:
			# dierku na lište si vyberáš sám (ako v pôvodnej hre)
			var bb := _bar(best)
			var hi := clampi(roundi((q.x - (bb[0] + 14)) / 16.0), 0, 5)
			var u := _bar_used(best)
			if u.has(hi) and u[hi] != k:
				h.ui.oznam(JZ.t("Táto dierka na lište je už obsadená. Vyber inú."))
				zmena.emit()
				prekresli()
				return
			h.bh[k] = hi
		_prirad(k, best)
		return
	if a == "box":
		var best2 = null
		var bd2 := 14.0
		for t in h.el.svorky(id):
			var dd2: float
			if t.get("iso", false):
				dd2 = 0.0 if (q.x > t["x0"] - 4 and q.x < t["x1"] + 4 and abs(q.y - t["y"]) < 18) else 99.0
			else:
				dd2 = q.distance_to(Vector2(t["x"], t["y"]))
			if dd2 < bd2:
				bd2 = dd2
				best2 = t["id"]
		_prirad(k, best2)
		if best2 != null and h.zv:
			h.zv.hraj("cvak", -10.0, 1.4)
		return
	var lay := _lay()
	var best3 = null
	for tid2 in lay["pos"]:
		var P: Dictionary = lay["pos"][tid2]
		if abs(q.x - P["x"]) < P["w"] / 2 + 4 and q.y > P["y"] - 50 and q.y < P["y"] + 60:
			best3 = tid2
	_prirad(k, best3)


func _q(pos: Vector2) -> Vector2:
	return pos / (S * zk) + zo


func _obmedz() -> void:
	var vb := _vb()
	var v0 := _vb0()
	zo.x = clamp(zo.x, v0.x, v0.x + vb.x - vb.x / zk)
	zo.y = clamp(zo.y, v0.y, v0.y + vb.y - vb.y / zk)


func _gui_input(e: InputEvent) -> void:
	# priblíženie a posun ako v pôvodnej hre
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var q1 := _q(e.position)
		var k0 := zk
		zk = clamp(zk * (1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), 1.0, 3.0)
		zo = q1 - (q1 - zo) * k0 / zk
		_obmedz()
		accept_event()
		prekresli()
		return
	# dotyková plocha na Macu neposiela koliesko: dva prsty od seba priblížia, posun dvoma prstami posúva
	if e is InputEventMagnifyGesture:
		var q2 := _q(e.position)
		var k1 := zk
		zk = clamp(zk * e.factor, 1.0, 3.0)
		zo = q2 - (q2 - zo) * k1 / zk
		_obmedz()
		accept_event()
		prekresli()
		return
	if e is InputEventPanGesture:
		accept_event()
		if zk > 1.0:
			zo += e.delta * 8.0 / (S * zk)
			_obmedz()
			prekresli()
		return
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		accept_event()
		if e.pressed and e.double_click and e.button_index == MOUSE_BUTTON_RIGHT:
			zk = 1.0
			zo = _vb0()
			_pan = null
			prekresli()
		elif e.pressed:
			_pan = e.position
		else:
			_pan = null
		return
	if e is InputEventMouseMotion and _pan != null:
		zo -= e.relative / (S * zk)
		_obmedz()
		accept_event()
		prekresli()
		return
	if e is InputEventMouseMotion:
		var q0: Vector2 = _q(e.position)
		if tah != null:
			tah["pos"] = q0 - Vector2(0, 4)
			queue_redraw()
		elif wdrag != null:
			var wd := 16.0 + int(wdrag["w"]["n"]) * 14
			wdrag["w"]["x"] = clamp(q0.x - wdrag["dx"], 4.0, 344.0 - wd)
			wdrag["w"]["y"] = clamp(q0.y - wdrag["dy"], 84.0, 226.0)
			prekresli()
		elif jdrag != null:
			jdrag["pos"] = q0
			queue_redraw()
		elif mdrag != null:
			mdrag["pos"] = q0
			queue_redraw()
		return
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var q: Vector2 = _q(e.position)
	accept_event()
	if e.pressed:
		_stlac(q)
	else:
		_pusti(q)


func _stlac(q: Vector2) -> void:
	if anim != null:
		return
	var si = _skrutka_pod(q)
	if si != null:
		_toc_skrutku(si)
		return
	var c: Dictionary = h.el.kryt(id)
	if c["st"] != "off":
		if c["st"] == "on":
			h.ui.oznam(JZ.t("Najprv odskrutkuj kryt: klikni na skrutky.") if a != "box" else JZ.t("Najprv odskrutkuj veko krabice: klikni na skrutky."))
		return
	if a == "box" and _stlac_box(q):
		return
	if id == "panel" and _stlac_panel(q):
		return
	var k = _zila_pod(q)
	if k == null:
		if id == "panel" and sel_w != null:
			sel_w = null
			prekresli()
		return
	tah = {"k": k, "pos": q - Vector2(0, 4), "start": q}
	var p: Dictionary = h.el.tp(id)
	p.erase(k)
	_rt().erase(k)
	sel_w = null
	prekresli()


func _pusti(q: Vector2) -> void:
	if wdrag != null:
		var d: Dictionary = wdrag
		wdrag = null
		var wd := 16.0 + int(d["w"]["n"]) * 14
		for o in h.el.box_layout(id):
			if o["w"] == d["w"]:
				continue
			if d["w"]["x"] < o["x"] + o["wd"] + 4 and d["w"]["x"] + wd + 4 > o["x"] and d["w"]["y"] < o["y"] + 58 and d["w"]["y"] + 58 > o["y"]:
				d["w"]["x"] = d["x0"]
				d["w"]["y"] = d["y0"]
				h.ui.oznam(JZ.t("Tam už je iná svorka."))
				break
		zmena.emit()
		prekresli()
		return
	if jdrag != null:
		var j: Dictionary = jdrag
		jdrag = null
		var ph := 0
		for kk in [1, 2, 3]:
			if abs(j["pos"].y - BUSY[kk]) < 7 and j["pos"].x > RX + 4 * SW - 4:
				ph = kk
		if j["pos"].distance_to(j["start"]) < 4:
			ph = (int(j["m"]["in"][j["p"]]) % 3) + 1   # klik = ďalšia fáza
		j["m"]["in"][j["p"]] = ph
		if ph > 0:
			_skrutkuj_kratko(Vector2(_pk._mx(j["m"], j["p"]), MY + 8))
		zmena.emit()
		prekresli()
		return
	if mdrag != null:
		var md: Dictionary = mdrag
		mdrag = null
		var t: String = md["t"]
		var w: int = E.MT[t]["w"]
		var m = md.get("m")
		if md["pos"].y > MY - 30 and md["pos"].y < MY + 110 and md["pos"].x < TACKA_X - 12:
			var s: int = clampi(roundi((md["pos"].x - RX) / SW - w / 2.0), 4, 12 - w)
			var o: Array = h.el.obsadenie(m)
			var volne := true
			for x in range(s, s + w):
				if o[x] != null:
					volne = false
			if volne:
				if m != null:
					m["slot"] = s
				else:
					h.el.osad(md["item"], s)
				if h.zv:
					h.zv.hraj("montaz", -6.0)
				h.ui.oznam(JZ.t("%s je na DIN lište na pozícii %d, vo vypnutej polohe.") % [E.MT[t]["n"], s + 1])
			else:
				h.ui.oznam(JZ.t("Tu nie je dosť voľného miesta na DIN lište."))
		elif m != null:
			h.el.vyber(m)
			h.ui.oznam(JZ.t("%s je dole z lišty, späť v inventári.") % E.MT[t]["n"])
		zmena.emit()
		prekresli()
		return
	if tah != null:
		var k: String = tah["k"]
		var pos: Vector2 = tah["pos"]
		var klik: bool = (pos + Vector2(0, 4)).distance_to(tah["start"]) < 5
		tah = null
		if klik and id == "panel":
			h.el.tp(id).erase(k)
		_pusti_zilu(k, pos)
		prekresli()


func _stlac_box(q: Vector2) -> bool:
	# pridať WAGO
	for i in E.WG.size():
		var x := 24.0 + i * 62
		if Rect2(x - 2, 44, 60, 34).has_point(q):
			var n: int = E.WG[i]
			h.wgid += 1
			var w := {"id": "g%d%s" % [h.wgid, char(97 + randi() % 26) + char(97 + randi() % 26)], "n": n}
			var zoz: Array = h.el.box_wago(id)
			zoz.append(w)
			var lay: Array = h.el.box_layout(id)
			var posl: Dictionary = lay[lay.size() - 1]
			var koliz := false
			for o in lay.slice(0, lay.size() - 1):
				if posl["x"] < o["x"] + o["wd"] + 1 and posl["x"] + posl["wd"] + 1 > o["x"] and posl["y"] < o["y"] + 60 and posl["y"] + 60 > o["y"]:
					koliz = true
			if posl["y"] > 220 or koliz:
				zoz.erase(w)
				h.ui.oznam(JZ.t("V krabici už nie je miesto na ďalšiu svorku."))
			else:
				h.set_meta("wago_sel", n)
				if h.zv:
					h.zv.hraj("cvak", -8.0, 1.6)
			zmena.emit()
			prekresli()
			return true
	var p: Dictionary = h.el.tp(id)
	for l in h.el.box_layout(id):
		var used := false
		for kk in p:
			if str(p[kk]).begins_with("w:%s:" % l["w"]["id"]):
				used = true
		# zmazať nevyužitú
		if not used and Vector2(l["x"] + l["wd"] - 2, l["y"] - 2).distance_to(q) < 14:
			h.el.box_wago(id).erase(l["w"])
			zmena.emit()
			prekresli()
			return true
	# posun WAGO (chytiť za hornú časť)
	if _zila_pod(q) == null:
		var lay2: Array = h.el.box_layout(id)
		for l2 in lay2:
			if Rect2(l2["x"], l2["y"], l2["wd"], 26).has_point(q):
				for o2 in lay2:
					o2["w"]["x"] = o2["x"]
					o2["w"]["y"] = o2["y"]
				wdrag = {"w": l2["w"], "dx": q.x - l2["x"], "dy": q.y - l2["y"], "x0": l2["x"], "y0": l2["y"]}
				return true
	return false


func _stlac_panel(q: Vector2) -> bool:
	# žľab: uložiť vybranú žilu
	if sel_w != null and q.y > 236 and q.y < 636 and (q.x < 48 or q.x > 312):
		_rt()[sel_w] = "L" if q.x < 48 else "R"
		sel_w = null
		if h.zv:
			h.zv.hraj("cvak", -14.0, 1.2)
		zmena.emit()
		prekresli()
		return true
	# priložená žila mimo žľabu: vybrať na uloženie
	var vz = _volna_pod(q)
	if vz != null and _zila_pod(q) == null:
		sel_w = null if sel_w == vz else vz
		if h.zv:
			h.zv.hraj("cvak", -16.0, 1.4)
		prekresli()
		return true
	# N chrániča
	for m in h.mods:
		if _isR(m) and m.get("inv", false) and Vector2(_pk._nx(m), MY + 8).distance_to(q) < 11:
			m["nin"] = not m.get("nin", false)
			if m["nin"]:
				_skrutkuj_kratko(Vector2(_pk._nx(m), MY + 8))
				h.ui.oznam(JZ.t("Vstup N chrániča %s je prepojený s nulovou lištou. Nulák obvodu daj na jeho spodnú svorku N.") % E.znacka(m["t"]), 4.2)
			zmena.emit()
			prekresli()
			return true
	# vstup ističa -> fázová lišta
	for m2 in h.mods:
		if m2["t"] == "main" or not m2.get("inv", false):
			continue
		for ph in E.MT[m2["t"]]["ph"]:
			if Vector2(_pk._mx(m2, ph), MY + 8).distance_to(q) < 11:
				jdrag = {"m": m2, "p": ph, "pos": q, "start": q}
				prekresli()
				return true
	# tácka: nový prístroj
	for tr in _tray_rects():
		if tr[1].has_point(q):
			mdrag = {"item": tr[0], "t": E.I2M[tr[0]], "pos": q}
			prekresli()
			return true
	# posun nového prístroja (len kým k nemu nie sú pripojené žily)
	if _zila_pod(q) == null:
		for m3 in h.mods:
			if m3["t"] == "main":
				continue
			var w: float = E.MT[m3["t"]]["w"] * SW
			if Rect2(RX + m3["slot"] * SW + 2, MY + 22, w - 4, 44).has_point(q):
				if not m3.get("inv", false):
					h.ui.oznam(JZ.t("Tento istič (%s) patrí k inej časti domu. Nechaj ho na mieste.") % (JZ.t(str(m3.get("lbl", ""))) if str(m3.get("lbl", "")) != "" else JZ.t("iný obvod")))
					return true
				var pripojene := false
				for kk in h.el.tp(id):
					var v := str(h.el.tp(id)[kk])
					if v.begins_with("o:%s:" % m3["id"]) or v == "n:" + m3["id"]:
						pripojene = true
				if pripojene:
					h.ui.oznam(JZ.t("Na tomto prístroji sú už žily. Najprv ich odpoj, potom ho môžeš posunúť."))
					return true
				mdrag = {"m": m3, "t": m3["t"], "pos": q}
				prekresli()
				return true
	return false


## len pre test: pohyb myši v pôvodných súradniciach
func _gui_input_pohyb(q: Vector2) -> void:
	if tah != null:
		tah["pos"] = q


## Kam preskočí kurzor krížom ovládača (miestne súradnice): skrutky krytu, konce žíl, svorky, tlačidlá v krabici a žľaby.
func body_ovladaca() -> Array:
	var b: Array = []
	if h.el.kryt(id)["st"] != "off":
		b.append_array(_skrutky())
	else:
		for k in _konce().values():
			b.append(k + Vector2(0, 4))
		if a == "box":
			for i in E.WG.size():
				b.append(Vector2(52.0 + i * 62, 61))
			for t in h.el.svorky(id):
				b.append(Vector2(296, 60) if t["id"] == "X" else Vector2(t["x"], t["y"] + 2))
		elif id == "panel":
			for t in h.el.panel_svorky():
				b.append(_bar_pos(t["id"], "") if t["id"] in ["N", "PE"] else _term_pt(t["id"]))
			for m in h.mods:
				if m.get("inv", false):
					for ph in E.MT[m["t"]]["ph"]:
						b.append(Vector2(_pk._mx(m, ph), MY + 8))
					if _isR(m):
						b.append(Vector2(_pk._nx(m), MY + 8))
			for t in _tray_rects():
				b.append((t[1] as Rect2).get_center())
			if mdrag != null:
				for s in h.el.volne_sloty(mdrag["t"]):
					b.append(Vector2(RX + (s + E.MT[mdrag["t"]]["w"] / 2.0) * SW, MY + 40))
			if jdrag != null:
				for f in [1, 2, 3]:
					b.append(Vector2(_pk._mx(jdrag["m"], jdrag["p"]), BUSY[f]))
			for c in _volne_cesty().values():
				b.append((c[1] + c[2]) / 2.0)
			if sel_w != null:
				b.append_array([Vector2(36, 420), Vector2(324, 420)])
		else:
			for p in _lay()["pos"].values():
				b.append(Vector2(p["x"], p["y"] + 28))
	return b.filter(func(q): return q is Vector2).map(func(q): return (q - zo) * S * zk)
