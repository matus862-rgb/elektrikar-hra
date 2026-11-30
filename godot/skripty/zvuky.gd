extends Node
## Zvuky hry: krátke efekty a dážď s búrkou v pozadí.

var _hraci: Array[AudioStreamPlayer] = []
var _cache := {}
var dazd: AudioStreamPlayer
var vietor: AudioStreamPlayer


func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_hraci.append(p)
	dazd = AudioStreamPlayer.new()
	add_child(dazd)
	vietor = AudioStreamPlayer.new()
	add_child(vietor)


func _stream(meno: String) -> AudioStream:
	if not _cache.has(meno):
		_cache[meno] = load("res://zvuky/%s.wav" % meno)
	return _cache[meno]


func hraj(meno: String, db := 0.0, vyska := 1.0) -> void:
	var s := _stream(meno)
	if s == null:
		return
	for p in _hraci:
		if not p.playing:
			p.stream = s
			p.volume_db = db
			p.pitch_scale = vyska * randf_range(0.96, 1.04)
			p.play()
			return


func dazd_zapni(vonku: bool) -> void:
	var s: AudioStreamWAV = _stream("dazd")
	if s == null:
		return
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = s.data.size() / 4
	dazd.stream = s
	dazd.volume_db = -6.0 if vonku else -15.0
	if not dazd.playing:
		dazd.play()


func dazd_vypni() -> void:
	dazd.stop()


## Vietor v pozadí (vonku a v maštali hlasnejšie, v búrke cez okná tichšie).
func vietor_zapni(db: float) -> void:
	var s: AudioStreamWAV = _stream("vietor")
	if s == null:
		return
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = s.data.size() / 2
	vietor.stream = s
	vietor.volume_db = db
	if not vietor.playing:
		vietor.play()


func vietor_vypni() -> void:
	vietor.stop()


func hrom() -> void:
	await get_tree().create_timer(randf_range(0.4, 1.6)).timeout
	hraj("hrom", randf_range(-8.0, -2.0), randf_range(0.85, 1.1))
