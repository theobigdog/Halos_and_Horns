# Nothing falls into a round deck (Dec 26). The physics engine looks at the first 16 corners of a flat face only: on a pond of
# ice that was one 48-cornered solid, a demon disguised as a crate or a cooler sank in, couldn't walk, couldn't change shape
# ("No room"), and the host kept moving them out and in again. flat_solids.gd cuts such solids up.
# And nothing sinks into the round steps of Cloud Nine's temple and its little sister, the shrine, the Darkhouse and the Lighthouse (Dec 30):
# they were the engine's own cylinders, which let wide flat feet in, up to the ground and through it.
#   godot --headless --fixed-fps 60 -s res://tests/test_flat_faces.gd          (-- --only=steps: only the round steps; --steps=shrine,darkhouse: only those)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const FlatSolids = preload("res://scripts/flat_solids.gd")
const Minion = preload("res://scripts/minion.gd")

# What has round steps: its rows from the middle out, [how far out, how high, how many sides it is drawn with]; how near the middle there is
# room on them; and whether other things stand on it and about its foot (pillars, rocks, a stair).
const STEPS := {
	"glory_rotunda": [[[4.6, 0.35, 72], [5.0, 0.175, 72]], 4.1, false],
	"glory_cupola": [[[2.2, 0.18, 48]], 1.3, false],
	"shrine": [[[1.2, 0.375, 24], [1.6, 0.25, 64]], 0.0, true],
	"darkhouse": [[[3.8, 0.9, 72]], 2.7, true],
	"lighthouse": [[[3.75, 0.9, 72]], 2.65, true],
}
const WIDE := ["bench", "pool_sling_red", "furniture/couch", "crate"]
# Where the shrine's old steps let them in (rare there, 1 in 1,500): [what, which way from the middle, how far, how it is turned].
const LET_IN := {"shrine": [["pool_sling_red", 4.0194, 1.9103, 5.9325], ["crate", 4.2571, 2.0150, 1.3418], ["crate", 1.8279, 1.9872, 5.1979],
	["pool_sling_red", 5.1476, 1.7750, 5.0339], ["pool_sling_red", 4.1232, 1.7747, 3.3334], ["pool_sling_red", 3.4653, 1.8339, 3.0166],
	["crate", 4.2812, 1.7311, 1.6993], ["crate", 2.7635, 1.5677, 5.8791], ["pool_sling_red", 2.1417, 1.7406, 2.9916],
	["pool_sling_red", 1.1224, 1.7643, 1.2052], ["pool_sling_red", 3.4998, 1.8424, 6.0840], ["pool_sling_red", 1.2027, 1.8291, 5.0058]]}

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
	var some := PackedStringArray()
	if not "--only=steps" in OS.get_cmdline_user_args():
		await _decks()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--steps="):
			some = a.get_slice("=", 1).split(",")
	for kind: String in STEPS:
		if some.is_empty() or kind in some:
			await _round_steps(kind, STEPS[kind][0], STEPS[kind][1], STEPS[kind][2])
	print("ALL PASSED (%d)" % passes if failures == 0 else "%d FAILED, %d passed" % [failures, passes])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _decks() -> void:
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


# ---- round steps: solid just where they are drawn, and they hold whatever is put on them or walks over them
func _round_steps(kind: String, rows: Array, least: float, things_about: bool) -> void:
	var piece := {"type": "shrine", "pos": [0, 0, 0]} if kind == "shrine" else {"type": "building", "kind": kind, "look": 0, "pos": [0, 0, 0]}
	main.load_map(MapData.clean({"size": 40, "ceiling": 30, "random_props": 0, "pieces": [piece]}))
	await frames(5)
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main.role = "demon"
	main.start_round()
	await frames(5)
	main.time_left = 100000.0
	p = main.player
	p.frozen = false
	main.rescue_off = true
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var off := []
	var far: float = rows[-1][0]
	for i in 600:
		var at := Vector2.from_angle(randf() * TAU) * randf_range(least if things_about else 0.0, far + 0.3)   # (indoors a stair goes up from it)
		var want := 0.0
		var edge := false
		for r: Array in rows:
			var share := cos(PI / r[2]) / cos(fposmod(atan2(at.x, at.y), TAU / r[2]) - PI / r[2])   # (how far out the flat lies this way)
			edge = edge or absf(at.length() - r[0] * share) < 0.002
			if want == 0.0 and at.length() < r[0] * share:
				want = r[1]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, rows[0][1] + 0.02, at.y), Vector3(at.x, -0.5, at.y), 1))   # (from under the columns' feet)
		if things_about and not hit.is_empty() and hit["position"].y > want:
			continue   # (that is one of them: how far out the floor itself goes is asked below)
		if not edge and not hit.is_empty() and absf(hit["position"].y - want) > 0.002:
			off.append("%.2v: %.3f, not %.3f" % [at, hit["position"].y, want])
	if things_about:
		for row: Array in rows:
			var wider := 0
			for i in 360:
				var way := Vector2.from_angle(randf() * TAU)
				var at: Vector2 = way * (row[0] * cos(PI / row[2]) / cos(fposmod(atan2(way.x, way.y), TAU / row[2]) - PI / row[2]) + 0.01)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, row[1] + 0.02, at.y), Vector3(at.x, -0.5, at.y), 1))
				if not hit.is_empty() and absf(hit["position"].y - row[1]) < 0.002:
					wider += 1
			if wider > 36:   # (the stair's top, and a rock or two, are as high)
				off.append("1 cm outside the flats at %.2f m there is floor at %d of 360 spots" % [row[0], wider])
	check(off.is_empty(), "%s: its floor and steps are solid just where they are drawn (%d of 600 spots off) %s" % [kind, off.size(), off.slice(0, 3)])
	await _pressed(kind, rows, least)
	for type: String in WIDE:
		var put := 0
		var sunk := []
		var out := minf(PropLib.dims(type).x, PropLib.dims(type).z) * 0.5   # (from inside the columns to where only its edge is on the step)
		var tries := 0
		while put < 24 and tries < 400:
			var i := tries
			tries += 1
			var a := randf() * TAU
			var at := Vector3(sin(a), 0, cos(a)) * randf_range(maxf(far - 0.9, least), far + out)
			var it: CharacterBody3D = p
			if i % 2 == 0:
				p.global_position = at + Vector3.UP * 18.0
				p.possessed_type = type
				p._apply_form()
				p.visual_root.rotation.y = randf() * TAU
				p.test_input = {}
				await frames(1)
			else:
				p.global_position = Vector3.UP * 18.0
				p.force_update_transform()   # (the engine must know at once, or the decoy starts inside them)
				it = Minion.new()
				it.form = type
				it.outfit = p.outfits["demon"]
				it.fall_gravity = p.gravity * p.tuning["gravity_scale"]
				main.round_root.add_child(it)
				it.rotation.y = randf() * TAU
			var solid: CollisionShape3D = p.shape_node if it == p else it._shape
			it.global_position = at + Vector3.UP
			it.force_update_transform()
			it.global_position.y = _under(solid, rows) + 0.02
			it.velocity = Vector3.ZERO
			it.force_update_transform()
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = solid.shape
			q.transform = solid.global_transform
			q.collision_mask = 3
			q.exclude = [it.get_rid()]
			if space.intersect_shape(q, 1).is_empty():   # (else it would start in a column)
				put += 1
				if it == p and i % 4 == 0:   # (every other time it sets off, in over the steps or out)
					p.rotation.y = 0.0
					p.test_input = {"dir": Vector2(-at.x, -at.z).normalized() * (1.0 if i % 8 == 0 else -1.0)}
				var worst := 0.0
				for s in 60:
					await physics_frame
					worst = maxf(worst, _under(solid, rows) - it.global_position.y)
				if worst > 0.04:   # (3.2 cm as it walks off an edge, for a moment)
					sunk.append("%s at %.2v by %.2f m" % ["player" if it == p else "decoy", at, worst])
			if it != p:
				it.free()
		check(put == 24 and sunk.is_empty(), "%s: a %s stands on its steps and doesn't sink in, a player or a decoy (%d put there, %d sank) %s" % [kind, type, put, sunk.size(), sunk.slice(0, 3)])
	p.test_input = {}


# Hundreds of spots, quickly: the engine itself pushes a wide thing down a dozen times at each.
func _pressed(kind: String, rows: Array, least: float) -> void:
	p.global_position = Vector3.UP * 18.0
	p.force_update_transform()
	var put := 0
	var sunk := []
	for type: String in WIDE:
		var it := Minion.new()
		it.form = type
		it.outfit = p.outfits["demon"]
		main.round_root.add_child(it)
		it.set_physics_process(false)
		await frames(1)
		var spots: Array = LET_IN.get(kind, []).filter(func(e: Array) -> bool: return e[0] == type)
		while spots.size() < 700:
			spots.append([type, randf() * TAU, randf_range(least, rows[-1][0] + minf(PropLib.dims(type).x, PropLib.dims(type).z) * 0.5), randf() * TAU])
		for e: Array in spots:
			it.global_transform = Transform3D(Basis(Vector3.UP, e[3]), Vector3(sin(e[1]) * e[2], 5.0, cos(e[1]) * e[2]))
			var top := _under(it._shape, rows)
			it.global_position.y = top + 0.005
			it.force_update_transform()
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = it._shape.shape
			q.transform = it._shape.global_transform
			q.collision_mask = 3
			q.exclude = [it.get_rid()]
			if top == 0.0 or not main.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				continue
			put += 1
			var push := PhysicsTestMotionParameters3D.new()
			push.motion = Vector3.DOWN * 0.02
			push.margin = it.safe_margin
			var went := PhysicsTestMotionResult3D.new()
			for i in 12:
				push.from = it.global_transform
				PhysicsServer3D.body_test_motion(it.get_rid(), push, went)
				it.global_position += went.get_travel()
				it.force_update_transform()
			if _under(it._shape, rows) - it.global_position.y > 0.03:
				sunk.append("%s at %.2v by %.2f m" % [type, it.global_position, _under(it._shape, rows) - it.global_position.y])
		it.free()
	check(put > 700 and sunk.is_empty(), "%s: pushed down on its steps at %d spots, wide things stay on top (%d sank) %s" % [kind, put, sunk.size(), sunk.slice(0, 3)])


# How high the highest step is that this box stands over (3 cm in from its edges: it may lean on a rim).
func _under(solid: CollisionShape3D, rows: Array) -> float:
	var t := solid.global_transform
	var half: Vector3 = solid.shape.size * 0.5 - Vector3.ONE * 0.03
	var mid := t.affine_inverse() * Vector3(0, t.origin.y, 0)
	var near := t * Vector3(clampf(mid.x, -half.x, half.x), 0, clampf(mid.z, -half.z, half.z))
	for r: Array in rows:
		if Vector2(near.x, near.z).length() < r[0] - 0.01:
			return r[1]
	return 0.0
