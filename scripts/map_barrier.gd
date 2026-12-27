# The map's edge (Ted, Dec 14: "completely remove the visual of the perimeter wall... and instead have a
# semi-visible barrier, which you only see when you get close, and even then, it's transparent").
# The walls' collision is untouched (main._build_map still makes the same boxes and invisible walls); only their
# looks are gone. In their place: one quad on the inside face of each wall, from below the lowest ground to the top
# of the invisible walls, all four sharing ONE material. A soft honeycomb shows on it only within `REACH` metres of
# `focus` (main sets it every frame: your own body in play, the camera in Creative) and fades out smoothly with
# distance; it is never more than ~40% opaque, and its only movement is a slow brightness swell (0.2 and 0.13 Hz:
# nothing strobes). Past REACH from a wall's plane the vertex shader folds that quad to a point, so the GPU draws
# nothing there, but the draw stays in the frame: its pipeline is built when the map loads, not the first time
# someone walks up to an edge mid-round.
# Only the local player's own position goes in: nothing about anyone else (a disguised demon standing by the
# edge never lights it up on another screen). No instance uniforms (CLAUDE.md), no particles.
extends RefCounted

const REACH := 4.5   # metres from the focus where the barrier has faded out completely
# In Creative the focus is the camera itself, so the nearest wall is always a little way off: it shows further out
# there (builders also want to see where the edge is). First guesses, both.
const REACH_BUILD := 7.0

# Preview tools set this and write `focus` themselves; main leaves the material alone while it's on.
static var hold := false

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 focus = vec3(0.0, -10000.0, 0.0);
uniform float reach = 4.5;
uniform vec3 tint : source_color = vec3(0.82, 0.9, 1.0);
varying vec3 wp;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	if (abs(dot(focus - o, n)) > reach) {
		VERTEX = vec3(0.0);   // (nobody near this wall: a point, nothing drawn)
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// distance (in cells) from p to the nearest edge of a honeycomb cell 1 wide
float hex_edge(vec2 p) {
	const vec2 r = vec2(1.0, 1.7320508);
	vec2 a = mod(p, r) - r * 0.5;
	vec2 b = mod(p - r * 0.5, r) - r * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 q = abs(g);
	return 0.5 - max(dot(q, vec2(0.5, 0.8660254)), q.x);
}

void fragment() {
	float d = distance(wp, focus);
	float f = 1.0 - smoothstep(0.4, reach, d);
	f *= f;
	if (f < 0.002) {
		discard;
	}
	// along the wall (one of x and z is constant on each wall) and up it, in cells of 0.55 m
	vec2 p = vec2(wp.x + wp.z, wp.y) / 0.55;
	float e = hex_edge(p);
	float fw = max(fwidth(e), 1e-4);
	float line = 1.0 - smoothstep(0.035, 0.035 + fw * 1.5, e);
	line *= clamp(1.6 - fw * 12.0, 0.0, 1.0);   // (lines finer than a pixel fade out instead of crawling)
	float glow = exp(-e * 9.0);                  // a soft light along the inside of each cell's edge
	// slow swells of brightness drifting over the surface: 0.2 Hz and 0.13 Hz at any one spot, never a flash
	float s = 0.78 + 0.13 * sin(TIME * PI * 0.4 + wp.y * 0.9 - (wp.x + wp.z) * 0.35)
			+ 0.09 * sin(TIME * PI * 0.26 - wp.y * 0.6 + (wp.x - wp.z) * 0.5);
	float a = 0.05 + 0.3 * line * s + 0.09 * glow * s;
	ALPHA = clamp(a * f, 0.0, 0.4);
	ALBEDO = tint * (0.85 + 0.35 * line);
}
"""

static var _shader: Shader
static var _shaped: Shader

# The same shimmer on a wall that isn't four flat sides (map_edge.gd). Each stretch carries its own middle (UV2) and folds
# away by its distance from the focus; the honeycomb runs along the wall by UV.x (metres round it, a whole number of
# cells), so it follows every bend unbroken.
static func _shaped_code() -> String:
	var i := SHADER.find("	vec3 o = MODEL_MATRIX")
	var j := SHADER.find("	wp = (MODEL_MATRIX")
	var code := SHADER.substr(0, i) + "	if (distance(focus.xz, UV2) > reach + stretch) {\n		VERTEX = vec3(0.0);\n	}\n	run = UV.x;\n" + SHADER.substr(j)
	return code.replace("varying vec3 wp;", "varying vec3 wp;\nvarying float run;\nuniform float stretch = 1.0;").replace("vec2(wp.x + wp.z, wp.y) / 0.55", "vec2(run, wp.y) / 0.55")


static func _shaped_wall(edge: RefCounted, lo: float, hi: float, mat: ShaderMaterial) -> MeshInstance3D:
	var pts: PackedVector2Array = edge.pts
	var n := pts.size()
	var length := 0.0
	var longest := 0.0
	for i in n:
		var l := pts[i].distance_to(pts[(i + 1) % n])
		length += l
		longest = maxf(longest, l)
	var fit := maxf(roundf(length / 0.55), 1.0) * 0.55 / length
	mat.set_shader_parameter("stretch", longest * 0.5)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var run := 0.0
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var on := run + a.distance_to(b) * fit
		for c: Array in [[a, lo, run], [b, hi, on], [b, lo, on], [a, lo, run], [a, hi, run], [b, hi, on]]:   # (seen from inside)
			v.append(Vector3(c[0].x, c[1], c[0].y))
			uv.append(Vector2(c[2], c[1]))
			uv2.append((a + b) * 0.5)
		run = on
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "Side"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# Creative only: a pale line on the ground along a shaped wall's foot, so whoever builds there sees all of it at once (a
# square's edge is easy to guess; this isn't). `height`: the ground's height at a spot.
static func line(edge: RefCounted, height: Callable) -> MeshInstance3D:
	var pts: PackedVector2Array = edge.pts
	var v := PackedVector3Array()
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var y := func(q: Vector2) -> float: return float(height.call(q)) + 0.12
		for q: Vector2 in [a, b, b * (1.0 - 0.12 / b.length()), a, b * (1.0 - 0.12 / b.length()), a * (1.0 - 0.12 / a.length())]:
			v.append(Vector3(q.x, y.call(q), q.y))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.82, 0.9, 1.0, 0.75)
	var mi := MeshInstance3D.new()
	mi.name = "EdgeLine"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# The four quads, as one node for world_root. `half` = MAP_HALF; the walls' inside faces are at +-(half + 0.5).
# `edge` (map_edge.gd): a map that isn't square has one wall bent round its outline instead.
# `lo` / `hi` = how far down and up the barrier is drawn (the walls' foot and the invisible walls' top).
static func make(half: float, lo: float, hi: float, wall_color: Color, edge: RefCounted = null) -> Node3D:
	var shaped: bool = edge != null and edge.shaped()
	if shaped and _shaped == null:
		_shaped = load("res://scripts/shader_ahead.gd").of(_shaped_code())
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	var mat := ShaderMaterial.new()
	mat.shader = _shaped if shaped else _shader
	# The map's wall colour (Creative's "Walls:" picker) still means something: it tints the shimmer, kept pale.
	mat.set_shader_parameter("tint", wall_color.lerp(Color(0.85, 0.92, 1.0), 0.65))
	mat.set_shader_parameter("reach", REACH)
	var root := Node3D.new()
	root.name = "MapBarrier"
	root.set_meta("barrier_mat", mat)
	if shaped:
		root.add_child(_shaped_wall(edge, lo, hi, mat))
		return root
	var inner := half + 0.5
	var quad := QuadMesh.new()
	quad.size = Vector2(inner * 2.0, hi - lo)
	for side in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
		var n := Vector3(-side.x, 0, -side.y)   # facing in, toward the map
		var x := Vector3.UP.cross(n)
		var mi := MeshInstance3D.new()
		mi.name = "Side"
		mi.mesh = quad
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(x, Vector3.UP, n), Vector3(side.x * inner, (lo + hi) * 0.5, side.y * inner))
		root.add_child(mi)
	return root


# Maps with no backdrop: the wall used to hide where the floor stops. Without it, the floor goes on past the edge,
# looks only (no collision: nobody gets out there), in the map's own ground material so the join doesn't show. Four
# strips round the map's floor (which reaches half + 1), so it never shows through land dug low inside the map.
static func ground_past(half: float, mat: Material) -> Node3D:
	var root := Node3D.new()
	root.name = "GroundPast"
	var inner := half + 1.0
	var far := 600.0
	var side := far - inner
	for s in [[Vector2(far * 2.0, side), Vector2(0, inner + side * 0.5)], [Vector2(far * 2.0, side), Vector2(0, -inner - side * 0.5)],
			[Vector2(side, inner * 2.0), Vector2(inner + side * 0.5, 0)], [Vector2(side, inner * 2.0), Vector2(-inner - side * 0.5, 0)]]:
		var pm := PlaneMesh.new()
		pm.size = s[0]
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(s[1].x, -0.02, s[1].y)
		root.add_child(mi)
	return root


static func material_of(barrier: Node) -> ShaderMaterial:
	if barrier == null or not is_instance_valid(barrier) or not barrier.has_meta("barrier_mat"):
		return null
	return barrier.get_meta("barrier_mat")


# Where the barrier shows: `at` (world position), or nowhere if `at` is null; `reach` how far round it.
static func set_focus(barrier: Node, at, reach := REACH) -> void:
	var mat := material_of(barrier)
	if mat != null:
		mat.set_shader_parameter("focus", at if at is Vector3 else Vector3(0, -10000, 0))
		mat.set_shader_parameter("reach", reach)
