# How heavy a map may be with others in it (scripts/map_cost.gd), and what a host's map is held to before it is read
# (net_game.unpack_map). One computer, no network: messages are handed over as they would arrive (as in test_cheaters.gd).
#   godot --headless --fixed-fps 60 -s res://tests/test_map_cost.gd
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const MapData = preload("res://scripts/map_data.gd")
const MapCost = preload("res://scripts/map_cost.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const Models = preload("res://scripts/models.gd")

const TILE := "dungeon/floor_tile_small"
const MANY_PARTS := 60   # a building of more parts than this is a dear one

var main: Node
var net: Node
var wire
var failures := 0


class Host extends NetGame:
	var clock := 1000.0
	func now() -> float:
		return clock


class Wire extends MultiplayerAPIExtension:
	var sender := 0
	var sent := []
	func _rpc(peer: int, _object: Object, method: StringName, args: Array) -> Error:
		sent.append([peer, str(method), args])
		return OK
	func _get_remote_sender_id() -> int:
		return sender
	func _get_unique_id() -> int:
		return 1


# As much of a guest's game as the host's map needs.
class Guest extends Node:
	class Ed extends RefCounted:
		var map := {}
		var shared := 0
		func index_of(id: String) -> int:
			for i in map["pieces"].size():
				if map["pieces"][i].get("id", "") == id:
					return i
			return -1
		func load_shared(m: Dictionary) -> void:
			map = m
			shared += 1
		func apply_remote(ops: Array, check := Callable()) -> void:
			for said in ops:
				var op = check.call(said) if check.is_valid() else said
				if op == null or op.is_empty():
					continue
				var i := index_of(op.get("id", ""))
				if op["o"] == "del" and i >= 0:
					map["pieces"].remove_at(i)
				elif op["o"] == "put" and i >= 0:
					map["pieces"][i] = op["p"]
				elif op["o"] == "put":
					map["pieces"].append(op["p"])
				elif op["o"] == "set":
					map[op["k"]] = op["v"]
	var editor := Ed.new()
	var map_data := {"pieces": []}
	var map_path := ""
	var took := []
	var told := ""
	func map_pending() -> bool:
		return false
	func take_map(m: Dictionary, _text: String, _then: Callable) -> void:
		took.append(m)
	func online_build_start(m: Dictionary, _allowed: bool) -> void:
		took.append(m)
	func online_disconnected(why: String) -> void:
		told = why


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	seed(20261228)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await physics_frame
	_ours()
	_dear()
	_text()
	_guest()
	_together()
	await _picking()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func _tiles(n: int, more := {}) -> Array:
	return range(n).map(func(i): return {"type": "model", "model": TILE, "id": "t%d" % i, "pos": [0, i * 2.0, 0], "repeat": 40, "repeat2": 40}.merged(more))


func _map(pieces: Array) -> Dictionary:
	return MapData.clean({"size": 40, "pieces": pieces})


# ---------------------------------------------------------------- the sum

func _ours() -> void:
	var most := 0.0
	var dearest := ""
	var known := []
	for path: String in MapData.BUILT_IN:
		var c := MapCost.of(MapData.load_file(path))
		known.append("%s %d" % [path.get_file().get_basename(), c])
		if c > most:
			most = c
			dearest = path.get_file()
	print("       ", ", ".join(known))
	check(most > 1000.0 and most * 2.0 < MapCost.MOST, "every map of ours is well under what a map may be: the dearest is %s, %d of %d" % [dearest, most, MapCost.MOST])
	check(not MapCost.too_heavy(_map(_tiles(13))) and MapCost.too_heavy(_map(_tiles(14))), "13 floors of 1,600 tiles are fine, 14 aren't")
	check(MapCost.too_heavy(_map(_tiles(7, {"color": "#aa3030"}))), "...7 of them tinted aren't: each tile is a copy of its own then")
	check(MapCost.too_heavy(_map(_tiles(5000))), "...nor are 5,000 of them")
	var chapels := func(n: int) -> Dictionary: return _map(range(n).map(func(i): return {"type": "building", "kind": "chapel", "pos": [i % 40, 0, i / 40]}))
	check(not MapCost.too_heavy(chapels.call(500)) and MapCost.too_heavy(chapels.call(700)), "500 chapels are fine, 700 aren't")
	check(not MapCost.too_heavy(_map(range(4990).map(func(i): return {"type": "block", "pos": [i % 70, 0, i / 70]}))), "...as many plain blocks as fit in a map are")
	var row := "01".repeat(200)
	var lawns := range(8).map(func(i): return {"type": "ground", "pos": [0, i, 0], "size": [200, 0.3, 200], "cells": "/".join(range(400).map(func(_j): return row))})
	check(MapCost.too_heavy(_map(lawns)) and not MapCost.too_heavy(_map(lawns.slice(0, 1))), "one lawn of 200 m cut into 160,000 squares is fine, eight aren't")


# The table of dear pieces: all of them exist, and no new building of many parts is missing.
func _dear() -> void:
	var gone: Array = MapCost.DEAR.keys().filter(func(k): return not HollowBuildings.KINDS.has(k) and not Models.has(k))
	check(gone.is_empty(), "every dear piece is one there is %s" % [gone])
	var missing := []
	for kind: String in HollowBuildings.KINDS:
		if MapCost.DEAR.has(kind):
			continue
		var n := HollowBuildings.make(kind)
		var parts := n.find_children("*", "", true, false).size()
		if parts > MANY_PARTS:
			missing.append("%s (%d parts)" % [kind, parts])
		n.free()
	check(missing.is_empty(), "no building of more than %d parts is missing from map_cost.gd's DEAR %s" % [MANY_PARTS, missing])


# ---------------------------------------------------------------- the bytes

func _packed(raw: PackedByteArray) -> Array:
	return [raw.size(), raw.compress(FileAccess.COMPRESSION_ZSTD)]


func _text() -> void:
	var words := "Zoë's café · 天国 · 🙂 plain"
	check(NetGame.unpack_map(NetGame.pack_map(words)) == words, "a map's text comes out as it went in, in any language")
	var good: String = MapData.to_text(MapData.load_file("res://maps/last_resort.json"))
	var t := Time.get_ticks_msec()
	check(NetGame.unpack_map(NetGame.pack_map(good)) == good, "...our biggest map too (%d KB, %d ms)" % [good.length() / 1024, Time.get_ticks_msec() - t])
	var broken := {"a lone tail": [0x80], "a start with no tail": [0xC3], "a start and a letter": [0xE2, 0x41, 0x41], "too long a way to say it": [0xC0, 0xAF], "...in three": [0xE0, 0x80, 0xAF],
			"half a pair": [0xED, 0xA0, 0x80], "past the last sign": [0xF4, 0x90, 0x80, 0x80], "no byte of text": [0xFF], "nothing": [0]}
	var let_in := []
	for what: String in broken:
		for before in [0, 5, 8, 13]:   # (wherever it stands among the plain letters)
			var raw := "x".repeat(before).to_ascii_buffer() + PackedByteArray(broken[what])
			if NetGame.is_text(raw) or NetGame.is_text(raw + "yyyyyyyyyyyy".to_ascii_buffer()):
				let_in.append(what)
	check(let_in.is_empty(), "bytes that aren't text are told apart before they are read %s" % [let_in])
	var bad := PackedByteArray()
	bad.resize(MapData.MAX_BYTES)
	bad.fill(0xE2)
	t = Time.get_ticks_msec()
	check(NetGame.unpack_map(_packed(bad)) == "" and Time.get_ticks_msec() - t < 500, "2 MB of them: refused at once (%d ms)" % (Time.get_ticks_msec() - t))
	bad.resize(MapData.MAX_BYTES + 1)
	bad.fill(0x20)
	check(NetGame.unpack_map(_packed(bad)) == "" and NetGame.unpack_map(_packed(bad.slice(1))).length() == MapData.MAX_BYTES, "nothing bigger than a map file may be is unpacked")
	bad.fill(0xE2)
	for i in range(0, bad.size() - 2, 3):
		bad[i + 1] = 0x82
		bad[i + 2] = 0xAC
	t = Time.get_ticks_msec()
	check(NetGame.is_text(bad.slice(0, bad.size() / 3 * 3)) and Time.get_ticks_msec() - t < 4000, "2 MB of nothing but foreign letters is text (%d ms)" % (Time.get_ticks_msec() - t))


# ---------------------------------------------------------------- a guest

func _guest() -> void:
	var game := Guest.new()
	var there := NetGame.new()
	there.main = game
	var light := NetGame.pack_map(MapData.to_text(_map(_tiles(2))))
	var heavy := NetGame.pack_map(MapData.to_text(_map(_tiles(400))))
	check(heavy[1].size() < 20000, "(a map of 640,000 tiles is %d bytes on its way)" % heavy[1].size())
	for how: String in ["s_map", "s_build_start", "s_build_map"]:
		game.took.clear()
		game.editor.shared = 0
		game.told = ""
		var args := [heavy] if how != "s_build_start" else [heavy, true]
		there.callv(how, args)
		check(game.took.is_empty() and game.editor.shared == 0 and game.told == MapCost.TOO_HEAVY, "%s with too heavy a map: none of it is built, and the menu says why" % how)
		game.told = ""
		args[0] = light
		there.callv(how, args)
		check(game.took.size() + game.editor.shared == 1 and game.told == "", "...with an ordinary one: as ever")
	# Build together: the host's edits, one after the other
	game.editor.map = _map(_tiles(12))
	game.told = ""
	there.s_build_ops(JSON.stringify([{"o": "put", "id": "a", "p": {"id": "a", "type": "block", "pos": [1, 0, 1]}}, {"o": "del", "id": "t0"}, {"o": "set", "k": "random_props", "v": 40}]))
	check(game.told == "" and game.editor.index_of("a") >= 0 and game.editor.index_of("t0") < 0 and game.editor.map["random_props"] == 40, "the host's edits are made")
	var before: int = game.editor.map["pieces"].size()
	there.s_build_ops(JSON.stringify(range(100, 500).map(func(i): return {"o": "put", "id": "t%d" % i, "p": {"id": "t%d" % i, "type": "model", "model": TILE, "pos": [0, i, 0], "repeat": 40, "repeat2": 40}})))
	check(game.told == MapCost.TOO_HEAVY and game.editor.map["pieces"].size() <= before + 2, "...till the map gets too heavy: we leave, and hardly any of it was built (%d more)" % (game.editor.map["pieces"].size() - before))
	there.free()
	game.free()


# ---------------------------------------------------------------- Build together, at the host

func _together() -> void:
	main.load_map(_map(_tiles(2) + [{"type": "block", "id": "box", "pos": [3, 0, 3]}]))
	net = Host.new()
	net.main = main
	net.is_host = true
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	main.net = net
	main.mode = "online"
	wire = Wire.new()
	set_multiplayer(wire, net.get_path())
	for id in [1, 2]:
		net.peers[id] = net._new_record("P%d" % id)
	net.guests_build = true
	net.start_building()
	var ed = main.editor
	var says := func(ops: Array) -> void:
		net.clock += 2.0
		wire.sender = 2
		wire.sent.clear()
		net.c_build_ops(JSON.stringify(ops))
	var floor_of := func(id: String, pos := 0.0) -> Dictionary:
		return {"o": "put", "id": id, "p": {"id": id, "type": "model", "model": TILE, "pos": [pos, 4, 0], "repeat": 40, "repeat2": 40}}
	var made := func() -> int: return ed.map["pieces"].filter(func(p): return p["type"] == "model").size()
	says.call(range(8).map(func(i): return floor_of.call("a%d" % i)))
	check(made.call() == 10, "a guest lays 8 floors of 1,600 tiles: fine (%d there)" % made.call())
	says.call(range(20).map(func(i): return floor_of.call("b%d" % i)))
	check(made.call() == 13 and not MapCost.too_heavy(ed.map), "...20 more in one message: only those that fit (%d there)" % made.call())
	check(wire.sent.any(func(m): return m[1] == "s_build_ops" and m[0] == 2 and "\"o\":\"del\"" in m[2][0] and "b19" in m[2][0]), "...and their game is told to take the others away again")
	says.call([floor_of.call("c0")])
	check(made.call() == 13, "...nor one more in a message of its own")
	says.call([floor_of.call("a0", 5.0), {"o": "put", "id": "box", "p": {"id": "box", "type": "block", "pos": [9, 0, 3]}}])
	check(ed.map["pieces"][ed.index_of("a0")]["pos"][0] == 5.0 and ed.map["pieces"][ed.index_of("box")]["pos"][0] == 9.0, "moving what is there is fine")
	says.call([{"o": "del", "id": "a1"}, floor_of.call("c1")])
	check(ed.index_of("a1") < 0 and ed.index_of("c1") >= 0, "...and so is one floor for another")
	check(ed._piece_room(1, [{"type": "block"}]) and not ed._piece_room(1, [floor_of.call("d0")["p"]]) and "heavy" in ed.status.text,
			"the host's own Creative says so before it is too heavy: \"%s\"" % ed.status.text)
	ed._clip = range(40).map(func(i): return {"type": "building", "kind": "chapel", "pos": [i * 9.0, 0.0, 40.0], "rot": 0.0})
	var were: int = ed.map["pieces"].size()
	check(ed._put_copy(Vector3(0, 0, 40)) == -1 and ed.map["pieces"].size() == were, "...and a group of 40 chapels isn't put down: each counts for what it is")
	ed._clip = []
	main._show_menu("")


# ---------------------------------------------------------------- the map a host plays

func _picking() -> void:
	DirAccess.make_dir_recursive_absolute(MapData.USER_DIR)
	var at := MapData.USER_DIR.path_join("too_heavy_test.json")
	var light := MapData.USER_DIR.path_join("light_test.json")
	MapData.save_file(_map(_tiles(20)).merged({"name": "Too heavy"}, true), at)
	MapData.save_file(_map(_tiles(1)).merged({"name": "Light"}, true), light)
	main.load_map(_map([]))
	net = Host.new()
	net.main = main
	net.is_host = true
	root.add_child(net)
	net.set_process(false)
	net.set_physics_process(false)
	main.net = net
	set_multiplayer(Wire.new(), net.get_path())
	net.peers[1] = net._new_record("P1")
	main.mode = "online"
	main.change_map(light)
	await process_frame
	check(main.map_path == light, "a host picks a map of their own")
	var went := [false]
	main.change_map(at, func(): went[0] = true)
	await process_frame
	check(main.map_path == light and went[0], "...one that is too heavy: the one they are on stays")
	main.load_map(MapData.load_file(at), at)
	main._no_heavy_map()
	for i in 3:
		await process_frame
	check(main.map_path == MapData.BUILT_IN[0], "hosting begins with one behind the menu: it is the Playground instead")
	main.net = null
	main.mode = "menu"
	net.queue_free()
	main.change_map(at)
	await process_frame
	check(main.map_path == at, "on your own any map will do")
	for f in [at, light]:
		DirAccess.remove_absolute(f)
