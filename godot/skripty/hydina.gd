extends Node3D
## Hydina v maštali: sliepky driemu na hrade, občas sa obzrú; keď príde hráč alebo sa
## rozsvieti, zobudia sa a zakvokajú. Kohút pri kŕmidle po rozsvietení zobe zrno.
## Za stenou bučia smädné kravy – kým nejde čerpadlo napájačky často, potom už len zriedka.

const KVOK := ["kvok0", "kvok1", "kvok2"]
const SLUCKY := ["Idle", "Idle2", "Pecking_001", "Pecking_002", "Pecking_003", "Pecking1", "Pecking2", "Pecking3"]

var _vtaky: Array = []   # {ap, kohut, do, seq}
var _rng := RandomNumberGenerator.new()
var _kvok: AudioStreamPlayer3D
var _buc: AudioStreamPlayer3D
var _kvok_dalsi := 5.0
var _buc_dalsi := 7.0
var _kontrola := 0.0
var _svetlo := false
var _cerpadlo := false
var _blizko := false
var _cas := 0.0
var _vyrus_do := 0.0
var _test := "--hydina_test" in OS.get_cmdline_user_args()


func _ready() -> void:
	_rng.seed = 4711
	_kvok = AudioStreamPlayer3D.new()
	_kvok.unit_size = 2.5
	_kvok.max_distance = 20.0
	_kvok.position = Vector3(0, 0.7, 0.5)
	add_child(_kvok)
	# kravy sú v druhej polovici maštale – za zadnou stenou, zvuk tlmený doskami
	_buc = AudioStreamPlayer3D.new()
	_buc.top_level = true
	_buc.unit_size = 4.0
	_buc.max_distance = 30.0
	_buc.attenuation_filter_cutoff_hz = 2600.0
	_buc.stream = load("res://zvuky/buc.wav")
	add_child(_buc)
	_buc.global_position = Vector3(-1.6, 1.3, -4.8)


func pridaj(model: Node3D, kohut: bool) -> void:
	var ap: AnimationPlayer = null
	for a in model.find_children("*", "AnimationPlayer", true, false):
		ap = a
	if ap == null:
		return
	for nm in ap.get_animation_list():
		var an := ap.get_animation(nm)
		if an:
			an.loop_mode = Animation.LOOP_LINEAR if nm in SLUCKY else Animation.LOOP_NONE
	var v := {"ap": ap, "kohut": kohut, "do": 0.0, "seq": []}
	_vtaky.append(v)
	_pokoj(v, true)


func _hra():
	var h = get_tree().current_scene
	return h if h and "svetla" in h else null


func _prostredie_db() -> float:
	var h = _hra()
	if h and h.zv and "_prostredie" in h.zv:
		return linear_to_db(maxf(h.zv._prostredie, 0.0001))
	return 0.0


## Pokojné státie: dlhá animácia Idle od náhodného miesta, aby sa vtáky nehýbali naraz.
func _pokoj(v: Dictionary, zaciatok := false) -> void:
	var ap: AnimationPlayer = v["ap"]
	if not ap.has_animation("Idle"):
		return
	ap.play("Idle", 0.0 if zaciatok else 0.35)
	ap.speed_scale = _rng.randf_range(0.85, 1.1)
	if zaciatok:
		ap.seek(_rng.randf() * ap.get_animation("Idle").length, true)
	v["do"] = _cas + _rng.randf_range(7.0, 22.0) * (0.6 if _svetlo else 1.0)


func _hraj(v: Dictionary, meno: String, rychlost := 1.0) -> float:
	var ap: AnimationPlayer = v["ap"]
	if not ap.has_animation(meno):
		return 0.0
	ap.play(meno, 0.25)
	ap.speed_scale = rychlost
	if _test:
		print("TEST HYDINA anim %s %s %.1f" % ["kohút" if v["kohut"] else "sliepka", meno, _cas])
	return ap.get_animation(meno).length / maxf(rychlost, 0.01)


## Ďalší krok vtáka: obzretie sa, alebo (kohút za svetla) zobanie zrna.
func _dalej(v: Dictionary) -> void:
	var seq: Array = v["seq"]
	if not seq.is_empty():
		var krok: Array = seq.pop_front()
		v["do"] = _cas + _hraj(v, krok[0], 1.0) * float(krok[1])
		return
	if bool(v["kohut"]) and _svetlo and _rng.randf() < 0.75:
		var zob: Array = [["Pecking_Begin", 1.0]]
		for i in _rng.randi_range(2, 5):
			zob.append([["Pecking_001", "Pecking_002", "Pecking_003"][_rng.randi() % 3], 1.0])
		zob.append(["Pecking_End", 1.0])
		v["seq"] = zob
		_dalej(v)
		return
	var ap: AnimationPlayer = v["ap"]
	if ap.current_animation == "Idle":
		var obzri: String = "Idle1" if _rng.randf() < 0.6 or bool(v["kohut"]) else "Idle2"
		if not bool(v["kohut"]) and obzri == "Idle2":
			v["do"] = _cas + _hraj(v, obzri, _rng.randf_range(0.9, 1.15)) * _rng.randf_range(1.0, 2.0)
		else:
			v["do"] = _cas + _hraj(v, obzri, _rng.randf_range(0.9, 1.15))
	else:
		_pokoj(v)


## Vyrušenie (hráč pri kurníku, rozsvietenie): všetci sa čoskoro obzrú.
func _vyrus(vzdy := false) -> void:
	if _cas < _vyrus_do and not vzdy:
		return
	_vyrus_do = _cas + 8.0
	for v in _vtaky:
		v["seq"] = []
		v["do"] = _cas + _rng.randf_range(0.05, 0.7)
		if (v["ap"] as AnimationPlayer).current_animation != "Idle":
			_pokoj(v)
			v["do"] = _cas + _rng.randf_range(0.05, 0.7)
	_kvokni(-2.0)


func _kvokni(db := -6.0) -> void:
	if _kvok == null or _kvok.playing:
		return
	_kvok.stream = load("res://zvuky/%s.wav" % KVOK[_rng.randi() % KVOK.size()])
	_kvok.pitch_scale = _rng.randf_range(0.92, 1.12)
	_kvok.volume_db = db + _prostredie_db()
	_kvok.play()
	if _test:
		print("TEST HYDINA kvok %.1f dB %.1f" % [_kvok.volume_db, _cas])


func _cerpadlo_ide(h) -> bool:
	if not ("namontovane" in h) or h.el == null:
		return false
	for m in h.k.get("mounts", []):
		if str(m.get("acc", "")) == "motor" and h.namontovane.has(m["id"]):
			var c = h.el.obvod_zariadenia(m["id"])
			return c != null and h.el.zivy(c)
	return false


func _process(dt: float) -> void:
	_cas += dt
	_kontrola -= dt
	if _kontrola <= 0.0:
		_kontrola = 0.25
		var h = _hra()
		if h:
			var sv := false
			for l in h.svetla.values():
				if is_instance_valid(l) and (l as Light3D).light_energy > 0.3:
					sv = true
					break
			if sv and not _svetlo:
				if _test:
					print("TEST HYDINA svetlo %.1f" % _cas)
				_svetlo = sv
				_vyrus(true)
			_svetlo = sv
			if h.hrac and is_instance_valid(h.hrac):
				var bl: bool = (h.hrac as Node3D).global_position.distance_to(global_position + global_basis * Vector3(0, 0, 0.6)) < 1.7
				if bl and not _blizko:
					if _test:
						print("TEST HYDINA blizko %.1f" % _cas)
					_vyrus()
				_blizko = bl
			var cp := _cerpadlo_ide(h)
			if cp and not _cerpadlo:
				if _test:
					print("TEST HYDINA cerpadlo %.1f" % _cas)
				_buc_dalsi = _cas + 3.5
			_cerpadlo = cp
	for v in _vtaky:
		if _cas >= float(v["do"]):
			_dalej(v)
	if _cas >= _kvok_dalsi:
		_kvok_dalsi = _cas + (_rng.randf_range(9.0, 20.0) if _svetlo else _rng.randf_range(18.0, 40.0))
		_kvokni(-9.0 if not _svetlo else -6.0)
	if _cas >= _buc_dalsi and _buc:
		_buc_dalsi = _cas + (_rng.randf_range(70.0, 140.0) if _cerpadlo else _rng.randf_range(22.0, 40.0))
		_buc.pitch_scale = _rng.randf_range(0.9, 1.06)
		_buc.volume_db = -3.0 + _prostredie_db()
		_buc.play()
		if _test:
			print("TEST HYDINA buc %.1f" % _cas)
