# The armoury (Ted, Nov 29: the weapon rack's "wooden parts look super flimsy, and the 'metal' parts don't look
# like they'd be able to cut butter... a better polished shine", "a few swords, a couple axes, maybe a longbow,
# a spear, a lance, a poleaxe, really anything you can think of", "larger silverware that could potentially be
# props", "a robust suite of firework rocket props", a target with "finer details" and a catapult shot that
# isn't "a gigantic spiked sphere").
#
# Second pass (Ted, later the same day): the rockets "are a bit low res... continuing a unique look for each",
# "one 'special' firework prop that has sparkles"; the metal "has little texture, and many of the handles,
# especially for the swords, could use a little more fine detail"; "a 3-headed flail"; the pitchfork "a little
# more 'wicked'"; "should we have an angel weapon too?"; the knight's shield's emblem "something holy".
#
# Built with the kitchen's kit (kitchen_parts.gd), like the dungeon set: every thing is a g_...(k, xf, ...)
# function writing into buckets of one material each through a transform, so the armed rack is a rack with
# the same weapons leant in it. Weapons are made standing (butt at the origin, point up, the flat of a blade
# facing +z) and laid down for a prop by LAY.
#
#   TYPES     the new props (prop_library.gd merges them in): weapon_*, cutlery_*, rocket_*
#   BUILDERS  the KayKit models this file replaces (refined_models.gd sends them here)
#   ROCKETS   what each rocket's burst looks like (main.gd's "firework" effect)
#
# Materials with their own shader (all cached, none with per-instance values):
#   polish / iron / gold   METAL_SHADER. A vertex colour's ALPHA says how the steel was finished: 1 polished,
#                          F_GROUND a ground blade (UV = metres along it, metres in from the cutting edge: grinding
#                          lines, a bright honed edge, nicks, patina away from the edge), F_HAMMER hammered,
#                          F_SCALE black forge scale, and from there down to F_EMBER a red glow comes up.
#   haft                   WOOD_SHADER: grain running along UV.x (the kit's own wood runs up the MODEL, which is
#                          across a weapon lying down).
#   paper:<rocket>         PAPER_SHADER: a rocket's printed wrapper (UV = round it 0..1, metres up it), one
#                          material a rocket.
#   aura, holy             an angel weapon's glow (a flat additive sheet in the blade's plane; emissive gilding).
# Because blades and hafts carry UVs, everything here is built through _begin / _into (which carry them), never
# P.begin / P.into.
extends RefCounted

const FW = preload("res://scripts/fine_ware.gd")
const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const STEEL := Color(0.86, 0.88, 0.92)
const STEEL_D := Color(0.62, 0.64, 0.69)
const IRON := Color(0.3, 0.31, 0.33)
const IRON_D := Color(0.17, 0.17, 0.19)
const BRASS := Color(0.95, 0.74, 0.24)
const OAK := Color(0.47, 0.31, 0.18)
const OAK_D := Color(0.34, 0.22, 0.13)
const ASH := Color(0.74, 0.6, 0.42)
const DARKWOOD := Color(0.26, 0.16, 0.1)
const LEATHER := Color(0.3, 0.18, 0.1)
const SILVER := Color(0.92, 0.92, 0.94)
const STRAW := Color(0.86, 0.72, 0.4)
const THREAD := Color(0.82, 0.74, 0.56)
const Z := Vector3(0.0, 0.0, 1.0)

# How a piece of metal was finished (the alpha of its vertex colour: METAL_SHADER).
const F_GROUND := 0.85
const F_HAMMER := 0.7
const F_SCALE := 0.25
const F_EMBER := 0.1

# Stood-up things laid down: their length (y) along x, their flat (z) facing up.
const LAY := Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3.ZERO)

# label, shape ("box" / "cylinder"), size as built (x, y, z; measured by tests/test_armoury.gd, which fails if a
# model outgrows its line here), palette section. Health, speed and weight come from the size, as a model
# prop's do.
const SPECS := {
	"weapon_sword": ["Arming sword", "box", Vector3(1, 0.08, 0.21), "Weapons"],
	"weapon_longsword": ["Longsword", "box", Vector3(1.3, 0.08, 0.25), "Weapons"],
	"weapon_greatsword": ["Greatsword", "box", Vector3(1.65, 0.08, 0.42), "Weapons"],
	"weapon_scimitar": ["Scimitar", "box", Vector3(0.93, 0.08, 0.24), "Weapons"],
	"weapon_dagger": ["Dagger", "box", Vector3(0.45, 0.08, 0.12), "Weapons"],
	"weapon_axe": ["Battle axe", "box", Vector3(1.21, 0.08, 0.4), "Weapons"],
	"weapon_hatchet": ["Hatchet", "box", Vector3(0.6, 0.08, 0.21), "Weapons"],
	"weapon_warhammer": ["War hammer", "box", Vector3(1, 0.08, 0.29), "Weapons"],
	"weapon_mace": ["Flanged mace", "box", Vector3(0.77, 0.17, 0.16), "Weapons"],
	"weapon_morningstar": ["Morning star", "box", Vector3(0.83, 0.24, 0.24), "Weapons"],
	"weapon_flail": ["Flail", "box", Vector3(1.04, 0.22, 0.22), "Weapons"],
	"weapon_flail_triple": ["Three-headed flail", "box", Vector3(1.07, 0.17, 0.6), "Weapons"],
	"weapon_club": ["Spiked club", "box", Vector3(0.85, 0.19, 0.18), "Weapons"],
	"weapon_spear": ["Spear", "box", Vector3(2.05, 0.08, 0.07), "Weapons"],
	"weapon_lance": ["Jousting lance", "box", Vector3(3.15, 0.32, 0.32), "Weapons"],
	"weapon_poleaxe": ["Poleaxe", "box", Vector3(1.9, 0.12, 0.3), "Weapons"],
	"weapon_halberd": ["Halberd", "box", Vector3(2.15, 0.08, 0.42), "Weapons"],
	"weapon_pitchfork": ["Demon's pitchfork", "box", Vector3(1.75, 0.08, 0.39), "Weapons"],
	"weapon_demon_blade": ["Devil's blade", "box", Vector3(1.02, 0.08, 0.31), "Weapons"],
	"weapon_angel_sword": ["Seraph's sword", "box", Vector3(1.33, 0.08, 0.39), "Weapons"],
	"weapon_angel_spear": ["Seraph's spear", "box", Vector3(2.14, 0.12, 0.31), "Weapons"],
	"weapon_scythe": ["Scythe", "box", Vector3(1.68, 0.08, 0.79), "Weapons"],
	"weapon_longbow": ["Longbow", "box", Vector3(1.81, 0.08, 0.26), "Weapons"],
	"weapon_crossbow": ["Crossbow", "box", Vector3(0.85, 0.15, 0.93), "Weapons"],
	"weapon_quiver": ["Quiver of arrows", "cylinder", Vector3(0.45, 0.88, 0.45), "Weapons"],
	"weapon_shield_round": ["Round shield", "cylinder", Vector3(0.84, 0.15, 0.84), "Weapons"],
	"weapon_shield_heater": ["Knight's shield", "box", Vector3(0.66, 0.08, 0.86), "Weapons"],
	"cutlery_fork": ["Giant fork", "box", Vector3(1, 0.08, 0.14), "Kitchen"],
	"cutlery_spoon": ["Giant spoon", "box", Vector3(1, 0.08, 0.2), "Kitchen"],
	"cutlery_knife": ["Giant table knife", "box", Vector3(1.08, 0.08, 0.09), "Kitchen"],
	"cutlery_ladle": ["Giant ladle", "box", Vector3(1.01, 0.47, 0.35), "Kitchen"],
	"cutlery_spatula": ["Giant cake server", "box", Vector3(1, 0.08, 0.26), "Kitchen"],
	"rocket_classic": ["Rocket: classic red", "cylinder", Vector3(0.35, 0.96, 0.35), "Explosives"],
	"rocket_star": ["Rocket: star spangler", "cylinder", Vector3(0.38, 1.04, 0.38), "Explosives"],
	"rocket_willow": ["Rocket: golden willow", "cylinder", Vector3(0.35, 1.13, 0.35), "Explosives"],
	"rocket_crackle": ["Rocket: crackler", "cylinder", Vector3(0.35, 0.7, 0.35), "Explosives"],
	"rocket_ring": ["Rocket: ringed planet", "cylinder", Vector3(0.39, 0.91, 0.39), "Explosives"],
	"rocket_heart": ["Rocket: love heart", "cylinder", Vector3(0.38, 0.85, 0.38), "Explosives"],
	"rocket_halo": ["Rocket: halo", "cylinder", Vector3(0.38, 1.04, 0.38), "Explosives"],
	"rocket_horns": ["Rocket: horns", "cylinder", Vector3(0.42, 0.96, 0.42), "Explosives"],
	"rocket_palm": ["Rocket: palm tree", "cylinder", Vector3(0.39, 0.96, 0.39), "Explosives"],
	"rocket_spiral": ["Rocket: pinwheel", "cylinder", Vector3(0.4, 1.13, 0.4), "Explosives"],
	"rocket_big": ["Rocket: grand finale", "cylinder", Vector3(0.64, 1.72, 0.64), "Explosives"],
	"rocket_small": ["Rocket: little banger", "cylinder", Vector3(0.19, 0.5, 0.19), "Explosives"],
	"rocket_sparkler": ["Rocket: the showstopper", "cylinder", Vector3(0.54, 1.49, 0.54), "Explosives"],
}

# A rocket's burst (map_fx.gd `burst`): its pattern (a place in MapFx.PATTERNS), colours, size, how many
# breaks one after another. Looks only. No two share a pattern (tests/test_armoury.gd).
const ROCKETS := {
	"rocket_classic": {"pattern": 0, "colors": ["#ff3b30", "#ffd24a"], "big": 1.0},
	"rocket_star": {"pattern": 9, "colors": ["#4a8dff", "#ffffff"], "big": 1.1},
	"rocket_willow": {"pattern": 3, "colors": ["#ffc64a", "#ff9d2e", "#fff3c4"], "big": 1.2},
	"rocket_crackle": {"pattern": 4, "colors": ["#fff3c4", "#ffc64a"], "big": 1.0},
	"rocket_ring": {"pattern": 6, "colors": ["#b04dff", "#3fe0ff"], "big": 1.0},
	"rocket_heart": {"pattern": 2, "colors": ["#ff3d7a", "#ffb3cf"], "big": 1.1},
	"rocket_halo": {"pattern": 7, "colors": ["#ffd75e", "#ffffff", "#ffffff"], "big": 1.1},
	"rocket_horns": {"pattern": 8, "colors": ["#ff2a12", "#ff9a3c"], "big": 1.1},
	"rocket_palm": {"pattern": 5, "colors": ["#ff8a1e", "#2ee6b0"], "big": 1.1},
	"rocket_spiral": {"pattern": 11, "colors": ["#3fe0ff", "#ff4fd8"], "big": 1.1},
	"rocket_big": {"pattern": 10, "colors": ["#ff3b30", "#ffffff", "#4a8dff"], "big": 1.7, "breaks": 3},
	"rocket_small": {"pattern": 1, "colors": ["#9dff2e", "#ffffff"], "big": 0.55},
	"rocket_sparkler": {"pattern": 12, "colors": ["#ffd75e", "#fff6d8", "#c79bff"], "big": 1.5, "breaks": 2},
}

const BUILDERS := {
	"medieval/weaponrack": "_model",
	"medieval/target": "_model",
	"medieval/projectile_catapult": "_model",
}

static var _types := {}
static var _mats := {}


static func types() -> Dictionary:
	if _types.is_empty():
		for name: String in SPECS:
			var e: Array = SPECS[name]
			var s: Vector3 = e[2]
			var k := pow(maxf(s.x * s.y * s.z, 0.001), 1.0 / 3.0)
			var d := {"shape": e[1], "label": e[0], "cat": e[3],
					"hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
					"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1),
					"mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
			if e[1] == "box":
				d["size"] = s
			else:
				d["radius"] = s.x * 0.5
				d["height"] = s.y
			_types[name] = d
	return _types


static func has(type_name: String) -> bool:
	return SPECS.has(type_name)


static func is_rocket(type_name: String) -> bool:
	return ROCKETS.has(type_name)


static func make(type_name: String) -> Node3D:
	var root := Node3D.new()
	fill(root, type_name)
	return root


static func _model(root: Node3D, id: String) -> void:
	fill(root, id)


# ---------------------------------------------------------------- materials

# Lattice noise for all three (a whole-number hash: the sin one breaks along cell edges, CLAUDE.md).
const NOISE := """
float hv(vec2 p) {
	ivec2 i = ivec2(floor(p));
	uint n = uint(i.x) * 1597334673u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 65535u) / 65535.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + vec2(1.0, 0.0)), f.x), mix(hv(i + vec2(0.0, 1.0)), hv(i + vec2(1.0, 1.0)), f.x), f.y);
}
// how much of a pattern `freq` to the metre still shows (none once it is finer than a pixel: it would only shimmer)
float seen(float w, float freq) { return 1.0 - smoothstep(0.3, 0.85, w * freq); }
"""

# Steel, iron and gilding. Colours are written as seen and turned to linear at the end.
const METAL_SHADER := """
shader_type spatial;
uniform float rough = 0.22;
uniform float metal = 0.8;
varying vec3 mp;
varying vec3 mn;
NOISE
// A hammered face: 0 in the middle of each dint, 1 on the ridges between them.
float dints(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = g + vec2(hv(i + g), hv(i + g + 37.0)) * 0.8 + 0.1 - f;
			float d = dot(o, o);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return smoothstep(0.0, 0.5, sqrt(d2) - sqrt(d1)) * -1.0 + 1.0;
}
void vertex() {
	mp = VERTEX;
	mn = NORMAL;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float fin = COLOR.a;
	float r = rough;
	float m = metal;
	vec3 an = abs(normalize(mn));
	vec2 q = (an.z > an.x && an.z > an.y) ? mp.xy : (an.y > an.x ? mp.xz : mp.yz);
	float qw = max(fwidth(q.x), fwidth(q.y));
	float h = 0.0;
	float hk = 0.0;
	vec3 emit = vec3(0.0);
	if (fin > 0.925) {
		// polished: the faint drag of the last stone, and a broad unevenness
		float g = vn(q * 330.0) * seen(qw, 330.0);
		col *= 0.95 + 0.07 * g + 0.07 * (vn(q * 42.0) - 0.5);
		r += 0.1 * (g - 0.3) + 0.08 * (vn(q * 42.0 + 9.0) - 0.5);
	} else if (fin > 0.775) {
		// ground: lines running the length of the blade, finer ones showing as you come closer
		float al = UV.x;
		float off = UV.y;
		float ow = fwidth(off);
		float g = (vn(vec2(al * 40.0, off * 1600.0)) - 0.5) * seen(ow, 1600.0)
				+ (vn(vec2(al * 14.0 + 7.0, off * 420.0)) - 0.5) * seen(ow, 420.0)
				+ (vn(vec2(al * 5.0 + 3.0, off * 120.0)) - 0.5) * 0.9 * seen(ow, 120.0);
		col *= 1.0 + 0.22 * g;
		r += 0.18 * g + 0.03;
		// what the stone never reached: grey patina in blotches away from the edge
		float pat = smoothstep(0.5, 0.85, vn(vec2(al * 26.0, off * 70.0) + 3.0)) * smoothstep(0.008, 0.022, off);
		col = mix(col, col * vec3(0.7, 0.68, 0.64), pat * 0.55);
		r += pat * 0.22;
		// the honed edge, bright, with the odd nick in it
		float hone = 1.0 - smoothstep(0.0015, 0.0042, off);
		col = mix(col, vec3(0.97, 0.98, 1.0), hone * 0.72);
		r = mix(r, 0.1, hone);
		float cell = floor(al * 150.0);
		float tri = 1.0 - abs(fract(al * 150.0) - 0.5) * 2.0;
		float nick = step(0.9, hv(vec2(cell, 3.0))) * step(off, 0.0022 * tri * (0.4 + 0.6 * hv(vec2(cell, 9.0)))) * seen(ow, 400.0);
		col = mix(col, vec3(0.32, 0.33, 0.36), nick);
		r = mix(r, 0.6, nick);
	} else if (fin > 0.625) {
		// hammered: shallow dints, forge scale left in some of them
		h = dints(q * 120.0);
		float show = seen(qw, 120.0);
		hk = 0.0006 * show;
		col *= mix(1.0, mix(0.88, 1.06, h), show) * (0.94 + 0.12 * vn(q * 300.0) * seen(qw, 300.0));
		float sc = smoothstep(0.6, 0.9, vn(q * 30.0 + 11.0));
		col = mix(col, col * vec3(0.62, 0.6, 0.58), sc * 0.3);
		r += 0.08 + 0.2 * sc + 0.12 * (1.0 - h) * show;
	} else {
		// black from the forge, and (as the number falls) glowing in its cracks
		float e = 1.0 - smoothstep(0.1, 0.25, fin);
		h = vn(q * 140.0) * 0.6 + vn(q * 330.0 + 2.0) * 0.4;
		hk = 0.0006 * seen(qw, 140.0);
		col *= mix(0.72, 1.12, h);
		r = 0.7;
		m = 0.35;
		float flick = 0.78 + 0.22 * sin(TIME * 2.3 + mp.x * 31.0 + mp.y * 17.0) * sin(TIME * 1.1 + mp.z * 23.0);
		emit = vec3(1.0, 0.3, 0.07) * e * flick;
	}
	if (hk > 0.0) {
		float hm = h * hk;
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(hm) * r1 + dFdy(hm) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(r, 0.06, 1.0);
	METALLIC = m;
	EMISSION = pow(emit, vec3(2.2)) * 2.4;
}
"""

# A haft: UV.x metres along it, UV.y once round it.
const WOOD_SHADER := """
shader_type spatial;
NOISE
// (the same, coming round to itself after `per` cells of y)
float pn(vec2 p, float per) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float y0 = mod(i.y, per);
	float y1 = mod(i.y + 1.0, per);
	return mix(mix(hv(vec2(i.x, y0)), hv(vec2(i.x + 1.0, y0)), f.x), mix(hv(vec2(i.x, y1)), hv(vec2(i.x + 1.0, y1)), f.x), f.y);
}

void fragment() {
	vec3 col = COLOR.rgb;
	float al = UV.x;
	float ar = UV.y;
	float aw = fwidth(ar);
	float fibre = (pn(vec2(al * 9.0, ar * 90.0), 90.0) - 0.5) * seen(aw, 90.0);
	float figure = pn(vec2(al * 2.4 + 3.0, ar * 12.0), 12.0);
	// the year rings, cut through at a slant: long dark lines that wander
	float line = abs(fract(figure * 4.0 + al * 0.9) - 0.5) * 2.0;
	float late = 1.0 - smoothstep(0.0, 0.42, line);
	float pore = step(0.8, pn(vec2(al * 60.0, ar * 150.0), 150.0)) * seen(aw, 150.0);
	col *= 1.0 + 0.2 * fibre;
	col = mix(col, col * vec3(0.66, 0.62, 0.58), late * 0.75);
	col *= 1.0 - 0.14 * pore;
	col *= 0.92 + 0.16 * figure;
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.6 + 0.2 * fibre + 0.12 * late;
}
"""

# A rocket's wrapper. pat: 0 barber spiral, 1 bands, 2 harlequin, 3 zigzag, 4 flames, 5 stars, 6 hearts,
# 7 planets, 8 weeping willow, 9 clouds and rays, 10 three-colour swirl, 11 stars and stripes, 12 quilted foil.
const PAPER_SHADER := """
shader_type spatial;
uniform int pat = 0;
uniform vec3 col_a = vec3(0.8, 0.1, 0.08);
uniform vec3 col_b = vec3(0.95, 0.94, 0.9);
uniform vec3 col_c = vec3(0.96, 0.76, 0.2);
uniform float circ = 0.53;      // metres round the tube
uniform float tall = 0.55;      // and up it
uniform float stripes = 4.0;    // how many times a pattern goes round (a whole number)
uniform float pitch = 0.14;     // and how tall one repeat is
uniform float label = 1.0;      // a printed label's size (0: none)
uniform float border = 1.0;
uniform float foil = 0.0;
NOISE
float band(float s, float duty) {
	float f = fract(s);
	float w = fwidth(s) * 0.8 + 0.0001;
	return smoothstep(0.0, w, f) * (1.0 - smoothstep(duty, duty + w, f));
}
float ink(float d) {   // 1 inside a shape whose edge is d = 0
	return 1.0 - smoothstep(-0.0004, 0.0004 + fwidth(d), d);
}
float star(vec2 p, float r) {
	vec2 k1 = vec2(0.809016994, -0.587785252);
	vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = 0.45 * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}
float heart(vec2 p) {   // one unit tall, its point at the origin
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		return length(p - vec2(0.25, 0.75)) - 0.35355;
	}
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}
// Where p is in a brick-laid grid of cells about `cell` across that closes round the tube.
vec2 cellp(vec2 p, float cell, out vec2 id) {
	float nx = max(3.0, floor(circ / cell + 0.5));
	vec2 sz = vec2(circ / nx, cell);
	float row = floor(p.y / sz.y);
	float x = p.x + mod(row, 2.0) * sz.x * 0.5;
	float c = floor(x / sz.x);
	id = vec2(mod(c, nx), row);
	return vec2(x - (c + 0.5) * sz.x, p.y - (row + 0.5) * sz.y);
}
vec2 turn(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }

void fragment() {
	vec2 p = vec2(UV.x * circ, UV.y);
	float u = UV.x;
	float v = UV.y / tall;
	vec3 col = col_a;
	float shine = 0.0;
	vec2 id = vec2(0.0);
	if (pat == 0) {
		col = mix(col_a, col_b, band(u * stripes + p.y / pitch, 0.5));
		col = mix(col, col_c, band(u * stripes + p.y / pitch + 0.03, 0.06));
	} else if (pat == 1) {
		col = mix(col_a, col_b, band(p.y / pitch, 0.5));
		col = mix(col, col_c, band(p.y / pitch * 2.0 + 0.04, 0.08));
	} else if (pat == 2) {
		float s = u * stripes;
		float t = p.y / pitch;
		float d = abs(fract(s) - 0.5) + abs(fract(t) - 0.5);
		col = mix(col_a, col_b, smoothstep(-1.0, 1.0, (0.5 - d) / (fwidth(s) + fwidth(t) + 0.0001)));
		vec2 dq = vec2((fract(s + 0.5) - 0.5) * circ / stripes, (fract(t) - 0.5) * pitch);
		col = mix(col, col_c, ink(length(dq) - 0.007));
	} else if (pat == 3) {
		float s = p.y / pitch + abs(fract(u * stripes) - 0.5) * 1.5;
		col = mix(col_a, col_b, band(s, 0.5));
		col = mix(col, col_c, band(s + 0.04, 0.08));
		col = mix(col, col_c, band(s + 0.54, 0.08));
	} else if (pat == 4) {
		float uu = u + 0.012 * sin(v * 11.0);
		float f = pow(abs(sin(uu * 3.14159265 * stripes)), 0.55);
		float lick = 0.2 + 0.5 * f + 0.05 * sin(uu * 6.2831853 * stripes * 3.0 + 1.0);
		col = mix(col_a, col_b, ink(v - lick));
		col = mix(col, col_c, ink(v - lick * 0.58 + 0.03));
		col = mix(col, vec3(1.0, 0.97, 0.8), ink(v - lick * 0.25 + 0.03));
	} else if (pat == 5) {
		col = mix(col_b, col_a, smoothstep(0.0, 1.0, v));
		vec2 q = cellp(p, 0.078, id);
		float h1 = hv(id + 3.0);
		q -= (vec2(hv(id + 7.0), hv(id + 11.0)) - 0.5) * 0.02;
		col = mix(col, col_c, ink(star(turn(q, h1 * 6.28), 0.014 + 0.012 * h1)));
		vec2 q2 = cellp(p + vec2(0.021, 0.037), 0.026, id);
		col = mix(col, col_c, ink(length(q2) - 0.0022 * step(0.6, hv(id + 5.0))) * 0.8);
	} else if (pat == 6) {
		vec2 q = cellp(p, 0.082, id);
		float h1 = hv(id + 3.0);
		float sz = 0.034 + 0.016 * h1;
		float d = heart(turn(q, (h1 - 0.5) * 0.7) / sz + vec2(0.0, 0.5)) * sz;
		col = mix(col, mix(col_c, col_b, step(0.62, hv(id + 9.0))), ink(d));
		col = mix(col, col_b, ink(abs(d - 0.006) - 0.0012) * 0.8);
	} else if (pat == 7) {
		col = mix(col_a * 0.6, col_a, v);
		vec2 q2 = cellp(p + vec2(0.013, 0.021), 0.024, id);
		col = mix(col, vec3(1.0), ink(length(q2) - 0.0026 * step(0.5, hv(id + 5.0))));
		vec2 q = cellp(p, 0.125, id);
		float h1 = hv(id + 3.0);
		float pr = 0.02 + 0.008 * h1;
		vec2 qr = turn(q, 0.45 + h1);
		float disc = ink(length(q) - pr);
		float ring = ink(abs(length(qr * vec2(1.0, 3.4)) - pr * 1.75) - pr * 0.22);
		vec3 globe = mix(col_b, col_c, band(turn(q, 0.3).y / pr * 1.2 + h1, 0.4) * 0.5);
		col = mix(col, col_c, ring * (1.0 - disc));
		col = mix(col, globe, disc);
		col = mix(col, col_c, ring * disc * step(qr.y, 0.0));
	} else if (pat == 8) {
		col = mix(col_a * 0.75, col_a, v);
		float s = u * stripes * 3.0;
		float n = floor(s);
		float xl = (fract(s) - 0.5) * circ / (stripes * 3.0);
		float len = 0.3 + 0.62 * hv(vec2(n, 2.0));
		float vv = (1.0 - v) / len;
		float wd = 0.0042 * (1.0 - 0.55 * vv);
		float x2 = xl + 0.005 * sin(vv * 6.0 + n);
		col = mix(col, col_b, ink(abs(x2) - wd) * step(vv, 1.0));
		col = mix(col, col_c, ink(length(vec2(x2, (vv - 1.0) * len * tall)) - 0.0075));
		// little leaves either side
		float lf = fract(vv * len * tall / 0.035);
		float side = mod(floor(vv * len * tall / 0.035), 2.0) * 2.0 - 1.0;
		vec2 lq = vec2(x2 * side - 0.009, (lf - 0.5) * 0.035);
		col = mix(col, col_b, ink(length(lq * vec2(1.0, 0.45)) - 0.0048) * step(vv, 0.93));
	} else if (pat == 9) {
		col = mix(col_b, mix(col_b, vec3(1.0), 0.55), v);
		col = mix(col, col_c, band(u * stripes * 4.0 + 0.44, 0.12) * smoothstep(0.52, 0.9, v));
		vec2 q = cellp(p - vec2(0.0, tall * 0.42), 0.12, id);
		float halo = abs(length(q * vec2(1.0, 2.3)) - 0.03) - 0.0042;
		col = mix(col, col_c, ink(halo) * step(abs(v - 0.5), 0.13));
		float cloud = 0.2 + 0.07 * abs(sin(u * 3.14159265 * stripes * 2.0)) + 0.035 * abs(sin(u * 3.14159265 * stripes * 5.0 + 1.0));
		col = mix(col, col_a, ink(v - cloud));
		col = mix(col, col_b * 0.92, ink(abs(v - cloud + 0.035) - 0.004) * 0.6);
	} else if (pat == 10) {
		float s = u * stripes + p.y / pitch;
		float t3 = fract(s / 3.0) * 3.0;
		float w = fwidth(s) + 0.0001;
		col = mix(col_a, col_b, smoothstep(1.0 - w, 1.0 + w, t3));
		col = mix(col, col_c, smoothstep(2.0 - w, 2.0 + w, t3));
		col = mix(col, col_a, smoothstep(3.0 - w, 3.0, t3));
		col = mix(col, vec3(1.0), band(s + 0.03, 0.05) * 0.85);
	} else if (pat == 11) {
		col = mix(col_a, col_b, band(u * stripes, 0.5));
		float field = smoothstep(-0.002, 0.002, v - 0.6);
		vec2 q = cellp(p, 0.06, id);
		vec3 blue = mix(col_c, vec3(1.0), ink(star(q, 0.017)));
		col = mix(col, blue, field);
		col = mix(col, vec3(0.96, 0.78, 0.25), ink(abs(v - 0.6) - 0.012));
	} else {
		float s = u * stripes;
		float t = p.y / pitch;
		vec2 f = vec2(fract(s) - 0.5, fract(t) - 0.5);
		float d = abs(f.x) + abs(f.y);
		float fold = abs(d - 0.5) * 2.0;                    // 0 on a crease, 1 in the middle of a diamond
		float facet = sign(0.5 - d) * (f.x + f.y);          // each diamond catches the light on one side
		col = col_a * (0.8 + 0.22 * smoothstep(0.0, 0.25, fold) + 0.3 * facet);
		col = mix(col, col_c, ink(length(vec2(f.x * circ / stripes, f.y * pitch)) - 0.006));
		vec2 g = vec2(fract(s + 0.5) - 0.5, fract(t) - 0.5);
		col = mix(col, col_c, ink(length(vec2(g.x * circ / stripes, g.y * pitch)) - 0.0035));
		// two enamelled bands with a running scroll, and a cartouche
		float bnd = max(ink(abs(v - 0.14) - 0.045), ink(abs(v - 0.86) - 0.045));
		float bv = (v > 0.5 ? v - 0.86 : v - 0.14) * tall;
		float scroll = ink(abs(bv + 0.012 * sin(u * 6.2831853 * stripes)) - 0.0035);
		vec3 enamel = mix(col_b, col_c, scroll);
		col = mix(col, enamel, bnd);
		col = mix(col, col_a * 1.12, max(ink(abs(abs(v - 0.14) - 0.05) - 0.005), ink(abs(abs(v - 0.86) - 0.05) - 0.005)));
		shine = 1.0 - bnd * 0.6;
	}
	// printed borders top and bottom, dog-toothed
	if (border > 0.5) {
		float e = min(p.y, tall - p.y);
		float tooth = 0.03 + 0.008 * abs(fract(u * stripes * 3.0) - 0.5) * 2.0;
		col = mix(col, col_c, ink(e - tooth));
		col = mix(col, col_a, ink(abs(e - 0.013) - 0.0028));
	}
	// the label: cream paper, a ruled border, a star and three lines of "print"
	if (label > 0.01) {
		vec2 lq = vec2((u - 0.3) * circ, p.y - tall * 0.5) / label;
		vec2 hs = vec2(min(0.05, circ * 0.11 / label), 0.062);
		float d = max(abs(lq.x) - hs.x, abs(lq.y) - hs.y);
		vec3 lab = vec3(0.95, 0.92, 0.82) * (0.97 + 0.05 * vn(lq * 300.0));
		lab = mix(lab, col_a * 0.8, ink(abs(d + 0.006) - 0.0011));
		lab = mix(lab, col_a * 0.9, ink(star(lq - vec2(0.0, 0.026), 0.018)));
		for (int i = 0; i < 3; i++) {
			float ly = lq.y + 0.012 + float(i) * 0.014;
			float words = step(0.28, vn(vec2(lq.x * 420.0 + float(i) * 17.0, 1.5)));
			lab = mix(lab, vec3(0.16, 0.14, 0.13), ink(abs(ly) - 0.0024) * words * step(abs(lq.x), hs.x * (0.72 - 0.14 * float(i))));
		}
		col = mix(col, lab, ink(d * label));
		shine *= 1.0 - ink(d * label);
	}
	// where the wrapper is glued over itself
	float sd = (u - 0.62) * circ;
	col *= 1.0 - 0.3 * ink(abs(sd) - 0.0006);
	col *= 1.0 + 0.05 * (1.0 - smoothstep(0.0, 0.004, sd)) * step(0.0, sd);
	// paper
	float pw = max(fwidth(p.x), fwidth(p.y));
	col *= 0.96 + 0.07 * vn(p * vec2(800.0, 260.0)) * seen(pw, 800.0) + 0.04 * (vn(p * 60.0) - 0.5);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = mix(0.5, 0.26, foil * shine);
	METALLIC = 0.45 * foil * shine;
}
"""

# An angel blade's light: a flat sheet in the blade's plane, brightest along its middle (UV.x across, UV.y along).
const AURA_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float ends = smoothstep(0.0, 0.1, UV.y) * (1.0 - smoothstep(0.78, 1.0, UV.y));
	float g = pow(max(1.0 - x, 0.0), 2.2) * ends;
	float pulse = 0.82 + 0.18 * sin(TIME * 1.6 + UV.y * 5.0);
	ALBEDO = pow(vec3(1.0, 0.84, 0.46), vec3(2.2));
	ALPHA = g * 0.6 * pulse;
}
"""

# The showstopper's sparkle: one MultiMesh of quads, each a four-rayed glint that comes and goes somewhere new
# round the rocket. All in the shader, from TIME (no particle system, no script; its place does not go into the
# timing, so it does not flicker on a rocket that is moving).
const SPARKLE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;
uniform float radius = 0.2;
uniform float height = 1.0;
uniform float size = 0.09;
varying vec2 uv;
varying float fade;
varying float warm;
float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	float tt = TIME * (0.55 + 0.7 * s.w) + s.z * 7.0;
	float n = floor(tt);
	float f = fract(tt);
	float ang = hash(n * 3.1 + s.x * 40.0) * 6.2831853;
	float hh = hash(n * 5.7 + s.y * 40.0);
	float rr = radius * (0.72 + 0.6 * hash(n * 9.3 + s.w * 40.0)) * (1.0 - 0.45 * hh * hh);
	vec3 p = vec3(cos(ang) * rr, (hh - f * 0.05) * height, sin(ang) * rr);
	float a = sin(f * 3.14159265);
	a *= a;
	float big = length(MODEL_MATRIX[0].xyz);
	float sz = size * (0.45 + 0.9 * s.w) * big * (0.35 + 0.65 * a);
	vec3 wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec2 q = UV - 0.5;
	float tw = s.x * 6.2831853 + TIME * (s.y - 0.5) * 1.6;
	q = vec2(q.x * cos(tw) - q.y * sin(tw), q.x * sin(tw) + q.y * cos(tw));
	VERTEX = wp + (right * q.x + up * q.y) * sz;
	uv = UV;
	fade = a;
	warm = s.x;
}
void fragment() {
	vec2 c = (uv - 0.5) * 2.0;
	float d = length(c);
	float core = exp(-d * d * 20.0);
	float rays = exp(-abs(c.x) * 24.0) * (1.0 - smoothstep(0.15, 0.95, abs(c.y))) + exp(-abs(c.y) * 24.0) * (1.0 - smoothstep(0.15, 0.95, abs(c.x)));
	float sh = clamp(core + rays * 0.85, 0.0, 1.0) * (1.0 - smoothstep(0.8, 1.0, d));
	vec3 col = mix(vec3(1.0, 0.8, 0.36), vec3(1.0, 0.98, 0.9), clamp(core * 1.4 + warm * 0.3, 0.0, 1.0));
	ALBEDO = pow(col, vec3(2.2)) * 2.2;
	ALPHA = sh * fade;
}
"""


static func _shader_mat(key: String, code: String, params := {}) -> ShaderMaterial:
	if not _mats.has(key):
		if not _mats.has("sh:" + code.left(60) + str(code.length())):
			var sh := Shader.new()
			sh.code = code.replace("NOISE", NOISE)
			_mats["sh:" + code.left(60) + str(code.length())] = sh
		var m := ShaderMaterial.new()
		m.shader = _mats["sh:" + code.left(60) + str(code.length())]
		for p: String in params:
			m.set_shader_parameter(p, params[p])
		_mats[key] = m
	return _mats[key]


static func _metal(rough: float, metal: float) -> ShaderMaterial:
	return _shader_mat("metal_%s_%s" % [rough, metal], METAL_SHADER, {"rough": rough, "metal": metal})


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


# A rocket's wrapper, from its line in ROCKET_SPECS.
static func _paper_mat(id: String) -> ShaderMaterial:
	var spec: Dictionary = ROCKET_SPECS.get(id, ROCKET_SPECS["rocket_classic"])
	var cols: Array = spec["cols"]
	var r: float = spec.get("r", 0.085)
	return _shader_mat("paper_" + id, PAPER_SHADER, {"pat": int(spec.get("pat", 0)), "col_a": _v3(cols[0]), "col_b": _v3(cols[1]), "col_c": _v3(cols[2]),
			"circ": TAU * r, "tall": float(spec.get("h", 0.55)), "stripes": float(spec.get("stripes", 4.0)), "pitch": float(spec.get("pitch", 0.14)),
			"label": float(spec.get("label", 1.0)), "border": float(spec.get("border", 1.0)), "foil": float(spec.get("foil", 0.0))})


static func _holy() -> StandardMaterial3D:
	if not _mats.has("holy"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.3
		m.metallic = 0.3
		m.emission_enabled = true
		m.emission = Color(1.0, 0.78, 0.36)
		m.emission_energy_multiplier = 1.3
		_mats["holy"] = m
	return _mats["holy"]


static func _mat(m: String) -> Material:
	if FW.FK.owns(m):
		return FW.FK.material(m)
	match m.get_slice(":", 0):
		"wood": return CP._vmat("wood", 0.78)
		"haft": return _shader_mat("haft", WOOD_SHADER)
		"iron": return _metal(0.48, 0.65)
		"polish": return _metal(0.2, 0.8)                      # (a ground and polished blade)
		"silver": return RM._paint(Color.WHITE, 0.17, 0.82)
		"gold": return _metal(0.3, 0.45)                       # (more metal than this only mirrors the sky)
		"holy": return _holy()
		"aura": return _shader_mat("aura", AURA_SHADER)
		"paper": return _paper_mat(m.get_slice(":", 1))
		"cloth": return CP._vmat("cloth", 0.95)
		"flat": return CP._vmat("cloth", 0.9, -1.0, true)     # (fletchings: seen from both sides)
		"paint": return RM._paint(Color.WHITE, 0.42, 0.0)
		"stone": return CP._vmat("stone", 0.95)
		"straw": return CP._vmat("cloth", 1.0)
	return CP._vmat("", 0.7)


# Build `id` into root: one mesh a bucket, stood on the ground and centred. A rocket's tail (where its
# flame comes out) is kept as the meta "tail".
static func fill(root: Node3D, id: String) -> void:
	var made: Array = RM._cached("arm_" + id, func() -> Array:
		var k := {}
		_compose(k, id)
		var out := []
		var box := AABB()
		var first := true
		for m: String in k:
			if m.begins_with("@"):
				continue
			var mesh := CP._end(k[m], true)
			if mesh.get_surface_count() == 0:
				continue
			box = mesh.get_aabb() if first else box.merge(mesh.get_aabb())
			first = false
			out.append([m, mesh])
		var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		out.append(["@", shift, k.get("@tail", Vector3.ZERO), k.get("@sparkle", []), k.get("@face", Transform3D.IDENTITY)])
		return out)
	var last: Array = made[made.size() - 1]
	var shift: Vector3 = last[1]
	for e in made:
		if str(e[0]) == "@":
			continue
		var mi := RM._put(root, e[1], _mat(e[0]))
		mi.name = "m_" + str(e[0]).replace(":", "_")
		mi.position = shift
		if id in ["weapon_shield_round", "weapon_lance", "weapon_crossbow"]:   # (finish_arms.gd: no dirt overlay on what has its own wear)
			FW.FK.dress(mi, str(e[0]))
		if str(e[0]) == "aura":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ROCKETS.has(id):
		root.set_meta("tail", (last[2] as Vector3) + shift)
	if id == "medieval/target":
		var mark := Node3D.new()
		mark.name = "FaceMark"
		mark.transform = (last[4] as Transform3D).translated(shift)
		root.add_child(mark)
	if not (last[3] as Array).is_empty():
		root.add_child(_sparkle(shift, last[3][0], last[3][1]))


# One arrow on its own, its point at the origin and its flights up y.
static func arrow(col := Color(0.8, 0.15, 0.12)) -> Node3D:
	var made: Array = RM._cached("arrow_" + col.to_html(), func() -> Array:
		var k := {}
		g_arrow(k, Transform3D.IDENTITY, 0.62, col)
		var out := []
		for m: String in k:
			out.append([m, CP._end(k[m], true)])
		return out)
	var root := Node3D.new()
	for e in made:
		var mi := MeshInstance3D.new()
		mi.mesh = e[1]
		mi.material_override = _mat(e[0])
		root.add_child(mi)
	return root


# The showstopper's sparkle (see SPARKLE_SHADER): a child of the rocket's visual, so a real one and a demon
# disguised as one carry the same.
static func _sparkle(at: Vector3, radius: float, height: float) -> MultiMeshInstance3D:
	if not _mats.has("sparkle_mm"):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		mm.mesh = quad
		mm.instance_count = 30
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261129   # (its own numbers, never the game's)
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		_mats["sparkle_mm"] = mm
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Sparkle"
	mmi.multimesh = _mats["sparkle_mm"]
	mmi.material_override = _shader_mat("sparkle_%s_%s" % [radius, height], SPARKLE_SHADER, {"radius": radius, "height": height})
	mmi.position = at
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-radius * 1.6, -0.1, -radius * 1.6), Vector3(radius * 3.2, height + 0.3, radius * 3.2))
	return mmi


# ---------------------------------------------------------------- the kit

static func _begin() -> SurfaceTool:
	var st := P.begin()
	st.set_uv(Vector2.ZERO)
	return st


static func _s(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = _begin()
	return k[m]


# Build something somewhere else (P.into, carrying UVs as well).
static func _into(dst: SurfaceTool, xf: Transform3D, make_it: Callable) -> void:
	var tmp := _begin()
	make_it.call(tmp)
	var arr := tmp.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] == null:
		return
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var groups: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	for i in verts.size():
		var g := int(groups[i].x)
		dst.set_smooth_group(g)
		dst.set_uv2(Vector2(g, 0))
		dst.set_uv(uvs[i])
		dst.set_color(cols[i])
		dst.add_vertex(xf * verts[i])
	P.grp0(dst)
	dst.set_uv(Vector2.ZERO)


static func _in(k: Dictionary, bucket: String, xf: Transform3D, make_it: Callable) -> void:
	_into(_s(k, bucket), xf, make_it)


static func _fin(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# A triangle facing `out`, with a UV at each corner.
static func _t3(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var tv := b
		b = c
		c = tv
		var tu := ub
		ub = uc
		uc = tu
	st.set_color(col)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_uv(uc)
	st.add_vertex(c)


static func _q4(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3,
		ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, ud := Vector2.ZERO) -> void:
	_t3(st, a, b, c, col, out, ua, ub, uc)
	_t3(st, a, c, d, col, out, ua, uc, ud)


# A triangle with a colour at each corner.
static func _t3c(st: SurfaceTool, p: Array, c: Array, out: Vector3) -> void:
	var o := [0, 1, 2]
	if ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3)).dot(out) > 0.0:
		o = [0, 2, 1]
	for i: int in o:
		st.set_color(c[i])
		st.add_vertex(p[i])


# P.lathe with UVs for the wood shader: (metres up it, once round it).
static func _lathe(st: SurfaceTool, prof: Array, at := Vector3.ZERO, n := 12, squash := Vector2.ONE) -> void:
	var col := Color.WHITE
	P.grp(st)
	for i in prof.size() - 1:
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		if p0.size() > 2:
			if i > 0 and (p0[2] as Color) != col:
				P.grp(st)
			col = p0[2]
		var r0: float = p0[0]
		var y0: float = p0[1]
		var r1: float = p1[0]
		var y1: float = p1[1]
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			var am := (a0 + a1) * 0.5
			var v00 := at + Vector3(cos(a0) * r0 * squash.x, y0, sin(a0) * r0 * squash.y)
			var v01 := at + Vector3(cos(a1) * r0 * squash.x, y0, sin(a1) * r0 * squash.y)
			var v10 := at + Vector3(cos(a0) * r1 * squash.x, y1, sin(a0) * r1 * squash.y)
			var v11 := at + Vector3(cos(a1) * r1 * squash.x, y1, sin(a1) * r1 * squash.y)
			var out := Vector3(cos(am), 0.0, sin(am)) * (y1 - y0) + Vector3.UP * -(r1 - r0)
			if out.length() < 0.00001:
				continue
			var u0 := float(j) / n
			var u1 := float(j + 1) / n
			if r0 < 0.00001:
				_t3(st, v00, v10, v11, col, out, Vector2(y0, u0), Vector2(y1, u0), Vector2(y1, u1))
			elif r1 < 0.00001:
				_t3(st, v00, v10, v01, col, out, Vector2(y0, u0), Vector2(y1, u0), Vector2(y0, u1))
			else:
				_q4(st, v00, v10, v11, v01, col, out, Vector2(y0, u0), Vector2(y1, u0), Vector2(y1, u1), Vector2(y0, u1))
	P.grp0(st)
	st.set_uv(Vector2.ZERO)


# CP._tube with the same UVs (metres along it, once round it).
static func _pipe(st: SurfaceTool, pts: Array, radii: Array, col: Color, sides := 8) -> void:
	var n := pts.size()
	var rings := []
	var runs := []
	var side := Vector3.RIGHT
	var run := 0.0
	for i in n:
		var p: Vector3 = pts[i]
		var tg: Vector3
		if i == 0:
			tg = ((pts[1] as Vector3) - p).normalized()
		elif i == n - 1:
			tg = (p - (pts[i - 1] as Vector3)).normalized()
		else:
			tg = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		if i > 0:
			run += (p - (pts[i - 1] as Vector3)).length()
		side = side - tg * side.dot(tg)
		if side.length() < 0.01:
			side = tg.cross(Vector3.FORWARD)
		side = side.normalized()
		var up := tg.cross(side)
		var ring := []
		for j in sides + 1:
			var a := TAU * j / sides
			ring.append(p + (side * cos(a) + up * sin(a)) * float(radii[i]))
		rings.append(ring)
		runs.append(run)
	for i in n - 1:
		var mid: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
		var ra: Array = rings[i]
		var rb: Array = rings[i + 1]
		for j in sides:
			var u0 := float(j) / sides
			var u1 := float(j + 1) / sides
			_q4(st, ra[j], rb[j], rb[j + 1], ra[j + 1], col, ((ra[j] as Vector3) + (rb[j + 1] as Vector3)) * 0.5 - mid,
					Vector2(runs[i], u0), Vector2(runs[i + 1], u0), Vector2(runs[i + 1], u1), Vector2(runs[i], u1))
	st.set_uv(Vector2.ZERO)


# Rings of points joined into a skin: each strip along it is its own flat-edged facet (a blade's bevels),
# smooth along its length. A ring of one point closes it to a tip. `cols`: a colour for each strip; `uvs`: a UV
# for each point of each ring.
static func _loft(st: SurfaceTool, rings: Array, col: Color, cap0 := false, cap1 := false, cols := [], uvs := []) -> void:
	var n := 0
	var cen := []
	for r: Array in rings:
		n = maxi(n, r.size())
		var c := Vector3.ZERO
		for p: Vector3 in r:
			c += p
		cen.append(c / r.size())
	var z2 := Vector2.ZERO
	for j in n:
		P.grp(st)
		var cj: Color = cols[j] if j < cols.size() else col
		for i in rings.size() - 1:
			var r0: Array = rings[i]
			var r1: Array = rings[i + 1]
			var ja := j % r0.size()
			var jb := (j + 1) % r0.size()
			var jc := (j + 1) % r1.size()
			var jd := j % r1.size()
			var a: Vector3 = r0[ja]
			var b: Vector3 = r0[jb]
			var c: Vector3 = r1[jc]
			var d: Vector3 = r1[jd]
			var ua: Vector2 = uvs[i][ja] if not uvs.is_empty() else z2
			var ub: Vector2 = uvs[i][jb] if not uvs.is_empty() else z2
			var uc: Vector2 = uvs[i + 1][jc] if not uvs.is_empty() else z2
			var ud: Vector2 = uvs[i + 1][jd] if not uvs.is_empty() else z2
			var out: Vector3 = (a + b + c + d) * 0.25 - ((cen[i] as Vector3) + (cen[i + 1] as Vector3)) * 0.5
			if r0.size() == 1:
				if r1.size() > 1:
					_t3(st, a, d, c, cj, out, ua, ud, uc)
			elif r1.size() == 1:
				_t3(st, a, b, d, cj, out, ua, ub, ud)
			else:
				_q4(st, a, b, c, d, cj, out, ua, ub, uc, ud)
	st.set_uv(Vector2(0.0, 0.05))
	for e in [[cap0, 0, 1], [cap1, rings.size() - 1, rings.size() - 2]]:
		var r: Array = rings[e[1]]
		if e[0] and r.size() > 2:
			P.grp(st)
			for j in r.size():
				CP._tri(st, cen[e[1]], r[j], r[(j + 1) % r.size()], col.darkened(0.06), (cen[e[1]] as Vector3) - (cen[e[2]] as Vector3))
	P.grp0(st)
	st.set_uv(Vector2.ZERO)


# A blade in the xy plane: stations [Vector2 place, half width, half thickness, fuller 0..1 (below 0: a raised
# rib)]. Each is a section with a flat (or a fuller pressed into it) down the middle, a ground bevel to both
# edges and a second, steeper bevel right at the edge, honed bright; a station of no width is the point.
# `single`: 1 or -1 for a blade with one cutting edge (on that side of its line) and a blunt back. Its UVs
# are (metres along, metres in from the cutting edge), which is what the metal shader's grinding lines follow.
static func _blade(st: SurfaceTool, sts: Array, col: Color, flat := 0.3, single := 0, edge := Color(-1, 0, 0)) -> void:
	var body := col if col.a < 0.99 else _fin(col, F_GROUND)
	var keen := edge if edge.r >= 0.0 else _fin(col.lightened(0.35), F_GROUND)
	var rings := []
	var uvs := []
	var run := 0.0
	for i in sts.size():
		var s: Array = sts[i]
		var p: Vector2 = s[0]
		var prev: Vector2 = sts[maxi(i - 1, 0)][0]
		var next: Vector2 = sts[mini(i + 1, sts.size() - 1)][0]
		var tg := (next - prev).normalized()
		var wd := Vector3(tg.y, -tg.x, 0.0)
		var c := Vector3(p.x, p.y, 0.0)
		var w: float = s[1]
		var t: float = s[2]
		var fu: float = s[3] if s.size() > 3 else 0.0
		run += (p - prev).length()
		if w <= 0.0001:
			rings.append([c])
			uvs.append([Vector2(run, 0.0)])
			continue
		var f := w * flat
		var eb := minf(0.0045, w * 0.3)
		var ze := minf(t * 0.9, t * eb / maxf(w - f, 0.0001) * 1.6)
		var zm := t * (1.0 - fu)
		var xs := [-w, -(w - eb), -f, 0.0, f, w - eb, w, w - eb, f, 0.0, -f, -(w - eb)]
		var zs := [0.0, ze, t, zm, t, ze, 0.0, -ze, -t, -zm, -t, -ze]
		var ring := []
		var uv := []
		for j in 12:
			var x: float = xs[j]
			var z: float = zs[j]
			if single != 0 and x * single < -f * 1.01 and absf(x) < w:   # (the back: nearly as thick as the middle)
				x = -single * w * 0.97
				z = signf(z) * t * 0.8
			ring.append(c + wd * x + Z * z)
			uv.append(Vector2(run, (w - absf(x)) if single == 0 else (w - x * single)))
		rings.append(ring)
		uvs.append(uv)
	var cols := []
	for j in 12:
		var at_edge := j == 0 or j == 5 or j == 6 or j == 11
		if single > 0:
			at_edge = j == 5 or j == 6
		elif single < 0:
			at_edge = j == 0 or j == 11
		cols.append(keen if at_edge else body)
	_loft(st, rings, body, (rings[0] as Array).size() > 1, (rings[rings.size() - 1] as Array).size() > 1, cols, uvs)


# A bar with chamfered edges following stations [Vector3 place, half width, half thickness]; `side` is the
# way its width lies.
static func _bar(st: SurfaceTool, sts: Array, col: Color, side := Vector3.RIGHT) -> void:
	var rings := []
	for i in sts.size():
		var s: Array = sts[i]
		var c: Vector3 = s[0]
		var prev: Vector3 = sts[maxi(i - 1, 0)][0]
		var next: Vector3 = sts[mini(i + 1, sts.size() - 1)][0]
		var tg := (next - prev).normalized()
		var wd := (side - tg * side.dot(tg)).normalized()
		var td := wd.cross(tg)
		var w: float = s[1]
		var t: float = s[2]
		if w <= 0.0001:
			rings.append([c])
			continue
		rings.append([c - wd * w - td * t * 0.45, c - wd * w + td * t * 0.45, c - wd * w * 0.78 + td * t, c + wd * w * 0.78 + td * t,
				c + wd * w + td * t * 0.45, c + wd * w - td * t * 0.45, c + wd * w * 0.78 - td * t, c - wd * w * 0.78 - td * t])
	_loft(st, rings, col, (rings[0] as Array).size() > 1, (rings[rings.size() - 1] as Array).size() > 1)


# A plate cut to an outline in the xy plane, as thick at each corner as `th` says (0: a cutting edge) and
# `mid` thick in the middle: a fin, a star, a feather.
static func _wedge(st: SurfaceTool, pts: Array, th: Array, col: Color, mid := -1.0) -> void:
	var c := Vector2.ZERO
	for p: Vector2 in pts:
		c += p
	c /= pts.size()
	if mid < 0.0:
		for t in th:
			mid = maxf(mid, float(t))
	var n := pts.size()
	var wind := 0.0   # (which way the outline runs: an edge's side faces out square to it, not away from the middle, which a concave outline's notch gets wrong)
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		wind += a.x * b.y - b.x * a.y
	var ws := 1.0 if wind >= 0.0 else -1.0
	var flat := true   # (a plate of one thickness: its faces cut into triangles that keep inside a concave outline, not fanned from the middle)
	for t in th:
		flat = flat and absf(float(t) - mid) < 0.000001
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(pts)) if flat else PackedInt32Array()
	for sg: float in [1.0, -1.0]:
		P.grp(st)
		if not tris.is_empty():
			for i in range(0, tris.size(), 3):
				var a: Vector2 = pts[tris[i]]
				var b: Vector2 = pts[tris[i + 1]]
				var d: Vector2 = pts[tris[i + 2]]
				CP._tri(st, Vector3(a.x, a.y, mid * sg), Vector3(b.x, b.y, mid * sg), Vector3(d.x, d.y, mid * sg), col if sg > 0.0 else col.darkened(0.03), Z * sg)
			continue
		for i in n:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % n]
			CP._tri(st, Vector3(c.x, c.y, mid * sg), Vector3(a.x, a.y, float(th[i]) * sg), Vector3(b.x, b.y, float(th[(i + 1) % n]) * sg),
					col if sg > 0.0 else col.darkened(0.03), Z * sg)
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var ta := float(th[i])
		var tb := float(th[(i + 1) % n])
		if ta > 0.0004 or tb > 0.0004:
			P.grp(st)
			var m := Vector2(b.y - a.y, a.x - b.x) * ws
			CP._quad(st, Vector3(a.x, a.y, -ta), Vector3(b.x, b.y, -tb), Vector3(b.x, b.y, tb), Vector3(a.x, a.y, ta), col.darkened(0.1), Vector3(m.x, m.y, 0.0))
	P.grp0(st)


# A flat plate of one thickness.
static func _plate(st: SurfaceTool, pts: Array, th: float, col: Color) -> void:
	var ths := []
	for _q in pts:
		ths.append(th)
	_wedge(st, pts, ths, col, th)


# `n` points evenly along a line of points.
static func _resample(pts: Array, n: int) -> Array:
	var lens := [0.0]
	for i in range(1, pts.size()):
		lens.append(float(lens[i - 1]) + ((pts[i] as Vector2) - (pts[i - 1] as Vector2)).length())
	var total: float = lens[lens.size() - 1]
	var out := []
	var seg := 0
	for i in n:
		var d := total * i / float(n - 1)
		while seg < pts.size() - 2 and float(lens[seg + 1]) < d:
			seg += 1
		var span := float(lens[seg + 1]) - float(lens[seg])
		out.append((pts[seg] as Vector2).lerp(pts[seg + 1], 0.0 if span < 0.000001 else clampf((d - float(lens[seg])) / span, 0.0, 1.0)))
	return out


# An axe's bit in the xy plane, forged out from the eye to its edge: `lines` are lines of points from its top to
# its bottom (the first at the eye, the last the cutting edge), `ths` how thick (half) it is at each but the
# edge. The cheeks are hammered; the last `bev` of the way to the edge is ground to a bevel and honed.
static func _bit(st: SurfaceTool, lines: Array, ths: Array, col := STEEL, bev := 0.24) -> void:
	var edge: Array = lines[lines.size() - 1]
	var n := edge.size()
	var rows := []
	for i in lines.size() - 1:
		rows.append([_resample(lines[i], n), float(ths[i])])
	var inner: Array = rows[rows.size() - 1][0]
	var sh := []
	var run := [0.0]
	for i in n:
		sh.append((edge[i] as Vector2).lerp(inner[i], bev))
		if i > 0:
			run.append(float(run[i - 1]) + ((edge[i] as Vector2) - (edge[i - 1] as Vector2)).length())
	rows.append([sh, float(rows[rows.size() - 1][1]) * bev * 1.3])   # (the shoulder: the bevel is steeper than the cheek)
	rows.append([edge, 0.0])
	var cheek := _fin(col.darkened(0.2), F_HAMMER)
	var keen := _fin(col, F_GROUND)
	var mid := Vector2.ZERO
	for q: Vector2 in rows[0][0]:
		mid += q * 0.5 / n
	for q: Vector2 in edge:
		mid += q * 0.5 / n
	var v3 := func(q: Vector2, z: float) -> Vector3:
		return Vector3(q.x, q.y, z)
	for sg: float in [1.0, -1.0]:
		P.grp(st)
		for r in rows.size() - 1:
			var last := r == rows.size() - 2
			if last:
				P.grp(st)
			var a: Array = rows[r][0]
			var b: Array = rows[r + 1][0]
			var ta: float = float(rows[r][1]) * sg
			var tb: float = float(rows[r + 1][1]) * sg
			for i in n - 1:
				var d0 := ((a[i] as Vector2) - (b[i] as Vector2)).length() if last else 0.05
				var d1 := ((a[i + 1] as Vector2) - (b[i + 1] as Vector2)).length() if last else 0.05
				_q4(st, v3.call(a[i], ta), v3.call(a[i + 1], ta), v3.call(b[i + 1], tb), v3.call(b[i], tb), keen if last else cheek, Z * sg,
						Vector2(run[i], d0), Vector2(run[i + 1], d1), Vector2(run[i + 1], 0.0 if last else 0.05), Vector2(run[i], 0.0 if last else 0.05))
	st.set_uv(Vector2(0.0, 0.05))
	# its rims: along the top and the bottom, and the back
	for r in rows.size() - 1:
		for i: int in [0, n - 1]:
			var a: Vector2 = rows[r][0][i]
			var b: Vector2 = rows[r + 1][0][i]
			var ta: float = rows[r][1]
			var tb: float = rows[r + 1][1]
			var m := (a + b) * 0.5 - mid
			P.grp(st)
			CP._quad(st, Vector3(a.x, a.y, -ta), Vector3(b.x, b.y, -tb), Vector3(b.x, b.y, tb), Vector3(a.x, a.y, ta), cheek.darkened(0.1), Vector3(m.x, m.y, 0.0))
	var back: Array = rows[0][0]
	var t0: float = rows[0][1]
	P.grp(st)
	for i in n - 1:
		var a: Vector2 = back[i]
		var b: Vector2 = back[i + 1]
		var m := (a + b) * 0.5 - mid
		CP._quad(st, Vector3(a.x, a.y, -t0), Vector3(b.x, b.y, -t0), Vector3(b.x, b.y, t0), Vector3(a.x, a.y, t0), cheek.darkened(0.1), Vector3(m.x, m.y, 0.0))
	P.grp0(st)
	st.set_uv(Vector2.ZERO)


# Standing at `at` with its own up along `dir`.
static func _aim(dir: Vector3, at := Vector3.ZERO) -> Transform3D:
	var y := dir.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)


static func _spike(st: SurfaceTool, at: Vector3, dir: Vector3, r: float, h: float, col: Color) -> void:
	_into(st, _aim(dir, at), func(t: SurfaceTool):
		P.lathe(t, [[r, 0.0, col], [r * 0.45, h * 0.55], [0.0, h]], Vector3.ZERO, 8))


# A domed rivet head.
static func _rivet(st: SurfaceTool, at: Vector3, dir: Vector3, r := 0.005, col := IRON_D) -> void:
	_into(st, _aim(dir, at), func(t: SurfaceTool):
		P.lathe(t, [[r, 0.0, col], [r * 0.75, r * 0.5], [0.0, r * 0.75]], Vector3.ZERO, 6))


# A turned wooden shaft from y0 to y1, its grain running up it.
static func _haft(k: Dictionary, xf: Transform3D, y0: float, y1: float, r0: float, r1: float, col := ASH, oval := 1.0) -> void:
	_in(k, "haft", xf, func(t: SurfaceTool):
		_lathe(t, [[0.0, y0, col.darkened(0.15)], [r0 * 0.8, y0], [r0, y0 + 0.012, col], [lerpf(r0, r1, 0.5) * 1.03, (y0 + y1) * 0.5], [r1, y1 - 0.008],
				[r1 * 0.7, y1, col.lightened(0.15)], [0.0, y1]], Vector3.ZERO, 12, Vector2(1.0, oval)))


# A grip bound round and round with a leather thong (or wire): a real helix, each turn standing proud, the
# binding swelling a little over risers at its ends and middle.
static func _wrap(k: Dictionary, xf: Transform3D, y0: float, y1: float, r: float, col := LEATHER, pitch := 0.0085, bucket := "cloth", oval := 1.0) -> void:
	_in(k, bucket, xf, func(t: SurfaceTool):
		var turns := maxi(3, int(round((y1 - y0) / pitch)))
		var rows := turns * 4
		var n := 10
		var b := minf(pitch * 0.24, 0.0024)
		var pt := func(i: int, j: int) -> Vector3:
			var u := float(i) / rows
			var a := TAU * (j % n) / n
			var ph := fposmod(u * turns - float(j % n) / n, 1.0)
			var y := lerpf(y0, y1, u)
			var rise := 0.0
			for ym: float in [y0 + 0.004, (y0 + y1) * 0.5, y1 - 0.004]:
				rise += 0.0018 * exp(-pow((y - ym) / 0.0045, 2.0))
			var rr := r * (1.0 + 0.06 * sin(u * PI)) + b * sin(ph * PI) + rise
			return Vector3(cos(a) * rr, y, sin(a) * rr * oval)
		P.grp(t)
		for i in rows:
			for j in n:
				var ph := fposmod((i + 0.5) / rows * turns - (j + 0.5) / n, 1.0)
				var v00: Vector3 = pt.call(i, j)
				var v01: Vector3 = pt.call(i, j + 1)
				var v10: Vector3 = pt.call(i + 1, j)
				var v11: Vector3 = pt.call(i + 1, j + 1)
				CP._quad(t, v00, v10, v11, v01, col.darkened(0.42 * (1.0 - sin(ph * PI))), Vector3(v00.x + v11.x, 0.0, v00.z + v11.z))
		P.grp0(t)
		for y: float in [y0, y1]:   # a turn of the thong tucked under at each end
			P.lathe(t, [[r + b * 0.4, y - 0.0045, col.darkened(0.2)], [r + b * 1.9, y - 0.002], [r + b * 1.9, y + 0.002], [r + b * 0.4, y + 0.0045]], Vector3.ZERO, n, Vector2(1.0, oval)))


# A row of cross stitches up a wrapped grip's seam, at z.
static func _stitches(t: SurfaceTool, y0: float, y1: float, z: float, col := THREAD) -> void:
	var n := maxi(3, int((y1 - y0) / 0.011))
	for i in n:
		P.hbox(t, Vector3(0.0, lerpf(y0, y1, (i + 0.5) / n), z), Vector3(0.009, 0.0018, 0.0018), col, Basis(Z, 0.55 if i % 2 == 0 else -0.55))


# A haft twisted like a rope of `lobes` strands, `twists` times round from y0 to y1: `col` on the strands and
# `groove` between them (per corner, so one runs into the other).
static func _twisted(st: SurfaceTool, y0: float, y1: float, r0: float, r1: float, twists: float, lobes: int, col: Color, groove: Color) -> void:
	var n := lobes * 4
	var rows := maxi(4, int((y1 - y0) / 0.028))
	var deep := func(i: int, j: int) -> float:   # 0 on a strand's crown, 1 in the groove
		return 0.5 - 0.5 * cos(lobes * (TAU * j / n) - twists * TAU * i / rows)
	var pt := func(i: int, j: int) -> Vector3:
		var u := float(i) / rows
		var a := TAU * (j % n) / n
		var rr := lerpf(r0, r1, u) * (1.0 - 0.26 * pow(float(deep.call(i, j % n)), 1.5))
		return Vector3(cos(a) * rr, lerpf(y0, y1, u), sin(a) * rr)
	var tone := func(i: int, j: int) -> Color:
		return col.lerp(groove, pow(float(deep.call(i, j % n)), 5.0))
	P.grp(st)
	for i in rows:
		for j in n:
			var p := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]
			var c := [tone.call(i, j), tone.call(i + 1, j), tone.call(i + 1, j + 1), tone.call(i, j + 1)]
			var out := Vector3((p[0] as Vector3).x + (p[2] as Vector3).x, 0.0, (p[0] as Vector3).z + (p[2] as Vector3).z)
			_t3c(st, [p[0], p[1], p[2]], [c[0], c[1], c[2]], out)
			_t3c(st, [p[0], p[2], p[3]], [c[0], c[2], c[3]], out)
	for i: int in [0, rows]:   # both ends closed, flat
		P.grp(st)
		var mid := Vector3(0.0, y0 if i == 0 else y1, 0.0)
		for j in n:
			_t3c(st, [mid, pt.call(i, j), pt.call(i, j + 1)], [col, tone.call(i, j), tone.call(i, j + 1)], Vector3.UP * (1.0 if i == rows else -1.0))
	P.grp0(st)


# A chain link: an oval ring at c, `along` its length, lying in the plane of `along` and `flat`.
static func _link(st: SurfaceTool, c: Vector3, along: Vector3, flat: Vector3, len := 0.034, r := 0.0045, col := IRON) -> void:
	P.tube(st, P.arc(c, along.normalized() * len * 0.5, flat.normalized() * len * 0.3, 1.0, 0.0, TAU, 10), r, col, 5)


# A chain hanging from a through m to b (a bent line), its links turned a quarter turn from each other.
static func _chain(st: SurfaceTool, a: Vector3, m: Vector3, b: Vector3, len := 0.034, r := 0.0045, col := IRON) -> void:
	var total := (m - a).length() + (b - m).length()
	var n := maxi(2, int(round(total / (len * 0.68))))
	for i in n:
		var u := (i + 0.5) / n
		var p := a.lerp(m, u).lerp(m.lerp(b, u), u)
		var tg := (a.lerp(m, u + 0.02).lerp(m.lerp(b, u + 0.02), u + 0.02) - p).normalized()
		var side := tg.cross(Z)
		if side.length() < 0.1:
			side = Vector3.RIGHT
		_link(st, p, tg, Z if i % 2 == 0 else side, len, r, col)


# ---------------------------------------------------------------- weapons

# A sword's pommel, from the origin up to the grip at 0.05: its tang peened over a button underneath.
static func _pommel(t: SurfaceTool, kind: String, fc: Color) -> void:
	var hi := fc.lightened(0.1)
	P.lathe(t, [[0.0, 0.0, hi], [0.0045, 0.0005], [0.006, 0.003], [0.0045, 0.008]], Vector3.ZERO, 8)
	P.lathe(t, [[0.0125, 0.044, fc], [0.0165, 0.048], [0.0165, 0.052], [0.0125, 0.056]], Vector3.ZERO, 12)
	match kind:
		"wheel":   # a disc with a raised boss on each face
			_into(t, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.03, 0)), func(tt: SurfaceTool):
				P.lathe(tt, [[0.0, -0.017, hi], [0.011, -0.017], [0.0135, -0.0125, fc], [0.021, -0.0115], [0.026, -0.007, hi], [0.0265, 0.0], [0.026, 0.007, fc],
						[0.021, 0.0115], [0.0135, 0.0125, hi], [0.011, 0.017], [0.0, 0.017]], Vector3.ZERO, 18))
		"disc":    # a dagger's: a small flat cap over a turned neck
			P.lathe(t, [[0.007, 0.006, fc], [0.011, 0.016], [0.008, 0.03]], Vector3.ZERO, 10)
			P.lathe(t, [[0.0, 0.028, hi], [0.02, 0.028], [0.023, 0.032, fc], [0.023, 0.041], [0.02, 0.045, hi], [0.0, 0.045]], Vector3.ZERO, 16)
		_:         # a scent-stopper: eight flat facets
			var rings := []
			for e: Array in [[0.009, 0.005], [0.0205, 0.012], [0.026, 0.026], [0.019, 0.041], [0.0135, 0.05]]:
				var ring := []
				for j in 8:
					var a := TAU * (j + 0.5) / 8.0
					ring.append(Vector3(cos(a) * float(e[0]), e[1], sin(a) * float(e[0])))
				rings.append(ring)
			_loft(t, rings, fc, true, true)


# A straight sword, pommel at the origin: L overall, a grip `grip` long, the blade `hw` wide each side.
static func g_sword(k: Dictionary, xf: Transform3D, L := 1.0, grip := 0.15, hw := 0.03, guard := 0.21, fit := "iron", lugs := false, pommel := "") -> void:
	var gold := fit == "gold"
	var fc := BRASS if gold else Color(0.42, 0.43, 0.46)
	var y0 := 0.05 + grip + 0.028
	var bl := L - y0
	var hide := Color(0.42, 0.12, 0.1) if gold else LEATHER
	if pommel == "":
		pommel = "pear" if gold else "wheel"
	_in(k, "polish", xf, func(t: SurfaceTool):
		# the ricasso (left thick and unground above the guard), then the blade
		_bar(t, [[Vector3(0, y0 - 0.012, 0), hw + 0.0006, 0.0092], [Vector3(0, y0 + 0.05, 0), hw + 0.0006, 0.009]], STEEL_D)
		_blade(t, [[Vector2(0, y0 + 0.02), hw, 0.0085, 0.5], [Vector2(0, y0 + bl * 0.55), hw * 0.87, 0.0075, 0.5], [Vector2(0, y0 + bl * 0.6), hw * 0.84, 0.0072, 0.0],
				[Vector2(0, y0 + bl * 0.88), hw * 0.62, 0.0055, 0.0], [Vector2(0, y0 + bl * 0.965), hw * 0.36, 0.004, 0.0], [Vector2(0, L), 0.0, 0.0]], STEEL)
		if lugs:   # a greatsword's parrying hooks, a hand above the guard
			for sx: float in [-1.0, 1.0]:
				_wedge(t, [Vector2(sx * hw * 0.9, y0 + 0.14), Vector2(sx * (hw + 0.045), y0 + 0.17), Vector2(sx * hw * 0.9, y0 + 0.2)], [0.006, 0.0, 0.006], STEEL))
	_in(k, fit, xf, func(t: SurfaceTool):
		var gy := y0 - 0.014
		var up := 0.03 if lugs else 0.0
		var gc := fc if gold else _fin(fc, F_HAMMER)
		# the cross: thick at the middle, waisted, its ends beaten out wide
		_bar(t, [[Vector3(-guard * 0.5, gy + up, 0), 0.0165, 0.0115], [Vector3(-guard * 0.43, gy + up * 0.8, 0), 0.0105, 0.0095], [Vector3(-guard * 0.2, gy, 0), 0.0115, 0.0105],
				[Vector3(0, gy, 0), 0.019, 0.0155], [Vector3(guard * 0.2, gy, 0), 0.0115, 0.0105], [Vector3(guard * 0.43, gy + up * 0.8, 0), 0.0105, 0.0095],
				[Vector3(guard * 0.5, gy + up, 0), 0.0165, 0.0115]], gc, Vector3.UP)
		if gold:
			for sx: float in [-1.0, 1.0]:
				_into(t, _aim(Vector3(sx, 0, 0), Vector3(sx * (guard * 0.5 - 0.006), gy + up, 0)), func(tt: SurfaceTool):
					P.lathe(tt, [[0.009, 0.0, fc], [0.0145, 0.006], [0.0145, 0.013], [0.007, 0.021], [0.0, 0.023]], Vector3.ZERO, 10))
		# a boss on the cross, both faces
		_wedge(t, [Vector2(-0.019, gy), Vector2(0.0, gy + 0.019), Vector2(0.019, gy), Vector2(0.0, gy - 0.019)], [0.0145, 0.0145, 0.0145, 0.0145], fc.lightened(0.1), 0.0195)
		P.lathe(t, [[0.0155, y0 - 0.031, fc], [0.0185, y0 - 0.029], [0.0185, y0 - 0.025], [0.0155, y0 - 0.023]], Vector3.ZERO, 12)
		_pommel(t, pommel, fc))
	_wrap(k, xf, 0.056, y0 - 0.03, 0.0135, hide, 0.011 if grip > 0.3 else 0.0085)
	_in(k, "cloth", xf, func(t: SurfaceTool):
		# the rain-guard: a leather flap over the mouth of the scabbard
		P.sb(t, Vector3(0, y0 + 0.016, 0), Vector3(hw * 2.0 + 0.008, 0.036, 0.0245), 0.005, hide.darkened(0.25), Basis(), 2)
		_stitches(t, y0 + 0.004, y0 + 0.03, 0.0125)
		_stitches(t, y0 + 0.004, y0 + 0.03, -0.0125))
	if gold:
		_in(k, "gold", xf, func(t: SurfaceTool):   # twisted wire at both ends of the grip
			for y: float in [0.062, y0 - 0.036]:
				P.tube(t, P.arc(Vector3(0, y, 0), Vector3.RIGHT, Z, 0.0165, 0.0, TAU, 12), 0.0022, BRASS, 5))


# A curved, single-edged sword that widens toward its clipped point.
static func g_scimitar(k: Dictionary, xf: Transform3D, L := 0.95) -> void:
	var y0 := 0.21
	var bl := L - y0
	_in(k, "polish", xf, func(t: SurfaceTool):
		var sts := []
		for u: float in [0.0, 0.12, 0.25, 0.4, 0.55, 0.68, 0.8, 0.89, 0.95, 1.0]:
			var w := 0.028 * (1.0 + 0.75 * u) * (1.0 - smoothstep(0.8, 1.0, u))
			sts.append([Vector2(-0.2 * bl * u * u, y0 + bl * u * (1.0 - 0.05 * u)), w, 0.008 * (1.0 - 0.4 * u), 0.35 if u < 0.7 else 0.0])
		_blade(t, sts, STEEL, 0.3, 1))
	_in(k, "gold", xf, func(t: SurfaceTool):
		_bar(t, [[Vector3(-0.085, y0 - 0.012, 0), 0.015, 0.011], [Vector3(-0.06, y0 - 0.012, 0), 0.0105, 0.0095], [Vector3(0, y0 - 0.012, 0), 0.018, 0.015],
				[Vector3(0.06, y0 - 0.012, 0), 0.0105, 0.0095], [Vector3(0.085, y0 - 0.012, 0), 0.015, 0.011]], BRASS, Vector3.UP)
		# langets up the blade and down the grip
		_wedge(t, [Vector2(-0.013, y0 - 0.012), Vector2(0.0, y0 + 0.045), Vector2(0.013, y0 - 0.012), Vector2(0.0, y0 - 0.05)], [0.0125, 0.0105, 0.0125, 0.0165], BRASS.lightened(0.1), 0.0165)
		# the pommel hooks forward
		CP._tube(t, [Vector3(0, 0.05, 0), Vector3(0.0, 0.02, 0), Vector3(0.02, 0.0, 0), Vector3(0.045, 0.005, 0)], [0.016, 0.019, 0.02, 0.012], BRASS, 10)
		P.lathe(t, [[0.014, 0.046, BRASS], [0.0175, 0.05], [0.0175, 0.054], [0.014, 0.058]], Vector3.ZERO, 12))
	_wrap(k, xf, 0.056, y0 - 0.03, 0.0135, Color(0.12, 0.25, 0.3))


# An axe's haft: oval, swelling to a knob at the butt, a steel wedge driven into its top to spread it in the eye.
static func _axe_haft(k: Dictionary, xf: Transform3D, L: float, col := OAK, oval := 0.8) -> void:
	_in(k, "haft", xf, func(t: SurfaceTool):
		_lathe(t, [[0.0, 0.0, col.darkened(0.2)], [0.02, 0.0], [0.026, 0.01, col], [0.027, 0.03], [0.0225, 0.075], [0.021, L * 0.5], [0.0195, L - 0.006],
				[0.017, L, col.lightened(0.25)], [0.0, L]], Vector3.ZERO, 12, Vector2(1.0, oval)))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.hbox(t, Vector3(0, L + 0.0004, 0), Vector3(0.004, 0.002, 0.026 * oval), IRON_D))


# Langets: iron straps down both flats of a haft from y1 to y0, riveted through.
static func _langets(t: SurfaceTool, y0: float, y1: float, z: float, col := IRON) -> void:
	for sz: float in [-1.0, 1.0]:
		P.hbox(t, Vector3(0, (y0 + y1) * 0.5, sz * (z + 0.0012)), Vector3(0.015, y1 - y0, 0.0034), _fin(col, F_HAMMER))
		var n := maxi(2, int((y1 - y0) / 0.07))
		for i in n:
			_rivet(t, Vector3(0, lerpf(y0, y1, (i + 0.5) / n), sz * (z + 0.0028)), Z * sz, 0.0048, col.darkened(0.35))


# An axe: a bit on one side (or both), the haft through its eye.
static func g_axe(k: Dictionary, xf: Transform3D, L := 1.15, bit := 0.2, both := true, beard := 0.0) -> void:
	_axe_haft(k, xf, L)
	var hy := L - 0.078
	_in(k, "polish", xf, func(t: SurfaceTool):
		for sx: float in ([1.0, -1.0] if both else [1.0]):
			var edge := []
			for i in 13:
				var a := lerpf(-1.0, 1.0, i / 12.0)
				edge.append(Vector2(sx * bit * (1.0 - 0.22 * a * a), hy - a * bit * 0.66 * (1.0 + (beard if a > 0.0 else 0.0))))
			_bit(t, [[Vector2(sx * 0.012, hy + 0.052), Vector2(sx * 0.012, hy - 0.052)],
					[Vector2(sx * bit * 0.3, hy + 0.04), Vector2(sx * bit * 0.3, hy - 0.04 * (1.0 + beard * 0.5))], edge], [0.021, 0.012]))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, hy, 0), Vector3(0.064, 0.122, 0.05), 0.012, _fin(IRON, F_HAMMER), Basis(), 2)
		if not both:
			P.sb(t, Vector3(-0.042, hy, 0), Vector3(0.034, 0.074, 0.04), 0.008, _fin(IRON, F_HAMMER), Basis(), 2)   # the poll
		_langets(t, hy - 0.06 - minf(0.2, L * 0.2), hy - 0.058, 0.0165))
	var top := 0.05 + L * 0.2
	_wrap(k, xf, 0.05, top, 0.0225, LEATHER, 0.013, "cloth", 0.82)
	_in(k, "cloth", xf, func(t: SurfaceTool):
		_stitches(t, 0.056, top - 0.006, 0.0205))


static func g_warhammer(k: Dictionary, xf: Transform3D, L := 0.9) -> void:
	_haft(k, xf, 0.02, L - 0.02, 0.02, 0.018, OAK)
	var hy := L - 0.1
	_in(k, "polish", xf, func(t: SurfaceTool):
		# the hammer's face, four blunt teeth cut in it
		P.sb(t, Vector3(0.062, hy, 0), Vector3(0.07, 0.062, 0.062), 0.008, _fin(STEEL_D, F_HAMMER), Basis(), 2)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_spike(t, Vector3(0.096, hy + q.x * 0.016, q.y * 0.016), Vector3.RIGHT, 0.014, 0.02, STEEL)
		# the beak behind it, and a spike on top
		_blade(t, [[Vector2(-0.03, hy), 0.02, 0.016], [Vector2(-0.1, hy - 0.012), 0.013, 0.01], [Vector2(-0.17, hy - 0.05), 0.0, 0.0]], STEEL, 0.05)
		_blade(t, [[Vector2(0, L - 0.05), 0.014, 0.014], [Vector2(0, L + 0.04), 0.009, 0.009], [Vector2(0, L + 0.1), 0.0, 0.0]], STEEL, 0.05))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, hy, 0), Vector3(0.06, 0.09, 0.056), 0.01, _fin(IRON, F_HAMMER), Basis(), 2)
		_langets(t, hy - 0.28, hy - 0.04, 0.019)
		P.lathe(t, [[0.0, 0.0, IRON], [0.02, 0.003], [0.026, 0.012], [0.026, 0.034], [0.022, 0.04]], Vector3.ZERO, 12))   # the butt cap
	_wrap(k, xf, 0.045, 0.24, 0.0215, LEATHER, 0.012)
	_in(k, "cloth", xf, func(t: SurfaceTool):
		_stitches(t, 0.05, 0.235, 0.0238))


static func g_mace(k: Dictionary, xf: Transform3D, L := 0.75) -> void:
	_haft(k, xf, 0.02, L - 0.12, 0.019, 0.017, DARKWOOD)
	var hy := L - 0.1
	_in(k, "polish", xf, func(t: SurfaceTool):
		var core := _fin(STEEL_D, F_HAMMER)
		P.lathe(t, [[0.018, hy - 0.11, core], [0.03, hy - 0.1], [0.026, hy - 0.08], [0.03, hy + 0.07], [0.02, hy + 0.09], [0.008, hy + 0.1], [0.011, hy + 0.108], [0.0, hy + 0.118]], Vector3.ZERO, 14)
		for j in 7:   # seven flanges
			_into(t, Transform3D(Basis(Vector3.UP, TAU * j / 7.0), Vector3.ZERO), func(tt: SurfaceTool):
				_bit(tt, [[Vector2(0.02, hy + 0.085), Vector2(0.02, hy - 0.085)],
						[Vector2(0.056, hy + 0.06), Vector2(0.084, hy + 0.012), Vector2(0.062, hy - 0.05), Vector2(0.03, hy - 0.08)]], [0.0065], STEEL, 0.3)))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.0, IRON], [0.02, 0.003], [0.026, 0.012], [0.026, 0.034], [0.021, 0.04]], Vector3.ZERO, 12)
		P.lathe(t, [[0.0185, L - 0.24, IRON], [0.0225, L - 0.236], [0.0225, L - 0.224], [0.0185, L - 0.22]], Vector3.ZERO, 12))
	_wrap(k, xf, 0.042, 0.2, 0.0205, LEATHER, 0.011)


# A ball of iron bristling with spikes, its middle at `at`.
static func _star_ball(k: Dictionary, xf: Transform3D, at: Vector3, r: float) -> void:
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.blob(t, at - Vector3(0, r, 0), Vector3(r, r, r), _fin(IRON_D, F_HAMMER), 0.0, 0.0, _fin(IRON, F_HAMMER), 9))
	_in(k, "polish", xf, func(t: SurfaceTool):
		_spike(t, at + Vector3(0, r * 0.93, 0), Vector3.UP, r * 0.3, r * 0.75, STEEL)
		for ring: Array in [[0.5, 6, 0.0], [-0.05, 7, 0.4], [-0.6, 5, 0.9]]:
			for j in int(ring[1]):
				var a := TAU * j / float(ring[1]) + float(ring[2])
				var d := Vector3(cos(a) * sqrt(1.0 - float(ring[0]) * float(ring[0])), ring[0], sin(a) * sqrt(1.0 - float(ring[0]) * float(ring[0])))
				_spike(t, at + d * r * 0.93, d, r * 0.3, r * 0.7, STEEL))


static func g_morningstar(k: Dictionary, xf: Transform3D, L := 0.8) -> void:
	_haft(k, xf, 0.02, L - 0.17, 0.02, 0.018, DARKWOOD)
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0195, L - 0.25, IRON], [0.024, L - 0.244], [0.026, L - 0.2], [0.024, L - 0.17], [0.03, L - 0.165], [0.022, L - 0.155]], Vector3.ZERO, 12)
		_langets(t, L - 0.4, L - 0.25, 0.0185)
		P.lathe(t, [[0.0, 0.0, IRON], [0.02, 0.003], [0.027, 0.012], [0.027, 0.034], [0.022, 0.04]], Vector3.ZERO, 12))
	_star_ball(k, xf, Vector3(0, L - 0.1, 0), 0.075)
	_wrap(k, xf, 0.042, 0.22, 0.0215, LEATHER, 0.011)


# A flail's handle: a short dark haft, a stitched leather grip, an iron cap with an eye for the chain at 0.52.
static func _flail_handle(k: Dictionary, xf: Transform3D) -> void:
	_haft(k, xf, 0.02, 0.5, 0.021, 0.019, DARKWOOD)
	_wrap(k, xf, 0.042, 0.21, 0.0225, LEATHER, 0.012)
	_in(k, "cloth", xf, func(t: SurfaceTool):
		_stitches(t, 0.048, 0.204, 0.0248))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.0, IRON], [0.02, 0.003], [0.027, 0.012], [0.027, 0.034], [0.022, 0.04]], Vector3.ZERO, 12)
		P.lathe(t, [[0.0205, 0.43, IRON], [0.025, 0.435], [0.025, 0.447], [0.0215, 0.452], [0.0215, 0.47], [0.027, 0.476], [0.027, 0.492], [0.02, 0.508], [0.0, 0.514]], Vector3.ZERO, 12)
		P.tube(t, P.arc(Vector3(0, 0.512, 0), Vector3.RIGHT, Vector3.UP, 0.016, -0.3, PI + 0.3, 8), 0.0052, IRON_D, 6))


static func g_flail(k: Dictionary, xf: Transform3D) -> void:
	_flail_handle(k, xf)
	_in(k, "iron", xf, func(t: SurfaceTool):
		_chain(t, Vector3(0, 0.515, 0), Vector3(0.07, 0.7, 0), Vector3(-0.02, 0.86, 0), 0.04, 0.0055))
	_star_ball(k, xf, Vector3(-0.045, 0.92, 0.0), 0.07)


# Three heads on three chains from one haft (Ted, Nov 29).
static func g_flail_triple(k: Dictionary, xf: Transform3D) -> void:
	_flail_handle(k, xf)
	for e: Array in [[Vector3(-0.1, 0.62, 0.006), Vector3(-0.2, 0.83, 0.0)], [Vector3(0.05, 0.72, 0.0), Vector3(-0.01, 0.93, 0.0)], [Vector3(0.13, 0.6, -0.006), Vector3(0.2, 0.8, 0.0)]]:
		var m: Vector3 = e[0]
		var b: Vector3 = e[1]
		_in(k, "iron", xf, func(t: SurfaceTool):
			_chain(t, Vector3(0, 0.52, 0), m, b, 0.034, 0.0045))
		_star_ball(k, xf, b + (b - m).normalized() * 0.05, 0.052)


static func g_club(k: Dictionary, xf: Transform3D, L := 0.85) -> void:
	_in(k, "haft", xf, func(t: SurfaceTool):
		_lathe(t, [[0.0, 0.0, OAK_D], [0.022, 0.0], [0.027, 0.02, OAK], [0.02, 0.06], [0.024, 0.3], [0.05, L * 0.62], [0.066, L * 0.86], [0.058, L * 0.97], [0.0, L, OAK_D]], Vector3.ZERO, 16))
	_in(k, "iron", xf, func(t: SurfaceTool):
		for i in 12:
			var y := L * (0.58 + 0.36 * CP._h(i * 3.1))
			var a := TAU * CP._h(i * 7.7) + i
			var r := lerpf(0.046, 0.064, clampf((y - L * 0.58) / (L * 0.3), 0.0, 1.0))
			var d := Vector3(cos(a), 0.1, sin(a)).normalized()
			_spike(t, Vector3(cos(a) * r * 0.9, y, sin(a) * r * 0.9), d, 0.012, 0.045, IRON)
		for y: float in [L * 0.55, L * 0.93]:   # iron bands round the head
			var r := 0.043 if y < L * 0.6 else 0.0625
			P.lathe(t, [[r, y - 0.012, _fin(IRON, F_HAMMER)], [r + 0.004, y - 0.009], [r + 0.006, y + 0.009], [r + 0.003, y + 0.012]], Vector3.ZERO, 16))
	_wrap(k, xf, 0.06, 0.26, 0.0225, LEATHER, 0.012)


# A pole: the shaft, a butt cap, and riveted langets under the head.
static func _pole(k: Dictionary, xf: Transform3D, L: float, col := ASH, r := 0.018) -> void:
	_haft(k, xf, 0.02, L, r * 1.05, r, col)
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.0, IRON], [r * 0.5, 0.012], [r * 1.25, 0.04], [r * 1.25, 0.085], [r * 1.05, 0.09]], Vector3.ZERO, 12)
		_langets(t, L - 0.42, L - 0.02, r))


static func g_spear(k: Dictionary, xf: Transform3D, L := 2.05) -> void:
	var s := L - 0.36
	_pole(k, xf, s + 0.04, ASH, 0.016)
	_in(k, "polish", xf, func(t: SurfaceTool):
		var sock := _fin(STEEL_D, F_HAMMER)
		P.lathe(t, [[0.021, s - 0.02, sock], [0.022, s - 0.014], [0.02, s + 0.02], [0.016, s + 0.07], [0.019, s + 0.075], [0.012, s + 0.1]], Vector3.ZERO, 12)
		_blade(t, [[Vector2(0, s + 0.07), 0.012, 0.009, -0.4], [Vector2(0, s + 0.15), 0.036, 0.007, -0.7], [Vector2(0, s + 0.26), 0.022, 0.005, -0.7], [Vector2(0, s + 0.33), 0.009, 0.0035, -0.4],
				[Vector2(0, L), 0.0, 0.0]], STEEL, 0.12))


static func g_lance(k: Dictionary, xf: Transform3D, L := 3.15) -> void:
	_in(k, "paint", xf, func(t: SurfaceTool):
		var red := Color(0.72, 0.1, 0.1)
		var white := Color(0.93, 0.91, 0.85)
		var prof := [[0.0, 0.0, red], [0.03, 0.0], [0.042, 0.04], [0.05, 0.22], [0.026, 0.3, LEATHER], [0.024, 0.52]]
		var n := 10
		for i in n + 1:   # the painted shaft, in bands, tapering to the tip
			var y := lerpf(0.86, L - 0.12, float(i) / n)
			prof.append([lerpf(0.05, 0.017, float(i) / n), y, red if i % 2 == 0 else white])
		P.lathe(t, prof, Vector3.ZERO, 14))
	_in(k, "polish", xf, func(t: SurfaceTool):
		# the vamplate (a steel cone guarding the hand) and the blunted coronel at the tip
		P.lathe(t, [[0.03, 0.5, STEEL_D], [0.16, 0.58, STEEL], [0.15, 0.6], [0.052, 0.86], [0.03, 0.86, STEEL_D], [0.03, 0.56]], Vector3.ZERO, 22)
		P.lathe(t, [[0.019, L - 0.13, STEEL], [0.026, L - 0.06], [0.03, L - 0.03], [0.0, L - 0.035]], Vector3.ZERO, 10)
		for j in 3:
			var a := TAU * j / 3.0
			_spike(t, Vector3(cos(a) * 0.02, L - 0.035, sin(a) * 0.02), Vector3(cos(a) * 0.25, 1.0, sin(a) * 0.25), 0.009, 0.035, STEEL))


static func g_poleaxe(k: Dictionary, xf: Transform3D, L := 1.9) -> void:
	var s := L - 0.3
	_pole(k, xf, s + 0.05, OAK, 0.019)
	_in(k, "polish", xf, func(t: SurfaceTool):
		var edge := []
		for i in 11:
			var a := lerpf(-1.0, 1.0, i / 10.0)
			edge.append(Vector2(0.18 - 0.035 * a * a, s - a * 0.115))
		_bit(t, [[Vector2(0.012, s + 0.05), Vector2(0.012, s - 0.05)], [Vector2(0.06, s + 0.043), Vector2(0.06, s - 0.043)], edge], [0.019, 0.013])
		P.sb(t, Vector3(-0.06, s, 0), Vector3(0.07, 0.06, 0.055), 0.008, _fin(STEEL_D, F_HAMMER), Basis(), 2)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_spike(t, Vector3(-0.094, s + q.x * 0.015, q.y * 0.014), Vector3.LEFT, 0.013, 0.02, STEEL)
		_blade(t, [[Vector2(0, s + 0.04), 0.013, 0.013], [Vector2(0, s + 0.18), 0.01, 0.01], [Vector2(0, L), 0.0, 0.0]], STEEL, 0.05))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, s, 0), Vector3(0.062, 0.11, 0.054), 0.01, _fin(IRON, F_HAMMER), Basis(), 2)
		P.lathe(t, [[0.02, s - 0.5, IRON], [0.06, s - 0.495], [0.06, s - 0.485], [0.02, s - 0.48]], Vector3.ZERO, 16))   # the rondel


static func g_halberd(k: Dictionary, xf: Transform3D, L := 2.15) -> void:
	var s := L - 0.45
	_pole(k, xf, s + 0.06, ASH, 0.019)
	_in(k, "polish", xf, func(t: SurfaceTool):
		# a broad crescent blade, a hooked fluke behind it, a long spike above
		var edge := []
		for i in 13:
			var a := lerpf(-1.0, 1.0, i / 12.0)
			edge.append(Vector2(0.245 - 0.085 * a * a - 0.01 * a, s - a * 0.2))
		_bit(t, [[Vector2(0.012, s + 0.07), Vector2(0.012, s - 0.08)], [Vector2(0.07, s + 0.06), Vector2(0.07, s - 0.07)], edge], [0.017, 0.012])
		_blade(t, [[Vector2(-0.02, s + 0.02), 0.03, 0.012], [Vector2(-0.1, s + 0.0), 0.02, 0.008], [Vector2(-0.16, s - 0.05), 0.012, 0.006], [Vector2(-0.17, s - 0.12), 0.0, 0.0]], STEEL, 0.06)
		_blade(t, [[Vector2(0, s + 0.05), 0.018, 0.012, -0.3], [Vector2(0, s + 0.2), 0.014, 0.009, -0.3], [Vector2(0, L), 0.0, 0.0]], STEEL, 0.1))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.sb(t, Vector3(0, s, 0), Vector3(0.062, 0.17, 0.054), 0.01, _fin(IRON, F_HAMMER), Basis(), 2))


# The demon's pitchfork, made wicked (Ted, Nov 29): a black haft twisted like a rope with embers glowing in
# its grooves, a clawed socket with two horns, three wavy flame-bladed tines, barbed, their edges red hot,
# and a tail's spade for a butt.
static func g_pitchfork(k: Dictionary, xf: Transform3D, L := 1.75) -> void:
	var s := L - 0.44
	var black := _fin(Color(0.13, 0.115, 0.12), F_SCALE)
	var ember := _fin(Color(0.5, 0.09, 0.03), 0.17)   # (in the haft's grooves: a low glow)
	var hot := _fin(Color(0.92, 0.3, 0.06), F_EMBER)
	_in(k, "iron", xf, func(t: SurfaceTool):
		_twisted(t, 0.07, s - 0.02, 0.021, 0.019, 9.0, 3, black, ember)
		# the socket: a ringed collar, four claws gripping down the haft, an ember set in each face
		P.lathe(t, [[0.02, s - 0.07, black], [0.03, s - 0.062], [0.03, s - 0.045], [0.024, s - 0.038], [0.024, s - 0.008], [0.032, s], [0.032, s + 0.016], [0.022, s + 0.03], [0.02, s + 0.06]], Vector3.ZERO, 14)
		for j in 4:
			var a := TAU * (j + 0.5) / 4.0
			var d := Vector3(cos(a), 0, sin(a))
			CP._tube(t, [d * 0.026 + Vector3(0, s - 0.05, 0), d * 0.036 + Vector3(0, s - 0.09, 0), d * 0.031 + Vector3(0, s - 0.15, 0), d * 0.017 + Vector3(0, s - 0.2, 0)],
					[0.009, 0.0085, 0.006, 0.0008], black, 6)
		for sz: float in [-1.0, 1.0]:
			_into(t, _aim(Z * sz, Vector3(0, s - 0.023, sz * 0.021)), func(tt: SurfaceTool):
				P.lathe(tt, [[0.009, 0.0, hot], [0.0065, 0.004], [0.0, 0.0055]], Vector3.ZERO, 8))
		# the fork: a bat-winged crossbar, three flame-bladed tines
		for sx: float in [-1.0, 1.0]:
			_bar(t, [[Vector3(0, s + 0.045, 0), 0.02, 0.014], [Vector3(sx * 0.06, s + 0.052, 0), 0.016, 0.012], [Vector3(sx * 0.11, s + 0.085, 0), 0.013, 0.01]], black, Vector3.UP)
		for e: Array in [[0.0, 0.0], [-1.0, 0.0], [1.0, 0.0]]:
			var sx: float = e[0]
			var sts := []
			var n := 14
			for i in n + 1:
				var u := float(i) / n
				var c: Vector2
				if sx == 0.0:
					c = Vector2(0.0, lerpf(s + 0.05, L, u))
				else:   # out along the crossbar, then up: a bent line
					var p0 := Vector2(sx * 0.09, s + 0.06)
					var p1 := Vector2(sx * 0.175, s + 0.1)
					var p2 := Vector2(sx * 0.12, L - 0.05)
					c = p0.lerp(p1, u).lerp(p1.lerp(p2, u), u)
				# the flame's waver, growing toward the point
				c.x += 0.016 * sin(u * TAU * 1.75 + (0.0 if sx == 0.0 else 1.2)) * smoothstep(0.08, 0.5, u) * (1.0 if sx <= 0.0 else -1.0)
				var w := 0.0185 * (1.0 - 0.45 * u) * (1.0 - smoothstep(0.86, 1.0, u)) * (1.0 + 0.25 * sin(u * TAU * 3.5))
				if i == n:
					w = 0.0
				sts.append([c, w, 0.0075 * (1.0 - 0.5 * u), -0.5])
			_blade(t, sts, black, 0.12, 0, hot)
			# barbs, swept back from under each point
			var tip: Vector2 = sts[n][0]
			var back: Vector2 = ((sts[n - 3][0] as Vector2) - tip).normalized()
			var across := Vector2(-back.y, back.x)
			var root: Vector2 = sts[n - 2][0]
			for sb2: float in [-1.0, 1.0]:
				_wedge(t, [root + across * sb2 * 0.004, root + back * 0.03 + across * sb2 * 0.006, root + back * 0.075 + across * sb2 * 0.034, root + back * 0.012 + across * sb2 * 0.012],
						[0.004, 0.004, 0.0, 0.002], hot.lerp(black, 0.45), 0.0045)
		# the butt: the spade of a devil's tail
		_twisted(t, 0.045, 0.075, 0.012, 0.021, 0.3, 3, black, ember)
		_blade(t, [[Vector2(0, 0.085), 0.008, 0.007], [Vector2(0, 0.06), 0.012, 0.007], [Vector2(0, 0.045), 0.034, 0.006], [Vector2(0, 0.02), 0.016, 0.004], [Vector2(0, 0.0), 0.0, 0.0]], black, 0.15, 0, hot))
	_in(k, "paint", xf, func(t: SurfaceTool):
		# two horns sweeping out of the socket
		var bone := Color(0.8, 0.74, 0.6)
		for sx: float in [-1.0, 1.0]:
			var base := Vector3(sx * 0.022, s + 0.008, 0)
			CP._tube(t, [base, base + Vector3(sx * 0.045, -0.012, 0), base + Vector3(sx * 0.085, -0.004, 0), base + Vector3(sx * 0.105, 0.03, 0), base + Vector3(sx * 0.098, 0.066, 0)],
					[0.0125, 0.012, 0.0095, 0.006, 0.0008], bone, 8)
			for j in 3:   # growth rings near the root
				P.tube(t, P.arc(base + Vector3(sx * (0.012 + j * 0.014), -0.003 - j * 0.003, 0), Vector3.UP, Z, 0.0128 - j * 0.0006, 0.0, TAU, 8), 0.0016, bone.darkened(0.3), 4))


# The devil's blade (Ted, Dec 1: "now we have 2 angel weapons and only 1 demon weapon... Some wicked blade/dagger,
# similar in style to the trident"): a long flame-bladed dagger of the pitchfork's black iron, its wavering edges
# red hot, two hooked barbs above the guard; the guard a pair of ram's horns, curling up, an ember eye between
# them; a twisted grip with embers in its grooves; a clawed foot for a pommel, clutching a live coal.
static func g_demon_blade(k: Dictionary, xf: Transform3D, L := 1.02) -> void:
	var black := _fin(Color(0.13, 0.115, 0.12), F_SCALE)
	var ember := _fin(Color(0.5, 0.09, 0.03), 0.17)
	var hot := _fin(Color(0.92, 0.3, 0.06), F_EMBER)
	var g := 0.29   # the guard's height
	_in(k, "iron", xf, func(t: SurfaceTool):
		var sts := []
		var n := 26
		for i in n + 1:
			var u := float(i) / n
			var wav := sin(u * TAU * 2.6) * 0.017 * smoothstep(0.02, 0.2, u) * (1.0 - 0.45 * u)
			var w := 0.041 * (1.0 - 0.5 * u) * (1.0 - smoothstep(0.84, 1.0, u)) * (1.0 + 0.1 * sin(u * TAU * 5.2 + 0.8))
			sts.append([Vector2(wav, lerpf(g + 0.02, L, u)), 0.0 if i == n else w, 0.0095 * (1.0 - 0.55 * u), -0.35])
		_blade(t, sts, black, 0.16, 0, hot)
		# a vein of fire down its middle, broken
		for sz: float in [-1.0, 1.0]:
			for i in range(2, n - 8, 2):
				var a: Vector2 = sts[i][0]
				var b: Vector2 = sts[i + 1][0]
				_bar(t, [[Vector3(a.x, a.y, sz * 0.0098), 0.0012, 0.0016], [Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, sz * 0.0102), 0.0034, 0.002], [Vector3(b.x, b.y, sz * 0.0092), 0.001, 0.0014]], hot)
		# the barbs: hooks standing out of each edge above the guard, raked forward
		for sx: float in [-1.0, 1.0]:
			_wedge(t, [Vector2(sx * 0.03, g + 0.06), Vector2(sx * 0.074, g + 0.094), Vector2(sx * 0.092, g + 0.16), Vector2(sx * 0.062, g + 0.118), Vector2(sx * 0.034, g + 0.112)],
					[0.0075, 0.005, 0.0, 0.004, 0.0065], hot.lerp(black, 0.5), 0.0085)
			_wedge(t, [Vector2(sx * 0.03, g + 0.15), Vector2(sx * 0.056, g + 0.176), Vector2(sx * 0.064, g + 0.222), Vector2(sx * 0.032, g + 0.186)],
					[0.0065, 0.004, 0.0, 0.0055], hot.lerp(black, 0.5), 0.0075)
		# the guard's heart: a scowling boss, a spine up and down the blade's root
		_wedge(t, [Vector2(-0.05, g + 0.012), Vector2(-0.022, g + 0.04), Vector2(0.0, g + 0.085), Vector2(0.022, g + 0.04), Vector2(0.05, g + 0.012), Vector2(0.024, g - 0.03), Vector2(0.0, g - 0.048), Vector2(-0.024, g - 0.03)],
				[0.008, 0.013, 0.005, 0.013, 0.008, 0.013, 0.01, 0.013], black, 0.021)
		for sz: float in [-1.0, 1.0]:
			_into(t, _aim(Z * sz, Vector3(0, g + 0.004, sz * 0.0195)), func(tt: SurfaceTool):
				P.lathe(tt, [[0.0155, 0.0, black], [0.0165, 0.004], [0.013, 0.006]], Vector3.ZERO, 14, Vector2(1.5, 0.8))
				P.lathe(tt, [[0.0125, 0.003, hot], [0.009, 0.0075], [0.0, 0.009]], Vector3.ZERO, 14, Vector2(1.5, 0.75)))
			_bar(t, [[Vector3(0, g - 0.007, sz * 0.027), 0.0012, 0.0012], [Vector3(0, g + 0.015, sz * 0.027), 0.0012, 0.0012]], black)   # (its slit pupil)
		# the grip, twisted
		_twisted(t, 0.088, g - 0.03, 0.0165, 0.0178, 4.0, 3, black, ember)
		_shut(t, [[0.017, g - 0.052, black], [0.023, g - 0.046], [0.023, g - 0.036], [0.017, g - 0.03]], Vector3.ZERO, 14, 1)   # (its top is the grip's own end)
		# the foot: four talons closed on a coal (its band traced upward, so it faces out)
		_shut(t, [[0.016, 0.074, black], [0.0225, 0.082], [0.0225, 0.09], [0.016, 0.098]], Vector3.ZERO, 14)
		for j in 4:
			var a := TAU * (j + 0.5) / 4.0
			var d := Vector3(cos(a), 0, sin(a))
			CP._tube(t, [d * 0.012 + Vector3(0, 0.08, 0), d * 0.031 + Vector3(0, 0.07, 0), d * 0.0345 + Vector3(0, 0.046, 0), d * 0.025 + Vector3(0, 0.016, 0), d * 0.007 + Vector3(0, 0.0, 0)],
					[0.0085, 0.009, 0.0078, 0.0055, 0.0008], black, 8)
			P.blob(t, d * 0.0335 + Vector3(0, 0.047, 0), Vector3.ONE * 0.0095, black, 0.0, 0.0, Color(-1, 0, 0), 5)
		P.blob(t, Vector3(0, 0.014, 0), Vector3(0.024, 0.026, 0.024), hot, 0.12, 2.0, Color(-1, 0, 0), 6))
	_in(k, "paint", xf, func(t: SurfaceTool):
		var bone := Color(0.8, 0.74, 0.6)
		for sx: float in [-1.0, 1.0]:   # the guard's horns: out, down a little, then curling up and in toward the blade
			var pts := []
			var rad := []
			for i in 13:
				var u := i / 12.0
				var a := -0.5 + u * 3.5
				pts.append(Vector3(sx * (0.032 + 0.118 * sin(minf(u * 1.5, 1.0) * PI * 0.5) - 0.034 * pow(maxf(u - 0.55, 0.0) / 0.45, 2.0)), g + 0.002 - 0.022 * sin(a * 0.9) * (1.0 - u) + 0.115 * pow(u, 2.2), 0.0))
				rad.append(lerpf(0.0155, 0.0008, pow(u, 1.25)))
			CP._tube(t, pts, rad, bone, 10)
			for i in range(1, 9):   # growth rings
				var d: Vector3 = (pts[i + 1] - pts[i - 1]).normalized()
				P.tube(t, P.arc(pts[i], d.cross(Z), Z, float(rad[i]) * 1.03, 0.0, TAU, 10), 0.0015, bone.darkened(0.35), 4))


# A wing of gilded feathers in the xy plane, spread out to the side `sx` from `root`.
static func _wing(st: SurfaceTool, root: Vector2, sx: float, span: float, col: Color) -> void:
	for i in 6:
		var u := i / 5.0
		var ang := -0.12 + u * 0.95          # the long outer feather nearly level, the inner ones rising
		var d := Vector2(cos(ang) * sx, sin(ang))
		var nn := Vector2(-d.y, d.x) * sx
		var len := span * (1.0 - 0.5 * u)
		var wid := span * 0.1 * (1.0 - 0.25 * u)
		var o := root + Vector2(sx * span * 0.07 * (1.0 - u), 0.0)
		_wedge(st, [o, o + d * len * 0.3 + nn * wid, o + d * len * 0.8 + nn * wid * 0.8, o + d * len, o + d * len * 0.75 - nn * wid * 0.7, o + d * len * 0.3 - nn * wid],
				[0.0035, 0.003, 0.002, 0.0, 0.002, 0.003], col.lightened(0.06 * i), 0.0036 + 0.0013 * i)
		# its quill
		_bar(st, [[Vector3(o.x, o.y, 0), 0.0022, 0.0046 + 0.0013 * i], [Vector3(o.x + d.x * len * 0.85, o.y + d.y * len * 0.85, 0), 0.001, 0.0028 + 0.0008 * i]], col.darkened(0.18), Vector3(nn.x, nn.y, 0))
	# the shoulder, over their roots
	_wedge(st, [root + Vector2(-sx * 0.006, -0.016), root + Vector2(sx * span * 0.2, -0.014), root + Vector2(sx * span * 0.26, 0.004), root + Vector2(sx * span * 0.12, 0.03), root + Vector2(-sx * 0.006, 0.03)],
			[0.011, 0.008, 0.006, 0.008, 0.011], col.lightened(0.12), 0.0135)


# The light round an angel's blade: a sheet in its plane from y0 to y1, `w` to each side.
static func _aura(k: Dictionary, xf: Transform3D, y0: float, y1: float, w: float) -> void:
	_in(k, "aura", xf, func(t: SurfaceTool):
		_q4(t, Vector3(-w, y0, 0), Vector3(-w, y1, 0), Vector3(w, y1, 0), Vector3(w, y0, 0), Color.WHITE, Z, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)))


# A line of made-up holy letters: small raised strokes from y0 to y1 on a blade's flat at z (both faces).
static func _inscription(t: SurfaceTool, y0: float, y1: float, z: float, col: Color) -> void:
	# each glyph: strokes [x, y, long, turn] inside a cell 0.012 wide and 0.02 tall
	var glyphs := [
		[[0.0, 0.0, 0.017, 0.0], [0.0, 0.003, 0.009, PI * 0.5]],
		[[-0.003, 0.0, 0.016, 0.3], [0.003, 0.0, 0.016, -0.3]],
		[[0.0, 0.004, 0.009, 0.8], [0.0, 0.004, 0.009, -0.8], [0.0, -0.005, 0.007, 0.0]],
		[[-0.0035, 0.0, 0.016, 0.0], [0.0035, 0.0, 0.016, 0.0], [0.0, 0.0, 0.007, PI * 0.5]],
		[[0.0, 0.0, 0.017, 0.0], [0.002, 0.005, 0.007, -0.9], [0.002, -0.003, 0.007, 0.9]],
		[[0.0, 0.005, 0.007, PI * 0.5], [0.0, -0.005, 0.007, PI * 0.5], [0.0, 0.0, 0.01, 0.6]],
		[[0.0, 0.0, 0.012, 0.78], [0.0, 0.0, 0.012, -0.78]],
	]
	var n := int((y1 - y0) / 0.027)
	for i in n:
		var cy := lerpf(y0, y1, (i + 0.5) / n)
		for st: Array in glyphs[(i * 3 + i / 4) % glyphs.size()]:
			for sz: float in [-1.0, 1.0]:
				P.hbox(t, Vector3(float(st[0]) * sz, cy + float(st[1]), z * sz), Vector3(0.0019, float(st[2]), 0.0012), col, Basis(Z, float(st[3]) * sz))
		if i < n - 1:   # a dot between words
			for sz: float in [-1.0, 1.0]:
				P.hbox(t, Vector3(0, cy + 0.0135, z * sz), Vector3(0.0022, 0.0022, 0.0012), col, Basis(Z, PI * 0.25))


# The angels' answer to the pitchfork (Ted: "should we have an angel weapon too?"): a seraph's sword. A bright
# blade in its own soft golden light, an inscription down it, a cross-guard of two gilded wings round a blue
# stone, a grip of white leather, and a halo for a pommel.
static func g_angel_sword(k: Dictionary, xf: Transform3D, L := 1.28) -> void:
	var y0 := 0.3
	var bl := L - y0
	var hw := 0.034
	var bright := Color(0.97, 0.96, 0.9)
	var gilt := Color(1.0, 0.8, 0.3)
	_in(k, "polish", xf, func(t: SurfaceTool):
		_bar(t, [[Vector3(0, y0 - 0.012, 0), hw + 0.0006, 0.009], [Vector3(0, y0 + 0.046, 0), hw + 0.0006, 0.0088]], bright.darkened(0.12))
		_blade(t, [[Vector2(0, y0 + 0.02), hw, 0.0082, 0.0], [Vector2(0, y0 + bl * 0.62), hw * 0.86, 0.0072, 0.0], [Vector2(0, y0 + bl * 0.88), hw * 0.6, 0.0055, 0.0],
				[Vector2(0, y0 + bl * 0.965), hw * 0.34, 0.004, 0.0], [Vector2(0, L), 0.0, 0.0]], bright, 0.34))
	_in(k, "holy", xf, func(t: SurfaceTool):
		_inscription(t, y0 + 0.075, y0 + bl * 0.6, 0.0079, Color(1.0, 0.86, 0.45))
		# the halo: a ring for a pommel, on a short stem
		P.tube(t, P.arc(Vector3(0, 0.043, 0), Vector3.RIGHT, Vector3.UP, 0.036, 0.0, TAU, 28), 0.0068, Color(1.0, 0.88, 0.5), 8))
	_in(k, "gold", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.009, 0.08, gilt], [0.013, 0.086], [0.0165, 0.094], [0.0165, 0.1], [0.013, 0.104]], Vector3.ZERO, 12)
		for sx: float in [-1.0, 1.0]:
			_wing(t, Vector2(sx * 0.02, y0 - 0.02), sx, 0.165, gilt)
		# the heart of the guard, and a collar under it
		P.sb(t, Vector3(0, y0 - 0.014, 0), Vector3(0.05, 0.044, 0.03), 0.008, gilt, Basis(), 2)
		P.lathe(t, [[0.0155, y0 - 0.046, gilt], [0.019, y0 - 0.043], [0.019, y0 - 0.037], [0.0155, y0 - 0.034]], Vector3.ZERO, 12)
		for y: float in [0.112, (0.104 + y0 - 0.046) * 0.5, y0 - 0.052]:   # gold wire risers on the grip
			P.tube(t, P.arc(Vector3(0, y, 0), Vector3.RIGHT, Z, 0.0162, 0.0, TAU, 12), 0.0021, gilt, 5))
	_in(k, "paint", xf, func(t: SurfaceTool):
		for sz: float in [-1.0, 1.0]:   # a blue stone in each face of the guard
			_into(t, _aim(Z * sz, Vector3(0, y0 - 0.014, sz * 0.0148)), func(tt: SurfaceTool):
				P.lathe(tt, [[0.0125, 0.0, Color(0.1, 0.3, 0.85)], [0.0105, 0.004], [0.006, 0.0068, Color(0.35, 0.6, 1.0)], [0.0, 0.0078]], Vector3.ZERO, 12, Vector2(1.0, 1.3))))
	_wrap(k, xf, 0.105, y0 - 0.047, 0.0135, Color(0.93, 0.91, 0.86), 0.0085)
	_aura(k, xf, y0 - 0.01, L + 0.045, hw + 0.075)


# And a seraph's spear: a white shaft bound in a spiral of gold, a leaf blade in the sword's light, and at its foot
# the wings and the halo (Ted, Dec 1: at the blade "they'd get in the way? Can we try them at the base").
static func g_angel_spear(k: Dictionary, xf: Transform3D, L := 2.1) -> void:
	var s := L - 0.42
	var gilt := Color(1.0, 0.8, 0.3)
	var bright := Color(0.97, 0.96, 0.9)
	_haft(k, xf, 0.03, s + 0.03, 0.0172, 0.016, Color(0.93, 0.91, 0.85))
	_in(k, "gold", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.0, gilt], [0.008, 0.004], [0.013, 0.022], [0.017, 0.05], [0.024, 0.06], [0.024, 0.07], [0.018, 0.08], [0.018, 0.13], [0.024, 0.136], [0.024, 0.146], [0.0185, 0.156]], Vector3.ZERO, 14)
		var pts := []
		for i in 97:   # the spiral binding
			var u := i / 96.0
			var a := u * TAU * 8.0
			pts.append(Vector3(cos(a) * 0.0172, lerpf(0.165, s - 0.05, u), sin(a) * 0.0172))
		P.tube(t, pts, 0.0026, gilt, 4)
		P.lathe(t, [[0.017, s - 0.05, gilt], [0.023, s - 0.042], [0.023, s - 0.03], [0.019, s - 0.02], [0.019, s + 0.03], [0.024, s + 0.036], [0.024, s + 0.046], [0.014, s + 0.075], [0.011, s + 0.1]], Vector3.ZERO, 14)
		for sx: float in [-1.0, 1.0]:
			_wing(t, Vector2(sx * 0.016, 0.1), sx, 0.13, gilt)
			_bar(t, [[Vector3(sx * 0.014, 0.03, 0), 0.0035, 0.003], [Vector3(sx * 0.048, 0.03, 0), 0.0025, 0.0025]], gilt, Vector3.UP))   # (what holds the halo)
	_in(k, "holy", xf, func(t: SurfaceTool):
		P.tube(t, P.arc(Vector3(0, 0.03, 0), Vector3.RIGHT, Z, 0.05, 0.0, TAU, 28), 0.0058, Color(1.0, 0.88, 0.5), 8))   # a halo round its foot
	_in(k, "polish", xf, func(t: SurfaceTool):
		_blade(t, [[Vector2(0, s + 0.08), 0.011, 0.008, -0.4], [Vector2(0, s + 0.18), 0.04, 0.007, -0.7], [Vector2(0, s + 0.3), 0.026, 0.005, -0.7], [Vector2(0, s + 0.38), 0.011, 0.0035, -0.4],
				[Vector2(0, L), 0.0, 0.0]], bright, 0.12))
	_aura(k, xf, s + 0.06, L + 0.04, 0.105)


static func g_scythe(k: Dictionary, xf: Transform3D, L := 1.65) -> void:
	_in(k, "haft", xf, func(t: SurfaceTool):
		var pts := []
		var radii := []
		for i in 17:
			var u := i / 16.0
			pts.append(Vector3(0.07 * sin(u * 5.0) * (1.0 - u), L * u, 0.0))
			radii.append(lerpf(0.021, 0.017, u))
		_pipe(t, pts, radii, ASH, 12)
		for hy: float in [L * 0.36, L * 0.62]:   # the two handles
			var hx := 0.07 * sin(hy / L * 5.0) * (1.0 - hy / L)
			_pipe(t, [Vector3(hx, hy, 0), Vector3(hx + 0.04, hy + 0.002, 0), Vector3(hx + 0.07, hy + 0.012, 0), Vector3(hx + 0.088, hy + 0.045, 0), Vector3(hx + 0.09, hy + 0.1, 0)],
					[0.015, 0.015, 0.0155, 0.017, 0.018], OAK, 10))
	_in(k, "polish", xf, func(t: SurfaceTool):
		var sts := []
		for u: float in [0.0, 0.1, 0.22, 0.36, 0.5, 0.64, 0.77, 0.88, 0.95, 1.0]:
			sts.append([Vector2(0.02 + 0.74 * u, L - 0.03 - 0.3 * u * u), 0.05 * (1.0 - 0.5 * u) * (1.0 - smoothstep(0.85, 1.0, u)), 0.006 * (1.0 - 0.5 * u)])
		_blade(t, sts, STEEL, 0.12, 1))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.02, L - 0.1, _fin(IRON, F_HAMMER)], [0.025, L - 0.09], [0.025, L - 0.01], [0.0, L]], Vector3.ZERO, 12)
		for hy: float in [L * 0.36, L * 0.62]:   # the iron bands that hold the handles
			var hx := 0.07 * sin(hy / L * 5.0) * (1.0 - hy / L)
			P.lathe(t, [[0.0195, -0.012, IRON], [0.0225, -0.009], [0.0225, 0.009], [0.0195, 0.012]], Vector3(hx, hy, 0), 12))


static func g_longbow(k: Dictionary, xf: Transform3D, L := 1.8) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		var pts := []
		var radii := []
		for i in 21:
			var a := lerpf(-1.0, 1.0, i / 20.0)
			pts.append(Vector3(0.23 * (1.0 - a * a), L * 0.5 + a * L * 0.5, 0.0))
			radii.append(lerpf(0.017, 0.007, absf(a)))
		CP._tube(t, pts, radii, Color(0.62, 0.42, 0.22), 10))
	_in(k, "cloth", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.019, -0.075, LEATHER], [0.021, -0.07], [0.021, 0.07], [0.019, 0.075]], Vector3(0.23, L * 0.5, 0), 10)
		P.tube(t, [Vector3(0.004, 0.012, 0), Vector3(0.004, L - 0.012, 0)], 0.0028, Color(0.9, 0.86, 0.74), 6)   # the string
		for y: float in [0.012, L - 0.012]:
			_shut(t, [[0.009, -0.012, Color(0.2, 0.17, 0.14)], [0.011, 0.0], [0.006, 0.014]], Vector3(0.0035, y, 0), 8))   # horn nocks


# An arrow standing on its head: L long, fletched at the top.
static func g_arrow(k: Dictionary, xf: Transform3D, L := 0.7, col := Color(0.8, 0.15, 0.12)) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		P.tube(t, [Vector3(0, 0.03, 0), Vector3(0, L, 0)], 0.0055, ASH, 6))
	_in(k, "polish", xf, func(t: SurfaceTool):
		_blade(t, [[Vector2(0, 0.045), 0.011, 0.004], [Vector2(0, 0.03), 0.014, 0.005], [Vector2(0, 0.0), 0.0, 0.0]], STEEL, 0.05))
	_in(k, "flat", xf, func(t: SurfaceTool):
		for j in 3:
			_into(t, Transform3D(Basis(Vector3.UP, TAU * j / 3.0), Vector3.ZERO), func(tt: SurfaceTool):
				var pts := [Vector3(0.005, L - 0.14, 0), Vector3(0.03, L - 0.12, 0), Vector3(0.03, L - 0.04, 0), Vector3(0.005, L - 0.015, 0)]
				P.grp(tt)
				CP._quad(tt, pts[0], pts[1], pts[2], pts[3], col if j == 0 else Color(0.93, 0.9, 0.82), Z)
				P.grp0(tt)))


# A crossbow as it lies: the tiller along z (the bow end at -z), the steel bow across.
static func g_crossbow(k: Dictionary, xf: Transform3D) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		_bar(t, [[Vector3(0, 0.085, 0.42), 0.03, 0.05], [Vector3(0, 0.09, 0.2), 0.026, 0.038], [Vector3(0, 0.1, -0.1), 0.024, 0.028], [Vector3(0, 0.105, -0.4), 0.022, 0.024]], OAK)
		P.sb(t, Vector3(0, 0.134, 0.06), Vector3(0.05, 0.02, 0.07), 0.006, Color(0.9, 0.86, 0.74), Basis(), 2))   # the bone nut
	_in(k, "polish", xf, func(t: SurfaceTool):
		var pts := []
		var radii := []
		for i in 13:
			var a := lerpf(-1.0, 1.0, i / 12.0)
			pts.append(Vector3(a * 0.42, 0.105, -0.39 + 0.12 * a * a))
			radii.append(lerpf(0.016, 0.008, absf(a)))
		CP._tube(t, pts, radii, STEEL_D, 8))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.tube(t, P.arc(Vector3(0, 0.105, -0.44), Vector3.RIGHT, Vector3(0, 0, -1), 0.055, 0.0, PI, 8), 0.007, IRON, 6)   # the stirrup
		_bar(t, [[Vector3(0, 0.05, 0.02), 0.006, 0.006], [Vector3(0, 0.02, 0.16), 0.006, 0.005], [Vector3(0, 0.018, 0.34), 0.005, 0.004]], IRON)   # the trigger
		P.hbox(t, Vector3(0, 0.106, -0.38), Vector3(0.07, 0.05, 0.03), IRON))
	_in(k, "cloth", xf, func(t: SurfaceTool):
		P.tube(t, [Vector3(-0.42, 0.108, -0.27), Vector3(0, 0.125, 0.045), Vector3(0.42, 0.108, -0.27)], 0.003, Color(0.9, 0.86, 0.74), 6))   # spanned
	g_arrow(k, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.135, -0.5)), 0.5)


static func g_quiver(k: Dictionary, xf: Transform3D) -> void:
	_in(k, "cloth", xf, func(t: SurfaceTool):
		var tan := Color(0.5, 0.3, 0.16)
		P.lathe(t, [[0.0, 0.0, tan.darkened(0.2)], [0.075, 0.0], [0.085, 0.015, tan], [0.092, 0.3], [0.1, 0.58], [0.105, 0.6, LEATHER], [0.105, 0.64], [0.095, 0.64], [0.09, 0.3, tan.darkened(0.4)], [0.0, 0.3]], Vector3.ZERO, 16)
		P.lathe(t, [[0.09, 0.1, LEATHER], [0.094, 0.105], [0.094, 0.14], [0.09, 0.145]], Vector3.ZERO, 16)
		P.tube(t, P.arc(Vector3(0.0955, 0.36, 0), Vector3.RIGHT, Vector3.UP, 0.212, -1.67, 1.67, 12), 0.011, LEATHER, 6))   # the strap, both ends in its side
	for i in 8:
		var a := TAU * i / 8.0 + 0.3
		var r := 0.05 if i % 2 == 0 else 0.022
		var lean := Vector3(cos(a) * 0.09, 1.0, sin(a) * 0.09)
		var at := Vector3(cos(a) * r, 0.14, sin(a) * r)
		var b := _aim(lean, at).basis * Basis(Vector3.UP, i * 1.3)
		g_arrow(k, xf * Transform3D(b, at), 0.7 + 0.04 * CP._h(i * 2.3), [Color(0.8, 0.15, 0.12), Color(0.15, 0.35, 0.7), Color(0.2, 0.5, 0.25)][i % 3])


# A round shield lying face up: painted boards, an iron rim and boss.
static func g_shield_round(k: Dictionary, xf: Transform3D, r := 0.42) -> void:
	_in(k, "paint", xf, func(t: SurfaceTool):
		var red := Color(0.62, 0.12, 0.1)
		var cream := Color(0.9, 0.85, 0.7)
		P.lathe(t, [[r * 0.97, 0.03, red], [r * 0.72, 0.06, cream], [r * 0.6, 0.072, red], [r * 0.28, 0.095]], Vector3.ZERO, 30))
	_in(k, "wood", xf, func(t: SurfaceTool):
		P.lathe(t, [[0.0, 0.03, OAK_D], [r * 0.2, 0.035], [r * 0.95, 0.0]], Vector3.ZERO, 30)
		for j in 5:   # the seams between its boards
			P.hbox(t, Vector3((j - 2) * r * 0.36 + 0.03, 0.062 - absf(j - 2) * 0.012, 0), Vector3(0.006, 0.003, r * (1.7 - 0.3 * absf(j - 2))), red_dark()))
	_in(k, "iron", xf, func(t: SurfaceTool):
		P.lathe(t, [[r * 0.95, 0.0, IRON], [r, 0.012], [r, 0.03], [r * 0.955, 0.038], [r * 0.94, 0.03]], Vector3.ZERO, 30)
		P.lathe(t, [[r * 0.3, 0.092, IRON], [r * 0.27, 0.105, IRON.lightened(0.1)], [r * 0.16, 0.14], [0.0, 0.152]], Vector3.ZERO, 16)
		for j in 10:
			var a := TAU * j / 10.0
			P.lathe(t, [[0.012, 0.0, IRON_D], [0.008, 0.008], [0.0, 0.011]], Vector3(cos(a) * r * 0.85, 0.045, sin(a) * r * 0.85), 6))


static func red_dark() -> Color:
	return Color(0.3, 0.07, 0.06)


# A shape raised off a curved face: `poly` its outline (x, y), zf(x) how high the face is there. Its top stands
# `lift` off the face and a bevel `bev` wide runs down to it all round, so it has clean edges from any side.
static func _emboss(st: SurfaceTool, poly: Array, zf: Callable, lift: float, bev: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var n0 := poly.size()
	for i in n0:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n0]
		var steps := maxi(1, int(ceil((b - a).length() / 0.03)))
		for s in steps:
			pts.append(a.lerp(b, float(s) / steps))
	var area := 0.0
	for i in pts.size():
		area += pts[i].cross(pts[(i + 1) % pts.size()])
	if area < 0.0:
		pts.reverse()
	var n := pts.size()
	var top := func(q: Vector2) -> Vector3:
		return Vector3(q.x, q.y, float(zf.call(q.x)) + lift)
	var idx := Geometry2D.triangulate_polygon(pts)
	P.grp(st)
	for i in range(0, idx.size(), 3):
		CP._tri(st, top.call(pts[idx[i]]), top.call(pts[idx[i + 1]]), top.call(pts[idx[i + 2]]), col, Z)
	# the bevel: each corner of the outline pushed out along its own normal, down on the face
	var foot := []
	for i in n:
		var d0 := (pts[i] - pts[(i + n - 1) % n]).normalized()
		var d1 := (pts[(i + 1) % n] - pts[i]).normalized()
		var nn := (Vector2(d0.y, -d0.x) + Vector2(d1.y, -d1.x)).normalized()
		var q := pts[i] + nn * bev
		foot.append(Vector3(q.x, q.y, float(zf.call(q.x)) + 0.0004))
	P.grp(st)
	for i in n:
		var j := (i + 1) % n
		var d := (pts[j] - pts[i]).normalized()
		var d0 := (pts[i] - pts[(i + n - 1) % n]).normalized()
		if d0.dot(d) < 0.8:   # (a corner in the outline is a crisp edge down the bevel too)
			P.grp(st)
		CP._quad(st, top.call(pts[i]), top.call(pts[j]), foot[j], foot[i], col.darkened(0.14), Vector3(d.y, -d.x, 0.7))
	P.grp0(st)


# A raised ring on a curved face (a halo).
static func _emboss_ring(st: SurfaceTool, c: Vector2, r0: float, r1: float, zf: Callable, lift: float, bev: float, col: Color, n := 48) -> void:
	var at := func(j: int, r: float, up: float) -> Vector3:
		var a := TAU * (j % n) / n
		var q := c + Vector2(cos(a), sin(a)) * r
		return Vector3(q.x, q.y, float(zf.call(q.x)) + up)
	for part in 3:
		P.grp(st)
		for j in n:
			var a := TAU * (j + 0.5) / n
			var out := Vector3(cos(a), sin(a), 0.0)
			if part == 0:
				CP._quad(st, at.call(j, r0, lift), at.call(j + 1, r0, lift), at.call(j + 1, r1, lift), at.call(j, r1, lift), col, Z)
			elif part == 1:
				CP._quad(st, at.call(j, r1, lift), at.call(j + 1, r1, lift), at.call(j + 1, r1 + bev, 0.0004), at.call(j, r1 + bev, 0.0004), col.darkened(0.14), out + Z * 0.7)
			else:
				CP._quad(st, at.call(j, r0, lift), at.call(j + 1, r0, lift), at.call(j + 1, r0 - bev, 0.0004), at.call(j, r0 - bev, 0.0004), col.darkened(0.14), -out + Z * 0.7)
	P.grp0(st)


# One arm of a cross fleury, pointing up from the middle of the cross: half as wide as `a`, `L` long, its end
# opening into two buds and a point. From its right-hand root round to its left.
static func _fleury_arm(a: float, L: float) -> Array:
	var right := [Vector2(a, a), Vector2(a, L - 0.094), Vector2(a + 0.014, L - 0.088), Vector2(a + 0.034, L - 0.092), Vector2(a + 0.05, L - 0.078), Vector2(a + 0.052, L - 0.058),
			Vector2(a + 0.038, L - 0.044), Vector2(a + 0.02, L - 0.046), Vector2(a + 0.008, L - 0.056), Vector2(a + 0.012, L - 0.034), Vector2(0.012, L - 0.01)]
	var out := right.duplicate()
	out.append(Vector2(0.0, L))
	for i in range(right.size() - 1, -1, -1):
		out.append(Vector2(-(right[i] as Vector2).x, (right[i] as Vector2).y))
	return out


# A knight's shield lying face up, its point toward +z: a curved board enamelled blue inside a riveted steel
# rim, and on it (Ted, Nov 29: "something holy") a gilded cross fleury before a halo, raised off the face and
# bevelled. Leather arm straps behind.
static func g_shield_heater(k: Dictionary, xf: Transform3D, w := 0.66, h := 0.86) -> void:
	# built upright (its top at +y, its face toward +z), then laid on its back
	var up := xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	var half := func(y: float) -> float:   # half its width at a height: straight sides, then in to the point
		if y >= h * 0.12:
			return w * 0.5
		return w * 0.5 * (1.0 - pow((h * 0.12 - y) / (h * 0.62), 1.75))
	var zf := func(x: float) -> float:     # the face: curved from side to side
		return 0.018 + 0.05 * (1.0 - pow(x / (w * 0.5), 2.0))
	var ny := 26
	var nx := 14
	var row_y := func(i: int) -> float:
		return h * 0.5 - h * float(i) / ny
	var blue := Color(0.09, 0.2, 0.56)
	_in(k, "paint", up, func(t: SurfaceTool):
		P.grp(t)
		for i in ny:
			for j in nx:
				var q := []
				for e: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
					var y: float = row_y.call(e[0])
					var x: float = lerpf(-1.0, 1.0, float(e[1]) / nx) * float(half.call(y))
					q.append(Vector3(x, y, float(zf.call(x))))
				var tone := blue.lightened(0.07 * (1.0 - absf((j + 0.5) / nx * 2.0 - 1.0)))
				if i == ny - 1:
					CP._tri(t, q[0], q[1], q[2], tone, Z)
				else:
					CP._quad(t, q[0], q[1], q[2], q[3], tone, Z)
		P.grp0(t))
	_in(k, "wood", up, func(t: SurfaceTool):   # its back: boards
		P.grp(t)
		for i in ny:
			for j in nx:
				var q := []
				for e: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
					var y: float = row_y.call(e[0])
					var x: float = lerpf(-1.0, 1.0, float(e[1]) / nx) * float(half.call(y))
					q.append(Vector3(x, y, float(zf.call(x)) - 0.014))
				var tone := OAK.darkened(0.1 * ((j / 2) % 2))
				if i == ny - 1:
					CP._tri(t, q[0], q[1], q[2], tone, -Z)
				else:
					CP._quad(t, q[0], q[1], q[2], q[3], tone, -Z)
		P.grp0(t))
	# round its outline: the top from left to right, down the right side to the point, up the left
	var edge := []
	for j in 8:
		edge.append(Vector2(lerpf(-w * 0.5, w * 0.5, j / 8.0), h * 0.5))
	for i in ny:
		edge.append(Vector2(float(half.call(row_y.call(i))), row_y.call(i)))
	edge.append(Vector2(0.0, -h * 0.5))
	for i in range(ny - 1, 0, -1):
		edge.append(Vector2(-float(half.call(row_y.call(i))), row_y.call(i)))
	var n := edge.size()
	var mid := Vector2(0.0, h * 0.08)
	var inward := []
	for i in n:
		var tg: Vector2 = ((edge[(i + 1) % n] as Vector2) - (edge[(i + n - 1) % n] as Vector2)).normalized()
		var nn := Vector2(-tg.y, tg.x)
		inward.append(nn if nn.dot(mid - (edge[i] as Vector2)) > 0.0 else -nn)
	_in(k, "polish", up, func(t: SurfaceTool):
		var steel := _fin(STEEL_D, F_HAMMER)
		var band := 0.024
		for part in 3:   # the rim's outer wall, its flat, its inner step
			P.grp(t)
			for i in n:
				var j := (i + 1) % n
				var a: Vector2 = edge[i]
				var b: Vector2 = edge[j]
				var ai: Vector2 = a + (inward[i] as Vector2) * band
				var bi: Vector2 = b + (inward[j] as Vector2) * band
				var za := float(zf.call(a.x))
				var zb := float(zf.call(b.x))
				var out2: Vector2 = -((inward[i] as Vector2) + (inward[j] as Vector2))
				if part == 0:
					CP._quad(t, Vector3(a.x, a.y, za - 0.016), Vector3(b.x, b.y, zb - 0.016), Vector3(b.x, b.y, zb + 0.005), Vector3(a.x, a.y, za + 0.005), steel.darkened(0.1), Vector3(out2.x, out2.y, 0))
				elif part == 1:
					CP._quad(t, Vector3(a.x, a.y, za + 0.005), Vector3(b.x, b.y, zb + 0.005), Vector3(bi.x, bi.y, float(zf.call(bi.x)) + 0.006), Vector3(ai.x, ai.y, float(zf.call(ai.x)) + 0.006), steel, Z)
				else:
					CP._quad(t, Vector3(ai.x, ai.y, float(zf.call(ai.x)) + 0.006), Vector3(bi.x, bi.y, float(zf.call(bi.x)) + 0.006), Vector3(bi.x, bi.y, float(zf.call(bi.x)) - 0.001),
							Vector3(ai.x, ai.y, float(zf.call(ai.x)) - 0.001), steel.darkened(0.15), Vector3(-out2.x, -out2.y, 0.3))
		P.grp0(t)
		for i in range(1, n, 3):   # rivets round it
			var q: Vector2 = (edge[i] as Vector2) + (inward[i] as Vector2) * band * 0.5
			_rivet(t, Vector3(q.x, q.y, float(zf.call(q.x)) + 0.0055), Z, 0.0058, STEEL))
	_in(k, "gold", up, func(t: SurfaceTool):
		var gilt := Color(1.0, 0.8, 0.3)
		# a fine gilt line inside the rim, the shield's own shape
		P.grp(t)
		for i in n:
			var j := (i + 1) % n
			var q := []
			for e: Array in [[i, 0.855], [j, 0.855], [j, 0.825], [i, 0.825]]:
				var p: Vector2 = mid + ((edge[e[0]] as Vector2) - mid) * float(e[1])
				q.append(Vector3(p.x, p.y, float(zf.call(p.x)) + 0.0012))
			CP._quad(t, q[0], q[1], q[2], q[3], gilt.darkened(0.1), Z)
		P.grp0(t)
		# the halo, and the cross before it (its foot the long arm)
		var c := Vector2(0.0, h * 0.1)
		_emboss_ring(t, c, 0.088, 0.108, zf, 0.004, 0.003, gilt.darkened(0.06))
		var cross := []
		for q4 in 4:
			var arm := _fleury_arm(0.026, 0.33 if q4 == 2 else 0.2)
			for i in arm.size() - 1:
				cross.append(c + (arm[i] as Vector2).rotated(PI * 0.5 * q4))
		for _pass in 2:   # (corners cut twice: round buds, soft inside corners)
			var cut := []
			for i in cross.size():
				var a: Vector2 = cross[i]
				var b: Vector2 = cross[(i + 1) % cross.size()]
				cut.append(a.lerp(b, 0.25))
				cut.append(a.lerp(b, 0.75))
			cross = cut
		_emboss(t, cross, zf, 0.0085, 0.004, gilt)
		# a boss where the arms meet
		var boss := []
		for j in 8:
			boss.append(c + Vector2(cos(TAU * j / 8.0), sin(TAU * j / 8.0)) * 0.024)
		_emboss(t, boss, zf, 0.013, 0.006, gilt.lightened(0.15)))
	_in(k, "cloth", up, func(t: SurfaceTool):   # behind: the arm strap and the hand grip
		for e: Array in [[0.14, 0.11], [-0.04, 0.085]]:
			var pts := []
			for i in 9:
				var u := i / 8.0
				var x := lerpf(-float(e[1]), float(e[1]), u)
				pts.append(Vector3(x, float(e[0]), float(zf.call(x)) - 0.014 - 0.034 * sin(u * PI)))
			_bar(t, [[pts[0], 0.016, 0.003], [pts[2], 0.016, 0.003], [pts[4], 0.016, 0.003], [pts[6], 0.016, 0.003], [pts[8], 0.016, 0.003]], LEATHER, Vector3.UP))
	_in(k, "iron", up, func(t: SurfaceTool):
		for e: Array in [[0.14, 0.11], [-0.04, 0.085]]:
			for sx: float in [-1.0, 1.0]:
				var x := sx * float(e[1])
				_rivet(t, Vector3(x, float(e[0]), float(zf.call(x)) - 0.0145), -Z, 0.007, IRON))


# ---------------------------------------------------------------- the rack, the target, the catapult's shot

# A stout oak rack: two end frames on long feet, a pegged top rail to lean things against, a lipped shelf for
# their butts. 1.2 wide, 1.44 high, 0.76 deep (the KayKit rack's size).
static func g_rack(k: Dictionary, xf: Transform3D) -> void:
	_in(k, "wood", xf, func(t: SurfaceTool):
		for sx: float in [-1.0, 1.0]:
			var x := sx * 0.55
			P.sb(t, Vector3(x, 0.72, -0.26), Vector3(0.1, 1.44, 0.1), 0.014, OAK, Basis(), 2)
			P.sb(t, Vector3(x, 0.045, 0.0), Vector3(0.11, 0.09, 0.76), 0.016, OAK_D, Basis(), 2)
			P.sb(t, Vector3(x, 0.32, 0.28), Vector3(0.09, 0.48, 0.09), 0.012, OAK, Basis(), 2)
			_bar(t, [[Vector3(x, 0.52, 0.27), 0.036, 0.03], [Vector3(x, 1.06, -0.22), 0.036, 0.03]], OAK.lightened(0.05))
			P.sb(t, Vector3(x, 0.19, 0.01), Vector3(0.07, 0.07, 0.5), 0.01, OAK_D, Basis(), 2)
		P.sb(t, Vector3(0, 1.3, -0.26), Vector3(1.2, 0.11, 0.075), 0.014, OAK.lightened(0.04), Basis(), 2)
		P.sb(t, Vector3(0, 0.78, -0.26), Vector3(1.02, 0.08, 0.055), 0.012, OAK, Basis(), 2)
		P.sb(t, Vector3(0, 0.245, 0.03), Vector3(1.0, 0.045, 0.44), 0.01, OAK.lightened(0.06), Basis(), 2)
		P.sb(t, Vector3(0, 0.29, 0.245), Vector3(1.0, 0.07, 0.04), 0.01, OAK_D, Basis(), 2)
		for j in 6:   # pegs along the top rail: a weapon leans between each two
			P.tube(t, [Vector3(-0.5 + j * 0.2, 1.3, -0.24), Vector3(-0.5 + j * 0.2, 1.31, -0.13)], 0.016, OAK_D, 8))
	_in(k, "iron", xf, func(t: SurfaceTool):
		for sx: float in [-1.0, 1.0]:
			for y: float in [1.3, 0.78]:   # the nails that hold the rails
				_into(t, _aim(Z, Vector3(sx * 0.55, y, -0.211)), func(tt: SurfaceTool):
					P.lathe(tt, [[0.016, 0.0, IRON_D], [0.011, 0.008], [0.0, 0.012]], Vector3.ZERO, 8))
			_into(t, _aim(Z, Vector3(sx * 0.55, 0.3, 0.326)), func(tt: SurfaceTool):
				P.lathe(tt, [[0.016, 0.0, IRON_D], [0.011, 0.008], [0.0, 0.012]], Vector3.ZERO, 8)))


# The same rack with five weapons leant in it, butts on the shelf.
static func g_rack_armed(k: Dictionary, xf: Transform3D) -> void:
	g_rack(k, xf)
	# (Ted, Dec 1: "The axe in the weapon rack is clipping into the rack itself". Its head and the mace's came just
	# where the top rail is: both stand clear above it now, and everything leans a shade less.)
	var lean := Vector3(0.0, 1.03, -0.385)
	var slots := [-0.4, -0.2, 0.0, 0.2, 0.4]
	var at := func(i: int, turn: float) -> Transform3D:
		var b := _aim(lean, Vector3.ZERO).basis
		# (its flat faces forward: _aim's x is across the rack)
		b = Basis(Vector3.RIGHT, b.y, Vector3.RIGHT.cross(b.y)) * Basis(Vector3.UP, turn)
		return xf * Transform3D(b, Vector3(slots[i], 0.27, 0.19))
	g_sword(k, at.call(0, 0.0), 1.25, 0.2, 0.03, 0.24)
	g_axe(k, at.call(1, 0.12), 1.42, 0.155)
	g_spear(k, at.call(2, 0.0), 1.6)
	g_mace(k, at.call(3, 0.3), 1.36)
	g_sword(k, at.call(4, 0.0), 1.05, 0.15, 0.03, 0.2, "gold")


# A straw archery boss on a three-legged easel, its face painted in rings. Plain: E has arrows strike it (Ted, Dec 1:
# prop_animator.gd `_arrows`, which finds its face by the "FaceMark" node fill() leaves and shoots arrow()s at it).
static func g_target(k: Dictionary, xf: Transform3D) -> void:
	var tilt := 0.2
	var face := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - tilt), Vector3(0, 1.02, 0.19))   # (the boss's own up: out of its face)
	_in(k, "straw", face, func(t: SurfaceTool):
		var prof := [[0.0, -0.11, STRAW.darkened(0.2)]]
		for j in 6:   # coils of rope-bound straw showing on the back, then round the rim
			prof.append([0.1 + j * 0.1, -0.11 - 0.012 * (j % 2), STRAW.darkened(0.12 + 0.05 * (j % 2))])
		for j in 6:
			prof.append([0.62 if j % 2 == 0 else 0.6, -0.1 + j * 0.04, STRAW.darkened(0.06 * (j % 2))])
		prof.append([0.6, 0.11])
		P.lathe(t, prof, Vector3.ZERO, 36))
	_in(k, "cloth", face, func(t: SurfaceTool):
		P.lathe(t, [[0.6, 0.11, Color(0.93, 0.91, 0.85)], [0.48, 0.112, Color(0.1, 0.1, 0.11)], [0.36, 0.114, Color(0.16, 0.4, 0.72)], [0.24, 0.116, Color(0.78, 0.13, 0.1)],
				[0.12, 0.118, Color(0.95, 0.78, 0.2)], [0.0, 0.12]], Vector3.ZERO, 36))
	_in(k, "wood", xf, func(t: SurfaceTool):
		for sx: float in [-1.0, 1.0]:
			P.tube(t, [Vector3(sx * 0.52, 0.0, 0.3), Vector3(sx * 0.07, 1.78, -0.08)], 0.03, OAK, 10)
			P.tube(t, [Vector3(sx * 0.4, 0.44, 0.19), Vector3(sx * 0.4, 0.4, 0.42)], 0.02, OAK_D, 8)   # the pegs it sits on
		P.tube(t, [Vector3(0, 0.0, -0.42), Vector3(0, 1.74, -0.1)], 0.03, OAK_D, 10)
		P.tube(t, [Vector3(-0.42, 0.36, 0.22), Vector3(0.42, 0.36, 0.22)], 0.022, OAK, 8))
	_in(k, "cloth", xf, func(t: SurfaceTool):
		for j in 4:   # the lashing at the top
			P.tube(t, P.arc(Vector3(0, 1.66 + j * 0.022, -0.09), Vector3.RIGHT, Z, 0.085 - j * 0.004, 0.0, TAU, 10), 0.009, Color(0.78, 0.7, 0.52), 5))
	k["@face"] = face


# A catapult's shot: a boulder knocked roughly round, its flats where the mason's hammer took pieces off.
static func g_boulder(k: Dictionary, xf: Transform3D, r := 0.64) -> void:
	FW.FK.place(k, xf, func(kk: Dictionary) -> void: FW.boulder(kk, r))


# ---------------------------------------------------------------- giant cutlery
# (Dec 20: polished and brushed silver, fine_ware.gd)

static func g_fork(k: Dictionary, xf: Transform3D, L := 1.0) -> void: FW.FK.place(k, xf, func(kk: Dictionary) -> void: FW.fork(kk, L))


static func g_spoon(k: Dictionary, xf: Transform3D, L := 1.0) -> void: FW.FK.place(k, xf, func(kk: Dictionary) -> void: FW.spoon(kk, L))


static func g_table_knife(k: Dictionary, xf: Transform3D, L := 1.08) -> void: FW.FK.place(k, xf, func(kk: Dictionary) -> void: FW.table_knife(kk, L))


static func g_spatula(k: Dictionary, xf: Transform3D, L := 1.0) -> void: FW.FK.place(k, xf, func(kk: Dictionary) -> void: FW.spatula(kk, L))


static func g_ladle(k: Dictionary, xf: Transform3D) -> void: FW.FK.place(k, xf, func(kk: Dictionary) -> void: FW.ladle(kk))


# ---------------------------------------------------------------- firework rockets

# Something flat stuck on a tube of radius r at height y, facing out at angle a: outline in its own xy.
static func _sticker(t: SurfaceTool, r: float, y: float, a: float, pts: Array, col: Color) -> void:
	var out := Vector3(cos(a), 0, sin(a))
	var xfm := Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), out * (r + 0.0015) + Vector3(0, y, 0))
	var th := []
	for q in pts:
		th.append(0.002)
	_into(t, xfm, func(tt: SurfaceTool):
		_wedge(tt, pts, th, col, 0.003))


static func _star_pts(r: float) -> Array:
	var out := []
	for i in 10:
		var a := TAU * i / 10.0
		out.append(Vector2(sin(a), cos(a)) * (r if i % 2 == 0 else r * 0.42))
	return out


static func _heart_pts(r: float) -> Array:
	var out := []
	for i in 24:
		var a := TAU * i / 24.0
		out.append(Vector2(pow(sin(a), 3.0), (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 16.0 + 0.1) * r)
	return out


# The wrapper: a plain tube whose printing is the paper shader's (UV: once round it, metres up it).
static func _paper_tube(t: SurfaceTool, r: float, y0: float, y1: float, n := 28) -> void:
	P.grp(t)
	for j in n:
		var a0 := TAU * j / n
		var a1 := TAU * (j + 1) / n
		var u0 := float(j) / n
		var u1 := float(j + 1) / n
		_q4(t, Vector3(cos(a0) * r, y0, sin(a0) * r), Vector3(cos(a0) * r, y1, sin(a0) * r), Vector3(cos(a1) * r, y1, sin(a1) * r), Vector3(cos(a1) * r, y0, sin(a1) * r),
				Color.WHITE, Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)), Vector2(u0, 0.0), Vector2(u0, y1 - y0), Vector2(u1, y1 - y0), Vector2(u1, 0.0))
	P.grp(t)   # its top closed (inside the nose; the foot is closed by the clay plug)
	for j in n:
		var a0 := TAU * j / n
		var a1 := TAU * (j + 1) / n
		_t3(t, Vector3(0.0, y1, 0.0), Vector3(cos(a0) * r, y1, sin(a0) * r), Vector3(cos(a1) * r, y1, sin(a1) * r), Color.WHITE, Vector3.UP, Vector2(0.5, y1 - y0), Vector2(0.5, y1 - y0), Vector2(0.5, y1 - y0))
	P.grp0(t)
	t.set_uv(Vector2.ZERO)


# A rocket's nose on a tube r across whose top is at y1. Returns how high its tip is.
static func _nose(t: SurfaceTool, kind: String, r: float, y1: float, main: Color, trim: Color) -> float:
	var n := 28
	var q := clampf(r / 0.085, 0.5, 1.4)
	var collar := [[r + 0.012 * q, y1 - 0.002, trim], [r + 0.015 * q, y1 + 0.004], [r + 0.012 * q, y1 + 0.012]]
	var top := y1
	var base := Vector2(r + 0.012 * q, y1 - 0.002)   # (the nose's open foot: closed under it below)
	match kind:
		"ogive":
			var prof := collar + [[r * 1.0, y1 + 0.014, main]]
			for i in range(1, 9):
				var u := i / 9.0
				var e := [r * pow(cos(u * PI * 0.5), 0.75), y1 + 0.014 + r * 3.0 * u]
				if i == 8:
					e.append(trim)
				prof.append(e)
			top = y1 + 0.014 + r * 3.0
			prof.append([0.0, top])
			P.lathe(t, prof, Vector3.ZERO, n)
		"ball":
			var prof := collar + [[r * 0.8, y1 + 0.016, main]]
			var rb := r * 1.3
			var cy := y1 + 0.016 + r * 1.12
			for i in 12:
				var ph := lerpf(-0.9, PI * 0.5, i / 11.0)
				prof.append([rb * cos(ph), cy + rb * sin(ph)])
			top = cy + rb
			P.lathe(t, prof, Vector3.ZERO, n)
		"dome":
			var prof := collar + [[r * 1.02, y1 + 0.014, main]]
			for i in range(1, 9):
				var ph := PI * 0.5 * i / 8.0
				prof.append([r * 1.02 * cos(ph), y1 + 0.014 + r * 1.05 * sin(ph)])
			top = y1 + 0.014 + r * 1.05
			P.lathe(t, prof, Vector3.ZERO, n)
		"spire":   # a witch's hat: a brim, then a long hollow-sided point
			base = Vector2(r + 0.028, y1 - 0.002)
			var prof := [[r + 0.028, y1 - 0.002, trim], [r + 0.031, y1 + 0.003], [r + 0.026, y1 + 0.008], [r * 1.0, y1 + 0.014, main]]
			for i in range(1, 11):
				var u := i / 10.0
				var e := [r * pow(1.0 - u, 1.9), y1 + 0.014 + r * 4.4 * u]
				if i == 3:
					e.append(trim)
				elif i == 4:
					e.append(main)
				prof.append(e)
			top = y1 + 0.014 + r * 4.4
			P.lathe(t, prof, Vector3.ZERO, n)
		"cap":     # a flat paper cap, its middle gathered into a twist
			base = Vector2(r + 0.006, y1 - 0.034)
			P.lathe(t, [[r + 0.006, y1 - 0.034, trim], [r + 0.009, y1 - 0.03], [r + 0.009, y1 + 0.01], [r + 0.004, y1 + 0.018, main], [r * 0.36, y1 + 0.024]], Vector3.ZERO, n)
			var rings := []
			for e: Array in [[r * 0.36, y1 + 0.024], [r * 0.2, y1 + 0.045], [r * 0.17, y1 + 0.06], [r * 0.3, y1 + 0.08], [r * 0.42, y1 + 0.095]]:
				var ring := []
				for j in 16:
					var a := TAU * j / 16.0 + float(e[1]) * 9.0
					var rr := float(e[0]) * (1.0 if j % 2 == 0 else 0.72)
					ring.append(Vector3(cos(a) * rr, e[1], sin(a) * rr))
				rings.append(ring)
			_loft(t, rings, main.lightened(0.1), false, true)
			top = y1 + 0.095
		"crown":   # an onion dome
			top = y1 + r * 3.55
			P.lathe(t, collar + [[r * 1.0, y1 + 0.014, main], [r * 1.2, y1 + r * 0.45], [r * 1.3, y1 + r * 0.95], [r * 1.2, y1 + r * 1.45], [r * 0.9, y1 + r * 1.95], [r * 0.52, y1 + r * 2.4],
					[r * 0.26, y1 + r * 2.85], [r * 0.14, y1 + r * 3.2, trim], [r * 0.21, y1 + r * 3.32], [r * 0.21, y1 + r * 3.42], [r * 0.08, y1 + r * 3.52], [0.0, top]], Vector3.ZERO, n)
		_:         # a plain cone over a flared skirt
			base = Vector2(r + 0.018 * q, y1 - 0.002)
			top = y1 + r * 3.2
			P.lathe(t, [[r + 0.018 * q, y1 - 0.002, trim], [r + 0.021 * q, y1 + 0.004], [r + 0.018 * q, y1 + 0.011], [r * 0.98, y1 + 0.014, main], [r * 0.56, y1 + r * 1.5], [r * 0.17, y1 + r * 2.75, trim], [0.0, top]], Vector3.ZERO, n)
	P.lathe(t, [[0.0, base.y, trim], [base.x, base.y]], Vector3.ZERO, n)   # (traced outward: faces down)
	return top


# A fin's outline (out from the tube's middle, up from the ground): it holds the tube y0 off the ground.
static func _fin_pts(kind: String, r: float, y0: float, s: float) -> Array:
	var R := r * 0.96
	match kind:
		"swept": return [Vector2(R, y0 + 0.27 * s), Vector2(r + 0.06 * s, y0 + 0.08 * s), Vector2(r + 0.125 * s, 0.04 * s), Vector2(r + 0.125 * s, 0.0), Vector2(r + 0.08 * s, 0.0),
				Vector2(r + 0.045 * s, y0 - 0.02 * s), Vector2(R, y0 + 0.015 * s)]
		"box": return [Vector2(R, y0 + 0.16 * s), Vector2(r + 0.075 * s, y0 + 0.1 * s), Vector2(r + 0.075 * s, 0.0), Vector2(r + 0.03 * s, 0.0), Vector2(R, y0 + 0.01 * s)]
		"wing": return [Vector2(R, y0 + 0.3 * s), Vector2(r + 0.05 * s, y0 + 0.2 * s), Vector2(r + 0.04 * s, y0 + 0.13 * s), Vector2(r + 0.09 * s, y0 + 0.06 * s), Vector2(r + 0.075 * s, y0 - 0.01 * s),
				Vector2(r + 0.125 * s, 0.05 * s), Vector2(r + 0.12 * s, 0.0), Vector2(r + 0.075 * s, 0.0), Vector2(R, y0 + 0.02 * s)]
		"bat": return [Vector2(R, y0 + 0.24 * s), Vector2(r + 0.14 * s, y0 + 0.2 * s), Vector2(r + 0.09 * s, y0 + 0.07 * s), Vector2(r + 0.13 * s, 0.045 * s), Vector2(r + 0.12 * s, 0.0),
				Vector2(r + 0.085 * s, 0.0), Vector2(r + 0.05 * s, y0 - 0.03 * s), Vector2(R, y0 + 0.02 * s)]
		"curl": return [Vector2(R, y0 + 0.22 * s), Vector2(r + 0.05 * s, y0 + 0.2 * s), Vector2(r + 0.105 * s, y0 + 0.1 * s), Vector2(r + 0.13 * s, 0.06 * s), Vector2(r + 0.125 * s, 0.0),
				Vector2(r + 0.08 * s, 0.0), Vector2(r + 0.07 * s, y0 - 0.04 * s), Vector2(R, y0 + 0.02 * s)]
		"scallop": return [Vector2(R, y0 + 0.3 * s), Vector2(r + 0.035 * s, y0 + 0.26 * s), Vector2(r + 0.03 * s, y0 + 0.19 * s), Vector2(r + 0.08 * s, y0 + 0.14 * s), Vector2(r + 0.07 * s, y0 + 0.06 * s),
				Vector2(r + 0.13 * s, 0.07 * s), Vector2(r + 0.135 * s, 0.0), Vector2(r + 0.085 * s, 0.0), Vector2(r + 0.05 * s, y0 - 0.03 * s), Vector2(R, y0 + 0.02 * s)]
		"round": return [Vector2(R, y0 + 0.18 * s), Vector2(r + 0.06 * s, y0 + 0.2 * s), Vector2(r + 0.105 * s, y0 + 0.15 * s), Vector2(r + 0.122 * s, y0 + 0.06 * s), Vector2(r + 0.115 * s, 0.0),
				Vector2(r + 0.065 * s, 0.0), Vector2(R, y0 + 0.03 * s)]
	return [Vector2(R, y0 + 0.2 * s), Vector2(r + 0.1 * s, y0 - 0.02 * s), Vector2(r + 0.1 * s, 0.0), Vector2(r + 0.055 * s, 0.0), Vector2(R, y0 + 0.02 * s)]


# P.lathe of a band traced bottom to top, its two open ends closed with flat discs (each its own smoothing group).
static func _shut(st: SurfaceTool, prof: Array, at := Vector3.ZERO, n := 12, ends := 3) -> void:
	P.lathe(st, prof, at, n)
	var col: Color = prof[0][2]
	var a: Array = prof[0]
	var b: Array = prof[prof.size() - 1]
	if ends & 1:
		P.lathe(st, [[0.0, a[1], col], [a[0], a[1]]], at, n)   # (traced outward: faces down)
	if ends & 2:
		P.lathe(st, [[b[0], b[1], col], [0.0, b[1]]], at, n)   # (traced inward: faces up)


# CP._tube with both ends closed flat: the end rings worked out as CP._tube does (so the caps share its corners).
static func _ctube(st: SurfaceTool, pts: Array, radii: Array, col: Color, sides := 6) -> void:
	CP._tube(st, pts, radii, col, sides)
	var n := pts.size()
	var side := Vector3.RIGHT
	for i in n:
		var t: Vector3
		if i == 0:
			t = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
		elif i == n - 1:
			t = ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		else:
			t = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		if i != 0 and i != n - 1:
			continue
		var up := t.cross(side)
		var c: Vector3 = pts[i]
		P.grp(st)
		for j in sides:
			var a0 := TAU * j / sides
			var a1 := TAU * (j + 1) / sides
			CP._tri(st, c, c + (side * cos(a0) + up * sin(a0)) * float(radii[i]), c + (side * cos(a1) + up * sin(a1)) * float(radii[i]), col, t * (-1.0 if i == 0 else 1.0))
	P.grp0(st)


# Two strands of paper twisted together along a line of points (a fuse).
static func _twine(st: SurfaceTool, pts: Array, r: float, ca: Color, cb: Color, turns := 7.0) -> void:
	var m := 22
	for strand in 2:
		var line := []
		var radii := []
		for i in m + 1:
			var u := float(i) / m
			var f := u * (pts.size() - 1)
			var i0 := mini(int(f), pts.size() - 2)
			var p: Vector3 = (pts[i0] as Vector3).lerp(pts[i0 + 1], f - i0)
			var tg: Vector3 = ((pts[i0 + 1] as Vector3) - (pts[i0] as Vector3)).normalized()
			var side := tg.cross(Vector3.UP)
			if side.length() < 0.1:
				side = Vector3.RIGHT
			side = side.normalized()
			var up := side.cross(tg)
			var ph := turns * TAU * u + strand * PI
			line.append(p + (side * cos(ph) + up * sin(ph)) * r * 0.5)
			radii.append(r * (0.62 if i < m else 0.3))
		CP._tube(st, line, radii, (ca if strand == 0 else cb), 5)


# One rocket standing on its fins: a printed paper tube r across and h tall (its printing is the paper
# shader's, from the same spec), a nose, card fins with a printed panel, a clay nozzle, a twisted paper fuse and
# (where it fits) a guide stick bound to its side. spec: cols [a, b, c] (the wrapper's colours), pat, stripes,
# pitch, label, nose, nose_cols [main, trim], fin, fins, fin_cols [card, panel], stick, extra.
static func g_rocket(k: Dictionary, xf: Transform3D, spec: Dictionary, id := "rocket_classic") -> void:
	var r: float = spec.get("r", 0.085)
	var h: float = spec.get("h", 0.55)
	var s := r / 0.085
	var cols: Array = spec["cols"]
	var ca: Color = cols[0]
	var cb: Color = cols[1]
	var cc: Color = cols[2]
	var trim: Color = spec.get("trim", cc)
	var nose_cols: Array = spec.get("nose_cols", [cb, trim])
	var fin_cols: Array = spec.get("fin_cols", [trim, ca])
	var y0 := 0.14 * s
	var y1 := y0 + h
	var fins: int = spec.get("fins", 4)
	var extra := str(spec.get("extra", ""))
	var top := [y1]
	_in(k, "paper:" + id, xf, func(t: SurfaceTool):
		_paper_tube(t, r, y0, y1))
	_in(k, "paint", xf, func(t: SurfaceTool):
		# the wrapper's rolled lips, the nose
		for y: float in [y0, y1 - 0.012]:
			P.lathe(t, [[r + 0.0005, y, trim], [r + 0.0035, y + 0.002], [r + 0.0035, y + 0.01], [r + 0.0005, y + 0.012]], Vector3.ZERO, 28)
			P.lathe(t, [[r + 0.0005, y + 0.012, trim], [r + 0.0005, y]], Vector3.ZERO, 28)   # (its inside, against the wrapper: a closed ring)
		top[0] = _nose(t, str(spec.get("nose", "cone")), r, y1, nose_cols[0], nose_cols[1])
		# fins of thick card, a printed panel on both faces
		var pts := _fin_pts(str(spec.get("fin", "delta")), r, y0, s)
		var mid := Vector2.ZERO
		for q: Vector2 in pts:
			mid += q / pts.size()
		var panel := []
		for q: Vector2 in pts:
			panel.append(mid + (q - mid) * 0.6)
		var th := 0.0034 * clampf(s, 0.8, 1.5)
		for j in fins:
			_into(t, Transform3D(Basis(Vector3.UP, TAU * j / fins + 0.4), Vector3.ZERO), func(tt: SurfaceTool):
				_plate(tt, pts, th, fin_cols[0])
				_plate(tt, panel, th + 0.0007, fin_cols[1])))
	_in(k, "stone", xf, func(t: SurfaceTool):   # the clay nozzle
		var clay := Color(0.74, 0.66, 0.56)
		# (traced from the bore's top out and up to the wrapper: traced the other way it faced inward)
		P.lathe(t, [[0.0, y0 - 0.008 * s, Color(0.07, 0.06, 0.06)], [r * 0.22, y0 - 0.01 * s], [r * 0.4, y0 - 0.05 * s, clay], [r * 0.56, y0 - 0.058 * s], [r * 0.66, y0 - 0.05 * s],
				[r * 0.6, y0 - 0.012 * s], [r * 0.95, y0 + 0.002]], Vector3.ZERO, 18)
		P.lathe(t, [[0.0, y0, clay], [r, y0]], Vector3.ZERO, 28))   # the plug the wrapper is rolled round: closes the tube's foot
	# the fuse, out between two fins
	var fa := TAU * 0.5 / fins + 0.4
	var fuse := Transform3D(Basis(Vector3.UP, fa), Vector3.ZERO)
	_in(k, "cloth", xf * fuse, func(t: SurfaceTool):
		var fl: float = spec.get("fuse", 1.0)
		_twine(t, [Vector3(0, y0 - 0.03 * s, 0), Vector3(0.012 * s, y0 - 0.085 * s, 0.004), Vector3(0.05 * s * fl, 0.02 * s, 0.014 * s), Vector3(0.1 * s * fl, 0.008 * s + 0.004, 0.02 * s),
				Vector3(0.14 * s * fl, 0.012 * s + 0.004, 0.004 * s), Vector3(0.165 * s * fl, 0.04 * s, -0.014 * s)], 0.0085 * sqrt(s), Color(0.62, 0.52, 0.38), Color(0.34, 0.27, 0.2)))
	if spec.get("stick", true):
		var sa := TAU * (float(fins / 2) + 0.5) / fins + 0.4
		var sxf := xf * Transform3D(Basis(Vector3.UP, sa), Vector3.ZERO)
		var sw := 0.0072 * clampf(s, 0.75, 1.3)
		_in(k, "haft", sxf, func(t: SurfaceTool):
			_pipe(t, [Vector3(r + sw, 0.0, 0), Vector3(r + sw, y1 - 0.03, 0)], [sw, sw], Color(0.82, 0.7, 0.5), 8))
		_in(k, "cloth", sxf, func(t: SurfaceTool):   # bound on with string, top and bottom
			for y: float in [y0 + 0.06 * s, y1 - 0.09 * s]:
				for i in 4:
					P.tube(t, P.arc(Vector3(r + sw * 0.6, y + i * 0.0042, 0), Vector3.RIGHT, Z, sw * 1.75, -2.0, 2.0, 6), 0.0019, Color(0.86, 0.8, 0.62), 4))
	k["@tail"] = Vector3(0, y0 - 0.06 * s, 0)
	var tip: float = top[0]
	match extra:
		"halo":
			_in(k, "holy", xf, func(t: SurfaceTool):
				P.tube(t, P.arc(Vector3(0, tip + 0.07, 0), Vector3.RIGHT, Z, r * 1.15, 0.0, TAU, 28), 0.011, Color(1.0, 0.86, 0.45), 8))
			_in(k, "gold", xf, func(t: SurfaceTool):
				P.tube(t, [Vector3(0, tip - 0.02, 0), Vector3(0.0, tip + 0.03, -r * 0.6), Vector3(0, tip + 0.07, -r * 1.15)], 0.0035, BRASS, 5))
		"horns":
			_in(k, "paint", xf, func(t: SurfaceTool):
				for sx: float in [-1.0, 1.0]:
					var base := Vector3(sx * r * 0.72, y1 + r * 0.9, 0)
					_ctube(t, [base, base + Vector3(sx * 0.045, 0.012, 0), base + Vector3(sx * 0.085, 0.05, 0), base + Vector3(sx * 0.1, 0.11, 0), base + Vector3(sx * 0.085, 0.18, 0)],
							[0.026, 0.024, 0.019, 0.012, 0.001], Color(0.93, 0.9, 0.8), 10)
				# and a pointed tail curling out behind
				CP._tube(t, [Vector3(0, y0 + 0.1, -r * 0.9), Vector3(0, y0 + 0.07, -r - 0.05), Vector3(0, y0 + 0.11, -r - 0.09), Vector3(0, y0 + 0.17, -r - 0.085)], [0.008, 0.007, 0.006, 0.005], trim, 6)
				_into(t, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Z, 0.1), Vector3(0, y0 + 0.165, -r - 0.085)), func(tt: SurfaceTool):
					_wedge(tt, [Vector2(-0.02, 0.0), Vector2(0.0, 0.05), Vector2(0.02, 0.0), Vector2(0.0, 0.01)], [0.003, 0.0, 0.003, 0.004], trim, 0.005)))
		"boosters":
			for j in 4:
				var a := TAU * j / 4.0 + 0.4 + PI / 4.0
				var bx := Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * (r + 0.052), 0.0, sin(a) * (r + 0.052)))
				_in(k, "paint", xf * bx, func(t: SurfaceTool):
					var hb := h * 0.5
					P.lathe(t, [[0.0, y0 - 0.035, Color(0.07, 0.06, 0.06)], [0.03, y0 - 0.035, IRON_D], [0.038, y0 - 0.005], [0.046, y0, cc], [0.046, y0 + hb * 0.3, cb], [0.046, y0 + hb * 0.38, ca],
							[0.046, y0 + hb * 0.62, cb], [0.046, y0 + hb * 0.7, cc], [0.046, y0 + hb, trim], [0.05, y0 + hb + 0.004], [0.046, y0 + hb + 0.012, ca],
							[0.04, y0 + hb + 0.04], [0.024, y0 + hb + 0.085], [0.006, y0 + hb + 0.118, trim], [0.0, y0 + hb + 0.125]], Vector3.ZERO, 16)
					# the strap that holds it on
					P.hbox(t, Vector3(-0.03, y0 + hb * 0.5, 0), Vector3(0.05, 0.022, 0.06), Color(0.86, 0.72, 0.3)))
			_in(k, "gold", xf, func(t: SurfaceTool):
				_into(t, Transform3D(Basis(), Vector3(0, tip + 0.045, 0)), func(tt: SurfaceTool):
					_wedge(tt, _star_pts(0.06), [0.004, 0.006, 0.004, 0.006, 0.004, 0.006, 0.004, 0.006, 0.004, 0.006], GOLD_P, 0.014))
				P.tube(t, [Vector3(0, tip - 0.02, 0), Vector3(0, tip + 0.02, 0)], 0.005, GOLD_P, 6))
		"saturn":   # a ring round the ball nose
			var cy := y1 + 0.016 + r * 1.12
			_in(k, "paint", xf * Transform3D(Basis(Z, 0.34) * Basis(Vector3.RIGHT, 0.2), Vector3(0, cy, 0)), func(t: SurfaceTool):
				var R := r * 1.3
				P.lathe(t, [[R * 1.2, -0.003, cc], [R * 1.42, -0.003, cb], [R * 1.52, -0.003, cc], [R * 1.72, -0.003], [R * 1.75, 0.0], [R * 1.72, 0.003, cc], [R * 1.52, 0.003, cb], [R * 1.42, 0.003, cc],
						[R * 1.2, 0.003], [R * 1.17, 0.0], [R * 1.2, -0.003]], Vector3.ZERO, 36))
		"heart":
			_in(k, "paint", xf, func(t: SurfaceTool):
				var hp := _heart_pts(0.058)
				var th := []
				for q in hp:
					th.append(0.005)
				_into(t, Transform3D(Basis(Vector3.UP, 0.4), Vector3(0, tip + 0.058, 0)), func(tt: SurfaceTool):
					_wedge(tt, hp, th, Color(0.88, 0.07, 0.18), 0.016))
				P.tube(t, [Vector3(0, tip - 0.01, 0), Vector3(0, tip + 0.012, 0)], 0.005, trim, 6))
		"star":
			_in(k, "gold", xf, func(t: SurfaceTool):
				_into(t, Transform3D(Basis(Vector3.UP, 0.4), Vector3(0, tip + 0.03, 0)), func(tt: SurfaceTool):
					_wedge(tt, _star_pts(0.052), [0.003, 0.005, 0.003, 0.005, 0.003, 0.005, 0.003, 0.005, 0.003, 0.005], Color(0.92, 0.93, 0.97), 0.012))
				for i in 5:   # foil stars stuck on the wrapper
					_sticker(t, r, lerpf(y0 + 0.1, y1 - 0.1, fposmod(i * 0.37 + 0.2, 1.0)), TAU * (i * 0.2 + 0.05) + 1.0, _star_pts(0.024), Color(0.92, 0.93, 0.97)))
		"palm":     # a crown of paper fronds under the nose
			_in(k, "paint", xf, func(t: SurfaceTool):
				for j in 8:
					var fx := Transform3D(Basis(Vector3.UP, TAU * j / 8.0 + 0.2) * Basis(Z, -0.5 - 0.3 * (j % 2)) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y1 + 0.006, 0))
					_into(t, fx, func(tt: SurfaceTool):
						var g := Color(0.16, 0.6, 0.3) if j % 2 == 0 else Color(0.1, 0.48, 0.26)
						_wedge(tt, [Vector2(r * 0.7, 0.0), Vector2(r * 1.15, 0.026), Vector2(r * 1.7, 0.03), Vector2(r * 2.15, 0.018), Vector2(r * 2.5, 0.0), Vector2(r * 2.15, -0.018), Vector2(r * 1.7, -0.03),
								Vector2(r * 1.15, -0.026)], [0.003, 0.003, 0.0025, 0.002, 0.0, 0.002, 0.0025, 0.003], g, 0.0045)))
		"pinwheel": # a paper windmill pinned to its tip
			_in(k, "paint", xf * Transform3D(Basis(), Vector3(0, tip + 0.055, 0.012)), func(t: SurfaceTool):
				for j in 4:
					_into(t, Transform3D(Basis(Z, TAU * j / 4.0), Vector3(0, 0, 0.0008 * j)), func(tt: SurfaceTool):
						_wedge(tt, [Vector2(0.0, 0.0), Vector2(0.062, 0.004), Vector2(0.05, 0.034), Vector2(0.018, 0.03)], [0.0018, 0.0018, 0.0018, 0.0018], (cb if j % 2 == 0 else cc), 0.0026))
				_into(t, _aim(Z, Vector3(0, 0, 0.004)), func(tt: SurfaceTool):
					P.lathe(tt, [[0.008, 0.0, ca], [0.006, 0.005], [0.0, 0.007]], Vector3.ZERO, 8)))
			_in(k, "haft", xf, func(t: SurfaceTool):
				_pipe(t, [Vector3(0, tip - 0.03, 0.006), Vector3(0, tip + 0.06, 0.006)], [0.0035, 0.0035], Color(0.82, 0.7, 0.5), 5))
		"jewels":   # the showstopper: a star on a gilded spire, ropes of gold round its bands, stones set in them
			_in(k, "gold", xf, func(t: SurfaceTool):
				_into(t, Transform3D(Basis(Vector3.UP, 0.4), Vector3(0, tip + 0.062, 0)), func(tt: SurfaceTool):
					_wedge(tt, _star_pts(0.075), [0.004, 0.007, 0.004, 0.007, 0.004, 0.007, 0.004, 0.007, 0.004, 0.007], Color(1.0, 0.84, 0.32), 0.018))
				P.lathe(t, [[0.007, tip - 0.01, GOLD_P], [0.011, tip + 0.0], [0.006, tip + 0.01], [0.006, tip + 0.03]], Vector3.ZERO, 8)
				for v: float in [0.14, 0.86]:
					for d: float in [-0.058, 0.058]:
						P.tube(t, P.arc(Vector3(0, y0 + h * v + d * h * 0.0 + d, 0), Vector3.RIGHT, Z, r + 0.002, 0.0, TAU, 28), 0.0042, Color(1.0, 0.82, 0.3), 6)
				# gilded ribs up the dome
				for j in 8:
					var a := TAU * j / 8.0
					var d := Vector3(cos(a), 0, sin(a))
					var rib := []
					for e: Array in [[1.02, 0.014 / r], [1.22, 0.45], [1.32, 0.95], [1.22, 1.45], [0.92, 1.95], [0.54, 2.4], [0.28, 2.85], [0.16, 3.2]]:
						rib.append(d * r * float(e[0]) + Vector3(0, y1 + r * float(e[1]), 0))
					P.tube(t, rib, 0.0045, Color(1.0, 0.82, 0.3), 5))
			_in(k, "paint", xf, func(t: SurfaceTool):
				var gems := [Color(0.85, 0.08, 0.14), Color(0.1, 0.62, 0.3), Color(0.14, 0.3, 0.9)]
				for v: float in [0.14, 0.86]:
					for j in 10:
						var a := TAU * (j + 0.5) / 10.0
						var d := Vector3(cos(a), 0, sin(a))
						_into(t, _aim(d, d * (r + 0.001) + Vector3(0, y0 + h * v, 0)), func(tt: SurfaceTool):
							var g: Color = gems[j % 3]
							P.lathe(tt, [[0.012, 0.0, g.darkened(0.25)], [0.0105, 0.004], [0.006, 0.0075, g.lightened(0.25)], [0.0, 0.0085]], Vector3.ZERO, 8)))
	if spec.get("sparkle", false):
		k["@sparkle"] = [r + 0.16 * s, tip + 0.2]


const RED := Color(0.8, 0.1, 0.08)
const WHITE := Color(0.95, 0.94, 0.9)
const GOLD_P := Color(0.96, 0.76, 0.2)
const NAVY := Color(0.1, 0.2, 0.62)
const ROCKET_SPECS := {
	"rocket_classic": {"cols": [RED, WHITE, GOLD_P], "pat": 0, "stripes": 3.0, "pitch": 0.2, "nose": "cone", "nose_cols": [RED, GOLD_P], "fin": "delta", "fin_cols": [RED, WHITE]},
	"rocket_star": {"cols": [Color(0.1, 0.2, 0.62), Color(0.05, 0.08, 0.34), Color(0.96, 0.96, 1.0)], "pat": 5, "nose": "ogive", "nose_cols": [Color(0.86, 0.88, 0.93), NAVY],
			"fin": "swept", "fins": 3, "fin_cols": [Color(0.86, 0.88, 0.93), NAVY], "extra": "star", "label": 0.0},
	"rocket_willow": {"cols": [Color(0.08, 0.36, 0.2), GOLD_P, Color(1.0, 0.9, 0.5)], "pat": 8, "stripes": 5.0, "nose": "spire", "nose_cols": [Color(0.08, 0.36, 0.2), GOLD_P],
			"h": 0.66, "r": 0.075, "fin": "curl", "fin_cols": [GOLD_P, Color(0.08, 0.36, 0.2)], "label": 0.0},
	"rocket_crackle": {"cols": [Color(0.1, 0.1, 0.12), GOLD_P, Color(0.88, 0.88, 0.93)], "pat": 3, "stripes": 7.0, "pitch": 0.1, "nose": "cap", "nose_cols": [Color(0.75, 0.6, 0.2), Color(0.88, 0.88, 0.93)],
			"h": 0.45, "r": 0.095, "fin": "box", "fin_cols": [Color(0.12, 0.12, 0.14), GOLD_P], "stick": false},
	"rocket_ring": {"cols": [Color(0.3, 0.1, 0.52), Color(0.2, 0.8, 0.9), Color(0.98, 0.9, 0.5)], "pat": 7, "nose": "ball", "nose_cols": [Color(0.2, 0.8, 0.9), Color(0.98, 0.9, 0.5)],
			"fin": "round", "fin_cols": [Color(0.2, 0.8, 0.9), Color(0.3, 0.1, 0.52)], "extra": "saturn", "label": 0.0, "trim": Color(0.98, 0.9, 0.5)},
	"rocket_heart": {"cols": [Color(1.0, 0.62, 0.76), Color(1.0, 0.86, 0.9), Color(0.86, 0.08, 0.2)], "pat": 6, "nose": "dome", "nose_cols": [Color(0.86, 0.08, 0.2), WHITE], "h": 0.5,
			"fin": "round", "fins": 3, "fin_cols": [Color(0.86, 0.08, 0.2), Color(1.0, 0.78, 0.86)], "extra": "heart", "label": 0.0, "trim": WHITE},
	"rocket_halo": {"cols": [WHITE, Color(0.5, 0.74, 1.0), GOLD_P], "pat": 9, "stripes": 4.0, "nose": "ogive", "nose_cols": [WHITE, GOLD_P], "fin": "wing", "fins": 3,
			"fin_cols": [WHITE, Color(0.78, 0.88, 1.0)], "extra": "halo", "label": 0.0},
	"rocket_horns": {"cols": [Color(0.09, 0.08, 0.09), Color(0.88, 0.16, 0.05), Color(1.0, 0.62, 0.1)], "pat": 4, "stripes": 4.0, "nose": "cone", "nose_cols": [Color(0.7, 0.07, 0.05), Color(0.09, 0.08, 0.09)],
			"fin": "bat", "fin_cols": [Color(0.12, 0.1, 0.11), Color(0.7, 0.07, 0.05)], "extra": "horns", "label": 0.0, "trim": Color(0.6, 0.06, 0.05), "border": 0.0},
	"rocket_palm": {"cols": [Color(1.0, 0.5, 0.1), Color(0.1, 0.62, 0.52), WHITE], "pat": 2, "stripes": 5.0, "pitch": 0.11, "nose": "cone", "nose_cols": [Color(1.0, 0.5, 0.1), Color(0.1, 0.62, 0.52)],
			"fin": "swept", "fin_cols": [Color(0.1, 0.62, 0.52), Color(1.0, 0.5, 0.1)], "extra": "palm", "label": 0.0},
	"rocket_spiral": {"cols": [Color(0.12, 0.76, 0.9), Color(0.95, 0.22, 0.7), Color(1.0, 0.88, 0.25)], "pat": 10, "stripes": 6.0, "pitch": 0.045, "nose": "ogive",
			"nose_cols": [Color(0.95, 0.22, 0.7), Color(1.0, 0.88, 0.25)], "h": 0.6, "fin": "curl", "fin_cols": [Color(1.0, 0.88, 0.25), Color(0.12, 0.76, 0.9)], "extra": "pinwheel", "label": 0.0},
	"rocket_big": {"cols": [RED, WHITE, NAVY], "pat": 11, "stripes": 8.0, "nose": "ogive", "nose_cols": [NAVY, GOLD_P], "h": 0.95, "r": 0.14, "fin": "swept", "fin_cols": [RED, WHITE],
			"extra": "boosters", "stick": false, "label": 1.5, "trim": GOLD_P, "border": 0.0},
	"rocket_small": {"cols": [Color(0.45, 0.8, 0.15), Color(0.97, 0.9, 0.2), RED], "pat": 1, "pitch": 0.07, "nose": "cone", "nose_cols": [RED, Color(0.97, 0.9, 0.2)], "h": 0.28, "r": 0.045,
			"fin": "delta", "fins": 3, "fin_cols": [RED, Color(0.97, 0.9, 0.2)], "label": 0.0, "border": 0.0},
	"rocket_sparkler": {"cols": [Color(1.0, 0.8, 0.26), Color(0.33, 0.1, 0.5), Color(1.0, 0.96, 0.74)], "pat": 12, "stripes": 8.0, "pitch": 0.075, "nose": "crown",
			"nose_cols": [Color(0.33, 0.1, 0.5), Color(1.0, 0.8, 0.26)], "h": 0.78, "r": 0.11, "fin": "scallop", "fins": 5, "fin_cols": [Color(1.0, 0.8, 0.26), Color(0.33, 0.1, 0.5)],
			"stick": false, "foil": 1.0, "extra": "jewels", "sparkle": true, "label": 0.0, "border": 0.0, "trim": Color(1.0, 0.8, 0.26)},
}


# ---------------------------------------------------------------- what each id is made of

static func _compose(k: Dictionary, id: String) -> void:
	var up := Transform3D.IDENTITY
	if ROCKET_SPECS.has(id):
		g_rocket(k, up, ROCKET_SPECS[id], id)
		return
	match id:
		"weapon_sword": g_sword(k, LAY)
		"weapon_longsword": g_sword(k, LAY, 1.3, 0.24, 0.031, 0.25, "iron", false, "pear")
		"weapon_greatsword": g_sword(k, LAY, 1.65, 0.36, 0.04, 0.38, "gold", true)
		"weapon_dagger": g_sword(k, LAY, 0.45, 0.1, 0.022, 0.12, "iron", false, "disc")
		"weapon_scimitar": g_scimitar(k, LAY)
		"weapon_axe": g_axe(k, LAY)
		"weapon_hatchet": g_axe(k, LAY, 0.58, 0.15, false, 0.5)
		"weapon_warhammer": g_warhammer(k, LAY)
		"weapon_mace": g_mace(k, LAY)
		"weapon_morningstar": g_morningstar(k, LAY)
		"weapon_flail": g_flail(k, LAY)
		"weapon_flail_triple": g_flail_triple(k, LAY)
		"weapon_club": g_club(k, LAY)
		"weapon_spear": g_spear(k, LAY)
		"weapon_lance": load("res://scripts/finish_arms.gd").lance(k, LAY) if load("res://scripts/finish_banners.gd").live else g_lance(k, LAY)
		"weapon_poleaxe": g_poleaxe(k, LAY)
		"weapon_halberd": g_halberd(k, LAY)
		"weapon_pitchfork": g_pitchfork(k, LAY)
		"weapon_demon_blade": g_demon_blade(k, LAY)
		"weapon_angel_sword": g_angel_sword(k, LAY)
		"weapon_angel_spear": g_angel_spear(k, LAY)
		"weapon_scythe": g_scythe(k, LAY)
		"weapon_longbow": g_longbow(k, LAY)
		"weapon_crossbow": load("res://scripts/finish_arms.gd").crossbow(k, up) if load("res://scripts/finish_banners.gd").live else g_crossbow(k, up)
		"weapon_quiver": g_quiver(k, up)
		"weapon_shield_round": load("res://scripts/finish_arms.gd").shield_round(k, up) if load("res://scripts/finish_banners.gd").live else g_shield_round(k, up)
		"weapon_shield_heater": g_shield_heater(k, up)
		"cutlery_fork": g_fork(k, LAY)
		"cutlery_spoon": g_spoon(k, LAY)
		"cutlery_knife": g_table_knife(k, LAY)
		"cutlery_spatula": g_spatula(k, LAY)
		"cutlery_ladle": g_ladle(k, up)
		"weaponrack_armed": g_rack_armed(k, up)
		"medieval/weaponrack": g_rack(k, up)
		"medieval/target": g_target(k, up)
		"medieval/projectile_catapult": g_boulder(k, up)
