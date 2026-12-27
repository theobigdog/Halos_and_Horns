# The cast-iron lamp posts and the backyard fire pits (Dec 22; street_lamps.gd, firepit.gd): what a map keeps of them, one
# light a post however many lanterns, on at dusk; a fire that burns, is out, or follows the map's own dusk, turned over by a
# power link, hurting nobody; and nobody caught in either.
#   godot --headless --fixed-fps 60 -s res://tests/test_yard.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Firepit = preload("res://scripts/firepit.gd")
const Looks = preload("res://scripts/building_looks.gd")
const Lamp = preload("res://scripts/lamp.gd")
const Dim = preload("res://scripts/light_dim.gd")
const PowerLinks = preload("res://scripts/power_links.gd")
const Menus = preload("res://scripts/creative_menus.gd")

const POSTS := ["lamp_post_1", "lamp_post_2", "lamp_post_3", "lamp_post_5"]
const PITS := ["firepit_stone", "firepit_paver", "firepit_bowl"]

var main: Node
var player: Node
var failures := 0


# A demon's fire as main._check_burning sees one.
class HellStub extends Node3D:
	var radius := 1.5
	func is_lit() -> bool:
		return true
	func burns(_feet: Vector3) -> bool:
		return true


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261222)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func piece(kind: String, at: Array, more := {}) -> Dictionary:
	var p := {"type": "building", "kind": kind, "pos": at}
	p.merge(more)
	return p


func start(pieces: Array, time: String, role := "demon") -> void:
	main.load_map(MapData.clean({"size": 60, "time": time, "pieces": pieces}))
	main.role = role
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	await frames(3)


func pits() -> Array:
	return main.world_root.find_children("*", "Node3D", true, false).filter(func(n): return n is Firepit.Pit)


func pit_at(x: float) -> Node3D:
	for n: Node3D in pits():
		if absf(n.global_position.x - x) < 0.1:
			return n
	return null


func lamp_lights() -> Array:
	return main.world_root.find_children("*", "Node3D", true, false).filter(func(n): return n is Lamp and n.light != null).map(func(n): return n.light)


# Walks at a spot from outside, jumping all the way, then has to be able to walk off again.
func gets_off(at: Vector3, from: Vector2) -> bool:
	player.unpossess()
	player.test_input = {}
	player.rotation = Vector3.ZERO
	player.pivot.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	player.global_position = at + Vector3(from.x, 0.05, from.y) * 1.6
	await frames(8)
	player.test_input = {"dir": -from, "jump": true}
	await frames(70)
	player.test_input = {}
	await frames(20)
	for turn in 4:
		var there: Vector3 = player.global_position
		player.test_input = {"dir": Vector2.from_angle(turn * PI * 0.5), "jump": true}
		await frames(80)
		player.test_input = {}
		if Vector2(player.global_position.x - there.x, player.global_position.z - there.z).length() > 1.5:
			return true
	return false


func _run() -> void:
	await frames(5)
	# ---- the lists and the map ----
	var bad := []
	for kind: String in POSTS + PITS:
		var n := Looks.names(kind).size()
		if not HB.KINDS.has(kind) or n != (5 if kind in POSTS else 3) or not Menus.FAMILIES.has("building:" + kind):
			bad.append(kind)
		for look in n:
			var m: Dictionary = MapData.clean({"size": 40, "pieces": [piece(kind, [0, 0, 0], {"look": look, "bright": 3})]})
			if int(m["pieces"][0].get("look", 0)) != look or m["pieces"][0].has("bright") != (kind in POSTS):
				bad.append("%s look %d: %s" % [kind, look, m["pieces"][0]])
	check(bad.is_empty(), "four posts of five looks (they take Brightness) and three pits of three, kept by a map %s" % [bad])
	check(POSTS.all(func(k): return Dim.takes({"type": "building", "kind": k}) and PowerLinks.what_switches({"type": "building", "kind": k}) == "on / off")
			and PITS.all(func(k): return PowerLinks.what_switches({"type": "building", "kind": k}) == "burns / goes out"), "the posts dim, and a link switches posts and pits")
	var fires := []
	for f in ["", "out", "dusk", "junk", 3, null]:
		fires.append(MapData.clean({"size": 40, "pieces": [piece("firepit_stone", [0, 0, 0], {"fire": f})]})["pieces"][0].get("fire", "-"))
	check(fires == ["-", "out", "dusk", "-", "-", "-"], "a pit's fire is kept when it is out or dusk to dawn, left out otherwise %s" % [fires])
	check(not MapData.clean({"size": 40, "pieces": [piece("fountain", [0, 0, 0], {"fire": "out"})]})["pieces"][0].has("fire"), "...and only on a pit")

	# ---- one light a post ----
	var many := []
	for kind: String in POSTS:
		for look in 5:
			var n := HB.make(kind, look)
			var ls := n.find_children("*", "Light3D", true, false)
			if ls.size() != 2 or ls.any(func(l): return l.shadow_enabled):
				many.append("%s %d: %d" % [kind, look, ls.size()])
			n.free()
	check(many.is_empty(), "every post has one light and its own soft fill, no shadow, however many lanterns %s" % [many])

	# ---- day, dusk and night, by the map's own time ----
	var yard := []
	for i in POSTS.size():
		yard.append(piece(POSTS[i], [i * 4 - 14, 0, -8]))
	yard.append_array([piece("firepit_stone", [-6, 0, 6]), piece("firepit_paver", [0, 0, 6], {"fire": "out"}), piece("firepit_bowl", [6, 0, 6], {"fire": "dusk"}),
			piece("firepit_stone", [12, 0, 6], {"fire": "dusk", "power": 1}), piece("power_plate_modern", [14, 0, 14], {"power": 1})])
	var seen := {}
	for time in ["day", "dusk", "night"]:
		await start(yard, time)
		await frames(130)
		seen[time] = [lamp_lights().map(func(l): return l.light_energy > 0.5), [-6.0, 0.0, 6.0].map(func(x): return pit_at(x).burning() and pit_at(x).light.visible and pit_at(x).flames.visible)]
	check(seen["day"] == [[false, false, false, false], [true, false, false]], "by day: no post lit, only the pit left burning burns %s" % [seen["day"]])
	check(seen["dusk"] == [[true, true, true, true], [true, false, true]] and seen["night"] == seen["dusk"], "from dusk: every post lit, the dusk-to-dawn pit too, the one that is out stays out %s" % [seen])
	# (a clock-driven day passes: the same number the lamps read)
	Lamp.darkness = 0.0
	var dusk := pit_at(6.0)
	dusk._process(0.5)
	var half: float = dusk.level
	for i in 10:
		dusk._process(0.5)
	check(half > 0.0 and half < 1.0 and dusk.level == 0.0 and not dusk.light.visible and not dusk.flames.visible, "at dawn it dies down, then is out (%.2f)" % half)
	main.graphics.set_time_of_day("night")
	await frames(130)
	check(dusk.level == 1.0 and dusk.light.visible, "...and catches again as it gets dark")

	# ---- a power link ----
	var wired := pit_at(12.0)
	var plate: Node3D = PowerLinks.all_triggers()[0]
	var was: bool = wired.burning()
	PowerLinks.host_fire(plate)
	await frames(3)
	var turned: bool = wired.burning()
	PowerLinks.host_fire(plate)
	await frames(3)
	check(was and not turned and wired.burning(), "a plate puts the linked pit out, and lights it again")

	# ---- nobody is hurt, nobody is stuck ----
	var stuck := []
	for x in [-6.0, 0.0, 6.0]:
		for from in [Vector2(1, 0), Vector2(0, 1), Vector2(-0.7, -0.7)]:
			if not await gets_off(Vector3(x, 0, 6), from):
				stuck.append([x, from, player.global_position])
	for i in POSTS.size():
		if not await gets_off(Vector3(i * 4 - 14, 0, -8), Vector2(0, 1)):
			stuck.append([POSTS[i], player.global_position])
	check(stuck.is_empty(), "hopping onto a pit's rim and its logs, or round a post, one walks off again %s" % [stuck])
	# (fire slows an angel and burns her blessings: main.gd _check_burning)
	await start(yard, "night", "angel")
	var burnt := []
	for x in [-6.0, 6.0]:
		player.global_position = Vector3(x, pit_at(x).get_node("Body").global_position.y + 0.6, 6)
		player.velocity = Vector3.ZERO
		player.burning = 0.0
		for i in 60:
			await physics_frame
			if player.burning > 0.0:
				burnt.append([x, player.global_position])
				break
	check(pit_at(-6.0).burning() and pit_at(6.0).burning() and burnt.is_empty(), "an angel standing in a burning pit isn't burnt %s" % [burnt])
	var hell := HellStub.new()
	main.add_child(hell)
	hell.global_position = player.global_position
	main.fires[999] = hell
	await frames(5)
	check(player.burning > 0.0, "...as she is by a demon's fire in the same spot")
	main.fires.erase(999)
	hell.queue_free()

	# ---- Creative ----
	main.open_editor()
	await frames(5)
	var ed = main.editor
	var pit: int = ed.place("building:firepit_stone", Vector3(6, 0, 6))
	ed.select(pit)
	await frames(2)
	var row: bool = ed._rows["fire"].visible
	ed._fire_pick.item_selected.emit(2)
	await frames(3)
	check(row and ed.piece(pit).get("fire") == "dusk" and ed._fire_pick.selected == 2, "Creative's Fire row sets it to dusk to dawn (%s)" % [ed.piece(pit)])
	ed._fire_pick.item_selected.emit(0)
	await frames(3)
	check(not ed.piece(pit).has("fire"), "...and back to burning, which a map doesn't store")
	ed.select(ed.place("building:lamp_post_3", Vector3(-6, 0, 6)))
	await frames(2)
	check(not ed._rows["fire"].visible and ed._rows["bright"].visible, "a lamp post has Brightness and no Fire row")
	for want in ["building:lamp_post_3", "building:firepit_bowl"]:
		var at: Array = ed._palette_buttons.filter(func(e): return e[4] == want)
		check(at.size() == 2, "%s is in two places of the palette (%d)" % [want, at.size()])

	print("FAILURES: %d" % failures if failures else "ALL PASS")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures else 0)
