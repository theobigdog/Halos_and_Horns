# The coconut palms (Dec 23): seven of them, grown in code, each bent its own way by the wind it stood in. trees.gd's
# "palm" kinds: it asks here for the model (build), the trunk's solids (solids) and where the coconuts hang (spots).
#
#   palm         the first one, where it always was: a gentle lean (old maps have it: its line, its size and its four nuts stay)
#   palm_curl    a corkscrew: it leaned, was blown back, and leaned again
#   palm_swept   comes out of the ground nearly flat, sweeps up, its crown blown back over its own foot
#   palm_low     blown over long ago: the trunk lies along the ground (you can walk on it), then turns up
#   palm_pair    two from one foot, one tall, one leaning away
#   palm_tall    straight up, a small high crown
#   palm_young   a few years old: no trunk yet, broad bright leaves out of the nut it sprouted from
#
# A trunk is a line of corners (LINE) smoothed into a curve; everything else follows it. A frond is a rib that bends under
# its own weight and in the wind (_rib), with narrow leaflets down both sides that hang off it. The two materials are
# finish_land.gd's own (their numbers: its PALM_*_SHADER). No global random numbers: every screen grows the same tree.
extends RefCounted

const RM = preload("res://scripts/refined_models.gd")

# line: the trunk's corners (under 0: where it comes up out of the ground at a slant). r: half its width, foot and top. flare: how much wider at the very foot. leaves: how many, and
# how long. blow: the wind its crown has grown in. nuts: how many hang ripe. bunch: which way round they hang.
# (roots, green: how many thin roots, and nuts that are not ripe yet, if not the usual 84 and 8.)
const PALMS := {
	"palm": [{"line": [Vector3(0, 0, 0), Vector3(0.08, 1.06, 0.043), Vector3(0.242, 2.12, 0.06), Vector3(0.464, 3.18, 0.04), Vector3(0.735, 4.24, 0.0), Vector3(1.05, 5.3, -0.045)],
			"r": [0.205, 0.132], "leaves": 23, "long": 3.05, "blow": Vector3(0.12, 0, 0.05), "nuts": 4, "bunch": 0.7, "seed": 11}],
	"palm_curl": [{"line": [Vector3(-0.1, 0, 0), Vector3(0.22, 0.8, 0.06), Vector3(0.44, 1.65, 0.1), Vector3(0.12, 2.5, 0.0), Vector3(-0.34, 3.25, -0.12), Vector3(-0.3, 4.05, -0.08), Vector3(0.1, 4.75, 0.08), Vector3(0.24, 5.5, 0.08), Vector3(0.13, 6.4, 0.02), Vector3(0.1, 7.1, 0.0)],
			"r": [0.18, 0.112], "leaves": 21, "long": 2.75, "blow": Vector3(0.1, 0, -0.12), "nuts": 5, "bunch": 2.5, "seed": 23}],
	"palm_swept": [{"line": [Vector3(-2.2, -0.38, 0.1), Vector3(-1.66, -0.02, 0.07), Vector3(-0.92, 0.5, 0.03), Vector3(-0.2, 1.24, 0.0), Vector3(0.32, 2.2, 0.0), Vector3(0.58, 3.25, -0.02), Vector3(0.7, 4.3, 0.0), Vector3(0.74, 5.1, 0.02)],
			"r": [0.2, 0.128], "leaves": 23, "long": 3.1, "blow": Vector3(-0.85, 0.1, 0.12), "nuts": 6, "bunch": 0.45, "seed": 37}],
	"palm_low": [{"line": [Vector3(-3.45, -0.4, 0.08), Vector3(-2.85, -0.06, 0.18), Vector3(-1.95, 0.15, 0.28), Vector3(-0.85, 0.165, 0.14), Vector3(0.35, 0.24, -0.16), Vector3(1.1, 0.62, -0.2), Vector3(1.6, 1.4, -0.1), Vector3(1.85, 2.35, 0.0), Vector3(1.98, 3.3, 0.02)],
			"r": [0.2, 0.13], "leaves": 21, "long": 2.85, "blow": Vector3(0.3, 0, -0.1), "nuts": 4, "bunch": 3.6, "seed": 41}],
	"palm_pair": [{"line": [Vector3(0.14, 0, 0.04), Vector3(0.34, 0.9, 0.1), Vector3(0.7, 1.95, 0.14), Vector3(1.12, 3.05, 0.1), Vector3(1.42, 4.2, 0.0), Vector3(1.55, 5.45, -0.06)],
			"r": [0.17, 0.118], "leaves": 17, "long": 2.7, "blow": Vector3(0.16, 0, 0.0), "nuts": 3, "bunch": 5.2, "seed": 53, "roots": 52},
			{"line": [Vector3(-0.14, 0, -0.05), Vector3(-0.52, 0.66, -0.14), Vector3(-1.12, 1.35, -0.26), Vector3(-1.62, 2.2, -0.34), Vector3(-1.82, 3.15, -0.36), Vector3(-1.86, 3.9, -0.35)],
			"r": [0.155, 0.112], "leaves": 14, "long": 2.4, "blow": Vector3(-0.1, 0, -0.2), "nuts": 2, "bunch": 2.2, "seed": 67, "roots": 44, "green": 5}],
	"palm_tall": [{"line": [Vector3(0, 0, 0), Vector3(0.05, 2.2, 0.02), Vector3(0.02, 4.6, 0.05), Vector3(-0.07, 7.0, 0.03), Vector3(0.02, 9.3, 0.0)],
			"r": [0.2, 0.115], "leaves": 22, "long": 2.7, "blow": Vector3(0.0, 0, 0.1), "nuts": 6, "bunch": 1.2, "seed": 71}],
	"palm_young": [{"line": [Vector3(0, 0, 0), Vector3(0.02, 0.12, 0), Vector3(0.03, 0.26, 0)], "r": [0.075, 0.055], "leaves": 9, "long": 1.75, "blow": Vector3(0.1, 0, 0.06), "nuts": 0, "bunch": 0.0, "seed": 83, "young": true}],
}

const GREEN_SIDE := 3.4      # the bunch that is not ripe yet hangs this much further round
const RING := 0.1          # from one leaf scar to the next
const NUT := 0.262           # how tall a nut is in its husk (tropical_shapes.gd NUT)
const GREENS := [Color(0.2, 0.35, 0.08), Color(0.38, 0.49, 0.115)]
const YOUNG_GREENS := [Color(0.3, 0.56, 0.17), Color(0.45, 0.66, 0.24)]


# ---------------------------------------------------------------- what trees.gd asks

static func build(root: Node3D, kind: String) -> void:
	var made: Array = RM._cached("fl_" + kind, func() -> Array:
		var land: GDScript = load("res://scripts/finish_land.gd")
		var bark: RefCounted = land.Bag.new()
		var leaf: RefCounted = land.Bag.new()
		for one: Dictionary in PALMS[kind]:
			_grow(land, bark, leaf, one)
		return [_above(land, bark).mesh(), leaf.mesh(), _nuts(kind)])
	var land_: GDScript = load("res://scripts/finish_land.gd")
	var mats := [land_._palm_material(false), land_._palm_material(true), load("res://scripts/tropical_shapes.gd").material("t_husk")]
	for k in 3:
		if (made[k] as Mesh).get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = ["Trunk", "Green", "Coconuts"][k]
		mi.mesh = made[k]
		mi.material_override = mats[k]
		root.add_child(mi)


# Without what is wholly under the ground (Bag.mesh() would press it flat onto it, face to face with the floor).
static func _above(land: GDScript, b: RefCounted) -> RefCounted:
	var out: RefCounted = land.Bag.new()
	for i in range(0, b.v.size(), 3):
		if maxf(b.v[i].y, maxf(b.v[i + 1].y, b.v[i + 2].y)) < 0.001:
			continue
		for q in [i, i + 1, i + 2]:
			land._pv(out, b.v[q], b.n[q], b.c[q], b.uv[q], b.uv2[q], Vector3(b.t[q * 4], b.t[q * 4 + 1], b.t[q * 4 + 2]))
	return out


# The ripe ones, where a game hangs loose props (the prop's own mesh), so Creative shows the same.
static func _nuts(kind: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nut: ArrayMesh = load("res://scripts/tropical_shapes.gd").nut_mesh(false)
	for at: Vector3 in spots(kind):
		st.append_from(nut, 0, Transform3D(Basis(), at - Vector3(0, nut.get_aabb().size.y * 0.5, 0)))
	return st.commit() if not spots(kind).is_empty() else ArrayMesh.new()


# The middles of the ripe coconuts, in the tree's own space: a bunch, three round three round one.
static func spots(kind: String) -> Array:
	var out := []
	for one: Dictionary in PALMS.get(kind, []):
		if int(one["nuts"]) == 0:
			continue
		var stalk := _stalk(one)
		for i in int(one["nuts"]):
			var a := TAU * (i % 3) / 3.0 + (0.0 if i < 3 else PI / 3.0) - float(one["bunch"]) + 0.3
			out.append(stalk[2] + Vector3(cos(a), 0, sin(a)) * 0.13 + Vector3.DOWN * (0.12 if i < 3 else 0.365))
	return out


# A capsule along every stretch of a trunk, so what you bump into (or walk along) bends as it does.
static func solids(kind: String, body: StaticBody3D) -> void:
	for one: Dictionary in PALMS[kind]:
		var c := _line(one)
		var long := c.get_baked_length()
		var from := _out(one)          # (nothing solid under the ground)
		var n := maxi(int(ceil((long - from) / 0.62)), 1)
		if bool(one.get("young", false)):
			n = 1
		for i in n:
			var s0 := lerpf(from, long, float(i) / n)
			var s1 := lerpf(from, long, float(i + 1) / n)
			var a := c.sample_baked(s0, true)
			var b := c.sample_baked(s1, true)
			var r := _girth(one, (s0 + s1) * 0.5, long)
			var cap := CapsuleShape3D.new()
			cap.radius = r
			cap.height = a.distance_to(b) + r * (2.0 if i > 0 and i < n - 1 else 1.4)
			var cs := CollisionShape3D.new()
			cs.shape = cap
			var ax := (b - a).normalized()
			var side := ax.cross(Vector3.RIGHT if absf(ax.x) < 0.9 else Vector3.BACK).normalized()
			cs.transform = Transform3D(Basis(side, ax, side.cross(ax)), (a + b) * 0.5)
			body.add_child(cs)


# ---------------------------------------------------------------- the trunk's line

static func _line(one: Dictionary) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.05
	var p: Array = one["line"]
	for i in p.size():
		var h: Vector3 = ((p[mini(i + 1, p.size() - 1)] as Vector3) - p[maxi(i - 1, 0)]) / (6.0 if i > 0 and i < p.size() - 1 else 3.5)
		c.add_point(p[i], -h, h)
	return c


# How far along it the trunk's middle comes out of the ground (0 for one that stands on it).
static func _out(one: Dictionary) -> float:
	var c := _line(one)
	var s := 0.0
	while c.sample_baked(s, true).y < -0.06:
		s += 0.02
	return s


static func _girth(one: Dictionary, s: float, long: float) -> float:
	var r: Array = one["r"]
	var foot := 0.0 if bool(one.get("young", false)) else 0.115 * pow(maxf(1.0 - s / 0.75, 0.0), 2.6)
	return lerpf(r[0], r[1], pow(s / long, 0.8)) + foot


# The frame s along it: [place, side, along, out], turned as little as can be from the foot up.
static func _frames(c: Curve3D, at: Array) -> Array:
	var long := c.get_baked_length()
	var out := []
	var side := Vector3.RIGHT
	for s: float in at:
		var t := (c.sample_baked(minf(s + 0.03, long), true) - c.sample_baked(maxf(s - 0.03, 0.0), true)).normalized()
		if absf(side.dot(t)) > 0.9:
			side = Vector3.UP
		side = (side - t * side.dot(t)).normalized()
		out.append([c.sample_baked(s, true), side, t, side.cross(t)])
	return out


static func _crown(one: Dictionary) -> Array:   # [the top of the trunk, which way it grows]
	var c := _line(one)
	var long := c.get_baked_length()
	var t := (c.sample_baked(long, true) - c.sample_baked(long - 0.12, true)).normalized()
	return [c.sample_baked(long, true), t.lerp(Vector3.UP, 0.35).normalized()]


# The stalk the bunch hangs by: out between the leaves, over, and down.
static func _stalk(one: Dictionary) -> Array:
	var top: Vector3 = _crown(one)[0]
	var out := Vector3(cos(float(one["bunch"])), 0, sin(float(one["bunch"])))
	return [top + out * 0.1 + Vector3(0, 0.02, 0), top + out * 0.3 + Vector3(0, 0.05, 0), top + out * 0.425 + Vector3(0, -0.24, 0)]


# ---------------------------------------------------------------- growing one

static func _grow(land: GDScript, bark: RefCounted, leaf: RefCounted, one: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(one["seed"]) * 7919
	var young := bool(one.get("young", false))
	if young:
		_sprout(land, bark, leaf, one, rng)
	else:
		_trunk(land, bark, one, rng)
		_foot(land, bark, one, rng)
		_heart(land, bark, one, rng)
		_bunch(land, leaf, one, rng)
	_leaves(land, leaf, one, rng, young)


static func _row(at: Vector3, n: Vector3, c: Color, uv: Vector2, uv2: Vector2, tan := Vector3.RIGHT) -> Array:
	return [at, n, c, uv, uv2, tan]


# Ring over ring of grey corky bark, each flaring to the scar of the leaf that once stood there.
static func _trunk(land: GDScript, bark: RefCounted, one: Dictionary, rng: RandomNumberGenerator) -> void:
	var c := _line(one)
	var long := c.get_baked_length()
	var rings := roundi(long / RING)
	var at := []
	for k in rings + 1:
		at.append(long * pow(float(k) / rings, 0.94) + (rng.randf_range(-0.014, 0.014) if k > 0 and k < rings else 0.0))
	var fr := _frames(c, at)
	var grey := Color(0.56, 0.515, 0.45)
	var last := [0.0, 0.0, 0.0]
	for k in rings:
		var lo := []
		var hi := []
		var lip_ := []
		var top := []
		var f0: Array = fr[k]
		var f1: Array = fr[k + 1]
		var r0 := _girth(one, at[k], long)
		var r1 := _girth(one, at[k + 1], long)
		var SIDES := 20 if r0 > 0.165 else 16
		var tone := rng.randf_range(0.88, 1.1)
		var warm := rng.randf_range(-0.02, 0.025)
		var tilt := [rng.randf() * TAU, rng.randf_range(0.002, 0.012)]
		var nick := rng.randf() * TAU     # (where the leaf's stalk was: the scar dips and is chipped there)
		var chip := rng.randf_range(0.01, 0.035)
		for j in SIDES + 1:
			var a := TAU * (j % SIDES) / SIDES
			var d0: Vector3 = (f0[1] as Vector3) * cos(a) + (f0[3] as Vector3) * sin(a)
			var d1: Vector3 = (f1[1] as Vector3) * cos(a) + (f1[3] as Vector3) * sin(a)
			var bump := 1.0 + 0.022 * sin(a * 3.0 + k * 0.4) + 0.016 * sin(a * 5.0 + k * 1.9)
			var near := maxf(0.0, cos(a - nick))
			# (its foot stands inside the lip of the one below, which closes in under it: no seeing in between them)
			var y0: float = float(last[1]) * sin(a + float(last[0])) - (0.01 * pow(maxf(0.0, cos(a - float(last[2]))), 6.0) + 0.016 if k > 0 else 0.0)
			var y1: float = float(tilt[1]) * sin(a + float(tilt[0])) - 0.01 * pow(near, 6.0)
			var lip := r1 * bump * (1.045 - chip * pow(near, 8.0) + 0.01 * sin(a * 7.0 + k * 2.7))
			var u := TAU * j / SIDES * 0.2
			var p0: Vector3 = (f0[0] as Vector3) + d0 * r0 * bump * 0.985 + (f0[2] as Vector3) * y0
			var p1: Vector3 = (f1[0] as Vector3) + d1 * lip + (f1[2] as Vector3) * y1
			var cc := Color((grey.r + warm) * tone, grey.g * tone, (grey.b - warm) * tone, lerpf(1.0, 0.72, smoothstep(0.9, -0.6, d1.y) * smoothstep(1.0, 0.2, p1.y)))
			var n := (d1 - (f1[2] as Vector3) * 0.12).normalized()
			lo.append(_row(p0, (d0 - (f0[2] as Vector3) * 0.12).normalized(), cc, Vector2(u, at[k]), Vector2(0, 0)))
			hi.append(_row(p1, n, cc, Vector2(u, at[k + 1]), Vector2(1, 0)))
			lip_.append(_row(p1, ((f1[2] as Vector3) + n * 0.9).normalized(), cc, Vector2(u, at[k + 1]), Vector2(0.95, 0)))
			top.append(_row((f1[0] as Vector3) + d1 * r1 * 0.88 + (f1[2] as Vector3) * (y1 - 0.004), ((f1[2] as Vector3) * 0.5 + d1).normalized(), Color(cc.r, cc.g, cc.b, 0.3), Vector2(u, at[k + 1] + 0.03), Vector2(0.6, 0)))
		last = [tilt[0], tilt[1], nick]
		land._skin(bark, [lo, hi])
		land._skin(bark, [lip_, top])


# The foot: a low swell of matted roots where the trunk breaks the ground, and thin ones draped over it, down and in all
# round. (Under a trunk that comes up at a slant it is as long as the hole that one makes.)
static func _foot(land: GDScript, bark: RefCounted, one: Dictionary, rng: RandomNumberGenerator) -> void:
	var c := _line(one)
	var s0 := _out(one)
	var foot := c.sample_baked(s0, true)
	foot.y = 0.0
	var r := _girth(one, s0, c.get_baked_length())
	var lie := (c.sample_baked(s0 + 0.3, true) - c.sample_baked(s0, true)).normalized()
	var lean := Vector3(lie.x, 0, lie.z).normalized()
	var longer := clampf(1.0 / maxf(lie.y, 0.1), 1.0, 1.75) - 1.0 if s0 > 0.0 else 0.0
	var out_ := func(a: float) -> Vector3:   # (which way a is, and how far the trunk's own edge is there: 1 = r)
		var d := Vector3(cos(a), 0, sin(a))
		return d + lean * d.dot(lean) * longer
	var mound := []
	for i in 7:      # (closed over: a trunk that leans or slants leaves the back of it open)
		var f := minf(i / 4.0, 1.0)
		var shut := maxf(i - 4.0, 0.0) * 0.5
		var row := []
		for j in 21:
			var a := TAU * (j % 20) / 20.0
			var d: Vector3 = out_.call(a)
			var rr := r * lerpf(1.34, 0.85, f * f) * (1.0 + 0.07 * sin(a * 5.0 + i) + 0.05 * sin(a * 3.0 + 1.0)) * (1.0 - shut)
			row.append(_row(foot + d * rr + Vector3(0, 0.12 * sin(f * PI * 0.5) * (1.0 + 0.22 * (1.0 - shut) * sin(a * 4.0)) + 0.02 * shut, 0), (d.normalized() * (1.0 - 0.5 * f) + Vector3.UP * (0.4 + f)).normalized(), Color(0.43, 0.375, 0.31, lerpf(0.4, 0.8, f)), Vector2(a * r, (f + shut) * 0.3), Vector2(0.5, 3)))
		mound.append(row)
	land._skin(bark, mound)
	var n: int = one.get("roots", 84)
	for i in n:
		var a := TAU * (i + rng.randf_range(-0.4, 0.4)) / n
		var d: Vector3 = out_.call(a)
		var away := d.normalized()
		var h := rng.randf_range(0.04, 0.135)
		var run := rng.randf_range(0.32, 0.62) * r + rng.randf_range(0.0, 0.08)      # (from the trunk's side to where it goes in)
		var w := rng.randf_range(0.005, 0.0115)
		var tone := rng.randf_range(0.72, 1.15)
		var cc := Color(0.45 * tone, 0.385 * tone, 0.31 * tone, 1.0)
		var bend := Vector3(-away.z, 0, away.x) * rng.randf_range(-0.11, 0.11)
		var p := foot + d * r * 0.98
		land._pipe(bark, [foot + d * r * 0.68 + Vector3(0, 0.08, 0), p + away * run * 0.36 + Vector3(0, h * 0.84 + 0.008, 0) + bend * 0.2, p + away * run * 0.76 + Vector3(0, h * 0.4 + 0.008, 0) + bend * 0.65, p + away * run + bend - Vector3(0, w * 1.5, 0)], [w, w, w * 0.95, w * 0.75], away, 1.0, 4, 0.0,
				func(f: float, _a: float) -> Array: return [Color(cc.r, cc.g, cc.b, lerpf(0.9, 0.6, f)), Vector2(0.5, 3)])


# Under the leaves: the split bases of the ones that fell, and the brown cloth the new ones come up through.
static func _heart(land: GDScript, bark: RefCounted, one: Dictionary, rng: RandomNumberGenerator) -> void:
	var cr := _crown(one)
	var top: Vector3 = cr[0]
	var up: Vector3 = cr[1]
	var x := up.cross(Vector3.BACK).normalized()
	var z := x.cross(up)
	var r: float = one["r"][1]
	var line := _line(one)
	var long := line.get_baked_length()
	var axis := func(y: float) -> Vector3: return top + up * y if y > 0.0 else line.sample_baked(long + y, true)   # (the trunk bends: its middle, y under the top)
	for i in 15:
		var a := i * 2.39996 + 0.2
		var d := x * cos(a) + z * sin(a)
		var y := -0.66 + 0.044 * i
		var l := rng.randf_range(0.17, 0.3)
		var at: Vector3 = (axis.call(y) as Vector3) + d * r * 0.9
		var c := Color(0.5, 0.38, 0.24).lerp(Color(0.66, 0.55, 0.38), rng.randf())
		var steep := rng.randf_range(0.28, 0.55)
		var mid := at + up * l * 0.5 + d * l * 0.1
		var tip := at + up * l + d * l * steep
		var w := rng.randf_range(0.028, 0.042)
		land._pipe(bark, [at - d * 0.05, mid, tip], [0.082, 0.06, w], d, 0.4, 7, 0.0,
				func(f: float, _a: float) -> Array: return [Color(c.r, c.g, c.b, lerpf(0.45, 1.0, minf(f * 1.4, 1.0))), Vector2(0.5, 1)])
		var t := (tip - mid).normalized()
		var side := t.cross(d).normalized()
		var u := side.cross(t)
		var cut := [[], []]
		for j in 8:
			var b := TAU * j / 7.0
			var rim := (side * cos(b) + u * sin(b) * 0.4) * w
			cut[0].append(_row(tip + rim, t, c, Vector2(b * 0.12, l), Vector2(0.5, 1)))
			cut[1].append(_row(tip + t * 0.004, t, c, Vector2(b * 0.12, l + 0.03), Vector2(0.5, 1)))
		land._skin(bark, cut)
	for w in 4:
		var rows := []
		var y0 := -0.34 + 0.15 * w
		var inner := [[], []]
		for i in 5:      # (tucked into the trunk below, and turned in over its hem: nothing to look up or down into)
			var f := clampf((i - 1) / 3.0, 0.0, 1.0)
			var row := []
			for j in 17:
				var a := TAU * (j % 16) / 16.0
				var d := x * cos(a) + z * sin(a)
				var rr := r * (lerpf(1.18, 1.72 - 0.26 * w, f) * (1.0 + 0.05 * sin(a * 4.0 + w * 2.0)))
				var ragged := (0.045 * sin(a * 5.0 + w) + 0.035 * sin(a * 11.0 + w * 3.0)) * f
				if i == 0:
					rr = r * 0.7
				var mid: Vector3 = axis.call(y0 + 0.24 * f)
				if i == 4:
					for e: Array in [[inner[0], mid + d * rr + up * ragged, 0.6], [inner[1], mid + d * r * 0.86 - up * 0.1, 0.35]]:
						e[0].append(_row(e[1], (up * 0.5 - d).normalized(), Color(0.46, 0.33, 0.2, e[2]), Vector2(TAU * j / 16.0 * 0.2, 0.24 + w), Vector2(0.5, 2)))
				row.append(_row(mid + d * rr + up * ragged, (d - up * (0.2 if i > 0 else 1.5)).normalized(), Color(0.46, 0.33, 0.2, lerpf(0.5, 1.0, f)), Vector2(TAU * j / 16.0 * 0.2, f * 0.24 + w), Vector2(0.5, 2)))
			rows.append(row)
		land._skin(bark, rows)
		land._skin(bark, inner)
	var cap := []
	for i in 5:   # (closed over on top, under the leaves' feet, and underneath)
		var row := []
		for j in 13:
			var a := TAU * (j % 12) / 12.0
			var f := (i - 1) / 3.0
			var d := x * cos(a) + z * sin(a)
			if i == 0:
				row.append(_row(top + d * r * 0.7 + up * 0.08, (d * 0.3 - up).normalized(), Color(0.42, 0.3, 0.17, 0.4), Vector2(TAU * j / 12.0 * 0.17, -0.1), Vector2(0.5, 2)))
				continue
			row.append(_row(top + d * r * 1.28 * cos(f * PI * 0.5) + up * (0.12 + 0.16 * sin(f * PI * 0.5)), (d * cos(f * PI * 0.5) + up * (0.2 + sin(f * PI * 0.5))).normalized(), Color(0.42, 0.3, 0.17, 0.7), Vector2(TAU * j / 12.0 * 0.17, f * 0.25), Vector2(0.5, 2)))
		cap.append(row)
	land._skin(bark, cap)


static func _straw(land: GDScript, leaf: RefCounted, pts: Array, radii: Array, c0: Color, c1: Color, sides := 4, swing := 0.0) -> void:
	land._pipe(leaf, pts, radii, Vector3.UP if absf(((pts[1] as Vector3) - pts[0]).normalized().y) < 0.8 else Vector3.RIGHT, 1.0, sides, 2.0, func(f: float, _a: float) -> Array: return [c0.lerp(c1, f), Vector2(swing * f, 41)])


# What hangs among the leaves: the bunch's stalk with its young nuts, a golden spray of flowers, the dry wooden boats the
# sprays came out of, and an old spray with nothing left on it.
static func _bunch(land: GDScript, leaf: RefCounted, one: Dictionary, rng: RandomNumberGenerator) -> void:
	var cr := _crown(one)
	var top: Vector3 = cr[0]
	var az: float = one["bunch"]
	var tan_ := Color(0.72, 0.6, 0.27)
	var st := _stalk(one)
	var low: Vector3 = st[2]
	_straw(land, leaf, [st[0], (st[0] as Vector3).lerp(st[1], 0.6) + Vector3(0, 0.05, 0), st[1], (st[1] as Vector3).lerp(low, 0.5) + (low - top) * Vector3(0.08, 0, 0.08), low], [0.026, 0.023, 0.02, 0.018, 0.012], Color(0.66, 0.62, 0.3), tan_, 6)
	for at: Vector3 in _own_spots(one):   # a twig to every ripe one
		var cap := at + Vector3(0, NUT * 0.5 + 0.004, 0)
		_straw(land, leaf, [low + Vector3(0, 0.05, 0), (low + cap) * 0.5 + Vector3(0, 0.055, 0), cap], [0.01, 0.009, 0.008], tan_, tan_ * 0.85, 4)
	for i in 6:   # small green ones close to the stalk, not ready to fall
		var a := i * 2.39996 + az
		var d := Vector3(cos(a), 0, sin(a))
		var s := rng.randf_range(0.34, 0.5)
		var at := (st[1] as Vector3).lerp(low, 0.25 + 0.1 * i) + d * (0.075 + 0.05 * s)
		_small_nut(land, leaf, at, s, (d * 0.5 + Vector3.UP).normalized())
	# the flowers: a sheaf of golden strings, each knobbly with buds, bursting from its boat
	var fa := az + 0.72
	var fd := Vector3(cos(fa), 0, sin(fa))
	var from := top + fd * 0.14 + Vector3(0, -0.08, 0)
	var stem := from + fd * 0.36 + Vector3(0, 0.12, 0)
	_straw(land, leaf, [from, (from + stem) * 0.5 + fd * 0.02, stem], [0.022, 0.019, 0.014], Color(0.8, 0.66, 0.28), Color(0.9, 0.7, 0.26), 6)
	for i in 22:
		var f := i / 21.0
		var a := i * 2.39996
		var o := (fd * (0.85 - 0.1 * f) + Vector3.UP * (0.3 + 0.2 * f) + (Vector3.RIGHT * cos(a) + Vector3.BACK * sin(a)) * lerpf(0.8, 0.45, f)).normalized()
		var l := rng.randf_range(0.34, 0.54)
		var p := from.lerp(stem, 0.55 + 0.45 * f)
		var gold := Color(0.95, 0.66, 0.2).lerp(Color(0.98, 0.8, 0.4), rng.randf())
		_straw(land, leaf, [p, p + o * l * 0.45, p + o * l * 0.8 + Vector3.DOWN * 0.08, p + o * l + Vector3.DOWN * 0.22], [0.008, 0.0115, 0.0105, 0.004], Color(0.86, 0.58, 0.2), gold, 3)
	_boat(land, leaf, from + Vector3(0, -0.02, 0), (fd * 0.9 + Vector3.UP * 0.35).normalized(), 0.62, 0.35)
	var bd := Vector3(cos(az - 0.5), 0, sin(az - 0.5))
	_boat(land, leaf, top + bd * 0.17 + Vector3(0, -0.06, 0), (bd * 0.38 + Vector3.DOWN).normalized(), 0.66, -0.12)
	# on the other side a bunch that is still green and hard: it stays up there
	var gd := Vector3(cos(az + GREEN_SIDE), 0, sin(az + GREEN_SIDE))
	var gl := top + gd * 0.36 + Vector3(0, -0.2, 0)
	_straw(land, leaf, [top + gd * 0.1, top + gd * 0.27 + Vector3(0, 0.04, 0), gl], [0.022, 0.018, 0.012], Color(0.62, 0.64, 0.3), tan_, 6)
	var gn: int = one.get("green", 8)
	for i in gn:
		var a := i * 2.39996 + az
		var f := float(i) / (gn - 1)
		_small_nut(land, leaf, gl + Vector3(cos(a), 0, sin(a)) * lerpf(0.07, 0.115, sin(f * PI)) + Vector3(0, 0.13 - 0.36 * f, 0), rng.randf_range(0.6, 0.74), (Vector3(cos(a), 0, sin(a)) * -0.45 + Vector3.UP).normalized())
	# an old one, picked bare
	var od := Vector3(cos(az + 2.2), 0, sin(az + 2.2))
	var op := top + od * 0.36 + Vector3(0, -0.3, 0)
	_straw(land, leaf, [top + od * 0.12, top + od * 0.3 + Vector3(0, 0.03, 0), op], [0.02, 0.016, 0.01], Color(0.6, 0.5, 0.3), Color(0.55, 0.42, 0.24), 5)
	for i in 9:
		var a := i * 2.39996
		var d := (Vector3(cos(a), 0, sin(a)) * 0.5 + od * 0.25 + Vector3.DOWN).normalized()
		var p := (top + od * 0.3).lerp(op, 0.35 + 0.65 * i / 8.0)
		var l := rng.randf_range(0.18, 0.34)
		_straw(land, leaf, [p, p + d * l * 0.5 + od * 0.03, p + d * l + Vector3.DOWN * 0.06], [0.006, 0.0055, 0.003], Color(0.6, 0.48, 0.27), Color(0.45, 0.33, 0.19), 3)


static func _own_spots(one: Dictionary) -> Array:
	var out := []
	var low: Vector3 = _stalk(one)[2]
	for i in int(one["nuts"]):
		var a := TAU * (i % 3) / 3.0 + (0.0 if i < 3 else PI / 3.0) - float(one["bunch"]) + 0.3
		out.append(low + Vector3(cos(a), 0, sin(a)) * 0.13 + Vector3.DOWN * (0.12 if i < 3 else 0.365))
	return out


# A young nut (s of a grown one), in the leaves' own material: waxy green, a pale cap.
static func _small_nut(land: GDScript, leaf: RefCounted, at: Vector3, s: float, up: Vector3) -> void:
	var pts := []
	var radii := []
	for i in 7:
		var f := i / 6.0
		pts.append(at + up * (f - 0.5) * NUT * s)
		radii.append(0.104 * s * [0.02, 0.62, 0.94, 1.0, 0.86, 0.6, 0.02][i])
	land._pipe(leaf, pts, radii, Vector3.RIGHT, 1.0, 8, 2.0, func(f: float, _a: float) -> Array:
		return [Color(0.46, 0.58, 0.16).lerp(Color(0.8, 0.76, 0.42), smoothstep(0.72, 0.86, f)), Vector2(0, 41)])


# The dry wooden boat a spray of flowers comes out of: long, pointed, hollow. bow: which way its ends curl.
static func _boat(land: GDScript, leaf: RefCounted, at: Vector3, dir: Vector3, long: float, bow: float) -> void:
	var side := dir.cross(Vector3.UP).normalized()
	var up := side.cross(dir)
	for inner in 2:
		var rows := []
		for i in 9:
			var f := i / 8.0
			var w := 0.062 * pow(sin(PI * (0.06 + 0.92 * f)), 0.75) * (1.0 - 0.18 * f) + 0.004
			var mid := at + dir * long * f + up * bow * long * (f * f - 0.4 * f)
			var row := []
			for j in 7:
				var a := lerpf(-1.9, 1.9, j / 6.0)
				var d := side * sin(a) - up * cos(a)
				var k := w - inner * 0.004
				var tone := 0.9 + 0.12 * sin(j * 2.3 + i * 0.7)
				var c := Color(0.8, 0.69, 0.54) if inner == 0 else Color(0.7, 0.5, 0.3)
				row.append(_row(mid + (side * sin(a) * k - up * cos(a) * k * 0.7), d if inner == 0 else -d, Color(c.r * tone, c.g * tone, c.b * tone, 0.0), Vector2(2.0 + j / 6.0, f), Vector2(0, 41)))
			rows.append(row)
		land._skin(leaf, rows)


# ---------------------------------------------------------------- the leaves

# The crown: every leaf a golden turn round from the one before, the youngest upright in the middle, the oldest hanging,
# yellowed; then the dead ones, brown and flat against the trunk.
static func _leaves(land: GDScript, leaf: RefCounted, one: Dictionary, rng: RandomNumberGenerator, young: bool) -> void:
	var cr := _crown(one)
	var top: Vector3 = cr[0]
	var up: Vector3 = cr[1]
	var x := up.cross(Vector3.BACK).normalized()
	var z := x.cross(up)
	var n: int = one["leaves"]
	var long: float = one["long"]
	var blow: Vector3 = one["blow"]
	var pal: Array = YOUNG_GREENS if young else GREENS
	for i in n:
		var age := (i + 0.5) / n
		var az := i * 2.39996 + float(one["seed"])
		if age > 0.4 and not young:   # (the leaves part over its nuts and flowers, as their weight makes them)
			for w: Array in [[float(one["bunch"]) + 0.22, 0.62], [float(one["bunch"]) + GREEN_SIDE, 0.34]]:
				var off := wrapf(az - float(w[0]), -PI, PI)
				if absf(off) < float(w[1]):
					az = float(w[0]) + signf(off) * (float(w[1]) + 0.12 * absf(off))
		var d := x * cos(az) + z * sin(az)
		if blow.length() > 0.5 and age < 0.36 and d.dot(blow) < 0.0:   # (the young ones stream with a strong wind: none stand up against it)
			d = (d - blow.normalized() * d.dot(blow.normalized()) * 1.7).normalized()
		var rise := lerpf(1.38, -0.42, pow(age, 0.9)) + rng.randf_range(-0.08, 0.08)
		if young:
			rise = lerpf(1.42, 0.62, age)
		var dir := (d * cos(rise) + up * sin(rise)).normalized()
		var l := long * (lerpf(0.42, 1.04, smoothstep(0.0, 0.35, age)) - 0.08 * smoothstep(0.7, 1.0, age)) * rng.randf_range(0.94, 1.05)
		var sag := lerpf(1.15, 2.5, age) * rng.randf_range(0.85, 1.15) if not young else lerpf(0.8, 1.35, age)
		var col: Color = (pal[0] as Color).lerp(pal[1], clampf(0.75 - 0.6 * age + rng.randf_range(-0.2, 0.2), 0.0, 1.0))
		var dry := lerpf(0.08, 0.3, age) + 0.42 * smoothstep(0.82, 0.97, age)
		if age > 0.86 and not young:
			col = col.lerp(Color(0.56, 0.55, 0.16), rng.randf_range(0.3, 0.6))
		_frond(land, leaf, top + up * lerpf(0.2, 0.02, age) + d * float(one["r"][1]) * lerpf(0.3, 1.0, age), dir, l, sag, blow, col, dry, 1.0 if young else 0.0, i, rng, lerpf(0.75, 1.75, age))
	if young:
		return
	var az0 := float(one["bunch"]) + 1.45
	for i in 3:
		var az := az0 + i * 1.45 + rng.randf_range(-0.15, 0.15)
		var d := Vector3(cos(az), 0, sin(az))
		_frond(land, leaf, top + d * float(one["r"][1]) - Vector3(0, 0.05, 0), (d * 0.8 + Vector3.UP * 0.1).normalized(), long * rng.randf_range(0.56, 0.74), 5.5, blow * 0.4, Color(0.5, 0.37, 0.21).lerp(Color(0.42, 0.29, 0.17), i * 0.5), 1.0, 0.0, 60 + i, rng)
	# the spear: the next leaf, still folded shut
	land._pipe(leaf, [top + up * 0.1, top + up * 0.6, top + up * 1.1 + blow * 0.05, top + up * 1.5 + blow * 0.14], [0.034, 0.028, 0.019, 0.003], Vector3.RIGHT, 1.0, 6, 2.0,
			func(f: float, _a: float) -> Array: return [Color(0.58, 0.7, 0.3, 0.0), Vector2(f * f * 0.5, 40)])


# A rib's line: it leaves along dir and bends under its own weight, more and more toward its end, and with the wind.
static func _rib(from: Vector3, dir: Vector3, long: float, sag: float, blow: Vector3, n: int) -> Array:
	var out := [from]
	var d := dir
	var p := from
	for i in n:
		var t := (i + 0.5) / n
		d = (d + (Vector3.DOWN * sag * (0.35 + 1.1 * t) + blow * (0.5 + 1.4 * t)) / n).normalized()
		p += d * long / n
		out.append(p)
	return out


static func _on(pts: Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], f - i)


# One leaf: a rib that is broad where it clasps the trunk, and narrow leaflets down both sides, each its own bent blade
# hanging off it. broad 1: a seedling's, fewer and wider, still half joined.
static func _frond(land: GDScript, leaf: RefCounted, from: Vector3, dir: Vector3, long: float, sag: float, blow: Vector3, col: Color, dry: float, broad: float, k: int, rng: RandomNumberGenerator, limp := 1.0) -> void:
	var dead := dry > 0.95
	var pts := _rib(from, dir, long, sag, blow, 14)
	var radii := []
	for i in 15:
		var t := i / 14.0
		radii.append((lerpf(0.027, 0.004, t) + 0.05 * pow(1.0 - t, 10.0)) * (1.0 if broad == 0.0 else 0.55))
	var rib := Color(0.6, 0.66, 0.3).lerp(Color(0.68, 0.58, 0.3), dry) if not dead else Color(0.5, 0.38, 0.24)
	var foot := Color(0.62, 0.5, 0.29) if broad == 0.0 else rib
	land._pipe(leaf, pts, radii, Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT, 0.62, 5, 2.0, func(f: float, _a: float) -> Array:
		return [foot.lerp(rib, smoothstep(0.03, 0.22, f)) * lerpf(0.62, 1.0, smoothstep(0.0, 0.14, f)), Vector2(f * f, k)])
	var flat0 := Vector3(dir.x, 0, dir.z)
	var side0 := (flat0.normalized() if flat0.length() > 0.05 else Vector3.RIGHT).cross(Vector3.UP)
	var roll := rng.randf_range(-0.55, 0.55)             # (a leaf turns on its rib as it goes, so one side hangs and one stands)
	var n := (52 if not dead else 30) if broad == 0.0 else 25
	n = int(n * clampf(long / 3.0, 0.72, 1.1)) if broad == 0.0 else n
	for i in n:
		var t0 := lerpf(0.15 if broad == 0.0 else 0.24, 0.992, pow((i + 0.5) / n, 0.95))
		for sd: float in [-1.0, 1.0]:
			if rng.randf() < (0.3 if dead else 0.03):
				continue   # (torn off)
			var t := t0 + rng.randf_range(-0.35, 0.35) / n
			var p := _on(pts, t)
			var along := (_on(pts, t + 0.05) - _on(pts, t - 0.05)).normalized()
			var side := side0.rotated(along, roll * t) if absf(side0.dot(along)) < 0.95 else side0
			var s := (side - along * side.dot(along)).normalized()
			var u := s.cross(along)
			var f := (t - 0.13) / 0.87
			var ln := 0.8 * pow(sin(PI * clampf(f * 0.84 + 0.13, 0.0, 1.0)), 0.6) * rng.randf_range(0.88, 1.07) * (long / 3.05)
			if broad > 0.0:
				ln *= 1.3
			var sweep := lerpf(0.42, 1.2, f * f * 0.6 + f * 0.4) + rng.randf_range(-0.07, 0.07)
			var hang := (limp if not dead else 1.6) * rng.randf_range(0.75, 1.25) * (1.0 if broad == 0.0 else 0.4)
			var d0 := (s * sd * cos(sweep) + along * sin(sweep) + u * lerpf(0.3, 0.12, f) + Vector3.DOWN * 0.42 * hang + blow * 0.2).normalized()
			var d1 := (d0 + Vector3.DOWN * 0.46 * hang + blow * 0.3).normalized()
			var d2 := (d1 + Vector3.DOWN * 0.72 * hang + blow * 0.45).normalized()
			var face := (u - along * 0.2 + s * sd * rng.randf_range(-0.05, 0.35)).normalized()
			var hw := (lerpf(0.0245, 0.0165, f) if broad == 0.0 else lerpf(0.036, 0.026, f)) * rng.randf_range(0.88, 1.1) * (0.8 if dead else 1.0)
			var tone := rng.randf_range(0.82, 1.14) * lerpf(0.72, 1.0, smoothstep(0.1, 0.45, t))
			var dr := 1.0 if dead else clampf(dry * rng.randf_range(0.5, 1.4) + 0.22 * maxf(f - 0.7, 0.0), 0.0, 0.8)
			var c := Color(col.r * tone * (1.0 + 0.3 * dr), col.g * tone, col.b * tone, dr)
			var beat := float(k) + rng.randf() * 0.95
			var rows := []
			var q := p
			for e: Array in [[0.0, 0.42, d0, 0.0], [0.3, 1.0, d0, 0.3], [0.65, 0.74, d1, 0.35], [1.0, 0.0, d2, 0.35]]:
				q += (e[2] as Vector3) * ln * float(e[3])
				var dd: Vector3 = e[2]
				var w := dd.cross(face).normalized()
				var nn := w.cross(dd).normalized()
				if nn.dot(face) < 0.0:
					nn = -nn
				var uv2 := Vector2(t * t + 0.35 * float(e[0]) * (0.4 + t), beat)
				if float(e[1]) == 0.0:
					rows.append([_row(q, nn, c, Vector2(0.5, 1), uv2, w), _row(q, nn, c, Vector2(0.5, 1), uv2, w)])
				else:
					rows.append([_row(q - w * hw * float(e[1]), nn, c, Vector2(0, e[0]), uv2, w), _row(q + w * hw * float(e[1]), nn, c, Vector2(1, e[0]), uv2, w)])
			land._skin(leaf, rows)


# A seedling's foot: the old nut half sunk in the ground, brown and dry, the sheaf of leaf stalks coming out of its end.
static func _sprout(land: GDScript, bark: RefCounted, leaf: RefCounted, one: Dictionary, rng: RandomNumberGenerator) -> void:
	var ax := Vector3(0.93, 0.36, 0.1).normalized()
	var at := Vector3(-0.07, 0.055, 0.0)
	var rows_p := []
	var radii := []
	for i in 11:
		var f := i / 10.0
		rows_p.append(at + ax * (f - 0.5) * NUT * 1.08)
		radii.append(0.112 * maxf(sin(PI * clampf(0.02 + f * 0.95, 0.0, 1.0)), 0.02) ** 0.7)
	land._pipe(bark, rows_p, radii, Vector3.UP, 0.96, 18, 0.0, func(f: float, a: float) -> Array:
		var tone := 0.9 + 0.12 * sin(a * 3.0 + f * 5.0)
		return [Color(0.56 * tone, 0.42 * tone, 0.27 * tone, 1.0), Vector2(0.5, 1)])
	# the sheaths, wrapped round each other
	for i in 4:
		var a := i * 2.1 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		var h := 0.24 + 0.05 * i
		land._pipe(leaf, [Vector3(0.02, 0.05, 0) + d * 0.018, Vector3(0.025, h * 0.55, 0) + d * 0.03, Vector3(0.03, h, 0) + d * 0.045], [0.05, 0.042, 0.02], d, 0.6, 7, 2.0,
				func(f: float, _a: float) -> Array: return [Color(0.62, 0.5, 0.3).lerp(Color(0.5, 0.62, 0.28), smoothstep(0.1, 0.8, f)), Vector2(0, 41)])
	for i in 12:   # its first roots, over the edge of the husk and into the ground
		var a := TAU * i / 12.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var o := rng.randf_range(0.08, 0.17)
		var p := Vector3(-0.05, 0, 0)
		land._pipe(bark, [p + d * 0.08 + Vector3(0, 0.05, 0), p + d * (0.1 + o * 0.6) + Vector3(0, 0.028, 0), p + d * (0.1 + o) - Vector3(0, 0.01, 0)], [0.009, 0.008, 0.006], d, 1.0, 5, 0.0,
				func(_f: float, _a: float) -> Array: return [Color(0.5, 0.4, 0.29, 0.9), Vector2(0.5, 3)])
