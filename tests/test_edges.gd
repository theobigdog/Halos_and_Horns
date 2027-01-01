# Hedges, curbs, fences and the rows of houses at a map's edge (Dec 22), on hilly land too (Dec 23).
#   godot --headless --fixed-fps 60 -s res://tests/test_edges.gd
# No hedge has a hole to see in by, at any size, bend or cut. A row of houses is solid where it is drawn, and nobody gets
# over it. The stretchable curb is the curb pieces' own (its corners: test_corners.gd). The privacy fence: closed boards that
# never share a plane, posts evenly spread, one post a joint at every corner, nothing through it, flat or on hills.
extends SceneTree

const BorderSolids = preload("res://scripts/border_solids.gd")
const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const RunBend = preload("res://scripts/run_bend.gd")
const Fence = preload("res://scripts/privacy_fence.gd")
const Gate = preload("res://scripts/privacy_gate.gd")
const EditorRun = preload("res://scripts/editor_run.gd")
const Drape = preload("res://scripts/drape.gd")
const Terrain = preload("res://scripts/terrain.gd")
const HEDGES := ["edge_hedge", "hedge_tall", "hedge_tall_wild", "hedge_tall_autumn", "hedge_tall_snow", "hedge_tall_blossom", "hedge_tall_thorn"]

var failures := 0


func _initialize() -> void:
	seed(20261222)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# A ground piece of this kind as a map keeps it.
func piece(kind: String, size: Vector3, more := {}) -> Dictionary:
	var p := {"type": "ground", "look": GroundBlock.KINDS.keys().find(kind), "pos": [0, 0, 0], "size": [size.x, size.y, size.z]}
	p.merge(more, true)
	return MapData.clean_piece(p)


func _run() -> void:
	await process_frame
	_hedges()
	_curb()
	_rows()
	await _fence()
	await _match()
	await _dips()
	await _street()
	await _over()
	print("%s: %d failure(s)" % ["ALL PASS" if failures == 0 else "FAILED", failures])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


# Edges of a mesh that only one face uses: where it is open.
func open_edges(faces: PackedVector3Array) -> int:
	var at := {}
	for i in range(0, faces.size(), 3):
		for j in 3:
			var a := (faces[i + j] * 2000.0).round()
			var b := (faces[i + (j + 1) % 3] * 2000.0).round()
			if a != b:
				var k := [a, b] if a < b else [b, a]
				at[k] = at.get(k, 0) + (1 if a < b else -1)
	return at.values().filter(func(n: int) -> bool: return n != 0).size()


func _hedges() -> void:
	for kind: String in HEDGES:
		var d: Vector3 = GroundBlock.DEFAULT_SIZES[kind]
		var holed := []
		var looked := 0
		for size: Vector3 in [d, Vector3(0.4, d.y, d.z), Vector3(d.x * 3.3, d.y * 1.7, d.z * 2.0), Vector3(d.z, d.y * 0.4, d.x), Vector3(1, 2, 1)]:
			for more: Dictionary in [{}, {"bend": 90.0}, {"bend": -200.0}, {"cut": [30.0, -45.0]}]:
				var n: Node3D = GroundBlock.from_piece(piece(kind, size, more))
				var body: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]   # (the hedge itself; its snow, peepers and shoots come after)
				looked += 1
				if open_edges(body.mesh.get_faces()) > 0:
					holed.append([size, more])
				n.free()
		check(holed.is_empty(), "%s: no hole to see in by at %d sizes, bends and cuts, ends and underside included %s" % [kind, looked, holed])


# ---- rows of houses ----

const ROWS := ["border_houses", "border_cottages"]


# Each kind of row, tidy and rough, straight and bent.
func rows(size: Vector3, turns: Array) -> Array:
	var out := []
	for kind: String in ROWS:
		for rough in [{}, {"rough": true}]:
			for more: Dictionary in turns:
				out.append([kind, size, (rough as Dictionary).merged(more)])
	return out


func _rows() -> void:
	var off := []
	var most := 0
	for r: Array in rows(Vector3(200, 7.5, 6), [{}, {"bend": 90.0}]):
		var n: Node3D = GroundBlock.from_piece(piece(r[0], r[1], r[2]))
		var body: StaticBody3D = n.get_node("Body")
		var guard: StaticBody3D = n.get_node("Guard")
		most = maxi(most, body.get_child_count() + guard.get_child_count())
		if body.get_child_count() < 100 or body.collision_layer != 1 or guard.collision_layer != 2 or guard.collision_mask != 0:
			off.append(r)
		n.free()
	check(off.is_empty(), "a row of houses is solid house by house, and only bodies feel the wall over its far side %s" % [off])
	check(most <= 480, "...the longest there is in %d shapes" % most)
	var same := true
	for kind: String in ROWS:
		for rough in [false, true]:
			var low: Array = GroundBlock._build_edging(kind, Vector3(60, 7.5, 6), Color.WHITE, 0, rough)[-1]
			var high: Array = GroundBlock._build_edging(kind, Vector3(60, 7.5, 6), Color.WHITE, 2, rough)[-1]
			same = same and low[0] is String and low[1].size() > 20 and low == high
	check(same, "...and the same on every graphics setting")


# Straight down on the map's side of a row: the solid is where the drawn one is.
func _match() -> void:
	var off := []
	for r: Array in rows(Vector3(24, 7.5, 6), [{}, {"bend": 70.0}, {"cut": [-45.0, 45.0]}]):
		var p := piece(r[0], r[1], r[2])
		var n: Node3D = GroundBlock.from_piece(p)
		get_root().add_child(n)
		var drawn := StaticBody3D.new()
		drawn.collision_layer = 8
		var cs := CollisionShape3D.new()
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		cs.shape = mi.mesh.create_trimesh_shape()
		(cs.shape as ConcavePolygonShape3D).backface_collision = true
		cs.transform = mi.transform
		drawn.add_child(cs)
		n.add_child(drawn)
		await physics_frame
		await physics_frame
		var space := n.get_world_3d().direct_space_state
		var w = RunBend.Warp.new(RunBend.of(p) if RunBend.bends(p) else RunBend.sections(24, 6, 0.0))
		var far := []
		for i in 90:
			for j in 24:
				var a: Vector3 = w.p3(Vector3(-11.9 + 23.8 * i / 89.0, 30, 2.8 * j / 23.0))
				var y := [0.0, 0.0]
				for k in 2:
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + Vector3.DOWN * 30.5, [1, 8][k]))
					y[k] = hit["position"].y if not hit.is_empty() else 0.0
				far.append(absf(y[0] - y[1]))
		far.sort()
		if far[far.size() / 2] > 0.15 or far[int(far.size() * 0.88)] > 0.3:
			off.append([r, snappedf(far[far.size() / 2], 0.01), snappedf(far[int(far.size() * 0.88)], 0.01)])
		n.free()
	check(off.is_empty(), "what is solid in a row of houses is where it is drawn, bent and mitered too %s" % [off])


# Land of our own making, 100 m square with heights every metre.
func land(high: Callable) -> Dictionary:
	var h := PackedFloat32Array()
	for j in 101:
		for i in 101:
			h.append(high.call(i - 50.0, j - 50.0))
	return {"biome": "meadow", "n": 101, "step": 1.0, "h": Terrain.pack(h)}


# How high something is straight down from 30 m, on these layers (-99: nothing).
func top(space: PhysicsDirectSpaceState3D, at: Vector3, layers: int) -> float:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 30, at.z), Vector3(at.x, -30, at.z), layers))
	return hit["position"].y if not hit.is_empty() else -99.0


# On hilly land: a row of houses over a dip is solid where it is drawn (its shared core once lay straight from end to end, an
# unseen slab over the roofs in the dip), and what every other edging and border is solid as lies on the land it runs over.
func _dips() -> void:
	var dip := land(func(x: float, z: float) -> float: return -4.0 * exp(-x * x / 300.0) + 0.05 * z)
	var off := []
	for r: Array in rows(Vector3(60, 7.5, 6), [{}, {"cut": [-45.0, 45.0]}]):
		var n: Node3D = GroundBlock.from_piece(piece(r[0], r[1], r[2]))
		Drape.ground(n, n.transform, dip)
		get_root().add_child(n)
		var drawn := StaticBody3D.new()
		drawn.collision_layer = 8
		var cs := CollisionShape3D.new()
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		cs.shape = mi.mesh.create_trimesh_shape()
		(cs.shape as ConcavePolygonShape3D).backface_collision = true
		cs.transform = mi.transform
		drawn.add_child(cs)
		n.add_child(drawn)
		await physics_frame
		await physics_frame
		var space := n.get_world_3d().direct_space_state
		var over := []
		for i in 120:
			for j in 20:
				var at := Vector3(-26.5 + 53.0 * i / 119.0, 0, 2.6 * j / 19.0)
				var y := top(space, at, 8)
				if y > -90.0:
					over.append(top(space, at, 1) - y)
		over.sort()
		if over[int(over.size() * 0.97)] > 0.4:
			off.append([r, snappedf(over[int(over.size() * 0.97)], 0.01), snappedf(over[-1], 0.01)])
		n.free()
	check(off.is_empty(), "a row of houses over a dip has nothing solid hanging over its roofs %s" % [off])

	# every kind but those: along its middle, its own height over the land, drawn and solid
	var hills: Dictionary = Terrain.generate("highlands", 40.0, 5)
	var hs = Drape.heights(hills)
	off = []
	var looked := 0
	var hollow := []
	var filled := 0
	for kind: String in GroundBlock.EDGINGS:
		if not GroundBlock.takes_bend(kind) or kind in ROWS or kind == Fence.KIND:
			continue
		var d: Vector3 = GroundBlock.DEFAULT_SIZES[kind]
		for how: Array in [[Vector3(26, d.y, d.z), {}], [Vector3(d.z, d.y, 26), {}], [Vector3(26, d.y, d.z), {"bend": 120.0, "cut": [0.0, 30.0]}]].slice(0, 3 if kind in ["edge_curb", "edge_stone", "edge_hedge", "border_cliff"] else 1):
			var p := piece(kind, how[0], (how[1] as Dictionary).merged({"rot": [0, 35, 0], "pos": [3, 0, -2]}))
			var n: Node3D = GroundBlock.from_piece(p)
			n.transform = Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
			# (the tree line's top is its crowns, no two spots alike: each must stand as high over the land as it does on flat ground)
			var on_flat := []
			if kind == "border_trees":
				get_root().add_child(n)
				await physics_frame
				await physics_frame
				for i in 80:
					on_flat.append(top(n.get_world_3d().direct_space_state, n.transform * Vector3(lerpf(-12.9, 12.9, i / 79.0), 0, 0), 1))
				get_root().remove_child(n)
				await physics_frame
			var full: float = d.y if on_flat.is_empty() else BorderSolids.under_crowns(d.y)      # (and it is full up to its crowns)
			n.position.y += Terrain.height_at(hills, hs, n.position.x, n.position.z)
			Drape.ground(n, n.transform, hills)
			var body: StaticBody3D = n.get_node("Body")
			if body.collision_layer != 1:
				off.append([kind, "not solid"])
			get_root().add_child(n)
			if kind == "edge_curb":
				var drawn := StaticBody3D.new()
				drawn.collision_layer = 8
				var cs := CollisionShape3D.new()
				var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
				cs.shape = mi.mesh.create_trimesh_shape()
				cs.transform = mi.transform
				drawn.add_child(cs)
				n.add_child(drawn)
			await physics_frame
			await physics_frame
			var space := n.get_world_3d().direct_space_state
			var w = RunBend.Warp.new(RunBend.of(p) if RunBend.bends(p) else RunBend.sections(26, d.z))
			var worst := 0.0
			for i in 80:
				var s := lerpf(-12.9, 12.9, i / 79.0)
				var on := func(z: float) -> Vector3: return n.transform * ((w.p3(Vector3(s, 0, z)) as Vector3) if how[0].z < 20.0 else Vector3(z, 0, s))
				var at: Vector3 = on.call(0.0)
				var want := 0.0      # (a thick one lies straight across from its one side to its other)
				for side: float in [-0.5, 0.5]:
					var foot: Vector3 = on.call(d.z * side)
					want += Terrain.height_at(hills, hs, foot.x, foot.z) * 0.5
				var land := want
				if not on_flat.is_empty() and on_flat[i] > full + 0.05:      # (a crown rises with the land right under it, as its leaves do)
					want = Terrain.height_at(hills, hs, at.x, at.z)
				want += d.y if on_flat.is_empty() else on_flat[i]
				worst = maxf(worst, absf(top(space, at, 1) - want))
				if kind == "edge_curb":
					worst = maxf(worst, absf(top(space, at, 8) - want))
				if d.z >= 0.4 and d.y >= 1.0:      # (big enough to hold somebody: full, or unstick.gd wouldn't know they are in there)
					var q := PhysicsPointQueryParameters3D.new()
					q.collision_mask = 1
					q.position = Vector3(at.x, land + full * 0.5, at.z)
					if space.intersect_point(q, 1).is_empty():
						hollow.append([kind, how, snappedf(s, 0.001)])
					filled += 1
			looked += 1
			if worst > 0.25:
				off.append([kind, how, snappedf(worst, 0.01)])
			n.free()
	check(off.is_empty() and looked > 25, "every other edging and border is solid where it lies on hills, straight and curved, and a long curb is drawn there (%d) %s" % [looked, off.slice(0, 5)])
	check(hollow.is_empty() and filled > 700, "...and full inside, the big ones, so whoever ends up in one is found there and moved out (%d spots) %s" % [filled, hollow])


class Round extends Node3D:      # (a map in play, as far as a row of houses looks at it)
	var EDGE: RefCounted


# The wall over a row's far slopes is for the map's border: people fly over a street of houses inside the map.
func _street() -> void:
	var main := Round.new()
	get_root().add_child(main)
	var bad := []
	for shape in [{}, {"outline": range(48).map(func(_i: int) -> float: return 0.9)}]:
		main.EDGE = MapData.MapEdge.of(MapData.clean({"size": 40.0}.merged(shape)))
		var line := 40.0 if shape.is_empty() else 35.5
		for kind: String in ROWS:
			for e: Array in [["in the middle", Vector3(0, 0, 4), 0.0, 0.0], ["at the border", Vector3(0, 0, 3.0 - line), 0.0, 1.0], ["a little inside it", Vector3(0, 0, 6.5 - line), 0.0, 1.0],
					["at the far border", Vector3(0, 0, line - 3.0), 180.0, 1.0], ["at the border, its back to it", Vector3(0, 0, 3.0 - line), 180.0, 0.0], ["a street up to the border", Vector3(0, 0, 10.0 - line), 90.0, 0.0]]:
				var n: Node3D = GroundBlock.from_piece(piece(kind, Vector3(18, 7.5, 6)))
				n.position = e[1]
				n.rotation_degrees.y = e[2]
				main.add_child(n)
				await physics_frame
				await physics_frame
				var space := n.get_world_3d().direct_space_state
				var held := 0
				for i in 17:      # (flying over it 11 m up, out of the map's middle and back)
					var a: Vector3 = n.transform * Vector3(i - 8.0, 11.0, 5.0)
					var b: Vector3 = n.transform * Vector3(i - 8.0, 11.0, -5.0)
					held += int(not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 3)).is_empty())
				if held != int(17 * (e[3] as float)):
					bad.append([kind, e[0], shape.is_empty(), held])
				n.free()
	main.free()
	check(bad.is_empty(), "the wall over a row of houses stands at the map's border, square or not, and nowhere else: a street inside the map can be flown over %s" % [bad])


# Where a spot is on a run: the way straight out of the map there, and how far past the run's outer face (under 0: not past it).
func out_of(w, at: Vector3, thick: float) -> Array:
	var best := [Vector3.ZERO, -1000.0]
	var near := 1000.0
	for i: int in w.last + 1:
		var a: Vector2 = w.c[i] - w.d[i] * thick * 0.5
		var b: Vector2 = w.c[i + 1] - w.d[i + 1] * thick * 0.5
		var al := (b - a).normalized()
		var rel := Vector2(at.x, at.z) - a
		var on := a + al * clampf(rel.dot(al), 0.0, a.distance_to(b))
		if on.distance_to(Vector2(at.x, at.z)) < near:
			near = on.distance_to(Vector2(at.x, at.z))
			best = [Vector3(al.y, 0, -al.x), rel.dot(Vector2(al.y, -al.x))]
	return best


# People and small things dropped along the roofs that walk and jump out over the ridge as hard as they can, then back.
func _over() -> void:
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	gs.shape = WorldBoundaryShape3D.new()
	ground.add_child(gs)
	get_root().add_child(ground)
	var who := []
	var all := rows(Vector3(40, 7.5, 6), [{}, {"bend": 80.0}, {"bend": -80.0}])
	for k in all.size():
		var p := piece(all[k][0], all[k][1], all[k][2])
		var n: Node3D = GroundBlock.from_piece(p)
		n.position.x = 100.0 * (k + 1)
		get_root().add_child(n)
		var w = RunBend.Warp.new(RunBend.of(p) if RunBend.bends(p) else RunBend.sections(40, 6, 0.0))
		for i in 18:
			var c := CharacterBody3D.new()
			c.floor_max_angle = deg_to_rad(50)
			c.collision_layer = 0
			c.collision_mask = 3
			var cs := CollisionShape3D.new()
			if i % 3 == 0:
				var tin := CylinderShape3D.new()
				tin.radius = 0.16
				tin.height = 0.35
				cs.shape = tin
				cs.position.y = 0.18
			else:
				var cap := CapsuleShape3D.new()
				cap.radius = 0.35
				cap.height = 1.7
				cs.shape = cap
				cs.position.y = 0.85
			c.add_child(cs)
			c.position = n.position + (w.p3(Vector3(-15.3 + 1.8 * i, 11.0, 1.2)) as Vector3)
			get_root().add_child(c)
			who.append({"c": c, "at": k, "w": w, "o": n.position, "roof": false, "high": 0.0})
	var over := []
	for t in 60 * 12:
		await physics_frame
		for d: Dictionary in who:
			var c: CharacterBody3D = d["c"]
			var here := out_of(d["w"], c.position - d["o"], 6.0)
			if here[1] > 0.0 and not all[d["at"]] in over:
				over.append(all[d["at"]])
			var go: Vector3 = here[0] * (5.0 if t < 60 * 8 else -5.0)
			c.velocity = Vector3(go.x, c.velocity.y - 13.2 / 60.0, go.z)
			if c.is_on_floor():
				d["roof"] = d["roof"] or (t < 60 * 8 and c.position.y > 3.0)
				c.velocity.y = 12.0 if t % 90 < 45 and t < 60 * 8 else 5.6
			c.move_and_slide()
			d["high"] = maxf(d["high"], c.position.y)
	var stood := who.filter(func(d: Dictionary) -> bool: return d["roof"]).size()
	check(stood >= who.size() - 6, "anyone can stand on the roofs of a row of houses (%d of %d did)" % [stood, who.size()])
	check(over.is_empty(), "...and nobody gets over the ridge, leaping from it, tidy or rough, straight or bent (%.1f m up) %s" % [who.map(func(d: Dictionary) -> float: return d["high"]).max(), over])
	var up := who.filter(func(d: Dictionary) -> bool: return (d["c"] as CharacterBody3D).position.y > 1.5).size()
	check(up <= who.size() / 20, "...and they come down into the yard again (%d of %d didn't)" % [up, who.size()])


# ---- the stretchable curb ----

func _curb() -> void:
	var Curbs = load("res://scripts/curbs.gd")
	var set_of := func(m: Mesh) -> Dictionary:
		var out := {}
		for v in m.get_faces():
			out[(v * 1000.0).round()] = true
		return out
	var n: Node3D = GroundBlock.from_piece(piece("edge_curb", Vector3(2, 0.45, 0.45)))
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var old: Node3D = Curbs.make("curb")
	var own: Dictionary = set_of.call(mi.mesh)
	for v: Vector3 in own.keys():
		if absf(v.x) < 999.0:      # (its long faces are laid in lengths, for hilly land)
			own.erase(v)
	check(own == set_of.call((old.get_child(0) as MeshInstance3D).mesh) and mi.material_override == (old.get_child(0) as MeshInstance3D).material_override, "the stretchable curb is the curb piece's own shape and concrete")
	n.free()
	old.free()
	var holed := []
	for size: Vector3 in [Vector3(2, 0.45, 0.45), Vector3(0.3, 0.45, 0.45), Vector3(0.45, 0.2, 5), Vector3(30, 0.15, 0.2)]:
		for more: Dictionary in [{}, {"bend": 90.0}, {"bend": -200.0}, {"cut": [30.0, -45.0]}]:
			n = GroundBlock.from_piece(piece("edge_curb", size, more))
			mi = n.find_children("*", "MeshInstance3D", true, false)[0]
			if open_edges(mi.mesh.get_faces()) > 0:
				holed.append([size, more])
			n.free()
	check(holed.is_empty(), "...closed all round at any size, bend or cut %s" % [holed])
	var flick := []
	for how: Array in [["straight", 0.0], ["cut", 90.0], ["cut", -90.0], ["cut", 45.0], ["curve", 90.0], ["curve", -60.0]]:
		var tris := []
		var two := onward(0, how[0], how[1], "edge_curb", Vector3(3.1, 0.45, 0.45))
		for i in 2:
			n = GroundBlock.from_piece(two[i])
			var at := Transform3D(Basis.from_euler(MapData.rot_rad(two[i])), MapData.vec(two[i]["pos"]))
			var faces: PackedVector3Array = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.get_faces()
			for f in range(0, faces.size(), 3):
				var t := [at * faces[f], at * faces[f + 1], at * faces[f + 2]]
				tris.append(t + [(t[2] - t[0] as Vector3).cross(t[1] - t[0]).normalized(), i])
			n.free()
		var found := flickers(tris, 0.0004)
		if not found.is_empty():
			flick.append([how, found])
	check(flick.is_empty(), "...and where two lengths meet, straight, mitered or curved, nothing flickers %s" % [flick])
	var kept := MapData.clean(MapData.from_text(MapData.to_text(MapData.clean({"pieces": [piece("edge_curb", Vector3(3, 0.45, 0.45), {"wear": 4, "bend": 90.0, "color": "#ffcc22"})]}))))["pieces"][0] as Dictionary
	check(kept.get("wear") == 4 and kept.get("bend") == 90.0 and kept.get("color") == "#ffcc22", "...and its condition, bend and color are saved")


# ---- the privacy fence ----

# How a fence piece as a map keeps it is laid out, in its own space.
func fence_plan(p: Dictionary) -> Fence.Plan:
	var size: Vector3 = MapData.vec(p["size"])
	return Fence.plan(size.x, size.y, size.z, int(p.get("style", 0)), RunBend.of(p) if p.has("bend") or p.has("cut") else [])


# Every triangle a fence is drawn with, where the piece stands: [a, b, c, the way it faces, which part]. (Headless keeps no
# MultiMesh's places: they are taken from the fence's own list.)
func soup(p: Dictionary, part := 0) -> Array:
	var b := Fence.timber(fence_plan(p))
	var at := Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
	var out := []
	var add := func(faces: PackedVector3Array, xf: Transform3D, id: int) -> void:
		for i in range(0, faces.size(), 3):
			var t := [at * (xf * faces[i]), at * (xf * faces[i + 1]), at * (xf * faces[i + 2])]
			var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
			if n != Vector3.ZERO:
				out.append(t + [n, id])
	add.call(b.beams.mesh().get_faces(), Transform3D.IDENTITY, part)
	for name: String in b.sets:
		var faces: PackedVector3Array = (b.sets[name][0] as Mesh).get_faces()
		for xf: Transform3D in b.sets[name][1]:
			part += 1
			add.call(faces, xf, part)
	return out


# Two parts drawn in one plane, facing the same way and over each other: they would flicker. The first few places.
func flickers(tris: Array, least := 0.0001) -> Array:
	var buckets := {}
	for t: Array in tris:
		if t[3].y < -0.9:
			continue   # (undersides)
		var key := (t[3] * 40.0 as Vector3).round()
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append([(t[3] as Vector3).dot(t[0]), t])
	var out := []
	for key: Vector3 in buckets:
		var list: Array = buckets[key]
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in list.size():
			var t1: Array = list[i][1]
			var n: Vector3 = t1[3]
			var ax := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
			var ay := n.cross(ax)
			var flat := func(t: Array) -> PackedVector2Array: return PackedVector2Array([Vector2(t[0].dot(ax), t[0].dot(ay)), Vector2(t[1].dot(ax), t[1].dot(ay)), Vector2(t[2].dot(ax), t[2].dot(ay))])
			var p1: PackedVector2Array = flat.call(t1)
			for j in range(i + 1, list.size()):
				if list[j][0] - list[i][0] > 0.02:
					break
				var t2: Array = list[j][1]
				if t2[4] == t1[4] or n.dot(t2[3]) < 0.99995:
					continue
				var area := 0.0
				for poly: PackedVector2Array in Geometry2D.intersect_polygons(p1, flat.call(t2)):
					var c := Vector2.ZERO
					for q in poly:
						c += q / poly.size()
					if absf((t2[3] as Vector3).dot(ax * c.x + ay * c.y + n * n.dot(t1[0]) - t2[0])) > 0.0003:
						continue   # (how far apart they are where they cross: two that face nearly the same way)
					var pa := 0.0
					for k in poly.size():
						pa += poly[k].cross(poly[(k + 1) % poly.size()])
					area += absf(pa) * 0.5
				if area > least:
					out.append([((t1[0] + t1[1] + t1[2]) / 3.0 as Vector3).snappedf(0.001), n.snappedf(0.01), t1[4], t2[4], snappedf(area, 0.0001)])
					if out.size() > 3:
						return out
	return out


# One piece and the next, set on at its +x end as Creative does it: "straight", "cut" (a mitre) or "curve".
func onward(style: int, how: String, turn: float, kind := "edge_privacy", size := Vector3(3.1, 2, 0.17)) -> Array:
	var a := piece(kind, size, {"style": style, "pos": [1, 0, 2], "rot": [0, 20, 0]})
	var b: Dictionary
	if how == "curve":
		b = EditorRun._onward(a, 1, 1.5 * deg_to_rad(absf(turn)), turn, 0.0)
	else:
		if how == "cut":
			a = MapData.clean_piece(a.merged({"cut": [0.0, -turn * 0.5]}, true))
		b = EditorRun._onward(a, 1, 2.6, 0.0, turn)
		if how == "cut":
			b["cut"] = [turn * 0.5, 0.0]
	return [a, MapData.clean_piece(b)]


func _fence() -> void:
	var names := GroundBlock.styles("edge_privacy")
	check(names.size() == Fence.STYLES.size() * Fence.WOODS.size() and names[0] == "Framed boards, cedar" and GroundBlock.KINDS.keys().slice(-2) == ["edge_privacy", "holy_pool"]
			and GroundBlock.takes_bend("edge_privacy") and Fence.parts_of()[0][1].size() * Fence.parts_of()[1][1].size() == names.size(),
			"the privacy fence keeps its place in the list of kinds (maps store it), what is newer comes after it, in %d styles of %d woods" % [Fence.STYLES.size(), Fence.WOODS.size()])
	var kept := MapData.clean(MapData.from_text(MapData.to_text(MapData.clean({"pieces": [piece("edge_privacy", Vector3(7, 2, 0.17), {"style": 13, "bend": 90.0, "color": "#336699"}), piece("edge_privacy", Vector3(7, 2, 0.17), {"style": 999})]}))))["pieces"] as Array
	check(kept[0].get("style") == 13 and kept[0].get("bend") == 90.0 and kept[0].get("color") == "#336699" and int(kept[1].get("style", 0)) < names.size(), "...saved with its style, bend and color; a style there is none of is not")

	# closed, and never two faces in one plane, whatever its size
	var holed := []
	var flick := []
	var bays := []
	var looked := 0
	for st in Fence.STYLES.size():
		for size: Vector3 in [Fence.DEFAULT, Vector3(0.7, 2, 0.17), Vector3(9.3, 1.1, 0.1), Vector3(5, 3.4, 0.4)]:
			for more: Dictionary in [{}, {"bend": 90.0}, {"bend": -200.0}, {"cut": [30.0, -45.0]}]:
				var p := piece("edge_privacy", size, more.merged({"style": st * Fence.WOODS.size()}))
				var pl := fence_plan(p)
				var b := Fence.timber(pl)
				looked += 1
				for m: Mesh in [b.beams.mesh()] + b.sets.values().map(func(e: Array) -> Mesh: return e[0]):
					if open_edges(m.get_faces()) > 0:
						holed.append([st, size, more])
				var f := flickers(soup(p))
				if not f.is_empty():
					flick.append([Fence.STYLES[st], size, more, f])
				for i in pl.posts.size() - 1:
					if absf(pl.posts[i + 1] - pl.posts[i] - pl.length / (pl.posts.size() - 1)) > 0.001 or pl.posts[i + 1] - pl.posts[i] > Fence.BAY * 1.5 or absf(pl.posts[0] + pl.length * 0.5) > 0.001:
						bays.append([size, more, pl.posts])
	check(holed.is_empty(), "every board, rail and post is closed all round (%d fences) %s" % [looked, holed.slice(0, 3)])
	check(flick.is_empty(), "...and no two of them lie in one plane %s" % [flick.slice(0, 3)])
	check(bays.is_empty(), "posts at both ends and evenly between, however it is pulled %s" % [bays.slice(0, 2)])

	# joints: one post a corner
	var apart := []
	flick = []
	for st in Fence.STYLES.size():
		for how: Array in [["straight", 0.0], ["cut", 90.0], ["cut", -90.0], ["cut", 45.0], ["cut", -30.0], ["cut", 120.0], ["curve", 90.0], ["curve", -60.0]]:
			var two := onward(st * Fence.WOODS.size(), how[0], how[1])
			var ends := []
			for i in 2:
				var pl := fence_plan(two[i])
				ends.append(Transform3D(Basis.from_euler(MapData.rot_rad(two[i])), MapData.vec(two[i]["pos"])) * Fence._post_at(pl, 0 if i == 1 else pl.posts.size() - 1))
			var turned: float = absf(wrapf(rad_to_deg((ends[0] as Transform3D).basis.get_euler().y - (ends[1] as Transform3D).basis.get_euler().y), -45.0, 45.0))
			if (ends[0] as Transform3D).origin.distance_to((ends[1] as Transform3D).origin) > 0.004 or turned > 0.5 or (ends[1] as Transform3D).basis.x.length() > 0.99:
				apart.append([how, ends[0].origin, ends[1].origin, turned])
			var f := flickers(soup(two[0]) + soup(two[1], 10000))
			if not f.is_empty():
				flick.append([Fence.STYLES[st], how, f])
	check(apart.is_empty(), "where two lengths meet, straight on, mitered or into a curve, their posts stand in one place, the one inside the other %s" % [apart.slice(0, 3)])
	check(flick.is_empty(), "...and nothing flickers there %s" % [flick.slice(0, 3)])

	# solid: nobody sees a gap to shoot or squeeze through, on the flat or on hills
	var hills: Dictionary = Terrain.generate("highlands", 28.0, 5)
	var holder := Node3D.new()
	root.add_child(holder)
	var through := []
	var over := []
	var shots := 0
	var heavy := []
	for land: Dictionary in [{}, hills]:
		for st in Fence.STYLES.size():
			for more: Dictionary in [{}, {"bend": 100.0}]:
				var p := piece("edge_privacy", Vector3(9, 2, 0.17), more.merged({"style": st * Fence.WOODS.size(), "rot": [0, 35, 0], "pos": [3, 0, -2]}))
				var n: Node3D = GroundBlock.from_piece(p)
				n.transform = Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))
				var g := func(_at: Vector3) -> float: return 0.0
				if not land.is_empty():
					var hs = Drape.heights(land)
					n.position.y += Terrain.height_at(land, hs, n.position.x, n.position.z)
					Drape.ground(n, n.transform, land)
					g = func(at: Vector3) -> float: return Terrain.height_at(land, hs, at.x, at.z)
				holder.add_child(n)
				await physics_frame
				await physics_frame
				var space := n.get_world_3d().direct_space_state
				var pl := fence_plan(p)
				for i in 120:
					var s := lerpf(-4.49, 4.49, i / 119.0)
					var way := pl.way(s)
					var q := pl.at(s)
					var mid: Vector3 = n.transform * Vector3(q.x, 0, q.y)
					var out := n.basis * Vector3(-sin(way), 0, cos(way))
					for up: float in [0.05, 0.5, 1.1, 1.5, 1.7, 1.83, 2.2]:
						var from := Vector3(mid.x, g.call(mid) + up, mid.z)
						var hit: bool = not space.intersect_ray(PhysicsRayQueryParameters3D.create(from + out, from - out)).is_empty()
						shots += 1
						if hit != (up < 1.85) and absf(up - 1.83) > (0.0 if land.is_empty() else 0.1):
							(over if hit else through).append([Fence.STYLES[st], more, land.is_empty(), snappedf(s, 0.01), up])
				n.free()
			var long := Fence.plan(40.0, 2.0, 0.17, st * Fence.WOODS.size(), [], Callable() if land.is_empty() else func(x: float, z: float) -> float: return Terrain.height_at(land, Drape.heights(land), x * 0.6, z))
			var b := Fence.timber(long)
			var tris := b.beams.idx.size() / 3
			for e: Array in b.sets.values():
				tris += (e[0] as Mesh).get_faces().size() / 3 * (e[1] as Array).size()
			if tris > 40000:
				heavy.append([Fence.STYLES[st], land.is_empty(), tris])
	holder.free()
	check(through.is_empty(), "solid from the ground to the rail on top in every style, straight and curved, flat and on hills (%d shots) %s" % [shots, through.slice(0, 4)])
	check(over.is_empty(), "...and nothing above it %s" % [over.slice(0, 4)])
	# on a map with land it is only built where it stands (`later`): the same fence, and never none
	var none := []
	for e: Array in [["on hills", hills, 0.0], ["with no land after all", {}, 0.0], ["tipped over", hills, 90.0]]:
		var p := piece("edge_privacy", Vector3(9, 2, 0.17), {"style": 5, "bend": 60.0})
		var xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(e[2])), Vector3(3, 0, -2))
		var two := []
		for later in [true, false]:
			var n: Node3D = GroundBlock.from_piece(p, later)
			if later and not n.find_children("*", "GeometryInstance3D", true, false).is_empty():
				none.append([e[0], "built already"])
			Drape.ground(n, xf, e[1])
			two.append([n.find_children("*", "MeshInstance3D", true, false).map(func(m: MeshInstance3D) -> int: return hash(m.mesh.get_faces())), n.get_node("Body").get_children().map(func(c: CollisionShape3D) -> Transform3D: return c.transform)])
			n.free()
		if two[0] != two[1] or two[0][0].is_empty() or two[0][1].is_empty():
			none.append(e[0])
	check(none.is_empty(), "on a map with land a fence is built once, where it stands, and it is the same fence %s" % [none])
	check(heavy.is_empty(), "40 m of any style is under 40,000 triangles, on hills too %s" % [heavy])
	_gates()


# The fence's gates (Dec 23, privacy_gate.gd): a model that stands in a run of it.
func _gates() -> void:
	var flick := []
	var holed := []
	var off := []
	for st in Fence.STYLES.size():
		var style: int = st * Fence.WOODS.size()
		# (a fence, the gate, a fence, and at the end a gate straight on to another gate)
		var before := piece("edge_privacy", Vector3(2.6, 2, 0.17), {"style": style, "pos": [-2.05, 0, 0]})
		var after := piece("edge_privacy", Vector3(2.6, 2, 0.17), {"style": style, "pos": [2.05, 0, 0]})
		for id: String in [Gate.SHUT, Gate.OPEN, Gate.PUSH]:
			var g := gate_soup(id, style, Vector3.ZERO, 20000)
			var f := flickers(soup(before) + soup(after, 10000) + g[0], 0.0002)   # (less: ends of rails inside the stiles)
			if not f.is_empty():
				flick.append([Fence.STYLES[st], id, f])
			f = flickers(g[0] + gate_soup(id, style, Vector3(Gate.WIDE, 0, 0), 40000)[0], 0.0002)
			if not f.is_empty():
				flick.append([Fence.STYLES[st], id, "two in a row", f])
			if g[1] > 0:
				holed.append([Fence.STYLES[st], id, g[1]])
			var top := 0.0
			for t: Array in g[0]:
				for i in 3:
					top = maxf(top, t[i].y)
			if absf(top - 2.0) > 0.01:
				off.append([Fence.STYLES[st], id, top])
	check(flick.is_empty(), "a gate between two lengths of its fence, or beside another gate, flickers nowhere, in any style %s" % [flick.slice(0, 4)])
	check(holed.is_empty(), "...its timber is closed all round %s" % [holed.slice(0, 4)])
	check(off.is_empty(), "...and it is as tall as the fence %s" % [off.slice(0, 4)])


# One of them as `soup` has a fence, every loose bit of it a part; and how many of its timber's edges are open.
func gate_soup(id: String, style: int, at: Vector3, part: int) -> Array:
	var M := load("res://scripts/models.gd")
	M.set_style({"style": style})
	var n: Node3D = M.instance(id)
	M.set_style({})
	var out := []
	var open := 0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Solid" or not mi.visible:
			continue
		var xf := mi.transform
		var up: Node = mi.get_parent()
		while up != n:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		xf = Transform3D(Basis(), at) * xf
		var faces: PackedVector3Array = mi.mesh.get_faces()
		if mi.name in [&"Frame", &"LeafWood"]:
			open += open_edges(faces)
		var up_to := {}   # (corners that touch are one part)
		var root_of := func(k: Vector3) -> Vector3:
			while up_to[k] != k:
				up_to[k] = up_to[up_to[k]]
				k = up_to[k]
			return k
		var keys := []
		for q in faces:
			var k := (q * 5000.0).round()
			keys.append(k)
			if not up_to.has(k):
				up_to[k] = k
		for i in range(0, faces.size(), 3):
			for j in [1, 2]:
				up_to[root_of.call(keys[i + j])] = root_of.call(keys[i])
		var ids := {}
		for i in range(0, faces.size(), 3):
			var t := [xf * faces[i], xf * faces[i + 1], xf * faces[i + 2]]
			var nn: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
			var r: Vector3 = root_of.call(keys[i])
			if not ids.has(r):
				part += 1
				ids[r] = part
			if nn != Vector3.ZERO:
				out.append(t + [nn, ids[r]])
	n.free()
	return [out, open]
