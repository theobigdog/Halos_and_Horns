# What stands on the lava swamp's playing field, to climb, walk on and hide in (Ted, Dec 27: a high road made of a backbone, basalt columns
# in the lava, bone pickers' shacks, lava tubes): "building" kinds of swamp_pieces.gd, which is the way in and asks this file for them.
# Sculpted part by part (tools/swamp_field.py: its header has the steps) and put together into one mesh a structure
# (tools/swamp_field_build.py), loaded from assets/swamp/ the first time a map has one:
#   NAME_high.res, NAME_low.res   the mesh for Medium and High, and for Low, each with plainer versions the engine swaps to
#   NAME_solid.res                what you bump into (meta "shapes")
#   KIT_n.res, KIT_c.res          the pictures its parts share: which way the surface faces (the PART's own axes), alpha how open it is;
#                                 r how light, g ash lying on it, b rust or grime, a cracks and joints (they glow close to the lava)
#   KIT_close.res                 what it is like from close by, where stone won't do (OWN_GRAIN)
# NAME is the kind, with _0, _1 ... after it where a look is another shape (SHAPES). Every corner carries CUSTOM0, how its part is turned
# (a quaternion), and a colour: r its part lighter or darker, g may it glow at the lava (1 its foot too, 0.5 only its cracks;
# 0.008: wood that looks into a room), b what it is made of (0 stone, 0.5 bone, 1 wood), a how open it is where it stands. They stand with
# their y = 0 at the ground's 0, the lava at LAVA.
# Every number here is a first guess.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const AshRock = preload("res://scripts/ash_rock.gd")      # (its close-up grain: a picture of basalt)

const DIR := "res://assets/swamp/"
const LAVA := -0.55
const KINDS := {
	"basalt_hill": "Basalt columns (a hill to climb)",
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
const KIT := {"basalt_hill": "basalt", "basalt_ring": "basalt", "basalt_tall": "basalt", "basalt_road": "basalt",    # whose pictures a kind wears
		"backbone_road_west": "bone", "backbone_road_east": "bone", "backbone_road_skull": "bone", "lava_tube_w": "tube_w", "lava_tube_e": "tube_e", "lava_tube_n": "tube_n",
		"picker_shack": "wood"}
const SHAPES := {                # kinds whose looks are shapes, not colours: kind -> their names (a road: its stretches, in the order one walks them)
	"backbone_road_west": ["By the stump, with a bend", "With three steps", "Between columns", "The far end"],
	"backbone_road_east": ["From the broad end, on two posts", "The middle", "Down to the ground"],
	"backbone_road_skull": ["By the columns", "With four steps"],
	"lava_tube_w": ["As it fell in"], "lava_tube_e": ["As it fell in"], "lava_tube_n": ["As it fell in"],
	"picker_shack": ["Four ribs round the door", "Hides on the roof", "A long plank to the door"],
}
const WALK_IN := ["lava_tube_w", "lava_tube_e", "lava_tube_n", "picker_shack"]    # kinds one lives in: made to fit, so they can't be resized
const BASALT_LOOKS := ["Hot at the foot", "Gone cold", "Under ash"]
# by look: [how much the cracks and the foot glow, how much more ash lies on it]
const LOOK := [[1.0, 0.0], [0.0, 0.0], [0.6, 0.6]]
# as seen, for stone, bone and wood: the thing itself, where it is worn or freshly broken, its rust or grime, what has settled on it
const COLORS := {
	"base": [Color("#444147"), Color("#c6b189"), Color("#5d4532")],
	"worn": [Color("#8f8782"), Color("#e2d3b0"), Color("#8a7258")],
	"rust": [Color("#5c3527"), Color("#6b5234"), Color("#2c211a")],
	"ash": [Color("#8f8984"), Color("#a19a90"), Color("#837c76")],
}
# how the close-up grain is laid on, in each part's own axes (times a metre): stone and bone the same all round (a bone's own fibres run
# another way in each part, and its picture has them), wood in fibres along its length (z: boards are sculpted lying that way)
const GRAIN := [Vector3(1.7, 1.7, 1.7), Vector3(2.1, 2.1, 2.1), Vector3(1.4, 1.4, 0.05)]
const OWN_GRAIN := ["bone", "wood"]      # kits with a close-up picture of their own (KIT_close.res), not the stone's
const EMBER := Color("#ff6a2c")
const EMBER_GLOW := 2.4
const LAVA_LIGHT := 1.0         # the lava's own light on what stands in it

static var _res := {}
static var _mats := {}
static var _shaders := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(kind: String) -> Array:
	return SHAPES[kind] if SHAPES.has(kind) else BASALT_LOOKS


static func _load(name: String) -> Resource:
	if not _res.has(name):
		_res[name] = load(DIR + name + ".res")
	return _res[name]


static func texture(name: String) -> Texture2D:
	var key := name + "_tex"
	if not _res.has(key):
		_res[key] = ImageTexture.create_from_image(_load(name) as Image)
	return _res[key]


static func _name(kind: String, look: int) -> String:
	return "%s_%d" % [kind, clampi(look, 0, SHAPES[kind].size() - 1)] if SHAPES.has(kind) and SHAPES[kind].size() > 1 else kind


static func mesh(kind: String, low := false, look := 0) -> ArrayMesh:
	return _load(_name(kind, look) + ("_low" if low else "_high"))


static func solids(kind: String, look := 0) -> Array:
	return _load(_name(kind, look) + "_solid").get_meta("shapes")


# (the biggest of its looks, where they are shapes: whoever asks knows no look)
static func size(kind: String) -> Vector3:
	var s := Vector3.ZERO
	for look in (SHAPES[kind].size() if SHAPES.has(kind) else 1):
		var b := mesh(kind, true, look).get_aabb()
		s = s.max(Vector3(maxf(b.end.x, -b.position.x) * 2.0, b.end.y, maxf(b.end.z, -b.position.z) * 2.0))
	return s


static func material(kind: String, look: int, low: bool) -> ShaderMaterial:
	var l := 0 if SHAPES.has(kind) else clampi(look, 0, LOOK.size() - 1)
	var key := "%s%d%s" % [KIT[kind], l, low]
	if not _mats.has(key):
		var m := _plain(low)
		m.set_shader_parameter("faces", texture(KIT[kind] + "_n"))
		m.set_shader_parameter("marks", texture(KIT[kind] + "_c"))
		if KIT[kind] in OWN_GRAIN:
			m.set_shader_parameter("grain", texture(KIT[kind] + "_close"))
		m.set_shader_parameter("ember_glow", EMBER_GLOW * LOOK[l][0])
		m.set_shader_parameter("dust", LOOK[l][1])
		_mats[key] = m
	return _mats[key]


static func _plain(low: bool) -> ShaderMaterial:
	if not _shaders.has(low):
		_shaders[low] = load("res://scripts/shader_ahead.gd").of(CODE.replace("#define CLOSE_UP", "" if low else "#define CLOSE_UP"))
	var m := ShaderMaterial.new()
	m.shader = _shaders[low]
	m.set_shader_parameter("grain", AshRock.texture("grain"))
	for n: String in COLORS:
		m.set_shader_parameter(n, PackedColorArray(COLORS[n]))
	m.set_shader_parameter("lay", PackedVector3Array(GRAIN))
	m.set_shader_parameter("ember", EMBER)
	m.set_shader_parameter("lava", LAVA)
	m.set_shader_parameter("lava_light", LAVA_LIGHT)
	return m


# (for fx_warmup.gd, by way of swamp_pieces.gd: drawn once ahead of time. Without the kits' own pictures, megabytes nobody may need)
static func materials() -> Array:
	return [_plain(Graphics.quality <= 0)]


# One shader for all of it: everything that differs from part to part comes with the corners, so a structure is one mesh in one go.
# (Drawn from both sides: here and there a thin edge is thinner than its thinned-out mesh can hold.)
const CODE := """
shader_type spatial;
render_mode cull_disabled;
#define CLOSE_UP
uniform sampler2D faces : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 base[3] : source_color;
uniform vec3 worn[3] : source_color;
uniform vec3 rust[3] : source_color;
uniform vec3 ash[3] : source_color;
uniform vec3 lay[3];
uniform vec3 ember : source_color;
uniform float ember_glow = 0.0;
uniform float dust = 0.0;
uniform float lava = -0.55;
uniform float lava_light = 0.0;
global uniform float snow_cover;
varying vec3 op;                 // where on the structure (m)
varying vec3 gp;                 // where on the grain: in the part's own axes
varying float free;              // how open it is, among the other parts
varying flat vec4 turn;
varying vec3 part;               // lighter or darker, may it glow, what it is made of (the same all over a part, but for how a tube glows)

vec3 turned(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

#ifdef CLOSE_UP
// one look at the grain. The gaps between the stones in that picture are taken out: close together they look like brickwork
vec3 bit(vec2 p, vec2 dx, vec2 dy, mat2 r) {
	vec3 t = textureGrad(grain, r * p, r * dx, r * dy).rgb - 0.5;
	return vec3((t.xy * r) * smoothstep(-0.34, -0.12, t.b), max(t.b, -0.13));
}
#endif

void vertex() {
	op = VERTEX;
	turn = normalize(CUSTOM0);
	part = COLOR.rgb;
	free = COLOR.a;
	gp = turned(vec4(-turn.xyz, turn.w), VERTEX) * lay[int(part.z * 2.0 + 0.5)];
}

void fragment() {
	int of = int(part.z * 2.0 + 0.5);
	bool under = UV.x < -0.5;       // (what lay flat on the ground as it was sculpted has no picture)
	vec4 f = texture(faces, UV);
	vec4 k = texture(marks, UV);
	vec3 n = under ? vec3(0.0, -1.0, 0.0) : normalize(f.xyz * 2.0 - 1.0);
	float open = (under ? 0.6 : f.a) * clamp(free, 0.0, 1.0);
	if (under) {
		k = vec4(0.35, 0.0, 0.4, 0.0);
	}
	float light = k.r;
#ifdef CLOSE_UP
	// the grain of it, from close by: laid on from three sides
	vec3 dx = dFdx(gp);
	vec3 dy = dFdy(gp);
	float near = 1.0 - smoothstep(3.0, 11.0, -VERTEX.z);
	if (near > 0.0) {
		vec3 w = pow(abs(n), vec3(5.0));
		w /= w.x + w.y + w.z;
		vec3 q = gp;
		vec3 drawn = lay[of] / lay[of].x;       // (drawn out along the board, it slopes that much less that way)
		mat2 r = mat2(1.0);
		vec3 a = bit(q.zy, dx.zy, dy.zy, r);
		vec3 b = bit(q.xz + 0.37, dx.xz, dy.xz, r);
		vec3 c = bit(q.xy + 0.71, dx.xy, dy.xy, r);
		n = normalize(n + (vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z) * drawn * 1.1 * near);
		float g = (a.b * w.x + b.b * w.y + c.b * w.z) * near;
		// (and finer still from a step or two away, where the picture itself goes soft)
		float touch = 1.0 - smoothstep(1.2, 4.5, -VERTEX.z);
		if (touch > 0.0) {
			q *= 3.7;
			dx *= 3.7;
			dy *= 3.7;
			if (of < 2) {
				r = mat2(vec2(0.77, 0.638), vec2(-0.638, 0.77));       // (stone and bone have no direction here: askew to the first)
			}
			a = bit(q.zy, dx.zy, dy.zy, r);
			b = bit(q.xz + 0.37, dx.xz, dy.xz, r);
			c = bit(q.xy + 0.71, dx.xy, dy.xy, r);
			n = normalize(n + (vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z) * drawn * 0.9 * touch);
			g += (a.b * w.x + b.b * w.y + c.b * w.z) * (of == 2 ? 1.9 : 0.85) * touch;
		}
		light += g * 0.55;
		// (the edges of what lies on it follow the grain, instead of blurring)
		k.gb = clamp(k.gb + g * (0.25 + 5.0 * k.gb * (1.0 - k.gb)), vec2(0.0), vec2(1.0));
		light += g * 1.8 * light * (1.0 - min(light, 1.0));
	}
#endif
	vec3 up3 = (MODEL_MATRIX * vec4(turned(turn, n), 0.0)).xyz;
	float up = up3.y / max(length(up3), 0.001);
	vec3 c = mix(base[of], rust[of], k.b * 0.75);
	c = mix(c, worn[of], smoothstep(0.62, 1.05, light) * 0.75);
	k.g = clamp(k.g + dust * smoothstep(0.35, 0.8, up + (light - 0.45) * 0.6), 0.0, 1.0);
	c = mix(c, ash[of], k.g * 0.85);
	c *= clamp(0.35 + 1.35 * light, 0.08, 2.0) * mix(0.76, 1.24, part.x);
	c *= 0.45 + 0.55 * smoothstep(0.0, 0.75, open);
	// (what stands in the lava and could burn is sooty a good way up, unevenly)
	float high = max(op.y - lava, 0.0);
	float soot = min(part.y * 2.0, 1.0) * min(float(of), 1.0) * (1.0 - smoothstep(0.25, 1.7, high + (light - 0.45) * 1.1));
	c = mix(c, vec3(0.040, 0.030, 0.025) * (0.5 + light), soot * 0.88);
	float sn = smoothstep(0.45, 0.8, up + (light - 0.45) * 0.5 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0) * smoothstep(0.2, 0.5, open);
	c = mix(c, vec3(0.85, 0.88, 0.95), sn);
	ALBEDO = c;
	AO = open;
	NORMAL = normalize((VIEW_MATRIX * vec4(up3, 0.0)).xyz);
	// (wood that looks into a room, marked by the building tool: whether the sun gets there is asked a hand's breadth farther in, or it
	// shines through where boards two fingers thick meet. The outer boards' sides: only for one who stands in the room)
	vec3 eye = abs(op - VERTEX * mat3(VIEW_MATRIX * MODEL_MATRIX));
	if (of == 2 && part.y > 0.004 && (part.y < 0.0098 || part.y < 0.0137 && max(eye.x, eye.z) < 1.9)) {
		vec3 way = vec3(op.x * -0.7, mix(0.15, -1.0, smoothstep(1.0, 3.6, op.y)), op.z * -0.6);
		LIGHT_VERTEX = VERTEX + (VIEW_MATRIX * MODEL_MATRIX * vec4(way / max(length(way), 1.0) * 0.16, 0.0)).xyz;
	}
	ROUGHNESS = 0.92 - 0.16 * smoothstep(0.5, 0.9, light) * (1.0 - k.g);
	SPECULAR = 0.28;
	// what the lava does to it: its light from below, the cracks and joints glowing through close over it, its foot red hot
	float hot = k.a * k.a * (3.0 - 2.0 * k.a) * min(part.y * 2.0, 1.0) * (1.0 - smoothstep(0.05, 0.45, high));
	float foot = (1.0 - smoothstep(0.0, 0.16, high + (light - 0.4) * 0.12)) * smoothstep(0.6, 1.0, part.y);
	hot = max(hot, foot * 0.48);
	float breath = 0.88 + 0.12 * sin(TIME * 0.7 + op.y * 1.3 + op.x * 0.7);
	EMISSION = mix(ember * vec3(0.55, 0.16, 0.08), mix(ember, vec3(1.0, 0.62, 0.2), smoothstep(0.75, 1.0, hot)), smoothstep(0.15, 0.7, hot)) * hot * ember_glow * breath;
	EMISSION += c * vec3(1.0, 0.30, 0.07) * lava_light * exp(-high * 0.9) * clamp(0.62 - 0.5 * up, 0.0, 1.0) * (0.35 + 0.65 * f.a) * step(0.005, part.y);
}
"""
