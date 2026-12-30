# The Doom Herald's crown (doom_herald.gd's CROWN "doom_blade_halo", "Halo of blades"): a heavy gold ring set with twelve
# small swords pointing outward like a sunburst of steel (long and short by turns, gold hilts, each pinned to the ring
# by its grip), a finer dark-gold ring inside, and over the ring a low band of white-gold holy fire that breathes
# slowly (well under 1 Hz, soft edges, gentle light: nothing strobes). The whole turns slowly about its upright.
# Built in its own frame (the ring in the xz plane round the origin), placed over the head from the hull like the
# other halos (guardian_paladin.gd's crown()).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const R := 0.158               # the ring's radius (head-bone units, before the holder's scale)
const CLEAR := 0.072           # its underside over the top of the head
const TILT := -0.2             # leaning back a little
const BLADES := 12

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "BladeHalo"
	var top := -INF
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
	for p in hull_pts:
		if p.y > top - 0.08:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull_pts.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.12
		z0 = 0.0
		z1 = 0.0
	var k := clampf(rx / 0.13, 0.6, 2.2)
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0, top + CLEAR * k, (z0 + z1) * 0.5 - 0.02 * k)
	holder.rotation.x = TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = _ring_mesh()
	mi.material_override = K.material("herald_halo", SHADER, {"gold_col": Color("#e6b04a").linear_to_srgb(), "light_col": Color("#ffe3a0").linear_to_srgb(),
			"dark_col": Color("#8a5e1c").linear_to_srgb(), "steel_col": Color("#c9d1dc").linear_to_srgb(), "steel_dark_col": Color("#4a525e").linear_to_srgb()})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	var fire := MeshInstance3D.new()
	fire.name = "HolyFire"
	fire.mesh = _fire_mesh()
	fire.material_override = K.material("herald_halo_fire", FIRE_SHADER, {"core_col": Color("#fff6dc").linear_to_srgb(), "edge_col": Color("#ffc65a").linear_to_srgb()})
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(fire)
	return n


# A ring round the upright: radius rr, tube radius r (flattened a little up and down), `part`.
static func _torus(b, rr: float, r: float, segs: int, sides: int, part: float, squash := 0.8) -> void:
	var rows := []
	var uvs := []
	for i in sides + 1:
		var a := TAU * i / sides
		var row := []
		var uvr := []
		for j in segs:
			var ph := TAU * j / segs
			var radial := Vector3(cos(ph), 0.0, sin(ph))
			row.append(radial * (rr + cos(a) * r) + Vector3(0, sin(a) * r * squash, 0))
			uvr.append(Vector2(float(j) / segs, float(i) / sides))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color(1, 1, 1), part)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var c := Vector3(p.x, 0.0, p.z).normalized() * rr
		return p - c, true, uvs)


# Parts: 0 gold, 1 dark gold, 2 steel blade (UV.y along it 0 root .. 1 tip).
static func _ring_mesh() -> ArrayMesh:
	if _cache.has("ring"):
		return _cache["ring"]
	var b := K.Bag.new()
	b.use(["head"])
	_torus(b, R, 0.0115, 40, 6, 0.0)
	_torus(b, R * 0.8, 0.0048, 32, 5, 1.0)
	for k in BLADES:
		var ph := TAU * (k + 0.5) / BLADES
		var radial := Vector3(cos(ph), 0.0, sin(ph))
		var side := Vector3(-sin(ph), 0.0, cos(ph))
		var long := k % 2 == 0
		var len := 0.105 if long else 0.074
		var hw := 0.0165 if long else 0.0135
		# the grip: from inside the ring out to the guard
		var g0 := radial * (R - 0.004)
		var g1 := radial * (R + 0.022)
		b.group()
		b.paint(Color(1, 1, 1), 1.0)
		b.round_tube([g0, g0.lerp(g1, 0.5), g1], Vector3.UP, 6, func(_t: float) -> float: return 0.0042)
		# the guard: a short gold bar across, its ends swept outward a little
		var gc := radial * (R + 0.024)
		b.group()
		b.paint(Color(1, 1, 1), 0.0)
		b.round_tube([gc - side * 0.024 + radial * 0.006, gc - side * 0.012, gc, gc + side * 0.012, gc + side * 0.024 + radial * 0.006],
				radial, 6, func(t: float) -> float: return 0.0038 * (1.0 - 0.35 * absf(t * 2.0 - 1.0)))
		# the blade: diamond-sectioned, straight-edged, tapering to its point
		var r0 := R + 0.027
		var stations := [0.0, 0.25, 0.55, 0.8, 1.0]
		var ids := []
		for s: float in stations:
			var c := radial * (r0 + len * s)
			var w := hw * (1.0 - 0.25 * s) * (1.0 - smoothstep(0.72, 1.0, s) * 0.96)
			var th := 0.0036 * (1.0 - 0.6 * s)
			b.paint(Color(1, 1, 1), 2.0)
			ids.append([b.add(c + side * w, Vector2(0.0, s)), b.add(c + Vector3(0, th, 0), Vector2(0.5, s)),
					b.add(c - side * w, Vector2(1.0, s)), b.add(c - Vector3(0, th, 0), Vector2(0.5, s))])
		b.group()
		for i in stations.size() - 1:
			for q in 4:
				var q2 := (q + 1) % 4
				var mid: Vector3 = ((b.v[ids[i][q]] as Vector3) + (b.v[ids[i][q2]] as Vector3)) * 0.5 - radial * (r0 + len * stations[i])
				b.tri(ids[i][q], ids[i][q2], ids[i + 1][q2], mid)
				b.tri(ids[i][q], ids[i + 1][q2], ids[i + 1][q], mid)
		# (the blade's root closed against the guard)
		b.tri(ids[0][0], ids[0][3], ids[0][2], -radial)
		b.tri(ids[0][0], ids[0][2], ids[0][1], -radial)
	_cache["ring"] = b.commit_rigid()
	return _cache["ring"]


# The holy fire: a low band standing on the ring (UV.x round it, UV.y up), drawn by FIRE_SHADER.
static func _fire_mesh() -> ArrayMesh:
	if _cache.has("fire"):
		return _cache["fire"]
	var b := K.Bag.new()
	b.use(["head"])
	b.group()
	b.paint(Color(1, 1, 1), 0.0)
	var segs := 64
	var rows := []
	var uvs := []
	for i in 4:
		var t := float(i) / 3.0
		var row := []
		var uvr := []
		for j in segs + 1:
			var ph := TAU * j / segs
			var rr := R - 0.002 + 0.006 * t
			row.append(Vector3(cos(ph) * rr, 0.006 + 0.05 * t, sin(ph) * rr))
			uvr.append(Vector2(float(j) / segs, t))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs)
	_cache["fire"] = b.commit_rigid()
	return _cache["fire"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 gold_col; uniform vec3 light_col; uniform vec3 dark_col; uniform vec3 steel_col; uniform vec3 steel_dark_col;
varying float pt;
varying vec2 uvv;
void vertex() {
	// turning slowly about its own upright
	float a = TIME * 0.22;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	NORMAL.xz = r * NORMAL.xz;
	pt = CUSTOM0.w;
	uvv = UV;
}
void fragment() {
	vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.6, rr.y);
	vec3 col = mix(gold_col, light_col, 0.2 + 0.4 * sky);
	float glow = 0.22;
	float metal = 0.45;
	float rough = 0.35;
	if (pt > 1.5) {
		// polished steel: the sky in it, a warm gleam toward the point (the fire's light)
		col = mix(steel_dark_col, steel_col, 0.25 + 0.75 * sky);
		col = mix(col, light_col, smoothstep(0.55, 1.0, uvv.y) * 0.3);
		glow = 0.08 + 0.18 * smoothstep(0.6, 1.0, uvv.y);
		metal = 0.6;
		rough = 0.22;
	} else if (pt > 0.5) {
		col = mix(dark_col, gold_col, 0.3 + 0.4 * sky);
		glow = 0.08;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	EMISSION = pow(max(col, vec3(0.0)), vec3(2.2)) * glow;
}
"""


# Soft tongues of white-gold fire rising off the ring: premultiplied, unshaded, no fog; the tongues drift round and
# swell slowly (each well under 1 Hz), their edges always soft (no hard cut to shimmer).
const FIRE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 core_col; uniform vec3 edge_col;
varying vec2 uvv;
void vertex() {
	float a = TIME * 0.22;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	uvv = UV;
}
uint hu(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h1(int i) { return float(hu(uint(i + 1000)) & 65535u) / 65535.0; }
// smooth 1D value noise round the ring (n cells, wrapping)
float vn(float x, int n) {
	float f = fract(x);
	int i = int(floor(x));
	float a = h1(((i % n) + n) % n);
	float b = h1((((i + 1) % n) + n) % n);
	f = f * f * (3.0 - 2.0 * f);
	return mix(a, b, f);
}
void fragment() {
	float u = uvv.x;
	float t = uvv.y;
	float tm = TIME;
	// the tongues: a height round the ring from two slow noises drifting opposite ways
	float h = 0.45 * vn(u * 24.0 + tm * 0.35, 24) + 0.35 * vn(u * 40.0 - tm * 0.5 + 7.0, 40) + 0.2;
	h *= 0.85 + 0.15 * sin(tm * 1.6 + u * 37.7);
	float body = 1.0 - smoothstep(h * 0.55, h, t);
	float a = body * (1.0 - smoothstep(0.0, 0.08, -t + 0.02)) * smoothstep(0.0, 0.12, t + 0.02);
	a *= 0.75;
	vec3 col = mix(core_col, edge_col, smoothstep(0.15, 0.85, t / max(h, 0.05)));
	vec3 lc = pow(max(col, vec3(0.0)), vec3(2.2)) * 0.95;
	ALBEDO = lc * a;
	ALPHA = a;
}
"""
