# Creative's files and its undo: which file a map belongs to after Open, a rename, Test play and closing the game, maps too
# big to open again, and that taking pieces out (or putting them back) leaves what drawing the whole map again would.
#   godot --headless -s res://tests/test_creative_saves.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Terrain = preload("res://scripts/terrain.gd")
const Updater = preload("res://scripts/updater.gd")

var main: Node
var ed
var failures := 0
var _made := []          # the files we made
var _there := []         # the maps that were there before us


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


func maps() -> Array:
	return Array(DirAccess.get_files_at(MapData.USER_DIR)) if DirAccess.dir_exists_absolute(MapData.USER_DIR) else []


# The map files that have come since `before`.
func new_since(before: Array) -> Array:
	return maps().filter(func(f): return not f in before and f.ends_with(".json"))


func wipe() -> void:
	for f in maps():
		if not f in _there:
			DirAccess.remove_absolute(MapData.USER_DIR.path_join(f))


# A map file with this many blocks in it.
func make(called: String, blocks := 1, more := {}, shared := false) -> String:
	var m := MapData.empty_map(called)
	for i in blocks:
		m["pieces"].append({"type": "block", "id": "b%d" % i, "pos": [i * 2.0 - 8.0, 0.5, 8.0], "size": [1, 1, 1]})
	m.merge(more, true)
	var p := MapData.user_path_for(called, shared)
	MapData.save_file(MapData.clean(m), p)
	return p


# A shared maps folder with nothing in it, and away again.
func share() -> void:
	MapData.shared_dir = OS.get_user_data_dir().path_join("creative_saves_shared")
	DirAccess.make_dir_recursive_absolute(MapData.shared_dir)


func unshare() -> void:
	for f in DirAccess.get_files_at(MapData.shared_dir):
		DirAccess.remove_absolute(MapData.shared_dir.path_join(f))
	MapData.shared_dir = ""


func shared_maps() -> Array:
	return Array(DirAccess.get_files_at(MapData.shared_dir)).filter(func(f): return f.ends_with(".json"))


# Somebody else has this shared map open.
func lock(p: String) -> void:
	var f := FileAccess.open(p + ".lock", FileAccess.WRITE)
	f.store_string(JSON.stringify({"who": "Nora", "id": "somebody-else", "time": int(Time.get_unix_time_from_system())}))
	f.close()


func blocks_in(path: String) -> int:
	return MapData.load_file(path).get("pieces", []).filter(func(p): return p["type"] == "block").size()


func _run() -> void:
	await frames(5)
	_there = maps()
	main.my_name = "Alex"
	main.open_editor()
	await frames(3)
	ed = main.editor
	_undo_past_open()
	_renamed()
	_somebody_elses()
	_names()
	await _back_from_testing()
	await _leaving_a_test()
	await _weather_of_a_test()
	await _done_building()
	_kept_on_closing()
	await _closing()
	_too_much()
	_undone()
	_ground()
	_lights()
	_settled_snow()
	await _mirrors()
	_one_key()
	_by_ids()
	_pulling()
	_list()
	_leftovers()
	await _only_what_changed()
	wipe()
	print("%d failures" % failures)
	quit(1 if failures > 0 else 0)


# ---- the file a map belongs to ----

func _undo_past_open() -> void:
	var a := make("Saves one", 1)
	var b := make("Saves two", 2)
	ed.open(a)
	ed.place("block", Vector3(0, 0, 0))
	ed.save()
	ed.place("block", Vector3(3, 0, 0))
	ed.open(b)
	check(ed.path == b and not ed.dirty, "a second map is opened")
	ed.undo()
	check(ed.map["name"] == "Saves one" and ed.path == a and ed.dirty, "Undo after Open: the first map again, and its file with it (%s)" % ed.path.get_file())
	check(ed.autosave() and ed.path == a and blocks_in(a) == 3 and blocks_in(b) == 2, "...so an autosave goes in there, and the second map keeps its own")
	ed.redo()
	check(ed.map["name"] == "Saves two" and ed.path == b, "Redo: the second map and its file")
	ed.dirty = true
	check(ed.autosave() and ed.path == b and ed.map["name"] == "Saves two" and blocks_in(b) == 2, "...saved there")
	# somebody else's save since is still seen
	ed.undo()
	make("Saves two", 4)
	ed.redo()
	check(ed._changed_on_disk(b), "a file that changed while its map was away is noticed as it comes back")
	ed.open(b)
	ed.new_map()
	check(ed.path == "", "a new map has no file")
	ed.place("block", Vector3(0, 0, 0))
	ed.undo()
	ed.undo()
	check(ed.path == b and ed.map["name"] == "Saves two", "Undo after New map: the map before, and its file")
	ed.redo()
	check(ed.path == "" and ed.map["name"] != "Saves two", "...and Redo: the new one, without a file")
	# saved under its first name after an undo step: undoing that step isn't undoing the save
	ed.set_setting("name", "Saves three")
	ed.place("block", Vector3(1, 0, 0))
	ed.save()
	var c: String = ed.path
	ed.undo()
	check(c != "" and ed.path == c, "a map saved for the first time keeps its file through an undo")
	# a shared map: the lock comes and goes with it
	var was: String = MapData.shared_dir
	MapData.shared_dir = OS.get_user_data_dir().path_join("creative_saves_shared")
	DirAccess.make_dir_recursive_absolute(MapData.shared_dir)
	var s := MapData.user_path_for("Saves shared", true)
	MapData.save_file(MapData.empty_map("Saves shared"), s)
	ed.open(s)
	ed.open(b)
	check(ed._held == "" and not ed.shared_save, "(away from a shared map: its lock is let go)")
	ed.undo()
	check(ed.path == s and ed._held == s and ed.shared_save, "back on a shared map: it is ours again, and saved in the shared folder")
	ed.open(b)
	for f in DirAccess.get_files_at(MapData.shared_dir):
		DirAccess.remove_absolute(MapData.shared_dir.path_join(f))
	MapData.shared_dir = was
	wipe()


func _renamed() -> void:
	var a := make("Rename one", 1)
	ed.open(a)
	ed.set_setting("name", "Rename two")
	ed.place("block", Vector3(0, 0, 0))
	check(ed.autosave() and ed.path == MapData.user_path_for("Rename two") and blocks_in(ed.path) == 2, "renamed, then autosaved: in a file of its new name (%s)" % ed.path.get_file())
	check(MapData.load_file(a).get("name") == "Rename one" and blocks_in(a) == 1, "...and the first map is as it was")
	ed.place("block", Vector3(3, 0, 0))
	var before := maps()
	check(ed.autosave() and new_since(before).is_empty() and blocks_in(ed.path) == 3, "...the next one goes in the same file")
	# to the name of yet another map
	make("Rename three", 4)
	ed.open(a)
	ed.set_setting("name", "Rename three")
	check(ed.autosave() and ed.map["name"] == "Rename three (autosave)" and blocks_in(MapData.user_path_for("Rename three")) == 4 and blocks_in(a) == 1,
			"renamed to a name that is taken: neither map is written over (%s)" % ed.map["name"])
	# a map whose file never had its name (a friend's, put there by hand) isn't renamed
	var other := MapData.USER_DIR.path_join("from-a-friend.json")
	MapData.save_file(MapData.load_file(a), other)
	ed.open(other)
	ed.place("block", Vector3(0, 0, 0))
	check(ed.autosave() and ed.path == other and blocks_in(other) == 2, "a file that goes by another name than its map: still saved in place")
	wipe()


func _somebody_elses() -> void:
	var a := make("Locked one", 1)
	var was: String = MapData.shared_dir
	MapData.shared_dir = MapData.USER_DIR
	ed.open(a)
	ed.let_go()
	var f := FileAccess.open(a + ".lock", FileAccess.WRITE)
	f.store_string(JSON.stringify({"who": "Nora", "id": "somebody-else", "time": int(Time.get_unix_time_from_system())}))
	f.close()
	ed.place("block", Vector3(0, 0, 0))
	check(ed.autosave() and ed.path != a and blocks_in(ed.path) == 2 and blocks_in(a) == 1, "the map is open somewhere else: the autosave goes in a copy (%s)" % ed.path.get_file())
	check("Nora" in ed.status.text and ed.map["name"] in ed.status.text and ed.map["name"] != "Locked one", "...and says so: " + ed.status.text)
	ed.new_map()
	MapData.shared_dir = was
	wipe()


# Long names and names that are taken: every map gets a file of its own.
func _names() -> void:
	main.my_name = "Bartholomew the 2nd"
	var long := "A name of just as many letters as fit in"
	var a := make(long, 1)
	ed.open(a)
	var seen := [a]
	for i in 3:
		var p: String = ed._copy_path()
		check(not p in seen, "copy %d of a map with a long name: a file of its own (%s)" % [i + 1, p.get_file()])
		seen.append(p)
		FileAccess.open(p, FileAccess.WRITE).close()
	main.my_name = "Alex"
	seen = [a]
	for i in 3:
		ed.new_map()
		ed.set_setting("name", long)
		ed.place("block", Vector3(i, 0, 0))
		check(ed.autosave() and not ed.path in seen and blocks_in(a) == 1, "new map %d of that name: autosaved in a file of its own (%s)" % [i + 1, ed.path.get_file()])
		seen.append(ed.path)
	ed.new_map()
	wipe()


func _back_from_testing() -> void:
	ed.new_map()
	ed.set_setting("name", "Tested")
	ed.place("block", Vector3(0, 0, 0))
	ed.test_play()
	await frames(5)
	check(ed.testing and ed.autosave(), "(an autosave in Test play)")
	var saved: String = ed.path
	main._show_menu("")
	await frames(3)
	main.open_editor()
	await frames(3)
	check(saved != "" and ed.path == saved and not ed.dirty, "out to the menu from Test play and into Creative again: the map knows its file (%s)" % ed.path.get_file())
	ed.place("block", Vector3(3, 0, 0))
	var before := maps()
	check(ed.autosave() and new_since(before).is_empty() and blocks_in(saved) == 2, "...and the next autosave goes in there, not in another one")
	# building together: back from a test round, what wasn't saved before it still isn't
	ed.place("block", Vector3(6, 0, 0))
	var m: Dictionary = ed.map.duplicate(true)
	ed.leave()
	ed.enter_online(m, saved, true, true)
	check(ed.dirty and ed.autosave() and blocks_in(saved) == 3, "the host is back from a test round: what wasn't saved is autosaved")
	ed.leave()
	ed.enter_online(m, saved, true, true)
	check(not ed.dirty, "...and what was isn't")
	ed.leave()
	main._editor_map = {}
	main.open_editor()
	await frames(3)
	wipe()


# A button of the "Leave Creative?" window.
func press(words: String) -> bool:
	for b in ed._leave_buttons.get_children() if ed._leave_buttons != null else []:
		if ed.leave_asked() and b.text.begins_with(words):
			b.pressed.emit()
			return true
	return false


# The paused menu's last button.
func leave() -> void:
	main.menus.open("esc")
	check(main.menus.press("Return to Main Menu"), "(the paused menu has its way out)")


# "Return to Main Menu" in Test play: asks about what isn't saved, as leaving Creative itself does.
func _leaving_a_test() -> void:
	var a := make("Left one", 1)
	ed.open(a)
	ed.test_play()
	await frames(5)
	leave()
	await frames(3)
	check(main.mode == "menu" and not ed.leave_asked(), "leaving from Test play with everything saved: nothing is asked")
	for how in ["Save and leave", "Leave without saving"]:
		main.open_editor()
		await frames(3)
		var had := blocks_in(a)
		ed.place("block", Vector3(had * 3.0, 0, 0))
		ed.test_play()
		await frames(5)
		leave()
		await frames(3)
		check(main.mode == "editor" and ed.active() and not ed.testing and ed.leave_asked() and "unsaved changes" in ed._leave_text.text,
				"leaving from Test play with unsaved changes: back in Creative, which asks")
		check(press(how) and main.mode == "menu" and not ed.active(), "...%s: at the menu" % how)
		check(blocks_in(a) == had + (1 if how == "Save and leave" else 0), "...and the map's file has %d blocks" % blocks_in(a))
		await frames(3)
	main.open_editor()
	await frames(3)
	check(ed.dirty and ed.path == a and ed.map["pieces"].size() == MapData.load_file(a)["pieces"].size() + 1, "...what wasn't saved is still there when Creative opens again")
	ed.new_map()
	wipe()


# An autosave in Test play may give the map another name: the round keeps the weather it has, and its roofs.
func _weather_of_a_test() -> void:
	make("Taken name", 1)
	ed.new_map()
	ed.set_setting("name", "Taken name")
	ed.place("block", Vector3(0, 0, 0))
	ed.test_play()
	await frames(5)
	main.graphics.set_weather("rain")   # (as the rules can)
	main.graphics.set_roofs(null, 7.0)
	check(ed.autosave() and ed.map["name"] == "Taken name (autosave)" and ed._name_edit.text == ed.map["name"], "an autosave in Test play, under another name (%s)" % ed.map["name"])
	check(main.graphics.weather == "rain" and main.graphics._roofs_half == 7.0, "...the round goes on in its own weather, dry under its roofs")
	main.back_to_editor()
	await frames(3)
	check(main.graphics.weather == ed.map["weather"] and main.graphics._roofs_half == 0.0, "...and Creative has the map's again")
	ed.new_map()
	wipe()


# The host of a Build together session: "Done building" and the online Test play both end in main.end_building_host.
func _done_building() -> void:
	share()
	ed.leave()
	var add := func() -> void:   # (placed as the host does; there is no real game behind it)
		var net := _host()
		ed.place("block", Vector3(0, 0, 0))
		_unhost(net)
		ed.online = true
		ed.hosting = true
	var build := func(p: String) -> void:
		main.load_map(MapData.load_file(p), p)
		main.begin_building_host()
	var a := make("Hosted one", 1, {}, true)
	build.call(a)
	var was := MapData.disk_sig(a)
	main.end_building_host()
	check(MapData.disk_sig(a) == was and shared_maps().size() == 1, "done building with nothing changed: nothing is written")
	main.begin_building_host()
	check(ed.hosting and ed.path == a and ed._held == a and not ed.dirty, "(building together on a shared map, its lock is ours)")
	add.call()
	main.end_building_host()
	check(blocks_in(a) == 2 and shared_maps().size() == 1 and maps() == _there, "done building: what wasn't saved is in the map's own file (%d blocks)" % blocks_in(a))
	check(MapData._read_lock(a).get("free") == true and MapData._read_lock(a).get("file") == MapData.disk_sig(a), "...and its lock is let go after that, with a note of what was saved")
	check(main.map_path == a and main.map_data["pieces"].size() == MapData.load_file(a)["pieces"].size() and not ed.active(), "...the lobby has that map")
	main.begin_building_host()
	check(not ed.dirty and ed.path == a, "...and building goes on in it, with nothing unsaved")
	# somebody else holds the lock by now, or has saved the map
	for how in ["has it open", "has saved it"]:
		var b := make("Hosted, and Nora %s" % how, 1, {}, true)
		main.end_building_host()
		build.call(b)
		add.call()
		if how == "has it open":
			lock(b)
		else:
			make("Hosted, and Nora %s" % how, 4, {}, true)
		was = MapData.disk_sig(b)
		main.end_building_host()
		check(MapData.disk_sig(b) == was, "done building, and somebody else %s: their file is as it was" % how)
		check(main.map_path != b and blocks_in(main.map_path) == 2 and main.map_data["name"] == MapData.load_file(main.map_path).get("name") and main.map_data["name"] != MapData.load_file(b)["name"],
				"...ours is a map of its own (%s), and the lobby has that one" % main.map_path.get_file())
		check(main._alert_label != null and main.map_data["name"] in main._alert_label.text, "...and it says so")
		if how == "has it open":
			check(MapData.lock_holder(b) == "Nora", "...the lock is still theirs")
		main.begin_building_host()
	main.end_building_host()
	# it can't be written at all
	var c := make("Hosted three", 1, {}, true)
	build.call(c)
	add.call()
	DirAccess.remove_absolute(c)
	DirAccess.make_dir_absolute(c)
	main.end_building_host()
	check(main._alert_label != null and "isn't saved" in main._alert_label.text, "done building, and the map can't be saved: it says so")
	main.begin_building_host()
	check(ed.dirty and ed.map["pieces"].filter(func(p): return p["type"] == "block").size() == 2, "...and building together again carries on with it, unsaved as it is")
	ed.dirty = false
	DirAccess.remove_absolute(c)
	DirAccess.remove_absolute(MapData._spare(c))
	main._show_menu("")
	unshare()
	main._editor_map = {}
	main.open_editor()
	await frames(3)
	wipe()


# ---- closing the game ----

func _kept_on_closing() -> void:
	var a := make("Closing one", 1)
	ed.open(a)
	var before := maps()
	ed.save_on_closing()
	check(new_since(before).is_empty(), "closing with everything saved: nothing is written")
	ed.place("block", Vector3(0, 0, 0))
	ed.save_on_closing()
	var came := new_since(before)
	check(came.size() == 1 and blocks_in(MapData.USER_DIR.path_join(came[0])) == 2 and blocks_in(a) == 1, "closing with unsaved changes: they are in a copy %s, and the map's file is as it was" % [came])
	check(MapData.load_file(MapData.USER_DIR.path_join(came[0])).get("name") == "Closing one (unsaved changes)", "...that says what it is")
	check(not ed.autosave() and blocks_in(a) == 1, "...nor does an autosave touch it after that")
	ed.new_map()
	ed.set_setting("name", "Closing two")
	ed.place("block", Vector3(0, 0, 0))
	before = maps()
	ed.save_on_closing()
	check(new_since(before) == [MapData.user_path_for("Closing two").get_file()], "a map that never had a file: in one of its name")
	ed.online = true
	ed.hosting = false
	ed.dirty = true
	before = maps()
	ed.save_on_closing()
	check(new_since(before).is_empty(), "a guest's game keeps nothing: the map is the host's")
	ed.online = false
	# changed and undone: the file has it all
	ed.open(a)
	ed.place("block", Vector3(0, 0, 0))
	ed.undo()
	check(ed.dirty, "(a change that was undone still counts as one)")
	before = maps()
	ed.save_on_closing()
	check(new_since(before).is_empty() and not ed.dirty, "closing with the map as its file has it: nothing is written")
	ed.new_map()
	wipe()
	_kept_from_shared()


# A shared map: the copy is the player's own, and nobody else sees it.
func _kept_from_shared() -> void:
	share()
	var a := make("Closing with friends", 1, {}, true)
	for i in 2:
		ed.open(a)
		ed.place("block", Vector3(0, 0, 0))
		var before := maps()
		ed.save_on_closing()
		var came := new_since(before)
		check(shared_maps() == [a.get_file()] and blocks_in(a) == 1, "closing with unsaved changes to a shared map: nothing new in the shared folder %s" % [shared_maps()])
		var copy: String = MapData.USER_DIR.path_join(came[0]) if came.size() == 1 else ""
		check(blocks_in(copy) == 2, "...they are in a map in the player's own folder %s" % [came])
		ed._refresh_open_list()
		var listed := ""
		for k in ed._open_pick.item_count:
			if copy != "" and ed._open_pick.get_item_metadata(k) == copy:
				listed = ed._open_pick.get_item_text(k)
		check(listed == "Closing with frien (unsaved changes)" + ["", " 2"][i], "...the Open list has it: \"%s\"" % listed)
		check(ed.open(copy) and ed.path == copy and not ed.shared_save and blocks_in(copy) == 2, "...and opens it, as a map of the player's own")
	ed.place("block", Vector3(3, 0, 0))
	var before := maps()
	ed.save_on_closing()
	var came := new_since(before)
	check(came.size() == 1 and MapData.load_file(MapData.USER_DIR.path_join(came[0]))["name"] == "Closing with frien (unsaved changes) 3", "...closing with that one changed: the next number %s" % [came])
	# hosting gives ids to the pieces that have none: no change to the map
	ed.leave()
	ed.enter_online(MapData.load_file(a), a, true, true)
	ed.dirty = true
	before = maps()
	ed.save_on_closing()
	check(new_since(before).is_empty() and shared_maps() == [a.get_file()], "closing as the host, the map as its file has it: nothing is written")
	ed.leave()
	unshare()
	main._editor_map = {}
	main.open_editor()
	wipe()


# The real thing: two games that are closed, one in Creative and one in Test play.
func _closing() -> void:
	var a := make("Closing three", 1)
	var before := maps()
	var pids := []
	for how in [["creative", a], ["testplay", "Closing four"]]:
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
				"-s", "res://tests/closing_child.gd", "--"] + how))
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000 and pids.any(func(p): return OS.is_process_running(p)):
		await create_timer(0.2, true, false, true).timeout
	check(not pids.any(func(p): return OS.is_process_running(p)), "two games were closed while building (%.0f s)" % ((Time.get_ticks_msec() - t) / 1000.0))
	for p in pids:
		if OS.is_process_running(p):
			OS.kill(p)
	var came := new_since(before)
	var four := MapData.user_path_for("Closing four").get_file()
	var copy := came.filter(func(f): return f != four)
	check(copy.size() == 1 and blocks_in(MapData.USER_DIR.path_join(copy[0])) == 2 and blocks_in(a) == 1, "in Creative: what wasn't saved is in a copy %s, the map's file is as it was" % [copy])
	check(four in came and blocks_in(MapData.USER_DIR.path_join(four)) == 1, "in Test play: the new map is there")
	wipe()


# ---- too big ----

func _too_much() -> void:
	var a := make("Big one", 1)
	ed.open(a)
	var m: Dictionary = ed.map
	var room: int = MapData.MAX_PIECES - m["pieces"].size()
	var one := {"type": "shrine", "pos": [0, 0, 0]}
	# (thousands of nodes would take a while to make: only the list is this long)
	for i in room - 1:
		m["pieces"].append(one)
	ed._full = false
	check(ed._piece_room(1) and not ed._piece_room(2), "one piece short of the most a map holds: room for one")
	m["pieces"].append(one)
	var n: int = m["pieces"].size()
	var undos: int = ed._undo.size()
	var first: int = ed.map["pieces"].find_custom(func(p): return p["type"] == "block")
	check(ed.place("block", Vector3(0, 0, 0)) == -1 and m["pieces"].size() == n and ed._undo.size() == undos, "a full map: nothing more is placed")
	check("%d pieces" % MapData.MAX_PIECES in ed.status.text, "...and it says why: " + ed.status.text)
	ed.selected = first
	check(ed.duplicate_selected() == -1 and m["pieces"].size() == n, "...nor copied")
	ed._clip = [m["pieces"][first].duplicate(true)]
	check(ed._put_copy(Vector3.ZERO) == -1 and m["pieces"].size() == n, "...nor pasted")
	ed._put_corner(m["pieces"][first].duplicate(true))
	ed._put_bend(m["pieces"][first].duplicate(true))
	ed.run_put({"type": "block", "id": "another", "pos": [0, 0, 0], "size": [1, 1, 1]}, false)
	check(m["pieces"].size() == n and ed._corner_id == "" and ed._bend_id == "", "...nor pulled out of another piece")
	check(MapData.save_file(m, a) and MapData.load_file(a)["pieces"].size() >= 1, "a map that is just full is saved")
	m["pieces"].append(one)
	ed.dirty = true
	check(not MapData.save_file(m, a) and not ed.autosave() and ed.dirty, "one more than that: neither saved nor autosaved")
	check("too big to save" in ed.status.text, "...and it says so: " + ed.status.text)
	check(not ed.save() and "too big to save" in ed.status.text and ed.dirty, "...Save too")
	m["pieces"].resize(3)
	# too many bytes
	ed._remember_disk()
	var row := "10".repeat(40)
	var painted := {"type": "ground", "look": 0, "pos": [0, 0, 0], "size": [20, 0.1, 20], "cells": "/".join(range(80).map(func(_i): return row))}
	for i in MapData.MAX_BYTES / 6000:
		m["pieces"].append(painted)
	check(not ed.save() and "too big to save" in ed.status.text and ed.dirty and MapData.load_file(a).get("name") == "Big one", "a file nobody could open again isn't written: " + ed.status.text)
	m["pieces"].resize(3)
	ed.nodes.resize(3)
	ed.selected = -1
	ed._clip.clear()
	ed.new_map()
	wipe()


# ---- undo ----

func _undone() -> void:
	ed.open(make("Undo one", 5))
	var at := func() -> Array: return ed.map["pieces"].map(func(p): return p["pos"])
	var first: int = ed.map["pieces"].find_custom(func(p): return p["type"] == "block")
	var was: Array = at.call()
	ed.select(first)
	ed.toggle_member(first + 1)
	ed.nudge(KEY_PAGEUP, false)
	check(at.call()[first] != was[first] and at.call()[first + 1] != was[first + 1], "(two pieces nudged up)")
	ed.undo()
	check(at.call() == was, "a nudge of two pieces, undone: both are back")
	ed.select(first + 2)
	ed.toggle_member(first + 1)
	var wall: int = ed.place("block", Vector3(-20, 0, 8))
	ed.select(first + 1)
	ed.toggle_member(first + 2)
	was = at.call()
	var key: Key = KEY_NONE
	for k: Key in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		if ed._nudge_dir(k).x < -0.5:
			key = k
	ed.map["pieces"][first]["pos"][2] = 20.0    # (out of the way)
	ed._refresh_piece(first)
	was = at.call()
	ed.slide_to_touch(key)
	check(at.call()[first + 1] != was[first + 1] and at.call()[first + 2] != was[first + 2] and wall >= 0, "(two pieces slid up against a third)")
	ed.undo()
	check(at.call() == was, "a slide of two pieces, undone: both are back")
	ed.new_map()
	wipe()


# ---- the ground, the scenery ----

func _ground() -> void:
	check(GroundBlock.DEFAULT_SIZES.get("asphalt") == Vector3(6, 0.1, 6) and GroundBlock.DEFAULT_SIZES.get("concrete") == Vector3(4, 0.12, 4), "asphalt and concrete start at their own sizes")
	var i: int = ed.place("ground:asphalt", Vector3(0, 0, 0))
	check(i >= 0 and MapData.vec(ed.map["pieces"][i]["size"]).is_equal_approx(Vector3(6, 0.1, 6)), "...a new piece of asphalt too (%s)" % [ed.map["pieces"][i]["size"]])
	ed.undo()
	for s in [["terrain", "meadow"], ["backdrop", "ocean"], ["weather", "snow"], ["time", "night"], ["cycle", 10], ["size", 40.0], ["ground_color", "#112233"]]:
		if s[0] == "terrain":
			ed.set_terrain(s[1])
		else:
			ed.set_setting(s[0], s[1])
		var changed := _behind_times().is_empty()
		ed.undo()
		var undone := _behind_times()
		ed.redo()
		check(changed and undone.is_empty() and _behind_times().is_empty(), "%s: what you see goes with undo and redo (still the old one: %s, %s)" % [s[0], undone, _behind_times()])
		ed.undo()
	# from another builder
	var net := _host()
	for s in [["backdrop", "ocean"], ["weather", "snow"]]:
		ed.apply_remote([{"o": "set", "k": s[0], "v": s[1]}])
		check(ed.map[s[0]] == s[1] and _behind_times().is_empty(), "another builder's %s shows at once" % s[0])
	_unhost(net)
	ed.new_map()


# The settings in which the ground, the scenery and the weather on screen aren't the map's.
func _behind_times() -> Array:
	return ["size", "outline", "ground_color", "wall_color", "terrain", "backdrop", "weather", "time", "cycle"].filter(func(k): return main.map_data.get(k) != ed.map.get(k))


# How many strings of Christmas lights hang on a piece.
func strings_on(i: int) -> int:
	return ed.nodes[i].find_children("Lights", "MeshInstance3D", true, false).size()


# Snow hangs Christmas lights on trees and buildings: on those that are there already too, and they go with it.
func _lights() -> void:
	ed.new_map()
	var all: Array = MapData.Models.ids()
	var tree: int = ed.place("model:" + all.filter(func(id): return id.get_slice("/", 1).begins_with("tree") and MapData.Models.size(id).y > 1.0)[0], Vector3(0, 0, 0))
	var house: int = ed.place("model:" + all.filter(func(id): return id.begins_with("city/building"))[0], Vector3(12, 0, 0))
	var block: int = ed.place("block", Vector3(-6, 0, 0))
	var other: int = ed.place("block", Vector3(-9, 0, 0))
	var n: int = ed.nodes[block].get_instance_id()
	var lit := func() -> Array: return [strings_on(tree) > 0, strings_on(house) > 0]
	check(lit.call() == [false, false], "no snow, no lights (%s, %s)" % [ed.piece_name(ed.piece(tree)), ed.piece_name(ed.piece(house))])
	ed.set_setting("weather", "snow")
	check(lit.call() == [true, true] and ed.nodes[block].get_instance_id() == n, "it snows: lights on the tree and the building, and nothing else is made again")
	ed.select(other)
	ed.delete_selected()
	check(lit.call() == [true, true] and differs().is_empty(), "...a delete leaves them there")
	ed.undo()
	ed.undo()
	check(ed.map["weather"] != "snow" and lit.call() == [false, false] and differs().is_empty(), "the snow undone: they are down")
	ed.redo()
	check(ed.map["weather"] == "snow" and lit.call() == [true, true] and differs().is_empty(), "...and redone: up again")
	ed.set_setting("weather", "rain")
	check(lit.call() == [false, false], "rain instead: down")
	var net := _host()
	ed.apply_remote([{"o": "set", "k": "weather", "v": "snow"}])
	check(lit.call() == [true, true] and differs().is_empty(), "another builder makes it snow: up")
	ed.apply_remote([{"o": "del", "id": ed.piece_id(other)}, {"o": "set", "k": "weather", "v": "fog"}])
	check(lit.call() == [false, false] and differs().is_empty(), "...takes a piece out and the snow away: down")
	_unhost(net)
	ed.new_map()


# Snow that had settled before anyone came ("snowed") goes with the weather and comes back with it, for every builder. It is
# on the tree line and on the roofs of what stands there already.
func _settled_snow() -> void:
	ed.enter(MapData.clean({"name": "Deep snow", "weather": "snow", "snowed": true, "pieces": []}))
	var trees: int = ed.place("ground:border_trees", Vector3(0, 0, -10))
	var house: int = ed.place("building:cottage", Vector3(0, 0, 8))
	var block: int = ed.place("block", Vector3(-9, 0, 0))
	var n: int = ed.nodes[block].get_instance_id()
	var snowy: Array = main.graphics.SnowedLook._mats.values()
	var white := func() -> Array:
		return [ed.nodes[trees].find_children("*", "GeometryInstance3D", true, false).any(func(g): return g.material_override in main.graphics.SnowedLook._mats.values() and g.material_override is ShaderMaterial),
				ed.nodes[house].find_child("FestiveSnow", true, false) != null, main.graphics.snow_cover == 1.0]
	check(not snowy.is_empty() and white.call() == [true, true, true], "a snowed-in map: snow on the tree line, the cottage and the ground %s" % [white.call()])
	ed.set_setting("weather", "rain")
	check(white.call() == [false, false, false] and not ed.map.has("snowed") and ed.nodes[block].get_instance_id() == n, "rain: it is gone from all three %s, and nothing else is made again" % [white.call()])
	ed.undo()
	check(white.call() == [true, true, true] and ed.map.get("snowed") == true and differs().is_empty(), "...undone: back on all three %s" % [white.call()])
	ed.redo()
	check(white.call() == [false, false, false] and differs().is_empty(), "...redone: gone")
	ed.set_setting("weather", "snow")
	check(white.call() == [false, true, false], "snow by hand: on the roofs, and building up on the ground %s" % [white.call()])
	var kept := nodes_now()
	ed.set_setting("ground_color", "#445566")
	check(nodes_now() == kept, "...another setting makes none of them again")
	# building together: everybody has the same snow, whatever was undone
	ed.enter(MapData.clean({"name": "Deep snow", "weather": "snow", "snowed": true, "pieces": []}))
	var net := _host()
	ed.set_setting("weather", "rain")
	var told: Dictionary = ed._synced["settings"]
	check(told["weather"] == "rain" and told["snowed"] == false, "building together: the others hear that the settled snow is gone")
	ed.undo()
	told = ed._synced["settings"]
	check(ed.map.get("snowed") == true and told["weather"] == "snow" and told["snowed"] == true and ed._diff_ops().is_empty(), "...and, undone, that it is back")
	for v: Array in [["fog", false], ["snow", true]]:
		ed.apply_remote([{"o": "set", "k": "weather", "v": v[0]}, {"o": "set", "k": "snowed", "v": v[1]}])
		check(ed.map.has("snowed") == v[1] and main.graphics.snowed == v[1] and ed._diff_ops().is_empty(), "...another builder's %s: the same here" % v[0])
	ed.apply_remote([{"o": "set", "k": "weather", "v": "clear"}, {"o": "set", "k": "snowed", "v": "yes"}])
	check(not ed.map.has("snowed") and MapData.clean_setting("snowed", [1]) == false, "...nonsense isn't snow")
	_unhost(net)
	ed.new_map()


# A wet street mirrors the lights round it: not one that was deleted or undone.
func _mirrors() -> void:
	ed.new_map()
	var film: int = ed.place("building:wet_street", Vector3(0, 0, 0))
	var lamp: int = ed.place("building:neon_sign", Vector3(0, 1, -1))
	var glows := func() -> int: return int(ed.nodes[film].find_child("Film", true, false).material_override.get_shader_parameter("glows"))
	await frames(2)
	var n: int = ed.nodes[film].get_instance_id()
	var lit: int = glows.call()
	check(lit > 0, "a wet street mirrors the sign over it (%d lights)" % lit)
	ed.select(lamp)
	ed.delete_selected()
	await frames(2)
	check(glows.call() == 0 and ed.nodes[film].get_instance_id() == n, "...not once it is deleted (%d)" % glows.call())
	ed.undo()
	await frames(2)
	check(glows.call() == lit, "...that undone: again (%d)" % glows.call())
	ed.undo()
	await frames(2)
	check(ed.map["pieces"].size() == lamp and glows.call() == 0, "...the sign itself undone: no more (%d)" % glows.call())
	ed.redo()
	await frames(2)
	var net := _host()
	ed.apply_remote([{"o": "del", "id": ed.piece_id(lamp)}])
	await frames(2)
	check(glows.call() == 0, "...taken by another builder: no more (%d)" % glows.call())
	_unhost(net)
	ed.new_map()


# One thing about a piece changed: undo and redo draw it again, and leave the piece beside it.
func _one_key() -> void:
	_shaky["building firepit_stone0"] = true   # (its fire flickers by the clock)
	_shaky["building hot_tub0"] = true   # (its light goes slowly through the colors, and holds each for a while: drawn twice, it may look the same)
	for t: Array in [["ground:paving", "round", 50], ["ground:paving", "round", [0, 100, 0, 40]], ["ground:asphalt", "crop", [0.5, 0, 0, 1.0]], ["ground:edge_privacy", "style", 7],
			["ground:marble", "style", 1], ["model:city/road_straight", "color", "#446688"], ["building:cottage", "look", 2], ["building:wet_street", "look", 3], ["building:firepit_stone", "fire", "out"], ["building:hot_tub", "tub_lights", "dusk"], ["ice", "round", 100]]:
		ed.new_map()
		var i: int = ed.place(t[0], Vector3(0, 0, 0))
		var by: int = ed.place("block", Vector3(9, 0, 0))
		var beside: int = ed.nodes[by].get_instance_id()
		var ids := [ed.nodes[i].get_instance_id()]
		ed.set_value(i, t[1], t[2])
		ids.append(ed.nodes[i].get_instance_id())
		var has: bool = ed.piece(i).has(t[1]) and JSON.stringify(ed.piece(i)) == JSON.stringify(MapData.clean_piece(JSON.parse_string(JSON.stringify(ed.piece(i)))))
		ed.undo()
		ids.append(ed.nodes[i].get_instance_id())
		ed.redo()
		ids.append(ed.nodes[i].get_instance_id())
		var kept: bool = ed.nodes[by].get_instance_id() == beside
		var d := differs()
		ed.undo()
		d += differs()
		check(has and kept and d.is_empty() and ids[0] != ids[1] and ids[1] != ids[2] and ids[2] != ids[3], "only its %s is another (%s): undo and redo draw it again, and not the piece beside it %s" % [t[1], t[0], d])
	ed.new_map()


# ---- building together ----

# The host of a Build together session with nobody there yet.
func _host() -> Node:
	var net = load("res://scripts/net_game.gd").new()
	net.main = main
	net.is_host = true
	main.net = net
	ed.online = true
	ed.hosting = true
	ed.can_edit = true
	ed._synced = ed._shared_view(ed.map)
	return net


func _unhost(net: Node) -> void:
	ed.online = false
	ed.hosting = false
	main.net = null
	net.free()


# Takes what is selected and moves it over there (it is still in hand after).
func drag_to(x: float, z: float) -> void:
	ed._surface = false
	ed.begin("move")
	ed._drag_offset = Vector3.ZERO   # (from where the mouse happens to be)
	ed.drag_update(Vector3(x, 60, z), Vector3.DOWN, Vector2.ZERO)


func ids(which: Array) -> Array:
	return which.map(func(i): return ed.piece_id(i))


func _by_ids() -> void:
	ed.open(make("By id", 8))
	var net := _host()
	var at := func(id: String) -> int: return ed.index_of(id)
	ed.select(at.call("b5"))
	ed.toggle_member(at.call("b3"))
	ed.toggle_member(at.call("b4"))
	ed.apply_remote([{"o": "del", "id": "b0"}])
	check(ed.piece_id(ed.selected) == "b5" and ids(ed.members) == ["b3", "b4"], "another builder deletes an earlier piece: the same pieces are selected (%s and %s)" % [ed.piece_id(ed.selected), ids(ed.members)])
	ed.apply_remote([{"o": "del", "id": "b3"}])
	check(ed.piece_id(ed.selected) == "b5" and ids(ed.members) == ["b4"], "...deletes one of those: the others still are (%s)" % [ids(ed.members)])
	# in the middle of a move
	var was := {}
	for id in ["b2", "b4", "b5", "b6", "b7"]:
		was[id] = MapData.vec(ed.piece_by_id(id)["pos"])
	drag_to(4, 0)
	ed.apply_remote([{"o": "del", "id": "b1"}])
	ed.drag_update(Vector3(8, 60, 3), Vector3.DOWN, Vector2.ZERO)
	ed._end_drag(true)
	var moved := {}
	for id in was:
		moved[id] = MapData.vec(ed.piece_by_id(id)["pos"]) - was[id]
	check(moved["b5"].length() > 1.0 and moved["b4"].is_equal_approx(moved["b5"]) and moved["b2"] == Vector3.ZERO and moved["b6"] == Vector3.ZERO and moved["b7"] == Vector3.ZERO,
			"...and while you move them, only what you hold moves (%s)" % [moved])
	check(ed.nodes[at.call("b4")].position.is_equal_approx(MapData.vec(ed.piece_by_id("b4")["pos"])), "...on screen too")
	ed.apply_remote([{"o": "del", "id": "b5"}])
	check(ed.selected == -1 and ed.members.is_empty(), "the piece in hand is deleted: nothing is selected")
	_unhost(net)
	ed.new_map()
	wipe()


# ---- pulling a row ----

func _pulling() -> void:
	var i: int = ed.place("model:halloween/fence", Vector3(0, 0, 0))
	var step: float = MapData.Models.row_step("halloween/fence").length()
	var aim := func(along: float, side := 0.0) -> void: ed.drag_update(Vector3(step * along, 30, step * side), Vector3.DOWN, Vector2.ZERO)
	ed.select(i)
	ed.pull_tab(0, 1)
	aim.call(3.7)
	var n: int = ed.nodes[i].get_instance_id()
	aim.call(3.72)
	aim.call(3.65)
	check(int(ed.piece(i).get("repeat", 1)) == 4 and ed.nodes[i].get_instance_id() == n, "a row pulled by less than a whole copy: nothing is made again")
	aim.call(5.7)
	check(int(ed.piece(i).get("repeat", 1)) == 6 and ed.nodes[i].get_instance_id() != n and ed.nodes[i].find_children("*", "StaticBody3D", true, false).size() == 6, "...by two more: it is")
	aim.call(3.5, 3.0)
	aim.call(3.5, 3.0)
	var k: int = ed._corner_index()
	n = ed.nodes[k].get_instance_id() if k >= 0 else 0
	aim.call(3.5, 3.0)
	check(k >= 0 and ed.nodes[k].get_instance_id() == n, "...round a corner as well")
	ed._end_drag(true)
	# straight up
	i = ed.place("model:" + _ladder(), Vector3(20, 0, 0))
	ed.select(i)
	ed.camera.look_at_from_position(Vector3(20, 2, 20), Vector3(20, 2, 0))
	ed.pull_tab(0, 1)
	var up := func(y: float) -> void: ed.drag_update(Vector3(20, y, 20), Vector3.FORWARD, Vector2.ZERO)
	up.call(6.0)
	n = ed.nodes[i].get_instance_id()
	var high := int(ed.piece(i).get("repeat", 1))
	up.call(6.01)
	check(high > 1 and int(ed.piece(i).get("repeat", 1)) == high and ed.nodes[i].get_instance_id() == n, "a ladder pulled up (%d high): the same" % high)
	ed._end_drag(true)
	# a moat's bend
	i = ed.place("building:lava_moat", Vector3(0, 0, -10))
	ed.select(i)
	ed.pull_tab(0, 1)
	var sec: float = MapData.HollowBuildings.BoneBridge.SEC
	var swing := func() -> void: ed.drag_update(Vector3(sec * 2.6, 30, -10.0 + sec * 4.0), Vector3.DOWN, Vector2.ZERO)
	swing.call()
	swing.call()
	k = ed._index_of_id(ed._bend_id)
	n = ed.nodes[k].get_instance_id() if k >= 0 else 0
	swing.call()
	check(k >= 0 and ed.nodes[k].get_instance_id() == n, "a moat's corner: the same")
	ed._end_drag(false)
	ed.new_map()


# A model that is stacked straight up.
func _ladder() -> String:
	for id in MapData.Models.ids():
		var s: Vector3 = MapData.Models.row_step(id)
		if Vector2(s.x, s.z).length() < 0.2 and s.y > 0.5:
			return id
	return ""


# ---- the map lists, the updater's leftovers ----

func _list() -> void:
	MapData.list_maps()
	var first: String = MapData.BUILT_IN[0]
	var was: Array = MapData._names.get(first, [0, 0, ""]).duplicate()
	MapData._names[first] = [was[0], was[1], "(not read again)"]
	check(MapData.list_maps()[0]["name"] == "(not read again)", "the lists don't read a map file again that is as it was")
	MapData._names[first] = [was[0], was[1] + 1, "(not read again)"]
	check(MapData.list_maps()[0]["name"] == was[2] and was[2] != "", "...one of another size they do (%s)" % was[2])
	var p := make("Listed aaa")
	var called := func() -> String:
		for e in MapData.list_maps():
			if e["path"] == p:
				return e["name"]
		return ""
	check(called.call() == "Listed aaa", "a new map is listed")
	var m := MapData.load_file(p)
	m["name"] = "Listed bbb"
	MapData.save_file(m, p)
	check(called.call() == "Listed bbb", "...and renamed in the same second, as long as it was: by its new name")
	DirAccess.remove_absolute(p)
	check(called.call() == "", "...and gone again")


func _leftovers() -> void:
	var up := Updater.new()
	up._exe = OS.get_user_data_dir().path_join("creative_saves_game.exe")
	for end in ["", ".old", ".new"]:
		FileAccess.open(up._exe + end, FileAccess.WRITE).close()
	up._remove_leftovers()
	check(not FileAccess.file_exists(up._exe + ".old") and not FileAccess.file_exists(up._exe + ".new") and FileAccess.file_exists(up._exe), "the updater clears away an old game and a download that was cut short, and leaves the game")
	DirAccess.remove_absolute(up._exe)
	up.free()


# ---- only the pieces that differ are made again: the same as making them all ----

# One of every building and ground, and every `every`th model and prop; two of them the same, down to having no id.
func _everything(every: int) -> Dictionary:
	var m := MapData.empty_map("Everything")
	m["size"] = 120.0
	var list := []
	for k in MapData.HollowBuildings.KINDS:
		list.append({"type": "building", "kind": k})
	for k in GroundBlock.KINDS.size():
		list.append({"type": "ground", "look": k, "size": [4, 0.3, 2]})
	var models: Array = MapData.Models.ids()
	for i in range(0, models.size(), every):
		list.append({"type": "model", "model": models[i]})
	var props: Array = MapData.PropLib.TYPES.keys()
	for i in range(0, props.size(), every):
		list.append({"type": "prop", "prop": props[i]})
	for t in ["block", "cylinder", "light", "ice", "sidewalk", "window", "bouncy", "bouncy_once", "bouncy_super", "portal", "water"]:
		list.append({"type": t})
	list.append({"type": "effect", "kind": "fireflies"})
	for i in list.size():
		list[i]["pos"] = [i % 30 * 7.0 - 105.0, 0.0, i / 30 * 7.0 - 105.0]
		list[i]["id"] = "e%d" % i
	for i in 2:
		list.append({"type": "block", "pos": [0, 3, 0], "size": [1, 1, 1]})
	m["pieces"].append_array(list)
	return MapData.clean(m)


# What a node is made of: its parts, where they are, their marks, meshes, shapes and colors.
func sig(n: Node, out := []) -> Array:
	var s := n.get_class()
	if not str(n.name).begins_with("@"):
		s += " " + n.name
	if n is Node3D:
		s += " %s %s" % [n.transform, n.visible]
	for k in n.get_meta_list():
		if k in [&"made", &"made_at"]:   # (what it was made from: another place, once it is nudged)
			continue
		var v = n.get_meta(k)
		s += " %s=%s" % [k, "(object)" if v is Object or v is Callable or v is Array else str(v)]
	if n is MeshInstance3D and n.mesh != null:
		s += " %s %d" % [n.mesh.get_aabb(), n.mesh.get_surface_count()]
		if n.material_override is StandardMaterial3D:
			s += " %s" % n.material_override.albedo_color
	if n is CollisionShape3D and n.shape != null:
		s += " %s %s" % [n.shape.get_class(), n.disabled]
		if n.shape is BoxShape3D:
			s += " %s" % n.shape.size
	if n is CollisionObject3D:
		s += " %d %d" % [n.collision_layer, n.collision_mask]
	if n is Light3D:
		s += " %s %s" % [n.light_color, n.light_energy]
	out.append(s)
	for c in n.get_children():
		sig(c, out)
	return out


func drawn() -> Array:
	var out := []
	for i in ed.nodes.size():
		out.append([hash(sig(ed.nodes[i])), ed.nodes[i].get_index() >= 0, ed.nodes[i].get_meta("piece_index"), ed._boxes.get(i), ed.nodes[i].transform])
	return out


# As it is on screen now, then all made again: which pieces come out different? Also: one node to a piece, and no node left
# over. (`_shaky`: what turns or swings by the clock comes out as the clock says. Its place still counts.)
var _shaky := {}


func differs() -> Array:
	var out := []
	var had: Array = drawn()
	var under: int = ed.root.get_child_count()
	if had.size() != ed.map["pieces"].size() or ed._boxes.size() != had.size():
		out.append("%d nodes, %d boxes for %d pieces" % [had.size(), ed._boxes.size(), ed.map["pieces"].size()])
	ed._rebuild_all()
	var want: Array = drawn()
	if ed.root.get_child_count() != under:
		out.append("%d nodes left over" % (under - ed.root.get_child_count()))
	for i in mini(had.size(), want.size()):
		if _shaky.has(kind_of(i)):
			for k in [0, 3]:
				had[i][k] = 0
				want[i][k] = 0
		if had[i] != want[i]:
			out.append("%d %s" % [i, kind_of(i)])
	return out


func kind_of(i: int) -> String:
	var p: Dictionary = ed.map["pieces"][i]
	return "%s %s%s%s%s" % [p["type"], p.get("kind", ""), p.get("model", ""), p.get("prop", ""), p.get("look", "")]


func nodes_now() -> Array:
	return ed.nodes.map(func(n): return n.get_instance_id())


func _only_what_changed() -> void:
	# (the dance floor and the mirror balls at one moment, so they are compared whole. By the clock the floor's lamp is back at the
	# same color every 4 s, about as long as drawing the map takes: now and then it passed for a piece that stands still)
	var disco = load("res://scripts/disco.gd")
	disco.preview_time = 100.0
	# (so do the rides, the number board that goes by their clock, and the clocks' hands. A big wheel starts anew each time it is made: drawn twice
	# at once it looked the same now and then, passed for a piece that stands still, and all that followed failed)
	var rides = load("res://scripts/rides.gd")
	rides.preview_time = 100.0
	var hands = load("res://scripts/clock_hands.gd")
	hands.hold = 40000.0
	ed.enter(_everything(8))
	ed._rebuild_all()
	var a := drawn()
	OS.delay_msec(300)
	ed._rebuild_all()
	var b := drawn()
	for i in a.size():
		if a[i] != b[i]:
			_shaky[kind_of(i)] = true
	print("      (%d pieces; by the clock: %s)" % [a.size(), _shaky.keys()])
	check(a.size() > 200 and _shaky.size() < 13, "a map with some of everything")
	var last: int = a.size() - 1
	for at in [["the start", [2]], ["the middle", [last / 2]], ["the end", [last]], ["the start, the middle and the end", [2, last / 3, last / 2, last - 1]]]:
		var had := nodes_now()
		var full: int = ed.nodes.size()
		var before := JSON.stringify(ed.map)
		var which: Array = at[1]
		ed.select(which[0])
		for k in which.slice(1):
			ed.toggle_member(k)
		ed.delete_selected()
		var kept: int = nodes_now().filter(func(n): return n in had).size()
		check(ed.nodes.size() == full - which.size() and kept == ed.nodes.size() and ed.selected == -1 and ed.members.is_empty(), "deleted at %s: the rest isn't made again" % at[0])
		var d := differs()
		check(d.is_empty(), "...and is what drawing the whole map again gives %s" % [d])
		had = nodes_now()
		ed.undo()
		kept = nodes_now().filter(func(n): return n in had).size()
		check(JSON.stringify(ed.map) == before and kept == full - which.size(), "...undone: only what comes back is made")
		d = differs()
		check(d.is_empty(), "...the same again %s" % [d])
		ed.redo()
		d = differs()
		check(d.is_empty(), "...redone: the same %s" % [d])
		ed.undo()
	# called off, with others along
	var had := nodes_now()
	ed.select(2)
	ed.toggle_member(last / 2)
	drag_to(8, 3)
	var held: Vector3 = ed.nodes[last / 2].position
	ed._end_drag(false)
	check(nodes_now() == had and held != ed.nodes[last / 2].position, "a move called off: nothing is made again")
	var off := differs()
	check(off.is_empty(), "...and they are back where they were %s" % [off])
	ed.select(2)
	ed.toggle_member(last / 2)
	ed.nudge(KEY_PAGEUP, false)
	ed.undo()
	var d := differs()
	check(d.is_empty(), "a nudge undone: the same %s" % [d])
	# a prop that was tried out
	var band: int = ed.map["pieces"].find_custom(func(p): return p["type"] == "prop" and MapData.PropLib.PropAnims.can_animate(MapData.PropLib.of_piece(p)))
	if ed.animate(band):
		ed.select(2)
		ed.delete_selected()
		d = differs()
		check(d.is_empty(), "a prop that was tried out is as new after it %s" % [d])
		ed.undo()
	else:
		check(false, "a prop to try out")
	# hills: grounds are laid over them
	ed.set_terrain("meadow")
	ed.select(last / 2)
	ed.delete_selected()
	d = differs()
	check(d.is_empty(), "on hills: a delete leaves the same %s" % [d])
	ed.undo()
	ed.undo()
	d = differs()
	check(ed.map["terrain"].is_empty() and d.is_empty(), "...the hills undone: every ground lies flat again %s" % [d])
	ed.redo()
	d = differs()
	check(not ed.map["terrain"].is_empty() and d.is_empty(), "...and redone: over the hills %s" % [d])
	# (the land shaped under them: the pieces are where they were, only the land isn't)
	ed._begin_change()
	var land: Dictionary = ed.map["terrain"].duplicate()
	var h := Terrain.unpack(land)
	for p in ed.map["pieces"]:
		if p["type"] == "ground":
			Terrain.brush(land, h, "raise", p["pos"][0], p["pos"][2], 3.0, 1.5)
	land["h"] = Terrain.pack(h)
	ed.map["terrain"] = land
	ed._rebuild_ground()
	ed._rebuild_all()
	ed.undo()
	d = differs()
	check(d.is_empty(), "...the land shaped, and that undone: the grounds lie as they did %s" % [d])
	ed.undo()
	# building together
	var net := _host()
	MapData.ensure_ids(ed.map)
	ed._rebuild_all()
	var p: Dictionary = ed.map["pieces"][last / 3].duplicate(true)
	p["pos"][1] += 2.0
	ed.apply_remote([{"o": "put", "id": p["id"], "p": p}, {"o": "del", "id": ed.piece_id(5)}, {"o": "del", "id": ed.piece_id(last)},
			{"o": "put", "id": "new1", "p": {"type": "block", "id": "new1", "pos": [1, 1, 1], "size": [1, 1, 1]}}, {"o": "del", "id": ed.piece_id(last / 2)}])
	d = differs()
	check(ed.index_of("new1") >= 0 and d.is_empty(), "another builder's edits, deletes among them: the same %s" % [d])
	ed._synced = ed._shared_view(ed.map)
	ed.select(7)
	ed.delete_selected()
	d = differs()
	check(d.is_empty(), "building together: a delete leaves the same %s" % [d])
	ed.undo()
	d = differs()
	check(d.is_empty(), "...undone, too %s" % [d])
	_unhost(net)
	# anything after anything
	ed.enter(_everything(40))
	seed(20261223)
	var bad := []
	var did := []
	for step in 60:
		var what: String = ["delete", "delete", "undo", "undo", "redo", "copy", "nudge", "turn", "drop"].pick_random()
		did.append(what)
		var i: int = randi() % ed.nodes.size()
		match what:
			"delete", "nudge", "copy", "drop":
				ed.select(i)
				for k in randi() % 4:
					ed.toggle_member(randi() % ed.nodes.size())
				if ed.selected < 0:
					continue
				if what == "delete":
					ed.delete_selected()
				elif what == "copy":
					ed.duplicate_selected()
				elif what == "nudge":
					ed.nudge(KEY_RIGHT, false)
				else:
					drag_to(randf() * 9.0, 3)
					ed._end_drag(randf() < 0.3)
			"turn":
				ed.set_value(i, "rot", [0.0, float(randi() % 360), 0.0])
			"undo":
				ed.undo()
			"redo":
				ed.redo()
		if step % 3 == 2:   # (several in a row, or the full drawing would hide what one leaves the next)
			d = differs()
			if not d.is_empty():
				bad.append([did.slice(-3), d.slice(0, 3)])
	check(bad.is_empty(), "sixty steps, one after another: always the same %s" % [bad.slice(0, 3)])
	disco.preview_time = -1.0
	rides.preview_time = -1.0
	hands.hold = -1.0
	ed.new_map()
