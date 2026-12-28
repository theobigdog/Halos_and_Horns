# Home and bakery things at the finish of the new halos and horns (Dec 23, numbers 169 to 177): the rocking chair, the giant
# cupcake, the stand mixer, the croissants and the tiered cake, the backs of the bookshelves, the candles, the loose
# books, the table lamp and the plush raccoon's tail. The files that own these ids call in here; sizes, standing
# heights, pivots and the names the E actions look for are the old pieces' own.
#
# Built with fine_kit.gd (FK) and finish_home.gd's joinery (Home). Buckets named "hb_*" are this file's own substances
# (MODES: modes 135 to 139 of fine_shaders.gd's SOLID). The whole part of UV2.y says which kind, the rest is its seed:
#   hb_bake    0 flaky crust: u 0 under the layer above to 1 at its own edge, v across; alpha how brown
#              1 piped buttercream: u across its ridges, v metres along; alpha 0 down in a groove, 1 on a ridge
#              2 rolled fondant: u, v metres; alpha 1 smooth, 0 dusted in a crease
#              3 a cupcake's paper: u in pleats, v foot to lip; alpha 1 a printed stripe
#              4 a cake's baked top: u, v metres; alpha how brown
#              5 a rolled wafer: u once round, v foot to lip (to Dec 28 a glazed cherry, which read as a tomato)
#              6 a sugar sprinkle
#   hb_wax     u once round, v metres up; alpha how thin (how much of the flame comes through); 1 a pool still wet
#   hb_page    0 leaves on edge: u metres across them (over the book's thickness), v along
#              1 bookcloth: u, v metres; alpha 0 rubbed   2 a headband: u metres along   3 gilt: alpha 0 rubbed
#   hb_lamp    0 glazed pot: u once round, v metres up; alpha 0 where the glaze broke thin
#              1 linen stretched on a shade: u once round, v foot to top   2 the same from inside
#   hb_plush   u once round, v metres along the way its pile lies; alpha 0 down in a seam
# No global random numbers, no instance uniforms: every copy of a thing is the same.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const Home = preload("res://scripts/finish_home.gd")
const RM = preload("res://scripts/refined_models.gd")
const TS = preload("res://scripts/tool_shapes.gd")
const Ware = preload("res://scripts/finish_kitchen_ware.gd")

const MODES := {"hb_bake": 135, "hb_wax": 136, "hb_page": 137, "hb_lamp": 138, "hb_plush": 139}

static var _mats := {}


static func owns(bucket: String) -> bool:
	return bucket.begins_with("hb_")


static func material(bucket: String) -> Material:
	var b := bucket.get_slice(":", 0)
	if b == "marble":
		return load("res://scripts/fountains.gd").mat(1)
	if b == "bulb":
		return RM._paint(Color.WHITE, 0.25, 0.0)
	if not MODES.has(b):
		return Home.material(b)
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = FK.shader(MODES[b])
		m.set_shader_parameter("mode", MODES[b])
		_mats[b] = m
	return _mats[b]


# The meshes build(k) makes, under root, one a bucket: named after it, or after what follows its colon.
static func put(root: Node3D, key: String, build: Callable) -> void:
	for p: Array in RM._cached("home_b17_" + key, func() -> Array:
		var k := {}
		build.call(k)
		var out := []
		for b: String in k:
			out.append([b, FK.CP._end(k[b], true)])
		return out):
		var b: String = p[0]
		var mi := RM._put(root, p[1], material(b))
		mi.name = b.get_slice(":", 1) if ":" in b else "m_" + b
		mi.set_meta("clean", true)   # (wear of its own: no grime blotches over it)


# ---------------------------------------------------------------- shapes

static func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# A bar of sawn wood along pts, half(i) its half width (along `side`) and half depth, its four edges planed off by e and
# rubbed pale. UV metres along and across; closed at both ends by a dome `cap` high.
static func bar(st: SurfaceTool, pts: Array, half: Callable, side: Vector3, e: float, col: Color, seed := 0.1, cap := 0.004) -> void:
	var m := pts.size()
	var rings := []
	var ways := []
	var run := 0.0
	for i in m:
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var sd: Vector3 = (side - t * side.dot(t)).normalized()
		var up: Vector3 = sd.cross(t)
		var h: Vector2 = half.call(i)
		var q := minf(e, minf(h.x, h.y) * 0.8)
		var ring := []
		var across := 0.0
		var was := Vector2(h.x, q - h.y)
		for c: Vector2 in [Vector2(h.x, q - h.y), Vector2(h.x, h.y - q), Vector2(h.x - q, h.y), Vector2(q - h.x, h.y), Vector2(-h.x, h.y - q), Vector2(-h.x, q - h.y), Vector2(q - h.x, -h.y), Vector2(h.x - q, -h.y), Vector2(h.x, q - h.y)]:
			across += c.distance_to(was)
			was = c
			ring.append([(pts[i] as Vector3) + sd * c.x + up * c.y, Vector2(run, across)])
		rings.append(ring)
		ways.append([sd, up, t])
	for j in 8:
		FK.grp(st, seed)
		var edge := j % 2 == 1
		for i in m - 1:
			var c := []
			for v: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var r: Array = rings[v[0]][v[1]]
				c.append([r[0], _a(col, 0.12 if edge else 0.9), r[1]])
			var mid: Vector3 = ((c[0][0] as Vector3) + c[1][0] + c[2][0] + c[3][0]) * 0.25
			FK.quad(st, c[0], c[1], c[2], c[3], mid - ((pts[i] as Vector3) + pts[i + 1]) * 0.5)
	for k: int in [0, m - 1]:
		FK.grp(st, seed)
		var t: Vector3 = (ways[k][2] as Vector3) * (-1.0 if k == 0 else 1.0)
		for j in 8:
			var c := [[(pts[k] as Vector3) + t * cap, _a(col, 0.7), Vector2(-100.0, 0.0)]]
			for jj: int in [j, j + 1]:
				var p: Vector3 = rings[k][jj][0]
				c.append([p, _a(col, 0.3), Vector2(-100.0 + (p - pts[k]).dot(ways[k][0]), (p - pts[k]).dot(ways[k][1]))])
			FK.tri(st, c[0], c[1], c[2], t)


# A slab with an outline (Home.outline's [[place, way out], ...]): rows [[in from the outline, height, colour, new group?], ...]
# from its middle underneath, round its edge, to its middle on top (an inset under 0 draws together to that share).
# lift(place) raises the top. UV metres, along x or (turned) along z.
static func slab(st: SurfaceTool, xf: Transform3D, ol: Array, rows: Array, seed := 0.1, lift := Callable(), along_z := false) -> void:
	var m := ol.size()
	var g := []
	for r: Array in rows:
		var row := []
		for j in m + 1:
			var o: Array = ol[j % m]
			var p: Vector2 = (o[0] as Vector2) - (o[1] as Vector2) * float(r[0]) if float(r[0]) >= 0.0 else (o[0] as Vector2) * (1.0 + float(r[0]))
			var y: float = float(r[1]) + (float(lift.call(p)) if lift.is_valid() else 0.0)
			row.append([xf * Vector3(p.x, y, p.y), r[2], Vector2(p.y, p.x + r[1]) if along_z else Vector2(p.x, p.y + r[1])])
		g.append(row)
	FK.grp(st, seed)
	for i in rows.size() - 1:
		if rows[i].size() > 3 and rows[i][3]:
			FK.grp(st, seed)
		var down := xf.basis * Vector3.UP * signf(float(rows[i][0]) - float(rows[i + 1][0]) if float(rows[i][0]) >= 0.0 and float(rows[i + 1][0]) >= 0.0 else 0.0)
		for j in m:
			var n2: Vector2 = (ol[j][1] as Vector2) + ol[(j + 1) % m][1]
			var out := (xf.basis * Vector3(n2.x, 0, n2.y)).normalized()
			var rise := float(rows[i + 1][1]) - float(rows[i][1])
			var run := inset_of(rows[i + 1], ol[j]) - inset_of(rows[i], ol[j])
			var face := out * rise + xf.basis.y * run
			var a: Array = g[i][j]
			var b: Array = g[i + 1][j]
			var c: Array = g[i + 1][j + 1]
			var d: Array = g[i][j + 1]
			if face.length() < 0.000001:
				face = down
			if not (a[0] as Vector3).is_equal_approx(d[0]):
				FK.tri(st, a, c, d, face)
			if not (b[0] as Vector3).is_equal_approx(c[0]):
				FK.tri(st, a, b, c, face)


static func inset_of(r: Array, o: Array) -> float:
	return float(r[0]) if float(r[0]) >= 0.0 else -float(r[0]) * (o[0] as Vector2).length()


# What make(tmp) builds, its colours put through fn(colour, place).
static func tinted(dst: SurfaceTool, make: Callable, fn: Callable) -> void:
	Home.bent(dst, make, func(p: Vector3, u: Vector2, c: Color) -> Array: return [p, u, fn.call(c, p)])


# A flat ribbon along pts, `half` wide either side along `side`, th thick: UV metres.
static func ribbon(st: SurfaceTool, pts: Array, half: float, th: float, side: Vector3, col: Color, seed := 0.3) -> void:
	var m := pts.size()
	var rows := []
	var run := 0.0
	var sd: Vector3 = side
	for i in m:
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		sd = (sd - t * sd.dot(t)).normalized()
		var up: Vector3 = sd.cross(t)
		var row := []
		for c: Array in [[-1.0, 0.0], [-0.6, 1.0], [0.6, 1.0], [1.0, 0.0], [0.6, -1.0], [-0.6, -1.0], [-1.0, 0.0]]:
			row.append([(pts[i] as Vector3) + sd * half * c[0] + up * th * 0.5 * c[1], col, Vector2(run, half * c[0])])
		rows.append(row)
	Home.skin(st, m - 1, 6, func(i: int, j: int) -> Array: return rows[i][j], sd * -1.0, seed)


# ---------------------------------------------------------------- 169: the rocking chair
const CHERRY := Color(0.5, 0.285, 0.16)     # (its frame, the old one's own brown)
const CHERRY_D := Color(0.4, 0.22, 0.125)   # (rockers, crest and rails)
const SEAT_RED := Color(0.64, 0.17, 0.145)


# Under extra_props.gd's rocker: the floor at y 0, the rockers' arc `R` in radius.
static func rocking_chair(root: Node3D, R: float) -> void:
	put(root, "rocking_chair", func(k: Dictionary) -> void: _rocker(k, R))


static func _rocker(k: Dictionary, R: float) -> void:
	var w := FK.s(k, "h_wood")
	var hi := CHERRY.lightened(0.07)
	var brown := func(c: Color, _p: Vector3) -> Color:   # (Home's parts are drawn in its own oak)
		var f := c.get_luminance() / Home.OAK.get_luminance()
		return Color(CHERRY.r * f, CHERRY.g * f, CHERRY.b * f, c.a)
	# the rockers: bent bars, deepest under the legs, thinned and rounded to their tips
	for sx: float in [-1.0, 1.0]:
		var pts := []
		for i in 25:
			var a := lerpf(-0.352, 0.352, i / 24.0)
			var up := 0.0285 + 0.007 * smoothstep(0.8, 1.0, absf(a) / 0.352)
			pts.append(Vector3(sx * 0.28, R - cos(a) * R + up, sin(a) * R))
		bar(w, pts, func(i: int) -> Vector2:
			var t := absf(i / 12.0 - 1.0)
			return Vector2(0.0205 * (1.0 - 0.35 * pow(t, 5.0)), 0.0265 * (1.0 - 0.42 * smoothstep(0.72, 1.0, t))), Vector3.RIGHT, 0.0055, CHERRY_D, 0.2 + 0.3 * sx, 0.009)
	# the legs: turned, splayed, let into the rockers and up into the seat
	var foot := func(sx: float, sz: float) -> Vector3: return Vector3(sx * 0.28, 0.0705, sz * 0.262)
	var head := func(sx: float, sz: float) -> Vector3: return Vector3(sx * 0.236, 0.466, sz * 0.216)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var a: Vector3 = foot.call(sx, sz)
			var b: Vector3 = head.call(sx, sz)
			var h := a.distance_to(b)
			Home.turned(w, a, b - a, [[0.0125, 0.0, _a(CHERRY, 1.0)], [0.0135, 0.02], [0.019, 0.026, _a(hi, 0.4)], [0.0195, 0.033, _a(hi, 0.4)], [0.0145, 0.04, _a(CHERRY, 1.0)], [0.0165, h * 0.2], [0.0225, h * 0.33], [0.0235, h * 0.38], [0.0165, h * 0.46],
					[0.0235, h * 0.482, _a(hi, 0.35)], [0.0235, h * 0.505, _a(hi, 0.35)], [0.0155, h * 0.525, _a(CHERRY, 1.0)], [0.0205, h * 0.61], [0.0275, h * 0.74], [0.028, h * 0.79], [0.0185, h * 0.885], [0.0265, h * 0.905, _a(hi, 0.4)], [0.0265, h * 0.93, _a(hi, 0.4)], [0.019, h * 0.95, _a(CHERRY, 1.0)], [0.019, h]], 12, 0.15 + 0.2 * sx + 0.33 * sz, 1)
	var on := func(sx: float, sz: float, t: float) -> Vector3: return (foot.call(sx, sz) as Vector3).lerp(head.call(sx, sz), t)
	tinted(w, func(t: SurfaceTool) -> void:
		for q: Array in [[-1.0, 1.0, 1.0, 1.0, 0.43], [-1.0, 1.0, 1.0, 1.0, 0.2], [-1.0, -1.0, 1.0, -1.0, 0.34], [-1.0, -1.0, -1.0, 1.0, 0.3], [1.0, -1.0, 1.0, 1.0, 0.3]]:
			Home._spindle(t, on.call(q[0], q[1], q[4]), on.call(q[2], q[3], q[4]), 0.0145, 0.1 + 0.17 * float(q[4]) * 5.0, 10, 1), brown)
	# the seat: one thick board, bellied underneath, dished by years of sitting, its front rolled over
	var ol := Home.outline(0.62, 0.575, 0.055, 7, 5)
	slab(w, Transform3D(Basis(), Vector3(0, 0.505, 0)), ol, [[-1.0, -0.043, _a(CHERRY_D, 1.0)], [0.075, -0.043, _a(CHERRY_D, 1.0)], [0.02, -0.031, _a(CHERRY_D, 0.9)], [0.0035, -0.022, _a(CHERRY, 0.6)], [0.0, -0.013, _a(CHERRY, 0.6)],
			[0.0025, -0.0045, _a(CHERRY, 0.15)], [0.009, -0.0008, _a(CHERRY, 0.0)], [0.02, 0.0, _a(CHERRY, 0.5)], [0.05, 0.0, _a(CHERRY, 1.0)], [-0.35, 0.0, _a(CHERRY, 1.0)], [-0.62, 0.0, _a(CHERRY, 1.0)], [-1.0, 0.0, _a(CHERRY, 1.0)]], 0.42, func(p: Vector2) -> float:
				var r := maxf(absf(p.x) / 0.31, absf(p.y) / 0.2875)
				return -0.011 * smoothstep(0.95, 0.5, r) - 0.006 * smoothstep(0.2, 0.2875, p.y) * smoothstep(1.02, 0.9, absf(p.x) / 0.31), true)
	# the arms: sawn, their ends spread into paddles worn by hands, on turned posts
	for sx: float in [-1.0, 1.0]:
		var q := []
		for e: Array in [[-0.338, 0.0155], [-0.25, 0.0165], [-0.12, 0.0205], [0.03, 0.0245], [0.15, 0.028], [0.22, 0.035], [0.262, 0.0385]]:
			q.append(Vector2(e[0], e[1]))
		for i in 7:
			var a := lerpf(PI * 0.5, -PI * 0.5, i / 6.0)
			q.append(Vector2(0.276 + cos(a) * 0.0385, sin(a) * 0.0385))
		for i in range(6, -1, -1):
			q.append(Vector2(q[i].x, -q[i].y))
		var xf := Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(sx * 0.3, 0.7385, 0))
		Home.bent(w, func(t: SurfaceTool) -> void: Home.sawn(t, xf, Home.eased(q, 0.01), 0.0145, 0.0055, CHERRY, 0.27 + 0.4 * sx),
				func(p: Vector3, u: Vector2, c: Color) -> Array:
					var t := clampf((p.z + 0.338) / 0.65, 0.0, 1.0)
					var in_ := 0.0125 * pow(1.0 - t, 2.0)
					var hand := smoothstep(0.55, 0.95, t) * smoothstep(0.745, 0.7525, p.y)   # (the wax gone where hands lie)
					return [p + Vector3(-sx * in_, 0.0065 * sin(PI * t) - 0.012 * smoothstep(0.72, 1.0, t), 0), u, _a(c.lightened(0.09 * hand), c.a * (1.0 - 0.55 * hand))])
		var post := func(a: Vector3, b: Vector3, r: float, s: float) -> void:
			var h := a.distance_to(b)
			Home.turned(w, a, b - a, [[r * 0.8, 0.0, _a(CHERRY, 1.0)], [r * 1.12, h * 0.1, _a(hi, 0.4)], [r * 1.12, h * 0.15, _a(hi, 0.4)], [r * 0.72, h * 0.2, _a(CHERRY, 1.0)], [r * 1.0, h * 0.36], [r * 1.28, h * 0.5], [r * 1.02, h * 0.62], [r * 0.7, h * 0.74],
					[r * 1.05, h * 0.785, _a(hi, 0.4)], [r * 1.05, h * 0.82, _a(hi, 0.4)], [r * 0.72, h * 0.86, _a(CHERRY, 1.0)], [r * 0.85, h]], 12 if r > 0.015 else 9, s, 1)
		post.call(Vector3(sx * 0.274, 0.499, 0.236), Vector3(sx * 0.3, 0.729, 0.262), 0.0185, 0.55 + 0.2 * sx)
		for z: float in [0.055, -0.14]:
			post.call(Vector3(sx * 0.283, 0.499, z), Vector3(sx * (0.3 - 0.0125 * pow(1.0 - (z + 0.338) / 0.65, 2.0)), 0.7315, z + 0.004), 0.0112, 0.3 + z * sx)
		for z: float in [-0.012, 0.012]:   # (pegged to the back post)
			Home.turned(w, Vector3(sx * 0.2885 + z, 0.7555, -0.3115 + z * 0.4), Vector3(0, 1, 0), [[0.0042, -0.004, _a(hi, 0.7)], [0.0042, 0.0006], [0.0, 0.0014]], 8, 0.9, 1)
	_rocker_back(k, hi)
	_rocker_cushion(k)


# Its back, leaning: two turned posts, a crest sawn to a yoke with a fan cut in it, five shaped slats bowed to fit a back,
# let into the crest above and a rail below.
static func _rocker_back(k: Dictionary, hi: Color) -> void:
	FK.place(k, Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 0.5, -0.27)), func(kk: Dictionary) -> void:
		var w := FK.s(kk, "h_wood")
		for sx: float in [-1.0, 1.0]:
			Home.turned(w, Vector3(sx * 0.27, -0.03, 0.006), Vector3(sx * 0.012, 0.628, -0.006), [[0.019, 0.0, _a(CHERRY, 1.0)], [0.021, 0.036], [0.0265, 0.044, _a(hi, 0.35)], [0.0265, 0.054, _a(hi, 0.35)], [0.0185, 0.063, _a(CHERRY, 1.0)], [0.0225, 0.12], [0.0235, 0.2],
					[0.0215, 0.235], [0.0235, 0.262], [0.0235, 0.292], [0.0175, 0.306], [0.0255, 0.318, _a(hi, 0.35)], [0.0255, 0.33, _a(hi, 0.35)], [0.0175, 0.342, _a(CHERRY, 1.0)], [0.0225, 0.42], [0.024, 0.47], [0.017, 0.535], [0.0245, 0.549, _a(hi, 0.4)], [0.0245, 0.562, _a(hi, 0.4)], [0.0185, 0.572, _a(CHERRY, 1.0)], [0.0185, 0.628]], 14, 0.4 + 0.2 * sx, 1)
		var crest := []
		for i in 27:
			var t := lerpf(-1.0, 1.0, i / 26.0)
			var a := absf(t)
			crest.append(Vector2(t * 0.33, 0.64 + 0.0195 * exp(-pow(t / 0.36, 2.0)) - 0.02 * exp(-pow((a - 0.6) / 0.17, 2.0)) + 0.006 * smoothstep(0.72, 0.9, a) - 0.02 * smoothstep(0.93, 1.0, a)))
		crest.append(Vector2(0.333, 0.606))
		for i in 21:
			var t := lerpf(1.0, -1.0, i / 20.0)
			var a := absf(t)
			crest.append(Vector2(t * 0.32, 0.569 + 0.012 * (1.0 - t * t) - 0.004 * exp(-pow((a - 0.86) / 0.1, 2.0)) + 0.012 * smoothstep(0.95, 1.0, a)))
		crest.append(Vector2(-0.333, 0.606))
		var bow := func(p: Vector3) -> Vector3: return p + Vector3(0, 0, -0.012 * (1.0 - pow(p.x / 0.33, 2.0)))   # (cut on a curve)
		Home.bent(w, func(t: SurfaceTool) -> void: Home.sawn(t, Transform3D(Basis(), Vector3.ZERO), Home.eased(crest, 0.007), 0.0185, 0.006, CHERRY_D, 0.62),
				func(p: Vector3, u: Vector2, c: Color) -> Array: return [bow.call(p), u, c])
		for sz: float in [1.0, -1.0]:
			if sz > 0.0:
				Home._fan(w, Vector3(0, 0.6, 0.0058), 0.043, CHERRY_D)
			for sx: float in [-1.0, 1.0]:   # (the pegs through the posts' tenons)
				for y: float in [0.588, 0.612]:
					Home.turned(w, Vector3(sx * 0.281 + (y - 0.6) * 0.5, y, -0.0035 + sz * 0.0183), Vector3(0, 0, sz), [[0.0046, -0.003, _a(hi, 0.7)], [0.0046, 0.0005], [0.0, 0.0014]], 8, 0.9, 1)
		var rail := []
		for i in 13:
			var t := lerpf(-1.0, 1.0, i / 12.0)
			rail.append(Vector2(t * 0.263, 0.104 + 0.008 * (1.0 - t * t)))
		for i in 13:
			var t := lerpf(1.0, -1.0, i / 12.0)
			rail.append(Vector2(t * 0.263, 0.062 + 0.014 * exp(-pow(t / 0.3, 2.0)) - 0.004 * exp(-pow((absf(t) - 0.55) / 0.2, 2.0))))
		Home.bent(w, func(t: SurfaceTool) -> void: Home.sawn(t, Transform3D(Basis(), Vector3(0, 0, 0.003)), rail, 0.0135, 0.004, CHERRY_D, 0.12),
				func(p: Vector3, u: Vector2, c: Color) -> Array: return [bow.call(p), u, c])
		for s in 5:
			var half := [[0.09, 0.0165], [0.15, 0.0205], [0.215, 0.026], [0.29, 0.0195], [0.33, 0.0145], [0.355, 0.0175], [0.38, 0.0145], [0.435, 0.021], [0.5, 0.0282], [0.55, 0.0235], [0.595, 0.0195]]
			var q := []
			for e: Array in half:
				q.append(Vector2(e[1], e[0]))
			for i in range(half.size() - 1, -1, -1):
				q.append(Vector2(-float(half[i][1]), half[i][0]))
			var x := (s - 2) * 0.094
			Home.bent(w, func(t: SurfaceTool) -> void: Home.sawn(t, Transform3D(Basis(), Vector3(x, 0, 0)), _smooth(q), 0.0065, 0.0028, CHERRY, 0.07 + 0.19 * s, true),
					func(p: Vector3, u: Vector2, c: Color) -> Array:
						var h := clampf((p.y - 0.09) / 0.5, 0.0, 1.0)
						return [(bow.call(p) as Vector3) + Vector3(0, 0, -0.022 * sin(PI * h)), u, c]))


# A closed outline drawn as a soft curve through its points, two steps a stretch (its first and last corners kept).
static func _smooth(q: Array) -> Array:
	var m := q.size()
	var out := []
	for i in m:
		var a: Vector2 = q[(i - 1 + m) % m]
		var b: Vector2 = q[i]
		var c: Vector2 = q[(i + 1) % m]
		var d: Vector2 = q[(i + 2) % m]
		out.append(b)
		var hard := absf((b - a).angle_to(c - b)) > 1.0 or absf((c - b).angle_to(d - c)) > 1.0
		if not hard:
			out.append(b.cubic_interpolate(c, a, d, 0.5))
	return out


# Its cushion: buttoned, piped, faded where it is sat on, tied round the back posts by its own tapes.
static func _rocker_cushion(k: Dictionary) -> void:
	var c := FK.s(k, "h_cloth")
	var at := Vector3(0, 0.4985, 0.022)
	Home.bent(c, func(t: SurfaceTool) -> void:
		var kk := {"h_cloth": t}
		Home.cushion(kk, "h_cloth", Transform3D(Basis(), at), Vector3(0.505, 0.03, 0.465), 0.035, _a(SEAT_RED, 1.0), _a(SEAT_RED.darkened(0.3), 1.0), [Vector2(0, 0), Vector2(-0.125, 0.11), Vector2(0.125, 0.11), Vector2(-0.125, -0.11), Vector2(0.125, -0.11)], 0.07, 0.2, false),
			func(p: Vector3, u: Vector2, cc: Color) -> Array:
				var worn := smoothstep(0.75, 0.15, Vector2(p.x / 0.26, (p.z - 0.05) / 0.24).length()) * smoothstep(0.53, 0.55, p.y)
				worn = maxf(worn, 0.8 * smoothstep(0.23, 0.255, p.z) * smoothstep(0.2, 0.05, absf(p.x)))
				return [p, u, _a(cc.lerp(Color(0.8, 0.42, 0.36), 0.3 * worn), cc.a)])
	for sx: float in [-1.0, 1.0]:
		var tape := _a(SEAT_RED.darkened(0.12), 1.0)
		var px := sx * 0.2705
		var pz := -0.27
		# round the post, over itself, and a bow in front of it
		var loop := []
		for i in 13:
			var a := TAU * i / 12.0 + 0.4
			loop.append(Vector3(px + cos(a) * 0.0255, 0.5265 + 0.0012 * sin(a * 2.0), pz + sin(a) * 0.0255))
		ribbon(c, loop, 0.0065, 0.0022, Vector3.UP, tape)
		var knot := Vector3(px - sx * 0.006, 0.5275, pz + 0.029)
		var end := Vector3(sx * 0.215, 0.5265, -0.206)
		ribbon(c, [end, end.lerp(knot, 0.5) + Vector3(0, 0.0015, 0), knot], 0.006, 0.0022, Vector3.UP, tape)
		FK.into(c, Transform3D(Basis(), knot), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(0.0085, 0.007, 0.0075), tape, 5, 8, 0.3))
		for e: float in [-1.0, 1.0]:
			var ear := []
			for i in 9:
				var a := lerpf(-0.35, PI + 0.35, i / 8.0)
				var out := sin(clampf(a, 0.0, PI))
				ear.append(knot + Vector3(e * (0.004 + out * 0.036), 0.004 + cos(a) * 0.0085 * out - 0.012 * out * out, 0.004 + 0.012 * out))
			ribbon(c, ear, 0.0058, 0.002, Vector3(0, 0.3, 1).normalized(), tape)
			ribbon(c, [knot + Vector3(e * 0.002, -0.002, 0.005), knot + Vector3(e * 0.013, -0.0085, 0.017), knot + Vector3(e * 0.022, -0.0165, 0.034), knot + Vector3(e * 0.026, -0.0205, 0.05)], 0.006, 0.002, Vector3.RIGHT, tape)


# ---------------------------------------------------------------- 170: the giant cupcake
const CRUST := 0.0
const CREAM := 1.0
const FONDANT := 2.0
const PAPER := 3.0
const SPONGE := 4.0
const WAFER := 5.0
const SUGAR := 6.0
const PINK := Color(0.985, 0.70, 0.79)
const CASE := Color(0.95, 0.52, 0.67)
const PLEATS := 56
const COILS := 5.0          # (how often the frosting goes round)
const LOBES := 6             # (the star its nozzle is cut to)
const SPRINKLES := [Color(0.95, 0.26, 0.42), Color(0.99, 0.80, 0.16), Color(0.25, 0.66, 0.95), Color(0.42, 0.80, 0.36), Color(0.99, 0.98, 0.95), Color(0.62, 0.40, 0.88)]


# bakery_props.gd's ids that are built here.
static func bakes(id: String) -> bool:
	return id in ["cupcake_giant", "stand_mixer", "bakery_croissants", "cake_tiered"]


static func bake(root: Node3D, id: String) -> void:
	match id:
		"cupcake_giant": put(root, id, _cupcake)
		"bakery_croissants": put(root, id, _croissants)
		"cake_tiered": put(root, id, _tiers)
		"stand_mixer": _mixer(root)


# Where the piped rope is, t 0 (tucked in at its foot) to 1 (its tip): [middle, radius, along, out, up].
static func _coil(t: float) -> Array:
	var r0 := 0.084
	var r1 := 0.034
	var q := clampf((t * COILS - 0.72) / (COILS - 0.72), 0.0, 1.0)   # (its first turn lies flat on the cake, the rest climb on it)
	var r := lerpf(r0, r1, q)
	var a := TAU * COILS * t + 0.9
	var big := 0.2 * pow(1.0 - q, 0.92) + 0.002
	var y := 0.425 + 0.365 * (r0 * q - (r0 - r1) * q * q * 0.5) / (r0 - (r0 - r1) * 0.5)
	var out := Vector3(cos(a), 0, sin(a))
	var tan := (Vector3(-sin(a), 0, cos(a)) * big * TAU * COILS + (Vector3(0, 0.365, 0) - out * 0.17) * smoothstep(0.0, 0.1, q)).normalized()
	var side := (out - tan * out.dot(tan)).normalized()
	return [out * big + Vector3(0, y, 0), r * smoothstep(-0.028, 0.045, t), tan, side, side.cross(tan)]


# How far out the rope's skin is, b round it (0 outward, a quarter turn up), as a share of its radius; and how high on a ridge.
static func _lobe(t: float, b: float) -> Array:
	var ridge := 0.5 + 0.5 * cos(b * LOBES + t * COILS * 2.6)
	return [0.84 + 0.235 * pow(ridge, 0.8), ridge]


static func _cupcake(k: Dictionary) -> void:
	var st := FK.s(k, "hb_bake")
	# the paper case: pressed pleats, spreading and deepening to a soft lip
	var n := PLEATS * 4
	var rows := [[0.166, 0.0, 0.0], [0.1695, 0.004, 0.02], [0.186, 0.09, 0.28], [0.2045, 0.18, 0.55], [0.2235, 0.262, 0.8], [0.2375, 0.318, 0.965], [0.2405, 0.326, 1.0]]
	var case_ := func(i: int, j: int, inner: float) -> Array:
		var r: Array = rows[i]
		var a := TAU * (j % n) / n
		var v: float = r[2]
		var fold := cos(TAU * j / 4.0)   # (1 on a pleat's back, -1 down between two)
		var wave := v * v * (0.0045 * sin(a * 5.0 + 0.7) + 0.003 * sin(a * 11.0 + 2.0))
		var rr := float(r[0]) + fold * lerpf(0.0042, 0.0088, v) + wave - inner
		return [Vector3(cos(a) * rr, float(r[1]) + v * (0.004 * sin(a * 7.0) + 0.0022 * fold), sin(a) * rr), _a(CASE, 0.0), Vector2(j / 4.0 + 0.5, v)]
	FK.sheet(st, rows.size() - 1, n, func(i: int, j: int) -> Array: return case_.call(i, j, 0.0), true, PAPER + 0.2)
	FK.sheet(st, 1, n, func(i: int, j: int) -> Array: return case_.call(6 - i, j, 0.0016 if i == 0 else 0.004), true, PAPER + 0.2)
	FK.grp(st, PAPER + 0.2)
	for j in n:
		var a: Array = case_.call(6, j, 0.0)
		var b: Array = case_.call(6, j + 1, 0.0)
		FK.quad(st, a, b, case_.call(6, j + 1, 0.0016), case_.call(6, j, 0.0016), Vector3.UP)
	FK.disc(st, 0.166, 0.0005, _a(CASE.lightened(0.5), 0.0), 32, false, PAPER + 0.2)
	# the cake, risen over the lip and browned
	var top := [[0.2215, 0.296], [0.2335, 0.318], [0.256, 0.335], [0.267, 0.357], [0.262, 0.382], [0.241, 0.402], [0.2, 0.416], [0.15, 0.42]]
	FK.sheet(st, top.size() - 1, 64, func(i: int, j: int) -> Array:
		var a := TAU * (j % 64) / 64.0
		var f := sin(PI * minf(i / 4.0, 1.0) * 0.5)
		var bulge := f * (0.0055 * sin(a * 6.0 + 1.0) + 0.0042 * sin(a * 11.0 + 0.4) + 0.003 * sin(a * 17.0 + i))
		var r := float(top[i][0]) + bulge
		return [Vector3(cos(a) * r, float(top[i][1]) + bulge * 0.7, sin(a) * r), Color(0.86, 0.56, 0.25, 0.35 + 0.45 * sin(PI * clampf((i - 1.0) / 4.0, 0.0, 1.0))), Vector2(TAU * j / 64.0 * 0.25, float(top[i][1]))], true, SPONGE + 0.4)
	# the frosting: one rope of buttercream, piped round and round through a star nozzle to a point
	var ns := 150
	var nb := LOBES * 4
	FK.sheet(st, ns, 16, func(i: int, j: int) -> Array:   # (only the two thirds of it that can be seen: its back lies on the turn within)
		var t := float(i) / ns
		var c := _coil(t)
		var b := TAU * (j - 7) / nb
		var l := _lobe(t, b)
		var tuck := 1.0 if i > 0 else 0.0
		var p: Vector3 = (c[0] as Vector3) + ((c[3] as Vector3) * cos(b) * 1.04 + (c[4] as Vector3) * sin(b) * 0.96) * float(c[1]) * float(l[0]) * tuck
		var deep := smoothstep(-0.15, 0.75, (c[3] as Vector3).dot(((c[3] as Vector3) * cos(b) + (c[4] as Vector3) * sin(b))) + 0.35)   # (shaded where one turn lies on the next)
		return [p, _a(PINK, float(l[1]) * (0.35 + 0.65 * deep)), Vector2(j * float(LOBES) / nb, t * 3.2)], true, CREAM + 0.3)
	# a rolled wafer stuck in beside the tip, its spiral open at the top, and three curls of chocolate leaning on it
	var wafer := Transform3D(Basis(Vector3(0.25, 0, -1).normalized(), 0.30), Vector3(0.018, 0.722, 0.008))
	FK.into(st, wafer, func(t: SurfaceTool) -> void:
		var wc := Color(0.90, 0.66, 0.36, 0.5)
		FK.turn(t, [[0.0215, 0.0, wc], [0.0222, 0.10], [0.0218, 0.217], [0.0208, 0.2195, null, true], [0.0186, 0.2185], [0.0180, 0.170, null, true]], 22, WAFER + 0.3)
		FK.turn(t, [[0.0140, 0.170, wc], [0.0143, 0.2135], [0.0133, 0.2150, null, true], [0.0112, 0.2140], [0.0108, 0.170, null, true]], 18, WAFER + 0.6)   # (the next turn of it, inside)
		FK.turn(t, [[0.0062, 0.170, wc], [0.0064, 0.2090], [0.0050, 0.2100, null, true], [0.0, 0.2085]], 12, WAFER + 0.8)
		FK.disc(t, 0.0195, 0.171, wc.darkened(0.45), 18, true, WAFER + 0.3))
	for e: Array in [[Vector3(-0.036, 0.798, 0.030), 0.9, 0.55, 0.092, 0.0150, Color(0.27, 0.135, 0.075)], [Vector3(-0.026, 0.806, -0.034), -0.7, 0.75, 0.080, 0.0135, Color(0.47, 0.27, 0.155)], [Vector3(0.012, 0.790, 0.055), 2.5, 0.30, 0.070, 0.0125, Color(0.95, 0.88, 0.74)]]:
		_curl(st, Transform3D(Basis(Vector3.UP, e[1]) * Basis(Vector3.BACK, e[2]), e[0]), e[3], e[4], e[5])
	# sprinkles, pressed in where they fell, each in a hollow of its own: only on what faces up and out
	for i in 54:
		var t := 0.035 + 0.86 * fposmod(i * 0.61803 + 0.13, 1.0)
		var b := lerpf(-0.30, 0.85, FK.CP._h(i * 7.0 + 3.0))
		var c := _coil(t)
		var l := _lobe(t, b)
		var nrm := ((c[3] as Vector3) * cos(b) + (c[4] as Vector3) * sin(b)).normalized()
		var p: Vector3 = (c[0] as Vector3) + nrm * (float(c[1]) * float(l[0]) + 0.0044)
		var d := nrm.cross(Vector3(FK.CP._h(i * 3.0) - 0.5, FK.CP._h(i * 5.0 + 1.0) - 0.5, FK.CP._h(i * 11.0 + 2.0) - 0.5)).normalized()
		_sprinkle(st, p, d, 0.0165, 0.0062, SPRINKLES[i % 6], 0.02 * i)


# A curl of chocolate shaved off the block, its middle at xf, lying along x: a thin ribbon rolled up on itself.
static func _curl(st: SurfaceTool, xf: Transform3D, len: float, r: float, col: Color, turns := 1.4, n := 16) -> void:
	var at := func(i: int, in_: float) -> Vector3:
		var f := float(i) / n
		var rr := r * (lerpf(0.42, 1.0, f) - in_)
		return Vector3(len * 0.07 * sin(i * 0.7), cos(f * turns * TAU) * rr, sin(f * turns * TAU) * rr)
	var ends := [Vector3(-len * 0.5, 0, 0), Vector3(len * 0.5, 0, 0)]
	for face in 4:   # its outside, its inside, its two ends
		FK.grp(st, FONDANT + 0.1 + 0.2 * face)
		for i in n:
			var mid: Vector3 = (at.call(i, 0.0) as Vector3) + (at.call(i + 1, 0.0) as Vector3)
			mid.x = 0.0
			var q := []
			if face < 2:
				var t := 0.13 * face
				q = [(at.call(i, t) as Vector3) + ends[0], (at.call(i + 1, t) as Vector3) + ends[0], (at.call(i + 1, t) as Vector3) + ends[1], (at.call(i, t) as Vector3) + ends[1]]
			else:
				var e: Vector3 = ends[face - 2]
				mid = e
				q = [(at.call(i, 0.0) as Vector3) + e, (at.call(i + 1, 0.0) as Vector3) + e, (at.call(i + 1, 0.13) as Vector3) + e, (at.call(i, 0.13) as Vector3) + e]
			var c := []
			for k in 4:
				c.append([xf * (q[k] as Vector3), _a(col if face != 1 else col.darkened(0.15), 1.0), Vector2(0.0 if k == 0 or k == 3 else 1.0, i * 0.2)])
			FK.quad(st, c[0], c[1], c[2], c[3], xf.basis * (mid if face != 1 else -mid))
	FK.grp(st, FONDANT + 0.9)
	var lip := []
	for p: Vector3 in [(at.call(n, 0.0) as Vector3) + ends[0], (at.call(n, 0.13) as Vector3) + ends[0], (at.call(n, 0.13) as Vector3) + ends[1], (at.call(n, 0.0) as Vector3) + ends[1]]:
		lip.append([xf * p, _a(col.lightened(0.05), 1.0), Vector2(0.5, 0.5)])
	FK.quad(st, lip[0], lip[1], lip[2], lip[3], xf.basis * (at.call(n, 0.0) as Vector3).cross(Vector3.RIGHT) * -1.0)


static func _sprinkle(st: SurfaceTool, at: Vector3, d: Vector3, half: float, r: float, col: Color, seed: float) -> void:
	FK.sweep(st, [at - d * half, at - d * half * 0.8, at + d * half * 0.8, at + d * half], [r * 0.62, r, r, r * 0.62], col, 7, SUGAR + fposmod(seed, 0.95), Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT)


# ---------------------------------------------------------------- 172: croissants on a board, and the tiered cake

static func _croissants(k: Dictionary) -> void:
	# the board: one plank, its corners sawn round, a groove run round it for the crumbs, scrubbed pale
	var wood := FK.s(k, "h_wood")
	var c := Home.OAK.lightened(0.16)
	var d := c.darkened(0.28)
	slab(wood, Transform3D(), Home.outline(0.74, 0.48, 0.06, 9, 6), [[-1.0, 0.0, _a(d, 1.0)], [0.006, 0.0, _a(d, 1.0)], [0.0015, 0.0025, _a(c, 0.4)], [0.0, 0.007, _a(c, 0.7), true], [0.0, 0.0225, _a(c, 0.7)], [0.0012, 0.027, _a(c, 0.15), true], [0.0045, 0.0295, _a(c, 0.05)], [0.008, 0.03, _a(c, 0.2)],
			[0.027, 0.03, _a(c, 0.7), true], [0.0285, 0.0288, _a(d, 0.6), true], [0.0315, 0.0268, _a(d.darkened(0.2), 1.0)], [0.0345, 0.0268, _a(d.darkened(0.2), 1.0)], [0.0375, 0.0288, _a(d, 0.6)], [0.039, 0.03, _a(c, 0.4), true], [-0.4, 0.03, _a(c, 1.0)], [-1.0, 0.03, _a(c, 1.0)]], 0.37)
	var st := FK.s(k, "hb_bake")
	var spots := [[Vector3(-0.2, 0, -0.1), 0.2, 1.0], [Vector3(0.05, 0, -0.12), -0.15, 1.05], [Vector3(0.24, 0, -0.06), 0.4, 0.96], [Vector3(-0.12, 0, 0.12), -0.3, 1.03], [Vector3(0.14, 0, 0.12), 0.1, 0.98]]
	for i in 5:
		var s: Array = spots[i]
		FK.into(st, Transform3D(Basis(Vector3.UP, float(s[1])).scaled(Vector3.ONE * 1.5 * float(s[2])), (s[0] as Vector3) + Vector3(0, 0.0295, 0)), func(t: SurfaceTool) -> void: _croissant(t, i))
	# flakes shed on the board
	for i in 30:
		var s: Array = spots[i % 5]
		var a := i * 2.4 + 0.3
		var far := 0.075 + 0.05 * FK.CP._h(i * 3.0 + 1.0)
		var p := (s[0] as Vector3) + Vector3(cos(a) * far * 1.25, 0.0308, sin(a) * far * 0.9)
		if absf(p.x) > 0.32 or absf(p.z) > 0.19:
			continue
		var big := 0.0035 + 0.006 * pow(FK.CP._h(i * 5.0 + 2.0), 2.0)
		FK.into(st, Transform3D(Basis(Vector3.UP, a * 3.0) * Basis(Vector3.RIGHT, 0.12 * sin(a * 5.0)), p), func(t: SurfaceTool) -> void:
			FK.egg(t, Vector3(big, 0.0011, big * 0.62), Color(0.87, 0.55, 0.2, 0.55 + 0.3 * FK.CP._h(i * 9.0)), 4, 7, CRUST + 0.03 * i, func(q: Vector3) -> float: return 0.3 * sin(q.x * 5.0 + i) * cos(q.z * 4.0 + i)))


# One croissant, 0.15 long, its horns toward +z, standing on y 0: a triangle of buttered dough rolled up, so it steps down
# from its fat middle to its tips, each turn's edge running aslant round it and lifting a little.
static func _croissant(st: SurfaceTool, seed: int) -> void:
	var h := func(i: float) -> float: return FK.CP._h(i + seed * 13.0)
	var turns := [0.0, 0.235, 0.465, 0.67, 0.85, 1.0]   # (where each turn's edge is, middle to tip)
	var full := [1.02, 0.955, 0.84, 0.69, 0.52, 0.30]
	var sta := []   # [s, radius, UV.x, how brown]
	for side: float in [-1.0, 1.0]:
		var half := []
		for i in range(1, turns.size()):
			var s0: float = turns[i - 1]
			var s1: float = turns[i] + 0.022 * (float(h.call(i * 3.0 + side)) - 0.5) * (1.0 if i < 5 else 0.0)
			var r0: float = full[i - 1] * (0.0 if i == 1 else 0.865)
			var r1: float = full[i - 1] * (1.0 if i > 1 else 1.0)
			var r2: float = lerpf(full[i - 1], full[i], 0.55)
			if i == 1:
				half.append_array([[0.0, r1, 0.62], [s1 * 0.6, r1 * 1.0, 0.82], [s1 * 0.93, r2 * 1.02, 0.97], [s1, r2 * 0.975, 1.0]])
			else:
				var l := s1 - s0
				half.append_array([[s0 + l * 0.02, r0, 0.0], [s0 + l * 0.13, r0 * 1.07, 0.16], [s0 + l * 0.38, lerpf(r1, r2, 0.25), 0.45], [s0 + l * 0.7, lerpf(r1, r2, 0.72), 0.78]])
				half.append_array([[s0 + l * 0.94, r2 * 0.99, 0.97], [s1, r2 * 0.94, 1.0]] if i < 5 else [[s1 - 0.02, full[5] * 0.98, 0.95], [s1, full[5] * 0.62, 1.0]])
		if side < 0.0:
			half.reverse()
			for e: Array in half:
				sta.append([-float(e[0]), e[1], e[2]])
		else:
			sta.append_array(half.slice(1))
	var gold := Color(0.89, 0.56, 0.19)
	var nb := 16
	var bend := 1.36 + 0.16 * float(h.call(4.0))
	var at := func(i: int, j: int) -> Array:
		var s0: float = sta[i][0]
		var b := TAU * (j % nb) / nb   # (0 the outside of the bend, a quarter turn up)
		var free := smoothstep(0.1, 0.3, absf(s0)) * smoothstep(1.0, 0.85, absf(s0))
		var s := s0 + (0.024 * sin(b + 0.4) + 0.006 * sin(b * 3.0 + seed)) * free * signf(s0)
		var a := s * bend
		var c := Vector3(sin(a) * 0.066, 0.0, 0.030 - cos(a) * 0.050)
		var out := Vector3(sin(a), 0.0, -cos(a) * 1.05).normalized()
		var r := 0.0345 * float(sta[i][1]) * (1.0 + 0.028 * sin(b * 2.0 + s * 9.0 + seed) + 0.02 * sin(b * 5.0 + s * 4.0 + seed * 2.0))
		var y := r * 0.68 + sin(b) * r * (0.77 if sin(b) > 0.0 else 0.68)
		var p := c + out * cos(b) * r * 1.03 + Vector3.UP * maxf(y, 0.0)
		var brown := 0.34 + 0.40 * maxf(sin(b), 0.0) + 0.16 * absf(s0) + 0.14 * maxf(cos(b), 0.0) - 0.3 * maxf(-sin(b), 0.0)
		return [p, _a(gold, clampf(brown, 0.0, 1.0)), Vector2(sta[i][2], float(j) / nb)]
	var m := sta.size()
	FK.sheet(st, m - 1, nb, at, false, CRUST + fposmod(0.13 + seed * 0.21, 0.9))
	for e: int in [0, m - 1]:   # (the tips, closed)
		FK.grp(st, CRUST + 0.5)
		var ring := range(nb).map(func(j: int) -> Array: return at.call(e, j))
		var mid := Vector3.ZERO
		for q: Array in ring:
			mid += (q[0] as Vector3) / nb
		var way := (mid - Vector3(0, mid.y, -0.01)).normalized() * 0.5 + Vector3(0, 0, 1)
		for j in nb:
			FK.tri(st, [mid + way.normalized() * 0.0028, _a(gold, 0.95), Vector2(1.0, 0.5)], ring[j], ring[(j + 1) % nb], way)


const TIERS := [[0.36, 0.28, 13], [0.26, 0.24, 10], [0.17, 0.2, 7]]   # [radius, height, swags]
const IVORY_ICE := Color(0.985, 0.965, 0.93)
const PINK_ICE := Color(0.975, 0.66, 0.75)
const ROSE_D := Color(0.90, 0.34, 0.49)
const ROSE_L := Color(0.995, 0.76, 0.80)


# Three tiers in rolled fondant on a silver board: shells piped round every foot, a double swag hung in soft curves from
# rosette to rosette, sugar roses with leaves on top and down the front.
static func _tiers(k: Dictionary) -> void:
	var st := FK.s(k, "hb_bake")
	FK.turn(FK.s(k, "x_ware_metal"), [[0.0, 0.0, Color(0.84, 0.85, 0.88, 1.0)], [0.412, 0.0], [0.419, 0.003], [0.42, 0.012, null, true], [0.42, 0.0185], [0.4165, 0.0232], [0.41, 0.025], [0.34, 0.025]], 44, 0.2, Callable(), Callable(), 2.05, 2.45)
	var y := 0.025
	var tops := []
	for ti in 3:
		var r: float = TIERS[ti][0]
		var h: float = TIERS[ti][1]
		var n := 60 if ti == 0 else (50 if ti == 1 else 36)
		# the tier: smoothed by hand, its top edge rolled
		var prof := [[r, 0.0], [r - 0.0006, h - 0.032], [r - 0.0065, h - 0.0115], [r - 0.0165, h - 0.0025], [r - 0.032, h], [0.0, h]]
		FK.sheet(st, prof.size() - 1, n, func(i: int, j: int) -> Array:
			var a := TAU * (j % n) / n
			var rr: float = float(prof[i][0]) * (1.0 + 0.0022 * sin(a * 3.0 + ti) * (1.0 if i < 4 else 0.0))
			return [Vector3(cos(a) * rr, y + float(prof[i][1]), sin(a) * rr), _a(IVORY_ICE, 0.72 if i == 0 else 1.0), Vector2(TAU * j / n * r, float(prof[i][1]) + (r - rr))], true, FONDANT + 0.2 + 0.25 * ti)
		_shells(st, r + 0.001, y, 0.0285 if ti == 0 else 0.0255, int(TAU * r / 0.066), PINK_ICE, 0.1 + 0.2 * ti)
		# the swags, two strings to each, and what they hang from
		var ns: int = TIERS[ti][2]
		var hung := y + h - 0.047
		for i in ns:
			var a0 := TAU * i / ns + 0.12 * ti
			var a1 := TAU * (i + 1) / ns + 0.12 * ti
			_swag(st, r, a0, a1, hung, h * 0.27, 0.0105, 8, 3, PINK_ICE, 0.05 * i)
			_swag(st, r, a0, a1, hung - 0.004, h * 0.15, 0.0062, 5, 2, IVORY_ICE.lerp(PINK_ICE, 0.25), 0.05 * i + 0.4)
			_rosette(st, Vector3(cos(a0) * (r + 0.003), hung + 0.001, sin(a0) * (r + 0.003)), Vector3(cos(a0), 0.0, sin(a0)), 0.0165, PINK_ICE)
		y += h
		tops.append(y)
	_shells(st, 0.1545, y - 0.0015, 0.0235, 17, PINK_ICE, 0.7, 2.1)
	var spots := [[Vector3(0.0, y + 0.002, -0.012), 0.082, Vector3(0.05, 1, 0.12), ROSE_D], [Vector3(0.079, y + 0.001, 0.047), 0.063, Vector3(0.38, 1, 0.34), ROSE_L], [Vector3(-0.074, y + 0.001, 0.050), 0.062, Vector3(-0.38, 1, 0.36), ROSE_D],
			[Vector3(0.108, tops[1] - 0.001, 0.196), 0.063, Vector3(0.30, 0.9, 0.62), ROSE_L], [Vector3(0.196, tops[0] - 0.001, 0.274), 0.071, Vector3(0.40, 0.8, 0.62), ROSE_D], [Vector3(0.2445, tops[0] - 0.088, 0.267), 0.054, Vector3(0.68, 0.18, 0.72), ROSE_L]]
	for i in spots.size():
		var s: Array = spots[i]
		_rose(st, s[0], s[2], s[1], s[3], i)


# A piped border: shells one after another round radius r at height y, each fat and ribbed at its head and drawn out to a
# tail that the next one sits on.
static func _shells(st: SurfaceTool, r: float, y: float, s: float, n: int, col: Color, seed: float, over := 0.75) -> void:
	var per := 5
	var m := 6 if over > 1.0 else 5   # (strips across it)
	var fat := [0.52, 0.93, 1.10, 0.90, 0.66]
	var way := [0.0, 0.065, 0.27, 0.55, 0.80]   # (where along it: its head is short, its tail long)
	FK.sheet(st, n * per, m, func(i: int, j: int) -> Array:
		var q := i % per
		var a := TAU * (float((i / per) % n) + float(way[q])) / n
		var f: float = fat[q]
		var b := lerpf(-0.75 if over < 1.0 else -1.45, PI * 0.5 + over, j / float(m))
		var ridge := 1.0 if j % 2 == 0 else 0.0
		var w := s * 0.62 * f * (0.86 + 0.14 * ridge if q > 0 else 0.95)
		var p := Vector2(r + s * 0.18 + cos(b) * w * 1.05, y + s * 0.30 + sin(b) * w * 1.18)
		p.y = maxf(p.y, y + (0.0006 if over < 1.0 else -0.0125))
		return [Vector3(cos(a) * p.x, p.y, sin(a) * p.x), _a(col, 0.08 + 0.92 * smoothstep(0.55, 0.98, f) * (0.62 + 0.38 * ridge)), Vector2(j * 1.7, a * r)], false, CREAM + seed)


# A string of icing let hang between two places on a tier's side: a true hanging curve, thickest at its lowest.
static func _swag(st: SurfaceTool, r: float, a0: float, a1: float, y: float, drop: float, th: float, n: int, m: int, col: Color, seed: float) -> void:
	var pts := []
	for i in n + 1:
		var f := float(i) / n
		var a := lerpf(a0, a1, f)
		var hang := 1.0 - (cosh((f * 2.0 - 1.0) * 1.35) - 1.0) / (cosh(1.35) - 1.0)
		pts.append([a, y - drop * hang, th * (0.62 + 0.38 * sin(PI * f))])
	FK.sheet(st, n, m, func(i: int, j: int) -> Array:
		var p: Array = pts[i]
		var q: Array = pts[mini(i + 1, n)]
		var o: Array = pts[maxi(i - 1, 0)]
		var slope := Vector2((float(q[0]) - o[0]) * r, float(q[1]) - o[1]).normalized()
		var b := lerpf(-1.25, 1.25, j / float(m))
		var up := sin(b) * float(p[2])
		var a: float = float(p[0]) - slope.y * up / r
		var rr := r - th * 0.42 + cos(b) * float(p[2]) * 1.25
		return [Vector3(cos(a) * rr, float(p[1]) + slope.x * up, sin(a) * rr), _a(col, 0.35 + 0.65 * cos(b * 0.9)), Vector2(j * 0.9, (float(p[0]) - a0) * r)], false, CREAM + fposmod(seed, 0.95))


# A star of icing pressed on at `at`, standing out along d.
static func _rosette(st: SurfaceTool, at: Vector3, d: Vector3, r: float, col: Color) -> void:
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	FK.into(st, Transform3D(Basis(x, d, x.cross(d)), at), func(t: SurfaceTool) -> void:
		FK.sheet(t, 2, 12, func(i: int, j: int) -> Array:
			var ridge := 1.0 if j % 2 == 0 else 0.0
			var rr: float = [1.0, 0.70, 0.0][i] * r * (0.84 + 0.16 * ridge)
			var a := TAU * (j % 12) / 12.0 + 0.5 * i
			return [Vector3(cos(a) * rr, [-0.05, 0.60, 0.98][i] * r, sin(a) * rr), _a(col, 0.25 + 0.75 * maxf(ridge, i / 2.0)), Vector2(j * 0.5, i * 0.01)], true, CREAM + 0.6))


# A rose of rolled sugar paste: a wound bud, then petals one over the next up a spiral, the first ones wrapped tight
# about it, the last ones open, their lips turned back; two leaves under it.
static func _rose(st: SurfaceTool, at: Vector3, up: Vector3, s: float, col: Color, seed: int) -> void:
	var d := up.normalized()
	var x := d.cross(Vector3.BACK).normalized()
	FK.into(st, Transform3D(Basis(x, d, x.cross(d)) * Basis(Vector3.UP, seed * 1.3), at), func(t: SurfaceTool) -> void:
		FK.sheet(t, 4, 9, func(i: int, j: int) -> Array:   # (the bud: a strip rolled up on itself)
			var a := TAU * (j % 9) / 9.0 + i * 0.55
			var r: float = [0.13, 0.155, 0.135, 0.095, 0.0][i] * s * (1.0 + 0.16 * cos(a * 2.0 - i))
			return [Vector3(cos(a) * r, [0.20, 0.42, 0.62, 0.70, 0.60][i] * s, sin(a) * r), _a(col.darkened(0.17), [0.3, 0.6, 0.9, 1.0, 0.0][i]), Vector2(a * r, i * 0.1 * s)], true, FONDANT + 0.1)
		FK.sheet(t, 1, 10, func(i: int, j: int) -> Array:   # (the dark at its heart, between the petals)
			return [Vector3(cos(TAU * (j % 10) / 10.0) * 0.36 * s * (1 - i), 0.06 * s, sin(TAU * (j % 10) / 10.0) * 0.36 * s * (1 - i)), _a(col.darkened(0.42), 0.0), Vector2(j, i)], true, FONDANT + 0.2)
		var n := 9
		for i in n:
			var q := i / (n - 1.0)
			_petal(t, i * 2.30 + 0.25 * sin(i * 3.0 + seed), lerpf(1.35, 0.86, q), lerpf(0.19, 0.47, pow(q, 0.9)) * s, lerpf(0.72, 0.36, pow(q, 1.25)) * s, pow(q, 1.4), s, col.darkened(0.15 * (1.0 - q)), 0.05 + 0.09 * i)
		for i in 2:
			_leaf(t, 2.5 * i + 0.9 + seed, s, Color(0.50, 0.69, 0.39), 0.4 + 0.2 * i))


# One petal: `half` radians to either side of a, R out where it is fullest, h high, `open` how far its lip has turned back
# (0..1); its outside, and as much of its inside as shows.
static func _petal(st: SurfaceTool, a: float, half: float, R: float, h: float, open: float, s: float, col: Color, seed: float) -> void:
	var at := func(f: float, j: int, th: float) -> Array:
		var g := j / 5.0 * 2.0 - 1.0
		var body := sin(minf(f / 0.55, 1.0) * PI * 0.5)
		var lip := smoothstep(0.55, 1.0, f)
		var rr := R * lerpf(0.45, 1.0, body) + open * s * (0.10 * f + 0.17 * lip) - 0.06 * R * g + s * 0.018 * lip - th   # (one edge tucked in, the other laid over)
		var y := h * (f - 0.10 * open * lip) * (1.0 - 0.22 * g * g * f) + s * 0.012 * sin(g * 5.0 + seed * 30.0) * lip - 0.02 * s
		var b := a + g * half * lerpf(0.62, 1.0, body) * (1.0 - 0.16 * lip)
		return [Vector3(cos(b) * rr, y, sin(b) * rr), _a(col.lightened(0.16 * lip), 0.45 + 0.55 * lip), Vector2(g * R * half, f * h)]
	var th := s * 0.022
	FK.sheet(st, 3, 5, func(i: int, j: int) -> Array: return at.call([0.0, 0.42, 0.80, 1.0][i], j, 0.0), true, FONDANT + seed)
	FK.sheet(st, 3, 5, func(i: int, j: int) -> Array: return at.call([1.0, 0.76, 0.40, 0.08][i], j, 0.0 if i == 0 else th), true, FONDANT + seed)


# A sugar leaf from under a rose, folded along its rib, its tip turned up.
static func _leaf(st: SurfaceTool, a: float, s: float, col: Color, seed: float) -> void:
	for face: float in [0.0, 1.0]:
		var nc := 4 if face < 0.5 else 2
		FK.sheet(st, 4, nc, func(i: int, j: int) -> Array:
			var f := i / 4.0
			var g := j * 2.0 / nc - 1.0
			var w: float = s * 0.23 * [0.5, 0.96, 1.0, 0.62, 0.0][i] * g
			var along := s * lerpf(0.38, 1.12, f)
			var y := s * (0.09 + 0.10 * sin(PI * f * 0.8) + 0.05 * absf(g) + 0.012 * sin(f * 14.0) * absf(g)) - face * s * 0.02 * (0.0 if absf(g) > 0.9 or i == 4 else 1.0)
			return [Vector3(cos(a) * along - sin(a) * w, y, sin(a) * along + cos(a) * w), _a(col.darkened(0.14 * (1.0 - absf(g))), 0.6 + 0.4 * absf(g)), Vector2(w, along)], face > 0.5, FONDANT + seed)


# ---------------------------------------------------------------- 171: the stand mixer
const MINT := Color(0.52, 0.81, 0.725)
const CREAMY := Color(0.94, 0.915, 0.85)
const CHROME := Color(0.86, 0.875, 0.90, 1.0)
const STEEL := Color(0.80, 0.81, 0.83, 1.0)
const DARK := Color(0.07, 0.072, 0.078, 0.0)
const BOWL := Vector3(0, 0.5, 0.16)


# Its parts are drawn where they stand (their wear goes by height), each moving one under a node at its own pivot.
static func _mixer(root: Node3D) -> void:
	put(root, "stand_mixer", _mixer_body)
	for part: Array in [["Head", Vector3(0, 1.34, -0.02), _mixer_head], ["Beater", Vector3(0, 1.2, 0.16), _mixer_beater]]:
		var n := Node3D.new()
		n.name = part[0]
		n.position = part[1]
		root.add_child(n)
		put(n, "stand_mixer_" + str(part[0]), part[2])
		for c: Node3D in n.get_children():
			c.position = -(part[1] as Vector3)


# A plain slab of a box, its far side left open (it lies on something): c its middle, s its size, out the way it stands out.
static func _bar6(st: SurfaceTool, c: Vector3, s: Vector3, bas: Basis, col: Color, seed := 0.1) -> void:
	for f in 5:
		var ax: int = [2, 0, 0, 1, 1][f]
		var sg: float = [1.0, 1.0, -1.0, 1.0, -1.0][f]
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		var q := []
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p := Vector3.ZERO
			p[ax] = sg
			p[u] = e.x
			p[v] = e.y
			p *= s * 0.5
			q.append([c + bas * p, col, Vector2(p[u], p[v] + 5.0)])   # (5: a cast piece, for x_ware_metal)
		var out := Vector3.ZERO
		out[ax] = sg
		FK.grp(st, seed)
		FK.quad(st, q[0], q[1], q[2], q[3], bas * out)


# Round pressed or turned metal standing out along d from `at`: prof as FK.turn's.
static func _spun(st: SurfaceTool, at: Vector3, d: Vector3, prof: Array, n: int, v := 5.0) -> void:
	Ware.as_v(st, Transform3D(Ware._toward(d), at), v, func(t: SurfaceTool) -> void: FK.turn(t, prof, n, 0.2))


static func _mixer_body(k: Dictionary) -> void:
	var en := FK.s(k, "x_ware_enamel")
	var st := FK.s(k, "x_ware_metal")
	var rb := FK.s(k, "x_ware_rubber")
	var col := _a(MINT, 1.0)
	var rub := _a(MINT, 0.25)
	# the foot: a heavy casting on four rubber pads, a step round it
	for sx: float in [-1.0, 1.0]:
		for z: float in [-0.32, 0.36]:
			FK.into(rb, Transform3D(Basis(), Vector3(sx * 0.235, 0, z)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 0.0, Color(0.10, 0.10, 0.11, 0.0)], [0.036, 0.0], [0.040, 0.004], [0.036, 0.018]], 10))
	slab(en, Transform3D(Basis(), Vector3(0, 0, 0.02)), Home.outline(0.62, 0.86, 0.11, 3, 5), [[-1.0, 0.013, _a(MINT.darkened(0.45), 1.0)], [0.007, 0.013, _a(MINT.darkened(0.3), 1.0)], [0.0, 0.021, rub], [0.0, 0.046, col], [0.003, 0.056, rub], [0.010, 0.0625, rub], [0.021, 0.065, col],
			[0.034, 0.066, col, true], [0.040, 0.068, rub], [0.044, 0.0765, rub], [0.052, 0.080, col], [-0.55, 0.0815, col], [-1.0, 0.082, col]])
	# the column: one casting, spreading at its foot, flat at the back where its plates are, narrowing to the head
	var ol := Home.outline(0.42, 0.355, 0.115, 2, 5)
	var rise := [[0.0, 0.074, rub], [0.0025, 0.082, col], [0.016, 0.102, col], [0.0265, 0.140, col], [0.029, 0.24, col], [0.031, 1.02, col], [0.036, 1.14, col], [0.044, 1.2, col], [0.054, 1.226, rub], [0.066, 1.2335, col], [0.098, 1.2365, col, true], [0.103, 1.244, col], [0.103, 1.285, col]]
	slab(en, Transform3D(Basis(), Vector3(0, 0, -0.2475)), ol, rise)
	Ware.as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.sweep(q, ol.map(func(o: Array) -> Vector3: return Vector3((o[0] as Vector2).x * 0.966, 0.0835, (o[0] as Vector2).y * 0.96 - 0.2475)) + [Vector3((ol[0][0] as Vector2).x * 0.966, 0.0835, (ol[0][0] as Vector2).y * 0.96 - 0.2475)], range(ol.size() + 1).map(func(_i): return 0.011), CHROME, 5, 0.0, Vector3.UP, false))
	_mixer_back(k)
	_mixer_lift(k)
	_mixer_panel(k)
	# the bowl: spun steel, brushed round, on a foot, its lip rolled; batter in it
	var sc := STEEL
	var prof := [[0.0, 0.004], [0.098, 0.004], [0.101, 0.0, null, true], [0.118, 0.0], [0.121, 0.004], [0.119, 0.0125, null, true], [0.137, 0.0165], [0.162, 0.0265], [0.185, 0.0425], [0.205, 0.065], [0.2215, 0.0945], [0.2345, 0.131], [0.245, 0.177], [0.2585, 0.265], [0.2685, 0.385], [0.2705, 0.4015, null, true], [0.279, 0.4035], [0.2865, 0.4085], [0.2875, 0.4155],
			[0.281, 0.4205], [0.2715, 0.4195], [0.2655, 0.411, null, true], [0.2585, 0.32], [0.24, 0.255]]
	prof[0].append(sc)
	FK.into(st, Transform3D(Basis(), BOWL), func(t: SurfaceTool) -> void: FK.turn(t, prof, 32, 0.35, Callable(), Callable(), 2.0, 2.62))
	FK.into(FK.s(k, "hb_bake"), Transform3D(Basis(), BOWL), func(t: SurfaceTool) -> void:
		FK.sheet(t, 6, 26, func(i: int, j: int) -> Array:
			var a := TAU * (j % 26) / 26.0
			var f := i / 6.0
			var r := 0.2545 * (1.0 - f)
			var fold := 0.5 + 0.5 * cos(a * 2.0 + f * 11.0)   # (drawn into folds by the beater)
			var y := 0.283 + 0.006 * smoothstep(1.0, 0.86, 1.0 - f) + 0.013 * fold * sin(PI * clampf(f * 1.15, 0.0, 1.0)) + 0.012 * f
			return [Vector3(cos(a) * r, y, sin(a) * r), _a(Color(0.97, 0.87, 0.64), 0.25 + 0.75 * fold), Vector2(f * 5.0, a * 0.4)], true, CREAM + 0.5))
	# its handle, riveted on
	var ang := 0.93
	var d := Vector3(cos(ang), 0, sin(ang))
	var hold := []
	for i in 13:
		var a := lerpf(-PI * 0.5, PI * 0.5, i / 12.0)
		var c := signf(sin(a)) * pow(absf(sin(a)), 0.75)
		hold.append(BOWL + d * (0.243 + 0.09 * pow(cos(a), 0.55) + 0.012 * (i / 12.0)) + Vector3(0, 0.262 + c * 0.07, 0))
	Ware.as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.sweep(q, hold, range(13).map(func(i: int) -> Vector2: return Vector2(0.0145, 0.0068) if i > 1 and i < 11 else Vector2(0.017, 0.0055)), CHROME, 8, 0.2, d.cross(Vector3.UP)))
	for sy: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			Ware.rivet(st, BOWL + d.rotated(Vector3.UP, e * 0.028) * (0.254 + 0.010 * sy) + Vector3(0, 0.262 + sy * 0.082, 0), d, 0.0062, CHROME, false, 8)


# The column's back: a service plate held by four screws with louvers pressed in it, a blank rating plate, and the cord,
# from its boot up to the hooks it is wound on, the plug tucked in.
static func _mixer_back(k: Dictionary) -> void:
	var en := FK.s(k, "x_ware_enamel")
	var st := FK.s(k, "x_ware_metal")
	var rb := FK.s(k, "x_ware_rubber")
	var back := Basis(Vector3.UP, PI)
	var z := -0.3963   # (the flat of its back)
	var c := Vector3(0, 0.955, z - 0.001)
	slab(en, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), c), Home.outline(0.196, 0.25, 0.022, 1, 3), [[0.0, 0.0, _a(MINT, 0.3)], [0.0, 0.0035, _a(MINT, 0.3)], [0.002, 0.0055, _a(MINT, 0.3)], [0.005, 0.0058, _a(MINT, 1.0)], [-1.0, 0.0058, _a(MINT, 1.0)]])
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			Ware.rivet(st, c + Vector3(sx * 0.083, sy * 0.110, -0.0062), Vector3.FORWARD, 0.0078, CHROME, true, 8)
	for i in 6:   # (louvers: a dark slot under a lip pressed out over it)
		var y := c.y + 0.066 - i * 0.026
		_bar6(rb, Vector3(0, y - 0.0068, z - 0.0066), Vector3(0.128, 0.0085, 0.0014), back, DARK)
		var lip := []
		for j in 6:
			var t := j / 5.0
			lip.append(Vector3(lerpf(-0.068, 0.068, t), y, z - 0.0055))
		FK.sweep(en, lip, range(6).map(func(j: int) -> Vector2: return Vector2(0.0066, 0.0082) * (0.25 + 0.75 * pow(sin(PI * clampf(j / 5.0, 0.03, 0.97)), 0.35))), _a(MINT, 0.75), 5, 0.0, Vector3.UP)
	# the rating plate: aluminium, its lines too small to read
	var rc := Vector3(0, 0.36, z)
	_bar6(st, rc + Vector3(0, 0, -0.001), Vector3(0.092, 0.056, 0.0030), back, _a(CHROME, 1.0))
	for i in 4:
		_bar6(rb, rc + Vector3(0.010 * (i % 2), 0.0165 - i * 0.0105, -0.0025), Vector3(0.066 - 0.018 * (i % 2), 0.0028, 0.0008), back, Color(0.2, 0.2, 0.22, 0.0))
	for sx: float in [-1.0, 1.0]:
		Ware.rivet(st, rc + Vector3(sx * 0.0405, 0, -0.0024), Vector3.FORWARD, 0.0034, CHROME, false, 6)
	# two hooks, and the cord wound round them
	var black := Color(0.115, 0.115, 0.125, 0.0)
	for sy: float in [-1.0, 1.0]:
		var at := Vector3(0, 0.635 + sy * 0.075, z)
		_spun(en, at + Vector3(0, 0, 0.002), Vector3.FORWARD, [[0.021, 0.0, _a(CREAMY, 1.0)], [0.021, 0.030], [0.0275, 0.034, _a(CREAMY, 0.3)], [0.0275, 0.040], [0.022, 0.044, _a(CREAMY, 0.5)], [0.0, 0.045, _a(CREAMY, 1.0)]], 12)
	var cord := [Vector3(0.095, 0.215, z + 0.010), Vector3(0.095, 0.215, z - 0.016), Vector3(0.0945, 0.235, z - 0.026), Vector3(0.090, 0.30, z - 0.0185), Vector3(0.076, 0.42, z - 0.0105), Vector3(0.052, 0.52, z - 0.0095)]
	for i in 25:   # (three turns up over the top hook and down under the lower one, each lying beside the last)
		var t := i / 24.0
		var a := -0.75 + TAU * 2.55 * t
		var r := 0.0298 + 0.0135 * fposmod(a + 0.75, TAU) / TAU * 0.0 + 0.0125 * floorf((a + 0.75) / TAU + 0.02)
		var s := signf(sin(a)) if absf(sin(a)) > 0.02 else 0.0
		cord.append(Vector3(cos(a) * r, 0.635 + s * 0.075 + sin(a) * r, z - 0.0105 - 0.008 * floorf((a + 0.75) / TAU + 0.02) * 0.35))
	cord.append_array([Vector3(-0.057, 0.60, z - 0.014), Vector3(-0.066, 0.575, z - 0.014)])
	FK.sweep(rb, cord, range(cord.size()).map(func(_i): return 0.0062), black, 6, 0.3, Vector3.BACK)
	_spun(rb, Vector3(0.095, 0.215, z + 0.004), Vector3.FORWARD, [[0.0165, 0.0, black], [0.0165, 0.006], [0.0125, 0.008], [0.0135, 0.011], [0.0105, 0.013], [0.0115, 0.016], [0.0085, 0.018], [0.007, 0.024]], 12)
	var plug := Vector3(-0.072, 0.545, z - 0.0145)   # (hanging by its cord)
	var ph := Basis(Vector3.BACK, 0.16)
	FK.chunk(rb, plug, Vector3(0.030, 0.046, 0.022), 0.0065, black.lightened(0.04), ph, 0.3, 2)
	_spun(rb, plug + ph * Vector3(0, 0.022, 0), ph * Vector3.UP, [[0.010, 0.0, black], [0.0095, 0.004], [0.0075, 0.005], [0.0085, 0.0085], [0.0068, 0.0095], [0.0072, 0.014], [0.0, 0.015]], 8)
	for sx: float in [-1.0, 1.0]:
		_bar6(st, plug + ph * Vector3(sx * 0.0075, -0.031, 0), Vector3(0.0022, 0.018, 0.0075), ph, CHROME)
		_bar6(st, plug + ph * Vector3(sx * 0.0075, -0.031, 0), Vector3(0.0022, 0.018, 0.0075), ph * Basis(Vector3.UP, PI), CHROME)


# Points along a soft curve through pts, one more between each two.
static func _round(pts: Array, n: int) -> Array:
	var out := []
	var m := pts.size()
	for i in m - 1:
		out.append(pts[i])
		for j in n:
			out.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, m - 1)], (j + 1.0) / (n + 1.0)))
	out.append(pts[m - 1])
	return out


# The bowl's lift: a carriage on two bright rods, its arms round the bowl to the pins it sits on; the wheel that winds it.
static func _mixer_lift(k: Dictionary) -> void:
	var en := FK.s(k, "x_ware_enamel")
	var st := FK.s(k, "x_ware_metal")
	var col := _a(MINT, 1.0)
	for sx: float in [-1.0, 1.0]:
		FK.into(st, Transform3D(Basis(), Vector3(sx * 0.075, 0.55, -0.094)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 0.0, CHROME], [0.011, 0.0], [0.0125, 0.002], [0.0125, 0.478], [0.0, 0.48]], 10, 0.2, Callable(), Callable(), 2.1, 2.3))
		for y: float in [0.56, 1.02]:
			Home.plank(en, Vector3(sx * 0.075, y, -0.101), Vector3(0.046, 0.036, 0.036), 0.007, col)
			Ware.rivet(st, Vector3(sx * 0.075, y, -0.0828), Vector3.BACK, 0.0068, CHROME, true, 8)
	Home.plank(en, Vector3(0, 0.775, -0.098), Vector3(0.25, 0.105, 0.054), 0.014, col, 0, 0.1, Basis(), 2)
	for sx: float in [-1.0, 1.0]:
		var arm := _round([Vector3(sx * 0.085, 0.775, -0.100), Vector3(sx * 0.18, 0.775, -0.094), Vector3(sx * 0.252, 0.776, -0.045), Vector3(sx * 0.294, 0.778, 0.05), Vector3(sx * 0.3045, 0.78, 0.155), Vector3(sx * 0.2965, 0.78, 0.235), Vector3(sx * 0.279, 0.78, 0.295)], 1)
		FK.sweep(en, arm, range(arm.size()).map(func(i: int) -> Vector2: return Vector2(lerpf(0.036, 0.0225, smoothstep(0.0, 5.0, i)), lerpf(0.0225, 0.0165, smoothstep(0.0, 5.0, i))) * (1.0 + 0.16 * smoothstep(10.0, 12.0, i))), col, 10, 0.0, Vector3.UP)
		# a pin through its end, and the ears the bowl hangs by
		_spun(st, Vector3(sx * 0.283, 0.796, 0.272), Vector3.UP, [[0.0125, 0.0, CHROME], [0.0125, 0.006], [0.0075, 0.0065], [0.0075, 0.021], [0.005, 0.0245], [0.0, 0.025]], 12)
		Ware.as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void: Home.plank(q, Vector3(sx * 0.281, 0.8045, 0.18), Vector3(0.05, 0.007, 0.052), 0.0025, CHROME))
		Ware.rivet(st, Vector3(sx * 0.300, 0.808, 0.18), Vector3.UP, 0.0085, CHROME, true, 8)
	# the wheel, on the right: a round rim, three spokes, a black knob to turn it by
	var c := Vector3(0.246, 0.56, -0.232)
	var rim := []
	for i in 23:
		rim.append(c + Vector3(0, cos(TAU * i / 22.0), sin(TAU * i / 22.0)) * 0.082)
	Ware.as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.sweep(q, rim, range(23).map(func(_i): return 0.0088), CHROME, 5, 0.2, Vector3.RIGHT, false))
	_spun(st, Vector3(0.176, 0.56, -0.232), Vector3.RIGHT, [[0.031, 0.0, CHROME], [0.031, 0.007], [0.0265, 0.0095], [0.0135, 0.0105], [0.0135, 0.052], [0.0205, 0.056], [0.0215, 0.076], [0.017, 0.082], [0.0, 0.0845]], 12)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var d := Vector3(0, cos(a), sin(a))
		Ware.as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.sweep(q, [c + d * 0.014, c + d * 0.045 - Vector3(0.004, 0, 0), c + d * 0.08], [Vector2(0.0085, 0.0055), Vector2(0.0058, 0.0048), Vector2(0.0075, 0.0055)], CHROME, 8, 0.2, Vector3.RIGHT.cross(d), false))
	_spun(st, c + Vector3(0.004, 0.082 * cos(0.5), 0.082 * sin(0.5)), Vector3.RIGHT, [[0.0062, 0.0, CHROME], [0.0062, 0.014]], 8)
	_spun(FK.s(k, "x_ware_rubber"), c + Vector3(0.014, 0.082 * cos(0.5), 0.082 * sin(0.5)), Vector3.RIGHT, [[0.0098, 0.0, Color(0.13, 0.13, 0.14, 0.4)], [0.0165, 0.010], [0.0185, 0.024], [0.015, 0.038], [0.0, 0.0445]], 12)


# The controls, on its left: a cream plate, a dial with its marks, a green button and a red one.
static func _mixer_panel(k: Dictionary) -> void:
	var en := FK.s(k, "x_ware_enamel")
	var st := FK.s(k, "x_ware_metal")
	var rb := FK.s(k, "x_ware_rubber")
	var c := Vector3(-0.1785, 1.0, -0.2475)
	var left := Basis(Vector3.FORWARD, Vector3.LEFT, Vector3.UP)
	slab(en, Transform3D(left, c), Home.outline(0.146, 0.236, 0.02, 1, 3), [[0.0, 0.0, _a(CREAMY, 0.3)], [0.0, 0.010, _a(CREAMY, 0.3)], [0.003, 0.0135, _a(CREAMY, 0.3)], [0.007, 0.0142, _a(CREAMY, 1.0)], [-1.0, 0.0142, _a(CREAMY, 1.0)]])
	var face := c + Vector3(-0.0142, 0, 0)
	for sz: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			Ware.rivet(st, face + Vector3(0, sy * 0.106, sz * 0.061), Vector3.LEFT, 0.0052, CHROME, true, 8)
	var dial := face + Vector3(0, 0.038, 0)
	_spun(st, dial, Vector3.LEFT, [[0.041, 0.0, CHROME], [0.041, 0.004], [0.037, 0.0062], [0.030, 0.0064]], 24)
	_spun(rb, dial, Vector3.LEFT, [[0.030, 0.003, Color(0.10, 0.10, 0.11, 0.0)], [0.0285, 0.024], [0.0255, 0.0285], [0.0, 0.0295]], 22)
	_bar6(rb, dial + Vector3(-0.0305, 0.007, 0.0), Vector3(0.0065, 0.036, 0.009), Basis(Vector3.UP, -PI * 0.5), Color(0.15, 0.15, 0.16, 0.0))
	_bar6(en, dial + Vector3(-0.0356, 0.0165, 0.0), Vector3(0.0024, 0.013, 0.0012), Basis(Vector3.UP, -PI * 0.5), _a(CREAMY, 1.0))
	for i in 7:   # (its marks)
		var a := lerpf(-2.2, 2.2, i / 6.0)
		var d := Vector3(0, cos(a), sin(a))
		_bar6(rb, dial + d * 0.0505 + Vector3(-0.0006, 0, 0), Vector3(0.0032, 0.011 if i % 3 == 0 else 0.0068, 0.0018), Basis(Vector3.RIGHT, a) * Basis(Vector3.UP, -PI * 0.5), Color(0.16, 0.17, 0.18, 0.0))
	for e: Array in [[0.030, Color(0.16, 0.62, 0.28)], [-0.030, Color(0.84, 0.10, 0.10)]]:
		var at := face + Vector3(0, -0.062, e[0])
		_spun(st, at, Vector3.LEFT, [[0.0205, 0.0, CHROME], [0.0205, 0.005], [0.0175, 0.0072], [0.0150, 0.0072]], 16)
		_spun(en, at, Vector3.LEFT, [[0.0150, 0.002, _a(e[1], 1.0)], [0.0148, 0.0115], [0.0120, 0.0145], [0.0, 0.0155]], 16)


# The head's outline at z (metres): [half its width, how high over its seam, how deep under it].
const HEAD_AT := [[-0.366, 0.050, 0.040, 0.034], [-0.362, 0.088, 0.066, 0.056], [-0.345, 0.128, 0.092, 0.080], [-0.312, 0.156, 0.109, 0.098], [-0.26, 0.176, 0.119, 0.108], [-0.17, 0.188, 0.1255, 0.113], [-0.05, 0.190, 0.1265, 0.114], [0.07, 0.186, 0.1225, 0.112], [0.16, 0.176, 0.1145, 0.108], [0.22, 0.162, 0.1045, 0.099], [0.262, 0.143, 0.0915, 0.086], [0.288, 0.118, 0.0750, 0.069], [0.302, 0.086, 0.0550, 0.048], [0.306, 0.050, 0.0340, 0.028]]
const SEAM := 1.336


static func _mixer_head(k: Dictionary) -> void:
	var en := FK.s(k, "x_ware_enamel")
	var st := FK.s(k, "x_ware_metal")
	var rb := FK.s(k, "x_ware_rubber")
	var col := _a(MINT, 1.0)
	var m := HEAD_AT.size()
	var skin := func(i: int, a: float, off: float) -> Vector3:
		var h: Array = HEAD_AT[i]
		var c := cos(a)
		var s := sin(a)
		var x := signf(c) * pow(absf(c), 0.78) * (float(h[1]) + off)
		var y := signf(s) * pow(absf(s), 0.78) * (float(h[2] if s > 0.0 else h[3]) + off)
		return Vector3(x, SEAM + y, h[0])
	# two castings: the lid over the works and the tray under it, a groove between them
	var n := 18
	for half: Array in [[0.008, PI - 0.008, 1.0], [PI + 0.008, TAU - 0.008, 0.0]]:
		FK.sheet(en, m - 1, n, func(i: int, j: int) -> Array:
			var a := lerpf(half[0], half[1], float(j) / n)
			var p: Vector3 = skin.call(i, a, 0.0)
			return [p, _a(MINT.lightened(0.02 * float(half[2])), 0.35 if j == 0 or j == n else 1.0), Vector2(j, i)], false, 0.2)
		for e: int in [0, m - 1]:
			FK.grp(en, 0.2)
			var mid := Vector3(0, SEAM + (0.018 if half[2] > 0.5 else -0.016), float(HEAD_AT[e][0]) + (-0.0015 if e == 0 else 0.0015))
			for j in n:
				FK.tri(en, [mid, col, Vector2.ZERO], [skin.call(e, lerpf(half[0], half[1], float(j) / n), 0.0), col, Vector2.ZERO], [skin.call(e, lerpf(half[0], half[1], float(j + 1) / n), 0.0), col, Vector2.ZERO], Vector3(0, 0, -1.0 if e == 0 else 1.0))
	var ring := []
	for i in m:
		ring.append(Vector3(float(HEAD_AT[i][1]), SEAM, HEAD_AT[i][0]))
	for i in m:
		ring.append(Vector3(-float(HEAD_AT[m - 1 - i][1]), SEAM, HEAD_AT[m - 1 - i][0]))
	ring.append(ring[0])
	# a bright band let in along the seam
	Ware.as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.sweep(q, ring, range(ring.size()).map(func(_i): return Vector2(0.0056, 0.0036)), CHROME, 6, 0.2, Vector3.UP, false))
	# screws along the lid, an oiler on top, a badge either side, the hub in its nose and the breather at its back
	for sx: float in [-1.0, 1.0]:
		for i: int in [3, 8]:
			var p: Vector3 = skin.call(i, 0.36 if sx > 0.0 else PI - 0.36, 0.0)
			Ware.rivet(st, p, Vector3(sx, 0.30, 0.0 if i < 9 else 0.25).normalized(), 0.0085, CHROME, true, 8)
		_badge(k, Vector3(sx * 0.1875, SEAM + 0.050, -0.055), sx)
	_spun(st, Vector3(0, SEAM + 0.1215, -0.16), Vector3.UP, [[0.0235, 0.0, CHROME], [0.0235, 0.007], [0.019, 0.0095], [0.0125, 0.0098], [0.0125, 0.015], [0.0, 0.0165]], 16)
	var nose := Vector3(0, SEAM + 0.0, 0.3005)
	_spun(st, nose, Vector3.BACK, [[0.044, -0.004, CHROME], [0.044, 0.0075], [0.040, 0.0105], [0.034, 0.0112]], 26)
	_spun(en, nose, Vector3.BACK, [[0.034, 0.006, _a(CREAMY, 0.4)], [0.033, 0.0135, _a(CREAMY, 0.5)], [0.028, 0.0165, _a(CREAMY, 1.0)], [0.0, 0.0185, _a(CREAMY, 1.0)]], 22)
	_spun(st, Vector3(0.063, SEAM + 0.030, 0.262), Vector3(0.62, 0.25, 0.74).normalized(), [[0.0085, 0.0, CHROME], [0.0085, 0.016], [0.0145, 0.018], [0.0145, 0.031], [0.0118, 0.034], [0.0, 0.0345]], 10)
	var tail := Vector3(0, SEAM + 0.004, -0.3655)
	_spun(rb, tail, Vector3.FORWARD, [[0.052, -0.004, DARK], [0.050, 0.0022], [0.0, 0.0022]], 24)
	_spun(st, tail, Vector3.FORWARD, [[0.060, -0.010, CHROME], [0.060, 0.0062], [0.0565, 0.009], [0.0515, 0.009], [0.050, 0.002]], 28)
	for i in 5:
		var y := (i - 2) * 0.0178
		var wide := 2.0 * sqrt(maxf(0.0505 * 0.0505 - y * y, 0.0))
		_bar6(st, tail + Vector3(0, y, -0.0045), Vector3(wide, 0.0068, 0.0062), Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.32), CHROME)
	# the collar the beater turns in
	FK.into(st, Transform3D(Basis(), Vector3(0, 0, 0.16)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 1.1905, CHROME], [0.036, 1.1905], [0.040, 1.1945], [0.040, 1.2045, null, true], [0.070, 1.2055], [0.0755, 1.2095], [0.0765, 1.2185, null, true], [0.0855, 1.2195], [0.0885, 1.2235], [0.0885, 1.242]], 26, 0.2, Callable(), Callable(), 2.1, 2.5))


# A cream oval in a bright rim, a little cake on it: nobody's name.
static func _badge(k: Dictionary, at: Vector3, sx: float) -> void:
	var st := FK.s(k, "x_ware_metal")
	var out := Vector3(sx, 0.32, 0.0).normalized()
	var bas := Basis(Vector3.UP.cross(out).normalized(), out.cross(Vector3.UP.cross(out).normalized()).normalized(), out)
	var oval := func(f: float, z: float, a: float) -> Vector3: return at + bas * Vector3(cos(a) * 0.052 * f, sin(a) * 0.0305 * f, z)
	FK.sheet(FK.s(k, "x_ware_enamel"), 1, 20, func(i: int, j: int) -> Array: return [oval.call(1.0 - i, 0.0042, TAU * (j % 20) / 20.0), _a(CREAMY, 1.0), Vector2(j, i)], false, 0.3)
	var rim := range(21).map(func(j: int) -> Vector3: return oval.call(1.0, 0.0022, TAU * j / 20.0))
	Ware.as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.sheet(q, 1, 20, func(i: int, j: int) -> Array: return [oval.call(1.03, [0.0022, -0.021][i], TAU * (j % 20) / 20.0), CHROME, Vector2(j, i)], true, 0.2))   # (its edge, down into the head)
	Ware.as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.sweep(q, rim, range(21).map(func(_i): return Vector2(0.0038, 0.0062)), CHROME, 5, 0.2, bas.y, false))
	# the cake on it: a case, a round of frosting, a star of sugar
	var sugar := _a(Color(0.86, 0.63, 0.22), 1.0)
	for part: Array in [[[Vector2(-0.0115, -0.0185), Vector2(0.0115, -0.0185), Vector2(0.0160, -0.0010), Vector2(-0.0160, -0.0010)], MINT.darkened(0.25)],
			[[Vector2(-0.0195, 0.0008), Vector2(0.0195, 0.0008), Vector2(0.0165, 0.0085), Vector2(0.0070, 0.0145), Vector2(-0.0070, 0.0145), Vector2(-0.0165, 0.0085)], MINT.darkened(0.25)],
			[[Vector2(0.0042, 0.0195), Vector2(0.0, 0.0237), Vector2(-0.0042, 0.0195), Vector2(0.0, 0.0153)], sugar]]:
		var ring: Array = part[0]
		for m in range(1, ring.size() - 1):
			var c := []
			for v: Vector2 in [ring[0], ring[m], ring[m + 1]]:
				c.append([at + bas * Vector3(v.x, v.y, 0.0050), _a(part[1], 1.0), v])
			FK.grp(FK.s(k, "x_ware_enamel"), 0.3)
			FK.tri(FK.s(k, "x_ware_enamel"), c[0], c[1], c[2], out)


# The beater: a flat paddle of cast aluminum, ribs across it, pinned on its shaft.
static func _mixer_beater(k: Dictionary) -> void:
	var st := FK.s(k, "x_ware_metal")
	var ax := Vector3(0, 0, 0.16)
	var cast := Color(0.80, 0.815, 0.84, 1.0)
	FK.into(st, Transform3D(Basis(), ax), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 1.066, CHROME], [0.0195, 1.066], [0.0215, 1.070], [0.0215, 1.112], [0.0185, 1.1165, null, true], [0.0130, 1.118], [0.0130, 1.196]], 16, 0.2, Callable(), Callable(), 2.1, 2.4))
	Ware.as_v(st, Transform3D(), 5.0, func(q: SurfaceTool) -> void:
		FK.sweep(q, [ax + Vector3(-0.030, 1.094, 0), ax + Vector3(0.030, 1.094, 0)], [0.0048, 0.0048], CHROME, 8, 0.2, Vector3.UP)
		var frame := []
		for e: Array in [[0.0, 1.062], [0.052, 1.052], [0.096, 1.022], [0.116, 0.972], [0.119, 0.915], [0.108, 0.858], [0.080, 0.812], [0.042, 0.787], [0.0, 0.779]]:
			frame.append(ax + Vector3(e[0], e[1], 0))
		for i in range(7, 0, -1):
			frame.append(Vector3(-(frame[i] as Vector3).x, (frame[i] as Vector3).y, 0.16))
		frame.append(frame[0])
		frame = _round(frame, 1)
		FK.sweep(q, frame, range(frame.size()).map(func(_i): return Vector2(0.0125, 0.0066)), cast, 6, 0.2, Vector3.BACK, false)
		FK.sweep(q, [ax + Vector3(0, 1.07, 0), ax + Vector3(0, 0.92, 0), ax + Vector3(0, 0.782, 0)], [Vector2(0.0098, 0.0090), Vector2(0.0072, 0.0072), Vector2(0.0082, 0.0075)], cast, 8, 0.2, Vector3.BACK, false)
		for sx: float in [-1.0, 1.0]:
			for e: Array in [[1.025, 0.965, 0.112], [0.962, 0.892, 0.114], [0.898, 0.832, 0.090]]:
				FK.sweep(q, [ax + Vector3(0, e[0], 0), ax + Vector3(sx * float(e[2]) * 0.5, lerpf(e[0], e[1], 0.45), 0), ax + Vector3(sx * float(e[2]), e[1], 0)], [Vector2(0.0075, 0.0052), Vector2(0.0062, 0.0042), Vector2(0.0075, 0.0052)], cast, 6, 0.2, Vector3.BACK, false))


# ---------------------------------------------------------------- 173: the backs of the bookshelves
const BACK_OAK := Color(0.585, 0.405, 0.255)
const NAIL_IRON := Color(0.17, 0.155, 0.145)
const GILT := Color(1.0, 0.80, 0.40)


# bookshelves.gd's pieces from behind: built in that file's own places (before its `shift`), nothing past their outlines.
static func shelf_back(root: Node3D, type_name: String, shift: Vector3) -> void:
	var how := {"plain": _back_plain, "modern": _back_steel if type_name.begins_with("bookcase") else _back_white, "holy": _back_holy}
	var st := type_name.get_slice("_", 2)
	if not how.has(st):
		return
	var n := Node3D.new()
	n.name = "Back"
	n.position = shift
	root.add_child(n)
	var tall := type_name.begins_with("bookcase")
	put(n, type_name + "_back", func(k: Dictionary) -> void: (how[st] as Callable).call(k, tall))


# Oak: wide boards let in behind a pegged and screwed frame, nailed to every shelf, each board its own piece of tree.
static func _back_plain(k: Dictionary, tall: bool) -> void:
	var w := FK.s(k, "h_wood")
	var iron := FK.s(k, "x_iron")
	var brass := FK.s(k, "x_ware_metal")
	var top := 1.9 if tall else 0.84
	var y0 := 0.072
	var y1 := top - 0.0795
	var x := -0.47
	var shelves := [0.573, 1.433] if tall else [0.483]
	var wide := [0.172, 0.138, 0.166, 0.149, 0.176, 0.139]
	for i in 6:
		var wd: float = wide[i]
		var c := BACK_OAK.darkened(0.10 + 0.11 * FK.CP._h(i * 3.0 + (7.0 if tall else 1.0)))
		Home.plank(w, Vector3(x + wd * 0.5, (y0 + y1) * 0.5, -0.1654), Vector3(wd - 0.0024, y1 - y0, 0.0062), 0.0022, c, 1, 0.07 + 0.15 * i + (0.04 if tall else 0.0))
		for y: float in shelves:
			for e: float in [0.24, 0.76]:
				Home.nail(iron, Vector3(x + wd * (e + 0.05 * sin(i * 5.0 + y * 9.0)), y + 0.004 * sin(i * 7.0 + e * 11.0), -0.1685), Vector3.FORWARD, 0.0052, NAIL_IRON)
		x += wd
	var st := BACK_OAK
	for sx: float in [-1.0, 1.0]:
		Home.plank(w, Vector3(sx * 0.4665, (0.041 + y1) * 0.5, -0.1696), Vector3(0.063, y1 - 0.041, 0.0098), 0.0022, st.darkened(0.03 if sx > 0.0 else 0.0), 1, 0.31 + 0.2 * sx)
	var rails := [0.104, y1 - 0.034] + ([1.013] if tall else [])
	for i in rails.size():
		var y: float = rails[i]
		var h := 0.066
		Home.plank(w, Vector3(0, y, -0.1690), Vector3(0.871, h, 0.0088), 0.0022, st.darkened(0.05 + 0.03 * i), 0, 0.17 + 0.23 * i)
		for sx: float in [-1.0, 1.0]:   # (a screw and a peg at every joint)
			Ware.rivet(brass, Vector3(sx * 0.4665, y + 0.015, -0.1746), Vector3.FORWARD, 0.0068, Color(0.80, 0.62, 0.30, 1.0), true, 10)
			Home.turned(w, Vector3(sx * 0.4665, y - 0.017, -0.1740), Vector3.FORWARD, [[0.0062, 0.0, _a(st.lightened(0.10), 0.6)], [0.0062, 0.0010], [0.0, 0.0018]], 10, 0.9, 1)


# White cubes: two hardboard panels in their groove, screwed all round, a grommet for cables, straps for the wall, the
# maker's slip with nothing on it that can be read.
static func _back_white(k: Dictionary, _tall: bool) -> void:
	var lac := FK.s(k, "x_lacquer")
	var st := FK.s(k, "x_ware_metal")
	var rb := FK.s(k, "x_ware_rubber")
	var white := Color(0.90, 0.90, 0.885)
	var rows := [[0.1730, 0.5240, Vector3(0.325, 0.262, 0)], [0.5460, 0.8970, Vector3(-0.325, 0.635, 0)]]
	for r: Array in rows:
		var y0: float = r[0]
		var y1: float = r[1]
		var mid := (y0 + y1) * 0.5
		Home.plank(lac, Vector3(0, mid, -0.1560), Vector3(0.9540, y1 - y0, 0.0060), 0.0008, white.darkened(0.035), 0, 0.2 + y0)
		for sy: float in [-1.0, 1.0]:
			Home.plank(lac, Vector3(0, mid + sy * ((y1 - y0) * 0.5 - 0.0125), -0.1612), Vector3(0.9540, 0.025, 0.0060), 0.0016, white, 0, 0.3 + y0 + 0.1 * sy)
			for i in 6:
				Ware.rivet(st, Vector3(lerpf(-0.440, 0.440, i / 5.0), mid + sy * ((y1 - y0) * 0.5 - 0.0125), -0.1640), Vector3.FORWARD, 0.0058, CHROME, true, 10)
		for sx: float in [-1.0, 1.0]:
			Home.plank(lac, Vector3(sx * 0.4645, mid, -0.1610), Vector3(0.025, y1 - y0 - 0.0505, 0.0056), 0.0016, white, 1, 0.6 + y0 + 0.1 * sx)
			Ware.rivet(st, Vector3(sx * 0.4632, mid, -0.1636), Vector3.FORWARD, 0.0058, CHROME, true, 10)
		# the hole for cables: a rubber ring let into the panel, dark behind it, its flap cut in a star
		var hc := Vector3((r[2] as Vector3).x, (r[2] as Vector3).y, -0.1590)
		var black := Color(0.13, 0.13, 0.14, 0.0)
		_spun(rb, hc, Vector3.FORWARD, [[0.0385, 0.0, black], [0.0385, 0.0030], [0.0350, 0.0055], [0.0300, 0.0055], [0.0270, 0.0030], [0.0265, 0.0008], [0.0, 0.0008, Color(0.03, 0.03, 0.034, 0.0)]], 28)
		for i in 6:
			var a := TAU * i / 6.0
			var q := []
			for e: Array in [[0.0268, a + 0.07], [0.0268, a + TAU / 12.0], [0.0268, a + TAU / 6.0 - 0.07], [0.0042, a + TAU / 12.0]]:
				q.append([hc + Vector3(cos(e[1]) * float(e[0]), sin(e[1]) * float(e[0]), -0.0016 - 0.0010 * (1.0 if e[0] < 0.01 else 0.0)), black.lightened(0.05), Vector2.ZERO])
			FK.grp(rb, 0.2)
			FK.quad(rb, q[0], q[1], q[2], q[3], Vector3.FORWARD)
	# two steel straps to hold it to a wall
	for sx: float in [-1.0, 1.0]:
		var at := Vector3(sx * 0.30, 0.870, -0.1651)
		_bar6(st, at, Vector3(0.024, 0.052, 0.0024), Basis(Vector3.UP, PI), _a(CHROME.darkened(0.06), 1.0))
		_bar6(rb, at + Vector3(0, -0.0135, -0.0013), Vector3(0.0072, 0.0165, 0.0006), Basis(Vector3.UP, PI), DARK)
		Ware.rivet(st, at + Vector3(0, 0.0125, -0.0012), Vector3.FORWARD, 0.0062, CHROME, true, 10)
	# the slip: lines and a row of bars
	var slip := Vector3(-0.375, 0.232, -0.1594)
	_bar6(lac, slip, Vector3(0.088, 0.054, 0.0010), Basis(Vector3.UP, PI), _a(Color(0.97, 0.965, 0.94), 1.0))
	for i in 3:
		_bar6(rb, slip + Vector3(0.0055 * i, 0.0175 - i * 0.0065, -0.0006), Vector3(0.070 - 0.011 * i, 0.0022, 0.0004), Basis(Vector3.UP, PI), Color(0.22, 0.22, 0.24, 0.0))
	var bx := -0.034
	for i in 15:
		var bw := 0.0010 + 0.0021 * FK.CP._h(i * 3.0 + 2.0)
		_bar6(rb, slip + Vector3(-bx - bw * 0.5, -0.0125, -0.0006), Vector3(bw, 0.0165, 0.0004), Basis(Vector3.UP, PI), Color(0.10, 0.10, 0.11, 0.0))
		bx += bw + 0.0014 + 0.0016 * FK.CP._h(i * 5.0 + 1.0)


# Steel and walnut, open behind: flat straps crossed and drawn tight by buckles, gussets and hex bolts at every corner, a
# lip along each shelf so nothing goes over the back, a plate with two holes for cables.
static func _back_steel(k: Dictionary, _tall: bool) -> void:
	var iron := FK.s(k, "x_ware_rubber")
	var st := FK.s(k, "x_ware_metal")
	var col := Color(0.125, 0.125, 0.135, 1.0)
	var bolt := func(at: Vector3, r: float, h: float) -> void:
		_spun(st, at, Vector3.FORWARD, [[r * 1.45, 0.0, CHROME], [r * 1.45, h * 0.28], [r * 0.95, h * 0.30]], 12)
		_spun(st, at, Vector3.FORWARD, [[r, h * 0.25, CHROME], [r, h * 0.86, null, true], [r * 0.8, h], [0.0, h]], 6)
	for y: float in [0.13, 0.575, 1.02, 1.465, 1.905]:
		Home.plank(iron, Vector3(0, y + 0.020, -0.1655), Vector3(0.948, 0.044, 0.0026), 0.0010, col, 0, 0.1)
		for i in 5:
			var x := lerpf(-0.40, 0.40, i / 4.0)
			Ware.rivet(st, Vector3(x, y + 0.013, -0.1666), Vector3.FORWARD, 0.0050, CHROME, true, 8)
		for sx: float in [-1.0, 1.0]:
			bolt.call(Vector3(sx * 0.488, y - 0.002, -0.1699), 0.0058, 0.0048)
	# the straps, one over the other
	var a0 := Vector3(-0.462, 0.205, -0.1690)
	var a1 := Vector3(0.462, 1.850, -0.1690)
	for s: float in [1.0, -1.0]:
		var p := Vector3(a0.x * s, a0.y, -0.1690 if s > 0.0 else -0.1712)
		var q := Vector3(a1.x * s, a1.y, p.z)
		var d := (q - p).normalized()
		var bas := Basis(d, Vector3.FORWARD.cross(d), Vector3.FORWARD)
		Home.plank(iron, (p + q) * 0.5, Vector3(p.distance_to(q) + 0.03, 0.0165, 0.0018), 0.0007, col.lightened(0.05), 0, 0.2, bas)
		for e: Vector3 in [p, q]:
			var g := Vector3(signf(e.x) * 0.4600, e.y, -0.1660)
			Home.plank(iron, g, Vector3(0.050, 0.085, 0.0034), 0.0012, col, 1, 0.3)
			bolt.call(Vector3(e.x, e.y, p.z - 0.0008), 0.0052, 0.0038)
		# its buckle: a slotted plate, two bolts through the strap's row of holes
		var b := p.lerp(q, 0.27)
		Home.plank(iron, b + Vector3(0, 0, -0.0012), Vector3(0.086, 0.030, 0.0022), 0.0010, col.lightened(0.02), 0, 0.4, bas)
		for e: float in [-0.024, 0.024]:
			_bar6(FK.s(k, "x_ware_rubber"), b + d * e + Vector3(0, 0, -0.0021), Vector3(0.024, 0.0075, 0.0004), bas, DARK)
			bolt.call(b + d * e + Vector3(0, 0, -0.0021), 0.0042, 0.0030 if s > 0.0 else 0.0014)
		for i in 5:
			_spun(FK.s(k, "x_ware_rubber"), p.lerp(q, 0.09 + 0.022 * i) + Vector3(0, 0, -0.0007), Vector3.FORWARD, [[0.0034, 0.0, DARK], [0.0030, 0.0003], [0.0, 0.0003]], 8)
	bolt.call(Vector3(0, (a0.y + a1.y) * 0.5, -0.1716), 0.0072, 0.0033)
	# the cable plate over the lowest shelf
	Home.plank(iron, Vector3(0, 0.222, -0.1650), Vector3(0.300, 0.120, 0.0022), 0.0010, col.lightened(0.02), 0, 0.5)
	for sx: float in [-1.0, 1.0]:
		var hc := Vector3(sx * 0.075, 0.226, -0.1661)
		_spun(iron, hc, Vector3.FORWARD, [[0.0330, 0.0, Color(0.10, 0.10, 0.11, 0.0)], [0.0330, 0.0026], [0.0300, 0.0046], [0.0255, 0.0046], [0.0232, 0.0022], [0.0228, 0.0004], [0.0, 0.0004, Color(0.025, 0.025, 0.03, 0.0)]], 24)
		for sy: float in [-1.0, 1.0]:
			Ware.rivet(st, Vector3(sx * 0.136, 0.226 + sy * 0.045, -0.1660), Vector3.FORWARD, 0.0050, CHROME, true, 8)


# A mitred frame laid on a wall that faces -z: its outer half size h round c, prof [[in from the outside, out from the
# wall, alpha], ...].
static func _mitred(st: SurfaceTool, c: Vector3, h: Vector2, prof: Array, col: Color, seed := 0.1) -> void:
	for s in 4:
		var way: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][s]
		var along := Vector2(way.y, -way.x)
		FK.grp(st, seed)
		for i in prof.size() - 1:
			if prof[i].size() > 3:
				FK.grp(st, seed)
			var q := []
			for e: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
				var p: Array = prof[e[0]]
				var hw := Vector2(h.x - float(p[0]), h.y - float(p[0]))
				var at := Vector2(way.x * hw.x, way.y * hw.y) + Vector2(along.x * hw.x, along.y * hw.y) * float(e[1])
				var run := (hw.x if absf(along.x) > 0.5 else hw.y) * float(e[1])
				q.append([c + Vector3(at.x, at.y, -float(p[1])), _a(col, p[2]), Vector2(run, float(p[0]))])
			var rise := float(prof[i + 1][1]) - float(prof[i][1])
			var run2 := float(prof[i + 1][0]) - float(prof[i][0])
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3(way.x * rise, way.y * rise, -run2))


# A gilt flower of `n` petals laid on that wall.
static func _wall_flower(st: SurfaceTool, c: Vector3, r: float, n: int, high: float, per := 3) -> void:
	FK.sheet(st, 3, n * per, func(i: int, j: int) -> Array:
		var q := j % per
		var a := TAU * (j % (n * per)) / (n * per)
		var full := 0.0 if q == 0 else 1.0   # (0 down between two petals)
		var rr: float = [1.0, 0.64, 0.26, 0.0][i] * r * (1.0 if i > 1 else lerpf(0.74, 1.0, full))
		return [c + Vector3(cos(a) * rr, sin(a) * rr, -high * float([0.05, 0.80, 0.50, 1.0][i]) * (1.0 if i > 1 else lerpf(0.45, 1.0, full))), _a(GILT, 0.0 if full > 0.5 else 0.8), Vector2(cos(a), sin(a)) * rr], true, 0.3)


# Heaven's: polished marble panels in a gilt frame, a flower at each of its corners and on the bar between them.
static func _back_holy(k: Dictionary, tall: bool) -> void:
	var g := FK.s(k, "x_gilt")
	var m := FK.s(k, "marble")
	var ivory := FK.s(k, "x_lacquer")
	var H := 1.8 if tall else 0.8
	var z := -0.1462
	var c := Vector3(0, (H + 0.0855) * 0.5, z)
	var h := Vector2(0.489, (H - 0.0865) * 0.5)
	# an ivory border over the edges of its sides, then a gilt moulding between two raised lips
	_mitred(ivory, c, h, [[0.0, 0.004, 0.8], [0.0, 0.0155, 0.3], [0.0025, 0.018, 0.3], [0.024, 0.018, 1.0, true], [0.0265, 0.0155, 0.3], [0.0265, 0.002, 1.0, true]], Color(0.93, 0.90, 0.83), 0.2)
	_mitred(g, c, h - Vector2(0.0262, 0.0262), [[0.0, 0.0165, 0.0], [0.002, 0.0205, 0.0], [0.0055, 0.0205, 0.0], [0.0075, 0.0165, 0.2]], GILT, 0.1)
	_mitred(g, c, h - Vector2(0.0337, 0.0337), [[0.0, 0.0165, 0.7], [0.0065, 0.0207, 0.3], [0.015, 0.0225, 0.0], [0.0235, 0.0207, 0.3], [0.030, 0.0165, 0.7]], GILT, 0.15)
	_mitred(g, c, h - Vector2(0.0637, 0.0637), [[0.0, 0.0165, 0.2], [0.002, 0.0205, 0.0], [0.0055, 0.0205, 0.0], [0.009, 0.013, 0.0], [0.014, 0.007, 0.3], [0.018, 0.0025, 0.6], [0.0185, 0.0, 1.0]], GILT, 0.1)
	var inn := h - Vector2(0.0800, 0.0800)
	# the panels, each raised in its middle
	var n := 2
	for i in n:
		var pc := c + (Vector3(0, inn.y * (i - 0.5), 0) if tall else Vector3(inn.x * (i - 0.5), 0, 0))
		var ph := Vector2(inn.x, inn.y * 0.5) if tall else Vector2(inn.x * 0.5, inn.y)
		_mitred(m, pc, ph, [[0.0, 0.0010, 1.0], [0.030, 0.0015, 1.0], [0.0335, 0.0045, 1.0, true], [0.046, 0.0085, 1.0], [0.0485, 0.0090, 1.0]], Color(0.97, 0.96, 0.945), 0.1 + 0.4 * i)
		var fh := ph - Vector2(0.0485, 0.0485)
		FK.grp(m, 0.1 + 0.4 * i)
		var q := []
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append([pc + Vector3(e.x * fh.x, e.y * fh.y, -0.0090), Color(0.97, 0.96, 0.945, 1.0), e * fh])
		FK.quad(m, q[0], q[1], q[2], q[3], Vector3.FORWARD)
		_mitred(g, pc + Vector3(0, 0, -0.0088), fh - Vector2(0.020, 0.020), [[0.0, 0.0, 0.3], [0.0018, 0.0022, 0.0], [0.0042, 0.0022, 0.0], [0.0060, 0.0, 0.3]], GILT, 0.1)
		if not tall:
			_wall_flower(g, pc + Vector3(0, 0, -0.0090), 0.052, 8, 0.012, 4)
	# the bar between them
	var bh := Vector2(inn.x + 0.004, 0.0) if tall else Vector2(0.0, inn.y + 0.004)
	for e: Array in [[-0.0225, -0.0150, 0.0, 0.0205, 0.2, 0.0], [-0.0150, 0.0, 0.0165, 0.0225, 0.7, 0.0], [0.0, 0.0150, 0.0225, 0.0165, 0.0, 0.7], [0.0150, 0.0225, 0.0205, 0.0, 0.0, 0.2]]:
		var bead: bool = absf(e[0]) < 0.0151 and absf(e[1]) < 0.0151
		FK.grp(g, 0.1)
		var q := []
		for f: Array in [[-1.0, 0], [1.0, 0], [1.0, 1], [-1.0, 1]]:
			var off: float = e[f[1]]
			var p := Vector3(bh.x * f[0], off, 0) if tall else Vector3(off, bh.y * f[0], 0)
			q.append([c + p + Vector3(0, 0, -float(e[2 + int(f[1])])), _a(GILT, e[4 + int(f[1])]), Vector2(maxf(bh.x, bh.y) * f[0], off)])
		FK.quad(g, q[0], q[1], q[2], q[3], Vector3(0, 0, -1.0))
		if not bead:   # (the lip's other face, down to the strap)
			var lip := []
			var inner: float = e[1] if float(e[0]) < -0.02 else e[0]
			for f: Array in [[-1.0, 0.0205], [1.0, 0.0205], [1.0, 0.0165], [-1.0, 0.0165]]:
				var p := Vector3(bh.x * f[0], inner, 0) if tall else Vector3(inner, bh.y * f[0], 0)
				lip.append([c + p + Vector3(0, 0, -float(f[1])), _a(GILT, 0.3), Vector2(bh.x * f[0], f[1])])
			FK.grp(g, 0.1)
			FK.quad(g, lip[0], lip[1], lip[2], lip[3], (Vector3(0, 1, 0) if tall else Vector3(1, 0, 0)) * (1.0 if inner < 0.0 else -1.0))
	_wall_flower(g, c + Vector3(0, 0, -0.0165), 0.050, 8, 0.0085)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			_wall_flower(g, c + Vector3(sx * (h.x - 0.0487), sy * (h.y - 0.0487), -0.0205), 0.0205, 5, 0.0050)


# ---------------------------------------------------------------- 174: the dungeon's candles
const TALLOW := Color(0.945, 0.905, 0.795)


# A candle that has burned: its top melted down to a hollow round the wick with the wax still wet in it, its rim gone soft and
# low on one side, where it has run over and set in long tears; some of them reached the foot. Stands on xf, r its radius
# with the runs on it, h its height; `melted`: burnt low, spread over its own foot. Returns where the flame goes
# (fine_ware.gd candle's own place for one this size).
static func candle(k: Dictionary, xf: Transform3D, r: float, h: float, melted := false, runs := 6) -> Vector3:
	var seed := fposmod(r * 7.0 + h * 3.0 + xf.origin.x, 1.0)
	var low := PI * 0.5 - 0.45 + 1.5 * (seed - 0.5)   # (which side it sank on: toward the front)
	var b := r * (0.92 if not melted else 0.95)
	var n := clampi(int(r * 220.0) + 18, 26, 40)
	var hash_ := func(i: float) -> float: return FK.CP._h(i + seed * 50.0)
	# the side: from the foot (spread where it stood in its own wax) up to a rim like a lip
	var radius := func(y: float, a: float) -> float:
		var f := y / h
		var q := b * (1.0 + 0.010 * sin(a * 2.0 + f * 5.0 + low) + 0.012 * sin(a * 3.0 - f * 4.0))
		if melted:
			var spread := exp(-y / (r * 0.24)) * (0.62 + 0.13 * sin(a * 3.0 + low) + 0.07 * sin(a * 5.0 - low))
			q *= 1.0 + 0.30 * exp(-y / (r * 1.1)) + spread
		else:
			q *= 1.0 + 0.045 * exp(-y / (r * 0.10)) - 0.03 * smoothstep(0.2, 0.9, f)
		return q * (1.0 + 0.030 * smoothstep(0.90, 0.985, f))
	var sunk := r * (0.36 if melted else 0.17)
	var rim := func(a: float) -> float:   # (how high its rim stands round it)
		return h - sunk * pow(0.5 + 0.5 * cos(a - low), 1.6) - 0.05 * r * (0.5 + 0.5 * sin(a * 3.0 + low * 2.0))
	var st := FK.s(k, "hb_wax")
	var fs := [0.0, 0.012, 0.035, 0.08, 0.16, 0.3, 0.48, 0.66, 0.8, 0.9, 0.955, 0.985] if melted else [0.0, 0.01, 0.03, 0.14, 0.32, 0.52, 0.7, 0.83, 0.915, 0.965, 0.988]
	var rows := fs.size()
	var pool := h - r * 0.28 if not melted else h * 0.872   # (where the wax lies: the wick stands out of it)
	FK.into(st, xf, func(t: SurfaceTool) -> void:
		var last := rows + 5
		FK.sheet(t, last, n, func(i: int, j: int) -> Array:
			var a := TAU * (j % n) / n
			var u := float(j) / n
			var top: float = rim.call(a)
			if i < rows:
				var f: float = fs[i]
				var y := top * f
				var q: float = radius.call(f * h, a)
				if i == 0:
					q *= 0.985
				return [Vector3(cos(a) * q, y, sin(a) * q), _a(TALLOW.darkened(0.05 * (1.0 - f)), 0.04 + 0.86 * smoothstep(0.62, 1.0, f)), Vector2(u, y)]
			# over the lip and down into the hollow
			var e := i - rows
			var out: float = float(radius.call(h, a)) * [0.965, 0.90, 0.80, 0.70, 0.60, 0.54][e]
			var y2: float = lerpf(top + r * 0.012, pool - r * 0.02, [0.0, 0.03, 0.22, 0.56, 0.88, 1.0][e])
			return [Vector3(cos(a) * out, y2, sin(a) * out), _a(TALLOW.lightened(0.02), [0.95, 0.95, 0.85, 0.7, 0.55, 0.5][e]), Vector2(u, y2)], true, 0.2 + seed * 0.5)
		FK.disc(t, b * 0.985, 0.0, TALLOW.darkened(0.2), n, false, 0.2)
		# the wax still wet, drawn up the wick a little
		FK.sheet(t, 3, 20, func(i: int, j: int) -> Array:
			var a := TAU * (j % 20) / 20.0
			var q: float = [0.63, 0.30, 0.085, 0.045][i] * r
			return [Vector3(cos(a) * q, pool + [0.0, 0.0002, 0.004, 0.0135][i] * r / 0.11, sin(a) * q), _a(TALLOW, [0.3, 0.6, 1.0, 1.0][i]), Vector2(j / 20.0, pool)], true, 1.0 + seed * 0.5)
		for i in runs:
			# the runs: the first where the rim is lowest, the rest to either side of it, thin at the top, a fat tear at the end
			var a := low + (0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0) * (0.42 * ((i + 1) / 2) + 0.24 * float(hash_.call(i * 3.0)))) * (1.0 if i < 5 else 1.25)
			var top: float = rim.call(a)
			var long: float = [0.62, 0.38, 0.80, 0.24, 0.50, 0.30, 0.44, 0.2][i % 8] * (0.85 + 0.3 * float(hash_.call(i * 5.0 + 1.0))) * (1.0 if not melted else 1.15)
			if i == 2 and not melted:
				long = 1.0
			var end: float = maxf(top - top * long, 0.004)
			var wide := r * (0.105 + 0.05 * float(hash_.call(i * 7.0 + 2.0)))
			var thick := r * 0.085
			var foot := end < 0.02   # (it got to the foot, and spread there)
			FK.sheet(t, 11, 6, func(ii: int, jj: int) -> Array:
				var f: float = [0.0, 0.05, 0.14, 0.3, 0.46, 0.62, 0.76, 0.86, 0.93, 0.975, 1.0, 1.02][ii]
				var y := lerpf(top - r * 0.004, end, minf(f, 1.0))
				var fat: float = [1.25, 1.0, 0.72, 0.54, 0.50, 0.54, 0.64, 0.82, 1.0, 0.92, 0.60, 0.0][ii]
				if foot:
					fat = [0.75, 0.70, 0.62, 0.55, 0.52, 0.55, 0.62, 0.80, 1.15, 1.65, 2.0, 2.0][ii]
				var g := jj / 3.0 - 1.0
				var drift := 0.16 * sin(f * 5.0 + i * 2.0) * wide / r
				var aa := a + drift + g * wide * fat / b
				var up := cos(g * PI * 0.5)
				var off: float = pow(up, 0.8) * thick * (fat if not foot else minf(fat, 0.9) * (1.0 if ii < 10 else 0.55)) - 0.0012 * (1.0 - up)
				var q := float(radius.call(clampf(y / top, 0.0, 1.0) * h, aa)) + (off if ii < 11 else -0.0012)
				if ii == 0:   # (it came over the lip: from just inside it)
					q = b * 0.93 - 0.001
					y = minf(float(rim.call(aa)), top) + r * 0.004
				elif ii == 1:
					y = minf(float(rim.call(aa)), top) - r * 0.012
					q = b + thick * 0.35 * up
				if ii == 11 and foot:
					y = 0.0004
				return [Vector3(cos(aa) * q, maxf(y - (0.0 if ii < 11 else wide * 0.5 * up), 0.0004), sin(aa) * q), _a(TALLOW.lightened(0.012), clampf(0.55 * (1.0 - f) + 0.18 + 0.25 * up, 0.0, 1.0)), Vector2(aa / TAU, y)], false, 2.0 + 0.09 * i)
		if not melted:
			# set drips at its foot: what fell clear and froze where it landed
			for i in 5:
				var a: float = low + [0.55, -0.75, 1.35, -1.6, 2.6][i] + 0.2 * float(hash_.call(i * 9.0))
				var s: float = r * [0.21, 0.16, 0.13, 0.17, 0.11][i]
				var at: Vector3 = Vector3(cos(a), 0, sin(a)) * (r * 1.045 - s)
				FK.sheet(t, 3, 12, func(ii: int, jj: int) -> Array:
					var c := TAU * (jj % 12) / 12.0
					var q: float = s * [1.0, 0.93, 0.6, 0.0][ii] * (1.0 + 0.10 * sin(c * 3.0 + i) + 0.06 * sin(c * 2.0 + i * 3.0))
					return [at + Vector3(cos(c) * q, s * [0.0, 0.17, 0.34, 0.40][ii], sin(c) * q), _a(TALLOW.darkened(0.05), 0.22 + 0.2 * ii / 3.0), Vector2(c / TAU, 0.05)], true, 2.5))
	# the wick: braided cotton, charred, its tip burned over
	var ws := clampf(r / 0.05, 0.9, 1.8)
	FK.into(FK.s(k, "x_moist"), xf, func(t: SurfaceTool) -> void:
		var pts := []
		var rad := []
		var cols := []
		for i in 9:
			var f := i / 8.0
			pts.append(Vector3(0.011 * ws * pow(f, 2.2), pool + (0.0465 * f - 0.002 * pow(f, 3.0)) * ws, 0.002 * ws * f))
			rad.append((0.0042 + 0.0005 * sin(i * 2.6)) * ws * (1.0 - 0.35 * smoothstep(0.7, 1.0, f)))
			cols.append(Color(0.50, 0.42, 0.31, 0.15).lerp(Color(0.065, 0.055, 0.05, 0.1), smoothstep(0.05, 0.3, f)).lerp(Color(0.26, 0.11, 0.06, 0.1), smoothstep(0.85, 1.0, f)))
		FK.sweep(t, pts, rad, cols, 8, seed))
	return xf * Vector3(0.004, pool + 0.04 * ws, 0.0)


# ---------------------------------------------------------------- 175: loose books
const LEAF := Color(0.945, 0.905, 0.805)
const TITLE_GOLD := Color(0.93, 0.72, 0.30)
const LEAVES := 0.0
const CLOTH := 1.0
const BAND := 2.0
const GOLD_LEAF := 3.0


# book_set.gd's pieces: Cloth, Pages and Gilt, by those names.
static func books(root: Node3D, id: String) -> void:
	put(root, id.get_slice("/", 1), func(k: Dictionary) -> void:
		if id == "furniture/book_single":
			book(k, Transform3D(), 0.2, 0.38, 0.265, Color(0.47, 0.115, 0.105), 0, true)
			return
		# five side by side, the last one leaning back on the fourth: it stands on its corner nearest them, its side on their top edge
		var x := -0.29
		for b: Array in [[0.1, 0.34, Color(0.60, 0.15, 0.13)], [0.12, 0.38, Color(0.15, 0.28, 0.50)], [0.08, 0.3, Color(0.17, 0.38, 0.22)], [0.11, 0.36, Color(0.47, 0.275, 0.13)], [0.09, 0.33, Color(0.37, 0.20, 0.45)]]:
			var w: float = b[0]
			var h: float = b[1]
			var i := int(k.get("n", 0))
			k["n"] = i + 1
			if i < 4:
				book(k, Transform3D(Basis(), Vector3(x + w * 0.5, 0, 0)), w, h, 0.255, b[2], i)
				x += w + 0.003
			else:
				var tip := Basis(Vector3.BACK, 0.2)
				var foot := x - 0.003 + minf(0.36 * tan(0.2), h * sin(0.2)) + 0.0018
				book(k, Transform3D(tip, Vector3(foot, 0.0006, 0) - tip * Vector3(-w * 0.5, 0, 0)), w, h, 0.255, b[2], i)
		k.erase("n"))


# One hardback standing on its tail, spine to +z, its foot at y 0 of xf: a case in cloth, grooved along its hinges, its
# corners rubbed; a round back with raised bands, gilt rules and a label; leaves sewn in gatherings between silk headbands.
static func book(k: Dictionary, xf: Transform3D, t: float, h: float, d: float, col: Color, n: int, big := false) -> void:
	var cl := FK.s(k, "hb_page:Cloth")
	var pg := FK.s(k, "hb_page:Pages")
	var gl := FK.s(k, "hb_page:Gilt")
	var a := t * 0.5
	var bulge := minf(t * 0.3, 0.022)
	var zs := d * 0.5 - bulge
	var th := 0.0062
	var sq := 0.0055   # (how far the boards stand proud of the leaves)
	var arc := 14 if big else 9
	var s := 0.13 + 0.17 * n
	FK.into(cl, xf, func(st: SurfaceTool) -> void:
		# the case: its outline from one fore-edge round the back to the other, then back along the inside; eased at head and tail
		var out := [[-a + 0.0012, -d * 0.5, 0.0], [-a, -d * 0.5 + 0.0016, 0.1], [-a, -d * 0.5 + 0.014, 1.0], [-a, zs - 0.0155, 1.0], [-a + 0.0024, zs - 0.0115, 0.9], [-a + 0.0026, zs - 0.0075, 0.9], [-a + 0.0004, zs - 0.0025, 0.6]]
		for i in arc + 1:
			var g := PI - PI * i / arc
			out.append([a * cos(g), zs + bulge * sin(g), 0.55 + 0.45 * sin(g)])
		for i in range(6, -1, -1):
			out.append([-float(out[i][0]), out[i][1], out[i][2]])
		var ia := a - th
		var inn := [[ia, -d * 0.5, 0.2]]
		for i in arc + 1:
			var g := PI * i / arc
			inn.append([ia * cos(g), zs + (bulge - th) * sin(g), 1.0])
		inn.append([-ia, -d * 0.5, 0.2])
		var ring := out + inn
		var m := ring.size()
		var ys := [[0.0, 0.0009, 0.05], [0.0011, 0.0, 0.12], [0.013, 0.0, 1.0], [h - 0.013, 0.0, 1.0], [h - 0.0011, 0.0, 0.12], [h, 0.0009, 0.05]]
		var place := func(i: int, y: Array) -> Vector3:
			var p: Array = ring[i % m]
			var q := Vector2(p[0], p[1])
			var sh := float(y[1])
			var c := Vector2(q.x - signf(q.x) * minf(sh, absf(q.x)), q.y - sh * signf(q.y)) if i % m < out.size() else Vector2(q.x + signf(q.x) * sh, q.y)
			return Vector3(c.x, y[0], c.y)
		var worn := func(i: int, j: int) -> float:   # (alpha 0: rubbed through. Only the boards' corners and the ends of the back)
			var p: Array = ring[i % m]
			if j in [2, 3]:
				return 1.0
			if float(p[1]) < -d * 0.5 + 0.002:
				return 0.0
			return 0.12 if float(p[1]) > zs - 0.001 and i % m < out.size() else 1.0
		var run := 0.0
		for seg: Array in [[0, 1], [1, 3], [3, 6 + arc + 5], [6 + arc + 5, 6 + arc + 7], [out.size() - 2, out.size() - 1], [out.size() - 1, out.size()], [out.size(), m - 1], [m - 1, m]]:   # (stretches that shade as one)
			FK.grp(st, CLOTH + s)
			for i in range(int(seg[0]), int(seg[1])):
				var p: Array = ring[i]
				var q: Array = ring[(i + 1) % m]
				var l := Vector2(p[0], p[1]).distance_to(Vector2(q[0], q[1]))
				var e := Vector2(float(q[0]) - float(p[0]), float(q[1]) - float(p[1])).normalized()
				var nr := Vector2(-e.y, e.x)   # (the outline runs clockwise seen from above: out is on its left)
				for j in 5:
					var c := []
					for v: Array in [[i, j, 0.0], [i + 1, j, l], [i + 1, j + 1, l], [i, j + 1, 0.0]]:
						c.append([place.call(v[0], ys[v[1]]), _a(col, worn.call(v[0], v[1])), Vector2(run + float(v[2]), ys[v[1]][0])])
					FK.quad(st, c[0], c[1], c[2], c[3], Vector3(nr.x, 0, nr.y))
				run += l
		for e: int in [0, 5]:   # (head and tail of the boards)
			var poly := PackedVector2Array()
			for i in m:
				var p: Vector3 = place.call(i, ys[e])
				poly.append(Vector2(p.x, p.z))
			var tr := Geometry2D.triangulate_polygon(poly)
			FK.grp(st, CLOTH + s)
			for i in range(0, tr.size(), 3):
				var c := []
				for j in 3:
					var p := poly[tr[i + j]]
					c.append([Vector3(p.x, ys[e][0], p.y), _a(col, worn.call(tr[i + j], e)), p])
				FK.tri(st, c[0], c[1], c[2], Vector3.UP if e == 5 else Vector3.DOWN)
		# the raised bands over the cords it is sewn on
		for f: float in BANDS:
			_hoop(st, a, bulge, zs, h * f, 0.0052 if big else 0.0042, 0.0040 if big else 0.0030, arc, _a(col.lightened(0.03), 1.0), CLOTH + s, 4 if big else 3))
	FK.into(gl, xf, func(st: SurfaceTool) -> void:
		for f: float in BANDS:   # (a gilt rule either side of each)
			for sy: float in [-1.0, 1.0]:
				_hoop(st, a, bulge, zs, h * f + sy * (0.0092 if big else 0.0075), 0.0013 if big else 0.0011, 0.0007, arc, _a(TITLE_GOLD, 0.8), GOLD_LEAF + s, 0)
		for f: float in [0.022, 0.978]:
			_hoop(st, a, bulge, zs, h * f, 0.0020, 0.0007, arc, _a(TITLE_GOLD, 0.6), GOLD_LEAF + s, 0)
		# one small flower in each panel; the label's stands between two thin rules (an ornament only: nothing like letters)
		var at := func(x: float, y: float, o: float) -> Vector3:   # (x across the back, in metres round it)
			var g := acos(clampf(x / a, -0.96, 0.96))
			var nr := Vector3(bulge * cos(g), 0, a * sin(g)).normalized()
			return Vector3(a * cos(g), y, zs + bulge * sin(g)) + nr * o
		var lh := h * (BANDS[3] - BANDS[2]) * 0.5 - (0.0125 if big else 0.0105)
		for sy: float in [-1.0, 1.0]:
			_hoop(st, a, bulge, zs, h * (BANDS[2] + BANDS[3]) * 0.5 + sy * lh * 0.74, 0.0009 if big else 0.0007, 0.0020, arc, _a(TITLE_GOLD, 0.9), GOLD_LEAF + s, 0)
		for p in 4:
			var y: float = h * ((BANDS[p] + BANDS[p + 1]) * 0.5)
			var r := minf(a * (0.30 if p == 2 else 0.26), lh * 0.50)
			var o := 0.0020 if p == 2 else 0.0009
			var dot := func(c: Vector2, d1: Vector2, d2: Vector2, n1: int) -> void:   # (an oval of gold: c its middle, d1 and d2 its half axes)
				FK.grp(st, GOLD_LEAF + s)
				var rim := range(n1).map(func(i: int) -> Array:
					var v := c + d1 * cos(TAU * i / n1) + d2 * sin(TAU * i / n1)
					return [at.call(v.x, y + v.y, o), _a(TITLE_GOLD, 1.0), v])
				for i in range(1, n1 - 1):
					FK.tri(st, rim[0], rim[i], rim[i + 1], Vector3.BACK)
			for i in 8:   # (eight round petals about a round heart)
				var dir := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
				dot.call(dir * r * 0.69, dir * r * 0.31, dir.orthogonal() * r * 0.215, 7)
			dot.call(Vector2.ZERO, Vector2(r * 0.24, 0), Vector2(0, r * 0.24), 8)
		# a double line pressed round each board, gone where it was held
		for sx: float in [-1.0, 1.0]:
			var turn := Basis(Vector3(0, 0, -sx), Vector3.UP, Vector3(sx, 0, 0))
			var zc := (-d * 0.5 + zs - 0.0155) * 0.5
			var w := zs - 0.0155 + d * 0.5
			for e: Array in ([[0.014, 0.0018], [0.0195, 0.0009]] if big else [[0.012, 0.0014]]):
				for sy: float in [-1.0, 1.0]:
					for one: Array in [[Vector2(0, sy * (h * 0.5 - float(e[0]))), Vector2(w - float(e[0]) * 2.0 + float(e[1]), e[1])], [Vector2(sy * (w * 0.5 - float(e[0])), 0), Vector2(e[1], h - float(e[0]) * 2.0 - float(e[1]))]]:
						var c := []
						for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
							var q: Vector2 = (one[0] as Vector2) + v * (one[1] as Vector2) * 0.5
							c.append([Vector3(sx * a, h * 0.5, zc) + turn * Vector3(q.x, q.y, 0.0007), _a(TITLE_GOLD, 0.7), q])
						FK.grp(st, GOLD_LEAF + s)
						FK.quad(st, c[0], c[1], c[2], c[3], Vector3(sx, 0, 0)))
	# the label: a slip of thinner leather in the panel over the middle
	FK.into(cl, xf, func(st: SurfaceTool) -> void:
		var skin_ := col.darkened(0.62) if n % 2 == 0 else Color(0.86, 0.78, 0.60)
		var y0 := h * BANDS[2] + (0.0118 if big else 0.0098)
		var y1 := h * BANDS[3] - (0.0118 if big else 0.0098)
		_hoop(st, a, bulge, zs, (y0 + y1) * 0.5, (y1 - y0) * 0.5, 0.0013, arc, _a(skin_, 1.0), CLOTH + fposmod(s + 0.4, 0.95), 1))
	_leaves(pg, xf, a - th - 0.0008, h, d, zs, bulge - th - 0.001, sq, s, col, arc, big)


const BANDS := [0.11, 0.30, 0.49, 0.70, 0.89]   # (where the raised bands cross the back, in shares of its height)


# A strip across the back at height y, `half` high either way, standing `out` proud of it: rows 3 or 4 round, 1 a flat slip,
# 0 only gold laid on.
static func _hoop(st: SurfaceTool, a: float, bulge: float, zs: float, y: float, half: float, out: float, arc: int, col: Color, seed: float, rows: int) -> void:
	var prof: Array = {0: [[-1.0, 1.0], [1.0, 1.0]], 1: [[-1.0, -0.6], [-0.94, 1.0], [0.94, 1.0], [1.0, -0.6]], 3: [[-1.0, -0.4], [-0.5, 0.9], [0.5, 0.9], [1.0, -0.4]],
			4: [[-1.0, -0.4], [-0.72, 0.72], [0.0, 1.0], [0.72, 0.72], [1.0, -0.4]]}[rows]
	var pt := func(i: int, j: int) -> Array:
		var g := PI - PI * j / arc
		var nr := Vector3(bulge * cos(g), 0, a * sin(g)).normalized()
		var p: Array = prof[i]
		var e := out * float(p[1]) * (0.35 + 0.65 * sqrt(maxf(sin(g), 0.0)))
		return [Vector3(a * cos(g), y + half * float(p[0]), zs + bulge * sin(g)) + nr * e, _a(col, col.a if absf(p[0]) < 0.99 else col.a * 0.6), Vector2(a * (g - PI * 0.5), y + half * float(p[0]))]
	Home.skin(st, prof.size() - 1, arc, pt, Vector3(-0.8, 0, 0.6), seed)
	for j: int in ([0, arc] if rows > 1 else []):   # (its ends, down at the hinge)
		FK.grp(st, seed)
		for i in range(1, prof.size() - 2):
			FK.tri(st, pt.call(0, j), pt.call(i, j), pt.call(i + 1, j), Vector3.FORWARD)
		FK.tri(st, pt.call(0, j), pt.call(prof.size() - 2, j), pt.call(prof.size() - 1, j), Vector3.FORWARD)


# The leaves: pa half their thickness; a fore-edge a little hollow and none too even, head and tail trimmed; and the
# silk bands sewn on at the back, head and tail.
static func _leaves(st: SurfaceTool, xf: Transform3D, pa: float, h: float, d: float, zs: float, ib: float, sq: float, s: float, col: Color, arc: int, big := false) -> void:
	FK.into(st, xf, func(t: SurfaceTool) -> void:
		var y0 := sq
		var y1 := h - sq
		var zf := -d * 0.5 + sq
		var fore := func(x: float, y: float) -> float:
			var f := x / pa
			return zf + 0.0052 * (1.0 - f * f) + 0.0003 * sin(f * 3.0 + y * 17.0 + s * 20.0)
		var nx := 12 if big else 7
		var ny := 4 if big else 2
		FK.sheet(t, ny, nx, func(i: int, j: int) -> Array:
			var x := lerpf(-pa, pa, float(j) / nx)
			var y := lerpf(y0, y1, float(i) / ny)
			return [Vector3(x, y, fore.call(x, y)), _a(LEAF, 0.45 if i == 0 or i == ny or j == 0 or j == nx else 1.0), Vector2(x + pa, y)], true, LEAVES + s)
		for up: float in [1.0, -1.0]:
			var y := y1 if up > 0.0 else y0
			Home.skin(t, 4, nx, func(i: int, j: int) -> Array:
				var x := lerpf(-pa, pa, float(j) / nx)
				var back := zs + ib * sqrt(maxf(1.0 - pow(x / pa, 2.0), 0.0))
				var f: float = [0.0, 0.05, 0.5, 0.93, 1.0][i]
				var z := lerpf(fore.call(x, y), back, f)
				return [Vector3(x, y, z), _a(LEAF, minf([0.45, 0.85, 1.0, 0.8, 0.3][i], 0.5 if j == 0 or j == nx else 1.0)), Vector2(x + pa, z)], Vector3(0, up, 0), LEAVES + s)
			# (the headband: a roll of silk, two colours sewn over a cord)
			var pts := []
			for i in arc - 1:
				var g := PI - PI * (i + 1.0) / arc
				pts.append(Vector3(pa * 0.985 * cos(g), y + up * 0.0012, zs + (ib - 0.0022) * sin(g)))
			var silk := Color(0.72, 0.16, 0.15) if col.b > col.r or col.g > col.r else Color(0.16, 0.30, 0.52)
			Home.cord(t, pts, 0.0024, _a(silk, 1.0), Vector3.UP, 6 if big else 4, true, false))


# ---------------------------------------------------------------- 176: the table lamp
const GLAZE := Color(0.31, 0.545, 0.745)
const LINEN := Color(0.945, 0.91, 0.83)
const LAMP_BRASS := Color(0.86, 0.68, 0.36, 0.9)


# refined_furniture.gd's "furniture/lamp_table": LampShade and LampBulb by those names, at the old one's heights.
static func lamp(root: Node3D) -> void:
	put(root, "lamp_table", func(k: Dictionary) -> void:
		var pot := FK.s(k, "hb_lamp")
		var brass := FK.s(k, "x_ware_metal")
		var g := _a(GLAZE, 1.0)
		var bare := _a(GLAZE, 0.0)
		# the pot, thrown and turned: a stepped foot, a full belly, a waist, a collar; the glaze breaks brown on its edges
		var prof := FK.curve([[0.0, 0.0065, _a(Color(0.68, 0.52, 0.38), 0.0)], [0.082, 0.0065], [0.086, 0.0, null, true, true], [0.104, 0.0], [0.108, 0.0035], [0.1085, 0.012, bare], [0.103, 0.0175, bare, true, true], [0.096, 0.0195, g], [0.0935, 0.0255, bare], [0.090, 0.0310, bare, true, true], [0.070, 0.0375, g], [0.0615, 0.0470, g], [0.0640, 0.0560, _a(GLAZE, 0.55)], [0.0800, 0.0700, g],
				[0.1035, 0.0850, g], [0.1240, 0.1020, g], [0.1400, 0.1215, g], [0.1510, 0.1430, g], [0.1565, 0.1610, g], [0.1575, 0.1780, g], [0.1545, 0.1965, g], [0.1470, 0.2140, g], [0.1345, 0.2315, g], [0.1180, 0.2460, g], [0.1000, 0.2570, g], [0.0820, 0.2660, g], [0.0680, 0.2725, g], [0.0580, 0.2780, g], [0.0500, 0.2880, _a(GLAZE, 0.7)], [0.0575, 0.2925, bare], [0.0580, 0.2985, bare], [0.0490, 0.3030, g, true, true], [0.0405, 0.3130, g], [0.0385, 0.3230, g], [0.0450, 0.3310, bare], [0.0455, 0.3360, bare], [0.0390, 0.3405, g], [0.0, 0.3410, g]], 1)
		FK.turn(pot, prof, 40, 0.3, Callable(), Callable(), 0.0, 0.62)
		# brass: a cap on its collar, the socket with its ribbed shell, a key to turn it by
		FK.into(brass, Transform3D(), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0410, 0.3370, LAMP_BRASS], [0.0415, 0.3440], [0.0370, 0.3485], [0.0230, 0.3510], [0.0150, 0.3560], [0.0120, 0.3650], [0.0120, 0.4000], [0.0160, 0.4035, null, true], [0.0205, 0.4060], [0.0225, 0.4120], [0.0235, 0.4180, null, true], [0.0255, 0.4195], [0.0255, 0.4235], [0.0235, 0.4250, null, true], [0.0235, 0.4660], [0.0252, 0.4680], [0.0252, 0.4715], [0.0195, 0.4722]], 18, 0.2, func(v: float, a: float) -> float: return 1.0 + 0.030 * cos(a * 9.0) * smoothstep(0.62, 0.66, v) * (1.0 - smoothstep(0.86, 0.90, v)), Callable(), 5.0, 5.0))
		_spun(brass, Vector3(0.0225, 0.4400, 0.0), Vector3.RIGHT, [[0.0055, 0.0, LAMP_BRASS], [0.0055, 0.0050], [0.0032, 0.0062], [0.0032, 0.0190]], 10)
		_spun(FK.s(k, "x_ware_rubber"), Vector3(0.0400, 0.4400, 0.0), Vector3.RIGHT, [[0.0040, 0.0, Color(0.09, 0.075, 0.07, 0.0)], [0.0085, 0.0015], [0.0092, 0.0060], [0.0085, 0.0105], [0.0040, 0.0125], [0.0, 0.0128]], 12)
		# the bulb, pearl glass on its screw
		FK.turn(FK.s(k, "bulb:LampBulb"), FK.curve([[0.0, 0.4700, Color(1.0, 0.965, 0.87)], [0.0165, 0.4720], [0.0190, 0.4820], [0.0270, 0.4960], [0.0400, 0.5130], [0.0450, 0.5310], [0.0425, 0.5480], [0.0300, 0.5610], [0.0120, 0.5665], [0.0, 0.5670]], 1), 18, 0.2)
		# the harp that carries the shade, a finial to hold it down, three arms to its ring
		for sx: float in [-1.0, 1.0]:
			var pts := []
			for i in 11:
				var f := i / 10.0
				pts.append(Vector3(sx * (0.0205 + 0.049 * pow(sin(PI * pow(f, 0.8)), 0.8)) * (1.0 - smoothstep(0.9, 1.0, f) * 0.95), 0.4160 + 0.3380 * f, 0.0))
			Ware.as_v(brass, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.sweep(q, pts, pts.map(func(_p): return 0.0031), LAMP_BRASS, 6, 0.2, Vector3.BACK, false))
		var top := 0.7660
		_spun(brass, Vector3(0, 0.7490, 0), Vector3.UP, [[0.0, 0.0, LAMP_BRASS], [0.0160, 0.0], [0.0165, 0.0030], [0.0110, 0.0050], [0.0050, 0.0062], [0.0085, 0.0120], [0.0095, 0.0170], [0.0065, 0.0225], [0.0028, 0.0245], [0.0, 0.0250]], 14)
		for i in 3:
			var a := TAU * i / 3.0 + 0.3
			var o := Vector3(cos(a), 0, sin(a))
			Ware.as_v(brass, Transform3D(), 5.0, func(q: SurfaceTool) -> void: FK.sweep(q, [o * 0.012 + Vector3(0, 0.7510, 0), o * 0.07 + Vector3(0, 0.7490, 0), o * 0.150 + Vector3(0, 0.7535, 0), o * 0.2180 + Vector3(0, top, 0)], [0.0031, 0.0028, 0.0028, 0.0031], LAMP_BRASS, 6, 0.2, Vector3.UP, false))
		# the shade: linen stretched on wires, its own lining, both edges bound in a rolled hem with a gilt line
		var sh := FK.s(k, "hb_lamp:LampShade")
		var n := 40
		var wall := func(i: int, j: int, inn: float) -> Array:
			var f := i / 4.0
			var a := TAU * (j % n) / n
			var rib := pow(absf(cos(a * 4.0)), 14.0)   # (drawn in a hair between its eight wires)
			var r := lerpf(0.3715, 0.2190, f) - 0.0032 * sin(PI * f) * (1.0 - rib) - inn
			return [Vector3(cos(a) * r, lerpf(0.4205, 0.7690, f), sin(a) * r), _a(LINEN, 1.0), Vector2(float(j) / n, f)]
		FK.sheet(sh, 4, n, func(i: int, j: int) -> Array: return wall.call(i, j, 0.0), true, 1.2)
		FK.sheet(sh, 4, n, func(i: int, j: int) -> Array: return wall.call(i, j, 0.0022), false, 2.2)
		for e: Array in [[0.3715, 0.4210, 1.0], [0.2190, 0.7688, -1.0]]:
			var r: float = e[0]
			var y: float = e[1]
			var up: float = e[2]
			FK.sheet(sh, 6, n, func(i: int, j: int) -> Array:
				var a := TAU * (j % n) / n
				var p: Vector2 = [Vector2(-0.0058, 0.0145), Vector2(-0.0066, 0.0020), Vector2(-0.0040, -0.0052), Vector2(0.0014, -0.0072), Vector2(0.0060, -0.0040), Vector2(0.0060, 0.0040), Vector2(-0.0040, 0.0165)][i]
				var rr := r + p.x - 0.0005 * up
				return [Vector3(cos(a) * rr, y + p.y * up, sin(a) * rr), _a(LINEN.darkened(0.10), 1.0), Vector2(float(j) / n, 0.5)], up > 0.0, 1.6)
			var ring := range(n).map(func(j: int) -> Vector3: return Vector3(cos(TAU * j / n) * (r - (0.0045 if up > 0.0 else -0.0075)), y + 0.0170 * up, sin(TAU * j / n) * (r - (0.0045 if up > 0.0 else -0.0075))))
			Ware.as_v(brass, Transform3D(), 5.0, func(q: SurfaceTool) -> void: Home.cord(q, ring, 0.0024, _a(LAMP_BRASS, 0.8), Vector3.UP, 4, false, true))
		_lamp_cord(k))


# Its flex: brown cotton, out of the back of the foot and coiled once round it, the plug laid down beside.
static func _lamp_cord(k: Dictionary) -> void:
	var c := Color(0.30, 0.20, 0.125, 1.0)
	var pts := [Vector3(0.0, 0.0085, -0.100), Vector3(0.010, 0.0075, -0.116), Vector3(0.030, 0.0050, -0.124)]
	for i in 21:
		var f := i / 20.0
		var a := -PI * 0.5 + 0.42 + TAU * 1.02 * f
		var r := 0.1255 + 0.0135 * f
		pts.append(Vector3(cos(a) * r, 0.0045, sin(a) * r))
	Home.cord(FK.s(k, "h_cloth"), pts, 0.0044, c, Vector3.UP, 7, true, false)
	var end: Vector3 = pts[pts.size() - 1]
	var d := (end - (pts[pts.size() - 2] as Vector3)).normalized()
	var bas := Basis(d.cross(Vector3.UP).normalized(), Vector3.UP, -d).orthonormalized()
	var rb := FK.s(k, "x_ware_rubber")
	var black := Color(0.13, 0.10, 0.085, 0.0)
	_spun(rb, end - d * 0.004 + Vector3(0, 0.0026, 0), d, [[0.0050, 0.0, black], [0.0062, 0.002], [0.0068, 0.010], [0.0050, 0.011]], 8)
	FK.chunk(rb, end + d * 0.021 + Vector3(0, 0.0048, 0), Vector3(0.0215, 0.0165, 0.028), 0.0048, black, bas, 0.3, 2)
	for sx: float in [-1.0, 1.0]:
		var at := end + d * 0.043 + bas.x * sx * 0.0052 + Vector3(0, 0.0048, 0)
		for e: float in [0.0, PI]:
			_bar6(FK.s(k, "x_ware_metal"), at, Vector3(0.0016, 0.0058, 0.016), bas * Basis(Vector3.BACK, e), LAMP_BRASS)


# ---------------------------------------------------------------- 177: the raccoon's tail

# sundry_props.gd's raccoon, `at` where the rest of it stands: from its back round to its right side, lying on the floor, the
# tip curling up.
static func raccoon_tail(root: Node3D, at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Tail"
	n.position = at
	root.add_child(n)
	put(n, "raccoon_tail", func(k: Dictionary) -> void:
		plush_tail(FK.s(k, "hb_plush"), [Vector3(-0.012, 0.085, -0.055), Vector3(0.075, 0.052, -0.155), Vector3(0.17, 0.05, -0.12), Vector3(0.215, 0.055, -0.03), Vector3(0.205, 0.07, 0.05), Vector3(0.175, 0.105, 0.095)],
				Color(0.55, 0.56, 0.58).lightened(0.08), Color(0.11, 0.11, 0.12)))


# A fat stuffed tail, six rings and a dark round tip, each ring sewn to the next and puffed
# between its seams, a seam with its stitches along the inside of the curl. ctrl: the way it lies.
static func plush_tail(st: SurfaceTool, ctrl: Array, light: Color, dark: Color) -> void:
	var n := 60
	var sides := 22
	var way := func(f: float) -> Vector3:
		var q := clampf(f, 0.0, 1.0) * (ctrl.size() - 1)
		var i := mini(int(q), ctrl.size() - 2)
		return (ctrl[i] as Vector3).cubic_interpolate(ctrl[i + 1], ctrl[maxi(i - 1, 0)], ctrl[mini(i + 2, ctrl.size() - 1)], q - i)
	var rings := 8.0
	var pts := []
	var len_ := 0.0
	for i in n + 1:
		pts.append(way.call(float(i) / n))
	var up := Vector3.UP
	var rows := []
	for i in n + 1:
		if i > 0:
			len_ += (pts[i] as Vector3).distance_to(pts[i - 1])
		var f := float(i) / n
		var t: Vector3 = ((pts[mini(i + 1, n)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		up = (up - t * up.dot(t)).normalized()
		var side := t.cross(up)
		var ph := fposmod(f * rings, 1.0)
		var puff := pow(maxf(sin(PI * ph), 0.0), 0.42)
		var fat := (0.0335 + 0.0185 * sin(minf(f * 1.22, 1.0) * PI * 0.88)) * (0.90 + 0.10 * puff)
		fat *= sqrt(maxf(1.0 - pow(smoothstep(0.86, 1.0, f), 2.2), 0.0))   # (its tip closed round)
		var row := []
		for j in sides + 1:
			var a := TAU * (j % sides) / sides
			var seam := exp(-pow(angle_difference(a, PI) / 0.16, 2.0))   # (along its inside)
			var r := fat * (1.0 - 0.075 * seam)
			var alpha := minf(0.25 + 0.75 * smoothstep(0.0, 0.5, puff), 1.0 - 0.75 * seam)
			var at: Vector3 = (pts[i] as Vector3) + (side * cos(a) + up * sin(a)) * r
			at.y = maxf(at.y, 0.0006)   # (where it lies on the floor it is pressed flat)
			row.append([at, alpha, Vector2(float(j) / sides, len_), f])
		rows.append(row)
	var colour := func(i: int, j: int, ring: int) -> Array:
		var p: Array = rows[i][j]
		return [p[0], _a(dark if ring % 2 == 1 or ring >= int(rings) - 1 else light, p[1]), p[2]]
	FK.grp(st, 0.4)
	for i in n:
		var ring := int((i + 0.5) / n * rings)
		for j in sides:
			var q := [colour.call(i, j, ring), colour.call(i + 1, j, ring), colour.call(i + 1, j + 1, ring), colour.call(i, j + 1, ring)]
			var out: Vector3 = (((q[0][0] as Vector3) + q[2][0]) - pts[i] - pts[i + 1])
			if i == n - 1:
				FK.tri(st, q[0], q[1], q[3], out)
			else:
				FK.quad(st, q[0], q[1], q[2], q[3], out)
	# the stitches that close it, drawn over the seam in a paler thread
	for i in 15:
		var f := 0.10 + 0.80 * i / 14.0
		var k := int(f * n)
		var c: Vector3 = rows[k][sides / 2][0]
		var o := (c - (pts[k] as Vector3)).normalized()
		var t: Vector3 = ((pts[k + 1] as Vector3) - pts[k - 1]).normalized()
		var x := o.cross(t).normalized()
		var on := []
		for e: float in [-1.0, -0.4, 0.4, 1.0]:
			on.append(c + x * e * 0.0050 + t * e * 0.0018 + o * (0.0012 if absf(e) < 0.9 else -0.0008))
		FK.sweep(st, on, [0.0009, 0.0010, 0.0010, 0.0009], _a(light.lightened(0.25) if int(f * rings) % 2 == 1 else dark.lightened(0.06), 1.0), 4, 0.6, x)
