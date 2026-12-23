# The Griefer's black cat (theo_demon.gd), lying across his shoulders behind his neck: its head beside his on his right,
# its forepaws over the front of that shoulder, its haunch and tail on the other.
#   - A real cat's face: wide and round with full cheeks, yellow-green almond eyes with upright pupils, a small dark nose,
#     long fine whiskers, tall ears; between them two thick gray-green horns, curved like a pair of brackets; a thin dark
#     collar with long pale spikes. The body is one skin drawn over a solid (theo_demon_kit.gd nets).
#   - Alive in its shader, from TIME on its own clock: it breathes, turns its head to look about (slow turns and long
#     holds) and cocks it, blinks, flicks an ear now and then, and swishes its tail. Every motion is movement, not light:
#     nothing flashes. Collar, horns and whiskers go with the head; the turn fades out down the neck. Each cat gets its own
#     time (`phase`, from a fixed-seed RandomNumberGenerator stepped once a cat; six materials at most).
# Rigid on the chest bone, built where it lies (model space at rest). COLOR.r light, g as noted, b how much it breathes, a
# how far it goes with the head.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")

const FUR := 0.0
const EAR := 1.0         # the ear's inside
const EYE := 2.0         # UV -1..1
const HORN := 3.0        # UV2.x along it
const COLLAR := 4.0
const SPIKE := 5.0
const WHISKER := 6.0
const NOSE := 7.0
const TAIL := 8.0        # UV2.x along it

const HEAD := Vector3(-0.236, 2.004, 0.078)
const NECK := Vector3(-0.236, 1.972, 0.05)       # what the head turns on
const EAR_AT := Vector3(0.0455, 0.0265, 0.002)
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

static func sdf(p: Vector3) -> float:
	var q := p - HEAD
	var m := Vector3(absf(q.x), q.y, q.z)
	# the head: broad and round, full cheeks, a short muzzle, a flat brow
	var d := G.ell(q, Vector3(0, 0.002, 0), Vector3(0.0635, 0.0515, 0.052))
	d = G.un(d, G.ell(m, Vector3(0.036, -0.017, 0.014), Vector3(0.033, 0.026, 0.03)), 0.016)
	d = G.un(d, G.ell(m, Vector3(0.0095, -0.0225, 0.046), Vector3(0.0175, 0.0135, 0.0185)), 0.007)
	d = G.un(d, G.ell(q, Vector3(0, -0.006, 0.043), Vector3(0.0088, 0.018, 0.0175)), 0.009)
	d = G.un(d, G.ell(q, Vector3(0, -0.0335, 0.036), Vector3(0.0135, 0.009, 0.016)), 0.007)
	d = G.un(d, G.ell(m, Vector3(0.024, 0.018, 0.034), Vector3(0.0225, 0.0125, 0.018)), 0.013)
	d = G.un(d, G.cap(p, HEAD + Vector3(0.0, -0.035, -0.022), Vector3(-0.228, 1.955, -0.012), 0.039, 0.05), 0.02)
	# the body, round behind his neck, the haunch on his other shoulder
	d = G.un(d, G.cap(p, Vector3(-0.228, 1.955, -0.012), Vector3(-0.15, 1.968, -0.135), 0.05, 0.055), 0.03)
	d = G.un(d, G.cap(p, Vector3(-0.15, 1.965, -0.135), Vector3(0.0, 1.965, -0.182), 0.055, 0.052), 0.03)
	d = G.un(d, G.cap(p, Vector3(0.0, 1.965, -0.182), Vector3(0.125, 1.965, -0.152), 0.052, 0.058), 0.03)
	d = G.un(d, G.ell(p, Vector3(0.156, 1.955, -0.118), Vector3(0.056, 0.064, 0.068)), 0.03)
	d = G.un(d, G.ell(p, Vector3(-0.142, 1.992, -0.128), Vector3(0.05, 0.042, 0.045)), 0.03)
	# forelegs over the front of his shoulder, one hind paw on the other
	d = G.un(d, G.cap(p, Vector3(-0.258, 1.945, 0.02), Vector3(-0.262, 1.902, 0.08), 0.026, 0.018), 0.018)
	d = G.un(d, G.cap(p, Vector3(-0.262, 1.902, 0.08), Vector3(-0.258, 1.852, 0.1), 0.018, 0.0165), 0.01)
	d = G.un(d, G.ell(p, Vector3(-0.258, 1.838, 0.109), Vector3(0.0215, 0.016, 0.023)), 0.01)
	d = G.un(d, G.cap(p, Vector3(-0.2, 1.94, 0.035), Vector3(-0.192, 1.905, 0.1), 0.025, 0.018), 0.018)
	d = G.un(d, G.ell(p, Vector3(-0.19, 1.888, 0.117), Vector3(0.0215, 0.0165, 0.024)), 0.01)
	d = G.un(d, G.cap(p, Vector3(0.172, 1.928, -0.075), Vector3(0.192, 1.912, 0.015), 0.029, 0.017), 0.02)
	return d


static func _head_w(p: Vector3) -> float:
	return 1.0 - smoothstep(0.058, 0.098, p.distance_to(HEAD))


static func mesh() -> ArrayMesh:
	if _cache.has("cat"):
		return _cache["cat"]
	var b := K.Bag.new()
	b.use(["chest"])
	b.paint(Color(1, 0, 0, 1), FUR)
	b.group()
	# (the head's box in a fine net, all the rest in a coarse one, each running a little into the other)
	var cy := HEAD.y - 0.05
	var cz := HEAD.z - 0.045
	G.nets(b, func(p: Vector3) -> float: return maxf(sdf(p), maxf(cy - 0.018 - p.y, cz - 0.016 - p.z)), AABB(HEAD - Vector3(0.08, 0.079, 0.073), Vector3(0.16, 0.141, 0.155)), 0.0095)
	var fine: int = b.idx.size()
	b.group()
	G.nets(b, func(p: Vector3) -> float: return maxf(sdf(p), minf(p.y - cy, p.z - cz)), AABB(Vector3(-0.32, 1.8, -0.27), Vector3(0.56, 0.3, 0.42)), 0.0175)
	# (where the two nets close themselves off inside the cat: not needed, and they'd bend the light at the seam)
	var keep := PackedInt32Array()
	for i in range(0, b.idx.size(), 3):
		var mid: Vector3 = (b.v[b.idx[i]] + b.v[b.idx[i + 1]] + b.v[b.idx[i + 2]]) / 3.0
		var cut := maxf(cy - 0.018 - mid.y, cz - 0.016 - mid.z) if i < fine else minf(mid.y - cy, mid.z - cz)
		if cut < -0.0025 or sdf(mid) > -0.0035:
			keep.append_array([b.idx[i], b.idx[i + 1], b.idx[i + 2]])
	b.idx = keep
	for i in b.v.size():
		var p: Vector3 = b.v[i]
		var w := _head_w(p)
		# (dark under the chin and where the legs meet it)
		var li := clampf(0.55 + sdf(p + Vector3(0, -0.012, 0.004)) * 38.0, 0.35, 1.0)
		b.col[i] = Color(li, 0, (1.0 - w) * smoothstep(0.03, 0.09, p.z * -1.0 + 0.06), w)
	_tail(b)
	for s: float in [-1.0, 1.0]:
		_ear(b, s)
		_eye(b, s)
		_whiskers(b, s)
		_horn(b, s)
	# a small dark nose
	b.group()
	b.paint(Color(1, 0, 0, 1), NOSE)
	b.blob(HEAD + Vector3(0, -0.0115, 0.0625), 5, 7, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0068 * (1.0 + 0.35 * d.y), d.y * 0.0044, d.z * 0.0042))
	# the collar, its long spikes standing down and out over its chest
	var cc := HEAD + Vector3(0.0, -0.054, -0.006)
	var ax := Vector3(0.0, 1.0, 0.45).normalized()
	b.paint(Color(1, 0, 0, 1), COLLAR)
	G.torus(b, cc, ax, 0.0475, 0.0058, 22, 5)
	var e1 := ax.cross(Vector3(1, 0, 0)).normalized()
	var e2 := ax.cross(e1)
	b.paint(Color(1, 0, 0, 1), SPIKE)
	for k in 5:
		var a := (k - 2) * 0.47
		var d := -e1 * cos(a) + e2 * sin(a)
		if d.z < 0.0:
			d = e1 * cos(a) + e2 * sin(a)
		var o := (d + Vector3(0, -0.75, 0.1)).normalized()
		G.lathe(b, cc + d * 0.049 - o * 0.001, o, [[0.0, 0.0056], [0.0035, 0.0052], [0.0045, 0.0042], [0.027, 0.0004]], 6)
	_cache["cat"] = b.commit_rigid()
	return _cache["cat"]


static func _tail(b) -> void:
	b.group()
	b.paint(Color(0.9, 0, 0, 0), TAIL)
	var n := 24
	b.sweep(K.spline(TAIL_PTS, n), Vector3(0, 0, 1), 7, func(i: int, j: int) -> Vector2:
		var t := float(i) / n
		var r := lerpf(0.022, 0.0165, t) * sqrt(clampf((1.0 - t) / 0.08, 0.0, 1.0) * 0.96 + 0.04) * (1.0 + 0.08 * sin(t * 47.0))
		return Vector2(cos(TAU * j / 7.0), sin(TAU * j / 7.0)) * r)


# An ear at the head's outer corner: tall, wide at its base, dusky inside.
static func _ear(b, s: float) -> void:
	var c := HEAD + Vector3(EAR_AT.x * s, EAR_AT.y, EAR_AT.z)
	var up := Vector3(0.34 * s, 1.0, -0.06).normalized()
	var fw := Vector3(0.12 * s, 0.1, 1.0)
	fw = (fw - up * fw.dot(up)).normalized()
	var sd := up.cross(fw)
	for inner in 2:
		b.group()
		b.paint(Color.WHITE, EAR if inner else FUR)
		var rows := []
		var cols := []
		for i in 6:
			var t := i / 5.0
			var w := 0.0272 * pow(1.0 - t, 0.8) * lerpf(0.8, 1.0, smoothstep(0.0, 0.25, t)) + 0.0006
			var row := []
			var cc := []
			for j in 7:
				var u := j / 6.0 * 2.0 - 1.0
				var x := u * w
				# (the inside: bare skin in the middle, fur to its rim)
				cc.append(Color(1.0 - maxf(absf(u), smoothstep(0.7, 1.0, t)) if inner else 1.0, 0, 0, 1))
				var z := (-0.012 * (1.0 - u * u) * (1.0 - t * 0.6)) if inner else (-0.02 * (1.0 - u * u) * (1.0 - t * 0.75) - 0.0015)
				row.append(c + sd * x + up * (t * 0.069) + fw * (z + 0.006))
			rows.append(row)
			cols.append(cc)
		var o := fw if inner else -fw
		G.grid_c(b, rows, cols, func(_p: Vector3) -> Vector3: return o)


# An eye: a shallow dome, almond, its inner corner lower.
static func _eye(b, s: float) -> void:
	var c := HEAD + Vector3(0.0275 * s, 0.0035, 0.0445)
	var n := Vector3(0.36 * s, 0.06, 1.0).normalized()
	var r := Vector3.UP.cross(n).normalized().rotated(n, 0.2 * s)
	var u := n.cross(r)
	b.group()
	b.paint(Color(1, 0, 0, 1), EYE)
	var ci: int = b.add(c + n * 0.0088, Vector2.ZERO)
	var prev := []
	for ring in 2:
		var cur := []
		for j in 14:
			var a := TAU * j / 14.0
			var f := 0.55 if ring == 0 else 1.0
			var x := cos(a) * f
			# (pointed a little at both corners)
			var yy := signf(sin(a)) * pow(absf(sin(a)), 1.05) * f * (0.0135 if sin(a) > 0.0 else 0.0125)
			cur.append(b.add(c + r * x * 0.0162 + u * yy + n * 0.0088 * sqrt(1.0 - f * f * 0.98), Vector2(x, signf(yy) * absf(sin(a)) * f)))
		for j in 14:
			var j2 := (j + 1) % 14
			if ring == 0:
				b.tri(ci, cur[j], cur[j2], n)
			else:
				b.tri(prev[j], cur[j], cur[j2], n)
				b.tri(prev[j], cur[j2], prev[j2], n)
		prev = cur


static func _whiskers(b, s: float) -> void:
	b.paint(Color(1, 0, 0, 1), WHISKER)
	for k in 4:
		var a := HEAD + Vector3((0.0165 + 0.002 * (k % 2)) * s, -0.0165 - 0.0038 * k, 0.0575)
		var e := a + Vector3((0.07 - 0.005 * absf(k - 1.2)) * s, 0.008 - 0.0155 * k, -0.014)
		b.group()
		b.round_tube(K.spline([a, a.lerp(e, 0.45) + Vector3(0, 0.0085, 0.006), e], 4), Vector3.UP, 3, func(t: float) -> float: return 0.00075 * (1.0 - 0.75 * t))
	# two over each eye
	for k in 2:
		var a := HEAD + Vector3((0.024 + 0.006 * k) * s, 0.0185, 0.047)
		b.group()
		b.round_tube([a, a + Vector3(0.007 * s, 0.014, 0.005), a + Vector3((0.019 + 0.008 * k) * s, 0.028 - 0.006 * k, 0.005)], Vector3(0, 0, 1), 3, func(t: float) -> float: return 0.00055 * (1.0 - 0.8 * t))


# A horn just inside each ear: thick at the root, bowed out and in again to a point.
static func _horn(b, s: float) -> void:
	var c := HEAD + Vector3(0.0, 0.0, 0.014)
	var path := K.spline(G.mir([Vector3(0.0255, 0.036, 0.0), Vector3(0.038, 0.06, 0.004), Vector3(0.0425, 0.084, 0.005), Vector3(0.0365, 0.106, 0.004), Vector3(0.022, 0.126, 0.002)], s).map(func(p): return p + c), 14)
	b.group()
	b.paint(Color(1, 0, 0, 1), HORN)
	b.sweep(path, Vector3(0, 0, 1), 8, func(i: int, j: int) -> Vector2:
		var t := i / 14.0
		var r := 0.0132 * pow(1.0 - t, 0.72) * (1.0 + (0.055 if i % 2 else -0.035) * (1.0 - t)) + 0.0003
		return Vector2(cos(TAU * j / 8.0), sin(TAU * j / 8.0)) * r)


# ================================================================ the material

static func material(phase: float) -> ShaderMaterial:
	var v := func(p: Vector3) -> String: return "vec3(%.5f, %.5f, %.5f)" % [p.x, p.y, p.z]
	return K.material("theo_demon_cat", "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + SHADER.replace("$HEAD", v.call(HEAD)) \
			.replace("$NECK", v.call(NECK)).replace("$EAR", v.call(EAR_AT)).replace("$TAIL0", v.call(TAIL_PTS[1])), {"phase": phase})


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
const vec3 EAR_AT = $EAR;
const vec3 TAIL0 = $TAIL0;

float hf(float n) { return hr(ivec3(int(floor(n)), 3, 17)); }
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
	float bt = fract(t / 4.7 + hf(floor(t / 4.7) * 3.0 + 1.0) * 0.4);
	blink = smoothstep(0.0, 0.03, bt) * (1.0 - smoothstep(0.05, 0.09, bt));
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
	if (part < 1.5 || part > 7.5) {
		// short black fur, brown-black where the light comes through its edge
		float k = 700.0;
		float st = vn(vec3(lp.x * k, lp.y * k * 0.36, lp.z * k * 0.6));
		st = mix(st, 0.5, smoothstep(0.35, 1.1, length(fwidth(lp)) * k));
		float tuft = fbm(lp * vec3(85.0, 40.0, 60.0));
		c = mix(vec3(0.045, 0.04, 0.042), vec3(0.155, 0.135, 0.13), 0.12 + 0.4 * st + 0.45 * tuft);
		c = mix(c, vec3(0.31, 0.24, 0.215), pow(1.0 - f, 2.5) * (0.35 + 0.4 * st));
		c *= part > 0.5 && part < 1.5 ? 0.9 : vc.r;
		h = 0.0005 * st + 0.0012 * tuft;
		if (part > 0.5 && part < 1.5) {
			c = mix(c, mix(vec3(0.24, 0.14, 0.155), vec3(0.46, 0.31, 0.32), 0.25 + 0.5 * vn(lp * 90.0)) * mix(0.6, 1.0, smoothstep(0.03, 0.075, q.y)), smoothstep(0.12, 0.42, vc.r));
		} else if (part < 0.5 && q.z > 0.02 && q.y < 0.03 && vc.a > 0.99) {
			// its face: the muzzle a breath paler, a line down from the nose and the mouth curving off it both ways
			float ax = abs(q.x);
			c = mix(c, c * 1.9 + 0.035, exp(-pow(abs(ax - 0.0105) / 0.0095, 2.0) - pow(abs(q.y + 0.021) / 0.009, 2.0)) * 0.8);
			float ph = exp(-pow(q.x / 0.0012, 2.0)) * step(-0.0255, q.y) * step(q.y, -0.014);
			float my = q.y + 0.0265 + 0.0055 * sin(min(ax / 0.0145, 1.0) * 3.1416) - 0.002 * ax / 0.0145;
			float mo = exp(-pow(my / 0.0014, 2.0)) * step(ax, 0.0165);
			c = mix(c, vec3(0.012, 0.008, 0.01), clamp(ph + mo, 0.0, 1.0) * 0.9);
			// dark round the eyes, a pale brow over each
			vec2 ey = vec2(ax - 0.028, q.y - 0.003);
			c *= 1.0 - 0.55 * exp(-pow(length(ey / vec2(0.021, 0.0155)), 4.0));
		}
	} else if (part < 2.5) {
		// an eye: bright yellow-green, a dark rim, an upright pupil, a glint; the lid comes down over it in a blink
		vec2 p = UV;
		float r = length(p);
		vec3 ic = mix(vec3(0.93, 0.98, 0.42), vec3(0.62, 0.8, 0.12), smoothstep(0.15, 0.8, r));
		ic *= 0.88 + 0.2 * vn(vec3(p * 9.0, 2.0));
		float side = q.x > 0.0 ? 1.0 : -1.0;
		float pu = 1.0 - smoothstep(-0.14, 0.14, length(p / vec2(0.33, 0.62)) - 1.0);
		c = mix(ic, vec3(0.006), pu);
		float rim_ = smoothstep(0.76, 0.93, r);
		c = mix(c, vec3(0.025, 0.02, 0.02), rim_);
		c *= mix(0.6, 1.0, smoothstep(0.8, 0.15, p.y));
		float gl = 1.0 - smoothstep(0.1, 0.18, length(p - vec2(-0.28, 0.36)));
		c = mix(c, vec3(1.0), gl * 0.9);
		e = L(ic) * 0.32 * (1.0 - pu) * (1.0 - rim_);
		rough = 0.12; spec = 0.6;
		if (p.y > 1.02 - 2.1 * blink) { c = vec3(0.06, 0.052, 0.052); e = vec3(0.0); rough = 0.65; spec = 0.3; }
	} else if (part < 3.5) {
		// gray-green horn, cracked, its tip lit
		float t = u2.x;
		vec2 cr = cracks(vec2(UV.x * 5.0, t * 9.0), 7);
		float ln = (1.0 - smoothstep(0.03, 0.14, cr.x)) * (1.0 - smoothstep(0.5, 1.4, length(fwidth(lp)) * 400.0));
		c = mix(vec3(0.13, 0.17, 0.135), vec3(0.36, 0.45, 0.335), 0.15 + 0.75 * fbm(lp * 190.0));
		c = mix(c, vec3(0.5, 0.84, 0.44), smoothstep(0.5, 1.0, t) * 0.75);
		c = mix(c, c * 0.45, ln * (1.0 - t));
		e = L(vec3(0.3, 0.8, 0.28)) * (smoothstep(0.45, 1.0, t) * 0.45 + 0.05 + 0.1 * pow(1.0 - f, 2.0));
		rough = 0.42;
	} else if (part < 4.5) {
		c = vec3(0.23, 0.085, 0.08) * (0.7 + 0.5 * vn(lp * 160.0));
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
	if (h > 0.0) { NORMAL = bump(nv, VERTEX, h, 0.7); }
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = e;
	RIM = part < 0.5 || part > 7.5 ? 0.45 : 0.15;
	RIM_TINT = 0.5;
}
"""
