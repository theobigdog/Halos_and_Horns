# What the Valkyrie (valkyrie.gd) is made of: her one shader (skin, silver plate, feather scales, blue leather, white cloth,
# gold, glowing strings), the little shapes her armour is put together from (a feather, a feather scale, a rolled edge, a set stone,
# a lyre) and her gear:
#   - sword(): a straight sword in an open silver frame at her left hip (rigid on the hips): a blue-white blade that burns, its
#     flames gold at their edges (a ribbon that turns to the eye, its tongues from a shader);
#   - crossbow(): across her back (rigid on the chest): its bow is a golden lyre with lit strings, a sighting lens on its
#     rail, loaded with a bolt tipped with a tuning fork;
#   - quiver(): four more of those bolts at her right hip.
# The same five staff lines with round notes (STAFF_GLSL) are engraved over her plate and sewn round her skirt.
# Model space at rest (tall_kit.gd), colours as seen.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")

const PALETTE := {
	"silver": "#c3d0e2", "silver_dark": "#6d84ad", "silver_hi": "#ffffff", "enamel": "#1f55b4",
	"gold": "#f0c463", "gold_dark": "#a86a24", "gold_hi": "#fff0bd",
	"leather": "#244a8f", "leather_dark": "#152c5c", "doublet": "#2f62b4", "legging": "#1d3566",
	"white": "#f1f5fb", "white_shade": "#a9bddd", "lining": "#3f74c4",
	"ice": "#a8dcfa", "gem": "#2f8cf0", "glow": "#9fe0ff", "ash": "#dfe3ea",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_UNDER := 1.0      # the torso: blue doublet under the neckline, skin above
const P_PLATE := 2.0      # silver; COLOR.a says which (A_*)
const P_GOLD := 3.0
const P_LEATHER := 4.0    # UV across -1..1 (stitched near its edges), along in metres
const P_GEM := 5.0
const P_SKIRT := 6.0      # UV: along the hem (m), height over the hem (m); UV2.x how far from the side edge (m)
const P_SCALE := 7.0      # a feather scale: UV across -1..1, along 0..1; UV2: its seed, how blue
const P_LEG := 8.0
const P_LACQUER := 9.0    # the crossbow's stock: white lacquer. UV2.y along it (m)
const P_GLOW := 10.0
const P_BLADE := 11.0     # UV across -1..1, along 0..1
const P_LENS := 12.0

const A_PLAIN := 1.0
const A_CUIRASS := 0.9    # engraved by where it lies (rest position)
const A_TUBE := 0.7       # a vambrace: engraved along the arm
const A_GREAVE := 0.6
const A_FOOT := 0.5
const A_BAND := 0.4       # UV.x along in metres, UV.y across -1..1
const A_CAP := 0.3        # a pauldron's cap: UV across -1..1, down 0..1

static var _cache := {}


# ================================================================ little shapes

# A round cord along a path (joined up when its ends meet).
static func cord(b, path: Array, r: float, sides: int, kind := A_PLAIN, part := P_PLATE) -> void:
	sides = mini(sides, 5 if r > 0.0044 else 4)
	b.group()
	b.paint(Color(1, 1, 1, kind), part)
	var closed: bool = (path[0] as Vector3).distance_to(path[-1]) < 1e-4
	var rings := []
	var n := path.size()
	var up := Vector3.ZERO
	for i in n:
		var p: Vector3 = path[i]
		var a: Vector3 = path[i - 1] if i > 0 else (path[n - 2] if closed else p)
		var c: Vector3 = path[i + 1] if i < n - 1 else (path[1] if closed else p)
		var t := (c - a).normalized()
		if up == Vector3.ZERO:
			up = t.cross(Vector3.UP if absf(t.y) < 0.8 else Vector3.RIGHT).normalized()
		up = (up - t * up.dot(t)).normalized()
		var s := t.cross(up)
		var ring := []
		for j in sides:
			var ph := TAU * j / sides
			ring.append(p + (up * cos(ph) + s * sin(ph)) * r)
		rings.append(ring)
	b.tube(rings, not closed)


# A cut stone in a silver or gold setting: c on the surface, n out of it, up its upright.
static func gem(b, c: Vector3, n: Vector3, up: Vector3, rx: float, ry: float, h: float, gold := false) -> void:
	n = n.normalized()
	var ax := up.cross(n).normalized()
	var ay := n.cross(ax).normalized()
	b.group()
	b.paint(Color(1, 1, 1, A_PLAIN), P_GOLD if gold else P_PLATE)
	var rings := []
	for e in [[1.34, -0.3], [1.34, 0.3], [1.14, 0.42], [0.99, 0.05]]:
		var ring := []
		for j in 12:
			var a := TAU * j / 12.0
			ring.append(c + ax * cos(a) * rx * float(e[0]) + ay * sin(a) * ry * float(e[0]) + n * h * float(e[1]))
		rings.append(ring)
	b.grid(rings, func(p: Vector3) -> Vector3: return (p - c) + n * h * 0.3 if (p - c).length() > minf(rx, ry) * 1.1 else n, true)
	# the stone: a flat table, two rows of facets (each its own flat face)
	b.paint(Color(1, 1, 1), P_GEM)
	var rows := [[1.0, 0.1], [0.78, 0.72], [0.42, 1.0]]
	for i in 2:
		for j in 8:
			b.group()
			var a0 := TAU * (j + 0.5 * i) / 8.0
			var a1 := TAU * (j + 1 + 0.5 * i) / 8.0
			var q0 := ax * cos(a0) * rx + ay * sin(a0) * ry
			var q1 := ax * cos(a1) * rx + ay * sin(a1) * ry
			var am := (a0 + a1) * 0.5
			var qm := ax * cos(am) * rx + ay * sin(am) * ry
			var lo: Array = rows[i]
			var hi: Array = rows[i + 1]
			b.tri(b.add(c + q0 * float(lo[0]) + n * h * float(lo[1])), b.add(c + q1 * float(lo[0]) + n * h * float(lo[1])),
					b.add(c + qm * float(hi[0]) + n * h * float(hi[1])), qm + n * h)
			b.group()
			var a2 := am + TAU / 8.0
			var q2 := ax * cos(a2) * rx + ay * sin(a2) * ry
			b.tri(b.add(c + q1 * float(lo[0]) + n * h * float(lo[1])), b.add(c + qm * float(hi[0]) + n * h * float(hi[1])),
					b.add(c + q2 * float(hi[0]) + n * h * float(hi[1])), q1 + n * h)
	b.group()
	var m: int = b.add(c + n * h * 1.02)
	for j in 8:
		var a0 := TAU * (j + 1.0) / 8.0
		var a1 := TAU * (j + 2.0) / 8.0
		b.tri(m, b.add(c + (ax * cos(a0) * rx + ay * sin(a0) * ry) * 0.42 + n * h), b.add(c + (ax * cos(a1) * rx + ay * sin(a1) * ry) * 0.42 + n * h), n)


# A feather scale: a pointed little plate with a raised rib, its root at c, lying along `dir`, `n` out of the cloth; it stands off a
# little more toward its tip. blue 0 silver .. 1 deep blue at the tip.
static func scale(b, c: Vector3, dir: Vector3, n: Vector3, len: float, hw: float, seed: float, blue: float, lift := 0.16) -> void:
	dir = dir.normalized()
	n = (n - dir * n.dot(dir)).normalized()
	var sd := dir.cross(n).normalized()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SCALE)
	var ids := []
	for e in [[0.0, 0.72], [0.34, 1.0], [0.62, 0.92], [0.84, 0.56], [1.0, 0.0]]:
		var u: float = e[0]
		var w: float = hw * float(e[1])
		var o := c + dir * len * u + n * (len * lift * u * (1.15 - 0.5 * u))
		if u >= 1.0:
			ids.append([b.add(o, Vector2(0, u), Vector2(seed, blue))])
			continue
		var row := []
		for v: float in [-1.0, 0.0, 1.0]:
			row.append(b.add(o + sd * w * v + n * hw * 0.3 * (1.0 - absf(v)), Vector2(v, u), Vector2(seed, blue)))
		ids.append(row)
	for i in 3:
		for j in 2:
			b.tri(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], n)
			b.tri(ids[i][j], ids[i + 1][j + 1], ids[i + 1][j], n)
	for j in 2:
		b.tri(ids[3][j], ids[3][j + 1], ids[4][0], n)


# A solid silver feather (her helm's crests, the sword's guard): a long swept blade with a raised shaft on both faces. `curl` bends
# it toward `n` x dir as it goes; blue as scale().
static func plume(b, root: Vector3, dir: Vector3, n: Vector3, len: float, hw: float, curl: float, seed: float, blue: float, thick := 0.16, both := true) -> void:
	dir = dir.normalized()
	n = (n - dir * n.dot(dir)).normalized()
	var sd := n.cross(dir).normalized()
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_SCALE)
	var rows := []
	var uvs := []
	var uv2s := []
	var us := [0.0, 0.12, 0.3, 0.5, 0.68, 0.83, 0.94, 1.0]
	for u: float in us:
		var w := hw * (0.42 + 0.58 * smoothstep(0.0, 0.3, u)) * pow(maxf(1.0 - pow(maxf(u - 0.4, 0.0) / 0.6, 1.8), 0.0), 0.75) + hw * 0.03
		var o := root + dir * len * u + sd * len * curl * u * u
		var t := hw * thick * (1.0 - 0.7 * u)
		rows.append([o - sd * w, o - sd * w * 0.12 + n * t, o + sd * w, o - sd * w * 0.12 - n * t])
		uvs.append([Vector2(-1, u), Vector2(0, u), Vector2(1, u), Vector2(0, u)])
		uv2s.append([Vector2(seed, blue), Vector2(seed, blue), Vector2(seed, blue), Vector2(seed, blue)])
	# (each face its own group, or the edges would shade round)
	for face in (2 if both else 1):
		b.group()
		var cols: Array = [0, 1, 2] if face == 0 else [2, 3, 0]
		var r := rows.map(func(x): return cols.map(func(k): return x[k]))
		var u1 := uvs.map(func(x): return cols.map(func(k): return x[k]))
		var u2 := uv2s.map(func(x): return cols.map(func(k): return x[k]))
		var o := n if face == 0 else -n
		b.grid(r, func(_p: Vector3) -> Vector3: return o, false, u1, u2)


# A tube of given half widths along a line of stations [l, half width a, half depth h, a's middle, h's middle] in the frame X (a across, l
# along, h out), its section a rounded box.
static func lathe(b, X: Transform3D, st: Array, n := 12, sq := 3.0, caps := true) -> void:
	var rings := []
	var u2 := []
	for e: Array in st:
		var ring := []
		for j in n:
			var a := TAU * (j + 0.5) / n
			var c := cos(a)
			var s := sin(a)
			var k := pow(pow(absf(c), sq) + pow(absf(s), sq), -1.0 / sq)
			ring.append(X * Vector3((float(e[3]) if e.size() > 3 else 0.0) + c * k * float(e[1]), e[0], (float(e[4]) if e.size() > 4 else 0.0) + s * k * float(e[2])))
		rings.append(ring)
		u2.append(Vector2(0.0, e[0]))
	b.tube(rings, caps, u2)


# One side of a lyre's bow, as a curve in its plane (a out, l up from its foot), unit size: out from the foot in a full belly, in
# to a waist, and out again in a curl at the horn's end.
const LYRE := [Vector2(0.0, 0.0), Vector2(0.24, 0.03), Vector2(0.42, 0.17), Vector2(0.47, 0.37), Vector2(0.4, 0.58), Vector2(0.325, 0.76),
		Vector2(0.33, 0.93), Vector2(0.43, 1.05), Vector2(0.545, 1.03), Vector2(0.58, 0.93), Vector2(0.52, 0.875)]


static func lyre_arm(b, X: Transform3D, size: float, side: float, r: float, sides := 6, n := 22, depth := 1.0) -> void:
	var pts := LYRE.map(func(q: Vector2) -> Vector3: return X * Vector3(q.x * size * side, q.y * size, 0.0))
	var path: Array = K.spline(pts, n)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var h := X.basis.z.normalized()
	b.sweep(path, h, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / n
		var a := TAU * j / sides
		var rr := r * (1.25 - 0.62 * smoothstep(0.1, 0.95, t))
		return Vector2(cos(a) * rr, sin(a) * rr * depth))
	# the horn's end: a round bead
	b.group()
	var e: Vector3 = path[-1]
	b.blob(e, 5, 8, func(d: Vector3) -> Vector3: return d * r * 1.15)


# ================================================================ the crossbow

# Its frame: where the bow's foot meets the stock, l along it (up her back to its muzzle), h out from her back, a across.
const BOW_AT := Vector3(0.008, 1.735, -0.272)
const BOW_TILT := 0.1          # radians toward her left
const BOW_LEAN := 0.06         # its muzzle a little further back
const LYRE_SIZE := 0.33


static func bow_frame() -> Transform3D:
	var l := Vector3(sin(BOW_TILT), cos(BOW_TILT), -BOW_LEAN).normalized()
	var h := (Vector3(0, 0, -1) - l * Vector3(0, 0, -1).dot(l)).normalized()
	return Transform3D(Basis(l.cross(h).normalized(), l, h), BOW_AT)


# A bolt along +l from l0 to l1 at height h (frame X): a white shaft, three blue vanes behind, a tuning fork for its head.
static func bolt(b, X: Transform3D, l0: float, l1: float, a: float, h: float, vanes := true) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LACQUER)
	b.round_tube([X * Vector3(a, l0, h), X * Vector3(a, (l0 + l1) * 0.5, h), X * Vector3(a, l1 - 0.06, h)], X.basis.z, 6, func(_t: float) -> float: return 0.0048)
	if vanes:
		for i in 3:
			var ph := TAU * i / 3.0 + PI / 2.0
			var o := X.basis.x * cos(ph) + X.basis.z * sin(ph)
			for s: float in [1.0, -1.0]:
				b.group()
				b.paint(Color(1, 1, 1, 0.5), P_SCALE)
				var n := o.cross(X.basis.y) * s
				var p := [[0.006, 0.004], [0.02, 0.0155], [0.05, 0.0165], [0.082, 0.004]].map(func(e) -> int:
					return b.add(X * Vector3(a, l0 + float(e[0]), h) + o * float(e[1]) + n * 0.0004, Vector2(0.3, 0.9), Vector2(0.4, 1.0)))
				b.tri(p[0], p[1], p[2], n)
				b.tri(p[0], p[2], p[3], n)
	# the head: a collar, a round foot, two tines
	b.group()
	b.paint(Color(1, 1, 1, A_PLAIN), P_PLATE)
	lathe(b, X * Transform3D(Basis(), Vector3(a, l1 - 0.065, h)), [[0.0, 0.0055, 0.0055], [0.004, 0.0082, 0.0082], [0.012, 0.0082, 0.0082], [0.017, 0.006, 0.006]], 8, 2.0)
	var fork := [Vector2(-0.0135, 0.076), Vector2(-0.0135, 0.04), Vector2(-0.0125, 0.017), Vector2(-0.007, 0.007), Vector2(0, 0.004), Vector2(0.007, 0.007),
			Vector2(0.0125, 0.017), Vector2(0.0135, 0.04), Vector2(0.0135, 0.076)]
	var path: Array = K.spline(fork.map(func(q: Vector2) -> Vector3: return X * Vector3(a + q.x, l1 - 0.05 + q.y, h)), 20 if vanes else 12)
	b.group()
	var fs := 6 if vanes else 4
	b.sweep(path, X.basis.z, fs, func(_i: int, j: int) -> Vector2:
		var an := TAU * (j + 0.5) / fs
		return Vector2(cos(an) * 0.0042, sin(an) * 0.0058))
	# (it is struck: the tines' ends are lit)
	b.group()
	b.paint(Color(1, 1, 1), P_GLOW)
	for s: float in [-1.0, 1.0]:
		b.blob(X * Vector3(a + 0.0135 * s, l1 + 0.028, h), 4, 6 if vanes else 5, func(d: Vector3) -> Vector3: return d * 0.0062)


static func crossbow_mesh() -> ArrayMesh:
	if _cache.has("bow"):
		return _cache["bow"]
	var b := K.Bag.new()
	b.use(["chest"])
	var X := bow_frame()
	# the stock: white lacquer, a shoulder piece hollowed on its inner side, a slim wrist, a fuller fore-end
	b.group()
	b.paint(Color(1, 1, 1), P_LACQUER)
	lathe(b, X, [[-0.43, 0.030, 0.0165, 0.0, -0.004], [-0.415, 0.0335, 0.0185, 0.0, -0.004], [-0.37, 0.0315, 0.018, 0.0, -0.002], [-0.32, 0.0245, 0.0165], [-0.27, 0.0175, 0.0155],
			[-0.225, 0.0155, 0.0155], [-0.18, 0.019, 0.017], [-0.13, 0.0225, 0.018], [-0.06, 0.0215, 0.0165], [0.0, 0.0205, 0.016], [0.06, 0.019, 0.0145], [0.1, 0.0155, 0.013]], 12, 2.6)
	# silver: the butt's plate, bands round the wrist and the fore-end, the rail the bolt lies on, its nose
	b.group()
	b.paint(Color(1, 1, 1, A_PLAIN), P_PLATE)
	lathe(b, X, [[-0.446, 0.024, 0.014, 0.0, -0.004], [-0.443, 0.034, 0.0205, 0.0, -0.004], [-0.421, 0.0365, 0.0215, 0.0, -0.004], [-0.418, 0.032, 0.0175, 0.0, -0.004]], 12, 2.6)
	for e in [[-0.255, 0.019, 0.0185], [-0.2, 0.0185, 0.0185], [-0.02, 0.0235, 0.0185]]:
		b.group()
		lathe(b, X, [[float(e[0]) - 0.007, float(e[1]) - 0.003, float(e[2]) - 0.003], [float(e[0]) - 0.005, e[1], e[2]], [float(e[0]) + 0.005, e[1], e[2]],
				[float(e[0]) + 0.007, float(e[1]) - 0.003, float(e[2]) - 0.003]], 12, 2.6)
	b.group()
	lathe(b, X, [[-0.165, 0.0075, 0.007, 0.0, 0.0175], [-0.16, 0.0098, 0.0085, 0.0, 0.0175], [0.115, 0.0088, 0.0085, 0.0, 0.0155], [0.125, 0.006, 0.006, 0.0, 0.0155]], 8, 4.0)
	# the nut that holds the string, and the long lever under the wrist
	b.group()
	b.round_tube([X * Vector3(-0.016, -0.115, 0.024), X * Vector3(0.0, -0.115, 0.024), X * Vector3(0.016, -0.115, 0.024)], X.basis.y, 8, func(_t: float) -> float: return 0.0105)
	b.group()
	var lever: Array = K.spline([X * Vector3(0.016, -0.12, -0.008), X * Vector3(0.03, -0.15, -0.006), X * Vector3(0.036, -0.2, -0.002), X * Vector3(0.0395, -0.26, 0.0),
			X * Vector3(0.048, -0.29, 0.0)], 9)
	b.round_tube(lever, X.basis.z, 5, func(t: float) -> float: return 0.0046 * (1.0 - 0.25 * t))
	# ---- the bow: a golden lyre. Its foot, a shield with a blue stone; its two arms; a yoke across them
	var L := X * Transform3D(Basis(), Vector3(0.0, 0.075, 0.004))
	for s: float in [-1.0, 1.0]:
		lyre_arm(b, L, LYRE_SIZE, s, 0.0115, 7, 20, 1.15)
		# (a feather of gold folded along each arm's belly)
		for k in 3:
			var q: Vector2 = [Vector2(0.3, 0.07), Vector2(0.43, 0.2), Vector2(0.468, 0.36)][k]
			var d: Vector2 = [Vector2(0.9, 0.42), Vector2(0.5, 0.86), Vector2(0.12, 0.99)][k]
			b.group()
			plume(b, L * Vector3(q.x * LYRE_SIZE * s, q.y * LYRE_SIZE, 0.004), L.basis * Vector3(d.x * s, d.y, 0.12), L.basis.z, 0.085 - 0.012 * k, 0.0115, -0.25 * s, 0.3 * k, 0.0, 0.16, false)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	lathe(b, L, [[-0.03, 0.007, 0.01], [-0.022, 0.022, 0.0165], [0.0, 0.034, 0.019], [0.018, 0.03, 0.0175], [0.032, 0.012, 0.012]], 14, 2.0)
	gem(b, L * Vector3(0.0, 0.0, 0.0175), L.basis.z, L.basis.y, 0.0125, 0.0145, 0.0075, true)
	var ya := 0.325 * LYRE_SIZE
	var yl := 0.78 * LYRE_SIZE
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	b.round_tube([L * Vector3(-ya, yl, 0), L * Vector3(-ya * 0.4, yl + 0.006, 0), L * Vector3(0, yl + 0.008, 0), L * Vector3(ya * 0.4, yl + 0.006, 0), L * Vector3(ya, yl, 0)],
			L.basis.z, 8, func(t: float) -> float: return 0.0052 + 0.0016 * absf(cos(t * PI * 3.0)))
	# the lyre's own strings, from its foot to the yoke, each on a little peg; and the bowstring, from arm to arm, drawn back to the nut
	for i in 6:
		var u := (i - 2.5) / 2.5
		b.group()
		b.paint(Color(1, 1, 1), P_GLOW)
		b.round_tube([L * Vector3(u * 0.02, 0.022, 0.0), L * Vector3(u * 0.045, yl * 0.5, 0.0), L * Vector3(u * 0.074, yl + 0.004, 0.0)], L.basis.z, 4, func(_t: float) -> float: return 0.0017)
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		b.blob(L * Vector3(u * 0.074, yl + 0.006, 0.006), 3, 6, func(d: Vector3) -> Vector3: return d * 0.0062)
	b.group()
	b.paint(Color(0.5, 1, 1), P_GLOW)
	for s: float in [-1.0, 1.0]:
		b.group()
		var tip := L * Vector3(0.345 * LYRE_SIZE * s, 0.955 * LYRE_SIZE, 0.006)
		b.round_tube([tip, tip.lerp(X * Vector3(0.0, -0.113, 0.031), 0.5), X * Vector3(0.002 * s, -0.113, 0.031)], X.basis.z, 5, func(_t: float) -> float: return 0.0023)
	# the sight: a short silver tube over the rail on two feet, a wide bell with a blue lens toward the muzzle, an eyepiece behind
	var S := X * Transform3D(Basis(), Vector3(0.0, -0.06, 0.056))
	b.group()
	b.paint(Color(1, 1, 1, A_PLAIN), P_PLATE)
	lathe(b, S, [[-0.062, 0.0105, 0.0105], [-0.06, 0.0165, 0.0165], [-0.044, 0.0165, 0.0165], [-0.038, 0.011, 0.011], [0.02, 0.011, 0.011], [0.034, 0.0165, 0.0165], [0.052, 0.0215, 0.0215],
			[0.06, 0.0225, 0.0225], [0.063, 0.0195, 0.0195]], 12, 2.0, false)
	for l: float in [-0.026, 0.008]:
		b.group()
		lathe(b, S * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, l, 0.0)), [[-0.034, 0.006, 0.0055], [-0.012, 0.0042, 0.0045], [0.0, 0.0135, 0.0055], [0.0115, 0.0105, 0.005]], 8, 3.0)
	b.group()
	b.paint(Color(1, 1, 1), P_LENS)
	b.blob(S * Vector3(0, 0.058, 0), 4, 10, func(d: Vector3) -> Vector3: return S.basis * Vector3(d.x * 0.0195, d.y * 0.007, d.z * 0.0195))
	b.group()
	b.blob(S * Vector3(0, -0.06, 0), 3, 8, func(d: Vector3) -> Vector3: return S.basis * Vector3(d.x * 0.0112, d.y * 0.003, d.z * 0.0112))
	# the bolt, in its groove
	bolt(b, X, -0.1, 0.44, 0.0, 0.0305)
	# the clasp that holds it to her backplate (behind her hair)
	b.group()
	b.paint(Color(1, 1, 1, A_PLAIN), P_PLATE)
	lathe(b, X * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, -0.15, 0)), [[-0.1, 0.03, 0.02], [-0.04, 0.012, 0.012], [-0.02, 0.014, 0.014], [-0.012, 0.022, 0.02]], 8, 3.0)
	_cache["bow"] = b.commit_rigid()
	return _cache["bow"]


# ================================================================ the sword

const SWORD_AT := Vector3(0.312, 1.335, 0.02)     # the middle of its guard
const SWORD_DIR := Vector3(0.2, -0.85, -0.42)      # from there to its point
const BLADE := 0.8
const SWORD_W := 0.0265


static func sword_frame() -> Transform3D:
	var l := SWORD_DIR.normalized()
	var h := (Vector3(1, 0.0, 0.1) - l * Vector3(1, 0, 0.1).dot(l)).normalized()
	return Transform3D(Basis(l.cross(h).normalized(), l, h), SWORD_AT)


static func sword_mesh() -> ArrayMesh:
	if _cache.has("sword"):
		return _cache["sword"]
	var b := K.Bag.new()
	b.use(["hips"])
	var X := sword_frame()
	# the blade: two faces with a fuller down the middle, drawn to a long point
	for s: float in [1.0, -1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_BLADE)
		var rows := []
		var uvs := []
		for i in 13:
			var u := i / 12.0
			var w := SWORD_W * (1.0 - 0.22 * u) * pow(maxf(1.0 - pow(smoothstep(0.8, 1.0, u), 1.3), 0.0), 0.8)
			var row := []
			var uvr := []
			for v: float in [-1.0, -0.45, -0.2, 0.0, 0.2, 0.45, 1.0]:
				var t := 0.0052 * (1.0 - absf(v)) + (0.0012 if absf(v) < 0.5 and absf(v) > 0.3 else 0.0) - (0.0022 if absf(v) < 0.1 else 0.0) * smoothstep(0.75, 0.6, u)
				row.append(X * Vector3(v * w, 0.02 + (BLADE - 0.02) * u, s * t))
				uvr.append(Vector2(v, u))
			rows.append(row)
			uvs.append(uvr)
		var o := X.basis.z * s
		b.grid(rows, func(_p: Vector3) -> Vector3: return o, false, uvs)
	# the guard: two silver feathers sweeping down toward the blade either side of a round boss with a stone in it
	for s: float in [1.0, -1.0]:
		plume(b, X * Vector3(0.006 * s, -0.004, 0), X.basis * Vector3(0.97 * s, 0.1, 0), X.basis.z, 0.1, 0.0135, 0.35 * s, 0.2, 0.35, 0.5)
		plume(b, X * Vector3(0.006 * s, 0.008, 0), X.basis * Vector3(0.78 * s, 0.55, 0), X.basis.z, 0.062, 0.0105, 0.3 * s, 0.7, 0.7, 0.45)
	b.group()
	b.paint(Color(1, 1, 1, A_PLAIN), P_PLATE)
	lathe(b, X, [[-0.02, 0.012, 0.0105], [-0.014, 0.0185, 0.0155], [0.004, 0.0225, 0.017], [0.02, 0.0175, 0.0125], [0.027, 0.013, 0.0085]], 12, 2.2)
	gem(b, X * Vector3(0, 0.0, 0.0155), X.basis.z, X.basis.y, 0.0088, 0.0098, 0.006)
	# the grip: blue leather wound with silver wire, a round pommel
	b.group()
	b.paint(Color(0.5, 1, 1), P_LEATHER)
	lathe(b, X, [[-0.02, 0.0095, 0.0085], [-0.06, 0.0118, 0.0105], [-0.1, 0.0108, 0.0098], [-0.135, 0.0088, 0.0082]], 10, 2.0)
	var wire := []
	for i in 33:
		var t := i / 32.0
		var a := t * TAU * 5.0
		wire.append(X * Vector3(cos(a) * 0.0122, lerpf(-0.026, -0.13, t), sin(a) * 0.011) if t > 0.0 and t < 1.0 else X * Vector3(cos(a) * 0.009, lerpf(-0.026, -0.13, t), sin(a) * 0.008))
	b.group()
	b.paint(Color(1, 1, 1, A_PLAIN), P_PLATE)
	b.round_tube(wire, X.basis.y, 3, func(_t: float) -> float: return 0.0014)
	b.group()
	b.blob(X * Vector3(0, -0.152, 0), 6, 10, func(d: Vector3) -> Vector3: return X.basis * (d * Vector3(0.0185, 0.0175, 0.0165)))
	# ---- the open frame it hangs in: a throat and two rings of silver, a rail along its back edge, and a cap a hand short of its point
	for e in [[0.05, 1.0], [0.34, 0.95]]:
		var w := SWORD_W * float(e[1]) + 0.0075
		b.group()
		var hh := 0.011 if float(e[0]) > 0.1 else 0.0125
		var wd := 0.008 if float(e[0]) > 0.1 else 0.017
		lathe(b, X * Transform3D(Basis(), Vector3(0, e[0], 0)), [[-wd, w - 0.003, hh - 0.003], [-wd + 0.002, w, hh], [wd - 0.002, w, hh], [wd, w - 0.003, hh - 0.003]], 12, 3.0)
	b.group()
	b.round_tube([X * Vector3(-SWORD_W - 0.0095, 0.045, 0), X * Vector3(-SWORD_W - 0.0095, 0.2, 0), X * Vector3(-SWORD_W - 0.008, 0.35, 0)], X.basis.z, 6, func(_t: float) -> float: return 0.0042)
	# its two straps up to the belt
	for e in [[0.05, Vector3(0.262, 1.385, 0.1)], [0.34, Vector3(0.245, 1.385, -0.12)]]:
		var p0: Vector3 = X * Vector3(-SWORD_W - 0.008, e[0], 0.0)
		var p1: Vector3 = e[1]
		strap(b, [p0, p0.lerp(p1, 0.5) + Vector3(0.01, -0.006, 0), p1], Vector3(1, 0.2, 0), 0.0085)
	_cache["sword"] = b.commit_rigid()
	return _cache["sword"]


# A flat leather strap through the points, its face toward n.
static func strap(b, pts: Array, n: Vector3, hw: float, thick := 0.0022) -> void:
	var path: Array = K.spline(pts, 12)
	b.group()
	b.paint(Color(0.5, 1, 1), P_LEATHER)
	var from: int = b.v.size()
	b.sweep(path, n, 6, func(_i: int, j: int) -> Vector2:
		return [Vector2(-1, 0.4), Vector2(0, 1), Vector2(1, 0.4), Vector2(1, -0.4), Vector2(0, -1), Vector2(-1, -0.4)][j] * Vector2(hw, thick))
	for i in range(from, b.v.size()):
		b.uv[i] = Vector2([-1.0, 0.0, 1.0, 1.0, 0.0, -1.0][(i - from) % 6], float((i - from) / 6) * 0.01)


# The flames: one ribbon down the blade that turns about it to face the eye (the vertex shader widens it). UV.x across -1..1, UV.y
# along 0..1.
static func flame_mesh() -> ArrayMesh:
	if _cache.has("flame"):
		return _cache["flame"]
	var b := K.Bag.new()
	b.use(["hips"])
	var X := sword_frame()
	b.group()
	b.paint(Color(1, 1, 1), 0.0)
	var ids := []
	for i in 21:
		var u := i / 20.0
		var p := X * Vector3(0, lerpf(0.0, BLADE + 0.05, u), 0)
		ids.append([b.add(p + X.basis.x * 0.001, Vector2(-1, u)), b.add(p, Vector2(0, u)), b.add(p - X.basis.x * 0.001, Vector2(1, u))])
	for i in 20:
		for j in 2:
			b.idx.append_array([ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], ids[i][j], ids[i + 1][j + 1], ids[i + 1][j]])
	_cache["flame"] = b.commit_rigid()
	return _cache["flame"]


static func flame_material() -> ShaderMaterial:
	return K.material("valkyrie_flame", FLAME_SHADER, {"along": SWORD_DIR.normalized()})


# Puts the sword (blade, frame and flames) on the hips.
static func put_sword(sk: Skeleton3D, mat: Material) -> void:
	K.hang(sk, "hips", "Valk_Sword", sword_mesh(), mat)
	var att := K.hang(sk, "hips", "Valk_Flame", flame_mesh(), flame_material())
	var mi: MeshInstance3D = att.get_child(0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 0.15


# ================================================================ the quiver

static func quiver_mesh() -> ArrayMesh:
	if _cache.has("quiver"):
		return _cache["quiver"]
	var b := K.Bag.new()
	b.use(["hips"])
	var l := Vector3(0.1, 0.94, 0.3).normalized()
	var h := (Vector3(-1, 0.1, -0.25) - l * Vector3(-1, 0.1, -0.25).dot(l)).normalized()
	var X := Transform3D(Basis(l.cross(h).normalized(), l, h), Vector3(-0.318, 1.2, -0.095))
	b.group()
	b.paint(Color(0.5, 1, 1), P_LEATHER)
	lathe(b, X, [[-0.15, 0.03, 0.016], [-0.14, 0.036, 0.021], [-0.05, 0.042, 0.024], [0.06, 0.047, 0.026], [0.07, 0.0475, 0.0265]], 10, 3.0, false)
	b.group()
	b.paint(Color(0.1, 1, 1), P_LEATHER)
	lathe(b, X, [[0.066, 0.044, 0.023], [0.05, 0.001, 0.001]], 10, 3.0, false)
	b.group()
	b.paint(Color(1, 1, 1, A_PLAIN), P_PLATE)
	lathe(b, X, [[0.05, 0.047, 0.026], [0.053, 0.0505, 0.0295], [0.07, 0.052, 0.031], [0.074, 0.049, 0.028], [0.07, 0.044, 0.023]], 10, 3.0, false)
	b.group()
	lathe(b, X, [[-0.168, 0.004, 0.004], [-0.16, 0.024, 0.0135], [-0.14, 0.039, 0.0235], [-0.118, 0.041, 0.0255], [-0.114, 0.038, 0.0225]], 10, 3.0)
	for i in 4:
		var a := lerpf(-0.03, 0.03, i / 3.0)
		bolt(b, X * Transform3D(Basis(Vector3.BACK, -0.1 * (i - 1.5) / 1.5), Vector3.ZERO), -0.03, 0.15 + 0.014 * ((i * 2) % 3), a, 0.006 * (1.0 if i % 2 == 0 else -1.0), false)
	# a small silver feather on its face, its strap
	plume(b, X * Vector3(-0.004, 0.035, 0.0235), X.basis * Vector3(0.05, -1, -0.03), X.basis.z, 0.13, 0.0165, 0.06, 0.4, 0.4, 0.3, false)
	strap(b, [X * Vector3(0.0, 0.05, -0.02), Vector3(-0.285, 1.33, -0.07), Vector3(-0.255, 1.39, -0.07)], Vector3(-1, 0.3, 0), 0.011)
	_cache["quiver"] = b.commit_rigid()
	return _cache["quiver"]


# ================================================================ the materials

static func material(skin_hex: String, two_sided := false, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	# (the skin the usual way, as her head and the other sets hand it over: characters.md)
	params["skin_col"] = Color(skin_hex)
	return K.material("valkyrie" + ("2" if two_sided else "") + ("n" if no_shadows else ""),
			"shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "", ", shadows_disabled" if no_shadows else ""] + _code(), params)


static func _code() -> String:
	if not _cache.has("code"):
		_cache["code"] = SHADER.replace("$STAFF", STAFF_GLSL).replace("$CLEAVE", F.cleave_code().get_slice("// the fold where", 0))
	return _cache["code"]


# Five lines and the notes on them. q.x along (m), q.y across from the middle line (m), s how far apart the lines are, lw half a
# line's width. Returns (lines, notes): how much of each covers the point. Both melt away once a pixel is too big for them.
const STAFF_GLSL := """
float st_hash(float n) { uint x = uint(int(n) + 4096) * 747796405u + 2891336453u; x = ((x >> ((x >> 28u) + 4u)) ^ x) * 277803737u; return float((x >> 22u) ^ x) / 4294967295.0; }
vec2 staff(vec2 q, float s, float lw) {
	float fw = max(length(vec2(dFdx(q.y), dFdy(q.y))), 1e-6);
	float v = q.y / s;
	float d = abs(v - clamp(floor(v + 0.5), -2.0, 2.0)) * s;
	float line = (1.0 - smoothstep(lw - fw * 0.5, lw + fw, d)) * (1.0 - smoothstep(0.3, 0.7, fw / s));
	float cell = s * 4.6;
	float g = q.x / cell;
	float id = floor(g);
	float r = st_hash(id);
	float on = floor(r * 7.99) * 0.5 - 2.0;            // on a line or between two
	float up = on < 0.3 ? 1.0 : -1.0;
	vec2 c = (vec2((g - id - 0.5) * cell, q.y) - vec2(0.0, on * s)) / s;
	vec2 e = vec2(c.x * 0.94 + c.y * 0.34, -c.x * 0.34 + c.y * 0.94);
	float head = (length(e / vec2(0.78, 0.56)) - 1.0) * 0.56;
	float stem = max(abs(c.x - 0.66 * up) - 0.085, max(-c.y * up, c.y * up - 3.1));
	float k = fract(r * 7.31);
	float flag = k < 0.45 ? length(vec2(c.x - 0.66 * up - 0.34, (c.y * up - 2.5) * 0.6 + (c.x - 0.66 * up) * 0.5)) - 0.34 : 9.0;
	float note = min(head, min(stem, flag)) * s;
	return vec2(line, (1.0 - smoothstep(-fw * 0.5, fw, note)) * (1.0 - smoothstep(0.5, 1.1, fw / s)) * step(0.16, fract(r * 3.77)));
}
"""

const SHADER := """
uniform vec3 skin_col;
uniform vec3 silver_col; uniform vec3 silver_dark_col; uniform vec3 silver_hi_col; uniform vec3 enamel_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 doublet_col; uniform vec3 legging_col;
uniform vec3 white_col; uniform vec3 white_shade_col; uniform vec3 lining_col;
uniform vec3 ice_col; uniform vec3 gem_col; uniform vec3 glow_col; uniform vec3 ash_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(floor(i + vec3(1.5, 0.5, 0.5))), f.x), mix(h3(floor(i + vec3(0.5, 1.5, 0.5))), h3(floor(i + vec3(1.5, 1.5, 0.5))), f.x), f.y),
			mix(mix(h3(floor(i + vec3(0.5, 0.5, 1.5))), h3(floor(i + vec3(1.5, 0.5, 1.5))), f.x), mix(h3(floor(i + vec3(0.5, 1.5, 1.5))), h3(floor(i + 1.5)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
$STAFF
$CLEAVE

// valkyrie.gd _neck_y: where her cuirass ends at x, z
float neck_y(vec3 p) {
	float fr = 1.738 + 0.165 * pow(abs(p.x) / 0.13, 2.3);
	return mix(1.885, fr, smoothstep(-0.03, 0.02, p.z));
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.6;
	float spec = 0.35;
	float metal = 0.0;
	float rim = 0.12;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 nv = dot(NORMAL, NORMAL) > 1e-12 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	NORMAL = nv;
	vec3 vv = normalize(VIEW);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(vv, 0.0)).xyz);
	float ndv = clamp(dot(nv, vv), 0.0, 1.0);
	// what bare metal mirrors, painted: a bright sky, a dusky ground, a dark line of horizon between (a true mirror here would show
	// only the flat sky, and silver went dull grey)
	vec3 rf = reflect(-wv, wn);
	float ry = rf.y;
	float sky = smoothstep(-0.02, 0.55, ry);
	float hor = exp(-pow(abs((ry + 0.13) / 0.15), 2.0));
	float side = 0.5 + 0.5 * sin(rf.x * 4.0 + rf.z * 3.0 + 1.0);
	vec3 silver = mix(mix(silver_dark_col, silver_col, 0.62 + 0.38 * smoothstep(-0.2, -0.95, ry)), silver_hi_col, sky * (0.62 + 0.38 * side));
	silver = mix(silver, silver_dark_col, hor * 0.5);
	// (what the sky and the white of her skirts throw back at it, strongest where it turns away: without it silver in shade was gray)
	vec3 bounce = ice_col * (0.07 + 0.16 * (1.0 - ndv) * (1.0 - ndv)) * (0.6 + 0.4 * wn.y);
	vec3 gold = mix(mix(gold_dark_col, gold_col, 0.55 + 0.45 * smoothstep(-0.2, -0.95, ry)), gold_hi_col, sky * (0.45 + 0.4 * side));
	gold = mix(gold, gold_dark_col, hor * 0.5);

	// the staff wherever it runs, worked out for every pixel (its slopes are taken there)
	vec2 sq = vec2(0.0, 1.0);
	float ss = 0.0102;
	float th = atan(rp.x, abs(rp.z + 0.0) < 1e-6 ? 1e-6 : rp.z);
	bool plate = part > 1.5 && part < 2.5;
	bool skirt = part > 5.5 && part < 6.5;
	if (plate && vcol.a > 0.85 && vcol.a < 0.95) {
		// over her cuirass: up from her right side, under the one breast and over the other, and on round her back
		float f = 1.592 + 0.118 * sin(th) + 0.022 * sin(2.0 * th);
		float fs = (0.118 * cos(th) + 0.044 * cos(2.0 * th)) / 0.155;
		sq = vec2(th * 0.165, (rp.y - f) / sqrt(1.0 + fs * fs));
	} else if (plate && vcol.a > 0.65 && vcol.a < 0.75) {
		ss = 0.0066;
		sq = vec2(abs(rp.x), UV.x * 0.19 - 0.0475 + 0.006 * sin(abs(rp.x) * 30.0));
	} else if (plate && vcol.a > 0.55 && vcol.a < 0.65) {
		ss = 0.0066;
		sq = vec2(rp.y, UV.x - 0.03 - 0.009 * sin(rp.y * 17.0));
	} else if (plate && vcol.a > 0.35 && vcol.a < 0.45) {
		ss = 0.0042;
		sq = vec2(UV.x, UV.y * 0.0135);
	} else if (plate && vcol.a > 0.15 && vcol.a < 0.25) {
		ss = 0.0052;
		sq = vec2(UV.x * 0.135, UV2.y);
	} else if (skirt) {
		ss = 0.0088;
		sq = vec2(UV.x, UV.y - 0.047);
	}
	vec2 st = staff(sq, ss, ss * 0.105);
	float st2 = staff(sq - vec2(0.0, ss * 0.17), ss, ss * 0.105).x;

	bool skin = part < 0.5;
	if (part > 0.5 && part < 1.5) {
		skin = rp.y > neck_y(rp) - 0.004;
		if (!skin) {
			c = doublet_col * (0.86 + 0.14 * ndv);
			rough = 0.8; spec = 0.2;
			emit = c * 0.1;
		}
	}
	if (skin) {
		c = skin_col * (0.985 + 0.025 * n3(rp * 140.0));
		if (part > 0.5 && rp.y > 1.5) { c *= cleave_ao(rp); }
		back = mix(skin_col * vec3(0.55, 0.42, 0.42) * 0.45, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		rough = 0.52; spec = 0.4;
		float glove = smoothstep(0.944, 0.946, abs(rp.x));
		if (glove > 0.0) {
			// her gloves: soft blue leather, a seam down the back of the hand
			c = mix(leather_dark_col, leather_col, 0.35 + 0.65 * ndv) * (0.94 + 0.12 * n3(rp * vec3(160.0, 260.0, 260.0)));
			c = mix(c, leather_col * 1.5, band(rp.z + 0.003, 0.0011) * step(1.82, rp.y) * step(abs(rp.x), 1.07));
			back = c * 0.1; emit = c * 0.12;
			rough = 0.55; spec = 0.4;
		}
	} else if (plate) {
		c = silver;
		// (fine polishing, hardly there)
		c *= 0.975 + 0.05 * n3(rp * vec3(60.0, 420.0, 60.0));
		float a = vcol.a;
		float en = 0.0;
		float gl = 0.0;
		if (a > 0.85 && a < 0.95) {
			// engraved: the lines cut dark with a lit lower lip, the notes filled with blue enamel; the plate over her waist all in
			// blue, fluted in silver
			c = mix(c, silver_hi_col, st2 * 0.5);
			c = mix(c, enamel_col * 0.75, st.x * 0.9);
			en = st.y;
			// (a fine line along each side of it, and a riveted seam down each side of her)
			c = mix(c, enamel_col * 0.8, band(abs(sq.y) - ss * 3.5, 0.0011) * 0.8);
			float seam = abs(abs(th) - 1.5) * 0.16;
			c = mix(c, silver_dark_col * 0.75, band(seam, 0.0011) * 0.9);
			c = mix(c, silver_hi_col, inside(length(vec2(seam, (fract(rp.y * 30.0) - 0.5) / 30.0)) - 0.0034) * 0.9);
			if (vcol.r < 0.75) {
				float rib = band(sin(th * 9.0), 0.17);
				c = mix(mix(doublet_col * 0.62, enamel_col * 1.1, sky), silver, rib);
				en = 0.0;
				gl = 1.0 - rib;
			}
		} else if (a > 0.15 && a < 0.25) {
			// her helm: plain and bright over her brow, the staff cut round the band behind
			float away = smoothstep(1.62, 1.72, abs(UV.x));
			c = mix(c, silver_hi_col, st2 * 0.4 * away);
			c = mix(c, enamel_col * 0.8, st.x * 0.8 * away);
			en = st.y * away;
		} else if (a > 0.55 && a < 0.75) {
			c = mix(c, silver_hi_col, st2 * 0.4);
			c = mix(c, enamel_col * 0.8, st.x * 0.8);
			en = st.y;
			if (a < 0.65) { c *= 0.9 + 0.1 * smoothstep(0.1, 0.25, rp.y); }
		} else if (a > 0.45 && a < 0.55) {
			// the shoe: lames across the foot, each a little over the next
			float l = (rp.z + 0.02 - 0.25 * abs(abs(rp.x) - 0.145)) / 0.034;
			float lf = fract(l);
			float lk = smoothstep(0.02, 0.06, rp.z) * smoothstep(0.185, 0.165, rp.z);
			c = mix(c, c * mix(0.72, 1.06, smoothstep(0.0, 0.3, lf)), lk);
			c = mix(c, enamel_col * 0.8, band(lf - 0.06, 0.035) * lk * 0.7);
		} else if (a > 0.35 && a < 0.45) {
			// the belt's enameled middle: the staff in gold on blue
			float m = inside(abs(UV.y) - 0.74);
			vec3 b2 = enamel_col * (0.62 + 0.38 * ndv);
			b2 = mix(b2, gold_hi_col, clamp(st.x * 0.75 + st.y, 0.0, 1.0));
			c = mix(c, b2, m);
			gl = m;
		} else if (a > 0.25 && a < 0.35) {
			// a pauldron's cap: a fine ring of enamel in from its edge
			float e = max(1.0 - (1.0 - abs(UV.x)) * 2.4, abs(UV.y * 2.0 - 1.0));
			c = mix(c, enamel_col * 0.8, band(e - 0.82, 0.024));
			c = mix(c, silver_hi_col, band(e - 0.86, 0.014) * 0.6);
			// (and flutes fanning down to it, as the barbs of one broad feather)
			float fl = band(sin(UV.x * 11.0), 0.13) * smoothstep(0.3, 0.55, UV.y) * inside(UV.y - 0.88) * inside(abs(UV.x) - 0.86);
			c = mix(c, enamel_col * 0.85, fl * 0.75);
		}
		vec3 enc = mix(enamel_col * 0.8, enamel_col * 1.25, sky);
		c = mix(c, enc, en);
		rough = mix(0.24, 0.14, max(en, gl)); spec = 0.55; metal = 0.32 * (1.0 - max(en, gl));
		emit = c * mix(0.3, 0.22, max(en, gl)) + bounce * (1.0 - max(en, gl));
	} else if (part > 2.5 && part < 3.5) {
		c = gold;
		rough = 0.26; spec = 0.55; metal = 0.3;
		emit = c * 0.2;
	} else if (part > 3.5 && part < 4.5) {
		c = mix(leather_dark_col, leather_col, 0.3 + 0.7 * ndv) * (0.55 + 0.9 * vcol.r);
		c *= 0.92 + 0.16 * n3(rp * 210.0);
		float stitch = band(abs(UV.x) - 0.72, 0.07) * smoothstep(0.3, 0.42, abs(fract(UV.y * 90.0) - 0.5));
		c = mix(c, white_shade_col, stitch * 0.7 * step(0.3, vcol.r));
		rough = 0.5; spec = 0.4; emit = c * 0.1;
	} else if (part > 4.5 && part < 5.5) {
		// sapphire, lit from within at its heart
		float f = pow(ndv, 3.0);
		c = mix(gem_col * 0.55, gem_col * 1.25, f);
		c = mix(c, vec3(1.0), smoothstep(0.35, 0.9, ry) * 0.45);
		emit = gem_col * (0.3 + 0.3 * f);
		rough = 0.06; spec = 0.9;
	} else if (skirt) {
		// white wool-silk, its shade cold; round every edge a blue border with the staff sewn on it in silver
		// (its pleats, _skirt_pt's, in shade between; a breath of ice toward the hem)
		float sth = atan(rp.x, rp.z + 0.018);
		float pl = sin(sth * 11.0 + 0.6 * sin(sth * 3.0));
		float fk = smoothstep(1.15, 0.6, rp.y);
		c = mix(white_shade_col, white_col, smoothstep(0.1, 0.75, ndv) * (1.0 - 0.75 * fk * smoothstep(0.3, -0.9, pl)));
		c = mix(c, c * mix(ice_col, vec3(1.0), 0.35), 0.6 * (1.0 - smoothstep(0.08, 0.36, UV.y)));
		float weave = n3(vec3(rp.x * 300.0, rp.y * 300.0, rp.z * 300.0));
		c *= 0.975 + 0.04 * weave;
		float edge = min(UV.y, UV2.x);
		vec3 bd = mix(doublet_col * 0.62, doublet_col, 0.3 + 0.7 * ndv);
		float low = inside(UV.y - 0.094);
		float brd = max(low, inside(UV2.x - 0.016));
		bd = mix(bd, silver_hi_col, clamp(st.x * 0.7 + st.y, 0.0, 1.0) * inside(0.02 - UV2.x));
		if (rp.z > 0.08 && abs(rp.x) < 0.1) {
			// on the panel in front a lyre, sewn in blue, its strings in silver blue
			vec2 l = vec2(abs(rp.x), rp.y - 0.755);
			float ld = l.y < 0.0 ? abs(length(l) - 0.05) : abs(l.x - (0.05 - 0.02 * sin(min(l.y / 0.085, 1.0) * 1.5708)));
			if (l.y > 0.085) { ld = abs(length(l - vec2(0.046, 0.085)) - 0.016); }
			ld = min(ld - 0.0052, max(abs(l.y - 0.07) - 0.0036, l.x - 0.03));
			ld = min(ld, max(abs(l.y + 0.053) - 0.007, l.x - 0.016));
			float ls = max(min(l.x, min(abs(l.x - 0.0095), abs(l.x - 0.019))) - 0.0013, max(l.y - 0.07, -l.y - 0.044));
			c = mix(c, enamel_col, inside(ls) * 0.7);
			c = mix(c, bd, inside(ld));
		}
		c = mix(c, bd, brd);
		c = mix(c, bd, band(UV.y - 0.112, 0.0018) * inside(0.03 - UV2.x));
		c = mix(c, silver_hi_col * 0.97, max(band(UV.y - 0.094, 0.0026) * inside(0.016 - UV2.x), max(band(UV2.x - 0.016, 0.0022) * inside(0.094 - UV.y), band(edge - 0.003, 0.003))));
		back = c * 0.25;
		emit = c * 0.12;
		rough = 0.78; spec = 0.2;
		if (!FRONT_FACING) { c = mix(leather_col, lining_col, 0.3 + 0.7 * ndv); emit = c * 0.1; back = vec3(0.0); }
	} else if (part > 6.5 && part < 7.5) {
		// a feather of silver: slanting barbs cut into it, a bright rim and rib, its point dipped in blue
		float w = abs(UV.x);
		float bs = (UV.y * 9.0 + w * 1.3) * 2.2;
		float bk = 1.0 - smoothstep(0.2, 0.6, fwidth(bs));
		vec3 tipc = mix(ice_col, mix(enamel_col, doublet_col, 0.4) * (0.8 + 0.5 * sky), smoothstep(0.35, 1.0, UV.y));
		float dip = smoothstep(0.95 - 0.75 * UV2.y, 1.25 - 0.65 * UV2.y, UV.y + 0.05 * sin(UV2.x * 40.0));
		if (UV2.y < 0.001) { c = gold; } else { c = mix(silver, tipc, dip * step(0.01, UV2.y)); }
		c *= 1.0 - 0.1 * (0.5 + 0.5 * sin(bs * 6.2832)) * bk * smoothstep(0.1, 0.3, w);
		c *= mix(0.72, 1.0, smoothstep(0.0, 0.3, UV.y)) * (0.94 + 0.12 * fract(UV2.x * 7.13));
		c = mix(c, c * 0.72, band(w - 0.14, 0.05) * (1.0 - smoothstep(0.8, 1.0, UV.y)));
		c = mix(c, UV2.y < 0.001 ? gold_hi_col : silver_hi_col, smoothstep(0.86, 0.97, w) * 0.75);
		emit = c * 0.26 + bounce * 0.7 * step(0.001, UV2.y);
		rough = 0.28; spec = 0.5; metal = 0.25;
		if (!FRONT_FACING) { c = silver_dark_col * 0.8; emit = vec3(0.0); }
	} else if (part > 7.5 && part < 8.5) {
		// close quilted leggings, a shade lighter where they turn to the light; a diamond stitch
		c = mix(legging_col * 0.7, legging_col * 1.25, ndv);
		float q1 = UV.x * 12.0 + rp.y * 22.0;
		float q2 = UV.x * 12.0 - rp.y * 22.0;
		float qk = 1.0 - smoothstep(0.2, 0.5, max(fwidth(q1), fwidth(q2)));
		c *= 1.0 - 0.22 * qk * max(smoothstep(0.1, 0.0, abs(fract(q1) - 0.5)), smoothstep(0.1, 0.0, abs(fract(q2) - 0.5)));
		rough = 0.75; spec = 0.25; emit = c * 0.1;
	} else if (part > 8.5 && part < 9.5) {
		c = ash_col * mix(0.8, 1.0, ndv);
		c = mix(c, silver_hi_col, smoothstep(0.3, 0.9, ry) * 0.5);
		// rings of blue inlaid round the stock
		float l = UV2.y;
		c = mix(c, enamel_col, max(max(band(l + 0.39, 0.003), band(l + 0.376, 0.0016)), max(band(l + 0.155, 0.003), band(l - 0.045, 0.003))) * step(0.0001, abs(l)));
		rough = 0.2; spec = 0.5; emit = c * 0.12;
	} else if (part > 9.5 && part < 10.5) {
		// a lit string: a slow gleam runs along them
		float g = 0.5 + 0.5 * sin(rp.y * 9.0 - TIME * 1.6 + rp.x * 14.0);
		c = mix(glow_col, vec3(1.0), 0.35 + 0.3 * g);
		emit = glow_col * (0.55 + 0.3 * g);
		rough = 0.4;
	} else if (part > 10.5 && part < 11.5) {
		// the blade: white hot down its middle, blue toward its edges, the heat wandering slowly along it
		float w = abs(UV.x);
		float n = n3(vec3(UV.x * 2.0, UV.y * 9.0 + TIME * 0.9, TIME * 0.35));
		c = mix(vec3(1.0), ice_col, smoothstep(0.15, 0.7, w + 0.25 * n));
		c = mix(c, gem_col * 1.25, smoothstep(0.72, 1.0, w) * 0.55);
		emit = c * (0.72 + 0.2 * n);
		rough = 0.3;
	} else if (part > 11.5) {
		// a lens: deep blue, a pale ring, the sky in it
		c = mix(enamel_col * 1.1, ice_col, pow(1.0 - ndv, 2.0));
		c = mix(c, vec3(1.0), smoothstep(0.4, 0.75, ry) * 0.6);
		emit = gem_col * 0.35;
		rough = 0.05; spec = 0.9;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""

# The flames round the blade. The ribbon's points all lie on the blade's middle line; each is moved out to its side as the eye sees
# it. Tongues lick up (the world's up) and back toward the hilt: a soft noise carried along, cut by how far it is from the steel.
const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha, fog_disabled;
uniform vec3 along;
varying float up_side;
varying float wide;
const float HALF = 0.13;

float fh(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5)) + 32768); uint x = q.x * 1664525u + q.y * 1013904223u; x = (x ^ (x >> 16u)) * 2246822519u; x ^= x >> 13u; return float(x & 65535u) / 65535.0; }
float fn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(fh(i), fh(i + vec2(1.0, 0.0)), f.x), mix(fh(i + vec2(0.0, 1.0)), fh(i + 1.0), f.x), f.y);
}

void vertex() {
	vec3 a = normalize((MODELVIEW_MATRIX * vec4(along, 0.0)).xyz);
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 s = cross(a, normalize(p));
	float l = length(s);
	s = l > 1e-4 ? s / l : vec3(1.0, 0.0, 0.0);
	float k = length(MODELVIEW_MATRIX[0].xyz);
	wide = k;
	vec3 upv = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	up_side = dot(s, upv);
	p += s * UV.x * HALF * k;
	VERTEX = (inverse(MODELVIEW_MATRIX) * vec4(p, 1.0)).xyz;
}

void fragment() {
	float u = UV.y;
	float x = UV.x * HALF;                         // metres from the blade's middle, as built
	// (the side that looks up burns higher)
	float hi = 0.5 + 0.5 * clamp(up_side * sign(UV.x) * 2.2, -1.0, 1.0);
	float ax = abs(x);
	float t = TIME;
	float y = u * 0.75;                            // metres along
	// the flames' own way: out from the steel and back up toward the hilt
	float own = UV.x > 0.0 ? 31.0 : 0.0;
	float n = fn(vec2(y * 17.0 + ax * 14.0 + t * 1.9 + own, ax * 15.0 - t * 2.1)) * 0.62 + fn(vec2(y * 39.0 + ax * 30.0 + t * 3.4 + 7.0 + own, ax * 34.0 - t * 3.7)) * 0.38;
	float ends = smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.86, 1.0, u));
	float reach = (0.03 + 0.078 * hi * (0.55 + 0.45 * sin(y * 11.0 + t * 1.3))) * (0.35 + 0.65 * ends);
	float d = ax / max(reach, 0.004);
	float f = n * 1.15 + 0.42 - d * 0.92;
	float body = smoothstep(0.1, 0.34, f) * smoothstep(0.0, 0.06, ends);
	float hot = smoothstep(0.52, 0.95, f);
	// gold at the very edge, blue inside, white by the steel
	vec3 col = mix(vec3(1.0, 0.5, 0.06), vec3(0.16, 0.47, 1.0), smoothstep(0.3, 0.5, f));
	col = mix(col, vec3(0.86, 0.96, 1.0), hot);
	float halo = exp(-ax * ax / 0.0011) * 0.22 * ends;
	float al = body * mix(0.92, 0.72, hot);
	vec3 lin = pow(max(col, vec3(0.0)), vec3(2.2));
	float edge = 1.0 - smoothstep(0.82, 1.0, abs(UV.x));
	ALBEDO = (lin * body * 1.15 + vec3(0.1, 0.32, 0.9) * halo) * edge;
	ALPHA = clamp(al, 0.0, 1.0) * edge;
}
"""
