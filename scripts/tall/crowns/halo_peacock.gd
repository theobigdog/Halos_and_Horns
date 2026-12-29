# Peacock: nineteen emerald tail feathers standing in a ring and leaning out, every one with its own barbs and an eye of
# bronze, turquoise and midnight blue, each held in a gold ferrule on a broad gold band with a teal enamel stripe. The
# feathers stir a little, one after another.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_peacock"
const CROWN_LABEL := "Peacock"

const R := 0.158
const N := 19
const W := 0.031               # a feather's half-width at its widest, for one a unit long at LEN
const LEN := 0.165

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("PeacockHalo", hull, 0.068, -0.2)
	C.put(h[1], "Band", _mesh("band"), C.mat("peacock_band", BAND, {"enamel": "#07494f", "enamel_light": "#1f9f92"}))
	C.put(h[1], "Feathers", _mesh("feathers"), C.mat("peacock", FEATHER, {"green": "#0f7a49", "lime": "#74cf57", "deep": "#063a30",
			"bronze": "#c98a35", "teal": "#19c7b4", "blue": "#1f3fd0", "night": "#120f46"}, "diffuse_burley, cull_disabled"))
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "band":
			_band(b)
		else:
			_feathers(b)
		_cache[what] = b.commit_rigid()
	return _cache[what]


static func _band(b) -> void:
	C.torus(b, R, 0.0072, 56, 8, Color.WHITE, 0.0, 1.75)
	C.torus(b, R, 0.0088, 56, 4, Color.WHITE, 1.0, 0.36, func(_a: float) -> Vector2: return Vector2(0, 0.0118))
	C.torus(b, R, 0.0088, 56, 4, Color.WHITE, 1.0, 0.36, func(_a: float) -> Vector2: return Vector2(0, -0.0118))
	for i in N:
		var a := TAU * (i + 0.5) / N
		var d := _dir(a)
		var p := C.radial(a) * R + Vector3(0, 0.011, 0)
		b.group()
		b.paint(Color.WHITE, 1.0)
		b.round_tube([p - d * 0.002, p + d * 0.004, p + d * 0.009, p + d * 0.016, p + d * 0.018], C.radial(a), 6, func(t: float) -> float:
			return [0.0062, 0.0058, 0.0036, 0.0042, 0.003][roundi(t * 4.0)])
		# an emerald on the band under each feather
		b.group()
		b.paint(Color.WHITE, 2.0)
		var q := C.radial(a) * (R + 0.0072)
		b.blob(q, 4, 7, func(e: Vector3) -> Vector3: return e * Vector3(0.0044, 0.0062, 0.0044))


static func _dir(a: float) -> Vector3:
	return (C.radial(a) * 0.5 + Vector3(0, 1, 0)).normalized()


# How wide a feather is at u of its length (FEATHER's shader has the same sum, and the same `along`).
static func _wide(u: float) -> float:
	return pow(maxf(sin(PI * clampf(0.05 + 0.95 * pow(u, 1.75), 0.0, 1.0)), 0.0), 0.62)


# Where along the feather a row stands: closer together toward the tip, which rounds off.
static func _along(u: float) -> float:
	return 1.0 - pow(1.0 - u, 1.7)


static func _feathers(b) -> void:
	for i in N:
		var a := TAU * (i + 0.5) / N
		var d := _dir(a)
		var t := C.around(a)
		var n := t.cross(d).normalized()
		if n.dot(C.radial(a)) < 0.0:
			n = -n
		# taller at the back, long and short by turns
		var k := (1.0 + 0.13 * sin(a + PI)) * (1.0 if i % 2 == 0 else 0.86)
		var len := LEN * k
		var root := C.radial(a) * R + Vector3(0, 0.013, 0)
		var turn := (K.hash1(i * 3.7) - 0.5) * 0.35      # (no two quite face the same way)
		var side := (t * cos(turn) + n * sin(turn)).normalized()
		var ph := K.hash1(i * 1.3 + 0.7)
		var at := func(u0: float, v: float) -> Vector3:
			var u := _along(u0)
			var x := (v - 0.5) * 2.0
			var w := W * k * _wide(u)
			var bend := n * (0.03 * u * u * k + 0.0055 * x * x * _wide(u))       # arching out, its edges curled a little
			return root + d * len * u + side * x * w + bend
		C.sheet(b, 11, 4, at, Color(ph, i / 32.0, 0), 0.0)
		# the quill
		var path := []
		for j in 8:
			path.append((at.call(1.0 - pow(1.0 - j / 7.0 * 0.86, 1.0 / 1.7), 0.5) as Vector3) + n * 0.0003)
		b.group()
		b.paint(Color(ph, 0, 0), 1.0)
		b.round_tube(path, n, 4, func(q: float) -> float: return 0.0021 * (1.0 - 0.75 * q))


const BAND := """
uniform vec3 enamel; uniform vec3 enamel_light;
void fragment() {
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 c = gilt(rr);
	float metal_ = 0.35;
	float glow = 0.12;
	ROUGHNESS = 0.3;
	if (pt > 1.5) {
		c = mix(vec3(0.0, 0.25, 0.13), vec3(0.45, 1.0, 0.66), smoothstep(-0.4, 0.85, rr.y));
		ROUGHNESS = 0.08;
		SPECULAR = 0.8;
		metal_ = 0.0;
		glow = 0.25;
	} else if (pt < 0.5) {
		// teal enamel laid in cells between fine gold wires
		float x = UV.x * 76.0;
		float y = rp.y / 0.0126;
		float wire = smoothstep(0.13, 0.05, abs(fract(x + 0.35 * y * y) - 0.5) * 0.9);
		wire = max(wire, smoothstep(0.4, 0.48, abs(y)));
		vec3 e = mix(enamel, enamel_light, 0.35 * (1.0 - abs(y)) + 0.55 * smoothstep(0.3, 0.9, rr.y));
		c = mix(e, c, wire);
		metal_ *= wire;
		ROUGHNESS = mix(0.12, 0.3, wire);
		NORMAL = relief(VERTEX, NORMAL, wire * 0.0005);
	}
	ALBEDO = lin(c);
	METALLIC = metal_;
	EMISSION = lin(c) * glow;
}
"""

const FEATHER := """
uniform vec3 green; uniform vec3 lime; uniform vec3 deep; uniform vec3 bronze; uniform vec3 teal; uniform vec3 blue; uniform vec3 night;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	float h = max(rp.y - 0.015, 0.0);
	VERTEX.xz += normalize(rp.xz) * h * h * 0.5 * sin(TIME * 0.85 + vc.r * 6.0);
	VERTEX.xz += vec2(-normalize(rp.xz).y, normalize(rp.xz).x) * h * h * 0.28 * sin(TIME * 0.6 + vc.r * 11.0);
}
void fragment() {
	float u = pt > 0.5 ? UV.y : 1.0 - pow(max(1.0 - UV.y, 0.0), 1.7);
	float x = (UV.x - 0.5) * 2.0;
	float face = abs(dot(normalize(NORMAL), VIEW));
	vec3 c;
	float glow = 0.12;
	if (pt > 0.5) {
		c = mix(vec3(0.86, 0.74, 0.46), vec3(0.3, 0.42, 0.18), u);
		ROUGHNESS = 0.4;
	} else {
		float wide = pow(max(sin(PI * clamp(0.05 + 0.95 * pow(max(u, 0.0), 1.75), 0.0, 1.0)), 0.0), 0.62);
		float ax = abs(x) * wide;                      // out from the quill, in half-widths
		float len = u * 5.32;                          // along it, in the same measure (LEN / W)
		// the barbs: fine strands slanting up and out, each a little longer or shorter than the next
		float s = (len - ax * 0.85) * 9.0;
		float id = floor(s);
		float side = x > 0.0 ? 1.0 : 0.0;
		float r1 = rnd(ivec3(int(id) + 40, int(side) + int(vc.g * 32.0 + 0.5) * 3, 5));
		float far = clamp(1.4 - fwidth(s) * 1.6, 0.0, 1.0);          // (from a distance they run together)
		float strand = mix(0.5, 1.0 - abs(fract(s) - 0.5) * 2.0, far);
		float reach = 1.0 - 0.2 * r1 * far - 0.05;
		float low = smoothstep(0.42, 0.12, u);          // loose and open toward the root
		float gap = smoothstep(0.55, 1.0, abs(x)) * 0.65 + low * 0.5;
		if (abs(x) > reach || (far > 0.4 && strand < gap * 0.62)) { discard; }
		float sheen = 0.5 + 0.5 * sin(face * 5.0 + r1 * 1.6 + u * 3.0);
		c = mix(green, lime, sheen * 0.6 + 0.25 * r1);
		c = mix(c, bronze, 0.35 * smoothstep(0.6, 1.0, abs(x)) * smoothstep(0.35, 0.8, u));
		c = mix(c, deep, 0.55 * smoothstep(0.35, 0.0, ax) * smoothstep(0.75, 0.3, u));
		// the eye
		vec2 e = vec2(x * wide, (u - 0.735) * 5.32);
		e.y *= e.y > 0.0 ? 0.98 : 0.84;
		float q = length(e) + 0.02 * (strand - 0.5);
		float aa = max(fwidth(q), 0.02);
		c = mix(c, lime * 1.05, smoothstep(0.86 + aa, 0.86 - aa, q));
		c = mix(c, bronze * (0.75 + 0.5 * sheen), smoothstep(0.76 + aa, 0.76 - aa, q));
		c = mix(c, teal, smoothstep(0.55 + aa, 0.55 - aa, q));
		vec2 m = e - vec2(0.0, -0.03);
		float notch = 0.1 * smoothstep(0.24, 0.0, abs(m.x)) * step(0.0, m.y);      // (heart-shaped: a dip in its top)
		float qi = length(m) + notch;
		c = mix(c, blue, smoothstep(0.4 + aa, 0.4 - aa, qi));
		c = mix(c, night, smoothstep(0.23 + aa, 0.23 - aa, qi));
		float inner = smoothstep(0.78, 0.6, q);
		c *= mix(0.62 + 0.5 * strand, 0.86 + 0.2 * strand, inner);
		c += teal * inner * 0.18 * smoothstep(0.55, 1.0, sheen);
		glow = 0.14 + 0.12 * inner;
		ROUGHNESS = mix(0.5, 0.3, inner);
		SPECULAR = 0.5;
	}
	if (!FRONT_FACING) { c *= 0.8; }
	ALBEDO = lin(c);
	EMISSION = lin(c) * glow;
}
"""
