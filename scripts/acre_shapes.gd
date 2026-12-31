# The shapes of the graveyard map's own pieces: acre_props.gd (props) and acre_pieces.gd (structures).
# The stone is the graveyard's limestone (flora_graves.gd: its slabs, borders and surface) with words of its own cut in it. What is
# carved in the round or in relief (wings, flames, the cloth on the urn, the two statues) was sculpted by tools/acre_sculpt.py and
# thinned by tools/acre_bake.gd into assets/graveyard/; the smaller reliefs are laid into a stone's own mesh here.
extends RefCounted

const FG = preload("res://scripts/flora_graves.gd")
const GS = preload("res://scripts/graveyard_stone.gd")
const GP = preload("res://scripts/graveyard_props.gd")
const Small = preload("res://scripts/graveyard_small.gd")
const Flora = preload("res://scripts/flora.gd")
const Lanterns = preload("res://scripts/lanterns.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const K = preload("res://scripts/demon_den.gd")
const Shade = preload("res://scripts/acre_shaders.gd")
const MultiFill = preload("res://scripts/multi_fill.gd")

const STONE := FG.STONE
# where each piece's words are in assets/graveyard/letters.res: [u0, v0, u1, v1] (tools/acre_sculpt.py CELLS)
const WORDS := {
	"halo_face": [0.0, 0.0, 0.2832, 0.82031], "horns_face": [0.28809, 0.0, 0.56152, 0.82031], "stood": [0.56641, 0.0, 0.71289, 0.41992],
	"sadly_missed": [0.56641, 0.42969, 0.82031, 0.70312], "just_resting": [0.72266, 0.0, 0.97656, 0.27344],
	"rest_easy": [0.72266, 0.29297, 0.99609, 0.40039], "sleeping_in": [0.0, 0.83984, 0.39062, 0.97656], "still_warm": [0.40039, 0.83984, 0.79102, 0.97656],
}
# fallen leaves, as the ones on the autumn ground: [how many in a hundred, color]
const LEAVES := [[30, Color(0.6, 0.23, 0.09)], [25, Color(0.84, 0.43, 0.12)], [23, Color(0.84, 0.6, 0.2)], [22, Color(0.42, 0.26, 0.14)]]

static var _stone: ShaderMaterial
static var _made := {}


static func stone() -> ShaderMaterial:
	if _stone == null:
		_stone = FG.material().duplicate() as ShaderMaterial
		_stone.set_shader_parameter("letters", load("res://assets/graveyard/letters.res"))
	return _stone


static func rng(key: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("acre_" + key)
	return r


static func show(root: Node3D, nm: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	root.add_child(mi)
	return mi


# The mesh of this name, built once.
static func made(key: String, build: Callable) -> Variant:
	if not _made.has(key):
		_made[key] = build.call()
	return _made[key]


static func sculpted(nm: String) -> ArrayMesh:
	return load("res://assets/graveyard/%s.res" % nm)


# A sculpted relief laid into a stone's own mesh.
static func carved(b: Flora.Bag, nm: String, xf: Transform3D) -> void:
	var a := sculpted(nm).surface_get_arrays(0)
	var base := b.v.size()
	b.v.append_array(a[Mesh.ARRAY_VERTEX])
	b.n.append_array(a[Mesh.ARRAY_NORMAL])
	b.c.append_array(a[Mesh.ARRAY_COLOR])
	for i in b.v.size() - base:
		b.uv.append(Vector2.ZERO)
		b.uv2.append(Vector2.ZERO)
	for i: int in a[Mesh.ARRAY_INDEX]:
		b.ix.append(base + i)
	FG._move(b, base, xf)


static func at(x: float, y: float, z: float, s := 1.0) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(x, y, z))


# A small plate standing proud of a face (its back sunk in it), words cut in it.
static func plate(b: Flora.Bag, words: String, w: float, h: float, xf: Transform3D, out := 0.008) -> void:
	var pts := []
	for p: Vector2 in FG._rect(w, h, -h * 0.5):
		pts.append(p)
	FG._slab(b, pts, -0.006, out, 0.005, STONE.lightened(0.04), xf, WORDS[words])


# A round bar bent round in a ring about z: R to its middle, `wide` and `deep` half its section, corners cut off.
static func hoop(b: Flora.Bag, c: Vector3, R: float, wide: float, deep: float, segs: int, col: Color) -> void:
	b.sway0 = FG.M_STONE
	var ch := minf(wide, deep) * 0.42
	var sec := [Vector2(wide, -deep + ch), Vector2(wide, deep - ch), Vector2(wide - ch, deep), Vector2(-wide + ch, deep),
			Vector2(-wide, deep - ch), Vector2(-wide, -deep + ch), Vector2(-wide + ch, -deep), Vector2(wide - ch, -deep)]
	for k in 8:
		var p: Vector2 = sec[k]
		var q: Vector2 = sec[(k + 1) % 8]
		var nn := Vector2((q - p).y, -(q - p).x).normalized()
		var cc := col
		if nn.x < -0.5:
			cc.a = 0.75
		var rows := []
		for i in segs + 1:
			var a := TAU * i / segs
			var d := Vector3(cos(a), sin(a), 0)
			var n3 := d * nn.x + Vector3(0, 0, nn.y)
			rows.append([b.put(c + d * (R + p.x) + Vector3(0, 0, p.y), n3, cc, Vector2.ZERO), b.put(c + d * (R + q.x) + Vector3(0, 0, q.y), n3, cc, Vector2.ZERO)])
		for i in segs:
			b.tri(rows[i][0], rows[i][1], rows[i + 1][1])
			b.tri(rows[i][0], rows[i + 1][1], rows[i + 1][0])


# A turned stone: prof [[radius, height, alpha], ...] bottom to top. lobes: how far its sides are scooped, by height.
static func turned(b: Flora.Bag, c: Vector3, prof: Array, sides: int, col: Color, lobes := 0, scoop := Callable()) -> void:
	b.sway0 = FG.M_STONE
	var n := prof.size()
	var rad := func(i: int, a: float) -> float:
		var r: float = prof[i][0]
		return r * (1.0 - float(scoop.call(float(prof[i][1]))) * (1.0 - absf(cos(a * lobes * 0.5)))) if lobes > 0 else r
	var rows := []
	for i in n:
		var row := []
		for j in sides + 1:
			var a := TAU * j / sides
			var r: float = rad.call(i, a)
			var i0 := maxi(i - 1, 0)
			var i1 := mini(i + 1, n - 1)
			var dr: float = float(rad.call(i1, a)) - float(rad.call(i0, a))
			var dy: float = float(prof[i1][1]) - float(prof[i0][1])
			var da: float = (float(rad.call(i, a + 0.01)) - float(rad.call(i, a - 0.01))) / (0.02 * maxf(r, 0.001))
			var d := Vector3(sin(a), 0, cos(a))
			var t := Vector3(cos(a), 0, -sin(a))
			var nn := ((d - t * da) * dy - Vector3.UP * dr).normalized()
			var cc := col
			cc.a = (float(prof[i][2]) if prof[i].size() > 2 else 1.0) * (1.0 - 0.35 * clampf(1.0 - r / maxf(float(prof[i][0]), 0.001), 0.0, 0.1) * 10.0)
			row.append(b.put(c + d * r + Vector3(0, prof[i][1], 0), nn, cc, Vector2.ZERO))
		rows.append(row)
	for i in n - 1:
		for j in sides:
			b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])


# A ringed horn along pts (Vector3s), radii its thickness from root to tip.
static func horn(b: Flora.Bag, pts: Array, radii: Array, sides: int, rows_n: int, rings: int, col: Color) -> void:
	b.sway0 = FG.M_STONE
	var cv := Curve3D.new()
	cv.bake_interval = 0.01
	for i in pts.size():
		var tg: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)) / 6.0
		cv.add_point(pts[i], -tg, tg)
	var len := cv.get_baked_length()
	var rows := []
	for i in rows_n + 1:
		var t := float(i) / rows_n
		var p := cv.sample_baked(t * len)
		var tg := (cv.sample_baked(minf(t * len + 0.004, len)) - cv.sample_baked(maxf(t * len - 0.004, 0.0))).normalized()
		var f := t * (radii.size() - 1)
		var r := lerpf(radii[int(f)], radii[mini(int(f) + 1, radii.size() - 1)], f - floorf(f))
		var groove := 1.0 if i % 2 == 0 else 0.0
		if i > rings * 2:
			groove = 0.0
		var side := Vector3(0, 0, 1)
		side = (side - tg * side.dot(tg)).normalized()
		var up := tg.cross(side)
		var row := []
		for j in sides + 1:
			var a := TAU * j / sides
			var d := side * cos(a) + up * sin(a)
			var cc := col
			cc.a = 1.0 - 0.6 * groove
			row.append(b.put(p + d * r * (1.0 - 0.13 * groove), d, cc, Vector2.ZERO))
		rows.append(row)
	for i in rows_n:
		for j in sides:
			b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])


# ---------------------------------------------------------------- the stone props

static func cross(root: Node3D) -> void:
	show(root, "Stone", made("cross", func() -> ArrayMesh:
		var b := Flora.Bag.new()
		var r := rng("cross")
		GP._block(b, r, Vector3(0, 0.07, 0), Vector3(0.95, 0.14, 0.75), 0.014, STONE, 3)
		GP._block(b, r, Vector3(0, 0.2, 0), Vector3(0.75, 0.14, 0.55), 0.013, STONE, 2)       # (each sunk a centimetre in the one below)
		GP._block(b, r, Vector3(0, 0.325, 0), Vector3(0.52, 0.13, 0.36), 0.013, STONE, 1)
		plate(b, "rest_easy", 0.55, 0.108, at(0, 0.203, 0.275))
		var mid := 1.36
		FG._slab(b, _cross(0.0, mid), -0.075, 0.075, 0.014, STONE)
		FG._border(b, _cross(0.024, mid), 0.018, 0.075, 0.009, STONE.lightened(0.05))
		hoop(b, Vector3(0, mid, 0), 0.247, 0.034, 0.05, 44, STONE)
		hoop(b, Vector3(0, mid, 0), 0.247, 0.011, 0.061, 44, STONE.lightened(0.05))
		# a boss where the arms meet, front and back
		for s in 2:
			var from := b.v.size()
			turned(b, Vector3.ZERO, [[0.062, 0.0, 0.6], [0.06, 0.012], [0.05, 0.017, 0.7], [0.041, 0.013, 0.5], [0.036, 0.016], [0.026, 0.026], [0.012, 0.031], [0.0, 0.032]], 24, STONE)
			FG._move(b, from, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 if s == 0 else -PI * 0.5), Vector3(0, mid, 0.073 if s == 0 else -0.073)))
		return b.mesh()), stone())


# The cross's outline (counterclockwise), its arms a little wider at their ends, `i` in from its edge.
static func _cross(i: float, mid: float) -> Array:
	var foot := 0.37 + (0.05 if i > 0.0 else 0.0)
	var top := 1.75 - i
	var arm := 0.375 - i
	var n := 0.068 - i       # (half as wide as an arm: at the crossing, at its end)
	var e := 0.092 - i
	return [Vector2(-0.098 + i, foot), Vector2(0.098 - i, foot), Vector2(n, mid - 0.075 + i * 0.2), Vector2(0.075, mid - n), Vector2(arm, mid - e), Vector2(arm, mid + e), Vector2(0.075, mid + n),
			Vector2(n, mid + 0.075), Vector2(e, top), Vector2(-e, top), Vector2(-n, mid + 0.075), Vector2(-0.075, mid + n), Vector2(-arm, mid + e), Vector2(-arm, mid - e),
			Vector2(-0.075, mid - n), Vector2(-n, mid - 0.075 + i * 0.2)]


static func obelisk(root: Node3D) -> void:
	show(root, "Stone", made("obelisk", func() -> ArrayMesh:
		var b := Flora.Bag.new()
		var r := rng("obelisk")
		GP._block(b, r, Vector3(0, 0.065, 0), Vector3(0.7, 0.13, 0.7), 0.014, STONE, 3)
		GP._block(b, r, Vector3(0, 0.175, 0), Vector3(0.56, 0.11, 0.56), 0.013, STONE, 2)
		# the die: a moulded foot, a plain body with a framed panel, a cornice
		GS._moulded(b, Vector3(0, 0.22, 0), 0.19, 0.19, [[0.055, 0.0], [0.055, 0.035, true], [0.045, 0.045, true], [0.034, 0.052, false, 0.8], [0.012, 0.068, false, 0.8], [0.0, 0.082, true, 0.85],
				[0.0, 0.49, true], [0.01, 0.5, true, 0.8], [0.014, 0.515, false, 0.8], [0.034, 0.533, false, 0.9], [0.048, 0.54, true], [0.054, 0.548, true], [0.054, 0.572, true], [0.046, 0.58, true], [-0.03, 0.604, true]], STONE)
		FG._border(b, _box(0.29, 0.37, 0.505), 0.017, 0.19, 0.01, STONE.lightened(0.05))
		plate(b, "stood", 0.236, 0.318, at(0, 0.505, 0.19), 0.004)
		# the shaft: four sides drawing in, its corners cut off, a low point on top
		_shaft(b, [[0.142, 0.8, 0.8], [0.142, 0.835], [0.13, 0.85, 0.8], [0.095, 1.745]], 0.16)
		_shaft(b, [[0.095, 1.745], [0.102, 1.752, 0.8], [0.102, 1.768], [0.092, 1.776], [0.0, 1.9]], 0.16)
		return b.mesh()), stone())


static func _box(w: float, h: float, mid: float) -> Array:
	return [Vector2(-w * 0.5, mid - h * 0.5), Vector2(w * 0.5, mid - h * 0.5), Vector2(w * 0.5, mid + h * 0.5), Vector2(-w * 0.5, mid + h * 0.5)]


# Four flat sides and four cut corners up through rings [half width, y, alpha]; cut: how much of a side the corner takes.
static func _shaft(b: Flora.Bag, rings: Array, cut: float) -> void:
	b.sway0 = FG.M_STONE
	for i in rings.size() - 1:
		var w0: float = rings[i][0]
		var w1: float = rings[i + 1][0]
		var y0: float = rings[i][1]
		var y1: float = rings[i + 1][1]
		var c0 := STONE
		var c1 := STONE
		c0.a = float(rings[i][2]) if rings[i].size() > 2 else 1.0
		c1.a = float(rings[i + 1][2]) if rings[i + 1].size() > 2 else 1.0
		for s in 8:
			var p := []
			for e: Array in [[w0, y0, c0], [w1, y1, c1]]:
				var w: float = e[0]
				var k := w * (1.0 - cut)
				var ring := [Vector3(-k, e[1], w), Vector3(k, e[1], w), Vector3(w, e[1], k), Vector3(w, e[1], -k), Vector3(k, e[1], -w), Vector3(-k, e[1], -w), Vector3(-w, e[1], -k), Vector3(-w, e[1], k)]
				p.append([ring[s], ring[(s + 1) % 8], e[2]])
			var a: Vector3 = p[0][0]
			var d: Vector3 = (p[0][1] as Vector3) - a
			if d.length() < 1e-5:
				d = (p[1][1] as Vector3) - (p[1][0] as Vector3)
			var up: Vector3 = ((p[1][0] as Vector3) + (p[1][1] as Vector3) - a - (p[0][1] as Vector3)) * 0.5
			var nn := d.cross(up).normalized()
			var i0 := b.put(p[0][0], nn, p[0][2], Vector2.ZERO)
			var i1 := b.put(p[0][1], nn, p[0][2], Vector2.ZERO)
			var i2 := b.put(p[1][1], nn, p[1][2], Vector2.ZERO)
			var i3 := b.put(p[1][0], nn, p[1][2], Vector2.ZERO)
			b.tri(i0, i1, i2)
			if w1 > 0.0001:
				b.tri(i0, i2, i3)


# The two headstones' steps.
static func _plinth(b: Flora.Bag, r: RandomNumberGenerator) -> void:
	GP._block(b, r, Vector3(0, 0.065, 0), Vector3(0.95, 0.13, 0.55), 0.014, STONE, 3)
	GP._block(b, r, Vector3(0, 0.17, 0), Vector3(0.82, 0.12, 0.36), 0.014, STONE, 2)


static func tablet_halo(root: Node3D) -> void:
	show(root, "Stone", made("tablet_halo", func() -> ArrayMesh:
		var b := Flora.Bag.new()
		var r := rng("halo")
		_plinth(b, r)
		var xf := at(0, 0.2, 0)
		FG._slab(b, FG._chip(_round(0.0), r, 2, 0.008), -0.08, 0.08, 0.016, STONE, xf, WORDS["halo_face"])
		FG._border(b, _round(0.03), 0.02, 0.08, 0.011, STONE.lightened(0.05), xf)
		carved(b, "wings_and_halo", xf * at(0, 0.725, 0.0805, 0.9))
		return b.mesh()), stone())


# A round top on scooped shoulders, 0.7 x 1.05 m, `i` in from its edge.
static func _round(i: float) -> Array:
	var y := 0.75
	var out := [Vector2(-0.35 + i, i), Vector2(0.35 - i, i)]
	var c := 0.05 + i
	var a0 := asin(clampf(i / c, 0.0, 1.0))
	for k in 5:
		var a := lerpf(-PI * 0.5 - a0, -PI, k / 4.0)
		out.append(Vector2(0.35 + c * cos(a), y + c * sin(a)))
	for k in range(1, 26):
		var a := PI * k / 26.0
		out.append(Vector2(cos(a), sin(a)) * (0.3 - i) + Vector2(0, y))
	for k in 5:
		var p: Vector2 = out[6 - k]
		out.append(Vector2(-p.x, p.y))
	return out


static func tablet_horns(root: Node3D) -> void:
	show(root, "Stone", made("tablet_horns", func() -> ArrayMesh:
		var b := Flora.Bag.new()
		var r := rng("horns")
		_plinth(b, r)
		# sunk to one side and a little back
		var xf := Transform3D(Basis(Vector3(0, 0, 1), -0.05) * Basis(Vector3(1, 0, 0), -0.035), Vector3(-0.008, 0.185, 0.0))
		FG._slab(b, FG._chip(_shoulders(0.0), r, 5, 0.013), -0.075, 0.075, 0.015, STONE.darkened(0.06), xf, WORDS["horns_face"])
		FG._border(b, _shoulders(0.032), 0.018, 0.075, 0.01, STONE.darkened(0.02), xf)
		carved(b, "small_flame", xf * at(0, 0.5, 0.0755))
		for s: float in [-1.0, 1.0]:
			horn(b, [xf * Vector3(0.235 * s, 0.76, 0), xf * Vector3(0.3 * s, 0.865, 0), xf * Vector3(0.372 * s, 0.945, 0.005), xf * Vector3(0.4 * s, 1.025, 0.01), xf * Vector3(0.378 * s, 1.1, 0.012)],
					[0.062, 0.058, 0.05, 0.038, 0.022, 0.003], 14, 30, 10, STONE.darkened(0.03))
		return b.mesh()), stone())


# Scooped shoulders and a low arched head, 0.68 x 0.97 m, `i` in from its edge; a nick in its right side where the crack begins.
static func _shoulders(i: float) -> Array:
	var x := 0.34 - i
	var out := [Vector2(-x, i), Vector2(x, i)]
	if i == 0.0:
		out.append_array([Vector2(0.34, 0.6), Vector2(0.321, 0.618), Vector2(0.325, 0.634), Vector2(0.34, 0.655)])
	var c := 0.12 + i
	var a0 := asin(i / c)
	var right := []
	for k in 7:
		var a := lerpf(-PI * 0.5 - a0, -PI, k / 6.0)
		right.append(Vector2(0.34 + c * cos(a), 0.87 + c * sin(a)))
	for k in range(0, 8):
		var a := PI * 0.5 * k / 8.0
		right.append(Vector2((0.22 - i) * cos(a), 0.9 + (0.07 - i) * sin(a)))
	out.append_array(right)
	out.append(Vector2(0, 0.97 - i))
	right.reverse()
	for p: Vector2 in right:
		out.append(Vector2(-p.x, p.y))
	return out


static func urn(root: Node3D) -> void:
	show(root, "Stone", made("urn", func() -> ArrayMesh:
		var b := Flora.Bag.new()
		var r := rng("urn")
		GP._block(b, r, Vector3(0, 0.05, 0), Vector3(0.6, 0.1, 0.6), 0.013, STONE, 3)
		GS._moulded(b, Vector3(0, 0.09, 0), 0.165, 0.165, [[0.07, 0.0], [0.07, 0.045, true], [0.06, 0.055, true], [0.044, 0.062, false, 0.8], [0.014, 0.08, false, 0.8], [0.0, 0.098, true, 0.85],
				[0.0, 0.352, true], [0.01, 0.362, true, 0.8], [0.016, 0.378, false, 0.8], [0.04, 0.4, false, 0.9], [0.052, 0.408, true], [0.058, 0.416, true], [0.058, 0.442, true], [0.05, 0.45, true], [-0.03, 0.47, true]], STONE)
		for k in 4:
			FG._border(b, _box(0.25, 0.19, 0.317), 0.014, 0.165, 0.008, STONE.lightened(0.05), Transform3D(Basis(Vector3.UP, PI * 0.5 * k)))
		# the urn: a foot, a stem, a bowl scooped below, a lid (the cloth hides most of it)
		var scoop := func(y: float) -> float: return 0.075 * smoothstep(0.115, 0.15, y) * smoothstep(0.35, 0.29, y)
		turned(b, Vector3(0, 0.556, 0), [[0.0, 0.0], [0.112, 0.0], [0.115, 0.008], [0.112, 0.022], [0.09, 0.03, 0.8], [0.062, 0.045, 0.7], [0.05, 0.066, 0.6], [0.05, 0.078, 0.6], [0.064, 0.086], [0.066, 0.095], [0.056, 0.104, 0.6],
				[0.075, 0.12, 0.7], [0.11, 0.15], [0.138, 0.2], [0.155, 0.26], [0.163, 0.32], [0.166, 0.365], [0.172, 0.375], [0.172, 0.39], [0.165, 0.4], [0.163, 0.44], [0.153, 0.5], [0.13, 0.55], [0.115, 0.57], [0.126, 0.58], [0.124, 0.595],
				[0.1, 0.61], [0.068, 0.65], [0.04, 0.7], [0.034, 0.74], [0.0, 0.75]], 48, STONE, 12, scoop)
		carved(b, "urn_drape", at(0, 0.556, 0))
		return b.mesh()), stone())


# ---------------------------------------------------------------- leaves, the lamp, the basket

static func leaf_color(r: RandomNumberGenerator) -> Color:
	var pick := r.randf() * 100.0
	var c: Color = LEAVES[3][1]
	for l: Array in LEAVES:
		if pick < float(l[0]):
			c = l[1]
			break
		pick -= float(l[0])
	return c * r.randf_range(0.78, 1.22)


# One leaf as a curled sheet: `at` where its stalk joins, along x of bas, its upper side along y. kind 0 an oval one, 1 a
# five-pointed one. bend: how far its tip curls (up +), cup: how far its sides fold up; open: how much light gets to it (0..1).
static func leaf(b: Flora.Bag, at: Vector3, bas: Basis, len: float, wid: float, kind: int, bend: float, cup: float, col: Color, seed: float, open := 1.0, low := -1.0) -> void:
	col.a = open
	b.sway0 = seed
	b.glow = kind
	var first := b.v.size()
	var up := bas.y.normalized()
	var place := func(u: float, w: float) -> Vector3:     # u along 0..1, w across -1..1 of half its width
		var p := at + bas * Vector3(len * u, bend * len * u * u + cup * absf(w) * wid * 0.5, w * wid * 0.5)
		if low >= 0.0:
			p.y = maxf(p.y, low + 0.002 * absf(w) + 0.003 * u)
		return p
	if kind == 0:
		var rows := []
		for q: Array in [[0.0, 0.0], [0.22, 0.72], [0.52, 1.0], [0.8, 0.62], [1.0, 0.0]]:
			var u: float = q[0]
			var w: float = q[1]
			var mid := b.put(place.call(u, 0.0), up, col, Vector2(u, 0.0))
			rows.append([mid] if w == 0.0 else [b.put(place.call(u, -w), up, col, Vector2(u, -1.0)), mid, b.put(place.call(u, w), up, col, Vector2(u, 1.0))])
		for i in 4:
			var p: Array = rows[i]
			var q: Array = rows[i + 1]
			if p.size() == 1:
				b.ix.append_array([p[0], q[0], q[1], p[0], q[1], q[2]])
			elif q.size() == 1:
				b.ix.append_array([p[0], q[0], p[1], p[1], q[0], p[2]])
			else:
				b.ix.append_array([p[0], q[0], q[1], p[0], q[1], p[1], p[1], q[1], q[2], p[1], q[2], p[2]])
	else:
		var hub := Vector2(0.3, 0.0)
		var mid := b.put(place.call(hub.x, 0.0), up, col, Vector2.ZERO)
		var ring := []
		for k in 11:          # (from the stalk round: a notch, a point, a notch ...)
			var a := -PI + PI / 5.5 * k
			var far := k % 2 == 1
			var r: float = ([0.3, 0.62, 0.4, 0.92, 0.44, 1.0, 0.44, 0.92, 0.4, 0.62, 0.3][k]) * (0.72 if far else 0.62)
			var d := Vector2(cos(a), sin(a)) * r
			ring.append(b.put(place.call(hub.x + d.x, d.y * 1.35), up, col, Vector2(cos(a), sin(a)) * (1.0 if far else 0.55)))
		for k in 11:
			b.ix.append_array([mid, ring[k], ring[(k + 1) % 11]])
	# normals from its faces (it is drawn from both sides), wound so its upper side is the front
	var acc := PackedVector3Array()
	acc.resize(b.v.size() - first)
	var tris := (12 if kind == 0 else 11) * 3
	for t in range(b.ix.size() - tris, b.ix.size(), 3):
		var i0 := b.ix[t]
		var i1 := b.ix[t + 1]
		var i2 := b.ix[t + 2]
		var fn := (b.v[i2] - b.v[i0]).cross(b.v[i1] - b.v[i0])
		if fn.dot(up) < 0.0:
			b.ix[t + 1] = i2
			b.ix[t + 2] = i1
			fn = -fn
		for i in [i0, i1, i2]:
			acc[i - first] += fn
	for i in acc.size():
		b.n[first + i] = acc[i].normalized() if acc[i].length() > 1e-12 else up
	b.sway0 = 0.0
	b.glow = 0.0


const HEAP := Vector2(0.545, 0.505)      # the heap's own half size (its leaves lie a little past it)


static func leaf_heap(root: Node3D) -> void:
	show(root, "Leaves", made("leaf_heap", func() -> ArrayMesh:
		var b := Flora.Bag.new()
		var r := rng("heap")
		var rim := func(a: float) -> float: return 0.93 + 0.05 * sin(a * 2.0 + 0.7) + 0.035 * sin(a * 3.0 + 2.1) + 0.02 * sin(a * 7.0)
		var high := func(x: float, z: float) -> float:      # the heap's own height
			var q := Vector2(x / HEAP.x, z / HEAP.y)
			var d := q.length() / float(rim.call(q.angle()))
			if d >= 1.0:
				return 0.0
			var lump := 0.06 * sin(x * 9.0 + 1.0) * cos(z * 8.0) + 0.035 * sin(x * 21.0 + z * 13.0)
			return 0.37 * pow(1.0 - pow(d, 2.1), 0.9) * (1.0 + 0.1 * sin(x * 5.0 + 0.6)) + lump * smoothstep(1.0, 0.6, d)
		# the litter under them
		b.glow = 2.0
		var rows := []
		for i in 9:
			var row := []
			for j in 29:
				var a := TAU * j / 28.0
				var d := sin(PI * 0.5 * i / 8.0) * 0.999
				var q: Vector2 = Vector2(cos(a), sin(a)) * d * float(rim.call(a))
				var x := q.x * HEAP.x
				var z := q.y * HEAP.y
				var y := maxf(high.call(x, z) - 0.018, 0.0)
				var e := 0.02
				var nn := Vector3(float(high.call(x - e, z)) - float(high.call(x + e, z)), 2.0 * e, float(high.call(x, z - e)) - float(high.call(x, z + e))).normalized()
				row.append(b.put(Vector3(x, y if i < 8 else 0.0, z), nn, Color(1, 1, 1, lerpf(0.75, 0.95, y / 0.45)), Vector2.ZERO))
			rows.append(row)
		for i in 8:
			for j in 28:
				b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
				b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])
		b.glow = 0.0
		# two layers of leaves over it, the odd one stuck in on end, some slid off round its foot
		var golden := 2.39996
		for k in 400:
			var top := k >= 180
			var i := k if not top else k - 180
			var d := sqrt((i + 0.5) / (180.0 if not top else 220.0)) * (1.06 if not top else 1.0)
			var a := i * golden + (0.0 if not top else 1.1) + r.randf_range(-0.2, 0.2)
			var rr: float = rim.call(a)
			var x := cos(a) * d * rr * HEAP.x
			var z := sin(a) * d * rr * HEAP.y
			var e := 0.03
			var nn := Vector3(float(high.call(x - e, z)) - float(high.call(x + e, z)), 2.0 * e, float(high.call(x, z - e)) - float(high.call(x, z + e))).normalized()
			var up := (nn + Vector3(r.randf_range(-1, 1), r.randf_range(-0.2, 0.6), r.randf_range(-1, 1)) * (0.26 if not top else 0.42)).normalized()
			if top and k % 13 == 0:       # (on end)
				up = (nn * 0.25 + Vector3(r.randf_range(-1, 1), 0.1, r.randf_range(-1, 1))).normalized()
			var along := up.cross(Vector3(r.randf_range(-1, 1), r.randf_range(-0.3, 0.3), r.randf_range(-1, 1))).normalized()
			if k % 13 == 0 and top:
				along = (along + Vector3.UP * 1.2).normalized()
				along = (along - up * along.dot(up)).normalized()
			var len := r.randf_range(0.105, 0.145)
			var kind := 1 if r.randf() < 0.24 else 0
			var y := float(high.call(x, z)) + (0.004 if not top else 0.016) + r.randf() * 0.012
			var bas := Basis(along, up, along.cross(up))
			leaf(b, Vector3(x, y, z) - along * len * (0.5 if not (top and k % 13 == 0) else 0.2), bas, len, len * (0.56 if kind == 0 else 0.8), kind, r.randf_range(-0.16, 0.34), r.randf_range(0.0, 0.5), leaf_color(r),
					r.randf(), (0.62 if not top else 1.0) * lerpf(0.72, 1.0, clampf(y / 0.3, 0.0, 1.0)), 0.004 + 0.008 * r.randf())
		return b.mesh()), Shade.heap())


static func lamp(root: Node3D) -> void:
	show(root, "Stone", made("lamp_foot", func() -> ArrayMesh:
		var b := Flora.Bag.new()
		var r := rng("lamp")
		GP._block(b, r, Vector3(0, 0.045, 0), Vector3(0.42, 0.09, 0.42), 0.012, STONE, 2)
		GS._moulded(b, Vector3(0, 0.08, 0), 0.1, 0.1, [[0.045, 0.0], [0.045, 0.045, true], [0.036, 0.054, true], [0.02, 0.06, false, 0.8], [0.004, 0.082, true, 0.8], [-0.02, 0.09, true]], STONE)
		return b.mesh()), stone())
	var parts: Dictionary = made("lamp", _lamp_parts)
	var iron := show(root, "LampIron", parts["metal"], Lanterns.metal_mat(0))
	iron.set_meta("clean", true)
	# the candle, in the lanterns' own wax, a size bigger
	var node := Node3D.new()
	node.name = "Lantern"
	node.position = CANDLE
	node.scale = Vector3.ONE * CANDLE_K
	root.add_child(node)
	Lanterns._add(node, "LanternPan", parts["pan"], Lanterns.metal_mat(0), false)
	Lanterns._add(node, "LanternSoot", parts["soot"], Lanterns.solid_mat("soot"), false)
	var glass := Lanterns._add(root, "LanternGlass", parts["glass"], Lanterns.glass_mat(0, false), false)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.set_meta("lit_mat", globe_lit())
	glass.set_meta("unlit_mat", Lanterns.glass_mat(0, false))
	var wax := Lanterns._add(node, "LanternCandle", parts["wax"], Lanterns.solid_mat("wax"), false)
	wax.set_meta("lit_mat", Lanterns.solid_mat("wax_lit"))
	wax.set_meta("unlit_mat", Lanterns.solid_mat("wax"))
	var flame := Lanterns._add(node, "LanternFlame", parts["flame"], FlameFX.material("candle"), false)
	FlameFX.dress(flame)
	flame.set_meta("own_flame", true)
	flame.visible = false
	for mi: MeshInstance3D in [glass, wax, flame]:
		mi.set_meta("extra", true)
		mi.set_meta("no_grime", true)
	root.set_meta("light_color", Lanterns.COLOURS[0][4])
	root.set_meta("flame_spots", [CANDLE + (parts["flame_at"] as Vector3) * CANDLE_K])


static var _globe: ShaderMaterial


# The globe's glass while the candle burns: warmer than a lantern's flat panes (it is seen from every side at once).
static func globe_lit() -> ShaderMaterial:
	if _globe == null:
		_globe = Lanterns.glass_mat(0, true).duplicate() as ShaderMaterial
		_globe.set_shader_parameter("lit", 2.2)
	return _globe


const CANDLE := Vector3(0, 0.722, 0)     # the lamp's candle: where its pan stands, how much bigger than a lantern's
const CANDLE_K := 1.55
const GLOBE := 0.864                      # the lamp's glass globe: its middle, its radius
const GLOBE_R := 0.143


static func _lamp_parts() -> Dictionary:
	var k := {}
	for m in ["metal", "glass"]:
		K._st(k, m)
	var st: SurfaceTool = k["metal"]
	var W := Lanterns.W
	K._lathe(st, [[0.066, 0.162], [0.07, 0.17, true], [0.068, 0.178], [0.05, 0.184], [0.036, 0.2], [0.026, 0.225], [0.0225, 0.26], [0.021, 0.41, true], [0.031, 0.418], [0.036, 0.432], [0.031, 0.446], [0.021, 0.454, true],
			[0.0185, 0.61, true], [0.027, 0.617], [0.03, 0.628], [0.026, 0.638], [0.024, 0.65], [0.04, 0.672], [0.07, 0.69], [0.098, 0.7, true], [0.102, 0.706], [0.102, 0.722], [0.098, 0.728, true], [0.0, 0.724]], Vector3.ZERO, 24, W)
	# four curled brackets under the globe's cup
	for q in 4:
		var d := Vector3(sin(PI * 0.5 * q + PI * 0.25), 0, cos(PI * 0.5 * q + PI * 0.25))
		var pts := []
		for t in 15:
			var u := t / 14.0
			var a := lerpf(-1.9, 1.5, u)
			pts.append(d * (0.052 + 0.03 * sin(a) + 0.012 * u) + Vector3.UP * (0.575 + 0.115 * u + 0.012 * cos(a * 1.4)))
		Lanterns._strap(st, pts, 0.0062, 0.0062, d.cross(Vector3.UP), 0.8)
	# the cage: eight ribs, a band round the middle, a cap with a knob
	var R := GLOBE_R + 0.0045
	for q in 8:
		var d := Vector3(sin(TAU * q / 8.0), 0, cos(TAU * q / 8.0))
		var pts := []
		for t in 13:
			var a := lerpf(-1.0, 1.02, t / 12.0)
			pts.append(Vector3.UP * (GLOBE + R * sin(a)) + d * R * cos(a))
		Lanterns._strap(st, pts, 0.0066, 0.0045, d.cross(Vector3.UP), 1.0)
		K._lathe(st, [[0.0, -0.004], [0.0085, -0.002], [0.007, 0.0045], [0.0, 0.006]], Vector3.UP * GLOBE + d * (R + 0.003), 8, W, Basis(d.cross(Vector3.UP), d, Vector3.UP))
	K._ring(st, Vector3.UP * GLOBE, Vector3.RIGHT, Vector3.BACK, R, 0.0048, W, 40, 6)
	K._lathe(st, [[0.0, 0.978], [0.07, 0.978, true], [0.098, 0.974], [0.104, 0.98, true], [0.103, 0.99], [0.086, 1.0], [0.07, 1.02], [0.055, 1.045], [0.036, 1.063, true], [0.04, 1.068], [0.037, 1.076, true], [0.018, 1.082], [0.014, 1.091],
			[0.023, 1.1], [0.026, 1.111], [0.022, 1.122], [0.01, 1.134], [0.004, 1.144], [0.0, 1.15]], Vector3.ZERO, 24, W)
	for q in 8:      # (small points round the cap's edge)
		var d := Vector3(sin(TAU * (q + 0.5) / 8.0), 0, cos(TAU * (q + 0.5) / 8.0))
		K._lathe(st, [[0.007, 0.0], [0.0085, 0.006], [0.005, 0.014], [0.0, 0.026]], d * 0.098 + Vector3.UP * 0.985, 6, W)
	# the globe: UV goes by its height, so the glow sits round the flame
	var g := Small.Mk.new()
	var rows := []
	for i in 19:
		var a := lerpf(-1.28, 1.22, i / 18.0)
		var row := []
		for j in 37:
			var t := TAU * j / 36.0
			var d := Vector3(sin(t) * cos(a), sin(a), cos(t) * cos(a))
			row.append(g.put(Vector3.UP * GLOBE + d * GLOBE_R, d, Color(1, 1, 1, 1), Vector2(0.5 + 0.16 * sin(t * 2.0), lerpf(0.1, 0.9, i / 18.0))))
		rows.append(row)
	for i in 18:
		for j in 36:
			var out: Vector3 = g.n[rows[i][j]] + g.n[rows[i + 1][j + 1]]
			g.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], out)
			g.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j], out)
	var c := {}
	for m in ["metal", "wax", "flame", "soot"]:
		K._st(c, m)
	var flame_at: Vector3 = Lanterns._candle(c, Vector3.ZERO, 0.07, 0.021)
	var out := {}
	st.generate_normals()
	st.index()
	out["metal"] = st.commit()
	var gs := SurfaceTool.new()
	gs.create_from(g.mesh(), 0)
	gs.generate_tangents()
	out["glass"] = gs.commit()
	for m: String in c:
		(c[m] as SurfaceTool).generate_normals()
		(c[m] as SurfaceTool).index()
		out["pan" if m == "metal" else m] = (c[m] as SurfaceTool).commit()
	out["flame_at"] = flame_at
	return out


const CANE := Color(0.62, 0.46, 0.27)
const CANE_DARK := Color(0.42, 0.29, 0.16)


static func basket(root: Node3D) -> void:
	var parts: Dictionary = made("basket", _basket_parts)
	show(root, "Wicker", parts["wicker"], Small.material("stalk"))
	show(root, "Rind", parts["rind"], Small.material("rind"))
	show(root, "Leaves", parts["leaves"], Shade.heap())


# How far out the basket's side is at angle a (from +z), height y.
static func _side(a: float, y: float) -> Vector3:
	var t := clampf(y / 0.3, 0.0, 1.0)
	var w := lerpf(0.235, 0.335, pow(t, 0.7)) + 0.012 * sin(PI * t)
	var d := lerpf(0.18, 0.262, pow(t, 0.7)) + 0.01 * sin(PI * t)
	return Vector3(sin(a) * w, y, cos(a) * d)


static func _basket_parts() -> Dictionary:
	var r := rng("basket")
	var m := Small.Mk.new()
	var n := 24           # uprights; the canes go in front of one and behind the next
	for i in n:
		var a := TAU * i / n
		var pts := []
		for t in 5:
			pts.append(_side(a, 0.006 + 0.29 * t / 4.0))
		Small._tube(m, pts, [0.0075, 0.0075, 0.0075, 0.0075, 0.0075], [CANE_DARK, CANE_DARK, CANE_DARK, CANE_DARK, CANE_DARK], 4)
	for row in 10:
		var y := 0.0145 + 0.0285 * row
		var pts := []
		var radii := []
		var cols := []
		var c := CANE.lerp(CANE_DARK, r.randf_range(0.0, 0.45)) * r.randf_range(0.92, 1.08)
		for i in n * 2 + 1:
			var a := TAU * i / (n * 2.0)
			var p := _side(a, y)
			var out := Vector3(p.x, 0, p.z).normalized()
			var wave := 0.0 if i % 2 == 1 else (1.0 if (i / 2 + row) % 2 == 0 else -1.0)
			pts.append(p + out * wave * 0.0085)
			radii.append(0.0148)
			cols.append(c * (1.0 + 0.1 * wave))
		Small._tube(m, pts, radii, cols, 4)
	# the rim: two canes wound round each other; the handle: three, over the long way
	for s in 2:
		var pts := []
		var radii := []
		var cols := []
		for i in 73:
			var a := TAU * i / 72.0
			var p := _side(a, 0.3)
			var out := Vector3(p.x, 0, p.z).normalized()
			var w := a * 18.0 + PI * s
			pts.append(p + out * cos(w) * 0.0105 + Vector3.UP * (0.004 + sin(w) * 0.0105))
			radii.append(0.0125)
			cols.append(CANE if s == 0 else CANE.lerp(CANE_DARK, 0.3))
		Small._tube(m, pts, radii, cols, 5)
	for s in 3:
		var pts := []
		var radii := []
		var cols := []
		for i in 41:
			var t := i / 40.0
			var a := PI * t
			var p := Vector3(-cos(a) * 0.333, 0.17 + 0.09 * minf(minf(t, 1.0 - t) * 10.0, 1.0) + 0.405 * pow(sin(a), 0.8), 0.0)
			var tg := Vector3(sin(a) * 0.336, 0.4 * cos(a), 0.0).normalized()
			var u := tg.cross(Vector3.BACK).normalized()
			var w := t * 26.0 + TAU * s / 3.0
			pts.append(p + (u * cos(w) + Vector3.BACK * sin(w)) * 0.0105)
			radii.append(0.0112)
			cols.append(CANE.lerp(CANE_DARK, 0.18 * s))
		Small._tube(m, pts, radii, cols, 5)
	# its inside and its bottom, in shadow between the canes
	var ring_y := [0.004, 0.09, 0.18, 0.27]
	var dark := Color(0.13, 0.085, 0.05)
	for i in 30:
		var a0 := TAU * i / 30.0
		var a1 := TAU * (i + 1) / 30.0
		for q in 3:
			var p := [_side(a0, ring_y[q]), _side(a1, ring_y[q]), _side(a1, ring_y[q + 1]), _side(a0, ring_y[q + 1])]
			var ids := []
			var out := Vector3(sin(a0 + 0.1), 0, cos(a0 + 0.1))
			for v: Vector3 in p:
				ids.append(m.put(Vector3(v.x * 0.985, v.y, v.z * 0.985), out, dark, Vector2(0.5, v.y)))
			m.tri(ids[0], ids[1], ids[2], out)
			m.tri(ids[0], ids[2], ids[3], out)
		var c0 := m.put(Vector3(0, 0.004, 0), Vector3.DOWN, dark)
		m.tri(c0, m.put(_side(a0, 0.004) * Vector3(0.985, 1, 0.985), Vector3.DOWN, dark), m.put(_side(a1, 0.004) * Vector3(0.985, 1, 0.985), Vector3.DOWN, dark), Vector3.DOWN)
		var c1 := m.put(Vector3(0, 0.262, 0), Vector3.UP, dark)
		m.tri(c1, m.put(_side(a0, 0.262) * Vector3(0.985, 1, 0.985), Vector3.UP, dark), m.put(_side(a1, 0.262) * Vector3(0.985, 1, 0.985), Vector3.UP, dark), Vector3.UP)
	# what is in it: [middle, turned, R, H, lobes, colors, round its own way]
	var rind := Small.Mk.new()
	var kinds := [["orange", Vector3(-0.13, 0.225, 0.075), 0.118, 0.17, 8, Vector3(0.25, 0.4, 0.2)], ["yellow", Vector3(0.13, 0.235, 0.085), 0.1, 0.135, 9, Vector3(0.35, 1.0, -0.25)],
			["orange", Vector3(0.03, 0.225, -0.115), 0.112, 0.19, 8, Vector3(-0.3, 2.0, 0.1)], ["white", Vector3(-0.19, 0.24, -0.085), 0.08, 0.1, 9, Vector3(-0.2, 0.0, 0.35)]]
	for q: Array in kinds:
		_squash(rind, m, r, q)
	# two gourds: a long-necked one leaning over the rim, a green striped one
	_gourd(rind, m, Vector3(0.215, 0.285, -0.06), Vector3(0.75, 0.8, 0.1), 0.058, 0.17, Color(0.86, 0.62, 0.2), Color(0.3, 0.4, 0.14))
	_gourd(rind, m, Vector3(-0.01, 0.315, 0.155), Vector3(-0.75, 0.35, 0.55), 0.05, 0.14, Color(0.34, 0.42, 0.16), Color(0.86, 0.78, 0.46))
	var lb := Flora.Bag.new()
	for k in 26:
		var a := TAU * k / 26.0 + r.randf_range(-0.1, 0.1)
		var out := Vector3(sin(a), 0, cos(a))
		var p := _side(a, 0.3) * Vector3(0.84, 1, 0.84) + Vector3.UP * r.randf_range(-0.03, 0.012)
		if k % 2 == 0:
			p = Vector3(p.x * 0.6, 0.285, p.z * 0.6)
		var along := (out * r.randf_range(0.4, 1.0) + Vector3(r.randf_range(-0.6, 0.6), r.randf_range(-0.1, 0.5), r.randf_range(-0.6, 0.6))).normalized()
		var up := (Vector3.UP + Vector3(r.randf_range(-0.5, 0.5), 0, r.randf_range(-0.5, 0.5))).normalized()
		up = (up - along * up.dot(along)).normalized()
		var len := r.randf_range(0.085, 0.12)
		leaf(lb, p, Basis(along, up, along.cross(up)), len, len * 0.6, 1 if k % 3 == 0 else 0, r.randf_range(-0.35, 0.2), r.randf_range(0.1, 0.5), leaf_color(r), r.randf())
	return {"wicker": m.mesh(), "rind": rind.mesh(), "leaves": lb.mesh()}


# A small pumpkin: graveyard_small.gd's shape with fewer corners, its stalk with the wicker.
static func _squash(rind: Small.Mk, wood: Small.Mk, r: RandomNumberGenerator, q: Array) -> void:
	var p := Small.Pk.new()
	p.R = q[2]
	p.H = q[3]
	p.lobes = q[4]
	p.depth = 0.11
	for i in p.lobes:
		p.amp.append(r.randf_range(0.92, 1.05))
	p.warp = [0.04, r.randf() * TAU, 0.03, r.randf() * TAU]
	var cs: Array = Small.RIND[q[0]] if Small.RIND.has(q[0]) else [Color(0.62, 0.56, 0.42), Color(0.86, 0.82, 0.7), Color(0.94, 0.91, 0.82)]
	var bas := Basis.from_euler(q[5])
	var mid: Vector3 = q[1]
	var colf := func(a: float, v: float) -> Color:
		var lb := p.lobe(a)
		var c: Color = (cs[0] as Color).lerp(cs[1], smoothstep(0.0, 0.55, lb.y)).lerp(cs[2], smoothstep(0.7, 1.0, lb.y) * (0.3 + 0.5 * sin(PI * v)))
		return c.lerp(Color(0.48, 0.4, 0.14), smoothstep(0.86, 1.0, v) * 0.5)
	var first := rind.v.size()
	Small._shell(rind, p, p.lobes * 4, 10, [], 1.0, 0.0, colf)
	var s0 := wood.v.size()
	Small._stalk(wood, p, [p.H * 0.42, p.R * 0.11, r.randf() * TAU], r)
	for i in range(first, rind.v.size()):
		rind.v[i] = mid + bas * (rind.v[i])
		rind.n[i] = bas * rind.n[i]
	for i in range(s0, wood.v.size()):
		wood.v[i] = mid + bas * wood.v[i]
		wood.n[i] = bas * wood.n[i]


# A gourd: a round belly, a neck bending over, striped down its length.
static func _gourd(rind: Small.Mk, wood: Small.Mk, foot: Vector3, dir: Vector3, R: float, len: float, col: Color, stripe: Color) -> void:
	dir = dir.normalized()
	var pts := []
	var radii := []
	var side := dir.cross(Vector3.UP).normalized()
	for i in 15:
		var t := i / 14.0
		pts.append(foot + dir * len * t + (Vector3.UP * 0.1 + side * 0.18) * len * t * t)
		radii.append(R * maxf(sqrt(maxf(1.0 - pow((t - 0.3) / 0.31, 2.0), 0.0)) if t < 0.3 else lerpf(0.42, 1.0, pow(0.5 + 0.5 * cos(PI * clampf((t - 0.3) / 0.5, 0.0, 1.0)), 1.2)), 0.02))
	var first := rind.v.size()
	var cols := []
	for i in 15:
		cols.append(col)
	Small._tube(rind, pts, radii, cols, 16)
	for i in range(first, rind.v.size()):
		var a := rind.uv[i].x * TAU
		rind.c[i] = col.lerp(stripe, smoothstep(0.35, 0.8, cos(a * 5.0)) * 0.75)
	var top: Vector3 = pts[14]
	var d := ((pts[14] as Vector3) - (pts[13] as Vector3)).normalized()
	Small._tube(wood, [top - d * 0.004, top + d * 0.012, top + d * 0.03 + side * 0.006], [R * 0.44, R * 0.2, R * 0.17], [Small.STALK_DRY, Small.STALK, Small.STALK_DRY], 8, 0, 0.0, 0.0, 2)



# ---------------------------------------------------------------- the structures

const LEG := Vector2(0.95, 0.42)     # the tomb's legs: how far out along it and across it (and one pair in the middle)
const LEG_W := 0.18                  # as wide as a leg gets
const GAP := 0.8                     # the clear height under the slab: a crouched demon fits, a crouched angel doesn't
const TOMB := Vector3(2.3, 1.02, 1.15)


static func table_tomb(root: Node3D, look: int) -> void:
	show(root, "Stone", made("tomb%d" % look, func() -> ArrayMesh:
		var b := Flora.Bag.new()
		var col := STONE if look == 0 else STONE.darkened(0.07)
		var pale := col.lightened(0.05)
		for x: float in [-LEG.x, 0.0, LEG.x]:
			for s: float in [-1.0, 1.0]:
				GS._moulded(b, Vector3(x, 0, s * LEG.y), 0.066, 0.066, [[0.024, 0.0], [0.024, 0.055, true], [0.016, 0.064, true], [0.006, 0.072, false, 0.8], [0.0, 0.09, true, 0.85], [0.0, 0.66, true], [0.006, 0.672, true, 0.8],
						[0.01, 0.69, false, 0.8], [0.021, 0.706, false, 0.9], [0.024, 0.716, true], [0.024, GAP + 0.01, true]], col, false)
				FG._border(b, _box(0.082, 0.47, 0.375), 0.012, 0.066, 0.007, pale, Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(x, 0, s * LEG.y)))
				if x != 0.0:
					FG._border(b, _box(0.082, 0.47, 0.375), 0.012, 0.066, 0.007, pale, Transform3D(Basis(Vector3.UP, PI * 0.5 * signf(x)), Vector3(x, 0, s * LEG.y)))
		# the slab: a plain band, a rolled edge, its top drawing in to a flat lid
		var hx := TOMB.x * 0.5 - 0.04
		var hz := TOMB.z * 0.5 - 0.04
		GS._moulded(b, Vector3(0, GAP, 0), hx, hz, [[-0.012, 0.0], [0.0, 0.012, true], [0.0, 0.142, true], [0.008, 0.15, true, 0.75], [0.026, 0.156, false, 0.85], [0.038, 0.168], [0.04, 0.18], [0.034, 0.192], [0.024, 0.198, true], [-0.055, 0.22, true]], col)
		b.sway0 = FG.M_STONE
		var under := col
		under.a = 0.55
		var q := []
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append(b.put(Vector3(c.x * (hx - 0.012), GAP, c.y * (hz - 0.012)), Vector3.DOWN, under, Vector2.ZERO))
		b.tri(q[0], q[1], q[2])
		b.tri(q[0], q[2], q[3])
		# the words on its front edge, what it is lying on its lid, a small sign on each end
		plate(b, "sleeping_in" if look == 0 else "still_warm", 0.64, 0.112, at(0, GAP + 0.077, hz))
		var flat := Basis(Vector3.RIGHT, -PI * 0.5)
		FG._border(b, _box(1.9, 0.76, 0.0), 0.022, 0.0, 0.008, pale, Transform3D(flat, Vector3(0, 1.02, 0)))
		var first := b.v.size()
		carved(b, "winged_halo" if look == 0 else "horns_and_flame", Transform3D(flat * Basis.from_scale(Vector3(1.85, 1.85, 1.2)), Vector3(0, 1.0203, 0.0)))
		for i in range(first, b.n.size()):      # (seen along the lid: its slopes shaded steeper than they are, and moss keeps off them)
			b.n[i] = (b.n[i] * Vector3(2.4, 1.0, 2.4)).normalized()
		for s: float in [-1.0, 1.0]:
			var from := b.v.size()
			if look == 0:
				hoop(b, Vector3.ZERO, 0.042, 0.0075, 0.009, 24, pale)
				for i in 2:
					var out := -1.0 if i == 0 else 1.0
					FG._slab(b, _swallow(out), -0.004, 0.007, 0.004, pale)
			else:
				for i in 2:
					var out := -1.0 if i == 0 else 1.0
					horn(b, [Vector3(0.03 * out, -0.036, 0.0), Vector3(0.085 * out, -0.04, 0.001), Vector3(0.135 * out, -0.012, 0.001), Vector3(0.14 * out, 0.045, 0.0)], [0.017, 0.0165, 0.012, 0.002], 8, 14, 5, pale)
			FG._move(b, from, Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3(s * hx, GAP + 0.077, 0)))
		return b.mesh()), stone())
	var boxes := [[Vector3(0, GAP + (TOMB.y - GAP) * 0.5, 0), Vector3(TOMB.x, TOMB.y - GAP, TOMB.z)]]
	for x: float in [-LEG.x, 0.0, LEG.x]:
		for s: float in [-1.0, 1.0]:
			boxes.append([Vector3(x, GAP * 0.5, s * LEG.y), Vector3(LEG_W, GAP, LEG_W)])
	solid(root, boxes)


# A long flat bar beside the little halo on the tomb's end, pointed at its outer end.
static func _swallow(out: float) -> Array:
	var p := [Vector2(0.075, -0.012), Vector2(0.27, -0.007), Vector2(0.3, 0.0), Vector2(0.27, 0.007), Vector2(0.075, 0.012)]
	if out < 0.0:
		p.reverse()
		return p.map(func(v: Vector2) -> Vector2: return Vector2(-v.x, v.y))
	return p


static func solid(root: Node3D, boxes: Array, hulls := [], up := 0.0) -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	for q: Array in boxes:
		var bs := BoxShape3D.new()
		bs.size = q[1]
		var cs := CollisionShape3D.new()
		cs.shape = bs
		cs.position = q[0]
		body.add_child(cs)
	for h: Array in hulls:
		var pts := PackedVector3Array()
		for p: Array in h:
			pts.append(Vector3(p[0], float(p[1]) + up, p[2]))
		var c := ConvexPolygonShape3D.new()
		c.points = pts
		var cs := CollisionShape3D.new()
		cs.shape = c
		body.add_child(cs)
	root.add_child(body)


const STAND := 1.0      # the statue's pedestal: how high it stands


static func statue(root: Node3D, look: int) -> void:
	show(root, "Pedestal", made("stand%d" % look, func() -> ArrayMesh:
		var b := Flora.Bag.new()
		var r := rng("stand%d" % look)
		GP._block(b, r, Vector3(0, 0.065, 0), Vector3(1.1, 0.13, 1.1), 0.015, STONE, 4)
		GP._block(b, r, Vector3(0, 0.175, 0), Vector3(0.93, 0.11, 0.93), 0.014, STONE, 3)
		GS._moulded(b, Vector3(0, 0.22, 0), 0.272, 0.297, [[0.1, 0.0], [0.1, 0.05, true], [0.09, 0.06, true], [0.076, 0.066, false, 0.8], [0.05, 0.078, false, 0.75], [0.03, 0.1, false, 0.8], [0.02, 0.12, true, 0.85], [0.012, 0.126, true], [0.0, 0.136, true, 0.85],
				[0.0, 0.655, true], [0.01, 0.665, true, 0.8], [0.014, 0.68, false, 0.8], [0.028, 0.7, false, 0.8], [0.052, 0.714, false, 0.9], [0.062, 0.718, true], [0.074, 0.728, true], [0.078, 0.74], [0.078, 0.758], [0.07, 0.768, true], [0.0, 0.78, true]], STONE)
		FG._border(b, _box(0.47, 0.4, 0.615), 0.02, 0.297, 0.01, STONE.lightened(0.05))
		plate(b, "sadly_missed" if look == 0 else "just_resting", 0.4, 0.2154, at(0, 0.615, 0.297), 0.006)
		for q: float in [-1.0, 1.0]:       # (a plain panel on each side, and behind)
			FG._border(b, _box(0.42, 0.4, 0.615), 0.02, 0.272, 0.01, STONE.lightened(0.05), Transform3D(Basis(Vector3.UP, PI * 0.5 * q), Vector3.ZERO))
		FG._border(b, _box(0.47, 0.4, 0.615), 0.02, 0.297, 0.01, STONE.lightened(0.05), Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
		return b.mesh()), stone())
	var fig := sculpted("mourning_angel" if look == 0 else "resting_demon")
	show(root, "Figure", fig, stone())      # (baked standing at STAND, less 4 mm)
	solid(root, [[Vector3(0, 0.065, 0), Vector3(1.1, 0.13, 1.1)], [Vector3(0, 0.175, 0), Vector3(0.93, 0.11, 0.93)], [Vector3(0, 0.61, 0), Vector3(0.7, 0.78, 0.75)]], fig.get_meta("hulls"), STAND)


# ---------------------------------------------------------------- leaves coming down, dry grass

const FALLING := 45
const FALL_COLORS := [LEAVES, [[42, Color(0.66, 0.15, 0.08)], [30, Color(0.76, 0.26, 0.1)], [18, Color(0.5, 0.11, 0.09)], [10, Color(0.84, 0.46, 0.13)]]]


static func leaf_fall(root: Node3D, look: int, size: Vector3) -> void:
	var mm: MultiMesh = made("fall%d" % look, func() -> MultiMesh:
		var r := rng("fall%d" % look)
		var b := Flora.Bag.new()
		leaf(b, Vector3(-0.065, 0, 0), Basis(), 0.13, 0.078 if look == 0 else 0.105, look, 0.16, 0.3, Color(1, 1, 1), 0.0)
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.use_custom_data = true
		m.mesh = b.mesh()
		m.instance_count = FALLING
		var to = MultiFill.of(m)
		for i in FALLING:
			# (spread evenly by a golden turn, kept clear of the box's sides by as far as one can drift)
			var u := fposmod(0.5 + i * 0.7548777, 1.0)
			var v := fposmod(0.5 + i * 0.5698403, 1.0)
			to.set_instance_transform(i, Transform3D(Basis(), Vector3((u - 0.5) * (size.x - 2.4), size.y, (v - 0.5) * (size.z - 2.4))))
			var c := Color()
			var pick := r.randf() * 100.0
			for l: Array in FALL_COLORS[look]:
				if pick < float(l[0]):
					c = l[1]
					break
				pick -= float(l[0])
			to.set_instance_color(i, c * r.randf_range(0.85, 1.15))
			to.set_instance_custom_data(i, Color(r.randf(), fposmod(i * 0.618034, 1.0), r.randf(), r.randf()))
		to.done()
		m.custom_aabb = AABB(Vector3(-size.x * 0.5, 0, -size.z * 0.5), size)
		return m)
	cards(root, "Falling", mm, Shade.fall())


static func cards(root: Node3D, nm: String, mm: MultiMesh, mat: Material) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = mm
	mi.material_override = mat
	mi.custom_aabb = mm.custom_aabb
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for t in ["cards", "no_grime", "no_collide"]:
		mi.set_meta(t, true)
	root.add_child(mi)


const TUFTS := 40


static func dry_grass(root: Node3D, look: int, size: Vector3) -> void:
	var mm: MultiMesh = made("grass%d" % look, func() -> MultiMesh:
		var r := rng("grass%d" % look)
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = _tuft(look, size.y)
		m.instance_count = TUFTS
		var to = MultiFill.of(m)
		var golden := 2.39996
		for i in TUFTS:
			var a := i * golden + r.randf_range(-0.35, 0.35)
			# an uneven outline, thicker toward the middle
			var edge := 0.8 + 0.13 * sin(a * 2.0 + 0.8 + look) + 0.09 * sin(a * 3.0 + 2.0)
			var d := pow((i + 0.5) / TUFTS, 0.6) * edge
			to.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a) * d * size.x * 0.44, 0, sin(a) * d * size.z * 0.44)))
			to.set_instance_custom_data(i, Color(r.randf(), clampf(r.randf_range(0.25, 1.1) - 0.6 * maxf(d - 0.6, 0.0), 0.0, 1.0), r.randf(), r.randf()))
		to.done()
		m.custom_aabb = AABB(Vector3(-size.x * 0.5, 0, -size.z * 0.5), size)
		return m)
	cards(root, "Grass", mm, Shade.grass(look))


# One tuft, `high` at its tallest: blades out of one root, leaning every way, the outer ones lying over; one seed head or dead stalk.
static func _tuft(look: int, high: float) -> ArrayMesh:
	var b := Flora.Bag.new()
	var r := rng("tuft%d" % look)
	var blade := func(a: float, h: float, out: float, w: float, tone: float, kind: float) -> Vector3:
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x).rotated(Vector3.UP, r.randf_range(-0.9, 0.9))
		var root_at := d * r.randf_range(0.004, 0.035)
		var ids := []
		var short := h < high * 0.4          # (a low blade is one plain spike)
		for q: Array in ([[0.0, 1.25], [1.0, 0.0]] if short else [[0.0, 1.0], [0.55, 0.78], [1.0, 0.0]]):
			var t: float = q[0]
			var p := root_at + d * out * t * t + Vector3.UP * h * (t * 1.18 - 0.18 * t * t)
			var nn := (d * 0.6 + Vector3.UP * 0.5).normalized()
			var c := Color(tone, clampf(p.y / high, 0.0, 1.0), kind)
			if float(q[1]) > 0.0:
				ids.append(b.put(p - side * w * 0.5 * float(q[1]), nn, c, Vector2(0, t)))
				ids.append(b.put(p + side * w * 0.5 * float(q[1]), nn, c, Vector2(1, t)))
			else:
				ids.append(b.put(p, nn, c, Vector2(0.5, 1)))
		for t: Array in ([[0, 1, 2]] if short else [[0, 1, 3], [0, 3, 2], [2, 3, 4]]):
			b.tri(ids[t[0]], ids[t[1]], ids[t[2]])
		return b.v[b.v.size() - 1]
	for i in 14:
		var a := i * 2.39996 + r.randf_range(-0.3, 0.3)
		var low := i % 5 < 2
		blade.call(a, high * (r.randf_range(0.16, 0.34) if low else r.randf_range(0.5, 0.88)), r.randf_range(0.13, 0.2) if low else r.randf_range(0.04, 0.15), r.randf_range(0.013, 0.019), r.randf(), 0.0)
	for i in 1:
		var a := 0.9 + i * 2.7
		var tip: Vector3 = blade.call(a, high * (0.86 - 0.12 * i), 0.07 + 0.03 * i, 0.006 if look == 0 else 0.0085, 0.3, 0.0 if look == 0 else 1.0)
		var d := Vector3(cos(a), 0, sin(a))
		if look == 0:      # a feathery head: two crossed slips
			for s in 2:
				var side := Vector3(-d.z, 0, d.x) if s == 0 else (d * 0.9 - Vector3.UP * 0.3).normalized()
				var c := Color(0.4, 0.95, 0.5)
				var up := (d * 0.35 + Vector3.UP).normalized() * high * 0.14
				var base := tip - up * 0.45
				var ids := [b.put(base, Vector3.UP, c, Vector2(0.5, 0)), b.put(base + up * 0.4 + side * 0.009, Vector3.UP, c, Vector2(1, 0.4)), b.put(base + up, Vector3.UP, c, Vector2(0.5, 1)), b.put(base + up * 0.4 - side * 0.009, Vector3.UP, c, Vector2(0, 0.4))]
				b.tri(ids[0], ids[1], ids[2])
				b.tri(ids[0], ids[2], ids[3])
		else:              # a dead stalk: a flat burr on its end, two side twigs
			for s in 2:
				var side := Vector3(-d.z, 0, d.x) * (1.0 if s == 0 else -1.0)
				var c := Color(0.4, 0.9, 1.0)
				var at := tip * (0.93 - 0.2 * s) + Vector3(0, 0, 0)
				var ids := [b.put(at, Vector3.UP, c, Vector2(0.2, 0)), b.put(at + side * 0.03 + Vector3.UP * 0.026, Vector3.UP, c, Vector2(0.8, 1)), b.put(at + side * 0.018 + Vector3.UP * 0.034, Vector3.UP, c, Vector2(0.2, 1))]
				b.tri(ids[0], ids[1], ids[2])
	return b.mesh()
