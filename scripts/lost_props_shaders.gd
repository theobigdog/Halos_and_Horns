# The one material of the lost things (lost_props.gd; the shapes are in lost_props_shapes.gd): a whole prop is one mesh and one draw, and the
# big umbrella that hangs in the hall wears it too (bucket "lp_thing"). What a face is made of sits in its vertex alpha (ink()), its color
# as seen in the rest. UV is in meters unless KIND says otherwise.
# No textures: cloth, knitting, zips, stickers and the glass of the marbles are drawn here, so they stay sharp from a hand's breadth away.
extends RefCounted

const W = preload("res://scripts/winter_shaders.gd")   # (its noise)

const KIND := {
	"wood": 0,       # u along the grain, v across it, u over 50 a sawn end; UV2.y its own seed
	"canopy": 1,     # umbrella cloth: UV across its panel and along it from the crown, both as parts of a rib's length; u + 10 for each pattern, v + 10 inside; UV2.y the rib's length
	"metal": 2,
	"plastic": 3,    # UV2.y how glossy
}


# A color carrying its substance.
static func ink(kind: String, c := Color.WHITE) -> Color:
	return Color(c.r, c.g, c.b, (KIND[kind] + 0.5) / 32.0)


const CODE := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
varying vec3 lp;
varying vec3 ln;
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; }

void fragment() {
	int kind = int(COLOR.a * 32.0);
	vec3 col = COLOR.rgb;
	float rough = 0.7; float spec = 0.35; float metal = 0.0;
	vec3 glow = vec3(0.0);
	if (kind == 1) {
		rough = 0.8;
		if (UV.y > 5.0) { glow = pow(col, vec3(2.2)) * 0.12; }
	} else if (kind == 2) {
		rough = 0.35; metal = 0.3; spec = 0.6;
	} else if (kind == 3) {
		rough = 0.35;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = glow;
}
"""

static var _mat: ShaderMaterial


# ---------------------------------------------------------------- as the kinds of a map ask for it

static func owns(b: String) -> bool:
	return b.begins_with("lp_")


static func material(_b := "lp_thing") -> Material:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = CODE.replace("NOISE", W.NOISE)
	return _mat


static func materials() -> Array:
	return [material()]


static func dress(mi: MeshInstance3D, _b := "lp_thing") -> void:
	mi.set_meta("clean", true)   # (no dirt over cloth and glass; snow still settles)
