# Round corners, and a strip cut off a side (two notes of a map builder, Dec 22). A piece may carry:
#   "round"  how far its corners are rounded, in percent: 0 square (left out), 100 a circle or an oval. One number for all
#            four, or [NW, NE, SE, SW] (its own corners: north is its -z side, as "straight" has it). Ground, water and ice.
#   "crop"   [N, E, S, W]: metres taken off each side. "pos" and "size" stay the whole block's, so the pattern, the stall
#            lines and the wheel stops that are left stay exactly where they were. Ground only.
# Rounded first, then cropped, so half a circle is a circle with its half cut away. Not for edgings, borders, foam, clouds,
# books or a grave's mound (`takes`).
#
# What is left is always one convex outline (`Plan.poly`), and everything comes from it: the drawn mesh, the solid, the map
# where grounds blend (ground_mix.gd), where things may stand. A plain block with round corners is made anew, its shoulder
# carried round the curve; anything else (painted squares, a ragged or smoothed edge, a crop) is the finished mesh cut along
# the outline, with an upright wall put in under each cut, so it is square to the edge and meets a neighbour with no seam.
# The curve is chords no more than 1 mm off the true line, the same on every graphics setting (players stand on it).
extends RefCounted

const LEFT := 0.1          # m: what a crop always leaves of a block
const OFF := 0.001         # m: how far a chord may be from the curve
const EPS := 0.0001
const MOST_SIDES := 10     # corners of the top of one solid part (the physics engine loses count past 16 on a face)
const SMALL := 0.2         # m: something this small may lean over a cut; bigger, it goes when the cut crosses it

static var _made := {}     # key -> mesh
static var _plans := {}    # size and shape -> Plan


# ---- the piece's keys ----

static func takes(p: Dictionary) -> bool:
	return p.get("type", "ground") in ["ice", "water"] or takes_crop(p)


static func takes_crop(p: Dictionary) -> bool:
	if p.get("type", "ground") != "ground":
		return false
	var GB: GDScript = load("res://scripts/ground_block.gd")
	var kind: String = GB.KINDS.keys()[clampi(int(p.get("look", 0)), 0, GB.KINDS.size() - 1)]
	return not kind in GB.EDGINGS and kind != "grave_mound"


static func on(p: Dictionary) -> bool:
	return (p.has("round") or p.has("crop")) and takes(p)


# Its corners, 0 to 1 each: NW, NE, SE, SW.
static func corners(p: Dictionary) -> PackedFloat32Array:
	var v = p.get("round", 0)
	var out := PackedFloat32Array([0, 0, 0, 0])
	for i in 4:
		var one = v[i] if v is Array and v.size() == 4 else (v if not v is Array else 0)
		out[i] = clampf(float(one) / 100.0, 0.0, 1.0) if typeof(one) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(one)) else 0.0
	return out


# What is taken off each side: N, E, S, W, metres. (At least LEFT is left; the second of two that meet gives way.)
static func crops(p: Dictionary, size: Vector3) -> PackedFloat32Array:
	var v = p.get("crop", [])
	var out := PackedFloat32Array([0, 0, 0, 0])
	if v is Array and v.size() == 4:
		for i in 4:
			if typeof(v[i]) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v[i])):
				out[i] = maxf(snappedf(float(v[i]), 0.01), 0.0)
	for i in 2:   # (N against S, E against W)
		var room := maxf((size.z if i == 0 else size.x) - LEFT, 0.0)
		out[i] = minf(out[i], room)
		out[i + 2] = minf(out[i + 2], room - out[i])
	return out


# MapData.clean: the two keys as they should be, only where they say something.
static func clean(p: Dictionary, c: Dictionary) -> void:
	if p.has("round") and takes(c):
		var r := corners(p)
		var whole := []
		for v in r:
			whole.append(roundi(v * 100.0))
		if whole.all(func(v): return v == whole[0]):
			if whole[0] > 0:
				c["round"] = whole[0]
		else:
			c["round"] = whole
	if p.has("crop") and takes_crop(c):
		var a: Array = c["size"]
		var k := crops(p, Vector3(float(a[0]), float(a[1]), float(a[2])))
		if k[0] + k[1] + k[2] + k[3] > 0.0:
			c["crop"] = [snappedf(k[0], 0.01), snappedf(k[1], 0.01), snappedf(k[2], 0.01), snappedf(k[3], 0.01)]


# What a crop leaves of a block, in its own x and z.
static func area(size: Vector3, crop: PackedFloat32Array) -> Rect2:
	return Rect2(-size.x * 0.5 + crop[3], -size.z * 0.5 + crop[0], size.x - crop[1] - crop[3], size.z - crop[0] - crop[2])


# Is this point of the block (its own x and z) on it, at least `margin` from its edge?
static func covers(p: Dictionary, size: Vector3, at: Vector2, margin := 0.0) -> bool:
	if not area(size, crops(p, size) if p.has("crop") else PackedFloat32Array([0, 0, 0, 0])).grow(-margin + 0.00001).has_point(at):
		return false
	return not p.has("round") or plan_of(p, size).out(at.x, at.y) <= -margin


# ---- the outline ----

class Bend:
	var i := 0                # NW, NE, SE, SW
	var c := Vector2.ZERO     # the middle its curve turns about
	var sg := Vector2.ONE     # which way it points
	var r := Vector2.ZERO     # its reach along x and z
	var n := 0                # chords
	var pts := PackedVector2Array()     # n + 1 points, clockwise seen from above (as the whole outline runs)
	var nrm := PackedVector2Array()     # the curve's own direction there
	var arc := PackedFloat32Array()     # how far along the outline each is
	var pn := PackedVector2Array()      # each chord's outward direction, and how far out it lies
	var pd := PackedFloat32Array()

	# The chord this point is outside of (-1: none).
	func beyond(x: float, z: float) -> int:
		var qx := (x - c.x) * sg.x
		var qz := (z - c.y) * sg.y
		if qx <= 0.0 or qz <= 0.0:
			return -1
		var a := atan2(qz / r.y, qx / r.x) / (PI * 0.5)   # 0 on its x side, 1 on its z side
		var k := clampi(int((a if i == 0 or i == 2 else 1.0 - a) * n), 0, n - 1)
		return k if pn[k].x * x + pn[k].y * z - pd[k] > EPS else -1


class Plan:
	var size := Vector3.ONE
	var rounded := false
	var crop := PackedFloat32Array([0, 0, 0, 0])
	var cropped := false
	var rect := Rect2()              # what the crop leaves
	var corner: Array[Bend] = []   # the rounded ones
	var poly := PackedVector2Array() # what is left, clockwise seen from above
	var key := ""

	# How far outside the rounded corners (x, z) is, in metres (inside: less than 0; well inside, or no rounded corner near:
	# far less). The distance to an ellipse, near enough: right on the line, and within a hand's breadth of it.
	func out(x: float, z: float) -> float:
		var most := -1e6
		for k in corner:
			var qx := (x - k.c.x) * k.sg.x
			var qz := (z - k.c.y) * k.sg.y
			if qx > 0.0 and qz > 0.0:
				most = maxf(most, _from(qx, qz, k.r))
			elif qx > -k.r.x and qz > -k.r.y:   # (beside the corner: how far in from the side it runs into)
				most = maxf(most, maxf(qx - k.r.x, qz - k.r.y))
		return most

	static func _from(qx: float, qz: float, r: Vector2) -> float:
		var a := sqrt(qx * qx / (r.x * r.x) + qz * qz / (r.y * r.y))
		var b := sqrt(qx * qx / (r.x * r.x * r.x * r.x) + qz * qz / (r.y * r.y * r.y * r.y))
		return maxf(a * (a - 1.0) / b, -minf(r.x, r.y)) if b > 0.0001 and a > 0.05 else -minf(r.x, r.y)


static func plan_of(p: Dictionary, size: Vector3) -> Plan:
	return plan(size, corners(p) if p.has("round") else PackedFloat32Array([0, 0, 0, 0]), crops(p, size) if p.has("crop") and takes_crop(p) else PackedFloat32Array([0, 0, 0, 0]))


# How far a corner reaches along x and z for its share t: small, a quarter circle; then ever nearer to the whole oval.
static func reach(size: Vector3, t: float) -> Vector2:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var m := minf(hx, hz)
	return Vector2(m * t * (1.0 - t) + hx * t * t, m * t * (1.0 - t) + hz * t * t)


static func plan(size: Vector3, shares: PackedFloat32Array, crop: PackedFloat32Array) -> Plan:
	var key := "%.3f|%.3f|%s|%s" % [size.x, size.z, shares, crop]
	if _plans.has(key) and is_equal_approx(_plans[key].size.y, size.y):
		return _plans[key]
	var o := Plan.new()
	o.size = size
	o.crop = crop
	o.cropped = crop[0] + crop[1] + crop[2] + crop[3] > 0.0
	o.rect = area(size, crop)
	o.key = key
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var pts := PackedVector2Array()
	var run := 0.0
	var last := Vector2.INF
	for i in 4:
		var sg: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][i]
		if shares[i] <= 0.0:
			var at := Vector2(hx * sg.x, hz * sg.y)
			run = 0.0   # (a square corner hides where the soil's pattern starts again)
			last = at
			pts.append(at)
			continue
		o.rounded = true
		var k := Bend.new()
		k.i = i
		k.sg = sg
		k.r = reach(size, shares[i]).max(Vector2.ONE * minf(0.085, minf(hx, hz)))
		k.c = Vector2((hx - k.r.x) * sg.x, (hz - k.r.y) * sg.y)
		k.n = clampi(ceili(PI * 0.5 / (2.0 * acos(1.0 - minf(OFF / maxf(k.r.x, k.r.y), 0.5)))), 10, 64)
		for j in k.n + 1:
			var f := float(j) / k.n
			var a := PI * 0.5 * (f if i == 0 or i == 2 else 1.0 - f)
			var ca := 0.0 if absf(a - PI * 0.5) < 0.00001 else cos(a)
			var sa := 0.0 if a < 0.00001 else sin(a)
			var at := k.c + Vector2(ca * k.r.x * sg.x, sa * k.r.y * sg.y)
			if last != Vector2.INF:
				run += last.distance_to(at)
			last = at
			k.pts.append(at)
			k.nrm.append(Vector2(ca / k.r.x * sg.x, sa / k.r.y * sg.y).normalized())
			k.arc.append(run)
			pts.append(at)
		for j in k.n:
			var d := (k.pts[j + 1] - k.pts[j]).normalized()
			var pn := Vector2(d.y, -d.x)
			k.pn.append(pn)
			k.pd.append(pn.dot(k.pts[j]))
		o.corner.append(k)
	o.poly = _tidy(clip_rect(pts, o.rect) if o.cropped else pts)
	if _plans.size() > 200:
		_plans.clear()
	_plans[key] = o
	return o


# The part of a convex outline inside a rectangle.
static func clip_rect(pts: PackedVector2Array, r: Rect2) -> PackedVector2Array:
	pts = clip_line(pts, Vector2(0, -1), -r.position.y)
	pts = clip_line(pts, Vector2(1, 0), r.end.x)
	pts = clip_line(pts, Vector2(0, 1), r.end.y)
	return clip_line(pts, Vector2(-1, 0), -r.position.x)


# ...and the part of it on the near side of a line (n . p <= d).
static func clip_line(pts: PackedVector2Array, n: Vector2, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := pts.size()
	for i in m:
		var a := pts[i]
		var b := pts[(i + 1) % m]
		var fa := n.dot(a) - d
		var fb := n.dot(b) - d
		if fa <= 0.0:
			out.append(a)
		if (fa < 0.0 and fb > 0.0) or (fa > 0.0 and fb < 0.0):
			var at := a.lerp(b, fa / (fa - fb))
			if n.x != 0.0 and n.y == 0.0:   # (exactly on it)
				at.x = d * n.x
			elif n.x == 0.0:
				at.y = d * n.y
			out.append(at)
	return out


static func bounds(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r


static func _tidy(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		if out.is_empty() or out[-1].distance_to(p) > 0.0005:
			out.append(p)
	while out.size() > 1 and out[0].distance_to(out[-1]) <= 0.0005:
		out.remove_at(out.size() - 1)
	return out


# Rectangles of a block (Rect2, its own x and z) with only what is inside the outline: Rect2s still where they are whole,
# or cut square, and PackedVector2Arrays along a curve.
static func over(rects: Array, o: Plan) -> Array:
	var out := []
	for r: Rect2 in rects:
		var c := r.intersection(o.rect)
		if not c.has_area():
			continue
		var whole := true
		for k in o.corner:
			for v in [c.position, Vector2(c.end.x, c.position.y), c.end, Vector2(c.position.x, c.end.y)]:
				if k.beyond(v.x, v.y) >= 0:
					whole = false
		if whole:
			out.append(c)
			continue
		var pts := _tidy(clip_rect(o.poly, c))
		if pts.size() >= 3:
			out.append(pts)
	return out


# Would a block with these squares (rows of 0 and 1) have none of them in sight? Those past its curves and crops don't count:
# such a block is drawn and solid nowhere, and couldn't even be clicked to delete it.
static func bare(p: Dictionary, grid: Array) -> bool:
	var a: Array = p["size"]
	var size := Vector3(float(a[0]), float(a[1]), float(a[2]))
	var cell := float(p.get("cell", 1.0))
	var o: Plan = plan_of(p, size) if on(p) else null
	for z in grid.size():
		for x in grid[z].size():
			if grid[z][x] and (o == null or not over([Rect2(-size.x * 0.5 + x * cell, -size.z * 0.5 + z * cell, cell, cell)], o).is_empty()):
				return false
	return true


# For a ragged or smoothed block (GroundBlock._build_shaped): how far in from the round corners each of its fine squares'
# middle is, metres (less than 0: outside; far in, or no corner near: a lot). A corner between two sides kept straight keeps a
# clean curve (the cut alone), and one beside a single straight side goes over to it by degrees.
static func inwards(o: Plan, xs: PackedFloat32Array, zs: PackedFloat32Array, straight: int, edge: float) -> PackedFloat32Array:
	var nx := xs.size() - 1
	var nz := zs.size() - 1
	var out := PackedFloat32Array()
	out.resize(nx * nz)
	out.fill(1e6)
	for k in o.corner:
		var kept_x := straight & (8 if k.sg.x < 0.0 else 2) != 0
		var kept_z := straight & (1 if k.sg.y < 0.0 else 4) != 0
		if kept_x and kept_z:
			continue
		for j in nz:
			var qz := ((zs[j] + zs[j + 1]) * 0.5 - k.c.y) * k.sg.y
			if qz <= 0.0:
				continue
			for i in nx:
				var qx := ((xs[i] + xs[i + 1]) * 0.5 - k.c.x) * k.sg.x
				if qx <= 0.0:
					continue
				var d := -Plan._from(qx, qz, k.r)
				if kept_x or kept_z:
					var a := atan2(qz / k.r.y, qx / k.r.x) / (PI * 0.5)   # (0 by its x side, 1 by its z side)
					d += smoothstep(0.45, 1.0, a if kept_z else 1.0 - a) * maxf(edge, 0.5) * 1.5
				out[j * nx + i] = d
	return out


# ---- the solid ----

# The collision shapes for these parts of a block (`over`'s), from y0 up to y1: boxes, and along a curve upright slabs of it
# with few enough corners each for the physics engine to stand things on.
static func shapes(parts: Array, y0: float, y1: float) -> Array[CollisionShape3D]:
	var out: Array[CollisionShape3D] = []
	for e in parts:
		if e is Rect2:
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(e.size.x, y1 - y0, e.size.y)
			cs.shape = box
			cs.position = Vector3(e.position.x + e.size.x * 0.5, (y0 + y1) * 0.5, e.position.y + e.size.y * 0.5)
			out.append(cs)
			continue
		for slab: PackedVector2Array in slabs(e):
			var pts := PackedVector3Array()
			for v in slab:
				pts.append(Vector3(v.x, y0, v.y))
				pts.append(Vector3(v.x, y1, v.y))
			var cs := CollisionShape3D.new()
			var hull := ConvexPolygonShape3D.new()
			hull.points = pts
			cs.shape = hull
			out.append(cs)
	return out


# A convex outline in slices across z, each with at most MOST_SIDES corners.
static func slabs(poly: PackedVector2Array) -> Array:
	if poly.size() <= MOST_SIDES:
		return [poly]
	var zs := []
	for p in poly:
		zs.append(p.y)
	zs.sort()
	var out := []
	var each := MOST_SIDES - 4   # (the outline's own corners in a slice; the two cuts add up to four)
	var i := 0
	var z0: float = zs[0]
	while i < zs.size() - 1:
		i = mini(i + each, zs.size() - 1)
		var z1: float = zs[i]
		if zs.size() - 1 - i <= 1:   # (no sliver for the last)
			i = zs.size() - 1
			z1 = zs[i]
		if z1 - z0 < 0.002 and i < zs.size() - 1:
			continue
		var part := _tidy(clip_line(clip_line(poly, Vector2(0, -1), -z0), Vector2(0, 1), z1))
		if part.size() >= 3:
			out.append(part)
		z0 = z1
	return out


# ---- a plain block's mesh, round ----

# As GroundBlock._box_mesh, its rounded top edge (`b` across) carried round the corners. UV.x is how far along the outline the
# side is and UV2.x is turned negative to say so (the shader's `arcl`), so soil and stones go round without stretching.
# y from `y0`. b = 0: a sharp edge (water and ice).
static func round_mesh(o: Plan, b: float, y0 := 0.0) -> ArrayMesh:
	var key := "round|%s|%.3f|%.4f|%.3f" % [o.key, o.size.y, b, y0]
	if _made.has(key):
		return _made[key]
	var hx := o.size.x * 0.5
	var hz := o.size.z * 0.5
	for k in o.corner:   # (an oval's narrow ends turn tighter than the shoulder is wide)
		b = minf(b, 0.8 * minf(k.r.x * k.r.x / k.r.y, k.r.y * k.r.y / k.r.x))
	# the outline: [point, its direction, the direction it is drawn in by (a square corner's is slanting), how far along]
	var ring := []
	var by := {}
	for k in o.corner:
		by[k.i] = k
	var run := 0.0
	for i in 4:
		if by.has(i):
			var k: Bend = by[i]
			for j in k.n + 1:
				ring.append([k.pts[j], k.nrm[j], k.nrm[j], k.arc[j]])
		else:
			var at := Vector2(-hx if i == 0 or i == 3 else hx, -hz if i < 2 else hz)
			var n0: Vector2 = [Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)][i]
			var n1: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][i]
			run = 0.0
			if not ring.is_empty():
				run = float(ring[-1][3]) + (ring[-1][0] as Vector2).distance_to(at)
			ring.append([at, n0, n0 + n1, run])
			ring.append([at, n1, n0 + n1, 0.0])
	var top := y0 + o.size.y
	var steps := [[0.0, top, 1.0, 0.0], [0.0, y0, 1.0, 0.0]]
	if b > 0.0001:
		steps = []
		for i in 4:
			var a := PI / 2.0 * float(i) / 3.0
			steps.append([b * (1.0 - sin(a)), top - b * (1.0 - cos(a)), sin(a), cos(a)])
		steps.append([0.0, y0, 1.0, 0.0])
	var m := _Mesh.new()
	var long_x := o.size.x >= o.size.z
	var flat := Vector2(o.size.x, o.size.z)
	var bent := Vector2(-o.size.x, o.size.z)
	for i in ring.size():
		var p: Array = ring[i]
		var q: Array = ring[(i + 1) % ring.size()]
		var gap := (p[0] as Vector2).distance_to(q[0])
		if gap < 0.00001:
			continue
		for s in steps.size() - 1:
			var hi: Array = steps[s]
			var lo: Array = steps[s + 1]
			var v := []
			for e: Array in [[p, hi, p[3]], [q, hi, p[3] + gap], [q, lo, p[3] + gap], [p, lo, p[3]]]:
				var c: Vector2 = (e[0][0] as Vector2) - (e[0][2] as Vector2) * float(e[1][0])
				var n: Vector2 = e[0][1]
				v.append([Vector3(c.x, e[1][1], c.y), Vector3(n.x * float(e[1][2]), e[1][3], n.y * float(e[1][2])).normalized(), Vector2(e[2], top - float(e[1][1]))])
			for t in [0, 2, 1, 0, 3, 2]:
				m.put(v[t][0], v[t][1], v[t][2], bent)
	var lid := PackedVector2Array()
	var foot := PackedVector2Array()
	for p: Array in ring:
		lid.append((p[0] as Vector2) - (p[2] as Vector2) * float(steps[0][0]))
		foot.append(p[0])
	for c in _fill(_tidy(lid)):
		m.put(Vector3(c.x, top, c.y), Vector3.UP, Vector2(c.y if long_x else c.x, 0.0), flat)
	var under := _fill(_tidy(foot))
	for i in range(under.size() - 1, -1, -1):
		var c := under[i]
		m.put(Vector3(c.x, y0, c.y), Vector3.DOWN, Vector2(c.y if long_x else c.x, o.size.y), flat)
	return _keep(key, m.done())


# A convex outline in triangles, halved and halved again: few long thin ones (bending over hills cuts every one).
static func _fill(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var todo := [[0, poly.size() - 1]]
	while not todo.is_empty():
		var e: Array = todo.pop_back()
		var i: int = e[0]
		var j: int = e[1]
		if j - i < 2:
			continue
		var m := (i + j) / 2
		out.append(poly[i])
		out.append(poly[m])
		out.append(poly[j])
		todo.append([i, m])
		todo.append([m, j])
	return out


static func _keep(key: String, mesh: ArrayMesh) -> ArrayMesh:
	if _made.size() > 100:   # (a block pulled about makes one a step)
		_made.clear()
	_made[key] = mesh
	return mesh


class _Mesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()

	func put(p: Vector3, nrm: Vector3, uv: Vector2, uv2: Vector2) -> void:
		v.append(p)
		n.append(nrm)
		u.append(uv)
		u2.append(uv2)

	func done() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = u
		arr[Mesh.ARRAY_TEX_UV2] = u2
		var out := ArrayMesh.new()
		if not v.is_empty():
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return out


# ---- a finished mesh, cut along the outline ----

static var _v := PackedVector3Array()
static var _n := PackedVector3Array()
static var _u := PackedVector2Array()
static var _u2 := PackedVector2Array()
static var _busy := Mutex.new()   # (a map's pieces are made on a worker too)


# `curves`: cut its corners round too (not for a mesh round_mesh made). Every upward face that ends on the outline gets a wall
# under that edge, down to the floor.
static func cut(mesh: ArrayMesh, o: Plan, curves: bool) -> ArrayMesh:
	_busy.lock()
	var out := _cut(mesh, o, curves)
	_busy.unlock()
	return out


static func _cut(mesh: ArrayMesh, o: Plan, curves: bool) -> ArrayMesh:
	if mesh == null or mesh.get_surface_count() == 0:
		return mesh
	var key := "cut|%d|%s|%s" % [mesh.get_instance_id(), o.key, curves]
	if _made.has(key):
		return _made[key]
	var arr := mesh.surface_get_arrays(0)
	_v = arr[Mesh.ARRAY_VERTEX]
	_n = arr[Mesh.ARRAY_NORMAL]
	_u = arr[Mesh.ARRAY_TEX_UV]
	_u2 = arr[Mesh.ARRAY_TEX_UV2]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var count := idx.size() if not idx.is_empty() else _v.size()
	var x0 := o.rect.position.x
	var x1 := o.rect.end.x
	var z0 := o.rect.position.y
	var z1 := o.rect.end.y
	# the crop's lines: [outward direction, how far out]
	var lines := []
	for s in 4:
		if o.crop[s] > 0.0:
			lines.append([[Vector2(0, -1), -z0], [Vector2(1, 0), x1], [Vector2(0, 1), z1], [Vector2(-1, 0), -x0]][s])
	var cs: Array[Bend] = o.corner if curves else ([] as Array[Bend])
	var top := 0.0
	for p in _v:
		top = maxf(top, p.y)
	var m := _Mesh.new()
	for f in range(0, count - 2, 3):
		var t := PackedInt32Array([idx[f], idx[f + 1], idx[f + 2]]) if not idx.is_empty() else PackedInt32Array([f, f + 1, f + 2])
		var up := _n[t[0]].y + _n[t[1]].y + _n[t[2]].y
		var by := []        # lines it crosses
		var near := false   # it touches one of the crop's lines
		for l: Array in lines:
			var ln: Vector2 = l[0]
			var far := -INF
			var least := INF
			for k in t:
				var d := ln.x * _v[k].x + ln.y * _v[k].z - float(l[1])
				far = maxf(far, d)
				least = minf(least, d)
			if far > EPS:
				by.append(l)
				if least > -EPS:
					by = [null]   # (all of it beyond the line)
					break
			elif far > -EPS:
				near = true
				if least > -EPS and absf(up) < 0.05 and ln.x * _n[t[0]].x + ln.y * _n[t[0]].z > 0.9:
					by = [null]   # (a wall already standing on the line: the one put in below takes its place)
					break
		if by.size() == 1 and by[0] == null:
			continue
		var round_at: Array[Bend] = []
		for c in cs:
			var k := -1
			for j in t:
				k = c.beyond(_v[j].x, _v[j].z)
				if k >= 0:
					break
			if k >= 0:
				round_at.append(c)
				by.append([c.pn[k], c.pd[k]])   # (that chord first: most of what is outside goes at once)
				for q in c.n:
					if q != k:
						by.append([c.pn[q], c.pd[q]])
		var poly := t
		for l: Array in by:
			poly = _clip(poly, l[0], l[1])
			if poly.size() < 3:
				break
		if poly.size() < 3:
			continue
		for k in range(1, poly.size() - 1):
			if _area(poly[0], poly[k], poly[k + 1]):
				for j: int in [poly[0], poly[k], poly[k + 1]]:
					m.put(_v[j], _n[j], _u[j], _u2[j])
		if up > 0.05 and (near or not by.is_empty()):
			_walls(m, poly, lines, round_at, top, o)
	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_u = PackedVector2Array()
	_u2 = PackedVector2Array()
	return _keep(key, m.done())


static func _area(a: int, b: int, c: int) -> bool:
	return (_v[b] - _v[a]).cross(_v[c] - _v[a]).length_squared() > 1e-14


static func _clip(poly: PackedInt32Array, n: Vector2, d: float) -> PackedInt32Array:
	var any := false
	for k in poly:
		if n.x * _v[k].x + n.y * _v[k].z - d > EPS:
			any = true
			break
	if not any:
		return poly
	var out := PackedInt32Array()
	var m := poly.size()
	for i in m:
		var a := poly[i]
		var b := poly[(i + 1) % m]
		var fa := n.x * _v[a].x + n.y * _v[a].z - d
		var fb := n.x * _v[b].x + n.y * _v[b].z - d
		if fa <= EPS:
			out.append(a)
		if (fa < -EPS and fb > EPS) or (fa > EPS and fb < -EPS):
			out.append(_between(a, b, fa, fb))
	return out


# (Worked out the same way whichever end it is met from, so the faces either side of an edge get the very same point.)
static func _between(a: int, b: int, fa: float, fb: float) -> int:
	var pa := _v[a]
	var pb := _v[b]
	if pb.x < pa.x or (pb.x == pa.x and (pb.z < pa.z or (pb.z == pa.z and pb.y < pa.y))):
		var c := a
		a = b
		b = c
		var fc := fa
		fa = fb
		fb = fc
	var s := fa / (fa - fb)
	_v.append(_v[a].lerp(_v[b], s))
	_n.append(_n[a].lerp(_n[b], s).normalized())
	_u.append(_u[a].lerp(_u[b], s))
	_u2.append(_u2[a].lerp(_u2[b], s))
	return _v.size() - 1


# The upright walls under those edges of an upward face that lie on the outline.
static func _walls(m: _Mesh, poly: PackedInt32Array, lines: Array, round_at: Array[Bend], top: float, o: Plan) -> void:
	var long_x := o.size.x >= o.size.z
	for i in poly.size():
		var a := _v[poly[i]]
		var b := _v[poly[(i + 1) % poly.size()]]
		if maxf(a.y, b.y) < 0.008 or Vector2(b.x - a.x, b.z - a.z).length_squared() < 1e-9:
			continue
		var best := EPS * 1.5
		var na := Vector2.ZERO
		var nb := Vector2.ZERO
		var ua := 0.0
		var ub := 0.0
		var uv2 := Vector2(o.size.x, o.size.z)
		for l: Array in lines:
			var ln: Vector2 = l[0]
			var d := maxf(absf(ln.x * a.x + ln.y * a.z - float(l[1])), absf(ln.x * b.x + ln.y * b.z - float(l[1])))
			if d < best:
				best = d
				na = ln
				nb = ln
				ua = a.z if long_x else a.x
				ub = b.z if long_x else b.x
		for c in round_at:
			for k in c.n:
				var pn := c.pn[k]
				var d := maxf(absf(pn.x * a.x + pn.y * a.z - c.pd[k]), absf(pn.x * b.x + pn.y * b.z - c.pd[k]))
				if d < best:
					best = d
					var p0 := c.pts[k]
					var len := maxf(p0.distance_to(c.pts[k + 1]), 0.0001)
					var ta := clampf(p0.distance_to(Vector2(a.x, a.z)) / len, 0.0, 1.0)
					var tb := clampf(p0.distance_to(Vector2(b.x, b.z)) / len, 0.0, 1.0)
					na = c.nrm[k].lerp(c.nrm[k + 1], ta).normalized()
					nb = c.nrm[k].lerp(c.nrm[k + 1], tb).normalized()
					ua = c.arc[k] + ta * len
					ub = c.arc[k] + tb * len
					uv2 = Vector2(-o.size.x, o.size.z)
		if na == Vector2.ZERO:
			continue
		var fa := Vector3(na.x, 0, na.y)
		var fb := Vector3(nb.x, 0, nb.y)
		m.put(a, fa, Vector2(ua, top - a.y), uv2)
		m.put(Vector3(b.x, 0, b.z), fb, Vector2(ub, top), uv2)
		if b.y > 0.0001:
			m.put(b, fb, Vector2(ub, top - b.y), uv2)
		if a.y > 0.0001:
			m.put(a, fa, Vector2(ua, top - a.y), uv2)
			m.put(Vector3(a.x, 0, a.z), fa, Vector2(ua, top), uv2)
			m.put(Vector3(b.x, 0, b.z), fb, Vector2(ub, top), uv2)


# ---- putting it on a block ----

# GroundBlock.from_piece's last step: the node it made for the whole block, given its outline. `bevel`: how the plain block's
# top edge is rounded off (GroundBlock._shoulder), or below 0 for one from make_shaped, which has squares, a ragged edge...
static func put(root: Node3D, kind: String, o: Plan, bevel: float) -> void:
	var mi := root.get_node_or_null("Block") as MeshInstance3D
	if mi == null:
		return
	var plain := bevel >= 0.0
	if plain and o.rounded:
		mi.mesh = round_mesh(o, bevel)
	if o.cropped or not plain:
		mi.mesh = cut(mi.mesh as ArrayMesh, o, not plain)
	(root.get_meta("gmix", {}) as Dictionary)["plan"] = o   # (ground_mix.gd)
	if root.has_meta("box"):
		root.set_meta("box_sides", straight_runs(o))
	var body := root.get_node_or_null("Body") as StaticBody3D
	if body:
		var parts := []
		for c in body.get_children():
			var cs := c as CollisionShape3D
			var bs: Vector3 = (cs.shape as BoxShape3D).size
			parts.append(Rect2(cs.position.x - bs.x * 0.5, cs.position.z - bs.z * 0.5, bs.x, bs.z))
			cs.free()
		for cs in shapes(over(parts, o), 0.0, o.size.y):
			body.add_child(cs)
	_extras(root, kind, o)


# Each side's straight part that is left, for the shoulders that square off against a neighbour (GroundBlock.square_sides,
# ground_mix.gd `_joins`; +x, -x, +z, -z): [from, to] along it, or [] where the side is cut or all curve.
static func straight_runs(o: Plan) -> Array:
	var hx := o.size.x * 0.5
	var hz := o.size.z * 0.5
	var r := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for k in o.corner:
		r[k.i] = k.r
	var out := [
		[maxf(-hz + r[1].y, o.rect.position.y), minf(hz - r[2].y, o.rect.end.y)] if o.crop[1] <= 0.0 else [],
		[maxf(-hz + r[0].y, o.rect.position.y), minf(hz - r[3].y, o.rect.end.y)] if o.crop[3] <= 0.0 else [],
		[maxf(-hx + r[3].x, o.rect.position.x), minf(hx - r[2].x, o.rect.end.x)] if o.crop[2] <= 0.0 else [],
		[maxf(-hx + r[0].x, o.rect.position.x), minf(hx - r[1].x, o.rect.end.x)] if o.crop[0] <= 0.0 else []]
	for i in 4:
		if not out[i].is_empty() and out[i][1] - out[i][0] < 0.2:
			out[i] = []
	return out


# Is this a wall put in under a crop? (It faces straight out of a side that has no shoulder any more.)
static func cut_face(runs: Array, n: Vector3) -> bool:
	return absf(n.y) < 0.01 and ((n.x > 0.99 and runs[0] is Array and runs[0].size() == 0) or (n.x < -0.99 and runs[1].size() == 0)
			or (n.z > 0.99 and runs[2].size() == 0) or (n.z < -0.99 and runs[3].size() == 0))


# How much of a side's squaring-off a point that far along it takes: all of it on the straight part, none by the end of the
# corner's curve.
static func share(run: Array, along: float, half: float) -> float:
	if run.is_empty():
		return 0.0
	if along < run[0]:
		return clampf((along + half) / maxf(run[0] + half, 0.001), 0.0, 1.0)
	if along > run[1]:
		return clampf((half - along) / maxf(half - run[1], 0.001), 0.0, 1.0)
	return 1.0


# Does it stay, a thing at `at` that reaches `half` to each side? A small one leans over a cut as it leans over any edge;
# a big one the outline crosses goes, whole.
static func stays(o: Plan, at: Transform3D, box: AABB) -> bool:
	var b := at * box
	if maxf(b.size.x, b.size.z) <= SMALL * 2.0:
		return o.rect.grow(-0.03).has_point(Vector2(at.origin.x, at.origin.z)) and o.out(at.origin.x, at.origin.z) < -0.03
	var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
	if not o.rect.grow(0.001).encloses(r):
		return false
	for v in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		if o.out(v.x, v.y) > 0.0:
			return false
	return true


const BEDS := {"landscaping": 0.12, "flowerbed": 0.06, "hell_bed": 0.13}   # beds with a border round them, and how far in its middle is


static func _extras(root: Node3D, kind: String, o: Plan) -> void:
	var hx := o.size.x * 0.5
	var hz := o.size.z * 0.5
	var border: float = BEDS.get(kind, 0.0)
	var board := func(at: Vector3) -> bool:   # (a flower bed's old timber: a bed's border is laid anew along the new outline, below)
		return kind == "flowerbed" and (hx - absf(at.x) < border or hz - absf(at.z) < border)
	for c in root.get_children():
		if c.has_meta("border"):
			root.remove_child(c)
			c.free()
		elif c is MultiMeshInstance3D:
			var src: MultiMesh = (c as MultiMeshInstance3D).multimesh
			var box := src.mesh.get_aabb()
			var xf := []
			var cols := []
			var at: Array[Transform3D] = load("res://scripts/multi_fill.gd").places(src)
			var tint: Array[Color] = load("res://scripts/multi_fill.gd").colors(src)
			for i in src.instance_count:
				if stays(o, at[i], box):
					xf.append(at[i])
					cols.append(tint[i])
			if xf.size() == src.instance_count:
				continue
			if xf.is_empty():
				root.remove_child(c)
				c.free()
				continue
			(c as MultiMeshInstance3D).multimesh = load("res://scripts/ground_block.gd")._multi(src.mesh, xf, cols)
		elif c is MeshInstance3D and c.name != "Block":
			var m := c as MeshInstance3D
			if board.call(m.position) or not stays(o, m.transform, m.mesh.get_aabb()):
				root.remove_child(c)
				c.free()
	if border > 0.0:
		load("res://scripts/ground_block.gd")._add_parts(root, load("res://scripts/bed_border.gd").along(kind, o))
