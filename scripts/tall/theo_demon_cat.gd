# The Griefer's black cat (theo_demon.gd), lying across his shoulders behind his neck: its head beside his on his right,
# its forepaws over the front of that shoulder, its haunch and tail on the other.
#   - A real cat's head (head_sd: broad and round, flat between the ears, wide full cheeks, a short muzzle with two whisker
#     pads, a small chin). Its yellow-green eyes, their lids and dark rims are painted into the face's own surface, so
#     nothing stands proud of the fur. Long pale whiskers; two thick scaled gray-green horns, curved like a pair of
#     brackets, in front of the ears; a thin dark collar with a few long pale spikes.
#   - Alive in its shader, from TIME on its own clock: it breathes, turns its head to look about (slow turns and long
#     holds) and cocks it, blinks slowly, flicks an ear now and then, and swishes its tail. Every motion is movement, not
#     light: nothing flashes. Collar, horns and whiskers go with the head; the turn fades out down the neck. Each cat gets
#     its own time (`phase`, from a fixed-seed RandomNumberGenerator stepped once a cat; six materials at most).
# Rigid on the chest bone, built where it lies (model space at rest). COLOR.r light, g as noted, b how much it breathes, a
# how far it goes with the head.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")

const FUR := 0.0
const EAR := 1.0         # the ear's inside
const FACE := 2.0        # the head: its paint goes by the head's own space
const HORN := 3.0        # UV2.x along it
const COLLAR := 4.0
const SPIKE := 5.0
const WHISKER := 6.0
const NOSE := 7.0
const TAIL := 8.0        # UV2.x along it

const HEAD := Vector3(-0.236, 2.008, 0.082)
const NECK := Vector3(-0.236, 1.97, 0.045)       # what the head turns on
const WIDE := Vector3(1.07, 1.23, 1.06)          # head_sd's space to the model's: how broad, tall and deep the head is
const EAR_AT := Vector3(0.048, 0.03, -0.006)
const TAIL_PTS := [Vector3(0.165, 1.95, -0.15), Vector3(0.232, 1.932, -0.172), Vector3(0.292, 1.952, -0.17), Vector3(0.32, 2.018, -0.158),
		Vector3(0.312, 2.086, -0.148), Vector3(0.328, 2.136, -0.138), Vector3(0.364, 2.142, -0.128)]

static var _cache := {}
static var _count := 0


static func add(sk: Skeleton3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7331 + _count * 6007
	_count += 1
	var phase := snappedf(rng.randf() * 100.0, 100.0 / 6.0)
	var att := BoneAttachment3D.new()
	att.bone_name = "chest"
	att.name = "TheoDemon_CatMount"
	sk.add_child(att)
	var mi := MeshInstance3D.new()
	mi.name = "TheoDemon_Cat"
	mi.mesh = mesh()
	mi.material_override = material(phase)
	mi.transform = K.space("chest")
	att.add_child(mi)


# ================================================================ the shape

# The head in its own space (+z its nose, +y up; WIDE stretches it to the model's).
static func head_sd(p: Vector3) -> float:
	var a := Vector3(absf(p.x), p.y, p.z)
	# the skull, its corners under the ears, the cheeks: widest low down
	var d := G.ell(a, Vector3(0, 0.002, -0.012), Vector3(0.0535, 0.0475, 0.05))
	d = G.un(d, G.ell(a, Vector3(0.0315, 0.0175, -0.014), Vector3(0.0225, 0.0205, 0.023)), 0.022)
	d = G.un(d, G.ell(a, Vector3(0.0345, -0.0115, 0.002), Vector3(0.0305, 0.0255, 0.029)), 0.022)
	# (flat between the ears)
	d = -G.un(-d, 0.0425 - a.y - 0.16 * a.z, 0.022)
	# the jaw, round down to the chin
	d = G.un(d, G.ell(a, Vector3(0, -0.0305, 0.018), Vector3(0.0315, 0.019, 0.033)), 0.02)
	# the forehead, a heavy brow over each eye that drops toward the nose, the bridge
	d = G.un(d, G.ell(a, Vector3(0, 0.0185, 0.0195), Vector3(0.036, 0.0195, 0.0225)), 0.014)
	d = G.un(d, G.cap(a, Vector3(0.0125, 0.0128, 0.0388), Vector3(0.042, 0.0205, 0.0215), 0.0058, 0.005), 0.015)
	d = G.un(d, G.cap(a, Vector3(0, 0.0165, 0.036), Vector3(0, -0.013, 0.0575), 0.0088, 0.0072), 0.014)
	# the eyes' hollows, and the eyes' own round lying in them
	d = -G.un(-d, G.ell(a, Vector3(0.0272, 0.0002, 0.0525), Vector3(0.0165, 0.0126, 0.013)), 0.007)
	d = G.un(d, a.distance_to(Vector3(0.0254, 0.0, 0.0258)) - 0.0165, 0.003)
	# the muzzle: its root, the two pads, the chin
	d = G.un(d, G.ell(a, Vector3(0, -0.0235, 0.0465), Vector3(0.0215, 0.013, 0.02)), 0.009)
	d = G.un(d, G.ell(a, Vector3(0.0102, -0.0256, 0.06), Vector3(0.0124, 0.0092, 0.0112)), 0.003)
	return G.un(d, G.ell(a, Vector3(0, -0.0392, 0.051), Vector3(0.0115, 0.0076, 0.0118)), 0.004)


static func _h(p: Vector3) -> Vector3:           # head_sd's space -> the model's
	return HEAD + p * WIDE


# The neck, the chest and the back round behind his neck, the haunch on his other shoulder.
static func body_sd(p: Vector3) -> float:
	var d := G.cap(p, HEAD + Vector3(0.002, -0.024, -0.02), Vector3(-0.23, 1.955, -0.004), 0.0475, 0.051)
	d = G.un(d, G.ell(p, Vector3(-0.236, 1.94, 0.046), Vector3(0.042, 0.05, 0.043)), 0.022)
	d = G.un(d, G.ell(p, Vector3(-0.27, 1.938, 0.016), Vector3(0.0215, 0.032, 0.031)), 0.018)
	d = G.un(d, G.ell(p, Vector3(-0.2, 1.94, 0.02), Vector3(0.0215, 0.031, 0.031)), 0.018)
	d = G.un(d, G.cap(p, Vector3(-0.23, 1.955, -0.012), Vector3(-0.15, 1.968, -0.135), 0.05, 0.055), 0.03)
	d = G.un(d, G.cap(p, Vector3(-0.15, 1.965, -0.135), Vector3(0.0, 1.965, -0.182), 0.055, 0.052), 0.03)
	d = G.un(d, G.cap(p, Vector3(0.0, 1.965, -0.182), Vector3(0.125, 1.965, -0.152), 0.052, 0.058), 0.03)
	d = G.un(d, G.ell(p, Vector3(0.156, 1.955, -0.118), Vector3(0.056, 0.064, 0.068)), 0.03)
	d = G.un(d, G.ell(p, Vector3(-0.142, 1.992, -0.128), Vector3(0.05, 0.042, 0.045)), 0.03)
	return G.un(d, G.cap(p, Vector3(0.172, 1.928, -0.075), Vector3(0.19, 1.914, -0.005), 0.029, 0.019), 0.02)


# A paw (its own space: +z where the toes point, +y its back): four round toes.
static func paw_sd(p: Vector3) -> float:
	var d := G.ell(p, Vector3(0, 0.0, -0.004), Vector3(0.0205, 0.0165, 0.021))
	for k in 4:
		var x := (k - 1.5) * 0.0102
		d = G.un(d, G.ell(p, Vector3(x, -0.002, 0.0145 - absf(k - 1.5) * 0.0027), Vector3(0.0065, 0.0102, 0.0112)), 0.0022)
	return d


# How far from c along `dir` the surface of `sd` is.
static func _cast(c: Vector3, dir: Vector3, sd: Callable, far: float) -> float:
	var t := 0.0
	var step := far / 20.0
	while t < far:
		if float(sd.call(c + dir * (t + step))) > 0.0:
			var lo := t
			var hi := t + step
			for i in 9:
				var m := (lo + hi) * 0.5
				if float(sd.call(c + dir * m)) > 0.0:
					hi = m
				else:
					lo = m
			return (lo + hi) * 0.5
		t += step
	return far


# A closed skin round c, cast out to `sd`: rings about +z, closer together in front.
static func _skin(b, c: Vector3, rings: int, segs: int, sd: Callable, far: float, dense: float, put: Callable) -> void:
	b.group()
	var at := []
	for i in rings + 1:
		var t := float(i) / rings
		var th := PI * (dense * t + (1.0 - dense) * t * t)
		var row := []
		for j in (1 if i == 0 or i == rings else segs):
			var f := TAU * (j + 0.5) / segs
			var d := Vector3(sin(th) * cos(f), sin(th) * sin(f), cos(th))
			row.append(b.add(put.call(c + d * _cast(c, d, sd, far))))
		at.append(row)
	var mid: Vector3 = put.call(c)
	for i in rings:
		for j in segs:
			var u: Array = at[i]
			var w: Array = at[i + 1]
			var p: int = u[j % u.size()]
			var q: int = u[(j + 1) % u.size()]
			var r: int = w[(j + 1) % w.size()]
			var s: int = w[j % w.size()]
			var o: Vector3 = (b.v[p] + b.v[q] + b.v[r] + b.v[s]) * 0.25 - mid
			if i > 0:
				b.tri(p, q, r, o)
			if i < rings - 1:
				b.tri(p, r, s, o)


static func mesh() -> ArrayMesh:
	if _cache.has("cat"):
		return _cache["cat"]
	var b := K.Bag.new()
	b.use(["chest"])
	b.paint(Color(1, 0, 0, 1), FUR)
	b.group()
	G.nets(b, body_sd, AABB(Vector3(-0.33, 1.85, -0.305), Vector3(0.59, 0.225, 0.45)), 0.0225)
	# (what is up inside the head isn't needed)
	var keep := PackedInt32Array()
	for i in range(0, b.idx.size(), 3):
		var mid: Vector3 = (b.v[b.idx[i]] + b.v[b.idx[i + 1]] + b.v[b.idx[i + 2]]) / 3.0
		if head_sd((mid - HEAD) / WIDE) > -0.008:
			keep.append_array([b.idx[i], b.idx[i + 1], b.idx[i + 2]])
	b.idx = keep
	for i in b.v.size():
		var p: Vector3 = b.v[i]
		var w := 1.0 - smoothstep(0.052, 0.092, p.distance_to(HEAD))
		# (dark under the chin and where the legs meet it)
		var li := clampf(0.6 + body_sd(p + Vector3(0, -0.012, 0.004)) * 38.0, 0.45, 1.0) * (1.0 - 0.45 * w)
		b.col[i] = Color(li, 0, (1.0 - w) * smoothstep(0.03, 0.09, p.z * -1.0 + 0.06), w)
	# the legs: one hanging down over the front of his shoulder, one laid on the lapel, a hind foot on the other side
	for q: Array in [
			[[Vector3(-0.27, 1.944, 0.02), Vector3(-0.277, 1.922, 0.062), Vector3(-0.276, 1.893, 0.097), Vector3(-0.27, 1.862, 0.113)], Vector3(-0.266, 1.836, 0.119), Vector3(0.05, -0.95, 0.3), Vector3(0, 0.3, 0.95)],
			[[Vector3(-0.2, 1.944, 0.026), Vector3(-0.191, 1.926, 0.07), Vector3(-0.187, 1.908, 0.105), Vector3(-0.184, 1.893, 0.126)], Vector3(-0.181, 1.877, 0.142), Vector3(0.12, -0.66, 0.74), Vector3(0, 0.74, 0.66)],
			[[Vector3(0.182, 1.92, -0.05), Vector3(0.187, 1.916, -0.03), Vector3(0.19, 1.913, -0.01)], Vector3(0.193, 1.908, 0.012), Vector3(0.1, -0.45, 0.89), Vector3(0, 0.89, 0.45)]]:
		var pts: Array = (q[0] as Array) + [q[1]]
		b.paint(Color(0.95, 0, 0, 0), FUR)
		b.group()
		b.round_tube(K.spline(pts, 9), Vector3(0, 0.3, 1), 9, func(t: float) -> float: return K.curve([[0.0, 0.0255], [0.28, 0.0232], [0.55, 0.0202], [0.8, 0.0178], [1.0, 0.017]], t))
		var z := (q[2] as Vector3).normalized()
		var x := (q[3] as Vector3).cross(z).normalized()
		var P := Transform3D(Basis(x, z.cross(x), z), q[1])
		b.paint(Color(1.0, 1.0, 0, 0), FUR)
		_skin(b, Vector3(0, -0.001, 0.0), 8, 16, paw_sd, 0.04, 0.85, func(p: Vector3) -> Vector3: return P * p)
	# the head
	b.paint(Color(1, 0, 0, 1), FACE)
	_skin(b, Vector3(0, -0.006, 0.006), 25, 42, head_sd, 0.09, 0.62, _h)
	_tail(b)
	for s: float in [-1.0, 1.0]:
		_ear(b, s)
		_whiskers(b, s)
		_horn(b, s)
	# a small dark nose: a wedge, wide on top
	b.group()
	b.paint(Color(1, 0, 0, 1), NOSE)
	b.blob(_h(Vector3(0, -0.0162, 0.0682)), 5, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0082 * (0.68 + 0.44 * d.y), d.y * 0.0052, d.z * 0.004 - d.y * 0.0016))
	# the collar, its long spikes standing down and out over its chest
	var cc := HEAD + Vector3(0.0, -0.0565, -0.0325)
	var ax := Vector3(0.0, 1.0, 0.42).normalized()
	b.paint(Color(1, 0, 0, 1), COLLAR)
	G.torus(b, cc, ax, 0.0495, 0.0046, 24, 5)
	var e1 := ax.cross(Vector3(1, 0, 0)).normalized()
	var e2 := ax.cross(e1)
	b.paint(Color(1, 0, 0, 1), SPIKE)
	for k in 5:
		var a := (k - 2) * 0.43
		var d := -e1 * cos(a) + e2 * sin(a)
		if d.z < 0.0:
			d = e1 * cos(a) + e2 * sin(a)
		var o := (d + Vector3(0, -0.8, 0.1)).normalized()
		G.lathe(b, cc + d * 0.0505 - o * 0.001, o, [[0.0, 0.0052], [0.0035, 0.005], [0.0045, 0.004], [0.03, 0.0004]], 6)
	_cache["cat"] = b.commit_rigid()
	return _cache["cat"]


static func _tail(b) -> void:
	b.group()
	b.paint(Color(0.9, 0, 0, 0), TAIL)
	var n := 22
	b.sweep(K.spline(TAIL_PTS, n), Vector3(0, 0, 1), 7, func(i: int, j: int) -> Vector2:
		var t := float(i) / n
		var r := lerpf(0.022, 0.0165, t) * sqrt(clampf((1.0 - t) / 0.08, 0.0, 1.0) * 0.96 + 0.04)
		return Vector2(cos(TAU * j / 7.0), sin(TAU * j / 7.0)) * r)


# An ear at the head's outer corner: wide at its foot, cupped forward and a little out, dusky inside.
static func _ear(b, s: float) -> void:
	for inner in 2:
		b.group()
		b.paint(Color.WHITE, EAR if inner else FUR)
		var rows := []
		var cols := []
		for v: float in [-0.14, 0.08, 0.3, 0.52, 0.74, 0.9, 1.0]:
			var row := []
			var cc := []
			var arch := 4.0 * maxf(v, 0.0) * (1.0 - v)
			var near := Vector3(0.0215, 0.0355, 0.0035).lerp(Vector3(0.0725, 0.0675, -0.0125), v) + Vector3(-0.0016, 0.0036, 0) * arch
			var far := Vector3(0.0605, 0.0035, -0.0065).lerp(Vector3(0.0745, 0.0668, -0.0135), v) + Vector3(0.0052, 0, 0) * arch
			for j in 7:
				var x := j / 3.0 - 1.0
				# (the inside: bare skin in the middle, fur to its rim)
				cc.append(Color(1.0 - maxf(absf(x), smoothstep(0.7, 1.0, v)) if inner else 1.0, 0, 0, 1))
				var bow := 0.0185 * pow(1.0 - v, 0.75) * (1.0 - x * x) + (0.0 if inner else 0.0022) * (1.0 - x * x)
				var c := near.lerp(far, (x + 1.0) * 0.5) + Vector3(-0.22, 0.0, -1.0) * bow
				row.append(_h(Vector3(c.x * s, c.y, c.z)))
			rows.append(row)
			cols.append(cc)
		var o := Vector3(0.2 * s, 0, 1.0) * (1.0 if inner else -1.0)
		G.grid_c(b, rows, cols, func(_p: Vector3) -> Vector3: return o)


static func _whiskers(b, s: float) -> void:
	b.paint(Color(1, 0, 0, 1), WHISKER)
	# (four from each pad, long and fanned out, two over each eye: root, how far it runs, how much it droops, how thick)
	for q: Array in [[Vector3(0.0165, -0.0212, 0.063), Vector3(0.062, 0.0165, -0.012), 0.014, 0.00058], [Vector3(0.0178, -0.0242, 0.0625), Vector3(0.069, 0.004, -0.012), 0.013, 0.0006],
			[Vector3(0.017, -0.0272, 0.0622), Vector3(0.066, -0.01, -0.012), 0.011, 0.0006], [Vector3(0.0152, -0.0298, 0.0615), Vector3(0.054, -0.0215, -0.01), 0.009, 0.00055],
			[Vector3(0.02, 0.0165, 0.041), Vector3(0.016, 0.0225, 0.007), 0.004, 0.00045], [Vector3(0.0245, 0.017, 0.0385), Vector3(0.026, 0.018, 0.004), 0.005, 0.00045]]:
		var path := []
		for i in 5:
			var t := i / 4.0
			var p: Vector3 = (q[0] as Vector3) + (q[1] as Vector3) * t - Vector3(0, float(q[2]) * t * t, 0)
			path.append(_h(Vector3(p.x * s, p.y, p.z)))
		b.group()
		b.round_tube(path, Vector3(0, 0.1, 1), 3, func(t: float) -> float: return float(q[3]) * (1.0 - 0.75 * t))


# A horn on its brow, in front of the ear: thick at the root, bowed out and in again to a point, like a bracket.
static func _horn(b, s: float) -> void:
	var path := K.spline(G.mir([Vector3(0.0265, 0.03, 0.0215), Vector3(0.0405, 0.054, 0.0235), Vector3(0.0478, 0.079, 0.019), Vector3(0.0435, 0.1035, 0.0135), Vector3(0.0285, 0.125, 0.009)], s).map(func(p): return HEAD + p), 16)
	b.group()
	b.paint(Color(1, 0, 0, 1), HORN)
	b.sweep(path, Vector3(0, 0, 1), 10, func(i: int, j: int) -> Vector2:
		var t := i / 16.0
		var r := 0.0138 * pow(1.0 - t, 0.66) * (1.0 + (0.03 if i % 2 else -0.02) * (1.0 - t)) + 0.0003
		return Vector2(cos(TAU * j / 10.0) * r, sin(TAU * j / 10.0) * r * 0.86))


# ================================================================ the material

static func material(phase: float) -> ShaderMaterial:
	var v := func(p: Vector3) -> String: return "vec3(%.5f, %.5f, %.5f)" % [p.x, p.y, p.z]
	return K.material("theo_demon_cat", "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + SHADER.replace("$HEAD", v.call(HEAD)) \
			.replace("$NECK", v.call(NECK)).replace("$WIDE", v.call(WIDE)).replace("$EAR", v.call(EAR_AT)).replace("$TAIL0", v.call(TAIL_PTS[1])), {"phase": phase})


const SHADER := """
uniform float phase;
uniform vec4 pose = vec4(0.0);     // (review renders) w > 0.5 holds the head's yaw and cock at x, y and the blink at z
varying vec3 lp;
varying float part;
varying vec4 vc;
varying vec2 u2;
varying float blink;

const vec3 HEAD = $HEAD;
const vec3 NECK = $NECK;
const vec3 WIDE = $WIDE;
const vec3 EAR_AT = $EAR;
const vec3 TAIL0 = $TAIL0;

float hf(float n) { return hr(ivec3(int(floor(n)), 3, 17)); }
// one eye, seen from in front of its face (e: from the eye's middle, x away from the nose; 1 = its half width): how far
// inside the lids (> 0 open), an almond with its outer corner raised, its upper lid drawn down; the lids slide shut with `shut`
float lids(vec2 e, float shut, out float up) {
	float x = clamp(e.x, -1.0, 1.0);
	float a = pow(max(1.0 - x * x, 0.0), 0.72);
	float mid = 0.13 * x - 0.02;
	float lo = mid - 0.6 * a * (1.0 + 0.12 * x);
	up = mix(mid + 0.6 * a * (1.0 + 0.06 * x), lo + 0.02, shut);
	return abs(e.x) < 1.0 ? min(up - e.y, e.y - lo) : -length(vec2(abs(e.x) - 1.0, e.y - mid));
}
vec3 rot_y(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c); }
vec3 rot_z(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z); }
vec3 rot_x(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c); }

// holds, then a slow turn to the next: one value (-1..1) a look, from a hash
float look(float t, float per, float seed) {
	float k = floor(t / per);
	float a0 = hf(k * 7.0 + seed) * 2.0 - 1.0;
	float a1 = hf((k + 1.0) * 7.0 + seed) * 2.0 - 1.0;
	return mix(a0, a1, smoothstep(0.78, 0.95, fract(t / per)));
}

void vertex() {
	lp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
	u2 = UV2;
	float t = mod(TIME, 1800.0) + phase;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	vec3 o = v - lp;                    // (0: built where it lies; kept for a mesh moved by its maker)
	float yaw = -0.06 + 0.32 * look(t, 4.3, 3.0);
	float cock = 0.13 * look(t + 1.7, 5.9, 17.0);
	float bc = floor(t / 6.7);
	float bt = t - bc * 6.7 - hf(bc * 3.0 + 1.0) * 4.0;
	blink = smoothstep(0.0, 0.3, bt) * (1.0 - smoothstep(0.45, 0.8, bt));   // (a cat's: slow)
	if (pose.w > 0.5) { yaw = pose.x; cock = pose.y; blink = pose.z; }
	// breathing: its back swells a little
	v += n * 0.0022 * (0.5 + 0.5 * sin(t * 2.1)) * vc.b;
	// an ear flicked back now and then (one at a time)
	vec3 q = lp - HEAD;
	float side = q.x > 0.0 ? 1.0 : -1.0;
	if (vc.a > 0.99 && (part < 1.5) && q.y > EAR_AT.y + 0.018 && abs(q.x) > 0.026) {
		float et = fract(t / 6.3 + (side > 0.0 ? 0.0 : 0.5));
		float flick = smoothstep(0.0, 0.03, et) * (1.0 - smoothstep(0.06, 0.12, et)) * step(0.4, hf(floor(t / 6.3) * 5.0 + side));
		flick *= smoothstep(EAR_AT.y + 0.018, EAR_AT.y + 0.05, q.y);
		vec3 eb = HEAD + vec3(EAR_AT.x * side, EAR_AT.y, EAR_AT.z) + o;
		v = eb + rot_x(rot_z(v - eb, -0.35 * flick * side), -0.3 * flick);
	}
	// the tail sways from its root, its end a little behind
	if (part > 7.5) {
		float s = u2.x;
		float a = (0.13 * sin(t * 0.85 - s * 1.3) + 0.05 * sin(t * 2.3 + 1.0 - s * 2.0)) * smoothstep(0.1, 0.9, s);
		v = TAIL0 + o + rot_z(rot_x(v - TAIL0 - o, 0.7 * a), a);
		n = rot_z(rot_x(n, 0.7 * a), a);
	}
	// the head: turned and cocked about the top of its neck
	if (vc.a > 0.0 && part < 7.5) {
		vec3 h = v - NECK - o;
		v = NECK + o + rot_y(rot_z(h, cock * vc.a), yaw * vc.a);
		n = rot_y(rot_z(n, cock * vc.a), yaw * vc.a);
	}
	VERTEX = v;
	NORMAL = normalize(n);
}

void fragment() {
	vec3 nv = normalize(NORMAL);
	float f = clamp(dot(nv, normalize(VIEW)), 0.0, 1.0);
	vec3 q = lp - HEAD;
	vec3 c;
	vec3 e = vec3(0.0);
	float rough = 0.62; float spec = 0.35; float h = 0.0;
	if (part < 2.5 || part > 7.5) {
		// short black fur: fine hairs lying back from its nose on the face, down and back on the rest; a thin light at its edge
		bool face = part > 1.5 && part < 2.5;
		vec3 hp = q / WIDE;
		vec3 fp = face ? vec3(atan(hp.x, hp.y + 0.012) * 42.0, length(hp.xy - vec2(0.0, -0.012)) * 130.0, hp.z * 90.0) : vec3(lp.x * 600.0, lp.y * 95.0, lp.z * 600.0);
		float g = 0.55 * vn(fp) + 0.45 * vn(fp * vec3(2.3, 1.4, 2.3) + 5.0);
		float far = smoothstep(0.35, 1.1, length(fwidth(lp)) * 130.0);
		g = mix(g, 0.5, far);
		h = (g - 0.5) * 0.00022 * (1.0 - far) + 0.0005 * vn(lp * vec3(70.0, 34.0, 70.0));
		vec3 fur = vec3(0.085, 0.077, 0.083);
		vec3 hi = vec3(0.27, 0.245, 0.27);
		vec3 wn = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
		c = mix(fur * (0.7 + 0.6 * g), hi, 0.1 * smoothstep(0.15, 0.9, wn.y) * (0.2 + 1.3 * g));
		c = mix(c, vec3(0.62, 0.48, 0.42), pow(1.0 - f, 5.0) * (0.55 + 0.45 * g));
		rough = 0.72; spec = 0.1;
		if (part < 0.5) {
			c *= vc.r;
			// (between its toes)
			if (vc.g > 0.5) { c *= 0.9; }
		}
		if (part > 0.5 && part < 1.5) {
			c = mix(c * 0.9, mix(vec3(0.24, 0.15, 0.165), vec3(0.45, 0.31, 0.325), 0.25 + 0.5 * vn(lp * 90.0)) * mix(0.55, 1.0, smoothstep(0.03, 0.075, q.y)), smoothstep(0.12, 0.42, vc.r));
		}
		// (its face; worked out on the ears and the body too, for the slopes)
		float ax = abs(hp.x);
		float front = smoothstep(0.012, 0.03, hp.z);
		// soft planes in the black: paler along the bridge, over the brows, on the pads, the cheeks and the chin; dark beside the nose
		float lift = 0.5 * exp(-pow(ax / 0.0075, 2.0)) * smoothstep(-0.012, 0.004, hp.y) * smoothstep(0.04, 0.016, hp.y);
		lift += 0.6 * exp(-pow(abs((hp.y - 0.0182 - 0.17 * ax) / 0.004), 2.0)) * smoothstep(0.006, 0.014, ax) * smoothstep(0.046, 0.034, ax);
		lift += 0.6 * exp(-pow(abs((ax - 0.0098) / 0.0078), 2.0) - pow(abs((hp.y + 0.0233) / 0.0054), 2.0));
		lift += 0.45 * exp(-pow(abs((hp.y + 0.017 + 0.25 * (ax - 0.04)) / 0.008), 2.0)) * smoothstep(0.024, 0.036, ax);
		lift += 0.45 * exp(-pow(ax / 0.0085, 2.0) - pow(abs((hp.y + 0.0395) / 0.0045), 2.0));
		float dark_n = 0.45 * exp(-pow(abs((ax - 0.0125) / 0.0055), 2.0) - pow(abs((hp.y + 0.009) / 0.0075), 2.0));
		// the line under its nose, parting round the two pads: its corners turn down
		float ml = -0.0352 + 0.0036 * sin(clamp(ax / 0.0115, 0.0, 1.9) * 1.5708);
		float mo = max((1.0 - smoothstep(0.0003, 0.0011, ax)) * step(hp.y, -0.018) * step(-0.0352, hp.y), (1.0 - smoothstep(0.0004, 0.0013, abs(hp.y - ml))) * step(ax, 0.0215));
		// the whiskers' roots
		vec2 wq = vec2(ax - 0.0135 - 0.2 * hp.y, hp.y + 0.0262) * 250.0;
		wq.x += 0.5 * floor(wq.y);
		float wr = (1.0 - smoothstep(0.1, 0.24, length(fract(wq) - 0.5))) * step(0.006, ax) * step(ax, 0.0195) * step(-0.0305, hp.y) * step(hp.y, -0.0215) * step(0.045, hp.z);
		// ---- the eyes, painted on the round lying in each hollow: dark rims, a heavy upper lid, bright yellow-green
		vec2 ey = vec2(ax - 0.0272, hp.y - 0.0002) / 0.0134;
		float up;
		float dl = lids(ey, blink, up);
		float fw = fwidth(ey.y) + 0.001;
		float in_f = step(0.02, hp.z);
		float open = smoothstep(-0.5 * fw, 0.5 * fw + 0.01, dl) * in_f;
		float rimd = smoothstep(-0.32, -0.12, dl) * in_f;
		if (face) {
			c = mix(c, hi, 0.55 * clamp(lift, 0.0, 1.0) * front * (0.45 + 1.1 * g));
			c *= 1.0 - dark_n * front;
			c *= 1.0 - 0.8 * mo * step(0.04, hp.z);
			c *= 1.0 - 0.6 * wr;
			c = mix(c, vec3(0.012, 0.011, 0.013), rimd);
			c = mix(c, hi * 0.5, 0.35 * smoothstep(-0.62, -0.42, dl) * (1.0 - smoothstep(-0.36, -0.28, dl)) * step(0.0, ey.y) * in_f * g);
			h += 0.0006 * smoothstep(-0.34, -0.14, dl) * (1.0 - smoothstep(-0.05, 0.05, dl)) * in_f;
			float side = hp.x < 0.0 ? -1.0 : 1.0;
			vec2 p = vec2(hp.x - 0.0272 * side, hp.y - 0.0002) / 0.0134 - vec2(0.03, 0.02);
			float r = length(p * vec2(1.0, 1.1));
			vec3 eye = mix(vec3(0.95, 0.98, 0.46), vec3(0.72, 0.87, 0.2), smoothstep(0.2, 0.62, r));
			eye = mix(eye, vec3(0.24, 0.36, 0.07), smoothstep(0.62, 1.0, r));
			eye *= 0.88 + 0.22 * vn(vec3(p * 7.0, r * 3.0));
			float pup = 1.0 - smoothstep(0.9, 1.08, length(p / vec2(0.25, 0.44)));
			eye = mix(eye, vec3(0.01, 0.01, 0.012), pup);
			eye *= 1.0 - 0.55 * smoothstep(0.34, 0.0, up - ey.y);                 // (the upper lid's shade)
			eye = mix(eye, vec3(0.97, 0.98, 0.95), 1.0 - smoothstep(0.075, 0.125, length(p - vec2(-0.19, 0.22))));
			c = mix(c, eye, open);
			e = L(eye) * 0.22 * open * (1.0 - pup);
			rough = mix(rough, 0.16, open);
			spec = mix(mix(spec, 0.2, rimd), 0.4, open);
			h *= 1.0 - open;
		}
	} else if (part < 3.5) {
		// gray-green horn, cracked, its tip lit
		float t = u2.x;
		vec2 cr = cracks(vec2(UV.x * 7.0, t * 13.0), 7);
		float ln = (1.0 - smoothstep(0.05, 0.2, cr.x)) * (1.0 - smoothstep(0.5, 1.4, length(fwidth(lp)) * 400.0));
		c = mix(vec3(0.17, 0.2, 0.165), vec3(0.42, 0.48, 0.385), 0.15 + 0.75 * fbm(lp * 190.0));
		c = mix(c, vec3(0.5, 0.84, 0.44), smoothstep(0.5, 1.0, t) * 0.75);
		c *= 0.82 + 0.4 * smoothstep(0.1, 0.45, cr.x);
		c = mix(c, c * 0.35, ln * (1.0 - 0.8 * t));
		h = 0.0009 * smoothstep(0.02, 0.3, cr.x) * (1.0 - t);
		e = L(vec3(0.3, 0.8, 0.28)) * (smoothstep(0.5, 1.0, t) * 0.4 + 0.012 + 0.16 * pow(1.0 - f, 3.0));
		rough = 0.42;
	} else if (part < 4.5) {
		c = vec3(0.17, 0.065, 0.065) * (0.7 + 0.5 * vn(lp * 160.0));
		rough = 0.45;
	} else if (part < 5.5) {
		c = vec3(0.86, 0.83, 0.77) * (0.85 + 0.2 * vn(lp * 200.0));
		rough = 0.32; spec = 0.55;
	} else if (part < 6.5) {
		c = vec3(0.74, 0.72, 0.68);
		e = L(c) * 0.06;
		rough = 0.5;
	} else {
		c = vec3(0.075, 0.05, 0.055);
		rough = 0.28; spec = 0.5;
	}
	NORMAL = bump(nv, VERTEX, h, 0.7);
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = e;
	RIM = 0.12;
	RIM_TINT = 0.5;
}
"""
