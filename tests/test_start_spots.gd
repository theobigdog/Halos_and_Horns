# Where everybody starts a round (Dec 24: start_spots.gd): up to the largest lobby each has a spot of their own, on the ground,
# inside the map, not in a wall, a piece or a prop; the old eight come first where they are free; and what the host deals out.
#   godot --headless --fixed-fps 60 -s res://tests/test_start_spots.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const MapDeal = preload("res://scripts/map_deal.gd")
const NetGame = preload("res://scripts/net_game.gd")
const Unstick = preload("res://scripts/unstick.gd")
const Bodies = preload("res://scripts/bodies.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const LOBBY := NetGame.MAX_PLAYERS + 1   # (a host and as many joined players as a LAN game takes)

var main: Node
var passes := 0
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		passes += 1
	else:
		fails += 1


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(20261224)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func load_and_wait(map: Dictionary, path := "") -> void:
	main.load_map(map, path)
	await ticks(3)


# What is wrong with a body of this team starting there? "" if nothing.
func wrong(at: Vector3, role: String) -> String:
	var space: PhysicsDirectSpaceState3D = main.get_viewport().find_world_3d().direct_space_state
	var body := Bodies.make_shape(role)
	var rel := Transform3D(Basis(), Vector3(0, body.height * 0.5, 0))
	if not main.EDGE.within(at.x, at.z, 0.35):
		return "past the edge"
	if not Unstick.fits(space, body, rel, at):
		return "in something solid"
	if Unstick.shut_in(space, body, rel, at):
		return "shut in"
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.6, 1)
	if space.intersect_ray(q).is_empty():
		return "in the air"
	for pp in main.PLACED_PROPS:
		if PropLib.TYPES.has(pp[0]) and Vector2(pp[1].x - at.x, pp[1].z - at.z).length() < PropLib.half_width(pp[0]) + body.radius \
				and pp[1].y < at.y + body.height and pp[1].y + PropLib.height(pp[0]) > at.y + 0.05:
			return "in a %s" % pp[0]
	return ""


func nearest_pair(spots: Array) -> float:
	var near := INF
	for i in spots.size():
		for j in i:
			if absf(spots[i].y - spots[j].y) < 2.0:
				near = minf(near, Vector2(spots[i].x - spots[j].x, spots[i].z - spots[j].z).length())
	return near


func look_at(what: String, role: String, room := 1.35) -> void:
	var spots: Array = []
	for i in LOBBY:
		spots.append(main.spawn_point(role, i))
	var bad := []
	for s in spots:
		var w := wrong(s, role)
		if w != "":
			bad.append("%s %s" % [s.snapped(Vector3.ONE * 0.01), w])
	check(bad.is_empty() and nearest_pair(spots) >= room, "%s, %ss: %d players, each a free spot of their own, %.2f m apart at the nearest %s" % [what, role, LOBBY, nearest_pair(spots), bad])


func _run() -> void:
	await ticks(3)
	# ---- an empty field: the old eight, just where they were, then more
	await load_and_wait(MapData.clean({"size": 40, "random_props": 0, "pieces": [{"type": "angel_spawn", "pos": [0, 0.1, -20]}, {"type": "demon_spawn", "pos": [3, 0.1, 10]}]}))
	var old := [Vector3.ZERO, Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(0, 0, 1.5), Vector3(0, 0, -1.5), Vector3(1.5, 0, 1.5), Vector3(-1.5, 0, 1.5), Vector3(1.5, 0, -1.5)]
	for role in ["angel", "demon"]:
		var base: Vector3 = main.ANGEL_SPAWN if role == "angel" else main.DEMON_SPAWN
		var same := true
		for i in 8:
			same = same and main.spawn_point(role, i).distance_to(base + old[i]) < 0.12
		check(same, "in an open field the first eight %ss start where they always have" % role)
		look_at("an open field", role)
	check(is_same(main.start_spots("demon"), main.start_spots("demon")), "worked out once for a map")

	# ---- a cluttered start: walls, a crate on one of the old eight, a portal, a pad; a wall right beside it with room behind
	var pieces := [{"type": "angel_spawn", "pos": [0, 0.1, -20]}, {"type": "demon_spawn", "pos": [0, 0.1, 0]},
			{"type": "prop", "prop": "crate", "pos": [1.5, 0, 0]}, {"type": "prop", "prop": "barrel", "pos": [0, 0, 1.5]},
			{"type": "bouncy", "pos": [-1.5, 0, 1.5]}, {"type": "portal", "pos": [-1.5, 1.2, -1.6]}]
	for i in 5:
		pieces.append({"type": "model", "model": "dungeon/wall", "pos": [i * 4.0 - 8.0, 0, -2.4]})
	await load_and_wait(MapData.clean({"size": 40, "random_props": 0, "pieces": pieces}))
	look_at("a cluttered start", "demon")
	check(main.spawn_point("demon", 0).distance_to(main.DEMON_SPAWN) < 0.12, "...the first still at the start itself")

	# ---- props dealt anew each round (map_deal.gd): thin candles round the start and barrels far off, as the map file has them; a round may
	# have it the other way round. The spots are the same in every round, so they keep clear of whatever may come to lie there.
	pieces = [{"type": "angel_spawn", "pos": [0, 0.1, -20]}, {"type": "demon_spawn", "pos": [0, 0.1, 0]}]
	var by_start := [Vector2(0.75, 0.75), Vector2(-0.75, 0.75), Vector2(0.75, -2.25), Vector2(-2.25, -0.75), Vector2(3.75, 0.75), Vector2(-0.75, 3.75)]
	for i in by_start.size():
		pieces.append({"type": "prop", "prop": "dungeon/candle", "pos": [by_start[i].x, 0, by_start[i].y], "deal": 7, "stray": 0.5})
		pieces.append({"type": "prop", "prop": "barrel", "pos": [i * 4.0 - 10.0, 0, 18], "deal": 7, "stray": 0.5})
	await load_and_wait(MapData.clean({"size": 40, "random_props": 0, "pieces": pieces}))
	look_at("a start among things dealt anew each round", "demon")
	var room_left := INF
	var barrels := 0
	for seed_value in 60:
		for pp: Array in MapDeal.of(main.PLACED_PROPS, seed_value):
			barrels += int(pp[0] == "barrel" and pp[1].z < 6.0)
			for s: Vector3 in main.start_spots("demon"):
				room_left = minf(room_left, Vector2(pp[1].x - s.x, pp[1].z - s.z).length() - PropLib.half_width(pp[0]) - Bodies.BODY_RADIUS * Bodies.scale_for("demon"))
	check(barrels > 60 and room_left >= 0.099, "...and in 60 rounds (%d barrels round the start) nothing dealt comes closer to a start than 0.1 m: %.2f m" % [barrels, room_left])

	# ---- a start walled in all round: a small room with no way out. Nobody outside it, and still no two in one spot
	var wall := func(x: float, z: float, turn: float) -> Dictionary: return {"type": "model", "model": "dungeon/wall", "pos": [x, 0, z], "rot": [0, turn, 0]}
	pieces = [{"type": "angel_spawn", "pos": [0, 0.1, -20]}, {"type": "demon_spawn", "pos": [0, 0.1, 0]}]
	for k in 3:
		pieces += [wall.call(k * 3.0 - 3.0, -4.5, 0.0), wall.call(k * 3.0 - 3.0, 4.5, 0.0), wall.call(-4.5, k * 3.0 - 3.0, 90.0), wall.call(4.5, k * 3.0 - 3.0, 90.0)]
	await load_and_wait(MapData.clean({"size": 40, "random_props": 0, "pieces": pieces}))
	var room := []
	for i in LOBBY:
		room.append(main.spawn_point("demon", i))
	check(nearest_pair(room) >= 0.7 and room.all(func(s: Vector3) -> bool: return absf(s.x) < 4.5 and absf(s.z) < 4.5), "a room 9 m wide: all %d inside it, %.2f m apart %s" % [LOBBY, nearest_pair(room), room.map(func(s: Vector3) -> Vector3: return s.snapped(Vector3.ONE * 0.1))])

	# ---- a start inside something solid, by the edge, hung in the air
	await load_and_wait(MapData.clean({"size": 40, "random_props": 0, "pieces": [{"type": "angel_spawn", "pos": [39.9, 0.1, 39.9]}, {"type": "demon_spawn", "pos": [0, 6.0, 0]}]}))
	look_at("a start in the corner of the map", "angel")
	look_at("a start 6 m up in the air", "demon")

	# ---- the largest bodies the rules allow
	GameRules.current = GameRules.current.merged({"angel_size": 1.4, "demon_size": 1.6}, true) if GameRules.current is Dictionary else GameRules.current
	look_at("the largest angels there can be", "angel")
	GameRules.current = main.active_rules()

	# ---- two of the maps that come with the game (the others: test_builtin_maps.gd), with a round's random props
	for path: String in MapData.BUILT_IN.filter(func(p: String) -> bool: return "playground" in p or "undercroft" in p):
		await load_and_wait(MapData.load_file(path), path)
		for role in ["angel", "demon"]:
			look_at(path.get_file(), role, 0.7)
		for seed_value in [1, 22, 333]:
			var roles := []
			for i in LOBBY:
				roles.append("angel" if i < 6 else "demon")
			var dealt: Array = main.round_starts(roles, seed_value)
			main._reset_round_props(seed_value)
			var inside := []
			for i in LOBBY:
				var wide := Bodies.BODY_RADIUS * Bodies.scale_for(roles[i])
				for prop in main.props:
					var off: Vector3 = prop.global_position - dealt[i]
					if Vector2(off.x, off.z).length() < PropLib.half_width(prop.get_meta("prop_type")) + wide - 0.02 and absf(off.y) < 1.0:
						inside.append(prop.get_meta("prop_type"))
			check(nearest_pair(dealt) >= 0.7 and inside.is_empty(), "%s, seed %d: a full lobby is dealt %d different spots, none in a prop %s" % [path.get_file(), seed_value, LOBBY, inside])

	print("%d passed, %d failed" % [passes, fails])
	print("ALL PASSED" if fails == 0 else "FAILED")
	quit(1 if fails > 0 else 0)
