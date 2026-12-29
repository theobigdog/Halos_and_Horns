# The two materials of the beach structures (beach_pieces.gd): SOLID draws every hard thing in one go (wood, paint, rope, brass, surfboards),
# CLOTH the canvas the sun shines through. One material each for all of them, so a piece is one or two draws.
#   UV     metres: along the grain, across it (rope: once round 0..1, metres along; a surfboard: across, up from its tail)
#   UV2    SOLID: x the substance (a const below), y a number of its own for each part. CLOTH: metres from the nearest side seam, from the hem
#   COLOR  as seen; its alpha is the substance's: 1 a face, 0 a rubbed edge (wood, paint); rope: its radius x 10; char, glow: how strongly
#          it glows; cloth: how freely it blows
extends RefCounted

const FS = preload("res://scripts/fine_shaders.gd")

const PAINT := 0      # painted wood, sun-faded and chipped
const WOOD := 1       # bare wood
const END := 2        # a sawn end (UV: metres from its middle)
const ROPE := 3       # laid rope
const METAL := 4      # brass, gold, iron
const GLOSS := 5      # lacquer and lettering paint
const VARNISH := 6    # varnished wood
const ROUGH := 7      # stone, barnacles
const CHAR := 8       # charred wood, embers in its cracks
const GLOW := 9       # lit from inside
const SURF := 10      # a surfboard (the part's number is its painting)

static var _mats := {}


static func material(cloth: bool) -> ShaderMaterial:
	if not _mats.has(cloth):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of((CLOTH if cloth else SOLID).replace("NOISE", FS.NOISE))
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats[cloth] = m
	return _mats[cloth]


const SOLID := """
shader_type spatial;
render_mode diffuse_burley;
const int PAINT = 0; const int WOOD = 1; const int END = 2; const int ROPE = 3; const int METAL = 4;
const int GLOSS = 5; const int VARNISH = 6; const int ROUGH = 7; const int CHAR = 8; const int GLOW = 9; const int SURF = 10;
varying vec3 lp;
varying flat int sub;
varying flat float seed;
NOISE
void vertex() { lp = VERTEX; sub = int(UV2.x + 0.5); seed = UV2.y; }
// how much of a pattern of frequency f (per metre) can be seen when a pixel is w metres
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float line(float d, float half_wide, float w) { return 1.0 - smoothstep(half_wide - w * 0.5, half_wide + w, abs(d)); }
// the normal nn leaned by the slope g of a height drawn over q; px, py, qx, qy: how the place and q change from one pixel to the next
vec3 lean(vec3 nn, vec3 px, vec3 py, vec2 qx, vec2 qy, vec2 g) {
	float d = qx.x * qy.y - qx.y * qy.x;
	if (d * d <= 1e-7 * dot(qx, qx) * dot(qy, qy)) { return nn; }
	vec3 t = (px * qy.y - py * qx.y) / d;
	vec3 b = (py * qx.x - px * qy.x) / d;
	vec3 r1 = cross(b, nn); vec3 r2 = cross(nn, t);
	float det = dot(t, r1);
	if (abs(det) < 1e-12) { return nn; }
	return normalize(nn - (g.x * r1 + g.y * r2) / det);
}
// a made-up sky and beach for metal to show
float room(vec3 rv) {
	float up = smoothstep(-0.2, 0.6, rv.y);
	float hor = exp(-pow(abs((rv.y - 0.02) / 0.2), 2.0));
	return mix(0.5, 1.0, up) - 0.3 * hor + 0.45 * exp(-pow(abs((atan(rv.x, rv.z) + 0.7) / 0.3), 2.0)) * smoothstep(-0.1, 0.3, rv.y);
}
// cracks a board dried with: long, along the grain, closing to nothing
float cracks(vec2 q, float sd, float pw) {
	float wide = 0.047;
	float row = floor(q.y / wide);
	float x = q.x / 0.62 + h3(vec3(row, sd, 3.0)) * 7.0;
	vec3 id = vec3(row + 11.0, floor(x), sd);
	float t = (fract(x) - 0.5) / mix(0.16, 0.46, h3(id + 1.7));
	float at = mix(0.25, 0.75, h3(id + 4.1)) * wide + 0.007 * (n3(vec3(q.x * 8.0, row, sd)) - 0.5);
	float open = mix(0.0007, 0.0024, h3(id + 8.3)) * max(1.0 - t * t, 0.0);
	float here = step(0.45, h3(id)) * step(abs(t), 1.0) * smoothstep(0.0, 0.0004, open);
	return here * (1.0 - smoothstep(open * 0.5, open + pw, abs(q.y - row * wide - at))) * min(1.0, open / (pw * 0.35 + 0.00001));
}
// a board's grain: x its light and dark (0..1), y its height in metres
vec2 grain(vec2 q, float sd, float pw) {
	float k = sd * 37.0 + 2.0;
	float y = q.y + (n3(vec3(q.x * 1.9, q.y * 7.0, k)) - 0.5) * 0.045;
	// a knot here and there, the grain running round it
	float cx = floor(q.x / 0.9);
	vec3 id = vec3(cx, k, 1.0);
	vec2 kn = vec2((cx + 0.2 + 0.6 * h3(id)) * 0.9, (h3(id + 3.0) - 0.5) * 0.09);
	vec2 dk = (q - kn) * vec2(0.42, 1.0);
	float r = length(dk);
	float is_knot = step(0.5, h3(id + 7.0));
	y += is_knot * 0.03 * exp(-r * r / 0.0011) * sign(dk.y);
	float band = n3(vec3(q.x * 0.8, y * 78.0, k));
	float fine = n3(vec3(q.x * 9.0, y * 430.0, k + 7.0));
	float knot = is_knot * (1.0 - smoothstep(0.008, 0.013, r));
	float tone = 0.5 + (band - 0.5) * 0.95 * seen(78.0, pw) + (fine - 0.5) * 0.5 * seen(430.0, pw) - knot * 0.42;
	return vec2(tone, band * 0.0011 * seen(78.0, pw) + fine * 0.00035 * seen(430.0, pw) - knot * 0.001);
}
float relief(vec2 q, float sd, float pw) { return grain(q, sd, pw).y - cracks(q, sd * 91.0, pw) * 0.002; }
// a surfboard's painting: q metres across and up from the tail; what 0 the long board, 1 the swallow tail, 2 the pointed one
float ring_d(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }
float feather(vec2 p, vec2 a, vec2 b, float w) {
	vec2 ab = b - a; float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * t) - w * (0.35 + 0.65 * sin(3.14159 * pow(t, 0.6)));
}
vec3 board_art(vec2 q, int what, float w) {
	vec3 white = vec3(0.95, 0.93, 0.87); vec3 red = vec3(0.90, 0.27, 0.12); vec3 teal = vec3(0.07, 0.62, 0.64); vec3 gold = vec3(0.98, 0.76, 0.25); vec3 navy = vec3(0.08, 0.17, 0.27);
	vec3 col = white;
	vec2 m = vec2(abs(q.x), q.y);
	if (what == 0) {          // racing stripes, a halo between two wings
		col = mix(col, red, line(m.x - 0.155, 0.02, w)); col = mix(col, gold, line(m.x - 0.108, 0.011, w));
		float base = 0.52 - m.x * 0.35;
		col = mix(col, teal, 1.0 - smoothstep(-w, w, q.y - base)); col = mix(col, white, line(q.y - base + 0.045, 0.008, w)); col = mix(col, gold, line(q.y - base + 0.085, 0.017, w));
		vec2 c = vec2(m.x, q.y - 1.42);
		float wing = 1.0;
		for (int i = 0; i < 5; i++) { float f = float(i); wing = min(wing, feather(c, vec2(0.036, 0.02 - f * 0.022), vec2(0.235 - f * 0.028, 0.135 - f * 0.062), 0.0165)); }
		col = mix(col, navy, 1.0 - smoothstep(0.007 - w, 0.007 + w, wing)); col = mix(col, vec3(1.0, 0.99, 0.95), 1.0 - smoothstep(-0.003 - w * 0.5, -0.003 + w * 0.5, wing));
		float h = abs(ring_d(q, vec2(0.0, 1.6), vec2(0.088, 0.03)));
		col = mix(col, navy, line(h, 0.017, w)); col = mix(col, gold, line(h, 0.010, w));
	} else if (what == 1) {   // flames up from the tail, two horns over them
		col = mix(vec3(0.10, 0.09, 0.11), vec3(0.17, 0.11, 0.13), smoothstep(0.2, 1.6, q.y));
		float x = q.x;
		float f1 = 0.62 + 0.30 * pow(abs(sin(x * 15.0 + 0.6)), 0.7) * (0.8 + 0.5 * sin(x * 7.0 + 1.0)) - 0.9 * x * x;
		float f2 = 0.44 + 0.26 * pow(abs(sin(x * 17.0 + 2.1)), 0.7) * (0.8 + 0.4 * sin(x * 9.0 + 4.0)) - 0.9 * x * x;
		float f3 = 0.24 + 0.22 * pow(abs(sin(x * 19.0 + 0.2)), 0.7) - 0.9 * x * x;
		col = mix(vec3(0.78, 0.12, 0.07), col, smoothstep(-w, w, q.y - f1)); col = mix(vec3(0.96, 0.45, 0.10), col, smoothstep(-w, w, q.y - f2)); col = mix(vec3(1.0, 0.80, 0.30), col, smoothstep(-w, w, q.y - f3));
		vec2 h = vec2(m.x, q.y - 1.12);   // (a horn: a round less another round)
		float horn = max(length(h - vec2(0.045, 0.075)) - 0.095, -(length(h - vec2(0.012, 0.115)) - 0.098));
		horn = max(horn, 0.035 - m.x);
		col = mix(col, vec3(1.0, 0.80, 0.30), 1.0 - smoothstep(0.007 - w, 0.007 + w, horn)); col = mix(col, vec3(0.85, 0.13, 0.08), 1.0 - smoothstep(-w, w, horn));
		col = mix(col, vec3(0.96, 0.45, 0.10), line(m.x, 0.004, w) * step(1.27, q.y));
	} else {                  // rolling waves, a sun with a halo on
		col = mix(vec3(0.99, 0.86, 0.55), vec3(0.98, 0.60, 0.36), smoothstep(1.0, 1.9, q.y));
		col = mix(col, vec3(0.92, 0.28, 0.13), 1.0 - smoothstep(-w, w, length(q - vec2(0.0, 1.30)) - 0.115));
		col = mix(col, white, line(abs(ring_d(q, vec2(0.0, 1.475), vec2(0.075, 0.024))), 0.010, w));
		for (int i = 0; i < 5; i++) {
			float f = float(i);
			float top = 1.12 - f * 0.2 + 0.05 * (abs(sin(q.x * (13.0 - f) + f * 1.9)) * 1.3 - 0.4);
			vec3 c = mix(vec3(0.30, 0.83, 0.80), vec3(0.03, 0.30, 0.44), f / 4.0);
			col = mix(c, col, smoothstep(-w, w, q.y - top)); col = mix(col, white, line(q.y - top + 0.012, 0.007, w));
		}
	}
	return col;
}
void fragment() {
	float a = COLOR.a;
	vec3 base = COLOR.rgb;
	vec3 col = base; vec3 glow = vec3(0.0);
	float rough = 0.8; float spec = 0.4; float metal = 0.0;
	float pw = length(fwidth(lp)) * 0.7 + 1e-6;
	bool near = pw < 0.0045;
	vec3 px = dFdx(VERTEX); vec3 py = dFdy(VERTEX); vec2 qx = dFdx(UV); vec2 qy = dFdy(UV);   // (outside every if: in one, the pixels at its edge get rubbish)
	if (sub == PAINT || sub == WOOD || sub == VARNISH) {
		vec2 gr = grain(UV, seed, pw);
		float ck = cracks(UV, seed * 91.0, pw);
		vec2 g = vec2(0.0);
		if (near) {
			float e = max(pw * 0.7, 0.0004);
			float h0 = gr.y - ck * 0.002;
			g = vec2((relief(UV + vec2(e * 4.0, 0.0), seed, pw) - h0) / (e * 4.0), (relief(UV + vec2(0.0, e), seed, pw) - h0) / e);
		}
		float big = fb(lp * 2.7 + seed * 9.0);
		if (sub == PAINT) {
			float n = n3(vec3(UV * vec2(7.0, 30.0), seed * 19.0)) * 0.68 + mix(0.5, n3(vec3(UV * vec2(38.0, 150.0), seed * 7.0)), seen(150.0, pw)) * 0.32;
			float limit = mix(0.44, 0.80, a);
			float chip = smoothstep(limit, limit + 0.025, n);
			float rim = smoothstep(limit - 0.035, limit, n) * (1.0 - chip);
			vec3 wood = vec3(0.60, 0.51, 0.41) * (0.62 + 0.62 * gr.x);
			col = base * (0.93 + 0.11 * gr.x) * (0.90 + 0.18 * big);
			col = mix(col, vec3(dot(col, vec3(0.3, 0.5, 0.2))) + 0.05, 0.13 * big);          // the sun has had some of it
			col = mix(col * (1.0 - 0.22 * rim), wood, chip);
			col *= 1.0 - 0.36 * ck;
			rough = mix(0.5 + 0.2 * big, 0.92, chip);
			g *= mix(0.45, 1.0, chip);
		} else if (sub == WOOD) {
			col = base * (0.66 + 0.60 * gr.x) * (0.86 + 0.26 * big);
			col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(1.05, 1.02, 0.97), 0.10 + 0.24 * big);   // silvered
			col = mix(col, col * 1.18 + 0.03, 1.0 - a);
			col *= 1.0 - 0.66 * ck;
			rough = 0.9; spec = 0.25;
		} else {
			col = base * (0.55 + 0.80 * gr.x) * (0.88 + 0.22 * big);
			col = mix(col, col * 1.25, 1.0 - a);
			col *= 1.0 - 0.4 * ck;
			rough = 0.24 + 0.12 * big; spec = 0.6;
			g *= 0.25;
		}
		if (near) { NORMAL = lean(NORMAL, px, py, qx, qy, clamp(g, vec2(-1.2), vec2(1.2)) * (1.0 - smoothstep(0.0025, 0.0045, pw))); }
	} else if (sub == END) {
		vec2 p = UV + vec2(0.021 * (h3(vec3(seed, 1.0, 2.0)) - 0.5), 0.05 * h3(vec3(seed, 5.0, 2.0)));
		float r = length(p) + 0.004 * n3(vec3(UV * 40.0, seed * 9.0));
		float ring = 0.5 + 0.5 * sin(r * 1250.0);
		float ray = n3(vec3(atan(p.y, p.x) * 9.0, 1.0, seed * 30.0));
		col = base * mix(0.86, 0.72 + 0.34 * ring, seen(200.0, pw)) * (0.78 + 0.3 * fb(lp * 9.0));
		col *= 1.0 - 0.5 * smoothstep(0.74, 0.86, ray) * smoothstep(0.004, 0.03, r) * seen(150.0, pw);
		rough = 0.95; spec = 0.2;
	} else if (sub == ROPE) {
		float rad = max(a * 0.1, 0.002);
		float turn = UV.y / (rad * 5.4) - UV.x;
		float s = fract(turn * 3.0) * 2.0 - 1.0;
		float see = seen(3.0 / (rad * 5.4), pw);
		float fib = n3(vec3(turn * 26.0 + s, UV.y * 90.0, seed * 5.0));
		col = base * mix(0.80, 0.52 + 0.5 * sqrt(max(1.0 - s * s, 0.0)), see) * (0.84 + 0.3 * mix(0.5, fib, seen(600.0, pw)));
		col *= 0.88 + 0.24 * fb(lp * 7.0);
		rough = 0.95; spec = 0.2;
	} else if (sub == METAL) {
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float pat = smoothstep(0.52, 0.78, fb(lp * 23.0 + seed * 5.0) + 0.2 * (1.0 - a));
		col = base * mix(0.74, 1.2, room(rv));
		col = mix(col, base * vec3(0.60, 0.50, 0.42), pat * 0.5);
		glow = base * vec3(0.30, 0.24, 0.14) * (1.0 - pat);                               // (warm in the shade too, where only the blue sky lights it)
		metal = 0.25 * (1.0 - pat); rough = mix(0.27, 0.7, pat); spec = 0.6;
	} else if (sub == GLOSS) {
		col = base * (0.94 + 0.1 * fb(lp * 6.0 + seed));
		float scuff = smoothstep(0.70, 0.76, n3(lp * 46.0 + seed * 3.0) * 0.6 + n3(lp * 13.0) * 0.4) * seen(46.0, pw);
		col = mix(col, col * 0.72 + 0.12, scuff * 0.7);
		rough = mix(0.28, 0.8, scuff); spec = 0.5;
	} else if (sub == ROUGH) {
		vec3 p = lp * 31.0 + seed * 7.0;
		float n = fb(p);
		col = base * (0.60 + 0.72 * n) * (0.9 + 0.2 * n3(lp * 140.0));
		if (near) {
			vec3 s = vec3(fb(p + vec3(0.12, 0.0, 0.0)), fb(p + vec3(0.0, 0.12, 0.0)), fb(p + vec3(0.0, 0.0, 0.12))) - n;
			NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * s, 0.0)).xyz * 3.2);
		}
		rough = 0.95; spec = 0.25;
	} else if (sub == CHAR) {
		// scales the fire left, longer along the grain, with embers still breathing between some of them
		vec2 q = UV * vec2(17.0, 34.0) + 0.35 * vec2(n3(vec3(UV * 21.0, seed)), n3(vec3(UV * 23.0, seed + 5.0))) + seed * 13.0;
		vec2 id = floor(q); float d1 = 9.0; float d2 = 9.0; float who = 0.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 c = id + vec2(float(i), float(j));
				vec2 o = c + 0.5 + 0.38 * (vec2(h3(vec3(c, 1.0)), h3(vec3(c, 2.0))) * 2.0 - 1.0);
				float d = length(q - o);
				if (d < d1) { d2 = d1; d1 = d; who = h3(vec3(c, 3.0)); } else if (d < d2) { d2 = d; }
			}
		}
		float see = seen(34.0, pw);
		float gap = (1.0 - smoothstep(0.03, 0.15, d2 - d1)) * see;
		vec2 gr = grain(UV, seed, pw);
		col = base * (0.55 + 0.6 * gr.x + 0.35 * who * see);
		col = mix(col, vec3(0.46, 0.43, 0.41), smoothstep(0.62, 0.8, fb(lp * 11.0 + seed)) * 0.42 * (1.0 - gap));   // ash
		col *= 1.0 - 0.75 * gap;
		float hot = smoothstep(0.50, 0.66, fb(lp * 3.6 + 4.0)) * (0.72 + 0.28 * sin(TIME * 0.9 + lp.z * 3.0 + lp.x * 2.0));
		glow = vec3(1.0, 0.36, 0.07) * hot * a * mix(0.10, gap, see);
		rough = 0.88; spec = 0.3;
	} else if (sub == GLOW) {
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		col = base * mix(0.7, 1.15, room(rv));
		glow = base * a * 0.62;
		metal = 0.25; rough = 0.3; spec = 0.6;
	} else {                                            // a surfboard
		vec2 fwq = fwidth(UV);
		float sw = max(fwq.x, fwq.y) * 0.7 + 0.0006;
		col = mix(base, board_art(UV, int(seed + 0.5), sw), a);
		col = mix(col, vec3(0.62, 0.44, 0.27), line(UV.x, 0.0035, sw) * 0.8);                                         // its stringer
		col *= 0.95 + 0.08 * fb(lp * 5.0);
		float wax = smoothstep(0.52, 0.72, fb(vec3(UV * vec2(38.0, 30.0), 2.0))) * smoothstep(0.42, 0.6, UV.y) * (1.0 - smoothstep(1.05, 1.25, UV.y)) * (1.0 - smoothstep(0.1, 0.19, abs(UV.x)));
		col = mix(col, col * 0.86 + 0.11, wax * 0.5);
		rough = mix(0.16, 0.62, wax); spec = 0.55;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(max(glow, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
"""

# Canvas: woven, sewn with a double seam at its sides and hem, both sides drawn. The sun comes through it, in its own color; doubled cloth lets less through.
const CLOTH := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 lp;
varying vec3 through;
NOISE
void vertex() {
	lp = VERTEX;
	float t = TIME * 3.1;
	VERTEX += NORMAL * COLOR.a * (0.055 * sin(t - UV.x * 13.0 + UV.y * 3.0) + 0.02 * sin(t * 1.7 - UV.x * 23.0));
}
float seen(float f, float w) { return 1.0 - smoothstep(0.25, 0.9, f * w); }
float stitch(float d, float along, float pw) {   // a row of stitches, d metres off its line
	float dash = smoothstep(0.18, 0.28, abs(fract(along * 105.0) - 0.5));
	return (1.0 - smoothstep(0.0010, 0.0010 + pw, abs(d))) * mix(0.5, dash, seen(105.0, pw)) * seen(130.0, pw);
}
void fragment() {
	float pw = length(fwidth(lp)) * 0.7 + 1e-6;
	vec3 col = COLOR.rgb;
	vec2 th = UV * 620.0;
	float weave = mix(0.5, 0.5 + 0.25 * (sin(th.x) * sign(sin(th.y * 0.5)) + sin(th.y)), seen(110.0, pw));
	float slub = n3(vec3(UV.x * 260.0, UV.y * 14.0, 1.0)) * 0.5 + n3(vec3(UV.x * 14.0, UV.y * 260.0, 4.0)) * 0.5;
	float side = UV2.x; float hem = UV2.y;
	float twice = max(1.0 - smoothstep(0.019, 0.019 + pw, side), 1.0 - smoothstep(0.022, 0.022 + pw, hem));
	float st = max(max(stitch(side - 0.0055, UV.y, pw), stitch(side - 0.0155, UV.y, pw)), max(stitch(hem - 0.007, UV.x, pw), stitch(hem - 0.018, UV.x, pw)));
	col *= 0.90 + 0.12 * weave + 0.10 * (mix(0.5, slub, seen(200.0, pw)) - 0.5);
	col *= 0.93 + 0.12 * fb(lp * 2.1);                                              // bleached in clouds
	col = mix(col, vec3(dot(col, vec3(0.33))) + 0.06, 0.08 + 0.06 * n3(lp * 3.0));
	float fold = (smoothstep(0.019, 0.021, side) - smoothstep(0.021, 0.0222 + pw * 1.5, side)) + (smoothstep(0.022, 0.024, hem) - smoothstep(0.024, 0.0252 + pw * 1.5, hem));
	col *= 1.0 - 0.25 * clamp(fold, 0.0, 1.0);
	col = mix(col, min(col * 0.62 + vec3(0.22, 0.20, 0.17), vec3(1.0)), st);
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	through = mix(vec3(0.62), ALBEDO * 1.25 + 0.06, 0.62) * mix(1.0, 0.62, twice);
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	// (the canvas is in its own shadow from below: half of the light that comes through does not ask the shadow map)
	float at = LIGHT_IS_DIRECTIONAL ? mix(0.55, 1.0, ATTENUATION) : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (max(nl, 0.0) * ATTENUATION + max(-nl, 0.0) * at * through);
}
"""
