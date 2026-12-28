# The ordinary garden (Ted, Dec 6: "we have almost no regular non-hell flowers, only daisies and tulips"). Grown with
# flora.gd's kit, like the hell garden (evil_flora.gd) and heaven's (flora_divine.gd).
#
#   structures (what grows in the ground: plants.gd, never a disguise)
#     flowers_roses_climbing  climbing roses on a painted trellis      flowers_rose_bush   a rose bush in bloom
#     flowers_wild            wildflowers: poppies, cornflowers, ox-eye daisies, buttercups, cow parsley, grasses
#     flowers_lavender        a mound of lavender                      flowers_sunflowers  a stand of sunflowers
#     flowers_hollyhocks      hollyhocks against nothing in particular flowers_bed_round   a round bed, stones round it
#     flowers_roses_red / _pink / _white / _yellow   a planted clump of garden roses, one colour each (Dec 10)
#     flowers_rose_arch       a painted timber arch to walk under, climbing roses over it (Dec 10)
#   props (potted and cut flowers: demons can be these)
#     flower_pot_geraniums, flower_vase_roses, flower_bucket_tulips
extends RefCounted

const Flora = preload("res://scripts/flora.gd")
const FlowerColors = preload("res://scripts/flower_colors.gd")
const KP = preload("res://scripts/kitchen_parts.gd")
const Potting = preload("res://scripts/potting.gd")

# kind -> label, radius, height (the collision cylinder, plants.gd); "box": a box instead (centred, standing on y = 0);
# "hit": [radius, height] when what you bump into is smaller than the plant; "boxes": [[middle, size], ...] to bump into
# instead of the one shape (the rose arch's two sides: you walk through under its top).
const GROWING := {
	"flowers_roses_climbing": {"label": "Climbing roses (trellis)", "radius": 0.65, "height": 2.1, "box": Vector3(1.32, 2.1, 0.12)},
	"flowers_rose_bush": {"label": "Rose bush", "radius": 0.5, "height": 0.95},
	"flowers_wild": {"label": "Wildflowers", "radius": 0.48, "height": 0.66, "walk": true},
	"flowers_lavender": {"label": "Lavender", "radius": 0.42, "height": 0.64, "walk": true},
	"flowers_sunflowers": {"label": "Sunflowers", "radius": 0.45, "height": 2.1, "hit": [0.22, 2.0]},
	"flowers_hollyhocks": {"label": "Hollyhocks", "radius": 0.4, "height": 1.95, "hit": [0.22, 1.85]},
	"flowers_bed_round": {"label": "Round flower bed", "radius": 0.86, "height": 0.42, "hit": [0.86, 0.1]},
	# (Ted, Dec 10, T17: "Please add roses to the list of foliage options")
	"flowers_roses_red": {"label": "Roses (red)", "radius": 0.34, "height": 0.9, "hit": [0.22, 0.85], "walk": true},
	"flowers_roses_pink": {"label": "Roses (pink)", "radius": 0.34, "height": 0.9, "hit": [0.22, 0.85], "walk": true},
	"flowers_roses_white": {"label": "Roses (white)", "radius": 0.34, "height": 0.9, "hit": [0.22, 0.85], "walk": true},
	"flowers_roses_yellow": {"label": "Roses (yellow)", "radius": 0.34, "height": 0.9, "hit": [0.22, 0.85], "walk": true},
	"flowers_rose_arch": {"label": "Rose arch (walk under)", "radius": 0.95, "height": 2.7, "box": Vector3(1.9, 2.7, 0.6),
			"boxes": [[Vector3(-0.8, 0.95, 0), Vector3(0.14, 1.9, 0.52)], [Vector3(0.8, 0.95, 0), Vector3(0.14, 1.9, 0.52)]]},
}
# Potted and cut flowers are props (PropLib merges these, as it does EvilFlora.TYPES).
const TYPES := {
	"flower_pot_geraniums": {"shape": "cylinder", "radius": 0.2, "height": 0.5, "label": "Potted geraniums", "tint": true, "hp": 45, "speed": 7.0, "mass": 0.6, "cat": "Village & nature"},
	"flower_vase_roses": {"shape": "cylinder", "radius": 0.15, "height": 0.62, "label": "Vase of roses", "tint": true, "hp": 40, "speed": 7.2, "mass": 0.5, "cat": "Village & nature"},
	"flower_bucket_tulips": {"shape": "cylinder", "radius": 0.19, "height": 0.6, "label": "Bucket of tulips", "tint": true, "hp": 45, "speed": 7.0, "mass": 0.6, "cat": "Village & nature"},
}

const LEAF := Color(0.2, 0.38, 0.14)
const ROSE_LEAF := Color(0.16, 0.32, 0.13)
const CANE := Color(0.3, 0.36, 0.16)
const PAINT := Color(0.9, 0.9, 0.86)

static var sun_necks := []   # the sunflowers' necks, where each head turns (filled as their mesh is built)


# (`look`: which of its colors: flower_colors.gd, Dec 27)
static func make(kind: String, root: Node3D, look := 0) -> bool:
	if kind in ["bush", "bush_flowering"]:   # (plants.gd asks here before classic_props)
		_garden_bush(root, kind == "bush_flowering", look)
		return true
	if not GROWING.has(kind) and not TYPES.has(kind):
		return false
	var mi := MeshInstance3D.new()
	mi.name = "Plant"
	mi.mesh = mesh(kind, look)
	mi.material_override = Flora.sun_material(sun_necks) if kind == "flowers_sunflowers" else Flora.material()
	root.add_child(mi)
	if kind == "flower_pot_geraniums":   # (its pot and the bucket, with their soil: potting.gd, Dec 20)
		Potting.put(root, kind, "clay", _geranium_pot)
	elif kind == "flower_bucket_tulips":
		Potting.put(root, kind, "zinc", _tulip_bucket)
	return true


static func mesh(kind: String, look := 0) -> ArrayMesh:
	var me: GDScript = load("res://scripts/flora_garden.gd")
	var pick := FlowerColors.pick(kind, look)
	return Flora.cached(FlowerColors.key(kind, look), func(b: Flora.Bag) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(kind)
		me.call("_" + kind, b, rng, pick))


# ---------------------------------------------------------------- kit

# A box from a to c, w across (toward `across`), d deep. UV.y runs in metres along it (painted timber's grain).
static func box(b: Flora.Bag, a: Vector3, c: Vector3, w: float, d: float, col: Color, kind := 31, across := Vector3.RIGHT) -> void:
	var ax := (c - a)
	var len := ax.length()
	ax = ax.normalized()
	var x := (across - ax * across.dot(ax)).normalized()
	var z := ax.cross(x).normalized()
	var hx := x * w * 0.5
	var hz := z * d * 0.5
	for f in 6:
		var n: Vector3
		var e1: Vector3
		var e2: Vector3
		var o: Vector3
		match f:
			0: n = x; o = a + hx; e1 = hz * 2.0; e2 = ax * len
			1: n = -x; o = a - hx; e1 = hz * 2.0; e2 = ax * len
			2: n = z; o = a + hz; e1 = hx * 2.0; e2 = ax * len
			3: n = -z; o = a - hz; e1 = hx * 2.0; e2 = ax * len
			4: n = ax; o = c; e1 = hx * 2.0; e2 = hz * 2.0
			_: n = -ax; o = a; e1 = hx * 2.0; e2 = hz * 2.0
		var base := o - e1 * 0.5 - (e2 * 0.5 if f >= 4 else Vector3.ZERO)
		var i0 := b.put(base, n, col, Vector2(kind * 2.0, 0.0), b.sway)
		var i1 := b.put(base + e1, n, col, Vector2(kind * 2.0 + 0.999, 0.0), b.sway)
		var i2 := b.put(base + e1 + e2, n, col, Vector2(kind * 2.0 + 0.999, len if f < 4 else 0.05), b.sway)
		var i3 := b.put(base + e2, n, col, Vector2(kind * 2.0, len if f < 4 else 0.05), b.sway)
		b.tri(i0, i1, i2)
		b.tri(i0, i2, i3)


# A turned shape (a pot, a vase, a bucket) round the y axis at `at`: prof = [Vector2(radius, height)], bottom to top,
# and back down the inside if it goes that way. UV.y is how far up the outside (0..1).
static func lathe(b: Flora.Bag, at: Vector3, prof: Array, col: Color, kind: int, sides := 18, tints := []) -> void:
	var rows := []
	var m := prof.size()
	var top := 0.0
	for p: Vector2 in prof:
		top = maxf(top, p.y)
	for i in m:
		var p: Vector2 = prof[i]
		var t2: Vector2 = (prof[mini(i + 1, m - 1)] as Vector2) - (prof[maxi(i - 1, 0)] as Vector2)
		var n2 := Vector2(t2.y, -t2.x).normalized()
		var row := []
		var c: Color = tints[i] if tints.size() > i else col
		for j in sides + 1:
			var a := TAU * j / sides
			var d := Vector3(cos(a), 0, sin(a))
			row.append(b.put(at + d * p.x + Vector3(0, p.y, 0), (d * n2.x + Vector3(0, n2.y, 0)).normalized(), c, Vector2(kind * 2.0 + float(j) / sides * 0.999, p.y / top), b.sway))
		rows.append(row)
	for i in m - 1:
		for j in sides:
			b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])


# A flat disc (soil in a pot, a bed's earth) at `at`, radius r, a little domed.
static func disc(b: Flora.Bag, at: Vector3, r: float, dome: float, col: Color, kind := 32, sides := 18) -> void:
	var mid := b.put(at + Vector3(0, dome, 0), Vector3.UP, col, Vector2(kind * 2.0 + 0.5, 0.5), b.sway)
	var ring := []
	for j in sides + 1:
		var a := TAU * j / sides
		ring.append(b.put(at + Vector3(cos(a) * r, 0, sin(a) * r), Vector3(cos(a) * dome * 2.0, 1.0, sin(a) * dome * 2.0).normalized(), col, Vector2(kind * 2.0 + 0.5 + 0.5 * cos(a), 0.5 + 0.5 * sin(a)), b.sway))
	for j in sides:
		b.tri(mid, ring[j], ring[j + 1])


# Copy a cached flora mesh into the bag, moved by xf, its colours multiplied by tint (as a MultiMesh instance's would be).
static func stamp(b: Flora.Bag, m: ArrayMesh, xf: Transform3D, tint := Color.WHITE) -> void:
	var arr := m.surface_get_arrays(0)
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cc: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uu: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var u2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var nb := xf.basis.inverse().transposed()
	var base := b.v.size()
	for i in vv.size():
		b.v.append(xf * vv[i])
		b.n.append((nb * nn[i]).normalized())
		b.c.append(cc[i] * tint)
		b.uv.append(uu[i])
		b.uv2.append(u2[i] + Vector2(b.sway0, 0.0))
	for i in ii:
		b.ix.append(base + i)


static func _frame(face: Vector3) -> Array:
	face = face.normalized()
	var u := face.cross(Vector3.FORWARD if absf(face.z) < 0.9 else Vector3.RIGHT).normalized()
	return [face, u, face.cross(u)]


# ---------------------------------------------------------------- blossoms

# A rose: a tight bud of petals in the middle, cupped ones round it, the outer ones opening and rolling back at their
# lips, green sepals under it. s = its radius; open 0 (a bud) .. 1 (full).
static func rose(b: Flora.Bag, at: Vector3, face: Vector3, s: float, col: Color, open := 0.7, green := false) -> void:
	var f: Array = _frame(face)
	face = f[0]
	var rings := [[3, 0.1, 0.5, 0.42], [5, 0.38, 0.72, 0.62], [5, 0.75, 0.88, 0.78], [6, 1.15, 1.0, 0.86]]
	var n_r := 2 + int(round(open * 2.0))
	for r in n_r:
		var n: int = rings[r][0]
		var op: float = float(rings[r][1]) * (0.5 + 0.5 * open)
		for i in n:
			var a := TAU * (i + 0.37 * r) / n + 0.3 * r
			var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
			var along := (face * cos(op) + d * sin(op)).normalized()
			var out := (-d * cos(op) + face * sin(op)).normalized()
			var l := s * float(rings[r][2])
			var shade := col.darkened(0.25 - 0.06 * r)
			b.leaf(at + d * s * 0.05 * r - face * s * 0.08, along, out, l, s * float(rings[r][3]) * 1.1, 2, shade, col.lightened(0.06 + 0.03 * r), 3, -0.25 + 0.45 * r * open, 0.85 - 0.12 * r, 2)
	for i in 5:   # sepals
		var a := TAU * i / 5.0 + 0.2
		var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
		b.leaf(at - face * s * 0.1, (d - face * 0.4).normalized(), face, s * 0.7, s * 0.18, 9 if green else 3, LEAF.darkened(0.1), LEAF, 2, 0.4)
	b.ball(at - face * s * 0.16, Vector3.ONE * s * 0.22, LEAF.darkened(0.05), 6, 3, 8 if green else 6)


# A rose's leaf: a stalk, a leaflet at its tip and two pairs down it, toothed, dark and glossy.
static func rose_leaf(b: Flora.Bag, at: Vector3, dir: Vector3, up: Vector3, s: float, col := ROSE_LEAF, kind := 0) -> void:
	dir = dir.normalized()
	var side := dir.cross(up).normalized()
	b.leaf(at + dir * s * 0.9, dir, up, s * 0.55, s * 0.34, kind, col.darkened(0.08), col.lightened(0.08), 2, 0.3, 0.25)
	for k in 2:
		var p := at + dir * s * (0.25 + 0.38 * k)
		for e: float in [-1.0, 1.0]:
			b.leaf(p, (side * e + dir * 0.6).normalized(), up, s * (0.42 + 0.05 * k), s * 0.27, kind, col.darkened(0.1), col.lightened(0.06), 1, 0.25, 0.2)


# A cup of n broad petals (a poppy, a buttercup, a hollyhock), its eye a dark knob or a gold boss.
static func cup(b: Flora.Bag, at: Vector3, face: Vector3, s: float, col: Color, throat: Color, n := 4, depth := 0.6, eye := Color(0.08, 0.06, 0.05)) -> void:
	var f: Array = _frame(face)
	face = f[0]
	for i in n:
		var a := TAU * i / n + 0.2
		var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
		var along := (d * (1.0 - depth * 0.6) + face * depth).normalized()
		b.leaf(at + d * s * 0.05 + face * 0.0012 * (i % 2), along, (face - d * depth).normalized(), s, s * 1.05, 2, throat, col, 2, -0.15, 0.3, 2)
	b.ball(at + face * s * 0.08, Vector3(s * 0.2, s * 0.14, s * 0.2), eye, 7, 3, 6 if eye.r < 0.5 else 7, Color(-1, 0, 0), Basis(f[1], face, f[2]), 0.3, 1.0)


# ---------------------------------------------------------------- structures

# Climbing roses on a white trellis (1.3 x 2.1 m, 12 cm deep): two posts, rails and slats in a grid, canes winding up
# through it, leaves all over, roses thickest at the top.
static func _flowers_roses_climbing(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	var W := 1.2
	var H := 2.05
	b.sway = 0.0
	for e: float in [-1.0, 1.0]:
		box(b, Vector3(e * W * 0.5, -0.02, 0), Vector3(e * W * 0.5, H, 0), 0.05, 0.05, PAINT, 31, Vector3.RIGHT)
		box(b, Vector3(e * W * 0.5, H, 0), Vector3(e * W * 0.5, H + 0.035, 0), 0.07, 0.07, PAINT, 31, Vector3.RIGHT)   # post caps
	box(b, Vector3(-W * 0.5 - 0.04, H - 0.03, 0), Vector3(W * 0.5 + 0.04, H - 0.03, 0), 0.05, 0.04, PAINT, 31, Vector3.UP)
	for k in 6:   # the slats: upright ones in front, level ones behind them
		var x := lerpf(-W * 0.5 + 0.18, W * 0.5 - 0.18, k / 5.0)
		box(b, Vector3(x, 0.15, 0.022), Vector3(x, H - 0.05, 0.022), 0.025, 0.012, PAINT.darkened(0.03), 31, Vector3.RIGHT)
	for k in 9:
		var y := lerpf(0.3, H - 0.18, k / 8.0)
		box(b, Vector3(-W * 0.5 + 0.025, y, -0.006), Vector3(W * 0.5 - 0.025, y, -0.006), 0.025, 0.012, PAINT.darkened(0.03), 31, Vector3.UP)
	# canes: up from the foot, winding left and right across the grid
	var tips := []
	for c in 7:
		var x0 := rng.randf_range(-0.2, 0.2)
		var p := Vector3(x0, 0.0, 0.05)
		var pts := [p]
		var radii := [0.013]
		var steps := 16
		var reach := rng.randf_range(1.55, 2.1)
		var wander := rng.randf_range(0.5, 0.75) * (1.0 if c % 2 == 0 else -1.0)
		for k in steps:
			var t := float(k + 1) / steps
			var x := x0 + wander * sin(t * 2.2 + c) * (0.3 + t) + rng.randf_range(-0.04, 0.04)
			x = clampf(x, -W * 0.48, W * 0.48)
			p = Vector3(x, reach * t, 0.05 + 0.03 * sin(t * 9.0 + c))
			pts.append(p)
			radii.append(lerpf(0.013, 0.004, t))
		b.sway = 0.0
		b.tube(pts, radii, CANE.darkened(0.15), 5, 6, CANE)
		for k in range(2, pts.size(), 2):   # thorns
			var q: Vector3 = pts[k]
			b.spike(q, Vector3(cos(k * 2.3), 0.2, absf(sin(k * 2.3))) * 0.012, 0.0025, Color(0.45, 0.25, 0.16), Vector3(0, 0.004, 0), 4, 14, 2)
		for k in range(3, pts.size()):
			var q: Vector3 = pts[k]
			var t := float(k) / steps
			b.sway = 0.25 * t
			for m in 2:
				var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.6), rng.randf_range(0.4, 1.0)).normalized()
				rose_leaf(b, q, dir, (Vector3.BACK + Vector3.UP * 0.4).normalized(), rng.randf_range(0.07, 0.095))
			if t > 0.35 and rng.randf() < 0.22 + 0.4 * t:
				tips.append(q)
		tips.append(pts[-1])
	var cols := [Color(0.82, 0.08, 0.16), Color(0.92, 0.42, 0.55), Color(0.95, 0.75, 0.78)]
	var col: Color = cols[0] if pick.is_empty() else pick[0]
	for i in tips.size():
		var q: Vector3 = tips[i]
		b.sway = 0.3
		var face := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.6), 1.0).normalized()
		var at := q + face * 0.035
		b.tube([q, at], [0.004, 0.0035], CANE, 4, 6)
		if i % 6 == 5:
			rose(b, at, face, 0.03, col, 0.0)   # a bud
		else:
			rose(b, at, face, rng.randf_range(0.04, 0.055), col.lightened(rng.randf_range(-0.05, 0.08)), rng.randf_range(0.6, 1.0))


# A rose bush in bloom: canes arching out of the ground, leaves along them, roses and buds at their ends.
static func _flowers_rose_bush(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	var cols := [Color(0.85, 0.1, 0.14), Color(0.96, 0.55, 0.62), Color(0.98, 0.82, 0.3), Color(0.98, 0.95, 0.9)]
	var col: Color = cols[rng.randi() % 2]
	if not pick.is_empty():
		col = pick[0]
	for c in 14:
		var a := c * 2.4 + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var h := rng.randf_range(0.55, 0.88)
		var out := rng.randf_range(0.18, 0.4)
		var pts := []
		var radii := []
		for k in 9:
			var t := k / 8.0
			pts.append(d * (0.02 + out * t * t + 0.03 * t) + Vector3(0, h * sin(t * PI * 0.5) - 0.08 * t * t * out, 0))
			radii.append(lerpf(0.011, 0.004, t))
		b.sway = 0.0
		b.tube(pts, radii, CANE.darkened(0.2), 5, 6, CANE)
		for k in range(2, 8, 2):
			var q: Vector3 = pts[k]
			b.spike(q, (d + Vector3(cos(k + a), 0.4, sin(k + a))).normalized() * 0.011, 0.0022, Color(0.45, 0.25, 0.16), Vector3(0, 0.003, 0), 4, 14, 2)
		for k in range(2, 9):
			var q: Vector3 = pts[k]
			var t := k / 8.0
			b.sway = 0.4 * t
			for m in 3:
				var ld := (d * rng.randf_range(0.2, 1.0) + Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 0.8), rng.randf_range(-1, 1))).normalized()
				rose_leaf(b, q, ld, (Vector3.UP + ld * -0.3).normalized(), rng.randf_range(0.06, 0.085))
		b.sway = 0.45
		var tip: Vector3 = pts[8]
		var face := (d * 0.6 + Vector3.UP).normalized()
		rose(b, tip + face * 0.03, face, rng.randf_range(0.045, 0.06), col.lightened(rng.randf_range(-0.05, 0.06)), rng.randf_range(0.6, 1.0))
		if c % 3 == 0:
			var q2: Vector3 = pts[6]
			var f2 := (d + Vector3.UP * 0.5 + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))).normalized()
			b.tube([q2, q2 + f2 * 0.05], [0.003, 0.0025], CANE, 4, 6)
			rose(b, q2 + f2 * 0.07, f2, 0.032, col, 0.0)
	b.squeeze(1.0)


# Garden roses (Ted, Dec 10, T17: "Please add roses to the list of foliage options"): a planted clump of upright
# roses, one colour to a kind, long canes zigzagging a little at each leaf, thorns, a rose at every tip and buds on
# side shoots, out of a woody crown in a ring of dark soil.
const ROSE_COLOURS := {"red": Color(0.74, 0.03, 0.09), "pink": Color(0.95, 0.52, 0.64), "white": Color(0.97, 0.95, 0.89),
		"yellow": Color(0.99, 0.8, 0.22)}


static func _flowers_roses_red(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	_roses(b, rng, ROSE_COLOURS["red"] if pick.is_empty() else pick[0])


static func _flowers_roses_pink(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	_roses(b, rng, ROSE_COLOURS["pink"] if pick.is_empty() else pick[0])


static func _flowers_roses_white(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	_roses(b, rng, ROSE_COLOURS["white"] if pick.is_empty() else pick[0])


static func _flowers_roses_yellow(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	_roses(b, rng, ROSE_COLOURS["yellow"] if pick.is_empty() else pick[0])


static func _roses(b: Flora.Bag, rng: RandomNumberGenerator, col: Color) -> void:
	b.sway = 0.0
	disc(b, Vector3(0, 0.0, 0), 0.3, 0.035, Color(0.27, 0.19, 0.13), 32, 20)
	b.ball(Vector3(0, 0.02, 0), Vector3(0.06, 0.035, 0.06), Color(0.2, 0.15, 0.1), 8, 4, 6, Color(-1, 0, 0), Basis(), 0.0, 1.0, 0.35)   # the woody crown
	for c in 9:
		var a := c * 2.4 + rng.randf_range(-0.25, 0.25)
		var d := Vector3(cos(a), 0, sin(a))
		var h := rng.randf_range(0.46, 0.74) * (1.0 if c > 1 else 1.12)
		var out := rng.randf_range(0.05, 0.2)
		var pts := []
		var radii := []
		for k in 8:
			var t := k / 7.0
			var zig := Vector3(cos(k * 1.9 + c), 0, sin(k * 1.9 + c)) * (0.012 if k > 0 and k < 7 else 0.0)
			pts.append(d * (0.035 + out * t) + Vector3(0, 0.03 + h * t, 0) + zig)
			radii.append(lerpf(0.01, 0.0045, t))
		b.sway = 0.0
		b.tube(pts, radii, CANE.darkened(0.25), 5, 6, CANE)
		for k in range(1, 7):   # thorns, hooked down a little
			var q: Vector3 = pts[k]
			b.spike(q + Vector3(0, 0.02, 0), (d.rotated(Vector3.UP, k * 2.1) + Vector3(0, 0.25, 0)).normalized() * 0.011, 0.0024, Color(0.5, 0.22, 0.14), Vector3(0, -0.004, 0), 4, 14, 2)
		for k in range(1, 7):   # leaves at every joint, two to a joint, turning round the cane
			var q: Vector3 = pts[k]
			var t := k / 7.0
			b.sway = 0.35 * t
			for e in 2:
				var la := a + k * 2.4 + e * 2.9
				var ld := (Vector3(cos(la), 0, sin(la)) + Vector3(0, 0.3 + 0.2 * e, 0)).normalized()
				rose_leaf(b, q, ld, (Vector3.UP - ld * 0.3).normalized(), rng.randf_range(0.075, 0.105) * (1.0 - 0.15 * t))
		if c % 3 != 2:   # a short leafy twig low down, to fill the clump out
			var q3: Vector3 = pts[2]
			var f3 := (d + Vector3.UP * 0.5 + Vector3(-d.z, 0, d.x) * 0.6).normalized()
			b.sway = 0.2
			b.tube([q3, q3 + f3 * 0.1], [0.004, 0.003], CANE, 4, 6)
			for e in 3:
				var ld3 := (f3 + Vector3(cos(e * 2.1 + a), 0.2, sin(e * 2.1 + a)) * 0.8).normalized()
				rose_leaf(b, q3 + f3 * (0.04 + 0.03 * e), ld3, (Vector3.UP - ld3 * 0.3).normalized(), rng.randf_range(0.07, 0.09))
		b.sway = 0.45
		var tip: Vector3 = pts[7]
		var face := (d * 0.35 + Vector3.UP + Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))).normalized()
		b.tube([tip, tip + face * 0.025], [0.0045, 0.004], CANE, 4, 6)
		rose(b, tip + face * 0.045, face, rng.randf_range(0.05, 0.064), col.lightened(rng.randf_range(-0.04, 0.06)), rng.randf_range(0.35, 0.85))
		if c % 2 == 0:   # a side shoot with a bud or a small rose
			var q2: Vector3 = pts[5]
			var f2 := (d + Vector3.UP * 0.9 + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))).normalized()
			b.sway = 0.35
			b.tube([q2, q2 + f2 * 0.06, q2 + f2 * 0.11 + Vector3(0, 0.02, 0)], [0.004, 0.0035, 0.003], CANE, 4, 6)
			if c % 4 == 0:
				rose(b, q2 + f2 * 0.11 + Vector3(0, 0.02, 0) + f2 * 0.03, f2, 0.03, col.darkened(0.05), 0.0)
			else:
				rose(b, q2 + f2 * 0.11 + Vector3(0, 0.02, 0) + f2 * 0.035, f2, 0.04, col.lightened(0.04), 0.4)


# A rose arch (T17 too): a white-painted timber arch to walk under, ladder-sided, a round top with cross ties, and
# climbing roses up both sides and over it. 1.5 m clear between the sides, 2.6 m to the crown.
const ARCH_X := 0.8     # the sides' middles (x)
const ARCH_Z := 0.22    # the front and back frames (z)
const ARCH_Y := 1.8     # where the round top starts


static func _arch_point(u: float, sx: float) -> Vector3:
	# along one side and over the top: u 0 at the foot, 1 at the crown (the side's share is its height's)
	var side := ARCH_Y / (ARCH_Y + ARCH_X * PI * 0.5)
	if u <= side:
		return Vector3(sx * ARCH_X, u / side * ARCH_Y, 0)
	var th := (u - side) / (1.0 - side) * PI * 0.5
	return Vector3(sx * ARCH_X * cos(th), ARCH_Y + ARCH_X * sin(th), 0)


static func _flowers_rose_arch(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	b.sway = 0.0
	var paint := PAINT
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			box(b, Vector3(sx * ARCH_X, -0.03, sz * ARCH_Z), Vector3(sx * ARCH_X, ARCH_Y + 0.02, sz * ARCH_Z), 0.06, 0.06, paint, 31, Vector3.RIGHT)
		for k in 7:   # the ladder rungs across each side
			var y := lerpf(0.25, ARCH_Y - 0.1, k / 6.0)
			box(b, Vector3(sx * ARCH_X, y, -ARCH_Z + 0.03), Vector3(sx * ARCH_X, y, ARCH_Z - 0.03), 0.028, 0.028, paint.darkened(0.03), 31, Vector3.RIGHT)
	# the round top: a curved rib over each frame (short straight lengths, each running a little into the next)
	var segs := 14
	for sz: float in [-1.0, 1.0]:
		for k in segs:
			var t0 := PI * float(k) / segs
			var t1 := PI * float(k + 1) / segs
			var p0 := Vector3(ARCH_X * cos(t0), ARCH_Y + ARCH_X * sin(t0), sz * ARCH_Z)
			var p1 := Vector3(ARCH_X * cos(t1), ARCH_Y + ARCH_X * sin(t1), sz * ARCH_Z)
			var dl := (p1 - p0).normalized() * 0.012
			box(b, p0 - dl, p1 + dl, 0.06, 0.06, paint, 31, Vector3.BACK)
	for k in 9:   # cross ties over the top
		var th := PI * (k + 0.5) / 9.0
		var p := Vector3(ARCH_X * cos(th), ARCH_Y + ARCH_X * sin(th), 0)
		box(b, p - Vector3(0, 0, ARCH_Z - 0.03), p + Vector3(0, 0, ARCH_Z - 0.03), 0.028, 0.028, paint.darkened(0.03), 31, Vector3(cos(th), sin(th), 0))
	# canes: three up each side, winding in and out of the rungs, the longest reaching past the crown
	var col: Color = (ROSE_COLOURS["pink"] as Color).lerp(ROSE_COLOURS["red"], 0.35) if pick.is_empty() else pick[0]
	var tips := []
	for sx: float in [-1.0, 1.0]:
		for c in 4:
			var reach := rng.randf_range(0.78, 1.08) if c != 1 else rng.randf_range(0.6, 0.8)
			var z0 := lerpf(-0.14, 0.14, c / 3.0) + rng.randf_range(-0.03, 0.03)
			var pts := []
			var radii := []
			var steps := 20
			for k in steps + 1:
				var u := reach * float(k) / steps
				var base := _arch_point(minf(u, 1.0), sx)
				if u > 1.0:   # past the crown: over onto the other side's curve
					base = _arch_point(2.0 - u, -sx)
				var outward := Vector3(base.x, base.y - ARCH_Y, 0).normalized() if base.y > ARCH_Y else Vector3(sx, 0, 0)
				var z := z0 + 0.19 * sin(u * 13.0 + c * 2.1 + sx)
				pts.append(base + outward * (0.06 + 0.035 * sin(u * 9.0 + c)) + Vector3(0, 0, z))
				radii.append(lerpf(0.014, 0.005, float(k) / steps))
			b.sway = 0.0
			b.tube(pts, radii, CANE.darkened(0.2), 5, 6, CANE)
			for k in range(2, pts.size(), 3):   # thorns
				var q: Vector3 = pts[k]
				b.spike(q, Vector3(cos(k * 2.3), 0.3, sin(k * 2.3)).normalized() * 0.012, 0.0025, Color(0.48, 0.24, 0.15), Vector3(0, -0.003, 0), 4, 14, 2)
			for k in range(3, pts.size()):
				var q: Vector3 = pts[k]
				var t := float(k) / steps
				b.sway = 0.2 + 0.2 * t
				var n := 3 if k % 2 == 0 else 2
				for m in n:
					var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.7), rng.randf_range(-1, 1)).normalized()
					rose_leaf(b, q, dir, (Vector3.UP + dir * -0.3).normalized(), rng.randf_range(0.075, 0.105))
				if t > 0.3 and rng.randf() < 0.2 + 0.45 * t:
					tips.append(q)
			tips.append(pts[-1])
	for i in tips.size():
		var q: Vector3 = tips[i]
		var face := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 0.8), rng.randf_range(-1, 1))
		face.z += signf(face.z) * 0.8   # (most face out of the arch's front or back)
		face = face.normalized()
		b.sway = 0.35
		var at := q + face * 0.035
		b.tube([q, at], [0.004, 0.0035], CANE, 4, 6)
		if i % 5 == 4:
			rose(b, at, face, 0.03, col, 0.0)   # a bud
		else:
			rose(b, at, face, rng.randf_range(0.042, 0.056), col.lightened(rng.randf_range(-0.06, 0.1)), rng.randf_range(0.55, 1.0))


# Wildflowers: a clump of meadow grasses with poppies, cornflowers, ox-eye daisies, buttercups and cow parsley in it.
static func _flowers_wild(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	var grass := Color(0.3, 0.48, 0.16)
	var pc: Array = [Color(0.92, 0.12, 0.06), Color(0.2, 0.32, 0.85), Color(0.35, 0.5, 1.0), Color(0.98, 0.97, 0.94), Color(1.0, 0.86, 0.1)] if pick.is_empty() else pick
	for i in 150:
		var a := i * 2.4
		var r := 0.42 * sqrt(i / 150.0)
		var d := Vector3(cos(a), 0, sin(a))
		b.sway = 0.9
		b.leaf(d * r, (Vector3.UP * rng.randf_range(1.0, 1.8) + d * rng.randf_range(0.1, 0.7)).normalized(), d, rng.randf_range(0.22, 0.46), rng.randf_range(0.012, 0.02), 1, grass.darkened(0.25), grass.lightened(0.2).lerp(Color(0.72, 0.68, 0.4), rng.randf() * 0.5), 3, rng.randf_range(0.4, 1.3))
	for i in 7:   # seed-heads of the grasses
		var a := i * 2.4 + 1.1
		var base := Vector3(cos(a), 0, sin(a)) * 0.25 * sqrt((i + 0.5) / 7.0)
		var top := base + Vector3(cos(a) * 0.08, rng.randf_range(0.5, 0.64), sin(a) * 0.08)
		b.sway = 1.0
		b.tube([base, base.lerp(top, 0.5), top], [0.0022, 0.0018, 0.0012], Color(0.55, 0.55, 0.3), 3, 6)
		b.leaf(top - Vector3(0, 0.06, 0), Vector3(cos(a) * 0.2, 1, sin(a) * 0.2).normalized(), Vector3(cos(a), 0, sin(a)), 0.075, 0.014, 24, Color(0.62, 0.58, 0.36), Color(0.75, 0.7, 0.45), 1)
	var flowers := ["poppy", "poppy", "corn", "daisy", "butter", "parsley", "corn", "poppy", "daisy", "butter", "poppy", "corn", "parsley", "butter", "daisy", "poppy", "corn", "butter",
			"daisy", "poppy", "corn", "butter", "daisy", "poppy", "parsley", "corn", "daisy", "poppy"]
	for i in flowers.size():
		var a := i * 2.4 + 0.5
		var r := 0.38 * sqrt((i + 0.4) / flowers.size())
		var d := Vector3(cos(a), 0, sin(a))
		var kind: String = flowers[i]
		var h := rng.randf_range(0.34, 0.6) * (1.15 if kind == "parsley" else 1.0)
		var top := d * r * 1.15 + Vector3(rng.randf_range(-0.03, 0.03), h, rng.randf_range(-0.03, 0.03))
		b.sway = 0.9
		b.tube([d * r * 0.8, d * r + Vector3(0, h * 0.5, 0), top], [0.0035, 0.003, 0.0026], grass.darkened(0.1), 4, 6)
		var face := (Vector3.UP + d * 0.5 + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))).normalized()
		match kind:
			"poppy":
				cup(b, top, face, rng.randf_range(0.035, 0.045), pc[0], Color(0.15, 0.04, 0.04), 4, 0.45)
			"corn":   # a cornflower: a ring of ragged blue florets round a darker heart
				var f: Array = _frame(face)
				for k in 9:
					var ka := TAU * k / 9.0
					var kd: Vector3 = f[1] * cos(ka) + f[2] * sin(ka)
					b.leaf(top, (kd + face * 0.35).normalized(), face, 0.028, 0.016, 3, pc[1], pc[2], 1, 0.2)
				b.ball(top, Vector3(0.008, 0.006, 0.008), Color(0.18, 0.12, 0.45), 6, 3, 6)
			"daisy":
				Flora.daisy(b, top, face, rng.randf_range(0.03, 0.038), pc[3], 14)
			"butter":
				cup(b, top, face, 0.017, pc[4], Color(0.95, 0.72, 0.05) if pick.is_empty() else (pc[4] as Color).darkened(0.12), 5, 0.5, Color(0.9, 0.75, 0.2))
			"parsley":   # cow parsley: an umbrella of little white heads
				var f: Array = _frame(Vector3.UP)
				for k in 8:
					var ka := TAU * k / 8.0 + i
					var tip: Vector3 = top + (f[1] * cos(ka) + f[2] * sin(ka)) * 0.055 + Vector3(0, 0.012, 0)
					b.tube([top, tip], [0.0012, 0.0011], grass, 3, 6)
					for m in 3:
						var mp: Vector3 = tip + (f[1] * cos(ka + m * 2.1) + f[2] * sin(ka + m * 2.1)) * 0.008
						b.leaf(mp, Vector3.UP, Vector3.BACK, 0.009, 0.009, 2, Color(0.95, 0.95, 0.9), Color.WHITE, 1)
						b.leaf(mp, Vector3.UP, Vector3.RIGHT, 0.009, 0.009, 2, Color(0.95, 0.95, 0.9), Color.WHITE, 1)


# Lavender: a mound of narrow grey-green leaves, and a crowd of stalks, each with its spike of purple florets.
static func _flowers_lavender(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	var leaf := Color(0.4, 0.5, 0.35)
	for i in 320:
		var a := i * 2.4
		var r := 0.31 * sqrt(i / 320.0)
		var d := Vector3(cos(a), 0, sin(a))
		var p := d * r + Vector3(0, 0.12 * sqrt(1.0 - r / 0.32), 0)
		b.sway = 0.5
		b.leaf(p, (Vector3.UP * rng.randf_range(0.6, 1.4) + d * rng.randf_range(0.4, 1.0)).normalized(), d, rng.randf_range(0.1, 0.17), 0.011, 1, leaf.darkened(0.25), leaf.lightened(0.12), 2, rng.randf_range(0.2, 0.7))
	for i in 72:
		var a := i * 2.4 + 0.3
		var r := 0.3 * sqrt((i + 0.5) / 72.0)
		var d := Vector3(cos(a), 0, sin(a))
		var base := d * r * 0.6 + Vector3(0, 0.08, 0)
		var top := d * (r + 0.06 + 0.12 * r) + Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(0.44, 0.58) - r * 0.25, rng.randf_range(-0.02, 0.02))
		b.sway = 1.1
		b.tube([base, base.lerp(top, 0.55) + Vector3(0, 0.02, 0), top], [0.0024, 0.002, 0.0017], leaf.darkened(0.1), 3, 6)
		var dir := (top - base.lerp(top, 0.55)).normalized()
		var spike := rng.randf_range(0.075, 0.11)
		var col := (Color(0.5, 0.38, 0.76) if pick.is_empty() else pick[0] as Color).lerp(Color(0.62, 0.46, 0.85) if pick.is_empty() else pick[1], rng.randf())
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
		for e in 2:   # two crossed cards: the shader draws the whorls of florets
			var out := side.rotated(dir, PI * 0.5 * e)
			b.leaf(top - dir * 0.004, dir, out, spike, 0.036, 24, col.darkened(0.15), col.lightened(0.08), 2)


# Sunflowers: four stalks, two of them head high, with broad rough leaves and great heads turned to the sun.
static func _flowers_sunflowers(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	var stalk := Color(0.32, 0.46, 0.16)
	var spots := [[Vector3(0.0, 0, 0.0), 1.95], [Vector3(0.16, 0, -0.12), 1.7], [Vector3(-0.17, 0, -0.06), 1.55], [Vector3(0.05, 0, 0.18), 1.25]]
	for s_i in spots.size():
		var base: Vector3 = spots[s_i][0]
		var h: float = spots[s_i][1]
		var lean := Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(0.02, 0.1))
		var pts := []
		var radii := []
		for k in 9:
			var t := k / 8.0
			pts.append(base + lean * t * t + Vector3(0, h * t, 0))
			radii.append(lerpf(0.017, 0.009, t))
		b.sway = 0.0
		b.tube(pts, radii, stalk.darkened(0.12), 7, 6, stalk)
		for k in range(1, 8):   # leaves, one a joint, turning round the stalk
			var q: Vector3 = pts[k]
			var t := k / 8.0
			var a := k * 2.4 + s_i
			var d := Vector3(cos(a), 0, sin(a))
			var ls := lerpf(0.3, 0.16, t)
			b.sway = 0.5 * t
			b.tube([q, q + d * 0.06 + Vector3(0, 0.03, 0)], [0.004, 0.0035], stalk, 4, 6)
			b.leaf(q + d * 0.06 + Vector3(0, 0.03, 0), (d + Vector3.UP * 0.25).normalized(), Vector3.UP, ls, ls * 0.85, 0, LEAF.darkened(0.1), LEAF.lightened(0.1), 3, 0.7, 0.2, 2)
		# the head, built facing +z and a little off it (each its own way); the shader turns it on its neck to follow
		# the sun (Flora.sun_material: Dec 10). Its corners carry the head's number in their colour's
		# alpha, and its neck (the stalk's top, where it turns) goes in sun_necks.
		var top: Vector3 = pts[8]
		var first := b.v.size()
		if sun_necks.size() <= s_i:
			sun_necks.append(top)
		var face := Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.15, 0.25), 1.0).normalized()
		var r := lerpf(0.09, 0.14, (h - 1.2) / 0.75)
		b.sway = 0.6
		var c := top + face * 0.065 + Vector3(0, -0.02, 0)   # (held a little out from the stalk: room to tip up)
		b.tube([top, top + Vector3(0, 0.03, 0) + face * 0.02, c - face * 0.03], [0.009, 0.009, 0.012], stalk, 6, 6)
		var f: Array = _frame(face)
		b.ball(c - face * 0.018, Vector3(r * 0.95, 0.022, r * 0.95), stalk.darkened(0.1), 14, 3, 6, Color(-1, 0, 0), Basis(f[1], face, f[2]), 0.0, 0.5)   # the back of the head
		for k in 14:   # bracts behind the petals
			var a := TAU * k / 14.0
			var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
			b.leaf(c + d * r * 0.85 - face * 0.012, (d - face * 0.3).normalized(), face, r * 0.4, r * 0.16, 3, stalk.darkened(0.1), stalk, 1, 0.4)
		for ring in 2:
			var n := 22
			for k in n:
				var a := TAU * (k + 0.5 * ring) / n
				var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
				var y := (Color(1.0, 0.76, 0.08) if pick.is_empty() else pick[0] as Color).lerp(Color(1.0, 0.85, 0.2) if pick.is_empty() else pick[1], fposmod(k * 0.37, 1.0))
				b.leaf(c + d * r * 0.88 - face * 0.004 * ring, (d + face * (0.18 - 0.12 * ring)).normalized(), face, r * rng.randf_range(0.62, 0.78), r * 0.24, 27, y.darkened(0.15) if pick.is_empty() else pick[2], y, 2, rng.randf_range(0.1, 0.5) + 0.15 * ring)
		# the disc: a low dome the shader fills with florets
		var mid := b.put(c + face * 0.012, face, Color.WHITE, Vector2(50.5, 0.5), b.sway)
		var ring_ids := []
		for k in 25:
			var a := TAU * k / 24.0
			var d: Vector3 = f[1] * cos(a) + f[2] * sin(a)
			ring_ids.append(b.put(c + d * r * 0.9, (face + d * 0.25).normalized(), Color.WHITE, Vector2(50.5 + 0.49 * cos(a), 0.5 + 0.49 * sin(a)), b.sway))
		for k in 24:
			b.tri(mid, ring_ids[k], ring_ids[k + 1])
		for i in range(first, b.v.size()):
			var cc: Color = b.c[i]
			cc.a = (s_i + 1) * 0.1
			b.c[i] = cc


# Hollyhocks: five tall spikes, round leaves at their feet, open cups up the stems, buds at the top.
static func _flowers_hollyhocks(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	var cols := [Color(0.95, 0.5, 0.68), Color(0.97, 0.95, 0.92), Color(0.45, 0.05, 0.16), Color(0.98, 0.7, 0.5), Color(0.98, 0.88, 0.45)]
	for i in (0 if pick.is_empty() else 5):
		cols[i] = (pick[i % pick.size()] as Color).lightened(0.05 * (i % 3) - 0.04)
	for i in 26:   # the leaves at the foot: big, round, rough
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		b.sway = 0.4
		b.leaf(d * 0.06 * sqrt(i / 26.0), (d + Vector3.UP * rng.randf_range(0.3, 1.0)).normalized(), Vector3.UP, rng.randf_range(0.14, 0.22), rng.randf_range(0.13, 0.18), 0, LEAF.darkened(0.1), LEAF.lightened(0.05), 2, 0.6, 0.15, 2)
	for s_i in 5:
		var a := s_i * 2.4 + 0.4
		var base := Vector3(cos(a), 0, sin(a)) * 0.1 * sqrt((s_i + 0.5) / 5.0)
		var h := rng.randf_range(1.35, 1.85)
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.04, 0.12)
		var pts := []
		for k in 10:
			var t := k / 9.0
			pts.append(base + lean * t * t + Vector3(0, h * t, 0))
		b.sway = 0.0
		b.tube(pts, [0.011, 0.01, 0.0095, 0.009, 0.008, 0.007, 0.006, 0.005, 0.004, 0.003], LEAF.darkened(0.15), 5, 6, LEAF)
		var col: Color = cols[s_i]
		for k in 16:
			var t := lerpf(0.42, 0.99, k / 15.0)
			var x := t * 9.0
			var q: Vector3 = (pts[int(x)] as Vector3).lerp(pts[mini(int(x) + 1, 9)], x - int(x))
			var fa := k * 2.4 + s_i
			var d := Vector3(cos(fa), 0, sin(fa))
			b.sway = 0.8 * t
			if t < 0.8:
				var fs := lerpf(0.055, 0.04, (t - 0.42) / 0.4)
				cup(b, q + d * fs * 0.4, (d + Vector3.UP * 0.15).normalized(), fs, col.lightened(0.05), col.darkened(0.3), 5, 0.4, Color(0.95, 0.88, 0.6))
			else:
				b.ball(q + d * 0.014, Vector3(0.012, 0.016, 0.012) * lerpf(1.2, 0.6, (t - 0.8) / 0.2), LEAF.lerp(col, 0.35), 6, 3, 6)
			if k % 3 == 0:
				b.leaf(q, (d.rotated(Vector3.UP, 1.5) + Vector3.UP * 0.2).normalized(), Vector3.UP, 0.07, 0.065, 0, LEAF.darkened(0.05), LEAF, 1, 0.5)


# A round flower bed: a low mound of dark soil inside a ring of stones; tulips in the middle, pansies, marigolds and
# bells round them, and a ruff of greenery at the stones.
static func _flowers_bed_round(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	var R := 0.78
	b.sway = 0.0
	disc(b, Vector3(0, 0.0, 0), R, 0.08, Color(0.32, 0.22, 0.15), 32, 28)
	# The stones round it (Dec 13: "add more and/or smaller rocks for the border. There shouldn't be spaces between
	# them"): smaller stones laid end to end round the ring, each a little into the next, their lengths evened out
	# so the last one closes the ring. Each is long along the ring (local z), its own width and height.
	var ring := R + 0.035
	var lens := []
	var total := 0.0
	while total < TAU * ring:
		var l := rng.randf_range(0.085, 0.13)
		lens.append(l)
		total += l * 0.84   # (how far on the next one starts: they overlap by a sixth)
	var fit := TAU * ring / total
	var at_a := rng.randf() * TAU
	for l: float in lens:
		var step := l * 0.84 * fit / ring
		var a := at_a + step * 0.5
		at_a += step
		var d := Vector3(cos(a), 0, sin(a))
		var g := rng.randf_range(0.48, 0.7)
		var tilt := Basis(Vector3(-sin(a), 0, cos(a)), rng.randf_range(-0.12, 0.12))
		b.ball(d * (ring + rng.randf_range(-0.008, 0.008)), Vector3(rng.randf_range(0.055, 0.075), rng.randf_range(0.05, 0.075), l * 0.5 * fit),
				Color(g, g * rng.randf_range(0.95, 1.0), g * rng.randf_range(0.88, 0.95)), 8, 4, 6, Color(-1, 0, 0), tilt * Basis(Vector3.UP, -a), 0.0, 1.0, 0.14)
	var green := Color(0.23, 0.44, 0.24)
	var tulip_cols := [Color(0.85, 0.08, 0.12), Color(0.98, 0.75, 0.1), Color(0.95, 0.4, 0.58)]
	var tc: Color = tulip_cols[rng.randi() % 3]
	if not pick.is_empty():
		tc = pick[0]
	for i in 9:   # tulips in the middle
		var a := i * 2.4
		var r := 0.17 * sqrt((i + 0.3) / 9.0)
		var top := Vector3(cos(a) * r, 0.07 + rng.randf_range(0.26, 0.33), sin(a) * r)
		b.sway = 0.4
		b.leaf(Vector3(cos(a) * r, 0.07, sin(a) * r), Vector3(cos(a + 1.0) * 0.3, 1, sin(a + 1.0) * 0.3).normalized(), Vector3(-cos(a + 1.0), 0.3, -sin(a + 1.0)), 0.2, 0.06, 1, green.darkened(0.2), green.lightened(0.1), 3, -0.6, 0.5, 2)
		b.sway = 0.6
		b.tube([Vector3(cos(a) * r, 0.06, sin(a) * r), top], [0.0075, 0.006], green, 5)
		Flora.tulip(b, top, Vector3(cos(a) * 0.15, 1, sin(a) * 0.15), 0.075, tc.lightened(rng.randf_range(-0.05, 0.08)), rng.randf_range(0.1, 0.5), true)
	var kinds := ["pansy", "marigold", "bell", "pansy", "marigold"]
	var kc := [Color(0.62, 0.4, 0.9), Color(1.0, 0.65, 0.15), Color(0.5, 0.55, 0.98), Color(0.98, 0.9, 0.4), Color(0.95, 0.35, 0.25)]
	for i in (0 if pick.is_empty() else 5):
		kc[i] = pick[i + 1]
	b.sway = 0.0
	for i in 26:   # a ring of bedding plants (the beds' own meshes, so they match the flowerbed blocks)
		var a := TAU * i / 26.0 + 0.1
		var r := rng.randf_range(0.42, 0.55)
		var k := i % kinds.size()
		var s := rng.randf_range(0.17, 0.22) * (1.2 if kinds[k] == "bell" else 1.0)
		stamp(b, Flora.bed_flower(kinds[k]), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(cos(a) * r, 0.04 + 0.03 * (1.0 - r / R), sin(a) * r)), kc[k] if kinds[k] != "pansy" else kc[(i / 5) % 2 * 3])
	for i in 40:   # a ruff of low greenery against the stones
		var a := TAU * i / 40.0
		var d := Vector3(cos(a), 0, sin(a))
		b.sway = 0.4
		b.leaf(d * rng.randf_range(0.6, 0.7) + Vector3(0, 0.02, 0), (d * 0.6 + Vector3.UP).normalized(), d, rng.randf_range(0.08, 0.13), rng.randf_range(0.04, 0.06), 0, green.darkened(0.1), green.lightened(0.15), 2, 0.7, 0.2)


# The garden bush and the flowering bush (the "Bush" and "Flowering bush" plants; Dec 13: "increase the granularity
# and definition of the leaves... make sure the leaves are attached... the same inspection and update on all
# greenery"). classic_props' bush, finer: the same mound of clumps on woody stems, the clumps' own drawn leaves
# smaller, and twice the shoots at two thirds the size, each rooted inside its clump (ClassicProps "spray"), so the
# mound reads as dense small leaves growing out of it rather than big leaves standing off it. Stems reach up into
# every clump. (Footprint and collision as before: plants.gd SPECS.)
static func _garden_bush(root: Node3D, flowering: bool, look := 0) -> void:
	var CP: GDScript = load("res://scripts/classic_props.gd")
	var key := "bush_gf" if flowering else "bush_g"   # (a "bush" key: _foliage draws its shoots with flora.gd)
	var k := 0.85 if flowering else 1.0
	var spots := [[Vector3(0, 0.48, 0) * k, 0.46 * k], [Vector3(0.3, 0.38, 0.12) * k, 0.33 * k], [Vector3(-0.26, 0.36, 0.2) * k, 0.32 * k],
			[Vector3(0.05, 0.36, -0.3) * k, 0.33 * k], [Vector3(-0.2, 0.62, -0.1) * k, 0.3 * k], [Vector3(0.18, 0.66, -0.05) * k, 0.28 * k]]
	var parts: Array = CP._cached(key, func() -> Array:
		var stems: SurfaceTool = CP._begin()
		for sp: Array in spots:   # a woody stem from the foot up into the middle of each clump, a twig or two off it
			var c: Vector3 = sp[0]
			var mid := Vector3(c.x * 0.45, c.y * 0.4, c.z * 0.45)
			CP._tube(stems, [Vector3(c.x * 0.08, 0.0, c.z * 0.08), mid, c], [0.028, 0.02, 0.01], Color(0.3, 0.2, 0.12), 5)
			CP._tube(stems, [mid.lerp(c, 0.4), mid.lerp(c, 0.4) + Vector3(c.z, 0.5, -c.x).normalized() * float(sp[1]) * 0.7], [0.01, 0.005], Color(0.32, 0.22, 0.13), 4)
		return [CP._clumps(spots.map(func(sp: Array) -> Array: return [sp[0], float(sp[1]) * 0.86]), Color(0.15, 0.31, 0.1) if not flowering else Color(0.14, 0.28, 0.11), 11 if flowering else 5), CP._end(stems, true)])
	CP._add(root, parts[0], CP.clump_mat(0.26, true))
	CP._add(root, parts[1], CP._vmat("wood", 0.9))
	CP._foliage(root, key, spots, 1050 if not flowering else 850, 0.2 * k, [Color(0.17, 0.36, 0.1), Color(0.13, 0.29, 0.08), Color(0.22, 0.42, 0.12), Color(0.3, 0.5, 0.15), Color(0.4, 0.58, 0.2)], 21 if flowering else 17, "spray")
	if flowering:
		var pick := FlowerColors.pick("bush_flowering", look)
		CP._foliage(root, key + "_bloom" + ("" if pick.is_empty() else "=%d" % look), spots, 150, 0.048, [Color(1.0, 0.62, 0.78), Color(1.0, 0.95, 0.96), Color(0.98, 0.45, 0.62)] if pick.is_empty() else pick, 33, "blossom")


# ---------------------------------------------------------------- props

static func _geranium_pot(pot: SurfaceTool, soil: SurfaceTool) -> void:
	var tc := Color(0.75, 0.41, 0.26, 0.7)
	KP.lathe(pot, [[0.0, 0.0, Color(0.55, 0.3, 0.2, 0.0)], [0.113, 0.0], [0.119, 0.004, tc], [0.121, 0.012], [0.119, 0.02], [0.124, 0.04], [0.145, 0.15], [0.156, 0.198], [0.158, 0.204],
			[0.17, 0.207, Color(0.79, 0.45, 0.3, 1.0)], [0.176, 0.213], [0.178, 0.225], [0.178, 0.245], [0.175, 0.253], [0.169, 0.257], [0.162, 0.255],
			[0.158, 0.247, Color(0.58, 0.32, 0.21, 0.4)], [0.153, 0.21], [0.0, 0.21]], Vector3.ZERO, 34)
	Potting.soil(soil, Vector3(0, 0.224, 0), 0.1545, 0.01, Potting.SOIL, 21, 30)


static func _tulip_bucket(pot: SurfaceTool, soil: SurfaceTool) -> void:
	var st := Color(0.62, 0.64, 0.65)
	KP.lathe(pot, [[0.0, 0.012, st.darkened(0.3)], [0.122, 0.012], [0.124, 0.0, st.darkened(0.12)], [0.128, 0.0], [0.1305, 0.004], [0.13, 0.02, st], [0.1345, 0.054], [0.138, 0.06], [0.1385, 0.066], [0.1355, 0.072],
			[0.1385, 0.092], [0.142, 0.098], [0.1425, 0.104], [0.1395, 0.11], [0.159, 0.236], [0.1615, 0.244], [0.165, 0.252, st.lightened(0.05)], [0.1662, 0.262], [0.163, 0.269], [0.158, 0.268],
			[0.1555, 0.262], [0.154, 0.245, st.darkened(0.28)], [0.1515, 0.225], [0.0, 0.225]], Vector3.ZERO, 36)
	for e: float in [-1.0, 1.0]:   # the ears, riveted on, and the wire handle hooked through them, folded down
		KP.hbox(pot, Vector3(e * 0.1625, 0.226, 0), Vector3(0.005, 0.034, 0.034), st.darkened(0.08))
		for z: float in [-0.01, 0.01]:
			KP.blob(pot, Vector3(e * 0.1645, 0.212, z), Vector3(0.0032, 0.0032, 0.0032), st.darkened(0.2), 0.0, 0.0, Color(-1, 0, 0), 4)
	var hp := []
	for k in 25:
		var a := PI * k / 24.0
		hp.append(Vector3(cos(a) * 0.168, 0.232 - sin(a) * 0.06, sin(a) * 0.172))
	KP.tube(pot, hp, 0.003, st.darkened(0.22), 6)
	Potting.soil(soil, Vector3(0, 0.242, 0), 0.153, 0.006, Potting.SOIL.darkened(0.12), 22, 32)


# Geraniums in a terracotta pot: round scalloped leaves with a dark ring in them, red heads of little flowers held up
# above them on bare stalks.
static func _flower_pot_geraniums(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	var leaf := Color(0.26, 0.45, 0.18)
	for i in 30:
		var a := i * 2.4
		var r := 0.11 * sqrt(i / 30.0)
		var d := Vector3(cos(a), 0, sin(a))
		var at := Vector3(0, 0.23, 0) + d * r * 0.5
		var tip := at + d * (0.05 + r * 0.6) + Vector3(0, rng.randf_range(0.03, 0.09), 0)
		b.sway = 0.25
		b.tube([at, tip], [0.003, 0.0025], leaf, 3, 6)
		b.leaf(tip, (d + Vector3.UP * rng.randf_range(0.0, 0.5)).normalized(), Vector3.UP, rng.randf_range(0.06, 0.08), rng.randf_range(0.07, 0.09), 0, leaf.darkened(0.25), leaf.lightened(0.08), 2, 0.4, 0.3, 2)
	var red: Color = Color(0.9, 0.12, 0.12) if pick.is_empty() else pick[0]
	for h in 6:
		var a := h * 2.4 + 0.6
		var d := Vector3(cos(a), 0, sin(a))
		var top := Vector3(0, 0.23, 0) + d * rng.randf_range(0.03, 0.09) + Vector3(0, rng.randf_range(0.17, 0.24), 0)
		b.sway = 0.5
		b.tube([Vector3(0, 0.23, 0) + d * 0.02, Vector3(0, 0.23, 0).lerp(top, 0.6) + d * 0.01, top], [0.003, 0.0026, 0.0022], leaf, 4, 6)
		for k in 11:   # an umbel: little five-petalled flowers on short stalks, a dome of them
			var ka := k * 2.4
			var kr := 0.025 * sqrt((k + 0.4) / 11.0)
			var kd := Vector3(cos(ka), 0, sin(ka))
			var fp := top + kd * kr + Vector3(0, 0.012 - kr * 0.4, 0)
			b.tube([top, fp], [0.0012, 0.001], leaf, 3, 6)
			Flora.blossom(b, fp, (Vector3.UP + kd * 1.5).normalized(), 0.0125, red.lightened(rng.randf_range(-0.05, 0.08)), red.darkened(0.25), 5)


# A bunch of roses in a glazed vase, with sprays of gypsophila among them.
static func _flower_vase_roses(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	b.sway = 0.0
	var glaze := Color(0.2, 0.32, 0.55)
	lathe(b, Vector3.ZERO, [Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.075, 0.008), Vector2(0.094, 0.034), Vector2(0.108, 0.066), Vector2(0.116, 0.097),
			Vector2(0.118, 0.125), Vector2(0.113, 0.158), Vector2(0.101, 0.196), Vector2(0.083, 0.232), Vector2(0.062, 0.26),
			Vector2(0.056, 0.285), Vector2(0.07, 0.305), Vector2(0.075, 0.31), Vector2(0.066, 0.312), Vector2(0.05, 0.29), Vector2(0.045, 0.27)], glaze, 28, 24)
	var col := Color(0.82, 0.07, 0.14) if rng.randf() < 0.6 else Color(0.96, 0.6, 0.66)
	if not pick.is_empty():
		col = pick[0]
	var neck := Vector3(0, 0.29, 0)
	for i in 9:
		var a := i * 2.4
		var spread := 0.05 + 0.07 * sqrt((i + 0.4) / 9.0)
		var top := Vector3(cos(a) * spread, rng.randf_range(0.5, 0.6) - spread * 0.5, sin(a) * spread)
		b.sway = 0.2
		var face := (top - neck).normalized()
		var bend := neck + Vector3(cos(a), 0, sin(a)) * 0.02
		b.tube([neck + Vector3(cos(a), 0, sin(a)) * 0.012 - Vector3(0, 0.04, 0), bend, top, top + face * 0.024], [0.004, 0.0038, 0.0034, 0.0034], CANE, 4, 6)
		var node := bend.lerp(top, 0.55)
		var out := Vector3(cos(a), 0.4, sin(a)).normalized()
		b.tube([node, node + out * 0.073], [0.0014, 0.001], ROSE_LEAF, 3, 6)   # (the leaf's stalk, on under the end leaflet to where that dips to meet it)
		rose_leaf(b, node, out, Vector3.UP, 0.06)
		rose(b, top + face * 0.03, face, rng.randf_range(0.042, 0.052), col.lightened(rng.randf_range(-0.04, 0.06)), 0.1 + 0.35 * rng.randf())
	for i in 6:   # gypsophila: fine wiry sprays of tiny white flowers
		var a := i * 2.4 + 1.2
		var top := Vector3(cos(a) * 0.13, rng.randf_range(0.46, 0.56), sin(a) * 0.13)
		b.sway = 0.3
		b.tube([neck, top], [0.0016, 0.0012], LEAF, 3, 6)
		for k in 9:
			var p := top + Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(-0.03, 0.03), rng.randf_range(-0.04, 0.04))
			b.tube([top, p], [0.0008, 0.0006], LEAF, 3, 6)
			b.ball(p, Vector3.ONE * 0.0045, Color(0.97, 0.96, 0.95), 5, 3, 6)


# A florist's galvanised bucket packed with tulips.
static func _flower_bucket_tulips(b: Flora.Bag, rng: RandomNumberGenerator, pick := []) -> void:
	var green := Color(0.23, 0.44, 0.24)
	var cols := [Color(0.88, 0.08, 0.12), Color(0.98, 0.72, 0.08), Color(0.92, 0.36, 0.55), Color(0.98, 0.95, 0.9)]
	var col: Color = cols[rng.randi() % cols.size()]
	if not pick.is_empty():
		col = pick[0]
	for i in 15:
		var a := i * 2.4
		var r := 0.12 * sqrt((i + 0.3) / 15.0)
		var top := Vector3(cos(a) * r * 1.4, rng.randf_range(0.5, 0.58) - r * 0.4, sin(a) * r * 1.4)
		b.sway = 0.3
		b.tube([Vector3(cos(a) * r, 0.2, sin(a) * r), top], [0.0065, 0.0055], green, 5)
		if i % 2 == 0:
			b.leaf(Vector3(cos(a) * r, 0.24, sin(a) * r), (Vector3(cos(a), 0, sin(a)) * 0.6 + Vector3.UP).normalized(), Vector3(-cos(a), 0.2, -sin(a)), 0.2, 0.05, 1, green.darkened(0.2), green.lightened(0.1), 3, -0.9, 0.5, 2)
		Flora.tulip(b, top, (top - Vector3(cos(a) * r, 0.2, sin(a) * r)).normalized(), 0.068, col.lightened(rng.randf_range(-0.05, 0.08)), rng.randf_range(0.0, 0.35), true)
