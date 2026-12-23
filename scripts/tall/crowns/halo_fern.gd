# Ferns and fireflies: two brown roots twisted into a ring and grown over with moss, young ferns standing up out of it (some
# open and arching, some still curled up tight), tiny red spotted mushrooms, and green fireflies drifting about, each
# slowly brightening and fading.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_fern"
const CROWN_LABEL := "Ferns and fireflies"

const R := 0.156
const PLANTS := 13
const FLIES := 11

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("FernHalo", hull, 0.078, -0.2)
	C.put(h[1], "Ring", _mesh("ring"), C.mat("fern_moss", MOSS, {"dark": "#1f3f12", "green": "#4c8526", "light": "#a9cf4c", "bark": "#4a3222", "bark_light": "#8a6444"}))
	C.put(h[1], "Ferns", _mesh("ferns"), C.mat("fern", FERN, {"green": "#3f9a35", "light": "#9fdc55", "stem": "#6b7a2c",
			"red": "#d42a1c", "cream": "#f5ead2"}, "diffuse_burley, cull_disabled"))
	C.put(h[1], "Fireflies", _mesh("flies"), C.mat("fern_flies", FLIES_CODE, {"glow": "#a6ff3a", "core": "#f4ffc8"},
			"unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")).extra_cull_margin = 0.12
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"ring":
				_moss(b)
			"ferns":
				for i in PLANTS:
					_plant(b, i)
				for i in 7:
					_mushroom(b, i)
			"flies":
				for i in FLIES:
					var a := TAU * (i + 0.7 * K.hash1(i * 3.1)) / FLIES
					var p := C.radial(a) * (R + lerpf(-0.07, 0.075, K.hash1(i * 5.3 + 1.0))) + Vector3(0, lerpf(0.0, 0.115, K.hash1(i * 7.7 + 2.0)), 0)
					b.group()
					b.paint(Color(K.hash1(i * 9.7), K.hash1(i * 2.9), 0), 0.0)
					var v := [b.add(p, Vector2(0, 0)), b.add(p, Vector2(1, 0)), b.add(p, Vector2(1, 1)), b.add(p, Vector2(0, 1))]
					b.idx.append_array([v[0], v[1], v[2], v[0], v[2], v[3]])
		_cache[what] = b.commit_rigid()
	return _cache[what]


static func _moss(b) -> void:
	# the roots: two strands wound round each other
	for s in 2:
		var path := []
		for j in 57:
			var ph := TAU * j / 56.0
			var tw := ph * 5.0 + s * PI
			path.append(C.radial(ph) * (R + cos(tw) * 0.0095) + Vector3(0, sin(tw) * 0.0085 - 0.0035, 0))
		b.group()
		b.paint(Color(0.3 + 0.5 * s, 0, 0), 1.0)
		b.round_tube(path, Vector3.UP, 6, func(t: float) -> float: return 0.0098 + 0.0016 * sin(t * TAU * 9.0 + s), false)
	# the moss: over the top and down the sides, thin in places so the roots show
	var rows := []
	var segs := 84
	for i in 8:
		var row := []
		for j in segs + 1:
			var ph := TAU * (j % segs) / segs
			var a := lerpf(-0.95, PI + 0.95, i / 7.0)
			var lump := K.noise2(ph * 5.5 + 3.0, i * 0.55 + 7.0) if j % segs != 0 else K.noise2(3.0, i * 0.55 + 7.0)
			lump = lerpf(lump, K.noise2((ph - TAU) * 5.5 + 3.0, i * 0.55 + 7.0), smoothstep(TAU - 0.4, TAU, ph))
			var edge := smoothstep(0.0, 0.16, minf(i / 7.0, 1.0 - i / 7.0))
			var r := lerpf(0.0125, 0.0185 + 0.0085 * lump, edge) + 0.0014 * sin(ph * 31.0 + i * 2.0) * edge
			row.append(C.radial(ph) * (R + cos(a) * r * 1.12) + Vector3(0, sin(a) * r - 0.001, 0))
		rows.append(row)
	b.group()
	b.paint(Color.WHITE, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - C.radial(atan2(p.z, p.x)) * R)
	# tufts standing up out of it, so its outline isn't smooth
	for i in 120:
		var ph := fposmod(i * 2.39996, TAU)
		var a := lerpf(-0.5, PI + 0.5, fposmod(i * 0.754877, 1.0))
		var n := C.radial(ph) * cos(a) + Vector3(0, sin(a), 0)
		var p := C.radial(ph) * R + n * 0.0185
		var t := C.around(ph)
		for q in 3:
			var d := (n + t * (K.hash1(i * 3.0 + q) - 0.5) * 1.5 + n.cross(t) * (K.hash1(i * 5.0 + q * 2.0) - 0.5) * 1.5).normalized()
			var w := d.cross(n if absf(d.dot(n)) < 0.95 else t).normalized() * 0.0021
			var l := lerpf(0.007, 0.0125, K.hash1(i * 1.7 + q * 4.0))
			b.group()
			b.paint(Color(K.hash1(i * 2.1 + q), 0, 0), 2.0)
			var v := [b.add(p, Vector2(0.5, 0)), b.add(p + d * l * 0.5 + w, Vector2(1, 0.5)), b.add(p + d * l, Vector2(0.5, 1)), b.add(p + d * l * 0.5 - w, Vector2(0, 0.5))]
			b.tri(v[0], v[1], v[2], n.cross(w) * signf(n.cross(w).dot(C.radial(ph)) + 0.001))
			b.tri(v[0], v[2], v[3], n.cross(w) * signf(n.cross(w).dot(C.radial(ph)) + 0.001))


static func _plant(b, i: int) -> void:
	var a := TAU * (i + 0.35 * (K.hash1(i * 2.7) - 0.5)) / PLANTS
	var up := Vector3(0, 1, 0)
	var sgn := 1.0 if i % 2 == 0 else -1.0
	var lean := (C.around(a) * sgn * lerpf(0.75, 1.0, K.hash1(i * 4.1)) + C.radial(a) * lerpf(-0.1, 0.8, K.hash1(i * 6.7))).normalized()
	var root := C.radial(a) * R + up * 0.012
	var l := lerpf(0.07, 0.098, K.hash1(i * 8.3 + 1.0)) * (1.0 + 0.12 * sin(a + PI))
	var ph := K.hash1(i * 1.9 + 3.0)
	var across := lean.cross(up).normalized()
	if i % 3 == 1:
		# still curled up: a stalk winding into a tight spiral
		l *= 0.86
		var pts := [root, root + up * l * 0.35 - lean * l * 0.04, root + up * l * 0.68 - lean * l * 0.02]
		var mid := root + up * l * 0.78 + lean * l * 0.2
		for j in 15:
			var t := j / 14.0
			var q := PI + 0.25 - t * TAU * 1.55
			pts.append(mid + (lean * cos(q) + up * sin(q)) * l * lerpf(0.215, 0.035, pow(t, 0.8)))
		var path: Array = C.stem(b, pts, 44, 5, func(t: float) -> float: return 0.0034 - 0.0012 * t + 0.001 * smoothstep(0.93, 1.0, t), Color(ph, 0.35, 0), 1.0, Callable(), across)
		# its folded leaflets, a fringe on the outside of the curl
		for j in range(17, 40, 2):
			var c: Vector3 = path[j]
			var out := (c - mid).normalized()
			var tan := ((path[j + 1] as Vector3) - (path[j - 1] as Vector3)).normalized()
			var w := 0.0082 * (1.0 - 0.55 * (j - 17) / 23.0)
			for sd: float in [1.0, -1.0]:
				C.sheet(b, 2, 1, func(u: float, v: float) -> Vector3:
					return c + (out * 0.75 + across * sd * 0.6 + tan * 0.45) * w * u + tan * (v - 0.5) * 0.0052 * (1.0 - 0.75 * u), Color(ph, 0.5, 0), 0.0)
		return
	# open: a rib arching over, leaflets either side getting shorter to the tip
	var pts := [root, root + up * l * 0.45 + lean * l * 0.05, root + up * l * 0.86 + lean * l * 0.26, root + up * l * 1.0 + lean * l * 0.62, root + up * l * 0.88 + lean * l * 0.95, root + up * l * 0.64 + lean * l * 1.1]
	var path: Array = C.stem(b, pts, 18, 4, func(t: float) -> float: return 0.0023 * (1.0 - 0.8 * t), Color(ph, 0.0, 0), 1.0, Callable(), across)
	for j in range(3, 18):
		var c: Vector3 = path[j]
		var tan := ((path[mini(j + 1, 18)] as Vector3) - (path[j - 1] as Vector3)).normalized()
		var nrm := across.cross(tan).normalized()
		var f := (j - 3) / 14.0
		var w := l * 0.36 * pow(1.0 - f, 0.75) * smoothstep(-0.25, 0.16, f) + 0.0025
		for sd: float in [1.0, -1.0]:
			var d := (across * sd + tan * 0.42).normalized()
			C.sheet(b, 2, 2, func(u: float, v: float) -> Vector3:
				var x := (v - 0.5) * 2.0
				return c + d * w * u + tan * x * 0.0044 * pow(sin(PI * clampf(0.16 + 0.8 * u, 0.0, 1.0)), 0.7) * (0.55 + 0.45 * (1.0 - f)) + nrm * (0.0018 * absf(x) - 0.2 * w * u * u), Color(ph, f, 0), 0.0)


static func _mushroom(b, i: int) -> void:
	var a := TAU * (i + 0.35 + 0.4 * K.hash1(i * 3.9)) / 7.0
	var side := 1.0 if i % 3 != 0 else -0.8
	var n := (C.radial(a) * 0.55 * side + Vector3(0, 1, 0)).normalized()
	var root := C.radial(a) * R + n * 0.017
	var k := lerpf(0.8, 1.35, K.hash1(i * 6.1 + 2.0))
	var top := root + (n * 0.55 + Vector3(0, 0.55, 0)) * 0.017 * k
	b.group()
	b.paint(Color(0, 0, 0), 2.0)
	b.round_tube([root, root.lerp(top, 0.5), top], C.around(a), 5, func(t: float) -> float: return (0.0024 - 0.0008 * t) * k)
	var ax := (n + Vector3(0, 0.8, 0)).normalized()
	var e1 := ax.cross(C.around(a)).normalized()
	var e2 := ax.cross(e1)
	var rows := []
	var uvs := []
	for q: Array in [[0.001, 1.0], [0.42, 0.88], [0.78, 0.55], [1.0, 0.08], [0.93, -0.1], [0.25, 0.02]]:
		var row := []
		var uvr := []
		for j in 9:
			var g := TAU * j / 8.0
			row.append(top + (e1 * cos(g) + e2 * sin(g)) * 0.0088 * k * float(q[0]) + ax * 0.0074 * k * float(q[1]))
			uvr.append(Vector2(cos(g), sin(g)) * float(q[0]))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color(K.hash1(i * 7.0), 0, 0), 3.0)
	var mid := top + ax * 0.002 * k
	b.grid(rows, func(p: Vector3) -> Vector3: return p - mid, false, uvs)


const MOSS := """
uniform vec3 dark; uniform vec3 green; uniform vec3 light; uniform vec3 bark; uniform vec3 bark_light;
void fragment() {
	vec3 c;
	if (pt > 0.5 && pt < 1.5) {
		float g = n3(vec3(UV.x * 9.0, UV.y * 90.0, vc.r * 9.0)) * 0.6 + n3(rp * 240.0) * 0.4;
		c = mix(bark, bark_light, smoothstep(0.3, 0.8, g));
		c = mix(c, green, 0.5 * smoothstep(0.55, 0.75, n3(rp * 48.0)));
		NORMAL = relief(VERTEX, NORMAL, g * 0.002);
		ROUGHNESS = 0.85;
	} else {
		float cush = n3(rp * 85.0);
		float fine = n3(rp * 330.0) * 0.6 + n3(rp * 700.0) * 0.4;
		float h = pt > 1.5 ? 0.45 + 0.5 * UV.y + 0.3 * (vc.r - 0.5) : cush * 0.6 + fine * 0.4;
		c = mix(dark, green, smoothstep(0.2, 0.52, h));
		c = mix(c, light, smoothstep(0.5, 0.85, h) * 0.8);
		// browner patches
		c = mix(c, vec3(0.5, 0.45, 0.16), 0.3 * smoothstep(0.6, 0.8, n3(rp * 34.0 + 9.0)));
		if (pt < 0.5) { NORMAL = relief(VERTEX, NORMAL, cush * 0.0045 + fine * 0.0022); }
		ROUGHNESS = 0.95;
	}
	SPECULAR = 0.2;
	ALBEDO = lin(c);
	EMISSION = lin(c) * 0.07;
}
"""

const FERN := """
uniform vec3 green; uniform vec3 light; uniform vec3 stem; uniform vec3 red; uniform vec3 cream;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	if (pt < 1.5) {
		float h = max(rp.y - 0.02, 0.0);
		vec2 o = normalize(rp.xz);
		VERTEX.xz += (o * sin(TIME * 0.8 + vc.r * 9.0) + vec2(-o.y, o.x) * sin(TIME * 0.55 + vc.r * 14.0)) * h * h * 0.42;
	}
}
void fragment() {
	vec3 c;
	float glow = 0.1;
	ROUGHNESS = 0.55;
	if (pt < 0.5) {
		float rib = smoothstep(0.16, 0.03, abs(UV.x - 0.5));
		c = mix(green, light, 0.2 + 0.4 * UV.y + 0.35 * vc.g + 0.2 * (vc.r - 0.5));
		c = mix(c, light, rib * 0.5);
		c *= 0.82 + 0.25 * smoothstep(0.0, 0.5, UV.y);
		if (!FRONT_FACING) { c *= 0.85; }
	} else if (pt < 1.5) {
		c = mix(stem, light, 0.25 + 0.6 * vc.g + 0.2 * UV2.x);
		float hair = n3(rp * 700.0);
		c *= 0.85 + 0.3 * hair;
	} else if (pt < 2.5) {
		c = cream * (0.85 + 0.15 * UV.y);
	} else {
		float q = length(UV);
		c = red * (0.8 + 0.3 * smoothstep(1.0, 0.2, q));
		// white spots, and pale gills under the cap
		vec2 g = UV * 2.6 + vc.r * 3.0;
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5 - 0.22 * (vec2(rnd(ivec3(int(id.x), int(id.y), 1)), rnd(ivec3(int(id.x), int(id.y), 2))) - 0.5);
		c = mix(c, cream, smoothstep(0.27, 0.2, length(f)));
		vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		c = mix(c, cream * 0.9, smoothstep(-0.25, -0.5, up.y));
		ROUGHNESS = 0.3;
		glow = 0.12;
	}
	ALBEDO = lin(c);
	SPECULAR = 0.35;
	EMISSION = lin(c) * glow;
}
"""

# Each firefly is one square turned to face whoever is looking: a bright bead in a soft round glow.
const FLIES_CODE := """
uniform vec3 glow; uniform vec3 core;
varying float bright;
void vertex() {
	vc = COLOR.rgb;
	float a = vc.r * TAU;
	float b = vc.g * TAU;
	vec3 at = VERTEX + vec3(sin(TIME * 0.42 + a) * 0.022 + sin(TIME * 0.23 + b) * 0.012, sin(TIME * 0.51 + b) * 0.015, cos(TIME * 0.37 + a * 2.0) * 0.022);
	mat3 inv = inverse(mat3(MODEL_MATRIX));
	vec3 right = normalize(inv * INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(inv * INV_VIEW_MATRIX[1].xyz);
	float size = 0.0135 + 0.004 * vc.g;
	VERTEX = at + (right * (UV.x - 0.5) + up * (UV.y - 0.5)) * 2.0 * size;
	float s = 0.5 + 0.5 * sin(TIME * (0.7 + 0.35 * vc.r) + b);
	bright = 0.3 + 0.7 * s * s;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float halo_ = pow(max(1.0 - d, 0.0), 2.6);
	float bead = smoothstep(0.24, 0.12, d);
	vec3 c = (lin(glow) * halo_ * 0.75 + lin(core) * bead * 1.1) * bright;
	// (laid over a little, as the kit's GLOW does: light only added drew a black square in every picture with no background)
	ALPHA = clamp(max(c.r, max(c.g, c.b)) * 0.7, 0.0001, 1.0);
	ALBEDO = c / ALPHA;
}
"""
