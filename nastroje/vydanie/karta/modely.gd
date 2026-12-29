extends SceneTree
## Načíta každý model z balíka priamo z .glb (prázdny sklad), ako pri prvom spustení po inštalácii: aj jeho pôvodné povrchy
## potrebujú programy karty. Spúšťa programy.sh.
const Z := preload("res://skripty/zdroje.gd")

func _supis(rel: String, von: PackedStringArray) -> void:
	for d in DirAccess.get_directories_at(Z.cesta("modely").path_join(rel)):
		_supis(rel.path_join(d), von)
	for f in DirAccess.get_files_at(Z.cesta("modely").path_join(rel)):
		if f.ends_with(".glb"):
			von.append(rel.path_join(f).trim_suffix(".glb"))


func _initialize() -> void:
	await process_frame
	Z.zapni_obrazky_modelov()
	await load("res://skripty/zahriatie.gd").rozbehni(root)
	var v := PackedStringArray()
	_supis("", v)
	var n := 0
	for id in v:
		var m = Z.model(id)
		if m:
			root.add_child(m)
			n += 1
			for i in 2:
				await process_frame
			m.queue_free()
		await process_frame
	print("MODELY načítané ", n, " z ", v.size())
	quit()
