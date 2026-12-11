# Creative, opened with some land and a shaped ground block selected, as a picture (to check the panels).
#   tools/render_hidden.ps1 --resolution 1600x900 -s res://tools/_editor_shot.gd '--' --biome=meadow --out=ed_meadow
extends SceneTree

var main


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_go.call_deferred()


func _go() -> void:
	if not main.booted:   # (a windowed main.gd starts up over several frames: Dec 10)
		await main.boot_done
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
	if args.has("sculpt"):
		# a mound and a dug-out hollow by hand, then the brush ring over the ground
		var T = load("res://scripts/terrain.gd")
		ed._set_sculpt("raise")
		ed._sculpt_begin(ed.camera.unproject_position(Vector3(-6, 0, 6)))
		for k in 8:
			T.brush(ed.map["terrain"], ed._sculpt_h, "raise", -6.0, 6.0, 5.0, 0.5)
			T.brush(ed.map["terrain"], ed._sculpt_h, "lower", 8.0, -2.0, 4.0, 0.25)
		ed._sculpt_end()
		await process_frame
		ed._show_ring(Vector3(4, main.terrain_height(Vector2(4, 8)), 8))
	for f in 40:
		await process_frame
	root.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % str(args.get("out", "ed")))
	print("shot")
	quit()
