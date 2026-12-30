# A sheet of still water (map piece "water"; asked for Dec 18: "a rectangle of water, like the ice structure, but
# watery, with very slight movement"): thin and solid to stand on like the ice, but not slippery.
#   - ONE shared material for every sheet, and its ripples are measured in the world, so sheets laid side by side (or
#     turned) run into each other without a seam. No per-instance values.
#   - Two slow layers of noise tilt the surface (no geometry moves): the sky glides over it. A whole-number hash, never
#     the sin one (it breaks along the lattice).
#   - Its flow (RL 27 note 6: "from completely still to roaring river... and everything in between"): map key
#     "flow" 0-10. 0 is the still sheet as it always was. Above that the ripples are carried along the sheet's own x
#     (turn it to aim the current), stretched into streaks, steeper and foam-flecked as it speeds up. One shared
#     material per flow step (still no per-instance values); the direction comes from the sheet's own transform.
# (No class_name: main.make_water uses it through preload.)
extends RefCounted

const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform float flow = 0.0;   // 0 still .. 1 a roaring river
varying vec3 wp;
varying vec3 wn;
varying vec2 fdir;          // which way it flows: the sheet's own x, in the world

float hv(ivec2 p) {
	uint h = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float vn(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hv(i), hv(i + ivec2(1, 0)), f.x), mix(hv(i + ivec2(0, 1)), hv(i + ivec2(1, 1)), f.x), f.y);
}
// the water's height (only ever used for its slope)
float waves(vec2 p) {
	float t = TIME;
	if (flow > 0.0) {
		// into the current's own frame: carried downstream, stretched along it into streaks
		vec2 side = vec2(-fdir.y, fdir.x);
		float u = dot(p, fdir) - t * (0.25 + 6.5 * flow * flow);
		float v = dot(p, side);
		p = vec2(u * mix(1.0, 0.38, flow), v);
		t *= 1.0 + 2.0 * flow;
	}
	vec2 a = p + vec2(vn(p * 0.6 + t * 0.07), vn(p * 0.6 - t * 0.06 + 31.0)) * 0.9;   // (bent, or it reads as a grid)
	float h = vn(a * 1.5 + vec2(t * 0.16, t * 0.09)) * 0.44;
	h += vn(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * a * 3.6 - vec2(t * 0.26, -t * 0.15)) * 0.24;
	h += vn(mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * a * 8.0 + vec2(-t * 0.4, t * 0.46)) * 0.1;
	return h;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec2 fx = (MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xz;
	fdir = length(fx) > 1e-5 ? normalize(fx) : vec2(1.0, 0.0);
}

void fragment() {
	float top = smoothstep(0.6, 0.9, wn.y);
	float far = length(VERTEX);
	float calm = 1.0 - smoothstep(18.0, 60.0, far) * 0.8;   // (ripples smaller than a pixel only shimmer)
	float e = 0.04 + far * 0.002;
	float h = waves(wp.xz);
	vec2 g = vec2(waves(wp.xz + vec2(e, 0.0)) - h, waves(wp.xz + vec2(0.0, e)) - h) / e;
	vec3 n = normalize(wn + vec3(-g.x, 0.0, -g.y) * mix(0.2, 0.7, flow) * calm * top);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - face, 3.0);
	vec3 col = mix(vec3(0.10, 0.33, 0.43), vec3(0.15, 0.42, 0.51), smoothstep(0.2, 0.65, h));   // (as seen)
	col = mix(col, vec3(0.50, 0.70, 0.80), edge * 0.55);
	col += vec3(0.05, 0.08, 0.08) * smoothstep(0.52, 0.66, h) * calm;                             // the crests catch light
	col = mix(col, vec3(0.13, 0.36, 0.40), flow * 0.35);                                           // (stirred-up water)
	col = mix(col, vec3(0.86, 0.92, 0.94), smoothstep(0.62 - 0.1 * flow, 0.74, h) * flow * flow * 0.75 * top);   // foam
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.07;
	SPECULAR = 0.6;
	ALPHA = mix(0.74, 0.93, edge) * mix(0.25, 1.0, top);   // (the thin sides faint: they drew a line between two sheets)
}
"""

static var _shader: Shader
static var _mats := {}   # flow step (0-10) -> its material


static func material(flow := 0) -> ShaderMaterial:
	flow = clampi(flow, 0, 10)
	if not _mats.has(flow):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("flow", flow / 10.0)
		_mats[flow] = m
	return _mats[flow]


# Any water piece of a map: the thin sheet below, just as it always was, unless it has a depth, is waded in or lies completely
# still (water_deep.gd, which also says what its keys are).
static func from_piece(p: Dictionary, plan = null) -> StaticBody3D:
	var a: Array = p.get("size", [4.0, 0.06, 4.0])
	var size := Vector3(float(a[0]), float(a[1]), float(a[2]))
	var flow := int(p.get("flow", 0))
	if flow >= 0 and not p.has("depth") and p.get("wade", false) != true:
		return make(size, flow, plan)
	var Deep: GDScript = load("res://scripts/water_deep.gd")
	return Deep.make(size, flow, float(p.get("depth", Deep.THIN)), p.get("wade", false) == true, p.get("bare", false) == true, plan, p.get("shore", []) if plan == null else [])


# Its keys out of a map somebody may have written by hand, into the clean piece `c` (map_data.gd). What is as ever is left out.
static func clean(p: Dictionary, c: Dictionary) -> void:
	var Deep: GDScript = load("res://scripts/water_deep.gd")
	var flow = p.get("flow", 0)
	if (flow is float or flow is int) and is_finite(float(flow)) and clampi(int(flow), -1, 10) != 0:
		c["flow"] = clampi(int(flow), -1, 10)
	var depth = p.get("depth", 0.0)
	if (depth is float or depth is int) and is_finite(float(depth)) and float(depth) > Deep.THIN + 0.001:
		c["depth"] = snappedf(clampf(float(depth), Deep.LEAST, Deep.MOST), 0.05)
	if p.get("wade", false) is bool and p.get("wade", false):
		c["wade"] = true
	if p.get("bare", false) is bool and p.get("bare", false) and c.has("depth"):
		c["bare"] = true
	# (a sea round an island: two numbers a bearing, the second no nearer than the first; anything else, and it has none)
	var shore = p.get("shore")
	if shore is Array and c.get("wade", false) and c.has("depth") and shore.size() in range(16, 513) and shore.size() % 2 == 0 and shore.all(func(v): return (v is float or v is int) and is_finite(float(v))):
		var line := []
		for i in range(0, shore.size(), 2):
			var near := clampf(float(shore[i]), 0.5, 200.0)
			line.append(snappedf(near, 0.01))
			line.append(snappedf(clampf(float(shore[i + 1]), near + 0.1, 300.0), 0.01))
		c["shore"] = line


# `plan`: its outline when its corners are round (ground_outline.gd).
static func make(size: Vector3, flow := 0, plan = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	lay(body, mi, size, plan)
	mi.material_override = material(flow)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	return body


# A flat sheet, its middle at the origin: what it is drawn with and what is solid (main.make_ice's too).
static func lay(body: StaticBody3D, mi: MeshInstance3D, size: Vector3, plan) -> void:
	if plan != null and plan.rounded:
		var Outline: GDScript = load("res://scripts/ground_outline.gd")
		mi.mesh = Outline.round_mesh(plan, 0.0, -size.y * 0.5)
		for cs in Outline.shapes([plan.poly], -size.y * 0.5, size.y * 0.5):
			body.add_child(cs)
		return
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
