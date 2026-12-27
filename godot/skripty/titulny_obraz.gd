extends Control
## Titulný obraz a pozadie menu: skutočný záber na nočný Lipovec z hry. Dedina svieti podľa toho, koľko
## zákaziek má hráč hotových. Obraz sa pomaly posúva, nad zemou sa prevaľuje hmla, svetlá občas bliknú
## a po drôte medzi stĺpmi prebehne iskra.

const SIRKA := 1920.0
const VYSKA := 1080.0
const OBRAZY := ["res://ui/lipovec_0.jpg", "res://ui/lipovec_1.jpg", "res://ui/lipovec_2.jpg", "res://ui/lipovec_3.jpg"]
## Drôt na obrázku (body v pixeloch 1920 × 1080), po ktorom beží iskra.
const DROT: Array[Vector2] = [Vector2(1920, 62), Vector2(1560, 192),
	Vector2(1178, 298), Vector2(1068, 330), Vector2(935, 398), Vector2(740, 470), Vector2(526, 528), Vector2(462, 562), Vector2(396, 578), Vector2(342, 601), Vector2(308, 612)]

var _m := ShaderMaterial.new()
var _obraz := ColorRect.new()
var _iskra := Control.new()
var _cas := 0.0
var _mier := Vector2.ONE
var _posun := Vector2.ZERO
var _mys := Vector2.ZERO
var _stupen := -1
var _blik := 0.0          # koľko ešte trvá bliknutie
var _dalsi_blik := 9.0
var _nabeh := -1.0         # čas od začiatku rozsvietenia dediny (−1 = netreba)
signal rozsvietene
var _ciel := {"citanie": 1.0, "sirka": 0.5, "zatmenie": 0.0}
var _dlzky := PackedFloat32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m.shader = preload("res://shadery/titul.gdshader")
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.016
	n.fractal_octaves = 4
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.noise = n
	_m.set_shader_parameter("hluk", nt)
	_m.set_shader_parameter("tma", load("res://ui/lipovec_tma.jpg"))
	_obraz.material = _m
	_obraz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obraz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_obraz)
	_iskra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_iskra.set_anchors_preset(Control.PRESET_FULL_RECT)
	var im := CanvasItemMaterial.new()
	im.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_iskra.material = im
	_iskra.draw.connect(_kresli_iskru)
	add_child(_iskra)
	for i in DROT.size() - 1:
		_dlzky.append(DROT[i].distance_to(DROT[i + 1]))
	postup(0, 12)


## Obraz podľa počtu hotových zákaziek: tma, polovica dediny, celá dedina a nakoniec aj svietiaca veža kostola.
func postup(hotove: int, spolu: int, veza := false) -> void:
	var s := 0 if hotove <= 1 else (1 if hotove < roundi(spolu * 0.75) else (3 if veza else 2))
	if s == _stupen:
		return
	_stupen = s
	_m.set_shader_parameter("svieti", load(OBRAZY[s]))


## Ako veľmi sa má obraz utlmiť: „uvod“ a „menu“ nechajú vyniknúť dedinu,
## „stlpec“ (nastavenia) ju stlmí a „panel“ ustúpi obsahu na celú šírku.
func rezim(r: String) -> void:
	_ciel = {
		"uvod": {"citanie": 0.75, "sirka": 0.62, "zatmenie": 0.0},
		"menu": {"citanie": 1.0, "sirka": 0.6, "zatmenie": 0.0},
		"stlpec": {"citanie": 1.0, "sirka": 0.78, "zatmenie": 0.3},
		"panel": {"citanie": 0.6, "sirka": 1.0, "zatmenie": 0.62},
	}[r]


## Úvod hry: Lipovec je chvíľu celkom potme, potom lampy zablikajú a dedina sa rozsvieti.
func rozsviet() -> void:
	_nabeh = 0.0


func jas(j: float) -> void:
	_m.set_shader_parameter("jas", j)


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_cas += dt
	for v in _ciel:
		var teraz = _m.get_shader_parameter(v)
		_m.set_shader_parameter(v, lerpf(float(teraz if teraz != null else _ciel[v]), _ciel[v], 1.0 - exp(-dt * 5.0)))
	# výrez obrazu na celú obrazovku (kostol a mesiac ostanú vidieť aj na úzkom okne)
	var pom := (size.x / maxf(size.y, 1.0)) / (SIRKA / VYSKA)
	var z := 1.045 + 0.02 * sin(_cas * 0.05)
	_mier = Vector2(minf(pom, 1.0), minf(1.0 / pom, 1.0)) / z
	var mp := get_local_mouse_position() / size - Vector2(0.5, 0.5) if size.x > 1.0 else Vector2.ZERO
	_mys = _mys.lerp(mp.clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5)), 1.0 - exp(-dt * 2.0))
	var volne := Vector2.ONE - _mier
	_posun = volne * Vector2(0.7, 0.45)
	var kym := Vector2(sin(_cas * 0.041), sin(_cas * 0.057 + 1.0)) * 0.006 + _mys * 0.010
	_posun = (_posun + kym).clamp(Vector2.ZERO, volne)
	_m.set_shader_parameter("mierka", _mier)
	_m.set_shader_parameter("posun", _posun)
	# svetlá občas zablikajú – kým nie je celá dedina opravená
	if _stupen < 2:
		_dalsi_blik -= dt
		if _dalsi_blik <= 0.0:
			_dalsi_blik = randf_range(9.0, 19.0)
			_blik = randf_range(0.35, 0.8)
	_blik = maxf(0.0, _blik - dt)
	var p := 1.0
	if _blik > 0.0:
		p = 0.25 + 0.75 * absf(sin(_cas * 31.0) * sin(_cas * 17.0))
	if _nabeh >= 0.0:
		var bolo := _nabeh
		_nabeh += dt
		# prvé dva pokusy zhasnú, tretí vydrží
		p = 0.0
		for q in [[1.5, 1.58, 0.6], [1.86, 2.0, 0.85], [2.25, 99.0, 1.0]]:
			if _nabeh >= q[0] and _nabeh < q[1]:
				p = q[2] * (1.0 if q[1] < 90.0 else smoothstep(-0.05, 0.35, _nabeh - q[0]))
		if bolo < 2.25 and _nabeh >= 2.25:
			rozsvietene.emit()
		if _nabeh > 3.0:
			_nabeh = -1.0
			_dalsi_blik = 12.0
	_m.set_shader_parameter("prud", p)
	_iskra.queue_redraw()


## Bod obrázka (v pixeloch 1920 × 1080) na obrazovke.
func bod(p: Vector2) -> Vector2:
	return (p / Vector2(SIRKA, VYSKA) - _posun) / _mier * size


func _kresli_iskru() -> void:
	var t := fmod(_cas + 7.5, 11.0) / 4.2   # 4,2 s beží, potom pauza
	if _nabeh >= 0.0 or t > 1.0 or DROT.size() < 2:
		return
	var spolu := 0.0
	for d in _dlzky:
		spolu += d
	# v diaľke sa iskra zdanlivo spomalí
	var s := (1.0 - pow(1.0 - t, 1.6)) * spolu
	var i := 0
	while i < _dlzky.size() - 1 and s > _dlzky[i]:
		s -= _dlzky[i]
		i += 1
	var p := bod(DROT[i].lerp(DROT[i + 1], clampf(s / maxf(_dlzky[i], 0.001), 0.0, 1.0)))
	var k := size.y / VYSKA * lerpf(1.3, 0.5, t) * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.9, 1.0, t))
	for j in 7:
		_iskra.draw_circle(p, (26.0 - j * 3.6) * k, Color(1.0, 0.72 + j * 0.02, 0.3 + j * 0.08, 0.035 + j * 0.03))
	_iskra.draw_circle(p, 3.0 * k, Color(1.0, 0.98, 0.88))
	for j in 5:
		var u := _cas * 23.0 + j * 2.4
		_iskra.draw_line(p, p + Vector2(cos(u), sin(u * 1.3)) * (10.0 + 9.0 * sin(u * 2.1)) * k, Color(1.0, 0.9, 0.6, 0.7), 1.2 * k, true)
