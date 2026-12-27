extends RefCounted
## Lístie, ihličie a rastliny sa kývu v shaderi. Karta nevie, že ide o milimetre, a každé svetlo v ich dosahu preto kreslilo
## tiene celého okolia nanovo v každej snímke, aj keď sa nič iné nepohlo. Kývajúce sa lístie teraz vrhá tieň len od mesiaca
## (ten sa kreslí stále). Ostatné svetlá vidia jeho nehybnú kópiu, ktorá sa inak nezobrazuje, a tiene im vydržia hotové.

const KYVE := 1 << 10        # vrstva kývajúceho sa lístia
const STOJI := 1 << 11       # vrstva jeho nehybnej kópie (len tieň)
const VSETKO := 0xffffffff

static var _shadery := {}
static var _materialy := {}


## Drobné stále pohyby (dýchanie zákazníka, závesy v prievane) idú spoločným taktom 30× za sekundu. Každý z nich si vyžiada
## nové tiene celej izby; keď sa pohnú v tej istej snímke, kreslia sa raz a ostatné snímky sú voľné. Krok je pod 2 mm.
const TAKT := 1.0 / 30.0
static var _snimka := -1
static var _cas := 0.0
static var _takt := false
static var _po := false


## Snímka hneď po takte. Telo s kosťami karta prepočíta až v nej, preto sa v nej pohnú aj ostatné veci.
static func po_takte(u: Node) -> bool:
	kludovy_takt(u)
	return _po


static func kludovy_takt(u: Node) -> bool:
	var f := Engine.get_process_frames()
	if f != _snimka:
		_snimka = f
		_po = _takt
		_cas += u.get_process_delta_time()
		_takt = _cas >= TAKT
		if _takt:
			_cas = fmod(_cas, TAKT)
	return _takt


## Svetlo sa práve objavilo v scéne: ktoré lístie mu robí tieň.
static func svetlo(l: Light3D) -> void:
	l.shadow_caster_mask = VSETKO & ~(STOJI if l is DirectionalLight3D else KYVE)


static func priprav(koren: Node3D) -> int:
	var n := 0
	for g in koren.find_children("*", "GeometryInstance3D", true, false):
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or g.has_meta("dvojnik"):
			continue
		var m := _nehybny(g)
		if m == null:
			continue
		var k: GeometryInstance3D
		if g is MultiMeshInstance3D:
			k = MultiMeshInstance3D.new()
			k.multimesh = g.multimesh
		elif g is MeshInstance3D and g.skin == null:
			k = MeshInstance3D.new()
			k.mesh = g.mesh
		else:
			continue
		k.name = "TienListia"
		k.material_override = m
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		k.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		k.layers = STOJI
		k.set_meta("dvojnik", true)
		g.layers = KYVE
		g.set_meta("dvojnik", true)
		g.add_child(k)
		n += 1
	return n


## Ten istý materiál bez pohybu, alebo null, keď sa materiál nehýbe.
static func _nehybny(g: GeometryInstance3D) -> ShaderMaterial:
	var m: Material = g.material_override
	if m == null and g is MeshInstance3D and g.mesh and g.mesh.get_surface_count() == 1:
		m = g.get_active_material(0)
	var sm := m as ShaderMaterial
	if sm == null or sm.shader == null:
		return null
	if _materialy.has(sm):
		return _materialy[sm]
	var kod := sm.shader.code
	var i := kod.find("void vertex()")
	if i < 0 or not kod.substr(i, kod.find("void fragment()") - i).contains("TIME"):
		return null
	if not _shadery.has(sm.shader):
		var s := Shader.new()
		s.code = kod.replace("TIME", "0.0")
		_shadery[sm.shader] = s
	var k: ShaderMaterial = sm.duplicate()
	k.shader = _shadery[sm.shader]
	for p in ["sila_vetra", "chvenie"]:
		if kod.contains("uniform float " + p):
			k.set_shader_parameter(p, 0.0)
	_materialy[sm] = k
	return k
