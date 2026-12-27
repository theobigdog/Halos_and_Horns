# The Day Care's giant wooden railway: a peg at every piece's head, a hole cut right through at its foot, and any piece fits any
# other (Dec 26: the joint was a line drawn on top, a bit away from where two pieces meet). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_toy_track.gd
# Cuts the pieces as they are drawn at half their height and lays the next one against each, both kinds, in every order.
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const Shapes = preload("res://scripts/day_care_shapes.gd")
const NAMES := ["straight", "bend"]

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


static func _drawn(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is Node3D:
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		for v in (n as MeshInstance3D).mesh.get_faces():
			out.append(xf * v)
	for c in n.get_children():
		_drawn(c, xf, out)


# Where the drawn faces go through a height: pairs of points, seen from above.
static func _cut(tris: PackedVector3Array, y: float, xf := Transform3D()) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, tris.size(), 3):
		var t := [xf * tris[i], xf * tris[i + 1], xf * tris[i + 2]]
		var hit := []
		for j in 3:
			var a: Vector3 = t[j]
			var b: Vector3 = t[(j + 1) % 3]
			if (a.y - y) * (b.y - y) < 0.0:
				var p := a.lerp(b, (y - a.y) / (b.y - a.y))
				hit.append(Vector2(p.x, p.z))
		if hit.size() == 2 and (hit[0] as Vector2).distance_to(hit[1]) > 0.0001:
			out.append_array([hit[0], hit[1]])
	return out


static func _away(p: Vector2, line: PackedVector2Array) -> float:
	var best := INF
	for i in range(0, line.size(), 2):
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return best


static func _points(line: PackedVector2Array, every := 0.02) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, line.size(), 2):
		var n := maxi(ceili(line[i].distance_to(line[i + 1]) / every), 1)
		for j in n + 1:
			out.append(line[i].lerp(line[i + 1], j / float(n)))
	return out


func _run() -> void:
	var tris := []
	for look in 2:
		var n: Node3D = HB.make("dc_track", look)
		root.add_child(n)
		await process_frame
		var f := PackedVector3Array()
		_drawn(n, Transform3D(), f)
		tris.append(f)
		var lone := _lone_edges(f, Shapes.track_end(look, 1).affine_inverse())
		check(lone == 0, "the %s is closed all round (%d edges with one face)" % [NAMES[look], lone])
		check(f.size() / 3 < 4000, "...and light (%d triangles)" % (f.size() / 3))
		var low := INF
		var high := -INF
		for v in f:
			low = minf(low, v.y)
			high = maxf(high, v.y)
		check(absf(low) < 0.001 and absf(high - Shapes.TRACK_H) < 0.001, "...from %.3f to %.3f m" % [low, high])
		_solid(n, look)
		n.queue_free()
	for a in 2:
		var line := _cut(tris[a], 0.05)
		for b in 2:
			# the next one's foot at this one's head
			var next := Shapes.track_end(a, 1) * Shapes.track_end(b, 0).affine_inverse()
			var other := _cut(tris[b], 0.05, next)
			var end := Shapes.track_end(a, 1)
			var inv := end.affine_inverse()
			var peg := PackedVector2Array()
			for p in _points(line):
				if (inv * Vector3(p.x, 0, p.y)).x > 0.03:
					peg.append(p)
			var least := INF
			var most := 0.0
			for p in peg:
				var d := _away(p, other)
				least = minf(least, d)
				most = maxf(most, d)
			var what := "%s to %s" % [NAMES[a], NAMES[b]]
			check(peg.size() > 60, "%s: a peg stands out of the one (%d points)" % [what, peg.size()])
			check(least > 0.009 and most < 0.02, "%s: ...and there is a hairline round it in the other, no more (%.1f to %.1f mm)" % [what, least * 1000.0, most * 1000.0])
			var reach := 0.0
			var wide := 0.0
			for p in peg:
				var q := inv * Vector3(p.x, 0, p.y)
				reach = maxf(reach, q.x)
				wide = maxf(wide, absf(q.z))
			check(absf(reach - 0.93) < 0.01 and absf(wide - 0.33) < 0.01, "%s: ...a round head on a short neck (%.2f m out, %.2f m wide)" % [what, reach, wide * 2.0])
			# their ends: a hair apart, all the way across
			var gap := INF
			var worst := 0.0
			for p in _points(line):
				var q := inv * Vector3(p.x, 0, p.y)
				if absf(q.x) < 0.02 and absf(q.z) > 0.25 and absf(q.z) < 1.19:
					var d := _away(p, other)
					gap = minf(gap, d)
					worst = maxf(worst, d)
			check(gap > 0.006 and worst < 0.014, "%s: ...the boards end a hair apart (%.1f to %.1f mm)" % [what, gap * 1000.0, worst * 1000.0])
			check(_shared(tris[a], tris[b], next) == 0, "%s: ...and no face of one lies in a face of the other" % what)
	_day_care()
	print("%d failures" % failures if failures > 0 else "ALL PASS")
	quit(1 if failures > 0 else 0)


# Edges that only one face has, but for those that lie along others (a long edge met by two short ones).
# (And but for the peg's root, which stands on the whole face of the board's head.)
static func _lone_edges(f: PackedVector3Array, head: Transform3D) -> int:
	var had := {}
	var spots := {}   # (corners less than 0.4 mm apart are one)
	for i in range(0, f.size(), 3):
		var k := []
		for j in 3:
			var c := Vector3i((f[i + j] * 2000.0).floor())
			var found = null
			for n in 27:
				var near: Vector3i = c + Vector3i(n % 3, n / 3 % 3, n / 9) - Vector3i.ONE
				if spots.has(near) and (spots[near] as Vector3).distance_to(f[i + j]) < 0.0004:
					found = near
			if found == null:
				found = c
				spots[c] = f[i + j]
			k.append(found)
		if k[0] == k[1] or k[1] == k[2] or k[0] == k[2]:
			continue
		for j in 3:
			var a: Vector3i = k[j]
			var b: Vector3i = k[(j + 1) % 3]
			var key := [a, b] if a < b else [b, a]
			had[key] = int(had.get(key, 0)) + (1 if a < b else -1)
	var left := had.keys().filter(func(e: Array) -> bool: return had[e] != 0)
	var lone := 0
	for e: Array in left:
		# covered end to end by others that lie along it?
		var a: Vector3 = spots[e[0]]
		var b: Vector3 = spots[e[1]]
		var spans := []
		for o: Array in left:
			if o == e:
				continue
			var ok := true
			var s := []
			for p: Vector3i in o:
				var q: Vector3 = spots[p]
				var t := (q - a).dot(b - a) / (b - a).length_squared()
				ok = ok and q.distance_to(a.lerp(b, t)) < 0.001
				s.append(clampf(t, 0.0, 1.0))
			if ok and absf(s[0] - s[1]) > 0.0001:
				spans.append([minf(s[0], s[1]), maxf(s[0], s[1])])
		spans.sort()
		var to := 0.0
		for s: Array in spans:
			if s[0] <= to + 0.01:
				to = maxf(to, s[1])
		if to < 0.99 and not [a, b].all(func(p: Vector3) -> bool: return absf((head * p).x + Shapes.END) < 0.0005 and absf((head * p).z) < 0.2):
			lone += 1
			if lone <= 8:
				print("      open: %.3v to %.3v" % [a, b])
	return lone


# Pairs of faces, one of each, that lie in one plane over one another near the joint, looking the same way.
static func _shared(a: PackedVector3Array, b: PackedVector3Array, xf: Transform3D) -> int:
	var n := 0
	var bs := []
	for i in range(0, b.size(), 3):
		var t := [xf * b[i], xf * b[i + 1], xf * b[i + 2]]
		var u: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
		if u.length() > 1e-7:
			bs.append([t, u.normalized()])
	for i in range(0, a.size(), 3):
		var u := (a[i + 1] - a[i]).cross(a[i + 2] - a[i])
		if u.length() < 1e-7:
			continue
		u = u.normalized()
		var x := u.cross(Vector3.UP if absf(u.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := u.cross(x)
		var pa := PackedVector2Array()
		for j in 3:
			pa.append(Vector2(a[i + j].dot(x), a[i + j].dot(y)))
		for e: Array in bs:
			if (e[1] as Vector3).dot(u) < 0.9999 or absf(((e[0][0] as Vector3) - a[i]).dot(u)) > 0.0015:
				continue
			var pb := PackedVector2Array()
			for p: Vector3 in e[0]:
				pb.append(Vector2(p.dot(x), p.dot(y)))
			for over: PackedVector2Array in Geometry2D.intersect_polygons(pa, pb):
				var area := 0.0
				for j in over.size():
					area += over[j].cross(over[(j + 1) % over.size()]) * 0.5
				if absf(area) > 0.0001:
					n += 1
	return n


# Its solid: the board as thick as it is drawn, and the peg stands out of it, never above it.
func _solid(n: Node3D, look: int) -> void:
	var out := 0.0
	var high := 0.0
	var inv := Shapes.track_end(look, 1).affine_inverse()
	for cs: CollisionShape3D in n.find_children("*", "CollisionShape3D", true, false):
		var pts := PackedVector3Array()
		if cs.shape is ConvexPolygonShape3D:
			pts = (cs.shape as ConvexPolygonShape3D).points
		elif cs.shape is BoxShape3D:
			var h := (cs.shape as BoxShape3D).size * 0.5
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					for sz: float in [-1.0, 1.0]:
						pts.append(h * Vector3(sx, sy, sz))
		for p in pts:
			var q: Vector3 = n.global_transform.affine_inverse() * cs.global_transform * p
			out = maxf(out, (inv * q).x)
			high = maxf(high, q.y)
	check(absf(out - 0.93) < 0.03 and absf(high - Shapes.TRACK_H) < 0.001, "...and as solid as it looks, peg and all (%.2f m past its end, %.3f m high)" % [out, high])


# The Day Care's own railway: every head at a foot, all the way round.
func _day_care() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://maps/day_care.json"))
	var heads := []
	var feet := []
	for p: Dictionary in d["pieces"]:
		if p.get("kind") != "dc_track":
			continue
		var r: Array = p.get("rot", [0, 0, 0])
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(r[1]))), Vector3(p["pos"][0], p["pos"][1], p["pos"][2]))
		heads.append(xf * Shapes.track_end(int(p.get("look", 0)), 1))
		feet.append(xf * Shapes.track_end(int(p.get("look", 0)), 0))
	var bad := 0
	var off := 0.0
	for h: Transform3D in heads:
		var best := INF
		for f: Transform3D in feet:
			if h.basis.x.dot(f.basis.x) > 0.999:
				best = minf(best, h.origin.distance_to(f.origin))
		off = maxf(off, best)
		if best > 0.004:
			bad += 1
	check(heads.size() == 14 and bad == 0, "the Day Care's railway: all %d pegs are in the next one's hole (%.1f mm off at most)" % [heads.size(), off * 1000.0])
