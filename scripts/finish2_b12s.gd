extends RefCounted
# Finish batch 12, second half (Dec 24): the backs and bare sides of the shops (corner shop, bakery, classroom, computer
# shop, pawn shop, forge, laundromat, halo cafe). One set of back-of-house parts, another choice and layout on each shop.
# hollow_buildings.gd make() hangs them (hang()) as meshes of their own: outside only, looks only, nothing to stand on or
# hide in. Several of these shops have almost no triangles left, so most of a part is drawn by BACKS on one flat piece:
# a window's sashes, glass and what is behind it, a grille's slats, a shutter's ribs.
#
# A place on a wall is (u, y, d): u to the right as you look at the wall from outside, its middle 0; y up; d out of it.
# So on the back u = -x, on the left wall u = z, on the right wall u = -z.

const K = preload("res://scripts/house_kit.gd")
const CREAM := Color(0.93, 0.91, 0.85)
const ZINC := Color(0.56, 0.58, 0.59)
const IRON := Color(0.13, 0.125, 0.125)
const GILT := Color(0.82, 0.64, 0.27)
const PALE := Color(0.84, 0.82, 0.77)

# the kinds BACKS draws (CUSTOM0.x)
enum { PLAIN = 0, STONE = 1, WIN = 2, LOUVRE = 3, FAN = 4, BOX = 5, METER = 6, AIR = 7, BRICKED = 8, SHUTTER = 9, BOARDS = 10,
		ARCH = 12, LAMP = 14, OCULUS = 15, WINSTONE = 18, ENAMEL = 19, COURSED = 20, SHEET = 21 }
# ...and what is behind a window's glass (CUSTOM0.w; 10 more: iron bars before it; 100 more: its paint kept up)
enum { BLIND = 0, LACE = 1, FROST = 2, EMBERS = 3, INSIDE_SHUTTERS = 4, CURTAIN = 5, KEPT = 100 }
# the kinds WEAR lays over a wall
enum { RUN = 0, BLOOM = 1, PATCH = 2, SPLASH = 3, MOSS = 4 }

const NOISE := """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fb(vec2 p) { return vn(p) * 0.55 + vn(p * 2.3 + 7.0) * 0.3 + vn(p * 5.1 + 19.0) * 0.15; }
float bx(vec2 p, vec2 c, vec2 h) { vec2 d = abs(p - c) - h; return max(d.x, d.y); }
"""

# UV: metres from the piece's lower left corner; UV2: its size; COLOR: its paint as seen; CUSTOM0: kind, seed, two numbers
# that mean something else for each kind.
const BACKS := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying vec3 ln;
varying flat vec4 what;
varying flat vec3 ro;   // (the camera, in the building's own space)
""" + NOISE + """
void vertex() { lp = VERTEX; ln = NORMAL; what = CUSTOM0; ro = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz; }
float cov(float d, float aa) { return 1.0 - smoothstep(-aa, aa, d); }
// bricks w by h with their joints: (tone of this one, 1 on its face)
vec2 brk(vec2 q, vec2 s, float aa) {
	vec2 b = q / s; float row = floor(b.y); b.x += 0.5 * mod(row, 2.0);
	vec2 f = fract(b);
	float d = min(min(f.x, 1.0 - f.x) * s.x, min(f.y, 1.0 - f.y) * s.y) + (vn(q * 40.0) - 0.5) * 0.004;
	return vec2(h21(vec2(floor(b.x), row) + 3.7), mix(smoothstep(0.005 - aa, 0.005 + aa, d), 0.8, smoothstep(0.02, 0.06, aa)));
}
void fragment() {
	vec3 col = COLOR.rgb;
	float kind = floor(what.x + 0.5);
	float sd = what.y;
	float pa = what.z;
	float pb = what.w;
	vec2 q = UV;
	vec2 sz = UV2;
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float aa = max(px * 0.75, 0.0007);
	float rough = 0.7;
	float metal = 0.0;
	float spec = 0.35;
	float hh = 0.0;
	vec3 glow = vec3(0.0);
	vec3 n0 = normalize(ln);
	vec3 rt = abs(n0.y) > 0.7 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n0));
	vec2 w = abs(n0.y) > 0.7 ? lp.xz : vec2(dot(lp, rt), lp.y);   // the place on the wall
	float near = 1.0 - smoothstep(0.004, 0.016, px);
	float grain = mix(0.5, vn(w * 170.0) * 0.6 + vn(w * 60.0) * 0.4, near);
	float big = fb(w * 1.7 + sd * 5.0);
	if (kind == 18.0) {                                             // a window in a dressed stone surround, all on one piece
		float e = min(min(q.x, sz.x - q.x), min(q.y, sz.y - q.y));
		float bd = 0.17;
		if (e < bd) {
			col = vec3(pa) * vec3(1.0, 0.985, 0.955) * (0.9 + 0.12 * big) * (0.95 + 0.1 * grain);
			float mould = smoothstep(0.045, 0.055, e) * (1.0 - smoothstep(0.075, 0.085, e));
			col *= 1.0 - 0.28 * mould;                              // a sunk line round it
			col *= 1.0 - 0.4 * smoothstep(bd - 0.03, bd, e);        // rounded in to the frame
			col *= mix(0.62, 1.0, smoothstep(0.0, 0.012 + aa, e));
			float sill = step(q.y, bd) * step(0.02, q.y);
			col *= 1.0 + 0.06 * sill;
			vec2 jq = vec2(min(q.x, sz.x - q.x), q.y);
			float jn = min(abs(jq.x - bd * 1.9) + step(bd, min(q.y, sz.y - q.y)), abs(fract((q.y - bd) / 0.62) - 0.5) * 0.62 + step(bd, jq.x));
			col *= 1.0 - 0.35 * cov(jn - 0.003, aa) * near;
			hh = -mould * 0.004;
			rough = 0.75;
			kind = -1.0;
		} else {
			q -= bd; sz -= 2.0 * bd; kind = 2.0; pa = 1222.0; pb += 100.0;
		}
	}
	if (kind == 0.0) {                                              // paint or metal: pa rust, pb how much of a metal
		vec2 e2 = min(q, sz - q);
		float edge = 1.0 - smoothstep(0.0, 0.006 + aa, min(e2.x, e2.y));
		col *= (0.88 + 0.2 * big) * (0.96 + 0.08 * grain) * (1.0 + 0.16 * edge);
		float ru = smoothstep(0.6, 0.72, fb(w * 9.0 + sd) * 0.7 + fb(w * 34.0) * 0.3 + 0.12 * edge) * pa;
		col = mix(col, vec3(0.38, 0.17, 0.08) * (0.6 + 0.8 * grain), ru);
		metal = pb * (1.0 - ru);
		rough = mix(mix(0.62, 0.42, pb), 0.95, ru);
		hh = ru * 0.0012;
	} else if (kind == 1.0) {                                       // dressed stone: a sill, a lintel, a step
		vec2 e2 = min(q, sz - q);
		float e = min(e2.x, e2.y);
		float chip = smoothstep(0.6, 0.72, fb(w * 13.0 + sd)) * (1.0 - smoothstep(0.0, 0.03, e)) * (1.0 - pa);
		col *= (0.86 + 0.24 * big) * (0.9 + 0.18 * grain);
		col *= 0.93 + 0.07 * mix(1.0, smoothstep(0.2, 0.8, abs(fract((w.x + w.y) * 32.0) * 2.0 - 1.0)), near * 0.5);   // the chisel's marks
		col = mix(col, col * vec3(0.7, 0.71, 0.66), smoothstep(0.5, 0.8, fb(vec2(w.x * 6.0, w.y * 0.8) + sd)) * 0.45 * (1.0 - 0.75 * pa));
		col *= 1.0 - 0.3 * chip;
		hh = -chip * 0.004 + grain * 0.0006;
		rough = 0.88;
	} else if (kind == 2.0) {                                       // a window: pa sashes across, up, panes across, up
		float nx = floor(pa / 1000.0);
		float ny = floor(mod(pa, 1000.0) / 100.0);
		float cx = floor(mod(pa, 100.0) / 10.0);
		float cy = mod(pa, 10.0);
		float kept = step(99.5, pb);
		float bars = step(9.5, pb - kept * 100.0);
		float beh = pb - kept * 100.0 - bars * 10.0;
		float fw = 0.055;
		vec2 o = q - fw;
		vec2 os = sz - 2.0 * fw;
		float fr = min(min(o.x, os.x - o.x), min(o.y, os.y - o.y));  // how far inside the outer frame
		vec2 ss = os / vec2(nx, ny);
		vec2 si = clamp(floor(o / ss), vec2(0.0), vec2(nx, ny) - 1.0);
		vec2 so = o - si * ss;
		float st = 0.042;
		vec2 gs = ss - 2.0 * st;
		float dg = bx(so, ss * 0.5, gs * 0.5);
		vec2 cell = gs / vec2(cx, cy);
		vec2 g = (so - st) / cell;
		vec2 m = abs(g - floor(g + 0.5)) * cell;
		float mb = min(m.x, m.y);
		float bar = cov(mb - 0.0105, aa) * min(1.0, 0.016 / aa);
		float glass = cov(dg, aa) * step(0.0, fr) * (1.0 - bar);
		float inner = (ny > 1.5 && si.y < 0.5) ? 1.0 : 0.0;           // (the lower sash runs behind the upper one)
		vec3 paint = col * (0.9 + 0.14 * fb(w * vec2(14.0, 5.0) + sd)) * (0.97 + 0.06 * grain);
		paint = mix(paint, vec3(0.42, 0.36, 0.29), smoothstep(0.68, 0.76, fb(w * 31.0 + sd)) * 0.5 * near * (1.0 - kept));
		paint *= 1.0 - 0.55 * (1.0 - smoothstep(0.0, 0.005 + aa, abs(fr)));          // where the sashes sit in the frame
		paint *= 1.0 - 0.3 * step(0.0, fr) * (1.0 - smoothstep(0.0, 0.03, os.y - o.y));
		paint *= 1.0 - 0.34 * inner * (1.0 - smoothstep(0.0, 0.028, ss.y - so.y));
		paint *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.003 + aa, abs(so.x))) * step(1.5, nx) * step(0.5, si.x);
		float lip = smoothstep(-0.012, 0.0, dg) * (1.0 - glass);
		paint *= 1.0 - 0.2 * lip * step(so.y, ss.y * 0.5) + 0.05 * lip;
		// behind the glass, a hand's breadth back
		vec3 v = normalize(lp - ro);
		float away = clamp(-dot(v, n0), 0.22, 1.0);
		vec2 b = q + vec2(dot(v, rt), v.y) / away * (beh == 2.0 ? 0.0 : 0.085);
		vec3 room = mix(vec3(0.045, 0.05, 0.06), vec3(0.11, 0.095, 0.075), smoothstep(0.0, sz.y, b.y));
		vec3 in_ = room;
		if (beh < 0.5) {                                            // a roller blind, let down as far as somebody liked
			float hem = sz.y * (0.1 + 0.42 * fract(sd * 3.7 + si.x * 0.37));
			vec3 bl = vec3(0.78, 0.72, 0.6) * (0.9 + 0.1 * mix(0.5, vn(b * vec2(60.0, 300.0)), near)) * (0.82 + 0.18 * b.y / sz.y);
			bl *= 0.94 + 0.06 * smoothstep(-0.2, 0.4, sin(b.x * 7.0 + sd));
			float on = smoothstep(-0.003 - aa, 0.003 + aa, b.y - hem);
			in_ = mix(room, bl, on);
			in_ *= 1.0 - 0.35 * cov(abs(b.y - hem - 0.016) - 0.012, aa);
			vec2 rg = b - vec2(sz.x * 0.5, hem - 0.075);
			in_ = mix(in_, vec3(0.75, 0.7, 0.6), cov(abs(length(rg) - 0.017) - 0.004, aa) + cov(bx(b, vec2(sz.x * 0.5, hem - 0.03), vec2(0.002, 0.03)), aa));
		} else if (beh < 1.5) {                                     // a lace half curtain on a brass rod
			float top = sz.y * 0.56;
			float fold = 0.5 + 0.5 * sin(b.x * 46.0 + 1.6 * sin(b.x * 11.0 + sd));
			vec2 lc = fract(vec2(b.x * 17.0, b.y * 17.0)) - 0.5;
			float hole = mix(0.35, smoothstep(0.2, 0.28, abs(length(lc) - 0.26) + 0.1), near);
			float scal = b.y - 0.1 - 0.018 * abs(sin(b.x * 28.0));
			float on = cov(b.y - top, aa) * smoothstep(0.0, 0.004 + aa, scal);
			in_ = mix(room * 1.5, vec3(0.9, 0.88, 0.83) * (0.72 + 0.28 * fold), on * (0.72 + 0.28 * (1.0 - hole)));
			in_ = mix(in_, vec3(0.6, 0.45, 0.2), cov(abs(b.y - top - 0.01) - 0.008, aa));
			float up = smoothstep(top + 0.02, sz.y, b.y);
			in_ += vec3(0.3, 0.2, 0.1) * up * 0.35 * smoothstep(0.7, 0.1, length((b - vec2(sz.x * 0.6, sz.y * 0.86)) * vec2(2.0, 3.0)));
		} else if (beh < 2.5) {                                     // frosted
			float pebble = mix(0.5, vn(q * 130.0), near);
			in_ = vec3(0.56, 0.63, 0.65) * (0.8 + 0.3 * fb(q * 2.2 + sd)) * (0.9 + 0.2 * pebble);
			in_ *= 0.84 + 0.2 * smoothstep(0.0, sz.y, q.y);
			hh += pebble * 0.0006 * glass;
		} else if (beh < 3.5) {                                     // fire somewhere inside
			float lick = fb(vec2(b.x * 5.0 + sd, b.y * 2.2));
			float f = pow(clamp(1.0 - b.y / sz.y * 0.85, 0.0, 1.0), 1.6) * (0.45 + 0.75 * lick);
			in_ = mix(vec3(0.05, 0.012, 0.006), vec3(0.95, 0.33, 0.07), f);
			glow = in_ * glass * 0.55 * f;
		} else if (beh < 4.5) {                                     // shutters closed inside
			float pn = fract(b.x / 0.115);
			in_ = vec3(0.36, 0.27, 0.18) * (0.75 + 0.35 * vn(vec2(b.x * 90.0, b.y * 5.0))) * (0.45 + 0.55 * smoothstep(0.0, 0.05, min(pn, 1.0 - pn)));
			in_ *= 0.8;
		} else {                                                    // curtains drawn
			float ph = b.x * 38.0 + 2.2 * sin(b.x * 9.0 + sd * 6.0) + 0.4 * sin(b.y * 3.0);
			float fold = 0.5 + 0.5 * sin(ph);
			float hue = fract(sd * 1.9);
			vec3 cl = hue < 0.25 ? vec3(0.42, 0.13, 0.12) : (hue < 0.5 ? vec3(0.2, 0.31, 0.26) : (hue < 0.75 ? vec3(0.6, 0.52, 0.37) : vec3(0.36, 0.5, 0.66)));
			in_ = cl * (0.42 + 0.75 * fold);
			in_ = mix(in_, room, cov(abs(b.x - sz.x * 0.5) - 0.012 - 0.02 * vn(vec2(b.y * 2.0, sd)), aa * 2.0));
		}
		float sh = smoothstep(0.0, 0.11, (os.y - o.y) - st * 0.5);
		in_ *= mix(0.42, 1.0, sh) * mix(0.6, 1.0, smoothstep(0.0, 0.035, min(so.x, ss.x - so.x) - st));
		float fres = pow(1.0 - away, 3.0);
		in_ = mix(in_, vec3(0.5, 0.57, 0.66), 0.07 + 0.4 * fres);
		in_ += 0.045 * smoothstep(0.42, 0.5, fract((q.x * 0.7 + q.y) * 0.55 + sd)) * (1.0 - smoothstep(0.62, 0.7, fract((q.x * 0.7 + q.y) * 0.55 + sd)));
		in_ = mix(in_, vec3(0.3, 0.28, 0.24), 0.3 * (1.0 - smoothstep(0.0, 0.05, mb)) * smoothstep(0.35, 0.7, fb(q * 14.0 + sd)));
		col = mix(paint, in_, glass);
		rough = mix(0.5, beh == 2.0 ? 0.35 : 0.08, glass);
		spec = mix(0.35, 0.6, glass);
		hh += (fr < 0.0 ? 0.0 : -0.007 - 0.005 * inner) * (1.0 - glass) - glass * 0.012 + 0.002 * bar;
		if (bars > 0.5) {                                           // iron bars let into the frame, their shadow on what is behind
			float n = max(floor(sz.x / 0.13 + 0.5), 2.0);
			vec2 p = q + vec2(0.02, 0.03);
			float s1 = min(abs(fract(p.x / sz.x * n) - 0.5) * sz.x / n, min(abs(p.y - sz.y * 0.22), abs(p.y - sz.y * 0.78)));
			col *= 1.0 - 0.45 * cov(s1 - 0.01, max(aa, 0.006));
			glow *= 1.0 - 0.5 * cov(s1 - 0.01, max(aa, 0.006));
			float dv = abs(fract(q.x / sz.x * n) - 0.5) * sz.x / n;
			float dh = min(abs(q.y - sz.y * 0.22), abs(q.y - sz.y * 0.78));
			float on = max(cov(dv - 0.0095, aa), cov(dh - 0.014, aa)) * min(1.0, 0.014 / aa);
			vec3 ir = vec3(0.1, 0.095, 0.095) * (0.8 + 0.5 * vn(w * 60.0)) + 0.13 * cov(abs(dv - 0.003) - 0.002, aa) * near;
			ir = mix(ir, vec3(0.3, 0.13, 0.06), smoothstep(0.55, 0.75, fb(w * 17.0)) * 0.7);
			col = mix(col, ir, on);
			glow *= 1.0 - on;
			rough = mix(rough, 0.6, on);
			hh = mix(hh, 0.006, on);
		}
	} else if (kind == 3.0) {                                       // louvres: pa slats a metre
		float e = min(min(q.x, sz.x - q.x), min(q.y, sz.y - q.y));
		float in_ = smoothstep(0.03 - aa, 0.03 + aa, e);
		float t = fract((q.y - 0.03) * pa);
		float far = smoothstep(0.25, 0.8, px * pa);
		float slat = mix(1.12 - 0.4 * t, 0.62, far);
		float gap = mix(smoothstep(0.62, 0.7, t), 0.25, far);
		vec3 c = col * (0.88 + 0.16 * big) * (0.95 + 0.1 * grain);
		vec3 s = mix(c * slat, vec3(0.03), gap * 0.92);
		s *= mix(0.5, 1.0, smoothstep(0.0, 0.05, sz.y - q.y - 0.03)) * mix(0.65, 1.0, smoothstep(0.0, 0.02, min(q.x, sz.x - q.x) - 0.03));
		col = mix(c * mix(1.12, 1.0, smoothstep(0.0, 0.006, e)), s, in_);
		vec2 sc = abs(abs(q - sz * 0.5) - (sz * 0.5 - 0.015));
		col *= 1.0 - 0.6 * cov(length(sc) - 0.005, aa);
		float ru = smoothstep(0.62, 0.74, fb(w * 11.0 + sd)) * pb;
		col = mix(col, vec3(0.36, 0.16, 0.08) * (0.6 + 0.8 * grain), ru * (1.0 - gap * in_));
		metal = 0.35 * (1.0 - gap * in_) * (1.0 - ru);
		rough = mix(0.5, 0.92, ru);
		hh = in_ * (-0.004 - 0.009 * t) * (1.0 - far);
	} else if (kind == 4.0) {                                       // an extractor: a plate, a round mouth, blades behind a wire guard
		vec2 c = q - sz * 0.5;
		float r = length(c);
		float rr = min(sz.x, sz.y) * 0.42;
		float an = atan(c.y, c.x);
		vec3 pl = col * (0.88 + 0.16 * big) * (0.95 + 0.1 * grain);
		vec2 sc = abs(abs(c) - (sz * 0.5 - 0.035));
		pl *= 1.0 - 0.6 * cov(length(sc) - 0.007, aa);
		float ring = cov(abs(r - rr) - 0.016, aa);
		float mouth = cov(r - rr, aa);
		float bl = fract((an + r * 2.2 / rr + sd) / 6.28318 * 5.0);
		vec3 deep = vec3(0.025) + vec3(0.3, 0.31, 0.32) * smoothstep(0.12, 0.2, bl) * (1.0 - smoothstep(0.62, 0.72, bl)) * (0.6 + 0.8 * bl);
		deep = mix(deep, vec3(0.2), cov(r - rr * 0.2, aa));
		deep *= mix(0.35, 1.0, smoothstep(0.0, rr * 0.5, rr - r + c.y * -0.5));
		float wire = cov(abs(fract(r / 0.046) - 0.5) * 0.046 - 0.0022, aa);
		wire = max(wire, cov(abs(sin(an * 2.0)) * r * 0.5 - 0.003, aa));
		wire *= min(1.0, 0.004 / aa) * step(r, rr);
		deep = mix(deep, col * 0.95, wire);
		col = mix(pl, deep, mouth);
		col = mix(col, pl * 1.15, ring);
		// what an extractor leaves on its own plate
		col = mix(col, vec3(0.16, 0.12, 0.08), pb * smoothstep(0.1, 0.9, fb(vec2(c.x * 16.0, c.y * 3.0))) * smoothstep(0.02, -rr, c.y) * smoothstep(rr * 0.9, rr * 1.05, r) * 0.7);
		metal = 0.35 * (1.0 - mouth);
		rough = 0.5;
		hh = ring * 0.012 - mouth * 0.01 * (1.0 - ring) + wire * 0.008;
	} else if (kind == 5.0) {                                       // a meter's cupboard, a control box: one door, hinges, a lock
		float e = min(min(q.x, sz.x - q.x), min(q.y, sz.y - q.y));
		vec3 c = col * (0.86 + 0.18 * big) * (0.96 + 0.08 * grain);
		c *= 1.0 - 0.6 * cov(abs(e - 0.022) - 0.0018, aa);
		c *= 1.0 + 0.12 * (1.0 - smoothstep(0.0, 0.004 + aa, e));
		float hv = cov(bx(vec2(q.x, abs(q.y - sz.y * 0.5)), vec2(0.022, sz.y * 0.32), vec2(0.007, 0.028)), aa);
		c = mix(c, col * 0.55, hv);
		vec2 vq = q - vec2(sz.x * 0.5, sz.y - 0.085);
		float vent = cov(bx(vec2(vq.x, abs(fract(vq.y / 0.022) - 0.5) * 0.022), vec2(0.0), vec2(sz.x * 0.24, 0.0045)), aa) * step(abs(vq.y), 0.034);
		c = mix(c, vec3(0.03), vent * 0.9);
		vec2 lk = q - vec2(sz.x - 0.055, sz.y * 0.48);
		c = mix(c, vec3(0.5, 0.5, 0.49), cov(length(lk) - 0.013, aa));
		c = mix(c, vec3(0.03), cov(bx(lk, vec2(0.0), vec2(0.002, 0.007)), aa));
		float ru = smoothstep(0.62, 0.74, fb(w * 10.0 + sd) * 0.75 + fb(w * 33.0) * 0.25 + 0.14 * (1.0 - smoothstep(0.0, 0.07, q.y))) * pa;
		col = mix(c, vec3(0.38, 0.17, 0.08) * (0.6 + 0.8 * grain), ru);
		metal = 0.25 * (1.0 - ru);
		rough = mix(0.5, 0.93, ru);
		hh = hv * 0.004 - vent * 0.003;
	} else if (kind == 6.0) {                                       // an electric meter: a round glass on its box
		float e = min(min(q.x, sz.x - q.x), min(q.y, sz.y - q.y));
		vec3 c = col * (0.88 + 0.16 * big) * (0.96 + 0.08 * grain) * (1.0 + 0.12 * (1.0 - smoothstep(0.0, 0.004 + aa, e)));
		c *= 1.0 - 0.5 * cov(abs(q.y - sz.y * 0.27) - 0.0015, aa);
		c *= 1.0 - 0.6 * cov(length(q - vec2(sz.x * 0.5, sz.y * 0.13)) - 0.007, aa);
		vec2 g = q - vec2(sz.x * 0.5, sz.y * 0.62);
		float r = length(g);
		float R = sz.x * 0.36;
		float on = cov(r - R, aa);
		vec3 f = vec3(0.82, 0.82, 0.78) * (1.0 - 0.35 * smoothstep(0.55, 1.0, r / R));
		f = mix(f, vec3(0.05), cov(bx(g, vec2(0.0, R * 0.2), vec2(R * 0.5, R * 0.15)), aa));
		f = mix(f, vec3(0.35), cov(bx(g, vec2(0.0, -R * 0.28), vec2(R * 0.42, R * 0.05)), aa));
		f = mix(f, vec3(0.6, 0.12, 0.08), cov(bx(g, vec2(R * 0.12, -R * 0.28), vec2(R * 0.06, R * 0.05)), aa));
		f += 0.35 * smoothstep(0.5, 0.0, length((g - vec2(-R * 0.4, R * 0.5)) / R / vec2(0.5, 0.28)));
		c = mix(c, f, on);
		c = mix(c, vec3(0.62, 0.63, 0.64), cov(abs(r - R) - 0.007, aa));
		col = c;
		metal = 0.3 * (1.0 - on);
		rough = mix(0.5, 0.1, on);
		spec = mix(0.35, 0.65, on);
		hh = on * 0.02 * sqrt(max(1.0 - r * r / (R * R), 0.0));
	} else if (kind == 7.0) {                                       // an air brick, three rows of slots
		vec2 c = vec2(fract(q.x / sz.x * 5.0) - 0.5, fract(q.y / sz.y * 3.0) - 0.5) * sz / vec2(5.0, 3.0);
		float e = min(min(q.x, sz.x - q.x), min(q.y, sz.y - q.y));
		float hole = cov(bx(c, vec2(0.0), sz / vec2(5.0, 3.0) * vec2(0.3, 0.32)), aa);
		col *= (0.85 + 0.25 * grain) * mix(0.55, 1.0, smoothstep(0.0, 0.008 + aa, e));
		col = mix(col, vec3(0.02), hole * 0.95);
		rough = 0.9;
		hh = -hole * 0.004;
	} else if (kind == 8.0) {                                       // an opening bricked up long ago, set back a little
		vec2 b = brk(q + sd, vec2(0.22, 0.075), aa);
		vec3 c = col * (0.72 + 0.5 * b.x) * (0.84 + 0.3 * grain);
		c = mix(c, c * vec3(1.15, 1.0, 0.85), step(0.7, fract(b.x * 7.0)) * 0.6);
		c = mix(vec3(0.52, 0.49, 0.44) * (0.7 + 0.4 * grain) * pa, c, b.y);
		float lime = smoothstep(0.55, 0.75, fb(q * vec2(5.0, 9.0) + sd));
		c = mix(c, vec3(0.62, 0.59, 0.53) * pa, lime * 0.35);
		c *= mix(0.4, 1.0, smoothstep(0.0, 0.07, sz.y - q.y)) * mix(0.55, 1.0, smoothstep(0.0, 0.035, min(q.x, sz.x - q.x)));
		col = c;
		rough = 0.92;
		hh = b.y * 0.005;
	} else if (kind == 9.0) {                                       // a steel roller shutter in its guides, its coil's box on top
		float gd = 0.055;
		float boxh = 0.2;
		vec3 c = col * (0.86 + 0.18 * big) * (0.95 + 0.1 * grain);
		float side = min(q.x, sz.x - q.x);
		if (q.y > sz.y - boxh) {
			float t = (q.y - sz.y + boxh) / boxh;
			c *= mix(0.72, 1.14, t) * (1.0 - 0.55 * cov(abs(q.y - sz.y + boxh) - 0.003, aa));
			hh = 0.02;
		} else if (side < gd) {
			c *= 0.86 * (1.0 - 0.45 * smoothstep(gd - 0.012, gd, side));
			c *= 1.0 - 0.5 * cov(length(vec2(side - 0.022, abs(fract(q.y / 0.5) - 0.5) * 0.5)) - 0.006, aa);
			hh = 0.012;
		} else {
			float t = fract(q.y / 0.078);
			float far = smoothstep(0.02, 0.05, px);
			float rib = sin(t * 3.14159);
			float dent = fb(q * vec2(2.3, 3.0) + sd);
			c *= mix(0.62 + 0.5 * smoothstep(0.0, 0.55, t) - 0.16 * smoothstep(0.7, 1.0, t), 0.92, far) * (0.9 + 0.2 * dent);
			c *= mix(0.45, 1.0, smoothstep(0.0, 0.16, sz.y - boxh - q.y)) * mix(0.7, 1.0, smoothstep(0.0, 0.04, side - gd));
			hh = rib * 0.012 * (1.0 - far) + dent * 0.008;
			if (q.y < 0.095) {                                      // the bottom bar, its two bolts and the pull
				c = col * 0.72 * (0.9 + 0.2 * grain) * mix(1.25, 1.0, smoothstep(0.08, 0.095, q.y) * -1.0 + 1.0);
				c = mix(c, vec3(0.55), cov(length(vec2(abs(q.x - sz.x * 0.5) - sz.x * 0.36, q.y - 0.05)) - 0.018, aa));
				c = mix(c, vec3(0.05), cov(bx(q, vec2(sz.x * 0.5, 0.05), vec2(0.09, 0.013)), aa));
				hh = 0.014;
			}
			float scr = smoothstep(0.75, 0.8, vn(vec2(q.x * 5.0 + q.y * 60.0, q.y * 2.0))) * near * 0.3;
			c = mix(c, vec3(0.7), scr * smoothstep(0.55, 0.75, fb(q * 3.0)));
		}
		float ru = smoothstep(0.6, 0.72, fb(w * 8.0 + sd) * 0.75 + fb(w * 30.0) * 0.25 + 0.16 * (1.0 - smoothstep(0.0, 0.35, q.y))) * pa;
		col = mix(c, vec3(0.38, 0.17, 0.08) * (0.6 + 0.8 * grain), ru);
		metal = 0.35 * (1.0 - ru);
		rough = mix(0.48, 0.93, ru);
	} else if (kind == 10.0) {                                      // a hatch or a pair of leaves in boards; pa boards, pb leaves (0: iron plate)
		float lv = max(pb, 1.0);
		float lw = sz.x / lv;
		float li = floor(q.x / lw);
		vec2 o = vec2(q.x - li * lw, q.y);
		if (li > 0.5) { o.x = lw - o.x; }                           // (each leaf hung on its own side)
		float bw = lw / max(pa / lv, 1.0);
		float bi = floor(o.x / bw);
		float bf = o.x - bi * bw;
		float gapd = min(bf, bw - bf);
		vec3 c;
		if (pb < 0.5) {
			c = col * (0.82 + 0.28 * big) * (0.92 + 0.16 * grain);
			vec2 rv = abs(fract(q / 0.11) - 0.5) * 0.11;
			float e = min(min(q.x, sz.x - q.x), min(q.y, sz.y - q.y));
			float stud = cov(length(rv) - 0.012, aa) * step(e, 0.09) * step(0.03, e);
			c *= 1.0 + 0.5 * stud * step(0.0, fract(q.y / 0.11) - 0.5) - 0.35 * stud * step(0.0, 0.5 - fract(q.y / 0.11));
			hh = stud * 0.006;
			metal = 0.3;
			rough = 0.6;
		} else {
			float ty = h21(vec2(bi, li + 5.0 + sd));
			float gr = vn(vec2(o.x * 120.0 + bi * 9.0, o.y * 4.0 + ty * 9.0)) * 0.6 + vn(vec2(o.x * 260.0, o.y * 9.0)) * 0.4;
			c = col * (0.8 + 0.3 * ty) * (0.78 + 0.4 * mix(0.5, gr, near));
			c *= mix(0.35, 1.0, smoothstep(0.0, 0.006 + aa, gapd));
			c = mix(c, vec3(0.45, 0.42, 0.37) * (0.7 + 0.5 * gr), smoothstep(0.58, 0.78, fb(w * vec2(7.0, 2.0) + sd)) * 0.5);
			hh = -0.004 * (1.0 - smoothstep(0.0, 0.007, gapd)) + gr * 0.0007;
			rough = 0.8;
		}
		// strap hinges, two a leaf, each with its bolts
		float sy = min(abs(o.y - sz.y * 0.2), abs(o.y - sz.y * 0.8));
		float taper = 0.026 - 0.012 * smoothstep(0.1, 0.72, o.x / lw);
		float strap = cov(max(sy - taper, o.x - lw * 0.76), aa);
		c *= 1.0 - 0.4 * cov(max(abs(sy - 0.008) - taper - 0.006, o.x - lw * 0.78), aa * 2.0) * (1.0 - strap);
		vec3 ir = vec3(0.11, 0.105, 0.105) * (0.85 + 0.5 * vn(w * 50.0));
		ir = mix(ir, vec3(0.32, 0.14, 0.07), smoothstep(0.55, 0.78, fb(w * 15.0 + sd)) * 0.7);
		float bolt = cov(length(vec2(abs(fract(o.x / lw * 4.0) - 0.5) * lw * 0.25, sy)) - 0.008, aa);
		ir = mix(ir, vec3(0.3), bolt * 0.7);
		c = mix(c, ir, strap);
		// a ring to pull it by
		vec2 rg = vec2(o.x - lw * (lv > 1.5 ? 0.86 : 0.88), o.y - sz.y * 0.5);
		float ring = max(cov(abs(length(rg + vec2(0.0, 0.03)) - 0.034) - 0.007, aa), cov(length(rg) - 0.016, aa));
		c = mix(c, ir * 1.3, ring);
		if (lv > 1.5) { c *= 1.0 - 0.6 * cov(abs(q.x - sz.x * 0.5) - 0.004, aa); }
		float e = min(min(q.x, sz.x - q.x), min(q.y, sz.y - q.y));
		col = c * mix(0.6, 1.0, smoothstep(0.0, 0.012, e));
		hh += (strap + ring) * 0.006;
	} else if (kind == 12.0) {                                      // bricks set on edge over an opening, fanned a little
		vec2 c = vec2(q.x - sz.x * 0.5, q.y);
		float fan = c.x / (1.0 + 0.45 * (c.y - sz.y * 0.5));
		float n = floor(sz.x / 0.082 + 0.5);
		float x = (fan / sz.x + 0.5) * n;
		float f = fract(x);
		float d = min(f, 1.0 - f) * sz.x / n;
		float face = smoothstep(0.004 - aa, 0.004 + aa, d);
		float t = h21(vec2(floor(x), sd + 2.0));
		col *= (0.72 + 0.5 * t) * (0.84 + 0.3 * grain);
		col = mix(vec3(0.5, 0.47, 0.42) * pa, col, mix(face, 0.85, smoothstep(0.02, 0.05, px)));
		float e = min(min(q.x, sz.x - q.x), min(q.y, sz.y - q.y));
		col *= mix(0.6, 1.0, smoothstep(0.0, 0.006 + aa, e));
		rough = 0.9;
		hh = face * 0.004;
	} else if (kind == 14.0) {                                      // a lamp over a door: ribbed glass behind a cast guard
		vec2 c = (q - sz * 0.5) / (sz * 0.5);
		float r = length(c);
		float e = fwidth(r);
		float gl = 1.0 - smoothstep(0.7 - e, 0.7 + e, r);
		vec3 lamp = vec3(1.0, 0.9, 0.7) * (0.8 + 0.25 * sin(r * 40.0) * near) * (1.0 - 0.35 * r);
		float guard = max(1.0 - smoothstep(0.07, 0.07 + e, abs(c.x)), 1.0 - smoothstep(0.05, 0.05 + e, abs(abs(c.y) - 0.3)));
		vec3 body = col * (0.85 + 0.2 * big) * (1.25 - 0.4 * r);
		col = mix(body, lamp, gl * (1.0 - guard));
		glow = lamp * gl * (1.0 - guard) * 0.4;
		rough = 0.45;
		hh = gl * 0.01 + guard * 0.01;
	} else if (kind == 15.0) {                                      // a round window: a stone ring, a frame, spokes; pb as a window's
		vec2 c = q - sz * 0.5;
		float R = sz.x * 0.5;
		float r = length(c);
		float an = atan(c.y, c.x);
		float ring = R * 0.76;
		vec3 stn = vec3(pa) * vec3(1.0, 0.985, 0.955) * (0.88 + 0.14 * big) * (0.94 + 0.12 * grain);
		float vs = abs(fract(an / 6.28318 * 12.0) - 0.5) / 12.0 * 6.28318 * r;
		stn *= 1.0 - 0.4 * cov(vs - 0.003, aa);
		stn *= 1.0 - 0.45 * smoothstep(ring + 0.03, ring, r);
		stn *= mix(0.6, 1.0, smoothstep(0.0, 0.014, R * 0.965 - r));
		vec3 pane = vec3(0.09, 0.12, 0.17) * (0.8 + 0.5 * smoothstep(-ring, ring, c.y));
		if (pb == 3.0) { float f = (0.35 + 0.8 * fb(c * 4.0 + sd)) * (1.0 - 0.6 * smoothstep(-ring, ring, c.y)); pane = mix(vec3(0.05, 0.012, 0.006), vec3(0.95, 0.33, 0.07), f); glow = pane * 0.5 * f; }
		if (pb == 2.0) { pane = vec3(0.56, 0.65, 0.72) * (0.8 + 0.3 * fb(c * 3.0 + sd)); }
		pane *= mix(0.4, 1.0, smoothstep(0.0, 0.1, ring - r - c.y * 0.12));
		float sp = abs(sin(an * 4.0)) * r / 4.0;
		float fr = max(max(cov(sp - 0.012, aa), cov(abs(r - ring + 0.02) - 0.02, aa)), max(cov(abs(r - ring * 0.45) - 0.011, aa), cov(r - 0.05, aa)));
		float inn = cov(r - ring, aa);
		col = mix(stn, mix(pane, col * (0.85 + 0.2 * big), fr), inn);
		glow *= inn * (1.0 - fr);
		rough = mix(0.85, mix(0.1, 0.5, fr), inn);
		spec = mix(0.35, 0.6, inn * (1.0 - fr));
		hh = inn * (fr * 0.008 - 0.014);
	}
	if (kind == 20.0) {                                             // walling: squared stones in courses pa high
		float row = floor(q.y / pa);
		float cw = pa * (1.5 + 0.9 * h21(vec2(row, sd + 1.0)));
		float x = q.x / cw + h21(vec2(row, sd + 4.0));
		vec2 f = vec2(fract(x) * cw, q.y - row * pa);
		float d = min(min(f.x, cw - f.x), min(f.y, pa - f.y)) + (vn(q * 22.0) - 0.5) * 0.014;
		float t = h21(vec2(floor(x), row * 3.0 + sd));
		float face = smoothstep(0.006 - aa, 0.012 + aa, d);
		vec3 c = col * (0.66 + 0.6 * t) * (0.76 + 0.45 * fb(q * 9.0 + t * 20.0)) * (0.86 + 0.28 * grain);
		c *= 1.0 + 0.22 * smoothstep(0.045, 0.012, d) * step(pa * 0.5, f.y) - 0.2 * smoothstep(0.045, 0.012, d) * step(f.y, pa * 0.5);
		col = mix(col * 0.42, c, face);
		rough = 0.9;
		hh = face * 0.007 + smoothstep(0.0, 0.05, d) * 0.006 + fb(q * 15.0) * 0.003;
	}
	if (kind == 21.0) {                                             // a sheet metal roof: standing seams pa apart, laps between the lengths
		float n = floor(q.x / pa);
		float t = h21(vec2(n, sd + 1.0));
		float x = (fract(q.x / pa) - 0.5) * pa;                     // (from the middle of the pan)
		float s = pa * 0.5 - abs(x);                                // (from the nearer seam)
		float side = sign(x);
		float lap = q.y / 3.1 + 0.37 + 0.02 * t;                    // (the lengths end in one line across the roof)
		float lf = fract(lap) * 3.1;
		float t2 = h21(vec2(n + 9.0, floor(lap) + sd));
		vec3 c = col * (0.95 + 0.1 * t2) * (0.8 + 0.4 * fb(vec2(q.x * 1.3, q.y * 0.5) + sd)) * (0.93 + 0.14 * smoothstep(-0.5, 0.5, x / pa)) * (0.95 + 0.1 * grain);
		c *= 0.94 + 0.12 * vn(vec2(q.x * 40.0, q.y * 1.3));         // (the rain's streaks, down the pan)
		c *= 1.0 - 0.35 * cov(abs(lf - 0.012) - 0.006, aa) * min(1.0, 0.01 / aa);
		c *= 1.0 + 0.12 * cov(abs(lf - 0.028) - 0.008, aa);
		vec2 rv = vec2(abs(fract(q.x / pa * 5.0) - 0.5) * pa / 5.0, lf - 0.05);
		c *= 1.0 - 0.45 * cov(length(rv) - 0.007, aa) * near;
		c *= 1.0 - 0.5 * smoothstep(0.085, 0.012, s) * step(0.0, side);   // the seam's shade on the pan behind it
		float ru = smoothstep(0.6, 0.8, fb(vec2(q.x * 5.0, q.y * 0.9) + sd) * 0.7 + 0.25 * vn(w * 45.0) + 0.1 * smoothstep(0.07, 0.0, s) + 0.18 * smoothstep(0.25, 0.0, lf)) * pb;
		c = mix(c, vec3(0.42, 0.2, 0.1) * (0.6 + 0.8 * grain), ru * 0.8);
		float seam = cov(s - 0.013, aa);
		c = mix(c, col * 1.5 * (0.9 + 0.2 * grain), seam * min(1.0, 0.018 / aa));
		col = c;
		metal = 0.45 * (1.0 - ru);
		rough = mix(0.44 + 0.12 * fb(q * 3.0), 0.92, ru);
		hh = seam * 0.02 + 0.004 * smoothstep(0.0, 0.02, lf) + 0.004 * fb(q * vec2(3.0, 1.5) + t * 7.0);
	}
	if (kind == 19.0) {                                             // an enamel plate with a silver line round it
		float e = min(min(q.x, sz.x - q.x), min(q.y, sz.y - q.y));
		col *= (0.9 + 0.2 * big) * mix(0.7, 1.0, smoothstep(0.0, 0.008 + aa, e));
		col = mix(col, vec3(0.8, 0.83, 0.88), cov(abs(e - 0.034) - 0.0055, aa) * min(1.0, 0.009 / aa));
		rough = 0.3;
		spec = 0.5;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(max(glow, vec3(0.0)), vec3(1.6));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
	SPECULAR = spec;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
	float gl_ = length(grad);
	grad *= min(1.0, abs(det) * 0.8 / max(gl_, 1e-12));
	NORMAL = normalize(abs(det) * NORMAL - grad * near);
}
"""

# What weather and use leave on a wall, laid over it. COLOR: its colour, alpha how strong. RUN: streaks down from a sill.
# BLOOM: soot over a flue. PATCH: plaster fallen off the bricks. SPLASH: dirt thrown up along the foot. MOSS: green in the damp.
const WEAR := """
shader_type spatial;
render_mode diffuse_burley, depth_draw_never, shadows_disabled;
varying vec3 lp;
varying flat vec4 what;
""" + NOISE + """
void vertex() { lp = VERTEX; what = CUSTOM0; }
void fragment() {
	vec2 q = UV;
	vec2 sz = UV2;
	vec2 f = q / sz;
	float kind = floor(what.x + 0.5);
	float sd = what.y;
	vec3 col = COLOR.rgb;
	float a = 0.0;
	float side = smoothstep(0.0, 0.14, f.x) * smoothstep(1.0, 0.86, f.x);
	if (kind == 0.0) {
		float run = vn(vec2(q.x * 26.0 + sd * 7.0, q.y * 0.7)) * 0.6 + vn(vec2(q.x * 71.0, q.y * 1.4 + sd)) * 0.4;
		float ends = 0.55 + 0.45 * smoothstep(0.3, 0.0, min(f.x, 1.0 - f.x));   // (most of it runs off a sill's ends)
		a = smoothstep(0.42, 0.8, run) * pow(clamp(f.y, 0.0, 1.0), 1.3) * side * ends;
	} else if (kind == 1.0) {
		vec2 c = vec2((f.x - 0.5) * 2.0, f.y);
		float wob = fb(q * 5.0 + sd) - 0.5;
		a = (1.0 - smoothstep(0.25, 1.0, abs(c.x) / (0.45 + 0.5 * c.y) + wob * 0.7)) * smoothstep(1.0, 0.15, c.y + wob * 0.5) * smoothstep(0.0, 0.04, c.y);
	} else if (kind == 2.0) {
		vec2 c = (f - 0.5) * 2.0;
		float edge = length(c * vec2(1.0, 0.95)) + (fb(q * 4.5 + sd) - 0.5) * 0.9;
		float px = max(fwidth(q.x), fwidth(q.y));
		float on = 1.0 - smoothstep(0.7, 0.72 + px, edge);
		vec2 b = q / vec2(0.22, 0.075); float row = floor(b.y); b.x += 0.5 * mod(row, 2.0);
		vec2 g = fract(b);
		float d = min(min(g.x, 1.0 - g.x) * 0.22, min(g.y, 1.0 - g.y) * 0.075) + (vn(q * 40.0) - 0.5) * 0.004;
		float face = mix(smoothstep(0.004 - px, 0.005 + px, d), 0.82, smoothstep(0.02, 0.06, px));
		float t = h21(vec2(floor(b.x), row) + sd);
		vec3 br = col * (0.7 + 0.5 * t) * (0.82 + 0.3 * vn(q * 90.0));
		col = mix(vec3(0.55, 0.52, 0.46) * (0.75 + 0.4 * vn(q * 50.0)), br, face);
		col *= mix(0.5, 1.0, smoothstep(0.7, 0.55, edge));            // (in the shade of the plaster's edge)
		col = mix(col, vec3(0.86, 0.84, 0.78), smoothstep(0.655, 0.675, edge));   // its broken edge
		a = on;
	} else if (kind == 3.0) {
		float up = f.y + (fb(vec2(lp.x + lp.z, lp.y) * 4.0 + sd) - 0.5) * 0.7;
		a = smoothstep(0.75, 0.0, up) * smoothstep(0.0, 0.05, f.x) * smoothstep(1.0, 0.95, f.x) * (0.7 + 0.5 * vn(q * 45.0));
	} else {
		float g = fb(q * 5.0 + sd) * 0.6 + vn(q * 28.0) * 0.4;
		a = smoothstep(0.35, 0.62, g * (1.2 - f.y)) * side * smoothstep(1.0, 0.7, f.y);
		col *= 0.75 + 0.5 * vn(q * 70.0);
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	ALPHA = clamp(a * COLOR.a, 0.0, 1.0);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
"""

static var _mats := {}
static var _cache := {}


static func materials() -> Array:
	if _mats.is_empty():
		for e: Array in [["backs", BACKS], ["wear", WEAR]]:
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(e[1])
			var m := ShaderMaterial.new()
			m.shader = sh
			_mats[e[0]] = m
	return [_mats["backs"], _mats["wear"]]


static func material(which: String) -> Material:
	materials()
	return _mats[which]


# The parts of this shop's back and sides, hung on it. A kind without any is left alone.
static func hang(root: Node3D, kind: String, look: int) -> void:
	look = clampi(look, 0, 3)
	var key := "%s%d" % [kind, look]
	if not _cache.has(key):
		var b := {"st": null, "wear": null, "words": {}}
		match kind:
			"shop": _shop(b, look)
			"bakery": _bakery(b, look)
			"classroom": _classroom(b, look)
			"computer_shop": _computer(b, look)
			"pawn_shop": _pawn(b, look)
			"forge": _forge(b, look)
			"laundromat": _laundromat(b, look)
			"halo_cafe": _cafe(b, look)
		var out := []
		var mats := materials()
		for e: Array in [["st", mats[0]], ["wear", mats[1]]]:
			if b[e[0]] == null:
				out.append(null)
				continue
			(b[e[0]] as SurfaceTool).index()
			var mesh: ArrayMesh = (b[e[0]] as SurfaceTool).commit()
			mesh.surface_set_material(0, e[1])
			out.append(mesh)
		out.append(K.commit(b["words"]) if not (b["words"] as Dictionary).is_empty() else null)
		_cache[key] = out
	var names := ["BackOfHouse", "BackWear", "BackWords"]
	for i in 3:
		if _cache[key][i] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = names[i]
		mi.mesh = _cache[key][i]
		mi.set_meta("no_collide", true)
		mi.set_meta("no_grime", true)   # (its glass and its wear are drawn: a tint over them would turn them gray)
		if i == 1:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


# ---------------------------------------------------------------- the pieces

static func _tool(b: Dictionary, which := "st") -> SurfaceTool:
	if b[which] == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
		b[which] = st
	return b[which]


static func _face(side: String, w: float, d: float) -> Array:
	match side:
		"back": return [Vector3(0, 0, -d * 0.5), Vector3.LEFT, Vector3.FORWARD]
		"left": return [Vector3(-w * 0.5, 0, 0), Vector3.BACK, Vector3.LEFT]
	return [Vector3(w * 0.5, 0, 0), Vector3.FORWARD, Vector3.RIGHT]


static func _p(f: Array, u: float, y: float, d: float) -> Vector3:
	return (f[0] as Vector3) + (f[1] as Vector3) * u + Vector3.UP * y + (f[2] as Vector3) * d


# Four corners as seen from outside: lower left, lower right, upper right, upper left.
static func _quad(st: SurfaceTool, c: Array, n: Vector3, size: Vector2, kind: int, col: Color, sd := 0.0, pa := 0.0, pb := 0.0) -> void:
	var uv := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	for i: int in [0, 3, 2, 0, 2, 1]:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.set_uv2(size)
		st.set_color(col)
		st.set_custom(0, Color(kind, sd, pa, pb))
		st.add_vertex(c[i])


static func _card(st: SurfaceTool, f: Array, u0: float, y0: float, u1: float, y1: float, d: float, kind: int, col: Color, sd := 0.0, pa := 0.0, pb := 0.0) -> void:
	_quad(st, [_p(f, u0, y0, d), _p(f, u1, y0, d), _p(f, u1, y1, d), _p(f, u0, y1, d)], f[2], Vector2(u1 - u0, y1 - y0), kind, col, sd, pa, pb)


# A box on the wall: its front drawn as `kind`, its edges plain (col2) or, for stone, stone. skip: letters of the edges
# nobody sees (l r t b).
static func _slab(b: Dictionary, f: Array, u0: float, y0: float, u1: float, y1: float, d1: float, kind: int, col: Color, sd := 0.0, pa := 0.0,
		pb := 0.0, col2 := Color(-1, 0, 0), skip := "", d0 := -0.01) -> void:
	var st := _tool(b)
	var r: Vector3 = f[1]
	var n: Vector3 = f[2]
	_card(st, f, u0, y0, u1, y1, d1, kind, col, sd, pa, pb)
	var ek := STONE if kind == STONE else PLAIN
	var ec := col if col2.r < 0.0 else col2
	var ea := pa if kind in [PLAIN, STONE] else 0.0
	var eb := pb if kind == PLAIN else 0.0
	var dd := d1 - d0
	if not "l" in skip:
		_quad(st, [_p(f, u0, y0, d0), _p(f, u0, y0, d1), _p(f, u0, y1, d1), _p(f, u0, y1, d0)], -r, Vector2(dd, y1 - y0), ek, ec, sd, ea, eb)
	if not "r" in skip:
		_quad(st, [_p(f, u1, y0, d1), _p(f, u1, y0, d0), _p(f, u1, y1, d0), _p(f, u1, y1, d1)], r, Vector2(dd, y1 - y0), ek, ec, sd, ea, eb)
	if not "t" in skip:
		_quad(st, [_p(f, u0, y1, d1), _p(f, u1, y1, d1), _p(f, u1, y1, d0), _p(f, u0, y1, d0)], Vector3.UP, Vector2(u1 - u0, dd), ek, ec, sd, ea, eb)
	if not "b" in skip:
		_quad(st, [_p(f, u0, y0, d0), _p(f, u1, y0, d0), _p(f, u1, y0, d1), _p(f, u0, y0, d1)], Vector3.DOWN, Vector2(u1 - u0, dd), ek, ec, sd, ea, eb)


static func _wear(b: Dictionary, f: Array, u0: float, y0: float, u1: float, y1: float, kind: int, col: Color, sd := 0.0, d := 0.0045) -> void:
	_card(_tool(b, "wear"), f, u0, y0, u1, y1, d, kind, col, sd)


# A pipe through these points on the wall [u, y, d], round, its ends closed.
static func _pipe(b: Dictionary, f: Array, pts: Array, r: float, col: Color, sides := 6, rust := 0.5, metal := 0.4) -> void:
	var st := _tool(b)
	var at := pts.map(func(e: Array) -> Vector3: return _p(f, e[0], e[1], e[2]))
	var rings := []
	var up: Vector3 = f[2]
	for i in at.size():
		var dir: Vector3 = ((at[mini(i + 1, at.size() - 1)] as Vector3) - (at[maxi(i - 1, 0)] as Vector3)).normalized()
		var x := dir.cross(up)
		if x.length() < 0.2:
			x = dir.cross(f[1])
		x = x.normalized()
		var y := x.cross(dir).normalized()
		var ring := []
		for j in sides + 1:
			var a := TAU * (j % sides + 0.5) / sides
			ring.append(x * cos(a) + y * sin(a))
		rings.append(ring)
	for i in at.size() - 1:
		var ln := (at[i] as Vector3).distance_to(at[i + 1])
		for j in sides:
			var n0: Vector3 = rings[i][j]
			var n1: Vector3 = rings[i][j + 1]
			var m0: Vector3 = rings[i + 1][j]
			var m1: Vector3 = rings[i + 1][j + 1]
			var v := [at[i] + n0 * r, at[i] + n1 * r, at[i + 1] + m1 * r, at[i + 1] + m0 * r]
			var ns := [n0, n1, m1, m0]
			for t: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(ns[t])
				st.set_uv(Vector2(0.5, 0.5))
				st.set_uv2(Vector2.ONE)
				st.set_color(col)
				st.set_custom(0, Color(PLAIN, 0.3, rust, metal))
				st.add_vertex(v[t])
	for e: int in [0, at.size() - 1]:
		var dir: Vector3 = ((at[1] as Vector3) - at[0]).normalized() * -1.0 if e == 0 else ((at[e] as Vector3) - at[e - 1]).normalized()
		for j in range(1, sides - 1):
			var tri := [0, j + 1, j] if e == 0 else [0, j, j + 1]
			for t: int in tri:
				st.set_normal(dir)
				st.set_uv(Vector2(0.5, 0.5))
				st.set_uv2(Vector2.ONE)
				st.set_color(col)
				st.set_custom(0, Color(PLAIN, 0.3, rust, metal))
				st.add_vertex((at[e] as Vector3) + (rings[e][t] as Vector3) * r)


# A round flat piece of n sides, d1 out of the wall, with its rim.
static func _disc(b: Dictionary, f: Array, u: float, y: float, r: float, d1: float, n: int, kind: int, col: Color, sd := 0.0, pa := 0.0, pb := 0.0,
		rim := Color(-1, 0, 0), rim_kind := PLAIN) -> void:
	var st := _tool(b)
	var rc := col if rim.r < 0.0 else rim
	var pt := func(i: int) -> Vector2: return Vector2(cos(TAU * (i + 0.5) / n), sin(TAU * (i + 0.5) / n)) * r
	for i in range(1, n - 1):
		for j: int in [0, i + 1, i]:
			var o: Vector2 = pt.call(j)
			st.set_normal(f[2])
			st.set_uv(o + Vector2(r, r))
			st.set_uv2(Vector2(r, r) * 2.0)
			st.set_color(col)
			st.set_custom(0, Color(kind, sd, pa, pb))
			st.add_vertex(_p(f, u + o.x, y + o.y, d1))
	for i in n:
		var a: Vector2 = pt.call(i)
		var c: Vector2 = pt.call(i + 1)
		var na := ((f[1] as Vector3) * a.x + Vector3.UP * a.y).normalized()
		var nc := ((f[1] as Vector3) * c.x + Vector3.UP * c.y).normalized()
		var v := [_p(f, u + a.x, y + a.y, d1), _p(f, u + a.x, y + a.y, -0.01), _p(f, u + c.x, y + c.y, -0.01), _p(f, u + c.x, y + c.y, d1)]
		var ns := [na, na, nc, nc]
		for t: int in [0, 2, 1, 0, 3, 2]:
			st.set_normal(ns[t])
			st.set_uv(Vector2(0.03, 0.03))
			st.set_uv2(Vector2(0.06, 0.06))
			st.set_color(rc)
			st.set_custom(0, Color(rim_kind, sd, 0.2, 0.3))
			st.add_vertex(v[t])


# A flat bar bent through these points [u, y], w wide, from the wall to d1 out: a horseshoe, a scroll, a tie's end.
static func _strap(b: Dictionary, f: Array, pts: Array, w: float, d1: float, col: Color, rust := 0.4, metal := 0.4, d0 := -0.005) -> void:
	var st := _tool(b)
	var l := []
	var r := []
	for i in pts.size():
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var c: Vector2 = pts[mini(i + 1, pts.size() - 1)]
		var t := (c - a).normalized()
		var s := Vector2(-t.y, t.x) * w * 0.5
		l.append((pts[i] as Vector2) + s)
		r.append((pts[i] as Vector2) - s)
	for i in pts.size() - 1:
		var a: Vector2 = r[i]
		var c: Vector2 = r[i + 1]
		var e: Vector2 = l[i + 1]
		var g: Vector2 = l[i]
		var ln := a.distance_to(c)
		_quad(st, [_p(f, a.x, a.y, d1), _p(f, c.x, c.y, d1), _p(f, e.x, e.y, d1), _p(f, g.x, g.y, d1)], f[2], Vector2(ln, w), PLAIN, col, 0.2, rust, metal)
		for q: Array in [[a, c], [e, g]]:
			var p0: Vector2 = q[0]
			var p1: Vector2 = q[1]
			var dir := (p1 - p0).normalized()
			var n := (f[1] as Vector3) * dir.y - Vector3.UP * dir.x
			_quad(st, [_p(f, p0.x, p0.y, d0), _p(f, p1.x, p1.y, d0), _p(f, p1.x, p1.y, d1), _p(f, p0.x, p0.y, d1)], n, Vector2(ln, d1 - d0), PLAIN, col, 0.2, rust, metal)
	for q: Array in [[l[0], r[0]], [r[-1], l[-1]]]:
		var p0: Vector2 = q[0]
		var p1: Vector2 = q[1]
		var dir := (p1 - p0).normalized()
		var n := (f[1] as Vector3) * dir.y - Vector3.UP * dir.x
		_quad(st, [_p(f, p0.x, p0.y, d0), _p(f, p1.x, p1.y, d0), _p(f, p1.x, p1.y, d1), _p(f, p0.x, p0.y, d1)], n, Vector2(w, d1 - d0), PLAIN, col, 0.2, rust, metal)


# A sheet metal roof's skin over the builder's own slab, 6 mm up: strips from `a` (one side's points, from the lower
# edge to the upper) to `c` (the other side's), seams `gap` apart running along them. (On the darkest roofs the slab's
# drawn seams didn't show.)
static func _roof_skin(b: Dictionary, a: Array, c: Array, gap: float, col: Color, rust: float) -> void:
	var st := _tool(b)
	var wide: float = (a[0] as Vector3).distance_to(c[0])
	var ns := []
	for i in a.size():
		var up: Vector3 = (a[mini(i + 1, a.size() - 1)] as Vector3) - (a[maxi(i - 1, 0)] as Vector3)
		ns.append(((c[0] as Vector3) - (a[0] as Vector3)).cross(up).normalized())
	var ln := 0.0
	for i in a.size() - 1:
		var d: float = (a[i] as Vector3).distance_to(a[i + 1])
		var v := [a[i] + ns[i] * 0.006, c[i] + ns[i] * 0.006, c[i + 1] + ns[i + 1] * 0.006, a[i + 1] + ns[i + 1] * 0.006]
		var uv := [Vector2(0, ln), Vector2(wide, ln), Vector2(wide, ln + d), Vector2(0, ln + d)]
		var n := [ns[i], ns[i], ns[i + 1], ns[i + 1]]
		for t: int in [0, 3, 2, 0, 2, 1]:
			st.set_normal(n[t])
			st.set_uv(uv[t])
			st.set_uv2(Vector2(wide, 10.0))
			st.set_color(col)
			st.set_custom(0, Color(SHEET, 0.3, gap, rust))
			st.add_vertex(v[t])
		ln += d


# ---------------------------------------------------------------- the parts

# A window: its middle, its foot, its size. code: sashes across, up, panes across, up (1212: a sliding sash of 1 x 2 panes).
# o: stone (sill and lintel) or brick (a flat arch instead of a lintel), runs (what the sill lets down the wall), surround.
static func _window(b: Dictionary, f: Array, u: float, y: float, w: float, h: float, code: int, behind: int, frame: Color, sd: float, o := {}) -> void:
	var u0 := u - w * 0.5
	var u1 := u + w * 0.5
	var stone: Color = o.get("stone", PALE)
	var cl := 0.85 if behind >= KEPT else 0.0
	if o.has("surround"):   # (a moulded stone frame standing out round it: the window sits back in it)
		var s: float = o["surround"]
		var sc: Color = o.get("surround_col", stone)
		_slab(b, f, u0 - s, y, u0, y + h, 0.05, STONE, sc, sd + 0.1, cl, 0, Color(-1, 0, 0), "tb")
		_slab(b, f, u1, y, u1 + s, y + h, 0.05, STONE, sc, sd + 0.2, cl, 0, Color(-1, 0, 0), "tb")
		_slab(b, f, u0 - s, y + h, u1 + s, y + h + s * 1.15, 0.058, STONE, sc, sd + 0.3, cl)
		_card(_tool(b), f, u0, y, u1, y + h, 0.012, WIN, frame, sd, code, behind)
		_slab(b, f, u0 - s - 0.05, y - 0.085, u1 + s + 0.05, y, 0.1, STONE, sc.darkened(0.04), sd + 0.4, cl)
	else:
		_slab(b, f, u0, y, u1, y + h, 0.03, WIN, frame, sd, code, behind, frame.darkened(0.12), "tb")
		_slab(b, f, u0 - 0.08, y - 0.075, u1 + 0.08, y, 0.085, STONE, stone, sd + 0.4, cl)
		if o.has("brick"):
			_card(_tool(b), f, u0 - 0.09, y + h, u1 + 0.09, y + h + 0.21, 0.009, ARCH, o["brick"], sd, o.get("mortar", 1.0))
		else:
			_slab(b, f, u0 - 0.1, y + h, u1 + 0.1, y + h + 0.17, 0.045, STONE, stone, sd + 0.5, cl)
	if o.has("runs"):
		_wear(b, f, u0 - 0.1, y - 0.085 - float(o.get("run_len", 0.75)), u1 + 0.1, y - 0.08, RUN, o["runs"], sd)


# The gas meter's cupboard, the electric meter over it, the pipe between them and the cable up the wall to `top`.
static func _meters(b: Dictionary, f: Array, u: float, top: float, col: Color, rust: float, sides := 5) -> void:
	_pipe(b, f, [[u, 1.0, 0.03], [u, 1.2, 0.03]], 0.014, IRON, 4, 0.2)
	_pipe(b, f, [[u + 0.06, 1.5, 0.03], [u + 0.06, top, 0.03]], 0.014, ZINC, sides, rust * 0.5)
	_slab(b, f, u - 0.2, 0.5, u + 0.2, 1.05, 0.1, BOX, col, 0.21, rust, 0, col.darkened(0.12))
	_slab(b, f, u - 0.14, 1.18, u + 0.14, 1.54, 0.085, METER, Color(0.47, 0.49, 0.5), 0.4, 0, 0, Color(0.42, 0.44, 0.45))


# A grille of slats in a steel frame.
static func _louvre(b: Dictionary, f: Array, u: float, y: float, w: float, h: float, col: Color, rust := 0.5, sd := 0.3, slats := 17.0) -> void:
	_slab(b, f, u - w * 0.5, y, u + w * 0.5, y + h, 0.045, LOUVRE, col, sd, slats, rust, col.darkened(0.15))


# An extractor: a square plate with the fan behind its guard, a sheet hood over it if there are triangles for one.
static func _fan(b: Dictionary, f: Array, u: float, y: float, s: float, col: Color, grease := 0.6, hood := false, sd := 0.0, rust := 0.3) -> void:
	_slab(b, f, u - s * 0.5, y, u + s * 0.5, y + s, 0.06, FAN, col, sd, 0, grease, col.darkened(0.15))
	if hood:
		var st := _tool(b)
		var u0 := u - s * 0.5 - 0.03
		var u1 := u + s * 0.5 + 0.03
		var y1 := y + s + 0.02
		var n := ((f[2] as Vector3) * 0.8 + Vector3.UP * 0.6).normalized()
		_quad(st, [_p(f, u0, y1 - 0.02, 0.2), _p(f, u1, y1 - 0.02, 0.2), _p(f, u1, y1 + 0.13, 0.0), _p(f, u0, y1 + 0.13, 0.0)], n, Vector2(u1 - u0, 0.25), PLAIN, col, sd, rust, 0.4)
		_quad(st, [_p(f, u0, y1 - 0.03, 0.2), _p(f, u0, y1 + 0.12, 0.0), _p(f, u1, y1 + 0.12, 0.0), _p(f, u1, y1 - 0.03, 0.2)], -n, Vector2(0.25, u1 - u0), PLAIN, col.darkened(0.45), sd, rust, 0.4)
		_quad(st, [_p(f, u0, y1 - 0.03, 0.2), _p(f, u1, y1 - 0.03, 0.2), _p(f, u1, y1 - 0.02, 0.2), _p(f, u0, y1 - 0.02, 0.2)], f[2], Vector2(u1 - u0, 0.01), PLAIN, col, sd, rust, 0.4)
		for e: Array in [[u0, -1.0], [u1, 1.0]]:   # its cheeks, both faces
			for sg: float in [1.0, -1.0]:
				var tri := [_p(f, e[0], y1 - 0.03, 0.0), _p(f, e[0], y1 - 0.03, 0.2), _p(f, e[0], y1 + 0.12, 0.0)]
				if float(e[1]) * sg > 0.0:
					tri = [tri[0], tri[2], tri[1]]
				for v: Vector3 in tri:
					st.set_normal((f[1] as Vector3) * float(e[1]) * sg)
					st.set_uv(Vector2(0.1, 0.1))
					st.set_uv2(Vector2(0.2, 0.2))
					st.set_color(col.darkened(0.1))
					st.set_custom(0, Color(PLAIN, sd, rust, 0.4))
					st.add_vertex(v)


# A rainwater pipe down the wall: a hopper, brackets, a shoe turned out at its foot.
static func _downpipe(b: Dictionary, f: Array, u: float, top: float, col: Color, sides := 8, rust := 0.4, foot := 0.12) -> void:
	_pipe(b, f, [[u, top, 0.075], [u, foot + 0.12, 0.075], [u, foot, 0.17]], 0.045, col, sides, rust)
	_slab(b, f, u - 0.11, top - 0.02, u + 0.11, top + 0.2, 0.17, PLAIN, col, 0.6, rust, 0.4)
	for y: float in [top * 0.34, top * 0.72]:
		_slab(b, f, u - 0.08, y, u + 0.08, y + 0.06, 0.125, PLAIN, col.darkened(0.1), 0.1, rust, 0.4)


# Real words on a plate (triangles by the letter: only where there are plenty).
static func _plate(b: Dictionary, f: Array, u: float, y: float, w: float, h: float, words: Array, bg: Color, ink: Color, tall: float, edge := Color(-1, 0, 0)) -> void:
	_slab(b, f, u - w * 0.5, y, u + w * 0.5, y + h, 0.014, PLAIN, bg, 0.1, 0.0, 0.0, edge)
	_words(b, f, u, y + h * 0.5, 0.0165, words, ink, tall, w * 0.86)


static func _words(b: Dictionary, f: Array, u: float, y: float, d: float, words: Array, ink: Color, tall: float, fit: float) -> void:
	var CS = load("res://scripts/computer_shop.gd")
	var bas := Basis(f[1], Vector3.UP, f[2])
	for i in words.size():
		var cy := y + ((words.size() - 1) * 0.5 - i) * tall * 1.55
		CS.text(K.s(b["words"], "paint"), words[i], Transform3D(bas, _p(f, u, cy - tall * 0.5, d)), tall, fit, ink)


# ---------------------------------------------------------------- the shops

const SOOT := Color(0.09, 0.08, 0.075, 0.6)
const GRIME := Color(0.24, 0.22, 0.18, 0.4)


# The corner shop (about 420 triangles to spare): storeroom windows with their blinds down, the meters by the door, a
# vent under the gable, plaster off the bricks in two places; a bricked-up window and a second storeroom light on its sides.
static func _shop(b: Dictionary, look: int) -> void:
	var HS = load("res://scripts/house_shop.gd")
	var stone := Color("#c3bdb0")
	var brick := Color("#8a5a4a")
	var door := Color(HS.AWN[look]).darkened(0.3)
	var bk := _face("back", HS.W, HS.D)
	_window(b, bk, 2.5, 1.35, 1.25, 1.35, 1212, BLIND, CREAM, 0.13, {"stone": stone, "runs": GRIME})
	_window(b, bk, 0.35, 1.35, 1.25, 1.35, 1212, CURTAIN, CREAM, 0.55, {"stone": stone, "runs": GRIME})
	_meters(b, bk, -1.55, 3.9, Color(0.72, 0.72, 0.68), 0.5, 4)
	_slab(b, bk, -0.42, 4.62, 0.42, 5.08, 0.05, LOUVRE, CREAM.darkened(0.06), 0.2, 14.0, 0.2)
	_card(_tool(b), bk, 4.0, 0.86, 4.24, 1.0, 0.006, AIR, Color(0.5, 0.29, 0.22), 0.1)
	_wear(b, bk, 3.45, 2.15, 4.75, 3.35, PATCH, Color(brick, 1.0), 0.37)
	_wear(b, bk, -1.2, 0.69, 0.0, 1.15, PATCH, Color(brick, 1.0), 0.71)
	for r: Array in [[-4.9, -3.5], [-2.1, 4.9]]:   # (either side of the opening)
		_wear(b, bk, r[0], 0.69, r[1], 1.25, SPLASH, GRIME, 0.2)
	var lf := _face("left", HS.W, HS.D)
	_slab(b, lf, 2.0, 1.2, 3.05, 2.55, 0.012, BRICKED, brick, 0.4, 1.0, 0.0, Color(-1, 0, 0), "lrtb")
	_slab(b, lf, 1.9, 1.12, 3.15, 1.2, 0.08, STONE, stone, 0.2)
	_slab(b, lf, 1.9, 2.55, 3.15, 2.72, 0.04, STONE, stone, 0.6)
	_louvre(b, lf, -2.3, 2.75, 0.6, 0.5, ZINC, 0.6, 0.8)
	_wear(b, lf, -2.65, 1.75, -1.95, 2.75, RUN, Color(0.3, 0.17, 0.09, 0.55), 0.8)
	for r: Array in [[-3.7, -0.9], [0.9, 3.9]]:   # (either side of the opening)
		_wear(b, lf, r[0], 0.69, r[1], 1.25, SPLASH, GRIME, 0.6)
	_wear(b, lf, -3.4, 0.75, -2.3, 1.75, PATCH, Color(brick, 1.0), 0.15)
	_card(_tool(b), lf, -1.6, 0.86, -1.36, 1.0, 0.006, AIR, Color(0.5, 0.29, 0.22), 0.1)
	var rt := _face("right", HS.W, HS.D)
	_window(b, rt, -0.05, 1.45, 0.95, 1.05, 2112, FROST, CREAM, 0.35, {"stone": stone, "runs": GRIME})
	_slab(b, rt, -3.2, 1.0, -2.2, 2.3, 0.045, BOARDS, door, 0.3, 6.0, 2.0, door.darkened(0.2))
	for r: Array in [[-3.9, 0.85], [2.75, 3.7]]:   # (either side of the opening)
		_wear(b, rt, r[0], 0.69, r[1], 1.25, SPLASH, GRIME, 0.9)
	_wear(b, rt, 2.3, 2.6, 3.4, 3.7, PATCH, Color(brick, 1.0), 0.9)
	_card(_tool(b), rt, 3.1, 0.86, 3.34, 1.0, 0.006, AIR, Color(0.5, 0.29, 0.22), 0.1)


# The bakery (about 410): lace behind two kitchen windows, the oven's cast-iron clean-out doors under a brick arch with
# their soot, a flour hatch in the door's colours, an extractor that has seen a lot of butter.
static func _bakery(b: Dictionary, look: int) -> void:
	var BK = load("res://scripts/bakery.gd")
	var stone := Color(0.93, 0.89, 0.82)
	var wall := Color(BK.WALL[look])
	var brick := wall.darkened(0.12)
	var trim := Color(BK.STRIPE[look])
	var bk := _face("back", BK.W, BK.D)
	# u = -x: the back door is at 4.0, the oven between -4.6 and -0.4
	_window(b, bk, 1.6, 1.25, 1.35, 1.4, 1212, LACE, CREAM, 0.23, {"stone": stone, "runs": GRIME})
	_window(b, bk, 5.65, 1.25, 0.95, 1.4, 1212, LACE, CREAM, 0.67, {"stone": stone, "runs": GRIME})
	for u: float in [-1.5, -3.5]:
		_slab(b, bk, u - 0.3, 0.72, u + 0.3, 1.24, 0.05, BOARDS, Color(0.25, 0.24, 0.24), 0.2 - u, 1.0, 0.0, Color(0.16, 0.15, 0.15))
		_card(_tool(b), bk, u - 0.42, 1.27, u + 0.42, 1.5, 0.009, ARCH, Color("#a5573f"), 0.3 - u, 1.1)
		_wear(b, bk, u - 0.55, 1.2, u + 0.55, 2.5, BLOOM, SOOT, -u)
	_fan(b, bk, -2.5, 2.35, 0.62, Color(0.72, 0.72, 0.7), 1.0)
	_wear(b, bk, -2.85, 1.2, -2.15, 2.36, RUN, Color(0.23, 0.15, 0.07, 0.6), 0.6)
	_slab(b, bk, -5.95, 1.0, -4.95, 2.1, 0.05, BOARDS, trim.lightened(0.08), 0.4, 6.0, 2.0, trim.darkened(0.15))
	_slab(b, bk, -6.03, 0.92, -4.87, 1.0, 0.12, STONE, stone, 0.3)
	_meters(b, bk, 2.75, 3.5, Color(0.8, 0.78, 0.74), 0.35, 4)
	_louvre(b, bk, 0.2, 2.9, 0.5, 0.36, CREAM.darkened(0.08), 0.2, 0.5)
	_wear(b, bk, -6.4, 0.55, 3.2, 1.05, SPLASH, GRIME, 0.4)
	var lf := _face("left", BK.W, BK.D)
	_window(b, lf, -3.1, 1.3, 1.1, 1.3, 1212, BLIND, CREAM, 0.81, {"stone": stone, "runs": GRIME})
	_card(_tool(b), lf, -0.65, 1.25, 0.55, 2.75, 0.007, BRICKED, brick.darkened(0.1), 0.6, 1.15)
	_card(_tool(b), lf, -0.74, 2.75, 0.64, 2.96, 0.009, ARCH, brick, 0.8, 1.1)
	_slab(b, lf, -0.74, 1.17, 0.64, 1.25, 0.08, STONE, stone, 0.7)
	_louvre(b, lf, -4.9, 2.8, 0.5, 0.4, CREAM.darkened(0.08), 0.2, 0.9)
	_wear(b, lf, -5.9, 0.55, 5.9, 1.05, SPLASH, GRIME, 0.8)


# The classroom: hardly a triangle left, so its back is drawn: windows in marble surrounds, one flat piece each, set out
# as the one real window up there is.
static func _classroom(b: Dictionary, look: int) -> void:
	var CR = load("res://scripts/classroom.gd")
	var m := Color(CR.MARBLE[look])
	var bk := _face("back", CR.W, CR.D)
	var st := _tool(b)
	var lum := (m.r + m.g + m.b) / 3.0 * 0.95
	# u = -x: the door at 3.5, the real window over it at 4.2
	for e: Array in [[1.35, 1, 0.45, CURTAIN], [-1.55, 1, 0.47, BLIND], [-4.35, 1, 0.83, BLIND], [1.35, 2, 0.31, BLIND], [-1.55, 2, 0.45, CURTAIN], [-4.35, 2, 0.05, BLIND]]:
		var y: Array = CR.WIN1 if e[1] == 1 else CR.WIN2
		var hw: float = CR.WIN_W * 0.5 + 0.17
		_card(st, bk, float(e[0]) - hw, float(y[0]) - 0.17, float(e[0]) + hw, float(y[1]) + 0.17, 0.012, WINSTONE, Color(0.95, 0.945, 0.93), e[2], lum, e[3])
	if look == 2:   # (its name is silver on white marble and could not be read: blue enamel behind it)
		var fr := [Vector3(0, 0, CR.PZ + 0.3), Vector3.RIGHT, Vector3.BACK]
		_card(st, fr, -5.35, CR.CAP + 0.4, 5.35, CR.CAP + 0.8, 0.005, ENAMEL, Color(0.2, 0.3, 0.46), 0.3)
		_card(st, fr, -1.35, CR.CAP + 0.05, 1.35, CR.CAP + 0.29, 0.055, ENAMEL, Color(0.2, 0.3, 0.46), 0.6)


# The computer shop: rich in triangles, poor in walls. The server room's fans breathe out of the back, cable trays and
# a fibre box beside them, a goods shutter; its bare right side has pilasters, storeroom windows and what it says it does.
static func _computer(b: Dictionary, look: int) -> void:
	var CS = load("res://scripts/computer_shop.gd")
	var c: Dictionary = CS.pal(look, load("res://scripts/hollow_buildings.gd"))
	var hell := look == 1
	var holy := look == 0
	var stone: Color = (c["base"] as Color).lightened(0.12) if not hell else Color("#4a423e")
	var frame: Color = c["trim"] if look != 1 else Color("#3a3431")
	var steel := ZINC if not hell else Color(0.24, 0.22, 0.215)
	var rust := 0.0 if holy else 0.55
	var runs := Color(GRIME, 0.16 if holy else 0.42)
	var behind := EMBERS + 10 if hell else (CURTAIN + KEPT if holy else BLIND)
	var win := {"stone": stone, "runs": runs, "surround": 0.1}
	var wall: Color = c["wall"]
	var pil := wall.lightened(0.05) if not hell else Color("#46302b")
	var bk := _face("back", CS.W, CS.D)
	# pilasters, so that ten metres of wall are three bays
	for u: float in [-4.72, -1.62, 1.62, 4.72]:
		if u < -4.0:
			continue   # (the rainwater pipe runs there)
		_pilaster(b, bk, u, 0.45, 3.86, pil, stone, 0.85 if holy else 0.0)
	# the server room's three fans, over a cable tray
	for i in 3:
		_fan(b, bk, -0.95 + i * 0.95, 2.35, 0.72, steel.lightened(0.1) if not holy else Color(0.9, 0.9, 0.88), 0.25 if not holy else 0.0, true, i * 0.29, rust * 0.6)
	_slab(b, bk, -1.45, 1.92, 1.45, 2.0, 0.1, PLAIN, steel, 0.2, rust, 0.5)
	for i in 4:
		_pipe(b, bk, [[-1.4, 2.02 + i * 0.001, 0.025 + i * 0.022], [1.42, 2.02 + i * 0.001, 0.025 + i * 0.022]], 0.0085, [Color(0.1, 0.1, 0.11), Color(0.75, 0.35, 0.1), Color(0.15, 0.35, 0.6), Color(0.1, 0.1, 0.11)][i], 5, 0.0, 0.0)
	_slab(b, bk, -0.42, 0.85, 0.42, 1.7, 0.12, BOX, steel.lightened(0.15), 0.5, rust, 0.0, steel)
	_pipe(b, bk, [[-0.2, 1.68, 0.05], [-0.2, 1.93, 0.05]], 0.022, steel, 6, rust)
	_pipe(b, bk, [[0.2, 1.68, 0.05], [0.2, 1.93, 0.05]], 0.022, steel, 6, rust)
	_louvre(b, bk, 1.05, 0.75, 0.5, 0.8, steel.lightened(0.1), rust, 0.7)
	_louvre(b, bk, -1.05, 0.75, 0.5, 0.8, steel.lightened(0.1), rust, 0.2)
	# goods in: a shutter under a lintel, a lamp and a plate over it
	_slab(b, bk, 2.18, 0.47, 4.16, 2.72, 0.05, SHUTTER, steel.lightened(0.18) if not holy else Color(0.8, 0.86, 0.92), 0.3, rust, 0.0, steel)
	_slab(b, bk, 2.08, 2.72, 4.26, 2.92, 0.075, STONE, stone, 0.3, 0.85 if holy else 0.0)
	_wear(b, bk, 2.2, 0.47, 4.14, 0.95, SPLASH, Color(GRIME, 0.5), 0.6, 0.0545)
	var ink := Color("#a57d28") if holy else (Color("#e2552a") if hell else Color("#2a2f35"))
	var bg := Color("#fbf8f1") if holy else (Color("#1d1615") if hell else Color("#e8e4d8"))
	_plate(b, bk, 3.17, 3.02, 1.7, 0.36, ["GOODS IN"], bg, ink, 0.17, bg.darkened(0.2))
	_slab(b, bk, 3.03, 3.46, 3.31, 3.68, 0.12, LAMP, IRON if not holy else GILT, 0.0, 0.0, 0.0, IRON if not holy else GILT.darkened(0.2))
	# the third bay: a window and the meters
	_window(b, bk, -3.1, 1.35, 1.15, 1.35, 2112, behind, frame, 0.42 + 0.21 * 0.1 if holy else 0.21, win)
	_meters(b, bk, -4.2, 3.86, steel.lightened(0.25), rust, 6)
	_louvre(b, bk, -3.1, 4.35, 0.9, 0.5, steel.lightened(0.1), rust, 0.4)
	_louvre(b, bk, 3.1, 4.35, 0.9, 0.5, steel.lightened(0.1), rust, 0.9)
	_wear(b, bk, -4.9, 0.46, 1.9, 1.0, SPLASH, runs, 0.1)
	if not holy:
		_wear(b, bk, -1.4, 1.0, 1.4, 1.93, RUN, Color(0.3, 0.17, 0.09, 0.5), 0.4)
		_wear(b, bk, -3.65, 3.3, -2.55, 4.36, RUN, Color(0.3, 0.17, 0.09, 0.45), 0.2)
	if hell:   # (its roof is near black: the skin's seams show, and stand up)
		var x0: float = -CS.W * 0.5 - CS.OH + 0.008
		var x1: float = -x0
		var za: float = CS.D * 0.5 - CS.T
		var zb: float = -CS.D * 0.5 - CS.OH + 0.008
		var ys := Vector2(CS.roof_y(za), CS.roof_y(zb))
		var gap := (x1 - x0) / 20.0
		_roof_skin(b, [Vector3(x0, ys.x, za), Vector3(x0, ys.y, zb)], [Vector3(x1, ys.x, za), Vector3(x1, ys.y, zb)], gap, CS.ROOF_COL[1], 0.6)
		var up := Vector3(0, za - zb, ys.y - ys.x).normalized()
		for i in range(1, 20):
			var x := x0 + gap * i
			var col := Color(CS.ROOF_COL[1], 1.0).lightened(0.12)
			var p := [Vector3(x, ys.x, za) - up * 0.002, Vector3(x, ys.y, zb) - up * 0.002]
			var r := Vector3.RIGHT * 0.011
			var h := up * 0.034
			var st := _tool(b)
			var ln: float = (p[0] as Vector3).distance_to(p[1])
			_quad(st, [p[0] - r + h, p[0] + r + h, p[1] + r + h, p[1] - r + h], up, Vector2(0.022, ln), PLAIN, col, 0.2, 0.7, 0.3)
			_quad(st, [p[1] - r, p[0] - r, p[0] - r + h, p[1] - r + h], Vector3.LEFT, Vector2(ln, 0.034), PLAIN, col, 0.2, 0.7, 0.3)
			_quad(st, [p[0] + r, p[1] + r, p[1] + r + h, p[0] + r + h], Vector3.RIGHT, Vector2(ln, 0.034), PLAIN, col, 0.2, 0.7, 0.3)
			_quad(st, [p[1] + r, p[1] - r, p[1] - r + h, p[1] + r + h], Vector3.FORWARD, Vector2(0.022, 0.034), PLAIN, col, 0.2, 0.7, 0.3)
	# the right side, bare until now
	var rt := _face("right", CS.W, CS.D)
	for u: float in [-3.72, -1.25, 1.25, 3.72]:
		_pilaster(b, rt, u, 0.45, 3.86, pil, stone, 0.85 if holy else 0.0)
	_window(b, rt, -2.48, 1.3, 1.2, 1.4, 2112, behind, frame, 0.42 + 0.43 * 0.1 if holy else 0.43, win)
	_window(b, rt, 2.48, 1.3, 1.2, 1.4, 2112, behind, frame, 0.42 + 0.77 * 0.1 if holy else 0.77, win)
	if hell:   # (red paint on black brick)
		_words(b, rt, 0.0, 2.2, 0.006, ["REPAIRS", "UPGRADES", "PURGATORY", "LAN"], Color("#c23a1c"), 0.24, 2.1)
	else:
		_words(b, rt, 0.0, 2.2, 0.006, ["REPAIRS", "UPGRADES", "HEAVENLY" if holy else "GAMING", "LAN"], ink if holy else (c["border"] as Color).darkened(0.1), 0.24, 2.1)
	_wear(b, rt, -3.9, 0.46, 3.9, 1.0, SPLASH, runs, 0.7)
	_louvre(b, rt, 0.0, 0.62, 0.7, 0.5, steel.lightened(0.1), rust, 0.5)
	# and one more light on the left, past the casement
	var lf := _face("left", CS.W, CS.D)
	_window(b, lf, 1.7, 1.3, 1.2, 1.4, 2112, behind, frame, 0.42 + 0.12 * 0.1 if holy else 0.12, win)
	_wear(b, lf, 0.3, 0.46, 3.9, 1.0, SPLASH, runs, 0.3)


# A flat pilaster on a wall: a base, a shaft with a sunk panel's edge, a cap.
static func _pilaster(b: Dictionary, f: Array, u: float, y0: float, y1: float, col: Color, stone: Color, cl := 0.0) -> void:
	_slab(b, f, u - 0.17, y0, u + 0.17, y1, 0.05, STONE, col, u * 0.13 + 1.0, cl, 0, Color(-1, 0, 0), "tb")
	_slab(b, f, u - 0.1, y0 + 0.45, u + 0.1, y1 - 0.4, 0.062, STONE, col.lightened(0.04), u * 0.17 + 1.0, cl)
	_slab(b, f, u - 0.21, y0 - 0.02, u + 0.21, y0 + 0.24, 0.085, STONE, stone, u * 0.19 + 1.0, cl)
	_slab(b, f, u - 0.21, y1 - 0.2, u + 0.21, y1 - 0.08, 0.075, STONE, stone, u * 0.23 + 1.0, cl)
	_slab(b, f, u - 0.25, y1 - 0.08, u + 0.25, y1, 0.105, STONE, stone, u * 0.29 + 1.0, cl)


# The pawn shop: nothing gets in here. Bars on everything, a steel hatch where people used to leave things at night, an
# alarm bell, one window bricked up for good.
static func _pawn(b: Dictionary, look: int) -> void:
	var PS = load("res://scripts/pawn_shop.gd")
	var c: Dictionary = PS.pal(look, load("res://scripts/hollow_buildings.gd"))
	var holy: bool = PS.holy(look)
	var stone: Color = (c["base"] as Color).lightened(0.14) if not holy else Color("#e6e0d2")
	var wall: Color = c["wall"]
	var brick := wall.darkened(0.12) if not holy else Color(0.74, 0.68, 0.58)
	var frame: Color = Color("#2e2825") if not holy else Color("#f6f3ea")
	var steel := Color(0.27, 0.265, 0.27) if not holy else Color(0.8, 0.81, 0.8)
	var rust := 0.6 if not holy else 0.0
	var runs := Color(GRIME, 0.45 if not holy else 0.14)
	var gold := GILT if holy else IRON
	var shut := INSIDE_SHUTTERS + (KEPT if holy else 0)
	var bk := _face("back", PS.W, PS.D)
	var win := {"stone": stone, "runs": runs}
	if not holy:
		win["brick"] = wall.lightened(0.05)
		win["mortar"] = 0.75
	_window(b, bk, -3.35, 1.45, 1.3, 1.2, 2112, shut, frame, 0.21, win)
	_window(b, bk, 0.35, 1.45, 1.3, 1.2, 2112, shut, frame, 0.63, win)
	for u: float in [-3.35, 0.35]:
		_cage(b, bk, u, 1.45, 1.3, 1.2, gold)
	# the night hatch: a riveted plate in a steel frame, and what it is
	_slab(b, bk, 2.02, 0.95, 3.18, 2.05, 0.045, PLAIN, steel.darkened(0.15), 0.3, rust, 0.4)
	_slab(b, bk, 2.12, 1.05, 3.08, 1.95, 0.075, BOARDS, steel, 0.5, 1.0, 0.0, steel.darkened(0.2))
	_plate(b, bk, 2.6, 2.2, 1.35, 0.42, ["NIGHT HATCH", "RING TWICE"], (c["board"] as Color), (c["ink"] as Color), 0.095, (c["board"] as Color).darkened(0.25))
	_slab(b, bk, 3.32, 1.4, 3.42, 1.55, 0.03, PLAIN, gold, 0.1, 0.0, 0.5)   # (the bell push)
	_disc(b, bk, 3.37, 1.475, 0.022, 0.045, 8, PLAIN, PALE)
	# the alarm: a red box with its bell on it, high up
	var red := Color("#9e1c14") if not holy else Color("#8fb4d6")
	_slab(b, bk, -1.75, 3.05, -1.35, 3.45, 0.09, PLAIN, red, 0.2, rust * 0.4, 0.0, red.darkened(0.2))
	_disc(b, bk, -1.55, 3.25, 0.145, 0.14, 14, PLAIN, gold.lightened(0.15), 0.4, rust * 0.6, 0.6)
	_disc(b, bk, -1.55, 3.25, 0.035, 0.16, 8, PLAIN, PALE.darkened(0.2), 0.4, 0.0, 0.6)
	_pipe(b, bk, [[-1.55, 3.44, 0.03], [-1.55, 4.15, 0.03]], 0.011, IRON, 5, 0.2)
	_fan(b, bk, 2.25, 2.95, 0.62, steel.lightened(0.12), 0.7 if not holy else 0.1, true, 0.4, rust * 0.7)
	if not holy:
		_wear(b, bk, 1.9, 1.95, 2.6, 2.96, RUN, Color(0.2, 0.13, 0.07, 0.5), 0.4)
	_meters(b, bk, -2.05, 2.95, steel.lightened(0.2), rust, 5)
	_downpipe(b, bk, 4.55, 3.9, steel, 8, rust)
	_downpipe(b, bk, -4.72, 3.9, steel, 8, rust)
	_wear(b, bk, -4.9, 0.46, 4.9, 1.0, SPLASH, runs, 0.3)
	if not holy:
		_wear(b, bk, 4.0, 0.46, 4.95, 1.3, MOSS, Color(0.2, 0.25, 0.1, 0.8), 0.3)
	# the left side: a window bricked up, a vent; the right: the same vent, the tie irons of the back wall
	var lf := _face("left", PS.W, PS.D)
	_card(_tool(b), lf, -2.75, 1.2, -1.55, 2.6, 0.008, BRICKED, brick, 0.3, 0.8 if not holy else 1.15)
	_slab(b, lf, -2.85, 1.12, -1.45, 1.2, 0.08, STONE, stone, 0.5)
	if not holy:
		_card(_tool(b), lf, -2.86, 2.6, -1.44, 2.81, 0.009, ARCH, wall.lightened(0.05), 0.2, 0.75)
	else:
		_slab(b, lf, -2.85, 2.6, -1.45, 2.77, 0.045, STONE, stone, 0.3)
	_louvre(b, lf, 3.0, 2.9, 0.6, 0.45, steel.lightened(0.15), rust, 0.3)
	_wear(b, lf, -3.9, 0.46, 3.9, 1.0, SPLASH, runs, 0.5)
	var rt := _face("right", PS.W, PS.D)
	_window(b, rt, -0.4, 1.45, 1.1, 1.1, 2112, shut, frame, 0.4, win)
	_cage(b, rt, -0.4, 1.45, 1.1, 1.1, gold)
	_louvre(b, rt, -2.6, 2.9, 0.6, 0.45, steel.lightened(0.15), rust, 0.8)
	_wear(b, rt, -3.9, 0.46, 3.9, 1.0, SPLASH, runs, 0.9)


# Bars standing before a window, let into the wall top and bottom, two flats across them.
static func _cage(b: Dictionary, f: Array, u: float, y: float, w: float, h: float, col: Color) -> void:
	var rust := 0.0 if col == GILT else 0.5
	var n := int(round(w / 0.15))
	for i in n + 1:
		var x := u - w * 0.5 + w * i / n
		_pipe(b, f, [[x, y - 0.02, 0.075], [x, y + h + 0.02, 0.075]], 0.0105, col, 5, rust, 0.5)
	for k: float in [0.18, 0.82]:
		_slab(b, f, u - w * 0.5 - 0.05, y + h * k - 0.018, u + w * 0.5 + 0.05, y + h * k + 0.018, 0.09, PLAIN, col, 0.3, rust, 0.5, Color(-1, 0, 0), "", 0.066)
		for sx: float in [-1.0, 1.0]:
			var e := u + sx * (w * 0.5 + 0.035)
			_slab(b, f, e - 0.016, y + h * k - 0.016, e + 0.016, y + h * k + 0.016, 0.068, PLAIN, col, 0.3, rust, 0.5, Color(-1, 0, 0), "")


# The forge: stone, iron and heat. Slits of light with iron shutters thrown back, the ash door under the chimney's
# breast, a chute for the coal, horseshoes nailed up for luck, the tie rods' ends.
static func _forge(b: Dictionary, look: int) -> void:
	var BF = load("res://scripts/brimstone_forge.gd")
	var pl: Dictionary = BF.pal(look)
	var holy: bool = pl["holy"]
	var dress: Color = pl["dress"]
	var dr := Color(minf(dress.r * 1.35, 0.95), minf(dress.g * 1.35, 0.94), minf(dress.b * 1.35, 0.92)) if not holy else dress
	var iron := Color(0.15, 0.14, 0.14) if not holy else GILT.darkened(0.1)
	var rust := 0.55 if not holy else 0.0
	var runs := Color(0.05, 0.045, 0.04, 0.5) if not holy else Color(GRIME, 0.16)
	var behind := EMBERS if not holy else CURTAIN + KEPT
	var bk: Array = [Vector3(BF.HCX, BF.FY, -BF.HD), Vector3.LEFT, Vector3.FORWARD]   # (its own middle; y from the slab)
	# two windows, their shutters folded back flat against the stone
	for u: float in [-3.45, 3.45]:
		_window(b, bk, u, 1.45, 0.95, 1.25, 2112, behind, iron, 0.47 + u * (0.01 if holy else 0.1), {"stone": dr, "surround": 0.13, "runs": runs})
		for sx: float in [-1.0, 1.0]:
			var e := u + sx * (0.475 + 0.15 + 0.27)
			_slab(b, bk, e - 0.25, 1.42, e + 0.25, 2.73, 0.05, BOARDS, (pl["truss"] as Color).lightened(0.05) if not holy else Color(0.62, 0.7, 0.8), e, 3.0, 1.0, iron)
			_strap(b, bk, _hook(e - sx * 0.02, 1.36, 0.05), 0.016, 0.075, iron, rust, 0.5, 0.045)
	var breast: Color = (pl["stone"] as Color).lerp(dr, 0.45)
	# the chimney's breast: three stepped courses, an ash door in it, its soot
	_slab(b, bk, -1.55, 0.0, 1.55, 2.0, 0.09, COURSED, breast, 0.2, 0.25, 0, Color(-1, 0, 0), "b")
	_slab(b, bk, -1.65, 2.0, 1.65, 2.14, 0.12, STONE, dr, 0.5)
	_slab(b, bk, -1.25, 2.14, 1.25, 2.9, 0.07, COURSED, breast, 0.7, 0.19, 0, Color(-1, 0, 0), "tb")
	_slab(b, bk, -1.33, 2.9, 1.33, 3.02, 0.1, STONE, dr, 0.9)
	_slab(b, bk, -0.52, 0.4, 0.52, 1.28, 0.125, PLAIN, iron, 0.4, rust, 0.5)
	_slab(b, bk, -0.42, 0.5, 0.42, 1.18, 0.15, BOARDS, iron.lightened(0.06), 0.8, 1.0, 0.0, iron)
	_slab(b, bk, -0.62, 1.28, 0.62, 1.52, 0.15, STONE, dr, 0.35)
	if not holy:
		_wear(b, bk, -0.75, 1.3, 0.75, 2.0, BLOOM, Color(0.02, 0.018, 0.016, 0.75), 0.3, 0.0945)
		_wear(b, bk, -1.0, 2.14, 1.0, 2.9, BLOOM, Color(0.02, 0.018, 0.016, 0.5), 0.8, 0.0745)
	# horseshoes in a row over the ash door
	for i in 5:
		_strap(b, bk, _shoe(-0.92 + i * 0.46, 1.76, 0.095), 0.034, 0.112, iron if holy or i != 3 else Color(0.4, 0.2, 0.1), rust, 0.6, 0.085)
	# the coal chute: an iron lid on a stone frame
	_slab(b, bk, 1.86, 0.1, 2.52, 0.95, 0.06, STONE, dr, 0.6, 0, 0, Color(-1, 0, 0), "b")
	_slab(b, bk, 1.93, 0.2, 2.45, 0.86, 0.085, BOARDS, iron, 0.1, 1.0, 0.0, iron)
	_wear(b, bk, 1.7, -0.02, 2.7, 0.8, SPLASH, Color(0.03, 0.028, 0.026, 0.8), 0.2, 0.0045)
	# the tie rods' ends
	for u: float in [-4.9, -1.95, 1.95, 4.9]:
		_disc(b, bk, u, 3.2, 0.17, 0.035, 14, PLAIN, iron, u + 6.0, rust, 0.5)
		_disc(b, bk, u, 3.2, 0.055, 0.07, 6, PLAIN, iron.lightened(0.12), 0.3, rust * 0.6, 0.6)
		for a in 4:
			var d := Vector2.from_angle(PI * 0.25 + a * PI * 0.5)
			_strap(b, bk, [Vector2(u, 3.2) + d * 0.05, Vector2(u, 3.2) + d * 0.3], 0.045, 0.05, iron, rust, 0.5)
	_wear(b, bk, -5.4, -0.02, 5.4, 0.7, SPLASH, runs, 0.5)
	# the long left side has nothing at all: two slits, a rack of old shoes, a vent
	var lf: Array = [Vector3(BF.HX0, BF.FY, 0.0), Vector3.BACK, Vector3.LEFT]
	for u: float in [-2.3, 1.3]:
		_window(b, lf, u, 1.45, 0.85, 1.25, 2112, behind, iron, 0.47 + u * (0.02 if holy else 0.2), {"stone": dr, "surround": 0.13, "runs": runs})
	_slab(b, lf, -1.25, 2.02, 0.3, 2.1, 0.05, BOARDS, (pl["truss"] as Color).lightened(0.05), 0.3, 1.0, 1.0)
	for i in 4:
		_strap(b, lf, _shoe(-1.05 + i * 0.38, 1.87, 0.085), 0.03, 0.03, iron if i != 1 else Color(0.36, 0.18, 0.1), rust, 0.6)
	_louvre(b, lf, 0.0, 3.6, 0.9, 0.7, iron.lightened(0.08), rust, 0.4, 13.0)
	_wear(b, lf, -3.9, -0.02, 3.0, 0.7, SPLASH, runs, 0.8)
	# and the wall over the yard
	var rt: Array = [Vector3(BF.HX1, BF.FY, 0.0), Vector3.FORWARD, Vector3.RIGHT]
	_window(b, rt, 1.6, 1.45, 0.85, 1.25, 2112, behind, iron, 0.45, {"stone": dr, "surround": 0.13, "runs": runs})
	_louvre(b, rt, 0.0, 3.6, 0.9, 0.7, iron.lightened(0.08), rust, 0.7, 13.0)
	for u: float in [-0.35, 3.3]:
		_strap(b, rt, [Vector2(u - 0.2, 2.98), Vector2(u + 0.2, 3.42)], 0.06, 0.035, iron, rust, 0.5)
		_strap(b, rt, [Vector2(u + 0.2, 2.98), Vector2(u - 0.2, 3.42)], 0.06, 0.05, iron, rust, 0.5)
		_disc(b, rt, u, 3.2, 0.05, 0.075, 6, PLAIN, iron.lightened(0.12), 0.3, rust * 0.6, 0.6)


# A horseshoe's line, its open end down, r across the branches.
static func _shoe(u: float, y: float, r: float) -> Array:
	var out := []
	for i in 9:
		var a := lerpf(-0.42, PI + 0.42, i / 8.0)
		out.append(Vector2(u + cos(a) * r * (1.0 if a > 0.0 and a < PI else 0.93), y + sin(a) * r * 1.12))
	return out


# The little hook that holds a shutter back.
static func _hook(u: float, y: float, r: float) -> Array:
	var out := [Vector2(u, y + r * 1.6)]
	for i in 6:
		var a := lerpf(0.0, -PI * 1.15, i / 5.0)
		out.append(Vector2(u - r * 0.6 + cos(a) * r * 0.6, y + sin(a) * r * 0.6))
	return out


# The laundromat (410 to spare on its fullest look): steam and lint. Frosted lights either side of the staff door, a lint
# trap's grille, the boiler's flue with its bloom, a detergent hatch, the meters.
static func _laundromat(b: Dictionary, look: int) -> void:
	var LM = load("res://scripts/laundromat.gd")
	var c: Dictionary = LM.pal(look, load("res://scripts/hollow_buildings.gd"))
	var hell := look == 0
	var holy := look == 3
	var stone: Color = (c["base"] as Color).lightened(0.16)
	var frame: Color = c["trim"] if look != 2 else Color("#4c4658")
	if hell:
		frame = Color("#4a3a35")
	var steel := ZINC if not hell else Color(0.3, 0.285, 0.28)
	var rust := 0.0 if holy else 0.5
	var runs := Color(GRIME, 0.14 if holy else 0.45)
	var behind := EMBERS + 10 if hell else (FROST + KEPT if holy else FROST)
	var bk := _face("back", LM.W, LM.D)
	for u: float in [-3.1, 2.55]:
		_window(b, bk, u, 1.55, 1.25, 1.0, 2121, behind, frame, u * 0.1 + 0.5, {"stone": stone, "runs": runs})
	_louvre(b, bk, 1.35, 2.75, 0.75, 0.55, steel.lightened(0.12), rust, 0.3)
	_wear(b, bk, 0.95, 1.65, 1.75, 2.76, RUN, Color(0.7, 0.72, 0.74, 0.2) if not holy else runs, 0.3)
	# the boiler's flue: a round plate and its short pipe turned up
	_disc(b, bk, -1.9, 2.6, 0.17, 0.03, 10, PLAIN, steel, 0.2, rust, 0.5)
	_pipe(b, bk, [[-1.9, 2.6, 0.0], [-1.9, 2.6, 0.13], [-1.9, 2.92, 0.13]], 0.07, steel.lightened(0.08), 7, rust, 0.6)
	_wear(b, bk, -2.4, 2.75, -1.4, 3.78, BLOOM, SOOT if not holy else Color(0.4, 0.38, 0.35, 0.25), 0.4)
	_slab(b, bk, 3.55, 0.75, 4.25, 1.45, 0.05, BOARDS, (c["door"] as Color).lightened(0.12), 0.2, 4.0, 1.0, c["door"])
	_louvre(b, bk, 0.0, 4.35, 0.85, 0.6, frame.lightened(0.06), rust * 0.6, 0.6, 13.0)
	_meters(b, bk, 1.25, 2.75, steel.lightened(0.2), rust, 4)
	for r: Array in [[-4.4, -0.72], [0.72, 4.4]]:   # (either side of the opening)
		_wear(b, bk, r[0], 0.46, r[1], 1.0, SPLASH, runs, 0.2)
	var lf := _face("left", LM.W, LM.D)
	for u: float in [-3.6, 0.4]:
		_window(b, lf, u, 1.55, 1.25, 1.0, 2121, behind, frame, u * 0.1 + 0.6, {"stone": stone, "runs": runs})
	_louvre(b, lf, -1.6, 2.7, 0.7, 0.5, steel.lightened(0.12), rust, 0.8)
	_wear(b, lf, -5.4, 0.46, 5.4, 1.0, SPLASH, runs, 0.6)
	if look == 2:   # (its roof was the plainest of the four: seams on both slopes)
		for sx: float in [-1.0, 1.0]:
			var lo := Vector3(sx * (LM.HW + LM.OH - 0.008), LM.Y_EDGE - (LM.OH - 0.008) * LM.PITCH_R, -sx * (-LM.HD - LM.OH + 0.02))
			var hi := Vector3(sx * 0.08, LM.Y_EDGE + (LM.HW - 0.08) * LM.PITCH_R, lo.z)
			var far := Vector3(0, 0, -2.0 * lo.z)
			_roof_skin(b, [lo, hi], [lo + far, hi + far], 0.45, LM.ROOF_COL[2], 0.12)


# The café: a round light in the vault's end, a kitchen window over a box of herbs, the range's extractor, a serving
# hatch with its shelf up, and the wall's own long curve of trim.
static func _cafe(b: Dictionary, look: int) -> void:
	var HC = load("res://scripts/halo_cafe.gd")
	var c: Dictionary = HC.pal(look, load("res://scripts/hollow_buildings.gd"))
	var hell: bool = c["hell"]
	var wall: Color = c["wall"]
	var stone: Color = (c["base"] as Color).lightened(0.05) if not hell else Color("#4a423e")
	var frame: Color = c["frame"] if not hell else Color("#4a3a35")
	var acc: Color = c["door"]
	var cl := 0.0 if hell else 0.85
	var steel := Color(0.78, 0.79, 0.8) if not hell else Color(0.3, 0.285, 0.28)
	var rust := 0.0 if not hell else 0.5
	var runs := Color(GRIME, 0.16 if not hell else 0.45)
	var bk := _face("back", HC.W, HC.D)
	# u = -x: the staff door at -2.6, its plate at -3.6; the range against this wall at 3.05
	_disc(b, bk, 0.0, 4.32, 0.44, 0.05, 20, OCULUS, c["coping"], 0.3, 0.86 if not hell else 0.3, EMBERS if hell else FROST, stone, STONE)
	_window(b, bk, 0.15, 1.4, 1.5, 1.25, 2112, EMBERS + 10 if hell else LACE + KEPT, frame, 0.23, {"stone": stone, "runs": runs, "surround": 0.1})
	if not hell:   # (herbs for the kitchen, in a painted box on the sill)
		_slab(b, bk, -0.6, 1.4, 0.9, 1.53, 0.13, PLAIN, acc, 0.3, 0.0, 0.0, acc.darkened(0.15), "", 0.02)
		_herbs(b, bk, -0.55, 0.85, 1.53, 0.08)
	_fan(b, bk, 3.05, 2.35, 0.66, steel, 0.8 if hell else 0.25, true, 0.2, rust * 0.7)
	_wear(b, bk, 2.7, 1.2, 3.4, 2.36, RUN, Color(0.2, 0.13, 0.07, 0.5 if hell else 0.22), 0.7)
	# the hatch
	_slab(b, bk, 1.38, 1.2, 2.32, 2.15, 0.045, BOARDS, acc, 0.4, 6.0, 2.0, acc.darkened(0.2))
	_slab(b, bk, 1.3, 1.1, 2.4, 1.2, 0.11, STONE, stone, 0.2, cl)
	_slab(b, bk, 1.3, 2.15, 2.4, 2.29, 0.06, STONE, stone, 0.4, cl)
	_meters(b, bk, -1.3, 3.65, steel.darkened(0.08), rust, 5)
	for r: Array in [[-3.9, -3.28], [-1.92, 3.9]]:   # (either side of the opening)
		_wear(b, bk, r[0], 0.46, r[1], 0.95, SPLASH, runs, 0.4)
	if hell:   # (its roof is near black: a skin of its own, so that its seams show)
		var a := []
		var e := []
		for p: Vector2 in HC.SR.vault_arc(-HC.HW - HC.OH + 0.01, HC.HW + HC.OH - 0.01, HC.VAULT_N * 2, HC.HW, HC.Y_EDGE, HC.RISE, 0.0):
			a.append(Vector3(p.x, p.y, -HC.HD - HC.OH + 0.014))
			e.append(Vector3(p.x, p.y, HC.HD - HC.T + 0.04))
		_roof_skin(b, a, e, 0.46, HC.ROOF_COL[2], 0.5)
	# the left side past its casement
	var lf := _face("left", HC.W, HC.D)
	_window(b, lf, -0.4, 1.35, 1.2, 1.25, 2112, EMBERS + 10 if hell else BLIND + KEPT, frame, 0.57, {"stone": stone, "runs": runs, "surround": 0.1})
	_louvre(b, lf, -2.6, 2.5, 0.6, 0.45, steel, rust, 0.3)
	_card(_tool(b), lf, -2.72, 0.6, -2.48, 0.74, 0.006, AIR, stone.darkened(0.2), 0.2)
	_wear(b, lf, -4.4, 0.46, 4.4, 0.95, SPLASH, runs, 0.8)


# A row of herbs: tufts of leaves leaning out of a box, each leaf two triangles, drawn from both sides.
static func _herbs(b: Dictionary, f: Array, u0: float, u1: float, y: float, d: float) -> void:
	var st := _tool(b)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	for i in 84:
		var u := lerpf(u0, u1, (i + rng.randf()) / 84.0)
		var a := rng.randf_range(-0.7, 0.7)
		var ln := rng.randf_range(0.09, 0.2)
		var lean := rng.randf_range(-0.02, 0.07)
		var foot := _p(f, u, y - 0.01, d + rng.randf_range(-0.03, 0.03))
		var tip := foot + (f[1] as Vector3) * sin(a) * ln + Vector3.UP * cos(a) * ln + (f[2] as Vector3) * lean
		var wd := (f[1] as Vector3) * cos(a) * 0.022 - Vector3.UP * sin(a) * 0.022
		var mid := foot.lerp(tip, 0.55)
		var col := Color(0.24, 0.42, 0.16).lerp(Color(0.45, 0.58, 0.28), rng.randf())
		var n := ((f[2] as Vector3) + Vector3.UP * 0.6).normalized()
		for tri: Array in [[foot, mid - wd, tip, 1.0], [foot, tip, mid + wd, 1.0], [foot, tip, mid - wd, -1.0], [foot, mid + wd, tip, -1.0]]:
			for v: Vector3 in tri.slice(0, 3):
				st.set_normal(n * float(tri[3]))
				st.set_uv(Vector2(0.5, 0.5))
				st.set_uv2(Vector2.ONE)
				st.set_color(col)
				st.set_custom(0, Color(PLAIN, 0.1, 0, 0))
				st.add_vertex(v)
