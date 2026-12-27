# Nobody falls out of the world while a map is made (Dec 26: "before starting the map, players were falling into the abyss before
# the map could load"): not behind the menu, not as the host picks another map, not as a guest gets it, not in the round that comes
# after. And whoever is still loading as a round begins sits it out till their map is there (net_game.gd `_who_plays`), or, with
# nobody else to play with, is at least not made to shout meanwhile (`_away_loading`).
# The host and the guest are the real game, both in this process, over ENet on this computer.
#   godot --headless -s res://tests/test_lobby_floor.gd [-- --port=7871]
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Terrain = preload("res://scripts/terrain.gd")

var failures := 0
var port := 7871
var main            # the host
var net
var g               # the guest
var cal             # another one
var deep := {}      # who -> [how far under the ground at the worst, how many steps lost, how long the view was falling]
var paths := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.trim_prefix("--port="))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	physics_frame.connect(_look)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func wait_for(so: Callable, seconds := 60.0) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not so.call():
		if Time.get_ticks_msec() > until:
			return false
		await process_frame
	return true


func pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	await wait_for(func(): return Time.get_ticks_msec() > until, seconds + 1.0)


# Every physics step: how far under the ground of the map they have is each of them, or past its edge?
func _look() -> void:
	for m in [main, g]:
		if m == null or not is_instance_valid(m) or m.player == null or not m.booted:
			continue
		if m.player.get("held") == true and m.map_pending():   # (behind the loading screen, no ground there: as long as nothing moves him)
			deep.get_or_add(m, [0.0, 0, 0.0])[2] = maxf(deep[m][2], m.player.velocity.length())
			continue
		var p: Vector3 = m.player.global_position
		var d: Array = deep.get_or_add(m, [0.0, 0, 0.0])
		d[0] = maxf(d[0], m.terrain_height(Vector2(p.x, p.z)) - p.y)
		d[1] += int(m.lost_at(p))
		d[2] = maxf(d[2], -m.player.velocity.y)


# What was the worst since the last time this was asked? `most`: m under the ground that still count as standing on it.
func _held(m, what: String, most := 0.3) -> void:
	var d: Array = deep.get(m, [0.0, 0, 0.0])
	var p: Vector3 = m.player.global_position
	check(d[0] < most and d[1] == 0 and not m.lost_at(p), "%s (at worst %.1f m under the ground, %d steps lost, falling at %.1f m/s; now at %.1f, %.1f, %.1f)" % [
			what, d[0], d[1], d[2], p.x, p.y, p.z])
	deep.erase(m)


func _map(title: String, half: float, hills := "", tower := false) -> String:
	var m := MapData.empty_map(title)
	m["size"] = half
	m["pieces"][0]["pos"] = [0, 0.1, -half + 8.0]
	m["pieces"][1]["pos"] = [0, 0.1, half - 8.0]
	if hills != "":
		m["terrain"] = Terrain.generate(hills, half, 5)
		m["backdrop"] = "hills"
	if tower:
		m["pieces"].append({"type": "block", "pos": [half - 6.0, 4, half - 6.0], "rot": [0, 0, 0], "size": [6, 8, 6], "color": "#808080"})
	for i in 60:
		m["pieces"].append({"type": "block", "pos": [i % 10 * 0.8 - 4.0, 0.5, i / 10 * 0.8 - 2.0], "rot": [0, 0, 0], "size": [0.3, 1, 0.3], "color": "#808080"})
	var path := MapData.user_path_for(title, false)
	MapData.save_file(MapData.clean(m), path)
	paths[title] = path
	return path


# Where a round leaves you: anywhere on the map.
func _walked_to(m, x: float, z: float, y := 0.0) -> void:
	m.player.velocity = Vector3.ZERO
	m.player.global_position = Vector3(x, m.terrain_height(Vector2(x, z)) + y + 0.05, z)


func _picks(title: String) -> void:
	main.change_map(paths[title])
	await wait_for(func(): return not main.map_pending() and main._map_screen == null and main.map_data["name"] == title)
	if net != null:
		await wait_for(func(): return net._loaders() == 0)
	await pause(1.0)


func _run() -> void:
	await wait_for(func(): return main.booted)
	main._settings.set_value("maps", "last", "")
	_map("Big", 38.0)
	_map("Small", 24.0)
	_map("Hills", 38.0, "highlands")
	_map("Tower", 38.0, "", true)
	main._in_slices = true   # (as with somebody playing: the host's maps are made behind the loading screen)
	await _menu()
	await _lobby()
	await _loading()
	for p in paths.values():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	for m in [cal, g]:
		if is_instance_valid(m):
			m._show_menu("")
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# ---- the map made behind the menu, then Host: on his own ----
func _menu() -> void:
	deep.clear()
	main._drop_map_later()
	main._settings.set_value("maps", "last", paths["Hills"])
	main._map_later = "waiting"
	main._map_work()
	main._map_hurry = true
	await wait_for(func(): return not main.map_pending())
	main._map_hurry = false
	check(main.map_data["name"] == "Hills", "(a map with hills was made behind the menu)")
	main.port_edit.text = str(port)
	main.name_edit.text = "Abe"
	main._on_host_pressed()
	net = main.net
	net.hide_time = 600.0
	main._times_given = true
	net.set_next_round(false, 30.0)
	await pause(1.0)
	_held(main, "hills made behind the menu, then Host: he stands in the lobby")
	for title in ["Small", "Big", "Hills", "Tower"]:
		await _picks(title)
		_held(main, "alone in the lobby, picks \"%s\": he stands" % title)
		_walked_to(main, main.MAP_HALF - 3.0, main.MAP_HALF - 3.0)


func _comes(who: String):
	var top := SubViewport.new()   # (a world of his own)
	top.own_world_3d = true
	top.name = "In" + who
	root.add_child(top)
	set_multiplayer(SceneMultiplayer.new(), top.get_path())
	var m = load("res://main.tscn").instantiate()
	m.name = main.name
	top.add_child(m)
	await wait_for(func(): return m.booted)
	m.address_edit.text = "127.0.0.1"
	m.port_edit.text = str(port)
	m.name_edit.text = who
	deep.clear()
	var had: int = net.peers.size()
	m._on_join_pressed()
	await wait_for(func(): return net.peers.size() == had + 1 and net._loaders() == 0)
	return m


# ---- with a guest ----
func _lobby() -> void:
	g = await _comes("Ben")
	await pause(1.0)
	_held(g, "joins: he stands in the lobby")
	for title in ["Big", "Small", "Hills", "Small", "Tower", "Hills", "Big"]:
		for m in [main, g]:
			_walked_to(m, m.MAP_HALF - 6.0, m.MAP_HALF - 6.0, 8.0 if m.map_data["name"] == "Tower" else 0.0)
		await pause(0.3)
		var was: String = main.map_data["name"]
		deep.clear()
		await _picks(title)
		_held(main, "\"%s\" to \"%s\": the host stands" % [was, title])
		_held(g, "...and the guest")


# ---- the round begins while he is still loading ----
func _id(who: String) -> int:
	for id in net.peers:
		if net.peers[id]["name"] == who:
			return id
	return 0


# Ben's game stands still, as one does that makes a big map: it hears nothing and says nothing.
var _frozen := false

func _freeze(on: bool) -> void:
	if on != _frozen:
		_frozen = on
		multiplayer_poll = not on
		g.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
		if on:
			process_frame.connect(_poll_others)
		else:
			process_frame.disconnect(_poll_others)


func _poll_others() -> void:
	for m in [main, cal]:
		if is_instance_valid(m) and m.is_inside_tree() and m.multiplayer.multiplayer_peer != null:
			m.multiplayer.poll()


func _loading() -> void:
	net.set_next_round(false, 30.0)
	cal = await _comes("Cal")
	_freeze(true)
	main.change_map(paths["Small"])
	await wait_for(func(): return not main.map_pending() and main._map_screen == null and net._loaders() == 1)
	net.start_round()
	check(net.phase == "lobby" and net._start_by > 0.0, "Start with one of three still loading: it waits")
	net._start_by = net.now() - 0.1   # (a minute later)
	check(await wait_for(func(): return cal.in_online_round(), 10.0), "...but not for ever: the round begins")
	var ben: Dictionary = net.peers[_id("Ben")]
	await pause(0.5)
	check(not ben["in_round"] and net._demons_left() + net._angels_left() == 2, "...without him, one against one")
	check(cal.net.remotes.size() == 1 and net.remotes.size() == 1, "...and nobody sees a body of his standing about (%d, %d)" % [cal.net.remotes.size(), net.remotes.size()])
	net._set_phase("hunting", 300.0)
	await pause(1.0)
	deep.clear()
	_freeze(false)
	check(await wait_for(func(): return g.in_online_round(), 20.0) and g.role == "angel" and g.map_data["name"] == "Small" and ben["in_round"], "his map is there: he comes in, as an angel")
	await pause(1.0)
	check(g.state == g.State.HUNTING and absf(g.time_left - net.phase_time) < 2.0 and not g.player.frozen, "...into the hunt, with the right time on the clock (%.0f, the host's %.0f)" % [g.time_left, net.phase_time])
	check(g.net.remotes.size() == 2 and cal.net.remotes.size() == 2, "...and everybody has everybody")
	_held(g, "...he stands on the ground")
	check(net.cheat_log.is_empty(), "...and nothing is taken for cheating %s" % [net.cheat_log])
	net.host_stop_round()
	await wait_for(func(): return g.state == g.State.LOBBY and cal.state == cal.State.LOBBY)
	# only the two of them
	cal._show_menu("")
	await wait_for(func(): return net.peers.size() == 2)
	_freeze(true)
	main.change_map(paths["Tower"])
	await wait_for(func(): return not main.map_pending() and main._map_screen == null and net._loaders() == 1)
	net.start_round()
	net._start_by = net.now() - 0.1
	await pause(1.0)
	check(net.phase == "lobby" and net._start_by > 0.0, "with nobody else to play with it goes on waiting")
	net.forced_roles = {"Abe": "angel", "Ben": "demon"}
	net.start_round()
	await pause(0.5)
	ben = net.peers[_id("Ben")]
	check(net.phase == "hiding" and ben["in_round"] and ben["role"] == "demon", "...till the host says start now")
	net._set_phase("hunting", 300.0)
	check(not await _made_to_shout(ben), "still loading, he isn't made to shout, however long he stands there")
	_freeze(false)
	await wait_for(func(): return g.in_online_round() and g.state == g.State.HUNTING and net._loaders() == 0, 20.0)
	await pause(1.0)
	check(g.map_data["name"] == "Tower" and g.role == "demon" and net.cheat_log.is_empty(), "he is there, a demon, and nothing is taken for cheating %s" % [net.cheat_log])
	check(await _made_to_shout(ben), "...and from now on he is as anybody else who sits too still")
	net.host_stop_round()
	net.forced_roles = {}
	await pause(0.3)


# As if he had stood there for two minutes.
func _made_to_shout(rec: Dictionary) -> bool:
	rec.erase("forced_taunt")
	await pause(0.3)
	rec["last_taunt"] = net.now() - 120.0
	if rec.has("still_since"):
		rec["still_since"] = net.now() - 120.0
	await pause(0.3)
	return rec.has("forced_taunt")
