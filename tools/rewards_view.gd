# Pictures of a voucher's choices (voucher_panel.gd) with an offer of your choice, off screen, and what the cards cost. (In the game's own
# window: tools/menu_view.gd, --only=voucher,inventory.)
#   tools\render_hidden.ps1 -s res://tools/rewards_view.gd '--' '--offer=angel:trail:holy_fire,demon:trail:magma,demon:trail:venom_flame' --out=C:/x/rewards
#        --owned   the Inventory instead (with some made-up copies)   --many=140  from this many vouchers   --all  ...on top of an everything-code
#                  --team=demon --slot=trail --tiers=4,3  what is picked on it   --spares --keep=2  only what is over that many   --down=600  scrolled
#        --trails  every blessing and flame, as a voucher's cards, on two sheets          --secs=3  how long they burn before the picture
#        --quests  the Quests panel by itself
#        --choice  what a special voucher can be spent on   --team=demon --kind=upper  which cards   --pick=3  the fourth one picked out   --keep  ...and kept
#                  --all  with everything owned already
#        --special  one that waits, with --quests or --owned
#        --low     as on Low graphics                                                 --cost    ...and how long a frame takes with them
#        --size=1600x1000
# Nothing is read from or written to anybody's progress (a tool's run keeps it in memory).
extends SceneTree

const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")
const Kit = preload("res://scripts/menu_kit.gd")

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
			var p := HBoxContainer.new()
			p.position = Vector2(120, 200)
			bg.add_child(p)
			for it in Unlocks.voucher_offer():
				p.add_child(load("res://scripts/voucher_panel.gd").choice_card(it))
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
		var panel = load("res://scripts/voucher_panel.gd")
		for it in Unlocks.every_item():
			if it["kind"] == "trail" and it["role"] == role:
				grid.add_child(panel.choice_card(it))
		await _shoot("_" + role)
		grid.queue_free()


func _choice() -> void:
	var page = load("res://scripts/choice_page.gd")
	page.team = str(_args.get("team", "angel"))
	page.kind = str(_args.get("kind", "head"))
	Progress.data()["all_items"] = _args.has("all")
	var p := PanelContainer.new()   # (in the game: a window, menu_wardrobe.gd special())
	p.add_theme_stylebox_override("panel", Kit.box("dark", 20.0, Vector2(30, 24)))
	var rows := Kit.col(16)
	p.add_child(rows)
	var on = page.new(Vector2(1500, 860), func(id: String): print("kept " + id))
	rows.add_child(on)
	rows.add_child(on.foot)
	_vp.add_child(p)
	for f in 120:   # (the cards come in a few at a time)
		await process_frame
	if _args.has("pick"):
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
	Progress.data()["vouchers"] = 0
	Progress.data()["all_items"] = _args.has("all")
	var script = load("res://scripts/owned_page.gd")
	script.keep = int(_args.get("keep", "1"))
	for f in 60:
		await process_frame
	var was := Time.get_ticks_usec()
	var kit = load("res://scripts/menu_kit.gd")
	kit.measure(Vector2(_vp.size), 1.0)
	var page = script.new(Vector2(_vp.size) / kit.u - Vector2(120, 120))
	page.position = Vector2(60, 60) * kit.u
	_vp.get_child(0).add_child(page)
	if _args.has("cost"):   # (opened, then from the top to the bottom in 5 seconds: the longest frames of each)
		var long: Array[float] = []
		var bar: float = page._sheet.custom_minimum_size.y
		var had := 0
		for f in 390:
			if f == 90:
				long.sort()
				print("Inventory opened: the longest frames %.0f, %.0f and %.0f ms" % [long[-1], long[-2], long[-3]])
				long.clear()
			if f >= 90:
				page._scroll.scroll_vertical = int(bar * (f - 90) / 300.0)
			await process_frame
			var now := Time.get_ticks_usec()
			long.append((now - was) / 1000.0)
			was = now
			var ids: Array = page._sheet.get_children().filter(func(c): return c.has_meta("id")).map(func(c): return c.get_meta("id"))
			if long[-1] > 100.0:
				print("  %.0f ms at frame %d, with these new: %s" % [long[-1], f, ids.slice(had)])
			had = ids.size()
		long.sort()
		print("...and scrolled through: %.0f, %.0f and %.0f ms, half of them under %.1f (%d cards made, %d not)" % [long[-1], long[-2], long[-3], long[150],
				page._sheet.get_children().filter(func(c): return c.has_meta("id")).size(), page._left.size()])
	page.team = str(_args.get("team", ""))
	page.slot = str(_args.get("slot", ""))
	if _args.has("tiers"):
		page.tiers = Array(str(_args["tiers"]).split(",")).map(func(t): return int(t))
	page.spares = _args.has("spares")
	page.fill()
	if _args.has("down"):
		for f in 5:
			await process_frame
		page._scroll.scroll_vertical = int(_args["down"])
	await _shoot("")
