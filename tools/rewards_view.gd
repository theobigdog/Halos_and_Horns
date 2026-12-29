# Pictures of the Rewards panel (voucher_panel.gd) with an offer of your choice, off screen, and what its cards cost:
#   tools\render_hidden.ps1 -s res://tools/rewards_view.gd '--' '--offer=angel:trail:holy_fire,demon:trail:magma,demon:trail:venom_flame' --out=C:/x/rewards
#        --owned   the page of what you own instead (with some made-up copies)      --spares  only what you own more than once
#        --trails  every blessing and flame, as Rewards cards, on two sheets          --secs=3  how long they burn before the picture
#        --quests  the Quests panel by itself
#        --choice  the special voucher's page   --team=demon --kind=upper  which cards   --pick=3  the fourth one picked out   --keep  ...and kept
#                  --all  with everything owned already
#        --special  one that waits, on the ordinary page or (with --quests) the Quests panel
#        --low     as on Low graphics                                                 --cost    ...and how long a frame takes with them
#        --size=1600x1000
# Nothing is read from or written to anybody's progress (a tool's run keeps it in memory).
extends SceneTree

const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")

var _args := {}
var _vp: SubViewport


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if _args.has("low"):
		load("res://scripts/graphics.gd").quality = 0
		load("res://scripts/effects.gd").quality = 0
	var s := str(_args.get("size", "1600x1000")).split("x")
	_vp = SubViewport.new()
	_vp.size = Vector2i(int(s[0]), int(s[1]))
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_vp)
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.25, 0.34)
	bg.size = _vp.size
	_vp.add_child(bg)
	Unlocks.force_all = false
	Unlocks.SaraSet.force_owned = false   # (as on anybody's PC)
	Progress.reset_memory()
	var d := Progress.data()
	d["home"] = {"angel": "AngelNovice", "demon": "DemonScamp"}
	Unlocks.grant(Unlocks.starter_items("angel", "AngelNovice") + Unlocks.starter_items("demon", "DemonScamp"), false)
	d["vouchers"] = 2
	d["level"] = 14
	d["xp"] = 310
	d["offer"] = Array(str(_args.get("offer", "angel:trail:holy_fire,demon:trail:magma,demon:head:Krampus")).split(","))
	if _args.has("choice") or _args.has("special"):
		Progress.give_choice("a_picture")
	if _args.has("choice"):
		await _choice()
	elif _args.has("quests"):
		var q = load("res://scripts/quest_panel.gd").new()
		q.position = Vector2(40, 40)
		bg.add_child(q)
		await _shoot("")
	elif _args.has("trails"):
		await _trails()
	elif _args.has("owned"):
		await _owned()
	else:
		load("res://scripts/voucher_panel.gd").level_bar().free()   # (its scripts loaded and the window settled: not what is timed)
		for f in 60:
			await process_frame
		for again in 2:   # (the first time, and once more: what the first one had to make ready)
			var was := Time.get_ticks_usec()
			var p = load("res://scripts/voucher_panel.gd").open_panel(bg)
			var long: Array[float] = []
			while long.size() < 90:
				await process_frame
				var now := Time.get_ticks_usec()
				long.append((now - was) / 1000.0)
				was = now
			long.sort()
			if _args.has("cost"):
				print("opened: the longest frames %.0f, %.0f and %.0f ms" % [long[-1], long[-2], long[-3]])
			if again == 1:
				await _shoot("")
			_vp.remove_meta("rewards_panel")
			p.free()
			await process_frame
	OS.kill(OS.get_process_id())


func _shoot(more: String) -> void:
	for f in 20:
		await process_frame
	await create_timer(float(_args.get("secs", "3"))).timeout
	if _args.has("cost"):
		await _cost(more)
	await RenderingServer.frame_post_draw
	var to := "%s%s.png" % [_args.get("out", "user://rewards"), more]
	print("%s: %s" % [to, error_string(_vp.get_texture().get_image().save_png(to))])


# A frame's time with the cards there: the middle and the longest of 200, and what the graphics card says of the last ones.
func _cost(what: String) -> void:
	var t: Array[float] = []
	var gpu := 0.0
	var views := _vp.find_children("*", "SubViewport", true, false)
	for v in views:
		RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	var was := Time.get_ticks_usec()
	for i in 200:
		await process_frame
		var now := Time.get_ticks_usec()
		t.append((now - was) / 1000.0)
		was = now
		for v in views:
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid()) / 200.0
	t.sort()
	print("cost%s: %d live cards, a frame %.2f ms (middle), %.2f ms (longest), %.2f ms of the graphics card for the cards" % [what, views.size(), t[100], t[-1], gpu])


func _trails() -> void:
	for role in ["angel", "demon"]:
		var grid := GridContainer.new()
		grid.columns = 8
		grid.position = Vector2(8, 8)
		_vp.add_child(grid)
		var panel = load("res://scripts/voucher_panel.gd").new()
		for it in Unlocks.every_item():
			if it["kind"] == "trail" and it["role"] == role:
				grid.add_child(panel._choice_card(it))
		await _shoot("_" + role)
		grid.queue_free()
		panel.free()


func _choice() -> void:
	var page = load("res://scripts/choice_page.gd")
	page.team = str(_args.get("team", "angel"))
	page.kind = str(_args.get("kind", "head"))
	Progress.data()["all_items"] = _args.has("all")
	var p = load("res://scripts/voucher_panel.gd").open_choice(_vp.get_child(0))
	for f in 120:   # (the cards come in a few at a time)
		await process_frame
	if _args.has("pick"):
		var on = p.find_children("*", "", true, false).filter(func(c): return c.get_script() == page)[0]
		var card: Button = on._grid.get_child(int(_args["pick"]))
		var was := Time.get_ticks_usec()
		card.button_pressed = true
		card.pressed.emit()
		print("picked out in %.1f ms" % ((Time.get_ticks_usec() - was) / 1000.0))
		if _args.has("keep"):
			on._keep.pressed.emit()
	await _shoot("")


func _owned() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in int(_args.get("many", "140")):
		var ids := Unlocks.roll_offer(rng)
		Progress.data()["offer"] = ids
		Progress.data()["vouchers"] = 1
		Unlocks.pick(ids[rng.randi() % ids.size()])
	var p = load("res://scripts/voucher_panel.gd").open_panel(_vp.get_child(0), Callable(), "owned")
	if _args.has("spares"):
		p.find_child("Spares", true, false).button_pressed = true
	await _shoot("")
