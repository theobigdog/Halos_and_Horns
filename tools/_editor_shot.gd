# Creative, opened with some land and a shaped ground block selected, as a picture (to check the panels).
#   tools/render_hidden.ps1 --resolution 1600x900 -s res://tools/_editor_shot.gd '--' --biome=meadow --out=ed_meadow
extends SceneTree

var main


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	for f in 5:
		await process_frame
	main.open_editor()
	for f in 5:
		await process_frame
	var ed = main.editor
	ed.set_terrain(str(args.get("biome", "meadow")))
	var gi: int = ed.place("ground:hell_brimstone", Vector3(3, 0, 3))
	ed.select(gi)
	ed.set_value(gi, "edge", 0.8)
	ed.set_view(Vector3(-20, 14, 22), -0.45, -0.75)
	for f in 40:
		await process_frame
	root.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % str(args.get("out", "ed")))
	print("shot")
	quit()
