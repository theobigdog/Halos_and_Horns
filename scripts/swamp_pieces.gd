# The lava swamp's own pieces (Ted, Dec 22, from the pictures he picked: "I would like the central stump thing of K3, the bones,
# ribs, spines (as long as you can make them look the right color and shape!) of J3 mixed together for the swamp"): "building"
# kinds, structures you can't be.
#   swamp_stump        the great burnt stump: hollow, walk-in. A split at the front (+z), a low way out at the back left, broken steps
#                      round the inside up to a ledge and a hole over what's left of a limb, three niches in the thick of the wall.
#   bone_*             bones of something enormous: a rib, a rib cage you walk under, a rearing backbone, a horned skull you can
#                      crawl into from behind, a heap.
#   swamp_tree_*       burnt trees with fire in their cracks: a tall snag, a thick split trunk, a low rotted-out stump.
#   basalt_*, backbone_road_*, lava_tube_*, picker_shack   what stands on the lava swamp's playing field (Dec 27): made and drawn another way, by swamp_field.gd
# They're sculpted (tools/swamp_sculpt.py, then tools/swamp_bake.gd) and loaded from assets/swamp/ the first time a map has one.
# Every corner carries a colour (alpha: how open it is) and CUSTOM0, where it is in its own part (bones: across, across, along in
# metres, 0 bone / 1 horn / 2 tooth / 3 packed ash; wood: cos and sin round the trunk, half as long on a limb, 0 on a
# floor; metres along; how deep in a burning crack).
# Every number here is a first guess.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const Field = preload("res://scripts/swamp_field.gd")
const B13 = preload("res://scripts/finish2_b13.gd")   # (the skull's bone, the stump's charcoal)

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
	"basalt_hill": "Basalt columns (a hill to climb)",   # (Dec 27: swamp_field.gd; labels as in its KINDS)
	"basalt_ring": "Basalt columns (a ring with a hollow)",
	"basalt_tall": "Basalt columns (tall)",
	"basalt_road": "Basalt columns (up to a road)",
	"backbone_road_west": "Backbone high road (long and level)",
	"backbone_road_east": "Backbone high road (down to the ground)",
	"backbone_road_skull": "Backbone high road (with four steps)",
	"lava_tube_w": "Lava tube (thick blocks)",
	"lava_tube_e": "Lava tube (thin flows)",
	"lava_tube_n": "Lava tube (small columns)",
	"picker_shack": "Bone picker's shack (on stilts, walk-in)",
}
const BONE_LOOKS := ["Aged ivory", "Smoke-stained", "Ash-gray", "Scorched by the lava"]
const WOOD_LOOKS := ["Burning inside", "Gone cold", "Ashen, embers"]
# bones: [tint, how gray 0..1, metres of soot up from the ground, how much of it glows at the foot]
const BONE_LOOK := [[Color(1, 1, 1), 0.0, 0.0, 0.0], [Color(0.66, 0.58, 0.5), 0.1, 2.2, 0.0], [Color(0.86, 0.87, 0.9), 0.72, 0.4, 0.0], [Color(0.82, 0.74, 0.66), 0.0, 1.6, 1.0]]
# wood: [tint, how bright its cracks burn, ash lying on it]
const WOOD_LOOK := [[Color(1, 1, 1), 1.0, 0.0], [Color(0.92, 0.95, 1.0), 0.0, 0.15], [Color(1.25, 1.24, 1.22), 0.45, 0.7]]
# the bark's slabs as swamp_sculpt.py carved them: how many round, how tall (m), the seed
const SLABS := {"swamp_stump": Vector3(30, 2.1, 1), "swamp_tree_snag": Vector3(12, 1.1, 2), "swamp_tree_split": Vector3(15, 1.25, 5), "swamp_tree_stump": Vector3(18, 0.7, 8)}
const STUMP_LIGHT := Vector3(0.1, 1.7, 0.1)    # the glow inside, over the crack in the floor
const STUMP_REACH := 9.5
const STUMP_LUX := 3.6

static var _res := {}
static var _mats := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func is_bone(kind: String) -> bool:
	return kind.begins_with("bone_")


# One lives in it: made to fit, so it can't be resized.
static func walk_in(kind: String) -> bool:
	return kind == "swamp_stump" or kind in Field.WALK_IN


static func looks(kind: String) -> Array:
	if Field.has(kind):
		return Field.looks(kind)
	return BONE_LOOKS if is_bone(kind) else WOOD_LOOKS


static func _load(name: String) -> Resource:
	if not _res.has(name):
		_res[name] = load(DIR + name + ".res")
	return _res[name]


static func mesh(kind: String, low := false, look := 0) -> ArrayMesh:
	if Field.has(kind):
		return Field.mesh(kind, low, look)
	return _load(kind + ("_low" if low else "_high"))


# What you bump into and stand on. The two tall trees' limbs were one block each from trunk to tip, and you stood up to 7 m over a crooked
# one (Dec 24): they are solid as drawn now, by the plainer mesh, so the same on every graphics setting.
static func solids(kind: String, look := 0) -> Array:
	if Field.has(kind):
		return Field.solids(kind, look)
	if not kind in ["swamp_tree_snag", "swamp_tree_split"]:
		return _load(kind + "_solid").get_meta("shapes")
	if not _res.has(kind + "_drawn"):
		var s := ConcavePolygonShape3D.new()
		s.backface_collision = true
		s.set_faces(mesh(kind, true).get_faces())
		_res[kind + "_drawn"] = s
	return [_res[kind + "_drawn"]]


static func size(kind: String) -> Vector3:
	if Field.has(kind):
		return Field.size(kind)
	var b := mesh(kind).get_aabb()
	return Vector3(maxf(b.end.x, -b.position.x) * 2.0, b.end.y, maxf(b.end.z, -b.position.z) * 2.0)


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, looks(kind).size() - 1)
	var low := Graphics.quality <= 0
	var root := Node3D.new()
	root.name = "SwampPiece"
	var mi := MeshInstance3D.new()
	mi.name = "Shape"
	mi.mesh = mesh(kind, low, look)
	mi.material_override = material(kind, look, low)
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Shape3D in solids(kind, look):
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
	if Field.has(kind):
		return Field.material(kind, look, low)
	var bone := is_bone(kind)
	var key := "%s%d%s" % ["bone" if bone and kind != "bone_skull" else kind, look, low]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = shader(kind if kind in ["bone_skull", "swamp_stump"] else ("bone" if bone else "wood"), low)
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
		m.set_shader_parameter("slabs", SLABS[kind])
	_mats[key] = m
	return m


# (for fx_warmup.gd: drawn once ahead of time)
static func materials() -> Array:
	var low := Graphics.quality <= 0
	return [material("bone_rib", 0, low), material("swamp_tree_snag", 0, low), material("bone_skull", 0, low), material("swamp_stump", 0, low)] + Field.materials()


static var _shaders := {}


static func shader(what: String, low: bool) -> Shader:   # (what: "bone", "wood", or one of the two that have their own)
	var key := "%s%s" % [what, low]
	if not _shaders.has(key):
		var sh := Shader.new()
		# (both sides drawn: here and there the thinning folds a sliver over, and you saw through it. fragment() turns the
		# normal back outward, so a folded one is lit like what's round it)
		var head := "shader_type spatial;\nrender_mode cull_disabled;\n" + ("#define LOW\n" if low else "")
		match what:
			"bone": head += NOISE + BONE_SHADER
			"bone_skull": head += NOISE + B13.SKULL
			"swamp_stump": head += NOISE + BARK_SHADER.replace("//<FN>", B13.CHAR_FN).replace("//<CHAR>", B13.CHAR)
			_: head += NOISE + BARK_SHADER
		sh.code = head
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
// straight cracks: how far from the seam between two cells (0 on it), in cells
float seam(vec3 p) {
	vec3 i = floor(p - 0.5);
	float a = 9.0, b = 9.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float(k >> 2));
		float d = distance(c + 0.2 + 0.6 * vec3(hv(c), hv(c + 17.0), hv(c + 31.0)), p);
		b = d < a ? a : min(b, d);
		a = min(a, d);
	}
	return b - a;
}
// (a corner's colour can come out a hair under nothing past the edge of its triangle, and pow() of that is no number at all:
// each such dot bloomed into a white blob)
vec3 corner(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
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
	return l > 1e-12 ? b / l : nrm;   // (a sliver of a triangle has no slope to go by)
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
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 c = corner(COLOR.rgb) * 1.12;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))), 0.10);
	float open = clamp(COLOR.a, 0.0, 1.0);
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
	float crack = smoothstep(0.42, 0.62, n3(op * 0.8 + 3.0)) * (1.0 - is_horn) * (1.0 - is_dirt);   // (only in places)
	if (crack > 0.0) {
		float e = seam(vec3(part.xy * 1.5, part.z * 0.5) + (n3(op * 5.0) - 0.5) * 0.12);
		crack *= 1.0 - smoothstep(0.008, 0.014 + px * 2.0, e);
		crack *= 1.0 - smoothstep(0.02, 0.06, px);
	}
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
	float ember = scorch * low * low * smoothstep(0.5, 0.75, n3(op * 2.6 + 5.0)) * (0.4 + 0.6 * smoothstep(0.3, 0.0, seam(op * 2.2)));
	ALBEDO = c;
	EMISSION = vec3(1.0, 0.16, 0.02) * ember * 0.7;
	ROUGHNESS = mix(0.86, 0.55, is_horn);
	SPECULAR = mix(0.22, 0.4, is_horn);
	AO = 0.45 + 0.55 * open;
	AO_LIGHT_AFFECT = 0.35;
#ifndef LOW
	NORMAL = bump(VERTEX, NORMAL, h);
#endif
}
"""

# Burnt bark: the slabs it was sculpted in (bark() in tools/swamp_sculpt.py, the same sums, so the dark gaps drawn here lie in
# the ones carved there), split finely along the grain, ash lying where it faces up, fire at the bottom of the deep cracks.
# CUSTOM0's cos and sin are 1 long on a trunk, half that on a limb or root, 0 on a floor or step.
const BARK_SHADER := """
uniform vec3 tint : source_color = vec3(1.0);
uniform float fire = 1.0;
uniform float ash = 0.0;
uniform vec3 slabs = vec3(12.0, 1.1, 2.0);      // round it, how tall each (m), the sculpt's seed
void vertex() {
	op = VERTEX;
	part = CUSTOM0;
}
float hb(vec3 p) {
	uvec3 u = uvec3(ivec3(floor(p + 0.5)));
	uint h = u.x * 1597334677u ^ u.y * 3812015801u ^ u.z * 2798796415u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	h *= 3266489917u;
	h ^= h >> 16u;
	return float(h & 16777215u) / 16777215.0;
}
float nb(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hb(i), hb(i + vec3(1, 0, 0)), f.x), mix(hb(i + vec3(0, 1, 0)), hb(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hb(i + vec3(0, 0, 1)), hb(i + vec3(1, 0, 1)), f.x), mix(hb(i + vec3(0, 1, 1)), hb(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// [which slab 0..1, how far from the gap beside it, in slabs]
vec2 slab(vec2 at, float n, float seed) {
	vec2 i = floor(at);
	float f1 = 9.0, f2 = 9.0, who = 0.0;
	for (int k = 0; k < 9; k++) {
		vec2 c = i + vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
		float w = n > 0.0 ? mod(c.x, n) : c.x;
		vec2 q = abs(c + vec2(hb(vec3(w, c.y, seed)) * 0.7 + 0.15, hb(vec3(w, c.y, seed + 7.0)) * 0.8 + 0.1) - at);
		float d = max(q.x, q.y) * 0.75 + length(q) * 0.25;
		if (d < f1) {
			f2 = f1;
			f1 = d;
			who = hb(vec3(w, c.y, seed + 13.0));
		} else {
			f2 = min(f2, d);
		}
	}
	return vec2(who, f2 - f1);
}
//<FN>
void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 c = corner(COLOR.rgb) * tint;
	float open = clamp(COLOR.a, 0.0, 1.0);
	vec3 up3 = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float px = length(fwidth(op));
	float n = n3(op * 1.3);
	float round_ = length(part.xy);
	vec2 dir = round_ > 0.01 ? part.xy / round_ : vec2(1.0, 0.0);
	float turn = atan(dir.y, dir.x) / TAU;
	vec2 s;
	float wide;                   // (a slab's width, m)
	vec3 g;                       // (the grain's own space: squeezed across it, long along it)
	if (round_ > 0.75) {
		vec2 at = vec2(turn * slabs.x, part.z / slabs.y);
		at.x += (nb(vec3(dir.x * 2.0 + 5.0, part.z * 0.5, dir.y * 2.0 + slabs.z)) - 0.5) * 0.7;
		at.y += (nb(vec3(dir.x * 5.0, part.z * 0.4 + 3.0, dir.y * 5.0 + slabs.z)) - 0.5) * 0.35;
		s = slab(at, slabs.x, slabs.z);
		wide = TAU * length(op.xz) / slabs.x;
		g = vec3(dir * slabs.x * 0.9, part.z * 0.8);
	} else if (round_ > 0.25) {
		s = slab(vec2(turn * 6.0 + (n - 0.5) * 0.5, part.z * 1.3), 6.0, 3.0);
		wide = 0.3;
		g = vec3(dir * 4.0, part.z * 0.8);
	} else {
		s = slab(vec2(op.x * 1.5 + op.y * 0.7 + (n - 0.5) * 0.5, op.z * 1.0 + op.y * 0.7), 0.0, 5.0);
		wide = 0.65;
		g = vec3(op.x * 5.0, op.y * 5.0, op.z * 0.9);
	}
	float aa = px / max(wide, 0.05);
	float gap = 1.0 - smoothstep(0.03, 0.075 + aa * 1.5, s.y);
	gap = mix(gap, 0.12, smoothstep(0.15, 0.6, aa));      // (far off: just a little darker, nothing left to shimmer)
	float fib = n3(g * vec3(1.6, 1.6, 1.0));
	float h = 0.0;
#ifndef LOW
	float fine = 1.0 - smoothstep(0.02, 0.08, px);
	fib = mix(fib, n3(g * vec3(4.6, 4.6, 2.0) + 7.0), 0.45);
	float thin = smoothstep(0.35, 1.1, length(fwidth(g)) * 4.6);      // (grain finer than a few pixels, as on a trunk's edge: it drew as steps)
	fib = mix(fib, 0.5, thin);
	fine *= 1.0 - thin;
	h = (fib * 0.022 + smoothstep(0.0, 0.16, s.y) * 0.035) * fine;
#endif
	c *= (0.70 + 0.55 * s.x) * (0.72 + 0.56 * fib);
	c *= 1.0 + 0.35 * smoothstep(0.05, 0.12, s.y) * smoothstep(0.26, 0.12, s.y);      // (a slab's worn edge)
	c *= 1.0 - 0.8 * gap;
	float lie = smoothstep(0.35, 0.8, up3.y + (n - 0.5) * 0.5) * smoothstep(0.35, 0.7, open);
	c = mix(c, vec3(0.19, 0.175, 0.16) * (0.7 + 0.6 * n3(op * 7.0)), lie * ash);
	// the fire: from how deep in a crack it is, and in the gaps between the slabs beside one; breathing very slowly, crusted here and there
	float deep = clamp(part.w, 0.0, 1.0);
	float near = smoothstep(0.06, 0.3, deep);
	float cool = smoothstep(0.4, 0.8, n3(op * vec3(3.0, 1.6, 3.0) + 9.0));
	float e = smoothstep(0.46, 0.86, deep + (gap - 0.35 * fib) * 0.30 * near - 0.25 * cool) * fire;
	e *= 0.9 + 0.1 * sin(TIME * 0.7 + op.y * 1.5 + op.x);
	float lit = smoothstep(0.05, 0.6, deep) * fire;       // (the wood beside it catches the light)
	float sheen = 0.0;
//<CHAR>
	vec3 hot = mix(vec3(0.55, 0.035, 0.004), vec3(1.0, 0.20, 0.02), smoothstep(0.15, 0.6, e));
	hot = mix(hot, vec3(1.0, 0.46, 0.09), smoothstep(0.75, 1.0, e));
	ALBEDO = c * (1.0 - 0.7 * e);
	EMISSION = hot * e * 1.7 + vec3(0.35, 0.045, 0.006) * lit * 0.16;
	ROUGHNESS = 0.92 - 0.40 * sheen;
	SPECULAR = 0.18 + 0.34 * sheen;
	AO = 0.35 + 0.65 * open;
	AO_LIGHT_AFFECT = 0.4;
#ifndef LOW
	NORMAL = bump(VERTEX, NORMAL, h);
#endif
}
"""
