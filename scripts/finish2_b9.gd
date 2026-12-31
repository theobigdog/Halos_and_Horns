# Upper walls, ceilings and hanging lamps of the walk-in buildings at close-up finish (Dec 24, numbers 105 and 106): the bakery,
# the cottage, the townhouse, the angels' school downstairs, the cloister's walks, the butcher's and the computer shop; and the
# one hanging lamp the bakery, the butcher's, the townhouse and the corner shop share.
# The buildings' own files keep the plan and every solid you bump into. Their shells name a material of this file's (900 and up:
# shell_material(), asked for by HollowBuildings._mat), and make() calls hang() for what has a shape: moldings, coffers, painted
# beams, lamps. Nothing here comes lower than what it took the place of.
#
# Buckets, k: name -> finish_switches.gd's Bag (a corner is place, normal, color as seen, uv; UV2 as each says):
#   b9_run    moldings and beams: u metres along, v metres round the section (in a pattern: 0 its foot, 1 its top); UV2 (pattern
#             0 paint, 1 bare timber, 2 gilt, 3 dentils, 4 eggs and darts, 5 a painted running pattern, seed); alpha 0 a worn arris
#   b9_lamp   a hanging lamp: UV.x its part (0 enamel, 1 the lit inside, 2 brass, 3 the bulb, 4 cord, 5 black iron, 6 porcelain),
#             UV.y how near the bulb (1 at it)
#   b9_sky    a field of boards painted as a night sky, gilt stars on them: u, v metres from its middle, UV2 half its size;
#             alpha how well it has kept
#   b9_coffer the plaster field of a coffer, a rosette in the middle: as b9_sky
# No random generator, no instance uniforms, no particles. One shader, warmed up in fx_warmup.gd.
extends RefCounted

const SW = preload("res://scripts/finish_switches.gd")
const HK = preload("res://scripts/house_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")
const Stone = preload("res://scripts/stone_glsl.gd")
const Perf = preload("res://scripts/perf.gd")
const Graphics = preload("res://scripts/graphics.gd")

# the shells' materials
const WALL := 900          # a house's plaster walls
const CEIL_DOWN := 901     # the townhouse's ceilings, molded panels round their roses: downstairs,
const CEIL_UP := 902       # ...upstairs
const SMOKED := 903        # the butcher's upper walls
const SMOKE_BOARDS := 904  # ...his boarded ceiling
const PINE := 905          # the bakery's ceiling: limewashed pine
const PAINTED := 906       # painted boards (the computer shop in heaven)
const CHARRED := 907       # ...in hell
const TILES := 908         # ...the office: mineral tiles in a steel grid
const CREAM_BOARDS := 909  # ...the workshop

# id or bucket: [mode, pa, pb, more]. What pa and pb are is with each mode in the shader.
const MATS := {
	WALL: [0, Vector4(0.16, 1.0, 0.0, 3.0), Vector4(0, 0, 0, 0)],
	CEIL_DOWN: [0, Vector4(0.2, 0.8, 0.0, 3.0), Vector4(2, 0, 0, 0)],
	CEIL_UP: [0, Vector4(0.24, 0.8, 0.0, 3.0), Vector4(3, 0, 0, 0)],
	SMOKED: [0, Vector4(0.24, 1.25, 0.8, 3.7), Vector4(0, 0.5, 0, 0)],
	SMOKE_BOARDS: [1, Vector4(0.13, 0.0, 0.0, 1.0), Vector4(1.0, 0.0, 0.5, 0.6)],
	PINE: [1, Vector4(0.15, 3.1, 1.0, 1.0), Vector4(0.35, 0.0, 1.0, 0.75)],
	PAINTED: [1, Vector4(0.14, 0.0, 0.0, 1.0), Vector4(1.0, 0.0, 0.35, 0.6)],
	CHARRED: [1, Vector4(0.19, 2.4, 0.0, 0.0), Vector4(0.0, 1.0, 1.0, 0.6)],
	TILES: [2, Vector4(0.6, 0.0, 0.0, 0.0), Vector4(0.3, 0.3, 0, 0)],
	CREAM_BOARDS: [1, Vector4(0.14, 0.0, 0.0, 1.0), Vector4(1.0, 0.0, 0.5, 0.6)],
	"b9_run": [5, Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)],
	"b9_lamp": [6, Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)],
	"b9_sky": [3, Vector4(0.17, 0.0, 0.0, 0.0), Vector4(1.0, 0.0, 0.5, 0.37)],
	"b9_coffer": [4, Vector4(0.045, 0.7, 0, 0), Vector4(0, 0, 0, 0)],
}

const SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
uniform int mode = 0;
uniform bool detail = true;
uniform bool as_seen = false;           // (a bag's colors are as seen, a shell's come linear)
uniform vec4 pa = vec4(0.0);
uniform vec4 pb = vec4(0.0);
uniform vec4 panels[3];                 // (plaster: molded panels on it, x0 z0 x1 z1)
varying vec3 lp;
varying vec3 sight;                     // (coffers: from the eye to the place, in the building's own axes)
NOISE
STONE
void vertex() { lp = VERTEX; sight = mode == 4 ? VERTEX - (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz : vec3(0.0, 1.0, 0.0); }
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float bell(float x) { return 0.5 + 0.5 * cos(3.14159 * clamp(x, -1.0, 1.0)); }
// how much of a line w wide is drawn when a pixel is pw: it widens to the pixel and pales instead of breaking up
float thin(float d, float w, float pw) { float k = max(w, pw * 1.3); return (1.0 - smoothstep(k * 0.45, k, abs(d))) * min(1.0, w * 1.15 / k); }
// a room for metal and enamel to show
float room(vec3 rv, float blur) {
	float up = smoothstep(-0.15 - blur, 0.55 + blur, rv.y);
	float hor = exp(-pow(abs(rv.y - 0.02) / (0.16 + blur), 2.0));
	float az = atan(rv.x, rv.z + 1e-5);
	float win = exp(-pow(abs(az + 0.75) / (0.16 + blur * 0.8), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	win += 0.6 * exp(-pow(abs(az - 1.9) / (0.22 + blur * 0.8), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	return mix(0.42, 1.0, up) - 0.34 * hor + 0.55 * win;
}
vec3 gild(vec3 c, float t) {
	vec3 k = mix(mix(c * c, c, 0.65) * 0.4, c, smoothstep(0.05, 0.58, t));   // (its shadows stay gold, not rust)
	return mix(k, mix(c, vec3(1.0, 0.98, 0.88), 0.78), smoothstep(0.7, 1.3, t));
}
// the normal nn tilted by the slope g of a height over q (px, py, qx, qy: how the place and q change over a pixel)
vec3 lean(vec3 nn, vec3 px, vec3 py, vec2 qx, vec2 qy, vec2 g) {
	float d = qx.x * qy.y - qx.y * qy.x;
	if (dot(g, g) < 1e-12 || abs(d) < 1e-16) { return nn; }   // (no slope: the place may not even have a q)
	vec3 t = (px * qy.y - py * qx.y) / d;
	vec3 b = (py * qx.x - px * qy.x) / d;
	vec3 r1 = cross(b, nn); vec3 r2 = cross(nn, t);
	float det = dot(t, r1);
	if (abs(det) < 1e-12) { return nn; }
	return normalize(nn - (g.x * r1 + g.y * r2) / det);
}
// ---- 0: plaster laid by hand. pa: cracks, how wavy, smoke, the height the smoke hangs at; pb: panels, flaking
// how far outside a panel's molding line q is (its corners are cut in quarter rounds)
float notched(vec2 q, vec4 r) {
	vec2 hs = (r.zw - r.xy) * 0.5;
	vec2 p = abs(q - (r.xy + r.zw) * 0.5);
	vec2 d = p - hs;
	float box = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
	return max(box, 0.2 - length(p - hs));
}
float molded(float d, float pw) {       // a round, a hollow and a bead, and a second fine bead inside
	float a = max(0.015, pw * 1.3); float b = max(0.006, pw * 1.3); float c = max(0.005, pw * 1.3);
	return 0.012 * bell((d - 0.003) / a) * 0.015 / a + 0.006 * bell((d + 0.021) / b) * 0.006 / b + 0.0045 * bell((d + 0.085) / c) * 0.005 / c;
}
float coat(vec2 q, float pw) {
	float h = (n3(vec3(q * 1.7, 3.0)) - 0.5) * 0.007;
	vec2 c = q + 0.4 * vec2(n3(vec3(q * 0.8, 1.0)), n3(vec3(q * 0.8, 9.0)));
	h += (n3(vec3(c * vec2(4.0, 19.0), 5.0)) - 0.5) * 0.0013 * seen(19.0, pw);
	if (detail) { h += (n3(vec3(q * 150.0, 2.0)) - 0.5) * 0.00028 * seen(150.0, pw); }
	h *= pa.y;
	for (int i = 0; i < int(pb.x); i++) { h += molded(notched(q, panels[i]), pw); }
	return h;
}
// ---- 1: boards side by side. pa: a board's width, its length (0: wall to wall), 1 if they run along v, a bead at each joint;
// pb: paint (0 bare), charred, how strong the grain, how far apart the nails
vec4 plank(vec2 q) {                    // how far to the long edge, to the butt end, the board's own number 0..1, the place across it
	float row = floor(q.y / pa.x);
	float y = q.y - (row + 0.5) * pa.x;
	float ex = 9.0; float n = row;
	if (pa.y > 0.0) {
		float s = q.x + h3(vec3(row, 3.0, 1.0)) * pa.y;
		float c = floor(s / pa.y);
		ex = min(s - c * pa.y, (c + 1.0) * pa.y - s);
		n = row + c * 31.0;
	}
	return vec4(pa.x * 0.5 - abs(y), ex, h3(vec3(n, 7.0, 2.0)), y);
}
float scales(vec2 q, float id) {        // charred wood's blocks: how far to the nearest crack, metres
	float r = q.y / 0.034 + n3(vec3(q * vec2(9.0, 5.0), id * 20.0)) * 0.9;
	float c = q.x / 0.055 + 0.5 * mod(floor(r), 2.0) + n3(vec3(q * vec2(8.0, 14.0), id * 20.0 + 5.0)) * 0.9;
	return min(0.5 - abs(fract(r) - 0.5), (0.5 - abs(fract(c) - 0.5)) * 1.6) * 0.034;
}
float deck(vec2 q, float pw) {
	vec4 b = plank(q);
	float w = max(0.006, pw * 1.3); float w2 = max(0.003, pw * 1.3);
	float h = -0.005 * (1.0 - smoothstep(0.0, w, b.x)) * 0.006 / w - 0.003 * (1.0 - smoothstep(0.0, w2, b.y)) * 0.003 / w2;
	h += (b.z - 0.5) * b.w * 0.05;
	if (pa.w > 0.5) {
		float k = max(0.0065, pw * 1.3);
		h += 0.0035 * bell((b.w + pa.x * 0.5 - 0.016) / k) * 0.0065 / k;
	}
	if (pb.y > 0.5) {
		float k = max(0.008, pw * 1.3);
		h += 0.0035 * smoothstep(0.0, k, scales(q, b.z)) * 0.008 / k;
	}
	if (detail) { h += (n3(vec3(q.x * 2.2, q.y * 95.0, b.z * 60.0)) - 0.5) * 0.0006 * pb.z * seen(95.0, pw); }
	return h;
}
// col, the boards' own color, as they look
vec3 boards(vec2 q, vec3 col, float pw, out float shine) {
	vec4 b = plank(q);
	float paint = pb.x;
	float g = n3(vec3(q.x * 1.6, q.y * 24.0, b.z * 50.0));
	float fine = detail ? (n3(vec3(q.x * 5.0, q.y * 150.0, b.z * 80.0)) - 0.5) * seen(150.0, pw) : 0.0;
	float bare = 1.0 - paint;
	col *= 0.93 + 0.14 * (b.z - 0.5) * (0.6 + bare);
	col *= 1.0 + pb.z * ((g - 0.5) * (0.12 + 0.42 * bare) + fine * (0.1 + 0.4 * bare));
	if (bare > 0.4) {                      // (knots, one here and there, the grain dark round them)
		float s = q.x + b.z * 7.0; float kc = floor(s / 0.8);
		vec3 kr = vec3(h3(vec3(kc, b.z * 91.0, 1.0)), h3(vec3(kc, b.z * 91.0, 2.0)), h3(vec3(kc, b.z * 91.0, 3.0)));
		vec2 kd = vec2(s - (kc + 0.2 + 0.6 * kr.x) * 0.8, b.w - (kr.y - 0.5) * pa.x * 0.6);
		float big = 0.55 + 0.75 * fract(kr.z * 17.0);
		float r = (length(kd * vec2(0.6, 1.0)) + 0.003 * n3(vec3(q * 70.0, 1.0))) / big;
		float on = step(0.66, kr.z) * (0.45 + 0.55 * fract(kr.z * 41.0));
		float kw = max(0.003, pw);
		col = mix(col, col * vec3(0.7, 0.58, 0.46), on * (1.0 - smoothstep(0.008, 0.024, r)) * 0.8 * (1.0 - pb.y));
		col = mix(col, col * vec3(0.4, 0.29, 0.2), on * (1.0 - smoothstep(0.009 - kw, 0.009 + kw, r)) * min(1.0, 0.007 / pw) * (1.0 - pb.y));
	}
	shine = 0.0;
	if (pb.y > 0.5) {
		float s = scales(q, b.z);
		float k = max(0.007, pw * 1.3);
		float open = (1.0 - smoothstep(0.0, k, s)) * min(1.0, 0.007 / k);
		float ash = smoothstep(0.5, 0.8, fb(vec3(q * vec2(2.0, 5.0), b.z * 9.0)));
		col = mix(col * 1.35, vec3(0.12, 0.115, 0.115), ash * 0.6 * (0.5 + n3(vec3(q * 80.0, 4.0)) * seen(80.0, pw)));
		col = mix(col, vec3(0.004), open * 0.9);
		shine = (1.0 - open) * (1.0 - ash);
	} else if (paint > 0.5) {
		// (rubbed thin along the arrises, a few hairline checks along the grain; the arris itself catches the light)
		float by = 1.0 - smoothstep(0.004, 0.016, b.x);
		float worn = smoothstep(0.5, 0.62, n3(vec3(q.x * 5.0, q.y * 90.0, b.z * 30.0))) * by * seen(40.0, pw);
		col = mix(col, col * 0.7 + vec3(0.045, 0.034, 0.022), worn * 0.45);
		col = mix(col, col * 1.28 + 0.018, thin(b.x - 0.0085, 0.003, pw) * 0.6);
		float check = thin(n3(vec3(q.x * 0.8, q.y * 26.0, b.z * 70.0)) - 0.5, 0.012, pw * 26.0) * smoothstep(0.6, 0.75, n3(vec3(q.x * 1.1, q.y * 7.0, b.z * 41.0)));
		col = mix(col, col * 0.6, check * 0.6);
		col *= 0.95 + 0.1 * fb(vec3(q * 1.3, 2.0));
	}
	float w = max(0.005, pw * 1.3);
	float gap = (1.0 - smoothstep(w * 0.3, w, b.x)) * min(1.0, 0.0062 / w);
	float w2 = max(0.0026, pw * 1.3);
	gap = max(gap, (1.0 - smoothstep(w2 * 0.3, w2, b.y)) * min(1.0, 0.0032 / w2));
	col = mix(col, col * mix(0.3, 0.2, bare), gap);
	if (pa.w > 0.5) { col *= 1.0 - 0.25 * thin(b.w + pa.x * 0.5 - 0.0235, 0.0022, pw); }   // (the quirk beside the bead)
	if (detail && pb.w > 0.0) {            // (two nails a board at every joist)
		vec2 n = vec2(q.x - (floor(q.x / pb.w) + 0.5) * pb.w + (b.z - 0.5) * 0.02, abs(b.w) - pa.x * 0.27);
		float r = max(0.0032, pw * 1.2);
		float nail = (1.0 - smoothstep(r * 0.6, r, length(n))) * min(1.0, 0.0032 * 0.0032 * 1.4 / (r * r));
		col = mix(col, mix(vec3(0.05, 0.043, 0.04), col * 0.72, paint), nail);
	}
	return col;
}
// ---- 2: mineral tiles in a steel grid. pa.x: a tile and its share of the grid; pb.xy: where the grid starts
float tile_h(vec2 q, float pw) {
	vec2 f = (fract((q + pb.xy) / pa.x) - 0.5) * pa.x;
	vec2 id = floor((q + pb.xy) / pa.x);
	float e = pa.x * 0.5 - max(abs(f.x), abs(f.y));
	float w = max(0.005, pw * 1.3);
	float h = -0.007 * smoothstep(0.011, 0.011 + w, e) * 0.005 / w + 0.004 * smoothstep(0.02, 0.02 + max(0.006, pw * 1.3), e);
	float off = step(0.88, h3(vec3(id, 5.0)));
	h += off * smoothstep(0.011, 0.02, e) * dot(f, vec2(h3(vec3(id, 6.0)), h3(vec3(id, 7.0))) - 0.5) * 0.05;   // (one that never lay flat again)
	if (detail) {
		h += 0.0005 * (n3(vec3(q * 130.0, 1.0)) - 0.5) * seen(130.0, pw);
		h -= 0.0009 * smoothstep(0.66, 0.74, n3(vec3(q * vec2(95.0, 170.0), 8.0))) * seen(130.0, pw) * smoothstep(0.02, 0.03, e);
	}
	return h;
}
// ---- 3: stars
float star(vec2 p, float r, float n, float m) {   // (how far outside a star of n points; m, 2 to n: how fat)
	float an = 3.14159 / n; float en = 3.14159 / m;
	vec2 ac = vec2(cos(an), sin(an)); vec2 ec = vec2(cos(en), sin(en));
	float bn = mod(atan(p.x, p.y + 1e-6), 2.0 * an) - an;
	p = length(p) * vec2(cos(bn), abs(sin(bn)));
	p -= r * ac;
	p += ec * clamp(-dot(p, ec), 0.0, r * ac.y / ec.y);
	return length(p) * sign(p.x);
}
// the stars nailed to a field: x how far inside the nearest star's edge (metres, under 0 outside), y its half breadth, z its own number
vec3 starry(vec2 p, vec2 hs, float pitch) {
	vec2 h2 = hs - 0.1;
	vec2 n = max(vec2(1.0), floor(2.0 * h2 / pitch + 0.5));
	vec2 pt = 2.0 * h2 / n;
	vec2 c = clamp(floor((p + h2) / pt), vec2(0.0), n - 1.0);
	vec2 q = p + h2 - (c + 0.5) * pt;
	float id = h3(vec3(c, hs.x * 13.0 + 4.0));
	float big = 1.0 - mod(c.x + c.y, 2.0);
	float turn = (id - 0.5) * 0.5;
	q = vec2(q.x * cos(turn) - q.y * sin(turn), q.x * sin(turn) + q.y * cos(turn));
	float r = mix(0.034, 0.082, big) * (0.9 + 0.25 * h3(vec3(c, 8.0)));
	float d = big > 0.5 ? star(q, r, 8.0, 3.0) : star(q, r, 5.0, 2.9);
	return vec3(-d, r * 0.3, id);
}
float sky_h(vec2 q, vec2 hs, float pw) {
	vec3 s = starry(q, hs, pb.w);
	float h = deck(q, pw) * (1.0 - smoothstep(-pw, pw, s.x));
	float e = min(hs.x - abs(q.x), hs.y - abs(q.y));
	h += 0.004 * bell((e - 0.055) / max(0.007, pw * 1.3)) * 0.007 / max(0.007, pw * 1.3);
	return h + 0.55 * clamp(s.x, 0.0, s.y) + 0.0015 * smoothstep(-pw, pw, s.x);
}
// ---- 4: a coffer, its rail and all, on one flat face: the look goes pa.x deep into it, to a molded side or to its field with a fine
// run round it, a rosette of twelve petals in a ring and small stars. u, v: metres from the opening's middle, UV2 half the opening
vec2 petal(vec2 q) {                    // x how high the rosette stands there (metres), y 1 where it is gilt
	float r = length(q);
	float a = atan(q.y, q.x + 1e-6);
	float s = abs(fract(a * 12.0 / 6.28318) - 0.5) * 2.0;      // 0 a petal's middle, 1 between two
	float s2 = abs(fract(a * 6.0 / 6.28318 + 0.25) - 0.5) * 2.0;
	float out1 = 0.135 * (1.0 - 0.13 * s * s);
	float h = (1.0 - smoothstep(out1 - 0.02, out1, r)) * (0.013 * (1.0 - 0.75 * s * s * s) * smoothstep(0.0, 0.11, r));
	float out2 = 0.078 * (1.0 - 0.2 * s2 * s2);
	float inner = 1.0 - smoothstep(out2 - 0.014, out2, r);
	h = max(h, inner * 0.017 * (1.0 - 0.6 * s2 * s2 * s2));
	float knob = 1.0 - smoothstep(0.0, 0.026, r);
	h = max(h, 0.013 * step(r, 0.026) + 0.014 * sqrt(max(knob, 0.0)));
	h += 0.011 * bell((r - 0.178) / 0.013);
	return vec2(h, max(step(r, 0.026), step(abs(r - 0.178), 0.013)));
}
float coffer_h(vec2 q, vec2 hs, float pw) {
	float e = min(hs.x - abs(q.x), hs.y - abs(q.y));
	float k = max(0.01, pw * 1.3);
	if (e < 0.0) { return coat(q, pw) + 0.0035 * bell((e + 0.02) / max(0.006, pw * 1.3)) * 0.006 / max(0.006, pw * 1.3); }   // (the rail, a bead along its edge)
	float h = coat(q, pw) + 0.006 * bell((e - 0.1) / k) * 0.01 / k;
	if (min(hs.x, hs.y) > 0.5) { h += petal(q).x * seen(12.0, pw); }
	return h;
}
// ---- 5: moldings. x: how high the pattern stands there, y: how deep in it
vec2 carved(vec2 q, int pat, float pw) {   // (q: metres along, 0..1 up the band)
	if (pat == 3) {                      // dentils
		float f = abs(fract(q.x / 0.078) - 0.5) * 0.078;
		float w = max(0.004, pw * 1.2);
		float tooth = (1.0 - smoothstep(0.024 - w * 0.5, 0.024 + w * 0.5, f)) * (0.55 + 0.45 * smoothstep(0.02, 0.1, q.y));
		tooth = max(tooth, smoothstep(0.84, 0.9, q.y));
		tooth = mix(0.62, tooth, seen(13.0, pw));
		return vec2(tooth * 0.016, 1.0 - tooth);
	}
	float c = fract(q.x / 0.092) - 0.5;  // an egg in its shell, a dart between
	vec2 p = vec2(c * 0.092 / 0.026, (q.y - 0.56) / 0.4);
	float r = length(p);
	float egg = sqrt(max(0.0, 1.0 - r * r));
	float shell = bell((r - 1.28) / 0.2) * 0.45;
	float dart = (1.0 - smoothstep(0.0, 0.07, 0.5 - abs(c))) * smoothstep(1.0, 0.25, q.y) * 0.6;
	float h = max(max(egg, shell), dart);
	float s = seen(12.0, pw);
	return vec2(h * 0.016 * s, (1.0 - smoothstep(0.0, 0.4, h)) * s);
}
void fragment() {
	vec3 col = as_seen ? pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) : COLOR.rgb;
	float al = clamp(COLOR.a, 0.0, 1.0);
	vec3 N = normalize(NORMAL);
	vec3 px = dFdx(VERTEX); vec3 py = dFdy(VERTEX);
	vec2 qx = dFdx(UV); vec2 qy = dFdy(UV);
	float pw = max(max(length(px), length(py)) * 0.7, 1e-5);
	vec2 g = vec2(0.0);
	float rough = 0.85; float spec = 0.25;
	vec3 back = vec3(0.0);
	float metal = 0.0;                     // (gilt or brass: its color is made from what it shows, at the end)
	vec3 metal_col = vec3(0.0);
	float gloss = 0.0;                     // (enamel)
	vec2 q = UV;
	float e = max(0.0011, pw * 0.7);
	if (mode == 0) {
		float h0 = coat(q, pw);
		g = vec2(coat(q + vec2(e, 0.0), pw) - h0, coat(q + vec2(0.0, e), pw) - h0) / e;
		float big = fb(vec3(q * 0.9, 4.0));
		col *= 0.94 + 0.11 * big;
		col *= 1.0 + 0.05 * (n3(vec3(q * vec2(7.0, 17.0), 6.0)) - 0.5);
		col = mix(col, col * vec3(0.93, 0.88, 0.78), smoothstep(0.52, 0.75, n3(vec3(q * 0.7, 11.0))) * 0.35);
		float smoke = pa.z * smoothstep(pa.w - 1.5, pa.w, lp.y + 0.7 * (fb(vec3(q * 1.1, 14.0)) - 0.5));
		col = mix(col, col * vec3(0.5, 0.43, 0.36), smoke * 0.7);
		if (pb.y > 0.0) {                    // (paint gone in flakes, down to an older coat)
			float n = n3(vec3(q * 3.1, 21.0)) * 0.6 + n3(vec3(q * 13.0, 22.0)) * 0.28 + n3(vec3(q * 47.0, 23.0)) * 0.12 * seen(47.0, pw);
			float lim = 0.79 - 0.13 * pb.y;
			float aa = 0.006 + pw * 2.0;
			float gone = smoothstep(lim, lim + aa, n);
			float lip = smoothstep(lim - 0.02 - aa, lim, n) - gone;
			col = mix(col, mix(col, vec3(dot(col, vec3(0.33))) * vec3(1.0, 0.94, 0.86) + 0.03, 0.75) * 0.9, gone * 0.8);
			col *= 1.0 - 0.28 * lip;
		}
		float w1 = max(0.0009, pw * 0.9);
		float ck = st_crack(q + vec2(2.7, 5.1), 0.55, pa.x, w1) * min(1.0, 0.0012 / w1);
		if (detail) {
			float ck2 = st_crack(q + vec2(9.1, 1.3), 2.1, pa.x * 0.5, w1) * min(1.0, 0.0009 / w1) * smoothstep(0.45, 0.65, n3(vec3(q * 0.9, 31.0)));
			ck = max(ck, ck2 * 0.8);
		}
		col = mix(col, col * vec3(0.4, 0.35, 0.3), ck * 0.85);
		for (int i = 0; i < int(pb.x); i++) {   // (dust in the panels' moldings)
			float d = notched(q, panels[i]);
			col *= 1.0 - 0.3 * thin(d + 0.0135, 0.005, pw) - 0.22 * thin(d - 0.02, 0.006, pw) - 0.14 * thin(d + 0.092, 0.004, pw);
			col *= 1.0 - 0.05 * smoothstep(0.1, 0.0, abs(d + 0.05));
		}
		rough = 0.9;
	} else if (mode == 1) {
		bool turned = pa.z > 0.5;
		if (turned) { q = q.yx; }
		float h0 = deck(q, pw);
		g = vec2(deck(q + vec2(e, 0.0), pw) - h0, deck(q + vec2(0.0, e), pw) - h0) / e;
		if (turned) { g = g.yx; }
		float shine;
		col = boards(q, col, pw, shine);
		rough = mix(mix(0.8, 0.55, pb.x), 0.5, shine);
		spec = mix(0.25, 0.5, shine);
	} else if (mode == 2) {
		float h0 = tile_h(q, pw);
		g = vec2(tile_h(q + vec2(e, 0.0), pw) - h0, tile_h(q + vec2(0.0, e), pw) - h0) / e;
		vec2 f = (fract((q + pb.xy) / pa.x) - 0.5) * pa.x;
		vec2 id = floor((q + pb.xy) / pa.x);
		float d = pa.x * 0.5 - max(abs(f.x), abs(f.y));
		float bar = 1.0 - smoothstep(0.012 - pw * 0.7, 0.012 + pw * 0.7, d);
		vec3 tile = col * (0.8 + 0.09 * h3(vec3(id, 2.0)));
		if (detail) {
			tile *= 1.0 - 0.45 * smoothstep(0.66, 0.74, n3(vec3(q * vec2(95.0, 170.0), 8.0))) * seen(130.0, pw);   // (its worm holes)
			vec2 pn = q * 115.0;                                                                       // (and its pin holes)
			vec2 pc = floor(pn); vec2 pd = fract(pn) - 0.25 - 0.5 * vec2(h3(vec3(pc, 1.0)), h3(vec3(pc, 2.0)));
			tile *= 1.0 - 0.55 * (1.0 - smoothstep(0.1, 0.22, length(pd))) * step(0.45, h3(vec3(pc, 3.0))) * seen(115.0, pw);
		}
		vec2 wc = f - (vec2(h3(vec3(id, 11.0)), h3(vec3(id, 12.0))) - 0.5) * 0.3;                         // (an old leak)
		float wr = length(wc) + 0.07 * (fb(vec3(q * 7.0, 3.0)) - 0.5);
		float leak = step(0.93, h3(vec3(id, 13.0)));
		float ring = (1.0 - smoothstep(0.0, 0.03, abs(wr - 0.13))) * 0.6 + (1.0 - smoothstep(0.02, 0.15, wr)) * 0.35;
		tile = mix(tile, tile * vec3(0.72, 0.52, 0.3), leak * ring * 0.75);
		float under = smoothstep(0.03, 0.0125, d);
		tile *= 1.0 - 0.45 * under;
		col = mix(tile, min(col * 1.02, vec3(0.9)), bar);
		rough = mix(0.95, 0.4, bar);
		spec = mix(0.15, 0.5, bar);
	} else if (mode == 3) {
		vec2 hs = UV2;
		float h0 = sky_h(q, hs, pw);
		g = vec2(sky_h(q + vec2(e, 0.0), hs, pw) - h0, sky_h(q + vec2(0.0, e), hs, pw) - h0) / e;
		float shine;
		vec3 deep = col;
		col = boards(q, col, pw, shine);
		col *= 0.75 + 0.5 * fb(vec3(q * 2.2, hs.x * 5.0));
		col = mix(col, vec3(dot(col, vec3(0.3))) + vec3(0.03, 0.036, 0.03), (1.0 - al) * 0.6 * smoothstep(0.4, 0.75, fb(vec3(q * 3.1, 8.0 + hs.x))));
		float ed = min(hs.x - abs(q.x), hs.y - abs(q.y));
		col = mix(col, deep * 0.35, (1.0 - smoothstep(0.046 - pw, 0.046 + pw, ed)) * 0.8);
		col = mix(col, vec3(0.62, 0.5, 0.33), thin(ed - 0.078, 0.0035, pw) * 0.8);
		vec3 s = starry(q, hs, pb.w);
		float on = smoothstep(-pw, pw * 0.4, s.x);
		on = max(on, thin(ed - 0.055, 0.0075, pw));
		float worn = smoothstep(0.76, 0.81, n3(vec3(q * 120.0, 5.0)) * 0.5 + n3(vec3(q * 13.0, 6.0)) * 0.5 + 0.13 * (1.0 - al)) * seen(50.0, pw);
		col *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.009, -s.x)) * (1.0 - on);   // (each star's own shadow)
		col = mix(col, vec3(0.2, 0.07, 0.035), on * worn);   // (the red ground under the gold)
		metal = on * (1.0 - worn);
		metal_col = mix(vec3(0.55, 0.36, 0.12), vec3(0.83, 0.56, 0.16), al);
		rough = 0.8;
	} else if (mode == 4) {
		vec2 hs = UV2;
		vec3 white = vec3(0.86, 0.84, 0.79);
		float at = min(hs.x - abs(q.x), hs.y - abs(q.y));   // (how far inside the opening the look enters)
		float open = smoothstep(-pw * 0.7, pw * 0.7, at);
		vec3 dir = normalize(sight);
		float down = pa.x / max(dir.y, 0.02);                // (how far to the field)
		vec2 dd = vec2(abs(dir.x) < 1e-4 ? 1e-4 : dir.x, abs(dir.z) < 1e-4 ? 1e-4 : dir.z);
		vec2 ts = (sign(dd) * hs - q) / dd;
		float side = at < 0.0 ? down : max(min(ts.x, ts.y), 0.0);   // (how far to its side)
		bool slant = ts.x < ts.y;                            // (which side: across x or across z)
		float lean_ = max(slant ? abs(dd.x) : abs(dd.y), 1e-4);
		float wide = pa.x * lean_ / max(dir.y, 0.02);        // (how much of the opening that side covers)
		float in_ = side * lean_;
		float wall = at < 0.0 ? 0.0 : 1.0 - smoothstep(wide - pw * 0.7, wide + pw * 0.7, in_);
		wall *= min(1.0, wide / (pw * 0.7));
		float z = min(side * dir.y / pa.x, 1.0);                       // (how deep the side is met: 0 the rail's face, 1 the field)
		vec3 inward = slant ? vec3(-sign(dd.x), 0.0, 0.0) : vec3(0.0, 0.0, -sign(dd.y));
		if (at >= 0.0) { q = clamp(q + dd * min(down, side), -hs, hs); }
		float h0 = coffer_h(q, hs, pw);
		g = vec2(coffer_h(q + vec2(e, 0.0), hs, pw) - h0, coffer_h(q + vec2(0.0, e), hs, pw) - h0) / e;
		col *= 0.95 + 0.08 * fb(vec3(q * 1.2, hs.x * 3.0));
		float ed = min(hs.x - abs(q.x), hs.y - abs(q.y));
		float big = step(0.5, min(hs.x, hs.y));
		vec2 pt = petal(q);
		float r = length(q);
		float rose = big * (1.0 - smoothstep(0.193 - pw, 0.193 + pw, r));
		col = mix(col, white * (0.62 + 0.38 * smoothstep(0.0, 0.009, pt.x)), rose);
		// (small gilt stars, in rows, clear of the rosette and the run)
		vec2 cs = floor(q / 0.3 + 0.5); vec2 sp = q - cs * 0.3;
		float sd = star(sp, 0.031, 5.0, 2.9);
		float field = smoothstep(0.17, 0.18, min(hs.x - abs(cs.x * 0.3), hs.y - abs(cs.y * 0.3))) * mix(1.0, step(0.27, length(cs * 0.3)), big) * mod(abs(cs.x + cs.y) + 1.0, 2.0);
		float stars = field * (1.0 - smoothstep(-pw * 0.4, pw, sd)) * min(1.0, 0.012 / pw);
		metal = max(max(stars, thin(ed - 0.1, 0.009, pw)), rose * pt.y);
		metal_col = vec3(0.82, 0.58, 0.2);
		float w1 = max(0.0009, pw * 0.9);
		col = mix(col, col * 0.55, st_crack(q + hs * 7.0, 0.7, 0.14, w1) * min(1.0, 0.0011 / w1) * (1.0 - rose) * 0.8);
		col *= 1.0 - 0.42 * exp(-max(ed, 0.0) / 0.035);       // (the shade in the corner under the molding)
		vec3 rail = white * (0.97 + 0.06 * (n3(vec3(UV * vec2(5.0, 6.0), hs.x * 9.0)) - 0.5));
		{                                    // the molding: a step, a quarter round, a hollow
			g *= 1.0 - wall; metal *= 1.0 - wall;
			float zw = pw / max(wide, 1e-5);   // (how much of its depth a pixel takes)
			float fine = seen(3.0, zw);
			float rnd = smoothstep(0.24, 0.3, z) * (1.0 - smoothstep(0.62, 0.68, z));
			float face = mix(0.12, mix(0.95, 0.1, smoothstep(0.28, 0.64, z)), rnd);
			face = mix(0.4, mix(face, 0.75, smoothstep(0.68, 0.98, z)), fine);
			vec3 wn = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(inward * (1.05 - face) + vec3(0.0, -face, 0.0), 0.0)).xyz);
			N = normalize(mix(N, wn, wall));
			vec3 mold = rail * (1.0 - 0.4 * thin(z - 0.26, 0.06, zw) - 0.36 * thin(z - 0.66, 0.07, zw) - 0.3 * smoothstep(0.75, 1.0, z));
			col = mix(col, mold, wall);
		}
		metal *= open;
		g *= at < 0.0 ? 1.0 : open;
		col = mix(rail, col, open);
		rough = 0.85;
	} else if (mode == 5) {
		int pat = int(UV2.x + 0.5);
		float sd = UV2.y;
		float edge = 1.0 - al;
		float mott = n3(lp * 9.0 + sd);
		if (pat == 1) {                       // bare timber, oiled and old
			float gr = n3(vec3(q.x * 1.7, q.y * 34.0, sd * 40.0));
			float yr = 0.5 + 0.5 * sin((q.y * 90.0 + gr * 7.0 + n3(vec3(q.x * 1.1, q.y * 5.0, sd * 9.0)) * 9.0));
			float fine = (n3(vec3(q.x * 6.0, q.y * 210.0, sd * 3.0)) - 0.5) * seen(210.0, pw);
			col *= 0.66 + 0.3 * gr + 0.18 * yr * seen(30.0, pw) + 0.3 * fine + 0.12 * mott;
			float ck = thin(n3(vec3(q.x * 0.9, q.y * 14.0, sd * 17.0)) - 0.5, 0.016, pw * 14.0) * smoothstep(0.55, 0.75, n3(vec3(q.x * 1.3, q.y * 6.0, sd * 23.0)));
			col = mix(col, col * 0.25, ck * 0.8);
			col = mix(col, col * 1.3 + 0.015, edge * (0.35 + 0.4 * mott));
			rough = 0.62; spec = 0.35;
		} else if (pat == 2) {
			metal = 1.0 - smoothstep(0.78, 0.84, n3(lp * 95.0 + sd) * 0.55 + mott * 0.45 + 0.05 * edge) * seen(60.0, pw);
			metal_col = col;
			col = vec3(0.24, 0.1, 0.05);
			rough = 0.5;
		} else {
			float brush = (n3(vec3(q.x * 4.0, lp.y * 260.0, sd + 3.0)) - 0.5) * seen(200.0, pw);
			col *= 0.94 + 0.09 * mott + 0.05 * brush;
			if (pat == 3 || pat == 4) {
				vec2 h0 = carved(q, pat, pw);
				float ev = 0.02;
				float eu = max(0.0012, pw * 0.7);
				g = vec2((carved(q + vec2(eu, 0.0), pat, pw).x - h0.x) / eu, (carved(q + vec2(0.0, ev), pat, pw).x - h0.x) / ev);
				col *= 1.0 - 0.58 * h0.y;
			} else if (pat == 5) {               // (lozenges in two colors between lines; q.y 0..1 across the beam)
				float c = fract(q.x / 0.24); float no = mod(floor(q.x / 0.24), 2.0);
				float y = abs(q.y - 0.5) * 2.0;
				float wx = pw * 5.0;
				float d = abs(c - 0.5) * 2.0 + y * 1.25;
				float in1 = 1.0 - smoothstep(0.72 - wx, 0.72 + wx, d);
				float ring = in1 * smoothstep(0.52 - wx, 0.52 + wx, d);
				vec3 tone = mix(vec3(0.028, 0.055, 0.19), vec3(0.3, 0.045, 0.03), no);
				float chip = smoothstep(0.72, 0.8, n3(vec3(q.x * 80.0, q.y * 13.0, sd)) * 0.55 + mott * 0.45) * 0.8 * seen(50.0, pw);
				vec3 was = col;
				col = mix(col, tone, in1 * (1.0 - ring) * (1.0 - chip));
				float dot_ = 1.0 - smoothstep(0.16 - wx, 0.16 + wx, d);
				col = mix(col, tone, (1.0 - smoothstep(0.0, 0.03 + wx, abs(y - 0.86))) * 0.8 * (1.0 - chip));
				col = mix(col, was * 0.4, 0.3 * (1.0 - smoothstep(0.0, 0.05, abs(abs(c - 0.5) - 0.5))) * step(y, 0.2));
				metal = max(ring, dot_) * (1.0 - chip) * min(1.0, 0.02 / pw);
				metal_col = vec3(0.8, 0.55, 0.17);
			}
			col = mix(col, col * vec3(0.62, 0.57, 0.5), smoothstep(0.5, 0.8, mott) * 0.12 + smoothstep(0.78, 1.0, al) * 0.34);
			col = mix(col, min(col * 1.3 + 0.022, vec3(0.92)), smoothstep(0.3, 0.8, edge) * 0.6);
			rough = 0.55; spec = 0.3;
		}
	} else {
		int part = int(UV.x + 0.5);
		float near = clamp(UV.y, 0.0, 1.0);
		g = vec2(0.0);
		if (part == 0) {                      // enamel, baked on steel
			col *= 0.95 + 0.07 * n3(lp * 11.0);
			gloss = 1.0;
			rough = 0.14; spec = 0.55;
			float chip = smoothstep(0.76, 0.79, n3(lp * 95.0) * 0.55 + n3(lp * 21.0) * 0.45 + 0.17 * (1.0 - al) - 0.03);
			col = mix(col, vec3(0.05, 0.04, 0.036), chip * seen(40.0, pw));
			gloss *= 1.0 - chip;
		} else if (part == 1) {               // the inside, white enamel with the bulb's light on it
			vec3 warm = col;
			col = vec3(0.8, 0.78, 0.73);
			back = warm * mix(0.26, 1.05, near * near);
			rough = 0.25; spec = 0.4;
		} else if (part == 2) {
			metal = 1.0; metal_col = col * (0.88 + 0.16 * n3(lp * 90.0) * seen(90.0, pw));
			rough = 0.3;
		} else if (part == 3) {               // a frosted bulb, hottest in the middle
			float f = clamp(dot(N, normalize(VIEW)), 0.0, 1.0);
			back = col * mix(0.95, 2.9, f * f * f) * mix(0.7, 1.0, near);
			col = vec3(0.7, 0.68, 0.62);
			rough = 0.3;
		} else if (part == 4) {               // cotton cord, two threads twisted
			float tw = 0.5 + 0.5 * sin((UV2.x * 4.0 + UV2.y * 330.0));
			col *= mix(0.75, 0.55 + 0.75 * tw, seen(60.0, pw));
			rough = 0.95;
		} else if (part == 5) {
			col *= 0.85 + 0.3 * n3(lp * 70.0);
			gloss = 0.35;
			rough = 0.5; spec = 0.45;
		} else {
			gloss = 0.7;
			rough = 0.2; spec = 0.5;
		}
	}
	N = lean(N, px, py, qx, qy, g);
	NORMAL = N;
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-normalize(VIEW), N), 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(N, normalize(VIEW)), 0.0, 1.0), 4.0);
	float rm = room(rv, mix(0.24, 0.1, gloss));
	col = mix(col, gild(metal_col, rm), metal);
	back += col * metal * 0.16;
	rough = mix(rough, 0.36, metal);
	spec = mix(spec, 0.6, metal);
	col *= mix(1.0, rm, 0.32 * gloss);
	col += vec3(0.9, 0.95, 1.0) * (fres * 0.12 + smoothstep(1.02, 1.45, rm) * 0.14) * gloss;
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = back;
}
"""

static var _shader: Shader
static var _mats := {}


# A shell's material, for HollowBuildings._mat: one per number and detail.
static func shell_material(m: int, low: bool) -> ShaderMaterial:
	return _make(m, low)


static func material(bucket: String) -> Material:
	if MATS.has(bucket):
		return _make(bucket, Graphics.quality <= 0)
	return SW.material(bucket)


static func _make(id, low: bool) -> ShaderMaterial:
	var key := "%s_%d" % [id, int(low)]
	if _mats.has(key):
		return _mats[key]
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(load("res://scripts/kitchen_light.gd").into(SHADER.replace("NOISE", FS.NOISE).replace("STONE", Stone.LIB)))
	var e: Array = MATS[id]
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("mode", e[0])
	m.set_shader_parameter("pa", e[1])
	m.set_shader_parameter("pb", e[2])
	m.set_shader_parameter("detail", not low)
	m.set_shader_parameter("as_seen", id is String)
	if PANELS.has(id):
		m.set_shader_parameter("panels", PackedVector4Array(PANELS[id]))
	_mats[key] = m
	return m


# (for fx_warmup.gd: one shader does it all; one material a mode so each has been drawn once)
static func materials() -> Array:
	var out := []
	for id in [WALL, PINE, TILES, "b9_run", "b9_lamp", "b9_sky", "b9_coffer"]:
		out.append(_make(id, Graphics.quality <= 0))
	return out


# Where the townhouse's ceilings have molded panels (x0, z0, x1, z1).
const PANELS := {
	CEIL_DOWN: [Vector4(-1.95, -1.9, 3.0, 2.7), Vector4(-1.95, -2.95, 3.0, -2.15), Vector4(0, 0, 0, 0)],
	CEIL_UP: [Vector4(-1.0, -0.55, 3.4, 2.95), Vector4(-3.4, -0.55, -1.35, 2.95), Vector4(-0.6, -2.95, 3.0, -1.4)],
}


# ---------------------------------------------------------------- shapes

const PAINT := 0
const TIMBER := 1
const GILT := 2
const DENTILS := 3
const EGGS := 4
const DIAPER := 5

const ENAMEL := 0.0
const LIT := 1.0
const BRASS := 2.0
const BULB := 3.0
const CORD := 4.0
const IRON := 5.0
const CHINA := 6.0


static func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# A molding's section as points [out from the wall, up from `y`, color, alpha, pattern of the piece from here to the next
# (default PAINT), hard corner here (default true)], foot first, so what is outside is on its right hand going up.
# run() takes it round `path`, the wall's corners as [x, z] (the room on the left hand walking along it, seen from above with
# x right and z down the page: counterclockwise round a room), mitred at each; closed, or with open ends that die into something.
static func run(k: Dictionary, path: Array, y: float, sec: Array, closed := true, seed := 0.0) -> void:
	var b := SW._b(k, "b9_run")
	var n := path.size()
	var dirs := []
	for i in (n if closed else n - 1):
		var p: Array = path[i]
		var q: Array = path[(i + 1) % n]
		dirs.append(Vector2(q[0] - p[0], q[1] - p[1]).normalized())
	var mitre := []   # (how a corner moves for each metre out from the wall)
	for i in n:
		var d1: Vector2 = dirs[i % dirs.size()] if closed or i < n - 1 else dirs[n - 2]
		var d0: Vector2 = dirs[(i - 1 + dirs.size()) % dirs.size()] if closed or i > 0 else dirs[0]
		var n0 := Vector2(d0.y, -d0.x)
		var n1 := Vector2(d1.y, -d1.x)
		mitre.append((n0 + n1) / (1.0 + n0.dot(n1)))
	var nrm := _slopes(sec)
	var far := 0.0
	var vs := [0.0]
	for j in range(1, sec.size()):
		far += Vector2(sec[j][0], sec[j][1]).distance_to(Vector2(sec[j - 1][0], sec[j - 1][1]))
		vs.append(far)
	for i in dirs.size():
		var a: Array = path[i]
		var c: Array = path[(i + 1) % n]
		var ma: Vector2 = mitre[i]
		var mc: Vector2 = mitre[(i + 1) % n]
		var dir: Vector2 = dirs[i]
		var inn := Vector3(dir.y, 0, -dir.x)
		var put := func(at: Array, m: Vector2, s: Array) -> Vector3:
			return Vector3(at[0] + m.x * s[0], y + s[1], at[1] + m.y * s[0])
		var ua: float = Vector2(a[0], a[1]).dot(dir)
		for j in sec.size() - 1:
			var s0: Array = sec[j]
			var s1: Array = sec[j + 1]
			var pat: int = s0[4] if s0.size() > 4 else PAINT
			var band := pat >= DENTILS
			var n0: Vector2 = nrm[j][1]
			var n1: Vector2 = nrm[j + 1][0]
			var w0 := inn * n0.x + Vector3.UP * n0.y
			var w1 := inn * n1.x + Vector3.UP * n1.y
			var v0: float = 0.0 if band else vs[j]
			var v1: float = 1.0 if band else vs[j + 1]
			var p: Array = [put.call(a, ma, s0), put.call(c, mc, s0), put.call(c, mc, s1), put.call(a, ma, s1)]
			var us := p.map(func(v: Vector3) -> float: return Vector2(v.x, v.z).dot(dir) - ua)
			b.grain = float(pat)
			b.quad(Transform3D(), [p[0], w0, _a(s0[2], s0[3]), Vector2(us[0], v0)], [p[1], w0, _a(s0[2], s0[3]), Vector2(us[1], v0)],
					[p[2], w1, _a(s0[2] if band else s1[2], s1[3]), Vector2(us[2], v1)], [p[3], w1, _a(s0[2] if band else s1[2], s1[3]), Vector2(us[3], v1)], seed)
	if not closed:   # (the ends, closed: a fan on the section)
		for e in 2:
			var at: Array = path[0] if e == 0 else path[n - 1]
			var d: Vector2 = dirs[0] if e == 0 else dirs[n - 2]
			var inn := Vector3(d.y, 0, -d.x)
			var face := Vector3(d.x, 0, d.y) * (-1.0 if e == 0 else 1.0)
			var pt := func(s: Array) -> Array: return [Vector3(at[0], y + s[1], at[1]) + inn * float(s[0]), face, _a(s[2], 1.0), Vector2(s[0], s[1])]
			for j in range(1, sec.size() - 1):
				b.tri(Transform3D(), pt.call(sec[0]), pt.call(sec[j]), pt.call(sec[j + 1]), seed)
	b.grain = 0.0


# Each section point's normals, [below it, above it] (out, up): one and the same where the corner is soft.
static func _slopes(sec: Array) -> Array:
	var out := []
	var flat := []
	for j in sec.size() - 1:
		var t := Vector2(sec[j + 1][0] - sec[j][0], sec[j + 1][1] - sec[j][1]).normalized()
		flat.append(Vector2(t.y, -t.x))
	for j in sec.size():
		var lo: Vector2 = flat[maxi(j - 1, 0)]
		var hi: Vector2 = flat[mini(j, flat.size() - 1)]
		var hard: bool = sec[j][5] if sec[j].size() > 5 else true
		if not hard:
			var m := (lo + hi).normalized()
			lo = m
			hi = m
		out.append([lo, hi])
	return out


# The corners of a room, [x0, z0, x1, z1], in run()'s order.
static func room(x0: float, z0: float, x1: float, z1: float) -> Array:
	return [[x0, z0], [x0, z1], [x1, z1], [x1, z0]]


# A thing turned on an upright axis through xf's origin: prof [radius, y, sides, hard corner (default false), alpha (default 1),
# how near the bulb (default 0)] from one end to the other; `out` 1 if what is outside is on the right hand going along it
# (up the outside), -1 for the inside of a bowl. Two neighboring rings have the same sides or one twice the other's.
static func turned(k: Dictionary, xf: Transform3D, prof: Array, col: Color, part: float, out := 1.0) -> void:
	var b := SW._b(k, "b9_lamp")
	var sec := prof.map(func(p: Array) -> Array: return [p[0], p[1], col, 1.0, 0, p[3] if p.size() > 3 else false])
	var nrm := _slopes(sec)
	var at := func(j: int, i: int, n: int, side: int) -> Array:
		var p: Array = prof[j]
		var a := TAU * i / n
		var d := Vector3(cos(a), 0.0, sin(a))
		var m: Vector2 = nrm[j][side] * out
		if float(p[0]) < 1e-5 and absf(m.y) > 0.2:   # (a pole)
			m = Vector2(0.0, signf(m.y))
		return [d * float(p[0]) + Vector3.UP * float(p[1]), d * m.x + Vector3.UP * m.y, _a(col, p[4] if p.size() > 4 else 1.0), Vector2(part, p[5] if p.size() > 5 else 0.0)]
	for j in prof.size() - 1:
		var n0: int = prof[j][2]
		var n1: int = prof[j + 1][2]
		if n0 == n1:
			for i in n0:
				b.quad(xf, at.call(j, i, n0, 1), at.call(j, i + 1, n0, 1), at.call(j + 1, i + 1, n1, 0), at.call(j + 1, i, n1, 0))
		else:   # (half as many sides at one end)
			var jb := j if n0 > n1 else j + 1
			var js := j + 1 if n0 > n1 else j
			var sb := 1 if n0 > n1 else 0
			var nb := maxi(n0, n1)
			for i in range(0, nb, 2):
				var m: Array = at.call(jb, i + 1, nb, sb)
				var s0: Array = at.call(js, i / 2, nb / 2, 1 - sb)
				var s1: Array = at.call(js, i / 2 + 1, nb / 2, 1 - sb)
				b.tri(xf, at.call(jb, i, nb, sb), m, s0)
				b.tri(xf, m, s1, s0)
				b.tri(xf, m, at.call(jb, i + 2, nb, sb), s1)


# The shade every hanging lamp here has, its rim's plane at xf's origin: an enamel bowl in a smooth curve to a neck, its rim
# rolled outward over a wire, white and lit inside, a frosted bulb in a china socket. r the rim's radius, h up to the neck's top.
# o: "glow" the light's color, "n" sides at the rim, "flat" 0 a bell, 1 a wide shallow dish on a tall neck, "neck" its radius,
# "rim" the rolled rim's own color (brass) or none, "bulb" its size.
static func shade(k: Dictionary, xf: Transform3D, r: float, h: float, col: Color, o := {}) -> void:
	var n: int = o.get("n", 24)
	var m := n / 2
	var s6 := maxi(6, m / 2)
	var nk: float = o.get("neck", 0.045)
	var glow: Color = o.get("glow", Color(1.0, 0.84, 0.6))
	var f: float = o.get("flat", 0.0)
	var rim: Color = o.get("rim", col)
	var rp := BRASS if o.has("rim") else ENAMEL
	var w := minf(0.0075, r * 0.045)   # (the wire in the rim)
	# the roll, from inside round under and up the outside
	turned(k, xf, [[r - w * 1.1, w * 1.1, n], [r + w * 0.1, -w * 0.7, n, false, 0.5], [r + w * 0.1, w * 1.7, n, true, 0.6]], rim, rp)
	var bowl := [[r + w * 0.1, w * 1.7, n, true, 0.6], [lerpf(r * 0.9, r * 0.8, f), h * lerpf(0.27, 0.16, f), n], [lerpf(r * 0.62, r * 0.5, f), h * lerpf(0.6, 0.36, f), m if o.get("slim", false) else n],
			[lerpf(r * 0.34, nk * 1.35, f), h * lerpf(0.83, 0.62, f), m], [nk, h, s6, true]]
	turned(k, xf, bowl, col, ENAMEL)
	# the inside, a sheet's thickness in, closed over the bulb
	var t := 0.004
	var top := h * lerpf(0.8, 0.6, f) - t
	turned(k, xf, [[r - w * 1.1, w * 1.1, n, false, 1.0, 0.0], [lerpf(r * 0.88, r * 0.78, f) - t, h * lerpf(0.3, 0.17, f) - t, m, false, 1.0, 0.35],
			[lerpf(r * 0.56, r * 0.42, f) - t, h * lerpf(0.61, 0.38, f) - t, m, false, 1.0, 0.75], [nk * 0.6, top, s6, false, 1.0, 1.0]], glow, LIT, -1.0)
	# the socket and the bulb, its foot a little under the rim
	var s: float = o.get("bulb", 1.0)
	var foot: float = o.get("foot", -0.012)
	turned(k, xf, [[0.017 * s, foot + 0.09 * s, s6], [nk * 0.72, minf(foot + 0.105 * s, top - 0.02), s6, true], [nk * 0.72, top + 0.004, s6]], Color(0.9, 0.88, 0.82), CHINA)
	var ball := []
	var bn: int = 10 if o.get("slim", false) else 12
	for e: Array in [[0.0, 0.0, bn], [0.52, 0.075, bn], [0.88, 0.29, bn], [1.0, 0.58, bn], [0.8, 0.93, bn], [0.4, 1.36, bn / 2]]:
		ball.append([0.034 * s * e[0], foot + 0.068 * s * e[1], e[2], false, 1.0, 1.0 - 0.6 * e[1] / 1.4])
	turned(k, xf, ball, glow.lerp(Color.WHITE, 0.45), BULB)


# A lamp hanging from the ceiling at `top` to its rim at rim_y: a turned ceiling cup, a twisted cord, a cap and gallery, the shade.
# o, beside shade()'s: "cap" the metal's color (brass; "iron": true for black iron), "cup" the ceiling cup's radius.
static func pendant(k: Dictionary, top: Vector3, rim_y: float, r: float, h: float, col: Color, o := {}) -> void:
	var xf := Transform3D(Basis(), Vector3(top.x, rim_y, top.z))
	shade(k, xf, r, h, col, o)
	var iron: bool = o.get("iron", false)
	var cap: Color = o.get("cap", Color(0.09, 0.085, 0.08) if iron else Color(0.83, 0.62, 0.27))
	var part := IRON if iron else BRASS
	var nk: float = o.get("neck", 0.045)
	var s6 := maxi(6, int(o.get("n", 24)) / 4)
	var m := s6 * 2
	turned(k, xf, [[nk * 1.2, h - 0.008, m], [nk * 0.95, h + 0.016, s6], [nk * 0.4, h + 0.032, s6], [0.004, h + 0.062, s6]], cap, part)
	var cup: float = o.get("cup", 0.05)
	var up := Transform3D(Basis(), top)
	turned(k, up, [[0.004, -0.034, 6], [cup * 0.4, -0.028, 6], [cup * 0.95, -0.011, 12], [cup, 0.004, 12]], cap, part)
	var b := SW._b(k, "b9_lamp")   # the cord
	var y0 := rim_y + h + 0.055
	var y1 := top.y - 0.03
	var cc: Color = o.get("cord", Color(0.17, 0.14, 0.11))
	for i in 4:
		var q := []
		for e: Array in [[i, y0], [i + 1, y0], [i + 1, y1], [i, y1]]:
			var a := TAU * float(e[0]) / 4.0
			var d := Vector3(cos(a), 0, sin(a))
			q.append([Vector3(top.x, e[1], top.z) + d * 0.0045, d, cc, Vector2(CORD, 0.0)])
		var was := b.w.size()
		b.quad(Transform3D(), q[0], q[1], q[2], q[3])
		for v in range(was, b.w.size()):   # (which way round and how high, for the twist)
			b.w[v] = Vector2(atan2(b.v[v].z - top.z, b.v[v].x - top.x) if i < 3 or b.v[v].z < top.z - 0.0001 else TAU, b.v[v].y)


# A straight timber under a ceiling: along x or z (axis 0, 1) from a to b at `mid` across, w wide, its foot at y0, its sides up to
# y1, both arrises molded with a round and a quirk; `soffit` the pattern on its foot. Its ends die into the walls.
static func beam(k: Dictionary, axis: int, a: float, b: float, mid: float, w: float, y0: float, y1: float, col: Color, side_col: Color, pat := PAINT, soffit := PAINT, seed := 0.0, fillet = null) -> void:
	var r := minf(0.03, w * 0.2)
	var sec := []
	var hw := w * 0.5
	if fillet != null:   # (a gilt quarter round where it meets the boards)
		sec.append([-hw - 0.016, y1, fillet, 0.4, GILT, true])
		sec.append([-hw - 0.011, y1 - 0.013, fillet, 0.4, GILT, false])
		sec.append([-hw, y1 - 0.018, side_col, 1.0, pat, true])
	else:
		sec.append([-hw, y1, side_col, 1.0, pat, true])
	sec.append([-hw, y0 + r * 1.3, side_col, 0.5, pat, true])
	sec.append([-hw + r * 0.28, y0 + r * 1.15, side_col, 0.7, pat, true])
	sec.append([-hw + r * 0.45, y0 + r * 0.42, col, 0.2, pat, false])
	sec.append([-hw + r * 1.2, y0, col, 0.6, soffit, true])
	var other := []
	for i in range(sec.size() - 1, -1, -1):
		var e: Array = sec[i].duplicate()
		e[0] = -float(e[0])
		e[4] = sec[maxi(i - 1, 0)][4]
		other.append(e)
	sec.append_array(other)
	# across: +out is to the right of the way it runs, so the section, taken left to right, faces down
	var bag := SW._b(k, "b9_run")
	var nrm := _slopes(sec)
	var dir := Vector3.RIGHT if axis == 0 else Vector3.BACK
	var acr := Vector3.BACK if axis == 0 else Vector3.RIGHT
	var v := 0.0
	for j in sec.size() - 1:
		var s0: Array = sec[j]
		var s1: Array = sec[j + 1]
		var band: bool = int(s0[4]) >= DENTILS
		var l := Vector2(s1[0] - s0[0], s1[1] - s0[1]).length()
		var n0: Vector2 = nrm[j][1]
		var n1: Vector2 = nrm[j + 1][0]
		var w0 := acr * n0.x + Vector3.UP * n0.y
		var w1 := acr * n1.x + Vector3.UP * n1.y
		var p0 := acr * (mid + float(s0[0])) + Vector3.UP * float(s0[1])
		var p1 := acr * (mid + float(s1[0])) + Vector3.UP * float(s1[1])
		var va := 0.0 if band else v
		var vb := 1.0 if band else v + l
		bag.grain = float(s0[4])
		bag.quad(Transform3D(), [p0 + dir * a, w0, _a(s0[2], s0[3]), Vector2(0.0, va)], [p0 + dir * b, w0, _a(s0[2], s0[3]), Vector2(b - a, va)],
				[p1 + dir * b, w1, _a(s0[2] if band else s1[2], s1[3]), Vector2(b - a, vb)], [p1 + dir * a, w1, _a(s0[2] if band else s1[2], s1[3]), Vector2(0.0, vb)], seed)
		v += l
	bag.grain = 0.0


# A field of a ceiling, x0..x1 by z0..z1 at y, facing down: "b9_sky" or "b9_coffer". turn: its u runs along z.
static func field(k: Dictionary, bucket: String, x0: float, z0: float, x1: float, z1: float, y: float, col: Color, turn := false) -> void:
	var b := SW._b(k, bucket)
	var c := Vector2(x0 + x1, z0 + z1) * 0.5
	var hs := Vector2(x1 - x0, z1 - z0) * 0.5
	if turn:
		hs = Vector2(hs.y, hs.x)
	b.grain = hs.x
	var q := []
	for p: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]:
		var uv := p - c
		if turn:
			uv = Vector2(uv.y, uv.x)
		q.append([Vector3(p.x, y, p.y), Vector3.DOWN, col, uv])
	b.quad(Transform3D(), q[0], q[1], q[2], q[3], hs.y)
	b.grain = 0.0


# ---------------------------------------------------------------- into the buildings

static var _cache := {}


# What each building gets, under a node of its own; HollowBuildings.make calls this once a building.
static func hang(root: Node3D, kind: String, look: int) -> void:
	if HK.shut_all or not kind in KINDS:
		return
	look = clampi(look, 0, 3)
	var key := "%s_%d" % [kind, look]
	if not _cache.has(key):
		var k := {}
		match kind:
			"bakery": _bakery(k, look, load("res://scripts/bakery.gd"))
			"cottage": _cottage(k)
			"townhouse": _townhouse(k, look, load("res://scripts/house_townhouse.gd"))
			"shop": _shop(k, load("res://scripts/house_shop.gd"))
			"butcher_shop": _butcher(k, look, load("res://scripts/butcher_shop.gd"))
			"computer_shop": _computer(k, look, load("res://scripts/computer_shop.gd"))
			"classroom": _school(k, look, load("res://scripts/classroom.gd"))
			"cloister": _cloister(k, look, load("res://scripts/cloister.gd"))
		_cache[key] = _mesh(k)
	if _cache[key] == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "FinishRooms"
	mi.mesh = _cache[key]
	mi.set_meta("no_collide", true)
	root.add_child(mi)


static func _mesh(k: Dictionary) -> ArrayMesh:
	var mesh: ArrayMesh = null
	var names: Array = k.keys()
	names.sort()
	for b: String in names:
		var bag: SW.Bag = k[b]
		if bag.v.is_empty():
			continue
		if mesh == null:
			mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bag.mesh().surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(b))
		mesh.surface_set_name(mesh.get_surface_count() - 1, b)
	return mesh


const KINDS := ["bakery", "cottage", "townhouse", "shop", "butcher_shop", "computer_shop", "classroom", "cloister"]


# ---- what nobody can see: the faces of a shell's boxes that lie wholly inside its other boxes (a wall's pieces against each
# other, the backs of linings, skirtings and casings in the wall behind). They are left out, for what is added here.
static func unbury(mesh: ArrayMesh, kind: String) -> ArrayMesh:
	if not kind in KINDS:
		return mesh
	var boxes: Array[AABB] = []
	var faces := []      # [surface, first corner, normal's axis, its sign, extent, box]
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		if arr[Mesh.ARRAY_INDEX] != null:
			continue
		var clear: bool = mesh.surface_get_name(s) in ["m12", "m18"]   # (stained glass, water)
		var i := 0
		while i + 36 <= v.size():
			var ab := _box_at(v, ns, i)
			if ab.size.x <= 0.0:
				i += 3
				continue
			if not clear:
				for f in 6:
					var j := i + f * 6
					var ax := ns[j].abs().max_axis_index()
					faces.append([s, j, ax, signf(ns[j][ax]), AABB(v[j], Vector3.ZERO).expand(v[j + 1]).expand(v[j + 2]).expand(v[j + 5]).expand(v[j + 4]), boxes.size()])
				boxes.append(ab)
			i += 36
	var gone := {}
	for f: Array in faces:
		var g: AABB = f[4]
		var ax: int = f[2]
		var at := g.position[ax] + 0.0012 * float(f[3])
		var a1 := (ax + 1) % 3
		var a2 := (ax + 2) % 3
		var lo := Vector2(g.position[a1], g.position[a2])
		var hi := Vector2(g.end[a1], g.end[a2])
		var cover: Array[Rect2] = []
		var whole := false
		for bi in boxes.size():
			var bb := boxes[bi]
			if at <= bb.position[ax] or at >= bb.end[ax] or bi == f[5]:
				continue
			var p := Vector2(bb.position[a1], bb.position[a2])
			var q := Vector2(bb.end[a1], bb.end[a2])
			if p.x >= hi.x or p.y >= hi.y or q.x <= lo.x or q.y <= lo.y:
				continue
			if p.x <= lo.x + 1e-5 and p.y <= lo.y + 1e-5 and q.x >= hi.x - 1e-5 and q.y >= hi.y - 1e-5:
				whole = true
				break
			cover.append(Rect2(p, q - p))
		if not whole and cover.size() > 1:   # (several together)
			var us := [lo.x, hi.x]
			var vs := [lo.y, hi.y]
			for r in cover:
				for u: float in [r.position.x, r.end.x]:
					if u > lo.x and u < hi.x:
						us.append(u)
				for u: float in [r.position.y, r.end.y]:
					if u > lo.y and u < hi.y:
						vs.append(u)
			us.sort()
			vs.sort()
			whole = true
			for iu in us.size() - 1:
				for iv in vs.size() - 1:
					if us[iu + 1] - us[iu] < 1e-5 or vs[iv + 1] - vs[iv] < 1e-5:
						continue
					var c := Vector2(us[iu] + us[iu + 1], vs[iv] + vs[iv + 1]) * 0.5
					if not cover.any(func(r: Rect2) -> bool: return r.has_point(c)):
						whole = false
						break
				if not whole:
					break
		if whole:
			gone[Vector2i(f[0], f[1])] = true
	if gone.is_empty():
		return mesh
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var n: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var keep := PackedInt32Array()
		for j in range(0, n, 3):
			if not (gone.has(Vector2i(s, j)) or gone.has(Vector2i(s, j - 3))):
				keep.append_array([j, j + 1, j + 2])
		if keep.is_empty():
			continue
		if keep.size() < n:
			for c in arr.size():
				if arr[c] == null or c == Mesh.ARRAY_INDEX:
					continue
				var was = arr[c]
				var per: int = was.size() / n   # (a tangent has four numbers a corner)
				var now = was.duplicate()
				now.resize(keep.size() * per)
				for j in keep.size():
					for e in per:
						now[j * per + e] = was[keep[j] * per + e]
				arr[c] = now
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
		out.surface_set_name(out.get_surface_count() - 1, mesh.surface_get_name(s))
	return out


# The upright box whose 36 corners start at i (Bld._box writes them so), or one of no size.
static func _box_at(v: PackedVector3Array, ns: PackedVector3Array, i: int) -> AABB:
	var none := AABB()
	for f in 6:
		var n := ns[i + f * 6]
		if maxf(absf(n.x), maxf(absf(n.y), absf(n.z))) < 0.9999 or n.dot(ns[i + f * 6 + 5]) < 0.9999:
			return none
	for f in [0, 2, 4]:
		if ns[i + f * 6].dot(ns[i + f * 6 + 6]) > -0.9999:
			return none
	var ab := AABB(v[i], Vector3.ZERO)
	for j in range(1, 36):
		ab = ab.expand(v[i + j])
	for j in 36:
		var p := v[i + j]
		for ax in 3:
			if absf(p[ax] - ab.position[ax]) > 1e-4 and absf(p[ax] - ab.end[ax]) > 1e-4:
				return none
	return ab


# ---- the bakery: a cove with a bead over it round both rooms, a rail under the frieze, limewashed boards overhead, six lamps

static func _bakery(k: Dictionary, look: int, Bakery) -> void:
	var y: float = Bakery.H - 0.294   # (the boards' face)
	var x: float = Bakery.W * 0.5 - Bakery.T - 0.03
	var z: float = Bakery.D * 0.5 - Bakery.T - 0.03
	var white := Color(0.95, 0.925, 0.87)
	var tint := white.lerp(Color(Bakery.WALL[look]), 0.62)
	var sec := _cornice(white, 0.15, 0.11)
	var rail := [[-0.004, -0.5, white, 0.6], [0.02, -0.5, white, 0.4, PAINT, false], [0.033, -0.476, white, 0.3, PAINT, false], [0.02, -0.459, white, 0.7],
			[0.02, -0.436, white, 0.3], [0.009, -0.432, white, 1.0], [0.009, -0.14, tint, 1.0]]
	rail[5][2] = tint
	for r: Array in [[-x, 0.1, x, z], [-x, -z, x, -0.1]]:
		run(k, room(r[0], r[1], r[2], r[3]), y, sec, true, r[1])
		run(k, room(r[0], r[1], r[2], r[3]), y, rail, true, r[1] + 0.4)
	for at: Array in Bakery.LAMPS:
		pendant(k, Vector3(at[0], y, at[1]), 2.75, 0.22, 0.25, Bakery.CREAM, {"slim": true, "glow": Color(1.0, 0.86, 0.64), "rim": Color(0.83, 0.62, 0.27)})


# ---- the cottage: a chamfered and beaded oak rail where the lime plaster ends on the two gable walls

static func _cottage(k: Dictionary) -> void:
	var oak := Color("#6b482b")
	var sec := [[-0.02, -0.105, oak, 0.6, TIMBER], [0.03, -0.105, oak, 0.3, TIMBER], [0.046, -0.088, oak, 0.25, TIMBER], [0.046, -0.03, oak, 0.6, TIMBER], [0.04, -0.024, oak, 0.9, TIMBER],
			[0.052, -0.012, oak, 0.2, TIMBER, false], [0.052, 0.004, oak, 0.2, TIMBER, false], [0.04, 0.014, oak, 0.9, TIMBER], [0.046, 0.026, oak, 0.4, TIMBER], [0.046, 0.05, oak, 0.25, TIMBER],
			[-0.05, 0.068, oak, 0.8, TIMBER]]
	run(k, [[-3.22, -2.64], [-3.22, 2.64]], 3.1, sec, false, 0.3)
	run(k, [[3.22, 2.64], [3.22, -2.64]], 3.1, sec, false, 0.7)


# ---- the townhouse: a cornice with eggs and darts downstairs, one with dentils upstairs, both round the chimney breasts and the
# partition; molded panels on the ceilings are the ceilings' own material (PANELS); its lamps

static func _townhouse(k: Dictionary, look: int, H) -> void:
	var c := Color(H.TRIM[look])
	var y1: float = H.F2 - 0.25
	run(k, [[-3.72, -3.22], [-3.72, -3.0], [-3.3, -3.0], [-3.3, -1.85], [-3.72, -1.85], [-3.72, 3.22], [3.72, 3.22], [3.72, -1.55], [3.3, -1.55], [3.3, -2.85], [3.72, -2.85], [3.72, -3.22]], y1,
			_rich(c, EGGS), true, 0.1)
	run(k, [[-3.708, -3.208], [-3.708, -3.0], [-3.45, -3.0], [-3.45, -1.85], [-3.708, -1.85], [-3.708, 3.208], [3.708, 3.208], [3.708, -0.94], [-2.25, -0.94], [-2.25, -1.06], [3.708, -1.06],
			[3.708, -1.55], [3.3, -1.55], [3.3, -2.85], [3.708, -2.85], [3.708, -3.208]], H.H - 0.25, _rich(c, DENTILS), true, 0.6)
	for at: Vector3 in H.ROSES:
		pendant(k, at - Vector3(0, 0.055, 0), at.y - 0.75, 0.17, 0.2, Color("#efe4c8"), {"neck": 0.036, "cup": 0.03, "rim": Color(0.83, 0.62, 0.27), "glow": Color(1.0, 0.85, 0.62)})


# A house's cornice, 16 cm tall and 10 out: a bead, a band of ornament, a cove, a corona, closed on top.
static func _rich(c: Color, band: int) -> Array:
	return [[-0.012, -0.16, c, 0.8], [0.012, -0.16, c, 0.3], [0.012, -0.147, c, 0.7], [0.021, -0.14, c, 0.25, PAINT, false], [0.017, -0.131, c, 0.9], [0.02, -0.129, c, 0.9, band],
			[0.044 if band == EGGS else 0.03, -0.088, c, 0.9], [0.052, -0.088, c, 0.3], [0.052, -0.079, c, 0.5], [0.057, -0.06, c, 1.0, PAINT, false], [0.078, -0.044, c, 0.8], [0.088, -0.044, c, 0.25],
			[0.088, -0.016, c, 0.4], [0.1, -0.005, c, 0.25, PAINT, false], [0.1, 0.003, c, 0.7], [-0.012, 0.003, c, 1.0]]


# ---- the corner shop: its hanging lamps and the three goosenecks over its board

static func _shop(k: Dictionary, S) -> void:
	for at: Vector3 in S.lamp_spots():
		pendant(k, Vector3(at.x, S.H - 0.25, at.z), at.y - 0.262, 0.23, 0.26, Color(0.93, 0.9, 0.82), {"slim": true, "rim": S.GOLD, "cap": S.GOLD, "glow": Color(1.0, 0.86, 0.64)})
	for x: float in [-3.0, 0.0, 3.0]:
		var base := Vector3(x, 4.17, S.D * 0.5 + 0.17)
		var tilt := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(28.0)), base + Vector3(0, -0.04, 0.46))
		var xf := tilt * Transform3D(Basis(), Vector3(0, -0.125, 0))
		shade(k, xf, 0.14, 0.127, Color(0.12, 0.2, 0.16), {"n": 20, "slim": true, "neck": 0.03, "bulb": 0.8})
		turned(k, xf, [[0.03, 0.127, 6, true], [0.018, 0.137, 6], [0.0, 0.14, 6]], Color(0.12, 0.2, 0.16), ENAMEL)   # (its neck closed over: from above you saw into it)


# ---- the butcher's: a heavy cornice in his trim color in both rooms, warehouse shades on black iron

static func _butcher(k: Dictionary, look: int, S) -> void:
	var c: Dictionary = S.pal(look, load("res://scripts/hollow_buildings.gd"))
	var I = load("res://scripts/butcher_shop_inside.gd")
	var x: float = S.W * 0.5 - S.T - 0.03
	var z: float = S.D * 0.5 - S.T - 0.03
	var rail := Color(c["rail"])
	var sec := [[-0.012, -0.135, rail, 0.7], [0.016, -0.135, rail, 0.3], [0.016, -0.118, rail, 0.6], [0.03, -0.108, rail, 0.25, PAINT, false], [0.026, -0.094, rail, 0.9],
			[0.032, -0.07, rail, 1.0, PAINT, false], [0.056, -0.044, rail, 0.8], [0.07, -0.044, rail, 0.25], [0.07, -0.01, rail, 0.25], [0.066, 0.004, rail, 0.8]]
	var half: float = I.PT * 0.5
	for r: Array in [[-x, I.PZ + half, x, z], [-x, -z, x, I.PZ - half]]:
		run(k, room(r[0], r[1], r[2], r[3]), S.CEIL, sec, true, r[1])
	var l: Color = c["light"]
	for at: Vector3 in I.LAMPS:
		pendant(k, Vector3(at.x, S.CEIL, at.z), I.LAMP_Y, 0.2, 0.25, Color(c["shade"]), {"flat": 0.55, "iron": true, "slim": look != 0, "glow": l.lerp(Color(1.0, 0.8, 0.52), 0.5), "cord": Color(0.07, 0.065, 0.06)})


# ---- the computer shop: boards 4 cm up between molded beams whose feet are where the flat ceiling was; mineral tiles in the office

static func _computer(k: Dictionary, look: int, S) -> void:
	var c: Dictionary = S.pal(look, load("res://scripts/hollow_buildings.gd"))
	var x: float = S.W * 0.5 - S.T - 0.03
	var z: float = S.D * 0.5 - S.T - 0.03
	var up: float = 0.004 if look == 2 else S.RECESS + 0.004
	var tone: Color = c["skirt"]
	var pat := PAINT
	match look:
		0: tone = Color("#f3f1ea")
		1:
			tone = Color("#2b211c")
			pat = TIMBER
		3:
			tone = Color("#a06a3a")
			pat = TIMBER
	var gilt = Color(0.88, 0.7, 0.34) if look == 0 else null
	var sec := [[-0.012, -0.12, tone, 0.7, pat], [0.014, -0.12, tone, 0.3, pat], [0.014, -0.106, tone, 0.5, pat], [0.026, -0.098, gilt if gilt != null else tone, 0.3, GILT if gilt != null else pat, false],
			[0.022, -0.086, tone, 0.9, pat], [0.03, -0.056, tone, 1.0, pat, false], [0.054, -0.034, tone, 0.8, pat], [0.066, -0.034, tone, 0.25, pat], [0.066, -0.004, tone, 0.3, pat], [0.06, up, tone, 0.8, pat]]
	run(k, room(-x, -z, x, z), S.CEIL, sec, true, 0.2)
	if look == 2:
		return
	for i in 4:
		beam(k, 1, -z, z, -3.15 + 2.1 * i, 0.19, S.CEIL, S.CEIL + up, tone, tone, pat, pat, 0.13 + 0.21 * i, gilt)
	for i in 2:   # (and two across them, lighter)
		beam(k, 0, -x, x, -1.25 + 2.5 * i, 0.13, S.CEIL + 0.012, S.CEIL + up, tone, tone, pat, pat, 0.41 + 0.3 * i, gilt)


# ---- the angels' school downstairs: molded plaster coffers, a rosette in each, laid out round the lights (one flat face each: their
# depth is in the material, there is no room for more triangles here); a cornice under them

static func _school(k: Dictionary, look: int, C) -> void:
	var white := Color(0.965, 0.95, 0.915)
	var tint := white.lerp(Color(C.WAINSCOT[look]), 0.5)
	var lo: float = C.SLAB - 0.044
	_coffers(k, [-2.52, -1.7, 0.5, 2.7, 4.9, 5.75], [-4.75, -3.95, -1.25, 1.45, 3.25], lo, tint, [0.13, 0.13, 0.13, 0.13])
	_coffers(k, [-4.39, -2.68], [-4.75, -2.05, 0.6, 3.25], lo, tint, [0.18, 0.13, 0.11, 0.13])
	_coffers(k, [-5.75, -4.412], [-4.75, -2.06], lo, tint, [0.13, 0.13, 0.1, 0.1])
	var sec := [[-0.02, -0.085, white, 0.8], [0.012, -0.085, white, 0.3], [0.012, -0.075, white, 0.6], [0.024, -0.066, white, 0.25, PAINT, false], [0.02, -0.056, white, 0.9],
			[0.027, -0.034, white, 1.0, PAINT, false], [0.048, -0.018, white, 0.8], [0.058, -0.018, white, 0.25], [0.058, 0.002, white, 0.6]]
	run(k, room(-2.52, -4.745, 5.745, 3.245), lo, sec, true, 0.4)
	run(k, [[-4.41, 3.245], [-2.68, 3.245], [-2.68, -4.745], [-5.745, -4.745], [-5.745, -2.06]], lo, sec, false, 0.8)
	var spot: Vector3 = Vector3(-3.5, lo, -3.4)   # (the hall's halo lamp hangs from here: a gilt cup down to its wires)
	turned(k, Transform3D(Basis(), spot), [[0.004, -0.03, 6], [0.03, -0.024, 6], [0.05, -0.01, 12], [0.055, 0.003, 12]], Color(C.gild(look)), BRASS)


# Coffers between the lines xs and zs, a flat face each at y: rails 14 cm wide between them (edge: how wide they are along the four
# sides, from x0, z0, x1, z1), the rest is the material's.
static func _coffers(k: Dictionary, xs: Array, zs: Array, y: float, tint: Color, edge: Array) -> void:
	var b := SW._b(k, "b9_coffer")
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var lo := Vector2(xs[i], zs[j])
			var hi := Vector2(xs[i + 1], zs[j + 1])
			var a := lo + Vector2(float(edge[0]) if i == 0 else 0.07, float(edge[1]) if j == 0 else 0.07)
			var c := hi - Vector2(float(edge[2]) if i == xs.size() - 2 else 0.07, float(edge[3]) if j == zs.size() - 2 else 0.07)
			var hs := (c - a) * 0.5
			b.grain = hs.x
			var q := []
			for p: Vector2 in [lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)]:
				q.append([Vector3(p.x, y, p.y), Vector3.DOWN, tint, p - (a + c) * 0.5])
			b.quad(Transform3D(), q[0], q[1], q[2], q[3], hs.y)
	b.grain = 0.0


# ---- the cloister's walks: boards painted as a night sky, molded beams painted with lozenges, a plate along both walls

static func _cloister(k: Dictionary, look: int, C) -> void:
	var pl: Dictionary = C.pal(look)
	var cream: Color = pl["beam"]
	var gold: Color = pl["gold"]
	var blue: Color = pl["ceil"]
	blue.a = 0.25 if pl["ivy"] else 0.9
	var y: float = C.CEIL
	var w: float = C.AC + C.AT * 0.5
	var ld: float = C.LONG_D
	var us: Array = C._beam_us()
	var lay := func(s: int, u0: float, u1: float, d0: float, d1: float) -> void:
		var p: Vector3 = C.pt(s, u0, d0, y)
		var q: Vector3 = C.pt(s, u1, d1, y)
		field(k, "b9_sky", minf(p.x, q.x), minf(p.z, q.z), maxf(p.x, q.x), maxf(p.z, q.z), y, blue, s % 2 == 1)
	for s in 4:
		var long := s % 2 == 0
		var cu: float = C.OI + 0.02 if long else w - 0.02
		var ends := [-cu]
		for u: float in us:
			ends.append_array([u - 0.075, u + 0.075])
		ends.append(cu)
		for i in range(0, ends.size(), 2):
			var u0: float = ends[i]
			var u1: float = ends[i + 1]
			if long and (i == 0 or i == ends.size() - 2):   # (a corner: the side walk's long beam ends in it)
				var m := -ld if i == 0 else ld
				lay.call(s, u0, m - 0.065, w - 0.02, ld - 0.065)
				lay.call(s, m + 0.065, u1, w - 0.02, ld - 0.065)
			else:
				lay.call(s, u0, u1, w - 0.02, ld - 0.065)
			lay.call(s, u0, u1, ld + 0.065, C.OI + 0.02)
		# the beams, where build() has the solid ones
		var out := func(d: float) -> float: return C.pt(s, 0.0, d, 0.0).z if long else C.pt(s, 0.0, d, 0.0).x
		var d0: float = minf(out.call(w - 0.02), out.call(C.OI + 0.02))
		var d1: float = maxf(out.call(w - 0.02), out.call(C.OI + 0.02))
		for i in us.size():
			var at: Vector3 = C.pt(s, us[i], 0.0, 0.0)
			beam(k, 1 if long else 0, d0, d1, at.x if long else at.z, 0.16, y - 0.2, y, cream, cream, PAINT, DIAPER, 0.1 * i + 0.27 * s, gold)
		var lu: float = C.OI + 0.01 if long else ld - 0.08
		var mid: float = 0.0 if long else C.CZ
		beam(k, 0 if long else 1, mid - lu, mid + lu, out.call(ld), 0.14, y - 0.17, y, cream.darkened(0.04), cream.darkened(0.04), PAINT, PAINT, 0.33 + 0.2 * s, gold)


# A cornice h tall and w out from the wall, its top in the ceiling: a bead, a cove, a square and a small round.
static func _cornice(c: Color, h: float, w: float) -> Array:
	return [[-0.012, -h, c, 0.7], [w * 0.13, -h, c, 0.35], [w * 0.15, -h * 0.92, c, 0.6], [w * 0.22, -h * 0.88, c, 0.3, PAINT, false], [w * 0.2, -h * 0.82, c, 0.8],
			[w * 0.27, -h * 0.78, c, 1.0, PAINT, false], [w * 0.36, -h * 0.55, c, 1.0, PAINT, false], [w * 0.6, -h * 0.34, c, 1.0, PAINT, false], [w * 0.86, -h * 0.26, c, 0.6],
			[w * 0.89, -h * 0.26, c, 0.3], [w * 0.89, -h * 0.1, c, 0.35], [w, 0.004, c, 0.5]]
