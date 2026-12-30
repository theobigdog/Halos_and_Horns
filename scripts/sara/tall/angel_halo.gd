# The owner-only angel's halo on the tall body: gold branches wound round each other, violet and pink flowers, buds, leaves,
# curling tendrils, two pairs of glassy little wings, swags of pearls with crystal drops, a ribbon of gold dust flying round
# it, stars, and petals that let go and drift down. Everything moves in the shaders on TIME; nothing here is random.
# About 19,000 triangles near by, 6,500 and 4,100 further away (lean_bag.gd).
#
# What flies about it (dust, stars, falling petals) stands at the ring or its middle in the meshes and is carried out by the
# shaders: the crouch measures a crown by its meshes' boxes, and light needs no room under a doorway.
# th: where round the ring, degrees, 0 the front, + toward her left.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")
const Cut = preload("res://scripts/tall/crowns/halo_chandelier.gd")
const Lean = preload("res://scripts/sara/tall/lean_bag.gd")

const R := 0.150
const UP := Vector3.UP
const TILT := 0.13            # the front a little lower, so the ring stands open to whoever looks at her
const ROLL := 0.045           # and a little jaunty

# where the swags hang from; [th, length of the drop (0 none), pink]
const HOOKS := [[0, 0.0, 0], [29, 1.25, 0], [57, 0.95, 1], [84, 1.15, 0], [114, 0.9, 1], [147, 1.05, 1], [180, 0.9, 1], [213, 1.05, 0], [246, 0.9, 0],
		[276, 1.15, 1], [303, 0.95, 0], [331, 1.25, 0]]


enum {STILL, BLOOM, SWING, WING, BREEZE, FALL}                      # how a hinge moves (MOVE)
enum {PEARL, GILT, HEART, FILAMENT, ANTHER, STEM}                   # the beads' and wires' parts
const THIN := [[2, 2], [4, 3]]                                      # a tube's simpler versions: every nth ring, every nth side

static var _cache := {}


# In the head bone's space, fitted to the head's hull (so any head can wear it).
static func crown(hull: PackedVector3Array) -> Node3D:
	# (its size from the head's width a little under the top: pigtails, bows and hats lower down don't count)
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull:
		if absf(p.y - (top - 0.06)) < 0.01:
			rx = maxf(rx, absf(p.x))
		if p.y > top - 0.1:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.107
	var zc := (z0 + z1) * 0.5 if z1 > z0 else 0.0
	var k := clampf(rx / 0.107, 0.6, 2.5)
	var n := Node3D.new()
	n.name = "SaraHalo"
	var h := Node3D.new()
	h.name = "Ring"
	h.position = Vector3(0, top + 0.054 * k, zc)
	h.rotation = Vector3(TILT, 0, ROLL)
	h.scale = Vector3.ONE * k
	n.add_child(h)
	var two := "diffuse_burley, cull_disabled"
	_put(h, "Gold", C.mat("sara_halo_gold", MOVE + PLAIN + GOLD))
	_put(h, "Blooms", C.mat("sara_halo_bloom", MOVE + PLAIN + BLOOMS, {}, two))
	_put(h, "Beads", C.mat("sara_halo_bead", Lean.FACING + MOVE + BEADS, {}, two))
	_put(h, "Crystal", C.mat("sara_halo_crystal", MOVE + PLAIN + CRYSTAL))
	_put(h, "Wings", C.mat("sara_halo_wing", MOVE + PLAIN + WINGS, {}, two + ", depth_draw_never"))
	_put(h, "Lights", C.mat("sara_halo_light", BILL + LIGHTS, {}, "unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled"))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.9, 0.86)
	l.light_energy = 0.3
	l.omni_range = 1.2 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = Vector3(0, top + 0.06, zc)
	n.add_child(l)
	return n


static func _put(h: Node3D, what: String, mat: Material) -> void:
	var mi: MeshInstance3D = C.put(h, what, mesh(what), mat)
	mi.custom_aabb = AABB(Vector3(-0.32, -0.32, -0.32), Vector3(0.64, 0.6, 0.64))   # (all it reaches, for the camera only)


static func mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b := Lean.Bag.new()
		b.use(["head"])
		b.moves = what != "Lights"
		match what:
			"Gold": _gold(b)
			"Blooms": _blooms(b)
			"Beads": _beads(b)
			"Crystal": _crystal(b)
			"Wings": _wings(b)
			"Lights": _lights(b)
		_cache[what] = b.finish(0.0009, 0.0035)
	return _cache[what]


static func _dir(th: float) -> Vector3:
	return Vector3(sin(deg_to_rad(th)), 0, cos(deg_to_rad(th)))


static func _along(th: float) -> Vector3:
	return Vector3(cos(deg_to_rad(th)), 0, -sin(deg_to_rad(th)))


static func _at(th: float, out: float, up: float) -> Vector3:
	return _dir(th) * (R + out) + UP * up


static func _h(x: float) -> float:
	return K.hash1(x * 3.71 + 0.93)


# ---------------- gold ----------------

# The winding branches: [radius, how far out it swings, how far up, turns, phase, wobble, rings, sides]
const BRANCHES := [[0.0098, 0.0035, 0.0035, 3.0, 0.4, 0.002, 64, 8], [0.0072, 0.0115, 0.0115, 4.0, 2.1, 0.002, 72, 6],
		[0.0044, 0.0165, 0.0170, 7.0, 0.0, 0.003, 88, 5], [0.0040, 0.0175, 0.0165, -6.0, 1.3, 0.003, 80, 5],
		[0.0025, 0.0185, 0.0195, 10.0, 4.0, 0.003, 104, 4]]
const CURL := 21              # rings along a tendril


static func _branch_at(i: int, th: float) -> Vector3:
	var s: Array = BRANCHES[i]
	var a := deg_to_rad(th)
	var g: float = float(s[3]) * a + float(s[4]) + 0.35 * sin(a * 2.0 + i)
	var w: float = float(s[5]) * sin(a * 5.0 + i * 2.0)
	return _at(th, (float(s[1]) + w) * cos(g), (float(s[2]) + w) * sin(g))


# UV.x round a branch, UV2 (once round the ring 0..1, which branch; 6 a tendril); COLOR.r 1: a tendril
static func _gold(b: Lean.Bag) -> void:
	for i in BRANCHES.size():
		var n: int = BRANCHES[i][6]
		var sides: int = BRANCHES[i][7]
		var rings := []
		var u2 := []
		for j in n + 1:
			var th := 360.0 * j / n
			var p := _branch_at(i, th)
			var t := (_branch_at(i, th + 0.6) - _branch_at(i, th - 0.6)).normalized()
			var sd := t.cross(UP).normalized()
			var up := sd.cross(t)
			# (a branch, not a pipe: it swells and thins, with a knot here and there; a tube of few sides is drawn a little fuller)
			var r: float = float(BRANCHES[i][0]) * (1.0 + 0.10 * sin(deg_to_rad(th) * 7.0 + i * 1.9) + 0.08 * sin(deg_to_rad(th) * 12.0 + i)) / sqrt(cos(PI / sides))
			var ring := []
			for q in sides:
				var a := TAU * q / sides
				ring.append(p + (sd * cos(a) + up * sin(a)) * r)
			rings.append(ring)
			u2.append(Vector2(th / 360.0, i))
		b.paint(Color(0, 0, 0), 0.0)
		b.pipe(rings, THIN if i < 2 else [[2, 2], [4, 2]], false, u2)
	# tendrils: [th, side (+1 curls toward +th), size, rise (+1 up, -1 down), lean outward]
	for c: Array in [[-13, -1, 0.9, 1, 0.2], [14, 1, 0.75, 1, 0.3], [-36, -1, 1.2, 1, 0.1], [35, 1, 1.15, 1, 0.1], [-66, -1, 1.45, 1, 0.0], [67, 1, 1.4, 1, 0.05],
			[-20, 1, 0.8, -1, 0.7], [22, -1, 0.8, -1, 0.7], [-104, 1, 1.0, 1, 0.3], [101, -1, 0.9, 1, 0.3], [-112, -1, 0.9, -1, -0.6], [118, 1, 0.9, -1, -0.6],
			[-158, 1, 1.1, 1, 0.1], [160, -1, 1.1, 1, 0.1], [-168, -1, 0.9, -1, -0.5], [166, 1, 0.9, -1, -0.5], [-88, 1, 0.8, -1, 0.6], [92, 1, 0.8, -1, 0.6]]:
		_tendril(b, c[0], c[1], c[2], c[3], c[4])


static func _tendril(b: Lean.Bag, th: float, side: float, k: float, rise: float, lean: float) -> void:
	var o := _dir(th)
	var t := _along(th) * side
	var up := (UP * rise + o * lean).normalized()
	var root := _at(th, 0.004, 0.010 * rise)
	# out along the ring, up, and over into a spiral turning back in on itself
	var pts := [root - t * 0.012 * k - up * 0.004, root, root + t * 0.012 * k + up * 0.006 * k]
	var cen := root + t * 0.016 * k + up * 0.026 * k
	for i in 26:
		var f := i / 25.0
		var a := -PI * 0.42 + f * TAU * 1.45
		var r := 0.0150 * k * pow(1.0 - f, 0.85) + 0.0018 * k
		pts.append(cen + t * cos(a) * r + up * sin(a) * r + o * 0.003 * f)
	# (its rings closer together where it turns tighter)
	var fine: Array = K.spline(pts, 160)
	var path := [fine[0]]
	var turned := 0.0
	var all := 0.0
	var turns := [0.0]
	for i in range(1, fine.size() - 1):
		all += ((fine[i + 1] as Vector3) - fine[i]).angle_to((fine[i] as Vector3) - fine[i - 1]) + 0.012
		turns.append(all)
	for i in range(1, turns.size()):
		if turns[i] - turned >= all / (CURL - 1):
			turned += all / (CURL - 1)
			path.append(fine[i])
	path.append(fine[-1])
	var fr: Array = K.frames(path, o)
	var rings := []
	var u2 := []
	var acc := 0.0
	var total := 0.0
	for i in range(1, path.size()):
		total += (path[i] as Vector3).distance_to(path[i - 1])
	for i in path.size():
		if i > 0:
			acc += (path[i] as Vector3).distance_to(path[i - 1])
		var f := acc / total
		var r := 0.0034 * pow(k, 0.5) * lerpf(1.0, 0.52, f) * (1.0 + 0.45 * smoothstep(0.90, 0.985, f)) * (0.55 if i == path.size() - 1 else 1.0)
		var ring := []
		for q in 5:
			var a := TAU * q / 5
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r)
		rings.append(ring)
		u2.append(Vector2(fposmod(th / 360.0 + side * 0.03 * f, 1.0), 6.0))
	b.paint(Color(0, 0, 0), 1.0)
	b.hinge(root, o, 0.05 * side, BREEZE, _h(th))
	b.pipe(rings, [[2, 2], [3, 2]], true, u2)
	b.still()


# ---------------- flowers and leaves ----------------

# [th, out, up, how it faces: outward, upward, along, petal length, petals, violet, how far open (degrees the petals stand up), breathing]
const FLOWERS := [
	[0, 0.017, 0.004, 1.0, 0.35, 0.0, 0.0365, 6, 1, 14.0, 0.07],
	[180, 0.006, 0.020, -0.35, 0.95, 0.0, 0.0350, 6, 1, 18.0, 0.07],
	[-79, 0.016, 0.004, 0.75, 0.30, 0.62, 0.0310, 5, 0, 16.0, 0.08],
	[80, 0.016, 0.006, 0.75, 0.30, -0.62, 0.0310, 5, 0, 16.0, 0.08],
	[-146, 0.006, 0.020, -0.1, 1.0, -0.35, 0.0300, 6, 0, 26.0, 0.08],
	[144, 0.006, 0.020, -0.1, 1.0, 0.35, 0.0300, 6, 0, 26.0, 0.08],
	[-43, 0.017, -0.003, 1.0, 0.15, -0.2, 0.0215, 6, 1, 42.0, 0.13],
	[53, 0.012, 0.016, 0.8, 0.75, 0.2, 0.0200, 6, 1, 46.0, 0.13]]
# [th, out, up of the stem's root, the stem: outward, upward, along, its length, size, violet]
const BUDS := [
	[-52, -0.004, 0.012, 0.0, 1.0, -0.25, 0.024, 1.15, 0], [43, 0.0, 0.012, 0.0, 1.0, 0.3, 0.026, 1.25, 0], [-124, 0.0, 0.012, 0.2, 1.0, 0.45, 0.018, 1.2, 0],
	[95, 0.012, 0.006, 0.9, 0.55, 0.0, 0.020, 1.05, 0], [88, 0.010, 0.012, 0.5, 1.0, -0.3, 0.024, 0.95, 0], [-167, 0.0, 0.012, 0.0, 1.0, -0.35, 0.030, 1.05, 0],
	[163, 0.0, 0.012, 0.0, 1.0, 0.3, 0.030, 1.15, 0], [157, 0.002, 0.012, 0.1, 1.0, -0.35, 0.024, 0.95, 0], [128, 0.0, 0.012, 0.1, 1.0, 0.1, 0.018, 1.05, 0],
	[-68, 0.012, -0.006, 0.9, -0.35, -0.3, 0.014, 0.9, 0], [27, 0.016, 0.004, 1.0, 0.2, 0.4, 0.009, 0.9, 0], [-26, 0.016, 0.0, 1.0, -0.2, -0.4, 0.009, 0.85, 0],
	[-134, 0.002, 0.012, 0.1, 1.0, 0.1, 0.016, 0.85, 1], [135, 0.002, 0.014, 0.4, 1.0, -0.5, 0.013, 0.8, 1], [100, 0.010, -0.004, 1.0, -0.2, 0.4, 0.012, 0.85, 1],
	[-95, 0.012, 0.004, 1.0, 0.45, 0.2, 0.013, 0.85, 1], [64, 0.015, 0.006, 1.0, 0.5, 0.0, 0.013, 0.8, 1]]



static func _facing(f: Array) -> Vector3:
	return (_dir(f[0]) * float(f[3]) + UP * float(f[4]) + _along(f[0]) * float(f[5])).normalized()


# Petals (part 0), leaves (1) and the closed hearts of the buds (2)
static func _blooms(b: Lean.Bag) -> void:
	for i in FLOWERS.size():
		var f: Array = FLOWERS[i]
		_flower(b, _at(f[0], f[1], f[2]), _facing(f), f[6], f[7], f[8], f[9], f[10], i * 0.29)
	for i in BUDS.size():
		var u: Array = BUDS[i]
		_bud(b, _at(u[0], u[1], u[2]), _facing(u), u[6], u[7], u[8], fposmod(i * 0.381, 1.0))
	# the petals that let go: built at the flower they leave, FALL takes them from there
	for i in 6:
		var th: float = [-79, 80, 53, 144, -146, -43][i]
		var at := _at(th, 0.024, -0.014)          # (from behind the flower, so it slips out from under it)
		b.hinge(at, _dir(th), _h(i + 40.0), FALL, i / 6.0 + 0.03)
		_petal(b, at - Vector3(0.014, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3.UP, 0.028, 0.0112, 0.12, 0.45, _h(i + 50.0), 1 if i in [2, 5] else 0, 0.0, 6, 4)
	b.still()
	_leaves(b)


static func _flower(b: Lean.Bag, at: Vector3, face: Vector3, ln: float, n: int, violet: int, stand: float, amt: float, ph: float) -> void:
	var u := face.cross(UP if absf(face.y) < 0.9 else Vector3(0, 0, -1)).normalized()
	var w := u.cross(face).normalized()            # (up the flower, so a petal points straight up)
	for i in n:
		var a := TAU * i / n + PI * 0.5
		var o := u * cos(a) + w * sin(a)
		var t := face.cross(o).normalized()
		# every second petal lies a little behind its neighbors
		var back := i % 2 == 1 and n == 6
		var e := deg_to_rad(stand - (5.0 if back else 0.0) + 5.0 * (_h(i + ph * 7.0) - 0.5))
		var d := o * cos(e) + face * sin(e)
		var nn := face * cos(e) - o * sin(e)
		var root := at + o * ln * 0.07 - face * (0.0012 if back else 0.0)
		b.hinge(root, o.cross(face), amt, BLOOM, ph + 0.02 * i)
		_petal(b, root, d, t, nn, ln * (0.96 if back else 1.0), ln * (0.31 if violet else 0.38), -0.10, 0.30, _h(i * 3.0 + ph), violet, stand / 90.0, 7, 4)


# One petal from its root along d, `nn` its upper side; bow: how it arches along its length, cup: its edges raised.
static func _petal(b: Lean.Bag, root: Vector3, d: Vector3, side: Vector3, nn: Vector3, ln: float, wd: float, bow: float, cup: float, h1: float, violet: int, shut: float, nu: int, nv: int) -> void:
	b.paint(Color(h1, violet, shut), 0.0)
	b.sheet(nu, nv, func(u: float, v: float) -> Vector3:
		# (its rows closer together toward the point, where the outline turns)
		u = 1.0 - pow(1.0 - u, 1.35)
		var x := (v - 0.5) * 2.0
		var w := wd * _wide(u, violet)
		var lift := ln * (-bow * sin(PI * u) - 0.10 * u * u * u) + cup * w * x * x * (1.0 - 0.4 * u) + ln * 0.02 * sin(u * 8.0 + h1 * 9.0) * absf(x) * u
		return root + d * ln * u + side * x * w * (1.0 - 0.08 * x * x) + nn * lift, [[2, 2], [3, 4]])


static func _wide(u: float, violet: int) -> float:
	var peak := 0.52 if violet else 0.62
	if u < peak:
		return 0.26 + 0.74 * sin(PI * 0.5 * u / peak)
	return maxf(1.0 - pow((u - peak) / (1.0 - peak), 1.7 if violet else 2.6), 0.0)


static func _bud(b: Lean.Bag, at: Vector3, d: Vector3, stem: float, k: float, violet: int, ph: float) -> void:
	var tip := at + d * stem
	var u := d.cross(Vector3(0.3, 0.2, 0.93)).normalized()
	var w := d.cross(u).normalized()
	b.still()
	var rings := []
	for q: Array in [[0.0005, 0.0006], [0.0085, 0.0034], [0.0165, 0.0003]]:
		var ring := []
		for j in 5:
			var a := TAU * (j + 0.5) / 5.0
			ring.append(tip + d * float(q[0]) * k + (u * cos(a) + w * sin(a)) * float(q[1]) * k)
		rings.append(ring)
	b.paint(Color(violet, 0.5, 0), 2.0)
	b.pipe(rings, [[1, 1], [2, 1]])
	for i in 5:
		var a := TAU * i / 5.0
		var o := u * cos(a) + w * sin(a)
		var t := d.cross(o).normalized()
		var e := deg_to_rad(83.0)
		var root := tip + d * 0.001 * k + o * 0.0016 * k
		b.hinge(root, o.cross(d), 0.26, BLOOM, ph)
		_petal(b, root, o * cos(e) + d * sin(e), t, d * cos(e) - o * sin(e), 0.0215 * k, 0.0066 * k, 0.17, 0.55, _h(i + ph), violet, 0.85, 4, 2)


static func _leaves(b: Lean.Bag) -> void:
	# [th, out, up, points: outward, upward, along, length]
	for l: Array in [[-19, 0.004, 0.012, 0.05, 1.0, -0.42, 0.034], [19, 0.004, 0.012, 0.05, 1.0, 0.45, 0.036], [-10, 0.014, -0.010, 0.55, -0.7, -0.65, 0.031],
			[10, 0.014, -0.010, 0.55, -0.6, 0.75, 0.031], [40, 0.012, -0.004, 0.75, -0.12, 0.75, 0.032], [-33, 0.004, 0.012, 0.0, 0.62, -0.7, 0.024],
			[-62, 0.012, -0.006, 1.0, -0.15, -0.35, 0.033], [-70, 0.012, 0.006, 0.7, 0.5, 0.6, 0.024], [-92, 0.012, 0.004, 1.0, 0.25, -0.4, 0.031],
			[-86, -0.010, 0.006, -0.5, 0.9, 0.2, 0.028], [70, 0.012, -0.006, 0.9, -0.35, -0.35, 0.028], [90, 0.012, -0.004, 0.95, -0.3, 0.45, 0.032],
			[104, 0.012, 0.006, 1.0, 0.25, 0.3, 0.030], [56, -0.004, 0.012, -0.2, 1.0, 0.5, 0.026], [-162, 0.0, 0.012, 0.0, 1.0, 0.55, 0.032],
			[-170, -0.010, -0.010, -0.6, -0.75, 0.4, 0.026], [168, -0.010, -0.010, -0.6, -0.75, -0.4, 0.027], [152, -0.012, -0.010, -0.6, -0.8, 0.3, 0.025],
			[-134, -0.012, -0.010, -0.6, -0.7, 0.4, 0.024], [-154, 0.012, 0.004, 0.9, 0.3, 0.5, 0.028], [153, 0.012, 0.004, 0.9, 0.3, -0.5, 0.028],
			[172, 0.012, 0.004, 0.9, 0.2, 0.5, 0.030], [-173, 0.012, 0.004, 0.9, 0.2, -0.5, 0.030], [126, 0.010, 0.008, 0.8, 0.5, 0.6, 0.026]]:
		var th: float = l[0]
		var o := _dir(th)
		var d := (o * float(l[3]) + UP * float(l[4]) + _along(th) * float(l[5])).normalized()
		var ln: float = l[6]
		var root := _at(th, l[1], l[2])
		# its face turned outward and up, toward whoever looks at her
		var nn := (o * 0.8 + UP * 0.6 + Vector3(0, 0, 0.35))
		nn = (nn - d * nn.dot(d)).normalized()
		var side := d.cross(nn)
		var h1 := _h(th)
		b.hinge(root, side, 0.10, BREEZE, h1)
		b.paint(Color(h1, 0, 0), 1.0)
		b.sheet(7, 2, func(u: float, v: float) -> Vector3:
			var x := (v - 0.5) * 2.0
			var w := ln * 0.27 * pow(maxf(sin(PI * pow(u, 0.78)), 0.0), 0.85) + 0.0006 * (1.0 - u)
			return root + d * ln * u + side * x * w + nn * (absf(x) * w * 0.38 - ln * 0.20 * u * u), [[2, 1], [4, 1]])
	b.still()


# ---------------- beads and wires: pearls, the flowers' hearts, stems ----------------

static func _hook(h: Array) -> Vector3:
	return _at(float(h[0]), 0.006, -0.0165)


static func _down() -> Vector3:
	return (Basis.from_euler(Vector3(TILT, 0, ROLL)).inverse() * Vector3.DOWN).normalized()


static func _bead(b: Lean.Bag, part: int, p: Vector3, r: float, ph := 0.5, violet := 0.0, far := true) -> void:
	b.paint(Color(ph, violet, 0), part)
	b.bead(p, r, far)


static func _wire(b: Lean.Bag, part: int, path: Array, r: float, thin := [2, 0]) -> void:
	b.paint(Color.WHITE, part)
	b.wire(path, r, thin)


static func _beads(b: Lean.Bag) -> void:
	var down := _down()
	for i in HOOKS.size():
		var p := _hook(HOOKS[i])
		var q := _hook(HOOKS[(i + 1) % HOOKS.size()])
		var sag := 0.030 + 0.007 * _h(i + 3.0)
		_bead(b, GILT, p, 0.0036)
		b.hinge(p, q - p, 0.16, SWING, i * 0.37)
		var line := []
		for j in 25:
			var t := j / 24.0
			line.append(p.lerp(q, t) + down * sag * (1.0 - pow(absf(t * 2.0 - 1.0), 2.2)) + _dir(float(HOOKS[i][0]) + 14.0) * 0.004 * sin(PI * t))
		var string := []
		for j in 13:
			string.append(line[j * 2])
		_wire(b, GILT, string, 0.0006)
		for j in 13:
			var t := (j + 0.5) / 13.0
			var f := t * 24.0
			var k := mini(int(f), 23)
			_bead(b, PEARL, (line[k] as Vector3).lerp(line[k + 1], f - k), 0.0033 if j % 3 == 1 else 0.0022, _h(i * 20.0 + j))
		# the beads a drop hangs on
		if float(HOOKS[i][1]) > 0.0:
			b.hinge(p, _along(HOOKS[i][0]), 0.17, SWING, i * 0.61)
			_bead(b, PEARL, p + down * 0.0055, 0.0022, 0.2)
			_bead(b, PEARL, p + down * 0.0105, 0.0030, 0.7)
			_bead(b, GILT, p + down * 0.0148, 0.0023)
		b.still()
	for i in FLOWERS.size():
		var f: Array = FLOWERS[i]
		_heart(b, _at(f[0], f[1], f[2]), _facing(f), f[6], f[8], i * 0.29)
	for i in BUDS.size():
		var u: Array = BUDS[i]
		var at := _at(u[0], u[1], u[2])
		var d := _facing(u)
		var tip := at + d * float(u[6])
		_wire(b, STEM, K.spline([at - d * 0.006, at + d * float(u[6]) * 0.5 + d.cross(Vector3(0.3, 0.2, 0.93)).normalized() * 0.0018, tip], 4), 0.0013, [2, 3])
		_bead(b, STEM, tip + d * 0.002 * float(u[7]), 0.0038 * float(u[7]), 0.5, u[8])


static func _heart(b: Lean.Bag, at: Vector3, face: Vector3, ln: float, violet: int, ph: float) -> void:
	var u := face.cross(UP if absf(face.y) < 0.9 else Vector3(0, 0, -1)).normalized()
	var w := u.cross(face).normalized()
	_bead(b, HEART, at + face * ln * 0.03, ln * 0.15, 0.5, violet)
	# violet: a crown of gold beads close round the heart; pink: long stamens spread like a fan
	var m := 10 if violet else 13
	for i in m:
		var a := TAU * (i + 0.3 * _h(i + ph)) / m
		var o := u * cos(a) + w * sin(a)
		var reach := ln * (0.20 if violet else 0.34 + 0.10 * _h(i * 2.0 + ph))
		var high := ln * (0.13 if violet else 0.34 + 0.12 * _h(i * 5.0 + ph))
		var tip := at + o * reach + face * high
		if not violet:
			_wire(b, FILAMENT, [at + o * reach * 0.25, at + o * reach * 0.6 + face * high * 0.62, tip], 0.00075, [2, 0])
		_bead(b, ANTHER, tip, ln * (0.062 if violet else 0.050), _h(i + 5.0), violet)


static func _crystal(b: Lean.Bag) -> void:
	for i in HOOKS.size():
		var h: Array = HOOKS[i]
		var k: float = h[1]
		if k == 0.0:
			continue
		var p := _hook(h)
		b.hinge(p, _along(h[0]), 0.17, SWING, i * 0.61)
		Cut._cut(b, p + _down() * 0.0155, _down(), [[0.0, 0.0008], [0.0100 * k, 0.0056 * k], [0.0135 * k, 0.0056 * k], [0.0315 * k, 0.0]], 6, i * 0.7, float(h[2]), i / 12.0)
	b.still()


# ---------------- fairy wings ----------------

static func _wings(b: Lean.Bag) -> void:
	for sd: float in [-1.0, 1.0]:
		var th := 113.0 * sd
		var o := _dir(th)
		var root := _at(th, 0.004, 0.013)
		var axis := (UP + o * 0.30).normalized()
		var nn := (Vector3(0, 0, 0.95) + o * 0.45)
		nn = (nn - axis * nn.dot(axis)).normalized()
		var side := axis.cross(nn) * -1.0
		if side.dot(o) < 0.0:
			side = -side                              # (side: away from her)
		# [which way (+1 away from her), degrees from upright, length, half-width, lower]
		for w: Array in [[1, 35.0, 0.110, 0.0250, 0], [-1, 15.0, 0.094, 0.0190, 0], [1, 84.0, 0.064, 0.0165, 1], [-1, 66.0, 0.038, 0.0105, 1]]:
			var s: float = w[0]
			var a := deg_to_rad(w[1])
			var d := axis * cos(a) + side * s * sin(a)
			var ac := axis * -sin(a) + side * s * cos(a)       # across it, downward
			var ln: float = w[2]
			var wd: float = w[3]
			b.hinge(root, axis * signf((side * s).cross(nn).dot(axis)), 1.0, WING, 0.0 if sd < 0.0 else 0.5)
			b.paint(Color(0.0 if sd < 0.0 else 1.0, float(w[4]), 0.5 + 0.5 * s), 0.0)
			b.sheet(12, 6, func(u: float, v: float) -> Vector3:
				var x := (v - 0.5) * 2.0
				var pr := pow(maxf(sin(PI * pow(u, 1.18)), 0.0), 0.72) * (1.0 - 0.25 * smoothstep(0.7, 1.0, u)) + 0.03 * (1.0 - u)
				var y := x * wd * pr * (1.35 if x > 0.0 else 0.85)
				# the point bends outward a little, the wing is hollow like a petal
				return root + d * ln * u + ac * (y + ln * 0.10 * u * u - ln * 0.05 * u) + nn * (0.10 * ln * sin(PI * u) * (1.0 - x * x) - 0.05 * ln * u * u + (0.0 if w[4] == 0 else -0.002)),
					[[2, 2], [3, 3]])
	b.still()


# ---------------- lights: each a triangle turned to the camera by its shader ----------------

# parts: 0 a speck of the ribbon, 1 its soft shine, 2 its head; 3 glitter on the gold, 4 a star in the air, 5 a crystal's
# glint; 6 the shine round the ring
const SPECKS := 1100
const SHINES := 60


static func _lights(b: Lean.Bag) -> void:
	for i in 20:
		b.paint(Color(fposmod(i * 0.38, 1.0), 0.055, 0), 6.0)
		b.spark(_at(i * 18.0, 0.0, 0.0), 0.05)
	for i in SHINES:
		b.paint(Color(_h(i + 1.5), _h(i + 7.7), _h(i + 3.3)), 1.0)
		b.spark(Vector3.ZERO, 0.021, (i + 0.5) / SHINES)
	for i in SPECKS:
		var s := pow((i + 0.5) / SPECKS, 1.25)          # (thicker near its head)
		b.paint(Color(_h(i * 1.3 + 11.0), _h(i * 2.1 + 5.0), _h(i * 0.7 + 23.0)), 0.0)
		b.spark(Vector3.ZERO, 0.0010 + 0.0023 * pow(_h(i + 60.0), 4.2), s, true, i % 2 == 0)
	b.paint(Color(0.5, 0.5, 0.5), 2.0)
	b.spark(Vector3.ZERO, 0.017)
	# the glitter on the gold
	for i in 60:
		var th := 360.0 * (i + 0.8 * _h(i + 2.0)) / 60.0
		var p := _branch_at(i % 4, th) + (UP * 0.8 + _dir(th) * (_h(i + 8.0) - 0.3)).normalized() * float(BRANCHES[i % 4][0])
		b.paint(Color(_h(i * 1.7), _h(i + 90.0), th / 360.0), 3.0)
		b.spark(p, 0.0055 + 0.0055 * _h(i + 33.0))
	# the stars in the air round it (the shader gives each a new place every time it has faded away)
	for i in 20:
		b.paint(Color((i + 0.5) / 20.0, _h(i + 12.0), _h(i + 71.0)), 4.0)
		b.spark(Vector3.ZERO, 0.010 + 0.013 * pow(_h(i + 44.0), 2.0), float(i))
	# and one glint for every crystal
	for i in HOOKS.size():
		if float(HOOKS[i][1]) > 0.0:
			b.paint(Color(0, 0, i / 12.0), 5.0)
			b.spark(_hook(HOOKS[i]) + _down() * (0.0155 + 0.0115 * float(HOOKS[i][1])), 0.016)


# ================================================================ shaders

# The whole halo floats; and what hangs on a hinge turns about it. moved(p): where a point built at p is now, `nrm` turned along.
const MOVE := """
varying vec3 no;
varying float wave;
vec3 afloat(vec3 v) {
	v.y += 0.0035 * sin(TIME * 0.9) + v.x * 0.020 * sin(TIME * 0.57) + v.z * 0.022 * sin(TIME * 0.71 + 1.3);
	return v;
}
vec3 turned(vec3 v, vec3 a, float g) { return v * cos(g) + cross(a, v) * sin(g) + a * dot(a, v) * (1.0 - cos(g)); }
// a pair of little wings: a few soft beats, a long rest; the other pair answers
float beats(float t, float ph) {
	float c = mod(t + ph * 5.6 + 0.4, 5.6);
	float on = smoothstep(0.0, 0.5, c) * (1.0 - smoothstep(1.6, 2.6, c));
	return 0.16 + 0.10 * sin(t * 1.15 + ph * 4.0) + on * 0.62 * (0.5 - 0.5 * cos(TAU * 1.1 * c));      // (slow: nothing on her blinks more than twice a second)
}
vec3 moved(vec3 p, inout vec3 nrm, vec4 c1, vec4 c2, vec2 uv, vec3 col, out float wave_) {
	int kind = int(floor(c2.w));
	float ph = fract(c2.w);
	vec3 h = c1.xyz;
	vec3 a = c2.xyz;
	float amt = c1.w;
	float t = TIME;
	float g = 0.0;
	wave_ = 0.0;
	if (kind == 1) {
		// flowers and buds open and close, one after the other
		wave_ = sin(t * 0.75 - ph * TAU);
		g = amt * (wave_ * 0.8 + 0.2 * sin(t * 1.3 + ph * 11.0));
	} else if (kind == 2) {
		g = amt * (0.65 * sin(t * 1.55 + ph * TAU) + 0.35 * sin(t * 2.35 + ph * 17.0));
	} else if (kind == 3) {
		g = beats(t, ph) * (1.0 - 0.30 * col.g) - 0.10 * uv.y * uv.y * cos(t * 2.0 + ph * TAU);
		// (they whirl like paper: the point follows the root)
		g -= 0.10 * uv.y;
	} else if (kind == 4) {
		g = amt * (0.7 * sin(t * 0.95 + ph * TAU) + 0.3 * sin(t * 1.9 + ph * 15.0));
	}
	vec3 v = h + turned(p - h, a, g);
	vec3 n = turned(nrm, a, g);
	if (kind == 5) {
		// a petal lets go, is carried out and up a little, and rocks down
		float c = fract(t / 9.0 + ph);
		float size = smoothstep(0.0, 0.07, c) * (1.0 - smoothstep(0.80, 1.0, c));
		vec3 around = vec3(a.z, 0.0, -a.x);
		float rock = sin(c * 17.0 + amt * 6.0);
		vec3 q = turned(p - h, vec3(0.0, 1.0, 0.0), amt * TAU + c * 4.0);
		q = turned(q, around, 0.65 * rock + 1.05);
		n = turned(turned(nrm, vec3(0.0, 1.0, 0.0), amt * TAU + c * 4.0), around, 0.65 * rock + 1.05);
		v = h + q * size + a * (0.075 * smoothstep(0.0, 0.7, c)) + around * (0.030 * rock * smoothstep(0.05, 0.3, c) + 0.05 * (amt - 0.5) * c)
				+ vec3(0.0, 0.045 * sin(min(c * 5.0, PI)) - 0.27 * c * c - 0.006 * abs(rock), 0.0);
	}
	nrm = normalize(n);
	return afloat(v);
}
"""

const PLAIN := """
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	no = NORMAL;
	float w;
	vec3 n = NORMAL;
	VERTEX = moved(rp, n, CUSTOM1, CUSTOM2, UV, vc, w);
	NORMAL = n;
	wave = w;
}
"""

const GOLD := """
void fragment() {
	vec3 mid = vec3(rp.x, 0.0, rp.z);
	mid = normalize(mid) * 0.150;
	// grain along the branches, drawn out and softly twisted
	float th = UV2.x * TAU;
	float gr = n3(vec3(UV.x * 7.0 + th * 2.0, th * 9.0, UV2.y * 7.0));
	float fine = n3(vec3(UV.x * 22.0 + th * 5.0, th * 26.0, UV2.y * 3.0));
	float far = clamp(1.5 - length(fwidth(rp)) * 420.0, 0.0, 1.0);
	NORMAL = relief(VERTEX, NORMAL, (gr * 0.0011 + fine * 0.00035) * far * (pt < 0.5 && UV2.y < 1.5 ? 1.0 : 0.22));
	vec3 r = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 c = metal(vec3(0.46, 0.21, 0.03), vec3(0.88, 0.57, 0.13), vec3(1.0, 0.88, 0.50), r);
	// deeper and redder where the branches lie against each other
	float open = 0.5 + 0.5 * dot(normalize(no), normalize(rp - mid + vec3(0.0, 0.003, 0.0)));
	open = pt < 0.5 && UV2.y < 5.5 ? smoothstep(0.0, 0.75, open) : 1.0;
	c = mix(c * vec3(0.72, 0.52, 0.40), c, open);
	// the gleam: a soft bright place with a long tail running round the gold, a fainter one opposite
	float d = fract(UV2.x - TIME * 0.115 + 0.5) - 0.5;
	float g = d > 0.0 ? exp(-d * d * 700.0) : exp(-d * d * 90.0);
	float d2 = fract(UV2.x - TIME * 0.115) - 0.5;
	g += 0.4 * (d2 > 0.0 ? exp(-d2 * d2 * 700.0) : exp(-d2 * d2 * 120.0));
	float shine = 0.35 + 0.65 * smoothstep(-0.3, 0.7, r.y);
	// glitter in the metal: grains that swell and fade, each in its own time
	vec3 cell = rp * 330.0;
	ivec3 id = ivec3(floor(cell));
	float k = rnd(id);
	vec3 f = fract(cell) - 0.5;
	float spark = pow(0.5 + 0.5 * sin(TIME * (0.9 + 1.1 * fract(k * 7.1)) + k * 80.0), 6.0) * smoothstep(0.62, 0.7, k) * smoothstep(0.42, 0.06, length(f)) * far;
	ALBEDO = lin(c) * 0.72;
	METALLIC = 0.30;
	ROUGHNESS = 0.26;
	SPECULAR = 0.6;
	EMISSION = lin(c) * (0.08 + 0.07 * open) + lin(vec3(1.0, 0.80, 0.38)) * g * shine * 1.0 + lin(vec3(1.0, 0.93, 0.72)) * spark * (1.0 + 0.8 * g);
}
"""

const BLOOMS := """
void petal(vec2 uv, vec3 vtx, vec3 view, bool front, inout vec3 nrm, out vec3 alb, out vec3 emi, out vec3 back, out float rough) {
	float u = clamp(uv.y, 0.0, 1.0);
	float x = (uv.x - 0.5) * 2.0;
	float face = abs(dot(normalize(nrm), view));
	float cloud = n3(vec3(x * 2.2, u * 3.0, vc.r * 40.0));
	bool violet = vc.g > 0.5;
	vec3 throat = violet ? vec3(0.26, 0.06, 0.58) : vec3(0.80, 0.20, 0.50);
	vec3 body = violet ? vec3(0.50, 0.26, 0.88) : vec3(0.94, 0.44, 0.72);
	vec3 rim = violet ? vec3(0.72, 0.52, 1.0) : vec3(1.0, 0.74, 0.88);
	float k = u + 0.25 * (cloud - 0.5);
	vec3 c = mix(throat, body, smoothstep(0.10, 0.45, k));
	c = mix(c, rim, clamp(smoothstep(0.55, 1.05, k) * 0.75 + smoothstep(0.55, 1.0, abs(x)) * 0.55 * smoothstep(0.15, 0.4, u), 0.0, 1.0));
	// veins from the heart out, and a crease down the middle
	float fw = fwidth(x) * 4.0;
	float far = clamp(1.5 - fw * 2.0, 0.0, 1.0);
	float q = abs(x) * 4.0;
	float vein = smoothstep(0.13 + fw, 0.02, abs(fract(q + 0.5) - 0.5)) * far * smoothstep(1.0, 0.5, u);
	c = mix(c, throat, vein * (violet ? 0.50 : 0.38));
	c = mix(c, throat, 0.5 * smoothstep(0.10 + fw, 0.0, abs(x)) * smoothstep(0.75, 0.2, u));
	c = mix(c, violet ? c : body * 0.97, 0.45 * smoothstep(0.5, 0.9, vc.b));     // (a bud keeps its color)
	nrm = relief(vtx, nrm, -0.00016 * vein + 0.0001 * cloud);
	if (!front) { c = mix(c, body, 0.3); }
	c *= mix(0.86, 1.0, smoothstep(0.0, 0.3, u));
	vec3 warm = vec3(1.0, 0.80, 0.45) * exp(-u * 7.0) * (1.0 - vc.b);
	alb = lin(c) * 0.80;
	rough = 0.55;
	back = lin(mix(c, rim, 0.4)) * 0.35;
	emi = lin(c) * (0.13 + 0.08 * (1.0 - face) + 0.04 * wave) + lin(warm) * 0.16;
}
void leaf(vec2 uv, vec3 vtx, inout vec3 nrm, out vec3 alb, out vec3 emi, out vec3 back, out float rough) {
	float u = clamp(uv.y, 0.0, 1.0);
	float x = (uv.x - 0.5) * 2.0;
	vec3 c = mix(vec3(0.03, 0.29, 0.16), vec3(0.14, 0.53, 0.28), 0.35 * vc.r + 0.5 * u * (1.0 - abs(x)) + 0.25 * n3(vec3(x * 3.0, u * 5.0, vc.r * 30.0)));
	float fw = fwidth(u) * 6.0;
	float far = clamp(1.5 - fw * 2.0, 0.0, 1.0);
	float mid = smoothstep(0.10 + fwidth(x), 0.02, abs(x));
	float side = smoothstep(0.10 + fw, 0.0, abs(fract(u * 6.0 - abs(x) * 1.6) - 0.5)) * far * smoothstep(0.98, 0.7, abs(x));
	c = mix(c, vec3(0.62, 0.90, 0.55), mid * 0.55 + side * 0.20);
	c = mix(c, vec3(0.72, 0.92, 0.50), 0.28 * smoothstep(0.88, 1.0, abs(x)));
	nrm = relief(vtx, nrm, -(mid + side * 0.6) * 0.0002);
	alb = lin(c);
	rough = 0.34;
	back = lin(c) * 0.35;
	emi = lin(c) * 0.10;
}
void fragment() {
	vec3 a; vec3 e; vec3 b; float r;
	vec3 n = NORMAL;
	if (pt < 0.5) {
		petal(UV, VERTEX, VIEW, FRONT_FACING, n, a, e, b, r);
		SPECULAR = 0.3;
	} else if (pt < 1.5) {
		leaf(UV, VERTEX, n, a, e, b, r);
		SPECULAR = 0.5;
	} else {
		a = lin(vc.r > 0.5 ? vec3(0.42, 0.18, 0.78) : vec3(0.92, 0.42, 0.66));
		e = a * 0.25;
		b = vec3(0.0);
		r = 0.42;
		SPECULAR = 0.5;
	}
	NORMAL = n;
	ALBEDO = a;
	EMISSION = e;
	BACKLIGHT = b;
	ROUGHNESS = r;
}
"""

# (parts: 0 pearl, 1 gilt, 2 a flower's heart, 3 its stamens, 4 the beads on them, 5 a stem)
const BEADS := """
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	vec3 along = COLOR.rgb * 2.0 - 1.0;
	float w;
	vec3 b;
	vec3 s;
	vec3 p = moved(rp, along, CUSTOM1, CUSTOM2, UV, vc, w);
	VERTEX = faced(p, along, UV, UV2, MODELVIEW_MATRIX, b, s);
	wave = w;
	ball = b;
	side_ = s;
}
void fragment() {
	vec3 n = round_normal(VIEW);
	NORMAL = n;
	vec3 r = mirror(INV_VIEW_MATRIX, VIEW, n);
	vec3 c;
	float e;
	ROUGHNESS = 0.42;
	if (pt < 0.5) {
		c = mix(vec3(0.86, 0.60, 0.56), vec3(1.0, 0.92, 0.82), smoothstep(0.1, 0.85, clamp(dot(n, VIEW), 0.0, 1.0)));
		c = mix(c, vec3(0.90, 0.84, 1.0), 0.45 * smoothstep(0.1, -0.7, r.y));
		ROUGHNESS = 0.16;
		SPECULAR = 0.65;
		e = (0.05 + 0.03 * sin(TIME * 0.8 + vc.r * TAU)) / 0.72;
		c = pow(c, vec3(1.0)) * pow(0.72, 1.0 / 2.2);
	} else if (pt < 1.5) {
		c = gilt(r);
		ROUGHNESS = 0.3;
		e = 0.3;
	} else if (pt < 2.5) {
		c = mix(vec3(0.98, 0.62, 0.10), vec3(1.0, 0.88, 0.40), n3(vec3(ball.xy * 7.0, vc.g)));
		e = 0.35;
	} else if (pt < 3.5) {
		c = vec3(1.0, 0.84, 0.42);
		e = 0.35;
	} else if (pt < 4.5) {
		c = mix(vec3(1.0, 0.74, 0.20), vec3(1.0, 0.94, 0.62), vc.r);
		e = 0.55 + 0.15 * sin(TIME * 0.9 + vc.r * TAU);
	} else {
		c = vec3(0.22, 0.56, 0.28);
		e = 0.12;
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * e;
}
"""

# (a wave of light goes round the crystals in turn: the same sum in LIGHTS)
const TURN := "\nfloat my_turn(float at) { float d = fract(at + TIME * 0.17) - 0.5; return exp(-d * d * 210.0); }\n"

const CRYSTAL := TURN + """
void fragment() {
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float room = n3(rr * 2.3 + vc.r * 17.0);
	float lit = room * 0.75 + 0.3 * smoothstep(-0.5, 0.9, rr.y) + 0.2 * (UV.y - 0.5) * (vc.r - 0.3);
	bool pink = vc.g > 0.5;
	vec3 deep = pink ? vec3(0.72, 0.40, 0.68) : vec3(0.50, 0.50, 0.80);
	vec3 mid = pink ? vec3(0.95, 0.70, 0.88) : vec3(0.78, 0.80, 0.97);
	vec3 c = mix(deep, mid, smoothstep(0.20, 0.45, lit));
	c = mix(c, vec3(1.0, 0.98, 1.0), smoothstep(0.45, 0.72, lit));
	c += 0.07 * sin(vec3(0.0, 1.6, 3.4) + lit * 16.0 + vc.r * 6.0);
	float across = UV2.x > 0.5 ? min(UV.x - UV.y * 0.5, 1.0 - UV.y * 0.5 - UV.x) : min(UV.x, 1.0 - UV.x);
	float edge = smoothstep(0.14, 0.03, across) * clamp(1.3 - fwidth(UV.x) * 2.5, 0.0, 1.0);
	c = mix(c, vec3(1.0), edge * 0.6);
	float now = my_turn(vc.b);
	ALBEDO = lin(c) * 0.66;
	EMISSION = lin(c) * (0.14 + 0.65 * now);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
}
"""

const WINGS := """
void fragment() {
	float u = clamp(UV.y, 0.0, 1.0);
	float v = clamp(UV.x, 0.0, 1.0);
	float x = (v - 0.5) * 2.0;
	float face = abs(dot(normalize(NORMAL), VIEW));
	// veins: they leave the root together, fork once, and fine ones tie them to each other
	float cells = vc.g > 0.5 ? 3.0 : 4.0;
	float q = v * cells + 0.10 * sin(u * 5.0);
	float fork = 0.25 * smoothstep(0.40, 0.72, u);
	float dv = abs(abs(q - round(q)) - fork);
	float fq = max(fwidth(q), 0.0001);
	float vein = 1.0 - smoothstep(0.012 + fq * 0.4, 0.026 + fq * 1.2, dv);
	float row = floor(q);
	float cu = u * 5.0 + 0.55 * rnd(ivec3(int(row), int(vc.g + 0.5), 3)) + 0.4 * (q - row) * (q - row);
	float fc = max(fwidth(cu), 0.0001);
	float tie = (1.0 - smoothstep(0.02 + fc * 0.4, 0.03 + fc * 1.2, abs(cu - round(cu)))) * smoothstep(0.15, 0.3, u) * smoothstep(0.96, 0.85, u);
	float rim = smoothstep(0.88, 0.985, abs(x));
	rim = max(rim, smoothstep(0.93, 0.99, u));
	float line = clamp(max(max(vein * 0.85, tie * 0.45), rim), 0.0, 1.0);
	// the colors of a soap film, sliding as it turns
	float hue = 0.58 + 0.45 * (1.0 - face) + 0.38 * u + 0.16 * x + 0.05 * sin(TIME * 0.6 + u * 4.0) + 0.2 * vc.g;
	vec3 film = 0.66 + 0.34 * cos(TAU * (hue + vec3(0.0, 0.33, 0.67)));
	vec3 c = mix(vec3(0.88, 0.80, 1.0), film, 0.62);
	c = mix(c, vec3(1.0, 0.84, 0.48), 0.75 * smoothstep(0.34, 0.0, u));
	vec3 lc = mix(vec3(1.0, 0.92, 0.66), vec3(0.97, 0.95, 1.0), smoothstep(0.0, 0.5, u));
	// glitter on the membrane
	vec2 g = vec2(u * 26.0, v * 12.0);
	float k = rnd(ivec3(ivec2(floor(g)), int(vc.r * 2.0 + vc.b + 0.5)));
	float sp = smoothstep(0.80, 0.84, k) * pow(0.5 + 0.5 * sin(TIME * (0.9 + k) + k * 90.0), 5.0) * smoothstep(0.42, 0.05, length(fract(g) - 0.5));
	vec3 l = lin(mix(c, lc, line));
	ALBEDO = l * 0.55;
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
	BACKLIGHT = l * 0.5;
	EMISSION = l * (0.26 + 0.10 * line) + lin(vec3(1.0, 0.95, 0.85)) * sp * 0.9;
	ALPHA = clamp(0.36 + 0.22 * (1.0 - face) + 0.42 * line + 0.25 * smoothstep(0.3, 0.0, u) + sp * 0.6, 0.0, 0.94);
}
"""

# A square at `p`, turned to the camera and `near_` brought toward it. It never gets smaller than about a pixel: `thin` is how
# much fainter it is to be instead.
const BILL := """
varying float bright;
varying float thin;
varying vec3 tone;
vec3 square(vec3 p, vec2 uv, float size, float near_, mat4 mv, float px, out float faint) {
	mat3 m = mat3(mv);
	float s = length(m[0]);
	mat3 inv = transpose(m) / s;                                     // (out of view space, sizes kept)
	float pixel = px * -(mv * vec4(p, 1.0)).z / s;
	float big = max(size, pixel);
	faint = clamp(size * size / (big * big), 0.0, 1.0);
	return p + inv * vec3((uv - 0.5) * 2.0 * big, near_);
}
vec3 afloat(vec3 v) {
	v.y += 0.0035 * sin(TIME * 0.9) + v.x * 0.020 * sin(TIME * 0.57) + v.z * 0.022 * sin(TIME * 0.71 + 1.3);
	return v;
}
"""

const LIGHTS := TURN + """
float h1(float x) { return rnd(ivec3(int(x), 17, 5)); }
void vertex() {
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	vec3 p = CUSTOM0.xyz;
	float size = UV2.x;
	float near_ = 0.0;
	if (pt < 2.5) {
		// the ribbon: specks strewn along an orbit wider than the ring, low in front, high behind. s: 0 its head .. 1 its tail's end
		float s = UV2.y;
		if (pt < 1.5) { s = fract(s + TIME * 0.009); }              // (they fall back along it as it flies)
		float a = TIME * 0.28 - s * 5.1;
		float wide = 0.007 + 0.022 * smoothstep(0.0, 0.8, s);
		float r = 0.212 + 0.012 * sin(a * 2.0 + 0.7);
		float ang = vc.g * TAU;
		float off = wide * pow(vc.b, 0.8) * (pt < 0.5 ? 1.0 : (pt < 1.5 ? 0.45 : 0.0));
		r += off * cos(ang);
		float y = 0.004 - 0.044 * cos(a - 0.35) + 0.010 * sin(a * 3.0) + off * sin(ang) * 0.8;
		p = vec3(sin(a) * r, y, cos(a) * r);
		bright = smoothstep(0.0, 0.03, s) * pow(max(1.0 - s, 0.0), 1.25);
		bright *= pt < 0.5 ? 0.45 + 0.55 * sin(TIME * (1.0 + 1.3 * vc.r) + vc.r * 60.0) : 1.0;
		if (pt > 1.5) { bright = 0.85 + 0.12 * sin(TIME * 1.1); }
		bright = max(bright, 0.0);
		tone = mix(vec3(1.0, 0.74, 0.30), vec3(1.0, 0.94, 0.72), pt < 0.5 ? vc.r : 0.2);
		size *= pt < 0.5 ? 0.7 + 0.6 * bright : 1.0;
	} else if (pt < 3.5) {
		// on the gold: soft and slow, brighter as the gleam goes by
		float d = fract(vc.b - TIME * 0.115 + 0.5) - 0.5;
		float g = exp(-d * d * 160.0);
		bright = pow(0.5 + 0.5 * sin(TIME * (0.8 + 0.8 * vc.g) + vc.r * TAU), 5.0) * (0.75 + 0.5 * g);
		tone = mix(vec3(1.0, 0.84, 0.46), vec3(1.0, 0.97, 0.86), vc.g);
		near_ = 0.010;
	} else if (pt < 4.5) {
		// in the air: up, down, and then somewhere else
		float len = 3.4 + 2.6 * vc.g;
		float t = TIME / len + vc.b;
		float lap = floor(t);
		bright = pow(sin(PI * fract(t)), 2.0);
		float i = UV2.y * 31.0 + lap * 7.0;
		float a = (vc.r + 0.05 * (h1(i) - 0.5)) * TAU * 3.0;        // (spread round it, never two in a heap)
		float r = 0.150 + 0.105 * h1(i + 1.0);
		p = vec3(sin(a) * r, -0.075 + 0.20 * h1(i + 2.0), cos(a) * r);
		p.y += 0.010 * fract(t);
		tone = vec3(1.0, 0.84, 0.46);
		near_ = 0.010;
	} else if (pt < 5.5) {
		bright = my_turn(vc.b);
		tone = vec3(1.0, 0.96, 1.0);
		near_ = 0.012;
	} else {
		bright = 0.82 + 0.18 * sin(TIME * 1.2 + vc.r * TAU);
	}
	if (pt > 2.5 && pt < 5.5) {
		size *= 0.55 + 0.45 * bright;
		if (pt < 3.5 || pt > 4.5) { p = afloat(p); }
	}
	float px = 1.2 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]);
	float faint;
	VERTEX = square(p, UV, size, near_, MODELVIEW_MATRIX, px * (pt > 2.5 ? 2.0 : 1.0), faint);
	thin = faint;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	if (pt < 2.5) {
		float soft = pow(max(1.0 - d, 0.0), pt < 0.5 ? 1.3 : 2.2);
		float k = pt < 0.5 ? 1.0 : (pt < 1.5 ? 0.13 * 70.0 / 60.0 : 0.9);
		vec3 c = lin(tone) * (pt < 0.5 ? 1.5 : 1.15);
		if (pt > 1.5) { c = mix(c, vec3(1.3, 1.2, 0.95), pow(soft, 3.0)); }
		ALBEDO = c;
		ALPHA = clamp(soft * k * bright, 0.0, 1.0) * thin;
	} else if (pt < 5.5) {
		vec2 q = abs(UV - 0.5) * 2.0;
		// four points: thin arms and a round heart
		float arm = max(1.0 - (pow(q.x * 1.15, 0.44) + pow(q.y, 0.44)), 0.0);
		float heart = 0.7 * pow(max(1.0 - length(q) * 1.7, 0.0), 2.6);
		float a = clamp(smoothstep(0.0, 0.22, arm) + heart, 0.0, 1.0);
		ALBEDO = lin(mix(tone, vec3(1.0, 0.99, 0.94), smoothstep(0.12, 0.5, arm + heart * 0.5))) * 1.25;
		ALPHA = a * clamp(bright, 0.0, 1.0) * thin;
	} else {
		// (crown_kit.gd GLOW: partly laid over what is behind it)
		float soft = pow(max(1.0 - d, 0.0), 2.6);
		float b = bright * vc.g;
		float over = min(soft * b * 0.6, 1.0);
		ALBEDO = (lin(vec3(1.0, 0.753, 0.353)) * soft * 0.7 + lin(vec3(1.0, 0.941, 0.753)) * pow(soft, 5.0) * 0.6) * b / max(over, 0.0001);
		ALPHA = over;
	}
}
"""
