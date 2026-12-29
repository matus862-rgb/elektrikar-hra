extends SceneTree
## Zabalí pozbierané programy karty: zabal.gd -- priečinok_shader_cache výstup_%d.pck [najviac MB v jednom súbore] [od čísla]
## [priečinok_shader_cache, ktorý už v hre je – z neho sa nič nepribalí]
## V hre ich pripája skripty/zahriatie.gd, engine ich potom nájde v res://.godot/shader_cache.

func _supis(koren: String, rel: String, von: PackedStringArray) -> void:
	for d in DirAccess.get_directories_at(koren.path_join(rel)):
		_supis(koren, rel.path_join(d), von)
	for f in DirAccess.get_files_at(koren.path_join(rel)):
		if f.ends_with(".vulkan.cache"):
			von.append(rel.path_join(f))


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var strop := (int(a[2]) if a.size() > 2 else 24) * 1048576
	var cislo := int(a[3]) if a.size() > 3 else 1
	var vsetky := PackedStringArray()
	_supis(a[0], "", vsetky)
	vsetky.sort()
	var p: PCKPacker = null
	var vel := 0
	var n := 0
	for rel in vsetky:
		if a.size() > 4 and FileAccess.file_exists(a[4].path_join(rel)):
			continue
		var b := FileAccess.get_file_as_bytes(a[0].path_join(rel)).size()
		if p == null or vel + b > strop:
			if p:
				p.flush()
				cislo += 1
			p = PCKPacker.new()
			if p.pck_start(a[1] % cislo) != OK:
				push_error("nedá sa zapísať " + a[1] % cislo)
				break
			vel = 0
		p.add_file("res://.godot/shader_cache/" + rel, a[0].path_join(rel))
		vel += b
		n += 1
	if p:
		p.flush()
	print("ZABALENÉ ", n, " programov, posledný súbor č. ", cislo)
	quit()
