# Creative with visitors, in the menus (menu_play.gd, menu_lobby.gd, players_panel.gd, Creative's own menu in editor.gd): from the lobby back
# to building on the newest state, "Carry on", the room's code and the players while one builds, and which connection it takes.
#   godot --headless --fixed-fps 60 -s res://tests/test_menu_building.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")

var main: Node
var m
var failures := 0


# A room with nobody at the other end: who is in it is only written down.
class Room extends "res://tools/menu_view.gd".Net:
	func _client_ids() -> Array: return []


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	failures += int(not ok)


func _initialize() -> void:
	_go.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func press(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	await frames(3)


func _go() -> void:
	root.size = Vector2i(1920, 1080)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	m = main.menus
	main._offer_due = false
	main.report_offered = false
	m._shut_all()
	_clear()
	await _back_again()
	await _not_saved()
	await _taken()
	await _carry_on()
	await _the_code()
	await _players()
	await _connection()
	_clear()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


const OURS := ["Bench Hill", "Bench Hill 2", "Another one"]

func _clear() -> void:
	for n in OURS:
		for f in [file(n), file(n) + ".lock", MapData._spare(file(n))]:
			if DirAccess.dir_exists_absolute(f) or FileAccess.file_exists(f):
				DirAccess.remove_absolute(f)


func file(n: String) -> String:
	return MapData.user_path_for(n, false)


func blocks(of: Dictionary) -> int:
	return of["pieces"].filter(func(p): return p["type"] == "block").size()


# A room with these in it, on that map: opened for building, or for a game.
func room(host: bool, to_build: bool, on := "") -> Node:
	main._show_menu("", [["main", null]])
	m._shut_all()
	if on != "":
		main.load_map(MapData.load_file(on), on)
	var n := Room.new()
	n.name = "Net"
	n.main = main
	n.is_host = host
	main.net = n
	main.add_child(n)
	main.mode = "online"
	main.my_name = "Ada" if host else "Bram"
	main._room_code = "KX4PZ"
	main._to_build = to_build
	main.scoreboard_rows = []
	for i in 3:
		n.peers[i + 1] = n._new_record(["Ada", "Bram", "Cleo"][i])
		main.scoreboard_rows.append([["Ada", "Bram", "Cleo"][i], "angel", 20 + i, [], false, i == (0 if host else 1), i == 0])
	main.online_lobby(["Ada", "Bram", "Cleo"], "lobby")
	return n


func made(n: String) -> String:
	MapData.save_file(MapData.clean(MapData.empty_map(n)), file(n))
	return file(n)


# ---------------------------------------------------------------- from the lobby back to building

func _back_again() -> void:
	room(true, false)
	check(m.button("Back to building") == null and m.button("Rotation") != null, "an ordinary lobby has no way into building")
	room(false, true)
	check(m.button("Back to building") == null, "...nor has a guest's")
	var f := made("Bench Hill")
	var net := room(true, true, f)
	await frames(3)
	check(m.button("Back to building") != null and m.overflow() == "", "a room that was opened for building has %s" % m.overflow())
	check(m.stack.map(func(s): return s[0]) == ["main", "play", "create", "creative", "lobby"] and "Creative session" in m.words(), "...and its way back is by the Creative Session")
	net.start_building()
	var ed = main.editor
	check(main.building_online and ed.path == f and net.phase == "building", "building begins")
	ed.place("block", Vector3(3, 0.5, 3))
	ed.place("block", Vector3(6, 0.5, 3))
	net.build_end()
	await frames(2)
	check(m.at("lobby") and blocks(MapData.load_file(f)) == 2, "done building: the lobby, and it is saved")
	check(m.press("Back to building"), "...with the button")
	check(main.building_online and main.net == net and net.phase == "building" and net.peers.size() == 3 and ed.hosting and ed.path == f and blocks(ed.map) == 2 and not ed.dirty,
			"...which takes the same room back into the same map")
	ed.place("block", Vector3(9, 0.5, 3))
	net.build_end()
	main.load_map(MapData.empty_map("Another one"), "")   # (the host looks at another one, or a round is played on it)
	m.redraw()
	m.press("Back to building")
	check(ed.map["name"] == "Bench Hill" and ed.path == f and blocks(ed.map) == 3, "another map was picked in the lobby meanwhile: it is still the one that was built")
	net.build_end()
	var theirs := MapData.load_file(f)
	theirs["pieces"].append({"id": "x1", "type": "block", "pos": [1, 0.5, 1], "size": [1, 1, 1]})
	MapData.save_file(theirs, f)
	m.press("Back to building")
	check(ed.path == f and blocks(ed.map) == 4 and not ed.dirty, "somebody else saved it meanwhile: theirs is the newest")
	net.build_end()
	m.back()
	m.press("Close it")
	await frames(2)
	check(main.net == null and m.at("creative") and not main._to_build, "leaving the room: back on the Creative Session page")


func _not_saved() -> void:
	var f := made("Bench Hill")
	var net := room(true, true, f)
	net.start_building()
	var ed = main.editor
	ed.place("block", Vector3(3, 0.5, 3))
	DirAccess.remove_absolute(f)
	DirAccess.make_dir_absolute(f)   # (a file can't be written there now)
	main.end_building_host(true)
	check("isn't saved" in main._alert_label.text and "after this test" in main._alert_label.text and not "Back to building" in main._alert_label.text, "off to a test round, and it can't be saved: it says that one comes back")
	main.begin_building_host()
	net.phase = "building"
	check(ed.dirty and blocks(ed.map) == 1, "...and so it is")
	net.build_end()
	await frames(2)
	check("isn't saved" in main._alert_label.text and "\"Back to building\"" in main._alert_label.text and m.button("Back to building") != null, "done building, and it can't be saved: it names the button that is there")
	main.load_map(MapData.empty_map("Another one"), "")
	m.press("Back to building")
	check(main.building_online and blocks(ed.map) == 1 and ed.dirty, "...which brings back what was built, still to be saved")
	DirAccess.remove_absolute(f)
	net.build_end()
	check(blocks(MapData.load_file(main.map_path)) == 1, "...and now it can be")
	main._show_menu("", [["main", null]])
	_clear()


func lock(f: String) -> void:
	var l := FileAccess.open(f + ".lock", FileAccess.WRITE)
	l.store_string(JSON.stringify({"who": "Nora", "id": "somebody-else", "time": int(Time.get_unix_time_from_system())}))
	l.close()


func _taken() -> void:
	var f := made("Bench Hill")
	MapData.shared_dir = f.get_base_dir()   # (only a folder shared with friends has locks)
	var net := room(true, true, f)
	net.start_building()
	net.build_end()
	lock(f)
	main._alert_label.text = ""
	m.press("Back to building")
	check(not main.building_online and m.at("lobby") and main.map_path == f and "Nora" in main._alert_label.text and "Creative Session" in main._alert_label.text and not "Build together" in main._alert_label.text,
			"somebody else has the map open by now: it says who, and the lobby stays as it is")
	main._editor_map["_dirty"] = true
	m.press("Back to building")
	check(main.building_online and main.editor.path == "" and main.editor.dirty, "...with something that isn't saved: it goes on, as a map of its own")
	main.editor.dirty = false
	main._show_menu("", [["main", null]])
	var kept := MapData.load_file(f)
	kept["pieces"].append({"id": "x1", "type": "block", "pos": [1, 0.5, 1], "size": [1, 1, 1]})
	main._editor_map = kept
	main._editor_map["_path"] = f
	main._editor_map["_dirty"] = true
	main.open_editor()
	check(blocks(main.editor.map) == 1 and main.editor.path == "" and main.editor.dirty and "Nora" in main.editor.status.text, "alone it is the same: what wasn't saved is kept")
	main.editor.dirty = false
	main._show_menu("", [["main", null]])
	main._editor_map = {}
	MapData.shared_dir = ""
	_clear()


# ---------------------------------------------------------------- "Carry on"

func _carry_on() -> void:
	var f := made("Bench Hill")
	main._editor_map = {}
	var net := room(true, true, f)
	net.start_building()
	main.editor.place("block", Vector3(3, 0.5, 3))
	net.build_end()
	main._show_menu("", [["main", null], ["play", null], ["create", null], ["creative", null]])
	check(m.at("creative") and m.button("Carry on") != null and "\"Bench Hill\", as you left it." in m.words(), "after building with visitors: the page begins with carrying on")
	m.press("Start building")
	await frames(3)
	var ed = main.editor
	check(main.mode == "editor" and not main.building_online and ed.path == f and blocks(ed.map) == 1 and not ed.dirty, "...alone: what was built with them, and its file")
	ed.place("block", Vector3(6, 0.5, 3))
	ed.dirty = true
	main.leave_editor()
	m.jump(0)
	for id in ["play", "create", "creative"]:
		m.go(id)
	check(main._editor_map["_path"] == f and blocks(main._editor_map) == 2, "...left without saving: that is the newest now")
	var opened := [false]
	main._on_last_built(func(): opened[0] = main.map_path == f and blocks(main.map_data) == 2)
	check(opened[0], "...and what a room is opened on")
	main._show_menu("", [["main", null]])
	main._editor_map = {}
	_clear()


# ---------------------------------------------------------------- Creative's own menu

func words(on: Node) -> String:
	var out := []
	for c in on.find_children("*", "Control", true, false):
		if c is Label or c is Button:
			out.append(c.text)
	return "\n".join(out)


func click(on: Node, called: String) -> bool:
	for b in on.find_children("*", "Button", true, false):
		if b.text.begins_with(called):
			b.pressed.emit()
			return true
	return false


func _the_code() -> void:
	var f := made("Bench Hill")
	var net := room(true, true, f)
	main._room_code = ""
	net.start_building()
	var ed = main.editor
	await press(KEY_ESCAPE)
	check(ed.leave_asked() and "Opening a room" in words(ed._leave_room), "building with visitors, Esc: the room is on its way")
	main.online_room_code("AB3DE")
	check("AB3DE" in words(ed._leave_room) and not "Opening" in words(ed._leave_room), "...its code is there as soon as there is one")
	check(click(ed._leave_room, "Copy") and "Copied" in words(ed._leave_room), "...with Copy")
	await press(KEY_ESCAPE)
	check(not ed.leave_asked(), "...Esc shuts it")
	ed.ask_leave()
	check("AB3DE" in words(ed._leave_room), "...and it is there every time")
	main._room_code = ""
	net.way = ""
	main._public_ip = ""
	ed.ask_leave()
	check("port %d" % main._port() in words(ed._leave_room) and not "Copy" in words(ed._leave_room), "a room without one: how friends get in")
	main._public_ip = "203.0.113.7"
	ed.room_told()
	check("203.0.113.7" in words(ed._leave_room), "...with the address as soon as we know it")
	main._public_ip = ""
	main._show_menu("", [["main", null]])
	main._editor_map = {}
	main.open_editor()
	ed.ask_leave()
	check(not ed._leave_room.visible and words(ed._leave_room) == "", "alone there is no room to speak of")
	main.leave_editor()
	room(false, false)
	main.online_build_start(MapData.clean(MapData.empty_map("Bench Hill")), true)
	ed.ask_leave()
	check("KX4PZ" in words(ed._leave_room) and not "Players" in words(ed._leave_room), "a guest who builds sees the code too, and no more")
	main._show_menu("", [["main", null]])
	_clear()


func _players() -> void:
	var f := made("Bench Hill")
	var net := room(true, true, f)
	m.go("players")
	check(not "Everybody may build" in m.words() and "Lock the room" in m.words(), "the lobby's Players: nothing about building")
	m.back()
	check(m.at("lobby"), "...and back to the lobby")
	net.start_building()
	var ed = main.editor
	ed.ask_leave()
	check(click(ed._leave_room, "Players  (3)"), "building: the host's own menu has the players")
	await frames(2)
	check(m.at("players") and m.visible and not ed.ui.visible and not ed.leave_asked() and main.building_online, "...a page over Creative")
	var says: String = m.words()
	check(["Bram", "Cleo", "Kick", "Ban", "Mute", "Lock the room", "Everybody may build", "Back to building"].all(func(w): return w in says) and m.overflow() == "", "...to show somebody out, lock the door, and let them build %s" % m.overflow())
	var s: BaseButton = m.find_child("Everybodymaybuild", true, false)
	s.button_pressed = true
	check(net.guests_build and main.guests_build, "...everybody may, at once")
	s.button_pressed = false
	main.online_room_code("AB3DE")
	check("AB3DE" in m.said, "...a message is seen there as well")
	main.open_report()
	await frames(2)
	await press(KEY_ESCAPE)
	check(m.at("players"), "...one step in and one step back")
	await press(KEY_ESCAPE)
	check(m.base == "" and ed.ui.visible and ed.active() and main.building_online, "...Esc: back to building")
	main.open_players_from_editor()
	net.build_end()
	await frames(2)
	check(m.at("lobby") and not m.has_page("players") and not ed.ui.visible, "building ends under it: the lobby")
	main._show_menu("", [["main", null]])
	main._editor_map = {}
	_clear()


# ---------------------------------------------------------------- the Creative Session page

func _connection() -> void:
	main._show_menu("", [["main", null], ["play", null], ["create", null], ["creative", null]])
	main.host_direct = false
	main.menu_pages["play"].visitors = false
	m.redraw()
	check(not "Connection" in m.words(), "building alone: no connection to choose")
	main.menu_pages["play"].visitors = true
	m.redraw()
	check("Connection" in m.words() and "relay" in m.words(), "with visitors: it says which one it takes")
	check(m.press("Change") and m.windows.size() == 1, "...and lets one change it")
	var s: BaseButton = m.windows[-1]["node"].find_children("*", "BaseButton", true, false).filter(func(b): return b.toggle_mode)[0]
	s.button_pressed = false
	await frames(2)
	check(main.host_direct and m.windows.size() == 1 and "your address" in words(m._page), "...the page says so at once")
	m.press("Done")
	check(m.windows.is_empty() and m.at("creative") and m.overflow() == "", "...and is there again %s" % m.overflow())
	main.host_direct = false
	main._save_settings()
	main.menu_pages["play"].visitors = false
	m.jump(0)
