# A park fountain (a map builder's Creative note, Dec 10: "Add a fountain, please."): a "building" kind
# (HollowBuildings.PLAYGROUND, made through playground.gd's make(), which adds the wear look).
#   A round basin whose moulded coping you can stand on (0.48 m: a step up), recessed panels round its wall; a
#   baluster pedestal in the middle carrying a scalloped bowl, a slimmer column and a smaller bowl over it, and an
#   urn on top. Water spouts from the urn in a little parasol, spills over the top bowl's lobes into the lower bowl,
#   over that one's eight lobes in streams and a thin sheet into the basin; rings run out where it lands.
# Stone takes the piece's "color" (a stain: its own pale limestone multiplied by it) and the usual wear looks.
# The water is shader-driven (no particles, no instance uniforms): falls move down from TIME, pools ripple. Its
# sound is the waterfall's synthesized loop (waterfall.gd `_rush`) quieter and pitched up, so it plays and splashes.
# Collision: the basin wall to the coping's top, a floor under the water (you wade in), the pedestal, the bowls.
# Front +z, origin the basin's middle on the ground. Built once and shared.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const Sfx = preload("res://scripts/sfx.gd")

const RIM_Y := 0.48        # the coping's top
const R_OUT := 2.42        # the plinth's outer edge
const R_IN := 1.96         # the basin's inner wall
const FLOOR_Y := 0.12      # the basin's floor (under the water)
const WATER_Y := 0.38      # the basin's water
const BOWL1_LIP := Vector2(1.12, 1.64)   # the lower bowl's lip: radius, height
const BOWL1_WATER := 1.565
const BOWL2_LIP := Vector2(0.6, 2.42)
const BOWL2_WATER := 2.375
const URN_TOP := 2.84

static var _built := {}


static func make(_look := 0) -> Node3D:
	if _built.is_empty():
		_built = _build()
	var root := Node3D.new()
	root.name = "Fountain"
	var stone := MeshInstance3D.new()
	stone.name = "Stone"
	stone.mesh = _built["stone"]
	stone.material_override = PG.mat("stone", Color.WHITE)
	stone.set_meta("mat", "stone")
	stone.set_meta("paint", Color.WHITE)
	root.add_child(stone)
	for w: Array in _built["water"]:
		var mi := MeshInstance3D.new()
		mi.name = w[0]
		mi.mesh = w[1]
		mi.material_override = w[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_grime", true)
		mi.set_meta("no_collide", true)
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in _built["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var asp := AudioStreamPlayer3D.new()
	asp.name = "Splash"
	asp.stream = load("res://scripts/waterfall.gd")._rush(false)
	asp.bus = Sfx.BUS
	asp.volume_db = -17.0
	asp.pitch_scale = 1.45
	asp.unit_size = 3.5
	asp.max_distance = 22.0
	asp.position = Vector3(0, 1.0, 0)
	asp.autoplay = true
	root.add_child(asp)
	return root


# Flowing or not (Ted, Dec 10: "toggle the fountain flowing or not"; Creative's "Flowing" box, the map piece's
# "dry": true). Off: the falls and the spout are hidden, the sound stops, and the three pools lie calm (the same
# water with flow 0: no rings, churn or lapping foam). Looks only, so every screen matches with nothing sent.
static var _calm := {}

static func ready_to_switch() -> void:   # (one off the disk was never built here: finished_pieces.gd)
	if _built.is_empty():
		_built = _build()


static func set_flowing(root: Node, on: bool) -> void:
	if root == null:
		return
	ready_to_switch()
	for w: Array in _built["water"]:
		var mi := root.get_node_or_null(NodePath(str(w[0]))) as MeshInstance3D
		if mi == null:
			continue
		if str(w[0]).ends_with("Water"):
			if not _calm.has(w[0]):
				var m: ShaderMaterial = (w[2] as ShaderMaterial).duplicate()
				m.set_shader_parameter("flow", 0.0)
				_calm[w[0]] = m
			mi.material_override = w[2] if on else _calm[w[0]]
		else:
			mi.visible = on
	var asp := root.get_node_or_null("Splash") as AudioStreamPlayer3D
	if asp != null:
		asp.autoplay = on
		if not on:
			asp.stop()
		elif asp.is_inside_tree() and not asp.playing:
			asp.play()


static func _build() -> Dictionary:
	var k := PG.Kit.new()
	var s := k.st("stone")
	var pale := Color(0.83, 0.8, 0.73)
	var mid := Color(0.76, 0.73, 0.66)
	var wet := Color(0.58, 0.56, 0.52)
	var dark := Color(0.5, 0.49, 0.46)
	# the basin: plinth, wall with sixteen recessed panels, a rolled coping, the inner wall and floor; the bottom closed
	var panels := func(a: float) -> float:
		var f := fposmod(a / TAU * 16.0, 1.0)
		return -(smoothstep(0.08, 0.14, f) - smoothstep(0.86, 0.92, f))
	k.lathe(s, [[0.0, 0.0, mid], [R_OUT, 0.0, null, true]], 64, Vector3.ZERO)
	k.lathe(s, [[R_OUT, 0.0, mid], [R_OUT, 0.075, null, true], [2.37, 0.12, null, true], [2.33, 0.135, pale, true],
			[2.33, 0.15, mid, true, 0.0], [2.33, 0.16, null, false, 1.0], [2.33, 0.33, null, false, 1.0], [2.33, 0.34, null, false, 0.0],
			[2.345, 0.36, pale, true], [2.39, 0.385], [2.415, 0.415], [2.42, 0.445], [2.405, 0.47], [2.37, RIM_Y, null, true],
			[2.02, RIM_Y, pale, true], [1.985, 0.468, null, true], [R_IN, 0.44], [R_IN, 0.4, wet, true], [R_IN, FLOOR_Y + 0.01, dark],
			[R_IN - 0.02, FLOOR_Y, null, true], [0.0, FLOOR_Y]], 64, Vector3.ZERO, func(a: float) -> float: return panels.call(a) * 0.012)
	# the pedestal: plinth, torus, a baluster shaft, collar, a capital flaring out under the bowl
	k.lathe(s, [[0.0, FLOOR_Y, wet], [0.52, FLOOR_Y, null, true], [0.52, 0.2, null, true], [0.46, 0.24, null, true],
			[0.44, 0.3, mid, true], [0.47, 0.33], [0.47, 0.36], [0.42, 0.4], [0.33, 0.42, null, true], [0.3, 0.5, pale, true],
			[0.27, 0.62], [0.3, 0.76], [0.31, 0.86], [0.28, 0.98], [0.22, 1.08], [0.2, 1.14, null, true], [0.24, 1.16, null, true],
			[0.24, 1.2], [0.2, 1.22, null, true], [0.2, 1.24], [0.26, 1.27, null, true], [0.34, 1.31], [0.36, 1.34, null, true], [0.0, 1.34]], 32, Vector3.ZERO)
	# the lower bowl: a fluted underside curving out to a scalloped, rolled lip; the dish inside
	var lobes8 := func(a: float) -> float:
		return pow(absf(cos(a * 4.0)), 0.6) - 0.5
	var flutes := func(a: float) -> float:
		return absf(sin(a * 12.0)) - 0.5
	var l1 := BOWL1_LIP
	k.lathe(s, [[0.3, 1.3, mid], [0.42, 1.36, null, false, 0.05], [0.62, 1.44, null, false, 0.05], [0.84, 1.52, null, false, 0.04],
			[1.0, 1.575, null, false, 0.02], [l1.x - 0.04, l1.y - 0.04, pale, true, 0.03]], 48, Vector3.ZERO, flutes)
	k.lathe(s, [[l1.x - 0.04, l1.y - 0.04, pale, false, 0.04], [l1.x, l1.y - 0.02, null, false, 0.04], [l1.x + 0.005, l1.y, null, false, 0.04],
			[l1.x - 0.03, l1.y + 0.015, null, false, 0.04], [l1.x - 0.08, l1.y + 0.005, null, true, 0.04], [l1.x - 0.1, BOWL1_WATER + 0.03, wet, true, 0.04],
			[0.85, 1.5, dark, false, 0.0], [0.4, 1.47], [0.14, 1.47, null, true], [0.0, 1.47]], 48, Vector3.ZERO, lobes8)
	# the upper column (through the lower bowl's water), its capital, the upper bowl and the urn
	k.lathe(s, [[0.0, 1.46, wet], [0.17, 1.46, null, true], [0.17, 1.6, null, true], [0.14, 1.63, pale, true], [0.12, 1.72],
			[0.11, 1.9], [0.12, 2.04], [0.15, 2.07, null, true], [0.15, 2.1], [0.12, 2.12, null, true], [0.16, 2.16], [0.2, 2.2, null, true], [0.0, 2.2]], 24, Vector3.ZERO)
	var lobes6 := func(a: float) -> float:
		return pow(absf(cos(a * 3.0)), 0.6) - 0.5
	var l2 := BOWL2_LIP
	k.lathe(s, [[0.18, 2.19, mid, false, 0.0], [0.3, 2.25, null, false, 0.03], [0.46, 2.32, null, false, 0.05], [l2.x - 0.03, l2.y - 0.03, pale, true, 0.05],
			[l2.x, l2.y - 0.01, null, false, 0.05], [l2.x - 0.02, l2.y + 0.01, null, false, 0.05], [l2.x - 0.06, l2.y, null, true, 0.05],
			[l2.x - 0.07, BOWL2_WATER + 0.02, wet, true, 0.05], [0.4, 2.33, dark, false, 0.0], [0.1, 2.32], [0.0, 2.32]], 40, Vector3.ZERO, lobes6)
	k.lathe(s, [[0.0, 2.32, wet], [0.1, 2.32, null, true], [0.1, 2.4, null, true], [0.075, 2.43, pale, true], [0.07, 2.5], [0.1, 2.56, null, true],
			[0.14, 2.62], [0.15, 2.68], [0.13, 2.74], [0.09, 2.78, null, true], [0.08, 2.8], [0.1, URN_TOP - 0.02, null, true], [0.095, URN_TOP, null, true],
			[0.03, URN_TOP, wet, true], [0.03, URN_TOP - 0.02, null, true], [0.0, URN_TOP - 0.02]], 20, Vector3.ZERO, func(a: float) -> float: return absf(sin(a * 6.0)) - 0.5)
	var stone_mesh: ArrayMesh = k.done()["parts"][0][1]
	# collision: the wall in 24 blocks round the ring (top = the coping), the floor, the pedestal and bowls
	var shapes := []
	var n := 24
	var rr := (R_IN + 2.38) * 0.5
	for i in n:
		var a := TAU * (i + 0.5) / n
		var b := BoxShape3D.new()
		b.size = Vector3(2.38 - R_IN, RIM_Y, TAU * 2.38 / n + 0.02)
		shapes.append([b, Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * rr, RIM_Y * 0.5, sin(a) * rr))])
	for c: Array in [[R_IN, 0.0, FLOOR_Y], [0.47, FLOOR_Y, 1.34], [l1.x, 1.34, 1.6], [0.16, 1.6, 2.2], [l2.x, 2.2, 2.38], [0.13, 2.38, URN_TOP]]:
		var cy := CylinderShape3D.new()
		cy.radius = c[0]
		cy.height = float(c[2]) - float(c[1])
		shapes.append([cy, Transform3D(Basis(), Vector3(0, (float(c[1]) + float(c[2])) * 0.5, 0))])
	# the water
	var water := []
	water.append(["BasinWater", _disc(0.44, R_IN + 0.005, WATER_Y, 64), _pool_mat(R_IN, 1.39, 0)])
	water.append(["BowlWater", _disc(0.13, l1.x - 0.09, BOWL1_WATER, 48), _pool_mat(l1.x, 0.74, 1)])
	water.append(["TopWater", _disc(0.095, l2.x - 0.06, BOWL2_WATER, 32), _pool_mat(l2.x, 0.42, 2)])
	water.append(["LowerFall", _fall(Vector2(l1.x + 0.01, l1.y + 0.005), WATER_Y, 0.5, 64, 12), _fall_mat(8.0, 0)])
	water.append(["UpperFall", _fall(Vector2(l2.x + 0.01, l2.y + 0.005), BOWL1_WATER, 0.3, 48, 10), _fall_mat(6.0, 1)])
	water.append(["Spout", _spout(), _fall_mat(0.0, 2)])
	return {"stone": stone_mesh, "water": water, "shapes": shapes}


# A flat ring of water (UV = x, z in metres).
static func _disc(r0: float, r1: float, y: float, seg: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var pts := [Vector3(cos(a0) * r0, y, sin(a0) * r0), Vector3(cos(a0) * r1, y, sin(a0) * r1),
				Vector3(cos(a1) * r1, y, sin(a1) * r1), Vector3(cos(a1) * r0, y, sin(a1) * r0)]
		for q in [0, 2, 1, 0, 3, 2]:
			var p: Vector3 = pts[q]
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x, p.z))
			st.add_vertex(p)
	return st.commit()


# Water falling off a round lip (radius, height) all the way round, leaving it at `out` m/s and dropping to y1.
# UV.x round it (0..1), UV.y down it (0 at the lip, 1 where it lands).
static func _fall(lip: Vector2, y1: float, out: float, seg: int, rows: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var drop := lip.y - y1
	var grid := []
	for i in rows + 1:
		var t := float(i) / rows
		var y := lip.y - drop * t * t * (0.6 + 0.4 * t)   # (slow over the lip, quick by the bottom)
		var r := lip.x + out * sqrt(maxf(lip.y - y, 0.0) * 2.0 / 9.8)
		var row := []
		for j in seg + 1:
			var a := TAU * j / seg
			row.append([Vector3(cos(a) * r, y, sin(a) * r), Vector2(float(j) / seg, t)])
		grid.append(row)
	for i in rows:
		for j in seg:
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[k][1])
				st.add_vertex(q[k][0])
	st.generate_normals()
	return st.commit()


# The urn's jet: up out of its mouth and over in a parasol into the top bowl.
static func _spout() -> ArrayMesh:
	var prof := [Vector2(0.02, URN_TOP - 0.01), Vector2(0.026, URN_TOP + 0.1), Vector2(0.04, URN_TOP + 0.17), Vector2(0.1, URN_TOP + 0.2),
			Vector2(0.19, URN_TOP + 0.16), Vector2(0.27, URN_TOP + 0.06), Vector2(0.34, 2.7), Vector2(0.4, 2.53), Vector2(0.44, BOWL2_WATER)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 24
	for i in prof.size() - 1:
		for j in seg:
			var a0 := TAU * j / seg
			var a1 := TAU * (j + 1) / seg
			var q := []
			for e: Array in [[i, a0, j], [i, a1, j + 1], [i + 1, a1, j + 1], [i + 1, a0, j]]:
				var p: Vector2 = prof[e[0]]
				q.append([Vector3(cos(e[1]) * p.x, p.y, sin(e[1]) * p.x), Vector2(float(e[2]) / seg, float(e[0]) / (prof.size() - 1))])
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[k][1])
				st.add_vertex(q[k][0])
	st.generate_normals()
	return st.commit()


static var _shaders := {}


static func _sh(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var s: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = s
	return _shaders[key]


const DEEP := Vector3(0.16, 0.36, 0.42)
const LIGHT := Vector3(0.62, 0.82, 0.86)
const FOAM := Vector3(0.95, 0.98, 1.0)


static func _pool_mat(radius: float, land: float, prio: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _sh("pool", POOL_SHADER)
	m.set_shader_parameter("deep", DEEP)
	m.set_shader_parameter("light", LIGHT)
	m.set_shader_parameter("foam", FOAM)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("land", land)
	m.render_priority = prio
	return m


static func _fall_mat(lobes: float, prio: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _sh("fall", FALL_SHADER)
	m.set_shader_parameter("deep", DEEP)
	m.set_shader_parameter("light", LIGHT)
	m.set_shader_parameter("foam", FOAM)
	m.set_shader_parameter("lobes", lobes)
	m.set_shader_parameter("speed", 1.6 if lobes == 0.0 else 1.2)
	m.set_shader_parameter("sheet", 0.22)
	m.render_priority = 3 + prio
	return m


# Colours come in as seen; each shader turns them linear once (pow 2.2). Whole-number hashes (no sin hash).
const _NOISE := """
float hh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
"""

# Still water in a bowl: deeper toward the middle, rings running out both ways from the circle where the water
# above lands (`land`, m from the middle), churned white along it, a lap of foam at the edge.
const POOL_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform vec3 deep;
uniform vec3 light;
uniform vec3 foam;
uniform float radius = 2.0;
uniform float land = 1.0;
uniform float flow = 1.0;   // 0: the fountain is off, the water lies calm
""" + _NOISE + """
void fragment() {
	vec2 p = UV;
	float r = length(p);
	float d = abs(r - land);
	float ang = atan(p.y, p.x);
	float ring = sin(d * 38.0 - TIME * 4.5 + vn(vec2(ang * 8.0, TIME * 0.3)) * 1.5) * 0.5 + 0.5;
	ring *= (1.0 - smoothstep(0.0, radius * 0.6, d)) * flow;
	float churn = (1.0 - smoothstep(0.03, 0.2, d + (vn(p * 5.0 + TIME * 0.6) - 0.5) * 0.08)) * smoothstep(0.25, 0.8, vn(p * 14.0 + vec2(TIME * 1.3, -TIME)) * 0.6 + vn(p * 31.0 - TIME * 2.1) * 0.4) * flow;
	float lap = smoothstep(radius - 0.08, radius - 0.01, r) * (0.5 + 0.5 * vn(vec2(ang * 20.0, TIME * 0.7))) * flow;
	vec3 col = mix(light, deep, 0.55 + 0.4 * smoothstep(0.0, radius, radius - r));
	col = mix(col, light, ring * 0.3);
	col = mix(col, foam, clamp(churn * 0.85 + lap * 0.4, 0.0, 1.0));
	col = pow(max(col, vec3(0.0)), vec3(2.2));
	ALBEDO = col;
	ALPHA = clamp(0.62 + 0.3 * churn + 0.1 * ring, 0.0, 0.95);
	ROUGHNESS = 0.04 + churn * 0.4;
	SPECULAR = 0.7;
	vec2 g = vec2(vn(p * 9.0 + TIME * 0.35) - vn(p * 9.0 + vec2(0.4, 0.0) + TIME * 0.35), vn(p * 9.0 + vec2(0.0, 0.4) - TIME * 0.25) - 0.5);
	NORMAL_MAP = normalize(vec3(g * 0.5 + vec2(cos(ang), sin(ang)) * (ring - 0.5 * flow) * 0.35, 1.0)) * 0.5 + 0.5;
}
"""

# Falling water: a thin glassy sheet all round with thicker streams where the lobes pour (lobes = how many; 0 = an
# even sheet, the urn's parasol), streaks running down faster as it falls, white where it lands.
const FALL_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform vec3 deep;
uniform vec3 light;
uniform vec3 foam;
uniform float lobes = 8.0;
uniform float speed = 1.2;
uniform float sheet = 0.3;
""" + _NOISE + """
void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;
	float around = uv.x * (lobes > 0.0 ? lobes : 12.0);
	float down = uv.y * uv.y * 2.0 + uv.y;
	float s1 = vn(vec2(uv.x * 170.0, down * 1.6 - t * 2.4)) * 0.6 + vn(vec2(uv.x * 60.0 + 7.0, down * 1.0 - t * 1.7)) * 0.4;
	float s2 = vn(vec2(uv.x * 380.0 + 3.0, down * 3.5 - t * 4.5));
	float streak = s1 * 0.6 + s2 * 0.4;
	float stream = lobes > 0.0 ? smoothstep(0.62, 0.97, abs(cos(around * 3.14159)) + (s1 - 0.5) * 0.15) : sheet;
	// a sheet breaks up as it falls: the streams hold together, the thin water between thins to threads
	float hold = mix(1.0, smoothstep(0.5, 0.8, streak + stream * 0.7), smoothstep(0.05, 0.6, uv.y));
	vec3 col = mix(deep, light, smoothstep(0.25, 0.85, streak));
	float white = (smoothstep(0.66, 0.95, streak) * 0.45 + smoothstep(0.86, 1.0, uv.y) * (0.4 + 0.5 * s2)) * (0.25 + 0.75 * stream) + (1.0 - smoothstep(0.0, 0.08, uv.y)) * 0.15;
	col = mix(col, foam, clamp(white, 0.0, 1.0));
	float a = mix(0.04, 0.78, stream) * hold + white * 0.25;
	a *= 1.0 - smoothstep(0.96, 1.0, uv.y) * 0.5;
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ALPHA = clamp(a, 0.0, 0.92);
	ROUGHNESS = 0.06 + white * 0.4;
	SPECULAR = 0.65;
	NORMAL_MAP = normalize(vec3((vn(vec2(uv.x * 170.0 + 0.5, down * 1.6 - t * 2.4)) - vn(vec2(uv.x * 170.0 - 0.5, down * 1.6 - t * 2.4))) * 1.5, 0.0, 1.0)) * 0.5 + 0.5;
}
"""
