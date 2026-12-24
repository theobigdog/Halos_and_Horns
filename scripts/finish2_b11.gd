# Close-up finish for the insides of the forge, the pawn shop, the corner shop, the demon store and the bakery's pans (Dec 24).
# Their own scripts keep the places, the sizes and what you bump into; the shapes and surfaces come from here.
#
# Built with finish_switches.gd's Bag (every normal written, corners [place, normal, colour, uv]) and drawn with fine_kit.gd's
# one shader. The "b11_" surfaces are its modes 145 to 149 (fine_shaders.gd says what u, v and the alpha mean in each);
# Bag.grain (UV2.x) tells them which part of a thing it is, so set it before a part and put it back to 0.
extends RefCounted

const S = preload("res://scripts/finish_switches.gd")
const FK = preload("res://scripts/fine_kit.gd")
const Perf = preload("res://scripts/perf.gd")

const MODES := {"b11_char": 145, "b11_horn": 146, "b11_iron": 147, "b11_velvet": 148, "b11_pan": 149}
const IRON := Color(0.115, 0.112, 0.115, 1.0)
const IRON_L := Color(0.19, 0.185, 0.185, 1.0)

static var _mats := {}


static func material(bucket: String) -> Material:
	if bucket.begins_with("h_"):
		return load("res://scripts/finish_home.gd").material(bucket)
	if not bucket.begins_with("b11_"):
		return S.material(bucket)
	if not _mats.has(bucket):
		var m := ShaderMaterial.new()
		m.shader = (FK.material("x_iron") as ShaderMaterial).shader   # (the same shader, so nothing new to warm up)
		m.set_shader_parameter("mode", MODES[bucket])
		_mats[bucket] = m
	return _mats[bucket]


# Everything in k as surfaces of one mesh (into: a building's own, or a new one). One mesh, so that perf.gd's split into
# outside and inside doesn't leave a hidden copy of each bucket behind.
static func mesh(k: Dictionary, into: ArrayMesh = null) -> ArrayMesh:
	var out := into if into != null else ArrayMesh.new()
	for e: Array in S._end(k):
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (e[1] as ArrayMesh).surface_get_arrays(0))
		out.surface_set_material(out.get_surface_count() - 1, material(e[0]))
		out.surface_set_name(out.get_surface_count() - 1, e[0])
	return out


# A walk-in building's fine work, all of it inside: a mesh of its own, clear of the grime overlay (its wear is in its shader). It
# stands under a plain node, so perf.gd's split leaves it alone, and is marked here as that split marks an inside.
static func inside(root: Node3D, m: ArrayMesh) -> void:
	var mi := node(m, "FineInside")
	if Perf.enabled:
		mi.set_meta("inside", true)
		Perf._fade(mi, Perf.INSIDE_END)
		if Perf.Graphics.quality <= 0:
			Perf._shadow(mi, false)
	var on := Node3D.new()
	on.name = "Fine"
	on.add_child(mi)
	root.add_child(on)


static func node(m: ArrayMesh, called: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = m
	mi.set_meta("no_collide", true)
	mi.set_meta("no_grime", true)   # (its wear is in its own shader)
	return mi


# ---------------------------------------------------------------- shapes

# A skin over rows of places (each a closed ring of the same number), smoothed all over; fn(i, j, place, normal) gives [colour, uv].
# A ring's last corner is its first again, so the uv can run on round it.
static func _skin(b, xf: Transform3D, g: Array, fn: Callable, seed: float) -> void:
	var m := g.size()
	var n: int = g[0].size()
	var mid := []
	for row: Array in g:
		var c := Vector3.ZERO
		for p: Vector3 in row:
			c += p
		mid.append(c / n)
	var way := 0.0   # (which side is out: the same for all of it, so a lip that rolls back in on itself faces inward there)
	for i in range(1, m - 1):
		for j in n:
			way += (((g[i + 1][j] as Vector3) - g[i - 1][j]).cross((g[i][(j + 1) % n] as Vector3) - g[i][(j - 1 + n) % n])).dot((g[i][j] as Vector3) - mid[i])
	var out := []
	for i in m:
		var line := []
		for j in n + 1:
			var p: Vector3 = g[i][j % n]
			var up: Vector3 = (g[mini(i + 1, m - 1)][j % n] as Vector3) - g[maxi(i - 1, 0)][j % n]
			var round: Vector3 = (g[i][(j + 1) % n] as Vector3) - g[i][(j - 1 + n) % n]
			var nn := up.cross(round)
			var away: Vector3 = p - mid[i]
			if nn.length_squared() < 1e-14:   # (a tip, or a pinched bend)
				if away.length_squared() > 1e-8:
					nn = away
				else:
					nn = (mid[i] as Vector3) - mid[maxi(i - 1, 0)] if i > m / 2 else (mid[i] as Vector3) - mid[1]
			elif way < 0.0:
				nn = -nn
			nn = nn.normalized()
			var e: Array = fn.call(i, j, p, nn)
			line.append([p, nn, e[0], e[1]])
		out.append(line)
	for i in m - 1:
		for j in n:
			b.quad(xf, out[i][j], out[i + 1][j], out[i + 1][j + 1], out[i][j + 1], seed)


# A flat face over one row of a skin.
static func _lid(b, xf: Transform3D, row: Array, out: Vector3, col: Color, seed: float) -> void:
	var c := Vector3.ZERO
	for p: Vector3 in row:
		c += p
	c /= row.size()
	for j in row.size():
		var q := []
		for p: Vector3 in [c, row[j], row[(j + 1) % row.size()]]:
			q.append([p, out, col, Vector2(p.x, p.z)])
		b.tri(xf, q[0], q[1], q[2], seed)


# What was put in a bag since corner `from`, coloured again: fn(place, normal, colour) gives its new alpha.
static func _worn(b, from: int, fn: Callable) -> void:
	for i in range(from, b.v.size()):
		var c: Color = b.c[i]
		c.a = clampf(fn.call(b.v[i], b.n[i], c), 0.0, 1.0)
		b.c[i] = c


# A round-cornered square, -1 to 1 each way, m points along each straight side.
static func _soft(corner: float, seg: int, m: int) -> Array:
	var out := []
	for q in 4:
		var s := Vector2(1.0 if q == 0 or q == 3 else -1.0, 1.0 if q < 2 else -1.0)
		var c := s * (1.0 - corner)
		for j in seg + 1:
			var a := PI * 0.5 * (q + float(j) / seg)
			out.append(c + Vector2(cos(a), sin(a)) * corner)
		var next := Vector2(-s.y, s.x) * (1.0 - corner)
		var along := Vector2(cos(PI * 0.5 * (q + 1)), sin(PI * 0.5 * (q + 1)))
		for j in m:
			out.append((c + along * corner).lerp(Vector2(-s.y, s.x) * (1.0 - corner) + along * corner, float(j + 1) / (m + 1)) if next != Vector2.ZERO else c)
	return out


# ---------------------------------------------------------------- the forge

# The anvil at `at` (the top of its block, under its middle), its horn along +x: a London pattern, forged. Its feet arched
# on every side, a waist, the body with its heel cut back, a steel face plate with the hardy hole and the round pritchel hole,
# the cutting table a step down, the horn. Four dogs hold its feet to the block; an iron band with rivets holds the block.
static func anvil(k: Dictionary, at: Vector3, block: Vector3) -> void:
	var b = S._b(k, "b11_iron")
	var xf := Transform3D(Basis(), at)
	var col := Color(0.15, 0.148, 0.152, 1.0)
	# feet and waist
	var ring := _soft(0.24, 3, 5)
	var g := []
	for r: Array in [[0.0, 0.184, 0.144, 0.03], [0.006, 0.19, 0.15, 0.03], [0.046, 0.19, 0.15, 0.03], [0.054, 0.186, 0.146, 0.029], [0.066, 0.172, 0.133, 0.025], [0.088, 0.146, 0.112, 0.017], [0.115, 0.12, 0.094, 0.008], [0.15, 0.103, 0.08, 0.002],
			[0.19, 0.097, 0.0745, 0.0], [0.225, 0.101, 0.0765, 0.0], [0.257, 0.114, 0.082, 0.0], [0.285, 0.131, 0.0885, 0.0], [0.306, 0.145, 0.0925, 0.0], [0.324, 0.147, 0.093, 0.0]]:
		var row := []
		for p: Vector2 in ring:
			var q := Vector2(p.x * float(r[1]), p.y * float(r[2]))
			if absf(p.x) > 0.93:
				q.x -= signf(p.x) * float(r[3]) * pow(1.0 - p.y * p.y, 1.5)
			if absf(p.y) > 0.93:
				q.y -= signf(p.y) * float(r[3]) * 1.15 * pow(1.0 - p.x * p.x, 1.5)
			row.append(Vector3(q.x, r[0], q.y))
		g.append(row)
	_skin(b, xf, g, func(i: int, j: int, p: Vector3, n: Vector3) -> Array:
		var a := TAU * float(j) / ring.size()
		return [Color(col, 0.62 if i in [2, 3] else 1.0), Vector2(a * 0.12, p.y + absf(p.x) * 0.4)], 0.31)
	_lid(b, xf, g[0], Vector3.DOWN, col, 0.31)
	# the body: its outline from the side, pressed across
	var side := []
	for p: Vector2 in [Vector2(-0.288, 0.449), Vector2(-0.288, 0.41), Vector2(-0.272, 0.396), Vector2(-0.158, 0.324), Vector2(-0.146, 0.319), Vector2(0.146, 0.319), Vector2(0.17, 0.326), Vector2(0.232, 0.364), Vector2(0.286, 0.378), Vector2(0.286, 0.43), Vector2(0.2, 0.43), Vector2(0.2, 0.449)]:
		side.append(Vector2(p.x, -p.y))
	var from: int = b.v.size()
	var hz := 0.1
	S._cast(b, xf * Transform3D(S.WALL, Vector3(0, 0, -hz)), S._outline(side), [[0.005, 0.0], [0.0, 0.005], [0.0, hz * 2.0 - 0.005], [0.005, hz * 2.0]], col, {"bev": 0.0014, "fade": 0.018, "metres": true, "seed": 0.52})
	_worn(b, from, func(p: Vector3, n: Vector3, c: Color) -> float:
		if n.y > 0.7:
			return 0.12   # (the table: soft iron, always being cut on)
		return maxf(0.55, c.a) if p.y - at.y > 0.4 else maxf(0.72, c.a))
	# the face plate, steel, welded on: bright on top, its edges dressed round and chipped
	from = b.v.size()
	var y0 := 0.4465
	var y1 := 0.46
	var fx0 := -0.291
	var fx1 := 0.201
	var fz := 0.105
	var plate := S._poly([Vector2(fx0, -fz), Vector2(fx1, -fz), Vector2(fx1, fz), Vector2(fx0, fz)], 0.04)
	S._press(b, xf, plate, [[0.0, y0, 0.0, 0.75, 0.0], [0.0, y1 - 0.0045, 0.0, 0.35, 0.0], [0.0, y1 - 0.0045, 0.5, 0.0, 0.0], [0.0045, y1, 0.5, 0.0, 0.0], [0.0045, y1, 1.0, 0.0, 0.0], [0.018, y1, 1.0, 0.0, 0.0]], col,
			{"seed": 0.77, "chips": S._chips(plate, 0.77, 0.4, 0.13), "bev": 0.0045, "top": y1, "last": 4, "metres": true, "cap": false, "foot": true})
	var hole := func(cx: float, cz: float, half: float) -> Array: return [cx - half, cx + half, cz - half, cz + half]
	var flat := func(x0: float, x1: float, z0: float, z1: float) -> void:
		var q := []
		for p: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]:
			q.append([Vector3(p.x, y1, p.y), Vector3.UP, Color(col, 0.0), p])
		b.quad(xf, q[0], q[1], q[2], q[3], 0.77)
	var ix0 := fx0 + 0.018
	var ix1 := fx1 - 0.018
	var iz := fz - 0.018
	var hardy: Array = hole.call(-0.195, 0.0, 0.0145)
	var pr: Array = hole.call(-0.248, 0.038, 0.0105)
	flat.call(ix0, pr[0], -iz, iz)
	flat.call(pr[0], pr[1], -iz, pr[2])
	flat.call(pr[0], pr[1], pr[3], iz)
	flat.call(pr[1], hardy[0], -iz, iz)
	flat.call(hardy[0], hardy[1], -iz, hardy[2])
	flat.call(hardy[0], hardy[1], hardy[3], iz)
	flat.call(hardy[1], ix1, -iz, iz)
	var well := func(outline: Array, c: Vector2, deep: float) -> void:   # (the hole's walls, and its dark floor)
		var m := outline.size()
		for i in m:
			var p0: Vector2 = outline[i][0]
			var p1: Vector2 = outline[(i + 1) % m][0]
			var q := []
			for z: Array in [[p0, y1, 0.2], [p1, y1, 0.2], [p1, y1 - deep, 1.0], [p0, y1 - deep, 1.0]]:
				var w: Vector2 = z[0]
				q.append([Vector3(c.x + w.x, z[1], c.y + w.y), Vector3(-w.x, 0, -w.y).normalized(), Color(col.darkened(0.0 if z[2] < 0.5 else 0.93), z[2]), Vector2(p0.distance_to(w), z[1])])
			b.quad(xf, q[0], q[1], q[2], q[3], 0.2)
			var f := []
			for w: Vector2 in [Vector2.ZERO, p0, p1]:
				f.append([Vector3(c.x + w.x, y1 - deep, c.y + w.y), Vector3.UP, Color(0.01, 0.01, 0.01, 1.0), w])
			b.tri(xf, f[0], f[1], f[2], 0.2)
	well.call(S._rect(0.029, 0.029), Vector2(-0.195, 0.0), 0.05)
	var eye: Array = S._ray_square(0.0105, 16)   # (the round hole's rim, inside its square of the face)
	var rim := []
	for i in 16:
		rim.append([Vector2(cos(TAU * i / 16.0), sin(TAU * i / 16.0)) * 0.0085])
	var sq := []
	for e: Array in eye:
		if sq.is_empty() or not (sq[sq.size() - 1] as Vector2).is_equal_approx(e[0]):
			sq.append(e[0])
	for i in 16:
		var q := []
		for w: Vector2 in [sq[i], sq[(i + 1) % 16], rim[(i + 1) % 16][0], rim[i][0]]:
			q.append([Vector3(-0.248 + w.x, y1, 0.038 + w.y), Vector3.UP, Color(col, 0.0), Vector2(-0.248 + w.x, 0.038 + w.y)])
		b.quad(xf, q[0], q[1], q[2], q[3], 0.77)
	well.call(rim, Vector2(-0.248, 0.038), 0.05)
	# the horn: flat along its top as far as it can be, its belly swept up to a blunt tip
	g = []
	var ny := 22
	var rows := 17
	for i in rows + 3:
		var t := minf(float(i) / rows, 1.0)
		var ry := 0.0525 * pow(1.0 - t, 0.72) + 0.0105 * smoothstep(0.0, 1.0, t)
		var rz := 0.0905 * pow(1.0 - t, 0.78) + 0.0112 * smoothstep(0.0, 1.0, t)
		var x := 0.27 + 0.391 * t
		var cap := maxf(0.0, float(i - rows)) / 2.0 * PI * 0.5
		x += sin(cap) * 0.009
		ry *= cos(cap)
		rz *= cos(cap)
		var yc := 0.4293 + 0.012 * t * t - (0.0525 * pow(1.0 - t, 0.72) + 0.0105 * smoothstep(0.0, 1.0, t))
		var row := []
		for j in ny:
			var a := TAU * j / ny
			row.append(Vector3(x, yc + sin(a) * ry, cos(a) * rz))
		g.append(row)
	_skin(b, xf, g, func(i: int, j: int, p: Vector3, n: Vector3) -> Array:
		return [Color(col, clampf(1.0 - smoothstep(-0.45, 0.35, n.y) + 0.1 * smoothstep(0.5, 0.0, float(i) / rows), 0.0, 1.0)), Vector2(p.x * 1.2, float(j) / ny * 0.42 * (1.0 - 0.6 * float(i) / (rows + 2)))], 0.13)
	_lid(b, xf, g[0], Vector3.LEFT, col, 0.13)
	# four dogs, driven into the block and bent over the feet
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * 0.2, 0.0, sz * 0.1)
			S._forge(b, xf, [p + Vector3(sx * 0.001, -0.012, 0), p + Vector3(sx * 0.001, 0.028, 0), p + Vector3(0, 0.05, 0), p + Vector3(-sx * 0.008, 0.0605, 0), p + Vector3(-sx * 0.022, 0.0625, 0), p + Vector3(-sx * 0.04, 0.061, 0)],
					[Vector2(0.0085, 0.0085), Vector2(0.0085, 0.0085), Vector2(0.009, 0.0085), Vector2(0.0095, 0.008), Vector2(0.0095, 0.0065), Vector2(0.0075, 0.004)], 0.0018, IRON_L, {"side": Vector3.BACK, "rub": 0.35, "seed": 0.4 + sx * 0.1 + sz * 0.05})
	# the block's band
	var bw := block.x
	var bd := block.z
	var by := -0.073
	S._cast(b, xf, S._soft_rect(bw + 0.016, bd + 0.016, 0.012, 3), [[0.013, by - 0.022], [0.0, by - 0.022], [0.0, by + 0.022], [0.013, by + 0.022]], IRON_L, {"bev": 0.002, "metres": true, "seed": 0.65, "cap": false, "foot": false})
	for s: float in [-1.0, 1.0]:
		for x: float in [-0.27, -0.09, 0.09, 0.27]:
			S._dome(b, xf * S._axis(Vector3(x, by, s * (bd * 0.5 + 0.0075)), Vector3(0, 0, s)), 0.0085, 0.006, IRON_L, 8)
		for z: float in [-0.2, 0.0, 0.2]:
			S._dome(b, xf * S._axis(Vector3(s * (bw * 0.5 + 0.0075), by, z), Vector3(s, 0, 0)), 0.0085, 0.006, IRON_L, 8)


# Points of a flat piece as a two-sided-proof sheet: a fan, uv from fn(place).
static func _flat(b, xf: Transform3D, pts: Array, out: Vector3, col: Color, fn: Callable, seed: float) -> void:
	for i in range(1, pts.size() - 1):
		var q := []
		for p: Vector3 in [pts[0], pts[i], pts[i + 1]]:
			q.append([p, out, col, fn.call(p)])
		b.tri(xf, q[0], q[1], q[2], seed)


# A leaf in relief on a face: rows of [middle (x, z), half its width, its ridge's height], a hollow either side of the ridge.
static func _tongue(b, xf: Transform3D, rows: Array, col: Color, seed: float) -> void:
	var g := []
	for r: Array in rows:
		var line := []
		for e: Array in [[-1.0, 0.0], [-0.72, 0.62], [-0.3, 0.6], [0.0, 1.0], [0.3, 0.6], [0.72, 0.62], [1.0, 0.0]]:
			var m: Vector2 = r[0]
			line.append(Vector3(m.x + float(e[0]) * float(r[1]), float(e[1]) * float(r[2]) - 0.0006, m.y))
		g.append(line)
	for i in g.size() - 1:
		for j in 6:
			var a: Vector3 = g[i][j]
			var d: Vector3 = g[i + 1][j + 1]
			var n := ((g[i + 1][j] as Vector3) - (g[i][j + 1] as Vector3)).cross(d - a)
			if n.length_squared() < 1e-16:
				continue
			n = (n if n.y > 0.0 else -n).normalized()
			var q := []
			for p: Vector3 in [a, g[i + 1][j], d, g[i][j + 1]]:
				q.append([p, n, Color(col, 0.7 if j in [2, 3] else 1.0), Vector2(p.x, p.z)])
			b.quad(xf, q[0], q[1], q[2], q[3], seed)


# The hearth's inside: firebrick over the whole back, up into the throat, and over both cheeks; a cast-iron fireback standing
# on the hearth against it. mid: the opening's middle on the hearth's top at the back wall. half: the opening's half width.
# deep: how far the cheeks reach forward; lintel: the mantel's underside over the hearth. throat: [[half width, height, (the last) its front], ...] above it.
static func hearth(k: Dictionary, mid: Vector3, half: float, deep: float, lintel: float, throat: Array, holy: bool) -> void:
	var b = S._b(k, "b11_char")
	var xf := Transform3D(Basis(), mid)
	var brick := Color(0.56, 0.4, 0.29) if not holy else Color(0.66, 0.54, 0.4)
	var t := 0.03
	b.grain = 1.0
	var backs := [[half, 0.0], [half, lintel]] + throat
	for i in backs.size() - 1:
		var a: Array = backs[i]
		var d: Array = backs[i + 1]
		if float(d[1]) - float(a[1]) > 0.001:
			_flat(b, xf, [Vector3(-float(a[0]), a[1], t), Vector3(a[0], a[1], t), Vector3(d[0], d[1], t), Vector3(-float(d[0]), d[1], t)], Vector3.BACK, brick, func(p: Vector3) -> Vector2: return Vector2(p.x, p.y), 0.23)
	for s: float in [-1.0, 1.0]:
		var x := s * (half - 0.014)
		var on := func(p: Vector3) -> Vector2: return Vector2(half + (p.z - t), p.y)
		_flat(b, xf, [Vector3(x, 0, t), Vector3(x, 0, deep - 0.012), Vector3(x, lintel, deep - 0.012), Vector3(x, lintel, t)], Vector3(-s, 0, 0), brick.darkened(0.05), on, 0.23 + s * 0.11)
		# (...and on up inside the hood)
		var tip: Array = throat[throat.size() - 1]
		_flat(b, xf, [Vector3(x, lintel, t), Vector3(x, lintel, deep - 0.1), Vector3(s * float(tip[0]), tip[1], tip[2]), Vector3(s * float(tip[0]), tip[1], t)], Vector3(-s, -0.25, 0).normalized(), brick.darkened(0.05), on, 0.23 + s * 0.11)
		_flat(b, xf, [Vector3(x, 0, deep - 0.012), Vector3(s * (half + 0.002), 0, deep - 0.012), Vector3(s * (half + 0.002), lintel, deep - 0.012), Vector3(x, lintel, deep - 0.012)], Vector3.BACK, brick.darkened(0.05), on, 0.23 + s * 0.11)
	var top: Array = throat[throat.size() - 1]
	_flat(b, xf, [Vector3(-half, lintel, deep - 0.105), Vector3(half, lintel, deep - 0.105), Vector3(top[0], top[1], top[2]), Vector3(-float(top[0]), top[1], top[2])], Vector3(0, -0.3, -1).normalized(), brick, func(p: Vector3) -> Vector2: return Vector2(p.x, p.y), 0.71)
	b.grain = 0.0
	# the fireback
	var f = S._b(k, "b11_iron")
	f.grain = 1.0
	var w := 0.58
	var h := 0.5
	var arch := [Vector2(-w, 0.0), Vector2(w, 0.0), Vector2(w, h)]   # (shouldered, a round head between them)
	arch.append(Vector2(w - 0.1, h))
	for i in 15:
		var a := PI * float(i) / 14.0
		arch.append(Vector2(cos(a) * (w - 0.13), h + 0.03 + sin(a) * 0.24))
	arch.append(Vector2(-w + 0.1, h))
	arch.append(Vector2(-w, h))
	var ring := []
	for p: Vector2 in arch:
		ring.append(Vector2(p.x, -p.y))
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.05) * S.WALL, mid + Vector3(0, 0.002, t + 0.045))
	var o := S._outline(ring)
	S._cast(f, lean, o, [[0.0, 0.0], [0.0, 0.024], [0.004, 0.03], [0.02, 0.034], [0.036, 0.03], [0.04, 0.021], [0.05, 0.019]], IRON_L, {"bev": 0.0012, "fade": 0.004, "metres": true, "seed": 0.44})
	# a fire's tongues in relief, fanned from a bar, a stud at each shoulder
	var bar := lean * Transform3D(Basis(), Vector3(0, 0.0185, -0.13))
	S._cast(f, bar, S._soft_rect(0.62, 0.03, 0.014, 3), [[0.0, 0.0], [0.003, 0.008], [0.009, 0.011]], IRON_L, {"bev": 0.0, "metres": true, "seed": 0.44})
	for i in 7:
		var c := float(i) - 3.0
		var tall := 0.42 - 0.032 * c * c + (0.0 if i % 2 == 1 else -0.05)
		var turned := Transform3D(Basis(Vector3.UP, -c * 0.13), Vector3(c * 0.075, 0.0, -0.012))
		var rows := []
		for q in 11:
			var v := float(q) / 10.0
			var wide := 0.038 * pow(maxf(sin(PI * pow(lerpf(0.06, 1.0, v), 0.62)), 0.0), 0.8) * (1.0 - 0.25 * v)
			var bend := 0.03 * sin(v * PI * 1.6) * (1.0 if i % 2 == 0 else -1.0)
			rows.append([Vector2(bend, -v * tall), wide, (0.012 if i % 2 == 1 else 0.0085) * minf(1.0, wide / 0.02)])
		_tongue(f, bar * turned, rows, IRON_L, 0.44)
	for s: float in [-1.0, 1.0]:
		S._dome(f, lean * Transform3D(Basis(), Vector3(s * (w - 0.085), 0.0185, -h + 0.075)), 0.026, 0.014, IRON_L, 14)
	f.grain = 0.0


# A growing horn along pts' curve ctl (four points of a bezier), r wide at its root: ridge on ridge, closer toward the middle,
# the tip smooth. burnt: how black the tip goes.
static func horn(k: Dictionary, ctl: Array, r: float, col: Color, tip: Color, burnt: float, seed: float) -> void:
	var b = S._b(k, "b11_horn")
	b.grain = burnt
	var on := func(t: float) -> Vector3:
		var u := 1.0 - t
		return ctl[0] * u * u * u + ctl[1] * 3.0 * u * u * t + ctl[2] * 3.0 * u * t * t + ctl[3] * t * t * t
	var steps := []   # [t, how far up its ridge 0..1]
	var t := 0.15
	var ring := 0
	while t < 0.66:
		var gap := lerpf(0.05, 0.026, clampf(t / 0.6, 0.0, 1.0)) * (0.8 + 0.45 * S._h(ring, seed))
		for f: float in [0.0, 0.3, 0.68, 0.9]:
			steps.append([t + gap * f, f])
		t += gap
		ring += 1
	for i in 15:
		steps.append([lerpf(t, 1.0, float(i) / 14.0), 0.5])
	var g := []
	var n := 26
	var side := Vector3.UP
	var info := []
	for i in steps.size():
		var tt: float = steps[i][0]
		var q := maxf(tt, 0.0)
		var c: Vector3 = on.call(q) + ((on.call(0.02) as Vector3) - on.call(0.0)).normalized() * minf(tt, 0.0) * 1.9
		var ax: Vector3 = ((on.call(minf(q + 0.01, 1.0)) as Vector3) - on.call(maxf(q - 0.01, 0.0))).normalized()
		side = (side - ax * side.dot(ax)).normalized()
		var up := ax.cross(side)
		var fade := 1.0 - smoothstep(0.5, 0.72, tt)
		var f: float = steps[i][1]
		var ridge := (pow(f, 1.6) - 0.45) * 0.085 * fade * smoothstep(0.17, 0.24, tt) * (0.75 + 0.5 * S._h(floorf(i / 4.0), seed + 0.3))
		var rad := r * pow(1.0 - q, 0.8) * (1.0 + ridge)
		if i == steps.size() - 1:
			rad = 0.0
		elif i == steps.size() - 2:
			rad *= 0.8
		var row := []
		for j in n:
			var a := TAU * j / n
			var lump := 1.0 + 0.012 * sin(a * 3.0 + tt * 9.0) + 0.02 * ridge * 10.0 * sin(a + i * 0.4)
			row.append(c + (side * cos(a) * 1.04 + up * sin(a) * 0.95) * rad * lump)
		g.append(row)
		info.append([q, lerpf(1.0, smoothstep(0.0, 0.75, f), fade)])
	_skin(b, Transform3D(), g, func(i: int, j: int, _p: Vector3, _n: Vector3) -> Array:
		var e: Array = info[i]
		return [Color(col.lerp(tip, smoothstep(0.35, 0.95, e[0])), e[1]), Vector2(float(j) / n, e[0])], seed)
	b.grain = 0.0


# The forged cup a horn sits in on a sloping stone face at root (its way out n): a flange riveted to the stone, an elbow that
# turns from the stone to the horn's way, a rolled lip round the horn at p, where it goes along `along` and is r wide.
static func horn_cup(k: Dictionary, root: Vector3, n: Vector3, p: Vector3, along: Vector3, r: float, wide: float) -> void:
	var b = S._b(k, "b11_iron")
	var on := S._axis(root, n)
	S._spin(b, on, [[wide, -0.02], [wide, 0.012], [wide - 0.009, 0.021], [wide - 0.035, 0.024], [wide - 0.05, 0.034], [wide - 0.075, 0.034]], 40, IRON_L, {"bev": 0.002, "metres": true, "seed": 0.36, "cap": false, "foot": false})
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		S._dome(b, on * Transform3D(Basis(), Vector3(cos(a) * (wide - 0.02), 0.021, sin(a) * (wide - 0.02))), 0.0125, 0.01, IRON_L, 10)
	# (each line of it runs from the stone to the lip on its own curve, so the inside of the bend can't fold over)
	var turn := Basis(n.cross(along).normalized(), n.angle_to(along))
	var g := []
	for i in 10:
		var t := float(i) / 9.0
		var row := []
		for j in 32:
			var d := on.basis.x * cos(TAU * j / 32.0) + on.basis.z * sin(TAU * j / 32.0)
			var p0 := root + n * 0.03 + d * (wide - 0.055)
			var p1 := p + turn * d * r * 1.03
			var far := p0.distance_to(p1) * 0.38
			row.append(p0.bezier_interpolate(p0 + n * far, p1 - along * far, p1, t))
		g.append(row)
	for e: Array in [[0.004, 1.09], [0.01, 1.125], [0.022, 1.14], [0.034, 1.12], [0.039, 1.075], [0.036, 1.045], [0.012, 1.035], [0.004, 1.0], [0.004, 0.86]]:
		var row := []
		for j in 32:
			var d := on.basis.x * cos(TAU * j / 32.0) + on.basis.z * sin(TAU * j / 32.0)
			row.append(p + along * float(e[0]) + turn * d * r * float(e[1]))
		g.append(row)
	_skin(b, Transform3D(), g, func(i: int, j: int, _p: Vector3, _n: Vector3) -> Array:
		return [Color(IRON_L, 0.55 if i in [11, 12, 13] else 1.0), Vector2(float(j) / 32.0 * TAU * r, i * 0.03)], 0.58)


# A squared timber, its middle at xf's origin, w (x) by h (y), l long along z: its arrises burnt away unevenly, bites out of them.
static func timber(b, xf: Transform3D, w: float, h: float, l: float, col: Color, seed: float, ends := 3) -> void:
	var n := maxi(2, roundi(l / 0.27))
	var rows := []
	for i in n + 1:
		var z := (float(i) / n - 0.5) * l
		var e := []
		for c in 4:   # (corners: +x+y, -x+y, -x-y, +x-y)
			var id := i * 4.0 + c
			var d := 0.009 + 0.012 * S._h(id, seed)
			if S._h(id, seed + 0.41) < 0.2 and i > 0 and i < n:
				d += 0.016
			e.append(d)
		var sag := [0.0, 0.0, 0.0, 0.0]
		if i > 0 and i < n:
			for f in 4:
				sag[f] = -0.0045 * S._h(i * 4.0 + f, seed + 0.7)
		var line := []
		var run := 0.0
		for f in 4:   # (faces: +x, +y, -x, -y; each from its first corner to its second)
			var u: Vector3 = [Vector3.RIGHT, Vector3.UP, Vector3.LEFT, Vector3.DOWN][f]
			var v: Vector3 = [Vector3.UP, Vector3.LEFT, Vector3.DOWN, Vector3.RIGHT][f]
			var hu := (w if f % 2 == 0 else h) * 0.5 + float(sag[f])
			var hv := (h if f % 2 == 0 else w) * 0.5
			var e0: float = e[(f + 3) % 4]
			var e1: float = e[f]
			var at := []
			for s: Array in [[-hv + e0, 0.0], [-hv + e0 + 0.022, 1.0], [hv - e1 - 0.022, 1.0], [hv - e1, 0.0]]:
				at.append([u * hu + v * float(s[0]) + Vector3(0, 0, z), u, Color(col, s[1]), Vector2(z, run + hv + float(s[0]))])
			line.append(at)
			run += hv * 2.0
		rows.append(line)
	for i in n:
		for f in 4:
			var a: Array = rows[i][f]
			var d: Array = rows[i + 1][f]
			for j in 3:
				b.quad(xf, a[j], d[j], d[j + 1], a[j + 1], seed)
			var a2: Array = rows[i][(f + 1) % 4]
			var d2: Array = rows[i + 1][(f + 1) % 4]
			var m: Vector3 = ((a[3][1] as Vector3) + (a2[0][1] as Vector3)).normalized()
			var q := []
			for z: Array in [a[3], d[3], d2[0], a2[0]]:
				q.append([z[0], m, z[2], z[3]])
			q[2][3] = Vector2(q[2][3].x, q[1][3].y + 0.02)
			q[3][3] = Vector2(q[3][3].x, q[0][3].y + 0.02)
			b.quad(xf, q[0], q[1], q[2], q[3], seed)
	for e in 2:
		if ends & (1 << e) == 0:
			continue
		var out := Vector3.FORWARD if e == 0 else Vector3.BACK
		var pts := []
		for f in 4:
			var a: Array = rows[0 if e == 0 else n][f]
			pts.append(a[0][0])
			pts.append(a[3][0])
		_flat(b, xf, pts, out, col, func(p: Vector3) -> Vector2: return Vector2(100.0 + p.x, p.y), seed)


# A flat iron strap bent along pts (its width along `wide`), rivets [[place, way out], ...].
static func strap(b, xf: Transform3D, pts: Array, wide: Vector3, w: float, t: float, rivets: Array, seed := 0.3) -> void:
	var from: int = b.v.size()
	S._forge(b, xf, pts, Vector2(w * 0.5, t * 0.5), 0.0015, IRON, {"side": wide, "rub": 0.45, "seed": seed})
	_worn(b, from, func(_p: Vector3, _n: Vector3, c: Color) -> float: return maxf(c.a, 0.86))   # (black from the fire, not worked bright)
	for e: Array in rivets:
		S._dome(b, xf * S._axis(e[0], e[1]), 0.0135, 0.0105, IRON_L, 8)


# The forge's trusses and the bellows' beam. trusses: [x, tie's y0, z0, z1, king post's top]; rafters: [Transform3D, length]; beam: [p0, p1].
# charred: draw the timbers too (the holy looks keep the builder's oak and only get the ironwork).
static func trusses(k: Dictionary, list: Array, rafters: Array, beam: Array, charred: bool, col: Color) -> void:
	var c = S._b(k, "b11_char")
	var ir = S._b(k, "b11_iron")
	var i := 0
	for e: Array in list:
		var x: float = e[0]
		var y0: float = e[1]
		var y1 := y0 + 0.2
		i += 1
		if charred:
			timber(c, S._at(x, y0 + 0.1, (float(e[2]) + float(e[3])) * 0.5), 0.2, 0.2, float(e[3]) - float(e[2]), col, 0.13 * i, 3)
			var kh := float(e[4]) - y1 + 0.03
			timber(c, Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(x, y1 - 0.03 + kh * 0.5, 0)), 0.4, 0.16, kh, col, 0.13 * i + 0.4, 0)
		# the king post's stirrup, under the tie and up its two faces
		for z: float in [-0.13, 0.13]:
			var xf := S._at(x, y0, z)
			var p := []
			for q: Vector2 in [Vector2(0.086, 0.62), Vector2(0.086, 0.26), Vector2(0.106, 0.2), Vector2(0.106, 0.012), Vector2(0.094, -0.006), Vector2(-0.094, -0.006), Vector2(-0.106, 0.012), Vector2(-0.106, 0.2), Vector2(-0.086, 0.26), Vector2(-0.086, 0.62)]:
				p.append(Vector3(q.x, q.y, 0))
			var rv := []
			for s: float in [-1.0, 1.0]:
				for y: float in [0.57, 0.44, 0.31]:
					rv.append([Vector3(s * 0.0895, y, 0), Vector3(s, 0, 0)])
				rv.append([Vector3(s * 0.1095, 0.1, 0), Vector3(s, 0, 0)])
			strap(ir, xf, p, Vector3.BACK, 0.055, 0.008, rv, 0.2 + z)
		# a band round the tie each side
		for z: float in [-1.75, 1.75]:
			var p := []
			for q: Vector2 in [Vector2(0.0, 0.206), Vector2(0.094, 0.206), Vector2(0.106, 0.194), Vector2(0.106, 0.006), Vector2(0.094, -0.006), Vector2(-0.094, -0.006), Vector2(-0.106, 0.006), Vector2(-0.106, 0.194), Vector2(-0.094, 0.206), Vector2(0.0, 0.206)]:
				p.append(Vector3(q.x, q.y, 0))
			var rv := []
			for s: float in [-1.0, 1.0]:
				rv.append([Vector3(s * 0.1095, 0.1, 0), Vector3(s, 0, 0)])
			strap(ir, S._at(x, y0, z), p, Vector3.BACK, 0.06, 0.008, rv, 0.6 + z * 0.1)
	if charred:
		for r: Array in rafters:
			i += 1
			timber(c, r[0], 0.12, 0.2, r[1], col, fposmod(0.17 * i, 1.0))
		var p0: Vector3 = beam[0]
		var p1: Vector3 = beam[1]
		var s := p1 - p0
		timber(c, Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT), (p0 + p1) * 0.5), s.z, s.y, s.x, col, 0.91, 3)


# ---------------------------------------------------------------- the pawn shop

# A flat panel w by h facing +z, its back at xf's origin, t thick, its arrises eased and worn (painted joinery, sheet steel).
static func panel(b, xf: Transform3D, w: float, h: float, t: float, col: Color, seed: float, bev := 0.0025, round_corner := 0.0, foot := true) -> void:
	var ring: Array = S._soft_rect(w, h, round_corner, 3) if round_corner > 0.0 else S._rect(w, h)
	S._cast(b, xf * Transform3D(S.WALL, Vector3.ZERO), ring, [[0.0, 0.0], [0.0, t], [minf(w, h) * 0.3, t]], col, {"bev": bev, "fade": 0.012, "metres": true, "seed": seed, "foot": foot})


# A moulding round a rectangle w by h (its outer size) facing +z, mitred: prof [[how far in, z, alpha], ...] from the outside in.
static func frame(b, xf: Transform3D, w: float, h: float, prof: Array, col: Color, seed: float, smooth := false) -> void:
	for s in 4:
		var turn := Basis(Vector3.BACK, PI * 0.5 * s)
		var half := (w if s % 2 == 0 else h) * 0.5
		var up := (h if s % 2 == 0 else w) * 0.5
		var run := 0.0
		var ns := []
		for i in prof.size() - 1:
			var d := Vector2(float(prof[i + 1][0]) - float(prof[i][0]), float(prof[i + 1][1]) - float(prof[i][1])).normalized()
			ns.append(Vector3(0, d.y, d.x))   # (out from the moulding: in is -y here)
		for i in prof.size() - 1:
			var a: Array = prof[i]
			var e: Array = prof[i + 1]
			var next := run + Vector2(float(a[0]), float(a[1])).distance_to(Vector2(float(e[0]), float(e[1])))
			var n0: Vector3 = ((ns[maxi(i - 1, 0)] as Vector3) + ns[i]).normalized() if smooth else ns[i]
			var n1: Vector3 = ((ns[mini(i + 1, ns.size() - 1)] as Vector3) + ns[i]).normalized() if smooth else ns[i]
			var q := []
			for z: Array in [[-1.0, a, n0, run], [1.0, a, n0, run], [1.0, e, n1, next], [-1.0, e, n1, next]]:
				var p: Array = z[1]
				var x := float(z[0]) * (half - float(p[0]))
				q.append([turn * Vector3(x, up - float(p[0]), p[1]), turn * (z[2] as Vector3), Color(col, p[2]), Vector2(x, z[3])])
			b.quad(xf, q[0], q[1], q[2], q[3], seed + 0.11 * s)
			run = next


# A flat ring from r0 to r1 lying z off a face, its edge closed.
static func _washer(b, xf: Transform3D, r0: float, r1: float, z: float, n: int, col: Color) -> void:
	for i in n:
		var a := Vector3(cos(TAU * i / n), sin(TAU * i / n), 0)
		var d := Vector3(cos(TAU * (i + 1) / n), sin(TAU * (i + 1) / n), 0)
		var up := Vector3(0, 0, z)
		var q := []
		for p: Vector3 in [a * r1 + up, d * r1 + up, d * r0 + up, a * r0 + up]:
			q.append([p, Vector3.BACK, col, Vector2(p.x, p.y)])
		b.quad(xf, q[0], q[1], q[2], q[3])
		b.quad(xf, [a * r1, a, col, Vector2.ZERO], [d * r1, d, col, Vector2.ZERO], [d * r1 + up, d, col, Vector2.ZERO], [a * r1 + up, a, col, Vector2.ZERO])


# The claim board on the back room's side wall: hooks on slats in a frame, most with their numbered tags, and its sign over it.
# xf: on the wall, facing out, its middle; text(string, transform, height, width): the shop's own lettering.
static func claim_board(k: Dictionary, xf: Transform3D, w: float, h: float, sign_text: String, c: Dictionary, back: Color, text: Callable) -> void:
	var b = S._b(k, "x_lacquer")
	var brass := Color(0.72, 0.54, 0.26, 0.25)
	panel(b, xf, w - 0.03, h - 0.03, 0.01, back, 0.31, 0.0)
	var rim: Color = c["edge"]
	frame(b, xf, w, h, [[0.0, 0.0, 1.0], [0.0, 0.02, 0.6], [0.003, 0.024, 0.0], [0.014, 0.026, 1.0], [0.02, 0.0215, 0.5], [0.034, 0.0215, 1.0], [0.04, 0.017, 0.0], [0.044, 0.009, 1.0]], rim.darkened(0.25), 0.6)
	var rows := 7
	var cols := 11
	var st = S._b(k, "x_steel")
	for r in rows:
		var y := lerpf(h * 0.5 - 0.13, -h * 0.5 + 0.165, float(r) / (rows - 1))
		panel(b, xf * Transform3D(Basis(), Vector3(0, y, 0.009)), w - 0.1, 0.034, 0.01, back.lightened(0.09), 0.1 + r * 0.09, 0.002)
		for q in cols:
			var id := r * cols + q
			var x := lerpf(-w * 0.5 + 0.13, w * 0.5 - 0.13, float(q) / (cols - 1))
			var at := xf * Transform3D(Basis(), Vector3(x, y, 0.019))
			_washer(st, at, 0.0, 0.0056, 0.0012, 7, brass)
			S._round(st, at, [Vector3(0, 0, 0), Vector3(0, 0, 0.012), Vector3(0, -0.006, 0.0175), Vector3(0, -0.0125, 0.0145), Vector3(0, -0.0125, 0.0085)], [0.0017, 0.0017, 0.0017, 0.0016, 0.0], 4, brass, {"uv": 1})
			var many := 0 if S._h(id, 0.3) < 0.33 else (1 if S._h(id, 0.3) < 0.86 else 2)
			for e in many:
				var lean := (S._h(id, 0.7 + e) - 0.5) * (0.22 + 0.4 * e)
				var hang := at * Transform3D(Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, 0.03), Vector3(0, -0.0118, 0.0128 if many == 1 else [0.0143, 0.0088][e]))   # (two on a hook hang 5.5 mm apart)
				var tone := S._h(id, 1.9 + e)
				var card := Color(0.87, 0.74, 0.5).lerp(Color(0.93, 0.88, 0.76), tone)
				if S._h(id, 4.4) < 0.12:
					card = (c["ink"] as Color).lightened(0.12)
				var tag := []
				for p: Vector2 in [Vector2(-0.027, 0.078), Vector2(0.027, 0.078), Vector2(0.027, 0.002), Vector2(0.015, -0.0105), Vector2(-0.015, -0.0105), Vector2(-0.027, 0.002)]:
					tag.append(p)
				S._cast(b, hang * Transform3D(S.WALL, Vector3(0, 0.0, -0.0009)), S._outline(tag), [[0.0, 0.0], [0.0, 0.0011]], card, {"bev": 0.0, "metres": true, "seed": tone, "al": 1.0})
				_washer(st, hang * Transform3D(Basis(), Vector3(0, -0.0008, 0.0)), 0.003, 0.0062, 0.0009, 9, brass)
				if e == 0:
					text.call(str(101 + int(S._h(id, 2.2 + e) * 898.0)), hang * Transform3D(Basis(), Vector3(0, -0.049, 0.0009)), 0.024, 0.044, (c["ink"] as Color).darkened(0.1) if card.r > 0.8 else Color(0.95, 0.92, 0.84))
	# the sign over it
	var sx := xf * Transform3D(Basis(), Vector3(0, h * 0.5 + 0.35, 0))
	var sw := 1.36
	panel(b, sx, sw - 0.03, 0.31, 0.016, c["board"], 0.45, 0.0)
	frame(b, sx, sw, 0.34, [[0.0, 0.0, 1.0], [0.0, 0.022, 0.5], [0.003, 0.026, 0.0], [0.022, 0.026, 1.0], [0.027, 0.022, 0.0], [0.031, 0.0155, 1.0]], rim, 0.2)
	text.call(sign_text, sx * Transform3D(Basis(), Vector3(0, -0.07, 0.0215)), 0.14, sw - 0.16, c["ink"])   # (5.5 mm off its board)
	for s: float in [-1.0, 1.0]:
		for y: float in [-0.12, 0.12]:
			S._dome(st, sx * Transform3D(S.WALL, Vector3(s * (sw * 0.5 - 0.0125), y + 0.0, 0.0258)), 0.0055, 0.003, brass, 8)


# A strip light on a ceiling, long along x, `at` the ceiling's own height: a spine that hides the ballast, sloping enamel wings, a
# pressed plate and two lampholders at each end, two tubes with their caps and pins, a wire guard. neon: the shop's own steady glow
# (unshaded: the tubes, and what of the wings they light).
static func strip_light(k: Dictionary, neon: SurfaceTool, at: Vector3, w: float, d: float, glow: Color, coat: Color) -> void:
	var P = load("res://scripts/kitchen_parts.gd")
	var CP = load("res://scripts/classic_props.gd")
	var xf := Transform3D(Basis(), at)
	var b = S._b(k, "x_paint")
	var st = S._b(k, "x_steel")
	var hw := w * 0.5
	var hd := d * 0.5
	# the outside: spine and wings, one folded sheet
	var sec := [[0.036, 0.0], [0.036, -0.02], [hd - 0.004, -0.058], [hd, -0.0605], [hd, -0.07], [hd - 0.006, -0.0715]]
	for s: float in [-1.0, 1.0]:
		for i in sec.size() - 1:
			var a: Array = sec[i]
			var e: Array = sec[i + 1]
			var n := Vector3(0, float(e[0]) - float(a[0]), s * (float(a[1]) - float(e[1]))).normalized()
			var q := []
			for z: Array in [[-hw, a], [hw, a], [hw, e], [-hw, e]]:
				q.append([Vector3(z[0], z[1][1], s * float(z[1][0])), n, Color(coat, 0.6), Vector2(z[0], z[1][0])])
			b.quad(xf, q[0], q[1], q[2], q[3], 0.3)
	# the inside, lit by the tubes: brightest over them
	var lit := func(z: float, y: float) -> Color:
		var near := minf(Vector2(z - 0.05, y + 0.052).length(), Vector2(z + 0.05, y + 0.052).length())
		return Color(glow.r, glow.g, glow.b) * lerpf(0.74, 0.36, clampf((near - 0.012) / 0.05, 0.0, 1.0)) * Color(1, 1, 1, 0) + Color(0, 0, 0, 1)
	var under := [[hd - 0.006, -0.0715], [hd - 0.0065, -0.0635], [0.078, -0.0525], [0.05, -0.0345], [0.03, -0.0265], [0.0, -0.028], [-0.03, -0.0265], [-0.05, -0.0345], [-0.078, -0.0525], [-hd + 0.0065, -0.0635], [-hd + 0.006, -0.0715]]
	for i in under.size() - 1:
		var a: Array = under[i]
		var e: Array = under[i + 1]
		var p := []
		for z: Array in [[-hw + 0.004, a], [hw - 0.004, a], [hw - 0.004, e], [-hw + 0.004, e]]:
			p.append(xf * Vector3(z[0], z[1][1], z[1][0]))
		var c0: Color = lit.call(a[0], a[1])
		var c1: Color = lit.call(e[0], e[1])
		var mid := Vector3(0, float(e[0]) - float(a[0]), float(a[1]) - float(e[1])) * (-1.0)
		if mid.y > 0.0:
			mid = -mid
		CP._quad(neon, p[0], p[1], p[2], p[3], c0.lerp(c1, 0.5), mid.normalized())
	# the end plates, each with its knock-out and screw
	for s: float in [-1.0, 1.0]:
		var pl := []
		for e: Array in sec.slice(0, 5):
			pl.append(Vector2(float(e[0]) + (0.002 if float(e[0]) > 0.05 else 0.001), -float(e[1]) - 0.0002))
		pl.append(Vector2(hd + 0.002, 0.0745))
		var ring := []
		for p: Vector2 in pl:
			ring.append(p)
		for i in range(pl.size() - 1, -1, -1):
			ring.append(Vector2(-pl[i].x, pl[i].y))
		# (ring: x across, y down; stood out along s x)
		var bas := Basis(Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(0, -1, 0))
		S._cast(b, xf * Transform3D(bas, Vector3(s * (hw - 0.001), 0, 0)), S._outline(ring), [[0.0, 0.0], [0.0, 0.004]], coat.lightened(0.05), {"bev": 0.0012, "al": 0.7, "seed": 0.5 + s * 0.1})
		var face := xf * Transform3D(Basis(Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(0, -1, 0)), Vector3(s * (hw + 0.003), -0.03, 0))
		S._press(b, face, S._circle(0.012, 12), [[0.0, -0.0005, 0.0, 0.5, 0.0], [0.0, 0.0008, 0.5, 0.5, 0.0], [0.001, 0.0008, 1.0, 0.5, 0.0]], coat.darkened(0.2), {"seed": 0.2})
		S._dome(st, face * Transform3D(Basis(), Vector3(0.05, 0.0, 0.021)), 0.004, 0.0022, S.STEEL, 7)
		# lampholders, and the tubes' metal caps on their pins
		var pk = S._b(k, "x_plastic")
		for z: float in [-0.05, 0.05]:
			var foot := xf * Transform3D(Basis(), Vector3(s * (hw - 0.012), -0.052, z))
			var hold := S._outline([Vector2(-0.0125, -0.026), Vector2(0.0125, -0.026), Vector2(0.0125, 0.006), Vector2(0.009, 0.0125), Vector2(-0.009, 0.0125), Vector2(-0.0125, 0.006)])
			S._cast(pk, foot * Transform3D(Basis(Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(0, -1, 0)), Vector3(-s * 0.006, 0, 0)), hold, [[0.0, 0.0], [0.0, 0.012]], Color(0.86, 0.85, 0.8, 0.5), {"bev": 0.0015, "al": 0.5, "foot": true})
			S._spin(st, foot * S._axis(Vector3(-s * 0.026, 0, 0), Vector3(s, 0, 0)), [[0.0118, 0.0], [0.0128, 0.0], [0.0128, 0.016], [0.0, 0.0185]], 12, S.STEEL, {"al": 0.2, "bev": 0.0, "cap": false, "metres": true, "foot": false})
	for z: float in [-0.05, 0.05]:
		P.tube(neon, [xf * Vector3(-hw + 0.037, -0.052, z), xf * Vector3(hw - 0.037, -0.052, z)], 0.0122, glow, 12, 0)
		# (burnt a little brown at each end)
		for s: float in [-1.0, 1.0]:
			P.tube(neon, [xf * Vector3(s * (hw - 0.062), -0.052, z), xf * Vector3(s * (hw - 0.0365), -0.052, z)], 0.0125, Color(glow.r * 0.8, glow.g * 0.68, glow.b * 0.5, 1.0), 12, 0)
	# the guard: hoops hooked over the wings' lips, two long wires under them
	var wire := Color(0.62, 0.62, 0.6, 0.15) if coat.get_luminance() > 0.3 else Color(0.34, 0.33, 0.33, 0.2)
	for i in 6:
		var x := lerpf(-hw + 0.12, hw - 0.12, float(i) / 5.0)
		S._round(st, xf * Transform3D(Basis(), Vector3(x, 0, 0)), [Vector3(0, -0.059, -hd - 0.002), Vector3(0, -0.071, -hd - 0.002), Vector3(0, -0.0775, -hd + 0.012), Vector3(0, -0.0785, 0), Vector3(0, -0.0775, hd - 0.012), Vector3(0, -0.071, hd + 0.002), Vector3(0, -0.059, hd + 0.002)], 0.0017, 4, wire, {"uv": 1, "side": Vector3.RIGHT})
	for z: float in [-0.055, 0.0, 0.055]:
		S._round(st, xf, [Vector3(-hw + 0.115, -0.0812, z), Vector3(hw - 0.115, -0.0812, z)], 0.0015, 5, wire, {"ends": [1, 1], "uv": 1, "side": Vector3.UP})


# The hanging window sign as a thing that was made: a shallow steel tray (its face to the street, +z, the shop's lettering and
# tubes go on it), and on its back the turned-in rim, two hanging straps with eye bolts, the transformer with its vents and plate,
# the tubes' ends in rubber boots, their leads, the flex up one wire to a ceiling rose, a pull switch.
static func open_sign(k: Dictionary, at: Vector3, w: float, h: float, face: Color, hang: float, ceiling: float, tube_ends: Array) -> void:
	var b = S._b(k, "x_paint")
	var st = S._b(k, "x_steel")
	var pk = S._b(k, "x_plastic")
	var xf := Transform3D(Basis(), at)
	var bk := Transform3D(Basis(Vector3.UP, PI), at)   # (its back: +z here faces the room)
	var body := Color(face.r, face.g, face.b, 0.6)
	# (5 mm and more between the tray and what lies on it, before and behind; its rim stands on its back)
	S._cast(b, xf * Transform3D(S.WALL, Vector3(0, 0, -0.0045)), S._soft_rect(w, h, 0.02, 4), [[0.0, 0.0], [0.0, 0.011]], body, {"bev": 0.003, "al": 0.7, "seed": 0.21, "foot": true})
	var back := face.lerp(Color(0.4, 0.4, 0.41), 0.55)
	back.a = 0.35
	frame(b, bk * Transform3D(Basis(), Vector3(0, 0, 0.008)), w - 0.004, h - 0.004, [[0.0, -0.0035, 0.35], [0.0, 0.0115, 0.35], [0.002, 0.0135, 0.35], [0.018, 0.0135, 0.35], [0.019, 0.0115, 0.35], [0.019, 0.0, 0.35]], back, 0.4)
	panel(b, bk * Transform3D(Basis(), Vector3(0, 0, 0.0075)), w - 0.02, h - 0.02, 0.0024, back.darkened(0.12), 0.77, 0.0, 0.0, false)
	for s: float in [-1.0, 1.0]:
		# a strap down the back, an eye bolt at its top the wire is twisted through
		var x := s * hang
		panel(b, bk * Transform3D(Basis(), Vector3(x, 0, 0.0095)), 0.034, h - 0.03, 0.0065, back.lightened(0.08), 0.5 + 0.1 * s, 0.0015)
		for y: float in [-0.1, 0.0, 0.1]:
			S._hexbolt(k, bk * Transform3D(S.WALL, Vector3(x, y, 0.016)), 0.0055)
		var eye := []
		for i in 11:
			var a := -PI * 0.5 + TAU * i / 10.0
			eye.append(Vector3(cos(a) * 0.011, 0.012 + sin(a) * 0.011, 0))
		S._round(st, xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, h * 0.5 + 0.004, 0)), eye, 0.0028, 6, S.STEEL_D, {"uv": 1, "side": Vector3.BACK})
		S._round(st, xf, [Vector3(x, h * 0.5 - 0.004, 0), Vector3(x, h * 0.5 + 0.008, 0)], 0.0034, 7, S.STEEL_D, {"uv": 1, "ends": [1, 1], "side": Vector3.RIGHT})
		# (the wire's end wound back round itself)
		var turns := []
		for i in 25:
			var a := TAU * i / 6.0
			turns.append(Vector3(x + cos(a) * 0.0045, h * 0.5 + 0.03 + i * 0.0016, sin(a) * 0.0045))
		S._round(st, xf, turns, 0.0014, 4, S.STEEL, {"uv": 1, "ends": [1, 1]})
		S._spin(st, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(at.x + x, ceiling, at.z)), [[0.026, -0.001], [0.026, 0.004], [0.02, 0.009], [0.008, 0.012], [0.0055, 0.022], [0.0, 0.022]], 16, S.STEEL_D, {"bev": 0.0008, "al": 0.2, "metres": true})
	# the transformer: a lidded steel box, vent slots, its rating plate, a cable gland each end
	var tz := 0.0095
	var tr := bk * Transform3D(Basis(), Vector3(0, 0.0, tz))
	var tc := Color(0.24, 0.25, 0.26, 0.5) if face.get_luminance() < 0.06 else Color(0.62, 0.64, 0.66, 0.6)
	S._cast(b, tr * Transform3D(S.WALL, Vector3.ZERO), S._soft_rect(0.3, 0.13, 0.008, 3), [[0.0, 0.0], [0.0, 0.04], [-0.003, 0.0405], [-0.003, 0.0495], [0.001, 0.0525], [0.03, 0.0525]], tc, {"bev": 0.001, "al": 0.5, "seed": 0.63})
	for i in 7:
		panel(pk, tr * Transform3D(Basis(), Vector3(-0.125 + i * 0.0135, 0.0, 0.0522)), 0.0048, 0.07, 0.0056, Color(0.02, 0.02, 0.022, 0.1), 0.1, 0.0, 0.002, false)
	# (the plate and its printed bars are one sheet cut in cells, edge to edge: nothing lies on anything)
	var pz := 0.0582
	var plate := Color(0.74, 0.73, 0.7, 0.15)
	var xs := [0.006, 0.019, 0.093, 0.105, 0.118]
	var ys := [0.039, 0.031, 0.023, 0.01775, 0.01325, 0.00625, 0.00175, -0.00525, -0.00975, -0.023]
	for r in ys.size() - 1:
		for i in xs.size() - 1:
			var bar := r % 2 == 1 and i > 0 and i < (2 if r % 4 == 3 else 3)
			var tint := plate if not bar else (Color(0.62, 0.1, 0.07, 0.2) if r == 1 else Color(0.14, 0.13, 0.13, 0.1))
			var q := []
			for z: Vector2 in [Vector2(xs[i], ys[r + 1]), Vector2(xs[i + 1], ys[r + 1]), Vector2(xs[i + 1], ys[r]), Vector2(xs[i], ys[r])]:
				q.append([Vector3(z.x, z.y, pz), Vector3.BACK, tint, z])
			(pk if bar else st).quad(tr, q[0], q[1], q[2], q[3], 0.2)
	for s in 4:
		var turn := Basis(Vector3.BACK, PI * 0.5 * s)
		var hx := 0.056 if s % 2 == 0 else 0.031
		var hy := 0.031 if s % 2 == 0 else 0.056
		var q := []
		for z: Vector2 in [Vector2(-hx, 0.0522), Vector2(hx, 0.0522), Vector2(hx, pz), Vector2(-hx, pz)]:
			q.append([Vector3(0.062, 0.008, 0.0) + turn * Vector3(z.x, hy, z.y), turn * Vector3.UP, plate, Vector2(z.x, z.y)])
		st.quad(tr, q[0], q[1], q[2], q[3], 0.2)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			S._dome(st, tr * Transform3D(S.WALL, Vector3(sx * 0.14, sy * 0.055, 0.052)), 0.0042, 0.0022, S.STEEL, 7)
		S._spin(pk, tr * S._axis(Vector3(sx * 0.149, 0.03, 0.022), Vector3(sx, 0, 0)), [[0.0095, 0.0], [0.0095, 0.008], [0.0075, 0.01], [0.0068, 0.02], [0.0, 0.021]], 10, Color(0.05, 0.05, 0.055, 0.3), {"al": 0.3, "bev": 0.0005})
	# where the glass comes through: a rubber boot on each end, and its lead to the transformer
	for i in tube_ends.size():
		var e: Vector2 = tube_ends[i]
		var p := Vector3(-e.x, e.y, 0.0095)
		S._spin(pk, bk * Transform3D(S.WALL, p), [[0.017, 0.0], [0.016, 0.004], [0.011, 0.006], [0.0105, 0.022], [0.0085, 0.026], [0.0, 0.027]], 12, Color(0.07, 0.068, 0.07, 0.2), {"al": 0.25, "bev": 0.0006})
		var sx := signf(p.x)
		var goal := Vector3(sx * 0.168, 0.03, tz + 0.022)
		var start := p + Vector3(0, 0, 0.024)
		var pts := []
		for q in 9:
			var t := float(q) / 8.0
			pts.append(start.bezier_interpolate(start + Vector3(0, 0, 0.022), goal + Vector3(sx * 0.07, -0.02 if e.y < 0.0 else 0.0, 0.0), goal, t))
		S._round(pk, bk, pts, 0.0036, 6, Color(0.1, 0.095, 0.095, 0.35) if i % 2 == 0 else Color(0.55, 0.09, 0.07, 0.35), {"uv": 1})
	# the flex: out of the box, up beside the wire, tied to it, to the ceiling
	var fx := -hang
	var flex := [Vector3(-0.09, 0.062, tz + 0.02), Vector3(-0.09, 0.09, tz + 0.021), Vector3(-0.13, 0.125, tz + 0.016), Vector3(-0.25, 0.15, tz + 0.01), Vector3(fx + 0.02, 0.19, 0.01), Vector3(fx + 0.007, 0.26, 0.008), Vector3(fx + 0.009, 0.7, 0.007), Vector3(fx + 0.0065, 1.2, 0.007), Vector3(fx + 0.009, ceiling - at.y - 0.02, 0.006), Vector3(fx + 0.009, ceiling - at.y + 0.002, 0.006)]
	S._round(pk, bk, flex, 0.0034, 6, Color(0.045, 0.045, 0.05, 0.3), {"uv": 1})
	for y: float in [0.34, 0.8, 1.3, 1.75]:
		S._spin(pk, bk * Transform3D(Basis(), Vector3(fx + 0.004, y, 0.003)), [[0.0085, 0.0], [0.0092, 0.003], [0.0085, 0.006]], 9, Color(0.6, 0.6, 0.58, 0.3), {"al": 0.3, "bev": 0.0, "foot": true})
	# the pull switch
	S._spin(st, tr * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.1, -0.064, 0.024)), [[0.008, 0.0], [0.008, 0.006], [0.0045, 0.008], [0.0045, 0.013], [0.0, 0.0135]], 10, S.STEEL, {"al": 0.2, "bev": 0.0005, "metres": true})
	for i in 14:
		S._spin(st, tr * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.1, -0.0775 - i * 0.0052, 0.024)), [[0.0, 0.0], [0.0021, 0.0012], [0.0021, 0.0034], [0.0, 0.0046]], 5, Color(0.72, 0.56, 0.3, 0.2), {"al": 0.3, "bev": 0.0, "metres": true})
	S._spin(pk, tr * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.1, -0.149, 0.024)), [[0.0, 0.0], [0.004, 0.001], [0.0052, 0.012], [0.0066, 0.017], [0.004, 0.021], [0.0, 0.0215]], 10, Color(0.75, 0.12, 0.09, 0.6), {"al": 0.6, "bev": 0.0})


# ---------------------------------------------------------------- the corner shop

# A tiered display stand, painted joinery: each step a carcass of stiles, rails and raised panels in gilt beads, its corners eased,
# a gilt rope under the nosed edge of its top. at: the floor under its middle; tiers [[wide, deep, top's height], ...]; foot: the plinth's top.
static func tier_stand(k: Dictionary, at: Vector3, tiers: Array, foot: float, col: Color, gold: Color, seed: float) -> void:
	var b = S._b(k, "x_lacquer")
	var g = S._b(k, "h_gilt")
	var xf := Transform3D(Basis(), Vector3(at.x, 0, at.z))
	var leaf := gold.lightened(0.3)   # (upright gilding mirrors the dark floor)
	var y0 := foot
	for i in tiers.size():
		var w: float = tiers[i][0]
		var d: float = tiers[i][1]
		var y1: float = tiers[i][2]
		var sd := fposmod(seed + 0.29 * i, 1.0)
		# the top: a board with a rounded nose, 8 mm proud all round
		S._press(b, xf, S._rect(w + 0.016, d + 0.016), [[0.0, y1 - 0.0075, 0.0, 0.15, 0.0], [0.002, y1 - 0.0022, 0.5, 0.0, 0.0], [0.0075, y1, 1.0, 0.05, 0.0], [0.03, y1, 1.0, 1.0, 0.0]], col.lightened(0.02), {"seed": sd, "metres": true})
		for s in 4:
			var turn := Basis(Vector3.UP, PI * 0.5 * s)
			var wide := w if s % 2 == 0 else d
			var out := (d if s % 2 == 0 else w) * 0.5
			var side := xf * Transform3D(turn, turn * Vector3(0, 0, out))   # (its x along the side, its z out)
			# its edge in the shelves' gold paint, a gilt rope under it
			var lip := []
			for e: Vector2 in [Vector2(-1.0, -0.027), Vector2(1.0, -0.027), Vector2(1.0, -0.0075), Vector2(-1.0, -0.0075)]:
				lip.append([Vector3(e.x * (wide * 0.5 + 0.008), y1 + e.y, 0.008), Vector3.BACK, Color(gold, 1.0), Vector2(e.x * wide * 0.5, e.y)])
			b.quad(side, lip[0], lip[1], lip[2], lip[3], sd)
			var prev := []
			for e: Array in [[0.0074, -0.027, 1.0, Vector2(0.3, -1.0)], [0.0068, -0.0345, 0.0, Vector2(0.9, -0.45)], [0.0, -0.041, -1.0, Vector2(0.5, -0.85)]]:
				var n := Vector3(0, (e[3] as Vector2).y, (e[3] as Vector2).x).normalized()
				var line := []
				for x: float in [-1.0, 1.0]:
					var hx := x * (wide * 0.5 + float(e[0]))
					line.append([Vector3(hx, y1 + float(e[1]), e[0]), n, Color(leaf, 0.35), Vector2(hx, e[2])])
				if not prev.is_empty():
					g.quad(side, prev[0], prev[1], line[1], line[0], sd)
				prev = line
			# the carcass: chamfered corners, stiles, rails, panels
			var c := 0.005
			var hw := wide * 0.5 - c
			var q := []
			for e: Array in [[hw, y0, 0.0], [wide * 0.5, y0, -c], [wide * 0.5, y1 - 0.03, -c], [hw, y1 - 0.03, 0.0]]:
				q.append([Vector3(e[0], e[1], e[2]), Vector3(1, 0, 1).normalized(), Color(col, 0.0), Vector2(e[1], e[2])])
			b.quad(side, q[0], q[1], q[2], q[3], sd)
			var count := 2 if wide > 1.0 else 1
			var stile := 0.05 if wide > 0.4 else 0.036
			var rail := 0.036
			var lo := y0 + (0.03 if i == 0 else 0.022) + rail   # (over the base moulding, or the step below)
			var hi := y1 - 0.041 - rail
			var face := func(x0: float, x1: float, ya: float, yb: float, up: bool) -> void:
				var p := []
				for e: Vector2 in [Vector2(x0, ya), Vector2(x1, ya), Vector2(x1, yb), Vector2(x0, yb)]:
					p.append([Vector3(e.x, e.y, 0), Vector3.BACK, Color(col, 1.0), Vector2(e.y, e.x) if up else Vector2(e.x, e.y)])
				b.quad(side, p[0], p[1], p[2], p[3], fposmod(sd + 0.17 * s + (0.31 if up else 0.0), 1.0))
			var step := (hw * 2.0 - stile) / count
			for m in count + 1:
				face.call(-hw + step * m, -hw + step * m + stile, y0, y1 - 0.03, true)
			for m in count:
				var x0 := -hw + step * m + stile
				var x1 := -hw + step * (m + 1)
				face.call(x0, x1, y0, lo, false)
				face.call(x0, x1, hi, y1 - 0.03, false)
				var mid := side * Transform3D(Basis(), Vector3((x0 + x1) * 0.5, (lo + hi) * 0.5, 0))
				var pw := x1 - x0
				var ph := hi - lo
				frame(b, mid, pw, ph, [[0.0, 0.0, 0.0], [0.009, -0.009, 0.75]], col.darkened(0.06), sd)
				frame(g, mid, pw, ph, [[0.009, -0.009, 0.0], [0.012, -0.0045, 0.0], [0.0155, -0.009, 0.0]], leaf, sd, true)
				var bev := minf(0.03, minf(pw, ph) * 0.2)
				frame(b, mid, pw, ph, [[0.0155, -0.009, 1.0], [0.0155 + bev, -0.003, 0.25]], col.darkened(0.02), sd)
				var fx := pw * 0.5 - 0.0155 - bev
				var fy := ph * 0.5 - 0.0155 - bev
				var p := []
				for e: Vector2 in [Vector2(-fx, -fy), Vector2(fx, -fy), Vector2(fx, fy), Vector2(-fx, fy)]:
					p.append([Vector3(e.x, e.y, -0.003), Vector3.BACK, Color(col, 1.0), e])
				b.quad(mid, p[0], p[1], p[2], p[3], fposmod(sd + 0.5, 1.0))
			if i == 0:   # (a base moulding, its underside closed)
				prev = []
				for e: Array in [[-0.05, y0, 1.0, Vector2(0.0, -1.0)], [0.009, y0, 0.2, Vector2(0.0, -1.0)], [0.009, y0, 0.1, Vector2(1.0, 0.0)], [0.009, y0 + 0.017, 0.0, Vector2(1.0, 0.1)], [0.0, y0 + 0.03, 0.8, Vector2(0.6, 0.8)]]:
					var n := Vector3(0, (e[3] as Vector2).y, (e[3] as Vector2).x).normalized()
					var line := []
					for x: float in [-1.0, 1.0]:
						line.append([Vector3(x * (wide * 0.5 + float(e[0])), e[1], e[0]), n, Color(col.darkened(0.05), e[2]), Vector2(x * wide * 0.5, float(e[0]) + float(e[1]))])
					if not prev.is_empty():
						b.quad(side, prev[0], prev[1], line[1], line[0], sd)
					prev = line
		y0 = y1 - 0.0005


# ---------------------------------------------------------------- the demon store's velvet

# The way round a line of corners (Vector2 x, z; what is outside lies to the left of it), each corner rounded by r:
# [[place, outward, metres along], ...]. closed: its last corner joins its first.
static func _walk(corners: Array, r: float, closed: bool, n := 3) -> Array:
	var m := corners.size()
	var out := []
	for i in m:
		var c: Vector2 = corners[i]
		var din: Vector2 = (c - (corners[(i - 1 + m) % m] as Vector2)).normalized()
		var dout: Vector2 = ((corners[(i + 1) % m] as Vector2) - c).normalized()
		if not closed and i == 0:
			din = dout
		if not closed and i == m - 1:
			dout = din
		var na := Vector2(din.y, -din.x)
		var nb := Vector2(dout.y, -dout.x)
		if na.dot(nb) > 0.999:
			out.append([c, na, 0.0])
			continue
		var mid := c - (na + nb) * r
		for j in n + 1:
			var d := na.rotated(na.angle_to(nb) * j / n)
			out.append([mid + d * r, d, 0.0])
	if closed:
		out.append([out[0][0], out[0][1], 0.0])
	for i in range(1, out.size()):
		out[i][2] = float(out[i - 1][2]) + (out[i][0] as Vector2).distance_to(out[i - 1][0])
	return out


static func _on_walk(way: Array, s: float) -> Array:
	for i in range(1, way.size()):
		var a: Array = way[i - 1]
		var e: Array = way[i]
		if s <= float(e[2]) or i == way.size() - 1:
			var f := clampf((s - float(a[2])) / maxf(float(e[2]) - float(a[2]), 0.00001), 0.0, 1.0)
			return [(a[0] as Vector2).lerp(e[0], f), (a[1] as Vector2).lerp(e[1], f).normalized()]
	return [way[0][0], way[0][1]]


# Velvet hung in folds along a way from y1 down to y0: wide soft waves (the fine folds are the cloth's own, in the shader), shallow
# where it is gathered in at the top. closed: the folds meet themselves.
static func _skirt(b, way: Array, y0: float, y1: float, pitch: float, amp: Vector2, col: Color, seed: float, closed := false) -> void:
	var ln: float = way[way.size() - 1][2]
	var folds := maxi(2, roundi(ln / pitch))
	var steps := 4
	b.grain = 2.0
	var prev := []
	var many := folds * steps
	for i in many + 1:
		var f := float(i) / steps
		var bend := 0.0 if closed and i == many else 0.16 * sin(f * 2.4 + seed * 20.0)
		if i == 0 or i == many:
			bend = 0.0
		var s := clampf((f + bend) / folds, 0.0, 1.0) * ln
		var e := _on_walk(way, s)
		var p: Vector2 = e[0]
		var o: Vector2 = e[1]
		var t := Vector2(-o.y, o.x)
		var big := 0.75 + 0.25 * sin(floorf(f + 0.5) * 2.1 + seed * 9.0)
		var line := []
		for z: Array in [[y0, amp.y], [y1, amp.x]]:
			var a: float = float(z[1]) * big
			var off := a * cos(TAU * f)
			var slope := -a * sin(TAU * f) * TAU / pitch
			var nn := (o - t * slope).normalized()
			var q := p + o * off
			line.append([Vector3(q.x, z[0], q.y), Vector3(nn.x, 0.0, nn.y), col, Vector2(s, float(z[0]) - y0)])
		if i > 0:
			b.quad(Transform3D(), prev[0], line[0], line[1], prev[1], seed)
		prev = line
	b.grain = 0.0


# A stuffed edge along a closed way: from its side at y - r, round, in to a flat top at y. The top itself is a fan from the middle.
static func _stuffed(b, way: Array, y: float, r: float, col: Color, seed: float) -> void:
	b.grain = 0.0
	var c := Vector2.ZERO
	for i in way.size() - 1:
		c += (way[i][0] as Vector2) / (way.size() - 1)
	var prev := []
	for e: Array in way:
		var p: Vector2 = e[0]
		var o: Vector2 = e[1]
		var line := []
		for j in 4:
			var a := PI * 0.5 * j / 3.0
			var q := p - o * r * (1.0 - cos(a))
			line.append([Vector3(q.x, y - r * (1.0 - sin(a)), q.y), Vector3(o.x * cos(a), sin(a), o.y * cos(a)), Color(col, 0.35 if j < 2 else 0.8), Vector2(q.x, q.y + r * (1.0 - sin(a)))])
		if not prev.is_empty():
			for j in 3:
				b.quad(Transform3D(), prev[j], line[j], line[j + 1], prev[j + 1], seed)
			b.tri(Transform3D(), [prev[3][0], Vector3.UP, prev[3][2], prev[3][3]], [line[3][0], Vector3.UP, line[3][2], line[3][3]], [Vector3(c.x, y, c.y), Vector3.UP, Color(col, 1.0), c], seed)
		prev = line


# Upright sides along a closed way, deep-buttoned.
static func _buttoned(b, way: Array, y0: float, y1: float, col: Color, seed: float) -> void:
	b.grain = 1.0
	for i in range(1, way.size()):
		var q := []
		for e: Array in [[way[i - 1], y0], [way[i], y0], [way[i], y1], [way[i - 1], y1]]:
			var p: Vector2 = e[0][0]
			var o: Vector2 = e[0][1]
			# (0.17 m from button to button along a row, the rows half that apart)
			q.append([Vector3(p.x, e[1], p.y), Vector3(o.x, 0, o.y), col, Vector2(float(e[0][2]), float(e[1]) - y0 + 0.035)])
		b.quad(Transform3D(), q[0], q[1], q[2], q[3], seed)
	b.grain = 0.0


# A twisted silk cord lying along a way at height y, its middle o out from it.
static func _cord(b, way: Array, y: float, o: float, r: float, col: Color, closed: bool, sides := 5) -> void:
	var pts := []
	for i in (way.size() - 1 if closed else way.size()):
		var p: Vector2 = (way[i][0] as Vector2) + (way[i][1] as Vector2) * o
		pts.append(Vector3(p.x, y, p.y))
	b.grain = 3.0
	S._round(b, Transform3D(), pts, r, sides, col, {"uv": 2, "closed": closed, "side": Vector3.UP})
	b.grain = 0.0


# A window bench from (x0, z0) to (x1, z1), its top at y1: velvet in cushions with corded seams, hung in folds to the floor under
# its timber nosing. open_end: which end can be walked round (-1 the left, +1 the right); seams: where they lie.
static func velvet_bench(k: Dictionary, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, open_end: float, seams: Array, col: Color, cord: Color, seed: float) -> void:
	var b = S._b(k, "b11_velvet")
	var line := [Vector2(x0, z1), Vector2(x0, z0), Vector2(x1, z0)] if open_end < 0.0 else [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1)]
	var way := _walk(line, 0.03, false, 2)
	_skirt(b, way, y0 - 0.004, y1 - 0.09, 0.235, Vector2(0.004, 0.013), Color(col, 1.0), seed)
	_cord(b, way, y1 - 0.107, 0.0265, 0.0085, cord, false)
	# the top: each cushion flat but for its edges, which roll down to the seams
	var xs := [x0]
	xs.append_array(seams)
	xs.append(x1)
	var e := 0.035
	for i in xs.size() - 1:
		var a: float = xs[i]
		var c: float = xs[i + 1]
		var g := []
		for z: Array in [[z0 + 0.03, -0.6, 0.0], [z0 + 0.03 + e, 0.0, 1.0], [z1 - e, 0.0, 1.0], [z1, 0.6, 0.0]]:
			var row := []
			for x: Array in [[a, -0.6, 0.0], [a + e, 0.0, 1.0], [c - e, 0.0, 1.0], [c, 0.6, 0.0]]:
				var up := minf(x[2], z[2])
				row.append([Vector3(x[0], y1 - 0.006 * (1.0 - up), z[0]), Vector3(x[1], 1.0, z[1]).normalized(), Color(col, 0.25 + 0.75 * up), Vector2(x[0], z[0])])
			g.append(row)
		for r in 3:
			for q in 3:
				b.quad(Transform3D(), g[r][q], g[r][q + 1], g[r + 1][q + 1], g[r + 1][q], fposmod(seed + 0.21 * i, 1.0))
		if i > 0:
			_cord(b, [[Vector2(a, z0 + 0.03), Vector2.LEFT, 0.0], [Vector2(a, z1), Vector2.LEFT, z1 - z0]], y1 - 0.0045, 0.0, 0.007, cord, false)
	_cord(b, [[Vector2(x0, z0 + 0.044), Vector2.UP, 0.0], [Vector2(x1, z0 + 0.044), Vector2.UP, x1 - x0]], y1 - 0.001, 0.0, 0.0075, cord, false)


# The stand in the window: a stuffed top on a deep-buttoned drum, that on a wider one hung in folds; a silk cord round every edge.
# lo, hi: each step as [x0, z0, x1, z1, foot, top].
static func velvet_stand(k: Dictionary, lo: Array, hi: Array, col: Color, col2: Color, cord: Color) -> void:
	var b = S._b(k, "b11_velvet")
	var r := 0.026
	for i in 2:
		var t: Array = [lo, hi][i]
		var c: Color = Color([col, col2][i], 1.0)
		var way := _walk([Vector2(t[0], t[1]), Vector2(t[2], t[1]), Vector2(t[2], t[3]), Vector2(t[0], t[3])], 0.045, true, 3)
		var top: float = t[5]
		_stuffed(b, way, top, r, c, 0.31 + 0.3 * i)
		if i == 0:
			_skirt(b, way, float(t[4]) - 0.002, top - r + 0.002, 0.175, Vector2(0.0005, 0.011), c, 0.12, true)
		else:
			_buttoned(b, way, float(t[4]) - 0.004, top - r, c, 0.57)
			_cord(b, way, float(t[4]) + 0.006, 0.004, 0.009, cord, true)
		_cord(b, way, top - r - 0.001, 0.003, 0.0085, cord, true)


# ---------------------------------------------------------------- the bakery's pans

# The rail frame the pans hang from (bakery_kitchen.gd's pot_rack without its pans): at the frame's middle, l long, `up` to the ceiling.
static func rack_frame(st: SurfaceTool, at: Vector3, l: float, up: float, steel: Color, dark: Color) -> void:
	var P = load("res://scripts/kitchen_parts.gd")
	var hx := l * 0.5
	var hz := 0.2
	var on := func(v: Array) -> Array: return v.map(func(p: Vector3) -> Vector3: return at + p)
	P.tube(st, on.call([Vector3(0, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz), Vector3(-hx, 0, -hz), Vector3(0, 0, -hz)]), 0.014, steel, 8)
	P.tube(st, on.call([Vector3(-hx, 0, 0), Vector3(hx, 0, 0)]), 0.01, steel, 6, 0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := at + Vector3(sx * (hx - 0.1), 0, sz * hz)
			P.tube(st, [p, p + Vector3(0, up - 0.02, 0)], 0.008, dark, 6, 0)
			P.lathe(st, [[0.0, up - 0.02, dark], [0.04, up - 0.02], [0.04, up]], p, 10)
	for e: Array in _hung(hx, hz):
		# an S-hook: over the rail (round its middle at 18.5 mm, clear of the 14 mm rail along the arc's straight chords too),
		# down, and through the eye of the pan's handle, which rests on it
		var h := at + Vector3(float(e[0]), 0, float(e[1]))
		var s: Array = P.arc(h, Vector3(0, 0, 1), Vector3(0, 1, 0), 0.0185, PI, 0.0, 4)
		s.append_array([h + Vector3(0, -0.044, 0.0085), h + Vector3(0, -0.0545, 0.0185), h + Vector3(0, -0.045, 0.0285)])
		P.tube(st, s, 0.003, dark, 3, 0)


# [x, z of its hook, kind (0 frying pan, 1 saucepan), radius, copper?, which way its foot faces, sides]
static func _hung(hx: float, hz: float) -> Array:
	return [[-hx + 0.22, -hz, 0, 0.15, true, -1.0, 28], [-hx + 0.62, hz, 1, 0.09, false, 1.0, 20], [-0.35, -hz, 0, 0.12, false, -1.0, 24], [0.0, hz, 1, 0.1, true, 1.0, 20],
			[0.38, -hz, 1, 0.08, true, -1.0, 18], [hx - 0.62, hz, 0, 0.13, true, 1.0, 26], [hx - 0.22, -hz, 0, 0.11, false, -1.0, 22],
			[-0.72, -hz, 1, 0.08, true, -1.0, 18], [0.73, -hz, 0, 0.1, false, -1.0, 20], [-hx + 0.25, hz, 0, 0.1, true, 1.0, 20], [0.34, hz, 1, 0.075, false, 1.0, 18],
			[hx - 0.22, hz, 1, 0.085, true, 1.0, 18]]


static func hung_pans(k: Dictionary, at: Vector3, l: float) -> void:
	var b = S._b(k, "b11_pan")
	var i := 0
	for e: Array in _hung(l * 0.5, 0.2):
		var r: float = e[3]
		var fry := int(e[2]) == 0
		var h := r * (0.35 if fry else 0.95)
		var handle := r * 1.5 + 0.08
		var root := Vector3(0, h - 0.015, r - 0.004)
		var hold := root + Basis(Vector3.RIGHT, -0.16) * Vector3(0, 0, handle - 0.018)   # (its eye)
		var bas := Basis(Vector3.UP, PI if float(e[5]) < 0.0 else 0.0) * Basis(Vector3.RIGHT, -PI * 0.5)
		_pan(b, Transform3D(bas, at + Vector3(float(e[0]), -0.0625, float(e[1]) + 0.0185) - bas * hold), r, h, fry, root, handle, bool(e[4]), int(e[6]), fposmod(0.13 + 0.37 * i, 1.0))
		i += 1


# A pan standing on its foot at the origin, open upward, its handle along +z: r at the lip, h high.
static func _pan(b, xf: Transform3D, r: float, h: float, fry: bool, root: Vector3, handle: float, copper: bool, n: int, seed: float) -> void:
	var tone := Color(0.9, 0.53, 0.33, 1.0).lerp(Color(0.8, 0.44, 0.28, 1.0), S._h(int(seed * 97.0), 0.4)) if copper else Color(0.7, 0.705, 0.71, 0.0)
	var foot := r * (0.8 if fry else 0.88)
	# [radius, height, normal out, normal up, metres up]
	var out := [[foot, 0.0, 0.55, -0.85], [r + 0.003, h - 0.001, 1.0, -0.42], [r - 0.0035, h + 0.004, 0.1, 1.0]] if fry else [[foot, 0.0, 0.5, -0.87], [r * 0.975, h * 0.13, 1.0, -0.25], [r + 0.003, h - 0.001, 1.0, 0.0], [r - 0.0035, h + 0.004, 0.1, 1.0]]
	var lining := [[r - 0.0035, h + 0.004, -0.55, 0.8], [foot - 0.004, 0.012, -0.8, 0.6]]
	var ring := func(q: Array, up: float, j: int) -> Array:
		var a := TAU * j / n
		var d := Vector3(cos(a), 0, sin(a))
		return [d * float(q[0]) + Vector3(0, q[1], 0), (d * float(q[2]) + Vector3(0, q[3], 0)).normalized(), tone, Vector2(a * r, up)]
	b.grain = 0.0
	var run := 0.0
	for i in out.size() - 1:
		var next := run + Vector2(float(out[i][0]), float(out[i][1])).distance_to(Vector2(float(out[i + 1][0]), float(out[i + 1][1])))
		for j in n:
			b.quad(xf, ring.call(out[i], run, j), ring.call(out[i], run, j + 1), ring.call(out[i + 1], next, j + 1), ring.call(out[i + 1], next, j), seed)
		run = next
	b.grain = 2.0
	for j in n:
		var q := []
		for z: Array in [[lining[0], 0.0, j], [lining[0], 0.0, j + 1], [lining[1], 1.0, j + 1], [lining[1], 1.0, j]]:
			var p: Array = ring.call(z[0], 0.0, z[2])
			p[3] = Vector2(float(z[2]) / n, z[1])
			q.append(p)
		b.quad(xf, q[0], q[1], q[2], q[3], seed)
	for z: Array in [[1.0, foot, 0.0, Vector3.DOWN], [3.0, foot - 0.004, 0.012, Vector3.UP]]:
		b.grain = z[0]
		var disc := func(j: int) -> Array:
			var a := TAU * j / n
			return [Vector3(cos(a) * float(z[1]), z[2], sin(a) * float(z[1])), z[3], tone, Vector2(cos(a), sin(a))]
		for j in range(1, n - 1):
			b.tri(xf, disc.call(0), disc.call(j), disc.call(j + 1), seed)
	# the handle: cast, broad where it is riveted on, drawn in, broad again at its eye
	b.grain = 4.0
	var metal := Color(0.72, 0.53, 0.25, 1.0) if copper else Color(0.12, 0.118, 0.12, 0.0)
	var hx := xf * Transform3D(Basis(Vector3.RIGHT, -0.16), root)
	var end := handle - 0.018 - 0.0125
	var prev := []
	for e: Array in [[-0.001, 0.021, 0.0065], [0.03, 0.0085, 0.0062], [end * 0.72, 0.0105, 0.0055], [end, 0.013, 0.005]]:
		var row := []
		for j in 7:
			var a := TAU * (j % 6) / 6.0
			row.append([Vector3(cos(a) * float(e[1]), sin(a) * float(e[2]), e[0]), Vector3(cos(a) * float(e[2]), sin(a) * float(e[1]), 0.0).normalized(), metal, Vector2(float(j) * 0.008, e[0])])
		if not prev.is_empty():
			for j in 6:
				b.quad(hx, prev[j], row[j], row[j + 1], prev[j + 1], seed)
		prev = row
	var eye := hx * Transform3D(Basis(), Vector3(0, 0, handle - 0.018))
	for i in 8:
		var q := []
		for z: Vector2i in [Vector2i(i, 0), Vector2i(i + 1, 0), Vector2i(i + 1, 1), Vector2i(i, 1)]:
			q.append(z)
		for s in 3:
			var f := []
			for z: Vector2i in q:
				var a := TAU * z.x / 8.0
				var t := TAU * (s + z.y) / 3.0
				var d := Vector3(cos(a), 0, sin(a))
				var nn := (d * cos(t) + Vector3.UP * sin(t)).normalized()
				f.append([d * 0.0125 + d * cos(t) * 0.0062 + Vector3.UP * sin(t) * 0.0058, nn, metal, Vector2(a * 0.0125, t * 0.006)])
			b.quad(eye, f[0], f[1], f[2], f[3], seed)
	# its rivets' heads
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * 0.0125, 0.0045, 0.0085)
		for j in 5:
			var f := []
			for i: int in [j, j + 1]:
				var a := TAU * i / 5.0
				f.append([c + Vector3(cos(a) * 0.0042, 0.0, sin(a) * 0.0042), Vector3(cos(a), 0.7, sin(a)).normalized(), metal.lightened(0.2), Vector2(cos(a), sin(a)) * 0.004])
			b.tri(hx, f[0], f[1], [c + Vector3(0, 0.0028, 0), Vector3.UP, metal.lightened(0.2), Vector2.ZERO], seed)
	b.grain = 0.0
