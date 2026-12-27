# The surfaces of the opera house (choir_pieces.gd): velvet and paper with a peacock feather in it, quilted felt, painted brick, painted
# boards, the painted sky of its ceiling, a carpet, stage boards, painted canvas. One shader each with only its own substance in it, as
# museum_room_shaders.gd's: these are walls and floors, and those fill the screen. UV in meters; COLOR as seen, its alpha as each one
# says; UV2.y a number of its own. No textures, no particles, no instance uniforms.
extends RefCounted

const MS = preload("res://scripts/museum_room_shaders.gd")

const TWO := ["ch_canvas"]        # (seen from both sides)

# A feather's eye round the origin, p in units of its own length, its foot at -y: [how much figure, how much of its heart].
const FEATHER := """
vec2 feather(vec2 p) {
	float r = length(p * vec2(1.35, 1.0) - vec2(0.0, 0.04 - 0.25 * p.y * p.y));
	float eye = smoothstep(0.30, 0.285, r) - smoothstep(0.235, 0.22, r) + smoothstep(0.17, 0.155, r);
	float heart = smoothstep(0.10, 0.085, length(p * vec2(1.0, 0.85) + vec2(0.0, 0.02)));
	float a = atan(p.x, p.y + 0.42);
	float s = length(p + vec2(0.0, 0.42));
	float barb = smoothstep(0.35, 0.6, abs(fract(a * 7.0) - 0.5) * 2.0) * smoothstep(0.80, 0.74, s + abs(a) * 0.16) * step(0.31, r) * smoothstep(0.1, 0.16, s);
	float stem = smoothstep(0.014, 0.008, abs(p.x)) * step(p.y, -0.26);
	return vec2(clamp(max(max(eye, barb * 0.75), stem), 0.0, 1.0), heart);
}
// feathers in rows, every other row half a step on; q in feathers
vec2 plume(vec2 q) {
	float row = floor(q.y);
	q.x += 0.5 * mod(row, 2.0);
	return feather(vec2(fract(q.x) - 0.5, fract(q.y) - 0.5) * vec2(1.0, 1.12));
}
"""
# A peacock's train: rows of the same feather, each row's tips over the feet of the one above it. z: how deep in another's shade.
const TRAIN := """
vec3 train(vec2 q) {
	const float ROW = 0.56;
	float row = floor(q.y / ROW);
	float shade = 0.0;
	for (int i = 1; i >= 0; i--) {
		float r = row - float(i);
		vec2 p = vec2(fract(q.x + 0.5 * mod(r, 2.0)) - 0.5, q.y - r * ROW);
		float edge = length(p) - 0.80 + abs(atan(p.x, p.y)) * 0.16;
		if (edge < 0.0) {
			return vec3(feather(p - vec2(0.0, 0.42)), shade * step(float(i), 0.5));
		}
		shade = exp(-edge * 14.0);
	}
	return vec3(0.0, 0.0, 1.0);
}
"""

const BODY := {
	# Cut velvet with peacock feathers standing in it (alpha: how much gold is in them).
	"ch_plume": """
	vec2 f = plume(UV / vec2(0.36, 0.44));
	float hide = smoothstep(0.012, 0.045, far);
	float fig = mix(f.x, 0.4, hide);
	float brushed = fb2(UV * vec2(2.1, 1.3) + sd);
	float facing = clamp(dot(nn, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 1.7);
	vec3 pile = col * (0.62 + 0.42 * brushed + 0.8 * rim);
	vec3 gold = mix(col * 1.75 + vec3(0.02, 0.05, 0.04), vec3(0.74, 0.56, 0.26), al);
	col = mix(pile, gold * (0.8 + 0.25 * brushed), fig * 0.62);
	col = mix(col, vec3(0.78, 0.6, 0.3) * (0.4 + 0.6 * al), f.y * (1.0 - hide) * 0.7);
	rough = 0.94;
	spec = 0.12;
""",
	# The same velvet for a whole wall: the feathers overlap like a peacock's train, so that no row ends in a line.
	"ch_train": """
	vec3 f = train(UV / 0.44);
	float hide = smoothstep(0.012, 0.05, far);
	float fig = mix(f.x, 0.42, hide);
	float brushed = fb2(UV * vec2(2.1, 1.3) + sd);
	float facing = clamp(dot(nn, VIEW), 0.0, 1.0);
	vec3 pile = col * (0.66 + 0.4 * brushed + 0.8 * pow(1.0 - facing, 1.7)) * (1.0 - 0.55 * f.z * (1.0 - hide));
	vec3 gold = mix(col * 1.75 + vec3(0.02, 0.05, 0.04), vec3(0.74, 0.56, 0.26), al);
	col = mix(pile, gold * (0.8 + 0.25 * brushed), fig * 0.55);
	col = mix(col, vec3(0.78, 0.6, 0.3) * (0.4 + 0.6 * al), f.y * (1.0 - hide) * 0.7);
	rough = 0.94;
	spec = 0.12;
""",
	# Felt quilted in diamonds, a button where the seams cross.
	"ch_quilt": """
	vec2 q = vec2(u + v * 0.62, u - v * 0.62) / 0.3;
	vec2 c = fract(q) - 0.5;
	vec2 e = 0.5 - abs(c);
	float dome = e.x * e.y * 4.0;
	float near = seen(6.0, far);
	vec2 g = vec2(-sign(c.x) * e.y - sign(c.y) * e.x, (-sign(c.x) * e.y + sign(c.y) * e.x) * 0.62) * 1.5 * near;
	nn = tip(nn, VERTEX, UV, g * 0.34);
	float butt = 1.0 - smoothstep(0.045, 0.06, length(vec2(e.x + e.y, (e.x - e.y) * 0.62)));
	col *= 0.62 + 0.42 * sqrt(clamp(dome, 0.0, 1.0)) + 0.1 * (fb2(UV * 9.0) - 0.5);
	col = mix(col, vec3(0.62, 0.45, 0.2), butt * near);
	rough = 0.95;
	spec = 0.1;
""",
	# Striped paper: a broad stripe with small stars, a narrow one, a gilt line either side (alpha: how much the stripes differ).
	"ch_stripe": """
	float x = fract(u / 0.26);
	float aw = far / 0.26;
	float b = smoothstep(0.62 - aw, 0.62 + aw, x) - smoothstep(0.94 - aw, 0.94 + aw, x);
	float li = max(1.0 - smoothstep(0.012, 0.012 + aw, abs(x - 0.58)), 1.0 - smoothstep(0.012, 0.012 + aw, abs(x - 0.98)));
	vec2 p = vec2(x * 0.26 - 0.075, (fract(v / 0.3 + 0.5 * mod(floor(u / 0.26), 2.0)) - 0.5) * 0.3);
	float sa = atan(p.y, p.x);
	float star = 1.0 - smoothstep(-far, far, length(p) - 0.021 * (0.45 + 0.55 * pow(abs(cos(sa * 2.0)), 3.0)));
	vec3 pale = mix(col, vec3(0.95, 0.91, 0.82), 0.72 * al);
	vec3 c2 = mix(pale, col, b);
	c2 = mix(c2, vec3(0.75, 0.57, 0.28), li * 0.75 * seen(30.0, far));
	c2 = mix(c2, col, star * 0.8 * seen(12.0, far));
	col = c2 * (0.95 + 0.08 * fb2(UV * 0.9));
	rough = 0.86;
	spec = 0.18;
""",
	# Brick painted over, many times (alpha 1: well kept; toward 0 the paint has chipped off).
	"ch_brick": """
	vec2 t = vec2(u / 0.235, v / 0.08);
	float row = floor(t.y);
	t.x += 0.5 * mod(row, 2.0);
	vec2 id = vec2(floor(t.x), row);
	vec2 f = fract(t);
	vec2 d = vec2(min(f.x, 1.0 - f.x) * 0.235, min(f.y, 1.0 - f.y) * 0.08);
	float cd = min(d.x, d.y) + (n2(UV * 38.0) - 0.5) * 0.004;
	float joint = 1.0 - smoothstep(0.003, 0.008 + far * 0.7, cd);
	float h1 = h2(id + 3.0);
	float chip = smoothstep(0.66, 0.69, fb2(UV * 2.6 + 4.0) * 0.72 + n2(UV * 21.0) * 0.26 + (1.0 - al) * 0.3) * step(0.0, 0.99 - al);
	vec3 raw = mix(vec3(0.38, 0.26, 0.19), vec3(0.29, 0.19, 0.145), h1) * mix(1.0, 1.25, joint);
	col *= (0.93 + 0.1 * h1) * (0.94 + 0.1 * fb2(UV * 0.7)) * (1.0 - 0.22 * joint);
	col = mix(col, raw, chip * 0.8);
	float edge = 1.0 - smoothstep(0.002, 0.011, cd);
	vec2 g = (d.x < d.y) ? vec2(edge * (f.x < 0.5 ? 1.0 : -1.0), 0.0) : vec2(0.0, edge * (f.y < 0.5 ? 1.0 : -1.0));
	nn = tip(nn, VERTEX, UV, g * 0.4 * seen(50.0, far));
	rough = mix(0.62, 0.93, chip);
	spec = 0.25;
""",
	# Boards with a bead between them, painted (alpha 1), or bare and varnished (0). They run up; UV turned round, along.
	"ch_boards": """
	float x = u / 0.115;
	float id = floor(x);
	float f = fract(x) * 0.115;
	float gr = 1.0 - smoothstep(0.002, 0.005 + far, f);
	float bead = smoothstep(0.018, 0.012, abs(f - 0.014));
	float g1 = (f < 0.0145 ? 1.0 : -1.0) * bead * step(0.004, f);
	nn = tip(nn, VERTEX, UV, vec2(-g1 * 0.45, 0.0) * seen(60.0, far));
	float grain = n2(vec2(u * 70.0 + 9.0 * n1(v * 0.8 + id * 3.1, id), v * 2.2 + id * 7.0));
	col *= 0.93 + 0.1 * h2(vec2(id, 3.0)) + (0.07 + 0.22 * (1.0 - al)) * (grain - 0.5) * seen(60.0, far);
	col *= 1.0 - 0.5 * gr;
	rough = mix(0.5, 0.7, al);
	spec = 0.3;
""",
	# The sky painted on the house's ceiling: evening above, clouds lit from the middle, rays, small gilt stars. UV: meters from the middle.
	"ch_sky": """
	float r = length(UV);
	float a = atan(v, u);
	vec3 deep = vec3(0.10, 0.30, 0.37);
	vec3 warm = vec3(0.98, 0.83, 0.55);
	float ray = 0.5 + 0.5 * sin(a * 24.0 + 0.7 * sin(a * 5.0));
	vec3 sky = mix(warm, mix(vec3(0.52, 0.70, 0.68), deep, smoothstep(2.6, 6.6, r)), smoothstep(0.5, 3.7, r + 0.35 * ray));
	vec2 q = vec2(cos(a), sin(a)) * (r * 0.42);
	float w1 = fb2(q * 1.3 + 5.0);
	float cl = fb2(q * 1.55 + w1 * 1.6 + 11.0);
	float bank = smoothstep(0.47, 0.60, cl + 0.10 * smoothstep(3.0, 6.0, r));
	float lit = clamp((cl - fb2((q * (1.0 - 0.16 / max(r, 0.4))) * 1.55 + w1 * 1.6 + 11.0)) * 5.0 + 0.55, 0.0, 1.0);
	vec3 cloud = mix(vec3(0.56, 0.58, 0.60), vec3(1.0, 0.93, 0.80), lit);
	col = mix(sky, cloud, bank * 0.92) * col;
	vec2 gi = floor(UV * 1.9);
	vec2 sp = fract(UV * 1.9) - 0.5 - 0.5 * (vec2(h2(gi), h2(gi + 7.0)) - 0.5);
	float sa = atan(sp.y, sp.x);
	float st = 1.0 - smoothstep(-far * 1.9, far * 1.9, length(sp) - 0.085 * (0.3 + 0.7 * pow(abs(cos(sa * 2.0)), 4.0)));
	col = mix(col, vec3(0.95, 0.77, 0.40), st * step(0.52, h2(gi + 3.0)) * (1.0 - bank) * smoothstep(2.6, 4.2, r) * 0.9);
	col *= 0.93 + 0.1 * n2(UV * 30.0) * seen(30.0, far);
	glow = col * al * 0.35;
	rough = 0.9;
	spec = 0.12;
""",
	# Carpet: feathers in it, gold where alpha says so.
	"ch_carpet": """
	vec2 f = plume(UV / vec2(0.6, 0.72));
	float hide = smoothstep(0.02, 0.07, far);
	float tuft = n2(UV * 190.0) * seen(190.0, far);
	col *= 0.82 + 0.16 * fb2(UV * 1.7 + sd) + 0.14 * tuft;
	col = mix(col, vec3(0.70, 0.53, 0.25) * (0.85 + 0.2 * tuft), mix(f.x, 0.36, hide) * 0.55 * al);
	col = mix(col, vec3(0.85, 0.80, 0.66), f.y * (1.0 - hide) * 0.5 * al);
	rough = 0.97;
	spec = 0.05;
""",
	# Stage boards: long, narrow, black-brown with age, scuffed by feet, a chalk mark here and there. They run along u.
	"ch_stage": """
	float y = v / 0.14;
	float id = floor(y);
	float f = fract(y) * 0.14;
	float len = 3.4;
	float x = u + h2(vec2(id, 5.0)) * len;
	float at = fract(x / len) * len;
	float bid = floor(x / len) + id * 17.0;
	float gap = max(1.0 - smoothstep(0.0015, 0.004 + far, min(f, 0.14 - f)), 1.0 - smoothstep(0.0015, 0.004 + far, min(at, len - at)));
	float grain = n2(vec2(u * 1.8 + bid * 3.0, v * 85.0 + 5.0 * n1(u * 0.6 + bid, bid)));
	float scuff = smoothstep(0.52, 0.78, fb2(vec2(u * 1.1, v * 1.7) + 2.0));
	col *= 0.84 + 0.26 * h2(vec2(bid, 2.0)) + 0.3 * (grain - 0.5) * seen(85.0, far);
	col = mix(col, col * 1.45 + vec3(0.05, 0.04, 0.03), scuff * 0.35);
	col *= 1.0 - 0.6 * gap;
	float nail = 1.0 - smoothstep(0.004, 0.0055, length(vec2(min(at, len - at) - 0.05, abs(f - 0.07) - 0.035)));
	col = mix(col, vec3(0.12, 0.11, 0.1), nail * seen(80.0, far));
	rough = 0.58 + 0.25 * scuff;
	spec = 0.35;
""",
	# Canvas painted for the stage: what COLOR says in visible strokes; its back (alpha 0) bare linen.
	"ch_canvas": """
	float weave = (n2(vec2(u * 420.0, v * 30.0)) + n2(vec2(u * 30.0, v * 420.0)) - 1.0) * seen(200.0, far);
	float stroke = fb2(vec2(u * 3.0 + 2.0 * n2(UV * 1.4), v * 11.0));
	vec3 raw = vec3(0.66, 0.58, 0.44) * (0.92 + 0.14 * weave);
	col = mix(raw, col * (0.80 + 0.36 * stroke) * (1.0 + 0.05 * weave), al);
	rough = 0.93;
	spec = 0.08;
""",
}

static var _mats := {}


static func owns(b: String) -> bool:
	return BODY.has(b)


static func material(b: String) -> Material:
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type spatial;\nrender_mode diffuse_burley, %s;\n" % ("cull_disabled" if b in TWO else "cull_back") \
				+ MS.FUNCS + (FEATHER if b in ["ch_plume", "ch_carpet", "ch_train"] else "") + (TRAIN if b == "ch_train" else "") + MS.FRAG.replace("BODY", BODY[b])
		_mats[b] = m
	return _mats[b]


static func dress(mi: MeshInstance3D, b: String) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if b == "ch_canvas":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# (fx_warmup.gd: one of each shader made here)
static func materials() -> Array:
	return BODY.keys().map(material)
