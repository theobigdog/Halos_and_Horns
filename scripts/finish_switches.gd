# The switches, hooks and cabin logs at close-up finish (Dec 23). power_triggers.gd, hooks.gd and log_cabin.gd keep the kinds,
# the sizes, the pivots, the travel and the collision; the shapes and surfaces come from here.
#
# Everything has its normals written, none worked out: a flat face stays dead flat up to its bevel (smoothing across the bevel
# is what made the old ones look like pillows). A Bag holds one material's corners; _press() makes nearly every shape: an
# outline pushed up through a profile. What a corner carries for the "sw_" surfaces (fine_shaders.gd modes 85 to 88):
#   COLOR   as seen; its alpha 1 on a face, 0 on an arris that gets rubbed (bare metal, pale stone)
#   UV      x how much dirt lies there (0..1)
#   UV2     y the piece's own number (0..1), so no two match
# The "x_" surfaces are fine_kit.gd's. No random generator: _h() gives each number its own.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")

const MODES := {"sw_stone": 85, "sw_tread": 86, "sw_paint": 87, "sw_bronze": 88}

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
		m.shader = (FK.material("x_iron") as ShaderMaterial).shader   # (the same shader, so nothing new to warm up)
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

	func tri(xf: Transform3D, a: Array, b: Array, d: Array, seed := 0.0) -> void:
		var cr: Vector3 = ((b[0] as Vector3) - a[0]).cross((d[0] as Vector3) - a[0])
		if cr.length_squared() < 1e-16:
			return
		var q := [a, b, d]
		if cr.dot((a[1] as Vector3) + b[1] + d[1]) > 0.0:   # (Godot's front faces wind clockwise seen from the front)
			q = [a, d, b]
		for p: Array in q:
			v.append(xf * (p[0] as Vector3))
			n.append((xf.basis * (p[1] as Vector3)).normalized())
			c.append(p[2])
			u.append(p[3])
			w.append(Vector2(0.0, seed))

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
# "cap" (false leaves the last row open); "metres" (UV runs along and across in metres, for brushed steel).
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
	if opt.get("cap", true):
		_fill(b, xf, g[g.size() - 1].slice(0, m), seed)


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


# ---------------------------------------------------------------- the switches

# A finish_switches.gd shape for a power_triggers.gd kind, or null where it still has its own. fixed and move are bags by
# bucket; c its colours: housing, accent, metal, wood, stone, cloth; lk its look (0..3).
static func trigger(k: String, fixed: Dictionary, move: Dictionary, c: Dictionary, lk: int) -> bool:
	var mk := "x_iron" if lk != 1 and lk != 3 else "sw_bronze"
	match k:
		"power_plate_medieval", "power_plate_wall_medieval", "power_plate_ceiling_medieval":
			_plate_old(fixed, move, c, mk)
		"power_button_modern":
			_button_new(fixed, move, c, lk)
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
			_block(fs, side, three[i], 0.0, 0.0245 + 0.0025 * _h(s * 3 + i, 0.9), 0.0048, stone.darkened(0.1).lerp(stone.lightened(0.06), sd), sd)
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
varying vec3 wpos;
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
