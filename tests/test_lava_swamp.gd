# The lava swamp (Ted, Dec 22; lava_swamp.gd, swamp_pieces.gd, terrain.gd's "swamp" land): the scenery (looks only, how much of it, its lava
# shader's changes to the hellscape's still taking), the land (nobody can get under the lava), every piece in every look on Low and High, and the
# great stump: walk in by both ways, and places in it to hide from both. And the title screen's lawn stays off the maps (ground_mix.gd).
#   godot --headless -s res://tests/test_lava_swamp.gd
extends SceneTree

const Backdrop = preload("res://scripts/backdrop.gd")
const MapData = preload("res://scripts/map_data.gd")
const Swamp = preload("res://scripts/lava_swamp.gd")
const Pieces = preload("res://scripts/swamp_pieces.gd")
const Field = preload("res://scripts/swamp_field.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Terrain = preload("res://scripts/terrain.gd")
const Graphics = preload("res://scripts/graphics.gd")
const SCENERY_TRIANGLES := [20500, 42000]    # Low, High (first guesses)
const BACK := -118.0                         # the stump's low way in (degrees; BACK_A in tools/swamp_sculpt.py)

var failures := 0
var world: Node3D


func _initialize() -> void:
	world = Node3D.new()
	root.add_child(world)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func triangles(n: Node) -> int:
	var t := 0
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		if g is MeshInstance3D and g.mesh != null:
			t += g.mesh.get_faces().size() / 3
		elif g is MultiMeshInstance3D:
			t += g.multimesh.mesh.get_faces().size() / 3 * g.multimesh.instance_count
	return t


func _run() -> void:
	_scenery()
	_no_grass()
	_land()
	await _solid_land()
	await _scatter()   # (before _stump, which leaves a floor at 0 behind)
	_pieces()
	_columns()
	await _roads_and_tubes()
	await _shacks()
	await _title_ground()
	await _stump()
	print("lava swamp: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures else 0)


func _scenery() -> void:
	check(Backdrop.KINDS == MapData.BACKDROPS and Backdrop.NAMES.size() == Backdrop.KINDS.size() and "lava_swamp" in Backdrop.KINDS, "the scenery is in every list, in the same order")
	var was: int = Graphics.quality
	for q in [0, 2]:
		Graphics.quality = q
		for c in [[20.0, 0.0], [38.0, 39.5], [50.0, 0.0]]:
			var n: Node3D = Backdrop.make("lava_swamp", c[0], "Swamp test", c[1])
			var t := triangles(n)
			var shadows := n.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF).size()
			var solid := n.find_children("*", "CollisionObject3D", true, false).size()
			var near := INF       # how near the walls anything stands
			for k in ["Stumps", "Snags", "SplitTrunks", "Drowned", "Spines", "Ribs", "RibCage", "Vents"]:
				var m := n.get_node_or_null(k) as MultiMeshInstance3D
				for p: Vector3 in (m.get_meta("at") if m != null else []):
					near = minf(near, maxf(absf(p.x), absf(p.z)) - float(c[0]))
			check(solid == 0 and shadows == 0 and t <= SCENERY_TRIANGLES[0 if q == 0 else 1] and near > 4.0 and is_equal_approx(n.get_node("Lava").position.y, Swamp.LAVA_Y) \
					and (n.get_node_or_null("LavaBubbles") != null) == (q > 0),
					"%s, %d m map: %d triangles, nothing solid, no shadows, nothing nearer the walls than %.1f m" % [["Low", "", "High"][q], int(c[0] * 2), t, near])
			# on the horizon: volcanoes and their smoke, no round billows (Ted, Dec 23: "no idea what the big blobby things are")
			var smoke := n.get_node_or_null("Smoke") as MultiMeshInstance3D
			check(n.get_node_or_null("Volcanoes") != null and smoke != null and smoke.multimesh.instance_count > Swamp.VOLCANOES.size() and "slim" in smoke.material_override.shader.code,
					"...volcanoes on the horizon, and %d columns of smoke" % (smoke.multimesh.instance_count if smoke != null else 0))
			n.free()
	Graphics.quality = was
	var code: String = Swamp.lava_shader().code
	var want := ["uniform float hole = 0.0;", "< hole) { discard; }", "+ 0.02;", "mix(0.46, 0.0, far)", "mix(3.6, 6.5, far)", "vec3(0.93, 0.25, 0.03)", "vec3(1.0, 0.46, 0.08)", "mix(1.05, 0.7, far)", "float gone =", "0.15 + px, inner)", "smoothstep(0.2, 0.5, inner)", "float rope ="]
	var took := want.filter(func(w): return w in code).size()
	check(took == want.size(), "every change to the hellscape's lava shader takes (%d of %d)" % [took, want.size()])


# Nothing grows on the map (Ted, Dec 23: "get rid of all of the grass"), and its braziers and cages are off the lava.
func _no_grass() -> void:
	var m: Dictionary = MapData.load_file("res://maps/lava_swamp.json")
	var h: PackedFloat32Array = Terrain.unpack(m["terrain"])
	var grown := []
	var off := []
	for p: Dictionary in m["pieces"]:
		var what := str(p.get("kind", p.get("prop", p.get("model", ""))))
		if what in HB.PLANTS or "grass" in what or "bush" in what or "flower" in what:
			grown.append(what)
		if what in ["hell_brazier", "pillory_cage"]:       # (these stood out on the lava)
			var y: float = Terrain.height_at(m["terrain"], h, p["pos"][0], p["pos"][2])
			if absf(y - p["pos"][1]) > 0.12 or y < Swamp.LAVA_Y + 0.3:
				off.append("%s at %.1f, %.1f" % [what, p["pos"][0], p["pos"][2]])
	check(m["pieces"].size() > 100 and grown.is_empty(), "no grass or any other plant on the map: %s" % [grown])
	check(off.is_empty(), "its braziers and cages stand on firm ground: %s" % [off])


func _land() -> void:
	var t: Dictionary = Terrain.generate("swamp", 30.0, 7)
	var h: PackedFloat32Array = Terrain.unpack(t)
	var low := 0
	for y in h:
		low += 1 if y < Swamp.LAVA_Y else 0
	var n: Node3D = Terrain.make(t)
	var shape := (n.get_node("Body/Land") as CollisionShape3D).shape as HeightMapShape3D
	var least := INF
	for y in shape.map_data:
		least = minf(least, y * float(t["step"]))
	check(low > h.size() / 25 and low < h.size() * 2 / 3 and n.get_node_or_null("Lava") != null and n.get_node_or_null("Water") == null, "the swamp land has lava lying in it (%d%% of it)" % (100 * low / h.size()))
	check(least >= Swamp.LAVA_Y - 0.001, "nobody can stand under the lava's surface (lowest %.2f m, lava at %.2f)" % [least, Swamp.LAVA_Y])
	check(is_equal_approx(MapData.clean({"terrain": t})["terrain"].get("water", 0.0), Swamp.LAVA_Y), "a saved map keeps the land and its lava")
	n.free()


# What you stand on is the land as it is drawn and as height_at has it, everywhere, not only at the heights it is made from: each square
# is two triangles, and the solid one's once ran the other way across (Dec 23).
func _solid_land() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for kind: String in ["swamp", "highlands"]:
		var t: Dictionary = Terrain.generate(kind, 30.0, 7)
		var h: PackedFloat32Array = Terrain.unpack(t)
		var n: Node3D = Terrain.make(t)
		world.add_child(n)
		await physics_frame
		await physics_frame
		var least := float(t["water"]) if kind == "swamp" else -INF
		var worst := 0.0
		for k in 2000:
			var at := Vector3(rng.randf_range(-29.0, 29.0), 0, rng.randf_range(-29.0, 29.0))
			var hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 60.0, at + Vector3.DOWN * 60.0, 1))
			worst = maxf(worst, 99.0 if hit.is_empty() else absf((hit["position"] as Vector3).y - Terrain.height_at(t, h, at.x, at.z, least)))
		check(worst < 0.01, "the %s land is solid just where it is drawn (%.3f m off at most)" % [kind, worst])
		n.free()


# Random props on swamp land: none under the lava, and a demon who copies one stands just as high as it does.
func _scatter() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.world_root == null or main.player == null or not main._settings_loaded:
		await process_frame
	var m: Dictionary = MapData.load_file("res://maps/lava_swamp.json")
	m["random_props"] = 45
	main.load_map(m)
	var sunk := 0
	var crust := 0
	var uneven := 0
	var tried := 0
	var props := 0
	for turn in 3:
		main._next_seed = 40 + turn
		main.role = "demon"
		main.start_practice()
		for f in 6:
			await physics_frame
		var p = main.player
		var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
		var skip: Array = main.props.map(func(q: Node) -> RID: return q.get_rid()) + [p.get_rid()]
		for i in range(main.PLACED_PROPS.size(), main.props.size()):
			var at: Vector3 = main.props[i].global_position
			props += 1
			sunk += 1 if at.y < Swamp.LAVA_Y - 0.01 else 0
			crust += 1 if main.terrain_height(Vector2(at.x, at.z)) < Swamp.LAVA_Y else 0
			if i % 5 != 0:
				continue
			# the same thing, copied and set down on the very spot: what holds the demon up is where the prop stands
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 6.0, 1, skip))
			tried += 1
			uneven += 1 if hit.is_empty() or absf((hit["position"] as Vector3).y - at.y) > 0.05 else 0
	check(props >= 120 and sunk == 0, "%d random props on swamp land, none of them in the lava (%d; %d stand on its crust)" % [props, sunk, crust])
	check(tried > 20 and uneven == 0, "...and what a demon would stand on there is where the prop stands (%d of %d are not)" % [uneven, tried])
	main.queue_free()
	await process_frame


# The title screen's set stays loaded all session with a lawn and cinders of its own, and they were painted over the land of whatever map was
# played (Ted, Dec 23). A map gets only its own ground pieces, and the title's set only its own, whichever shows.
func _title_ground() -> void:
	var mix: GDScript = load("res://scripts/ground_mix.gd")
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	mix.title_view = view
	view.add_child(load("res://scripts/title_stage.gd")._make_ground())
	for k in 3:
		await process_frame
	check(mix._title_nodes.size() == 3 and mix._title[1].w == 1.0, "the title set's ground is on its own map")
	check(mix._nodes.is_empty() and mix.rect.w == 0.0, "none of it is on the map's: %s" % mix.rect)
	var block: Node3D = load("res://scripts/ground_block.gd").make("gravel", Vector3(4, 0.1, 4))
	world.add_child(block)
	for k in 3:
		await process_frame
	check(mix.rect == Vector4(-4, -4, 0.25, 1), "a map's own gravel is on the map's, and nothing else: %s" % mix.rect)
	var title_rect: Vector4 = mix._title[1]
	mix.show_title(true)
	mix.show_title(false)
	check(mix._title[1] == title_rect and mix.rect.x == -4.0, "the title screen coming and going changes neither")
	block.free()
	for k in 3:
		await process_frame
	check(mix.rect.w == 0.0, "an empty map again once it is gone")
	view.free()
	mix.title_view = null


func _pieces() -> void:
	var was: int = Graphics.quality
	for kind: String in Pieces.KINDS:
		var tris := []
		var ok := true
		for q in [0, 2]:
			Graphics.quality = q
			for look in Pieces.looks(kind).size():
				var b: Node3D = HB.make(kind, look)
				ok = ok and b.find_children("*", "CollisionShape3D", true, false).size() > 0
				var mi := b.find_child("Shape", true, false) as MeshInstance3D
				ok = ok and mi != null and mi.material_override != null
				if look == 0:
					tris.append(triangles(b))
				elif Field.SHAPES.has(kind):      # (its other looks are other shapes: the heaviest counts)
					tris[-1] = maxi(tris[-1], triangles(b))
				b.free()
		var s: Vector3 = HB.size(kind)
		var bad := 0
		for c: Color in (Pieces.mesh(kind).surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray):
			bad += 1 if is_nan(c.r) or is_nan(c.a) else 0
		check(ok and HB.KINDS.has(kind) and bad == 0 and tris[0] < tris[1] and tris[1] < (60000 if kind == "picker_shack" else 40000 if Field.has(kind) else 32000) and s.y > 1.0 and s.y < 15.0,
				"%s: %d looks, %d triangles on Low, %d on High, %.1f m tall" % [kind, Pieces.looks(kind).size(), tris[0], tris[1], s.y])
	Graphics.quality = was


# The basalt columns stand where the map's ways up were worked out on plain blocks (tools/swamp_field_layout.json): what holds you up is as
# high as those were, and what is drawn is within a few cm of it, on top and between them, where a demon squeezes through.
func _columns() -> void:
	var rough: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/swamp_field_layout.json"))
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/swamp_field_places.json"))
	var m: Dictionary = MapData.load_file("res://maps/lava_swamp.json")
	for group: String in places:
		if not group.begins_with("pylon"):
			continue
		var to: Dictionary = places[group]
		var here: Array = m["pieces"].filter(func(p: Dictionary) -> bool: return p.get("kind", "") == to["kind"] and MapData.vec(p["pos"]).distance_to(MapData.vec(to["pos"])) < 0.01)
		var left: int = m["pieces"].filter(func(p: Dictionary) -> bool: return p.get("group", "") == group).size()
		var back := Transform3D(Basis.from_euler(MapData.rot_rad(to)), MapData.vec(to["pos"])).affine_inverse()
		var drawn: TriangleMesh = Pieces.mesh(to["kind"]).generate_triangle_mesh()
		var hulls: Array = Pieces.solids(to["kind"])
		var solid := 0.0
		var top := 0.0
		var side := 0.0
		for i in range(0, rough[group].size(), 3):
			var b: Array = rough[group][i]
			var at: Vector3 = back * Vector3(b[0][0], float(b[0][1]) + float(b[1][1]) * 0.5, b[0][2])
			var turn: Basis = back.basis * Basis(Vector3.UP, deg_to_rad(b[2][1]))
			var near := INF
			for h: ConvexPolygonShape3D in hulls:
				var box := AABB(h.points[0], Vector3.ZERO)
				for q in h.points:
					box = box.expand(q)
				near = minf(near, maxf(Vector2(box.get_center().x - at.x, box.get_center().z - at.z).length(), absf(box.end.y - at.y)))
			solid = maxf(solid, near)
			for k in 7:
				var from := at + (turn * Vector3(0.55, 0, 0).rotated(Vector3.UP, k * PI / 3.0) if k < 6 else Vector3.ZERO)
				var hit := drawn.intersect_ray(from + Vector3.UP, Vector3.DOWN)
				top = maxf(top, 9.0 if hit.is_empty() else absf((hit["position"] as Vector3).y - at.y))
			for k in 6:      # (where two columns face each other, half a metre apart: at the lava and at a demon's middle)
				var out := turn * Vector3(1, 0, 0).rotated(Vector3.UP, k * PI / 3.0)
				for y: float in [-0.3, 0.1, 0.5]:
					if y > at.y - 0.15:
						continue
					var hit := drawn.intersect_ray(Vector3(at.x, y, at.z) + out * (float(b[1][0]) * 0.5 + 0.25), -out)
					side = maxf(side, 9.0 if hit.is_empty() else absf((hit["position"] - Vector3(at.x, y, at.z)).dot(out) - float(b[1][0]) * 0.5))
		check(here.size() == 1 and left == 0, "%s: a finished %s stands on the map, none of its blocks" % [group, to["kind"]])
		check(solid < 0.03 and top < 0.04 and side < 0.06, "...its columns' tops and places as they were (%.0f mm off), drawn within %.0f mm on top and %.0f mm on the sides" % [solid * 1000, top * 1000, side * 1000])


# The backbone roads and the lava tubes against the plain blocks their ways were worked out on, standing on the map's own land: as high to
# walk on, felt and seen; a tube wide and high enough for an angel all the way through, its holes for a demon only.
func _roads_and_tubes() -> void:
	var rough: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/swamp_field_layout.json"))
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/swamp_field_places.json"))
	var m: Dictionary = MapData.load_file("res://maps/lava_swamp.json")
	var h: PackedFloat32Array = Terrain.unpack(m["terrain"])
	var land := func(p: Vector3) -> Vector3: return Vector3(p.x, Terrain.height_at(m["terrain"], h, p.x, p.z), p.z)
	var here := Node3D.new()
	world.add_child(here)
	here.add_child(Terrain.make(m["terrain"]))
	var groups := places.keys().filter(func(g: String) -> bool: return g.begins_with("road") or g.begins_with("tube"))
	for group: String in groups:
		var missing := 0
		for to: Dictionary in (places[group] if places[group] is Array else [places[group]]):
			missing += 0 if m["pieces"].any(func(p: Dictionary) -> bool: return p.get("kind", "") == to["kind"] and int(p.get("look", 0)) == int(to["look"]) and MapData.vec(p["pos"]).distance_to(MapData.vec(to["pos"])) < 0.01) else 1
			var n: Node3D = HB.make(to["kind"], int(to["look"]))
			n.position = MapData.vec(to["pos"])
			n.rotation = MapData.rot_rad(to)
			here.add_child(n)
		var left: int = m["pieces"].filter(func(p: Dictionary) -> bool: return p.get("group", "") == group).size()
		check(missing == 0 and left == 0, "%s: finished, on the map, none of its blocks" % group)
	for i in 3:
		await physics_frame
	var space := world.get_world_3d().direct_space_state
	var drawn := here.find_children("Shape", "MeshInstance3D", true, false).map(func(n: MeshInstance3D) -> Array: return [n.global_transform.affine_inverse(), n.mesh.generate_triangle_mesh()])
	for group: String in groups:
		var solid := [0.0, 0.0]      # highest over the block, deepest under it
		var seen := [0.0, 0.0]
		var many := 0
		for b: Array in rough[group]:
			var s := MapData.vec(b[1])
			if not (s.x > 1.1 and s.z > 1.1 and absf(b[2][2]) < 1.0):      # (vertebrae, the broad sacrum, steps)
				continue
			var t := Transform3D(Basis.from_euler(MapData.vec(b[2]) * PI / 180.0), MapData.vec(b[0]))
			var wide := 0.2 if is_equal_approx(s.x, 1.25) else 0.33      # (a fallen vertebra is round, and was a square block)
			for i in 9:
				var p := t * Vector3((i % 3 - 1) * s.x * wide, s.y * 0.5, (i / 3 - 1) * s.z * wide)
				if p.y < (land.call(p) as Vector3).y + 0.03:      # (its end runs into the ground)
					continue
				if rough[group].any(func(o: Array) -> bool: return _inside(o, p + Vector3.UP * 0.06, 0.22 if is_equal_approx(o[1][1], 1.05) else 0.0)):      # (a snapped rib stands there, or a higher block's edge)
					continue
				many += 1
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN * 2.0))
				var d := -2.0 if hit.is_empty() else (hit["position"] as Vector3).y - p.y
				var y := -2.0
				for a: Array in drawn:
					var k: Transform3D = a[0]
					var at: Dictionary = (a[1] as TriangleMesh).intersect_segment(k * (p + Vector3.UP * 0.3), k * (p + Vector3.DOWN * 1.0))
					if not at.is_empty():
						y = maxf(y, (k.affine_inverse() * (at["position"] as Vector3)).y - p.y)
				if "--list" in OS.get_cmdline_user_args() and (absf(d) > 0.05 or absf(y) > 0.05):
					print("      %s block %s at %s: solid %+.0f mm, drawn %+.0f mm" % [group, b[1], p.snapped(Vector3.ONE * 0.01), d * 1000, y * 1000])
				solid = [maxf(solid[0], d), minf(solid[1], d)]
				seen = [maxf(seen[0], y), minf(seen[1], y)]
		# (a tube: cracks in its roof too narrow for a foot are bridged)
		check(solid[0] < (0.13 if group.begins_with("tube") else 0.02) and solid[1] > -0.03 and seen[0] < 0.03 and seen[1] > -0.06, "%s: what one walks on as high as it was, at %d places: %+.0f to %+.0f mm to stand on, %+.0f to %+.0f mm to see" % [group, many, solid[1] * 1000, solid[0] * 1000, seen[1] * 1000, seen[0] * 1000])
	for group: String in groups:
		if not group.begins_with("tube"):
			continue
		var to := Transform3D(Basis.from_euler(MapData.rot_rad(places[group])), MapData.vec(places[group]["pos"]))
		var line := range(-6, 7).map(func(z: int) -> Vector3: return land.call(to * Vector3(0, 0, z * 1.1)))
		var a: Array = await _walk(line, 0.35, 1.7)
		line.reverse()
		var c: Array = await _walk(line, 0.35, 1.7)
		check(a[0] and c[0], "%s: an angel walks through, there and back (%.2f m and %.2f m short, at %s and %s)" % [group, a[1], c[1], a[2], c[2]])
		var walls := {-1.0: [], 1.0: []}
		for b: Array in rough[group]:
			if is_equal_approx(b[1][0], 0.42):
				var p: Vector3 = to.affine_inverse() * MapData.vec(b[0])
				walls[signf(p.x)].append(Vector2(p.z - b[1][2] * 0.5, p.z + b[1][2] * 0.5))
		var small := 0
		var big := 0
		var why := []
		for side: float in walls:
			walls[side].sort()
			for i in walls[side].size() - 1:
				var z: float = (walls[side][i].y + walls[side][i + 1].x) * 0.5
				var out := [Vector3(0, 0, z), Vector3(side * 2.7, 0, z)].map(func(p: Vector3) -> Vector3: return land.call(to * p))
				var d: Array = await _walk(out, 0.21, 0.9)
				var e: Array = await _walk(out, 0.35, 1.7)
				small += 1 if d[0] else 0
				big += 1 if e[0] else 0
				why.append("%+.1f, %.1f: %.2f and %.2f m short" % [side * 1.4, z, d[1], e[1]])
		check(small >= 3 and big == 0, "...a demon slips out by %d of its 4 holes, an angel by %d (%s)" % [small, big, "; ".join(why)])
	here.free()


# The three shacks against their plain blocks (each block's number in swamp_field_layout.json: 0 the floor, 7 the beam over the door, 11 the
# stepping stone behind the gap, 17 and 20 the shelves, 25 to 28 the gables, 29 the plank to the door): solid as they were, but for the gables
# and the stone; drawn on a level with it wherever one stands; an angel comes in by the door only, a demon goes out by the gap in the back too.
func _shacks() -> void:
	var rough: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/swamp_field_layout.json"))
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/swamp_field_places.json"))
	var m: Dictionary = MapData.load_file("res://maps/lava_swamp.json")
	var h: PackedFloat32Array = Terrain.unpack(m["terrain"])
	var here := Node3D.new()
	world.add_child(here)
	here.add_child(Terrain.make(m["terrain"]))
	var groups := places.keys().filter(func(g: String) -> bool: return g.begins_with("shack"))
	for group: String in groups:
		var to: Dictionary = places[group]
		var n: Node3D = HB.make(to["kind"], int(to["look"]))
		n.position = MapData.vec(to["pos"])
		n.rotation = MapData.rot_rad(to)
		here.add_child(n)
	for i in 3:
		await physics_frame
	var space := world.get_world_3d().direct_space_state
	check(groups.size() == 3, "three shacks")
	for group: String in groups:
		var to: Dictionary = places[group]
		var here_: Array = m["pieces"].filter(func(p: Dictionary) -> bool: return p.get("kind", "") == to["kind"] and int(p.get("look", 0)) == int(to["look"]) and MapData.vec(p["pos"]).distance_to(MapData.vec(to["pos"])) < 0.01)
		var left: int = m["pieces"].filter(func(p: Dictionary) -> bool: return p.get("group", "") == group).size()
		check(here_.size() == 1 and left == 0, "%s: finished, on the map, none of its blocks" % group)
		var at := Transform3D(Basis.from_euler(MapData.rot_rad(to)), MapData.vec(to["pos"]))
		var back := at.affine_inverse()
		var hulls: Array = Pieces.solids(to["kind"], int(to["look"]))
		var off := 0.0
		for i in rough[group].size():
			if i == 11 or i >= 25 and i <= 28:
				continue
			var b: Array = rough[group][i]
			var t := back * Transform3D(Basis.from_euler(MapData.vec(b[2]) * PI / 180.0), MapData.vec(b[0]))
			var best := INF
			for s: ConvexPolygonShape3D in hulls:
				if s.points.size() != 8:
					continue
				var far := 0.0
				for k in 8:
					var c := t * (MapData.vec(b[1]) * 0.5 * Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1))
					var near := INF
					for q in s.points:
						near = minf(near, q.distance_to(c))
					far = maxf(far, near)
				best = minf(best, far)
			off = maxf(off, best)
		check(off < 0.002, "...what one bumps into is where its blocks were (%.1f mm off at most)" % (off * 1000))
		# drawn on a level with the blocks one stands on: the floor, both shelves, the plank, the stone (the plank's boards lie apart, lengthwise:
		# looked at every centimetre across, and whatever is farther down than a board is thick is a batten under a gap)
		var drawn: TriangleMesh = Pieces.mesh(to["kind"], false, int(to["look"])).generate_triangle_mesh()
		for i: int in [0, 17, 20, 29, 11]:
			var b: Array = rough[group][i]
			var s := MapData.vec(b[1])
			var t := back * Transform3D(Basis.from_euler(MapData.vec(b[2]) * PI / 180.0), MapData.vec(b[0]))
			var low := INF
			var high := -INF
			var holes := 0
			var many := 0
			var wide := 0
			var n_x := 54 if i == 29 else 9
			for z in range(-9, 10):
				var row := 0
				for x in range(-n_x, n_x + 1):
					var p := t * Vector3(x * 0.01 if i == 29 else x / 20.0 * s.x * (0.86 if i == 11 else 0.94), s.y * 0.5, z / 20.0 * s.z * (0.86 if i == 11 else 0.94))
					if i == 0 and (absf(p.x) > 1.72 or absf(p.z) > 1.72):       # (posts stand in its corners)
						continue
					many += 1
					var hit := drawn.intersect_ray(p + Vector3.UP * 0.12, Vector3.DOWN)
					var d: float = 9.0 if hit.is_empty() else (hit["position"] as Vector3).y - p.y
					if absf(d) > 0.1 or i == 29 and d < -0.05:           # (between two boards)
						holes += 1
						row += 1
						wide = maxi(wide, row)
						continue
					row = 0
					low = minf(low, d)
					high = maxf(high, d)
			check(low > -0.05 and high < (0.05 if i in [29, 11] else 0.02) and holes * 25 < many and (i != 29 or wide <= 6), "...%s drawn %+.0f to %+.0f mm from where one stands, %d of %d places between boards%s" % [{0: "the floor", 17: "one shelf", 20: "the other shelf", 29: "the plank", 11: "the stone"}[i], low * 1000, high * 1000, holes, many, ", gaps up to %d cm wide" % wide if i == 29 else ""])
		var land := func(p: Vector3) -> Vector3: return Vector3(p.x, Terrain.height_at(m["terrain"], h, p.x, p.z), p.z)
		var plank: Array = rough[group][29]
		var foot := Transform3D(Basis.from_euler(MapData.vec(plank[2]) * PI / 180.0), MapData.vec(plank[0])) * Vector3(0, 0, float(plank[1][2]) * 0.5 + 0.5)
		var a: Array = await _walk([land.call(foot), at * Vector3(0, 0, 2.2), at * Vector3(0, 0, 0.6)], 0.35, 1.7)
		check(a[0] and absf((a[2] as Vector3).y - 0.85) < 0.05, "...an angel walks up the plank and in at the door (%.2f m short, at %s)" % [a[1], a[2]])
		var out := [at * Vector3(1.23, 0.85, -0.6), at * Vector3(1.23, 0.85, -2.75)]
		var d: Array = await _walk(out, 0.21, 0.9)
		var e: Array = await _walk(out, 0.35, 1.7)
		check(d[0] and (d[2] as Vector3).y > 0.05 and not e[0], "...a demon goes out by the gap in the back and lands on the stone (%.2f m short, at %s), an angel can't (%.2f m short)" % [d[1], d[2], e[1]])
		# under the floor: room for a demon, from the front to the back
		var cap := CapsuleShape3D.new()
		cap.radius = 0.21
		cap.height = 0.9
		var room := 0
		for x: float in [-1.2, 0.0, 1.2]:
			for z: float in [-1.2, 0.0, 1.2]:
				var p: Vector3 = land.call(at * Vector3(x, 0, z))
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = cap
				q.transform = Transform3D(Basis(), Vector3(p.x, maxf(p.y, Swamp.LAVA_Y) + 0.48, p.z))
				room += 1 if space.intersect_shape(q).is_empty() else 0
		check(room == 9, "...and there is room for one under the floor (%d of 9 places)" % room)
	here.free()


# (is p in that plain block, or within `more` of its sides)
func _inside(b: Array, p: Vector3, more: float) -> bool:
	var q := (Transform3D(Basis.from_euler(MapData.vec(b[2]) * PI / 180.0), MapData.vec(b[0])).affine_inverse() * p).abs() - MapData.vec(b[1]) * 0.5
	return q.x < more and q.y < 0.0 and q.z < more


# Walks a body of radius r and height `tall` along `line`, stepping up 0.5 m as a player does. [did it get there, how far short, where it ended]
func _walk(line: Array, r: float, tall: float) -> Array:
	var b := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = r
	cap.height = tall
	cs.shape = cap
	cs.position.y = tall * 0.5
	b.add_child(cs)
	b.floor_max_angle = deg_to_rad(50)
	world.add_child(b)
	b.global_position = line[0] + Vector3(0, 0.05, 0)
	var at := 1
	for i in 900:
		await physics_frame
		var to: Vector3 = line[at] - b.global_position
		to.y = 0
		if to.length() < 0.25:
			at += 1
			if at == line.size():
				break
			continue
		var on := b.is_on_floor()
		b.velocity = to.normalized() * 4.0 + Vector3(0, -0.5 if on else b.velocity.y - 0.35, 0)
		var step := to.normalized() * 0.12
		if on and b.test_move(b.global_transform, step) and not b.test_move(b.global_transform, Vector3(0, 0.5, 0)) \
				and not b.test_move(b.global_transform.translated(Vector3(0, 0.5, 0)), step):
			b.global_position += step + Vector3(0, 0.5, 0)
			b.move_and_collide(Vector3(0, -0.5, 0))
		b.move_and_slide()
	var end: Vector3 = b.global_position
	b.free()
	return [at == line.size(), Vector2(end.x - line[-1].x, end.z - line[-1].z).length(), end]


func _stump() -> void:
	world.add_child(HB.make("swamp_stump", 0))
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	gs.shape = box
	gs.position.y = -0.5
	ground.add_child(gs)
	world.add_child(ground)
	for i in 3:
		await physics_frame
	var back := Vector3(cos(deg_to_rad(BACK)), 0, sin(deg_to_rad(BACK)))
	var a: Array = await _walk([Vector3(0.1, 0, 12), Vector3(0.1, 0, 7), Vector3(0.2, 0, 3), Vector3.ZERO], 0.35, 1.8)
	check(a[0], "an angel walks in at the front (%.2f m short of the middle, at %s)" % [a[1], a[2]])
	var c: Array = await _walk([back * 12.0, back * 7.0, back * 3.0, Vector3.ZERO], 0.35, 1.8)
	check(c[0], "...and in by the low way at the back (%.2f m short, at %s)" % [c[1], c[2]])
	var up := [Vector3(-0.3, 0.2, -1.0), Vector3(-0.5, 0.2, -2.0)]     # the steps (tools/swamp_sculpt.py: 9 of them, 268 to 362 degrees), then the ledge at 28
	for i in 9:
		var an := deg_to_rad(lerpf(268.0, 362.0, i / 8.0))
		up.append(Vector3(cos(an), 0, sin(an)) * 2.2)
	up.append(Vector3(cos(deg_to_rad(28)), 0, sin(deg_to_rad(28))) * 2.7)
	var s: Array = await _walk(up, 0.35, 1.8)
	check(s[0] and s[2].y > 3.5, "...and up the broken steps to the ledge (%.2f m short, at %s)" % [s[1], s[2]])
	# hiding: a demon's body fits in each niche, and no eye in either doorway sees it
	var space := world.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.21
	cap.height = 0.9
	var hidden := 0
	var why := []
	for deg in [-20.0, 178.0, 138.0]:
		var p := Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg))) * 3.7 + Vector3(0, 0.75, 0)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.transform = Transform3D(Basis(), p)
		var fits := space.intersect_shape(q).is_empty()
		var seen := false
		for eye: Vector3 in [Vector3(0.3, 1.7, 6.5), back * 6.5 + Vector3(0, 1.6, 0)]:
			seen = seen or space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, p)).is_empty()
		hidden += 1 if fits and not seen else 0
		why.append("fits" if fits and not seen else "seen" if fits else "no room")
	check(hidden >= 2, "...and inside, places to hide that neither doorway sees (%d of 3: %s)" % [hidden, ", ".join(why)])
