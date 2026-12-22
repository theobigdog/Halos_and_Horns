# The "Lava swamp" scenery (Ted, Dec 22, from the pictures he picked: "the central stump thing of K3, the bones, ribs, spines ... of J3
# mixed together for the swamp"): backdrop kind "lava_swamp", built by backdrop.gd's make() with all the other scenery.
# Past the walls the ground carries on as black mud and cracked grey crust with slow lava lying in every hollow, then more lava
# and less mud, out into the smoke. Standing in it: burnt trunks with fire in their cracks, thin dead poles, a few broken stumps the
# size of towers, ribs and backbones of things that sank there. Low smoke lit from below. No water, nothing green, nothing alive.
# The trees and bones are swamp_pieces.gd's own, in their plainest cut (assets/swamp/*_far.res).
# Also here, shared with the "swamp" land kind (terrain.gd), so the map's ground and lava run on into the scenery's: GROUND (what
# the mud and crust look like) and lava_material().
# Looks only: no collision, no shadows. Every number is a first guess.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const Hellscape = preload("res://scripts/hellscape.gd")
const Pieces = preload("res://scripts/swamp_pieces.gd")

const LAVA_Y := -0.55         # the lava's level, here and on a swamp map's own land
const GROUND_OUT := 190.0     # m from the middle where the last of the mud has sunk
const CLEAR := 5.0            # nothing stands nearer the walls than this
# how much stands out there: [Low, Medium and High]
const TREES := [14, 24]
const POLES := [36, 80]
const STUMPS := [2, 4]
const RIBS := [8, 14]
const SPINES := [2, 4]
const BUBBLES := 36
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
	// ash drifted over the rises
	float ash = smoothstep(1.15, 2.1, up + (n - 0.5) * 0.9) * 0.8;
	c = mix(c, vec3(0.225, 0.205, 0.19) * (0.8 + 0.4 * f), ash);
	h = mix(h, f * 0.012 + n * 0.04, ash);
	// bare rock where it's steep
	float bare = smoothstep(0.20, 0.34, s + (n - 0.5) * 0.08);
	float bands = sw_n(vec2(up * 3.4 + n * 2.0, p.x * 0.35 + p.y * 0.35));
	c = mix(c, vec3(0.062, 0.052, 0.048) * (0.55 + 0.9 * bands) * (0.8 + 0.4 * f), bare);
	h = mix(h, bands * 0.05 + f * 0.012, bare);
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
		var sh := Shader.new()
		sh.code = code
		_shaders[key] = sh
	return _shaders[key]


# The hellscape's lava sea, set for a swamp: more of it crusted over, no hot band under a cliff (there is none), molten well out past
# the map. Flat, opaque, at LAVA_Y. `hole`: it stays out of a square this far from the middle (a land map draws its own there).
static func lava_shader() -> Shader:
	return _shader("lava", Hellscape.LAVA_SHADER.replace("\r\n", "\n")   # (as Windows checks the file out)
			.replace("uniform float detail = 1.0;", "uniform float detail = 1.0;\nuniform float hole = 0.0;")
			.replace("	vec2 p = wp.xz;\n", "	if (max(abs(wp.x), abs(wp.z)) < hole) { discard; }\n	vec2 p = wp.xz;\n")
			.replace("+ 0.25 * (1.0 - smoothstep(0.0, 3.0, d))", "+ 0.02")
			.replace("mix(0.24, 0.0, far)", "mix(0.46, 0.0, far)")
			.replace("mix(2.4, 6.5, far)", "mix(3.6, 6.5, far)")
			.replace("vec3(1.0, 0.38, 0.04), smoothstep(0.35, 0.8, heat)", "vec3(0.93, 0.25, 0.03), smoothstep(0.35, 0.95, heat)")
			.replace("vec3(1.0, 0.72, 0.2), smoothstep(0.85, 1.15, heat)", "vec3(1.0, 0.46, 0.08), smoothstep(0.82, 1.1, heat)")
			.replace("mix(1.25, 0.95, far)", "mix(1.05, 0.7, far)")
			.replace("	FOG = vec4(haze, 1.0 - exp(-haze_density * length(VERTEX)));\n", "	float gone = smoothstep(70.0, 380.0, length(p));   // (sinks into the smoke, far out)\n	ALBEDO *= 1.0 - gone;\n	EMISSION = mix(EMISSION, haze, gone * 0.93);\n"))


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
	haze.mats.append([lm, 0.0])   # (for the smoke's colour)
	_things(n, half, sq, rng, q, height)
	if not low:
		_bubbles(n, sq, rng, height, haze)
	_smoke(n, rng, low, haze, B)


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
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Mud"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = _shader("ground", GROUND_SHADER.replace("//GROUND", GROUND))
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
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = name
	mi.multimesh = mm
	mi.material_override = mat
	mi.set_meta("at", at.map(func(x: Transform3D): return x.origin))   # (for the test: headless, a MultiMesh forgets)
	n.add_child(mi)


static func _things(n: Node3D, half: float, sq: float, rng: RandomNumberGenerator, q: int, height: Callable) -> void:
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
	var poles := []
	for i in POLES[q]:
		var p: Vector3 = spot.call(CLEAR + 2.0, 140.0, 1.0)
		if p != Vector3.INF:
			poles.append(stand.call(p, rng.randf() * TAU, rng.randf_range(0.7, 1.9), rng.randf_range(-0.14, 0.14)))
	var wood := _thing_mat(false)
	var bone := _thing_mat(true)
	_many(n, "Stumps", load(Pieces.DIR + "swamp_stump_far.res"), stumps, wood)
	_many(n, "Snags", load(Pieces.DIR + "swamp_tree_snag_far.res"), snags, wood)
	_many(n, "SplitTrunks", load(Pieces.DIR + "swamp_tree_split_far.res"), splits, wood)
	_many(n, "Poles", _pole(), poles, wood)
	_many(n, "Spines", load(Pieces.DIR + "bone_spine_far.res"), spines, bone)
	_many(n, "Ribs", load(Pieces.DIR + "bone_rib_far.res"), ribs, bone)
	_many(n, "RibCage", load(Pieces.DIR + "bone_ribcage_far.res"), cages, bone)


static var _pole_mesh: ArrayMesh


# A thin dead tree: a crooked pole about 9 m tall with a few broken-off twigs.
static func _pole() -> ArrayMesh:
	if _pole_mesh != null:
		return _pole_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := func(line: Array, r0: float, sides: int) -> void:
		for i in line.size() - 1:
			var a: Vector3 = line[i]
			var b: Vector3 = line[i + 1]
			var ra := r0 * (1.0 - float(i) / (line.size() - 1)) + 0.012
			var rb := r0 * (1.0 - float(i + 1) / (line.size() - 1)) + 0.012
			var t := (b - a).normalized()
			var u := t.cross(Vector3(0.3, 0.1, 1.0)).normalized()
			var v := t.cross(u)
			for k in sides:
				var d0 := u * cos(TAU * k / sides) + v * sin(TAU * k / sides)
				var d1 := u * cos(TAU * (k + 1) / sides) + v * sin(TAU * (k + 1) / sides)
				var quad := [[a + d0 * ra, d0], [b + d0 * rb, d0], [b + d1 * rb, d1], [a + d1 * ra, d1]]
				for e: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(Color(0.16, 0.14, 0.135))
					st.set_normal(quad[e][1])
					st.add_vertex(quad[e][0])
	bar.call([Vector3(0, -0.6, 0), Vector3(0.12, 2.4, 0.05), Vector3(-0.05, 5.2, 0.16), Vector3(0.22, 9.2, 0.1)], 0.17, 5)
	bar.call([Vector3(0.03, 4.1, 0.1), Vector3(0.75, 5.0, 0.3), Vector3(1.0, 6.1, 0.35)], 0.06, 3)
	bar.call([Vector3(-0.03, 5.3, 0.16), Vector3(-0.7, 6.2, -0.1), Vector3(-0.8, 7.0, -0.2)], 0.05, 3)
	bar.call([Vector3(0.08, 6.9, 0.13), Vector3(0.35, 7.5, 0.7)], 0.04, 3)
	_pole_mesh = st.commit()
	return _pole_mesh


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
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(spots[i].x, LAVA_Y, spots[i].y)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(6.0, 12.0), rng.randf_range(0.35, 0.8), rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.name = "LavaBubbles"
	mi.multimesh = mm
	mi.extra_cull_margin = 3.0
	var m := ShaderMaterial.new()
	m.shader = Hellscape._shader("bubble", Hellscape.BUBBLE_SHADER)
	mi.material_override = m
	n.add_child(mi)
	haze.mats.append([m, HAZE])


# Banks of smoke lying behind it all, lit from below: big round billows, thinning upward.
static func _smoke(n: Node3D, rng: RandomNumberGenerator, low: bool, haze, B) -> void:
	var puffs := []
	var banks := 9 if low else 15
	for i in banks:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / banks
		var d := rng.randf_range(230.0, 330.0)
		var at := Vector3(cos(a) * d, 0, sin(a) * d)
		var size := rng.randf_range(38.0, 66.0)
		var tall := 2 if rng.randf() < 0.4 else 1
		for k in tall:
			var t := float(k) / 3.0
			var tint := Color(0.50, 0.17, 0.10).lerp(Color(0.24, 0.135, 0.11), t)
			B._heap(puffs, at + Vector3(rng.randf_range(-9, 9), size * (0.35 + 1.05 * k), rng.randf_range(-9, 9)), size * (1.0 - 0.2 * k), 3 if low else 5, 0.9, tint, rng, 1.8)
	B._billow_field(n, "Smoke", puffs, haze, 0.95, true)
