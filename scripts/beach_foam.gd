# Sea foam (Dec 24 2026, for the map The Last Resort): the "building" kind "beach_foam", a flat piece of lacy white foam to lay on the water.
# Nothing in it is solid and it casts no shadow; it is one opaque sheet with its holes cut out, so water and effects sort with it as with sand.
#   0 surf: the strip at the water's edge, solid along its front and thinning to lace behind. +z is the beach, up which it runs a little
#     (RISE); its middle goes a step up the sand from the water's edge, its bottom 2 or 3 cm over the water
#   1 a breaker: a long thin line, broken here and there, its ends running out
#   2 a patch of loose lace, round rocks and posts
# The lace is measured in the world, not in the piece (as water_sheet.gd's ripples are): strips laid end to end, overlapping by about OVERLAP
# at a slight angle, run into one line without a seam. It breathes by the shader's TIME alone. One shader, a material a look, no values per
# piece, the same on every graphics setting.
extends RefCounted

const KINDS := {"beach_foam": "Sea foam (lay it on the water)"}
const SIZES := {"beach_foam": Vector3(6.0, 0.13, 3.0)}   # x along the line, z across it; origin = bottom middle
const LOOKS := {"beach_foam": ["Surf at the water's edge", "Breaker, a long thin line", "Loose lace"]}
const OVERLAP := 1.8     # m two strips of a line share: in there one thins out while the other is whole
const RISE := [0.0, 0.008, 0.034, 0.13]  # the strip's height at each of ROWS, from the sea to the beach: it lies on a slope of sand
const ROWS := [-0.5, -0.32, -0.12, 0.5]   # of its width

# front: how far the solid front stands beach side of the middle line (m), trail: how far behind it the lace runs out, sway: how far the line
# wanders, broken: how much of it is missing, round: a patch, not a line
const SHAPES := [
	{"front": 0.30, "trail": 1.25, "sway": 1.0, "broken": 0.0, "loose": 0.0},
	{"front": 0.12, "trail": 0.62, "sway": 0.75, "broken": 1.0, "loose": 0.0},
	{"front": 0.0, "trail": 0.0, "sway": 0.8, "broken": 0.0, "loose": 1.0},
]

static var _shader: Shader
static var _mats := {}
static var _mesh: ArrayMesh


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(_kind: String) -> Array:
	return ["Ground", "Decorations"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return [_material(0)]


static func _material(look: int) -> ShaderMaterial:
	if not _mats.has(look):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		var m := ShaderMaterial.new()
		m.shader = _shader
		for key: String in SHAPES[look]:
			m.set_shader_parameter(key, SHAPES[look][key])
		_mats[look] = m
	return _mats[look]


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, SHAPES.size() - 1)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	if _mesh == null:
		_mesh = _strip(SIZES[kind])
	var mi := MeshInstance3D.new()
	mi.name = "Foam"
	mi.mesh = _mesh
	mi.material_override = _material(look)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_grime", true)
	mi.set_meta("keep_far", true)
	root.add_child(mi)
	return root


static func _strip(s: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ROWS.size():
		for x: float in [-0.5, 0.5]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x * s.x, RISE[j], ROWS[j] * s.z))
	for j in ROWS.size() - 1:
		for i: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(j * 2 + i)
	return st.commit()


const SHADER := """
shader_type spatial;
render_mode diffuse_burley, alpha_to_coverage;

uniform float front = 0.3;
uniform float trail = 1.25;
uniform float sway = 1.0;
uniform float broken = 0.0;
uniform float loose = 0.0;
varying vec3 wp;
varying vec2 at;            // metres in the piece: along it, and across it toward the beach
varying flat vec2 reach;    // half its length and width in metres

float hv(ivec2 p) {
	uint h = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float vn(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + ivec2(1, 0)), f.x), mix(hv(i + ivec2(0, 1)), hv(i + ivec2(1, 1)), f.x), f.y);
}
// Bubbles pressed together: below 0 in the corners where three meet, 0 on the skin between two, more the further into one. They drift about
// their places.
float skins(vec2 p, int seed) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 c = i + ivec2(x, y);
			float a = hv(c + ivec2(seed, 17)) * 6.2832 + TIME * (0.12 + 0.2 * hv(c + ivec2(5, seed)));
			vec2 o = vec2(float(x), float(y)) + 0.5 + 0.34 * vec2(cos(a), sin(a)) - f;
			float d = dot(o, o);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	d1 = sqrt(d1);
	float curve = (0.56 - d1) * 1.5;      // (a bubble's corners are round)
	float flat_side = sqrt(d2) - d1;
	float k = clamp(0.5 + 0.5 * (curve - flat_side) / 0.22, 0.0, 1.0);
	return mix(curve, flat_side, k) - 0.22 * k * (1.0 - k);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 k = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	at = VERTEX.xz * k;
	reach = vec2(3.0, 1.5) * k;
}

void fragment() {
	vec2 p = wp.xz;
	float px = max(length(dFdx(p)), length(dFdy(p)));
	// the line: it wanders in long bays and short scallops, and the swell pushes it a hand up the sand and back
	float swell = sin(TIME * 0.55 + vn(p * 0.09) * 12.0);
	float bays = (vn(p * 0.42) - 0.5) * 0.8 + (vn(p * 1.3 + 7.0) - 0.5) * 0.42 + (vn(p * 3.9 + 3.0) - 0.5) * 0.13;
	float d = at.y - bays * sway - swell * 0.13;
	float ends = reach.x - abs(at.x);
	float brow = front - 0.4 * (1.0 - smoothstep(0.0, 0.9, ends));   // (falling back at the strip's ends: the next one, a little turned, takes over)
	// how thick the foam lies: whole along its front, then less and less behind it
	float thick;
	if (loose > 0.5) {
		vec2 q = at / reach;
		thick = 0.62 * (1.0 - smoothstep(0.15, 0.95, length(q) + bays * 0.45)) * (0.75 + 0.25 * swell);
	} else {
		float back = clamp((brow - d) / (front + trail), 0.0, 1.0);
		thick = pow(1.0 - back, 1.55) * 1.12;
		float here = vn(p * 0.31 + 31.0) * 0.7 + vn(p * 0.9 + 13.0) * 0.3;
		thick *= mix(1.0, smoothstep(0.26, 0.46, here), broken);
		thick *= smoothstep(0.0, mix(0.9, 2.6, broken), ends + (vn(p * 2.1) - 0.5) * 0.5);
	}
	thick *= smoothstep(0.0, 0.2, reach.y - abs(at.y));   // (never cut off straight by the piece's own side)
	// bubbles of two sizes; the skins between them grow until they close
	vec2 b = p + (vec2(vn(p * 2.3), vn(p * 2.3 + 11.0)) - 0.5) * 0.3;
	float big = skins(b * 2.7, 3);
	float small = skins(b * 8.0, 9);
	float lace = min(mix(-0.12, 0.80, thick) - big * (1.0 - 0.35 * thick), 0.35);
	float froth = (mix(-0.55, 1.05, thick) - small) * 0.5;
	lace = max(lace, froth);
	// from further off than one can see the holes: as white as it is thick
	lace = mix(lace, (thick - 0.42) * 0.8, smoothstep(0.05, 0.16, px));
	float edge = brow - d;
	float a = loose > 0.5 ? lace : min(lace, edge * 1.5);
	ALPHA = clamp(0.5 + a * 2.0, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.5;
	ALPHA_TEXTURE_COORDINATE = p * 0.0001;
	// white where it is heaped, the water showing through where it is thin
	float heap = smoothstep(0.0, 0.16, a);
	vec3 col = mix(vec3(0.66, 0.90, 0.89), vec3(0.97, 0.985, 0.98), heap);
	col *= 0.94 + 0.06 * vn(p * 23.0) * (1.0 - smoothstep(0.02, 0.06, px)) + 0.03 * smoothstep(0.02, 0.06, px);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
"""
