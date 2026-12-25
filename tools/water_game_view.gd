# The real game, hidden: water's rows in Creative's panel, and wading and swimming in a test play from there.
#   $env:APPDATA = <an empty folder>   (or it writes over the map being built on this PC, and the pictures may show a player's name)
#   tools\render_hidden.ps1 --resolution 1600x900 -s res://tools/water_game_view.gd '--' --out=C:/some/folder
# The game asks for the mouse in a round, hidden window or not, and all desktops share one: Main here never does.
extends SceneTree

class Main extends "res://scripts/main.gd":
	func _refresh_mouse() -> void:
		player.input_enabled = false   # (test_input moves it)

const MapData = preload("res://scripts/map_data.gd")

var main: Node
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	main = load("res://main.tscn").instantiate()
	main.set_script(Main)
	root.add_child(main)
	_go.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func secs(s: float) -> void:
	var till := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < till:
		await process_frame


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.92)
	print("saved %s (mouse %d), at %s, seen from %s" % [name, Input.mouse_mode, main.player.global_position, root.get_camera_3d().global_position])


func block(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, kind: String) -> Dictionary:
	return {"type": "ground", "look": main.GroundBlock.KINDS.keys().find(kind), "pos": [(x0 + x1) * 0.5, y0, (z0 + z1) * 0.5], "size": [x1 - x0, y1 - y0, z1 - z0]}


func _go() -> void:
	if not main.booted:
		await main.boot_done
	await frames(5)
	if main.tutorial != null:
		main.tutorial.queue_free()
	main.open_editor()
	await frames(5)
	var ed = main.editor
	# a pool 2 m deep and a stream 0.6 m deep, let into a terrace 2.1 m high, with steps up to it
	var pieces := [block(-14, 14, 0, 2.1, -9, -4, "paving"), block(-14, 14, 0, 2.1, 6, 10, "paving"), block(-14, -9, 0, 2.1, -4, 6, "paving"),
			block(-1, 1, 0, 2.1, -4, 6, "paving"), block(9, 14, 0, 2.1, -4, 6, "paving"), block(1, 9, 0, 1.43, -4, 6, "earth"),
			{"type": "water", "pos": [-5, 0.03, 1], "size": [8, 0.06, 10], "depth": 2.0, "wade": true, "flow": -1},
			{"type": "water", "pos": [5, 1.46, 1], "size": [8, 0.06, 10], "depth": 0.6, "wade": true},
			{"type": "demon_spawn", "pos": [5, 1.5, 5]}, {"type": "angel_spawn", "pos": [0, 2.1, 8]},
			{"type": "prop", "prop": "crate", "pos": [6.6, 1.46, -1.5]}, {"type": "prop", "prop": "barrel", "pos": [7.4, 1.46, 0.5]}]
	ed.map = MapData.clean({"name": "Water", "size": 40, "random_props": 0, "time": "day", "weather": "clear", "pieces": pieces})
	ed._rebuild_ground()
	ed._rebuild_all()
	ed._sync_settings()
	ed.set_view(Vector3(2, 9.5, 15), -0.62, 0.12)
	await secs(2.0)
	ed.select(6)
	await secs(1.0)
	await shot("inspector_deep_wade")
	ed.set_value(6, "bare", true)   # (as its rows do)
	ed.select(7)
	await secs(1.0)
	await shot("inspector_shallow")
	var thin: int = ed.place("water", Vector3(0, 0, 14))
	ed.select(thin)
	ed.set_view(Vector3(3, 5.0, 22), -0.5, 0.2)
	await secs(1.0)
	await shot("inspector_thin")
	ed.test_role = "demon"
	ed.test_play()
	await secs(1.5)
	main._start_hunting()
	var p = main.player
	p.global_position = Vector3(4.2, 1.5, 3.5)
	p.rotation.y = 0.0
	await secs(1.0)
	p.test_input = {"dir": Vector2(0, -1)}
	await secs(1.1)
	await shot("testplay_wading")
	p.test_input = {}
	p.velocity = Vector3.ZERO
	p.global_position = Vector3(-5, 0.1, 0.5)
	p.look(Vector2(0, 160))   # (from higher up)
	p.rotation.y = 0.0
	await secs(0.6)
	p.test_input = {"dir": Vector2.ZERO, "jump_held": true}
	await secs(2.0)
	p.test_input = {"dir": Vector2(0, -0.4), "jump_held": true}
	await secs(1.0)
	await shot("testplay_swimming")
	p.look(Vector2(0, -160))
	p.test_input = {}
	await secs(2.0)
	await shot("testplay_on_the_bed")
	await main.close_game()
