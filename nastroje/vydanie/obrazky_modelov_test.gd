extends SceneTree
## Obrázky modelov sa berú priamo zo súboru (zdroje.gd, ObrazkyModelu): musia vyjsť rovnaké, ako keby ich nahral engine. --script
func _initialize() -> void:
	var Z = load("res://skripty/zdroje.gd")
	Z.zapni_obrazky_modelov()
	var zle := 0; var n := 0
	for f in DirAccess.get_files_at(Z.cesta("modely")):
		if not f.ends_with(".glb"): continue
		var v := []
		for ako in 2:
			var doc := GLTFDocument.new(); var st := GLTFState.new(); var o := []
			if ako == 1: st.set_additional_data(Z.OBR, o)
			doc.append_from_file(Z.cesta("modely").path_join(f), st)
			var nd := doc.generate_scene(st)
			Z._oprav_textury(nd, o)
			var t := []
			for mi in nd.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var m = mi.mesh.surface_get_material(i)
					if m is BaseMaterial3D:
						for s in BaseMaterial3D.TEXTURE_MAX:
							var x = m.get_texture(s)
							if x: var im: Image = x.get_image(); t.append([mi.name, i, s, im.get_width(), im.get_height(), im.get_format(), im.has_mipmaps(), hash(im.get_data())])
			v.append(t); nd.free()
		n += v[0].size()
		if str(v[0]) != str(v[1]): zle += 1; print("OBM iné ", f, " ", v[0].slice(0, 2), " ", v[1].slice(0, 2))
	print("OBM HOTOVO obrázkov=", n, " zle=", zle)
	quit()
