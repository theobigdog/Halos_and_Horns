# Street and everyday things, built to be looked at up close: lantern posts, rubbish bags, a country loaf...
# The files that own these ids call in here (refined_graveyard.gd, refined_city.gd, sundry_props.gd, bakery_props.gd).
#
# Built with fine_kit.gd: k is a Dictionary, bucket name -> SurfaceTool (FK.s(k, "s_timber")). Buckets named "s_*" are
# this file's own substances (MODES: modes 75 to 79 of fine_shaders.gd's SOLID); "x_*" are the kit's.
#   s_timber   u, v metres along and across the grain (u over 50: a sawn end, metres from its heart at u = 100);
#              alpha 1 a face, 0 an edge rubbed pale
#   s_bag      u once round, v foot to neck; alpha: how far the plastic is stretched
#   s_loaf     u, v metres out from the crown, laid flat; alpha 1 floured crust, 0.6 bare crust, 0 torn crumb
# No global random numbers, no instance uniforms: every copy of a thing is the same.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")

const MODES := {"s_timber": 75, "s_bag": 76, "s_loaf": 77}

static var _mats := {}


static func owns(bucket: String) -> bool:
	return bucket.begins_with("s_")


static func material(bucket: String) -> Material:
	var b := bucket.get_slice(":", 0)
	if not owns(b):
		return FK.material(b)
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = (FK.material("x_moist") as ShaderMaterial).shader   # (the kit's one shader: nothing new to warm up)
		m.set_shader_parameter("mode", MODES[b])
		_mats[b] = m
	return _mats[b]


# The meshes of k, under root: one a bucket, named after it. solid: the buckets that are stood on and bumped into.
static func put(root: Node3D, meshes: Dictionary, solid := []) -> void:
	for b: String in meshes:
		var mi := MeshInstance3D.new()
		mi.name = b.get_slice(":", 1) if ":" in b else b
		mi.mesh = meshes[b]
		mi.material_override = material(b)
		mi.set_meta("clean", true)
		if not b in solid:
			mi.set_meta("no_collide", true)
		root.add_child(mi)


static func finish(k: Dictionary) -> Dictionary:
	var out := {}
	for b: String in k:
		out[b] = CP._end(k[b], true)
	return out


# ---------------------------------------------------------------- shapes

# rows x cols corners [place, colour, uv] already worked out, all in the smoothing group that is set.
static func _grid(st: SurfaceTool, g: Array, flip := false) -> void:
	for i in g.size() - 1:
		for j in (g[i] as Array).size() - 1:
			var a: Array = g[i][j]
			var b: Array = g[i + 1][j]
			var c: Array = g[i + 1][j + 1]
			var d: Array = g[i][j + 1]
			if not (a[0] as Vector3).is_equal_approx(b[0]) and not (b[0] as Vector3).is_equal_approx(c[0]) and not (a[0] as Vector3).is_equal_approx(c[0]):
				for q: Array in ([a, c, b] if flip else [a, b, c]):
					FK._v(st, q)
			if not (c[0] as Vector3).is_equal_approx(d[0]) and not (a[0] as Vector3).is_equal_approx(d[0]) and not (a[0] as Vector3).is_equal_approx(c[0]):
				for q: Array in ([a, d, c] if flip else [a, c, d]):
					FK._v(st, q)


# A squared timber along pts (metres), `side` across it. sect[i] = [half width along side, half depth, chamfer, shade?] at each
# point: a chamfer that comes and goes makes its stops. Each face and each chamfer is a flat of its own. caps: 1 the
# first end, 2 the last.
static func beam(st: SurfaceTool, pts: Array, sect: Array, side: Vector3, col: Color, seed: float, caps := 3) -> void:
	var m := pts.size()
	var rings := []
	var along := 0.0
	for i in m:
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		var t := ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var sd := (side - t * side.dot(t)).normalized()
		var up := t.cross(sd)
		var hx: float = sect[i][0]
		var hy: float = sect[i][1]
		var c: float = sect[i][2]
		var sh: float = sect[i][3] if sect[i].size() > 3 else 1.0
		# the outline, face by face: [x, y] for the four faces' edges, counter-clockwise from +side
		var o := [Vector2(hx, -hy + c), Vector2(hx, hy - c), Vector2(hx - c, hy), Vector2(-hx + c, hy),
				Vector2(-hx, hy - c), Vector2(-hx, -hy + c), Vector2(-hx + c, -hy), Vector2(hx - c, -hy)]
		var ring := []
		for j in 8:
			var p: Vector2 = o[j]
			ring.append([(pts[i] as Vector3) + sd * p.x + up * p.y, p])
		rings.append([ring, along, sh, t])
	var full := (float(sect[0][0]) + float(sect[0][1])) * 4.0
	for f in 8:   # (even: a face, odd: the chamfer after it)
		FK.grp(st, seed)
		var steps := 2 if f % 2 == 0 else 1
		for i in m - 1:
			for q in steps:
				var cor := []
				for e: Array in [[i, q], [i, q + 1], [i + 1, q + 1], [i + 1, q]]:
					var r: Array = rings[e[0]]
					var fr := float(e[1]) / steps
					var p0: Vector3 = r[0][f][0]
					var p1: Vector3 = r[0][(f + 1) % 8][0]
					var al := 0.12 if f % 2 == 1 else (1.0 if e[1] == 1 else 0.72)
					var cc: Color = col.darkened(1.0 - float(r[2])) if float(r[2]) <= 1.0 else col.lightened(float(r[2]) - 1.0)
					cc.a = al
					cor.append([p0.lerp(p1, fr), cc, Vector2(float(r[1]), full * (float(f / 2) + (fr if f % 2 == 0 else 1.0 + fr * 0.04)) * 0.25)])
				var out: Vector3 = ((cor[0][0] as Vector3) + cor[2][0]) * 0.5 - ((pts[i] as Vector3) + pts[i + 1]) * 0.5
				FK.quad(st, cor[0], cor[1], cor[2], cor[3], out)
	for e: int in [0, m - 1]:
		if (caps & (1 if e == 0 else 2)) == 0:
			continue
		var r: Array = rings[e]
		var out: Vector3 = (r[3] as Vector3) * (-1.0 if e == 0 else 1.0)
		var cc := col.lightened(0.06)
		cc.a = 1.0
		FK.grp(st, seed + 0.31)
		for j in 8:
			var a: Array = r[0][j]
			var b: Array = r[0][(j + 1) % 8]
			FK.tri(st, [pts[e], cc, Vector2(100.0, 0.0)], [a[0], cc, Vector2(100.0, 0.0) + (a[1] as Vector2)], [b[0], cc, Vector2(100.0, 0.0) + (b[1] as Vector2)], out)


# A peg driven into a face at `at`, standing out along `out`: the shadow round its hole, and its end, a little domed.
static func peg(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col: Color, seed: float) -> void:
	var u := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := out.cross(u)
	var n := 8
	var dark := col.darkened(0.72)
	dark.a = 1.0
	col.a = 0.5
	var ring := func(rr: float, h: float, c: Color) -> Array:
		var q := []
		for j in n + 1:
			var a := TAU * (j % n) / n + seed
			q.append([at + out * h + (u * cos(a) + w * sin(a)) * rr * (1.0 + 0.05 * sin(a * 2.0 + seed * 9.0)), c, Vector2(100.0 + cos(a) * rr, sin(a) * rr)])
		return q
	var rows := [[ring.call(r * 1.32, 0.0009, dark), ring.call(r, 0.0011, dark)], [ring.call(r, 0.0, dark), ring.call(r * 0.96, r * 0.42, col)],
			[ring.call(r * 0.96, r * 0.42, col), ring.call(r * 0.55, r * 0.62, col), ring.call(0.0, r * 0.66, col)]]
	for part: Array in rows:
		FK.grp(st, seed)
		for i in part.size() - 1:
			for j in n:
				var a: Array = part[i][j]
				var b: Array = part[i + 1][j]
				var c: Array = part[i + 1][j + 1]
				var d: Array = part[i][j + 1]
				var o: Vector3 = out if part.size() != 2 or part == rows[0] else ((a[0] as Vector3) - at)
				FK.tri(st, a, b, c, o) if not (b[0] as Vector3).is_equal_approx(c[0]) else FK.tri(st, a, b, d, o)
				if not (b[0] as Vector3).is_equal_approx(c[0]):
					FK.tri(st, a, c, d, o)


# Laid rope along pts, r thick (its half): the strands are the shader's ("x_rope"). side: across it at its start.
static func rope(st: SurfaceTool, pts: Array, r: float, col: Color, n := 6, seed := 0.0, side := Vector3.RIGHT, caps := 3) -> void:
	var m := pts.size()
	var rings := []
	var sd := side
	var along := 0.0
	var c := col
	c.a = r * 20.0
	for i in m:
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		var t := ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.05:
			sd = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		sd = sd.normalized()
		var up := t.cross(sd)
		var ring := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			ring.append([(pts[i] as Vector3) + (sd * cos(a) + up * sin(a)) * r, c, Vector2(float(j) / n, along)])
		rings.append(ring)
	FK.grp(st, seed)
	for i in m - 1:
		for j in n:
			var a: Array = rings[i][j]
			var q: Array = rings[i + 1][j + 1]
			FK.quad(st, a, rings[i + 1][j], q, rings[i][j + 1], ((a[0] as Vector3) - (pts[i] as Vector3)) + ((q[0] as Vector3) - (pts[i + 1] as Vector3)))
	for e: int in [0, m - 1]:
		if (caps & (1 if e == 0 else 2)) == 0:
			continue
		var t: Vector3 = ((pts[0] as Vector3) - pts[1] if e == 0 else (pts[m - 1] as Vector3) - pts[m - 2]).normalized()
		FK.grp(st, seed)
		for j in n:
			FK.tri(st, [(pts[e] as Vector3) + t * r * 0.4, c, Vector2(0.5, 0.0)], rings[e][j], rings[e][j + 1], t)


# ---------------------------------------------------------------- lantern posts (halloween/post*)
# After Sara's two pictures: a squared timber post, a cross-arm let through it near the top, a brace under the arm, rope
# lashed round the arm where the lantern hangs. The faces are flat and hewn, the edges chamfered between stops, the arm's end is
# shaped, the joints are pegged, the brace is a grown knee. Sizes are the old post's to the millimetre where anything
# meets it: 0.17 square, 2.4 tall, the arm's top at 2.26, from z 0.275 to -0.875.
const ARM := 2.2          # (the arm's middle above the post's foot)
const HANG_Z := -0.68     # (where on the arm the lantern hangs)
const ROPE := Color(0.72, 0.6, 0.4)


# Puts the post `id` under root (not its lantern); false if it isn't one of the rebuilt kinds yet.
static var _posts := {}
static func post(root: Node3D, id: String, wood: Color, metal: bool) -> bool:
	if id != "halloween/post_lantern" or metal:
		return false
	var key := id + wood.to_html()
	if not _posts.has(key):
		var k := {}
		timber_post(k, 0.0, wood)
		lashing(k, Vector3(0.0, ARM, HANG_Z), 0.2)
		_posts[key] = finish(k)
	put(root, _posts[key], ["s_timber"])
	return true


static func timber_post(k: Dictionary, foot: float, wood: Color) -> void:
	var st := FK.s(k, "s_timber")
	var h := 0.0845
	var post := []
	var sect := []
	for e: Array in [[0.0, 0.0875, 0.006, 0.6], [0.09, 0.0875, 0.004, 0.8], [0.2, 0.0865, 0.004, 0.95], [0.265, 0.0855, 0.021], [0.85, 0.085, 0.022], [1.5, h, 0.022],
			[1.565, h, 0.004], [2.35, h, 0.004, 1.03], [2.4, h - 0.036, 0.012, 1.05]]:
		post.append(Vector3(0.0, foot + float(e[0]), 0.0))
		sect.append([e[1], e[1], e[2], e[3] if e.size() > 3 else 1.0])
	beam(st, post, sect, Vector3.RIGHT, wood, 0.17, 2)
	# the arm: through the post, its long end cut to an ogee under the lantern
	var y := foot + ARM
	var arm := []
	var asect := []
	for e: Array in [[0.275, 0.05, 0.05, 0.004, 0.0], [0.262, 0.06, 0.06, 0.004, 0.0], [0.135, 0.06, 0.06, 0.004, 0.0], [0.11, 0.06, 0.06, 0.003, 0.0], [-0.11, 0.06, 0.06, 0.003, 0.0],
			[-0.15, 0.06, 0.06, 0.013, 0.0], [-0.56, 0.06, 0.06, 0.013, 0.0], [-0.6, 0.06, 0.06, 0.008, 0.0], [-0.775, 0.06, 0.06, 0.004, 0.0], [-0.782, 0.057, 0.052, 0.004, 0.008],
			[-0.81, 0.057, 0.05, 0.004, 0.01], [-0.838, 0.056, 0.042, 0.004, 0.017], [-0.86, 0.054, 0.029, 0.004, 0.028], [-0.868, 0.0525, 0.024, 0.004, 0.031], [-0.875, 0.048, 0.021, 0.004, 0.031]]:
		arm.append(Vector3(0.0, y + float(e[4]), float(e[0])))
		asect.append([e[1], e[2], e[3]])
	beam(st, arm, asect, Vector3.RIGHT, wood.lightened(0.05), 0.53)
	# the knee
	var a := Vector3(0.0, y - 0.47, -0.05)
	var b := Vector3(0.0, y - 0.02, -0.5)
	var c := Vector3(0.0, y - 0.16, -0.19)
	var knee := []
	var ksect := []
	for i in 8:
		var t := i / 7.0
		knee.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
		var mid := sin(PI * t)
		ksect.append([0.036, 0.04 + 0.006 * absf(t - 0.5) * 2.0, 0.003 + 0.009 * smoothstep(0.25, 0.6, mid), 0.94])
	beam(st, knee, ksect, Vector3.RIGHT, wood.darkened(0.06), 0.81, 0)
	# pegs through every joint, both sides, and two wedges driven in over the arm at the back
	var pin := wood.lightened(0.16)
	for s: float in [-1.0, 1.0]:
		peg(st, Vector3(s * h, y + 0.022, -0.026), Vector3(s, 0, 0), 0.0115, pin, 0.2 + s * 0.1)
		peg(st, Vector3(s * h, y - 0.024, 0.03), Vector3(s, 0, 0), 0.0115, pin, 0.6 + s * 0.1)
		peg(st, Vector3(s * h, y - 0.415, -0.035), Vector3(s, 0, 0), 0.0115, pin, 0.4 + s * 0.1)
		peg(st, Vector3(s * 0.06, y - 0.004, -0.445), Vector3(s, 0, 0), 0.0105, pin, 0.8 + s * 0.1)
		beam(st, [Vector3(s * 0.027, y + 0.064, 0.07), Vector3(s * 0.027, y + 0.067, 0.104)], [[0.014, 0.006, 0.0015], [0.0135, 0.0085, 0.002]], Vector3.RIGHT, pin, 0.3 + s * 0.2, 2)


# The rope on the arm at `hang` (the arm's middle there): turns laid side by side round it, a loop down to the lantern's bail
# (its eye `drop` below), whipped tight in the middle, and the loose end.
static func lashing(k: Dictionary, hang: Vector3, drop: float, half := 0.06) -> void:
	var st := FK.s(k, "x_rope")
	var r := 0.0092
	var h := half + r * 0.92
	var c := 0.02
	var turns := 5
	var pts := []
	var corner := [Vector2(h, -h + c), Vector2(h, h - c), Vector2(h - c, h), Vector2(-h + c, h), Vector2(-h, h - c), Vector2(-h, -h + c), Vector2(-h + c, -h), Vector2(h - c, -h)]
	for i in turns * 8 + 3:
		var q: Vector2 = corner[i % 8]
		var z := (float(i) / 8.0 - turns * 0.5) * r * 2.06
		pts.append(hang + Vector3(q.x, q.y, z + 0.0012 * sin(i * 2.4)))
	# the loose end, tucked under the last turn and hanging down the side
	var last: Vector3 = pts[pts.size() - 1]
	pts.append(Vector3(hang.x + h * 0.55, last.y + 0.004, last.z + r * 0.7))
	rope(st, pts, r, ROPE, 6, 0.2, Vector3(0, 0, 1))
	var tail := [hang + Vector3(-h - 0.003, 0.02, -r * turns - 0.004), hang + Vector3(-h - 0.005, -0.03, -r * turns - 0.008), hang + Vector3(-h - 0.003, -0.075, -r * turns - 0.006), hang + Vector3(-h + 0.002, -0.125, -r * turns - 0.001)]
	rope(st, tail, r * 0.9, ROPE.darkened(0.05), 6, 0.7, Vector3(0, 0, 1))
	var tip: Vector3 = tail[3]
	for i in 5:   # (its end come unlaid)
		var a := TAU * i / 5.0 + 0.3
		var o := Vector3(cos(a), 0.0, sin(a))
		rope(st, [tip + o * 0.003 + Vector3(0, 0.006, 0), tip + o * 0.008 + Vector3(0, -0.012, 0), tip + o * (0.012 + 0.004 * (i % 2)) + Vector3(0, -0.026 - 0.005 * (i % 3), 0)], 0.0026, ROPE.lightened(0.12), 4, 0.1 * i, Vector3.RIGHT, 2)
	# the loop: down, through the eye, and up
	var loop := []
	for e: Array in [[0.016, -half - 0.002], [0.0125, -0.095], [0.0098, -0.125], [0.0125, -drop + 0.03], [0.011, -drop + 0.008], [0.0, -drop - 0.004],
			[-0.011, -drop + 0.008], [-0.0125, -drop + 0.03], [-0.0098, -0.125], [-0.0125, -0.095], [-0.016, -half - 0.002]]:
		loop.append(hang + Vector3(float(e[0]), float(e[1]), 0.0))
	rope(st, loop, 0.0078, ROPE, 6, 0.4, Vector3(0, 0, 1), 0)
	var whip := []
	for i in 4 * 6 + 1:
		var a := TAU * i / 6.0
		whip.append(hang + Vector3(cos(a) * 0.0205, -0.1 - 0.0092 * i / 6.0, sin(a) * 0.0135))
	rope(st, whip, 0.005, ROPE.lightened(0.05), 5, 0.9, Vector3.UP)


# ---------------------------------------------------------------- rubbish bags (city/trash_A)

static func _smax(a: float, b: float, w: float) -> float:
	var h := maxf(w - absf(a - b), 0.0) / w
	return maxf(a, b) + h * h * w * 0.25


# A thin crumpled flap, two-sided, drawn as a closed lens: at.call(s, t) its middle surface (s 0..1 along, t -1..1 across).
static func _flap(st: SurfaceTool, at: Callable, rows: int, cols: int, thick: float, col: Color, seed: float, uv0 := Vector2.ZERO) -> void:
	var mid := []
	for i in rows + 1:
		var row := []
		for j in cols + 1:
			row.append(at.call(float(i) / rows, lerpf(-1.0, 1.0, float(j) / cols)))
		mid.append(row)
	for sg: float in [1.0, -1.0]:
		FK.grp(st, seed)
		var g := []
		for i in rows + 1:
			var row := []
			for j in cols + 1:
				var p: Vector3 = mid[i][j]
				var du: Vector3 = (mid[mini(i + 1, rows)][j] as Vector3) - mid[maxi(i - 1, 0)][j]
				var dv: Vector3 = (mid[i][mini(j + 1, cols)] as Vector3) - mid[i][maxi(j - 1, 0)]
				var nn := du.cross(dv)
				nn = nn.normalized() if nn.length() > 1e-9 else Vector3.UP
				var edge := 1.0 if j > 0 and j < cols and i > 0 and i < rows else 0.25
				var c := col.lightened(0.05) if edge < 1.0 else col
				c.a = 0.35
				row.append([p + nn * thick * edge * sg, c, uv0 + Vector2(0.11 * j / cols, 0.3 * i / rows)])
			g.append(row)
		_grid(st, g, sg > 0.0)


# FK.into with the UVs drawn in small, so a little part carries a few folds of the film and not a whole bag's.
static func _quiet(dst: SurfaceTool, xf: Transform3D, make: Callable) -> void:
	var tmp := FK.begin()
	make.call(tmp)
	var arr := tmp.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var g: Vector2 = arr[Mesh.ARRAY_TEX_UV2][i]
		dst.set_smooth_group(int(g.x))
		dst.set_uv2(g)
		dst.set_uv((arr[Mesh.ARRAY_TEX_UV][i] as Vector2) * Vector2(0.12, 0.3) + Vector2(0.3, 0.05))
		dst.set_color(arr[Mesh.ARRAY_COLOR][i])
		dst.add_vertex(xf * v[i])


# A full bin bag standing up, about 0.9 tall and 0.72 across before it is fitted, its bottom's middle at the origin of xf: plastic
# drawn over what is inside (lumps: soft round shoulders with slack folded between them), gathered in pleats of every
# length to a neck tied in a knot, two ears and a crumpled tuft out of it.
static func bag(st: SurfaceTool, xf: Transform3D, col: Color, seed: int, lat := 34, lon := 60) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var neck := 0.8
	var lumps := []
	for i in 13:   # (low ones first, spread round by the golden angle so no side is left slack)
		var f := (i + 0.5) / 13.0
		var a := i * 2.39996 + rng.randf_range(-0.35, 0.35)
		var y := lerpf(0.1, 0.52, f) + rng.randf_range(-0.03, 0.03)
		var r := rng.randf_range(0.105, 0.185) * lerpf(1.08, 0.85, f)
		var out := lerpf(0.375, 0.27, smoothstep(0.35, 1.0, f)) + rng.randf_range(-0.03, 0.03) - r
		lumps.append([Vector3(cos(a) * out, y, sin(a) * out), r])
	var pleats := []
	for i in 15:
		pleats.append([TAU * (i + rng.randf_range(-0.32, 0.32)) / 15.0, rng.randf_range(0.2, 0.62), rng.randf_range(0.55, 1.0), rng.randf_range(-0.5, 0.5), rng.randf_range(0.13, 0.2)])
	var prof := [[0.0, 0.25], [0.03, 0.292], [0.1, 0.318], [0.24, 0.33], [0.38, 0.31], [0.5, 0.258], [0.6, 0.182], [0.68, 0.112], [0.74, 0.064], [0.78, 0.042], [0.8, 0.034]]
	var ph := rng.randf() * TAU
	var base := func(y: float) -> float:
		for i in prof.size() - 1:
			if y <= float(prof[i + 1][0]):
				return lerpf(prof[i][1], prof[i + 1][1], smoothstep(0.0, 1.0, (y - float(prof[i][0])) / (float(prof[i + 1][0]) - float(prof[i][0]))) * 0.35 + 0.65 * (y - float(prof[i][0])) / (float(prof[i + 1][0]) - float(prof[i][0])))
		return prof[-1][1]
	var rad := func(a: float, y: float) -> Vector2:   # (how far out, how stretched)
		var d := Vector3(cos(a), 0.0, sin(a))
		var b: float = float(base.call(y)) * (1.0 + 0.05 * sin(a * 2.0 + ph) * (1.0 - y / neck))
		var r := b * 0.93
		for e: Array in lumps:
			var c: Vector3 = (e[0] as Vector3) - Vector3(0, y, 0)
			var tc := c.dot(d)
			var q := float(e[1]) * float(e[1]) - (c.length_squared() - tc * tc)
			if q > 0.0:
				r = _smax(r, tc + sqrt(q), 0.045)
		var tight := clampf((r - b) / 0.05, 0.0, 1.0)
		var up := smoothstep(0.34, 0.74, y)
		for p: Array in pleats:
			var low: float = p[1]
			if y < low:
				continue
			var f := smoothstep(low, neck, y)
			var da := absf(wrapf(a - float(p[0]) - float(p[3]) * (neck - y), -PI, PI)) / (float(p[4]) * lerpf(0.75, 1.15, f))
			if da < 1.0:
				r += b * 0.34 * float(p[2]) * f * pow(1.0 - da, 1.6)
		return Vector2(r * (1.0 - 0.1 * up), tight)
	var sd := fposmod(seed * 0.0713, 1.0)   # (a seed stays under 1: the shader multiplies it, and big ones break its noise)
	FK.grp(st, sd)
	var g := []
	var skip := 4   # (rows under it)
	for i in lat + 1:
		var row := []
		for j in lon + 1:
			var a := TAU * (j % lon) / lon
			var y := 0.0
			var p: Vector3
			var tight := 0.0
			if i < skip:
				var f := float(i) / skip
				var r0: Vector2 = rad.call(a, 0.0)
				p = Vector3(cos(a), 0.0, sin(a)) * r0.x * f * 0.97 + Vector3(0, 0.012 * (1.0 - f) * f, 0)
			else:
				var f := float(i - skip) / (lat - skip)
				y = neck * (f * 0.86 + 0.14 * f * f * f if f < 1.0 else 1.0)
				var r1: Vector2 = rad.call(a, y)
				tight = r1.y
				p = Vector3(cos(a) * r1.x, y * (1.0 + 0.02 * sin(a * 3.0 + ph) * (1.0 - f)), sin(a) * r1.x)
				p += Vector3(0.05, 0.0, -0.03) * smoothstep(0.3, 1.0, f) * sin(PI * minf(f, 0.8))   # (the neck pulled a little to one side)
			var c := col.lerp(col.lightened(0.22), tight * 0.5)
			c.a = tight
			row.append([xf * p, c, Vector2(float(j) / lon, float(i) / lat)])
		g.append(row)
	_grid(st, g, true)
	var top := Vector3(0.0, neck, 0.0) + Vector3(0.05, 0.0, -0.03) * sin(PI * 0.8)
	var plain := col
	plain.a = 0.3
	_quiet(st, xf, func(t: SurfaceTool) -> void:
		# the knot: the neck's plastic taken once round itself, over and under
		var ring := []
		var radii := []
		for i in 13:
			var a := TAU * i / 12.0 + 0.6
			ring.append(top + Vector3(cos(a) * 0.037, 0.012 + 0.017 * sin(a + 0.8), sin(a) * 0.034))
			radii.append(Vector2(0.026 + 0.005 * sin(i * 2.1), 0.029 + 0.004 * cos(i * 1.7)))
		FK.sweep(t, ring, radii, plain, 8, sd, Vector3.UP, false))
	_quiet(st, xf * Transform3D(Basis(), top + Vector3(0.0, 0.016, 0.0)), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(0.042, 0.04, 0.042), plain, 6, 10, 0.4, func(d: Vector3) -> float: return 0.16 * sin(d.x * 5.0 + d.y * 4.0 + ph) * cos(d.z * 6.0)))
	for e: Array in [[0.35, 1.0, 0.2], [0.35 + PI * 0.93, 0.86, -0.25]]:   # two ears, drawn through the knot and flopped over
		var a: float = e[0]
		var s: float = e[1]
		var o := Vector3(cos(a), 0.0, sin(a))
		var w := Vector3(-sin(a), 0.0, cos(a))
		var twist: float = e[2]
		_flap(st, func(u: float, v: float) -> Vector3:
			var wide := (0.016 + 0.062 * sin(PI * pow(u, 0.75)) * (1.0 - 0.25 * u)) * s
			var out := (0.012 + 0.2 * u) * s
			var lift := (0.03 + 0.34 * u * (1.0 - 0.72 * u)) * s * 0.62
			var cup := 0.03 * (v * v) * sin(PI * minf(u * 1.1, 1.0)) * s
			var ruf := 0.0085 * sin(v * 8.0 + u * 5.0 + a * 3.0) * smoothstep(0.1, 0.5, u) + 0.006 * sin(v * 15.0 - u * 9.0)
			return xf * (top + o * out + w * (v * wide + twist * u * u * 0.09) + Vector3(0.0, lift + cup + ruf, 0.0)), 9, 8, 0.0016, plain, 0.3 + a * 0.1, Vector2(0.1 * a, 0.2))
	for i in 5:   # the tuft
		var a := ph + i * TAU / 5.0
		var o := Vector3(cos(a), 0.0, sin(a))
		var w := Vector3(-sin(a), 0.0, cos(a))
		var tall := 0.115 + 0.03 * sin(i * 2.7)
		_flap(st, func(u: float, v: float) -> Vector3:
			var fan := (0.012 + 0.036 * u) * v
			return xf * (top + Vector3(0, 0.02 + tall * u - 0.012 * v * v * u, 0) + o * (0.008 + 0.03 * u * u + 0.007 * sin(v * 6.0 + i) * u) + w * fan), 5, 6, 0.0013, plain, 0.5 + 0.09 * i, Vector2(0.2 * i, 0.4))


# ---------------------------------------------------------------- the country loaf on its board

# A round loaf scored with a cross that opened as it baked: four crusts drawn back from the torn crumb, their lips lifted and
# scorched, rings of flour from the basket it proved in. Its foot at y = 0; r how wide, h how tall (with its lips).
static func round_loaf(k: Dictionary, xf: Transform3D, r: float, h: float, turn := 0.35, seed := 0.4) -> void:
	var st := FK.s(k, "s_loaf")
	var hy := h - 0.016          # (the dome; its lips stand higher)
	var wide := 0.32 * hy        # (how high it is widest)
	var open := 0.036
	var reach := r * 0.9         # (how far the cuts run, along the crust)
	var gap := func(d: float) -> float: return open * sqrt(maxf(0.0, 1.0 - pow(d / reach, 2.2)))
	# the dome's outline by distance d along it from the crown: [radius, height, the way out]
	var line := []
	for i in 61:
		var f := PI * 0.5 * i / 40.0
		if i <= 40:
			line.append(Vector2(r * pow(sin(f), 0.94), wide + (hy - wide) * pow(maxf(cos(f), 0.0), 0.92)))
		else:
			var q := (i - 40) / 20.0
			line.append(Vector2(r * (1.0 - 0.32 * q * q * q - 0.03 * q), wide * (1.0 - sin(q * PI * 0.5))))
	var far := [0.0]
	for i in range(1, line.size()):
		far.append(float(far[i - 1]) + (line[i] as Vector2).distance_to(line[i - 1]))
	var on := func(d: float) -> Array:
		for i in range(1, far.size()):
			if d <= float(far[i]) or i == far.size() - 1:
				var f := clampf((d - float(far[i - 1])) / (float(far[i]) - float(far[i - 1])), 0.0, 1.0)
				var a: Vector2 = line[i - 1]
				var b: Vector2 = line[i]
				var t := (b - a).normalized()
				return [a.lerp(b, f), Vector2(-t.y, t.x)]
		return []
	var total: float = far[-1]
	var crust := Color(0.68, 0.43, 0.2)
	var top := Color(0.5, 0.28, 0.115)
	var burnt := Color(0.27, 0.13, 0.055)
	var crumb := Color(0.93, 0.79, 0.54)
	var torn := Color(0.84, 0.6, 0.3)
	var lumpy := func(a: float) -> float: return 1.0 + 0.018 * sin(a * 2.0 + 1.0) + 0.012 * sin(a * 3.0 + 2.2) + 0.006 * sin(a * 7.0)
	var place := func(d: float, a: float, lift: float) -> Vector3:
		var o: Array = on.call(d)
		var q: Vector2 = (o[0] as Vector2) + (o[1] as Vector2) * lift
		var rr: float = q.x * lerpf(1.0, float(lumpy.call(a)), smoothstep(0.0, r * 0.6, d))
		return xf * Vector3(cos(a) * rr, maxf(q.y, 0.0), sin(a) * rr)
	# where the lips of two cuts meet
	var d0 := 0.02
	while float(gap.call(d0)) > d0 * 0.7071:
		d0 += 0.0005
	var rows := [d0]
	for i in range(1, 17):
		rows.append(lerpf(d0, reach, 1.0 - cos(PI * 0.5 * i / 16.0) if i < 6 else sin(PI * 0.5 * i / 16.0) * 0.45 + 0.55 * i / 16.0))
	rows.sort()
	for i in range(1, 11):
		rows.append(lerpf(reach, total, i / 10.0))
	var cols := [0.0, 0.03, 0.075, 0.14, 0.24, 0.37, 0.5, 0.63, 0.76, 0.86, 0.925, 0.97, 1.0]
	FK.grp(st, seed)
	for quarter in 4:
		var g := []
		for d: float in rows:
			var w: float = gap.call(d)
			var slip := asin(clampf(w / maxf(d, 0.0001), 0.0, 0.70711))
			var a0 := turn + quarter * PI * 0.5
			var a1 := a0 + PI * 0.5
			var row := []
			var up := 0.02 * pow(w / open, 0.8) * (0.75 + 0.25 * sin(d * 60.0 + quarter * 2.0))
			var cut := smoothstep(0.0, 0.25, w / open)
			for side: float in [-1.0, 1.0]:
				var part := []
				if side < 0.0:   # the torn wall on this side of the cut, from its foot up to the lip
					for e: Array in [[0.42, -0.022, 0.0, crumb], [0.72, -0.012, 0.05, torn], [0.97, 0.35, 0.4, burnt.lerp(torn, 0.35)]]:
						part.append([a0 + slip * float(e[0]), (float(e[1]) if float(e[1]) < 0.0 else up * float(e[1])) * cut, float(e[2]), e[3]])
					for c: float in cols:
						var a := lerpf(a0 + slip, a1 - slip, c)
						var e := minf(c, 1.0 - c) * (a1 - a0 - 2.0 * slip) * d   # (how far from the lip, metres)
						var lip := exp(-pow(e / 0.02, 2.0)) * cut
						var cc: Color = crust.lerp(top, smoothstep(0.62, 0.0, d / total)).lerp(burnt, clampf(lip * 0.95, 0.0, 1.0))
						part.append([a, up * lip, lerpf(1.0, 0.55, smoothstep(0.12, 0.6, lip)) * (1.0 if d < total * 0.78 else 0.8), cc])
				else:
					for e: Array in [[0.97, 0.35, 0.4, burnt.lerp(torn, 0.35)], [0.72, -0.012, 0.05, torn], [0.42, -0.022, 0.0, crumb]]:
						part.append([a1 - slip * float(e[0]), (float(e[1]) if float(e[1]) < 0.0 else up * float(e[1])) * cut, float(e[2]), e[3]])
				for e: Array in part:
					var c: Color = (e[3] as Color)
					if cut < 1.0:   # (past the cut's end the wall is the crust itself)
						c = crust.lerp(top, smoothstep(0.62, 0.0, d / total)).lerp(c, cut)
					c.a = lerpf(1.0 if d < total * 0.78 else 0.8, float(e[2]), cut)
					row.append([place.call(d, float(e[0]), float(e[1])), c, Vector2(cos(float(e[0])), sin(float(e[0]))) * d])
			g.append(row)
		_grid(st, g)
	# the crumb the cuts laid bare: pushed up in the middle
	FK.grp(st, seed + 0.2)
	var floor_g := []
	for i in 8:
		var d := reach * 1.02 * i / 7.0
		var row := []
		for j in 33:
			var a := TAU * (j % 32) / 32.0
			var c := crumb.lerp(torn, 0.25 + 0.25 * sin(j * 2.3 + i * 1.7))
			c.a = 0.0
			row.append([place.call(d, a, -0.001 - 0.0205 * smoothstep(0.0, reach * 0.75, d) + 0.0035 * sin(j * 3.1 + i * 2.0)), c, Vector2(cos(a), sin(a)) * d])
		floor_g.append(row)
	_grid(st, floor_g)
	# (its foot is on the board: closed, for when it is knocked over)
	FK.grp(st, seed)
	var foot := crust.darkened(0.3)
	foot.a = 0.6
	for j in 24:
		var a0 := TAU * j / 24.0
		var a1 := TAU * (j + 1) / 24.0
		FK.tri(st, [xf * Vector3.ZERO, foot, Vector2.ZERO], [place.call(total, a0, 0.0), foot, Vector2(cos(a0), sin(a0)) * r * 0.65], [place.call(total, a1, 0.0), foot, Vector2(cos(a1), sin(a1)) * r * 0.65], xf.basis * Vector3.DOWN)


# The board under it: one wide plank turned round, its edge rolled, a short handle with a hole and a leather thong; flour shaken over
# the middle and a few crumbs. 0.33 round, 0.035 thick, the handle out to x = 0.418.
static func bread_board(k: Dictionary) -> void:
	var st := FK.s(k, "x_plank")
	var wood := Color(0.7, 0.49, 0.28)
	var n := 72
	var edge := func(a: float, inset: float) -> Vector2:   # (the outline from the middle: a round board and its handle)
		var r := 0.33 - inset
		var c := cos(a)
		var s := absf(sin(a))
		if c > 0.0:
			var hw := 0.036 - inset        # the handle: straight sides, a round end about (0.4, 0)
			var x_end := 0.382
			var best := 0.0
			if s < 1e-5:
				best = x_end + hw
			else:
				best = hw / s              # where the ray leaves the straight side
				if best * c > x_end:       # ... or the round end
					var b := x_end * c
					best = b + sqrt(maxf(0.0, b * b - x_end * x_end + hw * hw))
			var fillet := 0.03             # (the two run into each other)
			var h := maxf(fillet - absf(r - best), 0.0) / fillet
			r = maxf(r, best) + (h * h * fillet * 0.25 if best > 0.2 else 0.0)
		return Vector2(cos(a), sin(a)) * r
	var angles := []   # (closer together where the handle is)
	for i in n:
		var f := -1.0 + 2.0 * i / n
		angles.append(PI * signf(f) * pow(absf(f), 1.9) if absf(f) > 0.0 else 0.0)
	angles.append(PI)
	var ring := func(inset: float, y: float, c: Color) -> Array:
		var row := []
		for a: float in angles:
			var p: Vector2 = edge.call(a, inset)
			row.append([Vector3(p.x, y, p.y), c, p])
		return row
	var pale := wood.lightened(0.14)
	FK.grp(st, 0.3)
	_grid(st, [ring.call(0.008, 0.0, wood.darkened(0.3)), ring.call(0.0015, 0.004, wood.darkened(0.12)), ring.call(0.0, 0.011, wood), ring.call(0.0, 0.024, wood), ring.call(0.002, 0.031, pale), ring.call(0.008, 0.035, pale)], true)
	FK.grp(st, 0.3)
	var flour := wood.lerp(Color(0.95, 0.92, 0.85), 0.36)
	var disc := func(r: float, y: float, c: Color, wob: float) -> Array:
		var row := []
		for a: float in angles:
			var rr := r * (1.0 + wob * (0.6 * sin(a * 3.0 + 0.7) + 0.4 * sin(a * 7.0 + 2.0)))
			row.append([Vector3(cos(a) * rr, y, sin(a) * rr), c, Vector2(cos(a), sin(a)) * rr])
		return row
	_grid(st, [ring.call(0.008, 0.035, pale), disc.call(0.305, 0.035, wood, 0.012), disc.call(0.27, 0.035, flour, 0.04), disc.call(0.15, 0.035, flour, 0.0), disc.call(0.0, 0.035, flour, 0.0)], true)
	FK.grp(st, 0.3)
	_grid(st, [ring.call(0.008, 0.0, wood.darkened(0.3)), disc.call(0.0, 0.0, wood.darkened(0.3), 0.0)], false)
	# the hole, and the thong through it
	FK.into(st, Transform3D(Basis(), Vector3(0.382, 0.035, 0.0)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0125, 0.0002, wood.darkened(0.25)], [0.0105, 0.0013, wood.darkened(0.45)], [0.0085, 0.0004, Color(0.09, 0.05, 0.03)], [0.0, 0.0004, Color(0.07, 0.04, 0.025)]], 14))
	var hide := FK.s(k, "x_leather")
	var brown := Color(0.36, 0.2, 0.11)
	var thong := []
	for e: Array in [[0.382, 0.03, 0.0], [0.383, 0.041, 0.004], [0.384, 0.043, 0.018], [0.386, 0.041, 0.034], [0.389, 0.028, 0.0435], [0.392, 0.012, 0.046], [0.4, 0.0045, 0.058],
			[0.396, 0.0045, 0.078], [0.376, 0.0045, 0.086], [0.36, 0.0045, 0.074]]:
		thong.append(Vector3(e[0], e[1], e[2]))
	var flat := []
	for i in thong.size():
		flat.append(Vector2(0.0042, 0.0019))
	FK.sweep(hide, thong, flat, brown, 6, 0.4, Vector3(0, 0, 1))
	# crumbs
	var crumbs := FK.s(k, "s_loaf")
	for i in 16:
		var a := i * 2.39996 + 0.4
		var rr := 0.262 + 0.05 * CP._h(i * 3.0 + 1.0)
		var s := 0.0032 + 0.0042 * CP._h(i * 5.0 + 2.0)
		var dark := CP._h(i * 7.0) > 0.45
		var c := Color(0.58, 0.32, 0.12, 0.6) if dark else Color(0.93, 0.8, 0.56, 0.0)
		FK.into(crumbs, Transform3D(Basis(Vector3.UP, a * 3.0).scaled(Vector3(1.0, 0.62, 0.8) * s), Vector3(cos(a) * rr, 0.035 + s * 0.45, sin(a) * rr)), func(t: SurfaceTool) -> void:
			FK.egg(t, Vector3.ONE, c, 4, 6, 0.1 * i, func(d: Vector3) -> float: return 0.2 * sin(d.x * 7.0 + i) * cos(d.z * 5.0)))


# bakery_props.gd's "bakery_loaf".
static func country_loaf(k: Dictionary) -> void:
	bread_board(k)
	round_loaf(k, Transform3D(Basis(), Vector3(0.0, 0.035, 0.0)), 0.252, 0.285)
