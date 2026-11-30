extends Control
## Obrázok úvodnej obrazovky z pôvodnej hry (noc nad Lipovcom): SVG vykreslené
## v rozlíšení obrazovky, zarovnané na spodok ako „xMidYMax slice“. Navrchu
## blikajú hviezdy, svietia okná a po drôtoch medzi stĺpmi beží iskra.

var _tex: Texture2D
var _cas := 0.0
var _hviezdy: Array = []
const W := 1600.0
const H := 900.0
# cesta iskry po drôtoch (z pôvodnej animácie)
const CESTA := [
	[Vector2(90, 490), Vector2(325, 540), Vector2(560, 480)],
	[Vector2(560, 480), Vector2(770, 530), Vector2(980, 472)],
	[Vector2(980, 472), Vector2(1215, 522), Vector2(1450, 472)],
]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_nacitaj)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 36:
		_hviezdy.append([Vector2(rng.randf() * W, rng.randf() * 380), rng.randf_range(0.8, 1.8), rng.randf_range(3.0, 5.5), rng.randf() * TAU])
	_nacitaj()


func _nacitaj() -> void:
	if size.x < 10:
		return
	var f := FileAccess.open("res://ui/uvod.svg", FileAccess.READ)
	if f == null:
		return
	var img := Image.new()
	var mierka: float = clamp(max(size.x / W, size.y / H), 0.5, 3.0)
	if img.load_svg_from_string(f.get_as_text(), mierka) == OK:
		_tex = ImageTexture.create_from_image(img)
	queue_redraw()


## Prevod súradníc z obrázka 1600×900 na obrazovku (vyplniť, zarovnať dole na stred).
func _bod(p: Vector2) -> Vector2:
	var k: float = max(size.x / W, size.y / H)
	var o := Vector2((size.x - W * k) / 2.0, size.y - H * k)
	return o + p * k


func _process(dt: float) -> void:
	_cas += dt
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.hex(0x050815ff))
	if _tex:
		var k: float = max(size.x / W, size.y / H)
		draw_texture_rect(_tex, Rect2(_bod(Vector2.ZERO), Vector2(W, H) * k), false)
	var k2: float = max(size.x / W, size.y / H)
	# blikajúce hviezdy
	for h in _hviezdy:
		var a: float = 0.25 + 0.65 * (0.5 + 0.5 * sin(_cas * TAU / h[2] + h[3]))
		draw_circle(_bod(h[0]), h[1] * k2, Color(1, 1, 1, a))
	# iskra po drôtoch: 5,5 s na celú cestu
	var t := fmod(_cas, 5.5) / 5.5 * CESTA.size()
	var u := int(t)
	var s := t - u
	var c: Array = CESTA[min(u, CESTA.size() - 1)]
	var p: Vector2 = c[0].lerp(c[1], s).lerp(c[1].lerp(c[2], s), s)
	var bp := _bod(p)
	for i in 6:
		var r := (16.0 - i * 2.4) * k2
		draw_circle(bp, r, Color(1.0, 0.82 - i * 0.02, 0.3 + i * 0.1, 0.06 + i * 0.07))
	draw_circle(bp, 3.2 * k2, Color.hex(0xfffbe0ff))
