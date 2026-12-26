# The palms (palms.gd) and the tropical fruit (tropical_fruit.gd), Dec 23: budgets, trunks that are solid where they bend,
# coconuts that hang free of each other, sizes as declared, what can be hidden as and what is scenery, and E actions that
# end exactly as they began. Headless:
#   godot --headless -s res://tests/test_tropics.gd
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Palms = preload("res://scripts/palms.gd")
const Fruit = preload("res://scripts/tropical_fruit.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func triangles(n: Node) -> int:
	var t := 0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		t += mi.mesh.get_faces().size() / 3
	return t


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_palms()
	_fruit()
	_acts()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func _palms() -> void:
	check(HB.TREES.find("palm") == 6 and HB.TREES.slice(-6) == ["palm_curl", "palm_swept", "palm_low", "palm_pair", "palm_tall", "palm_young"], "the first palm keeps its place in the list, the new ones are at the end")
	check(HB.size("palm") == Vector3(6.4, 7.2, 6.4) and HB.Trees.coconut_spots().size() == 4, "...and its size and its four coconuts")
	for kind: String in Palms.PALMS:
		var n: Node3D = HB.make(kind, 0)
		var tris := triangles(n)
		check(tris > 2000 and tris < 40000, "%s: %d triangles" % [kind, tris])
		var box := AABB()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			box = mi.mesh.get_aabb() if box.size == Vector3.ZERO else box.merge(mi.mesh.get_aabb())
		var s: Vector3 = HB.size(kind)
		check(box.position.y >= -0.001 and box.end.y <= s.y + 0.15 and box.end.y > s.y * 0.85, "%s: %.2f m tall, in the %.1f its box says" % [kind, box.end.y, s.y])
		var lying := 0   # (faces pressed onto the ground would flicker with the floor)
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var f := mi.mesh.get_faces()
			for i in range(0, f.size(), 3):
				if maxf(f[i].y, maxf(f[i + 1].y, f[i + 2].y)) < 0.0005:
					lying += 1
		check(lying == 0, "%s: nothing of it lies in the plane of the floor (%d)" % [kind, lying])
		# the solid follows the trunk: a walk up its middle never leaves a capsule, and the bark sticks out of one by no more than a hand
		var out := []
		var shapes := n.find_children("*", "CollisionShape3D", true, false)
		for one: Dictionary in Palms.PALMS[kind]:
			var c := Palms._line(one)
			var long := c.get_baked_length()
			var from := Palms._out(one)
			for i in 60:
				var s_at := lerpf(from, long, i / 59.0)
				var at := c.sample_baked(s_at, true)
				var deep := -9.0
				for cs: CollisionShape3D in shapes:
					deep = maxf(deep, _inside(cs, at))
				if deep < Palms._girth(one, s_at, long) * 0.45 and i < 58:
					out.append(snappedf(deep, 0.001))
		check(out.is_empty(), "%s: solid all the way up its trunk (%d stretches) %s" % [kind, shapes.size(), out.slice(0, 4)])
		var spots: Array = HB.Trees.coconut_spots(kind)
		var bad := 0
		for i in spots.size():
			for j in i:
				var d: Vector3 = spots[i] - spots[j]
				if pow(Vector2(d.x, d.z).length() / 0.21, 2.0) + pow(d.y / 0.26, 2.0) < 1.0:
					bad += 1
			for cs: CollisionShape3D in shapes:
				if _inside(cs, spots[i]) > -0.09:
					bad += 1
		check(bad == 0 and (n.has_node("Coconuts") == not spots.is_empty()), "%s: its %d coconuts hang clear of each other and of the trunk" % [kind, spots.size()])
		n.free()


# How deep `at` is in a capsule (under 0: how far outside).
func _inside(cs: CollisionShape3D, at: Vector3) -> float:
	var cap := cs.shape as CapsuleShape3D
	var p := cs.transform.affine_inverse() * at
	var h := cap.height * 0.5 - cap.radius
	return cap.radius - p.distance_to(Vector3(0, clampf(p.y, -h, h), 0))


func _fruit() -> void:
	var lists: Array = HB.SmallThings.KINDS.filter(func(k): return k.begins_with("fruit_"))
	check(lists == Fruit.SMALL and Fruit.SMALL.all(func(id): return HB.KINDS.get(id, "") == Fruit.SPECS[id][0] and PropLib.is_small(id)), "the small fruit is scenery, under the same names")
	var named := Fruit.SPECS.keys().filter(func(id): return Fruit.SPECS[id][0].begins_with("Banana for size comparison"))
	check(named == ["fruit_banana_giant", "fruit_banana_scale"], "the banana for size comparison comes big and life size")
	for id: String in Fruit.SPECS:
		var v: Node3D = PropLib.make_visual(id)
		var tris := triangles(v)
		v.free()
		var was: Vector3 = Fruit.SPECS[id][1]
		var is_: Vector3 = Fruit.built_size(id)
		check(tris < 14000 and (is_ - was).length() < 0.012, "%s: %d triangles, built %s as declared" % [id, tris, is_.snappedf(0.001)])
		if not PropLib.is_small(id):
			var shows := (is_.x + is_.z) * is_.y * 2.0 / PI
			check(shows >= 0.15, "...shows %.2f m2 from the side: big enough to hide as" % shows)


func _acts() -> void:
	for id: String in Fruit.SPECS:
		var kind := Fruit.act(id)
		if kind == "":
			continue
		var v: Node3D = Fruit.make(id)
		var acts := {}
		for c: Node3D in v.find_children("Act_*", "Node3D", true, false):
			c.set_meta("rest", c.transform)
			c.set_meta("shown", c.visible)
			acts[String(c.name).trim_prefix("Act_")] = c
		var T: float = Fruit.TIME[kind]
		var moved := 0.0
		var sunk := 0.0
		var jump := 0.0
		var last := {}
		var faces := {}
		for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
			faces[mi] = mi.mesh.get_faces()
		for i in 121:
			var t := T * i / 120.0
			Fruit.pose(id, acts, t)
			for n: String in acts:
				var nd: Node3D = acts[n]
				var spot := nd.transform * Vector3(0.1, 0.3, 0.1)   # (a point on it: turning on the spot counts as well)
				moved = maxf(moved, spot.distance_to((nd.get_meta("rest") as Transform3D) * Vector3(0.1, 0.3, 0.1)))
				if last.has(n) and nd.visible and (last[n] as Array)[1]:
					jump = maxf(jump, spot.distance_to((last[n] as Array)[0]))
				last[n] = [spot, nd.visible]
			if i % 6 == 0:
				for mi: MeshInstance3D in faces:
					if _shown(mi, v):
						var xf := _to(mi, v)
						var f: PackedVector3Array = faces[mi]
						for q in range(0, f.size(), 30):
							sunk = minf(sunk, (xf * f[q]).y)
		var home := acts.keys().all(func(n): return (acts[n] as Node3D).transform.is_equal_approx(acts[n].get_meta("rest")) and acts[n].visible == acts[n].get_meta("shown"))
		check(home and moved > 0.01 and Fruit.VERBS.has(kind) and not Fruit.sounds(kind).is_empty(), "%s: E (%s) moves it, and it ends exactly as it was" % [id, Fruit.VERBS.get(kind, "")])
		check(sunk > -0.03 and jump < 0.2, "...never into the floor (%.3f) and never in a jerk (%.2f m)" % [sunk, jump])
		v.free()


func _shown(n: Node3D, top: Node3D) -> bool:
	var c: Node = n
	while c != top:
		if not (c as Node3D).visible:
			return false
		c = c.get_parent()
	return true


func _to(n: Node3D, top: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var c: Node = n
	while c != top:
		xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf
