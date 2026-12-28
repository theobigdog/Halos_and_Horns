# The tree house's looks (Dec 27: tree_house_looks.gd): whatever one of them is dressed up as, it is the same thing to climb, stand on and get into.
#   godot --headless -s res://tests/test_tree_house_looks.gd [-- --looks=3,4]
# Every look is laid over the first: the same deck, stair, railing, walls and openings to bump into; nothing drawn stands in the doorway or a window;
# the roof one sees is the roof one lands on; every look under 40,000 triangles and in the two materials the game has warmed up.
extends SceneTree

const Pieces = preload("res://scripts/everything_must_go_pieces.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Looks = preload("res://scripts/building_looks.gd")
const MapData = preload("res://scripts/map_data.gd")
const P = preload("res://scripts/tree_house_looks_parts.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")
const MOST := 40000
const ROOF := 4            # how many of the first look's solids are its roof (they come last)

var fails := 0
var done := 0


func check(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	fails += 0 if ok else 1


func _initialize() -> void:
	_go.call_deferred()


# A solid as words: what it is, how big, where.
static func _said(cs: CollisionShape3D) -> String:
	var t := cs.transform
	var s := cs.shape
	var at := str(t.origin.snapped(Vector3.ONE * 0.001) + Vector3.ZERO) + str((t.basis.x + t.basis.y * 2.0 + t.basis.z * 4.0).snapped(Vector3.ONE * 0.001) + Vector3.ZERO)
	if s is BoxShape3D:
		return "box %s %s" % [(s as BoxShape3D).size.snapped(Vector3.ONE * 0.001), at]
	if s is CylinderShape3D:
		return "cylinder %.3f %.3f %s" % [(s as CylinderShape3D).radius, (s as CylinderShape3D).height, at]
	var pts := Array((s as ConvexPolygonShape3D).points).map(func(p: Vector3) -> String: return str((t * p).snapped(Vector3.ONE * 0.001) + Vector3.ZERO))
	pts.sort()
	return "hull " + " ".join(pts)


func _go() -> void:
	var names: Array = Pieces.looks("tree_house")
	check(names.size() == 10 and names[0] == "Patched boards", "ten looks, the one it came with still the first (%s)" % [names])
	check(Looks.names("tree_house") == names and names.all(func(n: String) -> bool: return names.count(n) == 1), "Creative lists them, no two alike")
	check(names.filter(func(n: String) -> bool: return n.begins_with("Heavenly")).size() == 3 and names.filter(func(n: String) -> bool: return n.begins_with("Hellish")).size() == 3, "three heavenly, three hellish")
	var map: Dictionary = MapData.clean({"size": 30.0, "pieces": [{"type": "building", "kind": "tree_house", "pos": [0, 0, 0], "look": 9}, {"type": "building", "kind": "tree_house", "pos": [9, 0, 0]}]})
	check(int(map["pieces"][0].get("look", 0)) == 9 and int(map["pieces"][1].get("look", 0)) == 0, "a map keeps the last of them, and an old map its first")
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--looks="):
			only = Array(a.trim_prefix("--looks=").split(",")).map(func(x: String) -> int: return int(x))
	var first := _solids(0)
	var frame := first.slice(0, first.size() - ROOF)
	var seen := {}
	for i in names.size():
		if not only.is_empty() and not i in only:
			continue
		await _look(i, names[i], frame, seen)
	check(done == (names.size() if only.is_empty() else only.size()), "every look was gone through to its end (%d)" % done)   # (a script that does not parse stops them one by one)
	print("ALL PASSED: 0 failure(s)" if fails == 0 else "SOME FAILED: %d failure(s)" % fails)
	quit(1 if fails else 0)


func _solids(look: int) -> Array:
	var n: Node3D = HB.make("tree_house", look)
	var out := n.find_children("*", "CollisionShape3D", true, false).map(func(c: CollisionShape3D) -> String: return _said(c))
	n.free()
	return out


func _look(i: int, called: String, frame: Array, seen: Dictionary) -> void:
	var n: Node3D = HB.make("tree_house", i)
	root.add_child(n)
	var mi: MeshInstance3D = n.find_children("Mesh", "MeshInstance3D", true, false)[0]
	var mesh: ArrayMesh = mi.mesh
	var tris := 0
	var odd := 0
	var faces := PackedVector3Array()
	var stuff := []
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		tris += arr[Mesh.ARRAY_INDEX].size() / 3
		for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
			odd += 0 if v.is_finite() else 1
		for v: Vector3 in arr[Mesh.ARRAY_NORMAL]:
			odd += 0 if v.is_finite() and absf(v.length() - 1.0) < 0.05 else 1
		for e: int in arr[Mesh.ARRAY_INDEX]:
			faces.append(arr[Mesh.ARRAY_VERTEX][e])
		stuff.append(mesh.surface_get_material(s))
	var box := mesh.get_aabb()
	check(tris < MOST and tris > 5000 and odd == 0, "%s: %d triangles, every corner and normal in order (%d not)" % [called, tris, odd])
	check(stuff.all(func(m: Material) -> bool: return m in [S.material(false), S.material(true)]), "%s: in the two warmed-up materials (%d draws)" % [called, stuff.size()])
	check(box.position.x > -2.0 and box.end.x < 2.0 and box.position.z > -3.3 and box.end.z < 2.75 and box.position.y > -0.06 and box.end.y < 5.8, "%s: on the ground it always took (%s to %s)" % [called, box.position.snapped(Vector3.ONE * 0.01), box.end.snapped(Vector3.ONE * 0.01)])
	var key := hash(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	check(not seen.has(key), "%s: a shape of its own" % called)
	seen[key] = i
	var its := _solids(i)
	var gone := frame.filter(func(x: String) -> bool: return not x in its)
	check(gone.is_empty(), "%s: deck, stair, railing, walls and openings as solid as the first look's (%d of %d) %s" % [called, frame.size() - gone.size(), frame.size(), gone.slice(0, 2)])
	await physics_frame
	await physics_frame
	var space := root.get_world_3d().direct_space_state
	var drawn := TriangleMesh.new()
	drawn.create_from_faces(faces)
	# nobody bumps into anything new: a body as big as an opening goes in, one as tall as the door stands anywhere inside
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	q.shape = b
	var hits := 0
	b.size = Vector3(0.80, 1.36, 0.40)
	for z: float in [P.WZ1 + 0.35, P.WZ1 + 0.1, P.WZ1, P.WZ1 - 0.1, P.WZ1 - 0.35]:
		q.transform = Transform3D(Basis(), Vector3(0, P.DECK + 0.71, z))
		hits += space.intersect_shape(q).size()
	b.size = Vector3(0.40, 0.56, 0.64)
	for sx: float in [-1.0, 1.0]:
		for x: float in [0.1, 0.0, -0.1, -0.35]:   # (the railing is a step outside)
			q.transform = Transform3D(Basis(), Vector3(sx * (P.WX + x), P.DECK + 0.92, P.WM))
			hits += space.intersect_shape(q).size()
	b.size = Vector3(0.40, 1.50, 0.40)
	for x: float in [-0.88, -0.45, 0.0, 0.45, 0.88]:
		for z: float in [P.WZ0 + 0.26, P.WM, P.WZ1 - 0.26]:
			q.transform = Transform3D(Basis(), Vector3(x, P.DECK + 0.78, z))
			hits += space.intersect_shape(q).size()
	check(hits == 0, "%s: in by the door and both windows, and upright everywhere inside (%d in the way)" % [called, hits])
	# ...and sees nothing there that it goes through: rays across each opening
	var across := 0
	var at := ""
	for u in 9:
		for v in 9:
			var fu := (u + 0.5) / 9.0
			var fv := (v + 0.5) / 9.0
			var a := Vector3(lerpf(-0.405, 0.405, fu), lerpf(P.DECK + 0.04, P.DECK + 1.395, fv), 0)
			var hit := drawn.intersect_segment(a + Vector3(0, 0, P.WZ1 - 0.20), a + Vector3(0, 0, P.WZ1 + 0.24))
			if not hit.is_empty():
				across += 1
				at += " " + str((hit["position"] as Vector3).snapped(Vector3.ONE * 0.01)) if at.length() < 200 else ""
			var c := Vector3(0, lerpf(P.DECK + 0.645, P.DECK + 1.195, fv), P.WM + lerpf(-0.325, 0.325, fu))
			for sx: float in [-1.0, 1.0]:
				hit = drawn.intersect_segment(c + Vector3(sx * (P.WX - 0.20), 0, 0), c + Vector3(sx * (P.WX + 0.20), 0, 0))
				if not hit.is_empty():
					across += 1
					at += " " + str((hit["position"] as Vector3).snapped(Vector3.ONE * 0.01)) if at.length() < 200 else ""
	# (the first one has always had a wall board five centimeters into either window: nobody bumps into that, and it stays as it is)
	check(across == 0 or i == 0, "%s: nothing drawn stands in the doorway or a window (%d of 243 rays)%s" % [called, across, at])
	# the deck and the stair look as high as they are
	var off := 0.0
	var where := Vector3.ZERO
	for x: float in [-1.28, -0.85, -0.3, 0.4, 1.28]:
		for z: float in [-0.35, -0.6, -0.8]:
			var d := _off(drawn, Vector3(x, P.DECK, z))
			if d > off:
				off = d
				where = Vector3(x, 0, z)
	check(off < 0.03, "%s: the deck is drawn where one stands (%.3f m off at most, at %s)" % [called, off, where])
	off = 0.0
	for t in range(1, 10):
		off = maxf(off, _off(drawn, Vector3(P.SX + 0.1, P.DECK * t / 10.0, P.Z1 + P.RUN * (1.0 - t / 10.0) - 0.03)))
	check(off < 0.03, "%s: nine treads up the same slope (%.3f m off at most)" % [called, off])
	# the roof: what one lands on is what one sees
	var rays := 0
	var wrong := 0
	var worst := ""
	for ix in 25:
		for iz in 21:
			var x := lerpf(-1.55, 1.55, ix / 24.0) + 0.013
			var z := lerpf(-3.05, -0.45, iz / 20.0) + 0.011
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 7.0, z), Vector3(x, P.EAVE - 0.3, z)))
			var see := drawn.intersect_segment(Vector3(x, 7.0, z), Vector3(x, P.EAVE - 0.3, z))
			if hit.is_empty() and see.is_empty():
				continue
			rays += 1
			var hy: float = -9.0 if hit.is_empty() else (hit["position"] as Vector3).y
			var sy: float = -9.0 if see.is_empty() else (see["position"] as Vector3).y
			if absf(hy - sy) > 0.12:   # (a finial, a leaf or a thorn may stick up; it must be few)
				wrong += 1
				if worst.length() < 160:
					worst += " (%.2f, %.2f: solid %.2f, seen %.2f)" % [x, z, hy, sy]
	check(rays > 150 and wrong < rays * 0.10, "%s: the roof is solid where it is drawn (%d of %d places more than 12 cm apart)%s" % [called, wrong, rays, worst])
	n.free()
	await physics_frame
	done += 1


# How far what is drawn at `p` lies from it, seen from above: the nearest of four places two centimeters round it (there are cracks between boards).
func _off(drawn: TriangleMesh, p: Vector3) -> float:
	var best := 9.0
	for q: Vector3 in [Vector3(0.021, 0, 0.004), Vector3(-0.017, 0, 0.013), Vector3(0.006, 0, 0.023), Vector3(-0.011, 0, -0.019)]:
		var h := drawn.intersect_ray(p + q + Vector3(0, 0.3, 0), Vector3.DOWN)
		if not h.is_empty():
			best = minf(best, absf((h["position"] as Vector3).y - p.y))
	return best
