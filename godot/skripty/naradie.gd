extends RefCounted
## Ručné náradie na perforovanej doske v dielni: kladivo, kliešte, skrutkovače, vidlicové kľúče, vodováha, pásky.

const TV := preload("res://skripty/tvary.gd")
const PR := preload("res://skripty/pristroje.gd")
const SPT := preload("res://skripty/spotrebice.gd")
const X90 := Vector3(PI / 2, 0, 0)


## Háčik zastrčený do dierky dosky.
static func hacik(g: Node3D, p: Vector3) -> void:
	PR.drot(g, [p, p + Vector3(0, 0, 0.034), p + Vector3(0, 0.004, 0.044), p + Vector3(0, 0.016, 0.047)], 0.0022, TV.kov(0xb9bec4, 0.3), 8)


## Zámočnícke kladivo zavesené hlavou na dvoch háčikoch.
static func kladivo(g: Node3D, p: Vector3) -> void:
	var n := _uzol(g, p)
	var drevo := TV.mat(0x9b6e42, 0.55)
	var ocel := TV.kov(0x565b62, 0.36)
	var rucka := TV.lathe(n, [[0.0, -0.285], [0.011, -0.284], [0.0145, -0.276], [0.0155, -0.24], [0.0135, -0.18], [0.0105, -0.1], [0.0098, -0.05], [0.0115, -0.015], [0.0115, 0.026], [0.0, 0.027]], drevo, Vector3.ZERO, Vector3.ZERO, 24)
	rucka.scale = Vector3(1.0, 1.0, 1.35)
	TV.rb(n, 0.034, 0.026, 0.026, 0.004, ocel, Vector3(0, 0.008, 0))
	# okrúhle čelo a klinový nos
	TV.lathe(n, [[0.0, 0.0], [0.0105, 0.0], [0.0105, 0.014], [0.0145, 0.02], [0.0145, 0.034], [0.0128, 0.036], [0.0, 0.0365]], ocel, Vector3(-0.015, 0.008, 0), Vector3(0, 0, PI / 2), 28)
	var nos := PackedVector2Array([Vector2(0.015, -0.0045), Vector2(0.05, 0.008), Vector2(0.052, 0.0105), Vector2(0.05, 0.0125), Vector2(0.03, 0.018), Vector2(0.015, 0.0205)])
	TV.mi(n, SPT._vytlac(nos, 0.024), ocel, Vector3(0, 0, -0.012))
	TV.bx(n, Vector3(0.008, 0.002, 0.02), TV.kov(0x9aa0a6, 0.4), Vector3(0, 0.027, 0))
	for s in [-0.022, 0.022]:
		hacik(g, p + Vector3(s, -0.012, -p.z + 0.008))


## Kombinované kliešte s izolovanými rukoväťami.
static func klieste(g: Node3D, p: Vector3) -> void:
	var n := _uzol(g, p)
	var ocel := TV.kov(0x8f959c, 0.32)
	var guma := TV.plast(0xc22a24, 0.42, 0.35)
	for s: float in [-1.0, 1.0]:
		var cel := PackedVector2Array([Vector2(0.0008, -0.012), Vector2(0.0135, -0.008), Vector2(0.0145, 0.006), Vector2(0.0105, 0.03), Vector2(0.0062, 0.05), Vector2(0.0008, 0.0505)])
		if s < 0.0:
			for i in cel.size():
				cel[i].x = -cel[i].x
		TV.mi(n, SPT._vytlac(cel, 0.01), ocel, Vector3(0, 0, -0.005))
		PR.drot(n, [Vector3(-s * 0.006, 0.0, 0.0), Vector3(s * 0.006, -0.018, 0.0), Vector3(s * 0.0155, -0.032, 0.0)], 0.0055, ocel, 10)
		PR.drot(n, [Vector3(s * 0.0145, -0.03, 0.0), Vector3(s * 0.0225, -0.06, 0.0), Vector3(s * 0.0235, -0.1, 0.0), Vector3(s * 0.019, -0.142, 0.0)], 0.0072, guma, 12)
		TV.cy(n, 0.0092, 0.0092, 0.006, guma, Vector3(s * 0.0152, -0.0335, 0.0), Vector3(0, 0, s * 0.35), 16)
	# zúbky čeľustí, výrez na rúrky a čap
	for i in 7:
		TV.bx(n, Vector3(0.007, 0.0007, 0.0006), TV.mat(0x2b2e33, 0.6), Vector3(0, 0.032 + i * 0.0026, 0.0053))
	TV.cy(n, 0.0042, 0.0042, 0.0006, TV.mat(0x2b2e33, 0.7), Vector3(0, 0.021, 0.0052), X90, 18)
	TV.lathe(n, [[0.0, 0.0022], [0.005, 0.002], [0.0068, 0.0005], [0.0068, 0.0]], TV.kov(0xb9bec4, 0.28), Vector3(0, -0.003, 0.005), X90, 24)
	for s in [-1.0, 1.0]:
		hacik(g, p + Vector3(s * 0.016, -0.05, -p.z + 0.008))


## Skrutkovač s ryhovanou rukoväťou (krizovy = krížová špička).
static func skrutkovac(g: Node3D, p: Vector3, farba: int, dlzka: float, krizovy := false) -> void:
	var n := _uzol(g, p)
	var plast := TV.plast(farba, 0.3, 0.7)
	var cier := TV.plast(0x1b1d20, 0.45, 0.4)
	var ocel := TV.kov(0xb9bec4, 0.24)
	TV.lathe(n, [[0.0, 0.05], [0.008, 0.049], [0.0125, 0.044], [0.014, 0.034], [0.0135, 0.004], [0.0105, -0.012], [0.0098, -0.024], [0.0125, -0.034], [0.0118, -0.04], [0.007, -0.046], [0.0, -0.046]], plast, Vector3.ZERO, Vector3.ZERO, 30)
	for i in 6:
		var a := i * TAU / 6
		TV.rb(n, 0.0042, 0.05, 0.0042, 0.0018, cier, Vector3(cos(a) * 0.0128, 0.016, sin(a) * 0.0128)).rotation.y = -a
	TV.cy(n, 0.0032, 0.0032, dlzka, ocel, Vector3(0, -0.046 - dlzka / 2, 0), Vector3.ZERO, 12)
	var y := -0.046 - dlzka
	if krizovy:
		TV.cy(n, 0.0032, 0.0012, 0.008, TV.kov(0x4a4e54, 0.4), Vector3(0, y - 0.004, 0), Vector3.ZERO, 4)
	else:
		TV.mi(n, SPT._vytlac(PackedVector2Array([Vector2(-0.003, 0.004), Vector2(0.003, 0.004), Vector2(0.0042, -0.006), Vector2(0.0038, -0.012), Vector2(-0.0038, -0.012), Vector2(-0.0042, -0.006)]), 0.0014), TV.kov(0x4a4e54, 0.4), Vector3(0, y, -0.0007))
	hacik(g, p + Vector3(-0.0155, -0.036, -p.z + 0.008))
	hacik(g, p + Vector3(0.0155, -0.036, -p.z + 0.008))


## Obojstranný vidlicový kľúč; dĺžka v metroch.
static func kluc(g: Node3D, p: Vector3, dlzka: float) -> void:
	var n := _uzol(g, p)
	var r := dlzka * 0.105
	var driek := PackedVector2Array([Vector2(-r * 0.42, -dlzka * 0.42), Vector2(r * 0.42, -dlzka * 0.42), Vector2(r * 0.42, dlzka * 0.42), Vector2(-r * 0.42, dlzka * 0.42)])
	var tvar := driek
	for s: float in [-1.0, 1.0]:
		var rr := r * (1.0 if s > 0.0 else 0.84)
		var st := Vector2(0, s * dlzka * 0.42)
		var hl := PackedVector2Array()
		for i in 30:
			hl.append(st + Vector2(cos(TAU * i / 30.0) * rr, sin(TAU * i / 30.0) * rr * 1.08))
		tvar = Geometry2D.merge_polygons(tvar, hl)[0]
	for s: float in [-1.0, 1.0]:
		var rr := r * (1.0 if s > 0.0 else 0.84)
		var st := Vector2(0, s * dlzka * 0.42)
		var sm := Vector2(0, s).rotated(0.26)
		var bk := sm.orthogonal() * rr * 0.5
		var vyrez := PackedVector2Array([st - sm * rr * 0.15 - bk, st - sm * rr * 0.15 + bk, st + sm * rr * 1.6 + bk, st + sm * rr * 1.6 - bk])
		var po := Geometry2D.clip_polygons(tvar, vyrez)
		if not po.is_empty():
			tvar = po[0]
	TV.mi(n, SPT._vytlac(tvar, 0.0052), TV.kov(0xa9afb6, 0.26), Vector3(0, 0, -0.0026))
	TV.rb(n, r * 0.4, dlzka * 0.5, 0.0008, 0.0003, TV.kov(0x7d838a, 0.42), Vector3(0, 0, 0.0028))
	hacik(g, p + Vector3(0, dlzka * 0.36, -p.z + 0.008))


## Izolačná páska: rolka s papierovou dutinkou.
static func paska(g: Node3D, p: Vector3, farba: int) -> void:
	var n := _uzol(g, p)
	TV.lathe(n, [[0.0195, -0.0095], [0.034, -0.0095], [0.0345, -0.009], [0.0345, 0.009], [0.034, 0.0095], [0.0195, 0.0095], [0.0195, -0.0095]], TV.plast(farba, 0.32, 0.6), Vector3.ZERO, X90, 36)
	TV.lathe(n, [[0.018, -0.0095], [0.0196, -0.0095], [0.0196, 0.0098], [0.018, 0.0098], [0.018, -0.0095]], TV.mat(0xb59a72, 0.9), Vector3.ZERO, X90, 30)
	hacik(g, p + Vector3(0, 0.014, -p.z + 0.008))


## Hliníková vodováha s dvoma libelami.
static func vodovaha(g: Node3D, p: Vector3, dlzka := 0.4) -> void:
	var n := _uzol(g, p)
	var zlta := TV.plast(0xe8b91e, 0.35, 0.5)
	TV.rb(n, dlzka, 0.046, 0.02, 0.002, zlta, Vector3.ZERO)
	for s in [-1.0, 1.0]:
		TV.rb(n, 0.012, 0.048, 0.022, 0.003, TV.plast(0x1b1d20, 0.5, 0.3), Vector3(s * dlzka / 2, 0, 0))
	for x in [0.0, dlzka * 0.36]:
		TV.rb(n, 0.052 if x == 0.0 else 0.03, 0.026 if x == 0.0 else 0.034, 0.0215, 0.003, TV.mat(0x1f2226, 0.6), Vector3(x, 0, 0))
		var zvislo: bool = x != 0.0
		var ziar := TV.plast(0xb8e04a, 0.12, 0.9)
		TV.cy(n, 0.0058, 0.0058, 0.03 if zvislo else 0.04, ziar, Vector3(x, 0, 0.0092), Vector3.ZERO if zvislo else Vector3(0, 0, PI / 2), 16)
		for k in [-1.0, 1.0]:
			var pr := Vector3(x, k * 0.005, 0.0095) if zvislo else Vector3(x + k * 0.005, 0, 0.0095)
			TV.cy(n, 0.0061, 0.0061, 0.0008, TV.mat(0x15171a, 0.6), pr, Vector3.ZERO if zvislo else Vector3(0, 0, PI / 2), 16)
	for s in [-1.0, 1.0]:
		hacik(g, p + Vector3(s * dlzka * 0.3, -0.025, -p.z + 0.008))


static func _uzol(g: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	g.add_child(n)
	n.position = p
	return n
