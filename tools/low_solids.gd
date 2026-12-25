# Finds what a building or a structure draws below head height that nothing solid stands behind: a rack, a crate or a cask somebody
# walks into or sinks through. (tools/make_roof_solids.gd looks at everything over 2 m; this is the rest, indoors and out.) Each piece
# is looked at from above on a 5 cm grid, layer by layer, its drawn surfaces against its solid ones. It only reports: thin or soft
# things (a rope, a cloth, a puddle, a heap of leaves) are listed too, so look before giving anything a solid.
#   godot --headless --fixed-fps 60 -s res://tools/low_solids.gd -- [--kinds=tavern,barn] [--models=medieval/] [--looks=0,1] [--part=0/3]
# --kinds: walk-in and other "building" pieces (left out with --models: none; left out with nothing: all but the plants)
# --models: structures of the model lists whose name begins with this ("all": every one)   --part=n/m: every m-th of them, for lanes
# One line a find. LOW: something to stand on (piece#look, its area, the height of its top, how far down to something solid, its box from
# above, the mesh it is in). SIDE: something to walk into (the area of the face, its heights, its box), such as an open crate's boards.
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const Models = preload("res://scripts/models.gd")
const ORG := Vector3(300, 0, 300)
const DRAWN := 1 << 19
const CELL := 0.05
const LOW := 0.16        # m: lower than this it is a step or a mat
const HIGH := 2.2        # m: over this it is make_roof_solids.gd's
const GAP := 0.16        # m: this far over something solid is fine
const FLAT := 0.6        # the least upward a surface may face and still be stood on
const AREA := 0.05       # m2: smaller finds are left out

var space: PhysicsDirectSpaceState3D
var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	_run.call_deferred()


# What's drawn, and which mesh each stretch of triangles comes from (not what moves by a script, or is only light and smoke).
static func faces(n: Node, xf: Transform3D, out: PackedVector3Array, from: Array) -> void:
	if n is Node3D:
		if not (n as Node3D).visible or n.get_script() != null:
			return
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s)
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null and ("blend_add" in (m as ShaderMaterial).shader.code or "unshaded" in (m as ShaderMaterial).shader.code):
				continue
			if m is BaseMaterial3D and (m as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
			from.append([out.size() / 3, str(n.name)])
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_INDEX] != null:
				for i: int in a[Mesh.ARRAY_INDEX]:
					out.append(xf * v[i])
			else:
				for p in v:
					out.append(xf * p)
	for c in n.get_children():
		faces(c, xf, out, from)


func _look(name: String, node: Node3D) -> void:
	var f := PackedVector3Array()
	var from := []
	faces(node, Transform3D(), f, from)
	if f.is_empty():
		node.free()
		return
	root.add_child(node)
	node.global_position += ORG
	var body := StaticBody3D.new()
	body.collision_layer = DRAWN
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(f)
	cs.shape = shape
	body.add_child(cs)
	root.add_child(body)
	body.global_position = ORG
	await physics_frame
	await physics_frame
	space = node.get_world_3d().direct_space_state
	var box := AABB(f[0], Vector3.ZERO)
	for v in f:
		box = box.expand(v)
	var hit := {}   # [cell x, cell z] -> [[y, how far down to something solid, mesh], ...]
	var q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, DRAWN)
	var s := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
	var pt := PhysicsPointQueryParameters3D.new()
	pt.collision_mask = 1
	for ix in range(floori(maxf(box.position.x, -14.0) / CELL), ceili(minf(box.end.x, 14.0) / CELL) + 1):
		for iz in range(floori(maxf(box.position.z, -14.0) / CELL), ceili(minf(box.end.z, 14.0) / CELL) + 1):
			var at := ORG + Vector3(ix * CELL + 0.0013, minf(box.end.y + 1.0, HIGH), iz * CELL + 0.0017)
			var to := Vector3(at.x, LOW, at.z)
			for layer in 10:
				q.from = at
				q.to = to
				var d := space.intersect_ray(q)
				if d.is_empty():
					break
				var p: Vector3 = d["position"]
				at.y = p.y - 0.03
				if at.y <= LOW:
					break
				if (d["normal"] as Vector3).y < FLAT:
					continue
				pt.position = p - Vector3.UP * 0.015
				if not space.intersect_point(pt, 1).is_empty():
					continue
				s.from = p + Vector3.UP * 0.12
				s.to = p + Vector3.DOWN * 6.0
				var u := space.intersect_ray(s)
				var g: float = p.y - (u["position"] as Vector3).y if not u.is_empty() else p.y
				if g > GAP:
					var key := Vector2i(ix, iz)
					if not hit.has(key):
						hit[key] = []
					hit[key].append([p.y, g, int(d.get("face_index", -1))])
	# neighbours at about one height are one find
	var seen := {}
	for c: Vector2i in hit:
		for li in (hit[c] as Array).size():
			if seen.has(Vector3i(c.x, c.y, li)):
				continue
			var todo := [Vector3i(c.x, c.y, li)]
			seen[todo[0]] = true
			var n := 0
			var lo := Vector2(INF, INF)
			var hi := -lo
			var top := -INF
			var drop := 0.0
			var where := {}
			while not todo.is_empty():
				var k: Vector3i = todo.pop_back()
				var e: Array = hit[Vector2i(k.x, k.y)][k.z]
				n += 1
				lo = lo.min(Vector2(k.x, k.y) * CELL)
				hi = hi.max(Vector2(k.x, k.y) * CELL)
				top = maxf(top, e[0])
				drop += e[1]
				var m := "?"
				for r: Array in from:
					if int(r[0]) <= int(e[2]):
						m = r[1]
				where[m] = int(where.get(m, 0)) + 1
				for w: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
					var o := Vector2i(k.x, k.y) + w
					if hit.has(o):
						for lj in (hit[o] as Array).size():
							var ok := Vector3i(o.x, o.y, lj)
							if not seen.has(ok) and absf(float(hit[o][lj][0]) - float(e[0])) < 0.16:
								seen[ok] = true
								todo.append(ok)
			if n * CELL * CELL >= AREA:
				print("LOW %s  %.2f m2  top %.2f  drop %.2f  x %.2f..%.2f z %.2f..%.2f  %s" % [name, n * CELL * CELL, top, drop / n, lo.x, hi.x, lo.y, hi.y, " ".join(where.keys())])
	_sides(name, box, from)
	body.queue_free()
	node.queue_free()
	await process_frame


# The same from the four sides, at every 15 cm up to an angel's chest: drawn faces with nothing solid within a hand's width.
func _sides(name: String, box: AABB, from: Array) -> void:
	var q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, DRAWN)
	var s := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
	var pt := PhysicsPointQueryParameters3D.new()
	pt.collision_mask = 1
	for side in 4:
		var dir: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][side]
		var across: Vector3 = dir.abs().cross(Vector3.UP).abs()
		var a0 := maxf(box.position.dot(across), -14.0)
		var a1 := minf(box.end.dot(across), 14.0)
		var hit := {}   # [cell across, height] -> [[depth, mesh face], ...]
		for ia in range(floori(a0 / CELL), ceili(a1 / CELL) + 1):
			for ih in range(1, 9):
				var y := ih * 0.15 + 0.013
				if y > box.end.y:
					break
				var line := ORG + across * (ia * CELL + 0.0013) + Vector3.UP * y
				var d0 := -16.0
				for layer in 12:
					q.from = line + dir * d0
					q.to = line + dir * 16.0
					var d := space.intersect_ray(q)
					if d.is_empty():
						break
					var p: Vector3 = d["position"]
					var at := (p - line).dot(dir)
					d0 = at + 0.03
					if (d["normal"] as Vector3).dot(dir) > -0.6:
						continue
					pt.position = p + dir * 0.012
					if not space.intersect_point(pt, 1).is_empty():
						continue
					s.from = p - dir * 0.12
					s.to = p + dir * 0.12
					if not space.intersect_ray(s).is_empty():
						continue
					pt.position = s.from
					if not space.intersect_point(pt, 1).is_empty():
						continue
					var key := Vector2i(ia, ih)
					if not hit.has(key):
						hit[key] = []
					hit[key].append([at, int(d.get("face_index", -1))])
		var seen := {}
		for c: Vector2i in hit:
			for li in (hit[c] as Array).size():
				if seen.has(Vector3i(c.x, c.y, li)):
					continue
				var todo := [Vector3i(c.x, c.y, li)]
				seen[todo[0]] = true
				var n := 0
				var lo := Vector3(INF, INF, INF)
				var hi := -lo
				var where := {}
				while not todo.is_empty():
					var k: Vector3i = todo.pop_back()
					var e: Array = hit[Vector2i(k.x, k.y)][k.z]
					n += 1
					var v := Vector3(k.x * CELL, k.y * 0.15, float(e[0]))
					lo = lo.min(v)
					hi = hi.max(v)
					var m := "?"
					for r: Array in from:
						if int(r[0]) <= int(e[1]):
							m = r[1]
					where[m] = int(where.get(m, 0)) + 1
					for w: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var o := Vector2i(k.x, k.y) + w
						if hit.has(o):
							for lj in (hit[o] as Array).size():
								var ok := Vector3i(o.x, o.y, lj)
								if not seen.has(ok) and absf(float(hit[o][lj][0]) - float(e[0])) < 0.12:
									seen[ok] = true
									todo.append(ok)
				if n * CELL * 0.15 >= AREA * 1.5 and hi.x - lo.x >= 0.15 and hi.y > lo.y:
					var sg := 1.0 if side % 2 == 0 else -1.0
					var de := [lo.z * sg, hi.z * sg]
					de.sort()
					var ax := "z" if side < 2 else "x"
					print("SIDE %s  %.2f m2  y %.2f..%.2f  %s %.2f..%.2f  %s %.2f..%.2f  seen going %s%s  %s" % [name, n * CELL * 0.15, lo.y, hi.y, ax, lo.x, hi.x, "x" if side < 2 else "z", de[0], de[1], "+" if side % 2 == 0 else "-", "x" if side < 2 else "z", " ".join(where.keys())])


func _run() -> void:
	var looks := str(args.get("looks", "0")).split(",")
	var todo := []
	if args.has("models"):
		for id: String in Models.ids():
			if str(args["models"]) == "all" or id.begins_with(str(args["models"])):
				todo.append(["model", id])
	if args.has("kinds") or not args.has("models"):
		for kind: String in (HB.KINDS.keys() if not args.has("kinds") else Array(str(args["kinds"]).split(","))):
			if not kind in HB.PLANTS or args.has("kinds"):
				todo.append(["building", kind])
	var part := str(args.get("part", "0/1")).split("/")
	var n := 0
	for i in todo.size():
		if i % int(part[1]) != int(part[0]):
			continue
		for l in looks:
			n += 1
			var name := "%s#%s" % [todo[i][1], l]
			await _look(name, HB.make(todo[i][1], int(l)) if todo[i][0] == "building" else Models.make_structure(todo[i][1], Vector3.ONE, int(l)))
	print("%d pieces looked at" % n)
	OS.kill(OS.get_process_id())
