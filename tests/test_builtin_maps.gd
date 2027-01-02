# The maps that come with the game (MapData.BUILT_IN): the Playground, the Lava Swamp and the Ash Island. Each is there
# and whole, is listed, can be picked in the lobby (Practice plays the one picked last), plays a practice round from
# both sides, and opens in Creative, where saving makes a copy and leaves the original alone. And each has a shrine, in the
# open, that both sides can walk to and use: so does any other map file packed with the game (a player's own map needs none).
#   godot --headless --fixed-fps 60 -s res://tests/test_builtin_maps.gd
# (Online, a joiner getting them from the host: tests/test_maps.sh)
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const InItsPlace = preload("res://tests/in_its_place.gd")
const MapData = preload("res://scripts/map_data.gd")
const MapFx = preload("res://scripts/map_fx.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const NetGame = preload("res://scripts/net_game.gd")

var main: Node
var fails := 0
var passes := 0


# The game's maps that carry their maker's name, as he wants it (the rest are "by the game").
const BY := {"battleground_polished.json": "theobigdog"}


func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
	else:
		fails += 1
	print(("PASS  " if ok else "FAIL  ") + what)


func _initialize() -> void:
	_go.call_deferred()


func ticks(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame


func _go() -> void:
	_files()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.world_root == null or main.player == null or main.menus == null or not main._settings_loaded:
		await process_frame
	await ticks(5)
	check(main.map_path == MapData.BUILT_IN[0], "the game starts on the Playground")
	var last_was = main._settings.get_value("maps", "last", "")
	for path: String in MapData.BUILT_IN:
		await _play(path)
	main._settings.set_value("maps", "last", "res://maps/not_there_any_more.json")
	check(main._remembered_map() == MapData.BUILT_IN[0], "a remembered map that is gone falls back to the Playground")
	main._settings.set_value("maps", "last", last_was)
	for path: String in MapData.BUILT_IN:
		await _build(path)
	print("%d passed, %d failed" % [passes, fails])
	print("ALL PASSED" if fails == 0 else "FAILED")
	quit(1 if fails > 0 else 0)


# The files themselves: all there, nothing in them that the game throws away, and packed into the game.
func _files() -> void:
	check(MapData.BUILT_IN[0] == "res://maps/playground.json", "the Playground is first: the small map the game starts on and falls back to")
	var names := {}
	for path: String in MapData.BUILT_IN:
		var raw = JSON.parse_string(MapData.read_text(path))
		var m := MapData.load_file(path)
		var file := path.get_file()
		check(typeof(raw) == TYPE_DICTIONARY and not m.is_empty(), "%s loads" % file)
		if typeof(raw) != TYPE_DICTIONARY or m.is_empty():
			continue
		names[m["name"]] = true
		check(m["pieces"].size() == raw["pieces"].size() and m.get("outline", []).size() == raw.get("outline", []).size(),
				"...all %d pieces of it, and its outline if it has one" % raw["pieces"].size())
		check(MapData.clean(m) == m, "...the same however often it is checked")
		if BY.has(file):
			check(m["author"] == BY[file] and str(m.get("saved_by", "")) in ["", BY[file]], "...by %s, and nobody else's name in it" % BY[file])
		else:
			check(m["author"] == "Halos & Horns" and str(m.get("saved_by", "")) == "", "...by the game, no player's name in it")
		check(MapData.too_big(m["size"]) == "", "...and not too big (%d m across)" % roundi(m["size"] * 2.0))
		var starts: Array = m["pieces"].map(func(p): return p["type"])
		check(starts.has("angel_spawn") and starts.has("demon_spawn"), "...with a start for each side")
		var packed: Array = NetGame.pack_map(MapData.to_text(m))
		check(packed[1].size() < 200000 and NetGame.unpack_map(packed) == MapData.to_text(m), "...small enough to send to a joiner in one go (%d KB)" % (packed[1].size() / 1024))
	var shipped := _map_files("res://maps")
	check(MapData.BUILT_IN.all(func(p: String) -> bool: return p in shipped), "(all of them are among the %d map files packed with the game)" % shipped.size())
	for path: String in shipped:
		var n: int = MapData.load_file(path).get("pieces", []).filter(func(p: Dictionary) -> bool: return p["type"] == "shrine").size()
		check(n == 1, "%s has its shrine, as every map that comes with the game must (%d)" % [path.trim_prefix("res://maps/"), n])
	var peeps := 0
	var in_the_air := []
	for path: String in shipped:
		var pieces: Array = MapData.load_file(path).get("pieces", [])
		for p: Dictionary in pieces:
			if p["type"] == "effect" and int(MapFx.KINDS[p["kind"]]["mode"]) == 10:
				peeps += 1
				if not _in_a_hedge(p, pieces):
					in_the_air.append("%s at %s of %s" % [p["kind"], p["pos"], path.get_file()])
	check(peeps > 0 and in_the_air.is_empty(), "the eyes, wings and halos that peep out now and then (%d placed) do it out of the side of a hedge %s" % [peeps, in_the_air])
	var wrong: Array = Array(MapData.BUILT_IN).filter(func(p): return MapData.NAMES.get(p) != JSON.parse_string(MapData.read_text(p)).get("name"))
	check(wrong.is_empty() and MapData.NAMES.size() == MapData.BUILT_IN.size(), "the table of names says what the files say %s" % [wrong])
	check(names.size() == MapData.BUILT_IN.size(), "each has a name of its own: %s" % ", ".join(PackedStringArray(names.keys())))
	var listed: Array = MapData.list_maps().filter(func(e): return e["built_in"]).map(func(e): return e["path"])
	check(listed == Array(MapData.BUILT_IN), "all of them are listed, in order")
	var ex := ConfigFile.new()
	var presets := 0
	if ex.load("res://export_presets.cfg") == OK:
		while ex.has_section("preset.%d" % presets):
			var takes := str(ex.get_value("preset.%d" % presets, "include_filter", "")).split(",")
			check(Array(takes).map(func(s): return s.strip_edges()).has("maps/*.json"), "the %s build packs the maps" % ex.get_value("preset.%d" % presets, "name", "?"))
			presets += 1
	check(presets >= 2, "(both builds were looked at)")


# (Dec 26: a pair of eyes hung in the gap between two of Restless Acre's hedges.) Everywhere it can show one, is there a hedge right behind it?
func _in_a_hedge(p: Dictionary, pieces: Array) -> bool:
	if not MapFx.flat(p):
		return false
	var d: Dictionary = MapFx.KINDS[p["kind"]]
	var big := float(p.get("scale", 1.0))
	var from := Transform3D(Basis.from_euler(MapData.vec(p.get("rot", [0, 0, 0])) * PI / 180.0), MapData.vec(p["pos"]))
	var half := float(d["size"]) * 0.5
	for h: Dictionary in pieces:
		if h["type"] != "ground" or not "hedge" in str(GroundBlock.KINDS.keys()[int(h.get("look", 0))]):
			continue
		var size := MapData.vec(h["size"])
		var to := Transform3D(Basis.from_euler(MapData.vec(h.get("rot", [0, 0, 0])) * PI / 180.0), MapData.vec(h["pos"])).affine_inverse()
		var behind := true
		for c: Vector2 in [Vector2(-1, 0.15), Vector2(1, 0.15), Vector2(-1, 1), Vector2(1, 1)]:
			# (a hand's breadth into the leaves from there)
			var at := to * (from * Vector3(c.x * (float(d["radius"]) * big + half), c.y * float(d["height"]) * big + (half * 0.6 if c.y == 1.0 else -half * 0.6), -0.2))
			behind = behind and absf(at.x) <= size.x * 0.5 and absf(at.z) <= size.z * 0.5 and at.y >= 0.0 and at.y <= size.y
		if behind:
			return true
	return false


# The building scripts that have been read so far (hollow_buildings.gd reads each when something of it is first asked for: that belongs in the
# loading, for a big one takes half a second. Dec 25: every angel's hunt began with the darkhouse's, on maps without one).
var _parts := PackedStringArray()
func _read_already() -> Array:
	if _parts.is_empty():
		for m in RegEx.create_from_string("= load\\(\"(res://scripts/[a-z0-9_]+\\.gd)\"\\)").search_all(FileAccess.get_file_as_string("res://scripts/hollow_buildings.gd")):
			_parts.append(m.get_string(1))
		check(_parts.size() > 60, "(%d building scripts to watch)" % _parts.size())
	return Array(_parts).filter(func(f: String) -> bool: return ResourceLoader.has_cached(f))


# The day care's three metal bouncies (two of them asked for on Dec 25): on the floor, in nobody's way, and nothing over them.
func _pads() -> void:
	var pads: Array = main.map_data["pieces"].filter(func(p): return p["type"] == "bouncy")
	check(pads.size() == 3 and pads.all(func(p): return int(p.get("look", 0)) == 5 and p.get("locked", false)), "......three metal bouncies, all locked")
	var pl: Node3D = main.player
	if pl.possessed_type != "":
		pl.unpossess()
	var space: PhysicsDirectSpaceState3D = main.get_viewport().find_world_3d().direct_space_state
	for p in pads:
		var at: Vector3 = load("res://scripts/map_data.gd").vec(p["pos"])
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = CylinderShape3D.new()
		q.shape.radius = 0.9
		q.shape.height = 12.6
		q.transform = Transform3D(Basis(), at + Vector3.UP * (0.45 + 6.3))
		q.exclude = [pl.get_rid()]
		var over := space.intersect_shape(q, 4).map(func(h): return str(h["collider"].name))
		var props_by: Array = main.map_data["pieces"].filter(func(o): return o["type"] == "prop" and Vector2(o["pos"][0] - at.x, o["pos"][2] - at.z).length() < 1.2)
		var starts := ["angel", "demon"].map(func(s): return Vector2(main.spawn_point(s, 0).x - at.x, main.spawn_point(s, 0).z - at.z).length())
		pl.velocity = Vector3.ZERO
		pl.global_position = at + Vector3.UP * 1.0
		var high := 0.0
		for i in 110:
			await physics_frame
			high = maxf(high, pl.global_position.y)
		check(over.is_empty() and props_by.is_empty() and starts.min() > 5.0 and high > 10.0, "......the one at %s: clear to the ceiling %s, no prop on it, %.0f m from the nearest start, and it flings one %.1f m up" % [at.snapped(Vector3.ONE * 0.1), over, starts.min(), high])


# Every map file in there, in folders of its own as well.
func _map_files(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "json":
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_map_files(dir.path_join(d)))
	return out


# Picked, then a practice round from each side.
func _play(path: String) -> void:
	var title := str(MapData.load_file(path)["name"])
	check(MapData.list_maps().any(func(e): return e["path"] == path and e["name"] == title), "%s: in the list the realm map shows" % title)
	main._remember_map(path)   # (main.pick_map does these two: test_realm_map.gd)
	main.change_map(path)
	await ticks(3)
	check(main.map_path == path and main.map_data["name"] == title, "...picking it loads it")
	check(main._remembered_map() == path, "...and the game remembers it")
	var out := []
	for p in main.map_data["pieces"]:
		if p["type"] in ["prop", "shrine", "angel_spawn", "demon_spawn"] and not main.EDGE.within(p["pos"][0], p["pos"][2], 0.0):
			out.append(p["type"])
	check(out.is_empty(), "...nothing to hide as, and no start, past its edge (%s)" % [out])
	if path.get_file() == "restless_acre.json":
		await ticks(3)
		_wall_on_the_edge()
	var doors := _doors()
	check(doors[1].is_empty(), "...none of its %d doors is walled up (E would be offered there, and nothing would come of it) %s" % [doors[0], doors[1]])
	await _shrine()
	_old_box(path)
	for side in ["angel", "demon"]:
		main.role = side
		main.start_practice()
		await ticks(180)   # (an angel comes down out of the sky first: arrivals.gd)
		var pl: Node3D = main.player
		check(main.mode == "practice" and main.map_path == path and main.state == main.State.HUNTING, "...a practice round starts as %s, the hunt on at once" % side)
		check(pl.is_on_floor() and not main.lost_at(pl.global_position) and Vector2(pl.global_position.x, pl.global_position.z).distance_to(
				Vector2(main.spawn_point(side, 0).x, main.spawn_point(side, 0).z)) < 0.5, "......standing at the start (%s)" % pl.global_position.snapped(Vector3.ONE * 0.01))
		# (a full lobby: a host and as many joined players as there may be)
		var taken := []
		var bad := []
		var space: PhysicsDirectSpaceState3D = main.get_viewport().find_world_3d().direct_space_state
		var body: CapsuleShape3D = load("res://scripts/bodies.gd").make_shape(side)
		for i in NetGame.MAX_PLAYERS + 1:
			var s: Vector3 = main.spawn_point(side, i)
			if not main.EDGE.within(s.x, s.z, 0.4) or taken.any(func(t: Vector3) -> bool: return t.distance_to(s) < 0.7) \
					or not load("res://scripts/unstick.gd").fits(space, body, Transform3D(Basis(), Vector3(0, body.height * 0.5, 0)), s):
				bad.append(s.snapped(Vector3.ONE * 0.01))
			taken.append(s)
		check(bad.is_empty(), "......%d can start there, each in a clear spot of their own inside the map %s" % [NetGame.MAX_PLAYERS + 1, bad])
		var lost := 0
		var live := 0
		for prop in main.props:
			if is_instance_valid(prop):
				live += 1
				lost += int(main.lost_at(prop.global_position))
		check(live >= 40 and lost == 0, "......%d props to hide as, none lost (%d)" % [live, lost])
		_pillars_clear("with a round's props dealt")
		var bots: Array = main.round_root.get_children().filter(func(n): return n.has_signal("caught"))
		if side == "angel":
			var hidden := 0
			for b in bots:
				var at_b: Vector3 = b.global_position
				hidden += int(b.position != Vector3.ZERO and main.EDGE.within(at_b.x, at_b.z, 0.3) and not main.lost_at(at_b))
			check(bots.size() == main.BOT_COUNT and hidden == bots.size(), "......%d test demons, %d of them found somewhere to hide" % [bots.size(), hidden])
			if doors[0] > 0:   # (before _take_over has moved every prop)
				var met: Array = await _swing()
				check(met.is_empty(), "......its doors swing open and shut with none of the map's props in their way %s" % [met])
		if side == "demon":
			await _take_over()
		var read := _read_already()
		main._start_hunting()   # (again: it began as the round did, before anybody could look what is read)
		await ticks(3)
		check(main.state == main.State.HUNTING, "......the hunt begins")
		if side == "demon" and path.get_file() == "day_care.json":
			await _pads()
		await ticks(30)
		var late := _read_already().filter(func(f: String) -> bool: return not f in read)
		check(late.is_empty(), "......no building's script is read as it does, which stands the game still %s" % [late])
		await _use_shrine(side)
		if side == "angel":
			for b in bots:
				b.take_hit(100000, pl)
			await ticks(3)
		else:
			main.time_left = 0.01
			await ticks(3)
		check(main.state == main.State.ENDED, "......and the round ends")
	main._show_menu("")
	await ticks(2)
	check(main.map_path == path, "...back at the menu it is still the map Practice will play")


# (A ray a hair, 0.0000001 m, off a grid line of the land falls through between two of its triangles: Lava Swamp's shrine at z 0 had
# "no floor" beside it. So the rays down go 7 mm off.)
const SEAM := Vector3(0.007, 0, 0.007)


# The map's shrine stands on the floor, in the open, with nothing in it, and there is a way to it from both starts.
func _shrine() -> void:
	var at: Vector3 = main.SHRINE_POS
	check(main.shrine != null and main.EDGE.within(at.x, at.z, 1.75), "...its shrine is there, inside the map (%s)" % at.snapped(Vector3.ONE * 0.1))
	if main.shrine == null:
		return
	await ticks(2)
	var space: PhysicsDirectSpaceState3D = main.get_viewport().find_world_3d().direct_space_state
	var own: Array[RID] = []
	for b: Node in main.shrine.find_children("*", "CollisionObject3D", true, false):
		own.append(b.get_rid())
	var off := []
	for i in 13:   # (its middle, its rim, and where one stands round it)
		var q := at + (Vector3.ZERO if i == 0 else Vector3(1.6 if i < 7 else 2.2, 0, 0).rotated(Vector3.UP, TAU * i / 6.0)) + SEAM
		var ray := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 2.9, q + Vector3.DOWN * 2.0, 1, own)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or absf(hit["position"].y - at.y) > 0.12:
			off.append([q.snapped(Vector3.ONE * 0.1), "no floor" if hit.is_empty() else "%.2f m off" % (hit["position"].y - at.y)])
	check(off.is_empty(), "......on level floor, 2.9 m clear over it and all round %s" % [off if not off.is_empty() else ""])
	var near: Array = main.map_data["pieces"].filter(func(p: Dictionary) -> bool: return p["type"] == "prop" and MapData.vec(p["pos"]).distance_to(at) < 2.0)
	check(near.is_empty(), "......none of the map's props stands in it %s" % [near.map(func(p: Dictionary) -> String: return p["prop"]) if not near.is_empty() else ""])
	_pillars_clear("as the map loads")
	var walk := _walk_from(at, space)
	for side in ["angel", "demon"]:
		var s: Vector3 = main.spawn_point(side, 0)
		check(walk.any(func(w: Vector3) -> bool: return Vector2(w.x - s.x, w.z - s.z).length() < 0.7 and absf(w.y - s.y) < 1.0), "......there is a way to it from the %ss' start" % side)


# The old box on a rack of Lost & Found (lost_racks.gd): one in all the maps, a part of its rack and as solid, its label in plain sight of whoever
# walks by, and nothing to be or to take lies in it or in front of it.
func _old_box(path: String) -> void:
	const Racks := preload("res://scripts/lost_racks.gd")
	var racks: Array = main.map_data["pieces"].filter(func(p: Dictionary) -> bool: return p.get("kind", "") == "lf_rack" and int(p.get("look", 0)) == Racks.BOXED)
	if path.get_file() != "lost_and_found.json":
		if not racks.is_empty():
			check(false, "...the old box stands in Lost & Found and nowhere else")
		return
	check(racks.size() == 1 and racks[0].get("locked", false), "...one of its racks, locked, has the old box on it (%d)" % racks.size())
	if racks.size() != 1:
		return
	var to := Transform3D(Basis.from_euler(MapData.vec(racks[0].get("rot", [0, 0, 0])) * PI / 180.0), MapData.vec(racks[0]["pos"]))
	var at: Vector3 = Racks.box_at(Racks.RACK.x * MapData.vec(racks[0].get("size", [1, 1, 1])).x)
	var box := AABB(at - Vector3(Racks.BOX.x * 0.5, 0, Racks.BOX.z * 0.5), Racks.BOX)
	var space: PhysicsDirectSpaceState3D = main.get_viewport().find_world_3d().direct_space_state
	var label := Vector3(at.x, at.y + 0.17, box.position.z)
	var hidden := []
	for far: float in [1.5, 3.0, 5.0]:   # (from the floor before it, at the eyes of a demon, of an angel, and of the camera behind one)
		for high: float in [1.0, 1.6, 2.3]:
			for aside: float in [-1.0, 0.0, 1.0]:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(to * Vector3(at.x + aside, high, box.position.z - far), to * (label + Vector3.BACK * 0.02), 1))
				if hit.is_empty() or not hit["collider"] is StaticBody3D or (to.affine_inverse() * (hit["position"] as Vector3)).distance_to(label) > 0.05:
					hidden.append([far, high, aside])
	check(hidden.is_empty(), "......its label is in plain sight from the floor before it, 1.5 to 5 m off %s" % [hidden])
	var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(to * (at + Vector3.UP * 0.9), to * at, 1))
	check(not top.is_empty() and absf(top["position"].y - (to * at).y - Racks.BOX.y) < 0.01, "......and it is solid: one stands on its lid")
	var by: Array = main.map_data["pieces"].filter(func(p: Dictionary) -> bool: return p["type"] == "prop" and box.grow(0.3).has_point(to.affine_inverse() * MapData.vec(p["pos"])))
	check(by.is_empty(), "......none of the map's props lies in it or right beside it %s" % [by.map(func(p: Dictionary) -> String: return p["prop"])])


# (Dec 27: its pillars are solid.) Nothing stands in one of them.
func _pillars_clear(when: String) -> void:
	if main.shrine != null:
		var there: Array = load("res://tests/test_shrine_pillars.gd").standing_in(main.shrine)
		check(there.is_empty(), "......nothing stands in the shrine's pillars %s %s" % [when, there if not there.is_empty() else ""])


# Every spot an angel can get to from there, 0.6 m apart: up what one can jump on (1 m), through doors (E).
func _walk_from(at: Vector3, space: PhysicsDirectSpaceState3D) -> Array:
	const STEP := 0.6
	var skip: Array[RID] = []
	for leaf: Node in main.world_root.find_children("Leaf*", "StaticBody3D", true, false):
		skip.append(leaf.get_rid())
	var ask := PhysicsShapeQueryParameters3D.new()
	var body: CapsuleShape3D = load("res://scripts/bodies.gd").make_shape("angel")
	body.radius *= 0.94
	ask.shape = body
	ask.collision_mask = 1
	ask.exclude = skip
	var been := {Vector3i.ZERO: true}
	var open := [[Vector2i.ZERO, at.y + 0.25]]
	var out := [at]
	# (Dec 27: out between the shrine's pillars, 1.75 m apart, this grid has no spot that fits; test_shrine_pillars.gd walks everybody through there.
	# So it goes on from the four spots 2.4 m out, those with floor and room.)
	for d: Vector2i in [Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4)]:
		var from := at + Vector3(d.x * STEP, 0, d.y * STEP) + SEAM
		var floor_there := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.05, from + Vector3.DOWN * 1.05, 1, skip))
		if floor_there.is_empty() or floor_there["normal"].y < 0.6:
			continue
		var y: float = floor_there["position"].y
		ask.transform = Transform3D(Basis(), Vector3(from.x, y + 0.09 + body.height * 0.5, from.z))
		if space.intersect_shape(ask, 1).is_empty():
			been[Vector3i(d.x, roundi(y * 2.0), d.y)] = true
			open.append([d, y])
			out.append(Vector3(from.x, y, from.z))
	var n := 0
	while n < open.size():
		var here: Array = open[n]
		n += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var c: Vector2i = here[0] + d
			var x := at.x + c.x * STEP + SEAM.x
			var z := at.z + c.y * STEP + SEAM.z
			if not main.EDGE.within(x, z, 0.1):
				continue
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x, here[1] + 1.05, z), Vector3(x, here[1] - 1.05, z), 1, skip)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit["normal"].y < 0.6:
				continue
			var y: float = hit["position"].y
			var key := Vector3i(c.x, roundi(y * 2.0), c.y)
			if been.has(key):
				continue
			been[key] = true
			ask.transform = Transform3D(Basis(), Vector3(x, y + 0.09 + body.height * 0.5, z))
			if space.intersect_shape(ask, 1).is_empty():
				open.append([c, y])
				out.append(Vector3(x, y, z))
	return out


# In the hunt: standing on it, G opens it; from the start it doesn't.
func _use_shrine(side: String) -> void:
	if main.shrine == null:
		return
	var pl: Node3D = main.player
	if pl.possessed_type != "":
		pl.unpossess()
	var was := pl.global_position
	pl.teleport_to(main.spawn_point(side, 0))
	await ticks(2)
	main._try_open_shrine()
	var early: bool = main.shrine_panel.visible
	main._close_shrine()
	pl.teleport_to(main.SHRINE_POS + Vector3(0, 0.3, 1.0))
	await ticks(20)
	main._try_open_shrine()
	check(main.shrine_panel.visible and not early and pl.is_on_floor(), "......at its shrine %s can swap skills (and not at the start)" % ("an angel" if side == "angel" else "a demon"))
	main._close_shrine()
	pl.teleport_to(was)
	await ticks(2)


# [how many doors open on E, where those are whose leaf hangs inside something solid when it is shut]
func _doors() -> Array:
	var walled := []
	var doors: Array = main.world_root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.is_in_group("door"))
	for d: Node3D in doors.filter(func(n: Node) -> bool: return n.name != "Fold"):   # (an umbrella folds into itself: the next one in the road, whose rim it touches, doesn't stop it)
		var q := PhysicsShapeQueryParameters3D.new()
		q.collision_mask = 1
		q.shape = BoxShape3D.new()
		var own: Node = d   # (the wall it hangs in, which its hinge side touches)
		while own.get_parent() != main.world_root:
			own = own.get_parent()
		var skip: Array[RID] = []
		for b: Node in own.find_children("*", "CollisionObject3D", true, false) + [own]:
			if b is CollisionObject3D:
				skip.append(b.get_rid())
		q.exclude = skip
		for l: Array in d.leaves:
			q.shape.size = (l[3] as Vector3) * 1.8   # (nine tenths of it: a leaf may touch its frame)
			q.transform = (l[0] as Node3D).global_transform * Transform3D(Basis(), l[2])
			if not d.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				walled.append(d.global_position.snapped(Vector3.ONE * 0.1))
	return [doors.size(), walled]


# What stands in the way of the map's doors: they swing through it (Dec 26; before that a cell door jammed on a bed), which looks wrong
# where the map itself put it there. [[the door, what it met]] (A test demon hiding there is not the map's doing.)
func _swing() -> Array:
	var out := []
	var looked := 0
	var doors := get_nodes_in_group("door").filter(func(n: Node) -> bool: return main.world_root.is_ancestor_of(n))
	for to in [true, false]:
		for d in doors:
			d.set_open(to)
		for i in 240:
			await ticks(1)
			for d in doors:
				if not d.has_method("_prop_shapes") or i % 3 != 0 or out.any(func(o: Array) -> bool: return o[0] == d):
					continue
				looked += 1
				for w: Array in d._prop_shapes():
					if w[2].has_meta("prop_type") and d.leaves.any(func(l: Array) -> bool: return d._into((l[0] as Node3D).global_transform, l[2], l[3], w[0], w[1]) > d.GRAZES):
						out.append([d, w[2].get_meta("prop_type")])
						break
			if not doors.any(func(d: Node) -> bool: return d.is_moving()):
				break
	if not doors.is_empty() and looked == 0:
		return [["no door was looked at"]]
	return out.map(func(o: Array) -> Array: return [o[0].global_position.snapped(Vector3.ONE * 0.1), o[1]])


# A demon in the place of a prop that was put on the map stays where it stood. (One standing against a ledge put them half
# a metre under the floor, where the host took them for a cheater: Dec 22. One whose roof is in a tree line's leaves hopped 27 cm
# aside, or 21 down into the ground, by the luck of which of the two the engine felt first: Dec 26.)
func _take_over() -> void:
	var n := 0
	var wrong := []
	var walled := []
	var places: Array = main.map_data["pieces"].filter(func(p): return p["type"] == "prop").map(func(p): return [p["prop"], MapData.vec(p["pos"])])
	if main._laid_out != main.PLACED_PROPS:   # (a map that deals its things anew each round: where this round has them, map_deal.gd)
		places = main._laid_out.map(func(e): return [e[0], e[1]])
	for place in places:
		var want: Vector3 = place[1]
		var prop: Node3D = _riding(want)
		var rode := prop != null
		for q in main.props if not rode else []:
			if is_instance_valid(q) and q.is_in_group("prop") and q.global_position.distance_to(want) < 0.5 and (prop == null or q.global_position.distance_to(want) < prop.global_position.distance_to(want)):
				prop = q
		if prop == null:
			wrong.append("%s at %s: not there" % [place[0], want])
			continue
		if prop.get_meta("no_copy", false) or PropLib.is_fixed(str(prop.get_meta("prop_type"))):
			continue   # (a fixed one may hang in the air)
		var at := prop.global_position
		main.time_left = main.HUNT_TIME   # (five steps a prop: on a big map the round would end in here)
		if _walled_in(prop):
			walled.append("%s at %s" % [prop.get_meta("prop_type"), at.snapped(Vector3.ONE * 0.1)])
		main.player.teleport_to(at + Vector3(0, 3.0, 0))
		InItsPlace.put(main, prop.get_meta("prop_index"))
		await ticks(4)
		var off: Vector3 = main.player.global_position - at
		n += 1
		# (falling already: what it lay on was taken over before it; what rides goes on riding meanwhile)
		if main.player.possessed_type == "" or off.y < -0.1 or off.length() > 0.6 or (not rode and off.y > -0.01 and off.length() > 0.02):
			wrong.append("%s at %s: off by %s" % [prop.get_meta("prop_type"), at.snapped(Vector3.ONE * 0.1), off.snapped(Vector3.ONE * 0.01)])
		main.player.teleport_to(at + Vector3(0, 3.0, 0))   # (out of it, before it is solid again)
		InItsPlace.back(main, prop.get_meta("prop_index"))
		await ticks(1)
	main.player.teleport_to(main.spawn_point("demon", 0))
	check(walled.is_empty(), "......none of them stands in a stone or a wall %s" % [walled if not walled.is_empty() else ""])
	check(wrong.is_empty(), "......a demon who is one of the %d loose props put there stays where it stood %s" % [n, wrong if not wrong.is_empty() else ""])


# Goods that were put on a belt have gone round with it since: the one put there, wherever it is now. Null for a place no ride goes through.
func _riding(want: Vector3) -> Node3D:
	for ride in get_nodes_in_group("rides"):
		if ride.can_process() and ride.path != null and ride.path.part_at(ride._frame.global_transform.affine_inverse() * want, 0.0) != -2:
			for i in mini(main.PLACED_PROPS.size(), main.props.size()):
				if main.PLACED_PROPS[i][1].distance_to(want) < 0.01 and is_instance_valid(main.props[i]):
					return main.props[i]
	return null


# Is its middle in something solid? (A chest inside a stone ledge: nobody could see it, and a demon who took it
# over was in the rock too, or thrown out of it under the floor.)
func _walled_in(prop: Node3D) -> bool:
	for c in prop.get_children():
		if c is CollisionShape3D and c.shape is BoxShape3D:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = BoxShape3D.new()
			q.shape.size = c.shape.size * 0.5
			q.transform = c.global_transform.translated(Vector3.UP * 0.1)   # (over a paving's edge)
			q.exclude = [prop.get_rid()]
			for hit in prop.get_world_3d().direct_space_state.intersect_shape(q, 16):
				var on: CollisionObject3D = hit["collider"]
				var solid := on.shape_owner_get_shape(on.shape_find_owner(hit["shape"]), 0)
				# (not the land and other skins with no inside: a thin prop on a slope crosses those)
				# (nor what lay on it: taken over before it, that is a fading shell by now and no longer in the group)
				if not on.is_in_group("prop") and not on.has_meta("prop_index") and not (solid is ConcavePolygonShape3D or solid is HeightMapShape3D):
					return true
	return false


# Creative opens it, and saving (or an autosave) goes in the player's own folder.
func _build(path: String) -> void:
	var before := FileAccess.get_md5(path)
	var m := MapData.load_file(path)
	var title := str(m["name"])
	check(not MapData.is_saveable(path), "%s: can't be saved over" % title)
	var mine := MapData.user_path_for(title)
	DirAccess.remove_absolute(mine)
	if not (main.editor and main.editor.active()):
		main.open_editor()
		await ticks(2)
	var ed = main.editor
	ed._refresh_open_list()
	check(path in ed.open_listed(true).map(func(e): return e[1]) and not path in ed.open_listed().map(func(e): return e[1]), "...in Creative's list, behind \"Built-ins\"")
	for how in ["save", "autosave"]:
		check(ed.open(path) and ed.path == "" and ed.map["pieces"].size() == m["pieces"].size(), "...Creative opens it as a map with no file yet")
		check(main.EDGE.shaped() == m.has("outline"), "...with its own edge")
		ed.map["pieces"].append({"type": "prop", "prop": "crate", "pos": [1.0, 3.0, 1.0], "rot": [0.0, 0.0, 0.0]})
		ed.dirty = true
		check(ed.save() if how == "save" else ed.autosave(), "...%s works" % how)
		check(ed.path == mine and MapData.load_file(mine)["pieces"].size() == m["pieces"].size() + 1 and MapData.load_file(mine).get("outline", []) == m.get("outline", []),
				"......into the player's own maps folder")
		check(FileAccess.get_md5(path) == before, "......and the original is untouched")
		if how == "save":
			var called: Array = MapData.list_maps().filter(func(e): return e["path"] in [path, mine]).map(func(e): return e["name"])
			check(called.size() == 2 and called[0] == title and called[1] != title, "......the two can be told apart (%s)" % ", ".join(PackedStringArray(called)))
		DirAccess.remove_absolute(mine)
		await ticks(1)


# Restless Acre's stone wall stands on the map's edge all the way round (Ted, Dec 25: there was a strip one could walk in between the two): what
# stops a player, the stones they see and the map's own invisible wall are one line, and at the gate nobody gets past the leaves.
func _wall_on_the_edge() -> void:
	var space: PhysicsDirectSpaceState3D = main.get_viewport().find_world_3d().direct_space_state
	var line: float = main.MAP_HALF + main.EDGE.FACE
	var stones := []   # the drawn walls and gate: [triangles, the way into them]
	for body: Node in main.world_root.find_children("Body", "StaticBody3D", true, false):
		var piece := body.get_parent() as Node3D
		if piece == null or maxf(absf(piece.global_position.x), absf(piece.global_position.z)) < main.MAP_HALF - 1.0 or maxf(absf(piece.global_position.x), absf(piece.global_position.z)) > main.MAP_HALF + 2.0:
			continue
		for mi: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null and mi.mesh.get_aabb().size.y > 1.0:
				stones.append([mi.mesh.generate_triangle_mesh(), mi.global_transform.affine_inverse()])
	var gaps := []       # the solid wall is not on the line
	var unseen := []     # the stones are not where the solid is
	var behind := []     # something small fits between the wall and the edge
	var felt := 0
	var ball := SphereShape3D.new()
	ball.radius = 0.1
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.collision_mask = 1
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var along := side.cross(Vector3.UP)
		for i in range(-128, 129):
			var a := i * 0.25
			for y: float in [0.6, 1.2, 1.8, 2.4]:
				var from := side * (line - 0.45) + along * a + Vector3(0, y, 0)
				var spot := (side * line + along * a + Vector3(0, y, 0)).snapped(Vector3.ONE * 0.01)
				# room for something small right against the edge, with the wall between it and the map?
				ask.transform = Transform3D(Basis(), side * (line - 0.12) + along * a + Vector3(0, y, 0))
				if space.intersect_shape(ask, 1).is_empty() and not space.intersect_ray(PhysicsRayQueryParameters3D.create(ask.transform.origin, ask.transform.origin - side * 1.6, 1)).is_empty():
					behind.append(spot)
				if side == Vector3.BACK and absf(a) < 1.7:   # (the gate: its piers stand a little proud of the wall)
					continue
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + side * 1.2, 1))
				felt += 1
				if hit.is_empty() or hit["collider"].name == &"MapWall" or absf((hit["position"] as Vector3).dot(side) - line) > 0.05:
					gaps.append(spot)
				var seen := INF
				for s: Array in stones:
					var h: Dictionary = (s[0] as TriangleMesh).intersect_ray(s[1] * from, (s[1] as Transform3D).basis * side)
					if not h.is_empty():
						seen = minf(seen, ((s[1] as Transform3D).affine_inverse() * (h["position"] as Vector3)).dot(side))
				if absf(seen - line) > 0.06:
					unseen.append(spot)
	var slits := []      # daylight between the gate's posts and the wall
	for i in range(62, 95):
		for a: float in [i * 0.02, i * -0.02]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(a, 0.8, line - 1.0), Vector3(a, 0.8, line + 1.0), 1))
			if hit.is_empty() or hit["collider"].name == &"MapWall":
				slits.append(snappedf(a, 0.01))
	check(slits.is_empty(), "...no slit beside its gate %s" % [slits])
	check(felt > 4000 and gaps.is_empty(), "...its wall is solid right at the edge, all the way round: %d of %d spots are not %s" % [gaps.size(), felt, gaps.slice(0, 4)])
	check(unseen.is_empty(), "......and so are the stones one sees: %d are not %s" % [unseen.size(), unseen.slice(0, 4)])
	check(behind.is_empty(), "......nothing fits behind it, nor behind the gate: %d spots %s" % [behind.size(), behind.slice(0, 4)])
