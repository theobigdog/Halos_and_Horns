# Rain-wet shine (Dec 23, for the map Last Call): the "building" kind "wet_street", a see-through film laid a few millimetres over a street,
# scaled to it by the piece's "size" (its x runs ALONG the street: the gutters are its two long edges). It darkens what lies under it, stands
# in puddles, ripples where drops land while it rains, and mirrors the lights round it.
#
# The mirror: light_up() goes through a map's pieces once it stands and lists what glows (neon_signs.gd glow(), the shops' lit fronts, street
# lamps) as upright rectangles; each film gets the nearest few. For every spot the shader sends the reflected look on to those rectangles
# and smears them, longer the rougher the ground, as wet asphalt does. No screen reads, so it is the same on Low and High. It mirrors only
# what never moves: no player and no prop is in it, disguised or not.
# Each film has a material of its own (no instance uniforms); the shader is one.
extends RefCounted

const KINDS := {"wet_street": "Rain-wet shine (lay it over a street)"}
const SIZES := {"wet_street": Vector3(1.0, 0.01, 1.0)}   # x, y, z in metres; origin = bottom middle; scaled to the street by the piece's "size"
const LOOKS := {"wet_street": ["Street: puddles, wet gutters", "Sidewalk: damp, a few puddles", "Street without gutters", "Standing water"]}

const MOST := 24          # glowing things one film mirrors (as in the shader); half of that on Low
const REACH := 26.0       # m: further than this from a film nothing is mirrored in it

# What glows on the front of a walk-in shop, in its own metres: [x middle, y middle, width, height, z, colour, strength]. (Its windows and
# sign, by eye: a reflection in a wet street is a smear. Front +z.)
const FRONTS := {
	"laundromat": [[-1.5, 1.6, 5.0, 2.0, 5.5, Color(1.0, 0.5, 0.85), 0.55], [0.0, 3.2, 7.0, 0.9, 5.62, Color(0.2, 1.0, 0.85), 0.4]],
	"music": [[-3.0, 1.6, 4.0, 1.9, 4.5, Color(1.0, 0.62, 0.3), 0.6], [3.0, 1.6, 4.0, 1.9, 4.5, Color(1.0, 0.62, 0.3), 0.5], [0.0, 3.3, 9.5, 0.7, 5.6, Color(1.0, 0.3, 0.18), 0.3]],
	"demon_store": [[0.0, 1.7, 8.0, 1.9, 4.5, Color(1.0, 0.3, 0.2), 0.5], [0.0, 4.0, 7.0, 0.8, 4.7, Color(1.0, 0.25, 0.3), 0.35]],
	"computer_shop": [[-1.0, 1.7, 5.4, 1.9, 4.05, Color(0.35, 0.85, 1.0), 0.55], [0.0, 3.25, 7.0, 0.8, 4.12, Color(0.3, 0.9, 1.0), 0.4]],
	"butcher_shop": [[0.0, 1.5, 9.0, 1.7, 5.5, Color(1.0, 0.45, 0.25), 0.5], [0.0, 3.5, 8.0, 0.9, 5.65, Color(1.0, 0.4, 0.12), 0.35]],
	"halo_cafe": [[0.0, 1.5, 6.4, 1.7, 4.5, Color(0.75, 0.95, 1.0), 0.6], [0.0, 3.3, 6.0, 0.8, 4.6, Color(0.35, 0.85, 1.0), 0.4]],
	"shop": [[-0.6, 1.6, 6.4, 1.8, 4.1, Color(1.0, 0.72, 0.4), 0.6], [0.0, 3.8, 7.6, 0.7, 4.15, Color(0.62, 0.36, 1.0), 0.4]],
	"pawn_shop": [[0.0, 1.7, 7.6, 1.9, 4.05, Color(0.55, 1.0, 0.5), 0.5], [0.0, 3.6, 5.0, 0.8, 4.2, Color(0.4, 1.0, 0.45), 0.35]],
	"bakery": [[0.0, 1.7, 9.0, 1.9, 6.5, Color(1.0, 0.75, 0.45), 0.5]],
}
# lamps, in their own metres: [x, y, z, colour, strength]
const LAMPS := {"city/streetlight": [0.43, 3.84, 0.0, Color(1.0, 0.82, 0.55), 1.0]}

static var raining := false
static var _shader: Shader


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return [_material(0)]


static func _material(look: int) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.render_priority = -1   # (before the rain and the shop windows, which are see-through as well)
	m.set_shader_parameter("water", [0.03, 0.02, 0.03, 1.0][look])
	m.set_shader_parameter("gutters", 1.0 if look == 0 else 0.0)
	m.set_shader_parameter("rain", 1.0 if raining else 0.0)
	return m


static func make(kind: String, look := 0) -> Node3D:
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var mi := MeshInstance3D.new()
	mi.name = "Film"
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	mi.mesh = pm
	mi.material_override = _material(clampi(look, 0, 3))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("wet_street")
	root.add_child(mi)
	return root


# Rain rings only while it rains (graphics.gd set_weather).
static func set_rain(tree: SceneTree, on: bool) -> void:
	raining = on
	for n: Node in tree.get_nodes_in_group("wet_street"):
		((n as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("rain", 1.0 if on else 0.0)


# Gives every wet street under `world` what glows round it (main.gd, once a map stands).
static func light_up(world: Node, pieces: Array, low := false) -> void:
	var films := world.get_tree().get_nodes_in_group("wet_street").filter(func(n): return world.is_ancestor_of(n))
	if films.is_empty():
		return
	var all := glowing(pieces)
	for f: MeshInstance3D in films:
		var inv := f.global_transform.affine_inverse()
		var near := []
		for g: Dictionary in all:
			var p: Vector3 = inv * (g["at"] as Vector3)
			var out := Vector2(maxf(absf(p.x) - 0.5, 0.0) * f.global_basis.x.length(), maxf(absf(p.z) - 0.5, 0.0) * f.global_basis.z.length()).length()
			if out < REACH:
				near.append([out - 6.0 * float(g["strength"]), g])
		near.sort_custom(func(a, b): return a[0] < b[0])
		near.resize(mini(near.size(), MOST / 2 if low else MOST))
		var mid := PackedVector4Array()
		var dir := PackedVector4Array()
		var col := PackedVector4Array()
		for i in MOST:
			var g: Dictionary = near[i][1] if i < near.size() else {}
			mid.append(Vector4(g["at"].x, g["at"].y, g["at"].z, g["half"].x) if not g.is_empty() else Vector4.ZERO)
			dir.append(Vector4(g["front"].x, g["front"].y, g["half"].y, 1.0 if g["both"] else 0.0) if not g.is_empty() else Vector4.ZERO)
			var c: Color = g.get("color", Color.BLACK)
			c = c.srgb_to_linear()
			col.append(Vector4(c.r, c.g, c.b, float(g.get("strength", 0.0))))
		var m: ShaderMaterial = f.material_override
		m.set_shader_parameter("glow_mid", mid)
		m.set_shader_parameter("glow_dir", dir)
		m.set_shader_parameter("glow_col", col)
		m.set_shader_parameter("glows", near.size())


# What glows on a map: [{at: middle, half: half width and height, front: the way it faces (x, z; zero: every way), both: seen from
# behind too, color, strength}, ...]
static func glowing(pieces: Array) -> Array:
	var neon: GDScript = load("res://scripts/neon_signs.gd")
	var out := []
	for p: Dictionary in pieces:
		var id := str(p.get("kind", p.get("model", "")))
		var is_neon: bool = p.get("type") == "building" and neon.has(id)
		if not (is_neon or FRONTS.has(id) or LAMPS.has(id)):
			continue
		var pos: Array = p["pos"]
		var rot: Array = p.get("rot", [0, 0, 0])
		var sz: Array = p.get("size", [1, 1, 1])
		var xf := Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot[0]), deg_to_rad(rot[1]), deg_to_rad(rot[2]))) * Basis.from_scale(Vector3(sz[0], sz[1], sz[2])), Vector3(pos[0], pos[1], pos[2]))
		if LAMPS.has(id):
			var l: Array = LAMPS[id]
			out.append({"at": xf * Vector3(l[0], l[1], l[2]), "half": Vector2(0.16, 0.1), "front": Vector2.ZERO, "both": true, "color": l[3], "strength": l[4]})
			continue
		var rows := []   # [middle, width, height, front, both, colour, strength]
		if is_neon:
			var s: Vector3 = neon.size(id)
			for g: Array in neon.glow(id, int(p.get("look", 0))):
				var r: Rect2 = g[0]
				var c := r.get_center()
				if id == "neon_blade":
					rows.append([Vector3(0, c.y, c.x), r.size.x, r.size.y, Vector3.RIGHT, true, g[1], g[2]])
				else:
					rows.append([Vector3(c.x, c.y, 0.0 if id == "neon_arch" else s.z), r.size.x, r.size.y, Vector3.BACK, id == "neon_arch", g[1], g[2]])
		else:
			for f: Array in FRONTS[id]:
				rows.append([Vector3(f[0], f[1], f[4]), f[2], f[3], Vector3.BACK, false, f[5], f[6]])
		for r: Array in rows:
			var n: Vector3 = xf.basis * (r[3] as Vector3)
			var side := Vector3.UP.cross(r[3])
			out.append({"at": xf * (r[0] as Vector3), "half": Vector2(float(r[1]) * (xf.basis * side).length(), float(r[2]) * xf.basis.y.length()) * 0.5,
					"front": Vector2(n.x, n.z).normalized(), "both": r[4], "color": r[5], "strength": float(r[6])})
	return out


const SHADER := """
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, fog_disabled, shadows_disabled;

uniform float water = 0.0;     // added to how deep it stands: -0.2 only damp, 1 a sheet of water
uniform float gutters = 1.0;   // water along the two long edges
uniform float rain = 1.0;      // drops landing
uniform int glows = 0;
uniform vec4 glow_mid[24];     // middle, half width
uniform vec4 glow_dir[24];     // front (x, z), half height, seen from behind too
uniform vec4 glow_col[24];     // colour, strength
varying vec3 at;
varying vec2 wide;             // metres in from the two long edges, metres along

float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
// Rings where drops land, as a tilt of the water: one drop at a time in every cell.
vec2 rings(vec2 p, float every, float seed) {
	vec2 c = floor(p / every);
	float r = h1(c + seed);
	float t = TIME * (0.9 + 0.5 * r) + r * 7.0;
	float n = floor(t);
	t -= n;
	vec2 o = (c + 0.3 + 0.4 * vec2(h1(c + n * 1.7 + seed), h1(c.yx + n * 2.3 + seed))) * every;
	vec2 d = p - o;
	float l = length(d);
	float w = l - t * every * 0.3;
	return d / max(l, 0.001) * sin(clamp(w * 90.0, -PI, PI)) * (1.0 - t) * (1.0 - t);
}
// How much of a bar of half width h a blur of half width b sees, x off its middle.
float bar(float x, float h, float b) { return smoothstep(h + b, h - b, abs(x)) * min(1.0, h / b * 1.3); }

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wide = vec2((0.5 - abs(VERTEX.z)) * length(MODEL_MATRIX[2].xyz), VERTEX.x * length(MODEL_MATRIX[0].xyz));
}

void fragment() {
	vec2 p = at.xz;
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	float far = length(to_eye);
	vec3 v = to_eye / far;
	float close = 1.0 - smoothstep(9.0, 24.0, far);
	// how deep the water stands: big soft hollows with a ragged edge, and the gutters
	float deep = vn(p * 0.21 + 3.7) * 0.6 + vn(p * 0.55 + 11.0) * 0.28 + vn(p * 1.9) * 0.12 + water;
	float edge = wide.x + (vn(vec2(wide.y * 1.3, 4.0)) - 0.5) * 0.3;
	deep = max(deep, gutters * (0.9 - edge * 0.75));
	float pool = smoothstep(0.585, 0.655, deep);
	float damp = smoothstep(0.3, 0.6, deep);
	// which way the surface tilts there
	vec2 tilt = (vec2(vn(p * 2.3), vn(p * 2.3 + 40.0)) - 0.5) * mix(0.07, 0.014, pool);
	vec2 g = vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8);
	tilt += (vec2(vn(p * 23.0) + vn(g * 37.0), vn(p * 23.0 + 9.0) + vn(g * 37.0 + 17.0)) - 1.0) * mix(0.075, 0.0, pool) * close;
	float run = gutters * smoothstep(0.75, 0.3, edge) * close;   // (the gutter runs)
	tilt += (vec2(vn(vec2(wide.y * 2.0 - TIME * 1.6, edge * 9.0)), vn(vec2(wide.y * 2.0 - TIME * 1.6, edge * 9.0 + 30.0))) - 0.5) * 0.07 * run;
	if (rain > 0.0 && close > 0.0) {
		tilt += (rings(p, 0.55, 1.0) + rings(p + 0.31, 0.41, 5.0)) * 0.05 * rain * close * mix(0.25, 1.0, pool);
	}
	vec3 n = normalize(vec3(tilt.x, 1.0, tilt.y));
	vec3 r = reflect(-v, n);
	r.y = max(r.y, 0.02);
	float rough = mix(mix(0.46, 0.26, damp), 0.09, pool);
	float down = max(dot(v, vec3(0.0, 1.0, 0.0)), 0.0);
	float shine = mix(0.2, 1.0, pow(max(1.0 - down, 0.0), 3.2)) * mix(0.75, 1.0, max(pool, damp * 0.6));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < glows; i++) {
		vec3 m = glow_mid[i].xyz - at;
		vec2 f = glow_dir[i].xy;
		if (dot(f, f) < 0.1) { f = -normalize(m.xz + vec2(0.0001)); }
		float toward = -dot(r.xz, f);                    // (> 0: the look runs at its front)
		float away = -dot(m.xz, f);
		if (glow_dir[i].w > 0.5 && away < 0.0) { toward = -toward; away = -away; }
		if (toward < 0.02 || away < 0.0) { continue; }
		float t = away / toward;
		vec3 q = r * t - m;                              // where it meets the glowing thing's plane, off its middle
		float b = t * rough * 0.11 + 0.1;
		float u = dot(q.xz, vec2(-f.y, f.x));
		float c = bar(u, glow_mid[i].w, b) * bar(q.y, glow_dir[i].z, b * 3.6 + 0.05);
		c *= mix(0.25 + 1.1 * vn(vec2(u * 2.6, q.y * 1.7) + float(i) * 7.3) * vn(vec2(u * 0.9 + 5.0, float(i))) * 2.0, 0.8, smoothstep(0.15, 0.7, b));   // (lit unevenly, as a window or a word is)
		sum += glow_col[i].rgb * glow_col[i].w * c * (1.0 - smoothstep(14.0, 26.0, length(m.xz)));
	}
	ALBEDO = vec3(0.0);
	SPECULAR = 0.6;
	ROUGHNESS = mix(0.38, 0.12, pool);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fade = 1.0 - smoothstep(45.0, 90.0, far);
	EMISSION = sum * shine * 1.9 * fade;
	ALPHA = mix(mix(0.38, 0.5, damp), 0.76, pool) * mix(0.6, 1.0, fade);
}
"""
