# The engine has some sixty shaders of its own. At a brand-new player's first start it turned each into what graphics cards take, before our first line ran:
# 1.2 s on a fast PC. Their files come with the game now. tools/make_shader_pack.gd makes them, as it does ours, into assets/shaders/engine/ (not in git).
# The engine looks for such a file in user://shader_cache and then, as it begins, in res://.godot/shader_cache: too early for a script to bring them, and no
# export filter takes a folder with a dot. An export plugin can put a file anywhere in the pack.
#   - They are the same for every card (looked at on NVIDIA and AMD): but for four bytes nobody ever sets or reads, and those change from run to run.
#   - Of another Godot, or another text around them (tools/cut_shader.py), they have other names: the engine finds none and makes its own, as it always did.
# Only the editor runs this, as it exports. The game doesn't take it along (export_presets.cfg).
@tool
extends EditorPlugin

var _bring: EditorExportPlugin


func _enter_tree() -> void:
	_bring = Bring.new()
	add_export_plugin(_bring)


func _exit_tree() -> void:
	remove_export_plugin(_bring)
	_bring = null


class Bring extends EditorExportPlugin:
	const FROM := "res://assets/shaders/engine/"
	const TO := "res://.godot/shader_cache/"

	func _get_name() -> String:
		return "EngineShaders"

	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		var n := 0
		for kind in DirAccess.get_directories_at(FROM):
			for g in DirAccess.get_directories_at(FROM + kind):
				for f in DirAccess.get_files_at(FROM + kind + "/" + g):
					add_file("%s%s/%s/%s" % [TO, kind, g, f], FileAccess.get_file_as_bytes("%s%s/%s/%s" % [FROM, kind, g, f]), false)
					n += 1
		print("[engine_shaders] %d of the engine's own shaders come along%s" % [n, "" if n > 0 else ": none there (tools/make_shader_pack.gd makes them)"])
