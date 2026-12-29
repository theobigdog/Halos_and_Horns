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
	main.my_name = "Theo"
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
	check("Sara" in ed.locked_note(path) and "Creative Session" in ed.locked_note(path) and "Task Manager" in ed.locked_note(path), "...and says who to ask: " + ed.locked_note(path))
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
	# Another copy of the game on this same PC (one left running hidden after its window closed)
	var since := int(mine.split("-")[1])
	var same_pc := func(pid: int, t: int, pc: String) -> void:
		var lf := FileAccess.open(path + ".lock", FileAccess.WRITE)
		lf.store_string(JSON.stringify({"who": "Sara", "id": "%d-%d-1" % [pid, t], "pc": pc, "time": int(Time.get_unix_time_from_system())}))
		lf.close()
	same_pc.call(OS.get_process_id(), since - 100, MapData.pc_tag())
	check(MapData.lock_holder(path) == "", "an older copy still running on this PC: the newer one takes the map over")
	same_pc.call(3999999, since + 100, MapData.pc_tag())
	check(MapData.lock_holder(path) == "", "a copy on this PC that has ended: its lock counts for nothing")
	same_pc.call(OS.get_process_id(), since + 100, MapData.pc_tag())
	check(MapData.lock_holder(path) == "Sara", "a newer copy on this PC keeps it (the old one doesn't fight back)")
	same_pc.call(OS.get_process_id(), since - 100, "another-pc")
	check(MapData.lock_holder(path) == "Sara", "another PC's lock still holds")
	# renewed while it's open
	_their_lock(path, "Theo", 100.0)
	var f := FileAccess.open(path + ".lock", FileAccess.WRITE)
	f.store_string(JSON.stringify({"who": "Theo", "id": mine, "time": int(Time.get_unix_time_from_system() - 100.0)}))
	f.close()
	ed._beat = 0.0
	ed._lock_beat(0.1)
	check(absf(float(MapData._read_lock(path).get("time", 0.0)) - Time.get_unix_time_from_system()) < 5.0, "the lock is renewed while the map stays open")
	check(ed.save() and ed.path == path, "he saves it in place")
	var stamped := MapData.load_file(path)
	check(stamped["saved_by"] == "Theo" and absf(stamped["saved_at"] - Time.get_unix_time_from_system()) < 5.0,
			"...stamped with who saved it and when (%s)" % MapData.saved_note(stamped))
	ed.new_map()
	check(MapData.lock_holder(path) == "" and MapData._read_lock(path).get("free", false), "starting a new map lets go of it (a handover note stays)")
	check(ed.open(path) and MapData.lock_holder(path) == "" and not MapData._read_lock(path).get("free", false), "open again: held again")
	ed.dirty = true
	ed.save()
	ed.leave()
	check(MapData._read_lock(path).get("free", false) and MapData._read_lock(path).get("file", "") == MapData.disk_sig(path),
			"leaving Creative lets go of it, with a note of the file as he left it")
	MapData._lock_id = "another-game"
	check(MapData.lock_holder(path) == "" and MapData.not_here_yet(path) == "", "...to the next person it's free, and what's here is what he left")
	MapData._lock_id = mine

	# Ted, Dec 4: Google Drive changes a file's time as it syncs. Same bytes, new time: not "someone else saved it".
	main.open_editor()
	await frames(3)
	check(ed.open(path), "opened")
	await create_timer(1.3).timeout
	var same := FileAccess.get_file_as_string(path)
	var sf := FileAccess.open(path, FileAccess.WRITE)
	sf.store_string(same)
	sf.close()
	ed.dirty = true
	check(ed.save() and ed.path == path and ed.map["name"] == "Lock test town", "the folder touched the file but nobody changed it: saved in place, no copy")
	ed.leave()

	# The handover note arrived, the map file didn't (yet): the next person is told, not handed the old one.
	var older := MapData.load_file(path)
	ed.leave()
	main.open_editor()
	await frames(3)
	check(ed.open(path), "Theo opens it")
	ed.map["pieces"].append({"type": "angel_spawn", "pos": [3, 0.1, 3]})
	ed.map["pieces"].pop_front()
	ed.dirty = true
	check(ed.save(), "...builds and saves")
	ed.leave()
	var theos := FileAccess.get_file_as_string(path)
	MapData.save_file(older, path)   # (Sara's PC: the note is here, his save isn't)
	MapData._lock_id = "saras-game"
	main._editor_map = {}
	main.open_editor()
	await frames(3)
	check("Theo" in MapData.not_here_yet(path), "Sara's game knows Theo left a newer save (%s)" % MapData.not_here_yet(path))
	check(not ed.open(path) and ed.path != path, "...so the first open waits and says so")
	check(ed.open(path) and ed.path == path and ed._behind, "opening again works on the older one here")
	ed.dirty = true
	check(ed.save() and ed.path != path and "copy" in str(ed.map["name"]), "...and her save is a copy, never on top of his (\"%s\")" % ed.map["name"])
	ed.leave()
	var tf := FileAccess.open(path, FileAccess.WRITE)
	tf.store_string(theos)   # (now his save arrives)
	tf.close()
	check(MapData.not_here_yet(path) == "", "once his save arrives, nothing to wait for")
	check(not FileAccess.file_exists(path + ".lock"), "(her copy was saved elsewhere: she leaves no note on his map)")
	MapData._lock_id = mine
	for fl in DirAccess.get_files_at(dir):
		if "copy" in fl:
			DirAccess.remove_absolute(dir.path_join(fl))

	# Back into Creative after someone else saved the map: an unchanged map comes back as their latest...
	main._editor_map = {}
	main.open_editor()
	await frames(3)
	check(ed.open(path), "Theo opens it")
	var his_count: int = ed.map["pieces"].size()
	main.leave_editor()
	var saras := MapData.load_file(path)
	saras["pieces"].append({"type": "demon_spawn", "pos": [5, 0.1, 5]})
	saras["saved_by"] = "Sara"
	saras["saved_at"] = int(Time.get_unix_time_from_system())
	MapData.save_file(saras, path)
	main.open_editor()
	await frames(3)
	check(ed.path == path and ed.map["pieces"].size() == his_count + 1 and ed.map["saved_by"] == "Sara",
			"coming back to Creative opens Sara's newer save, not the copy in memory")
	# ...and one with unsaved changes is kept, and saves as a copy.
	ed.map["pieces"].append({"type": "angel_spawn", "pos": [7, 0.1, 7]})
	ed.dirty = true
	main.leave_editor()
	saras["pieces"].append({"type": "demon_spawn", "pos": [9, 0.1, 9]})
	MapData.save_file(saras, path)
	main.open_editor()
	await frames(3)
	check(ed.dirty and ed.map["pieces"].size() == his_count + 2, "unsaved changes are kept when someone saved meanwhile")
	check(ed.save() and ed.path != path and MapData.load_file(path)["pieces"].size() == his_count + 2, "...and saving them makes a copy; hers is untouched")
	ed.leave()
	for fl in DirAccess.get_files_at(dir):
		if "copy" in fl:
			DirAccess.remove_absolute(dir.path_join(fl))
	main._editor_map = {}

	# The lobby's map is read again when its file changed (before a round, building together, the lobby showing).
	main.load_map(MapData.load_file(path), path)
	var n0: int = main.map_data["pieces"].size()
	saras["pieces"].append({"type": "demon_spawn", "pos": [11, 0.1, 11]})
	MapData.save_file(saras, path)
	main.mode = "practice"
	main._fresh_map()
	check(main.map_data["pieces"].size() == n0 + 1, "the lobby picks up the latest save of its map")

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

	# Building together when the connection drops (Ted, Dec 16: the relay dropped and his unsaved work went
	# with it). The host's map is kept for Creative and a copy goes in the local maps folder.
	var drop := MapData.empty_map("Drop test")
	var drop_path := MapData.user_path_for(drop["name"], true)
	MapData.save_file(drop, drop_path)
	main.map_data = MapData.load_file(drop_path)
	main.map_path = drop_path
	main.begin_building_host()
	await frames(3)
	check(ed.online and ed.hosting and ed._autosave_gap() == ed.AUTOSAVE_HOSTING, "hosting Build together autosaves every 2 minutes")
	var dn0: int = ed.map["pieces"].size()
	ed.map["pieces"].append({"type": "prop", "prop": "crate", "pos": [3, 0, 3], "id": "m-droptest"})
	ed.dirty = true
	main.online_disconnected("Lost the connection to the relay server.")
	await frames(2)
	check(not ed.active() and main.mode == "menu" and "rescued" in main.menus.said, "the relay drops: back at the menu, which says the map was rescued")
	check(MapData.load_file(drop_path)["pieces"].size() == dn0, "...the shared map itself is left alone")
	var rescued := ""
	for rf in DirAccess.get_files_at(MapData.USER_DIR):
		if rf.begins_with("drop_test__rescued_"):
			rescued = MapData.USER_DIR.path_join(rf)
	check(rescued != "" and MapData.load_file(rescued)["pieces"].size() == dn0 + 1, "...a copy with the unsaved change is in the local maps folder")
	main.open_editor()
	await frames(3)
	check(ed.active() and ed.path == drop_path and ed.dirty and ed.map["pieces"].size() == dn0 + 1,
			"opening Creative carries on with the map, unsaved change and all")
	check(ed._autosave_gap() == ed.AUTOSAVE_EVERY, "...and alone it autosaves every 10 minutes again")
	ed.dirty = false
	ed.leave()
	main._editor_map = {}
	if rescued != "":
		DirAccess.remove_absolute(rescued)
	# A dropped connection with nothing being built says nothing about maps.
	check(main._rescue_building() == "", "no rescue outside Build together")

	# The room code in the Esc menu.
	main._room_code = "ABCD"
	main.mode = "online"
	main.menus.open("esc")
	for i in 2:   # (it comes up in _process, and `frames` counts the physics')
		await process_frame
	var code: Button = main.menus.find_child("Code", true, false)   # (the layer it is on is still off after Creative: `leave` was called alone)
	check(main.menus.shows("esc") and "ABCD" in code.text and code.visible, "the Esc menu has the room code")
	main.menus.close()
	main.mode = "menu"
	main._room_code = ""

	for fl in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(fl))
	DirAccess.remove_absolute(dir)
	MapData.shared_dir = ""
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
