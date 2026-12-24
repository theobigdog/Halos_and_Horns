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
