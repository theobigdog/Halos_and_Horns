# The Ruined House (hollow_buildings.gd kind "ruin"), worked over from scratch (Ted, Dec 1: "Go ahead and do a proper
# work-over of the Ruined House... It definitely still needed work"). It was four thin walls cut off at random and a
# scatter of boxes. Now: a two-storey stone farmhouse whose front right corner has come down. The gable end and its
# chimney still stand with a piece of the roof; a corner of the upper floor is still up there, and the rest of it
# has tipped down into the house in one slab that you can walk up (and hide under). A fireplace, peeling plaster and
# two wallpapers, windows with their frames hanging, one leaf of the front door torn off, boards gone from the floor, the
# fallen corner spilled in and out in a mound you can climb, ivy over the gable, grass and a sapling come up inside.
#
# The same ground plan (9 x 7 m), door and lower windows as before, so maps that use it still work.
#   build()  Bld's part: everything solid, the walls, floors and beams, in this file's own materials (RUBBLE...)
#   dress()  what is too rough for boxes: rocks, ivy, grass, the sapling, shards, fallen slates
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const G = preload("res://scripts/stone_glsl.gd")
const DK = preload("res://scripts/door_kit.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const Rubble = preload("res://scripts/refined_rubble.gd")
const MZ = preload("res://scripts/moss_glsl.gd")
const BROKEN := true   # (Dec 14) fallen stones broken every which way (refined_rubble.gd `_broken`); false: the old ones

# Bld materials (HollowBuildings._mat sends 200 and up here). BLOCK's and LEAF's colours are as seen, the others
# Bld's linear ones; FLAT is BLOCK for Bld.
enum { RUBBLE = 200, PAPER = 201, OLDWOOD = 202, SLATE = 203, BLOCK = 204, EARTH = 205, LEAF = 206, BARK = 207 }

const W := 9.0
const D := 7.0
const TH := 0.38
const FLOOR := 0.15
const UP := 3.08          # the upper floor's top
const EAVES := 5.35
const RIDGE := 7.75
const WALLS := ["#a39c8e", "#b3a184", "#8e948c", "#958a88"]
const WOOD := Color(0.36, 0.31, 0.26)

const SHADER := """
shader_type spatial;
render_mode diffuse_burley, CULL;
uniform int mode = 0;
uniform bool detail = true;
varying vec3 lp;
varying vec3 on;
""" + G.LIB + MZ.LIB + """
// (Dec 14) fuzzy moss over `base` (moss_glsl.gd): cover the mask, k its strength, shade its tone
vec3 fuzz_on(vec3 base, vec2 q, float cover, float k, float shade) {
	float mh;
	vec4 mz = moss_fuzz(q, cover, max(fwidth(q.x), fwidth(q.y)), vec3(0.2, 0.27, 0.09) * shade, vec3(0.36, 0.4, 0.14) * shade, mh);
	return mix(base, mz.rgb, mz.a * k);
}

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
// rough stones laid in courses: how far from the joint, and the stone's own number. (Ted, Dec 1: the courses were bent
// by a noise and came out "wavy". Every joint is straight now; what makes the stones irregular is their sizes, that
// each one's sides lean a little, and that their corners are knocked off.)
vec3 rubble(vec2 p) {
	float row = floor(p.y / 0.25);
	float w = 0.3 + 0.2 * h21(vec2(row, 3.0));
	float fy = fract(p.y / 0.25);
	float x = (p.x + row * 0.37) / w;
	// each upright joint leans its own way
	float i = floor(x + 0.5);
	x += (h21(vec2(i, row) + 51.0) - 0.5) * 0.22 * (fy - 0.5) * (1.0 - 2.0 * abs(fract(x + 0.5) - 0.5));
	i = floor(x);
	float s = h21(vec2(i, row) + 21.0);
	float cut = 0.5 + 0.3 * (h21(vec2(i, row) + 7.0) - 0.5);    // some stones are split in two, side by side or one on the other
	vec2 f = vec2(fract(x), fy);
	vec2 lo = vec2(0.0);
	vec2 hi = vec2(w, 0.25);
	float id = h21(vec2(i, row));
	if (s > 0.72) { float up = step(cut, f.y); lo.y = up * cut * 0.25; hi.y = mix(cut, 1.0, up) * 0.25; id = fract(id + up * 0.37); }
	else if (s < 0.2) { float up = step(cut, f.x); lo.x = up * cut * w; hi.x = mix(cut, 1.0, up) * w; id = fract(id + up * 0.41); }
	vec2 at = vec2(f.x * w, f.y * 0.25);
	// (its long sides are not quite level or parallel either)
	float tilt = (fract(id * 17.3) - 0.5) * 0.018;
	at.y += tilt * ((at.x - lo.x) / max(hi.x - lo.x, 0.05) - 0.5);
	vec2 m = min(at - lo, hi - at);
	float d = min(m.x, m.y);
	// a corner off, cut straight
	vec2 side = vec2(at.x - lo.x < hi.x - at.x ? 0.0 : 1.0, at.y - lo.y < hi.y - at.y ? 0.0 : 1.0);
	float off = 0.055 * fract(id * 9.1 + side.x * 0.37 + side.y * 0.71);
	d = min(d, (m.x + m.y * 1.15 - off) * 0.7);
	return vec3(d, id, fract(id * 31.7 + side.x * 0.0));
}
// a snapped stone's face: scalloped chips, each with its own tilt to the light
vec3 chips(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float md = 8.0;
	float m2 = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + st_h2(n + g) - f;
			float d = dot(r, r);
			if (d < md) { m2 = md; md = d; id = n + g; } else { m2 = min(m2, d); }
		}
	}
	vec2 h = st_h2(id + 5.0);
	return vec3(h.x, sqrt(m2) - sqrt(md), dot(f + n - id - 0.5, h - 0.5));
}

void vertex() {
	lp = VERTEX;
	on = NORMAL;
	if (mode == 6) {   // leaves stir
		VERTEX += NORMAL * 0.012 * sin(TIME * 1.7 + VERTEX.x * 3.0 + VERTEX.y * 2.0) * COLOR.a;
	}
}

void fragment() {
	vec3 col = COLOR.rgb;
	float alpha_cut = 1.0;
	if (mode < 4 || mode == 5) { col = pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)); }
	float rough = 0.92;
	float height = 0.0;
	if (detail) {
		vec3 an = abs(on);
		vec2 q = an.y > 0.6 ? lp.xz : (an.x > an.z + 0.002 ? lp.zy : lp.xy);
		float n = vn(q * 1.6) * 0.6 + vn(q * 6.0) * 0.4;
		float fine = vn(q * 38.0);
		float moss = smoothstep(0.35, 0.75, on.y) * smoothstep(0.28, 0.55, vn(q * 2.6 + 4.0) + 0.2 * fine);
		moss = max(moss, smoothstep(0.75, 0.0, lp.y) * smoothstep(0.42, 0.62, vn(q * 3.1 + 13.0) + 0.18 * fine) * 0.8);
		vec3 mosscol = mix(vec3(0.2, 0.27, 0.09), vec3(0.36, 0.4, 0.14), fine);
		if (mode == 0 || mode == 1) {
			vec3 r = rubble(UV);
			float px = max(fwidth(UV.x), fwidth(UV.y));
			float face = smoothstep(0.006, 0.018 + px, r.x + (fine - 0.5) * 0.009);
			vec3 stone = (mode == 1 ? vec3(0.55, 0.51, 0.45) : col) * (0.72 + 0.5 * r.y) * (0.86 + 0.2 * fine) * (0.88 + 0.2 * n);
			stone = mix(stone, stone * vec3(1.1, 0.93, 0.74), step(0.7, fract(r.y * 7.3)) * 0.5);
			stone *= 1.0 - 0.16 * smoothstep(0.66, 0.8, vn(q * 23.0));
			height = face * 0.02 + smoothstep(0.02, 0.07, r.x) * 0.006 + fine * 0.004 * face;
			// cracks: a stone here and there snapped right through, and long ones that run from stone to stone where the
			// wall has moved, wider toward what has fallen; scrapes; and faces flaked off
			if (px < 0.03) {
				float one = step(0.8, r.z) * st_crack(UV + r.y * 13.0, 4.0, 0.5, 0.006 + px * 0.5) * face;
				float run = smoothstep(0.42, 0.56, vn(UV * 0.45 + 2.0)) * st_crack(UV, 0.95, 0.34, 0.014 + 0.014 * vn(UV * 3.0) + px * 0.5);
				float c = max(one, run);
				stone *= 1.0 - 0.7 * c;
				height -= c * 0.016;
				vec2 ga = st_gash(UV + 2.0) * face;
				stone *= 1.0 + 0.28 * ga.x * ga.y;
				height -= ga.x * 0.004;
				vec3 ch = chips(UV * 13.0);
				float flake = step(0.87, fract(r.y * 23.1)) * smoothstep(0.4, 0.46, vn(UV * 8.0 + r.y * 40.0)) * face;
				stone = mix(stone, stone * (1.02 + 0.35 * ch.x), flake);
				height -= flake * (0.005 - ch.z * 0.008 * smoothstep(0.0, 0.2, ch.y));
			}
			vec3 mortar = vec3(0.46, 0.43, 0.38) * (0.55 + 0.5 * fine);
			vec3 wall = mix(mortar, stone, face);
			float lichen = smoothstep(0.7, 0.78, vn(q * 5.3 + 31.0) + 0.1 * fine) * face;
			wall = mix(wall, mix(vec3(0.62, 0.62, 0.52), vec3(0.66, 0.5, 0.2), step(0.72, vn(q * 1.1))), lichen * 0.6);
			wall = fuzz_on(wall, q, moss, mode == 0 ? 1.0 : 0.4, 1.0);
			wall *= mix(0.62, 1.0, smoothstep(0.0, 1.1, lp.y + 0.5 * n));   // damp at the foot
			if (mode == 1 && an.y < 0.5) {
				// plaster, and what is left of the paper on it: striped below, sprigged upstairs
				float left = vn(UV * 1.1 + 3.0) * 0.55 + vn(UV * 3.7) * 0.3 + vn(UV * 13.0) * 0.15;
				left += 0.12 * smoothstep(0.2, 1.6, lp.y) - 0.1 * smoothstep(4.2, 5.3, lp.y);
				float pl = smoothstep(0.42, 0.45, left);
				float pa = smoothstep(0.52, 0.535, left + 0.05 * (vn(UV * 22.0) - 0.5));
				vec3 plaster = vec3(0.76, 0.71, 0.6) * (0.75 + 0.3 * n) * (0.94 + 0.1 * fine);
				vec3 paper;
				if (lp.y < 3.0) {
					float s = fract(UV.x * 4.2);
					paper = mix(vec3(0.5, 0.36, 0.3), vec3(0.62, 0.52, 0.4), step(0.5, s));
					paper = mix(paper, vec3(0.42, 0.22, 0.2), 1.0 - smoothstep(0.015, 0.03, abs(s - 0.25)));
				} else {
					vec2 g = vec2(UV.x * 3.4 + 0.5 * mod(floor(UV.y * 3.4), 2.0), UV.y * 3.4);
					vec2 f = fract(g) - 0.5;
					float a = atan(f.y, f.x);
					paper = vec3(0.5, 0.55, 0.5);
					paper = mix(paper, vec3(0.64, 0.42, 0.4), 1.0 - smoothstep(0.1, 0.13, length(f) * (1.0 + 0.35 * cos(a * 5.0))));
					paper = mix(paper, vec3(0.32, 0.4, 0.28), 1.0 - smoothstep(0.02, 0.035, max(abs(f.x - 0.1 * sin(f.y * 9.0)), abs(f.y + 0.24) - 0.12)));
				}
				paper *= (0.62 + 0.4 * n) * (0.92 + 0.1 * fine);
				float drip = smoothstep(0.5, 0.8, vn(vec2(UV.x * 3.0, UV.y * 0.35))) * 0.45;      // water has run down it
				paper *= 1.0 - drip * vec3(0.5, 0.6, 0.75);
				wall = mix(wall, plaster, pl);
				wall = mix(wall, paper, pa * pl);
				wall = mix(wall, vec3(0.14, 0.15, 0.11), smoothstep(0.6, 0.75, vn(UV * 2.1 + 40.0)) * smoothstep(1.4, 0.2, lp.y) * 0.7);   // mould
				float edge = pl * (1.0 - smoothstep(0.45, 0.49, left));
				wall *= 1.0 - 0.3 * edge;
				height = mix(height, 0.03, pl) + pa * 0.004;
			}
			col = wall;
		} else if (mode == 2) {
			// weathered boards and beams: silver-grey, the grain standing proud, split along it, green where wet
			float gr = vn(vec2(UV.x * 1.3, UV.y * 60.0)) * 0.6 + vn(vec2(UV.x * 5.0, UV.y * 160.0)) * 0.4;
			float knot = smoothstep(0.2, 0.0, length(fract(vec2(UV.x * 0.9, UV.y * 4.0) + 0.3) - 0.5) - 0.02) * step(0.7, h21(floor(vec2(UV.x * 0.9, UV.y * 4.0) + 0.3)));
			float split = smoothstep(0.035, 0.0, abs(vn(vec2(UV.x * 1.1, UV.y * 17.0)) - 0.5)) * smoothstep(0.45, 0.65, vn(UV * vec2(0.9, 6.0) + 5.0));
			col = mix(col, vec3(0.5, 0.48, 0.45), 0.35 + 0.3 * n) * (0.6 + 0.6 * gr);
			col *= (1.0 - 0.75 * split) * (1.0 - 0.4 * knot);
			col = fuzz_on(col, q, moss * smoothstep(0.5, 0.75, vn(q * 1.3 + 2.0) + 0.15 * fine), 0.6, 0.75);
			height = gr * 0.004 - split * 0.01;
		} else if (mode == 3) {
			col *= 0.75 + 0.4 * n + 0.12 * fine;
			float pale = smoothstep(0.3, 0.45, dot(col, vec3(0.333)));      // (dressed stone, not slate)
			float pit3 = smoothstep(0.68, 0.82, vn(q * 26.0));
			col *= 1.0 - 0.18 * pit3 * pale;
			col = fuzz_on(col, q, smoothstep(0.5, 0.72, vn(q * 3.3 + 8.0)), 0.75 * (1.0 - pale), 1.0);
			col *= 1.0 - pale * 0.3 * smoothstep(0.45, 0.8, vn(q * 2.1) * 0.6 + fine * 0.4);
			float mossy = smoothstep(0.5, 0.85, vn(q * 2.3 + 4.0) * 0.7 + vn(q * 9.0) * 0.3 + 0.12 * smoothstep(0.4, 0.9, on.y));
			col = fuzz_on(col, q, mossy * smoothstep(-0.2, 0.7, on.y), 0.75 * pale, 0.8);
			rough = mix(0.7, 0.92, pale);
			height = fine * 0.002 + n * 0.003;
		} else if (mode == 4) {
			// fallen stone: where it snapped, scalloped chips and a coarse grain, paler than its weathered skin
			float px = max(fwidth(q.x), fwidth(q.y));
			float own = col.b;   // (the stone's own number, before anything mottles its colour)
			vec3 big = chips((q + 0.05 * (vec2(vn(q * 7.0), vn(q * 7.0 + 9.0)) - 0.5)) * 6.5 + col.r * 31.0);
			vec3 small = chips(q * 27.0 + 7.0);
			float raw = mix(0.4, 1.0, smoothstep(0.34, 0.5, vn(q * 2.2 + col.g * 60.0 + 3.0)));
			raw = max(raw, step(COLOR.a, 0.45));   // (Dec 14: a broken piece`s own break faces, refined_rubble.gd)
			float edge = 1.0 - smoothstep(0.0, 0.12, big.y);
			col *= (0.78 + 0.3 * n) * (0.9 + 0.16 * fine);
			vec3 rawc = col * mix(vec3(1.0), vec3(1.12, 1.06, 0.95), 0.6) * (0.84 + 0.24 * big.x + 0.16 * small.x) * (1.0 - 0.1 * edge * smoothstep(0.35, 0.6, vn(q * 6.0)));
			col = mix(col * (1.0 - 0.12 * smoothstep(0.6, 0.85, vn(q * 22.0))), rawc, raw);
			height = raw * (big.z * 0.04 * smoothstep(0.0, 0.16, big.y) + small.z * 0.005 * smoothstep(0.0, 0.25, small.y)) + fine * 0.003 + n * 0.004;
			if (px < 0.02) {
				float c = st_crack(q + own * 20.0, 3.2, 0.3, 0.005 + px * 0.5) * smoothstep(0.45, 0.6, vn(q * 1.3 + 8.0));
				col *= 1.0 - 0.6 * c;
				height -= c * 0.008;
			}
			float layer = smoothstep(0.02, 0.0, abs(fract(q.y * 6.0 + 0.6 * vn(q * 2.0)) - 0.5) - 0.46) ;
			col *= 1.0 - 0.1 * layer * raw;
			col = mix(col, vec3(0.6, 0.6, 0.5), smoothstep(0.74, 0.84, vn(q * 7.0 + 31.0)) * 0.35 * (1.0 - raw));
			col = fuzz_on(col, q, moss * smoothstep(0.35, 0.75, vn(q * 1.9 + 6.0) + 0.2 * fine), 0.75, 0.85);
		} else if (mode == 5) {
			float peb = smoothstep(0.62, 0.7, vn(q * 15.0));
			col *= 0.65 + 0.45 * n + 0.15 * fine;
			col = mix(col, vec3(0.5, 0.48, 0.44) * (0.7 + 0.5 * fine), peb * 0.7);
			for (int k = 0; k < 2; k++) {   // dead leaves lying on it: pointed, with a midrib
				vec2 lq = q * (k == 0 ? 8.0 : 6.5) + float(k) * 3.3;
				vec2 li = floor(lq);
				vec2 lh = st_h2(li + 11.0 * float(k));
				vec2 lf = fract(lq) - 0.5 - (lh - 0.5) * 0.4;
				float la = lh.x * 6.283;
				lf = vec2(lf.x * cos(la) + lf.y * sin(la), -lf.x * sin(la) + lf.y * cos(la));
				float lt = clamp((lf.x + 0.36) / 0.72, 0.0, 1.0);
				float lw = 0.2 * sin(3.14159 * pow(lt, 0.75)) * (0.9 + 0.1 * sin(lt * 40.0));
				float in_l = (1.0 - smoothstep(lw - 0.03, lw, abs(lf.y))) * step(abs(lf.x), 0.36) * step(lh.y, 0.5);
				vec3 lc = mix(vec3(0.42, 0.24, 0.09), vec3(0.5, 0.38, 0.15), fract(lh.x * 7.0)) * (0.75 + 0.4 * fine);
				lc *= 1.0 - 0.4 * (1.0 - smoothstep(0.008, 0.025, abs(lf.y)));
				col = mix(col, lc, in_l * 0.95);
				height += in_l * 0.004;
			}
			col = fuzz_on(col, q, smoothstep(0.5, 0.7, vn(q * 1.7 + 20.0)), 0.6, 1.0);
			height = n * 0.015 + peb * 0.012 + fine * 0.004;
		} else {
			// mode 7: bark and old sticks, UV = metres along, sides round
			float gr = vn(vec2(UV.x * 9.0, UV.y * 5.0)) * 0.5 + vn(vec2(UV.x * 30.0, UV.y * 11.0)) * 0.5;
			float fur = smoothstep(0.5, 0.36, vn(vec2(UV.x * 5.0 + 3.0, UV.y * 2.5)));
			col *= (0.66 + 0.5 * gr) * (1.0 - 0.4 * fur);
			height = gr * 0.004 - fur * 0.004;
			rough = 0.95;
		}
	}
	if (mode == 6) {
		// leaves: one flat card each, its outline and veins drawn here. UV.x = kind * 2 + 0..1 across, UV.y = stalk to tip.
		// 0 ivy, 1 the sapling's, 2 a tuft of grass, 3 a dead leaf
		float kind = floor(UV.x * 0.5);
		vec2 l = vec2((UV.x - kind * 2.0) * 2.0 - 1.0, UV.y);
		float inside = -1.0;
		float vein = 0.0;
		if (kind < 0.5) {
			// five lobes round a point near the stalk: the lobes longest at the tip
			vec2 p = l - vec2(0.0, 0.3);
			p.x *= 0.62;
			float a = atan(p.x, p.y);
			float lob = abs(fract(a / 1.12 + 0.5) - 0.5) * 2.0;
			float big = mix(0.42, 0.68, smoothstep(2.4, 0.2, abs(a)));
			inside = big * (1.0 - 0.42 * pow(lob, 1.4)) - length(p);
			if (abs(a) > 2.75) { inside = min(inside, 0.1 - abs(p.x) * 0.0 - (0.0)); inside = 0.2 - length(p) * 0.9; }
			vein = 1.0 - smoothstep(0.012, 0.035, lob * 0.5 * length(p));
			vein = max(vein, (1.0 - smoothstep(0.015, 0.035, abs(l.x))) * step(l.y, 0.35));
			inside = max(inside, 0.03 - abs(l.x) - step(0.35, l.y));
		} else if (kind < 1.5 || kind > 2.5) {
			float t = l.y;
			float w = 0.86 * sin(3.14159 * pow(clamp(t * 1.02, 0.0, 1.0), 0.8)) * (1.0 - 0.06 * abs(fract(t * 11.0) - 0.5) * 2.0);
			inside = w - abs(l.x);
			if (t < 0.12) { inside = 0.07 - abs(l.x); }
			vein = 1.0 - smoothstep(0.02, 0.06, abs(l.x));
			float sv = abs(fract(t * 7.0 - abs(l.x) * 0.9) - 0.5);
			vein = max(vein, (1.0 - smoothstep(0.02, 0.08, sv)) * 0.6);
		} else {
			float best = -1.0;
			for (int i = 0; i < 6; i++) {
				float h = h21(vec2(float(i), floor(COLOR.r * 90.0)));
				float lean = (h - 0.5) * 1.3;
				float top = 0.55 + 0.45 * fract(h * 7.0);
				float y = l.y / top;
				float x = l.x - (float(i) - 2.5) * 0.24 - lean * y * y * 0.5;
				best = max(best, (0.11 * (1.0 - y) + 0.012) - abs(x) - step(1.0, y));
				col *= 1.0 - 0.02 * step(abs(x), 0.02) * step(y, 1.0);
			}
			inside = best;
		}
		alpha_cut = inside;
		col *= 0.8 + 0.3 * vn(l * 3.0 + COLOR.r * 20.0);
		col = mix(col, col * (kind > 2.5 ? 0.6 : 1.5), vein * (kind > 1.5 && kind < 2.5 ? 0.0 : 0.4));
		col *= 0.82 + 0.18 * smoothstep(0.0, 0.2, inside);
		height = -vein * 0.0015;
		rough = 0.72;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	// (every pixel takes its slopes, the flat ones too: taken only where the height was not 0 they were rubbish along
	// the edge of every line, which broke up into dashes)
	if (detail) {
		vec3 dpx = dFdx(VERTEX) * 100.0;
		vec3 dpy = dFdy(VERTEX) * 100.0;
		height *= 100.0;
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		// (never steeper than 45 degrees or so: a jump in the height from one pixel to the next came out as a black speck)
		grad *= min(1.0, abs(det) * 1.1 / max(length(grad), 0.0000001));
		vec3 bent = abs(det) * NORMAL - grad;
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
	}
	if (mode == 6) {
		if (alpha_cut < 0.0) { discard; }
		if (floor(UV.x * 0.5) == 2.0) { NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
		else { NORMAL = normalize(NORMAL + 0.5 * (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
		BACKLIGHT = ALBEDO * 0.6;
	}
}
"""

static var _mats := {}
static var _cache := {}


static func material(m: int, low: bool) -> ShaderMaterial:
	var key := m * 2 + int(low)
	if not _mats.has(key):
		var sk := "two" if m == LEAF else "one"
		if not _mats.has(sk):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER.replace("CULL", "cull_disabled" if m == LEAF else "cull_back"))
			_mats[sk] = sh
		var sm := ShaderMaterial.new()
		sm.shader = _mats[sk]
		sm.set_shader_parameter("mode", m - RUBBLE)
		sm.set_shader_parameter("detail", not low)
		_mats[key] = sm
	return _mats[key]


# How high each wall still stands, `u` along it (x for the front and back, z for the sides).
static func top_of(side: String, u: float) -> float:
	var pts: Array
	match side:
		"left":   # the gable, whole but for its front foot
			var g := EAVES + (RIDGE - EAVES) * (1.0 - absf(u) / (D * 0.5))
			pts = [[-3.5, 99.0], [0.9, 99.0], [1.5, 5.6], [2.1, 4.9], [2.7, 4.2], [3.5, 3.6]]
			return minf(g, _along(pts, u))
		"back":
			pts = [[-4.5, EAVES], [-1.0, EAVES], [-0.5, 5.0], [0.2, 4.1], [0.9, 3.3], [1.6, 2.9], [2.7, 2.6], [3.3, 1.7], [4.0, 2.3], [4.5, 2.6]]
		"front":
			pts = [[-4.5, 4.4], [-3.8, 4.9], [-2.9, 4.4], [-2.2, 3.5], [-0.4, 3.2], [0.6, 2.7], [1.4, 2.5], [2.9, 1.5], [3.5, 0.7], [4.5, 0.35]]
		_:
			pts = [[-3.5, 2.5], [-2.6, 1.9], [-1.6, 0.75], [-0.6, 0.35], [1.2, 0.2], [2.4, 0.4], [3.5, 0.35]]
	return _along(pts, u)


static func _along(pts: Array, u: float) -> float:
	for i in pts.size() - 1:
		if u >= float(pts[i][0]) and u <= float(pts[i + 1][0]):
			return lerpf(pts[i][1], pts[i + 1][1], (u - float(pts[i][0])) / (float(pts[i + 1][0]) - float(pts[i][0])))
	return float(pts[-1][1]) if u > float(pts[-1][0]) else float(pts[0][1])


# [side, axis, the wall's middle plane, from, to, openings [u, w, bottom, top, kind]]
static func _walls() -> Array:
	var hw := W * 0.5 - TH * 0.5
	var hd := D * 0.5 - TH * 0.5
	var e := D * 0.5 - TH
	return [
		["front", 0, hd, -W * 0.5, W * 0.5, [[-1.5, 1.7, FLOOR, 2.6, "door"], [2.2, 1.2, 1.0, 2.2, "win"]]],
		["back", 0, -hd, -W * 0.5, W * 0.5, [[-1.5, 1.2, 1.0, 2.2, "win"], [2.0, 1.2, 1.0, 2.2, "win"], [-2.7, 1.0, 3.85, 4.95, "win"]]],
		["left", 1, -hw, -e, e, [[1.95, 1.0, 1.0, 2.2, "win"]]],
		["right", 1, hw, -e, e, []],
	]


# The heaps of fallen stone: [middle, size, turn] of what is solid in them.
static func mounds() -> Array:
	return [
		[Vector3(3.9, 0.36, 1.35), Vector3(2.3, 0.72, 2.6), 0.2],
		[Vector3(4.0, 0.72, 1.6), Vector3(1.4, 0.7, 1.6), 0.5],
		[Vector3(5.0, 0.2, 1.2), Vector3(1.5, 0.4, 2.2), -0.2],
		[Vector3(2.9, 0.26, 2.45), Vector3(1.6, 0.5, 1.2), 0.3],
		[Vector3(3.2, 0.15, 3.95), Vector3(2.2, 0.36, 1.1), 0.1],
	]


# ---------------------------------------------------------------- the heap of the fallen corner

static var _heap := {}
const HEAP_X := [1.7, 6.6]
const HEAP_Z := [-0.7, 5.5]
# the heap's lumps: [x, z, how high, how wide]
const LUMPS := [[4.0, 1.5, 0.95, 1.05], [4.35, 3.3, 0.62, 0.85], [5.25, 1.6, 0.34, 0.75], [3.25, 4.15, 0.3, 0.7], [3.05, 2.45, 0.38, 0.65],
		[4.6, 0.2, 0.3, 0.6], [5.6, 3.6, 0.22, 0.6]]


# The heap above what it lies on (0 where there is none), lumpy.
static func _lump(x: float, z: float) -> float:
	var h := 0.0
	for l: Array in LUMPS:
		var d2 := pow(x - float(l[0]), 2.0) + pow(z - float(l[1]), 2.0)
		h += float(l[2]) * exp(-d2 / (2.0 * float(l[3]) * float(l[3])))
	return h * (0.9 + 0.2 * _noise(x * 1.7, z * 1.7)) + 0.05 * (_noise(x * 5.0 + 7.0, z * 5.0) - 0.5)


static var _lattice := PackedFloat32Array()


# Value noise from a lattice of numbers drawn once (a seeded RandomNumberGenerator), smoothly between them.
static func _noise(x: float, z: float) -> float:
	if _lattice.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = 6047
		_lattice.resize(64 * 64)
		for i in 64 * 64:
			_lattice[i] = r.randf()
	var ix := floori(x)
	var iz := floori(z)
	var fx := x - ix
	var fz := z - iz
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var at := func(a: int, c: int) -> float: return _lattice[posmod(a, 64) + posmod(c, 64) * 64]
	return lerpf(lerpf(at.call(ix, iz), at.call(ix + 1, iz), fx), lerpf(at.call(ix, iz + 1), at.call(ix + 1, iz + 1), fx), fz)


# What the heap lies on: the floor inside, the ground outside (eased across the fallen walls' line).
static func _base(x: float, z: float) -> float:
	var hw := W * 0.5
	var hd := D * 0.5
	return FLOOR * (1.0 - smoothstep(hw - TH, hw, x)) * (1.0 - smoothstep(hd - TH, hd, z))


# The heap's surface (below what it lies on where it runs out).
static func surface(x: float, z: float) -> float:
	return _base(x, z) + _lump(x, z) - 0.05


static func _normal(x: float, z: float) -> Vector3:
	var e := 0.05
	return Vector3(surface(x - e, z) - surface(x + e, z), 2.0 * e, surface(x, z - e) - surface(x, z + e)).normalized()


# Two boxes [middle, half size, basis, reach] overlap (separating axes)?
static func _overlap(a: Array, c: Array) -> bool:
	var d: Vector3 = c[0] - a[0]
	if d.length_squared() > pow(float(a[3]) + float(c[3]), 2.0):
		return false
	var A: Basis = a[2]
	var B: Basis = c[2]
	var ha: Vector3 = a[1]
	var hb: Vector3 = c[1]
	var ax := [A.x, A.y, A.z, B.x, B.y, B.z]
	for i in 3:
		for j in 3:
			var cr: Vector3 = (ax[i] as Vector3).cross(ax[3 + j])
			if cr.length_squared() > 0.0001:
				ax.append(cr.normalized())
	for n: Vector3 in ax:
		var ra := absf(n.dot(A.x)) * ha.x + absf(n.dot(A.y)) * ha.y + absf(n.dot(A.z)) * ha.z
		var rb := absf(n.dot(B.x)) * hb.x + absf(n.dot(B.y)) * hb.y + absf(n.dot(B.z)) * hb.z
		if absf(n.dot(d)) >= ra + rb:
			return false
	return true


# The heap's stones, placed once: each bedded into the surface where it lands, tipped with the slope and then some,
# a third to two thirds of it sunk; none overlapping another or anything standing (walls, timbers) above the heap.
# `solids`: the house's boxes to keep out of ([middle, half size, basis, reach]).
static func heap(solids := []) -> Dictionary:
	if not _heap.is_empty():
		return _heap
	var rng := RandomNumberGenerator.new()
	rng.seed = 4701
	var near := []
	for o: Array in solids:
		var c: Vector3 = o[0]
		if c.x + float(o[3]) < HEAP_X[0] or c.z + float(o[3]) < HEAP_Z[0]:
			continue
		var hb: Vector3 = o[1]
		var B: Basis = o[2]
		var top := c.y + absf(B.x.y) * hb.x + absf(B.y.y) * hb.y + absf(B.z.y) * hb.z
		if top < surface(c.x, c.z) - 0.04 or top < FLOOR + 0.02:
			continue   # (buried in the heap, or the floor itself)
		near.append(o)
	var stones := []
	var peak := 1.2
	for attempt in 5000:
		var x := rng.randf_range(HEAP_X[0], HEAP_X[1])
		var z := rng.randf_range(HEAP_Z[0], HEAP_Z[1])
		var lump := _lump(x, z)
		if rng.randf() * peak > lump + 0.04:
			continue
		var r := rng.randf()
		var sz := rng.randf_range(0.04, 0.07) if r < 0.3 else (rng.randf_range(0.08, 0.14) if r < 0.65 else (rng.randf_range(0.14, 0.2) if r < 0.9 else rng.randf_range(0.2, 0.3)))
		if lump < 0.15 and sz > 0.13:
			continue   # (the big ones stay on the heap; out at its foot it is the small stuff that has rolled)
		var h := Vector3(sz * rng.randf_range(1.0, 1.6), sz * rng.randf_range(0.5, 0.85), sz * rng.randf_range(0.75, 1.2))
		var n := (_normal(x, z) + Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)) * rng.randf_range(0.1, 0.75)).normalized()
		var bas := Basis(Vector3.UP, rng.randf() * TAU)
		var q := Quaternion(Vector3.UP, n)
		bas = Basis(q) * bas
		var at := Vector3(x, surface(x, z), z) + n * h.y * rng.randf_range(-0.2, 0.35)
		var it := [at, h, bas.orthonormalized(), h.length()]
		var hit := false
		for o: Array in stones:
			if _overlap(it, o):
				hit = true
				break
		if not hit:
			for o: Array in near:
				if _overlap(it, o):
					hit = true
					break
		if not hit:
			stones.append(it)
		if stones.size() >= 230:
			break
	_heap = {"stones": stones}
	return _heap


# The heap's surface to walk on (a trimesh where it stands proud of what it lies on), and boxes for its big stones.
static func _heap_into(b) -> void:
	var solids := []
	for s: Array in b.shapes:
		if s[0] is BoxShape3D:
			var size: Vector3 = (s[0] as BoxShape3D).size
			var xf: Transform3D = s[1]
			solids.append([xf.origin, size * 0.5, xf.basis.orthonormalized(), size.length() * 0.5])
	for m: Array in b.marks.get("snapped", []):
		solids.append([m[0], (m[1] as Vector3) * 0.5, Basis(), (m[1] as Vector3).length() * 0.5])
	var hp := heap(solids)
	var faces := PackedVector3Array()
	var step := 0.3
	var x := float(HEAP_X[0])
	while x < float(HEAP_X[1]) - 0.01:
		var z := float(HEAP_Z[0])
		while z < float(HEAP_Z[1]) - 0.01:
			var p := [Vector3(x, 0, z), Vector3(x + step, 0, z), Vector3(x + step, 0, z + step), Vector3(x, 0, z + step)]
			var proud := false
			for i in 4:
				var v: Vector3 = p[i]
				v.y = surface(v.x, v.z)
				p[i] = v
				proud = proud or v.y > _base(v.x, v.z) + 0.02
			if proud:
				faces.append_array(PackedVector3Array([p[0], p[1], p[2], p[0], p[2], p[3]]))
			z += step
		x += step
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	b.shapes.append([sh, Transform3D()])
	for st: Array in hp["stones"]:
		var h: Vector3 = st[1]
		if h.x > 0.16:
			b.cbox(st[0], h * 1.9, st[2])


# The heap's earth: a lumpy skin of earth, mortar and grit, darker in its hollows.
static func _heap_mesh(K, st: SurfaceTool, wall: Color) -> void:
	var step := 0.12
	var nx := int((float(HEAP_X[1]) - float(HEAP_X[0])) / step)
	var nz := int((float(HEAP_Z[1]) - float(HEAP_Z[0])) / step)
	var earth := Color(0.3, 0.27, 0.23)
	var grit := wall.darkened(0.15).lerp(Color(0.62, 0.58, 0.5), 0.35)
	K._grp(st)   # (one smooth skin)
	for i in nx:
		for j in nz:
			var x0 := float(HEAP_X[0]) + i * step
			var z0 := float(HEAP_Z[0]) + j * step
			var p := [Vector3(x0, 0, z0), Vector3(x0 + step, 0, z0), Vector3(x0 + step, 0, z0 + step), Vector3(x0, 0, z0 + step)]
			var cols := []
			var proud := false
			for k in 4:
				var v: Vector3 = p[k]
				var l := _lump(v.x, v.z)
				v.y = _base(v.x, v.z) + l - 0.05
				p[k] = v
				proud = proud or l > 0.06
				cols.append(earth.lerp(grit, clampf(_noise(v.x * 3.0 + 40.0, v.z * 3.0) * 1.4 - 0.2, 0.0, 1.0)).darkened(0.25 * (1.0 - clampf(l * 2.0, 0.0, 1.0))))
			if not proud:
				continue
			K._t(st, p[0], p[1], p[2], cols[0], Vector3.UP, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), cols[1], cols[2])
			K._t(st, p[0], p[2], p[3], cols[0], Vector3.UP, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6), cols[2], cols[3])


# A timber from a to c, `wide` across (the way `across` points, or level) and `thick` the other way, its grain along it.
static func _board(b, a: Vector3, c: Vector3, wide: float, thick: float, col: Color, solid := false, across := Vector3.ZERO) -> void:
	var dir := (c - a).normalized()
	var x := across
	if x == Vector3.ZERO:
		x = Vector3.UP.cross(dir)
		if x.length() < 0.01:
			x = Vector3.RIGHT
	x = (x - dir * x.dot(dir)).normalized()
	b.grain = dir
	b.grain_off = Vector2(fposmod(a.x * 3.7 + c.z * 5.1, 9.0), fposmod(a.z * 4.3 + c.y * 2.9, 9.0))
	b.box(OLDWOOD, (a + c) * 0.5, Vector3(wide, thick, a.distance_to(c)), col, solid, Basis(x, dir.cross(x), dir))
	b.grain = Vector3.ZERO


static func build(b, look: int) -> void:
	var wall := Color(WALLS[look])
	var cut := Color(WALLS[look]).lightened(0.14)      # dressed stone
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var hw := W * 0.5
	var hd := D * 0.5
	_masonry(b, wall, cut)
	# ---- the ground floor: earth and joists, boards over the left of it (some gone), flags over the right
	b.ab(EARTH, Vector3(-hw + TH, 0.0, -hd + TH), Vector3(hw - TH, FLOOR - 0.06, hd - TH), Color(0.3, 0.24, 0.17), false, Vector3.ZERO)
	b.cbox(Vector3(0, FLOOR * 0.5, 0), Vector3(W - TH * 2.0, FLOOR, D - TH * 2.0))
	var gone := [3, 4, 11, 17, 18, 27]
	var i := 0
	var z := -hd + TH + 0.02
	while z < hd - TH - 0.1:
		if not i in gone:
			var x1 := 0.35 + rng.randf_range(-0.5, 0.25)
			if i % 7 == 2:   # (broken off short)
				x1 -= rng.randf_range(0.9, 1.8)
			_board(b, Vector3(-hw + TH + 0.01, FLOOR - 0.02, z + 0.1), Vector3(x1, FLOOR - 0.02, z + 0.1), 0.185, 0.036, WOOD.lightened(rng.randf_range(-0.1, 0.12)))
		z += 0.2
		i += 1
	for jx: float in [-3.6, -2.5, -1.4, -0.4]:
		_board(b, Vector3(jx, FLOOR - 0.07, -hd + TH + 0.012), Vector3(jx, FLOOR - 0.07, hd - TH - 0.012), 0.09, 0.06, WOOD.darkened(0.25))
	_hearth(b, wall)
	_upstairs(b, rng)
	_roof(b)
	# ---- fallen timbers: one propped on the mound, one leaning on the back wall, one across the door side
	_board(b, Vector3(1.0, FLOOR + 0.1, 2.35), Vector3(3.6, 1.0, 1.15), 0.2, 0.2, WOOD.darkened(0.1), true)
	_board(b, Vector3(3.35, FLOOR + 0.08, -1.0), Vector3(3.5, 1.45, -hd + TH + 0.1), 0.18, 0.18, WOOD.darkened(0.16), true)
	_board(b, Vector3(-3.2, FLOOR + 0.06, 2.6), Vector3(-2.5, FLOOR + 0.06, 0.4), 0.14, 0.12, WOOD, true)
	# the fallen corner: a heap you can climb (its earth and stones are dress()'s; this is its surface to walk on)
	_heap_into(b)
	# the front door (door(): DoorKit's frame and the leaf still hanging; the other leaf leans inside, torn off)
	var dd := door()
	var dc := dd.duplicate()
	dc["L"] = [(dd["L"] as Array)[0]]
	DK.collide(b, dc)
	var fl := _fallen_leaf(dd)
	b.cbox(fl[1], Vector3(dd["lw"], dd["lh"], float(dd["thick"]) + 0.01), fl[2])
	b.hi.y = maxf(b.hi.y, RIDGE + 1.05)


# The front door (Ted, Dec 7, note 2): a pair of ledged-and-braced leaves on strap hinges and pintles in a heavy oak
# frame, from DoorKit (the same spec in build() and dress()). The opening is what the courses leave: from the top of
# the threshold course (0.25) to the course over it (2.5). The left leaf still hangs, swung in; the right one has come
# off its pintles (one band snapped on its pin) and leans against the wall inside.
const DOOR_U := -1.5


static func door() -> Dictionary:
	var sp := DK.on_wall("front", W, D, DOOR_U, 0.25, TH)
	sp.merge({"w": 1.7, "h": 2.25, "wall": TH, "style": "plank", "leaves": 2, "frame": "heavy", "proud": 0.03,
		"open": [68.0, 0.0], "col": Color(0.25, 0.33, 0.3), "frame_col": Color(0.4, 0.35, 0.29), "metal": Color(0.11, 0.1, 0.095)}, true)
	return DK.make(sp)


# The torn-off leaf: [a map from where it would hang shut to where it leans, its middle, its turn].
static func _fallen_leaf(d: Dictionary) -> Array:
	var lf: Dictionary = (d["L"] as Array)[1]
	var lw: float = d["lw"]
	var lh: float = d["lh"]
	var ht := float(d["thick"]) * 0.5
	var shut_mid: Vector3 = DK._lp(lf, (float(d["A0"]) + float(d["A1"])) * 0.5, lh * 0.5, (float(d["RS"]) + float(d["RB"])) * 0.5)
	var tilt := 0.13
	var bas := Basis(Vector3.UP, 0.05) * Basis(Vector3.RIGHT, tilt)
	var inner := D * 0.5 - TH
	var mid := Vector3(0.18, FLOOR + 0.003 + lh * 0.5 * cos(tilt) + ht * sin(tilt), 0.0)
	mid.z = inner - 0.004 - (lh * 0.5 * sin(tilt) + ht * cos(tilt))
	var xf := Transform3D(bas, mid) * Transform3D(Basis(), -shut_mid)
	return [xf, mid, bas]


static func _door(K, k: Dictionary) -> void:
	var d := door()
	var kk := {}
	DK._frame(kk, d)
	var lf: Dictionary = (d["L"] as Array)[0]
	DK._plank(kk, d, lf)
	DK._hinges(kk, d, lf)
	DK._hardware(kk, d, lf)
	DK._pair(kk, d)
	# the fallen leaf's pintles, still on the post; a band snapped off on the lower one
	var gone: Dictionary = (d["L"] as Array)[1]
	var ir := DK._st(kk, d, "iron")
	var col: Color = d["metal"]
	var hs: float = gone["hs"]
	var s: float = d["swing"]
	var xj := hs * (float(d["w"]) * 0.5 - float(d["jamb"]))
	var zm: float = d["zfs"]
	var by: float = d["bottom"]
	var pl: Vector3 = gone["pl"]
	var pin: Vector3 = gone["p"]
	var hy: Array = DK._hinge_heights(d)
	for i in hy.size():
		var y: float = hy[i]
		DK._fb(ir, d, xj + hs * 0.004, xj + hs * 0.075, by + y - 0.085, by + y + 0.02, zm, zm + s * 0.006, col.darkened(0.05))
		for f: float in [0.35, 0.8]:
			var x := xj + hs * 0.075 * f
			DK._fb(ir, d, x - 0.006, x + 0.006, by + y - 0.072, by + y - 0.06, zm + s * 0.006, zm + s * 0.0085, col.lightened(0.08))
		DK._fb(ir, d, pl.x, xj + hs * 0.045, by + y - 0.052, by + y - 0.024, zm + s * 0.002, pl.z + s * 0.005, col)
		P.tube(ir, [pin + Vector3.UP * (y - 0.052), pin + Vector3.UP * (y + 0.03)], 0.0055, col.lightened(0.05), 6)
		P.lathe(ir, [[0.0, 0.0, col], [0.0075, 0.0], [0.0, 0.006]], pin + Vector3.UP * (y + 0.03), 6)
		if i == 0:
			var er := float(d["c"]) - DK.SET - 0.001
			P.tube(ir, [pin + Vector3.UP * (y - 0.022), pin + Vector3.UP * (y + 0.022)], er, col, 8)
			var stub := gone.duplicate()
			stub["ang"] = 35.0
			DK._pose(d, stub)
			var th := -1.15
			var ac := 0.05 * cos(th)
			var yc := y + 0.05 * sin(th)
			var RS: float = d["RS"]
			DK._lb(ir, stub, ac - 0.05, ac + 0.05, yc - 0.02, yc + 0.02, RS - 0.0005, RS + 0.006, col.darkened(0.08), th)
	_transfer(K, k, kk)
	# the torn-off leaf: drawn where it would hang shut, then moved to where it leans; its bands with it, their eyes
	# wrenched open
	var kf := {}
	DK._plank(kf, d, gone)
	var RS2: float = d["RS"]
	var lw: float = d["lw"]
	var irf := DK._st(kf, d, "iron")
	for y: float in hy:
		DK._lb(irf, gone, 0.012, lw * 0.62 * 0.7, y - 0.021, y + 0.021, RS2 - 0.0005, RS2 + 0.006, col)
		DK._lb(irf, gone, lw * 0.62 * 0.7 - 0.01, lw * 0.62, y - 0.015, y + 0.015, RS2 - 0.0005, RS2 + 0.0055, col.darkened(0.04))
		DK._lb(irf, gone, -0.004, 0.022, y - 0.021, y + 0.021, RS2 + 0.004, RS2 + 0.012, col.darkened(0.1), 0.0)
		for f: float in [0.22, 0.48, 0.92]:
			var a := lw * 0.62 * f
			DK._lb(irf, gone, a - 0.008, a + 0.008, y - 0.008, y + 0.008, RS2 + 0.005, RS2 + 0.0095, col.lightened(0.12))
	_transfer(K, k, kf, _fallen_leaf(d)[0])


# DoorKit's buckets into this dressing's: its wood ("paint") into "door" (OLDWOOD's weathered boards: colours linear, UV
# metres along the grain and across it; the grain runs along each face's longer side), its iron into "bark" (as seen).
static func _transfer(K, k: Dictionary, kk: Dictionary, xf := Transform3D()) -> void:
	for name: String in kk:
		var arr: Array = (kk[name] as SurfaceTool).commit_to_arrays()
		if arr[Mesh.ARRAY_VERTEX] == null:
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var g = arr[Mesh.ARRAY_TEX_UV2]
		var wood := name == "paint"
		var st: SurfaceTool = K._st(k, "door" if wood else "bark")
		for i in range(0, v.size() - 2, 3):
			var p: Array[Vector3] = [xf * v[i], xf * v[i + 1], xf * v[i + 2]]
			var e: Array[Vector3] = [p[1] - p[0], p[2] - p[1], p[0] - p[2]]
			e.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.length() > y.length())
			var grain: Vector3 = e[1].normalized()
			var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
			var across: Vector3 = n.cross(grain).normalized()
			for j in 3:
				st.set_smooth_group((1 << 20) + (int((g[i + j] as Vector2).x) if g != null else 0))
				var c: Color = cols[i + j]
				st.set_color(c.srgb_to_linear() if wood else c)
				st.set_uv(Vector2(p[j].dot(grain), p[j].dot(across)))
				st.add_vertex(p[j])


# Every window left open (all of them: no glass, no sashes, only what is left of their frames): [the middle of the
# clear opening on its sill, out], for the lead's escape test. The upper back window is out of reach and not listed.
static func open_windows(_look: int) -> Array:
	var res := []
	for w: Array in _walls():
		for op: Array in w[5]:
			if op[4] != "win" or float(op[2]) > UP or top_of(w[0], op[0]) < float(op[2]) + 0.4:
				continue
			var inn := -signf(w[2])
			var at := Vector3(op[0], float(op[2]) + 0.012 + 0.004, w[2]) if w[1] == 0 else Vector3(w[2], float(op[2]) + 0.012 + 0.004, op[0])
			res.append([at, Vector3(0, 0, -inn) if w[1] == 0 else Vector3(-inn, 0, 0)])
	return res


# The walls, course by course: each course runs as far as the wall still stands, ragged at its end, the outer part
# rubble and the inner skin (where plaster is left) papered. Lintels, sills, quoins.
static func _masonry(b, wall: Color, cut: Color) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var course := 0.25
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	b.marks["snapped"] = []
	for w: Array in _walls():
		var side: String = w[0]
		var axis: int = w[1]
		var c: float = w[2]
		var inn := -signf(c)
		var row := 0
		while row * course < RIDGE:
			var y0 := row * course
			var y1 := y0 + course
			var mid := y0 + course * 0.5
			var runs := []
			var from := NAN
			var step := 0.1
			var n := int(round((float(w[4]) - float(w[3])) / step))
			for i in n + 1:
				var u := float(w[3]) + (i + 0.5) * step
				var stands := i < n and top_of(side, u) >= mid + 0.07 * sin(row * 5.1 + floorf(u * 2.6) * 2.3)
				for op: Array in w[5]:
					if absf(u - float(op[0])) < float(op[1]) * 0.5 and mid > float(op[2]) and mid < float(op[3]):
						stands = false
				if stands and is_nan(from):
					from = float(w[3]) + i * step
				if not stands and not is_nan(from):
					runs.append([from, float(w[3]) + i * step])
					from = NAN
			for r: Array in runs:
				var a := float(r[0])
				var d := float(r[1])
				# (cut exactly at an opening's jamb; anywhere else the end is a stone's own)
				for op: Array in w[5]:
					if mid > float(op[2]) and mid < float(op[3]):
						if absf(a - (float(op[0]) + float(op[1]) * 0.5)) < 0.11:
							a = float(op[0]) + float(op[1]) * 0.5
						if absf(d - (float(op[0]) - float(op[1]) * 0.5)) < 0.11:
							d = float(op[0]) - float(op[1]) * 0.5
				if d - a < 0.12:
					continue
				var lower := func(u: float) -> bool: return row == 0 or (u > float(w[3]) + 0.02 and u < float(w[4]) - 0.02 and top_of(side, u) >= mid - course + 0.07 * sin((row - 1) * 5.1 + floorf(u * 2.6) * 2.3))
				for e: Array in [[a, -1.0], [d, 1.0]]:
					if absf(float(e[0]) - float(w[3])) < 0.13 or absf(float(e[0]) - float(w[4])) < 0.13:
						continue
					var jamb := false
					for op: Array in w[5]:
						if mid > float(op[2]) - 0.3 and mid < float(op[3]) + 0.3 and absf(float(e[0]) - float(op[0])) < float(op[1]) * 0.5 + 0.3:
							jamb = true
					if jamb:
						continue
					var reach := rng.randf_range(0.1, 0.27)
					while reach > 0.05 and not lower.call(float(e[0]) + float(e[1]) * reach * 0.8):
						reach -= 0.04
					if reach > 0.05:
						_snapped(b, axis, c, inn, float(e[0]), float(e[1]), y0, y1, reach, wall, rng)
				b.wl(RUBBLE, axis, c - inn * 0.06, a, d, y0, y1, TH - 0.12, wall)
				var a2 := a
				var d2 := d
				if axis == 0:   # (the inner skin stops at the side walls' own)
					a2 = maxf(a, -hw + TH - 0.12)
					d2 = minf(d, hw - TH + 0.12)
				b.wl(PAPER, axis, c + inn * (TH * 0.5 - 0.06), a2, d2, y0, y1, 0.12, wall)
				if axis == 0:
					b.wl(RUBBLE, axis, c + inn * (TH * 0.5 - 0.06), a, minf(d, a2), y0, y1, 0.12, wall)
					b.wl(RUBBLE, axis, c + inn * (TH * 0.5 - 0.06), maxf(a, d2), d, y0, y1, 0.12, wall)
			row += 1
		for op: Array in w[5]:
			var ou := float(op[0])
			var ow := float(op[1])
			if minf(top_of(side, ou - ow * 0.5), top_of(side, ou + ow * 0.5)) > float(op[3]) + 0.1:
				b.wl(SLATE, axis, c - inn * 0.04, ou - ow * 0.5 - 0.2, ou + ow * 0.5 + 0.2, float(op[3]) - 0.02, float(op[3]) + 0.2, TH + 0.05, cut, false)
			if op[4] == "win" and top_of(side, ou) > float(op[2]) - 0.1:
				b.wl(SLATE, axis, c - inn * 0.05, ou - ow * 0.5 - 0.1, ou + ow * 0.5 + 0.1, float(op[2]) - 0.1, float(op[2]) + 0.012, TH + 0.12, cut, false)
	# quoins up the corners that stand
	for q: Array in [[-hw, -hd, EAVES], [-hw, hd, 3.4], [hw, -hd, 2.3]]:
		var y := 0.0
		var k := 0
		while y + 0.3 < float(q[2]):
			var sx := -signf(q[0])
			var sz := -signf(q[1])
			b.ab(SLATE, Vector3(float(q[0]) - sx * 0.03, y + 0.012, float(q[1]) - sz * 0.03),
					Vector3(float(q[0]) + sx * (0.5 if k % 2 == 0 else 0.3), y + 0.288, float(q[1]) + sz * (0.3 if k % 2 == 0 else 0.5)), cut, false)
			y += 0.3
			k += 1


# The stump of a broken stone at the end of a course (Ted, Dec 1: the breaks "always match the bricks. Please make some of
# these bricks be broken off, to create a more gradual... irregular break-angle"): it runs on past the whole stones
# and is snapped off on a slant, differently on the wall's two faces, the raw break between them.
static func _snapped(b, axis: int, c: float, inn: float, u0: float, dir: float, y0: float, y1: float, reach: float, wall: Color, rng: RandomNumberGenerator) -> void:
	var h := y1 - y0
	var outline := func(r: float) -> Array:
		var mid_x := r * rng.randf_range(0.55, 0.98)
		var mid_y := h * rng.randf_range(0.3, 0.62)
		return [Vector2(0, 0), Vector2(r, 0.0), Vector2(r * rng.randf_range(0.86, 1.0), h * rng.randf_range(0.08, 0.25)), Vector2(mid_x, mid_y), Vector2(maxf(mid_x * rng.randf_range(0.3, 0.75), 0.035), h * rng.randf_range(0.8, 0.96)), Vector2(-0.0, h * rng.randf_range(0.9, 1.0))]
	var faces := [outline.call(reach), outline.call(reach * rng.randf_range(0.6, 1.0))]
	var at := func(f: int, p: Vector2) -> Vector3:
		var o := c + (-inn if f == 0 else inn) * TH * 0.5
		var u := u0 + dir * p.x
		return Vector3(u, y0 + p.y, o) if axis == 0 else Vector3(o, y0 + p.y, u)
	for f in 2:
		var pts: Array = faces[f]
		var nrm := (Vector3(0, 0, 1) if axis == 0 else Vector3(1, 0, 0)) * (-inn if f == 0 else inn)
		for i in range(1, pts.size() - 1):
			b.tri(RUBBLE, at.call(f, pts[0]), at.call(f, pts[i]), at.call(f, pts[i + 1]), nrm, wall)
	var raw := wall.lightened(0.08).srgb_to_linear().linear_to_srgb()
	for i in range(1, 5):
		var p0: Vector3 = at.call(0, faces[0][i])
		var p1: Vector3 = at.call(0, faces[0][i + 1])
		var q1: Vector3 = at.call(1, faces[1][i + 1])
		var q0: Vector3 = at.call(1, faces[1][i])
		var mid: Vector3 = (p0 + p1 + q0 + q1) * 0.25
		var out := mid - (Vector3(u0 - dir * 0.2, y0 - 0.05, c) if axis == 0 else Vector3(c, y0 - 0.05, u0 - dir * 0.2))
		out = Vector3(out.x, out.y, 0) if axis == 0 else Vector3(0, out.y, out.z)
		# (the break's own unevenness: a point in its middle)
		var bump := mid - out.normalized() * rng.randf_range(-0.02, 0.035)
		var tone := raw.linear_to_srgb()   # (BLOCK takes its colour as seen)
		for e: Array in [[p0, p1], [p1, q1], [q1, q0], [q0, p0]]:
			var n3: Vector3 = ((e[1] as Vector3) - (e[0] as Vector3)).cross(bump - (e[0] as Vector3)).normalized()
			if n3.dot(out) < 0.0:
				n3 = -n3
			b.tri(BLOCK, e[0], e[1], bump, n3, tone)
	# its underside and its end against the course it breaks from, closed (from below, past the end of the course
	# under it, the stump stood open: Dec 9 sweep)
	var f00: Vector3 = at.call(0, faces[0][0])
	var f01: Vector3 = at.call(0, faces[0][1])
	var f05: Vector3 = at.call(0, faces[0][5])
	var f10: Vector3 = at.call(1, faces[1][0])
	var f11: Vector3 = at.call(1, faces[1][1])
	var f15: Vector3 = at.call(1, faces[1][5])
	b.tri(RUBBLE, f00, f01, f11, Vector3.DOWN, wall)
	b.tri(RUBBLE, f00, f11, f10, Vector3.DOWN, wall)
	var back := (Vector3(-dir, 0, 0) if axis == 0 else Vector3(0, 0, -dir))
	b.tri(RUBBLE, f00, f05, f15, back, wall)
	b.tri(RUBBLE, f00, f15, f10, back, wall)
	var lo := u0 + minf(0.0, dir * reach)
	b.marks["snapped"].append([Vector3(lo + reach * 0.5, (y0 + y1) * 0.5, c) if axis == 0 else Vector3(c, (y0 + y1) * 0.5, lo + reach * 0.5),
			Vector3(reach, h, TH) if axis == 0 else Vector3(TH, h, reach)])


# The fireplace: a breast on the gable wall, a deep hearth under an oak lintel, the flue running up it; and the stack
# outside, broken off at its head.
static func _hearth(b, wall: Color) -> void:
	var hw := W * 0.5
	var fx := -hw + TH
	for sz: float in [-1.0, 1.0]:
		b.ab(RUBBLE, Vector3(fx, FLOOR, sz * 0.62), Vector3(fx + 0.6, 1.35, sz * 1.0), wall.darkened(0.06))
	b.ab(RUBBLE, Vector3(fx, 1.55, -0.96), Vector3(fx + 0.55, UP - 0.22, 0.96), wall.darkened(0.04))
	b.ab(RUBBLE, Vector3(fx, UP - 0.22, -0.66), Vector3(fx + 0.4, 6.8, 0.66), wall.darkened(0.04))
	_board(b, Vector3(fx + 0.345, 1.45, -1.15), Vector3(fx + 0.345, 1.45, 1.15), 0.66, 0.22, WOOD.darkened(0.2), true)
	b.ab(SLATE, Vector3(fx, FLOOR - 0.02, -0.6), Vector3(fx + 0.95, FLOOR + 0.05, 0.6), wall.darkened(0.3), false)
	b.ab(SLATE, Vector3(fx, FLOOR + 0.06, -0.6), Vector3(fx + 0.04, 1.33, 0.6), Color(0.07, 0.06, 0.055), false)
	var sc := wall.darkened(0.08)
	b.ab(RUBBLE, Vector3(-hw - 0.42, 0.0, -0.85), Vector3(-hw + 0.02, 3.07, 0.87), sc)
	b.ab(RUBBLE, Vector3(-hw - 0.36, 3.07, -0.6), Vector3(-hw + 0.02, RIDGE - 0.3, 0.6), sc)
	b.ab(RUBBLE, Vector3(-hw - 0.34, RIDGE - 0.3, -0.56), Vector3(-hw + 0.5, RIDGE + 0.5, 0.56), sc)
	b.ab(RUBBLE, Vector3(-hw - 0.31, RIDGE + 0.5, -0.1), Vector3(-hw + 0.46, RIDGE + 0.82, 0.52), sc)
	b.ab(RUBBLE, Vector3(-hw - 0.28, RIDGE + 0.82, 0.2), Vector3(-hw + 0.2, RIDGE + 1.05, 0.49), sc)


# The upper floor that is left: joists from the back wall to a girder, boards, a ragged edge. The rest of it has
# tipped down into the house in one piece, its head still lodged on that edge and its foot on the flags: you can
# walk up it, and under it is a place to hide.
static func _upstairs(b, rng: RandomNumberGenerator) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var ux1 := -0.75
	var uz1 := 0.35
	for jx: float in [-3.75, -3.0, -2.25, -1.5, -0.87]:
		_board(b, Vector3(jx, UP - 0.14, -hd + TH * 0.4), Vector3(jx, UP - 0.14, uz1 + (0.16 if jx < -0.9 else 0.42)), 0.11, 0.2, WOOD.darkened(0.12))
	_board(b, Vector3(-hw + TH * 0.5, UP - 0.36, uz1), Vector3(ux1 + 0.05, UP - 0.36, uz1), 0.22, 0.24, WOOD.darkened(0.18), true)
	_board(b, Vector3(ux1 - 0.14, FLOOR, uz1), Vector3(ux1 - 0.14, UP - 0.48, uz1), 0.2, 0.2, WOOD.darkened(0.15), true)
	_board(b, Vector3(ux1 - 0.16, UP - 1.2, uz1), Vector3(ux1 - 0.78, UP - 0.46, uz1), 0.12, 0.12, WOOD.darkened(0.1), true)   # its brace (solid since Dec 3: props hide up there)
	b.ab(SLATE, Vector3(ux1 - 0.32, FLOOR - 0.01, uz1 - 0.18), Vector3(ux1 + 0.04, FLOOR + 0.09, uz1 + 0.18), Color(WALLS[0]).darkened(0.15), false)
	var z := -hd + TH + 0.01
	while z < uz1 + 0.1:
		var x1 := ux1 + rng.randf_range(-0.16, 0.12)
		if z > -0.3:
			x1 -= 0.5 * rng.randf()
		_board(b, Vector3(-hw + TH + 0.01, UP - 0.02, z + 0.1), Vector3(x1, UP - 0.02, z + 0.1), 0.188, 0.04, WOOD.lightened(rng.randf_range(-0.08, 0.14)))
		z += 0.2
	b.cbox(Vector3((-hw + TH + ux1) * 0.5, UP - 0.1, (-hd + TH + uz1 + 0.1) * 0.5), Vector3(ux1 + hw - TH, 0.2, uz1 + 0.1 + hd - TH))
	var head := Vector3(ux1 - 0.05, UP, 0.0)
	var foot := Vector3(2.75, FLOOR, 0.0)
	var dir := (foot - head).normalized()
	var nrm := Vector3(-dir.y, dir.x, 0.0)
	var L := head.distance_to(foot)
	var rz0 := -hd + TH + 0.12
	var rz1 := -1.15
	for k in 3:
		var jz := Vector3(0, 0, lerpf(rz0 + 0.137, rz1 - 0.197, k / 2.0))
		_board(b, head + jz + dir * 0.2 - nrm * 0.14, foot + jz - dir * 0.3 - nrm * 0.1, 0.1, 0.17, WOOD.darkened(0.14))
	var t := 0.06
	while t < L - 0.1:
		var za := rz0 + rng.randf_range(0.0, 0.07)
		var zb := rz1 + rng.randf_range(-0.2, 0.06)
		if rng.randf() > 0.07:
			var at := head + dir * (t + 0.09) - nrm * 0.02
			_board(b, Vector3(at.x, at.y, za), Vector3(at.x, at.y, zb), 0.172, 0.036, WOOD.lightened(rng.randf_range(-0.1, 0.12)), false, dir)
		t += 0.19
	b.cbox((head + foot) * 0.5 + Vector3(0, 0, (rz0 + rz1) * 0.5) - nrm * 0.06, Vector3(L, 0.12, rz1 - rz0), Basis(dir, nrm, dir.cross(nrm)))


# What is left of the roof, over that corner: a ridge beam out of the gable, rafters, battens, slates.
static func _roof(b) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var foot := Vector3(0, EAVES + 0.06, -hd + TH * 0.5)
	var peak := Vector3(0, RIDGE - 0.14, -0.05)
	var slope := (peak - foot).normalized()
	var up := Vector3(0, slope.z, -slope.y)            # (out of the slope: up and to the back)
	if up.y < 0.0:
		up = -up
	_board(b, Vector3(-hw + 0.1, RIDGE - 0.3, 0), Vector3(-1.35, RIDGE - 0.3, 0), 0.146, 0.22, WOOD.darkened(0.15), true)
	_board(b, Vector3(-hw + 0.02, EAVES - 0.02, -hd + TH * 0.5), Vector3(-0.85, EAVES - 0.02, -hd + TH * 0.5), 0.2, 0.12, WOOD.darkened(0.1), true)   # the wall plate
	for k in 5:
		var x := Vector3(-3.95 + k * 0.6, 0, 0)
		var lo := foot + x - slope * 0.4
		var hi := peak + x
		if k == 4:   # (snapped)
			hi = lo.lerp(hi, 0.55)
		_board(b, lo, hi, 0.09, 0.13, WOOD.darkened(0.05 * k), true)
	for k in 2:   # the front slope's, broken off
		var hi := Vector3(-3.95 + k * 0.6, RIDGE - 0.14, 0.05)
		_board(b, hi, hi.lerp(Vector3(hi.x, foot.y, -foot.z), 0.5 - 0.2 * k), 0.09, 0.13, WOOD.darkened(0.05), true)
	for r in 9:
		var at := foot - slope * 0.3 + slope * (0.1 + r * 0.43) + up * 0.085
		_board(b, Vector3(-4.2, at.y, at.z), Vector3(-1.35 - 0.12 * ((r * 3) % 4), at.y, at.z), 0.05, 0.03, WOOD, false, slope)
		if r == 8:
			break
		var x := -4.42 + 0.147 * (r % 2)      # (each row breaks the joints of the one under it)
		var s := 0
		while x < -1.75 + 0.35 * sin(r * 2.3) - 0.14 * r:
			if not (r * 7 + s * 5) % 13 == 4:
				var tone := Color(0.25, 0.27, 0.31).lightened(0.12 * fposmod(sin((r * 31 + s) * 12.9898) * 43758.5453, 1.0))
				var slip := 0.07 if (r + s * 3) % 11 == 5 else 0.0
				var bas := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)) * Basis(Vector3.RIGHT, 0.05 if Vector3.RIGHT.cross(up).dot(slope) < 0.0 else -0.05)
				b.box(SLATE, Vector3(x + 0.15, at.y, at.z) + slope * (0.17 - slip) + up * (0.04 + 0.0042 * ((r * 2 + s) % 5) + (0.017 if slip > 0.0 else 0.0)), Vector3(0.292, 0.016, 0.58), tone, false, bas * Basis(Vector3.UP, 0.1 if slip > 0.0 else 0.0) * Basis(Vector3.RIGHT, -0.06 if slip > 0.0 else 0.0))
			x += 0.3
			s += 1
	# (the roof that is left holds you up: one sloped slab to bump into)
	b.cbox(Vector3(-2.95, 0, 0) + (foot + peak) * 0.5 + up * 0.04, Vector3(2.7, 0.16, foot.distance_to(peak)), Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)))


# ---------------------------------------------------------------- the rough work

static func dress(root: Node3D, look: int) -> void:
	var low := Graphics.quality <= 0
	var key := "%d_%d" % [look, int(low)]
	if not _cache.has(key):
		_cache[key] = _dressing(look, low)
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = _cache[key]
	root.add_child(mi)


static func _dressing(look: int, low: bool) -> ArrayMesh:
	var K = load("res://scripts/demon_den.gd")
	var k := {}
	var wall := Color(WALLS[look])
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var stone: SurfaceTool = K._st(k, "block")
	# The fallen corner's heap (Ted, Dec 6, note 47: the old pile "looks like a wall laid flat"): a slumped mound of earth
	# and mortar, and the stones bedded in it every which way, big and small (no two share any space, none is in a wall).
	_heap_mesh(K, stone, wall)
	var hp := heap()
	for st: Array in hp["stones"]:
		_fallen(K, stone, st[0], st[1], st[2], wall, rng)
	# flags over the right of the floor: uneven slabs, grass between
	var fx := 0.75
	while fx < 3.6:
		var fz := -2.95
		while fz < 2.7:
			if rng.randf() > 0.12:
				K._box(stone, Vector3(fx + 0.28, FLOOR - 0.035 + rng.randf_range(-0.012, 0.006), fz + 0.28), Vector3(rng.randf_range(0.5, 0.6), 0.07, rng.randf_range(0.48, 0.58)), wall.darkened(0.1 + rng.randf() * 0.15),
						Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)) * Basis(Vector3.RIGHT, rng.randf_range(-0.025, 0.025)))
			fz += 0.6
		fx += 0.62
	_windows(K, k, rng)
	_door(K, k)
	# slates and bits of board where the roof came down
	for i in 34:
		var p := Vector3(rng.randf_range(-4.0, 4.2), FLOOR + 0.012, rng.randf_range(-0.2, 2.9))
		if rng.randf() < 0.4:
			p = Vector3(rng.randf_range(-4.0, 1.0), 0.015, rng.randf_range(-5.2, -3.8))
		K._box(stone, p, Vector3(rng.randf_range(0.1, 0.28), 0.016, rng.randf_range(0.12, 0.36)), Color(0.25, 0.27, 0.31).lightened(rng.randf() * 0.12),
				Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)))
	for i in 40:
		var p := Vector3(rng.randf_range(-3.9, 3.6), FLOOR + 0.02, rng.randf_range(-1.0, 2.9))
		var d := Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * rng.randf_range(0.1, 0.4)
		_stick(K, K._st(k, "bark"), p - d * 0.5, p + d * 0.5 + Vector3(0, rng.randf_range(0.0, 0.05), 0), rng.randf_range(0.008, 0.026), WOOD.lightened(0.12 + rng.randf() * 0.2))
	# an iron crane in the hearth
	_stick(K, K._st(k, "bark"), Vector3(-3.95, 0.3, -0.5), Vector3(-3.95, 1.2, -0.5), 0.014, Color(0.1, 0.095, 0.09))
	_stick(K, K._st(k, "bark"), Vector3(-3.95, 1.1, -0.5), Vector3(-3.7, 1.1, 0.15), 0.012, Color(0.1, 0.095, 0.09))
	# ---- what has grown
	if not low:
		_ivy(K, k, rng)
	_grass(K, k, rng)
	_sapling(K, k, Vector3(1.5, FLOOR - 0.03, 1.5), rng)
	var mesh := ArrayMesh.new()
	for m: String in ["block", "bark", "leaf", "door"]:
		var st: SurfaceTool = k[m]
		st.generate_normals()
		st.index()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material({"block": BLOCK, "bark": BARK, "leaf": LEAF, "door": OLDWOOD}[m], low))
	return mesh


# The windows: what is left of their frames, and their glass.
static func _windows(K, k: Dictionary, rng: RandomNumberGenerator) -> void:
	var old: SurfaceTool = K._st(k, "bark")
	for w: Array in _walls():
		for op: Array in w[5]:
			if op[4] != "win" or top_of(w[0], op[0]) < float(op[3]) - 0.3:
				continue
			var c := (Vector3(op[0], 0, w[2]) if w[1] == 0 else Vector3(w[2], 0, op[0]))
			var ux := Vector3.RIGHT if w[1] == 0 else Vector3.BACK
			var hw := float(op[1]) * 0.5
			var y0 := float(op[2])
			var y1 := float(op[3])
			var wood := Color(0.42, 0.39, 0.34)
			for sx: float in [-1.0, 1.0]:
				_stick(K, old, c + ux * sx * (hw - 0.035) + Vector3.UP * y0, c + ux * sx * (hw - 0.035) + Vector3.UP * y1, 0.035, wood)
			_stick(K, old, c - ux * hw + Vector3.UP * (y1 - 0.035), c + ux * hw + Vector3.UP * (y1 - 0.035), 0.035, wood)
			_stick(K, old, c + Vector3.UP * (y1 - 0.02), c + ux * rng.randf_range(-0.05, 0.05) + Vector3.UP * lerpf(y0, y1, rng.randf_range(0.25, 0.6)), 0.022, wood)
			_stick(K, old, c - ux * hw + Vector3.UP * lerpf(y0, y1, 0.5), c - ux * hw * rng.randf_range(-0.2, 0.5) + Vector3.UP * lerpf(y0, y1, 0.5 - 0.08 * rng.randf()), 0.022, wood)
			for j in 7:   # shards in the rebate
				var sg := 1.0 if j % 2 == 0 else -1.0
				var at := c + ux * (hw - 0.07) * sg + Vector3.UP * lerpf(y0 + 0.05, y1 - 0.12, rng.randf())
				var n := ux.cross(Vector3.UP)
				var p1 := at + Vector3.UP * rng.randf_range(0.08, 0.2)
				var p2 := at - ux * sg * rng.randf_range(0.06, 0.16) + Vector3.UP * 0.05
				K._flat(old)
				K._t(old, at, p1, p2, Color(0.5, 0.58, 0.58), n)
				K._t(old, at, p1, p2, Color(0.5, 0.58, 0.58), -n)


# A fallen stone: what is left of a squared block, filling (and nowhere outside) a box of half-size h. A corner or two
# off it, every face broken to a point of its own.
static func _fallen(K, st: SurfaceTool, at: Vector3, h: Vector3, bas: Basis, col: Color, rng: RandomNumberGenerator) -> void:
	var pts := []
	for c in 8:
		var s := Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)
		var k := Vector3(rng.randf_range(0.84, 0.99), rng.randf_range(0.8, 0.99), rng.randf_range(0.84, 0.99))
		if rng.randf() < 0.22:   # (knocked off)
			k *= rng.randf_range(0.66, 0.82)
		pts.append(at + bas * (s * h * k))
	var tone := col.darkened(rng.randf() * 0.28).lerp(Color(0.55, 0.46, 0.34), 0.3 * rng.randf())
	if BROKEN:
		# (Dec 14, Ted: too many "perfect" breaks) cut by refined_rubble.gd's broken-piece kit, inside the same box; its
		# own generator, and the dressing's draws as many numbers as before so everything after lies where it did
		for i in 12:
			rng.randf()
		var br := RandomNumberGenerator.new()
		br.seed = hash(Vector3i(roundi(at.x * 1000.0), roundi(at.y * 1000.0), roundi(at.z * 1000.0)))
		var big := h.x > 0.1
		Rubble._broken(st, Transform3D(bas, at), h * 2.0, tone, br, minf(h.x, minf(h.y, h.z)) * 0.3, 0.004, "block" if big else "lump", "", Callable(K, "_grp"))
		return
	K._flat(st)
	for f: Array in [[0, 1, 3, 2, 2], [4, 5, 7, 6, 2], [0, 1, 5, 4, 1], [2, 3, 7, 6, 1], [0, 2, 6, 4, 0], [1, 3, 7, 5, 0]]:
		var mid: Vector3 = (pts[f[0]] + pts[f[1]] + pts[f[2]] + pts[f[3]]) * 0.25
		var local: Vector3 = bas.inverse() * (mid - at)
		var ax: int = f[4]
		local[ax] = signf(local[ax]) * minf(absf(local[ax]) + h[ax] * rng.randf_range(-0.05, 0.13), h[ax] * 0.995)
		local[(ax + 1) % 3] += h[(ax + 1) % 3] * rng.randf_range(-0.3, 0.3)
		var out := mid - at
		mid = at + bas * local
		for j in 4:
			K._t(st, pts[f[j]], pts[f[(j + 1) % 4]], mid, tone, out)


static func _stick(K, st: SurfaceTool, a: Vector3, c: Vector3, r: float, col: Color) -> void:
	var dir := (c - a).normalized()
	var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	K._block(st, a, Vector2(r, r), c, Vector2(r, r), col, Basis(x, dir, x.cross(dir)), true, fposmod(a.x * 3.1 + c.z * 5.7, 9.0))


# A leaf on a card: its stalk at `at`, running `along`, its face out. kind: LEAF's (ivy, the sapling's, a tuft, a dead one).
static func _leaf(K, st: SurfaceTool, at: Vector3, along: Vector3, out: Vector3, s: float, col: Color, kind := 0, stir := 0.6, broad := 0.5) -> void:
	var side := along.cross(out).normalized() * s * broad
	var c := Color(col.r, col.g, col.b, stir)
	var root := Color(col.r, col.g, col.b, 0.0)
	var u := kind * 2.0
	var n := side.cross(along).normalized()
	if n.dot(out) < 0.0:
		n = -n
	K._flat(st)
	K._t(st, at - side, at + side, at + side + along * s, root, n, Vector2(u, 0), Vector2(u + 1, 0), Vector2(u + 1, 1), root, c)
	K._t(st, at - side, at + side + along * s, at - side + along * s, root, n, Vector2(u, 0), Vector2(u + 1, 1), Vector2(u, 1), c, c)


# Ivy: stems as thick as a wrist at the foot, forking and thinning as they climb, clinging by little roots; leaves in
# hands of three to five, thicker toward the top, each a real ivy leaf.
static func _ivy(K, k: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = K._st(k, "leaf")
	var wood: SurfaceTool = K._st(k, "bark")
	# [side, where it starts along it, how high it gets, how many stems, outside (1) or inside (-1)]
	for patch: Array in [["left", 2.2, 4.6, 5, 1.0], ["left", -2.6, 6.2, 7, 1.0], ["back", -3.4, 5.2, 6, 1.0], ["back", 3.7, 2.4, 4, 1.0], ["front", -4.0, 4.3, 5, 1.0], ["back", 0.6, 3.2, 3, -1.0], ["right", -2.8, 2.0, 4, 1.0]]:
		var w: Array = []
		for x: Array in _walls():
			if x[0] == patch[0]:
				w = x
		var out := signf(w[2]) * float(patch[4])
		var n := Vector3(0, 0, out) if w[1] == 0 else Vector3(out, 0, 0)
		var side := Vector3.UP.cross(n)
		for s in int(patch[3]):
			var u := float(patch[1]) + rng.randf_range(-0.5, 0.5)
			var lean := rng.randf_range(-0.5, 0.5)
			var y := -0.04
			var reach := float(patch[2]) * rng.randf_range(0.6, 1.0)
			var line := []
			var girth := rng.randf_range(0.018, 0.036)
			while y < reach:
				u = clampf(u + (lean + rng.randf_range(-0.7, 0.7)) * 0.17, float(w[3]) + 0.05, float(w[4]) - 0.05)
				y += 0.19
				var blocked := y > top_of(w[0], u) + 0.08
				for op: Array in w[5]:
					if absf(u - float(op[0])) < float(op[1]) * 0.5 - 0.02 and y > float(op[2]) and y < float(op[3]):
						blocked = true
				if blocked:
					break
				var thick := girth * (1.05 - y / reach) + 0.004
				var face := float(w[2]) + out * (TH * 0.5 + thick * 0.7)
				line.append(Vector3(u, y, face) if w[1] == 0 else Vector3(face, y, u))
			if line.size() < 3:
				continue
			var radii := []
			for i in line.size():
				radii.append((girth * (1.05 - float(i) / line.size()) + 0.004) * (1.0 + 0.16 * sin(i * 2.1)))
			K._sweep(wood, line, radii, 5, Color(0.3, 0.235, 0.16), {"wood": s * 1.7})
			if s % 2 == 0 and line.size() > 7:   # a second stem wound round the first at its foot
				var twin := []
				for i in 7:
					var p: Vector3 = line[i]
					twin.append(p + side * sin(i * 1.5 + s) * girth * 1.5 + n * (cos(i * 1.5 + s) * girth * 0.8 + girth * 0.4))
				K._sweep(wood, twin, [girth * 0.6, girth * 0.55, girth * 0.5, girth * 0.42, girth * 0.34, girth * 0.24, 0.004], 4, Color(0.25, 0.19, 0.13), {"wood": s * 2.3})
			for i in line.size():
				var p: Vector3 = line[i]
				var up := float(i) / line.size()
				if i % 2 == 1 and up < 0.6:   # the roots it holds on by
					for e: float in [-1.0, 1.0]:
						# (the block's own up along the root: with the world's, its section lay along it and the faces turned over, Dec 9 sweep)
						var r0 := p - n * 0.004
						var r1 := p + side * e * girth * 2.2 - n * girth * 0.6 + Vector3(0, 0.02, 0)
						var rd := (r1 - r0).normalized()
						var rx := rd.cross(n).normalized()
						K._block(wood, r0, Vector2(0.004, 0.004), r1, Vector2(0.001, 0.001), Color(0.34, 0.27, 0.19), Basis(rx, rd, rx.cross(rd)), false, 0.5)
				var hands := 1 if up < 0.3 else 2
				for h in hands:
					if up < 0.12 and rng.randf() < 0.5:
						continue
					var reach2 := side * rng.randf_range(-0.2, 0.2) + Vector3.UP * rng.randf_range(-0.1, 0.1) + n * rng.randf_range(0.015, 0.06)
					for j in rng.randi_range(2, 4):
						var la := (float(j) - 1.5) * 0.8 + rng.randf_range(-0.25, 0.25)
						var al := (Vector3.DOWN * cos(la) + side * sin(la) + n * 0.22).normalized()
						var tone := Color(0.1, 0.24, 0.06).lerp(Color(0.27, 0.42, 0.12), rng.randf() * rng.randf()).lerp(Color(0.5, 0.3, 0.1), 0.35 if rng.randf() < 0.06 else 0.0)
						_leaf(K, st, p + reach2 + side * sin(la) * 0.03 + n * 0.006 * j, al, (n + Vector3.UP * 0.35).normalized(), rng.randf_range(0.12, 0.2), tone, 0, 0.6, 0.58)


static func _grass(K, k: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = K._st(k, "leaf")
	for i in 130:
		var p: Vector3
		if i < 44:
			p = Vector3(rng.randf_range(0.6, 4.1), FLOOR - 0.04, rng.randf_range(-2.9, 3.0))
		elif i < 64:
			p = Vector3(rng.randf_range(-4.0, 0.4), FLOOR - 0.06, rng.randf_range(0.6, 3.0))
		else:   # along the foot of the walls outside
			var a := rng.randf_range(-1.0, 1.0)
			p = [Vector3(a * 4.5, 0, -3.55 - rng.randf() * 0.25), Vector3(-4.6 - rng.randf() * 0.25, 0, a * 3.5), Vector3(a * 4.5, 0, 3.6 + rng.randf() * 0.4)][i % 3]
			if absf(p.x + 1.5) < 1.1 and p.z > 3.4:
				continue
		var yaw := rng.randf() * TAU
		var s := rng.randf_range(0.16, 0.34)
		for j in 3:
			var d := Vector3(cos(yaw + j * 1.05), 0, sin(yaw + j * 1.05))
			_leaf(K, st, p - Vector3(0, 0.02, 0), Vector3.UP, d, s, Color(0.27, 0.4, 0.11).lerp(Color(0.56, 0.53, 0.24), rng.randf()), 2, 1.0, 0.55)
	# leaves blown in and lying about, more of them under the young tree
	for i in 120:
		var c := Vector3(rng.randf_range(-4.0, 3.9), FLOOR, rng.randf_range(-2.8, 2.9)) if i < 60 else Vector3(1.5, FLOOR, 1.5) + Vector3(rng.randfn(0.0, 0.7), 0, rng.randfn(0.0, 0.7))
		if absf(c.x) > 4.05 or absf(c.z) > 3.05:
			continue
		var yaw := rng.randf() * TAU
		_leaf(K, st, c + Vector3(0, 0.018 + 0.006 * (i % 4), 0), Vector3(cos(yaw), rng.randf_range(-0.06, 0.12), sin(yaw)).normalized(), (Vector3.UP + Vector3(sin(i * 2.0), 0, cos(i * 2.0)) * 0.25).normalized(), rng.randf_range(0.09, 0.15),
				Color(0.45, 0.26, 0.09).lerp(Color(0.6, 0.45, 0.16), rng.randf()), 3, 0.0, 0.32)


# A young tree come up through the floor: a forked trunk, boughs that branch, leaves in sprays along every twig.
static func _sapling(K, k: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = K._st(k, "leaf")
	var wood: SurfaceTool = K._st(k, "bark")
	var bark := Color(0.4, 0.34, 0.27)
	var trunk := [at - Vector3(0, 0.05, 0), at + Vector3(0.02, 0.12, 0), at + Vector3(0.05, 0.7, -0.02), at + Vector3(0.0, 1.4, 0.06), at + Vector3(0.1, 2.1, 0.1), at + Vector3(0.12, 2.8, 0.06)]
	K._sweep(wood, trunk, [0.085, 0.056, 0.045, 0.036, 0.024, 0.008], 8, bark, {"wood": 0.0})
	for i in 5:   # roots, gripping the flags
		var a := i * 1.26 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		K._sweep(wood, [at + Vector3(0, 0.12, 0) + d * 0.04, at + d * 0.14 + Vector3(0, 0.05, 0), at + d * 0.3 + Vector3(0, 0.02, 0.04)], [0.03, 0.02, 0.006], 5, bark.darkened(0.1), {"wood": i * 1.3})
	for i in 14:
		var t := lerpf(0.4, 0.98, i / 13.0) * 4.99
		var o: Vector3 = (trunk[int(t)] as Vector3).lerp(trunk[int(t) + 1], t - int(t))
		var d := (Vector3(cos(i * 2.4), 0.55, sin(i * 2.4))).normalized()
		var tip := o + d * lerpf(0.95, 0.4, i / 13.0)
		var bend := o.lerp(tip, 0.5) + Vector3(0, 0.05, 0)
		K._sweep(wood, [o, bend, tip], [0.017, 0.011, 0.003], 5, bark, {"wood": i * 0.7})
		var twigs := [[bend, tip]]
		for e: float in [-1.0, 1.0]:
			var sd := d.cross(Vector3.UP).normalized() * e
			var end := bend + (d * 0.6 + sd * 0.8 + Vector3(0, 0.15, 0)).normalized() * lerpf(0.42, 0.2, i / 13.0)
			K._sweep(wood, [bend, end], [0.008, 0.002], 4, bark, {"wood": i * 0.3})
			twigs.append([bend, end])
		for tw: Array in twigs:
			var dir: Vector3 = ((tw[1] as Vector3) - (tw[0] as Vector3)).normalized()
			for j in 9:
				var q := (tw[0] as Vector3).lerp(tw[1], 0.2 + 0.8 * j / 8.0)
				var sd := dir.cross(Vector3.UP).normalized() * (1.0 if j % 2 == 0 else -1.0)
				var al := (dir * 0.55 + (sd if j < 8 else Vector3.ZERO) + Vector3(0, rng.randf_range(-0.35, 0.2), 0)).normalized()
				_leaf(K, st, q, al, (Vector3.UP + sd * 0.3).normalized(), rng.randf_range(0.15, 0.23), Color(0.22, 0.43, 0.1).lerp(Color(0.52, 0.62, 0.2), rng.randf() * 0.8), 1, 1.0, 0.31)
