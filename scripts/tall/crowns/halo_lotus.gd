# Lotus: an open lotus flower as a halo. Three tiers of cupped, pointed petals, white at the heart and pink at the tips, the
# outer ones almost flat with a thin gold rim, the inner ones standing; they grow out of a glowing gold ring thick with small
# gold stamens. Its middle is open. The tiers open and close a few degrees, one after another.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_lotus"
const CROWN_LABEL := "Lotus"

const R := 0.097               # the gold ring; every petal's root lies inside it
# the tiers, outer first: [petals, how far round the first one stands (in petals), length, half-width, how steep in degrees]
const TIERS := [[12, 0.0, 0.1, 0.0365, 7.0], [12, 0.5, 0.09, 0.033, 31.0], [10, 0.2, 0.069, 0.0265, 61.0]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("LotusHalo", hull, 0.078, -0.17)
	C.put(h[1], "Petals", _mesh("petals"), C.mat("lotus", OPEN + PETAL, {"white": "#f6ebe1", "blush": "#f6b9c6", "pink": "#ec6f97", "deep": "#c23a72",
			"warm": "#ffc867"}, "diffuse_burley, cull_disabled")).extra_cull_margin = 0.02
	C.put(h[1], "Heart", _mesh("heart"), C.mat("lotus_heart", HEART, {"fire": "#ffb43c", "tip": "#fff0b8"}))
	C.put(h[1], "Glow", _mesh("glow"), C.glow_mat("lotus_glow", "#ffac3a", "#ffe9a8", 0.2)).extra_cull_margin = 0.05
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"petals":
				for tier in TIERS.size():
					for i in int(TIERS[tier][0]):
						_petal(b, tier, i)
			"heart":
				_heart(b)
			"glow":
				for i in 14:
					C.glow(b, C.radial(TAU * i / 14.0) * R + Vector3(0, 0.016, 0), 0.046, fposmod(i * 0.38, 1.0), 0.2)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# How wide a petal is at u of its length: broad past its middle, drawn out to a point. (PETAL's shader has the same sum.)
static func _wide(u: float) -> float:
	if u < 0.56:
		return 0.36 + 0.64 * sin(PI * 0.5 * u / 0.56)
	return 1.0 - pow((u - 0.56) / 0.44, 1.75)


static func _petal(b, tier: int, i: int) -> void:
	var s: Array = TIERS[tier]
	var id := tier * 13 + i
	var h1 := K.hash1(id * 3.17 + 1.0)
	var h2 := K.hash1(id * 5.91 + 4.0)
	var h3 := K.hash1(id * 8.33 + 2.0)
	var a: float = TAU * (i + float(s[1]) + 0.12 * (h1 - 0.5)) / int(s[0])
	var o := C.radial(a)
	var t := C.around(a)
	var up := Vector3(0, 1, 0)
	var len: float = float(s[2]) * lerpf(0.94, 1.06, h2)
	var wd: float = float(s[3]) * lerpf(0.95, 1.05, h3)
	var e := deg_to_rad(float(s[4]) + 7.0 * (h3 - 0.5))
	var d := o * cos(e) + up * sin(e)
	var n := up * cos(e) - o * sin(e)
	# each lies with one edge a little under its neighbor's
	var side := (t * cos(0.13) + n * sin(0.13)).normalized()
	n = d.cross(side) * signf(d.cross(side).dot(n))
	var root := o * R + up * 0.0035 * (tier - 1)
	var v0: int = b.v.size()
	C.sheet(b, 10, 6, func(u0: float, v: float) -> Vector3:
		var u := 1.0 - pow(1.0 - u0, 1.35)
		var x := (v - 0.5) * 2.0
		var w := wd * _wide(u)
		# a belly along it, its edges raised, the point turned out again; the rim wavers a little
		var bow := len * (-0.15 * sin(PI * pow(u, 0.85)) + 0.05 * u * u - 0.05 * pow(u, 8.0))
		var cup := 0.42 * w * x * x * (1.0 - 0.35 * u) + 0.0012 * sin(u * 9.0 + h1 * 20.0 + x * 2.0) * absf(x)
		return root + d * len * u + side * x * w * (1.0 - 0.1 * x * x) + t * (h2 - 0.5) * 0.012 * u * u + n * (bow + cup),
			Color(h1, h2, tier / 2.0), float(tier))
	for q in range(v0, b.v.size()):
		b.uv2[q] = Vector2(a, wd)


static func _heart(b) -> void:
	C.torus(b, R, 0.0068, 72, 8, Color.WHITE, 0.0, 0.95)
	# the stamens: two rows, leaning in and leaning out, each with its anther at the end
	for i in 60:
		var h1 := K.hash1(i * 4.7 + 1.0)
		var h2 := K.hash1(i * 2.9 + 6.0)
		var a := TAU * (i + 0.5 * (h1 - 0.5)) / 60.0
		var inner := i % 2 == 0
		var o := C.radial(a)
		var lean := o * (-0.5 if inner else 0.24) + C.around(a) * (h2 - 0.5) * 0.7
		var up := Vector3(0, 1, 0)
		var p := o * (R + (-0.0036 if inner else 0.0014)) + up * 0.0045
		var l := lerpf(0.0165, 0.0255, h1)
		var q := p + (up + lean * 0.45).normalized() * l * 0.55
		var tip := q + (up + lean * 1.25).normalized() * l * 0.5
		b.group()
		b.paint(Color(h2, 0, 0), 1.0)
		b.round_tube([p, q, tip], o, 3, func(_u: float) -> float: return 0.0012, false)
		b.group()
		b.paint(Color(h2, 0, 0), 2.0)
		var ax := (up + lean * 1.6).normalized()
		b.blob(tip + ax * 0.0016, 4, 5, func(e: Vector3) -> Vector3: return (e - ax * e.dot(ax)) * 0.0025 + ax * e.dot(ax) * 0.0046)


# How the flower opens: each petal turns about its own root, the inner tiers a little farther and later.
const OPEN := """
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	vec3 o = vec3(cos(UV2.x), 0.0, sin(UV2.x));
	vec3 root = o * 0.097 + vec3(0.0, 0.0035 * (pt - 1.0), 0.0);
	float g = (0.05 + 0.022 * pt) * sin(TIME * 0.5 - pt * 0.55) + 0.012 * sin(TIME * 0.83 + vc.r * TAU);
	vec3 q = rp - root;
	float c = cos(g);
	float s = sin(g);
	float r = dot(q, o);
	VERTEX = root + q + o * (r * c - q.y * s - r) + vec3(0.0, r * s + q.y * c - q.y, 0.0);
	float nr = dot(NORMAL, o);
	NORMAL += o * (nr * c - NORMAL.y * s - nr) + vec3(0.0, nr * s + NORMAL.y * c - NORMAL.y, 0.0);
}
"""

const PETAL := """
uniform vec3 white; uniform vec3 blush; uniform vec3 pink; uniform vec3 deep; uniform vec3 warm;
void fragment() {
	float u = 1.0 - pow(1.0 - clamp(UV.y, 0.0, 1.0), 1.35);
	float x = (UV.x - 0.5) * 2.0;
	float wide = u < 0.56 ? 0.36 + 0.64 * sin(PI * 0.5 * u / 0.56) : 1.0 - pow(max((u - 0.56) / 0.44, 0.0), 1.75);
	float edge = (1.0 - abs(x)) * wide * UV2.y;                  // how far in from the petal's edge, in meters
	float face = abs(dot(normalize(NORMAL), VIEW));
	float cloud = n3(vec3(x * 2.5, u * 3.0, vc.r * 40.0));
	// white at the heart, pink toward the tip and a little up the edges
	float k = u + 0.16 * abs(x) * smoothstep(0.2, 0.7, u) + 0.22 * (cloud - 0.5) + 0.1 * (vc.g - 0.5) - 0.04 * pt;
	vec3 c = mix(white, blush, smoothstep(0.3, 0.68, k));
	c = mix(c, pink, smoothstep(0.58, 1.0, k));
	c = mix(c, deep, 0.6 * smoothstep(0.92, 1.14, k));
	if (!FRONT_FACING) { c = mix(c, pink, 0.2 + 0.18 * u); }
	// veins: they leave the root side by side, spread with the petal and meet again at its point
	float w = abs(x) * 7.0 + 0.16 * sin(u * 11.0 + vc.r * 30.0) * abs(x);
	float fw = fwidth(x) * 7.0;
	float far = clamp(1.5 - fw * 2.2, 0.0, 1.0);
	float vein = smoothstep(0.1 + fw, 0.02, abs(fract(w + 0.5) - 0.5)) * far;
	vein = max(vein, 0.5 * smoothstep(0.07 + fw, 0.01, abs(fract(w) - 0.5)) * clamp(1.4 - fw * 5.0, 0.0, 1.0));
	float twig = n3(vec3(x * 15.0, u * 46.0 - abs(x) * 16.0, vc.g * 50.0));
	float fine = n3(vec3(x * 46.0, u * 7.0, vc.r * 60.0));
	float calm = clamp(1.6 - fw * 2.6, 0.0, 1.0);
	vec3 line = mix(mix(blush, warm, 0.45) * 0.86, deep, smoothstep(0.3, 0.85, k));
	c = mix(c, line, vein * (FRONT_FACING ? 0.6 : 0.5) * smoothstep(0.0, 0.12, u));
	c = mix(c, line, 0.22 * smoothstep(0.62, 0.8, twig) * calm * (1.0 - vein));
	c *= 0.96 + 0.07 * mix(0.5, fine, calm);
	NORMAL = relief(VERTEX, NORMAL, ((FRONT_FACING ? -0.00012 : 0.00016) * vein + 0.00006 * fine + 0.00005 * twig) * calm);
	// light from the heart comes up through the petals, and any light behind them shows
	float near_ = exp(-u * (3.6 - 0.7 * pt));
	vec3 lit = lin(mix(c, warm, 0.6 * near_)) * (0.12 + 0.24 * near_ + 0.08 * (1.0 - face));
	BACKLIGHT = lin(mix(c, blush, 0.4)) * 0.38;
	ROUGHNESS = 0.52;
	SPECULAR = 0.35;
	c *= mix(0.82, 1.0, smoothstep(0.0, 0.2, u));
	if (pt < 0.5) {
		// the outer tier's gold rim
		float px = fwidth(UV.y) * 0.05;
		float rim = smoothstep(0.0016 + px, 0.0012 - px * 0.5, edge);
		vec3 g = mix(gilt(mirror(INV_VIEW_MATRIX, VIEW, NORMAL)), vec3(0.93, 0.69, 0.27), 0.5);
		c = mix(c, g, rim);
		lit = mix(lit, lin(g) * 0.22, rim);
		METALLIC = 0.3 * rim;
		ROUGHNESS = mix(ROUGHNESS, 0.32, rim);
		BACKLIGHT *= 1.0 - rim;
	}
	ALBEDO = lin(c);
	EMISSION = lit;
}
"""

const HEART := """
uniform vec3 fire; uniform vec3 tip;
void fragment() {
	float breathe = 0.86 + 0.14 * sin(TIME * 0.6 + rp.x * 9.0);
	if (pt < 0.5) {
		// fluted all the way round
		float far = clamp(1.5 - fwidth(UV.x) * 110.0 * 1.6, 0.0, 1.0);
		float flute = 0.5 + 0.5 * sin(UV.x * TAU * 110.0);
		NORMAL = relief(VERTEX, NORMAL, sqrt(flute) * 0.0005 * far);
		vec3 c = gilt(mirror(INV_VIEW_MATRIX, VIEW, NORMAL));
		c *= mix(1.0, 0.7 + 0.36 * smoothstep(0.0, 0.5, flute), far);
		ALBEDO = lin(c);
		METALLIC = 0.3;
		ROUGHNESS = 0.32;
		EMISSION = lin(mix(c, fire, 0.55)) * 0.55 * breathe;
	} else {
		float up = clamp((rp.y - 0.004) / 0.02, 0.0, 1.0);
		vec3 c = mix(vec3(0.86, 0.55, 0.13), fire, up);
		if (pt > 1.5) { c = mix(fire, tip, 0.35 + 0.5 * n3(rp * 500.0)); }
		ALBEDO = lin(c);
		ROUGHNESS = 0.5;
		EMISSION = lin(c) * (pt > 1.5 ? 0.85 + 0.3 * sin(TIME * 0.8 + vc.r * TAU) : 0.14 + 0.3 * up);
	}
}
"""
