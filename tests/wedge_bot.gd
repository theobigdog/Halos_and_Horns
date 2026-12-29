# The two games of tests/test_wedged_net.sh: a host, and a joined angel the host puts between two blocks a hair too close
# together (and in the open beside them), and beside a wall, where a fridge and the host disguised as one are shoved at them. What the joined
# one does is told through a file of marks they share.
#   godot --headless -s res://tests/wedge_bot.gd -- --part=host|joined --dir=<folder> --port=7777
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const SLOT := Vector3(0, 0.02, -8)
const OPEN := Vector3(6, 0.05, 6)
const WALL := 8.15                           # the face of the wall (z) they stand at, and where along it: at the fridge's turn, at the host's
const AT_WALL := {"fridge": 8.0, "disguise": 12.0}
const FRIDGE := "restaurant/fridge_A"

var args := {}
var main: Node
var told := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	(_host if args["part"] == "host" else _joined).call_deferred()


func wait(s: float) -> void:
	await create_timer(s).timeout


func until(c: Callable, most := 90.0) -> bool:
	var t := Time.get_ticks_msec()
	while not c.call():
		if Time.get_ticks_msec() - t > most * 1000.0:
			return false
		await process_frame
	return true


func say(what: String) -> void:
	var f := FileAccess.open(args["dir"] + "/marks.txt", FileAccess.READ_WRITE)
	f.seek_end()
	f.store_line(what)
	f.close()


func said(what: String) -> bool:
	return what in FileAccess.get_file_as_string(args["dir"] + "/marks.txt").split("\n", false)


func _host() -> void:
	FileAccess.open(args["dir"] + "/marks.txt", FileAccess.WRITE).close()
	await wait(0.5)
	main._make_net()
	main.net.host(int(args["port"]), "Abe")
	main.mode = "online"
	main.player.net_mode = "server"
	main.net.send_loadout(main.loadout)
	main._hide_menus()
	main.online_lobby(main.lobby_names, "lobby")
	main.net.auto_next = false
	var pieces := [{"type": "angel_spawn", "pos": [0, 0.1, 18]}, {"type": "demon_spawn", "pos": [5, 0.1, 18]}]
	for s in [-1, 1]:
		pieces.append({"type": "block", "pos": [0.74 * s, 2, -8], "size": [0.8, 4, 1.2], "color": "#888888"})
	pieces.append({"type": "block", "pos": [10, 2, WALL - 0.15], "size": [10, 4, 0.3], "color": "#888888"})
	pieces.append({"type": "prop", "prop": FRIDGE, "pos": [AT_WALL["fridge"], 0, WALL + 2.0]})
	main.load_map(MapData.clean({"name": "Wedge", "size": 28, "random_props": 0, "pieces": pieces}), "")
	print("[wedge] host ready")
	if not await until(func(): return main.net.peers.size() > 1):
		quit(1)
		return
	await wait(3.0)
	main.net.forced_roles = {"Abe": "demon", "Joe": "angel"}
	main.net.hide_time = 1.0
	main.net.hunt_time = 900.0
	main.net._start_by = 1.0
	main.net.start_round()
	await until(func(): return main.state == main.State.HUNTING)
	var id: int = main.net.peers.keys().filter(func(i): return i != 1)[0]
	for step: Array in [["still", SLOT], ["push", SLOT], ["fibs", OPEN]]:
		await until(func(): return said("ready for " + step[0]))
		main.net.teleport_player(id, step[1])
		await wait(0.5)
		say("go " + step[0])
	for what: String in AT_WALL:
		var it: Node3D = main.props[0] if what == "fridge" else main.player
		if what == "disguise":
			main.player.force_possess(FRIDGE)
			main.player.visual_root.rotation.y = 0.0
			main.net.teleport_player(1, Vector3(AT_WALL[what], 0.02, WALL + 2.0))
		await until(func(): return said("ready for " + what))
		main.net.teleport_player(id, Vector3(AT_WALL[what], 0.05, WALL + 0.45))
		await wait(0.5)
		say("go " + what)
		await until(func(): return said("at the wall for " + what))
		main.bump(it, Vector3(0.0, 0.0, -8.3), null)
		await until(func(): return said("over for " + what))
		print("[wedge] %s: the host has Joe at z %.2f and it at z %.2f" % [what, main.net.peers[id]["pos"].z, it.global_position.z])
		say("seen " + what)
	await until(func(): return said("done"))
	await wait(0.5)
	quit()


func _joined() -> void:
	main.my_name = "Joe"
	main.join_port = args["port"]
	main.join_address = "127.0.0.1"
	main._on_join_pressed()
	if not await until(func(): return main.state == main.State.HUNTING):
		quit(1)
		return
	await wait(1.5)
	var p = main.player
	for what in ["still", "push", "fibs"]:
		p.test_input = {"dir": Vector2.ZERO}
		say("ready for " + what)
		await until(func(): return said("go " + what))
		var from: Vector3 = p.global_position
		var t := Time.get_ticks_msec()
		var moved := -1.0
		var told_at := 0
		while Time.get_ticks_msec() - t < (16000 if what == "push" else 12000):
			if what == "push":
				p.rotation.y = floorf((Time.get_ticks_msec() - t) / 500.0) * 2.4
				p.test_input = {"dir": Vector2(0, -1), "run": true}
			elif what == "fibs" and Time.get_ticks_msec() - told_at > 900:
				told_at = Time.get_ticks_msec()
				main.net.on_local_struggle()   # (a made-up game that says it is stuck out in the open)
			await physics_frame
			if p.global_position.distance_to(from) > 0.5:
				moved = (Time.get_ticks_msec() - t) / 1000.0
				break
		print("[wedge] %s: %s (from %s to %s)" % [what, "never moved" if moved < 0.0 else "moved after %.1f s" % moved, from.snapped(Vector3.ONE * 0.01), p.global_position.snapped(Vector3.ONE * 0.01)])
	for what: String in AT_WALL:
		p.test_input = {"dir": Vector2.ZERO}
		say("ready for " + what)
		await until(func(): return said("go " + what))
		await _shoved_at(p, what)
	say("done")
	quit()


# At the wall, walking against it: how far into it and how far up the thing that is shoved at us gets us, and whether it went through us.
func _shoved_at(p: Node, what: String) -> void:
	var touching: float = WALL + p.shape_node.shape.radius
	p.rotation.y = 0.0
	p.test_input = {"dir": Vector2(0, -1)}
	await wait(0.7)
	say("at the wall for " + what)
	var deep := 0.0
	var up := 0.0
	var went := 0
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 4000:
		await physics_frame
		deep = maxf(deep, touching - p.global_position.z)
		up = maxf(up, p.global_position.y)
		went += int(not p._pinned_by.is_empty())
	print("[wedge] %s: into-the-wall %.3f up %.2f, it went through us for %d steps, at z %.2f" % [what, deep, up, went, p.global_position.z])
	say("over for " + what)
	await until(func(): return said("seen " + what))
