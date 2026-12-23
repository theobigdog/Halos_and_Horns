# Koi in water: a ring of clear blue water running round and round with light rippling in it, two koi swimming after each
# other through it with their backs out (one white with orange patches, one orange with white), foam where they
# break the surface, and a few drops hanging in the air beside them.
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
const SWIM := 0.2              # how fast they go round (radians a second): the shaders' too

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("KoiHalo", hull, 0.086, -0.24)
	C.put(h[1], "Fish", _mesh("fish"), C.mat("koi", KOI, {"orange": "#f4661b", "red": "#d8350f", "white": "#fbf4ea", "ink": "#1c1a22", "swim": SWIM}, "diffuse_burley, cull_disabled"))
	C.put(h[1], "Water", _mesh("water"), C.mat("koi_water", WATER_CODE, {"deep": "#0a4f9e", "mid": "#2aa3e4", "light": "#c8f5ff", "swim": SWIM,
			"nose0": NOSES[0], "nose1": NOSES[1]}, "blend_mix, depth_draw_always, cull_back, diffuse_burley"))
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "water":
			C.torus(b, R, WATER, 88, 12, Color.WHITE, 0.0, 0.86)
			for i in 11:
				var a := TAU * (i + 0.6 * K.hash1(i * 2.3)) / 11.0
				var g := lerpf(0.0026, 0.0052, K.hash1(i * 4.7))
				var p := C.radial(a) * (R + lerpf(-0.045, 0.05, K.hash1(i * 7.9))) + Vector3(0, lerpf(0.012, 0.062, K.hash1(i * 9.1)), 0)
				b.group()
				b.paint(Color(K.hash1(i * 5.5), 0, 0), 1.0)
				b.blob(p, 5, 7, func(d: Vector3) -> Vector3: return d * g * Vector3(1, 1.12, 1))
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


const KOI := """
uniform vec3 orange; uniform vec3 red; uniform vec3 white; uniform vec3 ink; uniform float swim;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	// the swim: a slow wave going down the body, wider toward the tail
	float s = UV2.x;
	float w = 0.0012 + 0.0105 * s * s;
	vec2 o = normalize(rp.xz);
	VERTEX.xz += o * w * sin(s * 4.6 - TIME * 2.0 + UV2.y * 2.4);
	NORMAL.xz += vec2(-o.y, o.x) * w * 22.0 * cos(s * 4.6 - TIME * 2.0 + UV2.y * 2.4) * -1.0;
	VERTEX.y += 0.0028 * sin(TIME * 0.7 + UV2.y * 3.0);
	float flap = COLOR.r;
	if (pt > 0.5 && pt < 1.5) { VERTEX.y += UV.y * 0.005 * sin(TIME * 1.3 + UV2.y * 2.0) * step(0.1, flap); }
	spin(VERTEX, NORMAL, TIME * swim);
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
uniform vec3 deep; uniform vec3 mid; uniform vec3 light; uniform float swim; uniform float nose0; uniform float nose1;
varying vec3 wp;
float wave(float ph, float t) { return sin(ph * 7.0 - t * 0.9) * 0.0016 + sin(ph * 12.0 - t * 1.3 + 1.0) * 0.0011 + sin(ph * 4.0 - t * 0.5) * 0.0014; }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	if (pt < 0.5) {
		float ph = atan(rp.z, rp.x);
		vec3 mid_ = vec3(cos(ph), 0.0, sin(ph)) * 0.158;      // (R)
		VERTEX += normalize(rp - mid_) * (wave(ph, TIME) + wave(ph * 2.0 + 2.0, TIME) * 0.5 * normalize(rp - mid_).y);
	} else {
		VERTEX.y += 0.007 * sin(TIME * 0.9 + vc.r * TAU);
		spin(VERTEX, NORMAL, TIME * 0.09);
	}
	wp = VERTEX;
}
void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c;
	float a;
	if (pt > 0.5) {
		c = mix(light, mid, face * 0.6);
		a = 0.88;
	} else {
		// the current: its pattern turned with the flow, two layers at two speeds
		vec3 p1 = rp; vec3 p2 = rp; vec3 z = vec3(0.0);
		spin(p1, z, -TIME * 0.24);
		spin(p2, z, -TIME * 0.38 + 1.0);
		vec3 st = vec3(1.0, 1.7, 1.0);
		float n1 = 1.0 - abs(2.0 * n3(p1 * 58.0 * st + vec3(0.0, TIME * 0.12, 0.0)) - 1.0);
		float n2 = 1.0 - abs(2.0 * n3(p2 * 96.0 * st - vec3(0.0, TIME * 0.1, 0.0)) - 1.0);
		float net = pow(n1, 5.0) * 0.75 + pow(n2, 6.0) * 0.6;
		float body = n3(p1 * 26.0);
		c = mix(deep, mid, 0.3 + 0.55 * body + 0.25 * (1.0 - face));
		c = mix(c, light, clamp(net * 0.75, 0.0, 0.9));
		// foam where each fish breaks the surface, and trailing off behind it
		float ph = atan(rp.z, rp.x) - TIME * swim;
		float w = 0.0;
		for (int i = 0; i < 2; i++) {
			float d = mod(nose0 * float(1 - i) + nose1 * float(i) - ph + 0.35, TAU) - 0.35;
			w = max(w, smoothstep(-0.13, 0.0, d) * smoothstep(1.75, 0.5, d));
		}
		float top = smoothstep(0.0, 0.014, rp.y);
		float froth = smoothstep(0.52, 0.72, n3(p2 * 190.0) * 0.6 + n3(p1 * 90.0) * 0.4 + 0.12 * w);
		c = mix(c, vec3(0.97, 1.0, 1.0), w * top * froth * 0.9);
		float f = pow(1.0 - face, 3.0);
		c = mix(c, light, f * 0.75);
		NORMAL = relief(VERTEX, NORMAL, net * 0.0009 + n3(p2 * 70.0) * 0.0012);
		a = clamp(0.7 + 0.25 * f + 0.3 * net + 0.3 * w * top * froth, 0.0, 0.97);
	}
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	c = mix(c, vec3(1.0), 0.6 * smoothstep(0.84, 0.96, rr.y));
	ALBEDO = lin(c);
	ALPHA = a;
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	EMISSION = lin(c) * 0.26;
}
"""
