# The large surfaces of the map Take a Number (office_pieces.gd): painted wall, tile, waxed floor tiles, carpet tiles, a hung ceiling, the cloth of
# a cubicle wall, window glass. One shader each, with only its own substance in it: a wall fills the screen, and a built-in graphics chip has to
# keep up. What is small is drawn by the pen's own (beach_pieces_shaders.gd), with an office's steel and paint in it ("of_things").
#   UV     meters: along and up a wall, x and z of a floor or ceiling
#   COLOR  as seen; its alpha is the substance's own (below)
# No textures, no particles, no instance uniforms.
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")
const Pen = preload("res://scripts/beach_pieces_shaders.gd")

const HEAD := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
// the normal tilted by the slope g of a height drawn over q (both in meters)
vec3 tip(vec3 nn, vec3 p, vec2 q, vec2 g) {
	vec3 px = dFdx(p); vec3 py = dFdy(p);
	vec2 qx = dFdx(q); vec2 qy = dFdy(q);
	float d = qx.x * qy.y - qx.y * qy.x;
	if (abs(d) < 1e-14) { return nn; }
	vec3 t = (px * qy.y - py * qx.y) / d;
	vec3 b = (py * qx.x - px * qy.x) / d;
	return normalize(nn - normalize(t) * g.x - normalize(b) * g.y);
}
// the ceiling's rows of tubes, as a waxed floor shows them
float tubes(vec3 rv) {
	vec2 q = rv.xz / max(rv.y, 0.12);
	vec2 c = abs(fract(q * vec2(0.62, 0.62)) - 0.5);
	return smoothstep(0.16, 0.05, c.x) * smoothstep(0.36, 0.2, c.y) * smoothstep(0.1, 0.35, rv.y);
}
void fragment() {
	vec3 col = COLOR.rgb;
	float al = COLOR.a;
	vec3 nn = normalize(NORMAL);
	float w = max(length(dFdx(lp)), length(dFdy(lp))) + 1e-6;
	float rough = 0.85; float spec = 0.25;
	vec3 glow = vec3(0.0);
"""
const TAIL := """
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(max(glow, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough; SPECULAR = spec;
	NORMAL = nn;
}
"""

const BODY := {
	# painted plasterboard: a roller's peel, thirty years of hands and chair backs. alpha: how clean it is kept
	"of_wall": """
	float cloud = fb(vec3(UV * 0.8, 2.0));
	float hands = fb(vec3(UV * vec2(2.4, 5.0), 7.0));
	col *= 0.95 + 0.07 * cloud;
	float low = smoothstep(1.15, 0.0, UV.y);
	col = mix(col, col * vec3(0.80, 0.75, 0.67), smoothstep(0.46, 0.8, hands + 0.22 * low) * (0.32 + 0.4 * low) * (1.0 - 0.7 * al));
	vec2 s = vec2(UV.x * 3.1, UV.y * 26.0);                         // chair backs and trolleys: short dark strokes, knee to hip high
	float who = h3(vec3(floor(s), 4.0));
	float mark = step(0.93, who) * smoothstep(0.5, 0.3, abs(fract(s.x) - 0.5)) * smoothstep(0.42, 0.18, abs(fract(s.y) - 0.5 + 0.2 * sin(s.x * 5.0)));
	col *= 1.0 - 0.32 * mark * smoothstep(1.0, 0.75, UV.y) * smoothstep(0.1, 0.25, UV.y) * seen(26.0, w) * (1.0 - 0.6 * al);
	float peel = n3(vec3(UV * 150.0, 1.0));
	vec2 g = vec2(n3(vec3(UV * 150.0 + vec2(0.4, 0.0), 1.0)) - peel, n3(vec3(UV * 150.0 + vec2(0.0, 0.4), 1.0)) - peel);
	nn = tip(nn, VERTEX, UV, g * 0.55 * seen(110.0, w));
	rough = 0.62; spec = 0.3;
""",
	# glazed wall tiles, 15 cm. alpha: how clean the grout is
	"of_tile": """
	vec2 t = UV / 0.15;
	vec2 id = floor(t); vec2 f = fract(t);
	vec2 d = min(f, 1.0 - f) * 0.15;
	float joint = 1.0 - smoothstep(0.0014, 0.0032 + w, min(d.x, d.y));
	float see = seen(6.7, w);
	col *= 0.94 + 0.09 * h3(vec3(id, 3.0)) * see + 0.03 * fb(vec3(UV * 2.0, 1.0));
	col = mix(col, vec3(0.50, 0.47, 0.42) * (0.75 + 0.35 * al), joint * mix(0.25, 1.0, see));
	vec2 e = smoothstep(vec2(0.012), vec2(0.0), d) * sign(f - 0.5);
	nn = tip(nn, VERTEX, UV, (-e * 0.35 + (vec2(h3(vec3(id, 5.0)), h3(vec3(id, 6.0))) - 0.5) * 0.05) * seen(30.0, w));
	rough = mix(0.17, 0.9, joint); spec = 0.5;
""",
	# vinyl floor tiles, 30 cm, two shades in turn, waxed and scuffed. alpha: how far the second shade is from the first
	"of_vinyl": """
	vec2 t = UV / 0.3;
	vec2 id = floor(t); vec2 f = fract(t);
	vec2 d = min(f, 1.0 - f) * 0.3;
	float turn = mod(id.x + id.y, 2.0);
	col *= mix(1.0, 0.72, turn * al * seen(3.4, w) + 0.5 * al * (1.0 - seen(3.4, w)));
	vec2 grain = turn > 0.5 ? UV.yx : UV;                              // each laid across the last
	float fleck = n3(vec3(grain * vec2(24.0, 120.0), h3(vec3(id, 1.0)) * 9.0));
	col *= 1.0 + (smoothstep(0.62, 0.8, fleck) - smoothstep(0.38, 0.2, fleck)) * 0.13 * seen(100.0, w);
	col *= 0.95 + 0.08 * h3(vec3(id, 2.0)) * seen(3.4, w);
	float worn = fb(vec3(UV * 0.7, 3.0));
	col *= 1.0 - 0.45 * (1.0 - smoothstep(0.0006, 0.002 + w, min(d.x, d.y))) * seen(3.4, w);
	float heel = smoothstep(0.78, 0.83, n3(vec3(UV.x * 9.0 + UV.y * 3.0, UV.y * 38.0 - UV.x * 12.0, 5.0)) * 0.7 + worn * 0.4);
	col *= 1.0 - 0.25 * heel * seen(38.0, w);
	rough = 0.2 + 0.4 * smoothstep(0.35, 0.7, worn) + 0.3 * heel; spec = 0.45;
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nn), 0.0)).xyz;
	glow = vec3(0.86, 0.90, 0.78) * tubes(rv) * (0.05 + 0.3 * pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 3.0)) * (1.0 - smoothstep(0.3, 0.75, worn));
""",
	# carpet tiles, half a meter, loop pile, every other one turned. alpha: how clean
	"of_carpet": """
	vec2 t = UV / 0.5;
	vec2 id = floor(t); vec2 f = fract(t);
	float turn = mod(id.x + id.y, 2.0);
	vec2 q = turn > 0.5 ? UV.yx : UV;
	col *= mix(1.0, 0.92, turn * seen(2.0, w)) * (0.96 + 0.07 * h3(vec3(id, 1.0)));
	float row = sin(q.x * 720.0) * 0.5 + 0.5;
	float loop = n3(vec3(q * vec2(230.0, 170.0), 1.0));
	col *= mix(0.94, 0.72 + 0.28 * row + 0.26 * loop, seen(150.0, w));
	float fleck = h3(vec3(floor(q * 170.0), 3.0));                    // a thread of another color here and there: it hides the dirt
	col = mix(col, vec3(0.62, 0.42, 0.30), step(0.94, fleck) * 0.4 * seen(170.0, w) + 0.024 * (1.0 - seen(170.0, w)));
	col = mix(col, vec3(0.34, 0.42, 0.45), step(fleck, 0.05) * 0.5 * seen(170.0, w));
	vec2 d = min(f, 1.0 - f) * 0.5;
	col *= 1.0 - 0.22 * (1.0 - smoothstep(0.001, 0.004 + w, min(d.x, d.y))) * seen(2.0, w);
	float path = fb(vec3(UV * 0.35, 9.0));
	col = mix(col, col * vec3(0.84, 0.80, 0.74), smoothstep(0.42, 0.66, path) * 0.7 * (1.0 - al));
	float spill = smoothstep(0.76, 0.79, fb(vec3(UV * 1.7, 4.0)) + 0.06 * n3(vec3(UV * 14.0, 2.0)));       // somebody's coffee
	col *= mix(vec3(1.0), vec3(0.70, 0.60, 0.50), spill * (1.0 - al));
	rough = 0.97; spec = 0.05;
""",
	# mineral tiles, 60 cm, lying in white bars; pinholes and worm tracks. alpha: how new
	"of_ceil": """
	vec2 t = UV / 0.6;
	vec2 id = floor(t); vec2 f = fract(t);
	vec2 d = min(f, 1.0 - f) * 0.6;
	float bar = 1.0 - smoothstep(0.0115, 0.0125 + w * 0.7, min(d.x, d.y));
	float gap = (1.0 - smoothstep(0.0, 0.004 + w, abs(min(d.x, d.y) - 0.0155))) * seen(60.0, w);
	float hole = smoothstep(0.70, 0.76, n3(vec3(UV * 88.0, h3(vec3(id, 1.0)) * 20.0)));
	float worm = smoothstep(0.035, 0.0, abs(n3(vec3(UV * vec2(38.0, 26.0), h3(vec3(id, 2.0)) * 20.0)) - 0.5)) * step(0.5, n3(vec3(UV * 9.0, 3.0)));
	vec3 c = col * (0.96 + 0.05 * h3(vec3(id, 4.0)));
	c *= 1.0 - 0.30 * max(hole, worm * 0.8) * seen(60.0, w) - 0.05 * (1.0 - seen(60.0, w));
	float wet = step(0.965, h3(vec3(id, 6.0)));                       // one tile in thirty has had water through it
	float r = length(f - vec2(0.35 + 0.3 * h3(vec3(id, 7.0)), 0.5)) + 0.14 * n3(vec3(UV * 9.0, 5.0));
	c = mix(c, c * vec3(0.80, 0.66, 0.46), wet * (1.0 - al) * (smoothstep(0.42, 0.36, r) * 0.45 + smoothstep(0.045, 0.0, abs(r - 0.38)) * 0.6));
	col = mix(c * (1.0 - 0.45 * gap), vec3(0.88, 0.88, 0.85), bar);
	rough = mix(0.95, 0.4, bar); spec = 0.2;
	glow = col * 0.10;                                                // (what the floor throws back up at it)
""",
	# the cloth on a cubicle wall. alpha: how light its weft is
	"of_cloth": """
	vec2 q = UV * 420.0;
	float over = step(0.5, fract((floor(q.x) + floor(q.y)) * 0.5));
	float th = mix(sin(fract(q.x) * 3.14159), sin(fract(q.y) * 3.14159), over);
	float slub = n3(vec3(UV.x * 30.0, UV.y * 420.0, 1.0)) * 0.5 + n3(vec3(UV.x * 420.0, UV.y * 30.0, 2.0)) * 0.5;
	col *= mix(0.9, 0.62 + 0.38 * th, seen(300.0, w)) * (0.86 + 0.28 * slub);
	col = mix(col, col * 1.35 + 0.05, over * al * 0.5 * seen(300.0, w));
	col *= 0.93 + 0.12 * fb(vec3(UV * 1.6, 5.0));
	rough = 0.96; spec = 0.08;
""",
}

# Panes: you see through them, but they are there.
const GLASS := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, shadows_disabled;
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
void fragment() {
	float edge = pow(max(1.0 - abs(dot(normalize(NORMAL), VIEW)), 0.0), 3.0);
	float s = UV.x * 0.8 + UV.y * 0.55 + COLOR.a * 3.0;
	float streak = smoothstep(0.42, 0.5, fract(s)) * smoothstep(0.66, 0.6, fract(s)) + 0.5 * smoothstep(0.74, 0.77, fract(s)) * smoothstep(0.82, 0.8, fract(s));
	float hands = smoothstep(0.55, 0.8, fb(vec3(UV * 3.0, COLOR.a * 9.0))) * smoothstep(1.7, 1.0, UV.y);
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.08; SPECULAR = 0.5;
	ALPHA = clamp(0.07 + 0.045 * streak + 0.35 * edge + 0.06 * hands, 0.0, 0.6);
}
"""

# What is small (the pen's SOLID) in an office: its steel is brushed and wiped, not weathered brass, its paint and plastic are scuffed here and there.
const SHEET := 11   # (a substance of its own: big polished sheets, an elevator's doors: tall soft streaks and no hand marks)
const STEEL := """	} else if (sub == 11) {
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float brush = n3(vec3(lp.x * 640.0 + seed * 9.0, lp.y * 7.0, lp.z * 640.0)) - 0.5;
		float streak = n3(vec3((lp.x + lp.z) * 6.0, lp.y * 0.25, seed * 3.0)) * 0.65 + n3(vec3((lp.x + lp.z) * 23.0, lp.y * 0.4, seed)) * 0.35;
		col = base * (0.80 + 0.36 * streak) * mix(0.88, 1.12, room(rv)) * (1.0 + 0.12 * brush * seen(640.0, pw));
		glow = base * 0.10;
		metal = 0.3; rough = 0.34 + 0.1 * brush; spec = 0.6;
	} else if (sub == METAL) {
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float brush = n3(vec3(lp.x * 640.0 + seed * 9.0, lp.y * 7.0, lp.z * 640.0)) - 0.5;
		float hands = smoothstep(0.52, 0.80, fb(lp * 3.1 + seed * 5.0));
		col = base * mix(0.80, 1.14, room(rv)) * (1.0 + 0.16 * brush * seen(640.0, pw)) * (1.0 - 0.10 * hands);
		glow = base * 0.10;
		metal = 0.3; rough = 0.30 + 0.22 * hands + 0.1 * brush; spec = 0.6;
	} else if (sub == GLOSS) {
		col = base * (0.95 + 0.09 * fb(lp * 5.0 + seed));
		float scuff = smoothstep(0.75, 0.80, n3(lp * 46.0 + seed * 3.0) * 0.6 + n3(lp * 13.0) * 0.4) * seen(46.0, pw);
		col = mix(col, col * 0.8 + 0.07, scuff * 0.5);
		rough = mix(0.30, 0.62, scuff); spec = 0.5;
"""

static var _mats := {}


static func owns(b: String) -> bool:
	return BODY.has(b) or b in ["of_glass", "of_things"]


static func material(b: String) -> ShaderMaterial:
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of((GLASS if b == "of_glass" else _things() if b == "of_things" else HEAD + BODY[b] + TAIL).replace("NOISE", FS.NOISE))
		_mats[b] = m
	return _mats[b]


static func _things() -> String:
	var c: String = Pen.SOLID
	var a := c.find("	} else if (sub == METAL) {")
	var b := c.find("	} else if (sub == ROUGH) {")
	return c.substr(0, a) + STEEL + c.substr(b)


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return (BODY.keys() + ["of_glass", "of_things"]).map(material)
