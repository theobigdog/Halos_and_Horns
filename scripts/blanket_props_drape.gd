# A blanket dropped over things (Creative's Drop, Dec 27) hangs over them as cloth does. Worked out ONCE, on the computer of whoever
# presses Drop, and what comes out is kept in the map piece ("drape": where each point of the cloth lies): every other game only draws
# it, so it looks the same everywhere, in a saved map and in a copy of it. It never moves in a round.
#   field()  how high things are under the cloth, seen from above on a fine grid: props by their own meshes, the rest by its solids
#   fall()   the cloth, points held together by threads, falls on that: first roughly, then twice as fine
#   pack()   the points as text, three letters each (how far from where the one before it would have it); unpack(), mesh() the way back
extends RefCounted

const Blankets = preload("res://scripts/blanket_props.gd")

# m, s; all first guesses
const POINT := 0.075        # between two points of the cloth
const MOST_POINTS := 900
const LEAST_POINTS := 6     # along a side
const SEE := 0.03           # between two looks at what is under it
const MOST_LOOKS := 15000
const REACH := 1.6          # what stands this far up into the cloth is under it, what is higher is over it
const DOWN := 6.0           # how far down it looks for a floor
const GAP := 0.010          # it lies this far over things
const GRAVITY := 9.8
const STEP := 1.0 / 60.0
const STEPS := [130, 45]    # rough, fine
const HOLDS := 6            # times round the threads in a step
const LAST := 140           # rounds at the end, at most
const AWAY := 7             # half looks: how far it finds its way out sideways
const RUB := 0.8            # how well it holds on to what it lies on
const FIRST := 35           # the text's letters: from here on, 90 of them, without the backslash
const LETTERS := 90
const FAR := 16.0
const ROOM := 2.0           # no point of it is farther from its middle than this many times the cloth corner to corner


# ---------------------------------------------------------------- text and back

# [along x, along z] points for a cloth of this size.
static func points(d: Vector2) -> Vector2i:
	var each := maxf(POINT, sqrt(d.x * d.y / MOST_POINTS))
	return Vector2i(maxi(roundi(d.x / each) + 1, LEAST_POINTS), maxi(roundi(d.y / each) + 1, LEAST_POINTS))


static func _head(d: Vector2) -> String:
	return "%dx%d:" % [roundi(d.x * 100.0), roundi(d.y * 100.0)]


static func _letter(i: int) -> int:
	return FIRST + i + (1 if FIRST + i >= 92 else 0)      # (92: the backslash)


static func _number(c: int) -> int:
	return -1 if c < FIRST or c == 92 or c > FIRST + LETTERS else c - FIRST - (1 if c > 92 else 0)


# A point is told from the one before it: how far off the place a flat cloth would have it. One letter each way covers this much.
static func _span(d: Vector2, n: Vector2i) -> float:
	return maxf(d.x / (n.x - 1), d.y / (n.y - 1)) * 2.6


static func pack(at: PackedVector3Array, d: Vector2) -> String:
	var n := points(d)
	var span := _span(d, n)
	var out := PackedByteArray()
	var had := PackedVector3Array()
	had.resize(at.size())
	for j in n.y:
		for i in n.x:
			var k := j * n.x + i
			var from := _before(had, i, j, n, d)
			var off := at[k] - from
			var got := from
			for a in 3:
				if k == 0:        # (the first one by itself: two letters each way, 4 mm steps, 16 m either side)
					var w := clampi(roundi((at[0][a] + FAR) / 0.004), 0, LETTERS * LETTERS - 1)
					out.append(_letter(w / LETTERS))
					out.append(_letter(w % LETTERS))
					got[a] = w * 0.004 - FAR
					continue
				var q := clampi(roundi((off[a] / (span * 2.0) + 0.5) * (LETTERS - 1)), 0, LETTERS - 1)
				got[a] = from[a] + (float(q) / (LETTERS - 1) - 0.5) * span * 2.0
				out.append(_letter(q))
			had[k] = got
	return _head(d) + out.get_string_from_ascii()


static func _before(had: PackedVector3Array, i: int, j: int, n: Vector2i, d: Vector2) -> Vector3:
	if i > 0:
		return had[j * n.x + i - 1] + Vector3(d.x / (n.x - 1), 0, 0)
	if j > 0:
		return had[(j - 1) * n.x] + Vector3(0, 0, d.y / (n.y - 1))
	return Vector3.ZERO


# The points again, or none if this isn't one of a cloth this size: exactly as many letters, all of them ours, nothing blown up past
# what a cloth can reach.
static func unpack(text: String, d: Vector2) -> PackedVector3Array:
	var none := PackedVector3Array()
	var head := _head(d)
	var n := points(d)
	var many := n.x * n.y * 3 + 3
	if not text.begins_with(head) or text.length() != head.length() + many:
		return none
	var raw := text.substr(head.length()).to_utf8_buffer()
	if raw.size() != many:      # (a letter from another alphabet takes more than one byte)
		return none
	var span := _span(d, n)
	var room := pow(d.length() * ROOM, 2.0)
	var had := PackedVector3Array()
	had.resize(n.x * n.y)
	for j in n.y:
		for i in n.x:
			var k := j * n.x + i
			var from := _before(had, i, j, n, d)
			for a in 3:
				if k == 0:
					var w := Vector2i(_number(raw[a * 2]), _number(raw[a * 2 + 1]))
					if w.x < 0 or w.y < 0:
						return none
					from[a] = (w.x * LETTERS + w.y) * 0.004 - FAR
					continue
				var q := _number(raw[k * 3 + 3 + a])
				if q < 0:
					return none
				from[a] += (float(q) / (LETTERS - 1) - 0.5) * span * 2.0
			if from.length_squared() > room:
				return none
			had[k] = from
	return had


static func clean(v, d: Vector2) -> String:
	return v if typeof(v) == TYPE_STRING and not unpack(v, d).is_empty() else ""


# ---------------------------------------------------------------- the mesh of it

static func _curve(a: Vector3, b: Vector3, c: Vector3, e: Vector3, t: float) -> Vector3:
	return b.cubic_interpolate(c, a, e, t)


# [the cloth's mesh, its shape for Creative's mouse]
static func mesh(at: PackedVector3Array, d: Vector2, thick: float) -> Array:
	var n := points(d)
	var us := Blankets.lines(d.x, d.x / (n.x - 1) * 0.5)
	var vs := Blankets.lines(d.y, d.y / (n.y - 1) * 0.5)
	# first along the rows, then across them
	var rows := PackedVector3Array()
	rows.resize(n.y * us.size())
	for i in us.size():
		var x := clampf((us[i] / d.x + 0.5) * (n.x - 1), 0.0, n.x - 1.0)
		var c := mini(int(x), n.x - 2)
		for j in n.y:
			var o := j * n.x
			var a := at[o + c]
			var b := at[o + c + 1]
			rows[j * us.size() + i] = _curve(at[o + c - 1] if c > 0 else a * 2.0 - b, a, b, at[o + c + 2] if c + 2 < n.x else b * 2.0 - a, x - c)
	var p := PackedVector3Array()
	p.resize(us.size() * vs.size())
	for j in vs.size():
		var y := clampf((vs[j] / d.y + 0.5) * (n.y - 1), 0.0, n.y - 1.0)
		var c := mini(int(y), n.y - 2)
		for i in us.size():
			var a := rows[c * us.size() + i]
			var b := rows[(c + 1) * us.size() + i]
			p[j * us.size() + i] = _curve(rows[(c - 1) * us.size() + i] if c > 0 else a * 2.0 - b, a, b, rows[(c + 2) * us.size() + i] if c + 2 < n.y else b * 2.0 - a, y - c)
	var m: ArrayMesh = Blankets.cloth(p, us, vs, d, thick, 0.0)
	var feel := ConcavePolygonShape3D.new()
	feel.backface_collision = true
	var f := PackedVector3Array()
	for j in n.y - 1:
		for i in n.x - 1:
			var k := j * n.x + i
			f.append_array([at[k], at[k + 1], at[k + n.x], at[k + 1], at[k + n.x + 1], at[k + n.x]])
	feel.set_faces(f)
	return [m, feel]


# ---------------------------------------------------------------- what is under it

class Field:
	var o := Vector2.ZERO      # its first look, from the cloth's middle
	var c := 0.03
	var n := Vector2i.ZERO
	var h := PackedFloat32Array()

	func at(x: float, z: float) -> float:
		var u := clampf((x - o.x) / c, 0.0, n.x - 1.001)
		var v := clampf((z - o.y) / c, 0.0, n.y - 1.001)
		var i := int(u)
		var j := int(v)
		u -= i
		v -= j
		var k := j * n.x + i
		return lerpf(lerpf(h[k], h[k + 1], u), lerpf(h[k + n.x], h[k + n.x + 1], u), v)


# place: the cloth's middle and which way it is turned (upright). bodies: the solids it may rest on are all but these. meshes: what is
# looked at by its own shape. All heights from the cloth's own place.
static func field(space: PhysicsDirectSpaceState3D, place: Transform3D, d: Vector2, bodies: Array, meshes: Array) -> Field:
	var f := Field.new()
	var wide := d + Vector2.ONE * 0.3
	f.c = maxf(SEE, sqrt(wide.x * wide.y / MOST_LOOKS))
	f.n = Vector2i(ceili(wide.x / f.c) + 1, ceili(wide.y / f.c) + 1)
	f.o = -Vector2(f.n - Vector2i.ONE) * f.c * 0.5
	f.h.resize(f.n.x * f.n.y)
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	q.exclude = bodies
	# under a table, or a roof: from under that
	var up := REACH
	for e: Vector2 in [Vector2.ZERO, Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3), Vector2(-0.3, -0.3)]:
		q.from = place * Vector3(d.x * e.x, 0.04, d.y * e.y)
		q.to = q.from + Vector3.UP * REACH
		var over := space.intersect_ray(q)
		if not over.is_empty() and (over["normal"] as Vector3).y < -0.5:
			up = minf(up, over["position"].y - place.origin.y - 0.03)
	for j in f.n.y:
		for i in f.n.x:
			var w := place * Vector3(f.o.x + i * f.c, 0, f.o.y + j * f.c)
			q.from = w + Vector3.UP * up
			q.to = w + Vector3.DOWN * DOWN
			var hit := space.intersect_ray(q)
			f.h[j * f.n.x + i] = (hit["position"].y if not hit.is_empty() else maxf(0.0, place.origin.y - DOWN)) - place.origin.y
	var back := place.affine_inverse()
	for mi: MeshInstance3D in meshes:
		_mold(f, mi.mesh, back * mi.global_transform, up)
	# a little fatter than it is: the cloth has corners only every few centimeters
	var fat := f.h.duplicate()
	for j in f.n.y:
		for i in f.n.x:
			var k := j * f.n.x + i
			var m := f.h[k]
			for y in range(maxi(j - 1, 0), mini(j + 2, f.n.y)):
				for x in range(maxi(i - 1, 0), mini(i + 2, f.n.x)):
					m = maxf(m, f.h[y * f.n.x + x])
			fat[k] = m
	f.h = fat
	return f


# A mesh's top, seen from above.
static func _mold(f: Field, m: Mesh, xf: Transform3D, up: float) -> void:
	var box := xf * m.get_aabb()
	var far := Vector2(f.n - Vector2i.ONE) * f.c + f.o
	if box.end.x < f.o.x or box.position.x > far.x or box.end.z < f.o.y or box.position.z > far.y or box.position.y > up:
		return
	var t := m.get_faces()
	for i in t.size():
		t[i] = xf * t[i]
	for i in range(0, t.size(), 3):
		var a := t[i]
		var b := t[i + 1]
		var c := t[i + 2]
		var det := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(det) < 1e-9:
			continue
		var x0 := maxi(ceili((minf(a.x, minf(b.x, c.x)) - f.o.x) / f.c), 0)
		var x1 := mini(floori((maxf(a.x, maxf(b.x, c.x)) - f.o.x) / f.c), f.n.x - 1)
		if x0 > x1:
			continue
		var z0 := maxi(ceili((minf(a.z, minf(b.z, c.z)) - f.o.y) / f.c), 0)
		var z1 := mini(floori((maxf(a.z, maxf(b.z, c.z)) - f.o.y) / f.c), f.n.y - 1)
		for j in range(z0, z1 + 1):
			var z := f.o.y + j * f.c
			for k in range(x0, x1 + 1):
				var x := f.o.x + k * f.c
				var s := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / det
				var r := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / det
				if s < -0.001 or r < -0.001 or s + r > 1.001:
					continue
				var y := s * a.y + r * b.y + (1.0 - s - r) * c.y
				if y > f.h[j * f.n.x + k] and y < up:
					f.h[j * f.n.x + k] = y


# ---------------------------------------------------------------- the fall

# Where the cloth's points come to lie on f. `rest`: called now and then, to let the game go on (or null: all at once).
static func fall(f: Field, d: Vector2, rest: Callable = Callable()) -> PackedVector3Array:
	var n := points(d)
	var rough := Vector2i(maxi((n.x + 1) / 2, 4), maxi((n.y + 1) / 2, 4))
	var top := -INF
	for j in f.n.y:
		for i in f.n.x:
			if absf(f.o.x + i * f.c) <= d.x * 0.5 and absf(f.o.y + j * f.c) <= d.y * 0.5:
				top = maxf(top, f.h[j * f.n.x + i])
	var p := PackedVector3Array()
	for j in rough.y:
		for i in rough.x:
			var x := d.x * (float(i) / (rough.x - 1) - 0.5)
			var z := d.y * (float(j) / (rough.y - 1) - 0.5)
			p.append(Vector3(x, top + 0.02 + 0.004 * sin(x * 7.0 + z * 3.0), z))      # (not dead level: it wouldn't know which way to fold)
	p = await _drop(f, d, rough, p, STEPS[0], rest)
	var q := PackedVector3Array()
	for j in n.y:
		for i in n.x:
			var u := float(i) / (n.x - 1) * (rough.x - 1)
			var v := float(j) / (n.y - 1) * (rough.y - 1)
			var a := mini(int(u), rough.x - 2)
			var b := mini(int(v), rough.y - 2)
			var k := b * rough.x + a
			q.append(p[k].lerp(p[k + 1], u - a).lerp(p[k + rough.x].lerp(p[k + rough.x + 1], u - a), v - b))
	return await _drop(f, d, n, q, STEPS[1], rest)


static func _drop(f: Field, d: Vector2, n: Vector2i, p: PackedVector3Array, steps: int, rest: Callable) -> PackedVector3Array:
	# its threads: along, across, slantwise, and over one to the next, which keeps it from folding sharply
	var ta := PackedInt32Array()
	var tb := PackedInt32Array()
	var long := PackedFloat32Array()
	var hold := PackedFloat32Array()
	var ex := d.x / (n.x - 1)
	var ez := d.y / (n.y - 1)
	for e: Array in [[1, 0, 0.5, 0.5], [0, 1, 0.5, 0.5], [1, 1, 0.5, 0.10], [-1, 1, 0.5, 0.10], [2, 0, 0.30, 0.05], [0, 2, 0.30, 0.05]]:
		for j in n.y:
			for i in n.x:
				var x: int = i + e[0]
				var y: int = j + e[1]
				if x < 0 or x >= n.x or y >= n.y:
					continue
				ta.append(j * n.x + i)
				tb.append(y * n.x + x)
				long.append(Vector2(e[0] * ex, e[1] * ez).length())
				hold.append(e[3])
	var stiff := n.x * (n.y) + n.x * n.y - n.x - n.y        # (the first ones are along and across: they don't stretch)
	var was := p.duplicate()
	var fall := Vector3.DOWN * GRAVITY * STEP * STEP
	var since := Time.get_ticks_msec()
	var stood := p.duplicate()
	for s in steps:
		stood = p.duplicate()
		var drag := 0.985 if s < steps * 0.7 else 0.90      # (it swings, then comes to rest)
		for i in p.size():
			var v := (p[i] - was[i]) * drag
			was[i] = p[i]
			p[i] += v.limit_length(0.08) + fall
		for r in HOLDS:
			_pull(p, ta, tb, long, hold, stiff)
			for i in p.size():
				var by := _out(f, p[i], GAP)
				if by == Vector3.ZERO:
					continue
				if by.y == 0.0:
					by = _back_up(f, p[i], stood[i], by, GAP)
				p[i] += by
				_rub(p, i, stood[i], by.y)
				if by.y > 0.0:      # (what lies on something stays there)
					was[i] = Vector3(lerpf(was[i].x, p[i].x, 0.5), p[i].y, lerpf(was[i].z, p[i].z, 0.5))
				else:
					was[i] = was[i].lerp(p[i], 0.3)
		_between(f, n, p, was, stood)
		if rest.is_valid() and Time.get_ticks_msec() - since > 12:
			await rest.call()
			since = Time.get_ticks_msec()
	# Last: nothing left sticking through it, no thread pulled long. The two work against each other at a sharp corner, so of all it
	# comes to on the way the best is kept.
	var best := p.duplicate()
	var bad := INF
	for k in LAST:
		stood = p.duplicate()
		_pull(p, ta, tb, long, hold, stiff)
		var most := _between(f, n, p, was, stood)
		var is_bad := maxf(_longest(p, ta, tb, long, stiff) - 1.15, 0.0) + maxf(most - minf(most, 0.02) * 0.7 - 0.003, 0.0) * 100.0
		if is_bad < bad:
			bad = is_bad
			best = p.duplicate()
		if bad == 0.0:
			break
	for i in best.size():      # (and no point under the floor, or in a table's top)
		var at := best[i]
		var under := f.at(at.x, at.z) + 0.004 - at.y
		if under > 0.0 and absf(f.at(at.x + f.c, at.z) - f.at(at.x - f.c, at.z)) + absf(f.at(at.x, at.z + f.c) - f.at(at.x, at.z - f.c)) < 0.02:
			best[i].y += under
	return best


# How many times its own length the longest thread is (of those along and across).
static func _longest(p: PackedVector3Array, ta: PackedInt32Array, tb: PackedInt32Array, long: PackedFloat32Array, stiff: int) -> float:
	var most := 0.0
	for t in stiff:
		most = maxf(most, p[ta[t]].distance_squared_to(p[tb[t]]) / (long[t] * long[t]))
	return sqrt(most)


# Cloth on wood doesn't slide off by itself: a point pressed onto something (pushed out of it by `by`) keeps to where it stood.
static func _rub(p: PackedVector3Array, i: int, stood: Vector3, by: float) -> void:
	if by <= 0.0:
		return
	var off := Vector2(p[i].x - stood.x, p[i].z - stood.z)
	var l := off.length()
	if l < 1e-6:
		return
	off *= minf(by * RUB / l, 1.0)
	p[i] -= Vector3(off.x, 0, off.y)


# Once round the threads: each draws its two points to where they are as far apart as it is long.
static func _pull(p: PackedVector3Array, ta: PackedInt32Array, tb: PackedInt32Array, long: PackedFloat32Array, hold: PackedFloat32Array, stiff: int) -> void:
	for t in ta.size():
		var a := ta[t]
		var b := tb[t]
		var by := p[b] - p[a]
		var l := by.length()
		if l < 1e-6:
			continue
		var too := l - long[t]
		if t < stiff and too < 0.0:
			too *= 0.6                            # (pushed together it gives way more than pulled)
		by *= too / l * hold[t]
		p[a] += by
		p[b] -= by


# The way out of what is under it, for a point: up, or beside something tall out of its side, if that is near.
static func _out(f: Field, at: Vector3, gap: float) -> Vector3:
	var deep := f.at(at.x, at.z) + gap - at.y
	if deep <= 0.0:
		return Vector3.ZERO
	if deep > 0.05:
		var g := Vector2(f.at(at.x + f.c, at.z) - f.at(at.x - f.c, at.z), f.at(at.x, at.z + f.c) - f.at(at.x, at.z - f.c))
		if g.length() > f.c * 0.5:
			g = -g.normalized() * f.c * 0.5
			for k in range(1, AWAY):
				if f.at(at.x + g.x * k, at.z + g.y * k) + gap <= at.y:
					return Vector3(g.x * k, 0, g.y * k)
	return Vector3(0, deep, 0)


# ...but what was over it a moment ago goes back up, or the cloth would slip through a thin post sideways.
static func _back_up(f: Field, at: Vector3, stood: Vector3, by: Vector3, gap: float) -> Vector3:
	var top := f.at(at.x, at.z)
	return Vector3(0, top + gap - at.y, 0) if stood.y > top - 0.005 else by


const SHARES := [Vector4(1, 1, 0, 0), Vector4(1, 0, 1, 0), Vector4(1, 1, 1, 1), Vector4(1.2, 0.4, 0, 0), Vector4(0.4, 1.2, 0, 0), Vector4(1.2, 0, 0.4, 0), Vector4(0.4, 0, 1.2, 0)]

const PARTS := [Vector4(0.5, 0.5, 0, 0), Vector4(0.5, 0, 0.5, 0), Vector4(0.25, 0.25, 0.25, 0.25), Vector4(0.75, 0.25, 0, 0), Vector4(0.25, 0.75, 0, 0), Vector4(0.75, 0, 0.25, 0), Vector4(0.25, 0, 0.75, 0)]

# A corner of a crate can stand up between two points that are both clear of it. So the cloth is looked at between its points too, and
# moved there. Returns the most it had to be moved.
static func _between(f: Field, n: Vector2i, p: PackedVector3Array, was: PackedVector3Array, stood: PackedVector3Array) -> float:
	var most := 0.0
	for j in n.y - 1:
		for i in n.x - 1:
			var k := j * n.x + i
			var a := p[k]
			var b := p[k + 1]
			var c := p[k + n.x]
			var e := p[k + n.x + 1]
			var by := Vector3.ZERO
			var there := 0
			var which := 0
			for q: Vector3 in [(a + b) * 0.5, (a + c) * 0.5, (a + b + c + e) * 0.25, a * 0.75 + b * 0.25, a * 0.25 + b * 0.75, a * 0.75 + c * 0.25, a * 0.25 + c * 0.75]:
				var o := _out(f, q, GAP * 0.9)
				if o.y == 0.0 and o != Vector3.ZERO:
					var at: Vector4 = PARTS[which]
					o = _back_up(f, q, stood[k] * at.x + stood[k + 1] * at.y + stood[k + n.x] * at.z + stood[k + n.x + 1] * at.w, o, GAP * 0.9)
				if o.length_squared() > by.length_squared():
					by = o
					there = which
				which += 1
			if by == Vector3.ZERO:
				continue
			most = maxf(most, by.length())
			by = by.limit_length(0.02) * 0.7
			var share: Vector4 = SHARES[there]      # (the nearer to where it stood in the way, the more)
			for x in 4:
				var o: int = k + (x & 1) + (n.x if x > 1 else 0)
				if share[x] == 0.0 or (by.y == 0.0 and p[o].y < f.at(p[o].x, p[o].z) + GAP * 1.5):      # (what lies on it isn't dragged along by what hangs)
					continue
				p[o] += by * share[x]
				was[o] += by * share[x]
	return most
