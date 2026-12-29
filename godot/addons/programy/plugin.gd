@tool
extends EditorPlugin
## Engine sa pri štarte pozrie, či v hre existuje res://.godot/shader_cache, a len vtedy v ňom neskôr hľadá pripravené programy
## karty. Bežný vývoz skryté priečinky vynecháva, preto ho sem pridá tento doplnok. Samotné programy sú v balik/modely/programy_karty_*.pck.

class Vyvoz extends EditorExportPlugin:
	func _get_name() -> String:
		return "programy_karty"

	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		add_file("res://.godot/shader_cache/tu.txt", "programy sú v balik/modely/programy_karty_*.pck\n".to_utf8_buffer(), false)

var _vyvoz: Vyvoz


func _enter_tree() -> void:
	_vyvoz = Vyvoz.new()
	add_export_plugin(_vyvoz)


func _exit_tree() -> void:
	remove_export_plugin(_vyvoz)
	_vyvoz = null
