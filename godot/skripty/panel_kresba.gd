extends Control
const JZ := preload("res://skripty/jazyk.gd")
## Vnútro rozvádzača nakreslené presne ako v pôvodnej hre (rovnaké súradnice,
## farby a tvary): prívodná svorkovnica, hlavný vypínač, fázové lišty L1–L3,
## DIN lišta s prístrojmi (svorky 1/2, páčka, indikátor) a lišty N a PE.
## Tvary sa skladajú do SVG a vykreslia naraz, texty sa kreslia písmom Barlow.
## Klik na prístroj ho zapne/vypne, klik na vstup nového ističa ho prepojí na fázu,
## klik na voľné miesto osadí istič z inventára. V režime merania sa klikajú dva body.

const E := preload("res://skripty/elektrina.gd")
const F8 := preload("res://pisma/Barlow-ExtraBold.ttf")
const F7 := preload("res://pisma/Barlow-SemiBold.ttf")
const FC := preload("res://pisma/BarlowCondensed-ExtraBold.ttf")
const NADPIS := FC

var S := 1.9                      # mierka: pôvodná kresba má šírku 360
const RX := 20.0
const SW := 320.0 / 12.0
const MY := 120.0
const BUSY := [0.0, 78.0, 94.0, 110.0]
const PHC := ["", "#a0622d", "#1f1f1f", "#8a9096"]

var h
var meranie := false:
	set(v):
		meranie = v
		_velkost()
var mA = null
var mB = null
var volt = null
signal zmena

var sonda := {"A": null, "B": null}   # kam sú priložené hroty (id meracieho bodu)
var sonda_h := {"A": 1, "B": 4}        # ktorá skrutka na lište N/PE
var _tah = null                        # {p, pos} pri ťahaní hrotu
const LISTY := {"N": [40.0, 172.0, 292.0], "PE": [188.0, 320.0, 292.0]}
const TX := 180.0
const TY := 470.0

var _vr          # hotové vrstvy kresby (vrstvy.gd); keď prístroje kreslí obrazovka zapájania, ostáva prázdne
var _plne := true               # od posledného kreslenia sa zmenilo aj niečo iné než ťahaný hrot
var _paky := {}   # id prístroja → poloha páčky počas prepnutia (0 vypnutá, 1 zapnutá)
var _texty: Array = []
## Časti kresby, ktoré musia byť nad žilami (podklad štítkov líšt) – pridajú sa až na koniec.
var _navrch := ""
var _vyska := 330.0


## Prechody farieb pre realistický vzhľad: plast krabice, dno, valcový lesk káblov,
## kovové hlavy skrutiek, meď, priesvitné telo WAGO, oranžové páčky, lesk na hrane.
const DEFS := '<defs>' + \
	'<linearGradient id="gSk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#aab0b6"/><stop offset="1" stop-color="#7a8086"/></linearGradient>' + \
	'<radialGradient id="gDno" cx="0.5" cy="0.42" r="0.78"><stop offset="0" stop-color="#8d9399"/><stop offset="1" stop-color="#585d63"/></radialGradient>' + \
	'<linearGradient id="gTuba" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#000" stop-opacity="0.42"/><stop offset="0.28" stop-color="#000" stop-opacity="0.06"/><stop offset="0.4" stop-color="#fff" stop-opacity="0.34"/><stop offset="0.52" stop-color="#fff" stop-opacity="0.04"/><stop offset="0.8" stop-color="#000" stop-opacity="0.12"/><stop offset="1" stop-color="#000" stop-opacity="0.48"/></linearGradient>' + \
	'<linearGradient id="gLesk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0.42"/><stop offset="0.55" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.16"/></linearGradient>' + \
	'<radialGradient id="gKov" cx="0.38" cy="0.32" r="0.75"><stop offset="0" stop-color="#f6f8fa"/><stop offset="0.5" stop-color="#c2c8ce"/><stop offset="1" stop-color="#737b83"/></radialGradient>' + \
	'<radialGradient id="gMed" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#ffd9ad"/><stop offset="0.45" stop-color="#e0995a"/><stop offset="1" stop-color="#8f5221"/></radialGradient>' + \
	'<linearGradient id="gWago" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f6f8fa"/><stop offset="0.5" stop-color="#e2e7eb"/><stop offset="1" stop-color="#b9c1c8"/></linearGradient>' + \
	'<linearGradient id="gPaka" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#c4600a"/><stop offset="0.35" stop-color="#ffab45"/><stop offset="1" stop-color="#d06c0c"/></linearGradient>' + \
	'<linearGradient id="gKryt" x1="0" y1="0" x2="0.35" y2="1"><stop offset="0" stop-color="#c0c6cc"/><stop offset="1" stop-color="#868c92"/></linearGradient>' + \
	'<linearGradient id="gBiely" x1="0" y1="0" x2="0.25" y2="1"><stop offset="0" stop-color="#fdfcf9"/><stop offset="1" stop-color="#d9d6cc"/></linearGradient>' + \
	'<linearGradient id="gPodklad" x1="0" y1="0" x2="0.2" y2="1"><stop offset="0" stop-color="#f0eee8"/><stop offset="1" stop-color="#cfccc2"/></linearGradient>' + \
	'<linearGradient id="gDiera" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#000"/><stop offset="1" stop-color="#3a3f45"/></linearGradient>' + \
	'<linearGradient id="gModul" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#d8d6cf"/><stop offset="0.18" stop-color="#fbfaf7"/><stop offset="0.7" stop-color="#f0eee8"/><stop offset="1" stop-color="#c9c6bd"/></linearGradient>' + \
	'<linearGradient id="gPlech" x1="0" y1="0" x2="0.12" y2="1"><stop offset="0" stop-color="#dde1e3"/><stop offset="1" stop-color="#b7bdc1"/></linearGradient>' + \
	'<linearGradient id="gRal" x1="0" y1="0" x2="0.2" y2="1"><stop offset="0" stop-color="#eceeee"/><stop offset="0.5" stop-color="#d3d7d8"/><stop offset="1" stop-color="#b3b9bb"/></linearGradient>' + \
	'<linearGradient id="gMosadz" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f3dc9a"/><stop offset="0.3" stop-color="#d9b45c"/><stop offset="0.75" stop-color="#b58a38"/><stop offset="1" stop-color="#8a6625"/></linearGradient>' + \
	'<linearGradient id="gNos" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="0.12" stop-color="#f7f6f2"/><stop offset="0.9" stop-color="#ebe9e2"/><stop offset="1" stop-color="#c8c5bb"/></linearGradient>' + \
	'<linearGradient id="gPlece" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e9e7e0"/><stop offset="0.24" stop-color="#d2cfc6"/><stop offset="0.76" stop-color="#d2cfc6"/><stop offset="1" stop-color="#b9b6ac"/></linearGradient>' + \
	'<radialGradient id="gVeko" cx="0.38" cy="0.3" r="0.85"><stop offset="0" stop-color="#ffffff"/><stop offset="0.55" stop-color="#f0eee8"/><stop offset="1" stop-color="#cfccc2"/></radialGradient>' + \
	'<radialGradient id="gKrabica" cx="0.5" cy="0.44" r="0.56"><stop offset="0" stop-color="#9aa0a6"/><stop offset="0.7" stop-color="#7b8187"/><stop offset="0.93" stop-color="#565b61"/><stop offset="1" stop-color="#3f4449"/></radialGradient>' + \
	'<linearGradient id="gStena" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5d6268"/><stop offset="0.45" stop-color="#8d9399"/><stop offset="1" stop-color="#b9bec3"/></linearGradient>' + \
	'<linearGradient id="gDin" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e3e7ea"/><stop offset="0.35" stop-color="#a9b1b8"/><stop offset="0.65" stop-color="#8b939b"/><stop offset="1" stop-color="#c6ccd1"/></linearGradient>' + \
	'<linearGradient id="gZlab" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#6a7178"/><stop offset="0.14" stop-color="#8f979e"/><stop offset="0.5" stop-color="#838b92"/><stop offset="0.86" stop-color="#8f979e"/><stop offset="1" stop-color="#5d646b"/></linearGradient>' + \
	'<linearGradient id="gZlta" x1="0" y1="0" x2="0.3" y2="1"><stop offset="0" stop-color="#ffe55a"/><stop offset="0.55" stop-color="#f2cf1c"/><stop offset="1" stop-color="#c9a40a"/></linearGradient>' + \
	'<linearGradient id="gGuma" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3a3d42"/><stop offset="1" stop-color="#16181b"/></linearGradient>' + \
	'<linearGradient id="gLcd" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2c3d33"/><stop offset="1" stop-color="#16231c"/></linearGradient>' + \
	'<linearGradient id="gSklo" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0.22"/><stop offset="0.45" stop-color="#fff" stop-opacity="0.06"/><stop offset="0.46" stop-color="#fff" stop-opacity="0"/></linearGradient>' + \
	'<linearGradient id="gHrot" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#8e969d"/><stop offset="0.4" stop-color="#f4f6f8"/><stop offset="1" stop-color="#7d858c"/></linearGradient>' + \
	'<radialGradient id="gLedR"><stop offset="0" stop-color="#ffd2cc"/><stop offset="0.45" stop-color="#ff3b30"/><stop offset="1" stop-color="#ff3b30" stop-opacity="0"/></radialGradient>' + \
	'<radialGradient id="gLedZ"><stop offset="0" stop-color="#d8ffe0"/><stop offset="0.45" stop-color="#3bd35a"/><stop offset="1" stop-color="#3bd35a" stop-opacity="0"/></radialGradient>' + \
	'</defs>'


## Šikmé zelenožlté pruhy presne orezané na obdĺžnik (konvexný mnohouholník voči okrajom).
static func pruhy_pe(x0: float, y0: float, w: float, hh: float) -> String:
	var o := ""
	var x := x0 - hh
	while x < x0 + w:
		var pts: Array = [Vector2(x, y0 + hh), Vector2(x + 6, y0 + hh), Vector2(x + 6 + hh, y0), Vector2(x + hh, y0)]
		for hr in [[0, x0, 1.0], [0, x0 + w, -1.0], [1, y0, 1.0], [1, y0 + hh, -1.0]]:
			var nove: Array = []
			for i in pts.size():
				var a: Vector2 = pts[i]
				var b: Vector2 = pts[(i + 1) % pts.size()]
				var da: float = (a[hr[0]] - hr[1]) * hr[2]
				var db: float = (b[hr[0]] - hr[1]) * hr[2]
				if da >= 0.0:
					nove.append(a)
				if (da >= 0.0) != (db >= 0.0):
					nove.append(a.lerp(b, da / (da - db)))
			pts = nove
			if pts.is_empty():
				break
		if pts.size() >= 3:
			o += '<polygon points="%s" fill="#f1d220"/>' % " ".join(pts.map(func(v): return str(snappedf(v.x, 0.01)) + "," + str(snappedf(v.y, 0.01))))
		x += 12
	return o


## Kovová hlava skrutky svorky s krížovou drážkou.
func _skr(x: float, y: float, r: float, uhol: float) -> String:
	var d := r * 0.66
	var t := maxf(1.1, r * 0.26)
	var o := _kruh(x, y + 0.8, r + 0.4, "#000000", "", 1, ' fill-opacity="0.3"') + _kruh(x, y, r, "url(#gKov)", "#4a5057", 0.8)
	return o + '<g transform="rotate(%s %s %s)">' % [_f(uhol), _f(x), _f(y)] + _rect(x - d, y - t / 2, d * 2, t, 0, "#3a4046") + _rect(x - t / 2, y - d, t, d * 2, 0, "#3a4046") + "</g>"


## Zmenili sa prístroje alebo meranie: poskladať kresbu nanovo. Kým sa len ťahá hrot, stačí queue_redraw().
func prekresli() -> void:
	_plne = true
	queue_redraw()


func nastav(hra) -> void:
	h = hra
	_plne = true
	_velkost()


func _velkost() -> void:
	_vyska = 560.0 if meranie else 330.0
	S = 1.25 if meranie else 1.9
	custom_minimum_size = Vector2(360.0, _vyska) * S


# --- geometria (pôvodné súradnice) ---------------------------------------------

func _isR(m: Dictionary) -> bool:
	return m["t"] in ["rcbo", "rcbo3"]


func _pw(m: Dictionary) -> float:
	return SW if _isR(m) else E.MT[m["t"]]["w"] * SW / E.MT[m["t"]]["ph"]


func _mx(m: Dictionary, p: int) -> float:
	return RX + m["slot"] * SW + (p + 0.5) * _pw(m)


func _nx(m: Dictionary) -> float:
	return _mx(m, E.MT[m["t"]]["ph"])


func _main() -> Dictionary:
	for m in h.mods:
		if m["t"] == "main":
			return m
	return {"id": "main", "t": "main", "slot": 0, "in": [1, 2, 3], "on": true}


func _zap(m: Dictionary) -> bool:
	return h.hlavny if m["t"] == "main" else bool(m["on"])


func _body() -> Dictionary:
	# meracie body (v pôvodných súradniciach)
	var o := {}
	var mn := _main()
	for ph in [1, 2, 3]:
		o["IN%d" % ph] = Vector2(_mx(mn, ph - 1), 40)
	for m in h.mods:
		for p in E.MT[m["t"]]["ph"]:
			o["o:%s:%d" % [m["id"], p]] = Vector2(_mx(m, p), MY + (70.0 if m["t"] == "main" else 72.0))
	o["N"] = Vector2(106, 288)
	o["PE"] = Vector2(254, 288)
	return o


# --- skladanie SVG ---------------------------------------------------------------

func _t(x: float, y: float, txt: String, vel: float, farba: String, f: Font = F8, zarov := "middle", najviac := 1000.0) -> void:
	txt = JZ.t(txt)
	# najväčšia šírka: nápis nesmie vybehnúť z rozvádzača (dlhšie preklady sa zmenšia)
	var maxw: float = minf(najviac, (354.0 - x) if zarov == "start" else 2.0 * min(x - 6.0, 354.0 - x))
	_texty.append([Vector2(x, y), txt, vel, Color.html(farba), f, zarov, false, maxw])


## Veľkosť písma nápisu pri mierke s: ak má nápis najväčšiu šírku (index 7) a preklad je
## dlhší, písmo sa zmenší (najmenej na 6 px), aby sa zmestil.
static func vel_pre(t: Array, s: float) -> int:
	var f: Font = t[4]
	var vel := int(round(t[2] * s))
	if t.size() > 7 and float(t[7]) > 0.0 and vel > 6:
		var w := f.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel).x
		if w > float(t[7]) * s:
			vel = max(6, int(floor(vel * float(t[7]) * s / w)))
	return vel


func _f(v: float) -> String:
	return str(snappedf(v, 0.01))


func _rect(x: float, y: float, w: float, hh: float, rx: float, fill: String, stroke := "", sw := 1.0, extra := "") -> String:
	return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s"%s%s/>' % [_f(x), _f(y), _f(w), _f(hh), _f(rx), fill, (' stroke="%s" stroke-width="%s"' % [stroke, _f(sw)]) if stroke != "" else "", extra]


func _kruh(x: float, y: float, r: float, fill: String, stroke := "", sw := 1.0, extra := "") -> String:
	return '<circle cx="%s" cy="%s" r="%s" fill="%s"%s%s/>' % [_f(x), _f(y), _f(r), fill, (' stroke="%s" stroke-width="%s"' % [stroke, _f(sw)]) if stroke != "" else "", extra]


func _cesta(d: String, stroke: String, w: float, extra := "") -> String:
	return '<path d="%s" stroke="%s" stroke-width="%s" fill="none" stroke-linejoin="round"%s/>' % [d, stroke, _f(w), extra]


func _zz(d: String, w: float) -> String:
	# zelenožltý vodič
	return _cesta(d, "#2fa84a", w, ' stroke-linecap="round"') + _cesta(d, "#f1d220", w, ' stroke-dasharray="9 9"')


func _pruhy(x0: float, x1: float, y0: float, hh: float) -> String:
	# zelenožlté šikmé pruhy lišty PE (orezané na obdĺžnik)
	var o := ""
	var x := 0.0
	o = _rect(x0, y0, x1 - x0, hh, 4, "#2fa84a")
	return o + pruhy_pe(x0 + 1.5, y0, x1 - x0 - 3, hh)


## Oceľová skriňa rozvádzača (rovnaká ako na stene): lakovaný rám s čiernym tesnením
## a vnútri montážna doska. vys = výška skrine.
func plech(vys := 300.0) -> String:
	var o := _rect(1, 22, 358, vys + 6, 9, "#000000", "", 1, ' fill-opacity="0.16"') + _rect(2, 22, 356, vys + 1, 8, "#000000", "", 1, ' fill-opacity="0.22"')
	o += _rect(3, 20, 354, vys, 6, "url(#gRal)", "#6b7275", 1.4) + _rect(4.2, 21.2, 351.6, vys - 2.4, 5, "none", "#ffffff", 1, ' stroke-opacity="0.65"')
	o += _rect(6.4, 23.4, 347.2, vys - 6.8, 3, "#1f2226") + _rect(7.8, 24.8, 344.4, vys - 9.6, 2, "url(#gPlech)")
	# tieň od horného rámu na doske a skrutky, ktorými drží
	o += _rect(7.8, 24.8, 344.4, 5, 0, "#000000", "", 1, ' fill-opacity="0.16"') + _rect(7.8, 24.8, 3, vys - 9.6, 0, "#000000", "", 1, ' fill-opacity="0.10"')
	for p in [Vector2(345, 33), Vector2(345, vys + 7)]:
		o += _skr(p.x, p.y, 3.4, 20.0)
	return o


## Klobúková lišta DIN: dve pásnice, drážka medzi nimi a oválne otvory.
func din() -> String:
	var y := MY + 22.0
	var o := _rect(RX - 2, y + 2.5, 324, 32, 1, "#000000", "", 1, ' fill-opacity="0.2"') + _rect(RX - 2, y, 324, 32, 1, "#8c949b", "#5f676e", 0.6)
	o += _rect(RX - 2, y, 324, 7, 1, "url(#gDin)") + _rect(RX - 2, y + 25, 324, 7, 1, "url(#gDin)")
	o += _rect(RX - 2, y + 7, 324, 2.6, 0, "#000000", "", 1, ' fill-opacity="0.3"') + _rect(RX - 2, y + 24, 324, 1, 0, "#ffffff", "", 1, ' fill-opacity="0.35"')
	var x := RX + 8.0
	while x < RX + 312:
		o += _rect(x, y + 13, 15, 6.4, 3.2, "#2c3136") + _rect(x + 0.6, y + 17.6, 13.8, 1.8, 0.9, "#ffffff", "", 1, ' fill-opacity="0.28"')
		x += SW
	return o


func _supply() -> String:
	var mn := _main()
	var o := _cesta("M15 12 L15 292 L40 292", "#2f6fd6", 4.6) + _zz("M11 12 L11 312 L180 312 L180 292 L188 292", 4.6)
	o += _rect(6, 0, 98, 13, 5, "#34373c") + _rect(110, 0, 112, 14, 7, "#1f9d55")
	_t(166, 11, JZ.t("Prívod CYKY 5×6"), 10, "#ffffff", F7)
	o += _rect(22, 26, 82, 34, 5, "#4a1f1c", "#e5483b", 2)
	for i in 3:
		var ph := i + 1
		var x := _mx(mn, i)
		o += _cesta("M%s 12 L%s 36" % [_f(x), _f(x)], PHC[ph], 4.6)
		o += _cesta("M%s 52 L%s %s" % [_f(x), _f(x), _f(MY - 46)], PHC[ph], 4.6)
		o += _skr(x, 40, 6, 45)
		_t(x, 56, "L%d" % ph, 8, "#ffd0cb", F7)
	o += '<path d="M118 31l9 16h-18z" fill="#f1d220" stroke="#15171a" stroke-width="1.2"/><path d="M119 35l-3.5 6h3l-1.8 4.5 4.6-6.5h-3z" fill="#15171a"/>'
	_t(134, 40, JZ.t("PRÍVODNÁ SVORKOVNICA"), 11, "#b3261e", FC, "start")
	_t(134, 53, JZ.t("vždy pod napätím – nesiahať"), 9.5, "#b3261e", F7, "start")
	return o


func _bus() -> String:
	var o := ""
	var x0 := RX + 3 * SW
	var mn := _main()
	for ph in [1, 2, 3]:
		var ox := _mx(mn, ph - 1)
		var rx: float = x0 + 15 + (ph - 1) * 6
		var yb: float = MY + 80 + (3 - ph) * 5
		o += _cesta("M%s %s L%s %s L%s %s L%s %s" % [_f(ox), _f(MY + 70), _f(ox), _f(yb), _f(rx), _f(yb), _f(rx), _f(BUSY[ph])], PHC[ph], 3.4)
	_t(x0 + 28, BUSY[1] - 9, JZ.t("FÁZOVÉ LIŠTY – sem prepoj vstup každého ističa"), 8.5, "#3b3f45", F7, "start")
	for ph in [1, 2, 3]:
		var y: float = BUSY[ph]
		o += _rect(x0 + 10, y - 3.5, 340 - x0 - 10, 10, 2, "#000000", "", 1, ' fill-opacity="0.25"') + _rect(x0 + 10, y - 5, 340 - x0 - 10, 10, 2, PHC[ph], "rgba(0,0,0,0.55)") + _rect(x0 + 10, y - 5, 340 - x0 - 10, 10, 2, "url(#gLesk)")
		for sl in range(4, 11):
			o += _kruh(RX + (sl + 0.5) * SW, y, 2.4, "#0d0f12", "#5c5f63", 0.6)
		o += _kruh(x0 + 15 + (ph - 1) * 6, y, 3.4, "#d4d8dc", "#333", 1)
		o += _rect(302, y - 5, 38, 10, 2, "#000000", "", 1, ' fill-opacity="0.35"')
		_t(321, y + 3.2, JZ.t("L%d lišta") % ph, 8, "#ffffff", F8, "middle", 35.0)      # popis nesmie zakryť dierku posledného prístroja
	return o


func _modul(m: Dictionary, x: float, y: float) -> String:
	var w: float = E.MT[m["t"]]["w"] * SW - 2
	var ph: int = E.MT[m["t"]]["ph"]
	var main: bool = m["t"] == "main"
	var fix: bool = str(m.get("lbl", "")) != ""
	var top := y - 52 if main else y
	var hh := 130.0 if main else 81.0
	var on := _zap(m)
	var dole := top + hh
	# telo ako v skutočnosti: užšie „plecia“ so svorkami, medzi nimi vystupuje čelo s páčkou
	var o := _rect(x + 2, top + 3, w, hh, 2.5, "#000000", "", 1, ' fill-opacity="0.28"')
	o += _rect(x + 1, top, w, hh, 2.2, "url(#gPlece)", "#5f646a", 0.9)
	var n1 := top + (17.0 if main else 15.5)
	var n2 := dole - (17.0 if main else 17.6)
	o += _rect(x + 0.4, n1 + 1.6, w + 1.2, n2 - n1 + 1.4, 2, "#000000", "", 1, ' fill-opacity="0.2"')
	o += _rect(x + 0.6, n1, w + 0.8, n2 - n1, 2, "url(#gNos)", "#82878c", 0.7)
	if fix:
		o += _rect(x + 1, top, w, hh, 2.2, "#7d8388", "", 1, ' fill-opacity="0.2"')
	# škáry medzi modulmi viacpólového prístroja
	for i in range(1, int(E.MT[m["t"]]["w"])):
		o += _rect(x + i * SW - 0.4, top + 1, 0.9, hh - 2, 0, "#8d8b83", "", 1, ' fill-opacity="0.75"')
	# farebný pásik podľa druhu (rovnaký ako na skutočnom prístroji)
	o += _rect(x + 1.6, n1 + (3.0 if main else 4.6), w - 1.2, 3.0, 0, {"b10": "#e8862a", "b16": "#2f6fd6", "rcbo": "#2fa84a", "rcbo3": "#2fa84a"}.get(m["t"], "#c8372d"))
	if _isR(m):
		var nx := x + (ph + 0.5) * SW
		# skúšobné tlačidlo T: žlté v tmavom ráme
		o += _rect(x + w - 11, y + 25.4, 9.6, 9.6, 1.6, "#1d1f22") + _rect(x + w - 9.9, y + 26.5, 7.4, 7.4, 1.4, "#f1c81c") + _rect(x + w - 9.9, y + 26.5, 7.4, 3, 1.4, "#ffffff", "", 1, ' fill-opacity="0.4"')
		o += _kruh(nx, y + 8, 5.6, "#2f6fd6") + _skr(nx, y + 8, 4.2, 30) + _kruh(nx, y + 72, 6.6, "#2f6fd6") + _skr(nx, y + 72, 5.2, 30)
		_t(nx, y + 19.3, "N", 7, "#2f6fd6")
	var lw: float = w - 18 if main else (38.0 if m["t"] == "rcbo3" else min(14.0, w - 8))
	var lx := x + 1 + (w - lw) / 2
	o += _rect(lx, y + 20 if main else y + 24, lw, 30 if main else 24, 3, "#2b2d31") + _rect(lx, y + 20 if main else y + 24, lw, 4, 2, "#000000", "", 1, ' fill-opacity="0.45"')
	# páčka: pri prepnutí plynulo preskočí (s malým dokmitom), inak podľa stavu
	var fr: float = _paky.get(m["id"], 1.0 if on else 0.0)
	var py: float = lerp(y + 36.0, y + 22.0, fr) if main else lerp(y + 36.0, y + 26.0, fr)
	var ph_ := 12.0 if main else 10.0
	o += _rect(lx + 2, py + 1.6, lw - 4, ph_, 2, "#000000", "", 1, ' fill-opacity="0.55"')
	o += _rect(lx + 1.6, py, lw - 3.2, ph_, 1.8, "#c8372d" if main else "#34373b") + _rect(lx + 1.6, py, lw - 3.2, ph_, 1.8, "url(#gLesk)")
	o += _rect(lx + 3.6, py + ph_ / 2 - 0.6, lw - 7.2, 1.2, 0.6, "#ffffff", "", 1, ' fill-opacity="0.8"')
	_t(x + 1 + w / 2, y + 58.5 if main else y + 61, E.znacka(m["t"]), 8 if w < 30 else (10.5 if main else 8.5), "#15171a", F7)
	if main:
		_t(x + 1 + w / 2, y - 19, JZ.t("HLAVNÝ"), 9, "#555555", F7)
	for p in ph:
		var px := x + (p + 0.5) * _pw(m)
		if main:
			o += _skr(px, y - 46, 4.5, 30) + _skr(px, y + 70, 5.5, 30)
		else:
			o += _skr(px, y + 8, 4.5, 30) + _skr(px, y + 72, 5.5, 30)
		var ty := y - 46 if main else y + 8
		var by := y + 70 if main else y + 72
		var ph0: int = 0 if main else int(m["in"][p])
		if ph0 > 0:
			var pyy := y + 19
			o += _rect(px - 8, pyy - 6, 16, 9, 2.5, ["", "#7a4a24", "#1c1c1c", "#8a8f96"][ph0], "#ffffff", 0.8)
			_t(px, pyy + 1.6, "L%d" % ph0, 7, "#ffffff")
		_t(px + (9.0 if main else 8.3), ty + 2.6, str(2 * p + 1), 7.5, "#15171a")
		_t(px + (9.5 if main else 9.2), by + 2.6, str(2 * p + 2), 7.5, "#15171a")
	if _isR(m):
		var nx2 := x + (ph + 0.5) * SW
		_t(nx2 + 9, y + 74.6, "N", 7.5, "#2f6fd6")
		_t(x + w - 6, y + 42, "T", 6, "#333333")
	var ix := x + 1 + w / 2
	var iy := y - 12 if main else y + 50
	o += _rect(ix - 4.6, iy - 0.6, 9.2, 5.2, 1.2, "#1d1f22") + _rect(ix - 4, iy, 8, 4, 0.8, "#d23a2e" if on else "#2fa84a") + _rect(ix - 4, iy, 8, 1.4, 0.8, "#ffffff", "", 1, ' fill-opacity="0.35"')
	return o


func _nj() -> String:
	var o := ""
	var i := 0
	for m in h.mods:
		if not (_isR(m) and m.get("nin", true)):
			continue
		var x := _nx(m)
		var yy := MY - 3 + i * 2
		var xr := 343.0 - i * 4
		var yb := 308.0 + i * 3
		var xe := 150.0 - i * 12
		var d := "M%s %s L%s %s L%s %s L%s %s L%s %s L%s 300" % [_f(x), _f(MY + 8), _f(x), _f(yy), _f(xr), _f(yy), _f(xr), _f(yb), _f(xe), _f(yb), _f(xe)]
		o += _cesta(d, "#1d4fa8", 5) + _cesta(d, "#2f6fd6", 3.2) + _kruh(x, MY + 8, 3.4, "#d4d8dc", "#222")
		i += 1
	return o


func _lista(id: String, x0: float, x1: float, y: float) -> String:
	var pe := id == "PE"
	var used := 0
	for k in h.el.tp("panel"):
		if str(h.el.tp("panel")[k]) == id:
			used += 1
	# mosadzná lišta v izolačných držiakoch – modré pre N, zelenožlté pre PE (ako v rozvádzači na stene)
	var o := _rect(x0 - 1, y - 9, x1 - x0 + 3, 25, 4, "#000000", "", 1, ' fill-opacity="0.24"')
	o += (_pruhy(x0, x1, y - 12, 24) if pe else _rect(x0, y - 12, x1 - x0, 24, 4, "#2f6fd6")) + _rect(x0, y - 12, x1 - x0, 24, 4, "url(#gLesk)") + _rect(x0, y - 12, x1 - x0, 24, 4, "none", "#000000", 1, ' stroke-opacity="0.45"')
	o += _rect(x0 + 5, y - 8, x1 - x0 - 33, 19, 1.5, "#000000", "", 1, ' fill-opacity="0.35"') + _rect(x0 + 5, y - 9.4, x1 - x0 - 33, 18.8, 1.5, "url(#gMosadz)", "#6e4f1c", 0.7) + _rect(x0 + 5.6, y - 8.9, x1 - x0 - 34.2, 1.1, 0.5, "#ffffff", "", 1, ' fill-opacity="0.55"')
	var i := 0
	var x := x0 + 14
	while x < x1 - 26:
		o += _skr(x, y - 4, 4, 45 if i < used else 0)
		o += _rect(x - 3.5, y + 1, 7, 7, 2, "#0d0f12", "#5c5f63", 0.8)
		x += 16
		i += 1
	# štítok lišty ide navrch: žily, ktoré vedú krížom, ho nesmú prekryť
	_navrch += _rect(x1 - 24, y - 8, 21, 16, 3, "#000000", "", 1, ' fill-opacity="0.8"')
	_t(x1 - 13.5, y + 4.5, "PE" if pe else "N", 12, "#ffffff", FC)
	return o


## Rez medzi vrstvami (len keď sa kreslí táto obrazovka, nie jej diely na obrazovke zapájania).
func _rez(x := {}) -> String:
	return _vr.rez(x) if _vr else ""


## Celá kresba v jednom kuse (pre skúšky).
func _svg() -> String:
	return '<svg xmlns="http://www.w3.org/2000/svg" width="360" height="%s" viewBox="0 0 360 %s">' % [_f(_vyska), _f(_vyska)] + DEFS + _vr.spolu(_zloz()) + "</svg>"


## Kresba rozdelená na vrstvy: skriňa, prístroje, hroty skúšačky a to, čo je nad nimi.
func _zloz() -> Array:
	if _vr == null:
		_vr = preload("res://skripty/vrstvy.gd").new(DEFS)
	_vr.zacni()
	_texty = []
	_navrch = ""
	var o := plech()
	o += _supply()
	o += din()
	# vstupy ističov z fázových líšt (pod lištami a prístrojmi)
	var jl := ""
	for m in h.mods:
		if m["t"] == "main":
			continue
		for p in E.MT[m["t"]]["ph"]:
			var f: int = int(m["in"][p])
			if f > 0:
				var px := _mx(m, p)
				jl += '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="%s" stroke-width="3.2"/>' % [_f(px), _f(MY + 6), _f(px), _f(BUSY[f]), PHC[f]]
	o += jl + _bus()
	# voľné miesta na DIN lište
	var obs: Array = h.el.obsadenie()
	var nove: bool = not h.inv.keys().filter(func(x): return E.I2M.has(x) and int(h.inv[x]) > 0).is_empty()
	for sl in range(4, 12):
		if obs[sl] == null:
			o += _rect(RX + sl * SW + 2, MY + 4, SW - 4, 70, 3, "#ffffff", "#f1d220" if nove else "#7d838a", 2 if nove else 1, ' fill-opacity="0.03" stroke-dasharray="4 4"')
	o += _rez()
	for m in h.mods:
		o += _modul(m, RX + m["slot"] * SW, MY)
	o += _rez()
	for m in h.mods:
		if m["t"] == "main":
			continue
		for p in E.MT[m["t"]]["ph"]:
			var f2: int = int(m["in"][p])
			var px2 := _mx(m, p)
			if f2 > 0:
				o += _skr(px2, BUSY[f2], 3.6, 45)
			elif m.get("inv", false):
				o += _kruh(px2, MY + 8, 8, "none", "#f1d220", 2, ' stroke-dasharray="3 3"')
		if _isR(m) and m.get("inv", false) and not m.get("nin", false):
			o += _kruh(_nx(m), MY + 8, 8, "none", "#2f6fd6", 2.2, ' stroke-dasharray="3 3"')
	o += _lista("N", 40, 172, 292) + _lista("PE", 188, 320, 292)
	o += _nj()
	if meranie:
		o += _meranie_svg()
	o += _navrch
	_navrch = ""
	return _vr.rozdel(o)


# --- skúšačka (ako v pôvodnej hre) -------------------------------------------------

func _bod_sondy(pr: String) -> Vector2:
	var id = sonda[pr]
	if id == null:
		return Vector2(110 if pr == "A" else 250, 400)
	if LISTY.has(id):
		var l: Array = LISTY[id]
		return Vector2(l[0] + 14 + sonda_h[pr] * 16, l[2] - 8)
	var B := _body()
	return B.get(id, Vector2(110, 400))


func _ciele() -> Array:
	# kam treba merať (žlté prerušované krúžky), podľa pôvodnej hry
	var t: Array = []
	var mn := _main()
	if not h.tv:
		t.append(_body()["IN1"])
		t.append("N")
	if not h.hlavny and not h.okP:
		t.append(Vector2(_mx(mn, 0), MY + 70))
		t.append("N")
		t.append("PE")
	elif h.hlavny or h.okP:
		for c in h.el.obvody():
			if not h.el.pripojeny(c) or h.el.zivy(c) or h.el.overeny(c):
				continue
			var m = h.el.modul_obvodu(c)
			if m == null:
				continue
			for k in E.MT[m["t"]]["ph"]:
				t.append(Vector2(_mx(m, k), MY + 72))
			t.append("N")
			t.append("PE")
	return t


func _meranie_svg() -> String:
	var o := ""
	var hotovo := {}
	for c in _ciele():
		if c is String:
			if hotovo.has(c):
				continue
			hotovo[c] = true
			var l: Array = LISTY[c]
			o += _rect(l[0] - 4, l[2] - 14, l[1] - l[0] + 8, 28, 7, "none", "#f1d220", 2.5, ' stroke-dasharray="6 4"')
		else:
			o += _kruh(c.x, c.y, 11, "none", "#f1d220", 2.5, ' stroke-dasharray="4 3"')
	# kým hráč ťahá hrot, sú hroty samostatná vrstva
	o += _hroty()["svg"] if _tah == null else _rez({"f": _hroty})
	# telo skúšačky
	# gumený rám, žlté telo, displej pod sklom s odleskom
	o += _rect(TX - 46, TY - 20, 92, 82, 15, "#000000", "", 1, ' fill-opacity="0.3"')
	o += _rect(TX - 47, TY - 25, 94, 86, 15, "url(#gGuma)", "#0b0c0e", 1.2)
	o += _rect(TX - 42, TY - 20, 84, 76, 11, "url(#gZlta)", "#8a6f05", 1) + _rect(TX - 42, TY - 20, 84, 76, 11, "url(#gLesk)")
	o += _rect(TX - 34, TY - 12, 68, 34, 5, "#0d1210", "", 1) + _rect(TX - 32, TY - 10, 64, 30, 4, "url(#gLcd)") + _rect(TX - 32, TY - 10, 64, 30, 4, "url(#gSklo)")
	var v = volt
	_t(TX, TY + 12, "– – –" if v == null else "%d V" % v, 20, "#ff6b5e" if (v != null and v > 0) else ("#7fe39a" if v == 0 else "#6b7a70"), FC)
	for k in 4:
		var farba := "#3a3a3a"
		var ziara := ""
		if v != null and v > 0 and k < (4 if v > 300 else 3):
			farba = "#ff3b30"
			ziara = "url(#gLedR)"
		elif v != null and v == 0 and k == 0:
			farba = "#3bd35a"
			ziara = "url(#gLedZ)"
		var lx := TX - 24 + k * 16
		o += _kruh(lx, TY + 38.8, 6, "#000000", "", 1, ' fill-opacity="0.35"') + _kruh(lx, TY + 38, 5, farba, "#1a1a1a", 0.8)
		if ziara != "":
			o += _kruh(lx, TY + 38, 10, ziara)
		o += _kruh(lx - 1.5, TY + 36.5, 1.6, "#ffffff", "", 1, ' fill-opacity="0.55"')
	return o


## Hroty s káblami a zvýraznená skrutka na lište, nad ktorou hráč hrot drží.
func _hroty() -> Dictionary:
	var o := ""
	var bb := Rect2(TX - 100, TY - 20, 200, 30)
	if _tah != null:
		for id in LISTY:
			var l2: Array = LISTY[id]
			var q: Vector2 = _tah["pos"]
			if q.x > l2[0] - 4 and q.x < l2[1] + 4 and abs(q.y - l2[2]) < 16:
				var hi: int = clampi(roundi((q.x - (l2[0] + 14)) / 16.0), 0, 5)
				o += _kruh(l2[0] + 14 + hi * 16, l2[2] - 4, 8, "none", "#f1d220", 2.5)
				bb = bb.merge(Rect2(l2[0], l2[2] - 16, l2[1] - l2[0], 24))
	# hroty s káblami
	for d in [["A", "#c8372d"], ["B", "#1d1f22"]]:
		var pr: String = d[0]
		var pos: Vector2 = _tah["pos"] if (_tah != null and _tah["p"] == pr) else _bod_sondy(pr)
		var x := pos.x
		var y := pos.y
		var sx := TX + (-40.0 if pr == "A" else 40.0)
		var cx := TX + (-90.0 if pr == "A" else 90.0)
		# kábel sondy (oblý), rukoväť s vrúbkami, krúžok proti skĺznutiu prsta, kovový hrot
		var dk := "M%s %s C%s %s %s %s %s %s" % [_f(sx), _f(TY), _f(cx), _f(TY - 10), _f(x), _f(y + 130), _f(x), _f(y + 56)]
		o += _cesta(dk, "#000000", 7, ' stroke-opacity="0.5"') + _cesta(dk, d[1], 5) + _cesta(dk, "#ffffff", 1.4, ' stroke-opacity="0.28" transform="translate(-0.8 -0.6)"')
		o += _rect(x - 8, y + 54, 16, 6, 2, "#000000", "", 1, ' fill-opacity="0.35"')
		o += _rect(x - 9, y + 18, 18, 40, 6, d[1], "#000000", 1) + _rect(x - 9, y + 18, 18, 40, 6, "url(#gTuba)")
		for k in 4:
			o += _rect(x - 9, y + 34 + k * 5, 18, 1.6, 0, "#000000", "", 1, ' fill-opacity="0.3"')
		o += _rect(x - 12, y + 12, 24, 7, 3.5, d[1], "#000000", 1) + _rect(x - 12, y + 12, 24, 7, 3.5, "url(#gLesk)")
		o += _rect(x - 2.2, y, 4.4, 14, 1.4, "url(#gHrot)", "#5c646b", 0.6)
		bb = bb.merge(Rect2(x - 16, y - 6, 32, 140))
	return {"svg": o, "bb": bb}


## Zoznam úloh merania vpravo (ako v pôvodnej hre): [stav, text]
func ulohy() -> Array:
	var u: Array = []
	if not h.tv:
		u.append(["cur", JZ.t("Over skúšačku: červený hrot na L1 prívod (červená svorkovnica hore), čierny na lištu N. Má ukázať 230 V.")])
	else:
		u.append(["ok", JZ.t("Skúšačka overená na živom mieste (230 V)")])
	if not h.hlavny and not h.okP:
		u.append(["cur" if h.tv else "", JZ.t("Rozvádzač: zmeraj svorku 2 hlavného vypínača (fáza L1 dole)   %s proti N   %s proti PE") % ["✓" if h.mpN else "○", "✓" if h.mpPE else "○"]])
	elif not h.hlavny and h.okP:
		u.append(["ok", JZ.t("Rozvádzač: za hlavným vypínačom overené 0 V")])
	else:
		u.append(["ok" if h.okP else "warn", JZ.t("Rozvádzač overený (teraz je hlavný vypínač zapnutý)") if h.okP else JZ.t("Rozvádzač: hlavný vypínač je ZAPNUTÝ – pred prácou v rozvádzači ho vypni a zmeraj jeho spodnú svorku L1 proti N a PE.")])
	for c in h.el.obvody():
		var m = h.el.modul_obvodu(c)
		if not h.el.pripojeny(c) or m == null:
			u.append(["na", JZ.t("„%s“: ešte nie je pripojený v rozvádzači – merať netreba.") % c["n"]])
			continue
		var kde := JZ.t("ističa %s na pozícii %d") % [E.znacka(m["t"]), int(m["slot"]) + 1]
		if h.el.zivy(c):
			u.append(["ok" if h.el.overeny(c) else "warn", (JZ.t("„%s“: overené (teraz je zapnutý)") % c["n"]) if h.el.overeny(c) else (JZ.t("„%s“: POD NAPÄTÍM – najprv vypni istič %s na pozícii %d (alebo hlavný vypínač).") % [c["n"], E.znacka(m["t"]), int(m["slot"]) + 1])])
			continue
		if h.el.overeny(c):
			u.append(["ok", JZ.t("„%s“: overené 0 V (%s)") % [c["n"], kde]])
			continue
		var ph: int = E.MT[m["t"]]["ph"]
		var pe := true
		var n := false
		for k in ph:
			if not h.mz.has("%s|%d|PE" % [m["id"], k]):
				pe = false
			if h.mz.has("%s|%d|N" % [m["id"], k]):
				n = true
		u.append(["cur" if h.tv else "", JZ.t("„%s“: zmeraj %s (spodné, výstup) %s   %s proti PE   %s proti N") % [c["n"], JZ.t("svorky 2, 4, 6") if ph > 1 else JZ.t("svorku 2"), kde, "✓" if pe else "○", "✓" if n else "○"]])
	return u


func _zmeraj_sondy() -> void:
	if sonda["A"] == null or sonda["B"] == null:
		volt = null
		return
	var a = null
	var b = null
	for x in h.el.meracie_body():
		if x["id"] == sonda["A"]:
			a = x
		if x["id"] == sonda["B"]:
			b = x
	volt = h.el.zmeraj(a, b) if (a and b) else null


func _najblizsi(q: Vector2) -> Variant:
	var B := _body()
	var best = null
	var bd := 15.0
	for id in B:
		var dd: float
		if LISTY.has(id):
			var l: Array = LISTY[id]
			dd = 0.0 if (q.x > l[0] - 4 and q.x < l[1] + 4 and abs(q.y - l[2]) < 16) else 99.0
		else:
			dd = B[id].distance_to(q)
		if dd < bd:
			bd = dd
			best = id
	return best


func _draw() -> void:
	# v skutočnom rozlíšení obrazovky, inak by sa na veľkej obrazovke zväčšený obrázok rozmazal
	var ss := clampf(get_viewport().get_final_transform().get_scale().x, 1.0, 3.0) if get_viewport() else 1.0
	var mb := S * ss
	var vel_b := Vector2i((Vector2(360, _vyska) * mb).round())
	if _plne or _vr == null:
		var casti := _zloz()
		_vr.nastav(casti, mb, Vector2.ZERO, vel_b)
		_plne = false
		if _svg_dump != "":
			var img := Image.new()
			img.load_svg_from_string(_svg(), S)
			img.save_png(_svg_dump)
	elif not _vr.ma(mb, Vector2.ZERO, vel_b):
		_vr.nastav(_vr.vrstvy, mb, Vector2.ZERO, vel_b)
	_vr.ozij()
	_vr.kresli(self, ss)
	for t in _texty:
		var f: Font = t[4]
		var vel := vel_pre(t, S)
		var w := f.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel).x
		var p: Vector2 = t[0] * S
		if t[5] == "middle":
			p.x -= w / 2
		draw_string(f, p, t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, vel, t[3])


## Skúška: --svg_dump_panel=cesta uloží kresbu (bez textov) do PNG.
static var _svg_dump := _z_prepinaca("--svg_dump_panel=")


static func _z_prepinaca(zac: String) -> String:
	for x in OS.get_cmdline_user_args():
		if x.begins_with(zac):
			return x.substr(zac.length())
	return ""


func _modul_pod(q: Vector2) -> Variant:
	for m in h.mods:
		var w: float = E.MT[m["t"]]["w"] * SW - 2
		var main: bool = m["t"] == "main"
		var r := Rect2(RX + m["slot"] * SW + 1, MY - 52 if main else MY + 14, w, 128 if main else 62)
		if r.has_point(q):
			return m
	return null


func _gui_input(e: InputEvent) -> void:
	if meranie:
		_vstup_merania(e)
		return
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = e.position / S   # v pôvodných súradniciach
	accept_event()
	# vstupy nových ističov (prepojenie na hrebeň)
	for m in h.mods:
		if not m.get("inv", false):
			continue
		for ph in E.MT[m["t"]]["ph"]:
			if Vector2(_mx(m, ph), MY + 8).distance_to(p) < 11:
				if h.el.bezpecny_panel():
					m["in"][ph] = (int(m["in"][ph]) % 3) + 1
					h.zv.hraj("cvak", -8.0, 0.7)
					zmena.emit()
				prekresli()
				return
		if m["t"] in ["rcbo", "rcbo3"]:
			var nx: float = _nx(m)
			if Vector2(nx, MY + 8).distance_to(p) < 11:
				if h.el.bezpecny_panel():
					m["nin"] = not m.get("nin", false)
					zmena.emit()
				prekresli()
				return
	var mm = _modul_pod(p)
	if mm != null:
		var bolo := _zap(mm)
		h.prepni_istic(mm["id"])
		if _zap(mm) != bolo:
			_animuj_paku(mm["id"], 1.0 if _zap(mm) else 0.0)
		prekresli()
		zmena.emit()
		return
	# voľné miesto: osadiť istič z inventára
	if p.y > MY and p.y < MY + 76:
		var s := int((p.x - RX) / SW)
		if s >= 0 and s < 12:
			var nove: Array = h.inv.keys().filter(func(x): return E.I2M.has(x))
			if nove.is_empty():
				return
			var pr: String = h.sel if h.sel in nove else nove[0]
			if not s in h.el.volne_sloty(E.I2M[pr]):
				h.ui.oznam(JZ.t("Sem sa %s nezmestí.") % h.IT[pr]["n"])
				return
			if not h.el.bezpecny_panel():
				return
			h.el.osad(pr, s)
			h.zv.hraj("montaz", -6.0)
			h.ui.oznam(JZ.t("Osadené na pozícii %d. Klikni na jeho žltý krúžok hore a prepoj ho na fázu L1, L2 alebo L3.") % (s + 1), 4.5)
			prekresli()
			zmena.emit()


func _vstup_merania(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var q: Vector2 = e.position / S
		accept_event()
		if e.pressed:
			# chytiť hrot (pôvodne: kruh s polomerom 26 okolo rúčky)
			for pr in ["A", "B"]:
				var bp := _bod_sondy(pr)
				if Vector2(bp.x, bp.y + 26).distance_to(q) < 26:
					_tah = {"p": pr, "pos": Vector2(q.x, q.y - 26)}
					sonda[pr] = null
					volt = null
					prekresli()
					return
			# klik priamo na bod: prilož voľný hrot
			var id = _najblizsi(q)
			if id != null:
				var pr2 := "A" if sonda["A"] == null else ("B" if sonda["B"] == null else "A")
				if pr2 == "A" and sonda["A"] != null:
					sonda["B"] = null
				sonda[pr2] = id
				if LISTY.has(id):
					sonda_h[pr2] = clampi(roundi((q.x - (LISTY[id][0] + 14)) / 16.0), 0, 5)
				_zmeraj_sondy()
				prekresli()
				zmena.emit()
		elif _tah != null:
			var d: Dictionary = _tah
			_tah = null
			var best = _najblizsi(d["pos"])
			if best != null:
				sonda[d["p"]] = best
				if LISTY.has(best):
					sonda_h[d["p"]] = clampi(roundi((d["pos"].x - (LISTY[best][0] + 14)) / 16.0), 0, 5)
			_zmeraj_sondy()
			prekresli()
			zmena.emit()
	elif e is InputEventMouseMotion and _tah != null:
		_tah["pos"] = e.position / S - Vector2(0, 26)
		queue_redraw()
		accept_event()


## Páčka ističa preskočí do novej polohy (rýchlo, s jemným dokmitom ako ozajstná páčka).
func _animuj_paku(id: String, ciel: float) -> void:
	var od: float = _paky.get(id, 1.0 - ciel)
	var tw := create_tween()
	tw.tween_method(func(x: float):
		_paky[id] = x
		prekresli(), od, ciel, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_paky.erase(id)
		prekresli())


## Kam preskočí kurzor krížom ovládača: páčky ističov, pri meraní meracie body a rúčky hrotov.
func body_ovladaca() -> Array:
	var b: Array = []
	if meranie:
		b.append_array(_body().values())
		for pr in ["A", "B"]:
			b.append(_bod_sondy(pr) + Vector2(0, 26))
	else:
		for m in h.mods:
			b.append(Vector2(RX + (m["slot"] + E.MT[m["t"]]["w"] / 2.0) * SW, MY + (12.0 if m["t"] == "main" else 45.0)))
			if m.get("inv", false):
				for ph in E.MT[m["t"]]["ph"]:
					b.append(Vector2(_mx(m, ph), MY + 8))
	return b.map(func(q): return q * S)
