# The ash daylight theme (Ted, Dec 22: concept L3 "as-is"): its scenery and sky (ash_day.gd, graphics.gd), the stone tree, the
# slabs, the pillar and the flame-grass (ash_stone.gd), and the flagstones with lava in the cracks (ground_block.gd).
#   godot --headless --fixed-fps 60 -s res://tests/test_ash_day.gd
extends SceneTree

const Backdrop = preload("res://scripts/backdrop.gd")
const MapData = preload("res://scripts/map_data.gd")
const Graphics = preload("res://scripts/graphics.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const AshStone = preload("res://scripts/ash_stone.gd")
const MapEdge = preload("res://scripts/map_edge.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const HIGH_TRIS := 42000   # (the budget is "about 40k" and "about 20k")
const LOW_TRIS := 21000
const JUMP := 1.18            # m a plain jump clears (5.6 m/s against 13.2 m/s2)
const LEDGES := {"slab_ledge_low": 0.9, "slab_ledge_mid": 1.8, "slab_ledge_high": 3.4}
const SOFT := ["flame_grass", "flame_grass_strip"]

var fails := 0
var passes := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
	else:
		fails += 1
		print("FAIL: ", what)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_lists()
	_scenery()
	await _sky()
	await _pieces()
	await _notches()
	_pillars()
	await _forest()
	_flags()
	print("%d passed, %d failed" % [passes, fails])
	print("ALL PASSED" if fails == 0 else "FAILED")
	quit(1 if fails > 0 else 0)


func _lists() -> void:
	check(Backdrop.KINDS == MapData.BACKDROPS and Backdrop.NAMES.size() == Backdrop.KINDS.size() and "ash_day" in Backdrop.KINDS, "the scenery lists agree and have ash_day")
	check(MapData.clean({"backdrop": "ash_day", "pieces": []})["backdrop"] == "ash_day", "a map keeps its ash_day scenery")


static func tris(n: Node) -> int:
	var t := 0
	for mi in n.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = mi.mesh if mi is MeshInstance3D else (mi.multimesh.mesh if mi is MultiMeshInstance3D and mi.multimesh != null else null)
		if m == null:
			continue
		var one := 0
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var idx = a[Mesh.ARRAY_INDEX]
			one += (idx.size() if idx != null and idx.size() > 0 else a[Mesh.ARRAY_VERTEX].size()) / 3
		t += one * (mi.multimesh.instance_count if mi is MultiMeshInstance3D else 1)
	return t


func _scenery() -> void:
	var was: int = Graphics.quality
	for c: Array in [[0, 37.0, 0.0], [1, 37.0, 0.0], [2, 37.0, 0.0], [2, 10.0, 0.0], [2, 70.0, 0.0], [2, 30.0, 31.0]]:
		Graphics.quality = c[0]
		var n: Node3D = Backdrop.make("ash_day", c[1], "Ash test", c[2])
		root.add_child(n)
		var t := tris(n)
		check(t > 3000 and t <= (LOW_TRIS if c[0] == 0 else HIGH_TRIS), "scenery %s: %d triangles" % [c, t])
		check(n.find_children("*", "CollisionObject3D", true, false).is_empty(), "scenery %s: nothing to stand on" % [c])
		check(n.find_children("*", "GeometryInstance3D", true, false).all(func(g): return g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "scenery %s: no shadows" % [c])
		var towers: Array = n.get_meta("tower_at", [])
		check(towers.size() >= 3 and towers.all(func(p: Vector3) -> bool: return maxf(absf(p.x), absf(p.z)) > float(c[1]) + 6.0), "scenery %s: the towers stand past the walls" % [c])
		check(n.has_meta("fire_tower_at") and n.find_child("TowerFire", true, false) != null, "scenery %s: one of them burns" % [c])
		# (nothing pokes up inside the walls: the map's own floor is there)
		var inside := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if not mi.name in ["Ground", "Slabs", "Towers", "Stumps"]:
				continue
			for s in mi.mesh.get_surface_count():
				for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var w := mi.transform * v
					if maxf(absf(w.x), absf(w.z)) < float(c[1]) + 0.9 and w.y > 0.02:
						inside += 1
		check(inside == 0, "scenery %s: nothing stands inside the walls (%d points)" % [c, inside])
		n.free()
	var a: Node3D = Backdrop.make("ash_day", 37.0, "Same")
	var b: Node3D = Backdrop.make("ash_day", 37.0, "Same")
	check(a.get_meta("tower_at") == b.get_meta("tower_at"), "the same map has the same scenery on every screen")
	a.free()
	b.free()
	Graphics.quality = was


func _sky() -> void:
	var g: Node = Graphics.new()
	root.add_child(g)
	await process_frame
	g.set_weather("cloudy")
	g.set_time_of_day("day")
	var get_all := func() -> Array:
		return [g.sun.light_color, g.sun.light_energy, g.fill.light_color, g.fill.light_energy, g.env.fog_light_color, g.env.fog_density, g.env.ambient_light_energy,
				g.env.tonemap_exposure, g.env.adjustment_saturation, g.sky_mat.get_shader_parameter("top_color"), g.sky_mat.get_shader_parameter("cloud_amount"), g.sky_mat.get_shader_parameter("overcast")]
	var before: Array = get_all.call()
	g.set_scenery_ash(true)
	var horizon: Vector3 = g.sky_mat.get_shader_parameter("horizon_color")
	check(horizon.x > 0.6 and absf(horizon.x - horizon.z) < 0.12, "the ash sky is pale and grey (%s)" % horizon)
	var day: float = g.sun.light_energy + g.env.ambient_light_energy
	g.set_time_of_day("night")
	var night: Vector3 = g.sky_mat.get_shader_parameter("horizon_color")
	check(night.x < horizon.x * 0.5 and g.sun.light_energy + g.env.ambient_light_energy < day, "...and night is still night (%s)" % night)
	g.set_time_of_day("day")
	g.set_scenery_ash(false)
	check(str(get_all.call()) == str(before), "switched off, the sky is as it was")
	g.queue_free()


func _pieces() -> void:
	check((LEDGES.keys() + SOFT + ["stone_tree"]).all(func(k): return AshStone.KINDS.has(k)), "every kind with a check of its own below is still there to be checked")
	for look_q in [0, 2]:
		Graphics.quality = look_q
		for kind: String in AshStone.KINDS:
			check(HollowBuildings.KINDS.get(kind) == AshStone.KINDS[kind] and HollowBuildings.scalable(kind), "%s is a building kind and can be resized" % kind)
			var n: Node3D = HollowBuildings.make(kind, 0)
			root.add_child(n)
			await physics_frame
			await physics_frame
			var shapes := n.find_children("*", "CollisionShape3D", true, false).filter(func(s): return s.get_parent().collision_layer & 1)   # (a box only for clicking in Creative is on no layer)
			check((shapes.is_empty() or kind not in SOFT) and (not shapes.is_empty() or kind in SOFT), "%s: %d solid shapes" % [kind, shapes.size()])
			var box := AABB()
			var first := true
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh != null and not mi.has_meta("no_collide"):
					var bb := mi.transform * mi.mesh.get_aabb()
					box = bb if first else box.merge(bb)
					first = false
			var sz: Vector3 = HollowBuildings.size(kind)
			check(not first or kind in SOFT, "%s: there is something of it to measure" % kind)
			if not first and kind not in SOFT:
				check(absf(box.end.y - sz.y) < 0.6 and absf(box.size.x - sz.x) < 1.5 and absf(box.size.z - sz.z) < 1.5, "%s is as big as it says (%s, says %s)" % [kind, box, sz])
			var space := root.get_world_3d().direct_space_state
			if LEDGES.has(kind):
				# the top is flat enough to walk on, and at the height the ledge promises
				var low := INF
				var high := -INF
				for gx in 5:
					for gz in 5:
						var q := PhysicsRayQueryParameters3D.create(Vector3((gx - 2) * sz.x * 0.17, 9, (gz - 2) * sz.z * 0.17), Vector3((gx - 2) * sz.x * 0.17, -1, (gz - 2) * sz.z * 0.17), 1)
						var hit := space.intersect_ray(q)
						var y: float = hit["position"].y if hit else -9.0
						low = minf(low, y)
						high = maxf(high, y)
				check(low > LEDGES[kind] - 0.2 and high < LEDGES[kind] + 0.2, "%s: its top is %.2f to %.2f m up" % [kind, low, high])
			if kind == "stone_tree":
				var spots: Array = AshStone.hollows()
				var free := 0
				for s: Vector3 in spots:
					var cap := CapsuleShape3D.new()
					cap.radius = 0.35
					cap.height = 1.7
					var sq := PhysicsShapeQueryParameters3D.new()
					sq.shape = cap
					sq.collision_mask = 1
					sq.transform = Transform3D(Basis(), Vector3(s.x, 0.9, s.z))
					var fits := space.intersect_shape(sq).is_empty()
					# (and a way out: from the hollow straight away from the trunk, a player's width)
					sq.motion = Vector3(s.x, 0, s.z).normalized() * 7.0
					var out: PackedFloat32Array = space.cast_motion(sq)
					if fits and out[0] >= 0.99:
						free += 1
				check(spots.size() >= 4 and free == spots.size(), "the stone tree: %d of %d hollows take a whole angel and have a way out" % [free, spots.size()])
			if kind == "charred_hollow":
				# a small demon stands in the split trunk and walks out of its front; an angel is too wide for the split
				var at: Vector3 = AshStone.hollows(kind)[0]
				var got := []
				for who: Array in [[0.231, 1.122], [0.35, 1.7]]:
					var cap := CapsuleShape3D.new()
					cap.radius = who[0]
					cap.height = who[1]
					var sq := PhysicsShapeQueryParameters3D.new()
					sq.shape = cap
					sq.collision_mask = 1
					sq.transform = Transform3D(Basis(), Vector3(at.x, float(who[1]) * 0.5 + 0.04, at.z))
					var fits := space.intersect_shape(sq).is_empty()
					sq.motion = Vector3(0, 0, 3.0)
					got.append([fits, space.cast_motion(sq)[0]])
				check(got[0][0] and got[0][1] >= 0.99, "the split trunk: a small demon fits inside and can walk out (%s)" % [got[0]])
				check(got[1][1] < 0.9, "the split trunk: an angel can't walk in or out of it (%s)" % [got[1]])
			n.free()
	Graphics.quality = 2
	check(LEDGES["slab_ledge_low"] < JUMP and LEDGES["slab_ledge_mid"] - LEDGES["slab_ledge_low"] < JUMP and LEDGES["slab_ledge_mid"] > JUMP
			and LEDGES["slab_ledge_high"] - LEDGES["slab_ledge_mid"] > JUMP, "low can be jumped, mid from a low one, high from neither")
	# fair on every quality: the flame-grass covers as much on Low
	for kind: String in SOFT:
		var area := []
		for q in [0, 2]:
			Graphics.quality = q
			var n: Node3D = HollowBuildings.make(kind, 0)
			area.append(tris(n))
			n.free()
		check(area[0] == area[1], "%s is as thick on Low as on High (%s)" % [kind, area])


# People running, jumping and dashing about on a mound at random, 45 s each: hardly anybody ends up held fast between two of its
# stones. (Dec 22: 29 of them did before the stones' solids spread at the foot and the worst notches were pegged.)
func _notches() -> void:
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	gs.shape = BoxShape3D.new()
	(gs.shape as BoxShape3D).size = Vector3(60, 2, 60)
	gs.position.y = -1.0
	ground.add_child(gs)
	root.add_child(ground)
	var all := 0
	var told := []
	for c: Array in [["slab_mound_large", 1.0], ["slab_mound_small", 1.0], ["slab_mound_small", 1.1]]:
		var piece: Node3D = HollowBuildings.make(c[0], 0)
		piece.scale = Vector3.ONE * float(c[1])
		root.add_child(piece)
		var held: Array = await _walk_about(HollowBuildings.size(c[0]) * float(c[1]), 40, 2700)
		all += held.size()
		told.append("%s x%.1f: %d %s" % [c[0], c[1], held.size(), held.map(func(p: Vector3) -> Vector3: return (p / float(c[1])).snapped(Vector3.ONE * 0.01))])
		piece.free()
		await physics_frame
	print("held fast on the mounds: ", all)
	check(all <= 4, "40 people running about on each of three mounds for 45 s: %d of them ended up held fast (4 at most). %s" % [all, told])
	# (Dec 24: hopping inside the split trunk they hung themselves on the solid of a branch nobody can see in there)
	var trunk: Node3D = HollowBuildings.make("charred_hollow", 0)
	root.add_child(trunk)
	var room: Vector3 = AshStone.hollows("charred_hollow")[0]
	var hung: Array = await _walk_about(Vector3.ONE * 1.5, 40, 1800, [0.231, 1.122], Vector3(room.x, 0.05, room.z))
	trunk.free()
	check(hung.is_empty(), "40 small demons hopping about in the split trunk for 30 s: %d of them ended up held fast %s" % [hung.size(), hung.slice(0, 4)])
	# the same among the roots and splinters of the burnt trees (Dec 24)
	all = 0
	told = []
	for kind: String in ["charred_snag", "charred_leaning", "charred_hollow", "charred_fallen", "charred_stump"]:
		var piece: Node3D = HollowBuildings.make(kind, 0)
		root.add_child(piece)
		var held: Array = await _walk_about(HollowBuildings.size(kind), 30, 1800)
		all += held.size()
		told.append("%s: %d %s" % [kind, held.size(), held.map(func(p: Vector3) -> Vector3: return p.snapped(Vector3.ONE * 0.01))])
		piece.free()
		await physics_frame
	ground.free()
	print("held fast at the burnt trees: ", all)
	check(all <= 4, "30 people running about at each of the five burnt trees for 30 s: %d of them ended up held fast (4 at most). %s" % [all, told])


# Where they were held (hardly moving for 2.5 s, and unable to: unstick.gd); each starts afresh then.
# from: they start here and not round about, and once they're 2.5 m off.
func _walk_about(sz: Vector3, n: int, ticks: int, who := [0.35, 1.7], from := Vector3.INF) -> Array:
	var Unstick := load("res://scripts/unstick.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var reach := maxf(sz.x, sz.z) * 0.5 + 1.0
	var cap := CapsuleShape3D.new()
	cap.radius = who[0]
	cap.height = who[1]
	var sits := Transform3D(Basis(), Vector3.UP * cap.height * 0.5)
	var start := func(c: CharacterBody3D) -> void:
		var a := rng.randf() * TAU
		c.global_position = from if from != Vector3.INF else Vector3(cos(a) * reach, 0.05, sin(a) * reach)
		c.velocity = Vector3.ZERO
	var them := []
	for i in n:
		var c := CharacterBody3D.new()
		c.collision_layer = 0
		c.floor_max_angle = deg_to_rad(50.0)
		var cs := CollisionShape3D.new()
		cs.shape = cap
		cs.position.y = cap.height * 0.5
		c.add_child(cs)
		root.add_child(c)
		start.call(c)
		them.append({"body": c, "way": 0.0, "left": 0, "jump": false, "run": 0.0, "dash": 0, "up": 0.0, "at": Vector3.INF, "since": 0})
	var held := []
	for t in ticks:
		for s: Dictionary in them:
			var c: CharacterBody3D = s["body"]
			if from != Vector3.INF and c.global_position.distance_to(from) > 2.5:
				start.call(c)
			if s["left"] <= 0:
				s["left"] = rng.randi_range(15, 80)
				var to := Vector3(rng.randf_range(-0.5, 0.5) * sz.x, 0, rng.randf_range(-0.5, 0.5) * sz.z) - c.global_position
				s["way"] = atan2(to.z, to.x) if rng.randf() < 0.6 or to.length() > reach + 3.0 else rng.randf() * TAU
				s["jump"] = rng.randf() < 0.45
				s["run"] = 9.6 if rng.randf() < 0.7 else 6.0
				s["dash"] = 18 if rng.randf() < 0.12 else 0
				s["up"] = rng.randf_range(-0.2, 0.7)
			s["left"] -= 1
			var dir := Vector3(cos(s["way"]), 0, sin(s["way"]))
			if s["dash"] > 0:
				s["dash"] -= 1
				c.velocity = (dir + Vector3.UP * float(s["up"])).normalized() * 24.0
			else:
				var level := Vector3(c.velocity.x, 0, c.velocity.z).move_toward(dir * float(s["run"]), 1.0 if c.is_on_floor() else 0.4)
				var vy := c.velocity.y - 13.2 / 60.0 * (1.5 if c.velocity.y < 0.0 else 1.0)
				if c.is_on_floor():
					vy = 5.6 if s["jump"] and t % 25 < 3 else 0.0
				c.velocity = level + Vector3.UP * vy
			c.move_and_slide()
			if c.global_position.distance_to(s["at"]) > 0.1:
				s["at"] = c.global_position
				s["since"] = t
			elif t - int(s["since"]) > 150:
				s["since"] = t
				if Unstick.wedged(root.get_world_3d(), cap, sits, c.global_position):
					held.append(c.global_position)
					start.call(c)
		await physics_frame
	for s: Dictionary in them:
		s["body"].free()
	return held


# On the island no leaning pillar's overhang comes within a body's width of the wall (what was between them held people).
func _pillars() -> void:
	var m: Dictionary = MapData.load_file("res://maps/ash_island.json")
	var edge: RefCounted = MapEdge.of(m)
	var near := INF
	var n := 0
	for p: Dictionary in m["pieces"]:
		if p.get("kind", "") == "stone_pillar_leaning":
			n += 1
			near = minf(near, MapEdge.FACE - edge.past(MapData.vec(p["pos"]).x, MapData.vec(p["pos"]).z))
	check(n >= 12 and near > 2.35, "the island's %d leaning pillars stand clear of its wall (%.2f m from the nearest one's middle)" % [n, near])


# The island's dead forest (Ted, Dec 24): it is there, nobody can move it by accident in Creative, and it stands in nobody's way:
# no prop and no start in a trunk, and every spot of the path free for an angel.
func _forest() -> void:
	var m: Dictionary = MapData.load_file("res://maps/ash_island.json")
	var count := {}
	var loose := []
	var trees := []
	for p: Dictionary in m["pieces"]:
		if (p["type"] == "prop") == p.get("locked", false):
			loose.append(p)
		var kind: String = p.get("kind", "")
		if kind.begins_with("charred"):
			count[kind] = int(count.get(kind, 0)) + 1
			var piece: Node3D = HollowBuildings.make(kind, 0)
			piece.position = MapData.vec(p["pos"])
			piece.rotation_degrees = MapData.vec(p["rot"])
			piece.scale = MapData.vec(p["size"])
			root.add_child(piece)
			trees.append(piece)
	check(count.size() == 5 and trees.size() >= 30, "the dead forest stands on the island: %s" % [count])
	check(loose.is_empty(), "everything on the island is locked but its props, and those are loose (%d pieces are not so: %s)" % [loose.size(), loose.slice(0, 3)])
	await physics_frame
	await physics_frame
	var space := root.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	var angel := CapsuleShape3D.new()
	angel.radius = 0.35
	angel.height = 1.7
	var bad := []
	var path := 0
	for p: Dictionary in m["pieces"]:
		var at: Vector3 = MapData.vec(p["pos"])
		if p["type"] == "prop":
			var d: Vector3 = PropLib.dims(p["prop"])
			var box := BoxShape3D.new()
			box.size = d
			q.shape = box
			q.transform = Transform3D(Basis.from_euler(MapData.vec(p.get("rot", [0, 0, 0])) * PI / 180.0), at + Vector3.UP * (d.y * 0.5 + 0.02))
			if not space.intersect_shape(q, 1).is_empty():
				bad.append("%s at %s" % [p["prop"], at])
		elif p["type"] in ["angel_spawn", "demon_spawn"]:
			q.shape = angel
			q.transform = Transform3D(Basis(), at + Vector3.UP * 0.9)
			if not space.intersect_shape(q, 1).is_empty():
				bad.append("%s at %s" % [p["type"], at])
		elif p["type"] == "ground" and int(p["look"]) == GroundBlock.KINDS.keys().find("lava_flags"):
			var rows: PackedStringArray = str(p["cells"]).split("/")
			var cell: float = p["cell"]
			q.shape = angel
			for j in rows.size():
				for i in rows[j].length():
					if rows[j][i] == "0":
						continue
					path += 1
					var o := Vector3((i + 0.5 - rows[j].length() * 0.5) * cell, 0.95, (j + 0.5 - rows.size() * 0.5) * cell)
					q.transform = Transform3D(Basis(), at + o)
					if not space.intersect_shape(q, 1).is_empty():
						bad.append("the path at %s" % (at + o))
	check(path > 500 and bad.is_empty(), "no prop, no start and none of the path's %d spots is inside a tree (%s)" % [path, bad.slice(0, 5)])
	for t: Node3D in trees:
		t.free()


func _flags() -> void:
	var keys: Array = GroundBlock.KINDS.keys()
	check(keys.has("lava_flags") and keys.find("lava_flags") > keys.find("granite") and "lava_flags" in GroundBlock.HELL, "the lava flagstones are a hell ground, added at the end")
	for q in [0, 2]:
		Graphics.quality = q
		var n: Node3D = GroundBlock.from_piece({"type": "ground", "look": keys.find("lava_flags"), "size": [6, 0.1, 6], "cells": "111/101/111", "cell": 2.0, "edge": 0.3, "smooth": 0.5})
		check(n != null and n.find_children("*", "MeshInstance3D", true, false).size() > 0 and n.find_children("*", "CollisionShape3D", true, false).size() > 0, "a path of them can be cut to shape")
		if n != null:
			n.free()
