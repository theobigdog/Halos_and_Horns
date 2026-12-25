# What you stand on up in a tree: one thin solid shell laid over the leaves as they are drawn, clump by clump.
# (It was one convex shape round all of a tree's clumps, Dec 6, and round a whole grove at once: wherever the crown dips between two
# clumps, or two trees stand apart, you stood on air. Ted, Dec 24: "as a prop, I just kinda float on this tree here".)
# Made from the leaf clumps (ClassicProps._foliage's "crown" spots) and nothing else: the same on every graphics setting and every PC.
#   - its top follows the clumps, a little rounded off, so you can walk about up there;
#   - a pit nobody could walk out of is filled just far enough to walk out of (WALK), and a gap between two trees too narrow to
#     fall through (GAP) is closed: nobody gets wedged in the leaves;
#   - its underside keeps above head height (LOW), so you still walk in under a tree.
# Solid from both sides, like the edges' own (border_solids.gd): from outside only, somebody who did end up in the leaves was held
# fast half way out of them. Shut in there they are found and moved out like anybody shut in anything (unstick.gd).
extends RefCounted

const LOW := 2.2
const CELL := 0.27           # m from one point of the shell to the next (first guess)
const WALK := 0.8            # how steep the sides of a filled pit may be (rise over run: about 39 degrees; you can walk up 50)
const GAP := 0.35            # m: half the width of a gap that is closed (a grown player is 0.64 m through)

static var _made := {}       # what it was made from -> the shape (every copy of a tree shares one)


# spots: [[middle of the clump, how far its leaves reach, how far they reach up and down], ...] in the space of whoever holds the
# shape. Null: no leaves up there. `down`: it reaches down to LOW everywhere, straight down from its edge (over a wall: no hollow in between).
static func shell(spots: Array, gap := GAP, down := false) -> ConcavePolygonShape3D:
	var key := hash([spots, gap, down])
	if not _made.has(key):
		var f := faces(spots, gap, down)
		var shape: ConcavePolygonShape3D = null
		if not f.is_empty():
			shape = ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(f)
		_made[key] = shape
	return _made[key]


static func faces(spots: Array, gap := GAP, down := false) -> PackedVector3Array:
	var out := PackedVector3Array()
	if spots.is_empty():
		return out
	var lo := Vector2(INF, INF)
	var hi := -lo
	for s: Array in spots:
		var c: Vector3 = s[0]
		var r: float = s[1]
		lo = lo.min(Vector2(c.x - r, c.z - r))
		hi = hi.max(Vector2(c.x + r, c.z + r))
	var pad := int(ceil(gap / CELL)) + 2
	lo -= Vector2.ONE * CELL * pad
	var nx := int(ceil((hi.x - lo.x) / CELL)) + pad + 1
	var nz := int(ceil((hi.y - lo.y) / CELL)) + pad + 1
	var n := nx * nz
	# how far inside the leaves each point of the grid is, seen from above, and where they begin and end there
	var inside := PackedFloat32Array()
	var top := PackedFloat32Array()
	var under := PackedFloat32Array()
	var rim := PackedFloat32Array()
	inside.resize(n)
	top.resize(n)
	under.resize(n)
	rim.resize(n)
	inside.fill(-1000.0)
	top.fill(-1000.0)
	under.fill(1000.0)
	for s: Array in spots:
		var c: Vector3 = s[0]
		var r: float = s[1]
		var x0 := maxi(int((c.x - r - lo.x) / CELL) - 1, 0)
		var x1 := mini(int((c.x + r - lo.x) / CELL) + 2, nx - 1)
		var z0 := maxi(int((c.z - r - lo.y) / CELL) - 1, 0)
		var z1 := mini(int((c.z + r - lo.y) / CELL) + 2, nz - 1)
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var i := z * nx + x
				var d := Vector2(lo.x + x * CELL - c.x, lo.y + z * CELL - c.z).length()
				if r - d > inside[i]:
					inside[i] = r - d
					rim[i] = c.y
				if d < r:
					var h := sqrt(r * r - d * d) * float(s[2]) / r
					top[i] = maxf(top[i], c.y + h)
					under[i] = minf(under[i], c.y - h)
	_close(inside, top, under, rim, nx, nz, gap)
	_round(inside, top, nx, nz)
	_fill_pits(inside, top, nx, nz)
	for i in n:
		if inside[i] > 0.0:
			top[i] = maxf(top[i], LOW + 0.1)
			under[i] = clampf(under[i], LOW, top[i] - 0.05) if not down else LOW
	# the shell: every square of the grid, cut along the edge of the leaves
	for z in nz - 1:
		for x in nx - 1:
			var at := [z * nx + x, z * nx + x + 1, (z + 1) * nx + x + 1, (z + 1) * nx + x]
			var up := []
			var below := []
			for k in 4:
				var i: int = at[k]
				var j: int = at[(k + 1) % 4]
				if inside[i] > 0.0:
					var p := Vector3(lo.x + (i % nx) * CELL, 0, lo.y + (i / nx) * CELL)
					up.append(Vector3(p.x, top[i], p.z))
					below.append(Vector3(p.x, under[i], p.z))
				if (inside[i] > 0.0) != (inside[j] > 0.0):
					var a := i if inside[i] > 0.0 else j
					var b := j if a == i else i
					var t := clampf(inside[a] / (inside[a] - inside[b]), 0.05, 0.95)
					var pa := Vector2(a % nx, a / nx)
					var q := lo + pa.lerp(Vector2(b % nx, b / nx), t) * CELL
					var e := Vector3(q.x, clampf(rim[a], under[a], top[a]) if not down else LOW, q.y)
					up.append(e)
					below.append(e)
			for k in range(1, up.size() - 1):
				_tri(out, up[0], up[k], up[k + 1])
				_tri(out, below[0], below[k + 1], below[k])
	return out


static func _tri(out: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).length_squared() > 1e-9:
		out.append(a)
		out.append(b)
		out.append(c)


# Gaps too narrow to fall through are leaves too, at the height of what is lowest round them (_fill_pits raises them from there).
static func _close(inside: PackedFloat32Array, top: PackedFloat32Array, under: PackedFloat32Array, rim: PackedFloat32Array, nx: int, nz: int, gap: float) -> void:
	var reach := int(ceil(gap / CELL))
	var disc := []
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			if Vector2(x, z).length() * CELL <= gap + 0.01:
				disc.append(Vector2i(x, z))
	var wide := PackedByteArray()        # (as wide as it gets when everything grows by `gap`...)
	wide.resize(nx * nz)
	for z in nz:
		for x in nx:
			if inside[z * nx + x] <= 0.0:
				continue
			for o: Vector2i in disc:
				var q := Vector2i(x, z) + o
				if q.x >= 0 and q.y >= 0 and q.x < nx and q.y < nz:
					wide[q.y * nx + q.x] = 1
	var add := []
	for z in range(1, nz - 1):
		for x in range(1, nx - 1):
			var i := z * nx + x
			if inside[i] > 0.0 or wide[i] == 0:
				continue
			var shut := true                 # (...and shrinks back by as much)
			for o: Vector2i in disc:
				var q := Vector2i(x, z) + o
				if q.x < 0 or q.y < 0 or q.x >= nx or q.y >= nz or wide[q.y * nx + q.x] == 0:
					shut = false
					break
			if not shut:
				continue
			var low := INF
			var y := INF
			for o: Vector2i in disc:
				var q := (z + o.y) * nx + x + o.x
				if x + o.x >= 0 and x + o.x < nx and z + o.y >= 0 and z + o.y < nz and inside[q] > 0.0:
					low = minf(low, under[q])
					y = minf(y, rim[q])
			if y < INF:
				add.append([i, low, y])
	for a: Array in add:
		inside[a[0]] = CELL * 0.5
		under[a[0]] = a[1]
		top[a[0]] = a[2]
		rim[a[0]] = a[2]


# The creases between the clumps, softened.
static func _round(inside: PackedFloat32Array, top: PackedFloat32Array, nx: int, nz: int) -> void:
	var was := top.duplicate()
	for z in range(1, nz - 1):
		for x in range(1, nx - 1):
			var i := z * nx + x
			if inside[i] <= 0.0:
				continue
			var sum := 0.0
			var weight := 0.0
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var q := i + dz * nx + dx
					if inside[q] > 0.0:
						var w := (2.0 - absi(dx)) * (2.0 - absi(dz))
						sum += was[q] * w
						weight += w
			top[i] = sum / weight


# Every pit is filled up to where it would run over, or up to a slope you can walk out by, whichever is lower.
static func _fill_pits(inside: PackedFloat32Array, top: PackedFloat32Array, nx: int, nz: int) -> void:
	var full := PackedFloat32Array()     # how high water would stand (the outside is where it drains to)
	var ramp := top.duplicate()
	full.resize(nx * nz)
	for i in nx * nz:
		full[i] = 1000.0 if inside[i] > 0.0 else -1000.0
	var round_ := [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, -1], [-1, 1], [1, 1]]
	var again := true
	var turn := 0
	while again and turn < 200:
		again = false
		for s in nx * nz:
			var i := s if turn % 2 == 0 else nx * nz - 1 - s
			if inside[i] <= 0.0:
				continue
			for o: Array in round_:
				var q: int = i + int(o[1]) * nx + int(o[0])
				var lvl := maxf(top[i], full[q])
				if lvl < full[i] - 0.0005:
					full[i] = lvl
					again = true
				if inside[q] > 0.0:
					var r := ramp[q] - WALK * CELL * (1.0 if o[0] == 0 or o[1] == 0 else 1.41421)
					if r > ramp[i] + 0.0005:
						ramp[i] = r
						again = true
		turn += 1
	for i in nx * nz:
		if inside[i] > 0.0:
			top[i] = maxf(top[i], minf(full[i], ramp[i]))
