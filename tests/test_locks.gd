# One builder at a time on a shared map (map_data.gd's lock, editor.gd's use of it), and copies that go by
# their own names.
#   godot --headless -s res://tests/test_locks.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")

var main: Node
var failures := 0
var dir := ""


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
		await physics_frame


func _their_lock(path: String, who: String, age: float) -> void:
	var f := FileAccess.open(path + ".lock", FileAccess.WRITE)
	f.store_string(JSON.stringify({"who": who, "id": "somebody-else", "time": int(Time.get_unix_time_from_system() - age)}))
	f.close()


func _entry(path: String) -> Dictionary:
	for e in MapData.list_maps():
		if e["path"] == path:
			return e
	return {}


func _run() -> void:
	await frames(5)
	dir = OS.get_user_data_dir().path_join("locks_test")
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	MapData.shared_dir = dir
	main.name_edit.text = "Theo"
	var town := MapData.empty_map("Lock test town")
	var path := MapData.user_path_for(town["name"], true)
	check(MapData.save_file(town, path) and MapData.is_shared(path), "a map in the shared folder")
	check(MapData.lock_holder(path) == "" and _entry(path).get("open_by", "?") == "", "nobody has it open: it's free")

	# Somebody else has it open.
	_their_lock(path, "Sara", 5.0)
	check(MapData.lock_holder(path) == "Sara", "Sara opens it: it's hers")
	check(_entry(path).get("open_by", "") == "Sara", "...and the map lists say so")
	main.open_editor()
	await frames(5)
	var ed = main.editor
	check(not ed.open(path) and ed.path != path, "Creative won't open it")
	check("Sara" in ed.locked_note(path) and "Build together" in ed.locked_note(path), "...and says who to ask: " + ed.locked_note(path))
	check(not MapData.take_lock(path, "Theo") and MapData.lock_holder(path) == "Sara", "...nor take it from her")
	# Saving another map over it is refused too.
	ed.new_map()
	ed.map["name"] = "Lock test town"
	ed.shared_save = true
	ed._confirm = "save"
	check(not ed.save() and MapData.load_file(path)["pieces"].size() == town["pieces"].size(), "nor save another map over it")
	# Starting Build together on it from the lobby: main sends you to an empty map when alone
	main._editor_map = town.duplicate(true)
	main._editor_map["_path"] = path
	ed.leave()
	main.open_editor()
	await frames(3)
	check(ed.path == "" and ed._held == "", "going into Creative on it gives a new empty map instead")
	main._editor_map = {}

	# Her game crashed: the lock goes stale and lets go by itself.
	_their_lock(path, "Sara", MapData.LOCK_FRESH + 30.0)
	check(MapData.lock_holder(path) == "", "a lock nobody has renewed for %d s counts for nothing" % int(MapData.LOCK_FRESH))
	check(ed.open(path) and ed.path == path and ed._held == path, "Theo opens it")
	var mine := MapData.lock_id()
	MapData._lock_id = "another-game"
	check(MapData.lock_holder(path) == "Theo", "...and to everyone else it is Theo's now")
	MapData._lock_id = mine
	check(MapData.lock_holder(path) == "", "(not locked against himself)")
	# renewed while it's open
	_their_lock(path, "Theo", 100.0)
	var f := FileAccess.open(path + ".lock", FileAccess.WRITE)
	f.store_string(JSON.stringify({"who": "Theo", "id": mine, "time": int(Time.get_unix_time_from_system() - 100.0)}))
	f.close()
	ed._beat = 0.0
	ed._lock_beat(0.1)
	check(absf(float(MapData._read_lock(path).get("time", 0.0)) - Time.get_unix_time_from_system()) < 5.0, "the lock is renewed while the map stays open")
	check(ed.save() and ed.path == path, "he saves it in place")
	ed.new_map()
	check(not FileAccess.file_exists(path + ".lock"), "starting a new map lets go of it")
	check(ed.open(path) and FileAccess.file_exists(path + ".lock"), "open again: held again")
	ed.leave()
	check(not FileAccess.file_exists(path + ".lock"), "leaving Creative lets go of it")

	# The old safety net still works, and a copy goes by its own name.
	main.open_editor()
	await frames(3)
	check(ed.open(path), "opened once more")
	await create_timer(1.3).timeout
	var theirs := town.duplicate(true)
	theirs["author"] = "Sara"
	MapData.save_file(theirs, path)   # (saved by someone whose lock never reached us)
	ed.dirty = true
	check(ed.save() and ed.path != path and "copy" in str(ed.map["name"]) and MapData.load_file(path)["author"] == "Sara",
			"someone saved it meanwhile: ours is saved as its own map, \"%s\"" % ed.map["name"])
	var names := {}
	for e in MapData.list_maps():
		names[e["name"]] = int(names.get(e["name"], 0)) + 1
	check(names.values().max() == 1, "no two maps in the list go by the same name")
	# Two files that do hold the same name are told apart by their file.
	MapData.save_file(town, dir.path_join("a_second_file.json"))
	names.clear()
	for e in MapData.list_maps():
		names[e["name"]] = int(names.get(e["name"], 0)) + 1
	check(names.values().max() == 1 and names.keys().any(func(n): return "[a_second_file]" in n), "...even two files holding the same name")
	ed.leave()

	# The room code in the Esc menu.
	main._room_code = "ABCD"
	check(main._pause_code_row != null and main._pause_code_row.get_parent() != null, "the Esc menu has a room code row")

	for fl in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(fl))
	DirAccess.remove_absolute(dir)
	MapData.shared_dir = ""
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
