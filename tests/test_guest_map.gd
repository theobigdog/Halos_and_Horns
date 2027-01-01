# A guest gets the host's map (net_game.s_map, main.take_map): made a slice at a time behind the loading screen, as the host's
# own is, and the host hears "ready" only when all of it is there. Whatever comes while it is being made: another map, the round,
# Build together, the guest leaving, a kick, the host gone.
# The host and the guest are the real game, both in this process, over ENet on this computer.
#   godot --headless -s res://tests/test_guest_map.gd [-- --port=7867]
# (Headless runs build a map at once, so the guest is told to go in slices. HH_IN_SLICES=1 does it for the tests/*.sh.)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const WALLS := 1500   # (so many that putting them in takes a good few frames)

var failures := 0
var port := 7867
var main            # the host
var net
var g               # the guest
var mine := ""      # the guest's own remembered map
var early := 0      # frames in which the host took the guest for ready and he wasn't
var watching := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.trim_prefix("--port="))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# Until it's so, or `seconds` have gone by.
func wait_for(so: Callable, seconds := 60.0) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not so.call():
		if Time.get_ticks_msec() > until:
			return false
		await process_frame
		if watching and net.peers.size() == 2 and net._loaders() == 0 and (g.map_pending() or g._map_screen != null):
			early += 1
	return true


func pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	await wait_for(func(): return Time.get_ticks_msec() > until, seconds + 1.0)


# A map with something of everything the host's words are about: a door, a portal, props, a switch and its lamp.
func _map(title: String, walls: int) -> Dictionary:
	var m := MapData.empty_map(title)
	m["pieces"][1]["pos"] = [0, 0.1, 14]   # (the demons' start, clear of the walls)
	for i in walls:
		m["pieces"].append({"type": "block", "pos": [i % 60 * 0.6 - 18.0, 0.5, i / 60 * 0.8 - 12.0], "rot": [0, 0, 0], "size": [0.3, 1, 0.3], "color": "#808080"})
	for x in [-14, 14]:
		m["pieces"].append({"type": "portal", "pos": [x, 0, 16], "rot": [0, 0, 0]})
	m["pieces"].append({"type": "building", "kind": "shop", "pos": [12, 0, -18], "rot": [0, 0, 0], "look": 1})
	m["pieces"].append({"type": "building", "kind": "cottage", "pos": [-14, 0, -18], "rot": [0, 0, 0], "look": 0})
	for i in 6:
		m["pieces"].append({"type": "prop", "prop": ["crate", "barrel", "chair"][i % 3], "pos": [i * 2.0 - 5.0, 0, 20], "rot": [0, 0, 0]})
	return MapData.clean(m)


func _census(of: Node) -> String:
	var kinds := {}
	for c in of.world_root.get_children():
		if not c.is_queued_for_deletion():
			kinds[c.get_class()] = kinds.get(c.get_class(), 0) + 1
	return str([kinds, of.PLACED_PROPS.size(), of.PORTALS.size()])


# Is what the guest stands in the host's map, all of it?
func _same() -> bool:
	return not g.map_pending() and MapData.fingerprint(g.map_data) == MapData.fingerprint(main.map_data) and _census(g) == _census(main)


# Nothing of a map that was dropped is still about.
func _clean() -> bool:
	return g._made_lots.all(func(m): return m.is_empty()) and g._ahead.is_empty() and g._map_screen == null and not g._still and not g._map_hurry


func _host_picks(m: Dictionary) -> void:
	main.load_map(m, "")
	net.send_map_to_all()


func _join(all_of_it := true) -> void:
	g.join_address = "127.0.0.1"
	g.join_port = str(port)
	g.my_name = "Ben"
	g._on_join_pressed()
	if all_of_it:
		await wait_for(func(): return net.peers.size() == 2 and net._loaders() == 0)
		await wait_for(func(): return not g.map_pending() and g._map_screen == null)


func _gone() -> void:
	await wait_for(func(): return net.peers.size() == 1 and g.mode == "menu", 20.0)


# The guest's map is on its way, and stays there: `half`, with the old world gone and part of the new one standing.
func _hold(half := false) -> bool:
	var there := await wait_for(func(): return g._map_later == g.FROM_HOST and (not half or _part()))
	g.set_process(false)   # (nothing moves a slice on but main._process)
	return there and (not half or _part())


func _part() -> bool:
	var n: int = g.world_root.get_child_count()
	return g.map_data["name"] == main.map_data["name"] and n > 100 and n < main.world_root.get_child_count() - 100


func _go_on() -> void:
	g.set_process(true)


func _run() -> void:
	await wait_for(func(): return main.booted)
	main._settings.set_value("maps", "last", "")
	mine = MapData.user_path_for("The guest's own", false)
	MapData.save_file(_map("The guest's own", 20), mine)
	var top := SubViewport.new()   # (a world of his own: in one space his body would bump into the host's walls and into his own double there)
	top.own_world_3d = true
	top.name = "G"
	root.add_child(top)
	set_multiplayer(SceneMultiplayer.new(), top.get_path())
	g = load("res://main.tscn").instantiate()
	g.name = main.name
	top.add_child(g)
	await wait_for(func(): return g.booted)
	g._in_slices = true
	g._settings.set_value("maps", "last", mine)
	g.load_map(MapData.load_file(mine), mine)

	main.load_map(_map("Host's first", WALLS), "")
	main.join_port = str(port)
	main.my_name = "Abe"
	main._on_host_pressed()
	net = main.net
	net.hide_time = 600.0
	main._times_given = true
	net.set_next_round(false, 30.0)
	await _lobby()
	await _another()
	await _round()
	await _building()
	await _unseen()
	await _away()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(mine))
	DirAccess.remove_absolute(g.HOST_MAP)
	g._show_menu("")
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# ---- joining, in the lobby ----
func _lobby() -> void:
	_join(false)
	await wait_for(func(): return g._map_later == g.FROM_HOST and g._map_screen != null)
	check(g._map_screen != null and g._still and g.player.frozen and g.mode == "online", "the host's map comes: the loading screen is up, and nobody walks about behind it")
	check(net._loaders() == 1, "...the host knows this one is still loading")
	watching = true
	var began := Engine.get_process_frames()
	check(await wait_for(func(): return net._loaders() == 0), "...till he says he has it")
	watching = false
	check(early == 0 and Engine.get_process_frames() - began > 5, "...which he does when all of it is there and the screen is gone, not before (%d frames went by)" % (Engine.get_process_frames() - began))
	check(_same(), "the same world as the host's (%s)" % _census(g))
	check(g.map_path == "" and g._map_later == "" and _clean(), "...nothing left over from the making")
	check(_names_it(g, "Host's first") and g.menus.shows("lobby"), "...and the lobby names it")
	check(MapData.fingerprint(MapData.load_file(g.HOST_MAP)) == MapData.fingerprint(main.map_data), "the copies of the game have a file to read it from")
	check(not MapData.list_maps().any(func(e): return e["path"] == g.HOST_MAP or e["name"] == "Host's first") and str(g._settings.get_value("maps", "last", "")) == mine,
			"...which isn't among the player's maps, nor the one that is remembered")
	var world: Node = g.world_root
	net.peers[net._client_ids()[0]].erase("has_map")
	net.send_map_to_all()
	await wait_for(func(): return net._loaders() == 0)
	check(g.world_root == world, "the same map again: nothing is built")


# The map's picture in his lobby says which one it is.
func _names_it(game, called: String) -> bool:
	game.menus.refresh()
	return game.menus.button(called) != null and game.menus.button(called).is_visible_in_tree()


# ---- another map while one is being made ----
func _another() -> void:
	_host_picks(_map("Second", WALLS))
	check(await _hold(true), "(half of the second map stands)")
	_host_picks(_map("Third", WALLS - 60))
	await pause(0.3)
	check(net._loaders() == 1 and g._host_map["name"] == "Third", "another comes: the host waits for that one now")
	watching = true
	early = 0
	_go_on()
	check(await wait_for(func(): return net._loaders() == 0) and early == 0, "...and hears of it once")
	watching = false
	check(g.map_data["name"] == "Third" and _same(), "the newer one is the one that stands (%s)" % _census(g))
	check(_clean() and _names_it(g, "Third"), "...nothing of the other is left")
	# two in the same breath
	_host_picks(_map("Fourth", WALLS))
	_host_picks(_map("Fifth", 100))
	await wait_for(func(): return net._loaders() == 0)
	check(g.map_data["name"] == "Fifth" and _same() and _clean(), "two at once: the last")
	# while a loading screen that isn't ours is still going (the one before is being drawn, or Creative's)
	var other := CanvasLayer.new()
	g._map_screen = other
	_host_picks(_map("Sixth", 60))
	await pause(0.5)
	check(g.map_pending() and net._loaders() == 1, "another loading screen still up: it waits")
	g._map_screen = null
	other.free()
	check(await wait_for(func(): return net._loaders() == 0) and g.map_data["name"] == "Sixth" and _same() and _clean(), "...and goes on when that has gone")


# ---- the round begins ----
func _round() -> void:
	_host_picks(_map("Seventh", WALLS))
	check(await _hold(true), "(half of the seventh map stands)")
	net.forced_roles = {"Abe": "angel", "Ben": "demon"}
	net.start_round()
	check(net.phase == "lobby" and net._start_by > 0.0, "Start: the host waits for him")
	net.start_round()
	await wait_for(func(): return g.state != g.State.LOBBY, 20.0)
	check(net.phase == "hiding" and g.in_online_round() and _same(), "Start again: the round begins, and the guest stands in all of the map (%s)" % _census(g))
	check(g.role == "demon" and g.props.size() == main.props.size() and is_instance_valid(g.round_root), "...with its props (%d)" % g.props.size())
	var stood: Vector3 = g.player.global_position
	_go_on()
	check(await wait_for(func(): return net._loaders() == 0, 20.0) and _clean(), "...the loading screen gone, and the host told")
	await pause(1.5)   # (which doors stand open, and so on, a second after)
	var off := Vector2(g.player.global_position.x - stood.x, g.player.global_position.z - stood.z).length()
	check(g.in_online_round() and off < 0.1 and absf(g.player.global_position.y) < 0.3, "...he stands where he was put, on the ground (%.2f m off, at %s)" % [off, g.player.global_position])
	check(net.cheat_log.is_empty(), "...and nothing he does is taken for cheating %s" % [net.cheat_log])
	# leaving and coming back in the middle of it
	net.test_round = true   # (a round that doesn't end because one of the two has gone)
	g._show_menu("")
	check(g.mode == "menu" and g._map_later in ["waiting", "on its way"] and g.round_root == null, "gone from a round: the menu, and his own map is on its way")
	await _gone()
	g._map_hurry = true   # (else it waits till the mouse is left alone)
	await wait_for(func(): return not g.map_pending())
	g._map_hurry = false
	await pause(0.3)
	check(g.map_path == mine and g.map_data["name"] == "The guest's own" and _clean(), "...the host's, which he only played on, is gone")
	net._gone.clear()
	_join(false)
	var half := await _hold(true)
	check(half and net.in_round_now() and g.state == g.State.LOBBY and g._map_screen != null and net.peers.values().filter(func(r): return r["in_round"]).size() == 1,
			"joined in the middle of a round: his map comes first, behind the loading screen, and the round goes on without him")
	_go_on()
	await wait_for(func(): return g.state != g.State.LOBBY)
	check(g.in_online_round() and _same() and g.props.size() == main.props.size(), "joined in the middle of a round: all of the map is there as it begins for him")
	check(await wait_for(func(): return net._loaders() == 0, 20.0) and _clean(), "...and the host is told")
	await pause(1.5)
	net.test_round = false
	net.host_stop_round()
	await wait_for(func(): return g.state == g.State.LOBBY)
	net.forced_roles = {}
	# word of a round he isn't in (the host is playing alone, and he has just come)
	_host_picks(_map("Eighth", WALLS))
	check(await _hold(true), "(half of the eighth map stands)")
	net.s_phase.rpc_id(net._client_ids()[0], "hunting", 100.0)
	await wait_for(func(): return g.state == g.State.HUNTING, 20.0)
	check(_same(), "the hunt starts for the others: all of the map at once")
	_go_on()
	net.s_back_to_lobby.rpc_id(net._client_ids()[0])
	check(await wait_for(func(): return net._loaders() == 0 and g.state == g.State.LOBBY, 20.0) and _clean(), "...and the host is told")


# ---- Build together ----
func _building() -> void:
	_host_picks(_map("Ninth", WALLS))
	check(await _hold(true), "(half of the ninth map stands)")
	net.start_building()
	await wait_for(func(): return g.mode == "editor", 20.0)
	_go_on()
	await pause(0.5)
	check(g.building_online and g.editor.active() and not g.map_pending() and _clean() and g.editor.map["pieces"].size() == main.editor.map["pieces"].size(), "Build together: the guest is in Creative, on the host's map")
	net.build_end()
	await wait_for(func(): return g.mode == "online" and net._loaders() == 0)
	check(not g.building_online and g.map_data["name"] == "Ninth" and _same() and _clean(), "...and back in the lobby with all of it (%s)" % _census(g))
	net.start_building()
	await wait_for(func(): return g.mode == "editor", 20.0)
	net.build_test_play()
	await wait_for(func(): return g.in_online_round())
	check(_same() and not g.building_online, "...a test round straight from there: all of the map is there as it begins")
	await pause(1.5)
	net.test_round = false
	net._back_to_lobby()
	await wait_for(func(): return g.state == g.State.LOBBY and net._loaders() == 0)


# ---- joined on a PC that never drew the map it has (plain_first.gd `joining`; told so here, where nothing is ever drawn) ----
func _unseen() -> void:
	const PlainFirst = preload("res://scripts/plain_first.gd")
	main.set_process(false)   # (one of the two waits for a map, and what it waits with is there once: no game has two in it)
	for how in ["another map", "his own map", "no host"]:
		g._show_menu("")
		await _gone()
		g._map_hurry = true
		await wait_for(func(): return not g.map_pending())
		g._map_hurry = false
		if how != "no host":
			main.load_map(_map("Eleventh", WALLS) if how == "another map" else MapData.load_file(mine), "")
		var world: Node = g.world_root
		_join(false)
		PlainFirst.begun = true
		PlainFirst._hold(g)
		var lit := 0
		var till := Time.get_ticks_msec() + 20000
		while (g._map_screen == null if how == "another map" else g.net._map_came == 0 if how == "his own map" else g.net.multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED) \
				and Time.get_ticks_msec() < till:
			lit += int(not (PlainFirst.begun and g.get_viewport().disable_3d))
			await process_frame
		check(lit == 0 and Time.get_ticks_msec() < till and g.get_viewport().disable_3d, "nothing is drawn in his lobby till he hears of the host's map (%s)" % how)
		if how == "no host":   # (he has had enough of waiting)
			g._show_menu("")
			await pause(0.2)
			check(not PlainFirst.begun and not g.get_viewport().disable_3d and g.mode == "menu", "...he leaves again: the menu draws")
			continue
		check(await wait_for(func(): return net._loaders() == 0 and not g.map_pending() and g._map_screen == null), "...it is there")
		await pause(0.2)
		check(not PlainFirst.begun and not g.get_viewport().disable_3d and _same() and (g.world_root == world) == (how == "his own map"), "...and he sees it")
	# (one that can't be read, and none comes after it)
	await _gone()
	_join(false)
	PlainFirst.begun = true
	PlainFirst._hold(g)
	g.net.s_map(g.net.pack_map("no map at all"))
	await process_frame
	await process_frame
	check(not PlainFirst.begun and not g.get_viewport().disable_3d and g.mode == "online", "the host's map can't be read: nobody waits for it any more")
	g._show_menu("")
	# (a room open for Creative sends no map to play on)
	await _gone()
	net.start_building()
	_join(false)
	PlainFirst.begun = true
	PlainFirst._hold(g)
	await process_frame
	check(g.get_viewport().disable_3d and await wait_for(func(): return g.mode == "editor", 20.0), "nothing is drawn till he is in a friend's Creative")
	await pause(0.2)
	check(not PlainFirst.begun and not g.get_viewport().disable_3d and g.building_online, "...and there he sees it")
	net.build_end()
	await wait_for(func(): return g.mode == "online" and net._loaders() == 0)
	# (a code typed wrong in a first minute: his own map isn't there yet, it waits for the menu's set, and the set for being drawn)
	g._map_may_in = false
	g._show_menu("")
	await _gone()
	_join(false)
	PlainFirst.begun = true
	PlainFirst._hold(g)
	await process_frame
	check(g.map_pending() and PlainFirst.begun and g.get_viewport().disable_3d, "he joins before his own map is there: nothing is drawn")
	g.net.s_map(g.net.pack_map("no map at all"))
	await process_frame
	await process_frame
	check(g.map_pending() and not PlainFirst.begun and not g.get_viewport().disable_3d and g.mode == "online", "...the host's can't be read: he sees what there is")
	PlainFirst.begun = true
	PlainFirst._hold(g)
	g._show_menu("")
	await pause(0.2)
	check(g.map_pending() and not PlainFirst.begun and not g.get_viewport().disable_3d, "...he leaves again: the menu draws, for that map waits for the menu")
	g._map_may_in = true
	main.set_process(true)
	await _gone()
	await _join()


# ---- gone while it is being made ----
func _away() -> void:
	for how in ["leaves", "leaves early", "is kicked", "loses the host"]:
		var early_on: bool = how == "leaves early"
		g.load_map(MapData.load_file(mine), mine)   # (his own, as the game starts with)
		_host_picks(_map("Tenth, he " + how, WALLS))
		check(await _hold(not early_on) and (g.map_path == mine) == early_on, "(%s of the map is there)" % ("nothing" if early_on else "half"))
		var world: Node = g.world_root
		match how:
			"leaves", "leaves early":
				g._show_menu("")
			"is kicked":
				net.kick_by_name("Ben", "The host kicked you.")
			"loses the host":
				net.leave()
		await wait_for(func(): return g.mode == "menu", 45.0)
		check(g.mode == "menu" and g.net == null and g.menus.shows("main") and not g.menus.has_page("lobby"), "he %s meanwhile: the menu (%s)" % [how, g.menus.said])
		_go_on()
		g._map_hurry = true   # (else it waits till the mouse is left alone)
		check(await wait_for(func(): return not g.map_pending()), "...his own map is made again")
		g._map_hurry = false
		await pause(0.3)
		check(g.map_path == mine and g.map_data["name"] == "The guest's own" and g._map_later == "" and g._host_map.is_empty(), "...and is the one behind the menu")
		check((g.world_root == world) == early_on, "...%s" % ("it had never gone" if early_on else "in place of the half"))
		check(_clean(), "...nothing of the host's is left")
		if how == "loses the host":
			return
		await wait_for(func(): return net.peers.size() == 1, 20.0)
		await _join()
		check(_same(), "...and he can come back")
