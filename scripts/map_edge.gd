# Where a map's play area ends: the one place that knows (Ted, Dec 22: "make the playable area a different shape than
# just square"). A map is a square `size` metres either way from its middle, unless it carries an "outline":
#   "outline": [0.9, 0.88, ...]   how far out the wall stands in each direction, as a share of `size`: evenly round the
#   middle, the first toward +x (east), going on toward +z (south). Straight wall between one and the next.
# So an outline is seen whole from the middle (no spirals, no islands apart), always lies inside the map's square, and
# grows and shrinks with the map's Size. No outline: the square, exactly as it always was.
# `past` is the question everything asks (walls, the host's check, the rescue, random props, balls, settling props): how
# many metres past the map's line a spot is, minus inside. The walls' inner faces stand FACE past that line, for both.
extends RefCounted

const FACE := 0.5            # the walls' inner faces are this far past the line (MAP_HALF + 0.5 on a square map)
const MIN_POINTS := 12
const MAX_POINTS := 256
const MIN_SHARE := 0.25      # never nearer the middle than this share of the size
const STEEP := 3.0           # how sharply the wall may run in or out (metres in or out per metre round): no slits
const THICK := 1.5           # m: the shaped wall is at least this thick

var half := 28.0
var pts := PackedVector2Array()   # the wall's inner face, corner by corner (none: a square map)
var _in := 0.0                    # the face is nowhere nearer the middle than this...
var _out := 0.0                   # ...nor further


# The outline a map file asks for, checked: [] if it isn't one (the map is square). Checking it twice changes nothing.
static func clean_outline(v) -> Array:
	if typeof(v) != TYPE_ARRAY or v.size() < MIN_POINTS or v.size() > MAX_POINTS:
		return []
	var out := []
	var n: int = v.size()
	for i in n:
		if typeof(v[i]) != TYPE_FLOAT and typeof(v[i]) != TYPE_INT:
			return []
		var f := float(v[i])
		if is_nan(f) or is_inf(f):
			return []
		var a := TAU * i / n
		# (floored, not rounded, to four places: never over the limit by a hair)
		out.append(clampf(snappedf(f, 0.0001), MIN_SHARE, floorf(10000.0 / maxf(absf(cos(a)), absf(sin(a)))) / 10000.0))
	var k := exp(STEEP * TAU / n)
	for turn in 2:
		for i in n * 2:   # once round each way, from both ends
			var j := i % n if i < n else n - 1 - i % n
			var by := j - 1 if i < n else (j + 1) % n
			var lim: float = float(out[by]) * k
			if float(out[j]) > lim + 0.0002:
				out[j] = snappedf(lim, 0.0001)
	return out


static func of(map: Dictionary) -> RefCounted:
	var e = load("res://scripts/map_edge.gd").new()
	e.half = float(map.get("size", 28.0))
	var o: Array = map.get("outline", [])
	if o.is_empty():
		return e
	for i in o.size():
		e.pts.append(Vector2.from_angle(TAU * i / o.size()) * float(o[i]) * e.half)
	e._in = INF
	for i in o.size():
		e._in = minf(e._in, Geometry2D.get_closest_point_to_segment(Vector2.ZERO, e.pts[i], e.pts[(i + 1) % o.size()]).length())
		e._out = maxf(e._out, e.pts[i].length())
	return e


func shaped() -> bool:
	return not pts.is_empty()


# Metres past the map's line (minus: inside it).
func past(x: float, z: float) -> float:
	if pts.is_empty():
		return maxf(absf(x), absf(z)) - half
	return float(_near(Vector2(x, z))[0]) + FACE


# At least `margin` metres inside the line? (quick for a spot well inside or well outside)
func within(x: float, z: float, margin := 0.0) -> bool:
	if pts.is_empty():
		return maxf(absf(x), absf(z)) <= half - margin
	var r := Vector2(x, z).length()
	if r <= _in - FACE - margin:
		return true
	if r > _out - FACE - margin:
		return false
	return past(x, z) <= -margin


# How far from the middle the wall's inner face stands toward `d` (a unit vector).
func reach(d: Vector2) -> float:
	if pts.is_empty():
		return (half + FACE) / maxf(absf(d.x), absf(d.y))
	var n := pts.size()
	var i := int(fposmod(d.angle(), TAU) / TAU * n) % n
	var a := pts[i]
	var b := pts[(i + 1) % n]
	return a.cross(b - a) / d.cross(b - a)


# The nearest spot at least `margin` metres inside the line (the spot itself if it is).
func pull_in(p: Vector2, margin := 0.0) -> Vector2:
	if pts.is_empty():
		var lim := maxf(half - margin, 0.0)
		return Vector2(clampf(p.x, -lim, lim), clampf(p.y, -lim, lim))
	var q := p
	for i in 8:   # (straight in off the wall; again where that brings it too near another stretch)
		if within(q.x, q.y, margin - 0.002):
			return q
		var n := _near(q)
		q = (n[1] as Vector2) + (n[2] as Vector2) * (margin + FACE)
	for i in range(19, 0, -1):   # (a corner too tight for that: toward the middle, which is always clear)
		var c := q * (i / 20.0)
		if within(c.x, c.y, margin):
			return c
	return Vector2.ZERO


# Which way is in, from the nearest stretch of wall.
func inward(x: float, z: float) -> Vector2:
	if pts.is_empty():
		return Vector2(-signf(x), 0) if absf(x) > absf(z) else Vector2(0, -signf(z))
	return _near(Vector2(x, z))[2]


# [metres past the wall's face, the nearest spot on it, the way in from there]
func _near(p: Vector2) -> Array:
	var n := pts.size()
	var r := p.length()
	var step := TAU / n
	var at := fposmod(p.angle(), TAU) / step
	var i := int(at) % n
	var a := pts[i]
	var b := pts[(i + 1) % n]
	# where the ray from the middle through p meets the wall: how far that is bounds how far round to look
	var d := Vector2.from_angle(p.angle())
	var hit := a.cross(b - a) / d.cross(b - a)
	var gap := absf(hit - r)
	var side := 1.0 if r > hit else -1.0
	var few := n
	if gap < r * 0.99:
		few = mini(int(ceilf(asin(gap / r) / step)) * 2 + 3, n)
	var best := INF
	var spot := a
	var seg := i
	for k in few:
		var j := posmod(i - few / 2 + k, n)
		var c := Geometry2D.get_closest_point_to_segment(p, pts[j], pts[(j + 1) % n])
		var dd := c.distance_squared_to(p)
		if dd < best:
			best = dd
			spot = c
			seg = j
	var far := sqrt(best)
	var way := (pts[(seg + 1) % n] - pts[seg]).normalized().orthogonal()
	if way.dot(pts[seg]) > 0.0:
		way = -way
	if far > 0.01:
		way = (spot - p) * side / far
	return [far * side, spot, way]


# ---------------------------------------------------------------- the wall itself

# A shaped wall from `lo` up to `hi`: upright blocks round the outline, their inner faces the outline itself, each block
# spreading a little into its neighbours behind (so not even a ray dead on a joint gets through, and the face has no steps). In bodies of a dozen, so whatever moves only meets the stretch it is near.
func walls(lo: float, hi: float) -> Array:
	var out := []
	var n := pts.size()
	var back := PackedVector2Array()
	for i in n:
		# straight out from the middle, further where the wall runs aslant, so it is THICK everywhere
		var d := pts[i].normalized()
		var aslant := 1.0
		for s: Vector2 in [pts[(i + 1) % n] - pts[i], pts[i] - pts[posmod(i - 1, n)]]:
			aslant = minf(aslant, absf(d.cross(s.normalized())))
		back.append(pts[i] + d * THICK / maxf(aslant, 0.2))
	var body: StaticBody3D = null
	for i in n:
		if i % 12 == 0:
			body = StaticBody3D.new()
			out.append(body)
		var j := (i + 1) % n
		var c := PackedVector3Array()
		var lap := (back[j] - back[i]).normalized() * 0.06
		for q: Vector2 in [pts[i], pts[j], back[j] + lap, back[i] - lap]:
			c.append(Vector3(q.x, lo, q.y))
			c.append(Vector3(q.x, hi, q.y))
		var shape := ConvexPolygonShape3D.new()
		shape.points = c
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
	return out
