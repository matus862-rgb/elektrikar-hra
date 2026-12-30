extends Node
## Zvuky hry: krátke efekty a dážď s búrkou v pozadí.

var _hraci: Array[AudioStreamPlayer] = []
var _cache := {}
var dazd: AudioStreamPlayer
var vietor: AudioStreamPlayer
var hudba: AudioStreamPlayer
var _prostredie := 0.4   # 0..1 – hlasitosť dažďa a vetra z nastavení
var _dazd_db := -15.0
var _vietor_db := -22.0


func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_hraci.append(p)
	dazd = AudioStreamPlayer.new()
	add_child(dazd)
	vietor = AudioStreamPlayer.new()
	add_child(vietor)
	# hudba v pozadí (prevzatá z pôvodnej hry), hrá stále – v menu aj v hre
	hudba = AudioStreamPlayer.new()
	add_child(hudba)
	var h = load("res://zvuky/hudba.ogg")
	if h:
		h.loop = true
		hudba.stream = h
		hudba.volume_db = linear_to_db(0.45 * 0.6)
		hudba.play()


var _hudba_v := 45.0
var stlmena := false      # v izbe hrá iná hudba (reproduktor v kultúrnom dome)


static func v_priestore(v: float) -> float:
	return linear_to_db(maxf(v / 100.0, 0.0001))


func nastav_hudbu(v: float) -> void:
	_hudba_v = v
	if hudba == null:
		return
	if is_inside_tree():
		for p in get_tree().get_nodes_in_group("hudba3d"):      # reproduktor v kultúrnom dome a na námestí
			p.volume_db = v_priestore(v) + float(p.get_meta("db", 0.0))
	if _stlm_tw and _stlm_tw.is_valid():
		_stlm_tw.kill()        # práve sa stišovala alebo vracala: nová hlasitosť platí hneď
	hudba.volume_db = linear_to_db(max(v / 100.0 * 0.6, 0.0001))
	hudba.stream_paused = v <= 0.5 or stlmena


## Hudba v pozadí plynulo ustúpi, keď hrá hudba priamo v izbe či na námestí, a potom pokračuje tam, kde prestala.
var _stlm_tw: Tween


func stlm_hudbu(ano: bool) -> void:
	if stlmena == ano or hudba == null or not is_inside_tree():
		return
	stlmena = ano
	if _stlm_tw and _stlm_tw.is_valid():
		_stlm_tw.kill()
	if _hudba_v <= 0.5:
		return
	var plna := linear_to_db(max(_hudba_v / 100.0 * 0.6, 0.0001))
	hudba.stream_paused = false
	_stlm_tw = create_tween()
	_stlm_tw.tween_property(hudba, "volume_db", -50.0 if ano else plna, 1.2)
	if ano:
		_stlm_tw.tween_callback(func(): hudba.stream_paused = true)


func nastav_prostredie(v: float) -> void:
	_prostredie = clamp(v / 100.0, 0.0, 1.0)
	dazd.volume_db = _dazd_db + linear_to_db(max(_prostredie, 0.0001))
	vietor.volume_db = _vietor_db + linear_to_db(max(_prostredie, 0.0001))


func _stream(meno: String) -> AudioStream:
	if not _cache.has(meno):
		_cache[meno] = load("res://zvuky/%s.wav" % meno)
	return _cache[meno]


func hraj(meno: String, db := 0.0, vyska := 1.0, nahodne := true) -> void:
	var s := _stream(meno)
	if s == null:
		return
	for p in _hraci:
		if not p.playing:
			p.stream = s
			p.volume_db = db
			p.pitch_scale = vyska * (randf_range(0.96, 1.04) if nahodne else 1.0)
			p.play()
			return


## Zvon na kostole v dedine – hlasitosť podľa vzdialenosti a nastavenia zvukov prostredia.
func zvon(vzdialenost: float) -> void:
	hraj("zvon", -8.0 - vzdialenost * 0.11 + linear_to_db(max(_prostredie, 0.0001)), 1.0, false)


func dazd_zapni(vonku: bool) -> void:
	# Vnútri tlmený dážď za stenou (bez syčania), vonku plný.
	var s: AudioStreamWAV = _stream("dazd" if vonku else "dazd_vnutri")
	if s == null:
		return
	if dazd.stream != s:
		dazd.stop()
	dazd.stream = s
	_dazd_db = -14.0 if vonku else -12.0
	dazd.volume_db = _dazd_db + linear_to_db(max(_prostredie, 0.0001))
	if not dazd.playing:
		dazd.play()


func dazd_vypni() -> void:
	dazd.stop()


## Vietor v pozadí (vonku a v maštali hlasnejšie, v búrke cez okná tichšie).
func vietor_zapni(db: float) -> void:
	var s: AudioStreamWAV = _stream("vietor")
	if s == null:
		return
	vietor.stream = s
	_vietor_db = db - 6.0
	vietor.volume_db = _vietor_db + linear_to_db(max(_prostredie, 0.0001))
	if not vietor.playing:
		vietor.play()


func vietor_vypni() -> void:
	vietor.stop()


## Hrom po blesku: blízky praskne takmer hneď, vzdialený zaduní neskôr a tichšie
## (zvuk letí ~340 m/s, svetlo hneď).
func hrom() -> void:
	var i := randi() % 4
	var oneskorenie: float = [randf_range(0.15, 0.5), randf_range(0.6, 1.4), randf_range(2.0, 3.5), randf_range(3.5, 6.0)][i]
	var db: float = [-1.0, -2.0, -4.0, -6.0][i]
	await get_tree().create_timer(oneskorenie).timeout
	hraj("hrom%d" % i, db + randf_range(-1.5, 0.5), randf_range(0.94, 1.04))
