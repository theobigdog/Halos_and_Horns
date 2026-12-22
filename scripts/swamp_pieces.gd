# The lava swamp's own pieces (Ted, Dec 22, from the pictures he picked: "I would like the central stump thing of K3, the bones,
# ribs, spines (as long as you can make them look the right color and shape!) of J3 mixed together for the swamp"): "building"
# kinds, structures you can't be.
#   swamp_stump        the great burnt stump: hollow, walk-in. A split at the front (+z), a low way out at the back left, broken steps
#                      round the inside up to a ledge and a hole over what's left of a limb, three niches in the thick of the wall.
#   bone_*             bones of something enormous: a rib, a rib cage you walk under, a rearing backbone, a horned skull you can
#                      crawl into from behind, a heap.
#   swamp_tree_*       burnt trees with fire in their cracks: a tall snag, a thick split trunk, a low rotted-out stump.
# They're sculpted (tools/swamp_sculpt.py, then tools/swamp_bake.gd) and loaded from assets/swamp/ the first time a map has one.
# Every corner carries a colour (alpha: how open it is) and CUSTOM0, where it is in its own part (bones: across, across, along in
# metres, 0 bone / 1 horn / 2 tooth / 3 packed ash; wood: cos and sin round the trunk, metres along, how deep in a burning crack).
# Every number here is a first guess.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")

const DIR := "res://assets/swamp/"
const KINDS := {
	"swamp_stump": "Great burnt stump (walk-in)",
	"bone_rib": "Giant rib",
	"bone_ribcage": "Giant rib cage (walk under)",
	"bone_spine": "Giant backbone (rearing up)",
	"bone_skull": "Giant demon skull (hollow)",
	"bone_heap": "Heap of giant bones",
	"swamp_tree_snag": "Burnt tree: tall snag",
	"swamp_tree_split": "Burnt tree: split trunk",
	"swamp_tree_stump": "Burnt tree: low stump",
}
const BONE_LOOKS := ["Aged ivory", "Smoke-stained", "Ash-gray", "Scorched by the lava"]
const WOOD_LOOKS := ["Burning inside", "Gone cold", "Ashen, embers"]
# bones: [tint, how gray 0..1, metres of soot up from the ground, how much of it glows at the foot]
const BONE_LOOK := [[Color(1, 1, 1), 0.0, 0.0, 0.0], [Color(0.66, 0.58, 0.5), 0.1, 2.2, 0.0], [Color(0.86, 0.87, 0.9), 0.72, 0.4, 0.0], [Color(0.82, 0.74, 0.66), 0.0, 1.6, 1.0]]
# wood: [tint, how bright its cracks burn, ash lying on it]
const WOOD_LOOK := [[Color(1, 1, 1), 1.0, 0.0], [Color(0.92, 0.95, 1.0), 0.0, 0.15], [Color(1.25, 1.24, 1.22), 0.45, 0.7]]
const STUMP_LIGHT := Vector3(0.1, 1.0, 0.1)    # the glow inside, over the crack in the floor
const STUMP_REACH := 7.5
const STUMP_LUX := 1.7

static var _res := {}
static var _mats := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func is_bone(kind: String) -> bool:
	return kind.begins_with("bone_")


static func looks(kind: String) -> Array:
	return BONE_LOOKS if is_bone(kind) else WOOD_LOOKS


static func _load(name: String) -> Resource:
	if not _res.has(name):
		_res[name] = load(DIR + name + ".res")
	return _res[name]


static func mesh(kind: String, low := false) -> ArrayMesh:
	return _load(kind + ("_low" if low else "_high"))


static func size(kind: String) -> Vector3:
	var b := mesh(kind).get_aabb()
	return Vector3(maxf(b.end.x, -b.position.x) * 2.0, b.end.y, maxf(b.end.z, -b.position.z) * 2.0)


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, looks(kind).size() - 1)
	var low := Graphics.quality <= 0
	var root := Node3D.new()
	root.name = "SwampPiece"
	var mi := MeshInstance3D.new()
	mi.name = "Shape"
	mi.mesh = mesh(kind, low)
	mi.material_override = material(kind, look, low)
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Shape3D in _load(kind + "_solid").get_meta("shapes"):
		var cs := CollisionShape3D.new()
		cs.shape = s
		body.add_child(cs)
	if kind == "swamp_stump" and look != 1:
		var l := OmniLight3D.new()
		l.name = "Glow"
		l.position = STUMP_LIGHT
		l.light_color = Color(1.0, 0.42, 0.13)
		l.light_energy = STUMP_LUX * (1.0 if look == 0 else 0.6)
		l.omni_range = STUMP_REACH
		l.omni_attenuation = 1.1
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.shadow_enabled = false
		root.add_child(l)
	return root


# ---------------------------------------------------------------- what they're made of

static func material(kind: String, look: int, low: bool) -> ShaderMaterial:
	var bone := is_bone(kind)
	var key := "%s%d%s" % ["bone" if bone else kind, look, low]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = shader(bone, low)
	if bone:
		var l: Array = BONE_LOOK[look]
		m.set_shader_parameter("tint", l[0])
		m.set_shader_parameter("gray", l[1])
		m.set_shader_parameter("soot", l[2])
		m.set_shader_parameter("scorch", l[3])
	else:
		var l: Array = WOOD_LOOK[look]
		m.set_shader_parameter("tint", l[0])
		m.set_shader_parameter("fire", l[1])
		m.set_shader_parameter("ash", l[2])
		m.set_shader_parameter("around", 26.0 if kind == "swamp_stump" else 7.0)
	_mats[key] = m
	return m


# (for fx_warmup.gd: drawn once ahead of time)
static func materials() -> Array:
	var low := Graphics.quality <= 0
	return [material("bone_rib", 0, low), material("swamp_stump", 0, low)]


static var _shaders := {}


static func shader(bone: bool, low: bool) -> Shader:
	var key := "%s%s" % [bone, low]
	if not _shaders.has(key):
		var sh := Shader.new()
		var head := "shader_type spatial;\nrender_mode cull_back;\n" + ("#define LOW\n" if low else "")
		sh.code = head + NOISE + (BONE_SHADER if bone else BARK_SHADER)
		_shaders[key] = sh
	return _shaders[key]


const NOISE := """
varying vec3 op;      // where on the piece (m)
varying vec4 part;    // where in its own part (CUSTOM0)
float hv(vec3 p) {
	uvec3 u = uvec3(ivec3(floor(p)) + 65536);
	uint h = u.x * 1597334677u ^ u.y * 3812015801u ^ u.z * 2798796415u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hv(i), hv(i + vec3(1, 0, 0)), f.x), mix(hv(i + vec3(0, 1, 0)), hv(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hv(i + vec3(0, 0, 1)), hv(i + vec3(1, 0, 1)), f.x), mix(hv(i + vec3(0, 1, 1)), hv(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// fine lines where a noise crosses its middle, thinned out before they get finer than a pixel (no shimmer)
float veins(vec3 p, float wide) {
	float v = abs(n3(p) - 0.5);
	float px = fwidth(v) + 0.0001;
	return (1.0 - smoothstep(wide, wide + px * 1.5, v)) * (1.0 - smoothstep(0.08, 0.3, px));
}
vec3 bump(vec3 vtx, vec3 nrm, float h) {
	vec3 dx = dFdx(vtx);
	vec3 dy = dFdy(vtx);
	vec3 r1 = cross(dy, nrm);
	vec3 r2 = cross(nrm, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 b = abs(det) * nrm - g;
	float l = length(b);
	return l > 1e-12 ? b / l : nrm;   // (a sliver of a triangle has no slope to go by: it drew as a white blob)
}
"""

# Bone: matte, a faint grain running along it, hairline cracks, ochre and soot from below. Horn is darker, a little shinier.
const BONE_SHADER := """
uniform vec3 tint : source_color = vec3(1.0);
uniform float gray = 0.0;
uniform float soot = 0.0;
uniform float scorch = 0.0;
void vertex() {
	op = VERTEX;
	part = CUSTOM0;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float is_horn = smoothstep(0.3, 0.7, part.w) * (1.0 - smoothstep(1.3, 1.7, part.w));
	float is_dirt = smoothstep(2.4, 2.7, part.w);
	float px = length(fwidth(op));
	vec3 g = vec3(part.xy * 22.0, part.z * 1.7);
	float grain = n3(g);
	float h = 0.0;
#ifndef LOW
	grain = grain * 0.6 + n3(g * vec3(2.3, 2.3, 2.6) + 11.0) * 0.4;
	float pores = n3(op * 34.0);
	float fine = 1.0 - smoothstep(0.012, 0.05, px);      // (the fine things go before they'd shimmer)
	float crack = veins(vec3(part.xy * 5.0, part.z * 0.55) + n3(op * 3.0) * 0.5, 0.006) * smoothstep(0.45, 0.65, n3(op * 0.9 + 3.0)) * (1.0 - is_horn) * (1.0 - is_dirt);
	c *= 1.0 - 0.22 * fine * smoothstep(0.62, 0.85, pores) * (1.0 - is_horn);
	c *= 1.0 - 0.62 * crack;
	h = (grain * 0.006 - crack * 0.008 - smoothstep(0.6, 0.85, pores) * 0.002) * fine;
#endif
	c *= mix(0.80 + 0.40 * grain, 1.0, is_dirt);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * 1.06, gray * (1.0 - is_horn));
	c *= mix(tint, vec3(1.0), is_horn);
	float n = n3(op * 1.6);
	float low = soot > 0.0 ? (1.0 - smoothstep(0.0, soot, op.y + (n - 0.5) * soot)) : 0.0;
	c = mix(c, vec3(0.018, 0.014, 0.012), low * 0.82);
	float ember = scorch * low * low * smoothstep(0.5, 0.75, n3(op * 2.6 + 5.0)) * (0.4 + 0.6 * veins(op * 3.1, 0.05));
	ALBEDO = c;
	EMISSION = vec3(1.0, 0.16, 0.02) * ember * 0.7;
	ROUGHNESS = mix(0.86, 0.55, is_horn);
	SPECULAR = mix(0.22, 0.4, is_horn);
	AO = 0.35 + 0.65 * COLOR.a;
	AO_LIGHT_AFFECT = 0.35;
#ifndef LOW
	NORMAL = bump(VERTEX, NORMAL, h);
#endif
}
"""

# Burnt bark: slabs split finely along the trunk, ash lying where it faces up, fire at the bottom of the deep cracks.
const BARK_SHADER := """
uniform vec3 tint : source_color = vec3(1.0);
uniform float fire = 1.0;
uniform float ash = 0.0;
uniform float around = 8.0;      // how many grains round it (about 1/6 of them)
void vertex() {
	op = VERTEX;
	part = CUSTOM0;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * tint;
	vec3 up3 = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float px = length(fwidth(op));
	vec3 g = vec3(part.xy * around, part.z * 0.9);
	float fib = n3(g * vec3(1.6, 1.6, 1.0));
	float h = 0.0;
	float n = n3(op * 1.3);
#ifndef LOW
	float fine = 1.0 - smoothstep(0.02, 0.08, px);
	fib = fib * 0.55 + n3(g * vec3(4.2, 4.2, 2.2) + 7.0) * 0.45;
	float split = veins(vec3(part.xy * around * 0.9, part.z * 0.7) + n * 0.6, 0.02) + veins(vec3(part.xy * around * 0.35, part.z * 2.1) + n * 1.2, 0.012);   // along, and across into blocks
	split = min(split, 1.0);
	c *= 1.0 - 0.6 * split;
	h = (fib * 0.03 - split * 0.03) * fine;
#endif
	c *= 0.62 + 0.76 * fib;
	float lie = smoothstep(0.35, 0.8, up3.y + (n - 0.5) * 0.5) * smoothstep(0.35, 0.7, COLOR.a);
	c = mix(c, vec3(0.19, 0.175, 0.16) * (0.7 + 0.6 * n3(op * 7.0)), lie * ash);
	// the fire: from how deep in a crack it is, breathing very slowly, cooler and crusted here and there
	float deep = part.w;
	float cool = smoothstep(0.35, 0.75, n3(op * 2.3 + 9.0));
	float e = smoothstep(0.22, 0.85, deep - 0.22 * cool) * fire;
	e *= 0.9 + 0.1 * sin(TIME * 0.7 + op.y * 1.5 + op.x);
	float lit = smoothstep(0.02, 0.4, deep) * fire;       // (the wood beside it catches the light)
	vec3 hot = mix(vec3(0.55, 0.035, 0.004), vec3(1.0, 0.22, 0.025), smoothstep(0.15, 0.6, e));
	hot = mix(hot, vec3(1.0, 0.52, 0.12), smoothstep(0.7, 1.0, e));
	ALBEDO = c * (1.0 - 0.7 * e);
	EMISSION = hot * e * 1.9 + vec3(0.35, 0.045, 0.006) * lit * 0.35;
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
	AO = 0.3 + 0.7 * COLOR.a;
	AO_LIGHT_AFFECT = 0.4;
#ifndef LOW
	NORMAL = bump(VERTEX, NORMAL, h);
#endif
}
"""
