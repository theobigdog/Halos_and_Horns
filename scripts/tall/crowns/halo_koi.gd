# Koi in water: a ring of clear blue water running round and round with light rippling in it, two koi swimming after each
# other through it with their backs out (one white with orange patches, one orange with white), well ahead of the current,
# foam where they break the surface, and a few drops hanging in the air beside them. Now and then one of them leaps, the
# two by turns, and splashes back in. All of it is worked out from TIME in the shaders (MOVE, which both of them share).
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_koi"
const CROWN_LABEL := "Koi in water"

const R := 0.158
const WATER := 0.0265          # the water's thickness (radius of its section)
const FISH := 0.178            # nose to the root of the tail fin
const FAT := 1.2               # the fish's own measures below, times this
const NOSES := [0.9, 4.04]     # where each fish's nose is round the ring
const SWIM := 0.5              # how fast they go round (radians a second); the current runs at 0.1 and 0.16 (WATER_CODE)

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("KoiHalo", hull, 0.086, -0.24)
	C.put(h[1], "Fish", _mesh("fish"), C.mat("koi", MOVE + KOI, {"orange": "#f4661b", "red": "#d8350f", "white": "#fbf4ea", "ink": "#1c1a22", "swim": SWIM,
			"nose0": NOSES[0], "nose1": NOSES[1]}, "diffuse_burley, cull_disabled")).extra_cull_margin = 0.2
	C.put(h[1], "Water", _mesh("water"), C.mat("koi_water", MOVE + WATER_CODE, {"deep": "#0a4f9e", "mid": "#2aa3e4", "light": "#c8f5ff", "swim": SWIM,
			"nose0": NOSES[0], "nose1": NOSES[1]}, "blend_mix, depth_draw_always, cull_disabled, diffuse_burley")).extra_cull_margin = 0.2
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "water":
			C.torus(b, R, WATER, 120, 12, Color.WHITE, 0.0, 0.86)
			for i in 11:
				var a := TAU * (i + 0.6 * K.hash1(i * 2.3)) / 11.0
				var g := lerpf(0.0026, 0.0052, K.hash1(i * 4.7))
				var p := C.radial(a) * (R + lerpf(-0.045, 0.05, K.hash1(i * 7.9))) + Vector3(0, lerpf(0.012, 0.062, K.hash1(i * 9.1)), 0)
				b.group()
				b.paint(Color(K.hash1(i * 5.5), 0, 0), 1.0)
				b.blob(p, 5, 7, func(d: Vector3) -> Vector3: return d * g * Vector3(1, 1.12, 1))
			# what a leap throws up, built in the ring's middle and put in its place by the shader: 10 drops where the koi comes
			# out, 24 where it goes back in, and there a little crown of water
			for i in 34:
				b.group()
				b.paint(Color(fposmod(i * 0.618 + 0.13, 1.0), K.hash1(i * 3.3 + 1.0), K.hash1(i * 6.1 + 2.0)), 2.0 if i < 10 else 3.0)
				var g := lerpf(0.0026, 0.0078, pow(K.hash1(i * 8.7 + 5.0), 2.2))
				b.blob(Vector3.ZERO, 5, 7, func(d: Vector3) -> Vector3: return d * g)
			C.sheet(b, 5, 40, func(u: float, v: float) -> Vector3: return (C.radial(TAU * v) + Vector3(0, u, 0)) * 0.01, Color.WHITE, 4.0)
		else:
			for i in 2:
				_fish(b, i)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# half-height, half-width of the body, nose to tail
const TALL := [[0.0, 0.0035], [0.04, 0.0088], [0.12, 0.0148], [0.26, 0.0205], [0.4, 0.0215], [0.56, 0.0182], [0.72, 0.0122], [0.86, 0.0076], [0.94, 0.0066], [1.0, 0.0072]]
const WIDE := [[0.0, 0.0042], [0.04, 0.0098], [0.12, 0.0148], [0.26, 0.0182], [0.4, 0.0182], [0.56, 0.0148], [0.72, 0.0094], [0.86, 0.005], [0.94, 0.0034], [1.0, 0.0022]]


static func _fish(b, which: int) -> void:
	var id := float(which)
	# a point on the fish: s along it (0 nose .. 1 tail), out to its left, up from its middle
	var at := func(s: float, out: float, up: float) -> Vector3:
		var a := float(NOSES[which]) - s * FISH / R
		return C.radial(a) * (R + out * FAT) + Vector3(0, 0.026 + 0.007 * sin(PI * clampf(s, 0.0, 1.0)) + up * FAT, 0)
	var rings := []
	var u2 := []
	for i in 17:
		var s := pow(i / 16.0, 1.15)
		var hh := K.curve(TALL, s)
		var ww := K.curve(WIDE, s)
		var ring := []
		for j in 12:
			var q := TAU * j / 12.0
			# flat-cheeked, fuller above than below
			ring.append(at.call(s, cos(q) * ww, sin(q) * hh * (1.0 if sin(q) > 0.0 else 0.86)))
		rings.append(ring)
		u2.append(Vector2(s, id))
	b.group()
	b.paint(Color(0, 0, id), 0.0)
	b.tube(rings, true, u2, true)
	var fin := func(nu: int, nv: int, f: Callable, flap: float) -> void:
		var rows := []
		var uvs := []
		var uv2s := []
		for i in nu + 1:
			var row := []
			var uvr := []
			var u2r := []
			for j in nv + 1:
				var sp: Vector3 = f.call(float(i) / nu, float(j) / nv)
				row.append(at.call(sp.x, sp.y, sp.z))
				uvr.append(Vector2(float(j) / nv, float(i) / nu))
				u2r.append(Vector2(sp.x, id))
			rows.append(row)
			uvs.append(uvr)
			uv2s.append(u2r)
		b.group()
		b.paint(Color(flap, 0, id), 1.0)
		C.cloth(b, rows, uvs, uv2s)
	# the tail: forked, its lobes streaming back
	fin.call(6, 8, func(u: float, v: float) -> Vector3:
		var x := (v - 0.5) * 2.0
		return Vector3(0.96 + u * (0.17 + 0.16 * pow(absf(x), 1.4)), 0.004 * sin(u * 3.0) * x, x * lerpf(0.0062, 0.034, pow(u, 0.85)) + 0.004 * u), 0.0)
	# the back fin
	fin.call(4, 8, func(u: float, v: float) -> Vector3:
		var s := lerpf(0.27, 0.66, v)
		return Vector3(s + 0.055 * u, 0.0, K.curve(TALL, s) * 0.95 + u * 0.0185 * pow(sin(PI * clampf(0.16 + v * 0.8, 0.0, 1.0)), 0.6)), 0.0)
	for sd: float in [1.0, -1.0]:
		# front fins, spread flat; the small pair behind
		fin.call(4, 4, func(u: float, v: float) -> Vector3:
			var w := 0.036 * pow(sin(PI * clampf(0.12 + u * 0.74, 0.0, 1.0)), 0.8)
			return Vector3(0.205 + 0.115 * u + (v - 0.5) * w * 4.2, sd * (0.0125 + 0.034 * u), -0.006 + 0.007 * u - 0.004 * u * u), sd)
		fin.call(3, 3, func(u: float, v: float) -> Vector3:
			return Vector3(0.53 + 0.09 * u + (v - 0.5) * 0.075 * (1.0 - 0.45 * u), sd * (0.009 + 0.017 * u), -0.0095 + 0.002 * u), sd * 0.6)
		# eyes, and a pair of whiskers
		b.group()
		b.paint(Color(0, 0, id), 2.0)
		var e: Vector3 = at.call(0.092, sd * 0.0122, 0.0046)
		var o: Vector3 = (at.call(0.092, sd * 0.02, 0.0062) as Vector3) - e
		b.blob(e, 5, 7, func(d: Vector3) -> Vector3: return d * 0.0037)
		b.group()
		b.paint(Color(0, 0, id), 3.0)
		b.blob(e + o.normalized() * 0.0021, 4, 6, func(d: Vector3) -> Vector3: return d * 0.0024)
		b.group()
		b.paint(Color(0, 0, id), 4.0)
		b.round_tube([at.call(0.014, sd * 0.005, -0.003), at.call(-0.004, sd * 0.0085, -0.0055), at.call(-0.008, sd * 0.013, -0.005)], Vector3.UP, 4, func(t: float) -> float: return 0.0011 * (1.0 - 0.7 * t))


# Where the two are, for both shaders: `way` is how far round the ring fish i's nose is, `leaping` the leap of the moment.
const MOVE := """
uniform float swim; uniform float nose0; uniform float nose1;
const float RING_R = 0.158;     // (R)
const float LONG = 0.178;       // (FISH)
const float HEART = 0.42;       // where on the fish it is carried, nose 0 to tail 1
const float EVERY = 9.0;        // one leap in every so many seconds, the two by turns
const float AIR = 1.35;         // how long a leap takes
const float SURGE = 2.0;        // how much farther round it carries the fish
const float HIGH = 0.108;       // how high it goes, and half of how far
const float REACH = 0.145;
float ease(float u) { u = clamp(u, 0.0, 1.0); return u * u * (3.0 - 2.0 * u); }
float leap_start(float n) { return n * EVERY + 1.0 + 5.0 * rnd(ivec3(int(n), 5, 9)); }
float way(float i, float t) {
	float n = floor(t / EVERY);
	float mine = abs(mod(n, 2.0) - i) < 0.5 ? 1.0 : 0.0;
	// (the leaps so far, and a quarter back or ahead, so that neither ever runs into the other's tail)
	float leaps = floor((n + 1.0 - i) * 0.5) + mine * ease((t - leap_start(n)) / AIR) + (i < 0.5 ? -0.25 : 0.25);
	return (i < 0.5 ? nose0 : nose1) + swim * t + 0.1 * sin(t * 0.9 + i * 2.6) + SURGE * leaps;
}
// x whose leap it is, y the seconds since it began (below 0: not yet), z where round the ring its top is
vec3 leaping(float t) {
	float n = floor(t / EVERY);
	float i = mod(n, 2.0);
	return vec3(i, t - leap_start(n), way(i, leap_start(n) + AIR * 0.5) - HEART * LONG / RING_R);
}
"""

const KOI := """
uniform vec3 orange; uniform vec3 red; uniform vec3 white; uniform vec3 ink;
// the leap's path: how high at x along it, and how steep (level water with an arch standing in it, its feet rounded)
vec2 path(float x, float high) {
	float p = high * (1.0 - x * x / (REACH * REACH));
	float q = sqrt(p * p + 0.0003);
	return vec2(0.5 * (p + q) - 0.5 * (sqrt(0.0003 + high * high) - high), -high * x / (REACH * REACH) * (1.0 + p / q)) * step(0.001, high);
}
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	float id = step(0.5, vc.b);
	// taken off the ring it was built on: s along it from its nose, out from the ring, up from the water; its normal the same way
	float at = atan(rp.z, rp.x);
	float s = (mod((id < 0.5 ? nose0 : nose1) - at + 1.0, TAU) - 1.0) * RING_R / LONG;
	vec3 ahead = vec3(-sin(at), 0.0, cos(at));
	vec3 side = vec3(cos(at), 0.0, sin(at));
	float outw = length(rp.xz) - RING_R;
	float up = rp.y - 0.028;
	vec3 n = vec3(dot(NORMAL, ahead), NORMAL.y, dot(NORMAL, side));
	vec3 leap = leaping(TIME);
	float mine = abs(leap.x - id) < 0.5 ? 1.0 : 0.0;
	float u = mine * clamp(leap.y / AIR, 0.0, 1.0);
	// the swim: a wave running down the body, wider toward the tail, and faster as it leaps
	float w = 0.0018 + 0.0112 * s * s;
	float q = s * 4.9 - TIME * 6.8 - 7.0 * ease(u) + id * 2.4;
	outw += w * sin(q);
	n.x += w * 27.0 * cos(q) * n.z;
	if (pt > 0.5 && pt < 1.5) { up += UV.y * 0.006 * sin(TIME * 3.1 + id * 2.0) * step(0.1, vc.r); }
	// carried along the ring; in a leap every bit of it follows the nose up over the arch and down again
	float x = way(id, TIME) * RING_R - HEART * LONG;
	float back = (HEART - s) * LONG;
	vec2 y = vec2(0.0025 * sin(TIME * 1.7 + id * 3.0), 0.0);
	if (mine > 0.5) {
		float high = HIGH * smoothstep(0.0, 0.34, u) * (1.0 - smoothstep(0.6, 1.0, u));
		float mid = leap.z * RING_R;
		float r = x - mid;
		for (int i = 0; i < 6; i++) {
			float m = path(r, high).y;
			m = path(r + back / 12.0 / sqrt(1.0 + m * m), high).y;
			r += back / 6.0 / sqrt(1.0 + m * m);
		}
		y += path(r, high);
		x = mid + r;
	} else {
		x += back;
	}
	float c = 1.0 / sqrt(1.0 + y.y * y.y);
	float sn = y.y * c;
	at = (x - up * sn) / RING_R;
	ahead = vec3(-sin(at), 0.0, cos(at));
	side = vec3(cos(at), 0.0, sin(at));
	VERTEX = side * (RING_R + outw) + vec3(0.0, 0.0215 + y.x + up * c, 0.0);   // (its back out, its belly in the water)
	NORMAL = normalize(ahead * (n.x * c - n.y * sn) + vec3(0.0, n.x * sn + n.y * c, 0.0) + side * n.z);
}
void fragment() {
	float s = UV2.x;
	float id = UV2.y;
	vec3 q = rp * vec3(26.0, 16.0, 26.0) + id * 17.0;
	float n = n3(q) * 0.75 + n3(q * 2.6) * 0.25;
	// patches with clean edges: orange on white, or white on orange
	float cut = id < 0.5 ? 0.5 : 0.36;
	float patch_ = smoothstep(cut - 0.025, cut + 0.025, n);
	float head = smoothstep(0.17, 0.13, s);
	patch_ = max(patch_, head * step(0.5, id));
	vec3 col = mix(white, mix(orange, red, 0.55 * n3(rp * 60.0)), patch_);
	float rough = 0.2;
	float glow = 0.1;
	if (pt < 0.5) {
		float up = sin(UV.x * TAU);
		col = mix(col, white, smoothstep(-0.25, -0.75, up));
		// scales: rows offset by half, each with a darker hem; none on the head
		vec2 g = vec2(s * 25.0, UV.x * 17.0);
		g.y += 0.5 * mod(floor(g.x), 2.0);
		vec2 f = fract(g) - vec2(0.1, 0.5);
		float far = clamp(1.5 - fwidth(g.x) * 2.0, 0.0, 1.0);
		float d = length(f * vec2(0.95, 1.05));
		float hem = smoothstep(0.42, 0.62, d) * smoothstep(0.17, 0.24, s) * far;
		col *= 1.0 - 0.2 * hem;
		NORMAL = relief(VERTEX, NORMAL, (0.6 - d) * 0.00045 * smoothstep(0.17, 0.24, s) * far);
		// the gill's edge
		col *= 1.0 - 0.45 * smoothstep(0.012, 0.0, abs(s - 0.185 + 0.03 * up * up)) * step(-0.6, up);
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		col = mix(col, vec3(0.8, 0.95, 1.0), rim * 0.35);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		col = mix(col, vec3(1.0), 0.45 * smoothstep(0.8, 0.95, rr.y));
	} else if (pt < 1.5) {
		// fins: rays running out, clearer toward the edge
		float ray = 0.5 + 0.5 * cos(UV.x * 50.0);
		ray = mix(0.5, ray, clamp(1.6 - fwidth(UV.x * 50.0) * 0.6, 0.0, 1.0));
		col = mix(col, white, 0.3 + 0.45 * UV.y);
		col *= 0.9 + 0.13 * ray;
		if (!FRONT_FACING) { col *= 0.9; }
		glow = 0.2;
	} else if (pt < 2.5) {
		col = vec3(0.95, 0.83, 0.45);
	} else if (pt < 3.5) {
		col = ink * 0.5;
		rough = 0.05;
	} else {
		col = mix(orange, white, 0.5);
	}
	ALBEDO = lin(col);
	ROUGHNESS = rough;
	SPECULAR = 0.55;
	EMISSION = lin(col) * glow;
}
"""

const WATER_CODE := """
uniform vec3 deep; uniform vec3 mid; uniform vec3 light;
varying vec3 wp;
varying flat vec2 ways;         // where the two noses are
varying flat vec4 gone;         // where the leaping one came out and went back in, and the seconds since each
varying flat float flying;      // how much of the leaping one is out of the water, + 2 for the second fish
const float FALL = 0.85;        // how fast what is thrown up comes down (a leap's own arch, near enough)
float wave(float ph, float t) { return sin(ph * 7.0 - t * 0.9) * 0.0016 + sin(ph * 12.0 - t * 1.3 + 1.0) * 0.0011 + sin(ph * 4.0 - t * 0.5) * 0.0014; }
// how far a ring of foam thrown up t seconds ago has run
float ran(float t) { return 0.012 + 0.2 * (1.0 - exp(-t * 1.1)); }
// how far `ph` round and `outw` from the ring's middle line is from the spot a
float off(float ph, float outw, float a) { return length(vec2((mod(ph - a + PI, TAU) - PI) * 0.158, outw)); }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	vec3 leap = leaping(TIME);
	ways = vec2(way(0.0, TIME), way(1.0, TIME));
	gone = vec4(leap.z - 0.112 / RING_R, leap.y - 0.24 * AIR, leap.z + 0.158 / RING_R, leap.y - 0.66 * AIR);
	flying = smoothstep(0.25, 0.5, leap.y / AIR) * (1.0 - smoothstep(0.7, 0.95, leap.y / AIR)) + 2.0 * leap.x;
	if (pt < 0.5) {
		float ph = atan(rp.z, rp.x);
		vec3 mid_ = vec3(cos(ph), 0.0, sin(ph)) * 0.158;      // (R)
		vec3 n = normalize(rp - mid_);
		float h = wave(ph, TIME) + wave(ph * 2.0 + 2.0, TIME) * 0.5 * n.y;
		// a leap's ring runs away both ways as a swell
		for (int i = 0; i < 2; i++) {
			float t = i == 0 ? gone.y : gone.w;
			float d = off(ph, 0.0, i == 0 ? gone.x : gone.z) - ran(t);
			h += step(0.0, t) * (i == 0 ? 0.0035 : 0.007) * exp(-d * d * 3500.0 - t * 1.6) * (0.4 + 0.6 * max(n.y, 0.0));
		}
		VERTEX += n * h;
	} else if (pt < 1.5) {
		VERTEX.y += 0.007 * sin(TIME * 0.9 + vc.r * TAU);
		spin(VERTEX, NORMAL, TIME * 0.09);
	} else {
		bool in_ = pt > 2.5;
		float a = in_ ? gone.z : gone.x;
		float t = in_ ? gone.w : gone.y;
		if (pt < 3.5) {
			// the drops: each its own way up and out, and down into the water again
			t -= 0.12 * vc.b;
			float v = mix(0.16, in_ ? 0.4 : 0.26, vc.g);
			float y = v * t - 0.5 * FALL * t * t;
			vec2 go_ = vec2(cos(vc.r * TAU) + (in_ ? 0.3 : 0.5), sin(vc.r * TAU) * 0.55) * mix(0.11, 0.05, vc.b) * t;
			float size = smoothstep(0.0, 0.05, t) * smoothstep(-0.004, 0.006, y) * step(t, 1.4);
			float at = a + go_.x / RING_R;
			float fast = (v - FALL * t) * 3.0;      // (drawn out along its way while it is quick)
			VERTEX = vec3(cos(at), 0.0, sin(at)) * (RING_R + go_.y) + vec3(0.0, 0.02 + y, 0.0) + rp * size * vec3(1.0, 1.0 + min(fast * fast, 1.2), 1.0);
		} else {
			// the crown: up and out, then sinking back, its rim in points
			float k = clamp(t / 0.62, 0.0, 1.0);
			float th = UV.x * TAU;
			float tall = 0.058 * sin(PI * pow(k, 0.7)) * (0.62 + 0.38 * cos(th * 9.0 + 0.8 * sin(th * 2.0)));
			float wide = (0.012 + 0.03 * sqrt(k)) * (0.78 + 0.5 * UV.y * UV.y * k);
			vec3 o = vec3(cos(th), 0.0, sin(th));
			float at = a + o.x * wide / RING_R;
			vec3 side = vec3(cos(at), 0.0, sin(at));
			VERTEX = (side * (RING_R + o.z * wide * 0.62) + vec3(0.0, 0.012 + UV.y * tall, 0.0)) * (t > 0.0 && t < 0.62 ? 1.0 : 0.0);
			NORMAL = normalize(vec3(-sin(at), 0.0, cos(at)) * o.x + side * o.z + vec3(0.0, 0.35, 0.0));
		}
	}
	wp = VERTEX;
}
void fragment() {
	if (!FRONT_FACING && pt < 3.5) { discard; }
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 smooth_ = NORMAL;
	// the current: its pattern turned with the flow, two layers at two speeds, both well behind the fish
	vec3 p1 = rp; vec3 p2 = rp; vec3 z = vec3(0.0);
	spin(p1, z, -TIME * 0.1);
	spin(p2, z, -TIME * 0.16 + 1.0);
	vec3 st = vec3(1.0, 1.7, 1.0);
	float n1 = 1.0 - abs(2.0 * n3(p1 * 58.0 * st + vec3(0.0, TIME * 0.2, 0.0)) - 1.0);
	float n2 = 1.0 - abs(2.0 * n3(p2 * 96.0 * st - vec3(0.0, TIME * 0.17, 0.0)) - 1.0);
	float net = pow(clamp(n1, 0.0, 1.0), 5.0) * 0.75 + pow(clamp(n2, 0.0, 1.0), 6.0) * 0.6;
	float ruffle = net * 0.0009 + n3(p2 * 70.0) * 0.0012;
	vec3 bumped = relief(VERTEX, NORMAL, ruffle);
	vec3 c;
	float a;
	if (pt > 3.5) {
		c = mix(light, vec3(1.0), 0.3 + 0.7 * smoothstep(0.35, 0.9, UV.y + 0.25 * net));
		a = mix(0.5, 0.95, smoothstep(0.2, 0.9, UV.y)) * smoothstep(0.62, 0.42, gone.w);
	} else if (pt > 0.5) {
		c = mix(light, mid, face * (pt < 1.5 ? 0.6 : 0.25));
		a = 0.88;
	} else {
		float body = n3(p1 * 26.0);
		c = mix(deep, mid, 0.3 + 0.55 * body + 0.25 * (1.0 - face));
		c = mix(c, light, clamp(net * 0.75, 0.0, 0.9));
		// foam where each fish breaks the surface, and trailing off behind it; none while it is in the air
		float ph = atan(rp.z, rp.x);
		float w = 0.0;
		for (int i = 0; i < 2; i++) {
			float d = mod((i == 0 ? ways.x : ways.y) - ph + 0.35, TAU) - 0.35;
			float up = abs(flying - 2.0 * float(i) - 0.5) <= 0.5 ? flying - 2.0 * float(i) : 0.0;
			w = max(w, smoothstep(-0.13, 0.0, d) * smoothstep(1.75, 0.5, d) * (1.0 - up));
		}
		float top = smoothstep(0.0, 0.014, rp.y);
		float grain = n3(p2 * 190.0) * 0.6 + n3(p1 * 90.0) * 0.4;
		float froth = w * top * smoothstep(0.52, 0.72, grain + 0.12 * w);
		// where one came out and where it fell in: a ring of foam running off both ways, and churned water in the middle
		for (int i = 0; i < 2; i++) {
			float t = i == 0 ? gone.y : gone.w;
			float d = off(ph, length(rp.xz) - 0.158, i == 0 ? gone.x : gone.z);
			float k = step(0.0, t) * (i == 0 ? 0.7 : 1.0) * smoothstep(-0.004, 0.012, rp.y);
			float ring = smoothstep(0.02, 0.007, abs(d - ran(t))) * exp(-t * 0.9);
			float churn = smoothstep(0.085, 0.02, d) * exp(-t * 0.8) * smoothstep(0.0, 0.12, t);
			froth = max(froth, k * max(ring * smoothstep(0.1, 0.4, grain + 0.3 * ring), churn * smoothstep(0.36, 0.52, grain + 0.3 * churn)));
		}
		froth = clamp(froth, 0.0, 1.0);
		c = mix(c, vec3(0.97, 1.0, 1.0), froth * 0.9);
		float f = pow(1.0 - face, 3.0);
		c = mix(c, light, f * 0.75);
		NORMAL = bumped;
		a = clamp(0.7 + 0.25 * f + 0.3 * net + 0.3 * froth, 0.0, 0.97);
	}
	// (the sky in it is taken off the smoother water: off the finest ripples it came out in little squares)
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, normalize(mix(smooth_, NORMAL, 0.35)));
	c = mix(c, vec3(1.0), 0.6 * smoothstep(0.84, 0.96, rr.y));
	ALBEDO = lin(c);
	ALPHA = a;
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	EMISSION = lin(c) * (pt > 3.5 ? 0.6 : 0.26);
}
"""
