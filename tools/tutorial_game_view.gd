# The Tutorial inside the real game (main.tscn), hidden and silent: how long it stops the game the first time it opens, and
# pictures of where it can be opened from. (The screen by itself, at any size: tutorial_screen_view.gd.)
#   powershell -File tools\render_hidden.ps1 --resolution 1920x1080 -s res://tools/tutorial_game_view.gd '--' --time
#        opens it from the menu as a first-time player would (the pipeline cache is off, so this is the worst there is) and
#        leafs through the cards; for each: the seconds until it plays and the longest frames till then
#        '--cards=round_angel,leap'  these cards (all of a team's: "angel", "demon")     --wait=0  don't wait for the warm-up
#        --bare   without the game round it (20 s instead of 3 minutes): its screen in an empty window, after the warm-up's
#                 own part for it (or --wait=0)
#        --probe  and what the longest frames were spent on (frame_probe.gd)
#   ... '--' --wait=0 '--shots=menu,offer,lobby,shrine,open' '--sizes=1920x1080,1280x720@1.5' --out=C:/x/g
#        pictures: C:/x/g_1920x1080_menu.png ... ("@1.5": the interface that much bigger, as in Settings)
# The menu's picture shows this PC's player name and maybe a room's code: never hand one on uncut.
extends SceneTree

const FrameProbe = preload("res://scripts/frame_probe.gd")
const FxWarmup = preload("res://scripts/fx_warmup.gd")

var main: Node
var _last := 0
var _long: Array = []       # [ms, when] of every frame over 33 ms since the last _mark
var _since := 0


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.trim_prefix("--" + name + "=")
		if a == "--" + name:
			return "1"
	return def


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_msec()
	if _last > 0 and now - _last > 33:
		_long.append([now - _last, now - _since])
	_last = now
	FrameProbe.frame()
	return false


func _mark() -> void:
	_long.clear()
	_since = Time.get_ticks_msec()


# What main.gd has of the Tutorial, with nothing else.
class Bare extends Node:
	const outfits := {}
	var tutorial: Control

	func open_tutorial(start := "") -> void:
		tutorial = load("res://scripts/tutorial_screen.gd").open(self, start, {"voice": true}, outfits)


func _go() -> void:
	FrameProbe.on = _arg("probe", "") != ""
	if _arg("bare", "") != "":
		load("res://scripts/keybinds.gd").setup({})
		main = Bare.new()
		root.add_child(main)
		var bb = load("res://scripts/body_builder.gd")
		for role in ["angel", "demon"]:   # (both bodies built and drawn, as they are in the menus)
			var b = load("res://scripts/bodies.gd").make(role, load("res://scripts/characters.gd").default_outfit(role))
			main.add_child(b)
			while str(b.get("pending")) != "":
				await process_frame
			b.position.z = -3
		await create_timer(1.0).timeout
		if _arg("wait", "1") != "0":
			bb.predraw_ok = true
			_mark()
			await FxWarmup._tutorial(self)
			print("its own warm-up %d ms, frames over 33 ms: %s" % [Time.get_ticks_msec() - _since, _tell(_long)])
		await _time()
		OS.kill(OS.get_process_id())
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.booted:
		await process_frame
	print("booted after %.1f s, window %s" % [Time.get_ticks_msec() / 1000.0, root.size])
	if _arg("wait", "1") != "0":
		await _warmed()
	if _arg("time", "") != "":
		await _time()
	if _arg("shots", "") != "":
		if main.tutorial != null:
			main.close_tutorial()
		await create_timer(1.5).timeout   # (the title screen fades in)
		for size in _arg("sizes", "1920x1080").split(","):
			root.size = Vector2i(int(size.get_slice("x", 0)), int(size.get_slice("x", 1).get_slice("@", 0)))
			root.content_scale_factor = float(size.get_slice("@", 1)) if "@" in size else 1.0
			await create_timer(0.3).timeout
			for what in _arg("shots", "").split(","):
				await _shot(what, size.replace("@", "_ui").replace(".", "_"))
	OS.kill(OS.get_process_id())   # (quit() hangs after drawing village pieces)


# Till everything the game draws ahead in its menus has been.
func _warmed() -> void:
	var quiet := 0.0
	while quiet < 3.0 and Time.get_ticks_msec() < 150000:
		var from := Time.get_ticks_msec()
		await process_frame
		var at_work: bool = FxWarmup.loading or FxWarmup.busy or not FxWarmup._shaders_started or root.has_node("FxFirstDraw") \
				or load("res://scripts/tutorial_stage.gd")._drawn.size() < 2 or Time.get_ticks_msec() - from > 60
		quiet = 0.0 if at_work else quiet + (Time.get_ticks_msec() - from) / 1000.0
	print("everything drawn ahead after %.1f s" % (Time.get_ticks_msec() / 1000.0))


func _time() -> void:
	var all := []
	for c in _arg("cards", "round_angel,leap,round_demon,fly").split(","):
		if c in ["angel", "demon"]:
			for g in load("res://scripts/tutorial_clips.gd").groups(c):
				all.append_array(g[1])
		else:
			all.append(c)
	for c in all:
		FrameProbe.report("before")
		_mark()
		var t := Time.get_ticks_msec()
		if main.tutorial == null:
			main.open_tutorial(c)
		else:
			if load("res://scripts/tutorial_clips.gd").team(c) != main.tutorial.team:
				main.tutorial.turn_to(load("res://scripts/tutorial_clips.gd").team(c))
			main.tutorial.go(c)
		var called := Time.get_ticks_msec() - t
		while main.tutorial.card == null or (main.tutorial.card.stage != null and not main.tutorial.card.stage.ready_to_play):
			await process_frame
		var plays := Time.get_ticks_msec() - t
		await process_frame
		var before := _long.duplicate()
		FrameProbe.report(c)
		_mark()
		await create_timer(_len(c)).timeout
		await process_frame
		print("%-14s call %4d ms, plays after %5d ms, frames over 33 ms till then: %s | in the clip: %s" % [c, called, plays, _tell(before), _tell(_long)])


func _len(_c: String) -> float:
	var s = main.tutorial.card.stage
	return 0.3 if s == null else (s.length + 0.2 if _arg("whole", "") != "" else 2.0)


func _tell(l: Array) -> String:
	return "none" if l.is_empty() else ", ".join(l.map(func(f): return "%d (at %d)" % f))


func _shot(what: String, size: String) -> void:
	var menu: Array = [main.menu_panel, main.lobby_panel, main.shrine_panel]
	match what:
		"offer":
			main._offer_due = true
			if main._offer == null:
				main._offer_tutorial()
			main._offer.visible = true
		"lobby":   # (only its panel: no room is opened for a picture)
			menu[0].visible = false
			menu[1].visible = true
		"shrine":  # (no round either: a running round would take the mouse, hidden window or not)
			main.set_process(false)   # (it would close it again, and ask for the mouse)
			main.role = _arg("role", "angel")
			main._shrine_pick = main.player.loadout[main.role].duplicate()
			main.state = main.State.HIDING
			main.player.frozen = false
			main._try_open_shrine()
			if not main.shrine_panel.visible:   # (nobody stands at it)
				main._fill_shrine_looks()
				main.shrine_panel.visible = true
			menu[0].visible = false
			main.state = main.State.LOBBY
			await create_timer(1.0).timeout
		"open":
			main.open_tutorial(_arg("start", "leap"))
			while main.tutorial.card.stage != null and (not main.tutorial.card.stage.ready_to_play or main.tutorial.card.stage.t < 3.0):
				await process_frame
	main._fit_panels()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "%s_%s_%s.png" % [_arg("out", "game"), size, what]
	root.get_texture().get_image().save_png(path)
	var panel: Control = {"menu": menu[0], "lobby": menu[1], "shrine": menu[2]}.get(what)
	print("%s  %s" % [path.get_file(), "" if panel == null else "panel %s of %s, needs %s" % [panel.get_global_rect(), root.get_visible_rect().size,
			main._scroll_panels.filter(func(e): return panel.is_ancestor_of(e[0]))[0][1].get_combined_minimum_size()]])
	if what == "offer":
		main._answer_offer(false)
	elif what == "open":
		main.close_tutorial()
	menu[0].visible = true
	menu[1].visible = false
	menu[2].visible = false
	main.set_process(true)
	await process_frame
