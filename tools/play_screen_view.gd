# The play screen in the real game, hidden and silent: the map's name and maker in the corner, at any size of window.
#   $env:APPDATA = <an empty folder>   (the pictures would show this PC's player name otherwise)
#   tools\render_hidden.ps1 --resolution 1600x900 -s res://tools/play_screen_view.gd '--' --out=C:/some/folder/hud
#        --map=res://maps/cloud_nine.json   the map            --author="Some Player"  --name="A name"   as somebody's own map would have
#        --shrine="The Griefer"             the shrine open, with that look picked (its card's tooltip)
#        --role=demon  --as=crate           a demon, in this disguise                   --sizes=1600x900,1024x576,3440x1440
#        --rewards=angel:trail:storm_bolt,demon:trail:magma,demon:crown:horns_king   instead: from the menu, once its warming up is
#                 done, a voucher with these is opened for the first time: how long the longest frames were (nothing is saved)
extends SceneTree

class Main extends "res://scripts/main.gd":
	func _refresh_mouse() -> void:
		player.input_enabled = false   # (all desktops share one mouse: a tool never asks for it)

const MapData = preload("res://scripts/map_data.gd")
const FxWarmup = preload("res://scripts/fx_warmup.gd")

var main: Node
var _args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	main = load("res://main.tscn").instantiate()
	main.set_script(Main)
	root.add_child(main)
	_go.call_deferred()


func _secs(s: float) -> void:
	var till := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < till:
		await process_frame


func _go() -> void:
	if not main.booted:
		await main.boot_done
	await _secs(0.5)
	if main.tutorial != null:
		main.tutorial.queue_free()
	if _args.has("rewards"):
		await _rewards()
		OS.kill(OS.get_process_id())
	var map := MapData.load_file(str(_args.get("map", "res://maps/cloud_nine.json")))
	if _args.has("author"):
		map["author"] = _args["author"]
	if _args.has("name"):
		map["name"] = _args["name"]
	main.load_map(map)
	main.role = str(_args.get("role", "angel"))
	main.start_practice()
	await _secs(3.0)
	if main.role == "demon":
		main._start_hunting()
	if _args.has("as"):
		main.player.force_possess(_args["as"])
	await _secs(2.0)
	if _args.has("shrine"):
		main.player.global_position = main.SHRINE_POS + Vector3(0, 0.1, 0.4)
		await _secs(0.5)
		main._try_open_shrine()
		await _secs(1.0)
		for c in main._shrine_look.get_children():
			if str(c.tooltip_text).begins_with(str(_args["shrine"])):
				c.pressed.emit()
				c.set_pressed_no_signal(true)
				print("picked: %s" % [main._shrine_look_pick])
		await _secs(float(_args.get("wait", "12")))   # (the little pictures are made one at a time)
	for s in str(_args.get("sizes", "1600x900")).split(","):
		var wh := s.split("x")
		root.size = Vector2i(int(wh[0]), int(wh[1]))
		await _secs(1.2)
		await RenderingServer.frame_post_draw
		var to := "%s_%s.png" % [_args.get("out", "user://play"), s]
		print("%s: %s, corner %s, clock from %.0f" % [to, error_string(root.get_texture().get_image().save_png(to)), Rect2(main.map_name_label.position, main.map_name_label.size), main.status_label.position.x])
	OS.kill(OS.get_process_id())


func _rewards() -> void:
	var quiet := 0.0
	while quiet < 3.0 and Time.get_ticks_msec() < 280000:   # (as tutorial_game_view.gd: till everything drawn ahead in the menus has been)
		var from := Time.get_ticks_msec()
		await process_frame
		var at_work: bool = FxWarmup.loading or FxWarmup.busy or not FxWarmup._shaders_started or root.has_node("FxFirstDraw") or Time.get_ticks_msec() - from > 60
		quiet = 0.0 if at_work else quiet + (Time.get_ticks_msec() - from) / 1000.0
	print("everything drawn ahead after %.1f s" % (Time.get_ticks_msec() / 1000.0))
	var d: Dictionary = load("res://scripts/progress.gd").data()
	d["vouchers"] = 1
	d["offer"] = Array(str(_args["rewards"]).split(","))
	print("still at work: %s" % _at_work())
	for again in 5:   # (first: nothing opened, what the menu does by itself)
		var was := Time.get_ticks_usec()
		var p: Control = Control.new() if again in [0, 4] else load("res://scripts/voucher_panel.gd").open_panel(main.menu_panel)
		var call_ms := (Time.get_ticks_usec() - was) / 1000.0
		var long: Array[float] = []
		while long.size() < 120:
			await process_frame
			var now := Time.get_ticks_usec()
			long.append((now - was) / 1000.0)
			if long[-1] > 150.0:
				print("   frame %d took %.0f ms; at work: %s" % [long.size(), long[-1], _at_work()])
			was = now
		long.sort()
		print("%s: the call %.0f ms, the longest frames %.0f, %.0f, %.0f ms, the middle one %.1f" % [["nothing opened", "opened for the first time", "opened again", "and again", "nothing opened"][again], call_ms, long[-1], long[-2], long[-3], long[60]])
		p.visible = false
		await _secs(0.5)


func _at_work() -> String:
	return "loading %s, busy %s, started %s, drawing %s, builder %s, background %d" % [FxWarmup.loading, FxWarmup.busy, FxWarmup._shaders_started, root.has_node("FxFirstDraw"),
			load("res://scripts/body_builder.gd").working(), load("res://scripts/bg_tasks.gd").pending()]
