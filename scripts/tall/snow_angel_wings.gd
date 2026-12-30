# The Snow Angel's wings (snow_angel.gd): soft and round like the rest of her. Thick down pillows for feathers, each a
# closed rounded petal (not a flat vane): a fan of broad ice-blue flight feathers, two rows of shorter, paler ones over
# their roots on both faces, and a fat roll of snow-white down along the leading edge. Built in the wing's plane (x out
# from her back, y up) in the "Arm" > "Forearm" > "Hand" sections wing_motion.gd turns, so they fold, tuck and beat.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const ROOT := Vector3(0.088, 1.69, -0.185)       # (clear of the coat's back)
const ELBOW := Vector2(0.24, 0.31)
const WRIST := Vector2(0.56, 0.6)
const HAND := Vector2(0.86, 0.555)
const FOLD := 0.7               # the standing fold (wing_motion.gd): the clearance is measured in it
const CLEAR := 0.05             # how far a feather's middle stays behind the coat
const PALETTE := {"white": "#d9e1ec", "white_shade": "#8399ba", "blue": "#95c6ea", "deep": "#5c9ed3", "pale": "#c9dff2", "shade": "#5a80ae"}

static var _cache := {}


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var pal := {}
	for k in PALETTE:
		var c := Color(PALETTE[k])
		pal[k + "_col"] = Vector3(c.r, c.g, c.b)
	var mat := K.material("snow_angel_wing", SHADER, pal)
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(ROOT.x * side, ROOT.y, ROOT.z)
		n.add_child(wing)
		var meshes := _meshes(side)
		var joints := [Vector3.ZERO, _warp(ELBOW, 0.0, side), _warp(WRIST, 0.0, side)]
		var parent: Node3D = wing
		var at := Vector3.ZERO
		for k in 3:
			var sec := Node3D.new()
			sec.name = ["Arm", "Forearm", "Hand"][k]
			sec.position = (joints[k] as Vector3) - at
			at = joints[k]
			parent.add_child(sec)
			var mi := MeshInstance3D.new()
			mi.name = "Feathers"
			mi.mesh = meshes[k]
			mi.material_override = mat
			mi.position = -(joints[k] as Vector3)
			sec.add_child(mi)
			parent = sec
	return n


# The wing's plane, bowed back a little toward its tip; the inner feathers laid back behind the coat, all their depth
# together, by one smooth push (season_summer.gd's rule).
static func _warp(q: Vector2, z: float, side: float) -> Vector3:
	var out := maxf(q.x, 0.0)
	var zz := -0.1 * out * out
	var f := Vector3(ROOT.x, ROOT.y, ROOT.z) + Basis(Vector3.UP, FOLD) * Vector3(q.x, q.y, zz)
	var s := f.z - (_coat_back(f.x, f.y) - CLEAR)
	var push := 0.0
	if s > -0.03:
		push = s if s > 0.03 else (s + 0.03) * (s + 0.03) / 0.12
	return Vector3((q.x + sin(FOLD) * push) * side, q.y, z + zz - cos(FOLD) * push)


# The coat's back (z) behind (x, y), its pillows and all: round her, from the shoulder blades to the hem's spread.
static func _coat_back(x: float, y: float) -> float:
	var deep := K.curve([[0.8, 0.31], [1.0, 0.275], [1.12, 0.255], [1.3, 0.215], [1.5, 0.185], [1.7, 0.17], [1.85, 0.16]], y)
	var wide := K.curve([[0.8, 0.4], [1.12, 0.33], [1.4, 0.27], [1.7, 0.27], [1.85, 0.25]], y)
	var t := clampf(absf(x) / wide, 0.0, 1.0)
	return lerpf(-deep * sqrt(maxf(1.0 - pow(t, 2.3), 0.0)), 0.4, smoothstep(0.93, 1.0, t))


# The leading edge at t: 0 the shoulder, 1/3 the elbow, 2/3 the wrist, 1 the hand's end.
static func _edge(t: float) -> Vector2:
	var pts := [Vector2(-0.01, -0.02), ELBOW, WRIST, HAND]
	var f := clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(f), 2)
	var s := f - i
	var p0: Vector2 = pts[i - 1] if i > 0 else (pts[0] as Vector2) * 2.0 - pts[1]
	var p1: Vector2 = pts[i]
	var p2: Vector2 = pts[i + 1]
	var p3: Vector2 = pts[i + 2] if i + 2 < 4 else Vector2(1.06, 0.36)
	return 0.5 * (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s)


static func _down(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


# Which way a feather rooted at t points: straight down by her back, fanning out past the wrist.
static func _aim(t: float) -> float:
	return lerpf(-1.5, -1.16, t * 1.5) if t < 2.0 / 3.0 else lerpf(-1.16, -0.16, pow((t - 2.0 / 3.0) * 3.0, 0.9))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < 2.0 / 3.0 else 2)


# One pillow feather: from `root` along the angle a, len long, hw its half width, th its half thickness, z its depth.
# UV (across -1..1, along 0..1); COLOR (tone 0 blue .. 1 white, seed, depth in the wing, 1).
static func _petal(b, side: float, root: Vector2, a: float, len: float, hw: float, th: float, z: float, tone: float, seed: float, us: Array, around: int, bend := 0.0, droop := 0.0) -> void:
	b.group()
	b.paint(Color(tone, seed, 0.0, 1.0), 0.0)
	var dir := Vector2(cos(a), sin(a))
	var perp := Vector2(-dir.y, dir.x)
	var rows := []
	var uvs := []
	var mids := []
	for u: float in us:
		var end := sqrt(maxf(1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.5), 0.0))
		var w := hw * lerpf(0.42, 1.0, smoothstep(0.0, 0.5, u)) * maxf(end, 0.03)
		var t := th * lerpf(0.6, 1.0, smoothstep(0.0, 0.45, u)) * maxf(pow(end, 0.8), 0.03)
		var c := root + dir * len * u - perp * bend * len * u * u
		mids.append(_warp(c, z + droop * u * u, side))
		var row := []
		var uvr := []
		for j in around + 1:
			var ph := TAU * (j % around) / around
			var x := cos(ph)
			# (fullest down its middle, soft at both sides, a shallow groove where the quill would be)
			var y := signf(sin(ph)) * pow(absf(sin(ph)), 0.85) * (1.0 - 0.22 * exp(-pow(x / 0.22, 2.0)))
			row.append(_warp(c + perp * w * x, z + droop * u * u + t * y, side))
			uvr.append(Vector2(x, u))
		rows.append(row)
		uvs.append(uvr)
	var m := us.size()
	var base: int = b.v.size()
	for i in m:
		for j in around + 1:
			b.add(rows[i][j], uvs[i][j])
	for i in m - 1:
		var mid: Vector3 = ((mids[i] as Vector3) + (mids[i + 1] as Vector3)) * 0.5
		for j in around:
			var p := base + i * (around + 1) + j
			var q := p + around + 1
			var o: Vector3 = (b.v[p] + b.v[p + 1] + b.v[q] + b.v[q + 1]) * 0.25 - mid
			b.tri(p, p + 1, q + 1, o)
			b.tri(p, q + 1, q, o)


const U_LONG := [0.0, 0.25, 0.5, 0.7, 0.84, 0.93, 0.98, 1.0]
const U_SHORT := [0.0, 0.38, 0.68, 0.87, 0.965, 1.0]


static func _meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- the flight feathers: six fanned from the hand, seven hanging from the arm; neighbours at two depths, so none
	# shares a plane
	for i in 6:
		var s := i / 5.0
		var t := lerpf(0.7, 0.985, s)
		var len := lerpf(0.47, 0.41, s) + 0.05 * sin(PI * s)
		_petal(bags[2], side, _edge(t) + _down(t) * 0.03, _aim(t), len, 0.086, 0.021, 0.013 if i % 2 == 0 else -0.013, 0.0, K.hash1(i + 0.5), U_LONG, 8, 0.05, -0.02)
	for i in 7:
		var s := i / 6.0
		var t := lerpf(0.055, 0.635, s)
		var len := lerpf(0.36, 0.47, smoothstep(0.0, 0.9, s))
		_petal(bags[_sec(t)], side, _edge(t) + _down(t) * 0.035, _aim(t), len, 0.083, 0.021, -0.013 if i % 2 == 0 else 0.013, 0.08, K.hash1(i + 9.5), U_LONG, 8, 0.03, -0.015)
	# ---- two rows of coverts, on both faces
	for face: float in [1.0, -1.0]:
		for r: Array in [[9, 0.05, 0.27, 0.074, 0.02, 0.037, 0.4], [9, 0.03, 0.165, 0.068, 0.019, 0.056, 0.92]]:
			var cnt: int = r[0]
			for i in cnt:
				var s := (i + 0.5) / cnt
				var t := lerpf(0.03, 0.96, s)
				var len: float = float(r[2]) * (0.9 + 0.2 * K.hash1(i * 3.1 + float(r[1]) * 50.0)) * lerpf(1.0, 0.86, smoothstep(0.6, 1.0, t))
				var st := (0.006 if i % 2 == 0 else -0.004)
				_petal(bags[_sec(t)], side, _edge(t) + _down(t) * float(r[1]) * 0.6, _aim(t) + 0.05 * (K.hash1(i + 3.3) - 0.5), len, r[3], r[4], (float(r[5]) + st) * face, r[6],
						K.hash1(i * 5.7 + float(r[6]) * 31.0 + face), U_SHORT, 8, 0.02)
	_roll(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


# The leading edge: one fat soft roll of down over the bones, gently lumpy, closing round at the hand's end.
static func _roll(bags: Array, side: float) -> void:
	var sides := 12
	for k in 3:
		var b = bags[k]
		b.group()
		var n := 10
		var rows := []
		var uvs := []
		var mids := []
		for i in n + 1:
			# (each section's ends reach a little into the next, so a bent joint shows no gap)
			var s := lerpf(-0.06, 1.06, float(i) / n)
			var t := (k + s) / 3.0
			if k == 0:
				t = maxf(t, 0.0)
			t = minf(t, 1.0)
			var r := lerpf(0.056, 0.047, smoothstep(0.0, 1.0, t)) * (1.0 + 0.05 * sin(t * 31.0) + 0.03 * sin(t * 57.0 + 1.0)) * (1.0 + 0.16 * exp(-pow((t - 0.64) / 0.1, 2.0)))
			var past := maxf(s - 0.72, 0.0) / 0.34 if k == 2 else 0.0
			var c := _edge(t) + _down(t) * 0.018
			if k == 2 and past > 0.0:
				r *= sqrt(maxf(1.0 - past * past, 0.0008))
				c = _edge(minf((k + s) / 3.0, 1.0)) + _down(t) * 0.018
			if k == 0 and i == 0:
				r *= 0.35
			# (at the joints' overlaps it slips just inside the next one)
			if k > 0 and i == 0:
				r *= 0.94
			mids.append(_warp(c, 0.0, side))
			var row := []
			var uvr := []
			for j in sides + 1:
				var ph := TAU * (j % sides) / sides
				row.append(_warp(c + _down(t) * r * cos(ph), r * 1.22 * sin(ph), side))
				uvr.append(Vector2(float(j) / sides, t))
			rows.append(row)
			uvs.append(uvr)
		b.paint(Color(1, 0.5, 0, 1), 1.0)
		var base: int = b.v.size()
		for i in n + 1:
			for j in sides + 1:
				b.add(rows[i][j], uvs[i][j])
		for i in n:
			var mid: Vector3 = ((mids[i] as Vector3) + (mids[i + 1] as Vector3)) * 0.5
			for j in sides:
				var p := base + i * (sides + 1) + j
				var q := p + sides + 1
				var o: Vector3 = (b.v[p] + b.v[p + 1] + b.v[q] + b.v[q + 1]) * 0.25 - mid
				b.tri(p, p + 1, q + 1, o)
				b.tri(p, q + 1, q, o)


# Matt down: each feather pale at its root, blue toward its end with a soft white rim, fine barbs; the roll and the
# shortest coverts snow white; blue-grey wherever they turn away, so the white keeps its shape.
const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 white_col; uniform vec3 white_shade_col; uniform vec3 blue_col; uniform vec3 deep_col; uniform vec3 pale_col; uniform vec3 shade_col;
varying float kind;
varying vec4 vc;
varying vec3 rp;
void vertex() { kind = CUSTOM0.w; vc = COLOR; rp = CUSTOM0.xyz; }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float up = (INV_VIEW_MATRIX * vec4(n, 0.0)).y;
	vec3 c;
	vec3 dark;
	if (kind < 0.5) {
		float u = UV.y;
		float av = abs(UV.x);
		vec3 blue = mix(mix(pale_col, blue_col, smoothstep(0.0, 0.5, u)), deep_col, smoothstep(0.35, 1.0, u) * 0.75);
		vec3 wht = mix(white_col, pale_col, smoothstep(0.3, 1.0, u) * 0.8);
		c = mix(blue, wht, vc.r);
		dark = mix(shade_col, white_shade_col, vc.r);
		// a soft pale rim all round its end, the quill's groove, fine barbs
		c = mix(c, white_col, smoothstep(0.62, 1.0, max(av * smoothstep(0.2, 0.6, u), smoothstep(0.8, 1.0, u))) * 0.35);
		c = mix(c, dark, exp(-pow(abs(UV.x / 0.09), 2.0)) * 0.28 * (1.0 - smoothstep(0.7, 0.95, u)));
		float ph = (u * 34.0 - av * 3.2) * 3.0;
		float barb = mix(0.5 + 0.5 * sin(ph + vc.g * 40.0), 0.5, smoothstep(0.3, 1.2, fwidth(ph)));
		c *= 0.955 + 0.065 * barb;
		c *= 0.95 + 0.1 * vc.g;
		// (its covered root in the shade of the row over it)
		c = mix(c, dark, (1.0 - smoothstep(0.12, 0.6, u)) * 0.5);
	} else {
		c = white_col;
		dark = white_shade_col;
		float f = n3(rp * vec3(70.0, 70.0, 45.0)) * 0.5 + n3(rp * 170.0) * 0.5;
		c = mix(c, dark, (1.0 - smoothstep(0.2, 0.7, f)) * 0.14);
	}
	c = mix(dark, c, 0.45 + 0.55 * pow(facing, 0.65));
	c = mix(mix(c, dark, 0.45), c, smoothstep(-0.8, 0.3, up));
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	RIM = 0.25;
	RIM_TINT = 0.5;
}
"""
