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
	vec2 p = vec2(fract(q.x) - 0.5, fract(q.y) - 0.5) * vec2(1.0, 1.12);
	vec2 f = feather(p);
	f.x *= max(smoothstep(1.65, 1.25, abs(atan(p.x, p.y + 0.42))), step(abs(p.x), 0.014));   // (none point down: the row's edge would cut them)
	return f;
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

# A dark line `w` wide at every `each`, x from the last one: as much of it as one point of the screen covers (`far` wide), so that a wall
# of them seen from the side goes gray and not into rings.
const LINES := """
float line(float x, float each, float w, float far) {
	float a = max(far, 0.0005);
	float d = min(x, each - x);
	float one = clamp((min(d + a * 0.5, w * 0.5) - max(d - a * 0.5, -w * 0.5)) / a, 0.0, 1.0);
	return mix(one, w / each, smoothstep(each * 0.3, each * 0.7, far));
}
"""

# Painted clouds: round puffs laid over each other, each lit from the middle of the picture, a gold edge there, its far side melting into
# the ones before it. p: from the middle, in meters; w: how uneven the edges are here.
const CLOUDS := """
void puff(inout vec3 col, inout float full, vec2 p, vec2 c, float r, vec2 to, float w, float far) {
	vec2 q = (p - c) / r;
	float d = length(q) + w;
	float t = dot(q, to);
	float k = (1.0 - smoothstep(0.88 - far / r, 1.0 + far / r, d)) * smoothstep(-1.0, -0.35, t);
	if (k > 0.0) {
		float e = t + 1.4 * w;
		vec3 c1 = mix(vec3(0.50, 0.55, 0.60), vec3(0.90, 0.80, 0.71), smoothstep(-0.9, 0.05, e));
		c1 = mix(c1, vec3(1.0, 0.95, 0.84), smoothstep(0.0, 0.7, e));
		c1 = mix(c1, vec3(1.0, 0.80, 0.42), smoothstep(0.70, 0.94, d) * smoothstep(0.1, 0.75, t) * 0.75);
		col = mix(col, c1, k);
		full = max(full, k);
	}
}
float swell(float a) {
	return 0.5 + 0.28 * sin(a * 3.0 + 1.0) + 0.22 * sin(a * 5.0 + 4.0);
}
// a bank of them all round the rim, five that float free before it
void clouds(inout vec3 col, inout float full, vec2 p, float far) {
	const vec3 FREE[5] = {vec3(0.35, 3.35, 1.05), vec3(1.62, 3.9, 0.85), vec3(2.75, 3.1, 0.8), vec3(3.95, 3.7, 1.1), vec3(5.25, 3.2, 0.85)};
	const vec3 LOBE[9] = {vec3(-1.25, -0.02, 0.30), vec3(1.2, -0.05, 0.32), vec3(-0.85, 0.12, 0.42), vec3(0.8, 0.10, 0.42), vec3(-0.35, 0.36, 0.52), vec3(0.36, 0.28, 0.50),
			vec3(-0.62, -0.08, 0.36), vec3(0.62, -0.08, 0.36), vec3(0.0, 0.05, 0.50)};
	float r = length(p);
	float a = atan(p.y, p.x);
	float w = 0.20 * (fb2(p * 2.6) - 0.5) + 0.10 * (n2(p * 7.0) - 0.5) * seen(9.0, far);
	for (int i = 0; i < 5; i++) {
		vec2 out_ = vec2(cos(FREE[i].x), sin(FREE[i].x));
		vec2 q = p - out_ * FREE[i].y;
		if (dot(q, q) < 3.4) {
			for (int j = 0; j < 9; j++) {
				vec3 l = LOBE[j] * FREE[i].z;
				puff(col, full, q, vec2(-out_.y, out_.x) * l.x - out_ * l.y, l.z, -out_, w, far);
			}
		}
	}
	float bank = r - 7.1 + 1.55 * swell(a) - 0.5 * w;
	if (bank > -2.4) {
		float k = smoothstep(-0.1, 0.35, bank);
		col = mix(col, mix(vec3(0.90, 0.80, 0.71), vec3(0.50, 0.55, 0.60), smoothstep(0.0, 1.1, bank)), k);
		full = max(full, k);
		for (int l = 0; l < 3; l++) {
			float n = 23.0 - 2.0 * float(l);
			for (int o = 0; o < 3; o++) {
				float id = mod(floor(a / TAU * n) + (o == 0 ? -1.0 : (o == 1 ? 1.0 : 0.0)), n);
				float at = (id + 0.5 + 0.5 * (h2(vec2(id, float(l) + 1.0)) - 0.5)) / n * TAU;
				vec2 out_ = vec2(cos(at), sin(at));
				puff(col, full, p, out_ * (6.75 - 1.55 * swell(at) + 0.57 * float(l) + 0.45 * (h2(vec2(id, float(l) + 5.0)) - 0.5)), (0.62 + 0.05 * float(l)) * (0.75 + 0.6 * h2(vec2(id, float(l) + 9.0))), -out_, w, far);
			}
		}
	}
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
	float gr = line(f, 0.115, 0.0035, far);
	float bead = smoothstep(0.018, 0.012, abs(f - 0.014));
	float g1 = (f < 0.0145 ? 1.0 : -1.0) * bead * step(0.004, f);
	nn = tip(nn, VERTEX, UV, vec2(-g1 * 0.45, 0.0) * seen(60.0, far));
	float grain = n2(vec2(u * 70.0 + 9.0 * n1(v * 0.8 + id * 3.1, id), v * 2.2 + id * 7.0));
	col *= 0.98 + 0.1 * (h2(vec2(id, 3.0)) - 0.5) * seen(8.0, far) + (0.07 + 0.22 * (1.0 - al)) * (grain - 0.5) * seen(60.0, far);
	col *= 1.0 - 0.5 * gr;
	rough = mix(0.5, 0.7, al);
	spec = 0.3;
""",
	# The sky painted on the house's ceiling: evening above, clouds lit from the middle, rays, small gilt stars. UV: meters from the middle.
	"ch_sky": """
	float r = length(UV);
	float a = atan(v, u);
	float ray = 0.5 + 0.5 * sin(a * 24.0 + 0.7 * sin(a * 5.0));
	vec3 sky = mix(vec3(0.99, 0.84, 0.55), mix(vec3(0.50, 0.69, 0.69), vec3(0.08, 0.27, 0.36), smoothstep(2.6, 6.4, r)), smoothstep(0.5, 3.7, r + 0.35 * ray));
	vec2 gi = floor(UV * 1.9);
	vec2 sp = fract(UV * 1.9) - 0.5 - 0.5 * (vec2(h2(gi), h2(gi + 7.0)) - 0.5);
	float sa = atan(sp.y, sp.x);
	float st = 1.0 - smoothstep(-far * 1.9, far * 1.9, length(sp) - 0.085 * (0.3 + 0.7 * pow(abs(cos(sa * 2.0)), 4.0)));
	sky = mix(sky, vec3(0.95, 0.77, 0.40), st * step(0.52, h2(gi + 3.0)) * smoothstep(2.6, 4.2, r) * 0.9);
	float full = 0.0;
	clouds(sky, full, UV, far);
	col = sky * col * (0.93 + 0.13 * fb2(UV * vec2(3.0, 5.0)));
	glow = col * al * 0.35;
	rough = 0.9;
	spec = 0.12;
""",
	# Carpet: feathers in it, gold where alpha says so.
	"ch_carpet": """
	vec3 f = train(UV * vec2(1.0 / 0.6, 1.12 / 0.72));   // (two rows to 0.72 m)
	float hide = smoothstep(0.02, 0.07, far);
	float tuft = n2(UV * 190.0) * seen(190.0, far);
	col *= (0.82 + 0.16 * fb2(UV * 1.7 + sd) + 0.14 * tuft) * (1.0 - 0.45 * f.z * (1.0 - hide));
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
	float gap = max(line(f, 0.14, 0.005, far), 1.0 - smoothstep(0.0015, 0.004 + far, min(at, len - at)));
	float grain = n2(vec2(u * 1.8 + bid * 3.0, v * 85.0 + 5.0 * n1(u * 0.6 + bid, bid)));
	float scuff = smoothstep(0.52, 0.78, fb2(vec2(u * 1.1, v * 1.7) + 2.0));
	col *= 1.3;   // (sanded pale by feet: what stands on it stands out)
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
		var code: String = "shader_type spatial;\nrender_mode diffuse_burley, %s;\n" % ("cull_disabled" if b in TWO else "cull_back") \
				+ MS.FUNCS + (FEATHER if b in ["ch_plume", "ch_train", "ch_carpet"] else "") + (TRAIN if b in ["ch_train", "ch_carpet"] else "") + (CLOUDS if b == "ch_sky" else "") + (LINES if b in ["ch_boards", "ch_stage"] else "") + MS.FRAG.replace("BODY", BODY[b])
		m.shader = load("res://scripts/shader_ahead.gd").of(code)
		_mats[b] = m
	return _mats[b]


static func dress(mi: MeshInstance3D, b: String) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if b == "ch_canvas":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# (fx_warmup.gd: one of each shader made here)
static func materials() -> Array:
	return BODY.keys().map(material)
