# The signs of a medieval street (village_street.gd lists them and puts them up):
#   sign_tavern ... sign_fishmonger   six carved and painted trade signs, each hung by two chains from a forged bracket: its back (z = 0)
#                                     goes on a wall, its arm stands out to +z, the board's two faces look along the street (+x and -x)
#   sign_crossroads                   a log in a boulder with three fingers: Market, Gallows, Elsewhere (that one has slipped)
#   sign_notice                       a notice board under a little shingled roof: somebody has lost a goat
#   sign_stake                        two gray boards on a stake: Turnips. No refunds.
# The kit on top is this file's own: outlines cut out of boards (_cut), carving that swells out of one (_relief), forged bar (_bar), rings.
# Emblems are drawn in the units of their first drawings (y down there, U metres each) and are the same on both faces: turned, not mirrored.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const TS = preload("res://scripts/tool_shapes.gd")

const OWN := ["sg_parchment"]   # (parchment, seen from both sides: COLOR as seen, UV metres across it)

const U := 0.0056                                  # metres a unit of the trade signs' drawings
const IRON := Color(0.2, 0.205, 0.22, 0.45)
const IRON_W := Color(0.27, 0.275, 0.29, 0.2)      # (where it is handled)
const INK := Color(0.13, 0.085, 0.06, 0.5)
const WOOD := Color(0.56, 0.37, 0.21, 0.5)
const TAKES := 0.6     # (the alpha of bare boards that take a color, below: x_boards draws it just like 0.5, a post's and a peg's)


static var _own := {}


# (null: fine_kit.gd's)
static func material(bucket: String) -> Material:
	if not bucket in OWN:
		return null
	if not _own.has(bucket):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(PARCHMENT)
		_own[bucket] = m
	return _own[bucket]


# What a color from Creative changes, as a row of choir_colors.gd (which does it): the ground of a trade sign, the boards of the crossroads and
# the stake, all the paper on the notice board. Emblems, iron, posts and stone stay, and words stay readable.
static func color_row(id: String) -> Array:
	var what := id.get_file().trim_prefix("sign_")
	match what:
		"crossroads": return ["Board color", Color(0.53, 0.41, 0.3), {"x_boards": TAKES}, {"x_boards": [PAINT]}]
		"stake": return ["Board color", Color(GRAY, 1.0), {"x_boards": TAKES}, {"x_boards": [LIME]}]
		"notice": return ["Paper color", Color(PARCH, 1.0), {"sg_parchment": PARCH, "x_moist": [PARCH]}, {"x_moist": [PEN]}]
	return ["Board color", Color(GROUND[what], 1.0), {"x_boards": GROUND[what].a}] if GROUND.has(what) else []


static func draw(id: String, k: Dictionary) -> void:
	match id.get_file():
		"sign_crossroads": _crossroads(k)
		"sign_notice": _notice(k)
		"sign_stake": _stake(k)
		_: _trade(k, id.get_file().trim_prefix("sign_"))


# (village_street.gd has the solid shapes; it loads this file, so it is asked for by name)
static func _street() -> GDScript:
	return load("res://scripts/village_street.gd")


# ---------------------------------------------------------------- outlines

# A closed outline from a drawing: [[x, y (down), sharp?], ...] in units of s metres; round through every corner that isn't sharp.
static func _shape(spec: Array, s: float, step := 0.02, by := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := spec.size()
	var pt := func(i: int) -> Vector2: return (Vector2(spec[posmod(i, m)][0], -float(spec[posmod(i, m)][1])) + by) * s
	var sharp := func(i: int) -> bool: return spec[posmod(i, m)].size() > 2
	for i in m:
		var a: Vector2 = pt.call(i)
		var b: Vector2 = pt.call(i + 1)
		var a0: Vector2 = a * 2.0 - b if sharp.call(i) else pt.call(i - 1)
		var b1: Vector2 = b * 2.0 - a if sharp.call(i + 1) else pt.call(i + 2)
		var l := a.distance_to(b)
		a0 = a + (a0 - a).limit_length(l * 1.2)
		b1 = b + (b1 - b).limit_length(l * 1.2)
		var n := 1 if sharp.call(i) and sharp.call(i + 1) else maxi(int(ceil(l / step)), 1)
		for j in n:
			out.append(a.cubic_interpolate(b, a0, b1, float(j) / n))
	return _tidy(out)


# Counterclockwise, without corners that sit on each other or say nothing.
static func _tidy(q: PackedVector2Array, near := 0.0012) -> PackedVector2Array:
	var a := 0.0
	for i in q.size():
		a += q[i].cross(q[(i + 1) % q.size()])
	if a < 0.0:
		q.reverse()
	var out := PackedVector2Array()
	for p in q:
		if out.is_empty() or out[out.size() - 1].distance_to(p) > near:
			out.append(p)
	while out.size() > 3 and out[0].distance_to(out[out.size() - 1]) <= near:
		out.remove_at(out.size() - 1)
	return out


# The outline d further in (or out: d under 0), corner for corner.
static func _in(q: PackedVector2Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := q.size()
	for i in m:
		var t0 := (q[i] - q[(i + m - 1) % m]).normalized()
		var t1 := (q[(i + 1) % m] - q[i]).normalized()
		var n0 := Vector2(-t0.y, t0.x)
		var n1 := Vector2(-t1.y, t1.x)
		out.append(q[i] + (n0 + n1) * d / maxf(1.0 + n0.dot(n1), 0.4))
	return out


# How far p is from the outline.
static func _off(q: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in q.size():
		best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, q[i], q[(i + 1) % q.size()])))
	return sqrt(best)


# (a board's grain: u across it, v along it, far from the shader's own sword cuts, which are for shields)
static func _grain(p: Vector2, along_x: bool, z := 0.0) -> Vector2:
	return Vector2((p.y if along_x else p.x) + z + 11.0, (p.x if along_x else p.y) + 7.0)


# An outline cut out of a board: from z0 to z1 of xf, its edges bevelled, or rubbed round (soft). rim: the color of its sides.
static func _cut(k: Dictionary, bucket: String, xf: Transform3D, q: PackedVector2Array, z0: float, z1: float, bev: float, col: Color, seed := 0.1, along_x := true, rim := Color(-1, 0, 0), back := true, soft := false) -> void:
	var st := FK.s(k, bucket)
	var m := q.size()
	var face := _in(q, bev)
	var side := col if rim.r < 0.0 else rim
	var tris := Geometry2D.triangulate_polygon(face)
	if tris.is_empty():
		push_error("village_signs: an outline that crosses itself")
	for z: float in ([z1, z0] if back else [z1]):
		FK.grp(st, seed)
		for t in range(0, tris.size(), 3):
			var c := []
			for j in 3:
				var p := face[tris[t + j]]
				c.append([xf * Vector3(p.x, p.y, z), col, _grain(p, along_x)])
			FK.tri(st, c[0], c[1], c[2], xf.basis.z * (1.0 if z == z1 else -1.0))
	var rings := [[face, z1, 0.0, col], [q, z1 - bev, bev, side], [q, z0 + (bev if back else 0.0), bev + z1 - z0, side]]
	if back:
		rings.append([face, z0, 2.0 * bev + z1 - z0, col])
	if soft:
		rings.insert(1, [_in(q, bev * 0.29), z1 - bev * 0.29, bev * 0.5, side])
		if back:
			rings.insert(4, [_in(q, bev * 0.29), z0 + bev * 0.29, bev * 1.5 + z1 - z0, side])
	FK.grp(st, seed)
	for r in rings.size() - 1:
		for i in m:
			var j := (i + 1) % m
			var c := []
			for e: Array in [[r, i], [r + 1, i], [r + 1, j], [r, j]]:
				var g: Array = rings[e[0]]
				var p: Vector2 = g[0][e[1]]
				c.append([xf * Vector3(p.x, p.y, g[1]), g[3], _grain(p, along_x, g[2])])
			var t := q[j] - q[i]
			FK.quad(st, c[0], c[1], c[2], c[3], xf.basis * Vector3(t.y, -t.x, 0).normalized() + xf.basis.z * (0.0 if is_equal_approx((rings[r][0] as PackedVector2Array)[0].distance_to((rings[r + 1][0] as PackedVector2Array)[0]), 0.0) else (0.5 if r < 2 else -0.5)))


# How high a carving stands at p: up from the outline in a quarter round of r, to H, and `dome` more in its middle.
static func _swell(q: PackedVector2Array, H: float, r: float, dome := 0.0, wide := 0.1) -> Callable:
	return func(p: Vector2) -> float:
		var d := _off(q, p) if Geometry2D.is_point_in_polygon(p, q) else 0.0
		return H * sqrt(maxf(1.0 - pow(1.0 - minf(d / r, 1.0), 2.0), 0.0)) + dome * smoothstep(0.0, 1.0, minf(d / wide, 1.0))


# Carving that swells out of a face: `up` (p -> height over xf's z = 0) over the outline, its edge cut straight down to `foot` (under 0:
# no edge, it only sinks into the carving under it); col a Color or col(p, d);
# plain: painted so thick that no grain and no chip shows.
static func _relief(k: Dictionary, bucket: String, xf: Transform3D, q: PackedVector2Array, up: Callable, r: float, col, step := 0.018, seed := 0.1, along_x := true, foot := 0.019, plain := false) -> void:
	var pts := PackedVector2Array()
	var edge := 0
	for e: Array in [[0.0, 1.0], [0.14, 1.0], [0.5, 1.15], [1.0, 1.3]]:   # (rings close together where it turns over)
		var rings := [q] if float(e[0]) == 0.0 else Geometry2D.offset_polygon(q, -r * float(e[0]), Geometry2D.JOIN_MITER)
		for g: PackedVector2Array in rings:
			for i in g.size():
				var a := g[i]
				var b := g[(i + 1) % g.size()]
				var n := maxi(int(round(a.distance_to(b) / (step * float(e[1])))), 1)
				for j in n:
					var p := a.lerp(b, float(j) / n)
					if edge > 0 and pts.size() > edge and pts[pts.size() - 1].distance_to(p) < step * 0.3:
						continue
					pts.append(p)
		if edge == 0:
			edge = pts.size()
	var box := Rect2(q[0], Vector2.ZERO)
	for p in q:
		box = box.expand(p)
	var gs := step * 1.45
	for i in int(box.size.x / gs) + 1:
		for j in int(box.size.y / (gs * 0.87)) + 1:
			var p := box.position + Vector2((i + 0.5 * (j % 2) + 0.12 * MS._h(i * 7 + j, 0.3)) * gs, (j + 0.5 + 0.12 * MS._h(i + j * 5, 0.6)) * gs * 0.87)
			if Geometry2D.is_point_in_polygon(p, q) and _off(q, p) > r + gs * 0.45:
				pts.append(p)
	var at := []
	for i in pts.size():
		var p := pts[i]
		var d := 0.0 if i < edge else _off(q, p)
		at.append([xf * Vector3(p.x, p.y, float(up.call(p)) if i >= edge else (FACE + 0.0058 if foot > 0.0 else float(up.call(p)) - 0.0045)), col.call(p, d) if col is Callable else col, _grain(p * 0.03, along_x) if plain else _grain(p, along_x, d * 0.5)])
	var st := FK.s(k, bucket)
	FK.grp(st, seed)
	var tris := Geometry2D.triangulate_delaunay(pts)
	var used := {}
	for t in range(0, tris.size(), 3):
		var a := pts[tris[t]]
		var b := pts[tris[t + 1]]
		var c := pts[tris[t + 2]]
		if absf((b - a).cross(c - a)) < 1e-8 or not Geometry2D.is_point_in_polygon((a + b + c) / 3.0, q):
			continue
		FK.tri(st, at[tris[t]], at[tris[t + 1]], at[tris[t + 2]], xf.basis.z)
		for j in 3:
			var e := Vector2i(mini(tris[t + j], tris[t + (j + 1) % 3]), maxi(tris[t + j], tris[t + (j + 1) % 3]))
			used[e] = int(used.get(e, 0)) + 1
	for i in edge:   # (where the net passed behind a stretch of the outline, the triangle it left out)
		var j := (i + 1) % edge
		if used.has(Vector2i(mini(i, j), maxi(i, j))):
			continue
		for c in range(edge, pts.size()):
			if used.get(Vector2i(i, c), 0) == 1 and used.get(Vector2i(j, c), 0) == 1:
				FK.tri(st, at[i], at[j], at[c], xf.basis.z)
				break
	if foot < 0.0:
		return
	FK.grp(st, seed)
	for i in q.size():   # (the straight edge)
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var c := []
		for e: Array in [[a, FACE + 0.0058], [b, FACE + 0.0058], [b, foot], [a, foot]]:
			var p: Vector2 = e[0]
			c.append([xf * Vector3(p.x, p.y, e[1]), col.call(p, 0.0) if col is Callable else col, _grain(p * 0.03, along_x) if plain else _grain(p, along_x)])
		FK.quad(st, c[0], c[1], c[2], c[3], xf.basis * Vector3(b.y - a.y, a.x - b.x, 0))


# ---------------------------------------------------------------- iron

# Forged flat bar along pts: half[i] = Vector2(half its width along `side`, half its thickness), its corners hammered off (cham: how much;
# crisp: each face flat, as a timber's). turn[i]: twisted.
static func _bar(k: Dictionary, bucket: String, pts: Array, half: Array, side: Vector3, col: Color, seed := 0.1, turn := [], cham := 0.5, crisp := false) -> void:
	var st := FK.s(k, bucket)
	var m := pts.size()
	var rings := []
	var mids := []
	var run := 0.0
	for i in m:
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var sd: Vector3 = (side - t * side.dot(t)).normalized()
		if not turn.is_empty():
			sd = sd.rotated(t, turn[i])
		var up: Vector3 = t.cross(sd)
		var h: Vector2 = half[mini(i, half.size() - 1)]
		var c := minf(h.x, h.y) * cham
		var ring := []
		for e: Vector2 in [Vector2(h.x, h.y - c), Vector2(h.x - c, h.y), Vector2(c - h.x, h.y), Vector2(-h.x, h.y - c), Vector2(-h.x, c - h.y), Vector2(c - h.x, -h.y), Vector2(h.x - c, -h.y), Vector2(h.x, c - h.y)]:
			ring.append([(pts[i] as Vector3) + sd * e.x + up * e.y, col, Vector2(e.x + e.y + 11.0, run + 7.0)])
		rings.append(ring)
		mids.append(pts[i])
	FK.grp(st, seed)
	for j in 8:
		if crisp:
			FK.grp(st, seed)
		for i in m - 1:
			var a: Array = rings[i][j]
			var b: Array = rings[i][(j + 1) % 8]
			var c: Array = rings[i + 1][(j + 1) % 8]
			var d: Array = rings[i + 1][j]
			FK.quad(st, a, b, c, d, ((a[0] as Vector3) + b[0]) * 0.5 - mids[i] + ((c[0] as Vector3) + d[0]) * 0.5 - mids[i + 1])
	for e: int in [0, m - 1]:
		FK.grp(st, seed)
		var o: Vector3 = mids[e] - mids[1 if e == 0 else m - 2]
		for j in range(1, 7):
			FK.tri(st, rings[e][0], rings[e][j], rings[e][j + 1], o)


# A closed ring of round bar along pts (each once), t thick.
static func _loop(k: Dictionary, bucket: String, pts: Array, axis: Vector3, t: float, col: Color, n := 5) -> void:
	var st := FK.s(k, bucket)
	var m := pts.size()
	var rings := []
	for i in m:
		var d: Vector3 = ((pts[(i + 1) % m] as Vector3) - pts[(i + m - 1) % m]).normalized()
		var o: Vector3 = d.cross(axis).normalized()
		var ring := []
		for j in n:
			var a := TAU * (j + 0.5) / n
			ring.append([(pts[i] as Vector3) + (o * cos(a) + axis * sin(a)) * t, col, Vector2(float(j) / n, float(i) / m)])
		rings.append(ring)
	FK.grp(st, 0.3)
	for i in m:
		for j in n:
			var a: Array = rings[i][j]
			var b: Array = rings[i][(j + 1) % n]
			var c: Array = rings[(i + 1) % m][(j + 1) % n]
			var d: Array = rings[(i + 1) % m][j]
			FK.quad(st, a, b, c, d, (a[0] as Vector3) + b[0] + c[0] + d[0] - (pts[i] as Vector3) * 2.0 - (pts[(i + 1) % m] as Vector3) * 2.0)


# A chain's link standing up y in the plane of `wide`: H half its height, r its half width (to the middle of the bar).
static func _link(k: Dictionary, c: Vector3, H: float, r: float, t: float, wide: Vector3, half := 4) -> void:
	var pts := []
	for s: float in [1.0, -1.0]:
		for i in half + 1:
			var a := PI * i / half
			pts.append(c + wide * cos(a) * r * s + Vector3.UP * (sin(a) * r + H - r) * s)
	if H - r < 0.001:   # (an eye: round)
		pts = range(half * 2 + 2).map(func(i: int) -> Vector3: return c + wide * cos(TAU * i / (half * 2 + 2)) * r + Vector3.UP * sin(TAU * i / (half * 2 + 2)) * r)
	_loop(k, "x_iron", pts, wide.cross(Vector3.UP), t, IRON_W)


# A hammered nail or rivet head: n flats round, standing out along d.
static func _head(k: Dictionary, at: Vector3, d: Vector3, r: float, col := IRON_W, n := 7, tall := 0.55) -> void:
	var st := FK.s(k, "x_iron")
	var b := MS._to(d)
	FK.grp(st, MS._h(at.x * 31.0 + at.y * 17.0 + at.z * 7.0))
	var ring := func(rr: float, y: float) -> Array:
		return range(n).map(func(i: int) -> Array: return [at + b * Vector3(cos(TAU * i / n) * rr, y, sin(TAU * i / n) * rr), col, Vector2(float(i) / n, y)])
	var r0: Array = ring.call(r, -r * 0.35)
	var r1: Array = ring.call(r * 0.82, r * tall * 0.6)
	var tip := [at + b.y * r * tall, col, Vector2.ZERO]
	for i in n:
		var j := (i + 1) % n
		FK.quad(st, r0[i], r0[j], r1[j], r1[i], (r0[i][0] as Vector3) - at + (r0[j][0] as Vector3) - at)
		FK.tri(st, tip, r1[i], r1[j], d)


# A forged block or collar.
static func _block(k: Dictionary, c: Vector3, s: Vector3, bas := Basis(), col := IRON_W, bev := 0.003, bucket := "x_iron", seed := 0.2) -> void:
	_cut(k, bucket, Transform3D(bas, c), PackedVector2Array([Vector2(-s.x, -s.y) * 0.5, Vector2(s.x, -s.y) * 0.5, Vector2(s.x, s.y) * 0.5, Vector2(-s.x, s.y) * 0.5]), -s.z * 0.5, s.z * 0.5, bev, col, seed)


# Round and round towards c: from angle a0 (0 along +x, up y), `turns` of them (under 0: clockwise), r wide until `hold` radians on.
static func _curl(c: Vector2, r: float, a0: float, turns: float, hold: float, last := 0.24, step := 0.47) -> Array:
	var all := absf(turns) * TAU
	var n := int(ceil(all / step))
	return range(n + 1).map(func(i: int) -> Vector2:
		var a := all * i / n
		return c + Vector2.from_angle(a0 + a * signf(turns)) * r * pow(last, maxf(a - hold, 0.0) / (all - hold)))


# A smooth way through a few points, n steps between each two.
static func _flow(q: Array, n: int) -> Array:
	var out := []
	for i in q.size() - 1:
		var a: Vector2 = q[i]
		var b: Vector2 = q[i + 1]
		for j in n:
			out.append(a.cubic_interpolate(b, q[i - 1] if i > 0 else a * 2.0 - b, q[i + 2] if i < q.size() - 2 else b * 2.0 - a, float(j) / n))
	out.append(q[-1])
	return out


# ---------------------------------------------------------------- the trade signs

const GROUND := {   # (what its board is painted: alpha 1; TAKES: bare wood. No emblem has these alphas: color_row)
	"tavern": Color(0.12, 0.26, 0.18, 0.83),
	"cobbler": Color(0.88, 0.79, 0.58, 0.83),
	"baker": Color(0.38, 0.1, 0.09, 0.83),
	"smith": Color(0.75, 0.59, 0.34, 0.83),
	"locksmith": Color(0.1, 0.18, 0.34, 0.83),
	"fishmonger": Color(0.3, 0.19, 0.11, TAKES),
}
const BOARDS := {   # (the outlines, and how far from the middle the chains hold them)
	"round": [[[58, 0], [54.5, -19.8], [44.4, -37.3], [29, -50.2], [10.1, -57.1], [-10.1, -57.1], [-29, -50.2], [-44.4, -37.3], [-54.5, -19.8], [-58, 0], [-54.5, 19.8], [-44.4, 37.3], [-29, 50.2], [-10.1, 57.1], [10.1, 57.1], [29, 50.2], [44.4, 37.3], [54.5, 19.8]], 29.0],
	"shield": [[[-54, -54, 1], [54, -54, 1], [54, -4], [49, 20], [35, 40], [16, 53], [0, 61, 1], [-16, 53], [-35, 40], [-49, 20], [-54, -4]], 36.0],
	"board": [[[-62, -50, 1], [-32, -56], [0, -58], [32, -56], [62, -50, 1], [62, 46, 1], [32, 52], [0, 54], [-32, 52], [-62, 46, 1]], 36.0],
}
const OF := {"tavern": "round", "cobbler": "shield", "baker": "board", "smith": "round", "locksmith": "board", "fishmonger": "shield"}
const ARM := 0.99      # the arm's height over the board's lowest point, more or less
const HANG := Vector2(0.6, 0.345)   # the board's middle: out from the wall, up


static func _trade(k: Dictionary, what: String) -> void:
	var spec: Array = BOARDS[OF[what]]
	var q := _shape(spec[0], U, 0.075 if OF[what] == "round" else 0.06)
	_board(k, q, GROUND[what], MS._h(what.length(), 0.3))
	_bracket(k)
	var off: float = spec[1] * U
	var top := -INF
	for i in q.size():   # (where the chain meets its top edge)
		var hit: Variant = Geometry2D.segment_intersects_segment(q[i], q[(i + 1) % q.size()], Vector2(off, 0.0), Vector2(off, 1.0))
		if hit != null:
			top = maxf(top, (hit as Vector2).y)
	for s: float in [-1.0, 1.0]:
		_chain(k, HANG.x + s * off, HANG.y + top)
	for face: float in [1.0, -1.0]:
		var xf := Transform3D(Basis(Vector3(0, 0, -face), Vector3.UP, Vector3(face, 0, 0)), Vector3(0, HANG.y, HANG.x))
		match what:
			"tavern": _tankard(k, xf)
			"cobbler": _boot(k, xf)
			"baker": _loaf(k, xf)
			"smith": _anvil(k, xf)
			"locksmith": _key(k, xf)
			"fishmonger": _fish(k, xf)
	var S := _street()
	var ring := []
	for i in range(0, q.size(), 1 if q.size() < 20 else 2):
		ring.append(q[i])
	var flat := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(0, HANG.y, HANG.x))
	S.hull(k, ring.map(func(p: Vector2) -> Vector3: return flat * Vector3(p.x, p.y, 0.022)), ring.map(func(p: Vector2) -> Vector3: return flat * Vector3(p.x, p.y, -0.022)))
	S.box(k, Vector3(0, ARM, 0.5), Vector3(0.024, 0.03, 0.96))
	S.box(k, Vector3(0, ARM - 0.14, 0.006), Vector3(0.07, 0.56, 0.012))


# Three planks lying one over the other, let into an iron band riveted round them.
static func _board(k: Dictionary, q: PackedVector2Array, col: Color, seed: float) -> void:
	var xf := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(0, HANG.y, HANG.x))
	var lo := INF
	var hi := -INF
	for p in q:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var cuts := [lo - 0.01, lerpf(lo, hi, 0.34 + 0.03 * (seed - 0.5)), lerpf(lo, hi, 0.665 - 0.03 * (seed - 0.5)), hi + 0.01]
	for i in 3:
		var strip := PackedVector2Array([Vector2(-1, float(cuts[i]) + 0.0016), Vector2(1, float(cuts[i]) + 0.0016), Vector2(1, float(cuts[i + 1]) - 0.0016), Vector2(-1, float(cuts[i + 1]) - 0.0016)])
		var part := _tidy(Geometry2D.intersect_polygons(q, strip)[0], 0.004)
		var sd := MS._h(i, seed)
		var c := col.lightened(0.07 * sd) if i % 2 else col.darkened(0.1 * sd)
		var t := 0.0172 + 0.0009 * MS._h(i, seed + 0.4)
		_cut(k, "x_boards", xf, part, -t, t, 0.0035, Color(c.r, c.g, c.b, col.a), sd, true, Color(0.3, 0.2, 0.12, 0.5))
	_cut(k, "x_boards", xf, _in(q, 0.01), -0.006, 0.006, 0.001, Color(0.12, 0.08, 0.05, 0.5), seed)   # (the tongues in the joints: no light comes through)
	# the band: a lip on either face, hammered over the edge
	var st := FK.s(k, "x_iron")
	var prof := [[0.03, 0.014], [0.0285, 0.0217], [0.0, 0.0225], [-0.0045, 0.018], [-0.0045, -0.018], [0.0, -0.0225], [0.0285, -0.0217], [0.03, -0.014]]
	var rings := prof.map(func(e: Array) -> Array: return [_in(q, e[0]), e[1]])
	FK.grp(st, seed)
	var m := q.size()
	for r in rings.size() - 1:
		if r == 1 or r == 2 or r == 5 or r == 6:
			FK.grp(st, seed)
		for i in m:
			var j := (i + 1) % m
			var c := []
			for e: Array in [[r, i], [r + 1, i], [r + 1, j], [r, j]]:
				var p: Vector2 = rings[e[0]][0][e[1]]
				c.append([xf * Vector3(p.x, p.y, rings[e[0]][1]), IRON, Vector2(p.x, p.y)])
			var t := q[j] - q[i]
			var way: float = prof[r + 1][0] - prof[r][0]
			var rise: float = prof[r + 1][1] - prof[r][1]
			FK.quad(st, c[0], c[1], c[2], c[3], xf.basis * (Vector3(t.y, -t.x, 0).normalized() * -rise + Vector3(0, 0, -way)))
	var mid := _in(q, 0.0135)
	var all := 0.0
	for i in m:
		all += mid[i].distance_to(mid[(i + 1) % m])
	var n := int(round(all / 0.215))
	var gone := 0.0
	var next := 0.04
	for i in m:
		var a := mid[i]
		var b := mid[(i + 1) % m]
		var l := a.distance_to(b)
		while next <= gone + l and next < all - 0.01:
			var p := a.lerp(b, (next - gone) / l)
			for f: float in [1.0, -1.0]:
				_head(k, xf * Vector3(p.x, p.y, 0.022 * f), xf.basis.z * f, 0.009, IRON_W, 6)
			next += all / n
		gone += l


# Five links from an eye under the arm to an eye bolt in the board's edge.
static func _chain(k: Dictionary, z: float, top: float) -> void:
	var t := 0.0042
	var R := 0.0125
	var a := Vector3(0, ARM - 0.027, z)
	var b := Vector3(0, top + 0.022, z)
	_block(k, Vector3(0, ARM, z), Vector3(0.034, 0.041, 0.024), Basis(), IRON_W, 0.004)
	_link(k, a, R, R, t, Vector3.BACK)
	_link(k, b, R, R, t, Vector3.BACK)
	FK.sweep(FK.s(k, "x_iron"), [Vector3(0, top - 0.004, z), Vector3(0, top + 0.012, z)], [0.0055, 0.005], IRON_W, 6, 0.2, Vector3.RIGHT, false)
	_block(k, Vector3(0, top + 0.004, z), Vector3(0.026, 0.006, 0.03), Basis(), IRON_W, 0.0015)
	var n := 5
	var H := (a.y - b.y - 2.0 * R + 2.0 * t * (n + 1)) / (2.0 * n) + 0.0005
	var y := a.y - R - H + 2.0 * t
	for i in n:
		_link(k, Vector3(0, y, z), H, 0.0125, t, Vector3.RIGHT if i % 2 == 0 else Vector3.BACK)
		y -= 2.0 * H - 2.0 * t - 0.0005


# Plate, arm, brace: all of it lies in the plane x = 0 but the plate.
static func _bracket(k: Dictionary) -> void:
	var A := ARM
	var to3 := func(p: Vector2) -> Vector3: return Vector3(0, A + p.y, p.x)
	# the plate on the wall, a leaf's point at either end
	var plate := _shape([[0, -148, 1], [15, -122], [33, -108], [20, -92, 1], [27, -80, 1], [27, 372, 1], [20, 384, 1], [33, 400], [14, 416], [0, 440, 1], [-14, 416], [-33, 400], [-20, 384, 1], [-27, 372, 1], [-27, -80, 1], [-20, -92, 1], [-33, -108], [-15, -122]], 0.001, 0.02)
	_cut(k, "x_iron", Transform3D(Basis(), Vector3(0, A, 0)), plate, 0.0, 0.0105, 0.0025, IRON, 0.35, false, IRON, true)
	for y: float in [0.102, -0.075, -0.225, -0.402]:
		_head(k, Vector3(0, A + y, 0.0105), Vector3.BACK, 0.0125, IRON_W, 5, 0.75)
	# the arm: square bar, twisted between the chains
	_block(k, Vector3(0, A, 0.014), Vector3(0.042, 0.048, 0.016), Basis(), IRON_W, 0.004)
	var pts := [Vector3(0, A, 0.004), Vector3(0, A, 0.47)]
	var turn := [0.0, 0.0]
	for i in range(1, 17):
		pts.append(Vector3(0, A, lerpf(0.47, 0.73, i / 16.0)))
		turn.append(TAU * i / 16.0)
	pts.append(Vector3(0, A, 0.915))
	turn.append(TAU)
	_bar(k, "x_iron", pts, [Vector2(0.0115, 0.0115)], Vector3.RIGHT, IRON, 0.3, turn, 0.22, true)
	TS._turn(FK.s(k, "x_iron"), Vector3(0, A, 0.9), Vector3.BACK, [[0.0, 0.0, IRON_W], [0.018, 0.0], [0.0195, 0.004], [0.018, 0.012], [0.01, 0.016], [0.0115, 0.022], [0.0225, 0.034], [0.0225, 0.046], [0.013, 0.058], [0.0075, 0.066], [0.0095, 0.072], [0.0, 0.1]], 12, 0.4)
	# the brace: a C whose two ends curl in under the arm and against the plate
	var hold := PI * 0.5
	var c1 := Vector2(0.29, -0.0665)
	var c2 := Vector2(0.0585, -0.325)
	var low := _curl(c2, 0.045, -PI * 0.5, -1.3, hold)
	low.reverse()
	var path := low
	var w := []
	for i in range(1, 9):
		var a := lerpf(-PI * 0.5, 0.0, i / 9.0)
		path.append(Vector2(c2.x + cos(a) * (c1.x + 0.05 - c2.x), c1.y + sin(a) * (c1.y - c2.y + 0.045)))
	path.append_array(_curl(c1, 0.05, 0.0, 1.3, hold))
	for i in path.size():
		var e := minf(float(i), float(path.size() - 1 - i)) / 14.0
		w.append(Vector2(lerpf(0.0075, 0.013, minf(e, 1.0)), lerpf(0.0035, 0.0052, minf(e, 1.0))))
	_bar(k, "x_iron", path.map(to3), w, Vector3.RIGHT, IRON, 0.5)
	# a tendril welded to it, filling the corner, and a small one riding on the arm
	var on := func(a: float, d: float) -> Vector2: return Vector2(c2.x + cos(a) * (c1.x + 0.05 - c2.x - d), c1.y + sin(a) * (c1.y - c2.y + 0.045 - d))
	var ten := _flow([on.call(-1.32, 0.0085), on.call(-1.12, 0.0085), on.call(-0.9, 0.0105), Vector2(0.2425, -0.24), Vector2(0.2425, -0.182)], 2)
	ten.append_array(_curl(Vector2(0.168, -0.178), 0.0745, 0.0, 1.45, 1.2, 0.24, 0.4))
	var up := _flow([Vector2(0.006, 0.075), Vector2(0.028, 0.041), Vector2(0.075, 0.0195), Vector2(0.125, 0.0155)], 3)
	up.pop_back()
	up.append_array(_curl(Vector2(0.138, 0.0495), 0.034, -PI * 0.5, 1.25, hold))
	for e: Array in [[ten, 0.0095, 0.0042], [up, 0.0095, 0.004]]:
		var line: Array = e[0]
		var ws := range(line.size()).map(func(i: int) -> Vector2: return Vector2(e[1], e[2]) * (1.0 - 0.45 * i / (line.size() - 1.0)))
		_bar(k, "x_iron", line.map(to3), ws, Vector3.RIGHT, IRON, 0.7)
		_knob(k, to3.call(line[-1]), 0.0075)
	_knob(k, to3.call(path[0]), 0.0095)
	_knob(k, to3.call(path[-1]), 0.0095)
	# the collars that hold it all together
	var mid: Vector2 = on.call(-1.16, 0.004)
	_block(k, to3.call(mid), Vector3(0.033, 0.026, 0.022), Basis(Vector3.RIGHT, -atan2(cos(-1.16) * 0.3, -sin(-1.16) * 0.28)))
	_block(k, Vector3(0, A - 0.006, c1.x), Vector3(0.033, 0.036, 0.022))
	_block(k, Vector3(0, A + 0.004, 0.112), Vector3(0.031, 0.036, 0.02))
	_head(k, Vector3(0, A + c2.y, 0.017), Vector3.BACK, 0.009)


static func _knob(k: Dictionary, at: Vector3, r: float) -> void:
	FK.into(FK.s(k, "x_iron"), Transform3D(Basis(), at), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(r * 1.25, r, r), IRON_W, 4, 8))


# ---------------------------------------------------------------- the emblems (xf: the middle of a face's wood, z out of it)

const FACE := 0.0178   # the planks' face


# A few outlines grown into one (the outside only).
static func _union(all: Array) -> PackedVector2Array:
	var acc: PackedVector2Array = all[0]
	for i in range(1, all.size()):
		var best := PackedVector2Array()
		for g: PackedVector2Array in Geometry2D.merge_polygons(acc, all[i]):
			if absf(TS._area(Array(g))) > absf(TS._area(Array(best))):
				best = g
		acc = best
	return acc


static func _circle(c: Vector2, r: float, n := 16) -> PackedVector2Array:
	return PackedVector2Array(range(n).map(func(i: int) -> Vector2: return c + Vector2.from_angle(TAU * i / n) * r))


# The dark line round an emblem: a thin board of its own under it.
static func _under(k: Dictionary, xf: Transform3D, q: PackedVector2Array, out := 0.0065, z := 0.0215) -> void:
	for g: PackedVector2Array in Geometry2D.offset_polygon(q, out, Geometry2D.JOIN_MITER):
		_cut(k, "x_boards", xf, _tidy(g, 0.006), 0.012, z, 0.0015, INK, 0.4, true, INK, false)


# Half a round thing lying in a face along x at height y: prof [[x, radius], ...].
static func _lying(k: Dictionary, bucket: String, xf: Transform3D, y: float, prof: Array, col: Color, n := 7, z := 0.015) -> void:
	MS._sheet(FK.s(k, bucket), prof.size() - 1, n, func(i: int, j: int) -> Array:
		var a := PI * j / n
		var r: float = prof[i][1]
		return [xf * Vector3(prof[i][0], y + cos(a) * r, z + sin(a) * r), col, Vector2(prof[i][0], a * 0.02)], xf.basis.z, 0.2)


# A ring lying in a face round c: prof [[radius, height], ...] from its inner edge over to its outer one; crisp: every step its own facet.
static func _band(k: Dictionary, bucket: String, xf: Transform3D, c: Vector2, prof: Array, col: Color, n := 24, crisp := false) -> void:
	var st := FK.s(k, bucket)
	FK.grp(st, 0.2)
	for i in prof.size() - 1:
		if crisp:
			FK.grp(st, 0.2)
		for j in n:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var p := c + Vector2.from_angle(TAU * (e[1] % n) / n) * float(prof[e[0]][0])
				q.append([xf * Vector3(p.x, p.y, prof[e[0]][1]), col, Vector2(p.x, p.y)])
			var o := Vector2.from_angle(TAU * (j + 0.5) / n)
			var way := Vector2(prof[i + 1][0], prof[i + 1][1]) - Vector2(prof[i][0], prof[i][1])
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * Vector3(o.x * -way.y, o.y * -way.y, way.x))


# A staved tankard, its iron hoops, and more foam than ale.
static func _tankard(k: Dictionary, xf: Transform3D) -> void:
	var s := U * 1.13
	var by := Vector2(-2, -5.8)
	var at := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3((x + by.x) * s, (-y + by.y) * s, z)
	var body := _shape([[-24, -25, 1], [14, -25, 1], [16, 27, 1], [-26, 27, 1]], s, 0.1, by)
	var froth := [[-25, -28, 8.5], [-16, -36, 9.5], [-4, -39, 11], [8, -36, 9.5], [16, -29, 8.5], [-14, -26, 9], [-2, -26, 9.5], [9, -25, 7.5]]
	var foam := _union(froth.map(func(e: Array) -> PackedVector2Array: return _circle((Vector2(e[0], -e[1]) + by) * s, e[2] * s, 14)))
	_under(k, xf, _union([body, foam]))
	var hoop := [Vector2(12, -15), Vector2(20.5, -16), Vector2(27.5, -12), Vector2(30.5, -3.5), Vector2(29, 6), Vector2(23, 13), Vector2(12, 16)]
	var way := []
	for i in hoop.size() - 1:
		for j in 2:
			way.append((hoop[i] as Vector2).cubic_interpolate(hoop[i + 1], hoop[maxi(i - 1, 0)], hoop[mini(i + 2, hoop.size() - 1)], j * 0.5))
	way.append(hoop[-1])
	_bar(k, "x_boards", way.map(func(p: Vector2) -> Vector3: return at.call(p.x, p.y, 0.0165)), [Vector2(0.0042, 0.0215)], xf.basis.z, INK, 0.4)
	_bar(k, "x_boards", way.map(func(p: Vector2) -> Vector3: return at.call(p.x, p.y, 0.0265)), [Vector2(0.0165, 0.0148)], xf.basis.z, Color(0.62, 0.4, 0.18, 0.5), 0.6)
	# the staves
	var st := FK.s(k, "x_boards")
	var n := 7
	var skin := func(a: float, y: float, out: float) -> Vector3:   # (a -1..1 across its front)
		var f := (y + 25.0) / 52.0
		return at.call(-5.0 + sin(a * PI * 0.48) * lerpf(19.0, 21.0, f) * (1.0 + out * 4.0), y, 0.0145 + pow(cos(a * PI * 0.48), 0.8) * 0.041 + out)
	for i in n:
		var c := Color(0.78, 0.56, 0.3, 0.5).lightened(0.1 * MS._h(i, 0.7)) if i % 2 else Color(0.71, 0.49, 0.25, 0.5).darkened(0.1 * MS._h(i, 0.2))
		MS._sheet(st, 3, 2, func(r: int, j: int) -> Array:
			var y := [-25.0, -12.0, 14.0, 27.0][r] as float
			return [skin.call(lerpf(-1.0, 1.0, (i + j * 0.5) / n), y, 0.0012 if j == 1 else -0.0022), c, Vector2(i * 0.05 + j * 0.03 + 11.0, 7.0 - y * s)], xf.basis.z, MS._h(i, 0.5))
	for y: float in [-25.0, 27.0]:   # (its two ends)
		FK.grp(st, 0.1)
		for i in 8:
			FK.tri(st, [at.call(-5.0, y, 0.012), Color(0.4, 0.24, 0.1, 0.5), Vector2(11, 7)], [skin.call(i / 4.0 - 1.0, y, -0.0015), Color(0.4, 0.24, 0.1, 0.5), Vector2(11, 7)], [skin.call((i + 1) / 4.0 - 1.0, y, -0.0015), Color(0.4, 0.24, 0.1, 0.5), Vector2(11, 7)], xf.basis.y * (1.0 if y < 0.0 else -1.0))
	for y: float in [-13.0, 15.0]:
		MS._sheet(FK.s(k, "x_iron"), 3, 12, func(r: int, j: int) -> Array:
			return [skin.call(j / 6.0 - 1.0, y + [-2.6, -2.1, 2.1, 2.6][r], [-0.003, 0.0042, 0.0042, -0.003][r]), IRON, Vector2(j, r)], xf.basis.z, 0.3)
		_head(k, skin.call(-0.28, y, 0.0045), xf.basis * Vector3(-0.42, 0, 0.9).normalized(), 0.0065)
	_relief(k, "x_boards", xf, foam, func(p: Vector2) -> float:
		var best := 0.0
		for e: Array in froth:
			best = maxf(best, pow(float(e[2]) * s, 2.0) - p.distance_squared_to((Vector2(e[0], -e[1]) + by) * s))
		return FACE + sqrt(best) * 0.92, 0.012, func(_p: Vector2, d: float) -> Color: return Color(0.97, 0.92, 0.8, 1.0).darkened(0.22 * (1.0 - minf(d / 0.02, 1.0))), 0.0175, 0.5, true, 0.019, true)


# An ankle boot: a cuff turned down, laced up its front.
static func _boot(k: Dictionary, xf: Transform3D) -> void:
	var s := U
	var by := Vector2(-9, 6.2)
	var at := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3((x + by.x) * s, (-y + by.y) * s, z)
	var upper := _shape([[-17, -26, 1], [13, -26, 1], [12.5, -10], [15.5, 0], [24, 6.5], [34, 11], [40, 19.5], [39.5, 28.5, 1], [-17, 28.5, 1], [-18.5, 16], [-15.5, 2], [-15.5, -12]], s, 0.03, by)
	var cuff := _shape([[-22, -36, 1], [-4, -37.5], [17, -36, 1], [19.5, -20, 1], [8, -17], [-2, -21.5, 1], [-12, -15.5], [-23, -18, 1]], s, 0.04, by)
	var sole := _shape([[-20, 26.5, 1], [0, 28], [20, 27.5], [41.5, 25.5, 1], [43, 30], [38, 34], [12, 34], [3, 32, 1], [-2, 32.5, 1], [-20, 32.5, 1]], s, 0.05, by)
	var heel := _shape([[-20.5, 31, 1], [-1, 31, 1], [-3, 39.5, 1], [-20, 39.5, 1]], s, 0.1, by)
	_under(k, xf, _union([upper, cuff, sole, heel]))
	var up := _swell(upper, 0.034, 0.03, 0.008, 0.075)
	var brown := Color(0.5, 0.28, 0.15, 1.0)
	_relief(k, "x_boards", xf, upper, func(p: Vector2) -> float: return FACE + float(up.call(p)), 0.03, func(p: Vector2, d: float) -> Color: return brown.darkened(0.3 * (1.0 - minf(d / 0.03, 1.0))).lightened(0.13 * smoothstep(0.08, 0.16, p.x)), 0.022, 0.3, false, 0.019, true)
	var roll := _swell(cuff, 0.05, 0.02)
	_relief(k, "x_boards", xf, cuff, func(p: Vector2) -> float: return FACE + float(roll.call(p)), 0.02, func(_p: Vector2, d: float) -> Color: return Color(0.8, 0.53, 0.3, 1.0).darkened(0.25 * (1.0 - minf(d / 0.015, 1.0))), 0.022, 0.6, true, 0.019, true)
	_cut(k, "x_boards", xf, sole, 0.012, FACE + 0.041, 0.005, Color(0.24, 0.15, 0.09, 0.5), 0.2, true, Color(-1, 0, 0), false)
	_cut(k, "x_boards", xf, heel, 0.012, FACE + 0.044, 0.005, Color(0.18, 0.11, 0.07, 0.5), 0.7, true, Color(-1, 0, 0), false)
	# the tongue in its slit, the laces over it, a seam round the toe
	var on := func(x: float, y: float, more: float) -> Vector3: return at.call(x, y, FACE + float(up.call((Vector2(x, -y) + by) * s)) + more)
	var slit := _shape([[-1, -18, 1], [6, -18, 1], [8, -7], [11.5, 2], [18, 8.5, 1], [9, 5], [2, -5]], s, 0.03, by)
	_relief(k, "x_boards", xf, slit, func(p: Vector2) -> float: return FACE + float(up.call(p)) + 0.0016, 0.004, Color(0.17, 0.09, 0.05, 0.5), 0.03, 0.2, false, -1.0)
	for e: Array in [[-5, -12, 10.5, -13], [-3.5, -5, 11, -7.5], [-1, 2, 13.5, -1.5], [4.5, 8.5, 17, 3.5]]:
		var pts := range(4).map(func(i: int) -> Vector3: return on.call(lerpf(e[0], e[2], i / 3.0), lerpf(e[1], e[3], i / 3.0), 0.0042 if i == 1 or i == 2 else -0.0005))
		_bar(k, "x_boards", pts, [Vector2(0.0062, 0.0042)], xf.basis.y, Color(0.96, 0.87, 0.67, 0.5), 0.3)
	_bar(k, "x_boards", range(7).map(func(i: int) -> Vector3: return on.call(39.0 - cos(lerpf(-1.0, 0.7, i / 6.0)) * 15.0, 20.0 + sin(lerpf(-1.0, 0.7, i / 6.0)) * 12.0, 0.0004)), [Vector2(0.0026, 0.0022)], xf.basis.z, Color(0.2, 0.11, 0.06, 0.5), 0.3)


# A loaf, three times slashed, a lip of crust along each.
static func _loaf(k: Dictionary, xf: Transform3D) -> void:
	var s := U * 1.24
	var by := Vector2(0, -2)
	var q := _shape([[-41, 11], [-40, -6], [-27, -20.5], [0, -26], [27, -20.5], [40, -6], [41, 11], [36, 20.5], [20, 22.5], [-20, 22.5], [-36, 20.5]], s, 0.045, by)
	_under(k, xf, q, 0.0075)
	var up := _swell(q, 0.036, 0.05, 0.014, 0.14)
	_relief(k, "x_boards", xf, q, func(p: Vector2) -> float: return FACE + float(up.call(p)), 0.05, func(p: Vector2, d: float) -> Color:
		return Color(0.62, 0.35, 0.14, 1.0).lerp(Color(0.93, 0.68, 0.33, 1.0), smoothstep(0.0, 0.055, d) * (0.8 + 0.2 * smoothstep(-0.08, 0.08, p.y))), 0.024, 0.3, true, 0.019, true)
	for e: Array in [[-26, -13, -14, 0, -19, 16], [-5, -19, 8, -2, 2, 18], [17, -15, 28, 0, 23, 15]]:
		var a := Vector2(e[0], e[1])
		var b := Vector2(e[2], e[3])
		var c := Vector2(e[4], e[5])
		var way := func(t: float) -> Vector2: return a.lerp(b, t).lerp(b.lerp(c, t), t)
		var left := []
		var right := []
		var lip := []
		for i in 7:
			var t := i / 6.0
			var p: Vector2 = way.call(t)
			var d: Vector2 = (way.call(minf(t + 0.05, 1.0)) - way.call(maxf(t - 0.05, 0.0)) as Vector2).normalized()
			var w := 3.7 * sqrt(sin(PI * clampf(t, 0.02, 0.98)))
			left.append([p.x - d.y * w, p.y + d.x * w, 1])
			right.append([p.x + d.y * w, p.y - d.x * w, 1])
			var u: Vector2 = (Vector2(right[-1][0], -right[-1][1]) + by) * s
			lip.append(xf * Vector3(u.x, u.y, FACE + float(up.call(u)) + 0.003))
		right.reverse()
		var cut := _shape(left.slice(1, 6) + [[c.x, c.y, 1]] + right.slice(1, 6) + [[a.x, a.y, 1]], s, 0.1, by)
		_relief(k, "x_boards", xf, cut, func(p: Vector2) -> float: return FACE + float(up.call(p)) + 0.0025, 0.006, Color(0.98, 0.89, 0.69, 1.0), 0.022, 0.6, false, -1.0, true)
		_bar(k, "x_boards", lip, [Vector2(0.001, 0.001), Vector2(0.006, 0.0045), Vector2(0.007, 0.0055), Vector2(0.007, 0.0055), Vector2(0.007, 0.0055), Vector2(0.006, 0.0045), Vector2(0.001, 0.001)], xf.basis.z, Color(0.62, 0.36, 0.14, 0.5), 0.4)


# An anvil, its face worn bright, the smith's hammer left lying on it.
static func _anvil(k: Dictionary, xf: Transform3D) -> void:
	var s := U * 1.08
	var by := Vector2(2, -1)
	var at := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3((x + by.x) * s, (-y + by.y) * s, z)
	var q := _shape([[-46, -14.5, 1], [-34, -16.5], [-22, -17, 1], [38, -17, 1], [38, -8, 1], [21, -4.5], [13, 4], [14.5, 13.5], [27, 20.5, 1], [27, 31, 1], [9, 31, 1], [1, 27.5], [-7, 31, 1], [-25, 31, 1], [-25, 20.5, 1], [-12.5, 13.5], [-11, 4], [-17, -2.5], [-32, -7]], s, 0.03, by)
	var top := _shape([[-22.5, -21, 1], [38.5, -21, 1], [38.5, -14.5, 1], [-22.5, -14.5, 1]], s, 0.2, by)
	var head := _shape([[-13, -41, 1], [-8, -41, 1], [-4, -34, 1], [-4, -20.5, 1], [-17, -20.5, 1], [-17, -34, 1]], s, 0.2, by)
	var haft := _shape([[-6, -31.5, 1], [35, -26, 1], [35, -20.5, 1], [-6, -26.5, 1]], s, 0.2, by)
	_under(k, xf, _union([q, top, head, haft]))
	var up := _swell(q, 0.036, 0.022, 0.006, 0.06)
	var gray := Color(0.36, 0.39, 0.43, 0.86)
	_relief(k, "x_boards", xf, q, func(p: Vector2) -> float: return FACE + float(up.call(p)), 0.022, func(_p: Vector2, d: float) -> Color: return gray.darkened(0.22 * (1.0 - minf(d / 0.02, 1.0))), 0.021, 0.3)
	_cut(k, "x_boards", xf, top, 0.012, FACE + 0.047, 0.005, Color(0.5, 0.54, 0.58, 0.86), 0.5, true, Color(0.67, 0.71, 0.75, 0.5), false)
	_cut(k, "x_boards", xf, head, 0.012, FACE + 0.037, 0.0065, Color(0.27, 0.29, 0.32, 0.86), 0.8, false, Color(0.4, 0.43, 0.47, 0.5), false)
	_bar(k, "x_boards", [at.call(-19, -30.9, FACE + 0.019), at.call(-2, -28.6, FACE + 0.019), at.call(12, -26.6, FACE + 0.018), at.call(35, -23.3, FACE + 0.017)], [Vector2(0.0085, 0.0095), Vector2(0.0085, 0.0095), Vector2(0.0105, 0.0125), Vector2(0.0125, 0.0155)], xf.basis.z, Color(0.62, 0.4, 0.2, 0.5), 0.6)


# A gilded key.
static func _key(k: Dictionary, xf: Transform3D) -> void:
	var s := U * 1.2
	var c := Vector2(-23, 3.5) * s
	var gold := Color(0.93, 0.72, 0.26, 0.15)
	var R := 15.5 * s
	var t := 0.026
	var bit := _shape([[18, 0, 1], [37, 0, 1], [37, 20, 1], [31, 20, 1], [31, 13.5, 1], [27, 13.5, 1], [27, 20, 1], [18, 20, 1], [18, 13, 1], [22, 13, 1], [22, 8.5, 1], [18, 8.5, 1]], s, 0.2, Vector2(0, 3.5))
	var stem := _shape([[-7, -4, 1], [44, -4, 1], [44, 4, 1], [-7, 4, 1]], s, 0.2, Vector2(0, 3.5))
	_under(k, xf, _union([bit, stem]))
	_band(k, "x_boards", xf, c, [[R - t - 0.0065, 0.012], [R - t - 0.0065, 0.0212], [R + t + 0.0065, 0.0212], [R + t + 0.0065, 0.012]], INK, 24, true)
	_band(k, "x_gilt", xf, c, range(7).map(func(i: int) -> Array: return [R - t * cos(PI * i / 6.0), 0.0165 + t * 0.95 * sin(PI * i / 6.0)]), gold, 28)
	for a: float in [PI, PI * 0.5, -PI * 0.5]:
		var p := c + Vector2.from_angle(a) * (R + t + 0.004)
		FK.into(FK.s(k, "x_gilt"), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(p.x, p.y, 0.02)), func(st: SurfaceTool) -> void: FK.egg(st, Vector3(0.016, 0.02, 0.016), gold, 5, 10))
	_lying(k, "x_gilt", xf, c.y, [[-9.5, 3.6], [-8.6, 6.4], [-6, 6.8], [-5, 4.8], [-3.8, 4.4], [-3, 5.8], [-0.6, 5.8], [0.2, 3.7], [38, 3.5], [39, 5.2], [41.5, 5.2], [42.5, 3.4], [43.6, 0.0]].map(func(e: Array) -> Array: return [float(e[0]) * s, float(e[1]) * s]), gold, 7)
	_cut(k, "x_gilt", xf, bit, 0.012, FACE + 0.021, 0.0035, gold, 0.4, true, gold, false)


# A fish, on its way out of the shield.
static func _fish(k: Dictionary, xf: Transform3D) -> void:
	var s := U * 1.02
	var by := Vector2(-2.5, 2.5)
	var at := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3((x + by.x) * s, (-y + by.y) * s, z)
	var body := _shape([[-39, 1, 1], [-30, -9.5], [-14, -16], [3, -13], [19, -5, 1], [19, 5.5, 1], [3, 13.5], [-14, 15.5], [-30, 9.5]], s, 0.035, by)
	var tail := _shape([[15, -4.5, 1], [28, -11], [43, -21, 1], [38.5, -9], [37, 0.5, 1], [38.5, 10], [43, 21.5, 1], [28, 11.5], [15, 5, 1]], s, 0.04, by)
	var back := _shape([[-20, -12, 1], [-13, -22], [-3, -24.5, 1], [2, -18], [9, -8, 1]], s, 0.04, by)
	var belly := _shape([[-9, 13, 1], [-3, 21.5, 1], [2, 18], [6, 10, 1]], s, 0.04, by)
	_under(k, xf, _union([body, tail, back, belly]))
	var teal := Color(0.4, 0.66, 0.68, 0.86)
	var deep := Color(0.2, 0.42, 0.46, 0.86)
	var pale := Color(0.84, 0.89, 0.8, 0.86)
	var up := _swell(body, 0.034, 0.05, 0.01, 0.08)
	# the fins: folded like a fan, each ray a ridge
	var fan := func(root: Vector2, from: Vector2, to: Vector2, rim: Array, n: int) -> void:
		var st := FK.s(k, "x_boards")
		var line := func(u: float) -> Vector2:
			var f := u * (rim.size() - 1)
			var i := mini(int(f), rim.size() - 2)
			return (rim[i] as Vector2).lerp(rim[i + 1], f - i)
		MS._sheet(st, 2, n * 2, func(r: int, j: int) -> Array:
			var a := from.lerp(to, j / (n * 2.0))
			var b: Vector2 = line.call(j / (n * 2.0))
			var p := a.lerp(b, r / 2.0)
			var h: float = [0.028, 0.02, 0.011][r] + (0.0045 if j % 2 else 0.0)
			return [at.call(p.x, p.y, FACE + h), deep.lerp(teal, 0.75 if j % 2 else 0.15), Vector2(p.y * s + 11.0, p.x * s + 7.0)], xf.basis.z, 0.4)
		FK.grp(st, 0.4)
		for j in n * 2:   # (its edge goes down to the wood)
			var a: Vector2 = line.call(j / (n * 2.0))
			var b: Vector2 = line.call((j + 1) / (n * 2.0))
			var o := (a + b) * 0.5 - root
			FK.quad(st, [at.call(a.x, a.y, FACE + 0.011 + (0.0045 if j % 2 else 0.0)), deep, Vector2(11, 7)], [at.call(b.x, b.y, FACE + 0.011 + (0.0 if j % 2 else 0.0045)), deep, Vector2(11, 7)], [at.call(b.x, b.y, 0.014), deep, Vector2(11, 7)], [at.call(a.x, a.y, 0.014), deep, Vector2(11, 7)], xf.basis * Vector3(o.x, -o.y, 0))
		for u: float in [0.0, 1.0]:
			var a: Vector2 = from if u == 0.0 else to
			var b: Vector2 = line.call(u)
			var o := (a + b) * 0.5 - (from + to) * 0.5 + (from - to) * (0.5 - u) * 4.0
			FK.quad(st, [at.call(a.x, a.y, FACE + 0.028), deep, Vector2(11, 7)], [at.call(b.x, b.y, FACE + 0.011), deep, Vector2(11, 7)], [at.call(b.x, b.y, 0.014), deep, Vector2(11, 7)], [at.call(a.x, a.y, 0.014), deep, Vector2(11, 7)], xf.basis * Vector3(o.x, -o.y, 0))
	fan.call(Vector2(14, 0), Vector2(15, -4), Vector2(15, 4.5), [Vector2(43, -21), Vector2(38.5, -9), Vector2(37, 0.5), Vector2(38.5, 10), Vector2(43, 21.5)], 7)
	fan.call(Vector2(-5, -8), Vector2(-19, -11), Vector2(8, -8), [Vector2(-14, -21), Vector2(-3, -24.5), Vector2(2.5, -17.5), Vector2(9, -9)], 5)
	fan.call(Vector2(-2, 9), Vector2(-8, 12), Vector2(5, 10), [Vector2(-7, 17), Vector2(-2.5, 21.5), Vector2(2.5, 17.5), Vector2(6, 11)], 3)
	_relief(k, "x_boards", xf, body, func(p: Vector2) -> float: return FACE + float(up.call(p)), 0.05, func(p: Vector2, _d: float) -> Color:
		var y := p.y / s - by.y
		return pale.lerp(teal, smoothstep(-9.0, -2.0, y)).lerp(deep, smoothstep(5.0, 14.0, y)), 0.024, 0.3)
	# scales, each lapped over the next toward the tail
	var st := FK.s(k, "x_boards")
	for c in 4:
		var x := 11.5 - c * 6.6
		var m := [2, 3, 4, 3][c] as int
		for i in m:
			var y := (i - (m - 1) * 0.5) * 6.2 + 0.2
			var col := teal.lightened(0.16 * MS._h(c * 5 + i, 0.2)) if y < 4.0 else pale.lerp(teal, 0.5)
			FK.grp(st, 0.5)
			var hinge := (Vector2(x - 4.5, -y) + by) * s
			var tip := [xf * Vector3(hinge.x, hinge.y, FACE + float(up.call(hinge)) - 0.001), col.darkened(0.25), Vector2(11, 7)]
			for j in 4:
				var e := []
				for a: float in [PI * 0.5 - PI * j / 4.0, PI * 0.5 - PI * (j + 1) / 4.0]:
					var p := hinge + Vector2(cos(a) * 6.6, sin(a) * 3.5) * s
					var z := FACE + float(up.call(p))
					e.append([[xf * Vector3(p.x, p.y, z + 0.0042), col, Vector2(11.02, 7)], [xf * Vector3(p.x, p.y, z - 0.003), deep, Vector2(11.02, 7)], Vector2(cos(a), sin(a))])
				FK.tri(st, tip, e[0][0], e[1][0], xf.basis.z)
				FK.quad(st, e[0][0], e[1][0], e[1][1], e[0][1], xf.basis * Vector3(e[0][2].x + e[1][2].x, e[0][2].y + e[1][2].y, 0.0))
	# gill, mouth, eye
	var line := func(pts: Array, w: float, h: float) -> void:
		_bar(k, "x_boards", pts.map(func(p: Vector2) -> Vector3: return at.call(p.x, p.y, FACE + float(up.call((Vector2(p.x, -p.y) + by) * s)) + 0.0006)), [Vector2(h, w)], xf.basis.z, Color(0.1, 0.2, 0.22, 0.5), 0.2)
	line.call([Vector2(-19.5, -10), Vector2(-16.2, -5), Vector2(-15.4, 0.5), Vector2(-16.4, 6), Vector2(-19.5, 10.5)], 0.0036, 0.003)
	line.call([Vector2(-37.5, 2.2), Vector2(-33, 3.6), Vector2(-28.5, 3.4)], 0.0028, 0.003)
	var eye := (Vector2(-26.5, 4.2) + by) * s
	var z := FACE + float(up.call(eye))
	_band(k, "x_boards", xf, eye, [[0.0, z + 0.009], [0.012, z + 0.007], [0.0165, z + 0.002], [0.018, z - 0.008]], Color(0.95, 0.93, 0.82, 0.5), 12)
	_band(k, "x_boards", xf, eye, [[0.0, z + 0.0125], [0.0075, z + 0.0105], [0.0095, z + 0.004]], Color(0.07, 0.09, 0.1, 0.5), 10)


# ---------------------------------------------------------------- wood, stone, grass and words for the three that stand

# A trunk standing up xf's y, h tall: rad(v, a) its radius, bend(v) where its middle is, cracks [[angle, from v, to v, depth], ...].
static func _log(k: Dictionary, xf: Transform3D, h: float, rad: Callable, n: int, rows: int, col: Color, seed: float, cracks := [], bend := Callable(), crown := true) -> void:
	var round := []   # [angle, how deep into a crack: 0 or 1, which]
	for i in n:
		var a := TAU * i / n
		if cracks.all(func(c: Array) -> bool: return absf(angle_difference(a, c[0])) > TAU / n * 0.62):
			round.append([a, 0.0, -1])
	for c in cracks.size():
		for e: Array in [[-0.17, 0.0], [0.0, 1.0], [0.15, 0.0]]:
			round.append([fposmod(cracks[c][0] + e[0], TAU), e[1], c])
	round.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var m := round.size()
	var at := func(i: int, j: int) -> Array:
		var v := float(i) / rows
		var e: Array = round[j % m]
		var r: float = rad.call(v, e[0])
		var c := col.lightened(0.1 * MS._h(j % m, seed)).darkened(0.1 * MS._h(j % m, seed + 0.4))
		if e[1] > 0.0:
			var k2: Array = cracks[e[2]]
			var open := smoothstep(k2[1], lerpf(k2[1], k2[2], 0.3), v) * smoothstep(k2[2], lerpf(k2[2], k2[1], 0.25), v)
			r -= float(k2[3]) * open
			c = c.lerp(Color(0.12, 0.08, 0.05, 0.5), open)
		var mid: Vector2 = bend.call(v) if bend.is_valid() else Vector2.ZERO
		return [xf * Vector3(mid.x + cos(e[0]) * r, h * v, mid.y + sin(e[0]) * r), c, Vector2((float(e[0]) + (TAU if j == m else 0.0)) * 0.08 + 11.0 + seed, h * v + 7.0)]
	var axis := func(p: Vector3) -> Vector3:
		var l := xf.affine_inverse() * p
		return xf.basis * Vector3(l.x, 0, l.z)
	MS._sheet(FK.s(k, "x_boards"), rows, m, at, axis, seed)
	if crown:
		var st := FK.s(k, "x_rings")
		for i: int in [0, rows]:
			FK.grp(st, seed)
			var o: Vector2 = bend.call(float(i) / rows) if bend.is_valid() else Vector2.ZERO
			var c := [xf * Vector3(o.x, h * i / rows, o.y), col.lightened(0.12), Vector2.ZERO]
			for j in m:
				var a: Array = at.call(i, j)
				var b: Array = at.call(i, j + 1)
				FK.tri(st, c, [a[0], col.lightened(0.12), Vector2.from_angle(round[j][0])], [b[0], col.lightened(0.12), Vector2.from_angle(round[(j + 1) % m][0])], xf.basis.y * (1.0 if i > 0 else -1.0))


# A hewn timber from a to b, w wide along `side` and d the other way: no two of its cuts quite alike.
static func _timber(k: Dictionary, a: Vector3, b: Vector3, w: float, d: float, side: Vector3, col: Color, seed: float, wild := 0.05, steps := 0) -> void:
	var n := steps if steps > 0 else maxi(int(a.distance_to(b) / 0.28), 1)
	var x := (side - (b - a).normalized() * side.dot((b - a).normalized())).normalized()
	var z := (b - a).normalized().cross(x)
	var pts := []
	var half := []
	for i in n + 1:
		var in_mid := 0.0 if i == 0 or i == n else 1.0
		pts.append(a.lerp(b, float(i) / n) + (x * w * (MS._h(i, seed) - 0.5) + z * d * (MS._h(i, seed + 0.3) - 0.5)) * wild * in_mid)
		half.append(Vector2(w * (1.0 + wild * (MS._h(i, seed + 0.6) - 0.5)), d * (1.0 + wild * (MS._h(i, seed + 0.8) - 0.5))) * 0.5)
	_bar(k, "x_boards", pts, half, side, Color(col.r, col.g, col.b, 0.5).lightened(0.1 * (MS._h(seed * 9.0) - 0.4)), seed, [], 0.14, true)


# A field stone: a lump cut by a dozen planes, its edges long worn. s half its size; its foot flat on y = c.y.
static func _stone(k: Dictionary, c: Vector3, s: Vector3, seed: float, col: Color, lat := 14, lon := 24, sink := 0.35) -> void:
	var cut := []
	for i in 13:
		var y := 1.0 - 2.0 * (i + 0.5) / 13.0
		var a := i * 2.4 + seed * 9.0
		cut.append([Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)), 0.74 + 0.26 * MS._h(i, seed)])
	var at := func(i: int, j: int) -> Array:
		var th := PI * i / lat
		var a := TAU * (j % lon) / lon
		var d := Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th))
		var sum := 0.0
		for e: Array in cut:   # (the nearest plane, blended with the next)
			sum += pow(maxf(d.dot(e[0]), 0.0) / float(e[1]), 22.0)
		var p := d * pow(sum, -1.0 / 22.0) * s
		p.y = maxf(p.y + s.y * (1.0 - sink), 0.0)
		return [c + p, col, Vector2(float(j) / lon, clampf(p.y / (s.y * 1.6), 0.0, 1.0))]
	MS._sheet(FK.s(k, "x_stone"), lat, lon, at, func(p: Vector3) -> Vector3: return p - c - Vector3(0, s.y * 0.6, 0), seed)


# Blades of grass standing in a ring round c, r0 to r1 out.
static func _grass(k: Dictionary, c: Vector3, r0: float, r1: float, n: int, h: float, seed: float, arc := Vector2(0.0, TAU)) -> void:
	var st := FK.s(k, "x_straw")
	for i in n:
		var a := lerpf(arc.x, arc.y, (i + MS._h(i, seed)) / n)
		var o := Vector3(cos(a), 0, sin(a))
		var p := c + o * lerpf(r0, r1, MS._h(i, seed + 0.2))
		var turn := a + 2.4 * (MS._h(i, seed + 0.5) - 0.5)
		var lean := Vector3(cos(turn), 0, sin(turn))
		var w := lean.cross(Vector3.UP).rotated(Vector3.UP, MS._h(i, seed + 0.9) - 0.5) * lerpf(0.0055, 0.0095, MS._h(i, seed + 0.7))
		var tall := h * lerpf(0.5, 1.0, MS._h(i, seed + 0.4))
		var bow := lerpf(0.15, 0.7, MS._h(i, seed + 0.6))
		var col := Color(0.4, 0.55, 0.2).lerp(Color(0.6, 0.66, 0.3), MS._h(i, seed + 0.8))
		MS._sheet(st, 3, 1, func(r: int, j: int) -> Array:
			var v := r / 3.0
			return [p + lean * tall * bow * v * v + Vector3.UP * tall * (v - 0.22 * bow * v * v) + w * (j * 2.0 - 1.0) * [0.4, 1.0, 0.75, 0.05][r], col.darkened(0.6 * (1.0 - v) * (1.0 - v)), Vector2(tall * v, 0.01 * j)], lean + Vector3(0, 0.3, 0), MS._h(i, seed))


static var _lines := {}
# A line in one of the game's fonts as flat triangles, its capitals 1 high, their feet on y 0, its middle at x 0: [corners, width].
static func _letters(txt: String, font: String) -> Array:
	var key := font + txt
	if not _lines.has(key):
		var tm := TextMesh.new()
		tm.depth = 0.0
		tm.font_size = 64
		tm.curve_step = 7.0
		tm.font = load("res://assets/fonts/" + font)
		var got := []
		for t: String in ["H", txt]:
			tm.text = t
			var arr := tm.get_mesh_arrays()
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var out := PackedVector2Array()
			var box := Rect2(v[0].x, v[0].y, 0.0, 0.0)
			for i: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
				out.append(Vector2(v[i].x, v[i].y))
				box = box.expand(out[-1])
			got.append([out, box])
		var cap: Rect2 = got[0][1]
		var all: Rect2 = got[1][1]
		var pts: PackedVector2Array = got[1][0]
		for i in pts.size():
			pts[i] = (pts[i] - Vector2(all.get_center().x, cap.position.y)) / cap.size.y
		_lines[key] = [pts, all.size.x / cap.size.y]
	return _lines[key]


# Words painted on a face: xf's x along them, z out of it; the middle of their capitals at `at`, h high, no wider than fit. bold: the brush
# gone over them twice, that much of h apart.
static func _words(k: Dictionary, bucket: String, xf: Transform3D, at: Vector2, txt: String, h: float, fit: float, col: Color, font: String, lift := 0.002, bold := 0.0) -> void:
	var line := _letters(txt, font)
	var pts: PackedVector2Array = line[0]
	var sx := h * minf(1.0, fit / (float(line[1]) * h))
	var st := FK.s(k, bucket)
	for way: float in ([0.0] if bold <= 0.0 else [-0.5, 0.5]):
		FK.grp(st, 0.3)
		for i in range(0, pts.size(), 3):
			var c := []
			for j in 3:
				var p := at + Vector2(pts[i + j].x * sx + way * bold * h, (pts[i + j].y - 0.5 + way * bold * 0.35) * h)
				c.append([xf * Vector3(p.x, p.y, lift + 0.0002 * way), col, _grain(p, true)])
			FK.tri(st, c[0], c[1], c[2], xf.basis.z)


# Something drawn flat on a face.
static func _flat(k: Dictionary, bucket: String, xf: Transform3D, q: PackedVector2Array, col: Color, lift := 0.002) -> void:
	var tris := Geometry2D.triangulate_polygon(q)
	if tris.is_empty():
		push_error("village_signs: a drawing that crosses itself")
	var st := FK.s(k, bucket)
	FK.grp(st, 0.3)
	for t in range(0, tris.size(), 3):
		var c := []
		for j in 3:
			var p := q[tris[t + j]]
			c.append([xf * Vector3(p.x, p.y, lift), col, _grain(p, true)])
		FK.tri(st, c[0], c[1], c[2], xf.basis.z)


# ---------------------------------------------------------------- the crossroads

const POST := Color(0.41, 0.31, 0.23, 0.5)
const PAINT := Color(0.96, 0.9, 0.74, 0.5)


static func _crossroads(k: Dictionary) -> void:
	var rad := func(v: float, a: float) -> float:
		return lerpf(0.082, 0.07, v) * (1.0 + 0.03 * sin(a * 3.0 + v * 4.0) + 0.02 * sin(a * 5.0 + 1.0 - v * 7.0)) + 0.012 * pow(1.0 - v, 6.0)
	_log(k, Transform3D(Basis(), Vector3(0, 0.22, 0)), 2.3, rad, 16, 9, POST, 0.37, [[1.1, 0.12, 0.6, 0.016], [2.5, 0.4, 0.72, 0.013], [4.3, 0.1, 0.5, 0.016], [5.6, 0.2, 0.93, 0.014], [0.3, 0.55, 0.98, 0.011]], Callable(), false)
	# its cap: an iron ring that keeps it from splitting, a turned top against the rain
	var up := Transform3D(Basis(), Vector3.ZERO)
	MS._turn(FK.s(k, "x_iron"), up, [[0.06, 2.444, IRON_W], [0.0785, 2.445], [0.0835, 2.451], [0.082, 2.462], [0.082, 2.504], [0.0835, 2.515], [0.0785, 2.521], [0.06, 2.522]], 20, 0.3)
	MS._turn(FK.s(k, "x_wood"), up, [[0.05, 2.505, Color(0.42, 0.32, 0.24)], [0.072, 2.51], [0.079, 2.523], [0.08, 2.535], [0.074, 2.553], [0.056, 2.577], [0.03, 2.594], [0.0, 2.6]], 20, 0.6)
	for i in 3:
		var a := 0.6 + TAU * i / 3.0
		_head(k, Vector3(cos(a) * 0.082, 2.483, sin(a) * 0.082), Vector3(cos(a), 0, sin(a)), 0.008)
	_finger(k, Transform3D(Basis(Vector3.UP, deg_to_rad(194.0)), Vector3(0, 2.31, 0)), "Market", 0.98, 0.21)
	_finger(k, Transform3D(Basis(Vector3.UP, deg_to_rad(-20.0)), Vector3(0, 2.0, 0)), "Gallows", 1.02, 0.58)
	# the third has lost a nail: it hangs from the other, its lower edge come to rest on the peg under it
	var third := Transform3D(Basis(Vector3.UP, deg_to_rad(150.0)), Vector3(0, 1.772, 0))
	_finger(k, third * Transform3D(Basis(Vector3.BACK, deg_to_rad(-7.0)), Vector3(0, 0.062, -0.0835)) * Transform3D(Basis(), Vector3(0, -0.062, 0)), "Elsewhere", 1.0, 0.83, true)
	# the stone it stands in, wedged tight
	_stone(k, Vector3.ZERO, Vector3(0.28, 0.31, 0.26), 0.31, Color(0.62, 0.61, 0.59), 24, 38, 0.5)
	for e: Array in [[0.7, 0.05], [2.9, -0.04], [4.9, 0.02]]:
		var o := Vector3(cos(e[0]), 0, sin(e[0]))
		_block(k, o * 0.097 + Vector3(0, 0.46, 0), Vector3(0.05, 0.1, 0.022), Basis(Vector3.UP, PI * 0.5 - float(e[0])) * Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.BACK, e[1]), Color(0.53, 0.42, 0.31, 0.5), 0.004, "x_boards", e[0])
	_stone(k, Vector3(0.25, 0, 0.17), Vector3(0.075, 0.06, 0.06), 0.62, Color(0.6, 0.58, 0.55), 7, 12, 0.4)
	_stone(k, Vector3(-0.27, 0, 0.1), Vector3(0.05, 0.045, 0.06), 0.17, Color(0.65, 0.63, 0.6), 7, 12, 0.4)
	_grass(k, Vector3.ZERO, 0.22, 0.31, 130, 0.21, 0.4)
	_grass(k, Vector3.ZERO, 0.25, 0.3, 34, 0.3, 0.7, Vector2(1.7, 3.6))
	_grass(k, Vector3.ZERO, 0.25, 0.32, 22, 0.27, 0.2, Vector2(-0.9, 0.2))
	var S := _street()
	S.prism(k, Vector3(0, 0.3, 0), Vector3(0, 2.6, 0), 0.078, 8)
	S.prism(k, Vector3.ZERO, Vector3(0, 0.44, 0), 0.23, 8)


# One finger along +x from the post's middle, L long: a plank with a nailed-on arrow's head. Two of them are tenoned into the post and held by
# iron straps; the `loose` one was only ever nailed to its side.
static func _finger(k: Dictionary, xf: Transform3D, word: String, L: float, seed: float, loose := false) -> void:
	var x0 := -0.105 if loose else 0.02
	var tone := Color(0.55, 0.4, 0.27, TAKES).lerp(Color(0.5, 0.42, 0.34, TAKES), MS._h(4, seed))   # (some have stood longer in the rain)
	var h := func(i: int) -> float: return 0.1 + 0.006 * (MS._h(i, seed) - 0.5)
	var c := lerpf(0.32, 0.5, MS._h(1, seed))
	var d := lerpf(0.4, 0.6, MS._h(2, seed))
	var q := _shape([[x0 + 0.012, -h.call(0), 1], [c, -h.call(1), 1], [c + 0.012, -0.088, 1], [c + 0.034, -0.094, 1], [c + 0.045, -h.call(2), 1], [L - 0.2, -h.call(3), 1], [L - 0.03, -0.004, 1],
			[L - 0.2, h.call(4), 1], [d + 0.06, h.call(5), 1], [d + 0.042, 0.09, 1], [d, h.call(6), 1], [x0, h.call(7), 1], [x0 - 0.004, 0.02, 1], [x0 + 0.018, -0.03, 1]], 1.0)
	_cut(k, "x_boards", xf, q, -0.0175, 0.0175, 0.006, tone, seed, true, tone.darkened(0.12))
	# the head: two cheeks nailed on, each with a barb
	for s: float in [1.0, -1.0]:
		var j := MS._h(3.0 + s, seed) * 0.02
		var cheek := _shape([[L + 0.002, -0.003 * s, 1], [L - 0.12, 0.078 * s], [L - 0.225, (0.142 + j) * s, 1], [L - 0.262, (0.158 + j) * s], [L - 0.285, (0.139 + j) * s], [L - 0.272, 0.118 * s, 1], [L - 0.252, 0.128 * s], [L - 0.238, 0.108 * s], [L - 0.245, 0.088 * s, 1], [L - 0.205, 0.066 * s], [L - 0.085, -0.004 * s, 1]], 1.0, 0.05)
		_cut(k, "x_boards", xf, cheek, -0.0262 + 0.001 * s, 0.0262 - 0.001 * s, 0.006, tone.lightened(0.12 + 0.04 * s), seed + 0.1 * s, true, tone.lightened(0.2))
		for f: float in [1.0, -1.0]:
			for e: Array in [[L - 0.075, 0.034], [L - 0.222, 0.112]]:
				_head(k, xf * Vector3(e[0], -float(e[1]) * s, 0.0255 * f), xf.basis.z * f, 0.0075, IRON, 6)
	for i in 5:   # what the weather has split
		for f: float in [1.0, -1.0]:
			var a := Vector2(lerpf(0.16, L - 0.3, MS._h(i, seed + 0.2 * f)), lerpf(-0.085, 0.085, MS._h(i, seed + 0.31 * f)))
			var long := lerpf(0.05, 0.13, MS._h(i, seed + 0.47 * f))
			_flat(k, "x_boards", xf * Transform3D(Basis(Vector3.UP, 0.0 if f > 0.0 else PI), Vector3(0, 0, 0.0175 * f)), PackedVector2Array([Vector2(a.x * f, a.y), Vector2(a.x * f + long * 0.4, a.y - 0.0022), Vector2(a.x * f + long, a.y + 0.002), Vector2(a.x * f + long * 0.5, a.y + 0.0019)]), Color(0.2, 0.13, 0.08, 0.5), 0.0009)
	# painted on both faces
	var mid := (0.22 if not loose else 0.2) * 0.5 + (L - 0.25) * 0.5
	for f: float in [1.0, -1.0]:
		var face := xf * Transform3D(Basis(Vector3.UP, 0.0 if f > 0.0 else PI), Vector3(mid, 0, 0.0175 * f))
		_words(k, "x_boards", face, Vector2(0, 0.0), word, 0.12, L - 0.49, PAINT, "Macondo-Regular.ttf", 0.002, 0.075)
	var S := _street()
	S.box(k, xf * Vector3((L - 0.06) * 0.5, 0, 0), Vector3(L - 0.06, 0.2, 0.04), xf.basis)
	if loose:
		_head(k, xf * Vector3(0, 0.062, -0.0175), -xf.basis.z, 0.014, IRON_W, 5, 0.8)
		_flat(k, "x_boards", xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0.004, -0.058, -0.0175)), _circle(Vector2.ZERO, 0.0065, 7), Color(0.07, 0.05, 0.04, 0.5), 0.0012)   # (where the other one was)
		var peg := xf * Vector3(0.056, -0.118, 0.0)
		FK.sweep(FK.s(k, "x_boards"), [peg + xf.basis.z * 0.045, peg - xf.basis.z * 0.034], [0.016, 0.0145], Color(0.55, 0.43, 0.31, 0.5), 9, 0.3)
		return
	for y: float in [-0.062, 0.062]:
		var way := [Vector3(0.205, y, 0.0192), Vector3(0.12, y, 0.0192), Vector3(0.088, y, 0.026)]
		for i in 11:
			var a := lerpf(0.62, TAU - 0.62, i / 10.0)
			way.append(Vector3(cos(a) * 0.0795, y, sin(a) * 0.0795))
		way.append_array([Vector3(0.088, y, -0.026), Vector3(0.12, y, -0.0192), Vector3(0.205, y, -0.0192)])
		_bar(k, "x_iron", way.map(func(p: Vector3) -> Vector3: return xf * p), [Vector2(0.0145, 0.0024)], xf.basis.y, IRON, 0.3)
		for f: float in [1.0, -1.0]:
			_head(k, xf * Vector3(0.186, y, 0.021 * f), xf.basis.z * f, 0.0085)


# ---------------------------------------------------------------- the notice board

const HEWN := Color(0.42, 0.34, 0.27, 0.5)
const PARCH := Color(0.9, 0.81, 0.61, 0.0)
const PEN := Color(0.17, 0.11, 0.08, 0.0)


static func _notice(k: Dictionary) -> void:
	var X := 0.64
	var S := _street()
	for sx: float in [-1.0, 1.0]:
		var sd := 0.3 + 0.2 * sx
		_timber(k, Vector3(sx * (X + 0.006), 0, 0), Vector3(sx * X, 2.253, 0), 0.118, 0.115, Vector3.RIGHT, HEWN, sd, 0.09, 8)
		# what carries the roof: a tie across the post's head, a strut under each end of it, a pair of rafters
		_timber(k, Vector3(sx * X, 1.781, -0.385), Vector3(sx * X, 1.781, 0.385), 0.078, 0.078, Vector3.RIGHT, HEWN.lightened(0.05), sd + 0.1)
		for sz: float in [-1.0, 1.0]:
			_timber(k, Vector3(sx * X, 1.47, sz * 0.04), Vector3(sx * X, 1.768, sz * 0.27), 0.058, 0.055, Vector3.RIGHT, HEWN.lightened(0.09), sd + 0.2 * sz, 0.06, 2)
			_timber(k, Vector3(sx * X, 1.808, sz * 0.365), Vector3(sx * X, 2.248, sz * 0.03), 0.062, 0.05, Vector3.RIGHT, HEWN, sd + 0.25 * sz, 0.05, 2)
			_peg(k, Vector3(sx * (X + 0.041), 1.781, sz * 0.03), Vector3(sx, 0, 0), 0.0085)
		for y: float in [0.77, 1.625]:   # the rails' tenons come out through the posts, a wedge through each
			_block(k, Vector3(sx * (X + 0.083), y, 0), Vector3(0.024, 0.135, 0.02), Basis(Vector3.BACK, sx * 0.05), Color(0.58, 0.46, 0.33, 0.5), 0.004, "x_boards", y)
			_peg(k, Vector3(sx * X, y, 0.059), Vector3.BACK, 0.0095)
		S.box(k, Vector3(sx * X, 1.12, 0), Vector3(0.115, 2.24, 0.115))
		_grass(k, Vector3(sx * X, 0, 0), 0.06, 0.13, 58, 0.17, sd)
		_grass(k, Vector3(sx * X, 0, 0), 0.07, 0.11, 14, 0.25, sd + 0.3, Vector2(0.3, 2.2) if sx > 0.0 else Vector2(1.5, 3.9))
	for y: float in [0.77, 1.625]:
		_timber(k, Vector3(-X - 0.125, y, 0), Vector3(X + 0.125, y, 0), 0.1, 0.075, Vector3.UP, HEWN.lightened(0.03), y, 0.07)
	# the board: eight planks nailed to the rails, two battens behind
	var n := 8
	for i in n:
		var w := 1.17 / n
		var x := -0.585 + w * (i + 0.5)
		var r := func(j: int) -> float: return 0.012 * (MS._h(i * 5 + j, 0.3) - 0.5)
		var half := w * 0.5 - 0.0014
		var q := _tidy(PackedVector2Array([Vector2(x - half, 0.742 + r.call(0)), Vector2(x + half, 0.742 + r.call(1)), Vector2(x + half, 1.652 + r.call(2)), Vector2(x - half, 1.652 + r.call(3))]))
		var col := HEWN.lightened(0.05 + 0.13 * MS._h(i, 0.71)) if i % 2 else HEWN.darkened(0.12 * MS._h(i, 0.37))
		_cut(k, "x_boards", Transform3D(), q, 0.0285, 0.0515 + 0.0012 * MS._h(i, 0.9), 0.003, col, MS._h(i, 0.13), false)
		for y: float in [0.775, 1.62]:
			_head(k, Vector3(x + 0.02 * (MS._h(i, y) - 0.5), y, 0.0525), Vector3.BACK, 0.0075, IRON, 6)
	_block(k, Vector3(0, 1.197, 0.039), Vector3(1.165, 0.86, 0.008), Basis(), Color(0.14, 0.1, 0.07, 0.5), 0.001, "x_boards")   # (the tongues in their joints)
	for y: float in [1.02, 1.36]:
		_timber(k, Vector3(-0.565, y, 0.0175), Vector3(0.565, y + 0.01, 0.0175), 0.075, 0.028, Vector3.UP, HEWN.lightened(0.1), y, 0.06)
		for i in 4:
			_head(k, Vector3(-0.51 + 0.34 * i, y + 0.02 * (i % 2) - 0.008, 0.004), Vector3.FORWARD, 0.0075, IRON, 6)
	S.box(k, Vector3(0, 1.197, 0.01), Vector3(1.2, 0.95, 0.085))
	_roof(k)
	_papers(k)


# A wooden peg's end, standing a little out of what it holds.
static func _peg(k: Dictionary, at: Vector3, d: Vector3, r: float) -> void:
	TS._turn(FK.s(k, "x_wood"), at, d, [[r, -0.008, Color(0.55, 0.43, 0.31)], [r, 0.003], [r * 0.7, 0.0055], [0.0, 0.006]], 9)


static func _roof(k: Dictionary) -> void:
	var apex := 2.35
	var th := atan2(0.54, 0.4)
	var L := 0.68
	var S := _street()
	for y: Array in [[1.816, 0.335], [1.816, -0.335], [2.264, 0.0]]:   # plates along the eaves, and the ridge beam
		_timber(k, Vector3(-0.825, y[0], y[1]), Vector3(0.825, y[0], y[1]), 0.056, 0.056, Vector3.UP, HEWN.lightened(0.04), 0.2 + float(y[1]))
	for sg: float in [1.0, -1.0]:
		var xf := Transform3D(Basis(Vector3(sg, 0, 0), Vector3(0, sin(th), -sg * cos(th)), Vector3(0, cos(th), sg * sin(th))), Vector3(0, apex, 0))
		for i in 4:
			_block(k, xf * Vector3(0, -L * (i + 0.5) / 4.0, -0.009), Vector3(1.66, L / 4.0 - 0.003, 0.013 + 0.001 * (i % 2)), xf.basis, HEWN.lightened(0.05 * (i % 3)), 0.0015, "x_boards", 0.2 * i)
		for sx: float in [-1.0, 1.0]:   # the boards that close the gable's edge
			_block(k, xf * Vector3(sx * (0.836 + 0.002 * sg), -L * 0.5 - 0.004 * sg, -0.028), Vector3(0.022, L + 0.035, 0.078), xf.basis, HEWN.lightened(0.12), 0.004, "x_boards", 0.4 + 0.2 * sx)
		# the shingles, six courses from the eave up, each over the joints of the last
		var st := FK.s(k, "x_boards")
		for c in 6:
			var edges := [-0.862]
			while float(edges[-1]) < 0.862:
				var e: float = float(edges[-1]) + lerpf(0.095, 0.165, MS._h(edges.size() * 7 + c, 0.3 + sg * 0.1))
				edges.append(0.862 if e > 0.862 - 0.07 else e)
			for i in edges.size() - 1:
				var sd := MS._h(i * 3 + c * 17, 0.41 + sg * 0.2)
				var tone := MS._h(i * 11 + c * 5, 0.77 + sg * 0.1)
				var col := Color(0.5, 0.4, 0.3, 0.5).lerp(Color(0.62, 0.54, 0.43, 0.5), tone) if tone > 0.35 else Color(0.39, 0.31, 0.24, 0.5).lightened(tone * 0.2)
				var slip := -0.03 if (sg > 0.0 and c == 3 and i == 4) else 0.0   # (one has let go a little)
				_shingle(st, xf, edges[i] + 0.0016, edges[i + 1] - 0.0016, -L - 0.035 + c * 0.107 + 0.014 * (sd - 0.5) + slip, 0.2 if c < 5 else 0.165, 0.026 + 0.006 * MS._h(i + c * 3, 0.55), 0.017 + 0.005 * MS._h(i * 5 + c, 0.21), 0.012 * (MS._h(i, c * 0.3) - 0.5), col, sd)
		# the ridge boards, one lapped over the other
		_block(k, xf * Vector3(0, -0.019 if sg > 0.0 else -0.033, 0.041), Vector3(1.75 if sg > 0.0 else 1.742, 0.176 if sg > 0.0 else 0.154, 0.022), xf.basis * Basis(Vector3.RIGHT, 0.03), HEWN.lightened(0.16), 0.005, "x_boards", 0.6 + 0.2 * sg)
		for i in 5:
			_head(k, xf * Vector3(-0.72 + 0.36 * i, -0.066, 0.0535), xf.basis.z, 0.0075, IRON, 6)
		S.hull(k, [xf * Vector3(-0.86, -L - 0.03, 0.03), xf * Vector3(0.86, -L - 0.03, 0.03), xf * Vector3(0.86, 0.02, 0.045), xf * Vector3(-0.86, 0.02, 0.045)],
				[xf * Vector3(-0.86, -L - 0.03, -0.02), xf * Vector3(0.86, -L - 0.03, -0.02), xf * Vector3(0.86, 0.02, -0.02), xf * Vector3(-0.86, 0.02, -0.02)])


# One cleft shingle from x0 to x1, its butt at y0 (lifted by n1), its head `long` further up on the boards.
static func _shingle(st: SurfaceTool, xf: Transform3D, x0: float, x1: float, y0: float, long: float, n1: float, t: float, skew: float, col: Color, seed: float) -> void:
	var p := func(x: float, y: float, z: float) -> Array: return [xf * Vector3(x, y, z), col, Vector2(x + 11.0 + seed, y + z + 7.0)]
	var ya := y0 - skew * 0.5
	var yb := y0 + skew * 0.5
	var top := y0 + long
	var n0 := -0.001
	var c := [p.call(x0, ya, n1), p.call(x1, yb, n1), p.call(x1, yb, n1 + t - 0.005), p.call(x0, ya, n1 + t - 0.005), p.call(x0, ya + 0.007, n1 + t), p.call(x1, yb + 0.007, n1 + t), p.call(x1, top, n0 + 0.006), p.call(x0, top, n0 + 0.006), p.call(x0, top, n0), p.call(x1, top, n0)]
	FK.grp(st, seed)
	FK.quad(st, c[4], c[5], c[6], c[7], xf.basis.z)
	FK.quad(st, c[3], c[2], c[5], c[4], xf.basis.z - xf.basis.y)
	FK.grp(st, seed)
	FK.quad(st, c[0], c[1], c[2], c[3], -xf.basis.y)
	FK.grp(st, seed)
	FK.quad(st, c[7], c[6], c[9], c[8], xf.basis.y)
	FK.grp(st, seed)
	FK.quad(st, c[0], c[1], c[9], c[8], -xf.basis.z)
	for e: Array in [[[0, 3, 4, 7, 8], -1.0], [[1, 2, 5, 6, 9], 1.0]]:
		FK.grp(st, seed)
		var o: Array = e[0]
		for i in range(1, 4):
			FK.tri(st, c[o[0]], c[o[i]], c[o[i + 1]], xf.basis.x * float(e[1]))


# A sheet of parchment w by h on xf's face, its edges torn; curl [[corner's x, y (1 or -1), how far in it lifts, radius], ...].
static func _parchment(k: Dictionary, xf: Transform3D, w: float, h: float, seed: float, curl: Array, cells: int, col := PARCH, tatter := 0.022) -> void:
	var tear := func(t: float, s: float) -> float: return 0.55 * MS._h(floorf(t * 9.0) + s * 20.0, seed) + 0.45 * MS._h(floorf(t * 23.0) + s * 31.0, seed)
	MS._sheet(FK.s(k, "sg_parchment"), cells, cells, func(i: int, j: int) -> Array:
		var u := 2.0 * j / cells - 1.0
		var v := 2.0 * i / cells - 1.0
		var p := Vector2(u * w, v * h) * 0.5
		var away := minf(w * 0.5 - absf(p.x), h * 0.5 - absf(p.y))
		if j == 0 or j == cells:
			p.x -= signf(u) * tatter * float(tear.call(v, 1.0 + u))
		if i == 0 or i == cells:
			p.y -= signf(v) * tatter * float(tear.call(u, 4.0 + v))
		var z := 0.0025 + 0.005 * smoothstep(0.84, 1.0, maxf(absf(u), absf(v))) * (0.65 + 0.35 * sin(p.x * 31.0 + p.y * 23.0 + seed * 9.0))
		for e: Array in curl:
			var d := Vector2(e[0], e[1]).normalized()
			var s := (p - Vector2(float(e[0]) * w, float(e[1]) * h) * 0.5).dot(d) + float(e[2])
			if s > 0.0:
				var R: float = e[3]
				p += d * (R * sin(s / R) - s)
				z += R * (1.0 - cos(s / R))
		var worn := smoothstep(0.045, 0.0, away) * (0.55 + 0.45 * MS._h(i * 13 + j * 7, seed))
		return [xf * Vector3(p.x, p.y, z), col.lerp(Color(0.6, 0.42, 0.24, 0.0), worn * 0.75), Vector2(p.x, p.y)], xf.basis.z, seed)


static func _papers(k: Dictionary) -> void:
	var face := 0.056
	var xf := Transform3D(Basis(Vector3.BACK, 0.018), Vector3(-0.1, 1.2, face))
	_parchment(k, xf, 0.76, 0.7, 0.31, [[1, 1, 0.12, 0.029], [-1, -1, 0.115, 0.03]], 24)
	_words(k, "x_moist", xf, Vector2(-0.045, 0.25), "Lost: one goat.", 0.076, 0.55, PEN, "Macondo-Regular.ttf", 0.0048, 0.06)
	_goat(k, xf * Transform3D(Basis(), Vector3(0.012, -0.03, 0.0058)), 0.0034, PEN)
	_words(k, "x_moist", xf, Vector2(0.03, -0.257), "Answers to nobody.", 0.055, 0.56, PEN, "Macondo-Regular.ttf", 0.0048, 0.05)
	for e: Array in [[-0.345, 0.315], [0.19, 0.322], [0.345, -0.31], [-0.17, -0.32], [0.35, 0.09]]:
		_head(k, xf * Vector3(e[0], e[1], 0.0055), Vector3.BACK, 0.0105, IRON_W, 8)
	# beside it: something nobody ever wrote, and what a nail kept of older news
	var by := Transform3D(Basis(Vector3.BACK, -0.07), Vector3(0.455, 1.045, face))
	_parchment(k, by, 0.2, 0.27, 0.72, [[1, -1, 0.085, 0.022]], 12, PARCH.darkened(0.08))
	_head(k, by * Vector3(0.0, 0.105, 0.0045), Vector3.BACK, 0.0095, IRON_W, 8)
	for e: Array in [[0.44, 1.5, 0.4, 0.055, 0.17], [0.52, 1.33, -0.3, 0.04, 0.44], [-0.535, 1.08, 0.2, 0.045, 0.6]]:
		var rag := Transform3D(Basis(Vector3.BACK, e[2]), Vector3(e[0], e[1], face))
		_parchment(k, rag, float(e[3]) * 2.1, float(e[3]) * 1.9, e[4], [[1.0 if float(e[2]) > 0.0 else -1.0, -1, float(e[3]) * 0.75, 0.012]], 8, PARCH.darkened(0.12 + 0.1 * float(e[4])), float(e[3]) * 0.75)
		_head(k, rag * Vector3(0, 0.004, 0.0025), Vector3.BACK, 0.0095, IRON_W, 8)


# The goat, in ink: it has seen the notice too. (its middle at xf, s metres a unit; y down)
static func _goat(k: Dictionary, xf: Transform3D, s: float, ink: Color) -> void:
	var body := _shape([[-45, -31], [-47.5, -27], [-44, -23.5], [-41, -22], [-41.5, -15], [-38, -9, 1], [-36, -17], [-33, -20], [-29.5, -12], [-29, -3], [-27.5, 5], [-25.5, 13], [-25, 23], [-26, 34], [-27.5, 41, 1], [-21, 41, 1], [-20.5, 33], [-19, 22], [-17, 13],
			[-13, 14], [-11.5, 24], [-10.5, 33], [-11.5, 41, 1], [-5, 41, 1], [-5.5, 32], [-6, 22], [-4, 13], [8, 13.5], [15, 11], [17, 19], [13.5, 26], [14, 34], [11.5, 41, 1], [18, 41, 1], [19, 33], [20, 27], [25.5, 18], [27, 19], [30, 26], [28, 33], [28, 41, 1], [34.5, 41, 1], [34, 33], [36, 25], [33.5, 14], [35, 4], [34, -5],
			[38, -9], [42, -16], [40, -22, 1], [35.5, -17], [30, -12.5], [18, -11], [2, -9.5], [-12, -11.5], [-18, -18], [-21, -26], [-20, -30], [-12.5, -30.5, 1], [-17, -35.5], [-25, -37], [-32, -38], [-38, -36]], s, 0.03, Vector2(4, 3))
	_flat(k, "x_moist", xf, body, ink, 0.0)
	var horn := _shape([[-33, -36, 1], [-31.5, -46], [-24, -54], [-12, -56, 1], [-20, -51], [-25, -44], [-26.5, -35, 1]], s, 0.03, Vector2(4, 3))
	_flat(k, "x_moist", xf, horn, ink, 0.0003)
	var far := _shape([[-37, -35, 1], [-37.5, -44], [-32, -53], [-23, -58, 1], [-29, -51], [-33, -44], [-33, -36, 1]], s, 0.03, Vector2(4, 3))
	_flat(k, "x_moist", xf, far, ink, -0.0003)
	# what the pen left out: the eye, the curls of its coat, the rings of its horns
	var lines := [[-36.5, -31, -33, -31.5, 1.5], [-27, -8, -23, 3, 0.55], [-22, -9, -18, 2, 0.6], [-16, -5, -12, 6, 0.55], [-8, -6, -3, 4, 0.6], [0, -4, 5, 7, 0.55], [9, -6, 14, 4, 0.6], [17, -5, 22, 7, 0.55], [25, -6, 29, 5, 0.6], [-24, -28, -21, -18, 0.5], [22, 11, 26, 14, 0.5], [-31.5, -43, -27, -41, 0.55], [-29, -48, -24.5, -45.5, 0.5], [-23.5, -52, -21, -49.5, 0.45]]
	for e: Array in lines:
		var a := Vector2(e[0], e[1])
		var b := Vector2(e[2], e[3])
		var o := (b - a).orthogonal().normalized() * float(e[4])
		var bow := (b - a).orthogonal() * 0.12
		_flat(k, "x_moist", xf, _shape([[a.x, a.y, 1], [(a.x + b.x) * 0.5 + bow.x + o.x, (a.y + b.y) * 0.5 + bow.y + o.y], [b.x, b.y, 1], [(a.x + b.x) * 0.5 + bow.x - o.x, (a.y + b.y) * 0.5 + bow.y - o.y]], s, 0.02, Vector2(4, 3)), PARCH, 0.0007)
	_flat(k, "x_moist", xf, _circle((Vector2(-34.9, 31.2) + Vector2(4, 3)) * s, 0.75 * s, 6), ink, 0.001)
	# a line of ground, and the thistle it is eating
	_flat(k, "x_moist", xf, _shape([[-48, 41.5, 1], [-10, 40.4], [20, 41], [44, 40.6, 1], [20, 42.2], [-10, 42.4]], s, 0.06, Vector2(4, 3)), ink, 0.0005)
	_flat(k, "x_moist", xf, _shape([[-45, -26.4, 1], [-52, -28], [-57, -33, 1], [-52.5, -26.8], [-45, -25, 1]], s, 0.03, Vector2(4, 3)), ink, 0.0005)
	_flat(k, "x_moist", xf, _shape([[-55, -31, 1], [-60, -33, 1], [-57.5, -34.5, 1], [-60, -38.5, 1], [-57, -37, 1], [-55.5, -41, 1], [-54.5, -36.5, 1], [-51.5, -38, 1], [-53.5, -33, 1]], s, 0.03, Vector2(4, 3)), ink, 0.0009)


# ---------------------------------------------------------------- the plank on a stake

const GRAY := Color(0.45, 0.43, 0.41, TAKES)
const LIME := Color(0.96, 0.94, 0.86, 0.5)
const ROPE := Color(0.66, 0.55, 0.4)


static func _stake(k: Dictionary) -> void:
	# the stake: split, driven in, its head spread by the mallet
	var rad := func(v: float, a: float) -> float:
		var sq := pow(pow(absf(cos(a)), 5.0) + pow(absf(sin(a)), 5.0), -0.2)
		return lerpf(0.036, 0.031, v) * lerpf(1.0, sq, 0.55) * (1.0 + 0.04 * sin(a * 3.0 + v * 9.0)) + 0.014 * smoothstep(0.87, 0.985, v) - 0.006 * smoothstep(0.985, 1.0, v)
	var bend := func(v: float) -> Vector2: return Vector2(0.007 * sin(v * 5.0), 0.004 * sin(v * 3.0 + 1.0))
	_log(k, Transform3D(Basis(Vector3.BACK, -0.02), Vector3(-0.012, 0.0, 0)), 1.3, rad, 14, 14, Color(0.4, 0.3, 0.22, 0.5), 0.63, [[1.9, 0.1, 0.45, 0.009], [1.2, 0.8, 1.01, 0.012], [4.0, 0.2, 0.8, 0.009], [5.4, 0.7, 1.01, 0.011]], bend)
	# two gray boards
	var y := 0.855
	var Z := Transform3D(Basis(Vector3.BACK, -0.012), Vector3(0, y, 0.0))
	var over := _shape([[-0.474, -0.004, 1], [-0.462, -0.052], [-0.425, -0.108], [-0.36, -0.158], [-0.29, -0.171], [-0.2, -0.166], [-0.1, -0.172], [0.06, -0.168], [0.2, -0.158], [0.33, -0.16], [0.43, -0.153], [0.462, -0.122], [0.474, -0.09], [0.471, -0.004, 1]], 1.0, 0.045)
	var under := _shape([[-0.473, 0.0005, 1], [0.473, 0.0005, 1], [0.471, 0.09], [0.455, 0.13], [0.42, 0.162], [0.33, 0.163], [0.2, 0.176], [0.04, 0.171], [-0.08, 0.178], [-0.2, 0.17], [-0.31, 0.163], [-0.4, 0.148], [-0.45, 0.095]], 1.0, 0.045)
	_cut(k, "x_boards", Z, over, 0.026, 0.0555, 0.0085, GRAY, 0.27, true, GRAY.lightened(0.12), true, true)
	_cut(k, "x_boards", Z, under, 0.0265, 0.0562, 0.0085, GRAY.darkened(0.08), 0.66, true, GRAY.lightened(0.05), true, true)
	_cut(k, "x_boards", Z, _tidy(PackedVector2Array([Vector2(-0.46, -0.012), Vector2(0.46, -0.012), Vector2(0.46, 0.012), Vector2(-0.46, 0.012)])), 0.032, 0.046, 0.001, Color(0.13, 0.11, 0.1, 0.5), 0.2)
	for e: Array in [[-0.355, 0.077, 0.019], [0.375, 0.05, 0.014], [0.4, -0.115, 0.017], [-0.395, -0.09, 0.012]]:   # knots
		MS._sheet(FK.s(k, "x_boards"), 3, 12, func(i: int, j: int) -> Array:
			var a := TAU * (j % 12) / 12.0
			var u := [1.25, 0.8, 0.42, 0.0][i] as float * lerpf(0.9, 1.1, MS._h(j % 12, e[2]))
			var p := Vector2(e[0], e[1]) + Vector2(cos(a) * 1.7, sin(a)).rotated(0.12) * u * float(e[2])
			return [Z * Vector3(p.x, p.y, 0.0555 + [-0.0012, 0.0036, 0.0046, 0.0016][i]), GRAY.darkened([0.02, 0.2, 0.42, 0.62][i]), _grain(p, true)], Vector3.BACK, 0.3)
	for sx: float in [-0.29, 0.29]:   # cleats across the back keep the two together
		_timber(k, Z * Vector3(sx, -0.14, 0.0165), Z * Vector3(sx + 0.008, 0.14, 0.0165), 0.062, 0.026, Vector3.RIGHT, Color(0.42, 0.36, 0.31), 0.4 + sx, 0.06)
	for e: Array in [[-0.03, 0.151, 0.011], [0.0, -0.153, 0.011], [-0.29, 0.125, 0.008], [-0.285, -0.12, 0.008], [0.292, 0.12, 0.008], [0.335, -0.12, 0.008]]:
		_head(k, Z * Vector3(e[0], e[1], 0.0555 if e[1] > 0.0 else 0.0562), Vector3.BACK, e[2], Color(0.2, 0.18, 0.17, 0.7), 7)
	_words(k, "x_boards", Z * Transform3D(Basis(Vector3.BACK, 0.02), Vector3(-0.01, 0.083, 0.0562)), Vector2.ZERO, "Turnips.", 0.104, 0.7, LIME, "Kalam-Regular.ttf", 0.002, 0.05)
	_words(k, "x_boards", Z * Transform3D(Basis(Vector3.BACK, -0.015), Vector3(0.02, -0.087, 0.0562)), Vector2.ZERO, "No refunds.", 0.076, 0.62, LIME, "Kalam-Regular.ttf", 0.002, 0.05)
	# rope above and below, pulled tight against the boards' edges
	for e: Array in [[1.052, 3, 0.4], [0.618, 3, 2.3]]:
		var r := 0.0425
		var ry: float = e[0]
		var ax := Vector3(-0.012 + 0.02 * ry, 0, 0)
		MS._lash(k, Transform3D(Basis(Vector3.UP, e[2]), ax), r, ry, e[1], 0.0085, "", ROPE)
		var o := Vector3(0, 0, 1).rotated(Vector3.UP, 0.5 if e[2] < 1.0 else -0.45)
		var side := o.cross(Vector3.UP)
		var p := ax + Vector3(0, ry + 0.022, 0) + o * (r + 0.009)
		MS._rope(k, [p - side * 0.026 + Vector3(0, 0.012, -0.004), p - side * 0.01 + Vector3(0, 0.008, 0.006), p + side * 0.006 + Vector3(0, -0.004, 0.009), p + side * 0.013 + Vector3(0, -0.026, 0.008), p + side * 0.02 + Vector3(0, -0.055, 0.004), p + side * 0.03 + Vector3(0, -0.076, 0.004)], 0.0078, ROPE, 6)
	# the clod it is driven into, grown over
	MS._sheet(FK.s(k, "x_moist"), 8, 30, func(i: int, j: int) -> Array:
		var u := i / 8.0
		var a := TAU * (j % 30) / 30.0
		var lump := 0.14 * sin(a * 3.0 + u * 4.0) + 0.09 * sin(a * 7.0 + 2.0 - u * 6.0)
		var p := Vector3(cos(a) * 0.165 * u * (1.0 + lump * u * 0.6), 0.066 * (1.0 - pow(u, 2.2)) * (1.0 + lump) + 0.007 * MS._h(i * 9 + j % 30, 0.6) * sin(PI * u), sin(a) * 0.15 * u * (1.0 + lump * u * 0.6))
		return [p, Color(0.27, 0.2, 0.13, 0.0).lightened(0.1 * MS._h(i * 5 + j % 30, 0.2)).lerp(Color(0.22, 0.27, 0.12, 0.0), smoothstep(0.35, 0.9, u + 0.25 * lump)), Vector2(p.x, p.z)], Vector3.UP, 0.4)
	_grass(k, Vector3.ZERO, 0.12, 0.19, 120, 0.12, 0.21)
	_grass(k, Vector3(0, 0.03, 0), 0.05, 0.12, 72, 0.11, 0.57)
	_grass(k, Vector3(0, 0.012, 0), 0.09, 0.15, 26, 0.19, 0.83)
	var S := _street()
	S.prism(k, Vector3(-0.012, 0, 0), Vector3(0.012, 1.3, 0), 0.036, 6)
	S.box(k, Z * Vector3(0, 0, 0.036), Vector3(0.94, 0.34, 0.045), Z.basis)


const PARCHMENT := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) {   // (each octave turned, so no squares show)
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) { s += a * n2(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3; a *= 0.5; }
	return s;
}
void fragment() {
	vec2 q = UV + UV2.y * 13.0 + 20.0;
	float w = length(fwidth(UV)) + 1e-6;
	float c = cloud(q * 9.0);
	float fine = cloud(q * vec2(110.0, 70.0) + c * 3.0);
	vec3 col = COLOR.rgb * (0.86 + 0.3 * c + 0.1 * (fine - 0.5) * (1.0 - smoothstep(0.002, 0.008, w)));
	col = mix(col, col * vec3(0.86, 0.72, 0.54), smoothstep(0.56, 0.72, cloud(q * 5.0 + 3.0)) * 0.5);   // (old damp)
	if (!FRONT_FACING) { col *= vec3(0.84, 0.8, 0.74); }
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
"""
