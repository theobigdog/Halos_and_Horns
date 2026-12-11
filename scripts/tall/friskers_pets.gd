# Friskers' companions (Dec 10; Ted: "An animal-keeper/lover Angel named 'Friskers'"): a ginger kitten sitting on her
# left shoulder and a lop-eared bunny peeking out of the pocket in the middle of her apron's bib. ORIGINAL designs, stylized (big heads,
# big eyes, so they read from across the arena).
#   - Each is built in its own frame (y up, +z its front) from smooth-unioned ellipsoids (an SDF sampled along rays
#     from a middle, _sdf_blob: one smooth surface per body and per head, no seams), with tubes for the kitten's legs
#     and tail and flat swept blades for the bunny's ears, then hung rigid on the chest bone (as the Lantern Guide's
#     eagle, lantern_guide_eagle.gd): her shoulder and pocket are all chest there, so neither sinks in as she runs.
#   - Alive in their shader, from TIME on their own clock (`phase`: a fixed-seed RandomNumberGenerator stepped once a
#     pet, a material per phase, six at most): the kitten breathes, looks about in quick turns and holds, cocks its
#     head, flicks an ear now and then, blinks, and swishes and curls its tail; the bunny wiggles its nose, twitches
#     its upright ear, blinks, and now and then dips down a little into the pocket and pops back up. Every move is a rotation
#     of a part about its own pivot (the neck, an ear's root, the tail's root), so nothing comes apart.
#   - One shader (SHADER) paints both: the kitten's ginger tabby stripes with a white bib, muzzle and socks, green
#     slit-pupilled eyes; the bunny's cream coat with a caramel patch round one eye and caramel ears, pink inside.
# No particles, no instance uniforms.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const KITTEN_SIZE := 1.35
const KITTEN_YAW := 0.35       # turned this much toward her left (radians about up)
const KITTEN_ROLL := -0.18     # leaning in a little toward her neck, sat on the slope of her shoulder
const KITTEN_SHIFT := Vector3(0.004, -0.006, -0.008)
const BUNNY_SIZE := 1.25

# Part ids (CUSTOM0.w)
const KP_BODY := 0.0
const KP_TAIL := 1.0           # UV2.x along it (0 root .. 1 tip)
const KP_EAR := 2.0            # COLOR.r its side (0 her left .. 1 right): fur outside
const KP_EAR_IN := 3.0
const KP_EYE := 4.0
const KP_NOSE := 5.0
const KP_HEAD := 6.0
const BP_HEAD := 10.0
const BP_EAR := 11.0           # COLOR.r its side, COLOR.g 1 on its pink inside
const BP_EYE := 12.0
const BP_NOSE := 13.0
const BP_BODY := 14.0

# The kitten's frame: its seat at the origin
const K_NECK := Vector3(0.0, 0.092, 0.012)
const K_EYE := Vector3(0.0118, 0.1135, 0.0405)
const K_EAR := Vector3(0.0185, 0.131, 0.012)
const K_TAIL := Vector3(0.0, 0.022, -0.046)
# The bunny's frame: the pocket's mouth at the origin, +z out of her chest
const B_NECK := Vector3(0.0, 0.006, 0.006)
const B_EYE := Vector3(0.0168, 0.0345, 0.0275)
const B_EAR := Vector3(0.0105, 0.05, 0.004)

static var _cache := {}
static var _count := 0


static func add(sk: Skeleton3D, perch: Vector3, pocket: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7331 + _count * 104729
	_count += 1
	var att := BoneAttachment3D.new()
	att.bone_name = "chest"
	att.name = "Friskers_PetsMount"
	sk.add_child(att)
	var kit := MeshInstance3D.new()
	kit.name = "Friskers_Kitten"
	kit.mesh = _kitten_mesh()
	kit.material_override = material(snappedf(rng.randf() * 100.0, 100.0 / 6.0))
	var kb := Basis(Vector3.UP, KITTEN_YAW) * Basis(Vector3(0, 0, 1), KITTEN_ROLL)
	kit.transform = K.space("chest") * Transform3D(kb.scaled(Vector3.ONE * KITTEN_SIZE), perch + KITTEN_SHIFT)
	att.add_child(kit)
	var bun := MeshInstance3D.new()
	bun.name = "Friskers_Bunny"
	bun.mesh = _bunny_mesh()
	bun.material_override = material(snappedf(rng.randf() * 100.0, 100.0 / 6.0) + 7.0)
	var n: Vector3 = pocket[1]
	n = Vector3(n.x, n.y * 0.3, n.z).normalized()
	var bx := Vector3.UP.cross(n).normalized()
	var bbasis := Basis(bx, n.cross(bx).normalized(), n)
	bun.transform = K.space("chest") * Transform3D(bbasis.scaled(Vector3.ONE * BUNNY_SIZE), pocket[0])
	att.add_child(bun)


static func material(phase: float) -> ShaderMaterial:
	return K.material("friskers_pets", SHADER, {"phase": phase})


# ================================================================ shapes

static func _ell(p: Vector3, c: Vector3, r: Vector3) -> float:
	var q := (p - c) / r
	return (q.length() - 1.0) * minf(r.x, minf(r.y, r.z))


static func _smin(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


# A smooth surface round c: along each ray from c, where sdf crosses zero (sdf < 0 inside; c must be inside).
static func _sdf_blob(b, c: Vector3, lat: int, lon: int, sdf: Callable, far := 0.12) -> void:
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3:
		var lo := 0.0
		var hi := far
		for k in 22:
			var mid := (lo + hi) * 0.5
			if float(sdf.call(c + d * mid)) < 0.0:
				lo = mid
			else:
				hi = mid
		return d * (lo + hi) * 0.5)


static func _tube(b, path: Array, r: Callable, sides: int, uv_s := true) -> void:
	var fr: Array = K.frames(path, Vector3.UP)
	var rings := []
	var u2 := []
	var n := path.size()
	for i in n:
		var t := float(i) / (n - 1)
		var rr: float = r.call(t)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * rr)
		rings.append(ring)
		u2.append(Vector2(t, 0.0) if uv_s else Vector2.ZERO)
	b.tube(rings, true, u2)


static func _kitten_body(p: Vector3) -> float:
	var d := _ell(p, Vector3(0, 0.03, -0.012), Vector3(0.037, 0.031, 0.04))
	d = _smin(d, _ell(p, Vector3(0, 0.064, 0.008), Vector3(0.026, 0.04, 0.026)), 0.016)
	return d


static func _kitten_head(p: Vector3) -> float:
	var d := _ell(p, Vector3(0, 0.113, 0.014), Vector3(0.033, 0.029, 0.029))
	for s: float in [-1.0, 1.0]:
		d = _smin(d, _ell(p, Vector3(0.0145 * s, 0.103, 0.023), Vector3(0.018, 0.0155, 0.017)), 0.008)
	d = _smin(d, _ell(p, Vector3(0, 0.1015, 0.0365), Vector3(0.0125, 0.0095, 0.0095)), 0.006)
	return d


static func _kitten_mesh() -> ArrayMesh:
	if _cache.has("kitten"):
		return _cache["kitten"]
	var b := K.Bag.new()
	b.use(["chest"])
	b.group()
	b.paint(Color(1, 1, 1, 1), KP_BODY)
	_sdf_blob(b, Vector3(0, 0.04, -0.004), 14, 20, _kitten_body)
	# legs: the front ones straight down to round paws, the hind feet tucked under the haunches
	for s: float in [-1.0, 1.0]:
		b.group()
		_tube(b, [Vector3(0.0125 * s, 0.062, 0.02), Vector3(0.0128 * s, 0.035, 0.026), Vector3(0.013 * s, 0.01, 0.029)],
				func(t: float) -> float: return lerpf(0.0085, 0.0072, t), 8, false)
		b.group()
		_sdf_blob(b, Vector3(0.013 * s, 0.0055, 0.033), 6, 10, func(p: Vector3) -> float:
			return _ell(p, Vector3(0.013 * s, 0.0055, 0.033), Vector3(0.0092, 0.0062, 0.0105)), 0.03)
		b.group()
		_sdf_blob(b, Vector3(0.027 * s, 0.006, 0.012), 6, 10, func(p: Vector3) -> float:
			return _ell(p, Vector3(0.027 * s, 0.006, 0.014), Vector3(0.0098, 0.0062, 0.017)), 0.03)
	# the tail: back from the haunches, hanging down behind her shoulder, its tip curling up
	b.group()
	b.paint(Color(1, 1, 1, 1), KP_TAIL)
	var tp := K.spline([K_TAIL, Vector3(0.002, 0.008, -0.064), Vector3(0.006, -0.03, -0.074), Vector3(0.004, -0.068, -0.068),
			Vector3(-0.004, -0.09, -0.05), Vector3(-0.008, -0.088, -0.034)], 22)
	_tube(b, tp, func(t: float) -> float: return lerpf(0.0085, 0.0062, t) * (1.0 - 0.4 * smoothstep(0.92, 1.0, t)), 9)
	# the head
	b.group()
	b.paint(Color(1, 1, 1, 1), KP_HEAD)
	_sdf_blob(b, Vector3(0, 0.11, 0.018), 16, 22, _kitten_head)
	# ears: a fur cone, a pink inside in front of it
	for s: float in [-1.0, 1.0]:
		var side := 0.0 if s > 0.0 else 1.0
		var base := Vector3(K_EAR.x * s, K_EAR.y, K_EAR.z)
		var tip := base + Vector3(0.0095 * s, 0.031, -0.003)
		var fw := Vector3(0, -0.06, 1).normalized()
		var across := Vector3(1, 0, 0)
		b.group()
		b.paint(Color(side, 1, 1, 1), KP_EAR)
		var ring := []
		for j in 8:
			var a := TAU * j / 8.0
			ring.append(base + across * cos(a) * 0.0125 + fw * sin(a) * 0.0065 - Vector3(0, 0.004, 0))
		var ti: int = b.add(tip)
		var ids := []
		for p: Vector3 in ring:
			ids.append(b.add(p))
		for j in 8:
			b.tri(ids[j], ids[(j + 1) % 8], ti, ((ring[j] as Vector3) + (ring[(j + 1) % 8] as Vector3)) * 0.5 - base)
		b.group()
		b.paint(Color(side, 1, 1, 1), KP_EAR_IN)
		var f0 := base + fw * 0.0062 + Vector3(0, 0.001, 0)
		var i0: int = b.add(f0 - across * 0.0085)
		var i1: int = b.add(f0 + across * 0.0085)
		var i2: int = b.add(tip + fw * 0.0012 - Vector3(0, 0.005, 0))
		b.tri(i0, i1, i2, fw)
	# eyes (big, a little proud of the face) and the nose
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0.0 if s > 0.0 else 1.0, 1, 1, 1), KP_EYE)
		var ec := Vector3(K_EYE.x * s, K_EYE.y, K_EYE.z)
		var eb := Basis(Vector3.UP, 0.32 * s)
		b.blob(ec, 7, 12, func(d: Vector3) -> Vector3: return eb * (d * Vector3(0.0078, 0.0088, 0.0042)))
	b.group()
	b.paint(Color(1, 1, 1, 1), KP_NOSE)
	b.blob(Vector3(0, 0.1045, 0.0458), 5, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0042, 0.0028, 0.0022))
	_cache["kitten"] = b.commit_rigid()
	return _cache["kitten"]


static func _bunny_head(p: Vector3) -> float:
	var d := _ell(p, Vector3(0, 0.03, 0.012), Vector3(0.026, 0.024, 0.023))
	for s: float in [-1.0, 1.0]:
		d = _smin(d, _ell(p, Vector3(0.0125 * s, 0.021, 0.021), Vector3(0.015, 0.013, 0.014)), 0.008)
	d = _smin(d, _ell(p, Vector3(0, 0.0205, 0.031), Vector3(0.011, 0.009, 0.008)), 0.006)
	return d


static func _bunny_mesh() -> ArrayMesh:
	if _cache.has("bunny"):
		return _cache["bunny"]
	var b := K.Bag.new()
	b.use(["chest"])
	# the two front paws over the pocket's rim (its body is down in the pocket, out of sight: not built)
	b.group()
	b.paint(Color(1, 1, 1, 1), BP_BODY)
	for s: float in [-1.0, 1.0]:
		b.group()
		_sdf_blob(b, Vector3(0.0135 * s, 0.0015, 0.0135), 6, 10, func(p: Vector3) -> float:
			return _ell(p, Vector3(0.0135 * s, 0.0015, 0.0135), Vector3(0.0085, 0.0065, 0.011)), 0.03)
	# the head
	b.group()
	b.paint(Color(1, 1, 1, 1), BP_HEAD)
	_sdf_blob(b, Vector3(0, 0.027, 0.016), 16, 22, _bunny_head)
	# the ears: long flat blades, her left one up, the other flopped over sideways
	for s: float in [-1.0, 1.0]:
		var base := Vector3(B_EAR.x * s, B_EAR.y, B_EAR.z)
		var path: Array
		if s > 0.0:
			path = K.spline([base, base + Vector3(0.004, 0.026, -0.004), base + Vector3(0.008, 0.052, -0.005), base + Vector3(0.011, 0.074, -0.002)], 12)
		else:
			path = K.spline([base, base + Vector3(-0.008, 0.018, -0.002), base + Vector3(-0.026, 0.026, 0.002), base + Vector3(-0.046, 0.016, 0.006), base + Vector3(-0.058, 0.0, 0.008)], 12)
		var fr: Array = K.frames(path, Vector3(0, 0, 1))
		var rings := []
		var u2 := []
		var n := path.size()
		for i in n:
			var t := float(i) / (n - 1)
			var w := 0.0115 * sin(PI * minf(0.18 + t * 0.92, 1.0)) + 0.002
			var th := 0.0032 * (1.0 - 0.5 * t)
			var ring := []
			for j in 10:
				var a := TAU * j / 10.0
				# (fr[i][0] across the ear's flat, fr[i][1] its front: the pink side)
				ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(a) * w + (fr[i][1] as Vector3) * sin(a) * th)
			rings.append(ring)
			u2.append(Vector2(t, 0.0))
		b.group()
		var start: int = b.v.size()
		b.paint(Color(0.0 if s > 0.0 else 1.0, 0, 1, 1), BP_EAR)
		b.tube(rings, true, u2)
		# (the front side's middle: pink)
		for i in n:
			for j in 10:
				var a := TAU * j / 10.0
				var pink := clampf(sin(a), 0.0, 1.0) * clampf(1.0 - absf(cos(a)) * 1.2, 0.0, 1.0)
				b.col[start + i * 10 + j] = Color(0.0 if s > 0.0 else 1.0, pink, 1, 1)
	# eyes and nose
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0.0 if s > 0.0 else 1.0, 1, 1, 1), BP_EYE)
		var ec := Vector3(B_EYE.x * s, B_EYE.y, B_EYE.z)
		var eb := Basis(Vector3.UP, 0.55 * s)
		b.blob(ec, 7, 12, func(d: Vector3) -> Vector3: return eb * (d * Vector3(0.0062, 0.0068, 0.0038)))
	b.group()
	b.paint(Color(1, 1, 1, 1), BP_NOSE)
	b.blob(Vector3(0, 0.0245, 0.0392), 5, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0036, 0.0026, 0.002))
	_cache["bunny"] = b.commit_rigid()
	return _cache["bunny"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform float phase;
varying vec3 lp;
varying float part;
varying vec4 vc;
varying vec2 s2;

const vec3 K_NECK = vec3(0.0, 0.092, 0.012);
const vec3 K_EYE = vec3(0.0118, 0.1135, 0.0405);
const vec3 K_EAR = vec3(0.0185, 0.131, 0.012);
const vec3 K_TAIL = vec3(0.0, 0.022, -0.046);
const vec3 B_NECK = vec3(0.0, 0.006, 0.006);
const vec3 B_EYE = vec3(0.0168, 0.0345, 0.0275);
const vec3 B_EAR = vec3(0.0105, 0.05, 0.004);

// colours as seen
const vec3 GINGER = vec3(0.93, 0.56, 0.24);
const vec3 GINGER_DARK = vec3(0.72, 0.34, 0.11);
const vec3 WHITE = vec3(0.99, 0.95, 0.89);
const vec3 PINK = vec3(0.96, 0.62, 0.6);
const vec3 NOSE_PINK = vec3(0.9, 0.5, 0.52);
const vec3 GREEN = vec3(0.58, 0.8, 0.22);
const vec3 CREAM = vec3(0.97, 0.94, 0.89);
const vec3 CARAMEL = vec3(0.78, 0.6, 0.42);
const vec3 BROWN_EYE = vec3(0.16, 0.09, 0.05);

uint hu(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float hf(float n) { return float(hu(uint(int(floor(n)) + 100000))) / 4294967295.0; }
float h3(vec3 p) { ivec3 i = ivec3(floor(p)) + ivec3(50000); return float(hu(uint(i.x) * 73856093u ^ hu(uint(i.y) * 19349663u ^ hu(uint(i.z) * 83492791u)))) / 4294967295.0; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 rot_x(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c); }
vec3 rot_y(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c); }
vec3 rot_z(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z); }

// holds, then a quick turn to the next: one value (-1..1), from a hash
float look(float t, float per, float seed) {
	float k = floor(t / per);
	float f = fract(t / per);
	return mix(hf(k * 7.0 + seed) * 2.0 - 1.0, hf((k + 1.0) * 7.0 + seed) * 2.0 - 1.0, smoothstep(0.86, 0.95, f));
}
// a quick flick now and then (0..1): once a period, at a hashed moment
float flick(float t, float per, float seed) {
	float k = floor(t / per);
	float f = t - k * per - hf(k * 3.0 + seed) * (per - 0.6);
	return smoothstep(0.0, 0.06, f) * (1.0 - smoothstep(0.1, 0.32, f));
}
float blink(float t, float per, float seed) {
	float k = floor(t / per);
	float f = t - k * per - hf(k * 5.0 + seed) * (per - 0.4);
	return smoothstep(0.0, 0.05, f) * (1.0 - smoothstep(0.08, 0.16, f));
}

void vertex() {
	lp = VERTEX;
	part = CUSTOM0.w;
	vc = COLOR;
	s2 = UV2;
	float t = TIME + phase;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (part < 9.5) {
		// ---- the kitten
		float br = 0.5 + 0.5 * sin(t * 2.6);
		if (part < 0.5) {
			float w = smoothstep(0.0, 0.03, v.y) * (1.0 - smoothstep(0.07, 0.095, v.y));
			v.x *= 1.0 + 0.03 * br * w;
			v.z += 0.0012 * br * w * sign(v.z + 0.004);
		}
		if (part > 0.5 && part < 1.5) {
			// the tail: a slow swish side to side, curling and uncurling toward its tip
			float s = s2.x;
			float sw = (0.38 * sin(t * 1.4) + 0.16 * sin(t * 2.9 + 1.3)) * s * s;
			float cu = (0.25 * sin(t * 0.9 + 0.5)) * s * s * s;
			vec3 q = v - K_TAIL;
			q = rot_z(q, sw);
			q = rot_x(q, cu);
			v = K_TAIL + q;
			n = rot_x(rot_z(n, sw), cu);
		}
		if (part > 1.5) {
			// the head: looks round in quick turns and holds, cocks now and then; an ear flicks; the eyes blink
			if (part < 3.5) {
				float side = vc.r > 0.5 ? -1.0 : 1.0;
				float fl = flick(t + side * 1.7, 4.7 + side * 0.6, 13.0 + side * 4.0);
				vec3 eb = vec3(K_EAR.x * side, K_EAR.y, K_EAR.z);
				v = eb + rot_z(rot_x(v - eb, -0.35 * fl), 0.25 * fl * side);
				n = rot_z(rot_x(n, -0.35 * fl), 0.25 * fl * side);
			}
			if (part > 3.5 && part < 4.5) {
				float side = vc.r > 0.5 ? -1.0 : 1.0;
				vec3 ec = vec3(K_EYE.x * side, K_EYE.y, K_EYE.z);
				float bl = blink(t, 3.8, 21.0);
				v.y = ec.y + (v.y - ec.y) * (1.0 - 0.85 * bl);
			}
			float yaw = 0.55 * look(t, 2.9, 3.0);
			float ck = look(t + 1.1, 4.3, 17.0);
			float cock = 0.28 * sign(ck) * ck * ck;
			float nod = 0.12 * look(t + 2.3, 3.7, 31.0);
			vec3 q = v - K_NECK;
			q = rot_y(rot_x(rot_z(q, cock), nod), yaw);
			v = K_NECK + q;
			n = rot_y(rot_x(rot_z(n, cock), nod), yaw);
		}
	} else {
		// ---- the bunny: dips into the pocket now and then and pops back up
		float duck = 0.0;
		{
			float per = 9.0;
			float k = floor(t / per);
			float f = t - k * per - hf(k * 11.0 + 2.0) * 3.0;
			duck = smoothstep(0.0, 0.25, f) * (1.0 - smoothstep(1.6, 2.3, f));
		}
		if (part < 13.5 || part > 14.5) {
			// head parts: a nose wiggle (the nose and muzzle), an ear twitch, a little tilt as it sniffs
			if (part > 12.5 && part < 13.5 || (part < 10.5 && v.z > 0.026 && v.y < 0.03)) {
				float wg = sin(t * 26.0) * smoothstep(0.3, 0.6, sin(t * 0.7) * 0.5 + 0.5);
				v.y += 0.0011 * wg * smoothstep(0.024, 0.038, v.z);
			}
			if (part > 10.5 && part < 11.5) {
				float side = vc.r > 0.5 ? -1.0 : 1.0;
				vec3 eb = vec3(B_EAR.x * side, B_EAR.y, B_EAR.z);
				float fl = side > 0.0 ? flick(t, 3.9, 5.0) : 0.25 * sin(t * 1.3);
				v = eb + rot_x(rot_z(v - eb, -0.22 * fl * side), -0.25 * fl);
				n = rot_x(rot_z(n, -0.22 * fl * side), -0.25 * fl);
			}
			if (part > 11.5 && part < 12.5) {
				float side = vc.r > 0.5 ? -1.0 : 1.0;
				vec3 ec = vec3(B_EYE.x * side, B_EYE.y, B_EYE.z);
				float bl = blink(t + 0.7, 4.6, 9.0);
				v.y = ec.y + (v.y - ec.y) * (1.0 - 0.85 * bl);
			}
			float tilt = 0.18 * look(t, 3.3, 41.0);
			float turn = 0.3 * look(t + 1.7, 4.1, 47.0);
			vec3 q = v - B_NECK;
			v = B_NECK + rot_y(rot_z(q, tilt), turn);
			n = rot_y(rot_z(n, tilt), turn);
		}
		v.y -= 0.007 * duck;
	}
	VERTEX = v;
	NORMAL = n;
}

// tabby stripes: soft dark bands across the body and tail, running back over the head (from its rest position)
float tabby(vec3 p, float pt, float sa) {
	float w = n3(p * 70.0) * 2.0;
	float s;
	if (pt > 0.5 && pt < 1.5) {
		s = sin(sa * 46.0);
	} else if (pt > 5.5) {
		// the head: stripes over the crown (the forehead's M) and across the cheeks
		s = sin(p.x * 330.0 + w) * smoothstep(0.112, 0.125, p.y) + sin((p.y - 0.004 * abs(p.x) * 100.0) * 420.0 + w) * smoothstep(0.012, 0.02, abs(p.x)) * smoothstep(0.112, 0.1, p.y);
	} else {
		s = sin(p.y * 160.0 + abs(p.x) * 90.0 + p.z * 60.0 + w);
	}
	return smoothstep(0.35, 0.8, s);
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.9;
	float spec = 0.25;
	float rim = 0.45;
	vec3 back = vec3(0.0);
	vec3 p = lp;
	if (part < 9.5) {
		if (part < 1.5 || part > 5.5) {
			// ginger tabby; a white bib, muzzle and socks
			c = mix(GINGER, GINGER_DARK, tabby(p, part, s2.x) * 0.75);
			c *= 0.94 + 0.1 * n3(p * 900.0);
			float wht = 0.0;
			if (part < 0.5) {
				wht = smoothstep(0.004, 0.016, p.z - 0.0) * smoothstep(0.024, 0.04, p.y) * (1.0 - smoothstep(0.016, 0.026, abs(p.x)));
				wht = max(wht, 1.0 - smoothstep(0.011, 0.016, p.y));
			} else if (part > 5.5) {
				wht = smoothstep(0.027, 0.036, p.z) * (1.0 - smoothstep(0.104, 0.11, p.y)) * (1.0 - smoothstep(0.014, 0.022, abs(p.x)) * smoothstep(0.1, 0.104, p.y));
				wht = max(wht, smoothstep(0.095, 0.088, p.y) * smoothstep(0.015, 0.03, p.z));
			}
			c = mix(c, WHITE, clamp(wht, 0.0, 1.0));
			back = GINGER * 0.25;
		} else if (part < 2.5) {
			c = GINGER * 0.95;
		} else if (part < 3.5) {
			c = PINK;
			rim = 0.2;
		} else if (part < 4.5) {
			// a green eye: a tall slit pupil, a dark rim, two catchlights
			float side = vc.r > 0.5 ? -1.0 : 1.0;
			vec2 q = (p.xy - vec2(K_EYE.x * side, K_EYE.y)) / vec2(0.0078, 0.0088);
			float r = length(q);
			c = mix(GREEN * 1.05, GREEN * 0.55, smoothstep(0.1, 0.95, r));
			c = mix(c, vec3(0.03), 1.0 - smoothstep(0.24, 0.32, abs(q.x - 0.05 * side) + 0.12 * max(abs(q.y) - 0.5, 0.0)));
			c = mix(c, vec3(0.08, 0.05, 0.02), smoothstep(0.82, 0.95, r));
			float gl = 1.0 - smoothstep(0.16, 0.22, length(q - vec2(-0.3 * side, 0.35)));
			gl = max(gl, (1.0 - smoothstep(0.07, 0.11, length(q - vec2(0.25 * side, -0.3)))) * 0.8);
			c = mix(c, vec3(1.0), gl);
			rough = 0.1;
			spec = 0.7;
			rim = 0.0;
		} else {
			c = NOSE_PINK;
			rough = 0.4;
			rim = 0.1;
		}
	} else {
		if (part < 10.5 || part > 13.5) {
			// a cream coat; a caramel patch round its right eye
			c = CREAM * (0.95 + 0.08 * n3(p * 800.0));
			if (part < 10.5) {
				float patch_ = 1.0 - smoothstep(0.75, 1.0, length((p.xy - vec2(-0.017, 0.036)) / vec2(0.016, 0.014)) + 0.25 * n3(p * 200.0));
				c = mix(c, CARAMEL, patch_);
			}
			back = CREAM * 0.2;
		} else if (part < 11.5) {
			c = mix(CARAMEL * (0.95 + 0.08 * n3(p * 700.0)), PINK, smoothstep(0.2, 0.7, vc.g) * smoothstep(0.02, 0.15, s2.x));
			back = PINK * 0.3;
		} else if (part < 12.5) {
			float side = vc.r > 0.5 ? -1.0 : 1.0;
			vec2 q = (p.xy - vec2(B_EYE.x * side, B_EYE.y)) / vec2(0.0062, 0.0068);
			c = mix(BROWN_EYE * 1.4, BROWN_EYE * 0.4, smoothstep(0.0, 0.9, length(q)));
			float gl = 1.0 - smoothstep(0.18, 0.25, length(q - vec2(-0.25 * side, 0.35)));
			c = mix(c, vec3(1.0), gl);
			rough = 0.1;
			spec = 0.7;
			rim = 0.0;
		} else {
			c = NOSE_PINK;
			rough = 0.4;
			rim = 0.1;
		}
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = rim;
	RIM_TINT = 0.6;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""
