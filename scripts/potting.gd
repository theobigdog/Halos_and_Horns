# Flower pots and the soil in them, one look for every prop and building that has some (Ted, Dec 20: the cacti's "pots
# and dirt are weaker resolution. Please fix those, as well as all other similar props"). They were flat brown discs in
# flat orange cups.
#   material("clay")   thrown terracotta: fine throwing rings, sandy grain, darker and paler flecks, a chalky lime bloom
#                      where the vertex colour's alpha allows it (1 full, 0 none)
#   material("zinc")   galvanised steel: big soft-edged spangles, each a hair different, scuffed and dulled
#   material("soil")   crumbly potting soil: granules of two sizes, each with its own shade, dark gaps between them,
#                      the odd fleck of white grit and bark; damp and dull
#   soil(st, at, r, dome, col, seed, sides, stems)   an uneven mound filling a pot to radius r, a few pebbles and clods
# Colours are vertex colours, as seen. Patterns are in the mesh's own metres (no UVs), fading out with distance, so any
# mesh can use them: holy_houses.gd routes its "soil" and "clay" buckets here. No instance uniforms.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const SOIL := Color(0.29, 0.2, 0.135)
const TERRA := Color(0.76, 0.42, 0.27)

static var _mats := {}
static var _meshes := {}

const HEAD := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0)), f.x), f.y), f.z);
}
vec3 bump(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
"""
const CLAY_BODY := """
void fragment() {
	vec3 col = COLOR.rgb;
	float px = length(fwidth(lp)) + 1e-6;                              // metres to a pixel
	float fine = 1.0 - smoothstep(0.0009, 0.0035, px);
	float mid = 1.0 - smoothstep(0.004, 0.014, px);
	float side = 1.0 - smoothstep(0.35, 0.8, abs(normalize(ln).y));
	float mott = n3(lp * 11.0) * 0.55 + n3(lp * 29.0 + 3.0) * 0.45;
	float grain = n3(lp * 330.0) * 0.5 + n3(lp * 720.0) * 0.5;
	float ring = 0.5 + 0.5 * sin(lp.y * 640.0 + n3(vec3(lp.xz * 6.0, lp.y * 40.0)) * 9.0);
	float groove = smoothstep(0.62, 0.75, n3(vec3(lp.xz * 1.5, lp.y * 95.0)));
	col *= 0.84 + 0.27 * mott;
	col = mix(col, col * vec3(1.05, 0.94, 0.84), n3(lp * 6.0 + 9.0) * 0.5);
	col *= 1.0 + (grain - 0.5) * 0.3 * fine;
	col *= 1.0 - side * mid * (0.055 * ring + 0.09 * groove);
	float fleck = n3(lp * 210.0 + 4.0);
	col = mix(col, col * 0.62, smoothstep(0.84, 0.92, fleck) * mid * 0.5);
	col = mix(col, vec3(0.9, 0.74, 0.6), smoothstep(0.13, 0.08, fleck) * mid * 0.4);
	float lime = smoothstep(0.5, 0.82, n3(lp * 13.0 + 21.0) * 0.6 + n3(lp * 47.0) * 0.28 + n3(lp * 150.0) * 0.12) * COLOR.a;
	col = mix(col, vec3(0.86, 0.77, 0.68) * (0.92 + 0.12 * grain), lime * 0.42);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	NORMAL = bump(NORMAL, VERTEX, grain * 0.0004 * fine - side * mid * (0.0003 * ring + 0.0006 * groove) + mott * 0.0008);
}
"""
const SOIL_BODY := """
// granules: x how high this spot stands in its crumb (0 in the gap), y that crumb's own number
vec2 crumbs(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float a = 9.0; float b = 9.0; float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec3 q = vec3(i + g, 7.0);
			float r = h3(q + 3.0);
			vec2 o = vec2(h3(q), h3(q.yxz + 11.0)) - f + g;
			float d = dot(o, o) * (0.7 + 0.8 * r);
			if (d < a) { b = a; a = d; id = r; } else if (d < b) { b = d; }
		}
	}
	return vec2(smoothstep(0.0, 0.4, sqrt(b) - sqrt(a)), id);
}
void fragment() {
	vec3 col = COLOR.rgb;
	float px = length(fwidth(lp)) + 1e-6;
	float fine = 1.0 - smoothstep(0.0012, 0.004, px);
	float mid = 1.0 - smoothstep(0.0025, 0.009, px);
	vec3 an = abs(normalize(ln));
	vec2 q = an.y > 0.45 ? lp.xz : (an.x > an.z + 0.002 ? lp.zy : lp.xy);
	q += (vec2(n3(lp * 60.0), n3(lp * 60.0 + 9.0)) - 0.5) * 0.012;
	vec2 big = crumbs(q / 0.0105);
	vec2 sml = crumbs(q / 0.0042 + 5.0);
	float clump = n3(lp * 24.0) * 0.6 + n3(lp * 70.0) * 0.4;
	col *= 0.72 + 0.62 * clump;
	col *= mix(1.0, (0.66 + 0.4 * big.x) * (0.82 + 0.38 * big.y), mid);
	col *= mix(1.0, (0.62 + 0.42 * sml.x) * (0.76 + 0.5 * sml.y), fine);
	col = mix(col, col * vec3(1.5, 1.42, 1.3) + 0.035, smoothstep(0.55, 0.8, n3(lp * 15.0 + 7.0)) * 0.4 * big.x);   // dried on top
	col = mix(col, vec3(0.45, 0.3, 0.17) * (0.7 + 0.5 * sml.y), step(0.93, big.y) * big.x * mid * 0.75);            // bark
	col = mix(col, vec3(0.82, 0.8, 0.74), step(0.965, sml.y) * sml.x * fine * 0.85);                                // grit
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.97;
	SPECULAR = 0.12;
	NORMAL = bump(NORMAL, VERTEX, big.x * (0.4 + big.y) * 0.0022 * mid + sml.x * (0.4 + sml.y) * 0.001 * fine + clump * 0.003);
}
"""

const ZINC_BODY := """
void fragment() {
	vec3 col = COLOR.rgb;
	float px = length(fwidth(lp)) + 1e-6;
	float mid = 1.0 - smoothstep(0.003, 0.012, px);
	vec3 p = lp / 0.016 + (vec3(n3(lp * 90.0), n3(lp * 90.0 + 5.0), n3(lp * 90.0 + 9.0)) - 0.5) * 0.9;
	vec3 i = floor(p);
	float a = 9.0; float id = 0.0;
	for (int x = 0; x < 27; x++) {   // the spangle this spot belongs to
		vec3 g = i + vec3(float(x % 3), float((x / 3) % 3), float(x / 9)) - 1.0;
		vec3 o = g + vec3(h3(g), h3(g + 17.0), h3(g + 31.0)) - p;
		float d = dot(o, o);
		if (d < a) { a = d; id = h3(g + 5.0); }
	}
	float scuff = n3(lp * vec3(70.0, 9.0, 70.0)) * 0.6 + n3(lp * 160.0) * 0.4;
	col *= 1.0 + (id - 0.5) * 0.2 * mid;
	col *= 0.86 + 0.22 * n3(lp * 14.0);
	col = mix(col, vec3(0.8, 0.81, 0.8), smoothstep(0.6, 0.85, scuff) * 0.22);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	METALLIC = 0.35;
	ROUGHNESS = 0.44 + 0.14 * id * mid + 0.16 * scuff;
	SPECULAR = 0.5;
	NORMAL = bump(NORMAL, VERTEX, (id * 0.00025 + scuff * 0.0004) * mid);
}
"""


static func material(which: String) -> ShaderMaterial:
	if not _mats.has(which):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(HEAD + {"clay": CLAY_BODY, "zinc": ZINC_BODY}.get(which, SOIL_BODY))
		_mats[which] = m
	return _mats[which]


# An uneven mound of soil filling a round pot at `at` (its edge's height), out to radius r, `dome` higher in the middle,
# with small clods and a few pebbles lying on it. stems: [[Vector2 where, radius]]: nothing lies there, and the soil is
# drawn up a little round each.
static func soil(st: SurfaceTool, at: Vector3, r: float, dome: float, col := SOIL, seed := 1, sides := 28, stems := []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + 13
	var ph := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	var hgt := func(x: float, z: float) -> float:
		var d := minf(sqrt(x * x + z * z) / r, 1.0)
		var h := dome * (1.0 - d * d)
		var k := 1.0 - pow(d, 6.0)
		h += k * r * 0.022 * (sin(x / r * 5.0 + ph[0]) * cos(z / r * 4.0 + ph[1]) + 0.5 * sin(z / r * 11.0 + x / r * 7.0 + ph[2]))
		for s: Array in stems:
			var g: float = (Vector2(x, z) - (s[0] as Vector2)).length() - float(s[1])
			h += k * r * 0.05 * exp(-maxf(g, 0.0) / (r * 0.1))
		return h
	var rings := 6
	var pt := func(i: int, j: int) -> Vector3:
		var rr := r * pow(float(i) / rings, 0.8)
		var a := TAU * (j % sides) / sides
		return at + Vector3(cos(a) * rr, hgt.call(cos(a) * rr, sin(a) * rr), sin(a) * rr)
	P.grp(st)
	for i in rings:
		for j in sides:
			var a: Vector3 = pt.call(i, j)
			var b: Vector3 = pt.call(i, j + 1)
			var c: Vector3 = pt.call(i + 1, j + 1)
			var d: Vector3 = pt.call(i + 1, j)
			if i > 0:
				CP._tri(st, a, b, c, col, Vector3.UP)
			CP._tri(st, a, c, d, col, Vector3.UP)
	P.grp(st)
	for j in sides:   # (closed underneath, on the same edge)
		CP._tri(st, at - Vector3(0, r * 0.05, 0), pt.call(rings, j), pt.call(rings, j + 1), col, Vector3.DOWN)
	for i in 9:
		var a := rng.randf() * TAU
		var d := r * sqrt(rng.randf_range(0.12, 0.84))
		var w := Vector2(cos(a), sin(a)) * d
		var s := r * rng.randf_range(0.028, 0.06)
		var clear := true
		for q: Array in stems:
			if (w - (q[0] as Vector2)).length() < float(q[1]) + s:
				clear = false
		if not clear:
			continue
		var g := rng.randf_range(0.42, 0.62)
		var c := Color(g, g * 0.95, g * 0.87) if i < 4 else col.lightened(rng.randf_range(0.0, 0.1))
		P.blob(st, at + Vector3(w.x, float(hgt.call(w.x, w.y)) - s * 0.5, w.y), Vector3(s * 1.15, s * 0.62, s), c, 0.25, a, Color(-1, 0, 0), 4)
	P.grp0(st)


# Meshes of a piece's pot (its material) and soil, hung on root as "Pot" and "Soil". prof as kitchen_parts.gd's lathe.
static func put(root: Node3D, key: String, which: String, build: Callable) -> void:
	if not _meshes.has(key):
		var pot := P.begin()
		var earth := P.begin()
		build.call(pot, earth)
		_meshes[key] = [CP._end(pot, true), CP._end(earth, true)]
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.name = ["Pot", "Soil"][i]
		mi.mesh = _meshes[key][i]
		mi.material_override = material([which, "soil"][i])
		root.add_child(mi)


# A pot standing on a building, for playground.gd's Kit: profile as Kit.lathe's, its last colour being the soil's (from
# that point in). The pot goes into `bucket`, the soil into "soil", on the same corners.
static func kit_pot(k, bucket: String, prof: Array, n: int, at: Vector3, bas := Basis()) -> void:
	var cut := 0
	for i in prof.size():
		if prof[i].size() > 2 and prof[i][2] != null:
			cut = i
	var col: Color = prof[cut][2]
	cut = mini(cut, prof.size() - 2)
	var pot := prof.slice(0, cut + 1)
	pot[cut] = [prof[cut][0], prof[cut][1]]
	k.lathe(k.st(bucket), pot, n, at, Callable(), bas)
	k.lathe(k.st("soil"), [[prof[cut][0], prof[cut][1], col], prof[cut + 1]], n, at, Callable(), bas)


# The soil in a window box or a planter whose top is a flat lid: a low uneven bed w long (x), d deep, its edge on `at`
# (the lid) and its middle a little higher, hung on root as "BoxSoil" (holy_houses.gd drops it: it fills them its way).
static func box(root: Node3D, at: Vector3, w: float, d: float, col := SOIL) -> void:
	var key := "box%.3f,%.3f" % [w, d]
	if not _meshes.has(key):
		var st := P.begin()
		var nx := maxi(6, int(w / 0.08))
		var nz := 4
		var pt := func(i: int, j: int) -> Vector3:
			var e := i == 0 or j == 0 or i == nx or j == nz
			var x := (float(i) / nx - 0.5) * w
			var z := (float(j) / nz - 0.5) * d
			return Vector3(x, 0.002 if e else 0.013 + 0.005 * sin(x * 23.0 + j * 2.1) * cos(z * 40.0 + i), z)
		P.grp(st)
		for i in nx:
			for j in nz:
				CP._quad(st, pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1), col, Vector3.UP)
		P.grp(st)
		CP._quad(st, pt.call(0, 0), pt.call(nx, 0), pt.call(nx, nz), pt.call(0, nz), col, Vector3.DOWN)
		_meshes[key] = [CP._end(st, true)]
	var mi := MeshInstance3D.new()
	mi.name = "BoxSoil"
	mi.mesh = _meshes[key][0]
	mi.material_override = material("soil")
	mi.position = at
	mi.set_meta("no_collide", true)
	root.add_child(mi, true)
