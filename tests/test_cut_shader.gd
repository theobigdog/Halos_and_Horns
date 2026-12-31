# Nothing in the game uses what tools/cut_shader.py takes out of Godot's own shader: it would simply not be drawn in the finished game, and be there
# when the game is played from source. So every script, scene and project setting is looked through for the words that would switch such a thing on.
#   godot --headless -s res://tests/test_cut_shader.gd
extends SceneTree

# [what it is, the words that would mean we use it]
const GONE := [
	["global light", "sdfgi_|VoxelGI|LightmapGI"],
	["area lamps", "AreaLight3D"],
	["lamps, spots or suns with a size (their light and shadow get softer with distance)", "\\blight_size\\b|light_angular_distance|PARAM_SIZE\\b"],
	["a sun's shadows blended where they meet", "directional_shadow_blend_splits"],
	["reflections found in the picture", "\\bssr_|environment_set_ssr"],
	["bumps and shine of decals", "TEXTURE_NORMAL\\b.*[Dd]ecal|[Dd]ecal.*TEXTURE_(NORMAL|ORM)|\\btexture_(normal|orm)\\b"],
	["flat crowds", "TRANSFORM_2D"],
]
const WHERE := ["res://scripts", "res://assets"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	var files := ["res://project.godot", "res://boot.tscn", "res://main.tscn"]
	for d in WHERE:
		_find(d, files)
	check(files.size() > 300, "there is something to look through (%d files)" % files.size())
	var texts := {}
	for f: String in files:
		texts[f] = FileAccess.get_file_as_string(f)
	for g: Array in GONE:
		var re := RegEx.create_from_string(g[1])
		var there := []
		for f: String in texts:
			for m in re.search_all(texts[f]):
				there.append("%s: %s" % [f.trim_prefix("res://"), m.get_string()])
		check(there.is_empty(), "%s: not in the game%s" % [g[0], "" if there.is_empty() else ", but %s (then it has to stay in tools/cut_shader.py)" % ", ".join(there.slice(0, 5))])
	# Spots that throw a picture: a lamp's (the disco balls) stays. Nothing here is made as a spot and given one.
	var spots := []
	for f: String in texts:
		if "light_projector" in texts[f] and "SpotLight3D" in texts[f]:
			spots.append(f)
	check(spots.is_empty(), "spots throw no picture %s" % [spots])
	# Its list and this one belong together.
	var tool := FileAccess.get_file_as_string("res://tools/cut_shader.py")
	check(tool.count("\n\t[\"") == 16, "every cut of the tool is looked for here (%d of 16: a new one needs its words above)" % tool.count("\n\t[\""))
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(failures)


func _find(dir: String, files: Array) -> void:
	for d in DirAccess.get_directories_at(dir):
		_find(dir + "/" + d, files)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["gd", "tscn", "tres", "gdshader"]:
			files.append(dir + "/" + f)
