# The surfaces of the Great Press (halo_works_press.gd): painted steel, bare metal, chequered plate, enamel with ink on it, the parts that
# turn, and the steam. One small shader each: the press fills the screen of whoever stands beside it, on a built-in graphics chip too.
# UV in meters; UV2.y a number of its own for each thing (0..1); COLOR as seen, its alpha as each one says.
# No textures, no particles, no instance uniforms.
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")

# What moves in "hp_turn", all of it in one draw: a thing's UV2.y is 10 x its number here (counted from 1) + its own 0..1.
# [a point of its axis, the axis, how far it turns in one stroke (turns) or, for a needle, at full pressure (radians)]
const WHEELS := 1
const GEAR_A := 2
const GEAR_B := 3
const NEEDLES := 4         # ...and the four after it
const LAMP := 9            # (doesn't move: its light does)
const HALO := 10           # (nor does this: it glows)
const WHEEL_Y := 7.65
const A_AT := Vector3(-0.32, 5.02, 0.0)
const B_AT := Vector3(0.3157, 5.358, 0.0)      # (0.72 m from A, 28 degrees up)
const DIALS := [   # [its middle, which way it looks, its face's radius]
	[Vector3(0.0, 7.93, 0.82), Vector3.BACK, 0.34], [Vector3(0.0, 7.93, -0.82), Vector3.FORWARD, 0.34],
	[Vector3(0.0, 5.3, -1.37), Vector3.FORWARD, 0.3], [Vector3(-1.41, 5.34, 1.37), Vector3.BACK, 0.19],
	[Vector3(1.984, 2.62, 0.0), Vector3.RIGHT, 0.23],
]
const NEEDLE_FROM := -2.25       # radians from upright, clockwise: nothing on it
const NEEDLE_SPAN := [4.2, 4.2, 3.7, 3.2, 3.9]

const HEAD := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
NOISE
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
// a bright hall for metal to show: light above, a dark horizon, two windows
float room(vec3 rv, float blur) {
	float up = smoothstep(-0.15 - blur, 0.55 + blur, rv.y);
	float hor = exp(-pow(abs((rv.y - 0.02) / (0.16 + blur)), 2.0));
	float az = atan(rv.x, rv.z);
	float win = exp(-pow(abs((az + 0.75) / (0.16 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	win += 0.6 * exp(-pow(abs((az - 1.9) / (0.22 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	return mix(0.42, 1.0, up) - 0.34 * hor + 0.55 * win;
}
// stoved paint on steel (al: 1 the face, 0 an edge, where it has chipped)
void painted(inout vec3 col, float al, vec3 rv, float sd, float w, out float rough, out float spec) {
	float cloud = n3(lp * 1.9 + sd) * 0.6 + n3(lp * 6.3 + sd) * 0.4;
	col *= 0.94 + 0.11 * cloud;
	float e = 1.0 - al;
	rough = 0.44 + 0.12 * cloud;
	spec = 0.45;
	if (e > 0.02) {
		float nz = n3(lp * 21.0 + sd) * 0.62 + n3(lp * 83.0 + sd) * 0.38;
		nz = mix(0.5, nz, seen(21.0, w));
		float t = e * 0.8 + (nz - 0.5) * 1.3;
		float bare = smoothstep(0.86, 0.92, t);
		col *= 1.0 + 0.1 * e;
		col = mix(col, col * 1.28 + 0.03, (smoothstep(0.76, 0.86, t) - bare) * 0.8);
		col = mix(col, vec3(0.45, 0.45, 0.46), bare * 0.85);
		rough = mix(rough, 0.5, bare);
	}
	float low = 1.0 - smoothstep(0.03, 0.34, lp.y);       // (shoes and mops)
	if (low > 0.0) { col *= 1.0 - low * (0.1 + 0.16 * smoothstep(0.5, 0.8, n3(vec3((lp.x + lp.z) * 9.0, lp.y * 40.0, sd)))); }
	col *= mix(1.0, room(rv, 0.4), 0.2);
}
// bare metal (al: how polished): gold, steel, iron, whatever its color makes it
void bright(inout vec3 col, float al, vec2 uv, vec3 rv, float fres, float sd, out float rough, out float spec, out float metal) {
	float fv = max(fwidth(uv.x), fwidth(uv.y));
	float br = mix(0.5, n3(vec3(uv.x * 16.0, uv.y * 620.0, sd)), seen(620.0, fv));
	float mot = n3(lp * 8.0 + sd);
	float rm = room(normalize(rv + vec3(0.0, (br - 0.5) * 0.4 * (1.0 - al), 0.0)), mix(0.45, 0.07, al) + 0.1 * mot);
	rm = mix(max(rm, 0.74), rm, 0.35 + 0.45 * al);
	col *= rm * (0.93 + 0.12 * mot);
	col = mix(col, min(col * 1.5 + 0.12, vec3(1.0)), fres * 0.45);
	rough = mix(0.52, 0.2, al) + 0.1 * mot;
	spec = 0.6;
	metal = 0.12 + 0.2 * al;
}
"""

const START := """
void fragment() {
	vec3 nn = normalize(NORMAL);
	float w = max(length(dFdx(lp)), length(dFdy(lp))) + 1e-6;
	vec3 col = COLOR.rgb;
	float al = COLOR.a;
	float sd = fract(UV2.y) * 9.0;
	float fres = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 4.0);
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz);
	float rough = 0.5;
	float spec = 0.4;
	float metal = 0.0;
	vec3 glow = vec3(0.0);
"""

const TAIL := """
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(clamp(glow, vec3(0.0), vec3(2.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
"""

const VERTEX := "void vertex() { lp = VERTEX; }\n"

const BODY := {
	# painted steel. UV2.y 2 and over: inside the crawl, which its lamps keep out of the dark; 3 and over: round the die, under its lamps
	"hp_paint": """
	painted(col, al, rv, sd, w, rough, spec);
	if (UV2.y >= 3.0) {
		glow = COLOR.rgb * vec3(1.0, 0.88, 0.68) * (0.2 + 0.34 * smoothstep(1.6, 3.5, lp.y));
	} else if (UV2.y >= 2.0) {
		float d = min(min(abs(lp.x), abs(lp.x - 1.25)), abs(lp.x + 1.25));
		glow = COLOR.rgb * vec3(1.0, 0.9, 0.72) * (0.17 + 0.22 * exp(-d * d * 7.0) * (0.35 + 0.65 * smoothstep(0.0, 0.85, lp.y)));
	}
""",
	"hp_metal": """
	bright(col, al, UV, rv, fres, sd, rough, spec, metal);
""",
	# chequered plate: raised lozenges, each turned across the next, rubbed bright by feet
	"hp_plate": """
	vec2 q = UV / 0.058;
	vec2 id = floor(q);
	vec2 f = fract(q) - 0.5;
	float way = mod(id.x + id.y, 2.0) * 2.0 - 1.0;
	vec2 r = vec2(f.x - way * f.y, way * f.x + f.y) * 0.7071;
	vec2 e = r / vec2(0.5, 0.145);
	float d = dot(e, e);
	float fw = max(fwidth(q.x), fwidth(q.y));
	float near = 1.0 - smoothstep(0.16, 0.5, fw);
	float on = smoothstep(1.2 + fw, 0.7 - fw, d);
	float walk = n3(vec3(UV * 1.3, 2.0)) * 0.65 + n3(vec3(UV * 5.0, 4.0)) * 0.35;
	col *= 0.82 + 0.2 * walk;
	col = mix(col, col * 1.42 + 0.05, mix(0.36, on, near) * (0.35 + 0.65 * walk));
	col *= 1.0 - 0.22 * near * smoothstep(1.9, 1.2, d) * (1.0 - on);
	vec2 g = -2.0 * e / vec2(0.5, 0.145) * smoothstep(0.55, 0.85, d) * (1.0 - smoothstep(1.05, 1.35, d));
	g = vec2(g.x + way * g.y, -way * g.x + g.y) * 0.7071 * 0.055 * near;
	vec3 px = dFdx(VERTEX); vec3 py = dFdy(VERTEX);
	vec2 qx = dFdx(UV); vec2 qy = dFdy(UV);
	float det = qx.x * qy.y - qx.y * qy.x;
	if (abs(det) > 1e-14) {
		vec3 t = (px * qy.y - py * qx.y) / det;
		vec3 b = (py * qx.x - px * qy.x) / det;
		nn = normalize(nn - normalize(t) * g.x - normalize(b) * g.y);
	}
	rough = 0.56 - 0.12 * on * near;
	spec = 0.5;
	metal = 0.1;
	NORMAL = nn;
""",
	# vitreous enamel and what is printed on it (alpha 1); under 0.5 something lit, brighter toward 0
	"hp_dial": """
	if (al < 0.5) {
		glow = col * (0.5 - al) * 2.6 * (0.75 + 0.25 * clamp(dot(nn, VIEW), 0.0, 1.0));
		col *= 0.45;
		rough = 0.3;
	} else {
		col *= 0.97 + 0.05 * n3(lp * 7.0);
		col *= mix(1.0, room(rv, 0.3), 0.12);
		rough = 0.4;
		spec = 0.5;
	}
""",
	# all that turns: alpha 1 paint, less bare metal, as polished as it says
	"hp_turn": """
	int part = int(floor(UV2.y * 0.1 + 0.001));
	if (al > 0.95) { painted(col, 1.0, rv, sd, w, rough, spec); } else { bright(col, al, UV, rv, fres, sd, rough, spec, metal); }
	if (part == LAMPS) {
		float lens = 0.55 + 0.45 * clamp(dot(nn, VIEW), 0.0, 1.0);
		col = mix(COLOR.rgb * (0.55 + 0.35 * room(rv, 0.1)), COLOR.rgb, lamp);
		glow = vec3(1.0, 0.3, 0.14) * lens * (0.1 + 1.1 * lamp);
		rough = 0.2;
	} else if (part == HALOS) {
		glow = mix(vec3(0.9, 0.42, 0.06), vec3(1.25, 1.02, 0.6), hot) * (0.12 + 1.2 * hot);
	}
""",
}

const TURN := """
uniform float run = 0.0;      // 0 to 1 over a stroke
uniform float press = 0.0;    // 0 to 1: what the gauges say
uniform float lamp = 0.0;
uniform float hot = 0.0;      // the halo in the die, just struck
const vec3 AT[] = { ATS };
const vec3 AXIS[] = { AXES };
const float FAR[] = { FARS };
vec3 spin(vec3 v, vec3 a, float r) { float c = cos(r); return v * c + cross(a, v) * sin(r) + a * dot(a, v) * (1.0 - c); }
void vertex() {
	lp = VERTEX;
	int part = int(floor(UV2.y * 0.1 + 0.001));
	if (part >= 1 && part <= AT.length()) {
		vec3 a = AXIS[part - 1];
		float r = FAR[part - 1] * (part < NEEDLE ? run : press);
		VERTEX = AT[part - 1] + spin(VERTEX - AT[part - 1], a, r);
		NORMAL = spin(NORMAL, a, r);
	}
}
"""

# A burst of steam: puffs that all wait folded up in their nozzle, one after another blown out of it, slowing, swelling, thinning away.
# VERTEX the nozzle (its corner pulled out by a centimeter), UV the puff's corner, COLOR which way it blows, UV2.y the puff's own number;
# COLOR.a how far. `since`: seconds since the thump (under 0: none).
const STEAM := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float since = -1.0;
varying float age;
varying float own;
varying vec2 at;
NOISE
void vertex() {
	own = UV2.y;
	float born = own * 0.95;
	float life = 1.25 + 0.9 * fract(own * 7.31);
	age = (since - born) / life;
	at = UV;
	vec3 mid = VERTEX - vec3(UV * 0.01, 0.0);
	if (age <= 0.0 || age >= 1.0) {
		VERTEX = mid;
	} else {
		vec3 way = COLOR.rgb * 2.0 - 1.0;
		vec3 off = vec3(fract(own * 13.7), fract(own * 29.3), fract(own * 47.9)) - 0.5;
		float out_ = 1.0 - pow(max(1.0 - age, 0.0), 2.6);
		mid += (way + off * 0.42) * out_ * COLOR.a * 2.0 + vec3(0.0, 0.55 * age * age, 0.0);
		float big = mix(0.06, 0.46 + 0.24 * fract(own * 5.7), pow(max(age, 0.0), 0.6));
		float turn = own * 40.0 + age * (fract(own * 3.3) - 0.5) * 2.4;
		vec2 c = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * UV * big;
		mat3 back = transpose(mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)));
		VERTEX = mid + back * (INV_VIEW_MATRIX[0].xyz * c.x + INV_VIEW_MATRIX[1].xyz * c.y);
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float r = length(at);
	float curl = fb(vec3(at * 1.7 + own * 31.0, age * 1.6 + own * 9.0));
	float body = smoothstep(1.0, 0.25, r + (curl - 0.5) * 1.1) * smoothstep(1.0, 0.7, r);     // (gone before the edge of its square)
	ALBEDO = vec3(0.9, 0.91, 0.93) * (0.86 + 0.14 * curl);
	EMISSION = vec3(0.1, 0.1, 0.105);
	ALPHA = body * 0.8 * smoothstep(0.0, 0.06, age) * pow(max(1.0 - age, 0.0), 1.3) * step(0.0001, age) * step(age, 0.9999);
	ROUGHNESS = 1.0;
}
"""

static var _mats := {}


static func owns(b: String) -> bool:
	return b == "hp_steam" or BODY.has(b)


static func material(b: String) -> Material:
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(_code(b).replace("NOISE", FS.NOISE))
		if b == "hp_steam":
			m.render_priority = 2
		_mats[b] = m
	return _mats[b]


static func _code(b: String) -> String:
	if b == "hp_steam":
		return STEAM
	if b != "hp_turn":
		return HEAD + VERTEX + START + str(BODY[b]) + TAIL
	var at := [Vector3(0, WHEEL_Y, 0), A_AT, B_AT]
	var axis := [Vector3.RIGHT, Vector3.BACK, Vector3.BACK]
	var far := [TAU * 1.5, TAU, -TAU * 5.0 / 3.0]     # (each comes to rest looking as it did: eight spokes, six, three)
	for i in DIALS.size():
		at.append(DIALS[i][0])
		axis.append(DIALS[i][1])
		far.append(-float(NEEDLE_SPAN[i]))
	var v := func(p: Vector3) -> String: return "vec3(%.5f, %.5f, %.5f)" % [p.x, p.y, p.z]
	var turn := TURN.replace("ATS", ", ".join(at.map(v))).replace("AXES", ", ".join(axis.map(v))) \
			.replace("FARS", ", ".join(far.map(func(f: float) -> String: return "%.6f" % f))).replace("NEEDLE", str(NEEDLES))
	return HEAD + turn + START + str(BODY[b]).replace("LAMPS", str(LAMP)).replace("HALOS", str(HALO)) + TAIL


# (fx_warmup.gd: one of each)
static func materials() -> Array:
	return (BODY.keys() + ["hp_steam"]).map(material)
