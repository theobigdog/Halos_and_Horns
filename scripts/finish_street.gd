# Street and everyday things, built to be looked at up close: lantern posts, rubbish bags, a country loaf...
# The files that own these ids call in here (refined_graveyard.gd, refined_city.gd, sundry_props.gd, bakery_props.gd).
#
# Built with fine_kit.gd: k is a Dictionary, bucket name -> SurfaceTool (FK.s(k, "s_timber")). Buckets named "s_*" are
# this file's own substances (MODES: modes 75 to 79 of fine_shaders.gd's SOLID); "x_*" are the kit's.
#   s_timber   u, v metres along and across the grain (u over 50: a sawn end, metres from its heart at u = 100);
#              alpha 1 a face, 0 an edge rubbed pale
#   s_bag      u once round, v foot to neck; alpha: how far the plastic is stretched
#   s_stalk    u, v metres along and across stalks or hairs lying side by side; alpha 1 straw, 0 a coconut's fibre
#   s_loaf     u, v metres out from the crown, laid flat; alpha 1 floured crust, 0.6 bare crust, 0 torn crumb
# No global random numbers, no instance uniforms: every copy of a thing is the same.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")

const MODES := {"s_timber": 75, "s_bag": 76, "s_loaf": 77, "s_knit": 78, "s_stalk": 79}

static var _mats := {}


static func owns(bucket: String) -> bool:
	return bucket.begins_with("s_")


static func material(bucket: String) -> Material:
	var b := bucket.get_slice(":", 0)
	if not owns(b):
		return FK.material(b)
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = FK.shader(MODES[b])
		m.set_shader_parameter("mode", MODES[b])
		_mats[b] = m
	return _mats[b]


# The meshes of k, under root: one a bucket, named after it. solid: the buckets that are stood on and bumped into.
# clean: without models.gd's blotches of grime (they have wear of their own).
static func put(root: Node3D, meshes: Dictionary, solid := [], clean := true) -> void:
	for b: String in meshes:
		var mi := MeshInstance3D.new()
		mi.name = b.get_slice(":", 1) if ":" in b else b
		mi.mesh = meshes[b]
		mi.material_override = material(b)
		if clean:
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
# core.call(p): the way out from what it is wound on; the faces lying against that are left out.
static func rope(st: SurfaceTool, pts: Array, r: float, col: Color, n := 6, seed := 0.0, side := Vector3.RIGHT, caps := 3, core := Callable()) -> void:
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
			var out := ((a[0] as Vector3) - (pts[i] as Vector3)) + ((q[0] as Vector3) - (pts[i + 1] as Vector3))
			if core.is_valid() and out.normalized().dot((core.call(((pts[i] as Vector3) + pts[i + 1]) * 0.5) as Vector3).normalized()) < -0.55:
				continue
			FK.quad(st, a, rings[i + 1][j], q, rings[i][j + 1], out)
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
	var key := id + wood.to_html()
	var foot := 0.56 if id.ends_with("_base") else 0.0
	if not _posts.has(key):
		var k := {}
		if not "lantern" in id:
			bare_post(k, id.ends_with("skull"))
		elif metal:
			iron_post(k, foot, wood)
		else:
			timber_post(k, foot, wood)
			lashing(k, Vector3(0.0, foot + ARM, HANG_Z), 0.2)
		if foot > 0.0:
			plinth(k, foot)
		_posts[key] = finish(k)
	put(root, _posts[key], ["s_timber", "x_iron", "x_stone"])
	if id.ends_with("skull"):   # (the graveyard's own skull, hung by a cord through its crown)
		if not _posts.has("skull"):
			var sk := Node3D.new()
			load("res://scripts/graveyard_small.gd")._bone(sk, "halloween/skull")
			var bones := []
			var box := AABB()
			for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
				var b: AABB = mi.transform * mi.mesh.get_aabb()
				box = b if bones.is_empty() else box.merge(b)
				bones.append([mi.mesh, mi.transform, mi.material_override])
			var bas := Basis(Vector3.UP, 0.62).scaled(Vector3.ONE * 0.225 / box.size.y)
			var at := Transform3D(bas, Vector3(0.0, 1.64, -0.85) - bas * (box.position + Vector3(box.size.x, 0.0, box.size.z) * 0.5))
			var made := []
			for e: Array in bones:
				var t := SurfaceTool.new()
				t.append_from(e[0], 0, at * (e[1] as Transform3D))
				made.append([t.commit(), e[2]])
			_posts["skull"] = made
			sk.free()
		for e: Array in _posts["skull"]:
			var mi := MeshInstance3D.new()
			mi.name = "Skull"
			mi.mesh = e[0]
			mi.material_override = e[1]
			mi.set_meta("clean", true)
			mi.set_meta("no_collide", true)
			root.add_child(mi)
	return true


# A block with its edges and corners cut off by r: 44 triangles. col as it is; v is its height up what it belongs to (UV.y).
static func block(st: SurfaceTool, c: Vector3, size: Vector3, r: float, col: Color, seed: float, bas := Basis(), v := 0.6) -> void:
	var h := size * 0.5
	var at := func(ax: int, sg: Vector3) -> Array:   # (the corner sg, on the face of axis ax)
		var p := Vector3.ZERO
		for i in 3:
			p[i] = sg[i] * (h[i] - (0.0 if i == ax else r))
		return [c + bas * p, col, Vector2(sg.x * 0.5, v + p.y * 1.5)]
	for ax in 3:
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		for s: float in [-1.0, 1.0]:
			var q := []
			for e: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var sg := Vector3.ZERO
				sg[ax] = s
				sg[u] = e[0]
				sg[w] = e[1]
				q.append(at.call(ax, sg))
			var out := Vector3.ZERO
			out[ax] = s
			FK.grp(st, seed)
			FK.quad(st, q[0], q[1], q[2], q[3], bas * out)
			for t: float in [-1.0, 1.0]:   # (the edge between this face and the next axis's)
				var a := Vector3.ZERO
				a[ax] = s
				a[u] = t
				a[w] = -1.0
				var b := a
				b[w] = 1.0
				var o := Vector3.ZERO
				o[ax] = s
				o[u] = t
				FK.grp(st, seed)
				FK.quad(st, at.call(ax, a), at.call(ax, b), at.call(u, b), at.call(u, a), bas * o)
	for i in 8:
		var sg := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		FK.grp(st, seed)
		FK.tri(st, at.call(0, sg), at.call(1, sg), at.call(2, sg), bas * sg)


# The stone foot of the based posts: four courses of dressed blocks, four to a course laid pinwheel and turned the other way
# each time, a little narrower as they rise, and a cap the post stands in. 0.48 wide, its top at foot + 0.01.
static func plinth(k: Dictionary, foot: float) -> void:
	var st := FK.s(k, "x_stone")
	var stone := Color(0.55, 0.555, 0.545)
	for c in 4:
		var w := 0.48 - 0.034 * c
		var y := 0.0675 + 0.135 * c
		var long := w * 0.6
		var deep := w - long
		for i in 4:
			var n := c * 4 + i
			var turn := Basis(Vector3.UP, i * PI * 0.5)
			var at := Vector3((w - long) * 0.5, y, (w - deep) * 0.5) if c % 2 == 0 else Vector3(-(w - long) * 0.5, y, (w - deep) * 0.5)
			var tone := stone.lightened(0.13 * CP._h(n * 3.0 + 1.0)).darkened(0.16 * CP._h(n * 5.0 + 2.0))
			var warm := 0.03 * (CP._h(n * 7.0) - 0.4)
			tone = Color(tone.r + warm, tone.g + warm * 0.5, tone.b - warm * 0.4)
			block(st, turn * at + turn * Vector3(0.0, 0.0, -0.0015 * (n % 3)), Vector3(long - 0.006, 0.131, deep - 0.003 * (n % 3)), 0.011, tone, CP._h(n * 1.3), turn, 0.14 + 0.2 * c)
		block(st, Vector3(0.0, y, 0.0), Vector3(w - 0.022, 0.1345, w - 0.022), 0.004, stone.darkened(0.42), 0.5, Basis(), 0.14 + 0.2 * c)   # (the mortar)
	block(st, Vector3(0.0, foot - 0.007, 0.0), Vector3(0.3, 0.034, 0.3), 0.012, stone.lightened(0.09), 0.77)


# The black iron post: a square cast shaft between moulded collars, its corners cut off, on a stepped and bolted foot, a ball on top; the arm
# through it with a turned button on its tail; a scrolled bracket under the arm; a strap with an eye, and a short chain.
static func iron_post(k: Dictionary, foot: float, iron: Color) -> void:
	var st := FK.s(k, "x_iron")
	iron = iron.lightened(0.05)
	iron.a = 1.0
	var bright := iron.lightened(0.1)
	bright.a = 0.25
	var top := foot + 2.4
	var y := foot + ARM
	block(st, Vector3(0, foot + 0.03, 0), Vector3(0.235, 0.06, 0.235), 0.008, iron, 0.1)
	block(st, Vector3(0, foot + 0.085, 0), Vector3(0.212, 0.05, 0.212), 0.016, iron, 0.2)
	for i in 4:
		var at := Vector3(0.098 if i & 1 else -0.098, foot + 0.06, 0.098 if i & 2 else -0.098)
		FK.into(st, Transform3D(Basis(Vector3.UP, i * 0.7), at), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0125, -0.004, bright], [0.0125, 0.007], [0.009, 0.011], [0.0, 0.0125]], 6))
	var pts := []
	var sect := []
	for e: Array in [[0.1, 0.092, 0.014], [0.17, 0.085, 0.014], [0.2, 0.076, 0.014], [0.24, 0.074, 0.014], [0.3, 0.074, 0.02], [1.6, 0.071, 0.02], [1.66, 0.071, 0.014], [2.05, 0.071, 0.014], [2.33, 0.071, 0.014]]:
		pts.append(Vector3(0, foot + float(e[0]), 0))
		sect.append([e[1], e[1], e[2]])
	beam(st, pts, sect, Vector3.RIGHT, iron, 0.3, 0)
	for e: Array in [[0.265, 0.168, 0.02], [0.29, 0.158, 0.014], [1.63, 0.164, 0.022], [2.34, 0.168, 0.026], [2.383, 0.2, 0.034]]:   # collars
		block(st, Vector3(0, foot + float(e[0]), 0), Vector3(e[1], e[2], e[1]), float(e[2]) * 0.32, iron.lightened(0.03), float(e[0]) * 0.3)
	FK.into(st, Transform3D(Basis(), Vector3(0, top, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, FK.curve([[0.066, -0.002, iron], [0.052, 0.014], [0.027, 0.026, iron, true, true], [0.026, 0.036], [0.05, 0.058], [0.056, 0.084], [0.048, 0.112], [0.024, 0.134], [0.011, 0.142], [0.009, 0.154], [0.0, 0.16]], 2), 16, 0.4))
	# the arm
	var arm := []
	var asect := []
	for e: Array in [[0.262, 0.05, 0.01], [0.25, 0.058, 0.01], [0.23, 0.058, 0.01], [0.222, 0.05, 0.012], [0.09, 0.05, 0.012], [-0.79, 0.05, 0.012], [-0.8, 0.06, 0.01], [-0.83, 0.06, 0.01], [-0.838, 0.05, 0.01], [-0.862, 0.05, 0.01]]:
		arm.append(Vector3(0, y, e[0]))
		asect.append([e[1], e[1], e[2]])
	beam(st, arm, asect, Vector3.RIGHT, iron.lightened(0.02), 0.6)
	for s: float in [1.0, -1.0]:
		FK.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), Vector3(0, y, 0.262 if s > 0.0 else -0.862)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.034, -0.002, iron], [0.03, 0.005], [0.018, 0.0105], [0.0, 0.013]], 12))
	# the bracket: a flat bar curled at both ends, held by two studs
	var scroll := []
	for i in 9:   # the lower curl, against the post
		var t := i / 8.0
		var an := lerpf(-PI * 1.35, PI * 0.5 - PI * 0.5, t)
		var rr := lerpf(0.016, 0.052, t)
		scroll.append(Vector2(-0.071 - 0.066, y - 0.45) + Vector2(cos(an), -sin(an)) * rr)
	scroll.reverse()
	var pth := []
	for q: Vector2 in scroll:
		pth.append(q)
	pth.reverse()
	for i in range(1, 9):   # up and out
		var t := i / 8.0
		var p0 := Vector2(-0.071 - 0.014, y - 0.45)
		var p1 := Vector2(-0.071 - 0.03, y - 0.16)
		var p2 := Vector2(-0.44, y - 0.062)
		pth.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t))
	for i in range(1, 9):   # the upper curl, under the arm
		var t := i / 8.0
		var an := lerpf(PI * 0.5, PI * 0.5 + PI * 1.75, t)
		pth.append(Vector2(-0.44, y - 0.062 - 0.05) + Vector2(cos(an), sin(an)) * lerpf(0.05, 0.016, t))
	var flat := []
	var bar := []
	for q: Vector2 in pth:
		bar.append(Vector3(0.0, q.y, q.x))
		flat.append(Vector2(0.021, 0.0075))
	FK.sweep(st, bar, flat, iron.lightened(0.04), 8, 0.2, Vector3.RIGHT)
	# the strap, its eye and the chain (where the wooden posts have rope: the lantern's ring at 0.2 under the arm's middle)
	block(st, Vector3(0, y, HANG_Z), Vector3(0.112, 0.112, 0.036), 0.005, iron.lightened(0.08), 0.9)
	for i in 3:
		var dn := -0.068 - 0.047 * i
		var ring := []
		for j in 11:
			var a := TAU * j / 10.0
			var p := Vector2(cos(a) * 0.0165, sin(a) * 0.031)
			ring.append(Vector3(p.x, y + dn, HANG_Z) + Vector3(0, p.y, 0) if i % 2 == 0 else Vector3(0.0, y + dn + p.y, HANG_Z + p.x))
		FK.sweep(st, ring, _same(11, 0.0062), bright, 6, 0.3 * i, Vector3.UP if i % 2 == 0 else Vector3.RIGHT, false)


static func _same(n: int, v) -> Array:
	var out := []
	out.resize(n)
	out.fill(v)
	return out


# The plain graveyard post (and the one a skull hangs from): rough dark timber, a weather board and a low point on top, the arm let into
# it on one side only. 0.16 square, 2.48 tall, the arm from the post out to z -0.95.
static func bare_post(k: Dictionary, corded: bool) -> void:
	var st := FK.s(k, "s_timber")
	var wood := Color(0.35, 0.262, 0.19)
	var h := 0.079
	var post := []
	var sect := []
	for e: Array in [[0.0, 0.0825, 0.006, 0.55], [0.1, 0.082, 0.004, 0.8], [0.24, 0.081, 0.004, 0.96], [0.3, 0.08, 0.018], [0.95, h, 0.019], [1.62, h, 0.018], [1.68, h, 0.004], [2.372, h, 0.004]]:
		post.append(Vector3(0.0, e[0], 0.0))
		sect.append([e[1], e[1], e[2], e[3] if e.size() > 3 else 1.0])
	beam(st, post, sect, Vector3.RIGHT, wood, 0.37, 0)
	# its cap: a board with an overhang, cut to four slopes
	var cap := []
	var csect := []
	for e: Array in [[2.37, 0.094, 0.004], [2.376, 0.1, 0.004], [2.4, 0.1, 0.004], [2.408, 0.094, 0.004], [2.48, 0.012, 0.003]]:
		cap.append(Vector3(0.0, e[0], 0.0))
		csect.append([e[1], e[1], e[2]])
	beam(st, cap, csect, Vector3.RIGHT, wood.darkened(0.1), 0.71)
	var arm := []
	var asect := []
	for e: Array in [[-0.05, 0.06, 0.06, 0.004, 0.0], [-0.12, 0.06, 0.06, 0.004, 0.0], [-0.16, 0.06, 0.06, 0.013, 0.0], [-0.72, 0.06, 0.06, 0.013, 0.0], [-0.76, 0.06, 0.06, 0.004, 0.0], [-0.875, 0.059, 0.058, 0.004, 0.002],
			[-0.905, 0.058, 0.047, 0.004, 0.012], [-0.93, 0.056, 0.034, 0.004, 0.023], [-0.942, 0.054, 0.027, 0.004, 0.028], [-0.95, 0.049, 0.021, 0.004, 0.028]]:
		arm.append(Vector3(0.0, 2.3 + float(e[4]), e[0]))
		asect.append([e[1], e[2], e[3]])
	beam(st, arm, asect, Vector3.RIGHT, wood.lightened(0.04), 0.13, 2)
	var knee := []
	var ksect := []
	var a := Vector3(0.0, 1.85, -0.045)
	var b := Vector3(0.0, 2.28, -0.47)
	var c := Vector3(0.0, 2.15, -0.17)
	for i in 7:
		var t := i / 6.0
		knee.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
		ksect.append([0.036, 0.041, 0.003 + 0.009 * smoothstep(0.25, 0.6, sin(PI * t)), 0.94])
	beam(st, knee, ksect, Vector3.RIGHT, wood.darkened(0.07), 0.91, 0)
	for s: float in [-1.0, 1.0]:
		var pin := wood.lightened(0.16)
		peg(st, Vector3(s * h, 2.31, -0.02), Vector3(s, 0, 0), 0.011, pin, 0.2 + s * 0.1)
		peg(st, Vector3(s * h, 1.91, -0.03), Vector3(s, 0, 0), 0.011, pin, 0.5 + s * 0.1)
		peg(st, Vector3(s * 0.06, 2.295, -0.42), Vector3(s, 0, 0), 0.01, pin, 0.8 + s * 0.1)
	# a forged staple under the arm's end, and the ring in it
	var iron := FK.s(k, "x_iron")
	var black := Color(0.2, 0.2, 0.21)
	FK.sweep(iron, [Vector3(0, 2.25, -0.872), Vector3(0, 2.222, -0.87), Vector3(0, 2.213, -0.85), Vector3(0, 2.222, -0.83), Vector3(0, 2.25, -0.828)], _same(5, 0.0055), black, 6, 0.1, Vector3.RIGHT, false)
	var ring := []
	for j in 13:
		ring.append(Vector3(cos(TAU * j / 12.0) * 0.03, 2.189 + sin(TAU * j / 12.0) * 0.03, -0.85))
	FK.sweep(iron, ring, _same(13, 0.0055), black.lightened(0.06), 6, 0.5, Vector3(0, 0, 1), false)
	if corded:
		var st2 := FK.s(k, "x_rope")
		var at := Vector3(0, 0, -0.85)
		rope(st2, [at + Vector3(0.0, 2.16, 0.012), at + Vector3(0.006, 2.12, 0.004), at + Vector3(0.002, 2.0, 0.001), at + Vector3(0.0, 1.85, 0.0)], 0.0085, ROPE.darkened(0.12), 6, 0.3)
		rope(st2, [at + Vector3(0.0, 2.158, 0.012), at + Vector3(0.0, 2.148, 0.0), at + Vector3(0.0, 2.158, -0.012), at + Vector3(0.0, 2.172, -0.009), at + Vector3(0.0, 2.172, 0.009)], 0.0085, ROPE.darkened(0.12), 6, 0.6)
		var whip := []
		for i in 4 * 6 + 1:
			var an := TAU * i / 6.0
			whip.append(at + Vector3(cos(an) * 0.0135, 2.128 - 0.0098 * i / 6.0, sin(an) * 0.0135))
		rope(st2, whip, 0.0055, ROPE, 5, 0.9, Vector3.UP)


# ---------------------------------------------------------------- the street light (city/streetlight, and the one that flickers)
# Plain on purpose: a cast skirt with a service door on a bolted flange, a tapering painted pole, a swan neck stayed by a rod, and a
# cobra head with its seam, hinge, latch and light sensor. The old one's box, pole and lamp are where they were (the pole at x -0.45).
static func streetlight(root: Node3D) -> void:
	if not _posts.has("street"):
		var k := {}
		var st := FK.s(k, "x_paint:Pole")
		var grey := Color(0.36, 0.385, 0.4, 0.55)
		var dark := grey.darkened(0.3)
		var steel := Color(0.62, 0.63, 0.64, 0.4)
		var px := -0.45
		var post := Transform3D(Basis(), Vector3(px, 0, 0))
		FK.into(st, post, func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.15, 0.0, dark], [0.15, 0.022], [0.144, 0.028], [0.118, 0.032, grey]], 20, 0.1)
			var flute := func(v: float, a: float) -> float: return 1.0 - 0.055 * pow(absf(sin(a * 8.0)), 0.7) * smoothstep(0.02, 0.12, v) * smoothstep(0.98, 0.86, v)
			FK.turn(t, [[0.116, 0.03, grey], [0.116, 0.07], [0.107, 0.12], [0.094, 0.45], [0.09, 0.5]], 32, 0.2, flute)
			FK.turn(t, FK.curve([[0.09, 0.5, grey], [0.099, 0.512], [0.099, 0.535], [0.086, 0.55, grey, true, true], [0.071, 0.61], [0.066, 0.63]], 2), 20, 0.3)
			FK.turn(t, [[0.0625, 0.62, grey], [0.047, 3.5, grey]], 14, 0.4)
			FK.turn(t, [[0.047, 3.44, dark], [0.057, 3.447], [0.057, 3.497], [0.047, 3.505]], 14, 0.5)
			FK.turn(t, FK.curve([[0.047, 3.5, grey], [0.0465, 3.66], [0.052, 3.67, grey, true, true], [0.052, 3.69], [0.036, 3.725], [0.0, 3.735]], 2), 14, 0.6))
		for i in 4:   # the flange's bolts, each on its washer
			var a := TAU * i / 4.0 + PI / 4.0
			FK.into(st, Transform3D(Basis(Vector3.UP, a), Vector3(px + cos(a) * 0.133, 0.026, sin(a) * 0.133)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.0115, 0.0, steel], [0.0115, 0.012], [0.0055, 0.013, steel, true], [0.0055, 0.022], [0.0, 0.023]], 6, 0.3))
		# the service door on the skirt's street side, let in with a gap round it, a lock at its edge
		for e: Array in [[0.052, 0.13, 0.41, 0.0012, dark.darkened(0.45)], [0.0455, 0.137, 0.403, 0.0046, grey.lightened(0.03)]]:
			var g := []
			for i in 3:
				var y := lerpf(e[1], e[2], i / 2.0)
				var r := lerpf(0.107, 0.094, (y - 0.12) / 0.33)
				var row := []
				for j in 5:
					var w: float = lerpf(-1.0, 1.0, j / 4.0) * float(e[0])
					row.append([Vector3(px + w, y, sqrt(r * r - w * w) + float(e[3])), e[4], Vector2(w, y)])
				g.append(row)
			FK.grp(st, 0.35)
			_grid(st, g)
		FK.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(px + 0.031, 0.27, 0.1005)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.009, 0.0, steel], [0.009, 0.004], [0.004, 0.005], [0.0, 0.003]], 8, 0.7))
		# the swan neck (the old one's line), a sleeve where it leaves the pole, and the stay under it
		var arm := []
		var radii := []
		for i in 13:
			var t := i / 12.0
			var an := t * PI * 0.62
			arm.append(Vector3(px + 0.35 * (1.0 - cos(an)) + t * t * 0.3, 3.62 + 0.4525 * sin(an) - t * t * 0.16, 0))
			radii.append(lerpf(0.0425, 0.031, t))
		FK.sweep(st, arm, radii, grey, 10, 0.45, Vector3(0, 0, 1), false)
		var rod := []
		for i in 7:
			var t := i / 6.0
			rod.append(Vector3(px + 0.04, 3.472, 0).lerp(Vector3(px + 0.27, 3.6, 0), t).lerp(Vector3(px + 0.27, 3.6, 0).lerp(Vector3(px + 0.335, 3.985, 0), t), t))
		FK.sweep(st, rod, _same(7, 0.0105), grey.darkened(0.08), 6, 0.55, Vector3(0, 0, 1), false)
		var tip: Vector3 = arm[12]
		var head := FK.s(k, "x_paint:Head")
		_cobra(head, tip + Vector3(0.06, -0.03, 0), grey.lightened(0.07), dark, steel)
		_posts["street"] = finish(k)
		var lens := FK.begin()
		var at := tip + Vector3(0.1, -0.052, 0)
		FK.into(lens, Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3(1.6, 1.0, 1.0)), at), func(t: SurfaceTool) -> void:   # (a ribbed bowl)
			FK.turn(t, [[0.083, 0.0, Color(1.0, 0.95, 0.8)], [0.081, 0.012], [0.07, 0.027], [0.066, 0.026], [0.05, 0.036], [0.046, 0.035], [0.028, 0.041], [0.0, 0.042]], 18, 0.0))
		_posts["street_lens"] = CP._end(lens, true)
	put(root, _posts["street"], ["x_paint:Pole"], false)   # (the street's dirt settles on it, as on the traffic lights)


static func streetlight_lens() -> Mesh:
	return _posts["street_lens"]


# The lamp's head, its middle at c, reaching out along x: a pressed shell on a shallow pan, the seam between them, hinge and latch, the sensor on top.
static func _cobra(st: SurfaceTool, c: Vector3, col: Color, dark: Color, steel: Color) -> void:
	# along x: [x, half width, height over the seam, depth under it]
	var line := [[-0.215, 0.034, 0.034, 0.026], [-0.19, 0.04, 0.042, 0.03], [-0.13, 0.062, 0.056, 0.034], [-0.05, 0.105, 0.075, 0.036], [0.04, 0.132, 0.083, 0.036], [0.12, 0.128, 0.072, 0.034], [0.18, 0.098, 0.05, 0.028], [0.208, 0.06, 0.028, 0.018], [0.22, 0.012, 0.007, 0.004]]
	for part in 2:
		FK.grp(st, 0.2 + part * 0.3)
		var g := []
		for e: Array in line:
			var row := []
			for j in 11:
				var a := PI * j / 10.0
				var w: float = float(e[1]) * (1.0 if part == 0 else 0.97)
				var y: float = (float(e[2]) if part == 0 else -float(e[3])) * pow(sin(a), 0.72 if part == 0 else 0.45)
				row.append([c + Vector3(e[0], y + (0.003 if part == 0 else -0.003), cos(a) * w), col if part == 0 else col.darkened(0.12), Vector2(j / 10.0, float(e[0]))])
			g.append(row)
		_grid(st, g, part == 0)
	for part in 2:   # its rim: the shell's edge turned out, the dark of the seam between
		FK.grp(st, 0.4)
		var g := []
		for e: Array in line:
			var row := []
			for q: Array in ([[1.0, 0.007], [1.035, 0.004], [1.035, -0.004], [0.95, -0.006]] if part == 0 else [[1.0, 0.007], [1.035, 0.004], [1.035, -0.004], [0.95, -0.006]]):
				var s := 1.0 if part == 0 else -1.0
				row.append([c + Vector3(e[0], q[1], s * float(e[1]) * float(q[0])), dark, Vector2(0.0, float(e[0]))])
			g.append(row)
		_grid(st, g, part == 1)
	FK.grp(st, 0.3)
	for j in 10:   # (its neck, closed on the arm)
		var a := TAU * j / 10.0
		var b := TAU * (j + 1) / 10.0
		var pt := func(an: float) -> Vector3: return c + Vector3(-0.215, (0.037 if sin(an) > 0.0 else 0.029) * sin(an), cos(an) * 0.034)
		FK.tri(st, [c + Vector3(-0.222, 0, 0), dark, Vector2.ZERO], [pt.call(a), dark, Vector2.ZERO], [pt.call(b), dark, Vector2.ZERO], Vector3.LEFT)
	for s: float in [-1.0, 1.0]:   # hinge pins at the neck, the latch at the nose
		block(st, c + Vector3(-0.1, 0.0, s * 0.083), Vector3(0.03, 0.018, 0.012), 0.003, steel, 0.5)
	block(st, c + Vector3(0.214, -0.002, 0.0), Vector3(0.012, 0.022, 0.03), 0.003, steel, 0.6)
	FK.into(st, Transform3D(Basis(), c + Vector3(0.02, 0.08, 0.0)), func(t: SurfaceTool) -> void:   # the light sensor
		FK.turn(t, [[0.027, 0.0, dark], [0.027, 0.008], [0.022, 0.01, col.lightened(0.12), true], [0.021, 0.03], [0.015, 0.038], [0.0, 0.041]], 12, 0.8))


# The wooden lantern post.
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
	rope(st, pts, r, ROPE, 6, 0.2, Vector3(0, 0, 1), 2, func(p: Vector3) -> Vector3: return Vector3(p.x - hang.x, p.y - hang.y, 0.0))
	var tail := [hang + Vector3(-h - 0.003, 0.02, -r * turns - 0.004), hang + Vector3(-h - 0.005, -0.03, -r * turns - 0.008), hang + Vector3(-h - 0.003, -0.075, -r * turns - 0.006), hang + Vector3(-h + 0.002, -0.125, -r * turns - 0.001)]
	rope(st, tail, r * 0.9, ROPE.darkened(0.05), 5, 0.7, Vector3(0, 0, 1), 0)
	var tip: Vector3 = tail[3]
	for i in 3:   # (its end come unlaid)
		var a := TAU * i / 3.0 + 0.3
		var o := Vector3(cos(a), 0.0, sin(a))
		rope(st, [tip + o * 0.003 + Vector3(0, 0.006, 0), tip + o * 0.008 + Vector3(0, -0.012, 0), tip + o * (0.012 + 0.004 * (i % 2)) + Vector3(0, -0.026 - 0.005 * (i % 3), 0)], 0.0034, ROPE.lightened(0.12), 3, 0.1 * i, Vector3.RIGHT, 0)
	# the loop: down, through the eye, and up
	var loop := []
	for e: Array in [[0.016, -half - 0.002], [0.0125, -0.095], [0.0098, -0.125], [0.0125, -drop + 0.03], [0.011, -drop + 0.008], [0.0, -drop - 0.004],
			[-0.011, -drop + 0.008], [-0.0125, -drop + 0.03], [-0.0098, -0.125], [-0.0125, -0.095], [-0.016, -half - 0.002]]:
		loop.append(hang + Vector3(float(e[0]), float(e[1]), 0.0))
	rope(st, loop, 0.0078, ROPE, 5, 0.4, Vector3(0, 0, 1), 0)
	var whip := []
	for i in 4 * 6 + 1:
		var a := TAU * i / 6.0
		whip.append(hang + Vector3(cos(a) * 0.0205, -0.1 - 0.0092 * i / 6.0, sin(a) * 0.0135))
	rope(st, whip, 0.005, ROPE.lightened(0.05), 5, 0.9, Vector3.UP, 0, func(p: Vector3) -> Vector3: return Vector3(p.x - hang.x, 0.0, p.z - hang.z))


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
# tie: the white kitchen bag, gathered on a red drawstring, instead of the knot. plain: fewer corners in the knot (the pile).
static func bag(st: SurfaceTool, xf: Transform3D, col: Color, seed: int, lat := 34, lon := 60, tie := false, plain_knot := false) -> void:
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
	if tie:
		prof = [[0.0, 0.25], [0.03, 0.287], [0.1, 0.308], [0.24, 0.32], [0.4, 0.312], [0.52, 0.27], [0.61, 0.205], [0.69, 0.142], [0.75, 0.1], [0.78, 0.084], [0.8, 0.078]]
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
	if tie:
		_drawstring(st, xf, top, col, sd)
		return
	_quiet(st, xf, func(t: SurfaceTool) -> void:
		# the knot: the neck's plastic taken once round itself, over and under
		var ring := []
		var radii := []
		var steps := 8 if plain_knot else 12
		for i in steps + 1:
			var a := TAU * i / steps + 0.6
			ring.append(top + Vector3(cos(a) * 0.037, 0.012 + 0.017 * sin(a + 0.8), sin(a) * 0.034))
			radii.append(Vector2(0.026 + 0.005 * sin(i * 2.1), 0.029 + 0.004 * cos(i * 1.7)))
		FK.sweep(t, ring, radii, plain, 6 if plain_knot else 8, sd, Vector3.UP, false))
	_quiet(st, xf * Transform3D(Basis(), top + Vector3(0.0, 0.016, 0.0)), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(0.042, 0.04, 0.042), plain, 4 if plain_knot else 6, 7 if plain_knot else 10, 0.4, func(d: Vector3) -> float: return 0.16 * sin(d.x * 5.0 + d.y * 4.0 + ph) * cos(d.z * 6.0)))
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
			return xf * (top + o * out + w * (v * wide + twist * u * u * 0.09) + Vector3(0.0, lift + cup + ruf, 0.0)), 6 if plain_knot else 9, 4 if plain_knot else 8, 0.0016, plain, 0.3 + a * 0.1, Vector2(0.1 * a, 0.2))
	for i in (3 if plain_knot else 5):   # the tuft
		var a := ph + i * TAU / (3.0 if plain_knot else 5.0)
		var o := Vector3(cos(a), 0.0, sin(a))
		var w := Vector3(-sin(a), 0.0, cos(a))
		var tall := 0.115 + 0.03 * sin(i * 2.7)
		_flap(st, func(u: float, v: float) -> Vector3:
			var fan := (0.012 + 0.036 * u) * v
			return xf * (top + Vector3(0, 0.02 + tall * u - 0.012 * v * v * u, 0) + o * (0.008 + 0.03 * u * u + 0.007 * sin(v * 6.0 + i) * u) + w * fan), 3 if plain_knot else 5, 3 if plain_knot else 6, 0.0013, plain, 0.5 + 0.09 * i, Vector2(0.2 * i, 0.4))


# The white bag's mouth: a ruffled hem standing open, the red tape through it, drawn up on each side and knotted over the top.
static func _drawstring(st: SurfaceTool, xf: Transform3D, top: Vector3, col: Color, sd: float) -> void:
	var c := col.lightened(0.25)
	c.a = 0.2
	var deep := col.darkened(0.35)
	deep.a = 0.1
	var g := []
	for e: Array in [[0.077, -0.004, 0.06, c], [0.09, 0.02, 0.09, c], [0.114, 0.047, 0.15, c], [0.137, 0.076, 0.2, c], [0.14, 0.081, 0.2, c], [0.135, 0.079, 0.2, c],
			[0.108, 0.046, 0.15, col], [0.08, 0.02, 0.1, col.darkened(0.12)], [0.045, 0.004, 0.05, deep], [0.001, 0.0, 0.0, deep]]:
		var row := []
		for j in 67:
			var a := TAU * (j % 66) / 66.0
			var ruf := sin(a * 11.0 + 0.7 * sin(a * 2.0)) + 0.35 * sin(a * 23.0 + 1.0)
			var r := float(e[0]) * (1.0 + float(e[2]) * ruf)
			row.append([xf * (top + Vector3(cos(a) * r, float(e[1]) * (1.0 + 0.16 * sin(a * 3.0 + 1.0) + 0.1 * sin(a * 7.0)), sin(a) * r)), e[3], Vector2(j / 66.0, 0.86 + float(e[1]))])
		g.append(row)
	FK.grp(st, sd)
	_grid(st, g, true)
	var red := Color(0.72, 0.05, 0.045, 0.3)
	_quiet(st, xf, func(t: SurfaceTool) -> void:
		var hem := []
		for i in 25:
			var a := TAU * i / 24.0
			hem.append(top + Vector3(cos(a) * 0.084, 0.004 + 0.003 * sin(a * 5.0), sin(a) * 0.084))
		FK.sweep(t, hem, _same(25, Vector2(0.0055, 0.0125)), red, 6, 0.2, Vector3.RIGHT, false)
		var knot := top + Vector3(0.004, 0.205, 0.004)
		for s: float in [-1.0, 1.0]:
			for q: float in [-1.0, 1.0]:   # (the tape is a loop: it comes up double)
				var tape := []
				for p: Vector3 in [Vector3(0.072, 0.0, 0.036 * q), Vector3(0.106, 0.045, 0.034 * q), Vector3(0.112, 0.092, 0.024 * q), Vector3(0.084, 0.144, 0.013 * q), Vector3(0.042, 0.183, 0.007 * q), Vector3(0.0, 0.205, 0.003 * q)]:
					tape.append(top + Vector3(p.x * s * (1.0 + 0.1 * q * s), p.y, p.z))
				FK.sweep(t, tape, [Vector2(0.013, 0.003), Vector2(0.0145, 0.003), Vector2(0.0145, 0.003), Vector2(0.013, 0.003), Vector2(0.011, 0.0035), Vector2(0.007, 0.004)], red.darkened(0.08 if q < 0.0 else 0.0), 6, 0.3 + 0.1 * q, Vector3(0, 0, 1))
			var tail := []
			for p: Vector3 in [Vector3(0.0, 0.0, 0.0), Vector3(0.022, 0.028, 0.006), Vector3(0.05, 0.046, 0.013), Vector3(0.076, 0.044, 0.02), Vector3(0.094, 0.022, 0.03)]:
				tail.append(knot + Vector3(p.x * s, p.y * (1.0 if s > 0.0 else 0.8), p.z * s))
			FK.sweep(t, tail, [Vector2(0.006, 0.004), Vector2(0.011, 0.003), Vector2(0.014, 0.0028), Vector2(0.0145, 0.0028), Vector2(0.015, 0.0025)], red.lightened(0.05), 6, 0.5, Vector3(0, 0, 1))
		FK.into(t, Transform3D(Basis(Vector3.BACK, 0.3), knot), func(u: SurfaceTool) -> void:
			FK.egg(u, Vector3(0.021, 0.0165, 0.0165), red.darkened(0.06), 6, 10, 0.6, func(d: Vector3) -> float: return 0.12 * sin(d.x * 7.0 + d.y * 5.0))))


# The heap of seven bin bags, where the old heap had them. Corners buried in another bag are left out: nobody can see them.
static func bag_pile(col: Color) -> ArrayMesh:
	var bags := [   # [where its bottom's middle is, how big, how it is turned]
		[Vector3(-0.36, 0.0, -0.22), 0.88, Basis(Vector3.BACK, 0.15) * Basis(Vector3.UP, 0.4)],
		[Vector3(0.38, 0.0, -0.2), 0.94, Basis(Vector3.BACK, -0.12) * Basis(Vector3.UP, 2.0)],
		[Vector3(0.24, 0.27, 0.28), 0.8, Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, 1.4)],
		[Vector3(0.5, 0.0, 0.3), 0.76, Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, 4.1)],
		[Vector3(-0.5, 0.0, 0.26), 0.66, Basis(Vector3.BACK, 0.35) * Basis(Vector3.UP, 1.3)],
		[Vector3(-0.02, 0.38, -0.08), 0.76, Basis(Vector3.RIGHT, -0.25) * Basis(Vector3.BACK, 0.2) * Basis(Vector3.UP, 1.1)],
		[Vector3(0.15, 0.62, 0.0), 0.64, Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, -1.2)],
	]
	var st := FK.begin()
	var inv := []
	for i in bags.size():
		var b: Array = bags[i]
		var xf := Transform3D((b[2] as Basis).scaled(Vector3.ONE * float(b[1])), b[0])
		inv.append(xf.affine_inverse())
		bag(st, xf, col.lightened(0.012 * (i % 4)), 510 + i * 37, 20, 34, false, true)
	return _cut_away(CP._end(st, true), func(p: Vector3) -> bool:
		if p.y < -0.06:
			return true
		for t: Transform3D in inv:
			var q := t * p
			var r := 0.265 if q.y < 0.42 else lerpf(0.265, 0.12, (q.y - 0.42) / 0.16)
			if q.y > 0.05 and q.y < 0.58 and q.x * q.x + q.z * q.z < r * r:
				return true
		return false)


# mesh without the triangles whose three corners are all hidden.
static func _cut_away(mesh: ArrayMesh, hidden: Callable) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var gone := PackedByteArray()
		for p in v:
			gone.append(1 if hidden.call(p) else 0)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var keep := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			if gone[idx[i]] + gone[idx[i + 1]] + gone[idx[i + 2]] < 3:
				keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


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
	var cols := [0.0, 0.03, 0.075, 0.14, 0.22, 0.31, 0.405, 0.5, 0.595, 0.69, 0.78, 0.86, 0.925, 0.97, 1.0]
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


# ---------------------------------------------------------------- the cheese grater
# Four sides of sheet steel, really punched: big scales on the front, holes on the right, a nutmeg side on the left, three slicers on the
# back. (The old one painted its holes, and drew each side's outside and inside in one smoothing group: their normals canceled
# out, and half of every side took the pattern of the side across from it.)

# One cell of a punched sheet: x0..x1, y0..y1 with a hole at its middle (+ off), half sizes hole, both faces and the hole's edge between them.
# at.call(x, y, out) -> its place. sq: 1 an ellipse, under 1 squarer.
static func _cell(st: SurfaceTool, at: Callable, x0: float, x1: float, y0: float, y1: float, off: Vector2, hole: Vector2, n: int, sq: float, col: Color, seed: float) -> void:
	var c := Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5)
	var half := Vector2((x1 - x0) * 0.5, (y1 - y0) * 0.5)
	var rim := []
	var cut := []
	var m := n / 4
	for j in n:
		var side := j / m
		var f := float(j % m) / m * 2.0 - 1.0
		var q: Vector2 = [Vector2(1.0, f), Vector2(-f, 1.0), Vector2(-1.0, -f), Vector2(f, -1.0)][side]
		rim.append(c + q * half)
		var a := atan2(q.y, q.x)
		cut.append(c + off + Vector2(hole.x * signf(cos(a)) * pow(absf(cos(a)), sq), hole.y * signf(sin(a)) * pow(absf(sin(a)), sq)))
	var inner := col.darkened(0.3)
	var edge := Color(0.9, 0.92, 0.94, 1.0)
	var pt := func(p: Vector2, o: float, k: Color) -> Array: return [at.call(p.x, p.y, o), k, Vector2(p.y, p.x)]
	var out: Vector3 = (at.call(c.x, c.y, 1.0) as Vector3) - at.call(c.x, c.y, 0.0)
	var turn := func(p: Vector2, q: Vector2, r: Vector2) -> float: return (q - p).cross(r - p)
	for j in n:
		var i := (j + 1) % n
		var four := [rim[j], rim[i], cut[i], cut[j]]
		if minf(turn.call(four[0], four[1], four[2]), turn.call(four[0], four[2], four[3])) < minf(turn.call(four[1], four[2], four[3]), turn.call(four[1], four[3], four[0])):
			four = [rim[i], cut[i], cut[j], rim[j]]   # (split the other way: this way the metal would fold over itself beside an off-center hole)
		for o: float in [0.0, -0.0025]:
			var k := col if o == 0.0 else inner
			FK.grp(st, seed)
			FK.quad(st, pt.call(four[0], o, k), pt.call(four[1], o, k), pt.call(four[2], o, k), pt.call(four[3], o, k), out if o == 0.0 else -out)
		FK.grp(st, seed)
		var mid: Vector2 = ((cut[j] as Vector2) + cut[i]) * 0.5
		var inw: Vector3 = (at.call(c.x + off.x, c.y + off.y, 0.0) as Vector3) - at.call(mid.x, mid.y, 0.0)
		FK.quad(st, pt.call(cut[j], 0.0, edge), pt.call(cut[i], 0.0, edge), pt.call(cut[i], -0.0025, edge), pt.call(cut[j], -0.0025, edge), inw)


# The lip the punch raised over a hole's lower half: a little hood, its cutting edge standing `tall` off the sheet. steps round
# it. thick: its edge has the metal's thickness to it (for the big ones).
static func _lip(st: SurfaceTool, at: Callable, c: Vector2, hole: Vector2, sq: float, tall: float, steps: int, col: Color, seed: float, thick := false) -> void:
	var edge := Color(0.95, 0.97, 1.0, 1.0)
	var tops := []
	for face in 2:   # its back, and the hollow under it
		var g := []
		for e: Array in [[1.75, 0.0], [1.3, 0.62], [0.5, 1.0]]:
			var row := []
			for j in steps + 1:
				var a := PI + PI * j / steps
				var s := sin(PI * j / steps)
				var p := c + Vector2(hole.x * lerpf(1.0, 1.12, float(e[0]) - 0.5) * signf(cos(a)) * pow(absf(cos(a)), sq), -hole.y * float(e[0]) * pow(s, sq) + hole.y * 0.05)
				var o := tall * float(e[1]) * pow(s, 0.6) + ((0.0006 if face == 0 else -0.001) if thick else (0.0 if float(e[0]) < 1.0 else (0.0004 if face == 0 else -0.0004)))   # (the two meet in the cutting edge)
				row.append([at.call(p.x, p.y, o), (edge if float(e[0]) < 1.0 else col) if face == 0 else Color(0.36, 0.37, 0.39, 0.3), Vector2(p.y, p.x)])
			g.append(row)
		FK.grp(st, seed)
		_grid(st, g, face == 1)
		tops.append(g[-1])
	if thick:   # (the metal's own edge)
		var up: Vector3 = (at.call(c.x, c.y + 0.01, 0.0) as Vector3) - at.call(c.x, c.y, 0.0)
		FK.grp(st, seed)
		for j in steps:
			FK.quad(st, tops[0][j], tops[0][j + 1], [tops[1][j + 1][0], edge, tops[1][j + 1][2]], [tops[1][j][0], edge, tops[1][j][2]], up)


static func grater(k: Dictionary) -> void:
	var st := FK.s(k, "Grater:x_steel")
	var b0 := Vector2(0.151, 0.111)
	var b1 := Vector2(0.121, 0.086)
	var y0 := 0.02
	var h := 0.6
	var rc := 0.017
	var steel := Color(0.8, 0.82, 0.84, 0.0)
	for side in 4:   # 0 the front (+z), 1 the right (+x), 2 the back, 3 the left
		var bas := Basis(Vector3.UP, side * PI * 0.5)
		var wide := func(y: float) -> float: return lerpf(b0.x if side % 2 == 0 else b0.y, b1.x if side % 2 == 0 else b1.y, y / h) - rc
		var deep := func(y: float) -> float: return lerpf(b0.y if side % 2 == 0 else b0.x, b1.y if side % 2 == 0 else b1.x, y / h)
		# (x -1..1 across the flat, y metres up it, out metres off it)
		var at := func(x: float, y: float, o: float) -> Vector3: return bas * Vector3(x * float(wide.call(y)), y0 + y, float(deep.call(y)) + o)
		var seed := 0.13 + side * 0.21
		var lo := 0.045
		var hi := 0.565
		var span := 0.9
		# the flat round what is punched
		for e: Array in [[-1.0, 1.0, 0.0, lo], [-1.0, 1.0, hi, h], [-1.0, -span, lo, hi], [span, 1.0, lo, hi]]:
			for o: float in [0.0, -0.0025]:
				FK.grp(st, seed)
				var c := steel if o == 0.0 else steel.darkened(0.3)
				FK.quad(st, [at.call(e[0], e[2], o), c, Vector2(e[2], e[0])], [at.call(e[1], e[2], o), c, Vector2(e[2], e[1])], [at.call(e[1], e[3], o), c, Vector2(e[3], e[1])], [at.call(e[0], e[3], o), c, Vector2(e[3], e[0])], bas * Vector3(0, 0, 1.0 if o == 0.0 else -1.0))
		# the fold to the next side
		for o: float in [0.0, -0.0025]:
			var g := []
			for y: float in [0.0, h]:
				var row := []
				for j in 5:
					var a := PI * 0.5 * j / 4.0
					var mid := bas * Vector3(float(wide.call(y)), y0 + y, float(deep.call(y)) - rc)
					row.append([mid + bas * Vector3(sin(a), 0, cos(a)) * (rc + o), steel if o == 0.0 else steel.darkened(0.3), Vector2(y, 1.0 + 0.1 * a)])
				g.append(row)
			FK.grp(st, seed + 0.1)
			_grid(st, g, o != 0.0)
		# (hole sizes are in metres up it, but across it in shares of its half width)
		var nx: int = [5, 4, 1, 5][side]
		var ny: int = [9, 12, 3, 14][side]
		for r in ny:
			var ya := lerpf(lo, hi, float(r) / ny)
			var yb := lerpf(lo, hi, float(r + 1) / ny)
			var half: float = wide.call((ya + yb) * 0.5)
			for c in nx:
				var xa := lerpf(-span, span, float(c) / nx)
				var xb := lerpf(-span, span, float(c + 1) / nx)
				var mid := Vector2((xa + xb) * 0.5, (ya + yb) * 0.5)
				var slip := (xb - xa) * (0.15 if r % 2 == 0 else -0.15)
				match side:
					0:
						var hole := Vector2(0.0145 / half, 0.0105)
						var room := (xb - xa) * 0.5 - hole.x - 0.022   # (the sides lean in: near the top a hole nearly fills its cell)
						slip = clampf(slip, -room, room)
						_cell(st, at, xa, xb, ya, yb, Vector2(slip, 0.004), hole, 8, 0.8, steel, seed)
						_lip(st, at, mid + Vector2(slip, 0.004), hole, 0.8, 0.0088, 6, steel, seed)
					1:
						var hole := Vector2(0.0078 / half, 0.0066)
						_cell(st, at, xa, xb, ya, yb, Vector2(slip, 0.002), hole, 8, 1.0, steel, seed)
						_lip(st, at, mid + Vector2(slip, 0.002), hole, 1.0, 0.0046, 4, steel, seed)
					2:
						var hole := Vector2(0.078 / half, 0.0125)
						_cell(st, at, xa, xb, ya, yb, Vector2(0.0, 0.01), hole, 16, 0.35, steel, seed)
						_lip(st, at, mid + Vector2(0.0, 0.01), hole, 0.35, 0.011, 12, steel, seed, true)
					3:   # (burst from inside: a ragged little crater)
						FK.grp(st, seed)
						FK.quad(st, [at.call(xa, ya, 0.0), steel, Vector2(ya, xa)], [at.call(xb, ya, 0.0), steel, Vector2(ya, xb)], [at.call(xb, yb, 0.0), steel, Vector2(yb, xb)], [at.call(xa, yb, 0.0), steel, Vector2(yb, xa)], bas * Vector3(0, 0, 1))
						if r == 0 and c == 0:
							FK.grp(st, seed)
							FK.quad(st, [at.call(-span, lo, -0.0025), steel.darkened(0.3), Vector2(lo, -span)], [at.call(span, lo, -0.0025), steel.darkened(0.3), Vector2(lo, span)], [at.call(span, hi, -0.0025), steel.darkened(0.3), Vector2(hi, span)], [at.call(-span, hi, -0.0025), steel.darkened(0.3), Vector2(hi, -span)], bas * Vector3(0, 0, -1))
						var ce := mid + Vector2(slip, 0.0)
						var g := [[], [], []]
						for j in 7:
							var a := TAU * (j % 6) / 6.0 + r
							var d := Vector2(cos(a) / half, sin(a))
							var p0 := ce + d * 0.0078
							var p1 := ce + d * 0.0036
							var p2 := ce + d * 0.0006
							g[0].append([at.call(p0.x, p0.y, 0.0003), steel, Vector2(p0.y, p0.x)])
							g[1].append([at.call(p1.x, p1.y, 0.0052 if j % 2 == 0 else 0.0034), Color(0.95, 0.97, 1.0, 1.0), Vector2(p1.y, p1.x)])
							g[2].append([at.call(p2.x, p2.y, 0.0006), Color(0.1, 0.1, 0.11, 0.0), Vector2(p2.y, p2.x)])
						FK.grp(st, seed)
						_grid(st, [g[0], g[1]])
						FK.grp(st, seed)
						_grid(st, [g[1], g[2]])
	# the rolled wire at its foot and its mouth
	for e: Array in [[b0, y0, 0.0085], [b1, y0 + h, 0.0075]]:
		var b: Vector2 = e[0]
		var pts := [Vector3(0, e[1], b.y)]
		for q in 4:
			for j in 5:
				var a := q * PI * 0.5 + PI * 0.5 * j / 4.0
				var sx := 1.0 if q < 2 else -1.0
				var sz := 1.0 if q == 0 or q == 3 else -1.0
				pts.append(Vector3(sx * (b.x - rc) + sin(a) * rc, e[1], sz * (b.y - rc) + cos(a) * rc))
		pts.append(pts[0])
		FK.sweep(st, pts, _same(pts.size(), e[2]), Color(0.86, 0.88, 0.9, 1.0), 8, 0.7, Vector3.UP, false)
	# the handle: a strap riveted to each side, and the grip bent over between them
	var top := y0 + h
	for s: float in [-1.0, 1.0]:
		block(st, Vector3(s * (b1.x + 0.0035), top - 0.012, 0.0), Vector3(0.004, 0.075, 0.034), 0.0014, Color(0.84, 0.86, 0.88, 0.5), 0.4, Basis(Vector3.BACK, s * 0.05))
		for y: float in [-0.033, -0.012]:
			FK.into(st, Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(s * (b1.x + 0.0055), top + y, 0.0)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.0062, -0.001, Color(0.9, 0.92, 0.94, 1.0)], [0.0058, 0.0016], [0.0035, 0.003], [0.0, 0.0034]], 8, 0.2))
	var grip := []
	var fat := []
	for i in 17:
		var a := PI * i / 16.0
		var c := cos(a)
		grip.append(Vector3(-signf(c) * pow(absf(c), 0.62) * (b1.x - 0.002), top + 0.012 + 0.092 * pow(sin(a), 0.7), 0.0))
		var m := smoothstep(0.1, 0.45, sin(a))
		fat.append(Vector2(lerpf(0.0155, 0.0205 + 0.0012 * cos(a * 14.0), m), lerpf(0.008, 0.0145, m)))
	FK.sweep(FK.s(k, "Rubber:x_plastic"), grip, fat, Color(0.075, 0.075, 0.085, 0.25), 12, 0.3, Vector3(0, 0, 1))
	# shreds of cheese round its foot (where the old ones lay), and a few still hanging in the scales
	var food := FK.s(k, "Food:x_cheese")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 16:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.16, 0.2)
		var at := Vector3(cos(a) * rr, 0.0045, sin(a) * rr * 0.75)
		var dir := Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)).normalized()
		var cr := Vector3(-dir.z, 0, dir.x)
		var bend := 0.5 + 0.9 * CP._h(i * 3.0)
		var pts := []
		for j in 7:
			var f := j / 6.0 * 2.0 - 1.0
			pts.append(at + dir * 0.027 * f + cr * 0.009 * bend * (1.0 - f * f) + Vector3(0, 0.011 * bend * (1.0 - f * f) * CP._h(i * 5.0) + 0.0045 * (0.5 + 0.5 * sin(f * 3.0 + i)), 0))
		FK.sweep(food, pts, [Vector2(0.0016, 0.0012), Vector2(0.0044, 0.0022), Vector2(0.0052, 0.0026), Vector2(0.0054, 0.0026), Vector2(0.005, 0.0026), Vector2(0.0042, 0.002), Vector2(0.0014, 0.001)], Color(0.98, 0.76, 0.3, 1.0).lightened(0.16 * CP._h(i * 1.7)), 5, 0.06 * i, Vector3.UP)
	for e: Vector2 in [Vector2(-0.05, 0.31), Vector2(0.032, 0.2), Vector2(0.071, 0.37), Vector2(-0.022, 0.13)]:
		var z := lerpf(b0.y, b1.y, e.y / h) + 0.004
		var pts := []
		for j in 6:
			var f := j / 5.0
			pts.append(Vector3(e.x + 0.004 * sin(f * 5.0 + e.x * 90.0), y0 + e.y + 0.006 - 0.034 * f, z + 0.013 * sin(f * 2.4) + 0.001))
		FK.sweep(food, pts, [0.0022, 0.0034, Vector2(0.004, 0.0022), Vector2(0.004, 0.0022), Vector2(0.0034, 0.0018), 0.001], Color(0.99, 0.8, 0.36, 1.0), 5, e.x + 0.3)


# ---------------------------------------------------------------- the flour sack
# A cotton sack lying on its back, full: plump, slumped, both ends sewn flat, puckers running in from the seams and folds from the
# corners, two corners tied in ears. The mill's print (sack.png) goes with the cloth.
const SACK_SHADER := """
shader_type spatial;
uniform sampler2D print_tex : source_color, filter_linear_mipmap_anisotropic;
varying vec3 lp;
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.11369, 0.13787)); p += dot(p, p.yzx + 19.19); return fract((p.x + p.y) * p.z); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h3(vec3(i, 1.0)), h3(vec3(i + vec2(1.0, 0.0), 1.0)), f.x), mix(h3(vec3(i + vec2(0.0, 1.0), 1.0)), h3(vec3(i + vec2(1.0, 1.0), 1.0)), f.x), f.y);
}
void vertex() { lp = VERTEX; }
void fragment() {
	// COLOR.r how open to the light, COLOR.g flour rubbed into it, UV2: metres along the cloth
	vec3 col = pow(texture(print_tex, UV).rgb, vec3(1.0 / 2.2));
	float w = length(fwidth(lp)) + 1e-6;
	vec2 q = UV2 * 620.0;
	float k = 1.0 - smoothstep(0.25, 0.9, 100.0 * w);
	float over = sin(q.x) * sin(q.y);
	float slub = n2(UV2 * vec2(420.0, 34.0)) * 0.5 + n2(UV2 * vec2(34.0, 420.0)) * 0.5;
	col *= 0.93 + 0.13 * (slub - 0.3) * (1.0 - smoothstep(0.25, 0.9, 200.0 * w)) + 0.05 * over * k;
	col *= mix(vec3(0.5, 0.45, 0.4), vec3(1.0), clamp(COLOR.r, 0.0, 1.0));
	col *= 0.95 + 0.08 * n2(UV2 * 14.0);
	float dust = smoothstep(0.35, 0.75, n2(UV2 * 30.0) * 0.6 + n2(UV2 * 90.0) * 0.4 + COLOR.g - 0.5) * COLOR.g;
	col = mix(col, vec3(0.985, 0.975, 0.95), dust * 0.75);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.96;
	SPECULAR = 0.12;
}
"""
static var _sack_mat: ShaderMaterial
static func sack_material() -> Material:
	if _sack_mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SACK_SHADER)
		_sack_mat = ShaderMaterial.new()
		_sack_mat.shader = sh
		_sack_mat.set_shader_parameter("print_tex", load("res://assets/textures/bakery/sack.png"))
	return _sack_mat


static var _noise := {}
static func _nz(p: Vector3, seed := 1, cells := false) -> float:   # (-1..1 about 1 bump a metre; cells: 0 at a patch's middle)
	var key := seed * 2 + (1 if cells else 0)
	if not _noise.has(key):
		var f := FastNoiseLite.new()
		f.seed = seed
		f.frequency = 1.0
		f.fractal_type = FastNoiseLite.FRACTAL_NONE
		f.noise_type = FastNoiseLite.TYPE_CELLULAR if cells else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
		_noise[key] = f
	return (_noise[key] as FastNoiseLite).get_noise_3dv(p) + (1.0 if cells else 0.0)


static func sack(k: Dictionary) -> void:
	var st := FK.begin()
	k["sack"] = st
	var nv := 58
	var na := 60
	var rows := []
	var fold := func(x: float, z: float) -> float:   # (how far the cloth stands off the plump shape, metres)
		var e := maxf(0.468 - absf(z), 0.0)
		var end := 1.0 if z > 0.0 else -1.0
		var f := 0.0066 * exp(-e / 0.075) * sin(x * 74.0 + 2.6 * sin(x * 13.0 + end) + end) + 0.0052 * exp(-e / 0.15) * sin(x * 39.0 + 1.4 * end)
		for sx: float in [-1.0, 1.0]:   # folds fanned out of the corners
			var d := Vector2(x - sx * 0.37, z - end * 0.47)
			var a := atan2(-d.y * end, -d.x * sx)
			f += 0.0125 * exp(-d.length() / 0.16) * smoothstep(0.02, 0.07, d.length()) * (1.0 - 2.4 * pow(absf(sin(a * 4.6 + sx + end)), 0.55) * 0.6)
		f -= 0.0048 * smoothstep(0.16, 0.31, absf(x)) * smoothstep(0.35, 0.75, _nz(Vector3(z * 9.0, signf(x) * 4.0, x * 2.0), 5) + 0.45)   # creases round its sides
		for b: Array in [[Vector2(-0.12, 0.12), 0.5, 0.2], [Vector2(0.14, -0.17), -0.72, 0.17], [Vector2(0.05, 0.31), 0.18, 0.2]]:   # a few long buckles
			var d := Vector2(x, z) - (b[0] as Vector2)
			d = d.rotated(-float(b[1]))
			d.y += 0.03 * sin(d.x * 11.0)
			f += (0.0045 * exp(-pow((absf(d.y) - 0.024) / 0.016, 2.0)) - 0.0068 * exp(-pow(d.y / 0.011, 2.0))) * exp(-pow(d.x / float(b[2]), 4.0))
		return f + 0.0085 * _nz(Vector3(x * 4.2, 0.0, z * 4.2), 9) + 0.0025 * _nz(Vector3(x * 13.0, 3.0, z * 13.0), 11)
	for i in nv + 1:
		var v := lerpf(-1.0, 1.0, float(i) / nv)
		v = signf(v) * pow(absf(v), 0.86)
		var av := absf(v)
		var flat := smoothstep(0.7, 0.955, av)
		var half := lerpf(0.327, 0.372, flat) * (1.0 + 0.008 * sin(v * 5.0))
		var hh := 0.0665 * pow(maxf(0.0, 1.0 - pow(minf(av / 0.955, 1.0), 4.2)), 0.55) + 0.0035
		var yc := lerpf(0.066, 0.014, flat) if hh > 0.004 else 0.014
		yc = maxf(hh * 0.93, 0.008) + 0.004 * flat
		var ring := []
		for j in na + 1:
			var a := TAU * (j % na) / na
			var x := half * signf(cos(a)) * pow(absf(cos(a)), 0.66) if absf(cos(a)) > 1e-5 else 0.0
			var y := yc + hh * signf(sin(a)) * pow(absf(sin(a)), 0.72 if sin(a) > 0.0 else 0.5)
			ring.append(Vector3(x, y, v * 0.492 - signf(v) * 0.022 * flat * (1.0 - pow(absf(x) / 0.372, 2.0))))
		# how far round it is from its top, in shares of the way to its side: the print goes by that
		var arc := [0.0]
		for j in range(na / 4 - 1, -1, -1):
			arc.append(float(arc[-1]) + (ring[j] as Vector3).distance_to(ring[j + 1]))
		var row := []
		for j in na + 1:
			var p: Vector3 = ring[j]
			var q := j if j <= na / 4 else na / 2 - j   # (steps up from the right side; the left one is its mirror)
			var s := signf(cos(TAU * (j % na) / na)) if j != na / 4 else 0.0
			var share := 1.0
			var on_top := j <= na / 2
			if on_top:
				var from := absi(na / 4 - j)
				share = float(arc[from]) / float(arc[-1])
			var up := clampf(sin(TAU * (j % na) / na) * 1.5 + 0.35, 0.0, 1.0)
			var f: float = fold.call(p.x, p.z) * up * (1.0 if av < 0.955 else 0.45)
			var out := Vector3(p.x * 0.6 * smoothstep(0.2, 0.33, absf(p.x)), 0.35, 0.0).normalized()
			p += out * f
			p.y = clampf(p.y, 0.004, 0.156)
			var open := clampf(0.86 + f * 34.0, 0.25, 1.0) * lerpf(0.72, 1.0, smoothstep(0.0, 0.07, p.y))
			var dust := clampf(0.35 * flat + 0.5 * smoothstep(0.3, 1.0, _nz(Vector3(p.x * 5.0, 8.0, p.z * 5.0), 3) + 0.3), 0.0, 0.8)
			var u := 0.5 + s * 0.463 * share if on_top else (0.996 if cos(TAU * (j % na) / na) > 0.0 else 0.004)
			row.append([p, Color(open, dust, 0.0), Vector2(u, 0.5 + 0.463 * (p.z / 0.482))])
		rows.append(row)
	_print_grid(st, rows)
	# each end sewn: a hem of the cloth turned over, chain stitched in red
	var cl := FK.s(k, "Cloth:x_cloth")
	var cloth := Color(0.93, 0.9, 0.83, 1.0)
	for end: float in [-1.0, 1.0]:
		var thread := []
		var hem := []
		for i in 25:
			var x := lerpf(-0.362, 0.362, i / 24.0)
			var z := end * (0.483 - 0.022 * (1.0 - pow(absf(x) / 0.372, 2.0)))
			var y := 0.013 + 0.0032 * sin(x * 74.0 + 2.6 * sin(x * 13.0 + end) + end)
			hem.append(Vector3(x, y, z))
			thread.append(Vector3(x, y + 0.0098, z - end * 0.001))
		_into_uv(cl, Transform3D(), func(t: SurfaceTool) -> void: FK.sweep(t, hem, _same(25, Vector2(0.0095, 0.0145)), cloth, 8, 0.3, Vector3.UP), Vector2(0.07, 0.72))
		for i in 34:   # (a stitch, a gap)
			var f := (i + 0.5) / 34.0 * 24.0
			var a: Vector3 = (thread[int(f)] as Vector3).lerp(thread[mini(int(f) + 1, 24)], f - int(f))
			block(cl, a, Vector3(0.0125, 0.0034, 0.0034), 0.0011, Color(0.7, 0.16, 0.13, 0.0), 0.5, Basis(Vector3.UP, 0.35 * end))
	for sx: float in [-1.0, 1.0]:   # the ears: a corner gathered in the hand and tied
		var dir := Vector3(sx * 0.8, 0.06, 0.6).normalized()
		var from := Vector3(sx * 0.348, 0.016, 0.462)
		var side := dir.cross(Vector3.UP).normalized()
		var path := []
		var rad := []
		for e: Array in [[-0.012, 0.03, 0.013], [0.008, 0.02, 0.012], [0.02, 0.0125, 0.0105], [0.03, 0.0185, 0.0125], [0.044, 0.026, 0.0135], [0.055, 0.022, 0.011], [0.062, 0.01, 0.006]]:
			path.append(from + dir * float(e[0]) + Vector3(0, 0.002, 0))
			rad.append(Vector2(e[1], e[2]))
		_into_uv(cl, Transform3D(), func(t: SurfaceTool) -> void: FK.sweep(t, path, rad, cloth, 14, 0.6, side), Vector2(0.12, 0.09))
		var tie := []
		for i in 25:
			var a := TAU * i / 8.0
			tie.append(from + dir * (0.0165 + 0.0025 * i / 8.0) + side * cos(a) * 0.0145 + Vector3(0, 0.002 + sin(a) * 0.0125, 0))
		rope(FK.s(k, "Cloth2:x_rope"), tie, 0.0021, ROPE.darkened(0.1), 5, 0.4, dir)


# FK.into with the UVs made metres: size is how much cloth its 0..1 stands for.
static func _into_uv(dst: SurfaceTool, xf: Transform3D, make: Callable, size: Vector2) -> void:
	var tmp := FK.begin()
	make.call(tmp)
	var arr := tmp.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var g: Vector2 = arr[Mesh.ARRAY_TEX_UV2][i]
		dst.set_smooth_group(int(g.x))
		dst.set_uv2(g)
		dst.set_uv((arr[Mesh.ARRAY_TEX_UV][i] as Vector2) * size)
		dst.set_color(arr[Mesh.ARRAY_COLOR][i])
		dst.add_vertex(xf * v[i])


# FK.sweep into dst with its uv in metres, along it and then round it, as wood and straw want them.
static func _along_uv(dst: SurfaceTool, pts: Array, radii: Array, col, n: int, seed: float, side := Vector3.RIGHT, caps := true) -> void:
	var tmp := FK.begin()
	FK.sweep(tmp, pts, radii, col, n, seed, side, caps)
	var long := 0.0
	for i in pts.size() - 1:
		long += (pts[i] as Vector3).distance_to(pts[i + 1])
	var r: Vector2 = radii[0] if radii[0] is Vector2 else Vector2(radii[0], radii[0])
	var round := PI * (r.x + r.y)
	var arr := tmp.commit_to_arrays()
	for i in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		var g: Vector2 = arr[Mesh.ARRAY_TEX_UV2][i]
		var uv: Vector2 = arr[Mesh.ARRAY_TEX_UV][i]
		dst.set_smooth_group(int(g.x))
		dst.set_uv2(g)
		dst.set_uv(Vector2(uv.y * long, uv.x * round))
		dst.set_color(arr[Mesh.ARRAY_COLOR][i])
		dst.add_vertex(arr[Mesh.ARRAY_VERTEX][i])


# _grid for a printed sheet: uv the print's, uv2 metres over the cloth (all one smooth surface).
static func _print_grid(st: SurfaceTool, g: Array) -> void:
	st.set_smooth_group(1)
	for i in g.size() - 1:
		for j in (g[i] as Array).size() - 1:
			for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var e: Array = g[q[0]][q[1]]
				st.set_color(e[1])
				st.set_uv(e[2])
				st.set_uv2(Vector2((e[2] as Vector2).x * 0.8, (e[2] as Vector2).y))
				st.add_vertex(e[0])


# ---------------------------------------------------------------- the baguette in its paper
# The loaf ("Bread": it slides out on E): long, pointed, slashed on the slant, every cut opened with one lip standing up scorched.
static func baguette(k: Dictionary) -> void:
	var st := FK.s(k, "Bread:s_loaf")
	k["@Bread:s_loaf"] = {"at": Transform3D()}
	var x0 := -0.5
	var x1 := 0.482
	var crust := Color(0.74, 0.47, 0.2)
	var top := Color(0.6, 0.34, 0.13)
	var burnt := Color(0.3, 0.145, 0.055)
	var crumb := Color(0.94, 0.8, 0.55)
	var torn := Color(0.86, 0.62, 0.32)
	var cuts := []
	for i in 7:
		cuts.append(0.413 - 0.121 * i)
	var slant := 0.36
	var girth := 0.066
	var xs := []
	for i in 6:
		xs.append(lerpf(x0, 0.03, i / 6.0))
	for i in 8:
		xs.append(lerpf(0.03, 0.15, i / 8.0))
	for i in 47:
		xs.append(lerpf(0.15, x1, 1.0 - pow(1.0 - i / 46.0, 1.12)))
	var g := []
	for x: float in xs:
		var q := (x - x0) / (x1 - x0) * 2.0 - 1.0
		var tp := pow(maxf(0.0, 1.0 - pow(absf(q), 3.4)), 0.62)
		tp = maxf(tp * (1.0 + 0.02 * sin(x * 31.0) + 0.014 * sin(x * 57.0 + 1.0)), 0.0)
		var size := girth * (0.35 + 0.65 * tp)
		var edge := size * (PI * 0.5 + 0.1)
		# the corners across the top follow the cuts, so that every lip is one clean line: [how far round, lift, crust, burnt, crumb]
		var cols := [[-edge, 0.0, 1.0, 0.0, 0.0]]
		for cut: float in cuts:
			var l := (x - cut) / cos(slant)
			var long := 0.084 if cut < 0.4 else 0.066
			var open := sqrt(maxf(0.0, 1.0 - pow(l / long, 2.0)))
			var wide := 0.0135 * open * (0.35 + 0.65 * tp)
			var wob := 1.0 + 0.16 * sin(x * 120.0 + cut * 50.0) + 0.1 * sin(x * 260.0)
			var mid := (x - cut) * tan(slant)
			for e: Array in [[-wide - 0.017, 0.0, 1.0, 0.0, 0.0], [-wide - 0.007, 0.0014, 1.0, 0.3, 0.0], [-wide - 0.0008, 0.0026, 0.62, 0.72, 0.0], [-wide * 0.72, -0.0052, 0.0, 0.0, 0.1], [-wide * 0.2, 0.0006 * wob, 0.0, 0.0, 0.9],
					[wide * 0.42, -0.002 * wob, 0.0, 0.0, 0.75], [wide * 0.86, -0.0062, 0.0, 0.1, 0.0], [wide * 0.9 + 0.0003, 0.0082 * wob, 0.5, 0.95, 0.0], [wide + 0.0036, 0.0092 * wob, 0.62, 1.0, 0.0], [wide + 0.0105, 0.0036, 1.0, 0.45, 0.0], [wide + 0.021, 0.0, 1.0, 0.0, 0.0]]:
				var w := mid + float(e[0]) / cos(slant)
				if w <= -edge or w >= edge or open <= 0.0:
					cols.append([clampf(w, -edge, edge), 0.0, 1.0, 0.0, 0.0])
				else:
					cols.append([w, float(e[1]) * open, lerpf(1.0, e[2], smoothstep(0.0, 0.3, open)), float(e[3]) * smoothstep(0.0, 0.4, open), e[4]])
		cols.append([edge, 0.0, 1.0, 0.0, 0.0])
		cols.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in range(1, 6):
			cols.append([lerpf(edge, TAU * size - edge, i / 5.0), 0.0, 1.0, 0.0, 0.0])
		var row := []
		for e: Array in cols:
			var a := PI * 0.5 - float(e[0]) / size
			var s := sin(a)
			var n := Vector3(0.0, s, cos(a))
			var p := Vector3(x, 0.047 + (0.072 * tp * s if s > 0.0 else -0.044 * tp * pow(-s, 0.55)), 0.0605 * tp * cos(a)) + n * float(e[1]) * minf(tp * 1.4, 1.0)
			p.y = maxf(p.y, 0.003)
			var crusty: float = e[2]
			var cc: Color = crust.lerp(top, smoothstep(0.1, 0.95, s) * 0.85).lerp(burnt, clampf(float(e[3]) * 0.9 + smoothstep(0.94, 1.0, absf(q)) * 0.6, 0.0, 1.0))
			if crusty < 0.4:
				cc = torn.lerp(crumb, float(e[4])).lerp(burnt, float(e[3]))
				cc.a = 0.0
			else:
				cc.a = (0.84 if s > -0.2 else 0.62) * lerpf(0.68, 1.0, smoothstep(0.62, 1.0, crusty)) if crusty > 0.6 else 0.3
			row.append([p, cc, Vector2(10.0 + x, e[0])])
		g.append(row)
	FK.grp(st, 0.37)
	_grid(st, g)
	# the paper: a flat bag wrapped round it, its long folds still in it, creased all over; pinked at its open end, turned over at the other
	var paper := FK.begin()
	k["sleeve"] = paper
	var nl := 36
	var na := 44
	var r := 0.078
	var pg := []
	for i in nl + 1:
		var f := float(i) / nl
		var shut := smoothstep(0.17, 0.0, f)
		var row := []
		for j in na + 1:
			var a := TAU * (j % na) / na
			var sq := 1.0 + 0.06 * pow(absf(sin(a * 2.0)), 3.0) * (1.0 - shut)   # (the bag's four long folds)
			var c := Vector3(f * 6.4, cos(a) * 1.15, sin(a) * 1.15)
			var cr := -0.0042 * smoothstep(0.26, 0.0, absf(_nz(c * 1.3, 21))) - 0.0026 * smoothstep(0.2, 0.0, absf(_nz(c * 2.9, 22))) + 0.0034 * _nz(c * 0.8, 23)
			cr -= 0.0035 * smoothstep(0.35, 0.05, f) * pow(absf(sin(a * 5.0 + f * 9.0)), 0.6)
			var flare := 0.004 * smoothstep(0.93, 1.0, f) * (1.0 + sin(a * 3.0 + 1.0))
			var ry := lerpf(0.0665, 0.0085, shut)
			var rz := lerpf(r, 0.079, shut)
			var x := lerpf(-0.545, 0.2, f)
			if i == nl:
				x += 0.003 * (1.0 if j % 2 == 0 else -1.0)
			var p := Vector3(x, lerpf(0.0675, 0.03, shut) + sin(a) * (ry * sq + (cr + flare) * (1.0 - 0.8 * shut)), cos(a) * (rz * sq + (cr + flare) * (1.0 - 0.6 * shut)))
			p.y = maxf(p.y, 0.0005)
			var shade := clampf(1.0 + cr * 30.0, 0.8, 1.04)
			row.append([p, Color(shade, shade, shade), Vector2(f * 0.93 + 0.06, 0.85 - float(j) / na)])
		pg.append(row)
	FK.grp(paper, 0.2)
	_grid(paper, pg)
	for sg: float in [1.0, -1.0]:   # the end, folded back over the top and pressed down
		FK.grp(paper, 0.2)
		var fg := []
		for e: Array in [[-0.518, 0.0425, 1.0], [-0.55, 0.0405, 1.0], [-0.576, 0.0345, 0.94], [-0.583, 0.0285, 0.88], [-0.576, 0.022, 0.9], [-0.55, 0.0195, 0.97]]:
			var row := []
			for j in 13:
				var z := lerpf(-0.0785, 0.0785, j / 12.0)
				var p := Vector3(float(e[0]) + 0.002 * sin(z * 60.0), float(e[1]) + 0.0016 * sin(z * 85.0 + float(e[0]) * 40.0) + (0.0006 if sg > 0.0 else -0.0006), z)
				row.append([p, Color.WHITE.darkened(1.0 - float(e[2])), Vector2(0.03 + 0.03 * j / 12.0, 0.4 + 0.02 * float(e[1]))])
			fg.append(row)
		_grid(paper, fg, sg < 0.0)


# ---------------------------------------------------------------- snow: the snowballs and the snowmen

# How far a packed ball's snow stands off the true ball in direction d, in shares of its radius: flats where hands patted it,
# the soft ridges left between them, and the band it took up on its last roll, with its ragged edge. deep: how flat the pats.
static var _pats := []
static func _packed(d: Vector3, seed: int, deep := 1.0) -> float:
	if _pats.is_empty():
		for i in 22:   # (spread evenly over a ball, then pushed about)
			var y := 1.0 - 2.0 * (i + 0.5) / 22.0
			var a := i * 2.39996
			var r := sqrt(1.0 - y * y)
			_pats.append([(Vector3(cos(a) * r, y, sin(a) * r) + Vector3(CP._h(i * 3.1) - 0.5, CP._h(i * 5.7) - 0.5, CP._h(i * 9.3) - 0.5) * 0.42).normalized(), lerpf(0.925, 0.985, CP._h(i * 7.9))])
	var bas := Basis(Vector3(0.3, 1.0, 0.2).normalized(), seed * 1.7)
	var e := bas * (d + 0.07 * Vector3(_nz(d * 2.1, 31), _nz(d * 2.1, 37), _nz(d * 2.1, 38)))
	var sum := 0.0
	for p: Array in _pats:   # (the nearest flat wins, melted a little into the next)
		var c := e.dot(p[0])
		if c > 0.35:
			sum += exp(-26.0 * (float(p[1]) / c - 0.9))
	var flat := 0.9 - log(maxf(sum, 0.001)) / 26.0
	var axis := Vector3(sin(seed * 2.1), 0.35, cos(seed * 2.1)).normalized()
	var band := absf(d.dot(axis) + 0.1 * _nz(d * 1.7, 35)) + 0.045 * _nz(d * 5.0, 36)
	return (clampf(flat, 0.88, 1.03) - 1.0) * deep + 0.012 * _nz(d * 1.1, 32 + seed) + 0.006 * _nz(d * 6.0, 33) + 0.02 * smoothstep(0.44, 0.38, band)


# Its colour there: a little blue where it lies low, white along the ridges.
static func _snow_tone(f: float) -> Color:
	return Color(0.8, 0.875, 0.97).lerp(Color.WHITE, smoothstep(-0.07, -0.014, f))


# A packed snowball standing on y = foot: its middle 0.82 of r over it, its underside flat. from, to: how far from its foot
# to its crown it can be seen (0..PI; the rest is inside its neighbours).
static func snow_ball(st: SurfaceTool, foot: Vector3, r: float, seed: int, lat: int, lon: int, from := 0.0, to := PI, deep := 1.0) -> void:
	var c := foot + Vector3(0, r * 0.82, 0)
	var under := from <= 0.0   # (a flat foot: one ring of corners is enough for it)
	FK.sheet(st, lat, lon, func(i: int, j: int) -> Array:
		var th := lerpf(from, to, float(i) / lat)
		if under:
			th = 0.0 if i == 0 else lerpf(0.5, to, float(i - 1) / (lat - 1))
		var a := TAU * (j % lon) / lon
		var d := Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th))
		var f := _packed(d, seed, deep)
		var p := d * r * (1.0 + f)
		p.y = maxf(p.y, -r * 0.82)
		return [c + p, _snow_tone(f), Vector2(float(j) / lon, float(i) / lat)], true, fposmod(seed * 0.17, 1.0))


# Snow pressed into a join, or drifted against a foot: from at.call(way, 0) to at.call(way, 1), both ends just under the snow
# they meet. It sags by `sag` between them, more or less by `rough`: here and there it goes under and none is seen.
static func _fillet(st: SurfaceTool, lon: int, at: Callable, sag: float, rough: float, seed: int) -> void:
	FK.sheet(st, 4, lon, func(i: int, j: int) -> Array:
		var a := TAU * (j % lon) / lon
		var o := Vector3(cos(a), 0, sin(a))
		var f := i / 4.0
		var much := rough * (_nz(o * 2.3 + Vector3(0, seed, 0), 61) + 0.6 * _nz(o * 6.0 + Vector3(0, f * 1.4, 0), 62)) - sag
		var p: Vector3 = (at.call(o, 0.0) as Vector3).lerp(at.call(o, 1.0), f)
		return [p + (o * 0.8 + Vector3(0, 0.45, 0)) * much * sin(PI * f), Color(0.9, 0.94, 0.99), Vector2(j / float(lon), f)], true, 0.4)


# A few crumbs of snow lying at `at`.
static func _crumb(st: SurfaceTool, at: Vector3, r: float, seed: int) -> void:
	FK.into(st, Transform3D(Basis(Vector3.UP, seed * 1.3), at), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(r, r * 0.72, r * 0.9), Color.WHITE, 4, 6, 0.3, func(d: Vector3) -> float: return 0.24 * _nz(d * 1.4 + Vector3(seed, 0, 0), 37)))


# A bare twig from a to b with a bend in it, and a bud or two.
static func _twig(st: SurfaceTool, pts: Array, r0: float, r1: float, seed: float, n := 7, col := Color(0.4, 0.29, 0.19)) -> void:
	var line := []
	var radii := []
	var m := (pts.size() - 1) * 3
	for i in m + 1:
		var f := float(i) / m
		var q := minf(f * (pts.size() - 1), pts.size() - 1.001)
		var a: Vector3 = pts[int(q)]
		var b: Vector3 = pts[int(q) + 1]
		var w := lerpf(r0, r1, f)
		line.append(a.lerp(b, q - int(q)) + Vector3(sin(i * 2.7 + seed * 9.0), cos(i * 1.9 + seed * 5.0), sin(i * 3.3 + seed)) * w * 0.35 * (1.0 if i > 0 and i < m else 0.0))
		radii.append(w * (1.0 + (0.28 if i % 3 == 0 and i > 0 and i < m else 0.0)))
	_along_uv(st, line, radii, col.lightened(0.08 * CP._h(seed * 7.0)), n, fposmod(seed, 1.0), Vector3(0, 0, 1))


static func snowball(root: Node3D, r: float, drift: bool) -> void:
	var key := "snow_%s_%s" % [r, drift]
	r *= 0.978   # (its pats and ridges stand a little off the ball: this keeps it the size it was)
	if not _posts.has(key):
		var k := {}
		var st := FK.s(k, "x_snow")
		var big := r > 0.3
		var seed := int(r * 20.0)
		snow_ball(st, Vector3.ZERO, r, seed, 36 if big else 26, 52 if big else 36)
		if drift:   # loose snow it pushed up in front of it, less behind
			FK.sheet(st, 8, 56, func(i: int, j: int) -> Array:
				var f := i / 8.0
				var a := TAU * (j % 56) / 56.0
				var o := Vector3(cos(a), 0, sin(a))
				var fore := 0.5 + 0.5 * cos(a - 1.0)
				var out := 0.93 + 0.07 * fore + 0.06 * _nz(o * 1.7, 41 + seed) + 0.07 * _nz(o * 4.5, 42)
				var rr := r * lerpf(out, 0.6, f)
				var tall := lerpf(0.1, 0.27, fore) * (1.0 + 0.45 * _nz(o * 2.6, 43))
				var y := r * (tall * pow(f, 1.35) + 0.035 * _nz(o * lerpf(7.0, 4.5, f) + Vector3(0, f * 3.0, 0), 44) * smoothstep(0.0, 0.3, f) + 0.018 * smoothstep(0.0, 0.12, f))
				return [Vector3(cos(a) * rr, maxf(y, 0.0) if i > 0 else 0.0, sin(a) * rr), Color(0.88, 0.93, 0.99).lerp(Color.WHITE, clampf(0.5 + 3.0 * y / r, 0.0, 1.0)), Vector2(j / 56.0, f)], true, 0.3)
			var rim := func(j: int) -> Vector3:   # (and its underside, from its edge in to the ball: Dec 26)
				var o := Vector3(cos(TAU * j / 56.0), 0, sin(TAU * j / 56.0))
				return o * r * (0.93 + 0.07 * (0.5 + 0.5 * cos(TAU * j / 56.0 - 1.0)) + 0.06 * _nz(o * 1.7, 41 + seed) + 0.07 * _nz(o * 4.5, 42))
			var under := Color(0.8, 0.87, 0.96)
			FK.grp(st, 0.3)
			for j in 56:
				var p0: Vector3 = rim.call(j)
				var p1: Vector3 = rim.call((j + 1) % 56)
				var q0 := (p0.normalized() * 0.62 + Vector3(0, 0.045, 0)) * r
				var q1 := (p1.normalized() * 0.62 + Vector3(0, 0.045, 0)) * r
				FK.quad(st, [p0, under, Vector2.ZERO], [p1, under, Vector2.ZERO], [q1, under, Vector2.ZERO], [q0, under, Vector2.ZERO], Vector3.DOWN)
		for i in 9:   # crumbs, on it and beside it (with no drift they stay on it: it rolls, and they went round with it. Dec 26)
			var a := i * 2.4 + r * 9.0
			var on := i % 3 == 0
			if not on and not drift:
				continue
			var d := Vector3(cos(a), -0.1 + 0.4 * CP._h(i * 3.0), sin(a)).normalized()
			var cr := r * (0.028 + 0.03 * CP._h(i * 7.0)) * (1.7 if drift and not on else 1.0)
			if on:
				_crumb(st, d * r * (1.0 + _packed(d, seed)) + Vector3(0, r * 0.82, 0), cr, i)
			else:
				var far := r * lerpf(0.76, 0.9, CP._h(i * 5.0))
				_crumb(st, Vector3(cos(a) * far, r * 0.07 + cr * 0.7, sin(a) * far), cr, i)
		# what it picked up as it rolled: a twig, two dead leaves, blades of grass
		var skin := func(a: float, y: float) -> Array:
			var d := Vector3(cos(a), y, sin(a)).normalized()
			return [d * r * (1.0 + _packed(d, seed)) + Vector3(0, r * 0.82, 0), d]
		var FF: GDScript = load("res://scripts/fine_ware.gd").FF
		var t0: Array = skin.call(0.75, 0.22)
		var t1: Array = skin.call(1.12, 0.42)
		var mid: Vector3 = ((t0[0] as Vector3) + t1[0]) * 0.5 + (t0[1] as Vector3) * r * 0.05
		_twig(FK.s(k, "s_timber:Twigs"), [(t0[0] as Vector3) - (t0[1] as Vector3) * r * 0.03, mid, (t1[0] as Vector3) + (t1[1] as Vector3) * r * 0.045], r * 0.017, r * 0.009, 0.3, 6)
		_twig(FK.s(k, "s_timber:Twigs"), [mid, mid + ((t1[1] as Vector3) + Vector3(0.2, -0.5, 0.3)) * r * 0.09], r * 0.01, r * 0.005, 0.7, 5)
		for e: Array in [[1.95, 0.42, Color(0.55, 0.34, 0.12, 0.1), 0.25, 0.3], [0.15, 0.02, Color(0.62, 0.27, 0.09, 0.1), 0.21, -0.5], [4.3, 0.25, Color(0.5, 0.36, 0.15, 0.1), 0.23, 0.9]]:
			var q: Array = skin.call(e[0], e[1])
			var side := (q[1] as Vector3).cross(Vector3(float(e[4]), 1.0, 0.2)).normalized()
			FF.leaf(k, (q[0] as Vector3) - side * r * 0.1 - (q[1] as Vector3) * r * 0.004, side + (q[1] as Vector3) * 0.24, q[1], r * float(e[3]), r * float(e[3]) * 0.58, e[2], 0.3, 0.3, r * 0.012, 6, 4, 0.2)
		for i in 10:   # (two tufts of grass, each from one root)
			var q: Array = skin.call(1.35 if i < 5 else 3.4, -0.2 if i < 5 else 0.05)
			var up := (Vector3.UP - (q[1] as Vector3) * (q[1] as Vector3).y).normalized().rotated(q[1], 0.42 * (i % 5) - 0.8 + (0.4 if i < 5 else -0.5))
			var long := r * lerpf(0.13, 0.22, CP._h(i * 5.0))
			FF.leaf(k, (q[0] as Vector3) - (q[1] as Vector3) * r * 0.012 + up * r * 0.008, up + (q[1] as Vector3) * lerpf(0.5, 1.0, CP._h(i * 3.0)), q[1], long, r * 0.028, Color(0.4, 0.5, 0.2, 0.05).lerp(Color(0.62, 0.56, 0.28, 0.05), CP._h(i * 7.0)), 0.9, 0.3, 0.0, 4, 2, 0.1 * i)
		_posts[key] = finish(k)
	put(root, _posts[key], (_posts[key] as Dictionary).keys())


# A lump of coal, its faces broken flat.
static func _coal(st: SurfaceTool, at: Vector3, out: Vector3, r: float, seed: int, col := Color(0.075, 0.075, 0.085, 0.75)) -> void:
	var up := Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT
	var z := out.normalized()
	var x := up.cross(z).normalized()
	var bas := Basis(x, z.cross(x), z)
	var g := []
	for i in 5:
		var th := PI * i / 4.0
		var row := []
		for j in 7:
			var a := TAU * (j % 6) / 6.0 + seed * 0.7 + i * 0.4
			var d := Vector3(cos(a) * sin(th), sin(a) * sin(th), -cos(th))
			row.append(at + bas * (d * Vector3(1.0, 1.0, 0.72) * r * (1.0 + 0.3 * _nz(d * 1.7 + Vector3(seed * 3.0, 0, 0), 51))))
		g.append(row)
	for i in 4:
		for j in 6:
			var quad: Array = [g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]]
			var mid: Vector3 = ((quad[0] as Vector3) + quad[1] + quad[2] + quad[3]) * 0.25 - at
			var c := col.lightened(0.1 * CP._h(i * 3.0 + j * 7.0 + seed))
			c.a = col.a
			FK.grp(st, 0.3)
			if i < 3:
				FK.tri(st, [quad[0], c, Vector2(0, 0)], [quad[1], c, Vector2(0, 0)], [quad[2], c, Vector2(0, 0)], mid)
			if i > 0:
				FK.tri(st, [quad[0], c, Vector2(0, 0)], [quad[2], c, Vector2(0, 0)], [quad[3], c, Vector2(0, 0)], mid)


# A flat vane (a feather, a wing's skin) through at.call(u, v): two faces, uv in metres along and across.
static func _vane(st: SurfaceTool, at: Callable, rows: int, cols: int, thick: float, col, seed: float, size: Vector2) -> void:
	var mid := []
	for i in rows + 1:
		var row := []
		for j in cols + 1:
			row.append(at.call(float(i) / rows, float(j) / cols * 2.0 - 1.0))
		mid.append(row)
	for sg: float in [1.0, -1.0]:
		var g := []
		for i in rows + 1:
			var row := []
			for j in cols + 1:
				var n: Vector3 = ((mid[mini(i + 1, rows)][j] as Vector3) - mid[maxi(i - 1, 0)][j]).cross((mid[i][mini(j + 1, cols)] as Vector3) - mid[i][maxi(j - 1, 0)])
				n = n.normalized() if n.length() > 1e-9 else Vector3.BACK
				var edge := 1.0 if j > 0 and j < cols and i < rows else 0.2
				var v := float(j) / cols * 2.0 - 1.0
				var c: Color = col.call(float(i) / rows, v) if col is Callable else col
				row.append([(mid[i][j] as Vector3) + n * thick * edge * sg, c, Vector2(size.x * i / rows + absf(v) * size.y * 0.9, size.y * v)])
			g.append(row)
		FK.grp(st, seed)
		_grid(st, g, sg > 0.0)   # (each sheet faces out, away from the other: Dec 27, they faced each other)


const SNOW_WOOL := {"": [Color(0.74, 0.09, 0.1), Color(0.95, 0.9, 0.8)], "angel": [Color(0.93, 0.72, 0.2), Color(0.98, 0.96, 0.91)], "demon": [Color(0.1, 0.09, 0.1), Color(0.68, 0.07, 0.06)]}


static func snowman(root: Node3D, variant: String) -> void:
	var key := "snowman_" + variant
	if not _posts.has(key):
		_posts[key] = finish(_snowman_made(variant))
	var solid: Array = (_posts[key] as Dictionary).keys()
	solid.erase("glow")
	var made: Dictionary = (_posts[key] as Dictionary).duplicate()
	made.erase("glow")
	put(root, made, solid)
	if (_posts[key] as Dictionary).has("glow"):
		var g := StandardMaterial3D.new()
		g.vertex_color_use_as_albedo = true
		g.vertex_color_is_srgb = true
		g.emission_enabled = true
		g.emission = Color(1.0, 0.24, 0.02) if variant == "demon" else Color(1.0, 0.85, 0.4)
		g.emission_energy_multiplier = 0.9 if variant == "demon" else 1.6
		var mi := MeshInstance3D.new()
		mi.name = "glow"
		mi.mesh = _posts[key]["glow"]
		mi.material_override = g
		root.add_child(mi)


# The three snowmen, everything where the first ones had it: snow, coal, carrot, scarf, stick arms; the plain one's hat and
# mittens, the angel's halo and wings, the demon's horns, wings and pitchfork.
static func _snowman_made(variant: String) -> Dictionary:
	var k := {}
	var angel := variant == "angel"
	var demon := variant == "demon"
	var snow := FK.s(k, "x_snow")
	snow_ball(snow, Vector3.ZERO, 0.4, 1, 22, 44, 0.0, PI - 0.5, 0.7)
	snow_ball(snow, Vector3(0, 0.6, 0), 0.29, 2, 18, 40, 0.78, PI - 0.52, 0.6)
	snow_ball(snow, Vector3(0, 1.02, 0), 0.21, 3, 20, 36, 0.8, PI if variant != "" else PI - 0.6, 0.5)
	var on := func(foot: float, r: float, seed: int, deep: float, o: Vector3, y: float) -> Vector3:   # (a ball's own skin, a hair under it)
		var d := Vector3(o.x, 0, o.z) * sqrt(maxf(1.0 - pow((y - foot - r * 0.82) / r, 2.0), 0.0)) + Vector3(0, (y - foot - r * 0.82) / r, 0)
		return Vector3(0, foot + r * 0.82, 0) + d * (r * (1.0 + _packed(d, seed, deep)) - 0.005)
	# (snow pressed into the join. It had drifted round his foot too: gone, Dec 26, a prop brings no ground along)
	_fillet(snow, 36, func(o: Vector3, f: float) -> Vector3:
		return on.call(0.0, 0.4, 1, 0.7, o, 0.632) if f < 0.5 else on.call(0.6, 0.29, 2, 0.6, o, 0.692), 0.021, 0.015, 3)
	var head := Vector3(0, 1.02 + 0.21 * 0.82, 0)
	var way := func(yaw: float, pitch: float) -> Vector3: return Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var face := func(yaw: float, pitch: float, sink: float) -> Vector3:
		var d: Vector3 = way.call(yaw, pitch)
		return head + d * (0.21 * (1.0 + _packed(d, 3, 0.5)) + sink)
	var coal := FK.s(k, "x_plastic")
	for s: float in [-1.0, 1.0]:
		var d: Vector3 = way.call(s * 0.32, 0.22)
		if demon:   # (embers in a socket of cinders, twigs for angry brows)
			for i in 7:
				var a := TAU * i / 7.0
				var sd := d.cross(Vector3.UP).normalized()
				_coal(coal, (face.call(s * 0.32, 0.22, -0.001) as Vector3) + (sd * cos(a) + sd.cross(d) * sin(a)) * 0.029, d, 0.0105, i + 3)
			_coal(FK.s(k, "glow"), face.call(s * 0.32, 0.22, 0.0), d, 0.026, 2 if s > 0.0 else 5, Color(1.0, 0.27, 0.03, 1.0))
			_twig(FK.s(k, "s_timber:Twigs"), [face.call(s * 0.1, 0.27, 0.006), face.call(s * 0.3, 0.4, 0.014), face.call(s * 0.52, 0.56, 0.008)], 0.0125, 0.007, 0.3 + s * 0.1, 6, Color(0.17, 0.12, 0.09))
		else:
			_coal(coal, face.call(s * 0.32, 0.22, 0.004), d, 0.0275, 2 if s > 0.0 else 5)
	for i in 7:
		var a := lerpf(-0.55, 0.55, i / 6.0)
		var p := -0.17 - 0.125 * cos(a * 2.6) - (0.045 * float(i % 2) if demon else 0.0)
		_coal(coal, face.call(a, p, 0.001), way.call(a, p), 0.0155 + 0.003 * CP._h(i * 3.0), 10 + i)
	var mid_c := Vector3(0, 0.6 + 0.29 * 0.82, 0)
	for i in 3:
		var y := -0.13 + 0.11 * i
		var d := Vector3(0, y, sqrt(0.29 * 0.29 - y * y)).normalized()
		var at := mid_c + d * 0.29 * (1.0 + _packed(d, 2, 0.6))
		if angel:   # (gilt buttons, four holes sewn)
			FK.into(FK.s(k, "x_steel"), Transform3D(Basis(Vector3.RIGHT.cross(d).cross(d) * -1.0, d, Vector3.RIGHT.cross(d)).orthonormalized(), at), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.03, -0.006, Color(0.93, 0.7, 0.25, 1.0)], [0.031, 0.006], [0.026, 0.0095], [0.021, 0.006], [0.0, 0.005]], 18, 0.2))
			for q in 4:
				var o := (Vector3.RIGHT * (1.0 if q % 2 == 0 else -1.0) + Vector3.RIGHT.cross(d) * (1.0 if q < 2 else -1.0)) * 0.0055
				var dark := Color(0.12, 0.08, 0.03, 0.2)
				FK.grp(coal, 0.1)
				for w in 6:
					var rim := func(a: float) -> Vector3: return at + d * 0.0056 + o + (Vector3.RIGHT * cos(a) + Vector3.RIGHT.cross(d) * sin(a)) * 0.0028
					FK.tri(coal, [at + d * 0.0056 + o, dark, Vector2.ZERO], [rim.call(TAU * w / 6.0), dark, Vector2.ZERO], [rim.call(TAU * (w + 1) / 6.0), dark, Vector2.ZERO], d)
		else:
			_coal(coal, at + d * 0.003, d, 0.03, 20 + i)
	# the carrot
	var tip: Vector3 = head + (way.call(0.0, 0.03) as Vector3) * 0.42
	var base: Vector3 = head + (way.call(0.0, 0.03) as Vector3) * 0.17
	var nose := []
	var nr := []
	for i in 12:
		var f := i / 11.0
		nose.append(tip.lerp(base, f) + Vector3(0.006 * sin(f * 5.0), 0.012 * sin(f * PI) * (1.0 - f), 0))
		nr.append(0.0022 + 0.034 * pow(f, 0.72) * (1.0 + 0.05 * sin(i * 2.4)))
	FK.sweep(FK.s(k, "x_carrot"), nose, nr, Color(0.95, 0.44, 0.09), 14, 0.3)
	_scarf(k, variant, mid_c)
	_snow_arms(k, variant)
	if angel:
		var ring := []
		for i in 37:
			ring.append(head + Vector3(cos(TAU * i / 36.0) * 0.13, 0.3, sin(TAU * i / 36.0) * 0.13))
		FK.sweep(FK.s(k, "glow"), ring, _same(37, Vector2(0.018, 0.0165)), Color(1.0, 0.85, 0.35), 8, 0.0, Vector3.UP, false)
		for s: float in [-1.0, 1.0]:
			_snow_wing(k, mid_c + Vector3(s * 0.09, 0.11, -0.245), s)
	elif demon:
		for s: float in [-1.0, 1.0]:
			_snow_horn(k, face.call(s * 0.75, 0.75, -0.03), s)
			_bat_wing(k, mid_c + Vector3(s * 0.1, 0.12, -0.255), s)
		_pitchfork(k, Vector3(0.66, 1.05, 0.02))
	else:
		_top_hat(k, head + Vector3(0, 0.15, 0))
	return k


static func _scarf(k: Dictionary, variant: String, ball: Vector3) -> void:
	var st := FK.s(k, "s_knit")
	var wool: Array = SNOW_WOOL[variant]
	var neck := ball + Vector3(0, 0.25, 0)
	# stripes: 3 of one to 1 of the other, a crisp line between (two rings of corners a hair apart)
	var band := []
	var cols := []
	var fat := []
	for i in 12:
		var on := i % 2 == 0
		var a0 := TAU * (i / 2 + (0.0 if on else 0.68)) / 6.0
		var a1 := TAU * (i / 2 + (0.68 if on else 1.0)) / 6.0
		for q in (4 if on else 3):
			var a := lerpf(a0 + 0.002, a1 - 0.002, q / (3.0 if on else 2.0))
			var wide := 0.186 + 0.018 * maxf(sin(a), 0.0)   # (it hangs lower in front, and stands off the chest)
			band.append(neck + Vector3(cos(a) * wide, -0.012 + 0.004 * sin(a * 3.0 + 1.0) - 0.024 * sin(a), sin(a) * wide))
			cols.append(wool[0] if on else wool[1])
			fat.append(Vector2(0.047 + 0.003 * sin(a * 7.0), 0.031 + 0.0025 * sin(a * 11.0)))
	band.append(band[0] + Vector3(0, 0, -0.0004))
	cols.append(cols[0])
	fat.append(fat[0])
	_into_uv(st, Transform3D(), func(t: SurfaceTool) -> void: FK.sweep(t, band, fat, cols, 12, 0.2, Vector3.UP, false), Vector2(0.272, 1.15))
	var knot := Vector3(0.1, neck.y - 0.052, 0.216)
	_into_uv(st, Transform3D(Basis(Vector3.BACK, 0.3), knot), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(0.044, 0.042, 0.036), wool[0], 7, 11, 0.5, func(d: Vector3) -> float: return 0.07 * sin(d.x * 6.0 + d.y * 3.0)), Vector2(0.25, 0.12))
	var r := 0.309   # (the middle ball, its lumps, and a little)
	var phi0 := asin(clampf((knot.y + 0.03 - ball.y) / r, -1.0, 1.0))   # (from under the band)
	for tail: Array in [[0.065, 0.415, -0.035, 5], [0.145, 0.325, 0.06, 4]]:   # [x at the knot, how long, how far it splays, stripes]
		var line := []
		var tc := []
		var n: int = tail[3]
		for i in n:
			for q in 3:
				var f := (i + lerpf(0.004, 0.996, q / 2.0)) / n
				var x: float = tail[0] + float(tail[2]) * f
				var phi: float = phi0 - f * float(tail[1]) / r
				var reach := r * cos(maxf(phi, 0.0))
				line.append(Vector3(x, ball.y + r * sin(maxf(phi, 0.0)) + minf(phi, 0.0) * r, sqrt(maxf(reach * reach - x * x, 0.0001)) + 0.002 * sin(f * 9.0)))
				tc.append(wool[i % 2])
		_into_uv(st, Transform3D(), func(t: SurfaceTool) -> void: FK.sweep(t, line, _same(line.size(), Vector2(0.043, 0.0105)), tc, 10, 0.7, Vector3.RIGHT), Vector2(0.18, tail[1]))
		var end: Vector3 = line[-1]
		var down := (end - (line[-3] as Vector3)).normalized()
		var out := Vector3(end.x, 0.0, end.z).normalized()
		var across := out.cross(down).normalized()
		for i in 7:   # the fringe, each strand knotted on
			var p := end + across * (-0.036 + i * 0.012)
			var sway := across * 0.006 * sin(i * 2.3) + out * 0.004 * cos(i * 1.7)
			FK.sweep(st, [p - down * 0.004, p + down * 0.004, p + down * 0.011, p + down * (0.047 + 0.004 * sin(i * 3.0)) + sway], [0.0046, 0.006, 0.0036, 0.0027], (wool[1] as Color).darkened(0.05 * (i % 2)), 4, 0.1 * i, Vector3.RIGHT, false)


static func _snow_arms(k: Dictionary, variant: String) -> void:
	var st := FK.s(k, "s_timber:Twigs")
	for s: float in [-1.0, 1.0]:
		var hand := Vector3(s * 0.66, 1.05, 0.02)
		var el := Vector3(s * 0.48, 0.86, 0.04)
		_twig(st, [Vector3(s * 0.22, 0.715, 0.0), Vector3(s * 0.37, 0.76, 0.015), el, Vector3(s * 0.565, 0.965, 0.022), hand], 0.0205, 0.0115, 0.5 + s * 0.2, 8)
		_twig(st, [el, el + Vector3(s * 0.035, -0.035, 0.012), el + Vector3(s * 0.05, -0.08, 0.02)], 0.0095, 0.0045, 0.4 + s * 0.3, 6)
		_twig(st, [Vector3(s * 0.4, 0.785, 0.02), Vector3(s * 0.405, 0.835, 0.045)], 0.008, 0.004, 0.2 + s * 0.1, 5)
		if variant != "":
			for f in 3:
				var d := Vector3(s * (0.06 + 0.02 * f), 0.05 + 0.04 * (f - 1), 0.02 * (f - 1))
				_twig(st, [hand - d * 0.1, hand + d * 0.5 + Vector3(0, 0.008 * (1 - f), 0), hand + d], 0.0088, 0.0038, 0.1 + 0.2 * f + s * 0.05, 6)
			continue
		var wool := FK.s(k, "s_knit")
		var red: Color = SNOW_WOOL[""][0]
		var dir := (hand - Vector3(s * 0.565, 0.965, 0.022)).normalized()
		var turn := Basis(dir.cross(Vector3.BACK).normalized(), dir, dir.cross(Vector3.BACK).normalized().cross(dir)).orthonormalized()
		_into_uv(wool, Transform3D(turn, hand - dir * 0.034), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.012, -0.022, SNOW_WOOL[""][1]], [0.025, -0.0225], [0.0285, -0.009], [0.026, 0.004], [0.024, 0.006, red, true], [0.031, 0.022], [0.034, 0.044], [0.0295, 0.062], [0.0165, 0.0735], [0.0, 0.077]], 14, 0.4), Vector2(0.2, 0.13))
		_into_uv(wool, Transform3D(turn * Basis(Vector3.BACK, -0.75), hand - dir * 0.012 + turn * Vector3(0.022, 0.0, 0.004)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0125, -0.008, red], [0.0138, 0.01], [0.0115, 0.023], [0.0, 0.031]], 9, 0.6), Vector2(0.09, 0.05))


static func _top_hat(k: Dictionary, at: Vector3) -> void:
	var felt := Color(0.105, 0.1, 0.12, 0.0)
	_into_uv(FK.s(k, "x_cloth"), Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.1, -0.004, felt], [0.15, -0.002], [0.18, 0.007], [0.1885, 0.0155], [0.189, 0.021], [0.1855, 0.0225], [0.178, 0.0175], [0.152, 0.009], [0.125, 0.01], [0.1185, 0.018], [0.114, 0.05], [0.113, 0.1], [0.1172, 0.148], [0.1165, 0.157], [0.109, 0.1622], [0.0, 0.161]], 34, 0.2), Vector2(0.72, 0.42))
	var red := Color(0.68, 0.07, 0.08, 0.0)
	_into_uv(FK.s(k, "x_cloth"), Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.1135, 0.0175, red], [0.1215, 0.0185], [0.1175, 0.055], [0.1125, 0.0565]], 34, 0.5), Vector2(0.72, 0.05))
	var side := Vector3(0.82, 0, 0.57)   # (its bow, on the one side)
	var along := side.cross(Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var loop := []
		for p: Array in [[0.0, 0.0, 0.004], [0.014, 0.007, 0.012], [0.032, 0.012, 0.011], [0.038, 0.002, 0.007], [0.03, -0.008, 0.005], [0.012, -0.005, 0.005], [0.0, 0.0, 0.004]]:
			loop.append(at + side * (0.1185 + float(p[2])) + along * s * float(p[0]) + Vector3(0, 0.037 + float(p[1]), 0))
		FK.sweep(FK.s(k, "x_cloth"), loop, _same(7, Vector2(0.0105, 0.0016)), red.lightened(0.06), 6, 0.4, side)
	_coal(FK.s(k, "x_cloth"), at + side * 0.127 + Vector3(0, 0.037, 0), side, 0.009, 4, red.darkened(0.1))
	# snow come down on it: a cap on the crown, a drift in the brim
	FK.into(FK.s(k, "x_snow"), Transform3D(Basis(), at + Vector3(0, 0.1605, 0)), func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.108, -0.003, Color.WHITE], [0.106, 0.005], [0.094, 0.0105], [0.06, 0.0135], [0.0, 0.0145]], 22, 0.2, func(v: float, a: float) -> float: return 1.0 - 0.13 * (0.5 + 0.5 * sin(a * 3.0 + 1.0)) - 0.07 * sin(a * 7.0)))
	var heap := []
	var fat := []
	for i in 13:
		var a := lerpf(2.2, 4.4, i / 12.0)
		heap.append(at + Vector3(cos(a) * 0.151, 0.0145, sin(a) * 0.151))
		fat.append(Vector2(0.0085, 0.022) * (sin(PI * i / 12.0) * (0.85 + 0.2 * sin(i * 2.1)) + 0.04))
	FK.sweep(FK.s(k, "x_snow"), heap, fat, Color.WHITE, 6, 0.6, Vector3.UP)


# The angel's wing: long feathers fanned from the shoulder, short ones over their roots, down at the joint.
static func _snow_wing(k: Dictionary, at: Vector3, s: float) -> void:
	var st := FK.s(k, "x_straw")
	var white := Color(1.0, 0.985, 0.95)
	for layer in 3:
		var n: int = [8, 6, 4][layer]
		for i in n:
			var f := float(i) / (n - 1)
			var a := lerpf(0.02, 1.36, f)
			var long: float = [lerpf(0.355, 0.285, f), lerpf(0.235, 0.19, f), lerpf(0.14, 0.115, f)][layer]
			var wide: float = [0.034, 0.033, 0.03][layer]
			var d := Vector3(s * cos(a), sin(a) * 0.92, -0.12).normalized()
			var side := Vector3(-s * sin(a), cos(a), 0.0)
			var lift := 0.007 * layer + 0.0022 * i   # (toward the front, over the row behind)
			_vane(st, func(u: float, v: float) -> Vector3:
				var w := wide * pow(sin(PI * clampf(0.1 + 0.8 * pow(u, 1.25), 0.0, 1.0)), 0.7) * (1.0 - smoothstep(0.86, 1.0, u) * 0.75)
				return at + d * long * (u - 0.07 * v * v * smoothstep(0.5, 1.0, u)) + side * (v * w - 0.045 * u * u) + Vector3(0, 0, lift + 0.03 * u * u - 0.006 * absf(v) + 0.004 * (1.0 - absf(v))), 6 if layer == 0 else 5, 4, 0.0016,
				func(u: float, v: float) -> Color: return white.lerp(Color(0.97, 0.84, 0.52), 0.55 * smoothstep(0.72, 1.0, u)).darkened(0.1 * (1.0 - smoothstep(0.0, 0.3, u)) + (0.0 if absf(v) > 0.1 else 0.07)), 0.07 * i + 0.3 * layer, Vector2(long, wide))
	FK.into(FK.s(k, "x_snow"), Transform3D(Basis(), at + Vector3(s * 0.012, 0.012, 0.016)), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(0.05, 0.05, 0.034), Color.WHITE, 7, 12, 0.4, func(d: Vector3) -> float: return 0.16 * _nz(d * 2.4, 71)))


static func _snow_horn(k: Dictionary, root: Vector3, s: float) -> void:
	var line := []
	var fat := []
	var cols := []
	var pts := [root, root + Vector3(s * 0.05, 0.05, 0.004), root + Vector3(s * 0.078, 0.11, -0.012), root + Vector3(s * 0.06, 0.19, -0.034), root + Vector3(s * 0.016, 0.242, -0.052)]
	for i in 23:
		var f := i / 22.0
		var q := f * 4.0
		var a := mini(int(q), 3)
		var p: Vector3 = (pts[a] as Vector3).cubic_interpolate(pts[a + 1], pts[maxi(a - 1, 0)], pts[mini(a + 2, 4)], q - a)
		line.append(p)
		var ridge := 1.0 + (0.085 if i % 2 == 0 else -0.05) * smoothstep(0.92, 0.55, f)
		fat.append(maxf(0.037 * pow(1.0 - f, 0.72) * ridge, 0.0016))
		cols.append(Color(0.6, 0.06, 0.05, 0.42).lerp(Color(0.16, 0.03, 0.035, 0.42), smoothstep(0.45, 1.0, f)))
	FK.sweep(FK.s(k, "x_plastic"), line, fat, cols, 10, 0.3)


static func _bat_wing(k: Dictionary, at: Vector3, s: float) -> void:
	var bone := FK.s(k, "x_leather")
	var dark := Color(0.2, 0.055, 0.055)
	var el := at + Vector3(s * 0.2, 0.18, -0.04)
	var tips := [at + Vector3(s * 0.42, 0.2, -0.06), at + Vector3(s * 0.4, 0.0, -0.06), at + Vector3(s * 0.28, -0.12, -0.05), at + Vector3(s * 0.03, -0.1, 0.0)]
	FK.sweep(bone, [at, at.lerp(el, 0.5) + Vector3(-s * 0.012, 0.02, 0), el], [0.0165, 0.0125, 0.0145], dark, 8, 0.2)
	FK.sweep(bone, [el, el + Vector3(s * 0.004, 0.028, 0.006), el + Vector3(-s * 0.008, 0.052, 0.014)], [0.011, 0.007, 0.0012], Color(0.12, 0.05, 0.05), 7, 0.4)   # (its claw)
	for i in 3:
		var t: Vector3 = tips[i]
		var line := []
		for q in 7:
			var f := q / 6.0
			line.append(el.lerp(t, f) + Vector3(0, 0.018 * sin(PI * f) * (1.0 - 0.4 * i), 0.005 * sin(PI * f)))
		FK.sweep(bone, line, [0.0125, 0.0082, 0.0075, 0.0095, 0.0066, 0.005, 0.0012], dark, 7, 0.1 * i)
	for i in 3:
		var a: Vector3 = (tips[i] as Vector3) - el
		var b: Vector3 = (tips[i + 1] as Vector3) - el
		_vane(FK.s(k, "x_leather"), func(u: float, v: float) -> Vector3:
			var w := v * 0.5 + 0.5
			var fold := sin(PI * w)
			var p := el + a.lerp(b, w) * u * (1.0 - 0.2 * fold * u)
			p += Vector3(0, 0.018 * sin(PI * u) * (1.0 - w) * (1.0 - 0.4 * i), 0.0)
			return p + Vector3(0, 0, -0.022 * fold * sin(PI * minf(u * 0.8, 1.0)) + 0.0035 * sin(w * 12.0 + i) * u), 6, 6, 0.0014,
			func(u: float, v: float) -> Color: return Color(0.5, 0.075, 0.07).lerp(Color(0.24, 0.035, 0.04), smoothstep(0.55, 1.0, u) * 0.7 + 0.2 * absf(v)), 0.2 + 0.2 * i, Vector2(0.2, 0.15))


static func _pitchfork(k: Dictionary, hp: Vector3) -> void:
	var haft := []
	var fat := []
	for i in 12:
		var f := i / 11.0
		haft.append(hp + Vector3(0.0035 * sin(f * 7.0), lerpf(-0.6, 0.41, f), 0.003 * cos(f * 5.0)))
		fat.append(0.0155 * (1.0 + 0.06 * sin(f * 19.0)) * (0.82 if i == 0 else 1.0))
	FK.sweep(FK.s(k, "x_wood"), haft, fat, Color(0.42, 0.12, 0.085), 10, 0.3)
	var st := FK.s(k, "x_iron")
	var iron := Color(0.27, 0.265, 0.28, 0.6)
	var bright := Color(0.4, 0.4, 0.42, 0.15)
	FK.into(st, Transform3D(Basis(), hp + Vector3(0, 0.36, 0)), func(t: SurfaceTool) -> void:   # the socket
		FK.turn(t, FK.curve([[0.0165, 0.0, iron], [0.0205, 0.002], [0.0205, 0.012], [0.0185, 0.016, iron, true, true], [0.0195, 0.06], [0.0145, 0.1], [0.012, 0.12], [0.0, 0.123]], 2), 12, 0.2))
	var bar := []
	for i in 13:
		var f := i / 12.0 * 2.0 - 1.0
		bar.append(hp + Vector3(f * 0.088, 0.468 - 0.02 * (1.0 - f * f) + 0.012 * absf(f) * absf(f), 0))
	FK.sweep(st, bar, [0.008, 0.0095, 0.0105, 0.011, 0.0115, 0.012, 0.013, 0.012, 0.0115, 0.011, 0.0105, 0.0095, 0.008], iron, 8, 0.4, Vector3.BACK)
	for x: float in [-0.08, 0.0, 0.08]:   # three tines, barbed
		var top := 0.62 if x == 0.0 else 0.605
		var line := []
		for q: Array in [[0.455, 0.0], [0.485, 0.004], [0.52, 0.003], [0.556, 0.0], [0.562, 0.0], [0.58, 0.0], [top, 0.0]]:
			line.append(hp + Vector3(x + signf(x) * float(q[1]), q[0], 0))
		FK.sweep(st, line, [0.0098, 0.0092, 0.0085, 0.0072, Vector2(0.0155, 0.006), Vector2(0.0098, 0.005), 0.001], [iron, iron, iron, iron, bright, bright, bright], 8, 0.5, Vector3.RIGHT)


# ---------------------------------------------------------------- the coconut
# An old brown nut: fibre lying lengthwise over it, three low seams running to the end with its three eyes, hairs come loose.
static func coconut(root: Node3D) -> void:
	if not _posts.has("coconut"):
		var k := {}
		var st := FK.s(k, "s_stalk:Fibre")
		var skin := func(th: float, a: float, off := 0.0) -> Vector3:   # (th 0 the eyes' end, on top)
			var seam := 0.0
			for i in 3:
				seam += exp(-pow(wrapf(a - TAU * (i + 0.5) / 3.0, -PI, PI) / 0.16, 2.0))
			var r := 1.0 + 0.045 * seam * pow(sin(th), 0.7) + 0.014 * _nz(Vector3(cos(a) * 1.4, th * 0.9, sin(a) * 1.4), 81) + 0.006 * _nz(Vector3(cos(a) * 7.0, th * 1.4, sin(a) * 7.0), 82)
			var p := Vector3(cos(a) * sin(th) * 0.1165, 0.111 + cos(th) * (0.114 if th < PI * 0.5 else 0.111), sin(a) * sin(th) * 0.1165) * Vector3(r, 1.0, r)
			var dip := 0.0
			for i in 3:
				var e := Vector2(cos(TAU * i / 3.0), sin(TAU * i / 3.0)) * 0.036
				var d := Vector2(p.x, p.z).distance_to(e) if th < 1.0 else 1.0
				dip += -0.0085 * exp(-pow(d / 0.0095, 4.0)) + 0.0036 * exp(-pow((d - 0.0165) / 0.006, 2.0))
			var out := Vector3(cos(a) * sin(th), cos(th), sin(a) * sin(th))
			p.y += 0.0075 * exp(-pow(th / 0.17, 2.0))   # (the nub between its eyes)
			return p + out * (dip + off)
		var ths := [0.0, 0.07, 0.13, 0.18, 0.225, 0.27, 0.315, 0.36, 0.41, 0.47, 0.54, 0.64, 0.78, 0.95, 1.15, 1.35, 1.57, 1.8, 2.02, 2.25, 2.48, 2.72, 2.94, PI]
		var g := []
		for th: float in ths:
			var row := []
			for j in 43:
				var a := TAU * (j % 42) / 42.0
				var p: Vector3 = skin.call(th, a)
				var c := Color(0.56, 0.36, 0.2).lerp(Color(0.36, 0.215, 0.115), clampf(0.5 + 0.9 * _nz(Vector3(cos(a) * 3.0, th * 1.6, sin(a) * 3.0), 83), 0.0, 1.0))
				c = c.lerp(Color(0.33, 0.2, 0.11), 0.6 * smoothstep(0.42, 0.12, th))
				if th < 1.0:
					for i in 3:
						c = c.lerp(Color(0.115, 0.075, 0.05), smoothstep(0.0145, 0.009, Vector2(p.x, p.z).distance_to(Vector2(cos(TAU * i / 3.0), sin(TAU * i / 3.0)) * 0.036)))
				c.a = 0.0
				row.append([p, c, Vector2(th * 0.112, TAU * j / 42.0 * 0.115)])
			g.append(row)
		FK.grp(st, 0.3)
		_grid(st, g)
		for i in 120:   # loose hairs, most lying flat, a few sprung
			var th := lerpf(0.44, 2.8, CP._h(i * 1.37 + 0.2)) if i % 12 > 0 else 0.3
			var a := i * 2.39996 + 0.4 * CP._h(i * 3.1)
			var long := lerpf(0.25, 0.62, CP._h(i * 5.3))
			var way := 1.0 if CP._h(i * 7.7) > 0.4 else -1.0
			var drift := (CP._h(i * 9.1) - 0.5) * 0.4
			var up := 0.0014 + (0.016 * CP._h(i * 2.9) if i % 5 == 0 else 0.0022 * CP._h(i * 2.9))
			var line := []
			for q in 4:
				var f := q / 3.0
				line.append(skin.call(clampf(th + way * long * f, 0.3, 2.95), a + drift * f * f, 0.0002 + up * f * f))
			var c := Color(0.64, 0.43, 0.24).lerp(Color(0.42, 0.26, 0.14), CP._h(i * 4.4))
			c.a = 0.0
			_along_uv(st, line, [0.0017, 0.0015, 0.0011, 0.0004], c, 3, CP._h(i * 1.1), Vector3.UP, false)
		_posts["coconut"] = finish(k)
	put(root, _posts["coconut"], (_posts["coconut"] as Dictionary).keys())


# ---------------------------------------------------------------- the beehive
# A straw skep: one long rope of straw coiled up into a dome, every round sewn to the last with split cane, a bound doorway;
# it stands on a round board of planks, four splayed legs and a step for the bees.
static func beehive(root: Node3D) -> void:
	if not _posts.has("hive"):
		var k := {}
		_skep(k)
		_hive_stand(k)
		_posts["hive"] = finish(k)
	put(root, _posts["hive"], (_posts["hive"] as Dictionary).keys())


static func _skep(k: Dictionary) -> void:
	var st := FK.s(k, "s_stalk:Straw")
	var base := 0.36
	var rc := 0.0225
	var line := []   # the dome's outline, the middle of the straw: [r, y] by distance
	var far := [0.0]
	for i in 81:
		var t := i / 80.0
		line.append(Vector2(0.309 * pow(maxf(0.0, 1.0 - pow(t, 1.75)), 0.52), base + rc * 0.8 + (0.56 - rc * 1.85) * t))
		if i > 0:
			far.append(float(far[-1]) + (line[i] as Vector2).distance_to(line[i - 1]))
	var total: float = far[-1]
	var on := func(d: float) -> Array:
		d = clampf(d, 0.0, total)
		var i := 1
		while i < 80 and float(far[i]) < d:
			i += 1
		var f := (d - float(far[i - 1])) / (float(far[i]) - float(far[i - 1]))
		var tan: Vector2 = ((line[i] as Vector2) - line[i - 1]).normalized()
		return [(line[i - 1] as Vector2).lerp(line[i], f), Vector2(tan.y, -tan.x), tan]
	var pitch := 0.0405
	var gold := Color(0.92, 0.74, 0.38)
	var cane := Color(0.62, 0.42, 0.19)
	var spot := func(th: float, at: float, off: float) -> Vector3:   # (th: how far wound; at: the angle round the straw, 0 straight out)
		var o: Array = on.call(th / TAU * pitch)
		var q: Vector2 = (o[0] as Vector2) + ((o[1] as Vector2) * cos(at) + (o[2] as Vector2) * sin(at)) * (rc + off)
		return Vector3(cos(th) * q.x, q.y, sin(th) * q.x)
	var shut := func(th: float) -> bool:   # (true: inside the doorway's arch, as its hoop below draws it)
		var o: Vector2 = (on.call(th / TAU * pitch) as Array)[0]
		var dy := maxf(o.y - base - 0.021, 0.0)
		return sin(th) > 0.0 and dy < 0.082 and absf(cos(th)) * o.x < 0.069 * sqrt(1.0 - pow(dy / 0.082, 2.5))
	var jamb := func(open: float, closed: float) -> float:   # (where between the two the doorway starts)
		for q in 14:
			var m := (open + closed) * 0.5
			if shut.call(m):
				closed = m
			else:
				open = m
		return open
	var lay := func(th: float, along: float) -> Array:
		var row := []
		var fat := 0.0018 * sin(along * 41.0) + 0.0012 * sin(along * 97.0 + 1.0)
		var tone := gold.lerp(Color(0.8, 0.6, 0.27), 0.5 + 0.5 * _nz(Vector3(along * 3.0, 0, 0), 91)).lerp(Color(0.98, 0.84, 0.52), 0.35 * clampf(_nz(Vector3(along * 9.0, 4, 0), 92), 0.0, 1.0))
		for j in 6:
			var a := lerpf(-1.75, 1.75, j / 5.0)
			var c := tone.darkened(0.42 * smoothstep(0.85, 1.7, absf(a)))
			row.append([spot.call(th, a, fat), c, Vector2(along, a * rc)])
		return row
	var th := 0.0
	var last := total / pitch * TAU
	var g := []
	var along := 0.0
	var next := 0.03
	var before := 0.0
	FK.grp(st, 0.4)
	while th <= last:
		var r: float = maxf(((on.call(th / TAU * pitch) as Array)[0] as Vector2).x, 0.02)
		if shut.call(th):
			if g.size() > 0:   # (the straw runs right up to the hoop, and starts again at its other side)
				var e: float = jamb.call(before, th)
				g.append(lay.call(e, along - (th - e) * r))
				_grid(st, g)
			g = []
		else:
			if g.is_empty() and th > 0.0:
				var e: float = jamb.call(th, before)
				g.append(lay.call(e, along - (th - e) * r))
			g.append(lay.call(th, along))
			if along >= next and not shut.call(th + 0.12) and not shut.call(th - 0.12):   # a stitch of cane, over this round and into the one below
				next = along + 0.056 + 0.008 * CP._h(along * 13.0)
				var wide := 0.0042 / r
				var lean := 0.0125 / r
				var sg := []
				for q in 4:
					var a := lerpf(-1.4, 1.4, q / 3.0)
					sg.append([[spot.call(th - wide + lean * a, a, 0.0016), cane, Vector2(a * rc, 0.0)], [spot.call(th + lean * a, a, 0.0034), cane.lightened(0.16), Vector2(a * rc, 0.004)], [spot.call(th + wide + lean * a, a, 0.0016), cane, Vector2(a * rc, 0.008)]])
				var sp := FK.s(k, "x_straw:Cane")
				FK.grp(sp, CP._h(along * 7.0))
				_grid(sp, sg, true)
		before = th
		var step := clampf(0.05 / r, 0.155, 0.6)
		th += step
		along += step * r
	if g.size() > 1:
		_grid(st, g)
	FK.into(st, Transform3D(Basis(), Vector3(0, base + 0.56 - 0.022, 0)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.026, 0.0215, 0.026), gold.darkened(0.08), 6, 12, 0.2))
	# the doorway: a hoop of straw bound with cane, and a second one behind it that the coils end against
	var arch := func(n: int, wide: float, tall: float, deep: float) -> Array:
		var hoop := []
		for i in n:
			var a := PI * i / (n - 1)
			var x := -cos(a) * wide
			var y := base + 0.01 + tall * pow(sin(a), 0.8)
			var o: Array = on.call(maxf(y - base - rc, 0.0))
			hoop.append(Vector3(x, y, sqrt(maxf(pow((o[0] as Vector2).x + deep, 2.0) - x * x, 0.0))))
		return hoop
	var hoop: Array = arch.call(17, 0.069, 0.082, 0.012)
	_along_uv(st, hoop, _same(17, 0.0148), Color(0.86, 0.67, 0.33), 9, 0.7, Vector3.BACK)
	_along_uv(st, arch.call(13, 0.094, 0.107, -0.004), _same(13, 0.0175), Color(0.72, 0.54, 0.25), 7, 0.5, Vector3.BACK, false)
	for i in 11:
		var q := 1.0 + i * 1.4
		var c: Vector3 = (hoop[int(q)] as Vector3).lerp(hoop[int(q) + 1], q - int(q))
		var dir: Vector3 = ((hoop[int(q) + 1] as Vector3) - hoop[int(q)]).normalized()
		_into_uv(FK.s(k, "x_straw:Cane"), Transform3D(), func(t: SurfaceTool) -> void: FK.sweep(t, [c - dir * 0.0052, c - dir * 0.0035, c + dir * 0.0035, c + dir * 0.0052], [0.0142, 0.0163, 0.0163, 0.0142], cane, 9, 0.1 * i, Vector3.BACK, false), Vector2(0.1, 0.0104))
	# the dark inside
	var dark := []
	for i in 9:
		var o: Array = on.call(total * i / 8.0)
		dark.append([maxf((o[0] as Vector2).x - 0.024, 0.0), (o[0] as Vector2).y - (0.02 if i > 0 else 0.018), Color(0.07, 0.048, 0.025)])
	FK.turn(FK.s(k, "x_straw:Dark"), dark, 24, 0.2)


static func _hive_stand(k: Dictionary) -> void:
	var st := FK.s(k, "s_timber")
	var wood := Color(0.5, 0.35, 0.22)
	var top := 0.36
	var low := 0.312
	var r := 0.36
	for i in 5:   # the board: five planks sawn to a round
		var x0 := -r + 2.0 * r * i / 5.0 + (0.0 if i == 0 else 0.0014)
		var x1 := -r + 2.0 * r * (i + 1) / 5.0 - (0.0 if i == 4 else 0.0014)
		var tone := wood.lightened(0.1 * CP._h(i * 3.0)).darkened(0.12 * CP._h(i * 7.0 + 1.0))
		var c := tone
		c.a = 1.0
		var worn := tone.lightened(0.06)
		worn.a = 0.1
		var seed := 0.13 + 0.19 * i
		var up := []
		var down := []
		var rim := []
		for sg: float in [1.0, -1.0]:
			var edge := []
			for j in 7:
				var x := lerpf(x0, x1, j / 6.0)
				var z := sqrt(maxf(r * r - x * x, 0.0)) * sg
				var zi := sqrt(maxf((r - 0.006) * (r - 0.006) - x * x, 0.0)) * sg
				edge.append([x, z, zi])
			rim.append(edge)
		for face in 4:   # 0 the top, 1 underneath, 2 and 3 its two rims
			FK.grp(st, seed)
			for j in 6:
				if face < 2:
					var y := top if face == 0 else low
					var a: Array = rim[0][j]
					var b: Array = rim[0][j + 1]
					var a2: Array = rim[1][j]
					var b2: Array = rim[1][j + 1]
					for q in 2:
						var z0 := 0.0
						FK.quad(st, [Vector3(a[0], y, z0), c, Vector2(5.0, float(a[0]) + r)], [Vector3(b[0], y, z0), c, Vector2(5.0, float(b[0]) + r)], [Vector3(b[0], y, b[2] if q == 0 else b2[2]), c, Vector2(5.0 + float(b[2] if q == 0 else b2[2]), float(b[0]) + r)],
								[Vector3(a[0], y, a[2] if q == 0 else a2[2]), c, Vector2(5.0 + float(a[2] if q == 0 else a2[2]), float(a[0]) + r)], Vector3.UP if face == 0 else Vector3.DOWN)
				else:
					var a: Array = rim[face - 2][j]
					var b: Array = rim[face - 2][j + 1]
					var out := Vector3(float(a[0]) + b[0], 0, float(a[1]) + b[1])
					FK.quad(st, [Vector3(a[0], top, a[2]), worn, Vector2(5.0, float(a[0]) + r)], [Vector3(b[0], top, b[2]), worn, Vector2(5.0, float(b[0]) + r)], [Vector3(b[0], top - 0.006, b[1]), worn, Vector2(5.01, float(b[0]) + r)], [Vector3(a[0], top - 0.006, a[1]), worn, Vector2(5.01, float(a[0]) + r)], out + Vector3.UP * 0.5)
					FK.quad(st, [Vector3(a[0], top - 0.006, a[1]), c, Vector2(5.01, float(a[0]) + r)], [Vector3(b[0], top - 0.006, b[1]), c, Vector2(5.01, float(b[0]) + r)], [Vector3(b[0], low, b[2]), c, Vector2(5.06, float(b[0]) + r)], [Vector3(a[0], low, a[2]), c, Vector2(5.06, float(a[0]) + r)], out)
	for z: float in [-0.17, 0.17]:   # two battens across under it
		beam(st, [Vector3(-0.285, 0.294, z), Vector3(0.285, 0.294, z)], [[0.03, 0.02, 0.005], [0.03, 0.02, 0.005]], Vector3(0, 0, 1), wood.darkened(0.16), 0.31 + z)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		var o := Vector3(cos(a), 0, sin(a))
		beam(st, [o * 0.268 + Vector3(0, 0.0042, 0), o * 0.262 + Vector3(0, 0.03, 0), o * 0.222 + Vector3(0, 0.311, 0)], [[0.021, 0.021, 0.004, 0.62], [0.0225, 0.0225, 0.006, 0.9], [0.027, 0.027, 0.006]], Vector3(-sin(a), 0, cos(a)), wood.darkened(0.08 * CP._h(i * 5.0)), 0.2 + 0.17 * i, 1)
	for i in 2:   # the stretchers, one over the other
		var a := TAU * i / 4.0 + PI / 4.0
		var o := Vector3(cos(a), 0, sin(a))
		var y := 0.105 + 0.034 * i
		beam(st, [-o * 0.25 + Vector3(0, y, 0), o * 0.25 + Vector3(0, y, 0)], [[0.0125, 0.016, 0.004], [0.0125, 0.016, 0.004]], Vector3(-sin(a), 0, cos(a)), wood.darkened(0.12), 0.5 + 0.2 * i, 0)
	# the step in front of the door, on two cleats
	beam(st, [Vector3(-0.102, 0.349, 0.376), Vector3(0.102, 0.349, 0.376)], [[0.054, 0.0098, 0.004], [0.054, 0.0098, 0.004]], Vector3(0, 0, 1), wood.lightened(0.1), 0.83)
	for x: float in [-0.065, 0.065]:
		beam(st, [Vector3(x, 0.326, 0.335), Vector3(x, 0.331, 0.412)], [[0.011, 0.014, 0.003], [0.011, 0.007, 0.002]], Vector3.RIGHT, wood.darkened(0.1), 0.6 + x)
