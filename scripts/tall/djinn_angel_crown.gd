# The Blessed Djinn's crown (djinn_angel.gd's CROWN "welded_halo"): a halo still being welded. Two rings of steel side by side, the outer
# one made of seven long curved plates laid over one another's ends; in the groove between them runs the weld. One blue-white point of the
# arc crawls round it, and behind it the fresh bead cools from white through orange to dark, and leaves the steel beside it straw, bronze
# and violet. A few sparks drop off the point. It is all worked out from the clock in the shaders: nothing here runs code.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/djinn_angel_mat.gd")

const R := 0.158               # the weld's radius
const CRAWL := 0.34            # how fast the point goes round (radians a second: 18 seconds a lap)
const ARCS := 7

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("WeldedHalo", hull, 0.088, -0.22)
	h[0].set_meta("card_lift", 0.9)   # (its Wardrobe card seen from higher up, or the ring is a thin line: outfit_thumbs.gd card_lift)
	var m := materials()
	C.put(h[1], "Steel", _mesh("steel"), m[0])
	var s := C.put(h[1], "Sparks", _mesh("sparks"), m[1])
	s.extra_cull_margin = 0.3
	var g := C.put(h[1], "Glow", _mesh("glow"), m[2])
	g.extra_cull_margin = 0.3
	return h[0]


static func materials() -> Array:
	var soft := "unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled"
	var out := [C.mat("welded_halo", Mat.COMMON.replace("varying vec3 rp;", "").replace("varying vec4 vc;", "").replace("varying float part;", "")
					.replace("vec3 metal(", "vec3 dj_metal(").replace("vec3 mirror(", "vec3 dj_mirror(") + STEEL, {"crawl": CRAWL}),
			C.mat("welded_halo_sparks", SPARKS, {"crawl": CRAWL}, soft),
			C.mat("welded_halo_glow", C.GLOW.replace("uniform vec3 tint;", "uniform float crawl; uniform vec3 tint;")
					.replace("mat3 inv =", "vec3 none = vec3(0.0); spin(VERTEX, none, TIME * crawl);\n\tmat3 inv ="),
					{"tint": "#4c9dff", "core": "#f2faff", "breathe": 0.12, "crawl": CRAWL}, soft)]
	for i in 2:
		(out[i + 1] as ShaderMaterial).render_priority = i + 1
	return out


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"steel":
				_steel(b)
			"sparks":
				for i in 12:
					b.group()
					b.paint(Color(K.hash1(i + 0.3), K.hash1(i + 7.7), i / 12.0), 0.0)
					var v := []
					for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
						v.append(b.add(Vector3(R, 0.004, 0), c))
					b.idx.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])
			"glow":
				C.glow(b, Vector3(R, 0.012, 0), 0.085, 0.0, 1.0)
				C.glow(b, Vector3(R, 0.012, 0), 0.03, 0.3, 1.0)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# COLOR.r how far from the weld (0 at it .. 1), .g the piece's own number; part 0 steel, 1 the weld (UV2.x metres along)
static func _steel(b) -> void:
	# ---- the inner ring: a bar with a flat top
	var rows := []
	var cols := []
	for q: Array in [[-0.0035, 0.0045, 0.0], [-0.0055, 0.0062, 0.15], [-0.0125, 0.0066, 0.5], [-0.0155, 0.004, 0.7], [-0.016, -0.003, 0.85], [-0.0125, -0.0066, 1.0], [-0.0055, -0.0062, 0.4], [-0.0035, -0.0045, 0.0]]:
		var row := []
		var cr := []
		for j in 43:
			var a := TAU * (j % 42) / 42.0
			row.append(C.radial(a) * (R + float(q[0])) + Vector3(0, q[1], 0))
			cr.append(Color(q[2], 0.35, 0))
		rows.append(row)
		cols.append(cr)
	b.paint(Color.WHITE, 0.0)
	b.group()
	Q.sheet(b, rows, [], [], cols, Vector3(1, 0, 0))      # (the middle of its grid is its inner side, at his right)
	# ---- the outer plates: thin at the tail, wide in the middle, each one's point lifted over the next one's tail
	var span := TAU / ARCS * 1.3
	for i in ARCS:
		var a0 := TAU * i / ARCS
		rows = []
		cols = []
		var n := 11
		var prof := [[0.0, 0.0045, 0.0], [0.06, 0.0066, 0.08], [0.55, 0.0078, 0.5], [0.94, 0.0045, 0.9], [1.0, 0.0, 1.0], [0.94, -0.0042, 0.9], [0.06, -0.0064, 0.1], [0.0, -0.0045, 0.0]]
		for q: Array in prof:
			var row := []
			var cr := []
			for j in n:
				var t := j / (n - 1.0)
				var a := a0 + span * t
				var w := 0.003 + 0.041 * pow(maxf(sin(PI * pow(t, 0.72)), 0.0), 0.85) * (1.0 - 0.25 * t)
				var flare := 0.016 * smoothstep(0.72, 1.0, t)
				var up := 0.0078 * smoothstep(0.66, 0.84, t) + 0.55 * w * float(q[0]) * float(q[0]) + 0.02 * smoothstep(0.62, 1.0, t) * (0.3 + 0.7 * float(q[0]))      # (dished, its point lifting like a flame)
				var thin := 1.0 - 0.45 * smoothstep(0.7, 1.0, t)
				row.append(C.radial(a) * (R + 0.0035 + flare + w * float(q[0])) + Vector3(0, float(q[1]) * thin + up - 0.0015, 0))
				cr.append(Color(clampf(float(q[2]) * w / 0.041, 0.0, 1.0), K.hash1(i + 2.2), 0))
			rows.append(row)
			cols.append(cr)
		b.group()
		Q.sheet(b, rows, [], [], cols, C.radial(a0 + span * 0.5))
		# (a small tack weld at each overlap)
		b.paint(Color(0, K.hash1(i + 4.0), 0), 2.0)
		var at := a0 + span * 0.86
		b.group()
		b.blob(C.radial(at) * (R + 0.022) + Vector3(0, 0.0125, 0), 4, 7, func(d: Vector3) -> Vector3: return d * Vector3(0.0062, 0.004, 0.0062))
		b.paint(Color.WHITE, 0.0)
	# ---- the weld in the groove
	for s: float in [1.0]:
		rows = []
		var uvs := []
		var uv2s := []
		for k in 5:
			var q := k / 2.0 - 1.0
			var row := []
			var ur := []
			var u2 := []
			for j in 65:
				var a := TAU * (j % 64) / 64.0
				row.append(C.radial(a) * (R + q * 0.0074) + Vector3(0, s * (0.0035 + 0.0072 * sqrt(maxf(1.0 - q * q, 0.0))), 0))
				ur.append(Vector2(q, 0))
				u2.append(Vector2(TAU * R * j / 64.0, s))
			rows.append(row)
			uvs.append(ur)
			uv2s.append(u2)
		b.paint(Color(0, 0.5, 0), 1.0)
		b.group()
		Q.sheet(b, rows, uvs, uv2s, [], Vector3(0, s, 0))


const STEEL := """
uniform float crawl;
void fragment() {
	vec3 n = normalize(NORMAL);
	float ang = atan(rp.z, rp.x);
	// how far round behind the point this is (0 just welded .. 1 about to be again)
	float gone = fract((TIME * crawl - ang) / 6.2831853);
	float ahead = exp(-(1.0 - gone) * 60.0);
	float heat = max(exp(-gone * 7.5), ahead * 0.9);
	vec3 emit = vec3(0.0);
	vec3 c;
	float bead = step(0.5, pt) * step(pt, 1.5);
	vec2 k = coins(UV2.x, UV.x, 0.0092);
	float ham = vn(rp * 260.0);
	n = bump(n, VERTEX, mix(ham * 0.0007, k.x * 0.0026, bead));
	vec3 r = dj_mirror(INV_VIEW_MATRIX, VIEW, n);
	if (pt > 0.5) {
		c = dj_metal(vec3(0.5, 0.31, 0.11), vec3(0.88, 0.63, 0.26), vec3(1.0, 0.92, 0.66), r);
		c = mix(c, temper(0.3 + 0.6 * vn(vec3(UV2.x * 30.0, UV2.y, 3.0))).rgb, 0.3) * (1.0 - 0.5 * k.y * bead);
		emit = hot(clamp(heat * 1.02 - 0.09 * k.y, 0.0, 1.0)) * (pt > 1.5 ? 0.35 : 1.0) * smoothstep(0.03, 0.12, heat);
	} else {
		c = dj_metal(vec3(0.5, 0.47, 0.45), vec3(0.78, 0.75, 0.71), vec3(1.0, 0.99, 0.96), r) * (0.93 + 0.1 * ham);
		float d = vc.r + 0.16 * (vn(rp * 46.0) - 0.5);
		vec4 tp = temper(1.0 - clamp(d / (0.5 + 0.2 * vc.g), 0.0, 1.0));
		c = mix(c, tp.rgb * (0.4 + 0.75 * dot(c, vec3(0.333))), tp.a * 0.85);
		// (its outer edge straw and bronze again, the lip ground bright)
		vec4 te = temper(smoothstep(0.55, 0.97, vc.r + 0.1 * (vn(rp * 60.0) - 0.5)) * 0.8);
		c = mix(c, te.rgb * (0.4 + 0.75 * dot(c, vec3(0.333))), te.a * 0.8 * step(0.001, vc.g));
		c = mix(c, vec3(1.0, 0.95, 0.84), smoothstep(0.96, 1.0, vc.r) * 0.6);
		emit = hot(clamp(heat * (1.0 - vc.r * 2.4) * 0.72, 0.0, 1.0)) * 0.8 * smoothstep(0.05, 0.2, heat);
	}
	NORMAL = n;
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = 0.42;
	SPECULAR = 0.4;
	METALLIC = 0.15;
	// (it gives a little light of its own all round, or from below it is only a dark ring)
	EMISSION = emit + L(clamp(c, 0.0, 1.0)) * 0.17;
}
"""

# Each spark leaves the point where it was then, hops up and out, and falls.
const SPARKS := """
uniform float crawl;
varying float age;
void vertex() {
	rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb;
	float life = 0.75 + 0.5 * vc.r;
	float t = TIME / life + vc.b;
	float cy = floor(t);
	age = fract(t);
	float r1 = rnd(ivec3(int(cy) + 4096, int(vc.b * 12.0 + 0.5), 1));
	float r2 = rnd(ivec3(int(cy) + 4096, int(vc.b * 12.0 + 0.5), 2));
	float born = (TIME - age * life) * crawl;
	vec3 p = vec3(cos(born) * rp.x, rp.y, sin(born) * rp.x);
	float way = born + (r1 - 0.5) * 4.0;
	float s = age * life;
	vec3 vel = vec3(cos(way) * 0.11, 0.12 + 0.16 * r2, sin(way) * 0.11);
	p += vel * s - vec3(0.0, 0.42 * s * s, 0.0);
	float size = 0.0078 * (1.0 - 0.5 * age);
	mat3 inv = inverse(mat3(MODEL_MATRIX));
	vec3 right = normalize(inv * INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(inv * INV_VIEW_MATRIX[1].xyz);
	VERTEX = p + (right * (UV.x - 0.5) + up * (UV.y - 0.5)) * 2.0 * size;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.5, 0.2, d);
	vec3 c = mix(vec3(2.0, 1.7, 1.2), vec3(1.7, 0.5, 0.06), smoothstep(0.1, 0.8, age));
	ALBEDO = c;
	ALPHA = clamp(core + 0.35 * pow(max(1.0 - d, 0.0), 2.0), 0.0, 1.0) * smoothstep(0.0, 0.08, age) * smoothstep(1.0, 0.7, age);
}
"""
