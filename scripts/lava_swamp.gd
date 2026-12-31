# The "Lava swamp" scenery (Ted, Dec 22, from the pictures he picked: "the central stump thing of K3, the bones, ribs, spines ... of J3
# mixed together for the swamp"): backdrop kind "lava_swamp", built by backdrop.gd's make() with all the other scenery.
# Past the walls the ground carries on as black mud and cracked grey crust with slow lava lying in every hollow, then more lava
# and less mud, out into the haze. Standing in it: burnt trunks with fire in their cracks, drowned trees, a few broken stumps the
# size of towers, ribs and backbones of things that sank there, small vents smoking. On the horizon, volcanoes with lava running down
# them, all their smoke on one wind (Dec 23). No water, nothing green, nothing alive.
# The trees and bones are swamp_pieces.gd's own, in their plainest cut (assets/swamp/*_far.res).
# Also here, shared with the "swamp" land kind (terrain.gd), so the map's ground and lava run on into the scenery's: GROUND (what
# the mud and crust look like) and lava_material().
# Looks only: no collision, no shadows. Every number is a first guess.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const Hellscape = preload("res://scripts/hellscape.gd")
const Pieces = preload("res://scripts/swamp_pieces.gd")
const MultiFill = preload("res://scripts/multi_fill.gd")

const LAVA_Y := -0.55         # the lava's level, here and on a swamp map's own land
const GROUND_OUT := 190.0     # m from the middle where the last of the mud has sunk
const CLEAR := 5.0            # nothing stands nearer the walls than this
# how much stands out there: [Low, Medium and High]
const TREES := [11, 20]
const DROWNED := [3, 10]       # dead swamp trees among the rest...
const GROVES := [1, 6]         # ...and groves of them out in the haze
const STUMPS := [2, 3]
const RIBS := [8, 14]
const SPINES := [2, 3]
const VENTS := [3, 6]
const BUBBLES := 22
# (The mud, lava, trees and bones take the map's own fog, all of it: with a FOG of their own they missed the fog that hangs in the air
# on High, and the map's square stood out darker than the ground round it.)
const HAZE := 0.7             # the bubbles' share of the map's fog

# What a swamp's ground looks like at p (world x and z), `up` metres over the lava, slope s (1 - the normal's y), px metres to a pixel:
# black mud down by the lava with its edge glowing, plates of cracked grey crust above that, pale ash on the rises, dark rock where
# it's steep. c: linear colour; h: relief (m); em: its glow.
const GROUND := """
float sw_h(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float sw_n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sw_h(i), sw_h(i + vec2(1.0, 0.0)), f.x), mix(sw_h(i + vec2(0.0, 1.0)), sw_h(i + vec2(1.0, 1.0)), f.x), f.y);
}
// [how far from the nearest crack, which plate 0..1]
vec2 sw_plate(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0, d2 = 9.0, id = 0.0;
	for (int k = 0; k < 9; k++) {
		vec2 g = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
		float a = sw_h(i + g);
		vec2 o = vec2(a, sw_h(i + g + 61.0)) * 0.76 + 0.12;
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; id = fract(a * 57.0); } else if (d < d2) { d2 = d; }
	}
	return vec2(d2 - d1, id);
}
void sw_ground(vec2 p, float up, float s, float px, out vec3 c, out float h, out vec3 em) {
	float n = sw_n(p * 0.5) * 0.6 + sw_n(p * 1.7 + 3.0) * 0.4;
	float fine = 1.0 - smoothstep(0.03, 0.15, px);
	float f = mix(0.5, sw_n(p * 6.3) * 0.55 + sw_n(p * 15.0) * 0.45, fine);
	// mud, half set
	c = vec3(0.0165, 0.0125, 0.0112) * (0.7 + 0.9 * n) * (0.7 + 0.6 * f);
	h = n * 0.05 + f * 0.012;
	// the crust, broken into plates
	vec2 q = p * 0.92 + (vec2(n, sw_n(p * 0.5 + 7.0)) - 0.5) * 0.9;
	vec2 k = sw_plate(q);
	float aa = px * 0.92;
	float gap = 1.0 - smoothstep(0.035, 0.10 + aa * 1.5, k.x);
	gap = mix(gap, 0.2, smoothstep(0.2, 0.7, aa));
	vec3 crust = mix(vec3(0.105, 0.091, 0.083), vec3(0.205, 0.182, 0.165), k.y * 0.65 + n * 0.35) * (0.66 + 0.68 * f);
	crust *= 1.0 + 0.25 * smoothstep(0.08, 0.16, k.x) * smoothstep(0.34, 0.16, k.x);
	crust *= 1.0 - 0.82 * gap;
	float plated = smoothstep(0.20, 0.46, up + (n - 0.5) * 0.34);
	c = mix(c, crust, plated);
	h = mix(h, smoothstep(0.02, 0.17, k.x) * 0.03 + f * 0.008 + n * 0.02, plated);
	// ash drifted over the rises, in low ripples laid by the wind; the crust shows through where it lies thin
#ifdef LOW
	float drift = f;
#else
	float drift = sw_n(vec2(p.x * 0.9 + p.y * 0.5 + n * 2.0, (p.y - p.x * 0.55) * 3.3 + f * 0.6));
#endif
	float ash = smoothstep(1.0, 2.0, up + (n - 0.5) * 0.9);
	ash = smoothstep(0.30, 0.55, ash + (drift - 0.5) * 0.55 + (f - 0.5) * 0.5) * 0.92;
	c = mix(c, vec3(0.225, 0.205, 0.19) * (0.50 + 0.45 * f + 0.5 * drift), ash);
	h = mix(h, 0.018 + f * 0.014 + n * 0.04 + drift * 0.022, ash);
	// bare rock where it's steep
	float bare = smoothstep(0.20, 0.34, s + (n - 0.5) * 0.08);
	float bands = sw_n(vec2(up * 3.4 + n * 2.0, p.x * 0.35 + p.y * 0.35));
	c = mix(c, vec3(0.062, 0.052, 0.048) * (0.55 + 0.9 * bands) * (0.8 + 0.4 * f), bare);
	h = mix(h, bands * 0.05 + f * 0.012, bare);
	// (no relief finer than a pixel: along the cracks of a slope seen nearly edge-on it came out as rows of black dots)
	h = mix(h, 0.03, smoothstep(0.015, 0.06, px));
	// by the lava: scorched, and glowing right at the edge and up the lowest cracks
	float shore = 1.0 - smoothstep(0.0, 0.26, up + (n - 0.5) * 0.12);
	c *= 1.0 - 0.6 * shore;
	float low = (1.0 - smoothstep(0.3, 0.72, up)) * plated * gap * smoothstep(0.45, 0.65, sw_n(p * 0.23 + 11.0));
	em = vec3(1.0, 0.10, 0.012) * (shore * shore * (0.25 + 0.55 * f) + low * 0.8);
}
"""

const GROUND_SHADER := """
shader_type spatial;
uniform float lava_y = -0.55;
varying vec3 wp;
varying float slope;
//GROUND
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	slope = 1.0 - NORMAL.y;
}
void fragment() {
	vec3 c; float h; vec3 em;
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	sw_ground(wp.xz, wp.y - lava_y, slope, px, c, h, em);
	c = mix(c, pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)), clamp(1.0 - COLOR.a, 0.0, 1.0));   // (the map's own floor, run out from the walls)
	ALBEDO = c;
	EMISSION = em * COLOR.a;
	ROUGHNESS = 0.95;
	SPECULAR = 0.3;
	AO = clamp(0.55 + h * 30.0, 0.0, 1.0);   // (as terrain.gd shades the map's own land: no seam at the walls)
	AO_LIGHT_AFFECT = 0.3;
}
"""

# The trees and bones out there: their own colours, fire in the wood's cracks (CUSTOM0.w), lit red from under by the lava.
const THING_SHADER := """
shader_type spatial;
render_mode specular_disabled;
uniform float lava_y = -0.55;
uniform float fire = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 wp;
varying float burn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	burn = CUSTOM0.w * fire;
}
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * tint;
	float e = smoothstep(0.42, 0.85, burn);
	float under = exp(-max(wp.y - lava_y, 0.0) * 0.32);
	ALBEDO = c * (1.0 - 0.6 * e);
	EMISSION = mix(vec3(0.7, 0.05, 0.006), vec3(1.0, 0.17, 0.02), e) * e * 0.9 + c * vec3(1.0, 0.17, 0.03) * under * 1.3;
	ROUGHNESS = 0.95;
}
"""

static var _shaders := {}


static func _low() -> bool:
	return Graphics.quality <= 0


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = sh
	return _shaders[key]


# What the swamp's lava looks like from a few steps off (put into the shader below, which has only smooth colour there): the crust lies in
# broken plates with wrinkled skin, thin glowing cracks and a hot edge, and the open lava between them has dark scum pulled out in ropes.
# Gone where it would be finer than a pixel, and not on Low.
const LAVA_SKIN := """
	if (detail > 0.5) {
		float close = 1.0 - smoothstep(0.10, 0.45, px * cell * 0.5);
		vec2 q = p + w * 2.2;
		float a = vn(q * 1.15 + id * 13.0);
		float b = vn(q * 3.1 + a * 2.0);
		float rope = abs(vn(vec2(dot(q, vec2(0.8, 0.6)) * 0.9 + a * 2.6, dot(q, vec2(-0.6, 0.8)) * 3.4 + b * 0.8) + t * 0.006) * 2.0 - 1.0);
		float grain = vn(p * 11.0);
		cr *= mix(1.0, 0.45 + 1.0 * rope + 0.45 * (grain - 0.5) + 0.35 * b, close);
		float split = (1.0 - smoothstep(0.012, 0.05, abs(a - 0.5))) * smoothstep(0.35, 0.6, b);
		crust *= 1.0 - 0.85 * split * close * smoothstep(0.14, 0.3, inner);
		float edge = smoothstep(0.02, 0.10, inner) * (1.0 - smoothstep(0.10, 0.16, inner)) * smoothstep(cover + 0.04, cover - 0.04, id);
		float scum = smoothstep(0.42, 0.78, a * 0.6 + rope * 0.4) * smoothstep(0.30, 0.75, b * 0.6 + grain * 0.4);
		molten = mix(molten, vec3(0.36, 0.035, 0.01), scum * 0.75 * close * (1.0 - far));
		molten = mix(molten, vec3(1.0, 0.50, 0.10), edge * 0.8 * close);
	}
"""

# The hellscape's lava sea, set for a swamp: more of it crusted over, no hot band under a cliff (there is none), molten well out past
# the map. Flat, opaque, at LAVA_Y. `hole`: it stays out of a square this far from the middle (a land map draws its own there).
static func lava_shader() -> Shader:
	return _shader("lava", Hellscape.LAVA_SHADER.replace("\r\n", "\n")   # (as Windows checks the file out)
			.replace("uniform float detail = 1.0;", "uniform float detail = 1.0;\nuniform float hole = 0.0;")
			.replace("	vec2 p = wp.xz;\n", "	if (max(abs(wp.x), abs(wp.z)) < hole) { discard; }\n	vec2 p = wp.xz;\n")
			.replace("+ 0.25 * (1.0 - smoothstep(0.0, 3.0, d))", "+ 0.02")
			.replace("mix(0.24, 0.0, far)", "mix(0.46, 0.0, far)")
			.replace("mix(2.4, 6.5, far)", "mix(3.6, 6.5, far)")
			.replace("float raft = smoothstep(0.1, 0.3 + px, inner);", "float raft = smoothstep(0.1, 0.15 + px, inner);")
			.replace("raft * mix(0.55, 1.0, smoothstep(0.3, 0.7, inner));", "raft * mix(0.8, 1.0, smoothstep(0.2, 0.5, inner));")
			.replace("	float glow = 1.0 - crust;\n", LAVA_SKIN + "	float glow = 1.0 - crust;\n")
			.replace("vec3(1.0, 0.38, 0.04), smoothstep(0.35, 0.8, heat)", "vec3(0.93, 0.25, 0.03), smoothstep(0.35, 0.95, heat)")
			.replace("vec3(1.0, 0.72, 0.2), smoothstep(0.85, 1.15, heat)", "vec3(1.0, 0.46, 0.08), smoothstep(0.82, 1.1, heat)")
			.replace("mix(1.25, 0.95, far)", "mix(1.05, 0.7, far)")
			.replace("	FOG = vec4(haze, 1.0 - exp(-haze_density * length(VERTEX)));\n", "	float gone = smoothstep(70.0, 310.0, length(p));   // (sinks into the haze on the far shore)\n	ALBEDO *= 1.0 - gone;\n	float fogged = 1.0 - exp(-haze_density * length(VERTEX));   // (what the map's own fog still lays over this: it ends in the sky's colour all the same)\n	EMISSION = mix(EMISSION, haze * (vec3(1.55, 1.32, 1.0) - fogged) / max(1.0 - fogged, 0.002), gone);\n"))


static func lava_material(hole := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = lava_shader()
	m.set_shader_parameter("plat", 60.0)
	m.set_shader_parameter("moat", 30.0)
	m.set_shader_parameter("hole", hole)
	m.set_shader_parameter("detail", 0.0 if _low() else 1.0)
	return m


# The scenery, into `n` (see hellscape.gd's build: the same arguments).
static func build(n: Node3D, half: float, rng: RandomNumberGenerator, ground: Color, hole: float, B) -> void:
	var low := _low()
	var q := 0 if low else 1
	var s := rng.randi()
	var sq := half + 1.0 if hole <= 0.0 else hole
	var haze = B.Haze.new()
	haze.name = "Haze"
	n.add_child(haze)
	var hum: FastNoiseLite = B._noise(s + 1, 0.030, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 4)
	var chan: FastNoiseLite = B._noise(s + 2, 0.014, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var y0 := -0.02 if hole <= 0.0 else -0.06
	var height := func(x: float, z: float) -> float:
		var past := maxf(absf(x), absf(z)) - sq
		var r := Vector2(x, z).length()
		var v := hum.get_noise_2d(x, z)
		var land := -0.35 + v * 3.4 + maxf(v - 0.12, 0.0) * 5.0
		var river := smoothstep(0.16, 0.06, absf(chan.get_noise_2d(x, z)))
		var h := lerpf(land, LAVA_Y - 0.7, river)
		h = lerpf(y0, h, smoothstep(2.0, 11.0, past))
		return h - smoothstep(GROUND_OUT * 0.5, GROUND_OUT, r) * 4.0
	_ground(n, sq, ground, hole <= 0.0, low, height)
	var lava := MeshInstance3D.new()
	lava.name = "Lava"
	var lp := PlaneMesh.new()
	lp.size = Vector2(2200, 2200)
	lava.mesh = lp
	var lm := lava_material(sq + 1.7 if hole > 0.0 else 0.0)   # (the land runs on 1.5 m past `hole`, over this one's edge)
	lava.material_override = lm
	lava.position.y = LAVA_Y
	n.add_child(lava)
	haze.mats.append([lm, 1.0])
	var vents: Array = _things(n, half, sq, rng, q, height)
	if not low:
		_bubbles(n, sq, rng, height, haze)
	_horizon(n, rng, low, haze, vents, B)


# The mud: rings from the walls out to where it has all sunk, close together near the map.
static func _ground(n: Node3D, sq: float, floor_c: Color, flat: bool, low: bool, height: Callable) -> void:
	var around := 136 if low else 216      # (a multiple of 8: the square's corners fall on a ray)
	var radial := 15 if low else 26
	var dirs := []
	for j in around:
		dirs.append(Vector2(cos(TAU * j / around), sin(TAU * j / around)))
	var pts := []
	for i in radial + 1:
		var k := pow(float(i) / radial, 1.75)
		var row := []
		for j in around:
			var d: Vector2 = dirs[j]
			var r0: float = sq / maxf(absf(d.x), absf(d.y))
			var r := lerpf(r0, GROUND_OUT, k)
			row.append(Vector3(d.x * r, height.call(d.x * r, d.y * r), d.y * r))
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in radial:
		for j in around:
			var j1 := (j + 1) % around
			var q := [pts[i][j], pts[i + 1][j], pts[i + 1][j1], pts[i][j1]]
			for tri: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				if tri[0].y < LAVA_Y - 0.25 and tri[1].y < LAVA_Y - 0.25 and tri[2].y < LAVA_Y - 0.25:
					continue   # (all under the lava)
				for p: Vector3 in tri:
					var past := maxf(absf(p.x), absf(p.z)) - sq
					st.set_color(Color(floor_c.r, floor_c.g, floor_c.b, smoothstep(0.2, 3.5, past) if flat else 1.0))
					st.add_vertex(p)
	st.generate_normals()
	st.index()
	var mi := MeshInstance3D.new()
	mi.name = "Mud"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = _shader("ground_low" if low else "ground", GROUND_SHADER.replace("//GROUND", ("#define LOW\n" if low else "") + GROUND))
	m.set_shader_parameter("lava_y", LAVA_Y)
	mi.material_override = m
	n.add_child(mi)


static func _thing_mat(bone: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader("thing", THING_SHADER)
	m.set_shader_parameter("lava_y", LAVA_Y)
	m.set_shader_parameter("fire", 0.0 if bone else 1.0)
	m.set_shader_parameter("tint", Color(0.86, 0.80, 0.74) if bone else Color(0.95, 0.92, 0.95))
	return m


# One MultiMesh a kind: `at` a list of Transform3D.
static func _many(n: Node3D, name: String, mesh: Mesh, at: Array, mat: Material) -> void:
	if at.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	var put_in := MultiFill.of(mm)
	for i in at.size():
		put_in.set_instance_transform(i, at[i])
	put_in.done()
	var mi := MultiMeshInstance3D.new()
	mi.name = name
	mi.multimesh = mm
	mi.material_override = mat
	mi.set_meta("at", at.map(func(x: Transform3D): return x.origin))   # (for the test: headless, a MultiMesh forgets)
	n.add_child(mi)


static func _things(n: Node3D, half: float, sq: float, rng: RandomNumberGenerator, q: int, height: Callable) -> Array:
	var taken := []      # [where, how far round it is spoken for]
	var spot := func(near: float, far: float, room: float) -> Vector3:
		# near, far: m past the walls
		var best := Vector3.INF
		for tries in 24:
			var a := rng.randf() * TAU
			var d := Vector2(cos(a), sin(a))
			var r: float = sq / maxf(absf(d.x), absf(d.y)) + lerpf(near, far, sqrt(rng.randf()))
			var p := d * r
			var ok := true
			for t: Array in taken:
				if (t[0] as Vector2).distance_to(p) < float(t[1]) + room:
					ok = false
					break
			if ok:
				taken.append([p, room])
				best = Vector3(p.x, maxf(height.call(p.x, p.y), LAVA_Y - 0.1), p.y)
				break
		return best
	var stand := func(at: Vector3, yaw: float, k: float, lean := 0.0, sink := 0.15) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3.ONE * k), at - Vector3(0, sink * k, 0))
	# the biggest first: what's left of trees as big as the one in the middle, or bigger
	var stumps := []
	for i in STUMPS[q]:
		var p: Vector3 = spot.call(70.0 + 12.0 * i, 110.0 + 22.0 * i, 26.0)
		if p != Vector3.INF:
			stumps.append(stand.call(p, rng.randf() * TAU, rng.randf_range(1.5, 2.7)))
	var spines := []
	for i in SPINES[q]:
		var p: Vector3 = spot.call(16.0 + 22.0 * i, 34.0 + 26.0 * i, 12.0)
		if p != Vector3.INF:
			spines.append(stand.call(p, rng.randf() * TAU, rng.randf_range(1.5, 2.6)))
	var cages := []
	for i in 1:
		var p: Vector3 = spot.call(30.0, 55.0, 16.0)
		if p != Vector3.INF:
			cages.append(stand.call(p, rng.randf() * TAU, rng.randf_range(1.7, 2.3)))
	# ribs stand in twos and threes, all curling the same way
	var ribs := []
	while ribs.size() < RIBS[q]:
		var p: Vector3 = spot.call(CLEAR + 3.0, 85.0, 9.0)
		if p == Vector3.INF:
			break
		var yaw := rng.randf() * TAU
		var k := rng.randf_range(1.2, 2.5)
		for j in rng.randi_range(2, 3):
			var o := Vector3(sin(yaw), 0, cos(yaw)) * j * 2.1 * k
			var y := maxf(height.call(p.x + o.x, p.z + o.z), LAVA_Y - 0.1)
			if maxf(absf(p.x + o.x), absf(p.z + o.z)) > sq + CLEAR:
				ribs.append(stand.call(Vector3(p.x + o.x, y, p.z + o.z), yaw + rng.randf_range(-0.15, 0.15), k * (1.0 - 0.12 * j), rng.randf_range(-0.12, 0.12), 0.75))
	var snags := []
	var splits := []
	for i in TREES[q]:
		var p: Vector3 = spot.call(CLEAR, 105.0, 4.5)
		if p != Vector3.INF:
			(splits if rng.randf() < 0.35 else snags).append(stand.call(p, rng.randf() * TAU, rng.randf_range(0.95, 2.1), rng.randf_range(-0.09, 0.09)))
	var drowned := []
	for i in DROWNED[q]:
		var p: Vector3 = spot.call(CLEAR + 4.0, 120.0, 3.0)
		if p != Vector3.INF:
			drowned.append(stand.call(p, rng.randf() * TAU, rng.randf_range(0.6, 1.4), rng.randf_range(-0.12, 0.12)))
	for i in GROVES[q]:
		var a: float = TAU * (i + rng.randf_range(0.1, 0.9)) / GROVES[q]
		var at := Vector2(cos(a), sin(a)) * rng.randf_range(170.0, 265.0)
		for k in rng.randi_range(3, 5):
			var p := at + Vector2(rng.randf_range(-26.0, 26.0), rng.randf_range(-26.0, 26.0))
			drowned.append(stand.call(Vector3(p.x, LAVA_Y, p.y), rng.randf() * TAU, rng.randf_range(1.5, 2.9), rng.randf_range(-0.08, 0.08)))
	# vents: small cones of spat-out rock with fire in the mouth, and the smoke going up from it
	var vents := []
	var mouths := []
	for i in VENTS[q]:
		var p: Vector3 = spot.call(48.0 + 9.0 * i, 78.0 + 12.0 * i, 12.0)
		if p != Vector3.INF:
			var k := rng.randf_range(0.85, 1.5)
			vents.append(stand.call(Vector3(p.x, LAVA_Y, p.z), rng.randf() * TAU, k))
			mouths.append(Vector3(p.x, LAVA_Y + 5.6 * k, p.z))
	var wood := _thing_mat(false)
	var bone := _thing_mat(true)
	_many(n, "Stumps", load(Pieces.DIR + "swamp_stump_far.res"), stumps, wood)
	_many(n, "Snags", load(Pieces.DIR + "swamp_tree_snag_far.res"), snags, wood)
	_many(n, "SplitTrunks", load(Pieces.DIR + "swamp_tree_split_far.res"), splits, wood)
	_many(n, "Drowned", _drowned(), drowned, wood)
	_many(n, "Spines", load(Pieces.DIR + "bone_spine_far.res"), spines, bone)
	_many(n, "Ribs", load(Pieces.DIR + "bone_rib_far.res"), ribs, bone)
	_many(n, "RibCage", load(Pieces.DIR + "bone_ribcage_far.res"), cages, bone)
	_many(n, "Vents", _vent_mesh(), vents, wood)
	return mouths


static var _vent: ArrayMesh


# A vent about 6 m tall: a lumpy cone, its rim broken, its throat burning.
static func _vent_mesh() -> ArrayMesh:
	if _vent != null:
		return _vent
	var hum := FastNoiseLite.new()
	hum.seed = 31
	hum.frequency = 1.0
	hum.fractal_octaves = 3
	var prof := [[6.2, -0.8, 0.0], [4.1, 1.0, 0.0], [2.7, 2.9, 0.0], [1.9, 4.6, 0.12], [1.35, 6.0, 0.45], [0.85, 5.5, 1.0], [0.2, 4.4, 1.0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var put := func(i: int, j: int) -> void:
		var a := TAU * (j % 14) / 14.0
		var d := Vector2(cos(a), sin(a))
		var r: float = prof[i][0] * (1.0 + hum.get_noise_3d(d.x * 1.6, i * 0.5, d.y * 1.6) * 0.55)
		var y: float = prof[i][1] + hum.get_noise_3d(d.x * 1.4 + 9.0, i * 0.3, d.y * 1.4) * (1.3 if i in [3, 4, 5] else 0.5)
		var k := 0.75 + hum.get_noise_3d(d.x * 4.0, i * 1.7, d.y * 4.0) * 0.6
		st.set_color(Color(0.17 * k, 0.145 * k, 0.14 * k))
		st.set_custom(0, Color(0, 0, 0, prof[i][2]))
		st.set_smooth_group(0)
		st.add_vertex(Vector3(d.x * r, y, d.y * r))
	for i in prof.size() - 1:
		for j in 14:
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				put.call(e[0], e[1])
	st.generate_normals()
	_vent = st.commit()
	return _vent


static var _drowned_mesh: ArrayMesh


# A drowned swamp tree, long dead: about 14 m, a flared foot, a crooked trunk, bare limbs that fork and claw at the air.
static func _drowned() -> ArrayMesh:
	if _drowned_mesh != null:
		return _drowned_mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 1223
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom(0, Color(0, 0, 0, 0))
	# a round bar along `line` ([where, how thick] a point)
	var bar := func(line: Array, sides: int) -> void:
		for i in line.size() - 1:
			var a: Vector3 = line[i][0]
			var b: Vector3 = line[i + 1][0]
			var t := (b - a).normalized()
			var u := t.cross(Vector3(0.31, 0.1, 0.94)).normalized()
			var v := t.cross(u)
			for k in sides:
				var d0 := u * cos(TAU * k / sides) + v * sin(TAU * k / sides)
				var d1 := u * cos(TAU * (k + 1) / sides) + v * sin(TAU * (k + 1) / sides)
				var quad := [[a + d0 * line[i][1], d0], [b + d0 * line[i + 1][1], d0], [b + d1 * line[i + 1][1], d1], [a + d1 * line[i][1], d1]]
				for e: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(Color(0.16, 0.135, 0.13))
					st.set_normal(quad[e][1])
					st.add_vertex(quad[e][0])
	bar.call([[Vector3(0, -0.8, 0), 1.25], [Vector3(0.05, 0.7, 0), 0.62], [Vector3(0.25, 3.2, 0.1), 0.40], [Vector3(-0.15, 6.6, 0.3), 0.31], [Vector3(0.35, 9.8, 0.05), 0.19], [Vector3(0.6, 14.2, 0.2), 0.02]], 5)
	for i in 6:
		var y := 4.6 + i * 1.45
		var a := i * 2.4 + rng.randf_range(-0.4, 0.4)
		var d := Vector3(cos(a), 0, sin(a))
		var long := (4.6 - i * 0.48) * rng.randf_range(0.8, 1.2)
		var from := Vector3(0.05, y, 0.18)
		var elbow := from + d * long * 0.55 + Vector3.UP * long * rng.randf_range(0.05, 0.22)
		var side := Vector3(-d.z, 0, d.x) * rng.randf_range(-0.5, 0.5)
		bar.call([[from, 0.17 - i * 0.012], [elbow, 0.10], [elbow + (d * 0.4 + side + Vector3.UP * 0.75) * long * 0.62, 0.012]], 3)
		bar.call([[elbow, 0.07], [elbow + (d * 0.75 - side + Vector3.UP * rng.randf_range(-0.35, 0.2)) * long * 0.45, 0.012]], 3)
	_drowned_mesh = st.commit()
	return _drowned_mesh


# Bubbles in the lava near the map (the hellscape's), where it's open.
static func _bubbles(n: Node3D, sq: float, rng: RandomNumberGenerator, height: Callable, haze) -> void:
	var spots := []
	for tries in 600:
		if spots.size() >= BUBBLES:
			break
		var p := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * (sq + 45.0)
		if maxf(absf(p.x), absf(p.y)) < sq + 4.0:
			continue
		var open := true
		for o: Vector2 in [Vector2.ZERO, Vector2(1.6, 0), Vector2(-1.6, 0), Vector2(0, 1.6), Vector2(0, -1.6)]:
			open = open and height.call(p.x + o.x, p.y + o.y) < LAVA_Y - 0.15
		if open:
			spots.append(p)
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Hellscape._dome_mesh()
	mm.instance_count = spots.size()
	var put_in := MultiFill.of(mm)
	for i in spots.size():
		put_in.set_instance_transform(i, Transform3D(Basis(), Vector3(spots[i].x, LAVA_Y, spots[i].y)))
		put_in.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(6.0, 12.0), rng.randf_range(0.35, 0.8), rng.randf()))
	put_in.done()
	var mi := MultiMeshInstance3D.new()
	mi.name = "LavaBubbles"
	mi.multimesh = mm
	mi.extra_cull_margin = 3.0
	var m := ShaderMaterial.new()
	m.shader = Hellscape._shader("bubble", Hellscape.BUBBLE_SHADER)
	mi.material_override = m
	n.add_child(mi)
	haze.mats.append([m, HAZE])


# ---------------------------------------------------------------- the horizon
# Ted, Dec 23, of the round billows that lay there: "I have no idea what the big blobby things in the background are." So: volcanoes, dark in
# the haze with fire at the rim and lava down their sides, smoke drifting off them and out of the vents in the swamp, all on one wind.
# These do their own haze (no FOG and no light on them: the same look on every setting). `haze` is the fog's colour as seen; times SKY it
# is the sky's own colour at the horizon (graphics.gd SWAMP_LOOK), by day and by night.

const WIND := Vector2(0.86, 0.51)      # which way the smoke leans (x, z)
# [degrees round from +x toward +z, m from the middle, m tall]: one over the great stump's shoulder from each way in
const VOLCANOES := [[-63.0, 430.0, 142.0], [-121.0, 540.0, 92.0], [-174.0, 455.0, 122.0], [117.0, 530.0, 98.0], [58.0, 440.0, 134.0], [3.0, 540.0, 104.0]]
const FAR_HEAD := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled//MODE;
uniform vec3 haze = vec3(0.36, 0.125, 0.075);
uniform float haze_density = 0.0045;
uniform float detail = 1.0;
const vec3 SKY = vec3(1.55, 1.32, 1.0);
float hv(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + vec2(1.0, 0.0)), f.x), mix(hv(i + vec2(0.0, 1.0)), hv(i + vec2(1.0, 1.0)), f.x), f.y);
}
"""

# UV: round it (0..1), up it (0 at the foot, 1 at the rim, more inside); UV2: its own dice, how tall (m).
const VOLCANO_SHADER := """
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}
void fragment() {
	vec3 air = haze * SKY;
	float v = UV.y;
	float down = (1.0 - v) * UV2.y;                                   // m below the rim
	float dist = length(wp - CAMERA_POSITION_WORLD);
	// rock: darker in the gullies, a little light from the sky on what faces up and away from the swamp
	float g = vn(vec2(UV.x * 46.0, v * 5.0 + UV2.x * 90.0)) * 0.6 + vn(vec2(UV.x * 120.0, v * 14.0)) * 0.4;
	vec3 c = air * vec3(0.10, 0.115, 0.17) * (0.55 + 0.9 * g) * (0.75 + 0.5 * clamp(wn.y, 0.0, 1.0) + 0.35 * clamp(dot(wn.xz, -vec2(0.86, 0.51)), 0.0, 1.0));
	// lava: four streams that wind down from the rim, wide at the foot, crusting over as they go
	float hot = 0.0;
	for (int k = 0; k < 4; k++) {
		float fk = float(k);
		float d1 = hv(vec2(fk * 7.0 + 1.0, UV2.x * 977.0));
		float d2 = hv(vec2(fk * 7.0 + 4.0, UV2.x * 977.0));
		float at = (fk + 0.15 + 0.7 * d1) / 4.0 + (sin(down * 0.055 + d1 * 20.0) * 0.016 + sin(down * 0.16 + d2 * 9.0) * 0.006) * smoothstep(0.0, 20.0, down);
		float x = abs(fract(UV.x - at + 0.5) - 0.5);
		float reach = mix(0.35, 1.0, d2);
		float w = mix(0.006, 0.012, 1.0 - v) * (0.7 + 0.6 * d1) * (1.0 - smoothstep(reach * 0.6, reach, 1.0 - v));
		float run = vn(vec2(UV.x * 160.0, down * 0.09 - TIME * 0.10 + d1 * 30.0));
		float aa = fwidth(UV.x) * 1.2;
		hot = max(hot, (1.0 - smoothstep(w * 0.45, w + min(aa, 0.02), x)) * (0.45 + 0.75 * run) * (1.0 - 0.55 * smoothstep(0.0, reach, 1.0 - v)) * step(v, 1.01));
	}
	float ragged = (vn(vec2(UV.x * 90.0, 3.0)) - 0.5) * 0.035;
	float rim = (smoothstep(0.975, 1.005, v + ragged) * 0.55 + smoothstep(1.0, 1.06, v) * 0.45) * (0.6 + 0.4 * vn(vec2(UV.x * 30.0, TIME * 0.15)));
	c += vec3(0.30, 0.045, 0.008) * smoothstep(0.72, 1.0, v) * (0.4 + 0.8 * g);     // (the rock by the rim catches the glow)
	c *= 1.0 - 0.6 * clamp(hot, 0.0, 1.0);
	vec3 fire = mix(vec3(0.75, 0.06, 0.006), vec3(1.25, 0.36, 0.05), smoothstep(0.25, 1.0, max(hot, rim))) * max(hot, rim);
	// the air between: thick at the foot, thinner up the slopes
	float hz = 1.0 - (1.0 - 0.42 * smoothstep(300.0, 640.0, dist) - 0.06) * exp(-max(haze_density - 0.0045, 0.0) * dist * 0.2);
	hz = mix(hz, 1.0, exp(-max(wp.y, 0.0) / 19.0) * 0.94);
	// (the sky darkens above the horizon, and the air in front of the peaks with it: they stood out pale in rain and fog)
	air *= 1.0 - 0.42 * smoothstep(0.03, 0.28, (wp.y - CAMERA_POSITION_WORLD.y) / dist);
	ALBEDO = mix(c, air, hz) + fire * (1.0 - hz) * 1.5;
}
"""

# Smoke going up: a strip that turns to face you round its own upright line, bent over by the wind. UV.y: 0 at the vent to 1 where it is gone.
# INSTANCE_CUSTOM: its own dice, how far over the wind takes it (m), how wide it opens (m), how fast it climbs.
const PLUME_SHADER := """
varying float seed;
varying float quick;
varying float wide;
varying float far_;
varying float slim;      // how tall for its width
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float tall = length(MODEL_MATRIX[1].xyz);
	float t = UV.y;
	seed = INSTANCE_CUSTOM.x;
	quick = INSTANCE_CUSTOM.w;
	slim = tall / INSTANCE_CUSTOM.z;
	vec2 to = at.xz - CAMERA_POSITION_WORLD.xz;
	far_ = length(to);
	to /= max(far_, 0.01);
	wide = 0.10 + 0.90 * pow(max(t, 0.0), 0.8);
	float bend = INSTANCE_CUSTOM.y * pow(max(t, 0.0), 1.55) + sin(t * 5.0 - TIME * 0.11 + seed * 40.0) * INSTANCE_CUSTOM.z * 0.10 * t;
	vec3 p = at + vec3(0.0, t * tall, 0.0);
	p.xz += vec2(0.86, 0.51) * bend + vec2(-to.y, to.x) * (UV.x * 2.0 - 1.0) * INSTANCE_CUSTOM.z * wide;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}
float puff(vec2 p) {      // rounded lumps with creases between
	float a = abs(vn(p) * 2.0 - 1.0) * 0.55 + abs(vn(p * 2.1 + 7.3) * 2.0 - 1.0) * 0.28;
	if (detail > 0.5) {
		a += abs(vn(p * 4.3 + 3.1) * 2.0 - 1.0) * 0.17;
	} else {
		a += 0.08;
	}
	return a;
}
void fragment() {
	float t = UV.y;
	float u = UV.x * 2.0 - 1.0;
	// (its lumps swell as it opens out: up is counted in widths)
	vec2 q = vec2(u * 1.25 + seed * 60.0, (log(0.12 + t) - TIME * 0.05 * quick) * 1.15 * slim);
	q.x += (vn(q * 0.8 + 20.0) - 0.5) * 0.9;
	float n = puff(q);
	float body = 1.0 - u * u;
	float a = smoothstep(0.16, 0.62, body * 1.05 - (1.0 - n) * 0.74 + 0.10);
	a *= (1.0 - smoothstep(0.35, 1.0, t)) * smoothstep(0.0, 0.02, t);
	a *= mix(0.95, 0.75, smoothstep(0.0, 0.5, t));
	vec3 air = haze * SKY;
	float shade = 0.5;
	if (detail > 0.5) {
		shade = clamp(0.5 + (n - puff(q + vec2(0.16, -0.12))) * 1.6, 0.0, 1.0);
	}
	vec3 c = air * mix(vec3(0.20, 0.23, 0.32), vec3(0.62, 0.66, 0.74), shade * (0.35 + 0.65 * n));
	c = mix(c, vec3(0.95, 0.22, 0.035) * (0.35 + 0.9 * n), exp(-t * 13.0));      // (lit from the vent)
	float hz = clamp(0.62 * smoothstep(60.0, 560.0, far_) + 0.25 * t, 0.0, 0.85);
	hz = 1.0 - (1.0 - hz) * exp(-max(haze_density - 0.0045, 0.0) * far_ * 0.2);
	ALBEDO = mix(c, air, hz) * (1.0 - 0.35 * smoothstep(0.1, 1.0, t));     // (into the darker sky higher up)
	ALPHA = a * (1.0 - 0.5 * hz * hz);
}
"""

# The bank of haze the far shore stands in, thick on the lava and gone a little way up.
const MIST_SHADER := """
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float a = 1.0 - UV.y;
	if (detail > 0.5) {
		float at = UV.x * 240.0;
		a -= (vn(vec2(at * 0.22 + TIME * 0.012, UV.y * 2.5)) - 0.4) * 0.55 * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
	}
	ALBEDO = haze * SKY;
	ALPHA = smoothstep(0.0, 0.85, a) * 0.97;
}
"""


static func _far_mat(key: String, code: String, mode: String, haze) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(key, FAR_HEAD.replace("//MODE", mode) + code)
	m.set_shader_parameter("detail", 0.0 if _low() else 1.0)
	haze.mats.append([m, 1.0])
	return m


static func _horizon(n: Node3D, rng: RandomNumberGenerator, low: bool, haze, vents: Array, B) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plumes := []      # [where, how tall, how far over, how wide, how fast]
	for v: Array in VOLCANOES:
		var a := deg_to_rad(v[0])
		var at := Vector3(cos(a) * v[1], LAVA_Y - 2.0, sin(a) * v[1])
		var rim := _volcano(st, at, v[2], rng.randi(), low, B)
		plumes.append([rim, v[2] * rng.randf_range(0.85, 1.15), v[2] * rng.randf_range(1.0, 1.4), v[2] * rng.randf_range(0.55, 0.7), 0.6])
	_ridge(st, rng.randi(), low, B)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Volcanoes"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _far_mat("volcano", VOLCANO_SHADER, "", haze)
	n.add_child(mi)
	for p: Vector3 in vents:
		plumes.append([p, rng.randf_range(46.0, 74.0), rng.randf_range(20.0, 36.0), rng.randf_range(8.0, 13.0), 1.0])
	_plumes(n, plumes, rng, haze)
	var belt := CylinderMesh.new()
	belt.top_radius = 300.0
	belt.bottom_radius = 300.0
	belt.height = 34.0
	belt.radial_segments = 48
	belt.rings = 0
	belt.cap_top = false
	belt.cap_bottom = false
	var mist := MeshInstance3D.new()
	mist.name = "Mist"
	mist.mesh = belt
	mist.position.y = LAVA_Y + 16.0
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.material_override = _far_mat("mist", MIST_SHADER.replace("1.0 - UV.y;", "clamp(UV.y * 2.0, 0.0, 1.0);"), ", cull_disabled, depth_draw_never", haze)
	mist.material_override.render_priority = -101      # (first of all the see-through things: it is behind every one of them)
	n.add_child(mist)


# One cone into `st`: a steep top, a wide foot, gullies down it, a broken rim. Returns the middle of its rim.
static func _volcano(st: SurfaceTool, at: Vector3, tall: float, s: int, low: bool, B) -> Vector3:
	var hum: FastNoiseLite = B._noise(s, 1.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var around := 16 if low else 30
	var rows := 6 if low else 9
	var top := tall * 0.17
	var foot := tall * 1.65
	var own := float(s % 1000) / 1000.0
	var pts := []
	for i in rows + 2:
		var v := minf(float(i) / rows, 1.0) if i <= rows else 1.12
		var row := []
		for j in around + 1:
			var a := TAU * (j % around) / around
			var d := Vector2(cos(a), sin(a))
			var r := top + (foot - top) * pow(1.0 - minf(v, 1.0), 1.9)
			var gully := hum.get_noise_3d(d.x * 2.6, v * 0.7, d.y * 2.6) * 0.34 + hum.get_noise_3d(d.x * 6.5, v * 0.5 + 9.0, d.y * 6.5) * 0.14
			r *= 1.0 + gully * smoothstep(0.0, 0.25, 1.0 - v) * 0.9 + gully * 0.25
			var y := v * tall
			if i >= rows:
				y = tall * (1.0 + hum.get_noise_2d(d.x * 1.1 + 30.0, d.y * 1.1) * 0.075)
			if i > rows:       # (down into the crater)
				r *= 0.62
				y -= tall * 0.14
			row.append([at + Vector3(d.x * r, y, d.y * r), Vector2(float(j) / around, v)])
		pts.append(row)
	for i in rows + 1:
		for j in around:
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.set_smooth_group(0)
				st.set_uv(pts[e[0]][e[1]][1])
				st.set_uv2(Vector2(own, tall))
				st.add_vertex(pts[e[0]][e[1]][0])
	return at + Vector3(0, tall * 0.96, 0)


# Low broken ground right round the horizon, behind the volcanoes.
static func _ridge(st: SurfaceTool, s: int, low: bool, B) -> void:
	var hum: FastNoiseLite = B._noise(s, 1.0, FastNoiseLite.TYPE_SIMPLEX, 4)
	var around := 60 if low else 116
	for j in around:
		var q := []
		for k in 2:
			var a := TAU * ((j + k) % around) / around
			var d := Vector2(cos(a), sin(a)) * 620.0
			var tall := 26.0 + maxf(hum.get_noise_2d(d.x * 0.006, d.y * 0.006), -0.35) * 62.0
			q.append([Vector3(d.x, -4.0, d.y), Vector3(d.x, tall, d.y)])
		for e: Array in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
			st.set_smooth_group(0)
			st.set_uv(Vector2(0.0, 0.3))
			st.set_uv2(Vector2(0.123, 0.0))
			st.add_vertex(q[e[0]][e[1]])


static func _plumes(n: Node3D, plumes: Array, rng: RandomNumberGenerator, haze) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		for e: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
			var t := pow((i + e.y) / 12.0, 1.4)
			st.set_uv(Vector2(e.x, t))
			st.add_vertex(Vector3(e.x - 0.5, t, 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = plumes.size()
	var put_in := MultiFill.of(mm)
	for i in plumes.size():      # (the far ones first: they're drawn in this order)
		var p: Array = plumes[i]
		put_in.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(p[1], p[1], p[1])), p[0]))
		put_in.set_instance_custom_data(i, Color(rng.randf(), p[2], p[3], p[4]))
	put_in.done()
	var mi := MultiMeshInstance3D.new()
	mi.name = "Smoke"
	mi.multimesh = mm
	mi.extra_cull_margin = 200.0      # (it leans out of its own box)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _far_mat("plume", PLUME_SHADER, ", cull_disabled, depth_draw_never", haze)
	mi.material_override.render_priority = -100
	mi.set_meta("at", plumes.map(func(p): return p[0]))
	n.add_child(mi)
