# A game that closes, for tests/test_quit.gd (which starts it with HH_CLOSING_LOG=1): properly, or stuck in one of the
# two places a closing game can be stuck in.
#   godot --headless -s res://tests/closing_child.gd -- plain|task|engine|queue|driver
#   ... -- making <where to write>   closed with the map behind the menu half made: writes how many nodes nobody freed
# For tests/test_creative_saves.gd: closed in Creative with a block just added to that map file (or to a new map of that
# name), or in Test play after that.
#   ... -- creative|testplay <map file or name>
extends SceneTree

const BgTasks = preload("res://scripts/bg_tasks.gd")
const MapData = preload("res://scripts/map_data.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")


static func _for_ever() -> void:
	while true:
		OS.delay_msec(50)


# The last node to leave, after all of main's own waits: more jobs for the engine's pool than it takes at a time (as the last picture's
# pipelines were on a PC of four threads).
class Late extends Node:
	var job := OS.delay_msec.bind(100)
	func _exit_tree() -> void:
		for i in 2 * BgTasks.pool_size():
			WorkerThreadPool.add_task(job)


# Freed with the scene tree, after every node: a node still there is one that nobody freed.
class Left extends RefCounted:
	var to := ""
	var made := 0
	func _notification(what: int) -> void:
		if what != NOTIFICATION_PREDELETE:
			return
		var tops := []
		for id in Node.get_orphan_node_ids():
			var n := instance_from_id(id) as Node
			if n != null and n.get_parent() == null:
				tops.append("%s %s" % [n.get_class(), n.name])
		var f := FileAccess.open(to, FileAccess.WRITE)
		f.store_string("%d made, %d left: %s" % [made, tops.size(), ", ".join(tops.slice(0, 8))])
		f.close()


# The map you last played, being made behind the menu (main._map_work; headless runs make it at once, so it is started here).
func _make_map(main: Node, to: String) -> void:
	var m := MapData.empty_map("Closed half made")
	for i in 40:
		m["pieces"].append({"type": "building", "kind": "cottage", "pos": [i % 8 * 9.0 - 30.0, 0, i / 8 * 9.0 - 20.0], "rot": [0, 0, 0], "look": i % 4})
	var p := MapData.user_path_for("Closed half made", false)
	MapData.save_file(m, p)
	main._settings.set_value("maps", "last", p)
	main._map_later = "waiting"
	main._map_work()
	var left := Left.new()
	left.to = to
	set_meta("left", left)
	while main._premade.is_empty() and main._map_done == 0.0 and main._map_later != "":
		await process_frame
	left.made = int(main._map_done / 0.85 * m["pieces"].size() + 0.5)
	main._ahead.append(Node3D.new())   # (and one of the round's props, made next, waiting to be drawn)
	DirAccess.remove_absolute(p)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var how := OS.get_cmdline_user_args()[0]
	if how in ["queue", "driver"]:
		var late := Late.new()
		if how == "driver":   # (longer than anybody waits for)
			late.job = _for_ever
		root.add_child(late)   # (before main: the root's first child leaves last)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main._settings_loaded:
		await process_frame
	for i in 10:
		await process_frame
	if how in ["creative", "testplay"]:
		var what := OS.get_cmdline_user_args()[1]
		main.open_editor()
		if what.ends_with(".json"):
			main.editor.open(what)
		else:
			main.editor.set_setting("name", what)
		main.editor.place("block", Vector3(5, 0, 5))
		if how == "testplay":
			main.editor.test_play()
		for i in 10:
			await process_frame
	if how == "making":
		await _make_map(main, OS.get_cmdline_user_args()[1])
	# (something was drawn here that no game here drew before)
	FirstDraw.looks_file = "user://test_quit_looks_%s.bin" % how
	var thing := MeshInstance3D.new()
	FirstDraw.now_drawn([thing])
	thing.free()
	if how == "task":
		BgTasks.add(_for_ever, "never done")   # (main._exit_tree waits for it)
		main.close_game()
	elif how == "engine":
		WorkerThreadPool.add_task(_for_ever, false, "never done, and nobody of ours knows")
	main.close_game()   # ("task": asked twice, so it goes without waiting for the frames)
