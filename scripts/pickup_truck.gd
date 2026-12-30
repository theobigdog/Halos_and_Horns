# The pickup truck's body (Sara, Dec 29, with a picture: "Pick up truck still needs work. See what Gemini and I made and
# please replicate it as close as you possibly can."). Built from nothing after her picture: a compact extended cab with
# a long, low bonnet that curves down to the nose, a raked windscreen, a front door and a quarter window behind its pillar,
# wrap-around lamps, black flares, six-hole wheels and an open, lined bed. Every size below was read off the picture with the
# camera worked out from the old truck beside it, then made 4 % smaller, so that it stands on the old one's ground.
# vehicles.gd sends "city/car_pickup" here (`_pickup_meshes`); the materials, plate and paints are its.
#
# How it is made: the body's side is a WALL, a flat drawing in (u, y) bent round the truck. Along the flank u is z; past the
# corners it runs on round the nose to the middle of the grille, and round the tail to the middle of the tailgate. `wall()`
# says where a point of the drawing is in space, `inset()` how far the panel lies in at a height (the crease, the lean of
# the cab). Doors, windows, lamps and seams are drawn on the same wall, so they follow every curve. The bonnet is a second
# surface (`hood_y`), the windscreen, roof and back of the cab a third (`cab_at`); rolled edges join them to the wall.
# What you bump into is a plainer truck of its own, `solid()`, read off the same surfaces: change them and it follows.
extends RefCounted

const V = preload("res://scripts/vehicles.gd")

const HW := 0.96          # half the width, at the crease
const SILL := 0.61
const WR := 0.5           # the tyres
const WW := 0.33
const AX_F := 2.31
const AX_R := -1.84
const ARCH := 0.585
const NOSE := 3.17        # the front of the body, in the middle (the bumper stands 9 cm further out)
const TAIL := -3.06
const NOSE_AT := 2.5      # from here on the flank turns in toward the nose
const NOSE_P := 5.0       # how square the nose is, seen from above (2 is an ellipse)
const TAIL_R := 0.12      # the radius of the back corners
const CREASE := 0.888
const LEDGE := 0.017
const BELT := 1.363
const CAB_BACK := -0.448
const GAP := 0.02         # between cab and bed
const RAIL := 1.41        # the top of the bed's sides
const FLOOR := 0.83       # the bed's floor
const RAIL_IN := 0.1      # from the outside of the bed to the inside of its rail
const TUB_X := 0.52       # the inside of the wheel tubs in the bed
const TUB_R := 0.715

const SILVER := Color(0.7, 0.72, 0.74)
const RUBBER := Color(0.055, 0.055, 0.06)
const FLARE := Color(0.13, 0.13, 0.14)
const LINER := Color(0.085, 0.085, 0.09)
const TYRE := Color(0.105, 0.105, 0.11)

static var _nose := PackedVector2Array()    # (x, z) round the nose from the flank to the middle, and how far along each is
static var _nose_u := PackedFloat32Array()


# ---------------------------------------------------------------- the surfaces

static func _nose_table() -> void:
	if not _nose.is_empty():
		return
	var n := 96
	var at := 0.0
	var line := PackedVector2Array()   # (put in place whole: another thread may be asking)
	var far := PackedFloat32Array()
	for i in n + 1:
		var a := PI * 0.5 * i / n
		var p := Vector2(HW * pow(cos(a), 2.0 / NOSE_P) if i < n else 0.0, NOSE_AT + (NOSE - NOSE_AT) * pow(sin(a), 2.0 / NOSE_P))
		if i > 0:
			at += p.distance_to(line[i - 1])
		line.append(p)
		far.append(NOSE_AT + at)
	_nose_u = far
	_nose = line


static func u_front() -> float:   # the middle of the grille
	_nose_table()
	return _nose_u[_nose_u.size() - 1]


static func u_back() -> float:    # the middle of the tailgate
	return TAIL + TAIL_R - PI * 0.5 * TAIL_R - (HW - TAIL_R)


# Where along the wall the front is x from the middle.
static func u_at_x(x: float) -> float:
	_nose_table()
	for i in range(1, _nose.size()):
		if _nose[i].x <= x:
			return lerpf(_nose_u[i - 1], _nose_u[i], inverse_lerp(_nose[i - 1].x, _nose[i].x, x))
	return u_front()


# The outline seen from above: (x, z) at u.
static func plan(u: float) -> Vector2:
	_nose_table()
	if u > NOSE_AT:
		var end := u_front()
		if u >= end:
			return Vector2(end - u, NOSE)   # (past the middle: on along the front)
		var i := clampi(_nose_u.bsearch(u), 1, _nose_u.size() - 1)
		return _nose[i - 1].lerp(_nose[i], inverse_lerp(_nose_u[i - 1], _nose_u[i], u))
	var c := TAIL + TAIL_R
	if u >= c:
		return Vector2(HW, u)
	var a := (c - u) / TAIL_R
	if a < PI * 0.5:
		return Vector2(HW - TAIL_R + cos(a) * TAIL_R, c - sin(a) * TAIL_R)
	return Vector2(HW - TAIL_R - (c - u - PI * 0.5 * TAIL_R), TAIL)


# The way out of the body at u, seen from above.
static func plan_out(u: float) -> Vector2:
	if u <= NOSE_AT - 0.03 and u >= TAIL + TAIL_R:
		return Vector2(1, 0)
	var c := TAIL + TAIL_R
	if u < c:
		var a := minf((c - u) / TAIL_R, PI * 0.5)
		return Vector2(cos(a), -sin(a))
	var d := plan(u + 0.03) - plan(u - 0.03)
	return Vector2(d.y, -d.x).normalized()


# How far in the panel lies at height y: tucked under at the sill, a crease with a small ledge, then leaning in, more
# above the belt (the cab).
static func inset(y: float) -> float:
	if y < CREASE:
		var k := (CREASE - y) / (CREASE - SILL)
		return 0.022 * k * k
	if y < CREASE + LEDGE:
		return 0.016 * (y - CREASE) / LEDGE
	var up := y - CREASE - LEDGE
	if y < BELT:
		return 0.016 + 0.085 * up * up
	var b := BELT - CREASE - LEDGE
	return 0.016 + 0.085 * b * b + 0.158 * (y - BELT)


static func wall(p: Vector2) -> Vector3:
	var o := plan(p.x)
	var n := plan_out(p.x) * inset(p.y)
	return Vector3(o.x - n.x, p.y, o.y - n.y)


# The bonnet's height along the middle.
const HOOD := [Vector2(1.4, 1.502), Vector2(2.0, 1.492), Vector2(2.4, 1.468), Vector2(2.72, 1.432), Vector2(2.93, 1.392), Vector2(3.06, 1.352), Vector2(3.17, 1.303)]


static func _along(pts: Array, z: float) -> float:
	var n := pts.size()
	var i := 1
	while i < n - 1 and z > (pts[i] as Vector2).x:
		i += 1
	var a: Vector2 = pts[i - 1]
	var b: Vector2 = pts[i]
	var sa := (b.y - a.y) / (b.x - a.x)
	var ma := sa
	var mb := sa
	if i > 1:
		var o: Vector2 = pts[i - 2]
		ma = (b.y - o.y) / (b.x - o.x)
	if i < n - 1:
		var q: Vector2 = pts[i + 1]
		mb = (q.y - a.y) / (q.x - a.x)
	var h := b.x - a.x
	var t := (z - a.x) / h
	return a.y * (1.0 + 2.0 * t) * (1.0 - t) * (1.0 - t) + ma * h * t * (1.0 - t) * (1.0 - t) + b.y * t * t * (3.0 - 2.0 * t) + mb * h * t * t * (t - 1.0)


static func hood_y(x: float, z: float) -> float:
	x = absf(x)
	var pull := NOSE - (NOSE_AT + (NOSE - NOSE_AT) * pow(maxf(1.0 - pow(minf(x, 0.86) / HW, NOSE_P), 0.0), 1.0 / NOSE_P))   # (the nose turns back at its corners, and the slope with it)
	return _along(HOOD, z + pull * smoothstep(2.0, 2.95, z)) - 0.034 * pow(x / HW, 2.4)


static func hood(p: Vector2) -> Vector3:   # (x, z) -> where
	return Vector3(p.x, hood_y(p.x, p.y), p.y)


# The rolled edge between the wall and the bonnet: how far in it ends, and how far down the wall it begins.
static func _roll(u: float) -> Vector2:
	var k := smoothstep(2.45, u_at_x(0.78), u)
	return Vector2(lerpf(0.17, 0.12, k), lerpf(0.085, 0.07, k))


# The top of the wall under the bonnet's rolled edge.
static func fender_top(u: float) -> float:
	var o := plan(u)
	return hood_y(o.x, o.y) - _roll(u).y


# Up the windscreen, over the roof and down the back of the cab, in the middle: (z, y).
static func _cab_line() -> PackedVector2Array:
	return V._round([[Vector2(1.9, 1.38), 0.0], [Vector2(1.18, 1.985), 0.42], [Vector2(0.6, 2.056), 3.0], [Vector2(-0.31, 2.03), 0.13], [Vector2(-0.412, 1.9), 0.3],
			[Vector2(CAB_BACK, BELT - 0.06), 0.0]])


# That line with the cab's roundness across: the windscreen bows forward in the middle, the roof is crowned.
static func cab_at(x: float, c: Vector2) -> Vector3:
	var bow := 0.13 * smoothstep(0.35, 1.2, c.x) - 0.05 * smoothstep(-0.1, -0.4, c.x)
	return Vector3(x, c.y - 0.05 * smoothstep(1.45, 2.0, c.y) * x * x, c.x - bow * x * x)


# ---------------------------------------------------------------- laying drawings on the surfaces

# A drawing (`polys`, in a surface's own two coordinates) cut up along the lines `us` and `vs` and bent onto the surface,
# `off` out from it. `at` gives a point's place, `eu` how wide to look for its slope along u; `turn` flips the side that
# faces out. Mirrored for each of `sides` (it is always worked out for the +x one).
static func _skin(st: SurfaceTool, polys: Array, us: Array, vs: Array, at: Callable, off: float, col: Color, sides := [1.0, -1.0], turn := 1.0, eu := 0.02) -> void:
	for pl: PackedVector2Array in polys:
		if pl.size() < 3:
			continue
		var lo := pl[0]
		var hi := pl[0]
		for p in pl:
			lo = lo.min(p)
			hi = hi.max(p)
		var ul := _lines(us, lo.x, hi.x)
		var vl := _lines(vs, lo.y, hi.y)
		for i in ul.size() - 1:
			for j in vl.size() - 1:
				var cell := PackedVector2Array([Vector2(ul[i], vl[j]), Vector2(ul[i + 1], vl[j]), Vector2(ul[i + 1], vl[j + 1]), Vector2(ul[i], vl[j + 1])])
				for cut: PackedVector2Array in Geometry2D.intersect_polygons(pl, cell):
					var part := PackedVector2Array()   # (two corners a hair apart, and it can't be cut into triangles)
					for p in cut:
						if part.is_empty() or (p.distance_to(part[part.size() - 1]) > 0.00005 and p.distance_to(part[0]) > 0.00005):
							part.append(p)
					if part.size() < 3:
						continue
					var idx := Geometry2D.triangulate_polygon(part)
					if idx.is_empty():
						continue
					var mid := Vector2.ZERO
					for p in part:
						mid += p
					mid /= part.size()
					var ps: Array[Vector3] = []
					var ns: Array[Vector3] = []
					for p in part:
						# (its slope is looked up a little inside the cell: a crease on a line stays crisp)
						var q := p + Vector2(clampf((mid.x - p.x) * 0.2, -0.004, 0.004), clampf((mid.y - p.y) * 0.3, -0.004, 0.004))
						var du: Vector3 = at.call(q + Vector2(eu, 0)) - at.call(q - Vector2(eu, 0))
						var dv: Vector3 = at.call(q + Vector2(0, 0.0015)) - at.call(q - Vector2(0, 0.0015))
						var n := dv.cross(du).normalized() * turn
						ns.append(n)
						ps.append((at.call(p) as Vector3) + (_out(at, p, turn) * off if off != 0.0 else Vector3.ZERO))
					for t in range(0, idx.size() - 2, 3):
						_both(st, ps[idx[t]], ps[idx[t + 1]], ps[idx[t + 2]], ns[idx[t]], ns[idx[t + 1]], ns[idx[t + 2]], col, sides)


static func _lines(all: Array, lo: float, hi: float) -> Array:
	var out := [lo]
	var sorted := all.duplicate()
	sorted.sort()
	for v: float in sorted:
		if v > float(out[out.size() - 1]) + 0.0005 and v < hi - 0.0005:
			out.append(v)
	out.append(hi)
	return out


static func _both(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color, sides := [1.0, -1.0]) -> void:
	if (b - a).cross(c - a).length_squared() < 0.000000000004:
		return
	for s: float in sides:
		var m := Vector3(s, 1, 1)
		V._t(st, a * m, b * m, c * m, na * m, nb * m, nc * m, col)


static func _both_q(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3, col: Color, sides := [1.0, -1.0]) -> void:
	_both(st, a, b, c, na, nb, nc, col, sides)
	_both(st, a, c, d, na, nc, nd, col, sides)


# Rows of points joined into one smooth sheet: rows[i][j]. `flip` turns the side that faces out.
static func _sheet(st: SurfaceTool, rows: Array, col: Variant, flip := 1.0, sides := [1.0, -1.0]) -> void:
	var n := rows.size()
	var m: int = rows[0].size()
	var nr := []
	for i in n:
		var row := []
		for j in m:
			var a: Vector3 = rows[maxi(i - 1, 0)][j]
			var b: Vector3 = rows[mini(i + 1, n - 1)][j]
			var c: Vector3 = rows[i][maxi(j - 1, 0)]
			var d: Vector3 = rows[i][mini(j + 1, m - 1)]
			row.append((b - a).cross(d - c).normalized() * flip)
		nr.append(row)
	for i in n - 1:
		for j in m - 1:
			var cc: Color = (col as Callable).call(i, j) if col is Callable else col
			_both_q(st, rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], nr[i][j], nr[i + 1][j], nr[i + 1][j + 1], nr[i][j + 1], cc, sides)


# A line w wide along pts, bent onto a surface (cut every `step`, so that it follows the curves).
static func _seam(st: SurfaceTool, pts: Array, w: float, at: Callable, off: float, col: Color, closed := false, sides := [1.0, -1.0], turn := 1.0, step := 0.09) -> void:
	var line := PackedVector2Array()
	var n := pts.size()
	for i in (n if closed else n - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var k := maxi(1, int(ceil(a.distance_to(b) / step)))
		var stops := []
		for j in k:
			stops.append(float(j) / k)
		for y: float in [CREASE, CREASE + LEDGE]:   # (over the crease, not under it)
			if (a.y - y) * (b.y - y) < 0.0:
				stops.append((y - a.y) / (b.y - a.y))
		stops.sort()
		for t: float in stops:
			line.append(a.lerp(b, t))
	if not closed:
		line.append(pts[n - 1])
	var m := line.size()
	var l: Array[Vector3] = []
	var r: Array[Vector3] = []
	var nn: Array[Vector3] = []
	for i in m:
		var a := line[(i - 1 + m) % m] if closed or i > 0 else line[i]
		var b := line[(i + 1) % m] if closed or i < m - 1 else line[i]
		var d := (b - a).normalized()
		var side := Vector2(-d.y, d.x) * w * 0.5
		var p := line[i]
		var du: Vector3 = at.call(p + Vector2(0.01, 0)) - at.call(p - Vector2(0.01, 0))
		var dv: Vector3 = at.call(p + Vector2(0, 0.004)) - at.call(p - Vector2(0, 0.004))
		var nrm := dv.cross(du).normalized() * turn
		nn.append(nrm)
		l.append((at.call(p + side) as Vector3) + nrm * off)
		r.append((at.call(p - side) as Vector3) + nrm * off)
	for i in (m if closed else m - 1):
		var j := (i + 1) % m
		_both_q(st, l[i], l[j], r[j], r[i], nn[i], nn[j], nn[j], nn[i], col, sides)


# A thick piece lying on a surface: its face `off` out, and its edge all round.
static func _pad(st: SurfaceTool, poly: PackedVector2Array, us: Array, vs: Array, at: Callable, off: float, col: Color, sides := [1.0, -1.0], turn := 1.0, from := 0.0) -> void:
	_skin(st, [poly], us, vs, at, off, col, sides, turn)
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var k := maxi(1, int(ceil(a.distance_to(b) / 0.06)))
		for j in k:
			var p := a.lerp(b, float(j) / k)
			var q := a.lerp(b, float(j + 1) / k)
			var np_ := _out(at, p, turn)
			var nq := _out(at, q, turn)
			var pa: Vector3 = at.call(p)
			var qa: Vector3 = at.call(q)
			var side := (qa - pa).cross(np_).normalized()
			var mid: Vector3 = at.call((p + q) * 0.5 + Vector2(b.y - a.y, a.x - b.x).normalized() * 0.004)
			if side.dot(mid - (pa + qa) * 0.5) < 0.0:
				side = -side
			if Geometry2D.is_point_in_polygon((p + q) * 0.5 + Vector2(b.y - a.y, a.x - b.x).normalized() * 0.002, poly):
				side = -side
			_both_q(st, pa + np_ * from, qa + nq * from, qa + nq * off, pa + np_ * off, side, side, side, side, col, sides)


static func _out(at: Callable, p: Vector2, turn := 1.0) -> Vector3:
	var du: Vector3 = at.call(p + Vector2(0.01, 0)) - at.call(p - Vector2(0.01, 0))
	var dv: Vector3 = at.call(p + Vector2(0, 0.004)) - at.call(p - Vector2(0, 0.004))
	return dv.cross(du).normalized() * turn


static func _grown(poly: PackedVector2Array, by: float) -> PackedVector2Array:
	var g := Geometry2D.offset_polygon(poly, by, Geometry2D.JOIN_ROUND)
	return g[0] if not g.is_empty() else poly


# A window: a black rubber seal and the glass in it.
static func _window(b: Dictionary, corners: Array, us: Array, vs: Array, at: Callable, sides := [1.0, -1.0], turn := 1.0, seal := 0.017) -> void:
	var pts: PackedVector2Array = V._round(corners)
	_skin(b["matte"], [_grown(pts, seal)], us, vs, at, 0.0025, RUBBER, sides, turn)
	_skin(b["glass"], [pts], us, vs, at, 0.0055, V.GLASS, sides, turn)


static func _steps(a: float, b: float, step: float) -> Array:
	var n := maxi(1, int(ceil(absf(b - a) / step)))
	var out := []
	for i in n + 1:
		out.append(lerpf(a, b, float(i) / n))
	return out


# ---------------------------------------------------------------- the truck

static func meshes(paint: Color, plate: String) -> Array:
	var b := V._buckets()
	var seam := paint.darkened(0.62)
	var uf := u_front()
	var ub := u_back()
	var corner := u_at_x(0.55)
	# the lines the panels are cut along: close together round the corners
	var us := _steps(ub, TAIL + TAIL_R - PI * 0.5 * TAIL_R, 0.3) + _steps(TAIL + TAIL_R - PI * 0.5 * TAIL_R, TAIL + TAIL_R, 0.03) + _steps(TAIL + TAIL_R, 1.55, 0.35) \
			+ _steps(1.55, NOSE_AT, 0.12) + _steps(NOSE_AT, corner, 0.045) + _steps(corner, uf, 0.12)
	var ys := [0.68, 0.76, CREASE, CREASE + LEDGE, 1.0, 1.12, 1.24, BELT, 1.6, 1.8]
	_wall_panels(b, paint, us, ys, uf, ub)
	_bonnet(b, paint, seam, uf)
	_cab(b, paint, seam)
	_bed(b, paint, ub)
	_nose_parts(b, uf, plate)
	_tail_parts(b, paint, seam, ub, plate)
	_fittings(b, paint)
	_under(b)
	return V._finish(b)


# The wall's own panels: nose, wings, cab side (one piece) and the bed's sides with the tailgate.
static func _wall_panels(b: Dictionary, paint: Color, us: Array, ys: Array, uf: float, ub: float) -> void:
	var c0 := CAB_BACK + GAP * 0.5
	var c1 := CAB_BACK - GAP * 0.5
	# nose, wing and the cab up to its belt
	var low := PackedVector2Array([Vector2(c0, SILL)])
	for q: Array in V._arch_pts(AX_F, WR, ARCH, SILL):
		low.append(q[0])
	low.append(Vector2(uf, SILL))
	var tops: Array = _hood_us(uf)
	for i in range(tops.size() - 1, -1, -1):
		low.append(Vector2(tops[i], fender_top(tops[i])))
	low.append(Vector2(c0, BELT))
	# the cab's side, inside its rolled edge
	var up := PackedVector2Array()
	for e: Array in _cab_edge():
		if (e[0] as Vector2).y > BELT - 0.05:
			up.append(e[0])
	up.append(Vector2(c0, BELT - 0.08))
	up.append(Vector2(up[0].x, BELT - 0.08))
	var whole := Geometry2D.merge_polygons(low, up)
	_skin(b["body"], [whole[0]], us + [1.1, 1.3], ys, wall, 0.0, paint)
	# the bed's side and half the tailgate
	var bed := PackedVector2Array([Vector2(ub, SILL)])
	for q: Array in V._arch_pts(AX_R, WR, ARCH, SILL):
		bed.append(q[0])
	bed.append_array([Vector2(c1, SILL), Vector2(c1, RAIL - 0.09), Vector2(ub, RAIL - 0.09)])
	_skin(b["body"], [bed], us, ys, wall, 0.0, paint)
	# the gap between them: both edges folded in, dark behind
	for e: Array in [[c0, 1.0, BELT + 0.02], [c1, -1.0, RAIL - 0.09]]:
		var rows := []
		for y: float in _steps(SILL, e[2], 0.12):
			var p := wall(Vector2(e[0], y))
			rows.append([p, p - Vector3(0.012, 0, 0), p - Vector3(0.09, 0, 0)])
		for i in rows.size() - 1:
			for j in 2:
				var n := Vector3(0, 0, -float(e[1]))
				_both_q(b["body"], rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], n, n, n, n, paint.darkened(0.15) if j == 0 else V.WELL)
	# inside the wheel arches, from the panel's edge in
	for az: float in [AX_F, AX_R]:
		var pts: Array = V._arch_pts(az, WR, ARCH, SILL)
		for i in pts.size() - 1:
			var p: Vector2 = pts[i][0]
			var q: Vector2 = pts[i + 1][0]
			var np_ := Vector3(0, WR - p.y, az - p.x).normalized()
			var nq := Vector3(0, WR - q.y, az - q.x).normalized()
			_both_q(b["tyres"], wall(p), wall(q), Vector3(HW - V.WELL_DEPTH, q.y, q.x), Vector3(HW - V.WELL_DEPTH, p.y, p.x), np_, nq, nq, np_, V.WELL)
		for s: float in [-1.0, 1.0]:
			V._well(b["matte"], az, WR, ARCH, HW - V.WELL_DEPTH, s, SILL)


static func _hood_us(uf: float) -> Array:
	var corner := u_at_x(0.55)
	return _steps(1.45, NOSE_AT - 0.1, 0.12) + _steps(NOSE_AT - 0.1, corner, 0.045).slice(1) + _steps(corner, uf, 0.12).slice(1)


# The bonnet, its rolled edge down to the wings and the nose, and its shut line.
static func _bonnet(b: Dictionary, paint: Color, seam: Color, uf: float) -> void:
	var tops := _hood_us(uf)
	var rows := []
	var edge := PackedVector2Array()
	for u: float in tops:
		var r := _roll(u)
		var a := wall(Vector2(u, fender_top(u)))
		var n := plan_out(u)
		var e := Vector2(a.x, a.z) - n * r.x
		if e.x < 0.0:
			e.x = 0.0
		var top := Vector3(e.x, hood_y(e.x, e.y), e.y)
		var c := Vector3(a.x, hood_y(a.x, a.z), a.z)
		var row := []
		for j in 8:
			var t := j / 7.0
			row.append(a * (1 - t) * (1 - t) + c * 2.0 * t * (1 - t) + top * t * t)
		rows.append(row)
		edge.append(e)
	_sheet(b["body"], rows, paint, -1.0)
	var cap := edge.duplicate()
	cap.append(Vector2(0, edge[edge.size() - 1].y))
	cap.append(Vector2(0, edge[0].y))
	_skin(b["body"], [cap], _steps(0.0, 0.9, 0.12), _steps(1.4, 2.6, 0.2) + _steps(2.6, 3.1, 0.06), hood, 0.0, paint, [1.0, -1.0], 1.0)
	# the shut line: across below the windscreen, along the top of the wing, and across just behind the grille
	var line := [Vector2(0.0, 1.852), Vector2(0.24, 1.85), Vector2(0.45, 1.842), Vector2(0.62, 1.828), Vector2(0.71, 1.832), Vector2(0.762, 1.862), Vector2(0.786, 1.92)]
	for i in edge.size():
		if edge[i].y > 1.98:
			var p := edge[i]
			line.append(Vector2(maxf(p.x - 0.002, 0.0), p.y - 0.004))
	_seam(b["marks"], line, 0.011, hood, 0.0016, seam, false, [1.0, -1.0], 1.0)
	# two soft pressings along the bonnet
	for x: float in [0.4]:
		var ln := []
		for z: float in _steps(1.85, 2.86, 0.12):
			ln.append(Vector2(x + (z - 1.85) * -0.05, z))
		_seam(b["marks"], ln, 0.009, hood, 0.0014, paint.darkened(0.2))


# The cab's edge: for each point of the middle line, [where its side starts to roll (on the wall's drawing), the corner, where
# the roll ends on top].
static func _cab_edge() -> Array:
	var out := []
	var line := _cab_line()
	var n := line.size()
	for i in n:
		var c := line[i]
		var y := c.y
		var x := 0.0
		for k in 4:
			x = HW - inset(y)
			y = cab_at(x, c).y
		var e := cab_at(x, c)
		out.append([Vector2(e.z, e.y), x, c])
	for i in n:
		var a: Vector2 = out[maxi(i - 1, 0)][0]
		var d: Vector2 = out[mini(i + 1, n - 1)][0]
		var dir := (d - a).normalized()
		var nrm := Vector2(dir.y, -dir.x)   # (out of the cab: the line runs up the windscreen and back over the roof)
		var p: Vector2 = out[i][0]
		var roof := clampf(nrm.y, 0.0, 1.0)
		var front := clampf(nrm.x, 0.0, 1.0) * (1.0 - roof * 0.3)
		out[i] = [p - nrm * lerpf(0.05, 0.03, roof), Vector3(out[i][1], p.y, p.x), out[i][2], lerpf(0.09, 0.13, roof) - 0.03 * front]
	return out


static func _cab(b: Dictionary, paint: Color, seam: Color) -> void:
	var edge := _cab_edge()
	var rows := []
	var tops := []
	for e: Array in edge:
		var a := wall(e[0])
		var c: Vector3 = e[1]
		var x_in := c.x - float(e[3])
		var top := cab_at(x_in, e[2])
		var row := []
		for j in 7:
			var t := j / 6.0
			row.append(a * (1 - t) * (1 - t) + c * 2.0 * t * (1 - t) + top * t * t)
		rows.append(row)
		var tr := []
		for j in 7:
			tr.append(cab_at(x_in * (1.0 - j / 6.0), e[2]))
		tops.append(tr)
	_sheet(b["body"], rows, paint)
	_sheet(b["body"], tops, paint)
	# the glass in front and behind, drawn on (x, how far along the middle line)
	var line := _cab_line()
	var far := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		far.append(far[i - 1] + line[i].distance_to(line[i - 1]))
	var at := func(p: Vector2) -> Vector3:
		var i := clampi(far.bsearch(p.y), 1, far.size() - 1)
		return cab_at(p.x, line[i - 1].lerp(line[i], (p.y - far[i - 1]) / (far[i] - far[i - 1])))
	var along := func(y: float, front: bool) -> float:   # (how far along the line is at height y)
		var order := range(1, line.size()) if front else range(line.size() - 1, 0, -1)
		for i: int in order:
			if (line[i].y - y) * (line[i - 1].y - y) <= 0.0:
				return lerpf(far[i - 1], far[i], inverse_lerp(line[i - 1].y, line[i].y, y))
		return 0.0
	var xs := _steps(-0.8, 0.8, 0.16)
	var w0: float = along.call(1.5, true)
	var w1: float = along.call(1.972, true)
	_window(b, [[Vector2(-0.795, w0), 0.05], [Vector2(0.795, w0), 0.05], [Vector2(0.70, w1), 0.09], [Vector2(-0.70, w1), 0.09]], xs, Array(far), at, [1.0], -1.0, 0.02)
	var r0: float = along.call(1.89, false)
	var r1: float = along.call(1.5, false)
	_window(b, [[Vector2(-0.6, r0), 0.07], [Vector2(0.6, r0), 0.07], [Vector2(0.64, r1), 0.06], [Vector2(-0.64, r1), 0.06]], xs, Array(far), at, [1.0], -1.0)
	for x: float in [-0.21, 0.21]:   # (a sliding middle pane)
		_seam(b["matte"], [Vector2(x, r0 + 0.012), Vector2(x, r1 - 0.012)], 0.016, at, 0.0085, RUBBER, false, [1.0], -1.0)
	# the wipers, and the black cowl they stand in
	_skin(b["matte"], [PackedVector2Array([Vector2(-0.74, w0 - 0.055), Vector2(0.74, w0 - 0.055), Vector2(0.75, w0 - 0.008), Vector2(-0.75, w0 - 0.008)])], xs, [], at, 0.004, RUBBER, [1.0], -1.0)
	for x: float in [-0.62, 0.02]:
		var foot := Vector2(x, w0 - 0.02)
		var tip := Vector2(x + 0.54, w0 + 0.075)
		var pts := []
		for k in 7:
			var q := foot.lerp(tip, k / 6.0)
			pts.append((at.call(q) as Vector3) + _out(at, q, -1.0) * 0.009)
		V._tb(b["matte"], pts, 0.006, V.DARK, 6)
	# ---- the sides: the front door's glass, the quarter window behind its pillar
	var gu := _steps(-0.3, 1.5, 0.3)
	var gy := [1.5, 1.65, 1.8]
	_window(b, [[Vector2(0.362, 1.395), 0.045], [Vector2(1.385, 1.4), 0.025], [Vector2(1.36, 1.56), 0.05], [Vector2(1.035, 1.925), 0.13], [Vector2(0.362, 1.93), 0.06]], gu, gy, wall)
	_window(b, [[Vector2(-0.262, 1.4), 0.06], [Vector2(0.2, 1.395), 0.06], [Vector2(0.21, 1.932), 0.06], [Vector2(-0.225, 1.932), 0.07]], gu, gy, wall)
	# the door: its shut line all round, the belt's rubber, a silver handle
	var door: PackedVector2Array = V._round([[Vector2(0.283, 0.662), 0.02], [Vector2(1.585, 0.662), 0.03], [Vector2(1.64, 1.0), 0.6], [Vector2(1.652, 1.345), 0.05], [Vector2(1.52, 1.43), 0.05],
			[Vector2(1.072, 1.945), 0.14], [Vector2(0.99, 1.972), 0.1], [Vector2(0.283, 1.974), 0.02]])
	_seam(b["marks"], Array(door), 0.012, wall, 0.002, seam, true)
	_seam(b["matte"], [Vector2(0.345, 1.374), Vector2(1.45, 1.379)], 0.011, wall, 0.0035, RUBBER)
	var hx := wall(Vector2(0.44, 1.213)).x
	for s: float in [-1.0, 1.0]:
		V._sb(b["trim"], Vector3(s * (hx + 0.018), 1.213, 0.44), Vector3(0.026, 0.036, 0.168), 0.012, V.CHROME)
		V._sb(b["trim"], Vector3(s * (hx + 0.004), 1.213, 0.375), Vector3(0.02, 0.026, 0.02), 0.004, V.CHROME, Basis(), 1)
		V._sb(b["trim"], Vector3(s * (hx + 0.004), 1.213, 0.505), Vector3(0.02, 0.026, 0.02), 0.004, V.CHROME, Basis(), 1)
	_mirrors(b, paint)


static func _mirrors(b: Dictionary, paint: Color) -> void:
	# the black corner the mirror stands on, in front of the door's glass
	_skin(b["matte"], [V._round([[Vector2(1.392, 1.392), 0.01], [Vector2(1.51, 1.396), 0.01], [Vector2(1.4, 1.525), 0.02]])], [], [], wall, 0.0045, RUBBER)
	var x := wall(Vector2(1.43, 1.43)).x
	for s: float in [-1.0, 1.0]:
		V._tb(b["matte"], [Vector3(s * (x - 0.01), 1.43, 1.44), Vector3(s * (x + 0.05), 1.445, 1.435), Vector3(s * (x + 0.1), 1.475, 1.425)], [0.024, 0.02, 0.018], V.DARK, 8)
		var c := Vector3(s * (x + 0.135), 1.508, 1.42)
		var bas := Basis(Vector3.UP, s * 0.1)
		V._sb(b["marks"], c, Vector3(0.15, 0.172, 0.085), 0.036, paint, bas, 3)
		V._sb(b["matte"], c + bas * Vector3(0, 0, -0.036), Vector3(0.138, 0.16, 0.022), 0.01, V.DARK, bas, 2)
		V._sb(b["trim"], c + bas * Vector3(0, 0, -0.045), Vector3(0.122, 0.143, 0.01), 0.004, V.CHROME.lightened(0.3), bas, 1)


# ---------------------------------------------------------------- the bed

# The bed's rolled rails (sides and tailgate, one run round the corners), the black liner inside, its wheel tubs, and the roll bar.
static func _bed(b: Dictionary, paint: Color, ub: float) -> void:
	var c1 := CAB_BACK - GAP * 0.5
	var run := _steps(ub, TAIL + TAIL_R - PI * 0.5 * TAIL_R, 0.3) + _steps(TAIL + TAIL_R - PI * 0.5 * TAIL_R, TAIL + TAIL_R, 0.03).slice(1) + _steps(TAIL + TAIL_R, c1, 0.4).slice(1)
	var rows := []
	var lip := []
	for u: float in run:
		var a := wall(Vector2(u, RAIL - 0.09))
		var n := plan_out(u)
		var o := plan(u)
		var mk := func(d: float, y: float) -> Vector3: return Vector3(o.x - n.x * d, y, o.y - n.y * d)
		var c: Vector3 = mk.call(inset(RAIL - 0.09) + 0.004, RAIL)
		var top: Vector3 = mk.call(0.072, RAIL)
		var row := []
		for j in 6:
			var t := j / 5.0
			row.append(a * (1 - t) * (1 - t) + c * 2.0 * t * (1 - t) + top * t * t)
		rows.append(row)
		lip.append([top, mk.call(RAIL_IN - 0.006, RAIL), mk.call(RAIL_IN, RAIL - 0.006), mk.call(RAIL_IN, RAIL - 0.075)])
	_sheet(b["body"], rows, paint, -1.0)
	for i in lip.size() - 1:
		for j in 3:
			var p: Vector3 = lip[i][j]
			var q: Vector3 = lip[i + 1][j]
			var r: Vector3 = lip[i + 1][j + 1]
			var t: Vector3 = lip[i][j + 1]
			var o0 := plan_out(run[i])
			var o1 := plan_out(run[i + 1])
			var n0 := Vector3.UP if j == 0 else (Vector3(-o0.x, 1.0 if j == 1 else 0.0, -o0.y).normalized())
			var n1 := Vector3.UP if j == 0 else (Vector3(-o1.x, 1.0 if j == 1 else 0.0, -o1.y).normalized())
			_both_q(b["body"], p, q, r, t, n0, n1, n1, n0, paint if j < 2 else paint.darkened(0.12))
	# the front of the bed: a wall of its own behind the cab
	var xin := HW - RAIL_IN
	V._bx(b["body"], Vector3(0, (FLOOR + RAIL) * 0.5, c1 - 0.03), Vector3((xin + 0.03) * 2.0, RAIL - FLOOR, 0.06), paint)
	# ---- the liner: floor, walls (from under the rail)
	var st: SurfaceTool = b["tyres"]
	var z0 := TAIL + RAIL_IN
	var z1 := c1 - 0.06
	var yt := RAIL - 0.075
	V._fq(st, Vector3(-xin, FLOOR, z0), Vector3(xin, FLOOR, z0), Vector3(xin, FLOOR, z1), Vector3(-xin, FLOOR, z1), Vector3.UP, LINER)
	for s: float in [-1.0, 1.0]:
		V._fq(st, Vector3(s * xin, FLOOR, z0), Vector3(s * xin, FLOOR, z1), Vector3(s * xin, yt, z1), Vector3(s * xin, yt, z0), Vector3(-s, 0, 0), LINER)
	V._fq(st, Vector3(-xin, FLOOR, z0), Vector3(xin, FLOOR, z0), Vector3(xin, yt, z0), Vector3(-xin, yt, z0), Vector3(0, 0, 1), LINER)
	V._fq(st, Vector3(-xin, FLOOR, z1 - 0.004), Vector3(xin, FLOOR, z1 - 0.004), Vector3(xin, yt, z1 - 0.004), Vector3(-xin, yt, z1 - 0.004), Vector3(0, 0, -1), LINER)
	V._fq(st, Vector3(-xin, yt, z1 - 0.004), Vector3(xin, yt, z1 - 0.004), Vector3(xin, yt, z1), Vector3(-xin, yt, z1), Vector3.UP, LINER)
	var rib := LINER.lightened(0.035)
	var mt: SurfaceTool = b["matte"]
	var wx := TUB_X
	for i in 8:   # (ribs down the floor, between the tubs)
		V._sb(mt, Vector3((i - 3.5) * 0.125, FLOOR + 0.004, (z0 + z1) * 0.5), Vector3(0.055, 0.02, z1 - z0 - 0.1), 0.007, rib, Basis(), 1)
	for z: float in _steps(z0 + 0.28, z1 - 0.2, 0.42):   # (and up the sides and the front)
		if absf(z - AX_R) < 0.72:
			continue
		for s: float in [-1.0, 1.0]:
			V._sb(mt, Vector3(s * (xin - 0.003), (FLOOR + yt) * 0.5, z), Vector3(0.018, yt - FLOOR - 0.06, 0.07), 0.006, rib, Basis(), 1)
	for i in 5:
		V._sb(mt, Vector3((i - 2) * 0.32, (FLOOR + yt) * 0.5, z1 - 0.006), Vector3(0.08, yt - FLOOR - 0.06, 0.018), 0.006, rib, Basis(), 1)
	for y: float in [FLOOR + 0.15, FLOOR + 0.31]:   # (the tailgate's inside: two pressings)
		V._sb(mt, Vector3(0, y, z0 + 0.003), Vector3(xin * 1.6, 0.05, 0.018), 0.006, rib, Basis(), 1)
	# the wheel tubs: half-round humps with a flat inner side
	var R := TUB_R
	var a0 := asin((FLOOR - WR) / R)
	var n := 18
	for k in n:
		var a := lerpf(a0, PI - a0, float(k) / n)
		var a2 := lerpf(a0, PI - a0, float(k + 1) / n)
		var p := Vector2(AX_R + R * cos(a), WR + R * sin(a))
		var q := Vector2(AX_R + R * cos(a2), WR + R * sin(a2))
		var np_ := Vector3(0, sin(a), cos(a))
		var nq := Vector3(0, sin(a2), cos(a2))
		var i0 := Vector2(AX_R + (R - 0.03) * cos(a), maxf(WR + (R - 0.03) * sin(a), FLOOR))
		var i1 := Vector2(AX_R + (R - 0.03) * cos(a2), maxf(WR + (R - 0.03) * sin(a2), FLOOR))
		var e0 := (np_ + Vector3(-1, 0, 0)).normalized()
		var e1 := (nq + Vector3(-1, 0, 0)).normalized()
		_both_q(st, Vector3(wx + 0.03, p.y, p.x), Vector3(xin, p.y, p.x), Vector3(xin, q.y, q.x), Vector3(wx + 0.03, q.y, q.x), np_, np_, nq, nq, LINER)
		_both_q(st, Vector3(wx, i0.y, i0.x), Vector3(wx + 0.03, p.y, p.x), Vector3(wx + 0.03, q.y, q.x), Vector3(wx, i1.y, i1.x), e0, np_, nq, e1, rib)
		var inn := Vector3(-1, 0, 0)
		_both(st, Vector3(wx, FLOOR, AX_R), Vector3(wx, i0.y, i0.x), Vector3(wx, i1.y, i1.x), inn, inn, inn, LINER)
	# the roll bar, standing on the rails
	var rz := -0.585
	var bar := []
	for p: Vector2 in V._round([[Vector2(-0.86, RAIL - 0.02), 0.0], [Vector2(-0.80, 1.91), 0.11], [Vector2(0.80, 1.91), 0.11], [Vector2(0.86, RAIL - 0.02), 0.0]]):
		bar.append(Vector3(p.x, p.y, rz))
	V._tb(b["trim"], bar, 0.036, V.CHROME, 14)


# ---------------------------------------------------------------- nose and tail

# Something swept along the wall's outline: at each u a path of (out from the body, height) points, its first end closed.
static func _sweep(st: SurfaceTool, run: Array, path: Callable, col: Variant, cap := true) -> void:
	var rows := []
	for u: float in run:
		var o := plan(u)
		var n := plan_out(u)
		var row := []
		for q: Vector2 in path.call(u):
			row.append(Vector3(o.x + n.x * q.x, q.y, o.y + n.y * q.x))
		rows.append(row)
	_sheet(st, rows, col)
	if not cap:
		return
	var end: Array = rows[0]
	var mid := Vector3.ZERO
	for p: Vector3 in end:
		mid += p
	mid /= end.size()
	var a := plan(run[1]) - plan(run[0])
	var back := Vector3(-a.x, 0, -a.y).normalized()
	var c: Color = (col as Callable).call(0, 0) if col is Callable else col
	for j in end.size():
		_both(st, mid, end[j], end[(j + 1) % end.size()], back, back, back, c)


static func _nose_parts(b: Dictionary, uf: float, plate: String) -> void:
	var u_in := u_at_x(0.565)                       # the lamps' inner end
	var u_amber := u_at_x(0.745)                    # the clear lens ends here, the amber one goes on round the corner
	# ---- a lamp: a chrome frame all round, the clear lens in front, the amber one round the corner
	var lamp: PackedVector2Array = V._round([[Vector2(u_in, 1.08), 0.035], [Vector2(u_at_x(0.8), 1.03), 0.1], [Vector2(3.035, 0.985), 0.06], [Vector2(2.94, 1.1), 0.07], [Vector2(2.965, 1.195), 0.07],
			[Vector2(u_at_x(0.86), 1.262), 0.12], [Vector2(u_in, 1.262), 0.035]])
	var fine := _steps(2.8, uf, 0.04)
	var finey := _steps(0.95, 1.3, 0.05)
	_pad(b["trim"], _grown(lamp, 0.016), fine, finey, wall, 0.014, V.CHROME.lightened(0.2))
	var cut := func(a: float, c: float) -> PackedVector2Array:
		var got := Geometry2D.intersect_polygons(lamp, V._box2(a, 0.5, c, 1.6))
		return got[0] if not got.is_empty() else PackedVector2Array()
	_lens(b["heads"], cut.call(u_amber + 0.006, uf), lamp, Color.WHITE)
	_lens(b["marks"], cut.call(2.8, u_amber - 0.006), lamp, Color(1.0, 0.42, 0.06))
	# ---- the grille: a dark mouth in a chrome frame, three bars, and the game's own sign on it
	var g0 := u_at_x(0.525)
	var mouth: PackedVector2Array = V._round([[Vector2(g0, 1.262), 0.05], [Vector2(g0, 1.085), 0.06], [Vector2(uf + 0.525, 1.085), 0.06], [Vector2(uf + 0.525, 1.262), 0.05]])
	var frame := _grown(mouth, 0.022)
	_pad(b["trim"], frame, _steps(g0 - 0.1, uf + 0.7, 0.1), [], _front, 0.02, V.CHROME, [1.0])
	_skin(b["matte"], [mouth], _steps(g0, uf + 0.6, 0.1), [], _front, 0.0225, Color(0.035, 0.035, 0.04), [1.0])
	for y: float in [1.128, 1.1735, 1.219]:
		var pts := []
		for u: float in _steps(g0 + 0.012, uf + 0.513, 0.1):
			pts.append(_front(Vector2(u, y)) + _out(_front, Vector2(u, y)) * 0.026)
		V._tb(b["trim"], pts, 0.0085, V.CHROME, 8)
	var hub := _front(Vector2(uf, 1.1735)) + Vector3(0, 0, 0.034)
	V._spin(b["trim"], hub, Vector3(0, 0, 1), [Vector2(0.062, -0.016), Vector2(0.062, 0.0), Vector2(0.054, 0.007), Vector2(0.0, 0.007)], 24, [V.CHROME, V.CHROME, Color(0.09, 0.09, 0.1)])
	var ring := []
	for k in 21:   # (a halo over a pair of horns)
		ring.append(hub + Vector3(cos(TAU * k / 20.0) * 0.025, 0.026 + sin(TAU * k / 20.0) * 0.0095, 0.01))
	V._tb(b["trim"], ring, 0.0036, V.BRASS.lightened(0.2), 6, false)
	for s: float in [-1.0, 1.0]:
		V._tb(b["trim"], [hub + Vector3(s * 0.007, -0.034, 0.009), hub + Vector3(s * 0.027, -0.026, 0.01), hub + Vector3(s * 0.033, -0.009, 0.01), hub + Vector3(s * 0.026, 0.006, 0.01)],
				[0.0075, 0.0068, 0.0048, 0.0012], V.CHROME, 6)
	# ---- the bumper: grey, wrapped round the corners back to the flares, higher in front than at its ends
	var grey := SILVER.darkened(0.06)
	var u0 := AX_F + ARCH + 0.045
	var run := _steps(u0, u_at_x(0.55), 0.045) + _steps(u_at_x(0.55), uf, 0.12).slice(1)
	_sweep(b["trim"], run, func(u: float) -> Array:
		var k := smoothstep(u0, u_at_x(0.8), u)
		var top := lerpf(0.9, 0.992, k)
		var w := lerpf(0.62, 1.08, smoothstep(u0, u_at_x(0.93), u))
		return [Vector2(-0.05, top), Vector2(0.03 * w, top), Vector2(0.06 * w, top - 0.012), Vector2(0.08 * w, top - 0.036), Vector2(0.092 * w, top - 0.09), Vector2(0.094 * w, 0.82), Vector2(0.085 * w, 0.75),
				Vector2(0.062 * w, 0.68), Vector2(0.02 * w, 0.622), Vector2(-0.04, 0.592), Vector2(-0.12, 0.585)], grey)
	# in it: a dark slot either side of the plate
	var bf := func(p: Vector2) -> Vector3:
		var o := plan(p.x)
		var n := plan_out(p.x)
		var k := clampf((0.82 - p.y) / 0.14, 0.0, 1.0)
		return Vector3(o.x + n.x * (0.1015 - 0.034 * k * k), p.y, o.y + n.y * (0.1015 - 0.034 * k * k))
	var s0 := u_at_x(0.46)
	_skin(b["matte"], [V._round([[Vector2(s0, 0.70), 0.02], [Vector2(s0, 0.775), 0.02], [Vector2(uf - 0.27, 0.775), 0.02], [Vector2(uf - 0.27, 0.70), 0.02]])], _steps(s0, uf, 0.08), [0.74], bf, 0.003, V.DARK)
	V._plate(b, Vector3(0, 0.83, NOSE + 0.113), 1.0, plate)


# The front across the middle: u past `u_front()` runs on to the other side.
static func _front(p: Vector2) -> Vector3:
	var uf := u_front()
	if p.x <= uf:
		return wall(p)
	return wall(Vector2(uf * 2.0 - p.x, p.y)) * Vector3(-1, 1, 1)


# A lens: domed a little, higher the further from the lamp's edge.
static func _lens(st: SurfaceTool, part: PackedVector2Array, whole: PackedVector2Array, col: Color) -> void:
	if part.is_empty():
		return
	var dome := func(p: Vector2) -> Vector3:
		var d := 1.0
		for i in whole.size():
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, whole[i], whole[(i + 1) % whole.size()])))
		var k := 1.0 - clampf(d / 0.07, 0.0, 1.0)
		var n := plan_out(p.x)
		return wall(p) + Vector3(n.x, 0, n.y) * (0.016 + 0.016 * sqrt(maxf(1.0 - k * k, 0.0)))
	_skin(st, [part], _steps(2.8, u_front(), 0.025), _steps(0.95, 1.3, 0.025), dome, 0.0, col, [1.0, -1.0], 1.0, 0.006)


static func _tail_parts(b: Dictionary, paint: Color, seam: Color, ub: float, plate: String) -> void:
	# ---- tall lamps round the back corners: dark red, red (this is the part that lights up), white, in a black frame
	var side := TAIL + TAIL_R + 0.012
	var u_x := func(x: float) -> float: return ub + x   # (on the flat back)
	var inner: float = u_x.call(0.775)
	var lamp: PackedVector2Array = V._round([[Vector2(inner, 0.915), 0.02], [Vector2(side, 0.915), 0.02], [Vector2(side, 1.236), 0.02], [Vector2(inner, 1.236), 0.02]])
	var fine := _steps(ub, side + 0.1, 0.022)
	_pad(b["matte"], _grown(lamp, 0.014), fine, [], wall, 0.007, RUBBER)
	for part: Array in [["marks", 1.106, 1.24, Color(0.62, 0.07, 0.05)], ["tails", 1.006, 1.103, Color.WHITE], ["marks", 0.9, 1.003, Color(0.96, 0.96, 0.95)]]:
		var got := Geometry2D.intersect_polygons(lamp, V._box2(ub, part[1], side + 0.1, part[2]))
		if not got.is_empty():
			_pad(b[part[0]], got[0], fine, [], wall, 0.016, part[3])
	# ---- the tailgate: its shut lines, a pressed panel, the handle, the game's letters pressed into it
	var back := func(p: Vector2) -> Vector3: return Vector3(-p.x, p.y, TAIL + inset(p.y))   # (x to the right, seen from behind)
	_seam(b["marks"], [Vector2(-0.735, RAIL - 0.09), Vector2(-0.735, 0.7), Vector2(0.735, 0.7), Vector2(0.735, RAIL - 0.09)], 0.013, back, 0.002, seam, false, [1.0], -1.0)
	_seam(b["marks"], Array(V._rrect(Vector2(0, 1.095), Vector2(1.22, 0.335), 0.045)), 0.011, back, 0.0018, paint.darkened(0.28), true, [1.0], -1.0)
	_skin(b["matte"], [V._rrect(Vector2(0, 1.19), Vector2(0.27, 0.085), 0.025)], [], [1.17, 1.21], back, 0.003, RUBBER, [1.0], -1.0)
	V._sb(b["trim"], Vector3(0, 1.2, TAIL + inset(1.2) - 0.016), Vector3(0.2, 0.036, 0.024), 0.011, V.CHROME)
	V._text(b["marks"], [Vector3(0, 0, TAIL + inset(1.03)), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)], Vector2(0, 1.035), "H & H", 0.1, 0.004, paint.darkened(0.42), 0.0, 1.0)
	# ---- the bumper: grey, a step pad along its top, the plate, a tow ball
	var grey := SILVER.darkened(0.06)
	var end := side - 0.004
	var run := _steps(end, TAIL + TAIL_R - PI * 0.5 * TAIL_R, 0.03) + _steps(TAIL + TAIL_R - PI * 0.5 * TAIL_R, ub, 0.3).slice(1)
	run.reverse()
	var path := func(u: float) -> Array:
		var w := smoothstep(end + 0.01, end - 0.14, u)
		var o := lerpf(0.035, 0.115, w)
		return [Vector2(-0.05, 0.83), Vector2(o - 0.045, 0.83), Vector2(o - 0.018, 0.82), Vector2(o - 0.003, 0.79), Vector2(o, 0.74), Vector2(o, 0.67), Vector2(o - 0.012, 0.62), Vector2(o - 0.04, 0.6), Vector2(-0.08, 0.595)]
	_sweep(b["trim"], run, path, grey, false)
	var tip: Array = path.call(end)   # (the ends, on the flanks)
	var mid := Vector3.ZERO
	var pts := []
	for q: Vector2 in tip:
		pts.append(Vector3(HW + q.x, q.y, end))
		mid += pts[pts.size() - 1] / tip.size()
	for j in pts.size():
		_both(b["trim"], mid, pts[j], pts[(j + 1) % pts.size()], Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), grey)
	V._sb(b["matte"], Vector3(0, 0.832, TAIL - 0.045), Vector3(1.5, 0.012, 0.056), 0.005, V.DARK, Basis(), 1)
	V._plate(b, Vector3(0, 0.72, TAIL - 0.123), -1.0, plate)
	V._tb(b["trim"], [Vector3(0, 0.585, TAIL + 0.1), Vector3(0, 0.585, TAIL - 0.1)], 0.028, V.DARK, 8)


# ---------------------------------------------------------------- flares, step, wheels, the underside

static func _fittings(b: Dictionary, paint: Color) -> void:
	for az: float in [AX_F, AX_R]:
		_flare(b["matte"], az)
		for s: float in [-1.0, 1.0]:
			V.arch_log.append([az, WR, ARCH, s * HW, SILL])
			_wheel(b, Vector3(s * (HW - 0.015 - WW * 0.5), WR, az), s)
	# the silver step between the wheels, on three brackets
	var z0 := AX_R + ARCH + 0.075
	var z1 := AX_F - ARCH - 0.07
	for s: float in [-1.0, 1.0]:
		V._sb(b["trim"], Vector3(s * 1.015, 0.578, (z0 + z1) * 0.5), Vector3(0.175, 0.054, z1 - z0), 0.02, SILVER, Basis(), 2)
		for z: float in _steps(z0 + 0.25, z1 - 0.25, 1.3):
			V._bx(b["matte"], Vector3(s * 0.86, 0.565, z), Vector3(0.24, 0.03, 0.07), V.DARK)
	# the fuel flap, on the right-hand side of the bed
	_seam(b["marks"], Array(V._rrect(Vector2(-0.86, 1.12), Vector2(0.19, 0.19), 0.03)), 0.01, wall, 0.002, paint.darkened(0.62), true, [-1.0])


# A black flare round a wheel arch: a fat half-round lip that follows the panel, also where that turns in toward the nose.
static func _flare(st: SurfaceTool, az: float) -> void:
	var wid := 0.112 if az < 0.0 else 0.106   # (the front one rides on a panel that turns in: kept clear of the opening)
	var proud := 0.075
	var foot := 0.592
	var mid := ARCH - 0.005 + wid * 0.5
	var phi := asin((foot - WR) / mid)
	var n := 24
	var m := 6
	var rows := []
	for k in n + 1:
		var a := lerpf(phi, PI - phi, float(k) / n)
		var dir := Vector2(cos(a), sin(a))
		var row := []
		for j in m + 1:
			var f := PI * j / m
			var p := Vector2(az, WR) + dir * (mid - wid * 0.5 * cos(f))
			var o := plan_out(p.x)
			var h := proud * pow(sin(f), 0.75) if j > 0 and j < m else (-0.03 if j == 0 else -0.012)
			var q := plan(p.x)
			row.append(Vector3(q.x + o.x * (h - 0.012), p.y, q.y + o.y * (h - 0.012)))
		rows.append(row)
	_sheet(st, rows, FLARE)
	for e: int in [0, n]:   # (the two feet)
		var c: Vector3 = (rows[e][0] + rows[e][m]) * 0.5
		for j in m:
			_both(st, c, rows[e][j], rows[e][j + 1], Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, FLARE)


# A wheel: a tyre with real tread blocks, a silver rim with six holes, a hub with six nuts.
static func _wheel(b: Dictionary, c: Vector3, s: float) -> void:
	V.wheel_log.append([c.z, c.y, WR, s])
	var ax := Vector3(s, 0, 0)
	var r := WR - 0.017   # (the tyre without its blocks)
	var n := 36
	var few := 20
	var h := WW * 0.5
	V._spin(b["tyres"], c, ax, [Vector2(0.0, -h * 0.9), Vector2(0.6 * r, -h * 0.9), Vector2(0.86 * r, -h), Vector2(0.955 * r, -h * 0.93), Vector2(r, -h * 0.74), Vector2(r, h * 0.74), Vector2(0.955 * r, h * 0.93),
			Vector2(0.86 * r, h), Vector2(0.72 * r, h * 0.99), Vector2(0.645 * r, h * 0.93)], n, TYRE, true)
	# the tread: two staggered rows down the middle, a row over each shoulder
	var blocks := 26
	var edge := 38
	for k in edge:
		for e: float in [-1.0, 1.0]:
			_shoulder(b["matte"], c, ax, TAU * (k + (0.5 if e < 0.0 else 0.0)) / edge, e, h, r, PI / edge * 0.66)
	for k in blocks:
		var a := TAU * k / blocks
		for row: Array in [[-0.27, 0.36, 0.0, 0.66], [0.27, 0.36, 0.5, 0.66]]:
			_block(b["matte"], c, ax, a + TAU * float(row[2]) / blocks, h * float(row[0]), h * float(row[1]), r - 0.004, WR, PI / blocks * float(row[3]))
	# the rim: a rounded lip, a dish with the holes in it, a raised centre
	var rim := V.GREY.lightened(0.2)
	var e := h * 0.96
	var lip := 0.318
	V._spin(b["tyres"], c, ax, [Vector2(lip, e - 0.012), Vector2(lip - 0.006, e + 0.006), Vector2(lip - 0.018, e + 0.008), Vector2(lip - 0.03, e - 0.004), Vector2(lip - 0.042, e - 0.045), Vector2(lip - 0.058, e - 0.056)], n,
			[rim, rim.lightened(0.15), rim.lightened(0.1), rim.darkened(0.12), rim.darkened(0.2)], true)
	V._spin(b["tyres"], c, ax, [Vector2(lip - 0.058, e - 0.056), Vector2(0.15, e - 0.03)], n, rim.darkened(0.03))
	V._spin(b["tyres"], c, ax, [Vector2(0.15, e - 0.03), Vector2(0.138, e - 0.012), Vector2(0.128, e - 0.008), Vector2(0.074, e - 0.012), Vector2(0.07, e + 0.02), Vector2(0.058, e + 0.032), Vector2(0.0, e + 0.034)], few,
			[rim.darkened(0.15), rim.lightened(0.05), rim.darkened(0.06), rim.darkened(0.1), rim.lightened(0.1), rim])
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0 + PI / 6.0
		var d := Vector3(0, sin(a), cos(a))
		var lift := lerpf(e - 0.056, e - 0.03, (lip - 0.058 - 0.203) / (lip - 0.058 - 0.15))
		V._spin(b["matte"], c + ax * (lift + 0.0015) + d * 0.203, ax, [Vector2(0.04, 0.0025), Vector2(0.034, 0.0025)], 14, rim.darkened(0.28))
		V._spin(b["matte"], c + ax * (lift + 0.0005) + d * 0.203, ax, [Vector2(0.034, 0.0025), Vector2(0.0, 0.0025)], 14, Color(0.035, 0.035, 0.04))
		var a2 := TAU * k / 6.0 + PI / 6.0
		var d2 := Vector3(0, sin(a2), cos(a2))
		V._spin(b["trim"], c + ax * (e - 0.012) + d2 * 0.1, ax, [Vector2(0.0135, 0.0), Vector2(0.0135, 0.016), Vector2(0.0, 0.021)], 6, V.CHROME)


# A tread block: at angle a round the axle, x along it, from the tyre at r0 up to r1; half as long as `half`, tapered.
static func _block(st: SurfaceTool, c: Vector3, ax: Vector3, a: float, x: float, w: float, r0: float, r1: float, half: float) -> void:
	var at := func(ang: float, xx: float, r: float) -> Vector3: return c + ax * xx + Vector3(0, sin(ang), cos(ang)) * r
	var hw := w * 0.5
	var skew := 0.22 * half * signf(x)
	var top := [at.call(a - half * 0.86 + skew, x - hw * 0.92, r1), at.call(a + half * 0.86 + skew, x - hw * 0.92, r1), at.call(a + half * 0.86 - skew, x + hw * 0.92, r1), at.call(a - half * 0.86 - skew, x + hw * 0.92, r1)]
	var low := [at.call(a - half + skew, x - hw, r0), at.call(a + half + skew, x - hw, r0), at.call(a + half - skew, x + hw, r0), at.call(a - half - skew, x + hw, r0)]
	_lump(st, top, low, Vector3(0, sin(a), cos(a)))


# A shoulder block: over the tyre's edge and a little way down its side.
static func _shoulder(st: SurfaceTool, c: Vector3, ax: Vector3, a: float, e: float, h: float, r: float, half: float) -> void:
	var prof := [[h * 0.54, r - 0.004, WR], [h * 0.8, r - 0.006, WR - 0.002], [h * 0.985, 0.905 * r, 0.915 * r]]
	var outs := [Vector2(0, 1), Vector2(0.55, 0.83), Vector2(1, 0.2)]
	var push := [0.0, 0.002, 0.006]
	var l := []
	var rr := []
	var l0 := []
	var r0 := []
	for i in 3:
		var x: float = prof[i][0]
		for sd: float in [-1.0, 1.0]:
			var ang := a + half * sd
			var d := Vector3(0, sin(ang), cos(ang))
			(l if sd < 0.0 else rr).append(c + ax * e * (x + push[i]) + d * float(prof[i][2]))
			(l0 if sd < 0.0 else r0).append(c + ax * e * x * 0.985 + d * float(prof[i][1]))
	var up := Vector3(0, sin(a), cos(a))
	for i in 2:
		var n0: Vector3 = ax * e * (outs[i] as Vector2).x + up * (outs[i] as Vector2).y
		var n1: Vector3 = ax * e * (outs[i + 1] as Vector2).x + up * (outs[i + 1] as Vector2).y
		V._q(st, l[i], rr[i], rr[i + 1], l[i + 1], n0, n0, n1, n1, TYRE.lightened(0.05))
		var t := Vector3(0, cos(a), -sin(a))
		V._fq(st, l[i], l[i + 1], l0[i + 1], l0[i], -t, TYRE.darkened(0.25))
		V._fq(st, rr[i], rr[i + 1], r0[i + 1], r0[i], t, TYRE.darkened(0.25))
	V._fq(st, l[0], rr[0], r0[0], l0[0], -ax * e, TYRE.darkened(0.25))


static func _lump(st: SurfaceTool, top: Array, low: Array, up: Vector3) -> void:
	V._fq(st, top[0], top[1], top[2], top[3], up, TYRE.lightened(0.05))
	var mid: Vector3 = (top[0] + top[1] + top[2] + top[3]) * 0.25
	for i in 4:
		var j := (i + 1) % 4
		var n: Vector3 = ((top[i] + top[j]) * 0.5 - mid)
		n = (n - up * n.dot(up)).normalized()
		V._fq(st, top[i], top[j], low[j], low[i], n, TYRE.darkened(0.25))


# Under the body: a floor, two frame rails, axles, the shaft between them, the exhaust.
static func _under(b: Dictionary) -> void:
	var y := SILL + 0.004
	var w := HW - 0.03
	for z: Array in [[AX_F + ARCH - 0.01, NOSE - 0.12, 0.8], [AX_R + ARCH - 0.01, AX_F - ARCH + 0.01, w], [TAIL + 0.03, AX_R - ARCH + 0.01, w - 0.05]]:
		V._fq(b["body"], Vector3(-z[2], y, z[0]), Vector3(z[2], y, z[0]), Vector3(z[2], y, z[1]), Vector3(-z[2], y, z[1]), Vector3.DOWN, V.UNDER)
	for az: float in [AX_F, AX_R]:   # (between the wheel wells)
		var x := HW - V.WELL_DEPTH + 0.01
		V._fq(b["body"], Vector3(-x, y, az - ARCH), Vector3(x, y, az - ARCH), Vector3(x, y, az + ARCH), Vector3(-x, y, az + ARCH), Vector3.DOWN, V.UNDER)
	for s: float in [-1.0, 1.0]:
		V._bx(b["matte"], Vector3(s * 0.42, 0.55, 0.0), Vector3(0.09, 0.13, 5.7), V.UNDER)
	V._bx(b["matte"], Vector3(0, 0.55, 1.1), Vector3(0.75, 0.12, 0.2), V.UNDER)
	V._bx(b["matte"], Vector3(0.0, 0.53, 1.95), Vector3(0.6, 0.18, 0.8), V.UNDER.lightened(0.04))   # the engine's sump guard
	for az: float in [AX_F, AX_R]:
		V._tb(b["matte"], [Vector3(-HW + 0.3, WR, az), Vector3(HW - 0.3, WR, az)], 0.055, V.DARK, 10, false)
		V._sb(b["matte"], Vector3(0.0 if az < 0.0 else 0.16, WR - 0.01, az), Vector3(0.26, 0.24, 0.26), 0.1, V.DARK, Basis(), 2)
	V._tb(b["matte"], [Vector3(0, 0.52, 1.5), Vector3(0, WR, AX_R + 0.1)], 0.04, V.DARK, 10, false)
	V._tb(b["trim"], [Vector3(-0.24, 0.5, 1.0), Vector3(-0.26, 0.49, -1.1), Vector3(-0.62, 0.52, -2.1), Vector3(-0.66, 0.53, TAIL + 0.12), Vector3(-0.66, 0.52, TAIL - 0.08)], 0.032, V.GREY, 10)
	V._sb(b["trim"], Vector3(-0.25, 0.49, -0.2), Vector3(0.2, 0.14, 0.75), 0.06, V.GREY.darkened(0.2), Basis(), 2)


# ---------------------------------------------------------------- what you bump into

const SOLID_WR := 0.49    # (its tyres, a hair smaller, so that they don't stand in the ground)


# The truck as a body feels it (Dec 29): the same surfaces in a few hundred triangles, its sides one flat face from the tail to
# the nose, straight past the wheels. As drawn, crease, arches, tyres and hubs are a row of small edges, and whoever ran along
# it with a shoulder to it was held up at each of them, or for good at a hub (tests/test_run_round.gd).
static func solid() -> PackedVector3Array:
	var out: Array[Vector3] = []
	var ft := 1.45                          # (from here on the side ends in the bonnet's rolled edge, before it in the cab)
	var uf := u_front()
	var ub := u_back()
	var c := TAIL + TAIL_R
	var front := [CAB_BACK, 0.5, ft, 2.05, NOSE_AT]
	for x: float in [0.95, 0.92, 0.85, 0.68, 0.36]:
		front.append(u_at_x(x))
	front.append(uf)
	var back := [ub, c - PI * 0.5 * TAIL_R, c - PI / 3.0 * TAIL_R, c - PI / 6.0 * TAIL_R, c, -1.5, CAB_BACK]
	# the sides, and the floor under it all
	var rows := []
	var under := []
	for u: float in front:
		var top := fender_top(u) if u >= ft else BELT
		rows.append([_felt(u, SILL, 0.0), _felt(u, CREASE, 0.0), _felt(u, 1.13, inset(1.13)), _felt(u, top, inset(top))])
		under.append([_felt(u, SILL, 0.0), _felt(u, SILL, 0.0) * Vector3(0, 1, 1)])
	_felt_sheet(out, rows)
	_felt_sheet(out, under)
	rows = []
	under = []
	for u: float in back:
		rows.append([_felt(u, SILL, 0.0), _felt(u, CREASE, 0.0), _felt(u, 1.13, inset(1.13)), _felt(u, RAIL - 0.05, inset(RAIL - 0.05)), _felt(u, RAIL, 0.055),
				_felt(u, RAIL, RAIL_IN), _felt(u, FLOOR, RAIL_IN)])
		under.append([_felt(u, SILL, 0.0), _felt(u, SILL, 0.0) * Vector3(0, 1, 1)])
	_felt_sheet(out, rows)
	_felt_sheet(out, under)
	# the bonnet, over its rolled edge
	rows = []
	for u: float in front:
		if u < ft:
			continue
		var r := _roll(u)
		var a := _felt(u, fender_top(u), inset(fender_top(u)))
		var n := plan_out(u)
		var e := Vector2(maxf(a.x - n.x * r.x, 0.0), a.z - n.y * r.x)
		var top := hood(e)
		var mid := a * 0.25 + Vector3(a.x, hood_y(a.x, a.z), a.z) * 0.5 + top * 0.25
		rows.append([a, mid, top, hood(Vector2(e.x * 0.5, e.y)), hood(Vector2(0.0, e.y))])
	_felt_sheet(out, rows)
	# the cab: windscreen, roof and back, rolled at the edge, and the sides under it
	rows = []
	var side := PackedVector2Array([Vector2(CAB_BACK, BELT), Vector2(0.5, BELT), Vector2(ft, fender_top(ft))])
	for e: Array in _fewer_rows(_cab_edge(), 0.009):
		var a := wall(e[0])
		var x := (e[1] as Vector3).x - float(e[3])
		rows.append([a, a * 0.25 + (e[1] as Vector3) * 0.5 + cab_at(x, e[2]) * 0.25, cab_at(x, e[2]), cab_at(x * 0.5, e[2]), cab_at(0.0, e[2])])
		if (e[0] as Vector2).y > BELT + 0.01 and (e[0] as Vector2).x > CAB_BACK + 0.001:
			side.append(e[0])
	_felt_sheet(out, rows)
	var idx := Geometry2D.triangulate_polygon(side)
	for t in range(0, idx.size() - 2, 3):
		_felt_tri(out, wall(side[idx[t]]), wall(side[idx[t + 1]]), wall(side[idx[t + 2]]))
	# the bed: its floor, the wall behind the cab, the wheel tubs
	var xin := HW - RAIL_IN
	var z0 := TAIL + RAIL_IN
	var z1 := CAB_BACK - GAP * 0.5 - 0.06
	_felt_sheet(out, [[Vector3(xin, FLOOR, z0), Vector3(0, FLOOR, z0)], [Vector3(xin, FLOOR, z1), Vector3(0, FLOOR, z1)], [Vector3(xin, RAIL, z1), Vector3(0, RAIL, z1)],
			[Vector3(xin, RAIL, CAB_BACK), Vector3(0, RAIL, CAB_BACK)]])
	rows = []
	var a0 := asin((FLOOR - WR) / TUB_R)
	for k in 9:
		var a := lerpf(a0, PI - a0, k / 8.0)
		var p := Vector2(AX_R + TUB_R * cos(a), WR + TUB_R * sin(a))
		rows.append([Vector3(xin, p.y, p.x), Vector3(TUB_X, p.y, p.x), Vector3(TUB_X, FLOOR, p.x)])
	_felt_sheet(out, rows)
	# the tyres, as far as they stand out below: level with the sides
	var hang := asin((SILL - WR) / SOLID_WR)
	for az: float in [AX_F, AX_R]:
		rows = []
		for k in 11:
			var a := lerpf(hang, -PI - hang, k / 10.0)
			var p := Vector2(az + SOLID_WR * cos(a), WR + SOLID_WR * sin(a))
			var mid := Vector2(az, SILL)
			var x1 := HW - 0.004
			rows.append([Vector3(x1, mid.y, mid.x), Vector3(x1, p.y, p.x), Vector3(x1 - WW, p.y, p.x), Vector3(x1 - WW, mid.y, mid.x)])
		_felt_sheet(out, rows)
	return PackedVector3Array(out)


# A point of the side at height y, `d` in from the outline.
static func _felt(u: float, y: float, d: float) -> Vector3:
	var o := plan(u)
	var n := plan_out(u)
	return Vector3(maxf(o.x - n.x * d, 0.0), y, o.y - n.y * d)


static func _felt_tri(out: Array[Vector3], a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).length() < 0.00002:
		return
	for s: float in [1.0, -1.0]:
		for p: Vector3 in [a, b, c]:
			out.append(p * Vector3(s, 1, 1))


static func _felt_sheet(out: Array[Vector3], rows: Array) -> void:
	for i in rows.size() - 1:
		for j in (rows[i] as Array).size() - 1:
			_felt_tri(out, rows[i][j], rows[i + 1][j], rows[i + 1][j + 1])
			_felt_tri(out, rows[i][j], rows[i + 1][j + 1], rows[i][j + 1])


# Only the rows of `_cab_edge()` whose middle point the line between its neighbours would miss by more than `by`.
static func _fewer_rows(all: Array, by: float) -> Array:
	if all.size() < 3:
		return all
	var a: Vector2 = all[0][2]
	var b: Vector2 = all[all.size() - 1][2]
	var most := 0.0
	var at := 0
	for i in range(1, all.size() - 1):
		var d := Geometry2D.get_closest_point_to_segment(all[i][2], a, b).distance_to(all[i][2])
		if d > most:
			most = d
			at = i
	if most <= by:
		return [all[0], all[all.size() - 1]]
	return _fewer_rows(all.slice(0, at + 1), by) + _fewer_rows(all.slice(at), by).slice(1)
