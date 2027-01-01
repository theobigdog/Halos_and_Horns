# The Fallen Paladin demon (Dec 8, from the SDXL concepts tools/previews/concepts/more/paladin_fallen_*): the Guardian
# Paladin's twin, one knight's other fate. The same men's body in the very same armour (guardian_paladin.gd builds
# both, `fallen` true here), gone to ruin:
#  - the white enamel burnt black and scorched, the gold tarnished to dark bronze, thin red-hot cracks glowing through
#    the plate (finer than the Magma Golem's), the chest sun broken and smouldering;
#  - spikes grown from the pauldrons, couters and knee cops; the gold feathers pointed and ragged;
#  - the tabard dark red, torn and burnt through, its emblem a broken sun, ember edges on its holes and tatters;
#  - the helm's T-visor glowing with two red eye slits; his crown is a pair of black horns grown out of the helm
#    (fallen_paladin_head.gd), ringed, from tarnished bronze collars;
#  - torn bat wings (demon_wings.gd's mesh) with a membrane of their own: charred, holed and ragged along the trailing
#    edge, the tears' edges glowing like embers.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const GP = preload("res://scripts/tall/guardian_paladin.gd")
const FH = preload("res://scripts/tall/fallen_paladin_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const Sway = preload("res://scripts/tall/knight_cape.gd")
const NAME := "FallenPaladin"
const LABEL := "Fallen Paladin"
const ROLE := "demon"
const CROWN := "horns_fallen_paladin"
const CROWN_LABEL := "Thorns of the Paladin"
const PALETTE := GP.PALETTE_FALLEN
const CROUCH := GP.CROUCH

const WING_POS := Vector3(0.12, 1.71, -0.2)
const WING_SCALE := 0.86

static var _cache := {}


static func add(sk: Skeleton3D, slot: String, _role: String, _skin_hex: String) -> void:
	GP.add_body(sk, slot, true)


static func hull() -> PackedVector3Array:
	return GP.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return FH.crown(hull_pts, GP.material(true, false))


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := _wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_POS.x * side, WING_POS.y, WING_POS.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


static func _wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var out := []
		for code in [WING_SKIN, WING_BONE]:
			var sh := Shader.new()
			sh.code = code.replace("$NOISE", NOISE)
			var m := ShaderMaterial.new()
			m.shader = sh
			out.append(m)
		_cache["wing_mats"] = out
	return _cache["wing_mats"]


# Integer-hash noise and Voronoi cracks (never the sin hash).
const NOISE := """
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
vec3 hv(ivec3 c) {
	uint h = hu(uvec3(c));
	return vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
}
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
float n2(vec2 p) { return n3(vec3(p, 0.5)); }
// about how far to the nearest edge between Voronoi cells
float edge(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec3 c = ivec3(x, y, z);
				float d = length(vec3(c) + hv(i + c) - f);
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
			}
		}
	}
	return d2 - d1;
}
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
"""

# The membrane: charred, dark red where it is thin, holed and torn; the tears' edges smoulder.
# (demon_wings.gd's mesh: UV x along the fingers 0 at the wrist .. 1 at the edge, y panel + across; COLOR.r thin.)
const WING_SKIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
const vec3 SKIN = vec3(0.23, 0.07, 0.065);
const vec3 CHAR = vec3(0.06, 0.04, 0.04);
const vec3 VEIN = vec3(0.1, 0.02, 0.02);
const vec3 EMBER = vec3(1.0, 0.29, 0.06);
const vec3 EMBER_HOT = vec3(1.0, 0.76, 0.35);
const vec3 THROUGH = vec3(0.75, 0.1, 0.03);
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
$NOISE
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	vec2 q = vec2(pv.x * 7.0, across * 5.0 + panel * 9.0);
	// torn: the trailing edge ragged in long tatters, and a few holes burnt through the thinnest skin
	float rag = 0.8 + 0.12 * n2(vec2(across * 9.0 + panel * 4.0, panel)) + 0.08 * n2(vec2(across * 31.0 + panel * 7.0, 2.0));
	float cut = pv.x - rag;                              // > 0: torn away
	float hole = n3(vec3(q * 0.9, panel * 1.7)) * 0.75 + n3(vec3(q * 2.3, 4.0 + panel)) * 0.25;
	float bm = smoothstep(0.2, 0.55, thin) * smoothstep(0.3, 0.5, pv.x);
	float burn = (hole - (panel > 2.5 ? 0.8 : 0.73)) * 6.0 - (1.0 - bm) * 2.0;
	float gone = max(cut * 9.0, burn);
	if (gone > 0.0) {
		discard;
	}
	float rim = 1.0 - smoothstep(0.0, 0.22, -gone);        // close to a tear's edge
	// veins out along the fingers, branching, and the skin cracked and mottled
	float n = floor(2.0 + pv.x * 4.0);
	float w = across * n + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float vein = 1.0 - smoothstep(0.0, 0.08 + 0.05 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
	vein *= smoothstep(0.02, 0.15, pv.x) * smoothstep(0.0, 0.12, thin);
	float mott = n2(q * 2.6);
	// a thin ember seam where the skin meets each bone
	float seam = (1.0 - smoothstep(0.015, 0.06, thin)) * smoothstep(0.004, 0.015, thin) * step(0.08, pv.x);
	vec3 c = mix(SKIN * (0.65 + 0.45 * mott), CHAR, (1.0 - smoothstep(0.0, 0.35, thin)) * 0.7);
	c = mix(c, CHAR, smoothstep(0.55, 0.95, pv.x) * 0.45);       // scorched toward the edge
	c = mix(c, VEIN, vein * 0.6);
	c = mix(c, CHAR * 0.6, rim);                                 // charred round the tears
	float pulse = 0.75 + 0.25 * sin(TIME * 1.7 + pv.x * 6.0 + panel * 2.0);
	float hot = smoothstep(0.5, 1.0, rim) * pulse;
	ALBEDO = L(c);
	ROUGHNESS = 0.72;
	SPECULAR = 0.35;
	BACKLIGHT = L(THROUGH) * thin * (1.0 - vein * 0.7) * 0.7;
	EMISSION = L(mix(EMBER, EMBER_HOT, hot * 0.4)) * hot * 1.5 + L(EMBER) * seam * 0.9 * pulse + L(EMBER) * vein * 0.03;
}
"""

# The bones: scorched black, a thin seam of embers in their cracks; the claws (the mesh's pale ones) tarnished bronze.
const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
const vec3 BONE = vec3(0.12, 0.1, 0.1);
const vec3 BONE_DARK = vec3(0.035, 0.03, 0.03);
const vec3 BRONZE = vec3(0.55, 0.36, 0.18);
const vec3 EMBER = vec3(1.0, 0.29, 0.06);
varying vec3 lp;
varying vec4 vc;
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
$NOISE
void fragment() {
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough;
	float metal = 0.0;
	if (vc.r > 0.4) {
		c = BRONZE * (0.7 + 0.4 * n3(lp * 50.0));
		rough = 0.35;
		metal = 0.8;
	} else {
		float m = 0.6 * n3(lp * 24.0) + 0.4 * n3(lp * 80.0);
		c = mix(BONE_DARK, BONE, smoothstep(0.25, 0.8, m));
		c *= 0.7 + 1.6 * (vc.r - 0.13);
		float e = edge(lp * 16.0);
		float fw = max(fwidth(e), 1e-4);
		float cr = 1.0 - smoothstep(0.025 - fw, 0.025 + fw, e);
		cr *= step(0.72, n3(lp * 7.0));
		float pulse = 0.75 + 0.25 * sin(TIME * 1.7 + lp.x * 9.0);
		c = mix(c, EMBER * 0.3, cr);
		emit = L(EMBER) * cr * 1.6 * pulse;
		rough = 0.6;
	}
	ALBEDO = L(c);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.4;
	EMISSION = emit;
}
"""
