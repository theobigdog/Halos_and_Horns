# The switches, hooks and cabin logs at close-up finish (Dec 23). power_triggers.gd, hooks.gd and log_cabin.gd keep the kinds,
# the sizes, the pivots, the travel and the collision; the shapes and surfaces come from here.
#
# Everything has its normals written, none worked out: a flat face stays dead flat up to its bevel (smoothing across the bevel
# is what made the old ones look like pillows). A Bag holds one material's corners; _press() makes nearly every shape: an
# outline pushed up through a profile. What a corner carries for the "sw_" surfaces (fine_shaders.gd modes 85 to 89):
#   COLOR   as seen; its alpha 1 on a face, 0 on an arris that gets rubbed (bare metal, pale stone)
#   UV      x how much dirt lies there (0..1)
#   UV2     y the piece's own number (0..1), so no two match; x the way its grain runs, for wood
# The "x_" surfaces are fine_kit.gd's. No random generator: _h() gives each number its own.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")

const MODES := {"sw_stone": 85, "sw_tread": 86, "sw_paint": 87, "sw_bronze": 88, "sw_wood": 89}

const STEEL := Color(0.74, 0.755, 0.78, 0.1)
const STEEL_D := Color(0.46, 0.475, 0.5, 0.2)
const BLACK := Color(0.085, 0.085, 0.095, 0.3)

# The way a thing made lying face up is stood against a wall: its up is +z, its -z is up.
const WALL := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))

static var _mats := {}


static func owns(bucket: String) -> bool:
	return bucket.begins_with("sw_") or bucket.begins_with("x_")


static func material(bucket: String) -> Material:
	if not bucket.begins_with("sw_"):
		return FK.material(bucket)
	if not _mats.has(bucket):
		var m := ShaderMaterial.new()
		m.shader = FK.shader(MODES[bucket])
		m.set_shader_parameter("mode", MODES[bucket])
		_mats[bucket] = m
	return _mats[bucket]


static func _h(i: float, s := 0.0) -> float:   # (a number 0..1 of its own for each i)
	return fposmod(sin(i * 127.1 + s * 311.7 + 1.3) * 43758.5453, 1.0)


# ---------------------------------------------------------------- the bag

# One material's triangles. A corner is [place, normal, colour, uv].
class Bag:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	var grain := 0.0   # (sw_wood: which way its grain runs, an angle from x toward y)

	func tri(xf: Transform3D, a: Array, b: Array, d: Array, seed := 0.0) -> void:
		var pa: Vector3 = a[0]
		var pb: Vector3 = b[0]
		var pd: Vector3 = d[0]
		var cr := (pb - pa).cross(pd - pa)
		if cr.length_squared() < 1e-16:
			return
		var na: Vector3 = a[1]
		var nb: Vector3 = b[1]
		var nd: Vector3 = d[1]
		var two := b
		var three := d
		if cr.dot(na + nb + nd) > 0.0:   # (Godot's front faces wind clockwise seen from the front)
			two = d
			three = b
			var t := pb
			pb = pd
			pd = t
			t = nb
			nb = nd
			nd = t
		var turn := xf.basis
		var tag := Vector2(grain, seed)
		v.append(xf * pa)
		v.append(xf * pb)
		v.append(xf * pd)
		n.append((turn * na).normalized())
		n.append((turn * nb).normalized())
		n.append((turn * nd).normalized())
		c.append(a[2])
		c.append(two[2])
		c.append(three[2])
		u.append(a[3])
		u.append(two[3])
		u.append(three[3])
		w.append(tag)
		w.append(tag)
		w.append(tag)

	func quad(xf: Transform3D, a: Array, b: Array, d: Array, e: Array, seed := 0.0) -> void:
		tri(xf, a, b, d, seed)
		tri(xf, a, d, e, seed)

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = u
		arr[Mesh.ARRAY_TEX_UV2] = w
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.index()
		return st.commit()


static func _b(k: Dictionary, bucket: String) -> Bag:
	if not k.has(bucket):
		k[bucket] = Bag.new()
	return k[bucket]


# A shape of fine_kit.gd's (make(st) at the origin), put into a bag at xf with its normals worked out.
static func _fk(k: Dictionary, bucket: String, xf: Transform3D, make: Callable) -> void:
	var st := FK.begin()
	make.call(st)
	st.generate_normals()
	var arr := st.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] == null:
		return
	var b := _b(k, bucket)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in vs.size():
		b.v.append(xf * vs[i])
		b.n.append((xf.basis * ns[i]).normalized())
	b.c.append_array(arr[Mesh.ARRAY_COLOR])
	b.u.append_array(arr[Mesh.ARRAY_TEX_UV])
	b.w.append_array(arr[Mesh.ARRAY_TEX_UV2])


static func _end(k: Dictionary) -> Array:
	var out := []
	for b: String in k:
		if not (k[b] as Bag).v.is_empty():
			out.append([b, (k[b] as Bag).mesh()])
	return out


# ---------------------------------------------------------------- outlines

# An outline is a closed list of [place (x, z), its way out, how it moves inward for each metre, ...]. A sharp corner is in it
# twice, once with each side's way out.

# Straight sides through pts, each side cut into stretches of about `sub`.
static func _poly(pts: Array, sub := 0.0) -> Array:
	var m := pts.size()
	var area := 0.0
	for i in m:
		area += (pts[i] as Vector2).cross(pts[(i + 1) % m])
	var way := []
	for i in m:
		var t: Vector2 = ((pts[(i + 1) % m] as Vector2) - pts[i]).normalized()
		way.append(Vector2(t.y, -t.x) * signf(area))
	var out := []
	for i in m:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % m]
		var n: Vector2 = way[i]
		var cuts := maxi(1, roundi(a.distance_to(b) / sub)) if sub > 0.0 else 1
		var n0: Vector2 = way[(i - 1 + m) % m]
		var n1: Vector2 = way[(i + 1) % m]
		for j in cuts + 1:
			var mv := n
			if j == 0:
				mv = (n0 + n) / (1.0 + n0.dot(n))
			elif j == cuts:
				mv = (n + n1) / (1.0 + n.dot(n1))
			out.append([a.lerp(b, float(j) / cuts), n, mv])
	return out


static func _rect(w: float, d: float, sub := 0.0) -> Array:
	return _poly([Vector2(-w, -d) * 0.5, Vector2(w, -d) * 0.5, Vector2(w, d) * 0.5, Vector2(-w, d) * 0.5], sub)


# A square (half its width) whose points lie on n even rays from its middle (n a multiple of 8), so a circle's can join them.
static func _ray_square(half: float, n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		var p := d * half / maxf(absf(d.x), absf(d.y))
		var ways := []
		if absf(absf(d.x) - absf(d.y)) < 0.0001:
			ways = [Vector2(signf(d.x), 0), Vector2(0, signf(d.y))]
			if (i / (n / 8)) % 4 == 3:   # (in the order the sides come)
				ways.reverse()
		elif absf(d.x) > absf(d.y):
			ways = [Vector2(signf(d.x), 0)]
		else:
			ways = [Vector2(0, signf(d.y))]
		for q: Vector2 in ways:
			out.append([p, q, p / half])
	return out


static func _circle(r: float, n: int) -> Array:
	var out := []
	for i in n:
		var d := Vector2(cos(TAU * i / n), sin(TAU * i / n))
		out.append([d * r, d, d])
	return out


# A rectangle with round corners (seg steps each).
static func _soft_rect(w: float, d: float, r: float, seg := 4) -> Array:
	var out := []
	for q in 4:
		var s := Vector2(1.0 if q == 0 or q == 3 else -1.0, 1.0 if q < 2 else -1.0)
		var c := Vector2(s.x * (w * 0.5 - r), s.y * (d * 0.5 - r))
		for j in seg + 1:
			var a := PI * 0.5 * (q + float(j) / seg)
			var n := Vector2(cos(a), sin(a))
			out.append([c + n * r, n, n, c, s, r])
	return out


static func _in(e: Array, d: float) -> Vector2:
	if e.size() > 3 and d > e[5]:
		return (e[3] as Vector2) - (e[4] as Vector2) * (d - float(e[5]))
	return (e[0] as Vector2) - (e[2] as Vector2) * d


# Chips for an outline's points: how much deeper or shallower its bevel is at each (the two of a corner alike).
static func _chips(ring: Array, seed: float, rough := 0.35, bites := 0.12) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var last := Vector2(1e9, 0)
	var first: Vector2 = ring[0][0]
	var j := 0
	for e: Array in ring:
		if not (e[0] as Vector2).is_equal_approx(last):
			j += 1
		last = e[0]
		var id := 1 if j > 1 and last.is_equal_approx(first) else j
		var s := 1.0 + rough * (_h(id, seed) * 2.0 - 1.0)
		if _h(id, seed + 0.37) < bites:
			s *= 2.1
		out.append(s)
	return out


# ---------------------------------------------------------------- the press

# An outline pushed up through a profile. A row is [how far in from the outline, height, tilt, alpha, dirt, colour?]: tilt 0 faces
# out sideways, 1 up, 2 inward (0.5 a bevel up from the side). Two rows in one place with different tilts make a crisp edge.
# opt: "seed"; "chips" (_chips; they deepen rows 1 to "last") with "bev" the bevel they stretch and "top" its upper edge;
# "cap" (false leaves the last row open); "foot" (true closes the first one); "metres" (UV runs along and across in metres, for brushed steel).
static func _press(b: Bag, xf: Transform3D, ring: Array, rows: Array, col: Color, opt := {}) -> void:
	var m := ring.size()
	var seed: float = opt.get("seed", 0.1)
	var chips: PackedFloat32Array = opt.get("chips", PackedFloat32Array())
	var bev: float = opt.get("bev", 0.0)
	var top: float = opt.get("top", 0.0)
	var upto: int = opt.get("last", rows.size() - 1)
	var metres: bool = opt.get("metres", false)
	var g := []
	var cc := col
	var run := 0.0
	for r in rows.size():
		var row: Array = rows[r]
		if row.size() > 5:
			cc = row[5]
		if r > 0:
			run += Vector2(row[0], row[1]).distance_to(Vector2(rows[r - 1][0], rows[r - 1][1]))
		var t := float(row[2]) * PI * 0.5
		var line := []
		var along := 0.0
		for i in m + 1:
			var e: Array = ring[i % m]
			var d: float = row[0]
			var y: float = row[1]
			if not chips.is_empty() and r > 0 and r <= upto:
				var s := chips[i % m]
				d += (s - 1.0) * minf(d, bev)
				if upto + 1 < rows.size():   # (a deep chip stops short of the next row that has none)
					d = minf(d, float(rows[upto + 1][0]) - 0.0004)
				y = top - (top - y) * s
			var p := _in(e, d)
			if i > 0:
				along += (ring[(i - 1) % m][0] as Vector2).distance_to(e[0])
			var o: Vector2 = e[1]
			line.append([Vector3(p.x, y, p.y), Vector3(o.x * cos(t), sin(t), o.y * cos(t)), Color(cc.r, cc.g, cc.b, row[3]), Vector2(along, run) if metres else Vector2(row[4], 0.0)])
		g.append(line)
	for r in rows.size() - 1:
		for i in m:
			b.quad(xf, g[r][i], g[r + 1][i], g[r + 1][i + 1], g[r][i + 1], seed)
	if metres:   # (a flat face is brushed straight across, not round its rim)
		var lid := []
		for q: Array in g[g.size() - 1]:
			lid.append([q[0], q[1], q[2], Vector2(q[0].x, q[0].z)])
		g.append(lid)
	if opt.get("cap", true):
		_fill(b, xf, g[g.size() - 1].slice(0, m), seed)
	if opt.get("foot", false):   # (closed underneath too)
		var under := []
		for q: Array in g[0].slice(0, m):
			under.append([Vector3(q[0].x, -q[0].y, -q[0].z), Vector3.UP, q[2], q[3]])
		_fill(b, xf * Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), under, seed)


# A flat face over corners all in one plane.
static func _fill(b: Bag, xf: Transform3D, line: Array, seed: float) -> void:
	var flat := PackedVector2Array()
	var keep := []
	for q: Array in line:
		var p := Vector2(q[0].x, q[0].z)
		if flat.is_empty() or (not flat[flat.size() - 1].is_equal_approx(p) and not flat[0].is_equal_approx(p)):
			flat.append(p)
			keep.append([q[0], Vector3.UP, q[2], q[3]])
	var t := Geometry2D.triangulate_polygon(flat)
	if t.is_empty():
		push_error("finish_switches: an outline that crosses itself")
	for i in range(0, t.size(), 3):
		b.tri(xf, keep[t[i]], keep[t[i + 1]], keep[t[i + 2]], seed)


# A dressed block: an outline from y0 to y1, its top arris cut back by `bev`, rubbed and nicked, the wear dying away over `fade`.
static func _block(b: Bag, xf: Transform3D, pts: Array, y0: float, y1: float, bev: float, col: Color, seed: float, sub := 0.07, fade := 0.009, rough := 0.35) -> void:
	var ring := _poly(pts, sub)
	_press(b, xf, ring, [[0.0, y0, 0.0, 1.0, 1.0], [0.0, y1 - bev, 0.0, 0.35, 0.15], [0.0, y1 - bev, 0.5, 0.0, 0.0], [bev, y1, 0.5, 0.0, 0.0], [bev, y1, 1.0, 0.1, 0.0], [bev + fade, y1, 1.0, 1.0, 0.0]],
			col, {"seed": seed, "chips": _chips(ring, seed, rough), "bev": bev, "top": y1})


# A pyramid-headed nail (its square half `r`), standing on y = y0.
static func _clavo(b: Bag, xf: Transform3D, r: float, y0: float, h: float, col: Color) -> void:
	_press(b, xf, _rect(r * 2.0, r * 2.0), [[0.0, y0, 0.0, 0.8, 0.5], [0.0, y0 + h * 0.22, 0.0, 0.3, 0.2], [0.0, y0 + h * 0.22, 0.62, 0.5, 0.1], [r, y0 + h, 0.62, 0.0, 0.0]], col, {"cap": false})


# A domed rivet, n round.
static func _dome(b: Bag, xf: Transform3D, r: float, h: float, col: Color, n := 8) -> void:
	_press(b, xf, _circle(r, n), [[0.0, 0.0, 0.3, 1.0, 0.7], [r * 0.4, h * 0.72, 0.7, 0.35, 0.1], [r * 0.75, h, 0.95, 0.0, 0.0]], col)


static func _at(x: float, y: float, z: float, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn) if turn != 0.0 else Basis(), Vector3(x, y, z))


# ---------------------------------------------------------------- shorter ways to say a shape

const SIDE := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))   # (a sheet standing out from a wall: its thickness runs along x)


# An outline through pts whose slight turns are rounded over and whose sharp ones stay crisp.
static func _outline(pts: Array) -> Array:
	var m := pts.size()
	var area := 0.0
	for i in m:
		area += (pts[i] as Vector2).cross(pts[(i + 1) % m])
	var way := []
	for i in m:
		var t: Vector2 = ((pts[(i + 1) % m] as Vector2) - pts[i]).normalized()
		way.append(Vector2(t.y, -t.x) * signf(area))
	var out := []
	for i in m:
		var n0: Vector2 = way[(i - 1 + m) % m]
		var n1: Vector2 = way[i]
		var mv := (n0 + n1) / maxf(1.0 + n0.dot(n1), 0.2)
		if n0.dot(n1) > 0.8:
			out.append([pts[i], (n0 + n1).normalized(), mv])
		else:
			out.append([pts[i], n0, mv])
			out.append([pts[i], n1, mv])
	return out


# Rows for _press() from a bare profile [[how far in, height, colour?], ...]: gentle turns are rounded over, an edge that stands
# out is cut back by "bev" and rubbed, a corner that lies in gets dirt. "al": one alpha for all of it (steel, plastic).
static func _prof(pts: Array, opt := {}) -> Array:
	var bev: float = opt.get("bev", 0.0009)
	var fade: float = opt.get("fade", 0.005)
	var al: float = opt.get("al", -1.0)
	var m := pts.size()
	var tl := []
	var ln := []
	var dr := []
	for i in m - 1:
		var d := Vector2(float(pts[i + 1][0]) - float(pts[i][0]), float(pts[i + 1][1]) - float(pts[i][1]))
		var t := atan2(d.x, d.y) / (PI * 0.5)
		if i > 0:
			while t - float(tl[i - 1]) > 2.0:
				t -= 4.0
			while t - float(tl[i - 1]) < -2.0:
				t += 4.0
		tl.append(t)
		ln.append(d.length())
		dr.append(d.normalized())
	var rows := []
	var cc = null
	var put := func(p: Vector2, t: float, a: float, dirt: float) -> void:
		var row := [p.x, p.y, t, al if al >= 0.0 else a, dirt]
		if cc != null:
			row.append(cc)
		rows.append(row)
	for i in m:
		var p := Vector2(pts[i][0], pts[i][1])
		var was = cc
		if pts[i].size() > 2 and pts[i][2] != null:
			cc = pts[i][2]
		if i == 0:
			put.call(p, tl[0], 1.0, 0.7)
			continue
		if i == m - 1:
			put.call(p, tl[m - 2], 1.0, 0.0)
			continue
		var t0: float = tl[i - 1]
		var t1: float = tl[i]
		var f0 := minf(fade, float(ln[i - 1]) * 0.48)
		var f1 := minf(fade, float(ln[i]) * 0.48)
		if absf(t1 - t0) < 0.45:
			put.call(p, (t0 + t1) * 0.5, 0.75, 0.0)
		elif t1 > t0:
			var e := minf(bev, minf(float(ln[i - 1]), float(ln[i])) * 0.3)
			var now = cc
			cc = was
			if al < 0.0 and f0 > e * 1.5:
				put.call(p - (dr[i - 1] as Vector2) * f0, t0, 1.0, 0.0)
			put.call(p - (dr[i - 1] as Vector2) * e, t0, 0.25, 0.0)
			if e > 0.0:
				put.call(p - (dr[i - 1] as Vector2) * e, (t0 + t1) * 0.5, 0.0, 0.0)
				cc = now
				put.call(p + (dr[i] as Vector2) * e, (t0 + t1) * 0.5, 0.0, 0.0)
			cc = now
			put.call(p + (dr[i] as Vector2) * e, t1, 0.25, 0.0)
			if al < 0.0 and f1 > e * 1.5:
				put.call(p + (dr[i] as Vector2) * f1, t1, 1.0, 0.0)
		else:
			var now = cc
			cc = was
			if al < 0.0:
				put.call(p - (dr[i - 1] as Vector2) * f0, t0, 1.0, 0.1)
			put.call(p, t0, 1.0, 0.9)
			cc = now
			put.call(p, t1, 1.0, 0.9)
			if al < 0.0:
				put.call(p + (dr[i] as Vector2) * f1, t1, 1.0, 0.1)
	return rows


# (Closed underneath too, unless it is a ring: a back can be seen in Creative.)
static func _cast(b: Bag, xf: Transform3D, ring: Array, pts: Array, col: Color, opt := {}) -> void:
	var o := opt.duplicate()
	if opt.get("cap", true) and not opt.has("foot"):
		o["foot"] = true
	_press(b, xf, ring, _prof(pts, opt), col, o)


# Turned: pts [[radius, height, colour?], ...] up the outside, n round.
static func _spin(b: Bag, xf: Transform3D, pts: Array, n: int, col: Color, opt := {}) -> void:
	var big := 0.0
	for p: Array in pts:
		big = maxf(big, p[0])
	var q := []
	for p: Array in pts:
		q.append([big - float(p[0])] + p.slice(1))
	var o := opt.duplicate()
	if opt.get("cap", true) and not opt.has("foot") and float(pts[0][0]) > 0.0001:
		o["foot"] = true
	if float(pts[pts.size() - 1][0]) < 0.0001:
		o["cap"] = false
	_press(b, xf, _circle(big, n), _prof(q, opt), col, o)


# Something made along y, stood at `at` with its y along `axis`.
static func _axis(at: Vector3, axis: Vector3) -> Transform3D:
	var y := axis.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)


# A round bar along pts, radii a number or one for each. opt: "closed"; "side" (a loop's own axis); "ends" [start, end]: 0 open,
# 1 cut flat, 2 domed; "uv" 0 plain, 1 metres along and round (steel), 2 rope; "alpha" one for each; "seed"
static func _round(b: Bag, xf: Transform3D, pts: Array, radii, n: int, col: Color, opt := {}) -> void:
	var m := pts.size()
	var closed: bool = opt.get("closed", false)
	var sd: Vector3 = opt.get("side", Vector3.RIGHT)
	var ends: Array = opt.get("ends", [0, 0])
	var uv: int = opt.get("uv", 0)
	var seed: float = opt.get("seed", 0.1)
	var alpha: Array = opt.get("alpha", [])
	var rows := []   # (place, along it, sideways, up, radius, how the normal leans, alpha, metres)
	var run := 0.0
	for q in (m + 1 if closed else m):
		var i := q % m
		var p0: Vector3 = pts[(i - 1 + m) % m] if closed else pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[(i + 1) % m] if closed else pts[mini(i + 1, m - 1)]
		var t := (p1 - p0).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.01:
			sd = t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.RIGHT)
		sd = sd.normalized()
		var r: float = radii[i] if radii is Array else radii
		var lean := 0.0
		if radii is Array and not closed:
			lean = (float(radii[mini(i + 1, m - 1)]) - float(radii[maxi(i - 1, 0)])) / maxf(p0.distance_to(p1), 0.0001)
		if q > 0:
			run += (pts[i] as Vector3).distance_to(pts[(i - 1 + m) % m])
		rows.append([pts[i], t, sd, t.cross(sd), r, lean, alpha[i] if not alpha.is_empty() else col.a, run])
	if not closed:
		for e in 2:
			var row: Array = rows[0] if e == 0 else rows[rows.size() - 1]
			var out: Vector3 = row[1] * (-1.0 if e == 0 else 1.0)
			var sgn := -1.0 if e == 0 else 1.0
			var add := []
			if int(ends[e]) == 1:
				var cut: float = float(row[4]) * 0.16
				for z: Array in [[0.0, 0.0, -1.0], [cut, cut, -1.0], [cut, cut, -40.0], [cut, float(row[4]), -40.0]]:
					add.append([row[0] + out * float(z[0]), row[1], row[2], row[3], float(row[4]) - float(z[1]), float(z[2]) * sgn, row[6], row[7]])
			elif int(ends[e]) == 2:
				for g: float in [0.42, 0.75, 1.0]:
					var a := g * PI * 0.5
					add.append([row[0] + out * sin(a) * float(row[4]) * 0.9, row[1], row[2], row[3], float(row[4]) * cos(a), -tan(minf(a, 1.5)) * sgn, row[6], row[7]])
			if e == 0:
				for z: Array in add:
					rows.push_front(z)
			else:
				rows.append_array(add)
	var g := []
	for row: Array in rows:
		var line := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			var d: Vector3 = row[2] * cos(a) + row[3] * sin(a)
			var w := Vector2.ZERO
			if uv == 1:
				w = Vector2(row[7], float(row[4]) * TAU * j / n)
			elif uv == 2:
				w = Vector2(float(j) / n, row[7])
			line.append([row[0] + d * float(row[4]), (d - row[1] * float(row[5])).normalized(), Color(col.r, col.g, col.b, row[6]), w])
		g.append(line)
	for i in g.size() - 1:
		for j in n:
			b.quad(xf, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], seed)


# A forged bar of square or flat section along pts: half its width and depth (one, or one for each), turned about itself by
# twist (one for each), its arrises cut by bev and rubbed.
static func _forge(b: Bag, xf: Transform3D, pts: Array, half, bev: float, col: Color, opt := {}) -> void:
	var m := pts.size()
	var twist: Array = opt.get("twist", [])
	var sd: Vector3 = opt.get("side", Vector3.RIGHT)
	var seed: float = opt.get("seed", 0.1)
	var rub: float = opt.get("rub", 0.0)   # (an arris's alpha)
	var secs := []
	for i in m:
		var t := ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		sd = (sd - t * sd.dot(t)).normalized()
		var x := sd
		var y := t.cross(sd)
		if not twist.is_empty():
			var a: float = twist[i]
			x = sd * cos(a) + t.cross(sd) * sin(a)
			y = t.cross(x)
		var h: Vector2 = half[i] if half is Array else half
		var e := minf(bev, minf(h.x, h.y) * 0.6)
		var c := []   # (place, normal, alpha) in pairs, a face at a time
		for f in 4:
			var u := x if f % 2 == 0 else y
			var v := y if f % 2 == 0 else -x
			var s := 1.0 if f < 2 else -1.0
			u *= s
			v *= s
			var hu := h.x if f % 2 == 0 else h.y
			var hv := h.y if f % 2 == 0 else h.x
			c.append([[pts[i] + u * hu - v * (hv - e), u, 0.35], [pts[i] + u * hu, u, 1.0], [pts[i] + u * hu + v * (hv - e), u, 0.35]])
			c.append([[pts[i] + u * hu + v * (hv - e), (u + v).normalized(), rub], [pts[i] + u * (hu - e) + v * hv, (u + v).normalized(), rub]])
		secs.append([c, t])
	for i in m - 1:
		for f in 8:
			var a: Array = secs[i][0][f]
			var d: Array = secs[i + 1][0][f]
			for j in a.size() - 1:
				var q := []
				for z: Array in [a[j], d[j], d[j + 1], a[j + 1]]:
					q.append([z[0], z[1], Color(col.r, col.g, col.b, z[2]), Vector2.ZERO])
				b.quad(xf, q[0], q[1], q[2], q[3], seed)
	for e in 2:
		var s: Array = secs[0] if e == 0 else secs[m - 1]
		var out: Vector3 = s[1] * (-1.0 if e == 0 else 1.0)
		var mid := [pts[0] if e == 0 else pts[m - 1], out, Color(col.r, col.g, col.b, 0.5), Vector2.ZERO]
		for f in 8:
			var a: Array = s[0][f]
			b.tri(xf, mid, [a[0][0], out, Color(col.r, col.g, col.b, 0.2), Vector2.ZERO], [a[a.size() - 1][0], out, Color(col.r, col.g, col.b, 0.2), Vector2.ZERO], seed)


static func _hexbolt(k: Dictionary, xf: Transform3D, r: float, col := STEEL) -> void:
	var b := _b(k, "x_steel")
	_spin(b, xf, [[r * 1.55, -0.0003], [r * 1.55, r * 0.2], [0.0, r * 0.2]], 14, col.darkened(0.2), {"al": 0.1, "bev": 0.0003, "metres": true})
	var hex := []
	for i in 6:
		hex.append(Vector2(cos(TAU * i / 6.0), sin(TAU * i / 6.0)) * r)
	_cast(b, xf, _poly(hex), [[0.0, r * 0.15], [0.0, r * 0.8], [r * 0.14, r * 0.92], [r * 0.3, r * 0.92]], col, {"al": 0.1, "bev": 0.0, "metres": true})


# Points of an arc in 2D from a0 to a1 (radians).
static func _arc2(c: Vector2, r: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


static func _arc3(c: Vector3, u: Vector3, v: Vector3, r: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		out.append(c + (u * cos(a) + v * sin(a)) * r)
	return out


# A plate w by d whose corners are scooped out, r deep.
static func _scooped(w: float, d: float, r: float) -> Array:
	var pts := []
	for q in 4:
		var s := Vector2(1.0 if q == 0 or q == 3 else -1.0, 1.0 if q < 2 else -1.0)
		var a := [PI * 1.5, PI, PI * 2.0, PI * 1.5][q] as float
		var c := Vector2(s.x * w * 0.5, s.y * d * 0.5)
		var arc := []
		for i in 6:
			var t := float(i) / 5.0 * PI * 0.5
			arc.append(c - Vector2(s.x * sin(t), s.y * cos(t)) * r if q % 2 == 0 else c - Vector2(s.x * cos(t), s.y * sin(t)) * r)
		pts.append_array(arc)
	return _outline(pts)


# An ear a pivot's pin runs through, standing on a face `down` below the pivot: round over the top, thick along x.
static func _ear(b: Bag, at: Vector3, away: Vector3, down: float, foot: float, r: float, thick: float, col: Color, opt := {}) -> void:
	var pts := [Vector2(-down, foot), Vector2(-down, -foot)]
	pts.append_array(_arc2(Vector2.ZERO, r, -PI * 0.42, PI * 0.42, 8))
	_cast(b, Transform3D(Basis(away, Vector3.RIGHT, away.cross(Vector3.RIGHT)), at - Vector3.RIGHT * thick * 0.5), _outline(pts), [[0.004, 0.0], [0.0, 0.0], [0.0, thick], [0.004, thick]], col, opt)


# A board, x0..x1 by y0..y1 against the wall, its front at z: its edges worn, its grain up it (or along x).
static func _board(b: Bag, x0: float, x1: float, y0: float, y1: float, z: float, col: Color, seed: float, along := false) -> void:
	b.grain = 0.0 if along else PI * 0.5
	var ring := _poly([Vector2(x0, -y1), Vector2(x1, -y1), Vector2(x1, -y0), Vector2(x0, -y0)], 0.06)
	_press(b, Transform3D(WALL, Vector3.ZERO), ring, [[0.0, 0.0, 0.0, 1.0, 0.8], [0.0, z - 0.003, 0.0, 0.5, 0.2], [0.0, z - 0.003, 0.5, 0.0, 0.0], [0.003, z, 0.5, 0.0, 0.0], [0.003, z, 1.0, 0.2, 0.0], [0.012, z, 1.0, 1.0, 0.0]],
			col, {"seed": seed, "chips": _chips(ring, seed, 0.45, 0.08), "bev": 0.003, "top": z, "foot": true})
	b.grain = 0.0


# A flat arrowhead (or bar, if tip is 0) of ink on a face.
static func _mark(b: Bag, xf: Transform3D, w: float, h: float, tip: bool, col: Color) -> void:
	var p := [Vector2(-w, h) * 0.5, Vector2(w, h) * 0.5, Vector2(0.0, -h * 0.5)] if tip else [Vector2(-w, h) * 0.5, Vector2(w, h) * 0.5, Vector2(w, -h) * 0.5, Vector2(-w, -h) * 0.5]
	var q := []
	for z: Vector2 in p:
		q.append([Vector3(z.x, 0.0, z.y), Vector3.UP, col, Vector2.ZERO])
	b.tri(xf, q[0], q[1], q[2])
	if q.size() > 3:
		b.tri(xf, q[0], q[2], q[3])


static func _ink(on: Color) -> Color:
	return Color(0.08, 0.08, 0.09, 0.4) if on.get_luminance() > 0.35 else Color(0.93, 0.92, 0.88, 0.4)


# A cast housing on a wall or floor (up is out): box, gasket, cover with a rolled edge; its face at `top`, the cover `cov` thick.
static func _housing(fixed: Dictionary, xf: Transform3D, w: float, d: float, r: float, top: float, cov: float, paint: Color, seed: float) -> void:
	var fp := _b(fixed, "sw_paint")
	var g := top - cov
	var ring := _soft_rect(w - 0.008, d - 0.008, r - 0.003, 4)
	_press(fp, xf, ring, [[0.0, 0.0, 0.0, 0.5, 0.8], [0.0, 0.005, 0.0, 1.0, 0.4], [0.0, g - 0.0035, 0.0, 1.0, 0.1], [0.0, g - 0.001, 0.0, 0.2, 0.3], [0.0, g - 0.001, 1.0, 0.2, 0.6], [0.006, g - 0.001, 1.0, 1.0, 1.0]], paint.darkened(0.06), {"seed": seed, "cap": false})
	var back := []
	for e: Array in ring:
		back.append([Vector3(e[0].x, 0.0, e[0].y), Vector3.UP, Color(paint.darkened(0.3), 1.0), Vector2(0.6, 0)])
	_fill(fp, xf * Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), back, seed)
	_press(_b(fixed, "x_plastic"), xf, _soft_rect(w - 0.012, d - 0.012, r - 0.004, 4), [[0.0, g - 0.002, 0.0, 0.2, 0.0], [0.0, g + 0.001, 0.0, 0.2, 0.0]], BLACK, {"cap": false})
	_press(fp, xf, _soft_rect(w, d, r, 5), [[0.009, g, -1.0, 1.0, 1.0], [0.0012, g, -1.0, 0.2, 0.3], [0.0012, g, -0.5, 0.0, 0.0], [0.0, g + 0.0012, -0.5, 0.0, 0.0], [0.0, g + 0.0012, 0.0, 0.1, 0.0],
			[0.0, top - 0.0048, 0.0, 0.15, 0.0], [0.0014, top - 0.0014, 0.5, 0.0, 0.0], [0.0048, top, 1.0, 0.1, 0.0], [0.0105, top, 1.0, 1.0, 0.0]], paint, {"seed": seed + 0.4})


# A moulded grip along y, from y0 up `long`, r round at its fattest, finger ribs round it.
static func _grip(b: Bag, y0: float, long: float, r: float, col: Color, ribs: int) -> void:
	var p := [[0.0, y0], [r * 0.72, y0], [r * 0.95, y0 + r * 0.35], [r, y0 + r * 0.9]]
	var a := y0 + long * 0.3
	var st := long * 0.42 / ribs
	for i in ribs:
		var y := a + st * i
		p.append_array([[r, y], [r * 0.9, y + st * 0.2], [r * 0.9, y + st * 0.42], [r, y + st * 0.62]])
	p.append_array([[r, y0 + long - r * 0.75], [r * 0.93, y0 + long - r * 0.38], [r * 0.7, y0 + long - r * 0.1], [r * 0.36, y0 + long], [0.0, y0 + long]])
	_spin(b, Transform3D(), p, 22, col, {"al": 0.92, "bev": 0.0006})


# ---------------------------------------------------------------- the switches

# The shape of a power_triggers.gd kind (false: no such kind). fixed and move are bags by
# bucket; c its colours: housing, accent, metal, wood, stone, cloth; lk its look (0..3).
static func trigger(k: String, fixed: Dictionary, move: Dictionary, c: Dictionary, lk: int) -> bool:
	var mk := "x_iron" if lk != 1 and lk != 3 else "sw_bronze"
	match k:
		"power_plate_medieval", "power_plate_wall_medieval", "power_plate_ceiling_medieval":
			_plate_old(fixed, move, c, mk)
		"power_button_modern":
			_button_new(fixed, move, c, lk)
		"power_button_medieval":
			_button_old(fixed, move, c, mk)
		"power_button_bell":
			_button_bell(fixed, move, lk)
		"power_plate_modern", "power_plate_wall_modern", "power_plate_ceiling_modern":
			_plate_new(fixed, move, c, lk)
		"power_lever_wall_modern":
			_lever_wall_new(fixed, move, c)
		"power_lever_wall_medieval":
			_lever_wall_old(fixed, move, c, mk)
		"power_lever_floor_modern":
			_lever_floor_new(fixed, move, c)
		"power_lever_floor_medieval":
			_lever_floor_old(fixed, move, c, mk)
		"power_pull_modern":
			_pull_new(fixed, move, c)
		"power_pull_medieval":
			_pull_old(fixed, move, c, mk)
		"power_wheel_modern":
			_wheel_new(fixed, move, c)
		"power_wheel_medieval":
			_wheel_old(fixed, move, c, mk)
		_:
			return false
	return true


# A stone slab carved with a border of nailheads, a pointed star of metal in a round well; it sinks in a kerb of mitred stones.
static func _plate_old(fixed: Dictionary, move: Dictionary, c: Dictionary, mk: String) -> void:
	var stone: Color = c["stone"]
	var metal: Color = c["metal"]
	var O := 0.43
	var I := 0.357
	var fs := _b(fixed, "sw_stone")
	var fm := _b(fixed, mk)
	var earth := stone.darkened(0.55)
	var bed := []
	var foot := []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		bed.append([Vector3(q.x * 0.424, 0.004, q.y * 0.424), Vector3.UP, earth, Vector2(1, 0)])
		foot.append([Vector3(q.x * O, 0.0, q.y * O), Vector3.DOWN, stone.darkened(0.25), Vector2(0.6, 0)])
	fs.quad(Transform3D(), bed[0], bed[1], bed[2], bed[3])
	fs.quad(Transform3D(), foot[0], foot[1], foot[2], foot[3])
	for s in 4:
		var side := Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3.ZERO)
		var j0 := -0.13 + 0.05 * (_h(s, 0.2) - 0.5)
		var j1 := 0.13 + 0.07 * (_h(s, 0.7) - 0.5)
		var g := 0.0016
		var first := [Vector2(-O + g * 1.5, O), Vector2(j0 - g, O), Vector2(j0 - g, I), Vector2(-I + g * 1.5, I)]
		if s == 1:   # (one corner knocked off, long ago)
			first = [Vector2(-O + 0.043, O), Vector2(j0 - g, O), Vector2(j0 - g, I), Vector2(-I + g * 1.5, I), Vector2(-O + 0.031, O - 0.03), Vector2(-O + 0.036, O - 0.011)]
		var three := [first, [Vector2(j0 + g, O), Vector2(j1 - g, O), Vector2(j1 - g, I), Vector2(j0 + g, I)],
				[Vector2(j1 + g, O), Vector2(O - g * 1.5, O), Vector2(I - g * 1.5, I), Vector2(j1 + g, I)]]
		for i in 3:
			var sd := _h(s * 3 + i, 0.5)
			_block(fs, side, three[i], 0.0, 0.0245 + 0.0025 * _h(s * 3 + i, 0.9), 0.0048, stone.darkened(0.1).lerp(stone.lightened(0.06), sd), sd, 0.07, 0.003 if s == 1 and i == 0 else 0.009, 0.1 if s == 1 and i == 0 else 0.35)
		# a butterfly cramp let in across each mitre
		var cr := side * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3((O + I) * 0.5, 0.0, (O + I) * 0.5))
		for e: float in [-1.0, 1.0]:
			_press(fm, cr * Transform3D(Basis(Vector3.UP, 0.0 if e > 0.0 else PI), Vector3.ZERO), _poly([Vector2(0.0, -0.0045), Vector2(0.027, -0.0105), Vector2(0.027, 0.0105), Vector2(0.0, 0.0045)]),
					[[0.0, 0.018, 0.0, 1.0, 1.0], [0.0, 0.0272, 0.0, 0.4, 0.3], [0.0, 0.0272, 0.5, 0.0, 0.0], [0.0012, 0.0284, 0.5, 0.0, 0.0], [0.0012, 0.0284, 1.0, 0.6, 0.0]], metal)
	# the slab: a rubbed edge, a sunk border, the field round the well
	var ms := _b(move, "sw_stone")
	var N := 32
	var ring := _ray_square(0.35, N)
	_press(ms, Transform3D(), ring, [[0.0, 0.018, 0.0, 1.0, 1.0], [0.0, 0.0415, 0.0, 0.3, 0.1], [0.0, 0.0415, 0.5, 0.0, 0.0], [0.0045, 0.046, 0.5, 0.0, 0.0], [0.0045, 0.046, 1.0, 0.1, 0.0], [0.0115, 0.046, 1.0, 1.0, 0.0],
			[0.0205, 0.046, 1.0, 0.7, 0.0], [0.0245, 0.046, 1.0, 0.1, 0.0], [0.0245, 0.046, 1.5, 0.1, 0.2], [0.0285, 0.042, 1.5, 1.0, 1.0], [0.0285, 0.042, 1.0, 1.0, 1.0], [0.0595, 0.042, 1.0, 1.0, 1.0],
			[0.0595, 0.042, 0.5, 1.0, 1.0], [0.063, 0.0455, 0.5, 0.0, 0.0], [0.063, 0.0455, 1.0, 0.1, 0.0], [0.07, 0.0455, 1.0, 1.0, 0.1]],
			stone, {"seed": 0.31, "chips": _chips(ring, 0.31, 0.4, 0.1), "bev": 0.0045, "top": 0.046, "last": 4, "cap": false})
	var up := Vector3.UP
	for i in N:   # (from the square to the well's rim)
		var q := []
		for z: Array in [[i, 0.28, true], [i, 0.2285, false], [i + 1, 0.2285, false], [i + 1, 0.28, true]]:
			var a := TAU * int(z[0]) / N
			var d := Vector2(cos(a), sin(a))
			var p: Vector2 = d * float(z[1]) / (maxf(absf(d.x), absf(d.y)) if z[2] else 1.0)
			q.append([Vector3(p.x, 0.0455, p.y), up, Color(stone, 1.0), Vector2(0.1, 0)])
		ms.quad(Transform3D(), q[0], q[1], q[2], q[3], 0.31)
	_press(ms, Transform3D(), _circle(0.2285, N), [[0.0, 0.0455, 1.0, 1.0, 0.1], [0.006, 0.0455, 1.0, 0.1, 0.0], [0.006, 0.0455, 1.5, 0.0, 0.0], [0.009, 0.0425, 1.5, 0.1, 0.2], [0.009, 0.0425, 2.0, 0.6, 0.4], [0.009, 0.0375, 2.0, 1.0, 1.0],
			[0.009, 0.0375, 1.0, 1.0, 1.0], [0.05, 0.0375, 1.0, 1.0, 0.85], [0.085, 0.0375, 1.0, 1.0, 0.35]], stone.darkened(0.06), {"seed": 0.55})
	# nailheads round the border, one of them knocked flat
	var pitch := 0.612 / 18.0
	for s in 4:
		var side := Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3.ZERO)
		for i in 18:
			var id := s * 18 + i
			var hi := 0.0082 + 0.0012 * (_h(id, 0.3) - 0.5)
			if id == 23 or id == 50:
				hi = 0.0028
			_press(ms, side * _at(-0.306 + pitch * i, 0.0, 0.306), _rect(0.0294, 0.0294), [[0.0, 0.042, 0.66, 1.0, 0.8], [0.0147, 0.042 + hi, 0.66, 0.0, 0.0]],
					stone.lightened(0.05).lerp(stone.darkened(0.06), _h(id, 0.8)), {"seed": _h(id, 0.1), "cap": false})
	# a raised panel in each corner of the field, nailed
	var mm := _b(move, mk)
	for s in 4:
		var side := Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3.ZERO)
		var pan := [Vector2(0.27, 0.27), Vector2(0.27, 0.092)]
		var a0 := asin(0.092 / 0.2385)
		for i in 7:
			var a := lerpf(a0, PI * 0.5 - a0, i / 6.0)
			pan.append(Vector2(cos(a), sin(a)) * 0.2385)
		pan.append(Vector2(0.092, 0.27))
		_block(ms, side, pan, 0.044, 0.0492, 0.0022, stone.lightened(0.03 + 0.05 * _h(s, 0.4)), _h(s, 0.6), 0.0, 0.007, 0.0)
		_clavo(mm, side * _at(0.2275, 0.0, 0.2275, PI * 0.25), 0.0135, 0.0485, 0.0115, metal)
	# the ring in the well, studded
	_press(mm, Transform3D(), _circle(0.2165, N), [[0.0, 0.037, 0.0, 1.0, 1.0], [0.0, 0.0478, 0.0, 0.5, 0.3], [0.0, 0.0478, 0.5, 0.0, 0.0], [0.0026, 0.0504, 0.5, 0.0, 0.0], [0.0026, 0.0504, 1.0, 0.35, 0.0], [0.017, 0.0504, 1.0, 0.8, 0.0], [0.0314, 0.0504, 1.0, 0.35, 0.0],
			[0.0314, 0.0504, 1.5, 0.0, 0.0], [0.034, 0.0478, 1.5, 0.0, 0.2], [0.034, 0.0478, 2.0, 0.6, 0.4], [0.034, 0.037, 2.0, 1.0, 1.0]], metal, {"cap": false})
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		_dome(mm, _at(cos(a) * 0.1995, 0.0502, sin(a) * 0.1995), 0.0085, 0.0052, metal.lightened(0.06))
	# the star: eight points, each cut to a ridge
	for i in 8:
		var long := i % 2 == 0
		var t := Transform3D(Basis(Vector3.UP, TAU * i / 8.0), Vector3.ZERO)
		var r1 := 0.066 if long else 0.054
		var wd := 0.0245 if long else 0.018
		var tip := 0.174 if long else 0.128
		var yr := 0.0508 if long else 0.0482
		var pt := [Vector3(0.012, yr, 0), Vector3(r1, yr, 0), Vector3(tip, 0.0383, 0)]
		for sz: float in [-1.0, 1.0]:
			var e := Vector3(r1, 0.0368, wd * sz)
			var e0 := Vector3(0.012, 0.0368, 0.006 * sz)
			for f: Array in [[pt[0], pt[1], e], [pt[0], e, e0], [pt[1], pt[2], e]]:
				var n: Vector3 = ((f[1] as Vector3) - f[0]).cross((f[2] as Vector3) - f[0]).normalized()
				n *= signf(n.y)
				var q := []
				for p: Vector3 in f:
					var low := p.y < 0.0375
					q.append([p, n, Color(metal.lightened(0.05 if sz > 0.0 else 0.0), 1.0 if low else 0.0), Vector2(0.8 if low else 0.0, 0)])
				mm.tri(t, q[0], q[1], q[2], 0.2 + 0.1 * i)
	_press(mm, Transform3D(), _circle(0.03, 16), [[0.0, 0.04, 0.0, 1.0, 1.0], [0.0, 0.0512, 0.0, 0.4, 0.2], [0.0, 0.0512, 0.5, 0.0, 0.0], [0.0022, 0.0534, 0.5, 0.0, 0.0], [0.0022, 0.0534, 1.0, 0.6, 0.0], [0.0085, 0.0534, 1.0, 1.0, 0.7],
			[0.0085, 0.0534, 0.25, 1.0, 0.6], [0.0125, 0.0575, 0.6, 0.4, 0.0], [0.02, 0.0602, 0.85, 0.05, 0.0]], metal)


# A push-button station: a cast box and its cover, a gasket between, four socket screws, a legend round a turned bezel, and a
# glossy mushroom head with a dish for the palm.
static func _button_new(fixed: Dictionary, move: Dictionary, c: Dictionary, lk: int) -> void:
	var paint: Color = c["housing"]
	var to := Transform3D(WALL, Vector3(0.0, 0.06, 0.0))
	var fp := _b(fixed, "sw_paint")
	# the box on the wall, its foot open to the wall
	_press(fp, to, _soft_rect(0.112, 0.112, 0.011, 4), [[0.0, 0.0, 0.0, 0.5, 0.8], [0.0, 0.006, 0.0, 1.0, 0.4], [0.0, 0.031, 0.0, 1.0, 0.1], [0.0, 0.0335, 0.0, 0.2, 0.3], [0.0, 0.0335, 1.0, 0.2, 0.6], [0.006, 0.0335, 1.0, 1.0, 1.0]], paint.darkened(0.06), {"seed": 0.2, "cap": false})
	var back := []
	for e: Array in _soft_rect(0.112, 0.112, 0.011, 4):
		back.append([Vector3(e[0].x, 0.0, e[0].y), Vector3.UP, Color(paint.darkened(0.3), 1.0), Vector2(0.6, 0)])
	_fill(fp, to * Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), back, 0.2)
	_press(_b(fixed, "x_plastic"), to, _soft_rect(0.108, 0.108, 0.01, 4), [[0.0, 0.032, 0.0, 0.2, 0.0], [0.0, 0.0385, 0.0, 0.2, 0.0]], BLACK, {"cap": false})
	# the cover: its lower lip turned under, its edge rolled
	_press(fp, to, _soft_rect(0.12, 0.12, 0.0135, 5), [[0.009, 0.037, -1.0, 1.0, 1.0], [0.0012, 0.037, -1.0, 0.2, 0.3], [0.0012, 0.037, -0.5, 0.0, 0.0], [0.0, 0.0382, -0.5, 0.0, 0.0], [0.0, 0.0382, 0.0, 0.1, 0.0], [0.0, 0.0425, 0.0, 1.0, 0.0], [0.0, 0.051, 0.0, 1.0, 0.0],
			[0.0, 0.0552, 0.0, 0.15, 0.0], [0.0014, 0.0586, 0.5, 0.0, 0.0], [0.0048, 0.06, 1.0, 0.1, 0.0], [0.0105, 0.06, 1.0, 1.0, 0.0]], paint, {"seed": 0.7})
	# the legend: a black ring, words and arrows raised on it
	var ink := Color(paint.lightened(0.05), 0.4) if lk == 0 else Color(0.93, 0.92, 0.88, 0.4)
	var pl := _b(fixed, "x_plastic")
	_press(pl, to, _circle(0.0545, 40), [[0.0, 0.0598, 0.0, 0.45, 0.0], [0.0, 0.0608, 0.0, 0.45, 0.0], [0.0, 0.0608, 0.5, 0.45, 0.0], [0.0005, 0.0613, 0.5, 0.45, 0.0], [0.0005, 0.0613, 1.0, 0.45, 0.0], [0.016, 0.0613, 1.0, 0.45, 0.0]], Color(BLACK, 0.45), {"cap": false})
	_arc_word(pl, to, "PUSH", 0.0472, 0.0084, 0.0619, ink, false)
	for s: float in [-1.0, 0.0, 1.0]:   # (an arrowhead either side and one below, pointing in)
		var q := []
		for p: Vector2 in [Vector2(0.0, 0.0435), Vector2(0.0052, 0.0515), Vector2(-0.0052, 0.0515)]:
			p = p.rotated(s * PI * 0.5)
			q.append([Vector3(p.x, 0.0619, p.y), Vector3.UP, ink, Vector2.ZERO])
		pl.tri(to, q[0], q[1], q[2])
	# the bezel, turned from bar
	_press(_b(fixed, "x_steel"), to, _circle(0.0415, 40), [[0.0, 0.0605, 0.0, 0.1, 0.0], [0.0, 0.0672, 0.0, 0.1, 0.0], [0.0, 0.0672, 0.3, 0.1, 0.0], [0.0012, 0.0702, 0.5, 0.1, 0.0], [0.0034, 0.0718, 0.9, 0.1, 0.0], [0.0034, 0.0718, 1.0, 0.1, 0.0], [0.0066, 0.0718, 1.0, 0.1, 0.0],
			[0.0066, 0.0718, 1.6, 0.1, 0.0], [0.0082, 0.0702, 1.6, 0.1, 0.0], [0.0082, 0.0702, 2.0, 0.2, 0.0, STEEL_D], [0.0082, 0.0612, 2.0, 0.2, 0.0, STEEL_D.darkened(0.6)], [0.0082, 0.0612, 1.0, 0.2, 0.0], [0.024, 0.0612, 1.0, 0.2, 0.0]], STEEL, {"metres": true})
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_socket_screw(fixed, to * _at(s.x * 0.0468, 0.06, s.y * 0.0468, _h(s.x * 3.0 + s.y) * 1.0), 0.0056)
	# the mushroom head (its pivot is on the cover's face)
	var red: Color = Color(c["accent"], 0.92)
	_fk(move, "x_plastic", Transform3D(WALL, Vector3.ZERO), func(st: SurfaceTool) -> void:
		FK.turn(st, [[0.0195, -0.003, Color(0.2, 0.2, 0.21, 0.4)], [0.0195, 0.0135]], 28, 0.1))
	_press(_b(move, "x_plastic"), Transform3D(WALL, Vector3.ZERO), _circle(0.0328, 44), [[0.0145, 0.0132, -1.0, 0.92, 0.0], [0.0024, 0.0142, -0.8, 0.92, 0.0], [0.0004, 0.016, -0.35, 0.92, 0.0], [0.0, 0.0182, 0.0, 0.92, 0.0], [0.0004, 0.0211, 0.16, 0.92, 0.0], [0.0015, 0.0239, 0.36, 0.92, 0.0],
			[0.0033, 0.0265, 0.56, 0.92, 0.0], [0.0056, 0.0285, 0.76, 0.92, 0.0], [0.0084, 0.0297, 0.93, 0.92, 0.0], [0.0084, 0.0297, 1.6, 0.92, 0.0], [0.009, 0.0288, 1.6, 0.92, 0.0], [0.009, 0.0288, 1.0, 0.92, 0.0], [0.0098, 0.0288, 1.0, 0.92, 0.0], [0.0098, 0.0288, 0.4, 0.92, 0.0], [0.0104, 0.0297, 0.4, 0.92, 0.0],
			[0.0104, 0.0297, 0.95, 0.92, 0.0], [0.0124, 0.0298, 1.04, 0.92, 0.0], [0.018, 0.0291, 1.08, 0.92, 0.0], [0.025, 0.0285, 1.04, 0.92, 0.0]], red)


# A cap screw with a hexagon socket, standing on y = 0 of xf.
static func _socket_screw(k: Dictionary, xf: Transform3D, r: float, col := STEEL) -> void:
	var b := _b(k, "x_steel")
	var N := 12
	_press(b, xf, _circle(r, N), [[0.0, -0.0004, 0.0, 0.1, 0.0], [0.0, r * 0.36, 0.0, 0.1, 0.0], [r * 0.12, r * 0.5, 0.6, 0.1, 0.0]], col, {"cap": false, "metres": true})
	var top := r * 0.5
	for i in N:
		var o := []
		var h := []
		for j: int in [i, i + 1]:
			var a := TAU * j / N
			var d := Vector3(cos(a), 0, sin(a))
			o.append([d * r * 0.88 + Vector3.UP * top, Vector3.UP, Color(col, 0.1), Vector2(a * r, 0)])
			h.append(d * r * 0.52 * (1.0 if j % 2 == 0 else 0.866))
		var up0 := [(h[0] as Vector3) + Vector3.UP * top, Vector3.UP, Color(col, 0.1), Vector2(o[0][3].x, r * 0.4)]
		var up1 := [(h[1] as Vector3) + Vector3.UP * top, Vector3.UP, Color(col, 0.1), Vector2(o[1][3].x, r * 0.4)]
		b.quad(xf, o[0], up0, up1, o[1])
		var n: Vector3 = -((h[0] as Vector3) + h[1]).normalized()
		var dk := Color(0.13, 0.13, 0.14, 0.2)
		b.quad(xf, [up0[0], n, dk, Vector2.ZERO], [h[0], n, dk, Vector2.ZERO], [h[1], n, dk, Vector2.ZERO], [up1[0], n, dk, Vector2.ZERO])
		b.tri(xf, [Vector3.UP * 0.0002, Vector3.UP, dk, Vector2.ZERO], [(h[0] as Vector3) + Vector3.UP * 0.0002, Vector3.UP, dk, Vector2.ZERO], [(h[1] as Vector3) + Vector3.UP * 0.0002, Vector3.UP, dk, Vector2.ZERO])

# A tread plate in a painted steel frame striped as a warning, a ribbed rubber pad in its middle.
static func _plate_new(fixed: Dictionary, move: Dictionary, c: Dictionary, _lk: int) -> void:
	var paint: Color = c["housing"]
	var T := Transform3D()
	var fp := _b(fixed, "sw_paint")
	var ring := _rect(0.84, 0.84)
	_press(fp, T, ring, [[0.0, 0.0, 0.0, 0.4, 0.9], [0.0, 0.0055, 0.0, 0.2, 0.3], [0.0, 0.0055, 0.4, 0.0, 0.0], [0.002, 0.0078, 0.4, 0.0, 0.0]], paint, {"cap": false})
	var foot := []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		foot.append([Vector3(q.x * 0.42, 0.0, q.y * 0.42), Vector3.DOWN, Color(paint.darkened(0.12), 0.9), Vector2(0.12, 0)])
	fp.quad(T, foot[0], foot[1], foot[2], foot[3])
	# the ramp round it, each side cut up into stripes
	var ink := Color(0.1, 0.1, 0.11) if paint.get_luminance() > 0.3 else Color(0.9, 0.89, 0.85)
	var run := Vector2(0.044, 0.0144)
	var L := run.length()
	for s in 4:
		var out := Basis(Vector3.UP, PI * 0.5 * s) * Vector3.BACK
		var along := Basis(Vector3.UP, PI * 0.5 * s) * Vector3.RIGHT
		var down := (out * run.x - Vector3.UP * run.y) / L
		var xf := Transform3D(Basis(along, down.cross(along), down), out * 0.418 + Vector3.UP * 0.0078)
		var trap := PackedVector2Array([Vector2(-0.418, 0), Vector2(0.418, 0), Vector2(0.374, -L), Vector2(-0.374, -L)])
		var i := 0
		var x := -0.418 - L
		while x < 0.43:
			var bar := PackedVector2Array([Vector2(x, 0), Vector2(x + 0.038, 0), Vector2(x + 0.038 + L, -L), Vector2(x + L, -L)])
			for cut: PackedVector2Array in Geometry2D.intersect_polygons(trap, bar):
				var line := []
				for p: Vector2 in cut:
					line.append([Vector3(p.x, 0, p.y), Vector3.UP, Color(ink if i % 2 == 0 else paint, 0.72 if absf(p.x) < 0.33 else 0.5), Vector2(0.25 if p.y > -0.01 else 0.05, 0)])
				if line.size() > 2:
					_fill(fp, xf, line, 0.3)
			x += 0.038
			i += 1
	_press(fp, T, ring, [[0.046, 0.0222, 0.5, 0.0, 0.0], [0.0474, 0.0236, 0.5, 0.0, 0.0], [0.0474, 0.0236, 1.0, 0.2, 0.0], [0.051, 0.0236, 1.0, 0.8, 0.0], [0.0546, 0.0236, 1.0, 0.2, 0.0], [0.0546, 0.0236, 1.5, 0.0, 0.0], [0.0558, 0.0224, 1.5, 0.0, 0.2],
			[0.0558, 0.0224, 2.0, 0.6, 0.5], [0.0558, 0.005, 2.0, 1.0, 1.0], [0.0558, 0.005, 1.0, 1.0, 1.0]], paint, {"seed": 0.6})
	# the plate
	var mt := _b(move, "sw_tread")
	_press(mt, T, _soft_rect(0.72, 0.72, 0.014, 3), [[0.0, 0.008, 0.0, 0.3, 1.0], [0.0, 0.0398, 0.0, 0.2, 0.3], [0.0, 0.0398, 0.5, 0.0, 0.0], [0.0022, 0.042, 0.5, 0.0, 0.0], [0.0022, 0.042, 1.0, 0.2, 0.0], [0.013, 0.042, 1.0, 0.45, 0.1], [0.013, 0.042, 1.0, 1.0, 0.25]], Color(0.66, 0.68, 0.71), {"seed": 0.4})
	_press(mt, T, _circle(0.152, 48), [[0.0, 0.0415, 0.0, 0.3, 0.8], [0.0, 0.0424, 0.0, 0.2, 0.3], [0.0, 0.0424, 0.5, 0.0, 0.0], [0.001, 0.0434, 0.5, 0.0, 0.0], [0.001, 0.0434, 1.0, 0.3, 0.0], [0.05, 0.0434, 1.0, 0.4, 0.0]], Color(0.66, 0.68, 0.71), {"cap": false})
	_press(_b(move, "sw_paint"), T, _circle(0.1445, 48), [[0.0, 0.0432, 0.0, 0.4, 0.0], [0.0, 0.0438, 0.0, 0.3, 0.0], [0.0, 0.0438, 1.0, 0.45, 0.0], [0.006, 0.0438, 1.0, 0.75, 0.0], [0.019, 0.0438, 1.0, 0.75, 0.0], [0.025, 0.0438, 1.0, 0.5, 0.0], [0.025, 0.0438, 2.0, 0.4, 0.3], [0.025, 0.0432, 2.0, 0.4, 0.3]], c["accent"], {"seed": 0.2, "cap": false})
	var ribs := [[0.112, 0.043], [0.112, 0.0468], [0.109, 0.0482]]
	for i in 6:
		var r := 0.104 - 0.0135 * i
		ribs.append_array([[r, 0.0482], [r - 0.0018, 0.046], [r - 0.0058, 0.046], [r - 0.0076, 0.0482]])
	ribs.append_array([[0.022, 0.0482], [0.0, 0.0488]])
	_spin(_b(move, "x_plastic"), T, ribs, 40, BLACK, {"al": 0.25, "bev": 0.0})
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		_press(mt, _at(q.x * 0.326, 0.0, q.y * 0.326), _circle(0.0165, 16), [[0.0, 0.0415, 0.3, 0.2, 0.8], [0.0014, 0.0428, 0.6, 0.0, 0.2], [0.0028, 0.0428, 1.0, 0.3, 0.6]], Color(0.66, 0.68, 0.71))
		_socket_screw(move, _at(q.x * 0.326, 0.0426, q.y * 0.326, _h(q.x * 3.0 + q.y) * 1.0), 0.0105)


# A service bell for a counter: a turned wooden foot, the cup hung over it on its stem with a gap to ring in, the button on top.
static func _button_bell(fixed: Dictionary, move: Dictionary, lk: int) -> void:
	var metal: String = ["x_gilt", "x_steel", "x_enamel", "x_iron"][lk]
	var col: Color = [Color(0.93, 0.74, 0.33, 0.12), Color(0.82, 0.82, 0.8, 0.5), Color(0.62, 0.07, 0.06, 1.0), Color(0.15, 0.15, 0.17, 0.5)][lk]
	var foot: Color = [Color(0.36, 0.2, 0.1, 1.0), Color(0.2, 0.13, 0.09, 1.0), Color(0.5, 0.35, 0.2, 1.0), Color(0.42, 0.26, 0.14, 1.0)][lk]
	var brass := Color(0.93, 0.74, 0.33, 0.12)
	_fk(fixed, "x_boards", Transform3D(), func(st: SurfaceTool) -> void:
		FK.turn(st, [[0.0, 0.0, foot], [0.124, 0.0, null, true], [0.124, 0.012, null, true], [0.119, 0.017], [0.114, 0.019, null, true], [0.114, 0.024], [0.108, 0.029], [0.098, 0.031, null, true], [0.0, 0.031]], 40, 0.4))
	_fk(fixed, "x_gilt", Transform3D(), func(st: SurfaceTool) -> void:   # (the plate the works stand on, the stem)
		FK.turn(st, [[0.05, 0.031, brass], [0.05, 0.034], [0.047, 0.036, null, true], [0.012, 0.037, null, true], [0.009, 0.045], [0.009, 0.104]], 24, 0.6))
	_fk(fixed, metal, Transform3D(), func(st: SurfaceTool) -> void:
		var cup := FK.curve([[0.101, 0.042, col], [0.1025, 0.045], [0.0995, 0.052], [0.094, 0.066], [0.081, 0.086], [0.056, 0.104], [0.026, 0.112], [0.0145, 0.1135]], 3)
		FK.turn(st, cup, 44, 0.2)
		FK.turn(st, FK.curve([[0.012, 0.109, col], [0.054, 0.1], [0.078, 0.083], [0.091, 0.064], [0.0965, 0.051], [0.099, 0.043], [0.101, 0.042]], 3), 44, 0.5))
	_fk(fixed, "x_gilt", Transform3D(), func(st: SurfaceTool) -> void:   # (the collar the button slides in)
		FK.turn(st, [[0.019, 0.1115, brass], [0.019, 0.116], [0.0165, 0.119, null, true], [0.009, 0.119]], 24, 0.3))
	_fk(move, "x_gilt", Transform3D(), func(st: SurfaceTool) -> void:
		FK.turn(st, FK.curve([[0.0075, -0.02, brass], [0.0075, 0.02], [0.009, 0.0225], [0.0185, 0.0245], [0.0205, 0.0285], [0.0185, 0.0325], [0.0105, 0.0355], [0.0, 0.0363]], 2), 24, 0.7))


# A block of dressed stone let into the wall, a border of nailheads and a moulding round a square stone button with an iron flower.
static func _button_old(fixed: Dictionary, move: Dictionary, c: Dictionary, mk: String) -> void:
	var stone: Color = c["stone"]
	var metal: Color = c["metal"]
	var to := Transform3D(WALL, Vector3(0.0, 0.12, 0.0))
	var fs := _b(fixed, "sw_stone")
	var ring := _rect(0.24, 0.24, 0.03)
	_press(fs, to, ring, [[0.0, 0.0, 0.0, 1.0, 0.9], [0.0, 0.0505, 0.0, 0.35, 0.15], [0.0, 0.0505, 0.5, 0.0, 0.0], [0.0045, 0.055, 0.5, 0.0, 0.0], [0.0045, 0.055, 1.0, 0.1, 0.0], [0.0115, 0.055, 1.0, 1.0, 0.0]],
			stone, {"seed": 0.42, "chips": _chips(ring, 0.42, 0.45, 0.12), "bev": 0.0045, "top": 0.055, "last": 4, "cap": false, "foot": true})
	var sq := _rect(0.24, 0.24)
	_press(fs, to, sq, [[0.0115, 0.055, 1.0, 1.0, 0.0], [0.0205, 0.055, 1.0, 0.8, 0.0], [0.0235, 0.055, 1.0, 0.1, 0.0], [0.0235, 0.055, 1.5, 0.1, 0.2], [0.0265, 0.052, 1.5, 1.0, 1.0], [0.0265, 0.052, 1.0, 1.0, 1.0], [0.041, 0.052, 1.0, 1.0, 1.0], [0.041, 0.052, 0.0, 1.0, 0.9],
			[0.041, 0.0585, 0.0, 0.2, 0.1], [0.041, 0.0585, 0.5, 0.0, 0.0], [0.0426, 0.0601, 0.5, 0.0, 0.0], [0.0426, 0.0601, 1.0, 0.2, 0.2], [0.0455, 0.0601, 1.0, 1.0, 0.9], [0.0455, 0.0601, 0.15, 1.0, 0.8], [0.0462, 0.0648, 0.2, 0.6, 0.0], [0.0482, 0.0678, 0.6, 0.1, 0.0], [0.0515, 0.069, 1.0, 0.0, 0.0],
			[0.0548, 0.0678, 1.4, 0.1, 0.0], [0.0568, 0.0648, 1.8, 0.6, 0.1], [0.0575, 0.06, 1.9, 1.0, 0.4], [0.0575, 0.06, 1.0, 1.0, 0.8], [0.0622, 0.06, 1.0, 0.2, 0.2], [0.0622, 0.06, 2.0, 0.2, 0.4], [0.0622, 0.03, 2.0, 1.0, 1.0], [0.0622, 0.03, 1.0, 1.0, 1.0]], stone, {"seed": 0.42})
	var pitch := 0.0145
	for s in 4:
		var side := to * Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3.ZERO)
		for i in 12:
			var id := s * 12 + i
			var hi := 0.0066 + 0.0011 * (_h(id, 0.3) - 0.5)
			if id == 17:
				hi = 0.0024
			_press(fs, side * _at((i - 6) * pitch, 0.0, 0.08625), _rect(0.0126, 0.0126), [[0.0, 0.052, 0.55, 1.0, 0.8], [0.0063, 0.052 + hi, 0.55, 0.0, 0.0]], stone.lightened(0.05).lerp(stone.darkened(0.06), _h(id, 0.8)), {"seed": _h(id, 0.1), "cap": false})
	var ms := _b(move, "sw_stone")
	var mt := Transform3D(WALL, Vector3.ZERO)
	var pale := stone.lightened(0.07)
	var br := _rect(0.111, 0.111, 0.022)
	_press(ms, mt, br, [[0.0, -0.012, 0.0, 1.0, 1.0], [0.0, 0.0265, 0.0, 0.35, 0.1], [0.0, 0.0265, 0.5, 0.0, 0.0], [0.0035, 0.03, 0.5, 0.0, 0.0], [0.0035, 0.03, 1.0, 0.1, 0.0], [0.008, 0.03, 1.0, 0.8, 0.0]], pale, {"seed": 0.77, "chips": _chips(br, 0.77, 0.4, 0.1), "bev": 0.0035, "top": 0.03, "last": 4, "cap": false})
	_press(ms, mt, _rect(0.111, 0.111), [[0.008, 0.03, 1.0, 0.8, 0.0], [0.0105, 0.03, 1.0, 0.1, 0.0], [0.0105, 0.03, 1.5, 0.0, 0.1], [0.0125, 0.028, 1.5, 0.6, 0.8], [0.0125, 0.028, 1.0, 1.0, 0.9], [0.017, 0.028, 1.0, 1.0, 0.2]], pale, {"seed": 0.77})
	# the flower: a ring, eight petals each folded to a ridge, a boss worn bright by palms
	var mm := _b(move, mk)
	_cast(mm, mt, _circle(0.0405, 32), [[0.0, 0.0275], [0.0, 0.0315], [0.0045, 0.0315], [0.0045, 0.0275]], metal, {"cap": false, "bev": 0.0008, "fade": 0.002})
	for i in 8:
		var t := mt * Transform3D(Basis(Vector3.UP, TAU * i / 8.0), Vector3.ZERO)
		for sz: float in [-1.0, 1.0]:
			for f: Array in [[Vector3(0.006, 0.0322, 0), Vector3(0.024, 0.0332, 0), Vector3(0.022, 0.0283, 0.0078 * sz)], [Vector3(0.006, 0.0322, 0), Vector3(0.022, 0.0283, 0.0078 * sz), Vector3(0.006, 0.0283, 0.003 * sz)], [Vector3(0.024, 0.0332, 0), Vector3(0.0352, 0.0288, 0), Vector3(0.022, 0.0283, 0.0078 * sz)]]:
				var n: Vector3 = ((f[1] as Vector3) - f[0]).cross((f[2] as Vector3) - f[0]).normalized()
				n *= signf(n.y)
				var q := []
				for p: Vector3 in f:
					q.append([p, n, Color(metal.lightened(0.05 if sz > 0.0 else 0.0), 1.0 if p.y < 0.03 else 0.0), Vector2(0.7 if p.y < 0.03 else 0.0, 0)])
				mm.tri(t, q[0], q[1], q[2], 0.1 * i)
	_press(mm, mt, _circle(0.0125, 20), [[0.0, 0.0285, 0.0, 1.0, 0.8], [0.0, 0.0335, 0.0, 0.4, 0.2], [0.0012, 0.0352, 0.35, 0.0, 0.0], [0.0045, 0.0374, 0.7, 0.0, 0.0], [0.0085, 0.0386, 0.9, 0.0, 0.0]], metal.lightened(0.12))


# A switch lever on a cast housing: a slot in a steel bezel, two cheeks and a pin, a turned rod with a moulded grip.
static func _lever_wall_new(fixed: Dictionary, move: Dictionary, c: Dictionary) -> void:
	var paint: Color = c["housing"]
	var to := Transform3D(WALL, Vector3(0.0, 0.18, 0.0))
	_housing(fixed, to, 0.15, 0.34, 0.015, 0.032, 0.014, paint, 0.25)
	var fst := _b(fixed, "x_steel")
	var ink := _ink(paint)
	var pl := _b(fixed, "x_plastic")
	var slot := Transform3D(WALL, Vector3(0.0, 0.15, 0.0))
	_cast(fst, slot, _soft_rect(0.066, 0.214, 0.012), [[0.0, 0.0315], [0.0, 0.0378], [0.0145, 0.0378], [0.0145, 0.0333]], STEEL, {"al": 0.1, "bev": 0.0012, "cap": false, "metres": true})
	_press(pl, slot, _rect(0.04, 0.188), [[0.0, 0.0332, 1.0, 0.1, 0.0]], Color(0.03, 0.03, 0.034, 0.1))
	for x: float in [-0.0095, 0.0095]:   # (rubber lips the rod parts)
		_press(pl, slot * _at(x, 0.0, 0.0), _rect(0.0172, 0.186), [[0.0, 0.033, 0.0, 0.1, 0.0], [0.0, 0.0352, 0.0, 0.1, 0.0], [0.0, 0.0352, 0.9, 0.1, 0.0], [0.006, 0.0358, 1.0, 0.1, 0.0]], BLACK)
	for i in 7:   # (a scale either side; arrows, not words: a lever may stand either way)
		for x: float in [-1.0, 1.0]:
			_mark(pl, slot * _at(x * (0.0445 if i % 3 == 0 else 0.0425), 0.0323, -0.075 + 0.025 * i), 0.012 if i % 3 == 0 else 0.008, 0.0024, false, ink)
	_mark(pl, to * _at(0.0, 0.0323, -0.1075), 0.02, 0.014, true, ink)
	_mark(pl, to * _at(0.0, 0.0323, 0.1485) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), 0.02, 0.014, true, ink)
	var pv := Vector3(0.0, 0.18, 0.056)
	for x: float in [-1.0, 1.0]:
		_ear(fst, pv + Vector3(x * 0.03, 0, 0), Vector3.BACK, 0.0235, 0.03, 0.0165, 0.0095, STEEL, {"al": 0.1, "bev": 0.001, "metres": true, "foot": true})
		_hexbolt(fixed, _axis(pv + Vector3(x * 0.0347, 0, 0), Vector3(x, 0, 0)), 0.0075)
	_spin(fst, Transform3D(WALL, Vector3(0.0, 0.315, 0.0)), [[0.0185, 0.0315], [0.0185, 0.0372], [0.0168, 0.0392], [0.0128, 0.0392], [0.0118, 0.0362], [0.0, 0.0358, STEEL_D.darkened(0.4)]], 24, STEEL, {"al": 0.1, "bev": 0.0005, "metres": true})
	for q: Vector2 in [Vector2(-0.058, 0.026), Vector2(0.058, 0.026), Vector2(-0.058, 0.334), Vector2(0.058, 0.334)]:
		_socket_screw(fixed, Transform3D(WALL, Vector3(q.x, q.y, 0.032)) * _at(0, 0, 0, _h(q.x * 30.0 + q.y * 9.0)), 0.0068)
	var ms := _b(move, "x_steel")
	_spin(ms, _axis(Vector3(-0.0242, 0, 0), Vector3.RIGHT), [[0.0, 0.0], [0.0142, 0.0], [0.0142, 0.0484], [0.0, 0.0484]], 24, STEEL, {"al": 0.1, "bev": 0.0012, "metres": true})
	_round(ms, Transform3D(), [Vector3(0, 0.008, 0), Vector3(0, 0.122, 0)], 0.0082, 16, STEEL, {"uv": 1})
	_spin(ms, Transform3D(), [[0.0082, 0.0145], [0.0115, 0.017], [0.0115, 0.0235], [0.0082, 0.0245]], 16, STEEL_D, {"al": 0.1, "bev": 0.0004, "cap": false, "metres": true})
	_spin(ms, Transform3D(), [[0.0082, 0.1085], [0.0128, 0.1085], [0.0128, 0.1205], [0.0, 0.1205]], 20, STEEL, {"al": 0.2, "bev": 0.0008, "metres": true})
	_grip(_b(move, "x_plastic"), 0.12, 0.09, 0.0172, c["accent"], 5)


# The same on a floor stand: a base plate bolted down, a cast box, a gate in its top, a tall rod with a gaiter at its foot.
static func _lever_floor_new(fixed: Dictionary, move: Dictionary, c: Dictionary) -> void:
	var paint: Color = c["housing"]
	var fp := _b(fixed, "sw_paint")
	var fst := _b(fixed, "x_steel")
	var pl := _b(fixed, "x_plastic")
	var ink := _ink(paint)
	_cast(fp, Transform3D(), _soft_rect(0.36, 0.28, 0.016), [[0.0, 0.0], [0.0, 0.018], [0.03, 0.018]], Color(0.25, 0.265, 0.285), {"bev": 0.0018, "fade": 0.007, "seed": 0.8, "foot": true})
	for q: Vector2 in [Vector2(-0.155, -0.115), Vector2(0.155, -0.115), Vector2(-0.155, 0.115), Vector2(0.155, 0.115)]:
		_hexbolt(fixed, _at(q.x, 0.018, q.y, _h(q.x * 20.0 + q.y * 7.0)), 0.0085)
	_cast(fp, Transform3D(), _soft_rect(0.28, 0.22, 0.02, 5), [[0.0, 0.0175], [0.0, 0.027], [0.0055, 0.027], [0.0125, 0.119], [0.0148, 0.1275], [0.0195, 0.1332], [0.0265, 0.135], [0.06, 0.135]], paint, {"bev": 0.0014, "fade": 0.006, "seed": 0.15})
	var gate := _at(0.0, 0.0, 0.0)
	_cast(fst, gate, _soft_rect(0.074, 0.19, 0.012), [[0.0, 0.1345], [0.0, 0.145], [0.017, 0.145], [0.017, 0.1372]], STEEL, {"al": 0.1, "bev": 0.0014, "cap": false, "metres": true})
	_press(pl, gate, _rect(0.042, 0.158), [[0.0, 0.137, 1.0, 0.1, 0.0]], Color(0.03, 0.03, 0.034, 0.1))
	for x: float in [-1.0, 1.0]:
		_press(pl, _at(x * 0.0105, 0.0, 0.0), _rect(0.019, 0.156), [[0.0, 0.1365, 0.0, 0.1, 0.0], [0.0, 0.1405, 0.0, 0.1, 0.0], [0.0, 0.1405, 0.9, 0.1, 0.0], [0.006, 0.1412, 1.0, 0.1, 0.0]], BLACK)
		for z: float in [-1.0, 1.0]:
			_socket_screw(fixed, _at(x * 0.0285, 0.145, z * 0.0865, _h(x + z * 3.0)), 0.0046)
			_mark(pl, _at(x * 0.075, 0.1354, z * 0.04) * Transform3D(Basis(Vector3.UP, 0.0 if z < 0.0 else PI), Vector3.ZERO), 0.03, 0.022, true, ink)
			_mark(pl, _at(x * 0.075, 0.1354, z * 0.021), 0.011, 0.016, false, ink)
	# a maker's plate riveted on the front, its lines stamped in
	var lean := 0.0759
	var tag := Transform3D(Basis(Vector3.RIGHT, -lean) * WALL, Vector3(0.0, 0.074, 0.11 - 0.0055 - 0.047 * 0.0759))
	_cast(fst, tag, _soft_rect(0.092, 0.044, 0.004, 3), [[0.0, -0.001], [0.0, 0.0013], [0.004, 0.0013]], STEEL, {"al": 0.05, "bev": 0.0004, "metres": true})
	for i in 4:
		_mark(pl, tag * _at(-0.002 * (i % 2), 0.0015, -0.0125 + 0.008 * i), [0.052, 0.06, 0.046, 0.058][i], 0.0022 if i > 0 else 0.0042, false, Color(0.16, 0.17, 0.19, 0.3))
	for x: float in [-0.041, 0.041]:
		_dome(fst, tag * _at(x, 0.0013, 0.0), 0.0025, 0.0016, STEEL)
	# the lever
	var ms := _b(move, "x_steel")
	_spin(ms, _axis(Vector3(-0.0185, 0, 0), Vector3.RIGHT), [[0.0, 0.0], [0.0165, 0.0], [0.0165, 0.037], [0.0, 0.037]], 24, STEEL_D, {"al": 0.1, "bev": 0.001, "metres": true})
	_round(ms, Transform3D(), [Vector3(0, 0.01, 0), Vector3(0, 0.505, 0)], 0.013, 18, STEEL, {"uv": 1})
	var boot := [[0.0178, 0.0145]]
	for i in 5:
		var r := 0.0192 - 0.0008 * i
		var y := 0.017 + 0.0095 * i
		boot.append_array([[r + 0.0018, y + 0.002], [r + 0.0018, y + 0.0042], [r - 0.0022, y + 0.0074]])
	boot.append_array([[0.0158, 0.0655], [0.0158, 0.0705], [0.0128, 0.0715]])
	_spin(_b(move, "x_plastic"), Transform3D(), boot, 20, BLACK, {"al": 0.2, "bev": 0.0004, "cap": false})
	_spin(ms, Transform3D(), [[0.0128, 0.482], [0.0182, 0.482], [0.0195, 0.4865], [0.0195, 0.4975], [0.0, 0.4975]], 22, STEEL, {"al": 0.2, "bev": 0.0008, "metres": true})
	_grip(_b(move, "x_plastic"), 0.497, 0.193, 0.021, c["accent"], 7)
	_spin(_b(move, "x_plastic"), Transform3D(), [[0.0072, 0.688], [0.0072, 0.6935], [0.0055, 0.695], [0.0, 0.695]], 16, BLACK, {"al": 0.5, "bev": 0.0003})


# A forged lever on oak boards: a scooped plate with a slot, ears and a hammered pin, a flat bar with a twist in it, a turned grip.
static func _lever_wall_old(fixed: Dictionary, move: Dictionary, c: Dictionary, mk: String) -> void:
	var wood: Color = c["wood"]
	var metal: Color = c["metal"]
	var fw := _b(fixed, "sw_wood")
	_board(fw, -0.12, -0.0435, 0.002, 0.418, 0.0385, wood.darkened(0.05), 0.12)
	_board(fw, -0.0418, 0.0398, 0.0, 0.42, 0.04, wood, 0.47)
	_board(fw, 0.0415, 0.12, 0.003, 0.4195, 0.039, wood.lightened(0.04), 0.83)
	var fm := _b(fixed, mk)
	var to := Transform3D(WALL, Vector3(0.0, 0.21, 0.0))
	_cast(fm, to, _scooped(0.12, 0.32, 0.02), [[0.0, 0.038], [0.0, 0.0475], [0.0088, 0.0475]], metal, {"bev": 0.0016, "fade": 0.006, "seed": 0.3})
	_cast(fm, to, _rect(0.04, 0.2), [[0.0, 0.047], [0.0, 0.0508], [0.0045, 0.0508], [0.0045, 0.0478]], metal.lightened(0.04), {"bev": 0.0009, "cap": false, "seed": 0.6})
	_press(_b(fixed, "x_plastic"), to, _rect(0.032, 0.192), [[0.0, 0.0477, 1.0, 0.0, 0.0]], Color(0.025, 0.022, 0.02, 0.0))
	for q: Vector2 in [Vector2(-0.043, 0.09), Vector2(0.043, 0.09), Vector2(-0.043, 0.33), Vector2(0.043, 0.33), Vector2(-0.043, 0.152), Vector2(0.043, 0.152)]:
		_clavo(fm, Transform3D(WALL, Vector3(q.x, q.y, 0.0)) * _at(0, 0, 0, (_h(q.x * 40.0 + q.y * 9.0) - 0.5) * 0.3), 0.0088, 0.0472, 0.0082, metal.lightened(0.1))
	var pv := Vector3(0.0, 0.21, 0.092)
	for x: float in [-1.0, 1.0]:
		_ear(fm, pv + Vector3(x * 0.032, 0, 0), Vector3.BACK, 0.0448, 0.034, 0.02, 0.0115, metal, {"bev": 0.0014, "fade": 0.005, "foot": true})
		_press(fm, _axis(pv + Vector3(x * 0.0375, 0, 0), Vector3(x, 0, 0)), _circle(0.0112, 9), [[0.0, 0.0, 0.2, 1.0, 0.8], [0.0008, 0.0035, 0.35, 0.3, 0.1], [0.005, 0.0062, 0.8, 0.0, 0.0], [0.0085, 0.0068, 1.0, 0.0, 0.0]], metal.lightened(0.05))
	var mm := _b(move, mk)
	_spin(mm, _axis(Vector3(-0.0255, 0, 0), Vector3.RIGHT), [[0.0, 0.0], [0.017, 0.0], [0.017, 0.051], [0.0, 0.051]], 18, metal, {"bev": 0.0014, "fade": 0.004})
	var pts := []
	var half := []
	var tw := []
	for i in 19:
		var y := 0.196 * i / 18.0
		pts.append(Vector3(0, y, 0))
		var mid := smoothstep(0.045, 0.06, y) * (1.0 - smoothstep(0.125, 0.14, y))
		half.append(Vector2(0.0098, 0.0072).lerp(Vector2(0.0068, 0.0068), mid))
		tw.append(PI * 1.5 * clampf((y - 0.055) / 0.075, 0.0, 1.0))
	_forge(mm, Transform3D(), pts, half, 0.0014, metal, {"twist": tw, "side": Vector3.RIGHT})
	_spin(mm, Transform3D(), [[0.0, 0.184], [0.0172, 0.184], [0.0186, 0.187], [0.0186, 0.1965], [0.0165, 0.198]], 18, metal.lightened(0.06), {"bev": 0.0009, "fade": 0.002, "cap": false})
	var mw := _b(move, "sw_wood")
	mw.grain = PI * 0.5
	_spin(mw, Transform3D(), [[0.0165, 0.1965], [0.0178, 0.2], [0.0155, 0.2035], [0.0155, 0.2055], [0.0185, 0.216], [0.0208, 0.232], [0.0212, 0.246], [0.0196, 0.262], [0.0168, 0.2735], [0.0168, 0.2755], [0.0195, 0.2795], [0.0195, 0.2845], [0.0165, 0.2885], [0.006, 0.2905]], 20, wood.lightened(0.14), {"bev": 0.0005, "fade": 0.003, "seed": 0.2, "cap": false})
	mw.grain = 0.0
	_dome(mm, _at(0, 0.2898, 0), 0.0068, 0.0042, metal.lightened(0.08), 9)


# A stone pedestal with a foot and a cap, a scooped plate on it, an ash shaft banded with iron and bound with leather.
static func _lever_floor_old(fixed: Dictionary, move: Dictionary, c: Dictionary, mk: String) -> void:
	var stone: Color = c["stone"]
	var wood: Color = c["wood"]
	var metal: Color = c["metal"]
	var fs := _b(fixed, "sw_stone")
	var T := Transform3D()
	var hw := Vector2(0.21, 0.18)
	_block(fs, T, [Vector2(-hw.x, -hw.y), Vector2(hw.x, -hw.y), Vector2(hw.x, hw.y), Vector2(-hw.x, hw.y)], 0.0, 0.066, 0.0065, stone.darkened(0.04), 0.21, 0.05)
	_cast(fs, T, _rect(0.42, 0.36, 0.09), [[0.012, 0.0655], [0.012, 0.075], [0.03, 0.094], [0.03, 0.228], [0.0245, 0.236], [0.016, 0.2455], [0.0075, 0.2515], [0.0075, 0.2635]], stone, {"bev": 0.0024, "fade": 0.009, "seed": 0.58, "cap": false})
	_block(fs, T, [Vector2(-hw.x, -hw.y), Vector2(hw.x, -hw.y), Vector2(hw.x, hw.y), Vector2(-hw.x, hw.y)], 0.262, 0.32, 0.0062, stone.lightened(0.04), 0.74, 0.05)
	var under := []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		under.append([Vector3(q.x * hw.x, 0.262, q.y * hw.y), Vector3.DOWN, stone.darkened(0.2), Vector2(1, 0)])
	fs.quad(T, under[0], under[1], under[2], under[3])
	# a sunk panel's frame and a raised lozenge on each face of the die
	for s in 4:
		var wide := s % 2 == 0
		var side := Transform3D(Basis(Vector3.UP, PI * 0.5 * s) * WALL, Basis(Vector3.UP, PI * 0.5 * s) * Vector3(0.0, 0.161, 0.15 if wide else 0.18))
		var w := 0.29 if wide else 0.23
		_cast(fs, side, _rect(w, 0.108), [[0.0, -0.001], [0.0, 0.0062], [0.0115, 0.0062], [0.0145, 0.0003]], stone.lightened(0.02), {"bev": 0.0016, "fade": 0.004, "seed": 0.3 + 0.1 * s, "cap": false})
		_cast(fs, side, _poly([Vector2(-0.052, 0), Vector2(0, -0.036), Vector2(0.052, 0), Vector2(0, 0.036)]), [[0.0, -0.001], [0.0, 0.0035], [0.0125, 0.0095], [0.016, 0.0095]], stone.lightened(0.05), {"bev": 0.0014, "fade": 0.004, "seed": 0.7 + 0.05 * s})
	var fm := _b(fixed, mk)
	_cast(fm, T, _scooped(0.14, 0.32, 0.02), [[0.0, 0.319], [0.0, 0.3325], [0.0088, 0.3325]], metal, {"bev": 0.0018, "fade": 0.007, "seed": 0.3})
	_cast(fm, T, _rect(0.056, 0.25), [[0.0, 0.332], [0.0, 0.3362], [0.005, 0.3362], [0.005, 0.3328]], metal.lightened(0.04), {"bev": 0.001, "cap": false, "seed": 0.6})
	_press(_b(fixed, "x_plastic"), T, _rect(0.047, 0.241), [[0.0, 0.3327, 1.0, 0.0, 0.0]], Color(0.025, 0.022, 0.02, 0.0))
	for q: Vector2 in [Vector2(-0.052, -0.115), Vector2(0.052, -0.115), Vector2(-0.052, 0.115), Vector2(0.052, 0.115)]:
		_clavo(fm, _at(q.x, 0.0, q.y, (_h(q.x * 40.0 + q.y * 9.0) - 0.5) * 0.3), 0.0095, 0.3322, 0.009, metal.lightened(0.1))
	var pv := Vector3(0.0, 0.37, 0.0)
	for x: float in [-1.0, 1.0]:
		_ear(fm, pv + Vector3(x * 0.0375, 0, 0), Vector3.UP, 0.0378, 0.037, 0.0215, 0.0135, metal, {"bev": 0.0016, "fade": 0.006, "foot": true})
		_press(fm, _axis(pv + Vector3(x * 0.0438, 0, 0), Vector3(x, 0, 0)), _circle(0.0125, 9), [[0.0, 0.0, 0.2, 1.0, 0.8], [0.0008, 0.0035, 0.35, 0.3, 0.1], [0.0055, 0.0066, 0.8, 0.0, 0.0], [0.0095, 0.0072, 1.0, 0.0, 0.0]], metal.lightened(0.05))
	var mm := _b(move, mk)
	_spin(mm, _axis(Vector3(-0.0302, 0, 0), Vector3.RIGHT), [[0.0, 0.0], [0.0195, 0.0], [0.0195, 0.0604], [0.0, 0.0604]], 18, metal, {"bev": 0.0016, "fade": 0.005})
	_spin(mm, T, [[0.0, 0.004], [0.026, 0.004], [0.0285, 0.012], [0.0285, 0.0225], [0.0268, 0.0245], [0.0268, 0.0715], [0.0292, 0.0735], [0.0292, 0.0865], [0.0275, 0.089], [0.0235, 0.089]], 20, metal, {"bev": 0.001, "fade": 0.004, "cap": false})
	var mw := _b(move, "sw_wood")
	mw.grain = PI * 0.5
	var oct := []
	for i in 8:
		oct.append(Vector2(cos(TAU * (i + 0.5) / 8.0), sin(TAU * (i + 0.5) / 8.0)) * 0.0258)
	_press(mw, T, _poly(oct), [[0.0, 0.086, 0.0, 0.6, 0.6], [0.0, 0.12, 0.0, 0.75, 0.1], [0.0014, 0.42, 0.0, 0.7, 0.0], [0.003, 0.708, 0.0, 0.5, 0.0]], wood.lightened(0.06), {"seed": 0.35, "cap": false})
	mw.grain = 0.0
	_spin(mm, T, [[0.022, 0.316], [0.0272, 0.316], [0.0272, 0.336], [0.022, 0.336]], 20, metal, {"bev": 0.001, "fade": 0.004, "cap": false})
	_dome(mm, _axis(Vector3(0, 0.326, 0.0268), Vector3.BACK), 0.0052, 0.003, metal.lightened(0.1), 8)
	# the leather binding: one strap wound up it, each turn over the last
	var ml := _b(move, "x_leather")
	var hide := Color(0.3, 0.17, 0.09)
	var turns := [[0.0235, 0.4975]]
	for i in 9:
		var y := 0.4985 + 0.0155 * i
		turns.append_array([[0.0262, y], [0.0272, y + 0.004], [0.0258, y + 0.0152]])
	turns.append_array([[0.0262, 0.6385], [0.0235, 0.6395]])
	_spin(ml, T, turns, 20, hide, {"al": 0.6, "bev": 0.0004, "cap": false})
	_spin(mm, T, [[0.022, 0.698], [0.0278, 0.698], [0.0278, 0.71], [0.0262, 0.712], [0.0262, 0.722], [0.0285, 0.727], [0.0285, 0.734], [0.0235, 0.744], [0.0135, 0.7495], [0.0, 0.7505]], 20, metal, {"bev": 0.001, "fade": 0.003})


# A bathroom-style pull: a ceiling rose, a laid cord, a bell and a moulded T to hold.
static func _pull_new(fixed: Dictionary, move: Dictionary, c: Dictionary) -> void:
	var white := Color(0.92, 0.905, 0.87)
	var T := Transform3D()
	var fp := _b(fixed, "x_plastic")
	_spin(fp, T, [[0.0, -0.0225], [0.0135, -0.0225], [0.0135, -0.024], [0.0325, -0.024], [0.0375, -0.0215], [0.0395, -0.0165], [0.0395, -0.0125], [0.0435, -0.0125], [0.0462, -0.0105], [0.0478, -0.006], [0.0478, 0.0]], 36, white, {"al": 0.9, "bev": 0.0005, "cap": false})
	_spin(_b(fixed, "x_steel"), T, [[0.0, -0.0232], [0.0092, -0.0232], [0.0092, -0.0262], [0.0125, -0.0262], [0.0138, -0.024], [0.0138, -0.022]], 24, STEEL, {"al": 0.3, "bev": 0.0004, "cap": false, "metres": true})
	for x: float in [-0.0245, 0.0245]:
		_socket_screw(fixed, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, -0.0238, 0.0)), 0.0036)
	var cord := []
	for i in 12:
		cord.append(Vector3(0, 0.012 - 0.654 * i / 11.0, 0))
	_round(_b(move, "x_rope"), T, cord, 0.0062, 10, Color(0.95, 0.92, 0.85, 0.1), {"uv": 2})
	var ms := _b(move, "x_steel")
	_spin(ms, T, [[0.0, -0.6625], [0.0148, -0.6625], [0.0152, -0.66], [0.0138, -0.652], [0.0102, -0.644], [0.0082, -0.637], [0.0082, -0.6335], [0.0058, -0.6325]], 22, STEEL, {"al": 0.35, "bev": 0.0004, "cap": false, "metres": true})
	var red := Color(c["accent"], 0.92)
	var mp := _b(move, "x_plastic")
	_spin(mp, T, [[0.0, -0.7265], [0.0085, -0.7255], [0.0135, -0.72], [0.0168, -0.7105], [0.0168, -0.7035], [0.0128, -0.69], [0.0112, -0.6745], [0.0118, -0.6605], [0.0, -0.6605]], 22, red, {"al": 0.92, "bev": 0.0006})
	for s: float in [-1.0, 1.0]:
		var p := [[0.0098, 0.006], [0.0104, 0.0145]]
		for i in 3:
			var x := 0.019 + 0.0058 * i
			p.append_array([[0.0128, x], [0.0128, x + 0.0022], [0.0112, x + 0.003], [0.0112, x + 0.0046]])
		p.append_array([[0.0132, 0.0375], [0.0143, 0.043], [0.0143, 0.0485], [0.0128, 0.0528], [0.0085, 0.055], [0.0, 0.0555]])
		_spin(mp, _axis(Vector3(0, -0.7115, 0), Vector3(s, 0, 0)), p, 20, red, {"al": 0.92, "bev": 0.0004})


# A bell pull: an iron rose, a ring, a bar, and a woven band with gold cord down its edges, lozenges worked on it, a tassel.
static func _pull_old(fixed: Dictionary, move: Dictionary, c: Dictionary, mk: String) -> void:
	var metal: Color = c["metal"]
	var cloth: Color = c["cloth"]
	var gold := Color(0.8, 0.64, 0.29)
	var T := Transform3D()
	var fm := _b(fixed, mk)
	_spin(fm, T, [[0.0, -0.0125], [0.013, -0.0125], [0.016, -0.0105], [0.021, -0.0095], [0.036, -0.0095], [0.04, -0.012], [0.0505, -0.012], [0.055, -0.0075], [0.055, 0.0]], 32, metal, {"bev": 0.0008, "fade": 0.004, "cap": false})
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		_dome(fm, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(cos(a) * 0.0285, -0.0093, sin(a) * 0.0285)), 0.0052, 0.0034, metal.lightened(0.1), 8)
	_round(fm, T, _arc3(Vector3(0, -0.0165, 0), Vector3(0, 0, 1), Vector3.UP, 0.0085, -PI * 1.08, PI * 0.08, 10), 0.0032, 8, metal, {"side": Vector3.RIGHT})
	var mm := _b(move, mk)
	var loop := _arc3(Vector3(0, -0.0305, 0), Vector3.RIGHT, Vector3.UP, 0.0165, 0.0, TAU, 20)
	loop.pop_back()
	_round(mm, T, loop, 0.0042, 9, metal, {"closed": true, "side": Vector3.BACK})
	_spin(mm, _axis(Vector3(-0.0575, -0.0575, 0), Vector3.RIGHT), [[0.0, 0.0], [0.0062, 0.0012], [0.0102, 0.0055], [0.0102, 0.0085], [0.0068, 0.0125], [0.0068, 0.014], [0.0094, 0.0155], [0.0094, 0.018], [0.0072, 0.0195], [0.0072, 0.0955], [0.0094, 0.097], [0.0094, 0.0995], [0.0068, 0.101], [0.0068, 0.1025], [0.0102, 0.1065], [0.0102, 0.1095], [0.0062, 0.1138], [0.0, 0.115]], 16, metal, {"bev": 0.0004, "fade": 0.002})
	# the band: over the bar and down, a slow ripple in it
	var mc := _b(move, "x_cloth")
	var hw := 0.0365
	var ht := 0.0058
	var rip := func(y: float) -> float:
		return 0.0028 * sin(y * 15.0 + 0.6) * smoothstep(-0.08, -0.3, y)
	var N := 26
	for f: float in [-1.0, 1.0]:
		var last := []
		for i in N + 1:
			var y := lerpf(-0.0575, -0.892, float(i) / N)
			var z: float = rip.call(y)
			var th := lerpf(0.0098, ht, smoothstep(-0.0575, -0.085, y))
			var dz: float = (float(rip.call(y + 0.004)) - float(rip.call(y - 0.004))) / 0.008
			var n := Vector3(0, -dz * f, f).normalized()
			var line := []
			for j in 3:
				var x := (j - 1) * hw
				line.append([Vector3(x, y, z + f * th), n, Color(cloth, 0.12), Vector2(x, y)])
			if i > 0:
				for j in 2:
					mc.quad(T, last[j], line[j], line[j + 1], last[j + 1], 0.3)
			last = line
	var top := []   # (where it goes over the bar)
	for i in 7:
		var a := PI * i / 6.0
		top.append([Vector3(0, -0.0575 + sin(a) * 0.0098, cos(a) * 0.0098), Vector3(0, sin(a), cos(a)), Color(cloth, 0.12), Vector2(0, 0.0098 * a)])
	for i in 6:
		var q := []
		for z: Array in [[top[i], -hw], [top[i + 1], -hw], [top[i + 1], hw], [top[i], hw]]:
			q.append([(z[0][0] as Vector3) + Vector3(z[1], 0, 0), z[0][1], z[0][2], Vector2(z[1], z[0][3].y)])
		mc.quad(T, q[0], q[1], q[2], q[3], 0.3)
	# gold cord down each edge, and its ends
	var mr := _b(move, "x_rope")
	for x: float in [-1.0, 1.0]:
		var pts := []
		for i in N + 1:
			var y := lerpf(-0.0575, -0.892, float(i) / N)
			pts.append(Vector3(x * hw, y, rip.call(y)))
		_round(mr, T, pts, 0.0066, 9, Color(gold, 0.07), {"uv": 2, "ends": [2, 2]})
	# worked in gold thread, both faces: lozenges with a smaller one inside, a stitch between
	var g := Color(gold.lightened(0.05), 0.5)
	for f: float in [-1.0, 1.0]:
		for i in 9:
			var y0 := -0.128 - 0.0885 * i
			for shape: Array in [[0.0245, 0.0365, 0.0052], [0.0095, 0.0145, 0.0095]]:
				var out := [Vector2(shape[0], 0), Vector2(0, shape[1]), Vector2(-float(shape[0]), 0), Vector2(0, -float(shape[1]))]
				var k: float = 1.0 - float(shape[2]) / float(shape[0])
				for e in 4:
					var q := []
					for p: Vector2 in [out[e], out[(e + 1) % 4], out[(e + 1) % 4] * k, out[e] * k]:
						var y := y0 + p.y
						q.append([Vector3(p.x, y, float(rip.call(y)) + f * (ht + 0.0011)), Vector3(0, 0, f), g, Vector2(p.x, p.y)])
					mc.quad(T, q[0], q[1], q[2], q[3], 0.8)
			if i < 8:
				for p: Vector2 in [Vector2(-0.0135, -0.0443), Vector2(0, -0.0443), Vector2(0.0135, -0.0443)]:
					var q := []
					for d: Vector2 in [Vector2(0.0036, 0), Vector2(0, 0.0046), Vector2(-0.0036, 0), Vector2(0, -0.0046)]:
						var y := y0 + p.y + d.y
						q.append([Vector3(p.x + d.x, y, float(rip.call(y)) + f * (ht + 0.0011)), Vector3(0, 0, f), g, d])
					mc.quad(T, q[0], q[1], q[2], q[3], 0.8)
	# gathered to a knot, and the tassel
	var zt: float = rip.call(-0.892)
	var knot := Transform3D(Basis(), Vector3(0, 0, zt))
	_cast(_b(move, mk), knot * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -0.886, 0)), _soft_rect(0.092, 0.019, 0.006, 3), [[0.0, 0.0], [0.0, 0.012], [0.004, 0.012]], gold, {"bev": 0.0012, "fade": 0.003, "foot": true})
	_spin(mr, knot, [[0.0, -0.936], [0.0125, -0.934], [0.0195, -0.927], [0.0215, -0.918], [0.0195, -0.909], [0.012, -0.902], [0.0085, -0.897]], 18, Color(gold, 0.07), {"al": 0.07, "cap": false})
	var ms := _b(move, "x_straw")
	var rows := [[-0.93, 0.0125], [-0.94, 0.0155], [-0.95, 0.0205], [-0.965, 0.0235], [-0.985, 0.0255], [-0.999, 0.0265]]
	var S := 28
	for i in rows.size() - 1:
		for j in S:
			var q := []
			for z: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * float(z[1] % S) / S
				var fold: float = 1.0 + (0.09 if int(z[1]) % 2 == 0 else -0.05) * clampf(float(z[0]) / 2.0, 0.0, 1.0)
				var r: float = float(rows[z[0]][1]) * fold
				var y: float = rows[z[0]][0]
				if int(z[0]) == rows.size() - 1:
					y += 0.007 * _h(float(z[1] % S), 0.4)
				q.append([Vector3(cos(a) * r, y, sin(a) * r), Vector3(cos(a), 0.12, sin(a)).normalized(), Color(gold.lightened(0.06), 1.0), Vector2(y, 0.16 * float(z[1]) / S)])
			ms.quad(knot, q[0], q[1], q[2], q[3], 0.5)
	_spin(mr, knot, [[0.0118, -0.9425], [0.0168, -0.9405], [0.018, -0.937], [0.0168, -0.9335], [0.0118, -0.9315]], 18, Color(gold.darkened(0.08), 0.05), {"al": 0.05, "cap": false})


# A valve: a bolted flange, a neck and its gland nut, a threaded stem, a cast handwheel with finger scallops.
static func _wheel_new(fixed: Dictionary, move: Dictionary, c: Dictionary) -> void:
	var mid := Vector3(0.0, 0.18, 0.0)
	var to := Transform3D(WALL, mid)
	var grey := Color(0.27, 0.285, 0.305)
	var fp := _b(fixed, "sw_paint")
	_spin(fp, to, [[0.055, 0.0], [0.055, 0.0115], [0.034, 0.0115], [0.0295, 0.0145], [0.0255, 0.0225], [0.024, 0.034], [0.024, 0.047], [0.0285, 0.0505], [0.0285, 0.0575], [0.0, 0.0575]], 32, grey, {"bev": 0.0014, "fade": 0.005, "seed": 0.4})
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		_hexbolt(fixed, to * _at(cos(a) * 0.0435, 0.0115, sin(a) * 0.0435, a), 0.0056)
	var fst := _b(fixed, "x_steel")
	var hex := []
	for i in 6:
		hex.append(Vector2(cos(TAU * i / 6.0 + 0.2), sin(TAU * i / 6.0 + 0.2)) * 0.0215)
	_cast(fst, to, _poly(hex), [[0.0, 0.057], [0.0, 0.0705], [0.0026, 0.0725], [0.006, 0.0725]], STEEL, {"al": 0.1, "bev": 0.0, "metres": true})
	var stem := [[0.0108, 0.072]]
	for i in 7:
		stem.append_array([[0.0108, 0.0735 + 0.0028 * i], [0.0094, 0.0749 + 0.0028 * i]])
	stem.append_array([[0.0108, 0.0945], [0.0, 0.0945]])
	_spin(fst, to, stem, 18, STEEL, {"al": 0.2, "bev": 0.0, "metres": true})
	var red: Color = c["accent"]
	var mp := _b(move, "sw_paint")
	var N := 96
	var rim := []
	var rr := []
	var al := []
	for i in N:
		var a := TAU * i / N
		var w := 1.0 - pow(0.5 + 0.5 * cos(a * 12.0), 3.0) * 2.0   # (twelve finger grips, rounds between)
		rim.append(Vector3(cos(a), sin(a), 0.0) * (0.1342 + 0.0008 * w))
		rr.append(0.0109 + 0.0011 * w)
		al.append(0.62 if w > 0.5 else 0.85)
	_round(mp, Transform3D(), rim, rr, 11, red, {"closed": true, "side": Vector3.BACK, "alpha": al, "seed": 0.3})
	for i in 3:
		var a := TAU * i / 3.0 + PI * 0.5
		var d := Vector3(cos(a), sin(a), 0.0)
		var pts := []
		var h := []
		for j in 8:
			var u := j / 7.0
			pts.append(d * lerpf(0.018, 0.127, u) + Vector3.BACK * 0.004 * sin(u * PI))
			h.append(Vector2(lerpf(0.0112, 0.0074, u) + 0.0042 * pow(absf(u - 0.45) / 0.55, 4.0), lerpf(0.0072, 0.0052, u)))
		_forge(mp, Transform3D(), pts, h, 0.0026, red, {"side": Vector3.BACK.cross(d), "seed": 0.1 * i + 0.2, "rub": 0.4})
	_spin(mp, Transform3D(WALL, Vector3.ZERO), [[0.0, -0.0135], [0.0225, -0.0135], [0.0255, -0.0115], [0.0255, 0.0085], [0.0225, 0.0125], [0.0, 0.0125]], 28, red, {"bev": 0.001, "fade": 0.004, "seed": 0.6})
	var ms := _b(move, "x_steel")
	var out := Transform3D(WALL, Vector3(0, 0, 0.0125))
	_spin(ms, out, [[0.0168, -0.0005], [0.0168, 0.0018], [0.0, 0.0018]], 20, STEEL.darkened(0.15), {"al": 0.1, "bev": 0.0004, "metres": true})
	var nut := []
	for i in 6:
		nut.append(Vector2(cos(TAU * i / 6.0), sin(TAU * i / 6.0)) * 0.0122)
	_cast(ms, out, _poly(nut), [[0.0, 0.0017], [0.0, 0.0078], [0.0015, 0.009], [0.004, 0.009]], STEEL, {"al": 0.1, "bev": 0.0, "metres": true})
	_spin(ms, out, [[0.0066, 0.0085], [0.0066, 0.0112], [0.0054, 0.0122], [0.0, 0.0122]], 14, STEEL_D, {"al": 0.2, "bev": 0.0, "metres": true})


# A ship's wheel on oak boards: iron straps, a rim of six joined pieces with a metal band let in, turned spokes and handles.
static func _wheel_old(fixed: Dictionary, move: Dictionary, c: Dictionary, mk: String) -> void:
	var wood: Color = c["wood"]
	var metal: Color = c["metal"]
	var mid := Vector3(0.0, 0.28, 0.0)
	var fw := _b(fixed, "sw_wood")
	var x := -0.23
	for i in 5:
		var w: float = [0.088, 0.096, 0.09, 0.098, 0.088][i]
		var cut := 0.004 * _h(i, 0.3)
		_board(fw, x + 0.0009, x + w - 0.0009, 0.03 + cut if i != 2 else 0.03, 0.53 - 0.003 * _h(i, 0.7) if i != 1 else 0.53, 0.04 - 0.0018 * _h(i, 0.5), wood.darkened(0.08).lerp(wood.lightened(0.06), _h(i, 0.9)), 0.1 + 0.17 * i)
		x += w
	var fm := _b(fixed, mk)
	for y: float in [0.088, 0.472]:
		_cast(fm, Transform3D(WALL, Vector3(0.0, y, 0.0)), _outline([Vector2(-0.222, 0), Vector2(-0.206, -0.017), Vector2(0.206, -0.017), Vector2(0.222, 0), Vector2(0.206, 0.017), Vector2(-0.206, 0.017)]), [[0.0, 0.037], [0.0, 0.0445], [0.012, 0.0445]], metal, {"bev": 0.0014, "fade": 0.005, "seed": y})
		for j in 5:
			_clavo(fm, Transform3D(WALL, Vector3(-0.186 + 0.093 * j, y, 0.0)) * _at(0, 0, 0, (_h(j, y) - 0.5) * 0.4), 0.008, 0.0442, 0.0075, metal.lightened(0.1))
	var to := Transform3D(WALL, mid)
	_spin(fm, to, [[0.0605, 0.037], [0.0605, 0.0455], [0.045, 0.0455], [0.034, 0.049], [0.024, 0.0515], [0.0205, 0.0535], [0.0205, 0.0575], [0.0, 0.0575]], 32, metal, {"bev": 0.0012, "fade": 0.004})
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		_dome(fm, to * _at(cos(a) * 0.0522, 0.0453, sin(a) * 0.0522), 0.0056, 0.0038, metal.lightened(0.1), 8)
	# the rim, six pieces with the grain along each
	var mw := _b(move, "sw_wood")
	var pale := wood.lightened(0.12)
	var sec := [[0.1645, -0.0112], [0.1645, 0.0085], [0.1675, 0.0118], [0.1765, 0.0128], [0.1845, 0.0128], [0.1925, 0.0118], [0.1955, 0.0085], [0.1955, -0.0085], [0.192, -0.0125], [0.168, -0.0125]]
	var G := 8
	for s in 6:
		var a0 := TAU * (s + 0.5) / 6.0 + 0.0035
		var a1 := TAU * (s + 1.5) / 6.0 - 0.0035
		mw.grain = (a0 + a1) * 0.5 + PI * 0.5
		var tone := pale.darkened(0.05).lerp(pale.lightened(0.05), _h(s, 0.35))
		var m := sec.size()
		for i in m:
			var p0 := Vector2(sec[i][0], sec[i][1])
			var p1 := Vector2(sec[(i + 1) % m][0], sec[(i + 1) % m][1])
			var t := (p1 - p0).normalized()
			var nn := Vector2(-t.y, t.x)
			var rub := 0.35 if p0.distance_to(p1) < 0.006 else 0.9
			for j in G:
				var q := []
				for z: Array in [[p0, j], [p1, j], [p1, j + 1], [p0, j + 1]]:
					var a := lerpf(a0, a1, float(z[1]) / G)
					var d := Vector3(cos(a), sin(a), 0)
					q.append([d * (z[0] as Vector2).x + Vector3.BACK * (z[0] as Vector2).y, (d * nn.x + Vector3.BACK * nn.y).normalized(), Color(tone, rub), Vector2(0.35 if z[1] == 0 or z[1] == G else 0.0, 0)])
				mw.quad(Transform3D(), q[0], q[1], q[2], q[3], _h(s, 0.6))
		for e: float in [a0, a1]:   # (the joint's faces)
			var d := Vector3(cos(e), sin(e), 0)
			var n := Vector3(-d.y, d.x, 0) * (-1.0 if e == a0 else 1.0)
			var line := []
			for p: Array in sec:
				line.append([d * float(p[0]) + Vector3.BACK * float(p[1]), n, Color(tone.darkened(0.4), 1.0), Vector2(1, 0)])
			for i in range(1, m - 1):
				mw.tri(Transform3D(), line[0], line[i], line[i + 1])
	mw.grain = 0.0
	var mm := _b(move, mk)
	var face := Transform3D(WALL, Vector3.ZERO)
	_cast(mm, face, _circle(0.184, 60), [[0.0, 0.0125], [0.0, 0.0142], [0.0072, 0.0142], [0.0072, 0.0125], [0.0, 0.0125]], metal, {"bev": 0.0005, "fade": 0.002, "cap": false})
	for s in 6:
		for e: float in [-0.055, 0.055]:
			var a := TAU * (s + 0.5) / 6.0 + e
			_dome(mm, face * _at(cos(a) * 0.1803, 0.0141, sin(a) * 0.1803), 0.0029, 0.0018, metal.lightened(0.12), 7)
	for s in 6:
		var a := TAU * s / 6.0
		var d := Vector3(cos(a), sin(a), 0.0)
		mw.grain = a
		var sd := _h(s, 0.15)
		_spin(mw, _axis(Vector3.ZERO, d), [[0.0, 0.03], [0.0115, 0.03], [0.0115, 0.05], [0.0142, 0.053], [0.0142, 0.0575], [0.0092, 0.061], [0.0092, 0.063], [0.0118, 0.07], [0.0135, 0.083], [0.0125, 0.1], [0.0098, 0.122], [0.0086, 0.1365], [0.0086, 0.1385], [0.0125, 0.1415], [0.0125, 0.146], [0.01, 0.149], [0.01, 0.167]], 12, pale, {"bev": 0.0, "fade": 0.0, "seed": sd, "cap": false})
		_spin(mw, _axis(Vector3.ZERO, d), [[0.0105, 0.193], [0.0105, 0.1975], [0.0148, 0.2], [0.0148, 0.204], [0.0098, 0.2075], [0.0098, 0.2095], [0.0118, 0.218], [0.0155, 0.232], [0.0188, 0.2455], [0.0188, 0.2535], [0.0155, 0.2625], [0.0085, 0.2685], [0.0, 0.27]], 12, pale.lightened(0.05), {"bev": 0.0, "fade": 0.0, "seed": sd + 0.3})
	mw.grain = 0.0
	# the hub: an iron cap with a six-pointed star cut on it
	_spin(mm, face, [[0.0, -0.0175], [0.041, -0.0175], [0.041, 0.012], [0.0365, 0.0145], [0.0325, 0.0145], [0.0325, 0.0125], [0.0, 0.0125]], 30, metal, {"bev": 0.0012, "fade": 0.004})
	for i in 6:
		var t := face * Transform3D(Basis(Vector3.UP, TAU * i / 6.0), Vector3.ZERO)
		for sz: float in [-1.0, 1.0]:
			for f: Array in [[Vector3(0.0, 0.0185, 0), Vector3(0.0305, 0.0128, 0), Vector3(0.0118, 0.0128, 0.0068 * sz)]]:
				var n: Vector3 = ((f[1] as Vector3) - f[0]).cross((f[2] as Vector3) - f[0]).normalized()
				n *= signf(n.y)
				var q := []
				for p: Vector3 in f:
					q.append([p, n, Color(metal.lightened(0.06 if sz > 0.0 else 0.0), 0.8 if p.y < 0.014 else 0.0), Vector2(0.6 if p.y < 0.014 else 0.0, 0)])
				mm.tri(t, q[0], q[1], q[2], 0.1 * i)
	_dome(mm, face * _at(0, 0.0162, 0), 0.0085, 0.0056, metal.lightened(0.14), 14)


# ---------------------------------------------------------------- letters

# Our own plain stencil hand: strokes in a box 1 high ([its width, strokes]).
const LETTERS := {
	"P": [0.56, [[Vector2(0, 0), Vector2(0, 1)], [Vector2(0.09, 0.95), Vector2(0.36, 0.95), Vector2(0.54, 0.84), Vector2(0.54, 0.6), Vector2(0.36, 0.48), Vector2(0.09, 0.48)]]],
	"U": [0.58, [[Vector2(0, 1), Vector2(0, 0.22), Vector2(0.14, 0.05), Vector2(0.44, 0.05), Vector2(0.58, 0.22), Vector2(0.58, 1)]]],
	"S": [0.56, [[Vector2(0.55, 0.8), Vector2(0.42, 0.95), Vector2(0.13, 0.95), Vector2(0.0, 0.82), Vector2(0.0, 0.66), Vector2(0.13, 0.54), Vector2(0.42, 0.46), Vector2(0.56, 0.34), Vector2(0.56, 0.18), Vector2(0.42, 0.05), Vector2(0.13, 0.05), Vector2(0.0, 0.2)]]],
	"H": [0.58, [[Vector2(0, 0), Vector2(0, 1)], [Vector2(0.58, 0), Vector2(0.58, 1)], [Vector2(0.09, 0.5), Vector2(0.49, 0.5)]]],
}


# A stroke `w` wide along pts, flat, each corner through to(p) -> place, facing `up`.
static func _stroke(b: Bag, xf: Transform3D, pts: Array, w: float, to: Callable, up: Vector3, col: Color) -> void:
	var m := pts.size()
	var l := []
	for i in m:
		var a: Vector2 = ((pts[i] as Vector2) - pts[maxi(i - 1, 0)]).normalized() if i > 0 else ((pts[1] as Vector2) - pts[0]).normalized()
		var d: Vector2 = ((pts[mini(i + 1, m - 1)] as Vector2) - pts[i]).normalized() if i < m - 1 else a
		var n := (a + d).normalized().orthogonal()
		n *= w * 0.5 / maxf(n.dot(a.orthogonal()), 0.5)
		l.append([[to.call((pts[i] as Vector2) + n), up, col, Vector2.ZERO], [to.call((pts[i] as Vector2) - n), up, col, Vector2.ZERO]])
	for i in m - 1:
		b.quad(xf, l[i][0], l[i + 1][0], l[i + 1][1], l[i][1])


# A word round a circle of radius r (its letters `size` high, their middles on it) lying at height y: over the top, or along the foot.
static func _arc_word(b: Bag, xf: Transform3D, word: String, r: float, size: float, y: float, col: Color, foot: bool) -> void:
	var wide := -0.34
	for ch in word:
		wide += float(LETTERS[ch][0]) + 0.34
	var x := -wide * 0.5
	var rr := r + size * 0.5 * (1.0 if foot else -1.0)
	for ch in word:
		var x0 := x
		for s: Array in LETTERS[ch][1]:
			_stroke(b, xf, s, 0.19, func(p: Vector2) -> Vector3:
				var a := (x0 + p.x) * size / r
				var q := rr + p.y * size * (-1.0 if foot else 1.0)
				return Vector3(sin(a) * q, y, cos(a) * q * (1.0 if foot else -1.0)), Vector3.UP, col)
		x += float(LETTERS[ch][0]) + 0.34


# ---------------------------------------------------------------- the cabin logs' wood

# How much bark the drawknife left on each of log_cabin.gd's WOODS (the peeled ones).
const BARK_LEFT := [0.5, 0.42, 0.5, 0.0, 0.2, 0.0, 0.0, 0.0]


static func log_shader() -> String:
	return LOG_SHADER.replace("NOISE", FS.NOISE)


# log_cabin.gd's log: obj its own space (its axis along x at y = R), COLOR.r 0 the side, 0.5 in a notch, 1 a sawn end; the
# uniforms are log_cabin.gd WOOD's. The relief is a slope worked out from the height at three places, not from neighbouring
# pixels, so it stays smooth close up; far off (a pixel over about 8 mm) it is left out.
const LOG_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 side_col = vec3(0.86, 0.68, 0.44);
uniform vec3 cut_col = vec3(0.93, 0.8, 0.58);
uniform vec3 ring_col = vec3(0.74, 0.52, 0.3);
uniform vec3 heart_col = vec3(0.84, 0.6, 0.36);
uniform vec3 knot_col = vec3(0.42, 0.25, 0.12);
uniform float heart_amt = 0.35;
uniform float rings = 14.0;
uniform int bark = 0;
uniform float left = 0.0;
uniform float weather = 0.0;
uniform float rough_side = 0.75;
uniform float rough_cut = 0.86;
const float R = 0.15;
varying vec3 obj;
varying vec3 onr;
varying flat vec3 wpos;   // (flat: on a quarter metre the seed below flipped from pixel to pixel)
NOISE
void vertex() {
	obj = VERTEX;
	onr = NORMAL;
	wpos = MODEL_MATRIX[3].xyz;
}
float ih(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float turn(float a) { return a - 6.2831853 * floor(a / 6.2831853 + 0.5); }

// the nearest knot: how many of its radii away, its radius, and how far along and round
vec4 knot(float u, float a, float seed) {
	vec4 o = vec4(9.0, 0.02, 1.0, 1.0);
	float c0 = floor(u / 0.4);
	for (int i = -1; i <= 1; i++) {
		float c = c0 + float(i);
		if (ih(vec2(c, seed + 5.0)) > 0.3) {
			float kr = 0.009 + 0.013 * ih(vec2(c, seed + 8.0));
			vec2 d = vec2((u - (c + 0.2 + 0.6 * ih(vec2(c, seed + 6.0))) * 0.4) * 0.72, turn(a - (ih(vec2(c, seed + 7.0)) - 0.5) * 6.2831853) * R);
			float q = length(d) / kr;
			if (q < o.x) { o = vec4(q, kr, d); }
		}
	}
	return o;
}
vec3 on_log(float u, float a) { return vec3(u, cos(a) * R, sin(a) * R); }
// how far into the bark this is (over 0: bark still on)
float skin(vec3 q) {
	return n3(vec3(q.x * 1.3, q.yz * 17.0)) * 0.7 + n3(vec3(q.x * 4.0, q.yz * 48.0) + 7.0) * 0.19 + n3(vec3(q.x * 13.0, q.yz * 130.0) + 3.0) * 0.11 - (0.86 - 0.5 * left);
}
// bark split into plates, `along` of them a meter and `about` of them round it: how deep in a seam (0 the seam, 1 on a plate), the plate's own number, the way out from its middle
vec4 scales(float u, float a, float along, float about) {
	vec3 q = on_log(u, a);
	vec2 cp = vec2(u * along + 0.9 * n3(vec3(q.x * along * 0.9, q.yz * 40.0)), a / 6.2831853 * about + 0.7 * n3(vec3(q.x * along * 1.4, q.yz * 14.0) + 5.0));
	vec2 ci = floor(cp);
	float f1 = 9.0;
	float f2 = 9.0;
	float num = 0.0;
	vec2 to = vec2(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 cc = ci + vec2(float(i), float(j));
			vec2 id = vec2(cc.x, mod(cc.y + about * 2.0, about));
			float hh = ih(id + 11.0);
			vec2 fp = cc + vec2(hh, ih(id + 47.0)) * 0.62 + 0.19;
			float d = length(cp - fp);
			if (d < f1) { f2 = f1; f1 = d; to = cp - fp; num = hh; } else if (d < f2) { f2 = d; }
		}
	}
	return vec4(smoothstep(0.02, 0.2, f2 - f1), num, to);
}
// one drying crack or two along a peeled log: 1 in the crack
float check(float u, float a, float seed, float w) {
	float ck = 0.0;
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		float ca = (ih(vec2(seed, 40.0 + fi)) - 0.5) * 6.2831853 + 0.16 * n3(vec3(u * 1.7, fi * 7.0, seed)) + 0.03 * n3(vec3(u * 14.0, fi, seed));
		float on = smoothstep(0.42, 0.6, n3(vec3(u * 0.9, seed, fi * 13.0))) * step(0.25, ih(vec2(seed, 50.0 + fi)));
		float half_w = 0.0021 * on;
		float d = abs(turn(a - ca)) * R;
		ck = max(ck, (1.0 - smoothstep(half_w * 0.5, half_w + w, d)) * clamp(1.6 * half_w / (half_w + w), 0.0, 1.0));
	}
	return ck;
}
float height(float u, float a, float seed, float w) {
	vec3 q = on_log(u, a);
	vec4 k = knot(u, a, seed);
	if (bark == 2) {
		vec4 pl = scales(u, a, 7.0, 28.0);
		return pl.x * (0.0065 + 0.003 * pl.y) + 0.0034 * smoothstep(0.35, 0.65, n3(vec3(q.x * 12.0, q.yz * 40.0) + 9.0)) + n3(q * vec3(40.0, 110.0, 110.0)) * 0.0018 + 0.006 * exp(-k.x * k.x * 0.5);
	}
	if (bark == 1) {
		return 0.0011 * n3(vec3(q.x * 60.0, q.yz * 9.0)) + 0.0028 * exp(-k.x * k.x * 0.7);
	}
	float on = smoothstep(0.0, 0.014, skin(q));
	float h = 0.0;
	if (on > 0.0) {
		vec4 pl = scales(u, a, 9.0, 62.0);
		h = on * (0.0028 + pl.x * (0.0018 + 0.0016 * pl.y) + 0.0012 * n3(vec3(q.x * 30.0, q.yz * 120.0)));
	}
	h += n3(vec3(q.x * 2.6, q.yz * 100.0)) * mix(0.0006, 0.002, weather);
	h += 0.0024 * smoothstep(1.25, 0.75, k.x) + 0.0014 * exp(-k.x * k.x * 0.3);
	return h - 0.0042 * check(u, a, seed, w);
}

void fragment() {
	// each log its own: knots, checks and pith from where it stands (the same on every screen)
	float seed = ih(floor(wpos.xz * 2.0 + 0.5) + vec2(floor(wpos.y * 6.67 + 0.5) * 17.0, 3.0)) * 97.0;
	vec2 yz = vec2(obj.y - R, obj.z);
	float rr = length(yz) / R;
	float a = atan(yz.y, yz.x);          // (0 on top, +-pi underneath)
	float part = COLOR.r;
	float w = length(fwidth(obj)) * 0.7 + 1e-6;
	vec3 n = normalize(onr);
	vec3 slope = vec3(0.0);
	vec3 col;
	float rough = rough_side;
	float spec = 0.3;
	if (part > 0.25) {
		// cut wood: the sawn ends and the notches' floors show the rings round the pith
		vec2 pc = yz / R - (vec2(ih(vec2(seed, 1.0)), ih(vec2(seed, 2.0))) - 0.5) * 0.24;
		float r2 = length(pc);
		vec2 dir = pc / max(r2, 1e-4);
		float wob = n3(vec3(dir * 1.3, r2 * 1.6 + seed)) * 0.75 + n3(vec3(dir * 4.0, r2 * 5.0 + seed)) * 0.22;
		float rg = (r2 + 0.035 * sin(r2 * 9.0 + seed)) * rings * 0.8 + wob;   // (good years and lean ones)
		float rp = fract(rg);
		float yr = floor(rg);
		float late = smoothstep(0.35, 0.86, rp) * (1.0 - smoothstep(0.93, 1.0, rp));
		float show = seen(rings * 0.8 / R, w);
		late = mix(0.33, late, show);
		col = cut_col * (0.95 + 0.07 * ih(vec2(yr, seed)));
		float heart = 1.0 - smoothstep(0.42, 0.66, r2 + 0.06 * wob);
		col = mix(col, heart_col, heart * (0.35 + 0.6 * heart_amt));
		col = mix(col, ring_col, 0.42 * smoothstep(0.42, 0.72, n3(vec3(rg * 0.6, seed, 2.0))));   // (lean years, close together: bands that show from afar)
		col = mix(col, ring_col * mix(0.86, 0.72, heart), late * 0.9);
		float ray = n3(vec3(dir * 26.0, r2 * 2.0 + seed));
		col *= 0.93 + 0.13 * ray;
		col = mix(col, ring_col * 0.55, smoothstep(0.045, 0.02, r2) * 0.8);
		// checks: cracks from the pith out, widest at the rim
		float ck = 0.0;
		for (int i = 0; i < 5; i++) {
			float fi = float(i);
			float ca = (fi + 0.7 * ih(vec2(seed, 10.0 + fi))) * 1.2566;
			float reach = (i == 0 ? 0.7 : 0.25) + (i == 0 ? 0.25 : 0.55) * ih(vec2(seed, 20.0 + fi));
			float da = abs(turn(atan(pc.y, pc.x) - ca - 0.16 * n3(vec3(r2 * 5.0, fi, seed)))) * r2 * R;
			float half_w = (i == 0 ? 0.0046 : 0.002) * smoothstep(1.0 - reach, 1.0, r2);
			ck = max(ck, (1.0 - smoothstep(half_w * 0.6, half_w + w, da)) * clamp(1.6 * half_w / (half_w + w), 0.0, 1.0) * step(0.3, ih(vec2(seed, 30.0 + fi)) + (i == 0 ? 1.0 : 0.0)));
		}
		if (part > 0.75) {
			// a saw's marks across the end, a little fuzz
			float s = dot(yz, vec2(0.83, 0.55)) + 0.004 * n3(vec3(yz * 20.0, seed));
			float sm = sin(s * 900.0) * seen(150.0, w);
			slope.yz += vec2(0.83, 0.55) * cos(s * 900.0) * 0.09 * seen(150.0, w) * n3(vec3(yz * 30.0, seed));
			col *= 0.98 + 0.025 * sm;
			slope.yz -= dir * (late - 0.3) * 0.06 * show;
		} else {
			// the notch: an axe's scoops across it, each with a crisp lip
			float g = obj.x * 19.0 + obj.z * 2.0 + 1.1 * n3(vec3(obj.z * 9.0, seed, 1.0));
			float f = fract(g);
			slope.x += (f - 0.5) * 0.42 * seen(19.0, w);
			slope.z += (n3(vec3(floor(g), obj.z * 16.0, seed)) - 0.5) * 0.3;
			col *= 0.9 + 0.1 * ih(vec2(floor(g), seed)) + 0.05 * smoothstep(0.8, 1.0, f);
		}
		col = mix(col, vec3(0.1, 0.06, 0.035), ck * 0.88);
		// the rim: bark on the bark-on logs, a dark line of it on the peeled, charred on the charred
		if (bark == 1) {
			col = mix(col, vec3(0.45, 0.3, 0.2), smoothstep(0.895, 0.91, rr));
			col = mix(col, vec3(0.88, 0.86, 0.8), smoothstep(0.95, 0.96, rr));
		} else if (bark == 2) {
			float e = rr + 0.03 * n3(vec3(dir * 9.0, seed));
			col = mix(col, vec3(0.5, 0.29, 0.17), smoothstep(0.865, 0.875, e));
			col = mix(col, vec3(0.24, 0.165, 0.11) * (0.7 + 0.6 * n3(vec3(yz * 160.0, seed))), smoothstep(0.895, 0.91, e));
		} else if (bark == 3) {
			col = mix(col, vec3(0.05, 0.045, 0.04), smoothstep(0.62, 0.92, rr + 0.18 * (wob - 0.45)));
		} else {
			col = mix(col, ring_col * vec3(0.72, 0.62, 0.56), smoothstep(0.945, 0.965, rr) * 0.75);
		}
		col = mix(col, side_col * (0.8 + 0.3 * ray) * (1.0 - 0.75 * ck), weather * 0.6);      // (weathered ends go grey too)
		rough = rough_cut;
		spec = 0.2;
	} else {
		float u = obj.x + seed;
		vec4 k = knot(u, a, seed);
		// the grain parts round a knot
		float a2 = a - k.w / R * exp(-k.x * k.x * 0.28);
		vec3 q = on_log(u, a2);
		vec3 q0 = on_log(u, a);
		float fine = mix(0.5, n3(vec3(u * 9.0, q.yz * 270.0)), seen(270.0, w));
		if (w < 0.008) {
			float e = max(0.0011, w * 0.9);
			float h0 = height(u, a, seed, w);
			float hu = (height(u + e, a, seed, w) - h0) / e;
			float hv = (height(u, a + e / R, seed, w) - h0) / e;
			float calm = 1.0 - smoothstep(0.003, 0.008, w);
			slope += (vec3(hu, 0.0, 0.0) + vec3(0.0, -sin(a), cos(a)) * hv) * calm;
		}
		if (bark == 1) {
			// birch: white bark, dark lenticels running round the trunk, black scars, papery peeling
			col = side_col * (0.9 + 0.1 * fine + 0.06 * n3(vec3(u * 3.0, q0.yz * 12.0)));
			vec2 lc = vec2(u * 30.0, a * 1.1 + floor(u * 30.0) * 0.37);
			vec2 li = floor(lc);
			vec2 lf = fract(lc) - 0.5;
			float dl = 0.16 + 0.26 * ih(li + seed);
			float dash = (1.0 - smoothstep(0.05, 0.13, abs(lf.x))) * (1.0 - smoothstep(dl - 0.08, dl, abs(lf.y))) * step(0.5, ih(li + 7.0));
			col = mix(col, vec3(0.24, 0.21, 0.19), dash * 0.8 * seen(30.0, w));
			float peel = n3(vec3(u * 4.0 + 9.0, q0.yz * 9.0)) * 0.75 + 0.25 * n3(vec3(u * 14.0, q0.yz * 40.0));
			col = mix(col, vec3(0.86, 0.64, 0.48) * (0.88 + 0.2 * fine), smoothstep(0.66, 0.68, peel) * 0.85);
			col = mix(col, vec3(0.5, 0.4, 0.33), (smoothstep(0.64, 0.66, peel) - smoothstep(0.66, 0.675, peel)) * 0.7);
			float scar = n3(vec3(u * 2.2, q0.yz * 11.0) + 30.0) * 0.8 + 0.2 * n3(vec3(u * 40.0, q0.yz * 60.0));
			col = mix(col, vec3(0.09, 0.08, 0.075), smoothstep(0.7, 0.74, scar) * 0.92);
			col = mix(col, vec3(0.1, 0.085, 0.075), smoothstep(1.3, 1.0, k.x) * 0.9);
			col = mix(col, vec3(0.2, 0.17, 0.15), smoothstep(0.35, 0.0, abs(k.x - 1.9 - 1.4 * abs(k.z) / (abs(k.w) + 0.002))) * 0.6 * step(k.x, 4.0));
		} else if (bark == 2) {
			// rough pine bark: plates split by deep furrows running along it, flaked tops, a warm red in the fresh flakes
			vec4 pl = scales(u, a, 7.0, 28.0);
			float flake = n3(vec3(u * 12.0, q0.yz * 40.0) + 9.0);
			col = side_col * (0.66 + 0.3 * flake + 0.3 * pl.y + 0.24 * (fine - 0.5));
			col = mix(col, vec3(0.55, 0.34, 0.22), smoothstep(0.52, 0.8, flake) * 0.55);
			col = mix(col, vec3(0.5, 0.46, 0.41), smoothstep(0.5, 0.8, n3(vec3(u * 4.0, q0.yz * 13.0) + 20.0)) * 0.45);
			col = mix(vec3(0.12, 0.082, 0.058), col, mix(0.75, 0.12 + 0.88 * pl.x, seen(28.0, w)));
			rough = 0.95;
			spec = 0.1;
		} else if (bark == 3) {
			// charred: the alligator cracking of burnt timber, a dull silvery sheen on the scales
			vec2 cp = vec2(u * 9.0, a * 2.546);   // (sixteen scales round it)
			vec2 ci = floor(cp);
			float f1 = 9.0;
			float f2 = 9.0;
			vec2 to = vec2(0.0);
			for (int i = -1; i <= 1; i++) {
				for (int j = -1; j <= 1; j++) {
					vec2 cc = ci + vec2(float(i), float(j));
					vec2 id = vec2(cc.x, mod(cc.y + 8.0, 16.0));
					vec2 fp = cc + vec2(ih(id + seed), ih(id + 31.0)) * 0.8 + 0.1;
					float d = length(cp - fp);
					if (d < f1) { f2 = f1; f1 = d; to = cp - fp; } else if (d < f2) { f2 = d; }
				}
			}
			float crack = 1.0 - smoothstep(0.03, 0.12, f2 - f1);
			col = side_col * (0.75 + 0.75 * (1.0 - f1)) * (0.85 + 0.3 * fine);
			col = mix(col, vec3(0.34, 0.34, 0.35), smoothstep(0.62, 0.8, n3(vec3(u * 7.0, q0.yz * 26.0))) * 0.35);
			col = mix(col, vec3(0.012, 0.01, 0.009), crack);
			col = mix(col, vec3(0.26, 0.12, 0.05), crack * smoothstep(0.7, 0.9, n3(vec3(u * 3.0, q0.yz * 16.0))) * 0.6);
			slope = (vec3(to.x, 0.0, 0.0) + vec3(0.0, -sin(a), cos(a)) * to.y) * 0.42 * (1.0 + crack) * seen(12.0, w);
			rough = mix(0.62, 0.95, crack);
		} else {
			// peeled: long drawknife flats, the year's grain in tongues, bark the knife missed
			float fp = a * 2.7056 + 1.3 * n3(vec3(u * 1.5, seed, 2.0));   // (seventeen round it)
			float ff = fract(fp) - 0.5;
			slope += vec3(0.0, -sin(a), cos(a)) * ff * 0.5 * (1.0 - smoothstep(0.42, 0.5, abs(ff))) * seen(16.0, w);
			float t = n3(vec3(u * 0.55, q.yz * 13.0) + seed) * 6.0 + 0.35 * n3(vec3(u * 3.0, q.yz * 40.0));
			float yr = fract(t);
			float line = smoothstep(0.5, 0.9, yr) * (1.0 - smoothstep(0.93, 1.0, yr));
			float fib = n3(vec3(u * 1.8, q.yz * 95.0));
			col = side_col * (0.9 + 0.16 * n3(vec3(u * 1.1, q0.yz * 8.0) + 4.0) + 0.05 * (ih(vec2(mod(floor(fp) + 34.0, 17.0), seed)) - 0.5));
			col = mix(col, ring_col, line * 0.42 * seen(40.0, w) + 0.08);
			col *= 0.88 + 0.17 * fib + 0.1 * (fine - 0.5);
			col = mix(col, col * vec3(0.76, 0.78, 0.77), weather * smoothstep(0.35, 0.8, n3(vec3(u * 1.5, q0.yz * 30.0))));
			// knots: rings of their own, a dark rim
			float kr = k.x;
			vec3 kc = mix(knot_col, ring_col, 0.35) * (0.78 + 0.3 * sin(kr * 15.0) * seen(300.0, w));
			kc = mix(kc, knot_col * 0.55, smoothstep(0.72, 0.95, kr));
			col = mix(col, mix(col, knot_col, 0.45), smoothstep(2.4, 1.0, kr) * 0.7);
			col = mix(col, kc, smoothstep(1.06, 0.98, kr));
			// the bark still on: a red-brown skin first, then the scales
			if (left > 0.0) {
				float s = skin(q0);
				vec4 pl = s > -0.03 ? scales(u, a, 9.0, 62.0) : vec4(1.0, 0.5, 0.0, 0.0);
				float p = mix(0.72, pl.x, seen(62.0, w));
				vec3 inner = mix(side_col, vec3(0.63, 0.38, 0.21), 0.62) * (0.8 + 0.3 * fib);
				vec3 outer = mix(vec3(0.43, 0.33, 0.25), side_col * 0.5, 0.3) * (0.58 + 0.36 * p + 0.2 * pl.y + 0.4 * (fine - 0.5));
				outer = mix(outer, vec3(0.56, 0.5, 0.43) * (0.85 + 0.3 * fine), smoothstep(0.55, 0.85, pl.y) * 0.24 * p);
				outer = mix(outer, vec3(0.52, 0.31, 0.19), smoothstep(0.3, 0.1, pl.y) * 0.26 * p);
				col = mix(col, inner, smoothstep(-0.075, -0.01, s + 0.07 * (fib - 0.5)) * 0.8);
				col *= 1.0 - 0.45 * smoothstep(-0.018, -0.002, s) * (1.0 - smoothstep(-0.002, 0.004, s));   // (the shade under its edge)
				col = mix(col, outer, smoothstep(-0.002, 0.006, s));
				rough = mix(rough, 0.95, smoothstep(0.0, 0.01, s));
				spec = mix(spec, 0.1, smoothstep(0.0, 0.01, s));
			}
			col = mix(col, vec3(0.09, 0.055, 0.035), check(u, a, seed, w) * 0.85);
		}
		// a little grime where it meets the ground or the log under it
		col *= 1.0 - 0.16 * (1.0 - smoothstep(0.0, 0.07, obj.y)) * (bark == 3 ? 0.0 : 1.0);
	}
	slope -= n * dot(slope, n);
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * normalize(n - slope), 0.0)).xyz);
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""
