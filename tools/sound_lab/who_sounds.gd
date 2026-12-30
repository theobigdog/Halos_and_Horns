# Which prop makes which sound on E: every prop's list, straight from what the game itself plays (prop_animator.gd _tool_kit and the kits' own tables).
#   godot --headless --path . -s res://tools/sound_lab/who_sounds.gd -- <out.json>
extends SceneTree

const PA = preload("res://scripts/prop_anims.gd")
const An = preload("res://scripts/prop_animator.gd")
const Lib = preload("res://scripts/prop_library.gd")


func _init() -> void:
	var out := {}
	for id: String in PA.TABLE:
		var kind: String = PA.kind(id)
		var a: Node = An.new()
		a.set("id", id)
		var kit: GDScript = a.call("_tool_kit")
		var got := []
		var consts: Dictionary = kit.get_script_constant_map()
		var time: Dictionary = kit.TIME if "TIME" in kit else consts.get("TIME", {})
		if time.has(kind):
			var tog: Dictionary = consts.get("TOGGLES", {})
			if kit.has_method("toggle_sounds") and (tog.has(kind) or id.begins_with("coffee_")):
				got = [kit.toggle_sounds(kind, true), kit.toggle_sounds(kind, false)]
			elif kit.has_method("sounds"):
				got = [kit.sounds(kind)]
		var type: Dictionary = Lib.TYPES.get(id, {})
		out[id] = {"kind": kind, "label": type.get("label", ""), "verb": PA.verb(id) if PA.new().has_method("verb") else "", "kit": kit.resource_path.get_file() if time.has(kind) else "prop_animator.gd", "sounds": got}
		a.free()
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out, " "))
	print("WROTE ", out.size())
	quit()
