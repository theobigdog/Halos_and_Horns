# Dead tree and crow: two bare, crooked trees grown out of the head, roots gripping it, bark split and grey, a few last red
# leaves hanging on and turning in the air. On his left one sits a crow, glossy black with a blue sheen, that looks slowly
# about.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_crow"
const CROWN_LABEL := "Dead tree and crow"

# the trunk, from its root (his left; mirrored for his right)
const TRUNK := [Vector3(0, 0, 0), Vector3(0.02, 0.026, 0.003), Vector3(0.041, 0.06, -0.004), Vector3(0.037, 0.105, 0.004), Vector3(0.058, 0.15, -0.006), Vector3(0.076, 0.19, 0.002), Vector3(0.068, 0.235, -0.006), Vector3(0.08, 0.275, 0.004)]
# its limbs: [where on the trunk (0..1), which way, how long, how thick]
const LIMBS := [
	[0.27, Vector3(1.0, 0.5, 0.25), 0.082, 0.0072], [0.4, Vector3(-0.75, 0.75, 0.3), 0.07, 0.0062], [0.5, Vector3(0.45, 0.6, -0.8), 0.07, 0.006],
	[0.62, Vector3(1.0, 0.24, 0.16), 0.1, 0.0068], [0.72, Vector3(-0.8, 0.8, -0.35), 0.062, 0.0048], [0.86, Vector3(0.75, 0.8, 0.45), 0.052, 0.0038],
]
const PERCH := 3                # the limb the crow sits on
const F := Vector3(-0.5, 0.0, 0.866)      # the way it faces

static var _cache := {}
static var _neck := Vector3.ZERO


static func crown(hull: PackedVector3Array) -> Node3D:
	_tree(1.0)      # (finds the neck the crow's head turns on)
	return C.pair("CrowHorns", hull, Vector3(0.5, 0.86, 0.04), 0.014, _tree, C.mat("crow_tree", SHADER, {"bark": "#5b4d44", "dark": "#1d1613", "pale": "#9c8c7c",
			"leaf": "#cf2418", "leaf_dark": "#6d0d12", "neck": _neck}, "diffuse_burley, cull_disabled"))


static func _tree(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var m := func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)
	var pts := TRUNK.map(m)
	var trunk: Array = C.stem(b, pts, 34, 9, func(t: float) -> float: return 0.0165 * pow(1.0 - t, 0.62) * (1.0 + 0.55 * exp(-t * 16.0)) + 0.0012, Color(0.2, 0, 0), 0.0,
			func(t: float, a: float) -> float: return 1.0 + 0.3 * cos(a * 4.0 + 1.0) * exp(-t * 14.0) + 0.09 * sin(a * 3.0 + t * 25.0))
	for i in LIMBS.size():
		var l: Array = LIMBS[i]
		var from: Vector3 = trunk[roundi(float(l[0]) * 34.0)]
		var seed := i * 7.0 + (0.0 if side > 0.0 else 53.0)
		var perch := i == PERCH and side > 0.0
		var limb := _limb(b, from, m.call((l[1] as Vector3).normalized()), l[2], l[3], seed, 0 if perch else 1)
		if perch:
			_crow(b, limb[4], 0.0058)
			_limb(b, limb[6], Vector3(0.7, 0.75, 0.3).normalized(), 0.04, 0.0026, 91.0, 0)
		# the last leaves
		if i in ([0, 1, 2] if side > 0.0 else [0, 3, 4, 2]):
			_leaf(b, limb[-1 if i % 2 == 0 else 5], seed)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# A crooked branch and its twigs; gives back its path.
static func _limb(b, p: Vector3, d: Vector3, len: float, r: float, seed: float, twigs: int) -> Array:
	var u := d.cross(Vector3(0, 0, 1)).normalized()
	var w := d.cross(u)
	var pts := [p]
	for j in range(1, 5):
		var t := j / 4.0
		var kink := (u * (K.hash1(seed + j * 3.3) - 0.5) + w * (K.hash1(seed + j * 5.9) - 0.5)) * len * 0.3
		pts.append(p + d * len * t + kink * (0.5 if j == 4 else 1.0) + Vector3(0, len * 0.16 * t * t, 0))
	var path: Array = C.stem(b, pts, 8, 5 if twigs > 0 or r > 0.004 else 4, func(t: float) -> float: return r * (1.0 - 0.86 * t) * (1.0 + 0.7 * exp(-t * 14.0)), Color(K.hash1(seed), 0, 0), 0.0)
	if twigs > 0:
		for k in 3:
			var at := 3 + 2 * k if k < 2 else 6
			var sg := 1.0 if k % 2 == 0 else -1.0
			var dir := (d * 0.75 + u * sg * lerpf(0.6, 1.0, K.hash1(seed + k * 9.1)) + w * (K.hash1(seed + k * 4.7) - 0.5) * 1.3 + Vector3(0, 0.25, 0)).normalized()
			_limb(b, path[at], dir, len * lerpf(0.36, 0.56, K.hash1(seed + k * 2.9)), r * 0.42, seed + 100.0 + k * 13.0, 0)
	return path


static func _leaf(b, p: Vector3, seed: float) -> void:
	var a := K.hash1(seed * 1.3) * TAU
	var out := Vector3(cos(a), 0, sin(a) * 0.5 + 0.6).normalized()
	var d := (Vector3(0, -1, 0) + out * 0.35).normalized()
	var s := d.cross(out).normalized()
	var n := s.cross(d)
	var ph := K.hash1(seed * 2.1)
	var stalk := p + d * 0.009 + out * 0.002
	b.group()
	b.paint(Color(ph, 0, 0), 2.0)
	b.round_tube([p, p.lerp(stalk, 0.5) + out * 0.0015, stalk], s, 3, func(_t: float) -> float: return 0.0007, false)
	C.sheet(b, 8, 4, func(u: float, v: float) -> Vector3:
		var x := (v - 0.5) * 2.0
		var w := 0.0115 * pow(sin(PI * pow(clampf(0.03 + 0.96 * u, 0.0, 1.0), 0.8)), 0.8) * (1.0 + 0.16 * cos(u * 8.0 * PI) * absf(x))
		return stalk + d * 0.033 * u + s * x * w + n * (0.0045 * x * x + 0.006 * sin(u * 3.0)), Color(ph, 0, 0), 1.0)


# ---- the crow: standing on `p` of a branch `r` thick ----

static func _crow(b, p: Vector3, r: float) -> void:
	var up := Vector3(0, 1, 0)
	var s := up.cross(F).normalized()      # its left
	var k := 1.16
	var c := p + up * (r + 0.0225 * k)
	var at := func(f: float, u: float, o: float) -> Vector3: return c + (F * f + up * u + s * o) * k
	# the body, tail to throat
	var rad := [[0.0, 0.0035], [0.14, 0.0085], [0.34, 0.0135], [0.56, 0.0156], [0.76, 0.0132], [0.9, 0.0098], [1.0, 0.0086]]
	var pts := [at.call(-0.031, -0.0045, 0.0), at.call(-0.016, -0.0005, 0.0), at.call(-0.002, 0.004, 0.0), at.call(0.009, 0.0135, 0.0), at.call(0.013, 0.0245, 0.0), at.call(0.0155, 0.0345, 0.0)]
	C.stem(b, pts, 14, 11, func(t: float) -> float: return K.curve(rad, t) * k, Color(0, 0, 0), 3.0)
	_neck = at.call(0.0145, 0.03, 0.0)
	# the head, its beak, its eyes: they turn (color.g)
	var turn := Color(0, 1, 0)
	b.group()
	b.paint(turn, 3.0)
	b.blob(at.call(0.0175, 0.037, 0.0), 8, 11, func(d: Vector3) -> Vector3:
		var q := d * Vector3(1, 1, 1)
		return (F * q.dot(F) * 0.0118 + up * q.dot(up) * 0.0096 + s * q.dot(s) * 0.0093) * k)
	b.group()
	b.paint(turn, 4.0)
	b.round_tube([at.call(0.0235, 0.0375, 0.0), at.call(0.031, 0.0378, 0.0), at.call(0.0385, 0.0366, 0.0), at.call(0.0445, 0.0335, 0.0), at.call(0.0462, 0.0312, 0.0)], up, 7,
			func(t: float) -> float: return 0.0044 * pow(1.0 - t, 0.55) * k + 0.0002)
	b.group()
	b.paint(turn, 4.0)
	b.round_tube([at.call(0.0235, 0.0346, 0.0), at.call(0.032, 0.0338, 0.0), at.call(0.0405, 0.0318, 0.0)], up, 6, func(t: float) -> float: return 0.0031 * pow(1.0 - t, 0.6) * k + 0.0002)
	for sd: float in [1.0, -1.0]:
		b.group()
		b.paint(turn, 5.0)
		b.blob(at.call(0.0236, 0.0394, sd * 0.0063), 5, 7, func(d: Vector3) -> Vector3: return d * 0.002 * k)
		# the folded wing: from the shoulder back along the side, its long feathers crossing over the tail
		C.sheet(b, 9, 5, func(u: float, v: float) -> Vector3:
			var x := v                                          # 0 along the back .. 1 the lower edge
			var f := lerpf(0.0125, -0.043, u)
			var hi := lerpf(0.0225, 0.0015, pow(u, 0.9))
			var drop := 0.0225 * pow(sin(PI * clampf(0.2 + 0.8 * u, 0.0, 1.0)), 0.7) * (1.0 - 0.1 * u)
			var y := hi - drop * x
			var bow := sin(PI * clampf(x * 0.75 + 0.12, 0.0, 1.0))
			var o := lerpf(0.0062, 0.0168, bow) * lerpf(1.0, 0.3, pow(u, 1.5)) * smoothstep(-0.25, 0.22, u)
			return at.call(f, y, sd * (o + 0.0006)), Color(0, 0, 0), 6.0)
		# legs, and the toes round the branch
		var hip: Vector3 = at.call(0.001, -0.0075, sd * 0.0055)
		var foot := p + up * (r * 0.95) + (F * 0.002 + s * sd * 0.0058) * k
		b.group()
		b.paint(Color(0, 0, 0), 4.0)
		b.round_tube([hip, hip.lerp(foot, 0.5) - F * 0.0014, foot], F, 5, func(t: float) -> float: return lerpf(0.0034, 0.00125, minf(t * 1.6, 1.0)) * k, false)
		for q: Array in [[1.0, 0.0], [0.9, 0.5], [0.9, -0.5], [-1.0, 0.0]]:
			var d := (F * float(q[0]) + s * float(q[1])).normalized()
			b.group()
			b.paint(Color(0, 0, 0), 4.0)
			b.round_tube([foot, foot + d * 0.0062 - up * 0.0004, foot + d * 0.0088 - up * 0.0048], up, 4, func(t: float) -> float: return (0.0013 - 0.0009 * t) * k)
	# the tail: a blunt fan
	C.sheet(b, 4, 6, func(u: float, v: float) -> Vector3:
		var x := (v - 0.5) * 2.0
		return at.call(-0.024 - 0.037 * u * (1.0 - 0.1 * x * x), -0.003 - 0.0125 * u, x * lerpf(0.0062, 0.0128, u)) - up * 0.0022 * x * x, Color(0, 0, 0), 7.0)


const SHADER := """
uniform vec3 bark; uniform vec3 dark; uniform vec3 pale; uniform vec3 leaf; uniform vec3 leaf_dark; uniform vec3 neck;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	if (vc.g > 0.5) {
		// the crow looks one way, waits, looks the other
		float a = mix(-0.55, 0.5, smoothstep(-0.35, 0.35, sin(TIME * 0.5))) + 0.12 * sin(TIME * 0.31);
		vec3 v = VERTEX - neck;
		spin(v, NORMAL, a);
		VERTEX = v + neck;
	} else if (pt > 0.5 && pt < 1.5) {
		float g = UV.y * UV.y;
		VERTEX.x += g * 0.006 * sin(TIME * 0.9 + vc.r * 13.0);
		VERTEX.z += g * 0.007 * sin(TIME * 0.7 + vc.r * 21.0);
	}
}
void fragment() {
	vec3 c;
	float glow = 0.06;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	if (pt < 0.5) {
		// split bark: long furrows, pale on the ridges, grey lichen here and there
		vec2 cs = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
		float f = n3(vec3(cs * 3.2, UV2.x * 13.0 + vc.r * 20.0)) * 0.6 + n3(vec3(cs * 7.0, UV2.x * 34.0)) * 0.4;
		float fine = n3(rp * 420.0);
		c = mix(dark, bark, smoothstep(0.3, 0.52, f));
		c = mix(c, pale, smoothstep(0.52, 0.8, f) * 0.75);
		c = mix(c, vec3(0.6, 0.63, 0.56), 0.5 * smoothstep(0.66, 0.78, n3(rp * 52.0)));
		c *= 0.82 + 0.3 * fine;
		// (none of it on a twig a few pixels across: it turned to speckle)
		float near = clamp(1.25 - fwidth(UV.x) * 14.0, 0.0, 1.0);
		c = mix(mix(bark, pale, 0.25), c, 0.35 + 0.65 * near);
		NORMAL = relief(VERTEX, NORMAL, (f * 0.0026 + fine * 0.0004) * near);
	} else if (pt < 1.5) {
		float x = abs(UV.x - 0.5) * 2.0;
		float vein = max(smoothstep(0.12, 0.03, x), 0.7 * smoothstep(0.2, 0.05, abs(fract(UV.y * 6.0 - x * 1.1) - 0.5)) * step(x, 0.95));
		c = mix(leaf, leaf_dark, 0.35 * x + 0.4 * n3(rp * 160.0) + 0.25 * vc.r);
		c = mix(c, vec3(1.0, 0.42, 0.2), vein * 0.35);
		if (!FRONT_FACING) { c *= 0.85; }
		ROUGHNESS = 0.5;
		glow = 0.16;
	} else if (pt < 2.5) {
		c = leaf_dark;
	} else {
		// the crow: black, blue and violet where the light slides over it
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float rim = pow(1.0 - min(abs(dot(NORMAL, VIEW)), 1.0), 2.0);
		c = vec3(0.075, 0.075, 0.1);
		float fea = 0.0;
		ROUGHNESS = 0.36;
		SPECULAR = 0.5;
		if (pt < 3.5) {
			vec2 g = UV * vec2(12.0, 15.0);
			g.x += 0.5 * mod(floor(g.y), 2.0);
			float d = length(fract(g) - vec2(0.5, 0.2));
			fea = smoothstep(0.62, 0.3, d);
		} else if (pt < 4.5) {
			c = vec3(0.13, 0.125, 0.135);
			ROUGHNESS = 0.25;
		} else if (pt < 5.5) {
			c = mix(vec3(0.05, 0.01, 0.01), vec3(0.85, 0.08, 0.03), smoothstep(0.35, 0.95, abs(dot(NORMAL, VIEW))));
			ROUGHNESS = 0.05;
			glow = 0.4;
		} else if (pt < 6.5) {
			// wing: two rows of small feathers at the shoulder, then the long ones
			if (UV.y < 0.4) {
				vec2 g = vec2(UV.x * 5.0, UV.y * 7.5);
				g.x += 0.5 * mod(floor(g.y), 2.0);
				fea = smoothstep(0.66, 0.3, length(fract(g) - vec2(0.5, 0.15)));
			} else {
				float q = fract(UV.x * 5.0 + UV.y * 0.8);
				fea = smoothstep(0.0, 0.25, q) * (0.55 + 0.45 * q);
			}
		} else {
			float q = fract(UV.x * 7.0);
			fea = smoothstep(0.0, 0.2, q) * smoothstep(1.0, 0.75, q);
		}
		if (pt < 3.5 || pt > 5.5) {
			c = mix(c * 0.72, c * 1.12, fea);
			c += (vec3(0.07, 0.12, 0.3) * smoothstep(0.05, 0.9, rr.y) + vec3(0.2, 0.1, 0.32) * rim * 0.7) * (0.7 + 0.3 * fea);
			NORMAL = relief(VERTEX, NORMAL, fea * 0.0002);
		} else if (pt < 4.5) {
			c += 0.16 * smoothstep(0.5, 0.95, rr.y);
		}
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * glow;
}
"""
