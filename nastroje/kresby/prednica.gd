extends SceneTree
## Snímka prístroja spredu na priehľadnom pozadí (kryty v ui/kryt a obrázky vecí v ikony/).
## godot --path godot -s ../nastroje/kresby/prednica.gd -- --st=siren,motor --miesto="…" --yaw=0 --pitch=0 --fov=12 --exp=0.66 --ciel=/tmp/kryty [--vel=1024]
var a := {}
func _initialize() -> void:
	for x in OS.get_cmdline_user_args():
		var p := x.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	_bez()
func _bez() -> void:
	var P = load("res://skripty/predmety.gd"); var PR = load("res://skripty/pristroje.gd")
	PR.miesto = a.get("miesto", ""); var n := int(a.get("vel", "1024"))
	var vp := SubViewport.new(); vp.size = Vector2i(n, n); vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_8X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.own_world_3d = true; root.add_child(vp)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.86, 0.9, 1.0); e.ambient_light_energy = float(a.get("okolie", "0.55")); e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = float(a.get("exp", "0.66")); e.ssao_enabled = true; e.ssao_radius = 0.12; e.ssao_intensity = 1.4
	var sky := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(0.75, 0.8, 0.9); pm.sky_horizon_color = Color(0.95, 0.95, 0.95); pm.ground_bottom_color = Color(0.25, 0.24, 0.22); pm.ground_horizon_color = Color(0.6, 0.6, 0.6); sky.sky_material = pm; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	we.environment = e; vp.add_child(we)
	for q in [[-42.0, -38.0, 1.9, Color(1, 0.97, 0.92), true], [-10.0, 55.0, 0.5, Color(0.8, 0.88, 1.0), false], [35.0, 10.0, 0.18, Color(1, 1, 1), false]]:
		var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(q[0], q[1], 0); l.light_energy = q[2]; l.light_color = q[3]; l.shadow_enabled = q[4]; l.shadow_blur = 1.6; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 12; vp.add_child(l)
	var cam := Camera3D.new(); cam.fov = float(a.get("fov", "12")); cam.near = 0.02; vp.add_child(cam)
	var mie := {}
	for t in str(a["st"]).split(","):
		var k: Node3D = P.zariadenie(t); vp.add_child(k)
		k.rotation_degrees = Vector3(float(a.get("pitch", "0")), float(a.get("yaw", "0")), 0)
		await process_frame
		var bb := AABB(); var prvy := true
		for m in k.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.visible: continue
			var b: AABB = m.global_transform * m.get_aabb(); bb = b if prvy else bb.merge(b); prvy = false
		var vel := maxf(bb.size.x, bb.size.y); var c := bb.get_center()
		cam.position = Vector3(c.x, c.y, bb.end.z + vel * 0.52 / tan(deg_to_rad(cam.fov / 2.0))); cam.current = true
		for i in 14: await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s.png" % [a.get("ciel", "/tmp"), str(a.get("meno", t))]); print("OK ", t, " ", bb.size)
		k.queue_free(); await process_frame
	quit()
