# Nothing falls into a round deck (Dec 26). The physics engine looks at the first 16 corners of a flat face only: on a pond of
# ice that was one 48-cornered solid, a demon disguised as a crate or a cooler sank in, couldn't walk, couldn't change shape
# ("No room"), and the host kept moving them out and in again. flat_solids.gd cuts such solids up.
#   godot --headless --fixed-fps 60 -s res://tests/test_flat_faces.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const FlatSolids = preload("res://scripts/flat_solids.gd")

var main: Node
var p
var failures := 0
var passes := 0
var nope := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if cond:
		passes += 1
	else:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	seed(26)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


# How many corners the busiest flat face of anything in it has.
func busiest(n: Node) -> int:
	var most := 0
	for cs in n.find_children("*", "CollisionShape3D", true, false) + ([n] if n is CollisionShape3D else []):
		if cs.shape is ConvexPolygonShape3D:
			most = maxi(most, FlatSolids.worst(cs.shape.points, cs.shape.get_meta("flat_cuts", []))[0])
	return most


func _run() -> void:
	await frames(3)
	# ---- the cutting itself: the same body, in parts that are few-cornered enough
	var disc := PackedVector3Array()
	for i in 48:
		for y: float in [-0.1, 0.1]:
			disc.append(Vector3(cos(TAU * i / 48.0) * 4.0, y, sin(TAU * i / 48.0) * 3.0))
	var cut: Array = FlatSolids.parts(disc)
	var in_all := 0
	var wrong := 0
	var planes := cut.map(func(s: ConvexPolygonShape3D) -> PackedVector2Array:
		var flat := PackedVector2Array()
		for q in s.points:
			flat.append(Vector2(q.x, q.z))
		return Geometry2D.convex_hull(flat))
	for i in 2000:
		var at := Vector2(randf_range(-4.4, 4.4), randf_range(-3.4, 3.4))
		var ring := PackedVector2Array()
		for k in 48:
			ring.append(Vector2(cos(TAU * k / 48.0) * 4.0, sin(TAU * k / 48.0) * 3.0))
		var now := planes.any(func(pl: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, pl))
		in_all += int(now)
		wrong += int(now != Geometry2D.is_point_in_polygon(at, ring))
	check(cut.size() in [4, 5, 6, 7, 8] and cut.all(func(s: ConvexPolygonShape3D) -> bool: return FlatSolids.worst(s.points, s.get_meta("flat_cuts"))[0] <= FlatSolids.MOST) and in_all > 500 and wrong <= 2,
			"a 48-cornered deck comes to %d parts that cover the same ground (%d of 2000 spots differ)" % [cut.size(), wrong])
	check(FlatSolids.parts(PackedVector3Array([Vector3.ZERO, Vector3.ONE, Vector3.RIGHT, Vector3.UP])).is_empty(), "...and a simple one is left alone")
	# ---- no building or thing on a map has such a face (each kind once: its looks share the solids)
	var bad := []
	var looked := 0
	for kind: String in HB.KINDS:
		var n: Node = HB.make(kind, 0)
		var most := busiest(n)
		looked += 1
		if most > FlatSolids.TOO_MANY:
			bad.append("%s (%d)" % [kind, most])
		n.free()
		if looked % 20 == 0:
			await process_frame
	check(looked > 200 and bad.is_empty(), "%d kinds of building: no flat face with more than %d corners %s" % [looked, FlatSolids.TOO_MANY, bad])
	for piece: Dictionary in [{"type": "ice", "size": [21.6, 0.06, 15.6], "oval": true}, {"type": "ice", "size": [8, 0.06, 6], "round": 100}, {"type": "ice", "size": [4, 0.06, 4]}]:
		var n: Node = main.make_ice(piece)
		check(busiest(n) <= FlatSolids.TOO_MANY, "ice %s: %d corners at most" % [piece, busiest(n)])
		n.free()

	# ---- on the pond, as a demon: into something with a flat foot, off for a walk, and back
	main.load_map(MapData.load_file("res://maps/snowed_in.json"))
	await frames(5)
	main.start_practice()
	await frames(5)
	main.role = "demon"
	main.start_round()
	await frames(10)
	main.time_left = 100000.0
	p = main.player
	main.rescue_off = true
	p.no_room.connect(func() -> void: nope += 1)
	for at: Vector3 in [Vector3(-2.6, 0.3, -4.2), Vector3(3, 0.3, -3), Vector3(-6, 0.3, 2)]:
		await _changes(at, ["beach_cooler", "crate", "barrel", "bench", "dungeon/plate"], "on the ice")
	print("ALL PASSED (%d)" % passes if failures == 0 else "%d FAILED, %d passed" % [failures, passes])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _changes(at: Vector3, types: Array, where: String) -> void:
	p.unpossess()
	p.test_input = {}
	p.global_position = at
	p.velocity = Vector3.ZERO
	await frames(50)
	var floor_y: float = p.global_position.y
	for type: String in types:
		nope = 0
		p.force_possess(type)
		await frames(20)
		var sunk: float = floor_y - p.global_position.y
		var went := 0.0
		for way: Vector2 in [Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0)]:   # (there are benches, and other things, in the way)
			if went < 0.5:
				p.velocity = Vector3.ZERO
				var from: Vector3 = p.global_position
				p.test_input = {"dir": way}
				await frames(50)
				p.test_input = {}
				went = from.distance_to(p.global_position)
		await frames(20)
		p.unpossess()
		await frames(5)
		check(p.possessed_type == "" and nope == 0 and absf(sunk) < 0.02 and went > 0.5,
				"%s %s: a demon turns into a %s (%.3f m into it), walks %.1f m and turns back" % [where, Vector2(at.x, at.z), type, sunk, went])
		if p.possessed_type != "":
			p.possessed_type = ""
			p._apply_form()
		p.global_position = at
		p.velocity = Vector3.ZERO
		await frames(15)
