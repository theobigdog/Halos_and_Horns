# Hedges, curbs, fences and the rows of houses at a map's edge (Dec 22).
#   godot --headless --fixed-fps 60 -s res://tests/test_edges.gd
# No hedge has a hole to see in by, at any size, bend or cut. A row of houses is solid where it is drawn, and nobody gets
# over it. The stretchable curb is the curb pieces' own (its corners: test_corners.gd).
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const RunBend = preload("res://scripts/run_bend.gd")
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
	await _match()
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
	check(set_of.call(mi.mesh) == set_of.call((old.get_child(0) as MeshInstance3D).mesh) and mi.material_override == (old.get_child(0) as MeshInstance3D).material_override, "the stretchable curb is the curb piece's own shape and concrete")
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
	var kept := MapData.clean(MapData.from_text(MapData.to_text(MapData.clean({"pieces": [piece("edge_curb", Vector3(3, 0.45, 0.45), {"wear": 4, "bend": 90.0, "color": "#ffcc22"})]}))))["pieces"][0] as Dictionary
	check(kept.get("wear") == 4 and kept.get("bend") == 90.0 and kept.get("color") == "#ffcc22", "...and its condition, bend and color are saved")
