# The materials of the undercroft's pieces (undercroft_pieces.gd), by name:
#   stone   the dungeon walls' own stone shader (refined_masonry.gd), so a piece in a row of those walls matches them, with a
#           few things more for the color's alpha 0.55, a rough-hewn block: its face swells and dips, its edges are worn
#   hung    the same for what is up high or by a fire: no damp and moss, one pattern running on from bay to bay
#   fine    the same for small things: no cracks either
#   column  the same for turned columns, in the UV's own space (x once round, y metres up; UV2.x the drum's number, 0 the base
#           and the capital; -1: any small turned part, its UV in metres, no joints): the joints between a drum's stones, and cracks, other ones on each column
#   oak     old timber (UV: metres across the grain, metres along it)
#   char    logs and coals in a fire (alpha: how hot, 0..1): bark burnt to blocks, the seams between them glowing
#   glass   bottles under dust (alpha 1), and their sealing wax (0.4)
#   runner  a worn red carpet (UV: metres across from its middle, metres along; red channel: how trodden; green 1: a
#           length laid end to end with others; blue: its hem and fringe)
#   chalk   a slate (alpha 0) and chalk on it (1)
# and by other files' names: "wood", "iron" (refined_masonry.gd), "x_..." (fine_kit.gd), "flame:..." (flame_fx.gd), "web" (cobweb.gd)
extends RefCounted

const Masonry = preload("res://scripts/refined_masonry.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const Cobweb = preload("res://scripts/cobweb.gd")

const NOISE := """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
"""

const OWN := {
	"oak": """
void fragment() {
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float far = 1.0 - smoothstep(0.0015, 0.006, px);
	vec2 p = UV + vec2(vn(UV * vec2(3.0, 0.9)) * 0.06, 0.0);
	float broad = vn(vec2(p.x * 34.0, p.y * 1.4));
	float streak = mix(0.5, vn(vec2(p.x * 118.0, p.y * 4.5 + 3.0)), far);
	float pore = smoothstep(0.66, 0.82, vn(vec2(p.x * 270.0, p.y * 13.0 + 7.0))) * far;
	float split = 1.0 - smoothstep(0.0, 0.05, abs(vn(vec2(p.x * 13.0 + 5.0, p.y * 0.8)) - 0.5));
	split *= smoothstep(0.55, 0.7, vn(UV * vec2(5.0, 1.3) + 21.0));
	vec3 col = COLOR.rgb * (0.74 + 0.36 * broad) * (0.86 + 0.28 * streak);
	col *= (1.0 - 0.32 * pore) * (1.0 - 0.45 * split);
	col = mix(col, vec3(0.36, 0.33, 0.29), 0.22 * vn(UV * 6.0 + 2.0));   // (dust, and gray with age)
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
	float height = (streak - 0.5) * 0.0012 - pore * 0.0008 - split * 0.0025 * far;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	grad *= min(1.0, abs(det) * 0.5 / max(length(grad), 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * far);
}
""",
	"char": """
void fragment() {
	float heat = COLOR.a;
	vec2 g = UV * vec2(27.0, 13.0) + (vec2(vn(UV * 30.0), vn(UV * 30.0 + 9.0)) - 0.5) * 0.8;
	g.x += 0.5 * floor(g.y);
	vec2 f = fract(g);
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float seam = 1.0 - smoothstep(0.01, 0.11 + px * 14.0, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	float id = h21(floor(g) + 5.0);
	// it breathes: slowly, each patch in its own time
	float breath = 0.8 + 0.2 * sin(TIME * 0.9 + vn(UV * 5.0) * 9.0);
	float lit = smoothstep(0.42, 1.0, heat + (vn(UV * 8.0 + 3.0) - 0.5) * 0.9);
	float ash = smoothstep(0.55, 0.85, vn(UV * 19.0 + 7.0)) * heat;
	vec3 col = COLOR.rgb * (0.7 + 0.6 * id) * (1.0 - 0.5 * seam);
	col = mix(col, vec3(0.42, 0.4, 0.38), ash * 0.55 * (1.0 - seam));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	float glow = lit * (seam * 0.8 + 0.35 * smoothstep(0.55, 1.0, id) * lit) * breath;
	EMISSION = mix(vec3(0.75, 0.07, 0.01), vec3(1.0, 0.36, 0.07), clamp(glow * 1.3, 0.0, 1.0)) * glow * 1.7;
}
""",
	"glass": """
varying vec3 up;
varying vec3 at;
void vertex() { up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; at = VERTEX; }
void fragment() {
	float wax = 1.0 - step(0.7, COLOR.a);
	float px = max(fwidth(at.x), fwidth(at.y));
	float n = vn(at.xz * 60.0 + UV * 30.0) * 0.6 + vn(at.xy * 130.0 + UV * 11.0) * 0.4;
	n = mix(n, 0.5, smoothstep(0.004, 0.014, px));
	float top = smoothstep(-0.25, 0.75, normalize(up).y);
	float dust = (0.18 + 0.7 * top) * (0.55 + 0.7 * n) * (1.0 - 0.6 * wax);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * (1.0 - wax);
	vec3 col = COLOR.rgb * (1.0 + rim * 1.6) * (0.9 + 0.2 * n * wax);
	col = mix(col, vec3(0.43, 0.4, 0.35), clamp(dust, 0.0, 1.0) * 0.5);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(mix(0.12, 0.8, clamp(dust * 0.9, 0.0, 1.0)), 0.5, wax);
	SPECULAR = 0.5;
}
""",
	"runner": """
varying float own;
void vertex() { own = h21(floor(MODEL_MATRIX[3].xz * 2.0 + 0.5)) * 40.0; }
float felt(vec2 p) { return vn(p * 5.0 + 60.0) * 0.6 + vn(p * 17.0 + 64.0) * 0.4; }
void fragment() {
	float x = abs(UV.x);
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float n = felt(UV);
	if (COLOR.g > 0.5) {   // (a 3 m length: worn its own way in the middle, all lengths alike where they meet)
		n = mix(felt(vec2(UV.x, UV.y > 1.5 ? UV.y - 3.0 : UV.y)), felt(UV + own), smoothstep(0.0, 0.7, UV.y) * (1.0 - smoothstep(2.3, 3.0, UV.y)));
	}
	float edge = x + (n - 0.5) * 0.004;
	vec3 col = mix(vec3(0.315, 0.14, 0.125), vec3(0.24, 0.108, 0.1), n);
	// the border: a dark band between two old-gold lines, small diamonds along it
	float band = smoothstep(0.605, 0.61 + px, edge) * (1.0 - smoothstep(0.75 - px, 0.755, edge));
	col = mix(col, vec3(0.135, 0.075, 0.08), band);
	float line = band * (1.0 - smoothstep(0.012, 0.014 + px, min(abs(edge - 0.623), abs(edge - 0.738))));
	vec2 dq = vec2((edge - 0.68) / 0.036, (fract(UV.y / 0.12) - 0.5) * 0.12 / 0.046);
	float dia = 1.0 - smoothstep(0.85, 1.0 + px * 25.0, abs(dq.x) + abs(dq.y));
	col = mix(col, vec3(0.4, 0.335, 0.22), max(line, dia * band) * 0.85);
	// trodden: paler down the middle and over the noses, dusty at the sides
	float tread = exp(-UV.x * UV.x / 0.16) * (0.35 + 0.65 * COLOR.r) * (0.55 + 0.8 * n);
	col = mix(col, vec3(0.38, 0.28, 0.245), clamp(tread, 0.0, 1.0) * 0.75);
	col = mix(col, vec3(0.3, 0.25, 0.225), (1.0 - COLOR.r) * 0.2 * n);
	// the weave
	float far = 1.0 - smoothstep(0.0015, 0.004, px);
	float w = sin(UV.y * 900.589895) * sin(UV.x * 700.0) * far;
	col = mix(col, vec3(0.42, 0.35, 0.24) * (0.7 + 0.5 * vn(vec2(UV.x * 9.0, UV.y * 3.0 + 7.0))), COLOR.b);   // its knotted end
	col *= 0.93 + 0.1 * w + 0.14 * (n - 0.5);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
""",
	"chalk": """
void fragment() {
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float n = mix(vn(UV * 420.0) * 0.6 + vn(UV * 170.0) * 0.4, 0.5, smoothstep(0.001, 0.003, px));
	vec3 col = mix(COLOR.rgb, COLOR.rgb * (0.62 + 0.55 * n), COLOR.a);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.6, 1.0, COLOR.a);
	SPECULAR = 0.3;
}
""",
}

const KNOBS := """
uniform float lift = 0.0;     // stands this much higher than its own numbers say
uniform float bond = 1.0;     // 0: the pattern runs on over neighbors in every direction
uniform float turned = 0.0;   // the round length, m, of a column's shaft (0: not a column)
uniform float cracked = 1.0;  // how much the walls' own cracks show
uniform float mossy = 1.0;    // and their moss
"""

# (put in before the color is given away: `col`, `height`, `q`, `px`, `n`, `fine` are the masonry's)
const MORE := """
	float hewn = step(0.52, COLOR.a) * step(COLOR.a, 0.58);
	{
		float hw = vn(q * 3.1 + 40.0) * 0.6 + vn(q * 7.7 + 51.0) * 0.4;
		float wide = 1.0 - smoothstep(0.02, 0.09, px);
		height += hewn * hw * 0.03 * wide;
		col *= 1.0 + hewn * (hw - 0.5) * 0.22;
	}
	if (turned > 0.0 && UV2.x > -0.5) {
		vec2 c = q;
		float own = h21(floor(shift.xz * 2.0 + 0.513) + 7.0);
		// the joints of a drum: two or three stones round it, the first where its pattern begins and ends
		float k = UV2.x > 0.5 ? 2.0 + step(0.5, h21(vec2(UV2.x, 3.0))) : 2.0;
		float j = fract(c.x / turned * k);
		float dj = min(j, 1.0 - j) / k * turned + (fine - 0.5) * 0.004;
		float open = 1.0 - smoothstep(0.002, 0.009 + px, dj);
		col *= 0.9 + 0.2 * h21(vec2(UV2.x, floor(c.x / turned * k) + own));
		// a crack or two: straight runs with hard corners, thin at the ends, wandering over the joints
		c.x = UV.x * turned;
		for (int i = 0; i < 2; i++) {
			vec2 id = vec2(float(i) + own * 13.0, 0.5);
			float y0 = 0.5 + float(i) * 1.1 + 0.6 * h21(id + 1.0);
			float len = 0.45 + 0.5 * h21(id + 2.0);
			float v = (c.y - y0) / len;
			if (v > 0.0 && v < 1.0) {
				float s = c.y / 0.09;
				float a = h21(vec2(floor(s), id.x + 5.0)) - 0.5;
				float b = h21(vec2(floor(s) + 1.0, id.x + 5.0)) - 0.5;
				float at = (h21(id + 3.0) + (v - 0.5) * 0.1 * (h21(id + 4.0) - 0.5)) * turned + mix(a, b, fract(s)) * 0.06;
				float dx = abs(mod(c.x - at + turned * 0.5, turned) - turned * 0.5) / sqrt(1.0 + (b - a) * (b - a) * 0.45);
				float w = 0.006 * sqrt(4.0 * v * (1.0 - v)) * (0.6 + 0.8 * vn(vec2(c.y * 21.0, id.x))) + px * 0.35;
				open = max(open, (1.0 - smoothstep(w * 0.4, w, dx)) * 0.85);
			}
		}
		col *= 1.0 - 0.66 * open;
		height -= open * 0.009;
	}
"""

static var _mats := {}
static var _sh: Shader


static func _shader() -> Shader:
	if _sh == null:
		var code: String = Masonry.SHADER
		for r: Array in [["uniform float cond = 0.0;", "uniform float cond = 0.0;" + KNOBS], ["	lp = VERTEX;", "	lp = VERTEX + vec3(0.0, lift, 0.0);"],
				["	q.x += line * 0.37;", "	line *= bond;\n	if (turned > 0.0 && UV2.x < -0.5) { q = UV; } else if (turned > 0.0) { q = vec2(fract(UV.x + h21(vec2(UV2.x, 1.0)) * step(0.5, UV2.x)) * turned, UV.y); }\n	q.x += line * 0.37 * step(turned, 0.0);"],
				["		want *= keep;", "		want *= keep * cracked;"], ["		moss *= keep;", "		moss *= keep * mossy * (turned > 0.0 && UV2.x < -0.5 ? 0.0 : 1.0);"],
				# (a piece on an odd whole metre stood just where these two round up or down: its pixels couldn't agree, and it came out striped)
				["shift.x : shift.z) * 0.5 + 0.5) * 7.0 + floor(shift.y / 1.5 + 0.5)", "shift.x : shift.z) * 0.5 + 0.507) * 7.0 + floor(shift.y / 1.5 + 0.507)"], ["	ALBEDO = pow(", MORE + "	ALBEDO = pow("]]:
			assert(code.count(r[0]) == 1, "undercroft_shaders: refined_masonry.gd's shader has changed: " + str(r[0]))
			code = code.replace(r[0], r[1])
		_sh = load("res://scripts/shader_ahead.gd").of(code)
	return _sh


static func material(name: String) -> Material:
	if FK.owns(name):
		return FK.material(name)
	match name:
		"wood", "iron": return Masonry._mat(name)
		"flame:fire", "flame:candle": return FlameFX.material(name.get_slice(":", 1))
		"web": return Cobweb.material()
	if _mats.has(name):
		return _mats[name]
	var m := ShaderMaterial.new()
	if OWN.has(name):
		m.shader = load("res://scripts/shader_ahead.gd").of("shader_type spatial;\nrender_mode diffuse_burley;\n" + NOISE + OWN[name])
	else:
		m.shader = _shader()
	match name:
		"hung":
			m.set_shader_parameter("lift", 5.0)
			m.set_shader_parameter("bond", 0.0)
			m.set_shader_parameter("cracked", 0.6)
			m.set_shader_parameter("mossy", 0.0)
		"fine":
			m.set_shader_parameter("lift", 5.0)
			m.set_shader_parameter("bond", 0.0)
			m.set_shader_parameter("cracked", 0.0)
			m.set_shader_parameter("mossy", 0.0)
		"column":
			m.set_shader_parameter("turned", 2.66)
			m.set_shader_parameter("cracked", 0.0)
			m.set_shader_parameter("mossy", 0.6)
	_mats[name] = m
	return m


# Those made here (fx_warmup.gd; the other files warm up their own).
static func materials() -> Array:
	return [material("stone"), material("hung"), material("fine"), material("column")] + OWN.keys().map(material)


# A mesh's material and what else it needs.
static func dress(mi: MeshInstance3D, name: String) -> void:
	mi.material_override = material(name)
	if FK.owns(name):
		FK.dress(mi, name)
	elif name.begins_with("flame:"):
		FlameFX.dress(mi)
	elif name == "runner":
		mi.set_meta("clean", true)
	elif name == "web":
		Cobweb.dress(mi)
	elif name in ["char", "glass", "chalk"]:
		mi.set_meta("no_grime", true)
