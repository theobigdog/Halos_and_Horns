# The map you last played is built behind the menu (main._map_work, Dec 18), not before it: Practice pressed early waits
# for it, another map loaded meanwhile (a host's) wins, and the sliced build makes the same world as a build at once.
#   godot --headless -s res://tests/test_map_later.gd
# (Headless runs build the map at once, so the test starts the work itself, as _finish_loading does.)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


# Waits for something, but never for good. (On slow cores with other suites beside it, with every skin to be made first: over a minute.)
func until(what: Callable, limit_ms := 240000) -> bool:
	var t := Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec() - t > limit_ms:
			return false
		await process_frame
	return true


func _map(title: String, extra: int) -> Dictionary:
	var m := MapData.empty_map(title)
	for i in 6 + extra:
		m["pieces"].append({"type": "model", "model": "dungeon/wall", "pos": [i * 4.0 - 12.0, 0, -14], "rot": [0, 0, 0], "size": [1, 1, 1]})
	m["pieces"].append({"type": "building", "kind": "shop", "pos": [12, 0, 10], "rot": [0, 0, 0], "look": 1})
	m["pieces"].append({"type": "building", "kind": "cottage", "pos": [-14, 0, 10], "rot": [0, 0, 0], "look": 0})
	m["pieces"].append({"type": "water", "pos": [0, 0.03, 4], "rot": [0, 0, 0], "size": [6, 0.06, 4]})
	return m


func _census() -> Array:
	var kinds := {}
	for c in main.world_root.get_children():
		if not c.is_queued_for_deletion():
			kinds[c.get_class()] = kinds.get(c.get_class(), 0) + 1
	return [kinds, main.PLACED_PROPS.size() if "PLACED_PROPS" in main else 0]


func _pend(path: String) -> void:
	main._drop_map_later()
	main._settings.set_value("maps", "last", path)
	main._map_later = "waiting"
	main._map_work()


func _run() -> void:
	await frames(10)
	var here: String = main.map_path
	var start: Dictionary = main.map_data
	var a := MapData.user_path_for("Later A", false)
	MapData.save_file(_map("Later A", 0), a)
	var all: Dictionary = MapData.load_file(a)
	check(all.get("name", "") == "Later A" and all["pieces"].size() >= 9, "a map to remember, saved")

	# Built at once, to compare with.
	main.load_map(all, a)
	await frames(4)
	var at_once := _census()
	main.load_map(start, here)
	await frames(4)

	# Behind the menu, by itself.
	_pend(a)
	check(main.map_pending() and main.map_data["name"] != "Later A", "the menu is up and the last map isn't there yet")
	check(await until(func(): return not main.map_pending()), "left alone, it gets built")
	await frames(4)
	check(main.map_data["name"] == "Later A" and main.map_path == a, "...and it's the one in use")
	check(str(_census()) == str(at_once), "...the same world as built at once (%s)" % str(at_once))
	main.load_map(start, here)
	await frames(4)

	# As a windowed start leaves it: no map at all, only what is asked about one, till the last map is there.
	main._first_map(true)
	await frames(4)
	check(main.map_path == "" and main.map_data["pieces"].size() == 2 and main.world_root != null, "a start puts up nothing: it only says where the two sides would begin")
	_pend(a)
	check(await until(func(): return not main.map_pending()), "...and the last map takes its place")
	await frames(4)
	check(main.map_path == a and str(_census()) == str(at_once), "...the same world as built at once")
	# No last map, or it is gone: the built-in one, in full.
	main._first_map(false)
	await frames(4)
	var small := _census()
	var small_pieces: int = main.map_data["pieces"].size()
	check(main.map_path == here and small_pieces > 3, "the small built-in map at once (%d pieces)" % small_pieces)
	for gone in ["", "user://maps/gone.json"]:
		main._first_map(true)
		await frames(4)
		_pend(gone)
		check(await until(func(): return not main.map_pending()), "nothing to remember (\"%s\")" % gone)
		await frames(4)
		check(main.map_path == here and main.map_data["pieces"].size() == small_pieces and str(_census()) == str(small), "...the small built-in map is made in full (%s)" % str(small))
	main.load_map(start, here)
	await frames(4)

	# A map picked or voted for that won't open: the one there stays (a lobby's guests have it too). With only a start's ground: the built-in one.
	main._in_slices = true
	main.load_map(all, a)
	await frames(4)
	main.change_map("user://maps/gone.json")
	check(await until(func(): return not main.map_pending() and main._map_screen == null), "a map that won't open: the loading screen goes")
	await frames(4)
	check(main.map_path == a and str(_census()) == str(at_once), "...and the map that was there stays")
	main._first_map(true)
	await frames(4)
	main.change_map("user://maps/gone.json")
	check(await until(func(): return not main.map_pending() and main._map_screen == null), "the same as the game starts")
	await frames(4)
	check(main.map_path == here and str(_census()) == str(small), "...the small built-in map, in full")
	main._in_slices = false
	main.load_map(start, here)
	await frames(4)

	# A host's map arrives part way.
	_pend(a)
	await frames(3)
	main.load_map(_map("From the host", 3))
	check(not main.map_pending() and main.map_data["name"] == "From the host", "another map loaded meanwhile ends the work")
	await frames(90)
	check(main.map_data["name"] == "From the host", "...and stays")
	main.load_map(start, here)
	await frames(4)

	# Practice, pressed straight away (twice: the second press does nothing).
	_pend(a)
	var before_it: bool = main.map_going_in()   # (as the effects' little view asks: fx_warmup.gd)
	main._when_map_ready(main.start_practice)
	main._when_map_ready(main.start_practice)
	check(main.mode == "menu" and main._map_screen != null, "Practice pressed early: the loading screen, not a half-built map")
	var held := []   # (asked with every piece that comes: a small map can go in between two frames)
	var look := func(n: Node): if n.get_parent() == main.world_root: held.append(main.map_going_in())
	node_added.connect(look)
	check(await until(func(): return main.mode == "practice"), "...then the round starts")
	node_added.disconnect(look)
	check(not before_it and true in held and not main.map_going_in(), "...no effect is drawn for later while it goes into the world, before and after it is")
	check(main.map_data["name"] == "Later A" and not main.map_pending(), "...on the last map, all of it")
	check(main._map_screen == null, "...with the loading screen let go")
	main._show_menu("")
	await frames(10)
	main.load_map(start, here)
	await frames(4)

	# Joined a game while waiting for Practice: no practice round starts over it.
	_pend(a)
	main._when_map_ready(main.start_practice)
	await frames(2)
	main.mode = "client"
	await frames(30)
	check(main.mode == "client", "a game joined meanwhile isn't thrown over by the Practice that was waiting")
	main.mode = "menu"
	main._drop_map_later()
	check(not main.map_going_in(), "...and the effects are drawn again")

	# Creative opened while the map is still on its way.
	_pend(a)
	await frames(2)
	main.open_editor()
	await frames(20)
	check(main.editor != null and main.editor.active(), "Creative opens at once")
	var editing: String = main.editor.map.get("name", "") if "map" in main.editor else ""
	main._show_menu("")
	await until(func(): return not main.map_pending(), 60000)
	await frames(4)
	check(main.mode == "menu" and main.map_data["name"] == "Later A" and not main.map_pending(), "...and leaving it brings the last map back (was building \"%s\")" % editing)

	# What somebody waits for goes before all that nobody does (a new player's PC has hundreds of those queued after the first map).
	var jobs: GDScript = load("res://scripts/bg_tasks.gd")
	for i in jobs.pool_size() * 4:
		jobs.add(func(): OS.delay_msec(100), "nobody waits")
	var got = await main.OffMain.run(func(): return 7, "somebody waits", true)
	check(got == 7 and jobs.pending() > jobs.pool_size(), "work somebody waits for goes before the rest (%d others still to do)" % jobs.pending())
	await until(func(): return jobs.pending() == 0, 60000)

	# What a round may ask for is there before it begins, from source too: read in the middle of one, it held the host still, and a disguise slid further than the real crate (Jan 1).
	check(["minion", "choir_works", "tipping", "knock", "rides", "prop_settle"].all(func(n): return ResourceLoader.has_cached("res://scripts/%s.gd" % n)), "a round's scripts are read at the start")
	# What moves the props is read when no button of the menu waits for anything any more, and at once where there is an E to press (Jan 1).
	var kits: GDScript = load("res://scripts/prop_kits.gd")
	var movers := func() -> int: return jobs._work.values().filter(func(c): return c is Callable and c.is_valid() and c.get_object() == main.PropsAhead).size()
	var were: int = movers.call()
	kits._until = Time.get_ticks_msec() + 60000
	kits._going = true   # (as if the others were still being read: from source they never are)
	main._read_movers([["dungeon/chest", Vector3.ZERO]])
	await frames(5)
	var in_menu: int = movers.call() - were
	main.mode = "practice"
	await frames(2)
	var in_round: int = movers.call() - were
	main.mode = "menu"
	kits._going = false
	check(in_menu == 0 and in_round == 1, "what moves the props waits in the menu, and not in a round (%d, %d)" % [in_menu, in_round])
	await until(func(): return jobs.pending() == 0, 60000)

	# While a worker is making a piece, the main thread keeps off the scripts it uses.
	var ahead: GDScript = main.PropsAhead
	var off: GDScript = main.OffMain
	await until(func(): return not off.at_work(), 10000)
	var none := func() -> int: return ahead._made.size()
	ahead._list_for = main.PLACED_PROPS
	ahead._list = ["crate", "barrel"]
	ahead._made.clear()
	ahead._next = 0
	off._busy = 1   # (as if)
	ahead.tick(main.PLACED_PROPS)
	check(none.call() == 0, "no round prop is made ahead while a worker is at it")
	create_timer(0.3).timeout.connect(func(): off._busy = 0)
	var before := Engine.get_process_frames()
	await off.idle()
	check(not off.at_work() and Engine.get_process_frames() > before, "...the Tutorial waits for it, and frames go by")
	ahead._next = 0
	ahead.tick(main.PLACED_PROPS)
	check(none.call() >= 1, "...and after it they are made again")   # (the menu may have made one more by then)

	# What a start says of a map before one is made is what the small map's own file says (main._first_map), and the game begins with its sizes.
	var first: Dictionary = MapData.load_file(MapData.BUILT_IN[0])
	first["pieces"] = first["pieces"].filter(func(p): return p["type"] in ["angel_spawn", "demon_spawn"])
	check(var_to_str(main.NO_MAP_YET) == var_to_str(first) and var_to_str(MapData.clean(main.NO_MAP_YET)) == var_to_str(first), "the map a start begins with, in a few words, is the small one without its pieces")
	var fresh: Node = main.get_script().new()
	var at: Array = first["pieces"].map(func(p): return MapData.vec(p["pos"]))
	check(fresh.MAP_HALF == first["size"] and fresh.CEILING == first["ceiling"] and fresh.PROP_COUNT == first["random_props"] and [fresh.ANGEL_SPAWN, fresh.DEMON_SPAWN] == at, "...and as large, and with its starts")
	fresh.free()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(a))
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	quit(1 if failures else 0)
