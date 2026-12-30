# The demon school's surfaces (demon_school.gd). SHELL draws what HollowBuildings' builder makes (Bld materials
# 600 and up: worn brick, the AI-made foundation stone, the hipped slate roof, plaster, floorboards, painted trim,
# dressed stone, the stairs, the wainscot); GLASS its grimy window glass; PARTS everything in the dressing.
# Colours are written as seen and turned linear once at the end (CLAUDE.md); the builder's vertex colours arrive
# linear, the dressing's as seen. One material per surface and look: no per-instance values anywhere.
extends RefCounted

const G = preload("res://scripts/stone_glsl.gd")
const WoodGrain = preload("res://scripts/wood_grain.gd")
const MossGL = preload("res://scripts/moss_glsl.gd")   # (Dec 14: fuzzy moss)

const NOISE := """
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.3 + 7.1) * 0.3 + vn(p * 5.1 + 3.3) * 0.15; }
vec3 bump_normal(vec3 nrm, vec3 vtx, float height, float px) {
	vec3 dpx = dFdx(vtx);
	vec3 dpy = dFdy(vtx);
	vec3 r1 = cross(dpy, nrm);
	vec3 r2 = cross(nrm, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	vec3 bent = abs(det) * nrm - grad * (1.0 - smoothstep(0.008, 0.03, px));
	return dot(bent, bent) > 0.0 ? normalize(bent) : nrm;
}
""" + G.LIB + WoodGrain.GLSL + MossGL.LIB

# Where things were burnt (the floors' scorch marks, the walls' soot plumes): building space, metres.
const SCORCH := """
const vec3 FLOOR_BURNS[7] = vec3[](vec3(1.9, 3.6, -3.9), vec3(-0.6, 3.6, 1.6), vec3(3.4, 3.6, 3.1), vec3(-3.2, 3.6, -2.8),
		vec3(2.6, 0.15, 2.2), vec3(-1.1, 0.15, -3.7), vec3(4.6, 3.6, -1.8));
const vec3 WALL_BURNS[5] = vec3[](vec3(5.75, 4.3, -3.7), vec3(-1.5, 4.0, -4.75), vec3(3.6, 1.0, -4.75), vec3(-5.75, 4.5, -3.0), vec3(5.75, 4.4, 3.4));
float floor_burn(vec3 p, out float ring) {
	float b = 0.0;
	ring = 0.0;
	for (int i = 0; i < 7; i++) {
		if (abs(p.y - FLOOR_BURNS[i].y) > 0.2) { continue; }
		vec2 d = p.xz - FLOOR_BURNS[i].xz;
		float r = 0.38 + 0.18 * h21(FLOOR_BURNS[i].xz);
		float a = atan(d.y, d.x);
		float rr = length(d) / r + 0.22 * (vn(vec2(a * 2.0, float(i))) - 0.5) + 0.12 * (vn(p.xz * 9.0) - 0.5);
		b = max(b, 1.0 - smoothstep(0.35, 1.0, rr));
		ring = max(ring, (1.0 - smoothstep(0.0, 0.12, abs(rr - 0.95))) * 0.6);
	}
	return b;
}
float wall_burn(vec3 p) {
	float b = 0.0;
	for (int i = 0; i < 5; i++) {
		vec3 d = p - WALL_BURNS[i];
		if (d.y < -0.5) { continue; }
		float spread = 0.25 + max(d.y, 0.0) * 0.45;
		float side = length(vec2(abs(WALL_BURNS[i].x) > 5.0 ? d.z : d.x, 0.0));
		float t = side / spread + 0.35 * (vn(vec2(side * 6.0, d.y * 3.0 + float(i))) - 0.5);
		b = max(b, (1.0 - smoothstep(0.3, 1.0, t)) * (1.0 - smoothstep(1.4, 2.6, d.y)) * smoothstep(-0.5, 0.0, d.y));
	}
	return b;
}
"""

const SHELL := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
uniform sampler2D found_c : filter_linear_mipmap, repeat_enable;
uniform sampler2D found_n : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 lp;
varying vec3 on;
""" + NOISE + SCORCH + """
void vertex() { lp = VERTEX; on = NORMAL; }

// one stone of the corners' quoins (or a dressed stone): q in metres on the face, id the block
vec3 stone_face(vec3 base, vec2 q, vec2 id, float d, float px, out float height) {
	float n = fbm(q * 3.0 + id * 1.7);
	float pit = smoothstep(0.62, 0.8, vn(q * 90.0)) * smoothstep(0.4, 0.6, vn(q * 6.0 + id));
	vec3 c = base * (0.78 + 0.3 * n) * (0.88 + 0.22 * h21(id));
	c *= 1.0 - 0.25 * pit;
	float cr = st_crack(q + id * 4.1, 3.0, 0.35, 0.004 + px * 0.4);
	c *= 1.0 - 0.55 * cr;
	float edge = smoothstep(0.004, 0.02, d);
	c *= 0.55 + 0.45 * edge;
	height = edge * 0.006 + n * 0.003 - pit * 0.002 - cr * 0.004;
	return c;
}

void fragment() {
	vec3 seen = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	vec3 col = seen;
	float rough = 0.9;
	float height = 0.0;
	float spec = 0.3;
	vec3 nrm_t = vec3(0.0);
	float px = max(fwidth(UV.x), fwidth(UV.y));
	if (detail) {
		vec2 q = UV;
		float n = fbm(q * 1.3);
		float fine = vn(q * 60.0) * 0.6 + vn(q * 140.0) * 0.4;
		if (mode == 0) {
			// brick, gone to seed: every brick its own firing, the mortar washed out of the joints in patches,
			// bricks missing outright here and there, stepped cracks down the joints, chips and blown faces, rain
			// runs and soot from the eaves, salts and damp and moss at the foot
			vec2 b = q / vec2(0.225, 0.075);
			float row = floor(b.y);
			b.x += 0.5 * mod(row, 2.0) + 0.07 * (h21(vec2(row, 3.0)) - 0.5);
			vec2 id = vec2(floor(b.x), row);
			vec2 fr = fract(b);
			float wob = (vn(q * 30.0) - 0.5) * 0.004;
			float d = min(min(fr.x, 1.0 - fr.x) * 0.225, min(fr.y, 1.0 - fr.y) * 0.075) + wob;
			float h = h21(id);
			float g = h21(id + 41.0);
			float k = h21(id + 87.0);
			float erode = smoothstep(0.5, 0.82, fbm(q * 1.1 + 5.0));
			float mw = 0.0045 + 0.005 * erode;
			vec3 br = seen * (0.68 + 0.5 * h);
			br = mix(br, br * vec3(0.55, 0.5, 0.55), step(0.78, g) * (0.4 + 0.6 * k));
			br = mix(br, br * vec3(1.18, 1.05, 0.86), step(0.86, k) * 0.7);
			br *= 0.8 + 0.2 * vn(q * vec2(26.0, 40.0)) + 0.16 * fine;
			float pit = smoothstep(0.72, 0.84, vn(q * 75.0));
			br *= 1.0 - 0.16 * pit;
			float face = smoothstep(mw, mw + 0.003 + px, d);
			vec2 cr = vec2(min(fr.x, 1.0 - fr.x) * 0.225, min(fr.y, 1.0 - fr.y) * 0.075);
			float cut = 0.035 * step(0.8, fract(k * 5.3 + (fr.x > 0.5 ? 0.5 : 0.0) + (fr.y > 0.5 ? 0.27 : 0.0))) - cr.x - cr.y + (fine - 0.5) * 0.012;
			float nb = smoothstep(0.0, 0.003, cut);
			br = mix(br, seen * vec3(0.95, 0.8, 0.7) * 0.7, nb * 0.75);
			float spall = step(0.93, g) * smoothstep(0.3, 0.5, vn(q * 22.0 + h * 9.0)) * face;
			br = mix(br, seen * vec3(1.05, 0.82, 0.7) * (0.5 + 0.4 * vn(q * 45.0)), spall);
			height = face * 0.006 - pit * 0.0015 - nb * 0.005 + fine * 0.001 - spall * 0.006;
			if (h > 0.93 && px < 0.02) {
				float c = st_crack(q + id * 3.1, 7.0, 0.5, 0.004 + px * 0.4);
				br *= 1.0 - 0.65 * c * face;
				height -= c * 0.004;
			}
			vec3 mortar = vec3(0.5, 0.48, 0.44) * (0.7 + 0.32 * fine) * (0.8 + 0.25 * n);
			mortar *= 1.0 - 0.45 * erode * smoothstep(0.0, 0.006, abs(d));
			col = mix(mortar, br, face);
			height -= (1.0 - face) * erode * 0.006;
			// a brick gone: the one behind it shows, dark, with the mortar bed broken round the hole
			float patch = smoothstep(0.62, 0.86, fbm(id * vec2(0.07, 0.21) + 11.0));
			float gone = step(1.0 - (0.003 + 0.16 * patch), h21(id + 13.0)) * step(0.3, lp.y);
			if (gone > 0.5) {
				float rim = smoothstep(0.0, 0.012, d - 0.004 * (vn(q * 80.0) - 0.5));
				col = mix(mortar * 0.6, seen * 0.22 * (0.7 + 0.5 * fine), rim);
				height = -0.03 * rim;
			}
			// stepped cracks down the joints (and through the odd brick on the way)
			vec2 cc = floor(q / vec2(2.7, 2.3));
			vec2 ch = st_h2(cc + 5.0);
			if (ch.x < 0.5) {
				vec2 o = (cc + vec2(0.2 + 0.6 * ch.y, 0.55 + 0.35 * ch.x)) * vec2(2.7, 2.3);
				vec2 dir = normalize(vec2(ch.y > 0.5 ? 1.0 : -1.0, -1.1 - ch.x));
				vec2 rel = q - o;
				float t = dot(rel, dir);
				float ln = 0.7 + 1.3 * h21(cc + 3.0);
				float perp = abs(rel.x * dir.y - rel.y * dir.x);
				float wid = 0.07 + 0.04 * vn(q * 6.0);
				float on_line = step(0.0, t) * step(t, ln) * (1.0 - smoothstep(wid * 0.7, wid, perp));
				float gap = on_line * (1.0 - smoothstep(mw - 0.001, mw + 0.004, d));
				float thru = on_line * st_crack(q * 1.3, 6.0, 0.8, 0.003 + px * 0.4) * step(0.7, h21(id + 5.0));
				col = mix(col, vec3(0.03, 0.025, 0.025), max(gap * 0.95, thru * 0.8));
				height -= max(gap, thru) * 0.008;
			}
			// the corners' quoins: dressed stone, long and short in turn
			float corner = 9.0;
			float cy = lp.y;
			if (abs(on.z) > 0.5 && abs(lp.z) > 4.97) { corner = 6.0 - abs(lp.x); }
			if (abs(on.x) > 0.5 && abs(lp.x) > 5.97) { corner = 5.0 - abs(lp.z); }
			float qrow = floor((cy - 0.6) / 0.3);
			float qw = (mod(qrow, 2.0) < 0.5) ? 0.46 : 0.3;
			if (corner < qw && cy > 0.6 && cy < 6.55) {
				vec2 qq = vec2(corner, cy);
				float qd = min(min(qw - corner, fract((cy - 0.6) / 0.3) * 0.3), (1.0 - fract((cy - 0.6) / 0.3)) * 0.3);
				float hh;
				col = stone_face(vec3(0.42, 0.4, 0.37) * (seen.r > 0.3 ? 1.25 : 1.0), qq * 2.0, vec2(qrow, sign(lp.x) + sign(lp.z) * 3.0), qd, px, hh);
				height = hh;
			}
			// grime over everything: a century of coal smoke, darker in drifts, streaked down by the rain
			float grime = fbm(vec2(q.x * 0.35, lp.y * 0.5) + 40.0);
			col *= 0.62 + 0.3 * smoothstep(0.25, 0.75, grime);
			float streak = smoothstep(0.55, 0.85, vn(vec2(q.x * 9.0, lp.y * 0.12 + 3.0))) * smoothstep(0.3, 0.7, vn(vec2(q.x * 1.7, 9.0)));
			col *= 1.0 - 0.35 * streak;
			// weather: rain runs and soot under the eaves, rust running from the window bars, salts, damp and moss
			float run = smoothstep(0.5, 0.85, vn(vec2(q.x * 3.1, q.y * 0.3))) * smoothstep(4.0, 6.9, lp.y);
			col *= 1.0 - 0.38 * run;
			float soot = smoothstep(0.35, 0.8, fbm(vec2(q.x * 0.7, lp.y * 0.6))) * smoothstep(5.2, 6.9, lp.y);
			col *= 1.0 - 0.5 * soot;
			float rust = smoothstep(0.72, 0.9, vn(vec2(q.x * 5.0 + 3.0, q.y * 0.22))) * smoothstep(0.4, 0.9, vn(vec2(q.x * 0.9, 2.0)));
			col = mix(col, vec3(0.32, 0.14, 0.06) * (0.7 + 0.5 * fine), rust * 0.45);
			float salt = smoothstep(0.68, 0.86, fbm(q * 0.8 + 17.0)) * smoothstep(0.35, 0.75, fine) * smoothstep(0.6, 1.4, lp.y) * (1.0 - smoothstep(2.4, 3.2, lp.y));
			col = mix(col, vec3(0.72, 0.7, 0.66), salt * 0.4 * face);
			float damp = 1.0 - smoothstep(0.5, 1.4 + 0.5 * vn(vec2(q.x * 1.3, 5.0)), lp.y);
			col = mix(col, col * vec3(0.45, 0.55, 0.42), damp * 0.55);
			float moss = smoothstep(0.6, 0.85, fbm(q * 2.5 + 30.0)) * damp * (1.0 - face * 0.6);
			float mzh;   // (Dec 14: fuzzy, moss_glsl.gd)
			vec4 mzf = moss_fuzz(q, moss, px, vec3(0.1, 0.16, 0.06), vec3(0.2, 0.28, 0.11), mzh);
			col = mix(col, mzf.rgb, mzf.a * 0.8);
			vec2 gash = st_gash(q * 0.8 + 9.0);
			col *= 1.0 - 0.35 * gash.x;
			height -= gash.x * 0.003;
			rough = mix(0.9, 0.97, 1.0 - face);
		} else if (mode == 1) {
			// the foundation: the AI-made stone, a metre and a half to a copy; its top weathered and mossy
			vec2 tq = (abs(on.y) > 0.5) ? lp.xz : q;
			vec3 tc = texture(found_c, tq / 1.6).rgb;
			vec3 tn = texture(found_n, tq / 1.6).rgb * 2.0 - 1.0;
			col = tc * seen * 2.1;
			float damp = 1.0 - smoothstep(0.0, 0.5, lp.y);
			col = mix(col, col * vec3(0.55, 0.62, 0.48), damp * 0.6);
			float moss = smoothstep(0.62, 0.85, fbm(tq * 2.0 + 4.0)) * (damp * 0.7 + step(0.5, on.y) * 0.6);
			float mzh;   // (Dec 14: fuzzy, moss_glsl.gd)
			vec4 mzf = moss_fuzz(tq, moss, max(fwidth(tq.x), fwidth(tq.y)), vec3(0.1, 0.15, 0.06), vec3(0.18, 0.25, 0.1), mzh);
			col = mix(col, mzf.rgb, mzf.a * 0.7);
			nrm_t = tn;
			rough = 0.92;
		} else if (mode == 2) {
			if (on.y > 0.3) {
				// slates on a hipped roof: courses parallel to each eave, every slate its own; some slipped, some
				// cracked across, a few gone (the battens and the felt show), moss along the lower edges, the
				// whole roof gone patchy dark where the chimney smokes
				vec2 dn = normalize(on.xz);
				float s = dot(lp.xz, dn);
				float a = dot(lp.xz, vec2(-dn.y, dn.x));
				vec2 sq = vec2(a, -s * 1.28);
				vec2 cs = vec2(0.3, 0.2);
				vec2 g = sq / cs;
				float row = floor(g.y);
				g.x += 0.5 * mod(row, 2.0) + 0.1 * (h21(vec2(row, 7.0)) - 0.5);
				vec2 id = floor(g);
				vec2 f = fract(g);
				float slip = (h21(id + 31.0) > 0.9) ? 0.18 : 0.0;
				f.y = fract(g.y + slip);
				float gapx = min(f.x, 1.0 - f.x) * cs.x;
				float lower = f.y * cs.y;   // (0 at the slate's lower edge)
				vec3 sc = seen * (0.6 + 0.55 * h21(id + 1.9)) * (0.82 + 0.3 * fine);
				sc = mix(sc, sc * vec3(0.7, 0.75, 0.9), step(0.8, h21(id + 4.0)) * 0.6);
				float gone = step(h21(id + 7.7), 0.025 + 0.22 * smoothstep(0.6, 0.85, fbm(id * 0.13 + 3.0)));
				float crack = (1.0 - smoothstep(0.003, 0.012, abs(f.y - 0.3 - 0.4 * h21(id + 61.0) - (f.x - 0.5) * (h21(id + 71.0) - 0.5)))) * step(0.82, h21(id + 51.0));
				float joint = 1.0 - smoothstep(0.002, 0.006 + px, gapx);
				float edge = 1.0 - smoothstep(0.0, 0.025, lower);
				sc *= 1.0 - 0.6 * joint;
				sc *= 1.0 - 0.5 * edge;
				sc *= 1.0 - 0.7 * crack;
				float moss = smoothstep(0.55, 0.8, fbm(sq * 0.9 + 2.0)) * (1.0 - smoothstep(0.0, 0.07, lower));
				float mzh;   // (Dec 14: fuzzy, moss_glsl.gd)
				vec4 mzf = moss_fuzz(sq, moss, max(fwidth(sq.x), fwidth(sq.y)), vec3(0.12, 0.17, 0.06), vec3(0.22, 0.29, 0.11), mzh);
				moss = mzf.a;
				sc = mix(sc, mzf.rgb, moss * 0.85);
				float lich = smoothstep(0.75, 0.82, vn(sq * 14.0 + id)) * step(0.6, h21(id + 9.0));
				sc = mix(sc, vec3(0.62, 0.6, 0.42), lich * 0.6);
				float bat = 1.0 - smoothstep(0.015, 0.03, abs(fract(sq.y / 0.2) - 0.5) * 0.2);
				vec3 hole = mix(vec3(0.03, 0.025, 0.025), vec3(0.24, 0.16, 0.1) * (0.6 + 0.5 * fine), bat);
				col = mix(sc, hole, gone);
				float soot = smoothstep(0.4, 0.85, fbm(lp.xz * 0.35 + 6.0));
				col *= 1.0 - 0.3 * soot;
				height = (0.008 * f.y + 0.002 * fine - joint * 0.004 - crack * 0.004) * (1.0 - gone) - gone * 0.02;
				rough = mix(0.72, 0.9, moss);
				spec = 0.4;
			} else if (on.y < -0.3) {
				// under the eaves: boards, the paint long gone, rot along the joints
				float fy = fract(q.y / 0.14);
				float gap = 1.0 - smoothstep(0.0, 0.06, min(fy, 1.0 - fy));
				vec3 wg = wood_grain(vec2(q.x, q.y), 0.9);
				col = vec3(0.2, 0.16, 0.13) * wg.x * (0.8 + 0.3 * h21(vec2(floor(q.y / 0.14), 2.0)));
				float paint = smoothstep(0.45, 0.6, fbm(q * 2.0 + 3.0));
				col = mix(col, vec3(0.32, 0.3, 0.28) * (0.8 + 0.3 * fine), paint * 0.7);
				col *= 1.0 - 0.8 * gap;
				height = -gap * 0.004 + wg.y;
			} else {
				vec3 wg = wood_grain(vec2(q.x, q.y * 3.0), 0.9);
				col = vec3(0.17, 0.13, 0.11) * wg.x;
				height = wg.y;
			}
		} else if (mode == 3) {
			// plaster in an old classroom paint, peeling: bare plaster under the flakes and the brick behind where
			// the plaster has come away; tide marks from leaks; scuffs low down; soot where things were burnt
			float tr = vn(q * vec2(3.0, 7.0) + vn(q * 2.0) * 2.0);
			col *= 0.9 + 0.08 * tr + 0.06 * n;
			float peel = fbm(q * 1.6 + 8.0) + 0.08 * (fine - 0.5);
			float bare = smoothstep(0.7, 0.705, peel);
			float lift = smoothstep(0.685, 0.705, peel) * (1.0 - bare);
			col = mix(col, vec3(0.74, 0.7, 0.62) * (0.85 + 0.2 * fine), bare);
			col *= 1.0 - 0.35 * lift;
			float holed = smoothstep(0.8, 0.805, peel + 0.1 * vn(q * 7.0));
			if (holed > 0.0) {
				vec2 bq = q / vec2(0.225, 0.075);
				bq.x += 0.5 * mod(floor(bq.y), 2.0);
				vec2 bf = fract(bq);
				float bd = min(min(bf.x, 1.0 - bf.x) * 0.225, min(bf.y, 1.0 - bf.y) * 0.075);
				vec3 bc = vec3(0.3, 0.15, 0.11) * (0.7 + 0.5 * h21(floor(bq)));
				col = mix(col, mix(vec3(0.5, 0.47, 0.42), bc, smoothstep(0.004, 0.007, bd)), holed);
			}
			float c = st_crack(q + 3.0, 0.8, 0.3, 0.003 + px * 0.45) * smoothstep(0.45, 0.6, vn(q * 0.6 + 12.0));
			col *= 1.0 - 0.5 * c;
			float tide = fbm(vec2(q.x * 0.9, lp.y * 0.6) + 20.0);
			float leak = smoothstep(0.55, 0.75, tide) * smoothstep(1.2, 0.0, mod(lp.y, 3.45) > 2.0 ? 3.45 - mod(lp.y, 3.45) : 9.0);
			col = mix(col, col * vec3(0.78, 0.68, 0.5), leak * 0.6);
			float scuff = (1.0 - smoothstep(0.4, 1.3, mod(lp.y - 0.15, 3.45))) * smoothstep(0.5, 0.75, vn(vec2(q.x * 2.0, q.y * 6.0) + 3.0));
			col *= 1.0 - 0.18 * scuff;
			float burn = wall_burn(lp);
			col = mix(col, vec3(0.05, 0.04, 0.035), burn * 0.85);
			col = mix(col, vec3(0.3, 0.12, 0.04), burn * (1.0 - burn) * 1.2);
			vec2 gash = st_gash(q * 1.4 + 2.0);
			col *= 1.0 - 0.4 * gash.x;
			height = tr * 0.0012 - c * 0.002 - lift * 0.0005 + (1.0 - bare) * 0.0008 - holed * 0.006 - gash.x * 0.002;
			rough = 0.93;
		} else if (mode == 4) {
			if (on.y > 0.5) {
				// floorboards: dark old oak, worn pale down the middle of the aisles, nailed, burnt in places
				vec2 fq = lp.xz;
				float bw = 0.14;
				float br = floor(fq.y / bw);
				float bl = 1.2 + 1.2 * h21(vec2(br, 1.0));
				float bx = fq.x / bl + h21(vec2(br, 2.0)) * 3.0;
				vec2 bid = vec2(floor(bx), br);
				float fy = fract(fq.y / bw);
				float fx = fract(bx);
				vec3 wg = wood_grain(vec2(fq.x + h21(bid) * 9.0, fq.y * 1.0 + h21(bid + 2.0)), 0.75);
				col = seen * (0.72 + 0.4 * h21(bid + 4.0)) * wg.x;
				float seam = 1.0 - smoothstep(0.0, 0.03, min(fy, 1.0 - fy));
				float butt = 1.0 - smoothstep(0.0, 0.004 / bl, min(fx, 1.0 - fx));
				col *= 1.0 - 0.75 * max(seam, butt);
				float worn = smoothstep(0.45, 0.8, fbm(fq * 0.5 + 3.0));
				col = mix(col, col * 1.35 + vec3(0.03, 0.025, 0.02), worn * 0.45);
				vec2 nail = vec2(fract(bx) * bl, fy * bw);
				float nl = 1.0 - smoothstep(0.003, 0.006, min(length(nail - vec2(0.04, bw * 0.5)), length(nail - vec2(bl - 0.04, bw * 0.5))));
				col = mix(col, vec3(0.05, 0.05, 0.06), nl);
				float ring;
				float burn = floor_burn(lp, ring);
				col = mix(col, vec3(0.025, 0.02, 0.02) * (0.6 + 0.8 * fine), burn);
				col = mix(col, vec3(0.28, 0.1, 0.03), ring * (1.0 - burn));
				float grime = smoothstep(0.55, 0.8, fbm(fq * 1.7 + 9.0));
				col *= 1.0 - 0.25 * grime;
				height = wg.y - max(seam, butt) * 0.004 - burn * 0.002 + nl * 0.0005;
				rough = mix(0.62, 0.85, worn) + burn * 0.1;
				spec = 0.35;
			} else if (on.y < -0.5) {
				// a ceiling: yellowed plaster, rings where the roof leaked, cracks, a cobwebby grey round the edges
				col = vec3(0.6, 0.56, 0.48) * (0.88 + 0.12 * n + 0.05 * fine);
				float t = fbm(lp.xz * 0.45 + 9.0);
				float stain = smoothstep(0.55, 0.7, t);
				float tide = (1.0 - smoothstep(0.0, 0.02, abs(t - 0.62))) * 0.6 + (1.0 - smoothstep(0.0, 0.015, abs(t - 0.68))) * 0.5;
				col = mix(col, col * vec3(0.8, 0.7, 0.52), stain * 0.4);
				col *= 1.0 - 0.18 * tide;
				float c = st_crack(lp.xz + 7.0, 0.7, 0.35, 0.003 + px * 0.45);
				col *= 1.0 - 0.5 * c;
				float wall = min(5.75 - abs(lp.x), 4.75 - abs(lp.z));
				col *= 0.7 + 0.3 * smoothstep(0.0, 0.6, wall);
				height = n * 0.002 - c * 0.002;
				rough = 0.95;
			} else {
				vec3 wg = wood_grain(vec2(q.x, q.y * 4.0), 0.6);
				col = vec3(0.2, 0.14, 0.1) * wg.x;
				height = wg.y;
			}
		} else if (mode == 5) {
			// painted woodwork, the paint cracked and flaking off to grey wood
			float gr = vn(vec2(q.x * 1.6, q.y * 70.0)) * 0.6 + vn(vec2(q.x * 5.0, q.y * 190.0)) * 0.4;
			float chip = smoothstep(0.7, 0.74, vn(q * vec2(7.0, 19.0)) * 0.7 + fine * 0.3) * smoothstep(0.45, 0.65, vn(q * 1.3 + 8.0));
			float craze = 1.0 - smoothstep(0.0, 0.05, abs(vn(q * vec2(40.0, 9.0)) - 0.5));
			col *= (0.85 + 0.15 * gr) * (0.85 + 0.2 * n);
			col *= 1.0 - 0.25 * craze * smoothstep(0.4, 0.7, n);
			col = mix(col, vec3(0.28, 0.24, 0.2) * (0.7 + 0.5 * gr), chip);
			col = mix(col, col * 0.6, smoothstep(0.55, 0.85, vn(q * vec2(0.8, 3.0) + 21.0)) * 0.5);
			rough = mix(0.6, 0.92, chip);
			height = gr * 0.0011 - chip * 0.0015 - craze * 0.0006;
		} else if (mode == 7) {
			// dressed stone: sills, lintels, string course, cornice. Pitted, cracked, soot-streaked, mossy on top
			vec2 sq = (abs(on.y) > 0.5) ? lp.xz : q;
			float hh;
			vec2 id = floor(sq / vec2(0.9, 0.3));
			vec2 sf = fract(sq / vec2(0.9, 0.3));
			float d = min(min(sf.x, 1.0 - sf.x) * 0.9, 1.0);
			col = stone_face(seen, sq, id, d, px, hh);
			height = hh;
			float soot = smoothstep(0.5, 0.85, vn(vec2(sq.x * 4.0, sq.y * 0.4)));
			col *= 1.0 - 0.35 * soot;
			col = mix(col, vec3(0.14, 0.2, 0.08), smoothstep(0.6, 0.85, fbm(sq * 3.0)) * step(0.5, on.y) * 0.7);
			rough = 0.88;
		} else if (mode == 8) {
			if (on.y > 0.5) {
				// treads: worn into a dip down the middle, the nosing rounded off pale
				vec3 wg = wood_grain(vec2(lp.x * 1.0 + lp.z * 3.0, lp.z * 1.0), 0.7);
				col = seen * wg.x;
				float mid = 1.0 - smoothstep(0.15, 0.5, abs(lp.x + 5.1));
				col = mix(col, col * 1.45 + vec3(0.04, 0.03, 0.02), mid * 0.5);
				float gum = (1.0 - smoothstep(0.012, 0.016, length(fract(lp.xz * vec2(1.3, 1.9) + vec2(0.3, 0.6)) - 0.5))) * step(0.92, h21(floor(lp.xz * vec2(1.3, 1.9) + vec2(0.3, 0.6))));
				col = mix(col, vec3(0.65, 0.25, 0.4), gum);
				height = wg.y;
				rough = 0.7;
			} else if (abs(on.z) > 0.5) {
				// risers: painted oxblood, kicked black at the toe
				col = vec3(0.24, 0.05, 0.05) * (0.8 + 0.3 * n);
				float kick = (1.0 - smoothstep(0.02, 0.09, fract((lp.y - 0.15) / 0.19167) * 0.19167)) * smoothstep(0.4, 0.7, vn(lp.xy * 9.0));
				col = mix(col, vec3(0.03), kick * 0.8);
				float chip = smoothstep(0.72, 0.76, vn(lp.xy * vec2(9.0, 30.0)) * 0.7 + fine * 0.3);
				col = mix(col, vec3(0.3, 0.22, 0.15), chip);
			} else {
				// the stringer's side: dark panelling
				vec2 pq = vec2(lp.z, lp.y);
				vec2 pc = fract(pq / vec2(0.9, 0.7));
				float frame = 1.0 - smoothstep(0.06, 0.08, min(min(pc.x, 1.0 - pc.x) * 0.9, min(pc.y, 1.0 - pc.y) * 0.7));
				vec3 wg = wood_grain(vec2(pq.y, pq.x), 0.5);
				col = vec3(0.16, 0.09, 0.07) * wg.x * (1.0 + 0.25 * frame);
				height = frame * 0.004 + wg.y;
			}
		} else if (mode == 9) {
			// the wainscot: tongue-and-groove boards, dark varnish gone treacly, kicked and gouged low down
			float bx = q.x / 0.095;
			float fx = fract(bx);
			vec2 bid = vec2(floor(bx), floor(lp.y / 3.45));
			vec3 wg = wood_grain(vec2(lp.y + h21(bid) * 7.0, q.x * 2.0), 0.55);
			col = seen * (0.8 + 0.35 * h21(bid)) * wg.x;
			float bead = 1.0 - smoothstep(0.0, 0.08, min(fx, 1.0 - fx));
			float bead2 = 1.0 - smoothstep(0.0, 0.04, abs(fx - 0.5));
			col *= 1.0 - 0.6 * bead - 0.25 * bead2;
			float kick = (1.0 - smoothstep(0.1, 0.4, mod(lp.y - 0.15, 3.45))) * smoothstep(0.5, 0.7, vn(q * vec2(4.0, 12.0)));
			col = mix(col, col * 0.5, kick);
			vec2 gash = st_gash(q * 1.1 + 5.0);
			col = mix(col, vec3(0.5, 0.36, 0.22), gash.x * 0.8);
			if (on.y > 0.5) { col = seen * 0.9 * wg.x; }
			height = wg.y - bead * 0.003 - bead2 * 0.001 - gash.x * 0.002;
			rough = 0.55;
			spec = 0.4;
		}
	} else {
		col *= 0.8;
		if (mode == 1) { col = seen * 0.9; }
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	if (detail) {
		if (mode == 1) {
			// (the stone's own normal map, turned onto the face)
			vec3 t = normalize(cross(NORMAL, abs(NORMAL.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
			vec3 bt = cross(NORMAL, t);
			NORMAL = normalize(NORMAL * nrm_t.z + t * nrm_t.x * 1.4 - bt * nrm_t.y * 1.4);
		} else {   // (for every pixel, the flat ones too: where only some of a 2 x 2 block took slopes, lines broke into dashes)
			NORMAL = bump_normal(NORMAL, VERTEX, height, px);
		}
	}
}
"""

# Window glass, closed for good: grimy, cracked, streaked; you can see in, dimly.
const GLASS := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, diffuse_burley;
uniform bool detail = true;
varying vec3 lp;
""" + NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 seen = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	vec2 q = UV;
	float px = max(fwidth(q.x), fwidth(q.y));
	float grime = fbm(q * 2.2 + 3.0);
	float streak = smoothstep(0.5, 0.8, vn(vec2(q.x * 14.0, q.y * 1.2)));
	float a = 0.42 + 0.45 * smoothstep(0.3, 0.8, grime) + 0.1 * streak;
	vec3 col = mix(seen, vec3(0.24, 0.22, 0.17), smoothstep(0.35, 0.85, grime));
	float c = detail ? st_crack(q + 31.0, 2.2, 0.45, 0.0025 + px * 0.5) * step(0.45, vn(q * 0.7 + 5.0)) : 0.0;
	col = mix(col, vec3(0.85, 0.85, 0.8), c * 0.7);
	a = max(a, c * 0.9);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ALPHA = clamp(a, 0.0, 0.95);
	ROUGHNESS = mix(0.12, 0.6, grime);
	SPECULAR = 0.6;
}
"""

# The dressing: one shader, `mode` the stuff (vertex alpha a hint within it).
const PARTS := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
uniform int mode = 0;
uniform bool detail = true;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
varying vec3 lp;
""" + NOISE + """
// The possessed chair upstairs (demon_school_plan.gd FLOATING; F2 the upper floor's top): everything over the floor in
// its box bobs and sways, its chains stretching from the floor bolts (Dec 9, Ted's note 19707).
const vec3 FLOAT_AT = vec3(2.55, 4.65, -1.6);
const float FLOOR_UP = 3.6;

// Claw marks dragged across a blackboard: m and a..b in metres on the board (v down), four claws spreading.
float claws(vec2 m, vec2 a, vec2 b, float gap, float pxm, out float core) {
	vec2 ab = b - a;
	float len = length(ab);
	vec2 dir = ab / len;
	vec2 nrm = vec2(-dir.y, dir.x);
	vec2 r = m - a;
	float t = dot(r, dir) / len;
	core = 0.0;
	if (t < -0.02 || t > 1.02) { return 0.0; }
	float s = dot(r, nrm) - sin(clamp(t, 0.0, 1.0) * 3.14159) * len * 0.07;
	float res = 0.0;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float tt = clamp((t - 0.05 * abs(fi - 1.5)) / (1.0 - 0.1 * abs(fi - 1.5)), 0.0, 1.0);
		float off = (fi - 1.5) * gap * (0.75 + 0.5 * t) + (h21(vec2(fi, 3.0)) - 0.5) * gap * 0.3;
		float w = 0.0065 * sqrt(max(sin(tt * 3.14159), 0.0)) * (0.6 + 0.7 * vn(vec2(t * 23.0, fi * 5.0)));
		float d = abs(s - off);
		res = max(res, 1.0 - smoothstep(w, w + pxm, d));
		core = max(core, 1.0 - smoothstep(w * 0.3, w * 0.3 + pxm, d));
	}
	return res;
}

void vertex() {
	lp = VERTEX;
	if (mode == 2 && UV.x > 500.0) {
		// a clock hand (Ted: "slowly going backwards"): it turns backwards about the wall's normal (z: the clock is on
		// the back wall, facing +z) round its pivot in UV - (1000, 0); vertex alpha says which hand: 0.25 the hour,
		// 0.5 the minute (once round in ten minutes), 0.75 the second hand (ticking back once a second)
		vec2 pv = vec2(UV.x - 1000.0, UV.y);
		float a = COLOR.a < 0.4 ? TIME * TAU / 7800.0 : (COLOR.a < 0.6 ? TIME * TAU / 600.0 : floor(TIME) * TAU / 60.0);
		float c = cos(a);
		float s = sin(a);
		vec2 d = VERTEX.xy - pv;
		VERTEX.xy = pv + vec2(c * d.x - s * d.y, s * d.x + c * d.y);
		NORMAL.xy = vec2(c * NORMAL.x - s * NORMAL.y, s * NORMAL.x + c * NORMAL.y);
	} else if (mode == 11 && UV.x > 500.0) {
		// the apple's worm: UV.x - 1000 how far along it (0 in the apple), UV.y its sideways heading in xz. Now and then
		// (a couple of seconds in every seven) it wiggles, the tip most
		float t = UV.x - 1000.0;
		float ph = UV.y;
		float cyc = mod(TIME + ph * 3.7, 7.0);
		float on = smoothstep(0.0, 0.4, cyc) * (1.0 - smoothstep(1.8, 2.6, cyc));
		float w = sin(TIME * 8.0 - t * 5.0) * on;
		VERTEX += (vec3(cos(ph), 0.0, sin(ph)) * w * 0.008 + vec3(0.0, sin(TIME * 5.0 + ph) * on * 0.003, 0.0)) * t * t;
	}
	vec3 fd = VERTEX - FLOAT_AT;
	if (abs(fd.x) < 0.65 && abs(fd.z) < 0.65 && VERTEX.y > FLOOR_UP + 0.02 && VERTEX.y < FLOAT_AT.y + 1.1) {
		float wgt = smoothstep(FLOOR_UP + 0.35, FLOOR_UP + 0.95, VERTEX.y);
		VERTEX.y += wgt * 0.045 * sin(TIME * 1.3);
		VERTEX.x += wgt * 0.012 * sin(TIME * 0.7 + 1.0);
		VERTEX.z += wgt * 0.01 * sin(TIME * 0.9 + 2.0);
	}
}
void fragment() {
	vec3 seen = COLOR.rgb;
	vec3 col = seen;
	vec3 emit = vec3(0.0);
	float rough = 0.8;
	float metal = 0.0;
	float spec = 0.4;
	float height = 0.0;
	vec2 q = UV;
	float px = max(fwidth(q.x), fwidth(q.y));
	float n = fbm(lp.xz * 3.0 + lp.y * 2.0);
	float fine = vn(lp.xy * 90.0 + lp.z * 37.0);
	if (mode == 0) {
		// paint: scuffed, a little chipped at random
		col *= 0.88 + 0.18 * n;
		if (detail) {
			float chip = smoothstep(0.78, 0.82, vn(lp.xy * 21.0 + lp.z * 13.0) * 0.7 + fine * 0.3);
			col = mix(col, col * 0.45 + vec3(0.05), chip);
		}
		rough = 0.7;
	} else if (mode == 1) {
		// wood: the grain along the face's u; vertex alpha under 0.5 = weathered grey boards
		vec3 wg = wood_grain(q * vec2(1.0, 1.0) + vec2(lp.y * 0.3, 0.0), COLOR.a < 0.5 ? 0.95 : 0.35);
		col = seen * wg.x;
		if (COLOR.a < 0.5) { col = mix(col, vec3(0.34, 0.32, 0.3) * wg.x, 0.5); }
		float gouge = detail ? st_gash(q * 2.0 + lp.xz).x : 0.0;
		col = mix(col, col * 1.6 + 0.05, gouge * 0.7);
		height = wg.y - gouge * 0.0015;
		rough = wg.z * (COLOR.a < 0.5 ? 1.0 : 0.7);
	} else if (mode == 2) {
		// iron: dark, rust coming through in patches
		float rust = smoothstep(0.55, 0.8, fbm(lp.xy * 7.0 + lp.z * 5.0));
		col = mix(seen * (0.8 + 0.3 * fine), vec3(0.3, 0.13, 0.05) * (0.6 + 0.6 * fine), rust * 0.75);
		metal = mix(0.55, 0.0, rust);
		rough = mix(0.42, 0.95, rust);
		height = rust * fine * 0.001;
	} else if (mode == 3) {
		// brass: tarnished, bright where handled
		float tar = smoothstep(0.4, 0.75, fbm(lp.xy * 9.0 + lp.z * 4.0));
		col = mix(vec3(0.85, 0.62, 0.25), vec3(0.3, 0.26, 0.12), tar * 0.8);
		metal = 0.85;
		rough = mix(0.3, 0.7, tar);
	} else if (mode == 4) {
		// paper and card
		col *= 0.92 + 0.08 * fine;
		rough = 0.95;
		spec = 0.15;
	} else if (mode == 5) {
		// a book's page block: the leaves' edges as fine lines across the face's v
		float lines = 0.8 + 0.2 * sin(q.y * 2600.0 + vn(q * 40.0) * 3.0) * (1.0 - smoothstep(0.0004, 0.0012, fwidth(q.y)));
		col = vec3(0.86, 0.82, 0.7) * lines * (0.92 + 0.1 * n);
		col = mix(col, col * vec3(0.85, 0.78, 0.62), smoothstep(0.5, 0.8, fbm(q * 8.0)) * 0.6);
		rough = 0.95;
	} else if (mode == 6) {
		// book cloth and other weaves
		float wv = 0.85 + 0.15 * sin(q.x * 900.0) * sin(q.y * 900.0);
		col *= wv * (0.85 + 0.25 * n);
		col = mix(col, col * 0.55, smoothstep(0.6, 0.85, fbm(q * 6.0 + lp.xz)) * 0.6);
		rough = 0.9;
	} else if (mode == 7) {
		// a blackboard: slate with the old chalk wiped round in it, and today's chalk (tex) on top
		vec2 p = q;
		vec3 slate = seen * (0.9 + 0.12 * vn(p * 400.0) + 0.06 * fbm(p * 8.0));
		vec4 ch = texture(tex, p);
		float tooth = 0.75 + 0.25 * h21(floor(p * vec2(2048.0, 512.0) * 1.5));
		col = mix(slate, ch.rgb, ch.a * tooth);
		rough = mix(0.88, 0.98, ch.a);
		spec = 0.2;
		// claw marks (Dec 9, Ted: "the blackboard might need a good scratch or two"): scraped pale, a dark groove down
		// each one's middle, through the chalk too. Downstairs (4.4 m board) and upstairs (4.2 m) have their own.
		bool up = lp.y > 3.0;
		vec2 m = p * (up ? vec2(4.2, 1.1) : vec2(4.4, 1.1));
		float pxm = max(fwidth(m.x), fwidth(m.y));
		float c1;
		float c2;
		float k1 = up ? claws(m, vec2(3.05, 0.16), vec2(3.62, 0.98), 0.034, pxm, c1) : claws(m, vec2(2.38, 0.12), vec2(3.02, 0.94), 0.036, pxm, c1);
		float k2 = up ? claws(m, vec2(0.62, 0.62), vec2(0.98, 0.9), 0.022, pxm, c2) : claws(m, vec2(3.95, 0.55), vec2(4.24, 0.92), 0.024, pxm, c2);
		float sc = max(k1, k2);
		col = mix(col, vec3(0.66, 0.66, 0.62) * (0.85 + 0.3 * vn(m * 300.0)), sc * 0.92);
		col = mix(col, vec3(0.06, 0.065, 0.06), max(c1, c2) * 0.8);
		height = -sc * 0.0012;
	} else if (mode == 8 || mode == 15) {
		// posters and drawings (the atlas), the sign over the door
		vec4 t = texture(tex, q);
		col = t.rgb * seen;
		rough = mode == 15 ? mix(0.75, 0.35, smoothstep(0.5, 0.9, t.r - t.b)) : 0.92;
		metal = mode == 15 ? 0.45 * smoothstep(0.5, 0.9, t.r - t.b) : 0.0;
		spec = 0.25;
	} else if (mode == 16) {
		// a book's spine with its title (Dec 14: notes.png's strips): the cloth as mode 6 (its weave from where it is,
		// UV being the strip's), the lettering, gilt or paper label over it; the gold a little metal and polished
		float wv = 0.85 + 0.15 * sin(lp.y * 900.0) * sin((lp.x + lp.z) * 900.0);
		vec3 cloth = seen * wv * (0.85 + 0.25 * n);
		cloth = mix(cloth, cloth * 0.55, smoothstep(0.6, 0.85, fbm(lp.yz * 6.0 + lp.xz)) * 0.6);
		vec4 t = texture(tex, q);
		col = mix(cloth, t.rgb, t.a);
		float gold = t.a * smoothstep(0.25, 0.45, t.r - t.b);
		metal = 0.65 * gold;
		rough = mix(0.9, 0.4, gold);
		spec = 0.3;
	} else if (mode == 9) {
		// something glowing (bulbs, the bell's crack, embers): vertex alpha is how bright
		col = seen * 0.6;
		emit = seen * (0.6 + 4.0 * COLOR.a) * (0.92 + 0.08 * sin(TIME * 7.0 + lp.x * 3.0) * sin(TIME * 2.3));
		rough = 0.5;
	} else if (mode == 10) {
		// a little flame on a card (u across, v down): it licks and sways
		float y = 1.0 - q.y;
		float x = (q.x - 0.5) * 2.0;
		float sway = sin(TIME * 7.0 + lp.x * 11.0 + lp.z * 5.0) * 0.12 * y + sin(TIME * 13.0 + lp.y * 9.0) * 0.05 * y;
		x -= sway;
		float wid = sqrt(max(y, 0.0)) * pow(max(1.0 - y, 0.0), 0.8) * 1.5;
		float f = 1.0 - smoothstep(wid * 0.75, wid, abs(x));
		f *= smoothstep(0.0, 0.08, y);
		if (f < 0.2) { discard; }
		float core = 1.0 - smoothstep(wid * 0.1, wid * 0.55, abs(x)) * 1.0;
		core *= 1.0 - smoothstep(0.2, 0.75, y);
		col = mix(vec3(1.0, 0.32, 0.05), vec3(1.0, 0.88, 0.45), core);
		emit = col * 2.6;
		rough = 1.0;
		spec = 0.0;
	} else if (mode == 11) {
		// chewing gum: glossy, lumpy
		col *= 0.85 + 0.2 * fine;
		rough = 0.25;
		spec = 0.6;
		height = fine * 0.0008;
	} else if (mode == 12) {
		// bone and horn
		col *= 0.85 + 0.2 * n;
		col = mix(col, col * vec3(0.8, 0.72, 0.55), smoothstep(0.5, 0.8, fbm(lp.xy * 14.0)) * 0.5);
		rough = 0.55;
	} else if (mode == 13) {
		// chalk: dusty, matt
		col *= 0.92 + 0.1 * fine;
		if (COLOR.a < 0.99) {
			// a chalk stroke drawn by hand (K.strip: UV.x along it in metres, UV.y across): dry, gappy, ragged at its
			// edges; vertex alpha is how hard it was pressed (Dec 9, Ted: "this hashing is too clean")
			float edge = abs(UV.y - 0.5) * 2.0;
			float g = vn(vec2(UV.x * 230.0, UV.y * 5.0)) * 0.6 + vn(vec2(UV.x * 37.0, UV.y * 2.0 + 7.0)) * 0.4;
			if (g < 0.16 + 0.62 * edge * edge + (1.0 - COLOR.a) * 0.45) { discard; }
			col *= 0.82 + 0.25 * g;
		}
		rough = 1.0;
		spec = 0.05;
	} else if (mode == 14) {
		// milk glass round a bulb: lit from inside, darker where cracked and sooted
		float c = detail ? st_crack(q * 3.0 + lp.xz * 2.0, 3.0, 0.4, 0.004) : 0.0;
		float soot = smoothstep(0.55, 0.85, fbm(q * 4.0));
		col = vec3(0.95, 0.82, 0.62) * (1.0 - 0.6 * soot);
		emit = vec3(1.0, 0.62, 0.32) * (1.3 - 0.9 * soot) * (1.0 - 0.8 * c) * COLOR.a * 1.6;
		col *= 1.0 - 0.5 * c;
		rough = 0.25;
		spec = 0.6;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	if (detail) {   // (for every pixel, the flat ones too: where only some of a 2 x 2 block took slopes, lines broke into dashes)
		NORMAL = bump_normal(NORMAL, VERTEX, height, px);
	}
}
"""
