extends RefCounted
## Kresba z vrstiev. Obrazovky zapájania a merania sa skladajú z vektorových tvarov (SVG) a procesor z nich vyrába obrázok.
## Aby sa pri ťahaní žily nemusel zakaždým prekresliť celý, delí sa rezmi: čo stojí, má hotový obrázok, ktorý sa len zobrazí,
## a znova sa kreslí iba to, čo sa hýbe, a to len v malom výreze okolo seba. Výsledok je ten istý ako kresba v jednom kuse.

const REZ := "\u0001"

var rezy: Array = []        # rezy zapísané počas skladania
var vrstvy: Array = []      # hotové vrstvy zdola nahor
var kreslene := 0           # koľko bodov sa naposledy prekreslilo (pre skúšku)
var _m := 1.0               # bodov obrazovky na jednotku kresby
var _v0 := Vector2.ZERO     # ľavý horný roh výrezu v jednotkách kresby
var _vel := Vector2i.ONE    # veľkosť výrezu v bodoch obrazovky
var _defs := ""
var _def := {}              # prechod farieb -> jeho zápis


func _init(defs: String) -> void:
	_defs = defs
	var r := RegEx.create_from_string('<(linear|radial)Gradient id="(\\w+)".*?</\\1?(linear|radial)?Gradient>')
	for x in r.search_all(defs):
		_def[x.get_string(2)] = x.get_string(0)


func zacni() -> void:
	rezy = []


## Miesto v kresbe, kde sa začína iná vrstva. Prázdny rez len rozdelí to, čo stojí. Kľúče:
##  f = funkcia, ktorá vráti {svg, bb, texty} toho, čo sa hýbe; svg = samostatný obrázok (bb = jeho obrys),
##  dy, a = posun a priesvitnosť samostatného obrázka, foto = sem príde snímka krytu.
func rez(x := {}) -> String:
	rezy.append(x)
	return "%s%d%s" % [REZ, rezy.size() - 1, REZ]


## Rozdelí poskladanú kresbu na časti podľa rezov.
func rozdel(o: String) -> Array:
	var out: Array = []
	var c := o.split(REZ)
	for i in c.size():
		if i % 2 == 0:
			if c[i] != "":
				out.append({"svg": c[i]})
		else:
			var x: Dictionary = rezy[int(c[i])]
			if not x.is_empty():
				out.append(x.duplicate())
	return out


## Celá kresba v jednom kuse (len to, čo je pod snímkou krytu).
func spolu(casti: Array) -> String:
	var o := ""
	for x in casti:
		if x.has("foto"):
			break
		var s: String = x["f"].call()["svg"] if x.has("f") else x["svg"]
		if x.has("dy"):
			s = '<g transform="translate(0 %s)" opacity="%s">%s</g>' % [str(snappedf(x["dy"], 0.01)), str(snappedf(x["a"], 0.01)), s]
		o += s
	return o


## Nové časti (alebo iný výrez): obrázky, ktoré sa nezmenili, ostanú.
func nastav(casti: Array, m: float, v0: Vector2, vel: Vector2i) -> void:
	var rovnaky := is_equal_approx(m, _m) and v0.is_equal_approx(_v0) and vel == _vel
	var stare := {}
	if rovnaky:
		for x in vrstvy:
			if x.get("tex") != null and not x.has("f"):
				stare[x["svg"]] = x
	_m = m
	_v0 = v0
	_vel = vel
	vrstvy = casti
	for x in vrstvy:
		if x.has("foto") or x.has("f"):
			continue
		var s = stare.get(x["svg"])
		if s != null:
			x["tex"] = s["tex"]
			x["r"] = s["r"]
			continue
		# posúvaný kryt sa nakreslí celý, aj keď z neho pri priblížení vidno len kúsok
		x["r"] = _vyrez(x["bb"], not x.has("dy")) if x.has("bb") else Rect2i(Vector2i.ZERO, _vel)
		x["tex"] = _obrazok(x["svg"], x["r"])


func ma(m: float, v0: Vector2, vel: Vector2i) -> bool:
	return is_equal_approx(m, _m) and v0.is_equal_approx(_v0) and vel == _vel and not vrstvy.is_empty()


## Prekreslí len to, čo sa hýbe.
func ozij() -> void:
	for x in vrstvy:
		if not x.has("f"):
			continue
		var z: Dictionary = x["f"].call()
		x["texty"] = z.get("texty", [])
		if z["svg"] == "":
			x["tex"] = null
			continue
		x["r"] = _vyrez(z["bb"], true)
		x["tex"] = _obrazok(z["svg"], x["r"])


func _vyrez(bb: Rect2, orez: bool) -> Rect2i:
	var a := Vector2i(((bb.position - _v0) * _m).floor())
	var b := Vector2i(((bb.end - _v0) * _m).ceil())
	var r := Rect2i(a, b - a)
	return r.intersection(Rect2i(Vector2i.ZERO, _vel)) if orez else r


func _obrazok(svg: String, r: Rect2i) -> Texture2D:
	if r.size.x < 1 or r.size.y < 1:
		return null
	var defs := _defs
	if svg.length() < 6000:
		defs = "<defs>"
		for id in _def:
			if svg.contains("#%s)" % id):
				defs += _def[id]
		defs += "</defs>"
	var o := _v0 + Vector2(r.position) / _m
	var v := Vector2(r.size) / _m
	var img := Image.new()
	if img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%.5f %.5f %.5f %.5f">%s%s</svg>' % [r.size.x, r.size.y, o.x, o.y, v.x, v.y, defs, svg], 1.0) != OK:
		return null
	kreslene += r.size.x * r.size.y
	return ImageTexture.create_from_image(img)


## Zobrazí vrstvy. ss = zväčšenie plátna, foto = funkcia, ktorá nakreslí snímku krytu.
func kresli(ci: CanvasItem, ss: float, foto := Callable()) -> void:
	for x in vrstvy:
		if x.has("foto"):
			foto.call()
		elif x.get("tex") != null:
			var r: Rect2i = x["r"]
			ci.draw_texture_rect(x["tex"], Rect2((Vector2(r.position) + Vector2(0, roundf(x.get("dy", 0.0) * _m))) / ss, Vector2(r.size) / ss), false, Color(1, 1, 1, x.get("a", 1.0)))
